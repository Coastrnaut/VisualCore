// StandingWaveGardenLevelTests — feature R03-G10-01 T-R03G1001-006 (FR-R03G1001-001 … 003, 005; SC-R03G1001-001,
// 002; data-model.md; plan §Fail-closed paths). The shared fixtures (`GardenFixtures`), the level ranges, ten fixed
// levels (1 … 4 walls, fixed and adjustable walls and modes, 1 … 12 seeds, 0 … 12 thorns, negative and
// zero-straddling windows) that round-trip byte for byte with pinned fingerprints, the canonical stored form (sorted
// keys, no whitespace, one LF), at least one refusal per `r3-g10.*` reason code in the validation order of the plan,
// the accepted edges, the control ids and the decode refusals for unreadable, newer-version, mistyped and
// non-canonical bytes.
//
// Fixtures: r03-g10-fx-small is the certified fixture of the spec; r03-g10-cx-one-mode (with `certifiedImpossible`)
// and r03-g10-cx-one-mode-tuned (bed 0's modes 1, 2) are counterexample 1; r03-g10-cx-thorn (fx-small with a thorn on
// seed 1, band 8 … 12, `certifiedImpossible`) is counterexample 3; the board of counterexample 2 is fx-small at walls
// 9 and 18. Six more levels (swg-still, swg-trough, swg-narrow, swg-three, swg-rest, swg-four) cover the ranges. Each
// fixture was checked before the run with an independent exact model of the rules (every setting enumerated,
// 2026-12-22): the setting counts of ``GardenFixtures/settingCounts`` and, for the field tests, the start judgements
// and solution counts.
//
// Pinning rule (tasks.md, Fixtures): a pinned value "RECORD" prints the computed fingerprint and records an issue; the
// lead pins the value after two host runs agree. The fixtures are shared with the field, play, puzzle and
// counterexample tests. Explicit types, plain loops, fixed values.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import StandingWaveGardenCore

/// The fixed levels shared by every test file of `StandingWaveGardenCoreTests`.
enum GardenFixtures {
    typealias Level = StandingWaveGardenLevel
    typealias E = StandingWaveGardenError

    // MARK: Building blocks

    /// The wall starting at `position` over `allowed`.
    static func wall(_ position: Int, _ allowed: [Int]) -> Level.Wall {
        Level.Wall(position: position, allowedPositions: allowed)
    }

    /// The bed starting at `mode` over `allowed` at `amplitude`.
    static func bed(_ mode: Int, _ allowed: [Int], _ amplitude: Int) -> Level.Bed {
        Level.Bed(mode: mode, allowedModes: allowed, amplitude: amplitude)
    }

    /// The seed at `position` with socket `lo` … `hi`.
    static func seed(_ position: Int, _ lo: Int, _ hi: Int) -> Level.Seed {
        Level.Seed(position: position, lo: lo, hi: hi)
    }

    /// The thorn on seed `seed` with band `lo` … `hi`.
    static func thorn(_ seed: Int, _ lo: Int, _ hi: Int) -> Level.Thorn {
        Level.Thorn(seed: seed, lo: lo, hi: hi)
    }

    // MARK: The certified fixture and the counterexamples

    /// The walls of r03-g10-fx-small: wall 0 at 8 of 6 … 10, wall 1 at 16 of 14 … 18.
    static let smallWalls: [Level.Wall] = [wall(8, [6, 7, 8, 9, 10]), wall(16, [14, 15, 16, 17, 18])]

    /// The beds of r03-g10-fx-small: modes 1 of 1, 2, 3 each; amplitudes 3, 2 and 4.
    static let smallBeds: [Level.Bed] = [bed(1, [1, 2, 3], 3), bed(1, [1, 2, 3], 2), bed(1, [1, 2, 3], 4)]

    /// The seeds of r03-g10-fx-small: 1 (40 … 44), 11 (20 … 24), 12 (28 … 32), 18 (50 … 54).
    static let smallSeeds: [Level.Seed] = [seed(1, 40, 44), seed(11, 20, 24), seed(12, 28, 32), seed(18, 50, 54)]

    /// The unique solution of r03-g10-fx-small: walls 9 and 17, modes 3, 1, 2 (heights 42, 22, 30, 52).
    static let fxSolution: GardenSetting = GardenSetting(walls: [9, 17], modes: [3, 1, 2])

    /// The board of counterexample 2: walls 9 and 18, modes 3, 1, 2 (seed 3 on wall 1).
    static let wallSeedBoard: GardenSetting = GardenSetting(walls: [9, 18], modes: [3, 1, 2])

    /// The unique solution of r03-g10-cx-one-mode-tuned: wall 8, modes 2 and 1.
    static let tunedSolution: GardenSetting = GardenSetting(walls: [8], modes: [2, 1])

    /// r03-g10-fx-small (the certified fixture): width 24, budget 6, no thorn. 675 settings; only walls 9, 17 with
    /// modes 3, 1, 2 solves; the start heights are 18, 30, 32, 44 and the start is seedOutsideSocket(0, 18).
    static func fxSmall() throws(E) -> Level {
        try Level(id: "r03-g10-fx-small", width: 24, walls: smallWalls, beds: smallBeds, seeds: smallSeeds, budget: 6)
    }

    /// The beds of counterexample 1 with bed 0's allowed modes `first`: amplitudes 4 and 4, bed 1 modes 1, 2.
    static func oneModeBeds(_ first: [Int]) -> [Level.Bed] {
        [bed(1, first, 4), bed(1, [1, 2], 4)]
    }

    /// The seeds of counterexample 1: positions 2 and 10, both with socket 62 … 64 (a full crest).
    static let oneModeSeeds: [Level.Seed] = [seed(2, 62, 64), seed(10, 62, 64)]

    /// r03-g10-cx-one-mode (counterexample 1): width 12, one wall at 6 of 4 … 8, bed 0 mode 1 (fixed), bed 1 modes 1,
    /// 2. All 10 settings are refuted, so it carries `certifiedImpossible`; its start reads seedOutsideSocket(0, 56).
    static func cxOneMode() throws(E) -> Level {
        try Level(id: "r03-g10-cx-one-mode", width: 12, walls: [wall(6, [4, 5, 6, 7, 8])], beds: oneModeBeds([1]),
                  seeds: oneModeSeeds, budget: 6, certifiedImpossible: true)
    }

    /// r03-g10-cx-one-mode-tuned: counterexample 1 with bed 0's modes 1, 2. 20 settings; only wall 8 with modes 2, 1
    /// solves, 3 moves from the start.
    static func cxOneModeTuned() throws(E) -> Level {
        try Level(id: "r03-g10-cx-one-mode-tuned", width: 12, walls: [wall(6, [4, 5, 6, 7, 8])],
                  beds: oneModeBeds([1, 2]), seeds: oneModeSeeds, budget: 6)
    }

    /// r03-g10-cx-thorn (counterexample 3): r03-g10-fx-small with one thorn on seed 1, band 8 … 12, carrying
    /// `certifiedImpossible`. At the fixture's solution it reads thornSnagged(0, 0, 22); none of 675 settings solves.
    static func cxThorn() throws(E) -> Level {
        try Level(id: "r03-g10-cx-thorn", width: 24, walls: smallWalls, beds: smallBeds, seeds: smallSeeds,
                  thorns: [thorn(1, 8, 12)], budget: 6, certifiedImpossible: true)
    }

    // MARK: Six more levels

    /// swg-still: width 8, one fixed wall at 4, two fixed beds (mode 1, amplitude 1), one seed at 2 (16 … 16),
    /// budget 1. One setting: the seed sits at 16, solved.
    static func still() throws(E) -> Level {
        try Level(id: "swg-still", width: 8, walls: [wall(4, [4])], beds: [bed(1, [1], 1), bed(1, [1], 1)],
                  seeds: [seed(2, 16, 16)], budget: 1)
    }

    /// swg-trough: width 16, one wall at 8 of 6 … 10, bed 0 mode 2 of 1, 2, 3 (amplitude 2), bed 1 mode 2 fixed
    /// (amplitude 3); seeds 3 (−14 … −10), 12 (−2 … 2), 14 (−50 … −46); a thorn on seed 0, band 1 … 5; budget 4.
    /// 15 settings; only wall 8 with modes 3, 2 solves (heights −12, 0, −48: troughs and a node).
    static func trough() throws(E) -> Level {
        try Level(id: "swg-trough", width: 16, walls: [wall(8, [6, 7, 8, 9, 10])],
                  beds: [bed(2, [1, 2, 3], 2), bed(2, [2], 3)],
                  seeds: [seed(3, -14, -10), seed(12, -2, 2), seed(14, -50, -46)], thorns: [thorn(0, 1, 5)],
                  budget: 4)
    }

    /// swg-narrow: width 8, walls at 3 of 2, 3 and at 5 of 5, 6 (beds of 2 cells), bed modes 1 of 1, 2, 3
    /// (amplitude 1), 1 fixed (amplitude 2), 1 of 1, 2 (amplitude 3); seeds 1 (−2 … 2), 4 (26 … 30), 7 (−1 … 1); a
    /// thorn on seed 1, band −10 … −5; budget 5. 24 settings; only walls 3, 6 with modes 3, 1, 2 solves.
    static func narrow() throws(E) -> Level {
        try Level(id: "swg-narrow", width: 8, walls: [wall(3, [2, 3]), wall(5, [5, 6])],
                  beds: [bed(1, [1, 2, 3], 1), bed(1, [1], 2), bed(1, [1, 2], 3)],
                  seeds: [seed(1, -2, 2), seed(4, 26, 30), seed(7, -1, 1)], thorns: [thorn(1, -10, -5)], budget: 5)
    }

    /// swg-three: width 40, walls at 10 of 8 … 12, 20 (fixed) and 30 of 28 … 32; beds mode 1 of 1, 2 (amplitude 2),
    /// 3 fixed (1), 2 of 1 … 4 (3), 1 fixed (4); six seeds (seed 3 stands on the fixed wall), three thorns; budget 20.
    /// 200 settings; only walls 9, 20, 31 with modes 2, 3, 4, 1 solves.
    static func three() throws(E) -> Level {
        let walls: [Level.Wall] = [wall(10, [8, 9, 10, 11, 12]), wall(20, [20]), wall(30, [28, 29, 30, 31, 32])]
        let beds: [Level.Bed] = [bed(1, [1, 2], 2), bed(3, [3], 1), bed(2, [1, 2, 3, 4], 3), bed(1, [1], 4)]
        let seeds: [Level.Seed] = [seed(4, 11, 13), seed(10, 12, 14), seed(15, -16, -14), seed(20, -1, 1),
                                   seed(26, 23, 25), seed(35, 62, 64)]
        let thorns: [Level.Thorn] = [thorn(1, 20, 30), thorn(2, -20, -16), thorn(4, -10, -1)]
        return try Level(id: "swg-three", width: 40, walls: walls, beds: beds, seeds: seeds, thorns: thorns,
                         budget: 20)
    }

    /// swg-rest: width 20, one wall at 10 of 8 … 12, bed 0 mode 1 of 1 … 4 (amplitude 4), bed 1 mode 1 of 1, 2
    /// (amplitude 1); seeds 5 (−2 … 2) and 15 (−1 … 1) must rest; a thorn on seed 0, band 3 … 10; budget 8. 40
    /// settings; two solve (wall 10 with modes 2, 2 and 4, 2: the same heights from two settings).
    static func rest() throws(E) -> Level {
        try Level(id: "swg-rest", width: 20, walls: [wall(10, [8, 9, 10, 11, 12])],
                  beds: [bed(1, [1, 2, 3, 4], 4), bed(1, [1, 2], 1)], seeds: [seed(5, -2, 2), seed(15, -1, 1)],
                  thorns: [thorn(0, 3, 10)], budget: 8)
    }

    /// The twelve seeds of swg-four.
    static let fourSeeds: [Level.Seed] = [seed(5, 10, 64), seed(12, -64, 64), seed(20, -40, -10), seed(26, -5, 5),
                                          seed(33, 0, 0), seed(40, 1, 64), seed(47, -64, -1), seed(54, -64, 64),
                                          seed(61, 20, 40), seed(68, -20, 20), seed(80, 30, 64), seed(90, -64, 0)]

    /// The twelve thorns of swg-four (one per seed; thorn 8's band contains 0).
    static let fourThorns: [Level.Thorn] = [thorn(0, 1, 5), thorn(1, -64, -60), thorn(2, -8, -1), thorn(3, 60, 64),
                                            thorn(4, -1, 1), thorn(5, -30, -20), thorn(6, 10, 12), thorn(7, 0, 0),
                                            thorn(8, -64, 64), thorn(9, 5, 9), thorn(10, -3, -2),
                                            thorn(11, 40, 50)]

    /// swg-four: width 96, four walls of nine positions each (10 … 18, 30 … 38, 50 … 58, 70 … 78), bed 0 mode 1 of
    /// 1 … 6, beds 1 … 3 fixed, bed 4 mode 2 of 1, 2, 3; 12 seeds, 12 thorns; budget 60. 118,098 settings (more than
    /// the digest's 4,096 boards); the start is seedOutsideSocket(2, 15).
    static func four() throws(E) -> Level {
        let walls: [Level.Wall] = [wall(14, Array(10...18)), wall(34, Array(30...38)), wall(54, Array(50...58)),
                                   wall(74, Array(70...78))]
        let beds: [Level.Bed] = [bed(1, [1, 2, 3, 4, 5, 6], 4), bed(2, [2], 1), bed(4, [4], 2), bed(3, [3], 3),
                                 bed(2, [1, 2, 3], 4)]
        return try Level(id: "swg-four", width: 96, walls: walls, beds: beds, seeds: fourSeeds, thorns: fourThorns,
                         budget: 60)
    }

    /// The ten fixed levels, in pin order.
    static func fixtures() throws(E) -> [Level] {
        try [fxSmall(), cxOneMode(), cxOneModeTuned(), cxThorn(), still(), trough(), narrow(), three(), rest(),
             four()]
    }

    /// The ids of ``fixtures()``, in order.
    static let ids: [String] = ["r03-g10-fx-small", "r03-g10-cx-one-mode", "r03-g10-cx-one-mode-tuned",
                                "r03-g10-cx-thorn", "swg-still", "swg-trough", "swg-narrow", "swg-three", "swg-rest",
                                "swg-four"]

    /// The setting count of each of ``fixtures()``, in fixture order, from the independent model.
    static let settingCounts: [Int] = [675, 10, 20, 675, 1, 15, 24, 200, 40, 118_098]
}

@Suite struct StandingWaveGardenLevelTests {
    typealias Level = StandingWaveGardenLevel
    typealias E = StandingWaveGardenError
    typealias F = GardenFixtures

    // MARK: Pinned values (RECORD: the lead fills these in after two agreeing host runs)

    /// The pinned fingerprints of ``GardenFixtures/fixtures()``, in order. "RECORD" until the lead pins the values
    /// printed by two agreeing host runs; the test records an issue while a value is "RECORD".
    static let pinnedFingerprints: [String] = [
        "e809b1050210d8f0eb69f71e134c8d92e185fe907697cf97667fe943129b051c", // r03-g10-fx-small
        "7a1d15579751df36a8a40280edf23e2450a06412dc6f5d5808eb551428dc0f95", // r03-g10-cx-one-mode
        "c6d55fbf523021a22bb82545b47cebc83c4f528aa8852341bd7416a69d384cf9", // r03-g10-cx-one-mode-tuned
        "88f1271f954912f4a52df8f606f63502039d04e8d537d47316bd89314aee2355", // r03-g10-cx-thorn
        "8449aa4911d4a611db59365868510e6ed03cc46ab6dd8f75e5a0f06a57fabfcf", // swg-still
        "5f9db1459cd584ce2b997561b689fa85ac3f2fd9d9f64fc73018b20063c0e306", // swg-trough
        "1e1839546f6f256b5ae16d0011770720cd5df12a9cb76d7b61901f2ecadf6281", // swg-narrow
        "37f472b594e6fb2cb613d7ba6312803d43fd74983a9f638bbd4395d205a21e39", // swg-three
        "8b781827df935adec51a028c48efda146207bba3e93079d04ca788c78413f51d", // swg-rest
        "5c83b6b948e01309aa456f95b14518f8f84d7e60b1ab3db33d8744ede390d61c", // swg-four
    ]

    // MARK: Refusal helpers

    /// The r03-g10-fx-small level with the given arguments replaced.
    static func base(version: Int = 1, id: String = "swg-base", width: Int = 24, walls: [Level.Wall]? = nil,
                     beds: [Level.Bed]? = nil, seeds: [Level.Seed]? = nil, thorns: [Level.Thorn] = [],
                     budget: Int = 6, certifiedImpossible: Bool = false) throws(E) -> Level {
        try Level(version: version, id: id, width: width, walls: walls ?? F.smallWalls, beds: beds ?? F.smallBeds,
                  seeds: seeds ?? F.smallSeeds, thorns: thorns, budget: budget,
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

    /// A refusal case that replaces the base walls.
    static func wallCase(_ label: String, _ walls: [Level.Wall], _ code: E.Code) -> Refusal {
        Refusal(label: label, code: code, build: { () throws(E) -> Level in try Self.base(walls: walls) })
    }

    /// A refusal case that replaces the base beds.
    static func bedCase(_ label: String, _ beds: [Level.Bed], _ code: E.Code) -> Refusal {
        Refusal(label: label, code: code, build: { () throws(E) -> Level in try Self.base(beds: beds) })
    }

    /// A refusal case that replaces bed 0 of the base beds.
    static func firstBedCase(_ label: String, _ first: Level.Bed, _ code: E.Code) -> Refusal {
        bedCase(label, [first, F.smallBeds[1], F.smallBeds[2]], code)
    }

    /// A refusal case that replaces the base seeds.
    static func seedCase(_ label: String, _ seeds: [Level.Seed], _ code: E.Code) -> Refusal {
        Refusal(label: label, code: code, build: { () throws(E) -> Level in try Self.base(seeds: seeds) })
    }

    /// A refusal case that replaces the base thorns (on the fixture's four seeds and width 24 unless `seeds` and
    /// `width` are given).
    static func thornCase(_ label: String, _ thorns: [Level.Thorn], _ code: E.Code, seeds: [Level.Seed]? = nil,
                          width: Int = 24) -> Refusal {
        Refusal(label: label, code: code,
                build: { () throws(E) -> Level in try Self.base(width: width, seeds: seeds, thorns: thorns) })
    }

    /// Four walls of ten positions each on width 96 (2 … 11, 13 … 22, 24 … 33, 35 … 44): 10,000 wall settings.
    static let crowdedWalls: [Level.Wall] = [F.wall(2, Array(2...11)), F.wall(13, Array(13...22)),
                                             F.wall(24, Array(24...33)), F.wall(35, Array(35...44))]

    /// Five beds over `crowdedWalls`: beds 0 and 1 of five modes, bed 2 of `lastModes` modes, beds 3 and 4 fixed.
    /// With 4 modes on bed 2 the level has exactly 1,000,000 settings, with 5 modes 1,250,000.
    static func crowdedBeds(lastModes: Int) -> [Level.Bed] {
        [F.bed(1, [1, 2, 3, 4, 5], 1), F.bed(1, [1, 2, 3, 4, 5], 1), F.bed(1, Array(1...lastModes), 1),
         F.bed(1, [1], 1), F.bed(1, [1], 1)]
    }

    /// Two fixed walls and three fixed beds (nothing moves).
    static let fixedWalls: [Level.Wall] = [F.wall(8, [8]), F.wall(16, [16])]
    /// Three fixed beds.
    static let fixedBeds: [Level.Bed] = [F.bed(1, [1], 3), F.bed(1, [1], 2), F.bed(1, [1], 4)]

    // MARK: Ranges

    @Test func rangesAndConstants() {
        #expect(Level.schemaVersion == 1)
        #expect(Level.halfTurnSteps == 24)
        #expect(Level.tableScale == 16)
        #expect(Level.maxSettings == 1_000_000)
        #expect(Level.maxIDLength == 32)
        #expect(Level.widthRange == 8...96)
        #expect(Level.wallRange == 1...4)
        #expect(Level.minimumBedLength == 2)
        #expect(Level.modeRange == 1...6)
        #expect(Level.amplitudeRange == 1...4)
        #expect(Level.seedRange == 1...12)
        #expect(Level.maxThorns == 12)
        #expect(Level.heightRange == -64...64)
        #expect(Level.budgetRange == 1...60)
        let error: E = E(.window, detail: "seed 1")
        #expect(error.reasonCode == "r3-g10.window" && error.detail == "seed 1", "the code is prefixed")
        let coded: any ReasonCodedError = error
        #expect(coded.reasonCode == "r3-g10.window", "the error conforms to ReasonCodedError")
        #expect(E.Code.allCases.count == 17, "16 load-time codes and encoding")
        let fixedWall: Level.Wall = F.wall(8, [8])
        let movingWall: Level.Wall = F.wall(8, [7, 8])
        let fixedBed: Level.Bed = F.bed(2, [2], 1)
        let ringBed: Level.Bed = F.bed(2, [1, 2], 1)
        #expect(!fixedWall.isAdjustable && movingWall.isAdjustable)
        #expect(!fixedBed.isAdjustable && ringBed.isAdjustable)
    }

    @Test func startSettingAndSettingCounts() throws {
        let levels: [Level] = try F.fixtures()
        #expect(levels.count == F.ids.count)
        #expect(levels[0].startSetting == GardenSetting(walls: [8, 16], modes: [1, 1, 1]))
        #expect(levels[0].startSetting.line == "w=8,16;m=1,1,1")
        #expect(levels[1].startSetting.line == "w=6;m=1,1")
        #expect(levels[9].startSetting.line == "w=14,34,54,74;m=1,2,4,3,2", "fixed dials are part of the setting")
        #expect(F.fxSolution.line == "w=9,17;m=3,1,2")
        #expect(levels[1].certifiedImpossible && levels[3].certifiedImpossible && !levels[0].certifiedImpossible)
        for index in 0..<levels.count {
            #expect(levels[index].id == F.ids[index])
            #expect(levels[index].settingCount == F.settingCounts[index], "\(levels[index].id) settings")
        }
        #expect(levels[0].settingCount == 3 * 5 * 3 * 5 * 3, "3 · 5 · 3 · 5 · 3 = 675")
        #expect(levels[9].settingCount == 6 * 9 * 9 * 9 * 9 * 3, "6 · 9⁴ · 3 = 118,098")
    }

    // MARK: Round trips and fingerprints

    @Test func tenLevelsRoundTripByteForByte() throws {
        let levels: [Level] = try F.fixtures()
        #expect(levels.count == 10)
        var wallCounts: Set<Int> = []
        var seedCounts: Set<Int> = []
        var thornCounts: Set<Int> = []
        var fixedDials: Int = 0
        var movingDials: Int = 0
        var negativeWindows: Int = 0
        var straddlingWindows: Int = 0
        var seen: Set<String> = []
        for index in 0..<levels.count {
            let level: Level = levels[index]
            wallCounts.insert(level.walls.count)
            seedCounts.insert(level.seeds.count)
            thornCounts.insert(level.thorns.count)
            for item in level.walls {
                if item.isAdjustable { movingDials += 1 } else { fixedDials += 1 }
            }
            for item in level.beds {
                if item.isAdjustable { movingDials += 1 } else { fixedDials += 1 }
            }
            for item in level.seeds {
                if item.hi < 0 { negativeWindows += 1 }
                if item.lo < 0 && item.hi > 0 { straddlingWindows += 1 }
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
                print("StandingWaveGardenLevelTests pin \(index) \(level.id): \(level.fingerprint)")
                Issue.record("fingerprint of \(level.id) not pinned yet: \(level.fingerprint)")
            } else {
                #expect(level.fingerprint == pinned, "pinned fingerprint of \(level.id)")
            }
        }
        #expect(seen.count == 10, "ten distinct fingerprints")
        #expect(wallCounts == [1, 2, 3, 4], "1 … 4 walls")
        #expect(seedCounts.contains(1) && seedCounts.contains(12), "1 … 12 seeds")
        #expect(thornCounts.contains(0) && thornCounts.contains(12), "0 … 12 thorns")
        #expect(fixedDials > 0 && movingDials > 0, "fixed and adjustable walls and modes")
        #expect(negativeWindows > 0 && straddlingWindows > 0, "negative and zero-straddling windows")
    }

    /// The canonical text of r03-g10-fx-small.
    static let smallText: String = "{"
        + "\"beds\":[{\"allowedModes\":[1,2,3],\"amplitude\":3,\"mode\":1},"
        + "{\"allowedModes\":[1,2,3],\"amplitude\":2,\"mode\":1},"
        + "{\"allowedModes\":[1,2,3],\"amplitude\":4,\"mode\":1}],"
        + "\"budget\":6,\"certifiedImpossible\":false,\"id\":\"r03-g10-fx-small\","
        + "\"seeds\":[{\"hi\":44,\"lo\":40,\"position\":1},{\"hi\":24,\"lo\":20,\"position\":11},"
        + "{\"hi\":32,\"lo\":28,\"position\":12},{\"hi\":54,\"lo\":50,\"position\":18}],"
        + "\"thorns\":[],\"version\":1,"
        + "\"walls\":[{\"allowedPositions\":[6,7,8,9,10],\"position\":8},"
        + "{\"allowedPositions\":[14,15,16,17,18],\"position\":16}],"
        + "\"width\":24}\n"

    @Test func storedFormIsSortedCompactJSON() throws {
        let level: Level = try F.fxSmall()
        let text: String = String(decoding: level.canonicalData(), as: UTF8.self)
        #expect(text == Self.smallText)
        #expect(try Level.decode(Data(Self.smallText.utf8)) == level)
        #expect(level.fingerprint == StableHash.sha256Hex(Array(Self.smallText.utf8)), "SHA-256 of the stored bytes")
        let flagged: String = String(decoding: try F.cxThorn().canonicalData(), as: UTF8.self)
        #expect(flagged.contains("\"certifiedImpossible\":true"))
        #expect(flagged.contains("\"thorns\":[{\"hi\":12,\"lo\":8,\"seed\":1}]"))
        let trough: String = String(decoding: try F.trough().canonicalData(), as: UTF8.self)
        #expect(trough.contains("{\"hi\":-10,\"lo\":-14,\"position\":3}"), "negative windows are plain integers")
    }

    @Test func partsCodeAsTheirStoredForm() throws {
        let encoder: JSONEncoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let wall: Level.Wall = F.wall(6, [6, 7])
        let wallText: String = String(decoding: try encoder.encode(wall), as: UTF8.self)
        #expect(wallText == "{\"allowedPositions\":[6,7],\"position\":6}", "the derived flag is not stored")
        #expect(try JSONDecoder().decode(Level.Wall.self, from: Data(wallText.utf8)) == wall)
        let bed: Level.Bed = F.bed(3, [1, 3], 2)
        #expect(String(decoding: try encoder.encode(bed), as: UTF8.self)
                == "{\"allowedModes\":[1,3],\"amplitude\":2,\"mode\":3}")
        let seed: Level.Seed = F.seed(3, -14, -10)
        #expect(String(decoding: try encoder.encode(seed), as: UTF8.self) == "{\"hi\":-10,\"lo\":-14,\"position\":3}")
        let thorn: Level.Thorn = F.thorn(0, 1, 5)
        #expect(String(decoding: try encoder.encode(thorn), as: UTF8.self) == "{\"hi\":5,\"lo\":1,\"seed\":0}")
        let setting: GardenSetting = F.fxSolution
        #expect(String(decoding: try encoder.encode(setting), as: UTF8.self) == "{\"modes\":[3,1,2],\"walls\":[9,17]}")
        #expect(GardenSetting(walls: [], modes: [1]).line == "w=;m=1")
        let dial: GardenDial = .mode(bed: 2)
        #expect(try JSONDecoder().decode(GardenDial.self, from: try encoder.encode(dial)) == dial)
        let wallDial: GardenDial = .wall(index: 1)
        #expect(try JSONDecoder().decode(GardenDial.self, from: try encoder.encode(wallDial)) == wallDial)
    }

    @Test func controlIDsAreCanonical() {
        #expect(GardenDial.mode(bed: 0).controlID == "bed0.mode")
        #expect(GardenDial.wall(index: 3).controlID == "wall3.position")
        #expect(GardenDial(controlID: "bed4.mode") == .mode(bed: 4))
        #expect(GardenDial(controlID: "wall0.position") == .wall(index: 0))
        #expect(GardenDial(controlID: "wall12.position") == .wall(index: 12), "existence is the level's question")
        #expect(GardenDial(controlID: "bed10.mode")?.controlID == "bed10.mode")
        let refused: [String] = ["wall-1.position", "wall01.position", "bed00.mode", "bed+1.mode", "bed0.colour",
                                 "bed0.position", "wall0.mode", "bed.mode", "wall.position", "bed0", "wall0.",
                                 "Bed0.mode", "bed0.mode.x", "bed 0.mode", "lens0.petals", ""]
        for text in refused {
            #expect(GardenDial(controlID: text) == nil, "\(text)")
        }
    }

    // MARK: Refusals

    /// Version, id, width, wall and bed refusals.
    static func shapeRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        cases.append(Refusal(label: "version 2", code: .version,
                             build: { () throws(E) -> Level in try Self.base(version: 2) }))
        cases.append(Refusal(label: "version 0", code: .version,
                             build: { () throws(E) -> Level in try Self.base(version: 0) }))
        cases.append(Refusal(label: "id not a slug", code: .id,
                             build: { () throws(E) -> Level in try Self.base(id: "Swg_01") }))
        cases.append(Refusal(label: "empty id", code: .id, build: { () throws(E) -> Level in try Self.base(id: "") }))
        let long: String = String(repeating: "a", count: 33)
        cases.append(Refusal(label: "id of 33", code: .id, build: { () throws(E) -> Level in try Self.base(id: long) }))
        cases.append(Refusal(label: "width 7", code: .width,
                             build: { () throws(E) -> Level in try Self.base(width: 7) }))
        cases.append(Refusal(label: "width 97", code: .width,
                             build: { () throws(E) -> Level in try Self.base(width: 97) }))
        cases.append(wallCase("0 walls", [], .wallCount))
        let five: [Level.Wall] = [F.wall(4, [4]), F.wall(8, [8]), F.wall(12, [12]), F.wall(16, [16]),
                                  F.wall(20, [20])]
        cases.append(wallCase("5 walls", five, .wallCount))
        cases.append(wallCase("unsorted", [F.wall(8, [6, 8, 7]), F.smallWalls[1]], .wall))
        cases.append(wallCase("repeated", [F.wall(8, [6, 8, 8]), F.smallWalls[1]], .wall))
        cases.append(wallCase("missing the start", [F.wall(8, [6, 7, 9]), F.smallWalls[1]], .wall))
        cases.append(wallCase("no allowed position", [F.wall(8, []), F.smallWalls[1]], .wall))
        cases.append(wallCase("an entry below 2", [F.wall(8, [1, 8]), F.smallWalls[1]], .wall))
        cases.append(wallCase("an entry above width − 2", [F.smallWalls[0], F.wall(16, [16, 23])], .wall))
        cases.append(wallCase("within 1 cell of the previous wall", [F.smallWalls[0], F.wall(16, [11, 16])], .wall))
        cases.append(bedCase("2 beds for 2 walls", [F.smallBeds[0], F.smallBeds[1]], .bedCount))
        cases.append(bedCase("4 beds for 2 walls", F.smallBeds + [F.smallBeds[0]], .bedCount))
        cases.append(firstBedCase("mode 0", F.bed(0, [0, 1], 3), .mode))
        cases.append(firstBedCase("mode 7", F.bed(7, [1, 7], 3), .mode))
        cases.append(firstBedCase("modes unsorted", F.bed(1, [2, 1], 3), .mode))
        cases.append(firstBedCase("modes repeated", F.bed(1, [1, 1, 2], 3), .mode))
        cases.append(firstBedCase("mode 7 allowed", F.bed(1, [1, 7], 3), .mode))
        cases.append(firstBedCase("modes miss the start", F.bed(1, [2, 3], 3), .mode))
        cases.append(firstBedCase("no allowed mode", F.bed(1, [], 3), .mode))
        cases.append(firstBedCase("amplitude 0", F.bed(1, [1, 2, 3], 0), .amplitude))
        cases.append(firstBedCase("amplitude 5", F.bed(1, [1, 2, 3], 5), .amplitude))
        return cases
    }

    /// Seed, window, thorn, budget, settings and impossible-flag refusals.
    static func contentRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        cases.append(seedCase("0 seeds", [], .seedCount))
        var thirteen: [Level.Seed] = []
        for position in 1...13 { thirteen.append(F.seed(position, -64, 64)) }
        cases.append(seedCase("13 seeds", thirteen, .seedCount))
        cases.append(seedCase("position 0", [F.seed(0, 0, 0)], .seedOrder))
        cases.append(seedCase("position width", [F.seed(24, 0, 0)], .seedOrder))
        cases.append(seedCase("equal positions", [F.seed(5, 0, 0), F.seed(5, 0, 0)], .seedOrder))
        cases.append(seedCase("decreasing positions", [F.seed(11, 20, 24), F.seed(1, 40, 44)], .seedOrder))
        cases.append(seedCase("window lo > hi", [F.seed(1, 44, 40)], .window))
        cases.append(seedCase("window lo −65", [F.seed(1, -65, 0)], .window))
        cases.append(seedCase("window hi 65", [F.seed(1, 0, 65)], .window))
        var thirteenThorns: [Level.Thorn] = []
        for index in 0..<13 { thirteenThorns.append(F.thorn(index % 4, index, index)) }
        cases.append(thornCase("13 thorns", thirteenThorns, .thornCount))
        cases.append(thornCase("a thorn on seed 12 of 12", [F.thorn(12, 0, 1)], .thorn, seeds: F.fourSeeds,
                               width: 96))
        cases.append(thornCase("a thorn on seed −1", [F.thorn(-1, 0, 1)], .thorn))
        cases.append(thornCase("an inverted band", [F.thorn(1, 12, 8)], .thorn))
        cases.append(thornCase("a band below −64", [F.thorn(1, -65, 8)], .thorn))
        cases.append(thornCase("a band above 64", [F.thorn(1, 8, 65)], .thorn))
        cases.append(thornCase("a repeated thorn", [F.thorn(1, 8, 12), F.thorn(0, 1, 2), F.thorn(1, 8, 12)], .thorn))
        cases.append(Refusal(label: "budget 0", code: .budget,
                             build: { () throws(E) -> Level in try Self.base(budget: 0) }))
        cases.append(Refusal(label: "budget 61", code: .budget,
                             build: { () throws(E) -> Level in try Self.base(budget: 61) }))
        cases.append(Refusal(label: "1,250,000 settings", code: .settings,
                             build: { () throws(E) -> Level in
                                 try Self.base(width: 96, walls: Self.crowdedWalls,
                                               beds: Self.crowdedBeds(lastModes: 5))
                             }))
        cases.append(Refusal(label: "certifiedImpossible with nothing to move", code: .impossibleFlag,
                             build: { () throws(E) -> Level in
                                 try Self.base(walls: Self.fixedWalls, beds: Self.fixedBeds,
                                               certifiedImpossible: true)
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
            #expect(error?.reasonCode == "r3-g10." + refusalCase.code.rawValue, "\(refusalCase.label)")
            if error?.code == refusalCase.code { codes.insert(refusalCase.code) }
            count += 1
        }
        #expect(count >= 16, "at least 16 refusals")
        var expected: Set<E.Code> = Set(E.Code.allCases)
        expected.remove(.encoding)
        #expect(expected.count == 16)
        #expect(codes == expected, "every load-time reason code (16) is exercised")
    }

    /// Cases with two or more bad values: the first in the validation order of the plan wins.
    static func orderRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        cases.append(Refusal(label: "version before id", code: .version,
                             build: { () throws(E) -> Level in try Self.base(version: 2, id: "Bad") }))
        cases.append(Refusal(label: "id before width", code: .id,
                             build: { () throws(E) -> Level in try Self.base(id: "Bad", width: 7) }))
        cases.append(Refusal(label: "width before the wall count", code: .width,
                             build: { () throws(E) -> Level in try Self.base(width: 7, walls: []) }))
        cases.append(Refusal(label: "the wall count before the beds", code: .wallCount,
                             build: { () throws(E) -> Level in try Self.base(walls: [], beds: []) }))
        cases.append(Refusal(label: "the walls before the bed count", code: .wall,
                             build: { () throws(E) -> Level in
                                 try Self.base(walls: [F.wall(8, [9]), F.smallWalls[1]], beds: [])
                             }))
        cases.append(Refusal(label: "the bed count before a bed", code: .bedCount,
                             build: { () throws(E) -> Level in
                                 try Self.base(beds: [F.bed(0, [1], 0), F.bed(0, [1], 0)])
                             }))
        cases.append(firstBedCase("mode before amplitude in one bed", F.bed(9, [1], 9), .mode))
        cases.append(firstBedCase("allowed modes before amplitude in one bed", F.bed(1, [2, 1], 9), .mode))
        cases.append(bedCase("bed 0's amplitude before bed 1's mode (bed by bed)",
                             [F.bed(1, [1], 5), F.bed(7, [7], 1), F.smallBeds[2]], .amplitude))
        cases.append(Refusal(label: "the beds before the seed count", code: .mode,
                             build: { () throws(E) -> Level in
                                 try Self.base(beds: [F.bed(7, [7], 1), F.smallBeds[1], F.smallBeds[2]], seeds: [])
                             }))
        cases.append(seedCase("seed order (seed 2) before window (seed 1)",
                              [F.seed(1, 40, 44), F.seed(11, 24, 20), F.seed(5, 28, 32)], .seedOrder))
        cases.append(Refusal(label: "window before the thorn count", code: .window,
                             build: { () throws(E) -> Level in
                                 var many: [Level.Thorn] = []
                                 for index in 0..<13 { many.append(F.thorn(0, index, index)) }
                                 return try Self.base(seeds: [F.seed(1, 44, 40)], thorns: many)
                             }))
        cases.append(Refusal(label: "the thorn count before a thorn's seed", code: .thornCount,
                             build: { () throws(E) -> Level in
                                 var many: [Level.Thorn] = []
                                 for index in 0..<13 { many.append(F.thorn(9, index, index)) }
                                 return try Self.base(thorns: many)
                             }))
        cases.append(Refusal(label: "a thorn before the budget", code: .thorn,
                             build: { () throws(E) -> Level in try Self.base(thorns: [F.thorn(4, 0, 1)], budget: 0) }))
        cases.append(Refusal(label: "the budget before the settings", code: .budget,
                             build: { () throws(E) -> Level in
                                 try Self.base(width: 96, walls: Self.crowdedWalls,
                                               beds: Self.crowdedBeds(lastModes: 5), budget: 0)
                             }))
        cases.append(Refusal(label: "the settings with the impossible flag set", code: .settings,
                             build: { () throws(E) -> Level in
                                 try Self.base(width: 96, walls: Self.crowdedWalls,
                                               beds: Self.crowdedBeds(lastModes: 5), certifiedImpossible: true)
                             }))
        return cases
    }

    @Test func refusalsFollowTheValidationOrder() {
        for refusalCase in Self.orderRefusals() {
            let error: E? = Self.refusal(refusalCase.build)
            #expect(error?.code == refusalCase.code, "\(refusalCase.label): \(error?.reasonCode ?? "accepted")")
        }
        let walls: [Level.Wall] = [F.wall(8, [7, 9]), F.wall(30, [30])]
        let first: E? = Self.refusal({ () throws(E) -> Level in try Self.base(walls: walls) })
        #expect(first?.code == .wall && first?.detail.hasPrefix("wall 0 ") == true, "wall 0 before wall 1")
        let accepted: Level? = try? Self.base(width: 96, seeds: F.fourSeeds, thorns: [F.thorn(11, 0, 1)])
        #expect(accepted?.thorns.count == 1, "a thorn on seed 11 of 12 loads")
    }

    @Test func edgesThatAreAccepted() throws {
        let crowded: Level = try Self.base(width: 96, walls: Self.crowdedWalls, beds: Self.crowdedBeds(lastModes: 4))
        #expect(crowded.settingCount == 1_000_000, "10⁴ · 5 · 5 · 4 settings load")
        let tight: Level = try Self.base(walls: [F.smallWalls[0], F.wall(12, [12, 22])])
        #expect(tight.walls[1].allowedPositions == [12, 22], "2 cells after the previous wall and width − 2 are valid")
        let low: Level = try Self.base(walls: [F.wall(2, [2, 3]), F.smallWalls[1]])
        #expect(low.walls[0].position == 2, "a wall at 2 leaves a bed of 2 cells")
        let narrow: Level = try Self.base(width: 8, walls: [F.wall(2, [2]), F.wall(4, [4])],
                                          seeds: [F.seed(1, 0, 0), F.seed(7, 0, 0)])
        #expect(narrow.width == 8 && narrow.walls.allSatisfy { $0.allowedPositions.count == 1 },
                "the narrowest garden, its walls fixed")
        var twelve: [Level.Seed] = []
        for position in 1...12 { twelve.append(F.seed(position, -64, 64)) }
        var twelveThorns: [Level.Thorn] = []
        for index in 0..<12 { twelveThorns.append(F.thorn(11 - index, 64, 64)) }
        let full: Level = try Self.base(seeds: twelve, thorns: twelveThorns, budget: 60)
        #expect(full.seeds.count == 12 && full.thorns.count == 12, "12 seeds, 12 thorns, budget 60")
        let edge: Level = try Self.base(seeds: [F.seed(23, -64, -64)])
        #expect(edge.seeds[0].position == 23, "position width − 1 with window −64 … −64")
        let sameSeed: Level = try Self.base(thorns: [F.thorn(1, 8, 12), F.thorn(1, 8, 13)])
        #expect(sameSeed.thorns.count == 2, "two bands on one seed are distinct thorns")
        let onWall: Level = try Self.base(seeds: [F.seed(8, 0, 0), F.seed(16, 0, 0)])
        #expect(onWall.seeds.count == 2, "a seed may stand where a wall stands")
        let fixedOnly: Level = try Self.base(walls: Self.fixedWalls, beds: Self.fixedBeds)
        #expect(fixedOnly.settingCount == 1 && !fixedOnly.certifiedImpossible, "nothing to move loads unflagged")
        let flaggedByMode: Level = try Self.base(walls: Self.fixedWalls,
                                                 beds: [F.bed(1, [1, 2], 3), F.bed(1, [1], 2), F.bed(1, [1], 4)],
                                                 certifiedImpossible: true)
        #expect(flaggedByMode.certifiedImpossible, "an adjustable mode is enough for the flag")
        let flaggedByWall: Level = try Self.base(walls: [F.wall(8, [8, 9]), F.wall(16, [16])], beds: Self.fixedBeds,
                                                 certifiedImpossible: true)
        #expect(flaggedByWall.certifiedImpossible, "an adjustable wall is enough for the flag")
        let longID: Level = try Self.base(id: String(repeating: "z", count: 32))
        #expect(longID.id.count == 32, "an id of 32")
    }

    // MARK: Decoding

    @Test func decodeRefusesEveryNonCanonicalOrUnknownForm() throws {
        let text: String = Self.smallText
        #expect(Self.decodeRefusal(text) == nil, "the canonical form decodes")
        let unreadable: E? = Self.decodeRefusal("not json")
        #expect(unreadable?.reasonCode == "r3-g10.encoding" && unreadable?.detail == "unreadable")
        #expect(Self.decodeRefusal("")?.detail == "unreadable")
        let newer: String = text.replacingOccurrences(of: "\"version\":1", with: "\"version\":2")
        #expect(Self.decodeRefusal(newer)?.reasonCode == "r3-g10.version")
        let newerWithoutBudget: String = newer.replacingOccurrences(of: "\"budget\":6,", with: "")
        #expect(Self.decodeRefusal(newerWithoutBudget)?.reasonCode == "r3-g10.version", "the version is read first")
        let noBudget: String = text.replacingOccurrences(of: "\"budget\":6,", with: "")
        #expect(Self.decodeRefusal(noBudget)?.detail == "unreadable", "a missing field")
        let noThorns: String = text.replacingOccurrences(of: "\"thorns\":[],", with: "")
        #expect(Self.decodeRefusal(noThorns)?.detail == "unreadable", "an empty thorn list is still stored")
        let stringBudget: String = text.replacingOccurrences(of: "\"budget\":6", with: "\"budget\":\"6\"")
        #expect(Self.decodeRefusal(stringBudget)?.detail == "unreadable", "a mistyped field")
        let budget: String = text.replacingOccurrences(of: "\"budget\":6", with: "\"budget\":61")
        #expect(Self.decodeRefusal(budget)?.reasonCode == "r3-g10.budget", "decoding re-checks the rules")
        let width: String = text.replacingOccurrences(of: "\"width\":24}", with: "\"width\":97}")
        #expect(Self.decodeRefusal(width)?.reasonCode == "r3-g10.width")
        let wall: String = text.replacingOccurrences(of: "\"position\":8}", with: "\"position\":11}")
        #expect(Self.decodeRefusal(wall)?.reasonCode == "r3-g10.wall", "a start outside the allowed list")
        let thorn: String = text.replacingOccurrences(of: "\"thorns\":[]",
                                                      with: "\"thorns\":[{\"hi\":12,\"lo\":8,\"seed\":4}]")
        #expect(Self.decodeRefusal(thorn)?.reasonCode == "r3-g10.thorn", "a thorn on seed 4 of 4")
        let mode: String = text.replacingOccurrences(of: "\"amplitude\":3,\"mode\":1}",
                                                     with: "\"amplitude\":3,\"mode\":7}")
        #expect(Self.decodeRefusal(mode)?.reasonCode == "r3-g10.mode")
        let spaced: String = text.replacingOccurrences(of: "\"budget\":6", with: "\"budget\": 6")
        let noncanonical: E? = Self.decodeRefusal(spaced)
        #expect(noncanonical?.reasonCode == "r3-g10.encoding" && noncanonical?.detail == "noncanonical", "whitespace")
        let noLineFeed: String = String(text.dropLast())
        #expect(Self.decodeRefusal(noLineFeed)?.detail == "noncanonical", "no final LF")
        let crlf: String = String(text.dropLast()) + "\r\n"
        #expect(Self.decodeRefusal(crlf)?.detail == "noncanonical", "a CR LF ending")
        let extra: String = text.replacingOccurrences(of: "\"budget\":6,", with: "\"budget\":6,\"bonus\":1,")
        #expect(Self.decodeRefusal(extra)?.detail == "noncanonical", "an unknown key")
        let reordered: String = text.replacingOccurrences(of: "{\"hi\":44,\"lo\":40,\"position\":1}",
                                                          with: "{\"lo\":40,\"hi\":44,\"position\":1}")
        #expect(Self.decodeRefusal(reordered)?.detail == "noncanonical", "unsorted keys")
        let derived: String = text.replacingOccurrences(of: "\"allowedPositions\":[6,7,8,9,10],\"position\":8",
                                                        with: "\"allowedPositions\":[6,7,8,9,10],"
                                                            + "\"isAdjustable\":true,\"position\":8")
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
        let oneMode: Level = try F.cxOneMode()
        #expect(try Level.decode(oneMode.canonicalData()) == oneMode)
        let fixedFlagged: String = String(decoding: try F.still().canonicalData(), as: UTF8.self)
            .replacingOccurrences(of: "\"certifiedImpossible\":false", with: "\"certifiedImpossible\":true")
        #expect(Self.decodeRefusal(fixedFlagged)?.reasonCode == "r3-g10.impossibleFlag", "nothing moves in swg-still")
    }
}
