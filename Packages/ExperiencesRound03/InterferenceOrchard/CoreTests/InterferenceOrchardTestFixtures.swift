// InterferenceOrchardTestFixtures — feature R03-G15-01 T-R03G1501-007 (agent B). The fixed levels shared by every test
// file of `InterferenceOrchardCoreTests` (level, field, play, puzzle and counterexample tests), the pin check, a small
// deterministic LCG (seed 1) and an independent plain evaluation of the rules (its own cosine literal list, its own
// absolute value, its own ((i % 24) + 24) % 24, its own judgement text and its own enumeration and breadth-first walk
// of every setting), written without `CyclicProfile`, `GridPoint`, `RingTurns` or the kernel's helpers so the tests
// compare two separate evaluations.
//
// Public names (binding for agents C and D):
// - Levels (each `static func <name>() throws(InterferenceOrchardError) -> InterferenceOrchardLevel`):
//   `OrchardFixtures.fxSmall()`, `cxScorch()`, `cxDelay()`, `cxOff()`, `strip()`, `duo()`, `quad()`, `tall()`,
//   `even()`, `grove()`; `fixtures()` (all ten, in that order) and `ids`.
// - Per-fixture tables (``OrchardFixtures/fixtures()`` order): `turnable`, `settingCounts`, `solutionCounts` (nil for
//   grove, 110,592 settings), `startIntensities`, `startJudgements` (the flag applied), `startTurnCounts`.
// - Settings: `fxSolution` (powers 2, 2, 2, phases 3, 6, 8), `fxWitness` (4 `DialTurn`s), `cxScorchNearest` (power 3
//   phase 11: both spots scorched), `cxDelaySolution` (power 3 phase 9), `cxOffNearest` (power 0 phase 8).
// - Helpers: `checkPin(_ label: String, _ actual: String, _ pinned: String)`, `dials(_:_:)`, `LCG` (`init(seed:)`,
//   `next(below:)`), `plainCosine`, `plainWrap(_:)`, `plainAbs(_:)`, `plainDistance(_:_:)`,
//   `plainContributions(_:_:spot:)`, `plainIntensities(_:_:)`, `plainState(_:intensity:)` ("scorched", "lit",
//   "dark"), `plainJudge(_:_:)`, `plainVerdict(_:_:)`, `plainTurnable(_:)`, `plainLine(_:)`, `plainTurns(_:_:)`,
//   `plainTurned(_:control:direction:)`, `allSettings(_:)`, `plainReachable(_:limit:)`.
//
// The ten fixed levels (grids 1 × 2 … 8 × 8; 1 … 4 emitters; 1 … 3 turnable; 1 … 12 spots; wave numbers 1 … 6):
// - r03-g15-fx-small, the certified fixture of the spec (6 × 6, 3 emitters, emitter 2 pinned, 4 spots, budget 8;
//   2,304 settings, one solves: emitter 0 power 2 phase 3, emitter 1 power 2 phase 6);
// - r03-g15-cx-scorch, counterexample 1 (4 × 4, 2 emitters, emitter 1 pinned, 2 growth spots, `certifiedImpossible`;
//   48 settings, none solves; power 3 phase 11 scorches both spots at 26 and 34);
// - r03-g15-cx-delay, counterexample 2 (only power 3 phase 9 solves, intensities 18 and 24);
// - r03-g15-cx-off, counterexample 3 (the 12 settings with emitter 0 at power 0 solve, intensities 16, 16, 0);
// - r03-g15-strip (1 × 2, one emitter, nothing pinned, one growth spot, wave number 3; 2 solve);
// - r03-g15-duo (3 × 3, 2 emitters, nothing pinned, 3 spots, wave number 1; 2,304 settings, 4 solve);
// - r03-g15-quad (5 × 5, 4 emitters, emitters 1 and 3 pinned, 6 spots, wave number 4; 3 solve);
// - r03-g15-tall (2 × 7, 3 emitters, emitters 0 and 2 pinned, 4 spots, wave number 5; 1 solves);
// - r03-g15-even (7 × 5, 2 emitters, emitter 0 pinned, 8 spots, light threshold = scorch cap = 14; 1 solves);
// - r03-g15-grove (8 × 8, 4 emitters all at power 3, emitter 2 pinned, 12 spots, wave number 6, budget 60; 110,592
//   settings, so no judgement digest; 980 solve by the model, not enumerated here).
// Every value below was computed before the first build by an independent Python model of the rules (2026-12-22);
// every unflagged level has a solving setting and no start solves.
//
// Pinning rule (tasks.md): a pinned value "RECORD" prints the computed value and fails; the lead pins the value after
// two host runs agree. Explicit types, plain loops, fixed values.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import InterferenceOrchardCore

/// The fixed levels and the independent evaluation shared by every test file of `InterferenceOrchardCoreTests`.
enum OrchardFixtures {
    typealias Level = InterferenceOrchardLevel
    typealias E = InterferenceOrchardError

    /// Compares `actual` with `pinned`; a pin that is still "RECORD" prints the value and fails, so no placeholder
    /// can pass.
    static func checkPin(_ label: String, _ actual: String, _ pinned: String) {
        if pinned == "RECORD" {
            print("InterferenceOrchardCoreTests pin \(label): \(actual)")
            Issue.record("pin \(label) not pinned yet: \(actual)")
        } else {
            #expect(actual == pinned, "pinned \(label)")
        }
    }

    // MARK: The certified fixture and the counterexamples

    /// r03-g15-fx-small (the certified fixture): 6 × 6, wave number 2, light threshold 24, scorch cap 40, budget 8;
    /// emitters on (5, 0) power 1 phase 3, (4, 3) power 3 phase 4 and (1, 2) power 2 phase 8 (pinned); growth spots on
    /// (0, 0) and (2, 0), dormant spots on (4, 5) and (3, 0). The start reads unripe(scorched: [0], unlit: [1],
    /// woken: []) with intensities 62, 12, −32, −6; only ``fxSolution`` solves.
    static func fxSmall() throws(E) -> Level {
        try Level(id: "r03-g15-fx-small", width: 6, height: 6, emitterCells: [[5, 0], [4, 3], [1, 2]],
                  powers: [1, 3, 2], phases: [3, 4, 8], pinned: [2], spotCells: [[0, 0], [2, 0], [4, 5], [3, 0]],
                  growth: [true, true, false, false], waveNumber: 2, lightThreshold: 24, scorchCap: 40, budget: 8)
    }

    /// The unique solution of r03-g15-fx-small: emitter 0 power 2 phase 3, emitter 1 power 2 phase 6 (emitter 2
    /// unchanged); intensities 40, 24, 0, 20 (both bounds exact).
    static let fxSolution: OrchardSetting = OrchardSetting(powers: [2, 2, 2], phases: [3, 6, 8])

    /// The 4-step witness of r03-g15-fx-small: a0 +1 (control 0), a1 −1 (control 2), p1 +1 twice (control 3).
    static let fxWitness: [DialTurn] = dials([0, 2, 3, 3], [1, -1, 1, 1])

    /// r03-g15-cx-scorch (counterexample 1): 4 × 4, wave number 2; emitter 0 on (2, 3) power 2 phase 11, emitter 1
    /// (pinned) on (3, 0) power 1 phase 2; growth spots on (1, 2) and (3, 2); light threshold 20, scorch cap 24;
    /// budget 6; `certifiedImpossible`. All 48 settings fail (45 unlit, 3 scorched); the start reads
    /// unripe(scorched: [], unlit: [0], woken: []) physically with intensities 12 and 20.
    static func cxScorch() throws(E) -> Level {
        try Level(id: "r03-g15-cx-scorch", width: 4, height: 4, emitterCells: [[2, 3], [3, 0]], powers: [2, 1],
                  phases: [11, 2], pinned: [1], spotCells: [[1, 2], [3, 2]], growth: [true, true], waveNumber: 2,
                  lightThreshold: 20, scorchCap: 24, budget: 6, certifiedImpossible: true)
    }

    /// The nearest scorch of counterexample 1: emitter 0 at power 3 phase 11 (1 step from the start); intensities 26
    /// and 34, both above the cap (physically unripe:0,1::).
    static let cxScorchNearest: OrchardSetting = OrchardSetting(powers: [3, 1], phases: [11, 2])

    /// r03-g15-cx-delay (counterexample 2): 4 × 4, wave number 2; emitter 0 on (3, 1) power 3 phase 2, emitter 1
    /// (pinned) on (3, 2) power 3 phase 5; growth spots on (0, 2) and (0, 3); light threshold 16, scorch cap 28;
    /// budget 6. Only ``cxDelaySolution`` solves; the start reads unripe::0,1: with intensities −72 and −42.
    static func cxDelay() throws(E) -> Level {
        try Level(id: "r03-g15-cx-delay", width: 4, height: 4, emitterCells: [[3, 1], [3, 2]], powers: [3, 3],
                  phases: [2, 5], pinned: [1], spotCells: [[0, 2], [0, 3]], growth: [true, true], waveNumber: 2,
                  lightThreshold: 16, scorchCap: 28, budget: 6)
    }

    /// The solution of counterexample 2: emitter 0 at power 3 phase 9 (5 phase steps from the start); intensities 18
    /// and 24.
    static let cxDelaySolution: OrchardSetting = OrchardSetting(powers: [3, 3], phases: [9, 5])

    /// r03-g15-cx-off (counterexample 3): 4 × 4, wave number 2; emitter 0 on (0, 2) power 3 phase 8, emitter 1
    /// (pinned) on (2, 0) power 2 phase 0; growth spots on (0, 0) and (3, 1), a dormant spot on (2, 3); light
    /// threshold 12, scorch cap 28; budget 6. The start scorches all three spots (40, 64, 42); exactly the 12 settings
    /// with emitter 0 at power 0 solve (16, 16, 0).
    static func cxOff() throws(E) -> Level {
        try Level(id: "r03-g15-cx-off", width: 4, height: 4, emitterCells: [[0, 2], [2, 0]], powers: [3, 2],
                  phases: [8, 0], pinned: [1], spotCells: [[0, 0], [3, 1], [2, 3]], growth: [true, true, false],
                  waveNumber: 2, lightThreshold: 12, scorchCap: 28, budget: 6)
    }

    /// The nearest solution of counterexample 3: emitter 0 at power 0 phase 8 (3 steps from the start).
    static let cxOffNearest: OrchardSetting = OrchardSetting(powers: [0, 2], phases: [8, 0])

    // MARK: Further levels

    /// r03-g15-strip: 1 × 2, wave number 3; one emitter on (0, 0) power 2 phase 1, nothing pinned; one growth spot on
    /// (0, 1); light threshold 17, scorch cap 28; budget 4. 48 settings; power 2 phase 0 and power 2 phase 9 solve.
    static func strip() throws(E) -> Level {
        try Level(id: "r03-g15-strip", width: 1, height: 2, emitterCells: [[0, 0]], powers: [2], phases: [1],
                  pinned: [], spotCells: [[0, 1]], growth: [true], waveNumber: 3, lightThreshold: 17, scorchCap: 28,
                  budget: 4)
    }

    /// r03-g15-duo: 3 × 3, wave number 1; emitters on (2, 0) power 1 phase 11 and (0, 0) power 1 phase 0, nothing
    /// pinned; growth spots on (2, 1) and (0, 2), a dormant spot on (1, 2); light threshold 6, scorch cap 13; budget
    /// 12. 2,304 settings; 4 solve.
    static func duo() throws(E) -> Level {
        try Level(id: "r03-g15-duo", width: 3, height: 3, emitterCells: [[2, 0], [0, 0]], powers: [1, 1],
                  phases: [11, 0], pinned: [], spotCells: [[2, 1], [0, 2], [1, 2]], growth: [true, true, false],
                  waveNumber: 1, lightThreshold: 6, scorchCap: 13, budget: 12)
    }

    /// r03-g15-quad: 5 × 5, wave number 4; four emitters on (3, 1), (1, 0), (3, 2), (4, 3) with powers 3, 3, 2, 3
    /// and phases 5, 5, 7, 2, emitters 1 and 3 pinned; six spots (growth on (1, 2), (4, 0), (4, 2); dormant on
    /// (0, 0), (4, 1), (2, 0)); light threshold 18, scorch cap 43; budget 20. 2,304 settings; 3 solve.
    static func quad() throws(E) -> Level {
        try Level(id: "r03-g15-quad", width: 5, height: 5, emitterCells: [[3, 1], [1, 0], [3, 2], [4, 3]],
                  powers: [3, 3, 2, 3], phases: [5, 5, 7, 2], pinned: [1, 3],
                  spotCells: [[1, 2], [4, 0], [0, 0], [4, 1], [2, 0], [4, 2]],
                  growth: [true, true, false, false, false, true], waveNumber: 4, lightThreshold: 18, scorchCap: 43,
                  budget: 20)
    }

    /// r03-g15-tall: 2 × 7, wave number 5; emitters on (1, 0), (1, 1), (0, 4), each power 1, phases 0, 2, 5, emitters
    /// 0 and 2 pinned; spots growth (0, 0), dormant (1, 3), dormant (0, 5), growth (1, 6); light threshold 20, scorch
    /// cap 25; budget 10. 48 settings; only emitter 1 at power 2 phase 9 solves.
    static func tall() throws(E) -> Level {
        try Level(id: "r03-g15-tall", width: 2, height: 7, emitterCells: [[1, 0], [1, 1], [0, 4]], powers: [1, 1, 1],
                  phases: [0, 2, 5], pinned: [0, 2], spotCells: [[0, 0], [1, 3], [0, 5], [1, 6]],
                  growth: [true, false, false, true], waveNumber: 5, lightThreshold: 20, scorchCap: 25, budget: 10)
    }

    /// r03-g15-even: 7 × 5, wave number 4; emitter 0 (pinned) on (0, 3) power 1 phase 3, emitter 1 on (4, 2) power 3
    /// phase 10; eight spots (growth on (4, 3), (2, 0), (3, 3); dormant on (4, 0), (0, 1), (1, 4), (1, 0), (5, 2));
    /// light threshold and scorch cap both 14 (a spot is lit at exactly 14); budget 16. 48 settings; only emitter 1 at
    /// power 1 phase 7 solves.
    static func even() throws(E) -> Level {
        try Level(id: "r03-g15-even", width: 7, height: 5, emitterCells: [[0, 3], [4, 2]], powers: [1, 3],
                  phases: [3, 10], pinned: [0],
                  spotCells: [[4, 3], [4, 0], [2, 0], [0, 1], [1, 4], [3, 3], [1, 0], [5, 2]],
                  growth: [true, false, true, false, false, true, false, false], waveNumber: 4, lightThreshold: 14,
                  scorchCap: 14, budget: 16)
    }

    /// r03-g15-grove: 8 × 8, wave number 6 (the largest orchard the bounds allow); four emitters on (0, 2), (5, 0),
    /// (3, 7), (4, 4), all at power 3, phases 3, 1, 3, 8, emitter 2 pinned (3 turnable); twelve spots, growth on
    /// (1, 1), (3, 5), (0, 0), (3, 0), (7, 0) and dormant on (0, 6), (7, 3), (5, 4), (3, 6), (4, 2), (6, 4), (1, 0);
    /// light threshold 14, scorch cap 45; budget 60. 110,592 settings (no judgement digest); spot 4 starts at −84.
    static func grove() throws(E) -> Level {
        try Level(id: "r03-g15-grove", width: 8, height: 8, emitterCells: [[0, 2], [5, 0], [3, 7], [4, 4]],
                  powers: [3, 3, 3, 3], phases: [3, 1, 3, 8], pinned: [2],
                  spotCells: [[1, 1], [3, 5], [0, 0], [3, 0], [7, 0], [0, 6], [7, 3], [5, 4], [3, 6], [4, 2], [6, 4],
                              [1, 0]],
                  growth: [true, true, true, true, true, false, false, false, false, false, false, false],
                  waveNumber: 6, lightThreshold: 14, scorchCap: 45, budget: 60)
    }

    /// The ten fixed levels, in pin order (the four named levels first).
    static func fixtures() throws(E) -> [Level] {
        try [fxSmall(), cxScorch(), cxDelay(), cxOff(), strip(), duo(), quad(), tall(), even(), grove()]
    }

    /// The ids of ``fixtures()``, in order.
    static let ids: [String] = ["r03-g15-fx-small", "r03-g15-cx-scorch", "r03-g15-cx-delay", "r03-g15-cx-off",
                                "r03-g15-strip", "r03-g15-duo", "r03-g15-quad", "r03-g15-tall", "r03-g15-even",
                                "r03-g15-grove"]

    /// The turnable emitters of each of ``fixtures()``, in order, from the independent model.
    static let turnable: [[Int]] = [[0, 1], [0], [0], [0], [0], [0, 1], [0, 2], [1], [1], [0, 1, 3]]

    /// The setting count (48^turnable) of each of ``fixtures()``.
    static let settingCounts: [Int] = [2_304, 48, 48, 48, 48, 2_304, 2_304, 48, 48, 110_592]

    /// The number of solving settings of each of ``fixtures()`` (the certified flag ignored), from the model; grove's
    /// 980 of 110,592 is not enumerated by the tests (nil).
    static let solutionCounts: [Int?] = [1, 0, 1, 12, 2, 4, 3, 1, 1, nil]

    /// The start intensities of each of ``fixtures()``, in spot order, from the model.
    static let startIntensities: [[Int]] = [
        [62, 12, -32, -6], [12, 20], [-72, -42], [40, 64, 42], [8], [26, 28, 26], [94, 46, -52, -20, 34, -24],
        [-10, -17, -7, 19], [62, 10, -34, -38, -38, 24, -10, 48], [0, 48, -48, 0, -84, 48, -48, 84, 0, 48, 0, 0],
    ]

    /// The start judgement (`canonicalText`, the certified flag applied) of each of ``fixtures()``.
    static let startJudgements: [String] = ["unripe:0:1:", "impossible", "unripe::0,1:", "unripe:0,1,2::",
                                            "unripe::0:", "unripe:0,1,2::", "unripe:0,1:5:4", "unripe::0,3:",
                                            "unripe:0,5,7:2:", "unripe:1,5,7,9:0,2,3,4:"]

    /// The number of turns each of ``fixtures()`` allows at its start (power stops left out).
    static let startTurnCounts: [Int] = [7, 4, 3, 3, 4, 8, 7, 4, 3, 9]

    /// The dial turns of `controls` and `directions` (equal lengths; every direction +1 or −1).
    static func dials(_ controls: [Int], _ directions: [Int]) -> [DialTurn] {
        var result: [DialTurn] = []
        for index in 0..<min(controls.count, directions.count) {
            if let turn = DialTurn(control: controls[index], direction: directions[index]) { result.append(turn) }
        }
        return result
    }

    // MARK: A deterministic generator

    /// A 64-bit linear congruential generator (Knuth's MMIX constants), for reproducible test sequences only.
    struct LCG {
        /// The current state.
        var state: UInt64

        /// A generator starting at `seed` (the tests use seed 1).
        init(seed: UInt64) {
            self.state = seed
        }

        /// The next value in 0 ..< `bound` (bound ≥ 1), from the high 32 bits of the next state.
        mutating func next(below bound: Int) -> Int {
            state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            return Int((state >> 32) % UInt64(bound))
        }
    }

    // MARK: Independent evaluation

    /// The cosine table written out by hand: round(16 · cos(15° · m)) for m = 0 … 23.
    static let plainCosine: [Int] = [16, 15, 14, 11, 8, 4, 0, -4, -8, -11, -14, -15, -16, -15, -14, -11, -8, -4, 0, 4,
                                     8, 11, 14, 15]

    /// `value` taken onto the 24 table steps: ((value % 24) + 24) % 24.
    static func plainWrap(_ value: Int) -> Int {
        ((value % 24) + 24) % 24
    }

    /// The absolute value of `value` by a plain comparison.
    static func plainAbs(_ value: Int) -> Int {
        value < 0 ? -value : value
    }

    /// The Manhattan distance between two stored pairs [x, y]: |Δx| + |Δy|.
    static func plainDistance(_ first: [Int], _ second: [Int]) -> Int {
        plainAbs(first[0] - second[0]) + plainAbs(first[1] - second[1])
    }

    /// Every emitter's contribution at spot `spot` by plain arithmetic: power · plainCosine[(k · d + 2 · φ) wrapped].
    static func plainContributions(_ level: Level, _ setting: OrchardSetting, spot: Int) -> [Int] {
        var result: [Int] = []
        for emitter in 0..<level.emitterCells.count {
            let travelled: Int = plainDistance(level.emitterCells[emitter], level.spotCells[spot])
            let index: Int = plainWrap(level.waveNumber * travelled + 2 * setting.phases[emitter])
            result.append(setting.powers[emitter] * plainCosine[index])
        }
        return result
    }

    /// Every spot's intensity by plain loops, in spot order.
    static func plainIntensities(_ level: Level, _ setting: OrchardSetting) -> [Int] {
        var result: [Int] = []
        for spot in 0..<level.spotCells.count {
            var sum: Int = 0
            for value in plainContributions(level, setting, spot: spot) { sum += value }
            result.append(sum)
        }
        return result
    }

    /// The plain state text of `intensity`: "scorched" above the scorch cap, "lit" at the threshold or above,
    /// "dark" below it.
    static func plainState(_ level: Level, intensity: Int) -> String {
        if intensity > level.scorchCap { return "scorched" }
        return intensity >= level.lightThreshold ? "lit" : "dark"
    }

    /// The plain judgement text, ignoring the certified flag: "solved" or "unripe:" + scorched + ":" + unlit + ":" +
    /// woken, each joined by ",".
    static func plainJudge(_ level: Level, _ setting: OrchardSetting) -> String {
        var scorched: [String] = []
        var unlit: [String] = []
        var woken: [String] = []
        let values: [Int] = plainIntensities(level, setting)
        for spot in 0..<values.count {
            let state: String = plainState(level, intensity: values[spot])
            if state == "scorched" {
                scorched.append(String(spot))
            } else if level.growth[spot] && state == "dark" {
                unlit.append(String(spot))
            } else if !level.growth[spot] && state == "lit" {
                woken.append(String(spot))
            }
        }
        if scorched.isEmpty && unlit.isEmpty && woken.isEmpty { return "solved" }
        let head: String = "unripe:" + scorched.joined(separator: ",") + ":" + unlit.joined(separator: ",")
        return head + ":" + woken.joined(separator: ",")
    }

    /// The plain verdict text: "impossible" on a certified level, otherwise ``plainJudge(_:_:)``.
    static func plainVerdict(_ level: Level, _ setting: OrchardSetting) -> String {
        level.certifiedImpossible ? "impossible" : plainJudge(level, setting)
    }

    /// The emitters that are not pinned, ascending.
    static func plainTurnable(_ level: Level) -> [Int] {
        var result: [Int] = []
        for emitter in 0..<level.emitterCells.count where !level.pinned.contains(emitter) { result.append(emitter) }
        return result
    }

    /// The plain setting line: "a<k>=<power>,p<k>=<phase>" per emitter joined by ";".
    static func plainLine(_ setting: OrchardSetting) -> String {
        var parts: [String] = []
        for emitter in 0..<setting.powers.count {
            parts.append("a\(emitter)=\(setting.powers[emitter]),p\(emitter)=\(setting.phases[emitter])")
        }
        return parts.joined(separator: ";")
    }

    /// The plain turns at `setting` as (control, direction) pairs: per turnable emitter k, (2k, +1) unless power 3,
    /// (2k, −1) unless power 0, (2k + 1, +1), (2k + 1, −1).
    static func plainTurns(_ level: Level, _ setting: OrchardSetting) -> [(control: Int, direction: Int)] {
        var result: [(control: Int, direction: Int)] = []
        for emitter in plainTurnable(level) {
            if setting.powers[emitter] < 3 { result.append((2 * emitter, 1)) }
            if setting.powers[emitter] > 0 { result.append((2 * emitter, -1)) }
            result.append((2 * emitter + 1, 1))
            result.append((2 * emitter + 1, -1))
        }
        return result
    }

    /// `setting` after the plain turn (`control`, `direction`): power ± 1 or phase (φ ± 1 + 12) % 12.
    static func plainTurned(_ setting: OrchardSetting, control: Int, direction: Int) -> OrchardSetting {
        var result: OrchardSetting = setting
        let emitter: Int = control / 2
        if control % 2 == 0 {
            result.powers[emitter] += direction
        } else {
            result.phases[emitter] = (setting.phases[emitter] + direction + 12) % 12
        }
        return result
    }

    /// Every setting of the level: every value 0 … 47 (power value / 12, phase value % 12) of each turnable emitter,
    /// the first turnable emitter slowest; pinned emitters at their level values. 48^turnable entries.
    static func allSettings(_ level: Level) -> [OrchardSetting] {
        let emitters: [Int] = plainTurnable(level)
        var values: [Int] = Array(repeating: 0, count: emitters.count)
        var result: [OrchardSetting] = []
        while true {
            var setting: OrchardSetting = OrchardSetting(powers: level.powers, phases: level.phases)
            for slot in 0..<emitters.count {
                setting.powers[emitters[slot]] = values[slot] / 12
                setting.phases[emitters[slot]] = values[slot] % 12
            }
            result.append(setting)
            var slot: Int = values.count - 1
            while slot >= 0 && values[slot] == 47 {
                values[slot] = 0
                slot -= 1
            }
            if slot < 0 { return result }
            values[slot] += 1
        }
    }

    /// The plain breadth-first walk from the start: every reachable setting in visit order (successors in
    /// ``plainTurns(_:_:)`` order), or nil when more than `limit` are reached.
    static func plainReachable(_ level: Level, limit: Int) -> [OrchardSetting]? {
        let start: OrchardSetting = OrchardSetting(powers: level.powers, phases: level.phases)
        var seen: Set<OrchardSetting> = [start]
        var queue: [OrchardSetting] = [start]
        var head: Int = 0
        while head < queue.count {
            let current: OrchardSetting = queue[head]
            head += 1
            for turn in plainTurns(level, current) {
                let next: OrchardSetting = plainTurned(current, control: turn.control, direction: turn.direction)
                if seen.contains(next) { continue }
                seen.insert(next)
                if seen.count > limit { return nil }
                queue.append(next)
            }
        }
        return queue
    }
}
