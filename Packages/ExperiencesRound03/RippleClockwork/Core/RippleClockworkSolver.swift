// RippleClockworkSolver — feature R03-G02-02 T-R03G0202-003 (agent A) (FR-R03G0202-001 … 007, 011, 012;
// SC-R03G0202-001 … 004, 007; clarifications 1 … 4; research D1 … D4; contract
// specs/r03-g02-02-deterministic-solver-proof-and-repl/contracts/ripple-clockwork-solver.md). The exact, budgeted
// solver of a Ripple Clockwork level: the minimal-move control setting from a start, the single moves that reach it,
// the count of solving settings and one contrasting puzzle move with the block reason a commit of it gives.
//
// Validation order: budget (1 … 100,000,000), then start (default the level's start settings): one step per dial,
// one index per selector, then each dial step in 0 … steps − 1, then each index within its selector's list; the first
// bad value throws `ClockSolverError` (reason code "r3-g02.solver") before any work.
//
// Search (clarifications 1 and 2): depth first over the gears in level order. A gear's options are its dial steps
// 0 … steps − 1 (outer) times its selector indices 0 … count − 1 (inner); a gear without a control has one option
// (its own phase and ratio). Each assignment of a gear is one visited node, one unit of work; when the count would
// exceed the budget the result is `undecided(work: budget)` at once. After assigning gears 0 … g, with R the sum over
// the unassigned gears of (radius + |lift| + 1) plus 2, the assignment is pruned when some node n has a hold tick
// t = (n.tick + h) mod 512, h 0 … 4, with |P − n.centre|² > (n.radius + R)² in exact Int64, P the rounded
// `RippleClockworkField.position` of the assigned effective gears at t (phase step · 65,536 / steps for a dial, ratio
// allowed[index] for a selector). A gear moves the particle by at most radius + |lift|, and the kernel and the two
// roundings add at most 1 per gear and 2 overall, so no solving setting is ever pruned. Only nodes prune; a complete
// setting that survives is judged with `RippleClockworkField.judge`.
//
// Choice (clarification 3, FR-R03G0202-003): among the solving settings the least `cost` from the start (Σ dial
// min(d, steps − d), d = (target − start) mod steps, plus Σ selector |Δ|), then the lexicographically least control
// vector (dial steps in dial order, then ratio indices in selector order). The solving count saturates at 2⁶². Moves:
// dials first in dial order, d ≤ steps − d gives d moves of +1 (so + on an exact half), else steps − d moves of −1;
// then selectors in selector order (control dials + s), |Δ| moves of the sign of Δ. A start that solves gives
// `trivial` with no moves (the search still runs, so the count and work are those of the whole search). Contrast
// (clarification 4): `RippleClockworkPuzzle.moves(in: target)` in order (dials then selectors, −1 before +1),
// skipping a nil `apply`; the first whose full judgement does not solve, with `RippleClockworkPlay.block(of:in:)` of
// that judgement. The contrast judgements are not counted as work. The level's move budget and certificate are ignored.
// Integers only; no clock, no random source.

import VisualCoreMath
import VisualCoreSimulation

/// A refused solve request; nothing was computed.
public enum ClockSolverError: Error, Sendable, Equatable {
    /// The work budget is outside 1 … ``RippleClockworkSolver/maxBudget`` (the value found).
    case budget(Int)
    /// The start settings are refused: "dial count" or "ratio count" when they do not hold one value per dial or per
    /// selector, else "dial <i>" for the first dial step outside 0 … steps − 1, then "ratio <i>" for the first ratio
    /// index outside its selector's list.
    case start(String)

    /// The stable reason code of every solver refusal: "r3-g02.solver". Cost: O(1).
    public var reasonCode: String { "r3-g02.solver" }
}

/// A puzzle move from a witness target that breaks the solution, and the block reason a commit of it gives.
public struct ClockContrast: Sendable, Equatable {
    /// The puzzle move from the target: one control (dials 0 … d − 1, then selectors), delta −1 or +1.
    public let move: ClockMove
    /// `RippleClockworkPlay`'s block rule applied to the full judgement of the moved setting.
    public let reason: ClockBlock

    /// A contrast of the given values (not checked). Exact; cost O(1).
    public init(move: ClockMove, reason: ClockBlock) {
        self.move = move
        self.reason = reason
    }
}

/// The proof that a level is solvable from a start: the minimal setting, the single moves that reach it and what the
/// search found on the way.
public struct ClockWitness: Sendable, Equatable {
    /// The solving setting of least move cost from the start (lexicographically least control vector on a tie).
    public let target: ClockSettings
    /// The single moves from the start to the target: dials in dial order, each the shorter way round (+ on an exact
    /// half), then selectors in selector order; every delta is ±1. Empty exactly for a trivial result.
    public let moves: [ClockMove]
    /// The number of moves: the minimal move cost from the start, 0 … Σ steps / 2 + Σ (count − 1). Cost: O(1).
    public var moveCount: Int { moves.count }
    /// The number of solving settings found by the whole search, saturating at 2⁶².
    public let solvingSettings: UInt64
    /// The visited search nodes (gear assignments, partial and complete), 1 … the budget.
    public let work: Int
    /// The first puzzle move from the target (dials then selectors, −1 before +1) that does not solve; nil only with
    /// `noContrast`.
    public let contrast: ClockContrast?
    /// True when every legal puzzle move from the target still solves (then `contrast` is nil).
    public let noContrast: Bool

    /// A witness of the given values (not checked; ``RippleClockworkSolver/solve(_:start:budget:)`` produces checked
    /// ones). Exact; cost O(moves).
    public init(target: ClockSettings, moves: [ClockMove], solvingSettings: UInt64, work: Int,
                contrast: ClockContrast?, noContrast: Bool) {
        self.target = target
        self.moves = moves
        self.solvingSettings = solvingSettings
        self.work = work
        self.contrast = contrast
        self.noContrast = noContrast
    }
}

/// What a solve found. Deterministic: the same level, start and budget always give the same result.
public enum ClockSolveResult: Sendable, Equatable {
    /// The start does not solve; the witness reaches the minimal solving setting.
    case solved(ClockWitness)
    /// The start already solves; the witness targets the start with no moves.
    case trivial(ClockWitness)
    /// The whole search found no solving setting; `work` is the visited node count.
    case unsolvable(work: Int)
    /// The search would visit more nodes than the budget; `work` is the budget. No verdict.
    case undecided(work: Int)
}

/// The exact, budgeted solver of Ripple Clockwork levels (see the file header for the rules).
public enum RippleClockworkSolver {
    /// The default work budget: 1,000,000 visited search nodes.
    public static let defaultBudget: Int = 1_000_000
    /// The largest accepted work budget: 100,000,000 visited search nodes.
    public static let maxBudget: Int = 100_000_000
    /// The cap of ``ClockWitness/solvingSettings``: 2⁶².
    static let solvingCap: UInt64 = 1 << 62

    /// Solves `level` from `start` (default: the level's start settings) within `budget` visited search nodes.
    ///
    /// Range: `budget` 1 … ``maxBudget``; `start` one step per dial in 0 … steps − 1 and one index per selector
    /// within its list. Deterministic and identical on every platform (integer field, fixed search order). Cost: at
    /// most `budget` nodes, each at most 5 · nodes positions of up to 8 gears, plus one full judgement per surviving
    /// complete setting and at most 2 · controls judgements for the contrast.
    /// - Throws: ``ClockSolverError/budget(_:)`` for a budget out of range, then ``ClockSolverError/start(_:)`` for
    ///   start settings of the wrong shape or with a value out of range.
    public static func solve(_ level: RippleClockworkLevel, start: ClockSettings? = nil,
                             budget: Int = defaultBudget) throws(ClockSolverError) -> ClockSolveResult {
        try solveDetailed(level, start: start, budget: budget).0
    }

    /// The result of ``solve(_:start:budget:)`` plus the number of solving settings whose cost equals the minimal
    /// cost (R03-G02-03 uniqueness check).
    ///
    /// The count comes from the same search, work and order as `solve`: the reach bound never drops a solving
    /// setting, so it is exact. It is 0 for `unsolvable` and `undecided` and at least 1 otherwise. Range and throws:
    /// as `solve`. Deterministic. Cost: as `solve`.
    static func solveDetailed(_ level: RippleClockworkLevel, start: ClockSettings? = nil,
                              budget: Int = defaultBudget) throws(ClockSolverError) -> (ClockSolveResult, Int) {
        guard budget >= 1 && budget <= maxBudget else { throw .budget(budget) }
        let origin: ClockSettings = try checkedStart(level, start)
        var search: Search = Search(level: level, origin: origin, budget: budget)
        search.visit(gear: 0)
        if search.exceeded { return (.undecided(work: budget), 0) }
        guard let target = search.best else { return (.unsolvable(work: search.work), 0) }
        let moves: [ClockMove] = movesBetween(level, from: origin, to: target)
        let breaking: ClockContrast? = contrast(level, target: target)
        let witness: ClockWitness = ClockWitness(target: target, moves: moves, solvingSettings: search.count,
                                                 work: search.work, contrast: breaking, noContrast: breaking == nil)
        return (moves.isEmpty ? .trivial(witness) : .solved(witness), search.minimalCount)
    }

    /// The move cost from `start` to `target`: Σ dial circular distance min(d, steps − d), d = (target − start) mod
    /// steps (``RingTurns/distance(from:to:count:)``), plus Σ selector |index difference|.
    ///
    /// Range: both settings one value per dial and per selector (checked by precondition); dial steps may be any
    /// integer (taken modulo the dial's steps). Exact; cost O(controls).
    public static func cost(_ level: RippleClockworkLevel, from start: ClockSettings, to target: ClockSettings) -> Int {
        precondition(start.dialSteps.count == level.dials.count && target.dialSteps.count == level.dials.count,
                     "one step per dial")
        precondition(start.ratioIndices.count == level.ratios.count && target.ratioIndices.count == level.ratios.count,
                     "one index per ratio selector")
        var total: Int = 0
        for d in 0..<level.dials.count {
            let steps: Int = level.dials[d].steps
            total += RingTurns.distance(from: start.dialSteps[d], to: target.dialSteps[d], count: steps)
        }
        for s in 0..<level.ratios.count {
            total += abs(target.ratioIndices[s] - start.ratioIndices[s])
        }
        return total
    }

    // MARK: - Witness parts

    /// The single ±1 moves from `origin` to `target`: dials in dial order the shorter way round (+ on an exact half,
    /// each dial's ``RingTurns/plan(from:to:count:)``), then selectors in selector order by the sign of the
    /// difference. Range: both settings in range. Exact; cost O(controls + moves).
    static func movesBetween(_ level: RippleClockworkLevel, from origin: ClockSettings,
                             to target: ClockSettings) -> [ClockMove] {
        var moves: [ClockMove] = []
        for d in 0..<level.dials.count {
            let steps: Int = level.dials[d].steps
            let plan: (delta: Int, count: Int) = RingTurns.plan(from: origin.dialSteps[d], to: target.dialSteps[d],
                                                                count: steps)
            for _ in 0..<plan.count { moves.append(ClockMove(control: d, delta: plan.delta)) }
        }
        for s in 0..<level.ratios.count {
            let difference: Int = target.ratioIndices[s] - origin.ratioIndices[s]
            if difference == 0 { continue }
            let delta: Int = difference > 0 ? 1 : -1
            for _ in 0..<abs(difference) {
                moves.append(ClockMove(control: level.dials.count + s, delta: delta))
            }
        }
        return moves
    }

    /// The first puzzle move from `target` (``RippleClockworkPuzzle/moves(in:)`` order, a nil `apply` skipped) whose
    /// full judgement does not solve, with `RippleClockworkPlay`'s block reason of that judgement; nil when every legal
    /// move still solves.
    ///
    /// Range: `target` in range. Deterministic. Cost: at most 2 · controls full judgements; not counted as work.
    static func contrast(_ level: RippleClockworkLevel, target: ClockSettings) -> ClockContrast? {
        let found: (move: ClockMove, reason: ClockBlock)? = PuzzleContrast.first(
            RippleClockworkPuzzle(level: level), from: target,
            reason: { (next: ClockSettings) -> ClockBlock? in
                let judgement: ClockJudgement = RippleClockworkField.judge(level, next)
                return judgement.isSolved ? nil : RippleClockworkPlay.block(of: judgement, in: level)
            })
        guard let found else { return nil }
        return ClockContrast(move: found.move, reason: found.reason)
    }

    // MARK: - Validation

    /// The validated start: the level's start settings when `start` is nil.
    private static func checkedStart(_ level: RippleClockworkLevel,
                                     _ start: ClockSettings?) throws(ClockSolverError) -> ClockSettings {
        guard let start else { return level.startSettings }
        guard start.dialSteps.count == level.dials.count else { throw .start("dial count") }
        guard start.ratioIndices.count == level.ratios.count else { throw .start("ratio count") }
        for d in 0..<level.dials.count where start.dialSteps[d] < 0 || start.dialSteps[d] >= level.dials[d].steps {
            throw .start("dial \(d)")
        }
        for s in 0..<level.ratios.count
        where start.ratioIndices[s] < 0 || start.ratioIndices[s] >= level.ratios[s].allowed.count {
            throw .start("ratio \(s)")
        }
        return start
    }

    // MARK: - Search

    /// The depth-first search state: the assigned effective gears, the current control values, the work, the
    /// solving count and the best setting so far.
    private struct Search {
        let level: RippleClockworkLevel
        let origin: ClockSettings
        let budget: Int
        /// Per gear, the index of its dial or −1.
        let dialOf: [Int]
        /// Per gear, the index of its ratio selector or −1.
        let selectorOf: [Int]
        /// reach[g]: Σ over gears g … last of (radius + |lift| + 1) plus 2; reach[gear count] is 2.
        let reach: [Int64]
        /// The effective gears assigned so far, in gear order.
        var assigned: [ClockGear] = []
        /// The current dial steps (meaningful for the assigned gears).
        var dialSteps: [Int]
        /// The current ratio indices (meaningful for the assigned gears).
        var ratioIndices: [Int]
        /// Visited nodes.
        var work: Int = 0
        /// Set when a node beyond the budget would be visited.
        var exceeded: Bool = false
        /// Solving complete settings, saturating at the cap.
        var count: UInt64 = 0
        /// The best solving setting so far.
        var best: ClockSettings? = nil
        /// Its cost from the origin.
        var bestCost: Int = Int.max
        /// Its control vector.
        var bestVector: [Int] = []
        /// Solving settings at ``bestCost`` (reset when a cheaper one is found).
        var minimalCount: Int = 0

        init(level: RippleClockworkLevel, origin: ClockSettings, budget: Int) {
            self.level = level
            self.origin = origin
            self.budget = budget
            var dialOf: [Int] = Array(repeating: -1, count: level.gears.count)
            for d in 0..<level.dials.count { dialOf[level.dials[d].gear] = d }
            var selectorOf: [Int] = Array(repeating: -1, count: level.gears.count)
            for s in 0..<level.ratios.count { selectorOf[level.ratios[s].gear] = s }
            self.dialOf = dialOf
            self.selectorOf = selectorOf
            var reach: [Int64] = Array(repeating: 2, count: level.gears.count + 1)
            var g: Int = level.gears.count - 1
            while g >= 0 {
                let gear: ClockGear = level.gears[g]
                reach[g] = reach[g + 1] + Int64(gear.radius) + Int64(gear.lift.magnitude) + 1
                g -= 1
            }
            self.reach = reach
            self.dialSteps = origin.dialSteps
            self.ratioIndices = origin.ratioIndices
        }

        /// Visits every option of gear `g` (dial steps outer, selector indices inner), pruning and recursing.
        mutating func visit(gear g: Int) {
            let base: ClockGear = level.gears[g]
            let d: Int = dialOf[g]
            let s: Int = selectorOf[g]
            let phaseCount: Int = d >= 0 ? level.dials[d].steps : 1
            let ratioCount: Int = s >= 0 ? level.ratios[s].allowed.count : 1
            let last: Bool = g + 1 == level.gears.count
            for step in 0..<phaseCount {
                for index in 0..<ratioCount {
                    if exceeded { return }
                    if work >= budget {
                        exceeded = true
                        return
                    }
                    work += 1
                    var phase: Int = base.phase
                    var ratio: Int = base.ratio
                    if d >= 0 {
                        dialSteps[d] = step
                        phase = step * (RippleClockworkField.phaseUnits / level.dials[d].steps)
                    }
                    if s >= 0 {
                        ratioIndices[s] = index
                        ratio = level.ratios[s].allowed[index]
                    }
                    assigned.append(ClockGear(radius: base.radius, lift: base.lift, ratio: ratio, phase: phase))
                    if !pruned(reach: reach[g + 1]) {
                        if last { judgeComplete() } else { visit(gear: g + 1) }
                    }
                    assigned.removeLast()
                }
            }
        }

        /// Whether some node is farther than its radius plus `reach` from the partial position at a hold tick.
        func pruned(reach: Int64) -> Bool {
            for node in level.nodes {
                let limit: Int64 = Int64(node.radius) + reach
                let limitSquared: Int64 = limit * limit
                for h in 0..<RippleClockworkLevel.hold {
                    let t: Int = (node.tick + h) % RippleClockworkLevel.cycle
                    let p: GridPoint = RippleClockworkField.position(assigned, tick: t)
                    let dx: Int64 = Int64(p.x - node.centre.x)
                    let dy: Int64 = Int64(p.y - node.centre.y)
                    let dz: Int64 = Int64(p.z - node.centre.z)
                    if dx * dx + dy * dy + dz * dz > limitSquared { return true }
                }
            }
            return false
        }

        /// Judges the complete current setting and keeps the count and the best setting.
        mutating func judgeComplete() {
            let settings: ClockSettings = ClockSettings(dialSteps: dialSteps, ratioIndices: ratioIndices)
            guard RippleClockworkField.judge(level, settings).isSolved else { return }
            count = count >= RippleClockworkSolver.solvingCap ? RippleClockworkSolver.solvingCap : count + 1
            let cost: Int = RippleClockworkSolver.cost(level, from: origin, to: settings)
            let vector: [Int] = dialSteps + ratioIndices
            if cost < bestCost {
                minimalCount = 1
            } else if cost == bestCost {
                minimalCount += 1
            }
            if cost < bestCost || (cost == bestCost && Self.precedes(vector, bestVector)) {
                best = settings
                bestCost = cost
                bestVector = vector
            }
        }

        /// Whether `a` comes before `b` lexicographically (equal lengths).
        static func precedes(_ a: [Int], _ b: [Int]) -> Bool {
            for i in 0..<min(a.count, b.count) where a[i] != b[i] {
                return a[i] < b[i]
            }
            return false
        }
    }
}
