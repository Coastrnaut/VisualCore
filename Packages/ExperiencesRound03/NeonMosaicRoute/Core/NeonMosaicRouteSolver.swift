// NeonMosaicRouteSolver — feature R03-G12-02 T-R03G1202-007 (agent B) (FR-R03G1202-001 … 008, 011, 013; both
// clarification sessions of 2026-12-25; research S2 … S5, S8; contract
// specs/r03-g12-02-deterministic-solver-proof-and-repl/contracts/neon-mosaic-route-solver.md). The exact, budgeted
// solver of a Neon Mosaic Route level: the count of solving arrangements with a refutation certificate over the shared
// `ProductSearch`, the shortest swap list from a start to a solving arrangement over the lifted, game-free
// `PuzzleShortestPath.search` (research S1), and one contrasting swap from the target with the judgement it earns
// through the shared `PuzzleContrast`. Modelled on Sinewave Sculptor's solver (R03-G11-02).
//
// Validation order: budget (1 … 100,000,000), then start (default the level's `startArrangement`), which must be a
// board of the level (`NeonMosaicRoutePuzzle.isBoard`, "board"); the first refusal throws `MosaicSolverError` (reason
// code "r3-g12.solver") before any work.
//
// Backtracking search (research S2): the variables are `NeonMosaicRouteWave.variables(level)` (the movable squares in
// row-major order), each valued by an index into the one shared `NeonMosaicRouteWave.domain(level)` (the distinct
// movable start hues, ascending). At every prefix, the root included, `NeonMosaicRouteWave.firstViolation(level,
// prefix:)`: constraint 0 the multiset bound, constraint 1 the wave refuted while decided; sound on prefixes and exact
// on full vectors, so a solution is an arrangement the wave solves physically (`certifiedImpossible` plays no part)
// and each solving arrangement is counted once. It reads no start value. The internal `checkAtFullDepth` variant
// judges only full vectors (plain enumeration) for the tests' early-deciding-versus-plain check. The certificate is
// the search's refutation when it holds at most 65,536 entries, else nil.
//
// Breadth-first step (clarification Q1, research S3): `PuzzleShortestPath.search` over the internal
// `PackedMosaicPuzzle`, whose state is the packed code of an arrangement (4 bits per open square in open-square order,
// three `UInt64` words, at most 36 squares) and whose moves and `apply` delegate to `NeonMosaicRouteWave.swaps` and
// `swapped` on the decoded arrangement, so its moves are the same `CellPair`s in the same order as
// `NeonMosaicRoutePuzzle.moves(in:)`. The goal is `physicalJudge == .solved` (not `isSolved`, which a flagged level
// never meets). The start is tested first; the move list found is the lexicographically first shortest one. Memory:
// one dictionary entry and one parent record per discovered state (research S4, at most 128 MB at 1,000,000 states).
//
// Work and budget (clarification Q4, research S5): work is the `ProductSearch` nodes (the root and every single
// assignment) plus the arrangements the breadth-first step discovered (the start included); one budget bounds the sum.
// The backtracking search gets the whole budget; the breadth-first step gets the rest (`budget − searchWork`); a
// remaining budget of 0 gives `undecided(work: searchWork)` without calling the step.
//
// Result order (decision 5): an unfinished backtracking search gives `undecided(work:)` with its nodes; no solution
// gives `unsolvable(work:certificate:)`; then the breadth-first step: `found` with no swaps → `trivial` (the start
// solves, 1 state), `found` → `solved`, `exhausted` → `stranded` (solutions exist, none reachable by swaps; reachable =
// the discovered count), `unfinished` → `undecided(work: searchWork + explored)`. The target is judged again with
// `firstViolation` of its value vector and with `physicalJudge`; should either fail, the solver answers `undecided`
// with the work spent rather than a witness it cannot back (this cannot happen while `firstViolation` is exact on full
// vectors). Contrast (decision 8, research S8): `PuzzleContrast.first(NeonMosaicRoutePuzzle(level:), from: target)`
// with `physicalJudge`'s failing judgement; nil when every allowed swap from the target still solves or none is
// allowed; its judgements are not counted as work. `contradictsFlag` is the level's `certifiedImpossible` on a solved
// or trivial result. A refusal of the backtracking search other than its budget refusal gives `undecided(work: 0)`; a
// budget refusal throws `.budget(budget)`; a refusal of the breadth-first step (only a budget below 1, which the
// remaining-budget check excludes) gives `undecided(work: searchWork)`. Never traps; integers only; no clock, no
// random source.
import VisualCoreMath
import VisualCoreSimulation

/// A refused solve request; nothing was computed.
public enum MosaicSolverError: ReasonCodedError, Sendable, Equatable {
    /// The work budget is outside 1 … ``NeonMosaicRouteSolver/maxBudget`` (the value found).
    case budget(Int)
    /// The start arrangement is refused: "board" when it is not a board of the level
    /// (``NeonMosaicRoutePuzzle/isBoard(_:)``: not one hue per open square, a pinned square away from its level hue,
    /// or movable hues that are not a permutation of the level's movable hues).
    case start(String)

    /// The stable reason code of every solver refusal: "r3-g12.solver". Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g12.solver" }
}

/// A single swap from a witness target after which the level no longer solves, and the judgement it earns.
public struct MosaicContrast: Sendable, Equatable {
    /// The swap from the target (one of ``NeonMosaicRoutePuzzle/moves(in:)``, accepted by
    /// ``NeonMosaicRoutePuzzle/apply(_:to:)``).
    public let swap: CellPair
    /// ``NeonMosaicRouteWave/physicalJudge(_:_:)`` of the swapped arrangement: `forked` (the square and the
    /// candidates) or `stalled` (the square and the lit count); never `solved` or `impossible`.
    public let judgement: MosaicJudgement

    /// A contrast of the given values (not checked). Exact; cost O(1).
    public init(swap: CellPair, judgement: MosaicJudgement) {
        self.swap = swap
        self.judgement = judgement
    }
}

/// The proof that a level solves from a start: the solving arrangement nearest in swaps, the swaps that reach it,
/// what both searches counted, a contrasting wrong swap and the certificate of the whole space.
public struct MosaicWitness: Sendable, Equatable {
    /// The first solving arrangement the breadth-first step discovered (`physicalJudge` solved); a board of the level.
    public let target: MosaicArrangement
    /// The swaps from the start to the target: the lexicographically first shortest list (by index in each state's
    /// ``NeonMosaicRoutePuzzle/moves(in:)`` list). Every swap is accepted by ``NeonMosaicRoutePuzzle/apply(_:to:)``
    /// in turn. Empty exactly for a trivial result.
    public let swaps: [CellPair]
    /// The number of distinct solving arrangements in the whole space, reachable or not, 1 … 1,000,000 (the level
    /// rule; the shared search saturates only at 2⁶²).
    public let solutionCount: Int
    /// The visited backtracking search nodes (the root and every single assignment), 1 … the budget − 1.
    public let searchWork: Int
    /// The arrangements the breadth-first step discovered, the start included, 1 … the budget − ``searchWork``.
    public let states: Int
    /// The first swap from the target (``NeonMosaicRoutePuzzle/moves(in:)`` order) whose arrangement does not solve,
    /// with ``NeonMosaicRouteWave/physicalJudge(_:_:)``'s judgement; nil when every allowed swap from the target still
    /// solves or none is allowed (no contrast).
    public let contrast: MosaicContrast?
    /// The refutation certificate of the whole space (dead ends and solutions in odometer order); nil when it would
    /// hold more than ``NeonMosaicRouteSolver/certificateLimit`` entries.
    public let certificate: ProductRefutation?
    /// True when the level is marked `certifiedImpossible` although this witness solves it (the level compiler refuses
    /// such a level).
    public let contradictsFlag: Bool

    /// A witness of the given values (not checked; ``NeonMosaicRouteSolver/solve(_:start:budget:)`` produces checked
    /// ones). Exact; cost O(swaps).
    public init(target: MosaicArrangement, swaps: [CellPair], solutionCount: Int, searchWork: Int, states: Int,
                contrast: MosaicContrast?, certificate: ProductRefutation?, contradictsFlag: Bool) {
        self.target = target
        self.swaps = swaps
        self.solutionCount = solutionCount
        self.searchWork = searchWork
        self.states = states
        self.contrast = contrast
        self.certificate = certificate
        self.contradictsFlag = contradictsFlag
    }

    /// The number of swaps: the least swap count from the start to any solving arrangement, 0 … states − 1.
    /// Cost: O(1). Deterministic.
    public var swapCount: Int { swaps.count }

    /// True when exactly one arrangement solves (`solutionCount` == 1). Cost: O(1). Deterministic.
    public var isUnique: Bool { solutionCount == 1 }

    /// The work of the solve: ``searchWork`` + ``states``, 2 … the budget. Cost: O(1). Deterministic.
    public var work: Int { searchWork + states }
}

/// What a solve found. Deterministic: the same level, start and budget always give the same result.
public enum MosaicSolverResult: Sendable, Equatable {
    /// The start does not solve; the witness reaches a solving arrangement in the fewest swaps.
    case solved(MosaicWitness)
    /// The start already solves (physically); the witness targets the start with no swaps and 1 state.
    case trivial(MosaicWitness)
    /// Solving arrangements exist (`solutionCount`, 1 … 1,000,000) but none is reachable by swaps from the start: the
    /// breadth-first step discovered all `reachable` arrangements without a goal. `work` is the search nodes plus
    /// `reachable`; `certificate` the refutation (nil past ``NeonMosaicRouteSolver/certificateLimit`` entries).
    case stranded(solutionCount: Int, reachable: Int, work: Int, certificate: ProductRefutation?)
    /// The whole backtracking search found no solving arrangement; `work` is the visited node count and `certificate`
    /// the refutation (nil past ``NeonMosaicRouteSolver/certificateLimit`` entries).
    case unsolvable(work: Int, certificate: ProductRefutation?)
    /// No verdict: a search would exceed the budget (`work` is the nodes plus states counted, at most the budget), the
    /// shared backtracking search refused for a reason other than its budget (`work` 0), or, never expected, the full
    /// judgement did not pass the target the step found (`work` is the work spent).
    case undecided(work: Int)
}

/// The exact, budgeted solver of Neon Mosaic Route levels (see the file header for the rules).
public enum NeonMosaicRouteSolver {
    /// The default work budget: 4,000,000 search nodes plus discovered arrangements (a legal level reaches at most
    /// 1,000,000 arrangements; the largest fixed level of the model needs 21,896 search nodes).
    public static let defaultBudget: Int = 4_000_000
    /// The largest accepted work budget: 100,000,000 search nodes plus discovered arrangements.
    public static let maxBudget: Int = 100_000_000
    /// The most certificate entries (dead ends plus solutions) kept: 65,536.
    public static let certificateLimit: Int = 65_536

    /// Solves `level` from `start` (default: the level's `startArrangement`) within `budget` units of work (search
    /// nodes plus discovered arrangements).
    ///
    /// Range: `budget` 1 … ``maxBudget``; `start` a board of the level (``NeonMosaicRoutePuzzle/isBoard(_:)``).
    /// Deterministic and identical on every platform (integer judgements, fixed search orders). Cost: at most
    /// `budget` units, each search node one ``NeonMosaicRouteWave/firstViolation(_:prefix:)`` and each discovered
    /// arrangement one decode, one swap list and one ``NeonMosaicRouteWave/physicalJudge(_:_:)``, plus one full
    /// judgement of the target and at most 60 judgements for the contrast; the certificate holds at most 65,536
    /// entries; memory one entry per discovered arrangement (three 64-bit words each).
    /// - Throws: ``MosaicSolverError/budget(_:)`` for a budget out of range, then ``MosaicSolverError/start(_:)``
    ///   ("board") for a start arrangement that is not a board of the level.
    public static func solve(_ level: NeonMosaicRouteLevel, start: MosaicArrangement? = nil,
                             budget: Int = defaultBudget) throws(MosaicSolverError) -> MosaicSolverResult {
        try solve(level, start: start, budget: budget, checkAtFullDepth: false)
    }

    /// The solve of ``solve(_:start:budget:)``, or with `checkAtFullDepth` the same with every constraint judged only
    /// once all variables are set (plain enumeration; for the tests' early-deciding-versus-plain check).
    ///
    /// Both modes give the same kind, target, swaps, solution count, states and contrast; the search work and the
    /// certificate differ (plain enumeration never cuts a branch early), and so may the budget a level needs.
    /// Range, throws, cost and determinism: as `solve`.
    static func solve(_ level: NeonMosaicRouteLevel, start: MosaicArrangement?, budget: Int,
                      checkAtFullDepth: Bool) throws(MosaicSolverError) -> MosaicSolverResult {
        guard budget >= 1 && budget <= maxBudget else { throw .budget(budget) }
        let origin: MosaicArrangement = start ?? level.startArrangement
        let puzzle: NeonMosaicRoutePuzzle = NeonMosaicRoutePuzzle(level: level)
        guard puzzle.isBoard(origin) else { throw .start("board") }

        let context: MosaicSearchContext = MosaicSearchContext(level)
        let variableCount: Int = context.variables.count
        let sizes: [Int] = Array(repeating: context.options.count, count: variableCount)
        let search: ProductSearchOutcome
        do {
            search = try ProductSearch.run(
                domainSizes: sizes, budget: budget, keepLimit: certificateLimit,
                violated: { (prefix: [Int]) -> Int? in
                    if checkAtFullDepth && prefix.count < variableCount { return nil }
                    return NeonMosaicRouteWave.firstViolation(context, prefix: prefix)
                },
                onSolution: { (_: [Int]) -> Void in })
        } catch {
            // Domains hold 1 … 12 hues, at most 35 variables, and budget and keep limit are in range, so only a
            // budget the shared search refuses is expected here; any other refusal gives no verdict (never a trap).
            switch error {
            case .budget: throw .budget(budget)
            default: return .undecided(work: 0)
            }
        }
        if !search.finished { return .undecided(work: search.work) }
        if search.solutionCount == 0 { return .unsolvable(work: search.work, certificate: search.refutation) }

        let searchWork: Int = search.work
        let remaining: Int = budget - searchWork
        guard remaining >= 1 else { return .undecided(work: searchWork) }
        let packed: PackedMosaicPuzzle = PackedMosaicPuzzle(level: level)
        let path: ShortestPathOutcome<PackedMosaicPuzzle>
        do {
            path = try PuzzleShortestPath.search(
                packed, from: packed.code(origin), budget: remaining,
                isGoal: { (state: PackedMosaicState) -> Bool in packed.isSolved(state) })
        } catch {
            // Only a budget below 1 is refused, which the guard above excludes; no verdict, never a trap.
            return .undecided(work: searchWork)
        }

        switch path {
        case let .found(swaps, code, explored):
            let total: Int = searchWork + explored
            let target: MosaicArrangement = packed.arrangement(code)
            guard let values = puzzle.boardValues(target),
                  NeonMosaicRouteWave.firstViolation(level, prefix: values) == nil,
                  NeonMosaicRouteWave.physicalJudge(level, target) == .solved else {
                return .undecided(work: total)
            }
            let witness: MosaicWitness = MosaicWitness(
                target: target, swaps: swaps, solutionCount: search.solutionCount, searchWork: searchWork,
                states: explored, contrast: contrast(level, target: target), certificate: search.refutation,
                contradictsFlag: level.certifiedImpossible)
            return swaps.isEmpty ? .trivial(witness) : .solved(witness)
        case let .exhausted(explored):
            return .stranded(solutionCount: search.solutionCount, reachable: explored, work: searchWork + explored,
                             certificate: search.refutation)
        case let .unfinished(explored):
            return .undecided(work: searchWork + explored)
        }
    }

    // MARK: - Witness parts

    /// The first swap of ``NeonMosaicRoutePuzzle/moves(in:)`` from `target` that ``NeonMosaicRoutePuzzle/apply(_:to:)``
    /// accepts and whose arrangement does not solve, with ``NeonMosaicRouteWave/physicalJudge(_:_:)``'s judgement
    /// (`PuzzleContrast.first`, research S8); nil when every allowed swap still solves or none is allowed. Pinned and
    /// equal-hue swaps are not in the move list.
    ///
    /// Range: `target` a board of the level. Deterministic. Cost: at most 60 judgements (the adjacent pairs of a 6 × 6
    /// board); not counted as work.
    static func contrast(_ level: NeonMosaicRouteLevel, target: MosaicArrangement) -> MosaicContrast? {
        let found: (move: CellPair, reason: MosaicJudgement)? = PuzzleContrast.first(
            NeonMosaicRoutePuzzle(level: level), from: target,
            reason: { (arrangement: MosaicArrangement) -> MosaicJudgement? in
                let judgement: MosaicJudgement = NeonMosaicRouteWave.physicalJudge(level, arrangement)
                return judgement == .solved ? nil : judgement
            })
        guard let found else { return nil }
        return MosaicContrast(swap: found.move, judgement: found.reason)
    }
}

// MARK: - Packed states (research S3, S4)

/// The packed code of an arrangement: 4 bits per open square in open-square order (square i in word i / 16 at bits
/// 4 · (i mod 16) …), three 64-bit words for at most 36 open squares; unused bits 0.
///
/// Range: hues 0 … 15 (a board holds 0 … 11). Cost: O(1) to hash or compare. Deterministic.
struct PackedMosaicState: Hashable, Codable, Sendable {
    /// Open squares 0 … 15.
    var low: UInt64
    /// Open squares 16 … 31.
    var middle: UInt64
    /// Open squares 32 … 35.
    var high: UInt64
}

/// Neon Mosaic Route over packed arrangements, for the breadth-first step: the same moves in the same order and the
/// same `apply` as ``NeonMosaicRoutePuzzle`` (delegated to ``NeonMosaicRouteWave/swaps(_:_:)`` and
/// ``NeonMosaicRouteWave/swapped(_:_:_:)`` on the decoded arrangement), solved exactly when
/// ``NeonMosaicRouteWave/physicalJudge(_:_:)`` is `solved` (the solver's goal; `certifiedImpossible` ignored).
///
/// Deterministic; cost O(squares · walls) per call.
struct PackedMosaicPuzzle: PuzzleRules {
    /// The packed code of an arrangement.
    typealias State = PackedMosaicState
    /// Moves are the shared VisualCoreMath pairs, as in ``NeonMosaicRoutePuzzle``.
    typealias Move = CellPair

    /// The bits per open square: 4.
    static let bitsPerSquare: Int = 4
    /// The open squares per 64-bit word: 16.
    static let squaresPerWord: Int = 16

    /// The adapter's id, distinct from ``NeonMosaicRoutePuzzle/rulesID``.
    let rulesID: String = "neon-mosaic-route-packed"
    /// The level whose board, pins and wave decide the results.
    let level: NeonMosaicRouteLevel
    /// The number of open squares, 2 … 36.
    let openCount: Int

    /// The packed rules of `level`. Cost O(1).
    init(level: NeonMosaicRouteLevel) {
        self.level = level
        self.openCount = level.hues.count
    }

    /// The packed code of `arrangement`: its first `openCount` hues, each masked to 4 bits (a board's hues 0 … 11
    /// are kept exactly). Cost O(squares). Deterministic.
    func code(_ arrangement: MosaicArrangement) -> PackedMosaicState {
        var words: [UInt64] = [0, 0, 0]
        for index in 0..<min(openCount, arrangement.hues.count) {
            let nibble: UInt64 = UInt64(arrangement.hues[index] & 0xF)
            let shift: UInt64 = UInt64((index % Self.squaresPerWord) * Self.bitsPerSquare)
            words[index / Self.squaresPerWord] |= nibble << shift
        }
        return PackedMosaicState(low: words[0], middle: words[1], high: words[2])
    }

    /// The arrangement of `state`: one hue per open square, decoded from the code. Exact inverse of ``code(_:)`` on
    /// boards. Cost O(squares). Deterministic.
    func arrangement(_ state: PackedMosaicState) -> MosaicArrangement {
        let words: [UInt64] = [state.low, state.middle, state.high]
        var hues: [Int] = []
        hues.reserveCapacity(openCount)
        for index in 0..<openCount {
            let shift: UInt64 = UInt64((index % Self.squaresPerWord) * Self.bitsPerSquare)
            hues.append(Int((words[index / Self.squaresPerWord] >> shift) & 0xF))
        }
        return MosaicArrangement(hues: hues)
    }

    /// The allowed swaps of the decoded arrangement (``NeonMosaicRouteWave/swaps(_:_:)``), in `CellGrid.pairs`
    /// order. Deterministic; cost O(squares · walls).
    func moves(in state: PackedMosaicState) -> [CellPair] {
        NeonMosaicRouteWave.swaps(level, arrangement(state))
    }

    /// The code after `move` (``NeonMosaicRouteWave/swapped(_:_:_:)`` on the decoded arrangement, encoded again), or
    /// nil exactly where that swap is not allowed. Deterministic; cost O(squares + walls).
    func apply(_ move: CellPair, to state: PackedMosaicState) -> PackedMosaicState? {
        guard let moved = NeonMosaicRouteWave.swapped(level, arrangement(state), move) else { return nil }
        return code(moved)
    }

    /// Whether the decoded arrangement solves physically (``NeonMosaicRouteWave/physicalJudge(_:_:)`` is `solved`;
    /// the flag is ignored, so the search can find a solution that contradicts it). Deterministic; cost one wave.
    func isSolved(_ state: PackedMosaicState) -> Bool {
        NeonMosaicRouteWave.physicalJudge(level, arrangement(state)) == .solved
    }
}
