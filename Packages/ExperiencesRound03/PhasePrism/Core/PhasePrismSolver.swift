// PhasePrismSolver — feature R03-G08-02 (agent A) (FR-R03G0802-001 … 008, 011; clarifications 1 … 8 and the clarify
// session; research P1 … P5, P8, P10 … P12; contract
// specs/r03-g08-02-deterministic-solver-proof-and-repl/contracts/phase-prism-solver.md). The exact, budgeted solver
// of a Phase Prism level: the setting of fewest dial turns from a start, the turns that reach it, the count of solving
// settings, a refutation certificate over the shared `ProductSearch` and one contrasting puzzle move with the
// judgement it earns. Modelled on Bessel Fountain's solver (R03-G07-02).
//
// Validation order (FR-R03G0802-011): budget (1 … 100,000,000), then start (default the level's `startSetting`), which
// must be a board of the level (`PhasePrismPuzzle.isBoard`, "board"); the first refusal throws `PrismSolverError`
// (reason code "r3-g08.solver") before any work.
//
// Variables (clarification 1, research P2): `PhasePrismCrystal.variables(level)` (adjustable harmonics in packet
// order, then adjustable chambers by layer, then lane), each valued by an index into `PhasePrismCrystal.domain`
// ([0, 1, 2, 3] for a chamber, the sorted allowed list for a packet). The setting space (at most 1,000,000 by the
// level rule) does not depend on the start; only the cost does. Constraints (clarification 2): constraint p is packet
// p. Dead ends: at every prefix, the root included, `PhasePrismCrystal.firstViolation(level, prefix:)`, sound on
// prefixes and exact on full settings, so a solution is a setting the light solves (the `certifiedImpossible` flag
// plays no part). The internal `checkAtFullDepth` variant judges only full settings (plain enumeration with the same
// judgement) for the tests' early-deciding-versus-plain check.
//
// Work (FR-R03G0802-005): one visited node of `ProductSearch` (the root and every single assignment); when the search
// would visit node budget + 1 the result is `undecided(work:)` with the counted nodes, never a verdict. Choice
// (clarification 3, research P3): the shared `CheapestSolution` with `costs[p][v] = RingTurns.distance(startIndex[p],
// v, |domain p|)`, so Σ costs is `PhasePrismCrystal.dialSteps`; solutions arrive in odometer order, so the keeper's
// strict improvements of (cost, changed) keep the lexicographically least value vector among ties. Turns
// (clarification 4, research P4): variable by variable in `variables` order, `RingTurns.plan`'s delta on domain
// indices repeated its count (+1 on a tie). Every turn is legal and turns commute, so the puzzle accepts each one and
// the turn count equals the cost. A best setting at cost 0 (the start solves) gives `trivial` with no turns; the whole
// search still runs, so the count, work and certificate are those of the whole space. The certificate is the search's
// refutation when it holds at most 65,536 entries, else nil. The target is judged again with `firstViolation` of the
// full vector and with `physicalJudge`; should either fail, the solver answers `undecided(work:)` rather than a witness
// it cannot back (this cannot happen while `firstViolation` is exact on full settings). Contrast (clarification 6,
// research P8): the shared `PuzzleContrast.first` over `PhasePrismPuzzle.moves(in: target)` with `physicalJudge`'s
// failing judgement; nil (noContrast) when every accepted move still solves. The contrast judgements are not counted
// as work. `contradictsFlag` (research P12) is the level's `certifiedImpossible` on a solved or trivial result; the
// level's move budget is not read. Integers only; no clock, no random source.
import VisualCoreMath
import VisualCoreSimulation

/// A refused solve request; nothing was computed.
public enum PrismSolverError: ReasonCodedError, Sendable, Equatable {
    /// The work budget is outside 1 … ``PhasePrismSolver/maxBudget`` (the value found).
    case budget(Int)
    /// The start setting is refused: "board" when it is not a board of the level (``PhasePrismPuzzle/isBoard(_:)``:
    /// wrong phase or harmonic count, a moved fixed chamber, an adjustable phase outside 0 … 3, or a harmonic outside
    /// its packet's allowed list).
    case start(String)

    /// The stable reason code of every solver refusal: "r3-g08.solver". Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g08.solver" }
}

/// A single puzzle move from a witness target after which the level no longer solves, and the judgement it earns.
public struct PrismContrast: Sendable, Equatable {
    /// The puzzle move from the target (one of ``PhasePrismPuzzle/moves(in:)``, accepted by
    /// ``PhasePrismPuzzle/apply(_:to:)``).
    public let move: PrismMove
    /// ``PhasePrismCrystal/physicalJudge(_:_:)`` of the moved setting: `beadDim` or `trapLit` with the exact
    /// intensity (never `solved` or `impossible`).
    public let reason: PrismJudgement

    /// A contrast of the given values (not checked). Exact; cost O(1).
    public init(move: PrismMove, reason: PrismJudgement) {
        self.move = move
        self.reason = reason
    }
}

/// The proof that a level solves from a start: the setting of fewest turns, the turns that reach it, what the search
/// counted, a contrasting wrong turn and the certificate of the whole space.
public struct PrismWitness: Sendable, Equatable {
    /// The solving setting of fewest dial turns from the start (fewest changed variables, then the lexicographically
    /// least domain-index vector on a tie); a board of the level.
    public let target: PrismSetting
    /// The turns from the start to the target: variable by variable in ``PhasePrismCrystal/variables(_:)`` order,
    /// `RingTurns.plan`'s delta on domain indices repeated its count (+1 on a tie). Every turn is accepted by
    /// ``PhasePrismPuzzle/apply(_:to:)``. Empty exactly for a trivial result.
    public let moves: [PrismMove]
    /// The number of variables whose target value differs from the start, 0 … variables (at most 3 + 8 = 11).
    public let changedVariables: Int
    /// The number of solving settings in the whole space, 1 … 1,000,000 (the shared search saturates only at 2⁶²).
    public let solutionCount: Int
    /// The visited search nodes (the root and every single assignment), 1 … the budget.
    public let work: Int
    /// The first puzzle move from the target (``PhasePrismPuzzle/moves(in:)`` order) that the puzzle accepts and
    /// whose setting does not solve, with ``PhasePrismCrystal/physicalJudge(_:_:)``'s judgement; nil when every
    /// accepted single turn still solves (noContrast).
    public let contrast: PrismContrast?
    /// The refutation certificate of the whole space (dead ends and solutions in odometer order); nil when it would
    /// hold more than ``PhasePrismSolver/certificateLimit`` entries.
    public let certificate: ProductRefutation?
    /// True when the level is marked `certifiedImpossible` although this witness solves it (the flag is false; the
    /// level compiler refuses such a level).
    public let contradictsFlag: Bool

    /// A witness of the given values (not checked; ``PhasePrismSolver/solve(_:start:budget:)`` produces checked ones).
    /// Exact; cost O(moves).
    public init(target: PrismSetting, moves: [PrismMove], changedVariables: Int, solutionCount: Int, work: Int,
                contrast: PrismContrast?, certificate: ProductRefutation?, contradictsFlag: Bool) {
        self.target = target
        self.moves = moves
        self.changedVariables = changedVariables
        self.solutionCount = solutionCount
        self.work = work
        self.contrast = contrast
        self.certificate = certificate
        self.contradictsFlag = contradictsFlag
    }

    /// The number of turns: the least turn count from the start (``PhasePrismCrystal/dialSteps(_:from:to:)``),
    /// 0 … 3 · 2 + 8 · 2 = 22. Cost: O(1). Deterministic.
    public var moveCount: Int { moves.count }

    /// True when exactly one setting solves (`solutionCount` == 1). Cost: O(1). Deterministic.
    public var isUnique: Bool { solutionCount == 1 }
}

/// What a solve found. Deterministic: the same level, start and budget always give the same result.
public enum PrismSolverResult: Sendable, Equatable {
    /// The start does not solve; the witness reaches the solving setting of fewest turns.
    case solved(PrismWitness)
    /// The start already solves (being a board); the witness targets the start with no turns and 0 changed variables.
    case trivial(PrismWitness)
    /// The whole search found no solving setting; `work` is the visited node count and `certificate` the refutation
    /// (nil past ``PhasePrismSolver/certificateLimit`` entries).
    case unsolvable(work: Int, certificate: ProductRefutation?)
    /// No verdict: the search would visit more nodes than the budget (`work` is the counted nodes, the budget), or,
    /// never expected, the full judgement did not pass the target the search chose (`work` is the work spent).
    case undecided(work: Int)
}

/// The exact, budgeted solver of Phase Prism levels (see the file header for the rules).
public enum PhasePrismSolver {
    /// The default work budget: 4,000,000 visited search nodes (every legal level, at most 1,000,000 settings with
    /// every domain at least 2 values, needs fewer than 1 + 2 · 1,000,000 without pruning).
    public static let defaultBudget: Int = 4_000_000
    /// The largest accepted work budget: 100,000,000 visited search nodes.
    public static let maxBudget: Int = 100_000_000
    /// The most certificate entries (dead ends plus solutions) kept: 65,536.
    public static let certificateLimit: Int = 65_536

    /// Solves `level` from `start` (default: the level's `startSetting`) within `budget` visited search nodes.
    ///
    /// Range: `budget` 1 … ``maxBudget``; `start` a board of the level (``PhasePrismPuzzle/isBoard(_:)``).
    /// Deterministic and identical on every platform (integer optics, fixed search order). Cost: at most `budget`
    /// nodes (every legal level fewer than 2,000,001 without pruning), each one
    /// ``PhasePrismCrystal/firstViolation(_:prefix:)``, plus one full judgement of the target and at most 22
    /// judgements for the contrast; the certificate holds at most 65,536 entries.
    /// - Throws: ``PrismSolverError/budget(_:)`` for a budget out of range, then ``PrismSolverError/start(_:)``
    ///   ("board") for a start setting that is not a board of the level.
    public static func solve(_ level: PhasePrismLevel, start: PrismSetting? = nil,
                             budget: Int = defaultBudget) throws(PrismSolverError) -> PrismSolverResult {
        try solve(level, start: start, budget: budget, checkAtFullDepth: false)
    }

    /// The solve of ``solve(_:start:budget:)``, or with `checkAtFullDepth` the same search with every packet judged
    /// only once all variables are set (plain enumeration; for the tests' early-deciding-versus-plain check).
    ///
    /// Both modes give the same kind, target, turns, changed variables, solution count and contrast; work and
    /// certificate differ (plain enumeration never cuts a branch early). Range, throws, cost and determinism: as
    /// `solve`.
    static func solve(_ level: PhasePrismLevel, start: PrismSetting?, budget: Int,
                      checkAtFullDepth: Bool) throws(PrismSolverError) -> PrismSolverResult {
        guard budget >= 1 && budget <= maxBudget else { throw .budget(budget) }
        let origin: PrismSetting = start ?? level.startSetting
        let puzzle: PhasePrismPuzzle = PhasePrismPuzzle(level: level)
        guard puzzle.isBoard(origin) else { throw .start("board") }

        let variables: [PrismVariable] = PhasePrismCrystal.variables(level)
        var sizes: [Int] = []
        var startValues: [Int] = []
        var costs: [[Int]] = []
        sizes.reserveCapacity(variables.count)
        startValues.reserveCapacity(variables.count)
        costs.reserveCapacity(variables.count)
        for variable in variables {
            let options: [Int] = PhasePrismCrystal.domain(level, variable)
            // A board's phase lies in 0 … 3 and its harmonic in the allowed list, so a missing entry can only come
            // from a start that is not a board.
            guard let startIndex = options.firstIndex(of: value(of: variable, in: origin)) else {
                throw .start("board")
            }
            var row: [Int] = []
            row.reserveCapacity(options.count)
            for index in 0..<options.count {
                row.append(RingTurns.distance(from: startIndex, to: index, count: options.count))
            }
            sizes.append(options.count)
            startValues.append(startIndex)
            costs.append(row)
        }

        var keeper: CheapestSolution = CheapestSolution(start: startValues, costs: costs)
        let variableCount: Int = variables.count
        let outcome: ProductSearchOutcome
        do {
            outcome = try ProductSearch.run(
                domainSizes: sizes, budget: budget, keepLimit: certificateLimit,
                violated: { (prefix: [Int]) -> Int? in
                    if checkAtFullDepth && prefix.count < variableCount { return nil }
                    return PhasePrismCrystal.firstViolation(level, prefix: prefix)
                },
                onSolution: { (values: [Int]) -> Void in _ = keeper.record(values) })
        } catch {
            // Domains hold 2 … 4 values, at most 11 variables, and budget and keep limit are in range, so only a
            // budget the shared search refuses could arrive here; it is reported as this solver's budget refusal.
            switch error {
            case .budget: throw .budget(budget)
            default: preconditionFailure("validated search inputs refused: \(error)")
            }
        }
        if !outcome.finished { return .undecided(work: outcome.work) }
        guard let best = keeper.best else {
            return .unsolvable(work: outcome.work, certificate: outcome.refutation)
        }
        guard PhasePrismCrystal.firstViolation(level, prefix: best) == nil,
              let target = PhasePrismCrystal.setting(level, values: best),
              PhasePrismCrystal.physicalJudge(level, target) == .solved else {
            return .undecided(work: outcome.work)
        }
        let witness: PrismWitness = PrismWitness(
            target: target, moves: moves(variables: variables, sizes: sizes, from: startValues, to: best),
            changedVariables: keeper.bestChanged, solutionCount: outcome.solutionCount, work: outcome.work,
            contrast: contrast(level, target: target), certificate: outcome.refutation,
            contradictsFlag: level.certifiedImpossible)
        return keeper.bestCost == 0 ? .trivial(witness) : .solved(witness)
    }

    // MARK: - Witness parts

    /// The dial value of `variable` in `setting`: the packet's harmonic or the chamber's phase; -1 for an index
    /// outside the setting (never in any domain). Exact; cost O(1).
    static func value(of variable: PrismVariable, in setting: PrismSetting) -> Int {
        switch variable {
        case let .harmonic(packet):
            return packet >= 0 && packet < setting.harmonics.count ? setting.harmonics[packet] : -1
        case let .chamber(chamber):
            return chamber >= 0 && chamber < setting.phases.count ? setting.phases[chamber] : -1
        }
    }

    /// The turns from domain-index vector `start` to `target` (research P4): for each variable in order,
    /// `RingTurns.plan(from:to:count:)` on its domain indices, the plan's delta repeated its count (+1 on a tie). The
    /// count is Σ `RingTurns.distance`, the turn count of ``PhasePrismCrystal/dialSteps(_:from:to:)``.
    ///
    /// Range: equal-length vectors of in-domain indices with `sizes` ≥ 1. Exact; cost O(variables + turns).
    static func moves(variables: [PrismVariable], sizes: [Int], from start: [Int], to target: [Int]) -> [PrismMove] {
        var result: [PrismMove] = []
        for index in 0..<variables.count {
            let plan: (delta: Int, count: Int) = RingTurns.plan(from: start[index], to: target[index],
                                                                count: sizes[index])
            for _ in 0..<plan.count { result.append(PrismMove(variable: variables[index], direction: plan.delta)) }
        }
        return result
    }

    /// The first move of ``PhasePrismPuzzle/moves(in:)`` that ``PhasePrismPuzzle/apply(_:to:)`` accepts from
    /// `target` and whose setting does not solve, with ``PhasePrismCrystal/physicalJudge(_:_:)``'s judgement
    /// (`PuzzleContrast.first`); nil when every accepted move still solves.
    ///
    /// Range: `target` a board of the level. Deterministic. Cost: at most 22 judgements; not counted as work.
    static func contrast(_ level: PhasePrismLevel, target: PrismSetting) -> PrismContrast? {
        let found: (move: PrismMove, reason: PrismJudgement)? = PuzzleContrast.first(
            PhasePrismPuzzle(level: level), from: target,
            reason: { (setting: PrismSetting) -> PrismJudgement? in
                let judgement: PrismJudgement = PhasePrismCrystal.physicalJudge(level, setting)
                return judgement == .solved ? nil : judgement
            })
        guard let found else { return nil }
        return PrismContrast(move: found.move, reason: found.reason)
    }
}
