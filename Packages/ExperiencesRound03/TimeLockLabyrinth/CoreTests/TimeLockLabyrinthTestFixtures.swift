// TimeLockLabyrinthTestFixtures — feature R03-G20-01 T-R03G2001-003 (agent A). The fixed levels shared by every test
// file of `TimeLockLabyrinthCoreTests` (level, run, play, puzzle and counterexample tests), the pin check, a small
// deterministic LCG (seed 1) and an independent plain evaluation of the rules: its own route walk with a `t % loop`
// slot, its own offset stepping with a literal end reversal, its own cells by `row * columns + column`, its own
// traveler-to-sentinel shared-cell and swap scan, its own judgement text (with the rule variants the clarifications
// rejected), its own toggles, its own enumeration of every pattern set, its own breadth-first walk and its own
// constraint decoding, written without `ShuttleStep`, `BodyContact`, `CellGrid`, `RingTurns` or the kernel's helpers,
// so the tests compare two separate evaluations.
//
// Public names (binding for agents B, C and D, brief of R03-G20-01):
// - Levels (each `static func <name>() throws(TimeLockLabyrinthError) -> TimeLockLabyrinthLevel`):
//   `LabyrinthFixtures.fxSmall()`, `cxSwap()`, `cxHold()`, `cxAfter()`, `solo()`, `pair()`, `locked()`, `trio()`,
//   `wide()`, `tight()`; `fixtures()` (all ten, in that order).
// - Patterns: `patterns(_ line:)` ("0001|1000|0010" → [[0,0,0,1],[1,0,0,0],[0,0,1,0]]).
// - Helpers: `checkPin(_ label: String, _ actual: String, _ pinned: String)`, `LCG` (`init(seed:)`, `next(below:)`),
//   `plainSteps`, `plainWaited`, `plainJudge` (rule variants `swaps`, `hold`, `wholeHorizon`, `firstPassOnly`),
//   `plainVerdict`, `plainLine`, `plainToggles`, `plainToggled`, `plainStart`, `plainAllPatterns`, `plainPatterns`,
//   `plainReachable`, `plainDepths`, `plainWays`, `plainFirstViolation`.
//
// The ten fixed levels (data-model.md §Fixed levels; cells row-major; sentinels as (pivot cell, axis, A, offset,
// direction); every start pattern all closed except r03-g20-locked's locked gate 1 (0, 1, 1); every one valid under
// data-model.md, its start stranded except r03-g20-cx-swap (caught:3:0) — checked with the independent Python model,
// 2026-12-23; the ten canonical encodings were re-hashed by agent A and equal the fingerprints predicted in research
// S7):
// - r03-g20-fx-small, the certified fixture (6×6, 3 gates, loop 4; 4,096 pattern sets, 4 escaping);
// - r03-g20-cx-swap, counterexample 1 (`certifiedImpossible`; 4 pattern sets, all caught:3:0, a swap);
// - r03-g20-cx-hold, counterexample 2 (`certifiedImpossible`; 4 pattern sets, none escaping under hold 3);
// - r03-g20-cx-after, counterexample 3 (8 pattern sets, only "001" escaping, a contact after the hold);
// - r03-g20-solo, r03-g20-pair, r03-g20-locked (gate 1 locked at [0, 1, 1]), r03-g20-trio (3 sentinels),
//   r03-g20-wide (every maximum: 12×12, route 32, 6 gates, loop 8, hold 6, horizon 120, budget 40; 2⁴⁸ pattern sets)
//   and r03-g20-tight (hold 0, budget 1).
//
// Pinning rule (tasks.md): a pinned value "RECORD" prints the computed value and records an Issue; the lead pins the
// value after two host runs agree. Explicit types, plain loops, fixed values.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import TimeLockLabyrinthCore

/// The fixed levels and the independent evaluation shared by every test file of `TimeLockLabyrinthCoreTests`.
enum LabyrinthFixtures {
    typealias Level = TimeLockLabyrinthLevel
    typealias E = TimeLockLabyrinthError

    /// Compares `actual` with `pinned`; a pin that is still "RECORD" prints the value and records an Issue, so no
    /// placeholder can pass.
    static func checkPin(_ label: String, _ actual: String, _ pinned: String) {
        if pinned == "RECORD" {
            print("TimeLockLabyrinthCoreTests pin \(label): \(actual)")
            Issue.record("pin \(label) not pinned yet: \(actual)")
        } else {
            #expect(actual == pinned, "pinned \(label)")
        }
    }

    // MARK: The certified fixture and the counterexamples

    /// r03-g20-fx-small (the certified fixture): 6×6, route 6, 7, 8, 9, 10, 16, 22, 28, 29, gates on route indices 1, 3
    /// and 4 (all closed), loop 4, sentinels (15, 1, 2, −1, +1) and (23, 1, 1, −1, +1), hold 2, horizon 17, budget 6.
    /// The start reads stranded; every slot open reads caught:10:1; the nearest escape is "0001|1000|0010"
    /// (escaped:15).
    static func fxSmall() throws(E) -> Level {
        try Level(id: "r03-g20-fx-small", columns: 6, rows: 6, route: [6, 7, 8, 9, 10, 16, 22, 28, 29],
                  gateIndices: [1, 3, 4], gatePatterns: [[0, 0, 0, 0], [0, 0, 0, 0], [0, 0, 0, 0]], loop: 4,
                  sentinelPivots: [15, 23], sentinelAxes: [1, 1], sentinelAmplitudes: [2, 1],
                  sentinelOffsets: [-1, -1], sentinelDirections: [1, 1], hold: 2, horizon: 17, budget: 6)
    }

    /// r03-g20-cx-swap (counterexample 1): 6×2, route 0 … 5, a gate on route index 4, loop 2, sentinel
    /// (3, 0, 2, 2, −1), hold 2, horizon 11, budget 4; `certifiedImpossible`. Every pattern set reads caught:3:0 (the
    /// traveler 2 → 3 swaps with the sentinel 3 → 2).
    static func cxSwap() throws(E) -> Level {
        try Level(id: "r03-g20-cx-swap", columns: 6, rows: 2, route: [0, 1, 2, 3, 4, 5], gateIndices: [4],
                  gatePatterns: [[0, 0]], loop: 2, sentinelPivots: [3], sentinelAxes: [0], sentinelAmplitudes: [2],
                  sentinelOffsets: [2], sentinelDirections: [-1], hold: 2, horizon: 11, budget: 4,
                  certifiedImpossible: true)
    }

    /// r03-g20-cx-hold (counterexample 2): 5×3, route 5 … 9, a gate on route index 1, loop 2, sentinel
    /// (9, 1, 1, 0, −1) patrolling the exit, hold 3, horizon 8, budget 4; `certifiedImpossible`. "00" stranded, "10"
    /// caught:4:0, "01" caught:6:0, "11" caught:4:0.
    static func cxHold() throws(E) -> Level {
        try Level(id: "r03-g20-cx-hold", columns: 5, rows: 3, route: [5, 6, 7, 8, 9], gateIndices: [1],
                  gatePatterns: [[0, 0]], loop: 2, sentinelPivots: [9], sentinelAxes: [1], sentinelAmplitudes: [1],
                  sentinelOffsets: [0], sentinelDirections: [-1], hold: 3, horizon: 8, budget: 4,
                  certifiedImpossible: true)
    }

    /// r03-g20-cx-after (counterexample 3): 6×5, route 12 … 17, a gate on route index 1, loop 3, sentinel
    /// (17, 1, 2, 2, −1), hold 2, horizon 10, budget 4. Only "001" escapes (escaped:7), with the sentinel on the exit
    /// after the hold.
    static func cxAfter() throws(E) -> Level {
        try Level(id: "r03-g20-cx-after", columns: 6, rows: 5, route: [12, 13, 14, 15, 16, 17], gateIndices: [1],
                  gatePatterns: [[0, 0, 0]], loop: 3, sentinelPivots: [17], sentinelAxes: [1],
                  sentinelAmplitudes: [2], sentinelOffsets: [2], sentinelDirections: [-1], hold: 2, horizon: 10,
                  budget: 4)
    }

    // MARK: Further levels

    /// r03-g20-solo: 5×4, route 5 … 9, a gate on route index 2, loop 3, sentinel (13, 1, 1, 0, +1), hold 1, horizon
    /// 10, budget 3. 8 pattern sets, 3 escaping.
    static func solo() throws(E) -> Level {
        try Level(id: "r03-g20-solo", columns: 5, rows: 4, route: [5, 6, 7, 8, 9], gateIndices: [2],
                  gatePatterns: [[0, 0, 0]], loop: 3, sentinelPivots: [13], sentinelAxes: [1],
                  sentinelAmplitudes: [1], sentinelOffsets: [0], sentinelDirections: [1], hold: 1, horizon: 10,
                  budget: 3)
    }

    /// r03-g20-pair: 7×4, route 0, 1, 2, 3, 10, 17, 18, 19, 20, gates on route indices 2 and 6, loop 2, sentinels
    /// (12, 1, 1, 0, −1) and (15, 0, 1, 0, +1), hold 2, horizon 16, budget 4. 16 pattern sets, 5 escaping.
    static func pair() throws(E) -> Level {
        try Level(id: "r03-g20-pair", columns: 7, rows: 4, route: [0, 1, 2, 3, 10, 17, 18, 19, 20],
                  gateIndices: [2, 6], gatePatterns: [[0, 0], [0, 0]], loop: 2, sentinelPivots: [12, 15],
                  sentinelAxes: [1, 0], sentinelAmplitudes: [1, 1], sentinelOffsets: [0, 0],
                  sentinelDirections: [-1, 1], hold: 2, horizon: 16, budget: 4)
    }

    /// r03-g20-locked: 8×5, route 16 … 23, gates on route indices 2, 4 and 6, loop 3, gate 1 locked at [0, 1, 1],
    /// sentinels (19, 1, 1, −1, +1) and (22, 1, 1, −1, +1), hold 2, horizon 20, budget 5. 64 pattern sets, 4 escaping.
    static func locked() throws(E) -> Level {
        try Level(id: "r03-g20-locked", columns: 8, rows: 5, route: [16, 17, 18, 19, 20, 21, 22, 23],
                  gateIndices: [2, 4, 6], gatePatterns: [[0, 0, 0], [0, 1, 1], [0, 0, 0]], loop: 3, locked: [1],
                  sentinelPivots: [19, 22], sentinelAxes: [1, 1], sentinelAmplitudes: [1, 1],
                  sentinelOffsets: [-1, -1], sentinelDirections: [1, 1], hold: 2, horizon: 20, budget: 5)
    }

    /// r03-g20-trio: 9×5, route 18 … 26, gates on route indices 1 and 5, loop 4, sentinels (20, 1, 2, 2, −1),
    /// (22, 1, 1, −1, +1) and (25, 1, 2, 0, +1), hold 1, horizon 24, budget 6. 256 pattern sets, 16 escaping.
    static func trio() throws(E) -> Level {
        try Level(id: "r03-g20-trio", columns: 9, rows: 5, route: [18, 19, 20, 21, 22, 23, 24, 25, 26],
                  gateIndices: [1, 5], gatePatterns: [[0, 0, 0, 0], [0, 0, 0, 0]], loop: 4,
                  sentinelPivots: [20, 22, 25], sentinelAxes: [1, 1, 1], sentinelAmplitudes: [2, 1, 2],
                  sentinelOffsets: [2, -1, 0], sentinelDirections: [-1, 1, 1], hold: 1, horizon: 24, budget: 6)
    }

    /// The route of r03-g20-wide: row 0 west to east (0 … 11), column 11 south (23, 35, …, 143), row 11 west
    /// (142 … 134); 32 cells.
    static let wideRoute: [Int] = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 23, 35, 47, 59, 71, 83, 95, 107, 119, 131,
                                   143, 142, 141, 140, 139, 138, 137, 136, 135, 134]

    /// r03-g20-wide (every maximum at once): 12×12, the 32-cell route ``wideRoute``, 6 gates on route indices 3, 8, 14,
    /// 19, 24 and 29, loop 8, sentinels (29, 1, 2, −2, +1), (81, 0, 2, 2, −1) and (114, 1, 2, 2, −1), hold 6, horizon
    /// 120, budget 40. 2⁴⁸ pattern sets (no judgement digest).
    static func wide() throws(E) -> Level {
        let closed: [Int] = [0, 0, 0, 0, 0, 0, 0, 0]
        return try Level(id: "r03-g20-wide", columns: 12, rows: 12, route: wideRoute,
                         gateIndices: [3, 8, 14, 19, 24, 29],
                         gatePatterns: [closed, closed, closed, closed, closed, closed], loop: 8,
                         sentinelPivots: [29, 81, 114], sentinelAxes: [1, 0, 1], sentinelAmplitudes: [2, 2, 2],
                         sentinelOffsets: [-2, 2, 2], sentinelDirections: [1, -1, -1], hold: 6, horizon: 120,
                         budget: 40)
    }

    /// r03-g20-tight: 4×3, route 4 … 7, a gate on route index 1, loop 2, sentinel (6, 1, 1, 1, −1), hold 0, horizon
    /// 6, budget 1. 4 pattern sets, 2 escaping.
    static func tight() throws(E) -> Level {
        try Level(id: "r03-g20-tight", columns: 4, rows: 3, route: [4, 5, 6, 7], gateIndices: [1],
                  gatePatterns: [[0, 0]], loop: 2, sentinelPivots: [6], sentinelAxes: [1], sentinelAmplitudes: [1],
                  sentinelOffsets: [1], sentinelDirections: [-1], hold: 0, horizon: 6, budget: 1)
    }

    /// The ten fixed levels, in pin order (the four named levels first).
    static func fixtures() throws(E) -> [Level] {
        try [fxSmall(), cxSwap(), cxHold(), cxAfter(), solo(), pair(), locked(), trio(), wide(), tight()]
    }

    /// The patterns of `line`: gates separated by "|", each a run of slot digits ("0001|1000|0010" →
    /// [[0, 0, 0, 1], [1, 0, 0, 0], [0, 0, 1, 0]]); "" gives no gates. A character that is not a digit reads as 0.
    static func patterns(_ line: String) -> LabyrinthPatterns {
        if line.isEmpty { return LabyrinthPatterns(gates: []) }
        var gates: [[Int]] = []
        for part in line.split(separator: "|", omittingEmptySubsequences: false) {
            var values: [Int] = []
            for character in part { values.append(Int(String(character)) ?? 0) }
            gates.append(values)
        }
        return LabyrinthPatterns(gates: gates)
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

    /// Whether `gate` is open during the step from tick `tick` by plain arithmetic: slot `tick % loop` (ticks are never
    /// negative here) is present and holds 1; with `firstPassOnly` also only while `tick` < loop.
    static func plainOpen(_ level: Level, _ p: LabyrinthPatterns, gate: Int, tick: Int,
                          firstPassOnly: Bool = false) -> Bool {
        if firstPassOnly && tick >= level.loop { return false }
        let slot: Int = tick % level.loop
        if gate < 0 || gate >= p.gates.count { return false }
        if slot >= p.gates[gate].count { return false }
        return p.gates[gate][slot] == 1
    }

    /// The gate on route index `index` by a plain scan, or nil.
    static func plainGate(_ level: Level, atRouteIndex index: Int) -> Int? {
        for gate in 0..<level.gateIndices.count where level.gateIndices[gate] == index { return gate }
        return nil
    }

    /// The cell of sentinel `j` at `offset` by plain arithmetic: row = pivot / columns, column = pivot % columns, the
    /// offset added to the column (axis 0) or the row (axis 1), cell = row * columns + column.
    static func plainCell(_ level: Level, sentinel j: Int, offset: Int) -> Int {
        var row: Int = level.sentinelPivots[j] / level.columns
        var column: Int = level.sentinelPivots[j] % level.columns
        if level.sentinelAxes[j] == 0 {
            column += offset
        } else {
            row += offset
        }
        return row * level.columns + column
    }

    /// The plain run per tick 0 … horizon: rows [routeIndex, travelerCell, sentinelCell0, …] and the wait flags.
    static func plainRun(_ level: Level, _ p: LabyrinthPatterns,
                         firstPassOnly: Bool = false) -> (rows: [[Int]], waited: [Bool]) {
        let last: Int = level.route.count - 1
        var index: Int = 0
        var offsets: [Int] = level.sentinelOffsets
        var directions: [Int] = level.sentinelDirections
        var rows: [[Int]] = []
        var waited: [Bool] = [false]
        for tick in 0...level.horizon {
            var row: [Int] = [index, level.route[index]]
            for j in 0..<offsets.count { row.append(plainCell(level, sentinel: j, offset: offsets[j])) }
            rows.append(row)
            if tick == level.horizon { break }
            var wait: Bool = false
            if index < last {
                let gate: Int? = plainGate(level, atRouteIndex: index + 1)
                if let gate, !plainOpen(level, p, gate: gate, tick: tick, firstPassOnly: firstPassOnly) {
                    wait = true
                } else {
                    index += 1
                }
            }
            waited.append(wait)
            for j in 0..<offsets.count {
                offsets[j] += directions[j]
                if offsets[j] == level.sentinelAmplitudes[j] || offsets[j] == -level.sentinelAmplitudes[j] {
                    directions[j] = -directions[j]
                }
            }
        }
        return (rows, waited)
    }

    /// Per tick 0 … horizon: [routeIndex, travelerCell, sentinelCell0, …] by the plain run.
    static func plainSteps(_ level: Level, _ p: LabyrinthPatterns) -> [[Int]] {
        plainRun(level, p).rows
    }

    /// Per tick 0 … horizon: whether a closed gate blocked the traveler during the step to that tick (false at 0).
    static func plainWaited(_ level: Level, _ p: LabyrinthPatterns) -> [Bool] {
        plainRun(level, p).waited
    }

    /// The sentinel the traveler touches at tick `tick` of the plain rows, by a plain scan in sentinel order: a shared
    /// cell first, then (from tick 1, when `swaps`) a swap with the previous tick. Nil when none touches.
    static func plainContact(_ rows: [[Int]], tick: Int, swaps: Bool = true) -> Int? {
        let now: [Int] = rows[tick]
        for body in 2..<now.count {
            if now[1] == now[body] { return body - 2 }
            if swaps && tick > 0 && rows[tick - 1][1] == now[body] && rows[tick - 1][body] == now[1] {
                return body - 2
            }
        }
        return nil
    }

    /// The plain physical judgement text, ignoring the certified flag: "caught:<t>:<j>" at the first contact,
    /// "escaped:<a>" at tick a + hold after the arrival a, else "stranded" (never "impossible"). Variants: `swaps`
    /// false counts only shared cells; `hold` overrides the level's hold; `wholeHorizon` counts contacts over the whole
    /// run and escapes when the arrival a has a + hold ≤ horizon; `firstPassOnly` opens a gate only when t < loop.
    static func plainJudge(_ level: Level, _ p: LabyrinthPatterns, swaps: Bool = true, hold: Int? = nil,
                           wholeHorizon: Bool = false, firstPassOnly: Bool = false) -> String {
        let rows: [[Int]] = plainRun(level, p, firstPassOnly: firstPassOnly).rows
        let last: Int = level.route.count - 1
        let held: Int = hold ?? level.hold
        if wholeHorizon {
            for tick in 0..<rows.count {
                if let j = plainContact(rows, tick: tick, swaps: swaps) { return "caught:\(tick):\(j)" }
            }
            for tick in 0..<rows.count where rows[tick][0] == last {
                return tick + held <= level.horizon ? "escaped:\(tick)" : "stranded"
            }
            return "stranded"
        }
        var arrival: Int = -1
        for tick in 0..<rows.count {
            if let j = plainContact(rows, tick: tick, swaps: swaps) { return "caught:\(tick):\(j)" }
            if arrival < 0 && rows[tick][0] == last { arrival = tick }
            if arrival >= 0 && tick == arrival + held { return "escaped:\(arrival)" }
        }
        return "stranded"
    }

    /// The plain verdict text: "impossible" on a certified level, otherwise the plain judgement
    /// (``plainJudge(_:_:swaps:hold:wholeHorizon:firstPassOnly:)``).
    static func plainVerdict(_ level: Level, _ p: LabyrinthPatterns) -> String {
        level.certifiedImpossible ? "impossible" : plainJudge(level, p)
    }

    /// The plain patterns line: per gate its values written one after the other, gates joined by "|".
    static func plainLine(_ p: LabyrinthPatterns) -> String {
        var parts: [String] = []
        for gate in p.gates {
            var text: String = ""
            for value in gate { text += String(value) }
            parts.append(text)
        }
        return parts.joined(separator: "|")
    }

    /// The free gates by a plain scan of the locked list, in index order.
    static func plainFree(_ level: Level) -> [Int] {
        var free: [Int] = []
        for gate in 0..<level.gateIndices.count {
            var isLocked: Bool = false
            for entry in level.locked where entry == gate { isLocked = true }
            if !isLocked { free.append(gate) }
        }
        return free
    }

    /// The plain toggles in the contract's move order: every free gate in index order, each slot 0 ..< loop.
    static func plainToggles(_ level: Level) -> [(gate: Int, slot: Int)] {
        var result: [(gate: Int, slot: Int)] = []
        for gate in plainFree(level) {
            for slot in 0..<level.loop { result.append((gate, slot)) }
        }
        return result
    }

    /// `p` with slot `slot` of gate `gate` toggled (1 → 0, anything else → 1). Unchecked (the slot must exist).
    static func plainToggled(_ p: LabyrinthPatterns, gate: Int, slot: Int) -> LabyrinthPatterns {
        var gates: [[Int]] = p.gates
        gates[gate][slot] = gates[gate][slot] == 1 ? 0 : 1
        return LabyrinthPatterns(gates: gates)
    }

    /// The start patterns by plain copy of the stored gate patterns.
    static func plainStart(_ level: Level) -> LabyrinthPatterns {
        LabyrinthPatterns(gates: level.gatePatterns)
    }

    /// The patterns of a full value vector by plain loops: locked gates as stored, free gate number k takes values
    /// k · loop ..< (k + 1) · loop. Unchecked.
    static func plainPatterns(_ level: Level, values: [Int]) -> LabyrinthPatterns {
        let free: [Int] = plainFree(level)
        var gates: [[Int]] = level.gatePatterns
        for position in 0..<free.count {
            var pattern: [Int] = []
            for slot in 0..<level.loop { pattern.append(values[position * level.loop + slot]) }
            gates[free[position]] = pattern
        }
        return LabyrinthPatterns(gates: gates)
    }

    /// Every pattern set of the level, enumerated by a binary counter over the free gates' slots (free gate order,
    /// slot 0 first, the first variable most significant, the last fastest); locked gates as stored.
    /// 2^(free · loop) pattern sets; meant for levels of a few thousand.
    static func plainAllPatterns(_ level: Level) -> [LabyrinthPatterns] {
        let bits: Int = plainFree(level).count * level.loop
        var result: [LabyrinthPatterns] = []
        var values: [Int] = Array(repeating: 0, count: bits)
        while true {
            result.append(plainPatterns(level, values: values))
            var position: Int = bits - 1
            while position >= 0 && values[position] == 1 {
                values[position] = 0
                position -= 1
            }
            if position < 0 { return result }
            values[position] = 1
        }
    }

    /// The plain breadth-first walk from the start: every reachable pattern set in visit order (successors in
    /// ``plainToggles(_:)`` order), or nil when more than `limit` are reached.
    static func plainReachable(_ level: Level, limit: Int) -> [LabyrinthPatterns]? {
        let start: LabyrinthPatterns = plainStart(level)
        let toggles: [(gate: Int, slot: Int)] = plainToggles(level)
        var seen: Set<LabyrinthPatterns> = [start]
        var queue: [LabyrinthPatterns] = [start]
        var head: Int = 0
        while head < queue.count {
            let current: LabyrinthPatterns = queue[head]
            head += 1
            for toggle in toggles {
                let next: LabyrinthPatterns = plainToggled(current, gate: toggle.gate, slot: toggle.slot)
                if seen.contains(next) { continue }
                seen.insert(next)
                if seen.count > limit { return nil }
                queue.append(next)
            }
        }
        return queue
    }

    /// The breadth-first depth (fewest edits from the start) and the number of shortest edit sequences of every
    /// reachable pattern set, by the plain walk. No limit; meant for levels of a few thousand pattern sets.
    static func plainDepthsAndWays(_ level: Level)
        -> (depths: [LabyrinthPatterns: Int], ways: [LabyrinthPatterns: Int]) {
        let start: LabyrinthPatterns = plainStart(level)
        let toggles: [(gate: Int, slot: Int)] = plainToggles(level)
        var depth: [LabyrinthPatterns: Int] = [start: 0]
        var ways: [LabyrinthPatterns: Int] = [start: 1]
        var queue: [LabyrinthPatterns] = [start]
        var head: Int = 0
        while head < queue.count {
            let current: LabyrinthPatterns = queue[head]
            head += 1
            let here: Int = depth[current] ?? 0
            let count: Int = ways[current] ?? 0
            for toggle in toggles {
                let next: LabyrinthPatterns = plainToggled(current, gate: toggle.gate, slot: toggle.slot)
                if let known = depth[next] {
                    if known == here + 1 { ways[next] = (ways[next] ?? 0) + count }
                    continue
                }
                depth[next] = here + 1
                ways[next] = count
                queue.append(next)
            }
        }
        return (depth, ways)
    }

    /// The fewest edits from the start of every reachable pattern set (plain breadth-first walk).
    static func plainDepths(_ level: Level) -> [LabyrinthPatterns: Int] {
        plainDepthsAndWays(level).depths
    }

    /// The number of shortest edit sequences from the start to every reachable pattern set (plain breadth-first walk).
    static func plainWays(_ level: Level) -> [LabyrinthPatterns: Int] {
        plainDepthsAndWays(level).ways
    }

    /// The smallest violated constraint of the contract's §Constraint form at search prefix `prefix`, by plain loops:
    /// the prefix holds, per free gate in index order, per slot 0 ..< loop, 1 when open; a free gate is decided when
    /// all its loop values are present and each is 0 or 1; locked gates are decided as stored. With every gate decided
    /// the plain judgement decides (caught → 1, stranded → 0, escaped → nil). Otherwise an own run loop follows the
    /// traveler to the first tick t* at which it stands at i with an undecided gate on i + 1: a contact at a tick ≤ t*
    /// gives 1, else t* + (last − i) + hold > horizon gives 0, else nil; without such a tick the plain judgement of
    /// the run (undecided gates closed, never consulted) decides as above.
    static func plainFirstViolation(_ level: Level, prefix: [Int]) -> Int? {
        let free: [Int] = plainFree(level)
        let loop: Int = level.loop
        var decided: [Bool] = Array(repeating: false, count: level.gateIndices.count)
        for gate in level.locked { decided[gate] = true }
        var gates: [[Int]] = level.gatePatterns
        for position in 0..<free.count {
            var known: Bool = true
            var pattern: [Int] = Array(repeating: 0, count: loop)
            for slot in 0..<loop {
                let at: Int = position * loop + slot
                if at >= prefix.count || (prefix[at] != 0 && prefix[at] != 1) {
                    known = false
                } else {
                    pattern[slot] = prefix[at]
                }
            }
            gates[free[position]] = known ? pattern : Array(repeating: 0, count: loop)
            decided[free[position]] = known
        }
        let p: LabyrinthPatterns = LabyrinthPatterns(gates: gates)
        var allDecided: Bool = true
        for flag in decided where !flag { allDecided = false }
        if !allDecided {
            let last: Int = level.route.count - 1
            var index: Int = 0
            var offsets: [Int] = level.sentinelOffsets
            var directions: [Int] = level.sentinelDirections
            var previous: [Int] = []
            for tick in 0...level.horizon {
                var now: [Int] = [level.route[index]]
                for j in 0..<offsets.count { now.append(plainCell(level, sentinel: j, offset: offsets[j])) }
                for body in 1..<now.count {
                    if now[0] == now[body] { return 1 }
                    if tick > 0 && previous[0] == now[body] && previous[body] == now[0] { return 1 }
                }
                if index < last, let gate = plainGate(level, atRouteIndex: index + 1), !decided[gate] {
                    return tick + (last - index) + level.hold > level.horizon ? 0 : nil
                }
                previous = now
                if tick == level.horizon { break }
                if index < last {
                    let gate: Int? = plainGate(level, atRouteIndex: index + 1)
                    if gate == nil || plainOpen(level, p, gate: gate ?? 0, tick: tick) { index += 1 }
                }
                for j in 0..<offsets.count {
                    offsets[j] += directions[j]
                    if offsets[j] == level.sentinelAmplitudes[j] || offsets[j] == -level.sentinelAmplitudes[j] {
                        directions[j] = -directions[j]
                    }
                }
            }
        }
        let text: String = plainJudge(level, p)
        if text.hasPrefix("caught") { return 1 }
        if text == "stranded" { return 0 }
        return nil
    }
}
