// AuroraGeodeSolver — feature R03-G23-02 T-R03G2302-007 (agent B) (FR-R03G2302-001 … 008, 011; SC-R03G2302-001 …
// 003, 005, 008; research S1 … S6, S10; contract specs/r03-g23-02-deterministic-solver-proof-and-repl/contracts/
// solver.md). The exact, budgeted solver of an Aurora Geode level: the count of solving settings with a refutation
// certificate over the shared `ProductSearch`, the shortest edit list from a start to a solving setting over the
// shared, game-free `PuzzleShortestPath.search` on the public `AuroraGeodePuzzle`, and one contrasting edit from the
// target with the judgement it earns through the shared `PuzzleContrast`. No step is reimplemented here (research S1:
// about 40 lines of typed glue, no VisualCore change), modelled on Wavefront Weaver's solver (R03-G18-02).
//
// Validation order: budget (1 … 100,000,000), then start (default the level's `startSetting`), which must be a board
// of the level (`AuroraGeodePuzzle.isBoard`, "board"); the first refusal throws `AuroraGeodeSolverError` (reason code
// "r3-g23.solver") before any work.
//
// Enumeration (research S2): `ProductSearch.run` over `AuroraGeodeCrystal.domainSizes(level)` (per free source in
// order: its aim, domain 8, then its interior point index, domain the interior count) with
// `AuroraGeodeCrystal.firstViolation(level, prefix:)` at every prefix, the root included: constraint 0 two decided
// sources share a point, 1 a target band is dark (full prefixes only), 2 a decided source sends a stray band. It is
// sound on prefixes and exact on full vectors: a solution is a collision-free setting the crystal solves physically
// (`certifiedImpossible` plays no part), each counted once. It reads no start value. The certificate is the search's
// refutation when it holds at most 65,536 entries, else nil.
//
// Breadth-first step (research S3): `PuzzleShortestPath.search` over `AuroraGeodePuzzle(level:)` with the goal
// `isSolved` (`physicalJudge == solved`, not the play's commit, which a flagged level never passes). The start is
// tested first; the edit list found is the lexicographically first shortest one (by index in each setting's
// `AuroraGeodePuzzle.moves(in:)` list).
//
// Work and budget (research S5): work is the `ProductSearch` nodes (the root and every single assignment) plus the
// settings the breadth-first step discovered (the start included); one budget bounds the sum. The enumeration gets
// the whole budget; the breadth-first step gets the rest (`budget − searchWork`); a rest below 1 gives
// `undecided(work: searchWork)` without calling the step.
//
// Result order: an unfinished enumeration gives `undecided(work:)` with its nodes; no solving setting gives
// `unsolvable(work:certificate:)`; then the breadth-first step: `found` with no edits → `trivial`, `found` → `solved`,
// `exhausted` → `stranded` (solving settings exist, none reachable; reachable = the discovered count), `unfinished` →
// `undecided(work: searchWork + explored)`. The target is judged again by `physicalJudge`; should it not solve, the
// solver answers `undecided` with the work spent rather than a witness it cannot back. Contrast (research S6):
// `PuzzleContrast.first(AuroraGeodePuzzle(level:), from: target)` with `physicalJudge`'s failing judgement (dark or
// stray); its at most 60 judgements are not counted as work. `contradictsFlag` is the level's `certifiedImpossible`
// on a solved or trivial result. A budget refusal of the enumeration throws `.budget(budget)`; any other refusal of
// it gives `undecided(work: 0)`; a refusal of the breadth-first step (only a budget below 1, which the rest check
// excludes) gives `undecided(work: searchWork)`. Never traps; integers only; no clock, no random source, no floating
// point, no global state.
import VisualCoreMath
import VisualCoreSimulation

/// A refused solve request; nothing was computed.
///
/// Range: the two cases below. Cost: O(1). Deterministic.
public enum AuroraGeodeSolverError: ReasonCodedError, Sendable, Equatable {
    /// The work budget is outside 1 … ``AuroraGeodeSolver/maxBudget`` (the value found); checked first.
    case budget(Int)
    /// The start setting is refused: "board" when it is not a board of the level
    /// (``AuroraGeodePuzzle/isBoard(_:)``: not one source per level source, an aim outside 0 … 7, a point outside the
    /// crystal's interior or shared with another source, or a locked source away from its stored point or aim).
    case start(String)

    /// The stable reason code of every solver refusal: "r3-g23.solver". Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g23.solver" }
}

/// A single edit from a witness target after which the crystal no longer lights the target aurora, and the judgement
/// it earns.
public struct AuroraGeodeContrast: Sendable, Equatable {
    /// The edit from the target (one of ``AuroraGeodePuzzle/moves(in:)``, accepted by
    /// ``AuroraGeodePuzzle/apply(_:to:)``): a free source turned to another aim or stepped to another interior point.
    public let move: AuroraGeodeEdit
    /// ``AuroraGeodeCrystal/physicalJudge(_:_:)`` of the edited setting: `dark(facet:band:)` or
    /// `stray(facet:band:)`; never `solved` or `impossible`.
    public let reason: AuroraGeodeJudgement

    /// A contrast of the given values (not checked). Exact; cost O(1).
    public init(move: AuroraGeodeEdit, reason: AuroraGeodeJudgement) {
        self.move = move
        self.reason = reason
    }
}

/// The proof that a level's target aurora can be lit from a start: the solving setting nearest in edits, the edits
/// that reach it, what both searches counted, a contrasting wrong edit and the certificate of the whole setting space.
public struct AuroraGeodeWitness: Sendable, Equatable {
    /// The first solving setting the breadth-first step discovered (`physicalJudge` solved); a board of the level.
    public let target: AuroraGeodeSetting
    /// The edits from the start to the target: the lexicographically first shortest list (by index in each setting's
    /// ``AuroraGeodePuzzle/moves(in:)`` list). Every edit is accepted by ``AuroraGeodePuzzle/apply(_:to:)`` in turn.
    /// Empty exactly for a trivial result.
    public let moves: [AuroraGeodeEdit]
    /// The number of solving settings (aims and interior points of the free sources, no two sources on one point) in
    /// the whole space, reachable or not, ≥ 1 (the shared search saturates only at 2⁶²).
    public let solutionCount: Int
    /// The visited enumeration nodes (the root and every single assignment), 1 … the budget − 1.
    public let searchWork: Int
    /// The settings the breadth-first step discovered, the start included, 1 … the budget − ``searchWork``.
    public let states: Int
    /// The first edit from the target (``AuroraGeodePuzzle/moves(in:)`` order) whose setting does not solve, with
    /// ``AuroraGeodeCrystal/physicalJudge(_:_:)``'s judgement; nil when every listed edit still solves or the target
    /// allows no edit.
    public let contrast: AuroraGeodeContrast?
    /// The refutation certificate of the whole setting space (dead ends and solutions in odometer order, domain sizes
    /// ``AuroraGeodeCrystal/domainSizes(_:)``); nil when it would hold more than
    /// ``AuroraGeodeSolver/certificateLimit`` entries.
    public let certificate: ProductRefutation?
    /// True when the level is marked `certifiedImpossible` although this witness solves it physically.
    public let contradictsFlag: Bool

    /// A witness of the given values (not checked; ``AuroraGeodeSolver/solve(_:start:budget:)`` produces checked
    /// ones). Exact; cost O(moves).
    public init(target: AuroraGeodeSetting, moves: [AuroraGeodeEdit], solutionCount: Int, searchWork: Int,
                states: Int, contrast: AuroraGeodeContrast?, certificate: ProductRefutation?, contradictsFlag: Bool) {
        self.target = target
        self.moves = moves
        self.solutionCount = solutionCount
        self.searchWork = searchWork
        self.states = states
        self.contrast = contrast
        self.certificate = certificate
        self.contradictsFlag = contradictsFlag
    }

    /// The number of edits: the fewest from the start to any solving setting, 0 … states − 1.
    /// Cost: O(1). Deterministic.
    public var moveCount: Int { moves.count }

    /// True when exactly one setting solves (`solutionCount` == 1). Cost: O(1). Deterministic.
    public var isUnique: Bool { solutionCount == 1 }

    /// The work of the solve: ``searchWork`` + ``states``, 2 … the budget. Cost: O(1). Deterministic.
    public var work: Int { searchWork + states }
}

/// What a solve found. Deterministic: the same level, start and budget always give the same result.
public enum AuroraGeodeSolverResult: Sendable, Equatable {
    /// The start does not solve; the witness reaches a solving setting in the fewest edits.
    case solved(AuroraGeodeWitness)
    /// The start already solves (physically; a board other than the level's start, which never solves); the witness
    /// targets the start with no edits and 1 state.
    case trivial(AuroraGeodeWitness)
    /// Solving settings exist (`solutionCount` ≥ 1) but none is reachable from the start: the breadth-first step
    /// discovered all `reachable` settings within the budget; `work` is the enumeration nodes plus `reachable`.
    case stranded(solutionCount: Int, reachable: Int, work: Int, certificate: ProductRefutation?)
    /// No setting solves; `work` is the enumeration nodes, `certificate` its refutation (nil past
    /// ``AuroraGeodeSolver/certificateLimit`` entries).
    case unsolvable(work: Int, certificate: ProductRefutation?)
    /// No verdict within the budget; `work` is the work spent, 0 … the budget.
    case undecided(work: Int)
}

/// The exact, budgeted solver of Aurora Geode levels (see the file header). Pure and deterministic: no clock, no
/// random source, no floating point, no global state; thread-agnostic.
public enum AuroraGeodeSolver {
    /// The default work budget: 1,000,000, above the bound of every level with two free sources (at most 81 interior
    /// points: 1 + 656 + 648 · 656 + 648 · 640 = 840,465 nodes before the breadth-first step).
    public static let defaultBudget: Int = 1_000_000
    /// The largest accepted work budget: 100,000,000.
    public static let maxBudget: Int = 100_000_000
    /// The most certificate entries kept: 65,536; a larger refutation is dropped (`certificate` nil).
    public static let certificateLimit: Int = 65_536

    /// Solves `level` from `start` (default the level's start setting) within `budget` units of work: the solving
    /// settings counted by the shared enumeration, then the fewest edits to one of them by the shared breadth-first
    /// step (see the file header for the result order).
    ///
    /// - Parameters:
    ///   - level: The level; its `certifiedImpossible` flag is not trusted (`contradictsFlag` reports it).
    ///   - start: A board of the level (``AuroraGeodePuzzle/isBoard(_:)``); nil for `level.startSetting`.
    ///   - budget: The most work, 1 … ``maxBudget``; ``defaultBudget`` when omitted.
    /// - Returns: `solved`, `trivial`, `stranded`, `unsolvable` or `undecided`.
    /// - Throws: ``AuroraGeodeSolverError/budget(_:)`` for a budget outside 1 … ``maxBudget``, then
    ///   ``AuroraGeodeSolverError/start(_:)`` with "board" for a start that is no board; both before any work.
    /// - Complexity: at most `budget` work units (each one prefix judgement or one discovered setting with its at most
    ///   60 edits), plus at most 60 judgements for the contrast. Deterministic.
    public static func solve(_ level: AuroraGeodeLevel, start: AuroraGeodeSetting? = nil,
                             budget: Int = defaultBudget) throws(AuroraGeodeSolverError) -> AuroraGeodeSolverResult {
        try searched(level, start: start, budget: budget).result
    }

    /// ``solve(_:start:budget:)`` with what each step saw: the domain sizes, the enumeration outcome (nil when the
    /// enumeration refused), the breadth-first outcome (nil when the step did not run or refused) and the budget it
    /// was given (nil when it was not called). Read by the tests (testable import). Same refusals and cost
    /// as ``solve(_:start:budget:)``. Deterministic.
    static func searched(_ level: AuroraGeodeLevel, start: AuroraGeodeSetting?, budget: Int)
        throws(AuroraGeodeSolverError) -> (result: AuroraGeodeSolverResult, sizes: [Int],
                                           search: ProductSearchOutcome?, walk: ShortestPathOutcome<AuroraGeodePuzzle>?,
                                           walkBudget: Int?) {
        guard budget >= 1, budget <= maxBudget else { throw .budget(budget) }
        let origin: AuroraGeodeSetting = start ?? level.startSetting
        let puzzle: AuroraGeodePuzzle = AuroraGeodePuzzle(level: level)
        guard puzzle.isBoard(origin) else { throw .start("board") }
        let sizes: [Int] = AuroraGeodeCrystal.domainSizes(level)
        let search: ProductSearchOutcome
        do {
            search = try ProductSearch.run(
                domainSizes: sizes, budget: budget, keepLimit: certificateLimit,
                violated: { (prefix: [Int]) -> Int? in AuroraGeodeCrystal.firstViolation(level, prefix: prefix) },
                onSolution: { (_: [Int]) -> Void in })
        } catch {
            switch error {
            case .budget:
                throw .budget(budget)
            default:
                return (.undecided(work: 0), sizes, nil, nil, nil)
            }
        }
        let searchWork: Int = search.work
        guard search.finished else { return (.undecided(work: searchWork), sizes, search, nil, nil) }
        guard search.solutionCount > 0 else {
            return (.unsolvable(work: searchWork, certificate: search.refutation), sizes, search, nil, nil)
        }
        let rest: Int = budget - searchWork
        guard rest >= 1 else { return (.undecided(work: searchWork), sizes, search, nil, nil) }
        let walk: ShortestPathOutcome<AuroraGeodePuzzle>
        do {
            walk = try PuzzleShortestPath.search(puzzle, from: origin, budget: rest,
                                                 isGoal: { (state: AuroraGeodeSetting) -> Bool in
                                                     puzzle.isSolved(state)
                                                 })
        } catch {
            return (.undecided(work: searchWork), sizes, search, nil, rest)
        }
        switch walk {
        case let .found(moves, target, explored):
            let total: Int = searchWork + explored
            guard AuroraGeodeCrystal.physicalJudge(level, target) == .solved else {
                return (.undecided(work: total), sizes, search, walk, rest)
            }
            let witness: AuroraGeodeWitness = AuroraGeodeWitness(
                target: target, moves: moves, solutionCount: search.solutionCount, searchWork: searchWork,
                states: explored, contrast: contrast(level, target: target), certificate: search.refutation,
                contradictsFlag: level.certifiedImpossible)
            let result: AuroraGeodeSolverResult = moves.isEmpty ? .trivial(witness) : .solved(witness)
            return (result, sizes, search, walk, rest)
        case let .exhausted(explored):
            let result: AuroraGeodeSolverResult = .stranded(
                solutionCount: search.solutionCount, reachable: explored, work: searchWork + explored,
                certificate: search.refutation)
            return (result, sizes, search, walk, rest)
        case let .unfinished(explored):
            return (.undecided(work: searchWork + explored), sizes, search, walk, rest)
        }
    }

    /// The first edit from `target` (``AuroraGeodePuzzle/moves(in:)`` order) whose setting
    /// ``AuroraGeodeCrystal/physicalJudge(_:_:)`` does not judge `solved`, with that judgement, through the shared
    /// `PuzzleContrast.first`; nil when every listed edit still solves or the target allows none. Not counted as
    /// work. Cost: at most 60 edits and judgements. Deterministic.
    static func contrast(_ level: AuroraGeodeLevel, target: AuroraGeodeSetting) -> AuroraGeodeContrast? {
        let found: (move: AuroraGeodeEdit, reason: AuroraGeodeJudgement)? = PuzzleContrast.first(
            AuroraGeodePuzzle(level: level), from: target,
            reason: { (state: AuroraGeodeSetting) -> AuroraGeodeJudgement? in
                let judgement: AuroraGeodeJudgement = AuroraGeodeCrystal.physicalJudge(level, state)
                return judgement == .solved ? nil : judgement
            })
        guard let found else { return nil }
        return AuroraGeodeContrast(move: found.move, reason: found.reason)
    }
}

extension AuroraGeodePuzzle {
    /// Whether `state` is a board of the level: exactly ``AuroraGeodeLevel/sourceCount`` sources; every aim in
    /// 0 ..< ``AuroraGeodeLevel/compassCount``; every point interior (``AuroraGeodeCrystal/isInterior(_:x:y:)``);
    /// points pairwise distinct; every locked index below the stored count equal to its stored source (the point and
    /// aim of `level.startSetting`; an index outside the stored list is skipped). The solver's start rule ("board").
    ///
    /// Cost: O(n² + n · facets) for n sources. Deterministic; never traps.
    public func isBoard(_ state: AuroraGeodeSetting) -> Bool {
        let sources: [AuroraGeodeSource] = state.sources
        guard sources.count == level.sourceCount else { return false }
        for index in 0..<sources.count {
            let source: AuroraGeodeSource = sources[index]
            guard source.aim >= 0, source.aim < AuroraGeodeLevel.compassCount else { return false }
            guard AuroraGeodeCrystal.isInterior(level, x: source.x, y: source.y) else { return false }
            for other in 0..<index where sources[other].x == source.x && sources[other].y == source.y {
                return false
            }
        }
        let stored: [AuroraGeodeSource] = level.startSetting.sources
        for index in level.locked where index >= 0 && index < stored.count && index < sources.count {
            guard sources[index] == stored[index] else { return false }
        }
        return true
    }
}
