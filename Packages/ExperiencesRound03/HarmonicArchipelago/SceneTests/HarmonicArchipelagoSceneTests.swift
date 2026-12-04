// HarmonicArchipelagoSceneTests — feature R03-G04-04 T-R03G0404-005, 007, 009 and 011 (agent C) (FR-R03G0404-001 …
// 010, 012; SC-R03G0404-001 … 005, 007, 008; spec US1 … US4 and edge cases; research D1 … D7; analyze A1 … A3;
// contracts/scene.md). The 100 curriculum levels are loaded once (`ArchipelagoCurriculum.load()`), and the 800 scenes
// (100 levels × start and target setting × tiers 0 … 3, tick 0) are compiled once per process, in parallel, one
// `ArchipelagoSceneCache` per level (research D7), into a shared static of compact records (kinds, indices, roles,
// totals, detail tier, closure problems, membrane and crown mismatches, bounds) that the count, membrane, budget,
// closure and timing tests reuse.
//
// Checked independently of the compiler: world = (x, z, −y) ÷ 16,384 (research D1); every membrane ring centre equals
// the field's walkway sample in world units within 1e-9 (at tick 0 of all 800 scenes and at ticks 1 … 6 of the 20
// band-5 levels, catalog band 4); every crown is the star of research D2 (2 (m + 2) outline vertices for mode number
// m, radius 0.42 / 0.30 alternating, vertex 0 at 0.52 when steps > 1, turned by 2π · step ÷ steps, its top face 0.12
// above the anchor); one step changes only that island's part and the membranes of its bridges; the bounding sphere
// holds every vertex. Budgets: every scene fits `FamilyBudget.round3(.waveMathematics, tier:)` with one draw call per
// part, tier 3 at most 60 % of tier 0 (`PROBE tier3-ratio`); a budget one vertex below the tier-0 count steps down one
// detail row, 100 vertices are refused with `.budget`. Every part validates closed, also on hand-built edge levels
// (bare, volumes a = b and a ≠ b, a one-step island, a large negative lift, crossing bridges, the largest shape) and
// a repeated stone or volume of one part is drawn once. Five digests are pinned ("RECORD" until
// two host runs agree: then the test only prints `PROBE scene-digest <id> <hex>`); ha-021's tunes give the same
// digest list twice; compiling leaves the play fingerprint unchanged; the cache equals `compile` and rebuilds one
// crown per step change and only membranes per tick change; ≥ 5 refusals carry "r3-g04.scene" in the order tier,
// tick, settings; `PROBE scene-compile-ms` for the curriculum level with the most tier-0 vertices (printed only).
//
// Layout facts this file relies on (contract and lead, 2026-12-04):
// - `Mesh.strip` lays out ring i of (sides + 1) vertices at i · (sides + 1) ..< (i + 1) · (sides + 1), the last of
//   each ring repeating its first (the seam), one ring per distinct path point; with caps 2 · (sides + 1) cap vertices
//   follow all rings; sides are clamped to 4 … 256. A ring's centre is the mean of its first `sides` vertices.
// - An island part is `Mesh.merged([rock, crown])`, the rock first: the rock is `Mesh.revolution` of the research D2
//   profile with the row's segments moved to the anchor, and the crown `Mesh.extrusion(outline:depth: 0.08, caps:
//   true)` of the counter-clockwise star (kept in outline order): 4n side vertices, then n top and n bottom cap
//   vertices in outline order, mapped (a, b, c) → (a, c, −b) and moved to anchor + (0, 0.08, 0). So the crown is the
//   last 6n vertices and its top-cap vertex m is at index count − 2n + m.
// - Stone parts carry the bridge index as their index (one part per bridge with stones, in bridge order); the storm
//   part has index 0. `Mesh.merged` concatenates in order.
// Explicit types, plain loops, no time assertion.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreScenes
import HarmonicArchipelagoCore
@testable import HarmonicArchipelagoScene

/// The scene compiler tests of Harmonic Archipelago (R03-G04-04): counts, membranes through every walkway sample,
/// crowns, tier budgets, closure, edge levels, pinned digests, the cache and the refusals.
@Suite struct HarmonicArchipelagoSceneTests {
    typealias SceneCompiler = HarmonicArchipelagoSceneCompiler
    typealias Level = HarmonicArchipelagoLevel
    typealias Snapshot = ArchipelagoSceneSnapshot
    typealias SceneError = HarmonicArchipelagoSceneError
    typealias Entry = ArchipelagoCurriculumEntry
    typealias Settings = ArchipelagoSettings

    /// The scene reason code of every refusal.
    static let reasonCode: String = "r3-g04.scene"
    /// The pinned scene digests of ha-001, ha-021, ha-041, ha-061 and ha-081 at the target setting, tick 0, tier 0
    /// (pinned 2026-12-04 by T-R03G0404-013 after the host runs host-scene and host-scene-2 agreed).
    static let pinnedDigests: [String: String] = [
        "ha-001": "f45639cc6881df36df4a3d322c240a6d111c46893eebce5c1fc60d55ae3ef1ef",
        "ha-021": "a162c6f9a59189c8fe5a024e9eac8688efd5ac2dd9175f65395a4762ece15420",
        "ha-041": "8dd9a6aa177604480149c72f6f6b79f5bb1afd567a5a27dce04ac00bd2fe1298",
        "ha-061": "4a153884575726cceef17bbecb97bce86b00c68ecbb60a65add4039fead4ac89",
        "ha-081": "0cc51fcba8543c5a820f8bd5c08a59fb8ca15f7459b67dfa5f31859ef24485b2",
    ]
    /// The catalog indices of the pinned levels.
    static let pinnedIndices: [Int] = [0, 20, 40, 60, 80]
    /// The comparison tolerance of positions, 1e-9 world units (SC-004).
    static let tolerance: Double = 1e-9
    /// The curriculum unit u: 16,384 grid units per world unit (FR-002).
    static let unit: Int = 16_384
    /// The catalog band of the "band-5" levels (bands are 0 … 4).
    static let lastBand: Int = 4
    /// The rock profile of research D2 (radius, height).
    static let rockProfile: [Vec2] = [Vec2(0, 0), Vec2(0.55, -0.10), Vec2(0.62, -0.30), Vec2(0.35, -0.75),
                                      Vec2(0, -1.05)]
    /// The crown radii of research D2: outer, inner and key.
    static let crownOuter: Double = 0.42
    static let crownInner: Double = 0.30
    static let crownKey: Double = 0.52
    /// The height of the crown's top face above the anchor: 0.08 + 0.08 ÷ 2.
    static let crownTop: Double = 0.12

    // MARK: Shared catalog and sweep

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

    /// What one compiled scene of the sweep showed, without its meshes.
    struct SceneRecord: Sendable {
        /// "<id> <start|target> tier <k>".
        let label: String
        /// The catalog index and band of the level.
        let entryIndex: Int
        let band: Int
        /// The requested tier.
        let tier: Int
        /// The compile error, or nil.
        let failure: String?
        /// The part kinds and indices in order, and the expected ones.
        let kinds: [ArchipelagoPartKind]
        let indices: [Int]
        let expectedKinds: [ArchipelagoPartKind]
        let expectedIndices: [Int]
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
        /// Membrane, crown and bounds mismatches.
        let geometry: [String]
        /// The largest ring-centre deviation from its walkway sample.
        let worst: Double
        /// Whether the snapshot echoes its inputs (fingerprint, settings, tick 0, tier).
        let echoesInputs: Bool
    }

    /// The 800 scenes, compiled once per process (catalog order; start then target; tiers 0 … 3).
    static let sweep: [SceneRecord] = buildSweep()

    /// Compiles the 800 scenes into records, one job per level spread over the cores. Each job uses one
    /// `ArchipelagoSceneCache` for its 8 scenes (`cacheEqualsCompileAndReuses` proves a cache snapshot equals
    /// `compile`); closure is checked once per distinct mesh. Empty when the catalog does not load.
    static func buildSweep() -> [SceneRecord] {
        guard let curriculum = try? loaded.get() else { return [] }
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let entries: [Entry] = curriculum.entries
        let box: RecordBox = RecordBox(count: entries.count * 8)
        DispatchQueue.concurrentPerform(iterations: entries.count) { (index: Int) in
            let entry: Entry = entries[index]
            let level: Level = entry.level
            let fingerprint: String = level.fingerprint
            var cache: ArchipelagoSceneCache = ArchipelagoSceneCache(level: level)
            var checked: Set<String> = []
            let start: Settings = HarmonicArchipelagoPlay.start(of: level)
            let settings: [(String, Settings)] = [("start", start), ("target", entry.target)]
            for (offset, setting) in settings.enumerated() {
                for tier in 0...3 {
                    let label: String = "\(level.id) \(setting.0) tier \(tier)"
                    box.set(index * 8 + offset * 4 + tier,
                            record(entry, fingerprint: fingerprint, settings: setting.1, tier: tier, label: label,
                                   cache: &cache, checked: &checked))
                }
            }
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

    /// The record of one cached compile at tick 0.
    static func record(_ entry: Entry, fingerprint: String, settings: Settings, tier: Int, label: String,
                       cache: inout ArchipelagoSceneCache, checked: inout Set<String>) -> SceneRecord {
        let level: Level = entry.level
        let expected: ([ArchipelagoPartKind], [Int]) = expectedParts(level)
        let snapshot: Snapshot
        do {
            snapshot = try cache.snapshot(settings: settings, tick: 0, tier: tier)
        } catch {
            return SceneRecord(label: label, entryIndex: entry.index, band: entry.band, tier: tier,
                               failure: "\(error)", kinds: [], indices: [], expectedKinds: expected.0,
                               expectedIndices: expected.1, rolesMatch: false, vertexCount: 0, drawCalls: 0,
                               detailTier: -1, meshVertices: 0, openParts: [], geometry: [], worst: 0,
                               echoesInputs: false)
        }
        var kinds: [ArchipelagoPartKind] = []
        var indices: [Int] = []
        var rolesMatch: Bool = true
        var meshVertices: Int = 0
        var openParts: [String] = []
        for part in snapshot.parts {
            kinds.append(part.kind)
            indices.append(part.index)
            if part.role != expectedRole(part.kind) { rolesMatch = false }
            meshVertices += part.mesh.positions.count
            // The compiler refuses any open mesh; the test checks again independently, once per distinct mesh.
            let key: String = meshKey(level, part: part, settings: settings, tick: 0, row: snapshot.detailTier)
            if checked.contains(key) { continue }
            checked.insert(key)
            if let problem = closureProblem(part.mesh) {
                openParts.append("\(part.kind.rawValue) \(part.index): \(problem)")
            }
        }
        var worst: Double = 0
        var geometry: [String] = membraneMismatches(level, snapshot, label: label, worst: &worst)
        geometry += crownMismatches(level, snapshot, label: label)
        if let mismatch = boundsMismatch(snapshot) { geometry.append("\(label) bounds: \(mismatch)") }
        let echoes: Bool = snapshot.levelFingerprint == fingerprint && snapshot.settings == settings
            && snapshot.tick == 0 && snapshot.tier == tier
        return SceneRecord(label: label, entryIndex: entry.index, band: entry.band, tier: tier, failure: nil,
                           kinds: kinds, indices: indices, expectedKinds: expected.0, expectedIndices: expected.1,
                           rolesMatch: rolesMatch, vertexCount: snapshot.vertexCount, drawCalls: snapshot.drawCalls,
                           detailTier: snapshot.detailTier, meshVertices: meshVertices, openParts: openParts,
                           geometry: geometry, worst: worst, echoesInputs: echoes)
    }

    /// The key of a part's mesh as the cache would share it: level parts per row, a crown per (row, island, mode
    /// index, step), a membrane per (row, bridge, both islands' settings, tick).
    static func meshKey(_ level: Level, part: ArchipelagoScenePart, settings: Settings, tick: Int,
                        row: Int) -> String {
        var key: String = "\(part.kind.rawValue) \(part.index) row \(row)"
        switch part.kind {
        case .island:
            if part.index < settings.modes.count && part.index < settings.steps.count {
                key += " \(settings.modes[part.index]) \(settings.steps[part.index])"
            }
        case .membrane:
            if part.index < level.bridges.count {
                let bridge: ArchipelagoBridge = level.bridges[part.index]
                for island in [bridge.from, bridge.to] where island < settings.modes.count {
                    key += " \(settings.modes[island]) \(settings.steps[island])"
                }
            }
            key += " tick \(tick)"
        case .stones, .storm:
            break
        }
        return key
    }

    // MARK: Helpers

    /// A duration in seconds with three decimals.
    static func seconds(_ duration: Duration) -> String {
        let value: Double = Double(duration.components.seconds) + Double(duration.components.attoseconds) / 1e18
        return String(format: "%.3f", value)
    }

    /// The colour role of a part of `kind` (one role per kind).
    static func expectedRole(_ kind: ArchipelagoPartKind) -> ArchipelagoColorRole {
        switch kind {
        case .island: return .island
        case .membrane: return .membrane
        case .stones: return .stone
        case .storm: return .storm
        }
    }

    /// The expected kinds and indices of `level`: N islands, B membranes, one stone part per bridge with stones (its
    /// bridge index, in bridge order) and one storm part (index 0) iff volumes exist.
    static func expectedParts(_ level: Level) -> ([ArchipelagoPartKind], [Int]) {
        var kinds: [ArchipelagoPartKind] = []
        var indices: [Int] = []
        for i in 0..<level.islands.count {
            kinds.append(.island)
            indices.append(i)
        }
        for b in 0..<level.bridges.count {
            kinds.append(.membrane)
            indices.append(b)
        }
        for b in 0..<level.bridges.count {
            var hasStones: Bool = false
            for stone in level.stones where stone.bridge == b { hasStones = true }
            if hasStones {
                kinds.append(.stones)
                indices.append(b)
            }
        }
        if !level.volumes.isEmpty {
            kinds.append(.storm)
            indices.append(0)
        }
        return (kinds, indices)
    }

    /// The kinds and indices of `snapshot`.
    static func actualParts(_ snapshot: Snapshot) -> ([ArchipelagoPartKind], [Int]) {
        var kinds: [ArchipelagoPartKind] = []
        var indices: [Int] = []
        for part in snapshot.parts {
            kinds.append(part.kind)
            indices.append(part.index)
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

    /// The part of `kind` and `index` in `snapshot`, or nil.
    static func part(_ snapshot: Snapshot, _ kind: ArchipelagoPartKind, _ index: Int) -> ArchipelagoScenePart? {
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

    /// The detail row `row` of the table, or row 0 when it is missing.
    static func detail(_ row: Int) -> ArchipelagoSceneDetail {
        let table: [ArchipelagoSceneDetail] = ArchipelagoSceneDetail.table
        return row >= 0 && row < table.count ? table[row] : table[0]
    }

    /// Whether `a` and `b` agree within `tol` in every coordinate.
    static func near(_ a: Vec3, _ b: Vec3, _ tol: Double = HarmonicArchipelagoSceneTests.tolerance) -> Bool {
        abs(a.x - b.x) <= tol && abs(a.y - b.y) <= tol && abs(a.z - b.z) <= tol
    }

    /// The largest coordinate difference of `a` and `b`.
    static func deviation(_ a: Vec3, _ b: Vec3) -> Double {
        max(abs(a.x - b.x), abs(a.y - b.y), abs(a.z - b.z))
    }

    /// The world point of `p` computed here: (x, z, −y) ÷ 16,384 (research D1).
    static func expectedWorld(_ p: GridPoint) -> Vec3 {
        let u: Double = Double(unit)
        return Vec3(Double(p.x) / u, Double(p.z) / u, -Double(p.y) / u)
    }

    /// The world walkway of `bridge` at `settings` and `tick`, consecutive repeats dropped (as the strip does).
    static func walkway(_ level: Level, bridge: Int, settings: Settings, tick: Int) -> [Vec3] {
        let samples: [GridPoint] = HarmonicArchipelagoField.samples(level, bridge: bridge, settings: settings,
                                                                    tick: tick)
        var points: [Vec3] = []
        for sample in samples {
            let p: Vec3 = expectedWorld(sample)
            if let last = points.last, last == p { continue }
            points.append(p)
        }
        return points
    }

    /// The ring centres of a strip of `rings` rings of `sides` sides (+ 1 seam vertex each): the mean of each ring's
    /// first `sides` vertices.
    static func ringCentres(_ positions: [Vec3], rings: Int, sides: Int) -> [Vec3] {
        let stride: Int = sides + 1
        var centres: [Vec3] = []
        for ring in 0..<rings {
            let first: Int = ring * stride
            guard first + sides <= positions.count else { break }
            var sum: Vec3 = Vec3.zero
            for j in 0..<sides { sum = sum + positions[first + j] }
            centres.append(sum * (1 / Double(sides)))
        }
        return centres
    }

    /// The membrane mismatches of `snapshot`: per bridge the vertex count (rings + 2 caps of sides + 1) and every
    /// ring centre against the world walkway sample at the snapshot's settings and tick (within 1e-9).
    static func membraneMismatches(_ level: Level, _ snapshot: Snapshot, label: String,
                                   worst: inout Double) -> [String] {
        let sides: Int = min(max(detail(snapshot.detailTier).stripSides, 4), 256)
        var lines: [String] = []
        for b in 0..<level.bridges.count {
            guard let membrane = part(snapshot, .membrane, b) else {
                lines.append("\(label) membrane \(b): missing")
                continue
            }
            let points: [Vec3] = walkway(level, bridge: b, settings: snapshot.settings, tick: snapshot.tick)
            let positions: [Vec3] = membrane.mesh.positions
            let expectedCount: Int = (points.count + 2) * (sides + 1)
            if positions.count != expectedCount {
                lines.append("\(label) membrane \(b): \(positions.count) vertices, expected \(expectedCount)")
                continue
            }
            let centres: [Vec3] = ringCentres(positions, rings: points.count, sides: sides)
            for k in 0..<min(centres.count, points.count) {
                let d: Double = deviation(centres[k], points[k])
                worst = max(worst, d)
                if d > tolerance {
                    lines.append("\(label) membrane \(b) sample \(k): centre \(centres[k]), sample \(points[k])")
                }
            }
        }
        return lines
    }

    /// The crown mismatches of `snapshot`: per island the vertex count (rock + 6n, n = 2 (m + 2)), the rock's
    /// positions at the anchor, and every top-cap outline vertex of the star (research D2, analyze A1, A2).
    static func crownMismatches(_ level: Level, _ snapshot: Snapshot, label: String) -> [String] {
        let rock: Mesh
        do {
            rock = try Mesh.revolution(profile: rockProfile, segments: detail(snapshot.detailTier).rockSegments)
        } catch {
            return ["\(label): the reference rock does not build: \(error)"]
        }
        var lines: [String] = []
        for i in 0..<level.islands.count {
            guard let island = part(snapshot, .island, i) else {
                lines.append("\(label) island \(i): missing")
                continue
            }
            let shape: ArchipelagoIsland = level.islands[i]
            let modeIndex: Int = snapshot.settings.modes[i]
            let step: Int = snapshot.settings.steps[i]
            let n: Int = 2 * (shape.modes[modeIndex] + 2)
            let positions: [Vec3] = island.mesh.positions
            let rockCount: Int = rock.positions.count
            if positions.count != rockCount + 6 * n {
                lines.append("\(label) island \(i): \(positions.count) vertices, expected \(rockCount) + 6 · \(n)")
                continue
            }
            let anchor: Vec3 = expectedWorld(shape.anchor)
            for k in 0..<rockCount where !near(positions[k], rock.positions[k] + anchor) {
                lines.append("\(label) island \(i): rock vertex \(k) at \(positions[k])")
                break
            }
            let turn: Double = 2 * Double.pi * Double(step) / Double(shape.steps)
            let top: Int = positions.count - 2 * n
            for m in 0..<n {
                var radius: Double = m % 2 == 0 ? crownOuter : crownInner
                if m == 0 && shape.steps > 1 { radius = crownKey }
                let angle: Double = 2 * Double.pi * Double(m) / Double(n) + turn
                let expected: Vec3 = anchor + Vec3(radius * cos(angle), crownTop, -radius * sin(angle))
                if !near(positions[top + m], expected) {
                    lines.append("\(label) island \(i): crown vertex \(m) at \(positions[top + m]), "
                                 + "expected \(expected)")
                    break
                }
            }
        }
        return lines
    }

    /// Why the bounding sphere does not hold every vertex of `snapshot`, or nil.
    static func boundsMismatch(_ snapshot: Snapshot) -> String? {
        let centre: Vec3 = snapshot.boundsCentre
        let radius: Double = snapshot.boundsRadius
        guard centre.x.isFinite, centre.y.isFinite, centre.z.isFinite, radius.isFinite, radius > 0 else {
            return "centre \(centre), radius \(radius)"
        }
        for part in snapshot.parts {
            for p in part.mesh.positions where (p - centre).length > radius * (1 + 1e-12) + tolerance {
                return "\(part.kind.rawValue) \(part.index) vertex \(p) outside radius \(radius)"
            }
        }
        return nil
    }

    /// The refusal of `compile` with these inputs, or nil when it succeeds.
    static func compileRefusal(_ level: Level, settings: Settings, tick: Int, tier: Int) -> SceneError? {
        do {
            _ = try SceneCompiler.compile(level, settings: settings, tick: tick, tier: tier)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of `compile` against an explicit budget, or nil when it succeeds.
    static func budgetRefusal(_ level: Level, settings: Settings, budget: FamilyBudget) -> SceneError? {
        do {
            _ = try SceneCompiler.compile(level, settings: settings, tick: 0, tier: 0, budget: budget)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of a cache snapshot with these inputs, or nil when it succeeds.
    static func cacheRefusal(_ level: Level, settings: Settings, tick: Int, tier: Int) -> SceneError? {
        var cache: ArchipelagoSceneCache = ArchipelagoSceneCache(level: level)
        do {
            _ = try cache.snapshot(settings: settings, tick: tick, tier: tier)
            return nil
        } catch {
            return error
        }
    }

    /// The case name of a refusal: "tier", "tick", "settings", "budget" or "mesh"; "none" for nil.
    static func caseName(_ error: SceneError?) -> String {
        switch error {
        case .tier?: "tier"
        case .tick?: "tick"
        case .settings?: "settings"
        case .budget?: "budget"
        case .mesh?: "mesh"
        case nil: "none"
        }
    }

    // MARK: Hand-built levels (each validates under HarmonicArchipelagoLevel's rules)

    /// The grid point (x, y, z).
    static func point(_ x: Int, _ y: Int, _ z: Int) -> GridPoint {
        GridPoint(x: x, y: y, z: z)
    }

    /// The standing mode n with `amplitude` and `phase`; traps on values outside the `StandingMode` ranges.
    static func mode(_ n: Int, _ amplitude: Int, _ phase: Int) -> StandingMode {
        guard let result = StandingMode(mode: n, amplitude: amplitude, phase: phase) else {
            preconditionFailure("fixture mode \(n), \(amplitude), \(phase) is outside the ranges")
        }
        return result
    }

    /// An island with every field given.
    static func island(_ anchor: GridPoint, amplitude: Int, modes: [Int], startMode: Int = 0, steps: Int,
                       startStep: Int = 0, phase: Int = 0) -> ArchipelagoIsland {
        ArchipelagoIsland(anchor: anchor, amplitude: amplitude, modes: modes, startMode: startMode, steps: steps,
                          startStep: startStep, phase: phase)
    }

    /// An adjustable driver at `anchor`: amplitude 4,096, modes [1, 2], 4 steps.
    static func driver(_ anchor: GridPoint) -> ArchipelagoIsland {
        island(anchor, amplitude: 4_096, modes: [1, 2], steps: 4)
    }

    /// A fixed island at `anchor`: amplitude 2,048, mode 1, one step.
    static func fixed(_ anchor: GridPoint) -> ArchipelagoIsland {
        island(anchor, amplitude: 2_048, modes: [1], steps: 1)
    }

    /// The bridge from `from` to `to` with `segments` segments and the fixed modes `fixed`.
    static func bridge(_ from: Int, _ to: Int, segments: Int = 16,
                       fixed: [StandingMode] = []) -> ArchipelagoBridge {
        ArchipelagoBridge(from: from, to: to, segments: segments, fixed: fixed)
    }

    /// The two-island span of the bare level: a driver at (0, 0, 2u) and a fixed island at (8u, 0, 2u).
    static var spanIslands: [ArchipelagoIsland] {
        [driver(point(0, 0, 2 * unit)), fixed(point(8 * unit, 0, 2 * unit))]
    }

    /// The crown level: island 0 modes [1, 2, 3] with 8 steps (start index 1, step 3), island 1 the fixed mode 5
    /// with one step (no key), island 2 the fixed mode 8 with 4 steps (start step 1); bridges 0 → 1 and 1 → 2.
    static func crownLevel() throws -> Level {
        let islands: [ArchipelagoIsland] = [
            island(point(0, 0, 2 * unit), amplitude: 4_096, modes: [1, 2, 3], startMode: 1, steps: 8, startStep: 3),
            island(point(4 * unit, 0, 2 * unit), amplitude: 2_048, modes: [5], steps: 1),
            island(point(8 * unit, 0, 2 * unit), amplitude: 2_048, modes: [8], steps: 4, startStep: 1),
        ]
        return try Level(id: "ha-edge-crown", islands: islands, bridges: [bridge(0, 1), bridge(1, 2)], budget: 10)
    }

    /// No stones and no volumes: only islands and the membrane.
    static func bareLevel() throws -> Level {
        try Level(id: "ha-edge-bare", islands: spanIslands, bridges: [bridge(0, 1, segments: 8)], budget: 10)
    }

    /// The sphere volume (a = b) of the volume level.
    static let sphereVolume: ArchipelagoVolume = ArchipelagoVolume(a: point(4 * 16_384, 3 * 16_384, 0),
                                                                   b: point(4 * 16_384, 3 * 16_384, 0),
                                                                   radius: 2_048)
    /// The capsule volume (a ≠ b) of the volume level.
    static let capsuleVolume: ArchipelagoVolume = ArchipelagoVolume(a: point(0, -3 * 16_384, 16_384),
                                                                    b: point(8 * 16_384, -3 * 16_384, 16_384),
                                                                    radius: 4_096)

    /// A sphere (a = b) and a capsule (a ≠ b) volume, and two stones on the bridge.
    static func volumeLevel() throws -> Level {
        let stones: [ArchipelagoStone] = [
            ArchipelagoStone(bridge: 0, order: 0, centre: point(2 * unit, 0, 3 * unit), radius: 1_024),
            ArchipelagoStone(bridge: 0, order: 1, centre: point(6 * unit, 0, 3 * unit), radius: 2_048),
        ]
        return try Level(id: "ha-edge-volumes", islands: spanIslands, bridges: [bridge(0, 1)], stones: stones,
                         volumes: [sphereVolume, capsuleVolume], budget: 10)
    }

    /// A one-step island: the fixed island has no key (crown vertex 0 at 0.42).
    static func oneStepLevel() throws -> Level {
        let islands: [ArchipelagoIsland] = [
            island(point(0, 0, 2 * unit), amplitude: 2_048, modes: [2, 4, 6], startMode: 2, steps: 1),
            island(point(6 * unit, 2 * unit, 3 * unit), amplitude: 2_048, modes: [3], steps: 1),
        ]
        return try Level(id: "ha-edge-one-step", islands: islands, bridges: [bridge(0, 1, segments: 32)], budget: 10)
    }

    /// Two anchors at height 0 with the largest amplitude: some setting lifts the walkway far below the anchors.
    static func liftLevel() throws -> Level {
        let islands: [ArchipelagoIsland] = [
            island(point(0, 0, 0), amplitude: 32_768, modes: [1], steps: 4),
            island(point(8 * unit, 0, 0), amplitude: 32_768, modes: [1], steps: 4),
        ]
        return try Level(id: "ha-edge-lift", islands: islands, bridges: [bridge(0, 1, segments: 32)], budget: 10)
    }

    /// The setting of the lift level whose walkway goes lowest, with that lowest sample height (grid units).
    static func lowestSetting(_ level: Level) -> (Settings, Int) {
        var best: Settings = HarmonicArchipelagoPlay.start(of: level)
        var lowest: Int = Int.max
        for s0 in 0..<level.islands[0].steps {
            for s1 in 0..<level.islands[1].steps {
                let settings: Settings = Settings(modes: [0, 0], steps: [s0, s1])
                let samples: [GridPoint] = HarmonicArchipelagoField.samples(level, bridge: 0, settings: settings,
                                                                            tick: 0)
                for sample in samples where sample.z < lowest {
                    lowest = sample.z
                    best = settings
                }
            }
        }
        return (best, lowest)
    }

    /// Bridges 0 → 1 and 2 → 3 cross in plan view at (4u, 0); clearance 0 (the judge's matter, not the scene's).
    static func crossLevel() throws -> Level {
        let islands: [ArchipelagoIsland] = [
            driver(point(0, 0, 2 * unit)), fixed(point(8 * unit, 0, 2 * unit)),
            fixed(point(4 * unit, -4 * unit, 2 * unit)), fixed(point(4 * unit, 4 * unit, 2 * unit)),
        ]
        return try Level(id: "ha-edge-cross", islands: islands, bridges: [bridge(0, 1), bridge(2, 3)], budget: 10)
    }

    /// The largest shape: 8 islands of modes 1 … 8 (start at mode 8, the 10-lobe crown) and 16 steps on a ring of
    /// radius 6u, 8 bridges of 32 segments in a cycle (even bridges with a fixed mode), 3 stones per bridge (24) and
    /// 16 volumes (8 spheres, 8 capsules).
    static func largestLevel() throws -> Level {
        let ring: Double = Double(6 * unit)
        var islands: [ArchipelagoIsland] = []
        var anchors: [GridPoint] = []
        for i in 0..<8 {
            let angle: Double = 2 * Double.pi * Double(i) / 8
            let anchor: GridPoint = point(Int((ring * cos(angle)).rounded()), Int((ring * sin(angle)).rounded()),
                                          2 * unit + 1_024 * i)
            anchors.append(anchor)
            islands.append(island(anchor, amplitude: 8_192, modes: [1, 2, 3, 4, 5, 6, 7, 8], startMode: 7,
                                  steps: 16, startStep: i, phase: 1_000 * i))
        }
        var bridges: [ArchipelagoBridge] = []
        var stones: [ArchipelagoStone] = []
        for b in 0..<8 {
            let fixedModes: [StandingMode] = b % 2 == 0 ? [mode(3, 2_048, 0)] : []
            bridges.append(bridge(b, (b + 1) % 8, segments: 32, fixed: fixedModes))
            let p: GridPoint = anchors[b]
            let q: GridPoint = anchors[(b + 1) % 8]
            for order in 0..<3 {
                let k: Int = order + 1
                let centre: GridPoint = point((p.x * (4 - k) + q.x * k) / 4, (p.y * (4 - k) + q.y * k) / 4,
                                              (p.z * (4 - k) + q.z * k) / 4 + unit)
                stones.append(ArchipelagoStone(bridge: b, order: order, centre: centre, radius: 1_024 + 256 * order))
            }
        }
        var volumes: [ArchipelagoVolume] = []
        for v in 0..<8 {
            let centre: GridPoint = point(0, 0, 4 * unit + 2_048 * v)
            volumes.append(ArchipelagoVolume(a: centre, b: centre, radius: 1_024 + 128 * v))
        }
        for v in 0..<8 {
            let a: GridPoint = point(-10 * unit, -10 * unit + 2 * unit * v, 0)
            let b: GridPoint = point(10 * unit, -10 * unit + 2 * unit * v, 0)
            volumes.append(ArchipelagoVolume(a: a, b: b, radius: 2_048))
        }
        return try Level(id: "ha-edge-largest", islands: islands, bridges: bridges, stones: stones, volumes: volumes,
                         budget: 50)
    }

    /// Two equal stones (same centre and radius, orders 0 and 1) on bridge 0.
    static func duplicateStonesLevel() throws -> Level {
        let centre: GridPoint = point(4 * unit, 0, 3 * unit)
        let stones: [ArchipelagoStone] = [ArchipelagoStone(bridge: 0, order: 0, centre: centre, radius: 1_024),
                                          ArchipelagoStone(bridge: 0, order: 1, centre: centre, radius: 1_024)]
        return try Level(id: "ha-edge-duplicate-stones", islands: spanIslands, bridges: [bridge(0, 1)],
                         stones: stones, budget: 10)
    }

    /// Two equal volumes.
    static func duplicateVolumesLevel() throws -> Level {
        try Level(id: "ha-edge-duplicate-volumes", islands: spanIslands, bridges: [bridge(0, 1)],
                  volumes: [capsuleVolume, capsuleVolume], budget: 10)
    }

    /// The closed edge levels with the setting each is compiled at, in a fixed order.
    static func edgeCases() throws -> [(Level, Settings)] {
        let lift: Level = try liftLevel()
        var cases: [(Level, Settings)] = []
        let levels: [Level] = [try bareLevel(), try volumeLevel(), try oneStepLevel(), try crownLevel(),
                               try crossLevel(), try largestLevel()]
        for level in levels { cases.append((level, HarmonicArchipelagoPlay.start(of: level))) }
        cases.append((lift, lowestSetting(lift).0))
        return cases
    }

    // MARK: T-R03G0404-005 — every level becomes a scene (US1)

    @Test func everyCurriculumLevelCompiles() throws {
        let curriculum: ArchipelagoCurriculum = try Self.catalog()
        #expect(curriculum.entries.count == 100)
        let records: [SceneRecord] = Self.sweep
        #expect(records.count == 800, "100 levels × 2 settings × 4 tiers")
        for record in records {
            #expect(record.failure == nil, "\(record.label): \(record.failure ?? "")")
            if record.failure != nil { continue }
            #expect(record.kinds == record.expectedKinds, "\(record.label): part kinds in order")
            #expect(record.indices == record.expectedIndices, "\(record.label): part indices in order")
            #expect(record.rolesMatch, "\(record.label): colour roles")
            #expect(record.echoesInputs, "\(record.label): the snapshot echoes its inputs")
            #expect(record.detailTier == record.tier, "\(record.label): no step-down on a curriculum level")
        }
        let kinds: [ArchipelagoPartKind] = ArchipelagoPartKind.allCases
        let expectedKinds: [ArchipelagoPartKind] = [.island, .membrane, .stones, .storm]
        #expect(kinds == expectedKinds)
    }

    @Test func membranesPassEveryWalkwaySample() throws {
        let curriculum: ArchipelagoCurriculum = try Self.catalog()
        var mismatches: [String] = []
        var worst: Double = 0
        for record in Self.sweep {
            mismatches += record.geometry
            worst = max(worst, record.worst)
        }
        // Ticks 1 … 6 of the band-5 levels (catalog band 4): a membrane changes between ticks exactly when its
        // walkway samples do.
        var lastBandLevels: Int = 0
        var changedMembranes: Int = 0
        for entry in curriculum.entries where entry.band == Self.lastBand {
            lastBandLevels += 1
            let level: Level = entry.level
            var cache: ArchipelagoSceneCache = ArchipelagoSceneCache(level: level)
            let settings: [(String, Settings)] = [("start", HarmonicArchipelagoPlay.start(of: level)),
                                                  ("target", entry.target)]
            for setting in settings {
                var previous: Snapshot = try cache.snapshot(settings: setting.1, tick: 0, tier: 0)
                for tick in 1..<HarmonicArchipelagoLevel.hold {
                    let label: String = "\(level.id) \(setting.0) tick \(tick)"
                    let snapshot: Snapshot = try cache.snapshot(settings: setting.1, tick: tick, tier: 0)
                    #expect(snapshot.tick == tick, "\(label): the snapshot echoes its tick")
                    mismatches += Self.membraneMismatches(level, snapshot, label: label, worst: &worst)
                    for b in 0..<level.bridges.count {
                        let now: [GridPoint] = HarmonicArchipelagoField.samples(level, bridge: b,
                                                                                settings: setting.1, tick: tick)
                        let before: [GridPoint] = HarmonicArchipelagoField.samples(level, bridge: b,
                                                                                   settings: setting.1,
                                                                                   tick: tick - 1)
                        let meshNow: Mesh? = Self.part(snapshot, .membrane, b)?.mesh
                        let meshBefore: Mesh? = Self.part(previous, .membrane, b)?.mesh
                        if now == before {
                            #expect(meshNow == meshBefore, "\(label) membrane \(b): unchanged samples, same mesh")
                        } else {
                            #expect(meshNow != meshBefore, "\(label) membrane \(b): moved samples, new mesh")
                            changedMembranes += 1
                        }
                    }
                    previous = snapshot
                }
            }
        }
        #expect(lastBandLevels == 20, "20 band-5 levels")
        #expect(changedMembranes > 0, "the band-5 drift moves some membrane between ticks")
        #expect(mismatches.isEmpty, "\(mismatches.count): \(mismatches.prefix(5))")
        print("PROBE membrane-max-deviation \(worst) tick-changes \(changedMembranes)")
    }

    @Test func worldMappingIsExact() {
        let u: Int = Self.unit
        #expect(SceneCompiler.unit == 16_384)
        #expect(SceneCompiler.world(Self.point(4 * u, 0, 0)) == Vec3(4, 0, 0))
        #expect(SceneCompiler.world(Self.point(0, 0, u)) == Vec3(0, 1, 0))
        #expect(SceneCompiler.world(Self.point(0, u, 0)) == Vec3(0, 0, -1))
        let odd: GridPoint = Self.point(3, -5, 7)
        #expect(SceneCompiler.world(odd) == Self.expectedWorld(odd), "division by a power of two is exact")
        let far: GridPoint = Self.point(-1_000_000, 1_000_000, -999_999)
        #expect(SceneCompiler.world(far) == Self.expectedWorld(far))
    }

    @Test func crownShowsModeAndStep() throws {
        let level: Level = try Self.crownLevel()
        let start: Settings = HarmonicArchipelagoPlay.start(of: level)
        var cache: ArchipelagoSceneCache = ArchipelagoSceneCache(level: level)
        let base: Snapshot = try cache.snapshot(settings: start, tick: 0, tier: 0)
        var mismatches: [String] = Self.crownMismatches(level, base, label: "start")
        var worst: Double = 0
        // The lobe counts: modes 2, 5 and 8 at the start give 8, 14 and 20 outline vertices.
        let lobes: [Int] = [8, 14, 20]
        for i in 0..<3 {
            let count: Int = Self.part(base, .island, i)?.mesh.positions.count ?? 0
            let rock: Mesh = try Mesh.revolution(profile: Self.rockProfile,
                                                 segments: ArchipelagoSceneDetail.table[0].rockSegments)
            #expect(count == rock.positions.count + 6 * lobes[i], "island \(i): a crown of \(lobes[i]) vertices")
        }
        // Island 1 has one step: no key, vertex 0 at 0.42 (checked by crownMismatches); islands 0 and 2 have keys.
        var changes: [(String, Settings, Int)] = []
        var stepped: Settings = start
        stepped.steps[0] = (start.steps[0] + 1) % level.islands[0].steps
        changes.append(("island 0 step + 1", stepped, 0))
        var moded: Settings = start
        moded.modes[0] = 2
        changes.append(("island 0 mode index 2", moded, 0))
        var far: Settings = start
        far.steps[2] = (start.steps[2] + 1) % level.islands[2].steps
        changes.append(("island 2 step + 1", far, 2))
        for (label, settings, island) in changes {
            let changed: Snapshot = try cache.snapshot(settings: settings, tick: 0, tier: 0)
            mismatches += Self.crownMismatches(level, changed, label: label)
            mismatches += Self.membraneMismatches(level, changed, label: label, worst: &worst)
            #expect(Self.partKeys(changed) == Self.partKeys(base), "\(label): same parts")
            let touching: [Int] = level.bridges(touching: island)
            for index in 0..<min(base.parts.count, changed.parts.count) {
                let old: ArchipelagoScenePart = base.parts[index]
                let new: ArchipelagoScenePart = changed.parts[index]
                let name: String = "\(label): \(old.kind.rawValue) \(old.index)"
                if old.kind == .island && old.index == island {
                    #expect(old.mesh != new.mesh, "\(name) changes")
                } else if old.kind == .membrane && touching.contains(old.index) {
                    let before: [GridPoint] = HarmonicArchipelagoField.samples(level, bridge: old.index,
                                                                               settings: start, tick: 0)
                    let after: [GridPoint] = HarmonicArchipelagoField.samples(level, bridge: old.index,
                                                                              settings: settings, tick: 0)
                    #expect((old.mesh == new.mesh) == (before == after), "\(name) follows its samples")
                } else {
                    #expect(old.mesh == new.mesh, "\(name) is unchanged")
                }
            }
            #expect(changed.digest != base.digest, "\(label): the digest changes")
        }
        // The mode change gives island 0 the mode-3 crown of 10 outline vertices.
        let moded3: Snapshot = try cache.snapshot(settings: moded, tick: 0, tier: 0)
        let rock: Mesh = try Mesh.revolution(profile: Self.rockProfile,
                                             segments: ArchipelagoSceneDetail.table[0].rockSegments)
        #expect(Self.part(moded3, .island, 0)?.mesh.positions.count == rock.positions.count + 6 * 10)
        #expect(mismatches.isEmpty, "\(mismatches.count): \(mismatches.prefix(5))")
    }

    // MARK: T-R03G0404-007 — bounded geometry on every tier (US2)

    @Test func everySceneFitsItsTier() throws {
        // The detail rows of research D3: (tier, rock segments, strip sides, sphere and capsule arc steps).
        let rows: [[Int]] = [[0, 32, 12, 6], [1, 24, 10, 5], [2, 20, 8, 4], [3, 16, 6, 3]]
        #expect(ArchipelagoSceneDetail.table.count == 4)
        for (index, row) in rows.enumerated() where index < ArchipelagoSceneDetail.table.count {
            let detail: ArchipelagoSceneDetail = ArchipelagoSceneDetail.table[index]
            let actual: [Int] = [detail.tier, detail.rockSegments, detail.stripSides, detail.solidSegments]
            #expect(actual == row, "detail row \(index) (research D3)")
        }
        var budgets: [FamilyBudget] = []
        for tier in 0...3 { budgets.append(try FamilyBudget.round3(.waveMathematics, tier: tier)) }
        let records: [SceneRecord] = Self.sweep
        #expect(records.count == 800)
        for record in records where record.failure == nil {
            let budget: FamilyBudget = budgets[record.tier]
            #expect(record.vertexCount <= budget.maxVertices, "\(record.label): \(record.vertexCount) vertices")
            #expect(record.drawCalls <= budget.maxDrawCalls, "\(record.label): \(record.drawCalls) draw calls")
            #expect(record.drawCalls == record.kinds.count, "\(record.label): one draw call per part")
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
        print("PROBE tier3-ratio \(String(format: "%.3f", largestRatio))")
    }

    @Test func overBudgetStepsDown() throws {
        let entry: Entry = try Self.catalog().entries[0]
        let full: Snapshot = try SceneCompiler.compile(entry.level, settings: entry.target, tick: 0, tier: 0)
        #expect(full.detailTier == 0)
        let standard: FamilyBudget = try FamilyBudget.round3(.waveMathematics, tier: 0)
        let tight: FamilyBudget = try FamilyBudget(family: .waveMathematics, tier: 0,
                                                   maxInstances: standard.maxInstances,
                                                   maxDrawCalls: standard.maxDrawCalls,
                                                   maxVertices: full.vertexCount - 1)
        let stepped: Snapshot = try SceneCompiler.compile(entry.level, settings: entry.target, tick: 0, tier: 0,
                                                          budget: tight)
        #expect(stepped.tier == 0)
        #expect(stepped.detailTier == 1, "one vertex over the budget steps down one detail row")
        #expect(stepped.vertexCount <= tight.maxVertices)
        #expect(stepped.vertexCount < full.vertexCount)
        #expect(Self.partKeys(stepped) == Self.partKeys(full), "no part is dropped")
        #expect(stepped.digest != full.digest, "the detail tier is part of the digest")
        var worst: Double = 0
        let lines: [String] = Self.membraneMismatches(entry.level, stepped, label: "stepped", worst: &worst)
        #expect(lines.isEmpty, "the walkway samples are never reduced: \(lines.prefix(3))")
        let tier1: Snapshot = try SceneCompiler.compile(entry.level, settings: entry.target, tick: 0, tier: 1)
        #expect(stepped.vertexCount == tier1.vertexCount, "detail row 1 has tier 1's vertex count")
        #expect(stepped.parts == tier1.parts, "detail row 1 gives tier 1's meshes")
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

    // MARK: T-R03G0404-009 — well-formed meshes (US3)

    @Test func everyPartIsClosed() {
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
        var open: [String] = []
        var mismatches: [String] = []
        var worst: Double = 0
        var largestTier3: Int = 0
        for (level, settings) in try Self.edgeCases() {
            var cache: ArchipelagoSceneCache = ArchipelagoSceneCache(level: level)
            let expected: ([ArchipelagoPartKind], [Int]) = Self.expectedParts(level)
            for tier in 0...3 {
                let label: String = "\(level.id) tier \(tier)"
                let snapshot: Snapshot = try cache.snapshot(settings: settings, tick: 0, tier: tier)
                let actual: ([ArchipelagoPartKind], [Int]) = Self.actualParts(snapshot)
                #expect(actual.0 == expected.0 && actual.1 == expected.1, "\(label): parts")
                let budget: FamilyBudget = try FamilyBudget.round3(.waveMathematics, tier: tier)
                #expect(snapshot.vertexCount <= budget.maxVertices, "\(label): \(snapshot.vertexCount) vertices")
                #expect(snapshot.drawCalls == snapshot.parts.count, "\(label): one draw call per part")
                #expect(snapshot.detailTier == tier, "\(label): fits its own detail row")
                open += Self.openParts(snapshot, label: label)
                mismatches += Self.membraneMismatches(level, snapshot, label: label, worst: &worst)
                mismatches += Self.crownMismatches(level, snapshot, label: label)
                if let mismatch = Self.boundsMismatch(snapshot) { mismatches.append("\(label) bounds: \(mismatch)") }
                if level.id == "ha-edge-largest" && tier == 3 { largestTier3 = snapshot.vertexCount }
            }
        }
        #expect(open.isEmpty, "\(open.prefix(5))")
        #expect(mismatches.isEmpty, "\(mismatches.count): \(mismatches.prefix(5))")
        // No stones and no volumes: no stone or storm part.
        let bare: Level = try Self.bareLevel()
        let alone: Snapshot = try SceneCompiler.compile(bare, settings: HarmonicArchipelagoPlay.start(of: bare),
                                                        tick: 0, tier: 0)
        #expect(Self.partKeys(alone) == ["island 0", "island 1", "membrane 0"])
        // a = b is a sphere, a ≠ b a capsule, merged in volume order.
        let volumes: Level = try Self.volumeLevel()
        let stormy: Snapshot = try SceneCompiler.compile(volumes, settings: HarmonicArchipelagoPlay.start(of: volumes),
                                                         tick: 0, tier: 0)
        let segments: Int = ArchipelagoSceneDetail.table[0].solidSegments
        let u: Double = Double(Self.unit)
        let sphere: Mesh = try Mesh.sphere(centre: Self.expectedWorld(Self.sphereVolume.a),
                                           radius: Double(Self.sphereVolume.radius) / u, segments: segments)
        let capsule: Mesh = try Mesh.capsule(from: Self.expectedWorld(Self.capsuleVolume.a),
                                             to: Self.expectedWorld(Self.capsuleVolume.b),
                                             radius: Double(Self.capsuleVolume.radius) / u, segments: segments)
        let storm: Mesh? = Self.part(stormy, .storm, 0)?.mesh
        #expect(storm?.positions.count == sphere.positions.count + capsule.positions.count,
                "one sphere and one capsule")
        #expect(sphere.positions.count != capsule.positions.count, "a capsule is not a sphere")
        if let storm, storm.positions.count == sphere.positions.count + capsule.positions.count {
            var far: Int = 0
            for k in 0..<sphere.positions.count where !Self.near(storm.positions[k], sphere.positions[k]) { far += 1 }
            #expect(far == 0, "the a = b volume is the sphere at a")
        }
        #expect(Self.part(stormy, .stones, 0) != nil, "the stones of bridge 0 are one part")
        // A large negative lift: the walkway dips more than one unit below the anchors and the bounds hold it.
        let lift: Level = try Self.liftLevel()
        let lowest: (Settings, Int) = Self.lowestSetting(lift)
        #expect(lowest.1 < -Self.unit, "the lowest sample \(lowest.1) is more than u below the anchors")
        let dipped: Snapshot = try SceneCompiler.compile(lift, settings: lowest.0, tick: 0, tier: 0)
        let low: Vec3 = Self.expectedWorld(Self.point(0, 0, lowest.1))
        #expect(dipped.boundsCentre.y - dipped.boundsRadius <= low.y + Self.tolerance, "the bounds reach the dip")
        // Crossing bridges: both membranes are drawn.
        let cross: Level = try Self.crossLevel()
        let crossed: Snapshot = try SceneCompiler.compile(cross, settings: HarmonicArchipelagoPlay.start(of: cross),
                                                          tick: 0, tier: 0)
        #expect(Self.part(crossed, .membrane, 0) != nil && Self.part(crossed, .membrane, 1) != nil)
        // The largest shape fits tier 3's budget at its own row.
        let largest: Level = try Self.largestLevel()
        #expect(largest.islands.count == 8 && largest.bridges.count == 8 && largest.stones.count == 24
                && largest.volumes.count == 16)
        #expect(Self.expectedParts(largest).0.count == 25, "8 islands, 8 membranes, 8 stone parts, 1 storm")
        let tier3: FamilyBudget = try FamilyBudget.round3(.waveMathematics, tier: 3)
        #expect(largestTier3 > 0 && largestTier3 <= tier3.maxVertices, "\(largestTier3) vertices at tier 3")
        // A repeated stone or volume of one part is drawn once (implement-log I5): the part equals the one of the level
        // without the repeat.
        let twinStones: Level = try Self.duplicateStonesLevel()
        let oneStone: Level = try Level(id: "ha-edge-one-stone", islands: twinStones.islands,
                                        bridges: twinStones.bridges, stones: [twinStones.stones[0]], budget: 10)
        let twinScene = try HarmonicArchipelagoSceneCompiler.compile(
            twinStones, settings: HarmonicArchipelagoPlay.start(of: twinStones), tick: 0, tier: 0)
        let oneScene = try HarmonicArchipelagoSceneCompiler.compile(
            oneStone, settings: HarmonicArchipelagoPlay.start(of: oneStone), tick: 0, tier: 0)
        #expect(twinScene.parts.last?.kind == .stones && twinScene.parts.last == oneScene.parts.last)
        let twinVolumes: Level = try Self.duplicateVolumesLevel()
        let oneVolume: Level = try Level(id: "ha-edge-one-volume", islands: twinVolumes.islands,
                                         bridges: twinVolumes.bridges, volumes: [twinVolumes.volumes[0]], budget: 10)
        let twinStorm = try HarmonicArchipelagoSceneCompiler.compile(
            twinVolumes, settings: HarmonicArchipelagoPlay.start(of: twinVolumes), tick: 0, tier: 0)
        let oneStorm = try HarmonicArchipelagoSceneCompiler.compile(
            oneVolume, settings: HarmonicArchipelagoPlay.start(of: oneVolume), tick: 0, tier: 0)
        #expect(twinStorm.parts.last?.kind == .storm && twinStorm.parts.last == oneStorm.parts.last)
        print("PROBE scene-largest-shape-vertices tier3 \(largestTier3) lift \(lowest.1)")
    }

    // MARK: T-R03G0404-011 — the same scene everywhere, separate from the truth (US4)

    @Test func digestsArePinned() throws {
        let curriculum: ArchipelagoCurriculum = try Self.catalog()
        var seen: Set<String> = []
        for index in Self.pinnedIndices {
            let entry: Entry = curriculum.entries[index]
            let id: String = entry.level.id
            #expect(id == String(format: "ha-%03d", index + 1))
            let snapshot: Snapshot = try SceneCompiler.compile(entry.level, settings: entry.target, tick: 0, tier: 0)
            let again: Snapshot = try SceneCompiler.compile(entry.level, settings: entry.target, tick: 0, tier: 0)
            print("PROBE scene-digest \(id) \(snapshot.digest)")
            #expect(snapshot.digest.count == 64)
            #expect(snapshot == again, "\(id): compiling twice gives an equal snapshot")
            #expect(snapshot.digest == again.digest)
            seen.insert(snapshot.digest)
            let pinned: String = Self.pinnedDigests[id] ?? "RECORD"
            if pinned != "RECORD" {
                #expect(snapshot.digest == pinned, "\(id): pinned scene digest")
            }
        }
        #expect(seen.count == Self.pinnedIndices.count, "distinct digests")
    }

    @Test func replayGivesOneDigestPerStep() throws {
        let entry: Entry = try Self.catalog().entries[20]
        #expect(entry.level.id == "ha-021")
        let puzzle: HarmonicArchipelagoPuzzle = HarmonicArchipelagoPuzzle(level: entry.level)
        var passes: [[String]] = []
        for _ in 0..<2 {
            var state: Settings = HarmonicArchipelagoPlay.start(of: entry.level)
            var digests: [String] = []
            for tune in entry.tunes {
                guard let next = puzzle.apply(tune, to: state) else {
                    Issue.record("ha-021 tune \(tune) refused")
                    break
                }
                state = next
                let snapshot: Snapshot = try SceneCompiler.compile(entry.level, settings: state, tick: 0, tier: 0)
                digests.append(snapshot.digest)
            }
            #expect(state == entry.target, "ha-021's tunes reach its target")
            passes.append(digests)
        }
        #expect(passes[0].count == entry.tunes.count, "one digest per step")
        #expect(passes[0] == passes[1], "the replay gives the same digest list twice")
        print("PROBE scene-replay-steps \(passes[0].count)")
    }

    @Test func compilingLeavesThePlayStateUnchanged() throws {
        let entry: Entry = try Self.catalog().entries[0]
        var play: HarmonicArchipelagoPlay = HarmonicArchipelagoPlay(level: entry.level)
        if let tune = entry.tunes.first {
            if tune.phase {
                _ = play.apply(.tunePhase(island: tune.island, by: tune.by, tick: 0))
            } else {
                _ = play.apply(.tuneMode(island: tune.island, by: tune.by, tick: 0))
            }
        }
        let before: HarmonicArchipelagoState = play.state
        let fingerprint: String = play.fingerprint
        let levelFingerprint: String = play.level.fingerprint
        for tier in 0...3 {
            _ = try SceneCompiler.compile(play.level, settings: play.settings, tick: 0, tier: tier)
        }
        for tick in 1..<HarmonicArchipelagoLevel.hold {
            _ = try SceneCompiler.compile(play.level, settings: play.settings, tick: tick, tier: 0)
        }
        var cache: ArchipelagoSceneCache = ArchipelagoSceneCache(level: play.level)
        _ = try cache.snapshot(settings: play.settings, tick: 0, tier: 0)
        _ = try cache.snapshot(settings: entry.target, tick: 3, tier: 0)
        #expect(play.state == before, "the state is unchanged")
        #expect(play.fingerprint == fingerprint, "the state fingerprint is unchanged")
        #expect(play.level == entry.level, "the level is unchanged")
        #expect(play.level.fingerprint == levelFingerprint, "the level fingerprint is unchanged")
    }

    @Test func cacheEqualsCompileAndReuses() throws {
        let curriculum: ArchipelagoCurriculum = try Self.catalog()
        // ha-021, or the first later level with an island of at least 4 phase steps (3 fresh steps).
        var chosen: (Entry, Int)? = nil
        for entry in curriculum.entries where entry.index >= 20 {
            for island in 0..<entry.level.islands.count where entry.level.islands[island].steps >= 4 {
                chosen = (entry, island)
                break
            }
            if chosen != nil { break }
        }
        guard let pick = chosen else {
            Issue.record("no curriculum level has an island of 4 or more steps")
            return
        }
        let entry: Entry = pick.0
        let island: Int = pick.1
        let level: Level = entry.level
        let islandCount: Int = level.islands.count
        let bridgeCount: Int = level.bridges.count
        let touching: Int = level.bridges(touching: island).count
        let start: Settings = HarmonicArchipelagoPlay.start(of: level)
        var cache: ArchipelagoSceneCache = ArchipelagoSceneCache(level: level)
        var settings: Settings = start
        let first: Snapshot = try cache.snapshot(settings: settings, tick: 0, tier: 0)
        let compiledFirst: Snapshot = try SceneCompiler.compile(level, settings: settings, tick: 0, tier: 0)
        #expect(first == compiledFirst, "the cache equals compile")
        #expect(cache.levelBuilds == 1, "one level build for row 0")
        #expect(cache.crownBuilds == islandCount, "one crown per island")
        #expect(cache.membraneBuilds == bridgeCount, "one membrane per bridge")
        let again: Snapshot = try cache.snapshot(settings: settings, tick: 0, tier: 0)
        #expect(again == first)
        #expect(cache.levelBuilds == 1 && cache.crownBuilds == islandCount && cache.membraneBuilds == bridgeCount,
                "a repeat builds nothing")
        let steps: Int = level.islands[island].steps
        for change in 1...3 {
            settings.steps[island] = (start.steps[island] + change) % steps
            let cached: Snapshot = try cache.snapshot(settings: settings, tick: 0, tier: 0)
            let compiled: Snapshot = try SceneCompiler.compile(level, settings: settings, tick: 0, tier: 0)
            #expect(cached == compiled, "change \(change): the cache equals compile")
            #expect(cached.digest == compiled.digest)
            #expect(cache.levelBuilds == 1, "change \(change): the level parts are reused")
            #expect(cache.crownBuilds == islandCount + change, "change \(change): one crown rebuilt")
            #expect(cache.membraneBuilds == bridgeCount + change * touching,
                    "change \(change): only the membranes of the island's bridges")
        }
        // A tick change rebuilds only the membranes.
        let crowns: Int = cache.crownBuilds
        let membranes: Int = cache.membraneBuilds
        let ticked: Snapshot = try cache.snapshot(settings: settings, tick: 1, tier: 0)
        let compiledTick: Snapshot = try SceneCompiler.compile(level, settings: settings, tick: 1, tier: 0)
        #expect(ticked == compiledTick, "tick 1: the cache equals compile")
        #expect(cache.levelBuilds == 1 && cache.crownBuilds == crowns, "tick 1: no level part or crown rebuilt")
        #expect(cache.membraneBuilds == membranes + bridgeCount, "tick 1: every membrane rebuilt once")
        // Back to the start setting at tick 0: everything is cached already.
        let back: Snapshot = try cache.snapshot(settings: start, tick: 0, tier: 0)
        #expect(back == first, "back at the start setting")
        #expect(cache.crownBuilds == crowns && cache.membraneBuilds == membranes + bridgeCount,
                "a setting seen before is not rebuilt")
        // Each further row builds its level parts once.
        for tier in 1...3 {
            let cached: Snapshot = try cache.snapshot(settings: entry.target, tick: 0, tier: tier)
            let compiled: Snapshot = try SceneCompiler.compile(level, settings: entry.target, tick: 0, tier: tier)
            #expect(cached == compiled, "tier \(tier): the cache equals compile")
            #expect(cache.levelBuilds == 1 + tier, "tier \(tier): one level build per row")
        }
        print("PROBE scene-cache \(level.id) island \(island) levelBuilds \(cache.levelBuilds) "
              + "crownBuilds \(cache.crownBuilds) membraneBuilds \(cache.membraneBuilds)")
    }

    @Test func refusals() throws {
        let entry: Entry = try Self.catalog().entries[0]
        let level: Level = entry.level
        let good: Settings = entry.target
        var tooFew: Settings = good
        tooFew.modes.removeLast()
        tooFew.steps.removeLast()
        var tooFewSteps: Settings = good
        tooFewSteps.steps.removeLast()
        var tooMany: Settings = good
        tooMany.modes.append(0)
        tooMany.steps.append(0)
        var past: Settings = good
        past.modes[0] = level.islands[0].modes.count
        var negativeMode: Settings = good
        negativeMode.modes[0] = -1
        var negative: Settings = good
        negative.steps[0] = -1
        var stepPast: Settings = good
        stepPast.steps[0] = level.islands[0].steps
        struct Case {
            let label: String
            let settings: Settings
            let tick: Int
            let tier: Int
            let expected: HarmonicArchipelagoSceneError?
        }
        let cases: [Case] = [
            Case(label: "tier -1", settings: good, tick: 0, tier: -1, expected: .tier(-1)),
            Case(label: "tier 4", settings: good, tick: 0, tier: 4, expected: .tier(4)),
            Case(label: "tick 7", settings: good, tick: 7, tier: 0, expected: .tick(7)),
            Case(label: "tick -1", settings: good, tick: -1, tier: 0, expected: .tick(-1)),
            Case(label: "too few settings", settings: tooFew, tick: 0, tier: 0, expected: nil),
            Case(label: "too few steps", settings: tooFewSteps, tick: 0, tier: 0, expected: nil),
            Case(label: "too many settings", settings: tooMany, tick: 0, tier: 0, expected: nil),
            Case(label: "mode index past its list", settings: past, tick: 0, tier: 0, expected: nil),
            Case(label: "negative mode index", settings: negativeMode, tick: 0, tier: 0, expected: nil),
            Case(label: "negative step", settings: negative, tick: 0, tier: 0, expected: nil),
            Case(label: "step past its ring", settings: stepPast, tick: 0, tier: 0, expected: nil),
            Case(label: "tier before tick", settings: good, tick: 7, tier: 4, expected: .tier(4)),
            Case(label: "tick before settings", settings: tooFew, tick: 7, tier: 0, expected: .tick(7)),
        ]
        for check in cases {
            let refusal: SceneError? = Self.compileRefusal(level, settings: check.settings, tick: check.tick,
                                                           tier: check.tier)
            let cached: SceneError? = Self.cacheRefusal(level, settings: check.settings, tick: check.tick,
                                                        tier: check.tier)
            #expect(refusal != nil, "\(level.id) \(check.label): refused")
            #expect(refusal?.reasonCode == Self.reasonCode, "\(check.label): reason code")
            #expect(Self.caseName(cached) == Self.caseName(refusal), "\(check.label): the cache refuses the same way")
            #expect(cached?.reasonCode == Self.reasonCode, "\(check.label): cache reason code")
            if let expected = check.expected {
                #expect(refusal == expected, "\(check.label): \(String(describing: refusal))")
            } else {
                #expect(Self.caseName(refusal) == "settings", "\(check.label): got \(String(describing: refusal))")
            }
        }
        #expect(cases.count >= 5)
    }

    @Test func probeCompileTimeOfTheLargestLevel() throws {
        let curriculum: ArchipelagoCurriculum = try Self.catalog()
        var largestIndex: Int = 0
        var largestVertices: Int = -1
        for record in Self.sweep where record.tier == 0 && record.failure == nil {
            if record.vertexCount > largestVertices {
                largestVertices = record.vertexCount
                largestIndex = record.entryIndex
            }
        }
        let entry: Entry = curriculum.entries[largestIndex]
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let snapshot: Snapshot = try SceneCompiler.compile(entry.level, settings: entry.target, tick: 0, tier: 0)
        let elapsed: Duration = clock.now - started
        let milliseconds: Double = (Double(elapsed.components.seconds)
            + Double(elapsed.components.attoseconds) / 1e18) * 1_000
        print("PROBE scene-compile-ms \(entry.level.id) \(String(format: "%.3f", milliseconds)) "
              + "vertices \(snapshot.vertexCount)")
        #expect(snapshot.parts.count == Self.expectedParts(entry.level).0.count)
    }
}
