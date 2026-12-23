// ColorVaultsTestFixtures — feature R03-G16-01 T-R03G1601-007 (agent B). The fixed levels shared by every test file of
// `ColorVaultsCoreTests` (level, field, play, puzzle and counterexample tests), the pin check, a small deterministic
// LCG (seed 1) and an independent plain evaluation of the rules (its own ((x % 12) + 12) % 12, its own arc test, its
// own parent and sibling loops, its own judgement text, its own decided-chamber rule and its own enumeration and
// breadth-first walk of every setting), written without `HueStep`, `DriveTree`, `RingTurns` or the kernel's helpers so
// the tests compare two separate evaluations.
//
// Public names (binding for agents C and D):
// - Levels (each `static func <name>() throws(ColorVaultsError) -> ColorVaultsLevel`): `VaultFixtures.fxSmall()`,
//   `cxClash()`, `cxShade()`, `cxNest()`, `duo()`, `dozen()`, `quad()`, `deep()`, `twin()`, `fan()`; `fixtures()` (all
//   ten, in that order) and `ids`.
// - Per-fixture tables (``VaultFixtures/fixtures()`` order): `turnable`, `settingCounts`, `solutionCounts`,
//   `startHues`, `startLit`, `startJudgements` (the flag applied), `startTurnCounts`.
// - Settings: `fxSolution` (gates 2, 3, 4 = 3, 8, 8), `fxWitness` (5 `DialTurn`s), `cxClashEcho` (gate 3 shift 0),
//   `cxShadeSolution` (gate 1 shift 2), `cxNestSolution` (gate 2 shift 1).
// - Helpers: `checkPin(_ label: String, _ actual: String, _ pinned: String)`, `turns(_:_:)`, `LCG` (`init(seed:)`,
//   `next(below:)`), `plainWrap(_:)`, `plainOnArc(_:start:width:)`, `plainHues(_:_:)`, `plainLit(_:_:)`,
//   `plainWalls(_:)`, `plainHolds(_:_:chamber:)`, `plainJudge(_:_:)`, `plainVerdict(_:_:)`, `plainTurnable(_:)`,
//   `plainLine(_:)`, `plainTurns(_:_:)`, `plainTurned(_:control:direction:)`, `allSettings(_:)`,
//   `plainReachable(_:limit:)`, `plainDecided(_:prefix:)`, `plainFlags(_:prefix:)`, `plainFirstViolation(_:prefix:)`.
//
// The ten fixed levels (2 … 12 chambers; depth 1 … 3; 1 … 4 turnable gates; every one valid under data-model.md, its
// start not solved — checked with the independent Python model, 2026-12-23):
// - r03-g16-fx-small, the certified fixture of the spec (7 chambers, depth 3, gates 2, 3, 4 turnable; 1,728 settings,
//   one solves: gates 2, 3, 4 = 3, 8, 8);
// - r03-g16-cx-clash, counterexample 1 (5 chambers, gate 3 turnable, `certifiedImpossible`; 12 settings, none solves);
// - r03-g16-cx-shade, counterexample 2 (gate 1 turnable; only shift 2 solves, chambers 2 and 4 dark);
// - r03-g16-cx-nest, counterexample 3 (gate 2 turnable; only shift 1 solves);
// - r03-g16-duo (2 chambers, gate 1 turnable, one hue target; only shift 2 solves);
// - r03-g16-dozen (12 chambers: the outer vault holds 3 chambers holding 3, 3 and 2; depth 2; gates 1 and 7
//   turnable; 21 walls; only gates 1, 7 = 9, 2 solves);
// - r03-g16-quad (6 chambers, gates 1, 2, 4, 5 turnable: 20,736 settings, no judgement digest; 3 solve);
// - r03-g16-deep (a chain 0 → 1 → 2 → 3 of depth 3, gates 1 and 3 turnable; only 2, 2 solves);
// - r03-g16-twin (siblings 2, 3, 4 inside chamber 1 with targets on 2 and 4, gates 2 and 3 turnable; 9 solve, 11
//   without the sibling walls);
// - r03-g16-fan (the outer vault holds 3 chambers, chamber 2 a dark target behind its own filter; gates 1 and 3
//   turnable; only 2, 7 solves).
//
// Pinning rule (tasks.md): a pinned value "RECORD" prints the computed value and fails; the lead pins the value after
// two host runs agree. Explicit types, plain loops, fixed values.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import ColorVaultsCore

/// The fixed levels and the independent evaluation shared by every test file of `ColorVaultsCoreTests`.
enum VaultFixtures {
    typealias Level = ColorVaultsLevel
    typealias E = ColorVaultsError

    /// Compares `actual` with `pinned`; a pin that is still "RECORD" prints the value and fails, so no placeholder
    /// can pass.
    static func checkPin(_ label: String, _ actual: String, _ pinned: String) {
        if pinned == "RECORD" {
            print("ColorVaultsCoreTests pin \(label): \(actual)")
            Issue.record("pin \(label) not pinned yet: \(actual)")
        } else {
            #expect(actual == pinned, "pinned \(label)")
        }
    }

    // MARK: The certified fixture and the counterexamples

    /// r03-g16-fx-small (the certified fixture, spec §Certified fixture): 7 chambers, source hue 9, budget 10;
    /// parents −1, 0, 0, 1, 3, 3, 3; shifts 0, 9, 5, 11, 8, 11, 1; filters (0, 0), (2, 4), (5, 0), (5, 0), (5, 2),
    /// (1, 2), (4, 4); gates 1, 5, 6 pinned; targets chamber 2 hue 0, 3 hue 2, 4 hue 10, 5 dark, 6 hue 3. The start
    /// shows hues 9, 6, 2, 5, 1, 4, 6 with chamber 6 dark and reads unmatched:2,3,4,6:5:; only ``fxSolution`` solves.
    static func fxSmall() throws(E) -> Level {
        try Level(id: "r03-g16-fx-small", parents: [-1, 0, 0, 1, 3, 3, 3], source: 9, shifts: [0, 9, 5, 11, 8, 11, 1],
                  filterStarts: [0, 2, 5, 5, 5, 1, 4], filterWidths: [0, 4, 0, 0, 2, 2, 4], pinned: [1, 5, 6],
                  targets: [-1, -1, 0, 2, 10, 12, 3], budget: 10)
    }

    /// The unique solution of r03-g16-fx-small: gates 2, 3, 4 = 3, 8, 8; hues 9, 6, 0, 2, 10, 1, 3, chamber 5 dark.
    static let fxSolution: VaultSetting = VaultSetting(shifts: [0, 9, 3, 8, 8, 11, 1])

    /// The 5-step witness of r03-g16-fx-small: gate 2 −1 twice, then gate 3 −1 three times.
    static let fxWitness: [DialTurn] = turns([2, 2, 3, 3, 3], [-1, -1, -1, -1, -1])

    /// r03-g16-cx-clash (counterexample 1): parents −1, 0, 0, 0, 3; source hue 4; shifts 0, 11, 6, 1, 7; filters
    /// (0, 0), (4, 3), (7, 0), (8, 2), (3, 0); gate 3 turnable; targets chamber 2 hue 10, chamber 3 hue 4; budget 6;
    /// `certifiedImpossible`. All 12 settings fail; the start reads unmatched:3:: physically.
    static func cxClash() throws(E) -> Level {
        try Level(id: "r03-g16-cx-clash", parents: [-1, 0, 0, 0, 3], source: 4, shifts: [0, 11, 6, 1, 7],
                  filterStarts: [0, 4, 7, 8, 3], filterWidths: [0, 3, 0, 2, 0], pinned: [1, 2, 4],
                  targets: [-1, -1, 10, 4, -1], budget: 6, certifiedImpossible: true)
    }

    /// Counterexample 1 at gate 3 shift 0: chamber 3 shows hue 4 and clashes with the outer vault (unmatched:::0-3).
    static let cxClashEcho: VaultSetting = VaultSetting(shifts: [0, 11, 6, 0, 7])

    /// r03-g16-cx-shade (counterexample 2): parents −1, 0, 0, 1, 2; source hue 0; shifts 0, 7, 4, 9, 10; filters
    /// (0, 0), (8, 0), (2, 4), (2, 4), (3, 2); gate 1 turnable; targets chamber 3 hue 11, chamber 4 dark; budget 6.
    /// The start reads unmatched:3:: (chamber 3 dark); only ``cxShadeSolution`` solves.
    static func cxShade() throws(E) -> Level {
        try Level(id: "r03-g16-cx-shade", parents: [-1, 0, 0, 1, 2], source: 0, shifts: [0, 7, 4, 9, 10],
                  filterStarts: [0, 8, 2, 2, 3], filterWidths: [0, 0, 4, 4, 2], pinned: [2, 3, 4],
                  targets: [-1, -1, -1, 11, 12], budget: 6)
    }

    /// The solution of counterexample 2: gate 1 shift 2; hues 0, 2, 4, 11, 2, chambers 2 and 4 dark.
    static let cxShadeSolution: VaultSetting = VaultSetting(shifts: [0, 2, 4, 9, 10])

    /// r03-g16-cx-nest (counterexample 3): parents −1, 0, 1, 2, 1; source hue 2; shifts 0, 7, 6, 1, 4; filters
    /// (0, 0), (4, 2), (3, 4), (2, 2), (0, 3); gate 2 turnable; targets chamber 2 hue 10, chamber 3 hue 11; budget 6.
    /// The start reads unmatched:2,3:: with chambers 2 and 3 dark; only ``cxNestSolution`` solves.
    static func cxNest() throws(E) -> Level {
        try Level(id: "r03-g16-cx-nest", parents: [-1, 0, 1, 2, 1], source: 2, shifts: [0, 7, 6, 1, 4],
                  filterStarts: [0, 4, 3, 2, 0], filterWidths: [0, 2, 4, 2, 3], pinned: [1, 3, 4],
                  targets: [-1, -1, 10, 11, -1], budget: 6)
    }

    /// The solution of counterexample 3: gate 2 shift 1; hues 2, 9, 10, 11, 1, chambers 2 and 3 lit.
    static let cxNestSolution: VaultSetting = VaultSetting(shifts: [0, 7, 1, 1, 4])

    // MARK: Further levels

    /// r03-g16-duo: 2 chambers; source hue 4; gate 1 turnable at shift 7 behind a filter (0, 3); chamber 1's target
    /// hue 6; budget 6. The start shows hue 11 (unmatched:1::); only shift 2 solves.
    static func duo() throws(E) -> Level {
        try Level(id: "r03-g16-duo", parents: [-1, 0], source: 4, shifts: [0, 7], filterStarts: [0, 0],
                  filterWidths: [0, 3], pinned: [], targets: [-1, 6], budget: 6)
    }

    /// r03-g16-dozen: 12 chambers (the outer vault holds 1, 2, 3; chamber 1 holds 4, 5, 6; chamber 2 holds 7, 8, 9;
    /// chamber 3 holds 10, 11; depth 2, 21 walls); source hue 7; gates 1 and 7 turnable; targets chamber 1 hue 4,
    /// 2 hue 0, 7 hue 2, 8 hue 9, 9 dark; budget 12. The start reads unmatched:1,7:: with chambers 6, 9 and 10 dark;
    /// only gates 1, 7 = 9, 2 solves.
    static func dozen() throws(E) -> Level {
        try Level(id: "r03-g16-dozen", parents: [-1, 0, 0, 0, 1, 1, 1, 2, 2, 2, 3, 3], source: 7,
                  shifts: [0, 7, 5, 4, 10, 7, 4, 7, 9, 11, 11, 5], filterStarts: [0, 0, 2, 3, 11, 1, 6, 8, 2, 10, 9, 8],
                  filterWidths: [0, 0, 2, 0, 0, 4, 2, 0, 0, 4, 2, 4], pinned: [2, 3, 4, 5, 6, 8, 9, 10, 11],
                  targets: [-1, 4, 0, -1, -1, -1, -1, 2, 9, 12, -1, -1], budget: 12)
    }

    /// r03-g16-quad: 6 chambers (parents −1, 0, 1, 1, 0, 4); source hue 2; shifts 0, 1, 0, 0, 5, 7; gate 3 pinned, so
    /// gates 1, 2, 4, 5 turn (20,736 settings, no judgement digest); targets chamber 2 hue 8, 4 hue 7, 5 hue 6; budget
    /// 20. The start reads unmatched:2,5::1-2,1-3,2-3; gates 1, 2, 4, 5 = (2, 4, 5, 11), (3, 3, 5, 11) and
    /// (4, 2, 5, 11) solve.
    static func quad() throws(E) -> Level {
        try Level(id: "r03-g16-quad", parents: [-1, 0, 1, 1, 0, 4], source: 2, shifts: [0, 1, 0, 0, 5, 7],
                  filterStarts: [0, 9, 7, 4, 11, 7], filterWidths: [0, 4, 0, 4, 4, 4], pinned: [3],
                  targets: [-1, -1, 8, -1, 7, 6], budget: 20)
    }

    /// r03-g16-deep: a chain 0 → 1 → 2 → 3 (depth 3); source hue 5; shifts 0, 11, 11, 8; filters (0, 0), (6, 0),
    /// (8, 2), (10, 2); gate 2 pinned; targets chamber 2 hue 6, chamber 3 hue 8; budget 8. The start reads
    /// unmatched:2,3:: with chamber 3 dark; only gates 1, 3 = 2, 2 solves.
    static func deep() throws(E) -> Level {
        try Level(id: "r03-g16-deep", parents: [-1, 0, 1, 2], source: 5, shifts: [0, 11, 11, 8],
                  filterStarts: [0, 6, 8, 10], filterWidths: [0, 0, 2, 2], pinned: [2], targets: [-1, -1, 6, 8],
                  budget: 8)
    }

    /// r03-g16-twin: chamber 1 inside the outer vault holds siblings 2, 3 and 4; source hue 0; shifts 0, 3, 7, 2, 2;
    /// only chamber 3 filtered (0, 2); gates 1 and 4 pinned; targets chamber 2 hue 8, chamber 4 hue 5; budget 8. The
    /// start reads unmatched:2::3-4 (a sibling clash); gate 2 shift 5 with any gate 3 shift but 0, 2 and 5 solves
    /// (9 settings; 11 if sibling walls were ignored).
    static func twin() throws(E) -> Level {
        try Level(id: "r03-g16-twin", parents: [-1, 0, 1, 1, 1], source: 0, shifts: [0, 3, 7, 2, 2],
                  filterStarts: [0, 0, 0, 0, 0], filterWidths: [0, 0, 0, 2, 0], pinned: [1, 4],
                  targets: [-1, -1, 8, -1, 5], budget: 8)
    }

    /// r03-g16-fan: the outer vault holds chambers 1, 2 and 3; source hue 1; shifts 0, 2, 8, 6; filters (0, 0),
    /// (5, 0), (7, 3), (11, 0); gate 2 pinned; targets chamber 1 hue 3, chamber 2 dark, chamber 3 hue 8; budget 8.
    /// The start reads unmatched:3:: with chamber 2 dark (hue 9 on its arc 7 … 9); only gates 1, 3 = 2, 7 solves.
    static func fan() throws(E) -> Level {
        try Level(id: "r03-g16-fan", parents: [-1, 0, 0, 0], source: 1, shifts: [0, 2, 8, 6],
                  filterStarts: [0, 5, 7, 11], filterWidths: [0, 0, 3, 0], pinned: [2], targets: [-1, 3, 12, 8],
                  budget: 8)
    }

    /// The ten fixed levels, in pin order (the four named levels first).
    static func fixtures() throws(E) -> [Level] {
        try [fxSmall(), cxClash(), cxShade(), cxNest(), duo(), dozen(), quad(), deep(), twin(), fan()]
    }

    /// The ids of ``fixtures()``, in order.
    static let ids: [String] = ["r03-g16-fx-small", "r03-g16-cx-clash", "r03-g16-cx-shade", "r03-g16-cx-nest",
                                "r03-g16-duo", "r03-g16-dozen", "r03-g16-quad", "r03-g16-deep", "r03-g16-twin",
                                "r03-g16-fan"]

    /// The turnable gates of each of ``fixtures()``, in order, from the independent model.
    static let turnable: [[Int]] = [[2, 3, 4], [3], [1], [2], [1], [1, 7], [1, 2, 4, 5], [1, 3], [2, 3], [1, 3]]

    /// The setting count (12^turnable) of each of ``fixtures()``.
    static let settingCounts: [Int] = [1_728, 12, 12, 12, 12, 144, 20_736, 144, 144, 144]

    /// The number of solving settings of each of ``fixtures()`` (the certified flag ignored), from the model.
    static let solutionCounts: [Int] = [1, 0, 1, 1, 1, 1, 3, 1, 9, 1]

    /// The start hues of each of ``fixtures()``, in chamber order, from the model.
    static let startHues: [[Int]] = [
        [9, 6, 2, 5, 1, 4, 6], [4, 3, 10, 5, 0], [0, 7, 4, 4, 2], [2, 9, 3, 4, 1], [4, 11],
        [7, 2, 0, 11, 0, 9, 6, 7, 9, 11, 10, 4], [2, 3, 3, 3, 7, 2], [5, 4, 3, 11], [0, 3, 10, 5, 5], [1, 3, 9, 7],
    ]

    /// The start light of each of ``fixtures()``, in chamber order, from the model.
    static let startLit: [[Bool]] = [
        [true, true, true, true, true, true, false], [true, true, true, true, true],
        [true, true, false, false, false], [true, true, false, false, false], [true, true],
        [true, true, true, true, true, true, false, true, true, false, false, true],
        [true, true, true, true, true, true], [true, true, true, false], [true, true, true, true, true],
        [true, true, false, true],
    ]

    /// The start judgement (`canonicalText`, the certified flag applied) of each of ``fixtures()``.
    static let startJudgements: [String] = ["unmatched:2,3,4,6:5:", "impossible", "unmatched:3::", "unmatched:2,3::",
                                            "unmatched:1::", "unmatched:1,7::", "unmatched:2,5::1-2,1-3,2-3",
                                            "unmatched:2,3::", "unmatched:2::3-4", "unmatched:3::"]

    /// The number of turns each of ``fixtures()`` allows at its start (two per turnable gate).
    static let startTurnCounts: [Int] = [6, 2, 2, 2, 2, 4, 8, 4, 4, 4]

    /// The dial turns of `controls` and `directions` (equal lengths; every direction +1 or −1).
    static func turns(_ controls: [Int], _ directions: [Int]) -> [DialTurn] {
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

    /// `value` taken onto the 12 hue steps: ((value % 12) + 12) % 12.
    static func plainWrap(_ value: Int) -> Int {
        ((value % 12) + 12) % 12
    }

    /// Whether `hue` lies on the arc of `width` steps from `start`: (hue − start) wrapped < width.
    static func plainOnArc(_ hue: Int, start: Int, width: Int) -> Bool {
        plainWrap(hue - start) < width
    }

    /// Every chamber's hue as an integer by plain arithmetic: the source, then (parent's hue + shift) wrapped.
    static func plainHues(_ level: Level, _ setting: VaultSetting) -> [Int] {
        var result: [Int] = [level.source]
        for chamber in 1..<level.parents.count {
            result.append(plainWrap(result[level.parents[chamber]] + setting.shifts[chamber]))
        }
        return result
    }

    /// Every chamber's light by plain loops: chamber 0 lit; a chamber lit when its parent is lit and its hue lies off
    /// its filter's arc.
    static func plainLit(_ level: Level, _ setting: VaultSetting) -> [Bool] {
        let hues: [Int] = plainHues(level, setting)
        var result: [Bool] = [true]
        for chamber in 1..<level.parents.count {
            let absorbed: Bool = plainOnArc(hues[chamber], start: level.filterStarts[chamber],
                                            width: level.filterWidths[chamber])
            result.append(result[level.parents[chamber]] && !absorbed)
        }
        return result
    }

    /// Every wall as [lower, higher] by a plain double loop: a parent–child pair or two chambers with one parent
    /// (never chamber 0 as a sibling). The loop order gives the sorted order.
    static func plainWalls(_ level: Level) -> [[Int]] {
        var result: [[Int]] = []
        let count: Int = level.parents.count
        for lower in 0..<count {
            for higher in (lower + 1)..<max(count, lower + 1) {
                let nested: Bool = level.parents[higher] == lower
                let siblings: Bool = lower > 0 && level.parents[lower] == level.parents[higher]
                if nested || siblings { result.append([lower, higher]) }
            }
        }
        return result
    }

    /// Whether chamber `chamber`'s target holds by plain arithmetic: nil without a target (−1); a dark target (12)
    /// when the chamber is dark; a hue target when the chamber is lit with that hue.
    static func plainHolds(_ level: Level, _ setting: VaultSetting, chamber: Int) -> Bool? {
        let target: Int = level.targets[chamber]
        if target == -1 { return nil }
        let lit: Bool = plainLit(level, setting)[chamber]
        if target == 12 { return !lit }
        return lit && plainHues(level, setting)[chamber] == target
    }

    /// The plain judgement text, ignoring the certified flag: "solved" or "unmatched:" + astray + ":" + leaks + ":" +
    /// clashes ("<lower>-<higher>"), each joined by ",".
    static func plainJudge(_ level: Level, _ setting: VaultSetting) -> String {
        let hues: [Int] = plainHues(level, setting)
        let lit: [Bool] = plainLit(level, setting)
        var astray: [String] = []
        var leaks: [String] = []
        var clashes: [String] = []
        for chamber in 0..<level.parents.count {
            let target: Int = level.targets[chamber]
            if target == 12 && lit[chamber] { leaks.append(String(chamber)) }
            if target >= 0 && target <= 11 && !(lit[chamber] && hues[chamber] == target) {
                astray.append(String(chamber))
            }
        }
        for wall in plainWalls(level) where lit[wall[0]] && lit[wall[1]] && hues[wall[0]] == hues[wall[1]] {
            clashes.append("\(wall[0])-\(wall[1])")
        }
        if astray.isEmpty && leaks.isEmpty && clashes.isEmpty { return "solved" }
        let head: String = "unmatched:" + astray.joined(separator: ",") + ":" + leaks.joined(separator: ",")
        return head + ":" + clashes.joined(separator: ",")
    }

    /// The plain verdict text: "impossible" on a certified level, otherwise ``plainJudge(_:_:)``.
    static func plainVerdict(_ level: Level, _ setting: VaultSetting) -> String {
        level.certifiedImpossible ? "impossible" : plainJudge(level, setting)
    }

    /// The gates that are not pinned (chambers 1 … n − 1), ascending.
    static func plainTurnable(_ level: Level) -> [Int] {
        var result: [Int] = []
        for chamber in 1..<level.parents.count where !level.pinned.contains(chamber) { result.append(chamber) }
        return result
    }

    /// The plain setting line: the shifts of gates 1 … n − 1 joined by ",".
    static func plainLine(_ setting: VaultSetting) -> String {
        var parts: [String] = []
        for chamber in 1..<max(setting.shifts.count, 1) { parts.append(String(setting.shifts[chamber])) }
        return parts.joined(separator: ",")
    }

    /// The plain turns at `setting` as (control, direction) pairs: per turnable gate k, (k, +1) then (k, −1).
    static func plainTurns(_ level: Level, _ setting: VaultSetting) -> [(control: Int, direction: Int)] {
        var result: [(control: Int, direction: Int)] = []
        for gate in plainTurnable(level) {
            result.append((gate, 1))
            result.append((gate, -1))
        }
        return result
    }

    /// `setting` after the plain turn (`control`, `direction`): shift (s + direction + 12) % 12.
    static func plainTurned(_ setting: VaultSetting, control: Int, direction: Int) -> VaultSetting {
        var result: VaultSetting = setting
        result.shifts[control] = (setting.shifts[control] + direction + 12) % 12
        return result
    }

    /// Every setting of the level: every shift 0 … 11 of each turnable gate, the first turnable gate slowest (an
    /// odometer); pinned gates at their level values. 12^turnable entries.
    static func allSettings(_ level: Level) -> [VaultSetting] {
        let gates: [Int] = plainTurnable(level)
        var values: [Int] = Array(repeating: 0, count: gates.count)
        var result: [VaultSetting] = []
        while true {
            var setting: VaultSetting = VaultSetting(shifts: level.shifts)
            for slot in 0..<gates.count { setting.shifts[gates[slot]] = values[slot] }
            result.append(setting)
            var slot: Int = values.count - 1
            while slot >= 0 && values[slot] == 11 {
                values[slot] = 0
                slot -= 1
            }
            if slot < 0 { return result }
            values[slot] += 1
        }
    }

    /// The plain breadth-first walk from the start: every reachable setting in visit order (successors in
    /// ``plainTurns(_:_:)`` order), or nil when more than `limit` are reached.
    static func plainReachable(_ level: Level, limit: Int) -> [VaultSetting]? {
        let start: VaultSetting = VaultSetting(shifts: level.shifts)
        var seen: Set<VaultSetting> = [start]
        var queue: [VaultSetting] = [start]
        var head: Int = 0
        while head < queue.count {
            let current: VaultSetting = queue[head]
            head += 1
            for turn in plainTurns(level, current) {
                let next: VaultSetting = plainTurned(current, control: turn.control, direction: turn.direction)
                if seen.contains(next) { continue }
                seen.insert(next)
                if seen.count > limit { return nil }
                queue.append(next)
            }
        }
        return queue
    }

    /// The setting a search prefix fixes (one value per turnable gate in order; a value outside 0 … 11 or a missing
    /// entry keeps the start shift) and which chambers it decides: a chamber whose every gate on the way up to
    /// chamber 0 is pinned or fixed by the prefix.
    static func plainDecided(_ level: Level, prefix: [Int]) -> (setting: VaultSetting, decided: [Bool]) {
        let gates: [Int] = plainTurnable(level)
        var setting: VaultSetting = VaultSetting(shifts: level.shifts)
        var fixed: [Int] = []
        for position in 0..<gates.count where position < prefix.count {
            if prefix[position] >= 0 && prefix[position] <= 11 {
                setting.shifts[gates[position]] = prefix[position]
                fixed.append(gates[position])
            }
        }
        var decided: [Bool] = []
        for chamber in 0..<level.parents.count {
            var walker: Int = chamber
            var known: Bool = true
            while walker != 0 {
                if gates.contains(walker) && !fixed.contains(walker) { known = false }
                walker = level.parents[walker]
            }
            decided.append(known)
        }
        return (setting, decided)
    }

    /// The smallest constraint the decided chambers of `prefix` violate, by plain loops: 0 a decided hue target that
    /// does not hold, 1 a decided dark target that is lit, 2 a wall between two decided lit chambers of one hue; nil
    /// when none fails.
    static func plainFirstViolation(_ level: Level, prefix: [Int]) -> Int? {
        let flags: [Bool] = plainFlags(level, prefix: prefix)
        for constraint in 0..<3 where flags[constraint] { return constraint }
        return nil
    }

    /// The three plain constraint flags (astray, leak, clash) of the decided chambers of `prefix`.
    static func plainFlags(_ level: Level, prefix: [Int]) -> [Bool] {
        let fixed: (setting: VaultSetting, decided: [Bool]) = plainDecided(level, prefix: prefix)
        let hues: [Int] = plainHues(level, fixed.setting)
        let lit: [Bool] = plainLit(level, fixed.setting)
        var flags: [Bool] = [false, false, false]
        for chamber in 0..<level.parents.count where fixed.decided[chamber] {
            let target: Int = level.targets[chamber]
            if target >= 0 && target <= 11 && !(lit[chamber] && hues[chamber] == target) { flags[0] = true }
            if target == 12 && lit[chamber] { flags[1] = true }
        }
        for wall in plainWalls(level) where fixed.decided[wall[0]] && fixed.decided[wall[1]] {
            if lit[wall[0]] && lit[wall[1]] && hues[wall[0]] == hues[wall[1]] { flags[2] = true }
        }
        return flags
    }
}
