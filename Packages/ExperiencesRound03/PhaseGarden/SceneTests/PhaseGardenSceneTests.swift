// PhaseGardenSceneTests — feature R03-G21-04 T-R03G2104-017, 020, 022, 024, 025, 026 and 027 (agent C)
// (FR-R03G2104-001 … 012; SC-R03G2104-001 … 005, 007, 008; spec US1 … US4, edge cases, counterexamples 1 … 3;
// contracts/scene.md §3 … §6, §8; research D1 … D14). The fixtures, the scene written again from the spec
// (`BloomSceneModel`) and the shared walks are in PhaseGardenSceneFixtures.swift. This file adds two more shared
// statics, each computed once per process, in parallel, stored by index, no mesh kept:
// - `knownRows`: the fifteen named scenes of tasks.md §Fixtures on all four tiers, shapes rebuilt on every row (the
//   sixteenth line of that table, the rules bound, is `rulesBoundFitsEveryTier`'s);
// - `shots`: scenes of the ten fixtures at chosen ticks, taken apart into their merged shapes and measured (height,
//   radii, centre, direction) against the spec's numbers, without any shared builder.
//
// Expected numbers are the g2104 model's (`.autonomy/private/lead-scripts/g2104`, prediction digest 010f56a3…), never
// the Swift output. No test asserts a time.
//
// The RECORD rule (tasks.md §RECORD rule, research D11): `pinnedDigests` starts as "RECORD"; `digestsArePinned` prints
// `PROBE scene-digest <id> <hex>` and compares only with a recorded pin; `PhaseGardenScenePinSetTests` fails while a
// pin reads "RECORD". Neither reads `sweep`.
//
// The table at the end of the file maps the fifteen reasons that cannot fire (research D13) to their tests.
import Dispatch
import Foundation
import PhaseGardenCore
import Testing
import VisualCoreMath
import VisualCoreScenes
import VisualCoreSimulation
@testable import PhaseGardenScene

/// One named scene of tasks.md §Fixtures with the model's values.
struct BloomKnownScene: Sendable {
    /// The level id.
    let id: String
    /// "start", "target", "edit-1" (after the first stored edit) or "synced" (fx-small's `020202`).
    let label: String
    /// The loop's line.
    let line: String
    /// The focus tick.
    let tick: Int
    /// The number of parts.
    let parts: Int
    /// Vertices on rows 0 … 3.
    let vertices: [Int]
    /// Triangles on rows 0 … 3.
    let triangles: [Int]
    /// The judgement text.
    let judgement: String
    /// The records digest.
    let digest: String
}

/// A run of consecutive vertices of a part: one of the shapes merged into it.
struct BloomPiece {
    /// The positions.
    let points: ArraySlice<Vec3>

    /// The least coordinates.
    var low: Vec3 {
        var v: Vec3 = Vec3(Double.infinity, Double.infinity, Double.infinity)
        for p in points { v = Vec3(min(v.x, p.x), min(v.y, p.y), min(v.z, p.z)) }
        return v
    }

    /// The greatest coordinates.
    var high: Vec3 {
        var v: Vec3 = Vec3(-Double.infinity, -Double.infinity, -Double.infinity)
        for p in points { v = Vec3(max(v.x, p.x), max(v.y, p.y), max(v.z, p.z)) }
        return v
    }

    /// The centre of the bounding box.
    var centre: Vec3 { (low + high) * 0.5 }

    /// The mean of the positions (the centre of a prism over a regular polygon).
    var mean: Vec3 {
        var sum: Vec3 = Vec3(0, 0, 0)
        for p in points { sum = sum + p }
        return sum * (1 / Double(max(1, points.count)))
    }

    /// The least and greatest horizontal distance of a position from the vertical axis through `c`.
    func radii(about c: Vec3) -> (inner: Double, outer: Double) {
        var inner: Double = Double.infinity
        var outer: Double = 0
        for p in points {
            let dx: Double = p.x - c.x
            let dz: Double = p.z - c.z
            let distance: Double = (dx * dx + dz * dz).squareRoot()
            inner = min(inner, distance)
            outer = max(outer, distance)
        }
        return (inner, outer)
    }
}

/// What the measured scenes showed: the failed measurements, "<category>: <text>", and how often each case was met.
struct BloomShotReport: Sendable {
    /// The failed measurements.
    var lines: [String] = []
    /// The measured cases by name.
    var tally: [String: Int] = [:]

    /// Counts one case.
    mutating func met(_ name: String) { tally[name, default: 0] += 1 }

    /// Records a failed measurement.
    mutating func need(_ ok: Bool, _ line: @autoclosure () -> String) {
        if !ok { lines.append(line()) }
    }
}

/// The scene compiler's tests (R03-G21-04).
@Suite struct PhaseGardenSceneTests {
    typealias Compiler = PhaseGardenSceneCompiler
    typealias Level = PhaseGardenLevel
    typealias Scene = BloomSceneSnapshot
    typealias SceneError = PhaseGardenSceneError
    typealias Fixtures = BloomSceneFixtures
    typealias Model = BloomSceneModel

    /// The sync ticks of the five still levels (`BloomSceneFixtures.pinnedIndices`) at their targets.
    static let stillTicks: [Int] = [3, 4, 6, 10, 8]
    /// The scene digests of the five still levels at their targets and sync ticks, tier 0 (RECORD rule).
    static let pinnedDigests: [String: String] = [
        "pg-001": "b978d477967d0762c2eb90181966defa039e10393fc2b2e7c23b4314d4437f7f",
        "pg-021": "df69d7b24675308ad2caa3e2bfb735ce2f76e4daa048e87988498a34f69598ea",
        "pg-041": "b0967088e692729ce12b8d1ad48f6114da5e09c574d2efe8fe64203fd1b398d6",
        "pg-061": "4539316c792d12e80628bb28c18732bab93809269688d5d68ccf1cc63e0fd1d5",
        "pg-081": "e1a38993ccb8436b3e586f5f87d377e71d5c4c5f304e3101f60f388e92e4d9f4",
    ]
    /// "Temporal puzzles" per tier: instances, draw calls, vertices (BatchPlanner.swift:118–121).
    static let budgets: [[Int]] = [[4_096, 48, 196_608], [2_457, 48, 117_964], [1_433, 48, 68_812],
                                   [819, 48, 39_321]]

    // MARK: Named scenes (the model's out.txt)

    static let known: [BloomKnownScene] = [
        BloomKnownScene(id: "pg-001", label: "target", line: "222", tick: 3, parts: 8,
                        vertices: [3_267, 2_707, 1_867, 1_563], triangles: [3_792, 3_200, 1_952, 1_616],
                        judgement: "synced:3",
                        digest: "bfbf205a6aca0cd96e804ba455826ebea4004e998f3a96dc2ec77f762794e14d"),
        BloomKnownScene(id: "pg-021", label: "target", line: "0223", tick: 4, parts: 10,
                        vertices: [4_868, 3_872, 2_774, 2_186], triangles: [5_728, 4_548, 2_932, 2_216],
                        judgement: "synced:4",
                        digest: "8c35b7c69e40c216b69180f8e12611174f1a29b0eb10b3c9bbffc785495e80d2"),
        BloomKnownScene(id: "pg-041", label: "target", line: "30311", tick: 6, parts: 11,
                        vertices: [6_108, 4_860, 3_472, 2_740], triangles: [7_248, 5_736, 3_656, 2_744],
                        judgement: "synced:6",
                        digest: "ac2ebe7cabcce931f8540093128e8e9af9e957f1853088726b9daeb9cb9b8652"),
        BloomKnownScene(id: "pg-061", label: "target", line: "2113111", tick: 10, parts: 11,
                        vertices: [8_437, 6_765, 4_797, 3_841], triangles: [9_664, 7_760, 4_820, 3_692],
                        judgement: "synced:10",
                        digest: "3c866448da089904117852c26b394ef6761e01df6fdfc198848dee176f232b51"),
        BloomKnownScene(id: "pg-081", label: "target", line: "32333333", tick: 8, parts: 11,
                        vertices: [8_323, 6_567, 4_593, 3_577], triangles: [9_964, 7_840, 4_852, 3_584],
                        judgement: "synced:8",
                        digest: "cb658e55954de2f3f25f2fd214bd1be0cba065a69a7442315011f38da22523d3"),
        BloomKnownScene(id: "pg-096", label: "target", line: "22222113", tick: 14, parts: 11,
                        vertices: [9_887, 7_799, 5_487, 4_263], triangles: [11_904, 9_328, 5_796, 4_244],
                        judgement: "synced:14",
                        digest: "3b642e22e1cd4eba66623776c9a7a76b5f19ae2cc7dbf71cee2c8a042e2cfbf0"),
        BloomKnownScene(id: "pg-018", label: "start", line: "120", tick: 2, parts: 8,
                        vertices: [2_682, 2_170, 1_554, 1_274], triangles: [3_072, 2_512, 1_604, 1_284],
                        judgement: "wilted:2:1",
                        digest: "a421530ec93454d04756eaa8f9016ec9b71bcb8c4b0215e439298096242dbfa8"),
        BloomKnownScene(id: "pg-042", label: "target", line: "22212", tick: 7, parts: 11,
                        vertices: [6_440, 5_172, 3_616, 2_904], triangles: [7_380, 5_976, 3_672, 2_852],
                        judgement: "synced:7",
                        digest: "c3f8e66ae909f4f8ba96a8a36e3fa4321440c9de24e18c6da3f7e96221c84ca7"),
        BloomKnownScene(id: "pg-022", label: "start", line: "2032", tick: 5, parts: 10,
                        vertices: [4_215, 3_343, 2_429, 1_933], triangles: [4_736, 3_760, 2_436, 1_860],
                        judgement: "wilted:5:1",
                        digest: "472c074da5b3222cc741ce635ae0dd181b545fee0c496c9e6be9e219e87c4ad0"),
        BloomKnownScene(id: "pg-022", label: "edit-1", line: "2332", tick: 4, parts: 10,
                        vertices: [4_114, 3_242, 2_388, 1_892], triangles: [4_556, 3_580, 2_352, 1_776],
                        judgement: "wilted:4:2",
                        digest: "4003936c67651399a717ef63f7976d9fd125d241f6ccba579feeecafb551617b"),
        BloomKnownScene(id: "r03-g21-fx-small", label: "start", line: "010101", tick: 8, parts: 11,
                        vertices: [7_849, 6_609, 4_349, 3_681], triangles: [9_224, 7_960, 4_392, 3_680],
                        judgement: "wilted:8:2",
                        digest: "2101368debaba621c07752508344142056688792c7805a4e58f9780e343774b7"),
        BloomKnownScene(id: "r03-g21-fx-small", label: "synced", line: "020202", tick: 8, parts: 11,
                        vertices: [8_246, 7_006, 4_506, 3_838], triangles: [9_908, 8_644, 4_692, 3_980],
                        judgement: "synced:8",
                        digest: "2b4ce48add3b126d95e3e00b419a81e21f1fb70509916b545ade9bc1d8396327"),
        BloomKnownScene(id: "r03-g21-cx-wilt", label: "start", line: "00", tick: 1, parts: 9,
                        vertices: [2_618, 2_226, 1_528, 1_308], triangles: [3_296, 2_816, 1_692, 1_412],
                        judgement: "impossible",
                        digest: "f23cab42bdcdce3d74190da89cc4e21a7f00736b571562010c92cb538eb12fde"),
        BloomKnownScene(id: "r03-g21-locked", label: "start", line: "22102", tick: 1, parts: 11,
                        vertices: [9_384, 8_008, 5_138, 4_318], triangles: [12_444, 10_628, 5_792, 4_688],
                        judgement: "wilted:1:1",
                        digest: "39353b4fc9e854e86b36b88dd43d4ab3878cb1bd1381813fb6754951b35bf9e1"),
        BloomKnownScene(id: "r03-g21-wide", label: "start", line: "00000000", tick: 43, parts: 13,
                        vertices: [26_620, 24_140, 13_760, 12_424], triangles: [35_828, 33_300, 15_592, 14_168],
                        judgement: "wilted:43:3",
                        digest: "a8d61b72674fb0e56b8be1b3e7a905b0cbdcb1baa5acb47ead9059ae7e843b3a"),
    ]

    /// The level and loop of a named scene, or nil when the catalog or a fixture is missing.
    static func subject(_ scene: BloomKnownScene) -> (level: Level, gusts: GustLoop)? {
        for (index, entry) in Fixtures.entries.enumerated() where entry.level.id == scene.id {
            switch scene.label {
            case "start": return (entry.level, entry.level.startGusts)
            case "target": return (entry.level, entry.target)
            default:
                let loops: [GustLoop] = Fixtures.witnesses[index]
                return loops.count > 1 ? (entry.level, loops[1]) : nil
            }
        }
        for level in (try? Fixtures.all()) ?? [] where level.id == scene.id {
            return (level, scene.label == "synced" ? Fixtures.fxSmallSolution : level.startGusts)
        }
        return nil
    }

    /// The named scenes' rows, tiers 0 … 3, in the order of ``known``; shapes rebuilt on every row.
    static let knownRows: [[BloomSweepRow]] = buildKnownRows()

    /// One job per named scene.
    static func buildKnownRows() -> [[BloomSweepRow]] {
        let box: BloomIndexBox<[BloomSweepRow]> = BloomIndexBox(count: known.count)
        DispatchQueue.concurrentPerform(iterations: known.count) { (index: Int) in
            guard let subject = subject(known[index]) else { return }
            let truth: BloomSceneTruth = Model.truth(subject.level, subject.gusts)
            var checked: BloomCheckedParts = BloomCheckedParts()
            var rows: [BloomSweepRow] = []
            for tier in 0...3 {
                rows.append(Fixtures.row(subject.level, subject.gusts, label: known[index].label, tick: truth.focus,
                                         tier: tier, truth, shapes: true, &checked))
            }
            box.set(index, rows)
        }
        return box.all()
    }

    // MARK: Helpers

    /// The mismatch lines of `rows` in one category.
    static func lines(_ rows: [BloomSweepRow], _ category: String) -> [String] {
        var found: [String] = []
        for row in rows {
            for line in row.mismatches where line.hasPrefix(category + ":") { found.append(line) }
        }
        return found
    }

    /// The compile failures of `rows`.
    static func failures(_ rows: [BloomSweepRow]) -> [String] {
        var found: [String] = []
        for row in rows {
            if let failure = row.failure { found.append("\(row.id) \(row.line) t\(row.tick) \(row.tier): \(failure)") }
        }
        return found
    }

    /// Requires no mismatch of `category` in the 800 focus, the 1,696 tick and the named scenes.
    static func expectNone(_ category: String) {
        let named: [BloomSweepRow] = knownRows.flatMap { $0 }
        for rows in [Fixtures.sweep, Fixtures.tickSweep, named] {
            let found: [String] = lines(rows, category)
            #expect(found.isEmpty, "\(found.count) \(category): \(found.prefix(3))")
            let failed: [String] = failures(rows)
            #expect(failed.isEmpty, "\(failed.count) failed: \(failed.prefix(3))")
        }
        #expect(Fixtures.sweep.count == 800 && Fixtures.tickSweep.count == 1_696 && named.count == 4 * known.count)
    }

    /// Requires that the measured scenes gave no line of `category` and met every case of `cases`.
    static func expectMeasured(_ category: String, cases: [String]) {
        var found: [String] = []
        for line in shots.lines where line.hasPrefix(category + ":") { found.append(line) }
        #expect(found.isEmpty, "\(found.count) \(category): \(found.prefix(3))")
        for name in cases { #expect((shots.tally[name] ?? 0) > 0, "no measured scene shows \(name)") }
    }

    /// The refusal of `compile`, or nil.
    static func refusal(_ level: Level, _ gusts: GustLoop, tick: Int, tier: Int) -> SceneError? {
        do throws(SceneError) {
            _ = try Compiler.compile(level, gusts: gusts, tick: tick, tier: tier)
            return nil
        } catch {
            return error
        }
    }

    /// The letters of `kinds=`: g, l, p, f<k>, t<k>, c, v.
    static func codes(_ row: BloomSweepRow) -> String {
        var texts: [String] = []
        for (position, kind) in row.kinds.enumerated() {
            switch kind {
            case .ground: texts.append("g")
            case .loop: texts.append("l")
            case .pollen: texts.append("p")
            case .flower: texts.append("f\(row.indices[position])")
            case .trail: texts.append("t\(row.indices[position])")
            case .cursor: texts.append("c")
            case .verdict: texts.append("v")
            }
        }
        return texts.joined(separator: ",")
    }

    /// SHA-256 hex of `text`.
    static func sha(_ text: String) -> String { StableHash.sha256Hex(Array(text.utf8)) }

    /// The catalog index of `id` "pg-NNN".
    static func index(_ id: String) throws -> Int {
        try #require(Fixtures.entries.firstIndex { $0.level.id == id }, "no entry \(id)")
    }

    /// The entry of `id` "pg-NNN".
    static func entry(_ id: String) throws -> PhaseGardenCurriculumEntry { Fixtures.entries[try index(id)] }

    // MARK: Measured scenes

    /// The measured scenes: per fixture its start at ticks 0, 1, the focus, the next and H; fx-small's `020202` at 8,
    /// 12, 13 and 24; pg-022 at `2332` and pg-042's target at their counterexample ticks. The tier cycles through
    /// 0 … 3 in that order.
    static let shots: BloomShotReport = buildShots()

    /// One job per scene; the reports are joined in scene order.
    static func buildShots() -> BloomShotReport {
        var jobs: [(level: Level, gusts: GustLoop, tick: Int)] = []
        for level in (try? Fixtures.all()) ?? [] {
            let focus: Int = Model.truth(level, level.startGusts).focus
            var ticks: Set<Int> = [0, 1, level.horizon]
            ticks.insert(focus)
            ticks.insert(min(focus + 1, level.horizon))
            for tick in ticks.sorted() { jobs.append((level, level.startGusts, tick)) }
            if level.id == "r03-g21-fx-small" {
                for tick in [8, 12, 13, 24] { jobs.append((level, Fixtures.fxSmallSolution, tick)) }
            }
        }
        for (index, entry) in Fixtures.entries.enumerated() {
            let loops: [GustLoop] = Fixtures.witnesses[index]
            if entry.level.id == "pg-022" && loops.count > 1 { jobs.append((entry.level, loops[1], 1)) }
            if entry.level.id == "pg-042" { jobs.append((entry.level, entry.target, 7)) }
        }
        let work: [(level: Level, gusts: GustLoop, tick: Int)] = jobs
        let box: BloomIndexBox<BloomShotReport> = BloomIndexBox(count: work.count)
        DispatchQueue.concurrentPerform(iterations: work.count) { (index: Int) in
            box.set(index, measure(work[index].level, work[index].gusts, tick: work[index].tick, tier: index % 4))
        }
        var joined: BloomShotReport = BloomShotReport()
        for report in box.all() {
            joined.lines += report.lines
            for (name, count) in report.tally { joined.tally[name, default: 0] += count }
            joined.met("scene")
        }
        return joined
    }

    /// Compiles one scene and measures every shape of every part.
    static func measure(_ level: Level, _ gusts: GustLoop, tick: Int, tier: Int) -> BloomShotReport {
        var report: BloomShotReport = BloomShotReport()
        let name: String = "\(level.id) \(gusts.line) t\(tick) tier \(tier)"
        let truth: BloomSceneTruth = Model.truth(level, gusts)
        let scene: Scene
        do {
            scene = try Compiler.compile(level, gusts: gusts, tick: tick, tier: tier)
        } catch {
            report.lines.append("layout: \(name): \(error)")
            return report
        }
        let bed: Double = 2.40 + 0.40 * Double(level.horizon) + 0.60
        for part in scene.parts {
            let sizes: [Int] = pieceSizes(level, gusts, part, tick: tick, row: scene.detailTier, truth)
            guard sizes.reduce(0, +) == part.mesh.positions.count else {
                report.lines.append("\(part.kind.rawValue): \(name): \(part.mesh.positions.count) vertices")
                continue
            }
            var pieces: [BloomPiece] = []
            var start: Int = 0
            for size in sizes {
                pieces.append(BloomPiece(points: part.mesh.positions[start..<(start + size)]))
                start += size
            }
            let label: String = "\(part.kind.rawValue): \(name) \(part.index)"
            for piece in pieces {
                report.need(piece.radii(about: Vec3(0, 0, 0)).outer <= bed + 1e-9, "layout: \(name) past the bed")
            }
            switch part.kind {
            case .ground:
                report.need(near(pieces[0].low, Vec3(-bed, 0, -bed)) && near(pieces[0].high, Vec3(bed, 0.10, bed)),
                            "layout: \(name) bed")
            case .loop: measureLoop(level, gusts, pieces, label, &report)
            case .pollen: measurePollen(level, pieces, label, &report)
            case .flower: measureFlower(level, part.index, truth.ticks[tick], pieces, label, name, &report)
            case .trail: measureTrail(level, part.index, truth, pieces, label, name, &report)
            case .cursor: measureCursor(level, tick, pieces, label, &report)
            case .verdict: measureVerdict(level, truth, pieces, label, &report)
            }
        }
        return report
    }

    /// Whether two points lie within 1e-9 componentwise.
    static func near(_ a: Vec3, _ b: Vec3) -> Bool { Model.near(a, b) }

    /// Whether two values lie within 1e-9.
    static func near(_ a: Double, _ b: Double) -> Bool { Model.near(a, b) }

    /// The vertex counts of the shapes of one part in merge order, every sector on its own (research D2).
    static func pieceSizes(_ level: Level, _ gusts: GustLoop, _ part: BloomScenePart, tick: Int, row: Int,
                           _ truth: BloomSceneTruth) -> [Int] {
        let key: BloomPartKey = BloomPartKey(kind: part.kind, index: part.index)
        // The pip ring follows the stem, the petals, the tag and, on a bloom, the corolla.
        let pips: Int = truth.ticks[tick].bloomed.contains(part.index) ? 4 : 3
        var sizes: [Int] = []
        for (position, shape) in Model.shapeCounts(level, gusts, key, tick: tick, row: row, truth).enumerated() {
            var sectors: Int = 1
            if part.kind == .loop && position == 0 { sectors = level.loop }
            if part.kind == .flower && position == 1 { sectors = level.periods[part.index] }
            if part.kind == .flower && position == pips { sectors = level.stamina[part.index] }
            for _ in 0..<sectors { sizes.append(shape.v / sectors) }
        }
        return sizes
    }

    /// Sector `j` of `count` about `base`: radii, height and direction. The direction is the angle of every vertex from
    /// ray j, from −0.8 π ÷ count to +0.8 π ÷ count (share 0.8); the vertex mean would not name the ray of a single
    /// sector, which spans 288°.
    static func sectorIs(_ piece: BloomPiece, _ j: Int, of count: Int, about base: Vec3, inner: Double, outer: Double,
                         height: Double) -> Bool {
        let radii: (inner: Double, outer: Double) = piece.radii(about: base)
        let ray: Vec3 = Model.spoke(j, of: count, radius: 1, y: 0)
        var least: Double = Double.infinity
        var most: Double = -Double.infinity
        for p in piece.points {
            let dx: Double = p.x - base.x
            let dz: Double = p.z - base.z
            let angle: Double = atan2(ray.x * dz - ray.z * dx, ray.x * dx + ray.z * dz)
            least = min(least, angle)
            most = max(most, angle)
        }
        let half: Double = 0.8 * Double.pi / Double(count)
        return near(piece.low.y, base.y) && near(piece.high.y, base.y + height) && near(radii.outer, outer)
            && near(radii.inner, inner) && near(least, -half) && near(most, half)
    }

    /// The flat glyph `shape` (0 a 12-gon, 1 a triangle, 2 a square, 3 a diamond) at `centre`.
    static func glyphIs(_ piece: BloomPiece, _ shape: Int, at centre: Vec3, radius: Double, depth: Double) -> Bool {
        let points: [Int] = [12, 3, 4, 4]
        let widths: [Double] = [1, 3.0.squareRoot() / 2, 1 / 2.0.squareRoot(), 1]
        return piece.points.count == 6 * points[shape] && near(piece.mean, centre)
            && near(piece.high.y - piece.low.y, depth) && near(piece.radii(about: centre).outer, radius)
            && near(piece.high.x - centre.x, radius * widths[shape])
    }

    /// A sphere of `radius` at `centre`.
    static func sphereIs(_ piece: BloomPiece, at centre: Vec3, radius: Double) -> Bool {
        near(piece.centre, centre) && near(piece.high.y - piece.low.y, 2 * radius)
            && piece.radii(about: centre).outer <= radius + 1e-9
    }

    /// A horizontal ring about `centre` from `bottom` to `top`.
    static func ringIs(_ piece: BloomPiece, about centre: Vec3, inner: Double, outer: Double, bottom: Double,
                       top: Double) -> Bool {
        let radii: (inner: Double, outer: Double) = piece.radii(about: centre)
        return near(radii.inner, inner) && near(radii.outer, outer) && near(piece.low.y, bottom)
            && near(piece.high.y, top)
    }

    /// The dial: sectors, badges, marks.
    static func measureLoop(_ level: Level, _ gusts: GustLoop, _ pieces: [BloomPiece], _ label: String,
                            _ report: inout BloomShotReport) {
        let count: Int = level.loop
        var next: Int = count
        for slot in 0..<count {
            let gusted: Bool = gusts.values[slot] > 0
            report.need(sectorIs(pieces[slot], slot, of: count, about: Vec3(0, 0.10, 0), inner: 0.30, outer: 0.70,
                                 height: gusted ? 0.18 : 0.06), "\(label) sector \(slot)")
            report.met(gusted ? "tall sector" : "calm sector")
            guard gusted else { continue }
            let centre: Vec3 = Model.spoke(slot, of: count, radius: 0.50, y: 0.30)
            report.need(glyphIs(pieces[next], gusts.values[slot] - 1, at: centre, radius: 0.10, depth: 0.03),
                        "\(label) badge \(slot)")
            report.need(near(pieces[next].low.y - pieces[slot].high.y, 0.005), "gaps: \(label) badge \(slot)")
            next += 1
        }
        for slot in 0..<count {
            let mark: BloomPiece = pieces[next + slot]
            let centre: Vec3 = Model.spoke(slot, of: count, radius: 0.85, y: 0.16)
            if level.locked.contains(slot) {
                let size: Vec3 = mark.high - mark.low
                report.need(near(mark.centre, centre) && near(size, Vec3(0.12, 0.12, 0.12))
                            && mark.radii(about: centre).outer > 0.07, "\(label) lock \(slot)")
                report.met("lock cube")
            } else {
                report.need(sphereIs(mark, at: centre, radius: 0.06), "\(label) mark \(slot)")
                report.met("free mark")
            }
            report.need(mark.radii(about: Vec3(0, 0, 0)).inner - 0.70 >= 0.065, "gaps: \(label) mark \(slot)")
        }
    }

    /// The arcs with their nudge beads.
    static func measurePollen(_ level: Level, _ pieces: [BloomPiece], _ label: String,
                              _ report: inout BloomShotReport) {
        let n: Int = level.flowerCount
        let along: [Double] = [0.62, 0.72, 0.82]
        var next: Int = 0
        for link in 0..<level.linkCount {
            let y: Double = 1.40 + 0.12 * Double(link)
            let a: Vec3 = Model.spoke(level.linkFrom[link], of: n, radius: 1.60, y: y)
            let b: Vec3 = Model.spoke(level.linkTo[link], of: n, radius: 1.60, y: y)
            let middle: Vec3 = (a + b) * 0.5
            let arc: BloomPiece = pieces[next]
            report.need(near(arc.centre, middle) && near(arc.radii(about: middle).outer, (b - a).length / 2 + 0.025)
                        && arc.high.y - arc.low.y <= 0.05 + 1e-9, "\(label) arc \(link)")
            for bead in 0..<level.linkNudge[link] {
                let centre: Vec3 = a + (b - a) * along[bead]
                report.need(sphereIs(pieces[next + 1 + bead], at: centre, radius: 0.05), "\(label) nudge \(link)")
            }
            next += 1 + level.linkNudge[link]
            report.met("arc")
        }
        report.need(next == pieces.count, "\(label) \(pieces.count) shapes")
    }

    /// Stem, petals, tag, corolla and pips.
    static func measureFlower(_ level: Level, _ k: Int, _ now: BloomTick, _ pieces: [BloomPiece], _ label: String,
                              _ name: String, _ report: inout BloomShotReport) {
        let n: Int = level.flowerCount
        let head: Vec3 = Model.spoke(k, of: n, radius: 1.60, y: 0.86)
        let foot: Vec3 = Vec3(head.x, 0.10, head.z)
        let stem: BloomPiece = pieces[0]
        report.need(near(stem.centre, Vec3(head.x, 0.48, head.z)) && near(stem.high.y, 0.90)
                    && near(stem.radii(about: head).outer, 0.04), "layout: \(name) stem \(k)")
        let period: Int = level.periods[k]
        for j in 0..<period {
            report.need(sectorIs(pieces[1 + j], j, of: period, about: head, inner: 0.10, outer: 0.42,
                                 height: j < now.phases[k] ? 0.12 : 0.04), "\(label) petal \(j)")
            report.met(j < now.phases[k] ? "raised petal" : "flat petal")
        }
        var next: Int = 1 + period
        report.need(glyphIs(pieces[next], k, at: Vec3(head.x, 1.10, head.z), radius: 0.08, depth: 0.03),
                    "\(label) tag")
        next += 1
        if now.bloomed.contains(k) {
            report.need(ringIs(pieces[next], about: head, inner: 0.46, outer: 0.52, bottom: 0.86, top: 0.92),
                        "\(label) corolla")
            report.met(now.bloomed.count == n ? "common corolla" : "lone corolla")
            next += 1
        }
        for j in 0..<level.stamina[k] {
            let spent: Bool = j < now.lone[k]
            report.need(sectorIs(pieces[next + j], j, of: level.stamina[k], about: foot, inner: 0.12, outer: 0.24,
                                 height: spent ? 0.10 : 0.04), "\(label) pip \(j)")
            report.met(spent ? "spent pip" : "left pip")
        }
        if level.stamina[k] == 0 { report.met("no pip ring") }
        report.need(pieces.count == next + level.stamina[k], "\(label) \(pieces.count) shapes")
    }

    /// One bead per tick.
    static func measureTrail(_ level: Level, _ k: Int, _ truth: BloomSceneTruth, _ pieces: [BloomPiece],
                             _ label: String, _ name: String, _ report: inout BloomShotReport) {
        let n: Int = level.flowerCount
        let ray: Vec3 = Model.spoke(k, of: n, radius: 1, y: 0)
        report.need(pieces.count == level.horizon + 1, "\(label) \(pieces.count) beads")
        var previous: Double = 0
        for (tick, bead) in pieces.enumerated() where tick < truth.ticks.count {
            let now: BloomTick = truth.ticks[tick]
            let y: Double = 0.24 + 0.06 * Double(now.phases[k])
            let centre: Vec3 = Model.spoke(k, of: n, radius: 2.40 + 0.40 * Double(tick), y: y)
            let badge: Bool = now.bloomed.contains(k) && now.bloomed.count == n
            report.need(near(badge ? bead.mean : bead.centre, centre), "layout: \(name) bead \(k) \(tick)")
            if badge {
                report.need(glyphIs(bead, k, at: centre, radius: 0.16, depth: 0.05), "\(label) badge \(tick)")
                report.met("badge bead")
            } else if now.bloomed.contains(k) {
                let size: Vec3 = bead.high - bead.low
                report.need(bead.points.count == 24 && near(size, Vec3(0.16, 0.16, 0.16)), "\(label) box \(tick)")
                report.met("box bead")
            } else {
                report.need(sphereIs(bead, at: centre, radius: 0.08), "\(label) sphere \(tick)")
                report.met("sphere bead")
            }
            var least: Double = Double.infinity
            var most: Double = -Double.infinity
            for p in bead.points {
                let along: Double = p.x * ray.x + p.z * ray.z
                least = min(least, along)
                most = max(most, along)
            }
            report.need(least - previous >= 0.08 - 1e-9, "gaps: \(name) bead \(k) \(tick)")
            previous = most
        }
    }

    /// The tick ring and the slot pointer.
    static func measureCursor(_ level: Level, _ tick: Int, _ pieces: [BloomPiece], _ label: String,
                              _ report: inout BloomShotReport) {
        let radius: Double = 2.40 + 0.40 * Double(tick)
        report.need(pieces.count == 2 && ringIs(pieces[0], about: Vec3(0, 0, 0), inner: radius - 0.03,
                                                outer: radius + 0.03, bottom: 0.10, top: 0.19), "\(label) tick ring")
        let slot: Int = tick % level.loop
        report.need(sphereIs(pieces[pieces.count - 1], at: Model.spoke(slot, of: level.loop, radius: 1, y: 0.16),
                             radius: 0.05), "\(label) pointer on slot \(slot)")
        report.met("pointer slot \(slot)")
    }

    /// The sync and hold rings, or the wilt frame.
    static func measureVerdict(_ level: Level, _ truth: BloomSceneTruth, _ pieces: [BloomPiece], _ label: String,
                               _ report: inout BloomShotReport) {
        let origin: Vec3 = Vec3(0, 0, 0)
        switch truth.physical {
        case .synced(let tick):
            let sync: Double = 2.40 + 0.40 * Double(tick)
            report.need(ringIs(pieces[0], about: origin, inner: sync - 0.20, outer: sync + 0.20, bottom: 0.10,
                               top: 0.16), "\(label) sync ring")
            report.need(pieces.count == (level.hold > 0 ? 2 : 1), "\(label) \(pieces.count) rings")
            if level.hold > 0 && pieces.count == 2 {
                let hold: Double = 2.40 + 0.40 * Double(tick + level.hold)
                report.need(ringIs(pieces[1], about: origin, inner: hold - 0.05, outer: hold + 0.05, bottom: 0.10,
                                   top: 0.16), "\(label) hold ring")
            }
            report.met("sync ring")
        case .wilted(let tick, let flower):
            let y: Double = 0.24 + 0.06 * Double(truth.ticks[tick].phases[flower])
            let bead: Vec3 = Model.spoke(flower, of: level.flowerCount, radius: 2.40 + 0.40 * Double(tick), y: y)
            // 25 vertices: four corners, so a square and not a circle.
            report.need(pieces.count == 1 && pieces[0].points.count == 25
                        && ringIs(pieces[0], about: bead, inner: 0.20, outer: 0.26, bottom: y - 0.04, top: y + 0.04),
                        "\(label) wilt frame")
            report.met("wilt frame")
        case .unsynced, .impossible:
            report.lines.append("\(label) drawn on \(truth.physical.canonicalText)")
        }
    }

    // MARK: T-R03G2104-017 — every gust loop becomes a scene (US1)

    /// The rebuilt levels are R03-G21-01's: ten fingerprints; `020202` is three edits from the start.
    @Test func fixturesAreR03G2101s() throws {
        let levels: [Level] = try Fixtures.all()
        #expect(levels.count == 10 && Fixtures.fingerprints.count == 10)
        for (index, level) in levels.enumerated() {
            #expect(level.fingerprint == Fixtures.fingerprints[index], "\(level.id)")
        }
        let small: Level = try Fixtures.fxSmall()
        let path: [GustLoop] = Fixtures.walk(small, from: small.startGusts, Fixtures.fxEdits)
        #expect(path.count == 4 && path.last == Fixtures.fxSmallSolution)
        #expect(Fixtures.entries.count == 100 && Fixtures.witnesses.count == 100)
        var loops: Int = 0
        for (index, walk) in Fixtures.witnesses.enumerated() {
            loops += walk.count
            #expect(walk.last == Fixtures.entries[index].target, "\(Fixtures.entries[index].level.id): target")
        }
        #expect(loops == 411)
    }

    /// SC-001: 800 focus scenes with the model's kinds, part counts, row sums and named scenes.
    @Test func everyCurriculumLevelCompiles() {
        Self.expectNone("keys")
        Self.expectNone("ground")
        var parts: [[Int: Int]] = [[:], [:], [:], [:]]
        var verdicts: [Int] = [0, 0, 0, 0]
        var vertices: [Int] = [0, 0, 0, 0]
        var triangles: [Int] = [0, 0, 0, 0]
        for row in Fixtures.sweep {
            parts[row.tier][row.kinds.count, default: 0] += 1
            if row.kinds.last == .verdict { verdicts[row.tier] += 1 }
            vertices[row.tier] += row.vertexCount
            triangles[row.tier] += row.triangleCount
            var order: [Int] = []
            for kind in row.kinds { order.append(BloomPartKind.allCases.firstIndex(of: kind) ?? -1) }
            #expect(order == order.sorted(), "\(row.id) \(row.label): scene order")
        }
        for tier in 0...3 {
            #expect(parts[tier] == [7: 1, 8: 39, 10: 43, 11: 117], "tier \(tier): \(parts[tier])")
        }
        #expect(verdicts == [196, 196, 196, 196])
        #expect(vertices == [1_201_391, 941_759, 680_367, 529_455], "row sums \(vertices)")
        #expect(triangles == [1_394_620, 1_086_172, 700_272, 515_376], "triangle sums \(triangles)")
        for scene in Self.known where scene.id.hasPrefix("pg-") && scene.label != "edit-1" {
            let rows: [BloomSweepRow] = Fixtures.sweep.filter { $0.id == scene.id && $0.label == scene.label }
            Self.compare(rows, scene)
        }
        // The largest and the least scene of every row.
        for tier in 0...3 {
            let rows: [BloomSweepRow] = Fixtures.sweep.filter { $0.tier == tier }
            let most: BloomSweepRow? = rows.max { $0.vertexCount < $1.vertexCount }
            let least: BloomSweepRow? = rows.min { $0.vertexCount < $1.vertexCount }
            #expect(most?.id == "pg-096" && most?.label == "target", "largest on row \(tier)")
            #expect(least?.id == (tier == 3 ? "pg-017" : "pg-018") && least?.label == "start", "least on row \(tier)")
            if tier == 3 { #expect(least?.vertexCount == 1_237) }
        }
    }

    /// Compares the four rows of a named scene with the model.
    static func compare(_ rows: [BloomSweepRow], _ scene: BloomKnownScene) {
        let name: String = "\(scene.id) \(scene.label)"
        var vertices: [Int] = []
        var triangles: [Int] = []
        for row in rows {
            vertices.append(row.vertexCount)
            triangles.append(row.triangleCount)
            #expect(row.line == scene.line && row.tick == scene.tick && row.kinds.count == scene.parts,
                    "\(name): loop \(row.line), tick \(row.tick), \(row.kinds.count) parts")
            #expect(row.judgement == scene.judgement && row.recordsDigest == scene.digest, "\(name): records")
        }
        #expect(vertices == scene.vertices, "\(name): \(vertices)")
        #expect(triangles == scene.triangles, "\(name): \(triangles)")
    }

    /// SC-001: 1,696 scenes at tier 3; the ground, loop, pollen, trail and verdict parts do not depend on the tick,
    /// and ticks past the judgement keep running.
    @Test func everyTickCompiles() {
        #expect(Fixtures.tickSweep.count == 1_696 && Self.failures(Fixtures.tickSweep).isEmpty)
        let largest: BloomSweepRow? = Fixtures.tickSweep.max { $0.vertexCount < $1.vertexCount }
        #expect(largest?.vertexCount == 4_263 && largest?.id == "pg-096" && largest?.label == "target"
                && largest?.tick == 14)
        var past: Int = 0
        var frozen: [String] = []
        var moved: [String] = []
        var first: BloomSweepRow?
        var flowers: [String] = []
        for row in Fixtures.tickSweep {
            if row.tick == 0 { first = row }
            guard let base = first, base.kinds == row.kinds else {
                moved.append("\(row.id) t\(row.tick)")
                continue
            }
            var now: [String] = []
            for (position, kind) in row.kinds.enumerated() {
                if kind == .flower { now.append(row.records[position]) }
                if kind == .flower || kind == .cursor { continue }
                if row.records[position] != base.records[position] { moved.append("\(row.id) t\(row.tick) \(kind)") }
            }
            if let verdict = row.verdict {
                let words: [Substring] = verdict.split(whereSeparator: { $0 == ":" || $0 == "+" })
                let judged: Int = words.count > 1 ? Int(words[1]) ?? Int.max : Int.max
                if row.tick > judged {
                    past += 1
                    if now == flowers { frozen.append("\(row.id) t\(row.tick)") }
                }
            }
            flowers = now
        }
        #expect(moved.isEmpty, "\(moved.count) moved: \(moved.prefix(3))")
        #expect(past > 0 && frozen.isEmpty, "\(past) ticks past the judgement, frozen: \(frozen.prefix(3))")
    }

    /// FR-002: heads at 1.60, ρ_t = 2.40 + 0.40 t, y = 0.24 + 0.06 · phase, bed ρ_H + 0.60 around everything.
    @Test func layoutFollowsTheRays() {
        #expect(Self.near(Compiler.headRadius, 1.60) && Self.near(Compiler.trailStart, 2.40)
                && Self.near(Compiler.tickPitch, 0.40))
        for tick in 0...Level.maxHorizon {
            #expect(Self.near(Compiler.tickRadius(tick), 2.40 + 0.40 * Double(tick)))
        }
        for phase in 0...Level.maxPeriod {
            #expect(Self.near(Compiler.beadHeight(phase: phase), 0.24 + 0.06 * Double(phase)))
        }
        // The model's own spoke expression names the points of the shared one.
        for count in 2...8 {
            for k in 0..<count {
                let shared: Vec3 = SpokeLayout.point(around: Vec3(0, 0, 0), radius: 3.5, spoke: k, of: count, y: 0.3)
                #expect(Self.near(shared, Model.spoke(k, of: count, radius: 3.5, y: 0.3)))
            }
        }
        Self.expectMeasured("layout", cases: ["scene", "sphere bead", "box bead", "badge bead"])
    }

    /// FR-007: the tick, sync and hold ring have a corner on every ray of 2, 3 and 4 flowers on every row, at the
    /// inner and at the outer radius, bottom and top.
    @Test func ringsHaveACornerOnEveryRay() throws {
        let halves: [Double] = [0.03, 0.20, 0.05]
        let tops: [Double] = [0.19, 0.16, 0.16]
        let origin: Vec3 = Vec3(0, 0, 0)
        var corners: Int = 0
        var missing: [String] = []
        for detail in BloomSceneDetail.table {
            for which in 0..<3 {
                for tick in [0, 8, Level.maxHorizon] {
                    let half: Double = halves[which]
                    let ring: Mesh = try Compiler.ringMesh(tick: tick, halfWidth: half, top: tops[which],
                                                           detail: detail)
                    let radius: Double = 2.40 + 0.40 * Double(tick)
                    for flowers in 2...4 {
                        for corner in 0..<(4 * flowers) {
                            let reach: Double = corner % 2 == 0 ? radius - half : radius + half
                            let y: Double = corner % 4 < 2 ? 0.10 : tops[which]
                            let point: Vec3 = SpokeLayout.point(around: origin, radius: reach, spoke: corner / 4,
                                                                of: flowers, y: y)
                            corners += 1
                            if !ring.positions.contains(where: { Self.near($0, point) }) {
                                missing.append("row \(detail.tier) t\(tick) half \(half) ray \(corner / 4)/\(flowers)")
                            }
                        }
                    }
                }
            }
        }
        #expect(corners == 1_296 && missing.isEmpty, "\(missing.count) of \(corners): \(missing.prefix(3))")
    }

    /// FR-004: sector heights, the gusted flower's glyph, sphere or cube per slot.
    @Test func loopShowsTheGusts() {
        Self.expectNone("loop")
        Self.expectMeasured("loop", cases: ["tall sector", "calm sector", "free mark", "lock cube"])
    }

    /// FR-003: one arc and `nudge` beads per link; no pollen part in the 40 levels without links.
    @Test func pollenShowsTheLinks() {
        Self.expectNone("pollen")
        Self.expectMeasured("pollen", cases: ["arc"])
        var without: Int = 0
        for entry in Fixtures.entries where entry.level.linkCount == 0 { without += 1 }
        #expect(without == 40)
        var scenes: Int = 0
        for row in Fixtures.sweep where !row.kinds.contains(.pollen) { scenes += 1 }
        #expect(scenes == 40 * 8, "scenes without pollen: \(scenes)")
    }

    /// FR-006: P_k petals raised below the phase, a corolla only on a bloom, S_k pips raised below the lone count, no
    /// pip ring at stamina 0 (146 curriculum flowers), also at ticks past the judgement.
    @Test func flowersShowTheTick() {
        Self.expectNone("flower")
        Self.expectMeasured("flower", cases: ["raised petal", "flat petal", "common corolla", "lone corolla",
                                              "spent pip", "left pip", "no pip ring"])
        var bare: Int = 0
        for entry in Fixtures.entries {
            for stamina in entry.level.stamina where stamina == 0 { bare += 1 }
        }
        #expect(bare == 146, "stamina-0 flowers \(bare)")
    }

    /// FR-005: H + 1 beads; sphere, badge or box by the bloom list; every bloom resets its phase to 0, also after
    /// excess growth; fx-small's start shows badges at tick 24 after its wilt at 8.
    @Test func trailsFollowTheRun() throws {
        Self.expectNone("trail")
        Self.expectMeasured("trail", cases: ["sphere bead", "box bead", "badge bead"])
        var blooms: Int = 0
        var unreset: [String] = []
        for row in Fixtures.sweep where row.tier == 0 {
            for (position, kind) in row.kinds.enumerated() where kind == .trail {
                let halves: [Substring] = row.records[position].split(separator: "|")
                let phases: [Substring] = halves.first?.split(separator: ",") ?? []
                let codes: [Character] = Array(halves.last ?? "")
                #expect(phases.count == codes.count && codes.first == ".", "\(row.id) \(row.label)")
                for (tick, code) in codes.enumerated() where code != "." && tick < phases.count {
                    blooms += 1
                    if phases[tick] != "0" { unreset.append("\(row.id) \(row.label) t\(tick)") }
                }
            }
        }
        #expect(blooms > 0 && unreset.isEmpty, "\(unreset.count) of \(blooms): \(unreset.prefix(3))")
        var excess: Int = 0
        for (index, entry) in Fixtures.entries.enumerated() {
            for gusts in Fixtures.witnesses[index] {
                let ticks: [BloomTick] = PhaseGardenRun.ticks(entry.level, gusts)
                for tick in 1...entry.level.horizon {
                    let gust: Int = gusts.values[(tick - 1) % entry.level.loop]
                    for k in ticks[tick].bloomed {
                        let grown: Int = ticks[tick - 1].phases[k] + 1 + (gust == k + 1 ? 1 : 0)
                        if grown > entry.level.periods[k] { excess += 1 }
                    }
                }
            }
        }
        #expect(excess == 225, "blooms with growth to spare: \(excess)")
        let small: Level = try Fixtures.fxSmall()
        let scene: Scene = try Compiler.compile(small, gusts: small.startGusts, tick: 24, tier: 3)
        #expect(scene.verdict == "wilted:8:2" && scene.trails.count == 3)
        for trail in scene.trails {
            #expect(trail.phases.count == 25 && trail.blooms.count == 25 && trail.blooms.last == "c",
                    "trail \(trail.flower) ends in a badge")
        }
    }

    /// FR-007: the tick ring (top 0.19) and the pointer on slot s mod L.
    @Test func cursorMarksTheTick() {
        Self.expectNone("cursor")
        Self.expectMeasured("cursor", cases: ["pointer slot 0", "pointer slot 1", "pointer slot 2", "pointer slot 3"])
    }

    /// FR-007: rings on a sync, one square frame on a wilt, no part otherwise; the certified-impossible levels keep
    /// their physical verdict and say `impossible` only in the judgement.
    @Test func verdictFollowsThePhysicalJudge() throws {
        Self.expectNone("verdict")
        Self.expectMeasured("verdict", cases: ["sync ring", "wilt frame"])
        var none: Int = 0
        for row in Fixtures.sweep where row.tier == 0 && row.verdict == nil {
            none += 1
            #expect(row.judgement == "unsynced" && !row.kinds.contains(.verdict), "\(row.id) \(row.label)")
        }
        #expect(none == 4)
        var single: Int = 0
        for row in Fixtures.sweep where row.tier == 0 && row.verdict?.hasSuffix("+0") == true {
            // Hold 0: the sync ring alone, 5 × 25 vertices.
            single += 1
            #expect(row.vertices.last == 125, "\(row.id) \(row.label)")
        }
        #expect(single == 42, "targets with hold 0: \(single)")
        let subjects: [Level] = [try Fixtures.cxWilt(), try Fixtures.cxLate()]
        let verdicts: [String?] = ["wilted:1:1", nil]
        for (index, level) in subjects.enumerated() {
            let truth: BloomSceneTruth = Model.truth(level, level.startGusts)
            for tick in 0...level.horizon {
                let scene: Scene = try Compiler.compile(level, gusts: level.startGusts, tick: tick, tier: 3)
                #expect(scene.judgement == "impossible" && scene.verdict == verdicts[index], "\(level.id) t\(tick)")
                #expect(Fixtures.part(scene, .verdict, 0)?.records == verdicts[index], "\(level.id) t\(tick)")
                #expect(scene.recordsText == Model.recordsText(level, level.startGusts, tick: tick, truth))
            }
        }
    }

    /// The sync tick, else the wilt tick, else the horizon, on every witness loop and fixture.
    @Test func focusTickFollowsTheJudge() throws {
        var kinds: [String: Int] = [:]
        for (index, entry) in Fixtures.entries.enumerated() {
            for gusts in Fixtures.witnesses[index] {
                let words: [Substring] = PhaseGardenRun.physicalJudge(entry.level, gusts).canonicalText
                    .split(separator: ":")
                let expected: Int = words.count > 1 ? Int(words[1]) ?? -1 : entry.level.horizon
                kinds[String(words[0]), default: 0] += 1
                #expect(Compiler.focusTick(entry.level, gusts: gusts) == expected, "\(entry.level.id) \(gusts.line)")
            }
        }
        #expect(kinds.keys.sorted() == ["synced", "unsynced", "wilted"], "\(kinds)")
        let ticks: [Int] = [8, 3, 1, 6, 4, 5, 5, 1, 43, 8]
        for (index, level) in try Fixtures.all().enumerated() {
            #expect(Compiler.focusTick(level, gusts: level.startGusts) == ticks[index], "\(level.id)")
        }
    }

    // MARK: T-R03G2104-020 — bounded geometry on every tier (US2)

    /// SC-002: every focus scene fits its own tier's row; one draw call and instance per part, at most 13.
    @Test func everySceneFitsItsTier() {
        Self.expectNone("counts")
        for rows in [Fixtures.sweep, Self.knownRows.flatMap { $0 }] {
            var over: [String] = []
            for row in rows {
                let budget: [Int] = Self.budgets[row.tier]
                let fits: Bool = row.vertexCount <= budget[2] && row.drawCalls <= budget[1]
                    && row.drawCalls <= budget[0] && row.drawCalls <= 13 && row.drawCalls == row.kinds.count
                if !fits || row.detailRow != row.tier { over.append("\(row.id) \(row.label) \(row.tier)") }
            }
            #expect(over.isEmpty, "\(over.count) step-downs or misfits: \(over.prefix(3))")
        }
    }

    /// SC-002: strictly fewer vertices per row, the same parts and records.
    @Test func rowsShrink() {
        var groups: [[BloomSweepRow]] = Self.knownRows
        for start in stride(from: 0, to: Fixtures.sweep.count, by: 4) {
            groups.append(Array(Fixtures.sweep[start..<(start + 4)]))
        }
        #expect(groups.count == 200 + Self.known.count)
        for rows in groups {
            for tier in 1..<rows.count {
                let coarse: BloomSweepRow = rows[tier]
                let fine: BloomSweepRow = rows[tier - 1]
                let name: String = "\(fine.id) \(fine.label) row \(tier)"
                #expect(coarse.vertexCount < fine.vertexCount && coarse.triangleCount < fine.triangleCount, "\(name)")
                #expect(coarse.kinds == fine.kinds && coarse.indices == fine.indices
                        && coarse.recordsText == fine.recordsText, "\(name): same parts and records")
            }
        }
    }

    /// The rules bound (research D6, D12): 13 closed parts within every tier's budget and `MeshBudget.default`.
    @Test func rulesBoundFitsEveryTier() throws {
        let vertices: [Int] = [39_426, 34_658, 26_839, 23_975]
        let triangles: [Int] = [48_528, 42_040, 20_080, 16_120]
        let order: [String] = ["ground 0", "loop 0", "pollen 0", "flower 0", "flower 1", "flower 2", "flower 3",
                               "trail 0", "trail 1", "trail 2", "trail 3", "cursor 0", "verdict 0"]
        for row in 0...3 {
            var names: [String] = []
            var total: BloomCount = BloomCount(v: 0, t: 0)
            var largest: BloomCount = BloomCount(v: 0, t: 0)
            for part in try Compiler.rulesBoundParts(row: row) {
                names.append("\(part.kind.rawValue) \(part.index)")
                let count: BloomCount = BloomCount(v: part.mesh.positions.count, t: part.mesh.triangleCount)
                total = total + count
                if count.v > largest.v { largest = count }
                #expect(Model.closureProblem(part.mesh) == nil && part.role == Model.role(part.kind),
                        "row \(row) \(part.kind.rawValue) \(part.index)")
            }
            #expect(names == order, "row \(row): \(names)")
            #expect(total == BloomCount(v: vertices[row], t: triangles[row]), "row \(row): \(total)")
            #expect(largest == BloomCount(v: 8_712, t: 5_324), "row \(row): largest \(largest)")
            #expect(total.v <= Self.budgets[row][2] && names.count <= Self.budgets[row][1]
                    && names.count <= Self.budgets[row][0], "row \(row) fits tier \(row)")
            #expect(largest.v <= MeshBudget.default.maxVertices && 3 * largest.t <= MeshBudget.default.maxIndices)
        }
        // Every merge has at least one shape: L ≥ 2, n ≥ 2, H ≥ 1.
        #expect(Level.minLoop == 2 && Level.minFlowers == 2)
    }

    /// The "Temporal puzzles" budgets exist for tiers 0 … 3 and the detail table is research D6's.
    @Test func budgetsExistForEveryTier() throws {
        #expect(BloomSceneDetail.table.count == 4)
        for tier in 0...3 {
            let budget: FamilyBudget = try FamilyBudget.round3(.temporalPuzzles, tier: tier)
            #expect([budget.maxInstances, budget.maxDrawCalls, budget.maxVertices] == Self.budgets[tier])
            let detail: BloomSceneDetail = BloomSceneDetail.table[tier]
            let expected: Model.Detail = Model.details[tier]
            #expect(detail.tier == tier && detail.bevelSegments == expected.bevel
                    && detail.sphereSegments == expected.sphere && detail.capsuleSegments == expected.capsule
                    && detail.ringSegments == expected.ring && detail.arcSteps == expected.arc
                    && detail.beadSegments == expected.bead, "detail row \(tier)")
            #expect(detail.ringSegments % 12 == 0)
        }
        #expect(throws: BatchPlanError.self) { try FamilyBudget.round3(.temporalPuzzles, tier: 4) }
        // The tier is checked before the lookup, so `unknownBudget` cannot be the cause of a `.tier`.
        let entry: PhaseGardenCurriculumEntry = try Self.entry("pg-001")
        #expect(Self.refusal(entry.level, entry.target, tick: 3, tier: 4) == .tier(4))
    }

    /// FR-008: a reduced budget steps down to the first row that fits, drops nothing, and is refused past row 3.
    @Test func stepDownSeam() throws {
        let entry: PhaseGardenCurriculumEntry = try Self.entry("pg-096")
        let full: Scene = try Compiler.compile(entry.level, gusts: entry.target, tick: 14, tier: 0)
        #expect(full.detailTier == 0 && full.vertexCount == 9_887)
        let limits: [Int] = [6_000, 5_000]
        let rows: [Int] = [2, 3]
        let vertices: [Int] = [5_487, 4_263]
        for step in 0..<2 {
            let name: String = "budget \(limits[step])"
            let scene: Scene = try Compiler.compile(entry.level, gusts: entry.target, tick: 14, tier: 0,
                                                    budget: try Self.budget(limits[step]))
            #expect(scene.tier == 0 && scene.detailTier == rows[step] && scene.vertexCount == vertices[step], "\(name)")
            let coarse: Scene = try Compiler.compile(entry.level, gusts: entry.target, tick: 14, tier: rows[step])
            #expect(scene.parts == coarse.parts, "\(name): the meshes of tier \(rows[step])")
            #expect(scene.recordsText == full.recordsText && scene.trails == full.trails
                    && scene.flowers == full.flowers && scene.parts.count == full.parts.count,
                    "\(name): nothing is dropped")
            #expect(scene.digest != full.digest && scene.digest != coarse.digest, "\(name): the digest names the row")
        }
        var refused: SceneError?
        let tiny: FamilyBudget = try Self.budget(4_000)
        do throws(SceneError) {
            _ = try Compiler.compile(entry.level, gusts: entry.target, tick: 14, tier: 0, budget: tiny)
        } catch {
            refused = error
        }
        #expect(refused == .budget(tier: 0, vertices: 4_263) && refused?.reasonCode == "r3-g21.scene")
    }

    /// Tier 0's budget with at most `vertices` vertices.
    static func budget(_ vertices: Int) throws -> FamilyBudget {
        try FamilyBudget(family: .temporalPuzzles, tier: 0, maxInstances: budgets[0][0], maxDrawCalls: budgets[0][1],
                         maxVertices: vertices)
    }

    // MARK: T-R03G2104-022 — well-formed meshes (US3)

    /// SC-003: every part of the 800 focus, 1,696 tick and named scenes is closed; the named scenes, `2332` included,
    /// have the model's counts on four rows. The shared validation refuses a boundary or non-manifold edge, so a
    /// valid part of T triangles has 3 T ÷ 2 edges.
    @Test func everyPartIsClosed() {
        var parts: Int = 0
        var open: [String] = []
        for rows in [Fixtures.sweep, Fixtures.tickSweep, Self.knownRows.flatMap { $0 }] {
            for row in rows {
                parts += row.closure.count
                for (position, problem) in row.closure.enumerated() {
                    if let problem {
                        open.append("\(row.id) \(row.line) t\(row.tick) \(row.tier) part \(position): \(problem)")
                    }
                }
            }
        }
        #expect(open.isEmpty, "\(open.count) of \(parts): \(open.prefix(3))")
        // The 800 focus scenes hold 4 × (7 + 39 · 8 + 43 · 10 + 117 · 11) parts; a tick scene at least 7.
        let focus: Int = 4 * (7 + 39 * 8 + 43 * 10 + 117 * 11)
        #expect(parts >= focus + 1_696 * 7, "\(parts) parts")
        Self.expectNone("counts")
        #expect(Self.knownRows.count == Self.known.count)
        for (index, rows) in Self.knownRows.enumerated() where index < Self.known.count {
            #expect(rows.count == 4)
            Self.compare(rows, Self.known[index])
        }
    }

    /// SC-001: "<id> <label> <kinds> <v0> <t0> … <v3> <t3>" per scene, hashed.
    @Test func countsDigest() {
        var text: String = ""
        for (index, row) in Fixtures.sweep.enumerated() {
            if index % 4 == 0 { text += "\(row.id) \(row.label) \(Self.codes(row))" }
            text += " \(row.vertexCount) \(row.triangleCount)"
            if index % 4 == 3 { text += "\n" }
        }
        #expect(text.hasPrefix("pg-001 start g,l,f0,f1,t0,t1,c,v 2857 3212 2297 2620 1637 1660 1333 1324\n"))
        #expect(Self.sha(text) == "ee6932837eeec353db4c668c1defd5f10e7069ed1a08ebfc2cd29ec039448265")
    }

    /// The bounds of the 800 focus scenes, the framing camera, and the gaps between shapes merged into one part.
    @Test func boundsAndGaps() throws {
        Self.expectNone("bounds")
        var low: Double = Double.infinity
        var high: Double = -Double.infinity
        var least: Double = Double.infinity
        var most: Double = 0
        for row in Fixtures.sweep {
            low = min(low, row.lowestY)
            high = max(high, row.highestY)
            least = min(least, row.boundsRadius)
            most = max(most, row.boundsRadius)
        }
        #expect(low == 0 && String(format: "%.3f", high) == "1.690", "y \(low) … \(high)")
        #expect(String(format: "%.3f", least) == "4.237" && String(format: "%.3f", most) == "9.438",
                "radii \(least) … \(most)")
        let expected: [String] = ["bead=0.080", "badge=0.005", "mark=0.065", "arc=0.020", "tag=0.105",
                                  "corolla=0.040", "pips=0.080", "stem=0.060"]
        var texts: [String] = []
        for gap in Model.gaps { texts.append("\(gap.name)=\(String(format: "%.3f", gap.value))") }
        #expect(texts == expected, "\(texts)")
        // Bead, badge and mark gaps are measured on compiled meshes; the others follow from the measured sizes.
        Self.expectMeasured("gaps", cases: ["scene"])
        let entry: PhaseGardenCurriculumEntry = try Self.entry("pg-001")
        let scene: Scene = try Compiler.compile(entry.level, gusts: entry.target, tick: 3, tier: 3)
        let framed: OrbitCamera = SphereFraming.authoredCamera(centre: scene.boundsCentre, radius: scene.boundsRadius)
        #expect(Compiler.camera(scene) == framed)
    }

    // MARK: T-R03G2104-024 — records and truth (US4)

    /// The records text of fx-small at `020202`, tick 8, in full, and the start's digest.
    @Test func recordsTextOfFxSmall() throws {
        let small: Level = try Fixtures.fxSmall()
        let scene: Scene = try Compiler.compile(small, gusts: Fixtures.fxSmallSolution, tick: 8, tier: 3)
        let codes: String = "|........c.......c.......c"
        let expected: [String] = [
            "ground 0 3,6,24",
            "loop 0 020202|-",
            "pollen 0 1>2+1",
            "flower 0 0,0/1c",
            "flower 1 0,0/1c",
            "flower 2 0,0/0c",
            "trail 0 0,1,2,3,4,5,6,7,0,1,2,3,4,5,6,7,0,1,2,3,4,5,6,7,0" + codes,
            "trail 1 0,1,3,4,6,7,9,10,0,1,3,4,6,7,9,10,0,1,3,4,6,7,9,10,0" + codes,
            "trail 2 1,2,3,4,5,6,7,8,0,1,2,3,4,5,6,7,0,1,2,3,4,5,6,7,0" + codes,
            "cursor 0 8,2",
            "verdict 0 synced:8+4",
            "readout 4630d7a12429fb287c5a5f999e27176b63e3907ca46e24dfd52dfb8702897398",
            "judgement synced:8",
        ]
        #expect(scene.recordsText == expected.joined(separator: "\n") + "\n")
        #expect(scene.recordsDigest == "2b4ce48add3b126d95e3e00b419a81e21f1fb70509916b545ade9bc1d8396327")
        let start: Scene = try Compiler.compile(small, gusts: small.startGusts, tick: 8, tier: 3)
        #expect(start.recordsDigest == "2101368debaba621c07752508344142056688792c7805a4e58f9780e343774b7")
        #expect(start.recordsText.hasSuffix("judgement wilted:8:2\n"))
    }

    /// SC-004: the 200 records texts in catalog order, start before target, hash to the model's digest on every tier.
    @Test func recordsDigestOfTheCurriculum() {
        for tier in 0...3 {
            var text: String = ""
            var count: Int = 0
            for row in Fixtures.sweep where row.tier == tier {
                text += row.recordsText
                count += 1
            }
            #expect(count == 200)
            #expect(Self.sha(text) == "271add8b2eda5b65507f06479c8356d49746d5e080b1f1c28a7c48258bf9e4cb",
                    "tier \(tier)")
        }
    }

    /// SC-004: every phase, bloom code, lone count, gust, verdict, readout line and judgement is `PhaseGardenRun`'s.
    @Test func readoutIsTheCores() throws {
        Self.expectNone("records")
        let small: Level = try Fixtures.fxSmall()
        let start: Scene = try Compiler.compile(small, gusts: small.startGusts, tick: 8, tier: 3)
        let synced: Scene = try Compiler.compile(small, gusts: Fixtures.fxSmallSolution, tick: 8, tier: 3)
        #expect(start.readout == "790d7c7bd9155716261786055abadc0422a1288e6d7fe50ab5f49ecaf00a6d0a")
        #expect(synced.readout == "4630d7a12429fb287c5a5f999e27176b63e3907ca46e24dfd52dfb8702897398")
    }

    /// FR-011: compiling, caching and refusing leave the play and its fingerprint as they were.
    @Test func compilingLeavesThePlayStateUnchanged() throws {
        #expect(Fixtures.entries.count == 100)
        for index in Fixtures.pinnedIndices where index < Fixtures.entries.count {
            let entry: PhaseGardenCurriculumEntry = Fixtures.entries[index]
            var play: PhaseGardenPlay = PhaseGardenPlay(level: entry.level)
            let cache: BloomSceneCache = BloomSceneCache(level: entry.level)
            for (step, move) in entry.moves.enumerated() {
                let flower: String = move.value == 0 ? "calm" : "f\(move.value - 1)"
                _ = try play.apply(.setGust(slot: "s\(move.slot)", flower: flower, tick: step)).get()
                let before: PhaseGardenPlay = play
                let fingerprint: String = play.fingerprint
                let tick: Int = Compiler.focusTick(play.level, gusts: play.gusts)
                let scene: Scene = try Compiler.compile(play.level, gusts: play.gusts, tick: tick, tier: 3)
                let cached: Scene = try cache.snapshot(gusts: play.gusts, tick: tick, tier: 3)
                #expect(Self.refusal(play.level, play.gusts, tick: -1, tier: 3) == .tick(-1))
                #expect(scene == cached && scene.gusts == before.gusts)
                #expect(play == before && play.fingerprint == fingerprint, "\(entry.level.id) step \(step)")
            }
            #expect(play.gusts == entry.target, "\(entry.level.id) reaches its target")
        }
    }

    // MARK: T-R03G2104-025 — cache and replay (US4)

    /// FR-010: the cached scenes equal `compile` on four rows; ground and pollen once per row, every other cached
    /// part once per key; a new tick builds only the flowers whose records are new.
    @Test func cacheEqualsCompileAndCountsPartBuilds() throws {
        var cases: [(level: Level, loops: [GustLoop], keys: Int)] = []
        let stillKeys: [Int] = [10, 19, 25, 27, 32]
        for (position, index) in Fixtures.pinnedIndices.enumerated() where index < Fixtures.entries.count {
            cases.append((Fixtures.entries[index].level, Fixtures.witnesses[index], stillKeys[position]))
        }
        let wide: Level = try Fixtures.wide()
        let wideLoops: [GustLoop] = Fixtures.walk(wide, from: wide.startGusts, [GustEdit(slot: 0, value: 1)])
        cases.append((wide, wideLoops, Self.keyTexts(wide, wideLoops).count))
        #expect(cases.count == 6 && wideLoops.count == 2)
        let work: [(level: Level, loops: [GustLoop], keys: Int)] = cases
        let box: BloomIndexBox<[String]> = BloomIndexBox(count: work.count)
        DispatchQueue.concurrentPerform(iterations: work.count) { (index: Int) in
            box.set(index, Self.cacheLines(work[index].level, work[index].loops, keys: work[index].keys))
        }
        let lines: [String] = box.all().flatMap { $0 }
        #expect(box.all().count == 6 && lines.isEmpty, "\(lines.count): \(lines.prefix(3))")
        // A walk over the ticks of pg-081's target at tier 3: loop and trails once, a flower per new record.
        let entry: PhaseGardenCurriculumEntry = try Self.entry("pg-081")
        let truth: BloomSceneTruth = Model.truth(entry.level, entry.target)
        let cache: BloomSceneCache = BloomSceneCache(level: entry.level)
        var texts: Set<String> = []
        for tick in 0...entry.level.horizon {
            for text in Model.cacheTexts(entry.level, entry.target, tick: tick, truth) { texts.insert(text) }
            let cached: Scene = try cache.snapshot(gusts: entry.target, tick: tick, tier: 3)
            let compiled: Scene = try Compiler.compile(entry.level, gusts: entry.target, tick: tick, tier: 3)
            #expect(cached == compiled && cache.partBuilds == texts.count, "tick \(tick): \(cache.partBuilds)")
        }
        #expect(cache.levelBuilds == 1)
    }

    /// The distinct cached records of `loops` at their focus ticks.
    static func keyTexts(_ level: Level, _ loops: [GustLoop]) -> Set<String> {
        var texts: Set<String> = []
        for gusts in loops {
            let truth: BloomSceneTruth = Model.truth(level, gusts)
            for text in Model.cacheTexts(level, gusts, tick: truth.focus, truth) { texts.insert(text) }
        }
        return texts
    }

    /// The differences between one cache and `compile` over `loops` on four rows.
    static func cacheLines(_ level: Level, _ loops: [GustLoop], keys: Int) -> [String] {
        var lines: [String] = []
        let distinct: Int = keyTexts(level, loops).count
        if distinct != keys { lines.append("\(level.id): \(distinct) records, expected \(keys)") }
        let cache: BloomSceneCache = BloomSceneCache(level: level)
        if cache.levelBuilds != 0 || cache.partBuilds != 0 { lines.append("\(level.id): a new cache built") }
        for tier in 0...3 {
            for gusts in loops {
                let tick: Int = Model.truth(level, gusts).focus
                do {
                    let cached: Scene = try cache.snapshot(gusts: gusts, tick: tick, tier: tier)
                    let compiled: Scene = try Compiler.compile(level, gusts: gusts, tick: tick, tier: tier)
                    if cached != compiled { lines.append("\(level.id) \(gusts.line) tier \(tier): cache != compile") }
                } catch {
                    lines.append("\(level.id) \(gusts.line) tier \(tier): \(error)")
                }
            }
            if cache.levelBuilds != tier + 1 { lines.append("\(level.id) tier \(tier): level \(cache.levelBuilds)") }
            if cache.partBuilds != keys * (tier + 1) {
                lines.append("\(level.id) tier \(tier): \(cache.partBuilds) builds, expected \(keys * (tier + 1))")
            }
        }
        return lines
    }

    /// SC-005, US1 scenario 3: 311 edits; ground, pollen and cursor never change, no part changes with equal records;
    /// the cache walk of the 100 witnesses meets 2,245 keys, 985 of them trails, at most 38 in one level.
    @Test func witnessStepsRebuildOnlyTheirParts() {
        var changed: [BloomPartKind: Int] = [:]
        var trails: [Int] = [0, 0, 0, 0, 0]
        var wrong: [String] = []
        for row in Fixtures.stepRows {
            if let failure = row.failure { wrong.append("\(row.id) \(row.step): \(failure)") }
            if !row.unexplained.isEmpty { wrong.append("\(row.id) \(row.step): \(row.unexplained)") }
            for kind in BloomPartKind.allCases where row.changes(kind) { changed[kind, default: 0] += 1 }
            trails[row.trails] += 1
        }
        #expect(Fixtures.stepRows.count == 311 && wrong.isEmpty, "\(wrong.count): \(wrong.prefix(3))")
        #expect(changed == [.loop: 311, .flower: 307, .trail: 311, .verdict: 193], "\(changed)")
        #expect(trails == [0, 52, 122, 137, 0], "trails \(trails)")
        var keys: Int = 0
        var trailKeys: Int = 0
        var most: Int = 0
        for walk in Fixtures.cacheWalk {
            #expect(walk.errors.isEmpty && walk.keys == walk.modelKeys, "\(walk.id): \(walk.keys) builds")
            keys += walk.keys
            trailKeys += walk.trailKeys
            most = max(most, walk.keys)
        }
        #expect(Fixtures.cacheWalk.count == 100 && keys == 2_245 && trailKeys == 985 && most == 38,
                "\(keys) keys, \(trailKeys) trails, at most \(most)")
    }

    /// With room for 4 parts a repeated scene of 9 keys rebuilds all 9, with the default room none; a level's witness
    /// keys on four rows (152 entries, 5,370,944 bytes) stay below the default caps.
    @Test func sceneCacheEvictsOldestPastItsCap() throws {
        let wide: Level = try Fixtures.wide()
        let compiled: Scene = try Compiler.compile(wide, gusts: wide.startGusts, tick: 43, tier: 3)
        let capped: BloomSceneCache = BloomSceneCache(level: wide, partCap: 4)
        let roomy: BloomSceneCache = BloomSceneCache(level: wide)
        var cappedBuilds: [Int] = []
        var roomyBuilds: [Int] = []
        for _ in 0..<2 {
            let a: Scene = try capped.snapshot(gusts: wide.startGusts, tick: 43, tier: 3)
            let b: Scene = try roomy.snapshot(gusts: wide.startGusts, tick: 43, tier: 3)
            #expect(a == compiled && b == compiled, "the cache equals compile")
            cappedBuilds.append(capped.partBuilds)
            roomyBuilds.append(roomy.partBuilds)
        }
        #expect(cappedBuilds == [9, 18] && roomyBuilds == [9, 9], "\(cappedBuilds) and \(roomyBuilds)")
        #expect(capped.levelBuilds == 1 && roomy.levelBuilds == 1)
        var mostKeys: Int = 0
        var mostBytes: Int = 0
        for (index, entry) in Fixtures.entries.enumerated() {
            let need: (keys: Int, bytes: Int) = Self.cacheNeed(entry.level, Fixtures.witnesses[index])
            mostKeys = max(mostKeys, need.keys)
            mostBytes = max(mostBytes, need.bytes)
        }
        #expect(mostKeys * 4 == 152 && mostBytes == 5_370_944, "\(mostKeys) keys, \(mostBytes) bytes")
        #expect(mostKeys * 4 <= 256 && mostBytes < MeshCache.defaultMaxBytes)
    }

    /// The distinct cached records of `loops` and their bytes on four rows (32 per vertex, 12 per triangle).
    static func cacheNeed(_ level: Level, _ loops: [GustLoop]) -> (keys: Int, bytes: Int) {
        var seen: Set<String> = []
        var bytes: Int = 0
        for gusts in loops {
            let truth: BloomSceneTruth = Model.truth(level, gusts)
            for key in Model.keys(level, truth) where key.kind == .loop || key.kind == .flower || key.kind == .trail {
                let records: String = Model.records(level, gusts, key, tick: truth.focus, truth)
                guard seen.insert("\(key.kind.rawValue) \(key.index) \(records)").inserted else { continue }
                for row in 0...3 {
                    let count: BloomCount = Model.count(level, gusts, key, tick: truth.focus, row: row, truth)
                    bytes += 32 * count.v + 12 * count.t
                }
            }
        }
        return (seen.count, bytes)
    }

    /// Room for 8 record texts: when a ninth arrives, table and parts are cleared together, so no id ever names two
    /// stored meshes; every scene still equals `compile` and the builds are those of the written-out rule.
    @Test func internTableResetsWithTheCache() throws {
        let entry: PhaseGardenCurriculumEntry = try Self.entry("pg-081")
        let loops: [GustLoop] = Fixtures.witnesses[try Self.index("pg-081")]
        let cache: BloomSceneCache = BloomSceneCache(level: entry.level, partCap: 256, internCap: 8)
        var table: Set<String> = []
        var stored: Set<String> = []
        var builds: Int = 0
        var resets: Int = 0
        // Each loop twice in a row, on two rows: the rows share the texts, not the meshes.
        for tier in [3, 2, 3] {
            for request in 0..<(2 * loops.count) {
                let gusts: GustLoop = loops[request / 2]
                let truth: BloomSceneTruth = Model.truth(entry.level, gusts)
                for text in Model.cacheTexts(entry.level, gusts, tick: truth.focus, truth) {
                    if !table.contains(text) && table.count == 8 {
                        table.removeAll()
                        stored.removeAll()
                        resets += 1
                    }
                    table.insert(text)
                    if stored.insert("\(tier) \(text)").inserted { builds += 1 }
                }
                let cached: Scene = try cache.snapshot(gusts: gusts, tick: truth.focus, tier: tier)
                let compiled: Scene = try Compiler.compile(entry.level, gusts: gusts, tick: truth.focus, tier: tier)
                #expect(cached == compiled, "\(gusts.line) tier \(tier)")
                #expect(cache.partBuilds == builds, "\(gusts.line) tier \(tier): \(cache.partBuilds) of \(builds)")
            }
        }
        #expect(loops.count == 6 && resets > 6, "\(resets) resets")
        #expect(cache.levelBuilds == 2, "a reset keeps the level-only meshes")
    }

    /// SC-005: 24 loops (the five still witnesses and fx-small's path) at tier 3, compiled twice, one digest each. The
    /// other witnesses are bounded by spec §Replay strategy.
    @Test func replayGivesOneScenePerLoop() throws {
        var cases: [(level: Level, loops: [GustLoop])] = []
        for index in Fixtures.pinnedIndices where index < Fixtures.entries.count {
            cases.append((Fixtures.entries[index].level, Fixtures.witnesses[index]))
        }
        let small: Level = try Fixtures.fxSmall()
        cases.append((small, Fixtures.walk(small, from: small.startGusts, Fixtures.fxEdits)))
        var counts: [Int] = []
        for item in cases {
            var digests: Set<String> = []
            for gusts in item.loops {
                let tick: Int = Compiler.focusTick(item.level, gusts: gusts)
                let first: Scene = try Compiler.compile(item.level, gusts: gusts, tick: tick, tier: 3)
                let second: Scene = try Compiler.compile(item.level, gusts: gusts, tick: tick, tier: 3)
                #expect(first == second && first.digest == second.digest, "\(item.level.id) \(gusts.line)")
                digests.insert(first.digest)
            }
            #expect(digests.count == item.loops.count, "\(item.level.id): one digest per loop")
            counts.append(item.loops.count)
        }
        #expect(counts == [2, 3, 4, 5, 6, 4], "24 loops: \(counts)")
    }

    // MARK: T-R03G2104-026 — refusals and counterexamples (US4)

    /// FR-012, SC-007: eight refusals with `r3-g21.scene`, on `compile` and on a fresh cache, which builds nothing;
    /// the first failing check wins.
    @Test func refusals() throws {
        let small: Level = try Fixtures.fxSmall()
        let locked: Level = try Fixtures.locked()
        let start: GustLoop = small.startGusts
        let long: GustLoop = GustLoop(values: start.values + [0])
        let over: GustLoop = GustLoop(values: [0, 4, 0, 1, 0, 1])
        let under: GustLoop = GustLoop(values: [-1, 1, 0, 1, 0, 1])
        let moved: GustLoop = GustLoop(values: [2, 0, 1, 0, 2])
        let cases: [(level: Level, gusts: GustLoop, tick: Int, tier: Int, expected: SceneError)] = [
            (small, start, 0, -1, .tier(-1)),
            (small, start, 0, 4, .tier(4)),
            (small, start, -1, 0, .tick(-1)),
            (small, start, 25, 0, .tick(25)),
            (small, long, 0, 0, .gusts(reason: "slots")),
            (small, over, 0, 0, .gusts(reason: "slot 1")),
            (small, under, 0, 0, .gusts(reason: "slot 0")),
            (locked, moved, 0, 0, .gusts(reason: "locked 1")),
        ]
        #expect(cases.count == 8)
        for item in cases {
            let refused: SceneError? = Self.refusal(item.level, item.gusts, tick: item.tick, tier: item.tier)
            #expect(refused == item.expected, "\(item.expected): \(String(describing: refused))")
            #expect(refused?.reasonCode == "r3-g21.scene")
            let cache: BloomSceneCache = BloomSceneCache(level: item.level)
            var cached: SceneError?
            do throws(SceneError) {
                _ = try cache.snapshot(gusts: item.gusts, tick: item.tick, tier: item.tier)
            } catch {
                cached = error
            }
            #expect(cached == item.expected && cache.levelBuilds == 0 && cache.partBuilds == 0, "\(item.expected)")
        }
        // Tier before tick before the board; slots before a value; a value before a locked slot.
        #expect(Self.refusal(small, long, tick: 25, tier: 4) == .tier(4))
        #expect(Self.refusal(small, long, tick: 25, tier: 0) == .tick(25))
        #expect(Self.refusal(small, GustLoop(values: [9]), tick: 0, tier: 0) == .gusts(reason: "slots"))
        let both: GustLoop = GustLoop(values: [2, 0, 1, 0, 9])
        #expect(Self.refusal(locked, both, tick: 0, tier: 0) == .gusts(reason: "slot 4"))
        // The first and the last tick are inside.
        #expect(Self.refusal(small, start, tick: 0, tier: 3) == nil)
        #expect(Self.refusal(small, start, tick: 24, tier: 3) == nil)
        let others: [SceneError] = [.budget(tier: 0, vertices: 1), .mesh(part: "loop 0", reason: "open")]
        for error in others { #expect(error.reasonCode == "r3-g21.scene") }
    }

    /// The first board reason written again from `isBoard`'s rule, or nil.
    static func expectedReason(_ level: Level, _ gusts: GustLoop) -> String? {
        let values: [Int] = gusts.values
        if values.count != level.loop { return "slots" }
        for (slot, value) in values.enumerated() where value < 0 || value > level.flowerCount { return "slot \(slot)" }
        for slot in level.locked where values[slot] != level.gusts[slot] { return "locked \(slot)" }
        return nil
    }

    /// FR-012: 3,380 loops around the starts; `boardReason` is nil exactly where `isBoard` holds.
    @Test func refusalPopulation() {
        var tally: [String: Int] = [:]
        var wrong: [String] = []
        for entry in Fixtures.entries {
            let level: Level = entry.level
            let puzzle: PhaseGardenPuzzle = PhaseGardenPuzzle(level: level)
            let start: [Int] = level.startGusts.values
            var loops: [[Int]] = [start + [0], Array(start.dropLast())]
            for slot in 0..<level.loop {
                for value in -1...(level.flowerCount + 1) {
                    var values: [Int] = start
                    values[slot] = value
                    loops.append(values)
                }
            }
            for values in loops {
                let gusts: GustLoop = GustLoop(values: values)
                let reason: String? = Compiler.boardReason(level, gusts: gusts)
                if (reason == nil) != puzzle.isBoard(gusts) || reason != Self.expectedReason(level, gusts) {
                    wrong.append("\(level.id) \(values): \(reason ?? "board")")
                }
                var word: String = "board"
                if let reason { word = String(reason.prefix(while: { $0 != " " })) }
                tally[word, default: 0] += 1
            }
        }
        #expect(wrong.isEmpty, "\(wrong.count): \(wrong.prefix(3))")
        #expect(tally == ["board": 1_556, "slots": 200, "slot": 1_080, "locked": 544], "\(tally)")
    }

    /// SC-007: the three counterexamples of the spec on compiled scenes, and their counts over the witness loops.
    @Test func counterexamples() throws {
        let counts: BloomCounterexampleCounts = Fixtures.counterexampleCounts()
        #expect(counts.cascadeBlooms == 226 && counts.targetsNeedingCascade == 52 && counts.partialTicks == 284)
        #expect(counts.lateLoops == ["pg-091:31222020", "pg-096:21221221", "pg-097:33302132", "pg-097:33332132",
                                     "pg-099:20122210", "pg-099:20122220"], "\(counts.lateLoops)")
        // 1: flower 0 of pg-042 reaches 8 of 9 by growth and blooms by the nudge of flower 2.
        let first: PhaseGardenCurriculumEntry = try Self.entry("pg-042")
        #expect(first.target.line == "22212" && first.level.periods == [9, 9, 9])
        let ticks: [BloomTick] = PhaseGardenRun.ticks(first.level, first.target)
        #expect(ticks[6].phases == [7, 7, 8] && ticks[7].bloomed == [1, 2, 0])
        let cascade: Scene = try Compiler.compile(first.level, gusts: first.target, tick: 7, tier: 0)
        #expect(cascade.verdict == "synced:7+\(first.level.hold)")
        for k in 0..<3 {
            #expect(cascade.trails[k].blooms[7] == "c" && cascade.flowers[k].bloom == "c", "flower \(k) blooms")
        }
        // 2: flowers 1 and 2 of three bloom together at tick 1: two boxes and two spent pips.
        let pair: Int = try Self.index("pg-022")
        let level: Level = Fixtures.entries[pair].level
        let edited: GustLoop = try #require(Fixtures.witnesses[pair].dropFirst().first)
        #expect(edited.line == "2332")
        let lone: Scene = try Compiler.compile(level, gusts: edited, tick: 1, tier: 0)
        #expect(lone.trails[0].blooms[1] == "." && lone.flowers[0].bloom == nil && lone.flowers[0].lone == 0)
        for k in 1...2 {
            #expect(lone.trails[k].blooms[1] == "l" && lone.flowers[k].bloom == "l" && lone.flowers[k].lone == 1)
            #expect(level.stamina[k] >= 1, "flower \(k) has a pip to spend")
        }
        // 3: every flower of pg-091 blooms at 15 = H, too late for the hold of 2.
        let late: Int = try Self.index("pg-091")
        let garden: Level = Fixtures.entries[late].level
        let loop: GustLoop = GustLoop(values: [3, 1, 2, 2, 2, 0, 2, 0])
        #expect(Fixtures.witnesses[late].contains(loop) && garden.horizon == 15 && garden.hold == 2)
        let scene: Scene = try Compiler.compile(garden, gusts: loop, tick: 15, tier: 0)
        #expect(scene.judgement == "unsynced" && scene.verdict == nil && Fixtures.part(scene, .verdict, 0) == nil)
        for trail in scene.trails { #expect(trail.blooms.last == "c", "trail \(trail.flower) ends in a badge") }
    }

    // MARK: T-R03G2104-027 — the pins

    /// SC-005: the five still scenes at tier 0: digest as contract §4 defines it, equal on a second compile, equal to
    /// its pin once recorded. Prints `PROBE scene-digest <id> <hex>`.
    @Test func digestsArePinned() throws {
        for (position, index) in Fixtures.pinnedIndices.enumerated() {
            let id: String = String(format: "pg-%03d", index + 1)
            let entry: PhaseGardenCurriculumEntry = try Self.entry(id)
            let tick: Int = Self.stillTicks[position]
            #expect(Compiler.focusTick(entry.level, gusts: entry.target) == tick)
            let scene: Scene = try Compiler.compile(entry.level, gusts: entry.target, tick: tick, tier: 0)
            let again: Scene = try Compiler.compile(entry.level, gusts: entry.target, tick: tick, tier: 0)
            let digest: String = scene.digest
            print("PROBE scene-digest \(id) \(digest)")
            #expect(scene == again && again.digest == digest, "\(id): a second compile is equal")
            #expect(digest == Self.sceneDigest(scene), "\(id): contract §4's definition")
            let pin: String = Self.pinnedDigests[id] ?? "missing"
            #if DEBUG   // the optimiser changes last bits of sin and cos, so a mesh digest is a debug value
            if pin != "RECORD" { #expect(digest == pin, "\(id): pinned scene digest") }
            #else
            #expect(pin != "missing", "\(id): pinned scene digest")
            #endif
        }
    }

    /// The scene digest written again from contract §4.
    static func sceneDigest(_ scene: Scene) -> String {
        var text: String = "pg-scene 1\n\(scene.tier) \(scene.detailTier)\n"
        for part in scene.parts {
            text += "\(part.kind.rawValue) \(part.index) \(part.mesh.digest) \(part.records)\n"
        }
        return sha(text + "readout \(scene.readout)\njudgement \(scene.judgement)\n")
    }

    /// SC-008: prints `PROBE scene-compile-ms pg-096 <ms>` of the largest curriculum scene at tier 0. The time is read
    /// from the release run and never asserted.
    @Test func probeCompileTimeOfTheLargestLevel() throws {
        let entry: PhaseGardenCurriculumEntry = try Self.entry("pg-096")
        _ = try Compiler.compile(entry.level, gusts: entry.target, tick: 14, tier: 0)
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let scene: Scene = try Compiler.compile(entry.level, gusts: entry.target, tick: 14, tier: 0)
        let elapsed: Duration = clock.now - started
        let seconds: Double = Double(elapsed.components.seconds) + Double(elapsed.components.attoseconds) / 1e18
        print("PROBE scene-compile-ms \(entry.level.id) \(String(format: "%.3f", seconds * 1_000))")
        #expect(scene.vertexCount == 9_887)
    }
}

// Reasons that cannot fire on valid input (research D13) and the test that asserts each argument:
//
//  1. `.budget` at tiers 0 … 3                      rulesBoundFitsEveryTier
//  2. `.mesh` on a curriculum level                 everyCurriculumLevelCompiles, everyTickCompiles, everyPartIsClosed
//  3. `flatPrism` refusals (badges, tags)           loopShowsTheGusts, trailsFollowTheRun
//  4. `sectorRing` refusals                         loopShowsTheGusts, flowersShowTheTick
//  5. `Mesh.sphere`, `dialMark` refusals            trailsFollowTheRun, cursorMarksTheTick
//  6. `bevelledBox` clamp                           loopShowsTheGusts
//  7. `Mesh.capsule` refusals                       flowersShowTheTick, pollenShowsTheLinks
//  8. `Mesh.band` refusals                          verdictFollowsThePhysicalJudge
//  9. `glyphShape` refusal                          trailsFollowTheRun
// 10. `Mesh.beads` refusals                         trailsFollowTheRun, MeshBeadsTests.refusals (VisualCoreScenes)
// 11. `Mesh.merged` `.budget`, empty merge          rulesBoundFitsEveryTier
// 12. `unknownBudget` (→ `.tier`)                   budgetsExistForEveryTier
// 13. plan `cap`, `invalidItem`                     everySceneFitsItsTier
// 14. cache eviction on a witness replay            sceneCacheEvictsOldestPastItsCap
// 15. `cacheFailure` (`.mesh` through `MeshCache`)  cacheEqualsCompileAndCountsPartBuilds
