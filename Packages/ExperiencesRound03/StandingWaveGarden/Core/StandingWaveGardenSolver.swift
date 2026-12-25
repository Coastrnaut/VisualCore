// StandingWaveGardenSolver — feature R03-G10-02 T-R03G1002-006 (agent A) (FR-R03G1002-001 … 008; clarifications of
// both 2026-12-24 sessions; research W2 … W5, W8, W11 … W13; contract
// specs/r03-g10-02-deterministic-solver-proof-and-repl/contracts/standing-wave-garden-solver.md). The exact, budgeted
// solver of a Standing Wave Garden level: the setting of fewest dial steps from a start, the steps that reach it, the
// count of solving settings, a refutation certificate over the shared `ProductSearch` and one contrasting puzzle move
// with the judgement it earns. Modelled on Polar Waveglass's solver (R03-G09-02), with the mixed ring and line cost
// rows and steps of the shared `RingTurns.costRows(from:sizes:wraps:)` and `RingTurns.steps(from:to:sizes:wraps:)`
// (research W1): a bed's mode wraps on the ring of its allowed modes, a wall's position stops at both ends. The
// search-and-keep step (cost rows, `ProductSearch`, `CheapestSolution`, steps) is the shared `CheapestDialSearch`
// (R03-G11-02 adoption, T-R03G1102-004); the solver keeps its validation, re-judgement, moves and witness.
//
// Validation order: budget (1 … 100,000,000), then start (default the level's `startSetting`), which must be a board of
// the level (`StandingWaveGardenPuzzle.isBoard`, "board"); the first refusal throws `GardenSolverError` (reason code
// "r3-g10.solver") before any work.
//
// Variables (clarification 1, research W3): `StandingWaveGardenField.variables(level)` (the adjustable dials in garden
// order `bed0.mode`, `wall0.position`, `bed1.mode`, …), each valued by an index into `StandingWaveGardenField.domain`
// (the sorted allowed modes or positions). The setting space (at most 1,000,000 by the level rule) does not depend on
// the start; only the cost does. Constraints: seed s is constraint s, thorn t is `seeds + t`. Dead ends: at every
// prefix, the root included, `StandingWaveGardenField.firstViolation(level, prefix:)`, sound on prefixes and exact on
// full settings, so a solution is a setting the garden solves (the `certifiedImpossible` flag plays no part). The
// internal `checkAtFullDepth` variant judges only full settings (plain enumeration with the same judgement) for the
// tests' early-deciding-versus-plain check.
//
// Work: one visited node of `ProductSearch` (the root and every single assignment); when the search would visit node
// budget + 1 the result is `undecided(work:)` with the counted nodes, never a verdict. Choice (clarification 3,
// research W4): `CheapestDialSearch.run(sizes:start:wraps:budget:keepLimit:violated:)`, whose `CheapestSolution` over
// `RingTurns.costRows(from:sizes:wraps:)` from the start indices (`wraps` true for a mode, false for a wall) makes
// Σ costs `StandingWaveGardenField.dialSteps`; solutions arrive in odometer order, so the keeper's strict improvements
// of (cost, changed) keep the lexicographically least value vector among ties. Steps (clarification 4): the step's
// `RingTurns.steps(from:to:sizes:wraps:)` on domain indices, variable by variable
// in `variables` order (a mode by its ring plan, +1 on a tie; a wall all +1 or all −1), each (index, delta) mapped to
// the move of that dial (research W5). Every step is legal (a mode wraps, a wall step toward a target inside its list
// never passes an end, walls never meet) and steps commute, so the puzzle accepts each one and the step count equals
// the cost. A best setting at cost 0 (the start solves) gives `trivial` with no moves; the whole search still runs, so
// the count, work and certificate are those of the whole space. The certificate is the search's refutation when it
// holds at most 65,536 entries, else nil. The target is judged again with `firstViolation` of the full vector and with
// `physicalJudge`; should either fail, the solver answers `undecided(work:)` rather than a witness it cannot back (this
// cannot happen while `firstViolation` is exact on full settings). Contrast (clarification 6, research W8): the shared
// `PuzzleContrast.first` over `StandingWaveGardenPuzzle.moves(in: target)` with `physicalJudge`'s failing judgement
// (a wall step past an end is skipped because `apply` refuses it); nil (no contrast) when every accepted move still
// solves. The contrast judgements are not counted as work. `contradictsFlag` (research W12) is the level's
// `certifiedImpossible` on a solved or trivial result. A refusal of the shared search other than its budget refusal
// gives `undecided(work: 0)` (research W13). Never traps; integers only; no clock, no random source.
import VisualCoreSimulation

/// A refused solve request; nothing was computed.
public enum GardenSolverError: ReasonCodedError, Sendable, Equatable {
    /// The work budget is outside 1 … ``StandingWaveGardenSolver/maxBudget`` (the value found).
    case budget(Int)
    /// The start setting is refused: "board" when it is not a board of the level
    /// (``StandingWaveGardenPuzzle/isBoard(_:)``: wrong count of walls or modes, a wall position or mode outside its
    /// allowed list, or a fixed dial away from its level value).
    case start(String)

    /// The stable reason code of every solver refusal: "r3-g10.solver". Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g10.solver" }
}

/// A single puzzle move from a witness target after which the level no longer solves, and the judgement it earns.
public struct GardenContrast: Sendable, Equatable {
    /// The puzzle move from the target (one of ``StandingWaveGardenPuzzle/moves(in:)``, accepted by
    /// ``StandingWaveGardenPuzzle/apply(_:to:)``).
    public let move: StandingWaveGardenPuzzle.Move
    /// ``StandingWaveGardenField/physicalJudge(_:_:)`` of the moved setting: `seedOutsideSocket` (the seed and its
    /// exact height) or `thornSnagged` (the thorn and the swept interval); never `solved` or `impossible`.
    public let reason: GardenJudgement

    /// A contrast of the given values (not checked). Exact; cost O(1).
    public init(move: StandingWaveGardenPuzzle.Move, reason: GardenJudgement) {
        self.move = move
        self.reason = reason
    }
}

/// The proof that a level solves from a start: the setting of fewest dial steps, the steps that reach it, what the
/// search counted, a contrasting wrong step and the certificate of the whole space.
public struct GardenWitness: Sendable, Equatable {
    /// The solving setting of fewest dial steps from the start (fewest changed variables, then the lexicographically
    /// least domain-index vector on a tie); a board of the level.
    public let target: GardenSetting
    /// The steps from the start to the target: variable by variable in ``StandingWaveGardenField/variables(_:)``
    /// order, `RingTurns.steps(from:to:sizes:wraps:)` on domain indices (a mode by its ring plan, +1 on a tie; a wall
    /// all +1 or all −1). Every step is accepted by ``StandingWaveGardenPuzzle/apply(_:to:)``. Empty exactly for a
    /// trivial result.
    public let moves: [StandingWaveGardenPuzzle.Move]
    /// The number of variables whose target value differs from the start, 0 … variables (at most 9: 5 beds and
    /// 4 walls).
    public let changedVariables: Int
    /// The number of solving settings in the whole space, 1 … 1,000,000 (the shared search saturates only at 2⁶²).
    public let solutionCount: Int
    /// The visited search nodes (the root and every single assignment), 1 … the budget.
    public let work: Int
    /// The first puzzle move from the target (``StandingWaveGardenPuzzle/moves(in:)`` order) that the puzzle accepts
    /// and whose setting does not solve, with ``StandingWaveGardenField/physicalJudge(_:_:)``'s judgement; nil when
    /// every accepted single step still solves (no contrast).
    public let contrast: GardenContrast?
    /// The refutation certificate of the whole space (dead ends and solutions in odometer order); nil when it would
    /// hold more than ``StandingWaveGardenSolver/certificateLimit`` entries.
    public let certificate: ProductRefutation?
    /// True when the level is marked `certifiedImpossible` although this witness solves it (the level compiler refuses
    /// such a level).
    public let contradictsFlag: Bool

    /// A witness of the given values (not checked; ``StandingWaveGardenSolver/solve(_:start:budget:)`` produces
    /// checked ones). Exact; cost O(moves).
    public init(target: GardenSetting, moves: [StandingWaveGardenPuzzle.Move], changedVariables: Int,
                solutionCount: Int, work: Int, contrast: GardenContrast?, certificate: ProductRefutation?,
                contradictsFlag: Bool) {
        self.target = target
        self.moves = moves
        self.changedVariables = changedVariables
        self.solutionCount = solutionCount
        self.work = work
        self.contrast = contrast
        self.certificate = certificate
        self.contradictsFlag = contradictsFlag
    }

    /// The number of steps: the least step count from the start (``StandingWaveGardenField/dialSteps(_:from:to:)``),
    /// 0 … Σ over the beds of ⌊|allowed modes| / 2⌋ plus Σ over the walls of |allowed positions| − 1. Cost: O(1).
    /// Deterministic.
    public var moveCount: Int { moves.count }

    /// True when exactly one setting solves (`solutionCount` == 1). Cost: O(1). Deterministic.
    public var isUnique: Bool { solutionCount == 1 }
}

/// What a solve found. Deterministic: the same level, start and budget always give the same result.
public enum GardenSolverResult: Sendable, Equatable {
    /// The start does not solve; the witness reaches the solving setting of fewest steps.
    case solved(GardenWitness)
    /// The start already solves (being a board); the witness targets the start with no moves and 0 changed variables.
    case trivial(GardenWitness)
    /// The whole search found no solving setting; `work` is the visited node count and `certificate` the refutation
    /// (nil past ``StandingWaveGardenSolver/certificateLimit`` entries).
    case unsolvable(work: Int, certificate: ProductRefutation?)
    /// No verdict: the search would visit more nodes than the budget (`work` is the counted nodes, the budget), the
    /// shared search refused for a reason other than its budget (`work` 0), or, never expected, the full judgement
    /// did not pass the target the search chose (`work` is the work spent).
    case undecided(work: Int)
}

/// The exact, budgeted solver of Standing Wave Garden levels (see the file header for the rules).
public enum StandingWaveGardenSolver {
    /// The default work budget: 4,000,000 visited search nodes (every legal level, at most 1,000,000 settings with
    /// every domain at least 2 values, needs fewer than 1 + 2 · 1,000,000 without pruning).
    public static let defaultBudget: Int = 4_000_000
    /// The largest accepted work budget: 100,000,000 visited search nodes.
    public static let maxBudget: Int = 100_000_000
    /// The most certificate entries (dead ends plus solutions) kept: 65,536.
    public static let certificateLimit: Int = 65_536

    /// Solves `level` from `start` (default: the level's `startSetting`) within `budget` visited search nodes.
    ///
    /// Range: `budget` 1 … ``maxBudget``; `start` a board of the level (``StandingWaveGardenPuzzle/isBoard(_:)``).
    /// Deterministic and identical on every platform (integer table, fixed search order). Cost: at most `budget`
    /// nodes (every legal level fewer than 2,000,001 without pruning), each one
    /// ``StandingWaveGardenField/firstViolation(_:prefix:)``, plus one full judgement of the target and at most 18
    /// judgements for the contrast; the certificate holds at most 65,536 entries.
    /// - Throws: ``GardenSolverError/budget(_:)`` for a budget out of range, then ``GardenSolverError/start(_:)``
    ///   ("board") for a start setting that is not a board of the level.
    public static func solve(_ level: StandingWaveGardenLevel, start: GardenSetting? = nil,
                             budget: Int = defaultBudget) throws(GardenSolverError) -> GardenSolverResult {
        try solve(level, start: start, budget: budget, checkAtFullDepth: false)
    }

    /// The solve of ``solve(_:start:budget:)``, or with `checkAtFullDepth` the same search with every constraint
    /// judged only once all variables are set (plain enumeration; for the tests' early-deciding-versus-plain check).
    ///
    /// Both modes give the same kind, target, moves, changed variables, solution count and contrast; work and
    /// certificate differ (plain enumeration never cuts a branch early). Range, throws, cost and determinism: as
    /// `solve`.
    static func solve(_ level: StandingWaveGardenLevel, start: GardenSetting?, budget: Int,
                      checkAtFullDepth: Bool) throws(GardenSolverError) -> GardenSolverResult {
        guard budget >= 1 && budget <= maxBudget else { throw .budget(budget) }
        let origin: GardenSetting = start ?? level.startSetting
        guard StandingWaveGardenPuzzle(level: level).isBoard(origin) else { throw .start("board") }

        let variables: [GardenDial] = StandingWaveGardenField.variables(level)
        var sizes: [Int] = []
        var startValues: [Int] = []
        var wraps: [Bool] = []
        sizes.reserveCapacity(variables.count)
        startValues.reserveCapacity(variables.count)
        wraps.reserveCapacity(variables.count)
        for variable in variables {
            let options: [Int] = StandingWaveGardenField.domain(level, variable)
            // A board holds every mode and every wall position in its allowed list, so a missing entry can only come
            // from a start that is not a board.
            guard let startIndex = options.firstIndex(of: value(of: variable, in: origin)) else {
                throw .start("board")
            }
            sizes.append(options.count)
            startValues.append(startIndex)
            wraps.append(wrapsAround(variable))
        }
        // The shared search-and-keep step (R03-G11-02 adoption). Lengths agree, sizes are ≥ 1 and every start index
        // lies in its domain, so the cost rows exist and the step does not answer nil.
        let variableCount: Int = variables.count
        let found: CheapestDialOutcome?
        do {
            found = try CheapestDialSearch.run(
                sizes: sizes, start: startValues, wraps: wraps, budget: budget, keepLimit: certificateLimit,
                violated: { (prefix: [Int]) -> Int? in
                    if checkAtFullDepth && prefix.count < variableCount { return nil }
                    return StandingWaveGardenField.firstViolation(level, prefix: prefix)
                })
        } catch {
            // Domains hold 2 … 93 values, at most 9 variables, and budget and keep limit are in range, so only a
            // budget the shared search refuses is expected here; any other refusal gives no verdict (never a trap).
            switch error {
            case .budget: throw .budget(budget)
            default: return .undecided(work: 0)
            }
        }
        guard let found else { throw .start("board") }
        let outcome: ProductSearchOutcome = found.search
        if !outcome.finished { return .undecided(work: outcome.work) }
        guard let best = found.best else {
            return .unsolvable(work: outcome.work, certificate: outcome.refutation)
        }
        guard StandingWaveGardenField.firstViolation(level, prefix: best) == nil,
              let target = StandingWaveGardenField.setting(level, values: best),
              StandingWaveGardenField.physicalJudge(level, target) == .solved,
              let steps = found.steps else {
            return .undecided(work: outcome.work)
        }
        var moves: [StandingWaveGardenPuzzle.Move] = []
        moves.reserveCapacity(steps.count)
        for step in steps {
            moves.append(StandingWaveGardenPuzzle.Move(dial: variables[step.index], direction: step.delta))
        }
        let witness: GardenWitness = GardenWitness(
            target: target, moves: moves, changedVariables: found.bestChanged,
            solutionCount: outcome.solutionCount, work: outcome.work, contrast: contrast(level, target: target),
            certificate: outcome.refutation, contradictsFlag: level.certifiedImpossible)
        return found.bestCost == 0 ? .trivial(witness) : .solved(witness)
    }

    // MARK: - Witness parts

    /// The dial value of `variable` in `setting`: the bed's mode or the wall's position; -1 for a bed or wall outside
    /// the setting (never in any domain). Exact; cost O(1).
    static func value(of variable: GardenDial, in setting: GardenSetting) -> Int {
        switch variable {
        case let .mode(bed): return bed >= 0 && bed < setting.modes.count ? setting.modes[bed] : -1
        case let .wall(index): return index >= 0 && index < setting.walls.count ? setting.walls[index] : -1
        }
    }

    /// Whether `variable` moves on a ring (`RingTurns` `wraps`): true for a bed's mode (cyclic over its allowed
    /// modes), false for a wall's position (stops at both ends of its allowed positions). Exact; cost O(1).
    static func wrapsAround(_ variable: GardenDial) -> Bool {
        switch variable {
        case .mode: return true
        case .wall: return false
        }
    }

    /// The first move of ``StandingWaveGardenPuzzle/moves(in:)`` that ``StandingWaveGardenPuzzle/apply(_:to:)``
    /// accepts from `target` and whose setting does not solve, with ``StandingWaveGardenField/physicalJudge(_:_:)``'s
    /// judgement (`PuzzleContrast.first`, research W8); nil when every accepted move still solves. A wall step past an
    /// end is refused by `apply` and so skipped.
    ///
    /// Range: `target` a board of the level. Deterministic. Cost: at most 18 judgements; not counted as work.
    static func contrast(_ level: StandingWaveGardenLevel, target: GardenSetting) -> GardenContrast? {
        let found: (move: StandingWaveGardenPuzzle.Move, reason: GardenJudgement)? = PuzzleContrast.first(
            StandingWaveGardenPuzzle(level: level), from: target,
            reason: { (setting: GardenSetting) -> GardenJudgement? in
                let judgement: GardenJudgement = StandingWaveGardenField.physicalJudge(level, setting)
                return judgement == .solved ? nil : judgement
            })
        guard let found else { return nil }
        return GardenContrast(move: found.move, reason: found.reason)
    }
}
