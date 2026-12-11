// FountainShading — feature R03-G07-05 T-R03G0705-009 (agent C) (FR-R03G0705-001, 002, 003, 005, 006, 007, 008;
// data-model.md §FountainShading; research D2, D6, D8, D10; spec clarifications 2, 3; plan §Implementation
// decisions; contract specs/r03-g07-05-glsl-lighting-and-post-processing-v/contracts/look.md). The CPU twin of the
// Bessel Fountain shading function `bf_shade` and the backdrop, built on the shared terms only: the base lighting of
// `LitShading` (hemisphere ambient, Lambert key, Blinn–Phong specular, zero-vector guards, luminance cap,
// luminance-preserving fit, sRGB encode), the rim emission through `GlassShading.rim` (the non-throwing
// `SurfaceShading.rimEmission`), the glass composition `GlassShading.colour` and `GlassShading.tint`, the
// travelling-wave gain of `TravellingWave` and the shared `RadialGradient`. The GLSL mirrors it term by term (parity
// 2/255 per channel) and reads its constants from here (one owner per value).
//
// With base = `LitShading.base`, spec = `LitShading.specular` as a grey (the light's specular intensity included),
// rim = `GlassShading.rim(power: waterRimPower, intensity: waterRimIntensity)`, t the sheet's height ramp (uv.x of the
// sheet's lit copy, clamped to 0 … 1) and g the ripple gain (``FountainShading/ripple(radius:look:beat:)``):
// - water: waterTint · waterAlbedo · base + spec + waterTint · rim + waterTint · (glowBase + glowSpan · t) · g; no cap
//   (the look keeps the not-rising peak below the glow threshold, research D10);
// - waterRising: the same with (glowBase + glowSpan · t) · risingGain · g;
// - metal and tileUnused: capLuminance(silver · metalAlbedo · base + spec, metalCap 0.07);
// - crownPassed: gold · (crownAlbedo · base + crownCore) + spec; no cap (the glow takes it);
// - crownDim: capLuminance(gold · (crownAlbedo · base + dimLevel) + spec, dimCap 0.25); no emission;
// - lidClear: capLuminance(`GlassShading.colour`(tint: frostedWhite, albedo: glassAlbedo, the look's rim, film
//   filmThickness at filmIndex with strength lidSheen and edge power sheenEdgePower), glassCap 0.25);
// - lidTouched: the same with tint `GlassShading.tint(white: frostedWhite, colour: lidAmber, share: lidTint)`;
// - modeBead, beadPositive, beadNegative: capLuminance(c · (beadAlbedo · base + beadCore) + spec, beadCap 0.25) with
//   c = cool, cyan or magenta;
// - tileUsed: capLuminance(tileAmber · (metalAlbedo · base + pumpCore) + spec, tileCap 0.25);
// with a highlight (R03-G07-06, research D6) of strength s = `SelectionHighlight.strength(highlight)` > 0, every
// class adds s · role before its cap (water and waterRising: waterTint; metal and tileUnused: silver; crownPassed
// and crownDim: gold; lidClear: frostedWhite; lidTouched: the lid tint; modeBead: cool; beadPositive: cyan;
// beadNegative: magenta; tileUsed: tileAmber), a capped class's cap rises to `SelectionHighlight.raisedCap`
// (max(cap, 0.40)), and an uncapped class whose sum reaches linear luminance 1, which the fit would draw white, shows
// its role at full saturation instead (`saturatedIfWhite`: a passed crown turns from white to deep gold); s = 0 takes
// exactly the unhighlighted path, so its output is bit-equal to R03-G07-05's;
// then fitted to 0 … 1 by `LitShading.fitted` and sRGB-encoded (`LitShading.encode`). The backdrop is
// `RadialGradient.color(at: q)` of the look, sRGB-encoded. The constants are the probe's (T-R03G0705-002); a retune
// changes one named constant here and the look digest. Nothing here allocates on the heap or reads time, randomness
// or global state.
// R03-G08-06 T-R03G0806-007 (agent C1) (research D8, lift M7): `saturatedIfWhite` forwards to the shared
// `LitShading.saturatedIfWhite(_:role:)` (byte-equal body); the public symbol stays for its callers.
import Foundation
import VisualCoreMath
import VisualCoreParameters
import VisualCoreScenes
import VisualCoreShaderSource

/// The CPU twin of the lit fountain shading and the backdrop (data-model.md §FountainShading; see the file header
/// for the formulas).
///
/// Range: any class, normal, view vector, ramp, ripple gain, radius and beat; the look is a checked `FountainLook`.
/// Cost: O(1) per call. Deterministic: pure Double arithmetic.
public enum FountainShading {
    /// The linear colour of silver metal (rim, plinths, locks, columns, unused pump tiles): (0.78, 0.80, 0.85).
    public static let silver: SIMD3<Double> = SIMD3<Double>(0.78, 0.80, 0.85)
    /// The linear colour of the crowns: (1.0, 0.78, 0.35), gold.
    public static let gold: SIMD3<Double> = SIMD3<Double>(1.0, 0.78, 0.35)
    /// The linear colour a touched lid's glass is tinted towards: (1.0, 0.55, 0.15), warning amber.
    public static let lidAmber: SIMD3<Double> = SIMD3<Double>(1.0, 0.55, 0.15)
    /// The untinted lid glass colour: (0.90, 0.92, 0.95), frosted white.
    public static let frostedWhite: SIMD3<Double> = SIMD3<Double>(0.90, 0.92, 0.95)
    /// The linear colour of the mode beads: (0.85, 0.90, 1.0), cool white.
    public static let cool: SIMD3<Double> = SIMD3<Double>(0.85, 0.90, 1.0)
    /// The linear colour of a positive level's beads: (0.30, 0.90, 1.0), cyan.
    public static let cyan: SIMD3<Double> = SIMD3<Double>(0.30, 0.90, 1.0)
    /// The linear colour of a negative level's discs: (1.0, 0.35, 0.80), magenta.
    public static let magenta: SIMD3<Double> = SIMD3<Double>(1.0, 0.35, 0.80)
    /// The linear colour of the used pump tiles: (1.0, 0.70, 0.30), amber.
    public static let tileAmber: SIMD3<Double> = SIMD3<Double>(1.0, 0.70, 0.30)
    /// The albedo factor of the water's lit term: 0.30.
    public static let waterAlbedo: Double = 0.30
    /// The albedo factor of metal and of the pump tiles' lit term: 0.30.
    public static let metalAlbedo: Double = 0.30
    /// The linear luminance cap of silver metal, specular included: 0.07 (Gradient Locksmith's implementation log:
    /// a higher cap lets metal highlights outshine the coloured parts).
    public static let metalCap: Double = 0.07
    /// The albedo factor of the crowns' lit term (passed and dim): 0.30.
    public static let crownAlbedo: Double = 0.30
    /// The flat level of an unpassed (dim) crown before its cap: 0.10.
    public static let dimLevel: Double = 0.10
    /// The linear luminance cap of a dim crown, specular included: 0.25.
    public static let dimCap: Double = 0.25
    /// The albedo factor of the lid glass: 0.30.
    public static let glassAlbedo: Double = 0.30
    /// The linear luminance cap of the lid glass, specular, rim and sheen included: 0.25.
    public static let glassCap: Double = 0.25
    /// The albedo factor of the beads' lit term: 0.30.
    public static let beadAlbedo: Double = 0.30
    /// The linear luminance cap of every bead class, specular included: 0.25.
    public static let beadCap: Double = 0.25
    /// The linear luminance cap of a used pump tile, specular included: 0.25.
    public static let tileCap: Double = 0.25
    /// The thin-film thickness of the lid glass's sheen in nanometres: 420.
    public static let filmThickness: Double = 420
    /// The thin-film refractive index of the lid glass's sheen: 1.45.
    public static let filmIndex: Double = 1.45
    /// The exponent of the sheen's edge weight (1 − cosθ)^p, which keeps the sheen at the slabs' grazing edges: 8.
    public static let sheenEdgePower: Double = 8

    /// The constants in canonical order (the look encoding's constants line): silver, gold, lidAmber, frostedWhite,
    /// cool, cyan, magenta, tileAmber, waterAlbedo, metalAlbedo, metalCap, crownAlbedo, dimLevel, dimCap,
    /// glassAlbedo, glassCap, beadAlbedo, beadCap, tileCap, filmThickness, filmIndex, sheenEdgePower, each colour as
    /// one `SIMD3`.
    ///
    /// Cost: O(1). Deterministic.
    static let canonicalConstants: [LookConstant] = [
        .color(silver), .color(gold), .color(lidAmber), .color(frostedWhite),
        .color(cool), .color(cyan), .color(magenta), .color(tileAmber),
        .scalar(waterAlbedo), .scalar(metalAlbedo), .scalar(metalCap),
        .scalar(crownAlbedo), .scalar(dimLevel), .scalar(dimCap),
        .scalar(glassAlbedo), .scalar(glassCap), .scalar(beadAlbedo), .scalar(beadCap), .scalar(tileCap),
        .scalar(filmThickness), .scalar(filmIndex), .scalar(sheenEdgePower),
    ]

    /// The sRGB-encoded colour 0 … 1 of a part class (see the file header); zero vectors give the guarded shared
    /// terms, never NaN.
    ///
    /// - Parameters:
    ///   - partClass: The shading class (``FountainPartClass``).
    ///   - normal: The surface normal n, any length.
    ///   - toViewer: The direction v from the surface to the viewer, any length.
    ///   - ramp: The sheet's height ramp t (uv.x of its lit copy), clamped to 0 … 1 (non-finite counts as 0); water
    ///     classes only (0 by default).
    ///   - ripple: The ripple gain g (``ripple(radius:look:beat:)``; non-finite counts as 1); water classes only
    ///     (1 by default).
    ///   - look: The tier's look.
    ///   - highlight: The selection highlight gain (R03-G07-06), reduced by `SelectionHighlight.strength` to 0 … 1
    ///     (0 by default: unhighlighted, bit-equal to R03-G07-05).
    /// - Returns: `LitShading.encode(LitShading.fitted(c))`; each channel in 0 … 1.
    /// - Complexity: O(1): a few square roots, at most three `pow` calls and three cosines. Deterministic.
    public static func color(class partClass: FountainPartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                             ramp: Double = 0, ripple: Double = 1, look: FountainLook,
                             highlight: Double = 0) -> SIMD3<Double> {
        let c: SIMD3<Double> = linear(class: partClass, normal: normal, toViewer: toViewer, ramp: ramp,
                                      ripple: ripple, look: look, highlight: highlight)
        return LitShading.encode(LitShading.fitted(c))
    }

    /// The linear colour c of a part class before the fit and encode (see the file header): the value whose
    /// luminance the caps bound (metal and tileUnused ≤ 0.07; crownDim, lid, bead and tileUsed classes ≤ 0.25).
    ///
    /// Range: channels ≥ 0 for any input (the shared terms are non-negative); water, waterRising and crownPassed may
    /// exceed 1. With a highlight of strength s > 0 every class adds s · its role colour before its cap and a capped
    /// class's cap is `SelectionHighlight.raisedCap` of it. Parameters as
    /// ``color(class:normal:toViewer:ramp:ripple:look:highlight:)``.
    /// Cost: O(1). Deterministic.
    public static func linear(class partClass: FountainPartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                              ramp: Double = 0, ripple: Double = 1, look: FountainLook,
                              highlight: Double = 0) -> SIMD3<Double> {
        let strength: Double = SelectionHighlight<Int>.strength(highlight)
        guard strength > 0 else {
            return unhighlighted(class: partClass, normal: normal, toViewer: toViewer, ramp: ramp, ripple: ripple,
                                 look: look)
        }
        let lit: SIMD3<Double> = LitShading.base(normal: normal, toViewer: toViewer, light: look.light)
        let spec: SIMD3<Double> = SIMD3<Double>(repeating: LitShading.specular(normal: normal, toViewer: toViewer,
                                                                               light: look.light))
        let role: SIMD3<Double> = highlightRole(partClass, look: look)
        let added: SIMD3<Double> = role * strength
        switch partClass {
        case .water, .waterRising, .crownPassed:
            let c: SIMD3<Double> = unhighlighted(class: partClass, normal: normal, toViewer: toViewer, ramp: ramp,
                                                 ripple: ripple, look: look)
            return saturatedIfWhite(c + added, role: role)
        case .metal, .tileUnused:
            return LitShading.capLuminance(silver * metalAlbedo * lit + spec + added,
                                           cap: SelectionHighlight<Int>.raisedCap(metalCap))
        case .crownDim:
            let c: SIMD3<Double> = gold * (crownAlbedo * lit + SIMD3<Double>(repeating: dimLevel)) + spec
            return LitShading.capLuminance(c + added, cap: SelectionHighlight<Int>.raisedCap(dimCap))
        case .lidClear, .lidTouched:
            let c: SIMD3<Double> = glassColour(tint: role, normal: normal, toViewer: toViewer, look: look, lit: lit,
                                               spec: spec)
            return LitShading.capLuminance(c + added, cap: SelectionHighlight<Int>.raisedCap(glassCap))
        case .modeBead, .beadPositive, .beadNegative:
            let c: SIMD3<Double> = role * (beadAlbedo * lit + SIMD3<Double>(repeating: look.beadCore)) + spec
            return LitShading.capLuminance(c + added, cap: SelectionHighlight<Int>.raisedCap(beadCap))
        case .tileUsed:
            let c: SIMD3<Double> = tileAmber * (metalAlbedo * lit + SIMD3<Double>(repeating: look.pumpCore)) + spec
            return LitShading.capLuminance(c + added, cap: SelectionHighlight<Int>.raisedCap(tileCap))
        }
    }

    /// The clue overload of ``color(class:normal:toViewer:ramp:ripple:look:highlight:)`` (R03-G07-07, research D4):
    /// the linear colour times 1 − `FountainClueSet.darkening` · `clueCoverage` (clamped to 0 … 1; non-finite counts
    /// as 0) before the fit and encode. Coverage 0 gives output bit-equal to the plain overload.
    ///
    /// Range: as the plain overload. Cost: O(1) plus the plain shading. Deterministic.
    public static func color(class partClass: FountainPartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                             ramp: Double = 0, ripple: Double = 1, look: FountainLook,
                             highlight: Double = 0, clueCoverage: Double) -> SIMD3<Double> {
        let c: SIMD3<Double> = linear(class: partClass, normal: normal, toViewer: toViewer, ramp: ramp,
                                      ripple: ripple, look: look, highlight: highlight, clueCoverage: clueCoverage)
        return LitShading.encode(LitShading.fitted(c))
    }

    /// The clue overload of ``linear(class:normal:toViewer:ramp:ripple:look:highlight:)`` (R03-G07-07): the plain
    /// linear colour (its cap already applied) times 1 − `FountainClueSet.darkening` · `clueCoverage` (clamped to
    /// 0 … 1; non-finite counts as 0). Coverage 0 returns the plain linear colour bit for bit.
    ///
    /// Range: as the plain overload, each channel scaled by 0.55 … 1. Cost: O(1). Deterministic.
    public static func linear(class partClass: FountainPartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                              ramp: Double = 0, ripple: Double = 1, look: FountainLook,
                              highlight: Double = 0, clueCoverage: Double) -> SIMD3<Double> {
        let c: SIMD3<Double> = linear(class: partClass, normal: normal, toViewer: toViewer, ramp: ramp,
                                      ripple: ripple, look: look, highlight: highlight)
        let coverage: Double = clueCoverage.isFinite ? min(max(clueCoverage, 0), 1) : 0
        guard coverage > 0 else { return c }
        return c * (1 - FountainClueSet.darkening * coverage)
    }

    /// The surface-clue coverage 0 … 1 of a part class at world point `position` with normal `normal` (R03-G07-07,
    /// clarification 1): for a crown class (`crownPassed`, `crownDim`) or a lid class (`lidClear`, `lidTouched`) with
    /// a clue state, the shared `SurfaceClue.coverage` of `FountainClueSet.mark(state)` on the role's cell
    /// (`FountainClueSet.crownCell` for crowns, `slabCell` for lids) with `FountainClueSet.antialias`; 0 for every
    /// other class or a nil state.
    ///
    /// Range: 0 … 1; non-finite input gives 0. Cost: O(1), one shared clue evaluation. Deterministic.
    public static func clueCoverage(_ partClass: FountainPartClass, position: SIMD3<Double>, normal: SIMD3<Double>,
                                    state: FountainClueState?) -> Double {
        guard let state else { return 0 }
        let cell: Double
        switch partClass {
        case .crownPassed, .crownDim: cell = FountainClueSet.crownCell
        case .lidClear, .lidTouched: cell = FountainClueSet.slabCell
        default: return 0
        }
        let mark: SurfaceClueMark = FountainClueSet.mark(state)
        let coverage: Double = SurfaceClue.coverage(position: position, normal: normal, cell: cell, shape: mark.shape,
                                                    pattern: mark.pattern, antialias: FountainClueSet.antialias)
        return coverage.isFinite ? min(max(coverage, 0), 1) : 0
    }

    /// A highlighted uncapped colour `c` that the fit would turn white (linear luminance ≥ 1; a passed crown's
    /// emission already reaches it, so nothing added could show): `role` at full saturation (divided by its largest
    /// channel, which the fit keeps), else `c` unchanged (R03-G07-06 implement amendment). Since R03-G08-06 (lift M7)
    /// a forward to the shared `LitShading.saturatedIfWhite(_:role:)`, whose body equals the one kept here before;
    /// GLSL twin `vc_saturatedIfWhite` (vc/saturate.glsl).
    ///
    /// Range: a role with a positive largest channel (every role colour); `c` any finite colour. Cost: O(1).
    /// Deterministic.
    public static func saturatedIfWhite(_ c: SIMD3<Double>, role: SIMD3<Double>) -> SIMD3<Double> {
        LitShading.saturatedIfWhite(c, role: role)
    }

    /// The role colour a highlight adds to a class (R03-G07-06, research D6): waterTint for the water classes,
    /// silver for metal and tileUnused, gold for the crowns, frostedWhite for lidClear, the lid tint for lidTouched,
    /// cool, cyan and magenta for the beads and tileAmber for tileUsed.
    ///
    /// Range: a checked look; every channel 0 … 1. Cost: O(1). Deterministic.
    public static func highlightRole(_ partClass: FountainPartClass, look: FountainLook) -> SIMD3<Double> {
        switch partClass {
        case .water, .waterRising: return look.waterTint
        case .metal, .tileUnused: return silver
        case .crownPassed, .crownDim: return gold
        case .lidClear: return frostedWhite
        case .lidTouched: return lidTint(look: look)
        case .modeBead: return cool
        case .beadPositive: return cyan
        case .beadNegative: return magenta
        case .tileUsed: return tileAmber
        }
    }

    /// The R03-G07-05 linear colour, unchanged (the highlight-free path of
    /// ``linear(class:normal:toViewer:ramp:ripple:look:highlight:)``). Cost: O(1). Deterministic.
    static func unhighlighted(class partClass: FountainPartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                              ramp: Double, ripple: Double, look: FountainLook) -> SIMD3<Double> {
        let lit: SIMD3<Double> = LitShading.base(normal: normal, toViewer: toViewer, light: look.light)
        let spec: SIMD3<Double> = SIMD3<Double>(repeating: LitShading.specular(normal: normal, toViewer: toViewer,
                                                                               light: look.light))
        switch partClass {
        case .water, .waterRising:
            let rim: Double = GlassShading.rim(normal: normal, toViewer: toViewer, power: look.waterRimPower,
                                               intensity: look.waterRimIntensity)
            let gain: Double = glowGain(ramp: ramp, rising: partClass == .waterRising, look: look)
            let g: Double = ripple.isFinite ? ripple : 1
            let tint: SIMD3<Double> = look.waterTint
            let lighting: SIMD3<Double> = tint * waterAlbedo * lit + spec
            return lighting + tint * rim + tint * gain * g
        case .metal, .tileUnused:
            return LitShading.capLuminance(silver * metalAlbedo * lit + spec, cap: metalCap)
        case .crownPassed:
            return gold * (crownAlbedo * lit + SIMD3<Double>(repeating: look.crownCore)) + spec
        case .crownDim:
            let c: SIMD3<Double> = gold * (crownAlbedo * lit + SIMD3<Double>(repeating: dimLevel)) + spec
            return LitShading.capLuminance(c, cap: dimCap)
        case .lidClear:
            return LitShading.capLuminance(glassColour(tint: frostedWhite, normal: normal, toViewer: toViewer,
                                                       look: look, lit: lit, spec: spec), cap: glassCap)
        case .lidTouched:
            return LitShading.capLuminance(glassColour(tint: lidTint(look: look), normal: normal,
                                                       toViewer: toViewer, look: look, lit: lit, spec: spec),
                                           cap: glassCap)
        case .modeBead:
            return bead(cool, lit: lit, spec: spec, look: look)
        case .beadPositive:
            return bead(cyan, lit: lit, spec: spec, look: look)
        case .beadNegative:
            return bead(magenta, lit: lit, spec: spec, look: look)
        case .tileUsed:
            let c: SIMD3<Double> = tileAmber * (metalAlbedo * lit + SIMD3<Double>(repeating: look.pumpCore)) + spec
            return LitShading.capLuminance(c, cap: tileCap)
        }
    }

    /// The height glow gain of the sheet at ramp `ramp`: glowBase + glowSpan · t, times risingGain when `rising`
    /// (research D10; the ripple gain is applied by the caller).
    ///
    /// Range: t = `ramp` clamped to 0 … 1 (non-finite counts as 0); the result lies in glowBase … (glowBase +
    /// glowSpan) · risingGain and is non-decreasing in `ramp` (the height glow is monotone). Cost: O(1).
    /// Deterministic.
    public static func glowGain(ramp: Double, rising: Bool, look: FountainLook) -> Double {
        let t: Double = ramp.isFinite ? min(max(ramp, 0), 1) : 0
        let gain: Double = look.glowBase + look.glowSpan * t
        return rising ? gain * look.risingGain : gain
    }

    /// The sheet's ripple gain at normalised radius `radius` and `beat`: the shared `TravellingWave.gain(core: 1,
    /// wave: rippleAmplitude, length: rippleLength, rhythm: rhythmAmplitude, position: radius, beat:, period:
    /// beatPeriod)`.
    ///
    /// - Parameters:
    ///   - radius: The vertex's or fragment's distance from the basin's axis divided by the basin's outer radius
    ///     (0 at the centre, 1 at the rim); a non-finite radius counts as 0.
    ///   - look: The tier's look.
    ///   - beat: The integer beat (frame index modulo the period; 0 under Reduce Motion), reduced mod `beatPeriod`.
    /// - Returns: 1 ± (rippleAmplitude + rhythmAmplitude), so 0.2 … 1.8 at most; the crest moves outward as the beat
    ///   grows. Per beat it changes by at most `TravellingWave.maxStep` of the same values.
    /// - Complexity: O(1): two sines. Deterministic.
    public static func ripple(radius: Double, look: FountainLook, beat: Int) -> Double {
        TravellingWave.gain(core: 1, wave: look.rippleAmplitude, length: look.rippleLength,
                            rhythm: look.rhythmAmplitude, position: radius, beat: beat, period: look.beatPeriod)
    }

    /// The linear backdrop colour at normalised distance `q` from the basin's projected centre:
    /// `look.backdrop.color(at: q)`.
    ///
    /// Range: any q (non-finite counts as 0, q ≥ the radius gives the outer colour); each channel ≤ 0.05 for a
    /// checked look. Cost: O(1): one `pow`. Deterministic.
    public static func backdrop(q: Double, look: FountainLook) -> SIMD3<Double> {
        look.backdrop.color(at: q)
    }

    /// The sRGB-encoded backdrop colour 0 … 1 at `q`: `LitShading.encode(backdrop(q:look:))`.
    ///
    /// Range and determinism as ``backdrop(q:look:)``. Cost: O(1): at most four `pow` calls.
    public static func backdropColor(q: Double, look: FountainLook) -> SIMD3<Double> {
        LitShading.encode(backdrop(q: q, look: look))
    }

    /// The tint of a touched lid slab: `GlassShading.tint(white: frostedWhite, colour: lidAmber, share: lidTint)`.
    ///
    /// Range: a checked look (lidTint 0 … 1). Cost: O(1). Deterministic.
    public static func lidTint(look: FountainLook) -> SIMD3<Double> {
        GlassShading.tint(white: frostedWhite, colour: lidAmber, share: look.lidTint)
    }

    /// The uncapped lid glass colour (`GlassShading.colour` at `glassAlbedo`, the look's rim, the film at
    /// `filmThickness` and `filmIndex` with strength `lidSheen`, and `sheenEdgePower`). Cost: O(1). Deterministic.
    static func glassColour(tint: SIMD3<Double>, normal: SIMD3<Double>, toViewer: SIMD3<Double>, look: FountainLook,
                            lit: SIMD3<Double>, spec: SIMD3<Double>) -> SIMD3<Double> {
        GlassShading.colour(tint: tint, albedo: glassAlbedo, lit: lit, specular: spec, normal: normal,
                            toViewer: toViewer, rimPower: look.waterRimPower, rimIntensity: look.waterRimIntensity,
                            thicknessNm: filmThickness, filmIndex: filmIndex, filmStrength: look.lidSheen,
                            edgePower: sheenEdgePower)
    }

    /// A bead of colour `colour`: capLuminance(colour · (beadAlbedo · lit + beadCore) + spec, beadCap).
    ///
    /// Cost: O(1). Deterministic.
    static func bead(_ colour: SIMD3<Double>, lit: SIMD3<Double>, spec: SIMD3<Double>,
                     look: FountainLook) -> SIMD3<Double> {
        let c: SIMD3<Double> = colour * (beadAlbedo * lit + SIMD3<Double>(repeating: look.beadCore)) + spec
        return LitShading.capLuminance(c, cap: beadCap)
    }
}
