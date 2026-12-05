// GradientLocksmithSceneTests — feature R03-G06-04 T-R03G0604-005, 007, 009 and 011 (agent C) (FR-R03G0604-001 …
// 010, 012; SC-R03G0604-001 … 005, 007, 008; spec US1 … US4 and edge cases; research D1 … D9, D12;
// contracts/scene.md). The 100 curriculum levels are loaded once (`LockCurriculum.load()`), and the 800 scenes
// (100 levels × start and target offsets × tiers 0 … 3) are compiled once per process, in parallel, one
// `LockSceneCache` per level (research D9), into a shared static of compact records (part keys, roles, totals, the
// counted blocks, teeth, handles, belts and pegs, closure problems and the mismatch lists of every check) that the
// count, mapping, shape, belt, peg, record, budget, closure and timing tests reuse.
//
// Checked independently of the compiler (research D1 … D5), from the vertex positions alone, since a wheel part is a
// merged mesh: wheel w spans radii a = 0.50 + 0.60 w … a + 0.50; spoke p of S lies at θ = 2π p ÷ S clockwise from
// −z (x = r sin θ, z = −r cos θ). A block vertex lies at radius a or a + 0.50, at height 0 or the kind's height
// (fixed 0.10, free 0.18, geared 0.14), within 0.45 · 2π ÷ S of a spoke; every spoke gets exactly 12 (n + 1) block
// vertices (an annular outline of 2 (n + 1) points extruded: 6 per point) whose centroid lies on the spoke's ray at
// height h ÷ 2 within 1e-9, its angular extremes exactly ± 0.45 of a sector. A tooth vertex (geared) lies at radius
// a + 0.38 or a + 0.48, height 0.14 or 0.20, within 0.15 of a sector of its spoke, 24 per spoke. A handle vertex (free)
// lies 0.10 from (a + 0.25 at the spoke of the wheel's offset, y 0.28), as many as `Mesh.sphere` lays out. A belt of
// the k-th geared wheel lies within 0.035 of its two bars at θ = π/4 + k π/2 from the driver's mid radius to its own,
// ±0.08 across: sign +1 both at y 0.48, sign −1 one from +0.08 to −0.08 at 0.48 and one from −0.08 to +0.08 at 0.60.
// The pins part is the peg revolution translated to each pin's seam radius 1.05 + 0.60 s and spoke angle, in level
// order; the hub is `Mesh.sphere` r 0.30 at (0, 0.30, 0). Records equal `GradientLocksmithLock.shown` and `judge`.
// Budgets: every scene fits `FamilyBudget.round3(.chromaticLogic, tier:)`, tier 3 strictly below tier 0 with the same
// counts (`PROBE tier3-ratio`); a budget one vertex below the tier-0 count steps down one row; 100 vertices are
// refused with `.budget`. Every part validates closed, also on hand-built edge levels. Five digests are pinned
// ("RECORD" until two host runs agree; then the test only prints `PROBE scene-digest <id> <hex>`) and recomputed
// here per research D7; gl-021's witness gives the same digest list twice; compiling leaves the play fingerprint
// unchanged; the cache equals `compile` and rebuilds per research D9; refusals carry "r3-g06.scene" in the order of
// research D8; `PROBE scene-compile-ms` for gl-082 (printed only, never asserted).
//
// Explicit types, plain loops, no time assertion, no closure literals in arrays.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreScenes
import GradientLocksmithCore
@testable import GradientLocksmithScene

/// The scene compiler tests of Gradient Locksmith (R03-G06-04): counts, world mapping, turns, kind shapes, belts,
/// pegs, records, tier budgets, closure, edge levels, pinned digests, the cache and the refusals.
@Suite struct GradientLocksmithSceneTests {
    typealias SceneCompiler = GradientLocksmithSceneCompiler
    typealias Level = GradientLocksmithLevel
    typealias Snapshot = LockSceneSnapshot
    typealias SceneError = GradientLocksmithSceneError
    typealias Entry = LockCurriculumEntry
    typealias Lock = GradientLocksmithLock
    typealias Puzzle = GradientLocksmithPuzzle

    /// The scene reason code of every refusal.
    static let reasonCode: String = "r3-g06.scene"
    /// The pinned scene digests of gl-001, gl-021, gl-041, gl-061 and gl-081 at the target offsets, tier 0
    /// (pinned by T-R03G0604-013 after three host runs agreed).
    static let pinnedDigests: [String: String] = [
        "gl-001": "2137b1495e3e8c47c91e97d8c1930f31d5d866d257036ef235049eabeb75994e",
        "gl-021": "bdaa7a06ec4c15bc45a850077b9ee2d57f25a7cdead4fe902b9fede18fc52226",
        "gl-041": "4d406559a830aecfa3e13b5dbb2b3b99b447eaaf45596a28f026079d766259b4",
        "gl-061": "ce0e7dcd07f2af81790efc15dae39ae686020f15b1e423425bc6735b17ca00f2",
        "gl-081": "11699ab639a919723ea462bd59331e033300469c16b8ebb93b198367c503607e",
    ]
    /// The catalog indices of the pinned levels.
    static let pinnedIndices: [Int] = [0, 20, 40, 60, 80]
    /// The catalog index of gl-082, the largest curriculum lock (6 wheels × 12 sectors).
    static let largestIndex: Int = 81
    /// The comparison tolerance of positions, 1e-9 world units.
    static let tolerance: Double = 1e-9
    /// The detail rows of research D6: (tier, arc steps, tube sides, revolution segments, sphere segments).
    static let detailRows: [[Int]] = [[0, 8, 12, 12, 8], [1, 6, 10, 10, 6], [2, 4, 8, 8, 5], [3, 2, 6, 6, 4]]
    /// The peg profile of research D5 (radius, height).
    static let pegProfile: [Vec2] = [Vec2(0, 0), Vec2(0.04, 0), Vec2(0.04, 0.26), Vec2(0.07, 0.28), Vec2(0.07, 0.34),
                                     Vec2(0, 0.36)]
    /// The belt bar radius, half offset across and heights of research D4.
    static let barRadius: Double = 0.035
    static let barOffset: Double = 0.08
    static let lowBar: Double = 0.48
    static let highBar: Double = 0.60
    /// The handle sphere's radius and centre height, the hub sphere's radius and centre height (research D3, D5).
    static let handleRadius: Double = 0.10
    static let handleHeight: Double = 0.28
    static let hubRadius: Double = 0.30
    static let hubHeight: Double = 0.30
    /// The vertices of one tooth: a 4-point outline extruded, 6 · 4.
    static let toothVertices: Int = 24

    // MARK: Shared catalog, references and sweep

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

    /// The peg revolution at the origin per detail row (empty when a reference does not build).
    static let pegReferences: [Mesh] = buildPegReferences()
    /// The hub sphere per detail row (empty when a reference does not build).
    static let hubReferences: [Mesh] = buildHubReferences()
    /// The vertex count of a handle sphere per detail row (empty when a reference does not build).
    static let handleCounts: [Int] = buildHandleCounts()

    /// The reference pegs: `Mesh.revolution(profile: pegProfile, segments: row.revolutionSegments)`.
    static func buildPegReferences() -> [Mesh] {
        var meshes: [Mesh] = []
        for row in detailRows {
            guard let mesh = try? Mesh.revolution(profile: pegProfile, segments: row[3]) else { return [] }
            meshes.append(mesh)
        }
        return meshes
    }

    /// The reference hubs: `Mesh.sphere(centre: (0, 0.30, 0), radius: 0.30, segments: row.sphereSegments)`.
    static func buildHubReferences() -> [Mesh] {
        var meshes: [Mesh] = []
        for row in detailRows {
            guard let mesh = try? Mesh.sphere(centre: Vec3(0, hubHeight, 0), radius: hubRadius,
                                              segments: row[4]) else { return [] }
            meshes.append(mesh)
        }
        return meshes
    }

    /// The handle sphere vertex counts: `Mesh.sphere(radius: 0.10, segments: row.sphereSegments)`.
    static func buildHandleCounts() -> [Int] {
        var counts: [Int] = []
        for row in detailRows {
            guard let mesh = try? Mesh.sphere(centre: Vec3.zero, radius: handleRadius, segments: row[4]) else {
                return []
            }
            counts.append(mesh.positions.count)
        }
        return counts
    }

    /// Everything one inspection of a snapshot found, by check.
    struct Inspection: Sendable {
        /// Block placement mismatches (radii, spoke angles, centroids, block counts per spoke).
        var mapping: [String] = []
        /// Kind shape mismatches (heights, handle, teeth, stray vertices).
        var shapes: [String] = []
        /// Belt mismatches (bars, angle, heights, extent).
        var belts: [String] = []
        /// Peg mismatches (positions against the reference, stems in the seams).
        var pegs: [String] = []
        /// Hub mismatches.
        var hub: [String] = []
        /// Record mismatches against `shown` and `judge`, roles and hues.
        var records: [String] = []
        /// Bounds and camera mismatches.
        var bounds: [String] = []
        /// Counted blocks, teeth, handles, belts and pegs.
        var counts: [Int] = [0, 0, 0, 0, 0]
        /// The lowest belt vertex height (infinity without belts).
        var lowestBelt: Double = Double.infinity
        /// The highest vertex of every wheel and the pins part.
        var highestOther: Double = -Double.infinity
        /// The largest horizontal distance of a hub vertex from the axis, and the smallest of a belt vertex.
        var hubReach: Double = 0
        var beltReach: Double = Double.infinity

        /// Every mismatch line.
        var all: [String] { mapping + shapes + belts + pegs + hub + records + bounds }
    }

    /// What one compiled scene of the sweep showed, without its meshes.
    struct SceneRecord: Sendable {
        /// "<id> <start|target> tier <k>".
        let label: String
        /// The catalog index of the level.
        let entryIndex: Int
        /// The requested tier.
        let tier: Int
        /// The compile error, or nil.
        let failure: String?
        /// The part keys ("<kind> <index>") in order, and the expected ones.
        let keys: [String]
        let expectedKeys: [String]
        /// Whether the snapshot echoes its inputs (fingerprint, offsets, tier) and the plan counts every vertex.
        let echoesInputs: Bool
        /// The snapshot's totals and detail tier.
        let vertexCount: Int
        let drawCalls: Int
        let detailTier: Int
        /// The summed vertex count of the part meshes.
        let meshVertices: Int
        /// The parts whose mesh does not validate closed, with the first problem.
        let openParts: [String]
        /// The inspection of the snapshot.
        let inspection: Inspection
        /// The expected blocks (W · S), teeth (G · S), handles (free wheels), belts (G) and pegs (pins).
        let expectedCounts: [Int]
    }

    /// The 800 scenes, compiled once per process (catalog order; start then target; tiers 0 … 3).
    static let sweep: [SceneRecord] = buildSweep()

    /// Compiles the 800 scenes into records, one job per level spread over the cores. Each job uses one
    /// `LockSceneCache` for its 8 scenes (`cacheEqualsCompileAndReuses` proves a cache snapshot equals `compile`);
    /// closure is checked once per distinct mesh. Empty when the catalog does not load.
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
            var cache: LockSceneCache = LockSceneCache(level: level)
            var checked: Set<String> = []
            let settings: [(String, LockOffsets)] = [("start", level.startOffsets), ("target", entry.target)]
            for (which, setting) in settings.enumerated() {
                for tier in 0...3 {
                    let label: String = "\(level.id) \(setting.0) tier \(tier)"
                    box.set(index * 8 + which * 4 + tier,
                            record(entry, fingerprint: fingerprint, offsets: setting.1, tier: tier, label: label,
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

    /// The record of one cached compile.
    static func record(_ entry: Entry, fingerprint: String, offsets: LockOffsets, tier: Int, label: String,
                       cache: inout LockSceneCache, checked: inout Set<String>) -> SceneRecord {
        let level: Level = entry.level
        let expected: [String] = expectedKeys(level)
        let snapshot: Snapshot
        do {
            snapshot = try cache.snapshot(offsets: offsets, tier: tier)
        } catch {
            return SceneRecord(label: label, entryIndex: entry.index, tier: tier, failure: "\(error)", keys: [],
                               expectedKeys: expected, echoesInputs: false, vertexCount: 0, drawCalls: 0,
                               detailTier: -1, meshVertices: 0, openParts: [], inspection: Inspection(),
                               expectedCounts: expectedCounts(level))
        }
        var meshVertices: Int = 0
        var openParts: [String] = []
        for part in snapshot.parts {
            meshVertices += part.mesh.positions.count
            // The compiler refuses any open mesh; the test checks again independently, once per distinct mesh.
            var key: String = "\(part.kind.rawValue) \(part.index) row \(snapshot.detailTier)"
            if part.kind == .wheel, part.index >= 0, part.index < offsets.wheels.count {
                key += " offset \(offsets.wheels[part.index])"
            }
            if checked.contains(key) { continue }
            checked.insert(key)
            if let problem = closureProblem(part.mesh) {
                openParts.append("\(part.kind.rawValue) \(part.index): \(problem)")
            }
        }
        let echoes: Bool = snapshot.levelFingerprint == fingerprint && snapshot.offsets == offsets
            && snapshot.tier == tier
        return SceneRecord(label: label, entryIndex: entry.index, tier: tier, failure: nil, keys: partKeys(snapshot),
                           expectedKeys: expected, echoesInputs: echoes, vertexCount: snapshot.vertexCount,
                           drawCalls: snapshot.drawCalls, detailTier: snapshot.detailTier, meshVertices: meshVertices,
                           openParts: openParts, inspection: inspect(level, snapshot, label: label),
                           expectedCounts: expectedCounts(level))
    }

    // MARK: Helpers

    /// A duration in seconds with three decimals.
    static func seconds(_ duration: Duration) -> String {
        let value: Double = Double(duration.components.seconds) + Double(duration.components.attoseconds) / 1e18
        return String(format: "%.3f", value)
    }

    /// The inner radius of wheel `w` computed here (research D1): 0.50 + 0.60 w.
    static func inner(_ wheel: Int) -> Double {
        0.50 + 0.60 * Double(wheel)
    }

    /// The centre radius of seam `s` computed here (research D1): 1.05 + 0.60 s.
    static func seam(_ seam: Int) -> Double {
        1.05 + 0.60 * Double(seam)
    }

    /// The angle of spoke `p` of `s` computed here: 2π p ÷ S (clockwise from −z).
    static func angle(_ spoke: Int, sectors: Int) -> Double {
        2 * Double.pi * Double(spoke) / Double(sectors)
    }

    /// The world point at radius `r` and clockwise angle `theta` from −z, at height `y`.
    static func point(radius r: Double, angle theta: Double, y: Double) -> Vec3 {
        Vec3(r * sin(theta), y, -r * cos(theta))
    }

    /// The block height of `kind` (research D3): fixed 0.10, free 0.18, geared 0.14.
    static func height(_ kind: WheelKind) -> Double {
        switch kind {
        case .fixed: return 0.10
        case .free: return 0.18
        case .geared: return 0.14
        }
    }

    /// The colour role of a part of `kind` (one role per kind).
    static func expectedRole(_ kind: LockPartKind) -> LockColorRole {
        switch kind {
        case .wheel: return .wheel
        case .belt: return .belt
        case .pins: return .pins
        case .hub: return .hub
        }
    }

    /// The geared wheels of `level` in wheel order.
    static func gearedWheels(_ level: Level) -> [Int] {
        var result: [Int] = []
        for wheel in 0..<level.wheels.count where level.wheels[wheel].kind == .geared { result.append(wheel) }
        return result
    }

    /// The expected part keys of `level`: W wheels core outward, a belt per geared wheel in wheel order (index = the
    /// geared wheel), "pins 0", "hub 0".
    static func expectedKeys(_ level: Level) -> [String] {
        var keys: [String] = []
        for wheel in 0..<level.wheels.count { keys.append("wheel \(wheel)") }
        for wheel in gearedWheels(level) { keys.append("belt \(wheel)") }
        keys.append("pins 0")
        keys.append("hub 0")
        return keys
    }

    /// The expected blocks (W · S), teeth (G · S), handles (free wheels), belts (G) and pegs (pins) of `level`.
    static func expectedCounts(_ level: Level) -> [Int] {
        let geared: Int = gearedWheels(level).count
        return [level.wheels.count * level.sectors, geared * level.sectors, level.freeWheels.count, geared,
                level.pins.count]
    }

    /// The (kind, index) pairs of `snapshot` as "kind index" strings.
    static func partKeys(_ snapshot: Snapshot) -> [String] {
        var keys: [String] = []
        for part in snapshot.parts { keys.append("\(part.kind.rawValue) \(part.index)") }
        return keys
    }

    /// The part of `kind` and `index` in `snapshot`, or nil.
    static func part(_ snapshot: Snapshot, _ kind: LockPartKind, _ index: Int) -> LockScenePart? {
        for candidate in snapshot.parts where candidate.kind == kind && candidate.index == index {
            return candidate
        }
        return nil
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

    /// The detail row `row` of the research table, or row 0 when it is missing.
    static func detail(_ row: Int) -> [Int] {
        row >= 0 && row < detailRows.count ? detailRows[row] : detailRows[0]
    }

    /// Whether `a` and `b` agree within `tol` in every coordinate.
    static func near(_ a: Vec3, _ b: Vec3, _ tol: Double = GradientLocksmithSceneTests.tolerance) -> Bool {
        abs(a.x - b.x) <= tol && abs(a.y - b.y) <= tol && abs(a.z - b.z) <= tol
    }

    /// The horizontal distance of `p` from the y axis.
    static func radial(_ p: Vec3) -> Double {
        (p.x * p.x + p.z * p.z).squareRoot()
    }

    /// The clockwise angle of `p` from −z in 0 ..< 2π.
    static func bearing(_ p: Vec3) -> Double {
        var theta: Double = atan2(p.x, -p.z)
        if theta < 0 { theta += 2 * Double.pi }
        return theta
    }

    /// `p` turned by `alpha` clockwise (seen from above, from −z toward +x) about the y axis.
    static func rotated(_ p: Vec3, by alpha: Double) -> Vec3 {
        Vec3(p.x * cos(alpha) - p.z * sin(alpha), p.y, p.z * cos(alpha) + p.x * sin(alpha))
    }

    /// The count and centroid of the `positions` within half a sector of spoke `spoke` of `sectors`.
    static func blockAround(_ positions: [Vec3], spoke: Int, sectors: Int) -> (Int, Vec3) {
        let sector: Double = 2 * Double.pi / Double(sectors)
        let centre: Double = angle(spoke, sectors: sectors)
        var count: Int = 0
        var sum: Vec3 = Vec3.zero
        for p in positions {
            var dev: Double = bearing(p) - centre
            if dev > Double.pi { dev -= 2 * Double.pi }
            if dev < -Double.pi { dev += 2 * Double.pi }
            if abs(dev) < 0.5 * sector {
                count += 1
                sum = sum + p
            }
        }
        return (count, count > 0 ? sum * (1 / Double(count)) : Vec3.zero)
    }

    /// The distance of `p` from the segment `a` … `b`.
    static func distance(_ p: Vec3, from a: Vec3, to b: Vec3) -> Double {
        let d: Vec3 = b - a
        let lengthSquared: Double = d.dot(d)
        var t: Double = lengthSquared > 0 ? (p - a).dot(d) / lengthSquared : 0
        t = min(max(t, 0), 1)
        return (p - (a + d * t)).length
    }

    /// Whether the positions of `a` turned by `alpha` equal those of `b` (within 1e-9), in order or as a multiset.
    /// `positions` split into those at or below `y` (the body) and those above it (a handle).
    static func split(_ positions: [Vec3], above y: Double) -> (body: [Vec3], handle: [Vec3]) {
        var body: [Vec3] = []
        var handle: [Vec3] = []
        for p in positions {
            if p.y > y { handle.append(p) } else { body.append(p) }
        }
        return (body, handle)
    }

    /// The highest of `positions` (a sphere's top pole, on its centre's vertical axis; the origin for none). The
    /// centroid is not used: a sphere's duplicated seam vertices pull it off the axis.
    static func topPole(_ positions: [Vec3]) -> Vec3 {
        guard var best: Vec3 = positions.first else { return Vec3.zero }
        for p in positions where p.y > best.y { best = p }
        return best
    }

    static func rotatedMatch(_ a: [Vec3], _ b: [Vec3], by alpha: Double) -> Bool {
        guard a.count == b.count else { return false }
        var turned: [Vec3] = []
        turned.reserveCapacity(a.count)
        for p in a { turned.append(rotated(p, by: alpha)) }
        var inOrder: Bool = true
        for k in 0..<turned.count where !near(turned[k], b[k]) {
            inOrder = false
            break
        }
        if inOrder { return true }
        var used: [Bool] = [Bool](repeating: false, count: b.count)
        for p in turned {
            var found: Bool = false
            for k in 0..<b.count where !used[k] && near(p, b[k]) {
                used[k] = true
                found = true
                break
            }
            if !found { return false }
        }
        return true
    }

    // MARK: Inspection (independent of the compiler)

    /// Inspects every part of `snapshot` and its records and bounds.
    static func inspect(_ level: Level, _ snapshot: Snapshot, label: String) -> Inspection {
        var found: Inspection = Inspection()
        let row: Int = snapshot.detailTier
        for part in snapshot.parts {
            if part.role != expectedRole(part.kind) {
                found.records.append("\(label) \(part.kind.rawValue) \(part.index): role \(part.role)")
            }
            if part.kind != .wheel && !part.hues.isEmpty {
                found.records.append("\(label) \(part.kind.rawValue) \(part.index): hues on a non-wheel part")
            }
        }
        for wheel in 0..<level.wheels.count {
            guard let found0 = part(snapshot, .wheel, wheel), wheel < snapshot.offsets.wheels.count else {
                found.mapping.append("\(label) wheel \(wheel): missing")
                continue
            }
            inspectWheel(level, part: found0, offset: snapshot.offsets.wheels[wheel], row: row, label: label,
                         into: &found)
        }
        let geared: [Int] = gearedWheels(level)
        for (k, wheel) in geared.enumerated() {
            guard let belt = part(snapshot, .belt, wheel) else {
                found.belts.append("\(label) belt \(wheel): missing")
                continue
            }
            inspectBelt(level, part: belt, rank: k, label: label, into: &found)
        }
        if let pins = part(snapshot, .pins, 0) {
            inspectPegs(level, part: pins, row: row, label: label, into: &found)
        } else {
            found.pegs.append("\(label) pins: missing")
        }
        if let hub = part(snapshot, .hub, 0) {
            inspectHub(hub, row: row, label: label, into: &found)
        } else {
            found.hub.append("\(label) hub: missing")
        }
        found.records += recordMismatches(level, snapshot, label: label)
        if let mismatch = boundsMismatch(snapshot) { found.bounds.append("\(label) bounds: \(mismatch)") }
        return found
    }

    /// Classifies every vertex of a wheel part as block (radius a or a + 0.50), tooth (geared: a + 0.38 or a + 0.48)
    /// or handle (free: 0.10 from the handle centre) and checks each class (research D1 … D3).
    static func inspectWheel(_ level: Level, part: LockScenePart, offset: Int, row: Int, label: String,
                             into found: inout Inspection) {
        let wheel: Int = part.index
        let name: String = "\(label) wheel \(wheel)"
        let s: Int = level.sectors
        let sector: Double = 2 * Double.pi / Double(s)
        let a: Double = inner(wheel)
        let kind: WheelKind = level.wheels[wheel].kind
        let h: Double = height(kind)
        let tol: Double = tolerance
        let perBlock: Int = 12 * (detail(row)[1] + 1)
        let handleCentre: Vec3 = point(radius: a + 0.25, angle: angle(offset, sectors: s), y: handleHeight)
        var blockCount: [Int] = [Int](repeating: 0, count: s)
        var sums: [Vec3] = [Vec3](repeating: Vec3.zero, count: s)
        var lowDev: [Double] = [Double](repeating: Double.infinity, count: s)
        var highDev: [Double] = [Double](repeating: -Double.infinity, count: s)
        var toothCount: [Int] = [Int](repeating: 0, count: s)
        var handleCount: Int = 0
        var stray: Int = 0
        var badHeight: Int = 0
        var offSpoke: Int = 0
        for p in part.mesh.positions {
            found.highestOther = max(found.highestOther, p.y)
            let r: Double = radial(p)
            let theta: Double = bearing(p)
            let nearest: Int = Int((theta / sector).rounded())
            let dev: Double = theta - Double(nearest) * sector
            let spoke: Int = nearest % s
            if abs(r - a) <= tol || abs(r - (a + 0.50)) <= tol {
                if abs(p.y) > tol && abs(p.y - h) > tol { badHeight += 1 }
                if abs(dev) > 0.45 * sector + tol { offSpoke += 1 }
                blockCount[spoke] += 1
                sums[spoke] = sums[spoke] + p
                lowDev[spoke] = min(lowDev[spoke], dev)
                highDev[spoke] = max(highDev[spoke], dev)
            } else if kind == .geared && (abs(r - (a + 0.38)) <= tol || abs(r - (a + 0.48)) <= tol) {
                if abs(p.y - 0.14) > tol && abs(p.y - 0.20) > tol { badHeight += 1 }
                if abs(dev) > 0.15 * sector + tol { offSpoke += 1 }
                toothCount[spoke] += 1
            } else if kind == .free && abs((p - handleCentre).length - handleRadius) <= tol {
                handleCount += 1
            } else {
                stray += 1
            }
        }
        if stray > 0 { found.shapes.append("\(name) (\(kind.rawValue)): \(stray) vertices of no block, tooth, handle") }
        if badHeight > 0 { found.shapes.append("\(name) (\(kind.rawValue)): \(badHeight) vertices off their heights") }
        if offSpoke > 0 { found.mapping.append("\(name): \(offSpoke) vertices farther from a spoke than allowed") }
        var blocks: Int = 0
        var teeth: Int = 0
        for spoke in 0..<s {
            let theta: Double = angle(spoke, sectors: s)
            if blockCount[spoke] != perBlock {
                found.mapping.append("\(name) spoke \(spoke): \(blockCount[spoke]) block vertices, not \(perBlock)")
            } else {
                blocks += 1
                let c: Vec3 = sums[spoke] * (1 / Double(perBlock))
                let across: Double = c.x * cos(theta) + c.z * sin(theta)
                let along: Double = c.x * sin(theta) - c.z * cos(theta)
                // The vertex centroid of a wide wedge lies inside its inner arc (a chord average), so only its
                // bearing and height are exact; the radii are checked per vertex above.
                if abs(across) > tol || along <= 0 || along >= a + 0.50 || abs(c.y - h / 2) > tol {
                    found.mapping.append("\(name) spoke \(spoke): block centroid \(c) off the spoke's ray")
                }
                if abs(lowDev[spoke] + 0.45 * sector) > tol || abs(highDev[spoke] - 0.45 * sector) > tol {
                    found.mapping.append("\(name) spoke \(spoke): block spans \(lowDev[spoke]) … \(highDev[spoke])")
                }
            }
            let wantedTeeth: Int = kind == .geared ? toothVertices : 0
            if toothCount[spoke] != wantedTeeth {
                found.shapes.append("\(name) spoke \(spoke): \(toothCount[spoke]) tooth vertices")
            } else if kind == .geared {
                teeth += 1
            }
        }
        if kind == .free {
            let wanted: Int = row < handleCounts.count ? handleCounts[row] : -1
            if handleCount != wanted {
                found.shapes.append("\(name): \(handleCount) handle vertices at sector 0's spoke, expected \(wanted)")
            } else {
                found.counts[2] += 1
            }
        }
        found.counts[0] += blocks
        found.counts[1] += teeth
    }

    /// The bars of the k-th geared wheel's belt computed here (research D4): from the driver's mid radius to the
    /// wheel's own along θ = π/4 + k π/2, ±0.08 across; sign +1 both at 0.48, sign −1 crossed at 0.48 and 0.60.
    static func bars(_ level: Level, wheel: Int, rank: Int) -> [(Vec3, Vec3)] {
        let gear: LockWheel = level.wheels[wheel]
        let driver: Int = gear.driver ?? 0
        let theta: Double = Double.pi / 4 + Double(rank) * Double.pi / 2
        let u: Vec3 = Vec3(sin(theta), 0, -cos(theta))
        let t: Vec3 = Vec3(cos(theta), 0, sin(theta))
        let from: Double = inner(driver) + 0.25
        let to: Double = inner(wheel) + 0.25
        func at(_ r: Double, _ across: Double, _ y: Double) -> Vec3 {
            u * r + t * across + Vec3(0, y, 0)
        }
        if gear.sign == -1 {
            return [(at(from, barOffset, lowBar), at(to, -barOffset, lowBar)),
                    (at(from, -barOffset, highBar), at(to, barOffset, highBar))]
        }
        return [(at(from, barOffset, lowBar), at(to, barOffset, lowBar)),
                (at(from, -barOffset, lowBar), at(to, -barOffset, lowBar))]
    }

    /// Checks a belt part: every vertex within 0.035 of exactly one of its two bars, half on each, the bars' extent
    /// from the driver's mid radius to the wheel's own, and the heights of the sign.
    static func inspectBelt(_ level: Level, part: LockScenePart, rank: Int, label: String,
                            into found: inout Inspection) {
        let wheel: Int = part.index
        let name: String = "\(label) belt \(wheel)"
        let pair: [(Vec3, Vec3)] = bars(level, wheel: wheel, rank: rank)
        let theta: Double = Double.pi / 4 + Double(rank) * Double.pi / 2
        let u: Vec3 = Vec3(sin(theta), 0, -cos(theta))
        let from: Double = inner(level.wheels[wheel].driver ?? 0) + 0.25
        let to: Double = inner(wheel) + 0.25
        var onBar: [Int] = [0, 0]
        var off: Int = 0
        var lowAlong: Double = Double.infinity
        var highAlong: Double = -Double.infinity
        var highest: Double = -Double.infinity
        for p in part.mesh.positions {
            found.lowestBelt = min(found.lowestBelt, p.y)
            found.beltReach = min(found.beltReach, radial(p))
            highest = max(highest, p.y)
            let along: Double = p.dot(u)
            lowAlong = min(lowAlong, along)
            highAlong = max(highAlong, along)
            let first: Bool = distance(p, from: pair[0].0, to: pair[0].1) <= barRadius + tolerance
            let second: Bool = distance(p, from: pair[1].0, to: pair[1].1) <= barRadius + tolerance
            if first && !second {
                onBar[0] += 1
            } else if second && !first {
                onBar[1] += 1
            } else {
                off += 1
            }
        }
        let count: Int = part.mesh.positions.count
        if off > 0 || onBar[0] != onBar[1] || onBar[0] * 2 != count {
            found.belts.append("\(name): \(off) vertices off the bars, \(onBar) per bar of \(count)")
        }
        if abs(lowAlong - from) > barRadius + tolerance || abs(highAlong - to) > barRadius + tolerance {
            found.belts.append("\(name): spans \(lowAlong) … \(highAlong), expected \(from) … \(to)")
        }
        let crossed: Bool = level.wheels[wheel].sign == -1
        if crossed && highest < highBar - barRadius - tolerance {
            found.belts.append("\(name): sign −1 without its high bar (top \(highest))")
        }
        if !crossed && highest > lowBar + barRadius + tolerance {
            found.belts.append("\(name): sign +1 above its parallel bars (top \(highest))")
        }
        if off == 0 && onBar[0] * 2 == count { found.counts[3] += 1 }
    }

    /// Checks the pins part: one reference peg per pin in level order at its seam radius and spoke angle, every stem
    /// vertex (y ≤ 0.26) strictly inside its seam.
    static func inspectPegs(_ level: Level, part: LockScenePart, row: Int, label: String,
                            into found: inout Inspection) {
        guard row >= 0, row < pegReferences.count else {
            found.pegs.append("\(label) pins: no reference peg for row \(row)")
            return
        }
        let reference: [Vec3] = pegReferences[row].positions
        let positions: [Vec3] = part.mesh.positions
        for p in positions { found.highestOther = max(found.highestOther, p.y) }
        if positions.count != level.pins.count * reference.count {
            found.pegs.append("\(label) pins: \(positions.count) vertices, expected \(level.pins.count) × "
                              + "\(reference.count)")
            return
        }
        var good: Int = 0
        for (index, pin) in level.pins.enumerated() {
            let centre: Vec3 = point(radius: seam(pin.seam), angle: angle(pin.spoke, sectors: level.sectors), y: 0)
            let seamLow: Double = inner(pin.seam) + 0.50
            let seamHigh: Double = inner(pin.seam + 1)
            var matches: Bool = true
            for k in 0..<reference.count {
                let p: Vec3 = positions[index * reference.count + k]
                if !near(p, reference[k] + centre) {
                    found.pegs.append("\(label) peg \(index): vertex \(k) at \(p), expected \(reference[k] + centre)")
                    matches = false
                    break
                }
                if p.y <= 0.26 + tolerance {
                    let r: Double = radial(p)
                    if r <= seamLow || r >= seamHigh {
                        found.pegs.append("\(label) peg \(index): stem vertex at radius \(r) outside the seam "
                                          + "\(seamLow) … \(seamHigh)")
                        matches = false
                        break
                    }
                }
            }
            if matches { good += 1 }
        }
        found.counts[4] += good
    }

    /// Checks the hub: the reference sphere of radius 0.30 at (0, 0.30, 0).
    static func inspectHub(_ part: LockScenePart, row: Int, label: String, into found: inout Inspection) {
        guard row >= 0, row < hubReferences.count else {
            found.hub.append("\(label) hub: no reference for row \(row)")
            return
        }
        let reference: [Vec3] = hubReferences[row].positions
        let positions: [Vec3] = part.mesh.positions
        for p in positions { found.hubReach = max(found.hubReach, radial(p)) }
        if positions.count != reference.count {
            found.hub.append("\(label) hub: \(positions.count) vertices, expected \(reference.count)")
            return
        }
        for k in 0..<positions.count where !near(positions[k], reference[k]) {
            found.hub.append("\(label) hub: vertex \(k) at \(positions[k]), expected \(reference[k])")
            return
        }
    }

    /// The record mismatches: every wheel's spoke hues against `shown`, every pin record against the level and
    /// `judge` (SC-004).
    static func recordMismatches(_ level: Level, _ snapshot: Snapshot, label: String) -> [String] {
        var lines: [String] = []
        let offsets: LockOffsets = snapshot.offsets
        for wheel in 0..<level.wheels.count {
            guard let found = part(snapshot, .wheel, wheel) else { continue }
            var expected: [Int] = []
            for spoke in 0..<level.sectors {
                expected.append(Lock.shown(level, offsets: offsets, wheel: wheel, spoke: spoke).rawValue)
            }
            if found.hues != expected { lines.append("\(label) wheel \(wheel): hues \(found.hues), shown \(expected)") }
        }
        let judgement: LockJudgement = Lock.judge(level, offsets: offsets)
        if snapshot.pins.count != level.pins.count {
            lines.append("\(label): \(snapshot.pins.count) pin records for \(level.pins.count) pins")
            return lines
        }
        for (index, pin) in level.pins.enumerated() {
            let record: LockPinRecord = snapshot.pins[index]
            if record.pin != index || record.seam != pin.seam || record.spoke != pin.spoke
                || record.delta != pin.delta {
                lines.append("\(label) pin \(index): record \(record) does not echo \(pin)")
            }
            if index < judgement.pins.count && record.holds != judgement.pins[index].holds {
                lines.append("\(label) pin \(index): holds \(record.holds), judge \(judgement.pins[index].holds)")
            }
        }
        return lines
    }

    /// Why the bounds are not `MeshBounds.sphere(enclosing:)` of the parts or the camera not their authored
    /// framing; nil when both are.
    static func boundsMismatch(_ snapshot: Snapshot) -> String? {
        var meshes: [Mesh] = []
        for part in snapshot.parts { meshes.append(part.mesh) }
        let sphere: (centre: Vec3, radius: Double) = MeshBounds.sphere(enclosing: meshes)
        if !near(snapshot.boundsCentre, sphere.centre) { return "centre \(snapshot.boundsCentre), \(sphere.centre)" }
        if abs(snapshot.boundsRadius - sphere.radius) > tolerance {
            return "radius \(snapshot.boundsRadius), expected \(sphere.radius)"
        }
        let framing: OrbitCamera = SphereFraming.authoredCamera(centre: snapshot.boundsCentre,
                                                                radius: snapshot.boundsRadius)
        if SceneCompiler.camera(snapshot) != framing { return "the camera does not frame the bounds" }
        return nil
    }

    /// The digest of `snapshot` recomputed here (research D7).
    static func expectedDigest(_ snapshot: Snapshot) -> String {
        var text: String = "gl-scene 1\n\(snapshot.tier) \(snapshot.detailTier)\n"
        for part in snapshot.parts {
            text += "\(part.kind.rawValue) \(part.index) \(part.mesh.digest)"
            if part.kind == .wheel {
                var hues: [String] = []
                for hue in part.hues { hues.append(String(hue)) }
                text += " hues " + hues.joined(separator: ",")
            }
            if part.kind == .pins {
                var pins: [String] = []
                for pin in snapshot.pins { pins.append("\(pin.seam):\(pin.spoke):\(pin.delta):\(pin.holds ? 1 : 0)") }
                text += " pins " + pins.joined(separator: ";")
            }
            text += "\n"
        }
        return StableHash.sha256Hex(Array(text.utf8))
    }

    /// The refusal of `compile` with these inputs, or nil when it succeeds.
    static func compileRefusal(_ level: Level, offsets: LockOffsets, tier: Int) -> SceneError? {
        do {
            _ = try SceneCompiler.compile(level, offsets: offsets, tier: tier)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of `compile` against an explicit budget, or nil when it succeeds.
    static func budgetRefusal(_ level: Level, offsets: LockOffsets, budget: FamilyBudget) -> SceneError? {
        do {
            _ = try SceneCompiler.compile(level, offsets: offsets, tier: 0, budget: budget)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of a cache snapshot with these inputs, or nil when it succeeds.
    static func cacheRefusal(_ level: Level, offsets: LockOffsets, tier: Int) -> SceneError? {
        var cache: LockSceneCache = LockSceneCache(level: level)
        do {
            _ = try cache.snapshot(offsets: offsets, tier: tier)
            return nil
        } catch {
            return error
        }
    }

    // MARK: Hand-built levels (each validates under GradientLocksmithLevel's rules)

    /// Hues from plain integers 0 … 11.
    static func steps(_ values: [Int]) -> [HueStep] {
        var result: [HueStep] = []
        for value in values { result.append(HueStep(wrapping: value)) }
        return result
    }

    /// A fixed wheel painted `hues`.
    static func fixed(_ hues: [Int]) -> LockWheel {
        LockWheel(hues: steps(hues), kind: .fixed, driver: nil, sign: nil, start: 0)
    }

    /// A free wheel painted `hues`.
    static func free(_ hues: [Int]) -> LockWheel {
        LockWheel(hues: steps(hues), kind: .free, driver: nil, sign: nil, start: 0)
    }

    /// A geared wheel painted `hues` following `driver` with `sign`.
    static func geared(_ hues: [Int], driver: Int, sign: Int) -> LockWheel {
        LockWheel(hues: steps(hues), kind: .geared, driver: driver, sign: sign, start: 0)
    }

    /// The painting (m j + c) mod 12 of 12 sectors: all hues distinct, so aperiodic with unequal neighbours.
    static func painting(_ m: Int, _ c: Int) -> [Int] {
        var hues: [Int] = []
        for j in 0..<12 { hues.append((m * j + c) % 12) }
        return hues
    }

    /// The smallest lock: 2 wheels of 3 sectors (fixed core [0, 4, 8], free [1, 3, 6]), 1 pin (seam 0, spoke 0,
    /// δ 2; unmet at the start: 0 + 2 ≠ 1).
    static func smallestLevel() throws -> Level {
        try Level(id: "gl-edge-smallest", sectors: 3, wheels: [fixed([0, 4, 8]), free([1, 3, 6])],
                  pins: [LockPin(seam: 0, spoke: 0, delta: 2)], budget: 6)
    }

    /// The largest lock: 6 wheels of 12 sectors, the fixed core, free wheel 1 and 4 geared wheels: 2 on 1 (+1),
    /// 3 on 2 (−1), 4 on 1 (−1) and 5 on 1 (+1), so wheels 4 and 5 are driven over several rings; 60 pins (every seam
    /// place, δ 1; seam 0 spoke 0 unmet at the start: 0 + 1 ≠ 3), so 12 pins share each seam at neighbouring spokes.
    static func largestLevel() throws -> Level {
        let wheels: [LockWheel] = [fixed(painting(1, 0)), free(painting(5, 3)),
                                   geared(painting(7, 5), driver: 1, sign: 1),
                                   geared(painting(11, 2), driver: 2, sign: -1),
                                   geared(painting(5, 8), driver: 1, sign: -1),
                                   geared(painting(7, 1), driver: 1, sign: 1)]
        var pins: [LockPin] = []
        for seam in 0..<5 {
            for spoke in 0..<12 { pins.append(LockPin(seam: seam, spoke: spoke, delta: 1)) }
        }
        return try Level(id: "gl-edge-largest", sectors: 12, wheels: wheels, pins: pins, budget: 60)
    }

    /// A fixed wheel other than the core: 4 wheels of 4 sectors, the fixed core, free wheel 1, wheel 2 geared on 1
    /// (−1) and the fixed outer wheel 3; pins (seam 0, spoke 0, δ 6; unmet at the start: 0 + 6 ≠ 7) and (seam 2,
    /// spoke 1, δ 5). Also the refusal level.
    static func fixedRingLevel() throws -> Level {
        let wheels: [LockWheel] = [fixed([0, 3, 6, 9]), free([7, 5, 3, 6]), geared([11, 8, 3, 1], driver: 1, sign: -1),
                                   fixed([2, 4, 8, 11])]
        let pins: [LockPin] = [LockPin(seam: 0, spoke: 0, delta: 6), LockPin(seam: 2, spoke: 1, delta: 5)]
        return try Level(id: "gl-edge-fixed-ring", sectors: 4, wheels: wheels, pins: pins, budget: 10)
    }

    /// `offsets` after turning `wheel` by `direction` with the puzzle's rules, or nil when the turn is refused.
    static func turned(_ level: Level, _ offsets: LockOffsets, wheel: Int, direction: Int) -> LockOffsets? {
        Puzzle(level: level).apply(LockMove(wheel: wheel, direction: direction), to: offsets)
    }

    /// The edge levels with the offsets each is compiled at (start, then wheel 1 turned once), in a fixed order.
    static func edgeCases() throws -> [(Level, [LockOffsets])] {
        let smallest: Level = try smallestLevel()
        let largest: Level = try largestLevel()
        let ring: Level = try fixedRingLevel()
        var result: [(Level, [LockOffsets])] = []
        let levels: [Level] = [smallest, largest, ring]
        for level in levels {
            var settings: [LockOffsets] = [level.startOffsets]
            if let next = turned(level, level.startOffsets, wheel: 1, direction: 1) { settings.append(next) }
            result.append((level, settings))
        }
        return result
    }

    // MARK: T-R03G0604-005 — every level becomes a scene (US1)

    @Test func everyCurriculumLevelCompiles() throws {
        let curriculum: LockCurriculum = try Self.catalog()
        #expect(curriculum.entries.count == 100)
        let records: [SceneRecord] = Self.sweep
        #expect(records.count == 800, "100 levels × 2 settings × 4 tiers")
        for record in records {
            #expect(record.failure == nil, "\(record.label): \(record.failure ?? "")")
            if record.failure != nil { continue }
            #expect(record.keys == record.expectedKeys, "\(record.label): parts \(record.keys)")
            #expect(record.echoesInputs, "\(record.label): the snapshot echoes its inputs")
            #expect(record.detailTier == record.tier, "\(record.label): no step-down on a curriculum level")
            #expect(record.inspection.counts == record.expectedCounts,
                    "\(record.label): blocks, teeth, handles, belts, pegs \(record.inspection.counts)")
            #expect(record.inspection.bounds.isEmpty, "\(record.inspection.bounds.prefix(2))")
        }
        let kinds: [LockPartKind] = LockPartKind.allCases
        let expectedKinds: [LockPartKind] = [.wheel, .belt, .pins, .hub]
        #expect(kinds == expectedKinds)
        let raw: [String] = ["wheel", "belt", "pins", "hub"]
        for (offset, kind) in kinds.enumerated() where offset < raw.count {
            #expect(kind.rawValue == raw[offset], "the digest names kind \(offset)")
        }
    }

    @Test func worldMappingIsExact() throws {
        for wheel in 0..<6 {
            #expect(abs(SceneCompiler.innerRadius(wheel: wheel) - Self.inner(wheel)) <= 1e-12, "wheel \(wheel)")
        }
        #expect(abs(SceneCompiler.innerRadius(wheel: 5) - 3.50) <= 1e-12, "the outermost ring ends at 4.00")
        for seam in 0..<5 {
            #expect(abs(SceneCompiler.seamRadius(seam) - Self.seam(seam)) <= 1e-12, "seam \(seam)")
        }
        for sectors in 3...12 {
            for spoke in 0..<sectors {
                let expected: Double = 2 * Double.pi * Double(spoke) / Double(sectors)
                #expect(abs(SceneCompiler.spokeAngle(spoke, sectors: sectors) - expected) <= 1e-12,
                        "spoke \(spoke) of \(sectors)")
            }
        }
        // The smallest lock: the core's spoke-0 block faces north (−z); in the largest, spoke 3 of 12 faces east (+x).
        let perBlock: Int = 12 * (Self.detailRows[0][1] + 1)
        let smallest: Level = try Self.smallestLevel()
        let small: Snapshot = try SceneCompiler.compile(smallest, offsets: smallest.startOffsets, tier: 0)
        let north: (Int, Vec3) = Self.blockAround(Self.part(small, .wheel, 0)?.mesh.positions ?? [], spoke: 0,
                                                  sectors: 3)
        #expect(north.0 == perBlock, "one block of the core at spoke 0")
        #expect(abs(north.1.x) <= Self.tolerance && north.1.z < -0.50, "spoke 0 faces north: \(north.1)")
        let largest: Level = try Self.largestLevel()
        let big: Snapshot = try SceneCompiler.compile(largest, offsets: largest.startOffsets, tier: 0)
        let east: (Int, Vec3) = Self.blockAround(Self.part(big, .wheel, 0)?.mesh.positions ?? [], spoke: 3,
                                                 sectors: 12)
        #expect(east.0 == perBlock, "one block of the core at spoke 3")
        #expect(abs(east.1.z) <= Self.tolerance && east.1.x > 0.50, "spoke 3 of 12 faces east: \(east.1)")
        // Every block of the 800 scenes and of the edge levels at its spoke's angle and between its radii.
        var lines: [String] = []
        for record in Self.sweep { lines += record.inspection.mapping }
        #expect(lines.isEmpty, "\(lines.count): \(lines.prefix(5))")
        #expect(Self.inspect(smallest, small, label: "smallest").mapping.isEmpty)
        #expect(Self.inspect(largest, big, label: "largest").mapping.isEmpty)
    }

    @Test func aTurnMovesBlocksByWholeSpokes() throws {
        let curriculum: LockCurriculum = try Self.catalog()
        let gl082: Entry = curriculum.entries[Self.largestIndex]
        #expect(gl082.level.id == "gl-082")
        let levels: [Level] = [try Self.largestLevel(), try Self.fixedRingLevel(), gl082.level]
        var moved: Int = 0
        for level in levels {
            let s: Int = level.sectors
            let start: LockOffsets = level.startOffsets
            // Sector j at offset r sits at spoke (j + r) mod S: the hue recorded there is sector j's painting.
            for tier in [0, 3] {
                let snapshot: Snapshot = try SceneCompiler.compile(level, offsets: start, tier: tier)
                for wheel in 0..<level.wheels.count {
                    guard let found = Self.part(snapshot, .wheel, wheel), found.hues.count == s else {
                        Issue.record("\(level.id) wheel \(wheel): no hues")
                        continue
                    }
                    for j in 0..<s {
                        let spoke: Int = (j + start.wheels[wheel]) % s
                        #expect(found.hues[spoke] == level.wheels[wheel].hues[j].rawValue,
                                "\(level.id) wheel \(wheel): sector \(j) at spoke \(spoke)")
                    }
                }
            }
            for wheel in level.freeWheels {
                for direction in [1, -1] {
                    guard let next = Self.turned(level, start, wheel: wheel, direction: direction) else {
                        Issue.record("\(level.id) turn of wheel \(wheel) by \(direction) refused")
                        continue
                    }
                    let before: Snapshot = try SceneCompiler.compile(level, offsets: start, tier: 3)
                    let after: Snapshot = try SceneCompiler.compile(level, offsets: next, tier: 3)
                    #expect(Self.partKeys(before) == Self.partKeys(after))
                    for index in 0..<min(before.parts.count, after.parts.count) {
                        let old: LockScenePart = before.parts[index]
                        let new: LockScenePart = after.parts[index]
                        let name: String = "\(level.id) turn \(wheel) by \(direction): \(old.kind.rawValue) \(index)"
                        guard old.kind == .wheel else {
                            #expect(old.mesh == new.mesh, "\(name) keeps its mesh")
                            continue
                        }
                        var step: Int = (next.wheels[old.index] - start.wheels[old.index]) % s
                        if step < 0 { step += s }
                        if step == 0 {
                            #expect(old.mesh == new.mesh, "\(name) does not move")
                            continue
                        }
                        moved += 1
                        let alpha: Double = 2 * Double.pi * Double(step) / Double(s)
                        // A free wheel's handle is an axis-aligned sphere: its vertices do not rotate onto one
                        // another, so the body (blocks) is matched by rotation and the handle by its centroid.
                        let kind: WheelKind = level.wheels[old.index].kind
                        let top: Double = kind == .free ? SceneCompiler.height(kind) + 1e-9 : Double.infinity
                        let oldSplit: (body: [Vec3], handle: [Vec3]) = Self.split(old.mesh.positions, above: top)
                        let newSplit: (body: [Vec3], handle: [Vec3]) = Self.split(new.mesh.positions, above: top)
                        #expect(Self.rotatedMatch(oldSplit.body, newSplit.body, by: alpha),
                                "\(name): every block vertex moves by exactly \(step) spokes")
                        #expect(oldSplit.handle.count == newSplit.handle.count, "\(name): handle vertex count")
                        if !oldSplit.handle.isEmpty && oldSplit.handle.count == newSplit.handle.count {
                            let was: Vec3 = Self.topPole(oldSplit.handle)
                            #expect(Self.near(Self.rotated(was, by: alpha), Self.topPole(newSplit.handle)),
                                    "\(name): the handle turns by exactly \(step) spokes")
                        }
                        for spoke in 0..<s where old.hues.count == s && new.hues.count == s {
                            #expect(new.hues[(spoke + step) % s] == old.hues[spoke], "\(name): hue at spoke \(spoke)")
                        }
                    }
                }
            }
        }
        #expect(moved > 0, "some wheel moved")
        print("PROBE scene-turned-wheels \(moved)")
    }

    @Test func kindsHaveTheirShapes() throws {
        #expect(abs(SceneCompiler.height(.fixed) - 0.10) <= 1e-12)
        #expect(abs(SceneCompiler.height(.free) - 0.18) <= 1e-12)
        #expect(abs(SceneCompiler.height(.geared) - 0.14) <= 1e-12)
        var lines: [String] = []
        for record in Self.sweep { lines += record.inspection.shapes }
        #expect(lines.isEmpty, "\(lines.count): \(lines.prefix(5))")
        // The fixed-ring level: wheel 3 is low (top 0.10) with blocks only; wheel 1 carries the handle at its
        // offset's spoke; wheel 2 carries 4 teeth up to 0.20.
        let ring: Level = try Self.fixedRingLevel()
        for tier in 0...3 {
            let snapshot: Snapshot = try SceneCompiler.compile(ring, offsets: ring.startOffsets, tier: tier)
            let inspection: Inspection = Self.inspect(ring, snapshot, label: "fixed ring tier \(tier)")
            #expect(inspection.shapes.isEmpty, "\(inspection.shapes.prefix(3))")
            #expect(inspection.counts == [16, 4, 1, 1, 2])
            let perBlock: Int = 12 * (Self.detailRows[tier][1] + 1)
            let tops: [(Int, Double, Int)] = [(0, 0.10, 4 * perBlock), (3, 0.10, 4 * perBlock),
                                              (2, 0.20, 4 * perBlock + 4 * Self.toothVertices)]
            for (wheel, top, vertices) in tops {
                let positions: [Vec3] = Self.part(snapshot, .wheel, wheel)?.mesh.positions ?? []
                var highest: Double = -1
                for p in positions { highest = max(highest, p.y) }
                #expect(abs(highest - top) <= Self.tolerance, "wheel \(wheel): top \(highest), expected \(top)")
                #expect(positions.count == vertices, "wheel \(wheel): no handle, teeth only on the geared wheel")
            }
            var handleTop: Double = -1
            for p in Self.part(snapshot, .wheel, 1)?.mesh.positions ?? [] { handleTop = max(handleTop, p.y) }
            #expect(abs(handleTop - 0.38) <= 1e-6, "the free wheel's handle top")
        }
    }

    @Test func beltsShowTheSignAndTouchNothing() throws {
        var lines: [String] = []
        var lowestBelt: Double = Double.infinity
        var highestOther: Double = -Double.infinity
        var hubReach: Double = 0
        var beltReach: Double = Double.infinity
        var belts: Int = 0
        for record in Self.sweep where record.failure == nil {
            lines += record.inspection.belts
            lowestBelt = min(lowestBelt, record.inspection.lowestBelt)
            highestOther = max(highestOther, record.inspection.highestOther)
            hubReach = max(hubReach, record.inspection.hubReach)
            beltReach = min(beltReach, record.inspection.beltReach)
            belts += record.inspection.counts[3]
        }
        #expect(lines.isEmpty, "\(lines.count): \(lines.prefix(5))")
        #expect(belts > 0, "the curriculum has geared wheels")
        #expect(lowestBelt >= Self.lowBar - Self.barRadius - Self.tolerance && lowestBelt > 0.44,
                "every belt vertex above y 0.44 (lowest \(lowestBelt))")
        #expect(highestOther < 0.39, "every wheel and peg vertex below y 0.39 (highest \(highestOther))")
        // The hub rises to 0.60 but stays within 0.30 of the axis; every belt starts at a mid radius ≥ 1.35.
        #expect(hubReach <= Self.hubRadius + Self.tolerance, "hub reach \(hubReach)")
        #expect(beltReach > hubReach + 0.50, "belts stay clear of the hub (nearest \(beltReach))")
        // The largest lock: angles π/4 + k π/2 for the 4 geared wheels, signs +1, −1, −1, +1.
        let largest: Level = try Self.largestLevel()
        let snapshot: Snapshot = try SceneCompiler.compile(largest, offsets: largest.startOffsets, tier: 0)
        let inspection: Inspection = Self.inspect(largest, snapshot, label: "largest")
        #expect(inspection.belts.isEmpty, "\(inspection.belts.prefix(3))")
        #expect(inspection.counts[3] == 4)
        let signs: [Int] = [1, -1, -1, 1]
        for (k, wheel) in Self.gearedWheels(largest).enumerated() where k < signs.count {
            #expect(largest.wheels[wheel].sign == signs[k])
            var highest: Double = -1
            for p in Self.part(snapshot, .belt, wheel)?.mesh.positions ?? [] { highest = max(highest, p.y) }
            if signs[k] == 1 {
                #expect(highest <= Self.lowBar + Self.barRadius + Self.tolerance, "belt \(wheel): parallel at 0.48")
            } else {
                #expect(highest > Self.highBar - Self.barRadius - Self.tolerance, "belt \(wheel): crossed bar at 0.60")
            }
        }
    }

    @Test func pegsSitInTheSeams() throws {
        var lines: [String] = []
        for record in Self.sweep { lines += record.inspection.pegs + record.inspection.hub }
        #expect(lines.isEmpty, "\(lines.count): \(lines.prefix(5))")
        #expect(Self.pegReferences.count == 4 && Self.hubReferences.count == 4, "the references build")
        // The stem (radius 0.04) leaves 0.01 to each ring; the head (0.26 … 0.36) is above every ring (≤ 0.18).
        var stemReach: Double = 0
        var headLow: Double = Double.infinity
        for p in Self.pegReferences.first?.positions ?? [] {
            if p.y <= 0.26 { stemReach = max(stemReach, Self.radial(p)) } else { headLow = min(headLow, p.y) }
        }
        #expect(abs(stemReach - 0.04) <= Self.tolerance, "stem radius \(stemReach)")
        #expect(headLow > 0.18, "the head is above the rings (\(headLow))")
    }

    @Test func recordsEqualTheLock() throws {
        var lines: [String] = []
        var checked: Int = 0
        for record in Self.sweep where record.failure == nil {
            lines += record.inspection.records
            checked += 1
        }
        #expect(checked == 800)
        #expect(lines.isEmpty, "\(lines.count): \(lines.prefix(5))")
    }

    // MARK: T-R03G0604-007 — bounded geometry on every tier (US2)

    @Test func everySceneFitsItsTier() throws {
        #expect(LockSceneDetail.table.count == 4)
        for (index, row) in Self.detailRows.enumerated() where index < LockSceneDetail.table.count {
            let detail: LockSceneDetail = LockSceneDetail.table[index]
            let actual: [Int] = [detail.tier, detail.arcSteps, detail.tubeSides, detail.revolutionSegments,
                                 detail.sphereSegments]
            #expect(actual == row, "detail row \(index) (research D6)")
        }
        var budgets: [FamilyBudget] = []
        for tier in 0...3 { budgets.append(try FamilyBudget.round3(.chromaticLogic, tier: tier)) }
        let records: [SceneRecord] = Self.sweep
        #expect(records.count == 800)
        for record in records where record.failure == nil {
            let budget: FamilyBudget = budgets[record.tier]
            #expect(record.vertexCount <= budget.maxVertices, "\(record.label): \(record.vertexCount) vertices")
            #expect(record.drawCalls <= budget.maxDrawCalls, "\(record.label): \(record.drawCalls) draw calls")
            #expect(record.drawCalls == record.keys.count, "\(record.label): one draw call per part")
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
            #expect(tier3.vertexCount < tier0.vertexCount,
                    "\(tier3.label): \(tier3.vertexCount) vs \(tier0.vertexCount) at tier 0")
            #expect(tier3.keys == tier0.keys, "\(tier3.label): same parts")
            #expect(tier3.inspection.counts == tier0.inspection.counts,
                    "\(tier3.label): same blocks, teeth, handles, belts and pegs")
        }
        print("PROBE tier3-ratio \(String(format: "%.3f", largestRatio))")
    }

    @Test func overBudgetStepsDown() throws {
        let entry: Entry = try Self.catalog().entries[0]
        let full: Snapshot = try SceneCompiler.compile(entry.level, offsets: entry.target, tier: 0)
        #expect(full.detailTier == 0)
        let standard: FamilyBudget = try FamilyBudget.round3(.chromaticLogic, tier: 0)
        let tight: FamilyBudget = try FamilyBudget(family: .chromaticLogic, tier: 0,
                                                   maxInstances: standard.maxInstances,
                                                   maxDrawCalls: standard.maxDrawCalls,
                                                   maxVertices: full.vertexCount - 1)
        let stepped: Snapshot = try SceneCompiler.compile(entry.level, offsets: entry.target, tier: 0, budget: tight)
        #expect(stepped.tier == 0)
        #expect(stepped.detailTier == 1, "one vertex over the budget steps down one detail row")
        #expect(stepped.vertexCount <= tight.maxVertices)
        #expect(stepped.vertexCount < full.vertexCount)
        #expect(Self.partKeys(stepped) == Self.partKeys(full), "no part is dropped")
        #expect(stepped.pins == full.pins, "the pin records are kept")
        #expect(stepped.digest != full.digest, "the detail tier is part of the digest")
        for index in 0..<min(stepped.parts.count, full.parts.count) {
            #expect(stepped.parts[index].hues == full.parts[index].hues, "part \(index): the hues are kept")
        }
        let inspection: Inspection = Self.inspect(entry.level, stepped, label: "stepped")
        #expect(inspection.all.isEmpty, "\(inspection.all.prefix(3))")
        #expect(inspection.counts == Self.expectedCounts(entry.level), "no block, tooth, handle, belt or peg dropped")
        let tier1: Snapshot = try SceneCompiler.compile(entry.level, offsets: entry.target, tier: 1)
        #expect(stepped.vertexCount == tier1.vertexCount, "detail row 1 has tier 1's vertex count")
        #expect(stepped.parts == tier1.parts, "detail row 1 gives tier 1's meshes")
    }

    @Test func tooSmallBudgetIsRefused() throws {
        let entry: Entry = try Self.catalog().entries[0]
        let standard: FamilyBudget = try FamilyBudget.round3(.chromaticLogic, tier: 0)
        let tiny: FamilyBudget = try FamilyBudget(family: .chromaticLogic, tier: 0,
                                                  maxInstances: standard.maxInstances,
                                                  maxDrawCalls: standard.maxDrawCalls, maxVertices: 100)
        let refusal: SceneError? = Self.budgetRefusal(entry.level, offsets: entry.target, budget: tiny)
        #expect(refusal?.reasonCode == Self.reasonCode)
        var isBudget: Bool = false
        if case .budget(let tier, let vertices)? = refusal {
            isBudget = true
            #expect(tier == 0, "the refusal names the requested tier")
            #expect(vertices > 100, "the refusal names the smallest detail's vertex count")
        }
        #expect(isBudget, "\(String(describing: refusal))")
    }

    // MARK: T-R03G0604-009 — well-formed meshes (US3)

    @Test func everyPartIsClosed() {
        let records: [SceneRecord] = Self.sweep
        #expect(records.count == 800)
        var open: [String] = []
        var parts: Int = 0
        for record in records {
            parts += record.keys.count
            for line in record.openParts { open.append("\(record.label) \(line)") }
        }
        #expect(open.isEmpty, "\(open.count) open meshes: \(open.prefix(5))")
        print("PROBE scene-closed-parts \(parts)")
    }

    @Test func edgeCaseLevelsAreClosed() throws {
        var open: [String] = []
        var mismatches: [String] = []
        var lowestBelt: Double = Double.infinity
        var highestOther: Double = -Double.infinity
        var largestTier3: Int = 0
        let tier3: FamilyBudget = try FamilyBudget.round3(.chromaticLogic, tier: 3)
        for (level, settings) in try Self.edgeCases() {
            #expect(settings.count == 2, "\(level.id): wheel 1 turns")
            var cache: LockSceneCache = LockSceneCache(level: level)
            for (which, offsets) in settings.enumerated() {
                for tier in 0...3 {
                    let label: String = "\(level.id) setting \(which) tier \(tier)"
                    let snapshot: Snapshot = try cache.snapshot(offsets: offsets, tier: tier)
                    #expect(Self.partKeys(snapshot) == Self.expectedKeys(level), "\(label): parts")
                    let budget: FamilyBudget = try FamilyBudget.round3(.chromaticLogic, tier: tier)
                    #expect(snapshot.vertexCount <= budget.maxVertices, "\(label): \(snapshot.vertexCount) vertices")
                    #expect(snapshot.drawCalls == snapshot.parts.count, "\(label): one draw call per part")
                    #expect(snapshot.detailTier == tier, "\(label): fits its own detail row")
                    open += Self.openParts(snapshot, label: label)
                    let inspection: Inspection = Self.inspect(level, snapshot, label: label)
                    mismatches += inspection.all
                    #expect(inspection.counts == Self.expectedCounts(level), "\(label): \(inspection.counts)")
                    lowestBelt = min(lowestBelt, inspection.lowestBelt)
                    highestOther = max(highestOther, inspection.highestOther)
                    if level.id == "gl-edge-largest" && tier == 3 {
                        largestTier3 = max(largestTier3, snapshot.vertexCount)
                    }
                }
            }
        }
        #expect(open.isEmpty, "\(open.prefix(5))")
        #expect(mismatches.isEmpty, "\(mismatches.count): \(mismatches.prefix(5))")
        // The smallest lock: 2 wheels, no belt, the pins, the hub.
        let smallest: Level = try Self.smallestLevel()
        #expect(Self.expectedKeys(smallest) == ["wheel 0", "wheel 1", "pins 0", "hub 0"])
        // The largest lock: 6 + 4 + 1 + 1 = 12 parts, 72 blocks, 48 teeth, 60 pegs, within tier 3's budget.
        let largest: Level = try Self.largestLevel()
        #expect(Self.expectedKeys(largest).count == 12)
        #expect(Self.expectedCounts(largest) == [72, 48, 1, 4, 60])
        #expect(largestTier3 > 0 && largestTier3 <= tier3.maxVertices, "\(largestTier3) vertices at tier 3")
        // A chain over several rings (wheel 5 on wheel 1) bridges rings 2 … 4 above every wheel and peg.
        #expect(largest.wheels[5].driver == 1)
        #expect(lowestBelt > 0.44 && highestOther < 0.39, "belts \(lowestBelt) above the rest \(highestOther)")
        let snapshot: Snapshot = try SceneCompiler.compile(largest, offsets: largest.startOffsets, tier: 3)
        var low: Double = Double.infinity
        var high: Double = -Double.infinity
        for p in Self.part(snapshot, .belt, 5)?.mesh.positions ?? [] {
            low = min(low, Self.radial(p))
            high = max(high, Self.radial(p))
        }
        #expect(low < Self.inner(2) && high > Self.inner(4) + 0.50, "belt 5 spans rings 2 … 4 (\(low) … \(high))")
        // Neighbouring pegs on seam 0 (12 spokes): axes 2 · 1.05 · sin(π/12) ≈ 0.5435 apart; no two pegs meet.
        let pegs: [Vec3] = Self.part(snapshot, .pins, 0)?.mesh.positions ?? []
        let perPeg: Int = Self.pegReferences.count == 4 ? Self.pegReferences[3].positions.count : 0
        #expect(perPeg > 0 && pegs.count == 60 * perPeg)
        var closest: Double = Double.infinity
        if perPeg > 0 && pegs.count == 60 * perPeg {
            for spoke in 0..<12 {
                let next: Int = (spoke + 1) % 12
                for i in 0..<perPeg {
                    let p: Vec3 = pegs[spoke * perPeg + i]
                    for k in 0..<perPeg {
                        let q: Vec3 = pegs[next * perPeg + k]
                        let dx: Double = p.x - q.x
                        let dz: Double = p.z - q.z
                        closest = min(closest, (dx * dx + dz * dz).squareRoot())
                    }
                }
            }
        }
        let axes: Double = 2 * 1.05 * sin(Double.pi / 12)
        #expect(axes > 0.54)
        #expect(closest >= axes - 2 * 0.07 - Self.tolerance, "neighbouring pegs \(closest) apart")
        // A fixed wheel other than the core: low, blocks only, offset 0 in every setting.
        let ring: Level = try Self.fixedRingLevel()
        #expect(ring.wheels[3].kind == .fixed)
        for (level, settings) in try Self.edgeCases() where level.id == ring.id {
            for offsets in settings { #expect(offsets.wheels[3] == 0, "the fixed ring never turns") }
        }
        print("PROBE scene-largest-shape-vertices tier3 \(largestTier3)")
    }

    // MARK: T-R03G0604-011 — the same scene everywhere, separate from the truth (US4)

    @Test func digestsArePinned() throws {
        let curriculum: LockCurriculum = try Self.catalog()
        var seen: Set<String> = []
        for index in Self.pinnedIndices {
            let entry: Entry = curriculum.entries[index]
            let id: String = entry.level.id
            #expect(id == String(format: "gl-%03d", index + 1))
            let snapshot: Snapshot = try SceneCompiler.compile(entry.level, offsets: entry.target, tier: 0)
            let again: Snapshot = try SceneCompiler.compile(entry.level, offsets: entry.target, tier: 0)
            let digest: String = snapshot.digest
            print("PROBE scene-digest \(id) \(digest)")
            #expect(digest.count == 64)
            #expect(snapshot == again, "\(id): compiling twice gives an equal snapshot")
            #expect(digest == again.digest)
            #expect(digest == Self.expectedDigest(snapshot), "\(id): the digest of research D7")
            seen.insert(digest)
            let pinned: String = Self.pinnedDigests[id] ?? "RECORD"
            if pinned != "RECORD" {
                #expect(digest == pinned, "\(id): pinned scene digest")
            }
        }
        #expect(seen.count == Self.pinnedIndices.count, "distinct digests")
    }

    @Test func replayGivesOneDigestPerStep() throws {
        let entry: Entry = try Self.catalog().entries[20]
        #expect(entry.level.id == "gl-021")
        let puzzle: Puzzle = Puzzle(level: entry.level)
        var passes: [[String]] = []
        for _ in 0..<2 {
            var offsets: LockOffsets = puzzle.start
            var digests: [String] = []
            for move in entry.turns {
                guard let next = puzzle.apply(move, to: offsets) else {
                    Issue.record("gl-021 turn \(move) refused")
                    break
                }
                offsets = next
                let snapshot: Snapshot = try SceneCompiler.compile(entry.level, offsets: offsets, tier: 0)
                digests.append(snapshot.digest)
            }
            #expect(offsets == entry.target, "gl-021's witness reaches its target")
            passes.append(digests)
        }
        #expect(passes[0].count == entry.turns.count, "one digest per step")
        #expect(passes[0] == passes[1], "the replay gives the same digest list twice")
        print("PROBE scene-replay-steps \(passes[0].count)")
    }

    @Test func compilingLeavesThePlayStateUnchanged() throws {
        let entry: Entry = try Self.catalog().entries[0]
        var play: GradientLocksmithPlay = GradientLocksmithPlay(level: entry.level)
        if let wheel = entry.level.freeWheels.first {
            _ = play.apply(.turn(wheel: wheel, direction: 1, control: GradientLocksmithAction.controlID(wheel: wheel),
                                 tick: 1))
        }
        let before: GradientLocksmithState = play.state
        let fingerprint: String = play.state.fingerprint
        let levelFingerprint: String = play.level.fingerprint
        for tier in 0...3 {
            _ = try SceneCompiler.compile(play.level, offsets: play.state.offsets, tier: tier)
        }
        var cache: LockSceneCache = LockSceneCache(level: play.level)
        _ = try cache.snapshot(offsets: play.state.offsets, tier: 0)
        _ = try cache.snapshot(offsets: entry.target, tier: 0)
        _ = Self.compileRefusal(play.level, offsets: play.state.offsets, tier: 4)
        #expect(play.state == before, "the state is unchanged")
        #expect(play.state.fingerprint == fingerprint, "the state fingerprint is unchanged")
        #expect(play.level == entry.level, "the level is unchanged")
        #expect(play.level.fingerprint == levelFingerprint, "the level fingerprint is unchanged")
    }

    @Test func cacheEqualsCompileAndReuses() throws {
        let curriculum: LockCurriculum = try Self.catalog()
        // gl-021, or the first later level whose witness has at least 3 turns.
        var chosen: Entry? = nil
        for entry in curriculum.entries where entry.index >= 20 && entry.turns.count >= 3 {
            chosen = entry
            break
        }
        guard let entry = chosen else {
            Issue.record("no curriculum level from gl-021 on has a witness of 3 or more turns")
            return
        }
        let level: Level = entry.level
        let puzzle: Puzzle = Puzzle(level: level)
        // The build keys of research D9: a wheel ring per (row, wheel, offset).
        var wheelKeys: Set<String> = []
        func note(_ offsets: LockOffsets, row: Int) {
            for wheel in 0..<offsets.wheels.count { wheelKeys.insert("\(row) \(wheel) \(offsets.wheels[wheel])") }
        }
        var cache: LockSceneCache = LockSceneCache(level: level)
        var offsets: LockOffsets = level.startOffsets
        let first: Snapshot = try cache.snapshot(offsets: offsets, tier: 0)
        note(offsets, row: 0)
        let compiledFirst: Snapshot = try SceneCompiler.compile(level, offsets: offsets, tier: 0)
        #expect(first == compiledFirst, "the cache equals compile")
        #expect(cache.levelBuilds == 1, "one level build for row 0")
        #expect(cache.wheelBuilds == level.wheels.count, "one ring per wheel")
        let again: Snapshot = try cache.snapshot(offsets: offsets, tier: 0)
        #expect(again == first)
        #expect(cache.levelBuilds == 1 && cache.wheelBuilds == level.wheels.count, "a repeat builds nothing")
        var previous: Snapshot = first
        for change in 0..<3 {
            let move: LockMove = entry.turns[change]
            guard let next = puzzle.apply(move, to: offsets) else {
                Issue.record("\(level.id) turn \(change) refused")
                return
            }
            let old: LockOffsets = offsets
            offsets = next
            note(offsets, row: 0)
            let cached: Snapshot = try cache.snapshot(offsets: offsets, tier: 0)
            let compiled: Snapshot = try SceneCompiler.compile(level, offsets: offsets, tier: 0)
            #expect(cached == compiled, "change \(change): the cache equals compile")
            #expect(cached.digest == compiled.digest)
            #expect(cache.levelBuilds == 1, "change \(change): the level parts are reused")
            #expect(cache.wheelBuilds == wheelKeys.count, "change \(change): only new (wheel, offset) rings are built")
            for index in 0..<min(previous.parts.count, cached.parts.count) {
                let before: LockScenePart = previous.parts[index]
                let after: LockScenePart = cached.parts[index]
                let name: String = "change \(change): \(before.kind.rawValue) \(before.index)"
                if before.kind == .wheel {
                    let moved: Bool = old.wheels[before.index] != offsets.wheels[before.index]
                    #expect((before.mesh != after.mesh) == moved, "\(name) changes only with its offset")
                } else {
                    #expect(before.mesh == after.mesh, "\(name) keeps its mesh")
                }
            }
            previous = cached
        }
        // Back to the start offsets: everything is cached already.
        let wheelCount: Int = cache.wheelBuilds
        let back: Snapshot = try cache.snapshot(offsets: level.startOffsets, tier: 0)
        #expect(back == first, "back at the start offsets")
        #expect(cache.wheelBuilds == wheelCount && cache.levelBuilds == 1, "offsets seen before are reused")
        // Each further row builds its level parts once.
        for tier in 1...3 {
            note(entry.target, row: tier)
            let cached: Snapshot = try cache.snapshot(offsets: entry.target, tier: tier)
            let compiled: Snapshot = try SceneCompiler.compile(level, offsets: entry.target, tier: tier)
            #expect(cached == compiled, "tier \(tier): the cache equals compile")
            #expect(cache.levelBuilds == 1 + tier, "tier \(tier): one level build per row")
            #expect(cache.wheelBuilds == wheelKeys.count, "tier \(tier): rings per row")
        }
        print("PROBE scene-cache \(level.id) levelBuilds \(cache.levelBuilds) wheelBuilds \(cache.wheelBuilds)")
    }

    @Test func refusals() throws {
        let level: Level = try Self.fixedRingLevel()
        // Wheels: 0 fixed, 1 free, 2 geared on 1 (−1), 3 fixed; S = 4. Turning wheel 1 by +1 gives [0, 1, 3, 0].
        let reachable: [Int] = [0, 1, 3, 0]
        struct Case {
            let label: String
            let offsets: [Int]
            let tier: Int
            let expected: GradientLocksmithSceneError
        }
        let cases: [Case] = [
            Case(label: "tier -1", offsets: reachable, tier: -1, expected: .tier(-1)),
            Case(label: "tier 4", offsets: reachable, tier: 4, expected: .tier(4)),
            Case(label: "tier before offsets", offsets: [0, 1], tier: 4, expected: .tier(4)),
            Case(label: "too few offsets", offsets: [0, 1, 3], tier: 0, expected: .offsets(wheel: -1, reason: "count")),
            Case(label: "too many offsets", offsets: [0, 1, 3, 0, 0], tier: 0,
                 expected: .offsets(wheel: -1, reason: "count")),
            Case(label: "count before range", offsets: [0, 9, 9], tier: 0,
                 expected: .offsets(wheel: -1, reason: "count")),
            Case(label: "offset of S", offsets: [0, 4, 0, 0], tier: 0, expected: .offsets(wheel: 1, reason: "range")),
            Case(label: "negative offset", offsets: [0, 0, -1, 0], tier: 0,
                 expected: .offsets(wheel: 2, reason: "range")),
            Case(label: "turned core", offsets: [1, 0, 0, 0], tier: 0, expected: .offsets(wheel: 0, reason: "fixed")),
            Case(label: "turned fixed ring", offsets: [0, 0, 0, 2], tier: 0,
                 expected: .offsets(wheel: 3, reason: "fixed")),
            Case(label: "wheels in order", offsets: [1, 4, 0, 0], tier: 0,
                 expected: .offsets(wheel: 0, reason: "fixed")),
            Case(label: "range before a later fixed", offsets: [0, 4, 0, 2], tier: 0,
                 expected: .offsets(wheel: 1, reason: "range")),
            Case(label: "unreachable geared offset", offsets: [0, 1, 0, 0], tier: 0,
                 expected: .offsets(wheel: -1, reason: "unreachable")),
            Case(label: "fixed before unreachable", offsets: [0, 1, 0, 3], tier: 0,
                 expected: .offsets(wheel: 3, reason: "fixed")),
        ]
        for check in cases {
            let offsets: LockOffsets = LockOffsets(wheels: check.offsets)
            let refusal: SceneError? = Self.compileRefusal(level, offsets: offsets, tier: check.tier)
            let cached: SceneError? = Self.cacheRefusal(level, offsets: offsets, tier: check.tier)
            #expect(refusal == check.expected, "\(check.label): \(String(describing: refusal))")
            #expect(refusal?.reasonCode == Self.reasonCode, "\(check.label): reason code")
            #expect(cached == refusal, "\(check.label): the cache refuses the same way")
            #expect(cached?.reasonCode == Self.reasonCode, "\(check.label): cache reason code")
        }
        #expect(cases.count >= 5)
        #expect(Self.turned(level, level.startOffsets, wheel: 1, direction: 1) == LockOffsets(wheels: reachable))
        let accepted: SceneError? = Self.compileRefusal(level, offsets: LockOffsets(wheels: reachable), tier: 0)
        #expect(accepted == nil, "reachable offsets compile: \(String(describing: accepted))")
        let start: SceneError? = Self.compileRefusal(level, offsets: level.startOffsets, tier: 3)
        #expect(start == nil, "the start offsets compile: \(String(describing: start))")
    }

    @Test func probeCompileTimeOfTheLargestLevel() throws {
        let entry: Entry = try Self.catalog().entries[Self.largestIndex]
        #expect(entry.level.id == "gl-082")
        #expect(entry.level.wheels.count == 6 && entry.level.sectors == 12)
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let snapshot: Snapshot = try SceneCompiler.compile(entry.level, offsets: entry.target, tier: 0)
        let elapsed: Duration = clock.now - started
        let milliseconds: Double = (Double(elapsed.components.seconds)
            + Double(elapsed.components.attoseconds) / 1e18) * 1_000
        print("PROBE scene-compile-ms \(entry.level.id) \(String(format: "%.3f", milliseconds)) "
              + "vertices \(snapshot.vertexCount)")
        #expect(snapshot.parts.count == Self.expectedKeys(entry.level).count)
    }
}
