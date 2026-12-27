// VaultShading — feature R03-G16-05 T-R03G1605-019, 025 (agent B) (FR-R03G1605-001 … 003, 005, 006, 008, 009, 015;
// data-model.md §VaultShading, §VaultPartClass; research D0, D2 … D5; contract
// specs/r03-g16-05-glsl-lighting-and-post-processing-v/contracts/look.md). The CPU twin of the Color Vaults shading
// (`cv_shadeLinear`) and the backdrop, built on the shared terms only: the base lighting of `LitShading` (hemisphere
// ambient, Lambert key, Blinn–Phong specular, zero-vector guards, luminance cap, luminance-preserving fit, sRGB
// encode), the shared lamp `LitShading.lamp`, the glass composition `GlassShading.colour` with its thin film and
// `GlassShading.tint`, the hue wheel `HueWheel.z12`, the travelling-wave gain of `TravellingWave` and the shared
// `RadialGradient`. The GLSL mirrors it term by term (parity 2/255 per channel) and reads its constants from here (one
// owner per value).
//
// With base = `LitShading.base`, spec = `LitShading.specular` on every channel (a grey), h = `hue(step:)` of the
// class's hue, lamp(c, a, k) = `LitShading.lamp(colour: c, albedo: a, base: base, specular: spec, core: k)` and
// warn = `warnColour(look:)` (research D3):
// - floorLit: G = `GlassShading.colour`(tint(frosted, h, floorTint), albedo, base, spec, rim rimPower / rimIntensity,
//   film `filmThickness(q:look:)` at filmIndex with strength `look.filmShare(variety:)`, edge power 0) and
//   P = `pool(hue:q:look:variety:)`; unsolved capLuminance(G + P, floorCap 0.25); solved capLuminance(G, glassCap
//   0.12) + solvedGain · P (uncapped: the glow takes the pool);
// - floorDark: capLuminance(h · albedo · base + spec, metalCap 0.07);
// - tileOpen: capLuminance(`GlassShading.colour`(tint(frosted, h, tileTint), the same glass at filmMax), tileCap 0.20);
// - tileFilter: capLuminance(h · filterAlbedo · base + spec, metalCap 0.07);
// - pointerPass: capLuminance(lamp(h, albedo, pointerCore), cap 0.25);
// - pointerClosed: capLuminance(steel · albedo · base + spec, metalCap 0.07);
// - tube: lamp(h, tubeAlbedo, `tubeGain(s:look:variety:beat:)`), uncapped (h at the fractional step hue_p + δ · s);
// - beaconHeld: lamp(h, albedo, beaconCore), uncapped; beaconDim: capLuminance(lamp(h, albedo, dimLevel), cap 0.25);
// - starHeld: lamp(frosted, albedo, starCore), uncapped;
// - warn (a failing dark target and every clash bar): capLuminance(lamp(warn, albedo, dimLevel), cap 0.25);
// - backdrop: the prism palette's `backdropLinear(q:look:palette:)` (the backdrop quad is shaded by
//   `backdrop(q:look:palette:)` with the level's palette);
// with a selection highlight (R03-G16-06 T-R03G1606-012, data-model.md §VaultShading highlight, research D6) of
// strength k = `SelectionHighlight.strength(highlight)` > 0, k · `highlightRole(_:hue:look:)` is added to every
// surface class: to a capped class after its own cap, so the raised cap uncovers no film, the sum then capped at
// `SelectionHighlight.raisedCap` (max(cap, 0.40)); and an uncapped class (tube, beaconHeld, starHeld) or a solved
// floor (glass at its cap and role under the raised cap, then the pool) whose sum reaches linear luminance 1, which the
// fit would draw white, shows its role at full saturation instead (`LitShading.saturatedIfWhite`); k = 0 takes exactly
// the R03-G16-05 path, bit-equal;
// with a hue or star mark (R03-G16-07 T-R03G1607-018, `VaultClueSet`) of coverage m > 0 every surface class is then
// multiplied by 1 − 0.45 · m; m = 0 returns the unmarked colour bit for bit;
// then `LitShading.fitted` and `LitShading.encode` (`color(...)`). The constants are the probe's (T-R03G1605-017); a
// retune changes one named constant here and the look digest. Nothing here reads time, randomness or global state.
import ColorVaultsCore
import Foundation
import VisualCoreMath
import VisualCoreParameters
import VisualCoreScenes
import VisualCoreShaderSource

/// The CPU twin of the Color Vaults GLSL (research D3), term by term, in Double (see the file header for the
/// formulas).
///
/// Range: any class, normal, view vector, hue, pool distance, arc fraction and beat; the look is a checked
/// `VaultLook`. Cost: O(1) per call. Deterministic: pure Double arithmetic.
public enum VaultShading {
    /// The linear colours of steel (closed pointers; the white of the warning tint), frosted glass (floors, open
    /// tiles, held dark targets) and warning red: (0.78, 0.80, 0.85), (0.90, 0.92, 0.95), (1.0, 0.20, 0.15).
    public static let steel: SIMD3<Double> = SIMD3<Double>(0.78, 0.80, 0.85),
                      frosted: SIMD3<Double> = SIMD3<Double>(0.90, 0.92, 0.95),
                      red: SIMD3<Double> = SIMD3<Double>(1.0, 0.20, 0.15)
    /// The albedo of every lit class's base term 0.30, the tubes' albedo 0.15, the cap of passing pointers, dim
    /// targets and warnings 0.25, the metal cap of dark floors, filter tiles and closed pointers 0.07, and the
    /// unsolved floor cap 0.25 (linear luminance, specular included).
    public static let albedo: Double = 0.30,
                      tubeAlbedo: Double = 0.15,
                      cap: Double = 0.25,
                      metalCap: Double = 0.07,
                      floorCap: Double = 0.25
    /// The open tile cap 0.20, the solved floor's glass cap 0.12, and the glass rim power 2.5 and intensity 0.35.
    public static let tileCap: Double = 0.20, glassCap: Double = 0.12, rimPower: Double = 2.5,
                      rimIntensity: Double = 0.35
    /// The glow threshold of every tier with a glow, 0.55, and the floor film's edge power 0 (the film shows face-on).
    public static let glowThreshold: Double = 0.55, filmEdgePower: Double = 0
    /// The constants in encoding order, for `LookEncoding.constantsLine`: steel, frosted, red, albedo, tubeAlbedo,
    /// cap, metalCap, floorCap, tileCap, glassCap, rimPower, rimIntensity, glowThreshold, filmEdgePower (research D9).
    /// Range: 14 constants (21 fields). Cost: built once. Deterministic.
    public static let constants: [LookConstant] = [
        .color(steel), .color(frosted), .color(red), .scalar(albedo), .scalar(tubeAlbedo), .scalar(cap),
        .scalar(metalCap), .scalar(floorCap), .scalar(tileCap), .scalar(glassCap), .scalar(rimPower),
        .scalar(rimIntensity), .scalar(glowThreshold), .scalar(filmEdgePower),
    ]

    /// `HueWheel.z12.linear(step:)` (integer or fractional step). Range: any step (non-finite gives the wheel's
    /// grey); channels 0 … 1. Cost: O(1). Deterministic.
    public static func hue(step: Double) -> SIMD3<Double> {
        HueWheel.z12.linear(step: step)
    }

    /// 1 − clamp(q ÷ poolRadius, 0, 1)^poolFalloff through the shared `RadialGradient` (inner 1, outer 0): w(0) 1,
    /// w(0.5) 0.548844 and w(≥ 0.85) 0 on the standard table.
    ///
    /// Range: any q (non-finite counts as 0); 0 … 1, non-increasing in q. Cost: O(1): one `pow`. Deterministic.
    public static func poolWeight(q: Double, look: VaultLook) -> Double {
        do throws(RadialGradientError) {
            let gradient: RadialGradient = try RadialGradient(inner: SIMD3<Double>(repeating: 1), outer: .zero,
                                                              radius: look.poolRadius, falloff: look.poolFalloff)
            return gradient.color(at: q).x
        } catch {
            // Unreachable for a checked look (radius 0.1 … 1, falloff 0.25 … 4).
            return 0
        }
    }

    /// (h ÷ Y(h)) · poolLevel · poolGlow · w(q) for an integer hue 0 … 11 (`HueWheel.z12.linear(wrapping:)`, Y the
    /// Rec. 709 luminance), so the pool's luminance is poolLevel · poolGlow · w(q) whatever the hue.
    ///
    /// Range: any integer hue (reduced mod 12) and q; luminance 0 … 1.2 for a checked look and variety. Cost: O(1).
    /// Deterministic.
    public static func pool(hue: Int, q: Double, look: VaultLook, variety: VaultVariety) -> SIMD3<Double> {
        let h: SIMD3<Double> = HueWheel.z12.linear(wrapping: hue)
        return LitShading.levelled(h, luminance: look.poolLevel(variety: variety) * poolWeight(q: q, look: look))
    }

    /// filmMin + (filmMax − filmMin) · clamp(q, 0, 1) nanometres (FR-R03G1605-003).
    ///
    /// Range: any q (non-finite counts as 0); filmMin … filmMax. Cost: O(1). Deterministic.
    public static func filmThickness(q: Double, look: VaultLook) -> Double {
        let clamped: Double = q.isFinite ? min(max(q, 0), 1) : 0
        return look.filmMin + (look.filmMax - look.filmMin) * clamped
    }

    /// tint(steel, red, warnTint): `GlassShading.tint(white: steel, colour: red, share: look.warnTint)`; (0.956,
    /// 0.320, 0.290) on the standard table.
    ///
    /// Range: a checked look; every channel 0 … 1. Cost: O(1). Deterministic.
    public static func warnColour(look: VaultLook) -> SIMD3<Double> {
        GlassShading.tint(white: steel, colour: red, share: look.warnTint)
    }

    /// tubeCore · `TravellingWave.gain(core: 1, wave: pulseAmplitude, length: pulseLength · tubePulse, rhythm:
    /// rhythmAmplitude, position: s, beat:, period: beatPeriod)`, the beat first reduced modulo the period
    /// (`TravellingWave.reducedBeat`), as the GPU receives it.
    ///
    /// Range: any s and beat; tubeCore · (1 ± (pulseAmplitude + rhythmAmplitude)); per beat the change is at most
    /// tubeCore · `TravellingWave.maxStep`; the crest moves from s = 0 to s = 1 as the beat grows. Cost: O(1): two
    /// sines. Deterministic.
    public static func tubeGain(s: Double, look: VaultLook, variety: VaultVariety, beat: Int) -> Double {
        let reduced: Int = TravellingWave.reducedBeat(beat, period: look.beatPeriod)
        return look.tubeCore * TravellingWave.gain(core: 1, wave: look.pulseAmplitude,
                                                   length: look.pulseLength(variety: variety),
                                                   rhythm: look.rhythmAmplitude, position: s, beat: reduced,
                                                   period: look.beatPeriod)
    }

    /// The linear colour of a class before the fit (research D3). `hue` is the integer hue of rooms, tiles,
    /// pointers and targets or the fractional tube step; `q` the pool distance; `s` the tube arc fraction.
    ///
    /// - Parameters:
    ///   - partClass: The shading class; `.backdrop` gives the prism backdrop at `q`.
    ///   - normal: The surface normal, any length (zero gives the guarded shared terms, never NaN).
    ///   - toViewer: The direction from the surface to the viewer, any length.
    ///   - look: The tier's look.
    ///   - hue: The hue step (floors and the pool round it to the nearest integer, mod 12).
    ///   - q: The distance from the room centre over its circumradius (floors) or the backdrop distance.
    ///   - solved: Whether the judgement is "solved" (floorLit only).
    ///   - s: The tube's arc fraction 0 … 1 (tube only).
    ///   - variety: The curriculum entry's variety (film share, pool level, pulse length).
    ///   - beat: The integer beat (0 under Reduce Motion).
    ///   - highlight: The selection highlight gain (R03-G16-06), reduced by `SelectionHighlight.strength` to 0 … 1;
    ///     0 (the default), negative or non-finite is unhighlighted, bit-equal to R03-G16-05. The backdrop ignores it.
    ///   - clueCoverage: The coverage of a mark (R03-G16-07, `clueCoverage(_:position:normal:centre:radius:)`), clamped
    ///     to 0 … 1; the result is multiplied by 1 − `VaultClueSet.darkening` · coverage, after the cap and the
    ///     highlight. 0 (the default), negative or non-finite is unmarked, bit-equal to R03-G16-06. The backdrop
    ///     ignores it.
    /// - Returns: Channels ≥ 0; floorLit solved, tube, beaconHeld and starHeld may exceed 1; every capped class's
    ///   luminance is at or below its cap, or at or below `SelectionHighlight.raisedCap` of it when highlighted.
    /// - Complexity: O(1): a few square roots, at most four `pow` calls, two sines. Deterministic.
    public static func linear(class partClass: VaultPartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                              look: VaultLook, hue: Double = 0, q: Double = 0, solved: Bool = false,
                              s: Double = 0, variety: VaultVariety = .neutral, beat: Int = 0,
                              highlight: Double = 0, clueCoverage: Double = 0) -> SIMD3<Double> {
        let unmarked: SIMD3<Double> = unmarkedLinear(class: partClass, normal: normal, toViewer: toViewer, look: look,
                                                     hue: hue, q: q, solved: solved, s: s, variety: variety,
                                                     beat: beat, highlight: highlight)
        guard clueCoverage.isFinite, clueCoverage > 0, partClass != .backdrop else { return unmarked }
        return unmarked * (1 - VaultClueSet.darkening * min(clueCoverage, 1))
    }

    /// The coverage of the mark `kind` at a world point of a floor or beacon (R03-G16-07, research D5): the shared
    /// `SurfaceClue.coverage` of `VaultClueSet.mark(_:)` at `VaultClueSet.cluePoint(_:centre:radius:)` with the cell
    /// `VaultClueSet.cellShare` · radius.
    ///
    /// - Parameters:
    ///   - kind: What the mark says; nil (a dark floor, a chamber without a target) gives 0.
    ///   - position: The world point.
    ///   - normal: The surface normal at the point.
    ///   - centre: The room's floor centre (x, 0, z) or `VaultClueSet.beaconCentre(_:)`.
    ///   - radius: The room's circumradius; one that is not finite and above 0 gives 0.
    /// - Returns: 0 … 1.
    /// - Complexity: O(1). Deterministic.
    public static func clueCoverage(_ kind: VaultClueKind?, position: SIMD3<Double>, normal: SIMD3<Double>,
                                    centre: SIMD3<Double>, radius: Double) -> Double {
        guard let kind, radius.isFinite, radius > 0 else { return 0 }
        let mark: SurfaceClueMark = VaultClueSet.mark(kind)
        return SurfaceClue.coverage(position: VaultClueSet.cluePoint(position, centre: centre, radius: radius),
                                    normal: normal, cell: VaultClueSet.cellShare * radius, shape: mark.shape,
                                    pattern: mark.pattern, antialias: VaultClueSet.antialias)
    }

    /// `linear` without the mark: the R03-G16-06 colour, highlight included. Cost and determinism as `linear`.
    private static func unmarkedLinear(class partClass: VaultPartClass, normal: SIMD3<Double>,
                                       toViewer: SIMD3<Double>, look: VaultLook, hue: Double, q: Double,
                                       solved: Bool, s: Double, variety: VaultVariety, beat: Int,
                                       highlight: Double) -> SIMD3<Double> {
        let c: Composition = composition(class: partClass, normal: normal, toViewer: toViewer, look: look, hue: hue,
                                         q: q, solved: solved, s: s, variety: variety, beat: beat)
        let strength: Double = SelectionHighlight<Int>.strength(highlight)
        guard strength > 0, partClass != .backdrop else {
            guard let classCap = c.cap else { return c.colour }
            let capped: SIMD3<Double> = LitShading.capLuminance(c.colour, cap: classCap)
            guard let over = c.over else { return capped }
            return capped + over
        }
        let role: SIMD3<Double> = highlightRole(partClass, hue: hue, look: look)
        let added: SIMD3<Double> = role * strength
        guard let classCap = c.cap else { return LitShading.saturatedIfWhite(c.colour + added, role: role) }
        let capped: SIMD3<Double> = LitShading.capLuminance(LitShading.capLuminance(c.colour, cap: classCap) + added,
                                                            cap: SelectionHighlight<Int>.raisedCap(classCap))
        guard let over = c.over else { return capped }
        return LitShading.saturatedIfWhite(capped + over, role: role)
    }

    /// The role colour a selection highlight adds to a class (R03-G16-06, research D6): the class's own hue colour
    /// `hue(step:)` for floorLit, floorDark, tileOpen, tileFilter, pointerPass, tube, beaconHeld and beaconDim; steel
    /// for pointerClosed; frosted for starHeld; `warnColour(look:)` for warn; zero for the backdrop, which is never
    /// highlighted.
    ///
    /// Range: any class and hue step (non-finite gives the wheel's grey) and a checked look; channels 0 … 1.
    /// Cost: O(1). Deterministic.
    public static func highlightRole(_ partClass: VaultPartClass, hue: Double, look: VaultLook) -> SIMD3<Double> {
        switch partClass {
        case .floorLit, .floorDark, .tileOpen, .tileFilter, .pointerPass, .tube, .beaconHeld, .beaconDim:
            return self.hue(step: hue)
        case .pointerClosed: return steel
        case .starHeld: return frosted
        case .warn: return warnColour(look: look)
        case .backdrop: return .zero
        }
    }

    /// A class's colour before its luminance cap, the cap (nil: uncapped) and the light added over the capped colour
    /// (the solved floor's pool; nil: none). Range: channels ≥ 0. Cost: O(1) storage. Deterministic.
    private struct Composition {
        var colour: SIMD3<Double>
        var cap: Double?
        var over: SIMD3<Double>?
    }

    /// The terms of a class before the highlight, the cap and the fit (research D3), with the arguments of
    /// `linear(class:normal:toViewer:look:hue:q:solved:s:variety:beat:highlight:)`. Range: as there. Cost: O(1).
    /// Deterministic.
    private static func composition(class partClass: VaultPartClass, normal: SIMD3<Double>,
                                    toViewer: SIMD3<Double>, look: VaultLook, hue: Double, q: Double, solved: Bool,
                                    s: Double, variety: VaultVariety, beat: Int) -> Composition {
        let base: SIMD3<Double> = LitShading.base(normal: normal, toViewer: toViewer, light: look.light)
        let spec: SIMD3<Double> = SIMD3<Double>(repeating: LitShading.specular(normal: normal, toViewer: toViewer,
                                                                               light: look.light))
        let h: SIMD3<Double> = self.hue(step: hue)
        switch partClass {
        case .floorLit:
            let glass: SIMD3<Double> = GlassShading.colour(tint: GlassShading.tint(white: frosted, colour: h,
                                                                                   share: look.floorTint),
                                                           albedo: albedo, lit: base, specular: spec, normal: normal,
                                                           toViewer: toViewer, rimPower: rimPower,
                                                           rimIntensity: rimIntensity,
                                                           thicknessNm: filmThickness(q: q, look: look),
                                                           filmIndex: look.filmIndex,
                                                           filmStrength: look.filmShare(variety: variety),
                                                           edgePower: filmEdgePower)
            let pooled: SIMD3<Double> = pool(hue: integerHue(hue), q: q, look: look, variety: variety)
            if solved {
                return Composition(colour: glass, cap: glassCap, over: pooled * look.solvedGain)
            }
            return Composition(colour: glass + pooled, cap: floorCap)
        case .floorDark:
            return Composition(colour: h * albedo * base + spec, cap: metalCap)
        case .tileOpen:
            let glass: SIMD3<Double> = GlassShading.colour(tint: GlassShading.tint(white: frosted, colour: h,
                                                                                   share: look.tileTint),
                                                           albedo: albedo, lit: base, specular: spec, normal: normal,
                                                           toViewer: toViewer, rimPower: rimPower,
                                                           rimIntensity: rimIntensity, thicknessNm: look.filmMax,
                                                           filmIndex: look.filmIndex,
                                                           filmStrength: look.filmShare(variety: variety),
                                                           edgePower: filmEdgePower)
            return Composition(colour: glass, cap: tileCap)
        case .tileFilter:
            return Composition(colour: h * look.filterAlbedo * base + spec, cap: metalCap)
        case .pointerPass:
            return Composition(colour: LitShading.lamp(colour: h, albedo: albedo, base: base, specular: spec,
                                                       core: look.pointerCore), cap: cap)
        case .pointerClosed:
            return Composition(colour: steel * albedo * base + spec, cap: metalCap)
        case .tube:
            return Composition(colour: LitShading.lamp(colour: h, albedo: tubeAlbedo, base: base, specular: spec,
                                                       core: tubeGain(s: s, look: look, variety: variety,
                                                                      beat: beat)))
        case .beaconHeld:
            return Composition(colour: LitShading.lamp(colour: h, albedo: albedo, base: base, specular: spec,
                                                       core: look.beaconCore))
        case .beaconDim:
            return Composition(colour: LitShading.lamp(colour: h, albedo: albedo, base: base, specular: spec,
                                                       core: look.dimLevel), cap: cap)
        case .starHeld:
            return Composition(colour: LitShading.lamp(colour: frosted, albedo: albedo, base: base, specular: spec,
                                                       core: look.starCore))
        case .warn:
            return Composition(colour: LitShading.lamp(colour: warnColour(look: look), albedo: albedo, base: base,
                                                       specular: spec, core: look.dimLevel), cap: cap)
        case .backdrop:
            return Composition(colour: backdropLinear(q: q, look: look, palette: .prism))
        }
    }

    /// `LitShading.encode(LitShading.fitted(linear(...)))`, sRGB 0 … 1, with the same arguments as
    /// `linear(class:normal:toViewer:look:hue:q:solved:s:variety:beat:highlight:clueCoverage:)`; `highlight` and
    /// `clueCoverage` 0 (the defaults), negative or non-finite are bit-equal to R03-G16-05.
    ///
    /// Range: each channel 0 … 1. Cost: O(1) plus three `pow` calls. Deterministic.
    public static func color(class partClass: VaultPartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                             look: VaultLook, hue: Double = 0, q: Double = 0, solved: Bool = false,
                             s: Double = 0, variety: VaultVariety = .neutral, beat: Int = 0,
                             highlight: Double = 0, clueCoverage: Double = 0) -> SIMD3<Double> {
        let c: SIMD3<Double> = linear(class: partClass, normal: normal, toViewer: toViewer, look: look, hue: hue, q: q,
                                      solved: solved, s: s, variety: variety, beat: beat, highlight: highlight,
                                      clueCoverage: clueCoverage)
        return LitShading.encode(LitShading.fitted(c))
    }

    /// The palette's backdrop colour at q (linear): `look.backdrop(palette).color(at: q)`.
    ///
    /// Range: any q (non-finite counts as 0); each channel ≤ 0.05 for a checked look, brightest at q = 0, the outer
    /// colour from q ≥ the radius. Cost: O(1): one `pow`. Deterministic.
    public static func backdropLinear(q: Double, look: VaultLook, palette: VaultPalette) -> SIMD3<Double> {
        look.backdrop(palette).color(at: q)
    }

    /// The palette's backdrop colour at q, sRGB-encoded: `LitShading.encode(backdropLinear(q:look:palette:))`.
    ///
    /// Range: each channel 0 … 1. Cost: O(1): at most four `pow` calls. Deterministic.
    public static func backdrop(q: Double, look: VaultLook, palette: VaultPalette) -> SIMD3<Double> {
        LitShading.encode(backdropLinear(q: q, look: look, palette: palette))
    }

    /// The class of a vertex of `kind` with `code` under `states` (gate parts: `gate` names the chamber); a code at
    /// or past its count takes the part's non-emitting case (plan §Fail-closed, checklist F11):
    /// - vault: code c below `states.roomCount` → floorLit when `roomLit[c]` > 0.5, else floorDark; otherwise
    ///   floorDark;
    /// - gate: code 12 (`VaultPartCodes.pointerCode`) → pointerPass when the gate's pointer passes, else pointerClosed;
    ///   code i in 0 … 11 → tileFilter when tile i lies on the filter arc, else tileOpen; any other code → tile 0's
    ///   class; a gate outside 1 ..< roomCount → tileOpen (pointerClosed for the pointer code);
    /// - lights: code j below `states.tubeCount` → tube; otherwise warn (a code past the tube count draws the warn
    ///   class);
    /// - targets: code t below `states.targetCount` → for a dark target (12) starHeld when it holds, else warn; for a
    ///   hue target beaconHeld when it holds, else beaconDim; otherwise beaconDim (hue 0);
    /// - clashes: warn.
    /// Never a red pointer and never warn on a hue target.
    ///
    /// Range: any code and gate. Cost: O(1). Deterministic.
    public static func partClass(kind: VaultPartKind, code: Int, states: VaultStateUniforms,
                                 gate: Int = 0) -> VaultPartClass {
        switch kind {
        case .vault:
            guard code >= 0, code < states.roomCount, code < states.roomLit.count else { return .floorDark }
            return states.roomLit[code] > 0.5 ? .floorLit : .floorDark
        case .gate:
            let validGate: Bool = gate >= 1 && gate < states.roomCount && gate < states.tiles.count
                && gate < states.pointers.count
            if code == VaultPartCodes.pointerCode {
                guard validGate else { return .pointerClosed }
                return states.pointers[gate].x > 0.5 ? .pointerPass : .pointerClosed
            }
            guard validGate else { return .tileOpen }
            let tiles: [Float] = states.tiles[gate]
            let tile: Int = code >= 0 && code < tiles.count ? code : 0
            guard tile < tiles.count else { return .tileOpen }
            return tiles[tile] > 0.5 ? .tileFilter : .tileOpen
        case .lights:
            return code >= 0 && code < states.tubeCount ? .tube : .warn
        case .targets:
            guard code >= 0, code < states.targetCount, code < states.targets.count else { return .beaconDim }
            let target: SIMD2<Float> = states.targets[code]
            let holds: Bool = target.y > 0.5
            if Int(target.x.rounded()) == ColorVaultsLevel.darkTarget {
                return holds ? .starHeld : .warn
            }
            return holds ? .beaconHeld : .beaconDim
        case .clashes:
            return .warn
        }
    }

    /// The integer hue 0 … 11 nearest to `hue` (rounded half away from zero, reduced mod 12); 0 for a non-finite or
    /// huge value. Range: 0 … 11. Cost: O(1). Deterministic.
    static func integerHue(_ hue: Double) -> Int {
        guard hue.isFinite, abs(hue) < 1e9 else { return 0 }
        let rounded: Int = Int(hue.rounded())
        return ((rounded % 12) + 12) % 12
    }
}
