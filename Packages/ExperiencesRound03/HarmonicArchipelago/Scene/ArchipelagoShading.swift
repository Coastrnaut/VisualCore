// ArchipelagoShading — feature R03-G04-05 T-R03G0405-011 (agent C) (FR-R03G0405-001 … 003, 005, 006; data-model.md
// §ArchipelagoShading; research D3, D4, D5, D10; spec clarification 3; contract
// specs/r03-g04-05-glsl-lighting-and-post-processing-v/contracts/look.md). The CPU twin of the Harmonic Archipelago
// shading function `ha_shade`, built on the shared terms only: the base lighting of `LitShading` (hemisphere ambient,
// Lambert key, Blinn–Phong specular, zero-vector guards, luminance, luminance cap, sRGB encode), the rim emission of
// `SurfaceShading` and the travelling-wave gain of `TravellingWave`. The GLSL mirrors it term by term (parity 2/255
// per channel) and reads its constants from here.
//
// With base = `LitShading.base`, spec = `LitShading.specular` (white, the light's specular intensity included),
// rim(p, i) = `SurfaceShading.rimEmission`, role the R03-G04-04 role colour (`ArchipelagoColorRole.linear`), uv.x the
// island crown flag or the membrane's (v + 1) ÷ 2, v the interference value −1 … 1, s = uv.y the arc-length fraction
// and g = `TravellingWave.gain(core: membraneCore, wave: shimmerAmplitude, length: shimmerLength, rhythm:
// rhythmAmplitude, position: s, beat:, period: beatPeriod)`:
// - island: crown = capLuminance(role · base + spec, islandCap 0.26); the colour is crown · mix(rockShade, 1, uv.x),
//   so the rock (uv.x 0) is rockShade (0.30) · (role · base + spec) capped at rockShade · islandCap, which is
//   strictly darker than the crown under every normal (the cap is homogeneous in its colour and cap);
// - membrane, held: role · membraneAlbedo (0.12) · base + role · g · (1 − interference + interference · (v + 1) ÷ 2)
//   + role · rim(rimPower, rimIntensity); no cap (the glow takes it);
// - membrane, ghost: ghost (0.32, 0.36, 0.40) · base · (ghostFloor 0.6 + (1 − ghostFloor) · (v + 1) ÷ 2) + spec,
//   the whole colour capped at ghostCap 0.25 (clarification 3: the specular is under the cap);
// - stone: role · stoneAlbedo (0.18) · base + spec, capped at 0.25;
// - storm: role · stormAlbedo (0.12) · base + stormRimColor (0.5, 0.6, 1.0) · rim(rimPower, stormRim), capped at
//   stormCap 0.20;
// with a selection (R03-G04-06, research D5) of strength `select` > 0 the island, membrane (held and ghost) and stone
// classes add select · role before their cap, and their cap rises to `selectionCap` 0.40 (a held membrane has no
// cap); storms are never selected, and `select` 0 takes exactly the unselected path, so the output is bit-equal;
// then fitted to 0 … 1 by the luminance-preserving desaturation (`fitted`, Prism Symphony's rule) and sRGB-encoded
// (`LitShading.encode`). uv.x is clamped to 0 … 1 (non-finite counts as 0.5, interference 0); a non-finite uv.y
// counts as 0 (`TravellingWave`). Every class is non-decreasing in v in luminance. Nothing here allocates on the heap
// or reads time, randomness or global state.
//
// R03-G04-07 (T-R03G0407-015; FR-R03G0407-008; research D4): the bridge clue darkens the linear colour by
// 1 − `clueDarkening` (0.45) · coverage before the fit and encode, the coverage being the shared
// `SurfaceClue.coverage` of the part's clue (shape, pattern) at the world point with cell `cell` and antialias
// `clueAntialias` (0.08); islands carry none. Coverage 0 (clues off) gives the plain colour bit for bit (factor 1).
import Foundation
import VisualCoreParameters
import VisualCoreScenes
import VisualCoreShaderSource

/// The CPU twin of the lit part shading (data-model.md §ArchipelagoShading; see the file header for the formulas).
///
/// Range: any role, normal, view vector, uv and beat; the look is a checked `ArchipelagoLook`. Cost: O(1) per call.
/// Deterministic: pure Double arithmetic.
public enum ArchipelagoShading {
    /// The fraction of the island colour kept on the rock (uv.x 0): 0.60 of the crown's lit colour and cap.
    public static let rockShade: Double = 0.60
    /// The linear luminance cap of the island part (rock and crown, specular included): 0.26, the highest cap of a
    /// non-emissive part, so a glow's soft start must lie above it.
    public static let islandCap: Double = 0.26
    /// The albedo factor of a held membrane's lit (non-emissive) term: 0.12.
    public static let membraneAlbedo: Double = 0.12
    /// The albedo factor of the stepping stones: 0.12.
    public static let stoneAlbedo: Double = 0.12
    /// The albedo factor of the storm volumes: 0.05.
    public static let stormAlbedo: Double = 0.05
    /// The linear luminance cap of the storm part, rim light included: 0.20.
    public static let stormCap: Double = 0.20
    /// The linear colour of a ghost (unheld) membrane: (0.32, 0.36, 0.40).
    public static let ghost: SIMD3<Double> = SIMD3<Double>(0.32, 0.36, 0.40)
    /// The linear luminance cap of ghost membranes and stones, specular included (clarification 3): 0.25.
    public static let ghostCap: Double = 0.25
    /// The share of a ghost's lit colour kept at interference value −1: 0.6 (1 at value +1).
    public static let ghostFloor: Double = 0.6
    /// The cold colour of the storm's rim light: (0.5, 0.6, 1.0).
    public static let stormRimColor: SIMD3<Double> = SIMD3<Double>(0.5, 0.6, 1.0)
    /// The linear luminance cap of a selected island, ghost membrane or stone (R03-G04-06 FR-R03G0406-006): 0.40.
    /// R03-G05-06 T-009: the shared `SelectionHighlight.cap`.
    public static let selectionCap: Double = SelectionHighlight<ArchipelagoSelection>.cap

    /// sRGB-encoded colour 0 … 1 of a part class (see the file header); zero vectors give the guarded shared terms.
    ///
    /// - Parameters:
    ///   - partClass: The shading class (island, membrane, stone or storm).
    ///   - role: The role colour in linear RGB (`ArchipelagoColorRole.linear`); unused by ghost membranes.
    ///   - normal: The surface normal n, any length.
    ///   - toViewer: The direction v from the surface to the viewer, any length.
    ///   - look: The tier's look.
    ///   - uvx: The vertex's uv.x: the island crown flag (0 rock, 1 crown) or the membrane's (v + 1) ÷ 2; clamped to
    ///     0 … 1, a non-finite value counts as 0.5. Unused by stones and storms (0 by default).
    ///   - uvy: The membrane's arc-length fraction s for the shimmer (0 by default; non-finite counts as 0).
    ///   - beat: The integer beat, reduced mod `look.beatPeriod` (held membranes only; 0 by default).
    ///   - held: True when the membrane is held (`ArchipelagoMembraneStates.held`); membranes only (true by default).
    ///   - select: The selection strength, 0 … 1 (0 by default: unselected; R03-G04-06); ignored by storms; a
    ///     non-finite or non-positive value counts as 0, values above 1 as 1.
    /// - Returns: `LitShading.encode(LitShading.fitted(c))` (the luminance-preserving desaturation); each channel
    ///   in 0 … 1.
    /// - Complexity: O(1): a few square roots, at most four `pow` calls and two sines. Deterministic.
    public static func color(_ partClass: ArchipelagoPartClass, role: SIMD3<Double>, normal: SIMD3<Double>,
                             toViewer: SIMD3<Double>, look: ArchipelagoLook, uvx: Double = 0, uvy: Double = 0,
                             beat: Int = 0, held: Bool = true, select: Double = 0) -> SIMD3<Double> {
        let c: SIMD3<Double> = linear(partClass, role: role, normal: normal, toViewer: toViewer, look: look,
                                      uvx: uvx, uvy: uvy, beat: beat, held: held, select: select)
        return LitShading.encode(LitShading.fitted(c))
    }

    /// The linear colour c of a part class before the fit and encode (see the file header): the value whose
    /// luminance the caps bound (island ≤ 0.26, ghost membrane and stone ≤ 0.25, storm ≤ 0.20; with `select` > 0
    /// island, ghost membrane and stone ≤ `selectionCap` 0.40).
    ///
    /// Range: channels ≥ 0 for any input (the shared terms are non-negative); a held membrane may exceed 1.
    /// Parameters as ``color(_:role:normal:toViewer:look:uvx:uvy:beat:held:select:)``.
    /// Cost: O(1). Deterministic.
    public static func linear(_ partClass: ArchipelagoPartClass, role: SIMD3<Double>, normal: SIMD3<Double>,
                              toViewer: SIMD3<Double>, look: ArchipelagoLook, uvx: Double = 0, uvy: Double = 0,
                              beat: Int = 0, held: Bool = true, select: Double = 0) -> SIMD3<Double> {
        let gain: Double = select.isFinite ? min(max(select, 0), 1) : 0
        guard gain > 0 else {
            return unselected(partClass, role: role, normal: normal, toViewer: toViewer, look: look, uvx: uvx,
                              uvy: uvy, beat: beat, held: held)
        }
        let lift: SIMD3<Double> = role * gain
        let lit: SIMD3<Double> = LitShading.base(normal: normal, toViewer: toViewer, light: look.light)
        let spec: SIMD3<Double> = SIMD3<Double>(repeating: LitShading.specular(normal: normal, toViewer: toViewer,
                                                                               light: look.light))
        let flag: Double = uvx.isFinite ? min(max(uvx, 0), 1) : 0.5
        switch partClass {
        case .island:
            let crown: SIMD3<Double> = LitShading.capLuminance(role * lit + spec + lift, cap: selectionCap)
            return crown * (rockShade + (1 - rockShade) * flag)
        case .membrane:
            guard held else {
                let c: SIMD3<Double> = ghost * lit * (ghostFloor + (1 - ghostFloor) * flag) + spec + lift
                return LitShading.capLuminance(c, cap: selectionCap)
            }
            return unselected(.membrane, role: role, normal: normal, toViewer: toViewer, look: look, uvx: uvx,
                              uvy: uvy, beat: beat, held: true) + lift
        case .stone:
            return LitShading.capLuminance(role * stoneAlbedo * lit + spec + lift, cap: selectionCap)
        case .storm:
            return unselected(.storm, role: role, normal: normal, toViewer: toViewer, look: look)
        }
    }

    // MARK: Bridge clue (R03-G04-07)

    /// The darkening of a full clue coverage (R03-G04-07 FR-R03G0407-008): the colour is multiplied by 1 − 0.45 ·
    /// coverage, so a clue cell is at least 55 % of the plain colour.
    public static let clueDarkening: Double = 0.45
    /// The clue antialias width in cell units (R03-G04-07 clarification 1): 0.08, as in Ripple Clockwork and Prism.
    public static let clueAntialias: Double = 0.08

    /// The clue overload of ``color(_:role:normal:toViewer:look:uvx:uvy:beat:held:select:)``: the linear colour times
    /// 1 − ``clueDarkening`` · `clueCoverage` (clamped to 0 … 1; non-finite counts as 0), then fitted and encoded.
    /// Coverage 0 gives output bit-equal to the plain overload.
    ///
    /// Range: as the plain overload. Cost: O(1) plus the plain shading. Deterministic.
    public static func color(_ partClass: ArchipelagoPartClass, role: SIMD3<Double>, normal: SIMD3<Double>,
                             toViewer: SIMD3<Double>, look: ArchipelagoLook, uvx: Double = 0, uvy: Double = 0,
                             beat: Int = 0, held: Bool = true, select: Double = 0,
                             clueCoverage: Double) -> SIMD3<Double> {
        let c: SIMD3<Double> = linear(partClass, role: role, normal: normal, toViewer: toViewer, look: look,
                                      uvx: uvx, uvy: uvy, beat: beat, held: held, select: select)
        let coverage: Double = clueCoverage.isFinite ? min(max(clueCoverage, 0), 1) : 0
        let factor: Double = 1 - clueDarkening * coverage
        return LitShading.encode(LitShading.fitted(c * factor))
    }

    /// The clue coverage 0 … 1 of a part at world point `position` with normal `normal`: the shared
    /// `SurfaceClue.coverage` of `shape` and `pattern` with cell `cell` and antialias ``clueAntialias``; 0 for an
    /// island, a nil shape, or a cell that is not finite and positive (the GPU writes `u_clueOn` 0 there too).
    ///
    /// Range: 0 … 1; non-finite input gives 0. Cost: O(1), one shared clue evaluation. Deterministic.
    public static func clueCoverage(_ partClass: ArchipelagoPartClass, position: SIMD3<Double>,
                                    normal: SIMD3<Double>, shape: ClueShape?, pattern: CluePattern,
                                    cell: Double) -> Double {
        guard partClass != .island, let shape, cell.isFinite, cell > 0 else { return 0 }
        let value: Double = SurfaceClue.coverage(position: position, normal: normal, cell: cell, shape: shape,
                                                 pattern: pattern, antialias: clueAntialias)
        return value.isFinite ? min(max(value, 0), 1) : 0
    }

    /// The unselected linear colour (R03-G04-05; the file header's formulas without the selection). Cost: O(1).
    static func unselected(_ partClass: ArchipelagoPartClass, role: SIMD3<Double>, normal: SIMD3<Double>,
                           toViewer: SIMD3<Double>, look: ArchipelagoLook, uvx: Double = 0, uvy: Double = 0,
                           beat: Int = 0, held: Bool = true) -> SIMD3<Double> {
        let lit: SIMD3<Double> = LitShading.base(normal: normal, toViewer: toViewer, light: look.light)
        let highlight: SIMD3<Double> = SIMD3<Double>(repeating: LitShading.specular(normal: normal,
                                                                                    toViewer: toViewer,
                                                                                    light: look.light))
        let flag: Double = uvx.isFinite ? min(max(uvx, 0), 1) : 0.5
        switch partClass {
        case .island:
            let crown: SIMD3<Double> = LitShading.capLuminance(role * lit + highlight, cap: islandCap)
            return crown * (rockShade + (1 - rockShade) * flag)
        case .membrane:
            guard held else {
                let c: SIMD3<Double> = ghost * lit * (ghostFloor + (1 - ghostFloor) * flag) + highlight
                return LitShading.capLuminance(c, cap: ghostCap)
            }
            let gain: Double = membraneGain(look: look, uvy: uvy, beat: beat)
            let share: Double = 1 - look.interference + look.interference * flag
            let rim: Double = rimTerm(normal: normal, toViewer: toViewer, power: look.rimPower,
                                      intensity: look.rimIntensity)
            return role * membraneAlbedo * lit + role * (gain * share + rim)
        case .stone:
            return LitShading.capLuminance(role * stoneAlbedo * lit + highlight, cap: ghostCap)
        case .storm:
            let rim: Double = rimTerm(normal: normal, toViewer: toViewer, power: look.rimPower,
                                      intensity: look.stormRim)
            return LitShading.capLuminance(role * stormAlbedo * lit + stormRimColor * rim, cap: stormCap)
        }
    }

    /// The held membrane's core gain at arc fraction `uvy` and `beat`: the shared `TravellingWave.gain(core:
    /// membraneCore, wave: shimmerAmplitude, length: shimmerLength, rhythm: rhythmAmplitude, position: uvy, beat:,
    /// period: beatPeriod)`.
    ///
    /// Range: membraneCore · (1 ± (shimmerAmplitude + rhythmAmplitude)), so 0.2 … 1.8 times the core at most; a
    /// non-finite `uvy` counts as 0. Per beat it changes by at most `TravellingWave.maxStep` of the same values.
    /// Cost: O(1): two sines. Deterministic.
    public static func membraneGain(look: ArchipelagoLook, uvy: Double, beat: Int) -> Double {
        TravellingWave.gain(core: look.membraneCore, wave: look.shimmerAmplitude, length: look.shimmerLength,
                            rhythm: look.rhythmAmplitude, position: uvy, beat: beat, period: look.beatPeriod)
    }


    /// The shared rim emission, or 0 if the shared term refuses (never for a checked look: rimPower 0.5 … 16 and
    /// intensities 0 … 4 lie within its ranges) or for a zero vector.
    ///
    /// Cost: O(1): two square roots and one `pow`. Deterministic.
    static func rimTerm(normal: SIMD3<Double>, toViewer: SIMD3<Double>, power: Double, intensity: Double) -> Double {
        do throws(SurfaceShadingError) {
            return try SurfaceShading.rimEmission(normal: normal, toViewer: toViewer, power: power,
                                                  intensity: intensity)
        } catch {
            return 0
        }
    }
}
