// NeonMosaicRouteLevelTests — feature R03-G12-01 T-R03G1201-007 (FR-R03G1201-001 … 003; SC-R03G1201-001, 002;
// data-model.md; plan §Fail-closed paths). The level ranges, the ten fixed levels of `MosaicFixtures` (2 × 2 … 6 × 6,
// with and without walls, δ 1, 3, 4, 5, 6, 7 and 11) that round-trip byte for byte with pinned fingerprints, the
// canonical stored form (sorted keys, no whitespace, one LF), the derived squares and counts, at least one refusal per
// `r3-g12.*` reason code in the validation order of the plan, the accepted edges and the decode refusals for
// unreadable, newer-version, mistyped and non-canonical bytes.
//
// Predictions of the independent model (outside the repository, 2026-12-22): the arrangement counts 720, 5,040, 10,
// 6, 720, 560, 10,080, 5,040, 360 and 900,900; the fixture's movable squares 2, 3, 5, 6, 7, 8; the fingerprints are
// the SHA-256 of the canonical bytes written out for the fixture below.
//
// Pinning rule (tasks.md): a pinned value "RECORD" prints the computed value and fails; the lead pins the value after
// two host runs agree. Explicit types, plain loops, fixed values.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import NeonMosaicRouteCore

@Suite struct NeonMosaicRouteLevelTests {
    typealias Level = NeonMosaicRouteLevel
    typealias E = NeonMosaicRouteError
    typealias F = MosaicFixtures

    // MARK: Pinned values (RECORD: the lead fills these in after two agreeing host runs)

    /// The pinned fingerprints of ``MosaicFixtures/fixtures()``, in order. "RECORD" until the lead pins the values
    /// printed by two agreeing host runs; a "RECORD" pin fails.
    static let pinnedFingerprints: [String] = [
        "7494bc2c33eda65d448cf4231d549745c191c0f99b9ac8394dfc976fcc17d742", // r03-g12-fx-small
        "899cd2154287ca5dbfcabecac7557c8ff9da9e1d781827c6333ef0d960f20e3e", // r03-g12-cx-parity
        "0f0330ac067583f70da4e6b20ecea74faddb42f37b9e718d715487cf0616d83b", // r03-g12-cx-fork
        "9970df50a4b5a1d936ef7f53b4e52c562f92c970c2a69f138d22b4a9fa0c2d77", // r03-g12-cx-revisit
        "ef601b469333aacc5cb49524f5137118245f5195cd70bd3686c2cafdc09e34e4", // nm-ring
        "f9ceaf9c5df4e9bed4eec73b4b717ac4dafb5a39421e0c63bc33a7d62be7cc98", // nm-triad
        "57ead816df87c859f3da6214255449b7690751cf1fe9b3eaa20bb252fe0a096a", // nm-snake
        "7e83d8e1769efb1e43de704d0612f16b208e1887526363d366867906b290f705", // nm-cross
        "1d874d0983bb6477f1da63e58aa4ffc94ee6cf4fd3abcaec98f30512b4ca83cc", // nm-big
        "350bbc61ebd7e6f2268f1fda9adcdcea5d85a26d7cd04f6bcb599bf263ae1376", // nm-tall
    ]

    // MARK: Refusal helpers

    /// The r03-g12-fx-small level with the given arguments replaced.
    static func base(version: Int = 1, id: String = "nm-base", rows: Int = 3, columns: Int = 3, walls: [Int] = [],
                     delta: Int = 5, source: Int = 0, hues: [Int]? = nil, pinned: [Int] = [0, 1, 4], budget: Int = 8,
                     certifiedImpossible: Bool = false) throws(E) -> Level {
        try Level(version: version, id: id, rows: rows, columns: columns, walls: walls, delta: delta, source: source,
                  hues: hues ?? [0, 5, 3, 1, 8, 4, 10, 6, 11], pinned: pinned, budget: budget,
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

    /// `count` hues 0, 1, 2, … (mod 12).
    static func counting(_ count: Int) -> [Int] {
        var result: [Int] = []
        for index in 0..<count { result.append(index % 12) }
        return result
    }

    /// The squares of a 6 × 6 board whose row + column is even (0, 2, 4, 7, 9, 11, …): 18 squares, pairwise not
    /// orthogonally adjacent to the other colour class.
    static func evenSquares() -> [Int] {
        var result: [Int] = []
        for square in 0..<36 where (square / 6 + square % 6) % 2 == 0 { result.append(square) }
        return result
    }

    /// A 6 × 6 level, no walls, δ 1, source 0, every even square pinned, so no two movable squares are adjacent and
    /// no swap is ever allowed; `movableHues` gives the 18 odd squares' hues in row-major order (even squares hue 0).
    static func checkerboard(movableHues: [Int], certifiedImpossible: Bool) throws(E) -> Level {
        var hues: [Int] = []
        var next: Int = 0
        for square in 0..<36 {
            if (square / 6 + square % 6) % 2 == 0 {
                hues.append(0)
            } else {
                hues.append(movableHues[next])
                next += 1
            }
        }
        return try Level(id: "nm-checker", rows: 6, columns: 6, delta: 1, source: 0, hues: hues,
                         pinned: evenSquares(), budget: 10, certifiedImpossible: certifiedImpossible)
    }

    // MARK: Ranges

    @Test func rangesAndConstants() {
        #expect(Level.schemaVersion == 1)
        #expect(Level.minSide == 2 && Level.maxSide == 6)
        #expect(Level.maxBudget == 60)
        #expect(Level.maxArrangements == 1_000_000)
        #expect(Level.maxIDLength == 32)
        #expect(Level.minOpenSquares == 2)
        #expect(Level.deltaRange == 1...11)
        #expect(Level.hueRange == 0...11)
        #expect(Level.budgetRange == 1...60)
        let error: E = E(.wall, detail: "open squares not connected")
        #expect(error.reasonCode == "r3-g12.wall" && error.detail == "open squares not connected", "prefixed")
        let coded: any ReasonCodedError = error
        #expect(coded.reasonCode == "r3-g12.wall", "the error conforms to ReasonCodedError")
        #expect(E.Code.allCases.count == 12, "11 load-time codes and encoding")
        var names: [String] = []
        for code in E.Code.allCases { names.append(code.rawValue) }
        #expect(names == ["version", "id", "size", "wall", "delta", "source", "hue", "pinned", "budget",
                          "impossibleFlag", "arrangements", "encoding"])
    }

    // MARK: Derived squares and counts

    @Test func squaresArrangementsAndCounts() throws {
        let levels: [Level] = try F.fixtures()
        #expect(levels.count == F.ids.count)
        for index in 0..<levels.count {
            let level: Level = levels[index]
            #expect(level.id == F.ids[index])
            #expect(level.arrangementCount == F.arrangementCounts[index], "\(level.id) arrangements")
            #expect(level.startArrangement == MosaicArrangement(hues: level.hues), "\(level.id) start")
            #expect(level.grid == CellGrid(rows: level.rows, columns: level.columns), "\(level.id) grid")
            var open: [Int] = []
            var movable: [Int] = []
            for square in 0..<(level.rows * level.columns) where !level.walls.contains(square) {
                open.append(square)
                if !level.pinned.contains(square) { movable.append(square) }
            }
            #expect(level.openSquares == open, "\(level.id) open squares")
            #expect(level.movableSquares == movable, "\(level.id) movable squares")
            #expect(level.hues.count == open.count, "\(level.id) one hue per open square")
            if F.arrangementCounts[index] <= 20_000 {
                #expect(F.plainArrangements(level).count == F.arrangementCounts[index], "\(level.id) enumerated")
            }
        }
        let small: Level = levels[0]
        #expect(small.openSquares == [0, 1, 2, 3, 4, 5, 6, 7, 8])
        #expect(small.movableSquares == [2, 3, 5, 6, 7, 8])
        #expect(small.arrangementCount == 720, "6! = 720")
        #expect(small.startArrangement.line == "0,5,3,1,8,4,10,6,11")
        #expect(F.fxSolution.line == "0,5,10,1,8,3,6,11,4")
        #expect(levels[1].arrangementCount == 5_040 && levels[1].certifiedImpossible, "7! = 5,040, flagged")
        #expect(levels[2].arrangementCount == 10 && levels[2].movableSquares == [1, 2, 3, 4, 5], "5! / (2! 3!)")
        #expect(levels[3].arrangementCount == 6 && levels[3].movableSquares == [1, 2, 3], "3!")
        let ring: Level = levels[4]
        #expect(ring.openSquares == [0, 1, 2, 3, 4, 7, 8, 9, 10, 11], "walls 5 and 6 are not open")
        #expect(ring.movableSquares == [2, 3, 7, 8, 9, 10])
        let big: Level = levels[8]
        #expect(big.openSquares.count == 32 && big.movableSquares == [1, 2, 6, 7, 8, 13], "6 × 6 with 4 walls")
        #expect(levels[9].arrangementCount == 900_900, "13! / (4! 4! 3! 2!)")
        var walled: Int = 0
        var sizes: Set<String> = []
        var deltas: Set<Int> = []
        for level in levels {
            if !level.walls.isEmpty { walled += 1 }
            sizes.insert("\(level.rows)x\(level.columns)")
            deltas.insert(level.delta)
        }
        #expect(walled == 4 && levels.count - walled == 6, "with and without walls")
        #expect(sizes.contains("2x2") && sizes.contains("6x6") && sizes.contains("4x4") && sizes.contains("5x5"))
        #expect(deltas.isSuperset(of: [1, 4, 5, 6, 11]), "δ 1, 4, 5, 6 and 11")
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

    /// The canonical text of r03-g12-fx-small.
    static let smallText: String = "{\"budget\":8,\"certifiedImpossible\":false,\"columns\":3,\"delta\":5,"
        + "\"hues\":[0,5,3,1,8,4,10,6,11],\"id\":\"r03-g12-fx-small\",\"pinned\":[0,1,4],\"rows\":3,\"source\":0,"
        + "\"version\":1,\"walls\":[]}\n"

    /// The canonical text of nm-ring (walls stored).
    static let ringText: String = "{\"budget\":12,\"certifiedImpossible\":false,\"columns\":4,\"delta\":1,"
        + "\"hues\":[0,1,4,2,9,3,6,8,7,5],\"id\":\"nm-ring\",\"pinned\":[0,1,4,11],\"rows\":3,\"source\":0,"
        + "\"version\":1,\"walls\":[5,6]}\n"

    @Test func storedFormIsSortedCompactJSON() throws {
        let level: Level = try F.fxSmall()
        let text: String = String(decoding: level.canonicalData(), as: UTF8.self)
        #expect(text == Self.smallText)
        #expect(try Level.decode(Data(Self.smallText.utf8)) == level)
        #expect(level.fingerprint == StableHash.sha256Hex(Array(Self.smallText.utf8)), "SHA-256 of the stored bytes")
        let ring: Level = try F.ring()
        #expect(String(decoding: ring.canonicalData(), as: UTF8.self) == Self.ringText)
        let flagged: String = String(decoding: try F.cxParity().canonicalData(), as: UTF8.self)
        #expect(flagged.contains("\"certifiedImpossible\":true") && flagged.contains("\"source\":1"))
        let arrangement: Data = try CanonicalJSON.data(F.fxSolution)
        #expect(String(decoding: arrangement, as: UTF8.self) == "{\"hues\":[0,5,10,1,8,3,6,11,4]}\n",
                "an arrangement encodes as its hue list")
        let back: MosaicArrangement = try JSONDecoder().decode(MosaicArrangement.self, from: arrangement)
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
        add("columns 1", .size) { () throws(E) -> Level in try Self.base(columns: 1) }
        add("walls unsorted", .wall) { () throws(E) -> Level in try Self.base(walls: [7, 6]) }
        add("walls repeated", .wall) { () throws(E) -> Level in try Self.base(walls: [6, 6]) }
        add("a wall outside the board", .wall) { () throws(E) -> Level in try Self.base(walls: [9]) }
        add("a negative wall", .wall) { () throws(E) -> Level in try Self.base(walls: [-1]) }
        add("walls leaving one open square", .wall) { () throws(E) -> Level in
            try Self.base(walls: [1, 2, 3, 4, 5, 6, 7, 8])
        }
        add("walls splitting the open squares", .wall) { () throws(E) -> Level in try Self.base(walls: [1, 4, 7]) }
        add("δ 0", .delta) { () throws(E) -> Level in try Self.base(delta: 0) }
        add("δ 12", .delta) { () throws(E) -> Level in try Self.base(delta: 12) }
        add("a source on a wall", .source) { () throws(E) -> Level in try Self.base(walls: [8], source: 8) }
        add("a source outside the board", .source) { () throws(E) -> Level in try Self.base(source: 9) }
        add("a negative source", .source) { () throws(E) -> Level in try Self.base(source: -1) }
        add("a hue 12", .hue) { () throws(E) -> Level in try Self.base(hues: [0, 5, 3, 1, 8, 4, 10, 6, 12]) }
        add("a hue −1", .hue) { () throws(E) -> Level in try Self.base(hues: [0, 5, 3, 1, 8, 4, 10, 6, -1]) }
        add("too few hues", .hue) { () throws(E) -> Level in try Self.base(hues: [0, 5, 3, 1, 8, 4, 10, 6]) }
        add("too many hues", .hue) { () throws(E) -> Level in try Self.base(hues: [0, 5, 3, 1, 8, 4, 10, 6, 11, 2]) }
        add("a hue on a wall (9 hues, 8 open squares)", .hue) { () throws(E) -> Level in try Self.base(walls: [8]) }
        add("pinned unsorted", .pinned) { () throws(E) -> Level in try Self.base(pinned: [1, 0, 4]) }
        add("pinned repeated", .pinned) { () throws(E) -> Level in try Self.base(pinned: [0, 1, 1, 4]) }
        add("pinned on a wall", .pinned) { () throws(E) -> Level in
            try Self.base(walls: [8], hues: [0, 5, 3, 1, 8, 4, 10, 6], pinned: [0, 1, 8])
        }
        add("pinned outside the board", .pinned) { () throws(E) -> Level in try Self.base(pinned: [0, 1, 9]) }
        add("pinned without the source", .pinned) { () throws(E) -> Level in try Self.base(pinned: [1, 4]) }
        add("budget 0", .budget) { () throws(E) -> Level in try Self.base(budget: 0) }
        add("budget 61", .budget) { () throws(E) -> Level in try Self.base(budget: 61) }
        add("certifiedImpossible with one movable tile", .impossibleFlag) { () throws(E) -> Level in
            try Self.base(pinned: [0, 1, 2, 3, 4, 5, 6, 7], certifiedImpossible: true)
        }
        add("certifiedImpossible with equal movable hues", .impossibleFlag) { () throws(E) -> Level in
            try Level(id: "nm-equal", rows: 2, columns: 2, delta: 4, source: 0, hues: [0, 4, 4, 4], pinned: [0],
                      budget: 8, certifiedImpossible: true)
        }
        add("certifiedImpossible with no adjacent movable squares", .impossibleFlag) { () throws(E) -> Level in
            try Self.checkerboard(movableHues: Self.counting(18).map { $0 % 2 }, certifiedImpossible: true)
        }
        add("11 movable tiles of 11 hues on 3 × 4 (11! = 39,916,800)", .arrangements) { () throws(E) -> Level in
            try Level(id: "nm-crowded", rows: 3, columns: 4, delta: 1, source: 0, hues: Self.counting(12),
                      pinned: [0], budget: 8)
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
            #expect(error?.reasonCode == "r3-g12." + refusalCase.code.rawValue, "\(refusalCase.label)")
            if error?.code == refusalCase.code { codes.insert(refusalCase.code) }
            count += 1
        }
        #expect(count >= 11, "at least 11 refusals")
        var expected: Set<E.Code> = Set(E.Code.allCases)
        expected.remove(.encoding)
        #expect(expected.count == 11)
        #expect(codes == expected, "every load-time reason code (11) is exercised")
        let delta: E? = Self.refusal({ () throws(E) -> Level in try Self.base(delta: 12) })
        #expect(delta?.detail == "delta 12")
        let budget: E? = Self.refusal({ () throws(E) -> Level in try Self.base(budget: 61) })
        #expect(budget?.detail == "budget 61")
    }

    /// Cases with two or more bad values: the first in the validation order of the plan wins.
    static func orderRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        func add(_ label: String, _ code: E.Code, _ build: @escaping () throws(E) -> Level) {
            cases.append(Refusal(label: label, code: code, build: build))
        }
        add("version before id", .version) { () throws(E) -> Level in try Self.base(version: 2, id: "Bad") }
        add("id before size", .id) { () throws(E) -> Level in try Self.base(id: "Bad", rows: 7) }
        add("size before walls", .size) { () throws(E) -> Level in try Self.base(rows: 7, walls: [99]) }
        add("walls before δ", .wall) { () throws(E) -> Level in try Self.base(walls: [1, 4, 7], delta: 0) }
        add("δ before the source", .delta) { () throws(E) -> Level in try Self.base(delta: 0, source: 9) }
        add("the source before the hues", .source) { () throws(E) -> Level in
            try Self.base(source: 9, hues: [0, 5])
        }
        add("the hues before the pinned squares", .hue) { () throws(E) -> Level in
            try Self.base(hues: [0, 5, 3, 1, 8, 4, 10, 6, 12], pinned: [1, 4])
        }
        add("the pinned squares before the budget", .pinned) { () throws(E) -> Level in
            try Self.base(pinned: [1, 4], budget: 0)
        }
        add("the budget before the arrangements", .budget) { () throws(E) -> Level in
            try Level(id: "nm-crowded", rows: 3, columns: 4, delta: 1, source: 0, hues: Self.counting(12),
                      pinned: [0], budget: 0)
        }
        add("the arrangements before the impossible flag", .arrangements) { () throws(E) -> Level in
            try Self.checkerboard(movableHues: Self.counting(18), certifiedImpossible: true)
        }
        return cases
    }

    @Test func refusalsFollowTheValidationOrder() {
        for refusalCase in Self.orderRefusals() {
            let error: E? = Self.refusal(refusalCase.build)
            #expect(error?.code == refusalCase.code, "\(refusalCase.label): \(error?.reasonCode ?? "accepted")")
        }
    }

    @Test func edgesThatAreAccepted() throws {
        let two: Level = try Level(id: "nm-two", rows: 2, columns: 2, walls: [2, 3], delta: 2, source: 0,
                                   hues: [0, 2], pinned: [0], budget: 1)
        #expect(two.openSquares == [0, 1] && two.movableSquares == [1] && two.arrangementCount == 1, "2 open squares")
        let allPinned: Level = try Self.base(pinned: [0, 1, 2, 3, 4, 5, 6, 7, 8])
        #expect(allPinned.movableSquares.isEmpty && allPinned.arrangementCount == 1, "nothing moves; one arrangement")
        let tall: Level = try F.tall()
        #expect(tall.arrangementCount == 900_900, "below the 1,000,000 bound")
        let nine: Level = try Level(id: "nm-nine", rows: 3, columns: 4, delta: 1, source: 0, hues: Self.counting(12),
                                    pinned: [0, 1, 2], budget: 60)
        #expect(nine.arrangementCount == 362_880, "9 distinct movable tiles: 9! loads")
        let full: Level = try Level(id: "nm-full", rows: 6, columns: 6, delta: 11, source: 35,
                                    hues: Array(repeating: 7, count: 36), pinned: [35], budget: 60)
        #expect(full.arrangementCount == 1 && full.openSquares.count == 36, "6 × 6, every tile the same hue")
        let longID: Level = try Self.base(id: String(repeating: "z", count: 32))
        #expect(longID.id.count == 32, "an id of 32")
        let deltaOne: Level = try Self.base(delta: 1)
        let deltaEleven: Level = try Self.base(delta: 11)
        #expect(deltaOne.delta == 1 && deltaEleven.delta == 11, "δ 1 and 11")
        let column: Level = try Self.base(walls: [0, 1, 3, 4, 6, 7], source: 2, hues: [0, 1, 2], pinned: [2])
        #expect(column.openSquares == [2, 5, 8] && column.movableSquares == [5, 8], "one open column")
        let flagged: Level = try Self.base(certifiedImpossible: true)
        #expect(flagged.certifiedImpossible, "a level with a swap may carry the flag")
        let checker: Level = try Self.checkerboard(movableHues: Self.counting(18).map { $0 % 2 },
                                                   certifiedImpossible: false)
        #expect(checker.arrangementCount == 48_620, "18! / (9! 9!) arrangements but no swap; loads unflagged")
    }

    // MARK: Decoding

    @Test func decodeRefusesEveryNonCanonicalOrUnknownForm() throws {
        let text: String = Self.smallText
        #expect(Self.decodeRefusal(text) == nil, "the canonical form decodes")
        let unreadable: E? = Self.decodeRefusal("not json")
        #expect(unreadable?.reasonCode == "r3-g12.encoding" && unreadable?.detail == "unreadable")
        #expect(Self.decodeRefusal("")?.detail == "unreadable")
        let newer: String = text.replacingOccurrences(of: "\"version\":1", with: "\"version\":2")
        #expect(Self.decodeRefusal(newer)?.reasonCode == "r3-g12.version")
        let newerWithoutBudget: String = newer.replacingOccurrences(of: "\"budget\":8,", with: "")
        #expect(Self.decodeRefusal(newerWithoutBudget)?.reasonCode == "r3-g12.version", "the version is read first")
        let noBudget: String = text.replacingOccurrences(of: "\"budget\":8,", with: "")
        #expect(Self.decodeRefusal(noBudget)?.detail == "unreadable", "a missing field")
        let noWalls: String = text.replacingOccurrences(of: ",\"walls\":[]", with: "")
        #expect(Self.decodeRefusal(noWalls)?.detail == "unreadable", "the wall list is always stored")
        let stringBudget: String = text.replacingOccurrences(of: "\"budget\":8", with: "\"budget\":\"8\"")
        #expect(Self.decodeRefusal(stringBudget)?.detail == "unreadable", "a mistyped field")
        let budget: String = text.replacingOccurrences(of: "\"budget\":8", with: "\"budget\":61")
        #expect(Self.decodeRefusal(budget)?.reasonCode == "r3-g12.budget", "decoding re-checks the rules")
        let hue: String = text.replacingOccurrences(of: "10,6,11]", with: "10,6,12]")
        #expect(Self.decodeRefusal(hue)?.reasonCode == "r3-g12.hue")
        let wall: String = text.replacingOccurrences(of: "\"walls\":[]", with: "\"walls\":[1,4,7]")
        #expect(Self.decodeRefusal(wall)?.reasonCode == "r3-g12.wall", "split open squares")
        let source: String = text.replacingOccurrences(of: "\"source\":0", with: "\"source\":1")
        #expect(Self.decodeRefusal(source) == nil, "source 1 is pinned in the fixture's list")
        let unpinned: String = text.replacingOccurrences(of: "\"source\":0", with: "\"source\":2")
        #expect(Self.decodeRefusal(unpinned)?.reasonCode == "r3-g12.pinned", "the source must be pinned")
        let spaced: String = text.replacingOccurrences(of: "\"budget\":8", with: "\"budget\": 8")
        let noncanonical: E? = Self.decodeRefusal(spaced)
        #expect(noncanonical?.reasonCode == "r3-g12.encoding" && noncanonical?.detail == "noncanonical", "whitespace")
        let noLineFeed: String = String(text.dropLast())
        #expect(Self.decodeRefusal(noLineFeed)?.detail == "noncanonical", "no final LF")
        let crlf: String = String(text.dropLast()) + "\r\n"
        #expect(Self.decodeRefusal(crlf)?.detail == "noncanonical", "a CR LF ending")
        let extra: String = text.replacingOccurrences(of: "\"budget\":8,", with: "\"budget\":8,\"bonus\":1,")
        #expect(Self.decodeRefusal(extra)?.detail == "noncanonical", "an unknown key")
        let reordered: String = text.replacingOccurrences(of: "\"budget\":8,\"certifiedImpossible\":false,",
                                                          with: "\"certifiedImpossible\":false,\"budget\":8,")
        #expect(Self.decodeRefusal(reordered)?.detail == "noncanonical", "unsorted keys")
        let derived: String = text.replacingOccurrences(of: "\"id\":\"r03-g12-fx-small\",",
                                                        with: "\"id\":\"r03-g12-fx-small\",\"openSquares\":[],")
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
        let parity: Level = try F.cxParity()
        #expect(try Level.decode(parity.canonicalData()) == parity)
        let stuck: String = Self.smallText.replacingOccurrences(of: "\"certifiedImpossible\":false",
                                                                with: "\"certifiedImpossible\":true")
            .replacingOccurrences(of: "\"pinned\":[0,1,4]", with: "\"pinned\":[0,1,2,3,4,5,6,7]")
        #expect(Self.decodeRefusal(stuck)?.reasonCode == "r3-g12.impossibleFlag", "one movable tile: no swap")
    }
}
