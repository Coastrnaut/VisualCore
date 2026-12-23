// TimeLockLabyrinthLevelTests — feature R03-G20-01 T-R03G2001-004 (FR-R03G2001-001 … 003; SC-R03G2001-001, 002;
// data-model.md). The level ranges, the ten fixed levels of `LabyrinthFixtures` (grids 4×3 … 12×12, routes 4 … 32
// cells, 1 … 6 gates, loop 2 … 8, 1 … 3 sentinels, hold 0 … 6, horizon 6 … 120, budget 1 … 40) that round-trip byte
// for byte with pinned fingerprints, the canonical stored form (sorted keys, no whitespace, one LF), the derived gate
// and sentinel counts, free gates, start patterns, grid, corridors, sentinel cells and start shuttles, the patterns
// line and `isOpen(_:atTick:loop:)`, at least one refusal per `r3-g20.*` load-time reason code (23) in the validation
// order of data-model.md, the accepted edges and the decode refusals for unreadable, newer-version, mistyped and
// non-canonical bytes.
//
// Predictions of the independent model (research S7, 2026-12-23; agent A re-hashed the ten canonical encodings and
// found the same values): 31013e42…baa26d2f (fx-small), f1e139fd…8d86f2ff (cx-swap), ed54115d…0cf8a51a (cx-hold),
// ae05ba02…d48c9eba (cx-after), 400cd005…95a86ee6 (solo), df125c80…595b9a67 (pair), 85b2b9c9…7b674582bf (locked),
// 8178217d…ca325ae0a (trio), 860cefc0…1ee77dc912 (wide), 464b044c…0ef61cb (tight) — the lead compares the printed
// values with the full predictions of research S7 before pinning.
//
// Pinning rule (tasks.md): a pinned value "RECORD" prints the computed value and records an Issue; the lead pins the
// value after two host runs agree. Explicit types, plain loops, fixed values.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import TimeLockLabyrinthCore

@Suite struct TimeLockLabyrinthLevelTests {
    typealias Level = TimeLockLabyrinthLevel
    typealias E = TimeLockLabyrinthError
    typealias F = LabyrinthFixtures

    // MARK: Pinned values (RECORD: the lead fills these in after two agreeing host runs)

    /// The pinned fingerprints of ``LabyrinthFixtures/fixtures()``, in order. "RECORD" until the lead pins the values
    /// printed by two agreeing host runs; a "RECORD" pin records an Issue.
    static let pinnedFingerprints: [String] = [
        "31013e42461a42ee7829b7d52e8c0e91ce4394c50639bc0c5b2ec812baa26d2f", // r03-g20-fx-small
        "f1e139fd7f864364b55023a2d421f38ee6dc24dbe50929b595b74e008d86f2ff", // r03-g20-cx-swap
        "ed54115d1c804541d964ffaed944a37ed0651d808b22793f640bd2790cf8a51a", // r03-g20-cx-hold
        "ae05ba021b7243c54d5dc7a5a5914cdb601cf5140ce186d827f10ffad48c9eba", // r03-g20-cx-after
        "400cd005f357e7dc4b5be93cf4605179bdaada90e9b93d7ccdc0e1ff95a86ee6", // r03-g20-solo
        "df125c8004f633605799ea55f8e5d57fd3b1c3a6811f9d99fb33ce3a595b9a67", // r03-g20-pair
        "85b2b9c929c6b357e5f3f60c8807aca44cff932dbab2c5fddec5027b674582bf", // r03-g20-locked
        "8178217d2d227cb190ce2898cc4148c40721c56999472677e1f5ed5ca325ae0a", // r03-g20-trio
        "860cefc00bc82e8ef90b9f5ccef8c4a9f2a720e3c36c5cf7071d5e1ee77dc912", // r03-g20-wide
        "464b044cc7d6f8d97c48d59320ef732e77d75d210d8b7cd2233c6d80ce8e61cb", // r03-g20-tight
    ]

    /// The ids of ``LabyrinthFixtures/fixtures()``, in order.
    static let ids: [String] = ["r03-g20-fx-small", "r03-g20-cx-swap", "r03-g20-cx-hold", "r03-g20-cx-after",
                                "r03-g20-solo", "r03-g20-pair", "r03-g20-locked", "r03-g20-trio", "r03-g20-wide",
                                "r03-g20-tight"]

    /// The nearest escaping patterns of the fixture (escaped:15).
    static let solution: [[Int]] = [[0, 0, 0, 1], [1, 0, 0, 0], [0, 0, 1, 0]]

    // MARK: Refusal helpers

    /// The fixture r03-g20-fx-small (id "r03-g20-base") with the given arguments replaced.
    static func base(version: Int = 1, id: String = "r03-g20-base", columns: Int = 6, rows: Int = 6,
                     route: [Int] = [6, 7, 8, 9, 10, 16, 22, 28, 29], gateIndices: [Int] = [1, 3, 4],
                     gatePatterns: [[Int]] = [[0, 0, 0, 0], [0, 0, 0, 0], [0, 0, 0, 0]], loop: Int = 4,
                     locked: [Int] = [], sentinelPivots: [Int] = [15, 23], sentinelAxes: [Int] = [1, 1],
                     sentinelAmplitudes: [Int] = [2, 1], sentinelOffsets: [Int] = [-1, -1],
                     sentinelDirections: [Int] = [1, 1], hold: Int = 2, horizon: Int = 17, budget: Int = 6,
                     certifiedImpossible: Bool = false) throws(E) -> Level {
        try Level(version: version, id: id, columns: columns, rows: rows, route: route, gateIndices: gateIndices,
                  gatePatterns: gatePatterns, loop: loop, locked: locked, sentinelPivots: sentinelPivots,
                  sentinelAxes: sentinelAxes, sentinelAmplitudes: sentinelAmplitudes,
                  sentinelOffsets: sentinelOffsets, sentinelDirections: sentinelDirections, hold: hold,
                  horizon: horizon, budget: budget, certifiedImpossible: certifiedImpossible)
    }

    /// The base level with sentinel 1 moved onto the entry: pivot 12, axis 1, A 1, offset −1 (cell 6), direction +1.
    static func entrySentinel(gatePatterns: [[Int]] = [[0, 0, 0, 0], [0, 0, 0, 0], [0, 0, 0, 0]],
                              budget: Int = 6) throws(E) -> Level {
        try base(gatePatterns: gatePatterns, sentinelPivots: [15, 12], budget: budget)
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
        #expect(Level.minSide == 2 && Level.maxSide == 12 && Level.minRoute == 2 && Level.maxRoute == 32)
        #expect(Level.maxGates == 6 && Level.minLoop == 2 && Level.maxLoop == 8 && Level.maxSentinels == 3)
        #expect(Level.maxAmplitude == 4 && Level.maxHold == 6 && Level.maxHorizon == 120 && Level.maxBudget == 40)
        #expect(Level.digestLimit == 4_096)
        let error: E = E(.corridors, detail: "s0 pivot 36 is off the grid")
        #expect(error.reasonCode == "r3-g20.corridors" && error.detail == "s0 pivot 36 is off the grid")
        let coded: any ReasonCodedError = error
        #expect(coded.reasonCode == "r3-g20.corridors", "the error conforms to ReasonCodedError")
        #expect(E.Code.allCases.count == 24, "23 load-time codes and encoding")
        var names: [String] = []
        for code in E.Code.allCases { names.append(code.rawValue) }
        let expected: [String] = ["version", "id", "columns", "rows", "route", "routeStep", "routeRepeat", "loop",
                                  "gates", "patterns", "locked", "sentinels", "axes", "amplitudes", "corridors",
                                  "offsets", "directions", "overlap", "hold", "horizon", "budget", "startContact",
                                  "startSolved", "encoding"]
        #expect(names == expected)
    }

    // MARK: Derived values

    @Test func derivedValuesOfTheFixture() throws {
        let small: Level = try F.fxSmall()
        #expect(small.gateCount == 3 && small.sentinelCount == 2)
        #expect(small.freeGates == [0, 1, 2])
        #expect(small.startPatterns == F.patterns("0000|0000|0000"))
        #expect(small.startPatterns.line == "0000|0000|0000")
        let grid: CellGrid = small.grid
        #expect(grid.rows == 6 && grid.columns == 6 && grid.count == 36)
        let firstCorridor: [Int] = small.corridor(0)
        #expect(firstCorridor == [3, 9, 15, 21, 27], "sentinel 0 patrols column 3, rows 0 … 4")
        let secondCorridor: [Int] = small.corridor(1)
        #expect(secondCorridor == [17, 23, 29], "sentinel 1 patrols column 5, rows 2 … 4, through the exit")
        #expect(small.corridor(2) == [] && small.corridor(-1) == [], "[] outside the sentinels")
        #expect(small.sentinelCell(0, offset: -1) == 9 && small.sentinelCell(1, offset: -1) == 17, "start cells")
        #expect(small.sentinelCell(0, offset: 2) == 27 && small.sentinelCell(1, offset: 1) == 29)
        #expect(small.sentinelCell(0, offset: 3) == nil && small.sentinelCell(1, offset: -2) == nil, "past an end")
        #expect(small.sentinelCell(2, offset: 0) == nil && small.sentinelCell(-1, offset: 0) == nil)
        let shuttle: ShuttleStep? = small.startShuttle(0)
        #expect(shuttle?.amplitude == 2 && shuttle?.offset == -1 && shuttle?.direction == 1)
        let second: ShuttleStep? = small.startShuttle(1)
        #expect(second?.amplitude == 1 && second?.offset == -1 && second?.direction == 1, "at its −A end, inward")
        #expect(small.startShuttle(-1) == nil && small.startShuttle(2) == nil, "nil outside the sentinels")
        let locked: Level = try F.locked()
        #expect(locked.freeGates == [0, 2], "gate 1 is locked")
        #expect(locked.startPatterns == F.patterns("000|011|000"))
        #expect(locked.startPatterns.line == "000|011|000")
        let pair: Level = try F.pair()
        let across: [Int] = pair.corridor(1)
        #expect(across == [14, 15, 16], "an axis-0 corridor moves the column within row 2")
        #expect(pair.corridor(0) == [5, 12, 19], "an axis-1 corridor moves the row within column 5")
    }

    @Test func derivedValuesOfEveryLevel() throws {
        let levels: [Level] = try F.fixtures()
        #expect(levels.count == Self.ids.count)
        let gates: [Int] = [3, 1, 1, 1, 1, 2, 3, 2, 6, 1]
        let sentinels: [Int] = [2, 1, 1, 1, 1, 2, 2, 3, 3, 1]
        let flagged: [Bool] = [false, true, true, false, false, false, false, false, false, false]
        for index in 0..<levels.count {
            let level: Level = levels[index]
            #expect(level.id == Self.ids[index])
            #expect(level.gateCount == gates[index], "\(level.id) gates")
            #expect(level.sentinelCount == sentinels[index], "\(level.id) sentinels")
            #expect(level.certifiedImpossible == flagged[index], "\(level.id) flag")
            #expect(level.startPatterns == F.plainStart(level), "\(level.id) start")
            #expect(level.startPatterns.line == F.plainLine(level.startPatterns), "\(level.id) start line")
            #expect(level.grid.rows == level.rows && level.grid.columns == level.columns, "\(level.id) grid")
            var free: [Int] = []
            for gate in 0..<level.gateCount where !level.locked.contains(gate) { free.append(gate) }
            #expect(level.freeGates == free, "\(level.id) free gates")
            for j in 0..<level.sentinelCount {
                let amplitude: Int = level.sentinelAmplitudes[j]
                var plain: [Int] = []
                for offset in -amplitude...amplitude { plain.append(F.plainCell(level, sentinel: j, offset: offset)) }
                #expect(level.corridor(j) == plain, "\(level.id) s\(j) corridor")
                let start: Int? = level.sentinelCell(j, offset: level.sentinelOffsets[j])
                #expect(start == F.plainCell(level, sentinel: j, offset: level.sentinelOffsets[j]), "\(level.id) s\(j)")
                let shuttle: ShuttleStep? = level.startShuttle(j)
                #expect(shuttle?.amplitude == amplitude, "\(level.id) s\(j) amplitude")
                #expect(shuttle?.offset == level.sentinelOffsets[j], "\(level.id) s\(j) offset")
                #expect(shuttle?.direction == level.sentinelDirections[j], "\(level.id) s\(j) direction")
            }
            #expect(level.startShuttle(level.sentinelCount) == nil, "\(level.id) past the sentinels")
            #expect(level.corridor(level.sentinelCount) == [], "\(level.id) no corridor past the sentinels")
        }
        let wide: Level = try F.wide()
        #expect(wide.columns == 12 && wide.rows == 12 && wide.route.count == 32, "the largest grid and route")
        #expect(wide.gateCount == 6 && wide.loop == 8 && wide.hold == 6, "six gates, loop 8, hold 6")
        #expect(wide.horizon == 120 && wide.budget == 40 && wide.sentinelCount == 3, "every other maximum")
        #expect(wide.sentinelAmplitudes == [2, 2, 2])
        let tight: Level = try F.tight()
        #expect(tight.budget == 1 && tight.hold == 0 && tight.horizon == 6)
    }

    // MARK: Patterns

    @Test func patternsLineAndOpenSlots() throws {
        let solution: LabyrinthPatterns = LabyrinthPatterns(gates: Self.solution)
        #expect(solution == F.patterns("0001|1000|0010"))
        #expect(solution.line == "0001|1000|0010")
        #expect(solution.line == F.plainLine(solution))
        #expect(LabyrinthPatterns(gates: []).line == "", "no gates")
        #expect(LabyrinthPatterns(gates: [[], [1, 0]]).line == "|10", "an empty gate")
        let loop: Int = 4
        for tick in 0..<17 {
            for gate in 0..<3 {
                let open: Bool = solution.isOpen(gate, atTick: tick, loop: loop)
                let slot: Int = tick % 4
                let expected: Bool = (gate == 0 && slot == 3) || (gate == 1 && slot == 0) || (gate == 2 && slot == 2)
                #expect(open == expected, "tick \(tick) g\(gate)")
            }
        }
        #expect(solution.isOpen(0, atTick: -1, loop: 4), "tick −1 wraps onto slot 3")
        #expect(!solution.isOpen(0, atTick: 3, loop: 0) && !solution.isOpen(0, atTick: 3, loop: -1), "loop below 1")
        #expect(!solution.isOpen(3, atTick: 0, loop: 4) && !solution.isOpen(-1, atTick: 0, loop: 4), "missing gates")
        let short: LabyrinthPatterns = F.patterns("1")
        #expect(short.isOpen(0, atTick: 0, loop: 4) && !short.isOpen(0, atTick: 1, loop: 4), "missing slots close")
        let odd: LabyrinthPatterns = LabyrinthPatterns(gates: [[2, -1, 1, 0]])
        #expect(!odd.isOpen(0, atTick: 0, loop: 4) && !odd.isOpen(0, atTick: 1, loop: 4), "only 1 opens")
        #expect(odd.isOpen(0, atTick: 2, loop: 4))
        let long: LabyrinthPatterns = F.patterns("00001")
        #expect(!long.isOpen(0, atTick: 4, loop: 4), "slot 4 lies past the loop and is never read")
        let encoded: String = String(decoding: try CanonicalJSON.data(solution), as: UTF8.self)
        #expect(encoded == "{\"gates\":[[0,0,0,1],[1,0,0,0],[0,0,1,0]]}\n")
        let back: LabyrinthPatterns = try JSONDecoder().decode(LabyrinthPatterns.self,
                                                               from: try CanonicalJSON.data(solution))
        #expect(back == solution)
        let toggle: LabyrinthToggle = LabyrinthToggle(gate: 2, slot: 3)
        let toggleText: String = String(decoding: try CanonicalJSON.data(toggle), as: UTF8.self)
        #expect(toggleText == "{\"gate\":2,\"slot\":3}\n")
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

    /// The canonical text of r03-g20-fx-small (its SHA-256 is research S7's predicted fingerprint).
    static let smallText: String = "{\"budget\":6,\"certifiedImpossible\":false,\"columns\":6,"
        + "\"gateIndices\":[1,3,4],\"gatePatterns\":[[0,0,0,0],[0,0,0,0],[0,0,0,0]],\"hold\":2,\"horizon\":17,"
        + "\"id\":\"r03-g20-fx-small\",\"locked\":[],\"loop\":4,\"route\":[6,7,8,9,10,16,22,28,29],\"rows\":6,"
        + "\"sentinelAmplitudes\":[2,1],\"sentinelAxes\":[1,1],\"sentinelDirections\":[1,1],"
        + "\"sentinelOffsets\":[-1,-1],\"sentinelPivots\":[15,23],\"version\":1}\n"

    /// The canonical text of r03-g20-locked (gate 1 locked at [0, 1, 1]).
    static let lockedText: String = "{\"budget\":5,\"certifiedImpossible\":false,\"columns\":8,"
        + "\"gateIndices\":[2,4,6],\"gatePatterns\":[[0,0,0],[0,1,1],[0,0,0]],\"hold\":2,\"horizon\":20,"
        + "\"id\":\"r03-g20-locked\",\"locked\":[1],\"loop\":3,\"route\":[16,17,18,19,20,21,22,23],\"rows\":5,"
        + "\"sentinelAmplitudes\":[1,1],\"sentinelAxes\":[1,1],\"sentinelDirections\":[1,1],"
        + "\"sentinelOffsets\":[-1,-1],\"sentinelPivots\":[19,22],\"version\":1}\n"

    @Test func storedFormIsSortedCompactJSON() throws {
        let level: Level = try F.fxSmall()
        let text: String = String(decoding: level.canonicalData(), as: UTF8.self)
        #expect(text == Self.smallText)
        #expect(try Level.decode(Data(Self.smallText.utf8)) == level)
        #expect(level.fingerprint == StableHash.sha256Hex(Array(Self.smallText.utf8)), "SHA-256 of the stored bytes")
        let locked: Level = try F.locked()
        #expect(String(decoding: locked.canonicalData(), as: UTF8.self) == Self.lockedText)
        let flagged: String = String(decoding: try F.cxSwap().canonicalData(), as: UTF8.self)
        #expect(flagged.contains("\"certifiedImpossible\":true") && flagged.contains("\"locked\":[]"))
    }

    // MARK: Refusals

    /// The refusals of the version, id, grid, route, loop, gate, pattern and locked codes.
    static func gridRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        func add(_ label: String, _ code: E.Code, _ build: @escaping () throws(E) -> Level) {
            cases.append(Refusal(label: label, code: code, build: build))
        }
        add("version 2", .version) { () throws(E) -> Level in try Self.base(version: 2) }
        add("an id that is not a slug", .id) { () throws(E) -> Level in try Self.base(id: "Bad Id") }
        add("an id of 33", .id) { () throws(E) -> Level in try Self.base(id: String(repeating: "a", count: 33)) }
        add("1 column", .columns) { () throws(E) -> Level in try Self.base(columns: 1) }
        add("13 columns", .columns) { () throws(E) -> Level in try Self.base(columns: 13) }
        add("1 row", .rows) { () throws(E) -> Level in try Self.base(rows: 1) }
        add("13 rows", .rows) { () throws(E) -> Level in try Self.base(rows: 13) }
        add("a route of 1 cell", .route) { () throws(E) -> Level in try Self.base(route: [6]) }
        add("a route of 33 cells", .route) { () throws(E) -> Level in try Self.base(route: Array(0..<33)) }
        add("a route cell outside the grid", .route) { () throws(E) -> Level in
            try Self.base(route: [6, 7, 8, 9, 10, 16, 22, 28, 36])
        }
        add("two route cells not neighbours", .routeStep) { () throws(E) -> Level in
            try Self.base(route: [6, 7, 8, 9, 10, 16, 22, 28, 30])
        }
        add("a diagonal step", .routeStep) { () throws(E) -> Level in
            try Self.base(route: [6, 7, 8, 9, 10, 16, 22, 29, 28])
        }
        add("a step across the row end", .routeStep) { () throws(E) -> Level in
            try Self.base(route: [9, 10, 11, 12, 13, 14, 15, 16, 17])
        }
        add("a route cell twice", .routeRepeat) { () throws(E) -> Level in
            try Self.base(route: [6, 7, 8, 9, 10, 16, 10, 11, 17])
        }
        add("loop 1", .loop) { () throws(E) -> Level in try Self.base(gatePatterns: [[0], [0], [0]], loop: 1) }
        add("loop 9", .loop) { () throws(E) -> Level in try Self.base(loop: 9) }
        add("no gate", .gates) { () throws(E) -> Level in try Self.base(gateIndices: [], gatePatterns: []) }
        add("seven gates", .gates) { () throws(E) -> Level in
            try Self.base(gateIndices: [1, 2, 3, 4, 5, 6, 7], gatePatterns: Array(repeating: [0, 0, 0, 0], count: 7))
        }
        add("a gate on index 0", .gates) { () throws(E) -> Level in try Self.base(gateIndices: [0, 3, 4]) }
        add("a gate past the exit", .gates) { () throws(E) -> Level in try Self.base(gateIndices: [1, 3, 9]) }
        add("gates unsorted", .gates) { () throws(E) -> Level in try Self.base(gateIndices: [3, 1, 4]) }
        add("a gate twice", .gates) { () throws(E) -> Level in try Self.base(gateIndices: [1, 3, 3]) }
        add("two patterns for three gates", .patterns) { () throws(E) -> Level in
            try Self.base(gatePatterns: [[0, 0, 0, 0], [0, 0, 0, 0]])
        }
        add("a pattern of the wrong length", .patterns) { () throws(E) -> Level in
            try Self.base(gatePatterns: [[0, 0, 0], [0, 0, 0, 0], [0, 0, 0, 0]])
        }
        add("a pattern value 2", .patterns) { () throws(E) -> Level in
            try Self.base(gatePatterns: [[0, 2, 0, 0], [0, 0, 0, 0], [0, 0, 0, 0]])
        }
        add("locked unsorted", .locked) { () throws(E) -> Level in try Self.base(locked: [2, 1]) }
        add("locked out of range", .locked) { () throws(E) -> Level in try Self.base(locked: [3]) }
        add("locked negative", .locked) { () throws(E) -> Level in try Self.base(locked: [-1]) }
        add("every gate locked", .locked) { () throws(E) -> Level in try Self.base(locked: [0, 1, 2]) }
        return cases
    }

    /// The refusals of the sentinel, hold, horizon, budget and start-run codes.
    static func sentinelRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        func add(_ label: String, _ code: E.Code, _ build: @escaping () throws(E) -> Level) {
            cases.append(Refusal(label: label, code: code, build: build))
        }
        add("no sentinel", .sentinels) { () throws(E) -> Level in
            try Self.base(sentinelPivots: [], sentinelAxes: [], sentinelAmplitudes: [], sentinelOffsets: [],
                          sentinelDirections: [])
        }
        add("four sentinels", .sentinels) { () throws(E) -> Level in
            try Self.base(sentinelPivots: [13, 15, 17, 25], sentinelAxes: [1, 1, 1, 1],
                          sentinelAmplitudes: [1, 1, 1, 1], sentinelOffsets: [0, 0, 0, 0],
                          sentinelDirections: [1, 1, 1, 1])
        }
        add("sentinel lists of unequal length", .sentinels) { () throws(E) -> Level in
            try Self.base(sentinelAxes: [1])
        }
        add("axis 2", .axes) { () throws(E) -> Level in try Self.base(sentinelAxes: [2, 1]) }
        add("amplitude 0", .amplitudes) { () throws(E) -> Level in try Self.base(sentinelAmplitudes: [0, 1]) }
        add("amplitude 5", .amplitudes) { () throws(E) -> Level in try Self.base(sentinelAmplitudes: [2, 5]) }
        add("a pivot outside the grid", .corridors) { () throws(E) -> Level in
            try Self.base(sentinelPivots: [36, 23])
        }
        add("a corridor leaving the grid at the top", .corridors) { () throws(E) -> Level in
            try Self.base(sentinelPivots: [9, 23])
        }
        add("a corridor leaving the grid at the bottom", .corridors) { () throws(E) -> Level in
            try Self.base(sentinelPivots: [33, 23])
        }
        add("a corridor leaving the grid on the west", .corridors) { () throws(E) -> Level in
            try Self.base(sentinelPivots: [13, 23], sentinelAxes: [0, 1])
        }
        add("a corridor leaving the grid on the east", .corridors) { () throws(E) -> Level in
            try Self.base(sentinelPivots: [16, 23], sentinelAxes: [0, 1])
        }
        add("offset A + 1", .offsets) { () throws(E) -> Level in try Self.base(sentinelOffsets: [3, -1]) }
        add("offset −A − 1", .offsets) { () throws(E) -> Level in try Self.base(sentinelOffsets: [-1, -2]) }
        add("direction 0", .directions) { () throws(E) -> Level in try Self.base(sentinelDirections: [0, 1]) }
        add("direction +1 at offset +A", .directions) { () throws(E) -> Level in
            try Self.base(sentinelOffsets: [2, -1], sentinelDirections: [1, 1])
        }
        add("direction −1 at offset −A", .directions) { () throws(E) -> Level in
            try Self.base(sentinelDirections: [1, -1])
        }
        add("two corridors sharing a cell", .overlap) { () throws(E) -> Level in
            try Self.base(sentinelPivots: [15, 22], sentinelAxes: [1, 0])
        }
        add("hold 7", .hold) { () throws(E) -> Level in try Self.base(hold: 7) }
        add("hold −1", .hold) { () throws(E) -> Level in try Self.base(hold: -1) }
        add("horizon 0", .horizon) { () throws(E) -> Level in try Self.base(horizon: 0) }
        add("horizon 121", .horizon) { () throws(E) -> Level in try Self.base(horizon: 121) }
        add("budget 0", .budget) { () throws(E) -> Level in try Self.base(budget: 0) }
        add("budget 41", .budget) { () throws(E) -> Level in try Self.base(budget: 41) }
        add("a sentinel on the entry at tick 0", .startContact) { () throws(E) -> Level in
            try Self.entrySentinel()
        }
        add("the fixture with its nearest solution as start patterns", .startSolved) { () throws(E) -> Level in
            try Self.base(gatePatterns: Self.solution)
        }
        add("an escaping start on a certified level", .startSolved) { () throws(E) -> Level in
            try Self.base(gatePatterns: Self.solution, certifiedImpossible: true)
        }
        return cases
    }

    @Test func everyReasonCodeIsRefused() {
        var codes: Set<E.Code> = []
        var count: Int = 0
        let cases: [Refusal] = Self.gridRefusals() + Self.sentinelRefusals()
        for refusalCase in cases {
            let error: E? = Self.refusal(refusalCase.build)
            #expect(error?.code == refusalCase.code,
                    "\(refusalCase.label): \(error?.reasonCode ?? "accepted") \(error?.detail ?? "")")
            #expect(error?.reasonCode == "r3-g20." + refusalCase.code.rawValue, "\(refusalCase.label)")
            if error?.code == refusalCase.code { codes.insert(refusalCase.code) }
            count += 1
        }
        #expect(count >= 23, "at least one refusal per load-time code (SC-R03G2001-002)")
        var expected: Set<E.Code> = Set(E.Code.allCases)
        expected.remove(.encoding)
        #expect(expected.count == 23)
        #expect(codes == expected, "every load-time reason code (23) is exercised")
    }

    @Test func refusalDetailsNameTheValue() {
        let budget: E? = Self.refusal({ () throws(E) -> Level in try Self.base(budget: 41) })
        #expect(budget?.detail == "budget 41")
        let columns: E? = Self.refusal({ () throws(E) -> Level in try Self.base(columns: 13) })
        #expect(columns?.detail == "columns 13")
        let off: E? = Self.refusal({ () throws(E) -> Level in try Self.base(route: [6, 7, 8, 9, 10, 16, 22, 28, 36]) })
        #expect(off?.detail == "route cell 36 at index 8 is off the grid")
        let step: E? = Self.refusal({ () throws(E) -> Level in try Self.base(route: [6, 7, 8, 9, 10, 16, 22, 28, 30]) })
        #expect(step?.detail == "route cells 28 and 30 are not neighbours")
        let twice: E? = Self.refusal({ () throws(E) -> Level in
            try Self.base(route: [6, 7, 8, 9, 10, 16, 10, 11, 17])
        })
        #expect(twice?.detail == "route cell 10 repeats at index 6")
        let length: E? = Self.refusal({ () throws(E) -> Level in
            try Self.base(gatePatterns: [[0, 0, 0], [0, 0, 0, 0], [0, 0, 0, 0]])
        })
        #expect(length?.detail == "g0 pattern length 3 for loop 4")
        let frozen: E? = Self.refusal({ () throws(E) -> Level in try Self.base(locked: [0, 1, 2]) })
        #expect(frozen?.detail == "every gate locked")
        let lists: E? = Self.refusal({ () throws(E) -> Level in try Self.base(sentinelAxes: [1]) })
        #expect(lists?.detail == "sentinel lists 2/1,2,2,2")
        let top: E? = Self.refusal({ () throws(E) -> Level in try Self.base(sentinelPivots: [9, 23]) })
        #expect(top?.detail == "s0 corridor of pivot 9 axis 1 amplitude 2 leaves the grid")
        let direction: E? = Self.refusal({ () throws(E) -> Level in try Self.base(sentinelDirections: [1, -1]) })
        #expect(direction?.detail == "s1 direction -1 at offset -1")
        let shared: E? = Self.refusal({ () throws(E) -> Level in
            try Self.base(sentinelPivots: [15, 22], sentinelAxes: [1, 0])
        })
        #expect(shared?.detail == "s0 and s1 share corridor cell 21")
        let contact: E? = Self.refusal({ () throws(E) -> Level in try Self.entrySentinel() })
        #expect(contact?.detail == "traveler and s1 share cell 6 at tick 0")
        let solved: E? = Self.refusal({ () throws(E) -> Level in try Self.base(gatePatterns: Self.solution) })
        #expect(solved?.detail == "start 0001|1000|0010 escaped at tick 15")
    }

    /// Cases with two or more bad values: the first in the validation order of data-model.md wins (one case per
    /// adjacent pair of the 23 load-time codes).
    static func orderRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        func add(_ label: String, _ code: E.Code, _ build: @escaping () throws(E) -> Level) {
            cases.append(Refusal(label: label, code: code, build: build))
        }
        add("version before id", .version) { () throws(E) -> Level in try Self.base(version: 2, id: "Bad") }
        add("id before columns", .id) { () throws(E) -> Level in try Self.base(id: "Bad", columns: 1) }
        add("columns before rows", .columns) { () throws(E) -> Level in try Self.base(columns: 1, rows: 1) }
        add("rows before route", .rows) { () throws(E) -> Level in try Self.base(rows: 13, route: [6]) }
        add("route before routeStep", .route) { () throws(E) -> Level in try Self.base(route: [6, 8, 36]) }
        add("routeStep before routeRepeat", .routeStep) { () throws(E) -> Level in
            try Self.base(route: [6, 7, 6, 8, 9, 10, 16, 22, 28])
        }
        add("routeRepeat before loop", .routeRepeat) { () throws(E) -> Level in
            try Self.base(route: [6, 7, 8, 7, 8, 9, 10, 16, 22], loop: 9)
        }
        add("loop before gates", .loop) { () throws(E) -> Level in try Self.base(gateIndices: [], loop: 1) }
        add("gates before patterns", .gates) { () throws(E) -> Level in
            try Self.base(gateIndices: [0, 3, 4], gatePatterns: [[2, 0, 0, 0], [0, 0, 0, 0], [0, 0, 0, 0]])
        }
        add("patterns before locked", .patterns) { () throws(E) -> Level in
            try Self.base(gatePatterns: [[2, 0, 0, 0], [0, 0, 0, 0], [0, 0, 0, 0]], locked: [3])
        }
        add("locked before sentinels", .locked) { () throws(E) -> Level in
            try Self.base(locked: [3], sentinelPivots: [], sentinelAxes: [], sentinelAmplitudes: [],
                          sentinelOffsets: [], sentinelDirections: [])
        }
        add("sentinels before axes", .sentinels) { () throws(E) -> Level in try Self.base(sentinelAxes: [2]) }
        add("axes before amplitudes", .axes) { () throws(E) -> Level in
            try Self.base(sentinelAxes: [2, 1], sentinelAmplitudes: [0, 1])
        }
        add("amplitudes before corridors", .amplitudes) { () throws(E) -> Level in
            try Self.base(sentinelAmplitudes: [5, 1])
        }
        add("corridors before offsets", .corridors) { () throws(E) -> Level in
            try Self.base(sentinelPivots: [9, 23], sentinelOffsets: [3, -1])
        }
        add("offsets before directions", .offsets) { () throws(E) -> Level in
            try Self.base(sentinelOffsets: [3, -1], sentinelDirections: [0, 1])
        }
        add("directions before overlap", .directions) { () throws(E) -> Level in
            try Self.base(sentinelPivots: [15, 22], sentinelAxes: [1, 0], sentinelDirections: [0, 1])
        }
        add("overlap before hold", .overlap) { () throws(E) -> Level in
            try Self.base(sentinelPivots: [15, 22], sentinelAxes: [1, 0], hold: 7)
        }
        add("hold before horizon", .hold) { () throws(E) -> Level in try Self.base(hold: 7, horizon: 0) }
        add("horizon before budget", .horizon) { () throws(E) -> Level in try Self.base(horizon: 0, budget: 0) }
        add("budget before startContact", .budget) { () throws(E) -> Level in try Self.entrySentinel(budget: 0) }
        add("startContact before startSolved", .startContact) { () throws(E) -> Level in
            try Self.entrySentinel(gatePatterns: Self.solution)
        }
        return cases
    }

    @Test func refusalsFollowTheValidationOrder() {
        let cases: [Refusal] = Self.orderRefusals()
        #expect(cases.count == 22, "one case per adjacent pair of the 23 codes")
        for refusalCase in cases {
            let error: E? = Self.refusal(refusalCase.build)
            #expect(error?.code == refusalCase.code, "\(refusalCase.label): \(error?.reasonCode ?? "accepted")")
        }
    }

    @Test func edgesThatAreAccepted() throws {
        let longID: Level = try Self.base(id: String(repeating: "z", count: 32))
        #expect(longID.id.count == 32, "an id of 32")
        let narrow: Level = try Level(id: "r03-g20-narrow", columns: 2, rows: 3, route: [0, 1], gateIndices: [1],
                                      gatePatterns: [[0, 0]], loop: 2, sentinelPivots: [3], sentinelAxes: [1],
                                      sentinelAmplitudes: [1], sentinelOffsets: [0], sentinelDirections: [1], hold: 0,
                                      horizon: 1, budget: 1)
        #expect(narrow.columns == 2 && narrow.route.count == 2, "2 columns and a route of 2 cells")
        #expect(narrow.corridor(0) == [1, 3, 5], "a corridor may cover the exit")
        let flat: Level = try Level(id: "r03-g20-flat", columns: 3, rows: 2, route: [0, 1], gateIndices: [1],
                                    gatePatterns: [[0, 0]], loop: 2, sentinelPivots: [4], sentinelAxes: [0],
                                    sentinelAmplitudes: [1], sentinelOffsets: [0], sentinelDirections: [1], hold: 6,
                                    horizon: 120, budget: 40)
        #expect(flat.rows == 2 && flat.hold == 6 && flat.horizon == 120 && flat.budget == 40, "rows 2 and maxima")
        let tooNarrow: E? = Self.refusal({ () throws(E) -> Level in
            try Level(id: "r03-g20-square", columns: 2, rows: 2, route: [0, 1], gateIndices: [1],
                      gatePatterns: [[0, 0]], loop: 2, sentinelPivots: [3], sentinelAxes: [1],
                      sentinelAmplitudes: [1], sentinelOffsets: [0], sentinelDirections: [1], hold: 0, horizon: 1,
                      budget: 1)
        })
        #expect(tooNarrow?.code == .corridors, "a 2×2 grid passes the side rules; no corridor of A = 1 fits in it")
        let one: Level = try Self.base(budget: 1)
        let forty: Level = try Self.base(budget: 40)
        #expect(one.budget == 1 && forty.budget == 40, "budget 1 and 40")
        let still: Level = try Self.base(hold: 0)
        let longest: Level = try Self.base(hold: 6, horizon: 120)
        #expect(still.hold == 0 && longest.hold == 6 && longest.horizon == 120, "hold 0 and 6, horizon 120")
        let flagged: Level = try Self.base(certifiedImpossible: true)
        #expect(flagged.certifiedImpossible, "the flag is not checked at load (the pipeline certifies it)")
        let shortLoop: Level = try Self.base(gatePatterns: [[0, 0], [0, 0], [0, 0]], loop: 2)
        let closed: [Int] = Array(repeating: 0, count: 8)
        let longLoop: Level = try Self.base(gatePatterns: [closed, closed, closed], loop: 8)
        #expect(shortLoop.loop == 2 && longLoop.loop == 8, "loop 2 and 8")
        let twoLocked: Level = try Self.base(gatePatterns: [[1, 0, 1, 0], [0, 1, 1, 0], [0, 0, 0, 0]], locked: [0, 1])
        #expect(twoLocked.freeGates == [2], "gate count − 1 gates locked, with their own patterns")
        let onExit: Level = try Self.base(gateIndices: [1, 3, 8])
        #expect(onExit.gateIndices == [1, 3, 8], "a gate on the exit")
        let ends: Level = try Self.base(sentinelOffsets: [2, -1], sentinelDirections: [-1, 1])
        #expect(ends.sentinelOffsets == [2, -1], "offsets +A and −A with inward directions")
        let open: Level = try Self.base(gatePatterns: [[1, 1, 1, 1], [1, 1, 1, 1], [1, 1, 1, 1]])
        #expect(open.startPatterns.line == "1111|1111|1111", "an open start that is caught (caught:10:1) is accepted")
        let wide: Level = try F.wide()
        #expect(wide.gateCount == Level.maxGates && wide.route.count == Level.maxRoute, "six gates, 32 cells")
        let trio: Level = try F.trio()
        #expect(trio.sentinelCount == Level.maxSentinels, "three sentinels")
    }

    // MARK: Decoding

    @Test func decodeRefusesEveryNonCanonicalOrUnknownForm() throws {
        let text: String = Self.smallText
        #expect(Self.decodeRefusal(text) == nil, "the canonical form decodes")
        let unreadable: E? = Self.decodeRefusal("not json")
        #expect(unreadable?.reasonCode == "r3-g20.encoding" && unreadable?.detail == "unreadable")
        #expect(Self.decodeRefusal("")?.detail == "unreadable")
        let newer: String = text.replacingOccurrences(of: "\"version\":1", with: "\"version\":2")
        #expect(Self.decodeRefusal(newer)?.reasonCode == "r3-g20.version")
        let newerWithoutBudget: String = newer.replacingOccurrences(of: "\"budget\":6,", with: "")
        #expect(Self.decodeRefusal(newerWithoutBudget)?.reasonCode == "r3-g20.version", "the version is read first")
        let noBudget: String = text.replacingOccurrences(of: "\"budget\":6,", with: "")
        #expect(Self.decodeRefusal(noBudget)?.detail == "unreadable", "a missing field")
        let noLocked: String = text.replacingOccurrences(of: "\"locked\":[],", with: "")
        #expect(Self.decodeRefusal(noLocked)?.detail == "unreadable", "the locked list is always stored")
        let stringBudget: String = text.replacingOccurrences(of: "\"budget\":6", with: "\"budget\":\"6\"")
        #expect(Self.decodeRefusal(stringBudget)?.detail == "unreadable", "a mistyped field")
        let flatPatterns: String = text.replacingOccurrences(of: "\"gatePatterns\":[[0,0,0,0],[0,0,0,0],[0,0,0,0]]",
                                                             with: "\"gatePatterns\":[0,0,0]")
        #expect(Self.decodeRefusal(flatPatterns)?.detail == "unreadable", "a gate pattern is an array")
        let budget: String = text.replacingOccurrences(of: "\"budget\":6", with: "\"budget\":41")
        #expect(Self.decodeRefusal(budget)?.reasonCode == "r3-g20.budget", "decoding re-checks the rules")
        let columns: String = text.replacingOccurrences(of: "\"columns\":6", with: "\"columns\":13")
        #expect(Self.decodeRefusal(columns)?.reasonCode == "r3-g20.columns")
        let crowded: String = text.replacingOccurrences(of: "\"sentinelPivots\":[15,23]",
                                                        with: "\"sentinelPivots\":[15,12]")
        #expect(Self.decodeRefusal(crowded)?.reasonCode == "r3-g20.startContact", "a sentinel on the entry")
        let solved: String = text.replacingOccurrences(of: "\"gatePatterns\":[[0,0,0,0],[0,0,0,0],[0,0,0,0]]",
                                                       with: "\"gatePatterns\":[[0,0,0,1],[1,0,0,0],[0,0,1,0]]")
        #expect(Self.decodeRefusal(solved)?.reasonCode == "r3-g20.startSolved", "an escaping start")
        let spaced: String = text.replacingOccurrences(of: "\"budget\":6", with: "\"budget\": 6")
        let noncanonical: E? = Self.decodeRefusal(spaced)
        #expect(noncanonical?.reasonCode == "r3-g20.encoding" && noncanonical?.detail == "noncanonical", "whitespace")
        let noLineFeed: String = String(text.dropLast())
        #expect(Self.decodeRefusal(noLineFeed)?.detail == "noncanonical", "no final LF")
        let crlf: String = String(text.dropLast()) + "\r\n"
        #expect(Self.decodeRefusal(crlf)?.detail == "noncanonical", "a CR LF ending")
        let extra: String = text.replacingOccurrences(of: "\"budget\":6,", with: "\"budget\":6,\"bonus\":1,")
        #expect(Self.decodeRefusal(extra)?.detail == "noncanonical", "an unknown key")
        let reordered: String = text.replacingOccurrences(of: "{\"budget\":6,\"certifiedImpossible\":false,",
                                                          with: "{\"certifiedImpossible\":false,\"budget\":6,")
        #expect(Self.decodeRefusal(reordered)?.detail == "noncanonical", "unsorted keys")
        let derived: String = text.replacingOccurrences(of: "\"id\":\"r03-g20-fx-small\",",
                                                        with: "\"id\":\"r03-g20-fx-small\",\"gateCount\":3,")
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
        let swap: Level = try F.cxSwap()
        #expect(try Level.decode(swap.canonicalData()) == swap)
        let locked: Level = try F.locked()
        #expect(try Level.decode(Data(Self.lockedText.utf8)) == locked, "locked gates and patterns round-trip")
    }
}
