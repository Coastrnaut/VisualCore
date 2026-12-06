// LockShading — feature R03-G06-05 T-R03G0605-010 (agent C) (FR-R03G0605-001, 002, 004, 005, 006; data-model.md
// §LockShading; research D2, D8; spec clarifications 2, 3; plan §Implementation decisions; contract
// specs/r03-g06-05-glsl-lighting-and-post-processing-v/contracts/look.md). The CPU twin of the Gradient Locksmith
// shading function `gl_shade` and the backdrop, built on the shared terms only: the base lighting of `LitShading`
// (hemisphere ambient, Lambert key, Blinn–Phong specular, zero-vector guards, luminance cap, luminance-preserving fit,
// sRGB encode), the rim emission and thin film of `SurfaceShading`, the hue wheel `HueWheel.z12`, the travelling-wave
// gain of `TravellingWave` and the shared `RadialGradient`. The GLSL mirrors it term by term (parity 2/255 per
// channel) and reads its constants from here (one owner per value).
//
// With base = `LitShading.base`, spec = `LitShading.specular` as a grey (the light's specular intensity included),
// h = `HueWheel.z12.linear(step:)` of the hue reduced into 0 … 11, cosθ = clamp(n̂ · v̂, 0, 1) (0 for a zero vector),
// rim = `SurfaceShading.rimEmission(power: glassRimPower, intensity: glassRimIntensity)`, film =
// `SurfaceShading.thinFilm(cosθ, filmThickness, filmIndex)` (0 when filmStrength is 0) and g(s) =
// `TravellingWave.gain(core: beltCore, wave: pulseAmplitude, length: pulseLength, rhythm: rhythmAmplitude,
// position: s, beat:, period: beatPeriod)`:
// - glass (wheel codes 1 … 12; the hue is the block's spoke hue): tint = glassWhite + (h − glassWhite) · glassTint;
//   capLuminance(tint · glassAlbedo · base + spec + tint · rim + film · (filmStrength · (1 − cosθ)^sheenEdgePower),
//   glassCap 0.25);
// - silver (a free wheel's handle), stem (a held peg below headHeight) and hubClosed (the closed hub):
//   capLuminance(silverColor · metalAlbedo · base + spec, metalCap 0.07);
// - gold (a geared wheel's teeth): capLuminance(goldColor · metalAlbedo · base + spec, metalCap 0.07);
// - ring (a held peg at or above headHeight; the hue is the pin's outer hue): h · pegAlbedo · base + spec +
//   h · pegCore; no cap (the glow takes it);
// - dim (an unheld peg, whole; the hue is its dim hue (inner + δ) mod 12): capLuminance(h · (pegAlbedo · base +
//   dimLevel) + spec, dimCap 0.25); no emission;
// - belt (s = uv.y, the bar's arc fraction): capLuminance(amber · (beltAlbedo · base + g(s)), beltCap 0.25);
// - hubOpen (the open hub): warm · (metalAlbedo · base + hubCore) + spec; no cap;
// with a highlight (R03-G06-06, research D6) of strength s = `SelectionHighlight.strength(highlight)` > 0, every
// class adds s · role before its cap (glass: its tint; silver, stem and hubClosed: silverColor; gold: goldColor;
// ring and dim: the hue colour h; belt: amber; hubOpen: warm), and a capped class's cap rises to
// `SelectionHighlight.raisedCap` (max(cap, 0.40)); s = 0 takes exactly the unhighlighted path, so its output is
// bit-equal to R03-G06-05's;
// then fitted to 0 … 1 by `LitShading.fitted` and sRGB-encoded (`LitShading.encode`). The backdrop is
// `RadialGradient.color(at: q)` of the look, sRGB-encoded. Nothing here allocates on the heap or reads time,
// randomness or global state.
import Foundation
import VisualCoreMath
import VisualCoreParameters
import VisualCoreScenes
import VisualCoreShaderSource

/// The CPU twin of the lit lock shading and the backdrop (data-model.md §LockShading; see the file header for the
/// formulas).
///
/// Range: any class, normal, view vector, hue, arc and beat; the look is a checked `LockLook`. Cost: O(1) per call.
/// Deterministic: pure Double arithmetic.
public enum LockShading {
    /// The untinted glass colour the block tint mixes from: (0.90, 0.90, 0.95).
    public static let glassWhite: SIMD3<Double> = SIMD3<Double>(0.90, 0.90, 0.95)
    /// The albedo factor of glass blocks: 0.30.
    public static let glassAlbedo: Double = 0.30
    /// The linear luminance cap of glass blocks, specular, rim and sheen included: 0.25.
    public static let glassCap: Double = 0.25
    /// The exponent of the sheen's edge weight (1 − cosθ)^p, which keeps the thin-film sheen at the blocks' grazing
    /// edges so a face shows its spoke's tint (Color Alchemy Spires' research I7): 8.
    public static let sheenEdgePower: Double = 8
    /// The linear colour of silver metal (handles, held peg stems, the closed hub): (0.78, 0.80, 0.85).
    public static let silverColor: SIMD3<Double> = SIMD3<Double>(0.78, 0.80, 0.85)
    /// The linear colour of gold metal (the teeth of geared wheels): (1.00, 0.80, 0.40).
    public static let goldColor: SIMD3<Double> = SIMD3<Double>(1.00, 0.80, 0.40)
    /// The albedo factor of metal and of the open hub's lit term: 0.30.
    public static let metalAlbedo: Double = 0.30
    /// The linear luminance cap of silver and gold metal, specular included: 0.07 (the probe's 0.18 let handle
    /// highlights average 0.124 on the lit frame, above the glass's 0.083 … 0.090; R03-G06-05 implementation log).
    public static let metalCap: Double = 0.07
    /// The albedo factor of the lit term of pegs (ring and dim): 0.30.
    public static let pegAlbedo: Double = 0.30
    /// The flat level of an unheld (dim) peg before its cap: 0.5.
    public static let dimLevel: Double = 0.5
    /// The linear luminance cap of a dim peg, specular included: 0.25.
    public static let dimCap: Double = 0.25
    /// The linear colour of the belts: (1.00, 0.70, 0.35), warm amber.
    public static let amber: SIMD3<Double> = SIMD3<Double>(1.00, 0.70, 0.35)
    /// The albedo factor of the lit term of the belts: 0.15.
    public static let beltAlbedo: Double = 0.15
    /// The linear luminance cap of a belt, pulse included: 0.25.
    public static let beltCap: Double = 0.25
    /// The linear colour of the open hub: (1.00, 0.92, 0.75), warm white.
    public static let warm: SIMD3<Double> = SIMD3<Double>(1.00, 0.92, 0.75)
    /// The world height at and above which a held peg's point belongs to its head ring: 0.27 (0.01 below the lowest
    /// head point 0.28 and 0.01 above the stem's top 0.26 of the R03-G06-04 peg profile).
    public static let headHeight: Double = 0.27

    /// The constants in canonical order (the look encoding's constants line): glassWhite, glassAlbedo, glassCap,
    /// sheenEdgePower, silverColor, goldColor, metalAlbedo, metalCap, pegAlbedo, dimLevel, dimCap, amber, beltAlbedo,
    /// beltCap, warm, headHeight, each colour as one `SIMD3`.
    ///
    /// Cost: O(1). Deterministic.
    static let canonicalConstants: [LookConstant] = [
        .color(glassWhite), .scalar(glassAlbedo), .scalar(glassCap), .scalar(sheenEdgePower),
        .color(silverColor), .color(goldColor), .scalar(metalAlbedo), .scalar(metalCap),
        .scalar(pegAlbedo), .scalar(dimLevel), .scalar(dimCap),
        .color(amber), .scalar(beltAlbedo), .scalar(beltCap),
        .color(warm), .scalar(headHeight),
    ]

    /// The sRGB-encoded colour 0 … 1 of a part class (see the file header); zero vectors give the guarded shared
    /// terms.
    ///
    /// - Parameters:
    ///   - partClass: The shading class (``LockPartClass``).
    ///   - normal: The surface normal n, any length.
    ///   - toViewer: The direction v from the surface to the viewer, any length.
    ///   - look: The tier's look.
    ///   - hue: The hue step (any integer, reduced mod 12): the spoke hue for glass, the pin's outer hue for a ring and
    ///     its dim hue for a dim peg; unused by every other class (0 by default).
    ///   - arc: The belt bar's arc-length fraction 0 … 1 (uv.y) for the pulse; belts only (0 by default; non-finite
    ///     counts as 0).
    ///   - beat: The integer beat, reduced mod `look.beatPeriod`; belts only (0 by default).
    ///   - highlight: The highlight gain (R03-G06-06), reduced by `SelectionHighlight.strength` to 0 … 1 (0 by
    ///     default: unhighlighted, bit-equal to R03-G06-05).
    /// - Returns: `LitShading.encode(LitShading.fitted(c))`; each channel in 0 … 1.
    /// - Complexity: O(1): a few square roots, at most four `pow` calls and five cosines or sines. Deterministic.
    public static func color(class partClass: LockPartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                             look: LockLook, hue: Int = 0, arc: Double = 0, beat: Int = 0,
                             highlight: Double = 0) -> SIMD3<Double> {
        let c: SIMD3<Double> = linear(class: partClass, normal: normal, toViewer: toViewer, look: look, hue: hue,
                                      arc: arc, beat: beat, highlight: highlight)
        return LitShading.encode(LitShading.fitted(c))
    }

    /// The linear colour c of a part class before the fit and encode (see the file header): the value whose
    /// luminance the caps bound (glass, dim and belt ≤ 0.25; silver, gold, stem and hubClosed ≤ 0.18), each raised to
    /// `SelectionHighlight.raisedCap` while highlighted.
    ///
    /// Range: channels ≥ 0 for any input (the shared terms are non-negative); ring and hubOpen may exceed 1.
    /// Parameters as ``color(class:normal:toViewer:look:hue:arc:beat:highlight:)``.
    /// Cost: O(1). Deterministic.
    public static func linear(class partClass: LockPartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                              look: LockLook, hue: Int = 0, arc: Double = 0, beat: Int = 0,
                              highlight: Double = 0) -> SIMD3<Double> {
        let strength: Double = SelectionHighlight<Int>.strength(highlight)
        guard strength > 0 else {
            return unhighlighted(class: partClass, normal: normal, toViewer: toViewer, look: look, hue: hue,
                                 arc: arc, beat: beat)
        }
        let lit: SIMD3<Double> = LitShading.base(normal: normal, toViewer: toViewer, light: look.light)
        let spec: SIMD3<Double> = SIMD3<Double>(repeating: LitShading.specular(normal: normal, toViewer: toViewer,
                                                                               light: look.light))
        switch partClass {
        case .glass:
            let tint: SIMD3<Double> = glassTint(hue: hue, look: look)
            let c: SIMD3<Double> = glassColour(tint: tint, normal: normal, toViewer: toViewer, look: look, lit: lit,
                                               spec: spec)
            return LitShading.capLuminance(c + tint * strength, cap: SelectionHighlight<Int>.raisedCap(glassCap))
        case .silver, .stem, .hubClosed:
            let c: SIMD3<Double> = silverColor * metalAlbedo * lit + spec + silverColor * strength
            return LitShading.capLuminance(c, cap: SelectionHighlight<Int>.raisedCap(metalCap))
        case .gold:
            let c: SIMD3<Double> = goldColor * metalAlbedo * lit + spec + goldColor * strength
            return LitShading.capLuminance(c, cap: SelectionHighlight<Int>.raisedCap(metalCap))
        case .ring:
            let h: SIMD3<Double> = hueColor(hue)
            return h * pegAlbedo * lit + spec + h * look.pegCore + h * strength
        case .dim:
            let d: SIMD3<Double> = hueColor(hue)
            let c: SIMD3<Double> = d * (pegAlbedo * lit + SIMD3<Double>(repeating: dimLevel)) + spec + d * strength
            return LitShading.capLuminance(c, cap: SelectionHighlight<Int>.raisedCap(dimCap))
        case .belt:
            let gain: Double = beltGain(look: look, arc: arc, beat: beat)
            let c: SIMD3<Double> = amber * (beltAlbedo * lit + SIMD3<Double>(repeating: gain)) + amber * strength
            return LitShading.capLuminance(c, cap: SelectionHighlight<Int>.raisedCap(beltCap))
        case .hubOpen:
            return warm * (metalAlbedo * lit + SIMD3<Double>(repeating: look.hubCore)) + spec + warm * strength
        }
    }

    /// The clue overload of ``color(class:normal:toViewer:look:hue:arc:beat:highlight:)`` (R03-G06-07, research D4):
    /// the linear colour times 1 − `LockClueSet.darkening` · `clueCoverage` (clamped to 0 … 1; non-finite counts as 0)
    /// before the fit and encode. Coverage 0 gives output bit-equal to the plain overload.
    ///
    /// Range: as the plain overload. Cost: O(1) plus the plain shading. Deterministic.
    public static func color(class partClass: LockPartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                             look: LockLook, hue: Int = 0, arc: Double = 0, beat: Int = 0,
                             highlight: Double = 0, clueCoverage: Double) -> SIMD3<Double> {
        let c: SIMD3<Double> = linear(class: partClass, normal: normal, toViewer: toViewer, look: look, hue: hue,
                                      arc: arc, beat: beat, highlight: highlight, clueCoverage: clueCoverage)
        return LitShading.encode(LitShading.fitted(c))
    }

    /// The clue overload of ``linear(class:normal:toViewer:look:hue:arc:beat:highlight:)`` (R03-G06-07): the plain
    /// linear colour (its cap already applied) times 1 − `LockClueSet.darkening` · `clueCoverage` (clamped to 0 … 1;
    /// non-finite counts as 0). Coverage 0 returns the plain linear colour bit for bit.
    ///
    /// Range: as the plain overload, each channel scaled by 0.55 … 1. Cost: O(1). Deterministic.
    public static func linear(class partClass: LockPartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                              look: LockLook, hue: Int = 0, arc: Double = 0, beat: Int = 0,
                              highlight: Double = 0, clueCoverage: Double) -> SIMD3<Double> {
        let c: SIMD3<Double> = linear(class: partClass, normal: normal, toViewer: toViewer, look: look, hue: hue,
                                      arc: arc, beat: beat, highlight: highlight)
        let coverage: Double = clueCoverage.isFinite ? min(max(clueCoverage, 0), 1) : 0
        guard coverage > 0 else { return c }
        return c * (1 - LockClueSet.darkening * coverage)
    }

    /// The hue-clue coverage 0 … 1 of a part class at world point `position` with normal `normal` (R03-G06-07,
    /// clarifications 1 and 3): for a glass block, a ring or a dim peg (`LockClueSet.carriesClue`) the shared
    /// `HueGlyphClue.coverage` of hue `hue` reduced into 0 … 11, with the class's `LockClueSet.cell(for:)` and
    /// `LockClueSet.antialias`; 0 for every other class.
    ///
    /// Range: 0 … 1; non-finite input gives 0. Cost: O(1), one shared clue evaluation. Deterministic.
    public static func clueCoverage(_ partClass: LockPartClass, position: SIMD3<Double>, normal: SIMD3<Double>,
                                    hue: Int) -> Double {
        guard LockClueSet.carriesClue(partClass), let cell = LockClueSet.cell(for: partClass) else { return 0 }
        let step: Int = ((hue % 12) + 12) % 12
        let coverage: Double = HueGlyphClue.coverage(position: position, normal: normal, cell: cell,
                                                     wheelStep: Double(step), antialias: LockClueSet.antialias)
        return coverage.isFinite ? min(max(coverage, 0), 1) : 0
    }

    /// The R03-G06-05 linear colour, unchanged (the highlight-free path of
    /// ``linear(class:normal:toViewer:look:hue:arc:beat:highlight:)``).
    ///
    /// Range and cost as that function. Deterministic.
    static func unhighlighted(class partClass: LockPartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                              look: LockLook, hue: Int, arc: Double, beat: Int) -> SIMD3<Double> {
        let lit: SIMD3<Double> = LitShading.base(normal: normal, toViewer: toViewer, light: look.light)
        let spec: SIMD3<Double> = SIMD3<Double>(repeating: LitShading.specular(normal: normal, toViewer: toViewer,
                                                                               light: look.light))
        switch partClass {
        case .glass:
            let c: SIMD3<Double> = glassColour(tint: glassTint(hue: hue, look: look), normal: normal,
                                               toViewer: toViewer, look: look, lit: lit, spec: spec)
            return LitShading.capLuminance(c, cap: glassCap)
        case .silver, .stem, .hubClosed:
            return LitShading.capLuminance(silverColor * metalAlbedo * lit + spec, cap: metalCap)
        case .gold:
            return LitShading.capLuminance(goldColor * metalAlbedo * lit + spec, cap: metalCap)
        case .ring:
            let h: SIMD3<Double> = hueColor(hue)
            return h * pegAlbedo * lit + spec + h * look.pegCore
        case .dim:
            let d: SIMD3<Double> = hueColor(hue)
            let c: SIMD3<Double> = d * (pegAlbedo * lit + SIMD3<Double>(repeating: dimLevel)) + spec
            return LitShading.capLuminance(c, cap: dimCap)
        case .belt:
            let gain: Double = beltGain(look: look, arc: arc, beat: beat)
            let c: SIMD3<Double> = amber * (beltAlbedo * lit + SIMD3<Double>(repeating: gain))
            return LitShading.capLuminance(c, cap: beltCap)
        case .hubOpen:
            return warm * (metalAlbedo * lit + SIMD3<Double>(repeating: look.hubCore)) + spec
        }
    }

    /// The belt's emissive gain at arc fraction `arc` and `beat`: the shared `TravellingWave.gain(core: beltCore,
    /// wave: pulseAmplitude, length: pulseLength, rhythm: rhythmAmplitude, position: arc, beat:, period:
    /// beatPeriod)`.
    ///
    /// Range: beltCore · (1 ± (pulseAmplitude + rhythmAmplitude)), so 0.2 … 1.8 times the core at most; a non-finite
    /// `arc` counts as 0. Per beat it changes by at most `TravellingWave.maxStep` of the same values.
    /// Cost: O(1): two sines. Deterministic.
    public static func beltGain(look: LockLook, arc: Double, beat: Int) -> Double {
        TravellingWave.gain(core: look.beltCore, wave: look.pulseAmplitude, length: look.pulseLength,
                            rhythm: look.rhythmAmplitude, position: arc, beat: beat, period: look.beatPeriod)
    }

    /// The linear backdrop colour at normalised distance `q` from the lock's projected centre:
    /// `look.backdrop.color(at: q)`.
    ///
    /// Range: any q (non-finite counts as 0, q ≥ the radius gives the outer colour); each channel ≤ 0.05 for a
    /// checked look. Cost: O(1): one `pow`. Deterministic.
    public static func backdrop(q: Double, look: LockLook) -> SIMD3<Double> {
        look.backdrop.color(at: q)
    }

    /// The sRGB-encoded backdrop colour 0 … 1 at `q`: `LitShading.encode(backdrop(q:look:))`.
    ///
    /// Range and determinism as ``backdrop(q:look:)``. Cost: O(1): at most four `pow` calls.
    public static func backdropColor(q: Double, look: LockLook) -> SIMD3<Double> {
        LitShading.encode(backdrop(q: q, look: look))
    }

    /// The linear wheel colour of hue `hue` reduced into 0 … 11: `HueWheel.z12.linear(step:)`.
    ///
    /// Range: any integer. Cost: O(1). Deterministic.
    public static func hueColor(_ hue: Int) -> SIMD3<Double> {
        HueWheel.z12.linear(wrapping: hue)
    }

    /// The block tint of hue `hue`: glassWhite + (hue colour − glassWhite) · look.glassTint.
    ///
    /// Range: any integer hue. Cost: O(1). Deterministic.
    public static func glassTint(hue: Int, look: LockLook) -> SIMD3<Double> {
        GlassShading.tint(white: glassWhite, colour: hueColor(hue), share: look.glassTint)
    }

    /// The uncapped glass colour (`GlassShading.colour` at `glassAlbedo`, the look's rim and film and
    /// `sheenEdgePower`). Cost: O(1). Deterministic.
    static func glassColour(tint: SIMD3<Double>, normal: SIMD3<Double>, toViewer: SIMD3<Double>, look: LockLook,
                            lit: SIMD3<Double>, spec: SIMD3<Double>) -> SIMD3<Double> {
        GlassShading.colour(tint: tint, albedo: glassAlbedo, lit: lit, specular: spec, normal: normal,
                            toViewer: toViewer, rimPower: look.glassRimPower, rimIntensity: look.glassRimIntensity,
                            thicknessNm: look.filmThickness, filmIndex: look.filmIndex,
                            filmStrength: look.filmStrength, edgePower: sheenEdgePower)
    }

    /// cosθ = clamp(n̂ · v̂, 0, 1); 0 when either vector's squared length is below `LitShading.zeroLengthSquared`.
    ///
    /// Cost: O(1): two square roots. Deterministic.
    static func facing(normal: SIMD3<Double>, toViewer: SIMD3<Double>) -> Double {
        GlassShading.facing(normal: normal, toViewer: toViewer)
    }

    /// The shared rim emission of the glass, or 0 if the shared term refuses (never for a checked look:
    /// glassRimPower 0.5 … 16 and glassRimIntensity 0 … 4 lie within its ranges) or for a zero vector.
    ///
    /// Cost: O(1): two square roots and one `pow`. Deterministic.
    static func rimTerm(normal: SIMD3<Double>, toViewer: SIMD3<Double>, look: LockLook) -> Double {
        GlassShading.rim(normal: normal, toViewer: toViewer, power: look.glassRimPower,
                         intensity: look.glassRimIntensity)
    }

    /// The shared thin-film reflectance at `cosTheta`, or zero when the look's film strength is 0 or the shared term
    /// refuses (never for a checked look: filmThickness 100 … 1,000 and filmIndex 1.2 … 2.0 are its ranges).
    ///
    /// Range: each channel 0 … 1. Cost: O(1): one square root and three cosines. Deterministic.
    static func film(cosTheta: Double, look: LockLook) -> SIMD3<Double> {
        GlassShading.film(cosTheta: cosTheta, thicknessNm: look.filmThickness, filmIndex: look.filmIndex,
                          strength: look.filmStrength)
    }
}
