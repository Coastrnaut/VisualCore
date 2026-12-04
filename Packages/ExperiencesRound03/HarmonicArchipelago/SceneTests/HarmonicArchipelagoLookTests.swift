// HarmonicArchipelagoLookTests — feature R03-G04-05 T-R03G0405-010, 014, 016, 018 and 021 (agent D)
// (FR-R03G0405-001 … 005, 007, 009, 012; spec US1 … US5 and edge cases; data-model.md; research D4 … D8, D10;
// contracts/look.md; analyze A2). Checked:
// - T-010, the CPU shading twin `ArchipelagoShading`: zero vectors give no NaN; over a 32 × 32 grid of normal and view
//   angles in the key light's plane, on every tier, specular included, the linear luminance of ghost membranes and
//   stones stays ≤ 0.25, of islands (rock and crown) ≤ 0.26 and of storms ≤ 0.20, and every encoded output lies in
//   0 … 1; the held membrane's sRGB-encoded peak at tier 0 reaches ≥ 0.6 at the shimmer crest with v = 1; the storm
//   rim (normal ⟂ view) is brighter than its face-on centre; the crown is brighter than the rock under the same
//   normal; a back-facing light keeps an ambient term > 0; `ArchipelagoColorRole.linear` holds the R03-G04-04 role
//   colours (`HarmonicArchipelagoGeometryDrawing.color(_:)`).
// - T-014, interference: over the 200 curriculum scenes (100 levels × start and target, tick 0) and all 7 ticks of
//   the 20 band-5 levels (catalog band 4, both settings), `lifts` equals samples[k].z − the field's rounded chord z
//   exactly (recomputed here from `HarmonicArchipelagoField.samples` and the anchors with the public
//   `GridPoint.roundedQuotient`, half away from zero, over the whole sum as the field writes it) and is 0 at both
//   anchors; `values` equals lift ÷ scale clamped to −1 … 1 within 1e-12; `scale` equals max(4,096, the largest
//   |lift| over every bridge and ticks 0 … 6); in every coloured scene (tick 0 of the 200 scenes and ticks 1 … 6 of
//   the band-5 targets) each membrane vertex carries uv.x = (value + 1) ÷ 2 of its ring (body ring index ÷ (sides
//   + 1), the two cap rings their end ring 0 and M) and keeps uv.y, positions, normals and indices; each island copy
//   flags exactly the vertices above anchor y + 0.02 (as many as the island mesh's vertices minus the rock
//   revolution's, A2); stones and storms are untouched; a membrane mesh with a wrong vertex count throws
//   `.interference`; the twin is monotone in v for fixed normal, view and beat.
// - T-016, membrane states over the same 200 scenes: held[b] = bridgeHolds(b) ∧ every clearanceHolds pair holding b;
//   allHeld at every target; at least one ghost at some start (counted); a level with one bridge needs no pair.
// - T-018: every glowing tier's graph validates at 1,290 × 2,796 and 2,048 × 2,732 within the default quota; Reduce
//   Flashing halves the intensity and appends the flash limit; tier 3 has no graph; `tick(beat:)` steps 0 … 6 once
//   every 60 beats at P = 420 (0 at beat 0, 6 at 419); the twin's held-membrane colour over one period is affine in
//   `TravellingWave.gain` and changes per frame by at most |emission| · `TravellingWave.maxStep`.
// - T-021: the look digest is pinned (`PROBE look-digest <hex>`; fails while the constant is "RECORD"); `look(tier:
//   4)` is refused; at least 6 invalid settings are refused with their exact errors and "r3-g04.look"; the governor's
//   levels are tiers and a slow trace from tier 0 reaches tier 1 at frame 30.
// - R03-G04-06 T-006, the selection: at select 0 every class is bit-equal; at 0.5 the crown, rock, held and ghost
//   membrane and stone are brighter on a fixed 8 × 8 normal grid with the lift's hue within 15° of the role; the
//   capped classes stay ≤ `selectionCap` 0.40; storms take no selection (`PROBE selection`).
// Explicit types, plain loops, no randomness, no time assertion, no rendering.
//
// Luminance conventions (as Prism Symphony, R03-G03-05): the caps are applied in linear light before the fit and
// encode, so they are measured on `ArchipelagoShading.linear`; the emitter peak is a target of the sRGB-encoded colour
// (what the 8-bit scene target holds), measured as Rec. 709 luminance of the encoded channels of `.color`.
//
// API assumptions beyond contracts/look.md and data-model.md (every call of an assumed signature goes through one
// helper below, so the lead aligns a name in one place):
// - `ArchipelagoShading.color/linear(_:role:normal:toViewer:look:uvx:uvy:beat:held:)` take the role as the linear
//   `SIMD3<Double>` (`ArchipelagoColorRole.linear`), normal and view as `SIMD3<Double>`; uvx is (v + 1) ÷ 2 for a
//   membrane and the crown flag (0 rock, 1 crown) for an island; uvy the arc fraction s.
// - `ArchipelagoInterference.membrane(_ mesh: Mesh, bridge:values:sides:)` (research D5 names a part):
//   the wrong-count refusal is matched as any `.interference(bridge:)`.
// - `ArchipelagoInterference.island(_ mesh:anchor:)` takes the anchor in world units (`SceneCompiler.world`).
// - `ArchipelagoMembraneStates(level:settings:)` and `ArchipelagoInterference.colored(_:level:)` are called through
//   helpers marked `try` (a warning only if they do not throw).
// - A glow cannot be built above `GlowSetting.intensityCap`, so intensity 1.6 is checked on the shared refusal the
//   look maps; the soft start rule is checked through the look (`.range(field: "glow.softStart", …)`). A NaN key
//   intensity is refused by the shared `LitLight` before a look exists; the look's `.light` case carries the code.
// - Shimmer + rhythm 0.85 cannot be built within both ranges (0.5 + 0.3 = 0.8 at most), so with 0.5 + 0.35 the
//   data-model order (ranges before the cross-field rule) gives `.range(field: "rhythmAmplitude", value: 0.35)`; a
//   sum-first implementation's `.range(field: "<a>+<b>", value: 0.85)` is accepted too.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreScenes
import VisualCoreShaderSource
import VisualCoreDiagnostics
import VisualCoreEffectsGraph
import VisualCoreParameters
import HarmonicArchipelagoCore
@testable import HarmonicArchipelagoScene

/// The look tests of Harmonic Archipelago (R03-G04-05): shading twin, interference, membrane states, glow, sway,
/// digest, refusals and governor.
@Suite struct HarmonicArchipelagoLookTests {
    typealias LookError = ArchipelagoLookError
    typealias Level = HarmonicArchipelagoLevel
    typealias Snapshot = ArchipelagoSceneSnapshot
    typealias Entry = ArchipelagoCurriculumEntry
    typealias Settings = ArchipelagoSettings
    typealias SceneCompiler = HarmonicArchipelagoSceneCompiler

    /// The look reason code of every refusal.
    static let reasonCode: String = "r3-g04.look"
    /// The pinned digest of `ArchipelagoLookTable.standard` (T-R03G0405-022 pins it after two agreeing host runs).
    static let pinnedDigest: String = "59fa8eed9d77422fd858cf9a5eb3aae7e676097e1a420f676344bfbdf80d60ef"
    /// Grid cells per axis of the twin sweep.
    static let gridSize: Int = 32
    /// Every part class.
    static let classes: [ArchipelagoPartClass] = [.island, .membrane, .stone, .storm]
    /// The luminance caps (linear): ghost membranes and stones, islands, storms.
    static let ghostCap: Double = 0.25
    static let islandCap: Double = 0.26
    static let stormCap: Double = 0.20
    /// The floor of the lift scale in grid units (clarification 2).
    static let scaleFloor: Int = 4_096
    /// The tolerance of interference values and uv.x.
    static let valueTolerance: Double = 1e-12
    /// The catalog band of the "band-5" levels (bands are 0 … 4).
    static let lastBand: Int = 4
    /// The crown flag threshold above the anchor (research D6).
    static let crownAbove: Double = 0.02
    /// The membrane ticks per setting.
    static let hold: Int = HarmonicArchipelagoLevel.hold
    /// The shimmer and rhythm amplitudes of tiers 0 … 3 (data-model.md).
    static let shimmerAmplitudes: [Double] = [0.15, 0.15, 0.12, 0]
    static let rhythmAmplitudes: [Double] = [0.12, 0.12, 0.08, 0.08]
    /// The glow intensities, radii and qualities of tiers 0 … 2 (data-model.md).
    static let glowIntensities: [Double] = [1.0, 0.9, 0.8]
    static let glowRadii: [Int] = [8, 6, 4]
    static let glowQualities: [Int] = [0, 0, 1]

    // MARK: Helpers — colour

    /// The linear role colour a part class is shaded with.
    static func role(of partClass: ArchipelagoPartClass) -> SIMD3<Double> {
        switch partClass {
        case .island: return ArchipelagoColorRole.island.linear
        case .membrane: return ArchipelagoColorRole.membrane.linear
        case .stone: return ArchipelagoColorRole.stone.linear
        case .storm: return ArchipelagoColorRole.storm.linear
        }
    }

    /// The twin's sRGB colour of one class (the only call of `ArchipelagoShading.color`).
    static func shade(_ partClass: ArchipelagoPartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                      look: ArchipelagoLook, uvx: Double = 0, uvy: Double = 0, beat: Int = 0,
                      held: Bool = false) -> SIMD3<Double> {
        ArchipelagoShading.color(partClass, role: role(of: partClass), normal: normal, toViewer: toViewer,
                                 look: look, uvx: uvx, uvy: uvy, beat: beat, held: held)
    }

    /// The twin's linear colour of one class before the fit and encode (the only call of `ArchipelagoShading.linear`).
    static func linear(_ partClass: ArchipelagoPartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                       look: ArchipelagoLook, uvx: Double = 0, uvy: Double = 0, beat: Int = 0,
                       held: Bool = false) -> SIMD3<Double> {
        ArchipelagoShading.linear(partClass, role: role(of: partClass), normal: normal, toViewer: toViewer,
                                  look: look, uvx: uvx, uvy: uvy, beat: beat, held: held)
    }

    /// Rec. 709 luminance of a linear colour.
    static func luminance(_ c: SIMD3<Double>) -> Double {
        0.2126 * c.x + 0.7152 * c.y + 0.0722 * c.z
    }

    /// Rec. 709 luminance of the sRGB-encoded channels themselves (the peak measure).
    static func encodedLuminance(_ encoded: SIMD3<Double>) -> Double {
        0.2126 * encoded.x + 0.7152 * encoded.y + 0.0722 * encoded.z
    }

    /// True when every channel is finite and within 0 … 1.
    static func inUnitRange(_ c: SIMD3<Double>) -> Bool {
        c.x.isFinite && c.y.isFinite && c.z.isFinite && c.x >= 0 && c.x <= 1 && c.y >= 0 && c.y <= 1
            && c.z >= 0 && c.z <= 1
    }

    /// True when every channel is finite.
    static func isFinite(_ c: SIMD3<Double>) -> Bool {
        c.x.isFinite && c.y.isFinite && c.z.isFinite
    }

    /// The unit vector of `v`.
    static func normalized(_ v: SIMD3<Double>) -> SIMD3<Double> {
        let length: Double = (v.x * v.x + v.y * v.y + v.z * v.z).squareRoot()
        return v / length
    }

    /// The cross product a × b.
    static func cross(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> SIMD3<Double> {
        SIMD3<Double>(a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x)
    }

    /// A unit vector perpendicular to `l`, so that `l` and it span the light's plane.
    static func perpendicular(to l: SIMD3<Double>) -> SIMD3<Double> {
        normalized(cross(l, SIMD3<Double>(0, 1, 0)))
    }

    /// The direction at angle `angle` from `l` towards `p`.
    static func inPlane(_ l: SIMD3<Double>, _ p: SIMD3<Double>, angle: Double) -> SIMD3<Double> {
        l * cos(angle) + p * sin(angle)
    }

    /// The angle of grid index `i`: π/2 · i / 31.
    static func gridAngle(_ i: Int) -> Double {
        Double.pi / 2 * Double(i) / Double(gridSize - 1)
    }

    /// The look of `tier` from the standard table.
    static func look(_ tier: Int) throws(LookError) -> ArchipelagoLook {
        try ArchipelagoLookTable.standard.look(tier: tier)
    }

    /// The shimmer crest of `look`: s = length ÷ 2 and b = P ÷ 4, where both sines are 1.
    static func crest(_ look: ArchipelagoLook) -> (uvy: Double, beat: Int) {
        (uvy: look.shimmerLength * 0.5, beat: look.beatPeriod / 4)
    }

    /// The spec's gain formula, computed independently (spec §Shimmer and rhythm).
    static func gainFormula(_ look: ArchipelagoLook, s: Double, beat: Int) -> Double {
        let period: Double = Double(look.beatPeriod)
        let b: Double = Double(beat)
        let wave: Double = look.shimmerAmplitude * sin(2 * Double.pi * (s / look.shimmerLength - b / period))
        let rhythm: Double = look.rhythmAmplitude * sin(2 * Double.pi * b / period)
        return look.membraneCore * (1 + wave + rhythm)
    }

    /// The shared travelling-wave gain of `look` at arc fraction `s` and `beat`.
    static func sharedGain(_ look: ArchipelagoLook, s: Double, beat: Int) -> Double {
        TravellingWave.gain(core: look.membraneCore, wave: look.shimmerAmplitude, length: look.shimmerLength,
                            rhythm: look.rhythmAmplitude, position: s, beat: beat, period: look.beatPeriod)
    }

    /// The shared per-frame gain bound of `look`.
    static func sharedBound(_ look: ArchipelagoLook) -> Double {
        TravellingWave.maxStep(core: look.membraneCore, wave: look.shimmerAmplitude, length: look.shimmerLength,
                               rhythm: look.rhythmAmplitude, period: look.beatPeriod)
    }

    // MARK: Helpers — refusals

    /// The standard light of data-model.md with an optional key intensity.
    static func light(keyIntensity: Double = 0.9) throws(LitShadingError) -> LitLight {
        try LitLight(keyLight: SIMD3<Double>(0.35, -0.45, 0.82), keyIntensity: keyIntensity,
                     ambientSky: SIMD3<Double>(0.10, 0.11, 0.14), ambientGround: SIMD3<Double>(0.03, 0.03, 0.04),
                     specularPower: 48, specularIntensity: 0.35)
    }

    /// A shared glow setting (the tier-0 values by default).
    static func glow(threshold: Double = 0.55, knee: Double = 0.5, intensity: Double = 1.0, radius: Int = 8,
                     quality: Int = 0, softStartAbove: Double = 0.26) throws(GlowSettingError) -> GlowSetting {
        try GlowSetting(threshold: threshold, knee: knee, intensity: intensity, radius: radius, quality: quality,
                        softStartAbove: softStartAbove)
    }

    /// The tier-0 look of data-model.md with fields changed (the only call of the look initializer).
    static func makeLook(tier: Int = 0, light: LitLight, rimPower: Double = 2.5, interference: Double = 0.6,
                         shimmerAmplitude: Double = 0.30, rhythmAmplitude: Double = 0.12, beatPeriod: Int = 420,
                         glow: GlowSetting?) throws(LookError) -> ArchipelagoLook {
        try ArchipelagoLook(tier: tier, light: light, rimPower: rimPower, rimIntensity: 0.6, membraneCore: 0.9,
                            interference: interference, stormRim: 0.5, shimmerLength: 0.25,
                            shimmerAmplitude: shimmerAmplitude, rhythmAmplitude: rhythmAmplitude,
                            beatPeriod: beatPeriod, glow: glow)
    }

    /// The refusal of `makeLook` with the given changes, or nil when it succeeds.
    static func lookRefusal(tier: Int = 0, light: LitLight, rimPower: Double = 2.5, interference: Double = 0.6,
                            shimmerAmplitude: Double = 0.30, rhythmAmplitude: Double = 0.12, beatPeriod: Int = 420,
                            glow: GlowSetting?) -> LookError? {
        do {
            _ = try makeLook(tier: tier, light: light, rimPower: rimPower, interference: interference,
                             shimmerAmplitude: shimmerAmplitude, rhythmAmplitude: rhythmAmplitude,
                             beatPeriod: beatPeriod, glow: glow)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of `ArchipelagoLookTable.standard.look(tier:)`, or nil when it succeeds.
    static func tierRefusal(_ tier: Int) -> LookError? {
        do {
            _ = try ArchipelagoLookTable.standard.look(tier: tier)
            return nil
        } catch {
            return error
        }
    }

    // MARK: Helpers — catalog and field

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<ArchipelagoCurriculum, ArchipelagoCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
    static func loadCatalog() -> Result<ArchipelagoCurriculum, ArchipelagoCurriculumError> {
        do {
            return .success(try ArchipelagoCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The bundled curriculum, or its load error.
    static func catalog() throws -> ArchipelagoCurriculum {
        try loaded.get()
    }

    /// The expected lifts of `bridge` at `settings` and `tick`, recomputed here: sample k's grid z minus the chord z
    /// roundedQuotient(p.z · (M − k) + q.z · k, M) of the anchors p and q (half away from zero, as the field).
    static func expectedLifts(_ level: Level, bridge: Int, settings: Settings, tick: Int) -> [Int] {
        let shape: ArchipelagoBridge = level.bridges[bridge]
        let m: Int = shape.segments
        let p: GridPoint = level.islands[shape.from].anchor
        let q: GridPoint = level.islands[shape.to].anchor
        let samples: [GridPoint] = HarmonicArchipelagoField.samples(level, bridge: bridge, settings: settings,
                                                                    tick: tick)
        var lifts: [Int] = []
        for k in 0..<samples.count {
            let chord: Int64 = GridPoint.roundedQuotient(Int64(p.z * (m - k) + q.z * k), Int64(m))
            lifts.append(samples[k].z - Int(chord))
        }
        return lifts
    }

    /// lift ÷ scale clamped to −1 … 1.
    static func expectedValue(_ lift: Int, scale: Int) -> Double {
        min(max(Double(lift) / Double(scale), -1), 1)
    }

    /// The number of distinct consecutive samples of `bridge` (the strip's ring count).
    static func ringCount(_ level: Level, bridge: Int, settings: Settings, tick: Int) -> Int {
        let samples: [GridPoint] = HarmonicArchipelagoField.samples(level, bridge: bridge, settings: settings,
                                                                    tick: tick)
        var count: Int = 0
        var last: GridPoint? = nil
        for sample in samples {
            if let previous = last, previous == sample { continue }
            count += 1
            last = sample
        }
        return count
    }

    /// The detail row `row` of the table, or row 0 when it is missing.
    static func detail(_ row: Int) -> ArchipelagoSceneDetail {
        let table: [ArchipelagoSceneDetail] = ArchipelagoSceneDetail.table
        return row >= 0 && row < table.count ? table[row] : table[0]
    }

    /// The strip sides of detail row `row`, clamped as `Mesh.strip` clamps them.
    static func sides(_ row: Int) -> Int {
        min(max(detail(row).stripSides, 4), 256)
    }

    /// The vertex count of the rock revolution of detail row `row` (−1 when it does not build).
    static func rockCount(_ row: Int) -> Int {
        do {
            let rock: Mesh = try Mesh.revolution(profile: SceneCompiler.rockProfile,
                                                 segments: detail(row).rockSegments)
            return rock.positions.count
        } catch {
            return -1
        }
    }

    /// The membrane states (the only call of `ArchipelagoMembraneStates`).
    static func states(_ level: Level, _ settings: Settings) throws -> ArchipelagoMembraneStates {
        try ArchipelagoMembraneStates(level: level, settings: settings)
    }

    /// The coloured scene (the only call of `ArchipelagoInterference.colored`).
    static func coloured(_ snapshot: Snapshot, _ level: Level) throws -> ArchipelagoColoredScene {
        try ArchipelagoInterference.colored(snapshot, level: level)
    }

    /// The part of `kind` and `index` in `parts`, or nil.
    static func part(_ parts: [ArchipelagoScenePart], _ kind: ArchipelagoPartKind,
                     _ index: Int) -> ArchipelagoScenePart? {
        for candidate in parts where candidate.kind == kind && candidate.index == index { return candidate }
        return nil
    }

    // MARK: Helpers — the 200-scene sweep

    /// What one (level, setting) of the sweep showed, without its meshes.
    struct SweepRecord: Sendable {
        /// "<id> <start|target>".
        let label: String
        let band: Int
        let isTarget: Bool
        let bridges: Int
        /// The compile, colouring or state error, or nil.
        let failure: String?
        /// The first interference problems found (at most 8), empty when the scene is correct.
        let problems: [String]
        /// The first membrane-state problems found (at most 8), empty when the states are correct.
        let stateProblems: [String]
        /// Lifts, rings and membrane vertices checked; crown-flagged island vertices seen.
        let lifts: Int
        let rings: Int
        let membraneVertices: Int
        let crownVertices: Int
        /// Membranes whose walkway repeats a sample (a refused colouring is expected there).
        let repeated: Int
        /// Whether the largest |lift| exceeded the floor.
        let aboveFloor: Bool
        /// Unheld membranes; whether a one-bridge level was checked.
        let ghosts: Int
        let singleBridge: Bool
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

    /// Checks the 200 scenes, one job per level (one `ArchipelagoSceneCache` for its settings and ticks).
    static func buildSweep() -> [SweepRecord] {
        guard let curriculum = try? loaded.get() else { return [] }
        let entries: [Entry] = curriculum.entries
        let box: SweepBox = SweepBox(count: entries.count * 2)
        DispatchQueue.concurrentPerform(iterations: entries.count) { (index: Int) in
            let entry: Entry = entries[index]
            var cache: ArchipelagoSceneCache = ArchipelagoSceneCache(level: entry.level)
            let settings: [(String, Settings)] = [("start", HarmonicArchipelagoPlay.start(of: entry.level)),
                                                  ("target", entry.target)]
            for (offset, setting) in settings.enumerated() {
                box.set(index * 2 + offset, sweepRecord(entry, name: setting.0, settings: setting.1,
                                                        cache: &cache))
            }
        }
        return box.all()
    }

    /// Mutable counters of one sweep record.
    struct Tally {
        var problems: [String] = []
        var stateProblems: [String] = []
        var lifts: Int = 0
        var rings: Int = 0
        var membraneVertices: Int = 0
        var crownVertices: Int = 0
        var repeated: Int = 0

        mutating func note(_ text: String) {
            if problems.count < 8 { problems.append(text) }
        }

        mutating func noteState(_ text: String) {
            if stateProblems.count < 8 { stateProblems.append(text) }
        }
    }

    /// One (level, setting): lifts, values and scale against the field; coloured scenes; membrane states.
    static func sweepRecord(_ entry: Entry, name: String, settings: Settings,
                            cache: inout ArchipelagoSceneCache) -> SweepRecord {
        let level: Level = entry.level
        let label: String = "\(level.id) \(name)"
        let isTarget: Bool = name == "target"
        let bridgeCount: Int = level.bridges.count
        var tally: Tally = Tally()
        // Expected lifts at every tick (the scale spans all seven).
        var expected: [[[Int]]] = []
        var largest: Int = 0
        for tick in 0..<hold {
            var row: [[Int]] = []
            for b in 0..<bridgeCount {
                let lifts: [Int] = expectedLifts(level, bridge: b, settings: settings, tick: tick)
                for lift in lifts { largest = max(largest, abs(lift)) }
                row.append(lifts)
            }
            expected.append(row)
        }
        let scale: Int = max(scaleFloor, largest)
        let reported: Int = ArchipelagoInterference.scale(level, settings: settings)
        if reported != scale { tally.note("\(label): scale \(reported), expected \(scale) (largest \(largest))") }
        // Lifts and values: tick 0, and every tick of the band-5 levels.
        let liftTicks: [Int] = entry.band == lastBand ? Array(0..<hold) : [0]
        for tick in liftTicks {
            for b in 0..<bridgeCount {
                checkLifts(level, bridge: b, settings: settings, tick: tick, expected: expected[tick][b],
                           scale: scale, label: label, tally: &tally)
            }
        }
        // Coloured scenes: tick 0, and ticks 1 … 6 of the band-5 targets.
        let colourTicks: [Int] = entry.band == lastBand && isTarget ? Array(0..<hold) : [0]
        for tick in colourTicks {
            let snapshot: Snapshot
            do {
                snapshot = try cache.snapshot(settings: settings, tick: tick, tier: 0)
            } catch {
                return failed(label, entry, isTarget, "compile tick \(tick): \(error)")
            }
            let scene: ArchipelagoColoredScene
            do {
                scene = try coloured(snapshot, level)
            } catch {
                return failed(label, entry, isTarget, "colouring tick \(tick): \(error)")
            }
            checkColoured(level, snapshot: snapshot, scene: scene, expected: expected[tick], scale: scale,
                          label: "\(label) tick \(tick)", tally: &tally)
        }
        // Membrane states against the field's verdicts.
        let state: ArchipelagoMembraneStates
        do {
            state = try states(level, settings)
        } catch {
            return failed(label, entry, isTarget, "states: \(error)")
        }
        let ghosts: Int = checkStates(level, settings: settings, state: state, isTarget: isTarget, label: label,
                                      tally: &tally)
        return SweepRecord(label: label, band: entry.band, isTarget: isTarget, bridges: bridgeCount, failure: nil,
                           problems: tally.problems, stateProblems: tally.stateProblems, lifts: tally.lifts,
                           rings: tally.rings,
                           membraneVertices: tally.membraneVertices, crownVertices: tally.crownVertices,
                           repeated: tally.repeated, aboveFloor: largest > scaleFloor, ghosts: ghosts,
                           singleBridge: bridgeCount == 1)
    }

    /// A record of a scene that could not be checked.
    static func failed(_ label: String, _ entry: Entry, _ isTarget: Bool, _ reason: String) -> SweepRecord {
        SweepRecord(label: label, band: entry.band, isTarget: isTarget, bridges: entry.level.bridges.count,
                    failure: reason, problems: [], stateProblems: [], lifts: 0, rings: 0, membraneVertices: 0,
                    crownVertices: 0,
                    repeated: 0, aboveFloor: false, ghosts: 0, singleBridge: false)
    }

    /// `lifts` exact and zero at both anchors; `values` = lift ÷ scale clamped, within 1e-12.
    static func checkLifts(_ level: Level, bridge b: Int, settings: Settings, tick: Int, expected: [Int], scale: Int,
                           label: String, tally: inout Tally) {
        let m: Int = level.bridges[b].segments
        let lifts: [Int] = ArchipelagoInterference.lifts(level, bridge: b, settings: settings, tick: tick)
        tally.lifts += lifts.count
        if lifts != expected { tally.note("\(label) bridge \(b) tick \(tick): lifts \(lifts) ≠ \(expected)") }
        if lifts.count != m + 1 { tally.note("\(label) bridge \(b) tick \(tick): \(lifts.count) lifts for M = \(m)") }
        if lifts.first != 0 || lifts.last != 0 { tally.note("\(label) bridge \(b) tick \(tick): anchors not 0") }
        let values: [Double] = ArchipelagoInterference.values(level, bridge: b, settings: settings, tick: tick,
                                                              scale: scale)
        if values.count != expected.count {
            tally.note("\(label) bridge \(b) tick \(tick): \(values.count) values")
            return
        }
        for k in 0..<values.count {
            let want: Double = expectedValue(expected[k], scale: scale)
            if !(abs(values[k] - want) <= valueTolerance) {
                tally.note("\(label) bridge \(b) tick \(tick) k \(k): value \(values[k]), expected \(want)")
            }
        }
    }

    /// The coloured scene against the snapshot: membranes by ring, islands by crown flag, the rest untouched.
    static func checkColoured(_ level: Level, snapshot: Snapshot, scene: ArchipelagoColoredScene,
                              expected: [[Int]], scale: Int, label: String, tally: inout Tally) {
        if scene.scale != scale { tally.note("\(label): coloured scale \(scene.scale), expected \(scale)") }
        if scene.parts.count != snapshot.parts.count {
            tally.note("\(label): \(scene.parts.count) coloured parts for \(snapshot.parts.count)")
        }
        let stride: Int = sides(snapshot.detailTier) + 1
        let rocks: Int = rockCount(snapshot.detailTier)
        var repeatedBridges: Set<Int> = []
        for original in snapshot.parts {
            let name: String = "\(label) \(original.kind.rawValue) \(original.index)"
            guard let copy = part(scene.parts, original.kind, original.index) else {
                tally.note("\(name): not coloured")
                continue
            }
            let a: Mesh = original.mesh
            let c: Mesh = copy.mesh
            if copy.role != original.role { tally.note("\(name): role changed") }
            if c.positions != a.positions || c.normals != a.normals || c.indices != a.indices {
                tally.note("\(name): positions, normals or indices changed")
                continue
            }
            if c.uvs.count != a.uvs.count || c.uvs.count != c.positions.count {
                tally.note("\(name): \(c.uvs.count) uvs for \(c.positions.count) positions")
                continue
            }
            switch original.kind {
            case .membrane:
                let b: Int = original.index
                let m: Int = level.bridges[b].segments
                let rings: Int = ringCount(level, bridge: b, settings: snapshot.settings, tick: snapshot.tick)
                if rings != m + 1 {
                    // A repeated sample shortens the strip: the colouring must refuse that membrane.
                    tally.repeated += 1
                    repeatedBridges.insert(b)
                    if scene.membraneFailures[b] == nil { tally.note("\(name): \(rings) rings but no failure") }
                    continue
                }
                if let reason = scene.membraneFailures[b] { tally.note("\(name): unexpected failure \(reason)") }
                if c.positions.count != (m + 3) * stride {
                    tally.note("\(name): \(c.positions.count) vertices, expected \((m + 3) * stride)")
                    continue
                }
                tally.rings += m + 1
                for v in 0..<c.positions.count {
                    let ring: Int
                    if v < (m + 1) * stride {
                        ring = v / stride
                    } else if v < (m + 2) * stride {
                        ring = 0
                    } else {
                        ring = m
                    }
                    let want: Double = (expectedValue(expected[b][ring], scale: scale) + 1) / 2
                    tally.membraneVertices += 1
                    if !(abs(c.uvs[v].x - want) <= valueTolerance) {
                        tally.note("\(name) vertex \(v) ring \(ring): uv.x \(c.uvs[v].x), expected \(want)")
                    }
                    if c.uvs[v].y != a.uvs[v].y { tally.note("\(name) vertex \(v): uv.y changed") }
                }
            case .island:
                let anchor: Vec3 = SceneCompiler.world(level.islands[original.index].anchor)
                var flagged: Int = 0
                for v in 0..<c.positions.count {
                    let crown: Bool = c.positions[v].y > anchor.y + crownAbove
                    if crown { flagged += 1 }
                    if c.uvs[v].x != (crown ? 1 : 0) { tally.note("\(name) vertex \(v): flag \(c.uvs[v].x)") }
                    if c.uvs[v].y != a.uvs[v].y { tally.note("\(name) vertex \(v): uv.y changed") }
                }
                tally.crownVertices += flagged
                if flagged != c.positions.count - rocks {
                    tally.note("\(name): \(flagged) crown vertices, expected \(c.positions.count) − \(rocks)")
                }
                let direct: Mesh = ArchipelagoInterference.island(a, anchor: anchor)
                if direct != c { tally.note("\(name): island(_:anchor:) differs from the coloured scene") }
            case .stones, .storm:
                if c != a { tally.note("\(name): mesh changed") }
            }
        }
        for key in scene.membraneFailures.keys where !repeatedBridges.contains(key) {
            tally.note("\(label): membrane \(key) failed: \(scene.membraneFailures[key] ?? "")")
        }
    }

    /// held[b] = bridgeHolds(b) ∧ every clearance pair holding b; allHeld; the ghost count.
    static func checkStates(_ level: Level, settings: Settings, state: ArchipelagoMembraneStates, isTarget: Bool,
                            label: String, tally: inout Tally) -> Int {
        let count: Int = level.bridges.count
        if state.held.count != count {
            tally.noteState("\(label): \(state.held.count) states for \(count) bridges")
            return 0
        }
        var expected: [Bool] = []
        for b in 0..<count {
            expected.append(HarmonicArchipelagoField.bridgeHolds(level, bridge: b, settings: settings))
        }
        if count > 1 {
            for first in 0..<(count - 1) {
                for second in (first + 1)..<count where !HarmonicArchipelagoField.clearanceHolds(
                    level, first: first, second: second, settings: settings) {
                    expected[first] = false
                    expected[second] = false
                }
            }
        }
        var ghosts: Int = 0
        var all: Bool = true
        for b in 0..<count {
            if state.held[b] != expected[b] { tally.noteState("\(label) bridge \(b): held \(state.held[b])") }
            if !expected[b] {
                ghosts += 1
                all = false
            }
        }
        if state.allHeld != all { tally.noteState("\(label): allHeld \(state.allHeld), expected \(all)") }
        if isTarget && !state.allHeld { tally.noteState("\(label): a membrane is a ghost at the target") }
        return ghosts
    }

    // MARK: Colour roles and classes

    @Test func colorRolesHaveTheirLinearValues() {
        // Equal to HarmonicArchipelagoGeometryDrawing.color(_:) (R03-G04-04); the parity tests compare on iOS.
        #expect(ArchipelagoColorRole.island.linear == SIMD3<Double>(1.00, 0.85, 0.30))
        #expect(ArchipelagoColorRole.membrane.linear == SIMD3<Double>(0.35, 0.85, 1.00))
        #expect(ArchipelagoColorRole.stone.linear == SIMD3<Double>(0.80, 0.90, 1.00))
        #expect(ArchipelagoColorRole.storm.linear == SIMD3<Double>(0.70, 0.35, 0.90))
    }

    @Test func partClassesFollowTheirKinds() {
        #expect(ArchipelagoPartClass(kind: .island) == .island)
        #expect(ArchipelagoPartClass(kind: .membrane) == .membrane)
        #expect(ArchipelagoPartClass(kind: .stones) == .stone)
        #expect(ArchipelagoPartClass(kind: .storm) == .storm)
        #expect(ArchipelagoPartClass.island.rawValue == 0)
        #expect(ArchipelagoPartClass.membrane.rawValue == 1)
        #expect(ArchipelagoPartClass.stone.rawValue == 2)
        #expect(ArchipelagoPartClass.storm.rawValue == 3)
    }

    @Test func shadingCapsAreTheDataModelConstants() {
        #expect(ArchipelagoShading.islandCap == Self.islandCap)
        #expect(ArchipelagoShading.ghostCap == Self.ghostCap)
        #expect(ArchipelagoShading.stormCap == Self.stormCap)
        #expect(Self.islandCap < 0.55 * (1 - 0.5), "the highest non-emissive cap is below the glow's soft start")
    }

    // MARK: T-R03G0405-010 — the shading twin

    @Test func zeroVectorsGiveFiniteOutput() throws {
        let zero: SIMD3<Double> = SIMD3<Double>(0, 0, 0)
        let unit: SIMD3<Double> = SIMD3<Double>(0, 0, 1)
        let pairs: [(SIMD3<Double>, SIMD3<Double>)] = [(zero, unit), (unit, zero), (zero, zero)]
        for tier in 0...3 {
            let look: ArchipelagoLook = try Self.look(tier)
            for partClass in Self.classes {
                for (normal, viewer) in pairs {
                    for held in [false, true] {
                        let c: SIMD3<Double> = Self.shade(partClass, normal: normal, toViewer: viewer, look: look,
                                                          uvx: 0.75, uvy: 0.4, beat: 30, held: held)
                        let l: SIMD3<Double> = Self.linear(partClass, normal: normal, toViewer: viewer, look: look,
                                                           uvx: 0.75, uvy: 0.4, beat: 30, held: held)
                        #expect(Self.inUnitRange(c), "tier \(tier) \(partClass) n=\(normal) v=\(viewer): \(c)")
                        #expect(Self.isFinite(l), "tier \(tier) \(partClass) linear n=\(normal) v=\(viewer): \(l)")
                    }
                }
            }
        }
    }

    @Test func everyOutputLiesInUnitRangeAndCappedClassesStayAtOrBelowTheirCaps() throws {
        let n: Int = Self.gridSize
        let uvxs: [Double] = [0, 0.5, 1]
        for tier in 0...3 {
            let look: ArchipelagoLook = try Self.look(tier)
            let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let p: SIMD3<Double> = Self.perpendicular(to: l)
            let period: Int = look.beatPeriod
            let beats: [Int] = [0, period / 4, period / 2]
            let uvys: [Double] = [0, Self.crest(look).uvy]
            var outOfRange: Int = 0
            var ghostHigh: Double = 0
            var stoneHigh: Double = 0
            var islandHigh: Double = 0
            var stormHigh: Double = 0
            for i in 0..<n {
                let normal: SIMD3<Double> = Self.inPlane(l, p, angle: Self.gridAngle(i))
                for j in 0..<n {
                    let viewer: SIMD3<Double> = Self.inPlane(l, p, angle: Self.gridAngle(j))
                    for beat in beats {
                        for uvy in uvys {
                            for uvx in uvxs {
                                for held in [false, true] {
                                    let c: SIMD3<Double> = Self.shade(.membrane, normal: normal, toViewer: viewer,
                                                                      look: look, uvx: uvx, uvy: uvy, beat: beat,
                                                                      held: held)
                                    if !Self.inUnitRange(c) { outOfRange += 1 }
                                }
                                let ghost: SIMD3<Double> = Self.linear(.membrane, normal: normal, toViewer: viewer,
                                                                       look: look, uvx: uvx, uvy: uvy, beat: beat,
                                                                       held: false)
                                ghostHigh = max(ghostHigh, Self.luminance(ghost))
                            }
                        }
                    }
                    for uvx in [0.0, 1.0] {
                        let c: SIMD3<Double> = Self.shade(.island, normal: normal, toViewer: viewer, look: look,
                                                          uvx: uvx)
                        if !Self.inUnitRange(c) { outOfRange += 1 }
                        let y: Double = Self.luminance(Self.linear(.island, normal: normal, toViewer: viewer,
                                                                   look: look, uvx: uvx))
                        islandHigh = max(islandHigh, y)
                    }
                    for partClass in [ArchipelagoPartClass.stone, .storm] {
                        let c: SIMD3<Double> = Self.shade(partClass, normal: normal, toViewer: viewer, look: look)
                        if !Self.inUnitRange(c) { outOfRange += 1 }
                        let y: Double = Self.luminance(Self.linear(partClass, normal: normal, toViewer: viewer,
                                                                   look: look))
                        if partClass == .stone { stoneHigh = max(stoneHigh, y) } else { stormHigh = max(stormHigh, y) }
                    }
                }
            }
            #expect(outOfRange == 0, "tier \(tier): every output lies in 0 … 1")
            #expect(ghostHigh <= Self.ghostCap + 1e-9, "tier \(tier) ghost membrane: linear luminance \(ghostHigh)")
            #expect(stoneHigh <= Self.ghostCap + 1e-9, "tier \(tier) stone: linear luminance \(stoneHigh)")
            #expect(islandHigh <= Self.islandCap + 1e-9, "tier \(tier) island: linear luminance \(islandHigh)")
            #expect(stormHigh <= Self.stormCap + 1e-9, "tier \(tier) storm: linear luminance \(stormHigh)")
        }
    }

    @Test func heldMembranePeakReachesTheGlowAtTierZero() throws {
        let n: Int = Self.gridSize
        let look: ArchipelagoLook = try Self.look(0)
        let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
        let p: SIMD3<Double> = Self.perpendicular(to: l)
        let top: (uvy: Double, beat: Int) = Self.crest(look)
        #expect(abs(Self.gainFormula(look, s: top.uvy, beat: top.beat)
                    - look.membraneCore * (1 + look.shimmerAmplitude + look.rhythmAmplitude)) <= 1e-12,
                "the crest is where both sines are 1")
        var peak: Double = 0
        for i in 0..<n {
            let normal: SIMD3<Double> = Self.inPlane(l, p, angle: Self.gridAngle(i))
            for j in 0..<n {
                let viewer: SIMD3<Double> = Self.inPlane(l, p, angle: Self.gridAngle(j))
                let c: SIMD3<Double> = Self.shade(.membrane, normal: normal, toViewer: viewer, look: look, uvx: 1,
                                                  uvy: top.uvy, beat: top.beat, held: true)
                peak = max(peak, Self.encodedLuminance(c))
            }
        }
        print("PROBE look-peak membrane \(peak)")
        #expect(peak >= 0.6, "held membrane peak at the crest with v = 1: \(peak) ≥ 0.6 (sRGB-encoded)")
        #expect(peak > 0.55 * (1 - 0.5), "the held membrane reaches the knee's soft start")
    }

    @Test func stormRimIsBrighterThanItsFaceOnCentre() throws {
        for tier in 0...3 {
            let look: ArchipelagoLook = try Self.look(tier)
            let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let viewer: SIMD3<Double> = Self.perpendicular(to: l)
            // The rim normal ⟂ the view and ⟂ the light (no diffuse on either sample), facing up rather than down.
            var rimNormal: SIMD3<Double> = Self.normalized(Self.cross(l, viewer))
            if rimNormal.z < 0 { rimNormal = -rimNormal }
            let rim: SIMD3<Double> = Self.linear(.storm, normal: rimNormal, toViewer: viewer, look: look)
            let face: SIMD3<Double> = Self.linear(.storm, normal: viewer, toViewer: viewer, look: look)
            #expect(Self.luminance(rim) > Self.luminance(face),
                    "tier \(tier): rim \(Self.luminance(rim)) > face-on \(Self.luminance(face))")
        }
    }

    @Test func crownIsBrighterThanRockUnderTheSameNormal() throws {
        let n: Int = Self.gridSize
        for tier in 0...3 {
            let look: ArchipelagoLook = try Self.look(tier)
            let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let p: SIMD3<Double> = Self.perpendicular(to: l)
            var darker: Int = 0
            for i in 0..<n {
                let normal: SIMD3<Double> = Self.inPlane(l, p, angle: Self.gridAngle(i))
                for j in 0..<n {
                    let viewer: SIMD3<Double> = Self.inPlane(l, p, angle: Self.gridAngle(j))
                    let crown: Double = Self.luminance(Self.linear(.island, normal: normal, toViewer: viewer,
                                                                   look: look, uvx: 1))
                    let rock: Double = Self.luminance(Self.linear(.island, normal: normal, toViewer: viewer,
                                                                  look: look, uvx: 0))
                    if crown < rock - 1e-12 { darker += 1 }
                }
            }
            #expect(darker == 0, "tier \(tier): the crown is never darker than the rock")
            // Away from the highlight (normal = light, view ≥ 30° off the mirror direction) strictly brighter.
            for j in 10..<n {
                let viewer: SIMD3<Double> = Self.inPlane(l, p, angle: Self.gridAngle(j))
                let crown: Double = Self.luminance(Self.linear(.island, normal: l, toViewer: viewer, look: look,
                                                               uvx: 1))
                let rock: Double = Self.luminance(Self.linear(.island, normal: l, toViewer: viewer, look: look,
                                                              uvx: 0))
                #expect(crown > rock, "tier \(tier) view \(j): crown \(crown) > rock \(rock)")
            }
        }
    }

    @Test func backFacingLightKeepsTheAmbientTerm() throws {
        for tier in 0...3 {
            let look: ArchipelagoLook = try Self.look(tier)
            let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let normal: SIMD3<Double> = -l
            let viewer: SIMD3<Double> = Self.perpendicular(to: l)
            for partClass in Self.classes {
                for held in [false, true] {
                    let c: SIMD3<Double> = Self.shade(partClass, normal: normal, toViewer: viewer, look: look,
                                                      uvx: 0.5, uvy: 0.3, held: held)
                    let y: Double = Self.luminance(Self.linear(partClass, normal: normal, toViewer: viewer,
                                                               look: look, uvx: 0.5, uvy: 0.3, held: held))
                    #expect(Self.inUnitRange(c), "tier \(tier) \(partClass): \(c)")
                    #expect(y > 0, "tier \(tier) \(partClass) held \(held): the ambient term remains")
                }
            }
        }
    }

    // MARK: T-R03G0405-014 — interference

    @Test func interferenceFollowsTheFieldOverTheCurriculum() throws {
        let curriculum: ArchipelagoCurriculum = try Self.catalog()
        var bandFive: Int = 0
        for entry in curriculum.entries where entry.band == Self.lastBand { bandFive += 1 }
        #expect(bandFive == 20, "20 band-5 levels (catalog band 4)")
        let records: [SweepRecord] = Self.sweep
        #expect(records.count == 200, "100 levels × start and target")
        var failed: Int = 0
        var lifts: Int = 0
        var rings: Int = 0
        var vertices: Int = 0
        var crowns: Int = 0
        var repeated: Int = 0
        var aboveFloor: Int = 0
        for record in records {
            if let failure = record.failure {
                failed += 1
                Issue.record("\(record.label): \(failure)")
                continue
            }
            for problem in record.problems { Issue.record("\(problem)") }
            lifts += record.lifts
            rings += record.rings
            vertices += record.membraneVertices
            crowns += record.crownVertices
            repeated += record.repeated
            if record.aboveFloor { aboveFloor += 1 }
        }
        print("PROBE interference-sweep scenes=\(records.count) lifts=\(lifts) rings=\(rings) vertices=\(vertices) "
              + "crowns=\(crowns) above-floor=\(aboveFloor) repeated=\(repeated)")
        #expect(failed == 0)
        #expect(lifts > 0 && rings > 0 && vertices > 0 && crowns > 0, "every kind of value was checked")
    }

    @Test func wrongMembraneVertexCountIsRefused() throws {
        let curriculum: ArchipelagoCurriculum = try Self.catalog()
        let entry: Entry = curriculum.entries[80]
        let level: Level = entry.level
        let snapshot: Snapshot = try SceneCompiler.compile(level, settings: entry.target, tick: 0, tier: 0)
        let membrane: ArchipelagoScenePart = try #require(Self.part(snapshot.parts, .membrane, 0))
        let sides: Int = Self.sides(snapshot.detailTier)
        let scale: Int = ArchipelagoInterference.scale(level, settings: entry.target)
        let values: [Double] = ArchipelagoInterference.values(level, bridge: 0, settings: entry.target, tick: 0,
                                                              scale: scale)
        let bridge: Int = membrane.index
        let good: Mesh = try ArchipelagoInterference.membrane(membrane.mesh, bridge: bridge, values: values,
                                                              sides: sides)
        #expect(good.positions == membrane.mesh.positions, "the right count colours")
        var short: Mesh = membrane.mesh
        short.positions.removeLast()
        short.normals.removeLast()
        short.uvs.removeLast()
        var refusals: [LookError] = []
        do throws(LookError) {
            _ = try ArchipelagoInterference.membrane(short, bridge: bridge, values: values, sides: sides)
            Issue.record("a membrane one vertex short was coloured")
        } catch {
            refusals.append(error)
        }
        do throws(LookError) {
            _ = try ArchipelagoInterference.membrane(membrane.mesh, bridge: bridge, values: values, sides: sides + 1)
            Issue.record("a membrane read with the wrong sides was coloured")
        } catch {
            refusals.append(error)
        }
        do throws(LookError) {
            _ = try ArchipelagoInterference.membrane(membrane.mesh, bridge: bridge, values: Array(values.dropLast()),
                                                     sides: sides)
            Issue.record("a membrane with one value too few was coloured")
        } catch {
            refusals.append(error)
        }
        #expect(refusals.count == 3)
        for refusal in refusals {
            var isInterference: Bool = false
            if case .interference = refusal { isInterference = true }
            #expect(isInterference, "refused with .interference: got \(refusal)")
            #expect(refusal.reasonCode == Self.reasonCode)
        }
        // A snapshot whose membrane 0 is replaced by the short mesh reports that membrane only.
        var parts: [ArchipelagoScenePart] = []
        for candidate in snapshot.parts {
            if candidate.kind == .membrane && candidate.index == 0 {
                parts.append(ArchipelagoScenePart(kind: .membrane, index: 0, role: .membrane, mesh: short))
            } else {
                parts.append(candidate)
            }
        }
        let broken: Snapshot = Snapshot(levelFingerprint: snapshot.levelFingerprint, settings: snapshot.settings,
                                        tick: snapshot.tick, tier: snapshot.tier, detailTier: snapshot.detailTier,
                                        parts: parts, vertexCount: snapshot.vertexCount,
                                        drawCalls: snapshot.drawCalls, boundsCentre: snapshot.boundsCentre,
                                        boundsRadius: snapshot.boundsRadius)
        let scene: ArchipelagoColoredScene = try Self.coloured(broken, level)
        #expect(scene.membraneFailures[0] != nil, "membrane 0 carries its failure reason")
        #expect(scene.membraneFailures.count == 1, "only membrane 0 fails: \(scene.membraneFailures)")
        #expect(scene.parts.count == snapshot.parts.count, "every part is still present")
        #expect(ArchipelagoLookError.interference(bridge: 0).reasonCode == Self.reasonCode)
    }

    @Test func twinIsMonotoneInTheInterferenceValue() throws {
        let steps: Int = 20
        let angles: [Int] = [0, 6, 12, 18, 24, 31]
        var checked: Int = 0
        for tier in 0...3 {
            let look: ArchipelagoLook = try Self.look(tier)
            let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let p: SIMD3<Double> = Self.perpendicular(to: l)
            let beats: [Int] = [0, look.beatPeriod / 4, look.beatPeriod / 2]
            for i in angles {
                let normal: SIMD3<Double> = Self.inPlane(l, p, angle: Self.gridAngle(i))
                for j in angles {
                    let viewer: SIMD3<Double> = Self.inPlane(l, p, angle: Self.gridAngle(j))
                    for beat in beats {
                        for held in [false, true] {
                            var previous: Double = -Double.infinity
                            var falls: Int = 0
                            for k in 0...steps {
                                let uvx: Double = Double(k) / Double(steps)
                                let y: Double = Self.luminance(Self.linear(.membrane, normal: normal,
                                                                           toViewer: viewer, look: look, uvx: uvx,
                                                                           uvy: 0.3, beat: beat, held: held))
                                if y < previous - 1e-12 { falls += 1 }
                                previous = y
                            }
                            checked += 1
                            #expect(falls == 0, "tier \(tier) n \(i) v \(j) beat \(beat) held \(held): monotone")
                        }
                        let low: Double = Self.luminance(Self.linear(.membrane, normal: normal, toViewer: viewer,
                                                                     look: look, uvx: 0, uvy: 0.3, beat: beat,
                                                                     held: true))
                        let high: Double = Self.luminance(Self.linear(.membrane, normal: normal, toViewer: viewer,
                                                                      look: look, uvx: 1, uvy: 0.3, beat: beat,
                                                                      held: true))
                        if look.interference > 0 { #expect(high > low, "tier \(tier): v = 1 brighter than v = −1") }
                    }
                }
            }
        }
        print("PROBE look-monotone runs=\(checked)")
    }

    // MARK: T-R03G0405-016 — membrane states

    @Test func membraneStatesFollowTheFieldOverTheCurriculum() throws {
        _ = try Self.catalog()
        let records: [SweepRecord] = Self.sweep
        #expect(records.count == 200)
        var ghosts: Int = 0
        var startLevelsWithGhost: Int = 0
        var singleBridge: Int = 0
        var targets: Int = 0
        for record in records where record.failure == nil {
            for problem in record.stateProblems { Issue.record("\(problem)") }
            ghosts += record.ghosts
            if !record.isTarget && record.ghosts > 0 { startLevelsWithGhost += 1 }
            if record.singleBridge { singleBridge += 1 }
            if record.isTarget {
                targets += 1
                #expect(record.ghosts == 0, "\(record.label): every membrane is held at the target")
            }
        }
        print("PROBE states scenes=\(records.count) ghosts=\(ghosts) start-levels-with-ghost=\(startLevelsWithGhost) "
              + "single-bridge-scenes=\(singleBridge)")
        #expect(targets == 100)
        #expect(startLevelsWithGhost > 0, "some start setting leaves a ghost")
        #expect(singleBridge > 0, "a one-bridge level was checked (no clearance pair)")
    }

    // MARK: T-R03G0405-018 — glow, sway and shimmer

    @Test func glowGraphsValidateOnEveryGlowingTier() throws {
        let sizes: [(width: Int, height: Int)] = [(width: 1_290, height: 2_796), (width: 2_048, height: 2_732)]
        for tier in 0...2 {
            let graph: EffectGraphDescription = try #require(
                ArchipelagoLookTable.standard.glowGraph(tier: tier, reduceFlashing: false))
            let reduced: EffectGraphDescription = try #require(
                ArchipelagoLookTable.standard.glowGraph(tier: tier, reduceFlashing: true))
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
            #expect(Array(pass.inputs.values) == [effectSceneSource], "tier \(tier): the pass reads the scene")
            #expect(pass.output == GlowSetting.output)
            #expect(graph.output == pass.output)
            #expect(pass.params["threshold"] == [0.55])
            #expect(pass.params["knee"] == [0.5])
            #expect(pass.params["intensity"] == [Self.glowIntensities[tier]])
            #expect(pass.params["radius"] == [Double(Self.glowRadii[tier])])
            #expect((pass.params["quality"] ?? [0]) == [Double(Self.glowQualities[tier])])
            #expect((pass.params["exposure"] ?? [0]) == [0], "tier \(tier): exposure 0")
            #expect((pass.params["tonemap"] ?? [0]) == [0], "tier \(tier): tone map 0")
        }
    }

    @Test func reduceFlashingHalvesTheGlowAndAppendsTheFlashLimit() throws {
        for tier in 0...2 {
            let graph: EffectGraphDescription = try #require(
                ArchipelagoLookTable.standard.glowGraph(tier: tier, reduceFlashing: false))
            let reduced: EffectGraphDescription = try #require(
                ArchipelagoLookTable.standard.glowGraph(tier: tier, reduceFlashing: true))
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
            #expect(reduced.output == limit.output, "tier \(tier): the limit's output is the graph's")
            #expect(reduced.output == GlowSetting.flashLimitOutput)
        }
    }

    @Test func tierThreeHasNoGlow() throws {
        let look: ArchipelagoLook = try Self.look(3)
        #expect(look.glow == nil)
        #expect(look.shimmerAmplitude == 0, "tier 3: no travelling shimmer")
        #expect(ArchipelagoLookTable.standard.glowGraph(tier: 3, reduceFlashing: false) == nil)
        #expect(ArchipelagoLookTable.standard.glowGraph(tier: 3, reduceFlashing: true) == nil)
    }

    @Test func tickStepsOnceEverySixtyBeats() throws {
        for tier in 0...3 {
            let look: ArchipelagoLook = try Self.look(tier)
            #expect(look.beatPeriod == 420)
            #expect(look.tick(beat: 0) == 0, "tier \(tier): tick 0 at beat 0")
            #expect(look.tick(beat: 419) == 6, "tier \(tier): tick 6 at beat 419")
            var changes: [Int] = []
            var previous: Int = look.tick(beat: 0)
            var wrong: Int = 0
            for beat in 0..<look.beatPeriod {
                let tick: Int = look.tick(beat: beat)
                if tick != beat / 60 { wrong += 1 }
                if tick != previous { changes.append(beat) }
                previous = tick
            }
            #expect(wrong == 0, "tier \(tier): tick = ⌊7 · b ÷ 420⌋")
            #expect(changes == [60, 120, 180, 240, 300, 360], "tier \(tier): one step every 60 beats")
        }
    }

    @Test func sharedGainEqualsTheFormulaAndStaysWithinItsBound() throws {
        for tier in 0...3 {
            let look: ArchipelagoLook = try Self.look(tier)
            let bound: Double = Self.sharedBound(look)
            var worst: Double = 0
            var mismatch: Double = 0
            for si in 0..<8 {
                let s: Double = Double(si) / 7
                for beat in 0..<look.beatPeriod {
                    let a: Double = Self.sharedGain(look, s: s, beat: beat)
                    let b: Double = Self.sharedGain(look, s: s, beat: (beat + 1) % look.beatPeriod)
                    worst = max(worst, abs(b - a))
                    mismatch = max(mismatch, abs(a - Self.gainFormula(look, s: s, beat: beat)))
                }
            }
            #expect(mismatch <= 1e-12, "tier \(tier): TravellingWave.gain equals the spec formula (\(mismatch))")
            #expect(worst <= bound + 1e-12, "tier \(tier): per-frame gain change \(worst) ≤ \(bound)")
        }
    }

    @Test func twinHeldMembraneChangesByAtMostTheSharedStep() throws {
        let uvys: [Double] = [0.1, 0.45, 0.9]
        var fitted: Int = 0
        for tier in 0...3 {
            let look: ArchipelagoLook = try Self.look(tier)
            let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let p: SIMD3<Double> = Self.perpendicular(to: l)
            let normal: SIMD3<Double> = Self.inPlane(l, p, angle: Self.gridAngle(12))
            let period: Int = look.beatPeriod
            let bound: Double = Self.sharedBound(look)
            let quarter: Int = period / 4
            for uvy in uvys {
                for uvx in [0.0, 0.5, 1.0] {
                    var colours: [SIMD3<Double>] = []
                    var gains: [Double] = []
                    for beat in 0..<period {
                        colours.append(Self.linear(.membrane, normal: normal, toViewer: p, look: look, uvx: uvx,
                                                   uvy: uvy, beat: beat, held: true))
                        gains.append(Self.sharedGain(look, s: uvy, beat: beat))
                    }
                    let g0: Double = gains[0]
                    let gq: Double = gains[quarter]
                    guard abs(g0 - gq) > 1e-6 else { continue }
                    for channel in 0..<3 {
                        fitted += 1
                        let emission: Double = (colours[0][channel] - colours[quarter][channel]) / (g0 - gq)
                        let base: Double = colours[0][channel] - g0 * emission
                        var worstResidual: Double = 0
                        var worstChange: Double = 0
                        for beat in 0..<period {
                            let predicted: Double = base + gains[beat] * emission
                            worstResidual = max(worstResidual, abs(colours[beat][channel] - predicted))
                            let next: Double = colours[(beat + 1) % period][channel]
                            worstChange = max(worstChange, abs(next - colours[beat][channel]))
                        }
                        #expect(worstResidual <= 1e-9,
                                "tier \(tier) s \(uvy) v \(uvx) ch \(channel): affine in the shared gain")
                        #expect(worstChange <= abs(emission) * bound + 1e-12,
                                "tier \(tier) s \(uvy) v \(uvx) ch \(channel): per-frame change \(worstChange)")
                    }
                }
            }
        }
        print("PROBE look-gain fitted-channels \(fitted)")
        #expect(fitted > 0, "at least one channel was fitted")
    }

    // MARK: T-R03G0405-021 — digest, table, refusals and governor

    @Test func lookDigestIsPinned() {
        let digest: String = ArchipelagoLookTable.standard.digest
        print("PROBE look-digest \(digest)")
        #expect(digest == ArchipelagoLookTable.standard.digest, "two reads agree")
        #expect(digest.count == 64)
        let hex: Set<Character> = Set("0123456789abcdef")
        #expect(digest.allSatisfy { (c: Character) -> Bool in hex.contains(c) }, "lowercase hex")
        if Self.pinnedDigest == "RECORD" {
            Issue.record("look digest not pinned yet: \(digest)")
        } else {
            #expect(digest == Self.pinnedDigest)
        }
    }

    @Test func encodingHasItsHeaderAndOneLinePerTier() {
        let text: String = ArchipelagoLookTable.standard.encoded()
        #expect(text.hasPrefix("ha-look 1\n"))
        #expect(text.hasSuffix("\n"), "every line ends with LF")
        let lines: [Substring] = text.split(separator: "\n", omittingEmptySubsequences: false)
        #expect(lines.count == 7, "header, shading constants, four tiers and the final empty piece")
        #expect(!text.contains("\r"), "LF only")
        var lineStrings: [String] = []
        for line in lines.dropLast() { lineStrings.append(String(line) + "\n") }
        #expect(LookEncoding.digest(lineStrings) == ArchipelagoLookTable.standard.digest,
                "the digest is the shared encoding's digest of the lines")
    }

    @Test func standardTableHoldsTheDataModelValues() throws {
        let key: SIMD3<Double> = Self.normalized(SIMD3<Double>(0.35, -0.45, 0.82))
        #expect(ArchipelagoLookTable.standard.tiers.count == 4)
        for tier in 0...3 {
            let look: ArchipelagoLook = try Self.look(tier)
            #expect(look.tier == tier)
            let error: SIMD3<Double> = look.light.keyLight - key
            #expect(abs(error.x) + abs(error.y) + abs(error.z) <= 1e-12, "tier \(tier): key light")
            #expect(look.light.keyIntensity == 0.9)
            #expect(look.light.ambientSky == SIMD3<Double>(0.10, 0.11, 0.14))
            #expect(look.light.ambientGround == SIMD3<Double>(0.03, 0.03, 0.04))
            #expect(look.light.specularPower == 48)
            #expect(look.light.specularIntensity == 0.35)
            #expect(look.rimPower == 2.5)
            #expect(look.rimIntensity == 0.25)
            #expect(look.membraneCore == 1.6)
            #expect(look.interference == 1.0)
            #expect(look.stormRim == 0.5)
            #expect(look.shimmerLength == 0.25)
            #expect(look.shimmerAmplitude == Self.shimmerAmplitudes[tier])
            #expect(look.rhythmAmplitude == Self.rhythmAmplitudes[tier])
            #expect(look.shimmerAmplitude + look.rhythmAmplitude <= 0.8)
            #expect(look.beatPeriod == 420)
            if tier < 3 {
                let glow: GlowSetting = try #require(look.glow, "tier \(tier): a glow")
                #expect(glow.threshold == 0.55)
                #expect(glow.knee == 0.5)
                #expect(glow.intensity == Self.glowIntensities[tier])
                #expect(glow.radius == Self.glowRadii[tier])
                #expect(glow.quality == Self.glowQualities[tier])
                #expect(glow.softStart > Self.islandCap, "tier \(tier): soft start above the island cap")
            } else {
                #expect(look.glow == nil)
            }
        }
        let standardLight: LitLight = try Self.light()
        let glow: GlowSetting = try Self.glow()
        #expect(Self.lookRefusal(light: standardLight, glow: glow) == nil, "the helper's tier-0 values are valid")
    }

    @Test func invalidSettingsAreRefusedWithTheirExactErrors() throws {
        let light: LitLight = try Self.light()
        let glow: GlowSetting = try Self.glow()
        var refused: Int = 0
        // 0. Tier 4 (and −1) from the table and from the initializer.
        let tierFour: LookError? = Self.tierRefusal(4)
        #expect(tierFour == .tier(4), "look(tier: 4) is refused")
        #expect(tierFour?.reasonCode == Self.reasonCode)
        #expect(Self.tierRefusal(-1) == .tier(-1), "look(tier: -1) is refused")
        #expect(Self.lookRefusal(tier: 4, light: light, glow: glow) == .tier(4), "ArchipelagoLook tier 4")
        // 1. NaN key intensity: the shared light refuses it; the look's `.light` case carries the look's code.
        var nanKey: Bool = false
        do {
            _ = try Self.light(keyIntensity: .nan)
        } catch {
            if case .keyIntensity(let value) = error { nanKey = value.isNaN }
        }
        #expect(nanKey, "NaN key intensity is refused with .keyIntensity(NaN)")
        if nanKey { refused += 1 }
        #expect(LookError.light(.keyIntensity(.nan)).reasonCode == Self.reasonCode)
        // A NaN in the look's own fields is refused as a range of that field.
        let nanRim: LookError? = Self.lookRefusal(light: light, rimPower: .nan, glow: glow)
        var isNaNRim: Bool = false
        if case .range(field: "rimPower", value: let value)? = nanRim { isNaNRim = value.isNaN }
        #expect(isNaNRim, "NaN rim power: got \(String(describing: nanRim))")
        // 2. Rim power 17.
        let rim: LookError? = Self.lookRefusal(light: light, rimPower: 17, glow: glow)
        #expect(rim == .range(field: "rimPower", value: 17))
        #expect(rim?.reasonCode == Self.reasonCode)
        if rim == .range(field: "rimPower", value: 17) { refused += 1 }
        // 3. Glow intensity 1.6, above `GlowSetting.intensityCap`: the shared setting refuses it.
        var intensity: GlowSettingError? = nil
        do {
            _ = try Self.glow(intensity: 1.6)
        } catch {
            intensity = error
        }
        #expect(intensity == .range(field: "intensity", value: 1.6))
        if intensity == .range(field: "intensity", value: 1.6) { refused += 1 }
        // 4. Glow soft start 0.52 · (1 − 0.5) = 0.26, not above the island cap: refused by the look.
        let lowGlow: GlowSetting = try Self.glow(threshold: 0.52, knee: 0.5, softStartAbove: 0)
        let softStart: LookError? = Self.lookRefusal(light: light, glow: lowGlow)
        #expect(softStart == .range(field: "glow.softStart", value: 0.52 * (1 - 0.5)), "soft start at the cap")
        #expect(softStart?.reasonCode == Self.reasonCode)
        if softStart == .range(field: "glow.softStart", value: 0.52 * (1 - 0.5)) { refused += 1 }
        var sharedSoftStart: GlowSettingError? = nil
        do {
            _ = try Self.glow(threshold: 0.52, knee: 0.5, softStartAbove: Self.islandCap)
        } catch {
            sharedSoftStart = error
        }
        #expect(sharedSoftStart == .range(field: "softStart", value: 0.52 * (1 - 0.5)))
        // 5. Beat period 421 (not a multiple of 7) and 63 (below 70).
        let beat: LookError? = Self.lookRefusal(light: light, beatPeriod: 421, glow: glow)
        #expect(beat == .beatPeriod(421))
        #expect(beat?.reasonCode == Self.reasonCode)
        if beat == .beatPeriod(421) { refused += 1 }
        #expect(Self.lookRefusal(light: light, beatPeriod: 63, glow: glow) == .beatPeriod(63))
        // 6. Shimmer + rhythm 0.85: ranges come first, so rhythm 0.35 (> 0.3) is the error (or the sum rule).
        let sum: LookError? = Self.lookRefusal(light: light, shimmerAmplitude: 0.5, rhythmAmplitude: 0.35, glow: glow)
        var sumRule: Bool = false
        if case .range(field: let field, value: let value)? = sum {
            sumRule = field.contains("+") && abs(value - 0.85) <= 1e-12
        }
        #expect(sum == .range(field: "rhythmAmplitude", value: 0.35) || sumRule,
                "shimmer + rhythm 0.85: got \(String(describing: sum))")
        #expect(sum?.reasonCode == Self.reasonCode)
        if sum != nil { refused += 1 }
        // 7. Interference 1.1.
        let interference: LookError? = Self.lookRefusal(light: light, interference: 1.1, glow: glow)
        #expect(interference == .range(field: "interference", value: 1.1))
        #expect(interference?.reasonCode == Self.reasonCode)
        if interference == .range(field: "interference", value: 1.1) { refused += 1 }
        #expect(refused >= 6, "at least six invalid settings refused exactly (\(refused))")
    }

    @Test func governorLevelsAreTableTiers() throws {
        let table: ArchipelagoLookTable = ArchipelagoLookTable.standard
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
        for _ in 0..<200 { slow.step(delta: 0.02) }
        #expect(slow.level == 3, "tier 3 is the floor")
        var refusedLevel: Bool = false
        do {
            _ = try table.governor(level: 4, budget: 1.0 / 60.0)
        } catch {
            refusedLevel = true
        }
        #expect(refusedLevel, "governor level 4 is refused")
    }

    // MARK: R03-G04-06 — selection (T-R03G0406-006, research D5, SC-R03G0406-007)

    /// The hue angle of a linear colour in degrees 0 ..< 360 (HSV), or nil for a grey.
    static func hueDegrees(_ c: SIMD3<Double>) -> Double? {
        let peak: Double = max(c.x, c.y, c.z)
        let low: Double = min(c.x, c.y, c.z)
        let chroma: Double = peak - low
        guard chroma > 1e-9 else { return nil }
        var h: Double
        if peak == c.x {
            h = (c.y - c.z) / chroma
        } else if peak == c.y {
            h = (c.z - c.x) / chroma + 2
        } else {
            h = (c.x - c.y) / chroma + 4
        }
        h *= 60
        return h < 0 ? h + 360 : h
    }

    /// The smaller angle between two hues in degrees.
    static func hueGap(_ a: Double, _ b: Double) -> Double {
        let d: Double = abs(a - b).truncatingRemainder(dividingBy: 360)
        return min(d, 360 - d)
    }

    /// Unit normals of a fixed 8 × 8 grid over the hemisphere facing +z (the viewer side).
    static func facingNormals() -> [SIMD3<Double>] {
        var normals: [SIMD3<Double>] = []
        for i in 0..<8 {
            for j in 0..<8 {
                let x: Double = (Double(i) + 0.5) / 8 * 1.6 - 0.8
                let y: Double = (Double(j) + 0.5) / 8 * 1.6 - 0.8
                let z: Double = (1 - min(x * x + y * y, 0.96)).squareRoot()
                let n: SIMD3<Double> = SIMD3<Double>(x, y, z)
                normals.append(n / (n * n).sum().squareRoot())
            }
        }
        return normals
    }

    /// One selectable case: the class, its uv.x, the held flag and a name.
    struct SelectionCase {
        let partClass: ArchipelagoPartClass
        let uvx: Double
        let held: Bool
        let name: String
        let capped: Bool
    }

    static let selectionCases: [SelectionCase] = [
        SelectionCase(partClass: .island, uvx: 1, held: true, name: "crown", capped: true),
        SelectionCase(partClass: .island, uvx: 0, held: true, name: "rock", capped: true),
        SelectionCase(partClass: .membrane, uvx: 0.5, held: true, name: "held membrane", capped: false),
        SelectionCase(partClass: .membrane, uvx: 0.5, held: false, name: "ghost membrane", capped: true),
        SelectionCase(partClass: .stone, uvx: 0, held: true, name: "stone", capped: true),
    ]

    @Test func selectionLiftsTheSelectedPartWithinItsHueAndCap() throws {
        #expect(ArchipelagoShading.selectionCap == 0.40)
        let toViewer: SIMD3<Double> = SIMD3<Double>(0, 0, 1)
        let normals: [SIMD3<Double>] = Self.facingNormals()
        let count: Double = Double(normals.count)
        for tier in 0...3 {
            let look: ArchipelagoLook = try Self.look(tier)
            for selection in Self.selectionCases {
                let role: SIMD3<Double> = Self.role(of: selection.partClass)
                var rise: Double = 0
                var gap: Double = 0
                for n in normals {
                    let plain: SIMD3<Double> = ArchipelagoShading.linear(
                        selection.partClass, role: role, normal: n, toViewer: toViewer, look: look,
                        uvx: selection.uvx, uvy: 0.3, beat: 0, held: selection.held)
                    for gain in [0.0, 0.5, 1.0] {
                        let lit: SIMD3<Double> = ArchipelagoShading.linear(
                            selection.partClass, role: role, normal: n, toViewer: toViewer, look: look,
                            uvx: selection.uvx, uvy: 0.3, beat: 0, held: selection.held, select: gain)
                        if gain == 0 { #expect(lit == plain, "\(selection.name): select 0 is bit-equal") }
                        if selection.capped {
                            #expect(Self.luminance(lit) <= ArchipelagoShading.selectionCap + 1e-12,
                                    "\(selection.name) tier \(tier): cap 0.40")
                        }
                        let encoded: SIMD3<Double> = ArchipelagoShading.color(
                            selection.partClass, role: role, normal: n, toViewer: toViewer, look: look,
                            uvx: selection.uvx, uvy: 0.3, beat: 0, held: selection.held, select: gain)
                        #expect(Self.inUnitRange(encoded), "\(selection.name): encoded in 0 … 1")
                        if gain == 0.5 {
                            rise += Self.luminance(lit) - Self.luminance(plain)
                            if let a = Self.hueDegrees(lit - plain), let b = Self.hueDegrees(role) {
                                gap += Self.hueGap(a, b)
                            }
                        }
                    }
                }
                print("PROBE selection tier=\(tier) \(selection.name) rise=\(rise / count) hue=\(gap / count)")
                #expect(rise / count > 0.01, "\(selection.name) tier \(tier): the selected part is brighter")
                #expect(gap / count <= 15, "\(selection.name) tier \(tier): the lift keeps the role hue")
            }
            for n in normals {
                let role: SIMD3<Double> = Self.role(of: .storm)
                let plain: SIMD3<Double> = ArchipelagoShading.linear(.storm, role: role, normal: n,
                                                                     toViewer: toViewer, look: look)
                let lit: SIMD3<Double> = ArchipelagoShading.linear(.storm, role: role, normal: n,
                                                                   toViewer: toViewer, look: look, select: 1)
                #expect(lit == plain, "storms take no selection")
            }
        }
    }
}
