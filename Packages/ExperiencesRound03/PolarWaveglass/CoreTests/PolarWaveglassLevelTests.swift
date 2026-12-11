// PolarWaveglassLevelTests — feature R03-G09-01 T-R03G0901-006 (FR-R03G0901-001 … 003, 005; SC-R03G0901-001, 002;
// data-model.md; plan §Fail-closed paths). The level ranges, ten fixed levels (1 … 4 lenses, fixed and adjustable
// dials, 1 … 12 gates, 0 … 24 shards) that round-trip byte for byte with pinned fingerprints, the canonical stored form
// (sorted keys, no whitespace, one LF), at least one refusal per `r3-g09.*` reason code in the validation order of the
// plan, the accepted edges and the decode refusals for unreadable, newer-version, mistyped and non-canonical bytes.
//
// Fixtures: r03-g09-fx-small is the certified fixture of the spec; r03-g09-cx-single-lens (with
// `certifiedImpossible`) and r03-g09-cx-two-modes (the added 1-petal lens) are counterexample 1; r03-g09-cx-long-petal
// (fx-small starting at petals 3, amplitude 2, twist 9) is the board of counterexample 2; r03-g09-cx-swept-shard
// (fx-small with the shard sector 1, band 88 … 92) is counterexample 3. Each fixture was checked before the run with an
// independent exact model of the rules (every setting enumerated, 2026-12-11): the setting counts of
// ``settingCounts`` and, for the rim tests, the start judgements and solution counts.
//
// Pinning rule (tasks.md, Fixtures): a pinned value "RECORD" prints the computed fingerprint and records an issue; the
// lead pins the value after two host runs agree. The fixtures are shared with the rim tests. Explicit types, plain
// loops, fixed values.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PolarWaveglassCore

@Suite struct PolarWaveglassLevelTests {
    typealias Level = PolarWaveglassLevel
    typealias E = PolarWaveglassError
    typealias Lens = PolarWaveglassLevel.Lens
    typealias Gate = PolarWaveglassLevel.Gate
    typealias Shard = PolarWaveglassLevel.Shard

    // MARK: Pinned values (RECORD: the lead fills these in after two agreeing host runs)

    /// The pinned fingerprints of ``fixtures()``, in order. "RECORD" until the lead pins the values printed by two
    /// agreeing host runs; the test records an issue while a value is "RECORD".
    static let pinnedFingerprints: [String] = [
        "3f85dd69c75ee33f34565cffe45aef49b788e211d319da5ff419a8ce33741f73", // r03-g09-fx-small
        "21fb8a69477ee49909aa2ec35b0bf16f7d5ebba0a2049556352d5ddbee3e81d6", // r03-g09-cx-single-lens
        "6a7386d65e15f8bd0dd3abd4f3ccc07a3292c11d4b634bde2154ebffaccf6180", // r03-g09-cx-two-modes
        "1c28c15dfe6d2665cd79ed8256966b6ea69f503b6883e6f587033ae14c8045e6", // r03-g09-cx-long-petal
        "084406f6fdc9ea24e15abd734929b66e785178d8d8391a6804ebafbf58d17f34", // r03-g09-cx-swept-shard
        "5f14f845cbaa44fa0525fc5c51d090dd407390b9062bfd4ebfe2f8b5c0cba5c7", // pw-still
        "25d1abf10e07b3c0ff835ebda73db94eaeded06ec8c8eeccd75d5a8237d9c17c", // pw-ring
        "768ccbd4f3e3d0d1c96ebbd88386a6b65b02b24e53546f8fceae575a7a3987be", // pw-quad
        "680a23c148f7d00f083b84ac7b2a77ae734cfb7a3580b810723730021b9f6ea9", // pw-trio
        "37fe86e7ed489f9753ee8d7db4155c9048301726a0a90631cc414b5f0b62f0f4", // pw-big
    ]

    // MARK: Building blocks

    /// The lens with start `petals` over `allowedPetals`, start `amplitude` over `allowedAmplitudes`, start `twist`,
    /// the twist turning when `turns`.
    static func lens(_ petals: Int, _ allowedPetals: [Int], _ amplitude: Int, _ allowedAmplitudes: [Int],
                     _ twist: Int, turns: Bool) -> Lens {
        Lens(petals: petals, allowedPetals: allowedPetals, amplitude: amplitude, allowedAmplitudes: allowedAmplitudes,
             twist: twist, twistAdjustable: turns)
    }

    /// The gate at `spoke` with window `lo` … `hi`.
    static func gate(_ spoke: Int, _ lo: Int, _ hi: Int) -> Gate {
        Gate(spoke: spoke, lo: lo, hi: hi)
    }

    /// The shard in `sector` with band `lo` … `hi`.
    static func shard(_ sector: Int, _ lo: Int, _ hi: Int) -> Shard {
        Shard(sector: sector, lo: lo, hi: hi)
    }

    // MARK: The ten fixed levels

    /// The lenses of r03-g09-fx-small: lens 0 petals 4 of 2, 3, 4, amplitude 2 of 1, 2, 3, twist 10 (turning); lens 1
    /// fixed at petals 1, amplitude 1, twist 23.
    static let smallLenses: [Lens] = [lens(4, [2, 3, 4], 2, [1, 2, 3], 10, turns: true),
                                      lens(1, [1], 1, [1], 23, turns: false)]

    /// The gates of r03-g09-fx-small: spoke 3 (94 … 98), spoke 11 (70 … 74), spoke 19 (94 … 98).
    static let smallGates: [Gate] = [gate(3, 94, 98), gate(11, 70, 74), gate(19, 94, 98)]

    /// The shards of r03-g09-fx-small: sector 6, band 60 … 64.
    static let smallShards: [Shard] = [shard(6, 60, 64)]

    /// r03-g09-fx-small (the certified fixture): base 72, budget 6. 216 settings; only lens 0 at petals 3, amplitude 1,
    /// twist 9 solves; the start has crests 2, 8, 15, 21 and is gateMissed(0).
    static func fxSmall() throws(E) -> Level {
        try Level(id: "r03-g09-fx-small", base: 72, lenses: smallLenses, gates: smallGates, shards: smallShards,
                  budget: 6)
    }

    /// The lens of counterexample 1: petals 2 (fixed), amplitude 1 of 1, 2, twist 0 (turning).
    static let singleLens: Lens = lens(2, [2], 1, [1, 2], 0, turns: true)

    /// The gates of counterexample 1: spoke 1 (90 … 94) and spoke 11 (68 … 72), 150° apart.
    static let singleGates: [Gate] = [gate(1, 90, 94), gate(11, 68, 72)]

    /// r03-g09-cx-single-lens (counterexample 1): base 64, budget 6, no shards. A 2-petal lens has its crests 12 spokes
    /// apart or none, so all 48 settings are refuted and it carries `certifiedImpossible`.
    static func cxSingleLens() throws(E) -> Level {
        try Level(id: "r03-g09-cx-single-lens", base: 64, lenses: [singleLens], gates: singleGates, shards: [],
                  budget: 6, certifiedImpossible: true)
    }

    /// r03-g09-cx-two-modes: counterexample 1 with a second lens (petals 1, amplitude 1, twist turning from 0). 1,152
    /// settings; only lens 0 at its start with lens 1 at twist 3 solves.
    static func cxTwoModes() throws(E) -> Level {
        try Level(id: "r03-g09-cx-two-modes", base: 64,
                  lenses: [singleLens, lens(1, [1], 1, [1], 0, turns: true)], gates: singleGates, shards: [],
                  budget: 6)
    }

    /// r03-g09-cx-long-petal (counterexample 2): r03-g09-fx-small with lens 0 starting at petals 3, amplitude 2,
    /// twist 9; crests 3, 11, 19 and the start is crestOutsideWindow(0, 112).
    static func cxLongPetal() throws(E) -> Level {
        try Level(id: "r03-g09-cx-long-petal", base: 72,
                  lenses: [lens(3, [2, 3, 4], 2, [1, 2, 3], 9, turns: true), smallLenses[1]], gates: smallGates,
                  shards: smallShards, budget: 6)
    }

    /// r03-g09-cx-swept-shard (counterexample 3): r03-g09-fx-small with a second shard, sector 1, band 88 … 92. At the
    /// fixture's solution it is shardCrossed(1, 86, 94); none of 216 settings solves.
    static func cxSweptShard() throws(E) -> Level {
        try Level(id: "r03-g09-cx-swept-shard", base: 72, lenses: smallLenses, gates: smallGates,
                  shards: smallShards + [shard(1, 88, 92)], budget: 6)
    }

    /// pw-still: base 100, one fixed lens (petals 1, amplitude 1, twist 0), gate spoke 0 (110 … 120), budget 1. One
    /// setting: crest 0 at radius 116, solved.
    static func still() throws(E) -> Level {
        try Level(id: "pw-still", base: 100, lenses: [lens(1, [1], 1, [1], 0, turns: false)],
                  gates: [gate(0, 110, 120)], shards: [], budget: 1)
    }

    /// pw-ring: base 80, one lens (petals 3 of 1, 2, 3, amplitude 2 of 2, 3, twist 0 turning), gate spoke 0
    /// (100 … 140), a shard in every sector (band 1 … 30), budget 12. 144 settings, 2 solving; the start has crests 0,
    /// 8, 16 and is strayCrest(8, 112).
    static func ring() throws(E) -> Level {
        var shards: [Shard] = []
        for sector in 0..<24 { shards.append(shard(sector, 1, 30)) }
        return try Level(id: "pw-ring", base: 80, lenses: [lens(3, [1, 2, 3], 2, [2, 3], 0, turns: true)],
                         gates: [gate(0, 100, 140)], shards: shards, budget: 12)
    }

    /// pw-quad: base 200, four lenses (lens 0 petals 1 of 1, 2; lens 1 amplitude 2 of 1, 2 at twist 5; lens 2 petals 6
    /// with twist turning; lens 3 petals 3 of 3, 4, 5, amplitude 1 of 1 … 4, twist 7 turning), 12 gates on the even
    /// spokes (1 … 511), shards sector 1 (300 … 400) and sector 23 (1 … 5), budget 60. 27,648 settings, none solving;
    /// the start is gateMissed(0).
    static func quad() throws(E) -> Level {
        let lenses: [Lens] = [lens(1, [1, 2], 1, [1], 0, turns: false), lens(2, [2], 2, [1, 2], 5, turns: false),
                              lens(6, [6], 1, [1], 0, turns: true), lens(3, [3, 4, 5], 1, [1, 2, 3, 4], 7, turns: true)]
        var gates: [Gate] = []
        for spoke in stride(from: 0, to: 24, by: 2) { gates.append(gate(spoke, 1, 511)) }
        return try Level(id: "pw-quad", base: 200, lenses: lenses, gates: gates,
                         shards: [shard(1, 300, 400), shard(23, 1, 5)], budget: 60)
    }

    /// pw-trio: base 90, three lenses (lens 0 petals 2 of 1, 2, 3; lens 1 amplitude 1 of 1, 2 at twist 3; lens 2
    /// petals 3 with twist turning from 6), gates spoke 4 (100 … 110) and spoke 12 (70 … 80), shard sector 8
    /// (40 … 50), budget 20. 144 settings, none solving; the start has the one crest 10 and is gateMissed(0).
    static func trio() throws(E) -> Level {
        let lenses: [Lens] = [lens(2, [1, 2, 3], 1, [1], 0, turns: false), lens(1, [1], 1, [1, 2], 3, turns: false),
                              lens(3, [3], 1, [1], 6, turns: true)]
        return try Level(id: "pw-trio", base: 90, lenses: lenses, gates: [gate(4, 100, 110), gate(12, 70, 80)],
                         shards: [shard(8, 40, 50)], budget: 20)
    }

    /// pw-big: base 200, lens 0 every petal count and amplitude with twist turning, lens 1 petals 2 of 1, 2 with twist
    /// turning, gate spoke 5 (150 … 250), shards sectors 10 and 11 (100 … 120), budget 40. 27,648 settings (more than
    /// the digest's 4,096 boards).
    static func big() throws(E) -> Level {
        let lenses: [Lens] = [lens(1, [1, 2, 3, 4, 5, 6], 1, [1, 2, 3, 4], 0, turns: true),
                              lens(2, [1, 2], 1, [1], 0, turns: true)]
        return try Level(id: "pw-big", base: 200, lenses: lenses, gates: [gate(5, 150, 250)],
                         shards: [shard(10, 100, 120), shard(11, 100, 120)], budget: 40)
    }

    /// The ten fixed levels, in pin order.
    static func fixtures() throws(E) -> [Level] {
        try [fxSmall(), cxSingleLens(), cxTwoModes(), cxLongPetal(), cxSweptShard(), still(), ring(), quad(), trio(),
             big()]
    }

    /// The setting count of each of ``fixtures()``, in fixture order, from the independent model.
    static let settingCounts: [Int] = [216, 48, 1_152, 216, 216, 1, 144, 27_648, 144, 27_648]

    // MARK: Refusal helpers

    /// The r03-g09-fx-small level with the given arguments replaced.
    static func base(id: String = "pw-base", base: Int = 72, lenses: [Lens]? = nil, gates: [Gate]? = nil,
                     shards: [Shard]? = nil, budget: Int = 6, certifiedImpossible: Bool = false,
                     version: Int = 1) throws(E) -> Level {
        try Level(id: id, base: base, lenses: lenses ?? smallLenses, gates: gates ?? smallGates,
                  shards: shards ?? smallShards, budget: budget, certifiedImpossible: certifiedImpossible,
                  version: version)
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

    /// A refusal case that replaces the base lenses.
    static func lensCase(_ label: String, _ lenses: [Lens], _ code: E.Code) -> Refusal {
        Refusal(label: label, code: code, build: { () throws(E) -> Level in try Self.base(lenses: lenses) })
    }

    /// A refusal case that replaces lens 0 of the base lenses.
    static func firstLensCase(_ label: String, _ first: Lens, _ code: E.Code) -> Refusal {
        lensCase(label, [first, smallLenses[1]], code)
    }

    /// A refusal case that replaces the base gates.
    static func gateCase(_ label: String, _ gates: [Gate], _ code: E.Code) -> Refusal {
        Refusal(label: label, code: code, build: { () throws(E) -> Level in try Self.base(gates: gates) })
    }

    /// A refusal case that replaces the base shards.
    static func shardCase(_ label: String, _ shards: [Shard], _ code: E.Code) -> Refusal {
        Refusal(label: label, code: code, build: { () throws(E) -> Level in try Self.base(shards: shards) })
    }

    /// Lenses of 995,328 settings (576 · 24 · 24 · 3) whose radius floor is 200 − 16 · (4 + 1 + 1 + 1) = 88; with
    /// `extraPetal` lens 3 turns over 1 … 4 instead of 1 … 3 (1,327,104 settings).
    static func crowdedLenses(extraPetal: Bool) -> [Lens] {
        let last: [Int] = extraPetal ? [1, 2, 3, 4] : [1, 2, 3]
        return [lens(1, [1, 2, 3, 4, 5, 6], 1, [1, 2, 3, 4], 0, turns: true), lens(1, [1], 1, [1], 0, turns: true),
                lens(2, [2], 1, [1], 0, turns: true), lens(1, last, 1, [1], 0, turns: false)]
    }

    /// Two fixed lenses (nothing turns).
    static let fixedLenses: [Lens] = [lens(4, [4], 2, [2], 10, turns: false), lens(1, [1], 1, [1], 23, turns: false)]

    // MARK: Ranges

    @Test func rangesAndConstants() {
        #expect(Level.schemaVersion == 1)
        #expect(Level.spokes == 24)
        #expect(Level.tableScale == 16)
        #expect(Level.maxSettings == 1_000_000)
        #expect(Level.maxIDLength == 32)
        #expect(Level.baseRange == 1...255)
        #expect(Level.lensRange == 1...4)
        #expect(Level.petalRange == 1...6)
        #expect(Level.amplitudeRange == 1...4)
        #expect(Level.gateRange == 1...12)
        #expect(Level.maxShards == 24)
        #expect(Level.radiusRange == 1...511)
        #expect(Level.budgetRange == 1...60)
        let error: E = E(.window, detail: "gate 1")
        #expect(error.reasonCode == "r3-g09.window" && error.detail == "gate 1", "the code is prefixed")
        let coded: any ReasonCodedError = error
        #expect(coded.reasonCode == "r3-g09.window", "the error conforms to ReasonCodedError")
        #expect(E.Code.allCases.count == 18, "17 load-time codes and encoding")
        // Bound first: `Self` inside the #expect expansion does not name this suite.
        let locked: Lens = Self.lens(2, [2], 1, [1], 0, turns: false)
        let petalDial: Lens = Self.lens(2, [2, 3], 1, [1], 0, turns: false)
        let amplitudeDial: Lens = Self.lens(2, [2], 1, [1, 4], 0, turns: false)
        let twistDial: Lens = Self.lens(2, [2], 1, [1], 0, turns: true)
        #expect(!locked.isAdjustable && !locked.petalsAdjustable && !locked.amplitudeAdjustable)
        #expect(petalDial.petalsAdjustable && petalDial.isAdjustable && !petalDial.amplitudeAdjustable)
        #expect(amplitudeDial.amplitudeAdjustable && amplitudeDial.largestAmplitude == 4)
        #expect(twistDial.isAdjustable && !twistDial.petalsAdjustable)
    }

    @Test func startSettingAndSettingCounts() throws {
        let levels: [Level] = try Self.fixtures()
        #expect(levels[0].startSetting == PolarSetting(petals: [4, 1], amplitudes: [2, 1], twists: [10, 23]))
        #expect(levels[0].startSetting.line == "p=4,1;a=2,1;t=10,23")
        #expect(levels[3].startSetting.line == "p=3,1;a=2,1;t=9,23", "the board of counterexample 2")
        #expect(levels[2].startSetting.line == "p=2,1;a=1,1;t=0,0")
        #expect(levels[7].startSetting.petals.count == 4, "fixed lenses are part of the setting")
        #expect(levels[1].certifiedImpossible && !levels[0].certifiedImpossible)
        for index in 0..<levels.count {
            #expect(levels[index].settingCount == Self.settingCounts[index], "\(levels[index].id) settings")
        }
        #expect(levels[0].settingCount == 3 * 3 * 24, "3 · 3 · 24 = 216")
    }

    // MARK: Round trips and fingerprints

    @Test func tenLevelsRoundTripByteForByte() throws {
        let levels: [Level] = try Self.fixtures()
        #expect(levels.count == 10)
        var lensCounts: Set<Int> = []
        var gateCounts: Set<Int> = []
        var shardCounts: Set<Int> = []
        var fixedDials: Int = 0
        var turningDials: Int = 0
        var seen: Set<String> = []
        for index in 0..<levels.count {
            let level: Level = levels[index]
            lensCounts.insert(level.lenses.count)
            gateCounts.insert(level.gates.count)
            shardCounts.insert(level.shards.count)
            for item in level.lenses {
                let flags: [Bool] = [item.petalsAdjustable, item.amplitudeAdjustable, item.twistAdjustable]
                for flag in flags {
                    if flag { turningDials += 1 } else { fixedDials += 1 }
                }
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
                print("PolarWaveglassLevelTests pin \(index) \(level.id): \(level.fingerprint)")
                Issue.record("fingerprint of \(level.id) not pinned yet: \(level.fingerprint)")
            } else {
                #expect(level.fingerprint == pinned, "pinned fingerprint of \(level.id)")
            }
        }
        #expect(seen.count == 10, "ten distinct fingerprints")
        #expect(lensCounts == [1, 2, 3, 4], "1 … 4 lenses")
        #expect(gateCounts.contains(1) && gateCounts.contains(12), "1 … 12 gates")
        #expect(shardCounts.contains(0) && shardCounts.contains(24), "0 … 24 shards")
        #expect(fixedDials > 0 && turningDials > 0, "fixed and adjustable dials")
    }

    /// The canonical text of r03-g09-fx-small.
    static let smallText: String = "{"
        + "\"base\":72,\"budget\":6,\"certifiedImpossible\":false,"
        + "\"gates\":[{\"hi\":98,\"lo\":94,\"spoke\":3},{\"hi\":74,\"lo\":70,\"spoke\":11},"
        + "{\"hi\":98,\"lo\":94,\"spoke\":19}],"
        + "\"id\":\"r03-g09-fx-small\","
        + "\"lenses\":[{\"allowedAmplitudes\":[1,2,3],\"allowedPetals\":[2,3,4],\"amplitude\":2,\"petals\":4,"
        + "\"twist\":10,\"twistAdjustable\":true},"
        + "{\"allowedAmplitudes\":[1],\"allowedPetals\":[1],\"amplitude\":1,\"petals\":1,"
        + "\"twist\":23,\"twistAdjustable\":false}],"
        + "\"shards\":[{\"hi\":64,\"lo\":60,\"sector\":6}],\"version\":1}\n"

    @Test func storedFormIsSortedCompactJSON() throws {
        let level: Level = try Self.fxSmall()
        let text: String = String(decoding: level.canonicalData(), as: UTF8.self)
        #expect(text == Self.smallText)
        #expect(try Level.decode(Data(Self.smallText.utf8)) == level)
        #expect(level.fingerprint == StableHash.sha256Hex(Array(Self.smallText.utf8)), "SHA-256 of the stored bytes")
        let flagged: String = String(decoding: try Self.cxSingleLens().canonicalData(), as: UTF8.self)
        #expect(flagged.contains("\"certifiedImpossible\":true"))
        #expect(flagged.contains("\"shards\":[]"), "no shard stores an empty list")
    }

    @Test func partsCodeAsTheirStoredForm() throws {
        let encoder: JSONEncoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let item: Lens = Self.lens(3, [1, 3], 4, [2, 4], 17, turns: true)
        let lensText: String = String(decoding: try encoder.encode(item), as: UTF8.self)
        #expect(lensText == "{\"allowedAmplitudes\":[2,4],\"allowedPetals\":[1,3],\"amplitude\":4,\"petals\":3,"
                + "\"twist\":17,\"twistAdjustable\":true}", "derived flags are not stored")
        #expect(try JSONDecoder().decode(Lens.self, from: Data(lensText.utf8)) == item)
        let window: Gate = Self.gate(5, 7, 9)
        #expect(String(decoding: try encoder.encode(window), as: UTF8.self) == "{\"hi\":9,\"lo\":7,\"spoke\":5}")
        let band: Shard = Self.shard(23, 1, 511)
        #expect(String(decoding: try encoder.encode(band), as: UTF8.self) == "{\"hi\":511,\"lo\":1,\"sector\":23}")
        let setting: PolarSetting = PolarSetting(petals: [3], amplitudes: [1], twists: [9])
        #expect(String(decoding: try encoder.encode(setting), as: UTF8.self)
                == "{\"amplitudes\":[1],\"petals\":[3],\"twists\":[9]}")
        #expect(setting.line == "p=3;a=1;t=9")
    }

    // MARK: Refusals

    /// Version, id, base, lens-count and per-lens refusals.
    static func shapeRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        cases.append(Refusal(label: "version 2", code: .version,
                             build: { () throws(E) -> Level in try Self.base(version: 2) }))
        cases.append(Refusal(label: "version 0", code: .version,
                             build: { () throws(E) -> Level in try Self.base(version: 0) }))
        cases.append(Refusal(label: "id not a slug", code: .id,
                             build: { () throws(E) -> Level in try Self.base(id: "Pw_01") }))
        cases.append(Refusal(label: "empty id", code: .id, build: { () throws(E) -> Level in try Self.base(id: "") }))
        let long: String = String(repeating: "a", count: 33)
        cases.append(Refusal(label: "id of 33", code: .id, build: { () throws(E) -> Level in try Self.base(id: long) }))
        cases.append(Refusal(label: "base 0", code: .base, build: { () throws(E) -> Level in try Self.base(base: 0) }))
        cases.append(Refusal(label: "base 256", code: .base,
                             build: { () throws(E) -> Level in try Self.base(base: 256) }))
        cases.append(lensCase("0 lenses", [], .lensCount))
        cases.append(lensCase("5 lenses", smallLenses + smallLenses + [smallLenses[1]], .lensCount))
        cases.append(firstLensCase("petals 0", lens(0, [0, 2], 2, [1, 2, 3], 10, turns: true), .petals))
        cases.append(firstLensCase("petals 7", lens(7, [2, 7], 2, [1, 2, 3], 10, turns: true), .petals))
        cases.append(firstLensCase("amplitude 0", lens(4, [2, 3, 4], 0, [0, 1], 10, turns: true), .amplitude))
        cases.append(firstLensCase("amplitude 5", lens(4, [2, 3, 4], 5, [1, 5], 10, turns: true), .amplitude))
        cases.append(firstLensCase("twist −1", lens(4, [2, 3, 4], 2, [1, 2, 3], -1, turns: true), .twist))
        cases.append(firstLensCase("twist 24", lens(4, [2, 3, 4], 2, [1, 2, 3], 24, turns: true), .twist))
        cases.append(firstLensCase("petals unsorted", lens(4, [2, 4, 3], 2, [1, 2, 3], 10, turns: true), .allowed))
        cases.append(firstLensCase("petals repeated", lens(4, [2, 4, 4], 2, [1, 2, 3], 10, turns: true), .allowed))
        cases.append(firstLensCase("petals 7 allowed", lens(4, [4, 7], 2, [1, 2, 3], 10, turns: true), .allowed))
        cases.append(firstLensCase("petals miss the start", lens(4, [2, 3], 2, [1, 2, 3], 10, turns: true), .allowed))
        cases.append(firstLensCase("no allowed petals", lens(4, [], 2, [1, 2, 3], 10, turns: true), .allowed))
        cases.append(firstLensCase("amplitudes unsorted", lens(4, [2, 3, 4], 2, [2, 1], 10, turns: true), .allowed))
        cases.append(firstLensCase("amplitude 0 allowed", lens(4, [2, 3, 4], 2, [0, 2], 10, turns: true), .allowed))
        cases.append(firstLensCase("amplitudes miss the start", lens(4, [2, 3, 4], 2, [1, 3], 10, turns: true),
                                   .allowed))
        return cases
    }

    /// Gate, shard, radius, budget, settings and impossible-flag refusals.
    static func contentRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        cases.append(gateCase("0 gates", [], .gateCount))
        var thirteen: [Gate] = []
        for spoke in 0..<13 { thirteen.append(gate(spoke, 1, 511)) }
        cases.append(gateCase("13 gates", thirteen, .gateCount))
        cases.append(gateCase("equal spokes", [gate(3, 94, 98), gate(3, 70, 74)], .gateOrder))
        cases.append(gateCase("decreasing spokes", [gate(11, 70, 74), gate(3, 94, 98)], .gateOrder))
        cases.append(gateCase("spoke 24", [gate(3, 94, 98), gate(24, 70, 74)], .gateOrder))
        cases.append(gateCase("spoke −1", [gate(-1, 94, 98)], .gateOrder))
        cases.append(gateCase("window lo 0", [gate(3, 0, 98)], .window))
        cases.append(gateCase("window lo > hi", [gate(3, 98, 94)], .window))
        cases.append(gateCase("window hi 512", [gate(3, 94, 512)], .window))
        var twentyFive: [Shard] = []
        for sector in 0..<24 { twentyFive.append(shard(sector, 1, 2)) }
        twentyFive.append(shard(0, 3, 4))
        cases.append(shardCase("25 shards", twentyFive, .shardCount))
        cases.append(shardCase("sector 24", [shard(24, 60, 64)], .shard))
        cases.append(shardCase("sector −1", [shard(-1, 60, 64)], .shard))
        cases.append(shardCase("band lo > hi", [shard(6, 64, 60)], .shard))
        cases.append(shardCase("band lo 0", [shard(6, 0, 64)], .shard))
        cases.append(shardCase("band hi 512", [shard(6, 60, 512)], .shard))
        cases.append(shardCase("a repeated shard", [shard(6, 60, 64), shard(1, 88, 92), shard(6, 60, 64)], .shard))
        cases.append(Refusal(label: "base 64 below 16 · (3 + 1) + 1", code: .radius,
                             build: { () throws(E) -> Level in try Self.base(base: 64) }))
        cases.append(Refusal(label: "four lenses of amplitude 4 on base 255", code: .radius,
                             build: { () throws(E) -> Level in
                                 let strong: Lens = Self.lens(1, [1], 4, [4], 0, turns: true)
                                 return try Self.base(base: 255, lenses: [strong, strong, strong, strong])
                             }))
        cases.append(Refusal(label: "budget 0", code: .budget,
                             build: { () throws(E) -> Level in try Self.base(budget: 0) }))
        cases.append(Refusal(label: "budget 61", code: .budget,
                             build: { () throws(E) -> Level in try Self.base(budget: 61) }))
        cases.append(Refusal(label: "1,327,104 settings", code: .settings,
                             build: { () throws(E) -> Level in
                                 try Self.base(base: 200, lenses: Self.crowdedLenses(extraPetal: true))
                             }))
        cases.append(Refusal(label: "certifiedImpossible with nothing to turn", code: .impossibleFlag,
                             build: { () throws(E) -> Level in
                                 try Self.base(lenses: Self.fixedLenses, certifiedImpossible: true)
                             }))
        return cases
    }

    @Test func everyReasonCodeIsRefused() {
        var codes: Set<E.Code> = []
        var count: Int = 0
        for refusalCase in Self.shapeRefusals() + Self.contentRefusals() {
            let error: E? = Self.refusal(refusalCase.build)
            #expect(error?.code == refusalCase.code,
                    "\(refusalCase.label): \(error?.reasonCode ?? "accepted") \(error?.detail ?? "")")
            #expect(error?.reasonCode == "r3-g09." + refusalCase.code.rawValue, "\(refusalCase.label)")
            if error?.code == refusalCase.code { codes.insert(refusalCase.code) }
            count += 1
        }
        #expect(count >= 17, "at least 17 refusals")
        var expected: Set<E.Code> = Set(E.Code.allCases)
        expected.remove(.encoding)
        #expect(expected.count == 17)
        #expect(codes == expected, "every load-time reason code (17) is exercised")
    }

    /// Cases with two or more bad values: the first in the validation order of the plan wins.
    static func orderRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        cases.append(Refusal(label: "version before id", code: .version,
                             build: { () throws(E) -> Level in try Self.base(id: "Bad", version: 2) }))
        cases.append(Refusal(label: "id before base", code: .id,
                             build: { () throws(E) -> Level in try Self.base(id: "Bad", base: 0) }))
        cases.append(Refusal(label: "base before the lens count", code: .base,
                             build: { () throws(E) -> Level in try Self.base(base: 0, lenses: []) }))
        cases.append(Refusal(label: "the lens count before the gates", code: .lensCount,
                             build: { () throws(E) -> Level in try Self.base(lenses: [], gates: []) }))
        cases.append(firstLensCase("petals before allowed petals in one lens",
                                   lens(9, [3, 2], 9, [1], 99, turns: true), .petals))
        cases.append(firstLensCase("allowed petals before amplitude in one lens",
                                   lens(4, [3, 2, 4], 9, [1], 99, turns: true), .allowed))
        cases.append(firstLensCase("amplitude before allowed amplitudes in one lens",
                                   lens(4, [2, 4], 9, [3, 1], 99, turns: true), .amplitude))
        cases.append(firstLensCase("allowed amplitudes before twist in one lens",
                                   lens(4, [2, 4], 2, [2, 1], 99, turns: true), .allowed))
        cases.append(lensCase("lens 0's twist before lens 1's petals (lens by lens)",
                              [lens(4, [4], 2, [2], 24, turns: true), lens(0, [1], 1, [1], 0, turns: false)], .twist))
        cases.append(Refusal(label: "the lenses before the gate count", code: .petals,
                             build: { () throws(E) -> Level in
                                 try Self.base(lenses: [Self.lens(7, [7], 1, [1], 0, turns: true)], gates: [])
                             }))
        cases.append(Refusal(label: "the gate count before the shards", code: .gateCount,
                             build: { () throws(E) -> Level in
                                 try Self.base(gates: [], shards: [Self.shard(24, 1, 1)])
                             }))
        cases.append(gateCase("gate order (gate 2) before window (gate 1)",
                              [gate(3, 94, 98), gate(11, 0, 74), gate(5, 94, 98)], .gateOrder))
        cases.append(Refusal(label: "window before the shard count", code: .window,
                             build: { () throws(E) -> Level in
                                 var many: [Shard] = []
                                 for sector in 0..<25 { many.append(Self.shard(sector % 24, 1, 1 + sector)) }
                                 return try Self.base(gates: [Self.gate(3, 98, 94)], shards: many)
                             }))
        cases.append(Refusal(label: "a shard before the radius floor", code: .shard,
                             build: { () throws(E) -> Level in
                                 try Self.base(base: 10, shards: [Self.shard(6, 60, 600)])
                             }))
        cases.append(Refusal(label: "the radius floor before the budget", code: .radius,
                             build: { () throws(E) -> Level in try Self.base(base: 10, budget: 0) }))
        cases.append(Refusal(label: "the budget before the settings", code: .budget,
                             build: { () throws(E) -> Level in
                                 try Self.base(base: 200, lenses: Self.crowdedLenses(extraPetal: true), budget: 0)
                             }))
        cases.append(Refusal(label: "the settings with the impossible flag set", code: .settings,
                             build: { () throws(E) -> Level in
                                 try Self.base(base: 200, lenses: Self.crowdedLenses(extraPetal: true),
                                               certifiedImpossible: true)
                             }))
        return cases
    }

    @Test func refusalsFollowTheValidationOrder() {
        for refusalCase in Self.orderRefusals() {
            let error: E? = Self.refusal(refusalCase.build)
            #expect(error?.code == refusalCase.code, "\(refusalCase.label): \(error?.reasonCode ?? "accepted")")
        }
    }

    @Test func edgesThatAreAccepted() throws {
        let crowded: Level = try Self.base(base: 200, lenses: Self.crowdedLenses(extraPetal: false))
        #expect(crowded.settingCount == 995_328, "576 · 24 · 24 · 3 settings load")
        let floor: Level = try Self.base(base: 65)
        #expect(floor.base == 65, "base 65 leaves a radius floor of exactly 1")
        let strong: Lens = Self.lens(1, [1], 4, [4], 0, turns: true)
        let third: Lens = Self.lens(1, [1], 3, [3], 0, turns: true)
        let fourStrong: Level = try Self.base(base: 255, lenses: [strong, strong, strong, third])
        #expect(fourStrong.lenses.count == 4, "255 − 16 · 15 = 15 is a valid floor")
        var twelve: [Gate] = []
        for spoke in 12..<24 { twelve.append(Self.gate(spoke, 1, 511)) }
        var twentyFour: [Shard] = []
        for sector in 0..<24 { twentyFour.append(Self.shard(23 - sector, 511, 511)) }
        let full: Level = try Self.base(gates: twelve, shards: twentyFour, budget: 60)
        #expect(full.gates.count == 12 && full.shards.count == 24, "12 gates, 24 shards, budget 60")
        let sameSector: Level = try Self.base(shards: [Self.shard(6, 60, 64), Self.shard(6, 60, 65)])
        #expect(sameSector.shards.count == 2, "two bands in one sector are distinct shards")
        let fixedOnly: Level = try Self.base(lenses: Self.fixedLenses)
        #expect(fixedOnly.settingCount == 1 && !fixedOnly.certifiedImpossible, "nothing to turn loads unflagged")
        let flaggedByAmplitude: Level = try Self.base(lenses: [Self.lens(4, [4], 2, [1, 2], 10, turns: false)],
                                                      certifiedImpossible: true)
        #expect(flaggedByAmplitude.certifiedImpossible, "an amplitude dial is enough for the flag")
        let minimal: Level = try Self.base(id: String(repeating: "z", count: 32), base: 17,
                                           lenses: [Self.lens(6, [6], 1, [1], 23, turns: false)],
                                           gates: [Self.gate(0, 1, 1)], shards: [], budget: 1)
        #expect(minimal.id.count == 32 && minimal.base == 17, "the smallest disk")
    }

    // MARK: Decoding

    @Test func decodeRefusesEveryNonCanonicalOrUnknownForm() throws {
        let text: String = Self.smallText
        #expect(Self.decodeRefusal(text) == nil, "the canonical form decodes")
        let unreadable: E? = Self.decodeRefusal("not json")
        #expect(unreadable?.reasonCode == "r3-g09.encoding" && unreadable?.detail == "unreadable")
        #expect(Self.decodeRefusal("")?.detail == "unreadable")
        let newer: String = text.replacingOccurrences(of: "\"version\":1", with: "\"version\":2")
        #expect(Self.decodeRefusal(newer)?.reasonCode == "r3-g09.version")
        let newerWithoutBudget: String = newer.replacingOccurrences(of: "\"budget\":6,", with: "")
        #expect(Self.decodeRefusal(newerWithoutBudget)?.reasonCode == "r3-g09.version", "the version is read first")
        let noBudget: String = text.replacingOccurrences(of: "\"budget\":6,", with: "")
        #expect(Self.decodeRefusal(noBudget)?.detail == "unreadable", "a missing field")
        let stringBudget: String = text.replacingOccurrences(of: "\"budget\":6", with: "\"budget\":\"6\"")
        #expect(Self.decodeRefusal(stringBudget)?.detail == "unreadable", "a mistyped field")
        let budget: String = text.replacingOccurrences(of: "\"budget\":6", with: "\"budget\":61")
        #expect(Self.decodeRefusal(budget)?.reasonCode == "r3-g09.budget", "decoding re-checks the rules")
        let base: String = text.replacingOccurrences(of: "\"base\":72", with: "\"base\":256")
        #expect(Self.decodeRefusal(base)?.reasonCode == "r3-g09.base")
        let twist: String = text.replacingOccurrences(of: "\"twist\":10,", with: "\"twist\":24,")
        #expect(Self.decodeRefusal(twist)?.reasonCode == "r3-g09.twist")
        let shard: String = text.replacingOccurrences(of: "\"sector\":6", with: "\"sector\":24")
        #expect(Self.decodeRefusal(shard)?.reasonCode == "r3-g09.shard")
        let spaced: String = text.replacingOccurrences(of: "\"budget\":6", with: "\"budget\": 6")
        let noncanonical: E? = Self.decodeRefusal(spaced)
        #expect(noncanonical?.reasonCode == "r3-g09.encoding" && noncanonical?.detail == "noncanonical", "whitespace")
        let noLineFeed: String = String(text.dropLast())
        #expect(Self.decodeRefusal(noLineFeed)?.detail == "noncanonical", "no final LF")
        let crlf: String = String(text.dropLast()) + "\r\n"
        #expect(Self.decodeRefusal(crlf)?.detail == "noncanonical", "a CR LF ending")
        let extra: String = text.replacingOccurrences(of: "\"budget\":6,", with: "\"budget\":6,\"bonus\":1,")
        #expect(Self.decodeRefusal(extra)?.detail == "noncanonical", "an unknown key")
        let reordered: String = text.replacingOccurrences(of: "{\"hi\":64,\"lo\":60,\"sector\":6}",
                                                          with: "{\"lo\":60,\"hi\":64,\"sector\":6}")
        #expect(Self.decodeRefusal(reordered)?.detail == "noncanonical", "unsorted keys")
        let derived: String = text.replacingOccurrences(of: "\"petals\":1,\"twist\":23,",
                                                        with: "\"petals\":1,\"petalsAdjustable\":false,\"twist\":23,")
        #expect(Self.decodeRefusal(derived)?.detail == "noncanonical", "a derived field is not stored")
    }

    @Test func decodeKeepsTheCertifiedFlag() throws {
        let flagged: String = Self.smallText.replacingOccurrences(of: "\"certifiedImpossible\":false",
                                                                  with: "\"certifiedImpossible\":true")
        let decoded: Level = try Level.decode(Data(flagged.utf8))
        #expect(decoded.certifiedImpossible, "the flag round-trips")
        #expect(decoded.canonicalData() == Data(flagged.utf8))
        let plain: Level = try Self.fxSmall()
        #expect(decoded.fingerprint != plain.fingerprint, "the flag is part of the fingerprint")
        let single: Level = try Self.cxSingleLens()
        #expect(try Level.decode(single.canonicalData()) == single)
        let fixedFlagged: String = String(decoding: try Self.still().canonicalData(), as: UTF8.self)
            .replacingOccurrences(of: "\"certifiedImpossible\":false", with: "\"certifiedImpossible\":true")
        #expect(Self.decodeRefusal(fixedFlagged)?.reasonCode == "r3-g09.impossibleFlag", "nothing turns in pw-still")
    }
}
