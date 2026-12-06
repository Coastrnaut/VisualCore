// BesselFountainLevelTests — feature R03-G07-01 T-R03G0701-006 (FR-R03G0701-001 … 003, 005; SC-R03G0701-001, 002;
// analysis A1). The level ranges, ten fixed levels (R 8, 12 and 16; 1 … 4 slots of every kind; L 1 … 3; pumps 1 … 12;
// 1 … 5 crowns; 0 … 3 lids) that round-trip byte for byte with pinned fingerprints, the canonical stored form (sorted
// keys, no whitespace, one LF), every refusal of spec §Impossible states with its reason code in the validation order
// of plan §Fail-closed, the accepted edges (a rim crown holding 0, a rim lid above 0, R + 1 crowns, equal lids,
// 390,625 settings) and the decode refusals for unreadable, newer-schema, unknown-kind, out-of-table and
// non-canonical bytes.
//
// Fixtures: r03-g07-fx-small is the certified fixture of the spec; bf-02-lid, bf-03-pump and bf-04-greedy are the
// spec's counterexamples 1, 2 and 3 (bf-03-pump carries `certifiedImpossible`). Each fixture was checked before the
// run with an independent model of the rules (every setting within the pump enumerated): valid, the start not risen,
// and the reachable and rising setting counts noted in ``reachableCounts`` and ``risingCounts``.
//
// Pinning rule (tasks.md T-R03G0701-006): a pinned value "RECORD" prints the computed fingerprint and records an issue;
// the lead pins the value after two host runs agree. The fixtures below are shared with the basin tests. Explicit
// types, plain loops, fixed values.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import BesselFountainCore

@Suite struct BesselFountainLevelTests {
    typealias Level = BesselFountainLevel
    typealias E = BesselFountainError

    // MARK: Pinned values (RECORD: the lead fills these in after two agreeing host runs)

    /// The pinned fingerprints of ``fixtures()``, in order. "RECORD" until the lead pins the values printed by two
    /// agreeing host runs; the test records an issue while a value is "RECORD".
    static let pinnedFingerprints: [String] = [
        "df0088bde548e9b7d4fc9f313b13389d12d135d346ffe3d7e238f2403edb17cc", // r03-g07-fx-small
        "da2360ddb3e7068a9d0ccdbf4748f0593b8ca2d201ec72e2b46a3cae6e6ffaad", // bf-02-lid
        "6d3838b71a023fd334d8461a898fc8f795c10d76a354641050abb130f26e6b54", // bf-03-pump
        "4d0fde27d6826b1c4b2a59a69a5e83884102d006a106633b888614ee865e1234", // bf-04-greedy
        "b8d8a83639c73b99bcd42fcf7425a2a191cfc860de0f7e9b8225f64733bc192c", // bf-05-single
        "6f5db8016e83702bf4af9e7b5ffe01f83663a1c6fc349cd93bf0d7be246310b6", // bf-06-fixed-jet
        "a2512a76dcc78c3f6cd9e5a18a6317230fd047078481a0dbcca84ef9c58fe4f3", // bf-07-four
        "2dbcd3d00f0d4021b0023d150918388c81db592dc68af819b5b8be3887e7417f", // bf-08-sixteen
        "e8f56541c38391874c841c7819e54a37543e4313fef91c37c3fb9a0d1b1fad6e", // bf-09-twelve
        "fe0e7d063cdbe3508278139990735f36e0e2ce01a355cdba534be86bda6044ba", // bf-10-rim
    ]

    // MARK: Building blocks

    /// A slot of `kind` with the allowed `modes`, starting at `mode` and `level`.
    static func slot(_ kind: SlotKind, _ modes: [Int], _ mode: Int, _ level: Int) -> FountainSlot {
        FountainSlot(kind: kind, modes: modes, mode: mode, level: level)
    }

    /// The crown over `ring` passing `low` … `high`.
    static func crown(_ ring: Int, _ low: Int, _ high: Int) -> FountainCrown {
        FountainCrown(ring: ring, low: low, high: high)
    }

    /// The lid over rings `first` … `last` at `ceiling`.
    static func lid(_ first: Int, _ last: Int, _ ceiling: Int) -> FountainLid {
        FountainLid(first: first, last: last, ceiling: ceiling)
    }

    // MARK: The ten fixed levels

    /// r03-g07-fx-small (the certified fixture of the spec): R 8, L 2, pump 3, budget 6; slot 0 full over modes
    /// 1, 2, 3 (start mode 1, level 0), slot 1 amplitude mode 2 (level 0); crowns (0, −128 … 128), (3, −640 … −384),
    /// (6, 512 … 768); lid (1 … 2, ceiling 256). Of its 63 settings within the pump only slot 0 at mode 3 level +1 with
    /// slot 1 at level −1 rises.
    static func fxSmall() throws(E) -> Level {
        try Level(id: "r03-g07-fx-small", rings: 8, limit: 2, pump: 3,
                  slots: [slot(.full, [1, 2, 3], 1, 0), slot(.amplitude, [2], 2, 0)],
                  crowns: [crown(0, -128, 128), crown(3, -640, -384), crown(6, 512, 768)], lids: [lid(1, 2, 256)],
                  budget: 6)
    }

    /// bf-02-lid (counterexample 1): R 8, L 2, pump 2; one full slot over modes 1, 2; crown (0, 896 … 1,152); lid
    /// (2 … 3, ceiling 640). Of 10 settings only mode 2 at level +1 rises.
    static func lidded() throws(E) -> Level {
        try Level(id: "bf-02-lid", rings: 8, limit: 2, pump: 2, slots: [slot(.full, [1, 2], 1, 0)],
                  crowns: [crown(0, 896, 1_152)], lids: [lid(2, 3, 640)], budget: 4)
    }

    /// bf-03-pump (counterexample 2): R 8, L 2, pump 2; amplitude slots of modes 1 and 3; crowns (0, 1,920 … 2,176)
    /// and (4, −128 … 128). None of its 13 settings rises, so it carries `certifiedImpossible`.
    static func pumped() throws(E) -> Level {
        try Level(id: "bf-03-pump", rings: 8, limit: 2, pump: 2,
                  slots: [slot(.amplitude, [1], 1, 0), slot(.amplitude, [3], 3, 0)],
                  crowns: [crown(0, 1_920, 2_176), crown(4, -128, 128)], lids: [], budget: 8,
                  certifiedImpossible: true)
    }

    /// bf-04-greedy (counterexample 3): R 12, L 3, pump 3; slot 0 full over modes 2, 3, 4, slot 1 amplitude mode 1;
    /// crowns (0, 2,944 … 3,200) and (6, −128 … 128). Of 75 settings only slot 0 at mode 3 level +2 with slot 1 at
    /// level +1 rises.
    static func greedy() throws(E) -> Level {
        try Level(id: "bf-04-greedy", rings: 12, limit: 3, pump: 3,
                  slots: [slot(.full, [2, 3, 4], 2, 0), slot(.amplitude, [1], 1, 0)],
                  crowns: [crown(0, 2_944, 3_200), crown(6, -128, 128)], lids: [], budget: 10)
    }

    /// bf-05-single: R 16, L 1, pump 1, budget 1; one amplitude slot of mode 1; one crown (0, 1,000 … 1,100); no lid.
    /// Of 3 settings only level +1 rises.
    static func single() throws(E) -> Level {
        try Level(id: "bf-05-single", rings: 16, limit: 1, pump: 1, slots: [slot(.amplitude, [1], 1, 0)],
                  crowns: [crown(0, 1_000, 1_100)], lids: [], budget: 1)
    }

    /// bf-06-fixed-jet: R 8, L 3, pump 12; a fixed slot of mode 1 at level +2 (2,048 at the jet), an amplitude slot of
    /// mode 4 and a full slot over modes 2, 5 (start 5); crowns (0, 1,900 … 2,200), (4, 1,600 … 1,750), (8, 0 … 0);
    /// lid (2 … 3, ceiling 1,200). Of 98 settings only (1, +2), (4, +1), (2, −1) rises.
    static func fixedJet() throws(E) -> Level {
        try Level(id: "bf-06-fixed-jet", rings: 8, limit: 3, pump: 12,
                  slots: [slot(.fixed, [1], 1, 2), slot(.amplitude, [4], 4, 0), slot(.full, [2, 5], 5, 0)],
                  crowns: [crown(0, 1_900, 2_200), crown(4, 1_600, 1_750), crown(8, 0, 0)],
                  lids: [lid(2, 3, 1_200)], budget: 12)
    }

    /// bf-07-four: R 12, L 2, pump 8; a fixed slot of mode 3 at level −1, an amplitude slot of mode 1 (start +1) and
    /// full slots over modes 2, 4 and 1, 3, 5 (start mode 5 at +1); five crowns and three lids. Of 750 settings only
    /// (3, −1), (1, +2), (4, +1), (3, +1) rises.
    static func four() throws(E) -> Level {
        try Level(id: "bf-07-four", rings: 12, limit: 2, pump: 8,
                  slots: [slot(.fixed, [3], 3, -1), slot(.amplitude, [1], 1, 1), slot(.full, [2, 4], 2, 0),
                          slot(.full, [1, 3, 5], 5, 1)],
                  crowns: [crown(0, 3_000, 3_100), crown(2, 2_100, 2_300), crown(5, 1_300, 1_400),
                           crown(8, 1_100, 1_200), crown(11, 0, 50)],
                  lids: [lid(1, 1, 2_900), lid(3, 4, 1_700), lid(9, 12, 700)], budget: 20)
    }

    /// bf-08-sixteen: R 16, L 3, pump 12; an amplitude slot of mode 2, a full slot over modes 1 … 5 (start mode 3 at
    /// +1) and a fixed slot of mode 5 at −2; four crowns (one on the rim holding 0) and two lids (one over the rim at
    /// 700). Of 245 settings only (2, −1), (4, +2), (5, −2) rises.
    static func sixteen() throws(E) -> Level {
        try Level(id: "bf-08-sixteen", rings: 16, limit: 3, pump: 12,
                  slots: [slot(.amplitude, [2], 2, 0), slot(.full, [1, 2, 3, 4, 5], 3, 1), slot(.fixed, [5], 5, -2)],
                  crowns: [crown(0, -1_100, -900), crown(6, -1_000, -850), crown(10, 1_200, 1_400),
                           crown(16, -50, 50)],
                  lids: [lid(3, 5, 0), lid(14, 16, 700)], budget: 30)
    }

    /// bf-09-twelve: R 12, L 1, pump 4; full slots over modes 1, 2 and 3, 4, 5 and an amplitude slot of mode 2 at +1;
    /// crowns (0, 2,000 … 2,100) and (7, −300 … 0); lid (2 … 3, ceiling 1,800). 3 of 162 settings rise.
    static func twelve() throws(E) -> Level {
        try Level(id: "bf-09-twelve", rings: 12, limit: 1, pump: 4,
                  slots: [slot(.full, [1, 2], 2, 0), slot(.full, [3, 4, 5], 4, 0), slot(.amplitude, [2], 2, 1)],
                  crowns: [crown(0, 2_000, 2_100), crown(7, -300, 0)], lids: [lid(2, 3, 1_800)], budget: 9)
    }

    /// bf-10-rim: R 16, L 2, pump 6; four adjustable slots (two amplitude, two full); crowns (4, −600 … −100),
    /// (8, 100 … 700) and a rim crown (16, −10 … 10); lids over the jet (0 … 0, ceiling 4,097) and over the rim
    /// (16 … 16, ceiling 5). 107 of 2,180 settings rise.
    static func rim() throws(E) -> Level {
        try Level(id: "bf-10-rim", rings: 16, limit: 2, pump: 6,
                  slots: [slot(.amplitude, [3], 3, 0), slot(.full, [1, 4], 1, 2), slot(.amplitude, [5], 5, 0),
                          slot(.full, [2, 3], 2, 0)],
                  crowns: [crown(4, -600, -100), crown(8, 100, 700), crown(16, -10, 10)],
                  lids: [lid(0, 0, 4_097), lid(16, 16, 5)], budget: 40)
    }

    /// The ten fixed levels, in pin order.
    static func fixtures() throws(E) -> [Level] {
        try [fxSmall(), lidded(), pumped(), greedy(), single(), fixedJet(), four(), sixteen(), twelve(), rim()]
    }

    /// The number of settings reachable from the start of each of ``fixtures()`` (every setting within the pump), in
    /// fixture order, from the independent model.
    static let reachableCounts: [Int] = [63, 10, 13, 75, 3, 98, 750, 245, 162, 2_180]

    /// The number of rising settings among them, in fixture order, from the independent model.
    static let risingCounts: [Int] = [1, 1, 0, 1, 1, 1, 1, 1, 3, 107]

    /// The ring of the first unmet crown at each fixture's start, in fixture order, from the independent model.
    static let startCrownRings: [Int] = [3, 0, 0, 0, 0, 4, 0, 6, 0, 4]

    // MARK: Refusal helpers

    /// The slots of r03-g07-fx-small.
    static let baseSlots: [FountainSlot] = [slot(.full, [1, 2, 3], 1, 0), slot(.amplitude, [2], 2, 0)]

    /// The crowns of r03-g07-fx-small.
    static let baseCrowns: [FountainCrown] = [crown(0, -128, 128), crown(3, -640, -384), crown(6, 512, 768)]

    /// The lids of r03-g07-fx-small.
    static let baseLids: [FountainLid] = [lid(1, 2, 256)]

    /// Four full slots over every mode, each at mode 1 level 0.
    static let fourFull: [FountainSlot] = [
        slot(.full, [1, 2, 3, 4, 5], 1, 0), slot(.full, [1, 2, 3, 4, 5], 1, 0), slot(.full, [1, 2, 3, 4, 5], 1, 0),
        slot(.full, [1, 2, 3, 4, 5], 1, 0),
    ]

    /// The r03-g07-fx-small level with the given arguments replaced.
    static func base(id: String = "bf-base", rings: Int = 8, limit: Int = 2, pump: Int = 3,
                     slots: [FountainSlot]? = nil, crowns: [FountainCrown]? = nil, lids: [FountainLid]? = nil,
                     budget: Int = 6, hold: Int = 6, schema: Int = 1) throws(E) -> Level {
        try Level(id: id, rings: rings, limit: limit, pump: pump, slots: slots ?? baseSlots,
                  crowns: crowns ?? baseCrowns, lids: lids ?? baseLids, budget: budget, hold: hold, schema: schema)
    }

    /// The base slots with slot `index` replaced by `value`.
    static func replacing(_ index: Int, with value: FountainSlot) -> [FountainSlot] {
        var slots: [FountainSlot] = baseSlots
        slots[index] = value
        return slots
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

    /// A refusal case that replaces the base slots.
    static func slotCase(_ label: String, _ slots: [FountainSlot], _ expected: E) -> Refusal {
        Refusal(label: label, expected: expected, build: { () throws(E) -> Level in try Self.base(slots: slots) })
    }

    /// A refusal case that replaces the base crowns.
    static func crownCase(_ label: String, _ crowns: [FountainCrown], _ expected: E) -> Refusal {
        Refusal(label: label, expected: expected, build: { () throws(E) -> Level in try Self.base(crowns: crowns) })
    }

    /// A refusal case that replaces the base lids.
    static func lidCase(_ label: String, _ lids: [FountainLid], _ expected: E) -> Refusal {
        Refusal(label: label, expected: expected, build: { () throws(E) -> Level in try Self.base(lids: lids) })
    }

    // MARK: Ranges

    @Test func rangesAndConstants() {
        #expect(Level.schema == 1)
        #expect(Level.hold == 6)
        #expect(Level.maxIDLength == 64)
        #expect(Level.maxSettings == 1_000_000)
        #expect(Level.heightBound == 12_288)
        #expect(Level.heightBound == 4 * 3 * DrumModes.scale, "4 slots at level 3 of a 1,024 peak")
        #expect(Level.limitRange == 1...3)
        #expect(Level.pumpRange == 1...12)
        #expect(Level.slotRange == 1...4)
        #expect(Level.lidLimit == 8)
        #expect(Level.budgetRange == 1...60)
        #expect(SlotKind.allCases.count == 3)
        let window: FountainCrown = Self.crown(3, -640, -384)
        #expect(window.passes(-640) && window.passes(-384) && !window.passes(-641) && !window.passes(-383))
        let cap: FountainLid = Self.lid(1, 2, 256)
        #expect(cap.touches(256) && cap.touches(257) && !cap.touches(255), "equality touches")
    }

    @Test func startSettingAndAdjustableSlots() throws {
        let levels: [Level] = try Self.fixtures()
        let small: Level = levels[0]
        let start: FountainSetting = FountainSetting(slots: [DrumTerm(mode: 1, level: 0), DrumTerm(mode: 2, level: 0)])
        #expect(small.startSetting == start)
        #expect(small.adjustableSlots == [0, 1])
        #expect(small.hold == 6 && small.schema == 1 && !small.certifiedImpossible)
        let jet: Level = levels[5]
        #expect(jet.adjustableSlots == [1, 2], "the fixed slot 0 is not adjustable")
        #expect(jet.startSetting.slots[0] == DrumTerm(mode: 1, level: 2), "a fixed slot's term is part of the setting")
        let four: Level = levels[6]
        #expect(four.adjustableSlots == [1, 2, 3])
        #expect(four.startSetting.slots == [DrumTerm(mode: 3, level: -1), DrumTerm(mode: 1, level: 1),
                                            DrumTerm(mode: 2, level: 0), DrumTerm(mode: 5, level: 1)])
        #expect(levels[7].adjustableSlots == [0, 1])
        #expect(levels[2].certifiedImpossible)
        #expect(levels[9].adjustableSlots == [0, 1, 2, 3])
    }

    // MARK: Round trips and fingerprints

    @Test func tenLevelsRoundTripByteForByte() throws {
        let levels: [Level] = try Self.fixtures()
        #expect(levels.count == 10)
        var rings: Set<Int> = []
        var slotCounts: Set<Int> = []
        var kinds: Set<String> = []
        var limits: Set<Int> = []
        var pumps: Set<Int> = []
        var crownCounts: Set<Int> = []
        var lidCounts: Set<Int> = []
        var seen: Set<String> = []
        for index in 0..<levels.count {
            let level: Level = levels[index]
            rings.insert(level.rings)
            slotCounts.insert(level.slots.count)
            for fountainSlot in level.slots { kinds.insert(fountainSlot.kind.rawValue) }
            limits.insert(level.limit)
            pumps.insert(level.pump)
            crownCounts.insert(level.crowns.count)
            lidCounts.insert(level.lids.count)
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
                print("BesselFountainLevelTests pin \(index) \(level.id): \(level.fingerprint)")
                Issue.record("fingerprint of \(level.id) not pinned yet: \(level.fingerprint)")
            } else {
                #expect(level.fingerprint == pinned, "pinned fingerprint of \(level.id)")
            }
        }
        #expect(seen.count == 10, "ten distinct fingerprints")
        #expect(rings == [8, 12, 16], "every ring count")
        #expect(slotCounts == [1, 2, 3, 4], "1 … 4 slots")
        #expect(kinds == ["fixed", "amplitude", "full"], "every slot kind")
        #expect(limits == [1, 2, 3], "L 1 … 3")
        #expect(pumps.contains(1) && pumps.contains(12), "pumps 1 … 12")
        #expect(crownCounts == [1, 2, 3, 4, 5], "1 … 5 crowns")
        #expect(lidCounts == [0, 1, 2, 3], "0 … 3 lids")
    }

    /// The canonical text of r03-g07-fx-small.
    static let smallText: String = "{"
        + "\"budget\":6,\"certifiedImpossible\":false,"
        + "\"crowns\":[{\"high\":128,\"low\":-128,\"ring\":0},{\"high\":-384,\"low\":-640,\"ring\":3},"
        + "{\"high\":768,\"low\":512,\"ring\":6}],"
        + "\"hold\":6,\"id\":\"r03-g07-fx-small\",\"lids\":[{\"ceiling\":256,\"first\":1,\"last\":2}],"
        + "\"limit\":2,\"pump\":3,\"rings\":8,\"schema\":1,"
        + "\"slots\":[{\"kind\":\"full\",\"level\":0,\"mode\":1,\"modes\":[1,2,3]},"
        + "{\"kind\":\"amplitude\",\"level\":0,\"mode\":2,\"modes\":[2]}]}\n"

    @Test func storedFormIsSortedCompactJSON() throws {
        let level: Level = try Self.fxSmall()
        let text: String = String(decoding: level.canonicalData(), as: UTF8.self)
        #expect(text == Self.smallText)
        #expect(try Level.decode(Data(Self.smallText.utf8)) == level)
        #expect(level.fingerprint == StableHash.sha256Hex(Array(Self.smallText.utf8)), "SHA-256 of the stored bytes")
        let flagged: String = String(decoding: try Self.pumped().canonicalData(), as: UTF8.self)
        #expect(flagged.contains("\"certifiedImpossible\":true"))
        #expect(flagged.contains("\"lids\":[]"), "no lid stores an empty list")
        let jet: String = String(decoding: try Self.fixedJet().canonicalData(), as: UTF8.self)
        #expect(jet.contains("{\"kind\":\"fixed\",\"level\":2,\"mode\":1,\"modes\":[1]}"), "a fixed slot")
    }

    @Test func partsCodeAsTheirStoredForm() throws {
        let encoder: JSONEncoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let full: FountainSlot = Self.slot(.full, [2, 4], 4, -1)
        let slotText: String = String(decoding: try encoder.encode(full), as: UTF8.self)
        #expect(slotText == "{\"kind\":\"full\",\"level\":-1,\"mode\":4,\"modes\":[2,4]}")
        #expect(try JSONDecoder().decode(FountainSlot.self, from: Data(slotText.utf8)) == full)
        let hoop: FountainCrown = Self.crown(3, -640, -384)
        let crownText: String = String(decoding: try encoder.encode(hoop), as: UTF8.self)
        #expect(crownText == "{\"high\":-384,\"low\":-640,\"ring\":3}")
        #expect(try JSONDecoder().decode(FountainCrown.self, from: Data(crownText.utf8)) == hoop)
        let cap: FountainLid = Self.lid(1, 2, 256)
        let lidText: String = String(decoding: try encoder.encode(cap), as: UTF8.self)
        #expect(lidText == "{\"ceiling\":256,\"first\":1,\"last\":2}")
        #expect(try JSONDecoder().decode(FountainLid.self, from: Data(lidText.utf8)) == cap)
    }

    // MARK: Refusals

    /// Schema, id, ring, limit, pump and slot-count refusals.
    static func shapeRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        cases.append(Refusal(label: "schema 2", expected: .schema(2),
                             build: { () throws(E) -> Level in try Self.base(schema: 2) }))
        cases.append(Refusal(label: "id not a slug", expected: .id("Bf_01"),
                             build: { () throws(E) -> Level in try Self.base(id: "Bf_01") }))
        cases.append(Refusal(label: "empty id", expected: .id(""),
                             build: { () throws(E) -> Level in try Self.base(id: "") }))
        let long: String = String(repeating: "a", count: 65)
        cases.append(Refusal(label: "id of 65", expected: .id(long),
                             build: { () throws(E) -> Level in try Self.base(id: long) }))
        cases.append(Refusal(label: "rings 10", expected: .rings(10),
                             build: { () throws(E) -> Level in try Self.base(rings: 10) }))
        cases.append(Refusal(label: "limit 0", expected: .limit(0),
                             build: { () throws(E) -> Level in try Self.base(limit: 0) }))
        cases.append(Refusal(label: "limit 4", expected: .limit(4),
                             build: { () throws(E) -> Level in try Self.base(limit: 4) }))
        cases.append(Refusal(label: "pump 0", expected: .pump(0),
                             build: { () throws(E) -> Level in try Self.base(pump: 0) }))
        cases.append(Refusal(label: "pump 13", expected: .pump(13),
                             build: { () throws(E) -> Level in try Self.base(pump: 13) }))
        cases.append(slotCase("0 slots", [], .slots(0)))
        cases.append(slotCase("5 slots", baseSlots + baseSlots + [baseSlots[1]], .slots(5)))
        return cases
    }

    /// Per-slot, adjustable-slot and start-pump refusals.
    static func slotRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        cases.append(slotCase("a mode 6", replacing(0, with: slot(.full, [1, 2, 6], 1, 0)),
                              .slot(index: 0, reason: "mode")))
        cases.append(slotCase("a mode 0", replacing(1, with: slot(.amplitude, [0], 0, 0)),
                              .slot(index: 1, reason: "mode")))
        cases.append(slotCase("modes not increasing", replacing(0, with: slot(.full, [2, 1, 3], 1, 0)),
                              .slot(index: 0, reason: "order")))
        cases.append(slotCase("a repeated mode", replacing(0, with: slot(.full, [1, 1], 1, 0)),
                              .slot(index: 0, reason: "order")))
        cases.append(slotCase("a full slot with one mode", replacing(0, with: slot(.full, [1], 1, 0)),
                              .slot(index: 0, reason: "count")))
        cases.append(slotCase("a full slot with six modes", replacing(0, with: slot(.full, [1, 2, 3, 4, 5, 6], 1, 0)),
                              .slot(index: 0, reason: "count")))
        cases.append(slotCase("an amplitude slot with two modes", replacing(1, with: slot(.amplitude, [2, 3], 2, 0)),
                              .slot(index: 1, reason: "count")))
        cases.append(slotCase("a fixed slot with no mode", replacing(1, with: slot(.fixed, [], 2, 0)),
                              .slot(index: 1, reason: "count")))
        cases.append(slotCase("a start mode not in the list", replacing(0, with: slot(.full, [1, 2, 3], 4, 0)),
                              .slot(index: 0, reason: "start")))
        cases.append(slotCase("a start level of L + 1", replacing(0, with: slot(.full, [1, 2, 3], 1, 3)),
                              .slot(index: 0, reason: "level")))
        cases.append(slotCase("a start level of −L − 1", replacing(1, with: slot(.amplitude, [2], 2, -3)),
                              .slot(index: 1, reason: "level")))
        cases.append(slotCase("no adjustable slot", [slot(.fixed, [1], 1, 0), slot(.fixed, [2], 2, 0)],
                              .noAdjustableSlot))
        cases.append(slotCase("a start overrunning the pump",
                              [slot(.full, [1, 2, 3], 1, 2), slot(.amplitude, [2], 2, -2)], .startPump(4)))
        cases.append(slotCase("fixed slots overrunning the pump",
                              [slot(.fixed, [1], 1, 2), slot(.fixed, [3], 3, 2), slot(.amplitude, [2], 2, 0)],
                              .startPump(4)))
        return cases
    }

    /// Crown and lid refusals.
    static func crownAndLidRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        cases.append(crownCase("a crown ring R + 1", [baseCrowns[0], baseCrowns[1], crown(9, 0, 0)],
                               .crown(index: 2, reason: "ring")))
        cases.append(crownCase("a crown ring -1", [crown(-1, 0, 0), baseCrowns[1], baseCrowns[2]],
                               .crown(index: 0, reason: "ring")))
        cases.append(crownCase("low above high", [baseCrowns[0], crown(3, -384, -640), baseCrowns[2]],
                               .crown(index: 1, reason: "window")))
        cases.append(crownCase("a value 12,289", [baseCrowns[0], baseCrowns[1], crown(6, 512, 12_289)],
                               .crown(index: 2, reason: "range")))
        cases.append(crownCase("a value −12,289", [crown(0, -12_289, 128), baseCrowns[1], baseCrowns[2]],
                               .crown(index: 0, reason: "range")))
        cases.append(crownCase("two crowns on one ring",
                               [baseCrowns[0], baseCrowns[1], crown(3, 0, 10), baseCrowns[2]],
                               .crown(index: 2, reason: "duplicate")))
        cases.append(crownCase("crowns out of order", [baseCrowns[1], baseCrowns[0], baseCrowns[2]],
                               .crown(index: 1, reason: "order")))
        cases.append(crownCase("no crown", [], .crown(index: 0, reason: "count")))
        var ten: [FountainCrown] = []
        for ring in 0..<10 { ten.append(crown(ring, 0, 0)) }
        cases.append(crownCase("R + 2 crowns", ten, .crown(index: 10, reason: "count")))
        cases.append(lidCase("a lid with first after last", [lid(2, 1, 256)], .lid(index: 0, reason: "span")))
        cases.append(lidCase("a lid ring R + 1", [lid(1, 9, 256)], .lid(index: 0, reason: "ring")))
        cases.append(lidCase("a ceiling 12,289", [lid(1, 2, 12_289)], .lid(index: 0, reason: "range")))
        var nine: [FountainLid] = []
        for _ in 0..<9 { nine.append(lid(1, 2, 256)) }
        cases.append(lidCase("9 lids", nine, .lid(index: 9, reason: "count")))
        cases.append(lidCase("lids out of first order", [lid(1, 2, 256), lid(0, 5, 300)],
                             .lid(index: 1, reason: "order")))
        cases.append(lidCase("lids out of last order", [lid(1, 3, 256), lid(1, 2, 300)],
                             .lid(index: 1, reason: "order")))
        return cases
    }

    /// Rim, settings, budget, hold and risen-start refusals.
    static func ruleRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        cases.append(crownCase("a crown on the rim excluding 0", baseCrowns + [crown(8, 1, 5)], .rim("crown")))
        cases.append(lidCase("a lid over the rim with ceiling 0", baseLids + [lid(7, 8, 0)], .rim("lid")))
        cases.append(Refusal(label: "more than 1,000,000 settings", expected: .settings(1_500_625),
                             build: { () throws(E) -> Level in
                                 try Self.base(id: "bf-many", limit: 3, pump: 12, slots: Self.fourFull,
                                               crowns: [Self.crown(0, 5_000, 6_000)], lids: [], budget: 60)
                             }))
        cases.append(Refusal(label: "budget 0", expected: .budget(0),
                             build: { () throws(E) -> Level in try Self.base(budget: 0) }))
        cases.append(Refusal(label: "budget 61", expected: .budget(61),
                             build: { () throws(E) -> Level in try Self.base(budget: 61) }))
        cases.append(Refusal(label: "hold 7", expected: .hold(7),
                             build: { () throws(E) -> Level in try Self.base(hold: 7) }))
        cases.append(slotCase("a start already risen",
                              [slot(.full, [1, 2, 3], 3, 1), slot(.amplitude, [2], 2, -1)], .startRises))
        return cases
    }

    @Test func everyRefusalNamesItsFieldAndCode() {
        let all: [Refusal] = Self.shapeRefusals() + Self.slotRefusals() + Self.crownAndLidRefusals()
            + Self.ruleRefusals()
        #expect(all.count >= 14)
        var codes: Set<String> = []
        for refusalCase in all {
            let error: E? = Self.refusal(refusalCase.build)
            #expect(error == refusalCase.expected, "\(refusalCase.label)")
            #expect(error?.reasonCode == refusalCase.expected.reasonCode, "\(refusalCase.label) reason code")
            if let code = error?.reasonCode {
                #expect(code.hasPrefix("r3-g07."), "\(refusalCase.label)")
                codes.insert(code)
            }
        }
        let expected: Set<String> = [
            "r3-g07.schema", "r3-g07.id", "r3-g07.rings", "r3-g07.limit", "r3-g07.pump", "r3-g07.slots",
            "r3-g07.slot", "r3-g07.adjustable", "r3-g07.start-pump", "r3-g07.crown", "r3-g07.lid", "r3-g07.rim",
            "r3-g07.settings", "r3-g07.budget", "r3-g07.hold", "r3-g07.start",
        ]
        #expect(codes == expected, "every load-time reason code is exercised")
        #expect(E.encoding("noncanonical").reasonCode == "r3-g07.encoding")
        let coded: any ReasonCodedError = E.noAdjustableSlot
        #expect(coded.reasonCode == "r3-g07.adjustable", "the error conforms to ReasonCodedError")
    }

    /// Cases with two or more bad values: the first in the validation order wins.
    static func orderRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        cases.append(Refusal(label: "schema before id", expected: .schema(2),
                             build: { () throws(E) -> Level in try Self.base(id: "Bad", schema: 2) }))
        cases.append(Refusal(label: "id before rings", expected: .id("Bad"),
                             build: { () throws(E) -> Level in try Self.base(id: "Bad", rings: 10) }))
        cases.append(Refusal(label: "rings before limit", expected: .rings(10),
                             build: { () throws(E) -> Level in try Self.base(rings: 10, limit: 0) }))
        cases.append(Refusal(label: "limit before pump", expected: .limit(0),
                             build: { () throws(E) -> Level in try Self.base(limit: 0, pump: 0) }))
        cases.append(Refusal(label: "pump before the slot count", expected: .pump(13),
                             build: { () throws(E) -> Level in try Self.base(pump: 13, slots: []) }))
        var five: [FountainSlot] = []
        for _ in 0..<5 { five.append(slot(.full, [6], 6, 9)) }
        cases.append(slotCase("the slot count before a slot", five, .slots(5)))
        cases.append(slotCase("count before mode", replacing(0, with: slot(.full, [6], 6, 0)),
                              .slot(index: 0, reason: "count")))
        cases.append(slotCase("mode before order", replacing(0, with: slot(.full, [6, 1], 6, 0)),
                              .slot(index: 0, reason: "mode")))
        cases.append(slotCase("order before start", replacing(0, with: slot(.full, [3, 1], 2, 0)),
                              .slot(index: 0, reason: "order")))
        cases.append(slotCase("start before level", replacing(0, with: slot(.full, [1, 2, 3], 4, 9)),
                              .slot(index: 0, reason: "start")))
        cases.append(slotCase("slots in index order", [slot(.full, [1, 2, 3], 1, 9), slot(.amplitude, [2, 3], 2, 0)],
                              .slot(index: 0, reason: "level")))
        cases.append(slotCase("a slot before the adjustable check",
                              [slot(.fixed, [1], 1, 0), slot(.fixed, [2, 3], 2, 0)],
                              .slot(index: 1, reason: "count")))
        cases.append(slotCase("the adjustable check before the start pump",
                              [slot(.fixed, [1], 1, 2), slot(.fixed, [2], 2, 2)], .noAdjustableSlot))
        cases.append(Refusal(label: "the start pump before the crowns", expected: .startPump(4),
                             build: { () throws(E) -> Level in
                                 try Self.base(slots: [Self.slot(.full, [1, 2, 3], 1, 2),
                                                       Self.slot(.amplitude, [2], 2, 2)], crowns: [])
                             }))
        var tenBad: [FountainCrown] = []
        for _ in 0..<10 { tenBad.append(crown(9, 0, 0)) }
        cases.append(crownCase("the crown count before a ring", tenBad, .crown(index: 10, reason: "count")))
        cases.append(crownCase("ring before range", [crown(9, 0, 12_289)], .crown(index: 0, reason: "ring")))
        cases.append(crownCase("range before window", [crown(0, 12_289, 0)], .crown(index: 0, reason: "range")))
        cases.append(crownCase("window before order", [crown(3, 0, 10), crown(0, 10, 0)],
                               .crown(index: 1, reason: "window")))
        cases.append(crownCase("crowns in index order", [crown(0, 5, 1), crown(9, 0, 0)],
                               .crown(index: 0, reason: "window")))
        cases.append(Refusal(label: "the crowns before the lids", expected: .crown(index: 1, reason: "order"),
                             build: { () throws(E) -> Level in
                                 try Self.base(crowns: [Self.crown(1, 0, 0), Self.crown(0, 0, 0)],
                                               lids: [Self.lid(2, 1, 0)])
                             }))
        var nineBad: [FountainLid] = []
        for _ in 0..<9 { nineBad.append(lid(9, 9, 0)) }
        cases.append(lidCase("the lid count before a ring", nineBad, .lid(index: 9, reason: "count")))
        cases.append(lidCase("ring before span", [lid(9, 1, 0)], .lid(index: 0, reason: "ring")))
        cases.append(lidCase("span before range", [lid(2, 1, 12_289)], .lid(index: 0, reason: "span")))
        cases.append(lidCase("range before order", [lid(1, 2, 256), lid(0, 1, 12_289)],
                             .lid(index: 1, reason: "range")))
        cases.append(Refusal(label: "the lids before the rim", expected: .lid(index: 0, reason: "span"),
                             build: { () throws(E) -> Level in
                                 try Self.base(crowns: Self.baseCrowns + [Self.crown(8, 1, 5)],
                                               lids: [Self.lid(2, 1, 0)])
                             }))
        cases.append(Refusal(label: "the rim crown before the rim lid", expected: .rim("crown"),
                             build: { () throws(E) -> Level in
                                 try Self.base(crowns: Self.baseCrowns + [Self.crown(8, 1, 5)],
                                               lids: Self.baseLids + [Self.lid(7, 8, 0)])
                             }))
        cases.append(Refusal(label: "the rim before the settings", expected: .rim("crown"),
                             build: { () throws(E) -> Level in
                                 try Self.base(id: "bf-many", limit: 3, pump: 12, slots: Self.fourFull,
                                               crowns: [Self.crown(0, 5_000, 6_000), Self.crown(8, 1, 5)], lids: [],
                                               budget: 60)
                             }))
        cases.append(Refusal(label: "the settings before the budget", expected: .settings(1_500_625),
                             build: { () throws(E) -> Level in
                                 try Self.base(id: "bf-many", limit: 3, pump: 12, slots: Self.fourFull,
                                               crowns: [Self.crown(0, 5_000, 6_000)], lids: [], budget: 0)
                             }))
        cases.append(Refusal(label: "the budget before the hold", expected: .budget(0),
                             build: { () throws(E) -> Level in try Self.base(budget: 0, hold: 7) }))
        cases.append(Refusal(label: "the hold before the risen start", expected: .hold(7),
                             build: { () throws(E) -> Level in
                                 try Self.base(slots: [Self.slot(.full, [1, 2, 3], 3, 1),
                                                       Self.slot(.amplitude, [2], 2, -1)], hold: 7)
                             }))
        return cases
    }

    @Test func refusalsFollowTheValidationOrder() {
        for refusalCase in Self.orderRefusals() {
            let error: E? = Self.refusal(refusalCase.build)
            #expect(error == refusalCase.expected, "\(refusalCase.label)")
        }
    }

    @Test func edgesThatAreAccepted() throws {
        let rimCrown: Level = try Self.base(crowns: Self.baseCrowns + [Self.crown(8, 0, 0)],
                                            lids: Self.baseLids + [Self.lid(8, 8, 1)])
        #expect(rimCrown.crowns.count == 4, "a rim crown holding 0 and a rim lid above 0 load")
        var every: [FountainCrown] = [Self.crown(0, 100, 200)]
        for ring in 1...8 { every.append(Self.crown(ring, -1, 1)) }
        let full: Level = try Self.base(crowns: every)
        #expect(full.crowns.count == 9, "R + 1 crowns, one per ring")
        let twin: Level = try Self.base(lids: [Self.lid(1, 2, 256), Self.lid(1, 2, 256)])
        #expect(twin.lids.count == 2, "equal neighbouring lids are in order")
        let wide: Level = try Self.base(id: "bf-wide", limit: 2, pump: 12, slots: Self.fourFull,
                                        crowns: [Self.crown(0, 5_000, 6_000)], lids: [], budget: 60)
        var settings: Int = 1
        for _ in 0..<4 { settings *= 5 * 5 }
        #expect(settings == 390_625)
        #expect(wide.adjustableSlots.count == 4, "390,625 settings load")
        let fixedFirst: Level = try Self.base(slots: [Self.slot(.fixed, [1], 1, 0), Self.slot(.amplitude, [2], 2, 0)],
                                              crowns: [Self.crown(0, 100, 200)])
        #expect(fixedFirst.adjustableSlots == [1], "one adjustable slot is enough")
        let budgets: Level = try Self.base(budget: 60)
        #expect(budgets.budget == 60)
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
        let hold: String = text.replacingOccurrences(of: "\"hold\":6", with: "\"hold\":7")
        #expect(Self.decodeRefusal(hold) == .hold(7))
        let budget: String = text.replacingOccurrences(of: "\"budget\":6", with: "\"budget\":61")
        #expect(Self.decodeRefusal(budget) == .budget(61), "decoding re-checks the rules")
        let kind: String = text.replacingOccurrences(of: "\"kind\":\"amplitude\"", with: "\"kind\":\"spinning\"")
        #expect(Self.decodeRefusal(kind) == .slot(index: 1, reason: "kind"), "an unknown kind")
        let mode: String = text.replacingOccurrences(of: "\"modes\":[1,2,3]", with: "\"modes\":[1,2,6]")
        #expect(Self.decodeRefusal(mode) == .slot(index: 0, reason: "mode"), "a mode outside the table")
        let rings: String = text.replacingOccurrences(of: "\"rings\":8", with: "\"rings\":10")
        #expect(Self.decodeRefusal(rings) == .rings(10))
        let risen: String = text
            .replacingOccurrences(of: "\"level\":0,\"mode\":1,", with: "\"level\":1,\"mode\":3,")
            .replacingOccurrences(of: "\"level\":0,\"mode\":2,", with: "\"level\":-1,\"mode\":2,")
        #expect(Self.decodeRefusal(risen) == .startRises, "a start already risen")
        let spaced: String = text.replacingOccurrences(of: "\"budget\":6", with: "\"budget\": 6")
        #expect(Self.decodeRefusal(spaced) == .encoding("noncanonical"), "whitespace")
        let noLineFeed: String = String(text.dropLast())
        #expect(Self.decodeRefusal(noLineFeed) == .encoding("noncanonical"), "no final LF")
        let crlf: String = String(text.dropLast()) + "\r\n"
        #expect(Self.decodeRefusal(crlf) == .encoding("noncanonical"), "a CR LF ending")
        let extra: String = text.replacingOccurrences(of: "\"budget\":6,", with: "\"budget\":6,\"bonus\":1,")
        #expect(Self.decodeRefusal(extra) == .encoding("noncanonical"), "an unknown key")
        let reordered: String = text.replacingOccurrences(of: "{\"high\":128,\"low\":-128,\"ring\":0}",
                                                          with: "{\"low\":-128,\"high\":128,\"ring\":0}")
        #expect(Self.decodeRefusal(reordered) == .encoding("noncanonical"), "unsorted keys")
    }

    @Test func decodeKeepsTheCertifiedFlag() throws {
        let flagged: String = Self.smallText.replacingOccurrences(of: "\"certifiedImpossible\":false",
                                                                  with: "\"certifiedImpossible\":true")
        let decoded: Level = try Level.decode(Data(flagged.utf8))
        #expect(decoded.certifiedImpossible, "the flag round-trips")
        #expect(decoded.canonicalData() == Data(flagged.utf8))
        let plain: Level = try Self.fxSmall()
        #expect(decoded.fingerprint != plain.fingerprint, "the flag is part of the fingerprint")
        let pump: Level = try Self.pumped()
        #expect(try Level.decode(pump.canonicalData()) == pump)
    }
}
