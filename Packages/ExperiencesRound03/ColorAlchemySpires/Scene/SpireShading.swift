// SpireShading — feature R03-G05-05 T-R03G0505-012 (agent C) (FR-R03G0505-001, 002, 004, 006; data-model.md
// §SpireShading; research D3, D8, D10; spec clarification 3; plan §Implementation decisions; contract
// specs/r03-g05-05-glsl-lighting-and-post-processing-v/contracts/look.md). The CPU twin of the Color Alchemy Spires
// shading function `cas_shade` and the backdrop `cas_backdrop`, built on the shared terms only: the base lighting of
// `LitShading` (hemisphere ambient, Lambert key, Blinn–Phong specular, zero-vector guards, luminance, luminance cap,
// luminance-preserving fit, sRGB encode), the rim emission and thin film of `SurfaceShading`, the hue wheel
// `HueWheel.z12`, the travelling-wave gain of `TravellingWave` and the shared `RadialGradient`. The GLSL mirrors it
// term by term (parity 2/255 per channel) and reads its constants from here (one owner per value).
//
// With base = `LitShading.base`, spec = `LitShading.specular` as a grey (the light's specular intensity included),
// h = `HueWheel.z12.linear(step:)` of the hue reduced into 0 … 11, cosθ = clamp(n̂ · v̂, 0, 1) (0 for a zero vector),
// rim = `SurfaceShading.rimEmission(power: glassRimPower, intensity: glassRimIntensity)`, film =
// `SurfaceShading.thinFilm(cosθ, filmThickness, filmIndex)` (0 when filmStrength is 0) and g(a) =
// `TravellingWave.gain(core: beamCore, wave: pulseAmplitude, length: pulseLength, rhythm: rhythmAmplitude,
// position: a, beat:, period: beatPeriod)`:
// - stone (bases, tray pads): capLuminance(stoneColor · stoneAlbedo · base + spec, stoneCap 0.18);
// - glass (discs; the hue is the kind's turn): tint = glassWhite + (h − glassWhite) · glassTint;
//   capLuminance(tint · glassAlbedo · base + spec + tint · rim + film · (filmStrength · (1 − cosθ)^sheenEdgePower),
//   glassCap 0.25);
// - tip (the fixed spire's tip): capLuminance(tipColor · tipAlbedo · base + spec, tipCap 0.25);
// - rock: capLuminance(rockColor · rockAlbedo · base + spec, rockCap 0.08);
// - beam, emitter, receiver, held: h · beamAlbedo · base + h · g(a) with a = arc (beam), 0 (emitter), 1 (receiver);
//   no cap (the glow takes it); the hue is the segment's (beam), the source (emitter) or the target (receiver);
// - beam, emitter, receiver, dim: capLuminance(h · (beamAlbedo · base + dimLevel) + spec, dimCap 0.25) (clarification
//   3: the specular is under the cap; no gain term, so a dim beam never pulses);
// with a highlight (R03-G05-06, research D5) of strength s = `SelectionHighlight.strength(highlight)` > 0, every
// class adds s · role (stoneColor, the glass tint, tipColor, rockColor, or the hue colour h of a beam class) before
// its cap, and a capped class's cap rises to `SelectionHighlight.cap` 0.40 (a held beam has no cap); s = 0 takes
// exactly the unhighlighted path, so its output is bit-equal to R03-G05-05's;
// then fitted to 0 … 1 by `LitShading.fitted` and sRGB-encoded (`LitShading.encode`). The backdrop is
// `RadialGradient.color(at: q)` of the look, sRGB-encoded. Nothing here allocates on the heap or reads time,
// randomness or global state.
import Foundation
import VisualCoreParameters
import VisualCoreScenes
import VisualCoreShaderSource

/// The CPU twin of the lit spire shading and the backdrop (data-model.md §SpireShading; see the file header for the
/// formulas).
///
/// Range: any class, normal, view vector, hue, arc and beat; the look is a checked `SpireLook`. Cost: O(1) per call.
/// Deterministic: pure Double arithmetic.
public enum SpireShading {
    /// The linear colour of stone (plinth and fixed bases, tray pads): (0.80, 0.86, 1.00), a pale cool grey.
    public static let stoneColor: SIMD3<Double> = SIMD3<Double>(0.80, 0.86, 1.00)
    /// The albedo factor of stone: 0.30.
    public static let stoneAlbedo: Double = 0.30
    /// The linear luminance cap of stone, specular included: 0.18.
    public static let stoneCap: Double = 0.18
    /// The untinted glass colour the disc tint mixes from: (0.90, 0.90, 0.95).
    public static let glassWhite: SIMD3<Double> = SIMD3<Double>(0.90, 0.90, 0.95)
    /// The albedo factor of glass discs: 0.30.
    public static let glassAlbedo: Double = 0.30
    /// The linear luminance cap of glass discs, specular, rim and sheen included (clarification 3): 0.25.
    public static let glassCap: Double = 0.25
    /// The exponent of the sheen's edge weight (1 − cosθ)^p, which keeps the thin-film sheen at the disc's grazing
    /// edges so the face shows its turn's tint (research I7): 8.
    public static let sheenEdgePower: Double = 8
    /// The linear colour of a fixed spire's tip: (1.00, 0.85, 0.45), gold.
    public static let tipColor: SIMD3<Double> = SIMD3<Double>(1.00, 0.85, 0.45)
    /// The albedo factor of the tip: 0.35.
    public static let tipAlbedo: Double = 0.35
    /// The linear luminance cap of the tip, specular included: 0.25.
    public static let tipCap: Double = 0.25
    /// The linear colour of rocks: (0.45, 0.40, 0.38), a warm dark grey.
    public static let rockColor: SIMD3<Double> = SIMD3<Double>(0.45, 0.40, 0.38)
    /// The albedo factor of rocks: 0.25.
    public static let rockAlbedo: Double = 0.25
    /// The linear luminance cap of rocks, specular included: 0.08.
    public static let rockCap: Double = 0.08
    /// The albedo factor of the lit (non-emissive) term of beams, emitters and receivers: 0.15.
    public static let beamAlbedo: Double = 0.15
    /// The flat emissive level of a dim (unheld) beam before its cap: 0.6.
    public static let dimLevel: Double = 0.6
    /// The linear luminance cap of a dim beam, emitter or receiver, specular included: 0.25.
    public static let dimCap: Double = 0.25

    /// The constants in canonical order (the look encoding's constants line): stoneColor, stoneAlbedo, stoneCap,
    /// glassWhite, glassAlbedo, glassCap, sheenEdgePower, tipColor, tipAlbedo, tipCap, rockColor, rockAlbedo, rockCap,
    /// beamAlbedo, dimLevel, dimCap, each colour as one `SIMD3`.
    ///
    /// Cost: O(1). Deterministic.
    static let canonicalConstants: [Constant] = [
        .color(stoneColor), .scalar(stoneAlbedo), .scalar(stoneCap),
        .color(glassWhite), .scalar(glassAlbedo), .scalar(glassCap), .scalar(sheenEdgePower),
        .color(tipColor), .scalar(tipAlbedo), .scalar(tipCap),
        .color(rockColor), .scalar(rockAlbedo), .scalar(rockCap),
        .scalar(beamAlbedo), .scalar(dimLevel), .scalar(dimCap),
    ]

    /// One constant of ``canonicalConstants``: a colour or a scalar.
    enum Constant: Sendable, Equatable {
        /// A linear RGB colour.
        case color(SIMD3<Double>)
        /// A scalar.
        case scalar(Double)
    }

    /// The sRGB-encoded colour 0 … 1 of a part class (see the file header); zero vectors give the guarded shared
    /// terms.
    ///
    /// - Parameters:
    ///   - partClass: The shading class (stone, glass, tip, rock, beam, emitter or receiver).
    ///   - normal: The surface normal n, any length.
    ///   - toViewer: The direction v from the surface to the viewer, any length.
    ///   - look: The tier's look.
    ///   - hue: The hue step (any integer, reduced mod 12): the kind's turn for glass, the segment hue for a beam, the
    ///     source for an emitter and the target for a receiver; unused by stone, tip and rock (0 by default).
    ///   - arc: The beam tube's arc-length fraction 0 … 1 (uv.y) for the pulse; held beams only (0 by default;
    ///     non-finite counts as 0). Emitters use 0 and receivers 1 whatever is passed.
    ///   - beat: The integer beat, reduced mod `look.beatPeriod` (held beam classes only; 0 by default).
    ///   - held: True when the beam holds (`SpireBeamUniform.held`); beam classes only (true by default).
    ///   - highlight: The highlight gain (R03-G05-06), reduced by `SelectionHighlight.strength` to 0 … 1 (0 by
    ///     default: unhighlighted, bit-equal to R03-G05-05).
    /// - Returns: `LitShading.encode(LitShading.fitted(c))`; each channel in 0 … 1.
    /// - Complexity: O(1): a few square roots, at most five `pow` calls and five cosines or sines. Deterministic.
    public static func color(_ partClass: SpirePartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                             look: SpireLook, hue: Int = 0, arc: Double = 0, beat: Int = 0,
                             held: Bool = true, highlight: Double = 0) -> SIMD3<Double> {
        let c: SIMD3<Double> = linear(partClass, normal: normal, toViewer: toViewer, look: look, hue: hue, arc: arc,
                                      beat: beat, held: held, highlight: highlight)
        return LitShading.encode(LitShading.fitted(c))
    }

    /// The linear colour c of a part class before the fit and encode (see the file header): the value whose
    /// luminance the caps bound (stone ≤ 0.18, glass, tip and dim beam classes ≤ 0.25, rock ≤ 0.08; each raised to
    /// `SelectionHighlight.cap` 0.40 while highlighted).
    ///
    /// Range: channels ≥ 0 for any input (the shared terms are non-negative); a held beam class may exceed 1.
    /// Parameters as ``color(_:normal:toViewer:look:hue:arc:beat:held:highlight:)``.
    /// Cost: O(1). Deterministic.
    public static func linear(_ partClass: SpirePartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                              look: SpireLook, hue: Int = 0, arc: Double = 0, beat: Int = 0,
                              held: Bool = true, highlight: Double = 0) -> SIMD3<Double> {
        let strength: Double = SelectionHighlight<Int>.strength(highlight)
        guard strength > 0 else {
            return unhighlighted(partClass, normal: normal, toViewer: toViewer, look: look, hue: hue, arc: arc,
                                 beat: beat, held: held)
        }
        let lit: SIMD3<Double> = LitShading.base(normal: normal, toViewer: toViewer, light: look.light)
        let spec: SIMD3<Double> = SIMD3<Double>(repeating: LitShading.specular(normal: normal, toViewer: toViewer,
                                                                               light: look.light))
        let cap: Double = SelectionHighlight<Int>.cap
        switch partClass {
        case .stone:
            let c: SIMD3<Double> = stoneColor * stoneAlbedo * lit + spec + stoneColor * strength
            return LitShading.capLuminance(c, cap: max(stoneCap, cap))
        case .glass:
            let tint: SIMD3<Double> = glassTint(hue: hue, look: look)
            let base: SIMD3<Double> = unhighlightedGlass(tint: tint, normal: normal, toViewer: toViewer, look: look,
                                                         lit: lit, spec: spec)
            return LitShading.capLuminance(base + tint * strength, cap: max(glassCap, cap))
        case .tip:
            let c: SIMD3<Double> = tipColor * tipAlbedo * lit + spec + tipColor * strength
            return LitShading.capLuminance(c, cap: max(tipCap, cap))
        case .rock:
            let c: SIMD3<Double> = rockColor * rockAlbedo * lit + spec + rockColor * strength
            return LitShading.capLuminance(c, cap: max(rockCap, cap))
        case .beam, .emitter, .receiver:
            let h: SIMD3<Double> = hueColor(hue)
            guard held else {
                let c: SIMD3<Double> = h * (beamAlbedo * lit + SIMD3<Double>(repeating: dimLevel)) + spec
                return LitShading.capLuminance(c + h * strength, cap: max(dimCap, cap))
            }
            return unhighlighted(partClass, normal: normal, toViewer: toViewer, look: look, hue: hue, arc: arc,
                                 beat: beat, held: true) + h * strength
        }
    }

    /// The clue overload of ``color(_:normal:toViewer:look:hue:arc:beat:held:highlight:)`` (R03-G05-07, research
    /// D4): the linear colour times 1 − `SpireClueSet.darkening` · `clueCoverage` (clamped to 0 … 1; non-finite
    /// counts as 0), then fitted and encoded. Coverage 0 gives output bit-equal to the plain overload.
    ///
    /// Range: as the plain overload. Cost: O(1) plus the plain shading. Deterministic.
    public static func color(_ partClass: SpirePartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                             look: SpireLook, hue: Int = 0, arc: Double = 0, beat: Int = 0,
                             held: Bool = true, highlight: Double = 0, clueCoverage: Double) -> SIMD3<Double> {
        let c: SIMD3<Double> = linear(partClass, normal: normal, toViewer: toViewer, look: look, hue: hue, arc: arc,
                                      beat: beat, held: held, highlight: highlight, clueCoverage: clueCoverage)
        return LitShading.encode(LitShading.fitted(c))
    }

    /// The clue overload of ``linear(_:normal:toViewer:look:hue:arc:beat:held:highlight:)`` (R03-G05-07): the plain
    /// linear colour times 1 − `SpireClueSet.darkening` · `clueCoverage` (clamped to 0 … 1; non-finite counts as 0).
    /// Coverage 0 returns the plain linear colour bit for bit.
    ///
    /// Range: as the plain overload, each channel scaled by 0.55 … 1. Cost: O(1). Deterministic.
    public static func linear(_ partClass: SpirePartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                              look: SpireLook, hue: Int = 0, arc: Double = 0, beat: Int = 0,
                              held: Bool = true, highlight: Double = 0, clueCoverage: Double) -> SIMD3<Double> {
        let c: SIMD3<Double> = linear(partClass, normal: normal, toViewer: toViewer, look: look, hue: hue, arc: arc,
                                      beat: beat, held: held, highlight: highlight)
        let coverage: Double = clueCoverage.isFinite ? min(max(clueCoverage, 0), 1) : 0
        guard coverage > 0 else { return c }
        return c * (1 - SpireClueSet.darkening * coverage)
    }

    /// The hue-clue coverage 0 … 1 of a part class at world point `position` with normal `normal` (R03-G05-07,
    /// clarification 1): for a beam, emitter or receiver (`SpireClueSet.carriesClue`) the shared
    /// `HueGlyphClue.coverage` of hue `hue` reduced into 0 … 11 with `SpireClueSet.cell` and `antialias`; 0 for
    /// stone, glass, tip and rock.
    ///
    /// Range: 0 … 1; non-finite input gives 0. Cost: O(1), one shared clue evaluation. Deterministic.
    public static func clueCoverage(_ partClass: SpirePartClass, position: SIMD3<Double>, normal: SIMD3<Double>,
                                    hue: Int) -> Double {
        guard SpireClueSet.carriesClue(partClass) else { return 0 }
        let step: Int = ((hue % 12) + 12) % 12
        let coverage: Double = HueGlyphClue.coverage(position: position, normal: normal, cell: SpireClueSet.cell,
                                                     wheelStep: Double(step), antialias: SpireClueSet.antialias)
        return coverage.isFinite ? min(max(coverage, 0), 1) : 0
    }

    /// The glass colour before its cap: tint · glassAlbedo · base + spec + tint · rim + the edge sheen.
    ///
    /// Cost: O(1). Deterministic.
    static func unhighlightedGlass(tint: SIMD3<Double>, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                                   look: SpireLook, lit: SIMD3<Double>, spec: SIMD3<Double>) -> SIMD3<Double> {
        let cosine: Double = facing(normal: normal, toViewer: toViewer)
        let rim: Double = rimTerm(normal: normal, toViewer: toViewer, look: look)
        let edge: Double = Foundation.pow(1 - cosine, sheenEdgePower)
        let sheen: SIMD3<Double> = film(cosTheta: cosine, look: look) * (look.filmStrength * edge)
        return tint * glassAlbedo * lit + spec + tint * rim + sheen
    }

    /// The R03-G05-05 linear colour (no highlight), unchanged term by term.
    ///
    /// Cost: O(1). Deterministic.
    static func unhighlighted(_ partClass: SpirePartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                              look: SpireLook, hue: Int, arc: Double, beat: Int, held: Bool) -> SIMD3<Double> {
        let lit: SIMD3<Double> = LitShading.base(normal: normal, toViewer: toViewer, light: look.light)
        let highlight: SIMD3<Double> = SIMD3<Double>(repeating: LitShading.specular(normal: normal,
                                                                                    toViewer: toViewer,
                                                                                    light: look.light))
        switch partClass {
        case .stone:
            return LitShading.capLuminance(stoneColor * stoneAlbedo * lit + highlight, cap: stoneCap)
        case .glass:
            let tint: SIMD3<Double> = glassTint(hue: hue, look: look)
            let cosine: Double = facing(normal: normal, toViewer: toViewer)
            let rim: Double = rimTerm(normal: normal, toViewer: toViewer, look: look)
            let edge: Double = Foundation.pow(1 - cosine, sheenEdgePower)
            let sheen: SIMD3<Double> = film(cosTheta: cosine, look: look) * (look.filmStrength * edge)
            let c: SIMD3<Double> = tint * glassAlbedo * lit + highlight + tint * rim + sheen
            return LitShading.capLuminance(c, cap: glassCap)
        case .tip:
            return LitShading.capLuminance(tipColor * tipAlbedo * lit + highlight, cap: tipCap)
        case .rock:
            return LitShading.capLuminance(rockColor * rockAlbedo * lit + highlight, cap: rockCap)
        case .beam, .emitter, .receiver:
            let h: SIMD3<Double> = hueColor(hue)
            guard held else {
                let c: SIMD3<Double> = h * (beamAlbedo * lit + SIMD3<Double>(repeating: dimLevel)) + highlight
                return LitShading.capLuminance(c, cap: dimCap)
            }
            let position: Double
            switch partClass {
            case .emitter: position = 0
            case .receiver: position = 1
            default: position = arc
            }
            return h * beamAlbedo * lit + h * beamGain(look: look, arc: position, beat: beat)
        }
    }

    /// The held beam's emissive gain at arc fraction `arc` and `beat`: the shared `TravellingWave.gain(core:
    /// beamCore, wave: pulseAmplitude, length: pulseLength, rhythm: rhythmAmplitude, position: arc, beat:, period:
    /// beatPeriod)`.
    ///
    /// Range: beamCore · (1 ± (pulseAmplitude + rhythmAmplitude)), so 0.2 … 1.8 times the core at most; a non-finite
    /// `arc` counts as 0. Per beat it changes by at most `TravellingWave.maxStep` of the same values.
    /// Cost: O(1): two sines. Deterministic.
    public static func beamGain(look: SpireLook, arc: Double, beat: Int) -> Double {
        TravellingWave.gain(core: look.beamCore, wave: look.pulseAmplitude, length: look.pulseLength,
                            rhythm: look.rhythmAmplitude, position: arc, beat: beat, period: look.beatPeriod)
    }

    /// The linear backdrop colour at normalised distance `q` from the scene's projected centre:
    /// `look.backdrop.color(at: q)`.
    ///
    /// Range: any q (non-finite counts as 0, q ≥ the radius gives the outer colour); each channel ≤ 0.05 for a
    /// checked look. Cost: O(1): one `pow`. Deterministic.
    public static func backdrop(q: Double, look: SpireLook) -> SIMD3<Double> {
        look.backdrop.color(at: q)
    }

    /// The sRGB-encoded backdrop colour 0 … 1 at `q`: `LitShading.encode(backdrop(q:look:))`.
    ///
    /// Range and determinism as ``backdrop(q:look:)``. Cost: O(1): at most four `pow` calls.
    public static func backdropColor(q: Double, look: SpireLook) -> SIMD3<Double> {
        LitShading.encode(backdrop(q: q, look: look))
    }

    /// The linear wheel colour of hue `hue` reduced into 0 … 11: `HueWheel.z12.linear(step:)`.
    ///
    /// Range: any integer. Cost: O(1). Deterministic.
    public static func hueColor(_ hue: Int) -> SIMD3<Double> {
        let step: Int = ((hue % 12) + 12) % 12
        return HueWheel.z12.linear(step: Double(step))
    }

    /// The disc tint of hue `hue`: glassWhite + (hue colour − glassWhite) · look.glassTint.
    ///
    /// Range: any integer hue. Cost: O(1). Deterministic.
    public static func glassTint(hue: Int, look: SpireLook) -> SIMD3<Double> {
        glassWhite + (hueColor(hue) - glassWhite) * look.glassTint
    }

    /// cosθ = clamp(n̂ · v̂, 0, 1); 0 when either vector's squared length is below `LitShading.zeroLengthSquared`.
    ///
    /// Cost: O(1): two square roots. Deterministic.
    static func facing(normal: SIMD3<Double>, toViewer: SIMD3<Double>) -> Double {
        let nn: Double = (normal * normal).sum()
        let vv: Double = (toViewer * toViewer).sum()
        guard nn >= LitShading.zeroLengthSquared, vv >= LitShading.zeroLengthSquared, nn.isFinite, vv.isFinite else {
            return 0
        }
        let cosine: Double = (normal * toViewer).sum() / (nn.squareRoot() * vv.squareRoot())
        guard cosine.isFinite else { return 0 }
        return min(max(cosine, 0), 1)
    }

    /// The shared rim emission of the glass, or 0 if the shared term refuses (never for a checked look:
    /// glassRimPower 0.5 … 16 and glassRimIntensity 0 … 4 lie within its ranges) or for a zero vector.
    ///
    /// Cost: O(1): two square roots and one `pow`. Deterministic.
    static func rimTerm(normal: SIMD3<Double>, toViewer: SIMD3<Double>, look: SpireLook) -> Double {
        do throws(SurfaceShadingError) {
            return try SurfaceShading.rimEmission(normal: normal, toViewer: toViewer, power: look.glassRimPower,
                                                  intensity: look.glassRimIntensity)
        } catch {
            return 0
        }
    }

    /// The shared thin-film reflectance at `cosTheta`, or zero when the look's film strength is 0 or the shared term
    /// refuses (never for a checked look: filmThickness 100 … 1,000 and filmIndex 1.2 … 2.0 are its ranges).
    ///
    /// Range: each channel 0 … 1. Cost: O(1): one square root and three cosines. Deterministic.
    static func film(cosTheta: Double, look: SpireLook) -> SIMD3<Double> {
        guard look.filmStrength > 0 else { return .zero }
        do throws(SurfaceShadingError) {
            return try SurfaceShading.thinFilm(cosTheta: cosTheta, thicknessNm: look.filmThickness,
                                               filmIndex: look.filmIndex)
        } catch {
            return .zero
        }
    }
}
