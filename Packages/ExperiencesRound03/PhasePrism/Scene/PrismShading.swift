// PrismShading — feature R03-G08-05 T-R03G0805-005 (agent A) (FR-R03G0805-001, 002, 003, 005, 006, 007; data-model.md
// §PrismShading; research D3, D4, D5, D6; plan §Implementation decisions (probe T-002, glass cap 0.12); contract
// specs/r03-g08-05-glsl-lighting-and-post-processing-v/contracts/look.md). The CPU twin of the Phase Prism shading
// function `pp_shade` and the backdrop, built on the shared terms only: the base lighting of `LitShading` (hemisphere
// ambient, Lambert key, Blinn–Phong specular, zero-vector guards, luminance cap, luminance-preserving fit, sRGB
// encode), the glass composition `GlassShading.colour` with its thin film and `GlassShading.tint`, the travelling-wave
// gain of `TravellingWave` and the shared `RadialGradient`. The GLSL mirrors it term by term (parity 2/255 per
// channel) and reads its constants from here (one owner per value).
//
// With lit = `LitShading.base`, spec = `LitShading.specular` as a grey (the light's specular intensity included), c the
// packet colour `look.packetColours[packet]`, t the facet's exact intensity n ÷ 4^k and g = ``PrismShading/shimmer(
// layer:layers:look:beat:)`` (position layer ÷ layers, research D4):
// - metal: capLuminance(steel · albedo · lit + spec, metalCap 0.07);
// - chamber: capLuminance(`GlassShading.colour`(tint: frosted, albedo, lit, spec, rim rimPower / rimIntensity, film
//   `filmThickness[dial]` at `filmIndex` with strength `filmShare`, edge power 0), glassCap 0.12) (research D5);
// - pointer: capLuminance(frosted · (albedo · lit + pointerCore) + spec, cap 0.25);
// - source: capLuminance(c · (albedo · lit + sourceCore · g(layer 0)) + spec, cap 0.25);
// - bead: c · (albedo · lit + `look.beadGain(intensity: t, solved:)` · g) + spec; no cap (emissive; the look keeps the
//   unsolved peak below the glow threshold and the solved one above it);
// - ringFull: gold · (albedo · lit + ringCore) + spec; no cap (the glow takes it);
// - ringDim: capLuminance(gold · (albedo · lit + dimLevel) + spec, cap 0.25);
// - cageLit: capLuminance(`GlassShading.tint(white: steel, colour: red, share: cageTint)` · albedo · lit + spec, cap);
// - backdrop: not a surface class (zero here); `backdrop(q:look:palette:)` shades the backdrop quad;
// with a highlight (R03-G08-06, research D6) of strength s = `SelectionHighlight.strength(highlight)` > 0, every
// class adds s · role before its cap (metal: steel; chamber and pointer: frosted; source and bead: the packet colour;
// ringFull and ringDim: gold; cageLit: the cage tint), a capped class's cap rises to `SelectionHighlight.raisedCap`
// (max(cap, 0.40)), and an uncapped class (bead, ringFull) whose sum reaches linear luminance 1, which the fit would
// draw white, shows its role at full saturation instead (`LitShading.saturatedIfWhite`, lift M7); s = 0 takes
// exactly the unhighlighted path, so its output is bit-equal to R03-G08-05's;
// then fitted to 0 … 1 by `LitShading.fitted` and sRGB-encoded (`LitShading.encode`). The backdrop is the palette's
// `RadialGradient.color(at: q)`, sRGB-encoded. The constants are the probe's (T-R03G0805-002); a retune changes one
// named constant here and the look digest. Nothing here allocates on the heap or reads time, randomness or global
// state.
import Foundation
import VisualCoreMath
import VisualCoreParameters
import VisualCoreScenes
import VisualCoreShaderSource

/// The CPU twin of the lit Phase Prism shading and the backdrop (data-model.md §PrismShading; see the file header for
/// the formulas).
///
/// Range: any class, normal, view vector, packet, intensity, dial, layer and beat; the look is a checked `PrismLook`.
/// Cost: O(1) per call. Deterministic: pure Double arithmetic.
public enum PrismShading {
    /// The albedo factor of every lit class's base term: 0.30.
    public static let albedo: Double = 0.30
    /// The linear colour of steel (frame, marks, hub, lock, collar, dark cages): (0.78, 0.80, 0.85).
    public static let steel: SIMD3<Double> = SIMD3<Double>(0.78, 0.80, 0.85)
    /// The linear colour of the target rings: (1.0, 0.80, 0.35), gold.
    public static let gold: SIMD3<Double> = SIMD3<Double>(1.0, 0.80, 0.35)
    /// The linear colour a lit cage is tinted towards: (1.0, 0.20, 0.15), warning red.
    public static let red: SIMD3<Double> = SIMD3<Double>(1.0, 0.20, 0.15)
    /// The untinted glass and pointer colour: (0.90, 0.92, 0.95), frosted white.
    public static let frosted: SIMD3<Double> = SIMD3<Double>(0.90, 0.92, 0.95)
    /// The flat level of a dim ring before its cap: 0.10.
    public static let dimLevel: Double = 0.10
    /// The linear luminance cap of the pointer, source, dim ring and lit cage classes, specular included: 0.25.
    public static let cap: Double = 0.25
    /// The linear luminance cap of steel, specular included: 0.07 (a higher cap lets metal highlights outshine the
    /// coloured parts).
    public static let metalCap: Double = 0.07
    /// The linear luminance cap of the chamber glass, specular, rim and film included: 0.12 (probe run 1: at 0.25 the
    /// full film outshone a magenta source; the cap keeps the film's hue, so the dial stays readable).
    public static let glassCap: Double = 0.12
    /// The rim falloff exponent of the chamber glass: 2.5.
    public static let rimPower: Double = 2.5
    /// The rim-emission intensity of the chamber glass: 0.35.
    public static let rimIntensity: Double = 0.35
    /// The glow threshold of every tier with a glow: 0.55 (above the unsolved bead peak, below a solved bead and a
    /// full ring; research D3).
    public static let glowThreshold: Double = 0.55
    /// The edge power of the chamber film: 0, so the dial's film shows face-on (plan §Implementation decisions).
    public static let filmEdgePower: Double = 0

    /// The constants in canonical order (the look encoding's constants line): steel, gold, red, frosted, albedo,
    /// dimLevel, cap, metalCap, glassCap, rimPower, rimIntensity, glowThreshold, filmEdgePower, each colour as one
    /// `SIMD3`.
    ///
    /// Cost: O(1). Deterministic.
    static let canonicalConstants: [LookConstant] = [
        .color(steel), .color(gold), .color(red), .color(frosted),
        .scalar(albedo), .scalar(dimLevel), .scalar(cap), .scalar(metalCap), .scalar(glassCap),
        .scalar(rimPower), .scalar(rimIntensity), .scalar(glowThreshold), .scalar(filmEdgePower),
    ]

    /// The shimmer gain of a bead of layer `layer` of a level of `layers` layers at `beat`: the shared
    /// `TravellingWave.gain(core: 1, wave: shimmerAmplitude, length: shimmerLength, rhythm: rhythmAmplitude, position:
    /// layer ÷ max(layers, 1), beat:, period: beatPeriod)` (research D4; the source uses layer 0). Twin of
    /// `vc_travellingGain`.
    ///
    /// Range: any integers; 1 ± (shimmerAmplitude + rhythmAmplitude), so 0.2 … 1.8 at most; the crest moves from the
    /// source row downward as the beat grows, and per beat the gain changes by at most `TravellingWave.maxStep`.
    /// Cost: O(1): two sines. Deterministic.
    public static func shimmer(layer: Int, layers: Int, look: PrismLook, beat: Int) -> Double {
        TravellingWave.gain(core: 1, wave: look.shimmerAmplitude, length: look.shimmerLength,
                            rhythm: look.rhythmAmplitude, position: Double(layer) / Double(max(layers, 1)),
                            beat: beat, period: look.beatPeriod)
    }

    /// The linear colour of a part class before the fit and encode (see the file header): the value whose luminance
    /// the caps bound (metal ≤ 0.07; chamber ≤ 0.12; pointer, source, ringDim and cageLit ≤ 0.25).
    ///
    /// - Parameters:
    ///   - partClass: The shading class (``PrismPartClass``); `.backdrop` gives zero (see `backdrop(q:look:palette:)`).
    ///   - normal: The surface normal n, any length (zero gives the guarded shared terms, never NaN).
    ///   - toViewer: The direction v from the surface to the viewer, any length.
    ///   - look: The tier's look.
    ///   - packet: The packet index for source and bead, clamped into 0 … 2.
    ///   - intensity: The bead's exact intensity t = n ÷ 4^k (clamped to 0 … 1 by `beadGain`).
    ///   - solved: Whether the judgement is "solved" (bead only).
    ///   - dial: The chamber's dial for the film thickness, clamped into 0 … 3.
    ///   - layer: The bead's layer for the shimmer position (bead only; the source uses 0).
    ///   - layers: The level's layer count for the shimmer position.
    ///   - beat: The integer beat (0 under Reduce Motion).
    ///   - highlight: The selection highlight gain (R03-G08-06), reduced by `SelectionHighlight.strength` to 0 … 1
    ///     (0 by default: unhighlighted, bit-equal to R03-G08-05).
    /// - Returns: Channels ≥ 0; bead and ringFull may exceed 1. With a highlight of strength s > 0 every class adds
    ///   s · ``highlightRole(_:look:packet:)`` before its cap and a capped class's cap is
    ///   `SelectionHighlight.raisedCap` of it.
    /// - Complexity: O(1): a few square roots, at most two `pow` calls, two sines and three cosines. Deterministic.
    public static func linear(class partClass: PrismPartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                              look: PrismLook, packet: Int = 0, intensity: Double = 0, solved: Bool = false,
                              dial: Int = 0, layer: Int = 0, layers: Int = 1, beat: Int = 0,
                              highlight: Double = 0) -> SIMD3<Double> {
        let base: SIMD3<Double> = unhighlighted(class: partClass, normal: normal, toViewer: toViewer, look: look,
                                                packet: packet, intensity: intensity, solved: solved, dial: dial,
                                                layer: layer, layers: layers, beat: beat)
        let strength: Double = SelectionHighlight<Int>.strength(highlight)
        guard strength > 0 else { return base }
        let lit: SIMD3<Double> = LitShading.base(normal: normal, toViewer: toViewer, light: look.light)
        let spec: SIMD3<Double> = SIMD3<Double>(repeating: LitShading.specular(normal: normal, toViewer: toViewer,
                                                                               light: look.light))
        let role: SIMD3<Double> = highlightRole(partClass, look: look, packet: packet)
        let added: SIMD3<Double> = role * strength
        switch partClass {
        case .metal:
            return LitShading.capLuminance(steel * albedo * lit + spec + added,
                                           cap: SelectionHighlight<Int>.raisedCap(metalCap))
        case .chamber:
            return LitShading.capLuminance(chamberGlass(normal: normal, toViewer: toViewer, look: look, dial: dial,
                                                        lit: lit, spec: spec) + added,
                                           cap: SelectionHighlight<Int>.raisedCap(glassCap))
        case .pointer:
            let c: SIMD3<Double> = frosted * (albedo * lit + SIMD3<Double>(repeating: look.pointerCore)) + spec
            return LitShading.capLuminance(c + added, cap: SelectionHighlight<Int>.raisedCap(cap))
        case .source:
            let gain: Double = look.sourceCore * shimmer(layer: 0, layers: layers, look: look, beat: beat)
            let c: SIMD3<Double> = colour(packet, look: look) * (albedo * lit + SIMD3<Double>(repeating: gain)) + spec
            return LitShading.capLuminance(c + added, cap: SelectionHighlight<Int>.raisedCap(cap))
        case .bead, .ringFull:
            return LitShading.saturatedIfWhite(base + added, role: role)
        case .ringDim:
            let c: SIMD3<Double> = gold * (albedo * lit + SIMD3<Double>(repeating: dimLevel)) + spec
            return LitShading.capLuminance(c + added, cap: SelectionHighlight<Int>.raisedCap(cap))
        case .cageLit:
            return LitShading.capLuminance(role * albedo * lit + spec + added,
                                           cap: SelectionHighlight<Int>.raisedCap(cap))
        case .backdrop:
            return .zero
        }
    }

    /// The role colour a highlight adds to a class (R03-G08-06, research D6): steel for metal, frosted for chamber
    /// and pointer, the packet colour for source and bead, gold for both ring classes, the cage tint
    /// (`GlassShading.tint(white: steel, colour: red, share: cageTint)`) for cageLit and zero for the backdrop.
    ///
    /// Range: a checked look; every channel 0 … 1; `packet` clamped as in ``colour(_:look:)``. Cost: O(1).
    /// Deterministic.
    public static func highlightRole(_ partClass: PrismPartClass, look: PrismLook, packet: Int = 0) -> SIMD3<Double> {
        switch partClass {
        case .metal: return steel
        case .chamber, .pointer: return frosted
        case .source, .bead: return colour(packet, look: look)
        case .ringFull, .ringDim: return gold
        case .cageLit: return GlassShading.tint(white: steel, colour: red, share: look.cageTint)
        case .backdrop: return .zero
        }
    }

    /// The chamber's glass before its cap (shared by both paths). Cost: O(1). Deterministic.
    static func chamberGlass(normal: SIMD3<Double>, toViewer: SIMD3<Double>, look: PrismLook, dial: Int,
                             lit: SIMD3<Double>, spec: SIMD3<Double>) -> SIMD3<Double> {
        let thickness: Double = look.filmThickness[min(max(dial, 0), look.filmThickness.count - 1)]
        return GlassShading.colour(tint: frosted, albedo: albedo, lit: lit, specular: spec, normal: normal,
                                   toViewer: toViewer, rimPower: rimPower, rimIntensity: rimIntensity,
                                   thicknessNm: thickness, filmIndex: look.filmIndex, filmStrength: look.filmShare,
                                   edgePower: filmEdgePower)
    }

    /// The R03-G08-05 linear colour, unchanged (the highlight-free path of
    /// ``linear(class:normal:toViewer:look:packet:intensity:solved:dial:layer:layers:beat:highlight:)``).
    /// Cost: O(1). Deterministic.
    static func unhighlighted(class partClass: PrismPartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                              look: PrismLook, packet: Int, intensity: Double, solved: Bool,
                              dial: Int, layer: Int, layers: Int, beat: Int) -> SIMD3<Double> {
        let lit: SIMD3<Double> = LitShading.base(normal: normal, toViewer: toViewer, light: look.light)
        let spec: SIMD3<Double> = SIMD3<Double>(repeating: LitShading.specular(normal: normal, toViewer: toViewer,
                                                                               light: look.light))
        switch partClass {
        case .metal:
            return LitShading.capLuminance(steel * albedo * lit + spec, cap: metalCap)
        case .chamber:
            let thickness: Double = look.filmThickness[min(max(dial, 0), look.filmThickness.count - 1)]
            let glass: SIMD3<Double> = GlassShading.colour(tint: frosted, albedo: albedo, lit: lit, specular: spec,
                                                           normal: normal, toViewer: toViewer, rimPower: rimPower,
                                                           rimIntensity: rimIntensity, thicknessNm: thickness,
                                                           filmIndex: look.filmIndex, filmStrength: look.filmShare,
                                                           edgePower: filmEdgePower)
            return LitShading.capLuminance(glass, cap: glassCap)
        case .pointer:
            let c: SIMD3<Double> = frosted * (albedo * lit + SIMD3<Double>(repeating: look.pointerCore)) + spec
            return LitShading.capLuminance(c, cap: cap)
        case .source:
            let gain: Double = look.sourceCore * shimmer(layer: 0, layers: layers, look: look, beat: beat)
            let c: SIMD3<Double> = colour(packet, look: look) * (albedo * lit + SIMD3<Double>(repeating: gain)) + spec
            return LitShading.capLuminance(c, cap: cap)
        case .bead:
            let gain: Double = look.beadGain(intensity: intensity, solved: solved)
                * shimmer(layer: layer, layers: layers, look: look, beat: beat)
            return colour(packet, look: look) * (albedo * lit + SIMD3<Double>(repeating: gain)) + spec
        case .ringFull:
            return gold * (albedo * lit + SIMD3<Double>(repeating: look.ringCore)) + spec
        case .ringDim:
            let c: SIMD3<Double> = gold * (albedo * lit + SIMD3<Double>(repeating: dimLevel)) + spec
            return LitShading.capLuminance(c, cap: cap)
        case .cageLit:
            let tint: SIMD3<Double> = GlassShading.tint(white: steel, colour: red, share: look.cageTint)
            return LitShading.capLuminance(tint * albedo * lit + spec, cap: cap)
        case .backdrop:
            return .zero
        }
    }

    /// The sRGB-encoded colour 0 … 1 of a part class: `LitShading.encode(LitShading.fitted(linear(…)))` with the same
    /// arguments as ``linear(class:normal:toViewer:look:packet:intensity:solved:dial:layer:layers:beat:highlight:)``.
    ///
    /// Range: each channel in 0 … 1. Cost: O(1) plus three `pow` calls. Deterministic.
    public static func color(class partClass: PrismPartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                             look: PrismLook, packet: Int = 0, intensity: Double = 0, solved: Bool = false,
                             dial: Int = 0, layer: Int = 0, layers: Int = 1, beat: Int = 0,
                             highlight: Double = 0) -> SIMD3<Double> {
        let c: SIMD3<Double> = linear(class: partClass, normal: normal, toViewer: toViewer, look: look,
                                      packet: packet, intensity: intensity, solved: solved, dial: dial,
                                      layer: layer, layers: layers, beat: beat, highlight: highlight)
        return LitShading.encode(LitShading.fitted(c))
    }

    /// The clue overload of the plain `color(class:…:highlight:)` (R03-G08-07, T-R03G0807-015): `LitShading.encode(LitShading.fitted(linear(…, clueCoverage:)))`. Coverage 0
    /// gives output bit-equal to the plain overload.
    ///
    /// Range: each channel in 0 … 1. Cost: O(1) plus the plain shading. Deterministic.
    public static func color(class partClass: PrismPartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                             look: PrismLook, packet: Int = 0, intensity: Double = 0, solved: Bool = false,
                             dial: Int = 0, layer: Int = 0, layers: Int = 1, beat: Int = 0,
                             highlight: Double = 0, clueCoverage: Double) -> SIMD3<Double> {
        let c: SIMD3<Double> = linear(class: partClass, normal: normal, toViewer: toViewer, look: look,
                                      packet: packet, intensity: intensity, solved: solved, dial: dial,
                                      layer: layer, layers: layers, beat: beat, highlight: highlight,
                                      clueCoverage: clueCoverage)
        return LitShading.encode(LitShading.fitted(c))
    }

    /// The clue overload of the plain `linear(class:…:highlight:)` (R03-G08-07, T-R03G0807-015): the plain linear colour (its cap already applied) times
    /// 1 − `PrismClueSet.darkening` · `clueCoverage` (clamped to 0 … 1; non-finite counts as 0). Coverage 0 returns the
    /// plain linear colour bit for bit.
    ///
    /// Range: as the plain overload, each channel scaled by 0.55 … 1. Cost: O(1). Deterministic.
    public static func linear(class partClass: PrismPartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                              look: PrismLook, packet: Int = 0, intensity: Double = 0, solved: Bool = false,
                              dial: Int = 0, layer: Int = 0, layers: Int = 1, beat: Int = 0,
                              highlight: Double = 0, clueCoverage: Double) -> SIMD3<Double> {
        let c: SIMD3<Double> = linear(class: partClass, normal: normal, toViewer: toViewer, look: look,
                                      packet: packet, intensity: intensity, solved: solved, dial: dial,
                                      layer: layer, layers: layers, beat: beat, highlight: highlight)
        let coverage: Double = clueCoverage.isFinite ? min(max(clueCoverage, 0), 1) : 0
        guard coverage > 0 else { return c }
        return c * (1 - PrismClueSet.darkening * coverage)
    }

    /// The surface-clue coverage 0 … 1 of a clue kind at world point `position` with normal `normal` (R03-G08-07,
    /// clarification 1): the shared `SurfaceClue.coverage` of `PrismClueSet.mark(kind)` on `PrismClueSet.cell(kind)`
    /// with `PrismClueSet.antialias`; 0 for a nil kind (a part without a clue).
    ///
    /// Range: 0 … 1; non-finite input gives 0. Cost: O(1), one shared clue evaluation. Deterministic.
    public static func clueCoverage(kind: PrismClueKind?, position: SIMD3<Double>, normal: SIMD3<Double>) -> Double {
        guard let kind else { return 0 }
        let mark: SurfaceClueMark = PrismClueSet.mark(kind)
        let coverage: Double = SurfaceClue.coverage(position: position, normal: normal, cell: PrismClueSet.cell(kind),
                                                    shape: mark.shape, pattern: mark.pattern,
                                                    antialias: PrismClueSet.antialias)
        return coverage.isFinite ? min(max(coverage, 0), 1) : 0
    }

    /// The sRGB-encoded backdrop colour 0 … 1 at normalised distance `q` from the crystal's projected centre:
    /// `LitShading.encode(backdropLinear(q:look:palette:))`.
    ///
    /// Range: any q (non-finite counts as 0, q ≥ the radius gives the outer colour). Cost: O(1): at most four `pow`
    /// calls. Deterministic.
    public static func backdrop(q: Double, look: PrismLook, palette: PrismPalette) -> SIMD3<Double> {
        LitShading.encode(backdropLinear(q: q, look: look, palette: palette))
    }

    /// The linear backdrop colour at `q`: `look.backdrop(palette).color(at: q)` (the shared gradient evaluation).
    ///
    /// Range: any q; each channel ≤ 0.05 for a checked look, brightest at q = 0. Cost: O(1): one `pow`.
    /// Deterministic.
    public static func backdropLinear(q: Double, look: PrismLook, palette: PrismPalette) -> SIMD3<Double> {
        look.backdrop(palette).color(at: q)
    }

    /// The class of a vertex of a part of kind `kind` with decoded part code `code` under `states`: frame → metal;
    /// cages: code t + 1 → cageLit when `states.cages[t] > 0.5`, else metal; chamber: 0 chamber, 3 pointer, others
    /// metal (arm marks, hub, lock); source: 0 source, others metal (marks, collar); rings: code r + 1 → ringFull when
    /// `states.rings[r] > 0.5`, else ringDim; light: f + 1 → bead, 0 (uncoded) → metal. A code outside its kind's range
    /// gives the kind's quiet class (metal, or ringDim for rings).
    ///
    /// Range: any code. Cost: O(1). Deterministic.
    public static func partClass(kind: PrismPartKind, code: Int, states: PrismStateUniforms) -> PrismPartClass {
        switch kind {
        case .frame:
            return .metal
        case .cages:
            let trap: Int = code - 1
            guard trap >= 0, trap < states.cages.count else { return .metal }
            return states.cages[trap] > 0.5 ? .cageLit : .metal
        case .chamber:
            switch code {
            case 0: return .chamber
            case 3: return .pointer
            default: return .metal
            }
        case .source:
            return code == 0 ? .source : .metal
        case .rings:
            let ring: Int = code - 1
            guard ring >= 0, ring < states.rings.count else { return .ringDim }
            return states.rings[ring] > 0.5 ? .ringFull : .ringDim
        case .light:
            // Code 0 is an uncoded (fallback) vertex: drawn lit untinted as metal, like the GPU, never as a glow.
            return code > 0 ? .bead : .metal
        }
    }

    /// The packet colour of `packet` clamped into the look's colours. Cost: O(1). Deterministic.
    static func colour(_ packet: Int, look: PrismLook) -> SIMD3<Double> {
        look.packetColours[min(max(packet, 0), look.packetColours.count - 1)]
    }
}
