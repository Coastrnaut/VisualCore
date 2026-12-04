// PrismShading — feature R03-G03-05 T-R03G0305-013 (agent D) (FR-R03G0305-001 … 005; data-model.md §PrismShading;
// research D4, D5, D8; contract specs/r03-g03-05-glsl-lighting-and-post-processing-v/contracts/look.md). The CPU twin
// of the Prism Symphony shading function `ps_shade`, built on the shared terms only: the base lighting of
// `LitShading` (hemisphere ambient, Lambert key, Blinn–Phong specular, zero-vector guards, luminance, luminance cap,
// sRGB encode), the emissive surface terms of `SurfaceShading` (rim emission, thin film) and the shared `HueWheel`.
// The GLSL mirrors it term by term (parity 2/255 per channel).
//
// Per class, with base(c) = c · LitShading.base + LitShading.specular (white):
// - voice: c = wheel.linear(step: uvx · 12); base(c) + rim · c + gain · c, rim = `SurfaceShading.rimEmission`
//   (rimPower, rimIntensity) and gain = voiceCore · (1 + waveAmplitude · sin(2π · fract(x ÷ waveLength − b ÷ P))
//   + rhythmAmplitude · sin(2π · b ÷ P)), b = beat mod P in 0 … P − 1, P = beatPeriod (both phases reduced into
//   [0, 1) before the sine); no cap;
// - prism: c = role · glassAlbedo (0.10); c · LitShading.base + glassSpecular (0.25) · specular, + filmWeight (0.06)
//   · thin film (when `iridescence`, cosθ = clamp(n̂ · v̂, 0, 1)), + prismRim · (1 − |n̂ · v̂|)^rimPower (white; 0 for
//   a zero vector), then capped at linear luminance 0.25 — the face-on glass stays at most 0.21 (tier 0, measured
//   over the 32 × 32 key-plane grid) and a grazing rim reaches the cap 0.25, so the rim is always brighter;
// - ring, sounded: base(chord) + ringCore · chord; no cap;
// - ring, unsounded: base(`PrismLook.unsoundedGrey`) capped at 0.25; no emission;
// - link: matte, linkAlbedo · role · lit (no specular), capped at 0.25 (dim grey, darker than the glass);
// then fitted to 0 … 1 by the luminance-preserving desaturation (`fitted`) and sRGB-encoded (`LitShading.encode`).
// R03-G03-06 (research D5): a selection highlight h (0 … 1, 0 by default) adds h · role to a prism before its cap,
// h · chord to a sounded ring and h · unsoundedGrey to an unsounded ring before its cap, and raises those caps from
// `PrismLook.partLuminanceCap` (0.25) to `PrismLook.highlightLuminanceCap` (0.40) while h > 0; voices and links take
// no highlight, and h = 0 gives bit-equal output.
// R03-G03-07 (T-R03G0307-016; FR-R03G0307-008; research D5): the hue clue darkens the linear colour by
// 1 − `PrismClueSet.darkening` · coverage before the fit and encode; coverage is `HueGlyphClue.coverage` of the voice's
// carried step (uvx · 12) at the world point, or the fixed-root ring's crosshatched root clue (`SurfaceClue`), cell
// `PrismClueSet.cell`, antialias `PrismClueSet.antialias`; prisms and links carry none. Coverage 0 (clues off) gives
// bit-equal output.
// Nothing here allocates on the heap or reads time, randomness or global state.
import Foundation
import VisualCoreParameters
import VisualCoreShaderSource

/// The CPU twin of the lit part shading (data-model.md §PrismShading).
///
/// Range: any role, normal, view vector, uv, x and beat; the look is a checked `PrismLook`. Cost: O(1) per call.
/// Deterministic: pure Double arithmetic.
public enum PrismShading {
    /// The albedo factor of the glass prisms: their role colour is multiplied by 0.10, so the lit face stays well
    /// below the part cap and the rim light reads.
    public static let glassAlbedo: Double = 0.10
    /// The weight of the shared specular highlight on the glass prisms: 0.25 (0.0875 at the standard intensity).
    public static let glassSpecular: Double = 0.25
    /// The weight of the thin-film reflectance added to a prism: 0.06.
    public static let filmWeight: Double = 0.06
    /// The albedo of the matte link tubes (no specular): links stay dim grey, darker than the glass (spec User
    /// Story 1: voice > sounded ring > prism > link > background).
    public static let linkAlbedo: Double = 0.10

    /// sRGB-encoded colour 0 … 1 of a part class (see the file header); zero vectors give the guarded shared terms.
    ///
    /// - Parameters:
    ///   - partClass: The shading class (voice, prism, ring or link).
    ///   - role: The role colour in linear RGB (`PrismColorRole.linear`); used by the prism and link classes only.
    ///   - normal: The surface normal n, any length.
    ///   - toViewer: The direction v from the surface to the viewer, any length.
    ///   - look: The tier's look.
    ///   - uvx: The voice vertex's uv.x, hue step ÷ 12 (voice only; 0 by default). A non-finite value gives the
    ///     wheel's grey.
    ///   - x: The world x of the surface point (voice wave only; 0 by default; a non-finite x counts as 0).
    ///   - beat: The integer beat, reduced mod `look.beatPeriod` (voice only; 0 by default).
    ///   - sounded: True when the ring's junction sounds (ring only; false by default).
    ///   - chord: The sounded ring's chord colour in linear RGB (`PrismRingStates.chord`; ring only).
    ///   - highlight: The selection highlight h, 0 … 1 (prism and ring only; 0 by default, bit-equal output). A
    ///     non-finite or negative value counts as 0 and a value above 1 as 1.
    /// - Returns: `LitShading.encode(fitted(c))` (the luminance-preserving desaturation); each channel in 0 … 1.
    /// - Complexity: O(1): a few square roots, at most three `pow` calls, two sines (voice), three cosines (prism) and
    ///   one hue-wheel lookup (voice). Deterministic.
    public static func shade(_ partClass: PrismPartClass, role: SIMD3<Double>, normal: SIMD3<Double>,
                             toViewer: SIMD3<Double>, look: PrismLook, uvx: Double = 0, x: Double = 0, beat: Int = 0,
                             sounded: Bool = false,
                             chord: SIMD3<Double> = PrismLook.unsoundedGrey,
                             highlight: Double = 0) -> SIMD3<Double> {
        let c: SIMD3<Double> = linearColor(partClass, role: role, normal: normal, toViewer: toViewer, look: look,
                                           uvx: uvx, x: x, beat: beat, sounded: sounded, chord: chord,
                                           highlight: highlight)
        return LitShading.encode(fitted(c))
    }

    /// The clue overload of ``shade(_:role:normal:toViewer:look:uvx:x:beat:sounded:chord:highlight:)``: the linear
    /// colour times 1 − `PrismClueSet.darkening` · `clueCoverage` (clamped to 0 … 1; non-finite counts as 0), then
    /// fitted and encoded. Coverage 0 gives output bit-equal to the plain overload.
    ///
    /// Range: as the plain overload. Cost: O(1) plus the plain shading. Deterministic.
    public static func shade(_ partClass: PrismPartClass, role: SIMD3<Double>, normal: SIMD3<Double>,
                             toViewer: SIMD3<Double>, look: PrismLook, uvx: Double = 0, x: Double = 0, beat: Int = 0,
                             sounded: Bool = false,
                             chord: SIMD3<Double> = PrismLook.unsoundedGrey,
                             highlight: Double = 0, clueCoverage: Double) -> SIMD3<Double> {
        let c: SIMD3<Double> = linearColor(partClass, role: role, normal: normal, toViewer: toViewer, look: look,
                                           uvx: uvx, x: x, beat: beat, sounded: sounded, chord: chord,
                                           highlight: highlight)
        let coverage: Double = clueCoverage.isFinite ? min(max(clueCoverage, 0), 1) : 0
        let factor: Double = 1 - PrismClueSet.darkening * coverage
        return LitShading.encode(fitted(c * factor))
    }

    /// The hue-clue coverage 0 … 1 of a part class at world point `position` with normal `normal` (see the file
    /// header): a voice's clue from its carried step `uvx` · 12, a ring's root clue `ringClue` (nil: none); prisms
    /// and links 0.
    ///
    /// Range: 0 … 1; non-finite input gives 0. Cost: O(1), one shared clue evaluation. Deterministic.
    public static func clueCoverage(_ partClass: PrismPartClass, position: SIMD3<Double>, normal: SIMD3<Double>,
                                    uvx: Double = 0, ringClue: HueGlyphClue? = nil) -> Double {
        switch partClass {
        case .voice:
            return HueGlyphClue.coverage(position: position, normal: normal, cell: PrismClueSet.cell,
                                         wheelStep: uvx * 12, antialias: PrismClueSet.antialias)
        case .ring:
            guard let ringClue else { return 0 }
            return SurfaceClue.coverage(position: position, normal: normal, cell: PrismClueSet.cell,
                                        shape: ringClue.shape, pattern: ringClue.pattern,
                                        antialias: PrismClueSet.antialias)
        default:
            return 0
        }
    }

    /// `c` with negative channels raised to 0 and, when a channel exceeds 1, moved towards its own grey Y (Rec. 709
    /// luminance) until the largest channel is exactly 1: c + t · (Y − c), t = (peak − 1) ÷ (peak − Y); white when
    /// Y ≥ 1. This keeps the linear luminance and the hue (a mix with grey), so a bright emitter neither dims nor turns
    /// where one channel saturates.
    ///
    /// Cost: O(1). Deterministic.
    static func fitted(_ c: SIMD3<Double>) -> SIMD3<Double> {
        let positive: SIMD3<Double> = SIMD3<Double>(max(c.x, 0), max(c.y, 0), max(c.z, 0))
        let peak: Double = max(positive.x, positive.y, positive.z)
        guard peak > 1 else { return positive }
        let y: Double = 0.2126 * positive.x + 0.7152 * positive.y + 0.0722 * positive.z
        guard y < 1 else { return SIMD3<Double>(repeating: 1) }
        let t: Double = (peak - 1) / (peak - y)
        let mixed: SIMD3<Double> = positive + t * (SIMD3<Double>(repeating: y) - positive)
        return SIMD3<Double>(min(mixed.x, 1), min(mixed.y, 1), min(mixed.z, 1))
    }

    /// The voice core gain at world `x` and `beat` (spec §Wave and rhythm): voiceCore · (1 + waveAmplitude ·
    /// sin(2π · fract(x ÷ waveLength − b ÷ P)) + rhythmAmplitude · sin(2π · b ÷ P)), b = beat mod P (non-negative).
    ///
    /// Range: voiceCore · (1 ± (waveAmplitude + rhythmAmplitude)), so 0.2 … 1.8 times voiceCore at most; a
    /// non-finite x counts as 0. Changes by at most voiceCore · 2π · (waveAmplitude + rhythmAmplitude) ÷ P per beat.
    /// Cost: O(1): two sines. Deterministic.
    public static func voiceGain(look: PrismLook, x: Double, beat: Int) -> Double {
        let period: Int = look.beatPeriod
        let b: Int = ((beat % period) + period) % period
        let rhythmPhase: Double = Double(b) / Double(period)
        let position: Double = x.isFinite ? x : 0
        var wavePhase: Double = position / look.waveLength - rhythmPhase
        wavePhase -= wavePhase.rounded(.down)
        let wave: Double = look.waveAmplitude * sin(2 * Double.pi * wavePhase)
        let rhythm: Double = look.rhythmAmplitude * sin(2 * Double.pi * rhythmPhase)
        return look.voiceCore * (1 + wave + rhythm)
    }

    /// The linear colour c of a part class before the clamp and encode (see the file header).
    ///
    /// Cost: O(1). Deterministic.
    static func linearColor(_ partClass: PrismPartClass, role: SIMD3<Double>, normal: SIMD3<Double>,
                            toViewer: SIMD3<Double>, look: PrismLook, uvx: Double, x: Double, beat: Int,
                            sounded: Bool, chord: SIMD3<Double>, highlight h: Double = 0) -> SIMD3<Double> {
        let gain: Double = h.isFinite ? min(max(h, 0), 1) : 0
        let cap: Double = gain > 0 ? PrismLook.highlightLuminanceCap : PrismLook.partLuminanceCap
        let lit: SIMD3<Double> = LitShading.base(normal: normal, toViewer: toViewer, light: look.light)
        let highlight: Double = LitShading.specular(normal: normal, toViewer: toViewer, light: look.light)
        switch partClass {
        case .voice:
            let colour: SIMD3<Double> = PrismLook.wheel.linear(step: uvx * 12)
            let rim: Double = (try? SurfaceShading.rimEmission(normal: normal, toViewer: toViewer,
                                                               power: look.rimPower,
                                                               intensity: look.rimIntensity)) ?? 0
            let gain: Double = voiceGain(look: look, x: x, beat: beat)
            return colour * lit + SIMD3<Double>(repeating: highlight) + colour * (rim + gain)
        case .prism:
            var c: SIMD3<Double> = role * glassAlbedo * lit + SIMD3<Double>(repeating: glassSpecular * highlight)
            if look.iridescence {
                c += film(normal: normal, toViewer: toViewer, look: look) * filmWeight
            }
            c += SIMD3<Double>(repeating: look.prismRim * pow(1 - facing(normal, toViewer), look.rimPower))
            if gain > 0 { c += role * gain }
            return LitShading.capLuminance(c, cap: cap)
        case .ring:
            guard sounded else {
                var grey: SIMD3<Double> = PrismLook.unsoundedGrey * lit + SIMD3<Double>(repeating: highlight)
                if gain > 0 { grey += PrismLook.unsoundedGrey * gain }
                return LitShading.capLuminance(grey, cap: cap)
            }
            let ring: SIMD3<Double> = chord * lit + SIMD3<Double>(repeating: highlight) + chord * look.ringCore
            return gain > 0 ? ring + chord * gain : ring
        case .link:
            let c: SIMD3<Double> = role * linkAlbedo * lit
            return LitShading.capLuminance(c, cap: PrismLook.partLuminanceCap)
        }
    }

    /// |n̂ · v̂| clamped to 0 … 1, or 1 for a zero vector (so the glass rim term is 0 there).
    ///
    /// Cost: O(1): two square roots. Deterministic.
    static func facing(_ normal: SIMD3<Double>, _ toViewer: SIMD3<Double>) -> Double {
        let nn: Double = (normal * normal).sum()
        let vv: Double = (toViewer * toViewer).sum()
        guard nn >= LitShading.zeroLengthSquared, vv >= LitShading.zeroLengthSquared else { return 1 }
        let cosine: Double = (normal * toViewer).sum() / (nn.squareRoot() * vv.squareRoot())
        return min(abs(cosine), 1)
    }

    /// The shared thin-film reflectance at cosθ = clamp(n̂ · v̂, 0, 1) (0 for a zero vector).
    ///
    /// The look's film ranges equal the shared ones, so the shared term never refuses (a refusal would give 0).
    private static func film(normal: SIMD3<Double>, toViewer: SIMD3<Double>, look: PrismLook) -> SIMD3<Double> {
        let nn: Double = (normal * normal).sum()
        let vv: Double = (toViewer * toViewer).sum()
        var cosine: Double = 0
        if nn >= LitShading.zeroLengthSquared, vv >= LitShading.zeroLengthSquared {
            cosine = (normal * toViewer).sum() / (nn.squareRoot() * vv.squareRoot())
        }
        let cosTheta: Double = min(max(cosine, 0), 1)
        return (try? SurfaceShading.thinFilm(cosTheta: cosTheta, thicknessNm: look.filmThicknessNm,
                                             filmIndex: look.filmIndex)) ?? .zero
    }
}
