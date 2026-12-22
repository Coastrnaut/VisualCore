// SpectrumGardenTestFixtures — feature R03-G13-01 T-R03G1301-007 (agent B). The fixed levels shared by every test
// file of `SpectrumGardenCoreTests` (level, light, play, puzzle and counterexample tests), the pin check, a small
// deterministic LCG and an independent plain evaluation of the rules (its own orthogonal adjacency loop over rows and
// columns in `CellGrid.pairs` order, its own (sum) % 12 mix, its own judgement text and its own enumeration of every
// setting), written without `CellGrid`, `HueStep` or the kernel's helpers so the tests compare two separate
// evaluations.
//
// The ten fixed levels (2 × 2 … 6 × 6; one to five turnable lamps; with and without soil):
// - r03-g13-fx-small, the certified fixture of the spec (3 × 3, no soil, 3 turnable lamps, 1,728 settings, one
//   solves: lamp hues 1, 0, 1, 7, 5);
// - r03-g13-cx-twins, counterexample 1 (2 × 2, `certifiedImpossible`, 144 settings, none solves);
// - r03-g13-cx-shadow, counterexample 2 (2 × 2, `certifiedImpossible`, 12 settings leave a stray flower r1c0);
// - r03-g13-cx-wrap, counterexample 3 (2 × 2, soil r1c0, 12 of 144 settings solve; 7 + 9 wraps to 4);
// - r03-g13-pair (2 × 3, 1 turnable lamp, soil r0c2 and r1c2, 12 settings, 1 solves);
// - r03-g13-belt (3 × 4 chequered, no soil, 2 turnable lamps, 144 settings, 1 solves);
// - r03-g13-quad (4 × 4, 5 soil beds, 4 turnable lamps, 20,736 settings, 11 solve; no digest);
// - r03-g13-star (5 × 5, 14 soil beds, 3 turnable lamps, 1,728 settings, 1 solves);
// - r03-g13-tall (6 × 3, 4 soil beds, 5 turnable lamps, 248,832 settings, 12 solve);
// - r03-g13-wide (6 × 6, 17 soil beds, 5 turnable lamps, 248,832 settings, 11 solve).
// Every value below was computed before the first build by an independent Python model of the rules (2026-12-22);
// every unflagged level has a solving setting and no start solves.
//
// Pinning rule (tasks.md): a pinned value "RECORD" prints the computed value and fails; the lead pins the value after
// two host runs agree. Explicit types, plain loops, fixed values.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import SpectrumGardenCore

/// The fixed levels and the independent evaluation shared by every test file of `SpectrumGardenCoreTests`.
enum GardenFixtures {
    typealias Level = SpectrumGardenLevel
    typealias E = SpectrumGardenError

    /// Compares `actual` with `pinned`; a pin that is still "RECORD" prints the value and fails, so no placeholder
    /// can pass.
    static func checkPin(_ label: String, _ actual: String, _ pinned: String) {
        if pinned == "RECORD" {
            print("SpectrumGardenCoreTests pin \(label): \(actual)")
            Issue.record("pin \(label) not pinned yet: \(actual)")
        } else {
            #expect(actual == pinned, "pinned \(label)")
        }
    }

    // MARK: The certified fixture and the counterexamples

    /// r03-g13-fx-small (the certified fixture): 3 × 3, lamps on the corners and the centre (0, 2, 4, 6, 8) with
    /// hues 10, 2, 1, 7, 5, pinned r1c1 and r2c2; flowers on the edges (1, 3, 5, 7) with bloom hues 1, 5, 4, 3,
    /// pattern r0c1, r1c2, r2c1; 12 panes 5, 8, 4, 2, 0, 5, 2, 8, 11, 2, 0, 3; budget 9. The start mixes 0, 9, 6, 3
    /// read mismatched(closed: [1, 5], stray: []); only ``fxSolution`` solves.
    static func fxSmall() throws(E) -> Level {
        try Level(id: "r03-g13-fx-small", rows: 3, columns: 3, lamps: [0, 2, 4, 6, 8], flowers: [1, 3, 5, 7],
                  lampHues: [10, 2, 1, 7, 5], pinned: [4, 8], blooms: [1, 5, 4, 3], pattern: [1, 5, 7],
                  panes: [5, 8, 4, 2, 0, 5, 2, 8, 11, 2, 0, 3], budget: 9)
    }

    /// The unique solution of r03-g13-fx-small: lamp hues 1, 0, 1, 7, 5 (mixes 1, 0, 4, 3).
    static let fxSolution: GardenSetting = GardenSetting(hues: [1, 0, 1, 7, 5])

    /// The 5-step witness of r03-g13-fx-small: r0c0 +1 three times (10 → 1), then r0c2 −1 twice (2 → 0).
    static let fxWitness: [DialTurn] = dials([0, 0, 0, 2, 2], [1, 1, 1, -1, -1])

    /// r03-g13-cx-twins (counterexample 1): 2 × 2, lamps r0c0 and r1c1 (hues 3 and 8, both turnable), flowers r0c1
    /// (bloom 6) and r1c0 (bloom 2), both marked; panes 1, 0, 4, 0; `certifiedImpossible`. None of 144 settings solves
    /// (120 mismatched:1,2:, 12 mismatched:1:, 12 mismatched:2:).
    static func cxTwins() throws(E) -> Level {
        try Level(id: "r03-g13-cx-twins", rows: 2, columns: 2, lamps: [0, 3], flowers: [1, 2], lampHues: [3, 8],
                  pinned: [], blooms: [6, 2], pattern: [1, 2], panes: [1, 0, 4, 0], budget: 6,
                  certifiedImpossible: true)
    }

    /// r03-g13-cx-shadow (counterexample 2): cx-twins with r1c0 bloom 1 and unmarked, `certifiedImpossible`. 12
    /// settings read mismatched::2 (a stray only) and 132 mismatched:1:; none solves.
    static func cxShadow() throws(E) -> Level {
        try Level(id: "r03-g13-cx-shadow", rows: 2, columns: 2, lamps: [0, 3], flowers: [1, 2], lampHues: [3, 8],
                  pinned: [], blooms: [6, 1], pattern: [1], panes: [1, 0, 4, 0], budget: 6, certifiedImpossible: true)
    }

    /// r03-g13-cx-wrap (counterexample 3): 2 × 2, lamps r0c0 and r1c1 (hues 7 and 8), one flower r0c1 (bloom 4,
    /// marked), soil r1c0, panes 0, 0. The start (7 + 8 = 3) reads mismatched:1:; r1c1 +1 (7 + 9 = 16 = 4) solves;
    /// 12 of 144 settings solve.
    static func cxWrap() throws(E) -> Level {
        try Level(id: "r03-g13-cx-wrap", rows: 2, columns: 2, lamps: [0, 3], flowers: [1], lampHues: [7, 8],
                  pinned: [], blooms: [4], pattern: [1], panes: [0, 0], budget: 6)
    }

    // MARK: Further levels

    /// r03-g13-pair: 2 × 3, lamps 0 and 4 (r1c1 pinned), flowers 1 (marked) and 3, soil 2 and 5. 12 settings; only
    /// lamp hues 1, 7 solve.
    static func pair() throws(E) -> Level {
        try Level(id: "r03-g13-pair", rows: 2, columns: 3, lamps: [0, 4], flowers: [1, 3], lampHues: [7, 7],
                  pinned: [4], blooms: [11, 5], pattern: [1], panes: [2, 9, 1, 4], budget: 6)
    }

    /// r03-g13-belt: 3 × 4 chequered (lamps on even row + column), no soil, turnable lamps r0c2 and r2c0, 17 panes.
    /// 144 settings; only lamp hues 10, 6, 11, 8, 5, 8 solve.
    static func belt() throws(E) -> Level {
        try Level(id: "r03-g13-belt", rows: 3, columns: 4, lamps: [0, 2, 5, 7, 8, 10], flowers: [1, 3, 4, 6, 9, 11],
                  lampHues: [10, 0, 11, 8, 0, 8], pinned: [0, 5, 7, 10], blooms: [5, 2, 11, 11, 3, 0],
                  pattern: [3, 4, 9], panes: [0, 1, 1, 5, 2, 11, 10, 4, 4, 9, 3, 9, 0, 9, 10, 2, 6], budget: 12)
    }

    /// r03-g13-quad: 4 × 4, 5 lamps (r3c1 pinned, 4 turnable), 6 flowers, 5 soil beds, 8 panes. 20,736 settings, so
    /// no judgement digest; 11 solve.
    static func quad() throws(E) -> Level {
        try Level(id: "r03-g13-quad", rows: 4, columns: 4, lamps: [0, 2, 9, 11, 13], flowers: [1, 4, 6, 8, 10, 14],
                  lampHues: [3, 3, 11, 7, 7], pinned: [13], blooms: [9, 11, 3, 11, 1, 5], pattern: [1, 6, 10, 14],
                  panes: [3, 9, 8, 2, 5, 9, 7, 10], budget: 24)
    }

    /// r03-g13-star: 5 × 5, 5 lamps round the centre (r2c2 and r3c1 pinned, 3 turnable), 6 flowers, 14 soil beds, 14
    /// panes. 1,728 settings; only lamp hues 3, 8, 8, 5, 4 solve.
    static func star() throws(E) -> Level {
        try Level(id: "r03-g13-star", rows: 5, columns: 5, lamps: [6, 8, 12, 16, 18], flowers: [1, 7, 11, 13, 17, 23],
                  lampHues: [4, 3, 8, 5, 0], pinned: [12, 16], blooms: [9, 4, 8, 10, 5, 6], pattern: [7, 11, 13, 17],
                  panes: [3, 4, 1, 11, 6, 7, 2, 1, 1, 0, 6, 8, 4, 0], budget: 30)
    }

    /// r03-g13-tall: 6 × 3, 7 lamps (r2c1 and r3c0 pinned, 5 turnable), 7 flowers, 4 soil beds, 13 panes. 248,832
    /// settings; 12 solve.
    static func tall() throws(E) -> Level {
        try Level(id: "r03-g13-tall", rows: 6, columns: 3, lamps: [0, 2, 7, 9, 11, 15, 17],
                  flowers: [1, 3, 5, 6, 8, 10, 16], lampHues: [3, 0, 5, 7, 11, 3, 6], pinned: [7, 9],
                  blooms: [11, 8, 6, 10, 6, 7, 0], pattern: [1, 5, 6, 8, 16],
                  panes: [9, 4, 11, 5, 11, 11, 10, 8, 0, 7, 3, 10, 0], budget: 40)
    }

    /// r03-g13-wide: 6 × 6, 8 lamps (r0c3, r2c2 and r5c5 pinned, 5 turnable), 11 flowers, 17 soil beds, 15 panes,
    /// budget 60. 248,832 settings; 11 solve.
    static func wide() throws(E) -> Level {
        try Level(id: "r03-g13-wide", rows: 6, columns: 6, lamps: [0, 3, 8, 14, 21, 27, 30, 35],
                  flowers: [1, 2, 6, 9, 13, 15, 20, 26, 28, 31, 34], lampHues: [9, 3, 10, 6, 1, 6, 5, 1],
                  pinned: [3, 14, 35], blooms: [4, 5, 6, 2, 8, 4, 10, 6, 1, 9, 5], pattern: [1, 9, 13, 20, 28, 34],
                  panes: [9, 1, 7, 4, 0, 0, 2, 10, 9, 7, 11, 5, 5, 0, 4], budget: 60)
    }

    /// The ten fixed levels, in pin order (the four named levels first).
    static func fixtures() throws(E) -> [Level] {
        try [fxSmall(), cxTwins(), cxShadow(), cxWrap(), pair(), belt(), quad(), star(), tall(), wide()]
    }

    /// The ids of ``fixtures()``, in order.
    static let ids: [String] = ["r03-g13-fx-small", "r03-g13-cx-twins", "r03-g13-cx-shadow", "r03-g13-cx-wrap",
                                "r03-g13-pair", "r03-g13-belt", "r03-g13-quad", "r03-g13-star", "r03-g13-tall",
                                "r03-g13-wide"]

    /// The turnable lamps of each of ``fixtures()``, in order, from the independent model.
    static let turnable: [[Int]] = [[0, 2, 6], [0, 3], [0, 3], [0, 3], [0], [2, 8], [0, 2, 9, 11], [6, 8, 18],
                                    [0, 2, 11, 15, 17], [0, 8, 21, 27, 30]]

    /// The setting count (12^turnable) of each of ``fixtures()``.
    static let settingCounts: [Int] = [1_728, 144, 144, 144, 12, 144, 20_736, 1_728, 248_832, 248_832]

    /// The number of solving settings of each of ``fixtures()`` (the certified flag ignored), from the model.
    static let solutionCounts: [Int] = [1, 0, 0, 12, 1, 1, 11, 1, 12, 11]

    /// The pane count of each of ``fixtures()``.
    static let paneCounts: [Int] = [12, 4, 4, 2, 4, 17, 8, 14, 13, 15]

    /// The soil-bed count of each of ``fixtures()``.
    static let soilCounts: [Int] = [0, 0, 0, 1, 2, 0, 5, 14, 4, 17]

    /// The start judgement (`canonicalText`, the certified flag applied) of each of ``fixtures()``.
    static let startJudgements: [String] = ["mismatched:1,5:", "impossible", "impossible", "mismatched:1:",
                                            "mismatched:1:", "mismatched:3,4,9:", "mismatched:1,6,10:",
                                            "mismatched:7,11,13,17:", "mismatched:5,8,16:", "mismatched:1,9,20,28:"]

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

        /// A generator starting at `seed`.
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

    /// One pane by the independent evaluation: its lamp bed, its flower bed and its transfer.
    struct PlainPane: Equatable {
        let lamp: Int
        let flower: Int
        let transfer: Int
    }

    /// The panes by row and column arithmetic: every bed in row-major order, its east partner before its south
    /// partner, kept when one is a lamp and the other a flower; the i-th kept pair takes `level.panes[i]`.
    static func plainPanes(_ level: Level) -> [PlainPane] {
        var result: [PlainPane] = []
        for bed in 0..<(level.rows * level.columns) {
            var partners: [Int] = []
            if bed % level.columns + 1 < level.columns { partners.append(bed + 1) }
            if bed / level.columns + 1 < level.rows { partners.append(bed + level.columns) }
            for other in partners {
                var ends: (lamp: Int, flower: Int)? = nil
                if level.lamps.contains(bed) && level.flowers.contains(other) { ends = (bed, other) }
                if level.flowers.contains(bed) && level.lamps.contains(other) { ends = (other, bed) }
                guard let found = ends, result.count < level.panes.count else { continue }
                result.append(PlainPane(lamp: found.lamp, flower: found.flower, transfer: level.panes[result.count]))
            }
        }
        return result
    }

    /// The plain mix of flower bed `flower` at lamp hues `hues` (``SpectrumGardenLevel/lamps`` order): the sum of
    /// (lamp hue + transfer) over the flower's panes, then % 12.
    static func plainMix(_ level: Level, _ hues: [Int], flower: Int) -> Int {
        var sum: Int = 0
        for pane in plainPanes(level) where pane.flower == flower {
            for index in 0..<level.lamps.count where level.lamps[index] == pane.lamp {
                sum += hues[index] + pane.transfer
            }
        }
        return sum % 12
    }

    /// The plain judgement text of `hues`, ignoring the certified flag: "solved", or "mismatched:" + the marked
    /// flowers whose mix is not their bloom hue joined by "," + ":" + the unmarked flowers whose mix is joined by ",".
    static func plainJudge(_ level: Level, _ hues: [Int]) -> String {
        var closed: [String] = []
        var stray: [String] = []
        for index in 0..<level.flowers.count {
            let flower: Int = level.flowers[index]
            let open: Bool = plainMix(level, hues, flower: flower) == level.blooms[index]
            if level.pattern.contains(flower) && !open { closed.append(String(flower)) }
            if !level.pattern.contains(flower) && open { stray.append(String(flower)) }
        }
        if closed.isEmpty && stray.isEmpty { return "solved" }
        return "mismatched:" + closed.joined(separator: ",") + ":" + stray.joined(separator: ",")
    }

    /// The plain verdict text: "impossible" on a certified level, otherwise ``plainJudge(_:_:)``.
    static func plainVerdict(_ level: Level, _ hues: [Int]) -> String {
        level.certifiedImpossible ? "impossible" : plainJudge(level, hues)
    }

    /// The lamps that are not pinned, ascending.
    static func plainTurnable(_ level: Level) -> [Int] {
        var result: [Int] = []
        for lamp in level.lamps where !level.pinned.contains(lamp) { result.append(lamp) }
        return result
    }

    /// Every setting of the level: every hue combination of the turnable lamps (row-major, the first lamp slowest),
    /// pinned lamps at their level hue. 12^turnable entries.
    static func allSettings(_ level: Level) -> [GardenSetting] {
        let turnableLamps: [Int] = plainTurnable(level)
        var positions: [Int] = []
        for lamp in turnableLamps {
            for index in 0..<level.lamps.count where level.lamps[index] == lamp { positions.append(index) }
        }
        var values: [Int] = Array(repeating: 0, count: positions.count)
        var result: [GardenSetting] = []
        while true {
            var hues: [Int] = level.lampHues
            for slot in 0..<positions.count { hues[positions[slot]] = values[slot] }
            result.append(GardenSetting(hues: hues))
            var slot: Int = values.count - 1
            while slot >= 0 && values[slot] == 11 {
                values[slot] = 0
                slot -= 1
            }
            if slot < 0 { return result }
            values[slot] += 1
        }
    }

    /// The plain breadth-first walk from the start: every reachable setting's hues in visit order (successors: each
    /// turnable lamp in row-major order, +1 then −1, by (h ± 1 + 12) % 12), or nil when more than `limit` are reached.
    static func plainReachable(_ level: Level, limit: Int) -> [[Int]]? {
        let turnableLamps: [Int] = plainTurnable(level)
        var seen: Set<[Int]> = [level.lampHues]
        var queue: [[Int]] = [level.lampHues]
        var head: Int = 0
        while head < queue.count {
            let current: [Int] = queue[head]
            head += 1
            for lamp in turnableLamps {
                for direction in [1, -1] {
                    var next: [Int] = current
                    for index in 0..<level.lamps.count where level.lamps[index] == lamp {
                        next[index] = (next[index] + direction + 12) % 12
                    }
                    if seen.contains(next) { continue }
                    seen.insert(next)
                    if seen.count > limit { return nil }
                    queue.append(next)
                }
            }
        }
        return queue
    }
}
