// SnowflakeFoundrySolver — feature R03-G24-02 T-R03G2402-008 (agent B) (FR-R03G2402-001 … 008, 011;
// SC-R03G2402-001 … 003, 005, 008; research S1 … S6, S9; contract
// specs/r03-g24-02-deterministic-solver-proof-and-repl/contracts/solver.md).
// The exact, budgeted solver of a Snowflake Foundry level: the solving rule of fewest dial edits from a start, the
// edits that reach it, the count of solving rules of the free dials, a refutation certificate of the whole space and
// one contrasting edit with the physical judgement it earns. It writes no search of its own: the committed, game-free
// unit-cost `CheapestDialSearch.run(sizes:start:budget:keepLimit:violated:)` carries it, one variable per free dial
// (three values each), with `SnowflakeFoundryMould.firstViolation` passed straight through as the game's constraints.
// No VisualCore change.
//
// Validation order (research S3, S5): budget (1 … 100,000,000), then start (default the level's `startRule`), which
// must be a board of the level (`SnowflakeFoundryPuzzle.isBoard`, "board"); the first refusal throws
// `SnowflakeFoundrySolverError` (reason code "r3-g24.solver") before any node.
// Integers only; no clock, no random source.
import VisualCoreMath
import VisualCoreSimulation

/// A refused solve request; nothing was computed.
///
/// Every case carries the stable reason code ``reasonCode``. Cost: O(1). Deterministic.
public enum SnowflakeFoundrySolverError: Error, ReasonCodedError, Sendable, Equatable {
    /// The work budget is outside 1 … ``SnowflakeFoundrySolver/maxBudget``; carries the value found.
    case budget(Int)
    /// The start rule is refused: "board" when it is not a board of the level (``SnowflakeFoundryPuzzle/isBoard(_:)``).
    case start(String)

    /// The stable reason code of every solver refusal: "r3-g24.solver". Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g24.solver" }
}

/// A single dial edit from a witness target after which the target form is no longer grown, with its judgement.
///
/// Values are stored as given. Cost: O(1). Deterministic.
public struct SnowflakeFoundryContrast: Sendable, Equatable {
    /// The edit from the target: one of ``SnowflakeFoundryPuzzle/moves(in:)`` (a free dial set to another value
    /// 0 … 2).
    public let move: SnowflakeFoundryEdit
    /// ``SnowflakeFoundryMould/physicalJudge(_:_:)`` of the edited rule: `missing` or `excess`, never `solved`.
    public let reason: SnowflakeFoundryJudgement

    /// A contrast of the given values (not checked). Exact; cost O(1); deterministic.
    public init(move: SnowflakeFoundryEdit, reason: SnowflakeFoundryJudgement) {
        self.move = move
        self.reason = reason
    }
}

/// The proof that the target form is grown from a start: the target, the edits that reach it and what the whole
/// search found on the way.
///
/// Values are stored as given; ``SnowflakeFoundryReplay/verify(_:witness:)`` checks one against a level.
/// Cost: O(1) per stored member. Deterministic.
public struct SnowflakeFoundryWitness: Sendable, Equatable {
    /// The solving rule of fewest edits from the start (six dials, each 0 … 2; locked dials at their stored values).
    public let target: SnowflakeFoundryRule
    /// The edits from the start to the target, one per changed free dial in ascending dial order; 0 … 6 entries.
    public let moves: [SnowflakeFoundryEdit]
    /// The free dials in which the target differs from the start, 0 … 6.
    public let changedEntries: Int
    /// The solving rules of the free dials in the whole space, 1 … 729.
    public let solutionCount: Int
    /// The visited search nodes, 1 … the budget (at most 1,093 for a valid level of six free dials).
    public let work: Int
    /// The first edit from the target whose rule does not solve, with its judgement; nil when every edit solves.
    public let contrast: SnowflakeFoundryContrast?
    /// The refutation certificate of the whole space; nil past ``SnowflakeFoundrySolver/certificateLimit`` entries.
    public let certificate: ProductRefutation?
    /// True when the level is marked `certifiedImpossible` although this witness solves it.
    public let contradictsFlag: Bool

    /// A witness of the given values (not checked). Exact; cost O(moves); deterministic.
    public init(target: SnowflakeFoundryRule, moves: [SnowflakeFoundryEdit], changedEntries: Int, solutionCount: Int,
                work: Int, contrast: SnowflakeFoundryContrast?, certificate: ProductRefutation?,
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

    /// The number of edits, 0 … 6 (`moves.count`). Cost: O(1). Deterministic.
    public var moveCount: Int { moves.count }

    /// True exactly when one rule of the free dials solves (`solutionCount` == 1). Cost: O(1). Deterministic.
    public var isUnique: Bool { solutionCount == 1 }
}

/// What a solve found.
///
/// Cost: O(1) per stored member. Deterministic.
public enum SnowflakeFoundrySolverResult: Sendable, Equatable {
    /// The start does not solve; the witness reaches the solving rule of fewest edits (1 … 6 edits).
    case solved(SnowflakeFoundryWitness)
    /// The start already solves; the witness targets the start with no edits.
    case trivial(SnowflakeFoundryWitness)
    /// No rule of the free dials solves; `work` is the visited node count (1 … the budget) and `certificate` the
    /// refutation of the whole space (nil past ``SnowflakeFoundrySolver/certificateLimit`` entries).
    case unsolvable(work: Int, certificate: ProductRefutation?)
    /// No verdict: the budget ran out first (`work` the nodes visited), or a never-expected failure of the shared
    /// step or the mapping back to edits (`work` 0 when the shared step gave no outcome).
    case undecided(work: Int)
}

/// The exact, budgeted solver of Snowflake Foundry levels over the shared unit-cost `CheapestDialSearch`.
///
/// Every member is a pure function of its arguments: no clock, no random source, no stored state.
public enum SnowflakeFoundrySolver {
    /// The default work budget: 2,000 visited search nodes, above the node bound 1,093 (1 + 3 + … + 3^6) of a level
    /// with six free dials, so every valid level is decided.
    public static let defaultBudget: Int = 2_000
    /// The largest accepted work budget: 100,000,000 visited search nodes.
    public static let maxBudget: Int = 100_000_000
    /// The most certificate entries kept: 65,536 (a level has at most 729 solutions and dead ends together).
    public static let certificateLimit: Int = 65_536

    /// Solves `level` from `start` (default: the level's `startRule`) within `budget` visited search nodes.
    ///
    /// Returns `solved` with the solving rule of fewest edits, `trivial` when the start solves, `unsolvable` when no
    /// rule of the free dials solves, or `undecided` when the budget ran out first (``SnowflakeFoundrySolverResult``).
    /// Cost: at most `budget` visited nodes, each one prefix judgement (at most 1,093 nodes on a valid level), plus
    /// at most 12 physical judgements for the contrast. Deterministic.
    ///
    /// - Throws: ``SnowflakeFoundrySolverError/budget(_:)`` for a budget outside 1 … ``maxBudget``, then
    ///   ``SnowflakeFoundrySolverError/start(_:)`` ("board") for a start that is not a board; both before any node.
    public static func solve(_ level: SnowflakeFoundryLevel, start: SnowflakeFoundryRule? = nil,
                             budget: Int = defaultBudget) throws(SnowflakeFoundrySolverError)
        -> SnowflakeFoundrySolverResult {
        try searched(level, start: start, budget: budget).result
    }
}

extension SnowflakeFoundrySolver {
    /// ``solve(_:start:budget:)`` together with the search's domain sizes (``SnowflakeFoundryMould/domainSizes(_:)``,
    /// three per free dial) and the shared step's raw outcome (nil when the shared step answered nil or refused).
    ///
    /// Range, refusals and cost as ``solve(_:start:budget:)``. Deterministic.
    static func searched(_ level: SnowflakeFoundryLevel, start: SnowflakeFoundryRule?, budget: Int)
        throws(SnowflakeFoundrySolverError)
        -> (result: SnowflakeFoundrySolverResult, sizes: [Int], outcome: CheapestDialOutcome?) {
        guard budget >= 1 && budget <= maxBudget else { throw .budget(budget) }
        let origin: SnowflakeFoundryRule = start ?? level.startRule
        guard SnowflakeFoundryPuzzle(level: level).isBoard(origin) else { throw .start("board") }

        let sizes: [Int] = SnowflakeFoundryMould.domainSizes(level)
        let starts: [Int] = startValues(level, origin)
        let found: CheapestDialOutcome?
        do {
            found = try CheapestDialSearch.run(
                sizes: sizes, start: starts, budget: budget, keepLimit: certificateLimit,
                violated: { (prefix: [Int]) -> Int? in SnowflakeFoundryMould.firstViolation(level, prefix: prefix) })
        } catch {
            // Sizes are 3, at most 6 variables, and budget and keep limit are in range, so only a budget the shared
            // search refuses is expected here; any other refusal gives no verdict (never a trap).
            switch error {
            case .budget: throw .budget(budget)
            default: return (.undecided(work: 0), sizes, nil)
            }
        }
        // Lengths agree and every start value lies inside its domain on a board, so the shared step answers; a nil
        // (never expected) gives no verdict.
        guard let outcome = found else { return (.undecided(work: 0), sizes, nil) }
        let work: Int = outcome.search.work
        if !outcome.search.finished { return (.undecided(work: work), sizes, outcome) }
        guard let best = outcome.best else {
            return (.unsolvable(work: work, certificate: outcome.search.refutation), sizes, outcome)
        }
        // The kept vector is re-judged physically (not work); a mismatch (never expected) gives no verdict.
        guard let target = SnowflakeFoundryMould.rule(level, values: best),
              SnowflakeFoundryMould.physicalJudge(level, target) == .solved,
              let steps = outcome.steps else {
            return (.undecided(work: work), sizes, outcome)
        }
        var moves: [SnowflakeFoundryEdit] = []
        moves.reserveCapacity(steps.count)
        for step in steps {
            guard step.index >= 0, step.index < starts.count,
                  let edit = move(level, index: step.index, value: starts[step.index] + step.delta) else {
                return (.undecided(work: work), sizes, outcome)
            }
            moves.append(edit)
        }
        let witness: SnowflakeFoundryWitness = SnowflakeFoundryWitness(
            target: target, moves: moves, changedEntries: outcome.bestChanged,
            solutionCount: outcome.search.solutionCount, work: work, contrast: contrast(level, target: target),
            certificate: outcome.search.refutation, contradictsFlag: level.certifiedImpossible)
        return (outcome.bestCost == 0 ? .trivial(witness) : .solved(witness), sizes, outcome)
    }

    /// The start value of each search variable: `origin.dials[freeDials[i]]`, free dials ascending; 0 … 6 entries,
    /// each 0 … 2 on a board (an index outside the rule, never on a board, reads 0). Cost O(6 · locked).
    /// Deterministic.
    static func startValues(_ level: SnowflakeFoundryLevel, _ origin: SnowflakeFoundryRule) -> [Int] {
        let free: [Int] = level.freeDials
        var result: [Int] = []
        result.reserveCapacity(free.count)
        for dial in free {
            result.append(dial >= 0 && dial < origin.dials.count ? origin.dials[dial] : 0)
        }
        return result
    }

    /// The edit that sets search variable `index` to `value`: dial `freeDials[index]`; nil for an index outside
    /// 0 ..< F (F the free dial count). The value is not checked. Cost O(6 · locked). Deterministic.
    static func move(_ level: SnowflakeFoundryLevel, index: Int, value: Int) -> SnowflakeFoundryEdit? {
        let free: [Int] = level.freeDials
        guard index >= 0, index < free.count else { return nil }
        return SnowflakeFoundryEdit(dial: free[index], value: value)
    }

    /// The first edit from `target` (in ``SnowflakeFoundryPuzzle/moves(in:)`` order) whose rule does not solve, with
    /// its ``SnowflakeFoundryMould/physicalJudge(_:_:)``, through the shared `PuzzleContrast.first`; nil when every
    /// edit solves. At most 12 physical judgements; not counted as work. Deterministic.
    static func contrast(_ level: SnowflakeFoundryLevel, target: SnowflakeFoundryRule) -> SnowflakeFoundryContrast? {
        let found: (move: SnowflakeFoundryEdit, reason: SnowflakeFoundryJudgement)? = PuzzleContrast.first(
            SnowflakeFoundryPuzzle(level: level), from: target,
            reason: { (rule: SnowflakeFoundryRule) -> SnowflakeFoundryJudgement? in
                let judgement: SnowflakeFoundryJudgement = SnowflakeFoundryMould.physicalJudge(level, rule)
                return judgement == .solved ? nil : judgement
            })
        guard let found else { return nil }
        return SnowflakeFoundryContrast(move: found.move, reason: found.reason)
    }
}

// R03-G24-02 T-R03G2402-008 (FR-R03G2402-007; research S3): the board rule the solver checks before any search.
extension SnowflakeFoundryPuzzle {
    /// Whether `state` is a rule of this level's board: exactly ``SnowflakeFoundryLevel/dialCount`` (6) dials, every
    /// value 0 ..< ``SnowflakeFoundryLevel/dialValues`` (3), and every locked dial at its stored value (a locked dial
    /// outside 0 ..< 6 or not below the level's dial count gives false). Free dials may hold any value 0 … 2; the
    /// start and every rule reached by ``apply(_:to:)`` from it are boards. Exact; deterministic; never traps;
    /// cost O(6 + locked).
    public func isBoard(_ state: SnowflakeFoundryRule) -> Bool {
        let count: Int = SnowflakeFoundryLevel.dialCount
        guard state.dials.count == count else { return false }
        for value in state.dials where value < 0 || value >= SnowflakeFoundryLevel.dialValues { return false }
        for dial in level.locked {
            guard dial >= 0, dial < count, dial < level.dials.count,
                  state.dials[dial] == level.dials[dial] else { return false }
        }
        return true
    }
}
