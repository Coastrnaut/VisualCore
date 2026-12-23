// SnowflakeFoundryLevelTests — feature R03-G24-01 T-R03G2401-003 (agent A) (data-model.md; contract
// snowflake-foundry-core.md). The level ranges, the ten fixed levels of `SnowflakeFoundryFixtures` (moulds of 19 …
// 127 cells, 1 … 3 seeds, 1 … 8 ticks, budget 1 … 40) that round-trip byte for byte with pinned fingerprints, the
// canonical stored form (sorted keys, no whitespace, one LF), the targets against the model's lists, the derived
// seeds, target, free dials and start rule, `SnowflakeFoundryCell` (text, row-major order, rotation),
// `SnowflakeFoundryRule` (line) and `SnowflakeFoundryEdit` encodings, at least one refusal per `r3-g24.*` load-time
// reason code (12) with the cases of tasks.md T-003, the validation order of data-model.md, the accepted edges and
// the decode refusals for unreadable, newer-version, mistyped and non-canonical bytes (`encoding`).
//
// Predictions of the independent model (research S7, 2026-12-23): 29b5a709…ad67f387 (fx-small), 31a7398d…df01a8c1
// (cx-symmetry), 4cdb8734…d07b8608 (cx-reach), d365516a…5e8ee523 (cx-twins), 589e3933…8f8f1863 (solo),
// 1fb5f9a2…259315ba (locked), 1341d3b3…8493930e (plain), 65b9a92c…ef6d0afd (thaw), 655d35e6…1980dcad (wide),
// 2ce2570c…c7a41538 (tight) — the lead compares the printed values with the full predictions of research S7 before
// pinning. Every canonical text and cell list below was printed by the model (`level_json`, `LEVELS`); every refusal
// and order case was checked with the model's `validate`, 2026-12-23.
//
// Pinning rule (tasks.md): a pinned value "RECORD" prints the computed value and records an Issue; the lead pins the
// value after two host runs agree. Explicit types, plain loops, fixed values.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import SnowflakeFoundryCore

@Suite struct SnowflakeFoundryLevelTests {
    typealias Level = SnowflakeFoundryLevel
    typealias E = SnowflakeFoundryError
    typealias F = SnowflakeFoundryFixtures
    typealias Cell = SnowflakeFoundryCell

    // MARK: Pinned values (RECORD: the lead fills these in after two agreeing host runs)

    /// The pinned fingerprints of ``SnowflakeFoundryFixtures/all()``, in order. "RECORD" until the lead pins the
    /// values printed by two agreeing host runs; a "RECORD" pin records an Issue.
    static let pinnedFingerprints: [String] = [
        "29b5a709c233b79670f511730c6c63a55b3c3e2da67f890ade14fa5cad67f387", // r03-g24-fx-small
        "31a7398dfa45aaa19aca0a5a51ed8cfb43810b661cfab19a3cc2ccbadf01a8c1", // r03-g24-cx-symmetry
        "4cdb8734ded0f842f989a1e519d39530120d89721d2b7df6afac4302d07b8608", // r03-g24-cx-reach
        "d365516a067360d0192f779abe604bb44bf878d2f99f283c3b2dba698e5ee523", // r03-g24-cx-twins
        "589e39336ff6097431175a7b3748a16eec4b00d9a46a95cb9fd1dca72f8f1863", // r03-g24-solo
        "1fb5f9a22c8736cc469af50bbbe751a2cdc74bde91f4897256af5602e9ce92e4", // r03-g24-locked
        "1341d3b368ee44e82fdedb401e1ba19e3719e6ee3e8769b40b4831348493930e", // r03-g24-plain
        "65b9a92cfab840951efffcc5d6ef0140fd2e6c7cf94b593ee0de3659a02e3afd", // r03-g24-thaw
        "655d35e69d35808a4b83f10c775164e29c502d1afae8ded365efb8781980dcad", // r03-g24-wide
        "2ce2570c4a9c13a1e4077757c1d60f796124b2fc42798eb345811780a7c41538", // r03-g24-tight
    ]

    /// The ids of ``SnowflakeFoundryFixtures/all()``, in order.
    static let ids: [String] = ["r03-g24-fx-small", "r03-g24-cx-symmetry", "r03-g24-cx-reach", "r03-g24-cx-twins",
                                "r03-g24-solo", "r03-g24-locked", "r03-g24-plain", "r03-g24-thaw", "r03-g24-wide",
                                "r03-g24-tight"]

    /// The start rules of the ten levels (data-model.md §Fixed levels).
    static let startLines: [String] = ["100220", "100000", "100220", "100220", "211122", "101202", "211121",
                                       "210122", "000000", "110222"]

    /// The seeds of the ten levels, row-major, as "q.r" joined by ";".
    static let seedTexts: [String] = ["0.0;1.1", "0.0", "0.0;1.1", "0.0;1.1", "1.0", "0.0;-1.2", "-1.0;1.0",
                                      "1.-1;0.0", "2.-2;-3.1;1.3", "0.0;1.0"]

    /// The tick counts of the ten levels.
    static let tickCounts: [Int] = [4, 3, 2, 4, 4, 4, 4, 5, 8, 3]

    /// The budgets of the ten levels.
    static let budgets: [Int] = [6, 4, 4, 6, 5, 3, 6, 5, 40, 1]

    /// The mould cell counts of the ten levels (the independent evaluation).
    static let cellCounts: [Int] = [29, 19, 29, 29, 29, 29, 37, 29, 127, 19]

    /// The target cells of the ten levels as printed by the model (`LEVELS`), row-major, joined by " ".
    static let targetTexts: [String] = [
        "1.-3 -1.-2 1.-2 -1.-1 0.0 2.0 -2.1 0.1 1.1 -1.2 0.2 0.3",
        "0.0 1.0",
        "0.-3 0.0 1.1",
        "-1.0 0.0 1.1",
        "1.-3 2.-3 3.-3 0.-2 3.-2 -1.-1 -2.0 1.0 2.0 -2.1 1.1 -2.2 0.2 -2.3 -1.3",
        "0.-3 1.-3 2.-3 -1.-2 2.-2 -2.-1 2.-1 -2.0 0.0 1.0 2.0 -2.1 0.1 -2.2 -1.2 0.2 1.2 -2.3 -1.3",
        "0.-3 1.-3 2.-3 3.-3 -1.-2 0.-2 2.-2 3.-2 -2.-1 0.-1 1.-1 3.-1 -3.0 -2.0 -1.0 0.0 1.0 2.0 3.0 -3.1 -1.1 "
            + "0.1 2.1 -3.2 -2.2 0.2 1.2 -3.3 -2.3 -1.3 0.3",
        "-1.-2 0.-2 3.-2 -2.-1 1.-1 3.-1 -3.0 0.0 2.0 3.0 0.1 -3.2 -1.2 0.2 1.2",
        "0.-6 2.-6 5.-6 -1.-5 0.-5 2.-5 3.-5 6.-5 -2.-4 0.-4 6.-4 -2.-3 -1.-3 2.-3 4.-3 5.-3 6.-3 -4.-2 0.-2 2.-2 "
            + "4.-2 5.-2 6.-2 -5.-1 -4.-1 2.-1 4.-1 5.-1 6.-1 -6.0 -5.0 -4.0 -2.0 -1.0 0.0 1.0 2.0 4.0 5.0 -6.1 -5.1 "
            + "-3.1 -1.1 0.1 1.1 2.1 5.1 -6.2 -5.2 -4.2 -2.2 -1.2 -6.3 -4.3 -3.3 1.3 3.3 -2.4 -1.4 0.4 -6.5 -4.5 1.5 "
            + "-5.6 -3.6 -2.6",
        "0.-2 1.-2 2.-2 2.-1 -2.0 -1.0 0.0 1.0 2.0 1.1 -2.2 -1.2 0.2",
    ]

    /// The target cell counts of the ten levels (data-model.md §Fixed levels).
    static let targetCounts: [Int] = [12, 2, 3, 3, 15, 19, 31, 15, 66, 13]

    /// The fixture's target columns (row-major with ``fixtureTargetR``).
    static let fixtureTargetQ: [Int] = [1, -1, 1, -1, 0, 2, -2, 0, 1, -1, 0, 0]
    /// The fixture's target rows.
    static let fixtureTargetR: [Int] = [-3, -2, -2, -1, 0, 0, 1, 1, 1, 2, 2, 3]
    /// The fixture's solving dials `112021`.
    static let solvingDials: [Int] = [1, 1, 2, 0, 2, 1]

    // MARK: Helpers

    /// The fixture r03-g24-fx-small (id "r03-g24-base") with the given arguments replaced.
    static func base(version: Int = 1, id: String = "r03-g24-base", mould: [Int] = [2, 3, 3, 2, 3, 3],
                     seedQ: [Int] = [0, 1], seedR: [Int] = [0, 1], ticks: Int = 4, dials: [Int] = [1, 0, 0, 2, 2, 0],
                     locked: [Int] = [], targetQ: [Int] = SnowflakeFoundryLevelTests.fixtureTargetQ,
                     targetR: [Int] = SnowflakeFoundryLevelTests.fixtureTargetR,
                     budget: Int = 6, certifiedImpossible: Bool = false) throws(E) -> Level {
        try Level(version: version, id: id, mould: mould, seedQ: seedQ, seedR: seedR, ticks: ticks, dials: dials,
                  locked: locked, targetQ: targetQ, targetR: targetR, budget: budget,
                  certifiedImpossible: certifiedImpossible)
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

    /// The cell texts of `cells` joined by `separator`.
    static func texts(_ cells: [Cell], _ separator: String) -> String {
        var parts: [String] = []
        for cell in cells { parts.append(cell.text) }
        return parts.joined(separator: separator)
    }

    /// One refusal case: a label, the expected code and the build that must throw it.
    struct Refusal {
        let label: String
        let code: E.Code
        let build: () throws(E) -> Level
    }

    // MARK: Ranges

    @Test func rangesAndConstants() {
        #expect(Level.schemaVersion == 1 && Level.dialCount == 6 && Level.dialValues == 3)
        #expect(Level.maxBound == 6 && Level.maxSeeds == 3 && Level.maxTicks == 8)
        #expect(Level.maxCells == 127 && Level.maxBudget == 40 && Level.digestLimit == 729)
        #expect(Level.maxIDLength == 32)
        let error: E = E(.seedCells, detail: "seed 3.0 outside the mould")
        #expect(error.reasonCode == "r3-g24.seedCells" && error.detail == "seed 3.0 outside the mould")
        let coded: any ReasonCodedError = error
        #expect(coded.reasonCode == "r3-g24.seedCells", "the error conforms to ReasonCodedError")
        #expect(E.Code.allCases.count == 13, "12 load-time codes and encoding")
        var names: [String] = []
        for code in E.Code.allCases { names.append(code.rawValue) }
        let expected: [String] = ["version", "id", "mould", "seeds", "seedCells", "ticks", "dials", "locked",
                                  "target", "targetCells", "budget", "startSolved", "encoding"]
        #expect(names == expected)
        for code in E.Code.allCases {
            #expect(E(code, detail: "").reasonCode == "r3-g24." + code.rawValue)
        }
    }

    // MARK: Cells, rules, edits and judgements

    @Test func cellTextOrderAndRotation() throws {
        let cell: Cell = Cell(q: 1, r: -2)
        #expect(cell.text == "1.-2")
        #expect(Cell(q: -6, r: 0).text == "-6.0" && Cell(q: 0, r: 0).text == "0.0")
        let earlierRow: Bool = Cell(q: 5, r: -1) < Cell(q: -5, r: 0)
        #expect(earlierRow, "row-major: a lower row comes first whatever the column")
        let sameRow: Bool = Cell(q: -1, r: 2) < Cell(q: 0, r: 2)
        #expect(sameRow, "row-major: in one row the lower column comes first")
        let notBefore: Bool = Cell(q: 0, r: 0) < Cell(q: 0, r: 0)
        #expect(!notBefore, "a cell is not before itself")
        let unsorted: [Cell] = [Cell(q: 1, r: 1), Cell(q: 0, r: 0), Cell(q: -1, r: 1), Cell(q: 2, r: -1)]
        #expect(Self.texts(unsorted.sorted(), " ") == "2.-1 0.0 -1.1 1.1")
        let first: Cell = Cell(q: 1, r: 0).rotated()
        #expect(first == Cell(q: 0, r: 1), "1.0 → 0.1")
        #expect(first.rotated() == Cell(q: -1, r: 1), "0.1 → -1.1")
        var turned: Cell = cell
        for _ in 0..<6 { turned = turned.rotated() }
        #expect(turned == cell, "six turns give the cell back")
        let cellText: String = String(decoding: try CanonicalJSON.data(cell), as: UTF8.self)
        #expect(cellText == "{\"q\":1,\"r\":-2}\n")
        let cellBack: Cell = try JSONDecoder().decode(Cell.self, from: try CanonicalJSON.data(cell))
        #expect(cellBack == cell)
    }

    @Test func ruleLineEditEncodingAndJudgementTexts() throws {
        let rule: SnowflakeFoundryRule = SnowflakeFoundryRule(dials: [1, 1, 2, 0, 2, 1])
        #expect(rule.line == "112021")
        #expect(SnowflakeFoundryRule(dials: []).line == "", "no dial")
        let ruleText: String = String(decoding: try CanonicalJSON.data(rule), as: UTF8.self)
        #expect(ruleText == "{\"dials\":[1,1,2,0,2,1]}\n")
        let ruleBack: SnowflakeFoundryRule = try JSONDecoder().decode(SnowflakeFoundryRule.self,
                                                                      from: try CanonicalJSON.data(rule))
        #expect(ruleBack == rule)
        let edit: SnowflakeFoundryEdit = SnowflakeFoundryEdit(dial: 1, value: 2)
        #expect(edit.dial == 1 && edit.value == 2)
        let editText: String = String(decoding: try CanonicalJSON.data(edit), as: UTF8.self)
        #expect(editText == "{\"dial\":1,\"value\":2}\n")
        let editBack: SnowflakeFoundryEdit = try JSONDecoder().decode(SnowflakeFoundryEdit.self,
                                                                      from: try CanonicalJSON.data(edit))
        #expect(editBack == edit)
        let missing: SnowflakeFoundryJudgement = .missing(Cell(q: 1, r: -2))
        let excess: SnowflakeFoundryJudgement = .excess(Cell(q: 0, r: -3))
        #expect(SnowflakeFoundryJudgement.solved.canonicalText == "solved")
        #expect(missing.canonicalText == "missing:1.-2" && excess.canonicalText == "excess:0.-3")
        #expect(SnowflakeFoundryJudgement.impossible.canonicalText == "impossible")
    }

    // MARK: Derived values

    @Test func derivedValuesOfTheFixture() throws {
        let small: Level = try F.fxSmall()
        #expect(Self.texts(small.seeds, ";") == "0.0;1.1")
        #expect(Self.texts(small.target, " ") == Self.targetTexts[0])
        #expect(small.freeDials == [0, 1, 2, 3, 4, 5])
        #expect(small.startRule.line == "100220" && small.startRule.dials == small.dials)
        #expect(small.mould == [2, 3, 3, 2, 3, 3] && small.ticks == 4 && small.budget == 6)
        #expect(small.certifiedImpossible == false && small.version == 1 && small.locked.isEmpty)
        let locked: Level = try F.locked()
        #expect(locked.freeDials == [2, 3, 4, 5], "dials 0 and 1 are locked")
        #expect(locked.locked == [0, 1] && locked.startRule.line == "101202")
    }

    @Test func derivedValuesOfEveryLevel() throws {
        let levels: [Level] = try F.all()
        #expect(levels.count == Self.ids.count)
        let flagged: [Bool] = [false, true, true, true, false, false, false, false, false, false]
        for index in 0..<levels.count {
            let level: Level = levels[index]
            #expect(level.id == Self.ids[index])
            #expect(level.startRule.line == Self.startLines[index], "\(level.id) start rule")
            #expect(Self.texts(level.seeds, ";") == Self.seedTexts[index], "\(level.id) seeds")
            #expect(level.ticks == Self.tickCounts[index] && level.budget == Self.budgets[index], "\(level.id)")
            #expect(level.certifiedImpossible == flagged[index], "\(level.id) flag")
            let lockedExpected: [Int] = level.id == "r03-g24-locked" ? [0, 1] : []
            #expect(level.locked == lockedExpected, "\(level.id) locks only on r03-g24-locked")
            #expect(Self.texts(level.target, " ") == Self.targetTexts[index], "\(level.id) target = the model's list")
            #expect(level.target.count == Self.targetCounts[index], "\(level.id) target count")
            let plainCells: [Cell] = SnowflakeFoundryPlain.cells(level)
            #expect(plainCells.count == Self.cellCounts[index], "\(level.id) mould cells (independent evaluation)")
            let inside: Set<Cell> = Set(plainCells)
            for cell in level.target {
                #expect(inside.contains(cell), "\(level.id) target cell \(cell.text) in the mould")
            }
            let startText: String = SnowflakeFoundryPlain.judgeText(level, level.dials)
            #expect(startText != "solved", "\(level.id) start not solved (independent evaluation)")
        }
    }

    // MARK: Round trips and fingerprints

    @Test func tenLevelsRoundTripByteForByte() throws {
        let levels: [Level] = try F.all()
        #expect(levels.count == 10)
        var seen: Set<String> = []
        for index in 0..<levels.count {
            let level: Level = levels[index]
            let bytes: Data = level.canonicalData()
            #expect(bytes.last == 0x0A, "\(level.id) ends with LF")
            var lineFeeds: Int = 0
            for byte in bytes {
                #expect(byte != 0x0D && byte != 0x20, "\(level.id) has no CR and no spaces")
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
            checkPin("fingerprint \(index) \(level.id)", level.fingerprint, Self.pinnedFingerprints[index])
        }
        #expect(seen.count == 10, "ten distinct fingerprints")
    }

    /// The canonical text of r03-g24-fx-small (the model's `level_json`; its SHA-256 is research S7's prediction).
    static let smallText: String = "{\"budget\":6,\"certifiedImpossible\":false,\"dials\":[1,0,0,2,2,0],"
        + "\"id\":\"r03-g24-fx-small\",\"locked\":[],\"mould\":[2,3,3,2,3,3],\"seedQ\":[0,1],\"seedR\":[0,1],"
        + "\"targetQ\":[1,-1,1,-1,0,2,-2,0,1,-1,0,0],\"targetR\":[-3,-2,-2,-1,0,0,1,1,1,2,2,3],\"ticks\":4,"
        + "\"version\":1}\n"

    /// The canonical text of r03-g24-locked (dials 0 and 1 locked).
    static let lockedText: String = "{\"budget\":3,\"certifiedImpossible\":false,\"dials\":[1,0,1,2,0,2],"
        + "\"id\":\"r03-g24-locked\",\"locked\":[0,1],\"mould\":[2,3,3,2,3,3],\"seedQ\":[0,-1],\"seedR\":[0,2],"
        + "\"targetQ\":[0,1,2,-1,2,-2,2,-2,0,1,2,-2,0,-2,-1,0,1,-2,-1],"
        + "\"targetR\":[-3,-3,-3,-2,-2,-1,-1,0,0,0,0,1,1,2,2,2,2,3,3],\"ticks\":4,\"version\":1}\n"

    /// The canonical text of r03-g24-cx-symmetry (certified impossible).
    static let symmetryText: String = "{\"budget\":4,\"certifiedImpossible\":true,\"dials\":[1,0,0,0,0,0],"
        + "\"id\":\"r03-g24-cx-symmetry\",\"locked\":[],\"mould\":[2,2,2,2,2,2],\"seedQ\":[0],\"seedR\":[0],"
        + "\"targetQ\":[0,1],\"targetR\":[0,0],\"ticks\":3,\"version\":1}\n"

    @Test func storedFormIsSortedCompactJSON() throws {
        let level: Level = try F.fxSmall()
        let text: String = String(decoding: level.canonicalData(), as: UTF8.self)
        #expect(text == Self.smallText)
        #expect(try Level.decode(Data(Self.smallText.utf8)) == level)
        #expect(level.fingerprint == StableHash.sha256Hex(Array(Self.smallText.utf8)), "SHA-256 of the stored bytes")
        let locked: Level = try F.locked()
        #expect(String(decoding: locked.canonicalData(), as: UTF8.self) == Self.lockedText)
        let symmetry: Level = try F.cxSymmetry()
        #expect(String(decoding: symmetry.canonicalData(), as: UTF8.self) == Self.symmetryText)
    }

    // MARK: Refusals

    /// The refusals of the version, id, mould, seeds, seedCells, ticks and dials codes (tasks.md T-003).
    static func shapeRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        func add(_ label: String, _ code: E.Code, _ build: @escaping () throws(E) -> Level) {
            cases.append(Refusal(label: label, code: code, build: build))
        }
        add("version 2", .version) { () throws(E) -> Level in try Self.base(version: 2) }
        add("an id that is not a slug", .id) { () throws(E) -> Level in try Self.base(id: "Bad Id") }
        add("an id of 33", .id) { () throws(E) -> Level in try Self.base(id: String(repeating: "a", count: 33)) }
        add("5 bounds", .mould) { () throws(E) -> Level in try Self.base(mould: [2, 3, 3, 2, 3]) }
        add("a bound 0", .mould) { () throws(E) -> Level in try Self.base(mould: [0, 3, 3, 2, 3, 3]) }
        add("a bound 7", .mould) { () throws(E) -> Level in try Self.base(mould: [7, 3, 3, 2, 3, 3]) }
        add("the slack bound 2,6,3,2,3,3 (no cell has q + r = 6)", .mould) { () throws(E) -> Level in
            try Self.base(mould: [2, 6, 3, 2, 3, 3])
        }
        add("no seed", .seeds) { () throws(E) -> Level in try Self.base(seedQ: [], seedR: []) }
        add("4 seeds", .seeds) { () throws(E) -> Level in
            try Self.base(seedQ: [0, 0, 1, 1], seedR: [-1, 0, 0, 1])
        }
        add("unequal seed lists", .seeds) { () throws(E) -> Level in try Self.base(seedR: [0]) }
        add("a seed 3.0 outside the mould", .seedCells) { () throws(E) -> Level in
            try Self.base(seedQ: [0, 3], seedR: [0, 0])
        }
        add("seeds 1.1, 0.0 out of row-major order", .seedCells) { () throws(E) -> Level in
            try Self.base(seedQ: [1, 0], seedR: [1, 0])
        }
        add("a repeated seed", .seedCells) { () throws(E) -> Level in try Self.base(seedQ: [0, 0], seedR: [0, 0]) }
        add("ticks 0", .ticks) { () throws(E) -> Level in try Self.base(ticks: 0) }
        add("ticks 9", .ticks) { () throws(E) -> Level in try Self.base(ticks: 9) }
        add("5 dials", .dials) { () throws(E) -> Level in try Self.base(dials: [1, 0, 0, 2, 2]) }
        add("a dial 3", .dials) { () throws(E) -> Level in try Self.base(dials: [1, 0, 0, 3, 2, 0]) }
        add("a dial −1", .dials) { () throws(E) -> Level in try Self.base(dials: [1, 0, 0, 2, -1, 0]) }
        return cases
    }

    /// The refusals of the locked, target, targetCells, budget and startSolved codes (tasks.md T-003).
    static func ruleRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        func add(_ label: String, _ code: E.Code, _ build: @escaping () throws(E) -> Level) {
            cases.append(Refusal(label: label, code: code, build: build))
        }
        add("locked unsorted", .locked) { () throws(E) -> Level in try Self.base(locked: [1, 0]) }
        add("locked repeated", .locked) { () throws(E) -> Level in try Self.base(locked: [0, 0]) }
        add("locked 6", .locked) { () throws(E) -> Level in try Self.base(locked: [6]) }
        add("all six dials locked", .locked) { () throws(E) -> Level in try Self.base(locked: [0, 1, 2, 3, 4, 5]) }
        add("no target cell", .target) { () throws(E) -> Level in try Self.base(targetQ: [], targetR: []) }
        add("unequal target lists", .target) { () throws(E) -> Level in
            try Self.base(targetR: Array(Self.fixtureTargetR.dropLast()))
        }
        add("target cells out of row-major order", .target) { () throws(E) -> Level in
            try Self.base(targetQ: Array(Self.fixtureTargetQ.reversed()),
                          targetR: Array(Self.fixtureTargetR.reversed()))
        }
        add("a target cell 3.0 outside the mould (in row-major place)", .targetCells) { () throws(E) -> Level in
            try Self.base(targetQ: [1, -1, 1, -1, 0, 2, 3, -2, 0, 1, -1, 0, 0],
                          targetR: [-3, -2, -2, -1, 0, 0, 0, 1, 1, 1, 2, 2, 3])
        }
        add("a target without the seed 1.1", .targetCells) { () throws(E) -> Level in
            try Self.base(targetQ: [1, -1, 1, -1, 0, 2, -2, 0, -1, 0, 0],
                          targetR: [-3, -2, -2, -1, 0, 0, 1, 1, 2, 2, 3])
        }
        add("budget 0", .budget) { () throws(E) -> Level in try Self.base(budget: 0) }
        add("budget 41", .budget) { () throws(E) -> Level in try Self.base(budget: 41) }
        add("the fixture with its solving dials 112021 as start", .startSolved) { () throws(E) -> Level in
            try Self.base(dials: Self.solvingDials)
        }
        add("a solving start on a certified level", .startSolved) { () throws(E) -> Level in
            try Self.base(dials: Self.solvingDials, certifiedImpossible: true)
        }
        return cases
    }

    @Test func everyReasonCodeIsRefused() {
        var codes: Set<E.Code> = []
        var count: Int = 0
        let cases: [Refusal] = Self.shapeRefusals() + Self.ruleRefusals()
        for refusalCase in cases {
            let error: E? = Self.refusal(refusalCase.build)
            #expect(error?.code == refusalCase.code,
                    "\(refusalCase.label): \(error?.reasonCode ?? "accepted") \(error?.detail ?? "")")
            #expect(error?.reasonCode == "r3-g24." + refusalCase.code.rawValue, "\(refusalCase.label)")
            if error?.code == refusalCase.code { codes.insert(refusalCase.code) }
            count += 1
        }
        #expect(count >= 12, "at least one refusal per load-time code")
        var expected: Set<E.Code> = Set(E.Code.allCases)
        expected.remove(.encoding)
        #expect(expected.count == 12)
        #expect(codes == expected, "every load-time reason code (12) is exercised")
    }

    @Test func refusalDetailsNameTheValue() {
        let budget: E? = Self.refusal({ () throws(E) -> Level in try Self.base(budget: 41) })
        #expect(budget?.detail == "budget 41")
        let bound: E? = Self.refusal({ () throws(E) -> Level in try Self.base(mould: [0, 3, 3, 2, 3, 3]) })
        #expect(bound?.detail == "bound 0 is 0")
        let slack: E? = Self.refusal({ () throws(E) -> Level in try Self.base(mould: [2, 6, 3, 2, 3, 3]) })
        #expect(slack?.detail == "facet 1 touches no cell")
        let outside: E? = Self.refusal({ () throws(E) -> Level in try Self.base(seedQ: [0, 3], seedR: [0, 0]) })
        #expect(outside?.detail == "seed 3.0 outside the mould")
        let order: E? = Self.refusal({ () throws(E) -> Level in try Self.base(seedQ: [1, 0], seedR: [1, 0]) })
        #expect(order?.detail == "seed 0.0 not after 1.1")
        let dial: E? = Self.refusal({ () throws(E) -> Level in try Self.base(dials: [1, 0, 0, 3, 2, 0]) })
        #expect(dial?.detail == "dial 3 is 3")
        let all: E? = Self.refusal({ () throws(E) -> Level in try Self.base(locked: [0, 1, 2, 3, 4, 5]) })
        #expect(all?.detail == "every dial locked")
        let seedMissing: E? = Self.refusal({ () throws(E) -> Level in
            try Self.base(targetQ: [1, -1, 1, -1, 0, 2, -2, 0, -1, 0, 0],
                          targetR: [-3, -2, -2, -1, 0, 0, 1, 1, 2, 2, 3])
        })
        #expect(seedMissing?.detail == "seed 1.1 not a target cell")
        let solved: E? = Self.refusal({ () throws(E) -> Level in try Self.base(dials: Self.solvingDials) })
        #expect(solved?.detail == "start 112021 solved")
    }

    /// Cases with two bad values: the first in the validation order of data-model.md wins (one case per adjacent
    /// pair of the 12 load-time codes; each pair, and the later fault alone, checked with the model, 2026-12-23).
    static func orderRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        func add(_ label: String, _ code: E.Code, _ build: @escaping () throws(E) -> Level) {
            cases.append(Refusal(label: label, code: code, build: build))
        }
        add("version before id", .version) { () throws(E) -> Level in try Self.base(version: 2, id: "Bad") }
        add("id before mould", .id) { () throws(E) -> Level in try Self.base(id: "Bad", mould: [0, 3, 3, 2, 3, 3]) }
        add("mould before seeds", .mould) { () throws(E) -> Level in
            try Self.base(mould: [7, 3, 3, 2, 3, 3], seedQ: [], seedR: [])
        }
        add("seeds before seedCells", .seeds) { () throws(E) -> Level in
            try Self.base(seedQ: [1, 0, 1, 0], seedR: [1, 0, 0, -1])
        }
        add("seedCells before ticks", .seedCells) { () throws(E) -> Level in
            try Self.base(seedQ: [1, 0], seedR: [1, 0], ticks: 0)
        }
        add("ticks before dials", .ticks) { () throws(E) -> Level in
            try Self.base(ticks: 9, dials: [1, 0, 0, 2, 2])
        }
        add("dials before locked", .dials) { () throws(E) -> Level in
            try Self.base(dials: [1, 0, 0, 3, 2, 0], locked: [6])
        }
        add("locked before target", .locked) { () throws(E) -> Level in
            try Self.base(locked: [1, 0], targetQ: [], targetR: [])
        }
        add("target before targetCells", .target) { () throws(E) -> Level in
            try Self.base(targetQ: [3, 0], targetR: [0, 0])
        }
        add("targetCells before budget", .targetCells) { () throws(E) -> Level in
            try Self.base(targetQ: [1, -1, 1, -1, 0, 2, -2, 0, -1, 0, 0],
                          targetR: [-3, -2, -2, -1, 0, 0, 1, 1, 2, 2, 3],
                          budget: 0)
        }
        add("budget before startSolved", .budget) { () throws(E) -> Level in
            try Self.base(dials: Self.solvingDials, budget: 41)
        }
        return cases
    }

    @Test func refusalsFollowTheValidationOrder() {
        let cases: [Refusal] = Self.orderRefusals()
        #expect(cases.count == 11, "one case per adjacent pair of the 12 codes")
        for refusalCase in cases {
            let error: E? = Self.refusal(refusalCase.build)
            #expect(error?.code == refusalCase.code, "\(refusalCase.label): \(error?.reasonCode ?? "accepted")")
        }
        let laterAlone: E? = Self.refusal({ () throws(E) -> Level in try Self.base(targetQ: [0, 3], targetR: [0, 0]) })
        #expect(laterAlone?.code == .targetCells, "the target case's second fault alone is targetCells")
    }

    @Test func edgesThatAreAccepted() throws {
        let longID: Level = try Self.base(id: String(repeating: "z", count: 32))
        #expect(longID.id.count == Level.maxIDLength, "an id of 32")
        let small: Level = try Level(id: "r03-g24-edge", mould: [1, 1, 1, 1, 1, 1], seedQ: [0], seedR: [0], ticks: 1,
                                     dials: [1, 0, 0, 0, 0, 0], targetQ: [0, 1], targetR: [0, 0], budget: 1)
        #expect(SnowflakeFoundryPlain.cells(small).count == 7, "every bound 1: seven cells, every facet touched")
        let oneTick: Level = try Self.base(ticks: 1)
        let eightTicks: Level = try Self.base(ticks: 8)
        #expect(oneTick.ticks == 1 && eightTicks.ticks == Level.maxTicks, "ticks 1 and 8")
        let fiveLocked: Level = try Self.base(locked: [0, 1, 2, 3, 4])
        #expect(fiveLocked.freeDials == [5], "five dials locked, one free")
        let one: Level = try Self.base(budget: 1)
        let forty: Level = try Self.base(budget: 40)
        #expect(one.budget == 1 && forty.budget == Level.maxBudget, "budget 1 and 40")
        let flagged: Level = try Self.base(certifiedImpossible: true)
        #expect(flagged.certifiedImpossible, "the flag is not checked at load (the pipeline certifies it)")
        let wide: Level = try F.wide()
        #expect(wide.seeds.count == Level.maxSeeds && wide.ticks == Level.maxTicks, "three seeds, eight ticks")
        #expect(SnowflakeFoundryPlain.cells(wide).count == Level.maxCells, "every bound 6: 127 cells")
    }

    // MARK: Decoding

    @Test func decodeRefusesEveryNonCanonicalOrUnknownForm() throws {
        let text: String = Self.smallText
        #expect(Self.decodeRefusal(text) == nil, "the canonical form decodes")
        let unreadable: E? = Self.decodeRefusal("not json")
        #expect(unreadable?.reasonCode == "r3-g24.encoding" && unreadable?.detail == "unreadable")
        #expect(Self.decodeRefusal("")?.detail == "unreadable")
        let newer: String = text.replacingOccurrences(of: "\"version\":1", with: "\"version\":2")
        #expect(Self.decodeRefusal(newer)?.reasonCode == "r3-g24.version")
        let newerWithoutBudget: String = newer.replacingOccurrences(of: "\"budget\":6,", with: "")
        #expect(Self.decodeRefusal(newerWithoutBudget)?.reasonCode == "r3-g24.version", "the version is read first")
        let noBudget: String = text.replacingOccurrences(of: "\"budget\":6,", with: "")
        #expect(Self.decodeRefusal(noBudget)?.detail == "unreadable", "a missing field")
        let noLocked: String = text.replacingOccurrences(of: "\"locked\":[],", with: "")
        #expect(Self.decodeRefusal(noLocked)?.detail == "unreadable", "the locked list is always stored")
        let stringBudget: String = text.replacingOccurrences(of: "\"budget\":6", with: "\"budget\":\"6\"")
        #expect(Self.decodeRefusal(stringBudget)?.detail == "unreadable", "a mistyped field")
        let nestedMould: String = text.replacingOccurrences(of: "\"mould\":[2,3,3,2,3,3]",
                                                            with: "\"mould\":[[2],[3],[3],[2],[3],[3]]")
        #expect(Self.decodeRefusal(nestedMould)?.detail == "unreadable", "the mould is a flat array")
        let budget: String = text.replacingOccurrences(of: "\"budget\":6", with: "\"budget\":41")
        #expect(Self.decodeRefusal(budget)?.reasonCode == "r3-g24.budget", "decoding re-checks the rules")
        let slack: String = text.replacingOccurrences(of: "\"mould\":[2,3,3,2,3,3]", with: "\"mould\":[2,6,3,2,3,3]")
        #expect(Self.decodeRefusal(slack)?.reasonCode == "r3-g24.mould", "a slack bound")
        let solvedText: String = text.replacingOccurrences(of: "\"dials\":[1,0,0,2,2,0]",
                                                           with: "\"dials\":[1,1,2,0,2,1]")
        #expect(Self.decodeRefusal(solvedText)?.reasonCode == "r3-g24.startSolved", "a solving start")
        let spaced: String = text.replacingOccurrences(of: "\"budget\":6", with: "\"budget\": 6")
        let noncanonical: E? = Self.decodeRefusal(spaced)
        #expect(noncanonical?.reasonCode == "r3-g24.encoding" && noncanonical?.detail == "noncanonical", "whitespace")
        let noLineFeed: String = String(text.dropLast())
        #expect(Self.decodeRefusal(noLineFeed)?.detail == "noncanonical", "no final LF")
        let crlf: String = String(text.dropLast()) + "\r\n"
        #expect(Self.decodeRefusal(crlf)?.detail == "noncanonical", "a CR LF ending")
        let extra: String = text.replacingOccurrences(of: "\"budget\":6,", with: "\"budget\":6,\"bonus\":1,")
        #expect(Self.decodeRefusal(extra)?.detail == "noncanonical", "an unknown key")
        let reordered: String = text.replacingOccurrences(of: "{\"budget\":6,\"certifiedImpossible\":false,",
                                                          with: "{\"certifiedImpossible\":false,\"budget\":6,")
        #expect(Self.decodeRefusal(reordered)?.detail == "noncanonical", "unsorted keys")
    }

    @Test func decodeKeepsTheCertifiedFlag() throws {
        let flagged: String = Self.smallText.replacingOccurrences(of: "\"certifiedImpossible\":false",
                                                                  with: "\"certifiedImpossible\":true")
        let decoded: Level = try Level.decode(Data(flagged.utf8))
        #expect(decoded.certifiedImpossible, "the flag round-trips")
        #expect(decoded.canonicalData() == Data(flagged.utf8))
        let plain: Level = try F.fxSmall()
        #expect(decoded.fingerprint != plain.fingerprint, "the flag is part of the fingerprint")
        let symmetry: Level = try F.cxSymmetry()
        #expect(try Level.decode(Data(Self.symmetryText.utf8)) == symmetry, "a certified level round-trips")
        let locked: Level = try F.locked()
        #expect(try Level.decode(Data(Self.lockedText.utf8)) == locked, "a level with locked dials round-trips")
    }

    // MARK: Fixture helpers

    @Test func variantRevalidatesTheCopy() throws {
        let reach: Level = try F.cxReach()
        let target: [Cell] = F.cells("0.-2 2.-2 -2.0 0.0 1.0 0.1 1.1 -2.2 -1.3")
        let open: Level = try F.variant(reach, target: Array(target.reversed()), start: [1, 0, 0, 2, 2, 0])
        #expect(!open.certifiedImpossible && open.id == "r03-g24-cx-reach-v", "the flag is cleared, the id marked")
        #expect(Self.texts(open.target, " ") == "0.-2 2.-2 -2.0 0.0 1.0 0.1 1.1 -2.2 -1.3", "sorted row-major")
        #expect(open.ticks == reach.ticks && open.budget == reach.budget && open.mould == reach.mould)
        let longer: Level = try F.variant(reach, target: target, start: [1, 0, 0, 2, 2, 0], ticks: 4)
        #expect(longer.ticks == 4, "the tick count can change")
        let small: Level = try F.fxSmall()
        let solvedStart: E? = Self.refusal({ () throws(E) -> Level in
            try F.variant(small, target: small.target, start: Self.solvingDials)
        })
        #expect(solvedStart?.code == .startSolved, "a solving start is refused")
        let outside: E? = Self.refusal({ () throws(E) -> Level in
            try F.variant(small, target: [Cell(q: 0, r: 0), Cell(q: 1, r: 1), Cell(q: 3, r: 0)], start: small.dials)
        })
        #expect(outside?.code == .targetCells, "a target cell outside the mould is refused")
    }

    @Test func ruleEnumerationAndSequence() throws {
        let small: Level = try F.fxSmall()
        let rules: [SnowflakeFoundryRule] = F.allRules(small)
        #expect(rules.count == 729, "3^6 rules")
        #expect(rules.first?.line == "000000" && rules.last?.line == "222222")
        var lines: [String] = []
        for rule in rules { lines.append(rule.line) }
        #expect(lines == lines.sorted(), "lexicographic order of the line")
        #expect(Set(lines).count == 729, "no repeat")
        let locked: Level = try F.locked()
        let lockedRules: [SnowflakeFoundryRule] = F.allRules(locked)
        #expect(lockedRules.count == 81, "3^4 rules: dials 0 and 1 stay locked")
        var keepsLocked: Bool = true
        for rule in lockedRules where rule.dials[0] != 1 || rule.dials[1] != 0 { keepsLocked = false }
        #expect(keepsLocked, "the locked dials keep their stored values")
        #expect(lockedRules.first?.line == "100000" && lockedRules.last?.line == "102222")
        var first: SnowflakeFoundryLCG = SnowflakeFoundryLCG()
        var second: SnowflakeFoundryLCG = SnowflakeFoundryLCG(seed: 1)
        var same: Bool = true
        var inRange: Bool = true
        for _ in 0..<20 {
            let left: Int = first.next(below: 729)
            let right: Int = second.next(below: 729)
            if left != right { same = false }
            if left < 0 || left >= 729 { inRange = false }
        }
        #expect(same && inRange, "the sequence is deterministic and inside its bound")
    }
}
