// GeodeLocksmithSolver — feature R03-G25-02 T-R03G2502-008 (agent B) (FR-R03G2502-001 … 008, 011;
// SC-R03G2502-001 … 003, 005, 008; research S1 … S6, S10; contract
// specs/r03-g25-02-deterministic-solver-proof-and-repl/contracts/solver.md).
// The exact, budgeted solver of a Geode Locksmith level: the solving state nearest the start in edits, the ±1 edits
// that reach it, the count of solving states over the free coordinates, a refutation certificate of the whole space
// and one contrasting edit with the physical judgement it earns. It writes no search of its own: the committed
// rings-and-lines `CheapestDialSearch.run(sizes:start:wraps:budget:keepLimit:violated:)` carries it, with the normal
// (a ring of 6), the offset (a line of 2R + 1) and one ring of 6 per free ring, and
// `GeodeLocksmithGeode.firstViolation` passed straight through as the game's constraints. No VisualCore change
// (research S1).
//
// Validation order (research S3, S5): budget (1 … 100,000,000), then start (default the level's `startState`), which
// must be a board of the level (`GeodeLocksmithPuzzle.isBoard`, "board"); the first refusal throws
// `GeodeLocksmithSolverError` (reason code "r3-g25.solver") before any node.
// Integers only; no clock, no random source.
import VisualCoreMath
import VisualCoreSimulation

/// A refused solve request; nothing was computed.
///
/// Every case carries the stable reason code ``reasonCode``. Cost: O(1). Deterministic.
public enum GeodeLocksmithSolverError: Error, ReasonCodedError, Sendable, Equatable {
    /// The work budget is outside 1 … ``GeodeLocksmithSolver/maxBudget``; carries the value found.
    case budget(Int)
    /// The start state is refused: "board" when it is not a board of the level (``GeodeLocksmithPuzzle/isBoard(_:)``).
    case start(String)

    /// The stable reason code of every solver refusal: "r3-g25.solver". Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g25.solver" }
}

/// One puzzle edit from a witness target after which the lock no longer opens, and the judgement it earns.
///
/// Values are stored as given. Cost: O(1). Deterministic.
public struct GeodeLocksmithContrast: Sendable, Equatable {
    /// The edit from the target (one of ``GeodeLocksmithPuzzle/moves(in:)``).
    public let move: GeodeLocksmithEdit
    /// ``GeodeLocksmithGeode/physicalJudge(_:_:)`` of the edited state: `missing` or `excess`.
    public let reason: GeodeLocksmithJudgement

    /// A contrast of the given values (not checked). Exact; cost O(1).
    public init(move: GeodeLocksmithEdit, reason: GeodeLocksmithJudgement) {
        self.move = move
        self.reason = reason
    }
}

/// The proof that a state opens the lock, reached from a start in the fewest edits.
///
/// Values are stored as given; ``GeodeLocksmithReplay/verify(_:witness:)`` checks one against a level.
/// Cost: O(1) per stored member. Deterministic.
public struct GeodeLocksmithWitness: Sendable, Equatable {
    /// The solving state nearest the start in edits (ties: fewer changed entries, then the first in odometer order).
    public let target: GeodeLocksmithState
    /// The ±1 edits from the start to the target: the normal's, then the offset's, then each free ring inside out.
    public let moves: [GeodeLocksmithEdit]
    /// The search variables in which the target differs from the start, 0 … 5.
    public let changedEntries: Int
    /// The solving states over the free coordinates, 1 … 9,072.
    public let solutionCount: Int
    /// The visited search nodes, 1 … the budget (at most 10,885 for a valid level).
    public let work: Int
    /// The first edit from the target whose state does not solve, with its judgement; nil when none.
    public let contrast: GeodeLocksmithContrast?
    /// The refutation certificate of the whole space; nil past ``GeodeLocksmithSolver/certificateLimit`` entries.
    public let certificate: ProductRefutation?
    /// True when the level is marked `certifiedImpossible` although this witness solves it.
    public let contradictsFlag: Bool

    /// A witness of the given values (not checked; tests build tampered copies). Exact; cost O(moves).
    public init(target: GeodeLocksmithState, moves: [GeodeLocksmithEdit], changedEntries: Int, solutionCount: Int,
                work: Int, contrast: GeodeLocksmithContrast?, certificate: ProductRefutation?,
                contradictsFlag: Bool) {
        self.target = target
        self.moves = moves
        self.changedEntries = changedEntries
        self.solutionCount = solutionCount
        self.work = work
        self.contrast = contrast
        self.certificate = certificate
        self.contradictsFlag = contradictsFlag
    }

    /// The number of edits, 0 … 18 (the ring-and-line distance from the start). Cost: O(1).
    public var moveCount: Int { moves.count }

    /// True when exactly one state of the free coordinates solves (`solutionCount` == 1). Cost: O(1).
    public var isUnique: Bool { solutionCount == 1 }
}

/// What a solve found.
///
/// A level loaded through the checked loader never starts solved, so `trivial` comes only from another start.
/// Deterministic; cost O(1) per stored member.
public enum GeodeLocksmithSolverResult: Sendable, Equatable {
    /// The start does not solve; the witness reaches the solving state nearest in edits.
    case solved(GeodeLocksmithWitness)
    /// The start already solves (only from a start other than the level's); the witness has no edits.
    case trivial(GeodeLocksmithWitness)
    /// No state solves; `work` is the visited node count and `certificate` the refutation.
    case unsolvable(work: Int, certificate: ProductRefutation?)
    /// No verdict: the budget ran out first (`work` the nodes visited), or a never-expected failure of the shared
    /// step or of the physical re-judgement (cannot-fire rows 1 and 6; `work` 0 when the shared step answered nothing).
    case undecided(work: Int)
}

/// The exact, budgeted solver of Geode Locksmith levels. Every member is a pure function of its arguments.
///
/// No clock, no random source, no stored state; the search is the shared rings-and-lines step of
/// VisualCoreSimulation.
public enum GeodeLocksmithSolver {
    /// The default work budget: 20,000 visited search nodes. A valid level visits at most 10,885 (three free rings:
    /// 1 + 6 + 6 · 7 + 6 · 7 · 6 + … + 6 · 7 · 6³; clarify Q15), so the default always decides.
    public static let defaultBudget: Int = 20_000
    /// The largest accepted work budget: 100,000,000 visited search nodes (the level's own edit budget is
    /// ``GeodeLocksmithLevel/maxBudget``, a different quantity).
    public static let maxBudget: Int = 100_000_000
    /// The most certificate entries kept: 65,536 (a valid level needs at most 6 · 7 · 6³ = 9,072).
    public static let certificateLimit: Int = 65_536

    /// Solves `level` from `start` (default: the level's `startState`) within `budget` visited search nodes.
    /// - Throws: ``GeodeLocksmithSolverError/budget(_:)`` then ``GeodeLocksmithSolverError/start(_:)``, before any
    ///   node. - Complexity: at most 10,885 nodes for a valid level, each one `firstViolation` (at most 36 · 36
    ///   cell tests), plus at most 10 judgements for the contrast. Deterministic on every platform.
    /// - Returns: `solved` or `trivial` with the witness, `unsolvable` with the work and the certificate, or
    ///   `undecided` when the budget ran out first.
    public static func solve(_ level: GeodeLocksmithLevel, start: GeodeLocksmithState? = nil,
                             budget: Int = defaultBudget) throws(GeodeLocksmithSolverError)
        -> GeodeLocksmithSolverResult {
        try searched(level, start: start, budget: budget).result
    }
}

// The internal steps of the solver (research S2, S4, S5, S6); tests reach them through `@testable import`.
extension GeodeLocksmithSolver {
    /// ``solve(_:start:budget:)`` together with the search sizes and the shared step's raw outcome (nil when the
    /// shared step answered nil or refused). Range, refusals and cost as ``solve(_:start:budget:)``. Deterministic.
    static func searched(_ level: GeodeLocksmithLevel, start: GeodeLocksmithState?, budget: Int)
        throws(GeodeLocksmithSolverError)
        -> (result: GeodeLocksmithSolverResult, sizes: [Int], outcome: CheapestDialOutcome?) {
        guard budget >= 1 && budget <= maxBudget else { throw .budget(budget) }
        let origin: GeodeLocksmithState = start ?? level.startState
        guard GeodeLocksmithPuzzle(level: level).isBoard(origin) else { throw .start("board") }

        let sizes: [Int] = GeodeLocksmithGeode.domainSizes(level)
        let starts: [Int] = startValues(level, origin)
        let found: CheapestDialOutcome?
        do {
            found = try CheapestDialSearch.run(
                sizes: sizes, start: starts, wraps: wraps(level), budget: budget, keepLimit: certificateLimit,
                violated: { (prefix: [Int]) -> Int? in GeodeLocksmithGeode.firstViolation(level, prefix: prefix) })
        } catch {
            // Sizes are 6, 2R + 1 and 6, at most 5 variables, `wraps` has one entry per size, the keep limit is in
            // range and the vector read from a board lies inside every domain, so only a budget the shared search
            // refuses is expected here; any other refusal gives no verdict, never a trap (cannot-fire row 1).
            switch error {
            case .budget: throw .budget(budget)
            default: return (.undecided(work: 0), sizes, nil)
            }
        }
        // Lengths agree and every start value lies inside its domain on a board, so the shared step answers; a nil
        // (never expected; cannot-fire row 1) gives no verdict.
        guard let outcome = found else { return (.undecided(work: 0), sizes, nil) }
        let work: Int = outcome.search.work
        if !outcome.search.finished { return (.undecided(work: work), sizes, outcome) }
        guard let best = outcome.best else {
            return (.unsolvable(work: work, certificate: outcome.search.refutation), sizes, outcome)
        }
        // The kept vector is re-judged physically (not work); a mismatch or a missing step list (never expected;
        // cannot-fire row 6) gives no verdict, never a wrong witness.
        guard let target = GeodeLocksmithGeode.state(level, values: best),
              GeodeLocksmithGeode.physicalJudge(level, target) == .solved,
              let steps = outcome.steps else {
            return (.undecided(work: work), sizes, outcome)
        }
        var moves: [GeodeLocksmithEdit] = []
        moves.reserveCapacity(steps.count)
        for step in steps {
            // The shared steps are ±1 on a variable index; a step outside them (never expected; cannot-fire row 8)
            // gives no verdict.
            guard let edit = move(level, index: step.index, step: step.delta) else {
                return (.undecided(work: work), sizes, outcome)
            }
            moves.append(edit)
        }
        let witness: GeodeLocksmithWitness = GeodeLocksmithWitness(
            target: target, moves: moves, changedEntries: outcome.bestChanged,
            solutionCount: outcome.search.solutionCount, work: work, contrast: contrast(level, target: target),
            certificate: outcome.search.refutation, contradictsFlag: level.certifiedImpossible)
        return (outcome.bestCost == 0 ? .trivial(witness) : .solved(witness), sizes, outcome)
    }

    /// The search vector of `state`: [normal, offset + R, then the turn of each free ring inside out]; 2 … 5 entries,
    /// each inside its domain on a board (a turn missing from a short state reads 0; never on a board). Cost
    /// O(R · locked). Deterministic.
    static func startValues(_ level: GeodeLocksmithLevel, _ state: GeodeLocksmithState) -> [Int] {
        var result: [Int] = [state.cutNormal, state.cutOffset + level.rings]
        for ring in level.freeRings {
            result.append(ring >= 0 && ring < state.turns.count ? state.turns[ring] : 0)
        }
        return result
    }

    /// Per variable, whether it wraps: true for the normal and every free ring, false for the offset line; one entry
    /// per entry of ``GeodeLocksmithGeode/domainSizes(_:)``. Cost O(R · locked). Deterministic.
    static func wraps(_ level: GeodeLocksmithLevel) -> [Bool] {
        var result: [Bool] = [true, false]
        for _ in level.freeRings { result.append(true) }
        return result
    }

    /// The puzzle edit of a shared step on variable `index` by `step`: 0 the normal, 1 the offset, 2 + i free ring i;
    /// nil for an index outside the variables or a step other than ±1. Cost O(R · locked). Deterministic.
    static func move(_ level: GeodeLocksmithLevel, index: Int, step: Int) -> GeodeLocksmithEdit? {
        guard step == 1 || step == -1 else { return nil }
        let free: [Int] = level.freeRings
        switch index {
        case 0: return .turnCut(step: step)
        case 1: return .shiftCut(step: step)
        default:
            guard index >= 2, index - 2 < free.count else { return nil }
            return .turnRing(ring: free[index - 2], step: step)
        }
    }

    /// The edit count from `from` to `to`: the shared ring-and-line cost rows of from's vector summed at to's vector;
    /// nil unless both are boards. Equals the breadth-first distance. Cost O(R · locked + Σ sizes). Deterministic.
    static func editDistance(_ level: GeodeLocksmithLevel, from: GeodeLocksmithState,
                             to: GeodeLocksmithState) -> Int? {
        let puzzle: GeodeLocksmithPuzzle = GeodeLocksmithPuzzle(level: level)
        guard puzzle.isBoard(from), puzzle.isBoard(to) else { return nil }
        let sizes: [Int] = GeodeLocksmithGeode.domainSizes(level)
        guard let rows = RingTurns.costRows(from: startValues(level, from), sizes: sizes, wraps: wraps(level)) else {
            return nil
        }
        let goal: [Int] = startValues(level, to)
        // Both vectors come from boards of one level, so they have one entry per row and every entry lies inside its
        // row (never expected otherwise; a mismatch gives nil, never a trap).
        guard goal.count == rows.count else { return nil }
        var total: Int = 0
        for entry in 0..<rows.count {
            guard goal[entry] >= 0, goal[entry] < rows[entry].count else { return nil }
            total += rows[entry][goal[entry]]
        }
        return total
    }

    /// The first edit from `target` (in ``GeodeLocksmithPuzzle/moves(in:)`` order) whose state does not solve, with
    /// its ``GeodeLocksmithGeode/physicalJudge(_:_:)``, through the shared `PuzzleContrast.first`; nil when every
    /// edit solves. At most 10 physical judgements; not counted as work. Deterministic.
    static func contrast(_ level: GeodeLocksmithLevel, target: GeodeLocksmithState) -> GeodeLocksmithContrast? {
        let found: (move: GeodeLocksmithEdit, reason: GeodeLocksmithJudgement)? = PuzzleContrast.first(
            GeodeLocksmithPuzzle(level: level), from: target,
            reason: { (state: GeodeLocksmithState) -> GeodeLocksmithJudgement? in
                let judgement: GeodeLocksmithJudgement = GeodeLocksmithGeode.physicalJudge(level, state)
                return judgement == .solved ? nil : judgement
            })
        guard let found else { return nil }
        return GeodeLocksmithContrast(move: found.move, reason: found.reason)
    }
}

// R03-G25-02 T-R03G2502-008 (FR-R03G2502-007; research S3): the board rule the solver checks before any search.
extension GeodeLocksmithPuzzle {
    /// Whether `state` is a board of this level: R turns 0 … 5, every locked ring at its stored turn, a normal
    /// 0 … 5 and an offset −R … R. Cost O(R + locked); never traps.
    ///
    /// Free rings may hold any turn; the start and every state reached by ``apply(_:to:)`` from it are boards. A
    /// locked index outside 0 ..< R gives false (fails closed, analyze A3; a loaded level never holds one). Exact;
    /// deterministic.
    public func isBoard(_ state: GeodeLocksmithState) -> Bool {
        let rings: Int = level.rings
        // The counts are checked first, so every `turns[ring]` below is read inside its array.
        guard state.turns.count == rings, level.turns.count == rings else { return false }
        for turn in state.turns where turn < 0 || turn >= GeodeLocksmithLevel.turnCount { return false }
        guard state.cutNormal >= 0, state.cutNormal < GeodeLocksmithLevel.normalCount else { return false }
        guard state.cutOffset >= -rings, state.cutOffset <= rings else { return false }
        for ring in level.locked {
            guard ring >= 0, ring < rings, state.turns[ring] == level.turns[ring] else { return false }
        }
        return true
    }
}
