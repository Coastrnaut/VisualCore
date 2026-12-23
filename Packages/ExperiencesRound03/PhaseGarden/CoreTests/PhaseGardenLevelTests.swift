// PhaseGardenLevelTests — feature R03-G21-01 T-R03G2101-004 (agent A) (FR-R03G2101-001 … 003; SC-R03G2101-001, 002;
// data-model.md). The level ranges, the ten fixed levels of `PhaseGardenFixtures` (2 … 4 flowers, cycles 3 … 12, 1 … 4
// links, loop 2 … 8, hold 1 … 6, horizon 6 … 120, budget 1 … 40) that round-trip byte for byte with pinned
// fingerprints, the canonical stored form (sorted keys, no whitespace, one LF), the derived flower and link counts,
// free slots and start loop, `GustLoop` (`gust(atTick:)`, `line`) and `GustEdit` encodings, at least one refusal per
// `r3-g21.*` load-time reason code (14) in the validation order of data-model.md, the accepted edges and the decode
// refusals for unreadable, newer-version, mistyped and non-canonical bytes (`encoding`).
//
// Predictions of the independent model (research S7, 2026-12-23; agent A's own mirror of the kernel re-hashed the ten
// canonical encodings and found the same values): eebeca60…b6fe57f2 (fx-small), 1bfb8e4f…2416c50b6f7 (cx-cascade),
// 6e1a571e…94eccb5f97 (cx-wilt), 7f573225…5a718d001 (cx-late), 67dba48f…be337841bcf (pair), d13df2b5…ad0a88b284
// (trio), 3c8dae8f…88ac61b46d (quad), 4d26fd02…01782e27528 (locked), 6f6ae05f…adccba46c5 (wide), 008f7edf…b6133289
// (tight) — the lead compares the printed values with the full predictions of research S7 before pinning.
//
// Pinning rule (tasks.md): a pinned value "RECORD" prints the computed value and records an Issue; the lead pins the
// value after two host runs agree. Explicit types, plain loops, fixed values.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PhaseGardenCore

@Suite struct PhaseGardenLevelTests {
    typealias Level = PhaseGardenLevel
    typealias E = PhaseGardenError
    typealias F = PhaseGardenFixtures

    // MARK: Pinned values (RECORD: the lead fills these in after two agreeing host runs)

    /// The pinned fingerprints of ``PhaseGardenFixtures/all()``, in order. "RECORD" until the lead pins the values
    /// printed by two agreeing host runs; a "RECORD" pin records an Issue.
    static let pinnedFingerprints: [String] = [
        "eebeca603bbc129051680eac48c1676fe6ed8c3979c4dbd1b1dc5928b6fe57f2", // r03-g21-fx-small
        "1bfb8e4ffea071ccd22b66d41e36d32736ce95aef53c27f3bfd4d2416c50b6f7", // r03-g21-cx-cascade
        "6e1a571e20b5fca7c2818ba90b959b0f7113f262214884f7c9d25094eccb5f97", // r03-g21-cx-wilt
        "7f573225e141cdc2b7739a4f21d2f1d6739c3d419d61379d6bd85847a718d001", // r03-g21-cx-late
        "67dba48fbe74a63e350b9331752ad85fc059867f3b7bec7250c37be337841bcf", // r03-g21-pair
        "d13df2b5bcf0ee26f3a569959bad4dc45c472a3280cfa9771a5789ad0a88b284", // r03-g21-trio
        "3c8dae8f433ec6e8abdcf4171ebe1592a3e1d75d044fac1c37fb9488ac61b46d", // r03-g21-quad
        "4d26fd02a9b4046773ce1f8dac1a31d1424af097e675268c2815f01782e27528", // r03-g21-locked
        "6f6ae05f656a0433e286defb2282ea1a7b9ee9fe0cc7efd5029a1eadccba46c5", // r03-g21-wide
        "008f7edf6618079d886ce028a3c9553e8042c0842613e9a1830b7de6b6133289", // r03-g21-tight
    ]

    /// The ids of ``PhaseGardenFixtures/all()``, in order.
    static let ids: [String] = ["r03-g21-fx-small", "r03-g21-cx-cascade", "r03-g21-cx-wilt", "r03-g21-cx-late",
                                "r03-g21-pair", "r03-g21-trio", "r03-g21-quad", "r03-g21-locked", "r03-g21-wide",
                                "r03-g21-tight"]

    /// The nearest syncing loop of the fixture (synced:8).
    static let solution: [Int] = [0, 2, 0, 2, 0, 2]

    // MARK: Refusal helpers

    /// The fixture r03-g21-fx-small (id "r03-g21-base") with the given arguments replaced.
    static func base(version: Int = 1, id: String = "r03-g21-base", periods: [Int] = [8, 12, 9],
                     phases: [Int] = [0, 0, 1], stamina: [Int] = [1, 1, 0], linkFrom: [Int] = [1],
                     linkTo: [Int] = [2], linkNudge: [Int] = [1], loop: Int = 6,
                     gusts: [Int] = [0, 1, 0, 1, 0, 1], locked: [Int] = [], hold: Int = 4, horizon: Int = 24,
                     budget: Int = 6, certifiedImpossible: Bool = false) throws(E) -> Level {
        try Level(version: version, id: id, periods: periods, phases: phases, stamina: stamina, linkFrom: linkFrom,
                  linkTo: linkTo, linkNudge: linkNudge, loop: loop, gusts: gusts, locked: locked, hold: hold,
                  horizon: horizon, budget: budget, certifiedImpossible: certifiedImpossible)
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

    /// One refusal case: a label, the expected code and the build that must throw it.
    struct Refusal {
        let label: String
        let code: E.Code
        let build: () throws(E) -> Level
    }

    // MARK: Ranges

    @Test func rangesAndConstants() {
        #expect(Level.schemaVersion == 1)
        #expect(Level.minFlowers == 2 && Level.maxFlowers == 4 && Level.minPeriod == 3 && Level.maxPeriod == 12)
        #expect(Level.maxStamina == 6 && Level.maxLinks == 12 && Level.maxNudge == 3)
        #expect(Level.minLoop == 2 && Level.maxLoop == 8 && Level.maxHold == 6)
        #expect(Level.maxHorizon == 120 && Level.maxBudget == 40 && Level.digestLimit == 4_096)
        let error: E = E(.links, detail: "link 0 nudge 4")
        #expect(error.reasonCode == "r3-g21.links" && error.detail == "link 0 nudge 4")
        let coded: any ReasonCodedError = error
        #expect(coded.reasonCode == "r3-g21.links", "the error conforms to ReasonCodedError")
        #expect(E.Code.allCases.count == 15, "14 load-time codes and encoding")
        var names: [String] = []
        for code in E.Code.allCases { names.append(code.rawValue) }
        let expected: [String] = ["version", "id", "flowers", "periods", "phases", "stamina", "links", "loop", "gusts",
                                  "locked", "hold", "horizon", "budget", "startSolved", "encoding"]
        #expect(names == expected)
    }

    // MARK: Derived values

    @Test func derivedValuesOfTheFixture() throws {
        let small: Level = try F.fxSmall()
        #expect(small.flowerCount == 3 && small.linkCount == 1)
        #expect(small.freeSlots == [0, 1, 2, 3, 4, 5])
        #expect(small.startGusts == GustLoop(values: [0, 1, 0, 1, 0, 1]))
        #expect(small.startGusts.line == "010101")
        #expect(small.certifiedImpossible == false && small.version == 1)
        let locked: Level = try F.locked()
        #expect(locked.freeSlots == [0, 2, 4], "slots 1 and 3 are locked")
        #expect(locked.startGusts.line == "22102")
        #expect(locked.flowerCount == 3 && locked.linkCount == 2)
    }

    @Test func derivedValuesOfEveryLevel() throws {
        let levels: [Level] = try F.all()
        #expect(levels.count == Self.ids.count)
        let flowers: [Int] = [3, 2, 2, 2, 2, 3, 4, 3, 4, 2]
        let links: [Int] = [1, 1, 1, 1, 1, 2, 2, 2, 4, 1]
        let loops: [Int] = [6, 2, 2, 2, 3, 4, 4, 5, 8, 3]
        let lines: [String] = ["010101", "00", "00", "00", "201", "1320", "1103", "22102", "00000000", "102"]
        let flagged: [Bool] = [false, false, true, true, false, false, false, false, false, false]
        for index in 0..<levels.count {
            let level: Level = levels[index]
            #expect(level.id == Self.ids[index])
            #expect(level.flowerCount == flowers[index], "\(level.id) flowers")
            #expect(level.linkCount == links[index], "\(level.id) links")
            #expect(level.loop == loops[index], "\(level.id) loop")
            #expect(level.startGusts.line == lines[index], "\(level.id) start line")
            #expect(level.startGusts.line == IndependentGarden.line(level.gusts), "\(level.id) plain line")
            #expect(level.certifiedImpossible == flagged[index], "\(level.id) flag")
            var free: [Int] = []
            for slot in 0..<level.loop where !level.locked.contains(slot) { free.append(slot) }
            #expect(level.freeSlots == free, "\(level.id) free slots")
            #expect(level.phases.count == level.flowerCount && level.stamina.count == level.flowerCount)
            #expect(level.linkTo.count == level.linkCount && level.linkNudge.count == level.linkCount)
        }
        let wide: Level = try F.wide()
        #expect(wide.flowerCount == Level.maxFlowers && wide.loop == Level.maxLoop, "four flowers, loop 8")
        #expect(wide.hold == Level.maxHold && wide.horizon == Level.maxHorizon && wide.budget == Level.maxBudget)
        #expect(wide.stamina == [6, 6, 6, 6] && wide.periods.contains(12), "stamina 6 and cycle 12")
        let tight: Level = try F.tight()
        #expect(tight.budget == 1 && tight.hold == 4 && tight.horizon == 9)
        let wilt: Level = try F.cxWilt()
        #expect(wilt.periods == [3, 3], "the shortest cycles")
    }

    // MARK: Gust loops and edits

    @Test func gustLoopLineAndSlots() throws {
        let solution: GustLoop = GustLoop(values: Self.solution)
        #expect(solution.line == "020202")
        #expect(solution.line == IndependentGarden.line(Self.solution))
        #expect(GustLoop(values: []).line == "", "an empty loop")
        for tick in 0..<24 {
            let expected: Int = tick % 2 == 0 ? 0 : 2
            #expect(solution.gust(atTick: tick) == expected, "tick \(tick)")
        }
        let start: GustLoop = GustLoop(values: [1, 0, 2])
        #expect(start.gust(atTick: 0) == 1 && start.gust(atTick: 4) == 0 && start.gust(atTick: 8) == 2)
        #expect(start.gust(atTick: -1) == 2, "tick −1 wraps onto the last slot")
        #expect(start.gust(atTick: -3) == 1)
        #expect(GustLoop(values: []).gust(atTick: 5) == 0, "an empty loop is calm")
        let odd: GustLoop = GustLoop(values: [-1, 9])
        #expect(odd.line == "-19" && odd.gust(atTick: 1) == 9, "the loop itself stores any value unchecked")
        let encoded: String = String(decoding: try CanonicalJSON.data(solution), as: UTF8.self)
        #expect(encoded == "{\"values\":[0,2,0,2,0,2]}\n")
        let back: GustLoop = try JSONDecoder().decode(GustLoop.self, from: try CanonicalJSON.data(solution))
        #expect(back == solution)
        let edit: GustEdit = GustEdit(slot: 2, value: 3)
        #expect(edit.slot == 2 && edit.value == 3)
        let editText: String = String(decoding: try CanonicalJSON.data(edit), as: UTF8.self)
        #expect(editText == "{\"slot\":2,\"value\":3}\n")
        let editBack: GustEdit = try JSONDecoder().decode(GustEdit.self, from: try CanonicalJSON.data(edit))
        #expect(editBack == edit)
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

    /// The canonical text of r03-g21-fx-small (its SHA-256 is research S7's predicted fingerprint).
    static let smallText: String = "{\"budget\":6,\"certifiedImpossible\":false,\"gusts\":[0,1,0,1,0,1],\"hold\":4,"
        + "\"horizon\":24,\"id\":\"r03-g21-fx-small\",\"linkFrom\":[1],\"linkNudge\":[1],\"linkTo\":[2],"
        + "\"locked\":[],\"loop\":6,\"periods\":[8,12,9],\"phases\":[0,0,1],\"stamina\":[1,1,0],\"version\":1}\n"

    /// The canonical text of r03-g21-locked (slots 1 and 3 locked).
    static let lockedText: String = "{\"budget\":6,\"certifiedImpossible\":false,\"gusts\":[2,2,1,0,2],\"hold\":2,"
        + "\"horizon\":40,\"id\":\"r03-g21-locked\",\"linkFrom\":[0,2],\"linkNudge\":[3,3],\"linkTo\":[2,0],"
        + "\"locked\":[1,3],\"loop\":5,\"periods\":[7,8,5],\"phases\":[5,6,3],\"stamina\":[0,0,0],\"version\":1}\n"

    @Test func storedFormIsSortedCompactJSON() throws {
        let level: Level = try F.fxSmall()
        let text: String = String(decoding: level.canonicalData(), as: UTF8.self)
        #expect(text == Self.smallText)
        #expect(try Level.decode(Data(Self.smallText.utf8)) == level)
        #expect(level.fingerprint == StableHash.sha256Hex(Array(Self.smallText.utf8)), "SHA-256 of the stored bytes")
        let locked: Level = try F.locked()
        #expect(String(decoding: locked.canonicalData(), as: UTF8.self) == Self.lockedText)
        let flagged: String = String(decoding: try F.cxWilt().canonicalData(), as: UTF8.self)
        #expect(flagged.contains("\"certifiedImpossible\":true") && flagged.contains("\"locked\":[]"))
    }

    // MARK: Refusals

    /// The refusals of the version, id, flower, period, phase, stamina and link codes.
    static func gardenRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        func add(_ label: String, _ code: E.Code, _ build: @escaping () throws(E) -> Level) {
            cases.append(Refusal(label: label, code: code, build: build))
        }
        add("version 2", .version) { () throws(E) -> Level in try Self.base(version: 2) }
        add("an id that is not a slug", .id) { () throws(E) -> Level in try Self.base(id: "Bad Id") }
        add("an id of 33", .id) { () throws(E) -> Level in try Self.base(id: String(repeating: "a", count: 33)) }
        add("an empty id", .id) { () throws(E) -> Level in try Self.base(id: "") }
        add("1 flower", .flowers) { () throws(E) -> Level in
            try Self.base(periods: [8], phases: [0], stamina: [1], linkFrom: [], linkTo: [], linkNudge: [])
        }
        add("5 flowers", .flowers) { () throws(E) -> Level in
            try Self.base(periods: [8, 12, 9, 5, 5], phases: [0, 0, 1, 0, 0], stamina: [1, 1, 0, 0, 0])
        }
        add("cycle 2", .periods) { () throws(E) -> Level in try Self.base(periods: [2, 12, 9]) }
        add("cycle 13", .periods) { () throws(E) -> Level in try Self.base(periods: [8, 13, 9]) }
        add("a phase equal to its cycle", .phases) { () throws(E) -> Level in try Self.base(phases: [8, 0, 1]) }
        add("phase −1", .phases) { () throws(E) -> Level in try Self.base(phases: [0, -1, 1]) }
        add("phases of the wrong length", .phases) { () throws(E) -> Level in try Self.base(phases: [0, 0]) }
        add("stamina 7", .stamina) { () throws(E) -> Level in try Self.base(stamina: [1, 7, 0]) }
        add("stamina −1", .stamina) { () throws(E) -> Level in try Self.base(stamina: [1, 1, -1]) }
        add("stamina of the wrong length", .stamina) { () throws(E) -> Level in
            try Self.base(stamina: [1, 1, 0, 0])
        }
        add("a self link", .links) { () throws(E) -> Level in try Self.base(linkFrom: [1], linkTo: [1]) }
        add("nudge 0", .links) { () throws(E) -> Level in try Self.base(linkNudge: [0]) }
        add("nudge 4", .links) { () throws(E) -> Level in try Self.base(linkNudge: [4]) }
        add("link lists of unequal length", .links) { () throws(E) -> Level in try Self.base(linkTo: [2, 0]) }
        add("a nudge list of the wrong length", .links) { () throws(E) -> Level in
            try Self.base(linkNudge: [1, 1])
        }
        add("links unsorted", .links) { () throws(E) -> Level in
            try Self.base(linkFrom: [1, 0], linkTo: [2, 1], linkNudge: [1, 1])
        }
        add("links unsorted by target", .links) { () throws(E) -> Level in
            try Self.base(linkFrom: [0, 0], linkTo: [2, 1], linkNudge: [1, 1])
        }
        add("a (from, to) pair twice", .links) { () throws(E) -> Level in
            try Self.base(linkFrom: [1, 1], linkTo: [2, 2], linkNudge: [1, 2])
        }
        add("a link to flower n", .links) { () throws(E) -> Level in try Self.base(linkTo: [3]) }
        add("a link from flower −1", .links) { () throws(E) -> Level in try Self.base(linkFrom: [-1]) }
        add("13 links", .links) { () throws(E) -> Level in
            let from: [Int] = Array(repeating: 0, count: 13)
            let to: [Int] = Array(repeating: 1, count: 13)
            let nudge: [Int] = Array(repeating: 1, count: 13)
            return try Self.base(linkFrom: from, linkTo: to, linkNudge: nudge)
        }
        return cases
    }

    /// The refusals of the loop, gust, locked, hold, horizon, budget and start-run codes.
    static func loopRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        func add(_ label: String, _ code: E.Code, _ build: @escaping () throws(E) -> Level) {
            cases.append(Refusal(label: label, code: code, build: build))
        }
        add("loop 1", .loop) { () throws(E) -> Level in try Self.base(loop: 1, gusts: [0]) }
        add("loop 9", .loop) { () throws(E) -> Level in
            try Self.base(loop: 9, gusts: [0, 1, 0, 1, 0, 1, 0, 1, 0])
        }
        add("a gust on flower n + 1", .gusts) { () throws(E) -> Level in
            try Self.base(gusts: [0, 1, 0, 4, 0, 1])
        }
        add("gust −1", .gusts) { () throws(E) -> Level in try Self.base(gusts: [0, 1, 0, 1, 0, -1]) }
        add("a loop of the wrong length", .gusts) { () throws(E) -> Level in
            try Self.base(gusts: [0, 1, 0, 1, 0])
        }
        add("locked unsorted", .locked) { () throws(E) -> Level in try Self.base(locked: [2, 1]) }
        add("a slot locked twice", .locked) { () throws(E) -> Level in try Self.base(locked: [1, 1]) }
        add("locked out of range", .locked) { () throws(E) -> Level in try Self.base(locked: [6]) }
        add("locked negative", .locked) { () throws(E) -> Level in try Self.base(locked: [-1]) }
        add("every slot locked", .locked) { () throws(E) -> Level in try Self.base(locked: [0, 1, 2, 3, 4, 5]) }
        add("hold 7", .hold) { () throws(E) -> Level in try Self.base(hold: 7) }
        add("hold −1", .hold) { () throws(E) -> Level in try Self.base(hold: -1) }
        add("horizon 0", .horizon) { () throws(E) -> Level in try Self.base(horizon: 0) }
        add("horizon 121", .horizon) { () throws(E) -> Level in try Self.base(horizon: 121) }
        add("budget 0", .budget) { () throws(E) -> Level in try Self.base(budget: 0) }
        add("budget 41", .budget) { () throws(E) -> Level in try Self.base(budget: 41) }
        add("the fixture with 020202 as its start loop", .startSolved) { () throws(E) -> Level in
            try Self.base(gusts: Self.solution)
        }
        add("a syncing start on a certified level", .startSolved) { () throws(E) -> Level in
            try Self.base(gusts: Self.solution, certifiedImpossible: true)
        }
        add("start phases one below every cycle", .startSolved) { () throws(E) -> Level in
            try Self.base(phases: [7, 11, 8])
        }
        return cases
    }

    @Test func everyReasonCodeIsRefused() {
        var codes: Set<E.Code> = []
        var count: Int = 0
        let cases: [Refusal] = Self.gardenRefusals() + Self.loopRefusals()
        for refusalCase in cases {
            let error: E? = Self.refusal(refusalCase.build)
            #expect(error?.code == refusalCase.code,
                    "\(refusalCase.label): \(error?.reasonCode ?? "accepted") \(error?.detail ?? "")")
            #expect(error?.reasonCode == "r3-g21." + refusalCase.code.rawValue, "\(refusalCase.label)")
            if error?.code == refusalCase.code { codes.insert(refusalCase.code) }
            count += 1
        }
        #expect(count >= 14, "at least one refusal per load-time code (SC-R03G2101-002)")
        var expected: Set<E.Code> = Set(E.Code.allCases)
        expected.remove(.encoding)
        #expect(expected.count == 14)
        #expect(codes == expected, "every load-time reason code (14) is exercised")
    }

    @Test func refusalDetailsNameTheValue() {
        let budget: E? = Self.refusal({ () throws(E) -> Level in try Self.base(budget: 41) })
        #expect(budget?.detail == "budget 41")
        let flowers: E? = Self.refusal({ () throws(E) -> Level in
            try Self.base(periods: [8], phases: [0], stamina: [1])
        })
        #expect(flowers?.detail == "flowers 1")
        let period: E? = Self.refusal({ () throws(E) -> Level in try Self.base(periods: [8, 13, 9]) })
        #expect(period?.detail == "f1 period 13")
        let phase: E? = Self.refusal({ () throws(E) -> Level in try Self.base(phases: [8, 0, 1]) })
        #expect(phase?.detail == "f0 phase 8 for period 8")
        let selfLink: E? = Self.refusal({ () throws(E) -> Level in try Self.base(linkFrom: [1], linkTo: [1]) })
        #expect(selfLink?.detail == "link 0 is a self link on f1")
        let twice: E? = Self.refusal({ () throws(E) -> Level in
            try Self.base(linkFrom: [1, 1], linkTo: [2, 2], linkNudge: [1, 2])
        })
        #expect(twice?.detail == "link pair 1>2 repeats")
        let unsorted: E? = Self.refusal({ () throws(E) -> Level in
            try Self.base(linkFrom: [1, 0], linkTo: [2, 1], linkNudge: [1, 1])
        })
        #expect(unsorted?.detail == "link order at 1")
        let gust: E? = Self.refusal({ () throws(E) -> Level in try Self.base(gusts: [0, 1, 0, 4, 0, 1]) })
        #expect(gust?.detail == "s3 gust 4")
        let frozen: E? = Self.refusal({ () throws(E) -> Level in try Self.base(locked: [0, 1, 2, 3, 4, 5]) })
        #expect(frozen?.detail == "every slot locked")
        let solved: E? = Self.refusal({ () throws(E) -> Level in try Self.base(gusts: Self.solution) })
        #expect(solved?.detail == "start 020202 synced at tick 8")
    }

    /// Cases with two or more bad values: the first in the validation order of data-model.md wins (one case per
    /// adjacent pair of the 14 load-time codes).
    static func orderRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        func add(_ label: String, _ code: E.Code, _ build: @escaping () throws(E) -> Level) {
            cases.append(Refusal(label: label, code: code, build: build))
        }
        add("version before id", .version) { () throws(E) -> Level in try Self.base(version: 2, id: "Bad") }
        add("id before flowers", .id) { () throws(E) -> Level in try Self.base(id: "Bad", periods: [8]) }
        add("flowers before periods", .flowers) { () throws(E) -> Level in try Self.base(periods: [2]) }
        add("periods before phases", .periods) { () throws(E) -> Level in
            try Self.base(periods: [2, 12, 9], phases: [0, 0])
        }
        add("phases before stamina", .phases) { () throws(E) -> Level in
            try Self.base(phases: [8, 0, 1], stamina: [7, 1, 0])
        }
        add("stamina before links", .stamina) { () throws(E) -> Level in
            try Self.base(stamina: [7, 1, 0], linkTo: [1])
        }
        add("links before loop", .links) { () throws(E) -> Level in try Self.base(linkTo: [1], loop: 9) }
        add("loop before gusts", .loop) { () throws(E) -> Level in try Self.base(loop: 9, gusts: [0, 4]) }
        add("gusts before locked", .gusts) { () throws(E) -> Level in
            try Self.base(gusts: [0, 4, 0, 1, 0, 1], locked: [6])
        }
        add("locked before hold", .locked) { () throws(E) -> Level in try Self.base(locked: [6], hold: 7) }
        add("hold before horizon", .hold) { () throws(E) -> Level in try Self.base(hold: 7, horizon: 0) }
        add("horizon before budget", .horizon) { () throws(E) -> Level in try Self.base(horizon: 0, budget: 0) }
        add("budget before startSolved", .budget) { () throws(E) -> Level in
            try Self.base(gusts: Self.solution, budget: 0)
        }
        return cases
    }

    @Test func refusalsFollowTheValidationOrder() {
        let cases: [Refusal] = Self.orderRefusals()
        #expect(cases.count == 13, "one case per adjacent pair of the 14 codes")
        for refusalCase in cases {
            let error: E? = Self.refusal(refusalCase.build)
            #expect(error?.code == refusalCase.code, "\(refusalCase.label): \(error?.reasonCode ?? "accepted")")
        }
    }

    @Test func edgesThatAreAccepted() throws {
        let longID: Level = try Self.base(id: String(repeating: "z", count: 32))
        #expect(longID.id.count == 32, "an id of 32")
        let highPhases: [Level] = [try Self.base(phases: [7, 0, 1]), try Self.base(phases: [0, 11, 1]),
                                   try Self.base(phases: [0, 0, 8])]
        #expect(highPhases.count == 3, "a phase of cycle − 1 on each flower")
        let noLinks: Level = try Self.base(linkFrom: [], linkTo: [], linkNudge: [])
        #expect(noLinks.linkCount == 0, "a garden without pollen links")
        let strong: Level = try Self.base(linkNudge: [3])
        #expect(strong.linkNudge == [3], "nudge 3")
        var from: [Int] = []
        var to: [Int] = []
        for source in 0..<4 {
            for target in 0..<4 where target != source {
                from.append(source)
                to.append(target)
            }
        }
        let full: Level = try Level(id: "r03-g21-full", periods: [12, 11, 10, 9], phases: [0, 3, 6, 8],
                                    stamina: [6, 6, 6, 6], linkFrom: from, linkTo: to,
                                    linkNudge: Array(repeating: 1, count: 12), loop: 8,
                                    gusts: [0, 0, 0, 0, 0, 0, 0, 0], locked: [], hold: 6, horizon: 120, budget: 40)
        #expect(full.linkCount == Level.maxLinks, "12 links: every ordered pair of four flowers")
        let tough: Level = try Self.base(stamina: [6, 6, 6])
        let frail: Level = try Self.base(stamina: [0, 0, 0])
        #expect(tough.stamina == [6, 6, 6] && frail.stamina == [0, 0, 0], "stamina 0 and 6")
        let shortLoop: Level = try Self.base(loop: 2, gusts: [0, 1])
        let longLoop: Level = try Self.base(loop: 8, gusts: [0, 0, 0, 0, 0, 0, 0, 0])
        #expect(shortLoop.loop == 2 && longLoop.loop == 8, "loop 2 and 8")
        let mostLocked: Level = try Self.base(locked: [0, 1, 2, 3, 4])
        #expect(mostLocked.freeSlots == [5], "loop − 1 slots locked")
        let one: Level = try Self.base(budget: 1)
        let forty: Level = try Self.base(budget: 40)
        #expect(one.budget == 1 && forty.budget == 40, "budget 1 and 40")
        let still: Level = try Self.base(hold: 0)
        let longest: Level = try Self.base(hold: 6, horizon: 120)
        let brief: Level = try Self.base(horizon: 1)
        #expect(still.hold == 0 && longest.hold == 6 && longest.horizon == 120 && brief.horizon == 1)
        let flagged: Level = try Self.base(certifiedImpossible: true)
        #expect(flagged.certifiedImpossible, "the flag is not checked at load (the pipeline certifies it)")
        let calm: Level = try Self.base(gusts: [0, 0, 0, 0, 0, 0])
        #expect(calm.startGusts.line == "000000", "a calm start that does not sync is accepted")
        let quad: Level = try F.quad()
        #expect(quad.flowerCount == Level.maxFlowers, "four flowers")
        let pair: Level = try F.pair()
        #expect(pair.flowerCount == Level.minFlowers, "two flowers")
    }

    // MARK: Decoding

    @Test func decodeRefusesEveryNonCanonicalOrUnknownForm() throws {
        let text: String = Self.smallText
        #expect(Self.decodeRefusal(text) == nil, "the canonical form decodes")
        let unreadable: E? = Self.decodeRefusal("not json")
        #expect(unreadable?.reasonCode == "r3-g21.encoding" && unreadable?.detail == "unreadable")
        #expect(Self.decodeRefusal("")?.detail == "unreadable")
        let newer: String = text.replacingOccurrences(of: "\"version\":1", with: "\"version\":2")
        #expect(Self.decodeRefusal(newer)?.reasonCode == "r3-g21.version")
        let newerWithoutBudget: String = newer.replacingOccurrences(of: "\"budget\":6,", with: "")
        #expect(Self.decodeRefusal(newerWithoutBudget)?.reasonCode == "r3-g21.version", "the version is read first")
        let noBudget: String = text.replacingOccurrences(of: "\"budget\":6,", with: "")
        #expect(Self.decodeRefusal(noBudget)?.detail == "unreadable", "a missing field")
        let noLocked: String = text.replacingOccurrences(of: "\"locked\":[],", with: "")
        #expect(Self.decodeRefusal(noLocked)?.detail == "unreadable", "the locked list is always stored")
        let stringBudget: String = text.replacingOccurrences(of: "\"budget\":6", with: "\"budget\":\"6\"")
        #expect(Self.decodeRefusal(stringBudget)?.detail == "unreadable", "a mistyped field")
        let nestedGusts: String = text.replacingOccurrences(of: "\"gusts\":[0,1,0,1,0,1]",
                                                            with: "\"gusts\":[[0,1],[0,1],[0,1]]")
        #expect(Self.decodeRefusal(nestedGusts)?.detail == "unreadable", "the gusts are a flat array")
        let budget: String = text.replacingOccurrences(of: "\"budget\":6", with: "\"budget\":41")
        #expect(Self.decodeRefusal(budget)?.reasonCode == "r3-g21.budget", "decoding re-checks the rules")
        let periods: String = text.replacingOccurrences(of: "\"periods\":[8,12,9]", with: "\"periods\":[8,13,9]")
        #expect(Self.decodeRefusal(periods)?.reasonCode == "r3-g21.periods")
        let selfLink: String = text.replacingOccurrences(of: "\"linkTo\":[2]", with: "\"linkTo\":[1]")
        #expect(Self.decodeRefusal(selfLink)?.reasonCode == "r3-g21.links", "a self link")
        let solved: String = text.replacingOccurrences(of: "\"gusts\":[0,1,0,1,0,1]",
                                                       with: "\"gusts\":[0,2,0,2,0,2]")
        #expect(Self.decodeRefusal(solved)?.reasonCode == "r3-g21.startSolved", "a syncing start")
        let spaced: String = text.replacingOccurrences(of: "\"budget\":6", with: "\"budget\": 6")
        let noncanonical: E? = Self.decodeRefusal(spaced)
        #expect(noncanonical?.reasonCode == "r3-g21.encoding" && noncanonical?.detail == "noncanonical", "whitespace")
        let noLineFeed: String = String(text.dropLast())
        #expect(Self.decodeRefusal(noLineFeed)?.detail == "noncanonical", "no final LF")
        let crlf: String = String(text.dropLast()) + "\r\n"
        #expect(Self.decodeRefusal(crlf)?.detail == "noncanonical", "a CR LF ending")
        let extra: String = text.replacingOccurrences(of: "\"budget\":6,", with: "\"budget\":6,\"bonus\":1,")
        #expect(Self.decodeRefusal(extra)?.detail == "noncanonical", "an unknown key")
        let reordered: String = text.replacingOccurrences(of: "{\"budget\":6,\"certifiedImpossible\":false,",
                                                          with: "{\"certifiedImpossible\":false,\"budget\":6,")
        #expect(Self.decodeRefusal(reordered)?.detail == "noncanonical", "unsorted keys")
        let derived: String = text.replacingOccurrences(of: "\"id\":\"r03-g21-fx-small\",",
                                                        with: "\"id\":\"r03-g21-fx-small\",\"flowerCount\":3,")
        #expect(Self.decodeRefusal(derived)?.detail == "noncanonical", "a derived field is not stored")
    }

    @Test func decodeKeepsTheCertifiedFlag() throws {
        let flagged: String = Self.smallText.replacingOccurrences(of: "\"certifiedImpossible\":false",
                                                                  with: "\"certifiedImpossible\":true")
        let decoded: Level = try Level.decode(Data(flagged.utf8))
        #expect(decoded.certifiedImpossible, "the flag round-trips")
        #expect(decoded.canonicalData() == Data(flagged.utf8))
        let plain: Level = try F.fxSmall()
        #expect(decoded.fingerprint != plain.fingerprint, "the flag is part of the fingerprint")
        let wilt: Level = try F.cxWilt()
        #expect(try Level.decode(wilt.canonicalData()) == wilt)
        let locked: Level = try F.locked()
        #expect(try Level.decode(Data(Self.lockedText.utf8)) == locked, "locked slots round-trip")
    }
}
