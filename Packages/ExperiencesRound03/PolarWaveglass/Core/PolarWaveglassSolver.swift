// PolarWaveglassSolver — feature R03-G09-02 T-R03G0902-006 (agent A) (FR-R03G0902-001 … 008, 011; clarifications 1 …
// 10; research W1 … W5, W8, W11, W12; contract
// specs/r03-g09-02-deterministic-solver-proof-and-repl/contracts/polar-waveglass-solver.md). The exact, budgeted
// solver of a Polar Waveglass level: the setting of fewest dial steps from a start, the steps that reach it, the count
// of solving settings, a refutation certificate over the shared `ProductSearch` and one contrasting puzzle move with
// the judgement it earns. Modelled on Phase Prism's solver (R03-G08-02), with the cost rows and the step expansion
// lifted into `RingTurns.costRows` and `RingTurns.steps` (research W1).
//
// Validation order (FR-R03G0902-011): budget (1 … 100,000,000), then start (default the level's `startSetting`), which
// must be a board of the level (`PolarWaveglassPuzzle.isBoard`, "board"); the first refusal throws `PolarSolverError`
// (reason code "r3-g09.solver") before any work.
//
// Variables (clarification 1, research W3): `PolarWaveglassRim.variables(level)` (the adjustable dials lens by lens;
// petals, amplitude, twist within a lens), each valued by an index into `PolarWaveglassRim.domain` (the sorted allowed
// list, or 0 … 23 for a twist). The setting space (at most 1,000,000 by the level rule) does not depend on the start;
// only the cost does. Constraints: gate g is constraint g, the stray-crest rule is `gates`, shard s is `gates + 1 + s`.
// Dead ends: at every prefix, the root included, `PolarWaveglassRim.firstViolation(level, prefix:)`, sound on prefixes
// and exact on full settings, so a solution is a setting the rim solves (the `certifiedImpossible` flag plays no part).
// The internal `checkAtFullDepth` variant judges only full settings (plain enumeration with the same judgement) for the
// tests' early-deciding-versus-plain check.
//
// Work (FR-R03G0902-005): one visited node of `ProductSearch` (the root and every single assignment); when the search
// would visit node budget + 1 the result is `undecided(work:)` with the counted nodes, never a verdict. Choice
// (clarification 3, research W4): the shared `CheapestSolution` over `RingTurns.costRows` from the start indices, so
// Σ costs is `PolarWaveglassRim.dialSteps`; solutions arrive in odometer order, so the keeper's strict improvements of
// (cost, changed) keep the lexicographically least value vector among ties. Steps (clarification 4): `RingTurns.steps`
// on domain indices, variable by variable in `variables` order (+1 on a tie), each (index, delta) mapped to the move of
// that variable (research W5). Every step is legal and steps commute, so the puzzle accepts each one and the step
// count equals the cost. A best setting at cost 0 (the start solves) gives `trivial` with no moves; the whole search
// still runs, so the count, work and certificate are those of the whole space. The certificate is the search's
// refutation when it holds at most 65,536 entries, else nil. The target is judged again with `firstViolation` of the
// full vector and with `physicalJudge`; should either fail, the solver answers `undecided(work:)` rather than a witness
// it cannot back (this cannot happen while `firstViolation` is exact on full settings). Contrast (clarification 6,
// research W8): the shared `PuzzleContrast.first` over `PolarWaveglassPuzzle.moves(in: target)` with `physicalJudge`'s
// failing judgement; nil (no contrast) when every accepted move still solves. The contrast judgements are not counted
// as work. `contradictsFlag` (research W12) is the level's `certifiedImpossible` on a solved or trivial result. Never
// traps; integers only; no clock, no random source.
import VisualCoreMath
import VisualCoreSimulation

/// A refused solve request; nothing was computed.
public enum PolarSolverError: ReasonCodedError, Sendable, Equatable {
    /// The work budget is outside 1 … ``PolarWaveglassSolver/maxBudget`` (the value found).
    case budget(Int)
    /// The start setting is refused: "board" when it is not a board of the level
    /// (``PolarWaveglassPuzzle/isBoard(_:)``: wrong list lengths, a petal count or amplitude outside its allowed list,
    /// a twist outside 0 … 23 or a fixed twist away from its level value).
    case start(String)

    /// The stable reason code of every solver refusal: "r3-g09.solver". Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g09.solver" }
}

/// A single puzzle move from a witness target after which the level no longer solves, and the judgement it earns.
public struct PolarContrast: Sendable, Equatable {
    /// The puzzle move from the target (one of ``PolarWaveglassPuzzle/moves(in:)``, accepted by
    /// ``PolarWaveglassPuzzle/apply(_:to:)``).
    public let move: PolarWaveglassPuzzle.Move
    /// ``PolarWaveglassRim/physicalJudge(_:_:)`` of the moved setting: `gateMissed`, `crestOutsideWindow`,
    /// `strayCrest` or `shardCrossed` (never `solved` or `impossible`).
    public let reason: PolarJudgement

    /// A contrast of the given values (not checked). Exact; cost O(1).
    public init(move: PolarWaveglassPuzzle.Move, reason: PolarJudgement) {
        self.move = move
        self.reason = reason
    }
}

/// The proof that a level solves from a start: the setting of fewest dial steps, the steps that reach it, what the
/// search counted, a contrasting wrong step and the certificate of the whole space.
public struct PolarWitness: Sendable, Equatable {
    /// The solving setting of fewest dial steps from the start (fewest changed variables, then the lexicographically
    /// least domain-index vector on a tie); a board of the level.
    public let target: PolarSetting
    /// The steps from the start to the target: variable by variable in ``PolarWaveglassRim/variables(_:)`` order,
    /// `RingTurns.steps` on domain indices (+1 on a tie). Every step is accepted by
    /// ``PolarWaveglassPuzzle/apply(_:to:)``. Empty exactly for a trivial result.
    public let moves: [PolarWaveglassPuzzle.Move]
    /// The number of variables whose target value differs from the start, 0 … variables (at most 12).
    public let changedVariables: Int
    /// The number of solving settings in the whole space, 1 … 1,000,000 (the shared search saturates only at 2⁶²).
    public let solutionCount: Int
    /// The visited search nodes (the root and every single assignment), 1 … the budget.
    public let work: Int
    /// The first puzzle move from the target (``PolarWaveglassPuzzle/moves(in:)`` order) that the puzzle accepts and
    /// whose setting does not solve, with ``PolarWaveglassRim/physicalJudge(_:_:)``'s judgement; nil when every
    /// accepted single step still solves (no contrast).
    public let contrast: PolarContrast?
    /// The refutation certificate of the whole space (dead ends and solutions in odometer order); nil when it would
    /// hold more than ``PolarWaveglassSolver/certificateLimit`` entries.
    public let certificate: ProductRefutation?
    /// True when the level is marked `certifiedImpossible` although this witness solves it (the level compiler refuses
    /// such a level).
    public let contradictsFlag: Bool

    /// A witness of the given values (not checked; ``PolarWaveglassSolver/solve(_:start:budget:)`` produces checked
    /// ones). Exact; cost O(moves).
    public init(target: PolarSetting, moves: [PolarWaveglassPuzzle.Move], changedVariables: Int, solutionCount: Int,
                work: Int, contrast: PolarContrast?, certificate: ProductRefutation?, contradictsFlag: Bool) {
        self.target = target
        self.moves = moves
        self.changedVariables = changedVariables
        self.solutionCount = solutionCount
        self.work = work
        self.contrast = contrast
        self.certificate = certificate
        self.contradictsFlag = contradictsFlag
    }

    /// The number of steps: the least step count from the start (``PolarWaveglassRim/dialSteps(_:from:to:)``),
    /// 0 … 4 · (3 + 2 + 12) = 68. Cost: O(1). Deterministic.
    public var moveCount: Int { moves.count }

    /// True when exactly one setting solves (`solutionCount` == 1). Cost: O(1). Deterministic.
    public var isUnique: Bool { solutionCount == 1 }
}

/// What a solve found. Deterministic: the same level, start and budget always give the same result.
public enum PolarSolverResult: Sendable, Equatable {
    /// The start does not solve; the witness reaches the solving setting of fewest steps.
    case solved(PolarWitness)
    /// The start already solves (being a board); the witness targets the start with no moves and 0 changed variables.
    case trivial(PolarWitness)
    /// The whole search found no solving setting; `work` is the visited node count and `certificate` the refutation
    /// (nil past ``PolarWaveglassSolver/certificateLimit`` entries).
    case unsolvable(work: Int, certificate: ProductRefutation?)
    /// No verdict: the search would visit more nodes than the budget (`work` is the counted nodes, the budget), or,
    /// never expected, the full judgement did not pass the target the search chose (`work` is the work spent).
    case undecided(work: Int)
}

/// The exact, budgeted solver of Polar Waveglass levels (see the file header for the rules).
public enum PolarWaveglassSolver {
    /// The default work budget: 4,000,000 visited search nodes (every legal level, at most 1,000,000 settings with
    /// every domain at least 2 values, needs fewer than 1 + 2 · 1,000,000 without pruning).
    public static let defaultBudget: Int = 4_000_000
    /// The largest accepted work budget: 100,000,000 visited search nodes.
    public static let maxBudget: Int = 100_000_000
    /// The most certificate entries (dead ends plus solutions) kept: 65,536.
    public static let certificateLimit: Int = 65_536

    /// Solves `level` from `start` (default: the level's `startSetting`) within `budget` visited search nodes.
    ///
    /// Range: `budget` 1 … ``maxBudget``; `start` a board of the level (``PolarWaveglassPuzzle/isBoard(_:)``).
    /// Deterministic and identical on every platform (integer table, fixed search order). Cost: at most `budget`
    /// nodes (every legal level fewer than 2,000,001 without pruning), each one
    /// ``PolarWaveglassRim/firstViolation(_:prefix:)``, plus one full judgement of the target and at most 24
    /// judgements for the contrast; the certificate holds at most 65,536 entries.
    /// - Throws: ``PolarSolverError/budget(_:)`` for a budget out of range, then ``PolarSolverError/start(_:)``
    ///   ("board") for a start setting that is not a board of the level.
    public static func solve(_ level: PolarWaveglassLevel, start: PolarSetting? = nil,
                             budget: Int = defaultBudget) throws(PolarSolverError) -> PolarSolverResult {
        try solve(level, start: start, budget: budget, checkAtFullDepth: false)
    }

    /// The solve of ``solve(_:start:budget:)``, or with `checkAtFullDepth` the same search with every constraint
    /// judged only once all variables are set (plain enumeration; for the tests' early-deciding-versus-plain check).
    ///
    /// Both modes give the same kind, target, moves, changed variables, solution count and contrast; work and
    /// certificate differ (plain enumeration never cuts a branch early). Range, throws, cost and determinism: as
    /// `solve`.
    static func solve(_ level: PolarWaveglassLevel, start: PolarSetting?, budget: Int,
                      checkAtFullDepth: Bool) throws(PolarSolverError) -> PolarSolverResult {
        guard budget >= 1 && budget <= maxBudget else { throw .budget(budget) }
        let origin: PolarSetting = start ?? level.startSetting
        guard PolarWaveglassPuzzle(level: level).isBoard(origin) else { throw .start("board") }

        let variables: [PolarVariable] = PolarWaveglassRim.variables(level)
        var sizes: [Int] = []
        var startValues: [Int] = []
        sizes.reserveCapacity(variables.count)
        startValues.reserveCapacity(variables.count)
        for variable in variables {
            let options: [Int] = PolarWaveglassRim.domain(level, variable)
            // A board holds every petal count and amplitude in its allowed list and every twist in 0 … 23, so a
            // missing entry can only come from a start that is not a board.
            guard let startIndex = options.firstIndex(of: value(of: variable, in: origin)) else {
                throw .start("board")
            }
            sizes.append(options.count)
            startValues.append(startIndex)
        }
        // Lengths agree, sizes are ≥ 1 and every start index lies in its domain, so the rows exist.
        guard let costs = RingTurns.costRows(from: startValues, sizes: sizes) else { throw .start("board") }

        var keeper: CheapestSolution = CheapestSolution(start: startValues, costs: costs)
        let variableCount: Int = variables.count
        let outcome: ProductSearchOutcome
        do {
            outcome = try ProductSearch.run(
                domainSizes: sizes, budget: budget, keepLimit: certificateLimit,
                violated: { (prefix: [Int]) -> Int? in
                    if checkAtFullDepth && prefix.count < variableCount { return nil }
                    return PolarWaveglassRim.firstViolation(level, prefix: prefix)
                },
                onSolution: { (values: [Int]) -> Void in _ = keeper.record(values) })
        } catch {
            // Domains hold 2 … 24 values, at most 12 variables, and budget and keep limit are in range, so only a
            // budget the shared search refuses is expected here; any other refusal gives no verdict (never a trap).
            switch error {
            case .budget: throw .budget(budget)
            default: return .undecided(work: 0)
            }
        }
        if !outcome.finished { return .undecided(work: outcome.work) }
        guard let best = keeper.best else {
            return .unsolvable(work: outcome.work, certificate: outcome.refutation)
        }
        guard PolarWaveglassRim.firstViolation(level, prefix: best) == nil,
              let target = PolarWaveglassRim.setting(level, values: best),
              PolarWaveglassRim.physicalJudge(level, target) == .solved,
              let steps = RingTurns.steps(from: startValues, to: best, sizes: sizes) else {
            return .undecided(work: outcome.work)
        }
        var moves: [PolarWaveglassPuzzle.Move] = []
        moves.reserveCapacity(steps.count)
        for step in steps {
            moves.append(PolarWaveglassPuzzle.Move(variable: variables[step.index], direction: step.delta))
        }
        let witness: PolarWitness = PolarWitness(
            target: target, moves: moves, changedVariables: keeper.bestChanged,
            solutionCount: outcome.solutionCount, work: outcome.work, contrast: contrast(level, target: target),
            certificate: outcome.refutation, contradictsFlag: level.certifiedImpossible)
        return keeper.bestCost == 0 ? .trivial(witness) : .solved(witness)
    }

    // MARK: - Witness parts

    /// The dial value of `variable` in `setting`: the lens's petal count, amplitude or twist; -1 for a lens outside
    /// the setting (never in any domain). Exact; cost O(1).
    static func value(of variable: PolarVariable, in setting: PolarSetting) -> Int {
        let lens: Int = variable.lens
        switch variable.dial {
        case .petals: return lens >= 0 && lens < setting.petals.count ? setting.petals[lens] : -1
        case .amplitude: return lens >= 0 && lens < setting.amplitudes.count ? setting.amplitudes[lens] : -1
        case .twist: return lens >= 0 && lens < setting.twists.count ? setting.twists[lens] : -1
        }
    }

    /// The first move of ``PolarWaveglassPuzzle/moves(in:)`` that ``PolarWaveglassPuzzle/apply(_:to:)`` accepts from
    /// `target` and whose setting does not solve, with ``PolarWaveglassRim/physicalJudge(_:_:)``'s judgement
    /// (`PuzzleContrast.first`, research W8); nil when every accepted move still solves.
    ///
    /// Range: `target` a board of the level. Deterministic. Cost: at most 24 judgements; not counted as work.
    static func contrast(_ level: PolarWaveglassLevel, target: PolarSetting) -> PolarContrast? {
        let found: (move: PolarWaveglassPuzzle.Move, reason: PolarJudgement)? = PuzzleContrast.first(
            PolarWaveglassPuzzle(level: level), from: target,
            reason: { (setting: PolarSetting) -> PolarJudgement? in
                let judgement: PolarJudgement = PolarWaveglassRim.physicalJudge(level, setting)
                return judgement == .solved ? nil : judgement
            })
        guard let found else { return nil }
        return PolarContrast(move: found.move, reason: found.reason)
    }
}
