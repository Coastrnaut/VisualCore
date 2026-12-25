// SinewaveSculptorLevelTests — feature R03-G11-01 T-R03G1101-007 (FR-R03G1101-001 … 003, 005; SC-R03G1101-001,
// 002; data-model.md; plan §Fail-closed paths). The shared fixtures (`SculptorFixtures`), the level ranges, ten fixed
// levels (1 … 6 harmonics, fixed and adjustable dials, negative frequencies, 1 … 8 windows, 0 … 8 voids) that
// round-trip byte for byte with pinned fingerprints, the canonical stored form (sorted keys, no whitespace, one LF),
// at least one refusal per `r3-g11.*` reason code in the validation order of the plan, the accepted edges and the
// decode refusals for unreadable, newer-version, mistyped and non-canonical bytes.
//
// Fixtures: r03-g11-fx-small is the certified fixture of the spec; r03-g11-cx-order (with `certifiedImpossible`) is
// counterexample 1 and r03-g11-cx-order-own its windows in the loop's own order; r03-g11-cx-extra-windows (the fixture
// with two more windows) is counterexample 3; the setting of counterexample 2 is the fixture at amplitudes 6, 1, 1 and
// phases 0, 6, 20. Six more levels (ss-still, ss-quad, ss-five, ss-six, ss-negative, ss-zero) cover the ranges. Each
// fixture was checked before the run with an independent exact model of the rules (every setting enumerated,
// 2026-12-22): the setting counts of ``SculptorFixtures/settingCounts``, the reaches and, for the loop tests, the
// start judgements and solution counts.
//
// Pinning rule (tasks.md, Fixtures): a pinned value "RECORD" prints the computed value and fails; the
// lead pins the value after two host runs agree. The fixtures are shared with the loop, play, puzzle and
// counterexample tests. Explicit types, plain loops, fixed values.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import SinewaveSculptorCore

/// The fixed levels shared by every test file of `SinewaveSculptorCoreTests`.
enum SculptorFixtures {
    typealias Level = SinewaveSculptorLevel
    typealias E = SinewaveSculptorError

    // MARK: Building blocks

    /// The harmonic of `frequency` starting at `amplitude` over `amplitudes` and at `phase` over `phases`.
    static func harmonic(_ frequency: Int, _ amplitude: Int, _ amplitudes: [Int], _ phase: Int,
                         _ phases: [Int]) -> Level.Harmonic {
        Level.Harmonic(frequency: frequency, amplitude: amplitude, allowedAmplitudes: amplitudes, phase: phase,
                       allowedPhases: phases)
    }

    /// The box `xLo` … `xHi` × `yLo` … `yHi`.
    static func box(_ xLo: Int, _ xHi: Int, _ yLo: Int, _ yHi: Int) -> Level.Box {
        Level.Box(xLo: xLo, xHi: xHi, yLo: yLo, yHi: yHi)
    }

    /// Every `step`-th phase from 0 below 24 (0, step, 2 · step, …).
    static func phases(every step: Int) -> [Int] {
        var result: [Int] = []
        var value: Int = 0
        while value < 24 {
            result.append(value)
            value += step
        }
        return result
    }

    /// Compares `actual` with `pinned`; a pin that is still "RECORD" prints the value and fails, so no placeholder
    /// can pass.
    static func checkPin(_ label: String, _ actual: String, _ pinned: String) {
        if pinned == "RECORD" {
            print("SinewaveSculptorCoreTests pin \(label): \(actual)")
            Issue.record("pin \(label) not pinned yet: \(actual)")
        } else {
            #expect(actual == pinned, "pinned \(label)")
        }
    }

    // MARK: The certified fixture and the counterexamples

    /// The harmonics of r03-g11-fx-small: frequency 1 at amplitude 6 and phase 0 (both fixed); frequency −2 over
    /// amplitudes 0 … 3 and phases 0, 3, … 21; frequency 3 over amplitudes 0 … 2 and phases 0, 4, … 20 (starts 0).
    static let smallHarmonics: [Level.Harmonic] = [harmonic(1, 6, [6], 0, [0]),
                                                   harmonic(-2, 0, [0, 1, 2, 3], 0, phases(every: 3)),
                                                   harmonic(3, 0, [0, 1, 2], 0, phases(every: 4))]

    /// The windows of r03-g11-fx-small, in order: right, lower left, lower right.
    static let smallWindows: [Level.Box] = [box(208, 240, -16, 16), box(-192, -160, -128, -96),
                                            box(144, 176, -64, -32)]

    /// The void of r03-g11-fx-small: x −212 … −188, y −68 … −44.
    static let smallVoid: Level.Box = box(-212, -188, -68, -44)

    /// The unique solution of r03-g11-fx-small: amplitudes 6, 1, 1 and phases 0, 0, 16.
    static let fxSolution: LoopSetting = LoopSetting(amplitudes: [6, 1, 1], phases: [0, 0, 16])

    /// The setting of counterexample 2: amplitudes 6, 1, 1 and phases 0, 6, 20 (edge 13 cuts the void).
    static let voidCutSetting: LoopSetting = LoopSetting(amplitudes: [6, 1, 1], phases: [0, 6, 20])

    /// r03-g11-fx-small (the certified fixture): budget 6. 576 settings; only ``fxSolution`` solves; the start is the
    /// circle of radius 192 and reads missedWindow(0).
    static func fxSmall() throws(E) -> Level {
        try Level(id: "r03-g11-fx-small", harmonics: smallHarmonics, windows: smallWindows, voids: [smallVoid],
                  budget: 6)
    }

    /// The harmonics of counterexample 1: frequency 1 at amplitude 6 and phase 0 (fixed); frequency −2 over
    /// amplitudes 0 … 2 and phases 0, 3, … 21 (starts 0).
    static let orderHarmonics: [Level.Harmonic] = [harmonic(1, 6, [6], 0, [0]),
                                                   harmonic(-2, 0, [0, 1, 2], 0, phases(every: 3))]

    /// The windows of counterexample 1: the loop's right side, lower left, upper left.
    static let orderWindows: [Level.Box] = [box(160, 224, -32, 32), box(-128, -64, -192, -128),
                                            box(-128, -64, 128, 192)]

    /// r03-g11-cx-order (counterexample 1): the loop turns the other way, so all 24 settings miss a window; it carries
    /// `certifiedImpossible`.
    static func cxOrder() throws(E) -> Level {
        try Level(id: "r03-g11-cx-order", harmonics: orderHarmonics, windows: orderWindows, budget: 6,
                  certifiedImpossible: true)
    }

    /// r03-g11-cx-order-own: counterexample 1 with the windows in the loop's own order (right, upper left, lower
    /// left). 17 of the 24 settings solve, the start among them.
    static func cxOrderOwn() throws(E) -> Level {
        try Level(id: "r03-g11-cx-order-own", harmonics: orderHarmonics,
                  windows: [orderWindows[0], orderWindows[2], orderWindows[1]], budget: 6)
    }

    /// r03-g11-cx-extra-windows (counterexample 3): r03-g11-fx-small with two more windows, x 204 … 212, y −32 … −24
    /// and x 206 … 214, y −30 … −20. At the fixture's solution it reads missedWindow(4); no setting solves.
    static func cxExtraWindows() throws(E) -> Level {
        try Level(id: "r03-g11-cx-extra-windows", harmonics: smallHarmonics,
                  windows: smallWindows + [box(204, 212, -32, -24), box(206, 214, -30, -20)], voids: [smallVoid],
                  budget: 6)
    }

    // MARK: Six more levels

    /// ss-still: one fixed harmonic (frequency 1, amplitude 4, phase 0), one point window at (128, 0), no void,
    /// budget 1. One setting: sample 0 sits in the window, solved.
    static func still() throws(E) -> Level {
        try Level(id: "ss-still", harmonics: [harmonic(1, 4, [4], 0, [0])], windows: [box(128, 128, 0, 0)],
                  budget: 1)
    }

    /// ss-quad: four harmonics (frequencies 1, −1, 2, −3; the last turns over all 24 phases), four windows, two
    /// voids, budget 12. 1,152 settings, 3 solve; the start reads missedWindow(0).
    static func quad() throws(E) -> Level {
        let harmonics: [Level.Harmonic] = [harmonic(1, 5, [5], 0, [0]), harmonic(-1, 0, [0, 1, 2], 0, phases(every: 6)),
                                           harmonic(2, 0, [0, 1], 0, [0]), harmonic(-3, 0, [0, 1], 0, phases(every: 1))]
        let windows: [Level.Box] = [box(178, 198, 154, 174), box(-106, -86, 102, 122), box(-179, -159, -124, -104),
                                    box(54, 74, -178, -158)]
        return try Level(id: "ss-quad", harmonics: harmonics, windows: windows,
                         voids: [box(-20, 20, -20, 20), box(300, 340, 300, 340)], budget: 12)
    }

    /// ss-five: five harmonics (frequencies 1, −1, 2, 4, −5; reach 16), six windows, four voids touching the ±512
    /// bounds, budget 30. 576 settings, 1 solves.
    static func five() throws(E) -> Level {
        let harmonics: [Level.Harmonic] = [harmonic(1, 8, [6, 7, 8], 0, [0]), harmonic(-1, 0, [0, 2], 0, [0, 12]),
                                           harmonic(2, 1, [1, 2], 0, [0, 8, 16]), harmonic(4, 0, [0, 2], 0, [0]),
                                           harmonic(-5, 2, [2], 0, phases(every: 6))]
        let windows: [Level.Box] = [box(164, 188, 80, 104), box(12, 36, 272, 296), box(-132, -108, 236, 260),
                                    box(-220, -196, -48, -24), box(-68, -44, -352, -328), box(172, 196, -260, -236)]
        let voids: [Level.Box] = [box(-512, -500, -512, -500), box(500, 512, 500, 512), box(-512, 512, -512, -511),
                                  box(-30, 30, -30, 30)]
        return try Level(id: "ss-five", harmonics: harmonics, windows: windows, voids: voids, budget: 30)
    }

    /// ss-six: six harmonics (frequencies 1, −1, 2, −2, 3, −6; reach 15), eight windows, eight voids, budget 60.
    /// 15,552 settings (more than the digest's 4,096); exactly one solves (R03-G11-02 solver).
    static func six() throws(E) -> Level {
        let harmonics: [Level.Harmonic] = [harmonic(1, 6, [4, 5, 6], 0, [0]), harmonic(-1, 0, [0, 1, 2], 0, [0, 12]),
                                           harmonic(2, 0, [0, 2], 0, [0, 8, 16]), harmonic(-2, 0, [0, 1, 2], 0, [0]),
                                           harmonic(3, 1, [1], 0, phases(every: 6)),
                                           harmonic(-6, 0, [0, 2], 0, phases(every: 4))]
        let windows: [Level.Box] = [box(176, 208, 128, 160), box(-36, -4, 90, 122), box(-16, 16, 96, 128),
                                    box(-42, -10, 200, 232), box(-144, -112, 64, 96), box(-220, -188, -186, -154),
                                    box(-80, -48, -352, -320), box(234, 266, -168, -136)]
        let voids: [Level.Box] = [box(-512, -480, -512, -480), box(480, 512, 480, 512), box(-512, -480, 480, 512),
                                  box(480, 512, -512, -480), box(-8, 8, -8, 8), box(-512, -505, -8, 8),
                                  box(505, 512, -8, 8), box(-8, 8, 505, 512)]
        return try Level(id: "ss-six", harmonics: harmonics, windows: windows, voids: voids, budget: 60)
    }

    /// ss-negative: two harmonics of negative frequency: −1 at the fixed amplitude 5 over phases 0, 6, 12, 18 (its
    /// amplitude is decided before its phase in every prefix) and −4 over amplitudes 0 … 3 and phases 0, 12 (start
    /// amplitude 1); two windows, one void, budget 8. 32 settings, 4 solve.
    static func negative() throws(E) -> Level {
        try Level(id: "ss-negative",
                  harmonics: [harmonic(-1, 5, [5], 0, phases(every: 6)), harmonic(-4, 1, [0, 1, 2, 3], 0, [0, 12])],
                  windows: [box(167, 191, 103, 127), box(-4, 20, -223, -199)], voids: [box(-40, -20, -40, -20)],
                  budget: 8)
    }

    /// ss-zero: two harmonics that start silent (frequency 1 over amplitudes 0, 4 with a fixed phase; frequency −1
    /// over amplitudes 0, 2 and phases 0, 12), a window around the origin and a point void at the origin, budget 4.
    /// 8 settings; at the start every sample is the origin and the zero-length edge 0 touches the void.
    static func zero() throws(E) -> Level {
        try Level(id: "ss-zero", harmonics: [harmonic(1, 0, [0, 4], 0, [0]), harmonic(-1, 0, [0, 2], 0, [0, 12])],
                  windows: [box(-4, 4, -4, 4)], voids: [box(0, 0, 0, 0)], budget: 4)
    }

    /// The ten fixed levels, in pin order.
    static func fixtures() throws(E) -> [Level] {
        try [fxSmall(), cxOrder(), cxOrderOwn(), cxExtraWindows(), still(), quad(), five(), six(), negative(), zero()]
    }

    /// The ids of ``fixtures()``, in order.
    static let ids: [String] = ["r03-g11-fx-small", "r03-g11-cx-order", "r03-g11-cx-order-own",
                                "r03-g11-cx-extra-windows", "ss-still", "ss-quad", "ss-five", "ss-six", "ss-negative",
                                "ss-zero"]

    /// The setting count of each of ``fixtures()``, in fixture order, from the independent model.
    static let settingCounts: [Int] = [576, 24, 24, 576, 1, 1_152, 576, 15_552, 32, 8]

    /// The reach of each of ``fixtures()``, in fixture order.
    static let reaches: [Int] = [11, 8, 8, 11, 4, 9, 16, 15, 8, 6]
}

@Suite struct SinewaveSculptorLevelTests {
    typealias Level = SinewaveSculptorLevel
    typealias E = SinewaveSculptorError
    typealias F = SculptorFixtures

    // MARK: Pinned values (RECORD: the lead fills these in after two agreeing host runs)

    /// The pinned fingerprints of ``SculptorFixtures/fixtures()``, in order. "RECORD" until the lead pins the values
    /// printed by two agreeing host runs; the comparison is skipped while a value is "RECORD".
    static let pinnedFingerprints: [String] = [
        "4ebfb6f416f700daf44340cee6c6f71e03c3a655591e5515dbb713101ef625bc", // r03-g11-fx-small
        "5e6e61f59012ead793c037bd31e2e85f976991d270872080e51013f68ed6bd25", // r03-g11-cx-order
        "b04681c80fe7c11f3bd0ca1b453a14d86134b9f134b268938797d27fccc91ddc", // r03-g11-cx-order-own
        "cacb1f61bc30c2a9c00f8bae048c036b8482adad217e83896d2c773482e9231a", // r03-g11-cx-extra-windows
        "288e031c11bc2be56226e8efd2e55ada60f7312870c62c899e5b882f1fa0594b", // ss-still
        "b19022b4113dd4a8f08467b3d94e9fae2934f1fd02e999b41503043530de5f41", // ss-quad
        "1f9d58f05d56c945045b9ca22bf0e6096f552f64a6662b185e0a5b42b04daa4c", // ss-five
        "8ae224beefc18b2a0858b6f7153f9d4cb9b8c6bcb4cbb1d4fdaa1e1b44e4fa28", // ss-six
        "79cc5127854bdd931acc41b74bea91b66a91d26d101eabd48b95fa1024b515f1", // ss-negative
        "29c59fbb0d91e30ee5f86517cbc55b057a3d073ebaec5d10068e08f481c465e7", // ss-zero
    ]

    // MARK: Refusal helpers

    /// The r03-g11-fx-small level with the given arguments replaced.
    static func base(version: Int = 1, id: String = "ss-base", harmonics: [Level.Harmonic]? = nil,
                     windows: [Level.Box]? = nil, voids: [Level.Box]? = nil, budget: Int = 6,
                     certifiedImpossible: Bool = false) throws(E) -> Level {
        try Level(version: version, id: id, harmonics: harmonics ?? F.smallHarmonics,
                  windows: windows ?? F.smallWindows, voids: voids ?? [F.smallVoid], budget: budget,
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

    /// A refusal case that replaces the base harmonics.
    static func harmonicCase(_ label: String, _ harmonics: [Level.Harmonic], _ code: E.Code) -> Refusal {
        Refusal(label: label, code: code, build: { () throws(E) -> Level in try Self.base(harmonics: harmonics) })
    }

    /// A refusal case that replaces harmonic 1 of the base harmonics.
    static func secondCase(_ label: String, _ second: Level.Harmonic, _ code: E.Code) -> Refusal {
        harmonicCase(label, [F.smallHarmonics[0], second, F.smallHarmonics[2]], code)
    }

    /// A refusal case that replaces the base windows.
    static func windowCase(_ label: String, _ windows: [Level.Box], _ code: E.Code) -> Refusal {
        Refusal(label: label, code: code, build: { () throws(E) -> Level in try Self.base(windows: windows) })
    }

    /// A refusal case that replaces the base voids.
    static func voidCase(_ label: String, _ voids: [Level.Box], _ code: E.Code) -> Refusal {
        Refusal(label: label, code: code, build: { () throws(E) -> Level in try Self.base(voids: voids) })
    }

    /// Harmonics of reach 17: amplitudes up to 8, 8 and 1.
    static let farHarmonics: [Level.Harmonic] = [F.harmonic(1, 8, [8], 0, [0]), F.harmonic(-2, 0, [0, 8], 0, [0]),
                                                 F.harmonic(3, 0, [0, 1], 0, [0])]

    /// Three harmonics of amplitudes 0 … 4 and phases 0 … 19 (reach 12): exactly 100³ = 1,000,000 settings; with
    /// `extra` a fourth harmonic of phases 0, 1 (2,000,000 settings).
    static func crowdedHarmonics(extra: Bool) -> [Level.Harmonic] {
        var phases: [Int] = []
        for value in 0..<20 { phases.append(value) }
        var result: [Level.Harmonic] = []
        for frequency in 1...3 { result.append(F.harmonic(frequency, 0, [0, 1, 2, 3, 4], 0, phases)) }
        if extra { result.append(F.harmonic(4, 0, [0, 1], 0, [0, 1])) }
        return result
    }

    /// Three fixed harmonics (nothing moves).
    static let fixedHarmonics: [Level.Harmonic] = [F.harmonic(1, 6, [6], 0, [0]), F.harmonic(-2, 1, [1], 0, [0]),
                                                   F.harmonic(3, 1, [1], 16, [16])]

    /// `count` copies of the point box (0, 0).
    static func boxes(_ count: Int) -> [Level.Box] {
        var result: [Level.Box] = []
        for _ in 0..<count { result.append(F.box(0, 0, 0, 0)) }
        return result
    }

    // MARK: Ranges

    @Test func rangesAndConstants() {
        #expect(Level.schemaVersion == 1)
        #expect(Level.sampleCount == 24)
        #expect(Level.tableScale == 32)
        #expect(Level.maxReach == 16)
        #expect(Level.maxSettings == 1_000_000)
        #expect(Level.maxIDLength == 32)
        #expect(Level.harmonicRange == 1...6)
        #expect(Level.frequencyRange == -6...6)
        #expect(Level.amplitudeRange == 0...8)
        #expect(Level.phaseRange == 0...23)
        #expect(Level.coordinateRange == -512...512)
        #expect(Level.windowRange == 1...8)
        #expect(Level.maxVoids == 8)
        #expect(Level.budgetRange == 1...60)
        let error: E = E(.window, detail: "window 1")
        #expect(error.reasonCode == "r3-g11.window" && error.detail == "window 1", "the code is prefixed")
        let coded: any ReasonCodedError = error
        #expect(coded.reasonCode == "r3-g11.window", "the error conforms to ReasonCodedError")
        #expect(E.Code.allCases.count == 15, "14 load-time codes and encoding")
        let fixed: Level.Harmonic = F.harmonic(1, 6, [6], 0, [0])
        let moving: Level.Harmonic = F.harmonic(-2, 0, [0, 1], 0, [0, 3])
        #expect(!fixed.isAmplitudeAdjustable && !fixed.isPhaseAdjustable)
        #expect(moving.isAmplitudeAdjustable && moving.isPhaseAdjustable)
        #expect(fixed.largestAmplitude == 6 && moving.largestAmplitude == 1)
    }

    @Test func startSettingSettingCountsAndReach() throws {
        let levels: [Level] = try F.fixtures()
        #expect(levels.count == F.ids.count)
        #expect(levels[0].startSetting == LoopSetting(amplitudes: [6, 0, 0], phases: [0, 0, 0]))
        #expect(levels[0].startSetting.line == "a=6,0,0;p=0,0,0")
        #expect(levels[4].startSetting.line == "a=4;p=0", "fixed dials are part of the setting")
        #expect(levels[8].startSetting.line == "a=5,1;p=0,0")
        #expect(F.fxSolution.line == "a=6,1,1;p=0,0,16")
        #expect(levels[1].certifiedImpossible && !levels[0].certifiedImpossible && !levels[2].certifiedImpossible)
        for index in 0..<levels.count {
            #expect(levels[index].id == F.ids[index])
            #expect(levels[index].settingCount == F.settingCounts[index], "\(levels[index].id) settings")
            #expect(levels[index].reach == F.reaches[index], "\(levels[index].id) reach")
        }
        #expect(levels[0].settingCount == 4 * 8 * 3 * 6, "1 · 32 · 18 = 576")
        #expect(levels[0].reach == 6 + 3 + 2, "6 + 3 + 2 = 11")
        #expect(levels[7].settingCount == 3 * 3 * 2 * 2 * 3 * 3 * 4 * 2 * 6, "15,552")
        #expect(levels[4].settingCount == 1, "nothing moves")
    }

    // MARK: Round trips and fingerprints

    @Test func tenLevelsRoundTripByteForByte() throws {
        let levels: [Level] = try F.fixtures()
        #expect(levels.count == 10)
        var harmonicCounts: Set<Int> = []
        var windowCounts: Set<Int> = []
        var voidCounts: Set<Int> = []
        var fixedDials: Int = 0
        var movingDials: Int = 0
        var negativeFrequencies: Int = 0
        var seen: Set<String> = []
        for index in 0..<levels.count {
            let level: Level = levels[index]
            harmonicCounts.insert(level.harmonics.count)
            windowCounts.insert(level.windows.count)
            voidCounts.insert(level.voids.count)
            for item in level.harmonics {
                if item.isAmplitudeAdjustable { movingDials += 1 } else { fixedDials += 1 }
                if item.isPhaseAdjustable { movingDials += 1 } else { fixedDials += 1 }
                if item.frequency < 0 { negativeFrequencies += 1 }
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
            F.checkPin("fingerprint \(index) \(level.id)", level.fingerprint, Self.pinnedFingerprints[index])
        }
        #expect(seen.count == 10, "ten distinct fingerprints")
        #expect(harmonicCounts == [1, 2, 3, 4, 5, 6], "1 … 6 harmonics")
        #expect(windowCounts.contains(1) && windowCounts.contains(8), "1 … 8 windows")
        #expect(voidCounts.contains(0) && voidCounts.contains(8), "0 … 8 voids")
        #expect(fixedDials > 0 && movingDials > 0, "fixed and adjustable dials")
        #expect(negativeFrequencies > 0, "negative frequencies")
    }

    /// The canonical text of r03-g11-fx-small.
    static let smallText: String = "{\"budget\":6,\"certifiedImpossible\":false,\"harmonics\":["
        + "{\"allowedAmplitudes\":[6],\"allowedPhases\":[0],\"amplitude\":6,\"frequency\":1,\"phase\":0},"
        + "{\"allowedAmplitudes\":[0,1,2,3],\"allowedPhases\":[0,3,6,9,12,15,18,21],\"amplitude\":0,"
        + "\"frequency\":-2,\"phase\":0},"
        + "{\"allowedAmplitudes\":[0,1,2],\"allowedPhases\":[0,4,8,12,16,20],\"amplitude\":0,\"frequency\":3,"
        + "\"phase\":0}],"
        + "\"id\":\"r03-g11-fx-small\",\"version\":1,"
        + "\"voids\":[{\"xHi\":-188,\"xLo\":-212,\"yHi\":-44,\"yLo\":-68}],"
        + "\"windows\":[{\"xHi\":240,\"xLo\":208,\"yHi\":16,\"yLo\":-16},"
        + "{\"xHi\":-160,\"xLo\":-192,\"yHi\":-96,\"yLo\":-128},"
        + "{\"xHi\":176,\"xLo\":144,\"yHi\":-32,\"yLo\":-64}]}\n"

    @Test func storedFormIsSortedCompactJSON() throws {
        let level: Level = try F.fxSmall()
        let text: String = String(decoding: level.canonicalData(), as: UTF8.self)
        #expect(text == Self.smallText)
        #expect(try Level.decode(Data(Self.smallText.utf8)) == level)
        #expect(level.fingerprint == StableHash.sha256Hex(Array(Self.smallText.utf8)), "SHA-256 of the stored bytes")
        let flagged: String = String(decoding: try F.cxOrder().canonicalData(), as: UTF8.self)
        #expect(flagged.contains("\"certifiedImpossible\":true"))
        #expect(flagged.contains("\"voids\":[]"), "an empty void list is stored")
        let zero: String = String(decoding: try F.zero().canonicalData(), as: UTF8.self)
        #expect(zero.contains("\"voids\":[{\"xHi\":0,\"xLo\":0,\"yHi\":0,\"yLo\":0}]"), "a point void")
    }

    @Test func partsCodeAsTheirStoredForm() throws {
        let encoder: JSONEncoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let harmonic: Level.Harmonic = F.harmonic(-2, 1, [0, 1], 3, [0, 3])
        let harmonicText: String = String(decoding: try encoder.encode(harmonic), as: UTF8.self)
        #expect(harmonicText == "{\"allowedAmplitudes\":[0,1],\"allowedPhases\":[0,3],\"amplitude\":1,"
                + "\"frequency\":-2,\"phase\":3}", "the derived flags are not stored")
        #expect(try JSONDecoder().decode(Level.Harmonic.self, from: Data(harmonicText.utf8)) == harmonic)
        let box: Level.Box = F.box(-212, -188, -68, -44)
        let boxText: String = String(decoding: try encoder.encode(box), as: UTF8.self)
        #expect(boxText == "{\"xHi\":-188,\"xLo\":-212,\"yHi\":-44,\"yLo\":-68}", "the shared box is not stored")
        #expect(try JSONDecoder().decode(Level.Box.self, from: Data(boxText.utf8)) == box)
        let grid: GridBox2? = box.gridBox
        #expect(grid?.xLo == -212 && grid?.xHi == -188 && grid?.yLo == -68 && grid?.yHi == -44)
        #expect(F.box(1, 0, 0, 0).gridBox == nil, "a box the level refuses has no shared box")
        #expect(F.box(0, 0, 1, 0).gridBox == nil)
        #expect(String(decoding: try encoder.encode(F.fxSolution), as: UTF8.self)
                == "{\"amplitudes\":[6,1,1],\"phases\":[0,0,16]}")
        #expect(LoopSetting(amplitudes: [], phases: [3]).line == "a=;p=3")
        #expect(LoopSetting(amplitudes: [-1], phases: [-2]).line == "a=-1;p=-2", "negative values keep their sign")
    }

    // MARK: Refusals

    /// Version, id, harmonic count, frequency, amplitude, phase and reach refusals.
    static func harmonicRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        cases.append(Refusal(label: "version 2", code: .version,
                             build: { () throws(E) -> Level in try Self.base(version: 2) }))
        cases.append(Refusal(label: "version 0", code: .version,
                             build: { () throws(E) -> Level in try Self.base(version: 0) }))
        cases.append(Refusal(label: "id not a slug", code: .id,
                             build: { () throws(E) -> Level in try Self.base(id: "Ss_01") }))
        cases.append(Refusal(label: "empty id", code: .id, build: { () throws(E) -> Level in try Self.base(id: "") }))
        let long: String = String(repeating: "a", count: 33)
        cases.append(Refusal(label: "id of 33", code: .id, build: { () throws(E) -> Level in try Self.base(id: long) }))
        cases.append(harmonicCase("0 harmonics", [], .harmonicCount))
        var seven: [Level.Harmonic] = []
        for frequency in 1...7 { seven.append(F.harmonic(frequency > 6 ? -1 : frequency, 1, [1], 0, [0])) }
        cases.append(harmonicCase("7 harmonics", seven, .harmonicCount))
        cases.append(secondCase("frequency 0", F.harmonic(0, 0, [0, 1], 0, [0]), .frequency))
        cases.append(secondCase("frequency 7", F.harmonic(7, 0, [0, 1], 0, [0]), .frequency))
        cases.append(secondCase("frequency −7", F.harmonic(-7, 0, [0, 1], 0, [0]), .frequency))
        cases.append(secondCase("a repeated frequency", F.harmonic(1, 0, [0, 1], 0, [0]), .frequency))
        cases.append(secondCase("amplitudes unsorted", F.harmonic(-2, 0, [1, 0, 2], 0, [0]), .amplitude))
        cases.append(secondCase("amplitudes repeated", F.harmonic(-2, 0, [0, 0, 1], 0, [0]), .amplitude))
        cases.append(secondCase("amplitudes miss the start", F.harmonic(-2, 0, [1, 2], 0, [0]), .amplitude))
        cases.append(secondCase("amplitude 9 allowed", F.harmonic(-2, 0, [0, 9], 0, [0]), .amplitude))
        cases.append(secondCase("amplitude −1 allowed", F.harmonic(-2, 0, [-1, 0, 1], 0, [0]), .amplitude))
        cases.append(secondCase("no amplitude above 0", F.harmonic(-2, 0, [0], 0, [0]), .amplitude))
        cases.append(secondCase("no allowed amplitude", F.harmonic(-2, 0, [], 0, [0]), .amplitude))
        cases.append(secondCase("phase 24 allowed", F.harmonic(-2, 0, [0, 1], 0, [0, 24]), .phase))
        cases.append(secondCase("phase −1 allowed", F.harmonic(-2, 0, [0, 1], 0, [-1, 0]), .phase))
        cases.append(secondCase("phases miss the start", F.harmonic(-2, 0, [0, 1], 0, [3, 6]), .phase))
        cases.append(secondCase("phases unsorted", F.harmonic(-2, 0, [0, 1], 0, [0, 6, 3]), .phase))
        cases.append(secondCase("phases repeated", F.harmonic(-2, 0, [0, 1], 0, [0, 3, 3]), .phase))
        cases.append(secondCase("no allowed phase", F.harmonic(-2, 0, [0, 1], 0, []), .phase))
        cases.append(harmonicCase("reach 17", Self.farHarmonics, .reach))
        return cases
    }

    /// Window, void, budget, settings and impossible-flag refusals.
    static func contentRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        cases.append(windowCase("0 windows", [], .windowCount))
        cases.append(windowCase("9 windows", Self.boxes(9), .windowCount))
        cases.append(windowCase("a window with xLo > xHi", [F.box(240, 208, -16, 16)], .window))
        cases.append(windowCase("a window with yLo > yHi", [F.box(208, 240, 16, -16)], .window))
        cases.append(windowCase("a window value 513", [F.smallWindows[0], F.box(208, 513, -16, 16)], .window))
        cases.append(windowCase("a window value −513", [F.box(208, 240, -513, 16)], .window))
        cases.append(voidCase("9 voids", Self.boxes(9), .voidCount))
        cases.append(voidCase("a void with xLo > xHi", [F.box(-188, -212, -68, -44)], .void))
        cases.append(voidCase("a void value 513", [F.box(0, 0, 0, 513)], .void))
        cases.append(Refusal(label: "budget 0", code: .budget,
                             build: { () throws(E) -> Level in try Self.base(budget: 0) }))
        cases.append(Refusal(label: "budget 61", code: .budget,
                             build: { () throws(E) -> Level in try Self.base(budget: 61) }))
        cases.append(harmonicCase("2,000,000 settings", Self.crowdedHarmonics(extra: true), .settings))
        cases.append(Refusal(label: "certifiedImpossible with nothing to move", code: .impossibleFlag,
                             build: { () throws(E) -> Level in
                                 try Self.base(harmonics: Self.fixedHarmonics, certifiedImpossible: true)
                             }))
        return cases
    }

    @Test func everyReasonCodeIsRefused() {
        var codes: Set<E.Code> = []
        var count: Int = 0
        for refusalCase in Self.harmonicRefusals() + Self.contentRefusals() {
            let error: E? = Self.refusal(refusalCase.build)
            #expect(error?.code == refusalCase.code,
                    "\(refusalCase.label): \(error?.reasonCode ?? "accepted") \(error?.detail ?? "")")
            #expect(error?.reasonCode == "r3-g11." + refusalCase.code.rawValue, "\(refusalCase.label)")
            if error?.code == refusalCase.code { codes.insert(refusalCase.code) }
            count += 1
        }
        #expect(count >= 14, "at least 14 refusals")
        var expected: Set<E.Code> = Set(E.Code.allCases)
        expected.remove(.encoding)
        #expect(expected.count == 14)
        #expect(codes == expected, "every load-time reason code (14) is exercised")
    }

    /// Cases with two or more bad values: the first in the validation order of the plan wins.
    static func orderRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        cases.append(Refusal(label: "version before id", code: .version,
                             build: { () throws(E) -> Level in try Self.base(version: 2, id: "Bad") }))
        cases.append(Refusal(label: "id before the harmonic count", code: .id,
                             build: { () throws(E) -> Level in try Self.base(id: "Bad", harmonics: []) }))
        cases.append(Refusal(label: "the harmonic count before the window count", code: .harmonicCount,
                             build: { () throws(E) -> Level in try Self.base(harmonics: [], windows: []) }))
        cases.append(secondCase("frequency before amplitude in one harmonic", F.harmonic(0, 9, [9], 0, [0]),
                                .frequency))
        cases.append(secondCase("amplitude before phase in one harmonic", F.harmonic(-2, 9, [9], 24, [24]),
                                .amplitude))
        cases.append(harmonicCase("harmonic 0's phase before harmonic 1's frequency (harmonic by harmonic)",
                                  [F.harmonic(1, 6, [6], 24, [24]), F.harmonic(0, 0, [0, 1], 0, [0])], .phase))
        cases.append(harmonicCase("a harmonic before the reach",
                                  Self.farHarmonics + [F.harmonic(4, 0, [0, 1], 24, [24])], .phase))
        cases.append(Refusal(label: "the reach before the window count", code: .reach,
                             build: { () throws(E) -> Level in
                                 try Self.base(harmonics: Self.farHarmonics, windows: [])
                             }))
        cases.append(Refusal(label: "the window count before the voids", code: .windowCount,
                             build: { () throws(E) -> Level in try Self.base(windows: [], voids: Self.boxes(9)) }))
        cases.append(Refusal(label: "a window before the void count", code: .window,
                             build: { () throws(E) -> Level in
                                 try Self.base(windows: [F.box(1, 0, 0, 0)], voids: Self.boxes(9))
                             }))
        cases.append(Refusal(label: "the void count before a void", code: .voidCount,
                             build: { () throws(E) -> Level in
                                 try Self.base(voids: Self.boxes(8) + [F.box(1, 0, 0, 0)])
                             }))
        cases.append(Refusal(label: "a void before the budget", code: .void,
                             build: { () throws(E) -> Level in try Self.base(voids: [F.box(1, 0, 0, 0)], budget: 0) }))
        cases.append(Refusal(label: "the budget before the settings", code: .budget,
                             build: { () throws(E) -> Level in
                                 try Self.base(harmonics: Self.crowdedHarmonics(extra: true), budget: 0)
                             }))
        cases.append(Refusal(label: "the settings with the impossible flag set", code: .settings,
                             build: { () throws(E) -> Level in
                                 try Self.base(harmonics: Self.crowdedHarmonics(extra: true), certifiedImpossible: true)
                             }))
        return cases
    }

    @Test func refusalsFollowTheValidationOrder() {
        for refusalCase in Self.orderRefusals() {
            let error: E? = Self.refusal(refusalCase.build)
            #expect(error?.code == refusalCase.code, "\(refusalCase.label): \(error?.reasonCode ?? "accepted")")
        }
        let bothBad: [Level.Harmonic] = [F.harmonic(7, 6, [6], 0, [0]), F.harmonic(0, 0, [0, 1], 0, [0])]
        let first: E? = Self.refusal({ () throws(E) -> Level in try Self.base(harmonics: bothBad) })
        #expect(first?.code == .frequency && first?.detail.hasPrefix("harmonic 0 ") == true, "harmonic 0 first")
        let repeated: E? = Self.refusal({ () throws(E) -> Level in
            try Self.base(harmonics: [F.smallHarmonics[0], F.smallHarmonics[1], F.harmonic(-2, 0, [0, 1], 0, [0])])
        })
        #expect(repeated?.code == .frequency && repeated?.detail.hasPrefix("harmonic 2 ") == true,
                "a repeat is reported at the later harmonic")
        let windows: [Level.Box] = [F.smallWindows[0], F.box(1, 0, 0, 0), F.box(2, 0, 0, 0)]
        let window: E? = Self.refusal({ () throws(E) -> Level in try Self.base(windows: windows) })
        #expect(window?.code == .window && window?.detail == "window 1", "window 1 before window 2")
    }

    @Test func edgesThatAreAccepted() throws {
        let crowded: Level = try Self.base(harmonics: Self.crowdedHarmonics(extra: false))
        #expect(crowded.settingCount == 1_000_000, "100³ settings load")
        let reach16: Level = try Self.base(harmonics: [F.harmonic(1, 8, [8], 0, [0]),
                                                       F.harmonic(-2, 0, [0, 8], 0, [0])])
        #expect(reach16.reach == 16, "reach 16 loads")
        var six: [Level.Harmonic] = []
        let frequencies: [Int] = [-6, -1, 1, 2, 5, 6]
        for frequency in frequencies { six.append(F.harmonic(frequency, 1, [0, 1], 23, [0, 23])) }
        let sixLevel: Level = try Self.base(harmonics: six)
        #expect(sixLevel.harmonics.count == 6 && sixLevel.settingCount == 4_096, "6 harmonics, frequencies ±6")
        var eight: [Level.Box] = []
        for index in 0..<8 { eight.append(F.box(-512 + index, 512, -512, 512 - index)) }
        let full: Level = try Self.base(windows: eight, voids: eight, budget: 60)
        #expect(full.windows.count == 8 && full.voids.count == 8, "8 windows, 8 voids, budget 60")
        let none: Level = try Self.base(voids: [])
        #expect(none.voids.isEmpty, "no void")
        let point: Level = try Self.base(windows: [F.box(512, 512, -512, -512)])
        #expect(point.windows[0].xLo == 512, "a point window on the bound")
        let silentFixed: Level = try Self.base(harmonics: [F.smallHarmonics[0], F.harmonic(-2, 0, [0, 1], 5, [5])])
        #expect(silentFixed.settingCount == 2, "a silent start with a fixed phase")
        let fixedOnly: Level = try Self.base(harmonics: Self.fixedHarmonics)
        #expect(fixedOnly.settingCount == 1 && !fixedOnly.certifiedImpossible, "nothing to move loads unflagged")
        let flaggedByAmplitude: Level = try Self.base(harmonics: [F.harmonic(1, 6, [5, 6], 0, [0])],
                                                      certifiedImpossible: true)
        #expect(flaggedByAmplitude.certifiedImpossible, "an adjustable amplitude is enough for the flag")
        let flaggedByPhase: Level = try Self.base(harmonics: [F.harmonic(1, 6, [6], 0, [0, 12])],
                                                  certifiedImpossible: true)
        #expect(flaggedByPhase.certifiedImpossible, "an adjustable phase is enough for the flag")
        let longID: Level = try Self.base(id: String(repeating: "z", count: 32))
        #expect(longID.id.count == 32, "an id of 32")
    }

    // MARK: Decoding

    @Test func decodeRefusesEveryNonCanonicalOrUnknownForm() throws {
        let text: String = Self.smallText
        #expect(Self.decodeRefusal(text) == nil, "the canonical form decodes")
        let unreadable: E? = Self.decodeRefusal("not json")
        #expect(unreadable?.reasonCode == "r3-g11.encoding" && unreadable?.detail == "unreadable")
        #expect(Self.decodeRefusal("")?.detail == "unreadable")
        let newer: String = text.replacingOccurrences(of: "\"version\":1", with: "\"version\":2")
        #expect(Self.decodeRefusal(newer)?.reasonCode == "r3-g11.version")
        let newerWithoutBudget: String = newer.replacingOccurrences(of: "\"budget\":6,", with: "")
        #expect(Self.decodeRefusal(newerWithoutBudget)?.reasonCode == "r3-g11.version", "the version is read first")
        let noBudget: String = text.replacingOccurrences(of: "\"budget\":6,", with: "")
        #expect(Self.decodeRefusal(noBudget)?.detail == "unreadable", "a missing field")
        let noVoids: String = text.replacingOccurrences(of: "\"voids\":[{\"xHi\":-188,\"xLo\":-212,\"yHi\":-44,"
                                                            + "\"yLo\":-68}],", with: "")
        #expect(Self.decodeRefusal(noVoids)?.detail == "unreadable", "the void list is always stored")
        let stringBudget: String = text.replacingOccurrences(of: "\"budget\":6", with: "\"budget\":\"6\"")
        #expect(Self.decodeRefusal(stringBudget)?.detail == "unreadable", "a mistyped field")
        let budget: String = text.replacingOccurrences(of: "\"budget\":6", with: "\"budget\":61")
        #expect(Self.decodeRefusal(budget)?.reasonCode == "r3-g11.budget", "decoding re-checks the rules")
        let frequency: String = text.replacingOccurrences(of: "\"frequency\":-2", with: "\"frequency\":1")
        #expect(Self.decodeRefusal(frequency)?.reasonCode == "r3-g11.frequency", "a repeated frequency")
        let phase: String = text.replacingOccurrences(of: "[0,3,6,9,12,15,18,21]", with: "[0,3,6,9,12,15,18,24]")
        #expect(Self.decodeRefusal(phase)?.reasonCode == "r3-g11.phase")
        let void: String = text.replacingOccurrences(of: "\"xHi\":-188", with: "\"xHi\":-213")
        #expect(Self.decodeRefusal(void)?.reasonCode == "r3-g11.void", "a void with xLo > xHi")
        let spaced: String = text.replacingOccurrences(of: "\"budget\":6", with: "\"budget\": 6")
        let noncanonical: E? = Self.decodeRefusal(spaced)
        #expect(noncanonical?.reasonCode == "r3-g11.encoding" && noncanonical?.detail == "noncanonical", "whitespace")
        let noLineFeed: String = String(text.dropLast())
        #expect(Self.decodeRefusal(noLineFeed)?.detail == "noncanonical", "no final LF")
        let crlf: String = String(text.dropLast()) + "\r\n"
        #expect(Self.decodeRefusal(crlf)?.detail == "noncanonical", "a CR LF ending")
        let extra: String = text.replacingOccurrences(of: "\"budget\":6,", with: "\"budget\":6,\"bonus\":1,")
        #expect(Self.decodeRefusal(extra)?.detail == "noncanonical", "an unknown key")
        let reordered: String = text.replacingOccurrences(of: "{\"xHi\":-188,\"xLo\":-212,",
                                                          with: "{\"xLo\":-212,\"xHi\":-188,")
        #expect(Self.decodeRefusal(reordered)?.detail == "noncanonical", "unsorted keys")
        let derived: String = text.replacingOccurrences(of: "\"allowedPhases\":[0],\"amplitude\":6,",
                                                        with: "\"allowedPhases\":[0],\"amplitude\":6,"
                                                            + "\"isAmplitudeAdjustable\":false,")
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
        let order: Level = try F.cxOrder()
        #expect(try Level.decode(order.canonicalData()) == order)
        let fixedFlagged: String = String(decoding: try F.still().canonicalData(), as: UTF8.self)
            .replacingOccurrences(of: "\"certifiedImpossible\":false", with: "\"certifiedImpossible\":true")
        #expect(Self.decodeRefusal(fixedFlagged)?.reasonCode == "r3-g11.impossibleFlag", "nothing moves in ss-still")
    }
}
