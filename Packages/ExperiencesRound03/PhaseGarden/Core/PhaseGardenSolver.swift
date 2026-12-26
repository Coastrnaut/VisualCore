// PhaseGardenSolver — feature R03-G21-02 T-R03G2102-007 (agent B) (FR-R03G2102-001 … 008, 011;
// SC-R03G2102-001 … 003, 005, 008; research S3 … S7, S10; contract
// specs/r03-g21-02-deterministic-solver-proof-and-repl/contracts/solver.md).
// The exact, budgeted solver of a Phase Garden level: the gust loop of fewest edits from a start that syncs the garden,
// the edits that reach it, the count of syncing loops, a refutation certificate over the shared `ProductSearch` and one
// contrasting edit with the judgement it earns. It writes no search of its own: the shared, game-free unit-cost
// `CheapestDialSearch.run(sizes:start:budget:keepLimit:violated:)` (lifted into VisualCoreSimulation by this feature)
// carries it, with `PhaseGardenRun.firstViolation` passed straight through as the game's constraints.
//
// Validation order (research S4, S6): budget (1 … 100,000,000), then start (default the level's `startGusts`), which
// must be a board of the level (`PhaseGardenPuzzle.isBoard`, "board"); the first refusal throws `BloomSolverError`
// (reason code "r3-g21.solver") before any node.
//
// Search shape (research S3): one variable per free loop slot (`PhaseGardenRun.domainSizes`, n + 1 values each: 0 calm
// or k a gust on flower k − 1), free slots ascending; locked slots are not variables and `gusts(_:values:)` keeps their
// stored gusts. The start vector is the origin loop read at the free slots in order. Constraints (R03-G21-01): 0 the
// garden can no longer sync with its hold by the horizon, 1 a wilt on the fixed part of the run; sound on prefixes and
// exact on full vectors, so a solution is a loop whose physical run syncs (`certifiedImpossible` plays no part). No
// memo, no visited set and no run-state cache: every visited node costs one committed run, so the timeline runs equal
// the work. Bound: work ≤ Σ (n + 1)^k, k = 0 … F ≤ Σ 5^k, k = 0 … 8 = 488,281 nodes.
//
// Work and choice (research S5, S6): one visited node of `ProductSearch` (the root and every single assignment); when
// the search would visit node budget + 1 the result is `undecided(work:)` with the counted nodes. The unit-cost keeper
// prices each variable 0 at its start value and 1 otherwise, so the cost is the edit count; solutions arrive in
// odometer order, so ties keep the first vector. Each step (p, d) becomes `GustEdit(slot: freeSlots[p], value:
// start[p] + d)`, free slot ascending; edits commute, so the puzzle accepts each in turn and the edit count equals the
// cost. A best vector at cost 0 gives `trivial`; the whole search still runs, so the count, the work and the
// certificate are those of the whole space. The certificate is the search's refutation when it holds at most 65,536
// entries, else nil. The target is judged again: its loop must exist and `physicalJudge` be `synced`, else
// `undecided(work:)` rather than a witness the solver cannot back. Contrast (research S7): the shared
// `PuzzleContrast.first` over `PhaseGardenPuzzle.moves(in: target)` with the physical judgement when it is not
// `synced`; an edit that still syncs is skipped, so the contrast is not always the first listed edit, and nil when
// every edit still syncs; not counted as work. `contradictsFlag` is the level's `certifiedImpossible` on a solved or
// trivial result. A nil from the shared step (never for a board) and a refusal of the shared search other than its
// budget refusal give `undecided(work: 0)`. Never traps; integers only; no clock, no random source.
import VisualCoreMath
import VisualCoreSimulation

/// A refused solve request; nothing was computed.
///
/// Cost: O(1). Deterministic.
public enum BloomSolverError: Error, ReasonCodedError, Sendable, Equatable {
    /// The work budget is outside 1 … ``PhaseGardenSolver/maxBudget`` (the value found).
    case budget(Int)
    /// The start loop is refused: "board" when it is not a board of the level (``PhaseGardenPuzzle/isBoard(_:)``: not
    /// `loop` values, a value outside 0 … n, or a locked slot's stored gust changed).
    case start(String)

    /// The stable reason code of every solver refusal: "r3-g21.solver". Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g21.solver" }
}

/// A single edit from a witness target after which the garden no longer syncs, and the judgement it earns.
///
/// Cost: O(1) per stored member. Deterministic.
public struct BloomContrast: Sendable, Equatable {
    /// The edit from the target (one of ``PhaseGardenPuzzle/moves(in:)``, accepted by
    /// ``PhaseGardenPuzzle/apply(_:to:)``): one free slot set to another value.
    public let move: GustEdit
    /// ``PhaseGardenRun/physicalJudge(_:_:)`` of the edited loop: `wilted(tick:flower:)` or `unsynced`; never `synced`
    /// or `impossible`.
    public let reason: BloomJudgement

    /// A contrast of the given values (not checked). Exact; cost O(1).
    public init(move: GustEdit, reason: BloomJudgement) {
        self.move = move
        self.reason = reason
    }
}

/// The proof that the garden syncs from a start: the loop of fewest edits, the edits that reach it, what the search
/// counted, a contrasting wrong edit and the certificate of the whole space.
///
/// Cost: O(1) per stored member. Deterministic.
public struct BloomWitness: Sendable, Equatable {
    /// The syncing loop of fewest edits from the start (the first value vector in odometer order on a tie); a board of
    /// the level whose ``PhaseGardenRun/physicalJudge(_:_:)`` is `synced`.
    public let target: GustLoop
    /// The edits from the start to the target, free slot ascending, each setting one free slot to its target value.
    /// Every edit is accepted by ``PhaseGardenPuzzle/apply(_:to:)`` in turn. Empty exactly for a trivial result.
    public let moves: [GustEdit]
    /// The number of free slots in which the target differs from the start, 0 … 8; equals ``moveCount``.
    public let changedEntries: Int
    /// The number of syncing loops of the free slots in the whole space, 1 … 5⁸ = 390,625.
    public let solutionCount: Int
    /// The visited search nodes (the root and every single assignment), 1 … the budget (at most 488,281).
    public let work: Int
    /// The first edit from the target (``PhaseGardenPuzzle/moves(in:)`` order) whose loop does not sync the garden,
    /// with ``PhaseGardenRun/physicalJudge(_:_:)``'s judgement; nil when every edit from the target still syncs (no
    /// contrast).
    public let contrast: BloomContrast?
    /// The refutation certificate of the whole space (dead ends and solutions in odometer order, domain sizes
    /// ``PhaseGardenRun/domainSizes(_:)``); nil when it would hold more than ``PhaseGardenSolver/certificateLimit``
    /// entries.
    public let certificate: ProductRefutation?
    /// True when the level is marked `certifiedImpossible` although this witness syncs the garden (R03-G21-03 refuses
    /// such a level).
    public let contradictsFlag: Bool

    /// A witness of the given values (not checked; ``PhaseGardenSolver/solve(_:start:budget:)`` produces checked
    /// ones). Exact; cost O(moves).
    public init(target: GustLoop, moves: [GustEdit], changedEntries: Int, solutionCount: Int, work: Int,
                contrast: BloomContrast?, certificate: ProductRefutation?, contradictsFlag: Bool) {
        self.target = target
        self.moves = moves
        self.changedEntries = changedEntries
        self.solutionCount = solutionCount
        self.work = work
        self.contrast = contrast
        self.certificate = certificate
        self.contradictsFlag = contradictsFlag
    }

    /// The number of edits: the fewest from the start to any syncing loop, 0 … 8. Cost: O(1). Deterministic.
    public var moveCount: Int { moves.count }

    /// True when exactly one loop syncs the garden (`solutionCount` == 1). Cost: O(1). Deterministic.
    public var isUnique: Bool { solutionCount == 1 }
}

/// What a solve found. Deterministic: the same level, start and budget always give the same result.
///
/// Cost: O(1) per stored member.
public enum BloomSolverResult: Sendable, Equatable {
    /// The start does not sync; the witness reaches the syncing loop of fewest edits.
    case solved(BloomWitness)
    /// The start already syncs; the witness targets the start with no edits and 0 changed entries.
    case trivial(BloomWitness)
    /// The whole search found no syncing loop; `work` is the visited node count and `certificate` the refutation (nil
    /// past ``PhaseGardenSolver/certificateLimit`` entries).
    case unsolvable(work: Int, certificate: ProductRefutation?)
    /// No verdict: the search would visit more nodes than the budget (`work` is the counted nodes, the budget), the
    /// shared search refused for a reason other than its budget or its variables were malformed (`work` 0), or, never
    /// expected, the physical judgement did not pass the target the search chose (`work` is the work spent).
    case undecided(work: Int)
}

/// The exact, budgeted solver of Phase Garden levels (see the file header for the rules).
///
/// Every member is a pure function of its arguments: deterministic on every platform, integer arithmetic only.
public enum PhaseGardenSolver {
    /// The default work budget: 500,000 visited search nodes, the smallest round figure at or above the whole tree of
    /// the largest valid level, Σ 5^k for k = 0 … 8 = 488,281 nodes (8 free slots of 5 values,
    /// ``PhaseGardenLevel/maxLoop`` and ``PhaseGardenLevel/maxFlowers`` + 1), so no valid level is `undecided` at it.
    public static let defaultBudget: Int = 500_000
    /// The largest accepted work budget: 100,000,000 visited search nodes.
    public static let maxBudget: Int = 100_000_000
    /// The most certificate entries (dead ends plus solutions) kept: 65,536.
    public static let certificateLimit: Int = 65_536

    /// Solves `level` from `start` (default: the level's `startGusts`) within `budget` visited search nodes.
    ///
    /// Range: `budget` 1 … ``maxBudget``; `start` a board of the level (``PhaseGardenPuzzle/isBoard(_:)``).
    /// Deterministic and identical on every platform (integer run, fixed search order). Cost: at most `budget` nodes
    /// (at most 488,281 for a valid level), each one committed run (at most 120 ticks of 4 growth steps, 4 blooms and
    /// 12 pushes), plus one physical judgement of the target and at most 32 judgements for the contrast; the
    /// certificate holds at most 65,536 entries; memory one prefix of at most 8 values.
    /// - Throws: ``BloomSolverError/budget(_:)`` for a budget out of range, then ``BloomSolverError/start(_:)``
    ///   ("board") for a start loop that is not a board of the level.
    public static func solve(_ level: PhaseGardenLevel, start: GustLoop? = nil,
                             budget: Int = defaultBudget) throws(BloomSolverError) -> BloomSolverResult {
        try searched(level, start: start, budget: budget).result
    }
}

// MARK: - The search (research S10: the sizes and the raw outcome are observed by the tests through `@testable import`)

extension PhaseGardenSolver {
    /// ``solve(_:start:budget:)`` together with the search's domain sizes (``PhaseGardenRun/domainSizes(_:)``, one per
    /// free slot) and the shared step's raw outcome (nil when the shared step answered nil or refused).
    ///
    /// Range, refusals and cost as ``solve(_:start:budget:)``. Deterministic.
    static func searched(_ level: PhaseGardenLevel, start: GustLoop?, budget: Int)
        throws(BloomSolverError) -> (result: BloomSolverResult, sizes: [Int], outcome: CheapestDialOutcome?) {
        guard budget >= 1 && budget <= maxBudget else { throw .budget(budget) }
        let origin: GustLoop = start ?? level.startGusts
        guard PhaseGardenPuzzle(level: level).isBoard(origin) else { throw .start("board") }

        let free: [Int] = level.freeSlots
        let sizes: [Int] = PhaseGardenRun.domainSizes(level)
        let starts: [Int] = startValues(level, origin)
        let found: CheapestDialOutcome?
        do {
            found = try CheapestDialSearch.run(
                sizes: sizes, start: starts, budget: budget, keepLimit: certificateLimit,
                violated: { (prefix: [Int]) -> Int? in PhaseGardenRun.firstViolation(level, prefix: prefix) })
        } catch {
            // Sizes are n + 1 ≥ 3, at most 8 variables, and budget and keep limit are in range, so only a budget the
            // shared search refuses is expected here; any other refusal gives no verdict (never a trap).
            switch error {
            case .budget: throw .budget(budget)
            default: return (.undecided(work: 0), sizes, nil)
            }
        }
        // Lengths agree and every start value is 0 … n on a board, so the shared step answers; a nil (never expected)
        // gives no verdict.
        guard let outcome = found else { return (.undecided(work: 0), sizes, nil) }
        let work: Int = outcome.search.work
        if !outcome.search.finished { return (.undecided(work: work), sizes, outcome) }
        guard let best = outcome.best else {
            return (.unsolvable(work: work, certificate: outcome.search.refutation), sizes, outcome)
        }
        guard let target = PhaseGardenRun.gusts(level, values: best),
              case .synced = PhaseGardenRun.physicalJudge(level, target),
              let steps = outcome.steps else {
            return (.undecided(work: work), sizes, outcome)
        }
        var moves: [GustEdit] = []
        moves.reserveCapacity(steps.count)
        for step in steps {
            // Steps name variables, one per free slot; anything else (never expected) gives no verdict rather than a
            // witness the solver cannot back.
            guard step.index >= 0, step.index < free.count, step.index < starts.count else {
                return (.undecided(work: work), sizes, outcome)
            }
            moves.append(GustEdit(slot: free[step.index], value: starts[step.index] + step.delta))
        }
        let witness: BloomWitness = BloomWitness(
            target: target, moves: moves, changedEntries: outcome.bestChanged,
            solutionCount: outcome.search.solutionCount, work: work, contrast: contrast(level, target: target),
            certificate: outcome.search.refutation, contradictsFlag: level.certifiedImpossible)
        return (outcome.bestCost == 0 ? .trivial(witness) : .solved(witness), sizes, outcome)
    }

    // MARK: - Witness parts

    /// The start value of each search variable: `origin.values[freeSlots[p]]`, p ascending (free slots in order).
    ///
    /// Range: `origin` a board of the level (a free slot outside the loop, never on a board, reads 0 rather than
    /// trapping). Deterministic. Cost: O(loop · locked) for the free slots, then O(F).
    static func startValues(_ level: PhaseGardenLevel, _ origin: GustLoop) -> [Int] {
        let free: [Int] = level.freeSlots
        var result: [Int] = []
        result.reserveCapacity(free.count)
        for slot in free {
            result.append(slot >= 0 && slot < origin.values.count ? origin.values[slot] : 0)
        }
        return result
    }

    /// The first edit of ``PhaseGardenPuzzle/moves(in:)`` that ``PhaseGardenPuzzle/apply(_:to:)`` accepts from
    /// `target` and whose loop does not sync the garden, with ``PhaseGardenRun/physicalJudge(_:_:)``'s judgement
    /// (`PuzzleContrast.first`, research S7); nil when every edit still syncs. An edit that still syncs is skipped, so
    /// this is not always the first listed edit.
    ///
    /// Range: `target` a board of the level. Deterministic. Cost: at most 32 judgements; not counted as work.
    static func contrast(_ level: PhaseGardenLevel, target: GustLoop) -> BloomContrast? {
        let found: (move: GustEdit, reason: BloomJudgement)? = PuzzleContrast.first(
            PhaseGardenPuzzle(level: level), from: target,
            reason: { (loop: GustLoop) -> BloomJudgement? in
                let judgement: BloomJudgement = PhaseGardenRun.physicalJudge(level, loop)
                if case .synced = judgement { return nil }
                return judgement
            })
        guard let found else { return nil }
        return BloomContrast(move: found.move, reason: found.reason)
    }
}

// R03-G21-02 T-R03G2102-007 (FR-R03G2102-007; research S4): the board rule the solver checks before any search.
extension PhaseGardenPuzzle {
    /// Whether `state` is a gust loop of this level's board: exactly `loop` values, each 0 … n (0 calm or k a gust on
    /// flower k − 1), and every locked slot equal to its stored gust. The start and every loop reached by
    /// ``apply(_:to:)`` from it are boards; free slots may hold any value 0 … n. Exact; deterministic; cost
    /// O(loop + locked).
    public func isBoard(_ state: GustLoop) -> Bool {
        let values: [Int] = state.values
        guard values.count == level.loop else { return false }
        let flowers: Int = level.flowerCount
        for value in values where value < 0 || value > flowers { return false }
        for slot in level.locked {
            guard slot >= 0, slot < level.loop, slot < level.gusts.count,
                  values[slot] == level.gusts[slot] else { return false }
        }
        return true
    }
}
