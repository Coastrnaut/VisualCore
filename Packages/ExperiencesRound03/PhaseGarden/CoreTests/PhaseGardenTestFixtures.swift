// PhaseGardenTestFixtures — feature R03-G21-01 T-R03G2101-003 (agent A). The fixed levels shared by every test file
// of `PhaseGardenCoreTests` (level, run, play, puzzle and counterexample tests), the pin check, a small deterministic
// linear congruential sequence (seed 1) and an independent plain evaluation of the rules: its own slot by `t % loop`,
// its own growth, a literal fixed-point bloom closure (repeat until nothing changes: every unbloomed target of a
// bloomed source receives that link's nudge exactly once), its own resets and lone counts, its own judgement text
// (sync, hold and wilt found separately and then combined, with the rule variants the clarifications rejected) and
// its own enumeration of every loop, written without `RingTurns` or the kernel's helpers, so the tests compare two
// separate evaluations.
//
// Public names (binding for agents B, C and D, brief of R03-G21-01):
// - Levels (each `static func <name>() throws(PhaseGardenError) -> PhaseGardenLevel`): `PhaseGardenFixtures.fxSmall()`,
//   `cxCascade()`, `cxWilt()`, `cxLate()`, `pair()`, `trio()`, `quad()`, `locked()`, `wide()`, `tight()`; `all()`
//   (all ten, in the order of data-model.md §Fixed levels).
// - `LCG` (`init(seed:)`, `next(_ bound:)`); `IndependentGarden` (`Tick`, `run(_:_:cascade:carry:hold:stamina:)`,
//   `allLoops(_:)`, `line(_:)`); `checkPin(_:_:_:sourceLocation:)`.
//
// The ten fixed levels (data-model.md §Fixed levels; links as (from, to, nudge); every one valid under data-model.md,
// no start synced — checked with the independent Python model, 2026-12-23, and re-checked by agent A's own mirror of
// the kernel, whose ten canonical encodings hash to the fingerprints predicted in research S7):
// - r03-g21-fx-small, the certified fixture (3 flowers, loop 6; 4,096 loops, 68 syncing; start wilted:8:2);
// - r03-g21-cx-cascade, counterexample 1 (9 loops, only "22" syncing; start wilted:3:0);
// - r03-g21-cx-wilt, counterexample 2 (`certifiedImpossible`; every loop wilted:1:1);
// - r03-g21-cx-late, counterexample 3 (`certifiedImpossible`; no loop syncs in time; start unsynced);
// - r03-g21-pair, r03-g21-trio, r03-g21-quad, r03-g21-locked (slots 1 and 3 locked), r03-g21-wide (every maximum
//   that fits: 4 flowers, 4 links, loop 8, hold 6, horizon 120, budget 40; 390,625 loops) and r03-g21-tight (budget 1;
//   every judgement kind).
//
// Pinning rule (tasks.md): a pinned value "RECORD" prints the computed value and records an Issue; the lead pins the
// value after two host runs agree. Explicit types, plain loops, fixed values.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PhaseGardenCore

/// Compares `actual` with `pinned`; a pin that is still "RECORD" prints the value and records an Issue naming the
/// label and the value, so no placeholder can pass.
func checkPin(_ label: String, _ actual: String, _ pinned: String,
              sourceLocation: SourceLocation = #_sourceLocation) {
    if pinned == "RECORD" {
        print("PhaseGardenCoreTests pin \(label): \(actual)")
        Issue.record("pin \(label) not pinned yet: \(actual)", sourceLocation: sourceLocation)
    } else {
        #expect(actual == pinned, "pinned \(label)", sourceLocation: sourceLocation)
    }
}

/// The ten fixed levels of data-model.md §Fixed levels, shared by every test file of `PhaseGardenCoreTests`.
enum PhaseGardenFixtures {
    typealias Level = PhaseGardenLevel
    typealias E = PhaseGardenError

    // MARK: The certified fixture and the counterexamples

    /// r03-g21-fx-small (the certified fixture): cycles 8, 12, 9, phases 0, 0, 1, stamina 1, 1, 0, link (1, 2, 1),
    /// loop 6, start "010101", hold 4, horizon 24, budget 6. The start reads wilted:8:2; the nearest syncing loop is
    /// "020202" (synced:8, 3 edits).
    static func fxSmall() throws(E) -> Level {
        try Level(id: "r03-g21-fx-small", periods: [8, 12, 9], phases: [0, 0, 1], stamina: [1, 1, 0],
                  linkFrom: [1], linkTo: [2], linkNudge: [1], loop: 6, gusts: [0, 1, 0, 1, 0, 1], locked: [],
                  hold: 4, horizon: 24, budget: 6)
    }

    /// r03-g21-cx-cascade (counterexample 1): cycles 6, 5, phases 3, 4, stamina 0, 1, link (0, 1, 1), loop 2, start
    /// "00", hold 1, horizon 6, budget 3. The start reads wilted:3:0; only "22" syncs (synced:3, a cascade bloom).
    static func cxCascade() throws(E) -> Level {
        try Level(id: "r03-g21-cx-cascade", periods: [6, 5], phases: [3, 4], stamina: [0, 1], linkFrom: [0],
                  linkTo: [1], linkNudge: [1], loop: 2, gusts: [0, 0], locked: [], hold: 1, horizon: 6, budget: 3)
    }

    /// r03-g21-cx-wilt (counterexample 2): cycles 3, 3, phases 0, 2, stamina 1, 0, link (0, 1, 1), loop 2, start
    /// "00", hold 2, horizon 8, budget 3; `certifiedImpossible`. Every loop reads wilted:1:1.
    static func cxWilt() throws(E) -> Level {
        try Level(id: "r03-g21-cx-wilt", periods: [3, 3], phases: [0, 2], stamina: [1, 0], linkFrom: [0],
                  linkTo: [1], linkNudge: [1], loop: 2, gusts: [0, 0], locked: [], hold: 2, horizon: 8, budget: 3,
                  certifiedImpossible: true)
    }

    /// r03-g21-cx-late (counterexample 3): cycles 6, 4, phases 0, 2, stamina 1, 1, link (0, 1, 1), loop 2, start
    /// "00", hold 3, horizon 6, budget 3; `certifiedImpossible`. No loop syncs in time; the start reads unsynced.
    static func cxLate() throws(E) -> Level {
        try Level(id: "r03-g21-cx-late", periods: [6, 4], phases: [0, 2], stamina: [1, 1], linkFrom: [0],
                  linkTo: [1], linkNudge: [1], loop: 2, gusts: [0, 0], locked: [], hold: 3, horizon: 6, budget: 3,
                  certifiedImpossible: true)
    }

    // MARK: Further levels

    /// r03-g21-pair: cycles 5, 9, phases 0, 0, stamina 0, 2, link (1, 0, 2), loop 3, start "201", hold 2, horizon 30,
    /// budget 4. 27 loops, 2 syncing; the start reads wilted:4:0.
    static func pair() throws(E) -> Level {
        try Level(id: "r03-g21-pair", periods: [5, 9], phases: [0, 0], stamina: [0, 2], linkFrom: [1], linkTo: [0],
                  linkNudge: [2], loop: 3, gusts: [2, 0, 1], locked: [], hold: 2, horizon: 30, budget: 4)
    }

    /// r03-g21-trio: cycles 12, 11, 11, phases 10, 3, 5, stamina 2, 0, 2, links (0, 1, 2) and (2, 0, 3), loop 4, start
    /// "1320", hold 3, horizon 40, budget 6. 256 loops, 3 syncing; the start reads wilted:5:1.
    static func trio() throws(E) -> Level {
        try Level(id: "r03-g21-trio", periods: [12, 11, 11], phases: [10, 3, 5], stamina: [2, 0, 2],
                  linkFrom: [0, 2], linkTo: [1, 0], linkNudge: [2, 3], loop: 4, gusts: [1, 3, 2, 0], locked: [],
                  hold: 3, horizon: 40, budget: 6)
    }

    /// r03-g21-quad: cycles 12, 7, 9, 6, phases 4, 2, 1, 4, stamina 1, 2, 0, 1, links (0, 1, 1) and (0, 2, 2), loop 4,
    /// start "1103", hold 2, horizon 48, budget 8. 625 loops, 9 syncing; the start reads wilted:5:2.
    static func quad() throws(E) -> Level {
        try Level(id: "r03-g21-quad", periods: [12, 7, 9, 6], phases: [4, 2, 1, 4], stamina: [1, 2, 0, 1],
                  linkFrom: [0, 0], linkTo: [1, 2], linkNudge: [1, 2], loop: 4, gusts: [1, 1, 0, 3], locked: [],
                  hold: 2, horizon: 48, budget: 8)
    }

    /// r03-g21-locked: cycles 7, 8, 5, phases 5, 6, 3, stamina 0, 0, 0, links (0, 2, 3) and (2, 0, 3), loop 5, start
    /// "22102" with slots 1 and 3 locked, hold 2, horizon 40, budget 6. 64 loops, 16 syncing; the start reads
    /// wilted:1:1; "02102" syncs one edit away.
    static func locked() throws(E) -> Level {
        try Level(id: "r03-g21-locked", periods: [7, 8, 5], phases: [5, 6, 3], stamina: [0, 0, 0],
                  linkFrom: [0, 2], linkTo: [2, 0], linkNudge: [3, 3], loop: 5, gusts: [2, 2, 1, 0, 2], locked: [1, 3],
                  hold: 2, horizon: 40, budget: 6)
    }

    /// r03-g21-wide: cycles 12, 11, 10, 9, phases 0, 3, 6, 8, stamina 6, 6, 6, 6, links (0, 1, 1), (1, 2, 2),
    /// (2, 3, 3) and (3, 0, 1), loop 8, start "00000000", hold 6, horizon 120, budget 40. 390,625 loops (no judgement
    /// digest); the start reads wilted:43:3.
    static func wide() throws(E) -> Level {
        try Level(id: "r03-g21-wide", periods: [12, 11, 10, 9], phases: [0, 3, 6, 8], stamina: [6, 6, 6, 6],
                  linkFrom: [0, 1, 2, 3], linkTo: [1, 2, 3, 0], linkNudge: [1, 2, 3, 1], loop: 8,
                  gusts: [0, 0, 0, 0, 0, 0, 0, 0], locked: [], hold: 6, horizon: 120, budget: 40)
    }

    /// r03-g21-tight: cycles 7, 6, phases 0, 2, stamina 1, 1, link (1, 0, 1), loop 3, start "102", hold 4, horizon 9,
    /// budget 1. 27 loops, 5 syncing; "100" synced:4, "002" wilts before any sync, "222" wilted:8:1 in the hold, "112"
    /// syncs at 8, too late for the hold (unsynced), "000" never syncs (unsynced); the start reads wilted:8:1.
    static func tight() throws(E) -> Level {
        try Level(id: "r03-g21-tight", periods: [7, 6], phases: [0, 2], stamina: [1, 1], linkFrom: [1], linkTo: [0],
                  linkNudge: [1], loop: 3, gusts: [1, 0, 2], locked: [], hold: 4, horizon: 9, budget: 1)
    }

    /// The ten fixed levels, in the order of data-model.md §Fixed levels.
    static func all() throws(E) -> [Level] {
        try [fxSmall(), cxCascade(), cxWilt(), cxLate(), pair(), trio(), quad(), locked(), wide(), tight()]
    }
}

/// A plain 64-bit linear congruential sequence (Knuth's MMIX constants), for reproducible test sequences only.
struct LCG {
    /// The current state.
    var state: UInt64

    /// A sequence starting at `seed` (the tests use seed 1).
    init(seed: UInt64) {
        self.state = seed
    }

    /// The next value in 0 ..< `bound` (bound ≥ 1), from the high 32 bits of the next state.
    mutating func next(_ bound: Int) -> Int {
        state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return Int((state >> 32) % UInt64(max(bound, 1)))
    }
}

/// An independent plain evaluation of the run and the judgement, written without `RingTurns` or the kernel.
enum IndependentGarden {
    /// One tick of the plain run: every phase after the resets, the flowers that bloomed (sorted ascending) and every
    /// lone count.
    struct Tick: Equatable {
        /// Every flower's phase after the tick.
        let phases: [Int]
        /// The flowers that bloomed during the step to this tick, sorted ascending; [] at tick 0.
        let bloomedSet: [Int]
        /// Every flower's lone-bloom count after the tick.
        let lone: [Int]
    }

    /// The plain run of `values` (one gust per slot; a missing slot or a value outside 1 … n reads as calm) for ticks
    /// 0 … horizon and its judgement text: "synced:T", "wilted:t:i" or "unsynced" (never "impossible"). Growth by
    /// `t % loop`; blooms by a literal fixed-point closure (repeat until nothing changes: every link whose source has
    /// bloomed and whose target has not, and that has not pushed yet this tick, pushes its nudge once; a target that
    /// reaches its cycle blooms). Variants: `cascade` false makes no pushes; `carry` true keeps phase − period for a
    /// bloomed flower instead of 0; `hold` and `stamina` override the level's values.
    static func run(_ level: PhaseGardenLevel, _ values: [Int], cascade: Bool = true, carry: Bool = false,
                    hold: Int? = nil, stamina: [Int]? = nil) -> (ticks: [Tick], judgement: String) {
        let n: Int = level.periods.count
        let held: Int = hold ?? level.hold
        let limits: [Int] = stamina ?? level.stamina
        var phases: [Int] = level.phases
        var lone: [Int] = Array(repeating: 0, count: n)
        var ticks: [Tick] = [Tick(phases: phases, bloomedSet: [], lone: lone)]
        for t in 0..<level.horizon {
            let slot: Int = t % level.loop
            let gust: Int = slot < values.count ? values[slot] : 0
            for i in 0..<n { phases[i] = phases[i] + 1 }
            if gust >= 1 && gust <= n { phases[gust - 1] = phases[gust - 1] + 1 }
            var open: [Bool] = []
            for i in 0..<n { open.append(phases[i] >= level.periods[i]) }
            var pushed: [Bool] = Array(repeating: false, count: level.linkFrom.count)
            var changed: Bool = cascade
            while changed {
                changed = false
                for link in 0..<level.linkFrom.count {
                    let from: Int = level.linkFrom[link]
                    let to: Int = level.linkTo[link]
                    if open[from] && !open[to] && !pushed[link] {
                        pushed[link] = true
                        phases[to] = phases[to] + level.linkNudge[link]
                        if phases[to] >= level.periods[to] { open[to] = true }
                        changed = true
                    }
                }
            }
            var set: [Int] = []
            for i in 0..<n where open[i] { set.append(i) }
            for i in set { phases[i] = carry ? phases[i] - level.periods[i] : 0 }
            if set.count != n {
                for i in set { lone[i] = lone[i] + 1 }
            }
            ticks.append(Tick(phases: phases, bloomedSet: set, lone: lone))
        }
        return (ticks, verdict(ticks, flowers: n, hold: held, horizon: level.horizon, stamina: limits))
    }

    /// The plain judgement text of `ticks`: the first common bloom T and the first lone bloom beyond stamina (tick w,
    /// lowest flower) are found separately, then a wilt before T, or (with T + hold ≤ horizon) up to T + hold, wins;
    /// otherwise T + hold > horizon or no T reads "unsynced" and the rest "synced:T".
    static func verdict(_ ticks: [Tick], flowers n: Int, hold: Int, horizon: Int, stamina: [Int]) -> String {
        var common: Int = -1
        for t in 1..<ticks.count where common < 0 && ticks[t].bloomedSet.count == n { common = t }
        var wiltTick: Int = -1
        var wiltFlower: Int = -1
        for t in 1..<ticks.count where wiltTick < 0 && ticks[t].bloomedSet.count != n {
            for i in ticks[t].bloomedSet where wiltTick < 0 && ticks[t].lone[i] > stamina[i] {
                wiltTick = t
                wiltFlower = i
            }
        }
        let wilt: String = "wilted:\(wiltTick):\(wiltFlower)"
        if common < 0 { return wiltTick >= 0 ? wilt : "unsynced" }
        if wiltTick >= 0 && wiltTick < common { return wilt }
        if common + hold > horizon { return "unsynced" }
        if wiltTick >= 0 && wiltTick <= common + hold { return wilt }
        return "synced:\(common)"
    }

    /// Every loop of the level: locked slots as stored, the free slots (ascending) running through 0 … n in
    /// lexicographic product order (the first free slot most significant, the last fastest). (n + 1)^free loops; meant
    /// for levels of a few thousand.
    static func allLoops(_ level: PhaseGardenLevel) -> [[Int]] {
        let n: Int = level.periods.count
        var free: [Int] = []
        for slot in 0..<level.loop {
            var isLocked: Bool = false
            for entry in level.locked where entry == slot { isLocked = true }
            if !isLocked { free.append(slot) }
        }
        var digits: [Int] = Array(repeating: 0, count: free.count)
        var result: [[Int]] = []
        while true {
            var values: [Int] = level.gusts
            for position in 0..<free.count { values[free[position]] = digits[position] }
            result.append(values)
            var position: Int = free.count - 1
            while position >= 0 && digits[position] == n {
                digits[position] = 0
                position -= 1
            }
            if position < 0 { return result }
            digits[position] = digits[position] + 1
        }
    }

    /// The values written one after the other in decimal ("020202" for [0, 2, 0, 2, 0, 2]).
    static func line(_ values: [Int]) -> String {
        var text: String = ""
        for value in values { text += String(value) }
        return text
    }
}
