// HarmonicHelixSceneTests — feature R03-G01-04 T-R03G0104-004, 006, 008 and 010 (agent B) (FR-R03G0104-001 … 010,
// 012; SC-R03G0104-001 … 005, 007, 008; spec US1 … US4; research D1 … D4; contracts/scene.md). The 100 curriculum
// levels are loaded once (`HelixCurriculum.load()`), and the 800 scenes (100 levels × start and witness setting ×
// tiers 0 … 3, tick 0) are compiled once per process into a shared static of compact records (counts, kinds,
// indices, roles, vertex and draw-call totals, detail tier, closure problems) that the count, budget and closure
// tests reuse. Checked: part counts and order (s spirals, r rings, v volumes, s markers); every spiral tube's ring
// centroid lies within 1e-9 · (1 + extent) of its world sample (grid ÷ 1,024) and every ring vertex 0.12 from it;
// one dial turn changes only its spiral's tube (and that spiral's marker only when sample 0 moved); spin ticks follow
// `HarmonicHelixField.samples`; every scene fits `FamilyBudget.round3(.waveMathematics, tier:)` and tier 3 uses at
// most 60 % of tier 0's vertices; an internal budget one vertex below the tier-0 count steps down to detail tier 1
// with the same parts, and 100 vertices are refused with `.budget`; every mesh validates closed, also on hand-built
// edge levels (zero-length volume, ring of radius 128 grid units, straight spiral, largest shape) and at tick 10,000;
// the internal spiral part builder turns a repeated point into a closed degenerate sphere of radius 0.12; 5 scene
// digests are pinned (after two agreeing host runs; `PROBE scene-digest <id> <hex>`); hh-021's witness replay
// gives the same digest list twice; compiling leaves the play state's fingerprint unchanged; `HelixSceneCache`
// equals `compile`, builds the level parts once and rebuilds only turned spirals; 8 refusals carry "r3-g01.scene" in
// the validation order tier, tick, steps; `PROBE scene-compile-ms` for the largest curriculum level (printed only).
// Explicit types, plain loops, no time assertion.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreScenes
import HarmonicHelixCore
@testable import HarmonicHelixScene

@Suite struct HarmonicHelixSceneTests {
    typealias Compiler = HarmonicHelixSceneCompiler
    typealias Level = HarmonicHelixLevel
    typealias Snapshot = HelixSceneSnapshot
    typealias SceneError = HarmonicHelixSceneError

    /// The scene reason code of every refusal.
    static let reasonCode: String = "r3-g01.scene"
    /// The pinned scene digests of hh-001, hh-021, hh-041, hh-061 and hh-081 at the witness setting, tick 0, tier 0
    /// (T-R03G0104-012: pinned 2026-12-03 after host-scene-r2 and r3 agreed).
    static let pinnedDigests: [String: String] = [
        "hh-001": "d7b0a5faae5062d4eddcf9b989d2cf9b427063002b44b35fb901c0225d19f27b",
        "hh-021": "8cecb64b9caac701652fbfbec36d6d125e078ac175146e78235a839c3553f59f",
        "hh-041": "1a18443342f4577076546b326b1b8d4b04b699f190e4d667caf0d10bf5a96ac8",
        "hh-061": "cdcb97aa7a3403d253d53441d2aa50ae2703a01896c450161587dc59065b453d",
        "hh-081": "1f262d29f05c0452975173d8ecd2699c32235ff4dcf57124de872aec70d39c4d",
    ]
    /// The catalog indices of the pinned levels.
    static let pinnedIndices: [Int] = [0, 20, 40, 60, 80]
    /// The far spin tick of `farTicksStayValid`.
    static let farTick: Int = 10_000

    // MARK: Shared catalog and sweep

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<HelixCurriculum, HelixCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
    static func loadCatalog() -> Result<HelixCurriculum, HelixCurriculumError> {
        do {
            return .success(try HelixCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The bundled curriculum, or its load error.
    static func catalog() throws -> HelixCurriculum {
        try loaded.get()
    }

    /// What one compiled scene of the sweep showed, without its meshes.
    struct SceneRecord: Sendable {
        /// "<id> <start|witness> tier <k>".
        let label: String
        /// The requested tier.
        let tier: Int
        /// The level's spiral, ring and volume counts.
        let spirals: Int
        let rings: Int
        let volumes: Int
        /// The compile error, or nil.
        let failure: String?
        /// The part kinds and indices in order.
        let kinds: [HelixPartKind]
        let indices: [Int]
        /// Whether every part's colour role matches its kind and index.
        let rolesMatch: Bool
        /// The snapshot's totals and detail tier.
        let vertexCount: Int
        let drawCalls: Int
        let detailTier: Int
        /// The summed vertex count of the part meshes.
        let meshVertices: Int
        /// The parts whose mesh does not validate closed, with the first problem.
        let openParts: [String]
        /// The number of parts marked degenerate.
        let degenerateParts: Int
        /// Whether the snapshot echoes its inputs (fingerprint, steps, tick, tier) and has a 64-digit digest.
        let echoesInputs: Bool
    }

    /// The 800 scenes, compiled once per process (catalog order; start then witness; tiers 0 … 3).
    static let sweep: [SceneRecord] = buildSweep()

    /// Compiles the 800 scenes into records, spread over the cores (each compile is pure and independent; the records
    /// keep the input order); empty when the catalog does not load.
    static func buildSweep() -> [SceneRecord] {
        guard let curriculum = try? loaded.get() else { return [] }
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        var jobs: [(level: Level, steps: [Int], tier: Int, label: String)] = []
        jobs.reserveCapacity(curriculum.entries.count * 8)
        for entry in curriculum.entries {
            let settings: [(String, [Int])] = [("start", starts(entry.level)), ("witness", entry.target)]
            for setting in settings {
                for tier in 0...3 {
                    let label: String = "\(levelID(entry.index)) \(setting.0) tier \(tier)"
                    jobs.append((level: entry.level, steps: setting.1, tier: tier, label: label))
                }
            }
        }
        let box: RecordBox = RecordBox(count: jobs.count)
        let frozen: [(level: Level, steps: [Int], tier: Int, label: String)] = jobs
        DispatchQueue.concurrentPerform(iterations: frozen.count) { (index: Int) in
            let job: (level: Level, steps: [Int], tier: Int, label: String) = frozen[index]
            box.set(index, record(job.level, steps: job.steps, tier: job.tier, label: job.label))
        }
        let records: [SceneRecord] = box.all()
        print("PROBE scene-sweep-seconds \(seconds(clock.now - started)) scenes \(records.count)")
        return records
    }

    /// The sweep's results, written by index from the worker threads under a lock.
    final class RecordBox: @unchecked Sendable {
        private let lock: NSLock = NSLock()
        private var slots: [SceneRecord?]
        init(count: Int) { slots = [SceneRecord?](repeating: nil, count: count) }
        func set(_ index: Int, _ record: SceneRecord) {
            lock.lock()
            slots[index] = record
            lock.unlock()
        }
        func all() -> [SceneRecord] {
            lock.lock()
            defer { lock.unlock() }
            var result: [SceneRecord] = []
            for slot in slots { if let record = slot { result.append(record) } }
            return result
        }
    }

    /// The record of one compile at tick 0.
    static func record(_ level: Level, steps: [Int], tier: Int, label: String) -> SceneRecord {
        let snapshot: Snapshot
        do {
            snapshot = try Compiler.compile(level, steps: steps, spinTick: 0, tier: tier)
        } catch {
            return SceneRecord(label: label, tier: tier, spirals: level.spirals.count, rings: level.rings.count,
                               volumes: level.volumes.count, failure: "\(error)", kinds: [], indices: [],
                               rolesMatch: false, vertexCount: 0, drawCalls: 0, detailTier: -1, meshVertices: 0,
                               openParts: [], degenerateParts: 0, echoesInputs: false)
        }
        var kinds: [HelixPartKind] = []
        var indices: [Int] = []
        var rolesMatch: Bool = true
        var meshVertices: Int = 0
        var openParts: [String] = []
        var degenerate: Int = 0
        for part in snapshot.parts {
            kinds.append(part.kind)
            indices.append(part.index)
            if part.role != expectedRole(part.kind, index: part.index) { rolesMatch = false }
            meshVertices += part.mesh.positions.count
            if part.degenerate { degenerate += 1 }
            if let problem = closureProblem(part.mesh) {
                openParts.append("\(part.kind.rawValue) \(part.index): \(problem)")
            }
        }
        let echoes: Bool = snapshot.levelFingerprint == level.fingerprint && snapshot.steps == steps
            && snapshot.spinTick == 0 && snapshot.tier == tier
        return SceneRecord(label: label, tier: tier, spirals: level.spirals.count, rings: level.rings.count,
                           volumes: level.volumes.count, failure: nil, kinds: kinds, indices: indices,
                           rolesMatch: rolesMatch, vertexCount: snapshot.vertexCount, drawCalls: snapshot.drawCalls,
                           detailTier: snapshot.detailTier, meshVertices: meshVertices, openParts: openParts,
                           degenerateParts: degenerate, echoesInputs: echoes)
    }

    // MARK: Helpers

    /// The id of catalog index `index`: "hh-" and index + 1 in three digits.
    static func levelID(_ index: Int) -> String {
        let number: String = String(index + 1)
        return "hh-" + String(repeating: "0", count: max(0, 3 - number.count)) + number
    }

    /// The dials' start steps.
    static func starts(_ level: Level) -> [Int] {
        var result: [Int] = []
        for dial in level.dials { result.append(dial.start) }
        return result
    }

    /// A duration in seconds with three decimals.
    static func seconds(_ duration: Duration) -> String {
        let value: Double = Double(duration.components.seconds) + Double(duration.components.attoseconds) / 1e18
        return String(format: "%.3f", value)
    }

    /// The colour role of a part of `kind` with `index` (data-model).
    static func expectedRole(_ kind: HelixPartKind, index: Int) -> HelixColorRole {
        switch kind {
        case .spiral: .spiral(index)
        case .ring: .ring
        case .volume: .volume
        case .marker: .marker
        }
    }

    /// The expected kinds and indices of a level with the given counts: spirals, rings, volumes, markers.
    static func expectedParts(spirals: Int, rings: Int, volumes: Int) -> ([HelixPartKind], [Int]) {
        var kinds: [HelixPartKind] = []
        var indices: [Int] = []
        let counts: [(HelixPartKind, Int)] = [(.spiral, spirals), (.ring, rings), (.volume, volumes),
                                              (.marker, spirals)]
        for (kind, count) in counts {
            for index in 0..<count {
                kinds.append(kind)
                indices.append(index)
            }
        }
        return (kinds, indices)
    }

    /// The first problem of `mesh` validated with closure required, or nil when it is valid and closed.
    static func closureProblem(_ mesh: Mesh) -> String? {
        let report: MeshReport = mesh.validate(requireClosed: true)
        if !report.isValid {
            if let problem = report.problems.first { return "\(problem)" }
            return "\(report.moreProblems) problems"
        }
        if !report.summary.isClosed { return "not closed" }
        return nil
    }

    /// A grid point in world units (1,024 grid units per world unit).
    static func world(_ point: GridPoint) -> Vec3 {
        let scale: Double = Compiler.gridPerWorld
        return Vec3(Double(point.x) / scale, Double(point.y) / scale, Double(point.z) / scale)
    }

    /// The world samples of `spiral` at `steps` and `spinTick`.
    static func worldSamples(_ level: Level, spiral: Int, steps: [Int], spinTick: Int) -> [Vec3] {
        var result: [Vec3] = []
        for point in HarmonicHelixField.samples(level, spiral: spiral, steps: steps, spinTick: spinTick) {
            result.append(world(point))
        }
        return result
    }

    /// The part of `kind` and `index` in `snapshot`, or nil.
    static func part(_ snapshot: Snapshot, _ kind: HelixPartKind, _ index: Int) -> HelixScenePart? {
        for candidate in snapshot.parts where candidate.kind == kind && candidate.index == index {
            return candidate
        }
        return nil
    }

    /// The tube sides `CurveMeshes.tube` uses for a detail row (clamped to 3 … 256).
    static func tubeSides(_ detailTier: Int) -> Int {
        min(max(HelixDetail.table[detailTier].tubeSides, 3), 256)
    }

    /// Checks that `mesh` is a capped `CurveMeshes.tube` of radius 0.12 with `sides` sides along `samples`: per sample
    /// a ring of sides + 1 vertices (the last duplicates the seam), whose first `sides` vertices have their centroid
    /// within 1e-9 · (1 + extent) of the sample and each lie 0.12 from it within that tolerance. Returns the first
    /// mismatch, or nil.
    static func centreLineMismatch(_ mesh: Mesh, samples: [Vec3], sides: Int) -> String? {
        let ring: Int = sides + 1
        let expectedVertices: Int = samples.count * ring + 2 * ring
        guard mesh.positions.count == expectedVertices else {
            return "vertex count \(mesh.positions.count), expected \(expectedVertices)"
        }
        var extent: Double = 0
        for sample in samples {
            extent = max(extent, abs(sample.x), abs(sample.y), abs(sample.z))
        }
        let tolerance: Double = 1e-9 * (1 + extent)
        for i in 0..<samples.count {
            var sum: Vec3 = .zero
            for k in 0..<sides {
                let vertex: Vec3 = mesh.positions[i * ring + k]
                sum += vertex
                let radius: Double = (vertex - samples[i]).length
                if abs(radius - Compiler.spiralRadius) > tolerance {
                    return "sample \(i) vertex \(k) at distance \(radius)"
                }
            }
            let centroid: Vec3 = sum / Double(sides)
            let offset: Double = (centroid - samples[i]).length
            if offset > tolerance { return "sample \(i) centroid off by \(offset)" }
        }
        return nil
    }

    /// The spiral centre-line mismatches of `snapshot` against the field at its inputs, as labelled lines.
    static func spiralMismatches(_ level: Level, _ snapshot: Snapshot, label: String) -> [String] {
        var lines: [String] = []
        let sides: Int = tubeSides(snapshot.detailTier)
        for spiral in 0..<level.spirals.count {
            guard let tube = part(snapshot, .spiral, spiral) else {
                lines.append("\(label) spiral \(spiral): missing")
                continue
            }
            if tube.degenerate {
                lines.append("\(label) spiral \(spiral): unexpectedly degenerate")
                continue
            }
            let samples: [Vec3] = worldSamples(level, spiral: spiral, steps: snapshot.steps,
                                               spinTick: snapshot.spinTick)
            if let mismatch = centreLineMismatch(tube.mesh, samples: samples, sides: sides) {
                lines.append("\(label) spiral \(spiral): \(mismatch)")
            }
        }
        return lines
    }

    /// The labelled closure problems of every part of `snapshot`.
    static func openParts(_ snapshot: Snapshot, label: String) -> [String] {
        var lines: [String] = []
        for part in snapshot.parts {
            if let problem = closureProblem(part.mesh) {
                lines.append("\(label) \(part.kind.rawValue) \(part.index): \(problem)")
            }
        }
        return lines
    }

    /// The (kind, index) pairs of `snapshot` as "kind index" strings.
    static func partKeys(_ snapshot: Snapshot) -> [String] {
        var keys: [String] = []
        for part in snapshot.parts { keys.append("\(part.kind.rawValue) \(part.index)") }
        return keys
    }

    /// The witness stored in `entry`, as `HarmonicHelixReplay.actions(for:)` takes it.
    static func witness(_ entry: HelixCurriculumEntry) -> HelixWitness {
        HelixWitness(target: entry.target, turns: entry.turns, moves: entry.moves,
                     solvingSettings: entry.solvingSettings, work: 0, contrast: entry.contrast,
                     noContrast: entry.contrast == nil)
    }

    /// The refusal of `compile` with these inputs, or nil when it succeeds.
    static func compileRefusal(_ level: Level, steps: [Int], spinTick: Int, tier: Int) -> SceneError? {
        do {
            _ = try Compiler.compile(level, steps: steps, spinTick: spinTick, tier: tier)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of `compile` against an explicit budget, or nil when it succeeds.
    static func budgetRefusal(_ level: Level, steps: [Int], budget: FamilyBudget) -> SceneError? {
        do {
            _ = try Compiler.compile(level, steps: steps, spinTick: 0, tier: 0, budget: budget)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of a cache snapshot with these inputs, or nil when it succeeds.
    static func cacheRefusal(_ level: Level, steps: [Int], spinTick: Int, tier: Int) -> SceneError? {
        var cache: HelixSceneCache = HelixSceneCache(level: level)
        do {
            _ = try cache.snapshot(steps: steps, spinTick: spinTick, tier: tier)
            return nil
        } catch {
            return error
        }
    }

    // MARK: Hand-built levels

    /// A circle of `radius` grid units (x cosine, y sine, 1,024 phase units per sample), rise and samples given.
    static func circle(radius: Int32 = 4_096, rise: Int = 256, samples: Int = 32, phase: Int32 = 0) -> HelixSpiral {
        HelixSpiral(x: [Harmonic(amplitude: radius, frequency: 1_024, phase: (16_384 + phase) & 0xFFFF)],
                    y: [Harmonic(amplitude: radius, frequency: 1_024, phase: phase)], rise: rise, samples: samples)
    }

    /// A one-spiral level with the given parts (one x dial of 16 steps).
    static func simpleLevel(id: String, spiral: HelixSpiral, rings: [HelixRing],
                            volumes: [HelixVolume]) throws -> Level {
        try Level(id: id, spirals: [spiral],
                  dials: [HelixDial(spiral: 0, axis: .x, harmonic: 0, steps: 16, start: 0)],
                  rings: rings, volumes: volumes, budget: 10, spin: 0)
    }

    /// The largest shape: 3 spirals of 512 samples (rise 1,953, 3 harmonics per axis), 8 dials, 6 rings (2 per
    /// spiral), 16 capsules, spin 64.
    static func largestLevel() throws -> Level {
        var spirals: [HelixSpiral] = []
        for s in 0..<3 {
            let amplitude: Int32 = Int32(16_384 - 2_048 * s)
            let x: [Harmonic] = [Harmonic(amplitude: amplitude, frequency: 64, phase: 16_384),
                                 Harmonic(amplitude: 2_048, frequency: 256, phase: Int32(1_000 * s)),
                                 Harmonic(amplitude: 512, frequency: 1_024, phase: 0)]
            let y: [Harmonic] = [Harmonic(amplitude: amplitude, frequency: 64, phase: 0),
                                 Harmonic(amplitude: 2_048, frequency: 256, phase: 8_192),
                                 Harmonic(amplitude: 512, frequency: 1_024, phase: Int32(2_000 * s))]
            spirals.append(HelixSpiral(x: x, y: y, rise: 1_953, samples: 512))
        }
        var dials: [HelixDial] = []
        for d in 0..<8 {
            dials.append(HelixDial(spiral: d % 3, axis: d % 2 == 0 ? .x : .y, harmonic: d % 3, steps: 32, start: d))
        }
        var rings: [HelixRing] = []
        for s in 0..<3 {
            for order in 0..<2 {
                let z: Int = 200_000 + 400_000 * order + 10_000 * s
                rings.append(HelixRing(spiral: s, order: order, centre: GridPoint(x: 4_000 * s, y: 0, z: z),
                                       radius: 2_048))
            }
        }
        var volumes: [HelixVolume] = []
        for v in 0..<16 {
            let x: Int = 40_000 + 3_000 * (v % 4)
            let z: Int = 50_000 * v
            volumes.append(HelixVolume(a: GridPoint(x: x, y: -2_000, z: z), b: GridPoint(x: x, y: 2_000, z: z + 8_000),
                                       radius: 600 + 50 * v))
        }
        return try Level(id: "hh-edge-largest", spirals: spirals, dials: dials, rings: rings, volumes: volumes,
                         budget: 50, spin: 64)
    }

    // MARK: T-R03G0104-004 — every level becomes a scene (US1)

    @Test func everyCurriculumLevelCompiles() throws {
        let curriculum: HelixCurriculum = try Self.catalog()
        #expect(curriculum.entries.count == 100)
        let records: [SceneRecord] = Self.sweep
        #expect(records.count == 800, "100 levels × 2 settings × 4 tiers")
        for record in records {
            #expect(record.failure == nil, "\(record.label): \(record.failure ?? "")")
            if record.failure != nil { continue }
            let expected: ([HelixPartKind], [Int]) = Self.expectedParts(spirals: record.spirals, rings: record.rings,
                                                                         volumes: record.volumes)
            #expect(record.kinds == expected.0, "\(record.label): part kinds in order")
            #expect(record.indices == expected.1, "\(record.label): part indices in order")
            #expect(record.rolesMatch, "\(record.label): colour roles")
            #expect(record.degenerateParts == 0, "\(record.label): no degenerate part on a curriculum level")
            #expect(record.echoesInputs, "\(record.label): the snapshot echoes its inputs")
            #expect(record.detailTier >= record.tier && record.detailTier <= 3, "\(record.label): detail tier")
        }
    }

    @Test func centreLinePassesThroughSamples() throws {
        let curriculum: HelixCurriculum = try Self.catalog()
        var checked: Int = 0
        var mismatches: [String] = []
        for entry in curriculum.entries where entry.index % 20 < 4 {
            for tick in [0, HarmonicHelixLevel.hold] {
                let label: String = "\(Self.levelID(entry.index)) tick \(tick)"
                let snapshot: Snapshot = try Compiler.compile(entry.level, steps: entry.target, spinTick: tick,
                                                              tier: 0)
                mismatches += Self.spiralMismatches(entry.level, snapshot, label: label)
                checked += entry.level.spirals.count
            }
        }
        #expect(mismatches.isEmpty, "\(mismatches.prefix(5))")
        #expect(checked >= 40, "every spiral of 20 levels at two ticks")
        print("PROBE scene-centre-line-spirals \(checked)")
    }

    @Test func oneDialChangesOneSpiral() throws {
        let curriculum: HelixCurriculum = try Self.catalog()
        var turnsChecked: Int = 0
        for entry in curriculum.entries where entry.index % 20 == 0 || entry.index % 20 == 5 {
            let level: Level = entry.level
            let base: [Int] = entry.target
            let before: Snapshot = try Compiler.compile(level, steps: base, spinTick: 0, tier: 0)
            for d in 0..<level.dials.count {
                var turned: [Int] = base
                turned[d] = (turned[d] + 1) % level.dials[d].steps
                let after: Snapshot = try Compiler.compile(level, steps: turned, spinTick: 0, tier: 0)
                let label: String = "\(Self.levelID(entry.index)) dial \(d)"
                let changed: Int = level.dials[d].spiral
                #expect(Self.partKeys(after) == Self.partKeys(before), "\(label): same parts")
                #expect(after.digest != before.digest, "\(label): the scene digest changes")
                for index in 0..<before.parts.count where index < after.parts.count {
                    let old: HelixScenePart = before.parts[index]
                    let new: HelixScenePart = after.parts[index]
                    let same: Bool = old.mesh.digest == new.mesh.digest
                    switch old.kind {
                    case .spiral:
                        if old.index == changed {
                            #expect(!same, "\(label): the turned spiral's tube changes")
                        } else {
                            #expect(same, "\(label): spiral \(old.index) is unchanged")
                        }
                    case .ring, .volume:
                        #expect(same, "\(label): \(old.kind.rawValue) \(old.index) is unchanged")
                    case .marker:
                        if old.index == changed {
                            let first: GridPoint = HarmonicHelixField.samples(level, spiral: changed, steps: base,
                                                                              spinTick: 0)[0]
                            let moved: GridPoint = HarmonicHelixField.samples(level, spiral: changed, steps: turned,
                                                                              spinTick: 0)[0]
                            #expect(same == (first == moved), "\(label): the marker follows sample 0")
                        } else {
                            #expect(same, "\(label): marker \(old.index) is unchanged")
                        }
                    }
                }
                turnsChecked += 1
            }
        }
        #expect(turnsChecked >= 10)
    }

    @Test func ticksFollowTheField() throws {
        let curriculum: HelixCurriculum = try Self.catalog()
        var spun: HelixCurriculumEntry?
        for entry in curriculum.entries where entry.level.spin > 0 {
            spun = entry
            break
        }
        guard let entry = spun else {
            Issue.record("no curriculum level spins")
            return
        }
        let level: Level = entry.level
        let hold: Int = HarmonicHelixLevel.hold
        let first: Snapshot = try Compiler.compile(level, steps: entry.target, spinTick: 0, tier: 0)
        let later: Snapshot = try Compiler.compile(level, steps: entry.target, spinTick: hold, tier: 0)
        let label: String = Self.levelID(entry.index)
        #expect(first.digest != later.digest, "\(label): the scene moves with the spin")
        for spiral in 0..<level.spirals.count {
            let a: [GridPoint] = HarmonicHelixField.samples(level, spiral: spiral, steps: entry.target, spinTick: 0)
            let b: [GridPoint] = HarmonicHelixField.samples(level, spiral: spiral, steps: entry.target, spinTick: hold)
            let tubeA: HelixScenePart? = Self.part(first, .spiral, spiral)
            let tubeB: HelixScenePart? = Self.part(later, .spiral, spiral)
            #expect(a != b, "\(label) spiral \(spiral): the field moves between ticks 0 and \(hold)")
            #expect(tubeA?.mesh.digest != tubeB?.mesh.digest, "\(label) spiral \(spiral): the tube moves")
        }
        let mismatches: [String] = Self.spiralMismatches(level, first, label: "\(label) tick 0")
            + Self.spiralMismatches(level, later, label: "\(label) tick \(hold)")
        #expect(mismatches.isEmpty, "\(mismatches.prefix(5))")
        for index in 0..<first.parts.count where index < later.parts.count {
            let kind: HelixPartKind = first.parts[index].kind
            if kind == .ring || kind == .volume {
                #expect(first.parts[index].mesh == later.parts[index].mesh,
                        "\(label): \(kind.rawValue) \(first.parts[index].index) does not spin")
            }
        }
    }

    // MARK: T-R03G0104-006 — bounded geometry on every tier (US2)

    @Test func everySceneFitsItsTier() throws {
        var budgets: [FamilyBudget] = []
        for tier in 0...3 { budgets.append(try FamilyBudget.round3(.waveMathematics, tier: tier)) }
        let records: [SceneRecord] = Self.sweep
        #expect(records.count == 800)
        for record in records where record.failure == nil {
            let budget: FamilyBudget = budgets[record.tier]
            #expect(record.vertexCount <= budget.maxVertices, "\(record.label): \(record.vertexCount) vertices")
            #expect(record.drawCalls >= 1 && record.drawCalls <= budget.maxDrawCalls,
                    "\(record.label): \(record.drawCalls) draw calls")
            #expect(record.vertexCount == record.meshVertices, "\(record.label): the plan counts every mesh vertex")
        }
        var largestRatio: Double = 0
        var group: Int = 0
        while group + 3 < records.count {
            let tier0: SceneRecord = records[group]
            let tier3: SceneRecord = records[group + 3]
            group += 4
            guard tier0.failure == nil, tier3.failure == nil, tier0.vertexCount > 0 else { continue }
            #expect(tier0.tier == 0 && tier3.tier == 3)
            let ratio: Double = Double(tier3.vertexCount) / Double(tier0.vertexCount)
            largestRatio = max(largestRatio, ratio)
            #expect(ratio <= 0.6, "\(tier3.label): \(tier3.vertexCount) vs \(tier0.vertexCount) at tier 0")
            #expect(tier3.kinds == tier0.kinds && tier3.indices == tier0.indices, "\(tier3.label): same parts")
        }
        print("PROBE scene-tier3-vertex-ratio \(String(format: "%.3f", largestRatio))")
    }

    @Test func overBudgetStepsDown() throws {
        let entry: HelixCurriculumEntry = try Self.catalog().entries[0]
        let full: Snapshot = try Compiler.compile(entry.level, steps: entry.target, spinTick: 0, tier: 0)
        #expect(full.detailTier == 0)
        let tight: FamilyBudget = try FamilyBudget(family: .waveMathematics, tier: 0, maxInstances: 4_096,
                                                   maxDrawCalls: 48, maxVertices: full.vertexCount - 1)
        let stepped: Snapshot = try Compiler.compile(entry.level, steps: entry.target, spinTick: 0, tier: 0,
                                                     budget: tight)
        #expect(stepped.tier == 0)
        #expect(stepped.detailTier == 1, "one vertex over the budget steps down one detail row")
        #expect(stepped.vertexCount <= tight.maxVertices)
        #expect(stepped.vertexCount < full.vertexCount)
        #expect(Self.partKeys(stepped) == Self.partKeys(full), "no part is dropped")
        #expect(stepped.digest != full.digest, "the detail tier is part of the digest")
        let tier1: Snapshot = try Compiler.compile(entry.level, steps: entry.target, spinTick: 0, tier: 1)
        #expect(stepped.vertexCount == tier1.vertexCount, "detail row 1 has tier 1's vertex count")
    }

    @Test func tooSmallBudgetIsRefused() throws {
        let entry: HelixCurriculumEntry = try Self.catalog().entries[0]
        let tiny: FamilyBudget = try FamilyBudget(family: .waveMathematics, tier: 0, maxInstances: 4_096,
                                                  maxDrawCalls: 48, maxVertices: 100)
        let refusal: SceneError? = Self.budgetRefusal(entry.level, steps: entry.target, budget: tiny)
        #expect(refusal?.reasonCode == Self.reasonCode)
        var isBudget: Bool = false
        if case .budget(let tier, let vertices)? = refusal {
            isBudget = true
            #expect(tier == 0)
            #expect(vertices > 100, "the refusal names the smallest detail's vertex count")
        }
        #expect(isBudget, "\(String(describing: refusal))")
    }

    // MARK: T-R03G0104-008 — well-formed meshes (US3)

    @Test func everyMeshIsClosed() {
        let records: [SceneRecord] = Self.sweep
        #expect(records.count == 800)
        var open: [String] = []
        var parts: Int = 0
        for record in records {
            parts += record.kinds.count
            for line in record.openParts { open.append("\(record.label) \(line)") }
        }
        #expect(open.isEmpty, "\(open.count) open meshes: \(open.prefix(5))")
        print("PROBE scene-closed-parts \(parts)")
    }

    @Test func edgeCaseLevelsAreClosed() throws {
        // A zero-length volume (a == b) becomes a sphere of the volume's radius.
        let sphereVolume: HelixVolume = HelixVolume(a: GridPoint(x: 8_192, y: 0, z: 2_048),
                                                    b: GridPoint(x: 8_192, y: 0, z: 2_048), radius: 512)
        let ring: HelixRing = HelixRing(spiral: 0, order: 0, centre: GridPoint(x: 0, y: 4_096, z: 2_048),
                                        radius: 256)
        let volumeLevel: Level = try Self.simpleLevel(id: "hh-edge-sphere", spiral: Self.circle(), rings: [ring],
                                                      volumes: [sphereVolume])
        // A ring of the smallest curriculum radius, 128 grid units.
        let smallRing: HelixRing = HelixRing(spiral: 0, order: 0, centre: GridPoint(x: 4_096, y: 0, z: 0),
                                             radius: 128)
        let ringLevel: Level = try Self.simpleLevel(id: "hh-edge-ring", spiral: Self.circle(), rings: [smallRing],
                                                    volumes: [])
        // A straight spiral: every amplitude 0, so only the rise separates the samples.
        let straight: HelixSpiral = HelixSpiral(x: [Harmonic(amplitude: 0, frequency: 1_024, phase: 0)],
                                                y: [Harmonic(amplitude: 0, frequency: 512, phase: 0)], rise: 64,
                                                samples: 64)
        let axisRing: HelixRing = HelixRing(spiral: 0, order: 0, centre: GridPoint(x: 0, y: 0, z: 2_048),
                                            radius: 512)
        let straightLevel: Level = try Self.simpleLevel(id: "hh-edge-straight", spiral: straight, rings: [axisRing],
                                                        volumes: [])
        let largest: Level = try Self.largestLevel()
        let levels: [Level] = [volumeLevel, ringLevel, straightLevel, largest]
        var open: [String] = []
        var mismatches: [String] = []
        for level in levels {
            for tier in 0...3 {
                let label: String = "\(level.id) tier \(tier)"
                let steps: [Int] = Self.starts(level)
                let snapshot: Snapshot = try Compiler.compile(level, steps: steps, spinTick: 0, tier: tier)
                let expected: ([HelixPartKind], [Int]) = Self.expectedParts(
                    spirals: level.spirals.count, rings: level.rings.count, volumes: level.volumes.count)
                var kinds: [HelixPartKind] = []
                var indices: [Int] = []
                for part in snapshot.parts {
                    kinds.append(part.kind)
                    indices.append(part.index)
                    #expect(!part.degenerate, "\(label): \(part.kind.rawValue) \(part.index) is not degenerate")
                }
                #expect(kinds == expected.0 && indices == expected.1, "\(label): parts")
                let budget: FamilyBudget = try FamilyBudget.round3(.waveMathematics, tier: tier)
                #expect(snapshot.vertexCount <= budget.maxVertices, "\(label): \(snapshot.vertexCount) vertices")
                open += Self.openParts(snapshot, label: label)
                mismatches += Self.spiralMismatches(level, snapshot, label: label)
            }
        }
        #expect(open.isEmpty, "\(open.prefix(5))")
        #expect(mismatches.isEmpty, "\(mismatches.prefix(5))")

        // The zero-length volume is a sphere: every vertex lies at the volume radius from its centre.
        let sphereScene: Snapshot = try Compiler.compile(volumeLevel, steps: Self.starts(volumeLevel), spinTick: 0,
                                                         tier: 0)
        if let volume = Self.part(sphereScene, .volume, 0) {
            let centre: Vec3 = Self.world(sphereVolume.a)
            let radius: Double = Double(sphereVolume.radius) / Compiler.gridPerWorld
            var worst: Double = 0
            for vertex in volume.mesh.positions {
                worst = max(worst, abs((vertex - centre).length - radius))
            }
            #expect(worst <= 1e-9 * (1 + 8), "zero-length volume: sphere of radius \(radius), worst \(worst)")
        } else {
            Issue.record("zero-length volume: no volume part")
        }
        // The small ring stays near its circle: within 2 R of the centre and within R of the plane z = centre.z.
        let ringScene: Snapshot = try Compiler.compile(ringLevel, steps: Self.starts(ringLevel), spinTick: 0, tier: 0)
        if let torus = Self.part(ringScene, .ring, 0) {
            let centre: Vec3 = Self.world(smallRing.centre)
            let radius: Double = Double(smallRing.radius) / Compiler.gridPerWorld
            for vertex in torus.mesh.positions {
                #expect((vertex - centre).length <= 2 * radius + 1e-9, "small ring vertex \(vertex)")
                #expect(abs(vertex.z - centre.z) <= radius + 1e-9, "small ring vertex \(vertex)")
            }
        } else {
            Issue.record("small ring: no ring part")
        }
    }

    @Test func degenerateSpiralBecomesASphere() throws {
        let point: Vec3 = Vec3(1.5, -2.25, 3.0)
        let detail: HelixDetail = HelixDetail.table[0]
        let collapsed: HelixScenePart = try Compiler.spiralPart(index: 0, points: [point, point], detail: detail)
        #expect(collapsed.degenerate)
        #expect(collapsed.kind == .spiral && collapsed.index == 0)
        #expect(collapsed.role == .spiral(0))
        #expect(Self.closureProblem(collapsed.mesh) == nil, "the degenerate sphere is closed")
        var worst: Double = 0
        for vertex in collapsed.mesh.positions {
            worst = max(worst, abs((vertex - point).length - Compiler.spiralRadius))
        }
        #expect(worst <= 1e-9 * (1 + 3), "a sphere of radius 0.12 at the point, worst \(worst)")
        let distinct: HelixScenePart = try Compiler.spiralPart(index: 1, points: [point, Vec3(1.5, -2.25, 4.0)],
                                                               detail: detail)
        #expect(!distinct.degenerate)
        #expect(distinct.role == .spiral(1))
        #expect(Self.closureProblem(distinct.mesh) == nil)
    }

    @Test func farTicksStayValid() throws {
        let curriculum: HelixCurriculum = try Self.catalog()
        var open: [String] = []
        var mismatches: [String] = []
        var levels: Int = 0
        for entry in curriculum.entries where entry.index % 20 == 0 {
            let label: String = "\(Self.levelID(entry.index)) tick \(Self.farTick)"
            let snapshot: Snapshot = try Compiler.compile(entry.level, steps: entry.target, spinTick: Self.farTick,
                                                          tier: 0)
            #expect(snapshot.spinTick == Self.farTick)
            let expected: ([HelixPartKind], [Int]) = Self.expectedParts(
                spirals: entry.level.spirals.count, rings: entry.level.rings.count,
                volumes: entry.level.volumes.count)
            #expect(Self.partKeys(snapshot).count == expected.0.count, "\(label): part count")
            open += Self.openParts(snapshot, label: label)
            mismatches += Self.spiralMismatches(entry.level, snapshot, label: label)
            levels += 1
        }
        #expect(levels == 5)
        #expect(open.isEmpty, "\(open.prefix(5))")
        #expect(mismatches.isEmpty, "\(mismatches.prefix(5))")
    }

    // MARK: T-R03G0104-010 — the same scene everywhere, separate from the truth (US4)

    @Test func digestsArePinned() throws {
        let curriculum: HelixCurriculum = try Self.catalog()
        var seen: Set<String> = []
        for index in Self.pinnedIndices {
            let entry: HelixCurriculumEntry = curriculum.entries[index]
            let id: String = Self.levelID(index)
            let snapshot: Snapshot = try Compiler.compile(entry.level, steps: entry.target, spinTick: 0, tier: 0)
            let again: Snapshot = try Compiler.compile(entry.level, steps: entry.target, spinTick: 0, tier: 0)
            print("PROBE scene-digest \(id) \(snapshot.digest)")
            #expect(snapshot.digest.count == 64)
            #expect(snapshot == again, "\(id): compiling twice gives an equal snapshot")
            seen.insert(snapshot.digest)
            let pinned: String = Self.pinnedDigests[id] ?? "RECORD"
            if pinned == "RECORD" {
                Issue.record("scene digest of \(id) not pinned yet: \(snapshot.digest)")
            } else {
                #expect(snapshot.digest == pinned, "\(id): pinned scene digest")
            }
        }
        #expect(seen.count == Self.pinnedIndices.count, "distinct digests")
    }

    @Test func replayGivesOneDigestPerStep() throws {
        let entry: HelixCurriculumEntry = try Self.catalog().entries[20]
        let actions: [HarmonicHelixAction] = HarmonicHelixReplay.actions(for: Self.witness(entry))
        var passes: [[String]] = []
        for _ in 0..<2 {
            var play: HarmonicHelixPlay = HarmonicHelixPlay(level: entry.level)
            var digests: [String] = []
            for action in actions {
                switch play.apply(action) {
                case .success(let state):
                    let snapshot: Snapshot = try Compiler.compile(entry.level, steps: state.steps, spinTick: 0,
                                                                  tier: 0)
                    digests.append(snapshot.digest)
                case .failure(let rejection):
                    Issue.record("hh-021 witness action \(action) refused: \(rejection)")
                }
            }
            #expect(play.state.status == .solved, "hh-021's witness solves")
            passes.append(digests)
        }
        #expect(passes[0].count == actions.count, "one digest per accepted step")
        #expect(passes[0] == passes[1], "the replay gives the same digest list twice")
        if passes[0].count >= 2 {
            #expect(passes[0][passes[0].count - 1] == passes[0][passes[0].count - 2],
                    "the commit does not move the dials, so its scene equals the last turn's")
        }
        print("PROBE scene-replay-steps \(passes[0].count)")
    }

    @Test func compilingLeavesThePlayStateUnchanged() throws {
        let entry: HelixCurriculumEntry = try Self.catalog().entries[0]
        var play: HarmonicHelixPlay = HarmonicHelixPlay(level: entry.level)
        if let move = entry.turns.first {
            _ = play.apply(.turn(dial: move.dial, by: move.delta, tick: 0))
        }
        let before: HarmonicHelixState = play.state
        let fingerprint: String = before.fingerprint
        for tier in 0...3 {
            _ = try Compiler.compile(play.level, steps: play.state.steps, spinTick: 0, tier: tier)
        }
        var cache: HelixSceneCache = HelixSceneCache(level: play.level)
        _ = try cache.snapshot(steps: play.state.steps, spinTick: 0, tier: 0)
        #expect(play.state == before, "the state is unchanged")
        #expect(play.state.fingerprint == fingerprint, "the state fingerprint is unchanged")
        #expect(play.level == entry.level, "the level is unchanged")
    }

    @Test func cacheEqualsCompileAndReuses() throws {
        let curriculum: HelixCurriculum = try Self.catalog()
        var chosen: HelixCurriculumEntry?
        for entry in curriculum.entries where entry.level.spirals.count == 3 && entry.level.dials.count >= 3 {
            chosen = entry
            break
        }
        if chosen == nil {
            for entry in curriculum.entries where entry.level.spirals.count >= 2 {
                chosen = entry
                break
            }
        }
        guard let entry = chosen else {
            Issue.record("no multi-spiral curriculum level")
            return
        }
        let level: Level = entry.level
        var cache: HelixSceneCache = HelixSceneCache(level: level)
        var steps: [Int] = Self.starts(level)
        let first: Snapshot = try cache.snapshot(steps: steps, spinTick: 0, tier: 0)
        let direct: Snapshot = try Compiler.compile(level, steps: steps, spinTick: 0, tier: 0)
        #expect(first == direct, "the first cache snapshot equals compile")
        #expect(cache.levelBuilds == 1)
        #expect(cache.spiralBuilds == level.spirals.count, "every spiral built once")
        let repeated: Snapshot = try cache.snapshot(steps: steps, spinTick: 0, tier: 0)
        #expect(repeated == first)
        #expect(cache.levelBuilds == 1 && cache.spiralBuilds == level.spirals.count, "a repeat rebuilds nothing")

        // Per spiral, the dial-step keys already built (key: that spiral's dial steps in dial order).
        var seen: [Set<[Int]>] = []
        for spiral in 0..<level.spirals.count {
            var key: [Int] = []
            for d in 0..<level.dials.count where level.dials[d].spiral == spiral { key.append(steps[d]) }
            seen.append([key])
        }
        var expectedBuilds: Int = level.spirals.count
        var cursor: Int = 0
        for turn in 0..<10 {
            // The next dial (round robin) whose +1 turn gives its spiral a key not built before.
            var picked: Int = -1
            var pickedKey: [Int] = []
            for attempt in 0..<level.dials.count {
                let d: Int = (cursor + attempt) % level.dials.count
                var candidate: [Int] = steps
                candidate[d] = (candidate[d] + 1) % level.dials[d].steps
                var key: [Int] = []
                for e in 0..<level.dials.count where level.dials[e].spiral == level.dials[d].spiral {
                    key.append(candidate[e])
                }
                if !seen[level.dials[d].spiral].contains(key) {
                    picked = d
                    pickedKey = key
                    break
                }
            }
            guard picked >= 0 else {
                Issue.record("turn \(turn): no fresh dial turn")
                break
            }
            cursor = picked + 1
            steps[picked] = (steps[picked] + 1) % level.dials[picked].steps
            seen[level.dials[picked].spiral].insert(pickedKey)
            expectedBuilds += 1
            let cached: Snapshot = try cache.snapshot(steps: steps, spinTick: 0, tier: 0)
            let compiled: Snapshot = try Compiler.compile(level, steps: steps, spinTick: 0, tier: 0)
            #expect(cached == compiled, "turn \(turn) (dial \(picked)): the cache equals compile")
            #expect(cache.levelBuilds == 1, "turn \(turn): the level parts are reused")
            #expect(cache.spiralBuilds == expectedBuilds, "turn \(turn): only the turned spiral is rebuilt")
        }
        print("PROBE scene-cache \(Self.levelID(entry.index)) levelBuilds \(cache.levelBuilds) "
              + "spiralBuilds \(cache.spiralBuilds)")
    }

    @Test func refusals() throws {
        let entry: HelixCurriculumEntry = try Self.catalog().entries[0]
        let level: Level = entry.level
        let good: [Int] = entry.target
        var tooLong: [Int] = good
        tooLong.append(0)
        var outOfRange: [Int] = good
        outOfRange[0] = level.dials[0].steps
        var negative: [Int] = good
        negative[0] = -1
        struct Case {
            let label: String
            let steps: [Int]
            let tick: Int
            let tier: Int
            let expected: HarmonicHelixSceneError?
        }
        let cases: [Case] = [
            Case(label: "steps too long", steps: tooLong, tick: 0, tier: 0, expected: nil),
            Case(label: "steps empty", steps: [], tick: 0, tier: 0, expected: nil),
            Case(label: "step out of range", steps: outOfRange, tick: 0, tier: 0, expected: nil),
            Case(label: "step negative", steps: negative, tick: 0, tier: 0, expected: nil),
            Case(label: "tier -1", steps: good, tick: 0, tier: -1, expected: .tier(-1)),
            Case(label: "tier 4", steps: good, tick: 0, tier: 4, expected: .tier(4)),
            Case(label: "tick -1", steps: good, tick: -1, tier: 0, expected: .tick(-1)),
            Case(label: "tier before tick and steps", steps: tooLong, tick: -1, tier: 4, expected: .tier(4)),
            Case(label: "tick before steps", steps: tooLong, tick: -1, tier: 0, expected: .tick(-1)),
        ]
        for check in cases {
            let refusal: SceneError? = Self.compileRefusal(level, steps: check.steps, spinTick: check.tick,
                                                           tier: check.tier)
            let cached: SceneError? = Self.cacheRefusal(level, steps: check.steps, spinTick: check.tick,
                                                        tier: check.tier)
            #expect(refusal != nil, "\(check.label): refused")
            #expect(refusal?.reasonCode == Self.reasonCode, "\(check.label): reason code")
            #expect(cached == refusal, "\(check.label): the cache refuses the same way")
            if let expected = check.expected {
                #expect(refusal == expected, "\(check.label): \(String(describing: refusal))")
            } else {
                var isSteps: Bool = false
                if case .steps? = refusal { isSteps = true }
                #expect(isSteps, "\(check.label): a steps refusal, got \(String(describing: refusal))")
            }
        }
        #expect(cases.count >= 5)
    }

    @Test func probeCompileTimeOfTheLargestLevel() throws {
        let curriculum: HelixCurriculum = try Self.catalog()
        var largest: HelixCurriculumEntry = curriculum.entries[0]
        var largestSize: Int = 0
        for entry in curriculum.entries {
            var size: Int = 0
            for spiral in entry.level.spirals { size += spiral.samples }
            if size > largestSize {
                largest = entry
                largestSize = size
            }
        }
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let snapshot: Snapshot = try Compiler.compile(largest.level, steps: largest.target, spinTick: 0, tier: 0)
        let elapsed: Duration = clock.now - started
        let milliseconds: Double = (Double(elapsed.components.seconds)
            + Double(elapsed.components.attoseconds) / 1e18) * 1_000
        print("PROBE scene-compile-ms \(Self.levelID(largest.index)) \(String(format: "%.3f", milliseconds)) "
              + "vertices \(snapshot.vertexCount)")
        #expect(snapshot.parts.count == 2 * largest.level.spirals.count + largest.level.rings.count
                + largest.level.volumes.count)
    }
}
