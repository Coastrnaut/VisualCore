// ColorVaultsLookTests — feature R03-G16-05 T-R03G1605-018, 022, 024, 026 and 029 (agent C) (FR-R03G1605-001 …
// 008, 010, 011, 013; SC-R03G1605-003, 004, 006, 007; spec US1 … US5, §Impossible states, §Counterexamples 1 … 3,
// §Lessons; research D1 … D5, D7, D9, D14; data-model.md; contracts/look.md). Checked:
// - T-018, the CPU twin `VaultShading`: zero normals and views give finite colours in 0 … 1; a part facing away from
//   the key light keeps its ambient term (> 0) in every class; over a 64 × 64 grid of normals and views in the key
//   light's plane, with hues 0 … 11, pool distances, arc fractions, beats and varieties varying per cell, the linear
//   luminance of floorLit unsolved stays ≤ 0.25, floorDark, tileFilter and pointerClosed ≤ 0.07, tileOpen ≤ 0.20,
//   pointerPass, beaconDim and warn ≤ 0.25 (all below the glow's soft start 0.275); the pool weight is 1, 0.548844
//   and 0 at q = 0, 0.5 and 0.85 and never rises with q, the pool is the hue-normalised colour of research D5 and the
//   film thickness filmMin + (filmMax − filmMin) · clamp(q, 0, 1); the solved pool centre of every hue reaches 0.55
//   and stays below linear luminance 1, and the shared fit keeps its luminance and hue angle (checklist F9); at
//   filmShare 0 (tier 3) the floor is the shared glass formula without the film; the backdrop of every palette is the
//   shared gradient, brightest at the centre and below 0.05 (`PROBE pool-centre <hue> <luminance>`).
// - T-022, codes and gate states over the 200 curriculum scenes (`sweep`, detail row 0): per part the runs of research
//   D1 rebuilt here from `VaultSceneDetail.table` (vault 36 per chamber; gate 6 (2a + 2) per tile, then the pointer
//   4s² + 1 or 6 (2b + 2)² − 4; lights (Q + 3)(sides + 1) per lit inner chamber; targets 6 · outline points + marks ·
//   (4s² + 1)) add up to the vertex count; every coded vertex decodes (scale 16) to its chamber, tile, pointer 12,
//   tube or target; geometry is kept and each tube's cap fans read uv.y 0 and 1 (`cappedTube`); a vault vertex lies
//   inside its room; largest codes vault 11, gate 12, lights 10, targets 5; 1,275,278 coded vertices, at most 15,647
//   in one scene (`PROBE codes 200 <vertices> <mismatches>`); a part with one vertex removed is refused with
//   `.codes(part:)` and `codedParts` names it, leaves it uncoded (code 0) and codes the others; the filter tiles are
//   `HueStep.isOnArc` of the record's arc and the pointer passes exactly when the parent is lit and the gate is not
//   blocked; along every witness turn of the five still levels the cached meshes equal fresh compiles and only the
//   uniforms change (US2 AC3).
// - T-024, tubes, targets and the solved flag over the sweep: each tube's colour at s is `HueWheel.z12.linear(step:
//   hue_parent + δ · s)` and at s = 1 the child's record hue (`PROBE tubes 722 0`); δ = 0 gives a constant colour;
//   the target states are the records'; the solved flag is the judgement; every stored target holds; the class
//   counts are the model's (`PROBE classes <setting> <class> <count>`); the lamp classes are the shared
//   `LitShading.lamp`; held targets, the tube at gain 1 and the warning colour as research D3; held targets and the
//   tube at gain 1 reach 0.55 face-on while the dim target, the warning, the pointers and the unsolved floors stay
//   ≤ 0.25; a code at or past its count takes the part's non-emitting case (checklist F11) and no gate or hue target
//   ever takes the warning class.
// - T-026, glow and pulse: every glowing tier's graph validates at 1,290 × 2,796 and 2,048 × 2,732 within the default
//   quota with its unscaled intensity; Reduce Flashing halves it (0.50, 0.45, 0.40) and appends the shared flash
//   limit; tier 3 has no graph; the tube gain is `tubeCore · TravellingWave.gain` and changes per frame by at most
//   `TravellingWave.maxStep`; its trough lies below and its crest above 0.55 at the model's normals; the pulse runs
//   from s = 0 towards s = 1 as the beat grows; Reduce Motion's beat 0 holds the colour.
// - T-029, the table: 4 looks, tiers 0 … 3 in order (the later `qualityTiers` declaration, research D14); the values
//   shared by every tier; the tier table; 6 encoding lines with 2, 21, 79, 79, 79 and 75 fields, each rebuilt here
//   field by field; the digest is the SHA-256 of `encoded()` (`PROBE cv-look-digest <hex>`); `look(tier: 4)` throws
//   `.tier(4)`; at least 13 invalid looks are refused with "r3-g16.look", each naming its field (research D9); the
//   standard light, glow and backdrops pass the shared checks again (reasons that cannot fire); every stored variety
//   is accepted and `VaultVariety(entry:)` falls back to `.neutral`; palettes; the governor's levels.
//
// Pinning (tasks.md §RECORD rule): `pinnedLookDigest` holds the value printed by two agreeing host runs. It is read
// only by `ColorVaultsLookPinTests.lookDigestIsPinned` through the non-failing placeholder check (as Moire
// Observatory's and Aurora Geode's `replayDigestIsPinned`): it prints `PROBE cv-look-digest <hex>`, asserts 64
// lowercase hex characters, and compares with the pin whenever the pin holds a digest; a pin that holds no digest
// must be the placeholder word (capital letters only).
//
// Expected values are the g1605 model's (spec §Model predictions, research D1 … D9); values the probe may tune
// (cores, albedos, pool level, solved gain, dim level, film range) are read from the table and only bounded. The 200
// scenes are compiled once per process (`sweep`). Explicit types, plain loops, no closure literals in arrays, no
// random source, no clock, no time assertion, no rendering.
import ColorVaultsCore
import Foundation
import Testing
import VisualCoreDiagnostics
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreParameters
import VisualCoreScenes
import VisualCoreShaderSource
import VisualCoreTestSupport
@testable import ColorVaultsScene

/// The look tests of Color Vaults (R03-G16-05): CPU twin, part codes, states, tubes, glow and pulse, look table,
/// refusals, variety, palettes and governor. Every member is deterministic.
@Suite("ColorVaultsLook") struct ColorVaultsLookTests {
    typealias Entry = VaultCurriculumEntry
    typealias Level = ColorVaultsLevel
    typealias Snapshot = VaultSceneSnapshot
    typealias Part = VaultScenePart
    typealias PartClass = VaultPartClass
    typealias LookError = VaultLookError
    typealias States = VaultStateUniforms
    typealias Variety = VaultVariety
    typealias Palette = VaultPalette

    /// The pinned digest of `VaultLookTable.standard`: the value printed by two agreeing host runs (tasks.md §RECORD
    /// rule), equal on iOS 27.2 and 26.5. Read by `ColorVaultsLookPinTests` only.
    static let pinnedLookDigest: String = "5c9ae0cc9571f070fdfa753cf85f9e42a574f9b7dbb1b718246a6af0bd3d0b30"

    /// The 200 curriculum scenes at detail row 0, compiled once per process: catalog order, start then target (row
    /// index 2 · entry + 0 or 1). Empty when the catalog does not load; a refused scene leaves its row out (the sweep
    /// tests require 200 rows).
    static let sweep: [(entry: VaultCurriculumEntry, snapshot: VaultSceneSnapshot)] = buildSweep()

    // MARK: Constants (model values; spec §Model predictions, research D1 … D9)

    /// The look reason code of every refusal.
    static let reasonCode: String = "r3-g16.look"
    /// The class caps of research D3 (requirement values, never tuned): lamps and floors 0.25, metal 0.07, tiles
    /// 0.20, solved glass 0.12.
    static let cap: Double = 0.25
    static let metalCap: Double = 0.07
    static let floorCap: Double = 0.25
    static let tileCap: Double = 0.20
    static let glassCap: Double = 0.12
    /// The glow threshold and the soft start 0.55 · (1 − 0.5).
    static let glowThreshold: Double = 0.55
    static let glowSoftStart: Double = 0.275
    /// Grid cells per axis of the twin sweep.
    static let gridSize: Int = 64
    /// The comparison tolerance of the twin against its formulas.
    static let twinTolerance: Double = 1e-12
    /// The tolerance of the tube's end colour (US3 AC1).
    static let endTolerance: Double = 1e-9
    /// The catalog indices of the still levels cv-001, cv-021, cv-041, cv-061 and cv-081.
    static let stillIndices: [Int] = [0, 20, 40, 60, 80]
    /// The pool weight at q = 0, 0.5 and 0.85 (research D5; model `pool weight q 0 0.5 0.85`).
    static let poolQs: [Double] = [0, 0.5, 0.85]
    static let poolWeights: [Double] = [1, 0.548844, 0]
    /// The code sweep (model): scenes, coded vertices at row 0, the most in one scene, largest codes.
    static let modelScenes: Int = 200
    static let modelCodedVertices: Int = 1_275_278
    static let modelMostInScene: Int = 15_647
    static let modelLargestVault: Int = 11
    static let modelLargestGate: Int = 12
    static let modelLargestLights: Int = 10
    static let modelLargestTargets: Int = 5
    /// The tubes of the 200 scenes (336 at the starts, 386 at the targets).
    static let modelTubes: Int = 722
    /// The class names of the count probe (model `classes`) and the counts at the starts and the targets.
    static let classNames: [String] = ["floorLit", "floorDark", "pointerPass", "pointerClosed", "tube", "beaconHeld",
                                       "beaconDim", "starHeld", "starLit", "clash"]
    static let startCounts: [Int] = [436, 117, 336, 117, 336, 70, 194, 19, 5, 20]
    static let targetCounts: [Int] = [486, 67, 386, 67, 386, 264, 0, 24, 0, 0]
    /// The glyph outline points by shape (circle, triangle, square, diamond) and the dark star's (research D1).
    static let glyphPoints: [Int] = [12, 3, 4, 4]
    static let darkStarPoints: Int = 8
    /// The shared light of the earlier looks (spec §Input schema).
    static let keyRaw: SIMD3<Double> = SIMD3<Double>(0.35, -0.45, 0.82)
    static let keyIntensity: Double = 0.9
    static let ambientSky: SIMD3<Double> = SIMD3<Double>(0.10, 0.11, 0.14)
    static let ambientGround: SIMD3<Double> = SIMD3<Double>(0.03, 0.03, 0.04)
    static let specularPower: Double = 48
    static let specularIntensity: Double = 0.35
    /// The backdrop inner colours in `VaultPalette` order, the shared outer colour, radius and falloff.
    static let paletteNames: [String] = ["prism", "amber", "glacier", "orchid", "ember"]
    static let backdropInners: [SIMD3<Double>] = [
        SIMD3<Double>(0.020, 0.016, 0.036), SIMD3<Double>(0.034, 0.022, 0.008), SIMD3<Double>(0.008, 0.022, 0.034),
        SIMD3<Double>(0.030, 0.012, 0.030), SIMD3<Double>(0.034, 0.014, 0.008),
    ]
    static let backdropOuter: SIMD3<Double> = SIMD3<Double>(0.002, 0.002, 0.006)
    static let backdropRadius: Double = 1
    static let backdropFalloff: Double = 1.5
    /// The twin's colour constants and glass constants (research D3).
    static let steel: SIMD3<Double> = SIMD3<Double>(0.78, 0.80, 0.85)
    static let frosted: SIMD3<Double> = SIMD3<Double>(0.90, 0.92, 0.95)
    static let red: SIMD3<Double> = SIMD3<Double>(1.0, 0.20, 0.15)
    static let rimPower: Double = 2.5
    static let rimIntensity: Double = 0.35
    static let filmEdgePower: Double = 0
    /// The warning colour tint(steel, red, 0.8) (model `warn colour`).
    static let warnColour: SIMD3<Double> = SIMD3<Double>(0.956, 0.320, 0.290)
    /// The tier table (spec §Input schema; research D7).
    static let filmShares: [Double] = [0.50, 0.50, 0.35, 0]
    static let pulseAmplitudes: [Double] = [0.25, 0.25, 0.15, 0]
    static let rhythmAmplitudes: [Double] = [0.10, 0.10, 0.08, 0.08]
    static let glowIntensities: [Double] = [1.0, 0.9, 0.8]
    static let reducedIntensities: [Double] = [0.50, 0.45, 0.40]
    static let glowRadii: [Int] = [8, 6, 4]
    static let glowQualities: [Int] = [0, 0, 1]
    static let glowKnee: Double = 0.5
    static let beatPeriod: Int = 240
    /// The fields per encoding line (model `look line … fields`).
    static let lineFields: [Int] = [2, 21, 79, 79, 79, 75]
    /// The model's digest of the proposed table, printed beside the computed one, never asserted (tuning changes it).
    static let modelLookDigest: String = "5c9ae0cc9571f070fdfa753cf85f9e42a574f9b7dbb1b718246a6af0bd3d0b30"
    /// The variety ranges of the curriculum (ColorVaultsCompiler.swift:1089 … :1091).
    static let glassSheenRange: ClosedRange<Double> = 0.85...1.15
    static let poolGlowRange: ClosedRange<Double> = 0.8...1.2
    static let tubePulseRange: ClosedRange<Double> = 0.9...1.1
    /// The film share and pulse length ranges after the variety at tier 0 (model).
    static let filmShareRange: ClosedRange<Double> = 0.425...0.575
    static let pulseLengthRange: ClosedRange<Double> = 0.45...0.55
    /// The phone and tablet sizes of the glow check.
    static let viewWidths: [Int] = [1_290, 2_048]
    static let viewHeights: [Int] = [2_796, 2_732]

    // MARK: Helpers — vectors and colour

    /// Rec. 709 luminance of a linear colour.
    static func luminance(_ c: SIMD3<Double>) -> Double {
        LitShading.luminance(c)
    }

    /// The largest channel difference of two colours.
    static func difference(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> Double {
        max(abs(a.x - b.x), abs(a.y - b.y), abs(a.z - b.z))
    }

    /// The unit vector of `v`, or the zero vector below `LitShading.zeroLengthSquared`.
    static func normalized(_ v: SIMD3<Double>) -> SIMD3<Double> {
        LightPlane.normalized(v, zeroBelow: LitShading.zeroLengthSquared)
    }

    /// A unit vector perpendicular to `l`.
    static func perpendicular(to l: SIMD3<Double>) -> SIMD3<Double> {
        LightPlane.perpendicular(to: l, zeroBelow: LitShading.zeroLengthSquared)
    }

    /// The angle of grid index `i`: π · i / (n − 1).
    static func gridAngle(_ i: Int, count: Int = gridSize) -> Double {
        LightPlane.gridAngle(i, span: Double.pi, count: count)
    }

    /// The normalised key light direction.
    static var key: SIMD3<Double> {
        normalized(keyRaw)
    }

    /// The face-on directions of the glow checks (normal = view): the darkest normal −z, the axes, the key and the
    /// probe's view from above and in front.
    static func faceOnDirections() -> [SIMD3<Double>] {
        var result: [SIMD3<Double>] = []
        result.append(SIMD3<Double>(0, 0, -1))
        result.append(SIMD3<Double>(0, 0, 1))
        result.append(SIMD3<Double>(0, 1, 0))
        result.append(SIMD3<Double>(1, 0, 0))
        result.append(SIMD3<Double>(-1, 0, 0))
        result.append(key)
        result.append(normalized(SIMD3<Double>(0, 0.6, 0.8)))
        return result
    }

    /// The hue angle atan2(√3 (g − b), 2r − g − b) of a colour, nil for a grey (chroma ≤ 1e-9).
    static func hueAngle(_ c: SIMD3<Double>) -> Double? {
        let chroma: Double = max(c.x, c.y, c.z) - min(c.x, c.y, c.z)
        guard chroma > 1e-9 else { return nil }
        let y: Double = 3.0.squareRoot() * (c.y - c.z)
        let x: Double = 2 * c.x - c.y - c.z
        return atan2(y, x)
    }

    /// The shortest difference of two angles.
    static func angleDifference(_ a: Double, _ b: Double) -> Double {
        var d: Double = (a - b).truncatingRemainder(dividingBy: 2 * Double.pi)
        if d > Double.pi { d -= 2 * Double.pi }
        if d < -Double.pi { d += 2 * Double.pi }
        return abs(d)
    }

    /// Whether every channel lies in 0 … 1.
    static func inUnitRange(_ c: SIMD3<Double>) -> Bool {
        LightPlane.inUnitRange(c)
    }

    /// Whether every channel is finite.
    static func isFinite(_ c: SIMD3<Double>) -> Bool {
        LightPlane.isFinite(c)
    }

    // MARK: Helpers — twin calls

    /// The twin's linear colour (the only call of `VaultShading.linear`).
    static func linear(_ partClass: PartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>, look: VaultLook,
                       hue: Double = 0, q: Double = 0, solved: Bool = false, s: Double = 0,
                       variety: Variety = .neutral, beat: Int = 0) -> SIMD3<Double> {
        VaultShading.linear(class: partClass, normal: normal, toViewer: toViewer, look: look, hue: hue, q: q,
                            solved: solved, s: s, variety: variety, beat: beat)
    }

    /// The twin's sRGB colour (the only call of `VaultShading.color`).
    static func color(_ partClass: PartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>, look: VaultLook,
                      hue: Double = 0, q: Double = 0, solved: Bool = false, s: Double = 0,
                      variety: Variety = .neutral, beat: Int = 0) -> SIMD3<Double> {
        VaultShading.color(class: partClass, normal: normal, toViewer: toViewer, look: look, hue: hue, q: q,
                           solved: solved, s: s, variety: variety, beat: beat)
    }

    /// The linear luminance of a twin class.
    static func classLuminance(_ partClass: PartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                               look: VaultLook, hue: Double = 0, q: Double = 0, solved: Bool = false, s: Double = 0,
                               variety: Variety = .neutral, beat: Int = 0) -> Double {
        luminance(linear(partClass, normal: normal, toViewer: toViewer, look: look, hue: hue, q: q, solved: solved,
                         s: s, variety: variety, beat: beat))
    }

    /// The surface classes of the twin (every class but the backdrop).
    static var surfaceClasses: [PartClass] {
        var result: [PartClass] = []
        for partClass in PartClass.allCases where partClass != .backdrop { result.append(partClass) }
        return result
    }

    /// The shared lit base and grey specular of a normal and view under `look`'s light.
    static func lighting(_ normal: SIMD3<Double>, _ toViewer: SIMD3<Double>,
                         _ look: VaultLook) -> (base: SIMD3<Double>, specular: SIMD3<Double>) {
        let base: SIMD3<Double> = LitShading.base(normal: normal, toViewer: toViewer, light: look.light)
        let spec: Double = LitShading.specular(normal: normal, toViewer: toViewer, light: look.light)
        return (base, SIMD3<Double>(repeating: spec))
    }

    /// The shared tube gain of research D4: tubeCore · TravellingWave.gain(core 1, …) at the variety's pulse length.
    static func sharedTubeGain(s: Double, look: VaultLook, variety: Variety, beat: Int) -> Double {
        let wave: Double = TravellingWave.gain(core: 1, wave: look.pulseAmplitude,
                                               length: look.pulseLength(variety: variety),
                                               rhythm: look.rhythmAmplitude, position: s, beat: beat,
                                               period: look.beatPeriod)
        return look.tubeCore * wave
    }

    // MARK: Helpers — looks and refusals

    /// The look of `tier` from the standard table.
    static func look(_ tier: Int) throws(LookError) -> VaultLook {
        try VaultLookTable.standard.look(tier: tier)
    }

    /// The variety with the given values (the only call of the throwing variety initialiser).
    static func makeVariety(glassSheen: Double, poolGlow: Double, tubePulse: Double) throws(LookError) -> Variety {
        try Variety(glassSheen: glassSheen, poolGlow: poolGlow, tubePulse: tubePulse)
    }

    /// The refusal of `makeVariety`, or nil when it succeeds.
    static func varietyRefusal(glassSheen: Double, poolGlow: Double, tubePulse: Double) -> LookError? {
        do throws(LookError) {
            _ = try makeVariety(glassSheen: glassSheen, poolGlow: poolGlow, tubePulse: tubePulse)
            return nil
        } catch {
            return error
        }
    }

    /// The neutral variety and the corners of the curriculum ranges.
    static func cornerVarieties() throws(LookError) -> [Variety] {
        var result: [Variety] = [Variety.neutral]
        result.append(try makeVariety(glassSheen: 0.85, poolGlow: 0.8, tubePulse: 0.9))
        result.append(try makeVariety(glassSheen: 1.15, poolGlow: 1.2, tubePulse: 1.1))
        result.append(try makeVariety(glassSheen: 0.85, poolGlow: 1.2, tubePulse: 1.1))
        result.append(try makeVariety(glassSheen: 1.15, poolGlow: 0.8, tubePulse: 0.9))
        return result
    }

    /// Every field of a look, to change one before building it.
    struct LookFields: Sendable {
        var tier: Int
        var light: LitLight
        var floorTint: Double
        var tileTint: Double
        var filterAlbedo: Double
        var warnTint: Double
        var poolLevel: Double
        var poolRadius: Double
        var poolFalloff: Double
        var solvedGain: Double
        var tubeCore: Double
        var beaconCore: Double
        var starCore: Double
        var pointerCore: Double
        var dimLevel: Double
        var filmMin: Double
        var filmMax: Double
        var filmIndex: Double
        var filmShare: Double
        var pulseLength: Double
        var pulseAmplitude: Double
        var rhythmAmplitude: Double
        var beatPeriod: Int
        var backdrops: [RadialGradient]
        var glow: GlowSetting?
    }

    /// The fields of `look`.
    static func fields(of look: VaultLook) -> LookFields {
        LookFields(tier: look.tier, light: look.light, floorTint: look.floorTint, tileTint: look.tileTint,
                   filterAlbedo: look.filterAlbedo, warnTint: look.warnTint, poolLevel: look.poolLevel,
                   poolRadius: look.poolRadius, poolFalloff: look.poolFalloff, solvedGain: look.solvedGain,
                   tubeCore: look.tubeCore, beaconCore: look.beaconCore, starCore: look.starCore,
                   pointerCore: look.pointerCore, dimLevel: look.dimLevel, filmMin: look.filmMin,
                   filmMax: look.filmMax, filmIndex: look.filmIndex, filmShare: look.filmShare,
                   pulseLength: look.pulseLength, pulseAmplitude: look.pulseAmplitude,
                   rhythmAmplitude: look.rhythmAmplitude, beatPeriod: look.beatPeriod, backdrops: look.backdrops,
                   glow: look.glow)
    }

    /// The look of `fields` (the only call of the look initialiser).
    static func makeLook(_ f: LookFields) throws(LookError) -> VaultLook {
        try VaultLook(tier: f.tier, light: f.light, floorTint: f.floorTint, tileTint: f.tileTint,
                      filterAlbedo: f.filterAlbedo, warnTint: f.warnTint, poolLevel: f.poolLevel,
                      poolRadius: f.poolRadius, poolFalloff: f.poolFalloff, solvedGain: f.solvedGain,
                      tubeCore: f.tubeCore, beaconCore: f.beaconCore, starCore: f.starCore,
                      pointerCore: f.pointerCore, dimLevel: f.dimLevel, filmMin: f.filmMin, filmMax: f.filmMax,
                      filmIndex: f.filmIndex, filmShare: f.filmShare, pulseLength: f.pulseLength,
                      pulseAmplitude: f.pulseAmplitude, rhythmAmplitude: f.rhythmAmplitude,
                      beatPeriod: f.beatPeriod, backdrops: f.backdrops, glow: f.glow)
    }

    /// The refusal of `makeLook(fields)`, or nil when it succeeds.
    static func lookRefusal(_ fields: LookFields) -> LookError? {
        do throws(LookError) {
            _ = try makeLook(fields)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of `VaultLookTable.standard.look(tier:)`, or nil when it succeeds.
    static func tierRefusal(_ tier: Int) -> LookError? {
        do throws(LookError) {
            _ = try VaultLookTable.standard.look(tier: tier)
            return nil
        } catch {
            return error
        }
    }

    /// The shared light with `keyIntensity`, built directly with the shared type.
    static func light(keyIntensity: Double) throws(LitShadingError) -> LitLight {
        try LitLight(keyLight: keyRaw, keyIntensity: keyIntensity, ambientSky: ambientSky,
                     ambientGround: ambientGround, specularPower: specularPower,
                     specularIntensity: specularIntensity)
    }

    /// The look refusal of a light with `keyIntensity`: the shared refusal mapped through `LitLight.refusal`
    /// (research D9's "light." prefix); nil when the shared light accepts it.
    static func lightRefusal(keyIntensity: Double) -> LookError? {
        do throws(LitShadingError) {
            _ = try light(keyIntensity: keyIntensity)
            return nil
        } catch {
            let found: (field: String, value: Double) = LitLight.refusal(error, keyLight: keyRaw,
                                                                         ambientSky: ambientSky,
                                                                         ambientGround: ambientGround)
            return LookError.range(field: found.field, value: found.value)
        }
    }

    /// The look refusal of a glow with `intensity`: the shared refusal mapped through `GlowSettingError.prefixed`
    /// (research D9); nil when the shared glow accepts it.
    static func glowRefusal(intensity: Double) -> LookError? {
        do throws(GlowSettingError) {
            _ = try GlowSetting(threshold: glowThreshold, knee: glowKnee, intensity: intensity, radius: 8, quality: 0,
                                softStartAbove: cap)
            return nil
        } catch {
            let found: (field: String, value: Double) = error.prefixed()
            return LookError.range(field: found.field, value: found.value)
        }
    }

    /// Whether `error` is `.range` naming `field` with `value` (NaN matches NaN).
    static func isRange(_ error: LookError?, field: String, value: Double) -> Bool {
        guard case .range(let found, let got)? = error, found == field else { return false }
        if value.isNaN { return got.isNaN }
        return got == value
    }

    /// Whether `error` is `.range` naming `field`, whatever its value.
    static func isRange(_ error: LookError?, field: String) -> Bool {
        guard case .range(let found, _)? = error else { return false }
        return found == field
    }

    /// Whether `text` holds a digest: 64 lowercase hex characters.
    static func holdsDigest(_ text: String) -> Bool {
        guard text.count == 64 else { return false }
        for character in text where !"0123456789abcdef".contains(character) { return false }
        return true
    }

    /// Whether `text` is the placeholder word: capital letters only, at least one.
    static func isPlaceholderWord(_ text: String) -> Bool {
        guard !text.isEmpty else { return false }
        for character in text where !"ABCDEFGHIJKLMNOPQRSTUVWXYZ".contains(character) { return false }
        return true
    }

    // MARK: Helpers — catalog and sweep

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<ColorVaultsCurriculum, VaultCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
    static func loadCatalog() -> Result<ColorVaultsCurriculum, VaultCurriculumError> {
        do throws(VaultCurriculumError) {
            return .success(try ColorVaultsCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The 100 catalog entries, or the load error.
    static func entries() throws -> [Entry] {
        try loaded.get().entries
    }

    /// The sweep's rows, written by index from the worker threads under a lock.
    final class SweepBox: @unchecked Sendable {
        private let lock: NSLock = NSLock()
        private var entries: [Entry?]
        private var snapshots: [Snapshot?]

        init(count: Int) {
            entries = [Entry?](repeating: nil, count: count)
            snapshots = [Snapshot?](repeating: nil, count: count)
        }

        func set(_ index: Int, entry: Entry, snapshot: Snapshot) {
            lock.lock()
            entries[index] = entry
            snapshots[index] = snapshot
            lock.unlock()
        }

        func all() -> [(entry: VaultCurriculumEntry, snapshot: VaultSceneSnapshot)] {
            lock.lock()
            defer { lock.unlock() }
            var result: [(entry: VaultCurriculumEntry, snapshot: VaultSceneSnapshot)] = []
            for index in 0..<entries.count {
                if let entry = entries[index], let snapshot = snapshots[index] {
                    result.append((entry: entry, snapshot: snapshot))
                }
            }
            return result
        }
    }

    /// Compiles the 200 scenes (start and target of every entry, detail row 0), one cache and job per level.
    static func buildSweep() -> [(entry: VaultCurriculumEntry, snapshot: VaultSceneSnapshot)] {
        guard let curriculum = try? loaded.get() else { return [] }
        let all: [Entry] = curriculum.entries
        let box: SweepBox = SweepBox(count: all.count * 2)
        DispatchQueue.concurrentPerform(iterations: all.count) { (index: Int) in
            let entry: Entry = all[index]
            var cache: VaultSceneCache = VaultSceneCache(level: entry.level)
            let settings: [VaultSetting] = [entry.level.startSetting, entry.target]
            for which in 0..<settings.count {
                do throws(ColorVaultsSceneError) {
                    let snapshot: Snapshot = try cache.snapshot(setting: settings[which], tier: 0)
                    box.set(index * 2 + which, entry: entry, snapshot: snapshot)
                } catch {
                    continue
                }
            }
        }
        return box.all()
    }

    /// Whether a sweep row shows the entry's stored target.
    static func isTarget(_ entry: Entry, _ snapshot: Snapshot) -> Bool {
        snapshot.setting == entry.target
    }

    /// The states of a sweep row with the entry's palette and variety.
    static func states(_ entry: Entry, _ snapshot: Snapshot) -> States {
        States(snapshot: snapshot, level: entry.level, palette: Palette(name: entry.palette),
               variety: Variety(entry: entry))
    }

    /// The chamber record of `chamber`, or nil.
    static func chamber(_ snapshot: Snapshot, _ chamber: Int) -> VaultChamberRecord? {
        for record in snapshot.chambers where record.chamber == chamber { return record }
        return nil
    }

    /// The gate record of `gate`, or nil.
    static func gate(_ snapshot: Snapshot, _ gate: Int) -> VaultGateRecord? {
        for record in snapshot.gates where record.gate == gate { return record }
        return nil
    }

    /// The decoded code of every vertex of `mesh` at scale 16 (the only call of `VertexCode.code`).
    static func decoded(_ mesh: Mesh) -> [Int] {
        var codes: [Int] = []
        codes.reserveCapacity(mesh.uvs.count)
        for uv in mesh.uvs {
            codes.append(VertexCode.code(uvx: uv.x, scale: VaultPartCodes.scale))
        }
        return codes
    }

    /// The runs a part's codes must follow (research D1), rebuilt from the level, the records and the detail row's
    /// shape counts; nil for the clashes part.
    static func expectedRuns(_ part: Part, snapshot: Snapshot, level: Level) -> [VertexCodeRun]? {
        let row: Int = min(max(snapshot.detailTier, 0), VaultSceneDetail.table.count - 1)
        let detail: VaultSceneDetail = VaultSceneDetail.table[row]
        let s: Int = detail.sphereSegments
        let sphere: Int = 4 * s * s + 1
        var runs: [VertexCodeRun] = []
        switch part.kind {
        case .vault:
            for c in 0..<level.chamberCount {
                runs.append(VertexCodeRun(count: 36, code: c))
            }
        case .gate:
            let tile: Int = 6 * (2 * detail.arcSteps + 2)
            for i in 0..<12 {
                runs.append(VertexCodeRun(count: tile, code: i))
            }
            let b: Int = detail.bevelSegments
            let cube: Int = 6 * (2 * b + 2) * (2 * b + 2) - 4
            let pinned: Bool = gate(snapshot, part.index)?.pinned ?? false
            runs.append(VertexCodeRun(count: pinned ? cube : sphere, code: VaultPartCodes.pointerCode))
        case .lights:
            let each: Int = (detail.pathSamples + 3) * (detail.tubeSides + 1)
            for j in 0..<snapshot.lights.count {
                runs.append(VertexCodeRun(count: each, code: j))
            }
        case .targets:
            for t in 0..<snapshot.targets.count {
                let stored: Int = snapshot.targets[t].target
                var count: Int = 6 * darkStarPoints
                if stored != Level.darkTarget {
                    let glyph: HueGlyph = HueStep(wrapping: stored).glyph
                    let points: Int = glyphPoints[min(max(glyph.shape, 0), glyphPoints.count - 1)]
                    count = 6 * points + glyph.marks * sphere
                }
                runs.append(VertexCodeRun(count: count, code: t))
            }
        case .clashes:
            return nil
        }
        return runs
    }

    /// The vertex total of `runs`.
    static func total(_ runs: [VertexCodeRun]) -> Int {
        var sum: Int = 0
        for run in runs { sum += run.count }
        return sum
    }

    /// The first difference between `codes` and the expanded `runs`, or nil when they agree exactly.
    static func firstMismatch(_ codes: [Int], runs: [VertexCodeRun]) -> String? {
        var index: Int = 0
        for run in runs {
            for _ in 0..<max(run.count, 0) {
                guard index < codes.count else { return "\(codes.count) vertices, runs need more" }
                if codes[index] != run.code { return "vertex \(index): code \(codes[index]) ≠ \(run.code)" }
                index += 1
            }
        }
        if index != codes.count { return "\(codes.count) vertices, runs cover \(index)" }
        return nil
    }

    /// Whether `coded` keeps `original`'s positions, normals and indices and the vertex count.
    static func sameGeometry(_ original: Mesh, _ coded: Mesh) -> Bool {
        original.positions == coded.positions && original.normals == coded.normals
            && original.indices == coded.indices && original.uvs.count == coded.uvs.count
    }

    /// `mesh` with its last vertex removed (and every triangle that used it).
    static func droppingLastVertex(_ mesh: Mesh) -> Mesh {
        var result: Mesh = mesh
        guard !mesh.positions.isEmpty else { return result }
        let kept: UInt32 = UInt32(mesh.positions.count - 1)
        result.positions.removeLast()
        if !result.normals.isEmpty { result.normals.removeLast() }
        if !result.uvs.isEmpty { result.uvs.removeLast() }
        var indices: [UInt32] = []
        var t: Int = 0
        while t + 2 < mesh.indices.count {
            let a: UInt32 = mesh.indices[t]
            let b: UInt32 = mesh.indices[t + 1]
            let c: UInt32 = mesh.indices[t + 2]
            if a < kept, b < kept, c < kept { indices += [a, b, c] }
            t += 3
        }
        result.indices = indices
        return result
    }

    /// `snapshot` with part `index` replaced by `mesh` (records unchanged).
    static func replacing(_ snapshot: Snapshot, part index: Int, mesh: Mesh) -> Snapshot {
        var parts: [Part] = snapshot.parts
        let old: Part = parts[index]
        parts[index] = Part(kind: old.kind, index: old.index, role: old.role, mesh: mesh, records: old.records)
        return Snapshot(levelFingerprint: snapshot.levelFingerprint, setting: snapshot.setting, tier: snapshot.tier,
                        detailTier: snapshot.detailTier, parts: parts, chambers: snapshot.chambers,
                        gates: snapshot.gates, lights: snapshot.lights, targets: snapshot.targets,
                        clashes: snapshot.clashes, judgement: snapshot.judgement,
                        vertexCount: snapshot.vertexCount, drawCalls: snapshot.drawCalls,
                        boundsCentre: snapshot.boundsCentre, boundsRadius: snapshot.boundsRadius)
    }

    /// The part name `.codes(part:)` and `codedParts` use: "vault", "gate <k>", "lights", "targets".
    static func partName(_ part: Part) -> String {
        part.kind == .gate ? "gate \(part.index)" : part.kind.rawValue
    }

    /// The refusal of `VaultPartCodes.coded`, or nil when it succeeds.
    static func codedRefusal(_ part: Part, snapshot: Snapshot, level: Level) -> LookError? {
        do throws(LookError) {
            _ = try VaultPartCodes.coded(part, snapshot: snapshot, level: level)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of `VaultPartCodes.runs`, or nil when it succeeds.
    static func runsRefusal(_ part: Part, snapshot: Snapshot, level: Level) -> LookError? {
        do throws(LookError) {
            _ = try VaultPartCodes.runs(part, snapshot: snapshot, level: level)
            return nil
        } catch {
            return error
        }
    }

    /// Problems found by a sweep check: the count and the first 40.
    struct Problems: Sendable {
        var count: Int = 0
        var first: [String] = []

        mutating func add(_ text: String) {
            count += 1
            if first.count < 40 { first.append(text) }
        }
    }

    /// The class tally index of `name` in `classNames`.
    static func classIndex(_ name: String) -> Int {
        for index in 0..<classNames.count where classNames[index] == name { return index }
        return 0
    }

    // MARK: T-R03G1605-018 — the CPU twin

    @Test func zeroVectorsGiveFiniteColours() throws {
        let zero: SIMD3<Double> = SIMD3<Double>(0, 0, 0)
        let unit: SIMD3<Double> = SIMD3<Double>(0, 0, 1)
        let normals: [SIMD3<Double>] = [zero, unit, zero]
        let viewers: [SIMD3<Double>] = [unit, zero, zero]
        for tier in 0...3 {
            let look: VaultLook = try Self.look(tier)
            for partClass in Self.surfaceClasses {
                for k in 0..<normals.count {
                    for solved in [false, true] {
                        let c: SIMD3<Double> = Self.color(partClass, normal: normals[k], toViewer: viewers[k],
                                                          look: look, hue: 7, q: 0.3, solved: solved, s: 0.4,
                                                          beat: 77)
                        let l: SIMD3<Double> = Self.linear(partClass, normal: normals[k], toViewer: viewers[k],
                                                           look: look, hue: 7, q: 0.3, solved: solved, s: 0.4,
                                                           beat: 77)
                        #expect(Self.inUnitRange(c), "tier \(tier) \(partClass) case \(k): \(c)")
                        #expect(Self.isFinite(l), "tier \(tier) \(partClass) linear case \(k): \(l)")
                    }
                }
            }
        }
    }

    @Test func backFacingPartsKeepTheAmbientTerm() throws {
        let away: SIMD3<Double> = -Self.key
        let viewers: [SIMD3<Double>] = [away, SIMD3<Double>(0, 1, 0), Self.perpendicular(to: Self.key)]
        for tier in 0...3 {
            let look: VaultLook = try Self.look(tier)
            for partClass in Self.surfaceClasses {
                for viewer in viewers {
                    for hue in 0..<12 {
                        let y: Double = Self.classLuminance(partClass, normal: away, toViewer: viewer, look: look,
                                                            hue: Double(hue), q: 0.95, solved: false, s: 0.5,
                                                            beat: 0)
                        #expect(y > 0, "tier \(tier) \(partClass) hue \(hue): ambient \(y)")
                    }
                }
            }
        }
    }

    /// One capped sample of the grid sweep: a class, whether solved, and its cap.
    struct CappedSample: Sendable {
        let label: String
        let partClass: PartClass
        let cap: Double
    }

    /// The capped classes of research D3 with their caps (every cap below the glow's soft start).
    static let cappedSamples: [CappedSample] = [
        CappedSample(label: "floorLit unsolved", partClass: .floorLit, cap: floorCap),
        CappedSample(label: "floorDark", partClass: .floorDark, cap: metalCap),
        CappedSample(label: "tileFilter", partClass: .tileFilter, cap: metalCap),
        CappedSample(label: "pointerClosed", partClass: .pointerClosed, cap: metalCap),
        CappedSample(label: "tileOpen", partClass: .tileOpen, cap: tileCap),
        CappedSample(label: "pointerPass", partClass: .pointerPass, cap: cap),
        CappedSample(label: "beaconDim", partClass: .beaconDim, cap: cap),
        CappedSample(label: "warn", partClass: .warn, cap: cap),
    ]

    @Test func cappedClassesStayAtOrBelowTheirCapsOverTheGrid() throws {
        let n: Int = Self.gridSize
        let samples: [CappedSample] = Self.cappedSamples
        let varieties: [Variety] = try Self.cornerVarieties()
        for tier in 0...3 {
            let look: VaultLook = try Self.look(tier)
            let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let p: SIMD3<Double> = Self.perpendicular(to: l)
            var highest: [Double] = Array(repeating: -1, count: samples.count)
            var outOfRange: Int = 0
            for i in 0..<n {
                let normal: SIMD3<Double> = LightPlane.inPlane(l, p, angle: Self.gridAngle(i))
                for j in 0..<n {
                    let viewer: SIMD3<Double> = LightPlane.inPlane(l, p, angle: Self.gridAngle(j))
                    let hue: Double = Double((i + j) % 12)
                    let q: Double = 1.2 * Double((i * 7 + j * 13) % n) / Double(n - 1)
                    let s: Double = Double((i * 5 + j * 11) % n) / Double(n - 1)
                    let beat: Int = (i * 31 + j * 17) % max(look.beatPeriod, 1)
                    let variety: Variety = varieties[(i + 2 * j) % varieties.count]
                    for k in 0..<samples.count {
                        let y: Double = Self.classLuminance(samples[k].partClass, normal: normal, toViewer: viewer,
                                                            look: look, hue: hue, q: q, solved: false, s: s,
                                                            variety: variety, beat: beat)
                        highest[k] = max(highest[k], y)
                    }
                    guard (i + j) % 4 == 0 else { continue }
                    for partClass in Self.surfaceClasses {
                        for solved in [false, true] {
                            let c: SIMD3<Double> = Self.color(partClass, normal: normal, toViewer: viewer, look: look,
                                                              hue: hue, q: q, solved: solved, s: s,
                                                              variety: variety, beat: beat)
                            if !Self.inUnitRange(c) { outOfRange += 1 }
                        }
                    }
                }
            }
            #expect(outOfRange == 0, "tier \(tier): every sampled encoded colour lies in 0 … 1")
            for k in 0..<samples.count {
                let sample: CappedSample = samples[k]
                #expect(highest[k] >= 0, "tier \(tier) \(sample.label): measured")
                #expect(highest[k] <= sample.cap + 1e-9,
                        "tier \(tier) \(sample.label): linear luminance \(highest[k]) ≤ cap \(sample.cap)")
                #expect(highest[k] < Self.glowSoftStart, "tier \(tier) \(sample.label): below the soft start")
            }
        }
    }

    @Test func poolWeightFallsFromTheCentreAndTheFilmFollowsQ() throws {
        let varieties: [Variety] = try Self.cornerVarieties()
        for tier in 0...3 {
            let look: VaultLook = try Self.look(tier)
            for k in 0..<Self.poolQs.count {
                let w: Double = VaultShading.poolWeight(q: Self.poolQs[k], look: look)
                #expect(abs(w - Self.poolWeights[k]) <= 1e-6, "tier \(tier): w(\(Self.poolQs[k])) = \(w)")
            }
            var previous: Double = VaultShading.poolWeight(q: 0, look: look)
            for step in 1...240 {
                let q: Double = Double(step) / 200
                let w: Double = VaultShading.poolWeight(q: q, look: look)
                #expect(w <= previous + 1e-15, "tier \(tier): w rises at q \(q)")
                #expect(w >= 0 && w <= 1, "tier \(tier): w(\(q)) = \(w) in 0 … 1")
                previous = w
            }
            for step in 0...40 {
                let q: Double = -0.5 + Double(step) / 20
                let clamped: Double = min(max(q, 0), 1)
                let want: Double = look.filmMin + (look.filmMax - look.filmMin) * clamped
                let got: Double = VaultShading.filmThickness(q: q, look: look)
                #expect(abs(got - want) <= 1e-9, "tier \(tier): film at q \(q) \(got) ≠ \(want)")
            }
            for variety in varieties {
                for hue in 0..<12 {
                    let h: SIMD3<Double> = VaultShading.hue(step: Double(hue))
                    let y: Double = Self.luminance(h)
                    for step in 0...20 {
                        let q: Double = Double(step) / 20
                        let w: Double = VaultShading.poolWeight(q: q, look: look)
                        let level: Double = look.poolLevel(variety: variety)
                        let want: SIMD3<Double> = h / y * (level * w)
                        let got: SIMD3<Double> = VaultShading.pool(hue: hue, q: q, look: look, variety: variety)
                        #expect(Self.difference(got, want) <= Self.twinTolerance,
                                "tier \(tier) hue \(hue) q \(q): pool \(got) ≠ \(want)")
                        #expect(abs(Self.luminance(got) - level * w) <= 1e-12, "hue-normalised pool")
                    }
                }
            }
        }
    }

    @Test func solvedPoolCentreReachesTheGlowAndKeepsItsHue() throws {
        let varieties: [Variety] = try Self.cornerVarieties()
        let directions: [SIMD3<Double>] = Self.faceOnDirections()
        for tier in 0...3 {
            let look: VaultLook = try Self.look(tier)
            for variety in varieties {
                for direction in directions {
                    for hue in 0..<12 {
                        let c: SIMD3<Double> = Self.linear(.floorLit, normal: direction, toViewer: direction,
                                                           look: look, hue: Double(hue), q: 0, solved: true,
                                                           variety: variety)
                        let y: Double = Self.luminance(c)
                        #expect(y >= Self.glowThreshold, "tier \(tier) hue \(hue): solved centre \(y) ≥ 0.55")
                        #expect(y < 1, "tier \(tier) hue \(hue): solved centre \(y) below 1")
                        let fitted: SIMD3<Double> = LitShading.fitted(c)
                        #expect(abs(Self.luminance(fitted) - y) <= 1e-9, "tier \(tier) hue \(hue): fit keeps Y")
                        if let before = Self.hueAngle(c), let after = Self.hueAngle(fitted) {
                            #expect(Self.angleDifference(before, after) <= 1e-6,
                                    "tier \(tier) hue \(hue): fit keeps the hue angle")
                        }
                    }
                }
            }
        }
        let tierZero: VaultLook = try Self.look(0)
        let up: SIMD3<Double> = SIMD3<Double>(0, 1, 0)
        for hue in 0..<12 {
            let y: Double = Self.classLuminance(.floorLit, normal: up, toViewer: up, look: tierZero, hue: Double(hue),
                                                q: 0, solved: true)
            print("PROBE pool-centre \(hue) \(y)")
        }
    }

    @Test func floorWithoutFilmIsTheGlassFormula() throws {
        let look: VaultLook = try Self.look(3)
        #expect(look.filmShare == 0, "tier 3: no film")
        let varieties: [Variety] = try Self.cornerVarieties()
        let n: Int = 16
        let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
        let p: SIMD3<Double> = Self.perpendicular(to: l)
        var worst: Double = 0
        for i in 0..<n {
            let normal: SIMD3<Double> = LightPlane.inPlane(l, p, angle: Self.gridAngle(i, count: n))
            for j in 0..<n {
                let viewer: SIMD3<Double> = LightPlane.inPlane(l, p, angle: Self.gridAngle(j, count: n))
                let hue: Int = (i * 5 + j) % 12
                let q: Double = Double((i * 3 + j * 5) % n) / Double(n - 1)
                let variety: Variety = varieties[(i + j) % varieties.count]
                let lit: (base: SIMD3<Double>, specular: SIMD3<Double>) = Self.lighting(normal, viewer, look)
                let tint: SIMD3<Double> = GlassShading.tint(white: VaultShading.frosted,
                                                            colour: VaultShading.hue(step: Double(hue)),
                                                            share: look.floorTint)
                let glass: SIMD3<Double> = GlassShading.colour(
                    tint: tint, albedo: VaultShading.albedo, lit: lit.base, specular: lit.specular, normal: normal,
                    toViewer: viewer, rimPower: VaultShading.rimPower, rimIntensity: VaultShading.rimIntensity,
                    thicknessNm: VaultShading.filmThickness(q: q, look: look), filmIndex: look.filmIndex,
                    filmStrength: 0, edgePower: VaultShading.filmEdgePower)
                let pool: SIMD3<Double> = VaultShading.pool(hue: hue, q: q, look: look, variety: variety)
                let unsolved: SIMD3<Double> = LitShading.capLuminance(glass + pool, cap: VaultShading.floorCap)
                let capped: SIMD3<Double> = LitShading.capLuminance(glass, cap: VaultShading.glassCap)
                let solved: SIMD3<Double> = capped + pool * look.solvedGain
                let gotUnsolved: SIMD3<Double> = Self.linear(.floorLit, normal: normal, toViewer: viewer, look: look,
                                                             hue: Double(hue), q: q, solved: false, variety: variety)
                let gotSolved: SIMD3<Double> = Self.linear(.floorLit, normal: normal, toViewer: viewer, look: look,
                                                           hue: Double(hue), q: q, solved: true, variety: variety)
                worst = max(worst, Self.difference(gotUnsolved, unsolved), Self.difference(gotSolved, solved))
            }
        }
        #expect(worst <= Self.twinTolerance, "tier 3 floors equal the glass formula without the film (\(worst))")
    }

    @Test func backdropIsTheSharedGradientBrightestAtTheCentre() throws {
        for tier in 0...3 {
            let look: VaultLook = try Self.look(tier)
            #expect(look.backdrops.count == Palette.allCases.count, "tier \(tier): five backdrops")
            for (index, palette) in Palette.allCases.enumerated() where index < look.backdrops.count {
                let gradient: RadialGradient = look.backdrop(palette)
                #expect(gradient == look.backdrops[index], "tier \(tier) \(palette): the palette's backdrop")
                let centre: Double = Self.luminance(VaultShading.backdropLinear(q: 0, look: look, palette: palette))
                var previous: Double = centre
                for step in 0...30 {
                    let q: Double = Double(step) / 20
                    let c: SIMD3<Double> = VaultShading.backdropLinear(q: q, look: look, palette: palette)
                    #expect(Self.difference(c, gradient.color(at: q)) <= 1e-15, "tier \(tier) \(palette) q \(q)")
                    let encoded: SIMD3<Double> = VaultShading.backdrop(q: q, look: look, palette: palette)
                    #expect(Self.difference(encoded, LitShading.encode(c)) <= 1e-12, "encoded backdrop")
                    let y: Double = Self.luminance(c)
                    #expect(y <= previous + 1e-15, "tier \(tier) \(palette): brightest at the centre")
                    #expect(y <= centre, "tier \(tier) \(palette): no point brighter than the centre")
                    #expect(y < 0.05, "tier \(tier) \(palette): \(y) below 5 %")
                    #expect(c.x <= 0.05 && c.y <= 0.05 && c.z <= 0.05, "tier \(tier) \(palette): channels ≤ 0.05")
                    previous = y
                }
            }
        }
    }

    // MARK: T-R03G1605-022 — codes and gate states

    @Test func codesFollowTheRunsOverTheCurriculum() throws {
        let rows: [(entry: VaultCurriculumEntry, snapshot: VaultSceneSnapshot)] = Self.sweep
        #expect(rows.count == Self.modelScenes, "200 scenes compile")
        var problems: Problems = Problems()
        var vertices: Int = 0
        var most: Int = 0
        var largest: [VaultPartKind: Int] = [:]
        for row in rows {
            let level: Level = row.entry.level
            let snapshot: Snapshot = row.snapshot
            let tag: String = "\(level.id) [\(snapshot.setting.line)]"
            let coded: (parts: [Part], reason: String?) = VaultPartCodes.codedParts(snapshot, level: level)
            if let reason = coded.reason { problems.add("\(tag): reason \(reason)") }
            guard coded.parts.count == snapshot.parts.count else {
                problems.add("\(tag): \(coded.parts.count) coded parts for \(snapshot.parts.count)")
                continue
            }
            let rooms: [VaultRoom] = ColorVaultsSceneCompiler.layout(level)
            var inScene: Int = 0
            for i in 0..<snapshot.parts.count {
                let part: Part = snapshot.parts[i]
                let got: Part = coded.parts[i]
                let name: String = "\(tag) \(Self.partName(part))"
                if got.kind != part.kind || got.index != part.index || got.role != part.role {
                    problems.add("\(name): part order changed")
                    continue
                }
                if !Self.sameGeometry(part.mesh, got.mesh) { problems.add("\(name): geometry changed") }
                guard let runs = Self.expectedRuns(part, snapshot: snapshot, level: level) else {
                    if Self.runsRefusal(part, snapshot: snapshot, level: level) != nil {
                        problems.add("\(name): clashes runs refused")
                    }
                    continue
                }
                if Self.total(runs) != part.mesh.positions.count {
                    problems.add("\(name): runs \(Self.total(runs)) ≠ \(part.mesh.positions.count) vertices")
                }
                let codes: [Int] = Self.decoded(got.mesh)
                if let mismatch = Self.firstMismatch(codes, runs: runs) { problems.add("\(name): \(mismatch)") }
                checkLibraryRuns(part, snapshot: snapshot, level: level, codes: codes, name: name,
                                 into: &problems)
                for code in codes { largest[part.kind] = max(largest[part.kind] ?? 0, code) }
                if part.kind == .lights {
                    checkTubeFans(got.mesh, snapshot: snapshot, name: name, into: &problems)
                }
                if part.kind == .vault {
                    checkVaultRooms(got.mesh, codes: codes, rooms: rooms, name: name, into: &problems)
                }
                inScene += codes.count
            }
            vertices += inScene
            most = max(most, inScene)
        }
        print("PROBE codes \(rows.count) \(vertices) \(problems.count)")
        #expect(problems.count == 0, "\(problems.count) code problems: \(problems.first)")
        #expect(vertices == Self.modelCodedVertices, "coded vertices \(vertices)")
        #expect(most == Self.modelMostInScene, "most in one scene \(most)")
        #expect(largest[.vault] == Self.modelLargestVault, "largest vault code \(String(describing: largest[.vault]))")
        #expect(largest[.gate] == Self.modelLargestGate, "largest gate code \(String(describing: largest[.gate]))")
        #expect(largest[.lights] == Self.modelLargestLights, "largest lights code")
        #expect(largest[.targets] == Self.modelLargestTargets, "largest targets code")
        for (_, code) in largest { #expect(code < VaultPartCodes.scale, "every code below the scale 16") }
    }

    /// The library's own runs and coded copy of a coded part agree with the decoded codes (sum and expansion); the
    /// direct `coded` call equals `codedParts` on the still levels' rows.
    func checkLibraryRuns(_ part: Part, snapshot: Snapshot, level: Level, codes: [Int], name: String,
                          into problems: inout Problems) {
        do throws(LookError) {
            guard let runs = try VaultPartCodes.runs(part, snapshot: snapshot, level: level) else {
                problems.add("\(name): no library runs")
                return
            }
            if Self.total(runs) != part.mesh.positions.count { problems.add("\(name): library runs total") }
            if let mismatch = Self.firstMismatch(codes, runs: runs) { problems.add("\(name): library \(mismatch)") }
        } catch {
            problems.add("\(name): runs refused \(error)")
        }
    }

    /// Each tube of a coded lights part: its first cap fan reads uv.y 0 and its second 1 (`VertexCode.cappedTube`
    /// with Q + 1 points; the "tube" refusal cannot fire).
    func checkTubeFans(_ mesh: Mesh, snapshot: Snapshot, name: String, into problems: inout Problems) {
        let row: Int = min(max(snapshot.detailTier, 0), VaultSceneDetail.table.count - 1)
        let detail: VaultSceneDetail = VaultSceneDetail.table[row]
        let width: Int = detail.tubeSides + 1
        let points: Int = detail.pathSamples + 1
        let each: Int = (points + 2) * width
        for j in 0..<snapshot.lights.count {
            let start: Int = j * each
            let fan: Int = start + points * width
            guard start + each <= mesh.uvs.count else {
                problems.add("\(name): tube \(j) past the end")
                return
            }
            for v in fan..<(fan + width) where mesh.uvs[v].y != 0 {
                problems.add("\(name): tube \(j) first fan uv.y \(mesh.uvs[v].y)")
                break
            }
            for v in (fan + width)..<(start + each) where mesh.uvs[v].y != 1 {
                problems.add("\(name): tube \(j) second fan uv.y \(mesh.uvs[v].y)")
                break
            }
        }
    }

    /// A vault vertex of code c lies horizontally inside room c's circumradius (positional cross-check).
    func checkVaultRooms(_ mesh: Mesh, codes: [Int], rooms: [VaultRoom], name: String,
                         into problems: inout Problems) {
        var bad: Int = 0
        for v in 0..<min(codes.count, mesh.positions.count) {
            let code: Int = codes[v]
            guard code >= 0, code < rooms.count else {
                bad += 1
                continue
            }
            let room: VaultRoom = rooms[code]
            let dx: Double = mesh.positions[v].x - room.x
            let dz: Double = mesh.positions[v].z - room.z
            if (dx * dx + dz * dz).squareRoot() > room.radius + 1e-9 { bad += 1 }
        }
        if bad > 0 { problems.add("\(name): \(bad) vault vertices outside their room") }
    }

    @Test func aPartWithAVertexRemovedIsUncodedAndNamed() throws {
        let rows: [(entry: VaultCurriculumEntry, snapshot: VaultSceneSnapshot)] = Self.sweep
        let index: Int = 80 * 2 + 1
        guard index < rows.count else {
            Issue.record("the sweep lacks cv-081's target (\(rows.count) rows)")
            return
        }
        let level: Level = rows[index].entry.level
        let snapshot: Snapshot = rows[index].snapshot
        #expect(Self.isTarget(rows[index].entry, snapshot), "cv-081 at its target")
        let original: (parts: [Part], reason: String?) = VaultPartCodes.codedParts(snapshot, level: level)
        #expect(original.reason == nil)
        var tried: Int = 0
        for p in 0..<snapshot.parts.count where snapshot.parts[p].kind != .clashes {
            let part: Part = snapshot.parts[p]
            if part.kind == .gate && part.index != 1 && part.index != 2 { continue }
            let name: String = Self.partName(part)
            let broken: Snapshot = Self.replacing(snapshot, part: p, mesh: Self.droppingLastVertex(part.mesh))
            let brokenPart: Part = broken.parts[p]
            let refusal: LookError? = Self.codedRefusal(brokenPart, snapshot: broken, level: level)
            #expect(refusal == .codes(part: name), "\(name): coded refused with \(String(describing: refusal))")
            #expect(refusal?.reasonCode == Self.reasonCode)
            let runs: LookError? = Self.runsRefusal(brokenPart, snapshot: broken, level: level)
            #expect(runs == .codes(part: name), "\(name): runs refused with \(String(describing: runs))")
            let coded: (parts: [Part], reason: String?) = VaultPartCodes.codedParts(broken, level: level)
            let reason: String = coded.reason ?? ""
            #expect(reason.contains(name), "\(name): codedParts names it (\(reason))")
            guard coded.parts.count == broken.parts.count, original.parts.count == broken.parts.count else {
                Issue.record("\(name): \(coded.parts.count) coded parts")
                continue
            }
            for q in 0..<coded.parts.count {
                if q == p {
                    var nonZero: Int = 0
                    for code in Self.decoded(coded.parts[q].mesh) where code != 0 { nonZero += 1 }
                    #expect(nonZero == 0, "\(name): uncoded (code 0 everywhere), \(nonZero) vertices coded")
                    #expect(coded.parts[q].mesh.positions == brokenPart.mesh.positions, "\(name): geometry kept")
                } else {
                    #expect(coded.parts[q].mesh == original.parts[q].mesh,
                            "\(name): part \(q) (\(Self.partName(coded.parts[q]))) still coded")
                }
            }
            tried += 1
        }
        #expect(tried == 5, "vault, gates 1 and 2, lights and targets were broken (\(tried))")
    }

    @Test func tilesAndPointersFollowTheRecords() {
        let rows: [(entry: VaultCurriculumEntry, snapshot: VaultSceneSnapshot)] = Self.sweep
        #expect(rows.count == Self.modelScenes)
        var problems: Problems = Problems()
        var tiles: Int = 0
        var pointers: Int = 0
        for row in rows {
            let level: Level = row.entry.level
            let snapshot: Snapshot = row.snapshot
            let tag: String = "\(level.id) [\(snapshot.setting.line)]"
            let states: States = Self.states(row.entry, snapshot)
            let n: Int = level.chamberCount
            guard states.tiles.count >= n, states.pointers.count >= n else {
                problems.add("\(tag): \(states.tiles.count) tile rows, \(states.pointers.count) pointers")
                continue
            }
            for k in 1..<n {
                guard let record = Self.gate(snapshot, k), let child = Self.chamber(snapshot, k),
                      let parentIndex = child.parent, let parent = Self.chamber(snapshot, parentIndex) else {
                    problems.add("\(tag) gate \(k): records missing")
                    continue
                }
                if record.filterStart != level.filterStarts[k] || record.filterWidth != level.filterWidths[k] {
                    problems.add("\(tag) gate \(k): the record's arc is not the level's")
                }
                let start: HueStep = HueStep(wrapping: record.filterStart)
                let flags: [Float] = states.tiles[k]
                guard flags.count >= 12 else {
                    problems.add("\(tag) gate \(k): \(flags.count) tile flags")
                    continue
                }
                for i in 0..<12 {
                    let onArc: Bool = HueStep(wrapping: i).isOnArc(from: start, width: record.filterWidth)
                    if flags[i] != (onArc ? 1 : 0) { problems.add("\(tag) gate \(k) tile \(i): flag \(flags[i])") }
                    let partClass: PartClass = VaultShading.partClass(kind: .gate, code: i, states: states, gate: k)
                    if partClass != (onArc ? .tileFilter : .tileOpen) {
                        problems.add("\(tag) gate \(k) tile \(i): class \(partClass), on arc \(onArc)")
                    }
                    tiles += 1
                }
                let blocked: Bool = parent.lit
                    && HueStep(wrapping: child.hue).isOnArc(from: start, width: record.filterWidth)
                if record.blocked != blocked { problems.add("\(tag) gate \(k): blocked \(record.blocked)") }
                let passes: Bool = parent.lit && !record.blocked
                let pointer: SIMD2<Float> = states.pointers[k]
                if pointer.x != (passes ? 1 : 0) || pointer.y != Float(child.hue) {
                    problems.add("\(tag) gate \(k): pointer \(pointer), passes \(passes), hue \(child.hue)")
                }
                let partClass: PartClass = VaultShading.partClass(kind: .gate, code: VaultPartCodes.pointerCode,
                                                                  states: states, gate: k)
                if partClass != (passes ? .pointerPass : .pointerClosed) {
                    problems.add("\(tag) gate \(k): pointer class \(partClass), passes \(passes)")
                }
                if child.lit != passes { problems.add("\(tag) gate \(k): lit \(child.lit) but passes \(passes)") }
                pointers += 1
            }
        }
        #expect(problems.count == 0, "\(problems.count) tile and pointer problems: \(problems.first)")
        let passing: Int = Self.startCounts[2] + Self.targetCounts[2]
        let closed: Int = Self.startCounts[3] + Self.targetCounts[3]
        #expect(pointers == passing + closed, "pointers at the starts and targets (\(pointers))")
        #expect(tiles == 12 * pointers)
    }

    @Test func turnsChangeUniformsNotTheCachedMeshes() throws {
        let all: [Entry] = try Self.entries()
        var turnsSeen: Int = 0
        for index in Self.stillIndices where index < all.count {
            let entry: Entry = all[index]
            let level: Level = entry.level
            let puzzle: ColorVaultsPuzzle = ColorVaultsPuzzle(level: level)
            var cache: VaultSceneCache = VaultSceneCache(level: level)
            var setting: VaultSetting = level.startSetting
            let first: Snapshot = try cache.snapshot(setting: setting, tier: 0)
            let firstCoded: (parts: [Part], reason: String?) = VaultPartCodes.codedParts(first, level: level)
            for turn in entry.turns {
                guard let next = puzzle.apply(turn, to: setting) else {
                    Issue.record("\(level.id): turn \(turn.control) \(turn.direction) refused")
                    break
                }
                setting = next
                let snapshot: Snapshot = try cache.snapshot(setting: setting, tier: 0)
                let fresh: Snapshot = try ColorVaultsSceneCompiler.compile(level, setting: setting, tier: 0)
                #expect(snapshot == fresh, "\(level.id) [\(setting.line)]: the cache equals a fresh compile")
                let coded: (parts: [Part], reason: String?) = VaultPartCodes.codedParts(snapshot, level: level)
                #expect(coded.reason == nil)
                let states: States = Self.states(entry, snapshot)
                for part in coded.parts where part.kind == .vault || part.kind == .targets {
                    var same: Bool = false
                    for old in firstCoded.parts where old.kind == part.kind && old.mesh == part.mesh { same = true }
                    #expect(same, "\(level.id): the coded \(part.kind) part does not change with a turn")
                }
                for part in coded.parts where part.kind == .gate && part.index == turn.control {
                    let original: Part? = Self.partOf(snapshot, kind: .gate, index: part.index)
                    guard let original, let runs = Self.expectedRuns(original, snapshot: snapshot, level: level) else {
                        Issue.record("\(level.id): gate \(part.index) missing")
                        continue
                    }
                    #expect(Self.firstMismatch(Self.decoded(part.mesh), runs: runs) == nil,
                            "\(level.id) gate \(part.index): the codes follow the same runs after the turn")
                    if let child = Self.chamber(snapshot, part.index), part.index < states.pointers.count {
                        #expect(states.pointers[part.index].y == Float(child.hue),
                                "\(level.id) gate \(part.index): the pointer uniform carries the new hue")
                    }
                }
                turnsSeen += 1
            }
            #expect(setting == entry.target, "\(level.id): the witness reaches the stored target")
        }
        #expect(turnsSeen == 40, "the five still levels' witness turns (\(turnsSeen))")
    }

    /// The part of `kind` and `index` in `snapshot`, or nil.
    static func partOf(_ snapshot: Snapshot, kind: VaultPartKind, index: Int) -> Part? {
        for part in snapshot.parts where part.kind == kind && part.index == index { return part }
        return nil
    }

    // MARK: T-R03G1605-024 — tubes, targets and the solved flag

    @Test func tubesSweepFromTheParentHueToTheChildHue() {
        let rows: [(entry: VaultCurriculumEntry, snapshot: VaultSceneSnapshot)] = Self.sweep
        #expect(rows.count == Self.modelScenes)
        var problems: Problems = Problems()
        var tubes: Int = 0
        var endMismatches: Int = 0
        let fractions: [Double] = [0, 0.25, 0.5, 0.75, 1]
        for row in rows {
            let snapshot: Snapshot = row.snapshot
            let tag: String = "\(row.entry.level.id) [\(snapshot.setting.line)]"
            let states: States = Self.states(row.entry, snapshot)
            if states.tubeCount != snapshot.lights.count {
                problems.add("\(tag): tube count \(states.tubeCount) ≠ \(snapshot.lights.count)")
            }
            guard states.tubes.count >= snapshot.lights.count else {
                problems.add("\(tag): \(states.tubes.count) tube uniforms")
                continue
            }
            for (j, k) in snapshot.lights.enumerated() {
                guard let child = Self.chamber(snapshot, k), let parentIndex = child.parent,
                      let parent = Self.chamber(snapshot, parentIndex), let gate = Self.gate(snapshot, k) else {
                    problems.add("\(tag) tube \(j): records missing")
                    continue
                }
                if !child.lit || k == 0 { problems.add("\(tag) tube \(j): chamber \(k) is not a lit inner chamber") }
                let delta: Int = gate.shift
                let want: SIMD2<Float> = SIMD2<Float>(Float(parent.hue), Float(delta))
                if states.tubes[j] != want { problems.add("\(tag) tube \(j): \(states.tubes[j]) ≠ \(want)") }
                let partClass: PartClass = VaultShading.partClass(kind: .lights, code: j, states: states)
                if partClass != .tube { problems.add("\(tag) tube \(j): class \(partClass)") }
                for s in fractions {
                    let step: Double = Double(parent.hue) + Double(delta) * s
                    let got: SIMD3<Double> = VaultShading.hue(step: step)
                    let shared: SIMD3<Double> = HueWheel.z12.linear(step: step)
                    if Self.difference(got, shared) > 1e-15 { problems.add("\(tag) tube \(j) s \(s): colour") }
                }
                let end: Int = (parent.hue + delta) % 12
                let colour: SIMD3<Double> = VaultShading.hue(step: Double(parent.hue + delta))
                let child12: SIMD3<Double> = HueWheel.z12.linear(wrapping: child.hue)
                if end != child.hue || Self.difference(colour, child12) > Self.endTolerance {
                    endMismatches += 1
                    problems.add("\(tag) tube \(j): ends at step \(end), child hue \(child.hue)")
                }
                tubes += 1
            }
        }
        print("PROBE tubes \(tubes) \(endMismatches)")
        #expect(tubes == Self.modelTubes, "\(tubes) tubes")
        #expect(endMismatches == 0)
        #expect(problems.count == 0, "\(problems.count) tube problems: \(problems.first)")
        for hue in 0..<12 {
            let a: SIMD3<Double> = VaultShading.hue(step: Double(hue) + 0 * 0.3)
            let b: SIMD3<Double> = VaultShading.hue(step: Double(hue) + 0 * 0.9)
            #expect(a == b && a == HueWheel.z12.linear(wrapping: hue), "δ 0 gives a constant colour (hue \(hue))")
        }
    }

    @Test func targetsAndSolvedFollowTheRecords() {
        let rows: [(entry: VaultCurriculumEntry, snapshot: VaultSceneSnapshot)] = Self.sweep
        #expect(rows.count == Self.modelScenes)
        var problems: Problems = Problems()
        var targetsSeen: Int = 0
        var solvedTargets: Int = 0
        for row in rows {
            let entry: Entry = row.entry
            let snapshot: Snapshot = row.snapshot
            let tag: String = "\(entry.level.id) [\(snapshot.setting.line)]"
            let states: States = Self.states(entry, snapshot)
            if states.roomCount != entry.level.chamberCount || states.targetCount != snapshot.targets.count {
                problems.add("\(tag): counts \(states.roomCount), \(states.targetCount)")
            }
            let sized: Bool = states.rooms.count == States.maxRooms && states.roomLit.count == States.maxRooms
                && states.tubes.count == States.maxTubes && states.targets.count == States.maxTargets
            if !sized {
                problems.add("\(tag): padded sizes \(states.rooms.count), \(states.roomLit.count), "
                             + "\(states.tubes.count), \(states.targets.count)")
            }
            let rooms: [VaultRoom] = ColorVaultsSceneCompiler.layout(entry.level)
            for record in snapshot.chambers where sized && record.chamber < rooms.count {
                let room: VaultRoom = rooms[record.chamber]
                let want: SIMD4<Float> = SIMD4<Float>(Float(room.x), Float(room.z), Float(room.radius),
                                                      Float(record.hue))
                if states.rooms[record.chamber] != want { problems.add("\(tag) room \(record.chamber)") }
                if states.roomLit[record.chamber] != (record.lit ? 1 : 0) {
                    problems.add("\(tag) room \(record.chamber): lit flag")
                }
            }
            for t in 0..<snapshot.targets.count {
                let record: VaultTargetRecord = snapshot.targets[t]
                let want: SIMD2<Float> = SIMD2<Float>(Float(record.target), record.holds ? 1 : 0)
                if sized && states.targets[t] != want { problems.add("\(tag) target \(t): \(states.targets[t])") }
                targetsSeen += 1
            }
            let solved: Bool = snapshot.judgement == "solved"
            if states.solved != solved { problems.add("\(tag): solved \(states.solved), \(snapshot.judgement)") }
            if states.palette != Palette(name: entry.palette) { problems.add("\(tag): palette") }
            if states.variety != Variety(entry: entry) { problems.add("\(tag): variety") }
            if Self.isTarget(entry, snapshot) {
                var holds: Bool = true
                for record in snapshot.targets where !record.holds { holds = false }
                if !holds || !solved || !states.solved || !snapshot.clashes.isEmpty {
                    problems.add("\(tag): the stored target is not shown solved")
                }
                solvedTargets += 1
            }
        }
        #expect(problems.count == 0, "\(problems.count) state problems: \(problems.first)")
        #expect(solvedTargets == 100, "every stored target is solved (\(solvedTargets))")
        var modelTargets: Int = 0
        for k in 5...8 { modelTargets += Self.startCounts[k] + Self.targetCounts[k] }
        #expect(targetsSeen == modelTargets, "targets over the 200 scenes (\(targetsSeen))")
    }

    @Test func classCountsAreTheModelCounts() {
        let rows: [(entry: VaultCurriculumEntry, snapshot: VaultSceneSnapshot)] = Self.sweep
        #expect(rows.count == Self.modelScenes)
        var twin: [[Int]] = [Array(repeating: 0, count: Self.classNames.count),
                             Array(repeating: 0, count: Self.classNames.count)]
        var records: [[Int]] = twin
        var problems: Problems = Problems()
        for row in rows {
            let snapshot: Snapshot = row.snapshot
            let setting: Int = Self.isTarget(row.entry, snapshot) ? 1 : 0
            let states: States = Self.states(row.entry, snapshot)
            let n: Int = row.entry.level.chamberCount
            for c in 0..<n {
                let partClass: PartClass = VaultShading.partClass(kind: .vault, code: c, states: states)
                twin[setting][Self.classIndex(partClass == .floorLit ? "floorLit" : "floorDark")] += 1
                if partClass != .floorLit && partClass != .floorDark { problems.add("vault code \(c): \(partClass)") }
                let lit: Bool = Self.chamber(snapshot, c)?.lit ?? false
                records[setting][Self.classIndex(lit ? "floorLit" : "floorDark")] += 1
            }
            for k in 1..<max(n, 1) {
                let partClass: PartClass = VaultShading.partClass(kind: .gate, code: VaultPartCodes.pointerCode,
                                                                  states: states, gate: k)
                twin[setting][Self.classIndex(partClass == .pointerPass ? "pointerPass" : "pointerClosed")] += 1
                if partClass == .warn { problems.add("gate \(k): a red pointer") }
                let lit: Bool = Self.chamber(snapshot, k)?.lit ?? false
                records[setting][Self.classIndex(lit ? "pointerPass" : "pointerClosed")] += 1
            }
            for j in 0..<snapshot.lights.count
            where VaultShading.partClass(kind: .lights, code: j, states: states) == .tube {
                twin[setting][Self.classIndex("tube")] += 1
            }
            records[setting][Self.classIndex("tube")] += snapshot.lights.count
            for t in 0..<snapshot.targets.count {
                let record: VaultTargetRecord = snapshot.targets[t]
                let partClass: PartClass = VaultShading.partClass(kind: .targets, code: t, states: states)
                twin[setting][Self.classIndex(Self.targetName(partClass))] += 1
                let dark: Bool = record.target == Level.darkTarget
                if !dark && partClass == .warn { problems.add("hue target \(t): the warning class") }
                let name: String = dark ? (record.holds ? "starHeld" : "starLit")
                    : (record.holds ? "beaconHeld" : "beaconDim")
                records[setting][Self.classIndex(name)] += 1
                if Self.targetName(partClass) != name { problems.add("target \(t): \(partClass) for \(name)") }
            }
            if !snapshot.clashes.isEmpty
                && VaultShading.partClass(kind: .clashes, code: 0, states: states) == .warn {
                twin[setting][Self.classIndex("clash")] += snapshot.clashes.count
            }
            records[setting][Self.classIndex("clash")] += snapshot.clashes.count
        }
        let labels: [String] = ["start", "target"]
        let expected: [[Int]] = [Self.startCounts, Self.targetCounts]
        for setting in 0..<2 {
            for k in 0..<Self.classNames.count {
                print("PROBE classes \(labels[setting]) \(Self.classNames[k]) \(twin[setting][k])")
                #expect(twin[setting][k] == expected[setting][k],
                        "\(labels[setting]) \(Self.classNames[k]): twin \(twin[setting][k])")
                #expect(records[setting][k] == expected[setting][k],
                        "\(labels[setting]) \(Self.classNames[k]): records \(records[setting][k])")
            }
        }
        #expect(problems.count == 0, "\(problems.count) class problems: \(problems.first)")
    }

    /// The count name of a target class: beaconHeld, beaconDim, starHeld, or starLit (the warning).
    static func targetName(_ partClass: PartClass) -> String {
        switch partClass {
        case .beaconHeld: return "beaconHeld"
        case .starHeld: return "starHeld"
        case .warn: return "starLit"
        default: return "beaconDim"
        }
    }

    @Test func lampClassesAreTheSharedLamp() throws {
        let n: Int = 12
        for tier in 0...3 {
            let look: VaultLook = try Self.look(tier)
            let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let p: SIMD3<Double> = Self.perpendicular(to: l)
            let warn: SIMD3<Double> = GlassShading.tint(white: VaultShading.steel, colour: VaultShading.red,
                                                        share: look.warnTint)
            #expect(Self.difference(VaultShading.warnColour(look: look), warn) <= Self.twinTolerance)
            #expect(Self.difference(warn, Self.warnColour) <= 1e-12, "the model's warning colour")
            var worst: Double = 0
            for i in 0..<n {
                let normal: SIMD3<Double> = LightPlane.inPlane(l, p, angle: Self.gridAngle(i, count: n))
                for j in 0..<n {
                    let viewer: SIMD3<Double> = LightPlane.inPlane(l, p, angle: Self.gridAngle(j, count: n))
                    let lit: (base: SIMD3<Double>, specular: SIMD3<Double>) = Self.lighting(normal, viewer, look)
                    let hue: Int = (i + 3 * j) % 12
                    let h: SIMD3<Double> = VaultShading.hue(step: Double(hue))
                    let step: Double = Double(hue) + Double(j) / Double(n)
                    let s: Double = Double(i) / Double(n - 1)
                    let beat: Int = (i * 37 + j * 11) % max(look.beatPeriod, 1)
                    let gain: Double = VaultShading.tubeGain(s: s, look: look, variety: .neutral, beat: beat)
                    let classes: [PartClass] = [.beaconHeld, .starHeld, .beaconDim, .pointerPass, .warn, .tube]
                    for partClass in classes {
                        var colour: SIMD3<Double> = h
                        var albedo: Double = VaultShading.albedo
                        var core: Double = look.beaconCore
                        var capped: Bool = false
                        var hueArgument: Double = Double(hue)
                        switch partClass {
                        case .starHeld:
                            colour = VaultShading.frosted
                            core = look.starCore
                        case .beaconDim:
                            core = look.dimLevel
                            capped = true
                        case .pointerPass:
                            core = look.pointerCore
                            capped = true
                        case .warn:
                            colour = warn
                            core = look.dimLevel
                            capped = true
                        case .tube:
                            colour = VaultShading.hue(step: step)
                            albedo = VaultShading.tubeAlbedo
                            core = gain
                            hueArgument = step
                        default:
                            break
                        }
                        let lamp: SIMD3<Double> = LitShading.lamp(colour: colour, albedo: albedo, base: lit.base,
                                                                  specular: lit.specular, core: core)
                        let want: SIMD3<Double> = capped ? LitShading.capLuminance(lamp, cap: VaultShading.cap) : lamp
                        let got: SIMD3<Double> = Self.linear(partClass, normal: normal, toViewer: viewer, look: look,
                                                             hue: hueArgument, s: s, beat: beat)
                        worst = max(worst, Self.difference(got, want))
                    }
                }
            }
            #expect(worst <= Self.twinTolerance, "tier \(tier): the lamp classes are the shared lamp (\(worst))")
        }
    }

    @Test func glowingClassesReachTheThresholdAndWarningsStayCapped() throws {
        let directions: [SIMD3<Double>] = Self.faceOnDirections()
        let varieties: [Variety] = try Self.cornerVarieties()
        for tier in 0...3 {
            let look: VaultLook = try Self.look(tier)
            var lowest: Double = 2
            var highestCapped: Double = -1
            for direction in directions {
                for hue in 0..<12 {
                    let held: Double = Self.classLuminance(.beaconHeld, normal: direction, toViewer: direction,
                                                           look: look, hue: Double(hue))
                    lowest = min(lowest, held)
                    let encoded: SIMD3<Double> = Self.color(.beaconHeld, normal: direction, toViewer: direction,
                                                            look: look, hue: Double(hue))
                    #expect(Self.inUnitRange(encoded), "tier \(tier) hue \(hue): the fitted held target is encodable")
                    for capped in [PartClass.beaconDim, .warn, .pointerPass, .pointerClosed] {
                        let y: Double = Self.classLuminance(capped, normal: direction, toViewer: direction,
                                                            look: look, hue: Double(hue))
                        highestCapped = max(highestCapped, y)
                    }
                    for variety in varieties {
                        let floor: Double = Self.classLuminance(.floorLit, normal: direction, toViewer: direction,
                                                                look: look, hue: Double(hue), q: 0, solved: false,
                                                                variety: variety)
                        highestCapped = max(highestCapped, floor)
                    }
                }
                let star: Double = Self.classLuminance(.starHeld, normal: direction, toViewer: direction, look: look)
                lowest = min(lowest, star)
                for k in 0..<48 {
                    let step: Double = Double(k) / 4
                    let gain: Double = VaultShading.tubeGain(s: 0, look: look, variety: .neutral, beat: 0)
                    #expect(abs(gain - look.tubeCore) <= Self.twinTolerance, "tier \(tier): gain 1 at s 0, beat 0")
                    let tube: Double = Self.classLuminance(.tube, normal: direction, toViewer: direction, look: look,
                                                           hue: step, s: 0, beat: 0)
                    lowest = min(lowest, tube)
                }
            }
            #expect(lowest >= Self.glowThreshold, "tier \(tier): held targets and tubes reach 0.55 (\(lowest))")
            #expect(highestCapped <= Self.cap + 1e-9, "tier \(tier): dim, warning, pointers, floors ≤ 0.25")
            #expect(highestCapped < Self.glowSoftStart, "tier \(tier): below the soft start")
        }
    }

    @Test func codesPastTheirCountTakeTheNonEmittingCase() {
        let rows: [(entry: VaultCurriculumEntry, snapshot: VaultSceneSnapshot)] = Self.sweep
        var checked: Int = 0
        for index in [0, 80 * 2, 80 * 2 + 1, 40 * 2 + 1] where index < rows.count {
            let entry: Entry = rows[index].entry
            let snapshot: Snapshot = rows[index].snapshot
            let tag: String = "\(entry.level.id) [\(snapshot.setting.line)]"
            let states: States = Self.states(entry, snapshot)
            for code in [states.roomCount, 12, 15] where code >= states.roomCount {
                let got: PartClass = VaultShading.partClass(kind: .vault, code: code, states: states)
                #expect(got == .floorDark, "\(tag) vault code \(code): \(got)")
            }
            for code in [states.tubeCount, 11, 15] where code >= states.tubeCount {
                let got: PartClass = VaultShading.partClass(kind: .lights, code: code, states: states)
                #expect(got == .warn, "\(tag) lights code \(code): a tube at core 0 capped as warn, got \(got)")
            }
            for code in [states.targetCount, 11, 15] where code >= states.targetCount {
                let got: PartClass = VaultShading.partClass(kind: .targets, code: code, states: states)
                #expect(got == .beaconDim, "\(tag) targets code \(code): \(got)")
            }
            for k in 1..<max(entry.level.chamberCount, 1) {
                let tileZero: PartClass = VaultShading.partClass(kind: .gate, code: 0, states: states, gate: k)
                for code in [13, 15] {
                    let got: PartClass = VaultShading.partClass(kind: .gate, code: code, states: states, gate: k)
                    #expect(got == tileZero, "\(tag) gate \(k) code \(code): tile 0's glass, got \(got)")
                    #expect(got == .tileOpen || got == .tileFilter, "\(tag) gate \(k) code \(code): \(got)")
                }
                for code in 0...15 {
                    let got: PartClass = VaultShading.partClass(kind: .gate, code: code, states: states, gate: k)
                    #expect(got != .warn, "\(tag) gate \(k) code \(code): never a red gate part")
                }
            }
            checked += 1
        }
        #expect(checked == 4, "four scenes checked (\(checked))")
    }

    // MARK: T-R03G1605-026 — glow and pulse

    @Test func glowGraphsValidateAtPhoneAndTabletSizes() throws {
        for tier in 0...2 {
            let look: VaultLook = try Self.look(tier)
            let glow: GlowSetting = try #require(look.glow, "tier \(tier): a glow")
            #expect(glow.intensity <= GlowSetting.intensityCap, "tier \(tier): intensity ≤ 1.5")
            for reduce in [false, true] {
                let graph: EffectGraphDescription = try #require(look.glowGraph(reduceFlashing: reduce))
                #expect(graph == glow.graph(reduceFlashing: reduce), "tier \(tier): the shared glow's graph")
                for k in 0..<Self.viewWidths.count {
                    _ = try EffectGraphValidator.validate(graph, width: Self.viewWidths[k],
                                                          height: Self.viewHeights[k],
                                                          quotaBytes: EffectGraphValidator.defaultQuota)
                }
                let pass: EffectPassDescription = try #require(graph.passes.first)
                #expect(pass.type == "emissive")
                #expect(pass.params["threshold"] == [Self.glowThreshold])
                #expect(pass.params["knee"] == [Self.glowKnee])
                #expect(pass.params["radius"] == [Double(Self.glowRadii[tier])])
                #expect(pass.params["quality"] == [Double(Self.glowQualities[tier])])
                let intensity: Double = try #require(pass.params["intensity"]?.first)
                let want: Double = reduce ? Self.reducedIntensities[tier] : Self.glowIntensities[tier]
                #expect(abs(intensity - want) <= 1e-12, "tier \(tier) reduce \(reduce): \(intensity)")
                #expect(intensity <= GlowSetting.intensityCap, "never scaled above 1.5")
            }
        }
        let entries: [Entry] = try Self.entries()
        let tierZero: VaultLook = try Self.look(0)
        let reference: EffectGraphDescription? = tierZero.glowGraph(reduceFlashing: false)
        var varieties: Int = 0
        for entry in entries {
            // The graph takes no variety (FR-R03G1605-010): at every entry's variety it is the tier's own.
            let variety: Variety = Variety(entry: entry)
            let filmShare: Double = tierZero.filmShare(variety: variety)
            #expect(filmShare <= 1, "\(entry.level.id): the variety keeps the film share ≤ 1")
            #expect(tierZero.glowGraph(reduceFlashing: false) == reference, "the glow is never scaled by a variety")
            varieties += 1
        }
        #expect(varieties == 100)
        let tierThree: VaultLook = try Self.look(3)
        #expect(tierThree.glow == nil, "tier 3: no glow")
        #expect(tierThree.glowGraph(reduceFlashing: false) == nil, "tier 3: no graph")
        #expect(tierThree.glowGraph(reduceFlashing: true) == nil, "tier 3: no graph with Reduce Flashing")
    }

    @Test func reduceFlashingHalvesTheGlowAndAppendsTheFlashLimit() throws {
        for tier in 0...2 {
            let look: VaultLook = try Self.look(tier)
            let graph: EffectGraphDescription = try #require(look.glowGraph(reduceFlashing: false))
            let reduced: EffectGraphDescription = try #require(look.glowGraph(reduceFlashing: true))
            #expect(graph.passes.count == 1, "tier \(tier): one pass")
            #expect(reduced.passes.count == 2, "tier \(tier): the glow and the flash limit")
            let glow: EffectPassDescription = try #require(reduced.passes.first)
            #expect(glow.type == "emissive", "tier \(tier): the glow comes first")
            let full: Double = try #require(graph.passes.first?.params["intensity"]?.first)
            let half: Double = try #require(glow.params["intensity"]?.first)
            #expect(half == full * 0.5, "tier \(tier): Reduce Flashing halves the intensity")
            let limit: EffectPassDescription = try #require(reduced.passes.last)
            #expect(limit.type == "flashLimit", "tier \(tier): the flash limit is the final pass")
            #expect(limit.id == GlowSetting.flashLimitPassID)
            #expect(Array(limit.inputs.values) == [glow.output], "tier \(tier): the limit reads the glow")
            #expect(reduced.output == GlowSetting.flashLimitOutput)
        }
    }

    @Test func tubeGainStepsAtMostTheSharedBoundAndCrossesTheThreshold() throws {
        var pulses: [Variety] = [Variety.neutral]
        pulses.append(try Self.makeVariety(glassSheen: 1, poolGlow: 1, tubePulse: 0.9))
        pulses.append(try Self.makeVariety(glassSheen: 1, poolGlow: 1, tubePulse: 1.1))
        for tier in 0...3 {
            let look: VaultLook = try Self.look(tier)
            #expect(look.beatPeriod == Self.beatPeriod, "tier \(tier): beat period 240")
            for variety in pulses {
                let bound: Double = TravellingWave.maxStep(core: look.tubeCore, wave: look.pulseAmplitude,
                                                           length: look.pulseLength(variety: variety),
                                                           rhythm: look.rhythmAmplitude, period: look.beatPeriod)
                for k in 0...15 {
                    let s: Double = Double(k) / 15
                    var worst: Double = 0
                    var formula: Double = 0
                    var previous: Double = VaultShading.tubeGain(s: s, look: look, variety: variety, beat: 0)
                    for beat in 1...look.beatPeriod {
                        let g: Double = VaultShading.tubeGain(s: s, look: look, variety: variety, beat: beat)
                        let shared: Double = Self.sharedTubeGain(s: s, look: look, variety: variety, beat: beat)
                        formula = max(formula, abs(g - shared))
                        worst = max(worst, abs(g - previous))
                        previous = g
                    }
                    #expect(worst <= bound + 1e-12, "tier \(tier) s \(s): step \(worst) ≤ \(bound)")
                    #expect(formula <= Self.twinTolerance, "tier \(tier) s \(s): tubeCore · TravellingWave.gain")
                }
            }
        }
        let away: SIMD3<Double> = SIMD3<Double>(0, 0, -1)
        let side: SIMD3<Double> = SIMD3<Double>(1, 0, 0)
        for tier in 0...1 {
            let look: VaultLook = try Self.look(tier)
            let key: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let across: SIMD3<Double> = Self.perpendicular(to: key)
            let s: Double = look.pulseLength(variety: .neutral) / 2
            for k in 0..<48 {
                let step: Double = Double(k) / 4
                var trough: Double = 2
                var crest: Double = -1
                for beat in 0..<look.beatPeriod {
                    let bright: Double = Self.classLuminance(.tube, normal: key, toViewer: across, look: look,
                                                             hue: step, s: s, beat: beat)
                    let dark: Double = Self.classLuminance(.tube, normal: away, toViewer: side, look: look,
                                                           hue: step, s: s, beat: beat)
                    trough = min(trough, bright)
                    crest = max(crest, dark)
                }
                #expect(trough < Self.glowThreshold, "tier \(tier) step \(step): trough \(trough) below 0.55")
                #expect(crest > Self.glowThreshold, "tier \(tier) step \(step): crest \(crest) above 0.55")
            }
        }
    }

    @Test func pulseTravelsFromTheStartToTheEndOfATube() throws {
        let look: VaultLook = try Self.look(0)
        let length: Double = look.pulseLength(variety: .neutral)
        let samples: Int = 2_400
        let advance: Double = 12 * length / Double(look.beatPeriod)
        let resolution: Double = length / Double(samples)
        var checked: Int = 0
        for beat in stride(from: 0, to: look.beatPeriod, by: 12) {
            let a: Double = crest(look: look, beat: beat, length: length, samples: samples)
            let b: Double = crest(look: look, beat: beat + 12, length: length, samples: samples)
            var forward: Double = (b - a).truncatingRemainder(dividingBy: length)
            if forward < 0 { forward += length }
            #expect(forward > 0 && forward < length / 2, "beat \(beat): the crest moves towards s = 1")
            #expect(abs(forward - advance) <= 2 * resolution, "beat \(beat): \(forward) per 12 beats")
            checked += 1
        }
        #expect(checked == 20)
    }

    /// The arc fraction in 0 ..< length where the tube gain peaks at `beat` (one wave of the pulse).
    func crest(look: VaultLook, beat: Int, length: Double, samples: Int) -> Double {
        var best: Double = -Double.infinity
        var at: Double = 0
        for k in 0..<samples {
            let s: Double = length * Double(k) / Double(samples)
            let g: Double = VaultShading.tubeGain(s: s, look: look, variety: .neutral, beat: beat)
            if g > best {
                best = g
                at = s
            }
        }
        return at
    }

    @Test func reduceMotionHoldsTheTwin() throws {
        let look: VaultLook = try Self.look(0)
        let normal: SIMD3<Double> = Self.normalized(SIMD3<Double>(0.2, 0.5, 0.8))
        let frames: [Int] = [0, 137]
        var held: [SIMD3<Double>] = []
        var moving: [SIMD3<Double>] = []
        for frame in frames {
            let reduceMotionBeat: Int = 0
            let beat: Int = TravellingWave.reducedBeat(frame, period: look.beatPeriod)
            held.append(Self.color(.tube, normal: normal, toViewer: normal, look: look, hue: 4.5, s: 0.3,
                                   beat: reduceMotionBeat))
            moving.append(Self.color(.tube, normal: normal, toViewer: normal, look: look, hue: 4.5, s: 0.3,
                                     beat: beat))
        }
        #expect(held[0] == held[1], "Reduce Motion: frames 0 and 137 give equal colours")
        #expect(moving[0] != moving[1], "without Reduce Motion the pulse moves")
        let wrapped: SIMD3<Double> = Self.color(.tube, normal: normal, toViewer: normal, look: look, hue: 4.5,
                                                s: 0.3, beat: look.beatPeriod)
        #expect(wrapped == held[0], "beat 240 is beat 0 (the period)")
        let before: SIMD3<Double> = Self.color(.tube, normal: normal, toViewer: normal, look: look, hue: 4.5,
                                               s: 0.3, beat: -1)
        let last: SIMD3<Double> = Self.color(.tube, normal: normal, toViewer: normal, look: look, hue: 4.5, s: 0.3,
                                             beat: look.beatPeriod - 1)
        #expect(Self.difference(before, last) <= 1e-12, "beat −1 is beat 239")
    }

    // MARK: T-R03G1605-029 — table, encoding, digest, refusals, variety, palettes and governor

    @Test func tableHasFourTiersWithSharedValues() throws {
        let table: VaultLookTable = VaultLookTable.standard
        #expect(table.looks.count == 4, "four looks (the later qualityTiers declaration, research D14)")
        guard table.looks.count == 4 else { return }
        let first: VaultLook = table.looks[0]
        for tier in 0...3 {
            let look: VaultLook = table.looks[tier]
            #expect(look.tier == tier, "tiers in order")
            #expect(try Self.look(tier) == look, "look(tier:) returns tier \(tier)")
            #expect(look.light == first.light, "tier \(tier): one light")
            #expect(look.floorTint == first.floorTint && look.tileTint == first.tileTint
                    && look.filterAlbedo == first.filterAlbedo && look.warnTint == first.warnTint,
                    "tier \(tier): one set of colours")
            #expect(look.poolLevel == first.poolLevel && look.poolRadius == first.poolRadius
                    && look.poolFalloff == first.poolFalloff && look.solvedGain == first.solvedGain,
                    "tier \(tier): one set of pools")
            #expect(look.tubeCore == first.tubeCore && look.beaconCore == first.beaconCore
                    && look.starCore == first.starCore && look.pointerCore == first.pointerCore
                    && look.dimLevel == first.dimLevel, "tier \(tier): one set of cores")
            #expect(look.filmMin == first.filmMin && look.filmMax == first.filmMax
                    && look.filmIndex == first.filmIndex && look.pulseLength == first.pulseLength,
                    "tier \(tier): one film range and pulse length")
            #expect(look.backdrops == first.backdrops, "tier \(tier): one set of backdrops")
            #expect(look.beatPeriod == Self.beatPeriod)
            #expect(look.filmShare == Self.filmShares[tier], "tier \(tier): film share")
            #expect(look.pulseAmplitude == Self.pulseAmplitudes[tier], "tier \(tier): pulse amplitude")
            #expect(look.rhythmAmplitude == Self.rhythmAmplitudes[tier], "tier \(tier): rhythm")
            if tier < 3 {
                let glow: GlowSetting = try #require(look.glow, "tier \(tier): a glow")
                #expect(glow.threshold == Self.glowThreshold && glow.knee == Self.glowKnee)
                #expect(glow.intensity == Self.glowIntensities[tier])
                #expect(glow.radius == Self.glowRadii[tier] && glow.quality == Self.glowQualities[tier])
            } else {
                #expect(look.glow == nil && look.filmShare == 0 && look.pulseAmplitude == 0, "tier 3")
            }
            #expect(try Self.makeLook(Self.fields(of: look)) == look, "tier \(tier): the initialiser accepts it")
        }
        let light: LitLight = first.light
        #expect(Self.difference(light.keyLight, Self.key) <= 1e-12, "key light")
        #expect(light.keyIntensity == Self.keyIntensity)
        #expect(light.ambientSky == Self.ambientSky && light.ambientGround == Self.ambientGround)
        #expect(light.specularPower == Self.specularPower && light.specularIntensity == Self.specularIntensity)
        for index in 0..<min(first.backdrops.count, Self.backdropInners.count) {
            let gradient: RadialGradient = first.backdrops[index]
            #expect(gradient.inner == Self.backdropInners[index], "\(Self.paletteNames[index]) inner colour")
            #expect(gradient.outer == Self.backdropOuter && gradient.radius == Self.backdropRadius
                    && gradient.falloff == Self.backdropFalloff, "\(Self.paletteNames[index]) shape")
        }
        #expect(VaultShading.steel == Self.steel && VaultShading.frosted == Self.frosted
                && VaultShading.red == Self.red, "the twin's colours")
        #expect(VaultShading.cap == Self.cap && VaultShading.metalCap == Self.metalCap
                && VaultShading.floorCap == Self.floorCap && VaultShading.tileCap == Self.tileCap
                && VaultShading.glassCap == Self.glassCap, "the caps (never tuned)")
        #expect(VaultShading.glowThreshold == Self.glowThreshold && VaultShading.filmEdgePower == Self.filmEdgePower
                && VaultShading.rimPower == Self.rimPower && VaultShading.rimIntensity == Self.rimIntensity)
        #expect(VaultShading.albedo > 0 && VaultShading.albedo <= 1 && VaultShading.tubeAlbedo > 0
                && VaultShading.tubeAlbedo <= 1, "albedos in 0 … 1")
    }

    @Test func encodingHasSixLinesOfTheModelFieldCounts() throws {
        let table: VaultLookTable = VaultLookTable.standard
        let lines: [String] = table.lines()
        #expect(lines.count == 6, "header, constants and four tiers")
        guard lines.count == 6, table.looks.count == 4 else { return }
        for k in 0..<lines.count {
            #expect(lines[k].hasSuffix("\n"), "line \(k) ends in LF")
            let body: String = String(lines[k].dropLast())
            let fields: Int = body.split(separator: " ", omittingEmptySubsequences: false).count
            #expect(fields == Self.lineFields[k], "line \(k): \(fields) fields")
        }
        #expect(lines[0] == LookEncoding.line(["cv-look", "1"]))
        let constants: [LookConstant] = [
            .color(Self.steel), .color(Self.frosted), .color(Self.red), .scalar(VaultShading.albedo),
            .scalar(VaultShading.tubeAlbedo), .scalar(Self.cap), .scalar(Self.metalCap), .scalar(Self.floorCap),
            .scalar(Self.tileCap), .scalar(Self.glassCap), .scalar(Self.rimPower), .scalar(Self.rimIntensity),
            .scalar(Self.glowThreshold), .scalar(Self.filmEdgePower),
        ]
        #expect(VaultShading.constants == constants, "the constants in encoding order")
        #expect(lines[1] == LookEncoding.constantsLine(VaultShading.constants))
        for tier in 0...3 {
            #expect(lines[tier + 2] == Self.tierLine(table.looks[tier]), "tier \(tier) line rebuilt field by field")
        }
        #expect(table.encoded() == lines.joined(), "the lines, each ending in LF, in order")
        #expect(!table.encoded().contains("\r"), "LF only")
    }

    /// One tier's encoding line, rebuilt here field by field (research D9; model `cv_lines`).
    static func tierLine(_ look: VaultLook) -> String {
        var fields: [String] = [String(look.tier)]
        let light: LitLight = look.light
        fields.append(LookEncoding.vector(light.keyLight))
        fields.append(LookEncoding.number(light.keyIntensity))
        fields.append(LookEncoding.vector(light.ambientSky))
        fields.append(LookEncoding.vector(light.ambientGround))
        fields.append(LookEncoding.number(light.specularPower))
        fields.append(LookEncoding.number(light.specularIntensity))
        let numbers: [Double] = [
            look.floorTint, look.tileTint, look.filterAlbedo, look.warnTint, look.poolLevel, look.poolRadius,
            look.poolFalloff, look.solvedGain, look.tubeCore, look.beaconCore, look.starCore, look.pointerCore,
            look.dimLevel, look.filmMin, look.filmMax, look.filmIndex, look.filmShare, look.pulseLength,
            look.pulseAmplitude, look.rhythmAmplitude,
        ]
        for value in numbers { fields.append(LookEncoding.number(value)) }
        fields.append(String(look.beatPeriod))
        for gradient in look.backdrops {
            fields.append(LookEncoding.vector(gradient.inner))
            fields.append(LookEncoding.vector(gradient.outer))
            fields.append(LookEncoding.number(gradient.radius))
            fields.append(LookEncoding.number(gradient.falloff))
        }
        if let glow = look.glow {
            fields.append(LookEncoding.number(glow.threshold))
            fields.append(LookEncoding.number(glow.knee))
            fields.append(LookEncoding.number(glow.intensity))
            fields.append(String(glow.radius))
            fields.append(String(glow.quality))
        } else {
            fields.append("none")
        }
        return LookEncoding.line(fields)
    }

    @Test func lookDigestIsTheEncodingDigest() {
        let table: VaultLookTable = VaultLookTable.standard
        let digest: String = table.digest
        print("PROBE cv-look-digest \(digest)")
        // MODEL: look.py "look digest (proposed table)"; printed, not asserted (the probe may tune the table).
        print("PROBE look-digest-model \(Self.modelLookDigest)")
        #expect(Self.holdsDigest(digest), "64 lowercase hex characters")
        #expect(digest == StableHash.sha256Hex(Array(table.encoded().utf8)), "SHA-256 of encoded()")
        #expect(digest == LookEncoding.digest(table.lines()), "the shared encoding's digest of the lines")
        #expect(digest == VaultLookTable.standard.digest, "two reads agree")
    }

    @Test func invalidLooksAreRefusedWithTheirFields() throws {
        let standard: LookFields = Self.fields(of: try Self.look(0))
        var refused: Int = 0
        // 1. NaN key intensity: the shared light refuses it; mapped through `LitLight.refusal` it is "light.…".
        let nanKey: LookError? = Self.lightRefusal(keyIntensity: .nan)
        #expect(Self.isRange(nanKey, field: "light.keyIntensity", value: .nan), "\(String(describing: nanKey))")
        #expect(nanKey?.reasonCode == Self.reasonCode)
        if Self.isRange(nanKey, field: "light.keyIntensity", value: .nan) { refused += 1 }
        // 2. floorTint 1.1.
        var fields: LookFields = standard
        fields.floorTint = 1.1
        refused += Self.expectRefusal(fields, field: "floorTint", value: 1.1)
        // 3. poolRadius 0.05.
        fields = standard
        fields.poolRadius = 0.05
        refused += Self.expectRefusal(fields, field: "poolRadius", value: 0.05)
        // 4. solvedGain 4.5.
        fields = standard
        fields.solvedGain = 4.5
        refused += Self.expectRefusal(fields, field: "solvedGain", value: 4.5)
        // 5. filmMin 600 with filmMax 500: both in 100 … 800, refused by the order ("filmOrder").
        fields = standard
        fields.filmMin = 600
        fields.filmMax = 500
        let order: LookError? = Self.lookRefusal(fields)
        #expect(Self.isRange(order, field: "filmOrder"), "film order: \(String(describing: order))")
        #expect(order?.reasonCode == Self.reasonCode)
        if Self.isRange(order, field: "filmOrder") { refused += 1 }
        // 6. Pulse 0.5 with rhythm 0.31: the rhythm is outside 0 … 0.3; research D9 checks the rhythm's own range
        // before "amplitudeSum", so either name is the first failure of the pair (printed).
        fields = standard
        fields.pulseAmplitude = 0.5
        fields.rhythmAmplitude = 0.31
        let pair: LookError? = Self.lookRefusal(fields)
        let pairNamed: Bool = Self.isRange(pair, field: "rhythmAmplitude", value: 0.31)
            || Self.isRange(pair, field: "amplitudeSum")
        print("PROBE refusal pulse-rhythm \(String(describing: pair))")
        #expect(pairNamed, "pulse 0.5 with rhythm 0.31: \(String(describing: pair))")
        #expect(pair?.reasonCode == Self.reasonCode)
        if pairNamed { refused += 1 }
        fields.rhythmAmplitude = 0.3
        #expect(Self.lookRefusal(fields) == nil, "pulse 0.5 with rhythm 0.3 sums to the limit 0.8")
        // 7, 8. Beat periods 59 and 721.
        fields = standard
        fields.beatPeriod = 59
        refused += Self.expectRefusal(fields, field: "beatPeriod", value: 59)
        fields.beatPeriod = 721
        refused += Self.expectRefusal(fields, field: "beatPeriod", value: 721)
        // 9. A backdrop channel 0.06 on prism (the shared gradient takes it; the look's ≤ 0.05 rule refuses it).
        fields = standard
        if !fields.backdrops.isEmpty {
            let old: RadialGradient = fields.backdrops[0]
            fields.backdrops[0] = try RadialGradient(inner: SIMD3<Double>(0.06, old.inner.y, old.inner.z),
                                                     outer: old.outer, radius: old.radius, falloff: old.falloff)
        }
        refused += Self.expectRefusal(fields, field: "backdrop.prism.inner.r", value: 0.06)
        // 10. Glow intensity 1.6: the shared glow refuses it; mapped through `GlowSettingError.prefixed`.
        let intensity: LookError? = Self.glowRefusal(intensity: 1.6)
        #expect(intensity == .range(field: "glow.intensity", value: 1.6), "\(String(describing: intensity))")
        #expect(intensity?.reasonCode == Self.reasonCode)
        if intensity == .range(field: "glow.intensity", value: 1.6) { refused += 1 }
        // 11. Glow soft start 0.5 · (1 − 0.5) = 0.25, not above the cap 0.25.
        fields = standard
        fields.glow = try GlowSetting(threshold: 0.5, knee: 0.5, intensity: 1.0, radius: 8, quality: 0,
                                      softStartAbove: 0)
        refused += Self.expectRefusal(fields, field: "glow.softStart", value: 0.25)
        // 12. Tier 4, from the initialiser and from the table.
        fields = standard
        fields.tier = 4
        let tierFour: LookError? = Self.lookRefusal(fields)
        #expect(tierFour == .tier(4), "tier 4: \(String(describing: tierFour))")
        #expect(Self.tierRefusal(4) == .tier(4), "look(tier: 4) throws .tier(4)")
        #expect(Self.tierRefusal(-1) == .tier(-1), "look(tier: -1) throws .tier(-1)")
        #expect(Self.tierRefusal(4)?.reasonCode == Self.reasonCode)
        if tierFour == .tier(4) && Self.tierRefusal(4) == .tier(4) { refused += 1 }
        // 13. Variety glassSheen 1.2 (and the other two names).
        let sheen: LookError? = Self.varietyRefusal(glassSheen: 1.2, poolGlow: 1, tubePulse: 1)
        #expect(sheen == .range(field: "variety.glassSheen", value: 1.2), "\(String(describing: sheen))")
        #expect(sheen?.reasonCode == Self.reasonCode)
        if sheen == .range(field: "variety.glassSheen", value: 1.2) { refused += 1 }
        #expect(Self.varietyRefusal(glassSheen: 1, poolGlow: 1.3, tubePulse: 1)
                == .range(field: "variety.poolGlow", value: 1.3))
        #expect(Self.varietyRefusal(glassSheen: 1, poolGlow: 1, tubePulse: 0.8)
                == .range(field: "variety.tubePulse", value: 0.8))
        // A NaN in the look's own fields is refused as a range of that field.
        fields = standard
        fields.floorTint = .nan
        let nanTint: LookError? = Self.lookRefusal(fields)
        #expect(Self.isRange(nanTint, field: "floorTint", value: .nan), "\(String(describing: nanTint))")
        #expect(refused >= 13, "at least 13 invalid looks refused, each naming its field (\(refused))")
    }

    /// Expects `fields` to be refused with `.range(field:value:)` and "r3-g16.look"; 1 when it is.
    static func expectRefusal(_ fields: LookFields, field: String, value: Double) -> Int {
        let error: LookError? = lookRefusal(fields)
        let exact: Bool = isRange(error, field: field, value: value)
        #expect(exact, "\(field) \(value): got \(String(describing: error))")
        #expect(error?.reasonCode == reasonCode)
        return exact ? 1 : 0
    }

    @Test func standardPartsPassTheSharedChecksAgain() throws {
        let table: VaultLookTable = VaultLookTable.standard
        #expect(table.looks.count == 4)
        for look in table.looks {
            let light: LitLight = look.light
            let rebuilt: LitLight = try LitLight(keyLight: light.keyLight, keyIntensity: light.keyIntensity,
                                                 ambientSky: light.ambientSky, ambientGround: light.ambientGround,
                                                 specularPower: light.specularPower,
                                                 specularIntensity: light.specularIntensity)
            #expect(rebuilt == light, "tier \(look.tier): the shared light accepts the standard light")
            if let glow = look.glow {
                let again: GlowSetting = try GlowSetting(threshold: glow.threshold, knee: glow.knee,
                                                         intensity: glow.intensity, radius: glow.radius,
                                                         quality: glow.quality, softStartAbove: Self.cap)
                #expect(again == glow, "tier \(look.tier): soft start above 0.25 and intensity ≤ 1.5")
                #expect(glow.softStart > Self.cap && glow.intensity <= GlowSetting.intensityCap)
            }
            for (index, gradient) in look.backdrops.enumerated() {
                let name: String = index < Self.paletteNames.count ? Self.paletteNames[index] : "\(index)"
                let again: RadialGradient = try RadialGradient(inner: gradient.inner, outer: gradient.outer,
                                                               radius: gradient.radius, falloff: gradient.falloff)
                #expect(again == gradient, "tier \(look.tier) \(name): the shared gradient accepts it")
                let channel: (field: String, value: Double)? = gradient.firstChannel(above: 0.05,
                                                                                     prefix: "backdrop." + name)
                #expect(channel == nil, "tier \(look.tier) \(name): every channel ≤ 0.05")
            }
        }
    }

    @Test func curriculumVarietiesAreAcceptedAndBoundTheLook() throws {
        let entries: [Entry] = try Self.entries()
        #expect(entries.count == 100)
        let tierZero: VaultLook = try Self.look(0)
        var accepted: Int = 0
        for entry in entries {
            let sheen: Double = entry.variety["glassSheen"] ?? .nan
            let glow: Double = entry.variety["poolGlow"] ?? .nan
            let pulse: Double = entry.variety["tubePulse"] ?? .nan
            do throws(LookError) {
                let variety: Variety = try Self.makeVariety(glassSheen: sheen, poolGlow: glow, tubePulse: pulse)
                #expect(Variety(entry: entry) == variety, "\(entry.level.id): init(entry:) reads the entry")
                let film: Double = tierZero.filmShare(variety: variety)
                let length: Double = tierZero.pulseLength(variety: variety)
                #expect(Self.filmShareRange.contains(film), "\(entry.level.id): film share \(film)")
                #expect(Self.pulseLengthRange.contains(length), "\(entry.level.id): pulse length \(length)")
                #expect(tierZero.poolLevel(variety: variety) <= 1, "\(entry.level.id): pool level ≤ 1")
                accepted += 1
            } catch {
                Issue.record("\(entry.level.id): stored variety refused \(error)")
            }
        }
        #expect(accepted == 100, "every stored variety is accepted (\(accepted))")
        #expect(Variety(entry: nil) == .neutral, "no entry: neutral")
        #expect(Variety.neutral.glassSheen == 1 && Variety.neutral.poolGlow == 1 && Variety.neutral.tubePulse == 1)
        guard let model = entries.first else { return }
        let outOfRange: [String: Double] = ["glassSheen": 1.3, "poolGlow": 1, "tubePulse": 1]
        #expect(Variety(entry: Self.entry(model, variety: outOfRange)) == .neutral, "out of range: neutral")
        let missing: [String: Double] = ["glassSheen": 1, "poolGlow": 1]
        #expect(Variety(entry: Self.entry(model, variety: missing)) == .neutral, "a missing value: neutral")
        let capped: Variety = try Self.makeVariety(glassSheen: 1.15, poolGlow: 1, tubePulse: 1)
        var wide: LookFields = Self.fields(of: tierZero)
        wide.filmShare = 0.95
        let wideLook: VaultLook = try Self.makeLook(wide)
        #expect(wideLook.filmShare(variety: capped) == 1, "film share × glassSheen capped at 1")
    }

    /// `entry` with its variety values replaced (unchecked entry initialiser).
    static func entry(_ entry: Entry, variety: [String: Double]) -> Entry {
        Entry(index: entry.index, band: entry.band, world: entry.world, tier: entry.tier, slot: entry.slot,
              attempt: entry.attempt, authored: entry.authored, level: entry.level, target: entry.target,
              turns: entry.turns, moveCount: entry.moveCount, solutionCount: entry.solutionCount, work: entry.work,
              repairs: entry.repairs, contrast: entry.contrast, idea: entry.idea, note: entry.note,
              palette: entry.palette, variety: variety)
    }

    @Test func palettesMapTheirNames() {
        #expect(Palette.allCases.count == Self.paletteNames.count)
        for (index, palette) in Palette.allCases.enumerated() where index < Self.paletteNames.count {
            #expect(palette.rawValue == Self.paletteNames[index], "palette \(index) in encoding order")
            #expect(Palette(name: Self.paletteNames[index]) == palette)
        }
        #expect(Palette(name: "nebula") == .prism, "an unknown name gives prism")
        #expect(Palette(name: "") == .prism)
    }

    @Test func governorLevelsAreTiers() throws {
        let table: VaultLookTable = VaultLookTable.standard
        for level in 0...3 {
            let governor: FrameTimeGovernor = try table.governor(level: level, budget: 1.0 / 60.0)
            #expect(governor.levelCount == 4)
            #expect(governor.level == level)
            #expect(Self.tierRefusal(governor.level) == nil, "level \(level) is a tier")
        }
        var refused: Bool = false
        do {
            _ = try table.governor(level: 4, budget: 1.0 / 60.0)
        } catch {
            refused = true
        }
        #expect(refused, "governor level 4 is refused")
    }
}

/// The look-digest pin (tasks.md §RECORD rule): compares `VaultLookTable.standard.digest` with
/// `ColorVaultsLookTests.pinnedLookDigest` through the non-failing placeholder check.
@Suite struct ColorVaultsLookPinTests {
    /// Prints `PROBE cv-look-digest <hex>`, asserts 64 lowercase hex characters, and compares with the pin whenever
    /// the pin holds a digest; a pin that holds no digest must be the placeholder word (capital letters only), so a
    /// partial digest fails (model `MoireObservatoryReplayTests.replayDigestIsPinned`).
    @Test func lookDigestIsPinned() {
        let digest: String = VaultLookTable.standard.digest
        print("PROBE cv-look-digest \(digest)")
        #expect(ColorVaultsLookTests.holdsDigest(digest), "64 lowercase hex characters")
        let pinned: String = ColorVaultsLookTests.pinnedLookDigest
        if ColorVaultsLookTests.holdsDigest(pinned) {
            #expect(digest == pinned, "pinned look digest")
        } else {
            #expect(ColorVaultsLookTests.isPlaceholderWord(pinned), "the pin is a digest or the placeholder word")
        }
    }
}
