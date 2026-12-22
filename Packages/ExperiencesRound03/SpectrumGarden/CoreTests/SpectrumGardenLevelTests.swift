// SpectrumGardenLevelTests — feature R03-G13-01 T-R03G1301-008 (FR-R03G1301-001 … 004; SC-R03G1301-001, 002;
// data-model.md; plan §Fail-closed paths). The level ranges, the ten fixed levels of `GardenFixtures` (2 × 2 … 6 × 6,
// one to five turnable lamps, with and without soil) that round-trip byte for byte with pinned fingerprints, the
// canonical stored form (sorted keys, no whitespace, one LF), the derived panes, turnable lamps, start setting and
// setting counts, at least one refusal per `r3-g13.*` reason code in the validation order of data-model.md, the
// accepted edges and the decode refusals for unreadable, newer-version, mistyped and non-canonical bytes.
//
// Predictions of the independent model (outside the repository, 2026-12-22): the fixture's 12 panes in `CellGrid.pairs`
// order, its turnable lamps 0, 2, 6 and its 1,728 settings (144 for each counterexample); the fingerprints are the
// SHA-256 of the canonical bytes written out for the fixture below.
//
// Pinning rule (tasks.md): a pinned value "RECORD" prints the computed value and fails; the lead pins the value after
// two host runs agree. Explicit types, plain loops, fixed values.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import SpectrumGardenCore

@Suite struct SpectrumGardenLevelTests {
    typealias Level = SpectrumGardenLevel
    typealias E = SpectrumGardenError
    typealias F = GardenFixtures

    // MARK: Pinned values (RECORD: the lead fills these in after two agreeing host runs)

    /// The pinned fingerprints of ``GardenFixtures/fixtures()``, in order. "RECORD" until the lead pins the values
    /// printed by two agreeing host runs; a "RECORD" pin fails.
    static let pinnedFingerprints: [String] = [
        "a3b5a1d3d8fcfe13af7d4c7b4171e18a1a59de9a9ed1b3b1327184eef171bda4", // r03-g13-fx-small
        "37e353957787ba50e9277d14fac6b9a087c32a263d68c11c7807d2f0aaacac5e", // r03-g13-cx-twins
        "eb3727d96ace16fc10c09a7e6969ff726bc30f715d323a95c11cf6655fef66c3", // r03-g13-cx-shadow
        "4343a19318437ef58b88659020c6a2eba98579667c1cda423045422ba4aa506a", // r03-g13-cx-wrap
        "89ff31535e25cf3e585f34747ff40bb1a5343d9799f00b3eb8e1c4003b2654ae", // r03-g13-pair
        "778c431b1bca8eb348e1192bb222295a78846b45dcea1c0658d753ff240a4ef1", // r03-g13-belt
        "6616b9ca8fa6629447704e3d8aadd7bb562a9d682d28964885b1985a15bf8fff", // r03-g13-quad
        "f9613acb28abdb950c3fa419d784099a3351c83b91816cd6c0774371e90326b6", // r03-g13-star
        "39d89b2cc089a9fbea94797bce42f2c968985b2aa8fe2ae559aa6af598895e6e", // r03-g13-tall
        "67b262e09839b6c5aa7003b453fe76bfcd3be947a90540d9da48a5af60a83e11", // r03-g13-wide
    ]

    // MARK: Refusal helpers

    /// The fixture r03-g13-fx-small (id "r03-g13-base") with the given arguments replaced.
    static func base(version: Int = 1, id: String = "r03-g13-base", rows: Int = 3, columns: Int = 3,
                     lamps: [Int] = [0, 2, 4, 6, 8], flowers: [Int] = [1, 3, 5, 7],
                     lampHues: [Int] = [10, 2, 1, 7, 5], pinned: [Int] = [4, 8], blooms: [Int] = [1, 5, 4, 3],
                     pattern: [Int] = [1, 5, 7], panes: [Int] = [5, 8, 4, 2, 0, 5, 2, 8, 11, 2, 0, 3],
                     budget: Int = 9, certifiedImpossible: Bool = false) throws(E) -> Level {
        try Level(version: version, id: id, rows: rows, columns: columns, lamps: lamps, flowers: flowers,
                  lampHues: lampHues, pinned: pinned, blooms: blooms, pattern: pattern, panes: panes, budget: budget,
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

    /// One refusal case: a label, the expected code and the build that must throw it.
    struct Refusal {
        let label: String
        let code: E.Code
        let build: () throws(E) -> Level
    }

    /// The r03-g13-belt layout (3 × 4 chequered, 6 lamps, 17 panes) with `pinned` replaced: no pin gives six
    /// turnable lamps.
    static func belt(pinned: [Int], lampHues: [Int] = [10, 0, 11, 8, 0, 8]) throws(E) -> Level {
        try Level(id: "r03-g13-belt", rows: 3, columns: 4, lamps: [0, 2, 5, 7, 8, 10], flowers: [1, 3, 4, 6, 9, 11],
                  lampHues: lampHues, pinned: pinned, blooms: [5, 2, 11, 11, 3, 0], pattern: [3, 4, 9],
                  panes: [0, 1, 1, 5, 2, 11, 10, 4, 4, 9, 3, 9, 0, 9, 10, 2, 6], budget: 12)
    }

    // MARK: Ranges

    @Test func rangesAndConstants() {
        #expect(Level.schemaVersion == 1)
        #expect(Level.minSide == 2 && Level.maxSide == 6)
        #expect(Level.maxBudget == 60)
        #expect(Level.maxTurnable == 5)
        #expect(Level.maxIDLength == 32)
        #expect(Level.hueRange == 0...11)
        #expect(Level.budgetRange == 1...60)
        let error: E = E(.isolated, detail: "flower 8 has no adjacent lamp")
        #expect(error.reasonCode == "r3-g13.isolated" && error.detail == "flower 8 has no adjacent lamp", "prefixed")
        let coded: any ReasonCodedError = error
        #expect(coded.reasonCode == "r3-g13.isolated", "the error conforms to ReasonCodedError")
        #expect(E.Code.allCases.count == 14, "13 load-time codes and encoding")
        var names: [String] = []
        for code in E.Code.allCases { names.append(code.rawValue) }
        #expect(names == ["version", "id", "size", "beds", "isolated", "hue", "pinned", "bloom", "pattern", "pane",
                          "budget", "arrangements", "startSolved", "encoding"])
    }

    // MARK: Derived values

    @Test func panesTurnableLampsAndCounts() throws {
        let levels: [Level] = try F.fixtures()
        #expect(levels.count == F.ids.count)
        for index in 0..<levels.count {
            let level: Level = levels[index]
            #expect(level.id == F.ids[index])
            #expect(level.turnableLamps == F.turnable[index], "\(level.id) turnable lamps")
            #expect(level.turnableLamps == F.plainTurnable(level), "\(level.id) turnable lamps, plain")
            #expect(level.settingCount == F.settingCounts[index], "\(level.id) settings")
            #expect(level.startSetting == GardenSetting(hues: level.lampHues), "\(level.id) start")
            #expect(level.grid == CellGrid(rows: level.rows, columns: level.columns), "\(level.id) grid")
            let plain: [F.PlainPane] = F.plainPanes(level)
            #expect(plain.count == F.paneCounts[index] && level.paneList.count == plain.count, "\(level.id) panes")
            #expect(level.panes.count == plain.count, "\(level.id) one transfer per pane")
            for position in 0..<min(plain.count, level.paneList.count) {
                let pair: CellPair = level.paneList[position]
                let low: Int = min(plain[position].lamp, plain[position].flower)
                let high: Int = max(plain[position].lamp, plain[position].flower)
                #expect(pair.first == low && pair.second == high, "\(level.id) pane \(position)")
            }
            let soil: Int = level.rows * level.columns - level.lamps.count - level.flowers.count
            #expect(soil == F.soilCounts[index], "\(level.id) soil beds")
        }
        let small: Level = levels[0]
        var expected: [CellPair] = []
        let firsts: [Int] = [0, 0, 1, 1, 2, 3, 3, 4, 4, 5, 6, 7]
        let seconds: [Int] = [1, 3, 2, 4, 5, 4, 6, 5, 7, 8, 7, 8]
        for index in 0..<firsts.count { expected.append(CellPair(first: firsts[index], second: seconds[index])) }
        #expect(small.paneList == expected, "12 panes in CellGrid.pairs order")
        #expect(small.turnableLamps == [0, 2, 6])
        #expect(small.settingCount == 1_728, "12³")
        #expect(small.startSetting.line == "10,2,1,7,5")
        #expect(F.fxSolution.line == "1,0,1,7,5")
        for index in 1...3 {
            #expect(levels[index].settingCount == 144 && levels[index].turnableLamps == [0, 3], "\(levels[index].id)")
        }
        #expect(levels[1].certifiedImpossible && levels[2].certifiedImpossible && !levels[3].certifiedImpossible)
        #expect(levels[3].paneList == [CellPair(first: 0, second: 1), CellPair(first: 1, second: 3)], "soil r1c0")
        var sizes: Set<String> = []
        var turnableCounts: Set<Int> = []
        var withSoil: Int = 0
        for level in levels {
            sizes.insert("\(level.rows)x\(level.columns)")
            turnableCounts.insert(level.turnableLamps.count)
            if level.lamps.count + level.flowers.count < level.rows * level.columns { withSoil += 1 }
        }
        #expect(sizes.isSuperset(of: ["2x2", "3x3", "4x4", "5x5", "6x6"]), "2 × 2 … 6 × 6")
        #expect(turnableCounts == [1, 2, 3, 4, 5], "one to five turnable lamps")
        #expect(withSoil == 6 && levels.count - withSoil == 4, "with and without soil")
    }

    // MARK: Round trips and fingerprints

    @Test func tenLevelsRoundTripByteForByte() throws {
        let levels: [Level] = try F.fixtures()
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
            F.checkPin("fingerprint \(index) \(level.id)", level.fingerprint, Self.pinnedFingerprints[index])
        }
        #expect(seen.count == 10, "ten distinct fingerprints")
    }

    /// The canonical text of r03-g13-fx-small.
    static let smallText: String = "{\"blooms\":[1,5,4,3],\"budget\":9,\"certifiedImpossible\":false,\"columns\":3,"
        + "\"flowers\":[1,3,5,7],\"id\":\"r03-g13-fx-small\",\"lampHues\":[10,2,1,7,5],\"lamps\":[0,2,4,6,8],"
        + "\"panes\":[5,8,4,2,0,5,2,8,11,2,0,3],\"pattern\":[1,5,7],\"pinned\":[4,8],\"rows\":3,\"version\":1}\n"

    /// The canonical text of r03-g13-cx-wrap (no pinned lamp, a soil bed).
    static let wrapText: String = "{\"blooms\":[4],\"budget\":6,\"certifiedImpossible\":false,\"columns\":2,"
        + "\"flowers\":[1],\"id\":\"r03-g13-cx-wrap\",\"lampHues\":[7,8],\"lamps\":[0,3],\"panes\":[0,0],"
        + "\"pattern\":[1],\"pinned\":[],\"rows\":2,\"version\":1}\n"

    @Test func storedFormIsSortedCompactJSON() throws {
        let level: Level = try F.fxSmall()
        let text: String = String(decoding: level.canonicalData(), as: UTF8.self)
        #expect(text == Self.smallText)
        #expect(try Level.decode(Data(Self.smallText.utf8)) == level)
        #expect(level.fingerprint == StableHash.sha256Hex(Array(Self.smallText.utf8)), "SHA-256 of the stored bytes")
        let wrap: Level = try F.cxWrap()
        #expect(String(decoding: wrap.canonicalData(), as: UTF8.self) == Self.wrapText)
        let flagged: String = String(decoding: try F.cxTwins().canonicalData(), as: UTF8.self)
        #expect(flagged.contains("\"certifiedImpossible\":true") && flagged.contains("\"pinned\":[]"))
        let setting: Data = try CanonicalJSON.data(F.fxSolution)
        #expect(String(decoding: setting, as: UTF8.self) == "{\"hues\":[1,0,1,7,5]}\n",
                "a setting encodes as its hue list")
        let back: GardenSetting = try JSONDecoder().decode(GardenSetting.self, from: setting)
        #expect(back == F.fxSolution)
    }

    // MARK: Refusals

    /// At least one refusal per load-time reason code (data-model.md), each with a single bad value.
    static func refusals() -> [Refusal] {
        var cases: [Refusal] = []
        func add(_ label: String, _ code: E.Code, _ build: @escaping () throws(E) -> Level) {
            cases.append(Refusal(label: label, code: code, build: build))
        }
        add("version 2", .version) { () throws(E) -> Level in try Self.base(version: 2) }
        add("version 0", .version) { () throws(E) -> Level in try Self.base(version: 0) }
        add("an id that is not a slug", .id) { () throws(E) -> Level in try Self.base(id: "Bad Id") }
        add("an id of 33", .id) { () throws(E) -> Level in try Self.base(id: String(repeating: "a", count: 33)) }
        add("an empty id", .id) { () throws(E) -> Level in try Self.base(id: "") }
        add("rows 1", .size) { () throws(E) -> Level in try Self.base(rows: 1) }
        add("rows 7", .size) { () throws(E) -> Level in try Self.base(rows: 7) }
        add("columns 7", .size) { () throws(E) -> Level in try Self.base(columns: 7) }
        add("lamps unsorted", .beds) { () throws(E) -> Level in try Self.base(lamps: [2, 0, 4, 6, 8]) }
        add("lamps repeated", .beds) { () throws(E) -> Level in try Self.base(lamps: [0, 0, 4, 6, 8]) }
        add("a lamp outside the garden", .beds) { () throws(E) -> Level in try Self.base(lamps: [0, 2, 4, 6, 9]) }
        add("a negative lamp", .beds) { () throws(E) -> Level in try Self.base(lamps: [-1, 2, 4, 6, 8]) }
        add("no lamps", .beds) { () throws(E) -> Level in try Self.base(lamps: []) }
        add("no flowers", .beds) { () throws(E) -> Level in try Self.base(flowers: []) }
        add("flowers unsorted", .beds) { () throws(E) -> Level in try Self.base(flowers: [3, 1, 5, 7]) }
        add("a bed both lamp and flower", .beds) { () throws(E) -> Level in try Self.base(flowers: [1, 3, 5, 7, 8]) }
        add("a lamp with no adjacent flower", .isolated) { () throws(E) -> Level in try Self.base(flowers: [1, 3]) }
        add("a flower with no adjacent lamp", .isolated) { () throws(E) -> Level in
            try Self.base(lamps: [0], flowers: [1, 8])
        }
        add("a diagonal neighbour only", .isolated) { () throws(E) -> Level in
            try Self.base(lamps: [0], flowers: [4])
        }
        add("a hue 12", .hue) { () throws(E) -> Level in try Self.base(lampHues: [10, 2, 1, 7, 12]) }
        add("a hue −1", .hue) { () throws(E) -> Level in try Self.base(lampHues: [10, 2, 1, 7, -1]) }
        add("too few hues", .hue) { () throws(E) -> Level in try Self.base(lampHues: [10, 2, 1, 7]) }
        add("too many hues", .hue) { () throws(E) -> Level in try Self.base(lampHues: [10, 2, 1, 7, 5, 0]) }
        add("pinned unsorted", .pinned) { () throws(E) -> Level in try Self.base(pinned: [8, 4]) }
        add("pinned repeated", .pinned) { () throws(E) -> Level in try Self.base(pinned: [4, 4, 8]) }
        add("a pinned flower", .pinned) { () throws(E) -> Level in try Self.base(pinned: [1, 4]) }
        add("pinned outside the garden", .pinned) { () throws(E) -> Level in try Self.base(pinned: [4, 9]) }
        add("a bloom 12", .bloom) { () throws(E) -> Level in try Self.base(blooms: [1, 5, 4, 12]) }
        add("a bloom −1", .bloom) { () throws(E) -> Level in try Self.base(blooms: [1, 5, 4, -1]) }
        add("too many blooms", .bloom) { () throws(E) -> Level in try Self.base(blooms: [1, 5, 4, 3, 0]) }
        add("too few blooms", .bloom) { () throws(E) -> Level in try Self.base(blooms: [1, 5, 4]) }
        add("an empty pattern", .pattern) { () throws(E) -> Level in try Self.base(pattern: []) }
        add("pattern unsorted", .pattern) { () throws(E) -> Level in try Self.base(pattern: [5, 1]) }
        add("pattern repeated", .pattern) { () throws(E) -> Level in try Self.base(pattern: [1, 1, 5]) }
        add("a pattern bed that is a lamp", .pattern) { () throws(E) -> Level in try Self.base(pattern: [0, 1]) }
        add("too few panes", .pane) { () throws(E) -> Level in
            try Self.base(panes: [5, 8, 4, 2, 0, 5, 2, 8, 11, 2, 0])
        }
        add("too many panes", .pane) { () throws(E) -> Level in
            try Self.base(panes: [5, 8, 4, 2, 0, 5, 2, 8, 11, 2, 0, 3, 0])
        }
        add("a transfer 12", .pane) { () throws(E) -> Level in
            try Self.base(panes: [5, 8, 4, 2, 0, 5, 2, 8, 11, 2, 0, 12])
        }
        add("a transfer −1", .pane) { () throws(E) -> Level in
            try Self.base(panes: [-1, 8, 4, 2, 0, 5, 2, 8, 11, 2, 0, 3])
        }
        add("budget 0", .budget) { () throws(E) -> Level in try Self.base(budget: 0) }
        add("budget 61", .budget) { () throws(E) -> Level in try Self.base(budget: 61) }
        add("every lamp pinned", .arrangements) { () throws(E) -> Level in try Self.base(pinned: [0, 2, 4, 6, 8]) }
        add("six turnable lamps", .arrangements) { () throws(E) -> Level in try Self.belt(pinned: []) }
        add("a start that already solves", .startSolved) { () throws(E) -> Level in
            try Self.base(lampHues: [1, 0, 1, 7, 5])
        }
        add("a solved start on a certified level", .startSolved) { () throws(E) -> Level in
            try Self.base(lampHues: [1, 0, 1, 7, 5], certifiedImpossible: true)
        }
        add("cx-wrap starting at 7 + 9", .startSolved) { () throws(E) -> Level in
            try Level(id: "r03-g13-cx-wrap", rows: 2, columns: 2, lamps: [0, 3], flowers: [1], lampHues: [7, 9],
                      pinned: [], blooms: [4], pattern: [1], panes: [0, 0], budget: 6)
        }
        return cases
    }

    @Test func everyReasonCodeIsRefused() {
        var codes: Set<E.Code> = []
        var count: Int = 0
        for refusalCase in Self.refusals() {
            let error: E? = Self.refusal(refusalCase.build)
            #expect(error?.code == refusalCase.code,
                    "\(refusalCase.label): \(error?.reasonCode ?? "accepted") \(error?.detail ?? "")")
            #expect(error?.reasonCode == "r3-g13." + refusalCase.code.rawValue, "\(refusalCase.label)")
            if error?.code == refusalCase.code { codes.insert(refusalCase.code) }
            count += 1
        }
        #expect(count >= 13, "at least 13 refusals")
        var expected: Set<E.Code> = Set(E.Code.allCases)
        expected.remove(.encoding)
        #expect(expected.count == 13)
        #expect(codes == expected, "every load-time reason code (13) is exercised")
        let budget: E? = Self.refusal({ () throws(E) -> Level in try Self.base(budget: 61) })
        #expect(budget?.detail == "budget 61")
        let lamp: E? = Self.refusal({ () throws(E) -> Level in try Self.base(flowers: [1, 3]) })
        #expect(lamp?.detail == "lamp 8 has no adjacent flower", "r2c2 sees only r1c2 and r2c1")
        let flower: E? = Self.refusal({ () throws(E) -> Level in try Self.base(lamps: [0], flowers: [1, 8]) })
        #expect(flower?.detail == "flower 8 has no adjacent lamp")
        let turnable: E? = Self.refusal({ () throws(E) -> Level in try Self.belt(pinned: []) })
        #expect(turnable?.detail == "turnable lamps 6")
    }

    /// Cases with two or more bad values: the first in the validation order of data-model.md wins.
    static func orderRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        func add(_ label: String, _ code: E.Code, _ build: @escaping () throws(E) -> Level) {
            cases.append(Refusal(label: label, code: code, build: build))
        }
        add("version before id", .version) { () throws(E) -> Level in try Self.base(version: 2, id: "Bad") }
        add("id before size", .id) { () throws(E) -> Level in try Self.base(id: "Bad", rows: 7) }
        add("size before beds", .size) { () throws(E) -> Level in try Self.base(rows: 7, lamps: []) }
        add("beds before isolated", .beds) { () throws(E) -> Level in
            try Self.base(lamps: [2, 0, 4, 6, 8], flowers: [1, 3])
        }
        add("isolated before hue", .isolated) { () throws(E) -> Level in
            try Self.base(flowers: [1, 3], lampHues: [12, 2, 1, 7, 5])
        }
        add("hue before pinned", .hue) { () throws(E) -> Level in
            try Self.base(lampHues: [12, 2, 1, 7, 5], pinned: [8, 4])
        }
        add("pinned before bloom", .pinned) { () throws(E) -> Level in
            try Self.base(pinned: [8, 4], blooms: [1, 5, 4, 12])
        }
        add("bloom before pattern", .bloom) { () throws(E) -> Level in
            try Self.base(blooms: [1, 5, 4, 12], pattern: [])
        }
        add("pattern before pane", .pattern) { () throws(E) -> Level in
            try Self.base(pattern: [], panes: [5, 8, 4])
        }
        add("pane before budget", .pane) { () throws(E) -> Level in try Self.base(panes: [5, 8, 4], budget: 0) }
        add("budget before arrangements", .budget) { () throws(E) -> Level in
            try Self.base(pinned: [0, 2, 4, 6, 8], budget: 0)
        }
        add("arrangements before startSolved", .arrangements) { () throws(E) -> Level in
            try Self.base(lampHues: [1, 0, 1, 7, 5], pinned: [0, 2, 4, 6, 8])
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
    }

    @Test func edgesThatAreAccepted() throws {
        let longID: Level = try Self.base(id: String(repeating: "z", count: 32))
        #expect(longID.id.count == 32, "an id of 32")
        let one: Level = try Self.base(budget: 1)
        let sixty: Level = try Self.base(budget: 60)
        #expect(one.budget == 1 && sixty.budget == 60, "budget 1 and 60")
        let flagged: Level = try Self.base(certifiedImpossible: true)
        #expect(flagged.certifiedImpossible, "the flag is not checked at load (the solver proves it)")
        let pair: Level = try F.pair()
        #expect(pair.turnableLamps == [0] && pair.settingCount == 12, "one turnable lamp")
        let tall: Level = try F.tall()
        #expect(tall.turnableLamps.count == 5 && tall.settingCount == 248_832, "five turnable lamps")
        let wide: Level = try F.wide()
        #expect(wide.rows == 6 && wide.columns == 6 && wide.budget == 60, "6 × 6 with budget 60")
        let wrap: Level = try F.cxWrap()
        #expect(wrap.rows == 2 && wrap.columns == 2 && wrap.pinned.isEmpty, "2 × 2, nothing pinned")
        let fivePinned: Level = try Self.belt(pinned: [0, 2, 5, 7, 8])
        #expect(fivePinned.turnableLamps == [10], "five of six lamps pinned")
        let extremes: Level = try Self.base(lampHues: [0, 11, 1, 7, 5], blooms: [0, 11, 4, 3])
        #expect(extremes.lampHues[0] == 0 && extremes.lampHues[1] == 11, "hues 0 and 11")
        let soilOnly: Level = try Self.base(lamps: [0], flowers: [1, 3], lampHues: [10], pinned: [], blooms: [1, 5],
                                            pattern: [1], panes: [5, 8])
        #expect(soilOnly.paneList.count == 2 && soilOnly.settingCount == 12, "a corner lamp, two flowers, soil")
    }

    // MARK: Decoding

    @Test func decodeRefusesEveryNonCanonicalOrUnknownForm() throws {
        let text: String = Self.smallText
        #expect(Self.decodeRefusal(text) == nil, "the canonical form decodes")
        let unreadable: E? = Self.decodeRefusal("not json")
        #expect(unreadable?.reasonCode == "r3-g13.encoding" && unreadable?.detail == "unreadable")
        #expect(Self.decodeRefusal("")?.detail == "unreadable")
        let newer: String = text.replacingOccurrences(of: "\"version\":1", with: "\"version\":2")
        #expect(Self.decodeRefusal(newer)?.reasonCode == "r3-g13.version")
        let newerWithoutBudget: String = newer.replacingOccurrences(of: "\"budget\":9,", with: "")
        #expect(Self.decodeRefusal(newerWithoutBudget)?.reasonCode == "r3-g13.version", "the version is read first")
        let noBudget: String = text.replacingOccurrences(of: "\"budget\":9,", with: "")
        #expect(Self.decodeRefusal(noBudget)?.detail == "unreadable", "a missing field")
        let noPinned: String = text.replacingOccurrences(of: "\"pinned\":[4,8],", with: "")
        #expect(Self.decodeRefusal(noPinned)?.detail == "unreadable", "the pinned list is always stored")
        let stringBudget: String = text.replacingOccurrences(of: "\"budget\":9", with: "\"budget\":\"9\"")
        #expect(Self.decodeRefusal(stringBudget)?.detail == "unreadable", "a mistyped field")
        let budget: String = text.replacingOccurrences(of: "\"budget\":9", with: "\"budget\":61")
        #expect(Self.decodeRefusal(budget)?.reasonCode == "r3-g13.budget", "decoding re-checks the rules")
        let hue: String = text.replacingOccurrences(of: "[10,2,1,7,5]", with: "[10,2,1,7,12]")
        #expect(Self.decodeRefusal(hue)?.reasonCode == "r3-g13.hue")
        let both: String = text.replacingOccurrences(of: "\"flowers\":[1,3,5,7]", with: "\"flowers\":[1,3,5,7,8]")
        #expect(Self.decodeRefusal(both)?.reasonCode == "r3-g13.beds", "a bed both lamp and flower")
        let solved: String = text.replacingOccurrences(of: "[10,2,1,7,5]", with: "[1,0,1,7,5]")
        #expect(Self.decodeRefusal(solved)?.reasonCode == "r3-g13.startSolved", "a solved start")
        let spaced: String = text.replacingOccurrences(of: "\"budget\":9", with: "\"budget\": 9")
        let noncanonical: E? = Self.decodeRefusal(spaced)
        #expect(noncanonical?.reasonCode == "r3-g13.encoding" && noncanonical?.detail == "noncanonical", "whitespace")
        let noLineFeed: String = String(text.dropLast())
        #expect(Self.decodeRefusal(noLineFeed)?.detail == "noncanonical", "no final LF")
        let crlf: String = String(text.dropLast()) + "\r\n"
        #expect(Self.decodeRefusal(crlf)?.detail == "noncanonical", "a CR LF ending")
        let extra: String = text.replacingOccurrences(of: "\"budget\":9,", with: "\"budget\":9,\"bonus\":1,")
        #expect(Self.decodeRefusal(extra)?.detail == "noncanonical", "an unknown key")
        let reordered: String = text.replacingOccurrences(of: "\"blooms\":[1,5,4,3],\"budget\":9,",
                                                          with: "\"budget\":9,\"blooms\":[1,5,4,3],")
        #expect(Self.decodeRefusal(reordered)?.detail == "noncanonical", "unsorted keys")
        let derived: String = text.replacingOccurrences(of: "\"id\":\"r03-g13-fx-small\",",
                                                        with: "\"id\":\"r03-g13-fx-small\",\"paneList\":[],")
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
        let twins: Level = try F.cxTwins()
        #expect(try Level.decode(twins.canonicalData()) == twins)
        let shadow: Level = try F.cxShadow()
        #expect(twins.fingerprint != shadow.fingerprint, "one bloom hue and the pattern differ")
    }
}
