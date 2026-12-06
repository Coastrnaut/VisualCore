// GradientLocksmithLookTests — feature R03-G06-05 T-R03G0605-009, 013, 015, 017 and 020 (agent D)
// (FR-R03G0605-001 … 006, 008, 009, 012; SC-R03G0605-003, 004, 006, 007; spec US1 … US5 and edge cases;
// data-model.md; research D2 … D8; contracts/look.md; analyze A1, A4). Checked:
// - T-009, the CPU shading twin `LockShading`: zero vectors give no NaN; over a 64 × 64 grid of normal and view angles
//   in the key light's plane (0 … π each), every hue and several beats and arc positions, on every tier, the linear
//   luminance of glass, silver, gold, stem, dim, belt and hubClosed stays at or below its cap (every cap ≤ 0.25) and
//   sampled encoded outputs lie in 0 … 1; ring and hubOpen exceed the glow threshold 0.55 (Rec. 709 luma of the
//   encoded colour, the glow's own measure) for every hue at a face-on normal; a part facing away from the key light
//   keeps its ambient term (> 0); the glass rim is brighter than its face-on centre; at filmStrength 0 the glass
//   equals the research D2 formula without the sheen term; the backdrop equals `RadialGradient.color(at:)`; the class
//   means over the probe's 64 normals keep SC-002's order (`PROBE twin-order`).
// - T-013, codes and hues over the 200 curriculum scenes (100 levels × start and target offsets; detail row 0 for
//   all and rows 0 … 3 for gl-001, gl-021, gl-041, gl-061 and gl-081; one `LockSceneCache` per level, each scene
//   compiled once per row): every wheel copy keeps positions, normals, indices and uv.y; its codes are S runs of one
//   block's vertex count (built here from the shared `MeshOutline.annularSector` and `Mesh.flatPrism` with the
//   compiler's constants, and equal to `LockPartCodes.blockVertices`) with codes (j + r_w) mod S + 1 in sector order,
//   then code 0 for the handle or teeth (none on a fixed wheel), written as code ÷ 16 and decoded by the shared
//   `VertexCode.code(uvx:scale:)`; every code p + 1 vertex lies within the angular span of spoke p (block half
//   0.45 of a sector plus the half gap 0.05; code-0 vertices skipped, analyze A4); the pins copy is P runs of one
//   peg's vertex count (`Mesh.revolution` of the peg profile, equal to `pegVertices`) with codes 1 … P at scale 64;
//   belt copies have cap fans at uv.y 0 and 1 and keep their rings; the hub has no copy; `codedParts` agrees with the
//   per-part calls and reports no reason; `wheelHues` equal `GradientLocksmithLock.shown` for every (wheel, spoke),
//   the R03-G06-04 part's `hues`, padded with 0 to 12; a wheel or pins mesh with one vertex removed throws
//   `.codes(part:)` and `codedParts` then names it and draws it with code 0 (`PROBE code-sweep`).
// - T-015, states over the same 200 scenes: held, glow, dim, packed and open follow `GradientLocksmithLock.judge`
//   (data-model.md §LockPinUniforms); every target holds every pin and opens; some start leaves a pin unheld
//   (counted, `PROBE states`); the twin's dim peg stays ≤ 0.25, below the glow's soft start, and has no gain term.
// - T-017: every glowing tier's graph validates at 1,290 × 2,796 and 2,048 × 2,732 within the default quota; Reduce
//   Flashing halves the intensity and appends the flash limit; tier 3 has no graph; over one beat period (480) the
//   shared belt gain changes per frame by at most `TravellingWave.maxStep` at a fixed position, the twin's belt
//   luminance by at most luminance(amber) times it (the cap is 1-Lipschitz in luminance) and stays ≤ 0.25; at tier 3
//   there is no travelling pulse (equal along the belt at every beat, within core · (1 ± rhythm)).
// - T-020: the look digest is pinned (`PROBE look-digest <hex>`; fails while the constant is "RECORD"); the encoding's
//   header and line count; the standard table holds the data-model values; `look(tier: 4)` is refused; at least six
//   invalid settings are refused with their exact errors and "r3-g06.look"; the governor's levels are tiers and a
//   slow trace from tier 0 reaches tier 1 at frame 30.
// - R03-G06-06 T-R03G0606-013 (lead): `highlight:` 0 (and every non-positive or non-finite gain) is bit-equal to the
//   unhighlighted path on every class; a gain of 0.5 brightens every class, adds light of the class's role hue
//   (within 15°), adds at least 0.05 luminance where the role is bright enough, and keeps every capped class within
//   `SelectionHighlight.raisedCap` (`PROBE highlight-min-added`).
// Explicit types, plain loops, no randomness, no time assertion, no rendering.
//
// API assumptions beyond contracts/look.md (each call of an assumed shape goes through one helper below, so a
// different spelling is a one-line change):
// - `LockShading.linear(class:normal:toViewer:look:hue:arc:beat:)` and `.color(…)` with the same labels return
//   SIMD3<Double>; `hue` is the hue step the class shows (glass hues[p], ring outer, dim (inner + δ) mod 12).
// - `LockLookError` is Equatable with `reasonCode`; `.codes(part:)` names the part "<kind> <index>" ("wheel 1",
//   "pins 0"), as the scene's `.mesh(part:)`.
// - As Color Alchemy Spires' `SpireLook`: `LockLook.light(keyLight:keyIntensity:ambientSky:ambientGround:
//   specularPower:specularIntensity:)` maps the shared light's refusal to "light.<field>" (a NaN key intensity is
//   refused by `LitLight` before a look exists) and `LockLook.glow(threshold:knee:intensity:radius:quality:)` maps
//   the shared glow's refusal to "glow.<field>" (an intensity of 1.6 is refused by `GlowSetting` itself); a backdrop
//   channel above 0.05 is refused as "backdrop.inner.r".
// - Aligned with agent C's draft: `LockPartCodes.coded(_:level:offsets:detail:)`; `blockVertices` and `pegVertices`
//   throw `LockLookError`; `LockPinUniforms` has `held`, `glow`, `dim`, `packed` (`pinSlots` 60), `open`,
//   `wheelHues` (`hueSlots` 12) and `wheelMetals` (1 gold for a geared wheel, else 0).
// - The belt's uv.x is not checked: research D3 leaves it untouched, the spec's clarification calls it code 0, and
//   the belt program does not read it.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreTestSupport
import VisualCoreScenes
import VisualCoreShaderSource
import VisualCoreDiagnostics
import VisualCoreEffectsGraph
import VisualCoreParameters
import GradientLocksmithCore
@testable import GradientLocksmithScene

/// The look tests of Gradient Locksmith (R03-G06-05): shading twin, part codes and hues, pin states, glow and pulse,
/// digest, refusals and governor.
@Suite struct GradientLocksmithLookTests {
    typealias LookError = LockLookError
    typealias Level = GradientLocksmithLevel
    typealias Snapshot = LockSceneSnapshot
    typealias Entry = LockCurriculumEntry
    typealias PartClass = LockPartClass
    typealias SceneCompiler = GradientLocksmithSceneCompiler
    typealias Lock = GradientLocksmithLock

    /// The look reason code of every refusal.
    static let reasonCode: String = "r3-g06.look"
    /// The pinned digest of `LockLookTable.standard` (T-R03G0605-021 pins it after two agreeing host runs).
    static let pinnedDigest: String = "7c78e9c19f0e5d45f2d3789e86b3541e17818a8728794b2e9985bc1e21fc4e8b"
    /// Grid cells per axis of the twin sweep.
    static let gridSize: Int = 64
    /// The highest non-emissive cap and the glow's soft-start floor.
    static let highestCap: Double = 0.25
    /// The glow threshold and soft start of every glowing tier (0.55 · (1 − 0.5)).
    static let glowThreshold: Double = 0.55
    static let glowSoftStart: Double = 0.275
    /// The comparison tolerance of the twin against its formulas.
    static let twinTolerance: Double = 1e-12
    /// The hue steps of the wheel.
    static let hues: [Int] = Array(0..<12)
    /// The nine twin classes in raw-value order (data-model.md §LockPartClass).
    static let allClasses: [PartClass] = [.glass, .silver, .gold, .stem, .ring, .dim, .belt, .hubOpen, .hubClosed]
    /// The capped classes that take neither a hue nor a beat.
    static let metalClasses: [PartClass] = [.silver, .gold, .stem, .hubClosed]
    /// The code scales of wheels and pins, the pin uniform length and the wheel hue uniform length (research D3, D4).
    static let wheelScale: Int = 16
    static let pinScale: Int = 64
    static let uniformPins: Int = 60
    static let uniformHues: Int = 12
    /// The catalog indices of the still levels gl-001, gl-021, gl-041, gl-061 and gl-081.
    static let stillIndices: [Int] = [0, 20, 40, 60, 80]
    /// The film, pulse and rhythm strengths of tiers 0 … 3 (data-model.md §LockLook).
    static let filmStrengths: [Double] = [0.40, 0.40, 0.25, 0]
    static let pulseAmplitudes: [Double] = [0.30, 0.30, 0.20, 0]
    static let rhythmAmplitudes: [Double] = [0.10, 0.10, 0.08, 0.08]
    /// The glow intensities, radii and qualities of tiers 0 … 2.
    static let glowIntensities: [Double] = [1.0, 0.9, 0.8]
    static let glowRadii: [Int] = [8, 6, 4]
    static let glowQualities: [Int] = [0, 0, 1]
    /// The standard backdrop (data-model.md).
    static let backdropInner: SIMD3<Double> = SIMD3<Double>(0.020, 0.025, 0.050)
    static let backdropOuter: SIMD3<Double> = SIMD3<Double>(0.003, 0.004, 0.010)
    static let backdropRadius: Double = 1
    static let backdropFalloff: Double = 1.5
    /// The probe's fixed view (from above and in front), unnormalised.
    static let probeView: SIMD3<Double> = SIMD3<Double>(0, 0.6, 0.8)

    // MARK: Helpers — colour

    /// The twin's linear colour before the fit and encode (the only call of `LockShading.linear`).
    static func linear(_ partClass: PartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>, look: LockLook,
                       hue: Int = 0, arc: Double = 0, beat: Int = 0) -> SIMD3<Double> {
        LockShading.linear(class: partClass, normal: normal, toViewer: toViewer, look: look, hue: hue, arc: arc,
                           beat: beat)
    }

    /// The twin's sRGB colour (the only call of `LockShading.color`).
    static func color(_ partClass: PartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>, look: LockLook,
                      hue: Int = 0, arc: Double = 0, beat: Int = 0) -> SIMD3<Double> {
        LockShading.color(class: partClass, normal: normal, toViewer: toViewer, look: look, hue: hue, arc: arc,
                          beat: beat)
    }

    /// Rec. 709 luminance (of a linear colour, or of encoded channels for the glow's luma).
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

    /// The angle of grid index `i`: π · i / 63 (front and back of the light).
    static func gridAngle(_ i: Int) -> Double {
        LightPlane.gridAngle(i, span: Double.pi, count: gridSize)
    }

    /// The look of `tier` from the standard table.
    static func look(_ tier: Int) throws(LookError) -> LockLook {
        try LockLookTable.standard.look(tier: tier)
    }

    /// The shared travelling-wave gain of `look`'s belt at arc fraction `s` and `beat`.
    static func sharedGain(_ look: LockLook, s: Double, beat: Int) -> Double {
        TravellingWave.gain(core: look.beltCore, wave: look.pulseAmplitude, length: look.pulseLength,
                            rhythm: look.rhythmAmplitude, position: s, beat: beat, period: look.beatPeriod)
    }

    /// The shared per-frame gain bound of `look`'s belt.
    static func sharedBound(_ look: LockLook) -> Double {
        TravellingWave.maxStep(core: look.beltCore, wave: look.pulseAmplitude, length: look.pulseLength,
                               rhythm: look.rhythmAmplitude, period: look.beatPeriod)
    }

    /// The linear wheel colour of hue step `hue` (wrapped into 0 … 11).
    static func wheel(_ hue: Int) -> SIMD3<Double> {
        HueWheel.z12.linear(step: Double(((hue % 12) + 12) % 12))
    }

    /// The linear luminance cap of a capped class; nil for the emissive ring and open hub.
    static func cap(of partClass: PartClass) -> Double? {
        switch partClass {
        case .glass: return LockShading.glassCap
        case .silver, .gold, .stem, .hubClosed: return LockShading.metalCap
        case .dim: return LockShading.dimCap
        case .belt: return LockShading.beltCap
        case .ring, .hubOpen: return nil
        }
    }

    /// The research D2 glass formula without the sheen term, recomputed from the shared functions.
    static func glassWithoutSheen(normal: SIMD3<Double>, toViewer: SIMD3<Double>, look: LockLook,
                                  hue: Int) -> SIMD3<Double> {
        let base: SIMD3<Double> = LitShading.base(normal: normal, toViewer: toViewer, light: look.light)
        let spec: SIMD3<Double> = SIMD3<Double>(repeating: LitShading.specular(normal: normal, toViewer: toViewer,
                                                                               light: look.light))
        let tint: SIMD3<Double> = LockShading.glassWhite + (wheel(hue) - LockShading.glassWhite) * look.glassTint
        let rim: Double = (try? SurfaceShading.rimEmission(normal: normal, toViewer: toViewer,
                                                           power: look.glassRimPower,
                                                           intensity: look.glassRimIntensity)) ?? 0
        return LitShading.capLuminance(tint * LockShading.glassAlbedo * base + spec + tint * rim,
                                       cap: LockShading.glassCap)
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

    /// The mean linear luminance of `partClass` at `hue` over the probe normals.
    static func probeMean(_ partClass: PartClass, look: LockLook, hue: Int) -> Double {
        var sum: Double = 0
        for normal in probeNormals {
            sum += luminance(linear(partClass, normal: normal, toViewer: probeView, look: look, hue: hue))
        }
        return sum / Double(probeNormals.count)
    }

    // MARK: Helpers — refusals

    /// The standard light of data-model.md with an optional key intensity.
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

    /// The tier-0 look of data-model.md with fields changed (the only call of the look initializer).
    static func makeLook(tier: Int = 0, light: LitLight, glassRimPower: Double = 2.5, filmIndex: Double = 1.45,
                         filmStrength: Double = 0.40, beltCore: Double = 0.15, beatPeriod: Int = 480,
                         backdrop: RadialGradient, glow: GlowSetting?) throws(LookError) -> LockLook {
        try LockLook(tier: tier, light: light, glassRimPower: glassRimPower, glassRimIntensity: 0.35, glassTint: 0.7,
                     filmThickness: 420, filmIndex: filmIndex, filmStrength: filmStrength, pegCore: 1.6,
                     hubCore: 2.0, beltCore: beltCore, pulseLength: 0.25, pulseAmplitude: 0.30,
                     rhythmAmplitude: 0.10, beatPeriod: beatPeriod, backdrop: backdrop, glow: glow)
    }

    /// The refusal of `makeLook` with the given changes, or nil when it succeeds.
    static func lookRefusal(tier: Int = 0, light: LitLight, glassRimPower: Double = 2.5, filmIndex: Double = 1.45,
                            beltCore: Double = 0.15, beatPeriod: Int = 480, backdrop: RadialGradient,
                            glow: GlowSetting?) -> LookError? {
        do {
            _ = try makeLook(tier: tier, light: light, glassRimPower: glassRimPower, filmIndex: filmIndex,
                             beltCore: beltCore, beatPeriod: beatPeriod, backdrop: backdrop, glow: glow)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of `LockLook.glow`, or nil when it succeeds (the only call of `LockLook.glow`).
    static func glowRefusal(threshold: Double = 0.55, knee: Double = 0.5, intensity: Double = 1.0,
                            radius: Int = 8, quality: Int = 0) -> LookError? {
        do {
            _ = try LockLook.glow(threshold: threshold, knee: knee, intensity: intensity, radius: radius,
                                  quality: quality)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of `LockLook.light` with key intensity `keyIntensity`, or nil (the only call of `LockLook.light`).
    static func lightRefusal(keyIntensity: Double) -> LookError? {
        do {
            _ = try LockLook.light(keyLight: SIMD3<Double>(0.35, -0.45, 0.82), keyIntensity: keyIntensity,
                                   ambientSky: SIMD3<Double>(0.10, 0.11, 0.14),
                                   ambientGround: SIMD3<Double>(0.03, 0.03, 0.04), specularPower: 48,
                                   specularIntensity: 0.35)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of `LockLookTable.standard.look(tier:)`, or nil when it succeeds.
    static func tierRefusal(_ tier: Int) -> LookError? {
        do {
            _ = try LockLookTable.standard.look(tier: tier)
            return nil
        } catch {
            return error
        }
    }

    // MARK: Helpers — catalog, shapes and codes

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<LockCurriculum, LockCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
    static func loadCatalog() -> Result<LockCurriculum, LockCurriculumError> {
        do {
            return .success(try LockCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The bundled curriculum, or its load error.
    static func catalog() throws -> LockCurriculum {
        try loaded.get()
    }

    /// The detail row `row`, or row 0 when it is missing.
    static func detail(_ row: Int) -> LockSceneDetail {
        let table: [LockSceneDetail] = LockSceneDetail.table
        return row >= 0 && row < table.count ? table[row] : table[0]
    }

    /// The vertex count of one block of wheel `wheel` at `detail`: the compiler's annular sector (90 % of a sector,
    /// the row's arc steps) as a flat prism of the kind's height (−1 when it does not build).
    static func blockCount(_ level: Level, wheel: Int, detail: LockSceneDetail) -> Int {
        let inner: Double = SceneCompiler.innerRadius(wheel: wheel)
        let half: Double = SceneCompiler.blockShare * (2 * Double.pi / Double(level.sectors)) / 2
        let depth: Double = SceneCompiler.height(level.wheels[wheel].kind)
        do {
            let outline: [Vec2] = try MeshOutline.annularSector(inner: inner, outer: inner + SceneCompiler.ringWidth,
                                                                from: Double.pi / 2 - half,
                                                                to: Double.pi / 2 + half, steps: detail.arcSteps)
            return try Mesh.flatPrism(outline: outline, depth: depth, centre: Vec3(0, depth / 2, 0)).positions.count
        } catch {
            return -1
        }
    }

    /// The vertex count of one tooth of wheel `wheel` (one arc step, never reduced; −1 when it does not build).
    static func toothCount(_ level: Level, wheel: Int) -> Int {
        let inner: Double = SceneCompiler.innerRadius(wheel: wheel)
        let half: Double = SceneCompiler.toothShare * (2 * Double.pi / Double(level.sectors)) / 2
        do {
            let outline: [Vec2] = try MeshOutline.annularSector(inner: inner + SceneCompiler.toothInner,
                                                                outer: inner + SceneCompiler.toothOuter,
                                                                from: Double.pi / 2 - half,
                                                                to: Double.pi / 2 + half, steps: 1)
            return try Mesh.flatPrism(outline: outline, depth: SceneCompiler.toothDepth,
                                      centre: Vec3(0, SceneCompiler.toothCentre, 0)).positions.count
        } catch {
            return -1
        }
    }

    /// The handle sphere's vertex count at `detail` (−1 when it does not build).
    static func sphereCount(_ detail: LockSceneDetail) -> Int {
        do {
            return try Mesh.sphere(centre: Vec3(0, 0, 0), radius: SceneCompiler.handleRadius,
                                   segments: detail.sphereSegments).positions.count
        } catch {
            return -1
        }
    }

    /// One peg's vertex count at `detail` (−1 when it does not build).
    static func pegCount(_ detail: LockSceneDetail) -> Int {
        do {
            return try Mesh.revolution(profile: SceneCompiler.pegProfile,
                                       segments: detail.revolutionSegments).positions.count
        } catch {
            return -1
        }
    }

    /// The handle or teeth vertex count of wheel `wheel` after its S blocks: fixed 0, free one sphere, geared S teeth.
    static func restCount(_ level: Level, wheel: Int, detail: LockSceneDetail) -> Int {
        switch level.wheels[wheel].kind {
        case .fixed: return 0
        case .free: return sphereCount(detail)
        case .geared: return level.sectors * toothCount(level, wheel: wheel)
        }
    }

    /// The coded copy of `part` (the only call of `LockPartCodes.coded`).
    static func coded(_ part: LockScenePart, _ level: Level, _ offsets: LockOffsets,
                      _ detail: LockSceneDetail) throws(LookError) -> Mesh? {
        try LockPartCodes.coded(part, level: level, offsets: offsets, detail: detail)
    }

    /// The code of a written uv.x at `scale` (the only call of `VertexCode.code`).
    static func code(_ uvx: Double, scale: Int) -> Int {
        VertexCode.code(uvx: uvx, scale: scale)
    }

    /// `LockPartCodes.blockVertices` (the only call), −1 when refused.
    static func contractBlockVertices(_ level: Level, wheel: Int, detail: LockSceneDetail) -> Int {
        do throws(LookError) {
            return try LockPartCodes.blockVertices(level: level, wheel: wheel, detail: detail)
        } catch {
            return -1
        }
    }

    /// `LockPartCodes.pegVertices` (the only call), −1 when refused.
    static func contractPegVertices(_ detail: LockSceneDetail) -> Int {
        do throws(LookError) {
            return try LockPartCodes.pegVertices(detail: detail)
        } catch {
            return -1
        }
    }

    /// The uniforms of `level` at `offsets` (the only call of `LockPinUniforms.init`).
    static func uniforms(_ level: Level, _ offsets: LockOffsets) -> LockPinUniforms {
        LockPinUniforms(level: level, offsets: offsets)
    }

    /// The part of `kind` and `index` in `parts`, or nil.
    static func part(_ parts: [LockScenePart], _ kind: LockPartKind, _ index: Int) -> LockScenePart? {
        for candidate in parts where candidate.kind == kind && candidate.index == index { return candidate }
        return nil
    }

    /// `snapshot` with `replacement` in place of the part of the same kind and index.
    static func replacing(_ snapshot: Snapshot, with replacement: LockScenePart) -> Snapshot {
        var parts: [LockScenePart] = []
        for candidate in snapshot.parts {
            if candidate.kind == replacement.kind && candidate.index == replacement.index {
                parts.append(replacement)
            } else {
                parts.append(candidate)
            }
        }
        return Snapshot(levelFingerprint: snapshot.levelFingerprint, offsets: snapshot.offsets, tier: snapshot.tier,
                        detailTier: snapshot.detailTier, parts: parts, pins: snapshot.pins,
                        vertexCount: snapshot.vertexCount, drawCalls: snapshot.drawCalls,
                        boundsCentre: snapshot.boundsCentre, boundsRadius: snapshot.boundsRadius)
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

    /// True when `error` is `.codes(part: name)`.
    static func isCodes(_ error: LookError?, part name: String) -> Bool {
        if case .codes(part: let found)? = error { return found == name }
        return false
    }

    /// The angle of a world point clockwise from −z, as `spokeAngle` measures it: atan2(x, −z).
    static func pointAngle(_ p: Vec3) -> Double {
        atan2(p.x, -p.z)
    }

    // MARK: Helpers — the 200-scene sweep

    /// What one (level, offsets) of the sweep showed over its detail rows, without its meshes.
    struct SweepRecord: Sendable {
        /// "<id> <start|target>".
        let label: String
        let isTarget: Bool
        /// The compile error, or nil.
        let failure: String?
        /// The first code and hue problems found (at most 8), empty when the scene is correct.
        let problems: [String]
        /// The first state problems found (at most 8), empty when the states are correct.
        let stateProblems: [String]
        /// Snapshots, wheel parts and coded vertices checked.
        let snapshots: Int
        let wheels: Int
        let vertices: Int
        /// The largest angular distance of a coded block vertex from its spoke, in sectors.
        let worstSpokeDistance: Double
        /// Pins, unheld pins and whether the lock is open.
        let pins: Int
        let unheld: Int
        let open: Bool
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

    /// Checks the 200 scenes, one job per level (one `LockSceneCache`, one compile per scene and row).
    static func buildSweep() -> [SweepRecord] {
        guard let curriculum = try? loaded.get() else { return [] }
        let entries: [Entry] = curriculum.entries
        let box: SweepBox = SweepBox(count: entries.count * 2)
        DispatchQueue.concurrentPerform(iterations: entries.count) { (index: Int) in
            let entry: Entry = entries[index]
            var cache: LockSceneCache = LockSceneCache(level: entry.level)
            let rows: [Int] = stillIndices.contains(index) ? [0, 1, 2, 3] : [0]
            let settings: [(String, LockOffsets)] = [("start", entry.level.startOffsets), ("target", entry.target)]
            for (offset, setting) in settings.enumerated() {
                box.set(index * 2 + offset, sweepRecord(entry.level, name: setting.0, offsets: setting.1, rows: rows,
                                                        cache: &cache))
            }
        }
        return box.all()
    }

    /// Mutable counters of one sweep record.
    struct Tally {
        var problems: [String] = []
        var stateProblems: [String] = []
        var snapshots: Int = 0
        var wheels: Int = 0
        var vertices: Int = 0
        var worstSpokeDistance: Double = 0

        mutating func note(_ text: String) {
            if problems.count < 8 { problems.append(text) }
        }

        mutating func noteState(_ text: String) {
            if stateProblems.count < 8 { stateProblems.append(text) }
        }
    }

    /// One (level, offsets) at each detail row of `rows`: part codes and `codedParts`; at the first row the uniforms
    /// and states.
    static func sweepRecord(_ level: Level, name: String, offsets: LockOffsets, rows: [Int],
                            cache: inout LockSceneCache) -> SweepRecord {
        let label: String = "\(level.id) \(name)"
        let isTarget: Bool = name == "target"
        var tally: Tally = Tally()
        var unheld: Int = 0
        var open: Bool = false
        for row in rows {
            let snapshot: Snapshot
            do {
                snapshot = try cache.snapshot(offsets: offsets, tier: row)
            } catch {
                return SweepRecord(label: label, isTarget: isTarget, failure: "compile tier \(row): \(error)",
                                   problems: [], stateProblems: [], snapshots: 0, wheels: 0, vertices: 0,
                                   worstSpokeDistance: 0, pins: level.pins.count, unheld: 0, open: false)
            }
            tally.snapshots += 1
            let rowLabel: String = "\(label) tier \(row) row \(snapshot.detailTier)"
            let shape: LockSceneDetail = detail(snapshot.detailTier)
            for original in snapshot.parts {
                let partName: String = "\(rowLabel) \(original.kind.rawValue) \(original.index)"
                switch original.kind {
                case .wheel:
                    checkWheel(original, level: level, offsets: offsets, detail: shape, name: partName,
                               tally: &tally)
                case .pins:
                    checkPins(original, level: level, offsets: offsets, detail: shape, name: partName,
                              tally: &tally)
                case .belt:
                    checkBelt(original, level: level, offsets: offsets, detail: shape, name: partName,
                              tally: &tally)
                case .hub:
                    checkHub(original, level: level, offsets: offsets, detail: shape, name: partName,
                             tally: &tally)
                }
            }
            checkCodedParts(snapshot, level: level, offsets: offsets, detail: shape, label: rowLabel,
                            tally: &tally)
            if row == rows[0] {
                let state: (unheld: Int, open: Bool) = checkUniforms(snapshot, level: level, offsets: offsets,
                                                                     label: rowLabel, tally: &tally)
                unheld = state.unheld
                open = state.open
            }
        }
        return SweepRecord(label: label, isTarget: isTarget, failure: nil, problems: tally.problems,
                           stateProblems: tally.stateProblems, snapshots: tally.snapshots, wheels: tally.wheels,
                           vertices: tally.vertices, worstSpokeDistance: tally.worstSpokeDistance,
                           pins: level.pins.count, unheld: unheld, open: open)
    }

    /// A wheel copy: geometry kept, S runs of one block's count with codes (j + r_w) mod S + 1, the rest code 0;
    /// every coded vertex within its spoke's span (block half plus half gap: half a sector).
    static func checkWheel(_ original: LockScenePart, level: Level, offsets: LockOffsets, detail: LockSceneDetail,
                           name: String, tally: inout Tally) {
        tally.wheels += 1
        let sectors: Int = level.sectors
        let wheel: Int = original.index
        let turn: Int = wheel < offsets.wheels.count ? offsets.wheels[wheel] : 0
        let block: Int = blockCount(level, wheel: wheel, detail: detail)
        let rest: Int = restCount(level, wheel: wheel, detail: detail)
        let contract: Int = contractBlockVertices(level, wheel: wheel, detail: detail)
        if contract != block { tally.note("\(name): blockVertices \(contract), the shared shapes give \(block)") }
        let a: Mesh = original.mesh
        if block < 1 || rest < 0 || a.positions.count != sectors * block + rest {
            tally.note("\(name): \(a.positions.count) vertices, expected S · \(block) + \(rest)")
            return
        }
        let copy: Mesh?
        do throws(LookError) {
            copy = try coded(original, level, offsets, detail)
        } catch {
            tally.note("\(name): refused: \(error)")
            return
        }
        guard let c = copy else {
            tally.note("\(name): no coded copy")
            return
        }
        if c.positions != a.positions || c.normals != a.normals || c.indices != a.indices {
            tally.note("\(name): positions, normals or indices changed")
            return
        }
        if c.uvs.count != a.uvs.count {
            tally.note("\(name): \(c.uvs.count) uvs for \(a.uvs.count)")
            return
        }
        let sectorAngle: Double = 2 * Double.pi / Double(sectors)
        for v in 0..<c.uvs.count {
            let j: Int = v / block
            let expected: Int = j < sectors ? (j + turn) % sectors + 1 : 0
            let uvx: Double = c.uvs[v].x
            if uvx != VertexCode.value(code: expected, scale: wheelScale) {
                tally.note("\(name) vertex \(v): uv.x \(uvx), expected code \(expected)")
            }
            if code(uvx, scale: wheelScale) != expected {
                tally.note("\(name) vertex \(v): decoded \(code(uvx, scale: wheelScale)) ≠ \(expected)")
            }
            if c.uvs[v].y != a.uvs[v].y { tally.note("\(name) vertex \(v): uv.y changed") }
            if expected > 0 {
                let spoke: Double = SceneCompiler.spokeAngle(expected - 1, sectors: sectors)
                let distance: Double = abs(Foundation.remainder(pointAngle(a.positions[v]) - spoke, 2 * Double.pi))
                tally.worstSpokeDistance = max(tally.worstSpokeDistance, distance / sectorAngle)
                if distance > 0.5 * sectorAngle + 1e-9 {
                    tally.note("\(name) vertex \(v): \(distance / sectorAngle) sectors from spoke \(expected - 1)")
                }
            }
        }
        tally.vertices += c.uvs.count
    }

    /// The pins copy: geometry kept, P runs of one peg's count with codes 1 … P at scale 64.
    static func checkPins(_ original: LockScenePart, level: Level, offsets: LockOffsets, detail: LockSceneDetail,
                          name: String, tally: inout Tally) {
        let peg: Int = pegCount(detail)
        let contract: Int = contractPegVertices(detail)
        if contract != peg { tally.note("\(name): pegVertices \(contract), the shared revolution gives \(peg)") }
        let a: Mesh = original.mesh
        if peg < 1 || a.positions.count != level.pins.count * peg {
            tally.note("\(name): \(a.positions.count) vertices, expected P · \(peg)")
            return
        }
        let copy: Mesh?
        do throws(LookError) {
            copy = try coded(original, level, offsets, detail)
        } catch {
            tally.note("\(name): refused: \(error)")
            return
        }
        guard let c = copy else {
            tally.note("\(name): no coded copy")
            return
        }
        if c.positions != a.positions || c.normals != a.normals || c.indices != a.indices {
            tally.note("\(name): positions, normals or indices changed")
            return
        }
        if c.uvs.count != a.uvs.count {
            tally.note("\(name): \(c.uvs.count) uvs for \(a.uvs.count)")
            return
        }
        for v in 0..<c.uvs.count {
            let expected: Int = v / peg + 1
            let uvx: Double = c.uvs[v].x
            if uvx != VertexCode.value(code: expected, scale: pinScale) {
                tally.note("\(name) vertex \(v): uv.x \(uvx), expected code \(expected)")
            }
            if code(uvx, scale: pinScale) != expected {
                tally.note("\(name) vertex \(v): decoded \(code(uvx, scale: pinScale)) ≠ \(expected)")
            }
            if c.uvs[v].y != a.uvs[v].y { tally.note("\(name) vertex \(v): uv.y changed") }
        }
        tally.vertices += c.uvs.count
    }

    /// A belt copy: two capped two-point tubes of 4 (sides + 1) vertices each; rings keep uv.y, the first cap fan
    /// gets uv.y 0 and the second 1; geometry kept.
    static func checkBelt(_ original: LockScenePart, level: Level, offsets: LockOffsets, detail: LockSceneDetail,
                          name: String, tally: inout Tally) {
        let stride: Int = detail.tubeSides + 1
        let a: Mesh = original.mesh
        if a.positions.count != 8 * stride {
            tally.note("\(name): \(a.positions.count) vertices, expected 8 (sides + 1)")
            return
        }
        let copy: Mesh?
        do throws(LookError) {
            copy = try coded(original, level, offsets, detail)
        } catch {
            tally.note("\(name): refused: \(error)")
            return
        }
        guard let c = copy else {
            tally.note("\(name): no coded copy")
            return
        }
        if c.positions != a.positions || c.normals != a.normals || c.indices != a.indices {
            tally.note("\(name): positions, normals or indices changed")
            return
        }
        if c.uvs.count != a.uvs.count {
            tally.note("\(name): \(c.uvs.count) uvs for \(a.uvs.count)")
            return
        }
        for v in 0..<c.uvs.count {
            let local: Int = v % (4 * stride)
            let y: Double = c.uvs[v].y
            if local < 2 * stride {
                if y != a.uvs[v].y { tally.note("\(name) ring vertex \(v): uv.y changed") }
            } else if local < 3 * stride {
                if y != 0 { tally.note("\(name) first cap vertex \(v): uv.y \(y)") }
            } else if y != 1 {
                tally.note("\(name) second cap vertex \(v): uv.y \(y)")
            }
        }
        tally.vertices += c.uvs.count
    }

    /// The hub has no coded copy.
    static func checkHub(_ original: LockScenePart, level: Level, offsets: LockOffsets, detail: LockSceneDetail,
                         name: String, tally: inout Tally) {
        do throws(LookError) {
            if try coded(original, level, offsets, detail) != nil { tally.note("\(name): the hub got a coded copy") }
        } catch {
            tally.note("\(name): refused: \(error)")
        }
    }

    /// `codedParts` equals the per-part calls (the hub unchanged) and reports no reason.
    static func checkCodedParts(_ snapshot: Snapshot, level: Level, offsets: LockOffsets, detail: LockSceneDetail,
                                label: String, tally: inout Tally) {
        let result: (parts: [LockScenePart], reason: String?) = LockPartCodes.codedParts(snapshot, level: level)
        if let reason = result.reason { tally.note("\(label): codedParts reason \(reason)") }
        if result.parts.count != snapshot.parts.count {
            tally.note("\(label): \(result.parts.count) coded parts for \(snapshot.parts.count)")
            return
        }
        for k in 0..<snapshot.parts.count {
            let original: LockScenePart = snapshot.parts[k]
            let got: LockScenePart = result.parts[k]
            let name: String = "\(label) \(original.kind.rawValue) \(original.index)"
            if got.kind != original.kind || got.index != original.index || got.hues != original.hues {
                tally.note("\(name): codedParts changed the part's kind, index or hues")
                continue
            }
            let want: Mesh?
            do throws(LookError) {
                want = try coded(original, level, offsets, detail)
            } catch {
                continue
            }
            if got.mesh != (want ?? original.mesh) { tally.note("\(name): codedParts differs from coded") }
        }
    }

    /// Uniforms and states of one scene; returns the unheld pin count and whether the lock is open.
    static func checkUniforms(_ snapshot: Snapshot, level: Level, offsets: LockOffsets, label: String,
                              tally: inout Tally) -> (unheld: Int, open: Bool) {
        let judgement: LockJudgement = Lock.judge(level, offsets: offsets)
        let u: LockPinUniforms = uniforms(level, offsets)
        let count: Int = level.pins.count
        if u.held.count != count || u.glow.count != count || u.dim.count != count || judgement.pins.count != count {
            tally.noteState("\(label): \(u.held.count) held, \(u.glow.count) glow, \(u.dim.count) dim for \(count)")
            return (unheld: 0, open: u.open)
        }
        if u.packed.count != uniformPins { tally.noteState("\(label): \(u.packed.count) packed floats, not 60") }
        var unheld: Int = 0
        for i in 0..<count {
            let state: LockPinState = judgement.pins[i]
            let dim: Int = (state.inner.rawValue + level.pins[i].delta) % 12
            if u.held[i] != state.holds { tally.noteState("\(label) pin \(i): held \(u.held[i]) ≠ \(state.holds)") }
            if u.glow[i] != state.outer.rawValue {
                tally.noteState("\(label) pin \(i): glow \(u.glow[i]) ≠ outer \(state.outer.rawValue)")
            }
            if u.dim[i] != dim { tally.noteState("\(label) pin \(i): dim \(u.dim[i]) ≠ \(dim)") }
            if i < snapshot.pins.count && snapshot.pins[i].holds != state.holds {
                tally.noteState("\(label) pin \(i): the scene record disagrees with judge")
            }
            if i < u.packed.count {
                let want: Float = state.holds ? Float(state.outer.rawValue + 1) : -Float(dim + 1)
                if u.packed[i] != want { tally.noteState("\(label) pin \(i): packed \(u.packed[i]) ≠ \(want)") }
            }
            if !state.holds { unheld += 1 }
        }
        if count < u.packed.count {
            for i in count..<u.packed.count where u.packed[i] != 0 {
                tally.noteState("\(label) packed[\(i)] beyond P is \(u.packed[i])")
            }
        }
        if u.open != judgement.isOpen { tally.noteState("\(label): open \(u.open) ≠ isOpen \(judgement.isOpen)") }
        // Wheel hues: one row of 12 per wheel part, `shown` per spoke, then 0.
        let wheelParts: [LockScenePart] = snapshot.parts.filter { (p: LockScenePart) -> Bool in p.kind == .wheel }
        if u.wheelHues.count != wheelParts.count || wheelParts.count != level.wheels.count {
            tally.note("\(label): \(u.wheelHues.count) wheel hue rows for \(wheelParts.count) wheel parts")
            return (unheld: unheld, open: u.open)
        }
        if u.wheelMetals.count != level.wheels.count {
            tally.note("\(label): \(u.wheelMetals.count) wheel metals for \(level.wheels.count) wheels")
        } else {
            for w in 0..<level.wheels.count where u.wheelMetals[w] != (level.wheels[w].kind == .geared ? 1 : 0) {
                tally.note("\(label) wheel \(w): metal \(u.wheelMetals[w]) (gold only for a geared wheel)")
            }
        }
        for part in wheelParts {
            let w: Int = part.index
            let row: [Int] = u.wheelHues[w]
            var padded: [Int] = part.hues
            while padded.count < uniformHues { padded.append(0) }
            if row != padded { tally.note("\(label) wheel \(w): wheelHues \(row) ≠ part hues \(padded)") }
            if row.count != uniformHues { continue }
            for spoke in 0..<uniformHues {
                let want: Int = spoke < level.sectors
                    ? Lock.shown(level, offsets: offsets, wheel: w, spoke: spoke).rawValue : 0
                if row[spoke] != want { tally.note("\(label) wheel \(w) spoke \(spoke): \(row[spoke]) ≠ \(want)") }
            }
        }
        return (unheld: unheld, open: u.open)
    }

    // MARK: Classes and constants

    @Test func partClassesHaveTheirRawValues() {
        for (index, partClass) in Self.allClasses.enumerated() {
            #expect(partClass.rawValue == index, "\(partClass) has raw value \(index)")
        }
    }

    @Test func shadingConstantsAreTheAgreedValues() {
        #expect(LockShading.headHeight == 0.27, "the head ring starts between the stem top 0.26 and the head 0.28")
        #expect(LockShading.sheenEdgePower == 8)
        #expect(LockPartCodes.wheelScale == Self.wheelScale)
        #expect(LockPartCodes.pinScale == Self.pinScale)
        #expect(LockPinUniforms.pinSlots == Self.uniformPins)
        #expect(LockPinUniforms.hueSlots == Self.uniformHues)
        for partClass in Self.allClasses {
            if let cap = Self.cap(of: partClass) {
                #expect(cap <= Self.highestCap, "\(partClass): cap \(cap) ≤ 0.25")
            }
        }
    }

    // MARK: T-R03G0605-009 — the shading twin

    @Test func zeroVectorsGiveFiniteOutput() throws {
        let zero: SIMD3<Double> = SIMD3<Double>(0, 0, 0)
        let unit: SIMD3<Double> = SIMD3<Double>(0, 0, 1)
        let pairs: [(SIMD3<Double>, SIMD3<Double>)] = [(zero, unit), (unit, zero), (zero, zero)]
        for tier in 0...3 {
            let look: LockLook = try Self.look(tier)
            for partClass in Self.allClasses {
                for (normal, viewer) in pairs {
                    let c: SIMD3<Double> = Self.color(partClass, normal: normal, toViewer: viewer, look: look,
                                                      hue: 5, arc: 0.4, beat: 30)
                    let l: SIMD3<Double> = Self.linear(partClass, normal: normal, toViewer: viewer, look: look,
                                                       hue: 5, arc: 0.4, beat: 30)
                    #expect(LightPlane.inUnitRange(c), "tier \(tier) \(partClass) n=\(normal) v=\(viewer): \(c)")
                    #expect(LightPlane.isFinite(l), "tier \(tier) \(partClass) linear n=\(normal) v=\(viewer): \(l)")
                }
            }
        }
    }

    @Test func cappedClassesStayAtOrBelowTheirCapsOverTheGrid() throws {
        let n: Int = Self.gridSize
        for tier in 0...3 {
            let look: LockLook = try Self.look(tier)
            let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let p: SIMD3<Double> = Self.perpendicular(to: l)
            let period: Int = look.beatPeriod
            let beats: [Int] = [0, period / 4, period / 2, 3 * period / 4]
            let arcs: [Double] = [0, look.pulseLength / 4, 0.5, 1]
            var highest: [PartClass: Double] = [:]
            var outOfRange: Int = 0
            for i in 0..<n {
                let normal: SIMD3<Double> = LightPlane.inPlane(l, p, angle: Self.gridAngle(i))
                for j in 0..<n {
                    let viewer: SIMD3<Double> = LightPlane.inPlane(l, p, angle: Self.gridAngle(j))
                    let sampled: Bool = (i + j) % 4 == 0
                    for partClass in Self.metalClasses {
                        let y: Double = Self.luminance(Self.linear(partClass, normal: normal, toViewer: viewer,
                                                                   look: look))
                        highest[partClass] = max(highest[partClass] ?? 0, y)
                        if sampled && !LightPlane.inUnitRange(Self.color(partClass, normal: normal, toViewer: viewer,
                                                                         look: look)) {
                            outOfRange += 1
                        }
                    }
                    for hue in Self.hues {
                        for partClass in [PartClass.glass, .dim] {
                            let y: Double = Self.luminance(Self.linear(partClass, normal: normal, toViewer: viewer,
                                                                       look: look, hue: hue))
                            highest[partClass] = max(highest[partClass] ?? 0, y)
                        }
                        if sampled {
                            for partClass in [PartClass.glass, .dim, .ring, .hubOpen] {
                                let c: SIMD3<Double> = Self.color(partClass, normal: normal, toViewer: viewer,
                                                                  look: look, hue: hue)
                                if !LightPlane.inUnitRange(c) { outOfRange += 1 }
                            }
                        }
                    }
                    for beat in beats {
                        for arc in arcs {
                            let y: Double = Self.luminance(Self.linear(.belt, normal: normal, toViewer: viewer,
                                                                       look: look, arc: arc, beat: beat))
                            highest[.belt] = max(highest[.belt] ?? 0, y)
                        }
                    }
                }
            }
            #expect(outOfRange == 0, "tier \(tier): every sampled encoded output lies in 0 … 1")
            for partClass in Self.allClasses {
                guard let cap = Self.cap(of: partClass) else { continue }
                let y: Double = highest[partClass] ?? -1
                #expect(y >= 0, "tier \(tier) \(partClass): measured")
                #expect(y <= cap + 1e-9, "tier \(tier) \(partClass): linear luminance \(y) ≤ cap \(cap)")
            }
        }
    }

    @Test func ringAndOpenHubExceedTheGlowThresholdFaceOn() throws {
        let viewer: SIMD3<Double> = Self.normalized(Self.probeView)
        var lowestRing: Double = Double.infinity
        var lowestHub: Double = Double.infinity
        for tier in 0...3 {
            let look: LockLook = try Self.look(tier)
            for hue in Self.hues {
                let ring: Double = Self.luminance(Self.color(.ring, normal: viewer, toViewer: viewer, look: look,
                                                             hue: hue))
                let hub: Double = Self.luminance(Self.color(.hubOpen, normal: viewer, toViewer: viewer, look: look,
                                                            hue: hue))
                #expect(ring > Self.glowThreshold, "tier \(tier) hue \(hue): ring luma \(ring) > 0.55")
                #expect(hub > Self.glowThreshold, "tier \(tier) hue \(hue): open hub luma \(hub) > 0.55")
                lowestRing = min(lowestRing, ring)
                lowestHub = min(lowestHub, hub)
            }
        }
        print("PROBE glow-floor ring=\(lowestRing) hub-open=\(lowestHub)")
    }

    @Test func backFacingLightKeepsTheAmbientTerm() throws {
        for tier in 0...3 {
            let look: LockLook = try Self.look(tier)
            let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let normal: SIMD3<Double> = -l
            let viewer: SIMD3<Double> = Self.perpendicular(to: l)
            for partClass in Self.allClasses {
                let c: SIMD3<Double> = Self.color(partClass, normal: normal, toViewer: viewer, look: look, hue: 7,
                                                  arc: 0.3)
                let y: Double = Self.luminance(Self.linear(partClass, normal: normal, toViewer: viewer, look: look,
                                                           hue: 7, arc: 0.3))
                #expect(LightPlane.inUnitRange(c), "tier \(tier) \(partClass): \(c)")
                #expect(y > 0, "tier \(tier) \(partClass): the ambient term remains (\(y))")
            }
        }
    }

    @Test func glassRimIsBrighterThanItsFaceOnCentre() throws {
        for tier in 0...3 {
            let look: LockLook = try Self.look(tier)
            let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let viewer: SIMD3<Double> = Self.perpendicular(to: l)
            // The rim normal ⟂ the view and ⟂ the light (no diffuse on either sample), facing up rather than down.
            var rimNormal: SIMD3<Double> = Self.normalized(LightPlane.cross(l, viewer))
            if rimNormal.z < 0 { rimNormal = -rimNormal }
            for hue in Self.hues {
                let rim: Double = Self.luminance(Self.linear(.glass, normal: rimNormal, toViewer: viewer, look: look,
                                                             hue: hue))
                let face: Double = Self.luminance(Self.linear(.glass, normal: viewer, toViewer: viewer, look: look,
                                                              hue: hue))
                #expect(rim > face, "tier \(tier) hue \(hue): rim \(rim) > face-on \(face)")
            }
        }
    }

    @Test func glassWithoutFilmIsTheFormulaWithoutTheSheen() throws {
        let tierThree: LockLook = try Self.look(3)
        #expect(tierThree.filmStrength == 0, "tier 3 has no sheen")
        let light: LitLight = try Self.light()
        let backdrop: RadialGradient = try Self.gradient()
        let noFilm: LockLook = try Self.makeLook(light: light, filmStrength: 0, backdrop: backdrop,
                                                 glow: try Self.standardGlow())
        var worst: Double = 0
        for look in [tierThree, noFilm] {
            let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let p: SIMD3<Double> = Self.perpendicular(to: l)
            for i in stride(from: 0, to: Self.gridSize, by: 3) {
                let normal: SIMD3<Double> = LightPlane.inPlane(l, p, angle: Self.gridAngle(i))
                for j in stride(from: 0, to: Self.gridSize, by: 3) {
                    let viewer: SIMD3<Double> = LightPlane.inPlane(l, p, angle: Self.gridAngle(j))
                    for hue in Self.hues {
                        let got: SIMD3<Double> = Self.linear(.glass, normal: normal, toViewer: viewer, look: look,
                                                             hue: hue)
                        let want: SIMD3<Double> = Self.glassWithoutSheen(normal: normal, toViewer: viewer, look: look,
                                                                         hue: hue)
                        worst = max(worst, Self.difference(got, want))
                    }
                }
            }
        }
        print("PROBE glass-no-film worst=\(worst)")
        #expect(worst <= Self.twinTolerance, "at filmStrength 0 the glass is the formula without the sheen (\(worst))")
    }

    @Test func backdropIsTheSharedRadialGradient() throws {
        var qs: [Double] = [-0.5, Double.nan, Double.infinity, 3]
        for k in 0...60 { qs.append(Double(k) / 40) }
        for tier in 0...3 {
            let look: LockLook = try Self.look(tier)
            #expect(look.backdrop.inner == Self.backdropInner, "tier \(tier): inner")
            #expect(look.backdrop.outer == Self.backdropOuter, "tier \(tier): outer")
            #expect(look.backdrop.radius == Self.backdropRadius)
            #expect(look.backdrop.falloff == Self.backdropFalloff)
            for q in qs {
                let got: SIMD3<Double> = LockShading.backdrop(q: q, look: look)
                #expect(got == look.backdrop.color(at: q), "tier \(tier) q \(q): the shared gradient")
                #expect(Self.luminance(got) < 0.05, "tier \(tier) q \(q): backdrop luminance \(Self.luminance(got))")
            }
        }
    }

    @Test func classMeansKeepTheAgreedOrder() throws {
        let look: LockLook = try Self.look(0)
        let hubOpen: Double = Self.probeMean(.hubOpen, look: look, hue: 0)
        let silver: Double = Self.probeMean(.silver, look: look, hue: 0)
        let gold: Double = Self.probeMean(.gold, look: look, hue: 0)
        var ringMin: Double = Double.infinity
        var ringMax: Double = 0
        var glassMin: Double = Double.infinity
        for hue in Self.hues {
            let ring: Double = Self.probeMean(.ring, look: look, hue: hue)
            ringMin = min(ringMin, ring)
            ringMax = max(ringMax, ring)
            glassMin = min(glassMin, Self.probeMean(.glass, look: look, hue: hue))
        }
        let backdrop: Double = Self.luminance(LockShading.backdrop(q: 0, look: look))
        print("PROBE twin-order hub-open=\(hubOpen) ring-min=\(ringMin) ring-max=\(ringMax) glass-min=\(glassMin) "
              + "silver=\(silver) gold=\(gold) backdrop=\(backdrop)")
        #expect(hubOpen > ringMax, "open hub above every held ring")
        #expect(ringMin > glassMin, "held ring above glass")
        #expect(glassMin > max(silver, gold), "glass above metal")
        #expect(min(silver, gold) > backdrop, "metal above the backdrop")
    }

    // MARK: T-R03G0605-013 — part codes and wheel hues

    @Test func partCodesAndHuesFollowTheLockOverTheCurriculum() throws {
        let curriculum: LockCurriculum = try Self.catalog()
        #expect(curriculum.entries.count == 100)
        let records: [SweepRecord] = Self.sweep
        #expect(records.count == 200, "100 levels × start and target")
        var snapshots: Int = 0
        var wheels: Int = 0
        var vertices: Int = 0
        var worst: Double = 0
        for record in records {
            if let failure = record.failure {
                Issue.record("\(record.label): \(failure)")
                continue
            }
            for problem in record.problems { Issue.record("\(problem)") }
            snapshots += record.snapshots
            wheels += record.wheels
            vertices += record.vertices
            worst = max(worst, record.worstSpokeDistance)
        }
        print("PROBE code-sweep scenes=\(records.count) snapshots=\(snapshots) wheels=\(wheels) vertices=\(vertices) "
              + "worst-spoke-distance=\(worst)")
        #expect(snapshots == 200 + 2 * Self.stillIndices.count * 3, "row 0 everywhere, rows 1 … 3 for the stills")
        #expect(worst <= 0.5 + 1e-9, "every coded block vertex lies within half a sector of its spoke")
    }

    @Test func codeScalesRoundTrip() {
        for scale in [Self.wheelScale, Self.pinScale] {
            for code in 0..<scale {
                let value: Double = VertexCode.value(code: code, scale: scale)
                #expect(Self.code(value, scale: scale) == code, "scale \(scale) code \(code)")
                #expect(Self.code(Double(Float(value)), scale: scale) == code, "scale \(scale) code \(code) as Float")
            }
        }
    }

    @Test func wheelOrPinsWithAVertexRemovedIsRefused() throws {
        let curriculum: LockCurriculum = try Self.catalog()
        let entry: Entry = curriculum.entries[80]
        let level: Level = entry.level
        let snapshot: Snapshot = try SceneCompiler.compile(level, offsets: entry.target, tier: 0)
        let shape: LockSceneDetail = Self.detail(snapshot.detailTier)
        let wheel: LockScenePart = try #require(Self.part(snapshot.parts, .wheel, 1))
        let pins: LockScenePart = try #require(Self.part(snapshot.parts, .pins, 0))
        let offsets: LockOffsets = snapshot.offsets
        let good: Mesh? = try Self.coded(wheel, level, offsets, shape)
        #expect(good?.positions == wheel.mesh.positions, "the whole wheel codes")
        let brokenWheel: LockScenePart = LockScenePart(kind: .wheel, index: 1, role: wheel.role,
                                                       mesh: Self.droppingLastVertex(wheel.mesh), hues: wheel.hues)
        let brokenPins: LockScenePart = LockScenePart(kind: .pins, index: 0, role: pins.role,
                                                      mesh: Self.droppingLastVertex(pins.mesh))
        var fewUVs: Mesh = wheel.mesh
        fewUVs.uvs.removeLast()
        let shortUVs: LockScenePart = LockScenePart(kind: .wheel, index: 1, role: wheel.role, mesh: fewUVs,
                                                    hues: wheel.hues)
        var cases: [(LockScenePart, String)] = [(brokenWheel, "wheel 1"), (brokenPins, "pins 0"),
                                                (shortUVs, "wheel 1")]
        // Every wheel of every kind: the handle or teeth count is exact, so one vertex less is refused too.
        for candidate in snapshot.parts where candidate.kind == .wheel && candidate.index != 1 {
            cases.append((LockScenePart(kind: .wheel, index: candidate.index, role: candidate.role,
                                        mesh: Self.droppingLastVertex(candidate.mesh), hues: candidate.hues),
                          "wheel \(candidate.index)"))
        }
        var refused: Int = 0
        for (broken, name) in cases {
            var found: LookError? = nil
            do throws(LookError) {
                _ = try Self.coded(broken, level, offsets, shape)
            } catch {
                found = error
            }
            #expect(Self.isCodes(found, part: name), "\(name) refused with .codes: got \(String(describing: found))")
            #expect(found?.reasonCode == Self.reasonCode)
            if Self.isCodes(found, part: name) { refused += 1 }
        }
        #expect(refused == cases.count, "every broken part refused (\(refused) of \(cases.count))")
        // `codedParts` names the part and draws it untinted: every vertex code 0, geometry kept.
        let result: (parts: [LockScenePart], reason: String?) =
            LockPartCodes.codedParts(Self.replacing(snapshot, with: brokenWheel), level: level)
        let reason: String = try #require(result.reason, "codedParts reports the broken wheel")
        #expect(reason.contains("wheel 1"), "the reason names the part: \(reason)")
        let drawn: LockScenePart = try #require(Self.part(result.parts, .wheel, 1))
        #expect(drawn.mesh.positions == brokenWheel.mesh.positions)
        var nonZero: Int = 0
        for uv in drawn.mesh.uvs where uv.x != 0 { nonZero += 1 }
        #expect(nonZero == 0, "the uncoded wheel keeps uv.x 0 (code 0) on every vertex")
        let other: LockScenePart = try #require(Self.part(result.parts, .pins, 0))
        let codedPins: Mesh? = try Self.coded(pins, level, offsets, shape)
        #expect(other.mesh == codedPins, "the other parts are still coded")
    }

    // MARK: T-R03G0605-015 — pin states

    @Test func pinStatesFollowTheJudgementOverTheCurriculum() throws {
        _ = try Self.catalog()
        let records: [SweepRecord] = Self.sweep
        #expect(records.count == 200)
        var unheld: Int = 0
        var startsWithUnheld: Int = 0
        var targets: Int = 0
        for record in records where record.failure == nil {
            for problem in record.stateProblems { Issue.record("\(problem)") }
            unheld += record.unheld
            if !record.isTarget && record.unheld > 0 { startsWithUnheld += 1 }
            if record.isTarget {
                targets += 1
                #expect(record.unheld == 0, "\(record.label): every pin holds at the target")
                #expect(record.open, "\(record.label): the lock is open at the target")
            }
        }
        print("PROBE states scenes=\(records.count) unheld=\(unheld) starts-with-unheld=\(startsWithUnheld)")
        #expect(targets == 100)
        #expect(startsWithUnheld > 0, "some start offsets leave a pin unheld")
    }

    @Test func dimPegStaysCappedAndHasNoEmission() throws {
        let n: Int = Self.gridSize
        let arcs: [Double] = [0, 0.37, 1]
        for tier in 0...3 {
            let look: LockLook = try Self.look(tier)
            let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let p: SIMD3<Double> = Self.perpendicular(to: l)
            let beats: [Int] = [0, 120, 333]
            var highest: Double = 0
            var varying: Int = 0
            for i in stride(from: 0, to: n, by: 3) {
                let normal: SIMD3<Double> = LightPlane.inPlane(l, p, angle: Self.gridAngle(i))
                for j in stride(from: 0, to: n, by: 3) {
                    let viewer: SIMD3<Double> = LightPlane.inPlane(l, p, angle: Self.gridAngle(j))
                    for hue in Self.hues {
                        let reference: SIMD3<Double> = Self.linear(.dim, normal: normal, toViewer: viewer,
                                                                   look: look, hue: hue)
                        highest = max(highest, Self.luminance(reference))
                        for arc in arcs {
                            for beat in beats {
                                let c: SIMD3<Double> = Self.linear(.dim, normal: normal, toViewer: viewer,
                                                                   look: look, hue: hue, arc: arc, beat: beat)
                                if c != reference { varying += 1 }
                            }
                        }
                    }
                }
            }
            #expect(highest <= Self.highestCap + 1e-9, "tier \(tier): dim peg luminance \(highest) ≤ 0.25")
            #expect(highest < Self.glowSoftStart, "tier \(tier): a dim peg stays below the glow's soft start")
            #expect(varying == 0, "tier \(tier): a dim peg does not change with arc or beat (no gain term)")
        }
    }

    // MARK: T-R03G0605-017 — glow and pulse

    @Test func glowGraphsValidateOnEveryGlowingTier() throws {
        let sizes: [(width: Int, height: Int)] = [(width: 1_290, height: 2_796), (width: 2_048, height: 2_732)]
        for tier in 0...2 {
            let graph: EffectGraphDescription = try #require(
                LockLookTable.standard.glowGraph(tier: tier, reduceFlashing: false))
            let reduced: EffectGraphDescription = try #require(
                LockLookTable.standard.glowGraph(tier: tier, reduceFlashing: true))
            for size in sizes {
                _ = try EffectGraphValidator.validate(graph, width: size.width, height: size.height,
                                                      quotaBytes: EffectGraphValidator.defaultQuota)
                _ = try EffectGraphValidator.validate(reduced, width: size.width, height: size.height,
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
                LockLookTable.standard.glowGraph(tier: tier, reduceFlashing: false))
            let reduced: EffectGraphDescription = try #require(
                LockLookTable.standard.glowGraph(tier: tier, reduceFlashing: true))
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

    @Test func tierThreeHasNoGlowAndNoTravellingPulse() throws {
        let look: LockLook = try Self.look(3)
        #expect(look.glow == nil)
        #expect(look.pulseAmplitude == 0, "tier 3: no travelling pulse")
        #expect(LockLookTable.standard.glowGraph(tier: 3, reduceFlashing: false) == nil)
        #expect(LockLookTable.standard.glowGraph(tier: 3, reduceFlashing: true) == nil)
        // At every beat the gain is equal along the whole belt, within core · (1 ± rhythm).
        var alongBelt: Double = 0
        var outside: Int = 0
        for beat in 0..<look.beatPeriod {
            let first: Double = Self.sharedGain(look, s: 0, beat: beat)
            for k in 1...16 {
                alongBelt = max(alongBelt, abs(Self.sharedGain(look, s: Double(k) / 16, beat: beat) - first))
            }
            if abs(first - look.beltCore) > look.beltCore * look.rhythmAmplitude + 1e-12 { outside += 1 }
        }
        #expect(alongBelt <= 1e-12, "tier 3: the gain does not depend on the position (\(alongBelt))")
        #expect(outside == 0, "tier 3: the gain stays within core · (1 ± rhythm)")
    }

    @Test func beltChangesPerFrameByAtMostTheSharedStepAndStaysCapped() throws {
        let positions: [Double] = [0, 0.1, 0.45, 0.9, 1]
        let amberLuminance: Double = Self.luminance(LockShading.amber)
        var worstTwin: Double = 0
        for tier in 0...3 {
            let look: LockLook = try Self.look(tier)
            #expect(look.beatPeriod == 480)
            let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let p: SIMD3<Double> = Self.perpendicular(to: l)
            let normals: [SIMD3<Double>] = [l, LightPlane.inPlane(l, p, angle: Self.gridAngle(20)), p]
            let bound: Double = Self.sharedBound(look)
            for s in positions {
                var worstGain: Double = 0
                for beat in 0..<look.beatPeriod {
                    let a: Double = Self.sharedGain(look, s: s, beat: beat)
                    let b: Double = Self.sharedGain(look, s: s, beat: (beat + 1) % look.beatPeriod)
                    worstGain = max(worstGain, abs(b - a))
                }
                #expect(worstGain <= bound + 1e-12, "tier \(tier) s \(s): gain step \(worstGain) ≤ \(bound)")
                for normal in normals {
                    var previous: Double = Self.luminance(Self.linear(.belt, normal: normal, toViewer: p, look: look,
                                                                      arc: s, beat: 0))
                    var highest: Double = previous
                    var worst: Double = 0
                    for beat in 1...look.beatPeriod {
                        let next: Double = Self.luminance(Self.linear(.belt, normal: normal, toViewer: p, look: look,
                                                                      arc: s, beat: beat % look.beatPeriod))
                        worst = max(worst, abs(next - previous))
                        highest = max(highest, next)
                        previous = next
                    }
                    worstTwin = max(worstTwin, worst)
                    #expect(worst <= amberLuminance * bound + 1e-12,
                            "tier \(tier) s \(s): belt luminance step \(worst) ≤ \(amberLuminance * bound)")
                    #expect(highest <= LockShading.beltCap + 1e-9, "tier \(tier) s \(s): belt \(highest) ≤ cap")
                }
            }
        }
        let tierZero: LockLook = try Self.look(0)
        let step: Double = Self.sharedBound(tierZero)
        print("PROBE pulse-bound tier0-max-step=\(step) twin-worst=\(worstTwin) frames-per-0.1-swing=\(0.1 / step)")
        #expect(step <= 0.0008, "research D6: 0.15 · 2π · 0.40 ÷ 480 ≈ 0.00079 per frame")
    }

    // MARK: T-R03G0605-020 — digest, table, refusals and governor

    @Test func lookDigestIsPinned() {
        let digest: String = LockLookTable.standard.digest
        print("PROBE look-digest \(digest)")
        #expect(digest == LockLookTable.standard.digest, "two reads agree")
        #expect(digest.count == 64)
        let hex: Set<Character> = Set("0123456789abcdef")
        #expect(digest.allSatisfy { (c: Character) -> Bool in hex.contains(c) }, "lowercase hex")
        if Self.pinnedDigest == "RECORD" {
            Issue.record("look digest not pinned yet: \(digest)")
        } else {
            #expect(digest == Self.pinnedDigest)
        }
    }

    @Test func encodingHasItsHeaderConstantsAndOneLinePerTier() {
        let table: LockLookTable = LockLookTable.standard
        let lines: [String] = table.lines()
        #expect(lines.count == 6, "header, shading constants and four tiers")
        #expect(table.encoded() == lines.joined())
        #expect(table.encoded().hasPrefix("gl-look 1\n"))
        #expect(!table.encoded().contains("\r"), "LF only")
        #expect(LookEncoding.digest(lines) == table.digest, "the digest is the shared encoding's digest of the lines")
        guard lines.count == 6 else { return }
        #expect(lines[0] == LookEncoding.line(["gl-look", "1"]))
        #expect(lines[1].hasPrefix("constants "), "the constants line: \(lines[1])")
        for tier in 0...3 {
            #expect(lines[tier + 2].hasPrefix("\(tier) "), "tier \(tier) line: \(lines[tier + 2])")
        }
    }

    @Test func standardTableHoldsTheDataModelValues() throws {
        let key: SIMD3<Double> = Self.normalized(SIMD3<Double>(0.35, -0.45, 0.82))
        for tier in 0...3 {
            let look: LockLook = try Self.look(tier)
            #expect(look.tier == tier)
            let error: SIMD3<Double> = look.light.keyLight - key
            #expect(abs(error.x) + abs(error.y) + abs(error.z) <= 1e-12, "tier \(tier): key light")
            #expect(look.light.keyIntensity == 0.9)
            #expect(look.light.ambientSky == SIMD3<Double>(0.10, 0.11, 0.14))
            #expect(look.light.ambientGround == SIMD3<Double>(0.03, 0.03, 0.04))
            #expect(look.light.specularPower == 48)
            #expect(look.light.specularIntensity == 0.35)
            #expect(look.glassRimPower == 2.5)
            #expect(look.glassRimIntensity == 0.35)
            #expect(look.glassTint == 0.7)
            #expect(look.filmThickness == 420)
            #expect(look.filmIndex == 1.45)
            #expect(look.filmStrength == Self.filmStrengths[tier])
            #expect(look.pegCore == 1.6)
            #expect(look.hubCore == 2.0)
            #expect(look.beltCore == 0.15)
            #expect(look.pulseLength == 0.25)
            #expect(look.pulseAmplitude == Self.pulseAmplitudes[tier])
            #expect(look.rhythmAmplitude == Self.rhythmAmplitudes[tier])
            #expect(look.pulseAmplitude + look.rhythmAmplitude <= 0.8)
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
        #expect(Self.lookRefusal(tier: 4, light: light, backdrop: backdrop, glow: glow) == .tier(4), "LockLook tier 4")
        // 1. NaN key intensity: refused by the shared light, mapped by `LockLook.light` to "light.keyIntensity".
        var sharedNaN: Bool = false
        do {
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
        // 2. Glass rim power 17.
        let rim: LookError? = Self.lookRefusal(light: light, glassRimPower: 17, backdrop: backdrop, glow: glow)
        #expect(rim == .range(field: "glassRimPower", value: 17))
        #expect(rim?.reasonCode == Self.reasonCode)
        if rim == .range(field: "glassRimPower", value: 17) { refused += 1 }
        // 3. Glow intensity 1.6, above `GlowSetting.intensityCap`: the shared refusal mapped by `LockLook.glow`.
        let intensity: LookError? = Self.glowRefusal(intensity: 1.6)
        #expect(intensity == .range(field: "glow.intensity", value: 1.6))
        #expect(intensity?.reasonCode == Self.reasonCode)
        if intensity == .range(field: "glow.intensity", value: 1.6) { refused += 1 }
        // 4. Glow soft start 0.5 · (1 − 0.5) = 0.25, not above the highest cap 0.25.
        let lowGlow: GlowSetting = try GlowSetting(threshold: 0.5, knee: 0.5, intensity: 1.0, radius: 8, quality: 0,
                                                   softStartAbove: 0)
        let softStart: LookError? = Self.lookRefusal(light: light, backdrop: backdrop, glow: lowGlow)
        #expect(softStart == .range(field: "glow.softStart", value: 0.25), "soft start at the cap (LockLook init)")
        #expect(softStart?.reasonCode == Self.reasonCode)
        if softStart == .range(field: "glow.softStart", value: 0.25) { refused += 1 }
        #expect(Self.glowRefusal(threshold: 0.5, knee: 0.5) == .range(field: "glow.softStart", value: 0.25),
                "soft start at the cap (LockLook.glow)")
        // 5. Beat period 721 (and 59).
        let beat: LookError? = Self.lookRefusal(light: light, beatPeriod: 721, backdrop: backdrop, glow: glow)
        #expect(beat == .range(field: "beatPeriod", value: 721))
        #expect(beat?.reasonCode == Self.reasonCode)
        if beat == .range(field: "beatPeriod", value: 721) { refused += 1 }
        #expect(Self.lookRefusal(light: light, beatPeriod: 59, backdrop: backdrop, glow: glow)
                    == .range(field: "beatPeriod", value: 59))
        // 6. Film index 2.1.
        let film: LookError? = Self.lookRefusal(light: light, filmIndex: 2.1, backdrop: backdrop, glow: glow)
        #expect(film == .range(field: "filmIndex", value: 2.1))
        #expect(film?.reasonCode == Self.reasonCode)
        if film == .range(field: "filmIndex", value: 2.1) { refused += 1 }
        // 7. Belt core 1.1.
        let belt: LookError? = Self.lookRefusal(light: light, beltCore: 1.1, backdrop: backdrop, glow: glow)
        #expect(belt == .range(field: "beltCore", value: 1.1))
        #expect(belt?.reasonCode == Self.reasonCode)
        if belt == .range(field: "beltCore", value: 1.1) { refused += 1 }
        // 8. Backdrop channel 0.06 (the shared gradient takes it; the look's ≤ 0.05 rule refuses it).
        let bright: RadialGradient = try Self.gradient(inner: SIMD3<Double>(0.06, 0.025, 0.050))
        let channel: LookError? = Self.lookRefusal(light: light, backdrop: bright, glow: glow)
        #expect(channel == .range(field: "backdrop.inner.r", value: 0.06))
        #expect(channel?.reasonCode == Self.reasonCode)
        if channel == .range(field: "backdrop.inner.r", value: 0.06) { refused += 1 }
        // A NaN in the look's own fields is refused as a range of that field.
        let nanRim: LookError? = Self.lookRefusal(light: light, glassRimPower: .nan, backdrop: backdrop, glow: glow)
        var isNaNRim: Bool = false
        if case .range(field: "glassRimPower", value: let value)? = nanRim { isNaNRim = value.isNaN }
        #expect(isNaNRim, "NaN glass rim power: got \(String(describing: nanRim))")
        #expect(refused >= 6, "at least six invalid settings refused exactly (\(refused))")
    }

    @Test func governorLevelsAreTableTiers() throws {
        let table: LockLookTable = LockLookTable.standard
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

    // MARK: R03-G06-06 T-R03G0606-013 — the selection highlight

    /// The hue angle of a linear colour in degrees (0 … 360; 0 for a grey).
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

    /// The smallest angle between two hues in degrees.
    static func hueDistance(_ a: Double, _ b: Double) -> Double {
        let d: Double = abs(a - b).truncatingRemainder(dividingBy: 360)
        return min(d, 360 - d)
    }

    /// The role colour a highlight adds to a class (research D6).
    static func role(_ partClass: PartClass, hue: Int, look: LockLook) -> SIMD3<Double> {
        switch partClass {
        case .glass: return LockShading.glassTint(hue: hue, look: look)
        case .silver, .stem, .hubClosed: return LockShading.silverColor
        case .gold: return LockShading.goldColor
        case .ring, .dim: return LockShading.hueColor(hue)
        case .belt: return LockShading.amber
        case .hubOpen: return LockShading.warm
        }
    }

    @Test func highlightZeroIsBitEqualToTheUnhighlightedPath() throws {
        for tier in 0...3 {
            let look: LockLook = try Self.look(tier)
            let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let viewer: SIMD3<Double> = Self.perpendicular(to: l)
            for partClass in PartClass.allCases {
                for normal in [l, viewer, -l, Self.normalized(l + viewer)] {
                    for gain in [0.0, -1.0, Double.nan, -Double.infinity] {
                        let plain: SIMD3<Double> = LockShading.linear(class: partClass, normal: normal,
                                                                      toViewer: viewer, look: look, hue: 5,
                                                                      arc: 0.4, beat: 2)
                        let zero: SIMD3<Double> = LockShading.linear(class: partClass, normal: normal,
                                                                     toViewer: viewer, look: look, hue: 5,
                                                                     arc: 0.4, beat: 2, highlight: gain)
                        #expect(plain == zero, "tier \(tier) \(partClass) gain \(gain)")
                        let encoded: SIMD3<Double> = LockShading.color(class: partClass, normal: normal,
                                                                       toViewer: viewer, look: look, hue: 5,
                                                                       arc: 0.4, beat: 2, highlight: gain)
                        #expect(encoded == Self.color(partClass, normal: normal, toViewer: viewer, look: look,
                                                      hue: 5, arc: 0.4, beat: 2), "tier \(tier) \(partClass)")
                    }
                }
            }
        }
    }

    @Test func highlightBrightensEveryClassTowardsItsRoleUnderTheRaisedCap() throws {
        var minimumAdded: Double = Double.infinity
        for tier in 0...3 {
            let look: LockLook = try Self.look(tier)
            let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let viewer: SIMD3<Double> = Self.perpendicular(to: l)
            for partClass in PartClass.allCases {
                for hue in 0..<12 {
                    let plain: SIMD3<Double> = LockShading.linear(class: partClass, normal: -l, toViewer: viewer,
                                                                  look: look, hue: hue)
                    let lit: SIMD3<Double> = LockShading.linear(class: partClass, normal: -l, toViewer: viewer,
                                                                look: look, hue: hue, highlight: 0.5)
                    let label: String = "tier \(tier) \(partClass) hue \(hue)"
                    #expect(Self.luminance(lit) > Self.luminance(plain), "\(label): brighter")
                    let added: SIMD3<Double> = lit - plain
                    let roleColour: SIMD3<Double> = Self.role(partClass, hue: hue, look: look)
                    #expect(Self.hueDistance(Self.hueAngle(added), Self.hueAngle(roleColour)) <= 15,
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
                    let encoded: SIMD3<Double> = LockShading.color(class: partClass, normal: -l, toViewer: viewer,
                                                                   look: look, hue: hue, highlight: 0.5)
                    #expect(LightPlane.inUnitRange(encoded), "\(label): \(encoded)")
                }
            }
        }
        print("PROBE highlight-min-added \(minimumAdded)")
    }
}
