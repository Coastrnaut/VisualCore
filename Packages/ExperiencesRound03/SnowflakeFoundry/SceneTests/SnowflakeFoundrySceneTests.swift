// SnowflakeFoundrySceneTests — feature R03-G24-04 T-R03G2404-015, 016, 020, 022, 024, 025, 026 and 027 (agent B)
// (FR-R03G2404-001 … 012; SC-R03G2404-001 … 005 and 007; spec US1 … US4, edge cases, counterexamples 1 … 3;
// contracts/scene.md §1 … §5 and §7). 40 tests. The levels, the truth, the model and the shared walks are in
// SnowflakeFoundrySceneFixtures.swift.
//
// Expected numbers are the documents' or the g2404 model's (`.autonomy/private/lead-scripts/g2404`, probe.txt SHA-256
// bb1f7ecf…), never the Swift output. No test asserts a time.
//
// Pins: `pinnedDigests` starts as "RECORD"; `digestsArePinned` prints `PROBE scene-digest <id> <hex>` and compares only
// with a recorded pin, in debug builds. `SnowflakeFoundryScenePinSetTests` fails while a pin reads "RECORD".
//
// The table at the end maps the impossible states and the reasons that cannot fire to their tests.
import Foundation
import SnowflakeFoundryCore
import Testing
import VisualCoreMath
import VisualCoreScenes
import VisualCoreSimulation
@testable import SnowflakeFoundryScene

/// One line of the spec's scene table.
struct SnowflakeFoundryKnownScene: Sendable {
    /// The level id.
    let id: String
    /// "start", "target" or "solution".
    let label: String
    /// The parts.
    let parts: Int
    /// Vertices on rows 0 … 3.
    let vertices: [Int]
    /// Triangles on rows 0 … 3.
    let triangles: [Int]
    /// The judgement.
    let judgement: String
}

/// The least visible area of one kind of shape and where it was found.
struct SnowflakeFoundryArea: Sendable {
    /// Pixels.
    var pixels: Int
    /// The scene.
    var place: String
}

/// The scene compiler's tests (R03-G24-04).
@Suite struct SnowflakeFoundrySceneTests {
    typealias Compiler = SnowflakeFoundrySceneCompiler
    typealias Level = SnowflakeFoundryLevel
    typealias Rule = SnowflakeFoundryRule
    typealias Cell = SnowflakeFoundryCell
    typealias Scene = SnowflakeFoundrySceneSnapshot
    typealias SceneError = SnowflakeFoundrySceneError
    typealias Kind = SnowflakeFoundryScenePartKind
    typealias Entry = SnowflakeFoundryCurriculumEntry
    typealias Fixtures = SnowflakeFoundrySceneFixtures
    typealias Truth = SnowflakeFoundrySceneTruth
    typealias Model = SnowflakeFoundrySceneModel
    typealias Places = SnowflakeFoundryScenePlaces
    typealias Taker = SnowflakeFoundryTaker
    typealias Row = SnowflakeFoundrySweepRow
    typealias Box = SnowflakeFoundryBox
    typealias Footprint = SnowflakeFoundryFootprint

    /// The scene digests of the five still levels at their targets, last tick, tier 0.
    static let pinnedDigests: [String: String] = [
        "sf-001": "27f3075f61c68a69b71932e64736197e374d08d61f1054f4922a2d6a81b3c1b2",
        "sf-021": "ea177a4057f24d29bdbe277711ad1b999436b3df52df157faa261a7c07662a9b",
        "sf-041": "f6b45be4a75f3b862d0ddadb8de4dd8416158cb3da4ba513165b0ba51b8a6be3",
        "sf-061": "62903d1dfacf72e5b5254bb34977f8619d27d2548941b3fce5ff217d82252703",
        "sf-081": "b450543543a74d8d714655d30790393dbcea82d0822b89d117ec4d5e568b29e8",
    ]
    /// The vertices of "Crystal solids" per tier (spec US2-1).
    static let budgets: [Int] = [262_144, 157_286, 91_750, 52_428]

    /// Spec §Model predictions, Scenes at the last tick, and sf-014 and sf-099 from the data model's extremes.
    static let known: [SnowflakeFoundryKnownScene] = [
        SnowflakeFoundryKnownScene(id: "sf-001", label: "target", parts: 16, vertices: [9_538, 7_506, 6_378, 4_954],
                                   triangles: [11_024, 7_472, 6_324, 3_988], judgement: "solved"),
        SnowflakeFoundryKnownScene(id: "sf-021", label: "target", parts: 16, vertices: [11_958, 9_926, 7_466, 6_042],
                                   triangles: [12_188, 8_636, 6_708, 4_372], judgement: "solved"),
        SnowflakeFoundryKnownScene(id: "sf-041", label: "target", parts: 16, vertices: [12_384, 10_476, 8_076, 6_744],
                                   triangles: [12_124, 8_776, 6_892, 4_696], judgement: "solved"),
        SnowflakeFoundryKnownScene(id: "sf-061", label: "target", parts: 16, vertices: [14_927, 13_267, 9_535, 8_387],
                                   triangles: [12_784, 9_844, 7_116, 5_200], judgement: "solved"),
        SnowflakeFoundryKnownScene(id: "sf-081", label: "target", parts: 16,
                                   vertices: [20_883, 19_223, 13_091, 11_943],
                                   triangles: [16_024, 13_084, 8_948, 7_032], judgement: "solved"),
        SnowflakeFoundryKnownScene(id: "sf-087", label: "target", parts: 16,
                                   vertices: [23_526, 21_990, 13_386, 12_330],
                                   triangles: [17_028, 14_292, 8_572, 6_796], judgement: "solved"),
        SnowflakeFoundryKnownScene(id: "sf-019", label: "start", parts: 15, vertices: [6_753, 5_109, 4_857, 3_693],
                                   triangles: [7_668, 4_824, 4_572, 2_688], judgement: "missing:-1.-1"),
        SnowflakeFoundryKnownScene(id: "r03-g24-fx-small", label: "start", parts: 16,
                                   vertices: [10_015, 8_743, 6_835, 5_947], triangles: [8_660, 6_428, 5_120, 3_656],
                                   judgement: "missing:1.-2"),
        SnowflakeFoundryKnownScene(id: "r03-g24-fx-small", label: "solution", parts: 16,
                                   vertices: [9_637, 8_101, 6_517, 5_461], triangles: [9_912, 7_176, 5_620, 3_844],
                                   judgement: "solved"),
        SnowflakeFoundryKnownScene(id: "r03-g24-cx-symmetry", label: "start", parts: 16,
                                   vertices: [8_311, 7_039, 5_455, 4_567], triangles: [7_964, 5_732, 4_580, 3_116],
                                   judgement: "impossible"),
        SnowflakeFoundryKnownScene(id: "r03-g24-wide", label: "solution", parts: 16,
                                   vertices: [23_993, 22_457, 15_185, 14_129],
                                   triangles: [17_548, 14_812, 10_112, 8_336], judgement: "solved"),
    ]

    // MARK: Helpers

    /// Requires no problem of `category` in any sweep and complete sweeps.
    static func expectNone(_ category: String) {
        for rows in [Fixtures.last, Fixtures.every, Fixtures.fixtureScenes] {
            var found: [String] = []
            var failed: [String] = []
            for row in rows {
                for text in row.problems where text.hasPrefix(category + ":") { found.append(text) }
                for text in row.problems where text.hasPrefix("compile:") { failed.append("\(row.id) \(text)") }
            }
            #expect(found.isEmpty, "\(found.count) \(category): \(found.prefix(3))")
            #expect(failed.isEmpty, "\(failed.count) failed: \(failed.prefix(3))")
        }
        #expect(Fixtures.last.count == 800 && Fixtures.every.count == 1_004 && Fixtures.fixtureScenes.count == 24)
        #expect(Fixtures.compiled.count == (Fixtures.full ? 800 : 436))
    }

    /// The entry "sf-NNN".
    static func entry(_ id: String) throws -> Entry {
        try #require(Fixtures.entries.first { $0.level.id == id }, "no entry \(id)")
    }

    /// The rule of six digits.
    static func rule(_ line: String) -> Rule { Rule(dials: line.compactMap(\.wholeNumberValue)) }

    /// The start rule.
    static func start(_ level: Level) -> Rule { Rule(dials: level.dials) }

    /// A part of a scene with the ranges of its shapes, compared with the model.
    struct Opened {
        /// The mesh.
        let mesh: Mesh
        /// The records.
        let records: String
        /// The model's shapes.
        let pieces: [SnowflakeFoundryPiece]
        /// The ranges.
        let runs: [(vertices: Range<Int>, triangles: Range<Int>)]

        /// The box of shape n.
        func box(_ n: Int) -> SnowflakeFoundryBox { SnowflakeFoundryBox(mesh.positions[runs[n].vertices]) }
        /// The footprint of shape n.
        func footprint(_ n: Int) -> SnowflakeFoundryFootprint {
            SnowflakeFoundryFootprint(mesh, runs[n].triangles)
        }
    }

    /// The part `kind` `index` of a scene with the model's shapes, or nil where the counts differ or it is absent.
    static func opened(_ scene: Scene, _ level: Level, _ truth: Truth, _ kind: Kind, _ index: Int = 0) -> Opened? {
        let row: Int = scene.detailTier
        let parts: [SnowflakeFoundryExpectedPart] = Model.parts(level, scene.rule, truth, tick: scene.tick, row: row)
        guard let want = parts.first(where: { $0.kind == kind && $0.index == index }),
              let part = Fixtures.part(scene, kind, index), part.mesh.positions.count == want.count.v,
              part.mesh.triangleCount == want.count.t else { return nil }
        let pieces: [SnowflakeFoundryPiece] = Model.pieces(want, level, scene.rule, truth, tick: scene.tick, row: row,
                                                           Places(level.mould))
        return Opened(mesh: part.mesh, records: part.records, pieces: pieces, runs: Taker.runs(pieces))
    }

    /// As `opened`, and every shape compared with the model's.
    static func open(_ scene: Scene, _ level: Level, _ truth: Truth, _ kind: Kind, _ index: Int = 0) -> Opened? {
        guard let part = opened(scene, level, truth, kind, index) else { return nil }
        let problems: [String] = Taker.problems(part.mesh, part.pieces)
        #expect(problems.isEmpty, "\(level.id) \(kind) \(index): \(problems.prefix(3))")
        return problems.isEmpty ? part : nil
    }

    /// The levels whose gaps are measured: every fifth, the still levels among them, and the seven narrow ones.
    static let measured: Set<String> = narrow.union(stride(from: 1, through: 96, by: 5).map {
        String(format: "sf-%03d", $0)
    })

    /// Everything the sweep measures on the last-tick scenes of one rule on rows 0 and 3.
    static func measure(_ level: Level, _ truth: Truth, _ label: String, _ fine: Scene,
                        _ coarse: Scene) -> SnowflakeFoundryMeasure {
        var found: SnowflakeFoundryMeasure = SnowflakeFoundryMeasure()
        found.walls = walls(level, coarse)
        if measured.contains(level.id) {
            found.gaps = gaps(level, truth, fine).merging(gaps(level, truth, coarse)) { min($0, $1) }
        }
        found.moved = moved(level, truth, fine, coarse)
        found.fine = visible(level, truth, label, fine)
        if narrow.contains(level.id) { found.coarse = visible(level, truth, label, coarse) }
        return found
    }

    /// The 200 measures; fewer only when a scene was refused, which `expectNone` reports.
    static func measures() -> [SnowflakeFoundryMeasure] { Fixtures.sweeps.flatMap(\.measures) }

    /// Per kind the least distance of a vertex from the walls' inner sides.
    static func walls(_ level: Level, _ scene: Scene) -> [String: Double] {
        let places: Places = Places(level.mould)
        var least: [String: Double] = [:]
        for part in scene.parts {
            guard [.studs, .target, .seeds, .arms, .ice, .verdict].contains(part.kind) else { continue }
            if part.kind == .verdict && part.records == "solved" { continue }
            least[part.kind.rawValue] = places.wallMargin(part.mesh.positions[...])
        }
        return least
    }

    /// The refusal of `compile`, or nil.
    static func refusal(_ level: Level, _ rule: Rule, _ tick: Int, _ tier: Int) -> SceneError? {
        do throws(SceneError) {
            _ = try Compiler.compile(level, rule: rule, tick: tick, tier: tier)
            return nil
        } catch {
            return error
        }
    }

    /// Every mould the rules allow: six bounds 1 … 6, every facet touching a cell.
    static func moulds() -> [[Int]] {
        var found: [[Int]] = []
        for number in 0..<46_656 {
            var rest: Int = number
            var d: [Int] = []
            for _ in 0...5 {
                d.append(rest % 6 + 1)
                rest /= 6
            }
            var legal: Bool = true
            for i in 0...5 where d[(i + 5) % 6] + d[(i + 1) % 6] < d[i] { legal = false }
            if legal { found.append(d) }
        }
        return found
    }

    /// All levels: the ten fixtures and the curriculum.
    static func levels() throws -> [Level] { try Fixtures.all() + Fixtures.entries.map(\.level) }

    static func near(_ a: Double, _ b: Double) -> Bool { Model.near(a, b) }
    static func near(_ a: Vec3, _ b: Vec3) -> Bool { Model.near(a, b) }

    // MARK: T-R03G2404-015 — parts, dials, clock and points (US1)

    /// The rebuilt levels are R03-G24-01's: ten fingerprints; 100 entries; the truth agrees with the kernel's frames,
    /// judgement and readout on every start and target.
    @Test func fixturesAreR03G2401s() throws {
        let levels: [Level] = try Fixtures.all()
        #expect(levels.count == 10 && Fixtures.fingerprints.count == 10)
        for (n, level) in levels.enumerated() { #expect(level.fingerprint == Fixtures.fingerprints[n], "\(level.id)") }
        #expect(Fixtures.entries.count == 100)
        #expect(Fixtures.fxPath().map(\.line) == ["100220", "110220", "112220", "112020", "112021"])
        // R03-G24-01's readout pins of fx-small's start and solution.
        #expect(Truth(levels[0], Self.start(levels[0])).readout.hasPrefix("40487f8c"))
        #expect(Truth(levels[0], Fixtures.solution).readout
                == "847bce93277ee72af6e6174f8c0990a8a857ad41f5a9b95441f4df86af0cc239")
        var rules: Int = 0
        for entry in Fixtures.entries {
            let walk: [Rule] = Fixtures.witness(entry)
            #expect(walk.last == entry.target, "\(entry.level.id)")
            for rule in walk {
                rules += 1
                let truth: Truth = Truth(entry.level, rule)
                let frames: [[Cell]] = truth.frames.map { $0.map(\.cell) }
                #expect(frames == SnowflakeFoundryMould.frames(entry.level, rule), "\(entry.level.id) \(rule.line)")
            }
        }
        #expect(rules == 410)
    }

    /// SC-001: 800 scenes at the last tick with the model's parts, order, vertices and triangles; row sums, extremes
    /// and named scenes. The short sweep compiles all 200 on tiers 0 and 3 and 18 on tiers 1 and 2; in its sums of rows
    /// 1 and 2 the other 182 are the test-side model's (`Fixtures.full`).
    @Test func everyCurriculumLevelCompiles() {
        for category in ["parts", "counts", "snapshot", "bounds"] { Self.expectNone(category) }
        #expect(Kind.allCases.map(\.rawValue) == ["mould", "rim", "studs", "target", "seeds", "console", "dial",
                                                  "clock", "arms", "ice", "verdict"])
        let vertexSums: [Int] = [2_249_058, 1_911_962, 1_506_650, 1_270_482]
        let triangleSums: [Int] = [2_117_936, 1_528_520, 1_224_904, 837_344]
        let most: [(id: String, vertices: Int)] = [("sf-087", 23_526), ("sf-087", 21_990), ("sf-099", 13_939),
                                                   ("sf-099", 12_883)]
        let least: [(id: String, vertices: Int)] = [("sf-019", 6_753), ("sf-014", 5_109), ("sf-019", 4_857),
                                                    ("sf-014", 3_617)]
        for tier in 0...3 {
            let rows: [Row] = Fixtures.last.filter { $0.tier == tier }
            var parts: [Int: Int] = [:]
            for row in rows { parts[row.kinds.count, default: 0] += 1 }
            #expect(parts == [16: 134, 15: 65, 14: 1], "tier \(tier): \(parts)")
            #expect(rows.reduce(0) { $0 + $1.vertexCount } == vertexSums[tier], "tier \(tier): vertices")
            #expect(rows.reduce(0) { $0 + $1.triangleCount } == triangleSums[tier], "tier \(tier): triangles")
            let high: Row? = rows.max { $0.vertexCount < $1.vertexCount }
            let low: Row? = rows.min { $0.vertexCount < $1.vertexCount }
            #expect(high?.id == most[tier].id && high?.label == "target" && high?.vertexCount == most[tier].vertices)
            #expect(low?.id == least[tier].id && low?.label == "start" && low?.vertexCount == least[tier].vertices)
        }
        #expect(Fixtures.last.count == 800)
        for row in Fixtures.last where row.kinds.count == 14 { #expect(row.id == "sf-058" && row.label == "start") }
        for scene in Self.known {
            let rows: [Row] = (Fixtures.last + Fixtures.fixtureScenes).filter {
                $0.id == scene.id && $0.label == scene.label
            }
            #expect(rows.map(\.vertexCount) == scene.vertices, "\(scene.id): \(rows.map(\.vertexCount))")
            #expect(rows.map(\.triangleCount) == scene.triangles, "\(scene.id): \(rows.map(\.triangleCount))")
            for row in rows { #expect(row.kinds.count == scene.parts && row.judgement == scene.judgement, "\(row.id)") }
        }
    }

    /// SC-001: 1,004 scenes on tier 3; 13 … 15 parts before the last tick; the largest frames.
    @Test func everyTickCompilesOnTierThree() {
        for category in ["parts", "counts", "snapshot"] { Self.expectNone(category) }
        var all: [Int: Int] = [:]
        var first: [Int: Int] = [:]
        var spires: Int = 0
        var arms: Int = 0
        for row in Fixtures.every {
            all[row.kinds.count, default: 0] += 1
            if row.tick == 0 { first[row.kinds.count, default: 0] += 1 }
            #expect(row.kinds.contains(.verdict) == (row.verdict != nil), "\(row.id) \(row.label) \(row.tick)")
            if row.verdict == nil { #expect((13...15).contains(row.kinds.count), "\(row.id) \(row.tick)") }
            spires = max(spires, row.shapes(.ice, 72))
            arms = max(arms, row.shapes(.arms, 24))
        }
        #expect(all == [13: 6, 14: 369, 15: 495, 16: 134], "\(all)")
        #expect(first == [13: 2, 14: 170, 15: 28], "\(first)")
        #expect(spires == 75 && arms == 163, "\(spires) spires, \(arms) arms")
        #expect(Fixtures.every.reduce(0) { $0 + $1.vertexCount } == 5_876_876)
        #expect(Fixtures.every.reduce(0) { $0 + $1.triangleCount } == 3_866_652)
    }

    /// C1: facet i is d(i − 1) + d(i + 1) − d(i) + 1 long on every legal mould, its corners are lattice points, and
    /// origin, pitch and console follow the outline's box; the shortest mould has six sides and six bars.
    @Test func outlineIsTheFacets() throws {
        let moulds: [[Int]] = Self.moulds()
        #expect(moulds.count == 26_520)
        let wrong: [[Int]] = Fixtures.each(moulds.count) { (n: Int) -> [Int] in
            let d: [Int] = moulds[n]
            var steps: [Int] = []
            for i in 0...5 {
                steps.append(d[(i + 5) % 6] + d[(i + 1) % 6] - d[i])
                for offset in [1.0, 0.875] {
                    let mine: (q: Double, r: Double) = Places.corner(d, i, offset)
                    let seam: (q: Double, r: Double) = SnowflakeFoundrySceneLayout.corner(d, i, offset: offset)
                    if mine.q != seam.q || mine.r != seam.r { return d }
                }
                let a: (q: Double, r: Double) = SnowflakeFoundrySceneLayout.corner(d, i, offset: 1)
                let b: (q: Double, r: Double) = SnowflakeFoundrySceneLayout.corner(d, (i + 1) % 6, offset: 1)
                let dq: Double = b.q - a.q
                let dr: Double = b.r - a.r
                if (abs(dq) + abs(dr) + abs(dq + dr)) / 2 != Double(steps[i] + 1) || a.q != a.q.rounded() { return d }
            }
            return SnowflakeFoundrySceneLayout.facetSteps(d) == steps && (steps.min() ?? -1) >= 0 ? [] : d
        }
        let bad: [[Int]] = wrong.filter { !$0.isEmpty }
        #expect(wrong.count == 26_520 && bad.isEmpty, "\(bad.prefix(3))")
        for level in try Self.levels() {
            let mine: Places = Places(level.mould)
            let seam: SnowflakeFoundrySceneLayout = SnowflakeFoundrySceneLayout(level: level)
            #expect(seam.origin.x == -mine.cx && Self.near(seam.origin, Vec3(-mine.cx, 0, mine.cr * Places.row)))
            #expect(Self.near(seam.pitch, mine.pitch) && Self.near(seam.consoleNorth, mine.north), "\(level.id)")
            #expect(mine.pitch >= 1.2 && mine.pitch <= 3.36 + 1e-9)
        }
        // sf-045 has a facet of one cell: its outer side is one step, its bar 0.635 long.
        let entry: Entry = try Self.entry("sf-045")
        let truth: Truth = Truth(entry.level, entry.target)
        let scene: Scene = try Compiler.compile(entry.level, rule: entry.target, tick: entry.level.ticks, tier: 0)
        let slab: Opened = try #require(Self.open(scene, entry.level, truth, .mould))
        let rim: Opened = try #require(Self.open(scene, entry.level, truth, .rim))
        #expect(slab.footprint(0).points.count == 6 && rim.runs.count == 6)
        #expect(rim.records.split(separator: ",").contains("0"), "\(rim.records)")
        var shortest: Double = Double.infinity
        for n in 0...5 {
            let box: Box = rim.box(n)
            #expect(Self.near(box.low.y, 0.20) && Self.near(box.high.y, 0.44), "bar \(n)")
            guard case .box(_, let along, _, _) = rim.pieces[n].form else { continue }
            var low: Double = Double.infinity
            var high: Double = -Double.infinity
            for p in rim.mesh.positions[rim.runs[n].vertices] {
                low = min(low, p.dot(along))
                high = max(high, p.dot(along))
            }
            shortest = min(shortest, high - low)
        }
        #expect(Self.near(shortest, 0.635), "shortest bar \(shortest)")
    }

    /// FR-002: every shape of a cell stays inside the walls, on regular and other moulds; a plinth comes no nearer
    /// than 0.1678.
    @Test func cellShapesStayInsideTheWalls() throws {
        var found: [[String: Double]] = Self.measures().map(\.walls)
        #expect(found.count == 200)
        for level in try Fixtures.all() {
            found.append(Self.walls(level, try Compiler.compile(level, rule: Self.start(level), tick: level.ticks,
                                                                tier: 3)))
        }
        var least: [String: Double] = [:]
        for item in found { for (word, value) in item { least[word] = min(least[word] ?? 9, value) } }
        print("PROBE wall-margin \(least.sorted { $0.key < $1.key })")
        // 7/8 of a row less half a wall and the plinth's radius: 0.7578 − 0.05 − 0.54.
        let plinth: Double = 0.875 * Places.row - 0.59
        #expect(String(format: "%.4f", plinth) == "0.1678")
        #expect(Self.near(least["target"] ?? 0, plinth))
        for word in ["studs", "seeds", "arms", "ice", "verdict"] {
            #expect((least[word] ?? -1) >= plinth - 1e-9, "\(word)")
        }
        #expect(Fixtures.entries.filter { Set($0.level.mould).count > 1 }.count == 60)
    }

    /// FR-003: a bar per facet, a plinth per target cell, a stud per other cell, a star per seed, each in its place and
    /// in record order; no `studs` part on sf-058.
    @Test func levelPartsShowTheLevel() throws {
        for word in ["mould", "rim", "studs", "target", "seeds", "console"] { Self.expectNone(word) }
        for tier in [0, 3] {
            let rows: [Row] = Fixtures.last.filter { $0.tier == tier }
            #expect(rows.reduce(0) { $0 + $1.shapes(.rim, tier == 0 ? 380 : 92) } == 1_200)
            #expect(rows.reduce(0) { $0 + $1.shapes(.target, 36) } == 4_634, "plinths")
            #expect(rows.reduce(0) { $0 + $1.shapes(.studs, 17) } == 3_832, "studs")
            #expect(rows.reduce(0) { $0 + $1.shapes(.seeds, 72) } == 356, "stars")
        }
        for row in Fixtures.every { #expect(row.kinds.contains(.studs) == (row.id != "sf-058"), "\(row.id)") }
        // sf-001's mould 3,3,3,3,3,3 in numbers: seven plinths in the south-east, one seed on its corner 3.-3.
        let entry: Entry = try Self.entry("sf-001")
        let truth: Truth = Truth(entry.level, entry.target)
        let scene: Scene = try Compiler.compile(entry.level, rule: entry.target, tick: 2, tier: 0)
        let target: Opened = try #require(Self.open(scene, entry.level, truth, .target))
        #expect(target.records == "1.-3,2.-3,3.-3,2.-2,3.-2,1.-1,3.-1" && target.runs.count == 7)
        let xs: [Double] = [-0.5, 0.5, 1.5, 1, 2, 0.5, 2.5]
        let lines: [Double] = [3, 3, 3, 2, 2, 1, 1]
        for n in 0..<7 {
            let box: Box = target.box(n)
            #expect(Self.near(box.middle, Vec3(xs[n], 0.26, lines[n] * Places.row)), "plinth \(n) at \(box.middle)")
            #expect(Self.near(box.high.z - box.low.z, 1.08) && Self.near(box.high.y - box.low.y, 0.12), "plinth \(n)")
        }
        let seeds: Opened = try #require(Self.open(scene, entry.level, truth, .seeds))
        #expect(seeds.records == "3.-3" && Self.near(seeds.box(0).middle, Vec3(1.5, 0.335, 3 * Places.row)))
        #expect(Self.near(seeds.box(0).high.z - seeds.box(0).low.z, 0.92), "tips to north and south")
        // Facet 0 looks east: its bar's axis is 7/8 of a row beyond the cells 3.r.
        let rim: Opened = try #require(Self.open(scene, entry.level, truth, .rim))
        let east: Vec3 = rim.box(0).middle
        let distance: Double = (3.875 * 3.875 * 0.75 + 0.32 * 0.32).squareRoot()
        #expect(rim.records == "3,3,3,3,3,3" && Self.near(east.length, distance))
        // Its middle cell would be 3.-1.5, at x 2.25 and 1.5 rows beyond the middle: north is −z.
        #expect(east.x > 0 && Self.near(east.z, east.x / 3.0.squareRoot()), "facet 0 at \(east)")
    }

    /// FR-004: k tall tiles from E on, the value's middle shape, ball or bar; lock and value of every start and target.
    @Test func dialsShowCountValueAndLock() throws {
        Self.expectNone("dial")
        var levels: [(level: Level, rule: Rule)] = []
        let withLocks: Level = try Fixtures.locked()
        levels.append((withLocks, Self.start(withLocks)))
        levels.append((try Fixtures.fxSmall(), Fixtures.solution))
        for (level, rule) in levels {
            let truth: Truth = Truth(level, rule)
            let p: Double = Compiler.dialPitch(level)
            for tier in [0, 3] {
                let scene: Scene = try Compiler.compile(level, rule: rule, tick: 0, tier: tier)
                for i in 0...5 {
                    let dial: Opened = try #require(Self.open(scene, level, truth, .dial, i))
                    let foot: Vec3 = Compiler.dialPoint(level, i)
                    let locked: Bool = level.locked.contains(i)
                    #expect(dial.records == "\(rule.dials[i])" + (locked ? "l" : "") && dial.runs.count == 8)
                    for n in 0...5 {
                        let box: Box = dial.box(n)
                        let height: Double = box.high.y - box.low.y
                        #expect(Self.near(height, (n < i + 1 ? 0.20 : 0.04) * p), "dial \(i) tile \(n)")
                        let angle: Double = Double(n) * Double.pi / 3
                        let place: Vec3 = foot + Vec3(cos(angle), 0, -sin(angle)) * (0.27 * p)
                        let off: Vec3 = box.middle - place
                        #expect(Self.near(off.x, 0) && Self.near(off.z, 0), "dial \(i) tile \(n)")
                    }
                    let middle: Box = dial.box(6)
                    let heights: [Double] = [0.05, 0.46, 0.10]
                    #expect(Self.near(middle.high.y - 0.20, heights[rule.dials[i]] * p), "dial \(i): middle")
                    // Only the ring is hollow: no vertex nearer to the axis than 0.06 P.
                    var inner: Double = Double.infinity
                    for q in dial.mesh.positions[dial.runs[6].vertices] {
                        inner = min(inner, Vec2(q.x - foot.x, q.z - foot.z).length)
                    }
                    if rule.dials[i] == 2 { #expect(Self.near(inner, 0.06 * p)) }
                    if rule.dials[i] == 1 { #expect(Self.near(inner, 0)) }
                    if rule.dials[i] == 0 { #expect(Self.near(inner, 0.10 * p)) }
                    let mark: Box = dial.box(7)
                    let wide: Double = mark.high.x - mark.low.x
                    #expect(locked ? Self.near(wide, 0.60 * p) : wide <= 0.14 * p + 1e-9, "dial \(i): mark")
                    #expect(Self.near(mark.high.y - mark.low.y, 0.14 * p) && Self.near(mark.low.y, 0.20))
                    #expect(abs(mark.middle.z - foot.z - 0.50 * p) < 0.02 * p, "dial \(i): mark to the south")
                }
            }
        }
        var values: [Int] = [0, 0, 0]
        var bars: Int = 0
        for entry in Fixtures.entries {
            for rule in [Self.start(entry.level), entry.target] { for value in rule.dials { values[value] += 1 } }
            bars += 2 * entry.level.locked.count
        }
        #expect(values == [386, 470, 344] && bars == 454, "\(values) \(bars)")
    }

    /// FR-004: T pips from west to east, the first `tick` tall, on wide at every tick; 4,712 pips in the sweep.
    @Test func clockShowsTheTick() throws {
        Self.expectNone("clock")
        #expect(Fixtures.every.reduce(0) { $0 + $1.shapes(.clock, 36) } == 4_712)
        let level: Level = try Fixtures.wide()
        let truth: Truth = Truth(level, Self.start(level))
        let p: Double = 3.36
        for tick in 0...8 {
            let scene: Scene = try Compiler.compile(level, rule: Self.start(level), tick: tick, tier: 3)
            let clock: Opened = try #require(Self.open(scene, level, truth, .clock))
            #expect(clock.records == "\(tick)/8" && clock.runs.count == 8)
            var tall: [Bool] = []
            for n in 0...7 {
                let box: Box = clock.box(n)
                tall.append(Self.near(box.high.y, 0.20 + 0.24 * p))
                #expect(tall[n] || Self.near(box.high.y, 0.20 + 0.05 * p), "pip \(n)")
                #expect(Self.near(box.middle.x, (Double(n) - 3.5) * p / 3), "pip \(n) from the west")
            }
            #expect(tall == (0...7).map { $0 < tick }, "tick \(tick)")
        }
    }

    /// FR-007: `cellPoint` and `dialPoint` are the feet of the compiled shapes; a dial index is clamped.
    @Test func pointsAreTheMarks() throws {
        for level in try Self.levels() {
            let places: Places = Places(level.mould)
            #expect(Self.near(Compiler.dialPitch(level), places.pitch), "\(level.id): pitch")
            for cell in Truth.cells(level.mould) {
                #expect(Self.near(Compiler.cellPoint(level, cell), places.at(cell, 0.20)), "\(level.id) \(cell.text)")
            }
            for i in 0...5 {
                #expect(Self.near(Compiler.dialPoint(level, i), places.dial(i, 0.20)), "\(level.id) \(i)")
            }
            #expect(Compiler.dialPoint(level, -1) == Compiler.dialPoint(level, 0))
            #expect(Compiler.dialPoint(level, 6) == Compiler.dialPoint(level, 5))
            #expect(Compiler.dialPoint(level, Int.min) == Compiler.dialPoint(level, 0))
            #expect(Compiler.dialPoint(level, Int.max) == Compiler.dialPoint(level, 5))
        }
        let outside: Vec3 = Compiler.cellPoint(try Fixtures.fxSmall(), Cell(q: 9, r: -4))
        #expect(Self.near(outside, Vec3(7, 0.20, 4 * Places.row)), "a cell outside is placed the same way")
        for id in ["sf-041", "sf-087"] {
            let entry: Entry = try Self.entry(id)
            let level: Level = entry.level
            let truth: Truth = Truth(level, entry.target)
            let scene: Scene = try Compiler.compile(level, rule: entry.target, tick: level.ticks, tier: 0)
            let ice: Opened = try #require(Self.open(scene, level, truth, .ice))
            for (n, item) in scene.ice.enumerated() {
                let box: Box = ice.box(n)
                let foot: Vec3 = Vec3(box.middle.x, box.low.y, box.middle.z)
                #expect(Self.near(foot, Compiler.cellPoint(level, item.cell)), "\(id) \(item.cell.text)")
            }
            for i in 0...5 {
                let dial: Opened = try #require(Self.open(scene, level, truth, .dial, i))
                let middle: Box = dial.box(6)
                #expect(Self.near(Vec3(middle.middle.x, middle.low.y, middle.middle.z), Compiler.dialPoint(level, i)))
            }
        }
    }

    // MARK: T-R03G2404-016 — growth, verdict, camera and visibility (US1)

    /// FR-005: a spire for exactly the cells of the frame, in record order, at every tick; seeds always have one.
    @Test func spiresStandOnTheFrame() throws {
        Self.expectNone("ice")
        #expect(Fixtures.every.reduce(0) { $0 + $1.shapes(.ice, 72) } == 10_909)
        for (tier, size) in [(0, 108), (3, 72)] {
            #expect(Fixtures.last.reduce(0) { $0 + ($1.tier == tier ? $1.shapes(.ice, size) : 0) } == 2_948)
        }
        let level: Level = try Fixtures.fxSmall()
        let truth: Truth = Truth(level, Fixtures.solution)
        let counts: [Int] = truth.frames.map(\.count)
        for tick in 0...4 {
            let scene: Scene = try Compiler.compile(level, rule: Fixtures.solution, tick: tick, tier: 0)
            let ice: Opened = try #require(Self.open(scene, level, truth, .ice))
            #expect(ice.runs.count == counts[tick] && scene.ice.count == counts[tick], "tick \(tick)")
            // The mould is symmetric, so cell q.r stands at (q + r ÷ 2, −r · √3 ÷ 2).
            for (n, text) in ice.records.split(separator: ",").enumerated() {
                let name: [Substring] = text.split(separator: ":")
                let cell: Cell = Fixtures.cells(String(name[0]))[0]
                let place: Vec3 = Vec3(Double(cell.q) + Double(cell.r) / 2, 0, -Double(cell.r) * Places.row)
                let middle: Vec3 = ice.box(n).middle
                #expect(Self.near(middle.x, place.x) && Self.near(middle.z, place.z), "tick \(tick) \(text)")
            }
            let there: Set<Cell> = Set(scene.ice.map(\.cell))
            #expect(there.contains(Cell(q: 0, r: 0)) && there.contains(Cell(q: 1, r: 1)), "both seeds at \(tick)")
        }
        #expect(counts.first == 2 && counts.last == 12)
    }

    /// FR-005: 0.42 + 0.06 · age high; the age counts from the last freezing, in 51 targets for a cell that froze
    /// again; `iceAges` on hand-made frames.
    @Test func spireHeightIsTheAge() throws {
        Self.expectNone("ice")
        let level: Level = try Fixtures.fxSmall()
        let scene: Scene = try Compiler.compile(level, rule: Fixtures.solution, tick: 4, tier: 0)
        let ice: Opened = try #require(Self.open(scene, level, Truth(level, Fixtures.solution), .ice))
        let ages: [Int] = [1, 1, 2, 2, 4, 1, 2, 1, 4, 1, 0, 2]   // spec: 4 less the tick of the ice line
        #expect(scene.ice.map(\.age) == ages)
        for n in 0..<min(ages.count, ice.runs.count) {
            let height: Double = ice.box(n).high.y - ice.box(n).low.y
            #expect(Self.near(height, 0.42 + 0.06 * Double(ages[n])), "spire \(n): \(height)")
        }
        let a: Cell = Cell(q: 0, r: 0)
        let b: Cell = Cell(q: 1, r: 0)
        let frames: [[Cell]] = [[a], [a, b], [a], [a, b], [a, b]]
        let seen: [[Int]] = [[0], [0, 1], [0], [0, 3], [0, 3]]
        for tick in 0...4 {
            let found: [SnowflakeFoundrySceneIce] = Compiler.iceAges(frames, tick: tick)
            #expect(found.map(\.frozenAt) == seen[tick] && found.map(\.cell) == frames[tick], "tick \(tick)")
            #expect(found.map(\.age) == seen[tick].map { tick - $0 }, "tick \(tick)")
        }
        // A cell of the last frame that was already ice before the tick its age counts from.
        var again: Int = 0
        var oldest: Int = 0
        for entry in Fixtures.entries {
            let truth: Truth = Truth(entry.level, entry.target)
            var refrozen: Bool = false
            for item in truth.frames[truth.ticks] {
                oldest = max(oldest, truth.ticks - item.at)
                for tick in 0..<item.at where truth.ice(tick).contains(item.cell) { refrozen = true }
            }
            if refrozen { again += 1 }
        }
        #expect(again == 51 && oldest == 8, "\(again) targets, oldest \(oldest)")
    }

    /// FR-005: an arm for each neighbouring pair of ice once, in record order; no `arms` part without a pair.
    @Test func armsJoinTheNeighbours() throws {
        Self.expectNone("arms")
        #expect(Fixtures.every.reduce(0) { $0 + $1.shapes(.arms, 24) } == 16_237)
        #expect(Fixtures.last.reduce(0) { $0 + ($1.tier == 0 ? $1.shapes(.arms, 72) : 0) } == 4_596)
        let level: Level = try Fixtures.fxSmall()
        let truth: Truth = Truth(level, Fixtures.solution)
        let ends: [(Cell, Cell)] = [(Cell(q: 1, r: -3), Cell(q: 1, r: -2)), (Cell(q: -1, r: -2), Cell(q: -1, r: -1)),
                                    (Cell(q: 0, r: 0), Cell(q: 0, r: 1)), (Cell(q: 2, r: 0), Cell(q: 1, r: 1)),
                                    (Cell(q: 0, r: 1), Cell(q: 1, r: 1)), (Cell(q: 0, r: 1), Cell(q: 0, r: 2)),
                                    (Cell(q: 0, r: 1), Cell(q: -1, r: 2)), (Cell(q: 1, r: 1), Cell(q: 0, r: 2)),
                                    (Cell(q: -1, r: 2), Cell(q: 0, r: 2)), (Cell(q: 0, r: 2), Cell(q: 0, r: 3))]
        for (tier, corners) in [(0, 12), (3, 4)] {
            let scene: Scene = try Compiler.compile(level, rule: Fixtures.solution, tick: 4, tier: tier)
            let arms: Opened = try #require(Self.open(scene, level, truth, .arms))
            #expect(arms.runs.count == 10)
            for (n, pair) in ends.enumerated() where n < arms.runs.count {
                let a: Vec3 = Compiler.cellPoint(level, pair.0)
                let b: Vec3 = Compiler.cellPoint(level, pair.1)
                let box: Box = arms.box(n)
                let middle: Vec3 = (a + b) * 0.5
                #expect(Self.near(box.middle, Vec3(middle.x, 0.40, middle.z)), "arm \(n)")
                #expect(arms.footprint(n).points.count == corners, "arm \(n)")
                // 0.52 long towards both cells, 0.15 to each side.
                let unit: Vec3 = (b - a).normalized
                var along: Double = 0
                var across: Double = 0
                for p in arms.mesh.positions[arms.runs[n].vertices] {
                    let d: Vec3 = Vec3(p.x - middle.x, 0, p.z - middle.z)
                    along = max(along, d.dot(unit))
                    across = max(across, abs(d.cross(unit).y))
                }
                #expect(Self.near(along, 0.26) && across <= 0.15 + 1e-9 && across > 0.12, "arm \(n): \(across)")
            }
        }
        var without: Int = 0
        for row in Fixtures.every where row.tick == 0 && !row.kinds.contains(.arms) { without += 1 }
        #expect(without == 172, "170 starts with studs and the two of sf-058")
    }

    /// FR-003, FR-005: at every tick each seed star lies on a plinth, centred under a spire, and does not reach it.
    @Test func starStandsUnderASpire() throws {
        Self.expectNone("seeds")
        #expect(Fixtures.every.reduce(0) { $0 + $1.shapes(.seeds, 72) } == 1_920)
        for level in try Fixtures.all() {
            for rule in [Self.start(level)] {
                let truth: Truth = Truth(level, rule)
                for tick in 0...level.ticks {
                    let scene: Scene = try Compiler.compile(level, rule: rule, tick: tick, tier: 3)
                    let seeds: Opened = try #require(Self.open(scene, level, truth, .seeds))
                    let ice: Opened = try #require(Self.open(scene, level, truth, .ice))
                    let target: Opened = try #require(Self.open(scene, level, truth, .target))
                    for n in seeds.runs.indices {
                        let star: Box = seeds.box(n)
                        var under: Int = 0
                        var on: Int = 0
                        for k in ice.runs.indices {
                            let d: Vec3 = ice.box(k).middle - star.middle
                            if Self.near(d.x, 0) && Self.near(d.z, 0) { under += 1 }
                        }
                        for k in target.runs.indices {
                            let d: Vec3 = target.box(k).middle - star.middle
                            if Self.near(d.x, 0) && Self.near(d.z, 0) && Self.near(target.box(k).high.y, star.low.y) {
                                on += 1
                            }
                        }
                        #expect(under == 1 && on == 1, "\(level.id) tick \(tick) star \(n)")
                    }
                }
            }
        }
    }

    /// Q4: no verdict and no part before the last tick, even where the target is shown: rule 101000 of sf-046 at tick 4
    /// of 5.
    @Test func verdictOnlyAtTheLastTick() throws {
        var early: Int = 0
        for row in Fixtures.every where row.verdict == nil {
            early += 1
            #expect(!row.kinds.contains(.verdict) && !row.recordsText.contains("\nverdict "), "\(row.id) \(row.tick)")
        }
        #expect(early == 804)
        let level: Level = try Self.entry("sf-046").level
        let rule: Rule = Self.rule("101000")
        let truth: Truth = Truth(level, rule)
        #expect(level.ticks == 5 && Compiler.boardReason(level, rule) == nil)
        let four: Scene = try Compiler.compile(level, rule: rule, tick: 4, tier: 0)
        #expect(four.ice.map(\.cell) == level.target, "tick 4 shows the target")
        #expect(four.verdict == nil && Fixtures.part(four, .verdict) == nil && four.judgement == truth.physical)
        let five: Scene = try Compiler.compile(level, rule: rule, tick: 5, tier: 0)
        #expect(five.ice.map(\.cell) != level.target && five.verdict == truth.physical && five.verdict != "solved")
        #expect(Self.open(five, level, truth, .verdict)?.runs.count == 1, "\(five.verdict ?? "nil")")
    }

    /// C5: 98 cups, two fences and 100 frames on tiers 0 and 3, at the cells the physical judge names.
    @Test func verdictFollowsThePhysicalJudge() throws {
        Self.expectNone("verdict")
        for (tier, frame) in [(0, 1_134), (3, 354)] {
            var found: [String: Int] = [:]
            for row in Fixtures.last where row.tier == tier {
                let size: Int = row.vertices.last ?? 0
                let word: String = size == 144 ? "cup" : size == 96 ? "fence" : size == frame ? "frame" : "other"
                found["\(row.label) \(word)", default: 0] += 1
                if word == "fence" { #expect(row.id == "sf-001" || row.id == "sf-052", "\(row.id)") }
            }
            #expect(found == ["start cup": 98, "start fence": 2, "target frame": 100], "tier \(tier): \(found)")
        }
        // sf-041 misses 0.-4 first; sf-001 has 1.-2 too much.
        for (id, text, low, high, wide) in [("sf-041", "missing:0.-4", 0.32, 0.60, 1.08),
                                            ("sf-001", "excess:1.-2", 0.20, 0.32, 0.92)] {
            let level: Level = try Self.entry(id).level
            let truth: Truth = Truth(level, Self.start(level))
            let scene: Scene = try Compiler.compile(level, rule: Self.start(level), tick: level.ticks, tier: 0)
            let mark: Opened = try #require(Self.open(scene, level, truth, .verdict))
            let cell: Cell = try #require(Model.named(text))
            let foot: Vec3 = Compiler.cellPoint(level, cell)
            let box: Box = mark.box(0)
            #expect(scene.verdict == text && mark.records == text && mark.runs.count == 1, "\(id)")
            #expect(Self.near(box.middle, Vec3(foot.x, (low + high) / 2, foot.z)), "\(id): \(box.middle)")
            #expect(Self.near(box.low.y, low) && Self.near(box.high.z - box.low.z, wide), "\(id)")
        }
        // The frame floats above the walls: balls on the corners, rods at y 0.53 … 0.59.
        let entry: Entry = try Self.entry("sf-041")
        let scene: Scene = try Compiler.compile(entry.level, rule: entry.target, tick: 3, tier: 0)
        let ring: Opened = try #require(Self.open(scene, entry.level, Truth(entry.level, entry.target), .verdict))
        #expect(ring.runs.count == 12)
        for n in 0..<ring.runs.count {
            let box: Box = ring.box(n)
            #expect(abs(box.middle.y - 0.56) < 0.005 && box.low.y >= (n < 6 ? 0.44 : 0.53) - 1e-9, "shape \(n)")
        }
    }

    /// Q2, FR-007: yaw 0, pitch 1.0; target, distance, field of view and depth range are the shared ones; inside one
    /// level the sphere hardly moves.
    @Test func cameraIsSteepAndShared() throws {
        #expect(Compiler.cameraYaw == 0 && Compiler.cameraPitch == 1.0)
        let entry: Entry = try Self.entry("sf-081")
        let scene: Scene = try Compiler.compile(entry.level, rule: entry.target, tick: entry.level.ticks, tier: 0)
        let square: OrbitCamera = Compiler.camera(scene)
        #expect(square.yaw == 0 && square.pitch == 1.0 && square.target == scene.boundsCentre)
        #expect(Self.near(square.distance, 2.2 * scene.boundsRadius) && Self.near(square.fovY, Double.pi / 3))
        for aspect in [1.0, 1.8, 390.0 / 844.0] {
            let mine: OrbitCamera = Compiler.camera(scene, aspect: aspect)
            let shared: OrbitCamera = SphereFraming.authoredCamera(centre: scene.boundsCentre,
                                                                   radius: scene.boundsRadius, aspect: aspect)
            #expect(mine.target == shared.target && mine.distance == shared.distance && mine.fovY == shared.fovY)
            #expect(mine.near == shared.near && mine.far == shared.far && mine.yaw == 0 && mine.pitch == 1.0)
        }
        // A tall view stands further back: sin 30° ÷ sin(atan(tan 30° · aspect)).
        let factor: Double = 0.5 / sin(atan(tan(Double.pi / 6) * 390 / 844))
        #expect(Self.near(Compiler.camera(scene, aspect: 390.0 / 844.0).distance, 2.2 * scene.boundsRadius * factor))
        // The console lies nearest to the player.
        #expect(square.eye.z > scene.boundsCentre.z && Self.near(square.eye.x, scene.boundsCentre.x))
        var radii: [Double] = []
        var spread: Double = 0
        var lift: Double = 0
        for sweep in Fixtures.sweeps {
            let mine: [Double] = sweep.every.map(\.radius)
            let heights: [Double] = sweep.every.map(\.centre.y)
            radii += sweep.last.filter(\.compiled).map(\.radius)
            spread = max(spread, (mine.max() ?? 0) - (mine.min() ?? 0))
            lift = max(lift, (heights.max() ?? 0) - (heights.min() ?? 0))
        }
        let low: String = String(format: "%.2f", radii.min() ?? 0)
        let high: String = String(format: "%.2f", radii.max() ?? 0)
        #expect(low == "4.99" && high == "10.67", "radius \(low) … \(high)")
        #expect(spread <= 0.0275 && lift <= 0.3595, "inside one level: \(spread), \(lift)")
    }

    /// The names of `shapesStayVisible` with the model's least values and the floors on rows 0 and 3 (contract §7).
    /// The contract gives the frame 180 and 144. The model behind that drew square rods, 0.06 wide and as high. With
    /// the round rods of contract §3 it finds 120 on sf-083's target; rods of fewer sides are thinner, so the floor
    /// is 87.
    static let areas: [(name: String, model: [Int], floor: Int)] = [
        ("spire", [6, 6], 4), ("plinth under a spire", [12, 9], 7), ("empty plinth", [33, 33], 26), ("star", [5, 5], 3),
        ("arm", [2, 4], 1), ("tile", [32, 34], 25), ("middle", [28, 28], 22), ("mark", [11, 11], 8),
        ("pip", [33, 33], 26), ("cup", [44, 44], 35), ("fence", [41, 41], 32), ("frame", [120, 120], 87),
    ]

    /// The levels with the smallest shapes, which are looked at on tier 3 too (contract §7).
    static let narrow: Set<String> = ["sf-047", "sf-058", "sf-081", "sf-082", "sf-083", "sf-088", "sf-092"]

    /// Per name the least pixels of one shape in a 256 × 256 frame under the authored camera.
    static func visible(_ level: Level, _ truth: Truth, _ label: String,
                        _ scene: Scene) -> [String: SnowflakeFoundryArea] {
        let ice: Set<Cell> = truth.ice(level.ticks)
        let place: String = "\(level.id) \(label)"
        var meshes: [Mesh] = []
        var names: [[String]] = []
        var owners: [[Int]] = []
        for part in scene.parts where part.kind != .mould && part.kind != .console {
            guard let mine = opened(scene, level, truth, part.kind, part.index) else {
                return ["spire": SnowflakeFoundryArea(pixels: -1, place: place + " cannot be read")]
            }
            let mesh: Mesh = mine.mesh
            let pieces: [SnowflakeFoundryPiece] = mine.pieces
            var words: [String] = []
            var owner: [Int] = []
            for (n, piece) in pieces.enumerated() {
                switch piece.role {
                case .spire where part.kind == .ice: words.append("spire")
                case .plinth: words.append(ice.contains(truth.target[n]) ? "plinth under a spire" : "empty plinth")
                case .star, .arm, .tile, .pip, .cup, .fence: words.append(piece.role.rawValue)
                case .spire, .disc, .ring: words.append("middle")
                case .ball, .lock: words.append("mark")
                case .corner, .rod: words.append("frame")
                case .slab, .panel, .bar, .stud: words.append("")
                }
                // The frame counts as one shape.
                owner += [Int](repeating: piece.role == .corner || piece.role == .rod ? 0 : n, count: piece.count.t)
            }
            meshes.append(mesh)
            names.append(words)
            owners.append(owner)
        }
        let camera: OrbitCamera = Compiler.camera(scene)
        let seen: (meshes: [Int], triangles: [Int]) = ProjectedCoverage.nearest(
            meshes, viewProjection: camera.viewProjection(aspect: 1), size: 256)
        var pixels: [[Int]] = names.map { [Int](repeating: 0, count: $0.count) }
        for p in seen.meshes.indices where seen.meshes[p] >= 0 {
            pixels[seen.meshes[p]][owners[seen.meshes[p]][seen.triangles[p]]] += 1
        }
        var least: [String: SnowflakeFoundryArea] = [:]
        for m in names.indices {
            for n in names[m].indices where !names[m][n].isEmpty && (names[m][n] != "frame" || n == 0) {
                if let known = least[names[m][n]], known.pixels <= pixels[m][n] { continue }
                least[names[m][n]] = SnowflakeFoundryArea(pixels: pixels[m][n], place: place)
            }
        }
        return least
    }

    /// Contract §7, Visible area: 200 scenes on tier 0 and 14 on tier 3 against the floors.
    @Test func shapesStayVisible() throws {
        let measures: [SnowflakeFoundryMeasure] = Self.measures()
        #expect(measures.count == 200 && measures.filter { !$0.coarse.isEmpty }.count == 14)
        for (column, tier) in [0, 3].enumerated() {
            let found: [[String: SnowflakeFoundryArea]] = measures.map { tier == 0 ? $0.fine : $0.coarse }
            var least: [String: SnowflakeFoundryArea] = [:]
            for item in found {
                for (name, area) in item.sorted(by: { $0.key < $1.key }) {
                    if let known = least[name], known.pixels <= area.pixels { continue }
                    least[name] = area
                }
            }
            for (name, model, floor) in Self.areas {
                let area: SnowflakeFoundryArea = least[name] ?? SnowflakeFoundryArea(pixels: -1, place: "nowhere")
                print("PROBE visible row=\(tier) \(name) least=\(area.pixels) model=\(model[column]) at \(area.place)")
                // Neither scene of the seven with a fence is an excess: tier 3 has none.
                if area.pixels < 0 && name == "fence" && tier == 3 { continue }
                #expect(area.pixels >= floor, "\(name) on row \(tier): \(area.pixels) below \(floor) at \(area.place)")
            }
        }
    }

    // MARK: T-R03G2404-020 — bounded geometry (US2)

    /// SC-002: no scene steps down; at most 16 draw calls; the largest part has 8,928 vertices.
    @Test func everySceneFitsItsTier() {
        var largest: Int = 0
        for row in Fixtures.compiled + Fixtures.every + Fixtures.fixtureScenes {
            #expect(row.detailTier == row.tier && row.vertexCount <= Self.budgets[row.tier], "\(row.id) \(row.tier)")
            #expect(row.drawCalls == row.kinds.count && row.drawCalls <= 16, "\(row.id): \(row.drawCalls) draw calls")
        }
        for row in Fixtures.last { largest = max(largest, row.vertices.max() ?? 0) }
        #expect(largest == 8_928)
        #expect(Fixtures.compiled.count >= 436 && Fixtures.every.count == 1_004)
    }

    /// SC-002, US2-2: strictly fewer vertices from row to row; tiers 0 and 3 hold the same shapes in the same places
    /// and heights; the detail table is C7's.
    @Test func rowsShrink() throws {
        let table: [[Int]] = [[3, 6, 3, 12], [2, 5, 3, 12], [2, 4, 2, 4], [1, 3, 2, 4]]
        #expect(SnowflakeFoundrySceneDetail.table.count == 4)
        for (n, d) in SnowflakeFoundrySceneDetail.table.enumerated() where n < 4 {
            #expect([d.bevelSegments, d.ballSegments, d.rodSegments, d.armPoints] == table[n] && d.tier == n)
            #expect(d.shoulderedSpires == (n < 2), "row \(n)")
        }
        let rows: [Row] = Fixtures.last
        for n in stride(from: 0, to: rows.count - 3, by: 4) {
            for k in 0...2 { #expect(rows[n + k].vertexCount > rows[n + k + 1].vertexCount, "\(rows[n].id) row \(k)") }
            for k in 1...3 { #expect(rows[n + k].kinds == rows[n].kinds, "\(rows[n].id) row \(k)") }
            #expect(rows[n + 3].recordsText == rows[n].recordsText && !rows[n].recordsText.isEmpty, "\(rows[n].id)")
        }
        let moved: [[String]] = Self.measures().map(\.moved)
        let all: [String] = moved.flatMap { $0 }
        #expect(moved.count == 200 && all.isEmpty, "\(all.prefix(3))")
    }

    /// The shapes whose middle or height differs between two rows of one setting. A round shape's middle may move by a
    /// fifth of its radius, because its corners lie elsewhere.
    static func moved(_ level: Level, _ truth: Truth, _ fine: Scene, _ coarse: Scene) -> [String] {
        let rule: Rule = fine.rule
        var found: [String] = []
        let places: Places = Places(level.mould)
        let a: [SnowflakeFoundryExpectedPart] = Model.parts(level, rule, truth, tick: level.ticks, row: 0)
        let b: [SnowflakeFoundryExpectedPart] = Model.parts(level, rule, truth, tick: level.ticks, row: 3)
        guard a.count == b.count, fine.parts.count == a.count, coarse.parts.count == b.count else { return ["parts"] }
        for n in a.indices {
            let one: [SnowflakeFoundryPiece] = Model.pieces(a[n], level, rule, truth, tick: level.ticks, row: 0, places)
            let two: [SnowflakeFoundryPiece] = Model.pieces(b[n], level, rule, truth, tick: level.ticks, row: 3, places)
            let left: [(vertices: Range<Int>, triangles: Range<Int>)] = Taker.runs(one)
            let right: [(vertices: Range<Int>, triangles: Range<Int>)] = Taker.runs(two)
            guard left.count == right.count, left.last?.vertices.upperBound == fine.parts[n].mesh.positions.count,
                  right.last?.vertices.upperBound == coarse.parts[n].mesh.positions.count else {
                found.append("\(level.id) \(a[n].name): shapes")
                continue
            }
            for k in left.indices {
                let p: Box = Box(fine.parts[n].mesh.positions[left[k].vertices])
                let q: Box = Box(coarse.parts[n].mesh.positions[right[k].vertices])
                var slack: Double = 1e-9
                if case .sphere(_, let radius) = one[k].form { slack = 0.2 * radius }
                if case .capsule(_, _, let radius) = one[k].form { slack = 0.5 * radius }
                let off: Vec3 = p.middle - q.middle
                if abs(off.x) > slack || abs(off.y) > slack || abs(off.z) > slack || abs(p.high.y - q.high.y) > slack {
                    found.append("\(level.id) \(a[n].name) shape \(k)")
                }
            }
        }
        return found
    }

    /// FR-008: the rules bound has the model's 16 parts and fits every tier; its largest part is the arms.
    @Test func rulesBoundFitsEveryTier() throws {
        let vertices: [Int] = [54_101, 51_945, 30_573, 29_057]
        let triangles: [Int] = [35_552, 31_796, 18_612, 16_136]
        let largest: [Int] = [24_624, 24_624, 9_144, 9_144]
        for row in 0...3 {
            let parts: [SnowflakeFoundryScenePart] = try Compiler.rulesBoundParts(row: row)
            let counts: [SnowflakeFoundryCount] = parts.map {
                SnowflakeFoundryCount(v: $0.mesh.positions.count, t: $0.mesh.triangleCount)
            }
            #expect(counts == Model.rulesBound(row: row), "row \(row)")
            #expect(parts.count == 16 && Set(parts.map { "\($0.kind) \($0.index)" }).count == 16)
            let sum: Int = counts.reduce(0) { $0 + $1.v }
            #expect(sum == vertices[row] && counts.reduce(0) { $0 + $1.t } == triangles[row], "row \(row): \(sum)")
            #expect(counts.map(\.v).max() == largest[row] && sum < Self.budgets[row], "row \(row)")
            for part in parts where row == 0 || row == 3 {
                #expect(Taker.openProblem(part.mesh) == nil, "row \(row) \(part.kind)")
            }
        }
        let names: [String] = ["mould", "bar", "stud", "plinth", "star", "console", "disc", "spire", "thaw", "ball",
                               "arm", "rod", "cup", "fence"]
        for row in 0...3 {
            let sizes: [SnowflakeFoundryCount] = [Model.hexagon, Model.bar[row], Model.stud, Model.hexagon, Model.star,
                                                  Model.panel, Model.disc, Model.spire[row], Model.ring,
                                                  Model.ball[row], Model.arm[row], Model.rod[row], Model.cup,
                                                  Model.fence]
            let pieces: [(name: String, mesh: Mesh)] = try Compiler.pieceMeshes(row: row)
            #expect(pieces.map(\.name) == names, "row \(row): \(pieces.map(\.name))")
            for (n, piece) in pieces.enumerated() where n < sizes.count {
                #expect(piece.mesh.positions.count == sizes[n].v && piece.mesh.triangleCount == sizes[n].t,
                        "row \(row) \(piece.name)")
                #expect(Taker.openProblem(piece.mesh) == nil, "row \(row) \(piece.name)")
            }
        }
    }

    /// US2-1: "Crystal solids" has a budget on tiers 0 … 3 and none beside them.
    @Test func budgetsExistForEveryTier() throws {
        let instances: [Int] = [8_192, 4_915, 2_867, 1_638]
        for tier in 0...3 {
            let budget: FamilyBudget = try FamilyBudget.round3(.crystalSolids, tier: tier)
            #expect(budget.maxVertices == Self.budgets[tier] && budget.maxInstances == instances[tier])
            #expect(budget.maxDrawCalls == 32 && budget.tier == tier)
        }
        for tier in [-1, 4] {
            #expect(throws: BatchPlanError.self) { _ = try FamilyBudget.round3(.crystalSolids, tier: tier) }
        }
    }

    /// US2-3: sf-087's target on tier 0 with reduced budgets: one row at a time, never a lost part, then refused.
    @Test func stepDownSeam() throws {
        let entry: Entry = try Self.entry("sf-087")
        let level: Level = entry.level
        let sizes: [Int] = [23_526, 21_990, 13_386, 12_330]
        let stepped: SnowflakeFoundrySceneCache = SnowflakeFoundrySceneCache(level: level)
        let plain: SnowflakeFoundrySceneCache = SnowflakeFoundrySceneCache(level: level)
        for (limit, row) in [(23_600, 0), (23_526, 0), (23_525, 1), (22_000, 1), (14_000, 2), (12_500, 3),
                             (12_330, 3)] {
            let budget: FamilyBudget = try FamilyBudget(family: .crystalSolids, tier: 0, maxInstances: 8_192,
                                                        maxDrawCalls: 32, maxVertices: limit)
            let scene: Scene = try stepped.snapshot(rule: entry.target, tick: level.ticks, tier: 0, budget: budget)
            #expect(scene.tier == 0 && scene.detailTier == row && scene.vertexCount == sizes[row], "\(limit)")
            let same: Scene = try plain.snapshot(rule: entry.target, tick: level.ticks, tier: row)
            #expect(scene.parts == same.parts && scene.recordsText == same.recordsText, "\(limit)")
            if limit == 12_500 { #expect(scene.digest != same.digest, "the digest names tier and row") }
        }
        let budget: FamilyBudget = try FamilyBudget(family: .crystalSolids, tier: 0, maxInstances: 8_192,
                                                    maxDrawCalls: 32, maxVertices: 12_329)
        var refused: SceneError?
        do throws(SceneError) {
            _ = try Compiler.compile(level, rule: entry.target, tick: level.ticks, tier: 0, budget: budget)
        } catch {
            refused = error
        }
        #expect(refused == .budget(tier: 0, vertices: 12_330) && refused?.reasonCode == "r3-g24.scene")
    }

    // MARK: T-R03G2404-022 — well-formed meshes (US3)

    /// SC-003: every part is valid, closed and without a boundary edge. The compiler validates every mesh it builds
    /// (`SceneMeshBuild.closed`) and refuses the scene otherwise, so the sweeps rest on that: no scene was refused, and
    /// all 10,842 distinct meshes stand where the model has them (6,942 in the short sweep). The test validates a named
    /// sample itself: all parts of the six fixture scenes on rows 0 and 3 (every kind; cup, fence and frame; disc,
    /// spire and ring) and the locked dials of `r03-g24-locked`. `rulesBoundFitsEveryTier` does the same with each
    /// shape on rows 0 … 3 and each kind at its largest on rows 0 and 3.
    @Test func everyPartIsClosed() throws {
        Self.expectNone("closed")
        let distinct: Int = Fixtures.sweeps.reduce(0) { $0 + $1.distinct }
        #expect(distinct == (Fixtures.full ? 10_842 : 6_942), "\(distinct) meshes")
        for tier in [0, 3] {
            let sample: [Row] = Fixtures.fixtureScenes.filter { $0.tier == tier }
            let shown: Set<Kind> = Set(sample.flatMap(\.kinds))
            let marks: Set<String> = Set(sample.map { String(($0.verdict ?? "none").prefix { $0 != ":" }) })
            #expect(shown == Set(Kind.allCases) && marks == ["solved", "missing", "excess"], "row \(tier): \(marks)")
            #expect(sample.reduce(0) { $0 + $1.closed } >= 60, "row \(tier)")
            let level: Level = try Fixtures.locked()
            let scene: Scene = try Compiler.compile(level, rule: Self.start(level), tick: 0, tier: tier)
            for part in scene.parts where part.kind == .dial {
                #expect(Taker.openProblem(part.mesh) == nil, "row \(tier) dial \(part.index)")
            }
        }
        // The check can fail: one triangle less leaves three boundary edges.
        var open: Mesh = Mesh.cube()
        #expect(Taker.openProblem(open) == nil)
        open.indices.removeLast(3)
        #expect(Taker.openProblem(open) != nil)
    }

    /// The least gaps and shared positions of one scene, seen from above; dial and clock gaps in units of P.
    static func gaps(_ level: Level, _ truth: Truth, _ scene: Scene) -> [String: Double] {
        var least: [String: Double] = [:]
        func note(_ name: String, _ value: Double) { least[name] = min(least[name] ?? 99, value) }
        let p: Double = Places(level.mould).pitch
        for part in scene.parts {
            guard let open = opened(scene, level, truth, part.kind, part.index) else { return ["unread": 0] }
            if Taker.sharesPosition(open.mesh, open.runs) { note("shared \(part.kind.rawValue)", 0) }
            if [.mould, .console, .studs, .seeds].contains(part.kind) { continue }
            let boxes: [Box] = open.runs.indices.map { open.box($0) }
            let prints: [Footprint] = open.runs.indices.map { open.footprint($0) }
            for a in prints.indices {
                for b in prints.indices where b > a {
                    let reach: Double = (boxes[a].middle - boxes[b].middle).length
                    switch part.kind {
                    case .rim: note("bar", Footprint.gap(prints[a], prints[b]))
                    case .target where reach < 1.1: note("plinth", Footprint.gap(prints[a], prints[b]))
                    case .ice where reach < 1.3: note("spire", Footprint.gap(prints[a], prints[b]))
                    case .arms where reach < 0.9:
                        note(scene.tier == 0 ? "arm 12" : "arm 4", Footprint.gap(prints[a], prints[b]))
                    case .clock: note("pip", Footprint.gap(prints[a], prints[b]) / p)
                    case .dial:
                        let name: String = b < 6 ? "tile" : a == 6 ? "middle to mark"
                            : b == 6 ? "tile to middle \(scene.rule.dials[part.index])"
                            : open.pieces[7].role == .lock ? "tile to lock" : "tile to ball"
                        note(name, Footprint.gap(prints[a], prints[b]) / p)
                    case .verdict where a > 5: note("rod", rods(open, a, b))
                    default: break
                    }
                }
            }
        }
        return least
    }

    /// The gap of two rods: the least distance of their axes less both radii (every vertex lies on its rod).
    static func rods(_ open: Opened, _ a: Int, _ b: Int) -> Double {
        guard case .capsule(let p, let q, let r) = open.pieces[a].form,
              case .capsule(let u, let v, let s) = open.pieces[b].form else { return -1 }
        let ends: [(Vec3, Vec3, Vec3)] = [(p, u, v), (q, u, v), (u, p, q), (v, p, q)]
        var least: Double = Double.infinity
        for (point, from, to) in ends {
            least = min(least, Footprint.distance(Vec2(point.x, point.z), Vec2(from.x, from.z), Vec2(to.x, to.z)))
        }
        return least - r - s
    }

    /// The rectangle of bar i of a mould, from the scene's own corners.
    static func bar(_ d: [Int], _ i: Int) -> [Vec2] {
        let a: (q: Double, r: Double) = SnowflakeFoundrySceneLayout.corner(d, i, offset: 0.875)
        let b: (q: Double, r: Double) = SnowflakeFoundrySceneLayout.corner(d, (i + 1) % 6, offset: 0.875)
        let from: Vec2 = Vec2(a.q + a.r / 2, a.r * Places.row)
        let to: Vec2 = Vec2(b.q + b.r / 2, b.r * Places.row)
        let unit: Vec2 = (to - from) / (to - from).length
        let side: Vec2 = Vec2(-unit.y, unit.x) * 0.05
        let start: Vec2 = from + unit * 0.12
        let end: Vec2 = to - unit * 0.12
        return [start - side, end - side, end + side, start + side]
    }

    /// FR-009: the gaps of data-model.md on the scenes of 26 levels, rows 0 and 3, wall bars over all 26,520 moulds,
    /// and no position shared by two shapes of a part. The other levels' shapes stand where the model has them, on the
    /// same lattice and console.
    @Test func shapesKeepTheirGaps() throws {
        let found: [[String: Double]] = Self.measures().map(\.gaps)
        #expect(found.count == 200 && found.filter { !$0.isEmpty }.count == 52)
        var least: [String: Double] = [:]
        for item in found { for (name, value) in item { least[name] = min(least[name] ?? 99, value) } }
        for (name, value) in least.sorted(by: { $0.key < $1.key }) {
            print("PROBE gap \(name) \(String(format: "%.4f", value))")
            #expect(!name.hasPrefix("shared") && name != "unread", "\(name)")
        }
        let expected: [(name: String, value: Double, digits: String)] = [
            ("plinth", 1 - 1.08 * Places.row, "0.0647"), ("arm 12", 0.20, "0.20"), ("arm 4", 0.24, "0.24"),
            ("tile", 0.27 - 0.26 * Places.row, "0.0448"),
            ("tile to middle 2", 0.27 - 0.13 * Places.row - 0.12, "0.0374"),
            ("tile to lock", 0.43 - 0.27 * Places.row - 0.13, "0.0662"), ("pip", 1.0 / 3 - 0.20 * Places.row, "0.160"),
            ("rod", 0.10 * Places.row - 0.06, "0.0266"),
        ]
        for (name, value, digits) in expected {
            let measured: Double = least[name] ?? -1
            let text: String = String(format: "%.\(digits.count - 2)f", measured)
            #expect(text == digits, "\(name): \(measured), documents \(digits)")
            if name != "arm 12" && name != "arm 4" { #expect(Self.near(measured, value), "\(name): \(measured)") }
        }
        // The documents give 0.56, the distance less two radii. Neighbours face each other with flat sides, so the
        // measured gap is a little wider.
        #expect((least["spire"] ?? 0) >= 0.56 && Self.near(least["spire"] ?? 0, 1 - 0.44 * Places.row))
        #expect((least["tile to middle 0"] ?? 0) > 0.0374 && (least["tile to middle 1"] ?? 0) > 0.0374)
        #expect((least["tile to ball"] ?? 0) > 0.0662 && (least["middle to mark"] ?? 0) > 0.0662)
        let moulds: [[Int]] = Self.moulds()
        let bars: [Double] = Fixtures.each(moulds.count) { (n: Int) -> Double in
            var gap: Double = Double.infinity
            let all: [[Vec2]] = (0...5).map { Self.bar(moulds[n], $0) }
            for a in 0...5 {
                for b in 0...5 where b != a {
                    for p in all[a] {
                        for k in 0...3 { gap = min(gap, Footprint.distance(p, all[b][k], all[b][(k + 1) % 4])) }
                    }
                }
            }
            return gap
        }
        #expect(bars.count == 26_520 && String(format: "%.4f", bars.min() ?? 0) == "0.1578", "\(bars.min() ?? 0)")
        #expect((least["bar"] ?? 0) >= (bars.min() ?? 1) - 1e-9, "the compiled bars keep it")
    }

    /// SC-001: one line per scene with parts, vertices and triangles: the model's two digests. In the short
    /// sweep 364 lines of the first, all of the middle rows, come from the test-side model.
    @Test func countsDigests() {
        for (rows, digest) in [(Fixtures.last, "8fae55ae500132def61a6aace2f8d7c63a99aea41b9a5f5a312b10e785fddcfe"),
                               (Fixtures.every, "ddef682670542a902f7a9c2d7ba99615c30065cd02ca345fc815064bacf03543")] {
            var text: String = ""
            for row in rows {
                text += "\(row.id) \(row.label) \(row.tick) \(row.tier) \(row.kinds.count) \(row.vertexCount) "
                text += "\(row.triangleCount)\n"
            }
            #expect(Truth.sha(text) == digest, "\(rows.count) lines")
        }
    }

    // MARK: T-R03G2404-024 — records and truth (US4)

    /// FR-006: fx-small's records at its solution, tick 4, letter by letter as in the spec.
    @Test func recordsTextOfFxSmall() throws {
        let lines: [String] = [
            "mould 0 2,3,3,2,3,3",
            "rim 0 4,2,2,4,2,2",
            "studs 0 17",
            "target 0 1.-3,-1.-2,1.-2,-1.-1,0.0,2.0,-2.1,0.1,1.1,-1.2,0.2,0.3",
            "seeds 0 0.0,1.1",
            "console 0 6",
            "dial 0 1",
            "dial 1 1",
            "dial 2 2",
            "dial 3 0",
            "dial 4 2",
            "dial 5 1",
            "clock 0 4/4",
            "arms 0 1.-3/1,-1.-2/1,0.0/1,2.0/2,0.1/0,0.1/1,0.1/2,1.1/2,-1.2/0,0.2/1",
            "ice 0 1.-3:3,-1.-2:3,1.-2:2,-1.-1:2,0.0:0,2.0:3,-2.1:2,0.1:3,1.1:0,-1.2:3,0.2:4,0.3:2",
            "verdict 0 solved",
            "readout 847bce93277ee72af6e6174f8c0990a8a857ad41f5a9b95441f4df86af0cc239",
            "judgement solved",
        ]
        let level: Level = try Fixtures.fxSmall()
        for tier in 0...3 {
            let scene: Scene = try Compiler.compile(level, rule: Fixtures.solution, tick: 4, tier: tier)
            #expect(scene.recordsText == lines.joined(separator: "\n") + "\n", "\(scene.recordsText)")
            #expect(scene.recordsDigest == "3bd954073d813bc56a7ffbb20e23f9c64f012c47d3556c25eb81e41fa156bab4")
        }
        // The digests of the other fixture scenes, from the model.
        let others: [String: String] = [
            "r03-g24-fx-small start": "09f7deadd37f66ea70d0e3d4e091fba59e4ad0860688f0063ada9c425c226dce",
            "r03-g24-cx-symmetry start": "b39bc782755da2276dbba3b6671be86961fa0d4fee2885d50c276c6397031c18",
            "r03-g24-wide start": "96682e0db7bf96a8ffd93d00e4806367c37a10052094bb47a094dd64754385f9",
            "r03-g24-wide solution": "7074e789e9b9f81e873837689051eb0cd43aced21351d464ebde924c6a68606e",
            "r03-g24-thaw solution": "93d7cc5134f3c3d1eeda34e2809cd44417fe2fab8162714e488c25559613e1cf",
        ]
        var seen: Int = 0
        for row in Fixtures.fixtureScenes {
            guard let digest = others["\(row.id) \(row.label)"] else { continue }
            seen += 1
            #expect(row.recordsDigest == digest, "\(row.id) \(row.label)")
        }
        #expect(seen == 20)
        let locked: Level = try Fixtures.locked()
        let lock: Scene = try Compiler.compile(locked, rule: Self.start(locked), tick: 0, tier: 3)
        #expect(lock.recordsText.contains("dial 0 1l\ndial 1 0l\ndial 2 1\n"))
    }

    /// SC-004: the joined records of the 200 scenes at the last tick on tier 3. It reads no pin and no mesh digest, so
    /// that row 32 can run this test alone in a release build; it then runs the sweep.
    @Test func recordsDigestOfTheCurriculum() {
        let texts: [String] = Fixtures.compiled.filter { $0.tier == 3 }.map(\.recordsText)
        #expect(texts.count == 200)
        #expect(Truth.sha(texts.joined()) == "270a534a7f0023e654826fd61534d66a550fb341d7f3806ff48092c76832b621")
    }

    /// SC-004: the joined records of the 1,004 scenes at every tick; the records are those of every tier.
    @Test func recordsDigestOfEveryTick() {
        Self.expectNone("records")
        let text: String = Fixtures.every.map(\.recordsText).joined()
        #expect(Truth.sha(text) == "af8afd9b278d446229acba2be7a710458742074f37ee3092c23d03a68ad5e02a")
    }

    /// FR-006: frames, readout, verdict and judgement are the kernel's, on 60 scenes; the sweeps compare all others
    /// with the test-side truth, and `fixturesAreR03G2401s` that truth with the kernel's frames on all 410 rules.
    @Test func readoutIsTheKernels() throws {
        var scenes: [(level: Level, scene: Scene)] = []
        for level in try Fixtures.all() {
            for tick in [0, level.ticks] {
                scenes.append((level, try Compiler.compile(level, rule: Self.start(level), tick: tick, tier: 3)))
            }
        }
        for (n, scene) in Fixtures.fresh.enumerated() {
            scenes.append((Fixtures.entries[5 * (n / 2) + 4].level, try #require(scene, "scene \(n) was refused")))
        }
        #expect(scenes.count == 60)
        for (level, scene) in scenes {
            let kernel: SnowflakeFoundryReadout = SnowflakeFoundryMould.readout(level, scene.rule)
            #expect(scene.ice.map(\.cell) == kernel.frames[scene.tick], "\(level.id) \(scene.tick)")
            #expect(scene.readout == SnowflakeFoundryMould.readoutHash(level, scene.rule), "\(level.id)")
            #expect(scene.judgement == SnowflakeFoundryMould.judge(level, scene.rule).canonicalText, "\(level.id)")
            let physical: String = SnowflakeFoundryMould.physicalJudge(level, scene.rule).canonicalText
            #expect(scene.verdict == (scene.tick == level.ticks ? physical : nil), "\(level.id) \(scene.tick)")
            #expect(scene.recordsText.hasSuffix("readout \(scene.readout)\njudgement \(scene.judgement)\n"))
        }
    }

    /// Edge case: cx-symmetry compiles; the judgement line reads `impossible`, everything else stays physical.
    @Test func impossibleLevelStaysPhysical() throws {
        let level: Level = try Fixtures.cxSymmetry()
        let scene: Scene = try Compiler.compile(level, rule: Self.start(level), tick: 3, tier: 0)
        #expect(scene.judgement == "impossible" && scene.verdict == "excess:0.-2")
        #expect(scene.recordsText.contains("\nverdict 0 excess:0.-2\n"))
        #expect(scene.recordsText.hasSuffix("\njudgement impossible\n"))
        let fence: Opened = try #require(Self.open(scene, level, Truth(level, Self.start(level)), .verdict))
        #expect(Self.near(fence.box(0).middle, Vec3(-1, 0.26, 2 * Places.row)), "on 0.-2")
        for other in [try Fixtures.cxReach(), try Fixtures.cxTwins()] {
            let start: Scene = try Compiler.compile(other, rule: Self.start(other), tick: other.ticks, tier: 0)
            #expect(start.judgement == "impossible" && start.verdict?.hasPrefix("missing:") == true, "\(other.id)")
        }
    }

    /// US4-2: compiling changes neither the play nor the level.
    @Test func playStateIsUnchanged() throws {
        let level: Level = try Fixtures.fxSmall()
        var play: SnowflakeFoundryPlay = SnowflakeFoundryPlay(level: level)
        #expect((try? play.apply(.set(dial: "k2", value: 1, tick: 1)).get()) != nil)
        let before: SnowflakeFoundryPlay = play
        let fingerprint: String = play.fingerprint
        let cache: SnowflakeFoundrySceneCache = SnowflakeFoundrySceneCache(level: level)
        for tick in 0...level.ticks {
            for tier in 0...3 {
                let scene: Scene = try cache.snapshot(rule: play.rule, tick: tick, tier: tier)
                #expect(scene.rule == play.rule && scene.tick == tick && scene.fingerprint == level.fingerprint)
            }
        }
        _ = try Compiler.compile(level, rule: play.rule, tick: level.ticks, tier: 0)
        #expect(Self.refusal(level, Self.rule("11022"), 0, 0) != nil)
        #expect(play.fingerprint == fingerprint && play == before && play.rule.line == "110220")
        #expect(play.level.fingerprint == Fixtures.fingerprints[0])
    }

    /// FR-001: palette and variety are not read; id and budget reach nothing but the fingerprint.
    @Test func varietyIsNotRead() throws {
        for id in ["sf-001", "sf-041"] {
            let entry: Entry = try Self.entry(id)
            let level: Level = entry.level
            let other: Entry = Entry(index: entry.index, band: entry.band, world: entry.world, tier: entry.tier,
                                     slot: entry.slot, attempt: entry.attempt, authored: entry.authored,
                                     idea: entry.idea, note: entry.note, level: level, target: entry.target,
                                     moves: entry.moves, ideas: entry.ideas, contrast: entry.contrast,
                                     repairs: entry.repairs, solutionCount: entry.solutionCount, work: entry.work,
                                     palette: entry.palette + "-other", variety: ["dendriteGlow": 9])
            #expect(other != entry)
            let copy: Level = try Level(id: "sf-copy", mould: level.mould, seedQ: level.seedQ, seedR: level.seedR,
                                        ticks: level.ticks, dials: level.dials, locked: level.locked,
                                        targetQ: level.targetQ, targetR: level.targetR, budget: level.budget + 1)
            for rule in [Self.start(level), entry.target] {
                let a: Scene = try Compiler.compile(level, rule: rule, tick: level.ticks, tier: 3)
                let b: Scene = try Compiler.compile(other.level, rule: rule, tick: level.ticks, tier: 3)
                let c: Scene = try Compiler.compile(copy, rule: rule, tick: level.ticks, tier: 3)
                #expect(a == b, "\(id): palette and variety")
                #expect(a.parts == c.parts && a.ice == c.ice && a.recordsText == c.recordsText, "\(id): id, budget")
                #expect(a.digest == c.digest && a.fingerprint != c.fingerprint, "\(id)")
            }
        }
    }

    // MARK: T-R03G2404-025 — cache, step check and replay (US4)

    /// FR-010: a cached snapshot equals a fresh one; level parts are built once per row, keyed parts once per key;
    /// 5,335 keys over all witnesses at every tick, at most 132 on one row, as the model counts them, and the
    /// cache builds exactly those and nothing twice; the short sweep shows that on 20 levels, sf-100 among them, and on
    /// the others for the last ticks only. Rule numbers are exact.
    @Test func cacheEqualsCompile() throws {
        var every: Int = 0
        var most: (id: String, keys: Int) = ("", 0)
        var last: Int = 0
        var compared: Int = 0
        var replayed: Int = 0
        for walk in Fixtures.walks {
            #expect(walk.problems.isEmpty, "\(walk.problems.prefix(3))")
            if walk.replayed {
                replayed += 1
                #expect(walk.everyBuilds == walk.everyKeys, "\(walk.id): \(walk.everyBuilds) of \(walk.everyKeys)")
                #expect(walk.rebuilt == 0, "\(walk.id): \(walk.rebuilt) built again")
            }
            #expect(walk.lastBuilds == walk.lastKeys, "\(walk.id): \(walk.lastBuilds) of \(walk.lastKeys)")
            #expect(walk.levelBuilds == 1, "\(walk.id)")
            every += walk.everyKeys
            compared += walk.compared
            last = max(last, walk.lastBuilds)
            if walk.everyKeys > most.keys { most = (walk.id, walk.everyKeys) }
        }
        #expect(Fixtures.walks.count == 100 && compared == 40)
        #expect(replayed == (Fixtures.full ? 100 : 20))
        #expect(every == 5_335 && most.keys == 132 && most.id == "sf-100" && last == 26, "\(every) \(most) \(last)")
        // Row by row: the six dials, then one clock, one arms and one ice part per tick.
        let level: Level = try Fixtures.fxSmall()
        let cache: SnowflakeFoundrySceneCache = SnowflakeFoundrySceneCache(level: level)
        let truth: Truth = Truth(level, Fixtures.solution)
        var builds: Int = 0
        #expect(cache.levelBuilds == 0 && cache.partBuilds == 0)
        for tier in 0...3 {
            for tick in 0...4 {
                builds += (tick == 0 ? 6 : 0) + 2 + (truth.arms(tick).isEmpty ? 0 : 1)
                let scene: Scene = try cache.snapshot(rule: Fixtures.solution, tick: tick, tier: tier)
                #expect(scene == (try Compiler.compile(level, rule: Fixtures.solution, tick: tick, tier: tier)))
                #expect(scene == (try cache.snapshot(rule: Fixtures.solution, tick: tick, tier: tier)))
                #expect(cache.levelBuilds == tier + 1 && cache.partBuilds == builds, "tier \(tier) tick \(tick)")
            }
        }
        var numbers: [Int] = []
        for n in 0..<729 {
            let dials: [Int] = [n / 243, n / 81 % 3, n / 27 % 3, n / 9 % 3, n / 3 % 3, n % 3]
            numbers.append(Compiler.ruleNumber(Rule(dials: dials)))
        }
        #expect(numbers == Array(0..<729), "dial 0 is the highest digit")
        var keys: Set<UInt64> = []
        func add(_ row: Int, _ kind: Kind, _ index: Int, _ codes: ClosedRange<Int>) {
            for code in codes {
                keys.insert(SnowflakeFoundrySceneCache.partKey(row: row, kind: kind, index: index, code: code))
            }
        }
        for row in 0...3 {
            for i in 0...5 { add(row, .dial, i, 0...2) }
            add(row, .clock, 0, 0...8)
            add(row, .arms, 0, 0...6_560)
            add(row, .ice, 0, 0...6_560)
        }
        #expect(keys.count == 4 * (18 + 9 + 2 * 6_561), "every key is its own")
    }

    /// US1-3: over 310 witness edits at the last tick the edited dial always changes, the ice 303 times, the arms 301
    /// and the verdict 253, and nothing else.
    @Test func witnessEditsChangeOnlyTheirParts() throws {
        var counts: [String: Int] = [:]
        var edits: Int = 0
        var quiet: [String] = []
        for walk in Fixtures.walks {
            for step in walk.steps {
                edits += 1
                #expect(step.unexplained.isEmpty, "\(step.id): \(step.unexplained)")
                #expect(step.readoutChanged, "\(step.id): the readout names the rule")
                for name in step.changed {
                    let word: String = String(name.prefix { $0 != " " })
                    counts[word, default: 0] += 1
                    if word == "dial" { #expect(name == "dial \(step.dial)", "\(step.id): \(name)") }
                }
                if step.changed == ["dial \(step.dial)"] { quiet.append("\(step.id) \(step.dial)") }
            }
        }
        #expect(edits == 310 && counts == ["dial": 310, "ice": 303, "arms": 301, "verdict": 253], "\(counts)")
        #expect(quiet.count == 7 && quiet.contains("sf-027 0"), "\(quiet)")
        // sf-027: dial 1 from thaw to freeze leaves the ice as it was.
        let entry: Entry = try Self.entry("sf-027")
        let walk: [Rule] = Fixtures.witness(entry)
        #expect(entry.moves.first?.dial == 0 && walk[0].dials[0] == 2 && walk[1].dials[0] == 1)
        let a: [Substring] = try Compiler.compile(entry.level, rule: walk[0], tick: 4, tier: 0).recordsText
            .split(separator: "\n")
        let b: [Substring] = try Compiler.compile(entry.level, rule: walk[1], tick: 4, tier: 0).recordsText
            .split(separator: "\n")
        var different: [String] = []
        for (one, other) in zip(a, b) where one != other { different.append(String(one.prefix { $0 != " " })) }
        #expect(a.count == b.count && different == ["dial", "readout"], "\(different)")
    }

    /// FR-010: a cache of two entries builds evicted parts again, and every snapshot stays equal.
    @Test func cacheEvictsAndRebuildsEqual() throws {
        let level: Level = try Fixtures.fxSmall()
        let small: SnowflakeFoundrySceneCache = SnowflakeFoundrySceneCache(level: level, partCap: 2)
        let large: SnowflakeFoundrySceneCache = SnowflakeFoundrySceneCache(level: level)
        for _ in 0..<2 {
            for rule in Fixtures.fxPath() {
                let scene: Scene = try small.snapshot(rule: rule, tick: 4, tier: 3)
                #expect(scene == (try large.snapshot(rule: rule, tick: 4, tier: 3)), "\(rule.line)")
            }
        }
        // Six dials, clock, arms and ice; the third rule leaves two crystals apart, so it has no arms. With two places
        // no part survives until it is asked for again.
        let arms: [Bool] = Fixtures.fxPath().map { !Truth(level, $0).arms(4).isEmpty }
        #expect(arms == [true, true, false, true, true])
        #expect(small.partBuilds == 2 * (5 * 8 + 4), "\(small.partBuilds)")
        #expect(large.partBuilds == 6 + 4 + 1 + 4 + 5, "\(large.partBuilds)")
        #expect(small.levelBuilds == 1 && large.levelBuilds == 1)
    }

    /// US4-3: the witnesses of the five still levels and fx-small's path, every tick on tier 3, twice through two
    /// caches of their own and equal, mesh by mesh; every rule and tick has its own records, which the digest names;
    /// the last scenes of each path have one digest and show `solved`.
    @Test func replayGivesOneScenePerRuleAndTick() throws {
        var found: [(level: Level, rules: [Rule])] = [(try Fixtures.fxSmall(), Fixtures.fxPath())]
        for n in Fixtures.stillIndices {
            let entry: Entry = Fixtures.entries[n]
            found.append((entry.level, Fixtures.witness(entry)))
        }
        let paths: [(level: Level, rules: [Rule])] = found
        let problems: [[String]] = Fixtures.each(paths.count) { (n: Int) -> [String] in
            let (level, rules): (Level, [Rule]) = paths[n]
            let first: SnowflakeFoundrySceneCache = SnowflakeFoundrySceneCache(level: level)
            let second: SnowflakeFoundrySceneCache = SnowflakeFoundrySceneCache(level: level)
            var texts: Set<String> = []
            var last: Scene?
            var problems: [String] = []
            for rule in rules {
                for tick in 0...level.ticks {
                    guard let a = try? first.snapshot(rule: rule, tick: tick, tier: 3),
                          let b = try? second.snapshot(rule: rule, tick: tick, tier: 3) else {
                        return ["\(level.id) \(rule.line) \(tick): refused"]
                    }
                    if a != b { problems.append("\(level.id) \(rule.line) \(tick): differs") }
                    texts.insert("\(tick)\n" + a.recordsText)
                    last = a
                    if rule == rules.last && tick == level.ticks && a.digest != b.digest {
                        problems.append("\(level.id): another digest")
                    }
                }
            }
            if texts.count != rules.count * (level.ticks + 1) { problems.append("\(level.id): equal records") }
            if last?.verdict != "solved" || last?.judgement != "solved" { problems.append("\(level.id): not solved") }
            return problems
        }
        #expect(problems.count == 6 && problems.allSatisfy { $0.isEmpty }, "\(problems)")
    }

    // MARK: T-R03G2404-026 — refusals and counterexamples (US4)

    /// FR-012, SC-007: each reason a caller can cause, on `compile` and on a fresh cache, which builds nothing; the
    /// first failing check wins; the play is unchanged.
    @Test func refusals() throws {
        let small: Level = try Fixtures.fxSmall()
        let locked: Level = try Fixtures.locked()
        let ok: Rule = Self.start(small)
        let cases: [(level: Level, rule: Rule, tick: Int, tier: Int, expected: SceneError)] = [
            (small, ok, 0, -1, .tier(-1)),
            (small, ok, 0, 4, .tier(4)),
            (small, ok, -1, 0, .tick(-1)),
            (small, ok, 5, 0, .tick(5)),
            (small, Self.rule("10022"), 0, 0, .rule(reason: "dials")),
            (small, Self.rule("1002200"), 0, 0, .rule(reason: "dials")),
            (small, Rule(dials: []), 0, 0, .rule(reason: "dials")),
            (small, Rule(dials: [3, 0, 0, 2, 2, 0]), 0, 0, .rule(reason: "dial 0")),
            (small, Rule(dials: [1, 0, 0, 2, 2, -1]), 0, 0, .rule(reason: "dial 5")),
            (locked, Self.rule("001202"), 0, 0, .rule(reason: "locked 0")),
            (locked, Self.rule("121202"), 0, 0, .rule(reason: "locked 1")),
            // The first failing check wins: tier, tick, count, values in order, locks in order.
            (small, Self.rule("1"), 9, 4, .tier(4)),
            (small, Self.rule("1"), 9, 0, .tick(9)),
            (small, Rule(dials: [1, 5, 0, 7, 2, 0]), 0, 0, .rule(reason: "dial 1")),
            (locked, Rule(dials: [0, 0, 1, 2, 0, 3]), 0, 0, .rule(reason: "dial 5")),
            (locked, Self.rule("221202"), 0, 0, .rule(reason: "locked 0")),
        ]
        for item in cases {
            let play: SnowflakeFoundryPlay = SnowflakeFoundryPlay(level: item.level)
            let fingerprint: String = play.fingerprint
            let refused: SceneError? = Self.refusal(item.level, item.rule, item.tick, item.tier)
            #expect(refused == item.expected, "\(item.expected): \(String(describing: refused))")
            #expect(refused?.reasonCode == "r3-g24.scene")
            let cache: SnowflakeFoundrySceneCache = SnowflakeFoundrySceneCache(level: item.level)
            var cached: SceneError?
            do throws(SceneError) {
                _ = try cache.snapshot(rule: item.rule, tick: item.tick, tier: item.tier)
            } catch {
                cached = error
            }
            #expect(cached == item.expected && cache.levelBuilds == 0 && cache.partBuilds == 0, "\(item.expected)")
            #expect(play.fingerprint == fingerprint, "\(item.expected): the play is unchanged")
        }
        #expect(Self.refusal(small, ok, 4, 3) == nil && Self.refusal(locked, Self.start(locked), 4, 0) == nil)
        for error in [SceneError.budget(tier: 0, vertices: 1), .mesh(part: "ice 0", reason: "open")] {
            #expect(error.reasonCode == "r3-g24.scene")
        }
    }

    /// FR-012: `boardReason` is nil exactly where `isBoard` holds and names the first failing check, on 3,720 rules of
    /// the five still levels: all 729 rules, three wrong lengths and the values −1 and 3 on each dial.
    @Test func refusalPopulation() {
        var tally: [String: Int] = [:]
        var tried: Int = 0
        for index in Fixtures.stillIndices where index < Fixtures.entries.count {
            let level: Level = Fixtures.entries[index].level
            let puzzle: SnowflakeFoundryPuzzle = SnowflakeFoundryPuzzle(level: level)
            var rules: [Rule] = [Rule(dials: Array(level.dials.dropLast())), Rule(dials: level.dials + [0]),
                                 Rule(dials: [])]
            for n in 0..<729 {
                rules.append(Rule(dials: [n / 243, n / 81 % 3, n / 27 % 3, n / 9 % 3, n / 3 % 3, n % 3]))
            }
            for i in 0...5 { for value in [-1, 3] { rules.append(Fixtures.edited(Self.start(level), i, value)) } }
            for rule in rules {
                tried += 1
                let reason: String? = Compiler.boardReason(level, rule)
                #expect((reason == nil) == puzzle.isBoard(rule), "\(level.id) \(rule.dials)")
                #expect(reason == Truth.boardReason(level, rule), "\(level.id) \(rule.dials)")
                tally[String((reason ?? "board").prefix { $0 != " " }), default: 0] += 1
            }
        }
        #expect(tried == 3_720 && tally == ["board": 531, "locked": 3_114, "dial": 60, "dials": 15], "\(tally)")
    }

    /// SC-007: the three wrong scenes of the spec, built here, differ from the compiled ones.
    @Test func counterexamples() throws {
        // 1: sf-022's target. A compiler that only adds crystals shows the eight cells that ever froze.
        let first: Entry = try Self.entry("sf-022")
        let thawed: Truth = Truth(first.level, first.target)
        let scene: Scene = try Compiler.compile(first.level, rule: first.target, tick: 2, tier: 0)
        let ice: Opened = try #require(Self.open(scene, first.level, thawed, .ice))
        var added: [SnowflakeFoundryFrozen] = thawed.frames[2]
        for item in thawed.frames[1] where !thawed.ice(2).contains(item.cell) { added.append(item) }
        added.sort { $0.cell < $1.cell }
        let places: Places = Places(first.level.mould)
        let union: Mesh = try Model.spireMesh(added, tick: 2, places)
        #expect(added.count == 8 && thawed.ever.count == 8 && ice.runs.count == 6 && scene.verdict == "solved")
        #expect(added.filter { !thawed.ice(2).contains($0.cell) }.map(\.cell.text) == ["1.-1", "0.0"])
        #expect(union.positions.count == 8 * 108 && !Taker.problems(union, ice.pieces).isEmpty)
        #expect(Taker.problems(try Model.spireMesh(thawed.frames[2], tick: 2, places), ice.pieces).isEmpty)
        // 2: sf-041's start. A compiler that marks what the judgement names leaves out 23 of 24 faults.
        let second: Level = try Self.entry("sf-041").level
        let faults: Truth = Truth(second, Self.start(second))
        let start: Scene = try Compiler.compile(second, rule: Self.start(second), tick: 3, tier: 0)
        let wanted: Set<Cell> = Set(second.target)
        let shown: Set<Cell> = Set(start.ice.map(\.cell))
        let missing: Set<Cell> = wanted.subtracting(shown)
        #expect(start.verdict == "missing:0.-4" && missing.count == 16 && shown.subtracting(wanted).count == 8)
        var tidy: [SnowflakeFoundryFrozen] = []
        for cell in faults.target where cell != Cell(q: 0, r: -4) {
            tidy.append(SnowflakeFoundryFrozen(cell: cell, at: 0))
        }
        let oneFault: Mesh = try Model.spireMesh(tidy, tick: 3, Places(second.mould))
        let spires: Opened = try #require(Self.open(start, second, faults, .ice))
        #expect(wanted.symmetricDifference(Set(tidy.map(\.cell))).count == 1)
        #expect(!Taker.problems(oneFault, spires.pieces).isEmpty)
        // 3: sf-001's target. One sixth turned five times about the seed 3.-3 leaves the mould.
        let third: Entry = try Self.entry("sf-001")
        let grown: Truth = Truth(third.level, third.target)
        let copied: [Cell] = Self.turned(third.level).sorted()
        let inside: Set<Cell> = Set(grown.cells)
        #expect(grown.target.count == 7 && copied.count == 13 && copied.filter { !inside.contains($0) }.count == 6)
        let outside: Mesh = try Model.spireMesh(copied.map { SnowflakeFoundryFrozen(cell: $0, at: 0) }, tick: 2,
                                                Places(third.level.mould))
        let solved: Scene = try Compiler.compile(third.level, rule: third.target, tick: 2, tier: 0)
        let seven: Opened = try #require(Self.open(solved, third.level, grown, .ice))
        #expect(seven.runs.count == 7 && !Taker.problems(outside, seven.pieces).isEmpty)
        #expect(Places(third.level.mould).wallMargin(outside.positions[...]) < 0, "a spire beyond the wall")
        #expect(Places(third.level.mould).wallMargin(seven.mesh.positions[...]) > 0)
        // How often each happens in the curriculum (spec §Counterexamples).
        var lost: [Int] = [0, 0]
        var both: Int = 0
        for entry in Fixtures.entries {
            for rule in Fixtures.witness(entry) {
                let truth: Truth = Truth(entry.level, rule)
                let end: Set<Cell> = truth.ice(truth.ticks)
                let target: Set<Cell> = Set(truth.target)
                if truth.ever != end { lost[0] += rule == entry.target ? 1 : 0 }
                if truth.ever != end { lost[1] += 1 }
                if !target.isSubset(of: end) && !end.isSubset(of: target) { both += 1 }
            }
        }
        #expect(lost == [69, 248] && both == 164, "\(lost) \(both)")
    }

    /// The target of a level with one seed, every cell turned six times about the seed.
    static func turned(_ level: Level) -> Set<Cell> {
        var found: Set<Cell> = []
        for cell in level.target {
            var q: Int = cell.q - level.seedQ[0]
            var r: Int = cell.r - level.seedR[0]
            for _ in 0...5 {
                found.insert(Cell(q: q + level.seedQ[0], r: r + level.seedR[0]))
                (q, r) = (-r, q + r)
            }
        }
        return found
    }

    // MARK: T-R03G2404-027 — the pins (US4)

    /// SC-005: the five still scenes on tier 0: the digest is contract §4's, equal on a second compile and equal to its
    /// pin once recorded. Prints `PROBE scene-digest <id> <hex>`.
    @Test func digestsArePinned() throws {
        for index in Fixtures.stillIndices {
            let id: String = String(format: "sf-%03d", index + 1)
            let entry: Entry = try Self.entry(id)
            let scene: Scene = try Compiler.compile(entry.level, rule: entry.target, tick: entry.level.ticks, tier: 0)
            let again: Scene = try Compiler.compile(entry.level, rule: entry.target, tick: entry.level.ticks, tier: 0)
            let digest: String = scene.digest
            print("PROBE scene-digest \(id) \(digest)")
            #expect(scene == again, "\(id): a second compile is equal")
            var text: String = "sf-scene 1\n0 0\n"
            for part in scene.parts {
                text += "\(Model.word(part.kind)) \(part.index) \(part.mesh.digest) \(part.records)\n"
            }
            text += "readout \(scene.readout)\njudgement \(scene.judgement)\n"
            #expect(digest == Truth.sha(text), "\(id): contract §4's definition")
            let pin: String = Self.pinnedDigests[id] ?? "missing"
            #expect(pin != "missing", "\(id): no pin")
            #if DEBUG   // the optimiser changes last bits of sine and cosine, so a mesh digest is a debug value
            if pin != "RECORD" { #expect(digest == pin, "\(id): pinned scene digest") }
            #endif
        }
    }
}

// Impossible states (spec §Impossible states) and the test that would see each:
//
//  a spire without its cell, a cell without its spire        spiresStandOnTheFrame
//  a crystal outside the mould                               cellShapesStayInsideTheWalls, counterexamples
//  an arm to an empty cell or across the wall, or missing    armsJoinTheNeighbours
//  a plinth beside the target, a stud on it, both on one     levelPartsShowTheLevel
//  a star without a plinth, a seed without a spire           starStandsUnderASpire, spiresStandOnTheFrame
//  a dial with wrong tiles, two middles, a ball when locked  dialsShowCountValueAndLock
//  a clock with other tall pips than the tick                clockShowsTheTick
//  a verdict before the last tick                            verdictOnlyAtTheLastTick
//  a frame when not solved, a mark on another cell           verdictFollowsThePhysicalJudge
//  an empty part                                             everyPartIsClosed, levelPartsShowTheLevel
//  another readout or judgement than the kernel's            readoutIsTheKernels
//  a scene of a rule that is not a board                     refusals, refusalPopulation
//  a boundary edge                                           everyPartIsClosed
//  a scene above its tier's budget                           everySceneFitsItsTier, stepDownSeam
//  ice computed between two ticks                            spiresStandOnTheFrame (whole ticks are the only input)
//
// Reasons that cannot fire on valid input (spec §Reasons that cannot fire) and the test of each argument:
//
//  `budget` on tiers 0 … 3                                   rulesBoundFitsEveryTier, everySceneFitsItsTier
//  `flatPrism` or `polar` refuses                            outlineIsTheFacets (sides of at least one step)
//  `bevelledBox` refuses                                     outlineIsTheFacets (the shortest bar, 0.635)
//  `framed` refuses                                          everyCurriculumLevelCompiles, outlineIsTheFacets
//  `revolution`, `band`, `sphere` or `capsule` refuses       outlineIsTheFacets (P at least 1.2), shapesKeepTheirGaps
//  `beads` or `star` refuses                                 levelPartsShowTheLevel (no studs part on sf-058)
//  `merged` over its budget                                  rulesBoundFitsEveryTier (the largest part)
//  an age outside 0 … 8                                      spireHeightIsTheAge
//  a rule number outside 0 … 728                             cacheEqualsCompile
//  eviction on one row during a witness replay               cacheEqualsCompile (a second walk builds nothing)
