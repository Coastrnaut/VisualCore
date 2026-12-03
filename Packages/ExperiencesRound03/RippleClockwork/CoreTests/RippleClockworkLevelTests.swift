// RippleClockworkLevelTests — feature R03-G02-01 T-R03G0201-003 (FR-R03G0201-001 … 003; SC-R03G0201-001, 002;
// clarifications 1, 5 and the second pass; research D2). The level ranges, ten fixed levels that round-trip byte for
// byte with pinned fingerprints, the canonical stored form (sorted keys, no whitespace, one LF) and every refusal with
// its error case and reason code, in the stated validation order; decode refusals for unreadable, newer-schema,
// wrong-hold, re-checked and non-canonical bytes.
//
// Pinning rule (tasks.md T-R03G0201-003): a pinned value "RECORD" prints the computed fingerprint and records an issue;
// the lead pins the value after two host runs agree. The fixtures are the levels the field tests judge (base, ratio,
// simple, fast) plus levels at the limits. Explicit types, plain loops, fixed values only.
import Foundation
import Testing
import VisualCoreMath
@testable import RippleClockworkCore

@Suite struct RippleClockworkLevelTests {
    typealias Level = RippleClockworkLevel
    typealias E = RippleClockworkError

    /// The pinned fingerprints of ``fixtures()``, in order (pinned 2026-12-03 after two agreeing host runs).
    static let pinnedFingerprints: [String] = [
        "254448ec40990a17e98996a8c7dedc34e4c48104105a38c5b0fca673c07da334",
        "d0030224fdde8303c89aa1cc073df33e9c789af8ef47afbd32a6e2898e164902",
        "872061809b72694aa7481f399b459916e6ac6010ad684cc2aaf8c167205c6732",
        "4cef35d86fcfab50f36f2f1f662281ee2f0d129972ec396bfad5ca72d217164d",
        "a26c926cab9ce176b6f7955316e78b697fc47678dc0d85d750f87842e887c926",
        "86ce2e8daafc1d35c34b01845bc7d13d9ec82849dc6dfb8cd2949af163fae39d",
        "89efa8a8dfcd897cc58130dec0a2cb0777686879cfa0adef2635e24bf3344493",
        "ef05961dd3bdb83b722e5c66c371907e7853f042452aa3ee61f547c8d23b8093",
        "f9df0a9ce386551a0c3d697c8f70f17b60009f5c569c752c8012db17398da3b3",
        "14e386cfb9d5916e90c78404fc4923566835fab140555a3dfa1b3c0c6e82a20d",
    ]

    // MARK: Builders

    /// A point.
    static func p(_ x: Int, _ y: Int, _ z: Int) -> GridPoint {
        GridPoint(x: x, y: y, z: z)
    }

    /// A sphere volume of `radius` at `centre`.
    static func sphere(_ centre: GridPoint, radius: Int) -> ClockVolume {
        ClockVolume(a: centre, b: centre, radius: radius)
    }

    /// The simple level's gear: a circle of 4,096 grid units in the floor plane, ratio 1, phase 0.
    static let circleGear: ClockGear = ClockGear(radius: 4_096, lift: 0, ratio: 1, phase: 0)

    /// The simple level's nodes: (0, 4,096, 0) held at 126 … 130 and (4,096, 0, 0) held at 510 … 2, radius 120.
    static let simpleNodes: [ClockNode] = [
        ClockNode(order: 0, centre: GridPoint(x: 0, y: 4_096, z: 0), radius: 120, tick: 126),
        ClockNode(order: 1, centre: GridPoint(x: 4_096, y: 0, z: 0), radius: 120, tick: 510),
    ]

    /// The simple level with any part replaced (one gear, one dial of 64 steps, the two simple nodes, no volumes).
    static func base(id: String = "rc-base", gears: [ClockGear] = [circleGear],
                     dials: [PhaseDial] = [PhaseDial(gear: 0, steps: 64, start: 0)], ratios: [RatioSelector] = [],
                     nodes: [ClockNode] = simpleNodes, volumes: [ClockVolume] = [], budget: Int = 10,
                     impossible: Bool = false) throws(RippleClockworkError) -> Level {
        try Level(id: id, gears: gears, dials: dials, ratios: ratios, nodes: nodes, volumes: volumes, budget: budget,
                  certifiedImpossible: impossible)
    }

    /// The two base gears: a circle of 4,096 (ratio 1) and a tilted gear of radius 1,024, lift 512.
    static let baseGears: [ClockGear] = [
        ClockGear(radius: 4_096, lift: 0, ratio: 1, phase: 0),
        ClockGear(radius: 1_024, lift: 512, ratio: 2, phase: 0),
    ]

    /// The base nodes (positions at the witness dial 5, ratio 3, at ticks 42, 202 and 362).
    static let baseNodes: [ClockNode] = [
        ClockNode(order: 0, centre: GridPoint(x: 2_727, y: 2_609, z: 295), radius: 120, tick: 40),
        ClockNode(order: 1, centre: GridPoint(x: -3_777, y: 3_385, z: 433), radius: 200, tick: 200),
        ClockNode(order: 2, centre: GridPoint(x: -1_268, y: -2_939, z: 504), radius: 56, tick: 360),
    ]

    /// The ratio nodes (positions at dial 5, ratio 4, at ticks 42, 202 and 362).
    static let ratioNodes: [ClockNode] = [
        ClockNode(order: 0, centre: GridPoint(x: 2_545, y: 2_119, z: 50), radius: 100, tick: 40),
        ClockNode(order: 1, centre: GridPoint(x: -3_329, y: 1_501, z: -510), radius: 120, tick: 200),
        ClockNode(order: 2, centre: GridPoint(x: -73, y: -4_048, z: -50), radius: 170, tick: 360),
    ]

    /// The base level family: the two base gears, a 32-step dial and a selector over [2, 3, 4] on gear 1.
    static func baseFamily(id: String, nodes: [ClockNode], volumes: [ClockVolume] = [],
                           budget: Int = 14) throws(RippleClockworkError) -> Level {
        try Level(id: id, gears: baseGears, dials: [PhaseDial(gear: 1, steps: 32, start: 0)],
                  ratios: [RatioSelector(gear: 1, allowed: [2, 3, 4], start: 1)], nodes: nodes, volumes: volumes,
                  budget: budget)
    }

    /// The refusal `body` throws, or nil when it succeeds.
    static func refusal(_ body: () throws(RippleClockworkError) -> Level) -> RippleClockworkError? {
        do {
            _ = try body()
            return nil
        } catch {
            return error
        }
    }

    /// The decode refusal of `text` (UTF-8), or nil when it decodes.
    static func decodeRefusal(_ text: String) -> RippleClockworkError? {
        do {
            _ = try Level.decode(Data(text.utf8))
            return nil
        } catch {
            return error
        }
    }

    /// The ten fixed levels.
    static func fixtures() throws -> [Level] {
        var levels: [Level] = []
        // 1: the base level (wins at dial 5, ratio index 1).
        levels.append(try baseFamily(id: "rc-01-base", nodes: baseNodes))
        // 2: the ratio level (wins at dial 5, ratio index 2: one shift from the start).
        levels.append(try baseFamily(id: "rc-02-ratio", nodes: ratioNodes, budget: 18))
        // 3: the simple circle with a sphere just clear of tick 0.
        levels.append(try base(id: "rc-03-simple", volumes: [sphere(p(4_160, 0, 0), radius: 61)]))
        // 4: the fast gear of ratio 8 and a thin column between ticks 20 and 21 (counterexample 2).
        let fast: ClockGear = ClockGear(radius: 32_768, lift: 0, ratio: 8, phase: 0)
        let column: ClockVolume = ClockVolume(a: p(-14_010, 29_622, -500), b: p(-14_010, 29_622, 500), radius: 300)
        levels.append(try base(id: "rc-04-fast", gears: [fast], dials: [PhaseDial(gear: 0, steps: 4, start: 0)],
                               nodes: [ClockNode(order: 0, centre: p(12_540, 30_274, 0), radius: 6_600, tick: 10)],
                               volumes: [column], budget: 3))
        // 5: dials only, listed out of gear order.
        let dialGears: [ClockGear] = [ClockGear(radius: 3_000, lift: -200, ratio: 2, phase: 100),
                                      ClockGear(radius: 1_500, lift: 700, ratio: 5, phase: 40_000)]
        levels.append(try base(id: "rc-05-dials", gears: dialGears,
                               dials: [PhaseDial(gear: 1, steps: 16, start: 3),
                                       PhaseDial(gear: 0, steps: 1_024, start: 1_023)],
                               nodes: [ClockNode(order: 0, centre: p(0, 0, 0), radius: 5_000, tick: 100)],
                               budget: 20))
        // 6: ratio selectors only; the last node's hold ends at tick 511, just before the first node's tick 0.
        let selectorGears: [ClockGear] = [ClockGear(radius: 2_000, lift: 0, ratio: 1, phase: 0),
                                          ClockGear(radius: 1_000, lift: 1_000, ratio: 3, phase: 0)]
        levels.append(try base(id: "rc-06-selectors", gears: selectorGears, dials: [],
                               ratios: [RatioSelector(gear: 0, allowed: [1, 8], start: 0),
                                        RatioSelector(gear: 1, allowed: [1, 2, 3, 4, 5, 6, 7, 8], start: 7)],
                               nodes: [ClockNode(order: 0, centre: p(100, -100, 0), radius: 900, tick: 0),
                                       ClockNode(order: 1, centre: p(0, 0, 0), radius: 3_000, tick: 507)],
                               budget: 9))
        // 7: every count at its upper limit.
        levels.append(try maximal())
        // 8: every value at its lower limit.
        levels.append(try base(id: "8", gears: [ClockGear(radius: 1, lift: -32_768, ratio: 1, phase: 0)],
                               dials: [PhaseDial(gear: 0, steps: 4, start: 3)],
                               nodes: [ClockNode(order: 0, centre: p(0, 0, 0), radius: 1, tick: 0)], budget: 1))
        // 9: coordinates, radii and gear values at their extremes.
        let far: GridPoint = p(-1_000_000, 1_000_000, -1_000_000)
        let farVolume: ClockVolume = ClockVolume(a: far, b: p(1_000_000, -1_000_000, 1_000_000), radius: 262_144)
        levels.append(try base(id: "rc-09-far", gears: [ClockGear(radius: 32_768, lift: 32_768, ratio: 8,
                                                                  phase: 65_535)],
                               nodes: [ClockNode(order: 0, centre: far, radius: 262_144, tick: 511)],
                               volumes: [farVolume], budget: 50))
        // 10: a negative fixture carrying the impossible certificate.
        levels.append(try base(id: "rc-10-impossible", impossible: true))
        return levels
    }

    /// A level with 8 gears, 8 dials, 4 ratio selectors, 12 nodes, 16 volumes and budget 50.
    static func maximal() throws(RippleClockworkError) -> Level {
        var gears: [ClockGear] = []
        for g in 0..<8 {
            let sign: Int = g % 2 == 0 ? 1 : -1
            gears.append(ClockGear(radius: 32_768, lift: sign * 32_768, ratio: g + 1, phase: g * 8_191))
        }
        var dials: [PhaseDial] = []
        let stepCounts: [Int] = [4, 8, 16, 32, 64, 128, 256, 1_024]
        for d in 0..<8 {
            dials.append(PhaseDial(gear: 7 - d, steps: stepCounts[d], start: stepCounts[d] - 1))
        }
        var selectors: [RatioSelector] = []
        for s in 0..<4 {
            selectors.append(RatioSelector(gear: s, allowed: [1, 2, 3, 4, 5, 6, 7, 8], start: 7 - s))
        }
        var nodes: [ClockNode] = []
        for n in 0..<12 {
            nodes.append(ClockNode(order: n, centre: p(n * 1_000, -n * 999, n * 80_000), radius: 1 + n * 1_000,
                                   tick: n * 40))
        }
        var volumes: [ClockVolume] = []
        for v in 0..<16 {
            volumes.append(ClockVolume(a: p(v, -v, v * 60_000), b: p(v * 3, v * 5, v * 60_000 + 7),
                                       radius: 262_144 - v))
        }
        return try Level(id: "rc-07-maximal-0123456789", gears: gears, dials: dials, ratios: selectors, nodes: nodes,
                         volumes: volumes, budget: 50)
    }

    // MARK: Ranges

    @Test func rangesAndConstants() {
        #expect(Level.schema == 1)
        #expect(Level.gridPerUnit == 1_024)
        #expect(Level.cycle == 512)
        #expect(Level.hold == 5)
        #expect(Level.maxIDLength == 64)
        #expect(Level.gearCounts == 1...8)
        #expect(Level.gearRadii == 1...32_768)
        #expect(Level.lifts == -32_768...32_768)
        #expect(Level.gearRatios == 1...8)
        #expect(Level.phases == 0...65_535)
        #expect(Level.dialCounts == 0...8)
        #expect(Level.dialSteps == 4...1_024)
        #expect(Level.selectorCounts == 0...4)
        #expect(Level.allowedCounts == 2...8)
        #expect(Level.nodeCounts == 1...12)
        #expect(Level.ticks == 0...511)
        #expect(Level.volumeCounts == 0...16)
        #expect(Level.radii == 1...262_144)
        #expect(Level.coordinateRange == -1_000_000...1_000_000)
        #expect(Level.budgets == 1...50)
        #expect(128 * 8 <= 1_024, "the fastest gear stays inside the kernel's frequency range")
        #expect(8 * 32_768 == Level.radii.upperBound, "positions stay within ±262,144")
    }

    @Test func startSettingsAreTheControlStarts() throws {
        let levels: [Level] = try Self.fixtures()
        #expect(levels[0].startSettings == ClockSettings(dialSteps: [0], ratioIndices: [1]))
        #expect(levels[4].startSettings == ClockSettings(dialSteps: [3, 1_023], ratioIndices: []))
        #expect(levels[5].startSettings == ClockSettings(dialSteps: [], ratioIndices: [0, 7]))
        #expect(levels[6].startSettings == ClockSettings(dialSteps: [3, 7, 15, 31, 63, 127, 255, 1_023],
                                                         ratioIndices: [7, 6, 5, 4]))
    }

    // MARK: Round trips and fingerprints

    @Test func tenLevelsRoundTripByteForByte() throws {
        let levels: [Level] = try Self.fixtures()
        #expect(levels.count == 10)
        var seen: Set<String> = []
        for index in 0..<levels.count {
            let level: Level = levels[index]
            let bytes: Data = level.encoded()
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
            #expect(decoded.encoded() == bytes, "\(level.id) re-encodes byte for byte")
            #expect(decoded.fingerprint == level.fingerprint)
            #expect(level.fingerprint == StableHash.sha256Hex(Array(bytes)))
            #expect(level.fingerprint.count == 64)
            seen.insert(level.fingerprint)
            let pinned: String = Self.pinnedFingerprints[index]
            if pinned == "RECORD" {
                print("RippleClockworkLevelTests pin \(index) \(level.id): \(level.fingerprint)")
                Issue.record("fingerprint of \(level.id) not pinned yet: \(level.fingerprint)")
            } else {
                #expect(level.fingerprint == pinned, "pinned fingerprint of \(level.id)")
            }
        }
        #expect(seen.count == 10, "ten distinct fingerprints")
    }

    @Test func storedFormIsSortedCompactJSON() throws {
        let level: Level = try Self.base(id: "rc-form", ratios: [RatioSelector(gear: 0, allowed: [1, 2], start: 1)],
                                         volumes: [Self.sphere(Self.p(4_160, 0, 0), radius: 61)])
        let text: String = String(decoding: level.encoded(), as: UTF8.self)
        let expected: String = "{\"budget\":10,\"certifiedImpossible\":false,"
            + "\"dials\":[{\"gear\":0,\"start\":0,\"steps\":64}],"
            + "\"gears\":[{\"lift\":0,\"phase\":0,\"radius\":4096,\"ratio\":1}],"
            + "\"hold\":5,\"id\":\"rc-form\","
            + "\"nodes\":[{\"centre\":{\"x\":0,\"y\":4096,\"z\":0},\"order\":0,\"radius\":120,\"tick\":126},"
            + "{\"centre\":{\"x\":4096,\"y\":0,\"z\":0},\"order\":1,\"radius\":120,\"tick\":510}],"
            + "\"ratios\":[{\"allowed\":[1,2],\"gear\":0,\"start\":1}],"
            + "\"schema\":1,"
            + "\"volumes\":[{\"a\":{\"x\":4160,\"y\":0,\"z\":0},\"b\":{\"x\":4160,\"y\":0,\"z\":0},\"radius\":61}]}\n"
        #expect(text == expected)
    }

    // MARK: Refusals

    /// One refusal case: a label, the expected error, its reason code and the build that must throw it.
    struct Refusal {
        let label: String
        let expected: RippleClockworkError
        let code: String
        let build: () throws(RippleClockworkError) -> Level
    }

    /// Gear, dial and ratio-selector refusals.
    static func controlRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        let gear: ClockGear = circleGear
        cases.append(Refusal(label: "id not a slug", expected: E.id("RC_01"), code: "r3-g02.id",
                             build: { () throws(E) -> Level in try base(id: "RC_01") }))
        cases.append(Refusal(label: "empty id", expected: E.id(""), code: "r3-g02.id",
                             build: { () throws(E) -> Level in try base(id: "") }))
        let long: String = String(repeating: "a", count: 65)
        cases.append(Refusal(label: "id of 65", expected: E.id(long), code: "r3-g02.id",
                             build: { () throws(E) -> Level in try base(id: long) }))
        cases.append(Refusal(label: "0 gears", expected: E.gear(index: 0, reason: "count"), code: "r3-g02.gear",
                             build: { () throws(E) -> Level in try base(gears: []) }))
        var nine: [ClockGear] = []
        for _ in 0..<9 { nine.append(gear) }
        cases.append(Refusal(label: "9 gears", expected: E.gear(index: 9, reason: "count"), code: "r3-g02.gear",
                             build: { () throws(E) -> Level in try base(gears: nine) }))
        let flat: ClockGear = ClockGear(radius: 0, lift: 0, ratio: 1, phase: 0)
        cases.append(Refusal(label: "radius 0", expected: E.gear(index: 1, reason: "radius"), code: "r3-g02.gear",
                             build: { () throws(E) -> Level in try base(gears: [gear, flat]) }))
        let wide: ClockGear = ClockGear(radius: 32_769, lift: 0, ratio: 1, phase: 0)
        cases.append(Refusal(label: "radius 32769", expected: E.gear(index: 0, reason: "radius"), code: "r3-g02.gear",
                             build: { () throws(E) -> Level in try base(gears: [wide]) }))
        let tall: ClockGear = ClockGear(radius: 1, lift: 32_769, ratio: 1, phase: 0)
        cases.append(Refusal(label: "lift 32769", expected: E.gear(index: 0, reason: "lift"), code: "r3-g02.gear",
                             build: { () throws(E) -> Level in try base(gears: [tall]) }))
        let still: ClockGear = ClockGear(radius: 1, lift: 0, ratio: 0, phase: 0)
        cases.append(Refusal(label: "ratio 0", expected: E.gear(index: 0, reason: "ratio"), code: "r3-g02.gear",
                             build: { () throws(E) -> Level in try base(gears: [still]) }))
        let racing: ClockGear = ClockGear(radius: 1, lift: 0, ratio: 9, phase: 0)
        cases.append(Refusal(label: "ratio 9", expected: E.gear(index: 0, reason: "ratio"), code: "r3-g02.gear",
                             build: { () throws(E) -> Level in try base(gears: [racing]) }))
        let turned: ClockGear = ClockGear(radius: 1, lift: 0, ratio: 1, phase: 65_536)
        cases.append(Refusal(label: "phase 65536", expected: E.gear(index: 0, reason: "phase"), code: "r3-g02.gear",
                             build: { () throws(E) -> Level in try base(gears: [turned]) }))
        cases.append(Refusal(label: "dial on a missing gear", expected: E.dial(index: 0, reason: "gear"),
                             code: "r3-g02.dial",
                             build: { () throws(E) -> Level in
                                 try base(dials: [PhaseDial(gear: 1, steps: 64, start: 0)])
                             }))
        let twoDials: [PhaseDial] = [PhaseDial(gear: 0, steps: 64, start: 0), PhaseDial(gear: 0, steps: 32, start: 0)]
        cases.append(Refusal(label: "two dials on one gear", expected: E.dial(index: 1, reason: "duplicate"),
                             code: "r3-g02.dial", build: { () throws(E) -> Level in try base(dials: twoDials) }))
        var nineDials: [PhaseDial] = []
        for _ in 0..<9 { nineDials.append(PhaseDial(gear: 0, steps: 4, start: 0)) }
        cases.append(Refusal(label: "9 dials", expected: E.dial(index: 9, reason: "count"), code: "r3-g02.dial",
                             build: { () throws(E) -> Level in try base(dials: nineDials) }))
        for steps in [3, 12, 2, 2_048] {
            cases.append(Refusal(label: "steps \(steps)", expected: E.dial(index: 0, reason: "steps"),
                                 code: "r3-g02.dial",
                                 build: { () throws(E) -> Level in
                                     try base(dials: [PhaseDial(gear: 0, steps: steps, start: 0)])
                                 }))
        }
        cases.append(Refusal(label: "start equal to steps", expected: E.dial(index: 0, reason: "start"),
                             code: "r3-g02.dial",
                             build: { () throws(E) -> Level in
                                 try base(dials: [PhaseDial(gear: 0, steps: 64, start: 64)])
                             }))
        cases.append(Refusal(label: "start -1", expected: E.dial(index: 0, reason: "start"), code: "r3-g02.dial",
                             build: { () throws(E) -> Level in
                                 try base(dials: [PhaseDial(gear: 0, steps: 64, start: -1)])
                             }))
        let lists: [(label: String, allowed: [Int], reason: String)] = [
            ("unsorted ratio list", [3, 2], "allowed-order"), ("repeated ratio", [2, 2, 3], "allowed-order"),
            ("single-entry ratio list", [2], "allowed-count"), ("ratio 9 allowed", [1, 9], "allowed-range"),
            ("ratio 0 allowed", [0, 1], "allowed-range"),
            ("nine allowed ratios", [1, 2, 3, 4, 5, 6, 7, 8, 8], "allowed-count"),
        ]
        for list in lists {
            cases.append(Refusal(label: list.label, expected: E.ratio(index: 0, reason: list.reason),
                                 code: "r3-g02.ratio",
                                 build: { () throws(E) -> Level in
                                     try base(ratios: [RatioSelector(gear: 0, allowed: list.allowed, start: 0)])
                                 }))
        }
        cases.append(Refusal(label: "ratio start past the list", expected: E.ratio(index: 0, reason: "start"),
                             code: "r3-g02.ratio",
                             build: { () throws(E) -> Level in
                                 try base(ratios: [RatioSelector(gear: 0, allowed: [1, 2, 3], start: 3)])
                             }))
        cases.append(Refusal(label: "selector on a missing gear", expected: E.ratio(index: 0, reason: "gear"),
                             code: "r3-g02.ratio",
                             build: { () throws(E) -> Level in
                                 try base(ratios: [RatioSelector(gear: 2, allowed: [1, 2], start: 0)])
                             }))
        let twoSelectors: [RatioSelector] = [RatioSelector(gear: 0, allowed: [1, 2], start: 0),
                                             RatioSelector(gear: 0, allowed: [3, 4], start: 0)]
        cases.append(Refusal(label: "two selectors on one gear", expected: E.ratio(index: 1, reason: "duplicate"),
                             code: "r3-g02.ratio", build: { () throws(E) -> Level in try base(ratios: twoSelectors) }))
        var fiveSelectors: [RatioSelector] = []
        for g in 0..<5 { fiveSelectors.append(RatioSelector(gear: g, allowed: [1, 2], start: 0)) }
        let fiveGears: [ClockGear] = [gear, gear, gear, gear, gear]
        cases.append(Refusal(label: "5 selectors", expected: E.ratio(index: 5, reason: "count"), code: "r3-g02.ratio",
                             build: { () throws(E) -> Level in try base(gears: fiveGears, ratios: fiveSelectors) }))
        cases.append(Refusal(label: "no control at all", expected: E.controls, code: "r3-g02.controls",
                             build: { () throws(E) -> Level in try base(dials: [], ratios: []) }))
        return cases
    }

    /// Node, volume, budget and order-of-validation refusals.
    static func nodeRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        let origin: GridPoint = p(0, 0, 0)
        func node(_ order: Int, tick: Int, radius: Int = 5,
                  centre: GridPoint = GridPoint(x: 0, y: 0, z: 0)) -> ClockNode {
            ClockNode(order: order, centre: centre, radius: radius, tick: tick)
        }
        cases.append(Refusal(label: "0 nodes", expected: E.node(index: 0, reason: "count"), code: "r3-g02.node",
                             build: { () throws(E) -> Level in try base(nodes: []) }))
        var thirteen: [ClockNode] = []
        for n in 0..<13 { thirteen.append(node(n, tick: n * 10)) }
        cases.append(Refusal(label: "13 nodes", expected: E.node(index: 13, reason: "count"), code: "r3-g02.node",
                             build: { () throws(E) -> Level in try base(nodes: thirteen) }))
        cases.append(Refusal(label: "node order gap", expected: E.node(index: 1, reason: "order"), code: "r3-g02.node",
                             build: { () throws(E) -> Level in try base(nodes: [node(0, tick: 0), node(2, tick: 9)]) }))
        cases.append(Refusal(label: "node order repeated", expected: E.node(index: 1, reason: "order"),
                             code: "r3-g02.node",
                             build: { () throws(E) -> Level in try base(nodes: [node(0, tick: 0), node(0, tick: 9)]) }))
        cases.append(Refusal(label: "node ticks not increasing", expected: E.node(index: 1, reason: "tick-order"),
                             code: "r3-g02.node",
                             build: { () throws(E) -> Level in
                                 try base(nodes: [node(0, tick: 100), node(1, tick: 50)])
                             }))
        cases.append(Refusal(label: "equal node ticks", expected: E.node(index: 1, reason: "tick-order"),
                             code: "r3-g02.node",
                             build: { () throws(E) -> Level in
                                 try base(nodes: [node(0, tick: 100), node(1, tick: 100)])
                             }))
        cases.append(Refusal(label: "overlapping hold windows", expected: E.node(index: 1, reason: "overlap"),
                             code: "r3-g02.node",
                             build: { () throws(E) -> Level in
                                 try base(nodes: [node(0, tick: 100), node(1, tick: 104)])
                             }))
        cases.append(Refusal(label: "hold windows overlap across the cycle end (2 and 510)",
                             expected: E.node(index: 1, reason: "overlap"), code: "r3-g02.node",
                             build: { () throws(E) -> Level in
                                 try base(nodes: [node(0, tick: 2), node(1, tick: 510)])
                             }))
        cases.append(Refusal(label: "node radius 0", expected: E.node(index: 0, reason: "radius"), code: "r3-g02.node",
                             build: { () throws(E) -> Level in try base(nodes: [node(0, tick: 0, radius: 0)]) }))
        cases.append(Refusal(label: "node radius 262145", expected: E.node(index: 0, reason: "radius"),
                             code: "r3-g02.node",
                             build: { () throws(E) -> Level in
                                 try base(nodes: [node(0, tick: 0, radius: 262_145)])
                             }))
        cases.append(Refusal(label: "node tick 512", expected: E.node(index: 0, reason: "tick"), code: "r3-g02.node",
                             build: { () throws(E) -> Level in try base(nodes: [node(0, tick: 512)]) }))
        cases.append(Refusal(label: "node tick -1", expected: E.node(index: 0, reason: "tick"), code: "r3-g02.node",
                             build: { () throws(E) -> Level in try base(nodes: [node(0, tick: -1)]) }))
        let beyond: GridPoint = p(0, 1_000_001, 0)
        cases.append(Refusal(label: "node centre beyond 1,000,000", expected: E.node(index: 0, reason: "centre"),
                             code: "r3-g02.node",
                             build: { () throws(E) -> Level in try base(nodes: [node(0, tick: 0, centre: beyond)]) }))
        cases.append(Refusal(label: "volume radius 262145", expected: E.volume(index: 0, reason: "radius"),
                             code: "r3-g02.volume",
                             build: { () throws(E) -> Level in
                                 try base(volumes: [sphere(origin, radius: 262_145)])
                             }))
        cases.append(Refusal(label: "volume radius 0", expected: E.volume(index: 0, reason: "radius"),
                             code: "r3-g02.volume",
                             build: { () throws(E) -> Level in try base(volumes: [sphere(origin, radius: 0)]) }))
        cases.append(Refusal(label: "volume end a beyond", expected: E.volume(index: 0, reason: "a"),
                             code: "r3-g02.volume",
                             build: { () throws(E) -> Level in
                                 try base(volumes: [ClockVolume(a: p(-1_000_001, 0, 0), b: origin, radius: 5)])
                             }))
        cases.append(Refusal(label: "volume end b beyond", expected: E.volume(index: 1, reason: "b"),
                             code: "r3-g02.volume",
                             build: { () throws(E) -> Level in
                                 try base(volumes: [sphere(origin, radius: 5),
                                                    ClockVolume(a: origin, b: beyond, radius: 5)])
                             }))
        var seventeen: [ClockVolume] = []
        for v in 0..<17 { seventeen.append(sphere(p(v, 0, 0), radius: 1)) }
        cases.append(Refusal(label: "17 volumes", expected: E.volume(index: 17, reason: "count"),
                             code: "r3-g02.volume", build: { () throws(E) -> Level in try base(volumes: seventeen) }))
        cases.append(Refusal(label: "budget 0", expected: E.budget(0), code: "r3-g02.budget",
                             build: { () throws(E) -> Level in try base(budget: 0) }))
        cases.append(Refusal(label: "budget 51", expected: E.budget(51), code: "r3-g02.budget",
                             build: { () throws(E) -> Level in try base(budget: 51) }))
        cases.append(Refusal(label: "id before budget", expected: E.id(""), code: "r3-g02.id",
                             build: { () throws(E) -> Level in try base(id: "", budget: 0) }))
        cases.append(Refusal(label: "gears before dials", expected: E.gear(index: 0, reason: "count"),
                             code: "r3-g02.gear",
                             build: { () throws(E) -> Level in
                                 try base(gears: [], dials: [PhaseDial(gear: 5, steps: 3, start: 0)])
                             }))
        cases.append(Refusal(label: "controls before nodes", expected: E.controls, code: "r3-g02.controls",
                             build: { () throws(E) -> Level in try base(dials: [], nodes: []) }))
        cases.append(Refusal(label: "nodes before volumes", expected: E.node(index: 0, reason: "count"),
                             code: "r3-g02.node",
                             build: { () throws(E) -> Level in
                                 try base(nodes: [], volumes: [sphere(origin, radius: 0)])
                             }))
        return cases
    }

    @Test func everyRefusalNamesItsField() {
        let cases: [Refusal] = Self.controlRefusals() + Self.nodeRefusals()
        #expect(cases.count >= 12)
        for refusalCase in cases {
            let error: RippleClockworkError? = Self.refusal(refusalCase.build)
            #expect(error == refusalCase.expected, "\(refusalCase.label)")
            #expect(error?.reasonCode == refusalCase.code, "\(refusalCase.label) reason code")
        }
    }

    @Test func holdWindowsMayTouchButNotOverlap() throws {
        let origin: GridPoint = Self.p(0, 0, 0)
        let apart: [ClockNode] = [ClockNode(order: 0, centre: origin, radius: 5, tick: 100),
                                  ClockNode(order: 1, centre: origin, radius: 5, tick: 105)]
        #expect(Self.refusal { () throws(E) -> Level in try Self.base(nodes: apart) } == nil, "ticks 100 and 105")
        let wrap: [ClockNode] = [ClockNode(order: 0, centre: origin, radius: 5, tick: 3),
                                 ClockNode(order: 1, centre: origin, radius: 5, tick: 510)]
        #expect(Self.refusal { () throws(E) -> Level in try Self.base(nodes: wrap) } == nil, "ticks 510 … 2 and 3")
        let alone: [ClockNode] = [ClockNode(order: 0, centre: origin, radius: 5, tick: 510)]
        #expect(Self.refusal { () throws(E) -> Level in try Self.base(nodes: alone) } == nil, "one wrapping node")
    }

    @Test func reasonCodesAreStable() {
        let errors: [E] = [.schema(2), .id("x"), .gear(index: 0, reason: "ratio"), .dial(index: 0, reason: "steps"),
                           .ratio(index: 0, reason: "start"), .controls, .node(index: 0, reason: "tick"),
                           .volume(index: 0, reason: "a"), .budget(0), .hold(6), .encoding("noncanonical")]
        let codes: [String] = ["r3-g02.schema", "r3-g02.id", "r3-g02.gear", "r3-g02.dial", "r3-g02.ratio",
                               "r3-g02.controls", "r3-g02.node", "r3-g02.volume", "r3-g02.budget", "r3-g02.hold",
                               "r3-g02.encoding"]
        for index in 0..<errors.count {
            #expect(errors[index].reasonCode == codes[index])
        }
    }

    @Test func decodeRefusesBadBytes() throws {
        let level: Level = try Self.base(id: "rc-decode")
        let text: String = String(decoding: level.encoded(), as: UTF8.self)
        #expect(Self.decodeRefusal(text) == nil, "the canonical form decodes")
        #expect(Self.decodeRefusal("not json") == .encoding("unreadable"))
        #expect(Self.decodeRefusal("") == .encoding("unreadable"))
        let newer: String = text.replacingOccurrences(of: "\"schema\":1", with: "\"schema\":2")
        #expect(Self.decodeRefusal(newer) == .schema(2))
        #expect(Self.decodeRefusal(newer)?.reasonCode == "r3-g02.schema")
        let older: String = text.replacingOccurrences(of: "\"schema\":1", with: "\"schema\":0")
        #expect(Self.decodeRefusal(older) == .schema(0))
        let noBudget: String = text.replacingOccurrences(of: "\"budget\":10,", with: "")
        #expect(Self.decodeRefusal(noBudget) == .encoding("unreadable"))
        let hold: String = text.replacingOccurrences(of: "\"hold\":5", with: "\"hold\":6")
        #expect(Self.decodeRefusal(hold) == .hold(6))
        #expect(Self.decodeRefusal(hold)?.reasonCode == "r3-g02.hold")
        let broke: String = text.replacingOccurrences(of: "\"budget\":10", with: "\"budget\":51")
        #expect(Self.decodeRefusal(broke) == .budget(51), "decoding re-checks the rules")
        let brokeAndHold: String = broke.replacingOccurrences(of: "\"hold\":5", with: "\"hold\":6")
        #expect(Self.decodeRefusal(brokeAndHold) == .budget(51), "the budget is checked before the hold")
        let late: String = text.replacingOccurrences(of: "\"tick\":126", with: "\"tick\":512")
        #expect(Self.decodeRefusal(late) == .node(index: 0, reason: "tick"))
        let spaced: String = text.replacingOccurrences(of: "\"budget\":10", with: "\"budget\": 10")
        #expect(Self.decodeRefusal(spaced) == .encoding("noncanonical"))
        let noLineFeed: String = String(text.dropLast())
        #expect(Self.decodeRefusal(noLineFeed) == .encoding("noncanonical"))
        let crlf: String = String(text.dropLast()) + "\r\n"
        #expect(Self.decodeRefusal(crlf) == .encoding("noncanonical"))
        let mistyped: String = text.replacingOccurrences(of: "\"budget\":10", with: "\"budget\":\"10\"")
        #expect(Self.decodeRefusal(mistyped) == .encoding("unreadable"))
        let huge: String = text.replacingOccurrences(of: "\"budget\":10", with: "\"budget\":99999999999999999999")
        #expect(Self.decodeRefusal(huge) == .encoding("unreadable"), "a value beyond Int")
    }

    @Test func aFailureNeverChangesALevel() throws {
        let level: Level = try Self.base(id: "rc-stable")
        let before: String = level.fingerprint
        let bytes: Data = level.encoded()
        _ = Self.refusal { () throws(E) -> Level in try Self.base(id: "rc-stable", budget: 0) }
        _ = Self.decodeRefusal("not json")
        #expect(level.fingerprint == before)
        #expect(level.encoded() == bytes)
    }
}
