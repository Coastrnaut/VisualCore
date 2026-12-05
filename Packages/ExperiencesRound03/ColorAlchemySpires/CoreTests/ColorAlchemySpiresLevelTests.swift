// ColorAlchemySpiresLevelTests — feature R03-G05-01 T-R03G0501-007 (FR-R03G0501-001 … 003; SC-R03G0501-001, 002;
// clarifications 1 … 3). The level ranges, ten fixed levels (2 × 2 … 6 × 6, heights 1 … 3, with and without rocks,
// fixed spires and starting stacks, 1 … 6 kinds, row and column beams) that round-trip byte for byte with pinned
// fingerprints, the canonical stored form (sorted keys, no whitespace, one LF), every refusal of spec §Input schema
// with its reason code in the validation order of plan §Fail-closed, and the decode refusals for unreadable,
// newer-schema, unknown-kind, unknown-axis, out-of-ring-hue and non-canonical bytes.
//
// Pinning rule (tasks.md T-R03G0501-007): a pinned value "RECORD" prints the computed fingerprint and records an issue;
// the lead pins the value after two host runs agree. The fixtures below are shared with the field tests. Each was
// checked before the run with an independent model of the rules: valid, no fixed conflict, the start not solved.
// Explicit types, plain loops, fixed values only.
import Foundation
import Testing
import VisualCoreMath
@testable import ColorAlchemySpiresCore

@Suite struct ColorAlchemySpiresLevelTests {
    typealias Level = ColorAlchemySpiresLevel
    typealias E = ColorAlchemySpiresError

    // MARK: Pinned values (RECORD: the lead fills these in after two agreeing host runs)

    /// The pinned fingerprints of ``fixtures()``, in order. "RECORD" until the lead pins the values printed by two
    /// agreeing host runs; the test records an issue while a value is "RECORD".
    static let pinnedFingerprints: [String] = [
        "9f585e2929878138542068bba3f3bee75c30135a558bc6635d031b31c7b77f14", // cas-01-pair
        "37fccb13d5b1153f4280d24e8fa5c5db171cd5438b74ba64f2cff2c582698ea8", // cas-02-stack
        "db9d8c78a13e876f0fdf6466b50cbfc88f73e024f45c8e723cce38b98317be1f", // cas-03-rock
        "4a5c41c29075a6a69d12e9ab28a1b0c7334295f9d6e4bb4d63ae8edec9c77912", // cas-04-fixed
        "c297ad740d2f3513f2ecd80b2edb82e6a2eb63a88d689040d17f92745d767d8a", // cas-05-start
        "b5c1dee3d0a9abf0ecffea21f559164536d1fbde616ad9ad38bf132333a201f8", // cas-06-wide
        "92937e10232b6e745636594b07b08573afed57143ac838e9256fc9d6f3db57c5", // cas-07-tall
        "c5f5264a5e12927d0064e0c413eb6178a95a76f40851d0a8781aed23ab1dead1", // cas-08-mixed
        "5ee407c7dd62564f4f0ed8802152bb146c50948b29936e7ec24a819518704e65", // cas-09-maximal
        "ed841af7951b7af0521bece300eb971f36e33dcae3981cc1ca783a1845ec14a0", // cas-10-impossible
    ]

    // MARK: Building blocks

    /// The hue step `value` (0 … 11 in every fixture).
    static func hue(_ value: Int) -> HueStep { HueStep(wrapping: value) }

    /// A plinth with the starting stack `stack`.
    static func plinth(_ stack: [Int] = []) -> SpireCell { SpireCell(kind: .plinth, stack: stack) }

    /// A rock.
    static func rock() -> SpireCell { SpireCell(kind: .rock, stack: []) }

    /// A fixed spire holding `stack`.
    static func fixed(_ stack: [Int]) -> SpireCell { SpireCell(kind: .fixed, stack: stack) }

    /// A disc kind of `transfer` with `count` discs.
    static func kind(_ transfer: Int, _ count: Int) -> DiscKind { DiscKind(transfer: transfer, count: count) }

    /// A row beam along `index` at `height` from `source` to `target`.
    static func row(_ index: Int, height: Int, _ source: Int, _ target: Int) -> SpireBeam {
        SpireBeam(axis: .row, index: index, height: height, source: hue(source), target: hue(target))
    }

    /// A column beam down `index` at `height` from `source` to `target`.
    static func column(_ index: Int, height: Int, _ source: Int, _ target: Int) -> SpireBeam {
        SpireBeam(axis: .column, index: index, height: height, source: hue(source), target: hue(target))
    }

    /// A board of `count` empty plinths with the cells of `overrides` replaced.
    static func board(_ count: Int, _ overrides: [(Int, SpireCell)] = []) -> [SpireCell] {
        var cells: [SpireCell] = []
        for _ in 0..<count { cells.append(plinth()) }
        for (index, cell) in overrides { cells[index] = cell }
        return cells
    }

    /// Stacks of `count` empty cells with the stacks of `overrides` replaced.
    static func stacks(_ count: Int, _ overrides: [(Int, [Int])] = []) -> SpireStacks {
        var cells: [[Int]] = []
        for _ in 0..<count { cells.append([]) }
        for (index, stack) in overrides { cells[index] = stack }
        return SpireStacks(cells: cells)
    }

    // MARK: The ten fixed levels

    /// cas-01-pair: 2 × 2, 1 height, one kind (δ 3, 2 discs), one row beam 0 → 3.
    static func pair() throws(E) -> Level {
        try Level(id: "cas-01-pair", rows: 2, columns: 2, heights: 1, cells: board(4), tray: [kind(3, 2)],
                  beams: [row(0, height: 0, 0, 3)], budget: 4)
    }

    /// cas-02-stack: 2 × 3, 2 heights, kinds δ 2 and 5, a row beam at height 0 and a column beam at height 1.
    static func stack() throws(E) -> Level {
        try Level(id: "cas-02-stack", rows: 2, columns: 3, heights: 2, cells: board(6),
                  tray: [kind(2, 2), kind(5, 1)], beams: [row(0, height: 0, 0, 2), column(1, height: 1, 4, 9)],
                  budget: 6)
    }

    /// cas-03-rock: 3 × 3, 1 height, a rock in the centre, crossed by a row and a column beam.
    static func rockLevel() throws(E) -> Level {
        try Level(id: "cas-03-rock", rows: 3, columns: 3, heights: 1, cells: board(9, [(4, rock())]),
                  tray: [kind(4, 3)], beams: [row(1, height: 0, 1, 5), column(0, height: 0, 0, 4)], budget: 8)
    }

    /// cas-04-fixed: 3 × 3, 2 heights, a fixed spire [0, 1] in the north-west corner crossed by both beams.
    static func fixedLevel() throws(E) -> Level {
        try Level(id: "cas-04-fixed", rows: 3, columns: 3, heights: 2, cells: board(9, [(0, fixed([0, 1]))]),
                  tray: [kind(1, 2), kind(6, 2)], beams: [row(0, height: 0, 0, 3), column(0, height: 1, 0, 8)],
                  budget: 8)
    }

    /// cas-05-start: 3 × 4, 3 heights, a starting stack [1, 0] on plinth 5, three kinds, three beams.
    static func start() throws(E) -> Level {
        try Level(id: "cas-05-start", rows: 3, columns: 4, heights: 3, cells: board(12, [(5, plinth([1, 0]))]),
                  tray: [kind(2, 2), kind(7, 3), kind(9, 1)],
                  beams: [row(1, height: 0, 0, 9), row(1, height: 1, 3, 5), column(1, height: 2, 6, 10)],
                  budget: 12)
    }

    /// cas-06-wide: 2 × 6, 1 height, six kinds δ 1 … 6 of one disc each, two row beams.
    static func wide() throws(E) -> Level {
        var tray: [DiscKind] = []
        for transfer in 1...6 { tray.append(kind(transfer, 1)) }
        return try Level(id: "cas-06-wide", rows: 2, columns: 6, heights: 1, cells: board(12), tray: tray,
                         beams: [row(0, height: 0, 0, 11), row(1, height: 0, 0, 10)], budget: 10)
    }

    /// cas-07-tall: 6 × 2, 3 heights, column beams only (one already at its target).
    static func tall() throws(E) -> Level {
        try Level(id: "cas-07-tall", rows: 6, columns: 2, heights: 3, cells: board(12),
                  tray: [kind(3, 3), kind(8, 3)],
                  beams: [column(0, height: 0, 0, 6), column(1, height: 2, 5, 1), column(0, height: 2, 2, 2)],
                  budget: 14)
    }

    /// cas-08-mixed: 4 × 4, 2 heights, rocks 5 and 10, fixed spires 0 [2] and 15 [1, 3], a starting disc on 3.
    static func mixed() throws(E) -> Level {
        let cells: [SpireCell] = board(16, [(0, fixed([2])), (3, plinth([0])), (5, rock()), (10, rock()),
                                            (15, fixed([1, 3]))])
        return try Level(id: "cas-08-mixed", rows: 4, columns: 4, heights: 2, cells: cells,
                         tray: [kind(1, 3), kind(3, 3), kind(6, 2), kind(10, 2)],
                         beams: [row(0, height: 0, 0, 7), column(3, height: 1, 1, 1), row(2, height: 1, 4, 8)],
                         budget: 20)
    }

    /// cas-09-maximal: 6 × 6, 3 heights, six kinds of nine discs, twelve beams (every row at height 0, every column
    /// at height 2), a fixed spire [5, 4, 3] on cell 14 and a rock on 21, budget 50.
    static func maximal() throws(E) -> Level {
        var beams: [SpireBeam] = []
        for line in 0..<6 { beams.append(row(line, height: 0, line, (line + 3) % 12)) }
        for line in 0..<6 { beams.append(column(line, height: 2, line + 6, line)) }
        var tray: [DiscKind] = []
        for transfer in [1, 2, 3, 5, 7, 11] { tray.append(kind(transfer, 9)) }
        return try Level(id: "cas-09-maximal", rows: 6, columns: 6, heights: 3,
                         cells: board(36, [(14, fixed([5, 4, 3])), (21, rock())]), tray: tray, beams: beams,
                         budget: 50)
    }

    /// cas-10-impossible: 5 × 5, 1 height, rocks in two corners, only δ 6 for a turn of 1 (certified impossible).
    static func impossible() throws(E) -> Level {
        try Level(id: "cas-10-impossible", rows: 5, columns: 5, heights: 1,
                  cells: board(25, [(0, rock()), (24, rock())]), tray: [kind(6, 1)],
                  beams: [row(2, height: 0, 0, 1)], budget: 3, certifiedImpossible: true)
    }

    /// The ten fixed levels, in pin order.
    static func fixtures() throws(E) -> [Level] {
        try [pair(), stack(), rockLevel(), fixedLevel(), start(), wide(), tall(), mixed(), maximal(), impossible()]
    }

    // MARK: Levels of the field tests

    /// The tray of the judgement levels: δ 1, 2, 4 (four discs each) and δ 11 (two discs).
    static let judgeTray: [DiscKind] = [kind(1, 4), kind(2, 4), kind(4, 4), kind(11, 2)]

    /// cas-judge: 3 × 3, 2 heights, the judgement tray, beam 0 along row 0 at height 0 (0 → 5) and beam 1 down
    /// column 0 at height 1 (2 → 6); both cross cell 0 at different heights.
    static func judgeLevel() throws(E) -> Level {
        try Level(id: "cas-judge", rows: 3, columns: 3, heights: 2, cells: board(9), tray: judgeTray,
                  beams: [row(0, height: 0, 0, 5), column(0, height: 1, 2, 6)], budget: 20)
    }

    /// cas-judge-fixed: cas-judge with a fixed spire [1] (δ 2 at height 0) on cell 1.
    static func judgeFixedLevel() throws(E) -> Level {
        try Level(id: "cas-judge-fixed", rows: 3, columns: 3, heights: 2, cells: board(9, [(1, fixed([1]))]),
                  tray: judgeTray, beams: [row(0, height: 0, 0, 5), column(0, height: 1, 2, 6)], budget: 20)
    }

    /// cas-mix (counterexample 1): 2 × 2, 2 heights, kinds δ 2 and 10 (two each), a row beam 0 → 2 at height 0 and a
    /// column beam 4 → 2 at height 1 crossing cell 0. 259 boards are reachable.
    static func mixLevel() throws(E) -> Level {
        try Level(id: "cas-mix", rows: 2, columns: 2, heights: 2, cells: board(4), tray: [kind(2, 2), kind(10, 2)],
                  beams: [row(0, height: 0, 0, 2), column(0, height: 1, 4, 2)], budget: 6)
    }

    /// cas-diagonal (counterexample 3): 3 × 3, 1 height, one kind δ 5 (two discs), row beams 1 and 2 from 0 to 5.
    static func diagonalLevel() throws(E) -> Level {
        try Level(id: "cas-diagonal", rows: 3, columns: 3, heights: 1, cells: board(9), tray: [kind(5, 2)],
                  beams: [row(1, height: 0, 0, 5), row(2, height: 0, 0, 5)], budget: 4)
    }

    /// cas-bound-<count>: 2 × 2, 2 heights, kinds δ 1, 2, 3 of `count` discs each, one row beam 0 → 5. With 2 discs
    /// each 3,853 boards are reachable; with 3 each 16,357.
    static func boundLevel(count: Int) throws(E) -> Level {
        try Level(id: "cas-bound-\(count)", rows: 2, columns: 2, heights: 2, cells: board(4),
                  tray: [kind(1, count), kind(2, count), kind(3, count)], beams: [row(0, height: 0, 0, 5)],
                  budget: 10)
    }

    // MARK: Refusal helpers

    /// A valid 3 × 3, 2-height level whose arguments the refusal cases replace: tray δ 2 (3 discs) and δ 5 (2 discs),
    /// beams row 0 at height 0 (0 → 4) and column 2 at height 1 (1 → 6).
    static func base(id: String = "cas-base", rows: Int = 3, columns: Int = 3, heights: Int = 2,
                     cells: [SpireCell]? = nil, tray: [DiscKind]? = nil, beams: [SpireBeam]? = nil,
                     budget: Int = 10, hold: Int = 7, schema: Int = 1) throws(E) -> Level {
        let defaultBeams: [SpireBeam] = [row(0, height: 0, 0, 4), column(2, height: 1, 1, 6)]
        return try Level(id: id, rows: rows, columns: columns, heights: heights,
                         cells: cells ?? board(max(0, rows * columns)), tray: tray ?? [kind(2, 3), kind(5, 2)],
                         beams: beams ?? defaultBeams, budget: budget, hold: hold, schema: schema)
    }

    /// The refusal `body` throws, or nil when it succeeds.
    static func refusal(_ body: () throws(E) -> Level) -> E? {
        do {
            _ = try body()
            return nil
        } catch {
            return error
        }
    }

    /// The decode refusal of `text` (UTF-8), or nil when it decodes.
    static func decodeRefusal(_ text: String) -> E? {
        do {
            _ = try Level.decode(Data(text.utf8))
            return nil
        } catch {
            return error
        }
    }

    /// One refusal case: a label, the expected error and the build that must throw it.
    struct Refusal {
        let label: String
        let expected: E
        let build: () throws(E) -> Level
    }

    // MARK: Ranges

    @Test func rangesAndConstants() {
        #expect(Level.schema == 1)
        #expect(Level.hold == 7)
        #expect(Level.maxIDLength == 64)
        #expect(Level.rowRange == 2...6)
        #expect(Level.columnRange == 2...6)
        #expect(Level.heightRange == 1...3)
        #expect(Level.kindRange == 1...6)
        #expect(Level.transferRange == 1...11)
        #expect(Level.countRange == 1...9)
        #expect(Level.beamRange == 1...12)
        #expect(Level.budgetRange == 1...50)
        #expect(DiscKind(transfer: 11, count: 1).turn == HueStep(11))
        #expect(HueStep(3)?.adding(DiscKind(transfer: 11, count: 1).turn.rawValue) == HueStep(2), "δ 11 turns −1")
    }

    @Test func gridStartStacksAndBuildableCells() throws {
        let levels: [Level] = try Self.fixtures()
        let mixed: Level = levels[7]
        #expect(mixed.grid == CellGrid(rows: 4, columns: 4))
        #expect(mixed.startStacks.cells.count == 16)
        #expect(mixed.startStacks.cells[0] == [2], "a fixed spire's stack is part of the board")
        #expect(mixed.startStacks.cells[3] == [0], "a starting plinth stack")
        #expect(mixed.startStacks.cells[5] == [], "a rock is empty")
        #expect(mixed.startStacks.cells[15] == [1, 3], "stacks keep their order")
        #expect(mixed.isBuildable(3) && mixed.isBuildable(1))
        #expect(!mixed.isBuildable(0), "a fixed spire")
        #expect(!mixed.isBuildable(5), "a rock")
        #expect(!mixed.isBuildable(-1) && !mixed.isBuildable(16), "outside the board")
        let start: Level = levels[4]
        #expect(start.startStacks.cells[5] == [1, 0], "never sorted")
        #expect(start.grid.rowCells(1) == [4, 5, 6, 7])
        #expect(start.grid.columnCells(1) == [1, 5, 9])
        #expect(levels[0].hold == 7 && levels[0].schema == 1 && !levels[0].certifiedImpossible)
        #expect(levels[9].certifiedImpossible)
    }

    // MARK: Round trips and fingerprints

    @Test func tenLevelsRoundTripByteForByte() throws {
        let levels: [Level] = try Self.fixtures()
        #expect(levels.count == 10)
        var sizes: Set<Int> = []
        var heights: Set<Int> = []
        var kinds: Set<Int> = []
        var axes: Set<String> = []
        var cellKinds: Set<String> = []
        var startingDiscs: Bool = false
        var seen: Set<String> = []
        for index in 0..<levels.count {
            let level: Level = levels[index]
            sizes.insert(level.rows * 10 + level.columns)
            heights.insert(level.heights)
            kinds.insert(level.tray.count)
            for beam in level.beams { axes.insert(beam.axis.rawValue) }
            for cell in level.cells {
                cellKinds.insert(cell.kind.rawValue)
                if cell.kind == .plinth, !cell.stack.isEmpty { startingDiscs = true }
            }
            let bytes: Data = level.canonicalData()
            #expect(bytes.last == 0x0A, "\(level.id) ends with LF")
            var lineFeeds: Int = 0
            for byte in bytes {
                #expect(byte != 0x0D, "\(level.id) has no CR")
                #expect(byte != 0x20, "\(level.id) has no spaces")
                if byte == 0x0A { lineFeeds += 1 }
            }
            #expect(lineFeeds == 1, "\(level.id) has exactly one LF")
            let decoded: Level = try Level.decode(bytes)
            #expect(decoded == level, "\(level.id) decodes to itself")
            #expect(decoded.canonicalData() == bytes, "\(level.id) re-encodes byte for byte")
            #expect(decoded.fingerprint == level.fingerprint)
            #expect(level.fingerprint == StableHash.sha256Hex(Array(bytes)))
            #expect(level.fingerprint.count == 64)
            seen.insert(level.fingerprint)
            let pinned: String = Self.pinnedFingerprints[index]
            if pinned == "RECORD" {
                print("ColorAlchemySpiresLevelTests pin \(index) \(level.id): \(level.fingerprint)")
                Issue.record("fingerprint of \(level.id) not pinned yet: \(level.fingerprint)")
            } else {
                #expect(level.fingerprint == pinned, "pinned fingerprint of \(level.id)")
            }
        }
        #expect(seen.count == 10, "ten distinct fingerprints")
        #expect(sizes.contains(22) && sizes.contains(66), "2 × 2 … 6 × 6")
        #expect(heights == [1, 2, 3], "every height count")
        #expect(kinds.contains(1) && kinds.contains(6), "1 … 6 kinds")
        #expect(axes == ["row", "column"], "row and column beams")
        #expect(cellKinds == ["plinth", "rock", "fixed"], "plinths, rocks and fixed spires")
        #expect(startingDiscs, "starting stacks")
    }

    /// The canonical text of cas-01-pair.
    static let pairText: String = "{"
        + "\"beams\":[{\"axis\":\"row\",\"height\":0,\"index\":0,\"source\":0,\"target\":3}],"
        + "\"budget\":4,"
        + "\"cells\":[{\"kind\":\"plinth\",\"stack\":[]},{\"kind\":\"plinth\",\"stack\":[]},"
        + "{\"kind\":\"plinth\",\"stack\":[]},{\"kind\":\"plinth\",\"stack\":[]}],"
        + "\"certifiedImpossible\":false,\"columns\":2,\"heights\":1,\"hold\":7,\"id\":\"cas-01-pair\",\"rows\":2,"
        + "\"schema\":1,\"tray\":[{\"count\":2,\"transfer\":3}]}\n"

    @Test func storedFormIsSortedCompactJSON() throws {
        let level: Level = try Self.pair()
        let text: String = String(decoding: level.canonicalData(), as: UTF8.self)
        #expect(text == Self.pairText)
        #expect(try Level.decode(Data(Self.pairText.utf8)) == level)
        let mixed: String = String(decoding: try Self.mixed().canonicalData(), as: UTF8.self)
        #expect(mixed.contains("{\"kind\":\"fixed\",\"stack\":[1,3]}"), "a fixed spire keeps its order")
        #expect(mixed.contains("{\"kind\":\"rock\",\"stack\":[]}"))
        #expect(mixed.contains("{\"axis\":\"column\",\"height\":1,\"index\":3,\"source\":1,\"target\":1}"))
        let flagged: String = String(decoding: try Self.impossible().canonicalData(), as: UTF8.self)
        #expect(flagged.contains("\"certifiedImpossible\":true"))
    }

    // MARK: Refusals

    /// Schema, id, size, heights and tray refusals.
    static func shapeRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        cases.append(Refusal(label: "schema 2", expected: .schema(2),
                             build: { () throws(E) -> Level in try Self.base(schema: 2) }))
        cases.append(Refusal(label: "id not a slug", expected: .id("Cas_01"),
                             build: { () throws(E) -> Level in try Self.base(id: "Cas_01") }))
        cases.append(Refusal(label: "empty id", expected: .id(""),
                             build: { () throws(E) -> Level in try Self.base(id: "") }))
        let long: String = String(repeating: "a", count: 65)
        cases.append(Refusal(label: "id of 65", expected: .id(long),
                             build: { () throws(E) -> Level in try Self.base(id: long) }))
        cases.append(Refusal(label: "rows 1", expected: .rows(1),
                             build: { () throws(E) -> Level in try Self.base(rows: 1) }))
        cases.append(Refusal(label: "rows 7", expected: .rows(7),
                             build: { () throws(E) -> Level in try Self.base(rows: 7) }))
        cases.append(Refusal(label: "columns 7", expected: .columns(7),
                             build: { () throws(E) -> Level in try Self.base(columns: 7) }))
        cases.append(Refusal(label: "columns 1", expected: .columns(1),
                             build: { () throws(E) -> Level in try Self.base(columns: 1) }))
        cases.append(Refusal(label: "heights 0", expected: .heights(0),
                             build: { () throws(E) -> Level in try Self.base(heights: 0) }))
        cases.append(Refusal(label: "heights 4", expected: .heights(4),
                             build: { () throws(E) -> Level in try Self.base(heights: 4) }))
        let trayCases: [(label: String, tray: [DiscKind], expected: E)] = [
            ("no kind", [], .tray(index: 0, reason: "kinds")),
            ("7 kinds", [kind(1, 1), kind(2, 1), kind(3, 1), kind(4, 1), kind(5, 1), kind(6, 1), kind(7, 1)],
             .tray(index: 7, reason: "kinds")),
            ("a transfer 0", [kind(0, 1)], .tray(index: 0, reason: "transfer")),
            ("a transfer 12", [kind(2, 1), kind(12, 1)], .tray(index: 1, reason: "transfer")),
            ("a count 0", [kind(2, 0)], .tray(index: 0, reason: "count")),
            ("a count 10", [kind(2, 1), kind(5, 10)], .tray(index: 1, reason: "count")),
            ("a repeated transfer", [kind(2, 1), kind(2, 1)], .tray(index: 1, reason: "repeat")),
            ("kinds not ascending", [kind(5, 1), kind(2, 1)], .tray(index: 1, reason: "order")),
        ]
        for entry in trayCases {
            let tray: [DiscKind] = entry.tray
            cases.append(Refusal(label: entry.label, expected: entry.expected,
                                 build: { () throws(E) -> Level in try Self.base(tray: tray) }))
        }
        return cases
    }

    /// Cell and stock refusals.
    static func cellRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        let cellCases: [(label: String, cells: [SpireCell], expected: E)] = [
            ("8 cells on 3 × 3", board(8), .cell(index: 8, reason: "count")),
            ("10 cells on 3 × 3", board(10), .cell(index: 10, reason: "count")),
            ("a rock with discs", board(9, [(4, SpireCell(kind: .rock, stack: [0]))]), .cell(index: 4, reason: "rock")),
            ("a fixed spire with none", board(9, [(6, fixed([]))]), .cell(index: 6, reason: "fixed")),
            ("a stack taller than the heights", board(9, [(2, plinth([0, 1, 0]))]), .cell(index: 2, reason: "height")),
            ("a fixed stack taller than the heights", board(9, [(3, fixed([0, 1, 0]))]),
             .cell(index: 3, reason: "height")),
            ("a disc kind outside the tray", board(9, [(7, plinth([2]))]), .cell(index: 7, reason: "disc")),
            ("a negative disc kind", board(9, [(1, fixed([-1]))]), .cell(index: 1, reason: "disc")),
            ("starting stacks over a count", board(9, [(0, plinth([1])), (2, plinth([1])), (8, plinth([0, 1]))]),
             .stock(kind: 1)),
        ]
        for entry in cellCases {
            let cells: [SpireCell] = entry.cells
            cases.append(Refusal(label: entry.label, expected: entry.expected,
                                 build: { () throws(E) -> Level in try Self.base(cells: cells) }))
        }
        return cases
    }

    /// Beam, fixed-conflict, budget, hold and solved-start refusals.
    static func ruleRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        var thirteen: [SpireBeam] = []
        for line in 0..<3 {
            thirteen.append(row(line, height: 0, 0, 1))
            thirteen.append(row(line, height: 1, 0, 1))
            thirteen.append(column(line, height: 0, 0, 1))
            thirteen.append(column(line, height: 1, 0, 1))
        }
        thirteen.append(row(0, height: 0, 0, 2))
        let beamCases: [(label: String, beams: [SpireBeam], expected: E)] = [
            ("0 beams", [], .beam(index: 0, reason: "count")),
            ("13 beams", thirteen, .beam(index: 13, reason: "count")),
            ("a row index outside the board", [row(0, height: 0, 0, 4), row(3, height: 0, 0, 4)],
             .beam(index: 1, reason: "index")),
            ("a column index -1", [column(-1, height: 0, 0, 4)], .beam(index: 0, reason: "index")),
            ("a beam at height 2 on a 2-height board", [row(0, height: 2, 0, 4)], .beam(index: 0, reason: "height")),
            ("a beam at height -1", [column(1, height: -1, 0, 4)], .beam(index: 0, reason: "height")),
            ("two beams on one row at one height", [row(1, height: 1, 0, 4), row(1, height: 1, 3, 4)],
             .beam(index: 1, reason: "duplicate")),
            ("two beams on one column at one height",
             [column(0, height: 0, 0, 4), row(0, height: 0, 0, 4), column(0, height: 0, 2, 3)],
             .beam(index: 2, reason: "duplicate")),
        ]
        for entry in beamCases {
            let beams: [SpireBeam] = entry.beams
            cases.append(Refusal(label: entry.label, expected: entry.expected,
                                 build: { () throws(E) -> Level in try Self.base(beams: beams) }))
        }
        let clash: [SpireCell] = board(9, [(0, fixed([0])), (1, fixed([0]))])
        cases.append(Refusal(label: "two fixed spires in conflict at height 0",
                             expected: .fixedConflict(first: 0, second: 1, height: 0),
                             build: { () throws(E) -> Level in try Self.base(cells: clash) }))
        let upper: [SpireCell] = board(9, [(4, fixed([0, 1])), (7, fixed([1, 1]))])
        cases.append(Refusal(label: "two fixed spires in conflict at height 1",
                             expected: .fixedConflict(first: 4, second: 7, height: 1),
                             build: { () throws(E) -> Level in try Self.base(cells: upper) }))
        cases.append(Refusal(label: "budget 0", expected: .budget(0),
                             build: { () throws(E) -> Level in try Self.base(budget: 0) }))
        cases.append(Refusal(label: "budget 51", expected: .budget(51),
                             build: { () throws(E) -> Level in try Self.base(budget: 51) }))
        cases.append(Refusal(label: "hold 6", expected: .hold(6),
                             build: { () throws(E) -> Level in try Self.base(hold: 6) }))
        let quiet: [SpireBeam] = [row(0, height: 0, 3, 3), column(1, height: 1, 7, 7)]
        cases.append(Refusal(label: "sources already at their targets", expected: .startSolved,
                             build: { () throws(E) -> Level in try Self.base(beams: quiet) }))
        let built: [SpireCell] = board(9, [(0, plinth([0]))])
        let met: [SpireBeam] = [row(0, height: 0, 0, 2)]
        cases.append(Refusal(label: "a starting stack that already solves", expected: .startSolved,
                             build: { () throws(E) -> Level in try Self.base(cells: built, beams: met) }))
        return cases
    }

    @Test func everyRefusalNamesItsFieldAndCode() {
        let all: [Refusal] = Self.shapeRefusals() + Self.cellRefusals() + Self.ruleRefusals()
        #expect(all.count >= 12)
        var codes: Set<String> = []
        for refusalCase in all {
            let error: E? = Self.refusal(refusalCase.build)
            #expect(error == refusalCase.expected, "\(refusalCase.label)")
            #expect(error?.reasonCode == refusalCase.expected.reasonCode, "\(refusalCase.label) reason code")
            if let code = error?.reasonCode {
                #expect(code.hasPrefix("r3-g05."), "\(refusalCase.label)")
                codes.insert(code)
            }
        }
        let expected: Set<String> = [
            "r3-g05.schema", "r3-g05.id", "r3-g05.rows", "r3-g05.columns", "r3-g05.heights", "r3-g05.tray",
            "r3-g05.cell", "r3-g05.stock", "r3-g05.beam", "r3-g05.fixed", "r3-g05.budget", "r3-g05.hold",
            "r3-g05.start",
        ]
        #expect(codes == expected, "every load-time reason code is exercised")
        #expect(E.encoding("noncanonical").reasonCode == "r3-g05.encoding")
    }

    /// Cases with two or more bad values: the first in the validation order wins.
    static func orderRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        cases.append(Refusal(label: "schema before id", expected: .schema(2),
                             build: { () throws(E) -> Level in try Self.base(id: "Bad", schema: 2) }))
        cases.append(Refusal(label: "id before rows", expected: .id("Bad"),
                             build: { () throws(E) -> Level in try Self.base(id: "Bad", rows: 7) }))
        cases.append(Refusal(label: "rows before columns", expected: .rows(7),
                             build: { () throws(E) -> Level in try Self.base(rows: 7, columns: 7) }))
        cases.append(Refusal(label: "columns before heights", expected: .columns(7),
                             build: { () throws(E) -> Level in try Self.base(columns: 7, heights: 0) }))
        cases.append(Refusal(label: "heights before the tray", expected: .heights(0),
                             build: { () throws(E) -> Level in try Self.base(heights: 0, tray: []) }))
        let wrongCells: [SpireCell] = board(8)
        cases.append(Refusal(label: "the tray before the cells", expected: .tray(index: 0, reason: "kinds"),
                             build: { () throws(E) -> Level in try Self.base(cells: wrongCells, tray: []) }))
        let rockAndTall: [SpireCell] = board(9, [(1, plinth([0, 0, 0])), (2, SpireCell(kind: .rock, stack: [0]))])
        cases.append(Refusal(label: "cells in index order", expected: .cell(index: 1, reason: "height"),
                             build: { () throws(E) -> Level in try Self.base(cells: rockAndTall) }))
        let overdrawn: [SpireCell] = board(9, [(0, plinth([1])), (1, plinth([1])), (2, plinth([1]))])
        cases.append(Refusal(label: "the stock before the beams", expected: .stock(kind: 1),
                             build: { () throws(E) -> Level in try Self.base(cells: overdrawn, beams: []) }))
        let clash: [SpireCell] = board(9, [(0, fixed([0])), (1, fixed([0]))])
        cases.append(Refusal(label: "the beams before fixed conflicts", expected: .beam(index: 0, reason: "count"),
                             build: { () throws(E) -> Level in try Self.base(cells: clash, beams: []) }))
        cases.append(Refusal(label: "fixed conflicts before the budget",
                             expected: .fixedConflict(first: 0, second: 1, height: 0),
                             build: { () throws(E) -> Level in try Self.base(cells: clash, budget: 0) }))
        cases.append(Refusal(label: "the budget before the hold", expected: .budget(0),
                             build: { () throws(E) -> Level in try Self.base(budget: 0, hold: 6) }))
        let quiet: [SpireBeam] = [row(0, height: 0, 3, 3)]
        cases.append(Refusal(label: "the hold before the solved start", expected: .hold(6),
                             build: { () throws(E) -> Level in try Self.base(beams: quiet, hold: 6) }))
        let pairOrder: [SpireCell] = board(9, [(3, fixed([0, 1])), (4, fixed([1, 1])), (6, fixed([0]))])
        cases.append(Refusal(label: "the first fixed pair in grid order",
                             expected: .fixedConflict(first: 3, second: 4, height: 1),
                             build: { () throws(E) -> Level in try Self.base(cells: pairOrder) }))
        let more: [SpireCell] = board(9, [(0, plinth([1])), (2, plinth([1])), (4, fixed([1])), (8, plinth([1]))])
        cases.append(Refusal(label: "three plinth discs of a count of 2", expected: .stock(kind: 1),
                             build: { () throws(E) -> Level in try Self.base(cells: more) }))
        return cases
    }

    @Test func refusalsFollowTheValidationOrder() {
        for refusalCase in Self.orderRefusals() {
            let error: E? = Self.refusal(refusalCase.build)
            #expect(error == refusalCase.expected, "\(refusalCase.label)")
        }
    }

    @Test func fixedSpiresNeverDrawOnTheTray() throws {
        let cells: [SpireCell] = Self.board(9, [(0, Self.plinth([1])), (4, Self.fixed([1])), (8, Self.plinth([1]))])
        let level: Level = try Self.base(cells: cells)
        #expect(level.cells[4].kind == .fixed && level.tray[1].count == 2,
                "two plinth discs of kind 1 use the whole count; the fixed one is free")
        let diagonal: [SpireCell] = Self.board(9, [(0, Self.fixed([1])), (4, Self.fixed([1]))])
        let corner: Level = try Self.base(cells: diagonal)
        #expect(corner.cells[0].kind == .fixed, "diagonal fixed spires never conflict")
        let mixedHeights: [SpireCell] = Self.board(9, [(0, Self.fixed([0, 1])), (1, Self.fixed([1, 0]))])
        let stacked: Level = try Self.base(cells: mixedHeights)
        #expect(stacked.startStacks.cells[1] == [1, 0], "one kind at different heights never conflicts")
    }

    // MARK: Decoding

    @Test func decodeRefusesEveryNonCanonicalOrUnknownForm() throws {
        let text: String = Self.pairText
        #expect(Self.decodeRefusal(text) == nil, "the canonical form decodes")
        #expect(Self.decodeRefusal("not json") == .encoding("unreadable"))
        #expect(Self.decodeRefusal("") == .encoding("unreadable"))
        let newer: String = text.replacingOccurrences(of: "\"schema\":1", with: "\"schema\":2")
        #expect(Self.decodeRefusal(newer) == .schema(2))
        let noBudget: String = text.replacingOccurrences(of: "\"budget\":4,", with: "")
        #expect(Self.decodeRefusal(noBudget) == .encoding("unreadable"), "a missing field")
        let stringBudget: String = text.replacingOccurrences(of: "\"budget\":4", with: "\"budget\":\"4\"")
        #expect(Self.decodeRefusal(stringBudget) == .encoding("unreadable"), "a mistyped field")
        let hold: String = text.replacingOccurrences(of: "\"hold\":7", with: "\"hold\":6")
        #expect(Self.decodeRefusal(hold) == .hold(6))
        let budget: String = text.replacingOccurrences(of: "\"budget\":4", with: "\"budget\":51")
        #expect(Self.decodeRefusal(budget) == .budget(51), "decoding re-checks the rules")
        let source: String = text.replacingOccurrences(of: "\"source\":0", with: "\"source\":12")
        #expect(Self.decodeRefusal(source) == .beam(index: 0, reason: "hue"), "a source 12")
        let target: String = text.replacingOccurrences(of: "\"target\":3", with: "\"target\":-1")
        #expect(Self.decodeRefusal(target) == .beam(index: 0, reason: "hue"), "a target -1")
        let axis: String = text.replacingOccurrences(of: "\"axis\":\"row\"", with: "\"axis\":\"diagonal\"")
        #expect(Self.decodeRefusal(axis) == .beam(index: 0, reason: "axis"))
        let kindText: String = text.replacingOccurrences(of: "{\"kind\":\"plinth\",\"stack\":[]}]",
                                                         with: "{\"kind\":\"tower\",\"stack\":[]}]")
        #expect(Self.decodeRefusal(kindText) == .cell(index: 3, reason: "kind"))
        let transfer: String = text.replacingOccurrences(of: "\"transfer\":3", with: "\"transfer\":12")
        #expect(Self.decodeRefusal(transfer) == .tray(index: 0, reason: "transfer"))
        let solved: String = text.replacingOccurrences(of: "\"target\":3", with: "\"target\":0")
        #expect(Self.decodeRefusal(solved) == .startSolved, "a start already solved")
        let spaced: String = text.replacingOccurrences(of: "\"budget\":4", with: "\"budget\": 4")
        #expect(Self.decodeRefusal(spaced) == .encoding("noncanonical"), "whitespace")
        let noLineFeed: String = String(text.dropLast())
        #expect(Self.decodeRefusal(noLineFeed) == .encoding("noncanonical"), "no final LF")
        let crlf: String = String(text.dropLast()) + "\r\n"
        #expect(Self.decodeRefusal(crlf) == .encoding("noncanonical"), "a CR LF ending")
        let extra: String = text.replacingOccurrences(of: "\"budget\":4,", with: "\"budget\":4,\"bonus\":1,")
        #expect(Self.decodeRefusal(extra) == .encoding("noncanonical"), "an unknown key")
        let reordered: String = text.replacingOccurrences(
            of: "\"tray\":[{\"count\":2,\"transfer\":3}]", with: "\"tray\":[{\"transfer\":3,\"count\":2}]")
        #expect(Self.decodeRefusal(reordered) == .encoding("noncanonical"), "unsorted keys")
    }

    @Test func discKindsCellsAndBeamsCodeAsTheirStoredForm() throws {
        let encoder: JSONEncoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let beam: SpireBeam = Self.column(2, height: 1, 11, 0)
        let beamText: String = String(decoding: try encoder.encode(beam), as: UTF8.self)
        #expect(beamText == "{\"axis\":\"column\",\"height\":1,\"index\":2,\"source\":11,\"target\":0}")
        #expect(try JSONDecoder().decode(SpireBeam.self, from: Data(beamText.utf8)) == beam)
        let cell: SpireCell = Self.fixed([2, 0])
        let cellText: String = String(decoding: try encoder.encode(cell), as: UTF8.self)
        #expect(cellText == "{\"kind\":\"fixed\",\"stack\":[2,0]}")
        let disc: DiscKind = Self.kind(11, 9)
        let discText: String = String(decoding: try encoder.encode(disc), as: UTF8.self)
        #expect(discText == "{\"count\":9,\"transfer\":11}")
        #expect(SpireCellKind.allCases.count == 3)
        #expect(BeamAxis.allCases.count == 2)
    }
}
