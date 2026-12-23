// PendulumTimeglassLevelTests — feature R03-G19-01 T-R03G1901-007 (FR-R03G1901-001 … 003; SC-R03G1901-001, 002;
// data-model.md; analyze amendments I1 … I3). The level ranges, the ten fixed levels of `TimeglassFixtures` (width
// 6 … 24, 1 … 4 pendulums, loop 2 … 8, horizon 4 … 120, budget 1 … 40) that round-trip byte for byte with pinned
// fingerprints, the canonical stored form (sorted keys, no whitespace, one LF), the derived pendulum count, free
// pendulums, start schedule and start shuttles, the schedule line and `isHeld(_:atTick:loop:)`, at least 17 refusals
// (one or more per `r3-g19.*` reason code) in the validation order of data-model.md, the accepted edges and the decode
// refusals for unreadable, newer-version, mistyped and non-canonical bytes.
//
// Predictions of the independent model (pins.py, outside the repository, 2026-12-23): the fingerprints are the SHA-256
// of the canonical bytes, predicted for the ten levels in order: 77b8c7de…65120e08 (fx-small), 4e8834b2…ee6ff3d4
// (cx-swap), b9245518…19ee435c2 (cx-repeat), 0c28c0cf…b55007fb (cx-after), cbfc6273…3201da96 (solo), 5669a79d…08089ea0
// (pair), d29b32c1…9c5f6cad17 (locked), d08a7eb7…4310d7efc8 (quad), 161a101f…8d388e349a (wide), 20a65183…e1e66155
// (tight) — the lead compares the printed values with the full predictions (research S7).
//
// Pinning rule (tasks.md): a pinned value "RECORD" prints the computed value and records an Issue; the lead pins the
// value after two host runs agree. Explicit types, plain loops, fixed values.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PendulumTimeglassCore

@Suite struct PendulumTimeglassLevelTests {
    typealias Level = PendulumTimeglassLevel
    typealias E = PendulumTimeglassError
    typealias F = TimeglassFixtures

    // MARK: Pinned values (RECORD: the lead fills these in after two agreeing host runs)

    /// The pinned fingerprints of ``TimeglassFixtures/fixtures()``, in order. "RECORD" until the lead pins the values
    /// printed by two agreeing host runs; a "RECORD" pin records an Issue.
    static let pinnedFingerprints: [String] = [
        "77b8c7de9a28d9bce8f18350e67044e06102a00072161d52a148bbb865120e08", // r03-g19-fx-small
        "4e8834b28af2b0d4893351ea798033f171f85f564f294cffa67fced8ee6ff3d4", // r03-g19-cx-swap
        "b92455181b97e6146eb0ec4f70e0048db9f7ca49f8d69f317c55ed819ee435c2", // r03-g19-cx-repeat
        "0c28c0cf691f768b8483e6ff4859ccafffdd434f8c81b35158ea053cb55007fb", // r03-g19-cx-after
        "cbfc62738186e04998382ec4b651ad3bc906e15516d19bf026fe6c333201da96", // r03-g19-solo
        "5669a79d40f7a74c779492a36cb5a231ee9a11bde82e5c04ae3add4a08089ea0", // r03-g19-pair
        "d29b32c114b684bafbd53100a9f20a6c8bab4dabcf46517a88ae109c5f6cad17", // r03-g19-locked
        "d08a7eb79246697b6bc853514310d7efc89d9f8506160435d52b6fb7e9e1359c", // r03-g19-quad
        "161a101f0c14cde2a5eea3c6922d3b518aa3fc60063e3f5c66116c8d388e349a", // r03-g19-wide
        "20a65183a50a82e09d3c692b7dcc2db9f8d49f8d631040ef41f7b9eef1e66155", // r03-g19-tight
    ]

    // MARK: Refusal helpers

    /// The fixture r03-g19-fx-small (id "r03-g19-base") with the given arguments replaced.
    static func base(version: Int = 1, id: String = "r03-g19-base", width: Int = 11, pivots: [Int] = [7, 5, 9],
                     amplitudes: [Int] = [2, 1, 1], offsets: [Int] = [0, 0, -1], directions: [Int] = [1, -1, 1],
                     marks: [Int] = [8, 4, 10], loop: Int = 4, startHolds: [[Int]] = [[], [], [], []],
                     locked: [Int] = [], horizon: Int = 16, window: [Int] = [8, 16], budget: Int = 6,
                     certifiedImpossible: Bool = false) throws(E) -> Level {
        try Level(version: version, id: id, width: width, pivots: pivots, amplitudes: amplitudes, offsets: offsets,
                  directions: directions, marks: marks, loop: loop, startHolds: startHolds, locked: locked,
                  horizon: horizon, window: window, budget: budget, certifiedImpossible: certifiedImpossible)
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
        #expect(Level.minWidth == 2 && Level.maxWidth == 24 && Level.maxPendulums == 4 && Level.maxAmplitude == 4)
        #expect(Level.minLoop == 2 && Level.maxLoop == 8 && Level.maxHorizon == 120 && Level.maxBudget == 40)
        #expect(Level.digestLimit == 4_096)
        let error: E = E(.tracks, detail: "p0 pivot 1 amplitude 2 on width 11")
        #expect(error.reasonCode == "r3-g19.tracks" && error.detail == "p0 pivot 1 amplitude 2 on width 11")
        let coded: any ReasonCodedError = error
        #expect(coded.reasonCode == "r3-g19.tracks", "the error conforms to ReasonCodedError")
        #expect(E.Code.allCases.count == 18, "17 load-time codes and encoding")
        var names: [String] = []
        for code in E.Code.allCases { names.append(code.rawValue) }
        let expected: [String] = ["version", "id", "width", "pendulums", "amplitudes", "tracks", "offsets",
                                  "directions", "marks", "loop", "holds", "locked", "horizon", "window", "budget",
                                  "startContact", "startSolved", "encoding"]
        #expect(names == expected)
    }

    // MARK: Derived values

    @Test func derivedValuesOfTheFixture() throws {
        let small: Level = try F.fxSmall()
        #expect(small.pendulumCount == 3)
        #expect(small.freePendulums == [0, 1, 2])
        #expect(small.startSchedule == F.schedule([[], [], [], []]))
        #expect(small.startSchedule.line == "-|-|-|-")
        let shuttle: ShuttleStep? = small.startShuttle(0)
        #expect(shuttle?.amplitude == 2 && shuttle?.offset == 0 && shuttle?.direction == 1, "p0 starts at its pivot")
        let third: ShuttleStep? = small.startShuttle(2)
        #expect(third?.amplitude == 1 && third?.offset == -1 && third?.direction == 1, "p2 starts at its left end")
        #expect(small.startShuttle(-1) == nil && small.startShuttle(3) == nil, "nil outside the pendulums")
        let locked: Level = try F.locked()
        #expect(locked.freePendulums == [0, 2], "pendulum 1 is locked")
        #expect(locked.startSchedule == F.schedule([[1], [], []]))
        #expect(locked.startSchedule.line == "1|-|-")
        let quad: Level = try F.quad()
        #expect(quad.pendulumCount == 4 && quad.freePendulums == [0, 1, 2, 3])
        #expect(quad.startShuttle(3) != nil && quad.startShuttle(4) == nil)
    }

    @Test func derivedValuesOfEveryLevel() throws {
        let levels: [Level] = try F.fixtures()
        #expect(levels.count == F.ids.count)
        let counts: [Int] = [3, 2, 1, 2, 1, 2, 3, 4, 3, 2]
        let flagged: [Bool] = [false, true, true, false, false, false, false, false, false, false]
        for index in 0..<levels.count {
            let level: Level = levels[index]
            #expect(level.id == F.ids[index])
            #expect(level.pendulumCount == counts[index], "\(level.id) pendulums")
            #expect(level.certifiedImpossible == flagged[index], "\(level.id) flag")
            #expect(level.startSchedule == F.plainStart(level), "\(level.id) start")
            #expect(level.startSchedule.line == F.plainLine(level.startSchedule), "\(level.id) start line")
            var free: [Int] = []
            for k in 0..<level.pendulumCount where !level.locked.contains(k) { free.append(k) }
            #expect(level.freePendulums == free, "\(level.id) free pendulums")
            for k in 0..<level.pendulumCount {
                let shuttle: ShuttleStep? = level.startShuttle(k)
                #expect(shuttle?.amplitude == level.amplitudes[k], "\(level.id) p\(k) amplitude")
                #expect(shuttle?.offset == level.offsets[k], "\(level.id) p\(k) offset")
                #expect(shuttle?.direction == level.directions[k], "\(level.id) p\(k) direction")
            }
            #expect(level.startShuttle(level.pendulumCount) == nil, "\(level.id) past the pendulums")
        }
        let wide: Level = try F.wide()
        #expect(wide.width == 24 && wide.loop == 8 && wide.horizon == 120 && wide.budget == 40, "every maximum")
        #expect(wide.amplitudes.contains(4))
        let tight: Level = try F.tight()
        #expect(tight.budget == 1 && tight.horizon == 4)
    }

    // MARK: Schedules

    @Test func scheduleLineAndHolds() throws {
        let solution: TimeglassSchedule = F.fxSolution
        #expect(solution.line == "-|-|2|1,2")
        #expect(solution.line == F.plainLine(solution))
        #expect(F.schedule([]).line == "", "no slots")
        #expect(F.schedule([[0, 1, 2], []]).line == "0,1,2|-")
        let loop: Int = 4
        for tick in 0..<16 {
            for k in 0..<3 {
                let held: Bool = solution.isHeld(k, atTick: tick, loop: loop)
                let slot: Int = tick % 4
                let expected: Bool = (slot == 2 && k == 2) || (slot == 3 && (k == 1 || k == 2))
                #expect(held == expected, "tick \(tick) p\(k)")
            }
        }
        #expect(solution.isHeld(2, atTick: -2, loop: 4), "tick −2 wraps onto slot 2")
        #expect(!solution.isHeld(2, atTick: 2, loop: 0) && !solution.isHeld(2, atTick: 2, loop: -1), "loop below 1")
        let short: TimeglassSchedule = F.schedule([[1]])
        #expect(short.isHeld(1, atTick: 0, loop: 4) && !short.isHeld(1, atTick: 1, loop: 4), "missing slots are empty")
        #expect(!short.isHeld(1, atTick: 5, loop: 4) && short.isHeld(1, atTick: 4, loop: 4))
        let long: TimeglassSchedule = F.schedule([[], [], [], [], [0]])
        #expect(!long.isHeld(0, atTick: 4, loop: 4), "slot 4 lies past the loop and is never read")
        #expect(!solution.isHeld(7, atTick: 2, loop: 4) && !solution.isHeld(-1, atTick: 2, loop: 4))
        let encoded: String = String(decoding: try CanonicalJSON.data(solution), as: UTF8.self)
        #expect(encoded == "{\"holds\":[[],[],[2],[1,2]]}\n")
        let back: TimeglassSchedule = try JSONDecoder().decode(TimeglassSchedule.self,
                                                               from: try CanonicalJSON.data(solution))
        #expect(back == solution)
        let toggle: TimeglassToggle = TimeglassToggle(pendulum: 2, slot: 3)
        let toggleText: String = String(decoding: try CanonicalJSON.data(toggle), as: UTF8.self)
        #expect(toggleText == "{\"pendulum\":2,\"slot\":3}\n")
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

    /// The canonical text of r03-g19-fx-small, from the independent model.
    static let smallText: String = "{\"amplitudes\":[2,1,1],\"budget\":6,\"certifiedImpossible\":false,"
        + "\"directions\":[1,-1,1],\"horizon\":16,\"id\":\"r03-g19-fx-small\",\"locked\":[],\"loop\":4,"
        + "\"marks\":[8,4,10],\"offsets\":[0,0,-1],\"pivots\":[7,5,9],\"startHolds\":[[],[],[],[]],"
        + "\"version\":1,\"width\":11,\"window\":[8,16]}\n"

    /// The canonical text of r03-g19-locked (a locked pendulum held in slot 0).
    static let lockedText: String = "{\"amplitudes\":[2,1,1],\"budget\":5,\"certifiedImpossible\":false,"
        + "\"directions\":[1,-1,-1],\"horizon\":18,\"id\":\"r03-g19-locked\",\"locked\":[1],\"loop\":3,"
        + "\"marks\":[0,5,10],\"offsets\":[0,1,0],\"pivots\":[2,6,9],\"startHolds\":[[1],[],[]],"
        + "\"version\":1,\"width\":11,\"window\":[6,18]}\n"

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

    /// The refusals of the version, id, width, pendulum, amplitude, track, offset, direction and mark codes.
    static func shapeRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        func add(_ label: String, _ code: E.Code, _ build: @escaping () throws(E) -> Level) {
            cases.append(Refusal(label: label, code: code, build: build))
        }
        add("version 2", .version) { () throws(E) -> Level in try Self.base(version: 2) }
        add("an id that is not a slug", .id) { () throws(E) -> Level in try Self.base(id: "Bad Id") }
        add("an id of 33", .id) { () throws(E) -> Level in try Self.base(id: String(repeating: "a", count: 33)) }
        add("width 1", .width) { () throws(E) -> Level in try Self.base(width: 1) }
        add("width 25", .width) { () throws(E) -> Level in try Self.base(width: 25) }
        add("no pendulum", .pendulums) { () throws(E) -> Level in
            try Self.base(pivots: [], amplitudes: [], offsets: [], directions: [], marks: [])
        }
        add("five pendulums", .pendulums) { () throws(E) -> Level in
            try Self.base(width: 24, pivots: [1, 5, 9, 13, 17], amplitudes: [1, 1, 1, 1, 1], offsets: [0, 0, 0, 0, 0],
                          directions: [1, 1, 1, 1, 1], marks: [1, 5, 9, 13, 17])
        }
        add("lists of unequal length", .pendulums) { () throws(E) -> Level in try Self.base(amplitudes: [2, 1]) }
        add("amplitude 0", .amplitudes) { () throws(E) -> Level in try Self.base(amplitudes: [0, 1, 1]) }
        add("amplitude 5", .amplitudes) { () throws(E) -> Level in try Self.base(amplitudes: [2, 1, 5]) }
        add("a track leaving the line on the left", .tracks) { () throws(E) -> Level in
            try Self.base(pivots: [1, 5, 9])
        }
        add("a track leaving the line on the right", .tracks) { () throws(E) -> Level in
            try Self.base(pivots: [7, 5, 10])
        }
        add("offset A + 1", .offsets) { () throws(E) -> Level in try Self.base(offsets: [3, 0, -1]) }
        add("offset −A − 1", .offsets) { () throws(E) -> Level in try Self.base(offsets: [0, 0, -2]) }
        add("direction 0", .directions) { () throws(E) -> Level in try Self.base(directions: [0, -1, 1]) }
        add("direction +1 at offset +A", .directions) { () throws(E) -> Level in
            try Self.base(offsets: [2, 0, -1], directions: [1, -1, 1])
        }
        add("direction −1 at offset −A", .directions) { () throws(E) -> Level in
            try Self.base(directions: [1, -1, -1])
        }
        add("two marks on one position", .marks) { () throws(E) -> Level in try Self.base(marks: [8, 4, 8]) }
        add("a mark off its own track", .marks) { () throws(E) -> Level in try Self.base(marks: [8, 4, 7]) }
        return cases
    }

    /// The refusals of the loop, hold, locked, horizon, window, budget and start-run codes.
    static func scheduleRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        func add(_ label: String, _ code: E.Code, _ build: @escaping () throws(E) -> Level) {
            cases.append(Refusal(label: label, code: code, build: build))
        }
        add("loop 1", .loop) { () throws(E) -> Level in try Self.base(loop: 1, startHolds: [[]]) }
        add("loop 9", .loop) { () throws(E) -> Level in
            try Self.base(loop: 9, startHolds: Array(repeating: [], count: 9))
        }
        add("three hold lists for loop 4", .holds) { () throws(E) -> Level in
            try Self.base(startHolds: [[], [], []])
        }
        add("an unsorted hold list", .holds) { () throws(E) -> Level in
            try Self.base(startHolds: [[2, 1], [], [], []])
        }
        add("a repeated hold", .holds) { () throws(E) -> Level in try Self.base(startHolds: [[1, 1], [], [], []]) }
        add("pendulum 3 in a three-pendulum level", .holds) { () throws(E) -> Level in
            try Self.base(startHolds: [[], [3], [], []])
        }
        add("locked unsorted", .locked) { () throws(E) -> Level in try Self.base(locked: [2, 1]) }
        add("locked out of range", .locked) { () throws(E) -> Level in try Self.base(locked: [3]) }
        add("every pendulum locked", .locked) { () throws(E) -> Level in try Self.base(locked: [0, 1, 2]) }
        add("horizon 0", .horizon) { () throws(E) -> Level in try Self.base(horizon: 0) }
        add("horizon 121", .horizon) { () throws(E) -> Level in try Self.base(horizon: 121) }
        add("a window with one entry", .window) { () throws(E) -> Level in try Self.base(window: [8]) }
        add("a window first after last", .window) { () throws(E) -> Level in try Self.base(window: [9, 8]) }
        add("a window last after the horizon", .window) { () throws(E) -> Level in try Self.base(window: [8, 17]) }
        add("a window before tick 0", .window) { () throws(E) -> Level in try Self.base(window: [-1, 8]) }
        add("budget 0", .budget) { () throws(E) -> Level in try Self.base(budget: 0) }
        add("budget 41", .budget) { () throws(E) -> Level in try Self.base(budget: 41) }
        add("two bobs on one position at tick 0", .startContact) { () throws(E) -> Level in
            try Self.base(offsets: [-2, 0, -1])
        }
        add("the fixture with its solution as start holds", .startSolved) { () throws(E) -> Level in
            try Self.base(startHolds: [[], [], [2], [1, 2]])
        }
        add("a synced start on a certified level", .startSolved) { () throws(E) -> Level in
            try Self.base(startHolds: [[], [], [2], [1, 2]], certifiedImpossible: true)
        }
        return cases
    }

    @Test func everyReasonCodeIsRefused() {
        var codes: Set<E.Code> = []
        var count: Int = 0
        let cases: [Refusal] = Self.shapeRefusals() + Self.scheduleRefusals()
        for refusalCase in cases {
            let error: E? = Self.refusal(refusalCase.build)
            #expect(error?.code == refusalCase.code,
                    "\(refusalCase.label): \(error?.reasonCode ?? "accepted") \(error?.detail ?? "")")
            #expect(error?.reasonCode == "r3-g19." + refusalCase.code.rawValue, "\(refusalCase.label)")
            if error?.code == refusalCase.code { codes.insert(refusalCase.code) }
            count += 1
        }
        #expect(count >= 17, "at least 17 refusals (SC-R03G1901-002, amendment I1)")
        var expected: Set<E.Code> = Set(E.Code.allCases)
        expected.remove(.encoding)
        #expect(expected.count == 17)
        #expect(codes == expected, "every load-time reason code (17) is exercised")
    }

    @Test func refusalDetailsNameTheValue() {
        let budget: E? = Self.refusal({ () throws(E) -> Level in try Self.base(budget: 41) })
        #expect(budget?.detail == "budget 41")
        let width: E? = Self.refusal({ () throws(E) -> Level in try Self.base(width: 25) })
        #expect(width?.detail == "width 25")
        let lists: E? = Self.refusal({ () throws(E) -> Level in try Self.base(amplitudes: [2, 1]) })
        #expect(lists?.detail == "pendulum lists 3/2,3,3,3")
        let track: E? = Self.refusal({ () throws(E) -> Level in try Self.base(pivots: [1, 5, 9]) })
        #expect(track?.detail == "p0 pivot 1 amplitude 2 on width 11")
        let direction: E? = Self.refusal({ () throws(E) -> Level in try Self.base(directions: [1, -1, -1]) })
        #expect(direction?.detail == "p2 direction -1 at offset -1")
        let shared: E? = Self.refusal({ () throws(E) -> Level in try Self.base(marks: [8, 4, 8]) })
        #expect(shared?.detail == "p0 and p2 share mark 8")
        let off: E? = Self.refusal({ () throws(E) -> Level in try Self.base(marks: [8, 4, 7]) })
        #expect(off?.detail == "p2 mark 7 is off its track")
        let holds: E? = Self.refusal({ () throws(E) -> Level in try Self.base(startHolds: [[], [], []]) })
        #expect(holds?.detail == "hold lists 3 for loop 4")
        let order: E? = Self.refusal({ () throws(E) -> Level in try Self.base(startHolds: [[2, 1], [], [], []]) })
        #expect(order?.detail == "slot 0 holds order")
        let range: E? = Self.refusal({ () throws(E) -> Level in try Self.base(startHolds: [[], [3], [], []]) })
        #expect(range?.detail == "slot 1 holds 3 is not a pendulum")
        let frozen: E? = Self.refusal({ () throws(E) -> Level in try Self.base(locked: [0, 1, 2]) })
        #expect(frozen?.detail == "every pendulum locked")
        let window: E? = Self.refusal({ () throws(E) -> Level in try Self.base(window: [8, 17]) })
        #expect(window?.detail == "window 8,17 for horizon 16")
        let entries: E? = Self.refusal({ () throws(E) -> Level in try Self.base(window: [8]) })
        #expect(entries?.detail == "window entries 1")
        let contact: E? = Self.refusal({ () throws(E) -> Level in try Self.base(offsets: [-2, 0, -1]) })
        #expect(contact?.detail == "p0 and p1 share position 5 at tick 0")
        let solved: E? = Self.refusal({ () throws(E) -> Level in try Self.base(startHolds: [[], [], [2], [1, 2]]) })
        #expect(solved?.detail == "start -|-|2|1,2 synced at tick 11")
    }

    /// Cases with two or more bad values: the first in the validation order of data-model.md wins (one case per
    /// adjacent pair of the 17 load-time codes).
    static func orderRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        func add(_ label: String, _ code: E.Code, _ build: @escaping () throws(E) -> Level) {
            cases.append(Refusal(label: label, code: code, build: build))
        }
        add("version before id", .version) { () throws(E) -> Level in try Self.base(version: 2, id: "Bad") }
        add("id before width", .id) { () throws(E) -> Level in try Self.base(id: "Bad", width: 1) }
        add("width before pendulums", .width) { () throws(E) -> Level in
            try Self.base(width: 25, amplitudes: [2, 1])
        }
        add("pendulums before amplitudes", .pendulums) { () throws(E) -> Level in
            try Self.base(amplitudes: [0, 1])
        }
        add("amplitudes before tracks", .amplitudes) { () throws(E) -> Level in
            try Self.base(amplitudes: [5, 1, 1])
        }
        add("tracks before offsets", .tracks) { () throws(E) -> Level in
            try Self.base(pivots: [1, 5, 9], offsets: [3, 0, -1])
        }
        add("offsets before directions", .offsets) { () throws(E) -> Level in
            try Self.base(offsets: [3, 0, -1], directions: [0, -1, 1])
        }
        add("directions before marks", .directions) { () throws(E) -> Level in
            try Self.base(directions: [0, -1, 1], marks: [8, 4, 8])
        }
        add("marks before loop", .marks) { () throws(E) -> Level in
            try Self.base(marks: [8, 4, 8], loop: 9)
        }
        add("loop before holds", .loop) { () throws(E) -> Level in try Self.base(loop: 9) }
        add("holds before locked", .holds) { () throws(E) -> Level in
            try Self.base(startHolds: [[3], [], [], []], locked: [3])
        }
        add("locked before horizon", .locked) { () throws(E) -> Level in
            try Self.base(locked: [3], horizon: 0)
        }
        add("horizon before window", .horizon) { () throws(E) -> Level in try Self.base(horizon: 0) }
        add("window before budget", .window) { () throws(E) -> Level in
            try Self.base(window: [9, 8], budget: 0)
        }
        add("budget before startContact", .budget) { () throws(E) -> Level in
            try Self.base(offsets: [-2, 0, -1], budget: 0)
        }
        add("startContact before startSolved", .startContact) { () throws(E) -> Level in
            try Self.base(offsets: [-2, 0, -1], startHolds: [[], [], [2], [1, 2]])
        }
        return cases
    }

    @Test func refusalsFollowTheValidationOrder() {
        let cases: [Refusal] = Self.orderRefusals()
        #expect(cases.count == 16, "one case per adjacent pair of the 17 codes")
        for refusalCase in cases {
            let error: E? = Self.refusal(refusalCase.build)
            #expect(error?.code == refusalCase.code, "\(refusalCase.label): \(error?.reasonCode ?? "accepted")")
        }
    }

    @Test func edgesThatAreAccepted() throws {
        let longID: Level = try Self.base(id: String(repeating: "z", count: 32))
        #expect(longID.id.count == 32, "an id of 32")
        let widest: Level = try Self.base(width: 24)
        #expect(widest.width == 24, "width 24")
        let narrow: E? = Self.refusal({ () throws(E) -> Level in
            try Self.base(width: 2, pivots: [1], amplitudes: [1], offsets: [0], directions: [1], marks: [1])
        })
        #expect(narrow?.code == .tracks, "width 2 passes the width rule; no track of amplitude 1 fits in it")
        let one: Level = try Self.base(budget: 1)
        let forty: Level = try Self.base(budget: 40)
        #expect(one.budget == 1 && forty.budget == 40, "budget 1 and 40")
        let flagged: Level = try Self.base(certifiedImpossible: true)
        #expect(flagged.certifiedImpossible, "the flag is not checked at load (the pipeline certifies it)")
        let shortLoop: Level = try Self.base(loop: 2, startHolds: [[], []])
        let longLoop: Level = try Self.base(loop: 8, startHolds: Array(repeating: [], count: 8))
        #expect(shortLoop.loop == 2 && longLoop.loop == 8, "loop 2 and 8")
        let twoLocked: Level = try Self.base(locked: [0, 1])
        #expect(twoLocked.freePendulums == [2], "n − 1 pendulums locked")
        let point: Level = try Self.base(window: [16, 16])
        #expect(point.window == [16, 16], "a one-tick window at the horizon")
        let zero: Level = try Self.base(window: [0, 16])
        #expect(zero.window == [0, 16], "a window from tick 0")
        let ends: Level = try Self.base(offsets: [2, 0, -1], directions: [-1, -1, 1])
        #expect(ends.offsets == [2, 0, -1], "offsets +A and −A with inward directions")
        let held: Level = try Self.base(startHolds: [[0, 1, 2], [], [], []])
        #expect(held.startHolds[0] == [0, 1, 2], "a slot may hold every pendulum")
        let wide: Level = try F.wide()
        #expect(wide.horizon == 120 && wide.amplitudes[1] == 4, "horizon 120 and amplitude 4")
        let quad: Level = try F.quad()
        #expect(quad.pendulumCount == Level.maxPendulums, "four pendulums")
    }

    // MARK: Decoding

    @Test func decodeRefusesEveryNonCanonicalOrUnknownForm() throws {
        let text: String = Self.smallText
        #expect(Self.decodeRefusal(text) == nil, "the canonical form decodes")
        let unreadable: E? = Self.decodeRefusal("not json")
        #expect(unreadable?.reasonCode == "r3-g19.encoding" && unreadable?.detail == "unreadable")
        #expect(Self.decodeRefusal("")?.detail == "unreadable")
        let newer: String = text.replacingOccurrences(of: "\"version\":1", with: "\"version\":2")
        #expect(Self.decodeRefusal(newer)?.reasonCode == "r3-g19.version")
        let newerWithoutBudget: String = newer.replacingOccurrences(of: "\"budget\":6,", with: "")
        #expect(Self.decodeRefusal(newerWithoutBudget)?.reasonCode == "r3-g19.version", "the version is read first")
        let noBudget: String = text.replacingOccurrences(of: "\"budget\":6,", with: "")
        #expect(Self.decodeRefusal(noBudget)?.detail == "unreadable", "a missing field")
        let noLocked: String = text.replacingOccurrences(of: "\"locked\":[],", with: "")
        #expect(Self.decodeRefusal(noLocked)?.detail == "unreadable", "the locked list is always stored")
        let stringBudget: String = text.replacingOccurrences(of: "\"budget\":6", with: "\"budget\":\"6\"")
        #expect(Self.decodeRefusal(stringBudget)?.detail == "unreadable", "a mistyped field")
        let flatHolds: String = text.replacingOccurrences(of: "\"startHolds\":[[],[],[],[]]",
                                                          with: "\"startHolds\":[0,0,0,0]")
        #expect(Self.decodeRefusal(flatHolds)?.detail == "unreadable", "a hold slot is an array")
        let budget: String = text.replacingOccurrences(of: "\"budget\":6", with: "\"budget\":41")
        #expect(Self.decodeRefusal(budget)?.reasonCode == "r3-g19.budget", "decoding re-checks the rules")
        let width: String = text.replacingOccurrences(of: "\"width\":11", with: "\"width\":25")
        #expect(Self.decodeRefusal(width)?.reasonCode == "r3-g19.width")
        let crowded: String = text.replacingOccurrences(of: "\"offsets\":[0,0,-1]", with: "\"offsets\":[-2,0,-1]")
        #expect(Self.decodeRefusal(crowded)?.reasonCode == "r3-g19.startContact", "two bobs at position 5")
        let solved: String = text.replacingOccurrences(of: "\"startHolds\":[[],[],[],[]]",
                                                       with: "\"startHolds\":[[],[],[2],[1,2]]")
        #expect(Self.decodeRefusal(solved)?.reasonCode == "r3-g19.startSolved", "a synced start")
        let spaced: String = text.replacingOccurrences(of: "\"budget\":6", with: "\"budget\": 6")
        let noncanonical: E? = Self.decodeRefusal(spaced)
        #expect(noncanonical?.reasonCode == "r3-g19.encoding" && noncanonical?.detail == "noncanonical", "whitespace")
        let noLineFeed: String = String(text.dropLast())
        #expect(Self.decodeRefusal(noLineFeed)?.detail == "noncanonical", "no final LF")
        let crlf: String = String(text.dropLast()) + "\r\n"
        #expect(Self.decodeRefusal(crlf)?.detail == "noncanonical", "a CR LF ending")
        let extra: String = text.replacingOccurrences(of: "\"budget\":6,", with: "\"budget\":6,\"bonus\":1,")
        #expect(Self.decodeRefusal(extra)?.detail == "noncanonical", "an unknown key")
        let reordered: String = text.replacingOccurrences(of: "{\"amplitudes\":[2,1,1],\"budget\":6,",
                                                          with: "{\"budget\":6,\"amplitudes\":[2,1,1],")
        #expect(Self.decodeRefusal(reordered)?.detail == "noncanonical", "unsorted keys")
        let derived: String = text.replacingOccurrences(of: "\"id\":\"r03-g19-fx-small\",",
                                                        with: "\"id\":\"r03-g19-fx-small\",\"pendulumCount\":3,")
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
        #expect(try Level.decode(Data(Self.lockedText.utf8)) == locked, "start holds and locked round-trip")
    }
}
