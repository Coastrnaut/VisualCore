// SurfaceSonataTestFixtures — feature R03-G14-01 T-R03G1401-007 (agent B). The fixed levels shared by every test file
// of `SurfaceSonataCoreTests` (level, membrane, play, puzzle and counterexample tests), the pin check, a small
// deterministic LCG (seed 1) and an independent plain evaluation of the rules (its own cosine literal list, its own
// ((i % 24) + 24) % 24, its own downhill walk, its own judgement text and its own enumeration and breadth-first walk of
// every setting), written without `CyclicProfile`, `RingTurns` or the kernel's helpers so the tests compare two
// separate evaluations.
//
// Public names (agents C and D use them):
// - Levels (each `throws(SurfaceSonataError)`): `SonataFixtures.fxSmall()`, `cxTeeter()`, `cxClash()`, `cxSteep()`,
//   `solo()`, `wrap()`, `duo()`, `beads4()`, `wide()`, `trio()`; `fixtures()` (all ten, in that order) and `ids`.
// - Per-fixture tables (``SonataFixtures/fixtures()`` order): `turnable`, `settingCounts`, `solutionCounts` (nil for
//   trio, 110,592 settings), `startJudgements` (the flag applied), `startTurnCounts`.
// - Settings: `fxSolution`, `fxWitness` (4 `DialTurn`s), `cxTeeterTie` (frequency 2 phase 10, the bead teeters),
//   `cxClashNearest` (frequency 1 phase 1, both beads collide in sample 22), `cxSteepSolution` (frequency 4 phase 9).
// - Helpers: `checkPin(_:_:_:)`, `dials(_:_:)`, `LCG`, `plainCosine`, `plainWrap(_:)`, `plainHeights(_:_:)`,
//   `plainRoll(_:from:)`, `plainBeads(_:_:)` (`PlainBead`), `plainInCradle(_:bead:sample:)`, `plainJudge(_:_:)`,
//   `plainVerdict(_:_:)`, `plainTurnable(_:)`, `plainLine(_:)`, `plainTurns(_:_:)`, `plainTurned(_:_:control:
//   direction:)`, `allSettings(_:)`, `plainReachable(_:limit:)`.
//
// The ten fixed levels (1 … 4 patches; 1 … 3 turnable; 1 … 4 beads; wrapping cradles in wrap, duo and beads4):
// - r03-g14-fx-small, the certified fixture of the spec (3 patches, patch 2 pinned, 3 beads, budget 8; 2,304
//   settings, one solves: frequencies 4, 3, 2 and phases 1, 2, 1);
// - r03-g14-cx-teeter, counterexample 1 (2 patches, patch 1 pinned, 1 bead, `certifiedImpossible`, 48 settings, none
//   solves; at frequency 2 phase 10 the bead teeters on sample 2 between 100 and 100);
// - r03-g14-cx-clash, counterexample 2 (2 patches, 2 beads, `certifiedImpossible`; at frequency 1 phase 1 both beads
//   roll into sample 22, inside both cradles, and collide);
// - r03-g14-cx-steep, counterexample 3 (2 patches, 1 bead; only frequency 4 phase 9 solves, path 2 → 3 → 4);
// - r03-g14-solo (1 patch, nothing pinned, 1 bead; 48 settings, 2 solve: phase 10 and 11 at frequency 1);
// - r03-g14-wrap (2 patches, bead 0's cradle 22 … 1 wraps; 2 solutions rest on samples 0 and 1);
// - r03-g14-duo (2 patches, both turnable, 2 beads; one solution, bead 0 rolls 4 → 3 → 2 → 1 → 0 → 23);
// - r03-g14-beads4 (3 patches, 4 beads stored out of order 21, 13, 4, 3; one solution);
// - r03-g14-wide (4 patches, patches 0 and 3 pinned, 3 beads, cradle lengths 6, 1, 3, budget 60; 3 solve);
// - r03-g14-trio (4 patches, patch 2 pinned, 3 turnable, 110,592 settings, so no judgement digest; 2,585 solve).
// Every value below was computed before the first build by an independent Python model of the rules (2026-12-22);
// every unflagged level has a solving setting and no start solves.
//
// Pinning rule (tasks.md): a pinned value "RECORD" prints the computed value and fails; the lead pins the value after
// two host runs agree. Explicit types, plain loops, fixed values.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import SurfaceSonataCore

/// The fixed levels and the independent evaluation shared by every test file of `SurfaceSonataCoreTests`.
enum SonataFixtures {
    typealias Level = SurfaceSonataLevel
    typealias E = SurfaceSonataError

    /// Compares `actual` with `pinned`; a pin that is still "RECORD" prints the value and fails, so no placeholder
    /// can pass.
    static func checkPin(_ label: String, _ actual: String, _ pinned: String) {
        if pinned == "RECORD" {
            print("SurfaceSonataCoreTests pin \(label): \(actual)")
            Issue.record("pin \(label) not pinned yet: \(actual)")
        } else {
            #expect(actual == pinned, "pinned \(label)")
        }
    }

    // MARK: The certified fixture and the counterexamples

    /// r03-g14-fx-small (the certified fixture): amplitudes 2, 1, 4, frequencies 4, 1, 2, phases 2, 3, 1, patch 2
    /// pinned; beads on 7, 14, 20 with cradles 8 … 11, 13 … 16, 17 … 19; budget 8. The start reads
    /// unsettled(teetering: [], outside: [0], colliding: []); only ``fxSolution`` solves.
    static func fxSmall() throws(E) -> Level {
        try Level(id: "r03-g14-fx-small", amplitudes: [2, 1, 4], frequencies: [4, 1, 2], phases: [2, 3, 1],
                  pinned: [2], beads: [7, 14, 20], cradleStarts: [8, 13, 17], cradleLengths: [4, 4, 3], budget: 8)
    }

    /// The unique solution of r03-g14-fx-small: patch 0 frequency 4 phase 1, patch 1 frequency 3 phase 2 (patch 2
    /// unchanged). Bead 0 rolls 7 → 8, bead 1 14 → 15 → 16, bead 2 20 → 19.
    static let fxSolution: SonataSetting = SonataSetting(frequencies: [4, 3, 2], phases: [1, 2, 1])

    /// The 4-step witness of r03-g14-fx-small: p0 −1 (control 1), f1 +1 twice (control 2), p1 −1 (control 3).
    static let fxWitness: [DialTurn] = dials([1, 2, 2, 3], [-1, 1, 1, -1])

    /// r03-g14-cx-teeter (counterexample 1): patch 0 amplitude 4 frequency 3 phase 2, patch 1 (pinned) amplitude 4
    /// frequency 3 phase 9; one bead on 2 with cradle 7 … 8; budget 6; `certifiedImpossible`. All 48 settings fail
    /// (42 outside, 6 teeter).
    static func cxTeeter() throws(E) -> Level {
        try Level(id: "r03-g14-cx-teeter", amplitudes: [4, 4], frequencies: [3, 3], phases: [2, 9], pinned: [1],
                  beads: [2], cradleStarts: [7], cradleLengths: [2], budget: 6, certifiedImpossible: true)
    }

    /// The teeter of counterexample 1: patch 0 at frequency 2 phase 10 (5 steps from the start); the bead sits at 128
    /// between two neighbours at 100 and teeters (unsettled:0::).
    static let cxTeeterTie: SonataSetting = SonataSetting(frequencies: [2, 3], phases: [10, 9])

    /// r03-g14-cx-clash (counterexample 2): patch 0 amplitude 3 frequency 1 phase 10, patch 1 (pinned) amplitude 4
    /// frequency 1 phase 7; beads on 3 and 16 with cradles 22 … 23 and 21 … 22; budget 6; `certifiedImpossible`. The
    /// start reads unsettled::0,1:0,1 (both beads rest on 20); no setting solves.
    static func cxClash() throws(E) -> Level {
        try Level(id: "r03-g14-cx-clash", amplitudes: [3, 4], frequencies: [1, 1], phases: [10, 7], pinned: [1],
                  beads: [3, 16], cradleStarts: [22, 21], cradleLengths: [2, 2], budget: 6, certifiedImpossible: true)
    }

    /// The nearest collision of counterexample 2: patch 0 at frequency 1 phase 1 (3 steps from the start); bead 0
    /// rolls 3 → 2 → 1 → 0 → 23 → 22 and bead 1 16 → … → 22, inside both cradles (unsettled:::0,1).
    static let cxClashNearest: SonataSetting = SonataSetting(frequencies: [1, 1], phases: [1, 7])

    /// r03-g14-cx-steep (counterexample 3): patch 0 amplitude 2 frequency 4 phase 1, patch 1 (pinned) amplitude 3
    /// frequency 2 phase 5; one bead on 2 with cradle 4 … 5; budget 6. Only ``cxSteepSolution`` solves.
    static func cxSteep() throws(E) -> Level {
        try Level(id: "r03-g14-cx-steep", amplitudes: [2, 3], frequencies: [4, 2], phases: [1, 5], pinned: [1],
                  beads: [2], cradleStarts: [4], cradleLengths: [2], budget: 6)
    }

    /// The solution of counterexample 3: patch 0 at frequency 4 phase 9; the bead's neighbours are −20 (left) and
    /// −24 (right) below its −14, so it rolls right 2 → 3 → 4 and rests on −28.
    static let cxSteepSolution: SonataSetting = SonataSetting(frequencies: [4, 2], phases: [9, 5])

    // MARK: Further levels

    /// r03-g14-solo: one patch (amplitude 2, frequency 1, phase 4), nothing pinned, one bead on 3 with cradle
    /// 14 … 17; budget 10. 48 settings; frequency 1 phase 10 and phase 11 solve.
    static func solo() throws(E) -> Level {
        try Level(id: "r03-g14-solo", amplitudes: [2], frequencies: [1], phases: [4], pinned: [], beads: [3],
                  cradleStarts: [14], cradleLengths: [4], budget: 10)
    }

    /// r03-g14-wrap: amplitudes 4, 4, frequencies 3, 2, phases 6, 8, patch 1 pinned; beads on 5 and 7 with the
    /// wrapping cradle 22 … 1 (start 22, length 4) and cradle 10 … 11; budget 12. 48 settings; frequency 2 phase 5
    /// (bead 0 rests on 0) and frequency 3 phase 3 (bead 0 rests on 1) solve.
    static func wrap() throws(E) -> Level {
        try Level(id: "r03-g14-wrap", amplitudes: [4, 4], frequencies: [3, 2], phases: [6, 8], pinned: [1],
                  beads: [5, 7], cradleStarts: [22, 10], cradleLengths: [4, 2], budget: 12)
    }

    /// r03-g14-duo: amplitudes 4, 2, frequencies 4, 2, phases 6, 10, nothing pinned; beads on 4 and 16 with cradles
    /// 23 … 2 (wrapping) and 21; budget 20. 2,304 settings; only frequencies 2, 3 and phases 8, 3 solve.
    static func duo() throws(E) -> Level {
        try Level(id: "r03-g14-duo", amplitudes: [4, 2], frequencies: [4, 2], phases: [6, 10], pinned: [],
                  beads: [4, 16], cradleStarts: [23, 21], cradleLengths: [4, 1], budget: 20)
    }

    /// r03-g14-beads4: amplitudes 4, 3, 3, frequencies 1, 2, 2, phases 2, 1, 10, patch 1 pinned; four beads stored
    /// out of order (21, 13, 4, 3) with cradles 15 … 17, 10 … 12, 4 … 9 and 23 … 1 (wrapping); budget 24. 2,304
    /// settings; only frequencies 3, 2, 4 and phases 4, 1, 7 solve.
    static func beads4() throws(E) -> Level {
        try Level(id: "r03-g14-beads4", amplitudes: [4, 3, 3], frequencies: [1, 2, 2], phases: [2, 1, 10],
                  pinned: [1], beads: [21, 13, 4, 3], cradleStarts: [15, 10, 4, 23], cradleLengths: [3, 3, 6, 3],
                  budget: 24)
    }

    /// r03-g14-wide: amplitudes 1, 1, 4, 3, frequencies 3, 2, 2, 2, phases 3, 2, 5, 7, patches 0 and 3 pinned; beads
    /// on 12, 6, 21 with cradles 7 … 12, 11 and 19 … 21; budget 60. 2,304 settings; 3 solve.
    static func wide() throws(E) -> Level {
        try Level(id: "r03-g14-wide", amplitudes: [1, 1, 4, 3], frequencies: [3, 2, 2, 2], phases: [3, 2, 5, 7],
                  pinned: [0, 3], beads: [12, 6, 21], cradleStarts: [7, 11, 19], cradleLengths: [6, 1, 3],
                  budget: 60)
    }

    /// r03-g14-trio: amplitudes 3, 1, 2, 4, frequencies 2, 3, 1, 4, phases 4, 7, 0, 9, patch 2 pinned (3 turnable);
    /// beads on 9 and 18 with cradles 3 … 5 and 13 … 17; budget 40. 110,592 settings (no judgement digest); 2,585
    /// solve.
    static func trio() throws(E) -> Level {
        try Level(id: "r03-g14-trio", amplitudes: [3, 1, 2, 4], frequencies: [2, 3, 1, 4], phases: [4, 7, 0, 9],
                  pinned: [2], beads: [9, 18], cradleStarts: [3, 13], cradleLengths: [3, 5], budget: 40)
    }

    /// The ten fixed levels, in pin order (the four named levels first).
    static func fixtures() throws(E) -> [Level] {
        try [fxSmall(), cxTeeter(), cxClash(), cxSteep(), solo(), wrap(), duo(), beads4(), wide(), trio()]
    }

    /// The ids of ``fixtures()``, in order.
    static let ids: [String] = ["r03-g14-fx-small", "r03-g14-cx-teeter", "r03-g14-cx-clash", "r03-g14-cx-steep",
                                "r03-g14-solo", "r03-g14-wrap", "r03-g14-duo", "r03-g14-beads4", "r03-g14-wide",
                                "r03-g14-trio"]

    /// The turnable patches of each of ``fixtures()``, in order, from the independent model.
    static let turnable: [[Int]] = [[0, 1], [0], [0], [0], [0], [0], [0, 1], [0, 2], [1, 2], [0, 1, 3]]

    /// The setting count (48^turnable) of each of ``fixtures()``.
    static let settingCounts: [Int] = [2_304, 48, 48, 48, 48, 48, 2_304, 2_304, 2_304, 110_592]

    /// The number of solving settings of each of ``fixtures()`` (the certified flag ignored), from the model; trio's
    /// 2,585 of 110,592 is not enumerated by the tests (nil).
    static let solutionCounts: [Int?] = [1, 0, 0, 1, 2, 2, 1, 1, 3, nil]

    /// The start judgement (`canonicalText`, the certified flag applied) of each of ``fixtures()``.
    static let startJudgements: [String] = ["unsettled::0:", "impossible", "impossible", "unsettled::0:",
                                            "unsettled::0:", "unsettled::0,1:0,1", "unsettled::0,1:",
                                            "unsettled::0,1,3:1,2,3", "unsettled::1,2:1,2", "unsettled::0:"]

    /// The number of turns each of ``fixtures()`` allows at its start (frequency stops left out).
    static let startTurnCounts: [Int] = [6, 4, 3, 3, 3, 4, 7, 7, 8, 11]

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

    /// `value` taken onto the 24 samples: ((value % 24) + 24) % 24.
    static func plainWrap(_ value: Int) -> Int {
        ((value % 24) + 24) % 24
    }

    /// The 24 heights of `level` at `setting` by plain loops: Σ amplitude · plainCosine[(f · x + 2 · φ) wrapped].
    static func plainHeights(_ level: Level, _ setting: SonataSetting) -> [Int] {
        var result: [Int] = []
        for x in 0..<24 {
            var sum: Int = 0
            for patch in 0..<level.amplitudes.count {
                let index: Int = plainWrap(setting.frequencies[patch] * x + 2 * setting.phases[patch])
                sum += level.amplitudes[patch] * plainCosine[index]
            }
            result.append(sum)
        }
        return result
    }

    /// The plain downhill walk from `start` on `heights`: the path (start first) and whether it ends teetering.
    static func plainRoll(_ heights: [Int], from start: Int) -> (path: [Int], teeters: Bool) {
        var here: Int = start
        var path: [Int] = [start]
        while true {
            let left: Int = plainWrap(here - 1)
            let right: Int = plainWrap(here + 1)
            let dropLeft: Int = heights[here] - heights[left]
            let dropRight: Int = heights[here] - heights[right]
            if dropLeft <= 0 && dropRight <= 0 { return (path, false) }
            if dropLeft > 0 && dropLeft == dropRight { return (path, true) }
            here = dropLeft > dropRight ? left : right
            path.append(here)
        }
    }

    /// Whether `sample` lies in bead `bead`'s cradle by plain arithmetic.
    static func plainInCradle(_ level: Level, bead: Int, sample: Int) -> Bool {
        plainWrap(sample - level.cradleStarts[bead]) < level.cradleLengths[bead]
    }

    /// One bead by the independent evaluation.
    struct PlainBead: Equatable {
        let path: [Int]
        let teeters: Bool
        let inCradle: Bool
        let colliding: Bool
        /// Where the bead stops.
        var rest: Int { path[path.count - 1] }
    }

    /// Every bead of `level` at `setting` by the independent evaluation, in bead order.
    static func plainBeads(_ level: Level, _ setting: SonataSetting) -> [PlainBead] {
        let heights: [Int] = plainHeights(level, setting)
        var rolls: [(path: [Int], teeters: Bool)] = []
        for start in level.beads { rolls.append(plainRoll(heights, from: start)) }
        var result: [PlainBead] = []
        for bead in 0..<rolls.count {
            let rest: Int = rolls[bead].path[rolls[bead].path.count - 1]
            var shared: Bool = false
            for other in 0..<rolls.count where other != bead && !rolls[other].teeters && !rolls[bead].teeters {
                if rolls[other].path[rolls[other].path.count - 1] == rest { shared = true }
            }
            let inside: Bool = !rolls[bead].teeters && plainInCradle(level, bead: bead, sample: rest)
            result.append(PlainBead(path: rolls[bead].path, teeters: rolls[bead].teeters, inCradle: inside,
                                    colliding: shared))
        }
        return result
    }

    /// The plain judgement text, ignoring the certified flag: "solved" or "unsettled:" + teetering + ":" + outside +
    /// ":" + colliding, each joined by ",".
    static func plainJudge(_ level: Level, _ setting: SonataSetting) -> String {
        var teetering: [String] = []
        var outside: [String] = []
        var colliding: [String] = []
        let beads: [PlainBead] = plainBeads(level, setting)
        for bead in 0..<beads.count {
            if beads[bead].teeters { teetering.append(String(bead)) }
            if !beads[bead].teeters && !beads[bead].inCradle { outside.append(String(bead)) }
            if beads[bead].colliding { colliding.append(String(bead)) }
        }
        if teetering.isEmpty && outside.isEmpty && colliding.isEmpty { return "solved" }
        let head: String = "unsettled:" + teetering.joined(separator: ",") + ":" + outside.joined(separator: ",")
        return head + ":" + colliding.joined(separator: ",")
    }

    /// The plain verdict text: "impossible" on a certified level, otherwise ``plainJudge(_:_:)``.
    static func plainVerdict(_ level: Level, _ setting: SonataSetting) -> String {
        level.certifiedImpossible ? "impossible" : plainJudge(level, setting)
    }

    /// The patches that are not pinned, ascending.
    static func plainTurnable(_ level: Level) -> [Int] {
        var result: [Int] = []
        for patch in 0..<level.amplitudes.count where !level.pinned.contains(patch) { result.append(patch) }
        return result
    }

    /// The plain setting line: "f<k>=<f>,p<k>=<φ>" per patch joined by ";".
    static func plainLine(_ setting: SonataSetting) -> String {
        var parts: [String] = []
        for patch in 0..<setting.frequencies.count {
            parts.append("f\(patch)=\(setting.frequencies[patch]),p\(patch)=\(setting.phases[patch])")
        }
        return parts.joined(separator: ";")
    }

    /// The plain turns at `setting` as (control, direction) pairs: per turnable patch k, (2k, +1) unless frequency 4,
    /// (2k, −1) unless frequency 1, (2k + 1, +1), (2k + 1, −1).
    static func plainTurns(_ level: Level, _ setting: SonataSetting) -> [(control: Int, direction: Int)] {
        var result: [(control: Int, direction: Int)] = []
        for patch in plainTurnable(level) {
            if setting.frequencies[patch] < 4 { result.append((2 * patch, 1)) }
            if setting.frequencies[patch] > 1 { result.append((2 * patch, -1)) }
            result.append((2 * patch + 1, 1))
            result.append((2 * patch + 1, -1))
        }
        return result
    }

    /// `setting` after the plain turn (`control`, `direction`): frequency ± 1 or phase (φ ± 1 + 12) % 12.
    static func plainTurned(_ setting: SonataSetting, control: Int, direction: Int) -> SonataSetting {
        var result: SonataSetting = setting
        let patch: Int = control / 2
        if control % 2 == 0 {
            result.frequencies[patch] += direction
        } else {
            result.phases[patch] = (setting.phases[patch] + direction + 12) % 12
        }
        return result
    }

    /// Every setting of the level: every value 0 … 47 (frequency value / 12 + 1, phase value % 12) of each turnable
    /// patch, the first turnable patch slowest; pinned patches at their level values. 48^turnable entries.
    static func allSettings(_ level: Level) -> [SonataSetting] {
        let patches: [Int] = plainTurnable(level)
        var values: [Int] = Array(repeating: 0, count: patches.count)
        var result: [SonataSetting] = []
        while true {
            var setting: SonataSetting = SonataSetting(frequencies: level.frequencies, phases: level.phases)
            for slot in 0..<patches.count {
                setting.frequencies[patches[slot]] = values[slot] / 12 + 1
                setting.phases[patches[slot]] = values[slot] % 12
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
    static func plainReachable(_ level: Level, limit: Int) -> [SonataSetting]? {
        let start: SonataSetting = SonataSetting(frequencies: level.frequencies, phases: level.phases)
        var seen: Set<SonataSetting> = [start]
        var queue: [SonataSetting] = [start]
        var head: Int = 0
        while head < queue.count {
            let current: SonataSetting = queue[head]
            head += 1
            for turn in plainTurns(level, current) {
                let next: SonataSetting = plainTurned(current, control: turn.control, direction: turn.direction)
                if seen.contains(next) { continue }
                seen.insert(next)
                if seen.count > limit { return nil }
                queue.append(next)
            }
        }
        return queue
    }
}
