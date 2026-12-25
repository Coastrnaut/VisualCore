// SpectrumGardenSolver — feature R03-G13-02 T-R03G1302-004 (agent A) (clarifications of both 2026-12-25 sessions;
// research S1 … S6; contract specs/r03-g13-02-deterministic-solver-proof-and-repl/contracts/spectrum-garden-solver.md).
// The exact, budgeted solver of a Spectrum Garden level: the setting of fewest lamp turns from a start, the turns that
// reach it, the count of solving settings, a refutation certificate over the shared `ProductSearch` and one
// contrasting puzzle move with the judgement it earns. Modelled on Sinewave Sculptor's solver (R03-G11-02), over the
// lifted, game-free `CheapestDialSearch.run` (research S1), which composes the ring cost rows and steps of the shared
// `RingTurns`, the shared `CheapestSolution` keeper and `ProductSearch`: every lamp's hue wraps on the 12-step ring.
//
// Validation order: budget (1 … 100,000,000), then start (default the level's `startSetting`), which must be a board of
// the level (`SpectrumGardenPuzzle.isBoard`, "board"); the first refusal throws `GardenSolverError` (reason code
// "r3-g13.solver") before any work.
//
// Variables (research S2): `SpectrumGardenLight.variables(level)` (the turnable lamps' bed indices, row-major, 1 … 5),
// each valued by its hue 0 … 11 (`SpectrumGardenLight.domainSize`; the domain index is the hue). The setting space (at
// most 12⁵ = 248,832) does not depend on the start; only the cost does. Constraints: constraint 0 is a decided marked
// flower that stays closed, constraint 1 a decided unmarked flower that blooms. Dead ends: at every prefix, the root
// included, `SpectrumGardenLight.firstViolation(level, prefix:)`, sound on prefixes (a flower is judged only once all
// its lamps are decided) and exact on full settings, so a solution is a setting the light solves (the
// `certifiedImpossible` flag plays no part). The internal `checkAtFullDepth` variant judges only full settings (plain
// enumeration with the same judgement) for the tests' early-deciding-versus-plain check.
//
// Work: one visited node of `ProductSearch` (the root and every single assignment); when the search would visit node
// budget + 1 the result is `undecided(work:)` with the counted nodes, never a verdict. Choice: the shared keeper over
// `RingTurns.costRows(from:sizes:wraps:)` from the start hues (`wraps` all true), so Σ costs is the ring distance sum
// (0 … 6 per lamp); solutions arrive in odometer order, so the keeper's strict improvements of (cost, changed) keep
// the lexicographically least hue vector among ties. Steps: `RingTurns.steps(from:to:sizes:wraps:)` lamp by lamp in
// `variables` order (each lamp by its ring plan, all +1 or all −1, +1 on a tie at 6), each (index, delta) mapped to
// `DialTurn(control: variables[index], direction: delta)`. Every turn of a turnable lamp is legal (a dial wraps) and
// turns of different lamps commute, so the puzzle accepts each one and the turn count equals the cost. A best setting
// at cost 0 (the start solves) gives `trivial` with no moves; the whole search still runs, so the count, work and
// certificate are those of the whole space. The certificate is the search's refutation when it holds at most 65,536
// entries, else nil. The target is judged again with `firstViolation` of the full vector and with `physicalJudge`;
// should either fail, the solver answers `undecided(work:)` rather than a witness it cannot back (this cannot happen
// while `firstViolation` is exact on full settings). Contrast (research S4): the shared `PuzzleContrast.first` over
// `SpectrumGardenPuzzle.moves(in: target)` with `physicalJudge`'s failing judgement; nil (no contrast) when every turn
// still solves. The contrast judgements are not counted as work. `contradictsFlag` is the level's
// `certifiedImpossible` on a solved or trivial result. A nil from the shared step (cost rows undefined, impossible for
// a board) and a refusal of the shared search other than its budget refusal give `undecided(work: 0)` (research S6).
// Never traps; integers only; no clock, no random source.
import VisualCoreMath
import VisualCoreSimulation

/// A refused solve request; nothing was computed.
public enum GardenSolverError: Error, ReasonCodedError, Sendable, Equatable {
    /// The work budget is outside 1 … ``SpectrumGardenSolver/maxBudget`` (the value found).
    case budget(Int)
    /// The start setting is refused: "board" when it is not a board of the level
    /// (``SpectrumGardenPuzzle/isBoard(_:)``: not one hue per lamp, a hue outside 0 … 11, or a pinned lamp away from
    /// its level hue).
    case start(String)

    /// The stable reason code of every solver refusal: "r3-g13.solver". Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g13.solver" }
}

/// A single puzzle move from a witness target after which the level no longer solves, and the judgement it earns.
public struct GardenContrast: Sendable, Equatable {
    /// The puzzle move from the target (one of ``SpectrumGardenPuzzle/moves(in:)``, accepted by
    /// ``SpectrumGardenPuzzle/apply(_:to:)``): one turnable lamp turned +1 or −1.
    public let move: DialTurn
    /// ``SpectrumGardenLight/physicalJudge(_:_:)`` of the moved setting: always `mismatched(closed:stray:)` (the
    /// marked flowers that close and the unmarked flowers that bloom); never `solved` or `impossible`.
    public let reason: GardenJudgement

    /// A contrast of the given values (not checked). Exact; cost O(1).
    public init(move: DialTurn, reason: GardenJudgement) {
        self.move = move
        self.reason = reason
    }
}

/// The proof that a level solves from a start: the setting of fewest lamp turns, the turns that reach it, what the
/// search counted, a contrasting wrong turn and the certificate of the whole space.
public struct GardenWitness: Sendable, Equatable {
    /// The solving setting of fewest turns from the start (fewest changed lamps, then the lexicographically least hue
    /// vector on a tie); a board of the level.
    public let target: GardenSetting
    /// The turns from the start to the target: lamp by lamp in ``SpectrumGardenLight/variables(_:)`` order,
    /// `RingTurns.steps(from:to:sizes:wraps:)` on hues (each lamp all +1 or all −1 by its ring plan, +1 on a tie at
    /// 6). Every turn is accepted by ``SpectrumGardenPuzzle/apply(_:to:)``. Empty exactly for a trivial result.
    public let moves: [DialTurn]
    /// The number of turnable lamps whose target hue differs from the start, 0 … variables (at most 5).
    public let changedVariables: Int
    /// The number of solving settings in the whole space, 1 … 248,832 (the shared search saturates only at 2⁶²).
    public let solutionCount: Int
    /// The visited search nodes (the root and every single assignment), 1 … the budget.
    public let work: Int
    /// The first puzzle move from the target (``SpectrumGardenPuzzle/moves(in:)`` order: each turnable lamp
    /// row-major, +1 then −1) whose setting does not solve, with ``SpectrumGardenLight/physicalJudge(_:_:)``'s
    /// judgement; nil when every turn from the target still solves (no contrast).
    public let contrast: GardenContrast?
    /// The refutation certificate of the whole space (dead ends and solutions in odometer order); nil when it would
    /// hold more than ``SpectrumGardenSolver/certificateLimit`` entries.
    public let certificate: ProductRefutation?
    /// True when the level is marked `certifiedImpossible` although this witness solves it (the level compiler refuses
    /// such a level).
    public let contradictsFlag: Bool

    /// A witness of the given values (not checked; ``SpectrumGardenSolver/solve(_:start:budget:)`` produces checked
    /// ones). Exact; cost O(moves).
    public init(target: GardenSetting, moves: [DialTurn], changedVariables: Int, solutionCount: Int, work: Int,
                contrast: GardenContrast?, certificate: ProductRefutation?, contradictsFlag: Bool) {
        self.target = target
        self.moves = moves
        self.changedVariables = changedVariables
        self.solutionCount = solutionCount
        self.work = work
        self.contrast = contrast
        self.certificate = certificate
        self.contradictsFlag = contradictsFlag
    }

    /// The number of turns: the ring distance sum from the start to the target, 0 … 6 per turnable lamp (at most 30).
    /// Cost: O(1). Deterministic.
    public var moveCount: Int { moves.count }

    /// True when exactly one setting solves (`solutionCount` == 1). Cost: O(1). Deterministic.
    public var isUnique: Bool { solutionCount == 1 }
}

/// What a solve found. Deterministic: the same level, start and budget always give the same result.
public enum GardenSolverResult: Sendable, Equatable {
    /// The start does not solve; the witness reaches the solving setting of fewest turns.
    case solved(GardenWitness)
    /// The start already solves (being a board other than the level's start, which never solves); the witness targets
    /// the start with no moves and 0 changed variables.
    case trivial(GardenWitness)
    /// The whole search found no solving setting; `work` is the visited node count and `certificate` the refutation
    /// (nil past ``SpectrumGardenSolver/certificateLimit`` entries).
    case unsolvable(work: Int, certificate: ProductRefutation?)
    /// No verdict: the search would visit more nodes than the budget (`work` is the counted nodes, the budget), the
    /// shared search refused for a reason other than its budget or its dials were malformed (`work` 0), or, never
    /// expected, the full judgement did not pass the target the search chose (`work` is the work spent).
    case undecided(work: Int)
}

/// The exact, budgeted solver of Spectrum Garden levels (see the file header for the rules).
public enum SpectrumGardenSolver {
    /// The default work budget: 4,000,000 visited search nodes (every legal level, at most 248,832 settings, needs at
    /// most 1 + 12 + 12² + … + 12⁵ = 271,453 nodes without pruning).
    public static let defaultBudget: Int = 4_000_000
    /// The largest accepted work budget: 100,000,000 visited search nodes.
    public static let maxBudget: Int = 100_000_000
    /// The most certificate entries (dead ends plus solutions) kept: 65,536.
    public static let certificateLimit: Int = 65_536

    /// Solves `level` from `start` (default: the level's `startSetting`) within `budget` visited search nodes.
    ///
    /// Range: `budget` 1 … ``maxBudget``; `start` a board of the level (``SpectrumGardenPuzzle/isBoard(_:)``).
    /// Deterministic and identical on every platform (integer light, fixed search order). Cost: at most `budget`
    /// nodes (every legal level at most 271,453 without pruning), each one
    /// ``SpectrumGardenLight/firstViolation(_:prefix:)``, plus one full judgement of the target and at most 10
    /// judgements for the contrast; the certificate holds at most 65,536 entries.
    /// - Throws: ``GardenSolverError/budget(_:)`` for a budget out of range, then ``GardenSolverError/start(_:)``
    ///   ("board") for a start setting that is not a board of the level.
    public static func solve(_ level: SpectrumGardenLevel, start: GardenSetting? = nil,
                             budget: Int = defaultBudget) throws(GardenSolverError) -> GardenSolverResult {
        try solve(level, start: start, budget: budget, checkAtFullDepth: false)
    }

    /// The solve of ``solve(_:start:budget:)``, or with `checkAtFullDepth` the same search with every constraint
    /// judged only once all variables are set (plain enumeration; for the tests' early-deciding-versus-plain check).
    ///
    /// Both modes give the same kind, target, moves, changed variables, solution count and contrast; work and
    /// certificate differ (plain enumeration never cuts a branch early). Range, throws, cost and determinism: as
    /// `solve`.
    static func solve(_ level: SpectrumGardenLevel, start: GardenSetting?, budget: Int,
                      checkAtFullDepth: Bool) throws(GardenSolverError) -> GardenSolverResult {
        guard budget >= 1 && budget <= maxBudget else { throw .budget(budget) }
        let origin: GardenSetting = start ?? level.startSetting
        guard SpectrumGardenPuzzle(level: level).isBoard(origin) else { throw .start("board") }

        let variables: [Int] = SpectrumGardenLight.variables(level)
        let variableCount: Int = variables.count
        let sizes: [Int] = Array(repeating: SpectrumGardenLight.domainSize, count: variableCount)
        let wraps: [Bool] = Array(repeating: true, count: variableCount)
        var startValues: [Int] = []
        startValues.reserveCapacity(variableCount)
        for lamp in variables {
            // Every variable is a lamp of a checked level and a board holds one hue per lamp, so the lookup succeeds;
            // a miss (never expected) gives no verdict rather than a trap.
            guard let position = level.lamps.firstIndex(of: lamp), position < origin.hues.count else {
                return .undecided(work: 0)
            }
            startValues.append(origin.hues[position])
        }

        let found: CheapestDialOutcome?
        do {
            found = try CheapestDialSearch.run(
                sizes: sizes, start: startValues, wraps: wraps, budget: budget, keepLimit: certificateLimit,
                violated: { (prefix: [Int]) -> Int? in
                    if checkAtFullDepth && prefix.count < variableCount { return nil }
                    return SpectrumGardenLight.firstViolation(level, prefix: prefix)
                })
        } catch {
            // Domains hold 12 hues, at most 5 variables, and budget and keep limit are in range, so only a budget the
            // shared search refuses is expected here; any other refusal gives no verdict (never a trap).
            switch error {
            case .budget: throw .budget(budget)
            default: return .undecided(work: 0)
            }
        }
        // Lengths agree, sizes are 12 and every start hue of a board lies in 0 … 11, so the cost rows exist; a nil
        // (never expected) gives no verdict.
        guard let outcome = found else { return .undecided(work: 0) }
        if !outcome.search.finished { return .undecided(work: outcome.search.work) }
        guard let best = outcome.best else {
            return .unsolvable(work: outcome.search.work, certificate: outcome.search.refutation)
        }
        guard SpectrumGardenLight.firstViolation(level, prefix: best) == nil,
              let target = SpectrumGardenLight.setting(level, values: best),
              SpectrumGardenLight.physicalJudge(level, target) == .solved,
              let steps = outcome.steps else {
            return .undecided(work: outcome.search.work)
        }
        var moves: [DialTurn] = []
        moves.reserveCapacity(steps.count)
        for step in steps {
            // Steps carry deltas of +1 or −1 at indices inside `variables`; anything else (never expected) gives no
            // verdict rather than a witness it cannot back.
            guard step.index >= 0, step.index < variableCount,
                  let move = DialTurn(control: variables[step.index], direction: step.delta) else {
                return .undecided(work: outcome.search.work)
            }
            moves.append(move)
        }
        let witness: GardenWitness = GardenWitness(
            target: target, moves: moves, changedVariables: outcome.bestChanged,
            solutionCount: outcome.search.solutionCount, work: outcome.search.work,
            contrast: contrast(level, target: target), certificate: outcome.search.refutation,
            contradictsFlag: level.certifiedImpossible)
        return outcome.bestCost == 0 ? .trivial(witness) : .solved(witness)
    }

    // MARK: - Witness parts

    /// The first move of ``SpectrumGardenPuzzle/moves(in:)`` that ``SpectrumGardenPuzzle/apply(_:to:)`` accepts from
    /// `target` and whose setting does not solve, with ``SpectrumGardenLight/physicalJudge(_:_:)``'s judgement
    /// (`PuzzleContrast.first`, research S4); nil when every turn still solves. Every turn of a turnable lamp is
    /// accepted (a dial wraps).
    ///
    /// Range: `target` a board of the level. Deterministic. Cost: at most 10 judgements; not counted as work.
    static func contrast(_ level: SpectrumGardenLevel, target: GardenSetting) -> GardenContrast? {
        let found: (move: DialTurn, reason: GardenJudgement)? = PuzzleContrast.first(
            SpectrumGardenPuzzle(level: level), from: target,
            reason: { (setting: GardenSetting) -> GardenJudgement? in
                let judgement: GardenJudgement = SpectrumGardenLight.physicalJudge(level, setting)
                return judgement == .solved ? nil : judgement
            })
        guard let found else { return nil }
        return GardenContrast(move: found.move, reason: found.reason)
    }
}
