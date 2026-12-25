// SinewaveSculptorSolver — feature R03-G11-02 T-R03G1102-007 (agent B) (FR-R03G1102-001 … 008, 011, 013;
// clarifications of both 2026-12-25 sessions; research S1, S3 … S5, S8, S11 … S13; contract
// specs/r03-g11-02-deterministic-solver-proof-and-repl/contracts/sinewave-sculptor-solver.md). The exact, budgeted
// solver of a Sinewave Sculptor level: the setting of fewest dial steps from a start, the steps that reach it, the
// count of solving settings, a refutation certificate over the shared `ProductSearch` and one contrasting puzzle move
// with the judgement it earns. Modelled on Standing Wave Garden's solver (R03-G10-02), over the lifted, game-free
// `CheapestDialSearch.run` (research S1), which composes the mixed ring and line cost rows and steps of the shared
// `RingTurns`, the shared `CheapestSolution` keeper and `ProductSearch`: a harmonic's phase wraps on the ring of its
// allowed phases, its amplitude stops at both ends of its allowed amplitudes.
//
// Validation order: budget (1 … 100,000,000), then start (default the level's `startSetting`), which must be a board of
// the level (`SinewaveSculptorPuzzle.isBoard`, "board"); the first refusal throws `SculptorSolverError` (reason code
// "r3-g11.solver") before any work.
//
// Variables (clarification 1, research S3): `SinewaveSculptorLoop.variables(level)` (the adjustable dials in harmonic
// order `harmonic0.amplitude`, `harmonic0.phase`, `harmonic1.amplitude`, …), each valued by an index into
// `SinewaveSculptorLoop.domain` (the sorted allowed amplitudes or phases). The setting space (at most 1,000,000 by the
// level rule) does not depend on the start; only the cost does. Constraints: constraint 0 is the windows in order,
// constraint 1 + v is void v. Dead ends: at every prefix, the root included,
// `SinewaveSculptorLoop.firstViolation(level, prefix:)`, sound on prefixes (the windows over reach boxes) and exact on
// full settings (windows first, then the voids in stored order), so a solution is a setting the loop solves (the `certifiedImpossible` flag plays no part). The
// internal `checkAtFullDepth` variant judges only full settings (plain enumeration with the same judgement) for the
// tests' early-deciding-versus-plain check.
//
// Work: one visited node of `ProductSearch` (the root and every single assignment); when the search would visit node
// budget + 1 the result is `undecided(work:)` with the counted nodes, never a verdict. Choice (clarification 3,
// research S4): the shared keeper over `RingTurns.costRows(from:sizes:wraps:)` from the start indices (`wraps` true
// for a phase, false for an amplitude), so Σ costs is `SinewaveSculptorLoop.dialSteps`; solutions arrive in odometer
// order, so the keeper's strict improvements of (cost, changed) keep the lexicographically least value vector among
// ties. Steps (clarification 4): `RingTurns.steps(from:to:sizes:wraps:)` on domain indices, variable by variable in
// `variables` order (a phase by its ring plan, +1 on a tie; an amplitude all +1 or all −1), each (index, delta) mapped
// to the move of that dial (research S5). Every step is legal (a phase wraps, an amplitude step toward a target inside
// its list never passes an end) and steps of different dials commute, so the puzzle accepts each one and the step
// count equals the cost. A best setting at cost 0 (the start solves) gives `trivial` with no moves; the whole search
// still runs, so the count, work and certificate are those of the whole space. The certificate is the search's
// refutation when it holds at most 65,536 entries, else nil. The target is judged again with `firstViolation` of the
// full vector and with `physicalJudge`; should either fail, the solver answers `undecided(work:)` rather than a witness
// it cannot back (this cannot happen while `firstViolation` is exact on full settings). Contrast (clarification 6,
// research S8): the shared `PuzzleContrast.first` over `SinewaveSculptorPuzzle.moves(in: target)` with
// `physicalJudge`'s failing judgement (an amplitude step past an end is skipped because `apply` refuses it); nil (no
// contrast) when every accepted move still solves. The contrast judgements are not counted as work. `contradictsFlag`
// (research S12) is the level's `certifiedImpossible` on a solved or trivial result. A nil from the shared step (cost
// rows undefined, only for a start that is not a board) throws "board"; a refusal of the shared search other than its
// budget refusal gives `undecided(work: 0)` (research S13). Never traps; integers only; no clock, no random source.
import VisualCoreSimulation

/// A refused solve request; nothing was computed.
public enum SculptorSolverError: ReasonCodedError, Sendable, Equatable {
    /// The work budget is outside 1 … ``SinewaveSculptorSolver/maxBudget`` (the value found).
    case budget(Int)
    /// The start setting is refused: "board" when it is not a board of the level
    /// (``SinewaveSculptorPuzzle/isBoard(_:)``: wrong count of amplitudes or phases, an amplitude or phase outside its
    /// allowed list, or a fixed dial away from its level value).
    case start(String)

    /// The stable reason code of every solver refusal: "r3-g11.solver". Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g11.solver" }
}

/// A single puzzle move from a witness target after which the level no longer solves, and the judgement it earns.
public struct SculptorContrast: Sendable, Equatable {
    /// The puzzle move from the target (one of ``SinewaveSculptorPuzzle/moves(in:)``, accepted by
    /// ``SinewaveSculptorPuzzle/apply(_:to:)``).
    public let move: SinewaveSculptorPuzzle.Move
    /// ``SinewaveSculptorLoop/physicalJudge(_:_:)`` of the moved setting: `missedWindow` (the most windows any start
    /// meets in order) or `voidTouched` (the first touched void and its first touching edge); never `solved` or
    /// `impossible`.
    public let reason: LoopJudgement

    /// A contrast of the given values (not checked). Exact; cost O(1).
    public init(move: SinewaveSculptorPuzzle.Move, reason: LoopJudgement) {
        self.move = move
        self.reason = reason
    }
}

/// The proof that a level solves from a start: the setting of fewest dial steps, the steps that reach it, what the
/// search counted, a contrasting wrong step and the certificate of the whole space.
public struct SculptorWitness: Sendable, Equatable {
    /// The solving setting of fewest dial steps from the start (fewest changed variables, then the lexicographically
    /// least domain-index vector on a tie); a board of the level.
    public let target: LoopSetting
    /// The steps from the start to the target: variable by variable in ``SinewaveSculptorLoop/variables(_:)`` order,
    /// `RingTurns.steps(from:to:sizes:wraps:)` on domain indices (a phase by its ring plan, +1 on a tie; an amplitude
    /// all +1 or all −1). Every step is accepted by ``SinewaveSculptorPuzzle/apply(_:to:)``. Empty exactly for a
    /// trivial result.
    public let moves: [SinewaveSculptorPuzzle.Move]
    /// The number of variables whose target value differs from the start, 0 … variables (at most 12: an amplitude
    /// and a phase for each of 6 harmonics).
    public let changedVariables: Int
    /// The number of solving settings in the whole space, 1 … 1,000,000 (the shared search saturates only at 2⁶²).
    public let solutionCount: Int
    /// The visited search nodes (the root and every single assignment), 1 … the budget.
    public let work: Int
    /// The first puzzle move from the target (``SinewaveSculptorPuzzle/moves(in:)`` order) that the puzzle accepts
    /// and whose setting does not solve, with ``SinewaveSculptorLoop/physicalJudge(_:_:)``'s judgement; nil when
    /// every accepted single step still solves (no contrast).
    public let contrast: SculptorContrast?
    /// The refutation certificate of the whole space (dead ends and solutions in odometer order); nil when it would
    /// hold more than ``SinewaveSculptorSolver/certificateLimit`` entries.
    public let certificate: ProductRefutation?
    /// True when the level is marked `certifiedImpossible` although this witness solves it (the level compiler refuses
    /// such a level).
    public let contradictsFlag: Bool

    /// A witness of the given values (not checked; ``SinewaveSculptorSolver/solve(_:start:budget:)`` produces
    /// checked ones). Exact; cost O(moves).
    public init(target: LoopSetting, moves: [SinewaveSculptorPuzzle.Move], changedVariables: Int,
                solutionCount: Int, work: Int, contrast: SculptorContrast?, certificate: ProductRefutation?,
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

    /// The number of steps: the least step count from the start (``SinewaveSculptorLoop/dialSteps(_:from:to:)``),
    /// 0 … Σ over the harmonics of |allowed amplitudes| − 1 plus ⌊|allowed phases| / 2⌋. Cost: O(1). Deterministic.
    public var moveCount: Int { moves.count }

    /// True when exactly one setting solves (`solutionCount` == 1). Cost: O(1). Deterministic.
    public var isUnique: Bool { solutionCount == 1 }
}

/// What a solve found. Deterministic: the same level, start and budget always give the same result.
public enum SculptorSolverResult: Sendable, Equatable {
    /// The start does not solve; the witness reaches the solving setting of fewest steps.
    case solved(SculptorWitness)
    /// The start already solves (being a board); the witness targets the start with no moves and 0 changed variables.
    case trivial(SculptorWitness)
    /// The whole search found no solving setting; `work` is the visited node count and `certificate` the refutation
    /// (nil past ``SinewaveSculptorSolver/certificateLimit`` entries).
    case unsolvable(work: Int, certificate: ProductRefutation?)
    /// No verdict: the search would visit more nodes than the budget (`work` is the counted nodes, the budget), the
    /// shared search refused for a reason other than its budget (`work` 0), or, never expected, the full judgement
    /// did not pass the target the search chose (`work` is the work spent).
    case undecided(work: Int)
}

/// The exact, budgeted solver of Sinewave Sculptor levels (see the file header for the rules).
public enum SinewaveSculptorSolver {
    /// The default work budget: 4,000,000 visited search nodes (every legal level, at most 1,000,000 settings with
    /// every domain at least 2 values, needs fewer than 1 + 2 · 1,000,000 without pruning).
    public static let defaultBudget: Int = 4_000_000
    /// The largest accepted work budget: 100,000,000 visited search nodes.
    public static let maxBudget: Int = 100_000_000
    /// The most certificate entries (dead ends plus solutions) kept: 65,536.
    public static let certificateLimit: Int = 65_536

    /// Solves `level` from `start` (default: the level's `startSetting`) within `budget` visited search nodes.
    ///
    /// Range: `budget` 1 … ``maxBudget``; `start` a board of the level (``SinewaveSculptorPuzzle/isBoard(_:)``).
    /// Deterministic and identical on every platform (integer table, fixed search order). Cost: at most `budget`
    /// nodes (every legal level fewer than 2,000,001 without pruning), each one
    /// ``SinewaveSculptorLoop/firstViolation(_:prefix:)``, plus one full judgement of the target and at most 24
    /// judgements for the contrast; the certificate holds at most 65,536 entries.
    /// - Throws: ``SculptorSolverError/budget(_:)`` for a budget out of range, then ``SculptorSolverError/start(_:)``
    ///   ("board") for a start setting that is not a board of the level.
    public static func solve(_ level: SinewaveSculptorLevel, start: LoopSetting? = nil,
                             budget: Int = defaultBudget) throws(SculptorSolverError) -> SculptorSolverResult {
        try solve(level, start: start, budget: budget, checkAtFullDepth: false)
    }

    /// The solve of ``solve(_:start:budget:)``, or with `checkAtFullDepth` the same search with every constraint
    /// judged only once all variables are set (plain enumeration; for the tests' early-deciding-versus-plain check).
    ///
    /// Both modes give the same kind, target, moves, changed variables, solution count and contrast; work and
    /// certificate differ (plain enumeration never cuts a branch early). Range, throws, cost and determinism: as
    /// `solve`.
    static func solve(_ level: SinewaveSculptorLevel, start: LoopSetting?, budget: Int,
                      checkAtFullDepth: Bool) throws(SculptorSolverError) -> SculptorSolverResult {
        guard budget >= 1 && budget <= maxBudget else { throw .budget(budget) }
        let origin: LoopSetting = start ?? level.startSetting
        guard SinewaveSculptorPuzzle(level: level).isBoard(origin) else { throw .start("board") }

        let variables: [LoopDial] = SinewaveSculptorLoop.variables(level)
        var sizes: [Int] = []
        var startValues: [Int] = []
        var wraps: [Bool] = []
        sizes.reserveCapacity(variables.count)
        startValues.reserveCapacity(variables.count)
        wraps.reserveCapacity(variables.count)
        for variable in variables {
            let options: [Int] = SinewaveSculptorLoop.domain(level, variable)
            // A board holds every amplitude and every phase in its allowed list, so a missing entry can only come from
            // a start that is not a board.
            guard let startIndex = options.firstIndex(of: value(of: variable, in: origin)) else {
                throw .start("board")
            }
            sizes.append(options.count)
            startValues.append(startIndex)
            wraps.append(wrapsAround(variable))
        }

        let variableCount: Int = variables.count
        let found: CheapestDialOutcome?
        do {
            found = try CheapestDialSearch.run(
                sizes: sizes, start: startValues, wraps: wraps, budget: budget, keepLimit: certificateLimit,
                violated: { (prefix: [Int]) -> Int? in
                    if checkAtFullDepth && prefix.count < variableCount { return nil }
                    return SinewaveSculptorLoop.firstViolation(level, prefix: prefix)
                })
        } catch {
            // Domains hold 2 … 24 values, at most 12 variables, and budget and keep limit are in range, so only a
            // budget the shared search refuses is expected here; any other refusal gives no verdict (never a trap).
            switch error {
            case .budget: throw .budget(budget)
            default: return .undecided(work: 0)
            }
        }
        // Lengths agree, sizes are ≥ 1 and every start index lies in its domain, so the cost rows exist.
        guard let outcome = found else { throw .start("board") }
        if !outcome.search.finished { return .undecided(work: outcome.search.work) }
        guard let best = outcome.best else {
            return .unsolvable(work: outcome.search.work, certificate: outcome.search.refutation)
        }
        guard SinewaveSculptorLoop.firstViolation(level, prefix: best) == nil,
              let target = SinewaveSculptorLoop.setting(level, values: best),
              SinewaveSculptorLoop.physicalJudge(level, target) == .solved,
              let steps = outcome.steps else {
            return .undecided(work: outcome.search.work)
        }
        var moves: [SinewaveSculptorPuzzle.Move] = []
        moves.reserveCapacity(steps.count)
        for step in steps {
            moves.append(SinewaveSculptorPuzzle.Move(dial: variables[step.index], direction: step.delta))
        }
        let witness: SculptorWitness = SculptorWitness(
            target: target, moves: moves, changedVariables: outcome.bestChanged,
            solutionCount: outcome.search.solutionCount, work: outcome.search.work,
            contrast: contrast(level, target: target), certificate: outcome.search.refutation,
            contradictsFlag: level.certifiedImpossible)
        return outcome.bestCost == 0 ? .trivial(witness) : .solved(witness)
    }

    // MARK: - Witness parts

    /// The dial value of `variable` in `setting`: the harmonic's amplitude or phase; -1 for a harmonic outside the
    /// setting (never in any domain). Exact; cost O(1).
    static func value(of variable: LoopDial, in setting: LoopSetting) -> Int {
        switch variable {
        case let .amplitude(harmonic):
            return harmonic >= 0 && harmonic < setting.amplitudes.count ? setting.amplitudes[harmonic] : -1
        case let .phase(harmonic):
            return harmonic >= 0 && harmonic < setting.phases.count ? setting.phases[harmonic] : -1
        }
    }

    /// Whether `variable` moves on a ring (`RingTurns` `wraps`): true for a phase (cyclic over its allowed phases),
    /// false for an amplitude (stops at both ends of its allowed amplitudes). Exact; cost O(1).
    static func wrapsAround(_ variable: LoopDial) -> Bool {
        switch variable {
        case .phase: return true
        case .amplitude: return false
        }
    }

    /// The first move of ``SinewaveSculptorPuzzle/moves(in:)`` that ``SinewaveSculptorPuzzle/apply(_:to:)`` accepts
    /// from `target` and whose setting does not solve, with ``SinewaveSculptorLoop/physicalJudge(_:_:)``'s judgement
    /// (`PuzzleContrast.first`, research S8); nil when every accepted move still solves. An amplitude step past an end
    /// is refused by `apply` and so skipped.
    ///
    /// Range: `target` a board of the level. Deterministic. Cost: at most 24 judgements; not counted as work.
    static func contrast(_ level: SinewaveSculptorLevel, target: LoopSetting) -> SculptorContrast? {
        let found: (move: SinewaveSculptorPuzzle.Move, reason: LoopJudgement)? = PuzzleContrast.first(
            SinewaveSculptorPuzzle(level: level), from: target,
            reason: { (setting: LoopSetting) -> LoopJudgement? in
                let judgement: LoopJudgement = SinewaveSculptorLoop.physicalJudge(level, setting)
                return judgement == .solved ? nil : judgement
            })
        guard let found else { return nil }
        return SculptorContrast(move: found.move, reason: found.reason)
    }
}
