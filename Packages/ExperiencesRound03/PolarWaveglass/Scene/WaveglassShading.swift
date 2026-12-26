// WaveglassShading — feature R03-G09-05 T-R03G0905-005 (agent A) (FR-R03G0905-001, 002, 003, 005, 006, 007, 008;
// data-model.md §WaveglassShading, §WaveglassPartClass; research D3, D4, D5, D6; plan §Implementation decisions
// (probe T-002); analysis A1; contract specs/r03-g09-05-glsl-lighting-and-post-processing-v/contracts/look.md). The CPU
// twin of the Polar Waveglass shading function `pw_shade` and the backdrop, built on the shared terms only: the base
// lighting of `LitShading` (hemisphere ambient, Lambert key, Blinn–Phong specular, zero-vector guards, luminance cap,
// luminance-preserving fit, sRGB encode), the glass composition `GlassShading.colour` with its thin film and
// `GlassShading.tint`, the travelling-wave gain of `TravellingWave` and the shared `RadialGradient`. The GLSL mirrors
// it term by term (parity 2/255 per channel) and reads its constants from here (one owner per value).
//
// With lit = `LitShading.base`, spec = `LitShading.specular` as a grey (the light's specular intensity included), ρ the
// rim's relative radius at the point's angle (`WaveglassPartCodes.rho(x:y:radii:reach:)`), c the palette's rim colour
// `look.rimColour(palette)`, warn = `GlassShading.tint(white: steel, colour: red, share: look.warnTint)` and
// g = ``WaveglassShading/shimmer(position:look:variety:beat:)`` (position θ ÷ 2π, research D5):
// - metal: capLuminance(steel · albedo · lit + spec, metalCap 0.07);
// - disk: capLuminance(`GlassShading.colour`(tint: frosted, albedo, lit, spec, rim rimPower / rimIntensity, film
//   `look.filmThickness(rho: ρ)` at `filmIndex` with strength `filmShare`, edge power 0), glassCap 0.12);
// - lensGlass: capLuminance(`GlassShading.colour`(the same, film strength 0), lensCap 0.10);
// - pointer: capLuminance(frosted · (albedo · lit + pointerCore) + spec, lensCap 0.10);
// - rim: c · (albedo · lit + `look.rimGain(rho: ρ, solved:)` · g) + spec; no cap (emissive; the look keeps the
//   unsolved face-on colour below the glow threshold and the solved one above it);
// - beadHeld: gold · (albedo · lit + beadCore · g) + spec; no cap (the glow takes it);
// - beadMisplaced: capLuminance(amber · (albedo · lit + beadCore) + spec, cap 0.25) (the probe's formula: the cap
//   holds it at a dim amber whatever the core);
// - beadStray and shardCrossed: capLuminance(warn · albedo · lit + spec, cap 0.25);
// - gateHeld: cyan · (albedo · lit + gateCore) + spec; no cap (the glow takes it);
// - shardFrost: capLuminance(frost · albedo · lit + spec, metalCap 0.07);
// - backdrop: not a surface class (zero here); `backdrop(q:look:palette:)` shades the backdrop quad;
// with a selection highlight (R03-G09-06, data-model.md §WaveglassShading highlight) of strength
// s = `SelectionHighlight.strength(highlight)` > 0, every class adds s · `highlightRole(_:look:palette:)` before its
// cap (metal: steel; disk, lensGlass and pointer: frosted; rim: c; beadHeld: gold; beadMisplaced: amber;
// beadStray and shardCrossed: warn; gateHeld: cyan; shardFrost: frost), a capped class's cap rises to
// `SelectionHighlight.raisedCap` (max(cap, 0.40)), and an uncapped class (rim, beadHeld, gateHeld) whose sum reaches
// linear luminance 1, which the fit would draw white, shows its role at full saturation instead
// (`LitShading.saturatedIfWhite`); s = 0 takes exactly the unhighlighted path, bit-equal to R03-G09-05's;
// then fitted to 0 … 1 by `LitShading.fitted` and sRGB-encoded (`LitShading.encode`). The backdrop is the palette's
// `RadialGradient.color(at: q)`, sRGB-encoded. Only the rim and the held bead take the shimmer. The constants are the
// probe's (T-R03G0905-002); a retune changes one named constant here and the look digest. Nothing here allocates on
// the heap (beyond the constants list) or reads time, randomness or global state.
import Foundation
import VisualCoreMath
import VisualCoreParameters
import VisualCoreScenes
import VisualCoreShaderSource

/// The CPU twin of the lit Polar Waveglass shading and the backdrop (data-model.md §WaveglassShading; see the file
/// header for the formulas).
///
/// Range: any class, normal, view vector, palette, ρ, position and beat; the look is a checked `WaveglassLook`.
/// Cost: O(1) per call. Deterministic: pure Double arithmetic.
public enum WaveglassShading {
    /// The albedo factor of every lit class's base term: 0.30.
    public static let albedo: Double = 0.30
    /// The linear colour of steel (frame, idle gates, locks, fixed marks; the white of the warning tint):
    /// (0.78, 0.80, 0.85).
    public static let steel: SIMD3<Double> = SIMD3<Double>(0.78, 0.80, 0.85)
    /// The linear colour of a held bead: (1.0, 0.80, 0.35), gold.
    public static let gold: SIMD3<Double> = SIMD3<Double>(1.0, 0.80, 0.35)
    /// The linear colour of a misplaced bead: (0.60, 0.40, 0.12), dim amber.
    public static let amber: SIMD3<Double> = SIMD3<Double>(0.60, 0.40, 0.12)
    /// The linear colour a stray bead or a crossed shard is tinted towards: (1.0, 0.20, 0.15), warning red.
    public static let red: SIMD3<Double> = SIMD3<Double>(1.0, 0.20, 0.15)
    /// The linear colour of a holding gate: (0.55, 0.95, 1.0), pale cyan.
    public static let cyan: SIMD3<Double> = SIMD3<Double>(0.55, 0.95, 1.0)
    /// The untinted glass and pointer colour of the disk and lenses: (0.90, 0.92, 0.95), frosted white.
    public static let frosted: SIMD3<Double> = SIMD3<Double>(0.90, 0.92, 0.95)
    /// The colour of an uncrossed shard: (0.10, 0.10, 0.16), dark frosted glass.
    public static let frost: SIMD3<Double> = SIMD3<Double>(0.10, 0.10, 0.16)
    /// The linear luminance cap of misplaced beads, stray beads and crossed shards, specular included: 0.25.
    public static let cap: Double = 0.25
    /// The linear luminance cap of steel and uncrossed shards, specular included: 0.07.
    public static let metalCap: Double = 0.07
    /// The linear luminance cap of the disk glass, specular, rim and film included: 0.12.
    public static let glassCap: Double = 0.12
    /// The linear luminance cap of the lens glass and the pointer, specular included: 0.10 (probe run 1: the pointer
    /// lifted the lens mask above the disk).
    public static let lensCap: Double = 0.10
    /// The rim falloff exponent of the disk and lens glass: 2.5.
    public static let rimPower: Double = 2.5
    /// The rim-emission intensity of the disk and lens glass: 0.35.
    public static let rimIntensity: Double = 0.35
    /// The glow threshold of every tier with a glow: 0.55 (above the unsolved rim's face-on colour, below the solved
    /// rim at ρ ≥ 0.5, a held bead and a holding gate; research D3).
    public static let glowThreshold: Double = 0.55
    /// The edge power of the disk film: 0, so the film shows face-on.
    public static let filmEdgePower: Double = 0

    /// The constants in canonical order (the look encoding's constants line, research D9): steel, gold, amber, red,
    /// cyan, frosted, frost, albedo, cap, metalCap, glassCap, lensCap, rimPower, rimIntensity, glowThreshold,
    /// filmEdgePower, then per palette in `WaveglassPalette` order its standard rim colour and its standard backdrop
    /// inner colour; each colour as one `SIMD3`.
    ///
    /// Cost: O(palettes). Deterministic.
    static let canonicalConstants: [LookConstant] = {
        var constants: [LookConstant] = [
            .color(steel), .color(gold), .color(amber), .color(red), .color(cyan), .color(frosted), .color(frost),
            .scalar(albedo), .scalar(cap), .scalar(metalCap), .scalar(glassCap), .scalar(lensCap),
            .scalar(rimPower), .scalar(rimIntensity), .scalar(glowThreshold), .scalar(filmEdgePower),
        ]
        for palette in WaveglassPalette.allCases {
            constants.append(.color(palette.standardRim))
            constants.append(.color(palette.standardInner))
        }
        return constants
    }()

    /// The shimmer's wavelength in turns: shimmerLength · variety.ripple rounded to a whole number of waves per turn,
    /// 1 ÷ max(1, round(1 ÷ (shimmerLength · ripple))), so the wave closes on itself where θ wraps at spoke 0 (an
    /// unrounded 0.30 · ripple left a jump of up to 0.22 in gain there; implement round 1, 2026-12-11). The standard
    /// table gives 1/3 or 1/4 of a turn.
    ///
    /// Range: a checked look and variety (length 0.05 … 1, ripple 0.85 … 1.15); 1/20 … 1. Cost: O(1). Deterministic.
    public static func shimmerLength(look: WaveglassLook, variety: WaveglassVariety = .neutral) -> Double {
        let raw: Double = look.shimmerLength * variety.ripple
        return 1 / max(1, (1 / raw).rounded())
    }

    /// The shimmer gain at `position` (θ ÷ 2π, ``position(x:y:)``) and `beat`: the shared `TravellingWave.gain(core:
    /// 1, wave: shimmerAmplitude · variety.shimmer, length: ``shimmerLength(look:variety:)``, rhythm: rhythmAmplitude,
    /// position:, beat:, period: beatPeriod)` (research D5). Twin of `vc_travellingGain`.
    ///
    /// Range: any position and beat; 1 ± (shimmerAmplitude · shimmer + rhythmAmplitude), so 0.65 … 1.35 at most on
    /// the standard table; the crest moves counter-clockwise (increasing θ) as the beat grows, and per beat the gain
    /// changes by at most `TravellingWave.maxStep`. Cost: O(1): two sines. Deterministic.
    public static func shimmer(position: Double, look: WaveglassLook, variety: WaveglassVariety = .neutral,
                               beat: Int) -> Double {
        TravellingWave.gain(core: 1, wave: look.shimmerAmplitude * variety.shimmer,
                            length: shimmerLength(look: look, variety: variety), rhythm: look.rhythmAmplitude,
                            position: position, beat: beat, period: look.beatPeriod)
    }

    /// The shimmer position of the world point (x, y): its angle θ = atan2(y, x) reduced to 0 ..< 2π, divided by 2π
    /// (research D5); 0 within 1e-4 of the axis (x² + y² below 1e-8) and for non-finite input.
    ///
    /// Range: 0 ..< 1 (exactly 1 never; a rounding to 2π gives 0). Cost: O(1): one atan2. Deterministic.
    public static func position(x: Double, y: Double) -> Double {
        WaveglassPartCodes.angle(x: x, y: y) / (2 * Double.pi)
    }

    /// The rim gain of the look at ρ: `look.rimGain(rho:solved:)`.
    ///
    /// Range: any ρ (clamped to 0 … 1). Cost: O(1). Deterministic.
    public static func rimGain(rho: Double, solved: Bool, look: WaveglassLook) -> Double {
        look.rimGain(rho: rho, solved: solved)
    }

    /// The disk film's thickness of the look at ρ: `look.filmThickness(rho:)` nanometres.
    ///
    /// Range: any ρ (clamped to 0 … 1). Cost: O(1). Deterministic.
    public static func filmThickness(rho: Double, look: WaveglassLook) -> Double {
        look.filmThickness(rho: rho)
    }

    /// The linear colour of a part class before the fit and encode (see the file header): the value whose luminance
    /// the caps bound (metal and shardFrost ≤ 0.07; disk ≤ 0.12; lensGlass and pointer ≤ 0.10; beadMisplaced,
    /// beadStray and shardCrossed ≤ 0.25).
    ///
    /// - Parameters:
    ///   - partClass: The shading class (``WaveglassPartClass``); `.backdrop` gives zero (see
    ///     `backdrop(q:look:palette:)`).
    ///   - normal: The surface normal n, any length (zero gives the guarded shared terms, never NaN).
    ///   - toViewer: The direction v from the surface to the viewer, any length.
    ///   - look: The tier's look.
    ///   - palette: The level's palette (rim colour; rim only).
    ///   - rho: The rim's relative radius ρ at the point's angle (rim gain and disk film; clamped to 0 … 1).
    ///   - solved: Whether the judgement is "solved" (rim only).
    ///   - position: The shimmer position θ ÷ 2π (rim and held bead only; ``position(x:y:)``).
    ///   - variety: The curriculum entry's variety (shimmer amplitude and length; rim and held bead only).
    ///   - beat: The integer beat (0 under Reduce Motion).
    /// - Returns: Channels ≥ 0; rim, beadHeld and gateHeld may exceed 1.
    /// - Complexity: O(1): a few square roots, at most two `pow` calls, two sines and three cosines. Deterministic.
    ///   - highlight: The selection highlight gain (R03-G09-06), reduced by `SelectionHighlight.strength` to 0 … 1
    ///     (0 by default: unhighlighted, bit-equal to R03-G09-05).
    public static func linear(class partClass: WaveglassPartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                              look: WaveglassLook, palette: WaveglassPalette = .moonglass, rho: Double = 0,
                              solved: Bool = false, position: Double = 0, variety: WaveglassVariety = .neutral,
                              beat: Int = 0, highlight: Double = 0) -> SIMD3<Double> {
        let base: SIMD3<Double> = unhighlighted(class: partClass, normal: normal, toViewer: toViewer, look: look,
                                                palette: palette, rho: rho, solved: solved, position: position,
                                                variety: variety, beat: beat)
        let strength: Double = SelectionHighlight<Int>.strength(highlight)
        guard strength > 0 else { return base }
        let lit: SIMD3<Double> = LitShading.base(normal: normal, toViewer: toViewer, light: look.light)
        let spec: SIMD3<Double> = SIMD3<Double>(repeating: LitShading.specular(normal: normal, toViewer: toViewer,
                                                                               light: look.light))
        let role: SIMD3<Double> = highlightRole(partClass, look: look, palette: palette)
        let added: SIMD3<Double> = role * strength
        switch partClass {
        case .metal:
            return LitShading.capLuminance(steel * albedo * lit + spec + added,
                                           cap: SelectionHighlight<Int>.raisedCap(metalCap))
        case .disk:
            return LitShading.capLuminance(diskGlass(normal: normal, toViewer: toViewer, look: look, rho: rho,
                                                     lit: lit, spec: spec) + added,
                                           cap: SelectionHighlight<Int>.raisedCap(glassCap))
        case .lensGlass:
            return LitShading.capLuminance(lensGlass(normal: normal, toViewer: toViewer, look: look, lit: lit,
                                                     spec: spec) + added,
                                           cap: SelectionHighlight<Int>.raisedCap(lensCap))
        case .pointer:
            let c: SIMD3<Double> = LitShading.lamp(colour: frosted, albedo: albedo, base: lit, specular: spec,
                                                    core: look.pointerCore)
            return LitShading.capLuminance(c + added, cap: SelectionHighlight<Int>.raisedCap(lensCap))
        case .rim, .beadHeld, .gateHeld:
            return LitShading.saturatedIfWhite(base + added, role: role)
        case .beadMisplaced:
            let c: SIMD3<Double> = LitShading.lamp(colour: amber, albedo: albedo, base: lit, specular: spec,
                                                    core: look.beadCore)
            return LitShading.capLuminance(c + added, cap: SelectionHighlight<Int>.raisedCap(cap))
        case .beadStray, .shardCrossed:
            return LitShading.capLuminance(warnColour(look) * albedo * lit + spec + added,
                                           cap: SelectionHighlight<Int>.raisedCap(cap))
        case .shardFrost:
            return LitShading.capLuminance(frost * albedo * lit + spec + added,
                                           cap: SelectionHighlight<Int>.raisedCap(metalCap))
        case .backdrop:
            return .zero
        }
    }

    /// The role colour a highlight adds to a class (R03-G09-06, data-model.md §WaveglassShading highlight): steel for
    /// metal, frosted for disk, lensGlass and pointer, the palette's rim colour for rim, gold for beadHeld, amber for
    /// beadMisplaced, ``warnColour(_:)`` for beadStray and shardCrossed, cyan for gateHeld, frost for shardFrost and
    /// zero for the backdrop.
    ///
    /// Range: a checked look; every channel 0 … 1. Cost: O(1). Deterministic.
    public static func highlightRole(_ partClass: WaveglassPartClass, look: WaveglassLook,
                                     palette: WaveglassPalette = .moonglass) -> SIMD3<Double> {
        switch partClass {
        case .metal: return steel
        case .disk, .lensGlass, .pointer: return frosted
        case .rim: return look.rimColour(palette)
        case .beadHeld: return gold
        case .beadMisplaced: return amber
        case .beadStray, .shardCrossed: return warnColour(look)
        case .gateHeld: return cyan
        case .shardFrost: return frost
        case .backdrop: return .zero
        }
    }

    /// The disk's glass before its cap (shared by both paths). Cost: O(1). Deterministic.
    static func diskGlass(normal: SIMD3<Double>, toViewer: SIMD3<Double>, look: WaveglassLook, rho: Double,
                          lit: SIMD3<Double>, spec: SIMD3<Double>) -> SIMD3<Double> {
        GlassShading.colour(tint: frosted, albedo: albedo, lit: lit, specular: spec, normal: normal,
                            toViewer: toViewer, rimPower: rimPower, rimIntensity: rimIntensity,
                            thicknessNm: look.filmThickness(rho: rho), filmIndex: look.filmIndex,
                            filmStrength: look.filmShare, edgePower: filmEdgePower)
    }

    /// A lens's glass before its cap (shared by both paths). Cost: O(1). Deterministic.
    static func lensGlass(normal: SIMD3<Double>, toViewer: SIMD3<Double>, look: WaveglassLook,
                          lit: SIMD3<Double>, spec: SIMD3<Double>) -> SIMD3<Double> {
        GlassShading.colour(tint: frosted, albedo: albedo, lit: lit, specular: spec, normal: normal,
                            toViewer: toViewer, rimPower: rimPower, rimIntensity: rimIntensity,
                            thicknessNm: look.filmMin, filmIndex: look.filmIndex, filmStrength: 0,
                            edgePower: filmEdgePower)
    }

    /// The R03-G09-05 linear colour, unchanged (the highlight-free path of
    /// ``linear(class:normal:toViewer:look:palette:rho:solved:position:variety:beat:highlight:)``).
    static func unhighlighted(class partClass: WaveglassPartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                              look: WaveglassLook, palette: WaveglassPalette, rho: Double, solved: Bool,
                              position: Double, variety: WaveglassVariety, beat: Int) -> SIMD3<Double> {
        let lit: SIMD3<Double> = LitShading.base(normal: normal, toViewer: toViewer, light: look.light)
        let spec: SIMD3<Double> = SIMD3<Double>(repeating: LitShading.specular(normal: normal, toViewer: toViewer,
                                                                               light: look.light))
        switch partClass {
        case .metal:
            return LitShading.capLuminance(steel * albedo * lit + spec, cap: metalCap)
        case .disk:
            let glass: SIMD3<Double> = GlassShading.colour(tint: frosted, albedo: albedo, lit: lit, specular: spec,
                                                           normal: normal, toViewer: toViewer, rimPower: rimPower,
                                                           rimIntensity: rimIntensity,
                                                           thicknessNm: look.filmThickness(rho: rho),
                                                           filmIndex: look.filmIndex, filmStrength: look.filmShare,
                                                           edgePower: filmEdgePower)
            return LitShading.capLuminance(glass, cap: glassCap)
        case .lensGlass:
            let glass: SIMD3<Double> = GlassShading.colour(tint: frosted, albedo: albedo, lit: lit, specular: spec,
                                                           normal: normal, toViewer: toViewer, rimPower: rimPower,
                                                           rimIntensity: rimIntensity, thicknessNm: look.filmMin,
                                                           filmIndex: look.filmIndex, filmStrength: 0,
                                                           edgePower: filmEdgePower)
            return LitShading.capLuminance(glass, cap: lensCap)
        case .pointer:
            let c: SIMD3<Double> = LitShading.lamp(colour: frosted, albedo: albedo, base: lit, specular: spec,
                                                    core: look.pointerCore)
            return LitShading.capLuminance(c, cap: lensCap)
        case .rim:
            let gain: Double = look.rimGain(rho: rho, solved: solved)
                * shimmer(position: position, look: look, variety: variety, beat: beat)
            return LitShading.lamp(colour: look.rimColour(palette), albedo: albedo, base: lit, specular: spec,
                                   core: gain)
        case .beadHeld:
            let gain: Double = look.beadCore * shimmer(position: position, look: look, variety: variety, beat: beat)
            return LitShading.lamp(colour: gold, albedo: albedo, base: lit, specular: spec, core: gain)
        case .beadMisplaced:
            let c: SIMD3<Double> = LitShading.lamp(colour: amber, albedo: albedo, base: lit, specular: spec,
                                                    core: look.beadCore)
            return LitShading.capLuminance(c, cap: cap)
        case .beadStray, .shardCrossed:
            return LitShading.capLuminance(warnColour(look) * albedo * lit + spec, cap: cap)
        case .gateHeld:
            return LitShading.lamp(colour: cyan, albedo: albedo, base: lit, specular: spec, core: look.gateCore)
        case .shardFrost:
            return LitShading.capLuminance(frost * albedo * lit + spec, cap: metalCap)
        case .backdrop:
            return .zero
        }
    }

    /// The sRGB-encoded colour 0 … 1 of a part class: `LitShading.encode(LitShading.fitted(linear(…)))` with the same
    /// arguments as ``linear(class:normal:toViewer:look:palette:rho:solved:position:variety:beat:highlight:)``.
    ///
    /// Range: each channel in 0 … 1. Cost: O(1) plus three `pow` calls. Deterministic.
    public static func color(class partClass: WaveglassPartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                             look: WaveglassLook, palette: WaveglassPalette = .moonglass, rho: Double = 0,
                             solved: Bool = false, position: Double = 0, variety: WaveglassVariety = .neutral,
                             beat: Int = 0, highlight: Double = 0) -> SIMD3<Double> {
        let c: SIMD3<Double> = linear(class: partClass, normal: normal, toViewer: toViewer, look: look,
                                      palette: palette, rho: rho, solved: solved, position: position,
                                      variety: variety, beat: beat, highlight: highlight)
        return LitShading.encode(LitShading.fitted(c))
    }

    /// The clue overload of the plain `color(class:…:highlight:)` (R03-G09-07, T-R03G0907-015):
    /// `LitShading.encode(LitShading.fitted(linear(…, clueCoverage:)))`. Coverage 0 gives output bit-equal to the plain
    /// overload.
    ///
    /// Range: each channel in 0 … 1. Cost: O(1) plus the plain shading. Deterministic.
    public static func color(class partClass: WaveglassPartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                             look: WaveglassLook, palette: WaveglassPalette = .moonglass, rho: Double = 0,
                             solved: Bool = false, position: Double = 0, variety: WaveglassVariety = .neutral,
                             beat: Int = 0, highlight: Double = 0, clueCoverage: Double) -> SIMD3<Double> {
        let c: SIMD3<Double> = linear(class: partClass, normal: normal, toViewer: toViewer, look: look,
                                      palette: palette, rho: rho, solved: solved, position: position,
                                      variety: variety, beat: beat, highlight: highlight, clueCoverage: clueCoverage)
        return LitShading.encode(LitShading.fitted(c))
    }

    /// The clue overload of the plain `linear(class:…:highlight:)` (R03-G09-07, T-R03G0907-015): the plain linear
    /// colour (its cap already applied) times 1 − `PolarClueSet.darkening` · `clueCoverage` (clamped to 0 … 1;
    /// non-finite counts as 0). Coverage 0 returns the plain linear colour bit for bit.
    ///
    /// Range: as the plain overload, each channel scaled by 0.55 … 1. Cost: O(1). Deterministic.
    public static func linear(class partClass: WaveglassPartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                              look: WaveglassLook, palette: WaveglassPalette = .moonglass, rho: Double = 0,
                              solved: Bool = false, position: Double = 0, variety: WaveglassVariety = .neutral,
                              beat: Int = 0, highlight: Double = 0, clueCoverage: Double) -> SIMD3<Double> {
        let c: SIMD3<Double> = linear(class: partClass, normal: normal, toViewer: toViewer, look: look,
                                      palette: palette, rho: rho, solved: solved, position: position,
                                      variety: variety, beat: beat, highlight: highlight)
        let coverage: Double = clueCoverage.isFinite ? min(max(clueCoverage, 0), 1) : 0
        guard coverage > 0 else { return c }
        return c * (1 - PolarClueSet.darkening * coverage)
    }

    /// The surface-clue coverage 0 … 1 of a clue kind at world point `position` with normal `normal` (R03-G09-07,
    /// clarification 1): the shared `SurfaceClue.coverage` of `PolarClueSet.mark(kind)` on `PolarClueSet.cell(kind)`
    /// with `PolarClueSet.antialias`; 0 for a nil kind (a part without a clue).
    ///
    /// Range: 0 … 1; non-finite input gives 0. Cost: O(1), one shared clue evaluation. Deterministic.
    public static func clueCoverage(kind: PolarClueKind?, position: SIMD3<Double>, normal: SIMD3<Double>) -> Double {
        guard let kind else { return 0 }
        let mark: SurfaceClueMark = PolarClueSet.mark(kind)
        let coverage: Double = SurfaceClue.coverage(position: position, normal: normal, cell: PolarClueSet.cell(kind),
                                                    shape: mark.shape, pattern: mark.pattern,
                                                    antialias: PolarClueSet.antialias)
        return coverage.isFinite ? min(max(coverage, 0), 1) : 0
    }

    /// The warning tint of stray beads and crossed shards: `GlassShading.tint(white: steel, colour: red, share:
    /// look.warnTint)`.
    ///
    /// Range: a checked look; every channel 0 … 1. Cost: O(1). Deterministic.
    public static func warnColour(_ look: WaveglassLook) -> SIMD3<Double> {
        GlassShading.tint(white: steel, colour: red, share: look.warnTint)
    }

    /// The sRGB-encoded backdrop colour 0 … 1 at normalised distance `q` from the disk's projected centre:
    /// `LitShading.encode(backdropLinear(q:look:palette:))`.
    ///
    /// Range: any q (non-finite counts as 0, q ≥ the radius gives the outer colour). Cost: O(1): at most four `pow`
    /// calls. Deterministic.
    public static func backdrop(q: Double, look: WaveglassLook, palette: WaveglassPalette) -> SIMD3<Double> {
        LitShading.encode(backdropLinear(q: q, look: look, palette: palette))
    }

    /// The linear backdrop colour at `q`: `look.backdrop(palette).color(at: q)` (the shared gradient evaluation).
    ///
    /// Range: any q; each channel ≤ 0.05 for a checked look, brightest at q = 0. Cost: O(1): one `pow`.
    /// Deterministic.
    public static func backdropLinear(q: Double, look: WaveglassLook, palette: WaveglassPalette) -> SIMD3<Double> {
        look.backdrop(palette).color(at: q)
    }

    /// The class of a vertex of a part of kind `kind` with decoded part code `code` under `states` (data-model.md
    /// §WaveglassPartClass, analysis A1):
    /// - frame → metal; disk → disk;
    /// - rim: code 0 → rim (the tube; an uncoded rim stays lit rim, never metal); code c + 1 with c below
    ///   `states.crestCount` → beadHeld, beadMisplaced or beadStray by `states.beads[c]` (0, 1, 2); a code past the
    ///   crest count → metal;
    /// - gates: code g + 1 with g below `states.gateCount` → gateHeld when `states.gates[g] > 0.5`, else metal; code 0
    ///   or past the count → metal;
    /// - shards: code s + 1 with s below `states.shardCount` → shardCrossed when `states.shards[s] > 0.5`, else
    ///   shardFrost; code 0 or past the count → metal;
    /// - lens `lens`: 0 centre → lensGlass when the lens's twist turns, else metal (the lock); 1 → pointer; 2 petal
    ///   marks and 3 amplitude marks → lensGlass when that dial turns, else metal (fixed marks); other codes → metal.
    ///   An unknown lens counts as fixed.
    ///
    /// Range: any code and lens. Cost: O(1). Deterministic.
    public static func partClass(kind: PolarPartKind, code: Int, states: WaveglassStateUniforms,
                                 lens: Int = 0) -> WaveglassPartClass {
        switch kind {
        case .frame:
            return .metal
        case .disk:
            return .disk
        case .rim:
            if code == 0 { return .rim }
            let crest: Int = code - 1
            guard crest >= 0, crest < states.crestCount, crest < states.beads.count else { return .metal }
            let state: Float = states.beads[crest]
            if state < 0.5 { return .beadHeld }
            return state < 1.5 ? .beadMisplaced : .beadStray
        case .gates:
            let gate: Int = code - 1
            guard gate >= 0, gate < states.gateCount, gate < states.gates.count else { return .metal }
            return states.gates[gate] > 0.5 ? .gateHeld : .metal
        case .shards:
            let shard: Int = code - 1
            guard shard >= 0, shard < states.shardCount, shard < states.shards.count else { return .metal }
            return states.shards[shard] > 0.5 ? .shardCrossed : .shardFrost
        case .lens:
            let flags: (centre: Bool, petals: Bool, amplitude: Bool) = states.lensAdjustable(lens)
            switch code {
            case 0: return flags.centre ? .lensGlass : .metal
            case 1: return .pointer
            case 2: return flags.petals ? .lensGlass : .metal
            case 3: return flags.amplitude ? .lensGlass : .metal
            default: return .metal
            }
        }
    }
}
