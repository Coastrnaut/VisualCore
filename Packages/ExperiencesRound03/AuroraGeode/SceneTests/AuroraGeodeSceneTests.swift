// AuroraGeodeSceneTests — feature R03-G23-04 T-R03G2304-007, 011, 013, 015, 016, 017 and 018 (agent B)
// (FR-R03G2304-001 … 012; SC-R03G2304-001 … 005, 007, 008; spec US1 … US4, edge cases, counterexamples 1 … 3;
// contracts/scene.md §1 … §5, §7). The fixtures, the rules and the scene written again from the spec
// (`AuroraGeodeSceneTruth`, `AuroraGeodeSceneModel`) and the shared walks are in AuroraGeodeSceneFixtures.swift.
//
// Expected numbers are the g2304 model's (`.autonomy/private/lead-scripts/g2304`, probe.txt SHA-256 04f7d115…) or the
// spec's, never the Swift output. No test asserts a time.
//
// The pin rule (tasks.md §Pin rule, research D10): `pinnedDigests` starts as "RECORD"; `digestsArePinned` prints
// `PROBE scene-digest <id> <hex>` and compares only with a recorded pin, in debug builds;
// `AuroraGeodeScenePinSetTests` fails while a pin reads "RECORD". Neither reads `sweep`.
//
// The table at the end of the file maps the nine reasons that cannot fire (spec) to their tests.
import AuroraGeodeCore
import Dispatch
import Foundation
import Testing
import VisualCoreMath
import VisualCoreScenes
import VisualCoreSimulation
@testable import AuroraGeodeScene

/// One named scene of tasks.md §Fixtures with the model's values.
struct AuroraGeodeKnownScene: Sendable {
    /// The level id.
    let id: String
    /// "start", "target" or "solution" (fx-small's `3.1/3,2.1/5`).
    let label: String
    /// The setting's line.
    let line: String
    /// The parts in scene order, in the letters of `kinds=`.
    let kinds: String
    /// Vertices on rows 0 … 3.
    let vertices: [Int]
    /// Triangles on rows 0 … 3.
    let triangles: [Int]
    /// The physical verdict.
    let verdict: String
    /// The judgement text.
    let judgement: String
    /// The records digest.
    let digest: String
}

/// The scene compiler's tests (R03-G23-04).
@Suite struct AuroraGeodeSceneTests {
    typealias Compiler = AuroraGeodeSceneCompiler
    typealias Level = AuroraGeodeLevel
    typealias Setting = AuroraGeodeSetting
    typealias Scene = AuroraGeodeSceneSnapshot
    typealias SceneError = AuroraGeodeSceneError
    typealias Kind = AuroraGeodeScenePartKind
    typealias Entry = AuroraGeodeCurriculumEntry
    typealias Fixtures = AuroraGeodeSceneFixtures
    typealias Model = AuroraGeodeSceneModel
    typealias Truth = AuroraGeodeSceneTruth
    typealias Row = AuroraGeodeSweepRow
    typealias Count = AuroraGeodeCount

    /// The scene digests of the five still levels at their targets, tier 0 (pin rule).
    static let pinnedDigests: [String: String] = [
        "ag-001": "74abd9b3c48cc26074540e0ceb8fe57ba404eeaae6cdc3adf76ad32cd848b6a8",
        "ag-021": "6da781a54ecea55214c1ee2171439c5b951757f2ff194032af8ac554283a8074",
        "ag-041": "c69a0b485eca2c4b722b8413734ecf9ea11061d4ea1b599e24fd4fc3e78d2410",
        "ag-061": "435a7047aa7bf7a55b2b5605f5880df2958a7836601bcfe8f6ab28bd5bcf10a5",
        "ag-081": "924c564bdfe2d51c3633adb1fb38deb80aa24a5cb13ad4fefd7e1246ae8a873a",
    ]
    /// "Crystal solids" per tier: instances, draw calls, vertices (BatchPlanner.swift:132).
    static let budgets: [[Int]] = [[8_192, 32, 262_144], [4_915, 32, 157_286], [2_867, 32, 91_750],
                                   [1_638, 32, 52_428]]

    // MARK: Named scenes (the model's values)

    static let known: [AuroraGeodeKnownScene] = [
        AuroraGeodeKnownScene(id: "ag-001", label: "start", line: "1.1/0",
                              kinds: "g,c,p,l,t,s0,f0,a0,a2,a6,v",
                              vertices: [3_741, 2_521, 2_399, 1_531], triangles: [5_420, 3_320, 3_096, 1_700],
                              verdict: "dark:4.0", judgement: "dark:4.0",
                              digest: "cedfbf34ea46750d9626402dfa4afc4c7f7f1feb533d2765c8ed4cea234650a8"),
        AuroraGeodeKnownScene(id: "ag-001", label: "target", line: "1.2/4",
                              kinds: "g,c,p,l,t,s0,f0,a4,v",
                              vertices: [3_961, 2_741, 2_619, 1_751], triangles: [5_772, 3_672, 3_448, 2_052],
                              verdict: "solved", judgement: "solved",
                              digest: "f0826c82d8943619814bb137f34df770ce21588e3e800a2fc1a04ff6e3e5a9a7"),
        AuroraGeodeKnownScene(id: "ag-002", label: "target", line: "1.1/0",
                              kinds: "g,c,p,l,t,s0,f0,a0,a2,a6,v",
                              vertices: [4_375, 2_987, 2_845, 1_857], triangles: [6_372, 3_984, 3_724, 2_136],
                              verdict: "solved", judgement: "solved",
                              digest: "fe80fa266ac4c41189b1d10782934cebaffde84a6451590bfca3ac88739d6590"),
        AuroraGeodeKnownScene(id: "ag-010", label: "start", line: "3.2/2",
                              kinds: "g,c,p,l,t,s0,f0,a0,a2,v",
                              vertices: [3_690, 2_470, 2_348, 1_480], triangles: [5_348, 3_248, 3_024, 1_628],
                              verdict: "dark:0.1", judgement: "dark:0.1",
                              digest: "2a86a21f052261b703703aa04f1c8356049c0d32731627c804c6a6034613334f"),
        AuroraGeodeKnownScene(id: "ag-021", label: "target", line: "2.3/0,2.2/4",
                              kinds: "g,c,p,l,t,s0,s1,f0,f1,a0,a2,a4,a6,v",
                              vertices: [7_381, 5_109, 4_785, 3_169], triangles: [10_472, 6_560, 5_968, 3_368],
                              verdict: "solved", judgement: "solved",
                              digest: "eed30559f6434cd17f8a6bd0e8d882e9d5c94bfb655cb5d9f84e630269b6dd5c"),
        AuroraGeodeKnownScene(id: "ag-041", label: "target", line: "1.2/7,3.2/2",
                              kinds: "g,c,p,l,t,s0,s1,f0,f1,a0,a1,a2,a3,a5,a6,v",
                              vertices: [8_567, 5_835, 5_567, 3_619], triangles: [12_224, 7_532, 7_044, 3_920],
                              verdict: "solved", judgement: "solved",
                              digest: "8a369678a44542b9a64dba56e3df2f1a1e9b73986ba31c985af9eb6e5b992bf3"),
        AuroraGeodeKnownScene(id: "ag-061", label: "target", line: "1.1/4,2.3/3,3.4/7",
                              kinds: "g,c,p,l,t,s0,s1,s2,f0,f1,f2,a0,a1,a2,a3,a4,a5,a6,a7,v",
                              vertices: [12_003, 8_051, 7_561, 4_745], triangles: [17_140, 10_348, 9_456, 4_936],
                              verdict: "solved", judgement: "solved",
                              digest: "194c028a3b250cbbf70f04d99207296a7f51c1d890d49a4b9016956b066ae0f9"),
        AuroraGeodeKnownScene(id: "ag-077", label: "target", line: "1.4/2,4.4/0,3.2/4",
                              kinds: "g,c,p,l,t,s0,s1,s2,f0,f1,f2,a0,a1,a2,a3,a4,a5,v",
                              vertices: [12_563, 8_443, 7_933, 4_997], triangles: [17_964, 10_884, 9_956, 5_244],
                              verdict: "solved", judgement: "solved",
                              digest: "6a8f872f76e63d4511ccdfeb35fed48cb28d8f449ca24ccf4697a6b71c5a8067"),
        AuroraGeodeKnownScene(id: "ag-081", label: "target", line: "2.1/5,7.2/2,6.2/7",
                              kinds: "g,c,p,l,t,s0,s1,s2,f0,f1,f2,a0,a1,a2,a5,a6,a7,v",
                              vertices: [11_697, 7_913, 7_443, 4_747], triangles: [16_764, 10_260, 9_404, 5_076],
                              verdict: "solved", judgement: "solved",
                              digest: "9a2c403606bb50fbd7037ddc7d64a668be5c238aa8cc4645692d3d46e7d2a288"),
        AuroraGeodeKnownScene(id: "ag-082", label: "start", line: "1.4/4,3.5/3,4.4/1",
                              kinds: "g,c,p,l,t,s0,s1,s2,f0,f1,f2,a0,a1,a2,a3,a4,v",
                              vertices: [10_606, 7_034, 6_600, 4_052], triangles: [15_220, 9_088, 8_300, 4_216],
                              verdict: "stray:2.0", judgement: "stray:2.0",
                              digest: "5a28cc848b3cf5773054eeed9114fb689cd6a1ed4ef00deefe853c94dcf03cf9"),
        AuroraGeodeKnownScene(id: "ag-098", label: "target", line: "7.4/1,3.1/7,1.1/5",
                              kinds: "g,c,p,l,t,s0,s1,s2,f0,f1,f2,a0,a1,a2,a4,a5,a6,a7,v",
                              vertices: [12_533, 8_457, 8_003, 5_095], triangles: [17_952, 10_956, 10_132, 5_472],
                              verdict: "solved", judgement: "solved",
                              digest: "1e0cdb6b897fbc64f61be7b48f6a883294c2dd9e301cee1d186e66715fdc8580"),
        AuroraGeodeKnownScene(id: "r03-g23-fx-small", label: "start", line: "3.3/2,3.1/5",
                              kinds: "g,c,p,l,t,s0,s1,f0,f1,a2,a5,a6,a7,v",
                              vertices: [7_242, 4_802, 4_498, 2_762], triangles: [10_460, 6_260, 5_704, 2_912],
                              verdict: "dark:4.1", judgement: "dark:4.1",
                              digest: "0af5efa5377c94541dcfb2a1295640d103263dc263428eac9e83319bafaa5123"),
        AuroraGeodeKnownScene(id: "r03-g23-fx-small", label: "solution", line: "3.1/3,2.1/5",
                              kinds: "g,c,p,l,t,s0,s1,f0,f1,a2,a4,a5,a6,v",
                              vertices: [7_058, 4_786, 4_482, 2_866], triangles: [10_212, 6_300, 5_744, 3_144],
                              verdict: "solved", judgement: "solved",
                              digest: "cf5aba279fe63f7346699e3b58646201069fe7e7a78f5f2e0af310f692be60a1"),
        AuroraGeodeKnownScene(id: "r03-g23-cx-spill", label: "start", line: "3.2/0",
                              kinds: "g,c,p,l,t,s0,f0,a0,a2,a7,v",
                              vertices: [5_391, 3_499, 3_337, 1_989], triangles: [7_896, 4_644, 4_348, 2_184],
                              verdict: "dark:5.0", judgement: "impossible",
                              digest: "e88679ce5d827b400583eb73c2c9d4adc7d8a079e2a9c86c13d9500a8c597edd"),
        AuroraGeodeKnownScene(id: "r03-g23-locked", label: "start", line: "5.1/5,4.3/5",
                              kinds: "g,c,p,l,t,s0,s1,f0,f1,a3,a4,a6,v",
                              vertices: [5_591, 3_867, 3_619, 2_391], triangles: [7_948, 4_984, 4_532, 2_560],
                              verdict: "dark:2.0", judgement: "dark:2.0",
                              digest: "0c3283a06088d7ad635c219d540f8637f866e245054f240825ad4884f000ed61"),
        AuroraGeodeKnownScene(id: "r03-g23-wide", label: "start", line: "6.8/6,5.4/6,7.1/1,7.2/3",
                              kinds: "g,c,p,l,t,s0,s1,s2,s3,f0,f1,f2,f3,a0,a1,a2,a3,a5,a6,a7,v",
                              vertices: [12_030, 8_494, 7_846, 5_334], triangles: [17_236, 11_140, 9_956, 5_908],
                              verdict: "dark:0.0", judgement: "dark:0.0",
                              digest: "a2d7188e0fe9d7125d67e0c467ccc1d64bf026a2ae3b3c6f6e818744c564f970"),
    ]

    // MARK: Helpers

    /// The four rows of a named scene.
    static func rows(_ scene: AuroraGeodeKnownScene) -> [Row] {
        var found: [Row] = []
        for row in Fixtures.sweep + Fixtures.fixtureScenes where row.id == scene.id && row.label == scene.label {
            found.append(row)
        }
        return found
    }

    /// Compares the four rows of a named scene with the model.
    static func compare(_ scene: AuroraGeodeKnownScene) {
        let name: String = "\(scene.id) \(scene.label)"
        var vertices: [Int] = []
        var triangles: [Int] = []
        for row in rows(scene) {
            vertices.append(row.vertexCount)
            triangles.append(row.triangleCount)
            #expect(row.line == scene.line && row.codes == scene.kinds, "\(name): \(row.line) \(row.codes)")
            #expect(row.verdict == scene.verdict && row.judgement == scene.judgement, "\(name): \(row.judgement)")
            #expect(row.recordsDigest == scene.digest, "\(name): records")
        }
        #expect(vertices == scene.vertices, "\(name): \(vertices)")
        #expect(triangles == scene.triangles, "\(name): \(triangles)")
    }

    /// Requires no compile error and no mismatch of `category` in the 800 focus and the 20 fixture scenes.
    static func expectNone(_ category: String) {
        for rows in [Fixtures.sweep, Fixtures.fixtureScenes] {
            var found: [String] = []
            var failed: [String] = []
            for row in rows {
                if let failure = row.failure { failed.append("\(row.id) \(row.label) \(row.tier): \(failure)") }
                for line in row.mismatches where line.hasPrefix(category + ":") { found.append(line) }
            }
            #expect(found.isEmpty, "\(found.count) \(category): \(found.prefix(3))")
            #expect(failed.isEmpty, "\(failed.count) failed: \(failed.prefix(3))")
        }
        #expect(Fixtures.sweep.count == 800 && Fixtures.fixtureScenes.count == 20)
    }

    /// The number of shapes of `role` in the 200 focus scenes of `tier` (0 or 3).
    static func shapes(_ role: AuroraGeodePiece.Role, tier: Int) -> Int {
        var count: Int = 0
        for row in Fixtures.sweep where row.tier == tier { count += row.shapes[role.rawValue] ?? 0 }
        return count
    }

    /// The refusal of `compile`, or nil.
    static func refusal(_ level: Level, _ setting: Setting, tier: Int) -> SceneError? {
        do throws(SceneError) {
            _ = try Compiler.compile(level, setting: setting, tier: tier)
            return nil
        } catch {
            return error
        }
    }

    /// SHA-256 hex of `text`.
    static func sha(_ text: String) -> String { StableHash.sha256Hex(Array(text.utf8)) }

    /// The catalog index of `id` "ag-NNN".
    static func index(_ id: String) throws -> Int {
        try #require(Fixtures.entries.firstIndex { $0.level.id == id }, "no entry \(id)")
    }

    /// The entry of `id` "ag-NNN".
    static func entry(_ id: String) throws -> Entry { Fixtures.entries[try index(id)] }

    /// The setting of (x, y, aim) triples.
    static func setting(_ values: [(Int, Int, Int)]) -> Setting {
        var sources: [AuroraGeodeSource] = []
        for value in values { sources.append(AuroraGeodeSource(x: value.0, y: value.1, aim: value.2)) }
        return Setting(sources: sources)
    }

    /// The shapes of one compiled part, each matched with the model's; empty after a recorded issue.
    static func shapes(_ scene: Scene, _ level: Level, _ kind: Kind, _ index: Int = 0) throws -> [AuroraGeodePlaced] {
        let part: AuroraGeodeScenePart = try #require(Fixtures.part(scene, kind, index), "\(level.id) \(kind) \(index)")
        let truth: Truth = Truth(level, scene.setting)
        let pieces: [AuroraGeodePiece] = Model.pieces(level, scene.setting, truth, kind, index, row: scene.detailTier)
        let taken: (placed: [AuroraGeodePlaced], problems: [String]) = AuroraGeodeTaker.take(part.mesh, pieces,
                                                                                            points: true)
        #expect(taken.problems.isEmpty, "\(level.id) \(kind) \(index): \(taken.problems.prefix(3))")
        return taken.placed
    }

    /// The shape of `role` and `lane` (and `owner`) among `shapes`.
    static func shape(_ shapes: [AuroraGeodePlaced], _ role: AuroraGeodePiece.Role, _ lane: Int,
                      owner: Int? = nil) throws -> AuroraGeodePlaced {
        var found: AuroraGeodePlaced?
        for item in shapes where item.piece.role == role && item.piece.lane == lane {
            if owner == nil || item.piece.owner == owner { found = item }
        }
        return try #require(found, "no \(role.rawValue) in lane \(lane)")
    }

    /// Whether two values lie within 1e-9.
    static func near(_ a: Double, _ b: Double) -> Bool { Model.near(a, b) }

    /// Whether two points lie within 1e-9 componentwise.
    static func near(_ a: Vec3, _ b: Vec3) -> Bool { Model.near(a, b) }

    /// `value` with three decimals.
    static func text(_ value: Double) -> String { String(format: "%.3f", value) }

    // MARK: T-R03G2304-007 — every setting becomes a scene (US1)

    /// The rebuilt levels are R03-G23-01's: ten fingerprints; fx-small's solution is four edits from its start, along
    /// the path of contract §7; the 100 witnesses hold 411 settings and end on their targets.
    @Test func fixturesAreR03G2301s() throws {
        let levels: [Level] = try Fixtures.all()
        #expect(levels.count == 10 && Fixtures.fingerprints.count == 10)
        for (index, level) in levels.enumerated() {
            #expect(level.fingerprint == Fixtures.fingerprints[index], "\(level.id)")
        }
        let small: Level = try Fixtures.fxSmall()
        var lines: [String] = []
        for setting in Fixtures.walk(small, from: small.startSetting, Fixtures.fxEdits) { lines.append(setting.line) }
        #expect(lines == Fixtures.fxPathLines && lines.last == Fixtures.fxSmallSolution.line, "\(lines)")
        #expect(Fixtures.entries.count == 100 && Fixtures.witnesses.count == 100)
        var settings: Int = 0
        for (index, walk) in Fixtures.witnesses.enumerated() {
            settings += walk.count
            #expect(walk.last == Fixtures.entries[index].target, "\(Fixtures.entries[index].level.id): target")
        }
        #expect(settings == 411)
    }

    /// SC-001: 800 focus scenes with the model's parts, row sums, extremes and named scenes; wide has 21 parts.
    @Test func everyCurriculumLevelCompiles() {
        Self.expectNone("parts")
        Self.expectNone("ground")
        var parts: [[Int: Int]] = [[:], [:], [:], [:]]
        var vertices: [Int] = [0, 0, 0, 0]
        var triangles: [Int] = [0, 0, 0, 0]
        for row in Fixtures.sweep {
            parts[row.tier][row.kinds.count, default: 0] += 1
            vertices[row.tier] += row.vertexCount
            triangles[row.tier] += row.triangleCount
            var order: [Int] = []
            for (position, kind) in row.kinds.enumerated() {
                order.append(100 * (Kind.allCases.firstIndex(of: kind) ?? -1) + row.indices[position])
            }
            #expect(order == order.sorted() && Set(order).count == order.count, "\(row.id) \(row.label): scene order")
        }
        let expected: [Int: Int] = [9: 5, 10: 19, 11: 16, 12: 2, 13: 19, 14: 35, 15: 12, 16: 19, 17: 23, 18: 29,
                                    19: 16, 20: 5]
        for tier in 0...3 { #expect(parts[tier] == expected, "tier \(tier): \(parts[tier])") }
        #expect(vertices == [1_538_637, 1_043_701, 982_845, 630_197], "vertex sums \(vertices)")
        #expect(triangles == [2_204_264, 1_353_608, 1_242_720, 676_640], "triangle sums \(triangles)")
        for tier in 0...3 {
            let rows: [Row] = Fixtures.sweep.filter { $0.tier == tier }
            let most: Row? = rows.max { $0.vertexCount < $1.vertexCount }
            let least: Row? = rows.min { $0.vertexCount < $1.vertexCount }
            #expect(most?.id == (tier == 0 ? "ag-077" : "ag-098") && most?.label == "target", "largest on row \(tier)")
            #expect(least?.id == "ag-010" && least?.label == "start", "least on row \(tier)")
        }
        #expect(Self.known.count == 16)
        for scene in Self.known { Self.compare(scene) }
        for row in Fixtures.fixtureScenes where row.id == "r03-g23-wide" { #expect(row.kinds.count == 21) }
        // The words of records and digests are the raw values, in scene order.
        var words: [String] = []
        for kind in Kind.allCases {
            words.append(kind.rawValue)
            #expect(kind.rawValue == Model.word(kind))
        }
        #expect(words == ["ground", "crystal", "panes", "lattice", "target", "source", "fan", "aurora", "verdict"])
    }

    /// FR-002, FR-003: the bed, one pane per facet, one pin per interior point and one badge per target band, each in
    /// its place, on tiers 0 and 3; the facet frames of all levels; the lanes on ag-061's N side of length 1.
    @Test func levelPartsShowTheLevel() throws {
        for word in ["ground", "crystal", "panes", "lattice", "target"] { Self.expectNone(word) }
        for tier in [0, 3] {
            #expect(Self.shapes(.bed, tier: tier) == 200 && Self.shapes(.crystal, tier: tier) == 200)
            #expect(Self.shapes(.pane, tier: tier) == 2 * 591, "panes on tier \(tier)")
            #expect(Self.shapes(.pin, tier: tier) == 2 * 1_813, "pins on tier \(tier)")
            #expect(Self.shapes(.badge, tier: tier) == 2 * 816, "badges on tier \(tier)")
        }
        var levels: [Level] = try Fixtures.all()
        for entry in Fixtures.entries { levels.append(entry.level) }
        for level in levels {
            for k in Truth(level, level.startSetting).facets {
                let mine: (middle: Vec3, outward: Vec3, along: Vec3, length: Double) = Model.frame(level, k)
                let frame: (middle: Vec3, outward: Vec3, along: Vec3, length: Double) = Compiler.facetFrame(level,
                                                                                                          facet: k)
                #expect(Self.near(frame.middle, mine.middle) && Self.near(frame.outward, mine.outward)
                        && Self.near(frame.along, mine.along) && Self.near(frame.length, mine.length),
                        "\(level.id) facet \(k)")
                #expect(Self.near(frame.along.cross(Vec3(0, 1, 0)), frame.outward), "\(level.id) \(k): right-handed")
            }
        }
        for id in ["ag-001", "ag-061"] {
            let entry: Entry = try Self.entry(id)
            let scene: Scene = try Compiler.compile(entry.level, setting: entry.target, tier: 0)
            let bed: AuroraGeodePlaced = try Self.shape(try Self.shapes(scene, entry.level, .ground), .bed, 0)
            #expect(String(format: "%.4f", bed.high.x) == "4.3016" && Self.near(bed.low.x, -bed.high.x), "\(id) bed")
            #expect(Self.near(bed.low.y, 0) && Self.near(bed.high.y, 0.10), "\(id) bed height")
        }
        try Self.measureNorthSide()
    }

    /// ag-061's N side in numbers: from (2, 5) to (3, 5), so its middle is (0.5, −2.5) and lane 0 lies to the east.
    static func measureNorthSide() throws {
        let level: Level = try entry("ag-061").level
        let frame: (middle: Vec3, outward: Vec3, along: Vec3, length: Double) = Compiler.facetFrame(level, facet: 2)
        #expect(near(frame.middle, Vec3(0.5, 0, -2.5)) && near(frame.outward, Vec3(0, 0, -1)))
        #expect(near(frame.along, Vec3(-1, 0, 0)) && near(frame.length, 1))
        // Not a witness setting: here all three bands leave through N.
        let bright: Setting = setting([(2, 4, 2), (3, 3, 1), (3, 4, 7)])
        let scene: Scene = try Compiler.compile(level, setting: bright, tier: 0)
        #expect(Fixtures.part(scene, .aurora, 2)?.records == "7")
        let curtains: [AuroraGeodePlaced] = try shapes(scene, level, .aurora, 2)
        var low: Double = Double.infinity
        var high: Double = -Double.infinity
        for item in curtains where item.piece.role == .curtain {
            low = min(low, item.low.x - 0.5)
            high = max(high, item.high.x - 0.5)
            #expect(near(item.low.y, 0.12) && near(item.high.y, 1.02), "curtain height")
            #expect(near(item.low.z, -2.885) && near(item.high.z, -2.835), "0.36 outward, 0.05 thick")
        }
        #expect(curtains.count == 6 && near(low, -0.41) && near(high, 0.41), "lanes \(low) … \(high)")
        #expect(near(try shape(curtains, .curtain, 0).high.x, 0.91), "lane 0 to the east")
        let pane: AuroraGeodePlaced = try shape(try shapes(scene, level, .panes), .pane, 0, owner: 2)
        #expect(near(pane.low, Vec3(0.04, 0.10, -2.63)) && near(pane.high, Vec3(0.96, 0.55, -2.55)), "pane N")
        // N wants band 0 only: one circle at (0.8, 0.12, −3.2).
        let badges: [AuroraGeodePlaced] = try shapes(scene, level, .target)
        var north: [AuroraGeodePlaced] = []
        for item in badges where item.piece.owner == 2 { north.append(item) }
        let circle: AuroraGeodePlaced = try #require(north.first)
        #expect(north.count == 1 && circle.points.count == 72, "one circle on N")
        #expect(near(circle.low, Vec3(0.68, 0.10, -3.32)) && near(circle.high, Vec3(0.92, 0.14, -3.08)), "badge N")
        let pins: [AuroraGeodePlaced] = try shapes(scene, level, .lattice)
        #expect(pins.count == 11, "ag-061 has 11 interior points")
        for pin in pins { #expect(near(pin.low.y, 0.30) && near(pin.high.y, 0.40), "pin height") }
    }

    /// FR-004, C8: ball or block at light height with i + 1 pips; the poses are the setting's.
    @Test func sourcesShowPointLockAndNumber() throws {
        Self.expectNone("source")
        for tier in [0, 3] {
            #expect(Self.shapes(.ball, tier: tier) == 256 && Self.shapes(.block, tier: tier) == 184)
            #expect(Self.shapes(.pip, tier: tier) == 760, "i + 1 pips on tier \(tier)")
        }
        let locked: Level = try Fixtures.locked()
        let scene: Scene = try Compiler.compile(locked, setting: locked.startSetting, tier: 0)
        #expect(scene.sources.count == 2 && scene.sources[0].locked && !scene.sources[1].locked)
        #expect(scene.sources[0].x == 5 && scene.sources[0].y == 1 && scene.sources[0].aim == 5)
        #expect(scene.sources[1].x == 4 && scene.sources[1].y == 3 && scene.sources[1].aim == 5)
        #expect(Fixtures.part(scene, .source, 0)?.records == "5.1l")
        #expect(Fixtures.part(scene, .source, 1)?.records == "4.3")
        // Source 0 stands at (5, 1) of 6 × 5, so at (2, 1.5); source 1 at (4, 3), so at (1, −0.5).
        let first: [AuroraGeodePlaced] = try Self.shapes(scene, locked, .source, 0)
        let block: AuroraGeodePlaced = try Self.shape(first, .block, 0)
        #expect(first.count == 2 && Self.near(block.low, Vec3(1.84, 0.49, 1.34))
                && Self.near(block.high, Vec3(2.16, 0.81, 1.66)), "block \(block.low) … \(block.high)")
        let second: [AuroraGeodePlaced] = try Self.shapes(scene, locked, .source, 1)
        let ball: AuroraGeodePlaced = try Self.shape(second, .ball, 0)
        #expect(second.count == 3 && Self.near(ball.low.y, 0.45) && Self.near(ball.high.y, 0.85))
        #expect(Self.near((ball.low + ball.high) * 0.5, Vec3(1, 0.65, -0.5)), "ball")
        for k in 0...1 {
            let pip: AuroraGeodePlaced = try Self.shape(second, .pip, k)
            let y: Double = 0.95 + 0.10 * Double(k)
            #expect(Self.near(pip.low.y, y - 0.04) && Self.near(pip.high.y, y + 0.04), "pip \(k)")
        }
    }

    /// FR-004: three rods per source, from 0.28 off the source to the exit point; the exit points of all 3,003
    /// witness rays; the shortest ray; a rod that runs through another light.
    @Test func rodsEndOnTheExitPoints() throws {
        Self.expectNone("fan")
        for tier in [0, 3] {
            #expect(Self.shapes(.rod, tier: tier) == 3 * 440 && Self.shapes(.rodMark, tier: tier) == 3 * 440)
        }
        var rays: Int = 0
        var wrong: [String] = []
        for (index, entry) in Fixtures.entries.enumerated() {
            for setting in Fixtures.witnesses[index] {
                let truth: Truth = Truth(entry.level, setting)
                for (i, source) in setting.sources.enumerated() {
                    for (b, band) in truth.bands[i].enumerated() {
                        let expected: Vec3 = Model.exit(entry.level, source, band).point
                        for facet in band.facets {
                            let point: Vec3 = Compiler.exitPoint(entry.level, source: source, band: b, facet: facet)
                            if Self.near(point, expected) { continue }
                            wrong.append("\(entry.level.id) \(setting.line) \(i).\(b)")
                        }
                        rays += 1
                    }
                }
            }
        }
        #expect(rays == 3_003 && wrong.isEmpty, "\(wrong.count) of \(rays): \(wrong.prefix(3))")
        // ag-060's start `4.4/4,1.2/6`: band 0 of source 1 leaves 6 × 5 at (0.5, 1.5), 0.7071 away.
        let short: Level = try Self.entry("ag-060").level
        let light: Vec3 = Vec3(-2, 0.65, 0.5)
        let corner: Vec3 = Vec3(-2.5, 0.65, 1)
        #expect(short.startSetting.line == "4.4/4,1.2/6")
        let end: Vec3 = Compiler.exitPoint(short, source: short.startSetting.sources[1], band: 0, facet: 5)
        #expect(Self.near(end, corner), "exit \(end)")
        let start: Scene = try Compiler.compile(short, setting: short.startSetting, tier: 0)
        let rod: AuroraGeodePlaced = try Self.shape(try Self.shapes(start, short, .fan, 1), .rod, 0)
        let span: (low: Double, high: Double) = rod.span((corner - light).normalized, from: light)
        let ray: Double = 0.5.squareRoot()
        #expect(Self.near(span.low, 0.25) && Self.near(span.high, ray + 0.03), "rod \(span)")
        #expect(String(format: "%.2f", span.high - span.low - 0.06) == "0.43", "the rod's axis")
        // ag-041's target `1.2/7,3.2/2`: band 2 of source 0 runs east through source 1 to (7, 2).
        let crossed: Entry = try Self.entry("ag-041")
        #expect(crossed.target.line == "1.2/7,3.2/2")
        let scene: Scene = try Compiler.compile(crossed.level, setting: crossed.target, tier: 0)
        let fan: [AuroraGeodePlaced] = try Self.shapes(scene, crossed.level, .fan, 0)
        let through: AuroraGeodePlaced = try Self.shape(fan, .rod, 2)
        #expect(Self.near(through.low.x, -2.25) && Self.near(through.high.x, 3.53), "from (1, 2) to (7, 2)")
        #expect(Self.near((through.low.z + through.high.z) / 2, 0.5) && fan.count == 7, "3 rods, 3 marks, 1 bead")
        #expect(try Self.shapes(scene, crossed.level, .source, 1).count == 3, "source 1 is complete")
    }

    /// FR-004: a corner bead exactly at a spill, at most three per fan; ag-002's target lights both
    /// facets of its spill.
    @Test func spillsHaveTheirBead() throws {
        Self.expectNone("fan")
        for tier in [0, 3] { #expect(Self.shapes(.bead, tier: tier) == 158 + 212, "beads on tier \(tier)") }
        var most: Int = 0
        for (index, entry) in Fixtures.entries.enumerated() {
            for setting in Fixtures.witnesses[index] {
                for fan in Truth(entry.level, setting).bands {
                    var spills: Int = 0
                    for band in fan where band.facets.count == 2 { spills += 1 }
                    most = max(most, spills)
                }
            }
        }
        #expect(most == 3, "at most \(most) spills in a fan")
        let entry: Entry = try Self.entry("ag-002")
        #expect(entry.target.line == "1.1/0" && entry.level.cuts == [0, 0, 0, 0])
        let scene: Scene = try Compiler.compile(entry.level, setting: entry.target, tier: 0)
        #expect(Fixtures.part(scene, .fan, 0)?.records == "1.1/0|6;0;0+2")
        #expect(Fixtures.part(scene, .aurora, 0)?.records == "6" && Fixtures.part(scene, .aurora, 2)?.records == "4")
        let fan: [AuroraGeodePlaced] = try Self.shapes(scene, entry.level, .fan, 0)
        let bead: AuroraGeodePlaced = try Self.shape(fan, .bead, 2)
        #expect(fan.count == 7 && Self.near((bead.low + bead.high) * 0.5, Vec3(2, 0.65, -2)), "bead on (4, 4)")
        #expect(Self.near(bead.high.y - bead.low.y, 0.14), "bead of radius 0.07")
    }

    /// FR-005: one curtain and crown per lit band, 0.36 outward, none on an unlit facet; one curtain where two sources
    /// send one band to one facet.
    @Test func curtainsFollowTheAurora() throws {
        Self.expectNone("aurora")
        for tier in [0, 3] {
            #expect(Self.shapes(.curtain, tier: tier) == 697 + 816 && Self.shapes(.crown, tier: tier) == 697 + 816)
        }
        var twice: [Int] = [0, 0]
        for entry in Fixtures.entries {
            for (which, setting) in [entry.level.startSetting, entry.target].enumerated() {
                var seen: Set<String> = []
                var again: Bool = false
                for fan in Truth(entry.level, setting).bands {
                    let light: Set<String> = Fixtures.light(fan)
                    if !seen.isDisjoint(with: light) { again = true }
                    seen.formUnion(light)
                }
                if again { twice[which] += 1 }
            }
        }
        #expect(twice == [48, 24], "starts and targets with a doubly lit band: \(twice)")
        // ag-001's target sends all three bands to W (facet 4), whose middle is (−2.5, 0).
        let entry: Entry = try Self.entry("ag-001")
        let scene: Scene = try Compiler.compile(entry.level, setting: entry.target, tier: 0)
        let curtains: [AuroraGeodePlaced] = try Self.shapes(scene, entry.level, .aurora, 4)
        #expect(curtains.count == 6)
        for b in 0..<3 {
            // Along W runs north to south, so lane 0 lies to the north (−z).
            let z: Double = 0.30 * Double(b - 1)
            let curtain: AuroraGeodePlaced = try Self.shape(curtains, .curtain, b)
            #expect(Self.near(curtain.low, Vec3(-2.885, 0.12, z - 0.11)), "curtain \(b) \(curtain.low)")
            #expect(Self.near(curtain.high, Vec3(-2.835, 1.02, z + 0.11)), "curtain \(b) \(curtain.high)")
            let crown: AuroraGeodePlaced = try Self.shape(curtains, .crown, b)
            #expect(Self.near(crown.low.y, 1.035) && Self.near(crown.high.y, 1.065), "crown \(b)")
            #expect(crown.points.count == [72, 18, 24][b], "crown \(b) is glyph \(b)")
        }
    }

    /// FR-005: a ring on 100 targets, a hollow frame on the named badge of 99 starts, a solid diamond over the named
    /// curtain of ag-082's start.
    @Test func verdictFollowsThePhysicalJudge() throws {
        Self.expectNone("verdict")
        for tier in [0, 3] {
            let counts: [Int] = [Self.shapes(.ring, tier: tier), Self.shapes(.frame, tier: tier),
                                 Self.shapes(.diamond, tier: tier)]
            #expect(counts == [100, 99, 1], "tier \(tier): \(counts)")
        }
        var strays: Set<String> = []
        for row in Fixtures.sweep {
            if row.label == "target" { #expect(row.verdict == "solved", "\(row.id)") }
            if row.verdict.hasPrefix("stray") { strays.insert("\(row.id) \(row.label) \(row.verdict)") }
            #expect(row.records.last == row.verdict, "\(row.id) \(row.label): the verdict part's record")
        }
        #expect(strays == ["ag-082 start stray:2.0"], "\(strays)")
        // ag-001's start is dark:4.0: the frame stands on W's badge in lane 0, (−3.2, −0.3).
        let first: Level = try Self.entry("ag-001").level
        let dark: Scene = try Compiler.compile(first, setting: first.startSetting, tier: 0)
        let frame: AuroraGeodePlaced = try Self.shape(try Self.shapes(dark, first, .verdict), .frame, 0)
        #expect(dark.verdict == "dark:4.0" && frame.points.count == 25)
        #expect(Self.near(frame.low, Vec3(-3.44, 0.20, -0.54)) && Self.near(frame.high, Vec3(-2.96, 0.26, -0.06)))
        // ag-082's start is stray:2.0: N of 5 × 6 with cuts 2 and 2 has its middle at (0, −3), lane 0 to the east.
        let lost: Level = try Self.entry("ag-082").level
        let stray: Scene = try Compiler.compile(lost, setting: lost.startSetting, tier: 0)
        let diamond: AuroraGeodePlaced = try Self.shape(try Self.shapes(stray, lost, .verdict), .diamond, 0)
        #expect(Self.near(diamond.low, Vec3(0.14, 1.175, -3.52)), "diamond \(diamond.low)")
        #expect(Self.near(diamond.high, Vec3(0.46, 1.225, -3.20)), "diamond \(diamond.high)")
        #expect(diamond.points.count == 24 && stray.verdict == "stray:2.0")
        // A target's ring lies on the bed: ag-001's radius is 4.3016.
        let target: Scene = try Compiler.compile(first, setting: try Self.entry("ag-001").target, tier: 0)
        let ring: AuroraGeodePlaced = try Self.shape(try Self.shapes(target, first, .verdict), .ring, 0)
        #expect(Self.near(ring.low.y, 0.10) && Self.near(ring.high.y, 0.16) && ring.points.count == 245)
        #expect(String(format: "%.4f", ring.high.x) == "4.2616", "ring \(ring.high.x)")
    }

    /// Q2, FR-007: the shared camera of the snapshot's sphere with yaw 0 and pitch 1.0, at every aspect.
    @Test func cameraIsSteepAndShared() throws {
        #expect(Compiler.cameraYaw == 0 && Compiler.cameraPitch == 1.0)
        let wide: Level = try Fixtures.wide()
        let entry: Entry = try Self.entry("ag-081")
        for scene in [try Compiler.compile(wide, setting: wide.startSetting, tier: 3),
                      try Compiler.compile(entry.level, setting: entry.target, tier: 3)] {
            for aspect in [1.0, 390.0 / 844.0, 844.0 / 390.0, 0.1] {
                var expected: OrbitCamera = SphereFraming.authoredCamera(centre: scene.boundsCentre,
                                                                         radius: scene.boundsRadius, aspect: aspect)
                expected.yaw = 0
                expected.pitch = 1.0
                let camera: OrbitCamera = Compiler.camera(scene, aspect: aspect)
                #expect(camera == expected, "aspect \(aspect)")
                #expect(camera.target == scene.boundsCentre)
                // North is up: the eye stands due south of the centre and above it.
                #expect(Self.near(camera.eye.x, 0) && camera.eye.z > 0 && camera.eye.y > scene.boundsCentre.y)
            }
            #expect(Compiler.camera(scene) == Compiler.camera(scene, aspect: 1), "the default aspect is 1")
        }
    }

    /// FR-007: `lightPoint` is the centre of each source mark and stands 0.30 above each pin; it is total.
    @Test func lightPointsAreTheMarks() throws {
        #expect(Compiler.lightHeight == 0.65)
        var points: Int = 0
        for entry in Fixtures.entries {
            for point in Truth.interior(entry.level) {
                let expected: Vec3 = Model.world(entry.level, Double(point.x), Double(point.y), 0.65)
                #expect(Self.near(Compiler.lightPoint(entry.level, x: point.x, y: point.y), expected))
                points += 1
            }
        }
        #expect(points == 1_813)
        let level: Level = try Self.entry("ag-001").level
        #expect(Self.near(Compiler.lightPoint(level, x: 1, y: 1), Vec3(-1.5, 0.65, 1)))
        #expect(Self.near(Compiler.lightPoint(level, x: -3, y: 99), Vec3(-5.5, 0.65, -97)), "outside is placed too")
        let locked: Level = try Fixtures.locked()
        let scene: Scene = try Compiler.compile(locked, setting: locked.startSetting, tier: 3)
        for (i, source) in scene.sources.enumerated() {
            let shapes: [AuroraGeodePlaced] = try Self.shapes(scene, locked, .source, i)
            let mark: AuroraGeodePlaced = try Self.shape(shapes, i == 0 ? .block : .ball, 0)
            let light: Vec3 = Compiler.lightPoint(locked, x: source.x, y: source.y)
            #expect(Self.near((mark.low + mark.high) * 0.5, light), "source \(i)")
        }
        var lights: [Vec3] = []
        for point in Truth.interior(locked) { lights.append(Compiler.lightPoint(locked, x: point.x, y: point.y)) }
        let pins: [AuroraGeodePlaced] = try Self.shapes(scene, locked, .lattice)
        for pin in pins {
            let above: Vec3 = (pin.low + pin.high) * 0.5 + Vec3(0, 0.30, 0)
            #expect(AuroraGeodeTaker.contains(lights, above), "a light point 0.30 above \(above)")
        }
        #expect(pins.count == 19 && lights.count == 19)
    }

    // MARK: T-R03G2304-011 — bounded geometry on every tier (US2)

    /// SC-002: every scene fits its own tier's row; one draw call and instance per part, at most 22.
    @Test func everySceneFitsItsTier() {
        Self.expectNone("counts")
        var over: [String] = []
        for row in Fixtures.sweep + Fixtures.fixtureScenes {
            let budget: [Int] = Self.budgets[row.tier]
            let fits: Bool = row.vertexCount <= budget[2] && row.drawCalls <= budget[1] && row.drawCalls <= budget[0]
                && row.drawCalls <= 22 && row.drawCalls == row.kinds.count
            if !fits || row.detailRow != row.tier { over.append("\(row.id) \(row.label) \(row.tier)") }
        }
        #expect(over.isEmpty, "\(over.count) step-downs or misfits: \(over.prefix(3))")
    }

    /// SC-002: strictly fewer vertices per row, the same parts and records; on tiers 0 and 3 the same shapes, each in
    /// the model's place (a shape elsewhere is a mismatch of its part's word).
    @Test func rowsShrink() {
        let rows: [Row] = Fixtures.sweep + Fixtures.fixtureScenes
        #expect(rows.count == 820)
        for word in ["panes", "lattice", "target", "source", "fan", "aurora", "verdict"] { Self.expectNone(word) }
        for start in stride(from: 0, to: rows.count - 3, by: 4) {
            for tier in 1...3 {
                let coarse: Row = rows[start + tier]
                let fine: Row = rows[start + tier - 1]
                let name: String = "\(fine.id) \(fine.label) row \(tier)"
                #expect(coarse.tier == tier && coarse.id == fine.id && coarse.label == fine.label, "\(name): order")
                #expect(coarse.vertexCount < fine.vertexCount && coarse.triangleCount < fine.triangleCount, "\(name)")
                #expect(coarse.codes == fine.codes && coarse.recordsText == fine.recordsText, "\(name): records")
            }
            #expect(!rows[start].shapes.isEmpty && rows[start].shapes == rows[start + 3].shapes,
                    "\(rows[start].id) \(rows[start].label): the same shapes on tiers 0 and 3")
        }
    }

    /// The rules bound: 22 closed parts within every tier's budget and `MeshBudget.default`, the panes the largest.
    @Test func rulesBoundFitsEveryTier() throws {
        let vertices: [Int] = [18_981, 13_057, 12_317, 8_089]
        let triangles: [Int] = [26_952, 16_788, 15_448, 8_676]
        let largest: [Int] = [3_040, 1_696, 1_696, 1_377]
        for row in 0...3 {
            let parts: [AuroraGeodeScenePart] = try Compiler.rulesBoundParts(row: row)
            let expected: [(kind: Kind, index: Int, count: Count)] = Model.rulesBound(row: row)
            #expect(parts.count == 22 && expected.count == 22, "row \(row): \(parts.count) parts")
            var total: Count = Count(v: 0, t: 0)
            var most: Int = 0
            for (position, part) in parts.enumerated() where position < expected.count {
                let count: Count = Count(v: part.mesh.positions.count, t: part.mesh.triangleCount)
                let name: String = "row \(row) \(part.kind) \(part.index)"
                total = total + count
                most = max(most, count.v)
                #expect(part.kind == expected[position].kind, "\(name): order")
                #expect(part.index == expected[position].index, "\(name): order")
                #expect(count == expected[position].count, "\(name): \(count)")
                #expect(Model.closureProblem(part.mesh) == nil && part.role == Model.role(part.kind), "\(name)")
                #expect(count.v <= MeshBudget.default.maxVertices && 3 * count.t <= MeshBudget.default.maxIndices)
            }
            #expect(total == Count(v: vertices[row], t: triangles[row]), "row \(row): \(total)")
            #expect(most == largest[row], "row \(row): largest \(most)")
            #expect(total.v <= Self.budgets[row][2] && parts.count <= Self.budgets[row][1], "tier \(row) holds it")
        }
    }

    /// The "Crystal solids" budgets exist for tiers 0 … 3, and the detail table is C6's.
    @Test func budgetsExistForEveryTier() throws {
        #expect(AuroraGeodeSceneDetail.table.count == 4)
        for tier in 0...3 {
            let budget: FamilyBudget = try FamilyBudget.round3(.crystalSolids, tier: tier)
            #expect([budget.maxInstances, budget.maxDrawCalls, budget.maxVertices] == Self.budgets[tier])
            let detail: AuroraGeodeSceneDetail = try #require(AuroraGeodeSceneDetail.table.dropFirst(tier).first)
            let row: [Int] = [detail.bevelSegments, detail.ballSegments, detail.rodSegments, detail.smallSegments]
            #expect(detail.tier == tier && row == [[3, 6, 3, 3], [2, 5, 3, 3], [2, 4, 2, 2], [1, 3, 2, 2]][tier])
        }
        #expect(throws: BatchPlanError.self) { try FamilyBudget.round3(.crystalSolids, tier: 4) }
    }

    /// FR-008: ag-077's target on tier 0 with fewer vertices allowed steps down to the first row that fits, drops
    /// nothing, and is refused past row 3.
    @Test func stepDownSeam() throws {
        let entry: Entry = try Self.entry("ag-077")
        let full: Scene = try Compiler.compile(entry.level, setting: entry.target, tier: 0)
        #expect(full.detailTier == 0 && full.vertexCount == 12_563)
        let limits: [Int] = [9_000, 8_000, 5_000]
        let vertices: [Int] = [8_443, 7_933, 4_997]
        for step in 0..<3 {
            let name: String = "budget \(limits[step])"
            let budget: FamilyBudget = try Self.budget(limits[step])
            let scene: Scene = try Compiler.compile(entry.level, setting: entry.target, tier: 0, budget: budget)
            #expect(scene.tier == 0 && scene.detailTier == step + 1 && scene.vertexCount == vertices[step], "\(name)")
            let coarse: Scene = try Compiler.compile(entry.level, setting: entry.target, tier: step + 1)
            #expect(scene.parts == coarse.parts, "\(name): the meshes of tier \(step + 1)")
            #expect(scene.recordsText == full.recordsText && scene.sources == full.sources
                    && scene.parts.count == full.parts.count, "\(name): nothing is dropped")
            #expect(scene.digest != full.digest && scene.digest != coarse.digest, "\(name): the digest names the row")
            let cache: AuroraGeodeSceneCache = AuroraGeodeSceneCache(level: entry.level)
            #expect(try cache.snapshot(setting: entry.target, tier: 0, budget: budget) == scene, "\(name): cached")
        }
        var refused: SceneError?
        let tiny: FamilyBudget = try Self.budget(4_900)
        do throws(SceneError) {
            _ = try Compiler.compile(entry.level, setting: entry.target, tier: 0, budget: tiny)
        } catch {
            refused = error
        }
        #expect(refused == .budget(tier: 0, vertices: 4_997) && refused?.reasonCode == "r3-g23.scene")
    }

    /// Tier 0's budget with at most `vertices` vertices.
    static func budget(_ vertices: Int) throws -> FamilyBudget {
        try FamilyBudget(family: .crystalSolids, tier: 0, maxInstances: budgets[0][0], maxDrawCalls: budgets[0][1],
                         maxVertices: vertices)
    }

    // MARK: T-R03G2304-013 — well-formed meshes (US3)

    /// SC-003: every part of the 800 focus and the 20 fixture scenes is closed and has the formula's counts.
    @Test func everyPartIsClosed() {
        var parts: [Int] = []
        for rows in [Fixtures.sweep, Fixtures.fixtureScenes] {
            var count: Int = 0
            var open: [String] = []
            for row in rows {
                count += row.closure.count
                for (position, problem) in row.closure.enumerated() {
                    if let problem {
                        open.append("\(row.id) \(row.label) \(row.tier) part \(position): \(problem)")
                    }
                }
            }
            #expect(open.isEmpty, "\(open.count) of \(count): \(open.prefix(3))")
            parts.append(count)
        }
        #expect(parts == [4 * 2_973, 4 * 73], "\(parts) parts")
        Self.expectNone("counts")
    }

    /// US3-2: 24 n vertices and 16 n − 4 triangles for 4 … 8 facets; every facet, the floor and the top keep a face
    /// on their own plane.
    @Test func crystalKeepsEveryFacet() throws {
        var subjects: [(level: Level, facets: Int)] = [
            (try Self.entry("ag-001").level, 4), (try Fixtures.locked(), 5), (try Fixtures.tight(), 5),
            (try Fixtures.fxSmall(), 6), (try Self.entry("ag-041").level, 7), (try Self.entry("ag-042").level, 8),
            (try Fixtures.wide(), 8),
        ]
        var tally: [Int: Int] = [:]
        for entry in Fixtures.entries { tally[Truth.planes(entry.level).count, default: 0] += 1 }
        #expect(tally == [4: 40, 6: 14, 7: 21, 8: 25], "facets over the curriculum: \(tally)")
        subjects.append((try Fixtures.bevels(), 8))
        for subject in subjects {
            let level: Level = subject.level
            let scene: Scene = try Compiler.compile(level, setting: level.startSetting, tier: 0)
            let mesh: Mesh = try #require(Fixtures.part(scene, .crystal, 0)).mesh
            let n: Int = subject.facets
            #expect(mesh.positions.count == 24 * n && mesh.triangleCount == 16 * n - 4, "\(level.id): \(n) facets")
            #expect(Model.closureProblem(mesh) == nil && mesh.normals.count == mesh.positions.count, "\(level.id)")
            let planes: [Truth.Plane] = Truth.planes(level)
            #expect(planes.count == n, "\(level.id)")
            for plane in planes {
                let outward: Vec3 = Model.frame(level, plane.index).outward
                var corners: Int = 0
                for (v, p) in mesh.positions.enumerated() where Self.near(mesh.normals[v], outward) {
                    let x: Double = p.x + Double(level.width) / 2
                    let y: Double = Double(level.height) / 2 - p.z
                    let slack: Double = Double(plane.d) - Double(plane.a) * x - Double(plane.b) * y
                    if Self.near(slack, 0) { corners += 1 }
                }
                #expect(corners == 4, "\(level.id) facet \(plane.index) keeps \(corners) corners")
            }
            for (up, y) in [(1.0, 0.35), (-1.0, 0.10)] {
                var corners: Int = 0
                for (v, p) in mesh.positions.enumerated() where Self.near(mesh.normals[v], Vec3(0, up, 0)) {
                    if Self.near(p.y, y) { corners += 1 }
                }
                #expect(corners == n, "\(level.id) at y \(y): \(corners) corners")
            }
        }
    }

    /// SC-001: "<id> <start|target> <v0>/<t0> … <v3>/<t3>" per scene, hashed.
    @Test func countsDigest() {
        var text: String = ""
        for (index, row) in Fixtures.sweep.enumerated() {
            if index % 4 == 0 { text += "\(row.id) \(row.label)" }
            text += " \(row.vertexCount)/\(row.triangleCount)"
            if index % 4 == 3 { text += "\n" }
        }
        #expect(text.hasPrefix("ag-001 start 3741/5420 2521/3320 2399/3096 1531/1700\n"))
        #expect(Self.sha(text) == "529bc7411aafc42371c3783542496d2be7439ed1d222c5ff4dba88abb12c7013")
    }

    /// FR-002, FR-009: the bounds of the 800 focus scenes, the reach of every shape, and the nine gaps of contract §7
    /// measured on the compiled parts.
    @Test func boundsAndGaps() {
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
        #expect(low == 0 && Self.text(high) == "1.225", "y \(low) … \(high)")
        #expect(Self.text(least) == "3.964" && Self.text(most) == "6.443", "radii \(least) … \(most)")
        let expected: [String] = ["curtain-curtain=0.080", "badge-badge=0.060", "glyph-curtain=0.015",
                                  "mark-rod=0.015", "pip-pip=0.020", "ball-pip=0.060", "rod-ball=0.050",
                                  "frame-badge=0.007", "pane-light=0.070"]
        var texts: [String] = []
        for gap in Model.gaps { texts.append("\(gap.name)=\(Self.text(gap.value))") }
        #expect(texts == expected, "\(texts)")
        var reach: Double = -Double.infinity
        var margin: Double = Double.infinity
        var gaps: [Double] = [Double](repeating: Double.infinity, count: Model.gaps.count + 1)
        var measured: Int = 0
        for row in Fixtures.sweep + Fixtures.fixtureScenes {
            reach = max(reach, row.reach)
            margin = min(margin, row.margin)
            if row.gaps.isEmpty { continue }
            measured += 1
            for i in 0..<gaps.count { gaps[i] = min(gaps[i], row.gaps[i]) }
        }
        #expect(reach <= 0.94 + 1e-9 && Self.text(reach) == "0.940", "reach \(reach)")
        #expect(margin > 0 && Self.text(margin) == "0.615", "margin to the bed's flat sides \(margin)")
        #expect(measured == 420, "\(measured) scenes taken apart")
        for (i, gap) in Model.gaps.enumerated() {
            #expect(gaps[i].isFinite && gaps[i] >= gap.value - 1e-9, "\(gap.name): \(gaps[i]), expected \(gap.value)")
        }
        // Not in the table: a block's bevelled edge is nearer to a diagonal rod than a ball is.
        #expect(gaps[9].isFinite && gaps[9] > 0.04, "block and rod: \(gaps[9])")
    }

    // MARK: T-R03G2304-015 — records and truth (US4)

    /// The 16 records lines of fx-small at `3.1/3,2.1/5`, in full.
    @Test func recordsTextOfFxSmall() throws {
        let small: Level = try Fixtures.fxSmall()
        let scene: Scene = try Compiler.compile(small, setting: Fixtures.fxSmallSolution, tier: 3)
        let expected: [String] = [
            "ground 0 5,4",
            "crystal 0 5,4|0,0,2,2",
            "panes 0 0,2,4,5,6,7",
            "lattice 0 10",
            "target 0 2:3;4:2;5:7;6:4",
            "source 0 3.1",
            "source 1 2.1",
            "fan 0 3.1/3|2;2+4;5",
            "fan 1 2.1/5|5;5;5+6",
            "aurora 2 3",
            "aurora 4 2",
            "aurora 5 7",
            "aurora 6 4",
            "verdict 0 solved",
            "readout c21568769c04683684a0c192c94e73307aa98ca6c618055bf0f24fe2db7227e8",
            "judgement solved",
        ]
        #expect(expected.count == 16 && scene.recordsText == expected.joined(separator: "\n") + "\n")
        #expect(scene.recordsDigest == "cf5aba279fe63f7346699e3b58646201069fe7e7a78f5f2e0af310f692be60a1")
        let start: Scene = try Compiler.compile(small, setting: small.startSetting, tier: 3)
        #expect(start.recordsDigest == "0af5efa5377c94541dcfb2a1295640d103263dc263428eac9e83319bafaa5123")
        #expect(start.recordsText.hasSuffix("judgement dark:4.1\n"))
    }

    /// SC-004: the 200 records texts in catalog order, start before target, hash to the model's digest on every tier.
    /// It reads no pin, so the release row `compile-time` runs it too.
    @Test func recordsDigestOfTheCurriculum() {
        for tier in 0...3 {
            var text: String = ""
            var count: Int = 0
            for row in Fixtures.sweep where row.tier == tier {
                text += row.recordsText
                count += 1
            }
            #expect(count == 200)
            #expect(Self.sha(text) == "d94f22a1c7575aa88d87b70daace86f658c0dee7b9afa0a479b6a14bd74aa45d",
                    "tier \(tier)")
        }
    }

    /// SC-004: every facet, exit, mask, verdict, readout line and judgement is the kernel's and the rules' at the 200
    /// focus settings, and the two agree on all 411 witness settings.
    @Test func readoutIsTheKernels() throws {
        Self.expectNone("records")
        Self.expectNone("kernel")
        var wrong: [String] = []
        for (index, entry) in Fixtures.entries.enumerated() {
            for setting in Fixtures.witnesses[index] {
                let truth: Truth = Truth(entry.level, setting)
                let kernel: AuroraGeodeReadout = AuroraGeodeCrystal.readout(entry.level, setting)
                if kernel.aurora != truth.masks || kernel.judgement.canonicalText != truth.verdict.text
                    || AuroraGeodeCrystal.readoutHash(entry.level, setting) != truth.readout {
                    wrong.append("\(entry.level.id) \(setting.line)")
                }
            }
        }
        #expect(wrong.isEmpty, "\(wrong.count): \(wrong.prefix(3))")
        let small: Level = try Fixtures.fxSmall()
        let start: Scene = try Compiler.compile(small, setting: small.startSetting, tier: 3)
        let solved: Scene = try Compiler.compile(small, setting: Fixtures.fxSmallSolution, tier: 3)
        #expect(start.readout == "8c06f5818a039aed26f67962ec1b307a3c4c7bf38162cdebf48d3fb32a7f2eaf")
        #expect(solved.readout == "c21568769c04683684a0c192c94e73307aa98ca6c618055bf0f24fe2db7227e8")
    }

    /// E8: `r03-g23-cx-spill` compiles; only its judgement line says `impossible`.
    @Test func impossibleLevelStaysPhysical() throws {
        let level: Level = try Fixtures.cxSpill()
        #expect(level.certifiedImpossible)
        let expected: [String] = [
            "ground 0 5,4", "crystal 0 5,4|0,0,2,2", "panes 0 0,2,4,5,6,7", "lattice 0 10", "target 0 5:7",
            "source 0 3.2", "fan 0 3.2/0|7;0+7;0+2", "aurora 0 6", "aurora 2 4", "aurora 7 3", "verdict 0 dark:5.0",
        ]
        for tier in 0...3 {
            let scene: Scene = try Compiler.compile(level, setting: level.startSetting, tier: tier)
            #expect(scene.judgement == "impossible" && scene.verdict == "dark:5.0", "tier \(tier)")
            let lines: [String] = scene.recordsText.split(separator: "\n").map(String.init)
            #expect(Array(lines.prefix(expected.count)) == expected, "tier \(tier): \(lines)")
            #expect(lines.count == expected.count + 2 && lines.last == "judgement impossible", "tier \(tier)")
        }
    }

    /// FR-011: compiling, caching and refusing leave the play and its fingerprint as they were.
    @Test func compilingLeavesThePlayStateUnchanged() throws {
        #expect(Fixtures.entries.count == 100)
        for index in Fixtures.pinnedIndices where index < Fixtures.entries.count {
            let entry: Entry = Fixtures.entries[index]
            var play: AuroraGeodePlay = AuroraGeodePlay(level: entry.level)
            let cache: AuroraGeodeSceneCache = AuroraGeodeSceneCache(level: entry.level)
            for (step, move) in entry.moves.enumerated() {
                let source: String = "s\(move.source)"
                let action: AuroraGeodeAction = move.kind == .turn
                    ? .turn(source: source, aim: move.direction, tick: step)
                    : .step(source: source, direction: move.direction, tick: step)
                _ = try play.apply(action).get()
                let before: AuroraGeodePlay = play
                let fingerprint: String = play.fingerprint
                let scene: Scene = try Compiler.compile(play.level, setting: play.setting, tier: 3)
                let cached: Scene = try cache.snapshot(setting: play.setting, tier: 3)
                #expect(Self.refusal(play.level, play.setting, tier: 4) == .tier(4))
                #expect(scene == cached && scene.setting == before.setting)
                #expect(play == before && play.fingerprint == fingerprint, "\(entry.level.id) step \(step)")
            }
            #expect(play.setting == entry.target, "\(entry.level.id) reaches its target")
        }
    }

    /// FR-001: two entries that differ only in palette and variety give equal scenes.
    @Test func varietyIsNotRead() throws {
        for id in ["ag-001", "ag-041"] {
            let entry: Entry = try Self.entry(id)
            var variety: [String: Double] = [:]
            for (name, value) in entry.variety { variety[name] = value + 0.25 }
            let other: Entry = Entry(index: entry.index, band: entry.band, world: entry.world, tier: entry.tier,
                                     slot: entry.slot, attempt: entry.attempt, authored: entry.authored,
                                     level: entry.level, target: entry.target, moves: entry.moves,
                                     moveCount: entry.moveCount, solutionCount: entry.solutionCount, work: entry.work,
                                     repairs: entry.repairs, contrast: entry.contrast, idea: entry.idea,
                                     note: entry.note, palette: entry.palette + "-other", variety: variety)
            #expect(other != entry && !variety.isEmpty, "\(id): the entries differ")
            let first: Scene = try Compiler.compile(entry.level, setting: entry.target, tier: 0)
            let second: Scene = try Compiler.compile(other.level, setting: other.target, tier: 0)
            #expect(first == second && first.digest == second.digest, "\(id)")
        }
    }

    // MARK: T-R03G2304-016 — cache and replay (US4)

    /// FR-010: the cached scenes equal `compile` on four rows; the level-only parts are built once per row, every
    /// other cached part once per key.
    @Test func cacheEqualsCompileAndCountsPartBuilds() throws {
        var cases: [(level: Level, settings: [Setting], keys: Int)] = []
        let stillKeys: [Int] = [10, 16, 18, 29, 35]
        for (position, index) in Fixtures.pinnedIndices.enumerated() where index < Fixtures.entries.count {
            cases.append((Fixtures.entries[index].level, Fixtures.witnesses[index], stillKeys[position]))
        }
        let wide: Level = try Fixtures.wide()
        cases.append((wide, [wide.startSetting], 15))
        #expect(cases.count == 6)
        let work: [(level: Level, settings: [Setting], keys: Int)] = cases
        let box: AuroraGeodeIndexBox<[String]> = AuroraGeodeIndexBox(count: work.count)
        DispatchQueue.concurrentPerform(iterations: work.count) { (index: Int) in
            box.set(index, Self.cacheLines(work[index].level, work[index].settings, keys: work[index].keys))
        }
        let lines: [String] = box.all().flatMap { $0 }
        #expect(box.all().count == 6 && lines.isEmpty, "\(lines.count): \(lines.prefix(3))")
    }

    /// The differences between one cache and `compile` over `settings`, twice each, on four rows.
    static func cacheLines(_ level: Level, _ settings: [Setting], keys: Int) -> [String] {
        var lines: [String] = []
        let distinct: Int = Model.cacheNeed(level, settings, row: 3).keys
        if distinct != keys { lines.append("\(level.id): \(distinct) keys, expected \(keys)") }
        let cache: AuroraGeodeSceneCache = AuroraGeodeSceneCache(level: level)
        if cache.levelBuilds != 0 || cache.partBuilds != 0 { lines.append("\(level.id): a new cache built") }
        for tier in 0...3 {
            for setting in settings {
                do {
                    let compiled: Scene = try Compiler.compile(level, setting: setting, tier: tier)
                    for _ in 0..<2 {
                        let cached: Scene = try cache.snapshot(setting: setting, tier: tier)
                        if cached != compiled { lines.append("\(level.id) \(setting.line) tier \(tier): not equal") }
                    }
                } catch {
                    lines.append("\(level.id) \(setting.line) tier \(tier): \(error)")
                }
            }
            if cache.levelBuilds != tier + 1 { lines.append("\(level.id) tier \(tier): level \(cache.levelBuilds)") }
            if cache.partBuilds != keys * (tier + 1) {
                lines.append("\(level.id) tier \(tier): \(cache.partBuilds) builds, expected \(keys * (tier + 1))")
            }
        }
        return lines
    }

    /// US1-3, SC-005: 311 edits; an edit changes the moved source's fan, a step its mark too, some aurora parts and
    /// the verdict, never a level-only part, another mark or another fan; the witnesses meet 1,897 keys per row.
    @Test func witnessEditsChangeOnlyTheirParts() {
        var changed: [String: Int] = [:]
        var auroras: [Int] = [0, 0, 0, 0, 0, 0, 0, 0, 0]
        var turns: Int = 0
        var wrong: [String] = []
        for row in Fixtures.stepRows {
            let name: String = "\(row.id) edit \(row.step)"
            if let failure = row.failure { wrong.append("\(name): \(failure)") }
            if !row.unexplained.isEmpty { wrong.append("\(name): equal records, other mesh: \(row.unexplained)") }
            if row.isTurn { turns += 1 }
            var expected: Set<String> = ["fan \(row.source)"]
            if !row.isTurn { expected.insert("source \(row.source)") }
            var seen: Set<String> = []
            for part in row.changed where !part.hasPrefix("aurora ") && part != "verdict 0" { seen.insert(part) }
            if seen != expected { wrong.append("\(name): \(seen.sorted())") }
            for word in ["fan", "source", "aurora", "verdict"] where row.changes(word) {
                changed[word, default: 0] += 1
            }
            auroras[row.auroras] += 1
        }
        #expect(Fixtures.stepRows.count == 311 && turns == 107, "\(turns) turns of \(Fixtures.stepRows.count)")
        #expect(wrong.isEmpty, "\(wrong.count): \(wrong.prefix(3))")
        #expect(changed == ["fan": 311, "source": 204, "aurora": 290, "verdict": 200], "\(changed)")
        #expect(auroras == [21, 109, 82, 41, 31, 15, 11, 1, 0], "aurora parts per edit \(auroras)")
        var keys: Int = 0
        var settings: Int = 0
        var most: (id: String, keys: Int) = ("", 0)
        for walk in Fixtures.cacheWalk {
            #expect(walk.errors.isEmpty && walk.keys == walk.modelKeys && walk.levelBuilds == 1,
                    "\(walk.id): \(walk.keys) builds for \(walk.modelKeys) keys, \(walk.errors.prefix(2))")
            keys += walk.keys
            settings += walk.settings
            if walk.keys > most.keys { most = (walk.id, walk.keys) }
        }
        #expect(Fixtures.cacheWalk.count == 100 && settings == 411 && keys == 1_897, "\(keys) keys")
        #expect(most.id == "ag-081" && most.keys == 35, "\(most)")
    }

    /// With room for 4 parts a repeated scene of 15 keys builds all 15 again and stays equal, with the default room
    /// none; a witness on four rows (140 entries) stays below the default caps.
    @Test func sceneCacheEvictsOldestPastItsCap() throws {
        let wide: Level = try Fixtures.wide()
        let compiled: Scene = try Compiler.compile(wide, setting: wide.startSetting, tier: 3)
        let capped: AuroraGeodeSceneCache = AuroraGeodeSceneCache(level: wide, partCap: 4)
        let roomy: AuroraGeodeSceneCache = AuroraGeodeSceneCache(level: wide)
        var cappedBuilds: [Int] = []
        var roomyBuilds: [Int] = []
        for _ in 0..<2 {
            let a: Scene = try capped.snapshot(setting: wide.startSetting, tier: 3)
            let b: Scene = try roomy.snapshot(setting: wide.startSetting, tier: 3)
            #expect(a == compiled && b == compiled, "the cache equals compile")
            cappedBuilds.append(capped.partBuilds)
            roomyBuilds.append(roomy.partBuilds)
        }
        #expect(cappedBuilds == [15, 30] && roomyBuilds == [15, 15], "\(cappedBuilds) and \(roomyBuilds)")
        #expect(capped.levelBuilds == 1 && roomy.levelBuilds == 1)
        var mostKeys: Int = 0
        var mostBytes: Int = 0
        for walk in Fixtures.cacheWalk {
            mostKeys = max(mostKeys, walk.modelKeys)
            mostBytes = max(mostBytes, walk.bytesOnRow0)
        }
        #expect(4 * mostKeys == 140 && mostBytes == 994_896, "\(mostKeys) keys, \(mostBytes) bytes on row 0")
        #expect(4 * mostKeys <= 256 && 4 * mostBytes < MeshCache.defaultMaxBytes)
    }

    /// US4-3, SC-005: 26 settings (the five still witnesses and fx-small's path) at tier 3, compiled twice, one digest
    /// each; each walk ends on `solved`. The other witnesses are bounded by spec §Replay strategy.
    @Test func replayGivesOneScenePerSetting() throws {
        var cases: [(level: Level, settings: [Setting])] = []
        for index in Fixtures.pinnedIndices where index < Fixtures.entries.count {
            cases.append((Fixtures.entries[index].level, Fixtures.witnesses[index]))
        }
        let small: Level = try Fixtures.fxSmall()
        cases.append((small, Fixtures.walk(small, from: small.startSetting, Fixtures.fxEdits)))
        var counts: [Int] = []
        for item in cases {
            var digests: Set<String> = []
            var last: String = ""
            for setting in item.settings {
                let first: Scene = try Compiler.compile(item.level, setting: setting, tier: 3)
                let second: Scene = try Compiler.compile(item.level, setting: setting, tier: 3)
                #expect(first == second && first.digest == second.digest, "\(item.level.id) \(setting.line)")
                #expect(first.recordsDigest == second.recordsDigest, "\(item.level.id) \(setting.line)")
                digests.insert(first.digest)
                last = first.judgement
            }
            #expect(digests.count == item.settings.count, "\(item.level.id): one digest per setting")
            #expect(last == "solved", "\(item.level.id) ends on \(last)")
            counts.append(item.settings.count)
        }
        #expect(counts == [3, 3, 4, 5, 6, 5], "26 settings: \(counts)")
    }

    // MARK: T-R03G2304-017 — refusals and counterexamples (US4)

    /// FR-012, SC-007: nine refusals with `r3-g23.scene`, on `compile` and on a fresh cache, which builds nothing; the
    /// first failing check wins; the play is unchanged.
    @Test func refusals() throws {
        let small: Level = try Fixtures.fxSmall()
        let locked: Level = try Fixtures.locked()
        let start: Setting = small.startSetting
        let fewer: Setting = Self.setting([(3, 3, 2)])
        let more: Setting = Self.setting([(3, 3, 2), (3, 1, 5), (1, 3, 0)])
        let cases: [(level: Level, setting: Setting, tier: Int, expected: SceneError)] = [
            (small, start, -1, .tier(-1)),
            (small, start, 4, .tier(4)),
            (small, fewer, 0, .setting(reason: "sources")),
            (small, more, 0, .setting(reason: "sources")),
            (small, Self.setting([(3, 3, 2), (3, 1, 8)]), 0, .setting(reason: "aim 1")),
            (small, Self.setting([(3, 3, -1), (3, 1, 5)]), 0, .setting(reason: "aim 0")),
            (small, Self.setting([(5, 3, 2), (3, 1, 5)]), 0, .setting(reason: "point 0")),
            (small, Self.setting([(3, 3, 2), (3, 3, 5)]), 0, .setting(reason: "shared 1")),
            (locked, Self.setting([(5, 1, 6), (4, 3, 5)]), 0, .setting(reason: "locked 0")),
        ]
        #expect(cases.count == 9)
        for item in cases {
            let play: AuroraGeodePlay = AuroraGeodePlay(level: item.level)
            let fingerprint: String = play.fingerprint
            let refused: SceneError? = Self.refusal(item.level, item.setting, tier: item.tier)
            #expect(refused == item.expected, "\(item.expected): \(String(describing: refused))")
            #expect(refused?.reasonCode == "r3-g23.scene")
            let cache: AuroraGeodeSceneCache = AuroraGeodeSceneCache(level: item.level)
            var cached: SceneError?
            do throws(SceneError) {
                _ = try cache.snapshot(setting: item.setting, tier: item.tier)
            } catch {
                cached = error
            }
            #expect(cached == item.expected && cache.levelBuilds == 0 && cache.partBuilds == 0, "\(item.expected)")
            #expect(play.fingerprint == fingerprint, "\(item.expected): the play is unchanged")
        }
        // Tier before the setting; the source count first; aim before point; source 0 before source 1; locked last.
        #expect(Self.refusal(small, fewer, tier: 4) == .tier(4))
        let both: Setting = Self.setting([(5, 3, 8), (3, 1, 5)])
        #expect(Self.refusal(small, both, tier: 0) == .setting(reason: "aim 0"))
        let ordered: Setting = Self.setting([(0, 0, 2), (3, 1, 9)])
        #expect(Self.refusal(small, ordered, tier: 0) == .setting(reason: "point 0"))
        let moved: Setting = Self.setting([(4, 3, 5), (4, 3, 5)])
        #expect(Self.refusal(locked, moved, tier: 0) == .setting(reason: "shared 1"))
        #expect(Self.refusal(small, start, tier: 3) == nil && Self.refusal(locked, locked.startSetting, tier: 0) == nil)
        let others: [SceneError] = [.budget(tier: 0, vertices: 1), .mesh(part: "fan 0", reason: "open")]
        for error in others { #expect(error.reasonCode == "r3-g23.scene") }
    }

    /// The enumerated settings of one level: the start; one source fewer; one more at `1.1/0`; per source the aims
    /// −1 … 8 and every point −1 … W + 1, −1 … H + 1.
    static func population(_ level: Level) -> [Setting] {
        let start: [AuroraGeodeSource] = level.startSetting.sources
        var settings: [Setting] = [Setting(sources: start), Setting(sources: Array(start.dropLast())),
                                   Setting(sources: start + [AuroraGeodeSource(x: 1, y: 1, aim: 0)])]
        for (i, source) in start.enumerated() {
            for aim in -1...8 {
                var sources: [AuroraGeodeSource] = start
                sources[i] = AuroraGeodeSource(x: source.x, y: source.y, aim: aim)
                settings.append(Setting(sources: sources))
            }
            for y in -1...(level.height + 1) {
                for x in -1...(level.width + 1) {
                    var sources: [AuroraGeodeSource] = start
                    sources[i] = AuroraGeodeSource(x: x, y: y, aim: source.aim)
                    settings.append(Setting(sources: sources))
                }
            }
        }
        return settings
    }

    /// FR-012: `boardReason` is nil exactly where `isBoard` holds, and names the first failing check of the rules, on
    /// 2,541 enumerated settings of the ten literal and the five still levels.
    @Test func refusalPopulation() throws {
        var levels: [Level] = try Fixtures.all()
        for index in Fixtures.pinnedIndices where index < Fixtures.entries.count {
            levels.append(Fixtures.entries[index].level)
        }
        #expect(levels.count == 15)
        var tally: [String: Int] = [:]
        var tried: Int = 0
        var wrong: [String] = []
        for level in levels {
            let puzzle: AuroraGeodePuzzle = AuroraGeodePuzzle(level: level)
            for setting in Self.population(level) {
                tried += 1
                let reason: String? = Compiler.boardReason(level, setting)
                if (reason == nil) != puzzle.isBoard(setting) || reason != Truth.boardReason(level, setting) {
                    wrong.append("\(level.id) \(setting.line): \(reason ?? "board")")
                }
                var word: String = "board"
                if let reason { word = String(reason.prefix(while: { $0 != " " })) }
                tally[word, default: 0] += 1
            }
        }
        #expect(wrong.isEmpty, "\(wrong.count): \(wrong.prefix(3))")
        #expect(tried == 2_541, "\(tried) settings")
        #expect(tally == ["board": 759, "sources": 30, "aim": 56, "point": 1_562, "shared": 36, "locked": 98],
                "\(tally)")
    }

    /// SC-007: the three counterexamples of the spec on compiled scenes, and their counts over the witnesses.
    @Test func counterexamples() throws {
        let counts: AuroraGeodeCounterexampleCounts = Fixtures.counterexampleCounts
        #expect(counts == AuroraGeodeCounterexampleCounts(settings: 411, rays: 3_003, spills: 880, halfSteps: 305,
                                                          targetsNeedingBoth: 89, edits: 311, staysLit: 81,
                                                          darkAndStray: 219), "\(counts)")
        // 1: ag-002's target sends band 2 to the corner of E and N; N wants it, so both have their curtain.
        let first: Entry = try Self.entry("ag-002")
        let spill: Scene = try Compiler.compile(first.level, setting: first.target, tier: 0)
        #expect(first.level.targets[2] == 4 && spill.verdict == "solved")
        for k in [0, 2] {
            let shapes: [AuroraGeodePlaced] = try Self.shapes(spill, first.level, .aurora, k)
            #expect(try Self.shape(shapes, .curtain, 2).points.count == 380, "band 2 on facet \(k)")
        }
        // 2: ag-021's second edit turns source 1 away from S; source 0 keeps band 0 there.
        let index: Int = try Self.index("ag-021")
        let level: Level = Fixtures.entries[index].level
        let walk: [Setting] = Fixtures.witnesses[index]
        #expect(walk.map(\.line) == ["2.3/3,2.2/7", "2.3/0,2.2/7", "2.3/0,2.2/4"])
        let before: Scene = try Compiler.compile(level, setting: walk[1], tier: 0)
        let after: Scene = try Compiler.compile(level, setting: walk[2], tier: 0)
        #expect(Fixtures.part(before, .fan, 1)?.records.hasPrefix("2.2/7|6;") == true, "source 1 lit S with band 0")
        #expect(Fixtures.part(after, .fan, 1)?.records == "2.2/4|2+4;4;4+6", "and leaves it")
        #expect(Fixtures.part(after, .fan, 0)?.records == "2.3/0|0+6;0;2")
        for scene in [before, after] {
            let shapes: [AuroraGeodePlaced] = try Self.shapes(scene, level, .aurora, 6)
            #expect(try Self.shape(shapes, .curtain, 0).points.count == 380, "S keeps band 0")
        }
        // 3: ag-001's start is dark:4.0, and its three stray curtains stand on E, N and S.
        let start: Level = try Self.entry("ag-001").level
        let dark: Scene = try Compiler.compile(start, setting: start.startSetting, tier: 0)
        #expect(dark.setting.line == "1.1/0" && dark.verdict == "dark:4.0")
        #expect(Fixtures.part(dark, .aurora, 4) == nil && start.targets == [0, 0, 0, 0, 7, 0, 0, 0])
        for (k, b) in [(0, 1), (2, 2), (6, 0)] {
            let shapes: [AuroraGeodePlaced] = try Self.shapes(dark, start, .aurora, k)
            #expect(shapes.count == 2 && shapes.allSatisfy { $0.piece.lane == b }, "facet \(k) shows band \(b)")
        }
    }

    // MARK: T-R03G2304-018 — the pins and the compile time

    /// SC-005: the five still scenes at tier 0: digest as contract §3 defines it, equal on a second compile, equal to
    /// its pin once recorded. Prints `PROBE scene-digest <id> <hex>`.
    @Test func digestsArePinned() throws {
        for index in Fixtures.pinnedIndices {
            let id: String = String(format: "ag-%03d", index + 1)
            let entry: Entry = try Self.entry(id)
            let scene: Scene = try Compiler.compile(entry.level, setting: entry.target, tier: 0)
            let again: Scene = try Compiler.compile(entry.level, setting: entry.target, tier: 0)
            let digest: String = scene.digest
            print("PROBE scene-digest \(id) \(digest)")
            #expect(scene == again && again.digest == digest, "\(id): a second compile is equal")
            #expect(digest == Self.sceneDigest(scene), "\(id): contract §3's definition")
            let pin: String = Self.pinnedDigests[id] ?? "missing"
            #if DEBUG   // the optimiser changes last bits of sin and cos, so a mesh digest is a debug value
            if pin != "RECORD" { #expect(digest == pin, "\(id): pinned scene digest") }
            #else
            #expect(pin != "missing", "\(id): pinned scene digest")
            #endif
        }
    }

    /// The scene digest written again from contract §3.
    static func sceneDigest(_ scene: Scene) -> String {
        var text: String = "ag-scene 1\n\(scene.tier) \(scene.detailTier)\n"
        for part in scene.parts {
            text += "\(Model.word(part.kind)) \(part.index) \(part.mesh.digest) \(part.records)\n"
        }
        return sha(text + "readout \(scene.readout)\njudgement \(scene.judgement)\n")
    }

    /// SC-008: prints `PROBE compile-ms <ms>` of the largest curriculum scene, ag-077's target on tier 0. The time is
    /// read from the release run and never asserted.
    @Test func probeCompileTimeOfTheLargestLevel() throws {
        let entry: Entry = try Self.entry("ag-077")
        _ = try Compiler.compile(entry.level, setting: entry.target, tier: 0)
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let scene: Scene = try Compiler.compile(entry.level, setting: entry.target, tier: 0)
        let elapsed: Duration = clock.now - started
        let seconds: Double = Double(elapsed.components.seconds) + Double(elapsed.components.attoseconds) / 1e18
        print("PROBE compile-ms \(String(format: "%.3f", seconds * 1_000))")
        #expect(scene.vertexCount == 12_563)
    }
}

// Reasons that cannot fire on valid input (spec §Reasons that cannot fire) and the test that asserts each argument:
//
//  1. `.budget` on tiers 0 … 3                       rulesBoundFitsEveryTier, everySceneFitsItsTier
//  2. the exact solid refuses                        crystalKeepsEveryFacet, everyCurriculumLevelCompiles
//  3. `framed` refuses                               levelPartsShowTheLevel (unit, right-handed facet frames)
//  4. `bevelledBox` refuses                          levelPartsShowTheLevel (the shortest pane, 0.92 long)
//  5. `capsule` or `sphere` refuses                  rodsEndOnTheExitPoints (the shortest ray, 0.7071)
//  6. `beads` refuses                                levelPartsShowTheLevel, sourcesShowPointLockAndNumber
//  7. `glyphShape`, `flatPrism`, `band` refuse       curtainsFollowTheAurora, verdictFollowsThePhysicalJudge
//  8. `merged` over its budget                       rulesBoundFitsEveryTier (the largest part)
//  9. cache eviction during a witness replay         sceneCacheEvictsOldestPastItsCap
