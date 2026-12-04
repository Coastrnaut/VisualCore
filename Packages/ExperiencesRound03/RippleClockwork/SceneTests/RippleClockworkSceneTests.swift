// RippleClockworkSceneTests — feature R03-G02-04 T-R03G0204-004, 006, 008 and 010 (agent B) (FR-R03G0204-001 … 010,
// 012; SC-R03G0204-001 … 005, 007, 008; spec US1 … US4; research D1 … D5; contracts/scene.md). The 100 curriculum
// levels are loaded once (`ClockCurriculum.load()`), and the 800 scenes (100 levels × start and witness setting ×
// tiers 0 … 3, tick 0) are compiled once per process, in parallel, into a shared static of compact records (counts,
// kinds, indices, roles, vertex and draw-call totals, detail tier, closure problems) that the count, budget and
// closure tests reuse. Checked: part counts and order (1 path, g gears, n nodes, v volumes, 1 particle); every one of
// the 512 tick positions (grid ÷ 1,024, consecutive repeats merged) is the centroid of its path-tube ring within
// 1e-9 · (1 + extent); every gear ring's centre line is gear i's own orbit (A cos θ, A sin θ, V sin θ) ÷ 1,024 at
// θ = 2πk ÷ ring segments, centred on the exact prefix position of gears 0 … i − 1; the marker is a sphere of
// 0.025 R centred on the exact position; the particle lies on the last gear's orbit within 2 grid units; ticks 0 and
// 37 move only the rings of gears 1 … g − 1 and the marker; every scene fits `FamilyBudget.round3(.waveMathematics,
// tier:)` and tier 3 uses at most 60 % of tier 0's vertices; an internal budget one vertex below the tier-0 count
// steps down to detail tier 1 and 100 vertices are refused with `.budget`; every mesh validates closed, also on
// hand-built edge levels and at tick 10,000 (equal to tick 272); the internal path builder turns fewer than 3
// distinct points into a closed degenerate sphere of the marker radius; 5 scene digests are pinned (after two
// agreeing host runs; `PROBE scene-digest <id> <hex>`); rc-021's witness moves give the same digest list twice;
// compiling leaves the play state's fingerprint unchanged; `ClockSceneCache` equals `compile`, builds the level parts
// once and the path once per setting; ≥ 6 refusals carry "r3-g02.scene" in the validation order tier, tick, settings;
// `PROBE scene-compile-ms` for the largest curriculum level (printed only). Explicit types, plain loops, no time
// assertion.
//
// API assumptions beyond contracts/scene.md (the lead aligns names with agent A's draft):
// - `RippleClockworkSceneCompiler.pathPart(points: [Vec3], reach: Double, detail: ClockDetail)
//   throws(RippleClockworkSceneError) -> ClockScenePart` (internal): the path part along world points; fewer than 3
//   distinct points give a closed sphere of radius 0.025 · reach at points[0] with `degenerate == true`.
// - Sizes per research D1: path tube radius max(0.008 R, 0.02); ring tube radius min(0.004 R, 0.1 · A ÷ 1,024);
//   marker radius 0.025 R; R = `reach(level)`. The path and rings are `MeshShapes.tube(closed: true)` meshes whose
//   layout is (distinct points + 1) rings of (sides + 1) vertices, ring i centred on point i (the last ring repeats
//   point 0); the ring's points are θ = 2πk ÷ ringSegments, k = 0 … ringSegments − 1, in that order.
// - `ClockSceneSnapshot.tick` stores the reduced tick (t mod 512); `ClockColorRole` of a part equals its kind's case.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreScenes
import RippleClockworkCore
@testable import RippleClockworkScene

@Suite struct RippleClockworkSceneTests {
    typealias Compiler = RippleClockworkSceneCompiler
    typealias Level = RippleClockworkLevel
    typealias Snapshot = ClockSceneSnapshot
    typealias SceneError = RippleClockworkSceneError
    typealias Entry = ClockCurriculumEntry

    /// The scene reason code of every refusal.
    static let reasonCode: String = "r3-g02.scene"
    /// The pinned scene digests of rc-001, rc-021, rc-041, rc-061 and rc-081 at the witness setting, tick 0, tier 0
    /// (pinned 2026-12-03 after host-scene, -r2 and -r3 agreed; T-R03G0204-012).
    static let pinnedDigests: [String: String] = [
        "rc-001": "78b69aab8baeda17775f6a6b5d819760246643333f407c8675191fc1484dcc44",
        "rc-021": "73cc7820f71450f50fda43cdfefde6b669dd9d450dd0c6918d84a3e85436cdaa",
        "rc-041": "4751de71ef2bef23f8f2bd5b767e8f15a5305f546db2119d8c73f4e683021523",
        "rc-061": "e5e6c2b4384abf25d4e85a26c3dbaad5d0a3dc2057fb8c3152d535376fd3eb15",
        "rc-081": "eca0f461f3b50c90f016a233117f06daa49e1159631f84ccf663bf12d01f6c37",
    ]
    /// The catalog indices of the pinned levels.
    static let pinnedIndices: [Int] = [0, 20, 40, 60, 80]
    /// The far tick of `farTicksStayValid` (10,000 mod 512 = 272).
    static let farTick: Int = 10_000
    /// The second tick of `tickMovesOnlyRingsAndParticle`.
    static let laterTick: Int = 37
    /// Ticks in one clock cycle.
    static let cycle: Int = RippleClockworkLevel.cycle

    // MARK: Shared catalog and sweep

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<ClockCurriculum, ClockCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
    static func loadCatalog() -> Result<ClockCurriculum, ClockCurriculumError> {
        do {
            return .success(try ClockCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The bundled curriculum, or its load error.
    static func catalog() throws -> ClockCurriculum {
        try loaded.get()
    }

    /// What one compiled scene of the sweep showed, without its meshes.
    struct SceneRecord: Sendable {
        /// "<id> <start|witness> tier <k>".
        let label: String
        /// The requested tier.
        let tier: Int
        /// The level's gear, node and volume counts.
        let gears: Int
        let nodes: Int
        let volumes: Int
        /// The compile error, or nil.
        let failure: String?
        /// The part kinds and indices in order.
        let kinds: [ClockPartKind]
        let indices: [Int]
        /// Whether every part's colour role matches its kind.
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
        /// Whether the snapshot echoes its inputs (fingerprint, settings, tick, tier); the digest is not read here
        /// (it is computed on read and would dominate the sweep).
        let echoesInputs: Bool
    }

    /// The 800 scenes, compiled once per process (catalog order; start then witness; tiers 0 … 3).
    /// The level slices of the sweep (R03-G03-10: four slices of 25 levels, so that no test waits on more than a
    /// quarter of the 800 compilations; one sweep took 140–190 s on the simulators against the 180 s allowance).
    static let sweepSlices: Int = 4
    static let sweep0: [SceneRecord] = buildSweep(slice: 0)
    static let sweep1: [SceneRecord] = buildSweep(slice: 1)
    static let sweep2: [SceneRecord] = buildSweep(slice: 2)
    static let sweep3: [SceneRecord] = buildSweep(slice: 3)

    /// The records of slice `slice` (levels 25 · slice ..< 25 · (slice + 1)), each slice compiled once per process.
    static func sweep(slice: Int) -> [SceneRecord] {
        switch slice {
        case 0: return sweep0
        case 1: return sweep1
        case 2: return sweep2
        default: return sweep3
        }
    }

    /// Compiles the 200 scenes of one level slice into records, one job per level spread over the cores. Each job uses one
    /// `ClockSceneCache` for its 8 scenes (`cacheEqualsCompileAndReuses` proves a cache snapshot equals `compile`), so
    /// the level-only meshes are built and checked once per detail row; the records keep the input order. Empty when
    /// the catalog does not load.
    static func buildSweep(slice: Int) -> [SceneRecord] {
        guard let curriculum = try? loaded.get() else { return [] }
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let size: Int = (curriculum.entries.count + sweepSlices - 1) / sweepSlices
        let lower: Int = min(slice * size, curriculum.entries.count)
        let upper: Int = min(lower + size, curriculum.entries.count)
        let entries: [ClockCurriculumEntry] = Array(curriculum.entries[lower..<upper])
        let box: RecordBox = RecordBox(count: entries.count * 8)
        DispatchQueue.concurrentPerform(iterations: entries.count) { (index: Int) in
            let level: Level = entries[index].level
            var cache: ClockSceneCache = ClockSceneCache(level: level)
            var checked: Set<String> = []
            let settings: [(String, ClockSettings)] = [("start", level.startSettings),
                                                       ("witness", entries[index].target)]
            for (offset, setting) in settings.enumerated() {
                for tier in 0...3 {
                    let label: String = "\(level.id) \(setting.0) tier \(tier)"
                    box.set(index * 8 + offset * 4 + tier,
                            record(level, settings: setting.1, tier: tier, label: label, cache: &cache,
                                   checked: &checked))
                }
            }
        }
        let records: [SceneRecord] = box.all()
        print("PROBE scene-sweep-seconds slice \(slice) \(seconds(clock.now - started)) scenes \(records.count)")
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
    static func record(_ level: Level, settings: ClockSettings, tier: Int, label: String,
                       cache: inout ClockSceneCache, checked: inout Set<String>) -> SceneRecord {
        let snapshot: Snapshot
        do {
            snapshot = try cache.snapshot(settings: settings, tick: 0, tier: tier)
        } catch {
            return SceneRecord(label: label, tier: tier, gears: level.gears.count, nodes: level.nodes.count,
                               volumes: level.volumes.count, failure: "\(error)", kinds: [], indices: [],
                               rolesMatch: false, vertexCount: 0, drawCalls: 0, detailTier: -1, meshVertices: 0,
                               openParts: [], degenerateParts: 0, echoesInputs: false)
        }
        var kinds: [ClockPartKind] = []
        var indices: [Int] = []
        var rolesMatch: Bool = true
        var meshVertices: Int = 0
        var openParts: [String] = []
        var degenerate: Int = 0
        for part in snapshot.parts {
            kinds.append(part.kind)
            indices.append(part.index)
            if part.role != expectedRole(part.kind) { rolesMatch = false }
            meshVertices += part.mesh.positions.count
            if part.degenerate { degenerate += 1 }
            // The compiler refuses any mesh that does not validate closed, so a compiled scene is closed; the test
            // checks again independently once per mesh that differs: the path, gears and particle at tier 0's
            // detail row, node and volume meshes (level-only) once per row.
            if (part.kind == .path || part.kind == .gear || part.kind == .particle) && snapshot.detailTier != 0 {
                continue
            }
            if part.kind == .node || part.kind == .volume {
                let key: String = "\(part.kind.rawValue) \(part.index) row \(snapshot.detailTier)"
                if checked.contains(key) { continue }
                checked.insert(key)
            }
            if let problem = closureProblem(part.mesh) {
                openParts.append("\(part.kind.rawValue) \(part.index): \(problem)")
            }
        }
        let echoes: Bool = snapshot.levelFingerprint == level.fingerprint && snapshot.settings == settings
            && snapshot.tick == 0 && snapshot.tier == tier
        return SceneRecord(label: label, tier: tier, gears: level.gears.count, nodes: level.nodes.count,
                           volumes: level.volumes.count, failure: nil, kinds: kinds, indices: indices,
                           rolesMatch: rolesMatch, vertexCount: snapshot.vertexCount, drawCalls: snapshot.drawCalls,
                           detailTier: snapshot.detailTier, meshVertices: meshVertices, openParts: openParts,
                           degenerateParts: degenerate, echoesInputs: echoes)
    }

    // MARK: Helpers

    /// A duration in seconds with three decimals.
    static func seconds(_ duration: Duration) -> String {
        let value: Double = Double(duration.components.seconds) + Double(duration.components.attoseconds) / 1e18
        return String(format: "%.3f", value)
    }

    /// The colour role of a part of `kind` (data-model: one role per kind).
    static func expectedRole(_ kind: ClockPartKind) -> ClockColorRole {
        switch kind {
        case .path: .path
        case .gear: .gear
        case .node: .node
        case .volume: .volume
        case .particle: .particle
        }
    }

    /// The expected kinds and indices of a level with the given counts: path, gears, nodes, volumes, particle.
    static func expectedParts(gears: Int, nodes: Int, volumes: Int) -> ([ClockPartKind], [Int]) {
        var kinds: [ClockPartKind] = []
        var indices: [Int] = []
        let counts: [(ClockPartKind, Int)] = [(.path, 1), (.gear, gears), (.node, nodes), (.volume, volumes),
                                              (.particle, 1)]
        for (kind, count) in counts {
            for index in 0..<count {
                kinds.append(kind)
                indices.append(index)
            }
        }
        return (kinds, indices)
    }

    /// The expected kinds and indices of `level`.
    static func expectedParts(_ level: Level) -> ([ClockPartKind], [Int]) {
        expectedParts(gears: level.gears.count, nodes: level.nodes.count, volumes: level.volumes.count)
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

    /// A grid point in world units (1,024 grid units per world unit).
    static func world(_ point: GridPoint) -> Vec3 {
        let scale: Double = Compiler.gridPerWorld
        return Vec3(Double(point.x) / scale, Double(point.y) / scale, Double(point.z) / scale)
    }

    /// The part of `kind` and `index` in `snapshot`, or nil.
    static func part(_ snapshot: Snapshot, _ kind: ClockPartKind, _ index: Int) -> ClockScenePart? {
        for candidate in snapshot.parts where candidate.kind == kind && candidate.index == index {
            return candidate
        }
        return nil
    }

    /// The (kind, index) pairs of `snapshot` as "kind index" strings.
    static func partKeys(_ snapshot: Snapshot) -> [String] {
        var keys: [String] = []
        for part in snapshot.parts { keys.append("\(part.kind.rawValue) \(part.index)") }
        return keys
    }

    /// The sides `MeshShapes.tube` uses for `sides` (clamped to 3 … 256).
    static func clampedSides(_ sides: Int) -> Int {
        min(max(sides, 3), 256)
    }

    /// The level's reach R = Σ (radius + |lift|) ÷ 1,024, computed here independently of the compiler.
    static func reach(_ level: Level) -> Double {
        var total: Int = 0
        for gear in level.gears { total += gear.radius + abs(gear.lift) }
        return Double(total) / Compiler.gridPerWorld
    }

    /// The path tube radius max(0.008 R, 0.02) (research D1).
    static func pathRadius(_ level: Level) -> Double {
        max(0.008 * reach(level), 0.02)
    }

    /// The ring tube radius of a gear of radius `radius` grid units: min(0.004 R, 0.1 · A ÷ 1,024) (research D1).
    static func ringRadius(_ level: Level, radius: Int) -> Double {
        min(0.004 * reach(level), 0.1 * Double(radius) / Compiler.gridPerWorld)
    }

    /// The marker radius 0.025 R (research D1).
    static func markerRadius(_ level: Level) -> Double {
        0.025 * reach(level)
    }

    /// The comparison tolerance 1e-9 · (1 + extent).
    static func tolerance(_ extent: Double) -> Double {
        1e-9 * (1 + extent)
    }

    /// The exact position of the first `count` effective gears at `tick` (the origin for 0 gears), in grid units.
    static func prefixPosition(_ gears: [ClockGear], count: Int, tick: Int) -> GridPoint {
        if count == 0 { return GridPoint(x: 0, y: 0, z: 0) }
        return RippleClockworkField.position(Array(gears[0..<count]), tick: tick)
    }

    /// The 512 tick positions merged as `MeshShapes.tube(closed: true)` merges them: consecutive repeats once, and a
    /// last point equal to the first dropped. `slot[t]` is the merged index of tick t.
    static func mergedCycle(_ points: [GridPoint]) -> (points: [GridPoint], slot: [Int]) {
        var merged: [GridPoint] = []
        var slot: [Int] = []
        for point in points {
            if let last = merged.last, last == point {
                slot.append(merged.count - 1)
                continue
            }
            merged.append(point)
            slot.append(merged.count - 1)
        }
        if merged.count > 1, merged[merged.count - 1] == merged[0] {
            let dropped: Int = merged.count - 1
            merged.removeLast()
            for t in 0..<slot.count where slot[t] == dropped { slot[t] = 0 }
        }
        return (merged, slot)
    }

    /// Checks that `mesh` is a closed tube of `radius` with `sides` sides through `points` (one ring of sides + 1
    /// vertices per point, then the seam ring at point 0): each ring's first `sides` vertices have their centroid
    /// within 1e-9 · (1 + extent) of the point and lie `radius` from it. Returns the first mismatch, or nil.
    static func tubeMismatch(_ mesh: Mesh, points: [Vec3], sides: Int, radius: Double) -> String? {
        let ring: Int = sides + 1
        let expectedVertices: Int = (points.count + 1) * ring
        guard mesh.positions.count == expectedVertices else {
            return "vertex count \(mesh.positions.count), expected \(expectedVertices)"
        }
        var extent: Double = 0
        for point in points { extent = max(extent, abs(point.x), abs(point.y), abs(point.z)) }
        let tol: Double = tolerance(extent)
        for i in 0...points.count {
            let centre: Vec3 = points[i % points.count]
            var sum: Vec3 = .zero
            for k in 0..<sides {
                let vertex: Vec3 = mesh.positions[i * ring + k]
                sum += vertex
                let distance: Double = (vertex - centre).length
                if abs(distance - radius) > tol { return "ring \(i) vertex \(k) at distance \(distance)" }
            }
            let offset: Double = (sum / Double(sides) - centre).length
            if offset > tol { return "ring \(i) centroid off by \(offset)" }
        }
        return nil
    }

    /// The path-tube mismatches of `snapshot`: every tick position (grid ÷ 1,024) is the centroid of its ring.
    /// Whether `period` divides the count and every point equals the point `period` ticks earlier.
    static func repeatsEvery(_ points: [GridPoint], _ period: Int) -> Bool {
        if points.count % period != 0 { return false }
        for t in period..<points.count where points[t] != points[t - period] { return false }
        return true
    }

    static func pathMismatches(_ level: Level, _ snapshot: Snapshot, label: String) -> [String] {
        guard let tube = part(snapshot, .path, 0) else { return ["\(label) path: missing"] }
        if tube.degenerate { return ["\(label) path: unexpectedly degenerate"] }
        let all: [GridPoint] = RippleClockworkField.cycle(level, snapshot.settings)
        // One traversal: the smallest divisor p of 512 with every tick t equal to tick t mod p (a loop run 512 ÷ p
        // times is drawn once); every one of the 512 ticks is then one of the drawn points.
        var period: Int = 1
        while !repeatsEvery(all, period) { period += 1 }
        let positions: [GridPoint] = Array(all[0..<period])
        let merged: (points: [GridPoint], slot: [Int]) = mergedCycle(positions)
        var worldPoints: [Vec3] = []
        for point in merged.points { worldPoints.append(world(point)) }
        var lines: [String] = []
        if merged.slot.count != period { lines.append("\(label) path: \(merged.slot.count) ticks") }
        let sides: Int = clampedSides(ClockDetail.table[snapshot.detailTier].pathSides)
        if let mismatch = tubeMismatch(tube.mesh, points: worldPoints, sides: sides, radius: pathRadius(level)) {
            lines.append("\(label) path: \(mismatch)")
        }
        return lines
    }

    /// The gear-ring mismatches of `snapshot`: ring i's ring centroids are c + (A cos θ_k, A sin θ_k, V sin θ_k) ÷
    /// 1,024 at θ_k = 2πk ÷ ring segments, c the exact prefix position of gears 0 … i − 1 at the snapshot's tick.
    static func ringMismatches(_ level: Level, _ snapshot: Snapshot, label: String) -> [String] {
        var lines: [String] = []
        let detail: ClockDetail = ClockDetail.table[snapshot.detailTier]
        let segments: Int = detail.ringSegments
        let sides: Int = clampedSides(detail.ringSides)
        let gears: [ClockGear] = RippleClockworkField.effectiveGears(level, snapshot.settings)
        for i in 0..<gears.count {
            guard let ring = part(snapshot, .gear, i) else {
                lines.append("\(label) gear \(i): missing")
                continue
            }
            let centre: Vec3 = world(prefixPosition(gears, count: i, tick: snapshot.tick))
            let a: Double = Double(gears[i].radius) / Compiler.gridPerWorld
            let v: Double = Double(gears[i].lift) / Compiler.gridPerWorld
            var orbit: [Vec3] = []
            for k in 0..<segments {
                let theta: Double = 2 * Double.pi * Double(k) / Double(segments)
                orbit.append(centre + Vec3(a * cos(theta), a * sin(theta), v * sin(theta)))
            }
            let radius: Double = ringRadius(level, radius: gears[i].radius)
            if let mismatch = tubeMismatch(ring.mesh, points: orbit, sides: sides, radius: radius) {
                lines.append("\(label) gear \(i): \(mismatch)")
            }
        }
        return lines
    }

    /// The marker mismatch of `snapshot`: every marker vertex lies 0.025 R from the exact particle position ÷ 1,024,
    /// and the centroid of its distinct vertices is that position; nil when both hold.
    static func markerMismatch(_ level: Level, _ snapshot: Snapshot) -> String? {
        guard let marker = part(snapshot, .particle, 0) else { return "missing" }
        let gears: [ClockGear] = RippleClockworkField.effectiveGears(level, snapshot.settings)
        let centre: Vec3 = world(RippleClockworkField.position(gears, tick: snapshot.tick))
        let radius: Double = markerRadius(level)
        let tol: Double = tolerance(max(abs(centre.x), abs(centre.y), abs(centre.z)) + radius)
        var distinct: [Vec3] = []
        for vertex in marker.mesh.positions {
            let distance: Double = (vertex - centre).length
            if abs(distance - radius) > tol { return "vertex at distance \(distance), expected \(radius)" }
            var seen: Bool = false
            for other in distinct where (other - vertex).length <= tol {
                seen = true
                break
            }
            if !seen { distinct.append(vertex) }
        }
        guard !distinct.isEmpty else { return "no vertices" }
        var sum: Vec3 = .zero
        for vertex in distinct { sum += vertex }
        let offset: Double = (sum / Double(distinct.count) - centre).length
        if offset > tol { return "centroid off by \(offset)" }
        return nil
    }

    /// The first curriculum entry of each band 0 … 4, in band order.
    static func firstOfEachBand(_ curriculum: ClockCurriculum) -> [Entry] {
        var result: [Entry] = []
        var seen: Set<Int> = []
        for entry in curriculum.entries where !seen.contains(entry.band) {
            seen.insert(entry.band)
            result.append(entry)
        }
        return result
    }

    /// The refusal of `compile` with these inputs, or nil when it succeeds.
    static func compileRefusal(_ level: Level, settings: ClockSettings, tick: Int, tier: Int) -> SceneError? {
        do {
            _ = try Compiler.compile(level, settings: settings, tick: tick, tier: tier)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of `compile` against an explicit budget, or nil when it succeeds.
    static func budgetRefusal(_ level: Level, settings: ClockSettings, budget: FamilyBudget) -> SceneError? {
        do {
            _ = try Compiler.compile(level, settings: settings, tick: 0, tier: 0, budget: budget)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of a cache snapshot with these inputs, or nil when it succeeds.
    static func cacheRefusal(_ level: Level, settings: ClockSettings, tick: Int, tier: Int) -> SceneError? {
        var cache: ClockSceneCache = ClockSceneCache(level: level)
        do {
            _ = try cache.snapshot(settings: settings, tick: tick, tier: tier)
            return nil
        } catch {
            return error
        }
    }

    /// The play action of a puzzle move: a dial turn or a selector shift by its delta at tick 0.
    static func action(_ move: ClockMove, level: Level) -> RippleClockworkAction {
        if move.control < level.dials.count {
            return .turn(dial: move.control, by: move.delta, tick: 0)
        }
        return .shift(selector: move.control - level.dials.count, by: move.delta, tick: 0)
    }

    // MARK: Hand-built levels

    /// A level of the given gears, nodes and volumes with one 16-step dial on gear 0 (budget 10).
    static func handLevel(id: String, gears: [ClockGear], nodes: [ClockNode],
                          volumes: [ClockVolume]) throws -> Level {
        try Level(id: id, gears: gears, dials: [PhaseDial(gear: 0, steps: 16, start: 0)], ratios: [], nodes: nodes,
                  volumes: volumes, budget: 10)
    }

    /// One node of radius 512 at (4,096, 0, 0), tick 0.
    static let oneNode: [ClockNode] = [ClockNode(order: 0, centre: GridPoint(x: 4_096, y: 0, z: 0), radius: 512,
                                                 tick: 0)]

    /// The largest shape: 8 gears (radii 16,384 … 128, lifts alternating up to ±32,768, ratios 1 … 8), 4 dials and 4
    /// ratio selectors, 12 nodes (ticks 0, 40, …, 440) and 16 capsules (volume 0 of zero length), budget 50.
    static func largestLevel() throws -> Level {
        var gears: [ClockGear] = []
        for g in 0..<8 {
            let radius: Int = 16_384 >> g
            let lift: Int = g == 1 ? 32_768 : (g % 2 == 0 ? 0 : -radius / 2)
            gears.append(ClockGear(radius: radius, lift: lift, ratio: g + 1, phase: 4_096 * g))
        }
        var dials: [PhaseDial] = []
        let dialSteps: [Int] = [16, 32, 64, 1_024]
        for d in 0..<4 { dials.append(PhaseDial(gear: d, steps: dialSteps[d], start: d)) }
        var ratios: [RatioSelector] = []
        for s in 0..<4 { ratios.append(RatioSelector(gear: 4 + s, allowed: [1, 2, 4, 8], start: s)) }
        var nodes: [ClockNode] = []
        for n in 0..<12 {
            let centre: GridPoint = GridPoint(x: 2_000 * n - 12_000, y: 1_500 * (n % 5), z: -800 * (n % 3))
            nodes.append(ClockNode(order: n, centre: centre, radius: 1_024 + 64 * n, tick: 40 * n))
        }
        var volumes: [ClockVolume] = []
        for v in 0..<16 {
            let x: Int = 40_000 + 3_000 * (v % 4)
            let z: Int = 5_000 * v
            let a: GridPoint = GridPoint(x: x, y: -2_000, z: z)
            let b: GridPoint = v == 0 ? a : GridPoint(x: x, y: 2_000, z: z + 8_000)
            volumes.append(ClockVolume(a: a, b: b, radius: 600 + 50 * v))
        }
        return try Level(id: "rc-edge-largest", gears: gears, dials: dials, ratios: ratios, nodes: nodes,
                         volumes: volumes, budget: 50)
    }

    // MARK: T-R03G0204-004 — every level becomes a scene (US1)

    @Test(.serialized, arguments: 0..<4) func everyCurriculumLevelCompiles(slice: Int) throws {
        let curriculum: ClockCurriculum = try Self.catalog()
        #expect(curriculum.entries.count == 100)
        let records: [SceneRecord] = Self.sweep(slice: slice)
        #expect(records.count == 200, "25 levels × 2 settings × 4 tiers in each of the 4 slices")
        for record in records {
            #expect(record.failure == nil, "\(record.label): \(record.failure ?? "")")
            if record.failure != nil { continue }
            let expected: ([ClockPartKind], [Int]) = Self.expectedParts(gears: record.gears, nodes: record.nodes,
                                                                        volumes: record.volumes)
            #expect(record.kinds == expected.0, "\(record.label): part kinds in order")
            #expect(record.indices == expected.1, "\(record.label): part indices in order")
            #expect(record.rolesMatch, "\(record.label): colour roles")
            #expect(record.degenerateParts == 0, "\(record.label): no degenerate part on a curriculum level")
            #expect(record.echoesInputs, "\(record.label): the snapshot echoes its inputs")
            #expect(record.detailTier >= record.tier && record.detailTier <= 3, "\(record.label): detail tier")
        }
    }

    @Test func detailTableAndReach() throws {
        let rows: [[Int]] = [[0, 12, 48, 8, 16], [1, 10, 40, 8, 12], [2, 8, 32, 6, 10], [3, 6, 24, 6, 8]]
        #expect(ClockDetail.table.count == 4)
        for (index, row) in rows.enumerated() where index < ClockDetail.table.count {
            let detail: ClockDetail = ClockDetail.table[index]
            let actual: [Int] = [detail.tier, detail.pathSides, detail.ringSegments, detail.ringSides,
                                 detail.sphereSegments]
            #expect(actual == row, "detail row \(index) (research D2)")
        }
        #expect(Compiler.gridPerWorld == 1_024)
        for entry in try Self.catalog().entries where entry.index % 10 == 0 {
            #expect(Compiler.reach(entry.level) == Self.reach(entry.level), "\(entry.level.id): reach")
        }
    }

    @Test func pathPassesThroughEveryTick() throws {
        let curriculum: ClockCurriculum = try Self.catalog()
        let entries: [Entry] = Self.firstOfEachBand(curriculum)
        #expect(entries.count == 5, "one level per band")
        var mismatches: [String] = []
        var paths: Int = 0
        for entry in entries {
            let settings: [(String, ClockSettings)] = [("start", entry.level.startSettings), ("witness", entry.target)]
            for setting in settings {
                let label: String = "\(entry.level.id) \(setting.0)"
                let snapshot: Snapshot = try Compiler.compile(entry.level, settings: setting.1, tick: 0, tier: 0)
                mismatches += Self.pathMismatches(entry.level, snapshot, label: label)
                paths += 1
            }
        }
        #expect(mismatches.isEmpty, "\(mismatches.prefix(5))")
        #expect(paths == 10)
        print("PROBE scene-path-ticks \(paths * Self.cycle)")
    }

    @Test func particleAndLastRingMeetTheField() throws {
        let curriculum: ClockCurriculum = try Self.catalog()
        var mismatches: [String] = []
        var worstGrid: Double = 0
        for entry in Self.firstOfEachBand(curriculum) {
            let level: Level = entry.level
            let settings: [(String, ClockSettings)] = [("start", level.startSettings), ("witness", entry.target)]
            for setting in settings {
                for tick in [0, Self.laterTick, 200] {
                    let label: String = "\(level.id) \(setting.0) tick \(tick)"
                    let snapshot: Snapshot = try Compiler.compile(level, settings: setting.1, tick: tick, tier: 0)
                    if let mismatch = Self.markerMismatch(level, snapshot) {
                        mismatches.append("\(label) particle: \(mismatch)")
                    }
                    mismatches += Self.ringMismatches(level, snapshot, label: label)
                    // The particle lies on the last gear's orbit around the exact prefix, within 2 grid units.
                    let gears: [ClockGear] = RippleClockworkField.effectiveGears(level, setting.1)
                    let last: Int = gears.count - 1
                    let p: GridPoint = RippleClockworkField.position(gears, tick: tick)
                    let c: GridPoint = Self.prefixPosition(gears, count: last, tick: tick)
                    let gear: ClockGear = gears[last]
                    let units: Int = (128 * gear.ratio * tick + gear.phase) % 65_536
                    let theta: Double = 2 * Double.pi * Double(units) / 65_536
                    let a: Double = Double(gear.radius)
                    let expected: Vec3 = Vec3(a * cos(theta), a * sin(theta), Double(gear.lift) * sin(theta))
                    let offset: Vec3 = Vec3(Double(p.x - c.x), Double(p.y - c.y), Double(p.z - c.z))
                    let distance: Double = (offset - expected).length
                    worstGrid = max(worstGrid, distance)
                    if distance > 2 { mismatches.append("\(label): particle \(distance) grid units off the orbit") }
                }
            }
        }
        #expect(mismatches.isEmpty, "\(mismatches.prefix(5))")
        print("PROBE scene-last-ring-grid \(String(format: "%.3f", worstGrid))")
    }

    @Test func tickMovesOnlyRingsAndParticle() throws {
        let curriculum: ClockCurriculum = try Self.catalog()
        var multiGear: Int = 0
        for entry in Self.firstOfEachBand(curriculum) {
            let level: Level = entry.level
            let label: String = level.id
            let first: Snapshot = try Compiler.compile(level, settings: entry.target, tick: 0, tier: 0)
            let later: Snapshot = try Compiler.compile(level, settings: entry.target, tick: Self.laterTick, tier: 0)
            #expect(Self.partKeys(first) == Self.partKeys(later), "\(label): same parts")
            #expect(later.tick == Self.laterTick)
            let gears: [ClockGear] = RippleClockworkField.effectiveGears(level, entry.target)
            if gears.count >= 2 { multiGear += 1 }
            for index in 0..<first.parts.count where index < later.parts.count {
                let old: ClockScenePart = first.parts[index]
                let new: ClockScenePart = later.parts[index]
                let same: Bool = old.mesh == new.mesh
                let name: String = "\(label) \(old.kind.rawValue) \(old.index)"
                switch old.kind {
                case .path, .node, .volume:
                    #expect(same, "\(name): unchanged by the tick")
                case .gear:
                    let a: GridPoint = Self.prefixPosition(gears, count: old.index, tick: 0)
                    let b: GridPoint = Self.prefixPosition(gears, count: old.index, tick: Self.laterTick)
                    #expect(same == (a == b), "\(name): moves exactly when its prefix position moves")
                case .particle:
                    let a: GridPoint = RippleClockworkField.position(gears, tick: 0)
                    let b: GridPoint = RippleClockworkField.position(gears, tick: Self.laterTick)
                    #expect(a != b, "\(name): the field moves between ticks 0 and \(Self.laterTick)")
                    #expect(!same, "\(name): the marker moves")
                }
            }
            #expect(first.digest != later.digest, "\(label): the scene digest changes with the tick")
        }
        #expect(multiGear >= 1, "at least one checked level has a moving ring")
    }

    // MARK: T-R03G0204-006 — bounded geometry on every tier (US2)

    @Test(.serialized, arguments: 0..<4) func everySceneFitsItsTier(slice: Int) throws {
        var budgets: [FamilyBudget] = []
        for tier in 0...3 { budgets.append(try FamilyBudget.round3(.waveMathematics, tier: tier)) }
        let records: [SceneRecord] = Self.sweep(slice: slice)
        #expect(records.count == 200)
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
        print("PROBE tier3-ratio slice \(slice) \(String(format: "%.3f", largestRatio))")
    }

    @Test func overBudgetStepsDown() throws {
        let entry: Entry = try Self.catalog().entries[0]
        let full: Snapshot = try Compiler.compile(entry.level, settings: entry.target, tick: 0, tier: 0)
        #expect(full.detailTier == 0)
        let standard: FamilyBudget = try FamilyBudget.round3(.waveMathematics, tier: 0)
        let tight: FamilyBudget = try FamilyBudget(family: .waveMathematics, tier: 0,
                                                   maxInstances: standard.maxInstances,
                                                   maxDrawCalls: standard.maxDrawCalls,
                                                   maxVertices: full.vertexCount - 1)
        let stepped: Snapshot = try Compiler.compile(entry.level, settings: entry.target, tick: 0, tier: 0,
                                                     budget: tight)
        #expect(stepped.tier == 0)
        #expect(stepped.detailTier == 1, "one vertex over the budget steps down one detail row")
        #expect(stepped.vertexCount <= tight.maxVertices)
        #expect(stepped.vertexCount < full.vertexCount)
        #expect(Self.partKeys(stepped) == Self.partKeys(full), "no part is dropped")
        #expect(stepped.digest != full.digest, "the detail tier is part of the digest")
        let tier1: Snapshot = try Compiler.compile(entry.level, settings: entry.target, tick: 0, tier: 1)
        #expect(stepped.vertexCount == tier1.vertexCount, "detail row 1 has tier 1's vertex count")
    }

    @Test func tooSmallBudgetIsRefused() throws {
        let entry: Entry = try Self.catalog().entries[0]
        let standard: FamilyBudget = try FamilyBudget.round3(.waveMathematics, tier: 0)
        let tiny: FamilyBudget = try FamilyBudget(family: .waveMathematics, tier: 0,
                                                  maxInstances: standard.maxInstances,
                                                  maxDrawCalls: standard.maxDrawCalls, maxVertices: 100)
        let refusal: SceneError? = Self.budgetRefusal(entry.level, settings: entry.target, budget: tiny)
        #expect(refusal?.reasonCode == Self.reasonCode)
        var isBudget: Bool = false
        if case .budget(let tier, let vertices)? = refusal {
            isBudget = true
            #expect(tier == 0)
            #expect(vertices > 100, "the refusal names the smallest detail's vertex count")
        }
        #expect(isBudget, "\(String(describing: refusal))")
    }

    // MARK: T-R03G0204-008 — well-formed meshes (US3)

    @Test(.serialized, arguments: 0..<4) func everyMeshIsClosed(slice: Int) {
        let records: [SceneRecord] = Self.sweep(slice: slice)
        #expect(records.count == 200)
        var open: [String] = []
        var parts: Int = 0
        for record in records {
            parts += record.kinds.count
            for line in record.openParts { open.append("\(record.label) \(line)") }
        }
        #expect(open.isEmpty, "\(open.count) open meshes: \(open.prefix(5))")
        print("PROBE scene-closed-parts slice \(slice) \(parts)")
    }

    @Test func edgeCaseLevelsAreClosed() throws {
        let base: ClockGear = ClockGear(radius: 4_096, lift: 0, ratio: 1, phase: 0)
        // A zero-length volume (a == b) becomes a sphere of the volume's radius.
        let sphereVolume: ClockVolume = ClockVolume(a: GridPoint(x: 0, y: 0, z: 8_192),
                                                    b: GridPoint(x: 0, y: 0, z: 8_192), radius: 512)
        let volumeLevel: Level = try Self.handLevel(id: "rc-edge-sphere", gears: [base], nodes: Self.oneNode,
                                                    volumes: [sphereVolume])
        // A gear of radius 1 grid unit (the smallest radius) riding on a large gear.
        let tinyGear: ClockGear = ClockGear(radius: 1, lift: 0, ratio: 3, phase: 0)
        let tinyLevel: Level = try Self.handLevel(id: "rc-edge-tiny", gears: [base, tinyGear], nodes: Self.oneNode,
                                                  volumes: [])
        // A zero-lift gear and a gear of the maximum lift 32,768.
        let flat: ClockGear = ClockGear(radius: 2_048, lift: 0, ratio: 2, phase: 1_000)
        let steep: ClockGear = ClockGear(radius: 1_024, lift: 32_768, ratio: 5, phase: 30_000)
        let liftLevel: Level = try Self.handLevel(id: "rc-edge-lift", gears: [flat, steep], nodes: Self.oneNode,
                                                  volumes: [])
        let largest: Level = try Self.largestLevel()
        #expect(largest.gears.count == 8 && largest.nodes.count == 12 && largest.volumes.count == 16)
        let levels: [Level] = [volumeLevel, tinyLevel, liftLevel, largest]
        var open: [String] = []
        var mismatches: [String] = []
        for level in levels {
            for tier in 0...3 {
                let label: String = "\(level.id) tier \(tier)"
                let snapshot: Snapshot = try Compiler.compile(level, settings: level.startSettings, tick: 0,
                                                              tier: tier)
                let expected: ([ClockPartKind], [Int]) = Self.expectedParts(level)
                var kinds: [ClockPartKind] = []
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
                mismatches += Self.pathMismatches(level, snapshot, label: label)
                mismatches += Self.ringMismatches(level, snapshot, label: label)
                if let mismatch = Self.markerMismatch(level, snapshot) {
                    mismatches.append("\(label) particle: \(mismatch)")
                }
            }
        }
        #expect(open.isEmpty, "\(open.prefix(5))")
        #expect(mismatches.isEmpty, "\(mismatches.prefix(5))")

        // The zero-length volume is a sphere: every vertex lies at the volume radius from its centre.
        let sphereScene: Snapshot = try Compiler.compile(volumeLevel, settings: volumeLevel.startSettings, tick: 0,
                                                         tier: 0)
        if let volume = Self.part(sphereScene, .volume, 0) {
            let centre: Vec3 = Self.world(sphereVolume.a)
            let radius: Double = Double(sphereVolume.radius) / Compiler.gridPerWorld
            var worst: Double = 0
            for vertex in volume.mesh.positions {
                worst = max(worst, abs((vertex - centre).length - radius))
            }
            #expect(worst <= Self.tolerance(8 + 1), "zero-length volume: sphere of radius \(radius), worst \(worst)")
        } else {
            Issue.record("zero-length volume: no volume part")
        }
    }

    @Test func farTicksStayValid() throws {
        let curriculum: ClockCurriculum = try Self.catalog()
        let reduced: Int = Self.farTick % Self.cycle
        #expect(reduced == 272)
        var open: [String] = []
        var levels: Int = 0
        for entry in Self.firstOfEachBand(curriculum) {
            let label: String = "\(entry.level.id) tick \(Self.farTick)"
            let far: Snapshot = try Compiler.compile(entry.level, settings: entry.target, tick: Self.farTick, tier: 0)
            let near: Snapshot = try Compiler.compile(entry.level, settings: entry.target, tick: reduced, tier: 0)
            #expect(far.tick == reduced, "\(label): the tick is stored reduced")
            #expect(far.digest == near.digest, "\(label): equal to tick \(reduced)")
            #expect(far == near, "\(label): equal snapshots")
            #expect(Self.partKeys(far).count == Self.expectedParts(entry.level).0.count, "\(label): part count")
            open += Self.openParts(far, label: label)
            levels += 1
        }
        #expect(levels == 5)
        #expect(open.isEmpty, "\(open.prefix(5))")
    }

    @Test func degeneratePathBecomesSphere() throws {
        let point: Vec3 = Vec3(1.5, -2.25, 3.0)
        let other: Vec3 = Vec3(1.5, -2.25, 4.0)
        let reach: Double = 8
        let radius: Double = 0.025 * reach
        let detail: ClockDetail = ClockDetail.table[0]
        let inputs: [(String, [Vec3])] = [("one point", [point]), ("a repeated point", [point, point, point]),
                                          ("two distinct points", [point, other, point, other])]
        for (label, points) in inputs {
            let collapsed: ClockScenePart = try Compiler.pathPart(points: points, reach: reach, detail: detail)
            #expect(collapsed.degenerate, "\(label): degenerate")
            #expect(collapsed.kind == .path && collapsed.index == 0, "\(label): the path part")
            #expect(collapsed.role == .path, "\(label): path colour role")
            #expect(Self.closureProblem(collapsed.mesh) == nil, "\(label): the degenerate sphere is closed")
            var worst: Double = 0
            for vertex in collapsed.mesh.positions {
                worst = max(worst, abs((vertex - point).length - radius))
            }
            #expect(worst <= Self.tolerance(4 + radius), "\(label): a sphere of the marker radius at point 0")
        }
        let triangle: [Vec3] = [point, other, Vec3(2.5, -2.25, 3.5)]
        let tube: ClockScenePart = try Compiler.pathPart(points: triangle, reach: reach, detail: detail)
        #expect(!tube.degenerate, "three distinct points make a tube")
        #expect(Self.closureProblem(tube.mesh) == nil)
    }

    // MARK: T-R03G0204-010 — the same scene everywhere, separate from the truth (US4)

    @Test func digestsArePinned() throws {
        let curriculum: ClockCurriculum = try Self.catalog()
        var seen: Set<String> = []
        for index in Self.pinnedIndices {
            let entry: Entry = curriculum.entries[index]
            let id: String = entry.level.id
            let snapshot: Snapshot = try Compiler.compile(entry.level, settings: entry.target, tick: 0, tier: 0)
            let again: Snapshot = try Compiler.compile(entry.level, settings: entry.target, tick: 0, tier: 0)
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
        let entry: Entry = try Self.catalog().entries[20]
        #expect(entry.level.id == "rc-021")
        let puzzle: RippleClockworkPuzzle = RippleClockworkPuzzle(level: entry.level)
        var passes: [[String]] = []
        for _ in 0..<2 {
            var state: ClockSettings = entry.level.startSettings
            var digests: [String] = []
            for move in entry.moves {
                guard let next = puzzle.apply(move, to: state) else {
                    Issue.record("rc-021 witness move \(move) refused")
                    break
                }
                state = next
                let snapshot: Snapshot = try Compiler.compile(entry.level, settings: state, tick: 0, tier: 0)
                digests.append(snapshot.digest)
            }
            #expect(state == entry.target, "rc-021's witness reaches its target")
            passes.append(digests)
        }
        #expect(passes[0].count == entry.moves.count, "one digest per step")
        #expect(passes[0] == passes[1], "the replay gives the same digest list twice")
        print("PROBE scene-replay-steps \(passes[0].count)")
    }

    @Test func compilingLeavesThePlayStateUnchanged() throws {
        let entry: Entry = try Self.catalog().entries[0]
        var play: RippleClockworkPlay = RippleClockworkPlay(level: entry.level)
        if let move = entry.moves.first {
            _ = play.apply(Self.action(move, level: entry.level))
        }
        let before: RippleClockworkState = play.state
        let fingerprint: String = before.fingerprint
        let levelFingerprint: String = play.level.fingerprint
        for tier in 0...3 {
            _ = try Compiler.compile(play.level, settings: play.state.settings, tick: 0, tier: tier)
            _ = try Compiler.compile(play.level, settings: play.state.settings, tick: Self.laterTick, tier: tier)
        }
        var cache: ClockSceneCache = ClockSceneCache(level: play.level)
        _ = try cache.snapshot(settings: play.state.settings, tick: 0, tier: 0)
        #expect(play.state == before, "the state is unchanged")
        #expect(play.state.fingerprint == fingerprint, "the state fingerprint is unchanged")
        #expect(play.level == entry.level, "the level is unchanged")
        #expect(play.level.fingerprint == levelFingerprint, "the level fingerprint is unchanged")
    }

    @Test func cacheEqualsCompileAndReuses() throws {
        let entry: Entry = try Self.catalog().entries[20]
        let level: Level = entry.level
        let puzzle: RippleClockworkPuzzle = RippleClockworkPuzzle(level: level)
        var cache: ClockSceneCache = ClockSceneCache(level: level)
        var settings: ClockSettings = level.startSettings
        var seen: Set<ClockSettings> = [settings]
        // 10 ticks at the start setting: one level build, one path build.
        for step in 0..<10 {
            let tick: Int = 37 * step
            let cached: Snapshot = try cache.snapshot(settings: settings, tick: tick, tier: 0)
            let compiled: Snapshot = try Compiler.compile(level, settings: settings, tick: tick, tier: 0)
            #expect(cached == compiled, "tick \(tick): the cache equals compile")
            #expect(cache.levelBuilds == 1, "tick \(tick): the level parts are built once")
            #expect(cache.pathBuilds == 1, "tick \(tick): a tick change rebuilds no path")
        }
        // 3 setting changes, each to a setting not used before: one path build each.
        for change in 1...3 {
            var next: ClockSettings? = nil
            for move in puzzle.moves(in: settings) {
                if let candidate = puzzle.apply(move, to: settings), !seen.contains(candidate) {
                    next = candidate
                    break
                }
            }
            guard let fresh = next else {
                Issue.record("change \(change): no fresh setting")
                break
            }
            settings = fresh
            seen.insert(fresh)
            for tick in [0, 100] {
                let cached: Snapshot = try cache.snapshot(settings: settings, tick: tick, tier: 0)
                let compiled: Snapshot = try Compiler.compile(level, settings: settings, tick: tick, tier: 0)
                #expect(cached == compiled, "change \(change) tick \(tick): the cache equals compile")
                #expect(cache.levelBuilds == 1, "change \(change): the level parts are reused")
                #expect(cache.pathBuilds == 1 + change, "change \(change): one path build per setting")
            }
        }
        #expect(cache.levelBuilds == 1)
        #expect(cache.pathBuilds == 4)
        print("PROBE scene-cache \(level.id) levelBuilds \(cache.levelBuilds) pathBuilds \(cache.pathBuilds)")
    }

    @Test func refusals() throws {
        let curriculum: ClockCurriculum = try Self.catalog()
        var chosen: Entry? = nil
        for entry in curriculum.entries where !entry.level.dials.isEmpty && !entry.level.ratios.isEmpty {
            chosen = entry
            break
        }
        guard let entry = chosen else {
            Issue.record("no curriculum level has both a dial and a ratio selector")
            return
        }
        let level: Level = entry.level
        let good: ClockSettings = entry.target
        var tooLong: ClockSettings = good
        tooLong.dialSteps.append(0)
        var noSteps: ClockSettings = good
        noSteps.dialSteps = []
        var stepHigh: ClockSettings = good
        stepHigh.dialSteps[0] = level.dials[0].steps
        var stepNegative: ClockSettings = good
        stepNegative.dialSteps[0] = -1
        var ratioHigh: ClockSettings = good
        ratioHigh.ratioIndices[0] = level.ratios[0].allowed.count
        var ratioNegative: ClockSettings = good
        ratioNegative.ratioIndices[0] = -1
        var ratiosTooLong: ClockSettings = good
        ratiosTooLong.ratioIndices.append(0)
        struct Case {
            let label: String
            let settings: ClockSettings
            let tick: Int
            let tier: Int
            let expected: RippleClockworkSceneError?
        }
        let cases: [Case] = [
            Case(label: "dial steps too long", settings: tooLong, tick: 0, tier: 0, expected: nil),
            Case(label: "dial steps empty", settings: noSteps, tick: 0, tier: 0, expected: nil),
            Case(label: "step out of range", settings: stepHigh, tick: 0, tier: 0, expected: nil),
            Case(label: "step negative", settings: stepNegative, tick: 0, tier: 0, expected: nil),
            Case(label: "ratio index out of range", settings: ratioHigh, tick: 0, tier: 0, expected: nil),
            Case(label: "ratio index negative", settings: ratioNegative, tick: 0, tier: 0, expected: nil),
            Case(label: "ratio indices too long", settings: ratiosTooLong, tick: 0, tier: 0, expected: nil),
            Case(label: "tier -1", settings: good, tick: 0, tier: -1, expected: .tier(-1)),
            Case(label: "tier 4", settings: good, tick: 0, tier: 4, expected: .tier(4)),
            Case(label: "tick -1", settings: good, tick: -1, tier: 0, expected: .tick(-1)),
            Case(label: "tier before tick and settings", settings: tooLong, tick: -1, tier: 4, expected: .tier(4)),
            Case(label: "tick before settings", settings: ratioHigh, tick: -1, tier: 0, expected: .tick(-1)),
        ]
        for check in cases {
            let refusal: SceneError? = Self.compileRefusal(level, settings: check.settings, tick: check.tick,
                                                           tier: check.tier)
            let cached: SceneError? = Self.cacheRefusal(level, settings: check.settings, tick: check.tick,
                                                        tier: check.tier)
            #expect(refusal != nil, "\(level.id) \(check.label): refused")
            #expect(refusal?.reasonCode == Self.reasonCode, "\(check.label): reason code")
            #expect(cached == refusal, "\(check.label): the cache refuses the same way")
            if let expected = check.expected {
                #expect(refusal == expected, "\(check.label): \(String(describing: refusal))")
            } else {
                var isSettings: Bool = false
                if case .settings? = refusal { isSettings = true }
                #expect(isSettings, "\(check.label): a settings refusal, got \(String(describing: refusal))")
            }
        }
        #expect(cases.count >= 6)
    }

    @Test func probeCompileTimeOfTheLargestLevel() throws {
        let curriculum: ClockCurriculum = try Self.catalog()
        var largest: Entry = curriculum.entries[0]
        var largestSize: Int = -1
        for entry in curriculum.entries {
            let level: Level = entry.level
            let size: Int = 100 * level.gears.count + level.nodes.count + level.volumes.count
            if size > largestSize {
                largest = entry
                largestSize = size
            }
        }
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let snapshot: Snapshot = try Compiler.compile(largest.level, settings: largest.target, tick: 0, tier: 0)
        let elapsed: Duration = clock.now - started
        let milliseconds: Double = (Double(elapsed.components.seconds)
            + Double(elapsed.components.attoseconds) / 1e18) * 1_000
        print("PROBE scene-compile-ms \(largest.level.id) \(String(format: "%.3f", milliseconds)) "
              + "vertices \(snapshot.vertexCount)")
        #expect(snapshot.parts.count == 2 + largest.level.gears.count + largest.level.nodes.count
                + largest.level.volumes.count)
    }
}
