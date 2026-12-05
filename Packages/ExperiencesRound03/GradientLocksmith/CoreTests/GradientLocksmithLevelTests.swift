// GradientLocksmithLevelTests — feature R03-G06-01 T-R03G0601-007 (FR-R03G0601-001 … 003; SC-R03G0601-001, 002;
// clarifications 1 and 5). The level ranges, ten fixed levels (S 3 … 12, 2 … 6 wheels, fixed, free and geared wheels,
// gears with sign ±1, a geared-on-geared chain up to the longest of 4 links, a non-core fixed wheel and two
// neighbouring fixed wheels, 1 … 12 pins) that round-trip byte for byte with pinned fingerprints, the canonical stored
// form (sorted keys, no whitespace, one LF), every refusal of spec §Input schema with its reason code in the validation
// order of plan §Fail-closed, and the decode refusals for unreadable, newer-schema, out-of-ring-hue, unknown-kind,
// misplaced-driver and non-canonical bytes.
//
// Gear chains: a chain of 5 links cannot be written. Wheel 0 is fixed and a fixed wheel never drives, so at most
// wheels 1 … 5 form one chain (4 links); gl-08-long-chain is that longest chain and loads, and a seventh wheel is
// refused as a wheel count first.
//
// Pinning rule (tasks.md T-R03G0601-007): a pinned value "RECORD" prints the computed fingerprint and records an issue;
// the lead pins the value after two host runs agree. The fixtures below are shared with the lock tests. Each was
// checked before the run with an independent model of the rules (every reachable setting enumerated): valid, the
// start closed, and the open settings noted in each fixture's documentation. Explicit types, plain loops, fixed values.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import GradientLocksmithCore

@Suite struct GradientLocksmithLevelTests {
    typealias Level = GradientLocksmithLevel
    typealias E = GradientLocksmithError

    // MARK: Pinned values (RECORD: the lead fills these in after two agreeing host runs)

    /// The pinned fingerprints of ``fixtures()``, in order. "RECORD" until the lead pins the values printed by two
    /// agreeing host runs; the test records an issue while a value is "RECORD".
    static let pinnedFingerprints: [String] = [
        "74608fcbba451875de472c705d02b88b54e9dae77b71c30b588afa081801cb6f", // gl-01-wrap
        "2d4354f3c0c4b108fe847b9b81ab77ff020f977a4ac67cac1221e49787bc31ac", // r03-g06-fx-small
        "6d586ff71273bbf8ba552c15d79d495220b78cd969941e1d30aae42c429eec21", // gl-03-gear-with
        "e5191d7578529976b1899ee344e0442ab52a81e1de99eeea2207a248bf0836c0", // gl-04-gear-against
        "348532e0781b454fa450b7722d9da77db4e0f14a9c1d74f43197270b6014a612", // gl-05-chain
        "91da771da3f7a79afc5e87566e053e4bc15253e31f628de1502b49ecafe7ad71", // gl-06-fixed-middle
        "433a0fc50c5e513c52da65949e86199b95206e6918bc66039a62937a90acaefd", // gl-07-fixed-pair
        "ddb01c3513b569b18e6f60686c5dfb1778f511dbbca50b0662b0e19fe1f59168", // gl-08-long-chain
        "2d779fe61f7e9bd8340219233755dacbee3306184f0e2e2926752225d172dd0d", // gl-09-eleven
        "0eefcabd86b50fd118d69384e7a424fe579dc5e9a11192f8297ed03125431bd9", // gl-10-twelve
    ]

    // MARK: Building blocks

    /// The hue steps of `values` (0 … 11 in every fixture).
    static func hues(_ values: [Int]) -> [HueStep] {
        var result: [HueStep] = []
        for value in values { result.append(HueStep(wrapping: value)) }
        return result
    }

    /// A fixed wheel painted `values` (start 0).
    static func fixed(_ values: [Int]) -> LockWheel { LockWheel(hues: hues(values), kind: .fixed) }

    /// A free wheel painted `values` starting at `start`.
    static func free(_ values: [Int], start: Int = 0) -> LockWheel {
        LockWheel(hues: hues(values), kind: .free, start: start)
    }

    /// A wheel painted `values` geared on `driver` with `sign`, starting at `start`.
    static func geared(_ values: [Int], on driver: Int, sign: Int, start: Int = 0) -> LockWheel {
        LockWheel(hues: hues(values), kind: .geared, driver: driver, sign: sign, start: start)
    }

    /// The pin on `seam` at `spoke` with transfer `delta`.
    static func pin(_ seam: Int, _ spoke: Int, _ delta: Int) -> LockPin {
        LockPin(seam: seam, spoke: spoke, delta: delta)
    }

    // MARK: The ten fixed levels

    /// gl-01-wrap: S 3, a free wheel at start 1 over the core, one pin (0, 0, δ 11): it needs hue 11 over hue 0 (a turn
    /// of −1 on the ring). Open only at offset 0.
    static func wrap() throws(E) -> Level {
        try Level(id: "gl-01-wrap", sectors: 3, wheels: [fixed([0, 4, 8]), free([11, 3, 7], start: 1)],
                  pins: [pin(0, 0, 11)], budget: 3)
    }

    /// r03-g06-fx-small (the certified fixture of the spec): S 4, two free wheels, pins (0, 0, δ 6) and (1, 2, δ 6),
    /// budget 6. Of 16 settings only (0, 1, 2) opens the lock.
    static func fxSmall() throws(E) -> Level {
        try Level(id: "r03-g06-fx-small", sectors: 4,
                  wheels: [fixed([0, 3, 6, 9]), free([7, 5, 3, 6]), free([11, 8, 3, 1])],
                  pins: [pin(0, 0, 6), pin(1, 2, 6)], budget: 6)
    }

    /// gl-03-gear-with: S 5, wheel 2 geared on free wheel 1 with sign +1 (start 3). 5 settings; only (0, 1, 4) opens.
    static func gearWith() throws(E) -> Level {
        try Level(id: "gl-03-gear-with", sectors: 5,
                  wheels: [fixed([5, 2, 6, 10, 0]), free([1, 8, 1, 5, 9]), geared([8, 3, 0, 1, 6], on: 1, sign: 1,
                                                                                    start: 3)],
                  pins: [pin(0, 1, 11), pin(1, 0, 6), pin(1, 3, 5)], budget: 8)
    }

    /// gl-04-gear-against (counterexample 3 of the spec): S 6, wheel 3 geared on wheel 1 with sign −1. 36 settings;
    /// only (0, 3, 0, 3) opens.
    static func gearAgainst() throws(E) -> Level {
        try Level(id: "gl-04-gear-against", sectors: 6,
                  wheels: [fixed([0, 2, 4, 6, 8, 10]), free([10, 6, 9, 10, 0, 9]), free([0, 1, 11, 8, 2, 10]),
                           geared([4, 0, 11, 3, 5, 9], on: 1, sign: -1)],
                  pins: [pin(0, 0, 10), pin(1, 2, 2), pin(2, 4, 10)], budget: 9)
    }

    /// gl-05-chain: S 7, wheel 2 geared on free wheel 1 (−1) and wheel 3 geared on wheel 2 (−1): wheel 3 turns with
    /// wheel 1 (sign product +1). Starts (0, 4, 2, 5); 7 settings; only (0, 6, 0, 0) opens.
    static func chain() throws(E) -> Level {
        try Level(id: "gl-05-chain", sectors: 7,
                  wheels: [fixed([8, 4, 11, 6, 5, 10, 6]), free([3, 1, 3, 7, 2, 1, 5], start: 4),
                           geared([0, 1, 0, 9, 2, 8, 1], on: 1, sign: -1, start: 2),
                           geared([9, 0, 1, 3, 9, 6, 2], on: 2, sign: -1, start: 5)],
                  pins: [pin(0, 0, 5), pin(0, 4, 8), pin(1, 2, 5), pin(2, 1, 11), pin(2, 6, 1)], budget: 12)
    }

    /// gl-06-fixed-middle: S 8, a non-core fixed wheel 2 between free wheels 1 and 3, wheel 4 geared on wheel 3 (+1).
    /// 64 settings; only (0, 4, 0, 4, 6) opens.
    static func fixedMiddle() throws(E) -> Level {
        try Level(id: "gl-06-fixed-middle", sectors: 8,
                  wheels: [fixed([10, 9, 4, 10, 9, 4, 10, 8]), free([0, 9, 1, 4, 1, 8, 0, 6], start: 3),
                           fixed([0, 4, 1, 4, 5, 10, 2, 1]), free([0, 9, 8, 4, 1, 7, 9, 8], start: 2),
                           geared([7, 1, 8, 2, 4, 6, 9, 4], on: 3, sign: 1, start: 4)],
                  pins: [pin(0, 3, 8), pin(1, 0, 11), pin(1, 5, 1), pin(2, 2, 8), pin(2, 7, 3), pin(3, 1, 7)],
                  budget: 14)
    }

    /// gl-07-fixed-pair: S 9, fixed wheels 0 and 1 with two met pins between them, wheel 3 geared on free wheel 2 (−1),
    /// free wheel 4. 81 settings; only (0, 0, 8, 7, 3) opens.
    static func fixedPair() throws(E) -> Level {
        try Level(id: "gl-07-fixed-pair", sectors: 9,
                  wheels: [fixed([0, 1, 2, 3, 4, 5, 6, 7, 8]), fixed([2, 3, 4, 5, 6, 7, 8, 9, 11]),
                           free([1, 4, 7, 10, 2, 5, 8, 11, 6], start: 4),
                           geared([3, 8, 1, 6, 11, 4, 9, 2, 10], on: 2, sign: -1, start: 2),
                           free([0, 5, 10, 3, 8, 1, 6, 11, 9], start: 7)],
                  pins: [pin(0, 0, 2), pin(0, 8, 3), pin(1, 3, 9), pin(2, 1, 11), pin(2, 6, 11), pin(3, 0, 5),
                         pin(3, 4, 8)],
                  budget: 18)
    }

    /// gl-08-long-chain: S 10, six wheels, free wheel 1 driving 2 (−1), 3 (+1), 4 (−1) and 5 (+1) in one chain of 4
    /// links (the longest a lock can hold). 10 settings; only (0, 4, 5, 2, 7, 1) opens.
    static func longChain() throws(E) -> Level {
        try Level(id: "gl-08-long-chain", sectors: 10,
                  wheels: [fixed([2, 11, 10, 1, 4, 10, 1, 2, 7, 10]),
                           free([3, 5, 10, 11, 8, 11, 10, 4, 6, 10], start: 9),
                           geared([6, 8, 6, 3, 6, 2, 8, 5, 8, 7], on: 1, sign: -1),
                           geared([1, 3, 10, 11, 1, 11, 8, 2, 5, 4], on: 2, sign: 1, start: 7),
                           geared([1, 2, 9, 8, 3, 7, 5, 1, 8, 2], on: 3, sign: -1, start: 2),
                           geared([1, 3, 6, 4, 3, 0, 9, 1, 7, 11], on: 4, sign: 1, start: 6)],
                  pins: [pin(0, 2, 8), pin(1, 0, 4), pin(1, 7, 7), pin(2, 4, 3), pin(2, 9, 8), pin(3, 3, 2),
                         pin(3, 5, 9), pin(4, 8, 11)],
                  budget: 24)
    }

    /// gl-09-eleven: S 11, six wheels, free wheels 1, 2 and 5, wheel 3 geared on 1 (+1), wheel 4 geared on 2 (−1),
    /// eleven pins. 1,331 settings; only (0, 2, 3, 0, 9, 2) opens.
    static func eleven() throws(E) -> Level {
        try Level(id: "gl-09-eleven", sectors: 11,
                  wheels: [fixed([0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10]),
                           free([3, 5, 7, 9, 11, 1, 4, 6, 8, 10, 0], start: 9),
                           free([6, 9, 0, 3, 7, 10, 1, 4, 8, 11, 2], start: 1),
                           geared([10, 2, 6, 9, 1, 5, 8, 0, 4, 7, 11], on: 1, sign: 1, start: 7),
                           geared([4, 8, 0, 5, 9, 1, 6, 10, 2, 7, 11], on: 2, sign: -1),
                           free([1, 7, 2, 8, 3, 9, 4, 10, 5, 11, 6])],
                  pins: [pin(0, 0, 10), pin(0, 6, 5), pin(1, 2, 11), pin(1, 8, 6), pin(2, 1, 3), pin(2, 5, 5),
                         pin(2, 10, 7), pin(3, 3, 4), pin(3, 7, 7), pin(4, 4, 8), pin(4, 9, 6)],
                  budget: 30)
    }

    /// gl-10-twelve: S 12, two free wheels, twelve pins, budget 60; no setting of its 144 opens the lock, so it carries
    /// `certifiedImpossible`.
    static func twelve() throws(E) -> Level {
        var pins: [LockPin] = []
        for spoke in 0..<6 { pins.append(pin(0, spoke, spoke + 1)) }
        for (spoke, delta) in [(6, 9), (7, 3), (8, 8), (9, 2), (10, 7), (11, 1)] { pins.append(pin(1, spoke, delta)) }
        return try Level(id: "gl-10-twelve", sectors: 12,
                         wheels: [fixed([0, 5, 10, 3, 8, 1, 6, 11, 4, 9, 2, 7]),
                                  free([1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 0], start: 6),
                                  free([7, 0, 5, 10, 3, 8, 1, 6, 11, 4, 9, 2], start: 3)],
                         pins: pins, budget: 60, certifiedImpossible: true)
    }

    /// The ten fixed levels, in pin order.
    static func fixtures() throws(E) -> [Level] {
        try [wrap(), fxSmall(), gearWith(), gearAgainst(), chain(), fixedMiddle(), fixedPair(), longChain(),
             eleven(), twelve()]
    }

    /// The open settings of ``fixtures()`` found by the independent enumeration, in fixture order (none for
    /// gl-10-twelve).
    static let openSettings: [[[Int]]] = [
        [[0, 0]], [[0, 1, 2]], [[0, 1, 4]], [[0, 3, 0, 3]], [[0, 6, 0, 0]], [[0, 4, 0, 4, 6]], [[0, 0, 8, 7, 3]],
        [[0, 4, 5, 2, 7, 1]], [[0, 2, 3, 0, 9, 2]], [],
    ]

    /// The number of settings reachable from the start of each of ``fixtures()``, in fixture order.
    static let reachableCounts: [Int] = [3, 16, 5, 36, 7, 64, 81, 10, 1_331, 144]

    // MARK: Refusal helpers

    /// The wheels of r03-g06-fx-small.
    static let baseWheels: [LockWheel] = [fixed([0, 3, 6, 9]), free([7, 5, 3, 6]), free([11, 8, 3, 1])]

    /// The pins of r03-g06-fx-small.
    static let basePins: [LockPin] = [pin(0, 0, 6), pin(1, 2, 6)]

    /// The r03-g06-fx-small level with the given arguments replaced.
    static func base(id: String = "gl-base", sectors: Int = 4, wheels: [LockWheel]? = nil, pins: [LockPin]? = nil,
                     budget: Int = 6, hold: Int = 8, schema: Int = 1) throws(E) -> Level {
        try Level(id: id, sectors: sectors, wheels: wheels ?? baseWheels, pins: pins ?? basePins, budget: budget,
                  hold: hold, schema: schema)
    }

    /// The base wheels with wheel `index` replaced by `wheel`.
    static func replacing(_ index: Int, with wheel: LockWheel) -> [LockWheel] {
        var wheels: [LockWheel] = baseWheels
        wheels[index] = wheel
        return wheels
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

    /// A refusal case that replaces the base wheels.
    static func wheelCase(_ label: String, _ wheels: [LockWheel], _ expected: E) -> Refusal {
        Refusal(label: label, expected: expected, build: { () throws(E) -> Level in try Self.base(wheels: wheels) })
    }

    /// A refusal case that replaces the base pins.
    static func pinCase(_ label: String, _ pins: [LockPin], _ expected: E) -> Refusal {
        Refusal(label: label, expected: expected, build: { () throws(E) -> Level in try Self.base(pins: pins) })
    }

    // MARK: Ranges

    @Test func rangesAndConstants() {
        #expect(Level.schema == 1)
        #expect(Level.hold == 8)
        #expect(Level.maxIDLength == 64)
        #expect(Level.maxChain == 4)
        #expect(Level.sectorRange == 3...12)
        #expect(Level.wheelRange == 2...6)
        #expect(Level.pinRange == 1...60)
        #expect(Level.budgetRange == 1...60)
        #expect(Level.wheelRange.upperBound - 2 == Level.maxChain, "the longest writable chain has 4 links")
        let wrapPin: LockPin = Self.pin(0, 0, 11)
        #expect(wrapPin.demand(inner: HueStep(wrapping: 0)) == HueStep(11), "δ 11 wraps hue 0 to hue 11")
        #expect(Self.pin(0, 0, 6).demand(inner: HueStep(wrapping: 9)) == HueStep(3), "9 + 6 wraps to 3")
        #expect(WheelKind.allCases.count == 3)
    }

    @Test func derivedGridDrivesStartAndFreeWheels() throws {
        let levels: [Level] = try Self.fixtures()
        let small: Level = levels[1]
        #expect(small.grid == CellGrid(rows: 3, columns: 4))
        #expect(small.startOffsets == LockOffsets(wheels: [0, 0, 0]))
        #expect(small.freeWheels == [1, 2])
        #expect(small.hold == 8 && small.schema == 1 && !small.certifiedImpossible)
        let against: Level = levels[3]
        #expect(against.freeWheels == [1, 2])
        #expect(against.drives.count == 4)
        #expect(against.drives.root(of: 3) == 1 && against.drives.sign(of: 3) == -1 && against.drives.depth(of: 3) == 1)
        #expect(against.drives.root(of: 0) == 0 && against.drives.depth(of: 0) == 0, "the core is a root")
        let chain: Level = levels[4]
        #expect(chain.startOffsets == LockOffsets(wheels: [0, 4, 2, 5]))
        #expect(chain.drives.sign(of: 3) == 1, "−1 · −1 along the chain")
        #expect(chain.drives.depth(of: 3) == 2)
        #expect(chain.drives.followers(of: 1) == [2, 3])
        let long: Level = levels[7]
        #expect(long.freeWheels == [1])
        #expect(long.drives.depth(of: 5) == Level.maxChain, "the longest chain loads")
        #expect(long.drives.root(of: 5) == 1)
        let middle: Level = levels[5]
        #expect(middle.freeWheels == [1, 3], "the non-core fixed wheel 2 is not free")
        #expect(middle.drives.followers(of: 2) == [], "a fixed wheel drives nothing")
        #expect(levels[9].certifiedImpossible)
        #expect(levels[0].grid.columnCells(1) == [1, 4], "a spoke is a grid column, core outward")
    }

    // MARK: Round trips and fingerprints

    @Test func tenLevelsRoundTripByteForByte() throws {
        let levels: [Level] = try Self.fixtures()
        #expect(levels.count == 10)
        var sectors: Set<Int> = []
        var wheelCounts: Set<Int> = []
        var pinCounts: Set<Int> = []
        var kinds: Set<String> = []
        var signs: Set<Int> = []
        var longest: Int = 0
        var seen: Set<String> = []
        for index in 0..<levels.count {
            let level: Level = levels[index]
            sectors.insert(level.sectors)
            wheelCounts.insert(level.wheels.count)
            pinCounts.insert(level.pins.count)
            for wheelIndex in 0..<level.wheels.count {
                let wheel: LockWheel = level.wheels[wheelIndex]
                kinds.insert(wheel.kind.rawValue)
                if let sign = wheel.sign { signs.insert(sign) }
                longest = max(longest, level.drives.depth(of: wheelIndex))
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
                print("GradientLocksmithLevelTests pin \(index) \(level.id): \(level.fingerprint)")
                Issue.record("fingerprint of \(level.id) not pinned yet: \(level.fingerprint)")
            } else {
                #expect(level.fingerprint == pinned, "pinned fingerprint of \(level.id)")
            }
        }
        #expect(seen.count == 10, "ten distinct fingerprints")
        #expect(sectors == Set(3...12), "every sector count 3 … 12")
        #expect(wheelCounts.contains(2) && wheelCounts.contains(6), "2 … 6 wheels")
        #expect(pinCounts.contains(1) && pinCounts.contains(12), "1 … 12 pins")
        #expect(kinds == ["fixed", "free", "geared"], "every wheel kind")
        #expect(signs == [1, -1], "gears with and against their drivers")
        #expect(longest == 4, "a chain of 4 links")
    }

    /// The canonical text of r03-g06-fx-small.
    static let smallText: String = "{"
        + "\"budget\":6,\"certifiedImpossible\":false,\"hold\":8,\"id\":\"r03-g06-fx-small\","
        + "\"pins\":[{\"delta\":6,\"seam\":0,\"spoke\":0},{\"delta\":6,\"seam\":1,\"spoke\":2}],"
        + "\"schema\":1,\"sectors\":4,"
        + "\"wheels\":[{\"hues\":[0,3,6,9],\"kind\":\"fixed\",\"start\":0},"
        + "{\"hues\":[7,5,3,6],\"kind\":\"free\",\"start\":0},"
        + "{\"hues\":[11,8,3,1],\"kind\":\"free\",\"start\":0}]}\n"

    @Test func storedFormIsSortedCompactJSON() throws {
        let level: Level = try Self.fxSmall()
        let text: String = String(decoding: level.canonicalData(), as: UTF8.self)
        #expect(text == Self.smallText)
        #expect(try Level.decode(Data(Self.smallText.utf8)) == level)
        let against: String = String(decoding: try Self.gearAgainst().canonicalData(), as: UTF8.self)
        #expect(against.contains("{\"driver\":1,\"hues\":[4,0,11,3,5,9],\"kind\":\"geared\",\"sign\":-1,\"start\":0}"),
                "a geared wheel stores its driver and sign")
        #expect(against.contains("{\"hues\":[10,6,9,10,0,9],\"kind\":\"free\",\"start\":0}"),
                "a free wheel stores neither")
        let flagged: String = String(decoding: try Self.twelve().canonicalData(), as: UTF8.self)
        #expect(flagged.contains("\"certifiedImpossible\":true"))
    }

    @Test func wheelsAndPinsCodeAsTheirStoredForm() throws {
        let encoder: JSONEncoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let gear: LockWheel = Self.geared([1, 2, 3], on: 1, sign: -1, start: 2)
        let gearText: String = String(decoding: try encoder.encode(gear), as: UTF8.self)
        #expect(gearText == "{\"driver\":1,\"hues\":[1,2,3],\"kind\":\"geared\",\"sign\":-1,\"start\":2}")
        #expect(try JSONDecoder().decode(LockWheel.self, from: Data(gearText.utf8)) == gear)
        let core: LockWheel = Self.fixed([0, 4, 8])
        let coreText: String = String(decoding: try encoder.encode(core), as: UTF8.self)
        #expect(coreText == "{\"hues\":[0,4,8],\"kind\":\"fixed\",\"start\":0}")
        let lockPin: LockPin = Self.pin(1, 2, 11)
        let pinText: String = String(decoding: try encoder.encode(lockPin), as: UTF8.self)
        #expect(pinText == "{\"delta\":11,\"seam\":1,\"spoke\":2}")
        #expect(try JSONDecoder().decode(LockPin.self, from: Data(pinText.utf8)) == lockPin)
    }

    // MARK: Refusals

    /// Schema, id, sector and wheel-count refusals.
    static func shapeRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        cases.append(Refusal(label: "schema 2", expected: .schema(2),
                             build: { () throws(E) -> Level in try Self.base(schema: 2) }))
        cases.append(Refusal(label: "id not a slug", expected: .id("Gl_01"),
                             build: { () throws(E) -> Level in try Self.base(id: "Gl_01") }))
        cases.append(Refusal(label: "empty id", expected: .id(""),
                             build: { () throws(E) -> Level in try Self.base(id: "") }))
        let long: String = String(repeating: "a", count: 65)
        cases.append(Refusal(label: "id of 65", expected: .id(long),
                             build: { () throws(E) -> Level in try Self.base(id: long) }))
        cases.append(Refusal(label: "sectors 2", expected: .sectors(2),
                             build: { () throws(E) -> Level in try Self.base(sectors: 2) }))
        cases.append(Refusal(label: "sectors 13", expected: .sectors(13),
                             build: { () throws(E) -> Level in try Self.base(sectors: 13) }))
        cases.append(wheelCase("1 wheel", [fixed([0, 3, 6, 9])], .wheels(1)))
        var seven: [LockWheel] = baseWheels
        for _ in 0..<4 { seven.append(free([7, 5, 3, 6])) }
        cases.append(wheelCase("7 wheels", seven, .wheels(7)))
        return cases
    }

    /// Per-wheel, core and free-wheel refusals.
    static func wheelRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        cases.append(wheelCase("a painting of 3", replacing(1, with: free([7, 5, 3])),
                               .wheel(index: 1, reason: "length")))
        cases.append(wheelCase("a painting of 5", replacing(2, with: free([11, 8, 3, 1, 4])),
                               .wheel(index: 2, reason: "length")))
        cases.append(wheelCase("sector S − 1 next to sector 0", replacing(1, with: free([7, 5, 3, 7])),
                               .wheel(index: 1, reason: "neighbours")))
        cases.append(wheelCase("sectors 0 and 1 equal", replacing(2, with: free([11, 11, 3, 1])),
                               .wheel(index: 2, reason: "neighbours")))
        cases.append(wheelCase("a painting of period 2", replacing(2, with: free([11, 8, 11, 8])),
                               .wheel(index: 2, reason: "periodic")))
        cases.append(wheelCase("a periodic core", replacing(0, with: fixed([0, 3, 0, 3])),
                               .wheel(index: 0, reason: "periodic")))
        cases.append(wheelCase("a free core", replacing(0, with: free([0, 3, 6, 9])), .core))
        cases.append(wheelCase("a fixed wheel with start 1",
                               replacing(0, with: LockWheel(hues: hues([0, 3, 6, 9]), kind: .fixed, start: 1)),
                               .wheel(index: 0, reason: "start")))
        cases.append(wheelCase("a start S", replacing(1, with: free([7, 5, 3, 6], start: 4)),
                               .wheel(index: 1, reason: "start")))
        cases.append(wheelCase("a start -1", replacing(2, with: free([11, 8, 3, 1], start: -1)),
                               .wheel(index: 2, reason: "start")))
        cases.append(wheelCase("no free wheel", [fixed([0, 3, 6, 9]), fixed([7, 5, 3, 6]), fixed([11, 8, 3, 1])],
                               .noFreeWheel))
        let driven: LockWheel = LockWheel(hues: hues([7, 5, 3, 6]), kind: .free, driver: 0)
        cases.append(wheelCase("a driver on a free wheel", replacing(1, with: driven),
                               .wheel(index: 1, reason: "driver")))
        let signed: LockWheel = LockWheel(hues: hues([7, 5, 3, 6]), kind: .free, sign: 1)
        cases.append(wheelCase("a sign on a free wheel", replacing(1, with: signed), .wheel(index: 1, reason: "sign")))
        let fixedDriven: LockWheel = LockWheel(hues: hues([0, 3, 6, 9]), kind: .fixed, driver: 1)
        cases.append(wheelCase("a driver on a fixed wheel", replacing(0, with: fixedDriven),
                               .wheel(index: 0, reason: "driver")))
        let noDriver: LockWheel = LockWheel(hues: hues([11, 8, 3, 1]), kind: .geared, sign: 1)
        cases.append(wheelCase("a geared wheel without a driver", replacing(2, with: noDriver),
                               .wheel(index: 2, reason: "driver")))
        let noSign: LockWheel = LockWheel(hues: hues([11, 8, 3, 1]), kind: .geared, driver: 1)
        cases.append(wheelCase("a geared wheel without a sign", replacing(2, with: noSign),
                               .wheel(index: 2, reason: "sign")))
        cases.append(wheelCase("a sign 0", replacing(2, with: geared([11, 8, 3, 1], on: 1, sign: 0)),
                               .wheel(index: 2, reason: "sign")))
        cases.append(wheelCase("a sign 2", replacing(2, with: geared([11, 8, 3, 1], on: 1, sign: 2)),
                               .wheel(index: 2, reason: "sign")))
        return cases
    }

    /// Drive-tree refusals (a chain of 5 links cannot be written; see the file header).
    static func driveRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        cases.append(wheelCase("a driver outside the lock", replacing(2, with: geared([11, 8, 3, 1], on: 3, sign: 1)),
                               .drive(wheel: 2, reason: "range")))
        cases.append(wheelCase("a driver -1", replacing(2, with: geared([11, 8, 3, 1], on: -1, sign: 1)),
                               .drive(wheel: 2, reason: "range")))
        cases.append(wheelCase("a wheel driving itself", replacing(2, with: geared([11, 8, 3, 1], on: 2, sign: 1)),
                               .drive(wheel: 2, reason: "nearer")))
        let outward: [LockWheel] = [fixed([0, 3, 6, 9]), geared([7, 5, 3, 6], on: 2, sign: -1), free([11, 8, 3, 1])]
        cases.append(wheelCase("a driver farther from the core", outward, .drive(wheel: 1, reason: "nearer")))
        cases.append(wheelCase("a fixed driver (a jammed train)",
                               replacing(2, with: geared([11, 8, 3, 1], on: 0, sign: 1)),
                               .drive(wheel: 2, reason: "fixed")))
        let middle: [LockWheel] = [fixed([0, 3, 6, 9]), fixed([1, 4, 7, 10]), geared([11, 8, 3, 1], on: 1, sign: -1),
                                   free([2, 5, 8, 11])]
        cases.append(wheelCase("a non-core fixed driver", middle, .drive(wheel: 2, reason: "fixed")))
        return cases
    }

    /// Pin, fixed-seam, budget, hold and open-start refusals.
    static func ruleRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        cases.append(pinCase("0 pins", [], .pin(index: 0, reason: "count")))
        var many: [LockPin] = []
        for index in 0..<61 { many.append(pin(index / 4, index % 4, 1)) }
        cases.append(pinCase("61 pins", many, .pin(index: 61, reason: "count")))
        cases.append(pinCase("a pin on seam W − 1", [pin(0, 0, 6), pin(2, 0, 6)], .pin(index: 1, reason: "seam")))
        cases.append(pinCase("a pin on seam -1", [pin(-1, 0, 6)], .pin(index: 0, reason: "seam")))
        cases.append(pinCase("a spoke S", [pin(0, 0, 6), pin(1, 4, 6)], .pin(index: 1, reason: "spoke")))
        cases.append(pinCase("a spoke -1", [pin(0, -1, 6)], .pin(index: 0, reason: "spoke")))
        cases.append(pinCase("δ 0", [pin(0, 0, 0), pin(1, 2, 6)], .pin(index: 0, reason: "delta")))
        cases.append(pinCase("δ 12", [pin(0, 0, 6), pin(1, 2, 12)], .pin(index: 1, reason: "delta")))
        cases.append(pinCase("two pins on one place", [pin(0, 0, 6), pin(0, 0, 5), pin(1, 2, 6)],
                             .pin(index: 1, reason: "duplicate")))
        cases.append(pinCase("seams out of order", [pin(1, 2, 6), pin(0, 0, 6)], .pin(index: 1, reason: "order")))
        cases.append(pinCase("spokes out of order", [pin(0, 1, 6), pin(0, 0, 6)], .pin(index: 1, reason: "order")))
        let pair: [LockWheel] = [fixed([0, 3, 6, 9]), fixed([1, 4, 7, 10]), free([11, 8, 3, 1])]
        cases.append(Refusal(label: "an unmet pin between two fixed wheels", expected: .fixedSeam(seam: 0, spoke: 0),
                             build: { () throws(E) -> Level in
                                 try Self.base(wheels: pair, pins: [Self.pin(0, 0, 2), Self.pin(1, 2, 6)])
                             }))
        let clash: [LockWheel] = [fixed([0, 3, 6, 9]), fixed([1, 3, 7, 10]), free([11, 8, 3, 1])]
        cases.append(Refusal(label: "an unpinned conflict between two fixed wheels",
                             expected: .fixedSeam(seam: 0, spoke: 1),
                             build: { () throws(E) -> Level in
                                 try Self.base(wheels: clash, pins: [Self.pin(0, 0, 1), Self.pin(1, 2, 6)])
                             }))
        cases.append(Refusal(label: "budget 0", expected: .budget(0),
                             build: { () throws(E) -> Level in try Self.base(budget: 0) }))
        cases.append(Refusal(label: "budget 61", expected: .budget(61),
                             build: { () throws(E) -> Level in try Self.base(budget: 61) }))
        cases.append(Refusal(label: "hold 7", expected: .hold(7),
                             build: { () throws(E) -> Level in try Self.base(hold: 7) }))
        cases.append(Refusal(label: "hold 9", expected: .hold(9),
                             build: { () throws(E) -> Level in try Self.base(hold: 9) }))
        let open: [LockWheel] = [fixed([0, 3, 6, 9]), free([7, 5, 3, 6], start: 1), free([11, 8, 3, 1], start: 2)]
        cases.append(wheelCase("a start that already opens the lock", open, .startSolved))
        return cases
    }

    @Test func everyRefusalNamesItsFieldAndCode() {
        let all: [Refusal] = Self.shapeRefusals() + Self.wheelRefusals() + Self.driveRefusals() + Self.ruleRefusals()
        #expect(all.count >= 14)
        var codes: Set<String> = []
        for refusalCase in all {
            let error: E? = Self.refusal(refusalCase.build)
            #expect(error == refusalCase.expected, "\(refusalCase.label)")
            #expect(error?.reasonCode == refusalCase.expected.reasonCode, "\(refusalCase.label) reason code")
            if let code = error?.reasonCode {
                #expect(code.hasPrefix("r3-g06."), "\(refusalCase.label)")
                codes.insert(code)
            }
        }
        let expected: Set<String> = [
            "r3-g06.schema", "r3-g06.id", "r3-g06.sectors", "r3-g06.wheels", "r3-g06.wheel", "r3-g06.core",
            "r3-g06.free", "r3-g06.drive", "r3-g06.pin", "r3-g06.fixed", "r3-g06.budget", "r3-g06.hold",
            "r3-g06.start",
        ]
        #expect(codes == expected, "every load-time reason code is exercised")
        #expect(E.encoding("noncanonical").reasonCode == "r3-g06.encoding")
        let coded: any ReasonCodedError = E.core
        #expect(coded.reasonCode == "r3-g06.core", "the error conforms to ReasonCodedError")
    }

    /// Cases with two or more bad values: the first in the validation order wins.
    static func orderRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        cases.append(Refusal(label: "schema before id", expected: .schema(2),
                             build: { () throws(E) -> Level in try Self.base(id: "Bad", schema: 2) }))
        cases.append(Refusal(label: "id before sectors", expected: .id("Bad"),
                             build: { () throws(E) -> Level in try Self.base(id: "Bad", sectors: 13) }))
        let one: [LockWheel] = [fixed([0, 3, 6, 9])]
        cases.append(Refusal(label: "sectors before the wheel count", expected: .sectors(2),
                             build: { () throws(E) -> Level in try Self.base(sectors: 2, wheels: one) }))
        cases.append(Refusal(label: "the wheel count before a wheel", expected: .wheels(1),
                             build: { () throws(E) -> Level in try Self.base(wheels: [Self.fixed([0, 0, 0, 0])]) }))
        let twoBad: [LockWheel] = [fixed([0, 3, 6, 9]), free([7, 5, 3]), free([11, 11, 3, 1])]
        cases.append(wheelCase("wheels in index order", twoBad, .wheel(index: 1, reason: "length")))
        cases.append(wheelCase("neighbours before periodic", replacing(1, with: free([8, 8, 8, 8])),
                               .wheel(index: 1, reason: "neighbours")))
        let both: LockWheel = LockWheel(hues: hues([7, 5, 3, 6]), kind: .free, driver: 0, sign: 1, start: 9)
        cases.append(wheelCase("driver before sign and start", replacing(1, with: both),
                               .wheel(index: 1, reason: "driver")))
        let signStart: LockWheel = LockWheel(hues: hues([7, 5, 3, 6]), kind: .free, sign: 1, start: 9)
        cases.append(wheelCase("sign before start", replacing(1, with: signStart), .wheel(index: 1, reason: "sign")))
        cases.append(wheelCase("a wheel before the core", replacing(0, with: free([0, 3, 6, 9], start: 9)),
                               .wheel(index: 0, reason: "start")))
        let geared0: [LockWheel] = [geared([0, 3, 6, 9], on: 1, sign: 1), fixed([7, 5, 3, 6]), fixed([11, 8, 3, 1])]
        cases.append(wheelCase("the core before a free wheel and the drive", geared0, .core))
        let jammed: [LockWheel] = [fixed([0, 3, 6, 9]), geared([7, 5, 3, 6], on: 0, sign: 1), fixed([11, 8, 3, 1])]
        cases.append(wheelCase("a free wheel before the drive", jammed, .noFreeWheel))
        let fixedDriver: [LockWheel] = replacing(2, with: geared([11, 8, 3, 1], on: 0, sign: 1))
        cases.append(Refusal(label: "the drive before the pins", expected: .drive(wheel: 2, reason: "fixed"),
                             build: { () throws(E) -> Level in try Self.base(wheels: fixedDriver, pins: []) }))
        let clash: [LockWheel] = [fixed([0, 3, 6, 9]), fixed([1, 3, 7, 10]), free([11, 8, 3, 1])]
        cases.append(Refusal(label: "the pins before the fixed seams", expected: .pin(index: 0, reason: "delta"),
                             build: { () throws(E) -> Level in
                                 try Self.base(wheels: clash, pins: [Self.pin(0, 0, 0)])
                             }))
        cases.append(Refusal(label: "the first fixed seam place in spoke order",
                             expected: .fixedSeam(seam: 0, spoke: 0),
                             build: { () throws(E) -> Level in
                                 try Self.base(wheels: clash, pins: [Self.pin(0, 0, 2), Self.pin(1, 2, 6)])
                             }))
        cases.append(Refusal(label: "the fixed seams before the budget", expected: .fixedSeam(seam: 0, spoke: 1),
                             build: { () throws(E) -> Level in
                                 try Self.base(wheels: clash, pins: [Self.pin(0, 0, 1), Self.pin(1, 2, 6)], budget: 0)
                             }))
        cases.append(Refusal(label: "the budget before the hold", expected: .budget(0),
                             build: { () throws(E) -> Level in try Self.base(budget: 0, hold: 7) }))
        let open: [LockWheel] = [fixed([0, 3, 6, 9]), free([7, 5, 3, 6], start: 1), free([11, 8, 3, 1], start: 2)]
        cases.append(Refusal(label: "the hold before the open start", expected: .hold(7),
                             build: { () throws(E) -> Level in try Self.base(wheels: open, hold: 7) }))
        return cases
    }

    @Test func refusalsFollowTheValidationOrder() {
        for refusalCase in Self.orderRefusals() {
            let error: E? = Self.refusal(refusalCase.build)
            #expect(error == refusalCase.expected, "\(refusalCase.label)")
        }
    }

    @Test func fixedSeamsThatHoldAreAccepted() throws {
        let pair: [LockWheel] = [Self.fixed([0, 3, 6, 9]), Self.fixed([1, 4, 7, 10]), Self.free([11, 8, 3, 1])]
        let level: Level = try Self.base(wheels: pair, pins: [Self.pin(0, 0, 1), Self.pin(1, 2, 6)])
        #expect(level.freeWheels == [2], "a met pin and no conflict between two fixed wheels")
        let middle: [LockWheel] = [Self.fixed([0, 3, 6, 9]), Self.free([7, 5, 3, 6]), Self.fixed([0, 3, 6, 9])]
        let apart: Level = try Self.base(wheels: middle, pins: [Self.pin(0, 0, 6), Self.pin(1, 2, 6)])
        #expect(apart.wheels[2].kind == .fixed, "fixed wheels that are not neighbours are never compared on load")
    }

    // MARK: Decoding

    @Test func decodeRefusesEveryNonCanonicalOrUnknownForm() throws {
        let text: String = Self.smallText
        #expect(Self.decodeRefusal(text) == nil, "the canonical form decodes")
        #expect(Self.decodeRefusal("not json") == .encoding("unreadable"))
        #expect(Self.decodeRefusal("") == .encoding("unreadable"))
        let newer: String = text.replacingOccurrences(of: "\"schema\":1", with: "\"schema\":2")
        #expect(Self.decodeRefusal(newer) == .schema(2))
        let noBudget: String = text.replacingOccurrences(of: "\"budget\":6,", with: "")
        #expect(Self.decodeRefusal(noBudget) == .encoding("unreadable"), "a missing field")
        let stringBudget: String = text.replacingOccurrences(of: "\"budget\":6", with: "\"budget\":\"6\"")
        #expect(Self.decodeRefusal(stringBudget) == .encoding("unreadable"), "a mistyped field")
        let hold: String = text.replacingOccurrences(of: "\"hold\":8", with: "\"hold\":7")
        #expect(Self.decodeRefusal(hold) == .hold(7))
        let budget: String = text.replacingOccurrences(of: "\"budget\":6", with: "\"budget\":61")
        #expect(Self.decodeRefusal(budget) == .budget(61), "decoding re-checks the rules")
        let hue12: String = text.replacingOccurrences(of: "[7,5,3,6]", with: "[7,5,3,12]")
        #expect(Self.decodeRefusal(hue12) == .wheel(index: 1, reason: "hue"), "a hue 12")
        let hueNegative: String = text.replacingOccurrences(of: "[11,8,3,1]", with: "[11,8,3,-1]")
        #expect(Self.decodeRefusal(hueNegative) == .wheel(index: 2, reason: "hue"), "a hue -1")
        let kind: String = text.replacingOccurrences(of: "\"kind\":\"free\"", with: "\"kind\":\"spinning\"")
        #expect(Self.decodeRefusal(kind) == .wheel(index: 1, reason: "kind"), "an unknown kind")
        let fixedDriver: String = text.replacingOccurrences(of: "{\"hues\":[0,3,6,9]",
                                                            with: "{\"driver\":1,\"hues\":[0,3,6,9]")
        #expect(Self.decodeRefusal(fixedDriver) == .wheel(index: 0, reason: "driver"), "a driver on the core")
        let opened: String = text.replacingOccurrences(
            of: "\"kind\":\"free\",\"start\":0},{\"hues\":[11,8,3,1],\"kind\":\"free\",\"start\":0}",
            with: "\"kind\":\"free\",\"start\":1},{\"hues\":[11,8,3,1],\"kind\":\"free\",\"start\":2}")
        #expect(Self.decodeRefusal(opened) == .startSolved, "a start already open")
        let spaced: String = text.replacingOccurrences(of: "\"budget\":6", with: "\"budget\": 6")
        #expect(Self.decodeRefusal(spaced) == .encoding("noncanonical"), "whitespace")
        let noLineFeed: String = String(text.dropLast())
        #expect(Self.decodeRefusal(noLineFeed) == .encoding("noncanonical"), "no final LF")
        let crlf: String = String(text.dropLast()) + "\r\n"
        #expect(Self.decodeRefusal(crlf) == .encoding("noncanonical"), "a CR LF ending")
        let extra: String = text.replacingOccurrences(of: "\"budget\":6,", with: "\"budget\":6,\"bonus\":1,")
        #expect(Self.decodeRefusal(extra) == .encoding("noncanonical"), "an unknown key")
        let nullDriver: String = text.replacingOccurrences(of: "{\"hues\":[7,5,3,6]",
                                                           with: "{\"driver\":null,\"hues\":[7,5,3,6]")
        #expect(Self.decodeRefusal(nullDriver) == .encoding("noncanonical"), "a null driver")
        let reordered: String = text.replacingOccurrences(of: "{\"delta\":6,\"seam\":0,\"spoke\":0}",
                                                          with: "{\"seam\":0,\"delta\":6,\"spoke\":0}")
        #expect(Self.decodeRefusal(reordered) == .encoding("noncanonical"), "unsorted keys")
    }

    @Test func decodeAcceptsAGearedWheelInCanonicalForm() throws {
        let text: String = Self.smallText.replacingOccurrences(
            of: "{\"hues\":[11,8,3,1],\"kind\":\"free\",\"start\":0}",
            with: "{\"driver\":1,\"hues\":[11,8,3,1],\"kind\":\"geared\",\"sign\":-1,\"start\":0}")
        let decoded: Level = try Level.decode(Data(text.utf8))
        let built: Level = try Self.base(id: "r03-g06-fx-small",
                                         wheels: Self.replacing(2, with: Self.geared([11, 8, 3, 1], on: 1, sign: -1)))
        #expect(decoded == built)
        #expect(decoded.freeWheels == [1])
        #expect(decoded.drives.sign(of: 2) == -1)
        #expect(decoded.canonicalData() == Data(text.utf8))
        let flagged: String = Self.smallText.replacingOccurrences(of: "\"certifiedImpossible\":false",
                                                                  with: "\"certifiedImpossible\":true")
        #expect(try Level.decode(Data(flagged.utf8)).certifiedImpossible, "the flag round-trips")
    }
}
