// InterferenceOrchardSolver — feature R03-G15-02 T-R03G1502-004 (agent A) (FR-R03G1502-001 … 008, 011; clarifications
// of the 2026-12-25 sessions; research S1, S2, S4, S6; contract
// specs/r03-g15-02-deterministic-solver-proof-and-repl/contracts/interference-orchard-solver.md). The exact, budgeted
// solver of an Interference Orchard level: the setting of fewest dial turns from a start, the turns that reach it, the
// count of solving settings, a refutation certificate over the shared `ProductSearch` and one contrasting puzzle move
// with the judgement it earns. Modelled on Surface Sonata's solver (R03-G14-02), over the shared, game-free
// `CheapestDialSearch.run` (research S1) unchanged: every turnable emitter has a power dial that stops at 0 and 3 (a
// line) and a phase dial that wraps on the 12-step ring (a ring).
//
// Validation order: budget (1 … 100,000,000), then start (default the level's `startSetting`), which must be a board of
// the level (`InterferenceOrchardPuzzle.isBoard`, "board"); the first refusal throws `OrchardSolverError` (reason code
// "r3-g15.solver") before any work.
//
// Entries (research S2): two per turnable emitter of `InterferenceOrchardField.variables(level)` (ascending emitter
// index, 1 … 3 emitters, so 2 … 6 entries): the power entry (domain 4, index power 0 … 3 with no offset, `wraps`
// false) and the phase entry (domain 12, index phase, `wraps` true). The setting space (48 per emitter, at most
// 48³ = 110,592) does not depend on the start; only the cost does. Constraints (R03-G15-01): 0 a scorched spot, 1 an
// unlit growth spot, 2 a woken dormant spot. Every intensity depends on every emitter, so a prefix shorter than the
// entry count is never refuted (`violated` is nil); a full prefix converts to the field's 48-value form
// 12 · e₂ᵢ + e₂ᵢ₊₁ and is judged by `InterferenceOrchardField.firstViolation`, exact on full settings, so a solution is
// a setting the field solves (the `certifiedImpossible` flag plays no part).
//
// Work: one visited node of `ProductSearch` (the root and every single assignment): 53, 2,549 or 122,357 nodes for
// 1, 2 or 3 turnable emitters; when the search would visit node budget + 1 the result is `undecided(work:)` with the
// counted nodes, never a verdict. Choice: the shared keeper over `RingTurns.costRows(from:sizes:wraps:)` from the
// start entries, so Σ costs is the line distance of every power plus the ring distance (0 … 6) of every phase;
// solutions arrive in odometer order, so the keeper's strict improvements of (cost, changed) keep the first entry
// vector in odometer order among ties. Steps: `RingTurns.steps(from:to:sizes:wraps:)` entry by entry (emitter by
// emitter, power turns then phase turns; each entry all +1 or all −1, a ring +1 on a tie at 6), each (index, delta)
// mapped to `DialTurn(control: 2 · emitters[index / 2] + index % 2, direction: delta)`. A line plan never steps past 0
// or 3 and turns of different dials commute, so the puzzle accepts each turn and the turn count equals the cost. A
// best setting at cost 0 (the start solves) gives `trivial` with no moves; the whole search still runs, so the count,
// work and certificate are those of the whole space. The certificate is the search's refutation when it holds at most
// 131,072 entries, else nil. The target is judged again with `firstViolation` of the converted vector, built with
// `InterferenceOrchardField.setting(_:values:)` and judged with `physicalJudge`; should any step fail, the solver
// answers `undecided(work:)` rather than a witness it cannot back (this cannot happen while `firstViolation` is exact
// on full settings). Contrast (research S4): the shared `PuzzleContrast.first` over
// `InterferenceOrchardPuzzle.moves(in: target)` with `physicalJudge`'s failing judgement; nil (no contrast) when every
// turn still solves. The contrast judgements are not counted as work. `contradictsFlag` is the level's
// `certifiedImpossible` on a solved or trivial result. A nil from the shared step (cost rows undefined, impossible for
// a board) and a refusal of the shared search other than its budget refusal give `undecided(work: 0)` (research S6).
// Never traps; integers only; no clock, no random source.
import VisualCoreMath
import VisualCoreSimulation

/// A refused solve request; nothing was computed.
public enum OrchardSolverError: Error, ReasonCodedError, Sendable, Equatable {
    /// The work budget is outside 1 … ``InterferenceOrchardSolver/maxBudget`` (the value found).
    case budget(Int)
    /// The start setting is refused: "board" when it is not a board of the level
    /// (``InterferenceOrchardPuzzle/isBoard(_:)``: not one power and one phase per emitter, a power outside 0 … 3, a
    /// phase outside 0 … 11, or a pinned emitter away from its level power or phase).
    case start(String)

    /// The stable reason code of every solver refusal: "r3-g15.solver". Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g15.solver" }
}

/// A single puzzle move from a witness target after which the level no longer solves, and the judgement it earns.
public struct OrchardContrast: Sendable, Equatable {
    /// The puzzle move from the target (one of ``InterferenceOrchardPuzzle/moves(in:)``, accepted by
    /// ``InterferenceOrchardPuzzle/apply(_:to:)``): one dial of one turnable emitter turned +1 or −1 (control 2k a
    /// power dial, 2k + 1 a phase dial).
    public let move: DialTurn
    /// ``InterferenceOrchardField/physicalJudge(_:_:)`` of the moved setting: always
    /// `unripe(scorched:unlit:woken:)`; never `solved` or `impossible`.
    public let reason: OrchardJudgement

    /// A contrast of the given values (not checked). Exact; cost O(1).
    public init(move: DialTurn, reason: OrchardJudgement) {
        self.move = move
        self.reason = reason
    }
}

/// The proof that a level solves from a start: the setting of fewest dial turns, the turns that reach it, what the
/// search counted, a contrasting wrong turn and the certificate of the whole space.
public struct OrchardWitness: Sendable, Equatable {
    /// The solving setting of fewest turns from the start (fewest changed entries, then the first entry vector in
    /// odometer order on a tie); a board of the level.
    public let target: OrchardSetting
    /// The turns from the start to the target: emitter by emitter in ``InterferenceOrchardField/variables(_:)``
    /// order, the power turns (control 2k, all +1 or all −1, never past 0 or 3) then the phase turns (control 2k + 1,
    /// all +1 or all −1 by the ring plan, +1 on a tie at 6). Every turn is accepted by
    /// ``InterferenceOrchardPuzzle/apply(_:to:)``. Empty exactly for a trivial result.
    public let moves: [DialTurn]
    /// The number of entries (power or phase dials of turnable emitters) whose target value differs from the start,
    /// 0 … 2 · turnable emitters (at most 6).
    public let changedEntries: Int
    /// The number of solving settings in the whole space, 1 … 110,592 (the shared search saturates only at 2⁶²).
    public let solutionCount: Int
    /// The visited search nodes (the root and every single assignment), 1 … the budget (at most 122,357).
    public let work: Int
    /// The first puzzle move from the target (``InterferenceOrchardPuzzle/moves(in:)`` order: each turnable emitter in
    /// order, power +1, −1, phase +1, −1, a power stop left out) whose setting does not solve, with
    /// ``InterferenceOrchardField/physicalJudge(_:_:)``'s judgement; nil when every turn from the target still solves
    /// (no contrast).
    public let contrast: OrchardContrast?
    /// The refutation certificate of the whole space (dead ends and solutions in odometer order, domain sizes [4, 12]
    /// per turnable emitter); nil when it would hold more than ``InterferenceOrchardSolver/certificateLimit`` entries.
    public let certificate: ProductRefutation?
    /// True when the level is marked `certifiedImpossible` although this witness solves it (the level compiler refuses
    /// such a level).
    public let contradictsFlag: Bool

    /// A witness of the given values (not checked; ``InterferenceOrchardSolver/solve(_:start:budget:)`` produces
    /// checked ones). Exact; cost O(moves).
    public init(target: OrchardSetting, moves: [DialTurn], changedEntries: Int, solutionCount: Int, work: Int,
                contrast: OrchardContrast?, certificate: ProductRefutation?, contradictsFlag: Bool) {
        self.target = target
        self.moves = moves
        self.changedEntries = changedEntries
        self.solutionCount = solutionCount
        self.work = work
        self.contrast = contrast
        self.certificate = certificate
        self.contradictsFlag = contradictsFlag
    }

    /// The number of turns: the line distance of every power plus the ring distance of every phase from the start to
    /// the target, 0 … 9 per turnable emitter (at most 27). Cost: O(1). Deterministic.
    public var moveCount: Int { moves.count }

    /// True when exactly one setting solves (`solutionCount` == 1). Cost: O(1). Deterministic.
    public var isUnique: Bool { solutionCount == 1 }
}

/// What a solve found. Deterministic: the same level, start and budget always give the same result.
public enum OrchardSolverResult: Sendable, Equatable {
    /// The start does not solve; the witness reaches the solving setting of fewest turns.
    case solved(OrchardWitness)
    /// The start already solves (a board other than the level's start, which never solves); the witness targets the
    /// start with no moves and 0 changed entries.
    case trivial(OrchardWitness)
    /// The whole search found no solving setting; `work` is the visited node count and `certificate` the refutation
    /// (nil past ``InterferenceOrchardSolver/certificateLimit`` entries).
    case unsolvable(work: Int, certificate: ProductRefutation?)
    /// No verdict: the search would visit more nodes than the budget (`work` is the counted nodes, the budget), the
    /// shared search refused for a reason other than its budget or its dials were malformed (`work` 0), or, never
    /// expected, the full judgement did not pass the target the search chose (`work` is the work spent).
    case undecided(work: Int)
}

/// The exact, budgeted solver of Interference Orchard levels (see the file header for the rules).
public enum InterferenceOrchardSolver {
    /// The default work budget: 4,000,000 visited search nodes (every legal level, at most 110,592 settings, needs at
    /// most 1 + 4 + 48 + 192 + 2,304 + 9,216 + 110,592 = 122,357 nodes).
    public static let defaultBudget: Int = 4_000_000
    /// The largest accepted work budget: 100,000,000 visited search nodes.
    public static let maxBudget: Int = 100_000_000
    /// The most certificate entries (dead ends plus solutions) kept: 131,072 (every legal level lists at most
    /// 110,592).
    public static let certificateLimit: Int = 131_072

    /// Solves `level` from `start` (default: the level's `startSetting`) within `budget` visited search nodes.
    ///
    /// Range: `budget` 1 … ``maxBudget``; `start` a board of the level (``InterferenceOrchardPuzzle/isBoard(_:)``).
    /// Deterministic and identical on every platform (integer field, fixed search order). Cost: at most `budget`
    /// nodes (every legal level at most 122,357), each one call of the constraint closure and on a full prefix one
    /// ``InterferenceOrchardField/firstViolation(_:prefix:)`` judgement, plus one full judgement of the target and at
    /// most 12 judgements for the contrast; the certificate holds at most 131,072 entries.
    /// - Throws: ``OrchardSolverError/budget(_:)`` for a budget out of range, then ``OrchardSolverError/start(_:)``
    ///   ("board") for a start setting that is not a board of the level.
    public static func solve(_ level: InterferenceOrchardLevel, start: OrchardSetting? = nil,
                             budget: Int = defaultBudget) throws(OrchardSolverError) -> OrchardSolverResult {
        guard budget >= 1 && budget <= maxBudget else { throw .budget(budget) }
        let origin: OrchardSetting = start ?? level.startSetting
        guard InterferenceOrchardPuzzle(level: level).isBoard(origin) else { throw .start("board") }

        let emitters: [Int] = InterferenceOrchardField.variables(level)
        let entryCount: Int = 2 * emitters.count
        let ring: Int = InterferenceOrchardLevel.phaseSteps
        var sizes: [Int] = []
        var wraps: [Bool] = []
        var startValues: [Int] = []
        sizes.reserveCapacity(entryCount)
        wraps.reserveCapacity(entryCount)
        startValues.reserveCapacity(entryCount)
        for emitter in emitters {
            // Every variable is an emitter of a checked level and a board holds one power and one phase per emitter,
            // so the lookup succeeds; a miss (never expected) gives no verdict rather than a trap.
            guard emitter >= 0, emitter < origin.powers.count, emitter < origin.phases.count else {
                return .undecided(work: 0)
            }
            sizes.append(InterferenceOrchardLevel.powerStops)
            wraps.append(false)
            startValues.append(origin.powers[emitter])
            sizes.append(ring)
            wraps.append(true)
            startValues.append(origin.phases[emitter])
        }

        let found: CheapestDialOutcome?
        do {
            found = try CheapestDialSearch.run(
                sizes: sizes, start: startValues, wraps: wraps, budget: budget, keepLimit: certificateLimit,
                violated: { (prefix: [Int]) -> Int? in
                    if prefix.count < entryCount { return nil }
                    return InterferenceOrchardField.firstViolation(level, prefix: fieldValues(prefix))
                })
        } catch {
            // Domains hold 4 and 12 values, at most 6 entries, and budget and keep limit are in range, so only a
            // budget the shared search refuses is expected here; any other refusal gives no verdict (never a trap).
            switch error {
            case .budget: throw .budget(budget)
            default: return .undecided(work: 0)
            }
        }
        // Lengths agree, sizes are 4 and 12 and every start entry of a board lies inside its domain, so the cost rows
        // exist; a nil (never expected) gives no verdict.
        guard let outcome = found else { return .undecided(work: 0) }
        if !outcome.search.finished { return .undecided(work: outcome.search.work) }
        guard let best = outcome.best else {
            return .unsolvable(work: outcome.search.work, certificate: outcome.search.refutation)
        }
        let converted: [Int] = fieldValues(best)
        guard best.count == entryCount,
              InterferenceOrchardField.firstViolation(level, prefix: converted) == nil,
              let target = InterferenceOrchardField.setting(level, values: converted),
              InterferenceOrchardField.physicalJudge(level, target) == .solved,
              let steps = outcome.steps else {
            return .undecided(work: outcome.search.work)
        }
        var moves: [DialTurn] = []
        moves.reserveCapacity(steps.count)
        for step in steps {
            // Steps carry deltas of +1 or −1 at indices inside the entries; anything else (never expected) gives no
            // verdict rather than a witness it cannot back.
            guard step.index >= 0, step.index < entryCount,
                  let move = DialTurn(control: 2 * emitters[step.index / 2] + step.index % 2, direction: step.delta)
            else {
                return .undecided(work: outcome.search.work)
            }
            moves.append(move)
        }
        let witness: OrchardWitness = OrchardWitness(
            target: target, moves: moves, changedEntries: outcome.bestChanged,
            solutionCount: outcome.search.solutionCount, work: outcome.search.work,
            contrast: contrast(level, target: target), certificate: outcome.search.refutation,
            contradictsFlag: level.certifiedImpossible)
        return outcome.bestCost == 0 ? .trivial(witness) : .solved(witness)
    }

    // MARK: - Witness parts

    /// The first move of ``InterferenceOrchardPuzzle/moves(in:)`` that ``InterferenceOrchardPuzzle/apply(_:to:)``
    /// accepts from `target` and whose setting does not solve, with ``InterferenceOrchardField/physicalJudge(_:_:)``'s
    /// judgement (`PuzzleContrast.first`, research S4); nil when every turn still solves. Every listed turn of a
    /// turnable emitter is accepted (a phase dial wraps; a power turn past a stop is not listed).
    ///
    /// Range: `target` a board of the level. Deterministic. Cost: at most 12 judgements; not counted as work.
    static func contrast(_ level: InterferenceOrchardLevel, target: OrchardSetting) -> OrchardContrast? {
        let found: (move: DialTurn, reason: OrchardJudgement)? = PuzzleContrast.first(
            InterferenceOrchardPuzzle(level: level), from: target,
            reason: { (setting: OrchardSetting) -> OrchardJudgement? in
                let judgement: OrchardJudgement = InterferenceOrchardField.physicalJudge(level, setting)
                return judgement == .solved ? nil : judgement
            })
        guard let found else { return nil }
        return OrchardContrast(move: found.move, reason: found.reason)
    }

    /// The field's 48-value form of an entry vector: value i is 12 · `entries[2i]` + `entries[2i + 1]` (0 … 47 for
    /// entries inside their domains); a trailing odd entry (never produced by the search) is dropped, so the result
    /// is then too short and judged undecided.
    ///
    /// Range: entry vectors of the search (each entry inside its domain of 4 or 12). Deterministic. Cost: O(entries).
    static func fieldValues(_ entries: [Int]) -> [Int] {
        var values: [Int] = []
        values.reserveCapacity(entries.count / 2)
        var index: Int = 0
        while index + 1 < entries.count {
            values.append(InterferenceOrchardLevel.phaseSteps * entries[index] + entries[index + 1])
            index += 2
        }
        return values
    }
}
