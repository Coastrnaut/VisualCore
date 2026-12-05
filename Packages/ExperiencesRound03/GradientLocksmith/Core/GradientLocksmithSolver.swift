// GradientLocksmithSolver — feature R03-G06-02 T-R03G0602-007 (agent B) (FR-R03G0602-001 … 008, 012;
// SC-R03G0602-001 … 003, 005, 007; clarifications 1 … 8 and second-pass clarifications 1 … 3; research D1 … D5,
// D8, D11; contract specs/r03-g06-02-deterministic-solver-proof-and-repl/contracts/gradient-locksmith-solver.md). The
// exact, budgeted solver of a Gradient Locksmith level: the setting of fewest turns from a start, the turns that
// reach it, the count of opening settings, a refutation certificate over the shared `ProductSearch` and one
// contrasting puzzle move with the reason the judgement gives for it.
//
// Validation order (FR-R03G0602-012): budget (1 … 100,000,000), then start (default the level's `startOffsets`),
// which must be a board of the level (`GradientLocksmithPuzzle.isBoard`, "board"); the first refusal throws
// `LockSolverError` (reason code "r3-g06.solver") before any work.
//
// Variables (clarification 1, research D2): the free wheels in wheel order (`level.freeWheels`), each valued by its
// final offset 0 … S − 1 (ascending); a prefix of values becomes offsets through
// `GradientLocksmithLock.prefixOffsets`, so fixed wheels keep their start and geared wheels follow their root. The
// setting space (S^F, at most 12⁵ = 248,832) does not depend on the start; only the cost does. Constraints
// (clarification 2): pin i is number i, seam place (s, p) is number P + s · S + p (the lock's own numbering). The
// decision depth of a constraint on seam s is the number of free wheels with an index at most s + 1. Dead ends
// (second-pass clarification 1, research D3): at a prefix of length L, `firstViolation(level, offsets: o,
// throughWheel: k)?.constraint` with (o, k) = `prefixOffsets(level, free: prefix)`, which judges exactly the
// constraints of depth ≤ L in number order. Those of depth < L held at their own depth and depend only on wheels
// already set, so a prefix length at which no constraint has its depth is answered nil without a judgement (an exact
// shortcut; the full depth is always judged). The internal `checkAtFullDepth` variant judges only full settings
// (plain enumeration with the same judgement) for the tests' early-deciding-versus-plain check.
//
// Work (FR-R03G0602-005): one visited node of `ProductSearch` (the root and every single assignment); when the search
// would visit node budget + 1 the result is `undecided(work:)` with the counted nodes, never a verdict. Choice
// (clarification 3, research D4): among the opening settings the least turn count Σ `RingTurns.distance(start, value,
// S)` over the free wheels, then the fewest changed free wheels, then the lexicographically least value vector; the
// search reports solutions in odometer order, so keeping only strict improvements of (turns, changed) keeps the
// lexicographic minimum among ties. Turns (clarification 4, research D5): free wheel by free wheel in wheel order,
// `RingTurns.plan`'s delta repeated `count` times (+1 on a tie of S/2). A best setting at 0 turns (the start opens)
// gives `trivial` with no turns; the whole search still runs, so the count, work and certificate are those of the
// whole space. The certificate is the search's refutation when it holds at most 65,536 entries, else nil; the
// opening count never saturates (at most 248,832). The target is judged again with `GradientLocksmithPuzzle.isSolved`;
// should it not open, the solver answers `undecided(work:)` rather than a witness it cannot back (this cannot happen
// while `firstViolation` agrees with `judge`). Contrast (clarification 6, research D8): the first move of
// `GradientLocksmithPuzzle.moves(in: target)` that `apply` accepts and whose setting the judgement does not open, with
// the judgement's reason; nil (noContrast) when every such move still opens. The contrast judgements are not counted
// as work. The level's move budget and `certifiedImpossible` flag are not read. Integers only; no clock, no random
// source.
import VisualCoreMath
import VisualCoreSimulation

/// A refused solve request; nothing was computed.
public enum LockSolverError: Error, Sendable, Equatable {
    /// The work budget is outside 1 … ``GradientLocksmithSolver/maxBudget`` (the value found).
    case budget(Int)
    /// The start offsets are refused: "board" when they are not a board of the level
    /// (``GradientLocksmithPuzzle/isBoard(_:)``: wrong wheel count, an offset outside 0 … S − 1, a moved fixed wheel
    /// or a geared wheel out of step with its root).
    case start(String)

    /// The stable reason code of every solver refusal: "r3-g06.solver". Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g06.solver" }
}

/// A single puzzle move from a witness target that closes the lock, and the reason the judgement gives for it.
public struct LockContrast: Sendable, Equatable {
    /// The puzzle move from the target (one of ``GradientLocksmithPuzzle/moves(in:)``, accepted by
    /// ``GradientLocksmithPuzzle/apply(_:to:)``).
    public let move: LockMove
    /// ``GradientLocksmithLock/judge(_:offsets:)``'s reason for the moved setting (the play's `blocked` reason on a
    /// commit while turns remain).
    public let reason: LockReason

    /// A contrast of the given values (not checked). Exact; cost O(1).
    public init(move: LockMove, reason: LockReason) {
        self.move = move
        self.reason = reason
    }
}

/// The proof that a level opens from a start: the setting of fewest turns, the turns that reach it, what the search
/// counted, a contrasting wrong turn and the certificate of the whole space.
public struct LockWitness: Sendable, Equatable {
    /// The opening setting of fewest turns from the start (fewest changed free wheels, then the lexicographically
    /// least free-wheel value vector on a tie); a board of the level.
    public let target: LockOffsets
    /// The turns from the start to the target: free wheel by free wheel in wheel order, each `RingTurns.plan`'s delta
    /// (+1 or −1, +1 on a tie of S/2) repeated its count. Empty exactly for a trivial result.
    public let turns: [LockMove]
    /// The number of free wheels whose target offset differs from the start, 0 … free wheels (at most 5).
    public let changedWheels: Int
    /// The number of opening settings in the whole space, 1 … S^F (at most 248,832; never saturates).
    public let openingSettings: Int
    /// The visited search nodes (the root and every single assignment), 1 … the budget.
    public let work: Int
    /// The first puzzle move from the target (``GradientLocksmithPuzzle/moves(in:)`` order) whose setting the lock
    /// does not open, with the judgement's reason; nil when every single turn still opens (noContrast).
    public let contrast: LockContrast?
    /// The refutation certificate of the whole space (dead ends and solutions in odometer order); nil when it would
    /// hold more than ``GradientLocksmithSolver/certificateLimit`` entries.
    public let certificate: ProductRefutation?

    /// A witness of the given values (not checked; ``GradientLocksmithSolver/solve(_:start:budget:)`` produces
    /// checked ones). Exact; cost O(turns).
    public init(target: LockOffsets, turns: [LockMove], changedWheels: Int, openingSettings: Int, work: Int,
                contrast: LockContrast?, certificate: ProductRefutation?) {
        self.target = target
        self.turns = turns
        self.changedWheels = changedWheels
        self.openingSettings = openingSettings
        self.work = work
        self.contrast = contrast
        self.certificate = certificate
    }

    /// The number of turns: the least turn count from the start, Σ over the free wheels of
    /// `RingTurns.distance(start, target, S)`, 0 … 5 · 6 = 30. Cost: O(1). Deterministic.
    public var turnCount: Int { turns.count }

    /// True when exactly one setting opens the lock (`openingSettings` == 1). Cost: O(1). Deterministic.
    public var isUnique: Bool { openingSettings == 1 }
}

/// What a solve found. Deterministic: the same level, start and budget always give the same result.
public enum LockSolverResult: Sendable, Equatable {
    /// The start does not open; the witness reaches the opening setting of fewest turns.
    case solved(LockWitness)
    /// The start already opens; the witness targets the start with no turns and 0 changed wheels.
    case trivial(LockWitness)
    /// The whole search found no opening setting; `work` is the visited node count and `certificate` the refutation
    /// (nil past ``GradientLocksmithSolver/certificateLimit`` entries).
    case unsolvable(work: Int, certificate: ProductRefutation?)
    /// No verdict: the search would visit more nodes than the budget (`work` is the counted nodes, the budget), or,
    /// never expected, the puzzle did not open the target the search chose (`work` is the work spent).
    case undecided(work: Int)
}

/// The exact, budgeted solver of Gradient Locksmith levels (see the file header for the rules).
public enum GradientLocksmithSolver {
    /// The default work budget: 1,000,000 visited search nodes (every legal lock needs at most
    /// 1 + 12 + … + 12⁵ = 271,453).
    public static let defaultBudget: Int = 1_000_000
    /// The largest accepted work budget: 100,000,000 visited search nodes.
    public static let maxBudget: Int = 100_000_000
    /// The most certificate entries (dead ends plus solutions) kept: 65,536.
    public static let certificateLimit: Int = 65_536

    /// The number of constraints of `level`: one per pin, then one per seam place (pins + (wheels − 1) · sectors);
    /// 1 + 3 … 60 + 60. Cost: O(1). Deterministic.
    public static func constraintCount(_ level: GradientLocksmithLevel) -> Int {
        level.pins.count + (level.wheels.count - 1) * level.sectors
    }

    /// The decision depth of every constraint in the lock's numbering (pins in pin order, then seam places
    /// P + s · S + p): for a constraint on seam s, the number of free wheels with an index at most s + 1 (0 when
    /// there are none). Values 0 … free wheels (at most 5); ``constraintCount(_:)`` entries, at most 120.
    ///
    /// Cost: O(constraints · W). Deterministic; depends only on the level.
    public static func decisionDepths(_ level: GradientLocksmithLevel) -> [Int] {
        let seamDepths: [Int] = seamDepthTable(level)
        var result: [Int] = []
        result.reserveCapacity(constraintCount(level))
        for pin in level.pins { result.append(seamDepths[pin.seam]) }
        for seam in 0..<seamDepths.count {
            for _ in 0..<level.sectors { result.append(seamDepths[seam]) }
        }
        return result
    }

    /// Solves `level` from `start` (default: the level's `startOffsets`) within `budget` visited search nodes.
    ///
    /// Range: `budget` 1 … ``maxBudget``; `start` a board of the level (``GradientLocksmithPuzzle/isBoard(_:)``).
    /// Deterministic and identical on every platform (integer lock, fixed search order). Cost: at most `budget` nodes
    /// (every legal lock at most 271,453), each one ``GradientLocksmithLock/prefixOffsets(_:free:)`` and one
    /// ``GradientLocksmithLock/firstViolation(_:offsets:throughWheel:)`` (O(pins + W · S)) where a constraint is
    /// decided, plus one judgement of the target and at most 2 · free wheels (10) judgements for the contrast; the
    /// certificate holds at most 65,536 entries.
    /// - Throws: ``LockSolverError/budget(_:)`` for a budget out of range, then ``LockSolverError/start(_:)``
    ///   ("board") for start offsets that are not a board of the level.
    public static func solve(_ level: GradientLocksmithLevel, start: LockOffsets? = nil,
                             budget: Int = defaultBudget) throws(LockSolverError) -> LockSolverResult {
        try solve(level, start: start, budget: budget, checkAtFullDepth: false)
    }

    /// The solve of ``solve(_:start:budget:)``, or with `checkAtFullDepth` the same search with every constraint
    /// judged only once all free wheels are set (plain enumeration; for the tests' early-deciding-versus-plain check).
    ///
    /// Both modes give the same kind, target, turns, changed wheels, opening count and contrast; work and certificate
    /// differ (plain enumeration never cuts a branch early). Range, throws, cost and determinism: as `solve`.
    static func solve(_ level: GradientLocksmithLevel, start: LockOffsets?, budget: Int,
                      checkAtFullDepth: Bool) throws(LockSolverError) -> LockSolverResult {
        guard budget >= 1 && budget <= maxBudget else { throw .budget(budget) }
        let origin: LockOffsets = start ?? level.startOffsets
        let puzzle: GradientLocksmithPuzzle = GradientLocksmithPuzzle(level: level)
        guard puzzle.isBoard(origin) else { throw .start("board") }

        let free: [Int] = level.freeWheels
        let sectors: Int = level.sectors
        var startValues: [Int] = []
        for wheel in free { startValues.append(origin.wheels[wheel]) }
        let sizes: [Int] = Array(repeating: sectors, count: free.count)

        // decided[L]: whether some constraint has decision depth L (the full depth is always judged).
        var decided: [Bool] = Array(repeating: false, count: free.count + 1)
        decided[free.count] = true
        if !checkAtFullDepth {
            for depth in decisionDepths(level) { decided[depth] = true }
        }

        var tracker: Tracker = Tracker(startValues: startValues, sectors: sectors)
        let outcome: ProductSearchOutcome
        do {
            outcome = try ProductSearch.run(
                domainSizes: sizes, budget: budget, keepLimit: certificateLimit,
                violated: { (prefix: [Int]) -> Int? in
                    guard decided[prefix.count] else { return nil }
                    let prefixed: (offsets: LockOffsets, throughWheel: Int) =
                        GradientLocksmithLock.prefixOffsets(level, free: prefix)
                    return GradientLocksmithLock.firstViolation(level, offsets: prefixed.offsets,
                                                                throughWheel: prefixed.throughWheel)?.constraint
                },
                onSolution: { (values: [Int]) -> Void in tracker.record(values) })
        } catch {
            // Domains hold 3 … 12 values, at most 5 variables, and budget and keep limit are in range, so only a
            // budget the shared search refuses could arrive here; it is reported as this solver's budget refusal.
            switch error {
            case .budget: throw .budget(budget)
            default: preconditionFailure("validated search inputs refused: \(error)")
            }
        }
        if !outcome.finished { return .undecided(work: outcome.work) }
        guard let best = tracker.best else {
            return .unsolvable(work: outcome.work, certificate: outcome.refutation)
        }
        let target: LockOffsets = GradientLocksmithLock.prefixOffsets(level, free: best).offsets
        guard puzzle.isSolved(target) else { return .undecided(work: outcome.work) }
        let witness: LockWitness = LockWitness(target: target,
                                               turns: turns(free: free, from: startValues, to: best, sectors: sectors),
                                               changedWheels: tracker.bestChanged,
                                               openingSettings: outcome.solutionCount, work: outcome.work,
                                               contrast: contrast(level, target: target),
                                               certificate: outcome.refutation)
        return tracker.bestTurns == 0 ? .trivial(witness) : .solved(witness)
    }

    // MARK: - Constraints

    /// Per seam s (0 … W − 2), the number of free wheels with an index at most s + 1. Cost: O(W). Deterministic.
    private static func seamDepthTable(_ level: GradientLocksmithLevel) -> [Int] {
        let free: [Int] = level.freeWheels
        var result: [Int] = []
        for seam in 0..<max(level.wheels.count - 1, 0) {
            var count: Int = 0
            for wheel in free where wheel <= seam + 1 { count += 1 }
            result.append(count)
        }
        return result
    }

    // MARK: - Witness parts

    /// The turns from `start` to `target` values of the free wheels `free`: for each free wheel in order,
    /// `RingTurns.plan`'s delta repeated its count. Range: values 0 … `sectors` − 1. Exact; cost O(turns).
    static func turns(free: [Int], from start: [Int], to target: [Int], sectors: Int) -> [LockMove] {
        var result: [LockMove] = []
        for position in 0..<free.count {
            let plan: (delta: Int, count: Int) = RingTurns.plan(from: start[position], to: target[position],
                                                                count: sectors)
            for _ in 0..<plan.count { result.append(LockMove(wheel: free[position], direction: plan.delta)) }
        }
        return result
    }

    /// The first move of ``GradientLocksmithPuzzle/moves(in:)`` that ``GradientLocksmithPuzzle/apply(_:to:)``
    /// accepts from `target` and whose setting the judgement does not open, with the judgement's reason; nil when
    /// every accepted move still opens.
    ///
    /// Range: `target` a board of the level. Deterministic. Cost: at most 2 · free wheels (10) judgements; not
    /// counted as work.
    static func contrast(_ level: GradientLocksmithLevel, target: LockOffsets) -> LockContrast? {
        let puzzle: GradientLocksmithPuzzle = GradientLocksmithPuzzle(level: level)
        for move in puzzle.moves(in: target) {
            guard let next = puzzle.apply(move, to: target) else { continue }
            if let reason = GradientLocksmithLock.judge(level, offsets: next).reason {
                return LockContrast(move: move, reason: reason)
            }
        }
        return nil
    }

    // MARK: - Search state

    /// Keeps the best opening value vector by (turn count, changed free wheels); the first of a tie is kept, which is
    /// the lexicographically least because solutions arrive in odometer order.
    private struct Tracker {
        /// The start offset of each free wheel.
        let startValues: [Int]
        /// The ring size S.
        let sectors: Int
        /// The best value vector so far.
        var best: [Int]? = nil
        /// Its turn count from the start.
        var bestTurns: Int = Int.max
        /// Its changed free wheels.
        var bestChanged: Int = Int.max

        init(startValues: [Int], sectors: Int) {
            self.startValues = startValues
            self.sectors = sectors
        }

        /// Records the opening setting `values` (one offset per free wheel, odometer order). Cost: O(free wheels).
        mutating func record(_ values: [Int]) {
            var turns: Int = 0
            var changed: Int = 0
            for position in 0..<values.count {
                turns += RingTurns.distance(from: startValues[position], to: values[position], count: sectors)
                if values[position] != startValues[position] { changed += 1 }
            }
            if best != nil {
                if turns > bestTurns { return }
                if turns == bestTurns && changed >= bestChanged { return }
            }
            best = values
            bestTurns = turns
            bestChanged = changed
        }
    }
}
