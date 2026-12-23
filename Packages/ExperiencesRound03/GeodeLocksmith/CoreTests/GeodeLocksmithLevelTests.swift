// GeodeLocksmithLevelTests — feature R03-G25-01 T-R03G2501-007 (agent A) (data-model.md; contract
// geode-locksmith-core.md). The level ranges, the ten fixed levels of `GeodeLocksmithFixtures` (R 2 and 3, 3 … 17
// crystals, budget 1 … 12) that round-trip byte for byte with pinned fingerprints, the canonical stored form of
// contract §Texts (sorted keys, no whitespace, one LF), the crystals and targets against the model's lists, the derived
// crystals, crystals per ring, target, free rings and start state, `GeodeLocksmithState` (line, encoding),
// `GeodeLocksmithEdit` (encoding) and `GeodeLocksmithJudgement` (texts), at least one refusal per `r3-g25.*` load-time
// reason code (13) with the cases of tasks.md T-007, the validation order of data-model.md, the accepted edges and the
// decode refusals for unreadable, newer-version, mistyped and non-canonical bytes (`encoding`).
//
// Predictions of the independent model (research S7, 2026-12-23): ed55e530…5da367c1 (fx-small), 9b14d993…9f09ac2d
// (cx-mass), 74f06362…161a63c5 (cx-shape), 0f8eb52e…14f15eec (cx-cleave), bb3d43ff…f52ec8e7 (solo), 53b292fd…06be7c26
// (locked), 3f0f5d09…9478b61e (plain), 8548d8fc…ba3589b9 (deep), 291a79b7…faf077bd (wide), 864d1477…e4333a8b (tight)
// — the lead compares the printed values with the full predictions of research S7 before pinning. Every canonical
// text and cell list below was printed by the model (`level_json`, `LEVELS`, `allcrystals`); every refusal and order
// case was checked with the model's `validate` (which matches the order of data-model.md from `rings` on),
// 2026-12-23. Row-major order faults cannot be expressed in the model (it sorts its lists) and follow data-model.md
// directly.
//
// Pinning rule (tasks.md): a pinned value "RECORD" prints the computed value and records an Issue; the lead pins the
// value after two host runs agree. Explicit types, plain loops, fixed values.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import GeodeLocksmithCore

@Suite struct GeodeLocksmithLevelTests {
    typealias Level = GeodeLocksmithLevel
    typealias E = GeodeLocksmithError
    typealias F = GeodeLocksmithFixtures
    typealias State = GeodeLocksmithState

    // MARK: Pinned values (RECORD: the lead fills these in after two agreeing host runs)

    /// The pinned fingerprints of ``GeodeLocksmithFixtures/all()``, in order. "RECORD" until the lead pins the values
    /// printed by two agreeing host runs; a "RECORD" pin records an Issue.
    static let pinnedFingerprints: [String] = [
        "ed55e530990641e882eab00deedc3b03572a938b09b78c435ea14ab05da367c1", // r03-g25-fx-small
        "9b14d993a579bb775cf9c9e63cbf94e3024c0b3a93d4a64eca386b8d9f09ac2d", // r03-g25-cx-mass
        "74f063628f6f0ff214187c7454431248f4691108a4e5e85a4528d256161a63c5", // r03-g25-cx-shape
        "0f8eb52e46cca980f128d139518ac9dffeda56d92070b82201892af614f15eec", // r03-g25-cx-cleave
        "bb3d43ffc4bdcdfecc120b9aadb6bcc14a67d5a995706c68b80b676af52ec8e7", // r03-g25-solo
        "53b292fd3c1dec1899c6a4fd03d1907b3496f42d0143d85864aa8dbe06be7c26", // r03-g25-locked
        "3f0f5d09094d00042387e6f82cfd8979f0c30f272a9233893cd391769478b61e", // r03-g25-plain
        "8548d8fcd228b1e375b7ef89d9fadce6f9d57f8c7f1c0a09646b7705ba3589b9", // r03-g25-deep
        "291a79b74e569c2ca88f7d9fe8e1f1cb9e3bc788546c455524b1fdbbfaf077bd", // r03-g25-wide
        "864d147774d78b52db958e9e72d2c2c8e48ac2bd374dd4c4a58ba613e4333a8b", // r03-g25-tight
    ]

    /// The short names of ``GeodeLocksmithFixtures/all()`` (the ids without "r03-g25-"), in order.
    static let names: [String] = ["fx-small", "cx-mass", "cx-shape", "cx-cleave", "solo", "locked", "plain", "deep",
                                  "wide", "tight"]

    /// The ring counts of the ten levels.
    static let ringCounts: [Int] = [2, 2, 2, 2, 2, 2, 2, 3, 3, 2]

    /// The start states of the ten levels (data-model.md §Fixed levels).
    static let startLines: [String] = ["51/1/1", "51/1/1", "00/0/0", "01/0/0", "20/5/-1", "00/2/0", "04/3/-1",
                                       "315/5/0", "341/5/3", "13/0/1"]

    /// The locked rings of the ten levels.
    static let lockedRings: [[Int]] = [[], [], [], [], [0], [1], [], [], [], []]

    /// The free rings of the ten levels.
    static let freeRingLists: [[Int]] = [[0, 1], [0, 1], [0, 1], [0, 1], [1], [0], [0, 1], [0, 1, 2], [0, 1, 2],
                                         [0, 1]]

    /// The budgets of the ten levels.
    static let budgets: [Int] = [6, 4, 4, 6, 5, 5, 8, 8, 12, 1]

    /// The certified flags of the ten levels (the three `cx` levels only).
    static let certifiedFlags: [Bool] = [false, true, true, true, false, false, false, false, false, false]

    /// The stored crystals of the ten levels as printed by the model (`allcrystals`), row-major, joined by " ".
    static let crystalTexts: [String] = [
        "2.-2 0.-1 1.-1 2.0 -2.1",
        "2.-2 0.-1 1.-1 2.0 -2.1",
        "2.-2 2.-1 1.0",
        "2.-2 0.-1 -1.0 1.0 0.1 -2.2",
        "1.-1 2.0 0.1 1.1 -1.2",
        "2.-2 0.-1 -2.0 -1.0 -1.1 -2.2 0.2",
        "0.-2 2.-2 1.-1 1.0 2.0 -2.1 0.1 1.1",
        "1.-3 2.-2 0.-1 1.-1 2.-1 -2.1 1.2 -3.3 0.3",
        "0.-3 1.-3 2.-3 -1.-2 1.-2 2.-2 -1.-1 0.-1 -2.0 -1.0 -3.1 0.1 2.1 -2.2 0.2 -3.3 -2.3",
        "-2.0 -1.0 0.1 1.1 -2.2 -1.2",
    ]

    /// The stored crystals per ring index of the ten levels as printed by the model (`LEVELS`), each ring's cells
    /// row-major joined by " ", rings joined by " | ".
    static let ringTexts: [String] = [
        "0.-1 1.-1 | 2.-2 2.0 -2.1",
        "0.-1 1.-1 | 2.-2 2.0 -2.1",
        "1.0 | 2.-2 2.-1",
        "0.-1 -1.0 1.0 0.1 | 2.-2 -2.2",
        "1.-1 0.1 | 2.0 1.1 -1.2",
        "0.-1 -1.0 -1.1 | 2.-2 -2.0 -2.2 0.2",
        "1.-1 1.0 0.1 | 0.-2 2.-2 2.0 -2.1 1.1",
        "0.-1 1.-1 | 2.-2 2.-1 -2.1 | 1.-3 1.2 -3.3 0.3",
        "0.-1 -1.0 0.1 | 1.-2 2.-2 -1.-1 -2.0 -2.2 0.2 | 0.-3 1.-3 2.-3 -1.-2 -3.1 2.1 -3.3 -2.3",
        "-1.0 0.1 | -2.0 1.1 -2.2 -1.2",
    ]

    /// The target cells of the ten levels as printed by the model (`LEVELS`), row-major, joined by " ".
    static let targetTexts: [String] = [
        "2.-1 -2.0 -1.0 -1.1",
        "1.0 -1.1 0.1",
        "2.-2 0.2",
        "2.-2 -2.2",
        "2.0 0.1 1.1",
        "2.-2 1.-1 -2.2 0.2",
        "0.-2 1.-2 -2.0 -1.0 -1.1 -2.2",
        "2.-1 3.-1 3.0 -1.1 0.1 0.3",
        "0.-3 1.-3 2.-3 -1.-2 2.-2 1.-1 2.0 -1.1 0.1 2.1 -1.2 0.2",
        "0.-2 -1.-1 0.-1 -2.1 -1.1",
    ]

    /// The physical judgements of the ten starts (data-model.md §Fixed levels; the model's `judge`).
    static let startJudgements: [String] = ["missing:2.-1", "missing:1.0", "missing:2.-2", "missing:2.-2",
                                            "missing:2.0", "missing:1.-1", "missing:0.-2", "missing:2.-1",
                                            "missing:0.-3", "missing:0.-2"]

    /// The state counts of the ten levels: 6 · (2R + 1) · 6^free.
    static let stateCounts: [Int] = [1_080, 1_080, 1_080, 1_080, 180, 180, 1_080, 9_072, 9_072, 1_080]

    /// The fixture's crystal columns (row-major with ``fixtureCrystalR``).
    static let fixtureCrystalQ: [Int] = [2, 0, 1, 2, -2]
    /// The fixture's crystal rows.
    static let fixtureCrystalR: [Int] = [-2, -1, -1, 0, 1]
    /// The fixture's target columns (row-major with ``fixtureTargetR``).
    static let fixtureTargetQ: [Int] = [2, -2, -1, -1]
    /// The fixture's target rows.
    static let fixtureTargetR: [Int] = [-1, 0, 0, 1]
    /// The fixture's crystal columns with the core 0.0 in row-major place.
    static let coreCrystalQ: [Int] = [2, 0, 1, 0, 2, -2]
    /// The fixture's crystal rows with the core 0.0 in row-major place.
    static let coreCrystalR: [Int] = [-2, -1, -1, 0, 0, 1]
    /// The fixture's target columns with the core 0.0 in row-major place.
    static let coreTargetQ: [Int] = [2, -2, -1, 0, -1]
    /// The fixture's target rows with the core 0.0 in row-major place.
    static let coreTargetR: [Int] = [-1, 0, 0, 0, 1]

    // MARK: Helpers

    /// The fixture r03-g25-fx-small (id "r03-g25-base") with the given arguments replaced.
    static func base(version: Int = 1, id: String = "r03-g25-base", rings: Int = 2,
                     crystalQ: [Int] = GeodeLocksmithLevelTests.fixtureCrystalQ,
                     crystalR: [Int] = GeodeLocksmithLevelTests.fixtureCrystalR, turns: [Int] = [5, 1],
                     cutNormal: Int = 1, cutOffset: Int = 1, locked: [Int] = [],
                     targetQ: [Int] = GeodeLocksmithLevelTests.fixtureTargetQ,
                     targetR: [Int] = GeodeLocksmithLevelTests.fixtureTargetR,
                     budget: Int = 6, certifiedImpossible: Bool = false) throws(E) -> Level {
        try Level(version: version, id: id, rings: rings, crystalQ: crystalQ, crystalR: crystalR, turns: turns,
                  cutNormal: cutNormal, cutOffset: cutOffset, locked: locked, targetQ: targetQ, targetR: targetR,
                  budget: budget, certifiedImpossible: certifiedImpossible)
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
    static func texts(_ cells: [HexCell], _ separator: String) -> String {
        var parts: [String] = []
        for cell in cells { parts.append(cell.text) }
        return parts.joined(separator: separator)
    }

    /// The crystals per ring index 0 … R − 1 of `level`, rings joined by " | ".
    static func ringText(_ level: Level) -> String {
        var parts: [String] = []
        for ring in 0..<level.rings { parts.append(texts(level.crystals(ring: ring), " ")) }
        return parts.joined(separator: " | ")
    }

    /// One refusal case: a label, the expected code and the build that must throw it.
    struct Refusal {
        let label: String
        let code: E.Code
        let build: () throws(E) -> Level
    }

    // MARK: Ranges

    @Test func rangesAndConstants() {
        #expect(Level.schemaVersion == 1 && Level.minRings == 2 && Level.maxRings == 3)
        #expect(Level.turnCount == 6 && Level.normalCount == 6 && Level.maxCells == 36)
        #expect(Level.maxBudget == 40 && Level.digestLimit == 9_072 && Level.maxIDLength == 32)
        let error: E = E(.crystalCells, detail: "crystal 0.0 off the rings")
        #expect(error.reasonCode == "r3-g25.crystalCells" && error.detail == "crystal 0.0 off the rings")
        let coded: any ReasonCodedError = error
        #expect(coded.reasonCode == "r3-g25.crystalCells", "the error conforms to ReasonCodedError")
        #expect(E.Code.allCases.count == 14, "13 load-time codes and encoding")
        var names: [String] = []
        for code in E.Code.allCases { names.append(code.rawValue) }
        let expected: [String] = ["version", "id", "rings", "crystals", "crystalCells", "turns", "cutNormal",
                                  "cutOffset", "locked", "target", "targetCells", "budget", "startSolved", "encoding"]
        #expect(names == expected)
        for code in E.Code.allCases {
            #expect(E(code, detail: "").reasonCode == "r3-g25." + code.rawValue)
        }
    }

    // MARK: States, edits and judgements

    @Test func stateLineAndEncoding() throws {
        let start: State = State(turns: [5, 1], cutNormal: 1, cutOffset: 1)
        #expect(start.line == "51/1/1")
        #expect(State(turns: [3, 1, 5], cutNormal: 5, cutOffset: 0).line == "315/5/0")
        #expect(State(turns: [2, 0], cutNormal: 5, cutOffset: -1).line == "20/5/-1")
        #expect(State(turns: [], cutNormal: 0, cutOffset: 0).line == "/0/0", "no turn")
        let stateText: String = String(decoding: try CanonicalJSON.data(start), as: UTF8.self)
        #expect(stateText == "{\"cutNormal\":1,\"cutOffset\":1,\"turns\":[5,1]}\n")
        let stateBack: State = try JSONDecoder().decode(State.self, from: try CanonicalJSON.data(start))
        #expect(stateBack == start)
        let parsed: State = F.state("20/5/-1")
        #expect(parsed.turns == [2, 0] && parsed.cutNormal == 5 && parsed.cutOffset == -1, "the fixture reader")
        #expect(F.state("315/5/0") == State(turns: [3, 1, 5], cutNormal: 5, cutOffset: 0))
    }

    @Test func editEncodingAndJudgementTexts() throws {
        let edits: [GeodeLocksmithEdit] = [.turnRing(ring: 1, step: -1), .turnCut(step: 1), .shiftCut(step: -1)]
        for edit in edits {
            let back: GeodeLocksmithEdit = try JSONDecoder().decode(GeodeLocksmithEdit.self,
                                                                    from: try CanonicalJSON.data(edit))
            #expect(back == edit, "\(edit) round-trips")
        }
        #expect(GeodeLocksmithEdit.turnRing(ring: 0, step: 1) != GeodeLocksmithEdit.turnRing(ring: 0, step: -1))
        let missing: GeodeLocksmithJudgement = .missing(HexCell(q: 2, r: -1))
        let excess: GeodeLocksmithJudgement = .excess(HexCell(q: -2, r: 2))
        #expect(GeodeLocksmithJudgement.solved.canonicalText == "solved")
        #expect(missing.canonicalText == "missing:2.-1" && excess.canonicalText == "excess:-2.2")
        #expect(GeodeLocksmithJudgement.impossible.canonicalText == "impossible")
    }

    // MARK: Derived values

    @Test func derivedValuesOfTheFixture() throws {
        let small: Level = try F.fxSmall()
        #expect(Self.texts(small.crystals, " ") == "2.-2 0.-1 1.-1 2.0 -2.1", "row-major")
        #expect(Self.texts(small.crystals(ring: 0), " ") == "0.-1 1.-1")
        #expect(Self.texts(small.crystals(ring: 1), " ") == "2.-2 2.0 -2.1")
        #expect(small.crystals(ring: 2).isEmpty && small.crystals(ring: -1).isEmpty, "[] outside 0 … R − 1")
        #expect(Self.texts(small.target, " ") == "2.-1 -2.0 -1.0 -1.1")
        #expect(small.freeRings == [0, 1])
        #expect(small.startState.line == "51/1/1" && small.startState.turns == small.turns)
        #expect(small.rings == 2 && small.budget == 6 && small.cutNormal == 1 && small.cutOffset == 1)
        #expect(small.certifiedImpossible == false && small.version == 1 && small.locked.isEmpty)
        let solo: Level = try F.solo()
        #expect(solo.freeRings == [1] && solo.locked == [0] && solo.startState.line == "20/5/-1")
        let locked: Level = try F.locked()
        #expect(locked.freeRings == [0] && locked.locked == [1] && locked.startState.line == "00/2/0")
        let deep: Level = try F.deep()
        #expect(deep.startState.line == "315/5/0" && deep.freeRings == [0, 1, 2])
        #expect(Self.texts(deep.crystals(ring: 2), " ") == "1.-3 1.2 -3.3 0.3" && deep.crystals(ring: 3).isEmpty)
    }

    @Test func derivedValuesOfEveryLevel() throws {
        let levels: [Level] = try F.all()
        #expect(levels.count == Self.names.count)
        for index in 0..<levels.count {
            let level: Level = levels[index]
            #expect(level.id == "r03-g25-" + Self.names[index])
            #expect(level.rings == Self.ringCounts[index], "\(level.id) rings")
            #expect(level.startState.line == Self.startLines[index], "\(level.id) start")
            #expect(level.locked == Self.lockedRings[index], "\(level.id) locks only on solo and locked")
            #expect(level.freeRings == Self.freeRingLists[index], "\(level.id) free rings")
            #expect(level.budget == Self.budgets[index], "\(level.id) budget")
            #expect(level.certifiedImpossible == Self.certifiedFlags[index], "\(level.id) flag")
            #expect(Self.texts(level.crystals, " ") == Self.crystalTexts[index], "\(level.id) crystals = model")
            #expect(Self.ringText(level) == Self.ringTexts[index], "\(level.id) rings = model")
            #expect(Self.texts(level.target, " ") == Self.targetTexts[index], "\(level.id) target = model")
            let startText: String = GeodeLocksmithPlain.judgeText(level, level.startState)
            #expect(startText == Self.startJudgements[index], "\(level.id) start judgement (independent evaluation)")
            #expect(F.allStates(level).count == Self.stateCounts[index], "\(level.id) state count")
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
            checkPin("fingerprint." + Self.names[index], level.fingerprint, Self.pinnedFingerprints[index])
        }
        #expect(seen.count == 10, "ten distinct fingerprints")
    }

    /// The canonical text of r03-g25-fx-small (contract §Texts; the model's `level_json`).
    static let smallText: String = "{\"budget\":6,\"certifiedImpossible\":false,\"crystalQ\":[2,0,1,2,-2],"
        + "\"crystalR\":[-2,-1,-1,0,1],\"cutNormal\":1,\"cutOffset\":1,\"id\":\"r03-g25-fx-small\",\"locked\":[],"
        + "\"rings\":2,\"targetQ\":[2,-2,-1,-1],\"targetR\":[-1,0,0,1],\"turns\":[5,1],\"version\":1}\n"

    /// The canonical text of r03-g25-solo (ring index 0 locked).
    static let soloText: String = "{\"budget\":5,\"certifiedImpossible\":false,\"crystalQ\":[1,2,0,1,-1],"
        + "\"crystalR\":[-1,0,1,1,2],\"cutNormal\":5,\"cutOffset\":-1,\"id\":\"r03-g25-solo\",\"locked\":[0],"
        + "\"rings\":2,\"targetQ\":[2,0,1],\"targetR\":[0,1,1],\"turns\":[2,0],\"version\":1}\n"

    /// The canonical text of r03-g25-cx-mass (certified impossible).
    static let massText: String = "{\"budget\":4,\"certifiedImpossible\":true,\"crystalQ\":[2,0,1,2,-2],"
        + "\"crystalR\":[-2,-1,-1,0,1],\"cutNormal\":1,\"cutOffset\":1,\"id\":\"r03-g25-cx-mass\",\"locked\":[],"
        + "\"rings\":2,\"targetQ\":[1,-1,0],\"targetR\":[0,1,1],\"turns\":[5,1],\"version\":1}\n"

    /// The canonical text of r03-g25-deep (three rings).
    static let deepText: String = "{\"budget\":8,\"certifiedImpossible\":false,\"crystalQ\":[1,2,0,1,2,-2,1,-3,0],"
        + "\"crystalR\":[-3,-2,-1,-1,-1,1,2,3,3],\"cutNormal\":5,\"cutOffset\":0,\"id\":\"r03-g25-deep\","
        + "\"locked\":[],\"rings\":3,\"targetQ\":[2,3,3,-1,0,0],\"targetR\":[-1,-1,0,1,1,3],\"turns\":[3,1,5],"
        + "\"version\":1}\n"

    @Test func storedFormIsSortedCompactJSON() throws {
        let level: Level = try F.fxSmall()
        let text: String = String(decoding: level.canonicalData(), as: UTF8.self)
        #expect(text == Self.smallText, "the fixture's bytes equal contract §Texts exactly")
        #expect(try Level.decode(Data(Self.smallText.utf8)) == level)
        #expect(level.fingerprint == StableHash.sha256Hex(Array(Self.smallText.utf8)), "SHA-256 of the stored bytes")
        let solo: Level = try F.solo()
        #expect(String(decoding: solo.canonicalData(), as: UTF8.self) == Self.soloText)
        let mass: Level = try F.cxMass()
        #expect(String(decoding: mass.canonicalData(), as: UTF8.self) == Self.massText)
        let deep: Level = try F.deep()
        #expect(String(decoding: deep.canonicalData(), as: UTF8.self) == Self.deepText)
    }

    // MARK: Refusals

    /// The refusals of the version, id, rings, crystals, crystalCells and turns codes (tasks.md T-007).
    static func shapeRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        func add(_ label: String, _ code: E.Code, _ build: @escaping () throws(E) -> Level) {
            cases.append(Refusal(label: label, code: code, build: build))
        }
        add("version 2", .version) { () throws(E) -> Level in try Self.base(version: 2) }
        add("an id that is not a slug", .id) { () throws(E) -> Level in try Self.base(id: "Bad Id") }
        add("an id of 33", .id) { () throws(E) -> Level in try Self.base(id: String(repeating: "a", count: 33)) }
        add("rings 1", .rings) { () throws(E) -> Level in try Self.base(rings: 1) }
        add("rings 4", .rings) { () throws(E) -> Level in try Self.base(rings: 4) }
        add("no crystal", .crystals) { () throws(E) -> Level in try Self.base(crystalQ: [], crystalR: []) }
        add("37 crystals", .crystals) { () throws(E) -> Level in
            try Self.base(crystalQ: Array(repeating: 1, count: 37), crystalR: Array(repeating: 0, count: 37))
        }
        add("unequal crystal lists", .crystals) { () throws(E) -> Level in try Self.base(crystalR: [-2, -1, -1, 0]) }
        add("a crystal on the core 0.0", .crystalCells) { () throws(E) -> Level in
            try Self.base(crystalQ: Self.coreCrystalQ, crystalR: Self.coreCrystalR)
        }
        add("a crystal 3.-3 at distance 3 on R = 2", .crystalCells) { () throws(E) -> Level in
            try Self.base(crystalQ: [3, 2, 0, 1, 2, -2], crystalR: [-3, -2, -1, -1, 0, 1])
        }
        add("crystals 0.-1, 2.-2 out of row-major order", .crystalCells) { () throws(E) -> Level in
            try Self.base(crystalQ: [0, 2, 1, 2, -2], crystalR: [-1, -2, -1, 0, 1])
        }
        add("a repeated crystal", .crystalCells) { () throws(E) -> Level in
            try Self.base(crystalQ: [2, 2, 0, 1, 2, -2], crystalR: [-2, -2, -1, -1, 0, 1])
        }
        add("no crystal on ring 1", .crystalCells) { () throws(E) -> Level in
            try Self.base(crystalQ: [2, 2, -2], crystalR: [-2, 0, 1])
        }
        add("1 turn", .turns) { () throws(E) -> Level in try Self.base(turns: [5]) }
        add("3 turns", .turns) { () throws(E) -> Level in try Self.base(turns: [5, 1, 0]) }
        add("a turn 6", .turns) { () throws(E) -> Level in try Self.base(turns: [6, 1]) }
        add("a turn −1", .turns) { () throws(E) -> Level in try Self.base(turns: [-1, 1]) }
        return cases
    }

    /// The refusals of the cutNormal, cutOffset, locked, target, targetCells, budget and startSolved codes.
    static func ruleRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        func add(_ label: String, _ code: E.Code, _ build: @escaping () throws(E) -> Level) {
            cases.append(Refusal(label: label, code: code, build: build))
        }
        add("normal 6", .cutNormal) { () throws(E) -> Level in try Self.base(cutNormal: 6) }
        add("normal −1", .cutNormal) { () throws(E) -> Level in try Self.base(cutNormal: -1) }
        add("offset 3 on R = 2", .cutOffset) { () throws(E) -> Level in try Self.base(cutOffset: 3) }
        add("offset −3 on R = 2", .cutOffset) { () throws(E) -> Level in try Self.base(cutOffset: -3) }
        add("locked unsorted", .locked) { () throws(E) -> Level in try Self.base(locked: [1, 0]) }
        add("locked repeated", .locked) { () throws(E) -> Level in try Self.base(locked: [0, 0]) }
        add("locked 2 on R = 2", .locked) { () throws(E) -> Level in try Self.base(locked: [2]) }
        add("three locked entries on R = 2", .locked) { () throws(E) -> Level in try Self.base(locked: [0, 1, 2]) }
        add("no target cell", .target) { () throws(E) -> Level in try Self.base(targetQ: [], targetR: []) }
        add("37 target cells", .target) { () throws(E) -> Level in
            try Self.base(targetQ: Array(repeating: 1, count: 37), targetR: Array(repeating: 0, count: 37))
        }
        add("unequal target lists", .target) { () throws(E) -> Level in try Self.base(targetR: [-1, 0, 0]) }
        add("target cells out of row-major order", .target) { () throws(E) -> Level in
            try Self.base(targetQ: Array(Self.fixtureTargetQ.reversed()),
                          targetR: Array(Self.fixtureTargetR.reversed()))
        }
        add("a target cell 0.0", .targetCells) { () throws(E) -> Level in
            try Self.base(targetQ: Self.coreTargetQ, targetR: Self.coreTargetR)
        }
        add("a target cell 3.-1 at distance 3 on R = 2", .targetCells) { () throws(E) -> Level in
            try Self.base(targetQ: [2, 3, -2, -1, -1], targetR: [-1, -1, 0, 0, 1])
        }
        add("budget 0", .budget) { () throws(E) -> Level in try Self.base(budget: 0) }
        add("budget 41", .budget) { () throws(E) -> Level in try Self.base(budget: 41) }
        add("the fixture with its solving state 43/2/1 as start", .startSolved) { () throws(E) -> Level in
            try Self.base(turns: [4, 3], cutNormal: 2, cutOffset: 1)
        }
        add("a solving start on a certified level", .startSolved) { () throws(E) -> Level in
            try Self.base(turns: [4, 3], cutNormal: 2, cutOffset: 1, certifiedImpossible: true)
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
            #expect(error?.reasonCode == "r3-g25." + refusalCase.code.rawValue, "\(refusalCase.label)")
            if error?.code == refusalCase.code { codes.insert(refusalCase.code) }
            count += 1
        }
        #expect(count >= 13, "at least one refusal per load-time code")
        var expected: Set<E.Code> = Set(E.Code.allCases)
        expected.remove(.encoding)
        #expect(expected.count == 13)
        #expect(codes == expected, "every load-time reason code (13) is exercised")
    }

    @Test func refusalDetailsNameTheValue() {
        let budget: E? = Self.refusal({ () throws(E) -> Level in try Self.base(budget: 41) })
        #expect(budget?.detail == "budget 41")
        let rings: E? = Self.refusal({ () throws(E) -> Level in try Self.base(rings: 4) })
        #expect(rings?.detail == "rings 4")
        let core: E? = Self.refusal({ () throws(E) -> Level in
            try Self.base(crystalQ: Self.coreCrystalQ, crystalR: Self.coreCrystalR)
        })
        #expect(core?.detail == "crystal 0.0 off the rings")
        let order: E? = Self.refusal({ () throws(E) -> Level in
            try Self.base(crystalQ: [0, 2, 1, 2, -2], crystalR: [-1, -2, -1, 0, 1])
        })
        #expect(order?.detail == "crystal 2.-2 not after 0.-1")
        let empty: E? = Self.refusal({ () throws(E) -> Level in
            try Self.base(crystalQ: [2, 2, -2], crystalR: [-2, 0, 1])
        })
        #expect(empty?.detail == "ring 0 holds no crystal")
        let turn: E? = Self.refusal({ () throws(E) -> Level in try Self.base(turns: [5, 6]) })
        #expect(turn?.detail == "turn 1 is 6")
        let offset: E? = Self.refusal({ () throws(E) -> Level in try Self.base(cutOffset: -3) })
        #expect(offset?.detail == "cutOffset -3")
        let far: E? = Self.refusal({ () throws(E) -> Level in
            try Self.base(targetQ: [2, 3, -2, -1, -1], targetR: [-1, -1, 0, 0, 1])
        })
        #expect(far?.detail == "target cell 3.-1 off the rings")
        let solved: E? = Self.refusal({ () throws(E) -> Level in try Self.base(turns: [4, 3], cutNormal: 2) })
        #expect(solved?.detail == "start 43/2/1 solved")
    }

    /// Cases with two bad values: the first in the validation order of data-model.md wins (one case per adjacent pair
    /// of the 13 load-time codes; each pair from `rings` on, and the later fault alone, checked with the model's
    /// `validate`, 2026-12-23).
    static func orderRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        func add(_ label: String, _ code: E.Code, _ build: @escaping () throws(E) -> Level) {
            cases.append(Refusal(label: label, code: code, build: build))
        }
        add("version before id", .version) { () throws(E) -> Level in try Self.base(version: 2, id: "Bad") }
        add("id before rings", .id) { () throws(E) -> Level in try Self.base(id: "Bad", rings: 4) }
        add("rings before crystals", .rings) { () throws(E) -> Level in
            try Self.base(rings: 1, crystalQ: [], crystalR: [])
        }
        add("crystals before crystalCells (37 crystals on the core)", .crystals) { () throws(E) -> Level in
            try Self.base(crystalQ: Array(repeating: 0, count: 37), crystalR: Array(repeating: 0, count: 37))
        }
        add("crystalCells before turns", .crystalCells) { () throws(E) -> Level in
            try Self.base(crystalQ: Self.coreCrystalQ, crystalR: Self.coreCrystalR, turns: [6, 1])
        }
        add("turns before cutNormal", .turns) { () throws(E) -> Level in try Self.base(turns: [6, 1], cutNormal: 6) }
        add("cutNormal before cutOffset", .cutNormal) { () throws(E) -> Level in
            try Self.base(cutNormal: 6, cutOffset: 3)
        }
        add("cutOffset before locked", .cutOffset) { () throws(E) -> Level in
            try Self.base(cutOffset: 3, locked: [1, 0])
        }
        add("locked before target", .locked) { () throws(E) -> Level in
            try Self.base(locked: [2], targetQ: [], targetR: [])
        }
        add("target before targetCells (0.0 before 2.-1)", .target) { () throws(E) -> Level in
            try Self.base(targetQ: [0, 2], targetR: [0, -1])
        }
        add("targetCells before budget", .targetCells) { () throws(E) -> Level in
            try Self.base(targetQ: Self.coreTargetQ, targetR: Self.coreTargetR, budget: 0)
        }
        add("budget before startSolved", .budget) { () throws(E) -> Level in
            try Self.base(turns: [4, 3], cutNormal: 2, budget: 41)
        }
        return cases
    }

    @Test func refusalsFollowTheValidationOrder() {
        let cases: [Refusal] = Self.orderRefusals()
        #expect(cases.count == 12, "one case per adjacent pair of the 13 codes")
        for refusalCase in cases {
            let error: E? = Self.refusal(refusalCase.build)
            #expect(error?.code == refusalCase.code, "\(refusalCase.label): \(error?.reasonCode ?? "accepted")")
        }
        let laterAlone: E? = Self.refusal({ () throws(E) -> Level in try Self.base(targetQ: [2, 0], targetR: [-1, 0]) })
        #expect(laterAlone?.code == .targetCells, "the target case's second fault alone is targetCells")
    }

    @Test func edgesThatAreAccepted() throws {
        let longID: Level = try Self.base(id: String(repeating: "z", count: 32))
        #expect(longID.id.count == Level.maxIDLength, "an id of 32")
        let rim: Level = try Self.base(cutOffset: 2)
        let lowRim: Level = try Self.base(cutOffset: -2)
        #expect(rim.cutOffset == 2 && lowRim.cutOffset == -2, "offsets −R and R")
        let lastNormal: Level = try Self.base(cutNormal: 5)
        #expect(lastNormal.cutNormal == 5, "normal 5")
        let bothLocked: Level = try Self.base(locked: [0, 1])
        #expect(bothLocked.freeRings.isEmpty, "R locked entries are allowed (data-model.md: at most R)")
        let one: Level = try Self.base(budget: 1)
        let forty: Level = try Self.base(budget: 40)
        #expect(one.budget == 1 && forty.budget == Level.maxBudget, "budget 1 and 40")
        let flagged: Level = try Self.base(certifiedImpossible: true)
        #expect(flagged.certifiedImpossible, "the flag is not checked at load (the pipeline certifies it)")
        let deep: Level = try F.deep()
        #expect(deep.rings == Level.maxRings, "a crystal at distance 3 on R = 3")
        let wide: Level = try F.wide()
        #expect(wide.crystals.count == 17 && wide.target.count == 12, "the largest fixed level")
        var sortedCells: [HexCell] = []
        for radius in 1...3 { sortedCells += HexCell.ring(radius) }
        sortedCells.sort()
        let full: (q: [Int], r: [Int]) = F.columns(sortedCells)
        let filled: Level = try Self.base(rings: 3, crystalQ: full.q, crystalR: full.r, turns: [5, 1, 0],
                                          targetQ: full.q, targetR: full.r)
        #expect(filled.crystals.count == Level.maxCells && filled.target.count == Level.maxCells, "36 cells")
    }

    // MARK: Decoding

    @Test func decodeRefusesEveryNonCanonicalOrUnknownForm() throws {
        let text: String = Self.smallText
        #expect(Self.decodeRefusal(text) == nil, "the canonical form decodes")
        let unreadable: E? = Self.decodeRefusal("not json")
        #expect(unreadable?.reasonCode == "r3-g25.encoding" && unreadable?.detail == "unreadable")
        #expect(Self.decodeRefusal("")?.detail == "unreadable")
        let newer: String = text.replacingOccurrences(of: "\"version\":1", with: "\"version\":2")
        #expect(Self.decodeRefusal(newer)?.reasonCode == "r3-g25.version")
        let newerWithoutBudget: String = newer.replacingOccurrences(of: "\"budget\":6,", with: "")
        #expect(Self.decodeRefusal(newerWithoutBudget)?.reasonCode == "r3-g25.version", "the version is read first")
        let noBudget: String = text.replacingOccurrences(of: "\"budget\":6,", with: "")
        #expect(Self.decodeRefusal(noBudget)?.detail == "unreadable", "a missing field")
        let noLocked: String = text.replacingOccurrences(of: "\"locked\":[],", with: "")
        #expect(Self.decodeRefusal(noLocked)?.detail == "unreadable", "the locked list is always stored")
        let stringBudget: String = text.replacingOccurrences(of: "\"budget\":6", with: "\"budget\":\"6\"")
        #expect(Self.decodeRefusal(stringBudget)?.detail == "unreadable", "a mistyped field")
        let nestedTurns: String = text.replacingOccurrences(of: "\"turns\":[5,1]", with: "\"turns\":[[5],[1]]")
        #expect(Self.decodeRefusal(nestedTurns)?.detail == "unreadable", "the turns are a flat array")
        let budget: String = text.replacingOccurrences(of: "\"budget\":6", with: "\"budget\":41")
        #expect(Self.decodeRefusal(budget)?.reasonCode == "r3-g25.budget", "decoding re-checks the rules")
        let rings: String = text.replacingOccurrences(of: "\"rings\":2", with: "\"rings\":4")
        #expect(Self.decodeRefusal(rings)?.reasonCode == "r3-g25.rings", "a ring count outside 2 … 3")
        let solvedText: String = text.replacingOccurrences(of: "\"cutNormal\":1,", with: "\"cutNormal\":2,")
            .replacingOccurrences(of: "\"turns\":[5,1]", with: "\"turns\":[4,3]")
        #expect(Self.decodeRefusal(solvedText)?.reasonCode == "r3-g25.startSolved", "a solving start")
        let spaced: String = text.replacingOccurrences(of: "\"budget\":6", with: "\"budget\": 6")
        let noncanonical: E? = Self.decodeRefusal(spaced)
        #expect(noncanonical?.reasonCode == "r3-g25.encoding" && noncanonical?.detail == "noncanonical", "whitespace")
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

    @Test func decodeKeepsTheCertifiedFlagAndLocks() throws {
        let flagged: String = Self.smallText.replacingOccurrences(of: "\"certifiedImpossible\":false",
                                                                  with: "\"certifiedImpossible\":true")
        let decoded: Level = try Level.decode(Data(flagged.utf8))
        #expect(decoded.certifiedImpossible, "the flag round-trips")
        #expect(decoded.canonicalData() == Data(flagged.utf8))
        let plain: Level = try F.fxSmall()
        #expect(decoded.fingerprint != plain.fingerprint, "the flag is part of the fingerprint")
        let mass: Level = try F.cxMass()
        #expect(try Level.decode(Data(Self.massText.utf8)) == mass, "a certified level round-trips")
        let solo: Level = try F.solo()
        #expect(try Level.decode(Data(Self.soloText.utf8)) == solo, "a level with a locked ring round-trips")
        let deep: Level = try F.deep()
        #expect(try Level.decode(Data(Self.deepText.utf8)) == deep, "a three-ring level round-trips")
    }

    // MARK: Fixture helpers

    @Test func variantRevalidatesTheCopy() throws {
        let mass: Level = try F.cxMass()
        let target: [HexCell] = F.cells("0.1 -2.1 1.0")
        let open: Level = try F.variant(mass, target: target, start: F.state("51/1/1"))
        #expect(!open.certifiedImpossible && open.id == "r03-g25-cx-mass-v", "the flag is cleared, the id marked")
        #expect(Self.texts(open.target, " ") == "1.0 -2.1 0.1", "sorted row-major")
        #expect(open.rings == mass.rings && open.budget == mass.budget && open.crystalQ == mass.crystalQ)
        #expect(GeodeLocksmithPlain.judgeText(open, open.startState) == "missing:1.0", "the variant's start")
        let small: Level = try F.fxSmall()
        let solvedStart: E? = Self.refusal({ () throws(E) -> Level in
            try F.variant(small, target: small.target, start: F.state("43/2/1"))
        })
        #expect(solvedStart?.code == .startSolved, "a solving start is refused")
        let outside: E? = Self.refusal({ () throws(E) -> Level in
            try F.variant(small, target: [HexCell(q: 0, r: 0), HexCell(q: 2, r: -1)], start: small.startState)
        })
        #expect(outside?.code == .targetCells, "a target cell on the core is refused")
    }

    @Test func stateEnumerationAndSequence() throws {
        let small: Level = try F.fxSmall()
        let states: [State] = F.allStates(small)
        #expect(states.count == 1_080, "6 · 5 · 6²")
        #expect(states.first?.line == "00/0/-2" && states.last?.line == "55/5/2")
        #expect(states.count > 1 && states[1].line == "01/0/-2", "the outer free ring varies fastest")
        var lines: Set<String> = []
        for state in states { lines.insert(state.line) }
        #expect(lines.count == 1_080, "no repeat")
        let solo: Level = try F.solo()
        let soloStates: [State] = F.allStates(solo)
        #expect(soloStates.count == 180, "6 · 5 · 6: ring index 0 stays locked")
        var keepsLocked: Bool = true
        for state in soloStates where state.turns[0] != 2 { keepsLocked = false }
        #expect(keepsLocked, "the locked ring keeps its stored turn")
        #expect(soloStates.first?.line == "20/0/-2" && soloStates.last?.line == "25/5/2")
        let deep: Level = try F.deep()
        #expect(F.allStates(deep).count == 9_072, "6 · 7 · 6³")
        var first: GeodeLocksmithLCG = GeodeLocksmithLCG()
        var second: GeodeLocksmithLCG = GeodeLocksmithLCG(seed: 1)
        var same: Bool = true
        var inRange: Bool = true
        for _ in 0..<20 {
            let left: Int = first.next(below: 9_072)
            let right: Int = second.next(below: 9_072)
            if left != right { same = false }
            if left < 0 || left >= 9_072 { inRange = false }
        }
        #expect(same && inRange, "the sequence is deterministic and inside its bound")
    }

    @Test func plainEvaluationOfTheFixture() throws {
        let small: Level = try F.fxSmall()
        let start: State = small.startState
        #expect(Self.texts(GeodeLocksmithPlain.placed(small, start, ring: 0), " ") == "0.-1 -1.0")
        #expect(Self.texts(GeodeLocksmithPlain.placed(small, start, ring: 1), " ") == "-1.-1 2.0 0.2")
        #expect(Self.texts(GeodeLocksmithPlain.key(small, start), " ") == "-1.-1 0.-1 -1.0")
        #expect(GeodeLocksmithPlain.judgeText(small, start) == "missing:2.-1")
        #expect(GeodeLocksmithPlain.judgeText(small, F.state("43/2/1")) == "solved")
        #expect(GeodeLocksmithPlain.judgeText(small, F.state("43/1/1")) == "excess:-2.2")
        #expect(GeodeLocksmithPlain.key(small, F.state("51/6/1")).isEmpty, "a normal outside 0 … 5 holds no cell")
    }
}
