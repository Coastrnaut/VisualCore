// PendulumTimeglassTestFixtures — feature R03-G19-01 T-R03G1901-006 (agent B). The fixed levels shared by every test
// file of `PendulumTimeglassCoreTests` (level, run, play, puzzle and counterexample tests), the pin check, a small
// deterministic LCG (seed 1) and an independent plain evaluation of the rules: its own offset stepping with a literal
// end reversal, its own `t % loop` slot, its own pairwise shared-position and swap scan, its own judgement text, its
// own toggles, its own constraint decoding and its own breadth-first walk of every reachable schedule, written without
// `ShuttleStep`, `BodyContact`, `RingTurns` or the kernel's helpers, so the tests compare two separate evaluations.
//
// Public names (binding for agents C and D, brief of R03-G19-01):
// - Levels (each `static func <name>() throws(PendulumTimeglassError) -> PendulumTimeglassLevel`):
//   `TimeglassFixtures.fxSmall()`, `cxSwap()`, `cxRepeat()`, `cxAfter()`, `solo()`, `pair()`, `locked()`, `quad()`,
//   `wide()`, `tight()`; `fixtures()` (all ten, in that order) and `ids`.
// - Schedules: `schedule(_ holds:)`, `fxSolution`.
// - Helpers: `checkPin(_ label: String, _ actual: String, _ pinned: String)`, `LCG` (`init(seed:)`, `next(below:)`),
//   `plainPositions`, `plainHeld`, `plainContact`, `plainJudge`, `plainVerdict`, `plainLine`, `plainToggles`,
//   `plainToggled`, `plainAllSchedules`, `plainReachable`, `plainDepths`, `plainFlags`, `plainFirstViolation`.
//
// The ten fixed levels (data-model.md §Fixed levels; pendulums as (pivot, amplitude, offset, direction, mark); every
// one valid under data-model.md, its start not synced — checked with the independent Python model, 2026-12-23):
// - r03-g19-fx-small, the certified fixture (width 11, 3 pendulums, loop 4; 4,096 schedules, one synced; start
//   contact:6:0,1);
// - r03-g19-cx-swap, counterexample 1 (`certifiedImpossible`; 16 schedules, none synced; start contact:3:0,1, a swap);
// - r03-g19-cx-repeat, counterexample 2 (`certifiedImpossible`; 4 schedules, none synced; start unsynced);
// - r03-g19-cx-after, counterexample 3 (16 schedules, one synced; start unsynced);
// - r03-g19-solo, r03-g19-pair, r03-g19-locked (pendulum 1 locked, held in slot 0), r03-g19-quad (4 pendulums, 2¹⁶
//   schedules), r03-g19-wide (every maximum: width 24, amplitude 4, loop 8, horizon 120, budget 40; 2²⁴ schedules) and
//   r03-g19-tight (horizon 4, budget 1).
//
// Pinning rule (tasks.md): a pinned value "RECORD" prints the computed value and records an Issue; the lead pins the
// value after two host runs agree. Explicit types, plain loops, fixed values.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PendulumTimeglassCore

/// The fixed levels and the independent evaluation shared by every test file of `PendulumTimeglassCoreTests`.
enum TimeglassFixtures {
    typealias Level = PendulumTimeglassLevel
    typealias E = PendulumTimeglassError

    /// Compares `actual` with `pinned`; a pin that is still "RECORD" prints the value and records an Issue, so no
    /// placeholder can pass.
    static func checkPin(_ label: String, _ actual: String, _ pinned: String) {
        if pinned == "RECORD" {
            print("PendulumTimeglassCoreTests pin \(label): \(actual)")
            Issue.record("pin \(label) not pinned yet: \(actual)")
        } else {
            #expect(actual == pinned, "pinned \(label)")
        }
    }

    // MARK: The certified fixture and the counterexamples

    /// r03-g19-fx-small (the certified fixture): width 11, loop 4, horizon 16, window 8 … 16, budget 6; pendulums
    /// (7, 2, 0, +1, 8), (5, 1, 0, −1, 4), (9, 1, −1, +1, 10); empty start holds. The start reads contact:6:0,1; only
    /// ``fxSolution`` synchronizes (synced:11).
    static func fxSmall() throws(E) -> Level {
        try Level(id: "r03-g19-fx-small", width: 11, pivots: [7, 5, 9], amplitudes: [2, 1, 1], offsets: [0, 0, -1],
                  directions: [1, -1, 1], marks: [8, 4, 10], loop: 4, startHolds: [[], [], [], []], horizon: 16,
                  window: [8, 16], budget: 6)
    }

    /// The only synced schedule of r03-g19-fx-small: p2 held in slot 2, p1 and p2 in slot 3 ("-|-|2|1,2").
    static let fxSolution: TimeglassSchedule = schedule([[], [], [2], [1, 2]])

    /// r03-g19-cx-swap (counterexample 1): width 6, loop 2, horizon 7, window 4 … 7, budget 4; pendulums
    /// (3, 2, 0, −1, 2), (2, 2, 2, −1, 1); `certifiedImpossible`. The start swaps bobs 0 and 1 between ticks 2 and 3
    /// (positions 1, 2 then 2, 1): contact:3:0,1.
    static func cxSwap() throws(E) -> Level {
        try Level(id: "r03-g19-cx-swap", width: 6, pivots: [3, 2], amplitudes: [2, 2], offsets: [0, 2],
                  directions: [-1, -1], marks: [2, 1], loop: 2, startHolds: [[], []], horizon: 7, window: [4, 7],
                  budget: 4, certifiedImpossible: true)
    }

    /// r03-g19-cx-repeat (counterexample 2): width 5, loop 2, horizon 5, window 5 … 5, budget 4; one pendulum
    /// (2, 2, 1, +1, 1); `certifiedImpossible`. The start reads unsynced (the bob at 0 at tick 5).
    static func cxRepeat() throws(E) -> Level {
        try Level(id: "r03-g19-cx-repeat", width: 5, pivots: [2], amplitudes: [2], offsets: [1], directions: [1],
                  marks: [1], loop: 2, startHolds: [[], []], horizon: 5, window: [5, 5], budget: 4,
                  certifiedImpossible: true)
    }

    /// r03-g19-cx-after (counterexample 3): width 6, loop 2, horizon 6, window 3 … 6, budget 4; pendulums
    /// (3, 1, −1, +1, 4), (2, 1, −1, +1, 2). The start reads unsynced; only p0 in slot 1 and p1 in slot 0 synchronize
    /// (synced:3), with a contact later in the run.
    static func cxAfter() throws(E) -> Level {
        try Level(id: "r03-g19-cx-after", width: 6, pivots: [3, 2], amplitudes: [1, 1], offsets: [-1, -1],
                  directions: [1, 1], marks: [4, 2], loop: 2, startHolds: [[], []], horizon: 6, window: [3, 6],
                  budget: 4)
    }

    // MARK: Further levels

    /// r03-g19-solo: width 7, loop 3, horizon 9, window 4 … 8, budget 3; one pendulum (3, 2, 1, +1, 5). Start unsynced.
    static func solo() throws(E) -> Level {
        try Level(id: "r03-g19-solo", width: 7, pivots: [3], amplitudes: [2], offsets: [1], directions: [1],
                  marks: [5], loop: 3, startHolds: [[], [], []], horizon: 9, window: [4, 8], budget: 3)
    }

    /// r03-g19-pair: width 9, loop 2, horizon 12, window 2 … 12, budget 4; pendulums (2, 2, −2, +1, 3),
    /// (6, 2, 2, −1, 6). Start contact:4:0,1.
    static func pair() throws(E) -> Level {
        try Level(id: "r03-g19-pair", width: 9, pivots: [2, 6], amplitudes: [2, 2], offsets: [-2, 2],
                  directions: [1, -1], marks: [3, 6], loop: 2, startHolds: [[], []], horizon: 12, window: [2, 12],
                  budget: 4)
    }

    /// r03-g19-locked: width 11, loop 3, horizon 18, window 6 … 18, budget 5; pendulums (2, 2, 0, +1, 0),
    /// (6, 1, 1, −1, 5), (9, 1, 0, −1, 10); pendulum 1 locked, held in slot 0 (start holds [[1], [], []]). Start
    /// unsynced.
    static func locked() throws(E) -> Level {
        try Level(id: "r03-g19-locked", width: 11, pivots: [2, 6, 9], amplitudes: [2, 1, 1], offsets: [0, 1, 0],
                  directions: [1, -1, -1], marks: [0, 5, 10], loop: 3, startHolds: [[1], [], []], locked: [1],
                  horizon: 18, window: [6, 18], budget: 5)
    }

    /// r03-g19-quad: width 16, loop 4, horizon 24, window 10 … 24, budget 8; four pendulums (2, 2, 0, +1, 4),
    /// (6, 2, −1, −1, 5), (10, 2, 2, −1, 9), (13, 2, 0, +1, 15). Start unsynced; 2¹⁶ schedules (no digest).
    static func quad() throws(E) -> Level {
        try Level(id: "r03-g19-quad", width: 16, pivots: [2, 6, 10, 13], amplitudes: [2, 2, 2, 2],
                  offsets: [0, -1, 2, 0], directions: [1, -1, -1, 1], marks: [4, 5, 9, 15], loop: 4,
                  startHolds: [[], [], [], []], horizon: 24, window: [10, 24], budget: 8)
    }

    /// r03-g19-wide (every maximum at once: width 24, amplitude 4, loop 8, horizon 120, budget 40): pendulums
    /// (3, 3, 0, +1, 0), (11, 4, −4, +1, 15), (20, 3, 1, −1, 23); window 60 … 120. Start unsynced; 2²⁴ schedules.
    static func wide() throws(E) -> Level {
        try Level(id: "r03-g19-wide", width: 24, pivots: [3, 11, 20], amplitudes: [3, 4, 3], offsets: [0, -4, 1],
                  directions: [1, 1, -1], marks: [0, 15, 23], loop: 8,
                  startHolds: [[], [], [], [], [], [], [], []], horizon: 120, window: [60, 120], budget: 40)
    }

    /// r03-g19-tight: width 6, loop 2, horizon 4, window 3 … 4, budget 1; pendulums (1, 1, 0, +1, 2),
    /// (4, 1, 0, −1, 3). Start unsynced.
    static func tight() throws(E) -> Level {
        try Level(id: "r03-g19-tight", width: 6, pivots: [1, 4], amplitudes: [1, 1], offsets: [0, 0],
                  directions: [1, -1], marks: [2, 3], loop: 2, startHolds: [[], []], horizon: 4, window: [3, 4],
                  budget: 1)
    }

    /// The ten fixed levels, in pin order (the four named levels first).
    static func fixtures() throws(E) -> [Level] {
        try [fxSmall(), cxSwap(), cxRepeat(), cxAfter(), solo(), pair(), locked(), quad(), wide(), tight()]
    }

    /// The ids of ``fixtures()``, in order.
    static let ids: [String] = ["r03-g19-fx-small", "r03-g19-cx-swap", "r03-g19-cx-repeat", "r03-g19-cx-after",
                                "r03-g19-solo", "r03-g19-pair", "r03-g19-locked", "r03-g19-quad", "r03-g19-wide",
                                "r03-g19-tight"]

    /// The schedule of `holds` (one list per slot), unchecked.
    static func schedule(_ holds: [[Int]]) -> TimeglassSchedule {
        TimeglassSchedule(holds: holds)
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

    /// Whether `pendulum` is held during the step from tick `tick` by plain arithmetic: slot `tick % loop` (ticks are
    /// never negative here) is present and lists it.
    static func plainIsHeld(_ level: Level, _ schedule: TimeglassSchedule, pendulum: Int, tick: Int) -> Bool {
        let slot: Int = tick % level.loop
        if slot >= schedule.holds.count { return false }
        for listed in schedule.holds[slot] where listed == pendulum { return true }
        return false
    }

    /// Every bob's position per tick 0 … horizon by plain loops: each unheld pendulum adds its direction to its
    /// offset and reverses the direction when the new offset equals +A or −A.
    static func plainPositions(_ level: Level, _ schedule: TimeglassSchedule) -> [[Int]] {
        let count: Int = level.pivots.count
        var offsets: [Int] = level.offsets
        var directions: [Int] = level.directions
        var row: [Int] = []
        for k in 0..<count { row.append(level.pivots[k] + offsets[k]) }
        var result: [[Int]] = [row]
        for tick in 0..<level.horizon {
            for k in 0..<count {
                if plainIsHeld(level, schedule, pendulum: k, tick: tick) { continue }
                offsets[k] += directions[k]
                if offsets[k] == level.amplitudes[k] || offsets[k] == -level.amplitudes[k] {
                    directions[k] = -directions[k]
                }
            }
            var next: [Int] = []
            for k in 0..<count { next.append(level.pivots[k] + offsets[k]) }
            result.append(next)
        }
        return result
    }

    /// The held flags per tick 0 … horizon by plain arithmetic: all false at tick 0, then whether each pendulum was
    /// held during the step from the previous tick.
    static func plainHeld(_ level: Level, _ schedule: TimeglassSchedule) -> [[Bool]] {
        let count: Int = level.pivots.count
        var result: [[Bool]] = [Array(repeating: false, count: count)]
        for tick in 0..<level.horizon {
            var flags: [Bool] = []
            for k in 0..<count { flags.append(plainIsHeld(level, schedule, pendulum: k, tick: tick)) }
            result.append(flags)
        }
        return result
    }

    /// The first contact at tick `tick` of `rows` by a plain pairwise scan, pairs (0, 1), (0, 2), …, (1, 2), …: for
    /// each pair a shared position first, then (from tick 1) a swap with the previous tick. Nil when no pair touches.
    static func plainContact(_ rows: [[Int]], tick: Int) -> (first: Int, second: Int, swapped: Bool)? {
        let now: [Int] = rows[tick]
        for i in 0..<now.count {
            for j in (i + 1)..<now.count {
                if now[i] == now[j] { return (i, j, false) }
                if tick > 0 && rows[tick - 1][i] == now[j] && rows[tick - 1][j] == now[i] { return (i, j, true) }
            }
        }
        return nil
    }

    /// The plain judgement text, ignoring the certified flag: "contact:<t>:<i>,<j>" at the first contact, else
    /// "synced:<t>" at the first window tick with every bob on its mark, else "unsynced".
    static func plainJudge(_ level: Level, _ schedule: TimeglassSchedule) -> String {
        let rows: [[Int]] = plainPositions(level, schedule)
        for tick in 0..<rows.count {
            if let touch = plainContact(rows, tick: tick) {
                return "contact:" + String(tick) + ":" + String(touch.first) + "," + String(touch.second)
            }
            if tick >= level.window[0] && tick <= level.window[1] {
                var aligned: Bool = true
                for k in 0..<level.marks.count where rows[tick][k] != level.marks[k] { aligned = false }
                if aligned { return "synced:" + String(tick) }
            }
        }
        return "unsynced"
    }

    /// The plain verdict text: "impossible" on a certified level, otherwise ``plainJudge(_:_:)``.
    static func plainVerdict(_ level: Level, _ schedule: TimeglassSchedule) -> String {
        level.certifiedImpossible ? "impossible" : plainJudge(level, schedule)
    }

    /// The plain schedule line: per slot its pendulums joined by "," or "-" when empty, slots joined by "|".
    static func plainLine(_ schedule: TimeglassSchedule) -> String {
        var parts: [String] = []
        for slot in schedule.holds {
            if slot.isEmpty {
                parts.append("-")
            } else {
                var names: [String] = []
                for k in slot { names.append(String(k)) }
                parts.append(names.joined(separator: ","))
            }
        }
        return parts.joined(separator: "|")
    }

    /// The plain toggles in the contract's move order: every pendulum not locked, in index order, each slot
    /// 0 ..< loop.
    static func plainToggles(_ level: Level) -> [(pendulum: Int, slot: Int)] {
        var result: [(pendulum: Int, slot: Int)] = []
        for k in 0..<level.pivots.count {
            var isLocked: Bool = false
            for listed in level.locked where listed == k { isLocked = true }
            if isLocked { continue }
            for slot in 0..<level.loop { result.append((k, slot)) }
        }
        return result
    }

    /// `schedule` with the hold of `pendulum` in `slot` toggled (removed when present, otherwise added), the slot's
    /// list sorted by a plain insertion. Unchecked (the slot must exist).
    static func plainToggled(_ schedule: TimeglassSchedule, pendulum: Int, slot: Int) -> TimeglassSchedule {
        var holds: [[Int]] = schedule.holds
        var kept: [Int] = []
        var present: Bool = false
        for listed in holds[slot] {
            if listed == pendulum {
                present = true
            } else {
                kept.append(listed)
            }
        }
        if !present {
            var inserted: [Int] = []
            var placed: Bool = false
            for listed in kept {
                if !placed && pendulum < listed {
                    inserted.append(pendulum)
                    placed = true
                }
                inserted.append(listed)
            }
            if !placed { inserted.append(pendulum) }
            kept = inserted
        }
        holds[slot] = kept
        return TimeglassSchedule(holds: holds)
    }

    /// The start schedule by plain copy of the stored start holds.
    static func plainStart(_ level: Level) -> TimeglassSchedule {
        schedule(level.startHolds)
    }

    /// Every schedule of the level, enumerated by a binary counter over the free pendulums' hold bits (free pendulum
    /// order, slot 0 first, the last bit fastest); locked pendulums keep their start holds. 2^(free · loop) schedules;
    /// meant for levels of a few thousand.
    static func plainAllSchedules(_ level: Level) -> [TimeglassSchedule] {
        var free: [Int] = []
        for toggle in plainToggles(level) where toggle.slot == 0 { free.append(toggle.pendulum) }
        let bits: Int = free.count * level.loop
        var result: [TimeglassSchedule] = []
        var values: [Int] = Array(repeating: 0, count: bits)
        while true {
            result.append(plainSchedule(level, values: values))
            var position: Int = bits - 1
            while position >= 0 && values[position] == 1 {
                values[position] = 0
                position -= 1
            }
            if position < 0 { return result }
            values[position] = 1
        }
    }

    /// The schedule of a full value vector by plain loops: every slot lists the locked pendulums of its start holds
    /// and every free pendulum whose value for that slot is 1, in index order. Unchecked.
    static func plainSchedule(_ level: Level, values: [Int]) -> TimeglassSchedule {
        var free: [Int] = []
        for toggle in plainToggles(level) where toggle.slot == 0 { free.append(toggle.pendulum) }
        var holds: [[Int]] = []
        for slot in 0..<level.loop {
            var listed: [Int] = []
            for k in 0..<level.pivots.count {
                var isLocked: Bool = false
                for entry in level.locked where entry == k { isLocked = true }
                if isLocked {
                    for start in level.startHolds[slot] where start == k { listed.append(k) }
                } else {
                    for index in 0..<free.count where free[index] == k && values[index * level.loop + slot] == 1 {
                        listed.append(k)
                    }
                }
            }
            holds.append(listed)
        }
        return TimeglassSchedule(holds: holds)
    }

    /// The plain breadth-first walk from the start: every reachable schedule in visit order (successors in
    /// ``plainToggles(_:)`` order), or nil when more than `limit` are reached.
    static func plainReachable(_ level: Level, limit: Int) -> [TimeglassSchedule]? {
        let start: TimeglassSchedule = plainStart(level)
        let toggles: [(pendulum: Int, slot: Int)] = plainToggles(level)
        var seen: Set<TimeglassSchedule> = [start]
        var queue: [TimeglassSchedule] = [start]
        var head: Int = 0
        while head < queue.count {
            let current: TimeglassSchedule = queue[head]
            head += 1
            for toggle in toggles {
                let next: TimeglassSchedule = plainToggled(current, pendulum: toggle.pendulum, slot: toggle.slot)
                if seen.contains(next) { continue }
                seen.insert(next)
                if seen.count > limit { return nil }
                queue.append(next)
            }
        }
        return queue
    }

    /// The breadth-first depth (fewest toggles from the start) of every reachable schedule, by the plain walk. Meant
    /// for levels of a few thousand schedules (the fixture has 4,096); it has no limit.
    static func plainDepths(_ level: Level) -> [TimeglassSchedule: Int] {
        let start: TimeglassSchedule = plainStart(level)
        let toggles: [(pendulum: Int, slot: Int)] = plainToggles(level)
        var depth: [TimeglassSchedule: Int] = [start: 0]
        var queue: [TimeglassSchedule] = [start]
        var head: Int = 0
        while head < queue.count {
            let current: TimeglassSchedule = queue[head]
            head += 1
            let here: Int = depth[current] ?? 0
            for toggle in toggles {
                let next: TimeglassSchedule = plainToggled(current, pendulum: toggle.pendulum, slot: toggle.slot)
                if depth[next] != nil { continue }
                depth[next] = here + 1
                queue.append(next)
            }
        }
        return depth
    }

    /// The two plain constraint flags (never on the mark, contact before alignment) of the pendulums a search prefix
    /// decides. The prefix holds, per free pendulum in index order, per slot 0 ..< loop, 1 when held; a free pendulum
    /// is decided when all its loop values are present and each is 0 or 1; locked pendulums are decided with their
    /// start holds. Flag 0: a decided pendulum on its mark at no window tick; flag 1: scanning ticks 0 … horizon, a
    /// contact among the decided pendulums comes before a window tick with every decided pendulum on its mark, or no
    /// such tick exists.
    static func plainFlags(_ level: Level, prefix: [Int]) -> [Bool] {
        var free: [Int] = []
        for toggle in plainToggles(level) where toggle.slot == 0 { free.append(toggle.pendulum) }
        var decided: [Bool] = Array(repeating: false, count: level.pivots.count)
        for k in level.locked { decided[k] = true }
        var values: [Int] = Array(repeating: 0, count: free.count * level.loop)
        for index in 0..<free.count {
            var known: Bool = true
            for slot in 0..<level.loop {
                let position: Int = index * level.loop + slot
                if position >= prefix.count || (prefix[position] != 0 && prefix[position] != 1) {
                    known = false
                } else {
                    values[position] = prefix[position]
                }
            }
            if known { decided[free[index]] = true }
        }
        let rows: [[Int]] = plainPositions(level, plainSchedule(level, values: values))
        var members: [Int] = []
        for k in 0..<decided.count where decided[k] { members.append(k) }
        var flags: [Bool] = [false, false]
        for k in members {
            var reached: Bool = false
            for tick in level.window[0]...level.window[1] where rows[tick][k] == level.marks[k] { reached = true }
            if !reached { flags[0] = true }
        }
        var subRows: [[Int]] = []
        for row in rows {
            var sub: [Int] = []
            for k in members { sub.append(row[k]) }
            subRows.append(sub)
        }
        var aligned: Bool = false
        for tick in 0..<rows.count {
            if plainContact(subRows, tick: tick) != nil { break }
            if tick >= level.window[0] && tick <= level.window[1] {
                var all: Bool = true
                for k in members where rows[tick][k] != level.marks[k] { all = false }
                if all {
                    aligned = true
                    break
                }
            }
        }
        flags[1] = !aligned
        return flags
    }

    /// The smallest constraint the decided pendulums of `prefix` violate, by plain loops (see
    /// ``plainFlags(_:prefix:)``); nil when none fails.
    static func plainFirstViolation(_ level: Level, prefix: [Int]) -> Int? {
        let flags: [Bool] = plainFlags(level, prefix: prefix)
        for constraint in 0..<2 where flags[constraint] { return constraint }
        return nil
    }
}
