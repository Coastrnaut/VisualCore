// BesselFountainLookTests — feature R03-G07-05 T-R03G0705-008, 012, 014, 016 and 019 (agent D)
// (FR-R03G0705-001 … 006, 009, 010, 012; SC-R03G0705-002 … 004, 006, 007; spec US1 … US5 and edge cases;
// data-model.md; research D2 … D10; contracts/look.md; analyze A1, A3). Checked:
// - T-008, the CPU shading twin `FountainShading`: zero vectors give no NaN; over a 64 × 64 grid of normal and view
//   angles in the key light's plane (0 … π each), two (ramp, ripple) pairs and every tier, the linear luminance of
//   metal and unused tiles stays at or below `metalCap` and that of crownDim, lidClear, lidTouched, every bead class
//   and tileUsed at or below `cap` (0.25), and sampled encoded outputs lie in 0 … 1; a passed crown and rising water
//   at t = 1 (ripple gain 1) exceed the glow threshold 0.55 at a face-on normal while still water at t = 1 with the
//   tier's largest ripple gain stays below it (linear luminance, the probe's measure, plan §Implementation
//   decisions); a part facing away from the key light keeps its ambient term (> 0); the water rim is brighter than
//   its face-on centre; water is monotone in t at a fixed normal, view and ripple gain (US1 AC3); at lidSheen 0 a lid
//   equals the shared glass formula without the sheen term; the backdrop equals `RadialGradient.color(at:)`; the class
//   means over the probe's 64 normals keep SC-002's order, passed crown > rising sheet > beads > metal > backdrop
//   (analyze A1, `PROBE twin-order`).
// - T-012, the ramp and the part codes over the 200 curriculum scenes (100 levels × start and target settings; detail
//   row 0 for all and rows 0 … 3 for bf-001, bf-021, bf-041, bf-061 and bf-081; one `FountainSceneCache` per level):
//   the rim has no copy; the sheet's copy is `MeshHeightRamp.ramped(sheet, axis: (0, 1, 0), plane: 0, scale: reach)`
//   with reach = 1,024 · P · 2⁻¹², keeps positions, normals, indices and uv.y, has every t in 0 … 1, and at every
//   top-surface vertex over ring k (radius r_k within 1e-9 and y exactly y(h_k), the top row of the compiler's
//   profile; the underside lies 0.04 lower) carries `MeshHeightRamp.ramp(y(h_k), plane: 0, scale: reach)` with h_k
//   from `BesselFountainBasin.heights` (the core only), so the glow gain glowBase + glowSpan · t of every ring is the
//   gain of the core's height (SC-003); the crowns decode to runs c + 1 (scale 32), lids to slab runs s + 1 in
//   `lidSlabs` order, each emitter to 0 (stand), 1 … m (mode beads), m + 1 … m + |ℓ| (level beads) and the pump to
//   j + 1 (scale 16), every run length rebuilt here from the compiler's own shared calls and detail row, the codes
//   written as code ÷ scale and decoded by the shared `VertexCode.code(uvx:scale:)`; every coded vertex lies inside
//   its own crown sleeve, bead or tile (cross-check); `codedParts` agrees with the per-part calls and reports no
//   reason; a crowns, lids, emitter or pump mesh with one vertex removed throws `.codes(part:)` and `codedParts` then
//   names it and keeps its uv.x 0; the twin's ripple is the shared travelling wave and its crest moves outward from
//   beat b to b + 1 (US2 AC2) (`PROBE code-sweep`, `PROBE ripple-crest`).
// - T-014, states over the same 200 scenes: `FountainStateUniforms` crowns (17 floats), lids (8 floats, a slab is 1
//   exactly when a lid it covers is in `lidContacts`, analyze A3), rises, pumpUsed and per-slot modes and signs follow
//   `judge` and the setting, with padding 0; every target passes every crown, touches no lid and rises; some start
//   leaves a crown unpassed (counted) and the starts that touch a lid are counted (may be 0) (`PROBE states`); the
//   twin's crownDim stays ≤ 0.25 with no gain term and below the soft start 0.275, as does lidTouched.
// - T-016: every glowing tier's graph validates at 1,290 × 2,796 and 2,048 × 2,732 within the default quota; Reduce
//   Flashing halves the intensity and appends the flash limit; tier 3 has no graph and no travelling ripple (equal
//   along the radius at every beat, within 1 ± rhythm); over one beat period (480) the ripple gain changes per frame
//   by at most `TravellingWave.maxStep` at a fixed radius; the ring order of heights survives every beat wherever the
//   height glows of two rings differ by more than the ripple's own swing (pre-mortem; `PROBE ring-order`).
// - T-019: the look digest is pinned (`PROBE look-digest <hex>`; fails while the constant is "RECORD"); the
//   encoding's header and line count; the standard table holds the spec's input-schema values; `look(tier: 4)` is
//   refused; nine invalid settings are refused with their exact errors and "r3-g07.look"; the governor's levels are
//   tiers and a slow trace from tier 0 reaches tier 1 at frame 30.
// Explicit types, plain loops, no closure literals in arrays, no randomness, no time assertion, no rendering.
//
// API assumptions beyond contracts/look.md (each call of an assumed shape goes through one helper below, so a
// different spelling is a one-line change):
// - `FountainShading.linear(class:normal:toViewer:ramp:ripple:look:)` and `.color(…)` with the same labels return
//   SIMD3<Double>; `ripple` is the gain g (1 at the core); `FountainShading.ripple(radius:look:beat:)` takes the
//   normalised radius (the vertex's radius ÷ the basin's outer radius, research D6) and equals
//   `TravellingWave.gain(core: 1, wave: rippleAmplitude, length: rippleLength, rhythm: rhythmAmplitude, …)`.
// - `FountainShading` constants `cap`, `metalCap`, `frostedWhite`, `amber` (the lid amber), `glassAlbedo`,
//   `glassRimPower`, `glassRimIntensity`.
// - `FountainLookError` is Equatable with `reasonCode`; `.codes(part:)` names the part "<kind> <index>" (checked
//   leniently: the name contains the kind).
// - As Gradient Locksmith's look: `FountainLook.light(keyLight:keyIntensity:ambientSky:ambientGround:specularPower:
//   specularIntensity:)` maps the shared light's refusal to "light.<field>" and `FountainLook.glow(threshold:knee:
//   intensity:radius:quality:)` maps the shared glow's refusal to "glow.<field>".
// - `FountainStateUniforms` fields `crowns: [Float]`, `lids: [Float]`, `rises: Bool`, `pumpUsed: Int`, `modes: [Int]`,
//   `sign: [Int]` (per slot; longer arrays are padded with 0).
// - R03-G07-06 T-R03G0706-010 (lead): `highlight:` 0 (and every non-positive or non-finite gain) is bit-equal to the
//   R03-G07-05 path on every class, linear and encoded; a gain of 0.5 brightens every class by at least 0.05 linear
//   luminance (for a role colour of luminance ≥ 0.10), adds light within 15° of the class's role hue
//   (`FountainShading.highlightRole`) and stays within `SelectionHighlight.raisedCap` of a capped class's cap; an
//   uncapped class over white (a passed crown) shows its role at full saturation, visibly different once encoded
//   (`PROBE fountain-highlight-min-added`).
import BesselFountainCore
import Foundation
import Testing
import VisualCoreDiagnostics
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreParameters
import VisualCoreScenes
import VisualCoreShaderSource
import VisualCoreTestSupport
@testable import BesselFountainScene

/// The look tests of Bessel Fountain (R03-G07-05): shading twin, height ramp and part codes, states, glow and ripple,
/// digest, refusals and governor.
@Suite("BesselFountainLook")
struct BesselFountainLookTests {
    typealias LookError = FountainLookError
    typealias Level = BesselFountainLevel
    typealias Snapshot = FountainSceneSnapshot
    typealias Part = FountainScenePart
    typealias Entry = FountainCurriculumEntry
    typealias PartClass = FountainPartClass
    typealias SceneCompiler = BesselFountainSceneCompiler
    typealias Basin = BesselFountainBasin

    /// The look reason code of every refusal.
    static let reasonCode: String = "r3-g07.look"
    /// The pinned digest of `FountainLookTable.standard` (T-R03G0705-020 pins it after two agreeing host runs).
    static let pinnedDigest: String = "8c14a2efa9de5f3d7100907e6de65dbcbc08a2df03d7cdc59a0bc034d8c87cfe"
    /// Grid cells per axis of the twin sweep.
    static let gridSize: Int = 64
    /// The highest non-emissive cap and the glow's soft start (0.55 · (1 − 0.5)).
    static let highestCap: Double = 0.25
    static let glowThreshold: Double = 0.55
    static let glowSoftStart: Double = 0.275
    /// The comparison tolerance of the twin against its formulas.
    static let twinTolerance: Double = 1e-12
    /// Positions: 1e-9 world units.
    static let tolerance: Double = 1e-9
    /// The world height of one table unit: 2⁻¹².
    static let heightUnit: Double = 0.000244140625
    /// The twelve twin classes (data-model.md §FountainPartClass).
    static let allClasses: [PartClass] = [.water, .waterRising, .metal, .crownPassed, .crownDim, .lidClear,
                                          .lidTouched, .modeBead, .beadPositive, .beadNegative, .tileUsed,
                                          .tileUnused]
    /// The capped classes (every class but the water and the passed crown).
    static let cappedClasses: [PartClass] = [.metal, .crownDim, .lidClear, .lidTouched, .modeBead, .beadPositive,
                                             .beadNegative, .tileUsed, .tileUnused]
    /// The code scales (research D3) and the uniform lengths (research D4).
    static let crownScale: Int = 32
    static let pieceScale: Int = 16
    static let crownSlots: Int = 17
    static let lidSlots: Int = 8
    /// The catalog indices of the still levels bf-001, bf-021, bf-041, bf-061 and bf-081.
    static let stillIndices: [Int] = [0, 20, 40, 60, 80]
    /// The lid sheen, ripple amplitude and rhythm of tiers 0 … 3 (spec input schema).
    static let lidSheens: [Double] = [0.40, 0.40, 0.25, 0]
    static let rippleAmplitudes: [Double] = [0.25, 0.25, 0.15, 0]
    static let rhythmAmplitudes: [Double] = [0.10, 0.10, 0.08, 0.08]
    /// The glow intensities, radii and qualities of tiers 0 … 2.
    static let glowIntensities: [Double] = [1.0, 0.9, 0.8]
    static let glowRadii: [Int] = [8, 6, 4]
    static let glowQualities: [Int] = [0, 0, 1]
    /// The standard water tint and backdrop (spec input schema, research D8).
    static let waterTint: SIMD3<Double> = SIMD3<Double>(0.20, 0.65, 0.95)
    static let backdropInner: SIMD3<Double> = SIMD3<Double>(0.010, 0.030, 0.040)
    static let backdropOuter: SIMD3<Double> = SIMD3<Double>(0.002, 0.005, 0.008)
    static let backdropRadius: Double = 1
    static let backdropFalloff: Double = 1.5
    /// The probe's fixed view (from above and in front), unnormalised.
    static let probeView: SIMD3<Double> = SIMD3<Double>(0, 0.6, 0.8)

    // MARK: Helpers — colour

    /// The twin's linear colour before the fit and encode (the only call of `FountainShading.linear`).
    static func linear(_ partClass: PartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>, look: FountainLook,
                       ramp: Double = 0, ripple: Double = 1, highlight: Double? = nil) -> SIMD3<Double> {
        guard let highlight else {
            return FountainShading.linear(class: partClass, normal: normal, toViewer: toViewer, ramp: ramp,
                                          ripple: ripple, look: look)
        }
        return FountainShading.linear(class: partClass, normal: normal, toViewer: toViewer, ramp: ramp,
                                      ripple: ripple, look: look, highlight: highlight)
    }

    /// The twin's sRGB colour (the only call of `FountainShading.color`).
    static func color(_ partClass: PartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>, look: FountainLook,
                      ramp: Double = 0, ripple: Double = 1, highlight: Double? = nil) -> SIMD3<Double> {
        guard let highlight else {
            return FountainShading.color(class: partClass, normal: normal, toViewer: toViewer, ramp: ramp,
                                         ripple: ripple, look: look)
        }
        return FountainShading.color(class: partClass, normal: normal, toViewer: toViewer, ramp: ramp,
                                     ripple: ripple, look: look, highlight: highlight)
    }

    /// The twin's ripple gain at normalised radius `position` and `beat` (the only call of `FountainShading.ripple`).
    static func ripple(_ position: Double, look: FountainLook, beat: Int) -> Double {
        FountainShading.ripple(radius: position, look: look, beat: beat)
    }

    /// The shared travelling-wave gain the ripple must equal (core 1).
    static func sharedRipple(_ position: Double, look: FountainLook, beat: Int) -> Double {
        TravellingWave.gain(core: 1, wave: look.rippleAmplitude, length: look.rippleLength,
                            rhythm: look.rhythmAmplitude, position: position, beat: beat, period: look.beatPeriod)
    }

    /// The shared per-frame bound of the ripple gain (core 1).
    static func sharedBound(_ look: FountainLook) -> Double {
        TravellingWave.maxStep(core: 1, wave: look.rippleAmplitude, length: look.rippleLength,
                               rhythm: look.rhythmAmplitude, period: look.beatPeriod)
    }

    /// The largest ripple gain of `look`: 1 + ripple + rhythm.
    static func largestRipple(_ look: FountainLook) -> Double {
        1 + look.rippleAmplitude + look.rhythmAmplitude
    }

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

    /// A unit vector perpendicular to `l`, so that `l` and it span the light's plane.
    static func perpendicular(to l: SIMD3<Double>) -> SIMD3<Double> {
        LightPlane.perpendicular(to: l, zeroBelow: LitShading.zeroLengthSquared)
    }

    /// The angle of grid index `i`: π · i / 63.
    static func gridAngle(_ i: Int) -> Double {
        LightPlane.gridAngle(i, span: Double.pi, count: gridSize)
    }

    /// The look of `tier` from the standard table.
    static func look(_ tier: Int) throws(LookError) -> FountainLook {
        try FountainLookTable.standard.look(tier: tier)
    }

    /// The linear luminance cap of a capped class; nil for the water and the passed crown.
    static func cap(of partClass: PartClass) -> Double? {
        switch partClass {
        case .metal, .tileUnused: return FountainShading.metalCap
        case .crownDim: return FountainShading.dimCap
        case .lidClear, .lidTouched: return FountainShading.glassCap
        case .modeBead, .beadPositive, .beadNegative: return FountainShading.beadCap
        case .tileUsed: return FountainShading.tileCap
        case .water, .waterRising, .crownPassed: return nil
        }
    }

    /// The lid formula of research D2 without the sheen term, from the shared functions (the only use of the twin's
    /// glass constants).
    static func lidWithoutSheen(normal: SIMD3<Double>, toViewer: SIMD3<Double>, look: FountainLook,
                                touched: Bool) -> SIMD3<Double> {
        let base: SIMD3<Double> = LitShading.base(normal: normal, toViewer: toViewer, light: look.light)
        let spec: SIMD3<Double> = SIMD3<Double>(repeating: LitShading.specular(normal: normal, toViewer: toViewer,
                                                                               light: look.light))
        let white: SIMD3<Double> = FountainShading.frostedWhite
        let tint: SIMD3<Double> = touched
            ? GlassShading.tint(white: white, colour: FountainShading.lidAmber, share: look.lidTint) : white
        let glass: SIMD3<Double> = GlassShading.colour(tint: tint, albedo: FountainShading.glassAlbedo, lit: base,
                                                       specular: spec, normal: normal, toViewer: toViewer,
                                                       rimPower: look.waterRimPower,
                                                       rimIntensity: look.waterRimIntensity,
                                                       thicknessNm: 420, filmIndex: 1.45, filmStrength: 0,
                                                       edgePower: 8)
        return LitShading.capLuminance(glass, cap: FountainShading.glassCap)
    }

    /// The probe's 64 unit normals of the hemisphere facing `probeView` (8 polar × 8 azimuth rings, T-002).
    static let probeNormals: [SIMD3<Double>] = buildProbeNormals()

    /// Builds `probeNormals`: local +z rotated about x onto (0, 0.6, 0.8).
    static func buildProbeNormals() -> [SIMD3<Double>] {
        var result: [SIMD3<Double>] = []
        for i in 0..<8 {
            let polar: Double = (Double(i) + 0.5) / 8 * Double.pi / 2
            for j in 0..<8 {
                let azimuth: Double = Double(j) / 8 * 2 * Double.pi
                let local: SIMD3<Double> = SIMD3<Double>(sin(polar) * cos(azimuth), sin(polar) * sin(azimuth),
                                                         cos(polar))
                result.append(SIMD3<Double>(local.x, 0.8 * local.y + 0.6 * local.z, -0.6 * local.y + 0.8 * local.z))
            }
        }
        return result
    }

    /// The mean linear luminance of `partClass` over the probe normals at `ramp` and `ripple`.
    static func probeMean(_ partClass: PartClass, look: FountainLook, ramp: Double = 0, ripple: Double = 1) -> Double {
        var sum: Double = 0
        for normal in probeNormals {
            sum += luminance(linear(partClass, normal: normal, toViewer: probeView, look: look, ramp: ramp,
                                    ripple: ripple))
        }
        return sum / Double(probeNormals.count)
    }

    // MARK: Helpers — refusals

    /// The standard light of research D8 with an optional key intensity.
    static func light(keyIntensity: Double = 0.9) throws(LitShadingError) -> LitLight {
        try LitLight(keyLight: normalized(SIMD3<Double>(0.35, -0.45, 0.82)), keyIntensity: keyIntensity,
                     ambientSky: SIMD3<Double>(0.10, 0.11, 0.14), ambientGround: SIMD3<Double>(0.03, 0.03, 0.04),
                     specularPower: 48, specularIntensity: 0.35)
    }

    /// The standard backdrop built directly with the shared type (its own range is 0 … 1 per channel).
    static func gradient(inner: SIMD3<Double> = backdropInner) throws(RadialGradientError) -> RadialGradient {
        try RadialGradient(inner: inner, outer: backdropOuter, radius: backdropRadius, falloff: backdropFalloff)
    }

    /// The tier-0 glow built directly with the shared type, soft start above the highest cap.
    static func standardGlow() throws(GlowSettingError) -> GlowSetting {
        try GlowSetting(threshold: 0.55, knee: 0.5, intensity: 1.0, radius: 8, quality: 0, softStartAbove: highestCap)
    }

    /// The tier-0 look of the spec's input schema with fields changed (the only call of the look initializer).
    static func makeLook(tier: Int = 0, light: LitLight, waterRimPower: Double = 2.5, risingGain: Double = 2.5,
                         lidSheen: Double = 0.40, beadCore: Double = 0.15, rippleAmplitude: Double = 0.25,
                         rhythmAmplitude: Double = 0.10, beatPeriod: Int = 480, backdrop: RadialGradient,
                         glow: GlowSetting?) throws(LookError) -> FountainLook {
        try FountainLook(tier: tier, light: light, waterTint: waterTint, waterRimPower: waterRimPower,
                         waterRimIntensity: 0.35, glowBase: 0.10, glowSpan: 0.30, risingGain: risingGain,
                         crownCore: 1.4, lidTint: 0.8, lidSheen: lidSheen, beadCore: beadCore, pumpCore: 0.15,
                         rippleLength: 0.30, rippleAmplitude: rippleAmplitude, rhythmAmplitude: rhythmAmplitude,
                         beatPeriod: beatPeriod, backdrop: backdrop, glow: glow)
    }

    /// The refusal of `makeLook` with the given changes, or nil when it succeeds.
    static func lookRefusal(tier: Int = 0, light: LitLight, waterRimPower: Double = 2.5, risingGain: Double = 2.5,
                            beadCore: Double = 0.15, rippleAmplitude: Double = 0.25, rhythmAmplitude: Double = 0.10,
                            beatPeriod: Int = 480, backdrop: RadialGradient, glow: GlowSetting?) -> LookError? {
        do throws(LookError) {
            _ = try makeLook(tier: tier, light: light, waterRimPower: waterRimPower, risingGain: risingGain,
                             beadCore: beadCore, rippleAmplitude: rippleAmplitude, rhythmAmplitude: rhythmAmplitude,
                             beatPeriod: beatPeriod, backdrop: backdrop, glow: glow)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of `FountainLook.glow`, or nil when it succeeds (the only call of `FountainLook.glow`).
    static func glowRefusal(threshold: Double = 0.55, knee: Double = 0.5, intensity: Double = 1.0, radius: Int = 8,
                            quality: Int = 0) -> LookError? {
        do throws(LookError) {
            _ = try FountainLook.glow(threshold: threshold, knee: knee, intensity: intensity, radius: radius,
                                      quality: quality)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of `FountainLook.light` with `keyIntensity`, or nil (the only call of `FountainLook.light`).
    static func lightRefusal(keyIntensity: Double) -> LookError? {
        do throws(LookError) {
            _ = try FountainLook.light(keyLight: SIMD3<Double>(0.35, -0.45, 0.82), keyIntensity: keyIntensity,
                                       ambientSky: SIMD3<Double>(0.10, 0.11, 0.14),
                                       ambientGround: SIMD3<Double>(0.03, 0.03, 0.04), specularPower: 48,
                                       specularIntensity: 0.35)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of `FountainLookTable.standard.look(tier:)`, or nil when it succeeds.
    static func tierRefusal(_ tier: Int) -> LookError? {
        do throws(LookError) {
            _ = try FountainLookTable.standard.look(tier: tier)
            return nil
        } catch {
            return error
        }
    }

    // MARK: Helpers — catalog, shapes and codes

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<FountainCurriculum, FountainCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
    static func loadCatalog() -> Result<FountainCurriculum, FountainCurriculumError> {
        do {
            return .success(try FountainCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The bundled curriculum, or its load error.
    static func catalog() throws -> FountainCurriculum {
        try loaded.get()
    }

    /// The detail row `row`, or row 0 when it is missing.
    static func detail(_ row: Int) -> FountainSceneDetail {
        let table: [FountainSceneDetail] = FountainSceneDetail.table
        return row >= 0 && row < table.count ? table[row] : table[0]
    }

    /// The level's reach computed here: the world height of 1,024 · P units.
    static func reach(_ level: Level) -> Double {
        Double(1_024 * level.pump) * heightUnit
    }

    /// The ripple position of ring `ring`: its radius ÷ the basin's outer radius r_R + 0.25 (research D6).
    static func ringPosition(_ ring: Int, level: Level) -> Double {
        SceneCompiler.ringRadius(ring) / (SceneCompiler.ringRadius(level.rings) + SceneCompiler.rimOuter)
    }

    /// The coded copy of `part` (the only call of `FountainPartCodes.coded`).
    static func coded(_ part: Part, _ level: Level, _ setting: FountainSetting,
                      _ detail: FountainSceneDetail) throws(LookError) -> Mesh? {
        try FountainPartCodes.coded(part, level: level, setting: setting, detail: detail)
    }

    /// The code of a written uv.x at `scale` (the only call of `VertexCode.code`).
    static func code(_ uvx: Double, scale: Int) -> Int {
        VertexCode.code(uvx: uvx, scale: scale)
    }

    /// The uniforms of `level` at `setting` (the only call of `FountainStateUniforms.init`).
    static func uniforms(_ level: Level, _ setting: FountainSetting) -> FountainStateUniforms {
        FountainStateUniforms(level: level, setting: setting)
    }

    /// One run of equal codes: `count` vertices with code `code`.
    struct Run: Sendable {
        let count: Int
        let code: Int
    }

    /// The vertex count of a band built with the compiler's call (−1 when it does not build).
    static func bandCount(inner: Double, outer: Double, bottom: Double, top: Double, segments: Int) -> Int {
        guard let mesh = try? Mesh.band(inner: inner, outer: outer, bottom: bottom, top: top,
                                        segments: segments) else { return -1 }
        return mesh.positions.count
    }

    /// One bead sphere's vertex count at `detail` (−1 when it does not build).
    static func sphereCount(_ detail: FountainSceneDetail) -> Int {
        guard let mesh = try? Mesh.sphere(centre: Vec3(0, 0, 0), radius: SceneCompiler.beadRadius,
                                          segments: detail.sphereSegments) else { return -1 }
        return mesh.positions.count
    }

    /// One negative level disc's vertex count at `detail`.
    static func discCount(_ detail: FountainSceneDetail) -> Int {
        bandCount(inner: 0, outer: SceneCompiler.discRadius, bottom: -SceneCompiler.discHalfHeight,
                  top: SceneCompiler.discHalfHeight, segments: detail.revolutionSegments)
    }

    /// The inner radius of crown `crown`'s sleeve (0 for the ring-0 column).
    static func sleeveInner(_ crown: FountainCrown) -> Double {
        crown.ring == 0 ? 0 : SceneCompiler.ringRadius(crown.ring) - SceneCompiler.sleeveHalfWidth
    }

    /// The crowns part's runs: one sleeve (or column) per crown in level order, code c + 1.
    static func crownRuns(_ level: Level, detail: FountainSceneDetail) -> [Run] {
        var runs: [Run] = []
        for (index, crown) in level.crowns.enumerated() {
            let count: Int = bandCount(inner: sleeveInner(crown),
                                       outer: SceneCompiler.ringRadius(crown.ring) + SceneCompiler.sleeveHalfWidth,
                                       bottom: SceneCompiler.worldHeight(crown.low) - SceneCompiler.sleeveMargin,
                                       top: SceneCompiler.worldHeight(crown.high) + SceneCompiler.sleeveMargin,
                                       segments: detail.revolutionSegments)
            runs.append(Run(count: count, code: index + 1))
        }
        return runs
    }

    /// The lids part's runs: one slab per `lidSlabs` entry in order, code s + 1.
    static func slabRuns(_ level: Level, detail: FountainSceneDetail) -> [Run] {
        var runs: [Run] = []
        for (index, slab) in SceneCompiler.lidSlabs(level.lids).enumerated() {
            let inner: Double = slab.first == 0 ? 0 : SceneCompiler.ringRadius(slab.first) - SceneCompiler.slabMargin
            let bottom: Double = SceneCompiler.worldHeight(slab.ceiling)
            let outer: Double = SceneCompiler.ringRadius(slab.last) + SceneCompiler.slabMargin
            let top: Double = bottom + SceneCompiler.slabThickness
            let count: Int = bandCount(inner: inner, outer: outer, bottom: bottom, top: top,
                                       segments: detail.revolutionSegments)
            runs.append(Run(count: count, code: index + 1))
        }
        return runs
    }

    /// Emitter `slot`'s runs for `term`: the stand (code 0), m mode beads (1 … m), |ℓ| level beads (m + 1 …).
    static func emitterRuns(_ level: Level, slot: Int, term: DrumTerm, detail: FountainSceneDetail) -> [Run] {
        let stand: Int = (try? SceneCompiler.standMesh(level, slot: slot, detail: detail))?.positions.count ?? -1
        var runs: [Run] = [Run(count: stand, code: 0)]
        let modes: Int = max(term.mode, 0)
        if modes > 0 {
            for bead in 0..<modes { runs.append(Run(count: sphereCount(detail), code: bead + 1)) }
        }
        if term.level != 0 {
            let count: Int = term.level > 0 ? sphereCount(detail) : discCount(detail)
            for bead in 1...abs(term.level) { runs.append(Run(count: count, code: modes + bead)) }
        }
        return runs
    }

    /// The pump part's runs: P bevelled tiles in order, the first `used` tall, code j + 1.
    static func pumpRuns(pump: Int, used: Int, detail: FountainSceneDetail) -> [Run] {
        var runs: [Run] = []
        for tile in 0..<max(pump, 0) {
            let height: Double = tile < used ? SceneCompiler.usedTileHeight : SceneCompiler.unusedTileHeight
            let size: Vec3 = Vec3(SceneCompiler.tileSize, height, SceneCompiler.tileSize)
            let count: Int = (try? Mesh.bevelledBox(size: size, radius: SceneCompiler.bevelRadius,
                                                    segments: detail.bevelSegments))?.positions.count ?? -1
            runs.append(Run(count: count, code: tile + 1))
        }
        return runs
    }

    /// The part of `kind` and `index` in `parts`, or nil.
    static func part(_ parts: [Part], _ kind: FountainPartKind, _ index: Int) -> Part? {
        for candidate in parts where candidate.kind == kind && candidate.index == index { return candidate }
        return nil
    }

    /// `snapshot` with `replacement` in place of the part of the same kind and index.
    static func replacing(_ snapshot: Snapshot, with replacement: Part) -> Snapshot {
        var parts: [Part] = []
        for candidate in snapshot.parts {
            if candidate.kind == replacement.kind && candidate.index == replacement.index {
                parts.append(replacement)
            } else {
                parts.append(candidate)
            }
        }
        return Snapshot(levelFingerprint: snapshot.levelFingerprint, setting: snapshot.setting, tier: snapshot.tier,
                        detailTier: snapshot.detailTier, parts: parts, heights: snapshot.heights,
                        crowns: snapshot.crowns, lids: snapshot.lids, pump: snapshot.pump,
                        pumpUsed: snapshot.pumpUsed, vertexCount: snapshot.vertexCount,
                        drawCalls: snapshot.drawCalls, boundsCentre: snapshot.boundsCentre,
                        boundsRadius: snapshot.boundsRadius, slotKinds: snapshot.slotKinds)
    }

    /// `mesh` without its last vertex and every triangle that used it.
    static func droppingLastVertex(_ mesh: Mesh) -> Mesh {
        var short: Mesh = mesh
        short.positions.removeLast()
        short.normals.removeLast()
        short.uvs.removeLast()
        let limit: UInt32 = UInt32(short.positions.count)
        var indices: [UInt32] = []
        var t: Int = 0
        while t + 2 < mesh.indices.count {
            let a: UInt32 = mesh.indices[t]
            let b: UInt32 = mesh.indices[t + 1]
            let c: UInt32 = mesh.indices[t + 2]
            if a < limit && b < limit && c < limit { indices += [a, b, c] }
            t += 3
        }
        short.indices = indices
        return short
    }

    /// True when `error` is `.codes(part:)` naming a part of `kind`.
    static func isCodes(_ error: LookError?, kind: String) -> Bool {
        if case .codes(part: let found)? = error { return found.contains(kind) }
        return false
    }

    /// The horizontal distance of `p` from the vertical axis through `centre`.
    static func horizontal(_ p: Vec3, from centre: Vec3) -> Double {
        let dx: Double = p.x - centre.x
        let dz: Double = p.z - centre.z
        return (dx * dx + dz * dz).squareRoot()
    }

    /// The distance of `p` from `centre`.
    static func distance(_ p: Vec3, _ centre: Vec3) -> Double {
        let dx: Double = p.x - centre.x
        let dy: Double = p.y - centre.y
        let dz: Double = p.z - centre.z
        return (dx * dx + dy * dy + dz * dz).squareRoot()
    }

    // MARK: Helpers — the 200-scene sweep

    /// What one (level, setting) of the sweep showed over its detail rows, without its meshes.
    struct SweepRecord: Sendable {
        /// "<id> <start|target>".
        let label: String
        let isTarget: Bool
        /// The compile error, or nil.
        let failure: String?
        /// The first ramp and code problems found (at most 8), empty when the scene is correct.
        let problems: [String]
        /// The first state problems found (at most 8), empty when the states are correct.
        let stateProblems: [String]
        /// Snapshots, coded vertices and ring ramp checks.
        let snapshots: Int
        let vertices: Int
        let ringChecks: Int
        /// Unpassed crowns, touched slabs and whether the fountain rises.
        let unpassed: Int
        let touchedSlabs: Int
        let rises: Bool
    }

    /// The sweep's results, written by index from the worker threads under a lock.
    final class SweepBox: @unchecked Sendable {
        private let lock: NSLock = NSLock()
        private var slots: [SweepRecord?]
        init(count: Int) { slots = [SweepRecord?](repeating: nil, count: count) }
        func set(_ index: Int, _ record: SweepRecord) {
            lock.lock()
            slots[index] = record
            lock.unlock()
        }
        func all() -> [SweepRecord] {
            lock.lock()
            defer { lock.unlock() }
            var result: [SweepRecord] = []
            for slot in slots { if let record = slot { result.append(record) } }
            return result
        }
    }

    /// The 200 scenes (catalog order; start then target), checked once per process in parallel.
    static let sweep: [SweepRecord] = buildSweep()

    /// Checks the 200 scenes, one job per level (one `FountainSceneCache`, one compile per scene and row).
    static func buildSweep() -> [SweepRecord] {
        guard let curriculum = try? loaded.get() else { return [] }
        let entries: [Entry] = curriculum.entries
        let box: SweepBox = SweepBox(count: entries.count * 2)
        DispatchQueue.concurrentPerform(iterations: entries.count) { (index: Int) in
            let entry: Entry = entries[index]
            var cache: FountainSceneCache = FountainSceneCache(level: entry.level)
            let rows: [Int] = stillIndices.contains(index) ? [0, 1, 2, 3] : [0]
            let settings: [FountainSetting] = [entry.level.startSetting, entry.target]
            let names: [String] = ["start", "target"]
            for offset in 0..<2 {
                box.set(index * 2 + offset, sweepRecord(entry.level, name: names[offset], setting: settings[offset],
                                                        rows: rows, cache: &cache))
            }
        }
        return box.all()
    }

    /// Mutable counters of one sweep record.
    struct Tally {
        var problems: [String] = []
        var stateProblems: [String] = []
        var snapshots: Int = 0
        var vertices: Int = 0
        var ringChecks: Int = 0

        mutating func note(_ text: String) {
            if problems.count < 8 { problems.append(text) }
        }

        mutating func noteState(_ text: String) {
            if stateProblems.count < 8 { stateProblems.append(text) }
        }
    }

    /// One (level, setting) at each detail row of `rows`: the ramp, the part codes and `codedParts`; at the first row
    /// the state uniforms.
    static func sweepRecord(_ level: Level, name: String, setting: FountainSetting, rows: [Int],
                            cache: inout FountainSceneCache) -> SweepRecord {
        let label: String = "\(level.id) \(name)"
        let isTarget: Bool = name == "target"
        var tally: Tally = Tally()
        var state: (unpassed: Int, touched: Int, rises: Bool) = (unpassed: 0, touched: 0, rises: false)
        let heights: [Int] = Basin.heights(level, setting: setting)
        for row in rows {
            let snapshot: Snapshot
            do {
                snapshot = try cache.snapshot(setting: setting, tier: row)
            } catch {
                return SweepRecord(label: label, isTarget: isTarget, failure: "compile tier \(row): \(error)",
                                   problems: [], stateProblems: [], snapshots: 0, vertices: 0, ringChecks: 0,
                                   unpassed: 0, touchedSlabs: 0, rises: false)
            }
            tally.snapshots += 1
            let rowLabel: String = "\(label) tier \(row) row \(snapshot.detailTier)"
            let shape: FountainSceneDetail = detail(snapshot.detailTier)
            for original in snapshot.parts {
                let partName: String = "\(rowLabel) \(original.kind.rawValue) \(original.index)"
                checkPart(original, level: level, setting: setting, heights: heights, snapshot: snapshot,
                          detail: shape, name: partName, tally: &tally)
            }
            checkCodedParts(snapshot, level: level, setting: setting, detail: shape, label: rowLabel, tally: &tally)
            if row == rows[0] {
                state = checkUniforms(snapshot, level: level, setting: setting, label: rowLabel, tally: &tally)
            }
        }
        return SweepRecord(label: label, isTarget: isTarget, failure: nil, problems: tally.problems,
                           stateProblems: tally.stateProblems, snapshots: tally.snapshots, vertices: tally.vertices,
                           ringChecks: tally.ringChecks, unpassed: state.unpassed, touchedSlabs: state.touched,
                           rises: state.rises)
    }

    /// Dispatches one part to its check.
    static func checkPart(_ original: Part, level: Level, setting: FountainSetting, heights: [Int],
                          snapshot: Snapshot, detail: FountainSceneDetail, name: String, tally: inout Tally) {
        switch original.kind {
        case .basin:
            do throws(LookError) {
                if try coded(original, level, setting, detail) != nil { tally.note("\(name): the rim got a copy") }
            } catch {
                tally.note("\(name): refused: \(error)")
            }
        case .fountain:
            checkSheet(original, level: level, setting: setting, heights: heights, detail: detail, name: name,
                       tally: &tally)
        case .crowns:
            let runs: [Run] = crownRuns(level, detail: detail)
            if let copy = checkRuns(original, level: level, setting: setting, detail: detail, runs: runs,
                                    scale: crownScale, name: name, tally: &tally) {
                checkCrownPlaces(copy, level: level, runs: runs, name: name, tally: &tally)
            }
        case .lids:
            _ = checkRuns(original, level: level, setting: setting, detail: detail,
                          runs: slabRuns(level, detail: detail), scale: pieceScale, name: name, tally: &tally)
        case .emitter:
            guard original.index >= 0, original.index < setting.slots.count else {
                tally.note("\(name): no slot \(original.index)")
                return
            }
            let term: DrumTerm = setting.slots[original.index]
            let runs: [Run] = emitterRuns(level, slot: original.index, term: term, detail: detail)
            if let copy = checkRuns(original, level: level, setting: setting, detail: detail, runs: runs,
                                    scale: pieceScale, name: name, tally: &tally) {
                checkBeadPlaces(copy, level: level, slot: original.index, term: term, runs: runs, name: name,
                                tally: &tally)
            }
        case .pump:
            let runs: [Run] = pumpRuns(pump: level.pump, used: snapshot.pumpUsed, detail: detail)
            if let copy = checkRuns(original, level: level, setting: setting, detail: detail, runs: runs,
                                    scale: pieceScale, name: name, tally: &tally) {
                checkTilePlaces(copy, pump: level.pump, runs: runs, name: name, tally: &tally)
            }
        }
    }

    /// The sheet's copy: the shared ramp over the level's reach, geometry and uv.y kept, t in 0 … 1, and at the
    /// top-surface vertices over every ring the ramp of the core's height.
    static func checkSheet(_ original: Part, level: Level, setting: FountainSetting, heights: [Int],
                           detail: FountainSceneDetail, name: String, tally: inout Tally) {
        let contractReach: Double = FountainPartCodes.reach(level: level)
        let reachHere: Double = reach(level)
        if contractReach != reachHere { tally.note("\(name): reach \(contractReach), expected \(reachHere)") }
        let copy: Mesh?
        do throws(LookError) {
            copy = try coded(original, level, setting, detail)
        } catch {
            tally.note("\(name): refused: \(error)")
            return
        }
        guard let c = copy else {
            tally.note("\(name): the sheet has no ramped copy")
            return
        }
        let a: Mesh = original.mesh
        let expected: Mesh = MeshHeightRamp.ramped(a, axis: Vec3(0, 1, 0), plane: 0, scale: reachHere)
        if c.positions != a.positions || c.normals != a.normals || c.indices != a.indices {
            tally.note("\(name): positions, normals or indices changed")
            return
        }
        if c.uvs.count != a.uvs.count {
            tally.note("\(name): \(c.uvs.count) uvs for \(a.uvs.count)")
            return
        }
        if c != expected { tally.note("\(name): the copy is not MeshHeightRamp.ramped over the reach") }
        for v in 0..<c.uvs.count {
            let t: Double = c.uvs[v].x
            if !(t >= 0 && t <= 1) { tally.note("\(name) vertex \(v): t \(t) outside 0 … 1") }
            if c.uvs[v].y != a.uvs[v].y { tally.note("\(name) vertex \(v): uv.y changed") }
        }
        if heights.count != level.rings + 1 {
            tally.note("\(name): \(heights.count) core heights for R = \(level.rings)")
            return
        }
        for ring in 0...level.rings {
            let y: Double = SceneCompiler.worldHeight(heights[ring])
            let radius: Double = SceneCompiler.ringRadius(ring)
            let want: Double = MeshHeightRamp.ramp(y, plane: 0, scale: reachHere)
            let inline: Double = (min(max(y / reachHere, -1), 1) + 1) / 2
            if abs(want - inline) > 1e-15 { tally.note("\(name) ring \(ring): shared ramp \(want) ≠ rule \(inline)") }
            var found: Int = 0
            for v in 0..<c.positions.count {
                let p: Vec3 = c.positions[v]
                if p.y != y || abs(horizontal(p, from: Vec3(0, 0, 0)) - radius) > tolerance { continue }
                found += 1
                if c.uvs[v].x != want {
                    tally.note("\(name) ring \(ring) vertex \(v): t \(c.uvs[v].x) ≠ ramp of h \(heights[ring]) \(want)")
                }
            }
            if found == 0 { tally.note("\(name) ring \(ring): no top-surface vertex at (r, y(h))") }
            tally.ringChecks += 1
        }
        tally.vertices += c.uvs.count
    }

    /// A coded copy against `runs` at `scale`: geometry and uv.y kept, uv.x = code ÷ scale per run, decoded by the
    /// shared rule; returns the copy when it could be checked.
    static func checkRuns(_ original: Part, level: Level, setting: FountainSetting, detail: FountainSceneDetail,
                          runs: [Run], scale: Int, name: String, tally: inout Tally) -> Mesh? {
        let a: Mesh = original.mesh
        var total: Int = 0
        for run in runs {
            if run.count < 1 {
                tally.note("\(name): a reference piece did not build (code \(run.code))")
                return nil
            }
            total += run.count
        }
        if total != a.positions.count {
            tally.note("\(name): \(a.positions.count) vertices, the runs give \(total)")
            return nil
        }
        let copy: Mesh?
        do throws(LookError) {
            copy = try coded(original, level, setting, detail)
        } catch {
            tally.note("\(name): refused: \(error)")
            return nil
        }
        guard let c = copy else {
            tally.note("\(name): no coded copy")
            return nil
        }
        if c.positions != a.positions || c.normals != a.normals || c.indices != a.indices {
            tally.note("\(name): positions, normals or indices changed")
            return nil
        }
        if c.uvs.count != a.uvs.count {
            tally.note("\(name): \(c.uvs.count) uvs for \(a.uvs.count)")
            return nil
        }
        var v: Int = 0
        for run in runs {
            let value: Double = VertexCode.value(code: run.code, scale: scale)
            for _ in 0..<run.count {
                let uvx: Double = c.uvs[v].x
                if uvx != value { tally.note("\(name) vertex \(v): uv.x \(uvx), expected code \(run.code)") }
                let decoded: Int = code(uvx, scale: scale)
                if decoded != run.code { tally.note("\(name) vertex \(v): decoded \(decoded) ≠ \(run.code)") }
                if c.uvs[v].y != a.uvs[v].y { tally.note("\(name) vertex \(v): uv.y changed") }
                v += 1
            }
        }
        tally.vertices += c.uvs.count
        return c
    }

    /// Every vertex of crown c's run lies within its sleeve's radii and heights.
    static func checkCrownPlaces(_ copy: Mesh, level: Level, runs: [Run], name: String, tally: inout Tally) {
        var v: Int = 0
        for (index, run) in runs.enumerated() {
            let crown: FountainCrown = level.crowns[index]
            let inner: Double = sleeveInner(crown)
            let outer: Double = SceneCompiler.ringRadius(crown.ring) + SceneCompiler.sleeveHalfWidth
            let bottom: Double = SceneCompiler.worldHeight(crown.low) - SceneCompiler.sleeveMargin
            let top: Double = SceneCompiler.worldHeight(crown.high) + SceneCompiler.sleeveMargin
            for _ in 0..<run.count {
                let p: Vec3 = copy.positions[v]
                let r: Double = horizontal(p, from: Vec3(0, 0, 0))
                if r < inner - tolerance || r > outer + tolerance || p.y < bottom - tolerance || p.y > top + tolerance {
                    tally.note("\(name) vertex \(v): code \(run.code) outside crown \(index)'s sleeve (r \(r))")
                }
                v += 1
            }
        }
    }

    /// Every vertex of a mode bead lies on its sphere, of a level bead on its sphere or disc.
    static func checkBeadPlaces(_ copy: Mesh, level: Level, slot: Int, term: DrumTerm, runs: [Run], name: String,
                                tally: inout Tally) {
        let kind: SlotKind = level.slots[slot].kind
        let base: Double = SceneCompiler.plinthHeight(kind)
        let top: Double = SceneCompiler.standTop(kind, limit: level.limit)
        let centre: Vec3 = SceneCompiler.slotCentre(slot)
        let modes: Int = max(term.mode, 0)
        var v: Int = runs.first?.count ?? 0
        for run in runs.dropFirst() {
            for _ in 0..<run.count {
                let p: Vec3 = copy.positions[v]
                if run.code <= modes {
                    let angle: Double = 2 * Double.pi * Double(run.code - 1) / Double(modes)
                    let bead: Vec3 = Vec3(centre.x + SceneCompiler.modeCircle * sin(angle),
                                          base + SceneCompiler.beadRadius,
                                          centre.z - SceneCompiler.modeCircle * cos(angle))
                    if distance(p, bead) > SceneCompiler.beadRadius + tolerance {
                        tally.note("\(name) vertex \(v): code \(run.code) off its mode bead")
                    }
                } else {
                    let height: Double = top + SceneCompiler.levelPitch * Double(run.code - modes)
                    let bead: Vec3 = Vec3(centre.x, height, centre.z)
                    let inside: Bool = term.level > 0
                        ? distance(p, bead) <= SceneCompiler.beadRadius + tolerance
                        : horizontal(p, from: centre) <= SceneCompiler.discRadius + tolerance
                            && abs(p.y - height) <= SceneCompiler.discHalfHeight + tolerance
                    if !inside { tally.note("\(name) vertex \(v): code \(run.code) off its level bead") }
                }
                v += 1
            }
        }
    }

    /// Every vertex of tile j lies within its tile's footprint.
    static func checkTilePlaces(_ copy: Mesh, pump: Int, runs: [Run], name: String, tally: inout Tally) {
        let half: Double = SceneCompiler.tileSize / 2
        var v: Int = 0
        for (tile, run) in runs.enumerated() {
            let centre: Vec3 = SceneCompiler.pumpTileCentre(tile, pump: pump)
            for _ in 0..<run.count {
                let p: Vec3 = copy.positions[v]
                if abs(p.x - centre.x) > half + tolerance || abs(p.z - centre.z) > half + tolerance {
                    tally.note("\(name) vertex \(v): code \(run.code) outside tile \(tile)")
                }
                v += 1
            }
        }
    }

    /// `codedParts` equals the per-part calls (the rim unchanged) and reports no reason.
    static func checkCodedParts(_ snapshot: Snapshot, level: Level, setting: FountainSetting,
                                detail: FountainSceneDetail, label: String, tally: inout Tally) {
        let result: (parts: [Part], reason: String?) = FountainPartCodes.codedParts(snapshot, level: level)
        if let reason = result.reason { tally.note("\(label): codedParts reason \(reason)") }
        if result.parts.count != snapshot.parts.count {
            tally.note("\(label): \(result.parts.count) coded parts for \(snapshot.parts.count)")
            return
        }
        for k in 0..<snapshot.parts.count {
            let original: Part = snapshot.parts[k]
            let got: Part = result.parts[k]
            let name: String = "\(label) \(original.kind.rawValue) \(original.index)"
            if got.kind != original.kind || got.index != original.index || got.role != original.role {
                tally.note("\(name): codedParts changed the part's kind, index or role")
                continue
            }
            let want: Mesh?
            do throws(LookError) {
                want = try coded(original, level, setting, detail)
            } catch {
                continue
            }
            if got.mesh != (want ?? original.mesh) { tally.note("\(name): codedParts differs from coded") }
        }
    }

    /// The slab of `lidSlabs` that covers lid `lid` (same ceiling, span inside), or nil.
    static func slab(of lid: FountainLid, in slabs: [FountainLid]) -> Int? {
        for (index, slab) in slabs.enumerated()
        where slab.ceiling == lid.ceiling && slab.first <= lid.first && lid.last <= slab.last {
            return index
        }
        return nil
    }

    /// Uniforms and states of one scene; returns the unpassed crowns, touched slabs and whether it rises.
    static func checkUniforms(_ snapshot: Snapshot, level: Level, setting: FountainSetting, label: String,
                              tally: inout Tally) -> (unpassed: Int, touched: Int, rises: Bool) {
        let judgement: FountainJudgement = Basin.judge(level, setting: setting)
        let u: FountainStateUniforms = uniforms(level, setting)
        // Crowns: 17 floats, 1 for a passed crown, padding 0.
        var unpassed: Int = 0
        if u.crowns.count != crownSlots { tally.noteState("\(label): \(u.crowns.count) crown floats, not 17") }
        if judgement.crowns.count != level.crowns.count {
            tally.noteState("\(label): judge gives \(judgement.crowns.count) crowns for \(level.crowns.count)")
        }
        for c in 0..<min(u.crowns.count, crownSlots) {
            let passed: Bool? = c < judgement.crowns.count ? judgement.crowns[c].passed : nil
            let want: Float = passed == true ? 1 : 0
            if u.crowns[c] != want { tally.noteState("\(label) crown \(c): \(u.crowns[c]) ≠ \(want)") }
            if passed == false { unpassed += 1 }
            if let p = passed, c < snapshot.crowns.count, snapshot.crowns[c].passed != p {
                tally.noteState("\(label) crown \(c): the scene record disagrees with judge")
            }
        }
        // Lids: 8 floats, a slab is 1 exactly when a lid it covers is touched (analyze A3).
        let slabs: [FountainLid] = SceneCompiler.lidSlabs(level.lids)
        var touchedSlab: [Bool] = [Bool](repeating: false, count: slabs.count)
        for contact in judgement.lidContacts {
            guard case .lidContact(let lid, _) = contact, lid >= 0, lid < level.lids.count else { continue }
            if let s = slab(of: level.lids[lid], in: slabs) {
                touchedSlab[s] = true
            } else {
                tally.noteState("\(label) lid \(lid): no slab covers it")
            }
        }
        var touched: Int = 0
        if u.lids.count != lidSlots { tally.noteState("\(label): \(u.lids.count) lid floats, not 8") }
        for s in 0..<min(u.lids.count, lidSlots) {
            let isTouched: Bool = s < touchedSlab.count && touchedSlab[s]
            let want: Float = isTouched ? 1 : 0
            if u.lids[s] != want { tally.noteState("\(label) slab \(s): \(u.lids[s]) ≠ \(want)") }
            if isTouched { touched += 1 }
        }
        if u.rises != judgement.rises { tally.noteState("\(label): rises \(u.rises) ≠ \(judgement.rises)") }
        if u.pumpUsed != judgement.pumpUsed {
            tally.noteState("\(label): pumpUsed \(u.pumpUsed) ≠ \(judgement.pumpUsed)")
        }
        if u.pumpUsed != snapshot.pumpUsed { tally.noteState("\(label): pumpUsed disagrees with the scene") }
        // Per slot: the term's mode and the sign of its level, padding 0.
        let slots: Int = setting.slots.count
        if u.modes.count < slots || u.sign.count < slots {
            tally.noteState("\(label): \(u.modes.count) modes and \(u.sign.count) signs for \(slots) slots")
            return (unpassed: unpassed, touched: touched, rises: u.rises)
        }
        for i in 0..<u.modes.count {
            let want: Int = i < slots ? setting.slots[i].mode : 0
            if u.modes[i] != want { tally.noteState("\(label) slot \(i): mode \(u.modes[i]) ≠ \(want)") }
        }
        for i in 0..<u.sign.count {
            let value: Int = i < slots ? setting.slots[i].level : 0
            let want: Int = value > 0 ? 1 : (value < 0 ? -1 : 0)
            if u.sign[i] != want { tally.noteState("\(label) slot \(i): sign \(u.sign[i]) ≠ \(want)") }
        }
        return (unpassed: unpassed, touched: touched, rises: u.rises)
    }

    // MARK: Constants

    @Test func shadingAndCodeConstantsAreTheAgreedValues() {
        for cap in [FountainShading.dimCap, FountainShading.glassCap, FountainShading.beadCap,
                    FountainShading.tileCap] {
            #expect(cap == Self.highestCap)
        }
        #expect(FountainShading.metalCap <= Self.highestCap, "metal is capped at or below 0.25")
        #expect(FountainPartCodes.crownScale == Self.crownScale)
        #expect(FountainPartCodes.pieceScale == Self.pieceScale)
        for partClass in Self.cappedClasses {
            let cap: Double = Self.cap(of: partClass) ?? -1
            #expect(cap > 0 && cap <= Self.highestCap, "\(partClass): cap \(cap) in 0 … 0.25")
        }
    }

    // MARK: T-R03G0705-008 — the shading twin

    @Test func zeroVectorsGiveFiniteOutput() throws {
        let zero: SIMD3<Double> = SIMD3<Double>(0, 0, 0)
        let unit: SIMD3<Double> = SIMD3<Double>(0, 0, 1)
        let normals: [SIMD3<Double>] = [zero, unit, zero]
        let viewers: [SIMD3<Double>] = [unit, zero, zero]
        for tier in 0...3 {
            let look: FountainLook = try Self.look(tier)
            for partClass in Self.allClasses {
                for k in 0..<normals.count {
                    let c: SIMD3<Double> = Self.color(partClass, normal: normals[k], toViewer: viewers[k], look: look,
                                                      ramp: 0.7, ripple: 1.2)
                    let l: SIMD3<Double> = Self.linear(partClass, normal: normals[k], toViewer: viewers[k],
                                                       look: look, ramp: 0.7, ripple: 1.2)
                    #expect(LightPlane.inUnitRange(c), "tier \(tier) \(partClass) case \(k): \(c)")
                    #expect(LightPlane.isFinite(l), "tier \(tier) \(partClass) linear case \(k): \(l)")
                }
            }
        }
    }

    @Test func cappedClassesStayAtOrBelowTheirCapsOverTheGrid() throws {
        let n: Int = Self.gridSize
        let ramps: [Double] = [0, 1]
        for tier in 0...3 {
            let look: FountainLook = try Self.look(tier)
            let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let p: SIMD3<Double> = Self.perpendicular(to: l)
            let ripples: [Double] = [1 - look.rippleAmplitude - look.rhythmAmplitude, Self.largestRipple(look)]
            var highest: [PartClass: Double] = [:]
            var outOfRange: Int = 0
            for i in 0..<n {
                let normal: SIMD3<Double> = LightPlane.inPlane(l, p, angle: Self.gridAngle(i))
                for j in 0..<n {
                    let viewer: SIMD3<Double> = LightPlane.inPlane(l, p, angle: Self.gridAngle(j))
                    let sampled: Bool = (i + j) % 4 == 0
                    for k in 0..<ramps.count {
                        for partClass in Self.cappedClasses {
                            let y: Double = Self.luminance(Self.linear(partClass, normal: normal, toViewer: viewer,
                                                                       look: look, ramp: ramps[k],
                                                                       ripple: ripples[k]))
                            highest[partClass] = max(highest[partClass] ?? 0, y)
                        }
                        if sampled {
                            for partClass in Self.allClasses {
                                let c: SIMD3<Double> = Self.color(partClass, normal: normal, toViewer: viewer,
                                                                  look: look, ramp: ramps[k], ripple: ripples[k])
                                if !LightPlane.inUnitRange(c) { outOfRange += 1 }
                            }
                        }
                    }
                }
            }
            #expect(outOfRange == 0, "tier \(tier): every sampled encoded output lies in 0 … 1")
            for partClass in Self.cappedClasses {
                let cap: Double = Self.cap(of: partClass) ?? 0
                let y: Double = highest[partClass] ?? -1
                #expect(y >= 0, "tier \(tier) \(partClass): measured")
                #expect(y <= cap + 1e-9, "tier \(tier) \(partClass): linear luminance \(y) ≤ cap \(cap)")
            }
        }
    }

    @Test func passedCrownAndRisingWaterCrossTheThresholdAndStillWaterStaysBelow() throws {
        let viewer: SIMD3<Double> = Self.normalized(Self.probeView)
        var lowestCrown: Double = Double.infinity
        var lowestRising: Double = Double.infinity
        var highestStill: Double = 0
        for tier in 0...3 {
            let look: FountainLook = try Self.look(tier)
            let crown: Double = Self.luminance(Self.linear(.crownPassed, normal: viewer, toViewer: viewer, look: look))
            let rising: Double = Self.luminance(Self.linear(.waterRising, normal: viewer, toViewer: viewer,
                                                            look: look, ramp: 1, ripple: 1))
            let still: Double = Self.luminance(Self.linear(.water, normal: viewer, toViewer: viewer, look: look,
                                                           ramp: 1, ripple: Self.largestRipple(look)))
            #expect(crown > Self.glowThreshold, "tier \(tier): passed crown \(crown) > 0.55 face-on")
            #expect(rising > Self.glowThreshold, "tier \(tier): rising water at t = 1 \(rising) > 0.55 face-on")
            #expect(still < Self.glowThreshold, "tier \(tier): still water at t = 1, largest ripple, \(still) < 0.55")
            lowestCrown = min(lowestCrown, crown)
            lowestRising = min(lowestRising, rising)
            highestStill = max(highestStill, still)
        }
        print("PROBE glow-floor crown=\(lowestCrown) rising=\(lowestRising) still-peak=\(highestStill)")
    }

    @Test func backFacingLightKeepsTheAmbientTerm() throws {
        for tier in 0...3 {
            let look: FountainLook = try Self.look(tier)
            let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let normal: SIMD3<Double> = -l
            let viewer: SIMD3<Double> = Self.perpendicular(to: l)
            for partClass in Self.allClasses {
                let c: SIMD3<Double> = Self.color(partClass, normal: normal, toViewer: viewer, look: look, ramp: 0.3)
                let y: Double = Self.luminance(Self.linear(partClass, normal: normal, toViewer: viewer, look: look,
                                                           ramp: 0.3))
                #expect(LightPlane.inUnitRange(c), "tier \(tier) \(partClass): \(c)")
                #expect(y > 0, "tier \(tier) \(partClass): the ambient term remains (\(y))")
            }
        }
    }

    @Test func waterRimIsBrighterThanItsFaceOnCentre() throws {
        for tier in 0...3 {
            let look: FountainLook = try Self.look(tier)
            let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let viewer: SIMD3<Double> = Self.perpendicular(to: l)
            // The rim normal ⟂ the view and ⟂ the light (no diffuse on either sample), facing up rather than down.
            var rimNormal: SIMD3<Double> = Self.normalized(LightPlane.cross(l, viewer))
            if rimNormal.z < 0 { rimNormal = -rimNormal }
            for partClass in [PartClass.water, .waterRising] {
                for ramp in [0.0, 0.5, 1.0] {
                    let rim: Double = Self.luminance(Self.linear(partClass, normal: rimNormal, toViewer: viewer,
                                                                 look: look, ramp: ramp))
                    let face: Double = Self.luminance(Self.linear(partClass, normal: viewer, toViewer: viewer,
                                                                  look: look, ramp: ramp))
                    #expect(rim > face, "tier \(tier) \(partClass) t \(ramp): rim \(rim) > face-on \(face)")
                }
            }
        }
    }

    @Test func waterIsMonotoneInTheHeightRamp() throws {
        var checked: Int = 0
        var falling: [String] = []
        for tier in 0...3 {
            let look: FountainLook = try Self.look(tier)
            let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let p: SIMD3<Double> = Self.perpendicular(to: l)
            let ripples: [Double] = [1 - look.rippleAmplitude - look.rhythmAmplitude, 1, Self.largestRipple(look)]
            for i in stride(from: 0, to: Self.gridSize, by: 7) {
                let normal: SIMD3<Double> = LightPlane.inPlane(l, p, angle: Self.gridAngle(i))
                for j in stride(from: 0, to: Self.gridSize, by: 7) {
                    let viewer: SIMD3<Double> = LightPlane.inPlane(l, p, angle: Self.gridAngle(j))
                    for ripple in ripples {
                        for partClass in [PartClass.water, .waterRising] {
                            var previous: SIMD3<Double> = Self.linear(partClass, normal: normal, toViewer: viewer,
                                                                      look: look, ramp: 0, ripple: ripple)
                            for step in 1...32 {
                                let t: Double = Double(step) / 32
                                let next: SIMD3<Double> = Self.linear(partClass, normal: normal, toViewer: viewer,
                                                                      look: look, ramp: t, ripple: ripple)
                                let rises: Bool = next.x >= previous.x && next.y >= previous.y && next.z >= previous.z
                                if !rises && falling.count < 8 {
                                    falling.append("tier \(tier) \(partClass) t \(t): \(next) below \(previous)")
                                }
                                previous = next
                                checked += 1
                            }
                            let still: SIMD3<Double> = Self.linear(.water, normal: normal, toViewer: viewer,
                                                                   look: look, ramp: 1, ripple: ripple)
                            let blaze: SIMD3<Double> = Self.linear(.waterRising, normal: normal, toViewer: viewer,
                                                                   look: look, ramp: 1, ripple: ripple)
                            #expect(Self.luminance(blaze) >= Self.luminance(still), "tier \(tier): rising ≥ still")
                        }
                    }
                }
            }
        }
        #expect(checked > 0)
        #expect(falling.isEmpty, "water is monotone in t: \(falling)")
    }

    @Test func lidWithoutSheenIsTheFormulaWithoutTheSheen() throws {
        let tierThree: FountainLook = try Self.look(3)
        #expect(tierThree.lidSheen == 0, "tier 3 has no sheen")
        let light: LitLight = try Self.light()
        let backdrop: RadialGradient = try Self.gradient()
        let noSheen: FountainLook = try Self.makeLook(light: light, lidSheen: 0, backdrop: backdrop,
                                                      glow: try Self.standardGlow())
        var worst: Double = 0
        for look in [tierThree, noSheen] {
            let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let p: SIMD3<Double> = Self.perpendicular(to: l)
            for i in stride(from: 0, to: Self.gridSize, by: 3) {
                let normal: SIMD3<Double> = LightPlane.inPlane(l, p, angle: Self.gridAngle(i))
                for j in stride(from: 0, to: Self.gridSize, by: 3) {
                    let viewer: SIMD3<Double> = LightPlane.inPlane(l, p, angle: Self.gridAngle(j))
                    for touched in [false, true] {
                        let partClass: PartClass = touched ? .lidTouched : .lidClear
                        let got: SIMD3<Double> = Self.linear(partClass, normal: normal, toViewer: viewer, look: look)
                        let want: SIMD3<Double> = Self.lidWithoutSheen(normal: normal, toViewer: viewer, look: look,
                                                                       touched: touched)
                        worst = max(worst, Self.difference(got, want))
                    }
                }
            }
        }
        print("PROBE lid-no-sheen worst=\(worst)")
        #expect(worst <= Self.twinTolerance, "at lidSheen 0 the lid is the formula without the sheen (\(worst))")
    }

    @Test func backdropIsTheSharedRadialGradient() throws {
        var qs: [Double] = [-0.5, Double.nan, Double.infinity, 3]
        for k in 0...60 { qs.append(Double(k) / 40) }
        for tier in 0...3 {
            let look: FountainLook = try Self.look(tier)
            #expect(look.backdrop.inner == Self.backdropInner, "tier \(tier): inner")
            #expect(look.backdrop.outer == Self.backdropOuter, "tier \(tier): outer")
            #expect(look.backdrop.radius == Self.backdropRadius)
            #expect(look.backdrop.falloff == Self.backdropFalloff)
            for q in qs {
                let got: SIMD3<Double> = FountainShading.backdrop(q: q, look: look)
                #expect(got == look.backdrop.color(at: q), "tier \(tier) q \(q): the shared gradient")
                #expect(Self.luminance(got) < 0.05, "tier \(tier) q \(q): backdrop luminance \(Self.luminance(got))")
            }
        }
    }

    @Test func classMeansKeepTheAgreedOrder() throws {
        let look: FountainLook = try Self.look(0)
        let crown: Double = Self.probeMean(.crownPassed, look: look)
        let rising: Double = Self.probeMean(.waterRising, look: look, ramp: 1, ripple: 1)
        let modeBead: Double = Self.probeMean(.modeBead, look: look)
        let positive: Double = Self.probeMean(.beadPositive, look: look)
        let negative: Double = Self.probeMean(.beadNegative, look: look)
        let metal: Double = Self.probeMean(.metal, look: look)
        let backdrop: Double = Self.luminance(FountainShading.backdrop(q: 0, look: look))
        print("PROBE twin-order crown=\(crown) rising-sheet=\(rising) mode-bead=\(modeBead) bead-positive=\(positive) "
              + "bead-negative=\(negative) metal=\(metal) backdrop=\(backdrop)")
        #expect(crown > rising, "passed crown above the rising sheet (analyze A1)")
        #expect(rising > max(modeBead, positive, negative), "the sheet above every bead")
        #expect(min(modeBead, positive, negative) > metal, "every bead above metal")
        #expect(metal > backdrop, "metal above the backdrop")
    }

    // MARK: T-R03G0705-012 — ramp and part codes

    @Test func reachIsTheWorldHeightOfThePump() throws {
        let curriculum: FountainCurriculum = try Self.catalog()
        for entry in curriculum.entries {
            let level: Level = entry.level
            let got: Double = FountainPartCodes.reach(level: level)
            #expect(got == Double(level.pump) / 4, "\(level.id): reach \(got) = P ÷ 4 (1,024 · P · 2⁻¹²)")
            #expect(got > 0, "\(level.id): P ≥ 1")
        }
    }

    @Test func rampAndPartCodesFollowTheCoreOverTheCurriculum() throws {
        let curriculum: FountainCurriculum = try Self.catalog()
        #expect(curriculum.entries.count == 100)
        let records: [SweepRecord] = Self.sweep
        #expect(records.count == 200, "100 levels × start and target")
        var snapshots: Int = 0
        var vertices: Int = 0
        var rings: Int = 0
        for record in records {
            if let failure = record.failure {
                Issue.record("\(record.label): \(failure)")
                continue
            }
            for problem in record.problems { Issue.record("\(problem)") }
            snapshots += record.snapshots
            vertices += record.vertices
            rings += record.ringChecks
        }
        print("PROBE code-sweep scenes=\(records.count) snapshots=\(snapshots) vertices=\(vertices) rings=\(rings)")
        #expect(snapshots == 200 + 2 * Self.stillIndices.count * 3, "row 0 everywhere, rows 1 … 3 for the stills")
        #expect(vertices > 0)
    }

    @Test func codeScalesRoundTrip() {
        for scale in [Self.crownScale, Self.pieceScale] {
            for code in 0..<scale {
                let value: Double = VertexCode.value(code: code, scale: scale)
                #expect(Self.code(value, scale: scale) == code, "scale \(scale) code \(code)")
                #expect(Self.code(Double(Float(value)), scale: scale) == code, "scale \(scale) code \(code) as Float")
            }
        }
    }

    @Test func partsWithAVertexRemovedAreRefused() throws {
        let curriculum: FountainCurriculum = try Self.catalog()
        var withLids: Entry = curriculum.entries[80]
        for entry in curriculum.entries where !entry.level.lids.isEmpty {
            withLids = entry
            break
        }
        let chosen: [Entry] = [curriculum.entries[80], withLids]
        var refused: Int = 0
        var cases: Int = 0
        for entry in chosen {
            let level: Level = entry.level
            let snapshot: Snapshot = try SceneCompiler.compile(level, setting: entry.target, tier: 0)
            let shape: FountainSceneDetail = Self.detail(snapshot.detailTier)
            for original in snapshot.parts where original.kind != .basin && original.kind != .fountain {
                let broken: Part = Part(kind: original.kind, index: original.index, role: original.role,
                                        mesh: Self.droppingLastVertex(original.mesh))
                var found: LookError? = nil
                do throws(LookError) {
                    _ = try Self.coded(broken, level, entry.target, shape)
                } catch {
                    found = error
                }
                cases += 1
                let name: String = "\(level.id) \(original.kind.rawValue) \(original.index)"
                #expect(Self.isCodes(found, kind: original.kind.rawValue),
                        "\(name) refused with .codes: got \(String(describing: found))")
                #expect(found?.reasonCode == Self.reasonCode)
                if Self.isCodes(found, kind: original.kind.rawValue) { refused += 1 }
            }
            // `codedParts` names the broken crowns and keeps their uv.x 0; the other parts are still coded.
            let crowns: Part = try #require(Self.part(snapshot.parts, .crowns, 0))
            let brokenCrowns: Part = Part(kind: .crowns, index: 0, role: crowns.role,
                                          mesh: Self.droppingLastVertex(crowns.mesh))
            let result: (parts: [Part], reason: String?) =
                FountainPartCodes.codedParts(Self.replacing(snapshot, with: brokenCrowns), level: level)
            let reason: String = try #require(result.reason, "\(level.id): codedParts reports the broken crowns")
            #expect(reason.contains("crowns"), "the reason names the part: \(reason)")
            let drawn: Part = try #require(Self.part(result.parts, .crowns, 0))
            #expect(drawn.mesh.positions == brokenCrowns.mesh.positions)
            var nonZero: Int = 0
            for uv in drawn.mesh.uvs where uv.x != 0 { nonZero += 1 }
            #expect(nonZero == 0, "\(level.id): the uncoded crowns keep uv.x 0 (code 0) on every vertex")
            let pump: Part = try #require(Self.part(snapshot.parts, .pump, 0))
            let drawnPump: Part = try #require(Self.part(result.parts, .pump, 0))
            let codedPump: Mesh? = try Self.coded(pump, level, entry.target, shape)
            #expect(drawnPump.mesh == codedPump, "\(level.id): the other parts are still coded")
        }
        #expect(refused == cases, "every broken part refused (\(refused) of \(cases))")
        #expect(cases >= 3, "crowns, emitters and pump at least")
    }

    @Test func rippleIsTheSharedTravellingWave() throws {
        var worst: Double = 0
        for tier in 0...3 {
            let look: FountainLook = try Self.look(tier)
            for beat in stride(from: 0, to: look.beatPeriod, by: 7) {
                for k in 0...20 {
                    let position: Double = Double(k) / 20
                    let got: Double = Self.ripple(position, look: look, beat: beat)
                    worst = max(worst, abs(got - Self.sharedRipple(position, look: look, beat: beat)))
                }
            }
        }
        #expect(worst <= Self.twinTolerance, "the twin's ripple is the shared travelling wave (\(worst))")
    }

    @Test func rippleCrestMovesOutward() throws {
        let look: FountainLook = try Self.look(0)
        let samples: Int = 30_000
        let length: Double = look.rippleLength
        let step: Double = length / Double(samples)
        var shifts: [Double] = []
        for beat in [0, 1, 100, 239, 478] {
            var crests: [Double] = []
            for b in [beat, beat + 1] {
                // The crest of one wavelength window [length, 2 · length): the rhythm is equal along the radius.
                var best: Double = -Double.infinity
                var at: Double = 0
                for k in 0..<samples {
                    let position: Double = length + Double(k) * step
                    let g: Double = Self.ripple(position, look: look, beat: b)
                    if g > best {
                        best = g
                        at = position
                    }
                }
                crests.append(at)
            }
            var shift: Double = crests[1] - crests[0]
            if shift < -length / 2 { shift += length }
            if shift > length / 2 { shift -= length }
            shifts.append(shift)
            let expected: Double = length / Double(look.beatPeriod)
            #expect(shift > 0, "beat \(beat) → \(beat + 1): the crest moves outward (\(shift))")
            #expect(abs(shift - expected) <= 3 * step, "beat \(beat): crest step \(shift) ≈ length ÷ P \(expected)")
        }
        print("PROBE ripple-crest shifts=\(shifts) expected=\(look.rippleLength / Double(look.beatPeriod))")
    }

    // MARK: T-R03G0705-014 — states

    @Test func statesFollowTheJudgementOverTheCurriculum() throws {
        _ = try Self.catalog()
        let records: [SweepRecord] = Self.sweep
        #expect(records.count == 200)
        var unpassed: Int = 0
        var startsWithUnpassed: Int = 0
        var startsTouching: Int = 0
        var targets: Int = 0
        for record in records where record.failure == nil {
            for problem in record.stateProblems { Issue.record("\(problem)") }
            unpassed += record.unpassed
            if record.isTarget {
                targets += 1
                #expect(record.unpassed == 0, "\(record.label): every crown passed at the target")
                #expect(record.touchedSlabs == 0, "\(record.label): no lid touched at the target")
                #expect(record.rises, "\(record.label): the fountain rises at the target")
            } else {
                if record.unpassed > 0 { startsWithUnpassed += 1 }
                if record.touchedSlabs > 0 { startsTouching += 1 }
                #expect(!record.rises, "\(record.label): a start never rises")
            }
        }
        print("PROBE states scenes=\(records.count) unpassed=\(unpassed) starts-with-unpassed=\(startsWithUnpassed) "
              + "touched=\(startsTouching)")
        #expect(targets == 100)
        #expect(startsWithUnpassed > 0, "some start setting leaves a crown unpassed")
    }

    @Test func dimCrownAndTouchedLidStayBelowTheSoftStart() throws {
        let n: Int = Self.gridSize
        for tier in 0...3 {
            let look: FountainLook = try Self.look(tier)
            let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let p: SIMD3<Double> = Self.perpendicular(to: l)
            var dim: Double = 0
            var lid: Double = 0
            var varying: Int = 0
            for i in stride(from: 0, to: n, by: 3) {
                let normal: SIMD3<Double> = LightPlane.inPlane(l, p, angle: Self.gridAngle(i))
                for j in stride(from: 0, to: n, by: 3) {
                    let viewer: SIMD3<Double> = LightPlane.inPlane(l, p, angle: Self.gridAngle(j))
                    let reference: SIMD3<Double> = Self.linear(.crownDim, normal: normal, toViewer: viewer,
                                                               look: look)
                    dim = max(dim, Self.luminance(reference))
                    lid = max(lid, Self.luminance(Self.linear(.lidTouched, normal: normal, toViewer: viewer,
                                                              look: look)))
                    for ramp in [0.0, 1.0] {
                        for ripple in [0.65, 1.35] {
                            let c: SIMD3<Double> = Self.linear(.crownDim, normal: normal, toViewer: viewer,
                                                               look: look, ramp: ramp, ripple: ripple)
                            if c != reference { varying += 1 }
                        }
                    }
                }
            }
            #expect(dim <= Self.highestCap + 1e-9, "tier \(tier): dim crown \(dim) ≤ 0.25")
            #expect(dim < Self.glowSoftStart, "tier \(tier): a dim crown stays below the soft start")
            #expect(varying == 0, "tier \(tier): a dim crown has no gain term (ramp and ripple change nothing)")
            #expect(lid < Self.glowSoftStart, "tier \(tier): a touched lid \(lid) stays below the soft start")
        }
    }

    // MARK: T-R03G0705-016 — glow and ripple

    @Test func glowGraphsValidateOnEveryGlowingTier() throws {
        let widths: [Int] = [1_290, 2_048]
        let heights: [Int] = [2_796, 2_732]
        for tier in 0...2 {
            let graph: EffectGraphDescription = try #require(
                FountainLookTable.standard.glowGraph(tier: tier, reduceFlashing: false))
            let reduced: EffectGraphDescription = try #require(
                FountainLookTable.standard.glowGraph(tier: tier, reduceFlashing: true))
            for k in 0..<widths.count {
                _ = try EffectGraphValidator.validate(graph, width: widths[k], height: heights[k],
                                                      quotaBytes: EffectGraphValidator.defaultQuota)
                _ = try EffectGraphValidator.validate(reduced, width: widths[k], height: heights[k],
                                                      quotaBytes: EffectGraphValidator.defaultQuota)
            }
            #expect(graph.passes.count == 1, "tier \(tier): one pass")
            let pass: EffectPassDescription = try #require(graph.passes.first)
            #expect(pass.type == "emissive")
            #expect(pass.id == GlowSetting.passID)
            #expect(pass.output == GlowSetting.output)
            #expect(graph.output == pass.output)
            #expect(pass.params["threshold"] == [Self.glowThreshold])
            #expect(pass.params["knee"] == [0.5])
            #expect(pass.params["intensity"] == [Self.glowIntensities[tier]])
            #expect(pass.params["radius"] == [Double(Self.glowRadii[tier])])
            #expect((pass.params["quality"] ?? [0]) == [Double(Self.glowQualities[tier])])
        }
    }

    @Test func reduceFlashingHalvesTheGlowAndAppendsTheFlashLimit() throws {
        for tier in 0...2 {
            let graph: EffectGraphDescription = try #require(
                FountainLookTable.standard.glowGraph(tier: tier, reduceFlashing: false))
            let reduced: EffectGraphDescription = try #require(
                FountainLookTable.standard.glowGraph(tier: tier, reduceFlashing: true))
            let glow: EffectPassDescription = try #require(reduced.passes.first)
            #expect(glow.type == "emissive", "tier \(tier): the glow comes first")
            let full: Double = try #require(graph.passes.first?.params["intensity"]?.first)
            let half: Double = try #require(glow.params["intensity"]?.first)
            #expect(half == full * 0.5, "tier \(tier): Reduce Flashing halves the intensity")
            let limit: EffectPassDescription = try #require(reduced.passes.last)
            #expect(reduced.passes.count == 2, "tier \(tier): the glow and the flash limit")
            #expect(limit.type == "flashLimit", "tier \(tier): the flash limit is the final pass")
            #expect(limit.id == GlowSetting.flashLimitPassID)
            #expect(Array(limit.inputs.values) == [glow.output], "tier \(tier): the limit reads the glow")
            #expect(reduced.output == GlowSetting.flashLimitOutput)
        }
    }

    @Test func tierThreeHasNoGlowAndNoTravellingRipple() throws {
        let look: FountainLook = try Self.look(3)
        #expect(look.glow == nil)
        #expect(look.rippleAmplitude == 0, "tier 3: no travelling ripple")
        #expect(FountainLookTable.standard.glowGraph(tier: 3, reduceFlashing: false) == nil)
        #expect(FountainLookTable.standard.glowGraph(tier: 3, reduceFlashing: true) == nil)
        // At every beat the gain is equal along the whole radius, within 1 ± rhythm.
        var alongRadius: Double = 0
        var outside: Int = 0
        for beat in 0..<look.beatPeriod {
            let first: Double = Self.ripple(0, look: look, beat: beat)
            for k in 1...16 {
                alongRadius = max(alongRadius, abs(Self.ripple(Double(k) / 16, look: look, beat: beat) - first))
            }
            if abs(first - 1) > look.rhythmAmplitude + 1e-12 { outside += 1 }
        }
        #expect(alongRadius <= 1e-12, "tier 3: the gain does not depend on the radius (\(alongRadius))")
        #expect(outside == 0, "tier 3: the gain stays within 1 ± rhythm")
    }

    @Test func rippleChangesPerFrameByAtMostTheSharedStep() throws {
        let positions: [Double] = [0, 0.1, 0.45, 0.9, 1]
        var worstTwin: Double = 0
        for tier in 0...3 {
            let look: FountainLook = try Self.look(tier)
            #expect(look.beatPeriod == 480)
            let bound: Double = Self.sharedBound(look)
            let viewer: SIMD3<Double> = Self.normalized(Self.probeView)
            let emissionScale: Double = Self.luminance(look.waterTint) * (look.glowBase + look.glowSpan)
                * look.risingGain
            for s in positions {
                var worstGain: Double = 0
                var previous: Double = Self.luminance(Self.linear(.waterRising, normal: viewer, toViewer: viewer,
                                                                  look: look, ramp: 1,
                                                                  ripple: Self.ripple(s, look: look, beat: 0)))
                var worst: Double = 0
                for beat in 0..<look.beatPeriod {
                    let a: Double = Self.ripple(s, look: look, beat: beat)
                    let b: Double = Self.ripple(s, look: look, beat: (beat + 1) % look.beatPeriod)
                    worstGain = max(worstGain, abs(b - a))
                    let next: Double = Self.luminance(Self.linear(.waterRising, normal: viewer, toViewer: viewer,
                                                                  look: look, ramp: 1, ripple: b))
                    worst = max(worst, abs(next - previous))
                    previous = next
                }
                worstTwin = max(worstTwin, worst)
                #expect(worstGain <= bound + 1e-12, "tier \(tier) s \(s): gain step \(worstGain) ≤ \(bound)")
                #expect(worst <= emissionScale * bound + 1e-12,
                        "tier \(tier) s \(s): rising sheet step \(worst) ≤ \(emissionScale * bound)")
            }
        }
        let tierZero: FountainLook = try Self.look(0)
        let step: Double = Self.sharedBound(tierZero)
        print("PROBE ripple-bound tier0-max-step=\(step) twin-worst=\(worstTwin) frames-per-0.1-swing=\(0.1 / step)")
        #expect(step <= 0.0046, "research D6: 2π · 0.35 ÷ 480 ≈ 0.0046 per frame")
    }

    @Test func ringOrderSurvivesEveryBeatBeyondTheRippleSwing() throws {
        let curriculum: FountainCurriculum = try Self.catalog()
        let look: FountainLook = try Self.look(0)
        let viewer: SIMD3<Double> = Self.normalized(Self.probeView)
        let a: Double = look.rippleAmplitude
        let r: Double = look.rhythmAmplitude
        // At one beat the rhythm is equal along the sheet, so the ripple changes the ratio of two rings' gains by at
        // most (1 − r + a) ÷ (1 − r − a): two rings whose height glows differ by more keep their order.
        let swing: Double = (1 - r + a) / (1 - r - a)
        var pairs: Int = 0
        var reversed: Int = 0
        var extremesKept: Int = 0
        var scenes: Int = 0
        for entry in curriculum.entries {
            let level: Level = entry.level
            for setting in [level.startSetting, entry.target] {
                let heights: [Int] = Basin.heights(level, setting: setting)
                let rising: Bool = Basin.judge(level, setting: setting).rises
                let partClass: PartClass = rising ? .waterRising : .water
                var ramps: [Double] = []
                var glows: [Double] = []
                var positions: [Double] = []
                for ring in 0..<heights.count {
                    let t: Double = MeshHeightRamp.ramp(SceneCompiler.worldHeight(heights[ring]), plane: 0,
                                                        scale: Self.reach(level))
                    ramps.append(t)
                    glows.append(look.glowBase + look.glowSpan * t)
                    positions.append(Self.ringPosition(ring, level: level))
                }
                var highest: Int = 0
                var lowest: Int = 0
                for ring in 0..<heights.count {
                    if heights[ring] > heights[highest] { highest = ring }
                    if heights[ring] < heights[lowest] { lowest = ring }
                }
                var keptAtEveryBeat: Bool = true
                for beat in stride(from: 0, to: look.beatPeriod, by: 8) {
                    var shade: [Double] = []
                    for ring in 0..<heights.count {
                        let g: Double = Self.ripple(positions[ring], look: look, beat: beat)
                        shade.append(Self.luminance(Self.linear(partClass, normal: viewer, toViewer: viewer,
                                                                look: look, ramp: ramps[ring], ripple: g)))
                    }
                    if heights[highest] > heights[lowest] && shade[highest] <= shade[lowest] { keptAtEveryBeat = false }
                    for i in 0..<heights.count {
                        for j in 0..<heights.count where glows[i] > glows[j] * swing * (1 + 1e-9) {
                            pairs += 1
                            if shade[i] <= shade[j] {
                                reversed += 1
                                Issue.record("\(level.id) beat \(beat): ring \(i) above ring \(j) beyond the swing")
                            }
                        }
                    }
                }
                if keptAtEveryBeat { extremesKept += 1 }
                scenes += 1
            }
        }
        print("PROBE ring-order scenes=\(scenes) pairs=\(pairs) reversed=\(reversed) "
              + "highest-over-lowest-every-beat=\(extremesKept)")
        #expect(reversed == 0, "no pair of rings beyond the ripple's swing changes order at any beat")
    }

    // MARK: T-R03G0705-019 — digest, table, refusals and governor

    @Test func lookDigestIsPinned() {
        let digest: String = FountainLookTable.standard.digest
        print("PROBE look-digest \(digest)")
        #expect(digest == FountainLookTable.standard.digest, "two reads agree")
        #expect(digest.count == 64)
        let hex: Set<Character> = Set("0123456789abcdef")
        var allHex: Bool = true
        for character in digest where !hex.contains(character) { allHex = false }
        #expect(allHex, "lowercase hex")
        if Self.pinnedDigest == "RECORD" {
            Issue.record("look digest not pinned yet: \(digest)")
        } else {
            #expect(digest == Self.pinnedDigest)
        }
    }

    @Test func encodingHasItsHeaderConstantsAndOneLinePerTier() {
        let table: FountainLookTable = FountainLookTable.standard
        let lines: [String] = table.lines()
        #expect(lines.count == 6, "header, shading constants and four tiers")
        #expect(table.encoded() == lines.joined())
        #expect(table.encoded().hasPrefix("bf-look 1\n"))
        #expect(!table.encoded().contains("\r"), "LF only")
        #expect(LookEncoding.digest(lines) == table.digest, "the digest is the shared encoding's digest of the lines")
        guard lines.count == 6 else { return }
        #expect(lines[0] == LookEncoding.line(["bf-look", "1"]))
        #expect(lines[1].hasPrefix("constants "), "the constants line: \(lines[1])")
        for tier in 0...3 {
            #expect(lines[tier + 2].hasPrefix("\(tier) "), "tier \(tier) line: \(lines[tier + 2])")
        }
    }

    @Test func standardTableHoldsTheSpecValues() throws {
        let key: SIMD3<Double> = Self.normalized(SIMD3<Double>(0.35, -0.45, 0.82))
        for tier in 0...3 {
            let look: FountainLook = try Self.look(tier)
            #expect(look.tier == tier)
            let error: SIMD3<Double> = look.light.keyLight - key
            #expect(abs(error.x) + abs(error.y) + abs(error.z) <= 1e-12, "tier \(tier): key light")
            #expect(look.light.keyIntensity == 0.9)
            #expect(look.light.ambientSky == SIMD3<Double>(0.10, 0.11, 0.14))
            #expect(look.light.ambientGround == SIMD3<Double>(0.03, 0.03, 0.04))
            #expect(look.light.specularPower == 48)
            #expect(look.light.specularIntensity == 0.35)
            #expect(look.waterTint == Self.waterTint)
            #expect(look.waterRimPower == 2.5)
            #expect(look.waterRimIntensity == 0.35)
            #expect(look.glowBase == 0.15)
            #expect(look.glowSpan == 0.30)
            #expect(look.risingGain == 4.0)
            #expect(look.crownCore == 1.4)
            #expect(look.lidTint == 0.8)
            #expect(look.lidSheen == Self.lidSheens[tier])
            #expect(look.beadCore == 0.15)
            #expect(look.pumpCore == 0.15)
            #expect(look.rippleLength == 0.30)
            #expect(look.rippleAmplitude == Self.rippleAmplitudes[tier])
            #expect(look.rhythmAmplitude == Self.rhythmAmplitudes[tier])
            #expect(look.rippleAmplitude + look.rhythmAmplitude <= 0.8)
            #expect(look.beatPeriod == 480)
            if tier < 3 {
                let glow: GlowSetting = try #require(look.glow, "tier \(tier): a glow")
                #expect(glow.threshold == Self.glowThreshold)
                #expect(glow.knee == 0.5)
                #expect(glow.intensity == Self.glowIntensities[tier])
                #expect(glow.radius == Self.glowRadii[tier])
                #expect(glow.quality == Self.glowQualities[tier])
                #expect(glow.softStart > Self.highestCap, "tier \(tier): soft start above every non-emissive cap")
            } else {
                #expect(look.glow == nil)
                #expect(look.lidSheen == 0)
                #expect(look.rippleAmplitude == 0)
            }
        }
        let light: LitLight = try Self.light()
        let backdrop: RadialGradient = try Self.gradient()
        let glow: GlowSetting = try Self.standardGlow()
        #expect(Self.lookRefusal(light: light, backdrop: backdrop, glow: glow) == nil,
                "the helper's tier-0 values are valid")
    }

    @Test func invalidSettingsAreRefusedWithTheirExactErrors() throws {
        let light: LitLight = try Self.light()
        let backdrop: RadialGradient = try Self.gradient()
        let glow: GlowSetting = try Self.standardGlow()
        var refused: Int = 0
        // 0. Tier 4 (and −1) from the table and from the initializer.
        let tierFour: LookError? = Self.tierRefusal(4)
        #expect(tierFour == .tier(4), "look(tier: 4) is refused")
        #expect(tierFour?.reasonCode == Self.reasonCode)
        #expect(Self.tierRefusal(-1) == .tier(-1), "look(tier: -1) is refused")
        #expect(Self.lookRefusal(tier: 4, light: light, backdrop: backdrop, glow: glow) == .tier(4))
        // 1. NaN key intensity: refused by the shared light, mapped by `FountainLook.light` to "light.keyIntensity".
        var sharedNaN: Bool = false
        do throws(LitShadingError) {
            _ = try Self.light(keyIntensity: .nan)
        } catch {
            if case .keyIntensity(let value) = error { sharedNaN = value.isNaN }
        }
        #expect(sharedNaN, "the shared light refuses NaN with .keyIntensity(NaN)")
        let lookNaN: LookError? = Self.lightRefusal(keyIntensity: .nan)
        var nanKey: Bool = false
        if case .range(field: "light.keyIntensity", value: let value)? = lookNaN { nanKey = value.isNaN }
        #expect(nanKey, "NaN key intensity: got \(String(describing: lookNaN))")
        #expect(lookNaN?.reasonCode == Self.reasonCode)
        if nanKey { refused += 1 }
        // 2. Water rim power 17.
        let rim: LookError? = Self.lookRefusal(light: light, waterRimPower: 17, backdrop: backdrop, glow: glow)
        #expect(rim == .range(field: "waterRimPower", value: 17))
        #expect(rim?.reasonCode == Self.reasonCode)
        if rim == .range(field: "waterRimPower", value: 17) { refused += 1 }
        // 3. Glow intensity 1.6, above `GlowSetting.intensityCap`: the shared refusal mapped by `FountainLook.glow`.
        let intensity: LookError? = Self.glowRefusal(intensity: 1.6)
        #expect(intensity == .range(field: "glow.intensity", value: 1.6))
        #expect(intensity?.reasonCode == Self.reasonCode)
        if intensity == .range(field: "glow.intensity", value: 1.6) { refused += 1 }
        // 4. Glow soft start 0.5 · (1 − 0.5) = 0.25, not above the highest cap 0.25.
        let lowGlow: GlowSetting = try GlowSetting(threshold: 0.5, knee: 0.5, intensity: 1.0, radius: 8, quality: 0,
                                                   softStartAbove: 0)
        let softStart: LookError? = Self.lookRefusal(light: light, backdrop: backdrop, glow: lowGlow)
        #expect(softStart == .range(field: "glow.softStart", value: 0.25), "soft start at the cap (FountainLook init)")
        #expect(softStart?.reasonCode == Self.reasonCode)
        if softStart == .range(field: "glow.softStart", value: 0.25) { refused += 1 }
        #expect(Self.glowRefusal(threshold: 0.5, knee: 0.5) == .range(field: "glow.softStart", value: 0.25),
                "soft start at the cap (FountainLook.glow)")
        // 5. Beat period 721 (and 59).
        let beat: LookError? = Self.lookRefusal(light: light, beatPeriod: 721, backdrop: backdrop, glow: glow)
        #expect(beat == .range(field: "beatPeriod", value: 721))
        #expect(beat?.reasonCode == Self.reasonCode)
        if beat == .range(field: "beatPeriod", value: 721) { refused += 1 }
        #expect(Self.lookRefusal(light: light, beatPeriod: 59, backdrop: backdrop, glow: glow)
                    == .range(field: "beatPeriod", value: 59))
        // 6. Rising gain 4.5.
        let rising: LookError? = Self.lookRefusal(light: light, risingGain: 4.5, backdrop: backdrop, glow: glow)
        #expect(rising == .range(field: "risingGain", value: 4.5))
        #expect(rising?.reasonCode == Self.reasonCode)
        if rising == .range(field: "risingGain", value: 4.5) { refused += 1 }
        // 7. Bead core 1.1.
        let bead: LookError? = Self.lookRefusal(light: light, beadCore: 1.1, backdrop: backdrop, glow: glow)
        #expect(bead == .range(field: "beadCore", value: 1.1))
        #expect(bead?.reasonCode == Self.reasonCode)
        if bead == .range(field: "beadCore", value: 1.1) { refused += 1 }
        // 8. Ripple 0.5 with rhythm 0.31: the rhythm's own range (0 … 0.3) is checked before the sum (research D5),
        // and within the ranges the sum can reach 0.8 at most, so the field refused is the rhythm.
        let rhythm: LookError? = Self.lookRefusal(light: light, rippleAmplitude: 0.5, rhythmAmplitude: 0.31,
                                                  backdrop: backdrop, glow: glow)
        #expect(rhythm == .range(field: "rhythmAmplitude", value: 0.31))
        #expect(rhythm?.reasonCode == Self.reasonCode)
        if rhythm == .range(field: "rhythmAmplitude", value: 0.31) { refused += 1 }
        #expect(Self.lookRefusal(light: light, rippleAmplitude: 0.5, rhythmAmplitude: 0.3, backdrop: backdrop,
                                 glow: glow) == nil, "ripple 0.5 with rhythm 0.3 sums to the limit 0.8")
        // 9. Backdrop channel 0.06 (the shared gradient takes it; the look's ≤ 0.05 rule refuses it).
        let bright: RadialGradient = try Self.gradient(inner: SIMD3<Double>(0.06, 0.030, 0.040))
        let channel: LookError? = Self.lookRefusal(light: light, backdrop: bright, glow: glow)
        #expect(channel == .range(field: "backdrop.inner.r", value: 0.06))
        #expect(channel?.reasonCode == Self.reasonCode)
        if channel == .range(field: "backdrop.inner.r", value: 0.06) { refused += 1 }
        // A NaN in the look's own fields is refused as a range of that field.
        let nanRim: LookError? = Self.lookRefusal(light: light, waterRimPower: .nan, backdrop: backdrop, glow: glow)
        var isNaNRim: Bool = false
        if case .range(field: "waterRimPower", value: let value)? = nanRim { isNaNRim = value.isNaN }
        #expect(isNaNRim, "NaN water rim power: got \(String(describing: nanRim))")
        #expect(refused >= 6, "at least six invalid settings refused exactly (\(refused))")
    }

    @Test func governorLevelsAreTableTiers() throws {
        let table: FountainLookTable = FountainLookTable.standard
        var governor: FrameTimeGovernor = try table.governor(level: 0, budget: 1.0 / 60.0)
        #expect(governor.levelCount == 4)
        var changedAt: [Int] = []
        for frame in 1...40 {
            let before: Int = governor.level
            let after: Int = governor.step(delta: 0.02)
            if after != before { changedAt.append(frame) }
            #expect(Self.tierRefusal(after) == nil, "level \(after) is a tier")
        }
        #expect(changedAt == [30], "a slow trace from tier 0 steps down once, at frame 30")
        #expect(governor.level == 1)
        var slow: FrameTimeGovernor = try table.governor(level: 3, budget: 1.0 / 60.0)
        for _ in 0..<200 { _ = slow.step(delta: 0.02) }
        #expect(slow.level == 3, "tier 3 is the floor")
        var refusedLevel: Bool = false
        do {
            _ = try table.governor(level: 4, budget: 1.0 / 60.0)
        } catch {
            refusedLevel = true
        }
        #expect(refusedLevel, "governor level 4 is refused")
    }

    // MARK: R03-G07-06 T-R03G0706-010 — the selection highlight

    /// The hue angle in degrees 0 … 360 of a colour (0 for a grey).
    static func hueAngle(_ c: SIMD3<Double>) -> Double {
        let hi: Double = max(c.x, c.y, c.z)
        let lo: Double = min(c.x, c.y, c.z)
        guard hi - lo > 1e-12 else { return 0 }
        let d: Double = hi - lo
        var h: Double
        if hi == c.x {
            h = (c.y - c.z) / d
        } else if hi == c.y {
            h = 2 + (c.z - c.x) / d
        } else {
            h = 4 + (c.x - c.y) / d
        }
        h *= 60
        return h < 0 ? h + 360 : h
    }

    /// The angular distance 0 … 180 of two hue angles.
    static func hueDistance(_ a: Double, _ b: Double) -> Double {
        let d: Double = abs(a - b).truncatingRemainder(dividingBy: 360)
        return min(d, 360 - d)
    }

    @Test func highlightZeroIsBitEqualToTheUnhighlightedPath() throws {
        for tier in 0...3 {
            let look: FountainLook = try Self.look(tier)
            let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let viewer: SIMD3<Double> = Self.perpendicular(to: l)
            for partClass in PartClass.allCases {
                for normal in [l, viewer, -l, Self.normalized(l + viewer)] {
                    for (ramp, ripple) in [(0.0, 1.0), (0.7, 1.3)] {
                        let plain: SIMD3<Double> = Self.linear(partClass, normal: normal, toViewer: viewer,
                                                               look: look, ramp: ramp, ripple: ripple)
                        let encoded: SIMD3<Double> = Self.color(partClass, normal: normal, toViewer: viewer,
                                                                look: look, ramp: ramp, ripple: ripple)
                        for gain in [0.0, -1.0, Double.nan, -Double.infinity] {
                            let zero: SIMD3<Double> = Self.linear(partClass, normal: normal, toViewer: viewer,
                                                                  look: look, ramp: ramp, ripple: ripple,
                                                                  highlight: gain)
                            #expect(plain == zero, "tier \(tier) \(partClass) gain \(gain)")
                            let zeroEncoded: SIMD3<Double> = Self.color(partClass, normal: normal, toViewer: viewer,
                                                                        look: look, ramp: ramp, ripple: ripple,
                                                                        highlight: gain)
                            #expect(encoded == zeroEncoded, "tier \(tier) \(partClass) gain \(gain)")
                        }
                    }
                }
            }
        }
    }

    @Test func highlightBrightensEveryClassTowardsItsRoleUnderTheRaisedCap() throws {
        var minimumAdded: Double = Double.infinity
        var saturated: [String] = []
        for tier in 0...3 {
            let look: FountainLook = try Self.look(tier)
            let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let viewer: SIMD3<Double> = Self.perpendicular(to: l)
            for partClass in PartClass.allCases {
                let plain: SIMD3<Double> = Self.linear(partClass, normal: -l, toViewer: viewer, look: look)
                let lit: SIMD3<Double> = Self.linear(partClass, normal: -l, toViewer: viewer, look: look,
                                                     highlight: 0.5)
                let label: String = "tier \(tier) \(partClass)"
                let roleColour: SIMD3<Double> = FountainShading.highlightRole(partClass, look: look)
                if Self.cap(of: partClass) == nil && Self.luminance(plain + roleColour * 0.5) >= 1 {
                    // Over white (a passed crown): the role at full saturation, visibly different once encoded.
                    let peak: Double = max(roleColour.x, roleColour.y, roleColour.z)
                    #expect(lit == roleColour / peak, "\(label): the saturated role")
                    let plainEncoded: SIMD3<Double> = Self.color(partClass, normal: -l, toViewer: viewer, look: look)
                    let litEncoded: SIMD3<Double> = Self.color(partClass, normal: -l, toViewer: viewer, look: look,
                                                               highlight: 0.5)
                    #expect(Self.difference(litEncoded, plainEncoded) >= 0.05, "\(label): visibly different")
                    saturated.append("\(tier):\(partClass)")
                    continue
                }
                #expect(Self.luminance(lit) > Self.luminance(plain), "\(label): brighter")
                #expect(Self.hueDistance(Self.hueAngle(lit - plain), Self.hueAngle(roleColour)) <= 15,
                        "\(label): the added light keeps the role's hue")
                let addedLuminance: Double = Self.luminance(lit) - Self.luminance(plain)
                if Self.luminance(roleColour) >= 0.10 {
                    #expect(addedLuminance >= 0.05, "\(label): adds \(addedLuminance) ≥ 0.05")
                    minimumAdded = min(minimumAdded, addedLuminance)
                }
                if let classCap = Self.cap(of: partClass) {
                    let raised: Double = SelectionHighlight<Int>.raisedCap(classCap)
                    #expect(raised == max(classCap, SelectionHighlight<Int>.cap))
                    #expect(Self.luminance(lit) <= raised + 1e-12, "\(label): within the raised cap")
                }
                let encoded: SIMD3<Double> = Self.color(partClass, normal: -l, toViewer: viewer, look: look,
                                                        highlight: 0.5)
                #expect(LightPlane.inUnitRange(encoded), "\(label): \(encoded)")
            }
        }
        print("PROBE fountain-highlight-min-added \(minimumAdded) saturated \(saturated)")
    }
}
