// StandingWaveGardenLookTests — feature R03-G10-05 T-R03G1005-007, 011, 013, 015 and 020 (agent B)
// (FR-R03G1005-001 … 010; SC-R03G1005-002, 003, 007; spec US1 … US5 and edge cases; data-model.md; research D1 … D6,
// D9; contracts/look.md). Checked:
// - T-007, the CPU shading twin `GardenShading`: zero vectors give no NaN and encoded outputs in 0 … 1; over a 64 × 64
//   grid of normal and view angles in the key light's plane (0 … π each), with η, the beat and the palette varying per
//   cell, the strongest variety and every tier, the linear luminance of metal (frame posts, locks, dark sockets) and
//   frosted thorns stays at or below 0.07, of pale glass at or below 0.12, of wall marks at or below 0.10, of unplaced
//   seeds and snagged thorns at or below 0.25 (each below the glow's soft start 0.275), and the unsolved membrane's
//   whole colour below the glow threshold 0.55; the unsolved membrane face-on at the largest pulse (beat P ÷ 4, ripple
//   1.15) stays below 0.55 for every palette and η; the solved membrane at η ≥ 0.5, placed seeds (also at seedSize
//   0.9) and lit sockets exceed 0.55 face-on at beat 0; a snagged thorn is red-dominant; a part facing away from the
//   key light keeps its ambient term (> 0); the membrane is monotone in η at a fixed normal, view and beat (US1 AC3);
//   `crestGain` and `filmThickness` are the contract's formulas; at filmShare 0 (tier 3 and the tier-0 fields with
//   share 0) the membrane less its crest emission (crest colour × crest gain) is the same for every η, so the
//   membrane is the formula without the film; the films at η = 0, 0.5 and 1 differ pairwise by ≥ 0.05 (SC-007); the
//   backdrop of every palette is the shared gradient, brightest at the centre and below 0.05 everywhere.
// - T-011, heights, η and part codes over the 200 curriculum scenes (100 levels × start and target settings; detail
//   row 0 for all and rows 0 … 3 for swg-001, swg-021, swg-041, swg-061 and swg-081; one `GardenSceneCache` per
//   level): `GardenStateUniforms.heights[b]` equals `StandingWaveGardenField.profile` of bed record b (length + 1
//   values, 0 at both walls) and `lefts[b]` its left wall; `GardenPartCodes.eta` at every cell point x = X ÷ 8 equals
//   |h(X)| ÷ 64 within 1e-12, at t = 0.25, 0.5, 0.75 between cells the linear rule of research D4, and beyond the walls
//   0; the crest gain and film thickness at every cell are `crestGain` and `filmThickness` of that η (SC-003); at
//   beats 0, 60, 120, 300 and 360 the twin's crest gain at every cell is `crestGain(eta:pulse:solved:)` of one pulse
//   factor for the whole scene (a node keeps the base value: counterexample 3, US2 AC2); `codedParts` reports no
//   reason and keeps positions, normals, indices and uv.y, walls unchanged; the frame decodes (scale 4) to 0 for the
//   posts and ground line and 1 for the wall marks, membranes (scale 4) to 0 for the strip and 1 for the mode marks,
//   seeds (scale 16) to s + 1 for bead and rise of seed s in level order, sockets (scale 16) to s + 1, thorns (scale
//   16) to t + 1, with run lengths rebuilt here from the shared builders at the snapshot's detail row with the
//   compiler's own sizes; a bead vertex lies within the bead radius of (X ÷ 8, h ÷ 32, 0.30) (cross-check); on the
//   still levels `coded` agrees with `codedParts`; a part with one vertex removed throws `.codes(part:)` and
//   `codedParts` names it and keeps its uv.x 0 (`PROBE codes`, `PROBE eta`).
// - T-013, states over the same 200 scenes: `placed[s]` the seed records' `inSocket`, `snagged[t]` the thorn records'
//   `snagged`, `solved` the judgement "solved", the palette `GardenPalette(name: entry.palette)`, the variety the
//   entry's values, `wallAdjustable` and `modeAdjustable` the records', `seedCount` and `thornCount` the records'
//   counts, padding 0 beyond them; every target places every seed, snags no thorn and is solved; the starts with an
//   unplaced seed and with a snagged thorn are counted (`PROBE states`); the part classes of the seeds, sockets,
//   thorns and frame codes follow the states (`GardenShading.partClass`).
// - T-015: every glowing tier's graph validates at 1,290 × 2,796 and 2,048 × 2,732 within the default quota at
//   variety glow 0.8 and 1.2 (intensity min(intensity · glow, 1.5), the look's `scaledGlow` being the shared
//   `GlowSetting.scaled(by:softStartAbove: 0.25)`); Reduce Flashing halves the intensity and appends the flash limit;
//   tier 3 has no graph and no pulse; the twin's pulse is the shared `TravellingWave.gain` at wave 0 and, over one beat
//   period, it changes per frame by at most `TravellingWave.maxStep` and the crest gain by at most crestSpan · η · that
//   step; at every target setting the brightness order of every pair of cells of a bed with different |h| survives
//   every sampled beat (every 8th beat and the pulse's peaks 120 and 360) in the twin (`PROBE cell-order`).
// - T-020: the look digest is pinned (`PROBE look-digest <hex>`; fails while the constant is "RECORD"); the encoding's
//   header and lines; the table holds the spec's tier values; `look(tier: 4)` is refused; invalid settings are refused
//   with their exact errors and "r3-g10.look"; the governor's levels 0 … 3 are tiers.
// Explicit types, plain loops, no closure literals in arrays, no randomness, no seed, no time assertion, no rendering.
//
// API assumed of agent A's look beyond contracts/look.md (each called from one helper only, so a rename is one edit):
// `GardenShading.linear(class:normal:toViewer:look:palette:eta:solved:variety:beat:)` and `.color(…)` with the same
// labels; `GardenLook.light(keyLight:keyIntensity:ambientSky:ambientGround:specularPower:specularIntensity:)` and
// `GardenLook.glow(threshold:knee:intensity:radius:quality:)` (static, throwing `GardenLookError`, mapping the shared
// refusals to "light.<field>" and "glow.<field>", as Polar Waveglass's look); `GardenLookError` with `.tier(Int)`,
// `.range(field:value:)`, `.codes(part:)` and `reasonCode`; `GardenPalette` an `Int` enum, `CaseIterable`, with
// `name`; `GardenVariety` fields `ripple`, `glow`, `seedSize`; `GardenStateUniforms` element types convertible with
// `Double(_:)` (Float) and the limits as statics; `GardenPartCodes.eta(x:heights:left:)` takes `heights[b]` and
// `lefts[b]` as typed in the uniforms; the backdrop channel refusal names the palette ("backdrop.meadow.inner.r"); a
// crest colour channel is refused as "crestColours"; the pulse refusal's field contains "pulseAmplitude".
import Foundation
import StandingWaveGardenCore
import Testing
import VisualCoreDiagnostics
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreParameters
import VisualCoreScenes
import VisualCoreShaderSource
import VisualCoreTestSupport
@testable import StandingWaveGardenScene

/// The look tests of Standing Wave Garden (R03-G10-05): shading twin, heights, η and part codes, states, glow and
/// pulse, digest, refusals and governor.
@Suite("StandingWaveGardenLook")
struct StandingWaveGardenLookTests {
    typealias LookError = GardenLookError
    typealias Level = StandingWaveGardenLevel
    typealias Snapshot = GardenSceneSnapshot
    typealias Part = GardenScenePart
    typealias PartClass = GardenPartClass
    typealias Palette = GardenPalette
    typealias Variety = GardenVariety
    typealias States = GardenStateUniforms
    typealias Entry = GardenCurriculumEntry
    typealias Field = StandingWaveGardenField
    typealias SceneCompiler = StandingWaveGardenSceneCompiler

    /// The look reason code of every refusal.
    static let reasonCode: String = "r3-g10.look"
    /// The pinned digest of `GardenLookTable.standard` (T-R03G1005-021 pins it after two agreeing host runs).
    static let pinnedDigest: String =
        "dcccc1815933afb2107240f9e916e11674854a02bcc72cea6852daebdf380253"
    /// Grid cells per axis of the twin sweep.
    static let gridSize: Int = 64
    /// The class caps (research D3): metal and frost 0.07, pale glass 0.12, wall marks 0.10, warnings 0.25.
    static let metalCap: Double = 0.07
    static let glassCap: Double = 0.12
    static let markCap: Double = 0.10
    static let warnCap: Double = 0.25
    /// The glow threshold and the glow's soft start (0.55 · (1 − 0.5)).
    static let glowThreshold: Double = 0.55
    static let glowSoftStart: Double = 0.275
    /// The glow's soft start must lie above this (the warning cap).
    static let softStartAbove: Double = 0.25
    /// The comparison tolerance of the twin against its formulas.
    static let twinTolerance: Double = 1e-12
    /// Positions: 1e-9 world units.
    static let tolerance: Double = 1e-9
    /// The garden's peak height in height units (η = |h| ÷ 64).
    static let peakHeight: Double = 64
    /// The lit classes of the twin (every class but the backdrop).
    static let litClasses: [PartClass] = [.metal, .membrane, .paleGlass, .wallMark, .seedPlaced, .seedUnplaced,
                                          .socketLit, .thornFrost, .thornSnagged]
    /// The catalog indices of the still levels swg-001, swg-021, swg-041, swg-061 and swg-081.
    static let stillIndices: [Int] = [0, 20, 40, 60, 80]
    /// The film share and pulse amplitude of tiers 0 … 3 (spec input schema).
    static let filmShares: [Double] = [0.60, 0.60, 0.40, 0]
    static let pulseAmplitudes: [Double] = [0.25, 0.25, 0.15, 0]
    /// The glow intensities, radii and qualities (0 half, 1 quarter) of tiers 0 … 2.
    static let glowIntensities: [Double] = [1.0, 0.9, 0.8]
    static let glowRadii: [Int] = [8, 6, 4]
    static let glowQualities: [Int] = [0, 0, 1]
    /// The beat period of every tier.
    static let beatPeriod: Int = 480
    /// The palette names in `GardenPalette` order (research D6).
    static let paletteNames: [String] = ["meadow", "tidewater", "dusk", "coral", "frost"]
    /// The probe's fixed view (from above and in front), unit length.
    static let probeView: SIMD3<Double> = SIMD3<Double>(0, 0.6, 0.8)
    /// The code scales of research D1: frame 4, membrane 4, seeds 16, sockets 16, thorns 16.
    static let frameScale: Int = 4
    static let membraneScale: Int = 4
    static let seedScale: Int = 16
    static let socketScale: Int = 16
    static let thornScale: Int = 16
    /// The fractions between cells at which η is checked.
    static let fractions: [Double] = [0.25, 0.5, 0.75]
    /// The beats at which the in-place pulse is checked over the sweep (0, a rise, the peak, a fall, the trough).
    static let pulseBeats: [Int] = [0, 60, 120, 300, 360]

    // MARK: Helpers — colour

    /// The twin's linear colour before the fit and encode (the only call of `GardenShading.linear`).
    static func linear(_ partClass: PartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>, look: GardenLook,
                       palette: Palette = .meadow, eta: Double = 0, solved: Bool = false,
                       variety: Variety = .neutral, beat: Int = 0) -> SIMD3<Double> {
        GardenShading.linear(class: partClass, normal: normal, toViewer: toViewer, look: look, palette: palette,
                             eta: eta, solved: solved, variety: variety, beat: beat)
    }

    /// The twin's sRGB colour (the only call of `GardenShading.color`).
    static func color(_ partClass: PartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>, look: GardenLook,
                      palette: Palette = .meadow, eta: Double = 0, solved: Bool = false,
                      variety: Variety = .neutral, beat: Int = 0) -> SIMD3<Double> {
        GardenShading.color(class: partClass, normal: normal, toViewer: toViewer, look: look, palette: palette,
                            eta: eta, solved: solved, variety: variety, beat: beat)
    }

    /// The twin's standing pulse (the only call of `GardenShading.pulse`).
    static func pulse(look: GardenLook, variety: Variety, beat: Int) -> Double {
        GardenShading.pulse(look: look, variety: variety, beat: beat)
    }

    /// The twin's crest gain at η and `beat` (the only call of `GardenShading.crestGain`).
    static func twinGain(eta: Double, look: GardenLook, variety: Variety, beat: Int, solved: Bool) -> Double {
        GardenShading.crestGain(eta: eta, look: look, variety: variety, beat: beat, solved: solved)
    }

    /// The shared pulse the twin must equal: `TravellingWave.gain` at wave 0, rhythm pulseAmplitude · ripple
    /// (research D5).
    static func sharedPulse(look: GardenLook, variety: Variety, beat: Int) -> Double {
        TravellingWave.gain(core: 1, wave: 0, length: 1, rhythm: look.pulseAmplitude * variety.ripple, position: 0,
                            beat: beat, period: look.beatPeriod)
    }

    /// The shared per-frame bound of the pulse.
    static func sharedBound(_ look: GardenLook, _ variety: Variety) -> Double {
        TravellingWave.maxStep(core: 1, wave: 0, length: 1, rhythm: look.pulseAmplitude * variety.ripple,
                               period: look.beatPeriod)
    }

    /// The crest emission of the membrane: crest colour × the twin's crest gain.
    static func emission(look: GardenLook, palette: Palette, eta: Double, solved: Bool, variety: Variety,
                         beat: Int) -> SIMD3<Double> {
        let gain: Double = twinGain(eta: eta, look: look, variety: variety, beat: beat, solved: solved)
        return look.crestColour(palette) * SIMD3<Double>(repeating: gain)
    }

    /// Rec. 709 luminance of a linear colour.
    static func luminance(_ c: SIMD3<Double>) -> Double {
        LitShading.luminance(c)
    }

    /// The largest channel difference of two colours.
    static func difference(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> Double {
        max(abs(a.x - b.x), abs(a.y - b.y), abs(a.z - b.z))
    }

    /// The Euclidean distance of two colours.
    static func distance(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> Double {
        let d: SIMD3<Double> = a - b
        return (d * d).sum().squareRoot()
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

    /// η of a height h: min(|h| ÷ 64, 1).
    static func eta(height: Double) -> Double {
        min(abs(height) / peakHeight, 1)
    }

    /// The look of `tier` from the standard table.
    static func look(_ tier: Int) throws(LookError) -> GardenLook {
        try GardenLookTable.standard.look(tier: tier)
    }

    /// The variety with the given values (the only call of the variety initialiser).
    static func makeVariety(ripple: Double, glow: Double, seedSize: Double) throws(LookError) -> Variety {
        try Variety(ripple: ripple, glow: glow, seedSize: seedSize)
    }

    /// The refusal of `makeVariety`, or nil when it succeeds.
    static func varietyRefusal(ripple: Double, glow: Double, seedSize: Double) -> LookError? {
        do throws(LookError) {
            _ = try makeVariety(ripple: ripple, glow: glow, seedSize: seedSize)
            return nil
        } catch {
            return error
        }
    }

    /// The varieties at the curriculum ranges' corners and the neutral one.
    static func cornerVarieties() throws(LookError) -> [Variety] {
        var result: [Variety] = [Variety.neutral]
        result.append(try makeVariety(ripple: 0.85, glow: 0.8, seedSize: 0.9))
        result.append(try makeVariety(ripple: 1.15, glow: 1.2, seedSize: 1.1))
        return result
    }

    /// The strongest variety: largest ripple (pulse), glow and seed size.
    static func strongest() throws(LookError) -> Variety {
        try makeVariety(ripple: 1.15, glow: 1.2, seedSize: 1.1)
    }

    /// One capped sample of the grid sweep: a class, its cap and whether the cap lies below the glow's soft start.
    struct CappedSample: Sendable {
        let label: String
        let partClass: PartClass
        let cap: Double
        let belowSoftStart: Bool
    }

    /// The capped samples: metal (posts, ground line, locks, dark sockets), frosted thorns, pale glass (adjustable
    /// walls and mode marks), wall marks, unplaced seeds, snagged thorns and the unsolved membrane (below the glow
    /// threshold, not the soft start: its crest is meant to glow faintly into the knee).
    static let cappedSamples: [CappedSample] = [
        CappedSample(label: "metal", partClass: .metal, cap: metalCap, belowSoftStart: true),
        CappedSample(label: "thornFrost", partClass: .thornFrost, cap: metalCap, belowSoftStart: true),
        CappedSample(label: "paleGlass", partClass: .paleGlass, cap: glassCap, belowSoftStart: true),
        CappedSample(label: "wallMark", partClass: .wallMark, cap: markCap, belowSoftStart: true),
        CappedSample(label: "seedUnplaced", partClass: .seedUnplaced, cap: warnCap, belowSoftStart: true),
        CappedSample(label: "thornSnagged", partClass: .thornSnagged, cap: warnCap, belowSoftStart: true),
        CappedSample(label: "membrane unsolved", partClass: .membrane, cap: glowThreshold, belowSoftStart: false),
    ]

    // MARK: Helpers — looks and refusals

    /// Every field of a look, to change one before building it.
    struct LookFields: Sendable {
        var tier: Int
        var light: LitLight
        var crestColours: [SIMD3<Double>]
        var crestBase: Double
        var crestSpan: Double
        var solvedGain: Double
        var seedCore: Double
        var socketCore: Double
        var warnTint: Double
        var filmMin: Double
        var filmMax: Double
        var filmIndex: Double
        var filmShare: Double
        var markCore: Double
        var pulseAmplitude: Double
        var beatPeriod: Int
        var backdrops: [RadialGradient]
        var glow: GlowSetting?
    }

    /// The fields of a look, read back from it.
    static func fields(of look: GardenLook) -> LookFields {
        LookFields(tier: look.tier, light: look.light, crestColours: look.crestColours, crestBase: look.crestBase,
                   crestSpan: look.crestSpan, solvedGain: look.solvedGain, seedCore: look.seedCore,
                   socketCore: look.socketCore, warnTint: look.warnTint, filmMin: look.filmMin, filmMax: look.filmMax,
                   filmIndex: look.filmIndex, filmShare: look.filmShare, markCore: look.markCore,
                   pulseAmplitude: look.pulseAmplitude, beatPeriod: look.beatPeriod, backdrops: look.backdrops,
                   glow: look.glow)
    }

    /// The table's tier-0 fields.
    static func standardFields() throws -> LookFields {
        fields(of: try look(0))
    }

    /// The look of `fields` (the only call of the look initialiser).
    static func makeLook(_ f: LookFields) throws(LookError) -> GardenLook {
        try GardenLook(tier: f.tier, light: f.light, crestColours: f.crestColours, crestBase: f.crestBase,
                       crestSpan: f.crestSpan, solvedGain: f.solvedGain, seedCore: f.seedCore,
                       socketCore: f.socketCore, warnTint: f.warnTint, filmMin: f.filmMin, filmMax: f.filmMax,
                       filmIndex: f.filmIndex, filmShare: f.filmShare, markCore: f.markCore,
                       pulseAmplitude: f.pulseAmplitude, beatPeriod: f.beatPeriod, backdrops: f.backdrops,
                       glow: f.glow)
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

    /// The refusal of `GardenLook.glow`, or nil when it succeeds (the only call of `GardenLook.glow`).
    static func glowRefusal(threshold: Double = 0.55, knee: Double = 0.5, intensity: Double = 1.0, radius: Int = 8,
                            quality: Int = 0) -> LookError? {
        do throws(LookError) {
            _ = try GardenLook.glow(threshold: threshold, knee: knee, intensity: intensity, radius: radius,
                                    quality: quality)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of `GardenLook.light` with `keyIntensity` and the rest of `light`, or nil (the only call of
    /// `GardenLook.light`).
    static func lightRefusal(_ light: LitLight, keyIntensity: Double) -> LookError? {
        do throws(LookError) {
            _ = try GardenLook.light(keyLight: light.keyLight, keyIntensity: keyIntensity,
                                     ambientSky: light.ambientSky, ambientGround: light.ambientGround,
                                     specularPower: light.specularPower,
                                     specularIntensity: light.specularIntensity)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of `GardenLookTable.standard.look(tier:)`, or nil when it succeeds.
    static func tierRefusal(_ tier: Int) -> LookError? {
        do throws(LookError) {
            _ = try GardenLookTable.standard.look(tier: tier)
            return nil
        } catch {
            return error
        }
    }

    /// Whether `error` is `.range` with a field that contains `fieldPart` and the value `value`.
    static func isRange(_ error: LookError?, containing fieldPart: String, value: Double) -> Bool {
        guard case .range(let field, let found)? = error else { return false }
        return field.contains(fieldPart) && found == value
    }

    // MARK: Helpers — catalog, shapes and codes

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<StandingWaveGardenCurriculum, GardenCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
    static func loadCatalog() -> Result<StandingWaveGardenCurriculum, GardenCurriculumError> {
        do throws(GardenCurriculumError) {
            return .success(try StandingWaveGardenCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The bundled curriculum, or its load error.
    static func catalog() throws -> StandingWaveGardenCurriculum {
        try loaded.get()
    }

    /// The core's bed of a bed record.
    static func bed(_ record: GardenBedRecord) -> GardenBed {
        GardenBed(left: record.left, right: record.right, mode: record.mode, amplitude: record.amplitude)
    }

    /// The code scale of a part kind (0 for the uncoded walls).
    static func scale(of kind: GardenPartKind) -> Int {
        switch kind {
        case .wall: return 0
        case .frame: return frameScale
        case .membrane: return membraneScale
        case .seeds: return seedScale
        case .sockets: return socketScale
        case .thorns: return thornScale
        }
    }

    /// The detail row of a snapshot.
    static func detail(of snapshot: Snapshot) -> GardenSceneDetail {
        GardenSceneDetail.table[min(max(snapshot.detailTier, 0), GardenSceneDetail.table.count - 1)]
    }

    /// The vertex count of one bead sphere at `detail` (nil when it does not build).
    static func beadCount(_ detail: GardenSceneDetail) -> Int? {
        guard let sphere = try? Mesh.sphere(centre: Vec3(0, 0, SceneCompiler.frontZ), radius: SceneCompiler.beadRadius,
                                            segments: detail.sphereSegments) else { return nil }
        return sphere.positions.count
    }

    /// The runs a part's codes must follow (research D1), rebuilt piece by piece with the shared builders and the
    /// compiler's sizes at the snapshot's detail row; empty for a wall; nil when a piece does not build.
    static func expectedRuns(_ part: Part, snapshot: Snapshot, level: Level) -> [VertexCodeRun]? {
        let detail: GardenSceneDetail = detail(of: snapshot)
        var runs: [VertexCodeRun] = []
        do throws(MeshError) {
            switch part.kind {
            case .wall:
                break
            case .frame:
                let post: Mesh = try Mesh.bevelledBox(size: SceneCompiler.postSize, radius: SceneCompiler.postBevel,
                                                      segments: detail.bevelSegments)
                let ground: Mesh = try Mesh.capsule(from: SceneCompiler.world(position: 0, height: 0,
                                                                              z: SceneCompiler.backZ),
                                                    to: SceneCompiler.world(position: level.width, height: 0,
                                                                            z: SceneCompiler.backZ),
                                                    radius: SceneCompiler.groundRadius,
                                                    segments: detail.capsuleSegments)
                runs.append(VertexCodeRun(count: 2 * post.positions.count + ground.positions.count, code: 0))
                var marks: Int = 0
                for wall in level.walls where wall.isAdjustable {
                    for position in wall.allowedPositions {
                        let centre: Vec3 = Vec3(Double(position) / SceneCompiler.cellsPerWorld,
                                                SceneCompiler.wallMarkY, 0)
                        let mark: Mesh = try Mesh.sphere(centre: centre, radius: SceneCompiler.wallMarkRadius,
                                                         segments: detail.sphereSegments)
                        marks += mark.positions.count
                    }
                }
                if marks > 0 { runs.append(VertexCodeRun(count: marks, code: 1)) }
            case .membrane:
                guard part.index >= 0, part.index < snapshot.beds.count else { return nil }
                let record: GardenBedRecord = snapshot.beds[part.index]
                let strip: Mesh = try Mesh.strip(path: SceneCompiler.membranePath(bed(record)),
                                                 width: SceneCompiler.membraneWidth,
                                                 thickness: SceneCompiler.membraneThickness, up: Vec3(0, 1, 0),
                                                 sides: detail.stripSides, caps: true)
                runs.append(VertexCodeRun(count: strip.positions.count, code: 0))
                let x: Double = Double(record.left + record.right) / (2 * SceneCompiler.cellsPerWorld)
                var marks: Int = 0
                for k in 0..<max(record.mode, 0) {
                    let centre: Vec3 = Vec3(x, SceneCompiler.modeTop - SceneCompiler.modePitch * Double(k), 0)
                    let mark: Mesh = try Mesh.dialMark(at: centre, adjustable: record.modeAdjustable,
                                                       radius: SceneCompiler.modeMarkRadius,
                                                       cubeSize: SceneCompiler.modeMarkSize,
                                                       cubeBevel: SceneCompiler.modeMarkBevel,
                                                       sphereSegments: detail.sphereSegments,
                                                       bevelSegments: detail.bevelSegments)
                    marks += mark.positions.count
                }
                if marks > 0 { runs.append(VertexCodeRun(count: marks, code: 1)) }
            case .seeds:
                for s in 0..<level.seeds.count {
                    guard s < snapshot.seeds.count else { return nil }
                    let height: Int = snapshot.seeds[s].height
                    let centre: Vec3 = SceneCompiler.world(position: level.seeds[s].position, height: height,
                                                           z: SceneCompiler.frontZ)
                    let bead: Mesh = try Mesh.sphere(centre: centre, radius: SceneCompiler.beadRadius,
                                                     segments: detail.sphereSegments)
                    var count: Int = bead.positions.count
                    if height != 0 {
                        let rise: Mesh = try Mesh.capsule(from: SceneCompiler.world(position: level.seeds[s].position,
                                                                                    height: 0,
                                                                                    z: SceneCompiler.frontZ),
                                                          to: centre, radius: SceneCompiler.riseRadius,
                                                          segments: detail.capsuleSegments)
                        count += rise.positions.count
                    }
                    runs.append(VertexCodeRun(count: count, code: s + 1))
                }
            case .sockets:
                for s in 0..<level.seeds.count {
                    let seed: Level.Seed = level.seeds[s]
                    let x: Double = Double(seed.position) / SceneCompiler.cellsPerWorld
                    let span: ClosedRange<Double> = MinimumSpan.widened(
                        low: Double(seed.lo) / SceneCompiler.heightsPerWorld,
                        high: Double(seed.hi) / SceneCompiler.heightsPerWorld,
                        minimumLength: SceneCompiler.socketMinimum)
                    let post: Mesh = try Mesh.capsule(from: Vec3(x, span.lowerBound, SceneCompiler.backZ),
                                                      to: Vec3(x, span.upperBound, SceneCompiler.backZ),
                                                      radius: SceneCompiler.socketRadius,
                                                      segments: detail.capsuleSegments)
                    runs.append(VertexCodeRun(count: post.positions.count, code: s + 1))
                }
            case .thorns:
                for t in 0..<level.thorns.count {
                    let thorn: Level.Thorn = level.thorns[t]
                    let span: ClosedRange<Double> = MinimumSpan.widened(
                        low: Double(thorn.lo) / SceneCompiler.heightsPerWorld,
                        high: Double(thorn.hi) / SceneCompiler.heightsPerWorld,
                        minimumLength: SceneCompiler.thornMinimum)
                    let size: Vec3 = Vec3(SceneCompiler.thornWidth, span.upperBound - span.lowerBound,
                                          SceneCompiler.thornDepth)
                    let band: Mesh = try Mesh.bevelledBox(size: size, radius: SceneCompiler.thornBevel,
                                                          segments: detail.bevelSegments)
                    runs.append(VertexCodeRun(count: band.positions.count, code: t + 1))
                }
            }
        } catch {
            return nil
        }
        return runs
    }

    /// The decoded code of every vertex of `mesh` at `scale` (the only call of `VertexCode.code`).
    static func decoded(_ mesh: Mesh, scale: Int) -> [Int] {
        var codes: [Int] = []
        codes.reserveCapacity(mesh.uvs.count)
        for uv in mesh.uvs {
            codes.append(VertexCode.code(uvx: uv.x, scale: scale))
        }
        return codes
    }

    /// The first difference between `codes` and the expanded `runs`, or nil when they agree exactly.
    static func firstMismatch(_ codes: [Int], runs: [VertexCodeRun]) -> String? {
        var index: Int = 0
        for run in runs {
            for _ in 0..<run.count {
                guard index < codes.count else { return "\(codes.count) vertices, runs need more" }
                if codes[index] != run.code { return "vertex \(index): code \(codes[index]) ≠ \(run.code)" }
                index += 1
            }
        }
        if index != codes.count { return "\(codes.count) vertices, runs cover \(index)" }
        return nil
    }

    /// Whether `coded` keeps `original`'s positions, normals, indices and uv.y.
    static func sameGeometry(_ original: Mesh, _ coded: Mesh) -> Bool {
        guard original.positions == coded.positions, original.normals == coded.normals,
              original.indices == coded.indices, original.uvs.count == coded.uvs.count else { return false }
        for v in 0..<original.uvs.count where original.uvs[v].y != coded.uvs[v].y {
            return false
        }
        return true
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

    /// `snapshot` with part `index` replaced by `part` (records unchanged).
    static func replacing(_ snapshot: Snapshot, part index: Int, with part: Part) -> Snapshot {
        var parts: [Part] = snapshot.parts
        parts[index] = part
        return Snapshot(levelFingerprint: snapshot.levelFingerprint, setting: snapshot.setting, tier: snapshot.tier,
                        detailTier: snapshot.detailTier, parts: parts, beds: snapshot.beds, walls: snapshot.walls,
                        seeds: snapshot.seeds, thorns: snapshot.thorns, judgement: snapshot.judgement,
                        vertexCount: snapshot.vertexCount, drawCalls: snapshot.drawCalls,
                        boundsCentre: snapshot.boundsCentre, boundsRadius: snapshot.boundsRadius,
                        width: snapshot.width)
    }

    // MARK: Helpers — the 200-scene sweep

    /// What the sweep found: counts, the first problems of each kind and the start-state tallies.
    struct SceneSweep: Sendable {
        var loadError: String?
        /// Row-0 scenes checked (start and target of every level).
        var scenes: Int = 0
        /// Further rows checked on the still levels.
        var extraRows: Int = 0
        /// Coded vertices checked.
        var vertices: Int = 0
        /// Cell, between-cell and beyond-wall η values checked.
        var cells: Int = 0
        var between: Int = 0
        var beyond: Int = 0
        /// Height, η and code problems (T-011): total and the first 40.
        var codeProblemCount: Int = 0
        var codeProblems: [String] = []
        /// State problems (T-013): total and the first 40.
        var stateProblemCount: Int = 0
        var stateProblems: [String] = []
        /// Starts with an unplaced seed, with a snagged thorn, and starts not solved.
        var unplacedStarts: Int = 0
        var snaggedStarts: Int = 0
        var unsolvedStarts: Int = 0

        mutating func code(_ text: String) {
            codeProblemCount += 1
            if codeProblems.count < 40 { codeProblems.append(text) }
        }

        mutating func state(_ text: String) {
            stateProblemCount += 1
            if stateProblems.count < 40 { stateProblems.append(text) }
        }
    }

    /// The sweep over the curriculum, run once per process.
    static let sweep: SceneSweep = runSweep()

    /// Compiles every curriculum scene (row 0; rows 0 … 3 on the still levels) and checks heights, codes and states.
    static func runSweep() -> SceneSweep {
        var result: SceneSweep = SceneSweep()
        let curriculum: StandingWaveGardenCurriculum
        switch loaded {
        case .success(let value): curriculum = value
        case .failure(let error):
            result.loadError = "\(error)"
            return result
        }
        guard let tierZero = try? look(0) else {
            result.loadError = "the standard look of tier 0 is refused"
            return result
        }
        for entry in curriculum.entries {
            let level: Level = entry.level
            var cache: GardenSceneCache = GardenSceneCache(level: level)
            let rows: [Int] = stillIndices.contains(entry.index) ? [0, 1, 2, 3] : [0]
            let settings: [GardenSetting] = [level.startSetting, entry.target]
            for k in 0..<settings.count {
                for row in rows {
                    let snapshot: Snapshot
                    do throws(StandingWaveGardenSceneError) {
                        snapshot = try cache.snapshot(setting: settings[k], tier: row)
                    } catch {
                        result.code("\(level.id) row \(row): compile refused \(error)")
                        continue
                    }
                    checkCodes(snapshot, level: level, direct: rows.count > 1, into: &result)
                    if row == 0 {
                        result.scenes += 1
                        checkHeights(snapshot, entry: entry, look: tierZero, into: &result)
                        checkStates(snapshot, entry: entry, isTarget: k == 1, into: &result)
                    } else {
                        result.extraRows += 1
                    }
                }
            }
        }
        return result
    }

    /// T-011: the height and left-wall uniforms against the core's profile, η at, between and beyond the cells
    /// (research D4), the crest gain and film thickness of every cell's η (SC-003), and the in-place pulse.
    static func checkHeights(_ snapshot: Snapshot, entry: Entry, look: GardenLook, into r: inout SceneSweep) {
        let tag: String = "\(entry.level.id) [\(snapshot.setting.line)]"
        let variety: Variety = Variety(entry: entry)
        let states: States = States(snapshot: snapshot, palette: Palette(name: entry.palette), variety: variety)
        guard states.heights.count == snapshot.beds.count, states.lefts.count >= snapshot.beds.count else {
            r.code("\(tag): \(states.heights.count) height rows, \(states.lefts.count) lefts for "
                   + "\(snapshot.beds.count) beds")
            return
        }
        let solved: Bool = snapshot.judgement == "solved"
        let factor: Double = solved ? look.solvedGain : 1
        var pulses: [Double] = []
        for beat in pulseBeats {
            pulses.append(pulse(look: look, variety: variety, beat: beat))
        }
        for b in 0..<snapshot.beds.count {
            let record: GardenBedRecord = snapshot.beds[b]
            let profile: [Int] = Field.profile(bed(record))
            let row = states.heights[b]
            let left = states.lefts[b]
            guard profile.count == record.right - record.left + 1, row.count == profile.count,
                  row.count <= States.maxHeights else {
                r.code("\(tag) bed \(b): \(row.count) heights for a profile of \(profile.count)")
                continue
            }
            if profile.first != 0 || profile.last != 0 { r.code("\(tag) bed \(b): the profile is not 0 at its walls") }
            if Double(left) != Double(record.left) { r.code("\(tag) bed \(b): left \(left) ≠ \(record.left)") }
            for k in 0..<profile.count {
                if Double(row[k]) != Double(profile[k]) {
                    r.code("\(tag) bed \(b) cell \(k): \(row[k]) ≠ \(profile[k])")
                }
            }
            for k in 0..<profile.count {
                let x: Double = Double(record.left + k) / SceneCompiler.cellsPerWorld
                let want: Double = eta(height: Double(profile[k]))
                let got: Double = GardenPartCodes.eta(x: x, heights: row, left: left)
                if abs(got - want) > twinTolerance { r.code("\(tag) bed \(b) cell \(k): η \(got) ≠ \(want)") }
                let gain: Double = (look.crestBase + look.crestSpan * want) * factor
                let crest: Double = look.crestGain(eta: want, pulse: 1, solved: solved)
                if abs(crest - gain) > twinTolerance { r.code("\(tag) bed \(b) cell \(k): gain \(crest) ≠ \(gain)") }
                let film: Double = look.filmMin + (look.filmMax - look.filmMin) * want
                if abs(look.filmThickness(eta: want) - film) > tolerance {
                    r.code("\(tag) bed \(b) cell \(k): film \(look.filmThickness(eta: want)) ≠ \(film)")
                }
                for q in 0..<pulseBeats.count {
                    let twin: Double = twinGain(eta: want, look: look, variety: variety, beat: pulseBeats[q],
                                                solved: solved)
                    let one: Double = look.crestGain(eta: want, pulse: pulses[q], solved: solved)
                    if abs(twin - one) > twinTolerance {
                        r.code("\(tag) bed \(b) cell \(k) beat \(pulseBeats[q]): gain \(twin) is not one pulse \(one)")
                    }
                    if profile[k] == 0, abs(twin - look.crestBase * factor) > twinTolerance {
                        r.code("\(tag) bed \(b) node \(k) beat \(pulseBeats[q]): gain \(twin) ≠ the base")
                    }
                }
                r.cells += 1
            }
            for k in 0..<(profile.count - 1) {
                for t in fractions {
                    let h: Double = (1 - t) * Double(profile[k]) + t * Double(profile[k + 1])
                    let want: Double = eta(height: h)
                    let x: Double = (Double(record.left + k) + t) / SceneCompiler.cellsPerWorld
                    let got: Double = GardenPartCodes.eta(x: x, heights: row, left: left)
                    if abs(got - want) > twinTolerance { r.code("\(tag) bed \(b) at \(k) + \(t): η \(got) ≠ \(want)") }
                    r.between += 1
                }
            }
            let outside: [Double] = [Double(record.left) - 0.5, Double(record.left) - 3, Double(record.right) + 0.5,
                                     Double(record.right) + 3]
            for position in outside {
                let got: Double = GardenPartCodes.eta(x: position / SceneCompiler.cellsPerWorld, heights: row,
                                                      left: left)
                if abs(got) > twinTolerance { r.code("\(tag) bed \(b) beyond the walls at \(position): η \(got)") }
                r.beyond += 1
            }
        }
    }

    /// T-011: the coded parts of `snapshot` against the expected runs, geometry kept, cross-checked bead positions.
    static func checkCodes(_ snapshot: Snapshot, level: Level, direct: Bool, into r: inout SceneSweep) {
        let tag: String = "\(level.id) row \(snapshot.detailTier) [\(snapshot.setting.line)]"
        let coded: (parts: [Part], reason: String?) = GardenPartCodes.codedParts(snapshot, level: level)
        if let reason = coded.reason { r.code("\(tag): reason \(reason)") }
        guard coded.parts.count == snapshot.parts.count else {
            r.code("\(tag): \(coded.parts.count) coded parts for \(snapshot.parts.count)")
            return
        }
        for i in 0..<snapshot.parts.count {
            let part: Part = snapshot.parts[i]
            let got: Part = coded.parts[i]
            let name: String = "\(tag) \(part.kind.rawValue) \(part.index)"
            if got.kind != part.kind || got.index != part.index || got.role != part.role {
                r.code("\(name): part order changed")
                continue
            }
            if part.kind == .wall {
                if got.mesh != part.mesh { r.code("\(name): an uncoded wall changed") }
                continue
            }
            if !sameGeometry(part.mesh, got.mesh) { r.code("\(name): geometry or uv.y changed") }
            let codes: [Int] = decoded(got.mesh, scale: scale(of: part.kind))
            guard let runs = expectedRuns(part, snapshot: snapshot, level: level) else {
                r.code("\(name): no reference runs")
                continue
            }
            if let mismatch = firstMismatch(codes, runs: runs) { r.code("\(name): \(mismatch)") }
            r.vertices += codes.count
            if part.kind == .seeds { crossCheckBeads(got.mesh, codes: codes, snapshot: snapshot, level: level,
                                                     name: name, into: &r) }
            if direct {
                do throws(LookError) {
                    let mesh: Mesh? = try GardenPartCodes.coded(part, snapshot: snapshot, level: level)
                    if mesh != got.mesh { r.code("\(name): coded differs from codedParts") }
                } catch {
                    r.code("\(name): coded refused \(error)")
                }
            }
        }
    }

    /// The positional cross-check of the seeds part: the first bead-count vertices of every run of code s + 1 lie
    /// within the bead radius of (X ÷ 8, h ÷ 32, 0.30) of seed s.
    static func crossCheckBeads(_ mesh: Mesh, codes: [Int], snapshot: Snapshot, level: Level, name: String,
                                into r: inout SceneSweep) {
        guard let beadVertices = beadCount(detail(of: snapshot)) else {
            r.code("\(name): no reference bead")
            return
        }
        var bad: Int = 0
        var first: String = ""
        var runStart: Int = 0
        for v in 0..<min(codes.count, mesh.positions.count) {
            if v == 0 || codes[v] != codes[v - 1] { runStart = v }
            guard v - runStart < beadVertices else { continue }
            let seed: Int = codes[v] - 1
            guard seed >= 0, seed < level.seeds.count, seed < snapshot.seeds.count else {
                bad += 1
                continue
            }
            let centre: Vec3 = SceneCompiler.world(position: level.seeds[seed].position,
                                                   height: snapshot.seeds[seed].height, z: SceneCompiler.frontZ)
            let position: Vec3 = mesh.positions[v]
            if (position - centre).length > SceneCompiler.beadRadius + tolerance {
                if bad == 0 { first = "vertex \(v) code \(codes[v]) at (\(position.x), \(position.y), \(position.z))" }
                bad += 1
            }
        }
        if bad > 0 { r.code("\(name): \(bad) bead vertices away from their bead, first \(first)") }
    }

    /// T-013: the state uniforms of `snapshot` against its records, judgement, palette and variety.
    static func checkStates(_ snapshot: Snapshot, entry: Entry, isTarget: Bool, into r: inout SceneSweep) {
        let tag: String = "\(entry.level.id) [\(snapshot.setting.line)]"
        let palette: Palette = Palette(name: entry.palette)
        let variety: Variety = Variety(entry: entry)
        let states: States = States(snapshot: snapshot, palette: palette, variety: variety)
        if states.placed.count != States.maxSeeds || states.snagged.count != States.maxThorns {
            r.state("\(tag): sizes \(states.placed.count), \(states.snagged.count)")
            return
        }
        if states.seedCount != snapshot.seeds.count || states.thornCount != snapshot.thorns.count {
            r.state("\(tag): counts \(states.seedCount), \(states.thornCount)")
        }
        var unplaced: Bool = false
        for s in 0..<states.placed.count {
            let isPlaced: Bool = s < snapshot.seeds.count && snapshot.seeds[s].inSocket
            if s < snapshot.seeds.count && !isPlaced { unplaced = true }
            let want: Double = isPlaced ? 1 : 0
            if Double(states.placed[s]) != want { r.state("\(tag): placed \(s) \(states.placed[s]) ≠ \(want)") }
        }
        var snagged: Bool = false
        for t in 0..<states.snagged.count {
            let isSnagged: Bool = t < snapshot.thorns.count && snapshot.thorns[t].snagged
            if isSnagged { snagged = true }
            let want: Double = isSnagged ? 1 : 0
            if Double(states.snagged[t]) != want { r.state("\(tag): snagged \(t) \(states.snagged[t]) ≠ \(want)") }
        }
        if states.wallAdjustable.count < snapshot.walls.count || states.modeAdjustable.count < snapshot.beds.count {
            r.state("\(tag): \(states.wallAdjustable.count) wall and \(states.modeAdjustable.count) mode flags")
        } else {
            for w in 0..<states.wallAdjustable.count {
                let want: Double = w < snapshot.walls.count && snapshot.walls[w].adjustable ? 1 : 0
                if (states.wallAdjustable[w] ? 1.0 : 0.0) != want { r.state("\(tag): wall \(w) adjustable ≠ \(want)") }
            }
            for b in 0..<states.modeAdjustable.count {
                let want: Double = b < snapshot.beds.count && snapshot.beds[b].modeAdjustable ? 1 : 0
                if (states.modeAdjustable[b] ? 1.0 : 0.0) != want { r.state("\(tag): mode \(b) adjustable ≠ \(want)") }
            }
        }
        let solved: Bool = snapshot.judgement == "solved"
        if states.solved != solved { r.state("\(tag): solved \(states.solved), judgement \(snapshot.judgement)") }
        if states.palette != palette || states.palette.name != entry.palette {
            r.state("\(tag): palette \(states.palette.name) for \(entry.palette)")
        }
        let ripple: Double = entry.variety["ripple"] ?? .nan
        let glow: Double = entry.variety["glow"] ?? .nan
        let seedSize: Double = entry.variety["seedSize"] ?? .nan
        if states.variety.ripple != ripple || states.variety.glow != glow || states.variety.seedSize != seedSize {
            r.state("\(tag): the variety is not the entry's \(entry.variety)")
        }
        if isTarget {
            if unplaced || snagged || !solved || !states.solved {
                r.state("\(tag): the target is not shown solved (unplaced \(unplaced), snagged \(snagged))")
            }
        } else {
            if unplaced { r.unplacedStarts += 1 }
            if snagged { r.snaggedStarts += 1 }
            if !solved { r.unsolvedStarts += 1 }
        }
    }

    // MARK: Constants

    @Test func codeScalesLimitsAndPalettesAreTheAgreedValues() {
        #expect(States.maxSeeds == 12)
        #expect(States.maxThorns == 12)
        #expect(States.maxHeights == 97)
        #expect(Level.seedRange.upperBound == States.maxSeeds)
        #expect(Level.maxThorns == States.maxThorns)
        #expect(States.maxSeeds < Self.seedScale, "every seed and socket code s + 1 fits scale 16")
        #expect(States.maxThorns < Self.thornScale, "every thorn code t + 1 fits scale 16")
        for scale in [4, 16] {
            for code in 0..<scale {
                #expect(VertexCode.code(uvx: VertexCode.value(code: code, scale: scale), scale: scale) == code)
            }
        }
        #expect(PartClass.allCases.count == 10)
        #expect(Palette.allCases.count == Self.paletteNames.count)
        for palette in Palette.allCases {
            #expect(palette.name == Self.paletteNames[palette.rawValue])
            #expect(Palette(name: palette.name) == palette)
        }
        #expect(Palette(name: "unknown") == .meadow)
        #expect(Palette(name: "") == .meadow)
    }

    @Test func varietyRangesAreTheCurriculumRanges() throws {
        let neutral: Variety = Variety.neutral
        #expect(neutral.ripple == 1 && neutral.glow == 1 && neutral.seedSize == 1)
        #expect(Self.varietyRefusal(ripple: 0.85, glow: 0.8, seedSize: 0.9) == nil, "the lower corner is accepted")
        #expect(Self.varietyRefusal(ripple: 1.15, glow: 1.2, seedSize: 1.1) == nil, "the upper corner is accepted")
        let ripple: LookError? = Self.varietyRefusal(ripple: 1.2, glow: 1, seedSize: 1)
        #expect(Self.isRange(ripple, containing: "ripple", value: 1.2), "ripple 1.2: \(String(describing: ripple))")
        let seed: LookError? = Self.varietyRefusal(ripple: 1, glow: 1, seedSize: 0.8)
        #expect(Self.isRange(seed, containing: "seedSize", value: 0.8), "seedSize 0.8: \(String(describing: seed))")
        let nan: LookError? = Self.varietyRefusal(ripple: 1, glow: .nan, seedSize: 1)
        var nanGlow: Bool = false
        if case .range(let field, let value)? = nan { nanGlow = field.contains("glow") && value.isNaN }
        #expect(nanGlow, "NaN glow: \(String(describing: nan))")
        #expect(ripple?.reasonCode == Self.reasonCode)
        let curriculum: StandingWaveGardenCurriculum = try Self.catalog()
        var differing: [String] = []
        for entry in curriculum.entries {
            let variety: Variety = Variety(entry: entry)
            let accepted: LookError? = Self.varietyRefusal(ripple: entry.variety["ripple"] ?? .nan,
                                                           glow: entry.variety["glow"] ?? .nan,
                                                           seedSize: entry.variety["seedSize"] ?? .nan)
            if accepted != nil || variety.ripple != entry.variety["ripple"] || variety.glow != entry.variety["glow"]
                || variety.seedSize != entry.variety["seedSize"] {
                differing.append(entry.level.id)
            }
        }
        #expect(differing.isEmpty, "every curriculum variety is accepted and read by init(entry:): \(differing)")
    }

    // MARK: T-R03G1005-007 — the shading twin

    @Test func zeroVectorsGiveFiniteOutput() throws {
        let zero: SIMD3<Double> = SIMD3<Double>(0, 0, 0)
        let unit: SIMD3<Double> = SIMD3<Double>(0, 0, 1)
        let normals: [SIMD3<Double>] = [zero, unit, zero]
        let viewers: [SIMD3<Double>] = [unit, zero, zero]
        for tier in 0...3 {
            let look: GardenLook = try Self.look(tier)
            for partClass in Self.litClasses {
                for k in 0..<normals.count {
                    let c: SIMD3<Double> = Self.color(partClass, normal: normals[k], toViewer: viewers[k], look: look,
                                                      palette: .coral, eta: 0.7, solved: true, beat: 77)
                    let l: SIMD3<Double> = Self.linear(partClass, normal: normals[k], toViewer: viewers[k],
                                                       look: look, palette: .coral, eta: 0.7, solved: true, beat: 77)
                    #expect(LightPlane.inUnitRange(c), "tier \(tier) \(partClass) case \(k): \(c)")
                    #expect(LightPlane.isFinite(l), "tier \(tier) \(partClass) linear case \(k): \(l)")
                }
            }
        }
    }

    @Test func cappedClassesStayAtOrBelowTheirCapsOverTheGrid() throws {
        let n: Int = Self.gridSize
        let samples: [CappedSample] = Self.cappedSamples
        let palettes: [Palette] = Palette.allCases
        let variety: Variety = try Self.strongest()
        for tier in 0...3 {
            let look: GardenLook = try Self.look(tier)
            let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let p: SIMD3<Double> = Self.perpendicular(to: l)
            var highest: [Double] = Array(repeating: -1, count: samples.count)
            var outOfRange: Int = 0
            for i in 0..<n {
                let normal: SIMD3<Double> = LightPlane.inPlane(l, p, angle: Self.gridAngle(i))
                for j in 0..<n {
                    let viewer: SIMD3<Double> = LightPlane.inPlane(l, p, angle: Self.gridAngle(j))
                    let eta: Double = Double((i * 7 + j * 13) % n) / Double(n - 1)
                    let beat: Int = (i * 31 + j * 17) % look.beatPeriod
                    let palette: Palette = palettes[(i + j) % palettes.count]
                    for s in 0..<samples.count {
                        let c: SIMD3<Double> = Self.linear(samples[s].partClass, normal: normal, toViewer: viewer,
                                                           look: look, palette: palette, eta: eta, solved: false,
                                                           variety: variety, beat: beat)
                        highest[s] = max(highest[s], Self.luminance(c))
                    }
                    guard (i + j) % 4 == 0 else { continue }
                    for partClass in Self.litClasses {
                        for solved in [false, true] {
                            let c: SIMD3<Double> = Self.color(partClass, normal: normal, toViewer: viewer, look: look,
                                                              palette: palette, eta: eta, solved: solved,
                                                              variety: variety, beat: beat)
                            if !LightPlane.inUnitRange(c) { outOfRange += 1 }
                        }
                    }
                }
            }
            #expect(outOfRange == 0, "tier \(tier): every sampled encoded output lies in 0 … 1")
            for s in 0..<samples.count {
                let sample: CappedSample = samples[s]
                #expect(highest[s] >= 0, "tier \(tier) \(sample.label): measured")
                if sample.belowSoftStart {
                    #expect(highest[s] <= sample.cap + 1e-9,
                            "tier \(tier) \(sample.label): linear luminance \(highest[s]) ≤ cap \(sample.cap)")
                    #expect(highest[s] < Self.glowSoftStart, "tier \(tier) \(sample.label): below the soft start")
                } else {
                    #expect(highest[s] < sample.cap,
                            "tier \(tier) \(sample.label): linear luminance \(highest[s]) < \(sample.cap)")
                }
            }
            print("PROBE twin-caps tier=\(tier) highest=\(highest)")
            if let glow = look.glow {
                #expect(glow.softStart > Self.softStartAbove, "tier \(tier): soft start above every capped class")
            }
        }
    }

    @Test func solvedMembraneSeedsAndSocketsCrossTheThresholdAndTheOpenMembraneStaysBelow() throws {
        let viewer: SIMD3<Double> = Self.normalized(Self.probeView)
        let strongest: Variety = try Self.strongest()
        let smallSeeds: Variety = try Self.makeVariety(ripple: 1, glow: 1, seedSize: 0.9)
        var lowestSolved: Double = Double.infinity
        var lowestSeed: Double = Double.infinity
        var lowestSocket: Double = Double.infinity
        var highestOpen: Double = 0
        for tier in 0...3 {
            let look: GardenLook = try Self.look(tier)
            #expect(Self.pulse(look: look, variety: .neutral, beat: 0) == 1, "tier \(tier): pulse 1 at beat 0")
            for variety in [Variety.neutral, smallSeeds] {
                let seed: Double = Self.luminance(Self.linear(.seedPlaced, normal: viewer, toViewer: viewer,
                                                              look: look, variety: variety))
                #expect(seed > Self.glowThreshold, "tier \(tier) seedSize \(variety.seedSize): placed seed \(seed)")
                lowestSeed = min(lowestSeed, seed)
            }
            let socket: Double = Self.luminance(Self.linear(.socketLit, normal: viewer, toViewer: viewer, look: look))
            #expect(socket > Self.glowThreshold, "tier \(tier): lit socket \(socket) > 0.55 face-on")
            lowestSocket = min(lowestSocket, socket)
            let warn: SIMD3<Double> = Self.linear(.thornSnagged, normal: viewer, toViewer: viewer, look: look)
            #expect(warn.x > warn.y && warn.x > warn.z, "tier \(tier): a snagged thorn is red-dominant \(warn)")
            let peakBeat: Int = look.beatPeriod / 4
            for palette in Palette.allCases {
                for eta in [0.5, 0.75, 1.0] {
                    let y: Double = Self.luminance(Self.linear(.membrane, normal: viewer, toViewer: viewer,
                                                               look: look, palette: palette, eta: eta, solved: true))
                    #expect(y > Self.glowThreshold, "tier \(tier) \(palette) η \(eta): solved membrane \(y) > 0.55")
                    lowestSolved = min(lowestSolved, y)
                }
                var open: Double = 0
                for k in 0...32 {
                    let eta: Double = Double(k) / 32
                    for beat in [0, peakBeat, 3 * peakBeat] {
                        let c: SIMD3<Double> = Self.linear(.membrane, normal: viewer, toViewer: viewer, look: look,
                                                           palette: palette, eta: eta, solved: false,
                                                           variety: strongest, beat: beat)
                        open = max(open, Self.luminance(c))
                    }
                }
                #expect(open < Self.glowThreshold, "tier \(tier) \(palette): unsolved membrane peak \(open) < 0.55")
                highestOpen = max(highestOpen, open)
            }
        }
        print("PROBE glow-floor solved-membrane=\(lowestSolved) seed=\(lowestSeed) socket=\(lowestSocket) "
              + "open-peak=\(highestOpen)")
    }

    @Test func backFacingLightKeepsTheAmbientTerm() throws {
        for tier in 0...3 {
            let look: GardenLook = try Self.look(tier)
            let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let normal: SIMD3<Double> = -l
            let viewer: SIMD3<Double> = Self.perpendicular(to: l)
            for partClass in Self.litClasses {
                let c: SIMD3<Double> = Self.color(partClass, normal: normal, toViewer: viewer, look: look,
                                                  palette: .dusk, eta: 0.3)
                let y: Double = Self.luminance(Self.linear(partClass, normal: normal, toViewer: viewer, look: look,
                                                           palette: .dusk, eta: 0.3))
                #expect(LightPlane.inUnitRange(c), "tier \(tier) \(partClass): \(c)")
                #expect(y > 0, "tier \(tier) \(partClass): the ambient term remains (\(y))")
            }
        }
    }

    @Test func crestGainAndFilmAreTheFormulasAndTheMembraneIsMonotoneInEta() throws {
        var checked: Int = 0
        var falling: [String] = []
        let varieties: [Variety] = try Self.cornerVarieties()
        for tier in 0...3 {
            let look: GardenLook = try Self.look(tier)
            for k in 0...64 {
                let eta: Double = Double(k) / 64
                for solved in [false, true] {
                    for pulse in [0.75, 1.0, 1.25] {
                        let want: Double = (look.crestBase + look.crestSpan * eta * pulse)
                            * (solved ? look.solvedGain : 1)
                        let got: Double = look.crestGain(eta: eta, pulse: pulse, solved: solved)
                        #expect(abs(got - want) <= Self.twinTolerance)
                    }
                }
                let film: Double = look.filmMin + (look.filmMax - look.filmMin) * eta
                #expect(abs(look.filmThickness(eta: eta) - film) <= Self.tolerance)
            }
            let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let p: SIMD3<Double> = Self.perpendicular(to: l)
            let viewer: SIMD3<Double> = Self.normalized(Self.probeView)
            for i in stride(from: 0, to: Self.gridSize, by: 9) {
                let normal: SIMD3<Double> = LightPlane.inPlane(l, p, angle: Self.gridAngle(i))
                for palette in Palette.allCases {
                    for solved in [false, true] {
                        for beat in [0, 120, 360] {
                            let variety: Variety = varieties[(i + beat) % varieties.count]
                            var previous: Double = -Double.infinity
                            var first: Double = 0
                            var last: Double = 0
                            for k in 0...64 {
                                let eta: Double = Double(k) / 64
                                let y: Double = Self.luminance(Self.linear(.membrane, normal: normal,
                                                                           toViewer: viewer, look: look,
                                                                           palette: palette, eta: eta, solved: solved,
                                                                           variety: variety, beat: beat))
                                if y < previous - 1e-15 {
                                    falling.append("tier \(tier) i \(i) \(palette) beat \(beat) η \(eta)")
                                }
                                if k == 0 { first = y }
                                last = y
                                previous = y
                                checked += 1
                            }
                            #expect(last > first, "tier \(tier) i \(i) \(palette): the antinode outshines the node")
                        }
                    }
                }
            }
        }
        print("PROBE membrane-monotone checked=\(checked) falling=\(falling.count)")
        #expect(checked > 0)
        #expect(falling.isEmpty, "the membrane is monotone in η: \(falling.prefix(20))")
    }

    @Test func membraneWithoutFilmDependsOnEtaOnlyThroughItsCrest() throws {
        let tierThree: GardenLook = try Self.look(3)
        #expect(tierThree.filmShare == 0, "tier 3 has no film")
        var fields: LookFields = try Self.standardFields()
        fields.filmShare = 0
        let noFilm: GardenLook = try Self.makeLook(fields)
        let tierZero: GardenLook = try Self.look(0)
        var worst: Double = 0
        var filmSpread: Double = 0
        let looks: [GardenLook] = [tierThree, noFilm, tierZero]
        for index in 0..<looks.count {
            let look: GardenLook = looks[index]
            let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let p: SIMD3<Double> = Self.perpendicular(to: l)
            for i in stride(from: 0, to: Self.gridSize, by: 3) {
                let normal: SIMD3<Double> = LightPlane.inPlane(l, p, angle: Self.gridAngle(i))
                for j in stride(from: 0, to: Self.gridSize, by: 3) {
                    let viewer: SIMD3<Double> = LightPlane.inPlane(l, p, angle: Self.gridAngle(j))
                    let palette: Palette = Palette.allCases[(i + j) % Palette.allCases.count]
                    let solved: Bool = (i + j) % 2 == 0
                    let zero: SIMD3<Double> = Self.linear(.membrane, normal: normal, toViewer: viewer, look: look,
                                                          palette: palette, solved: solved)
                        - Self.emission(look: look, palette: palette, eta: 0, solved: solved, variety: .neutral,
                                        beat: 0)
                    for k in 1...4 {
                        let eta: Double = Double(k) / 4
                        let rest: SIMD3<Double> = Self.linear(.membrane, normal: normal, toViewer: viewer,
                                                              look: look, palette: palette, eta: eta, solved: solved)
                            - Self.emission(look: look, palette: palette, eta: eta, solved: solved,
                                            variety: .neutral, beat: 0)
                        if index < 2 {
                            worst = max(worst, Self.difference(rest, zero))
                        } else {
                            filmSpread = max(filmSpread, Self.difference(rest, zero))
                        }
                    }
                }
            }
        }
        print("PROBE membrane-no-film worst=\(worst) tier0-film-spread=\(filmSpread)")
        #expect(worst <= Self.twinTolerance, "at filmShare 0 only the crest emission depends on η (\(worst))")
        #expect(filmSpread > 1e-6, "at tier 0 the film shows η (\(filmSpread))")
    }

    @Test func theFilmsAtThreeHeightsDifferPairwise() throws {
        let etas: [Double] = [0, 0.5, 1]
        for tier in 0...2 {
            let look: GardenLook = try Self.look(tier)
            #expect(look.filmShare > 0)
            var films: [SIMD3<Double>] = []
            for eta in etas {
                films.append(GlassShading.film(cosTheta: 0.8, thicknessNm: look.filmThickness(eta: eta),
                                               filmIndex: look.filmIndex, strength: 1) * look.filmShare)
            }
            var least: Double = Double.infinity
            for a in 0..<etas.count {
                for b in (a + 1)..<etas.count {
                    least = min(least, Self.distance(films[a], films[b]))
                }
            }
            print("PROBE membrane-films tier=\(tier) film-least=\(least)")
            #expect(least >= 0.05, "tier \(tier): the films differ pairwise by ≥ 0.05 (\(least))")
        }
    }

    @Test func backdropIsTheSharedGradientBrightestAtTheCentre() throws {
        var qs: [Double] = [-0.5, Double.nan, Double.infinity, 3]
        for k in 0...60 { qs.append(Double(k) / 40) }
        for tier in 0...3 {
            let look: GardenLook = try Self.look(tier)
            #expect(look.backdrops.count == Palette.allCases.count)
            for palette in Palette.allCases {
                let gradient: RadialGradient = look.backdrop(palette)
                #expect(gradient == look.backdrops[palette.rawValue])
                let centre: Double = Self.luminance(gradient.color(at: 0))
                for q in qs {
                    let linear: SIMD3<Double> = gradient.color(at: q)
                    let y: Double = Self.luminance(linear)
                    #expect(y < 0.05, "tier \(tier) \(palette) q \(q): luminance \(y)")
                    #expect(max(linear.x, linear.y, linear.z) <= 0.05, "tier \(tier) \(palette) q \(q): channels")
                    #expect(y <= centre + 1e-15, "tier \(tier) \(palette) q \(q): brightest at the centre")
                    let got: SIMD3<Double> = GardenShading.backdrop(q: q, look: look, palette: palette)
                    #expect(got == LitShading.encode(linear), "tier \(tier) \(palette) q \(q): the shared gradient")
                    #expect(GardenShading.backdropLinear(q: q, look: look, palette: palette) == linear)
                }
                #expect(Self.luminance(gradient.color(at: 1)) < centre, "tier \(tier) \(palette): darker outside")
            }
        }
    }

    // MARK: T-R03G1005-011 — heights, η and part codes

    @Test func heightsEtaAndCodesFollowTheCoreOverTheCurriculum() {
        let s: SceneSweep = Self.sweep
        print("PROBE codes scenes=\(s.scenes) vertices=\(s.vertices)")
        print("PROBE eta cells=\(s.cells) between=\(s.between)")
        print("PROBE eta-beyond values=\(s.beyond) extra-rows=\(s.extraRows)")
        #expect(s.loadError == nil, "curriculum: \(s.loadError ?? "")")
        #expect(s.scenes == 200, "100 levels × start and target")
        #expect(s.extraRows == 30, "5 still levels × 2 settings × rows 1 … 3")
        #expect(s.vertices > 0)
        #expect(s.cells > 0)
        #expect(s.between > 0)
        #expect(s.codeProblemCount == 0, "\(s.codeProblemCount) problems: \(s.codeProblems)")
    }

    @Test func partsWithAVertexRemovedAreRefused() throws {
        let curriculum: StandingWaveGardenCurriculum = try Self.catalog()
        var chosen: Entry? = nil
        for entry in curriculum.entries where entry.index >= 80 && !entry.level.thorns.isEmpty {
            chosen = entry
            break
        }
        if chosen == nil {
            for entry in curriculum.entries where !entry.level.thorns.isEmpty {
                chosen = entry
                break
            }
        }
        let entry: Entry = try #require(chosen, "a level with a thorn")
        let level: Level = entry.level
        let snapshot: Snapshot = try SceneCompiler.compile(level, setting: entry.target, tier: 0)
        var tested: [GardenPartKind] = []
        for i in 0..<snapshot.parts.count {
            let part: Part = snapshot.parts[i]
            if part.kind == .wall {
                #expect(try GardenPartCodes.coded(part, snapshot: snapshot, level: level) == nil, "walls are uncoded")
                continue
            }
            guard !tested.contains(part.kind) else { continue }
            tested.append(part.kind)
            let broken: Part = Part(kind: part.kind, index: part.index, role: part.role,
                                    mesh: Self.droppingLastVertex(part.mesh))
            var refusedName: String? = nil
            do throws(LookError) {
                _ = try GardenPartCodes.coded(broken, snapshot: snapshot, level: level)
            } catch {
                if case .codes(let name) = error { refusedName = name }
                #expect(error.reasonCode == Self.reasonCode)
            }
            let name: String = try #require(refusedName, "\(part.kind.rawValue) \(part.index): refused as .codes")
            #expect(name.contains(part.kind.rawValue), "the refusal names the part: \(name)")
            let changed: Snapshot = Self.replacing(snapshot, part: i, with: broken)
            let coded: (parts: [Part], reason: String?) = GardenPartCodes.codedParts(changed, level: level)
            let reason: String = try #require(coded.reason, "\(part.kind.rawValue): codedParts reports a reason")
            #expect(reason.contains(part.kind.rawValue), "the reason names the part: \(reason)")
            try #require(coded.parts.count == snapshot.parts.count)
            let kept: Mesh = coded.parts[i].mesh
            #expect(kept.positions == broken.mesh.positions, "\(part.kind.rawValue): the mesh is kept")
            var nonZero: Int = 0
            for uv in kept.uvs where uv.x != 0 { nonZero += 1 }
            #expect(nonZero == 0, "\(part.kind.rawValue): an uncoded part keeps uv.x 0")
            for k in 0..<snapshot.parts.count where k != i {
                let other: Part = snapshot.parts[k]
                guard other.kind != .wall else {
                    #expect(coded.parts[k].mesh == other.mesh, "part \(k) is unchanged")
                    continue
                }
                let mesh: Mesh? = try GardenPartCodes.coded(other, snapshot: snapshot, level: level)
                #expect(mesh == coded.parts[k].mesh, "part \(k) is coded as before")
            }
        }
        #expect(tested.contains(.seeds), "a seeds mesh with one vertex removed is refused")
        #expect(tested.count == 5, "frame, membrane, seeds, sockets and thorns were refused: \(tested)")
    }

    // MARK: T-R03G1005-013 — states

    @Test func statesFollowTheRecordsOverTheCurriculum() {
        let s: SceneSweep = Self.sweep
        print("PROBE states scenes=\(s.scenes) unplaced=\(s.unplacedStarts) snagged=\(s.snaggedStarts)")
        #expect(s.loadError == nil, "curriculum: \(s.loadError ?? "")")
        #expect(s.scenes == 200)
        #expect(s.stateProblemCount == 0, "\(s.stateProblemCount) problems: \(s.stateProblems)")
        #expect(s.unsolvedStarts > 0, "the starts are not solved")
    }

    @Test func partClassesFollowTheStates() throws {
        let curriculum: StandingWaveGardenCurriculum = try Self.catalog()
        var checked: Int = 0
        for index in Self.stillIndices where index < curriculum.entries.count {
            let entry: Entry = curriculum.entries[index]
            let level: Level = entry.level
            for setting in [level.startSetting, entry.target] {
                let snapshot: Snapshot = try SceneCompiler.compile(level, setting: setting, tier: 0)
                let states: States = States(snapshot: snapshot, palette: Palette(name: entry.palette),
                                            variety: Variety(entry: entry))
                #expect(GardenShading.partClass(kind: .frame, code: 0, states: states) == .metal, "posts and ground")
                #expect(GardenShading.partClass(kind: .frame, code: 1, states: states) == .wallMark, "wall marks")
                #expect(GardenShading.partClass(kind: .membrane, code: 0, states: states) == .membrane, "the strip")
                for kind in [GardenPartKind.seeds, GardenPartKind.sockets, GardenPartKind.thorns] {
                    #expect(GardenShading.partClass(kind: kind, code: 0, states: states) == .metal, "\(kind) code 0")
                    let past: Int = max(States.maxSeeds, States.maxThorns) + 1
                    #expect(GardenShading.partClass(kind: kind, code: past, states: states) == .metal,
                            "\(kind) past its count")
                }
                for s in 0..<snapshot.seeds.count {
                    let placed: Bool = snapshot.seeds[s].inSocket
                    let seed: PartClass = placed ? .seedPlaced : .seedUnplaced
                    let socket: PartClass = placed ? .socketLit : .metal
                    #expect(GardenShading.partClass(kind: .seeds, code: s + 1, states: states) == seed, "seed \(s)")
                    #expect(GardenShading.partClass(kind: .sockets, code: s + 1, states: states) == socket,
                            "socket \(s)")
                }
                for t in 0..<snapshot.thorns.count {
                    let want: PartClass = snapshot.thorns[t].snagged ? .thornSnagged : .thornFrost
                    #expect(GardenShading.partClass(kind: .thorns, code: t + 1, states: states) == want, "thorn \(t)")
                }
                checked += 1
            }
        }
        #expect(checked == 10, "five still levels at start and target")
    }

    /// T-R03G1005-031: the adjustable classes follow the records in all 200 scenes (100 levels at start and target):
    /// membrane code 1 of bed b is pale glass exactly when bed b's mode may change, wall w is pale glass exactly when
    /// wall w moves; a bed or wall past the records is metal. Both kinds of each are seen.
    @Test func adjustableClassesFollowTheRecordsInEveryScene() throws {
        let curriculum: StandingWaveGardenCurriculum = try Self.catalog()
        var scenes: Int = 0
        var seen: Set<String> = []
        for entry in curriculum.entries {
            let level: Level = entry.level
            for setting in [level.startSetting, entry.target] {
                let snapshot: Snapshot = try SceneCompiler.compile(level, setting: setting, tier: 0)
                let states: States = States(snapshot: snapshot, palette: Palette(name: entry.palette),
                                            variety: Variety(entry: entry))
                for (b, record) in snapshot.beds.enumerated() {
                    let want: PartClass = record.modeAdjustable ? .paleGlass : .metal
                    let got: PartClass = GardenShading.partClass(kind: .membrane, code: 1, states: states, index: b)
                    #expect(got == want, "\(level.id) bed \(b) mode mark")
                    seen.insert("mode-\(record.modeAdjustable)")
                }
                for (w, record) in snapshot.walls.enumerated() {
                    let want: PartClass = record.adjustable ? .paleGlass : .metal
                    let got: PartClass = GardenShading.partClass(kind: .wall, code: 0, states: states, index: w)
                    #expect(got == want, "\(level.id) wall \(w)")
                    seen.insert("wall-\(record.adjustable)")
                }
                let pastBed: Int = snapshot.beds.count
                let pastWall: Int = snapshot.walls.count
                #expect(GardenShading.partClass(kind: .membrane, code: 1, states: states, index: pastBed) == .metal)
                #expect(GardenShading.partClass(kind: .wall, code: 0, states: states, index: pastWall) == .metal)
                #expect(GardenShading.partClass(kind: .wall, code: 0, states: states, index: -1) == .metal)
                scenes += 1
            }
        }
        #expect(scenes == 200, "100 levels at start and target")
        #expect(seen == ["mode-true", "mode-false", "wall-true", "wall-false"], "both kinds of mark and wall")
    }

    // MARK: T-R03G1005-015 — glow and pulse

    @Test func glowGraphsValidateOnEveryGlowingTierAndGlowVariety() throws {
        let widths: [Int] = [1_290, 2_048]
        let heights: [Int] = [2_796, 2_732]
        let glows: [Double] = [0.8, 1.0, 1.2]
        for tier in 0...2 {
            let look: GardenLook = try Self.look(tier)
            let base: GlowSetting = try #require(look.glow, "tier \(tier): a glow")
            for factor in glows {
                let variety: Variety = try Self.makeVariety(ripple: 1, glow: factor, seedSize: 1)
                let shared: GlowSetting = base.scaled(by: factor, softStartAbove: Self.softStartAbove)
                #expect(look.scaledGlow(variety: variety) == shared, "tier \(tier) glow \(factor): shared scaled glow")
                let graph: EffectGraphDescription = try #require(
                    GardenLookTable.standard.glowGraph(tier: tier, reduceFlashing: false, variety: variety))
                let reduced: EffectGraphDescription = try #require(
                    GardenLookTable.standard.glowGraph(tier: tier, reduceFlashing: true, variety: variety))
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
                let intensity: Double = try #require(pass.params["intensity"]?.first)
                let want: Double = min(Self.glowIntensities[tier] * factor, GlowSetting.intensityCap)
                #expect(abs(intensity - want) <= Self.twinTolerance, "tier \(tier) glow \(factor): \(intensity)")
                #expect(intensity <= GlowSetting.intensityCap)
                #expect(pass.params["radius"] == [Double(Self.glowRadii[tier])])
                #expect((pass.params["quality"] ?? [0]) == [Double(Self.glowQualities[tier])])
            }
        }
    }

    @Test func reduceFlashingHalvesTheGlowAndAppendsTheFlashLimit() throws {
        for tier in 0...2 {
            for factor in [0.8, 1.2] {
                let variety: Variety = try Self.makeVariety(ripple: 1, glow: factor, seedSize: 1)
                let graph: EffectGraphDescription = try #require(
                    GardenLookTable.standard.glowGraph(tier: tier, reduceFlashing: false, variety: variety))
                let reduced: EffectGraphDescription = try #require(
                    GardenLookTable.standard.glowGraph(tier: tier, reduceFlashing: true, variety: variety))
                let glow: EffectPassDescription = try #require(reduced.passes.first)
                #expect(glow.type == "emissive", "tier \(tier): the glow comes first")
                let full: Double = try #require(graph.passes.first?.params["intensity"]?.first)
                let half: Double = try #require(glow.params["intensity"]?.first)
                #expect(half == full * 0.5, "tier \(tier) glow \(factor): Reduce Flashing halves the intensity")
                let limit: EffectPassDescription = try #require(reduced.passes.last)
                #expect(reduced.passes.count == 2, "tier \(tier): the glow and the flash limit")
                #expect(limit.type == "flashLimit", "tier \(tier): the flash limit is the final pass")
                #expect(limit.id == GlowSetting.flashLimitPassID)
                #expect(Array(limit.inputs.values) == [glow.output], "tier \(tier): the limit reads the glow")
                #expect(reduced.output == GlowSetting.flashLimitOutput)
            }
        }
    }

    @Test func tierThreeHasNoGlowNoFilmAndNoPulse() throws {
        let look: GardenLook = try Self.look(3)
        let strongest: Variety = try Self.strongest()
        #expect(look.glow == nil)
        #expect(look.filmShare == 0, "tier 3: no film")
        #expect(look.pulseAmplitude == 0, "tier 3: no pulse")
        #expect(look.scaledGlow(variety: strongest) == nil)
        #expect(GardenLookTable.standard.glowGraph(tier: 3, reduceFlashing: false, variety: strongest) == nil)
        #expect(GardenLookTable.standard.glowGraph(tier: 3, reduceFlashing: true, variety: strongest) == nil)
        var moved: Int = 0
        for beat in 0..<look.beatPeriod where Self.pulse(look: look, variety: strongest, beat: beat) != 1 {
            moved += 1
        }
        #expect(moved == 0, "tier 3: the pulse is 1 on every beat")
    }

    @Test func pulseIsTheSharedGainAndStepsByAtMostTheSharedBound() throws {
        let varieties: [Variety] = try Self.cornerVarieties()
        let etas: [Double] = [0, 0.25, 0.5, 1]
        var worstTwin: Double = 0
        var worstStep: Double = 0
        for tier in 0...3 {
            let look: GardenLook = try Self.look(tier)
            #expect(look.beatPeriod == Self.beatPeriod)
            for variety in varieties {
                let bound: Double = Self.sharedBound(look, variety)
                for beat in -7..<(look.beatPeriod + 7) {
                    let got: Double = Self.pulse(look: look, variety: variety, beat: beat)
                    worstTwin = max(worstTwin, abs(got - Self.sharedPulse(look: look, variety: variety, beat: beat)))
                }
                for eta in etas {
                    for solved in [false, true] {
                        let factor: Double = solved ? look.solvedGain : 1
                        var worstPulse: Double = 0
                        var worstGain: Double = 0
                        for beat in 0..<look.beatPeriod {
                            let next: Int = (beat + 1) % look.beatPeriod
                            let a: Double = Self.pulse(look: look, variety: variety, beat: beat)
                            let b: Double = Self.pulse(look: look, variety: variety, beat: next)
                            worstPulse = max(worstPulse, abs(b - a))
                            let ga: Double = Self.twinGain(eta: eta, look: look, variety: variety, beat: beat,
                                                           solved: solved)
                            let gb: Double = Self.twinGain(eta: eta, look: look, variety: variety, beat: next,
                                                           solved: solved)
                            worstGain = max(worstGain, abs(gb - ga))
                        }
                        worstStep = max(worstStep, worstPulse)
                        #expect(worstPulse <= bound + 1e-12,
                                "tier \(tier) η \(eta): pulse step \(worstPulse) ≤ \(bound)")
                        let gainBound: Double = look.crestSpan * eta * factor * bound
                        #expect(worstGain <= gainBound + 1e-12,
                                "tier \(tier) η \(eta) solved \(solved): gain step \(worstGain) ≤ \(gainBound)")
                    }
                }
            }
        }
        print("PROBE pulse-bound twin-worst=\(worstTwin) step-worst=\(worstStep)")
        #expect(worstTwin <= Self.twinTolerance, "the twin's pulse is the shared travelling gain at wave 0")
    }

    @Test func cellOrderSurvivesEveryBeat() throws {
        let curriculum: StandingWaveGardenCurriculum = try Self.catalog()
        let look: GardenLook = try Self.look(0)
        let viewer: SIMD3<Double> = Self.normalized(Self.probeView)
        var beats: [Int] = []
        for beat in stride(from: 0, to: look.beatPeriod, by: 8) { beats.append(beat) }
        beats.append(look.beatPeriod / 4)
        beats.append(3 * look.beatPeriod / 4)
        var scenes: Int = 0
        var pairs: Int = 0
        var reversed: Int = 0
        for entry in curriculum.entries {
            let level: Level = entry.level
            let readout: GardenReadout = Field.readout(level, entry.target)
            let solved: Bool = Field.judge(level, entry.target).canonicalText == "solved"
            let palette: Palette = Palette(name: entry.palette)
            let variety: Variety = Variety(entry: entry)
            for b in 0..<readout.beds.count {
                let profile: [Int] = Field.profile(readout.beds[b])
                // The distinct |h| of the bed, ascending, with the number of cells at each.
                var levels: [Int] = []
                var counts: [Int] = []
                for h in profile {
                    let a: Int = abs(h)
                    if let at = levels.firstIndex(of: a) {
                        counts[at] += 1
                    } else {
                        levels.append(a)
                        counts.append(1)
                    }
                }
                var order: [Int] = []
                for value in levels.sorted() {
                    if let at = levels.firstIndex(of: value) { order.append(at) }
                }
                for i in 0..<order.count {
                    for j in (i + 1)..<max(order.count, i + 1) {
                        pairs += counts[order[i]] * counts[order[j]]
                    }
                }
                var flipped: Set<Int> = []
                for beat in beats {
                    var lums: [Double] = []
                    for at in order {
                        let eta: Double = Self.eta(height: Double(levels[at]))
                        lums.append(Self.luminance(Self.linear(.membrane, normal: viewer, toViewer: viewer,
                                                               look: look, palette: palette, eta: eta,
                                                               solved: solved, variety: variety, beat: beat)))
                    }
                    for i in 0..<lums.count {
                        for j in (i + 1)..<max(lums.count, i + 1) where lums[i] >= lums[j] {
                            flipped.insert(i * 1_000 + j)
                        }
                    }
                }
                for key in flipped {
                    let i: Int = key / 1_000
                    let j: Int = key % 1_000
                    reversed += counts[order[i]] * counts[order[j]]
                    if reversed <= 10 {
                        Issue.record("\(level.id) bed \(b): |h| \(levels[order[i]]) not below \(levels[order[j]])")
                    }
                }
            }
            scenes += 1
        }
        print("PROBE cell-order scenes=\(scenes) pairs=\(pairs) reversed=\(reversed)")
        #expect(scenes == 100)
        #expect(pairs > 0)
        #expect(reversed == 0, "the pulse scales the crest in place: no pair of cells swaps its order")
    }

    // MARK: T-R03G1005-020 — digest, table, refusals and governor

    @Test func lookDigestIsPinned() {
        let digest: String = GardenLookTable.standard.digest
        print("PROBE look-digest \(digest)")
        #expect(digest == GardenLookTable.standard.digest, "two reads agree")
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
        let table: GardenLookTable = GardenLookTable.standard
        let lines: [String] = table.lines()
        #expect(lines.count == 6, "header, shading constants and four tiers")
        #expect(table.encoded() == lines.joined())
        #expect(table.encoded().hasPrefix("swg-look 1\n"))
        #expect(!table.encoded().contains("\r"), "LF only")
        #expect(LookEncoding.digest(lines) == table.digest, "the digest is the shared encoding's digest of the lines")
        guard lines.count == 6 else { return }
        #expect(lines[0] == LookEncoding.line(["swg-look", "1"]))
        #expect(lines[1].hasSuffix("\n"))
        for tier in 0...3 {
            #expect(lines[tier + 2].hasPrefix("\(tier) "), "tier \(tier) line: \(lines[tier + 2])")
            #expect(lines[tier + 2].hasSuffix("\n"))
        }
    }

    @Test func standardTableHoldsTheSpecTierValues() throws {
        #expect(GardenLookTable.standard.looks.count == 4)
        for tier in 0...3 {
            let look: GardenLook = try Self.look(tier)
            #expect(look.tier == tier)
            #expect(look.crestColours.count == Palette.allCases.count)
            for palette in Palette.allCases {
                #expect(look.crestColour(palette) == look.crestColours[palette.rawValue], "tier \(tier) \(palette)")
            }
            #expect(look.filmShare == Self.filmShares[tier])
            #expect(look.pulseAmplitude == Self.pulseAmplitudes[tier])
            #expect(look.pulseAmplitude * 1.15 <= 0.5, "tier \(tier): the strongest ripple keeps the pulse ≤ 0.5")
            #expect(look.filmMin < look.filmMax)
            #expect(look.beatPeriod == Self.beatPeriod)
            if tier < 3 {
                let glow: GlowSetting = try #require(look.glow, "tier \(tier): a glow")
                #expect(glow.threshold == Self.glowThreshold)
                #expect(glow.knee == 0.5)
                #expect(glow.intensity == Self.glowIntensities[tier])
                #expect(glow.radius == Self.glowRadii[tier])
                #expect(glow.quality == Self.glowQualities[tier])
                #expect(glow.softStart > Self.softStartAbove)
                #expect(glow.intensity * 1.2 <= GlowSetting.intensityCap, "tier \(tier): glow 1.2 stays ≤ 1.5")
            } else {
                #expect(look.glow == nil)
            }
        }
        let fields: LookFields = try Self.standardFields()
        #expect(Self.lookRefusal(fields) == nil, "the table's tier-0 values rebuild")
        let built: GardenLook = try Self.makeLook(fields)
        let tierZero: GardenLook = try Self.look(0)
        #expect(built == tierZero, "the rebuilt tier-0 look is the table's tier 0")
    }

    @Test func invalidSettingsAreRefusedWithTheirExactErrors() throws {
        let standard: LookFields = try Self.standardFields()
        var refused: Int = 0
        // 0. Tier 4 (and −1) from the table and from the initialiser.
        let tierFour: LookError? = Self.tierRefusal(4)
        #expect(tierFour == .tier(4), "look(tier: 4) is refused")
        #expect(tierFour?.reasonCode == Self.reasonCode)
        #expect(Self.tierRefusal(-1) == .tier(-1), "look(tier: -1) is refused")
        var fields: LookFields = standard
        fields.tier = 4
        #expect(Self.lookRefusal(fields) == .tier(4))
        // 1. NaN key intensity: refused by the shared light, mapped by `GardenLook.light` to "light.keyIntensity".
        let lookNaN: LookError? = Self.lightRefusal(standard.light, keyIntensity: .nan)
        var nanKey: Bool = false
        if case .range(field: "light.keyIntensity", value: let value)? = lookNaN { nanKey = value.isNaN }
        #expect(nanKey, "NaN key intensity: got \(String(describing: lookNaN))")
        #expect(lookNaN?.reasonCode == Self.reasonCode)
        if nanKey { refused += 1 }
        // 2. Glow intensity 1.6, above `GlowSetting.intensityCap`: the shared refusal mapped by `GardenLook.glow`.
        let intensity: LookError? = Self.glowRefusal(intensity: 1.6)
        #expect(intensity == .range(field: "glow.intensity", value: 1.6))
        #expect(intensity?.reasonCode == Self.reasonCode)
        if intensity == .range(field: "glow.intensity", value: 1.6) { refused += 1 }
        // 3. Glow soft start 0.5 · (1 − 0.5) = 0.25, not above the warning cap 0.25.
        fields = standard
        fields.glow = try GlowSetting(threshold: 0.5, knee: 0.5, intensity: 1.0, radius: 8, quality: 0,
                                      softStartAbove: 0)
        let softStart: LookError? = Self.lookRefusal(fields)
        #expect(softStart == .range(field: "glow.softStart", value: 0.25), "soft start at the cap (init)")
        #expect(softStart?.reasonCode == Self.reasonCode)
        if softStart == .range(field: "glow.softStart", value: 0.25) { refused += 1 }
        #expect(Self.glowRefusal(threshold: 0.5, knee: 0.5) == .range(field: "glow.softStart", value: 0.25),
                "soft start at the cap (GardenLook.glow)")
        // 4. Beat period 721 (and 59).
        fields = standard
        fields.beatPeriod = 721
        let beat: LookError? = Self.lookRefusal(fields)
        #expect(beat == .range(field: "beatPeriod", value: 721))
        #expect(beat?.reasonCode == Self.reasonCode)
        if beat == .range(field: "beatPeriod", value: 721) { refused += 1 }
        fields.beatPeriod = 59
        #expect(Self.lookRefusal(fields) == .range(field: "beatPeriod", value: 59))
        // 5. Solved gain 4.5.
        fields = standard
        fields.solvedGain = 4.5
        let solved: LookError? = Self.lookRefusal(fields)
        #expect(solved == .range(field: "solvedGain", value: 4.5))
        #expect(solved?.reasonCode == Self.reasonCode)
        if solved == .range(field: "solvedGain", value: 4.5) { refused += 1 }
        // 6. Mark core 1.1.
        fields = standard
        fields.markCore = 1.1
        let mark: LookError? = Self.lookRefusal(fields)
        #expect(mark == .range(field: "markCore", value: 1.1))
        #expect(mark?.reasonCode == Self.reasonCode)
        if mark == .range(field: "markCore", value: 1.1) { refused += 1 }
        // 7. Pulse amplitude 0.45: inside its own range 0 … 0.5, but pulseAmplitude · 1.15 (the largest ripple) =
        // 0.5175 > 0.5; 0.43 (0.4945) is accepted.
        fields = standard
        fields.pulseAmplitude = 0.45
        let pulse: LookError? = Self.lookRefusal(fields)
        let pulseExact: Bool = Self.isRange(pulse, containing: "pulseAmplitude", value: 0.45)
        #expect(pulseExact, "pulseAmplitude 0.45 (· 1.15 > 0.5): got \(String(describing: pulse))")
        #expect(pulse?.reasonCode == Self.reasonCode)
        if pulseExact { refused += 1 }
        fields.pulseAmplitude = 0.43
        #expect(Self.lookRefusal(fields) == nil, "pulseAmplitude 0.43 · 1.15 ≤ 0.5 is accepted")
        // 8. Backdrop channel 0.06 on meadow (the shared gradient takes it; the look's ≤ 0.05 rule refuses it).
        fields = standard
        let meadow: RadialGradient = standard.backdrops[0]
        fields.backdrops[0] = try RadialGradient(inner: SIMD3<Double>(0.06, meadow.inner.y, meadow.inner.z),
                                                 outer: meadow.outer, radius: meadow.radius, falloff: meadow.falloff)
        let channel: LookError? = Self.lookRefusal(fields)
        #expect(channel == .range(field: "backdrop.meadow.inner.r", value: 0.06))
        #expect(channel?.reasonCode == Self.reasonCode)
        if channel == .range(field: "backdrop.meadow.inner.r", value: 0.06) { refused += 1 }
        // 9. Crest colour channel 1.2 (dusk's red).
        fields = standard
        let dusk: SIMD3<Double> = standard.crestColours[2]
        fields.crestColours[2] = SIMD3<Double>(1.2, dusk.y, dusk.z)
        let colour: LookError? = Self.lookRefusal(fields)
        #expect(colour == .range(field: "crestColours", value: 1.2))
        #expect(colour?.reasonCode == Self.reasonCode)
        if colour == .range(field: "crestColours", value: 1.2) { refused += 1 }
        // 10. Film minimum 600 with maximum 500: both in 100 … 800, refused by the order min < max (the field named is
        // the look's choice, "filmMin" or "filmMax", with the value it found).
        fields = standard
        fields.filmMin = 600
        fields.filmMax = 500
        let film: LookError? = Self.lookRefusal(fields)
        let filmMinRefused: Bool = film == .range(field: "filmMin", value: 600)
        let filmExact: Bool = filmMinRefused || film == .range(field: "filmMax", value: 500)
        #expect(filmExact, "filmMin 600 with filmMax 500: got \(String(describing: film))")
        #expect(film?.reasonCode == Self.reasonCode)
        if filmExact { refused += 1 }
        // 11. Variety glow 1.3, above the curriculum range 0.8 … 1.2.
        let glow: LookError? = Self.varietyRefusal(ripple: 1, glow: 1.3, seedSize: 1)
        let glowExact: Bool = Self.isRange(glow, containing: "glow", value: 1.3)
        #expect(glowExact, "variety glow 1.3: got \(String(describing: glow))")
        #expect(glow?.reasonCode == Self.reasonCode)
        if glowExact { refused += 1 }
        // A NaN in the look's own fields is refused as a range of that field.
        fields = standard
        fields.crestBase = .nan
        let nanBase: LookError? = Self.lookRefusal(fields)
        var isNaNBase: Bool = false
        if case .range(field: "crestBase", value: let value)? = nanBase { isNaNBase = value.isNaN }
        #expect(isNaNBase, "NaN crest base: got \(String(describing: nanBase))")
        #expect(refused >= 6, "at least six invalid settings refused exactly (\(refused))")
    }

    @Test func governorLevelsAreTableTiers() throws {
        let table: GardenLookTable = GardenLookTable.standard
        for level in 0...3 {
            let governor: FrameTimeGovernor = try table.governor(level: level, budget: 1.0 / 60.0)
            #expect(governor.levelCount == 4)
            #expect(governor.level == level)
            #expect(Self.tierRefusal(governor.level) == nil, "level \(level) is a tier")
        }
        var governor: FrameTimeGovernor = try table.governor(level: 0, budget: 1.0 / 60.0)
        for _ in 1...200 {
            let after: Int = governor.step(delta: 0.02)
            #expect(Self.tierRefusal(after) == nil, "level \(after) is a tier")
        }
        #expect(governor.level > 0, "a slow trace steps down from tier 0")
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
}
