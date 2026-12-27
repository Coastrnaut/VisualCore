// TimeLockLabyrinthSceneTests — feature R03-G20-04 T-R03G2004-015, 018, 020, 022 … 025 (FR-R03G2004-001 … 012;
// SC-R03G2004-001 … 005, 007, 008; spec US1 … US4, edge cases, counterexamples 1 … 3, §Reasons that cannot fire;
// contracts/scene.md §3, §5, §6). 34 host tests and the pin suite. The levels, the row structs, the scene written again
// from the specification and the shared walks are in `TimeLockLabyrinthSceneFixtures.swift`.
//
// Every expected number is the g2004 model's (`.autonomy/private/lead-scripts/g2004`: `run_all.py`, prediction digest
// 60725005…; `derive.py`, derived digest 32a7a4cd…; `probe.py`, the 343 probe lines), never the Swift output.
//
// Replay (spec §Replay strategy): `replayGivesOneDigestPerPatternSet` compiles 26 settings twice at tier 3; the other
// 95 witnesses are bounded by arithmetic: every pattern set comes from the same `TimeLockLabyrinthRun.applied`,
// `compile` is a pure function, and `cacheWalk` compiles every witness setting on four rows (8,604 keys).
//
// The five scene digests follow the RECORD rule: `pinnedDigests` starts as "RECORD"; `digestsArePinned` prints `PROBE
// scene-digest <id> <hex>` and compares only a digest whose pin is written; `TimeLockLabyrinthPinSetTests` fails while
// any pin reads "RECORD". Neither reads a shared walk. No time is asserted.
import Foundation
import Testing
import TimeLockLabyrinthCore
import VisualCoreMath
import VisualCoreScenes
import VisualCoreSimulation
@testable import TimeLockLabyrinthScene

/// One scene of the specification's tables: where it is and what the model says.
struct LabyrinthKnownScene: Sendable {
    /// The curriculum index, or −1 for a fixture.
    let entry: Int
    /// 0 start, 1 target; for a fixture its place in ``TimeLockLabyrinthSceneTests/fixtureRows``.
    let which: Int
    /// The focus tick.
    let tick: Int
    /// The part count.
    let parts: Int
    /// The vertices of rows 0 … 3.
    let vertices: [Int]
    /// The triangles of rows 0 … 3.
    let triangles: [Int]
    /// The first digits of the records digest.
    let records: String
    /// The judgement text.
    let judgement: String
}

/// The scene compiler tests of Time-Lock Labyrinth (see the file header).
@Suite("TimeLockLabyrinthSceneTests")
struct TimeLockLabyrinthSceneTests {
    /// The reason code of every refusal.
    static let reasonCode: String = "r3-g20.scene"

    /// The pinned scene digests at the target patterns and escape ticks, tier 0 (tasks.md §RECORD rule).
    static let pinnedDigests: [String: String] = [
        "tl-001": "3c7e9ace53ffa4e73e612a37f76ee7eaa76d0721f3cf3f59abd492485e1422d2",
        "tl-021": "640fd4ae76fb2f23c4a69bb974409b3ccaa66d25b3f076f614e1700cbb85fc0e",
        "tl-041": "4ea7d503f6375463767d274211109407f03a9e86a82c96b0bedd7c304eb3950b",
        "tl-061": "e76b6e97101eba73ae389c0b8de6b3d19ef7a1daae75c4d98068fd2bbc2fa26a",
        "tl-081": "db7258fbf9b42d72e0e3e8436e6bf8e3e49d31d118507bb920fa37b811f50352",
    ]

    /// The curriculum indices of the pinned levels (the five still levels).
    static let pinnedIndices: [Int] = [0, 20, 40, 60, 80]
    /// The escape ticks of the five still targets.
    static let stillTicks: [Int] = [5, 9, 11, 15, 24]
    /// The cache keys per row of the five still witnesses.
    static let stillKeys: [Int] = [11, 14, 15, 23, 34]
    /// The "Temporal puzzles" budgets of tiers 0 … 3: instances, draw calls, vertices.
    static let budgets: [[Int]] = [[4_096, 48, 196_608], [2_457, 48, 117_964], [1_433, 48, 68_812],
                                   [819, 48, 39_321]]

    /// The scenes of spec §Model predictions.
    static let knownScenes: [LabyrinthKnownScene] = [
        LabyrinthKnownScene(entry: 0, which: 1, tick: 5, parts: 11, vertices: [3_815, 2_769, 2_445, 1_721],
                            triangles: [4_920, 3_204, 2_676, 1_544], records: "24bbd19c", judgement: "escaped:5"),
        LabyrinthKnownScene(entry: 20, which: 1, tick: 9, parts: 13, vertices: [5_542, 3_950, 3_540, 2_440],
                            triangles: [7_068, 4_488, 3_840, 2_140], records: "22bfd8b2", judgement: "escaped:9"),
        LabyrinthKnownScene(entry: 40, which: 1, tick: 11, parts: 13, vertices: [6_005, 4_383, 3_903, 2_783],
                            triangles: [7_536, 4_908, 4_140, 2_408], records: "9509114d", judgement: "escaped:11"),
        LabyrinthKnownScene(entry: 60, which: 1, tick: 15, parts: 17, vertices: [10_104, 7_204, 6_538, 4_522],
                            triangles: [12_800, 8_060, 7_004, 3_872], records: "366c15b3", judgement: "escaped:15"),
        LabyrinthKnownScene(entry: 80, which: 1, tick: 24, parts: 19, vertices: [11_907, 9_103, 8_301, 6_369],
                            triangles: [13_604, 9_104, 7_844, 4_880], records: "c90e78e2", judgement: "escaped:24"),
        LabyrinthKnownScene(entry: 86, which: 1, tick: 27, parts: 21, vertices: [15_438, 11_404, 10_516, 7_748],
                            triangles: [17_912, 11_508, 10_208, 5_996], records: "", judgement: "escaped:27"),
        LabyrinthKnownScene(entry: 9, which: 0, tick: 3, parts: 11, vertices: [2_934, 2_140, 1_888, 1_336],
                            triangles: [3_816, 2_500, 2_076, 1_208], records: "", judgement: "caught:3:0"),
        LabyrinthKnownScene(entry: -1, which: 0, tick: 17, parts: 16, vertices: [9_397, 6_683, 6_311, 4_439],
                            triangles: [11_192, 6_836, 6_332, 3_464], records: "ae69e735", judgement: "stranded"),
        LabyrinthKnownScene(entry: -1, which: 1, tick: 15, parts: 17, vertices: [9_522, 6_886, 6_224, 4_412],
                            triangles: [11_660, 7_448, 6_440, 3_668], records: "7ee528a0", judgement: "escaped:15"),
        LabyrinthKnownScene(entry: -1, which: 2, tick: 3, parts: 11, vertices: [4_021, 3_059, 2_827, 2_155],
                            triangles: [4_772, 3_168, 2_780, 1_720], records: "820271f9", judgement: "impossible"),
        LabyrinthKnownScene(entry: -1, which: 3, tick: 7, parts: 11, vertices: [4_424, 3_348, 2_914, 2_170],
                            triangles: [5_552, 3_788, 3_068, 1_904], records: "49f85451", judgement: "escaped:7"),
        LabyrinthKnownScene(entry: -1, which: 4, tick: 120, parts: 24, vertices: [32_879, 27_117, 26_153, 22_289],
                            triangles: [29_520, 20_844, 19_764, 14_112], records: "20e2859f", judgement: "stranded"),
    ]

    /// The four tier rows of a known scene, or nil.
    static func rows(_ known: LabyrinthKnownScene) -> [LabyrinthSweepRow]? {
        if known.entry >= 0 { return focusRows(known.entry, known.which) }
        return known.which < fixtureRows.count ? fixtureRows[known.which] : nil
    }

    /// Checks that `rows` carry no mismatch of `topics`.
    static func expectNone(_ rows: [LabyrinthSweepRow], _ topics: [LabyrinthTopic]) {
        let lines: [String] = problems(rows, topics)
        #expect(lines.isEmpty, "\(lines.count): \(lines.prefix(3))")
    }

    /// Every row of the three walks of whole scenes: focus, tick and fixture scenes.
    static var everyRow: [LabyrinthSweepRow] {
        var rows: [LabyrinthSweepRow] = sweep + tickSweep
        for four in fixtureRows { rows += four }
        return rows
    }

    /// The curriculum entry at `index`.
    static func entry(_ index: Int) throws -> Entry {
        let all: [Entry] = try loaded.get().entries
        return try #require(index < all.count ? all[index] : nil)
    }

    /// The expected scene of `patterns` at `tick` on `row`.
    static func expected(_ level: Level, _ patterns: LabyrinthPatterns, tick: Int,
                         row: Int) -> LabyrinthExpectedScene {
        LabyrinthExpectedScene(level: level, patterns: patterns, truth: LabyrinthTruth(level, patterns), tick: tick,
                               row: row)
    }

    // MARK: T-R03G2004-015 — every pattern set becomes a scene (US1)

    @Test func fixturesAreR03G2001s() throws {
        let levels: [Level] = [try Fixtures.fxSmall(), try Fixtures.cxSwap(), try Fixtures.cxAfter(),
                               try Fixtures.locked(), try Fixtures.wide(), try Fixtures.cxHold()]
        #expect(Fixtures.fingerprints.count == 6 && levels.count == 6)
        for level in levels {
            #expect(level.fingerprint == Fixtures.fingerprints[level.id], "\(level.id): fingerprint")
        }
        #expect(Self.walk(levels[0], Fixtures.fxPath).last == Fixtures.fxSolution)
        #expect(Run.judge(levels[0], Fixtures.fxSolution).canonicalText == "escaped:15")
        #expect(Run.judge(levels[2], Fixtures.cxAfterSolution).canonicalText == "escaped:7")
    }

    @Test func everyCurriculumLevelCompiles() {
        let rows: [LabyrinthSweepRow] = Self.sweep
        #expect(rows.count == 800, "\(rows.count) scenes")
        Self.expectNone(rows, [.parts, .counts])
        var sums: [Int] = [0, 0, 0, 0]
        var sizes: [Int: Int] = [:]
        var verdicts: Int = 0
        for row in rows {
            sums[row.tier] += row.vertexCount
            guard row.tier == 0 else { continue }
            sizes[row.kinds.count, default: 0] += 1
            if row.kinds.last == .verdict { verdicts += 1 }
        }
        #expect(sums == [1_490_489, 1_086_721, 984_541, 705_261], "row sums \(sums)")
        #expect(sizes == [10: 2, 11: 38, 13: 46, 14: 11, 15: 35, 16: 1, 17: 31, 19: 20, 21: 16], "parts \(sizes)")
        #expect(verdicts == 186, "\(verdicts) verdict parts of 200")
        // Every door before every dial, stated on the kinds themselves.
        for row in rows where row.tier == 0 {
            let lastDoor: Int = row.kinds.lastIndex(of: .door) ?? Int.max
            let firstDial: Int = row.kinds.firstIndex(of: .dial) ?? -1
            #expect(lastDoor < firstDial, "\(row.id) \(row.label)")
        }
        for known in Self.knownScenes {
            guard let four = Self.rows(known) else {
                Issue.record("known scene \(known.entry) \(known.which) is missing")
                continue
            }
            let name: String = "\(four[0].id) \(four[0].label)"
            for tier in 0...3 {
                #expect(four[tier].total == LabyrinthCount(v: known.vertices[tier], t: known.triangles[tier]),
                        "\(name) row \(tier): \(four[tier].total)")
            }
            #expect(four[0].tick == known.tick && four[0].kinds.count == known.parts, "\(name): tick or parts")
            #expect(four[0].judgement == known.judgement, "\(name): \(four[0].judgement)")
            #expect(four[0].recordsDigest.hasPrefix(known.records), "\(name): records \(four[0].recordsDigest)")
        }
    }

    @Test func everyTickCompiles() {
        let rows: [LabyrinthSweepRow] = Self.tickSweep
        #expect(rows.count == 2_930, "\(rows.count) scenes")
        Self.expectNone(rows, LabyrinthTopic.allCases)
        var largest: Int = 0
        var past: Int = 0
        var lengths: Bool = true
        for row in rows {
            largest = max(largest, row.vertexCount)
            // The run continues past the judgement: the path and the sweeps keep H + 1 ticks at every shown tick.
            let parts: [Substring] = row.judgement.split(separator: ":")
            if parts.count > 1, let judged = Int(parts[1]), row.tick > judged { past += 1 }
            let horizon: Int = Int(row.record(.ground).split(separator: ",").last ?? "") ?? -1
            let ticks: Int = row.record(.sweep).split(separator: ",").count
            if ticks != horizon + 1 { lengths = false }
        }
        #expect(largest == 7_761, "largest \(largest)")
        #expect(past > 0 && lengths, "\(past) scenes past the judgement")
    }

    @Test func layoutFollowsTheGrid() throws {
        #expect(Compiler.timeBase == 1.60 && Compiler.tickPitch == 0.25)
        for tick in [0, 1, 30, 120] {
            #expect(abs(Compiler.tickY(tick) - (1.60 + 0.25 * Double(tick))) <= 1e-12, "tick \(tick)")
        }
        let levels: [Level] = [try Self.entry(0).level, try Fixtures.cxAfter(), try Fixtures.wide()]
        for level in levels {
            let scene: LabyrinthExpectedScene = Self.expected(level, level.startPatterns, tick: 0, row: 3)
            for cell in 0..<(level.columns * level.rows) {
                let actual: Vec3 = Compiler.cellCentre(level, cell, y: 0.40)
                let shared: Vec3 = LatticeLayout.cellCentre(
                    GridPoint(x: cell % level.columns, y: cell / level.columns, z: 0),
                    size: GridPoint(x: level.columns, y: level.rows, z: 1), lift: 0.40)
                #expect(actual == shared, "\(level.id) cell \(cell): LatticeLayout")
                #expect(Self.near(actual, scene.centre(cell, y: 0.40)), "\(level.id) cell \(cell): \(actual)")
            }
        }
        // 4 columns, 4 rows: cell 0 is front left at (−1.5, 1.5), cell 15 back right at (1.5, −1.5).
        #expect(Self.near(Compiler.cellCentre(levels[0], 0, y: 0), Vec3(-1.5, 0, 1.5)))
        #expect(Self.near(Compiler.cellCentre(levels[0], 15, y: 0), Vec3(1.5, 0, -1.5)))
        // The bed holds every plan extent; the scene stands on y 0 and ends below 1.70 + 0.25 H.
        Self.expectNone(Self.everyRow, [.bounds])
        for row in Self.everyRow where row.failure == nil {
            let horizon: Double = Double(row.record(.ground).split(separator: ",").last ?? "") ?? -1
            let top: Double = 1.70 + 0.25 * horizon + 1e-9
            #expect(row.bedReach <= 1e-9 && row.lowestY == 0 && row.highestY <= top,
                    "\(row.id) \(row.label) t\(row.tick): \(row.bedReach) \(row.lowestY) \(row.highestY)")
        }
    }

    @Test func routeAndCorridorsFollowTheLevel() throws {
        Self.expectNone(Self.everyRow, [.levelOnly])
        // tl-001's own numbers: route 0 … 3 along the front row, a diamond entry, the exit ring, one rail on column 3.
        let level: Level = try Self.entry(0).level
        let snapshot: Snapshot = try Compiler.compile(level, patterns: level.startPatterns, tick: 0, tier: 0)
        let route: LabyrinthScenePart = try #require(Self.part(snapshot, .route))
        let corridors: LabyrinthScenePart = try #require(Self.part(snapshot, .corridors))
        let ground: LabyrinthScenePart = try #require(Self.part(snapshot, .ground))
        #expect(route.records == "0,1,2,3" && corridors.records == "7,1,1" && ground.records == "4,4,6")
        let bed: (lo: Vec3, hi: Vec3) = LabyrinthMeshCheck.box(ground.mesh)
        #expect(Self.near(bed.lo, Vec3(-2.4, 0, -2.4)) && Self.near(bed.hi, Vec3(2.4, 0.10, 2.4)), "\(bed)")
        // The diamond's west tip, the exit ring's east side and top.
        let tiles: (lo: Vec3, hi: Vec3) = LabyrinthMeshCheck.box(route.mesh)
        #expect(abs(tiles.lo.x - (-1.5 - 0.36)) <= 1e-9 && abs(tiles.hi.x - (1.5 + 0.48)) <= 1e-9, "\(tiles)")
        #expect(abs(tiles.lo.y - 0.10) <= 1e-9 && abs(tiles.hi.y - 0.16) <= 1e-9, "\(tiles)")
        // Cell 7 is column 3, row 1: the rail runs 0.60 + 2 along z about z 0.5; the badge ends at y 0.16.
        let rail: (lo: Vec3, hi: Vec3) = LabyrinthMeshCheck.box(corridors.mesh)
        #expect(abs(rail.lo.z - (0.5 - 1.3)) <= 1e-9 && abs(rail.hi.z - (0.5 + 1.3)) <= 1e-9, "\(rail)")
        #expect(abs(rail.lo.y - 0.10) <= 1e-9 && abs(rail.hi.y - 0.16) <= 1e-9, "\(rail)")
        // The bed's, prisms' and outlines' refusals cannot fire (§Reasons that cannot fire): sides ≥ 2 on every level.
        for entry in Self.entries { #expect(min(entry.level.columns, entry.level.rows) >= 2) }
    }

    @Test func doorsFollowTheShownSlot() throws {
        Self.expectNone(Self.everyRow, [.door])
        // fx-small's solution: gate 0 is open in slot 3 only, gate 1 in slot 0, gate 2 in slot 2.
        let level: Level = try Fixtures.fxSmall()
        let openSlots: [Int] = [3, 0, 2]
        for tick in 0...level.horizon {
            let snapshot: Snapshot = try Compiler.compile(level, patterns: Fixtures.fxSolution, tick: tick, tier: 3)
            for gate in 0..<3 {
                let door: LabyrinthScenePart = try #require(Self.part(snapshot, .door, gate))
                let open: Bool = tick % 4 == openSlots[gate]
                #expect(door.mesh.positions.count == (open ? 3 : 4) * 92, "tick \(tick) door \(gate)")
                #expect(door.records.hasSuffix(open ? ",1" : ",0"), "tick \(tick) door \(gate): \(door.records)")
            }
        }
        // Gate 0 stands on cell 7 after a step along x: posts and lintel span z, ±0.42; gate 2 of wide after a step
        // along z: they span x.
        let across: (lo: Vec3, hi: Vec3) = LabyrinthMeshCheck.box(try #require(
            Self.part(try Compiler.compile(level, patterns: level.startPatterns, tick: 0, tier: 3), .door, 0)).mesh)
        #expect(abs(across.hi.z - across.lo.z - 0.84) <= 1e-9 && abs(across.hi.x - across.lo.x - 0.12) <= 1e-9)
        #expect(abs(across.lo.y - 0.10) <= 1e-9 && abs(across.hi.y - 1.00) <= 1e-9, "\(across)")
        let wide: Level = try Fixtures.wide()
        let along: (lo: Vec3, hi: Vec3) = LabyrinthMeshCheck.box(try #require(
            Self.part(try Compiler.compile(wide, patterns: wide.startPatterns, tick: 0, tier: 3), .door, 2)).mesh)
        #expect(abs(along.hi.x - along.lo.x - 0.84) <= 1e-9 && abs(along.hi.z - along.lo.z - 0.12) <= 1e-9)
    }

    @Test func dialsFollowThePatterns() throws {
        Self.expectNone(Self.everyRow, [.dial])
        let level: Level = try Fixtures.locked()
        for tier in 0...3 {
            let snapshot: Snapshot = try Compiler.compile(level, patterns: level.startPatterns, tick: 0, tier: tier)
            let scene: LabyrinthExpectedScene = Self.expected(level, level.startPatterns, tick: 0, row: tier)
            for gate in 0..<3 {
                let dial: LabyrinthScenePart = try #require(Self.part(snapshot, .dial, gate))
                let shape: UInt64 = LabyrinthMeshCheck.shape(try scene.mesh(.dial, gate))
                #expect(LabyrinthMeshCheck.shape(dial.mesh) == shape, "tier \(tier) dial \(gate)")
                #expect(dial.records == (gate == 1 ? "011l" : "000"), "dial \(gate): \(dial.records)")
                // Sectors end at 1.08 closed and 1.20 open; the hubs at 1.22 (sphere) and 1.20 (locked cube).
                let top: Double = LabyrinthMeshCheck.box(dial.mesh).hi.y
                #expect(abs(top - (gate == 1 ? 1.20 : 1.22)) <= 1e-9, "tier \(tier) dial \(gate) top \(top)")
            }
        }
        for entry in Self.entries { #expect(entry.level.loop >= 2) }
    }

    @Test func pathFollowsTheRun() throws {
        Self.expectNone(Self.everyRow, [.path])
        // Boxes exactly where the traveler waited, counted from the vertices at row 0 (box 24, sphere 37).
        for index in 0..<Self.entries.count {
            for which in 0...1 {
                guard let row = Self.focusRows(index, which)?[0], row.failure == nil else { continue }
                let level: Level = Self.entries[index].level
                let patterns: LabyrinthPatterns = which == 0 ? level.startPatterns : Self.entries[index].target
                var boxes: Int = 0
                for shown in Run.readout(level, patterns).ticks where shown.waited { boxes += 1 }
                let vertices: Int = boxes * 24 + (level.horizon + 1 - boxes) * 37
                #expect(row.count(.path)?.v == vertices, "\(row.id) \(row.label): \(boxes) waits")
            }
        }
        let first: LabyrinthSweepRow = try #require(Self.focusRows(0, 1)?[0])
        #expect(first.record(.path) == "0,1,2,2,2,3,3|001100")
    }

    @Test func pathUsesTheSharedStack() throws {
        for (position, index) in Self.pinnedIndices.enumerated() {
            let entry: Entry = try Self.entry(index)
            for row in [0, 3] {
                let tick: Int = Self.stillTicks[position]
                let snapshot: Snapshot = try Compiler.compile(entry.level, patterns: entry.target, tick: tick,
                                                              tier: row)
                let path: LabyrinthScenePart = try #require(Self.part(snapshot, .path))
                var centres: [Vec3] = []
                var shapes: [BeadShape] = []
                for shown in Run.readout(entry.level, entry.target).ticks {
                    centres.append(Compiler.cellCentre(entry.level, shown.cells[0], y: Compiler.tickY(shown.tick)))
                    let detail: LabyrinthSceneDetail = LabyrinthSceneDetail.table[row]
                    shapes.append(shown.waited ? .cube(edge: 0.16, bevel: 0, segments: detail.bevelSegments)
                                    : .sphere(radius: 0.10, segments: detail.echoSegments))
                }
                let shared: Mesh = try Mesh.beads(at: centres, shapes: shapes)
                #expect(path.mesh.digest == shared.digest, "\(entry.level.id) row \(row): the path is Mesh.beads")
            }
        }
    }

    @Test func sweepsFollowTheSentinels() throws {
        Self.expectNone(Self.everyRow, [.sweep])
        let wide: Level = try Fixtures.wide()
        let snapshot: Snapshot = try Compiler.compile(wide, patterns: wide.startPatterns, tick: 0, tier: 3)
        for (sentinel, points) in [12, 3, 4].enumerated() {
            let sweep: LabyrinthScenePart = try #require(Self.part(snapshot, .sweep, sentinel))
            #expect(sweep.mesh.positions.count == 121 * 6 * points, "sweep \(sentinel): 121 glyph-\(sentinel) prisms")
            let box: (lo: Vec3, hi: Vec3) = LabyrinthMeshCheck.box(sweep.mesh)
            #expect(abs(box.lo.y - 1.575) <= 1e-9 && abs(box.hi.y - 31.625) <= 1e-9, "sweep \(sentinel): \(box)")
        }
    }

    @Test func bodiesStandAtTheTick() throws {
        Self.expectNone(Self.everyRow, [.body])
        // tl-001's start: the traveler walks 0, 1, 2, 3; sentinel 0 shuttles 3, 7, 11, 7, 3, 7, 11.
        let level: Level = try Self.entry(0).level
        let sentinelCells: [Int] = [3, 7, 11, 7, 3, 7, 11]
        for tick in 0...level.horizon {
            let snapshot: Snapshot = try Compiler.compile(level, patterns: level.startPatterns, tick: tick, tier: 0)
            let traveler: LabyrinthScenePart = try #require(Self.part(snapshot, .traveler))
            let sentinel: LabyrinthScenePart = try #require(Self.part(snapshot, .sentinel))
            let ball: (lo: Vec3, hi: Vec3) = LabyrinthMeshCheck.box(traveler.mesh)
            let cube: (lo: Vec3, hi: Vec3) = LabyrinthMeshCheck.box(sentinel.mesh)
            let place: Vec3 = Compiler.cellCentre(level, min(tick, 3), y: 0.40)
            #expect(Self.near((ball.lo + ball.hi) * 0.5, place), "tick \(tick): traveler \(ball)")
            #expect(abs(ball.hi.y - ball.lo.y - 0.48) <= 1e-9)
            let cell: Vec3 = Compiler.cellCentre(level, sentinelCells[tick], y: 0.38)
            #expect(Self.near((cube.lo + cube.hi) * 0.5, cell), "tick \(tick): sentinel \(cube)")
            #expect(abs(cube.lo.y - 0.16) <= 1e-9 && abs(cube.hi.y - 0.60) <= 1e-9, "tick \(tick): \(cube)")
            #expect(traveler.records.hasSuffix("e") == (tick >= 3), "tick \(tick): \(traveler.records)")
        }
    }

    @Test func cursorMarksTheTick() throws {
        Self.expectNone(Self.everyRow, [.cursor])
        let level: Level = try Fixtures.fxSmall()
        for tick in [0, 1, 2, 3, 17] {
            let snapshot: Snapshot = try Compiler.compile(level, patterns: level.startPatterns, tick: tick, tier: 0)
            let cursor: LabyrinthScenePart = try #require(Self.part(snapshot, .cursor))
            #expect(cursor.records == "\(tick),\(tick % 4)")
            let box: (lo: Vec3, hi: Vec3) = LabyrinthMeshCheck.box(cursor.mesh)
            #expect(abs(box.hi.y - (1.60 + 0.25 * Double(tick) + 0.03)) <= 1e-9, "tick \(tick): \(box)")
            #expect(abs(box.lo.x + 3.33) <= 1e-9 && abs(box.hi.x - 3.33) <= 1e-9, "tick \(tick): \(box)")
            // The mesh is the capsule and one sphere at `SpokeLayout.point` per gate.
            let y: Double = Compiler.tickY(tick)
            var meshes: [Mesh] = [try Mesh.capsule(from: Vec3(-3.3, y, 3.3), to: Vec3(3.3, y, 3.3), radius: 0.03,
                                                   segments: 3)]
            for gate in 0..<3 {
                let door: Vec3 = Compiler.cellCentre(level, level.route[level.gateIndices[gate]], y: 0)
                let point: Vec3 = SpokeLayout.point(around: door, radius: 0.50, spoke: tick % 4, of: 4, y: 1.10)
                meshes.append(try Mesh.sphere(centre: point, radius: 0.05, segments: 3))
            }
            let shape: UInt64 = LabyrinthMeshCheck.shape(try Mesh.merged(meshes))
            #expect(LabyrinthMeshCheck.shape(cursor.mesh) == shape, "tick \(tick): capsule and pointers")
        }
    }

    @Test func verdictFollowsThePhysicalJudge() throws {
        Self.expectNone(Self.everyRow, [.verdict])
        var rings: Int = 0
        var frames: Int = 0
        var none: Int = 0
        for index in 0..<Self.entries.count {
            for which in 0...1 {
                guard let row = Self.focusRows(index, which)?[0] else { continue }
                let count: LabyrinthCount? = row.count(.verdict)
                if row.judgement.hasPrefix("escaped") {
                    rings += 1
                    #expect(count?.v == (Self.entries[index].level.hold + 1) * 125, "\(row.id) \(row.label)")
                } else if row.judgement.hasPrefix("caught") {
                    frames += 1
                    #expect(count == LabyrinthCount(v: 25, t: 32), "\(row.id) \(row.label)")
                } else {
                    none += 1
                    #expect(count == nil && row.verdict == nil, "\(row.id) \(row.label)")
                }
            }
        }
        #expect(rings == 100 && frames == 86 && none == 14, "\(rings) escapes, \(frames) contacts, \(none) stranded")
        // cx-after escapes at 7 with hold 2: three rings over the exit, y 3.32 … 3.88; the later contact draws nothing.
        let level: Level = try Fixtures.cxAfter()
        let snapshot: Snapshot = try Compiler.compile(level, patterns: Fixtures.cxAfterSolution, tick: 10, tier: 0)
        let verdict: LabyrinthScenePart = try #require(Self.part(snapshot, .verdict))
        let box: (lo: Vec3, hi: Vec3) = LabyrinthMeshCheck.box(verdict.mesh)
        #expect(verdict.records == "escaped:7+2" && verdict.mesh.positions.count == 3 * 125)
        #expect(abs(box.lo.y - 3.32) <= 1e-9 && abs(box.hi.y - 3.88) <= 1e-9, "\(box)")
        // cx-swap is certified impossible, yet its verdict part stays physical.
        let swap: Level = try Fixtures.cxSwap()
        let caught: Snapshot = try Compiler.compile(swap, patterns: swap.startPatterns, tick: 3, tier: 0)
        #expect(caught.verdict == "caught:3:0s@3,2" && caught.judgement == "impossible")
        // cx-hold is certified impossible as well; its start `00` is stranded, so there is no verdict part.
        let hold: Level = try Fixtures.cxHold()
        let stranded: Snapshot = try Compiler.compile(hold, patterns: hold.startPatterns, tick: 8, tier: 0)
        #expect(stranded.judgement == "impossible" && Self.part(stranded, .verdict) == nil)
        let truth: LabyrinthExpectedScene = Self.expected(hold, hold.startPatterns, tick: 8, row: 0)
        #expect(!stranded.parts.isEmpty)
        for part in stranded.parts {
            #expect(part.records == truth.record(part.kind, part.index), "\(hold.id) \(part.kind) \(part.index)")
        }
    }

    @Test func focusTickFollowsTheJudge() throws {
        var lines: [String] = []
        for (index, walk) in Self.witnesses.enumerated() {
            let level: Level = Self.entries[index].level
            for patterns in walk {
                let expected: Int = LabyrinthTruth(level, patterns).focus
                let actual: Int = Compiler.focusTick(level, patterns)
                if actual != expected { lines.append("\(level.id) \(patterns.line): \(actual), expected \(expected)") }
            }
        }
        #expect(lines.isEmpty, "\(lines.prefix(3))")
        let small: Level = try Fixtures.fxSmall()
        let swap: Level = try Fixtures.cxSwap()
        #expect(Compiler.focusTick(small, small.startPatterns) == 17, "stranded: the horizon")
        #expect(Compiler.focusTick(small, Fixtures.fxSolution) == 15, "escaped: the arrival")
        #expect(Compiler.focusTick(swap, swap.startPatterns) == 3, "caught, on an impossible level: the contact")
    }

    @Test func oneToggleChangesOnlyItsGate() throws {
        // Every toggle of fx-small's start at three ticks; every witness toggle of the still levels at the escape tick.
        var cases: [(level: Level, from: LabyrinthPatterns, toggle: LabyrinthToggle, tick: Int)] = []
        let small: Level = try Fixtures.fxSmall()
        for toggle in Run.moves(small, small.startPatterns) {
            for tick in [0, 3, 17] { cases.append((small, small.startPatterns, toggle, tick)) }
        }
        for (position, index) in Self.pinnedIndices.enumerated() {
            let entry: Entry = try Self.entry(index)
            for (step, toggle) in entry.moves.enumerated() {
                cases.append((entry.level, Self.witnesses[index][step], toggle, Self.stillTicks[position]))
            }
        }
        #expect(cases.count == 12 * 3 + 17)
        for item in cases {
            let next: LabyrinthPatterns = try #require(Run.applied(item.level, item.from, item.toggle))
            let a: Snapshot = try Compiler.compile(item.level, patterns: item.from, tick: item.tick, tier: 3)
            let b: Snapshot = try Compiler.compile(item.level, patterns: next, tick: item.tick, tier: 3)
            let gate: Int = item.toggle.gate
            let allowed: [String] = ["door \(gate)", "dial \(gate)", "path 0", "traveler 0", "verdict 0"]
            let changed: [String] = Self.changedParts(a, b)
            let name: String = "\(item.level.id) gate \(gate) slot \(item.toggle.slot) tick \(item.tick)"
            for part in changed { #expect(allowed.contains(part), "\(name): \(part) changed") }
            #expect(changed.contains("dial \(gate)") && a.recordsText != b.recordsText, "\(name): the dial changes")
            let shown: Bool = item.toggle.slot == item.tick % item.level.loop
            #expect(changed.contains("door \(gate)") == shown, "\(name): the door changes with its shown slot")
        }
    }

    // MARK: T-R03G2004-018 — bounded geometry on every tier (US2)

    @Test func everySceneFitsItsTier() throws {
        let table: [LabyrinthSceneDetail] = LabyrinthSceneDetail.table
        #expect(table.count == 4)
        for (index, detail) in table.enumerated() where index < 4 {
            let values: [Int] = [detail.bevelSegments, detail.sphereSegments, detail.capsuleSegments,
                                 detail.ringSegments, detail.arcSteps, detail.echoSegments]
            #expect(detail.tier == index && values == LabyrinthExpectedScene.detailRows[index], "detail row \(index)")
        }
        let rows: [LabyrinthSweepRow] = Self.sweep
        #expect(rows.count == 800)
        for row in rows {
            let budget: [Int] = Self.budgets[row.tier]
            #expect(row.detailRow == row.tier, "\(row.id) \(row.label) tier \(row.tier) steps to \(row.detailRow)")
            #expect(row.vertexCount <= budget[2] && row.drawCalls <= min(budget[0], budget[1], 25),
                    "\(row.id) \(row.label) tier \(row.tier): \(row.vertexCount) / \(row.drawCalls)")
        }
        // Each row has strictly fewer vertices than the one before, with the same parts and records.
        var first: Int = 0
        while first + 3 < rows.count {
            for tier in 1...3 {
                let finer: LabyrinthSweepRow = rows[first + tier - 1]
                let coarser: LabyrinthSweepRow = rows[first + tier]
                let same: Bool = coarser.kinds == finer.kinds && coarser.indices == finer.indices
                    && coarser.recordsText == finer.recordsText
                #expect(coarser.vertexCount < finer.vertexCount && same, "\(coarser.id) \(coarser.label) tier \(tier)")
            }
            first += 4
        }
    }

    /// Tier 0's budget with `vertices` vertices.
    static func budget(_ vertices: Int) throws -> FamilyBudget {
        try FamilyBudget(family: .temporalPuzzles, tier: 0, maxInstances: 4_096, maxDrawCalls: 48,
                         maxVertices: vertices)
    }

    @Test func overBudgetStepsDown() throws {
        let entry: Entry = try Self.entry(86)
        #expect(entry.level.id == "tl-087")
        let full: Snapshot = try Compiler.compile(entry.level, patterns: entry.target, tick: 27, tier: 0)
        let stepped: Snapshot = try Compiler.compile(entry.level, patterns: entry.target, tick: 27, tier: 0,
                                                     budget: try Self.budget(11_000))
        let coarse: Snapshot = try Compiler.compile(entry.level, patterns: entry.target, tick: 27, tier: 2)
        #expect(full.detailTier == 0 && full.vertexCount == 15_438)
        #expect(stepped.tier == 0 && stepped.detailTier == 2 && stepped.vertexCount == 10_516,
                "row \(stepped.detailTier), \(stepped.vertexCount) vertices")
        #expect(stepped.parts == coarse.parts, "row 2 gives tier 2's parts, none dropped")
        #expect(stepped.recordsText == full.recordsText && stepped.parts.count == 21)
        #expect(stepped.digest != full.digest && stepped.digest != coarse.digest, "the digest names tier and row")
        let cache: LabyrinthSceneCache = LabyrinthSceneCache(level: entry.level)
        let cached: Snapshot = try cache.snapshot(patterns: entry.target, tick: 27, tier: 0,
                                                  budget: try Self.budget(11_000))
        #expect(cached == stepped, "the cache steps alike")
    }

    @Test func tooSmallBudgetIsRefused() throws {
        let entry: Entry = try Self.entry(86)
        let tiny: FamilyBudget = try Self.budget(7_000)
        var refusal: SceneError?
        do throws(SceneError) {
            _ = try Compiler.compile(entry.level, patterns: entry.target, tick: 27, tier: 0, budget: tiny)
        } catch {
            refusal = error
        }
        #expect(refusal == .budget(tier: 0, vertices: 7_748), "\(String(describing: refusal))")
        #expect(refusal?.reasonCode == Self.reasonCode)
    }

    @Test func rulesBoundFitsEveryTier() throws {
        let vertices: [Int] = [37_003, 30_191, 27_604, 23_000]
        let triangles: [Int] = [39_168, 28_716, 21_780, 14_944]
        var order: [String] = ["ground 0", "route 0", "corridors 0"]
        for kind in ["door", "dial"] { for k in 0..<6 { order.append("\(kind) \(k)") } }
        order += ["path 0", "sweep 0", "sweep 1", "sweep 2", "traveler 0", "sentinel 0", "sentinel 1", "sentinel 2",
                  "cursor 0", "verdict 0"]
        for row in 0...3 {
            var keys: [String] = []
            var sum: LabyrinthCount = LabyrinthCount(v: 0, t: 0)
            var largest: (v: Int, i: Int) = (0, 0)
            for part in try Compiler.rulesBoundParts(row: row) {
                let name: String = "\(part.kind.rawValue) \(part.index)"
                keys.append(name)
                sum = sum + LabyrinthCount(v: part.mesh.positions.count, t: part.mesh.triangleCount)
                let size: (v: Int, i: Int) = (part.mesh.positions.count, part.mesh.indices.count)
                if size.v > largest.v { largest = size }
                let problem: String? = LabyrinthMeshCheck.closureProblem(part.mesh)
                #expect(problem == nil, "row \(row) \(name): \(problem ?? "")")
                #expect(part.role == LabyrinthInspection.role(part.kind))
            }
            #expect(keys == order, "row \(row): \(keys)")
            #expect(sum == LabyrinthCount(v: vertices[row], t: triangles[row]), "row \(row): \(sum)")
            #expect(largest.v == 8_712 && largest.i == 15_972, "row \(row): largest part \(largest)")
            #expect(sum.v <= Self.budgets[row][2])
        }
        #expect(vertices[0] < Self.budgets[3][2], "row 0 of the rules bound fits tier 3: no legal scene steps down")
        #expect(8_712 < MeshBudget.default.maxVertices && 15_972 < MeshBudget.default.maxIndices,
                "Mesh.merged's budget cannot fire")
        // The level-only parts at row 0 are at most 4,229 / 2,468 over the curriculum (tl-098), sweeps included.
        var most: LabyrinthCount = LabyrinthCount(v: 0, t: 0)
        var name: String = ""
        for row in Self.sweep where row.tier == 0 {
            var sum: LabyrinthCount = LabyrinthCount(v: 0, t: 0)
            for (position, kind) in row.kinds.enumerated()
            where kind == .ground || kind == .route || kind == .corridors || kind == .sweep {
                sum = sum + row.counts[position]
            }
            if sum.v > most.v {
                most = sum
                name = row.id
            }
        }
        #expect(most == LabyrinthCount(v: 4_229, t: 2_468) && name == "tl-098", "\(name) \(most)")
    }

    @Test func budgetsExistForEveryTier() throws {
        for tier in 0...3 {
            let budget: FamilyBudget = try FamilyBudget.round3(.temporalPuzzles, tier: tier)
            let numbers: [Int] = [budget.maxInstances, budget.maxDrawCalls, budget.maxVertices]
            #expect(numbers == Self.budgets[tier], "tier \(tier): \(numbers)")
        }
        // Beyond tier 3 there is no budget, but the tier check comes first.
        #expect(throws: BatchPlanError.self) { _ = try FamilyBudget.round3(.temporalPuzzles, tier: 4) }
        let entry: Entry = try Self.entry(0)
        #expect(Self.refusal(entry.level, entry.target, tick: 5, tier: 4) == .tier(4))
    }

    // MARK: T-R03G2004-020 — well-formed meshes (US3)

    @Test func everyPartIsClosed() {
        let rows: [LabyrinthSweepRow] = Self.sweep + Self.tickSweep
        #expect(rows.count == 3_730)
        Self.expectNone(rows, [.closure, .counts])
        #expect(Self.sha(Self.countsText()) == "22d827fb2776a10fd029c511727dafd6ac8a42753fe24f3e3f52876ffedbce5c",
                "the counts of the 200 focus scenes on four rows")
    }

    @Test func edgeLevelsAreClosed() throws {
        let first: Entry = try Self.entry(0)
        let swap: Entry = try Self.entry(62)
        let largest: Entry = try Self.entry(86)
        let least: Entry = try Self.entry(9)
        let wide: Level = try Fixtures.wide()
        let cases: [(level: Level, patterns: LabyrinthPatterns, tick: Int)] = [
            (first.level, first.target, 5), (swap.level, swap.level.startPatterns, 5), (wide, wide.startPatterns, 120),
            (largest.level, largest.target, 27), (least.level, least.level.startPatterns, 3),
        ]
        var totals: [[LabyrinthCount]] = []
        for item in cases {
            let rows: [LabyrinthSweepRow] = Self.fourRows(item.level, item.patterns, label: "edge",
                                                          shapeRows: [0, 1, 2, 3], memo: LabyrinthMeshMemo())
            Self.expectNone(rows, LabyrinthTopic.allCases)
            var four: [LabyrinthCount] = []
            for row in rows {
                #expect(row.tick == item.tick, "\(row.id): focus tick \(row.tick)")
                four.append(row.total)
            }
            totals.append(four)
            // Edges = 3 T ÷ 2, counted on the welded positions of every part at row 3.
            let snapshot: Snapshot = try Compiler.compile(item.level, patterns: item.patterns, tick: item.tick, tier: 3)
            for part in snapshot.parts {
                #expect(2 * LabyrinthMeshCheck.weldedEdges(part.mesh) == 3 * part.mesh.triangleCount,
                        "\(item.level.id) \(part.kind) \(part.index)")
            }
        }
        // The model's counts (tl-063's start has no table row: the formulas above are its check).
        for (position, known) in [(0, 0), (2, 11), (3, 5), (4, 6)] {
            for tier in 0...3 {
                let scene: LabyrinthKnownScene = Self.knownScenes[known]
                let expected: LabyrinthCount = LabyrinthCount(v: scene.vertices[tier], t: scene.triangles[tier])
                #expect(totals[position][tier] == expected, "case \(position) row \(tier): \(totals[position][tier])")
            }
        }
    }

    // MARK: T-R03G2004-022 — records and truth (US4)

    @Test func recordsEqualTheRun() throws {
        Self.expectNone(Self.everyRow, [.records])
        let small: String = """
            ground 0 6,6,17
            route 0 6,7,8,9,10,16,22,28,29
            corridors 0 15,1,2;23,1,1
            door 0 1,7,1
            door 1 3,9,0
            door 2 4,10,0
            dial 0 0001
            dial 1 1000
            dial 2 0010
            path 0 0,0,0,0,1,2,2,2,2,3,3,4,5,6,7,8,8,8|11100111010000000
            sweep 0 9,15,21,27,21,15,9,3,9,15,21,27,21,15,9,3,9,15
            sweep 1 17,23,29,23,17,23,29,23,17,23,29,23,17,23,29,23,17,23
            traveler 0 8,29e
            sentinel 0 -2,3
            sentinel 1 0,23
            cursor 0 15,3
            verdict 0 escaped:15+2
            readout 42dd94923820b759f458c17afa39a480694ff586c8672e376e1e25a526432d4f
            judgement escaped:15

            """
        let first: String = """
            ground 0 4,4,6
            route 0 0,1,2,3
            corridors 0 7,1,1
            door 0 3,3,0
            dial 0 010
            path 0 0,1,2,2,2,3,3|001100
            sweep 0 3,7,11,7,3,7,11
            traveler 0 3,3e
            sentinel 0 0,7
            cursor 0 5,2
            verdict 0 escaped:5+1
            readout 70bcdd023ad950462f4ffb5b671a0981a7ef85221d4487fbb3c9fda41810c89b
            judgement escaped:5

            """
        let swap: String = """
            ground 0 6,2,11
            route 0 0,1,2,3,4,5
            corridors 0 3,0,2
            door 0 4,4,0
            dial 0 00
            path 0 0,1,2,3,3,3,3,3,3,3,3,3|00011111111
            sweep 0 5,4,3,2,1,2,3,4,5,4,3,2
            traveler 0 3,3
            sentinel 0 -1,2
            cursor 0 3,1
            verdict 0 caught:3:0s@3,2
            readout add9101414723a322b1df1433cef18312002e0c1ab7872e55e099edc01932b3e
            judgement impossible

            """
        #expect(Self.sha(small) == "7ee528a0d225946e2fc8bac531f1466304520dc9bedbd9c937ec18810ff10a5a")
        #expect(Self.sha(first) == "24bbd19cf820eedc324c9c9cf629b2762362850b0e7887c371955647dd56aae7")
        #expect(Self.sha(swap) == "820271f90cd9f2f632ff3177059dca76665eeeee01975d81b07966ada83ec2f2")
        try #require(Self.fixtureRows.count == 5)
        #expect(Self.fixtureRows[1][0].recordsText == small)
        #expect(Self.focusRows(0, 1)?[0].recordsText == first)
        #expect(Self.fixtureRows[2][0].recordsText == swap)
    }

    @Test func recordsDigestEqualsTheModel() {
        #expect(Self.sha(Self.recordTexts()) == "5cf6284cc9bd70d40ed7bc4478a1d520c163c3fde8a7fbdaaa33e432506afad0",
                "the records texts of the 200 focus scenes")
    }

    @Test func compilingLeavesThePlayStateUnchanged() throws {
        for index in Self.pinnedIndices {
            let entry: Entry = try Self.entry(index)
            var play: TimeLockLabyrinthPlay = TimeLockLabyrinthPlay(level: entry.level)
            let toggle: LabyrinthToggle = entry.moves[0]
            let id: String = try #require(Run.gateID(entry.level, gate: toggle.gate))
            _ = play.apply(.toggle(gate: id, slot: toggle.slot, tick: 0))
            #expect(play.edits == 1, "\(entry.level.id): one toggle was played")
            let before: TimeLockLabyrinthPlay = play
            let fingerprint: String = play.fingerprint
            let cache: LabyrinthSceneCache = LabyrinthSceneCache(level: play.level)
            for tick in [0, play.level.horizon] {
                let fresh: Snapshot = try Compiler.compile(play.level, patterns: play.patterns, tick: tick, tier: 3)
                let cached: Snapshot = try cache.snapshot(patterns: play.patterns, tick: tick, tier: 3)
                _ = [fresh.digest, cached.digest]
            }
            _ = Self.refusal(play.level, play.patterns, tick: 0, tier: 4)
            #expect(play == before && play.fingerprint == fingerprint, "\(entry.level.id): the play is unchanged")
        }
    }

    // MARK: T-R03G2004-023 — replay, steps and cache (US4)

    @Test func replayGivesOneDigestPerPatternSet() throws {
        let small: Level = try Fixtures.fxSmall()
        var levels: [Level] = []
        var walks: [[LabyrinthPatterns]] = []
        var targets: [LabyrinthPatterns] = []
        for index in Self.pinnedIndices {
            levels.append(try Self.entry(index).level)
            walks.append(Self.witnesses[index])
            targets.append(try Self.entry(index).target)
        }
        levels.append(small)
        walks.append(Self.walk(small, Fixtures.fxPath))
        targets.append(Fixtures.fxSolution)
        var lengths: [Int] = []
        for position in 0..<levels.count {
            let level: Level = levels[position]
            var digests: Set<String> = []
            for patterns in walks[position] {
                let tick: Int = Compiler.focusTick(level, patterns)
                let a: Snapshot = try Compiler.compile(level, patterns: patterns, tick: tick, tier: 3)
                let b: Snapshot = try Compiler.compile(level, patterns: patterns, tick: tick, tier: 3)
                #expect(a == b && a.digest == b.digest, "\(level.id) \(patterns.line): the second compile differs")
                digests.insert(a.digest)
            }
            #expect(digests.count == walks[position].count, "\(level.id): one digest per pattern set")
            #expect(walks[position].last == targets[position], "\(level.id): the toggles reach the target")
            lengths.append(walks[position].count)
        }
        #expect(lengths == [3, 3, 4, 5, 7, 4], "26 settings: \(lengths)")
    }

    @Test func stepsChangeOnlyTheirParts() {
        let rows: [LabyrinthStepRow] = Self.stepRows
        #expect(rows.count == 362, "\(rows.count) toggles")
        for row in rows {
            #expect(row.failure == nil && row.recordsDiffer,
                    "\(row.id) gate \(row.gate): \(row.failure ?? "equal records")")
        }
        let totals: [Int] = Self.stepTotals()
        #expect(totals == [362, 285, 244, 122, 109, 0], "dial, path, verdict, traveler, door, other: \(totals)")
    }

    @Test func cacheEqualsCompileAndCountsPartBuilds() throws {
        let wide: Level = try Fixtures.wide()
        var levels: [Level] = []
        var walks: [[LabyrinthPatterns]] = []
        var keys: [Int] = Self.stillKeys
        for index in Self.pinnedIndices {
            levels.append(try Self.entry(index).level)
            walks.append(Self.witnesses[index])
        }
        levels.append(wide)
        walks.append(Self.walk(wide, [LabyrinthToggle(gate: 0, slot: 2)]))
        keys.append(Self.modelKeys(wide, walks[5]))
        for position in 0..<levels.count {
            let level: Level = levels[position]
            #expect(Self.modelKeys(level, walks[position]) == keys[position], "\(level.id): keys of the run")
            let cache: LabyrinthSceneCache = LabyrinthSceneCache(level: level)
            for tier in 0...3 {
                for patterns in walks[position] {
                    let tick: Int = Compiler.focusTick(level, patterns)
                    let cached: Snapshot = try cache.snapshot(patterns: patterns, tick: tick, tier: tier)
                    let fresh: Snapshot = try Compiler.compile(level, patterns: patterns, tick: tick, tier: tier)
                    #expect(cached == fresh, "\(level.id) \(patterns.line) row \(tier): cache != compile")
                }
                #expect(cache.levelBuilds == tier + 1, "\(level.id) row \(tier): \(cache.levelBuilds) level builds")
                #expect(cache.partBuilds == keys[position] * (tier + 1), "\(level.id) row \(tier): \(cache.partBuilds)")
            }
        }
        // A new tick builds only the doors, the traveler and the sentinels whose key is new.
        let entry: Entry = try Self.entry(80)
        let truth: LabyrinthTruth = LabyrinthTruth(entry.level, entry.target)
        let cache: LabyrinthSceneCache = LabyrinthSceneCache(level: entry.level)
        var seen: Set<String> = []
        for tick in 0...entry.level.horizon {
            _ = try cache.snapshot(patterns: entry.target, tick: tick, tier: 3)
            for (gate, slots) in entry.target.gates.enumerated() {
                seen.insert("door \(gate) \(slots[tick % entry.level.loop])")
                seen.insert("dial \(gate)")
            }
            seen.insert("path")
            seen.insert("traveler \(truth.readout.ticks[tick].routeIndex)")
            for (j, offset) in truth.offsets[tick].enumerated() { seen.insert("sentinel \(j) \(offset)") }
            #expect(cache.partBuilds == seen.count, "tick \(tick): \(cache.partBuilds), expected \(seen.count)")
        }
        #expect(cache.levelBuilds == 1)
        // The 100 witnesses: 2,151 keys on each row, at most 45 in one level (tl-097), 8,604 in all.
        let walk: [LabyrinthCacheRow] = Self.cacheWalk
        #expect(walk.count == 100)
        var perRow: [Int] = [0, 0, 0, 0]
        var most: (keys: Int, id: String) = (0, "")
        for (index, row) in walk.enumerated() {
            #expect(row.errors.isEmpty && row.keys == Array(repeating: row.model, count: 4),
                    "\(Self.entries[index].level.id): \(row.keys), model \(row.model) \(row.errors.prefix(1))")
            for tier in 0..<min(4, row.keys.count) { perRow[tier] += row.keys[tier] }
            if row.model > most.keys { most = (row.model, Self.entries[index].level.id) }
        }
        #expect(perRow == [2_151, 2_151, 2_151, 2_151] && 4 * 2_151 == 8_604, "\(perRow)")
        #expect(most == (45, "tl-097"), "\(most)")
    }

    @Test func sceneCacheEvictsOldestPastItsCap() throws {
        // r03-g20-wide's start uses 17 cached parts per snapshot (6 doors, 6 dials, the path, the traveler, 3
        // sentinels); a cache of 4 has dropped each before it is asked for again, the public one keeps all.
        let wide: Level = try Fixtures.wide()
        let capped: LabyrinthSceneCache = LabyrinthSceneCache(level: wide, cap: 4)
        let roomy: LabyrinthSceneCache = LabyrinthSceneCache(level: wide)
        let fresh: Snapshot = try Compiler.compile(wide, patterns: wide.startPatterns, tick: 60, tier: 3)
        var builds: [[Int]] = [[], []]
        for _ in 0..<2 {
            #expect(try capped.snapshot(patterns: wide.startPatterns, tick: 60, tier: 3) == fresh)
            #expect(try roomy.snapshot(patterns: wide.startPatterns, tick: 60, tier: 3) == fresh)
            builds[0].append(capped.partBuilds)
            builds[1].append(roomy.partBuilds)
        }
        #expect(builds == [[17, 34], [17, 17]], "\(builds)")
        #expect(capped.levelBuilds == 1, "the level-only parts are outside the cap")
        // A witness replay on four rows never evicts: at most 45 keys per row, the largest 76,864 bytes.
        let largest: Int = Self.counterexampleTotals(Self.cacheWalk).largestBytes
        #expect(largest == 76_864, "largest cached part \(largest) bytes")
        #expect(4 * 45 < 256 && 180 * 76_864 < MeshCache.defaultMaxBytes)
    }

    // MARK: T-R03G2004-024 — refusals and counterexamples (US4)

    /// The refusal of `compile`, or nil.
    static func refusal(_ level: Level, _ patterns: LabyrinthPatterns, tick: Int, tier: Int) -> SceneError? {
        guard case let .failure(error) = outcome(level, patterns, tick: tick, tier: tier) else { return nil }
        return error
    }

    /// The reason of a pattern set that is no board, written again: a wrong gate count, then a list that is not
    /// exactly `loop` values of 0 or 1, then a locked gate's changed list; nil for a board.
    static func expectedReason(_ level: Level, _ patterns: LabyrinthPatterns) -> String? {
        if patterns.gates.count != level.gateCount { return "gates" }
        for (gate, slots) in patterns.gates.enumerated() {
            if slots.count != level.loop || slots.contains(where: { $0 != 0 && $0 != 1 }) { return "gate \(gate)" }
        }
        for gate in level.locked where patterns.gates[gate] != level.gatePatterns[gate] { return "locked \(gate)" }
        return nil
    }

    @Test func refusals() throws {
        let small: Level = try Fixtures.fxSmall()
        let locked: Level = try Fixtures.locked()
        let start: LabyrinthPatterns = small.startPatterns
        let closed: [Int] = [0, 0, 0, 0]
        let short: LabyrinthPatterns = LabyrinthPatterns(gates: [closed, [0, 0, 0], closed])
        let two: LabyrinthPatterns = LabyrinthPatterns(gates: [[0, 2, 0, 0], closed, closed])
        let few: LabyrinthPatterns = LabyrinthPatterns(gates: [closed, closed])
        let many: LabyrinthPatterns = LabyrinthPatterns(gates: [closed, closed, closed, closed])
        let moved: LabyrinthPatterns = LabyrinthPatterns(gates: [[0, 0, 0], [1, 1, 1], [0, 0, 0]])
        let cases: [(level: Level, patterns: LabyrinthPatterns, tick: Int, tier: Int, expected: SceneError)] = [
            (small, start, 0, -1, .tier(-1)), (small, start, 0, 4, .tier(4)), (small, start, -1, 0, .tick(-1)),
            (small, start, 18, 0, .tick(18)), (small, few, 0, 0, .patterns(reason: "gates")),
            (small, many, 0, 0, .patterns(reason: "gates")), (small, short, 0, 0, .patterns(reason: "gate 1")),
            (small, two, 0, 0, .patterns(reason: "gate 0")), (locked, moved, 0, 0, .patterns(reason: "locked 1")),
            // The order: tier, tick, gates, gate, locked.
            (small, few, 18, 4, .tier(4)), (small, few, 18, 0, .tick(18)),
            (locked, LabyrinthPatterns(gates: [[0, 0, 0], [1, 1, 1]]), 0, 0, .patterns(reason: "gates")),
            (locked, LabyrinthPatterns(gates: [[0, 0, 0], [1, 1, 1], [0, 0]]), 0, 0, .patterns(reason: "gate 2")),
        ]
        for item in cases {
            let name: String = "\(item.expected)"
            let refused: SceneError? = Self.refusal(item.level, item.patterns, tick: item.tick, tier: item.tier)
            #expect(refused == item.expected, "\(name): \(String(describing: refused))")
            #expect(refused?.reasonCode == Self.reasonCode, "\(name): reason code")
            let cache: LabyrinthSceneCache = LabyrinthSceneCache(level: item.level)
            var cached: SceneError?
            do throws(SceneError) {
                _ = try cache.snapshot(patterns: item.patterns, tick: item.tick, tier: item.tier)
            } catch {
                cached = error
            }
            #expect(cached == item.expected && cache.levelBuilds == 0 && cache.partBuilds == 0,
                    "\(name): a fresh cache refuses alike and builds nothing")
            #expect(throws: item.expected) {
                try Compiler.validate(item.level, patterns: item.patterns, tick: item.tick, tier: item.tier)
            }
        }
        #expect(SceneError.mesh(part: "path 0", reason: "open").reasonCode == Self.reasonCode)
        // The model's population: per start one gate fewer and one more, and per gate a list one short, one long,
        // with a 2, and with its first slot flipped.
        var tallies: [String: Int] = [:]
        for entry in Self.entries {
            let level: Level = entry.level
            let puzzle: TimeLockLabyrinthPuzzle = TimeLockLabyrinthPuzzle(level: level)
            let begin: [[Int]] = level.gatePatterns
            var sets: [[[Int]]] = [Array(begin.dropLast()), begin + [Array(repeating: 0, count: level.loop)]]
            for gate in 0..<level.gateCount {
                let slots: [Int] = begin[gate]
                let tail: [Int] = Array(slots.dropFirst())
                for list in [Array(slots.dropLast()), slots + [0], [2] + tail, [1 - slots[0]] + tail] {
                    var changed: [[Int]] = begin
                    changed[gate] = list
                    sets.append(changed)
                }
            }
            for gates in sets {
                let patterns: LabyrinthPatterns = LabyrinthPatterns(gates: gates)
                let reason: String? = Compiler.boardReason(level, patterns)
                #expect((reason == nil) == puzzle.isBoard(patterns), "\(level.id) \(patterns.line): isBoard")
                #expect(reason == Self.expectedReason(level, patterns),
                        "\(level.id) \(patterns.line): \(reason ?? "nil")")
                let word: String = String((reason ?? "board").split(separator: " ")[0])
                tallies[word, default: 0] += 1
            }
        }
        #expect(tallies == ["board": 175, "gates": 200, "gate": 675, "locked": 50], "\(tallies)")
    }

    @Test func counterexamplesAreCaught() throws {
        // 1: a wait read from slot t mod L instead of (t − 1) mod L.
        let first: Entry = try Self.entry(0)
        #expect(first.target.line == "010" && first.level.startPatterns.line == "111")
        let waits: Snapshot = try Compiler.compile(first.level, patterns: first.target, tick: 5, tier: 0)
        #expect(waits.path.waited == [false, false, true, true, false, false], "\(waits.path.text)")
        var wrong: String = ""
        for t in 1...6 { wrong += Self.wrongWait(first.level, waits, t) ? "1" : "0" }
        #expect(wrong == "001010", "the other slot rule: \(wrong)")
        // 2: a contact by swap; the frame stands halfway between cells 12 and 13 and between ticks 4 and 5.
        let level: Level = try Self.entry(62).level
        #expect(level.id == "tl-063" && level.startPatterns.line == "0001|0100|0001")
        let swap: Snapshot = try Compiler.compile(level, patterns: level.startPatterns, tick: 5, tier: 0)
        let frame: LabyrinthScenePart = try #require(Self.part(swap, .verdict))
        #expect(frame.records == "caught:5:1s@12,13" && swap.verdict == frame.records)
        let box: (lo: Vec3, hi: Vec3) = LabyrinthMeshCheck.box(frame.mesh)
        let half: Vec3 = (Compiler.cellCentre(level, 12, y: 2.725) + Compiler.cellCentre(level, 13, y: 2.725)) * 0.5
        #expect(Self.near((box.lo + box.hi) * 0.5, half) && frame.mesh.positions.count == 25, "\(box)")
        // 3: a contact during the hold; a frame on the exit at tick 4 and no ring.
        let hold: Snapshot = try Compiler.compile(first.level, patterns: first.level.startPatterns, tick: 4, tier: 0)
        let contact: LabyrinthScenePart = try #require(Self.part(hold, .verdict))
        #expect(contact.records == "caught:4:0@3" && contact.mesh.positions.count == 25)
        let square: (lo: Vec3, hi: Vec3) = LabyrinthMeshCheck.box(contact.mesh)
        #expect(Self.near((square.lo + square.hi) * 0.5, Compiler.cellCentre(first.level, 3, y: 2.60)), "\(square)")
        // Over the 462 witness settings.
        let sum: LabyrinthCacheRow = Self.counterexampleTotals(Self.cacheWalk)
        #expect(sum.readings == 7_618 && sum.differ == 1_489, "\(sum.differ) of \(sum.readings) readings")
        #expect(sum.caught == 296 && sum.swaps == 42 && sum.onExit == 77,
                "\(sum.caught) contacts, \(sum.swaps) swaps, \(sum.onExit) on the exit")
    }

    // MARK: T-R03G2004-025 — pins and probe lines (US4)

    @Test func digestsArePinned() throws {
        let all: [Entry] = try Self.loaded.get().entries
        for (position, index) in Self.pinnedIndices.enumerated() {
            let entry: Entry = all[index]
            let id: String = entry.level.id
            let tick: Int = Self.stillTicks[position]
            #expect(Compiler.focusTick(entry.level, entry.target) == tick, "\(id): focus tick")
            let snapshot: Snapshot = try Compiler.compile(entry.level, patterns: entry.target, tick: tick, tier: 0)
            let digest: String = snapshot.digest
            print("PROBE scene-digest \(id) \(digest)")
            // The digest written again: header, per part kind, index, mesh digest and records, readout, judgement.
            var text: String = "tl-scene 1\n0 0\n"
            for part in snapshot.parts {
                text += "\(part.kind.rawValue) \(part.index) \(part.mesh.digest) \(part.records)\n"
            }
            text += "readout \(snapshot.readout)\njudgement \(snapshot.judgement)\n"
            #expect(digest == Self.sha(text), "\(id): the digest's definition")
            let pin: String = Self.pinnedDigests[id] ?? "missing"
            #if DEBUG   // the optimiser changes last bits of sin and cos, so a mesh digest is a debug value
            if pin != "RECORD" { #expect(digest == pin, "\(id): pinned scene digest") }
            #else
            #expect(pin != "missing", "\(id): pinned scene digest")
            #endif
        }
    }

    @Test func probeListsEveryPromisedField() {
        let lines: [String] = Self.promisedProbeLines
        let kinds: [(name: String, count: Int)] = [
            ("piece", 4), ("rules_bound", 4), ("scene", 205), ("rows_sum", 4), ("largest", 4), ("least", 4),
            ("still_scene", 5), ("counterexample", 3), ("cache_keys", 101), ("steps", 1), ("every_tick", 1),
            ("verdicts", 1), ("bounds", 1), ("gaps", 1), ("memory", 1), ("records_digest", 1), ("counts_digest", 1),
            ("echo_stack", 1),
        ]
        var counted: Int = 0
        for kind in kinds {
            var found: Int = 0
            for line in lines where line.hasPrefix("PROBE \(kind.name) ") { found += 1 }
            #expect(found == kind.count, "\(kind.name): \(found) lines, expected \(kind.count)")
            counted += found
        }
        #expect(lines.count == 343 && counted == 343, "\(lines.count) lines, \(counted) of a promised kind")
        for line in lines where line.hasPrefix("PROBE error") { Issue.record("\(line)") }
        // The whole list is the model's probe.txt, byte for byte.
        #expect(Self.sha(lines.joined(separator: "\n") + "\n")
                    == "fb8edeecc8257dc971519f678a7c51af354918adfe4bfb6596e3c9697b4b7d04", "probe.txt")
    }

    @Test func probeCompileTimeOfTheLargestLevel() throws {
        let entry: Entry = try Self.entry(86)
        _ = try Compiler.compile(entry.level, patterns: entry.target, tick: 27, tier: 0)
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let snapshot: Snapshot = try Compiler.compile(entry.level, patterns: entry.target, tick: 27, tier: 0)
        let elapsed: Double = Self.milliseconds(clock.now - started)
        print("PROBE scene-compile-ms \(entry.level.id) \(String(format: "%.3f", elapsed))")
        #expect(entry.level.id == "tl-087" && snapshot.vertexCount == 15_438)
    }
}

// MARK: - The pin set

/// Fails while any pinned scene digest reads "RECORD" (tasks.md §RECORD rule; the RECORD runs skip this suite).
@Suite("TimeLockLabyrinthPinSetTests")
struct TimeLockLabyrinthPinSetTests {
    @Test func noDigestIsRecord() {
        let pins: [String: String] = TimeLockLabyrinthSceneTests.pinnedDigests
        #expect(pins.count == 5)
        for id in ["tl-001", "tl-021", "tl-041", "tl-061", "tl-081"] {
            let pin: String = pins[id] ?? "missing"
            var hex: Bool = pin.count == 64
            for character in pin where !"0123456789abcdef".contains(character) { hex = false }
            #expect(hex, "\(id) is not pinned: \(pin)")
        }
    }
}

// Reasons that cannot fire on valid input (spec §Reasons that cannot fire) and the test that asserts each:
//
// | Reason | Test |
// |---|---|
// | `.budget` at tiers 0 … 3 | rulesBoundFitsEveryTier |
// | `.mesh` on a curriculum level | everyCurriculumLevelCompiles, everyTickCompiles, everyPartIsClosed |
// | `LatticeLayout.bed` refusals | routeAndCorridorsFollowTheLevel |
// | `flatPrism` refusals | routeAndCorridorsFollowTheLevel, sweepsFollowTheSentinels |
// | `glyphShape` refusal | routeAndCorridorsFollowTheLevel |
// | `sectorRing` refusals | dialsFollowThePatterns |
// | `Mesh.sphere`, `dialMark` refusals | pathFollowsTheRun, bodiesStandAtTheTick |
// | `bevelledBox` clamp | doorsFollowTheShownSlot, bodiesStandAtTheTick |
// | `Mesh.capsule` refusals | cursorMarksTheTick |
// | `Mesh.band` refusals | verdictFollowsThePhysicalJudge, routeAndCorridorsFollowTheLevel |
// | `Mesh.beads` refusals | pathFollowsTheRun; `refusals` of the shared MeshBeadsTests |
// | `Mesh.merged` `.budget`; empty merge | rulesBoundFitsEveryTier |
// | `unknownBudget` (→ `.tier`) | budgetsExistForEveryTier |
// | plan `cap`, `invalidItem` | everySceneFitsItsTier |
// | cache eviction on a witness replay | sceneCacheEvictsOldestPastItsCap |
// | `cacheFailure` (`.mesh` through `MeshCache`) | cacheEqualsCompileAndCountsPartBuilds |
