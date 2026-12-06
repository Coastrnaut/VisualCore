// BesselFountainSolver — feature R03-G07-02 T-006 and T-008 (agent B) (FR-R03G0702-001 … 008, 011; clarifications
// 1 … 8 and the clarify session; research D1 … D5, D8, D13; contract
// specs/r03-g07-02-deterministic-solver-proof-and-repl/contracts/bessel-fountain-solver.md). The exact, budgeted solver
// of a Bessel Fountain level: the setting of fewest steps from a start, the steps that reach it in a pump-safe order,
// the count of raising settings, a refutation certificate over the shared `ProductSearch` and one contrasting puzzle
// move with the reason the judgement gives for it. Modelled on Gradient Locksmith's solver (R03-G06-02).
//
// Validation order (FR-R03G0702-011): budget (1 … 100,000,000), then start (default the level's `startSetting`), which
// must be a board of the level (`BesselFountainPuzzle.isBoard`, "board"); the first refusal throws
// `FountainSolverError` (reason code "r3-g07.solver") before any work.
//
// Variables (clarification 1, research D2): the adjustable slots in slot order (`level.adjustableSlots`), each valued
// by an index into `BesselFountainBasin.domain(level, slot:)` (mode-major in list order, then level −L … L). The
// setting space (at most 1,000,000 by the level rule) does not depend on the start; only the cost does. Constraints
// (clarification 2): crown i is number i, lid l is crowns + l, the pump is crowns + lids (the basin's numbering). Dead
// ends (research D3): at every prefix, the root included, `firstViolation(level, assigned: assigned(level, prefix:))
// ?.constraint`, sound on prefixes and exact on full settings, so a solution is a setting that rises within the pump.
// The internal `checkAtFullDepth` variant judges only full settings (plain enumeration with the same judgement) for
// the tests' early-deciding-versus-plain check.
//
// Work (FR-R03G0702-005): one visited node of `ProductSearch` (the root and every single assignment); when the search
// would visit node budget + 1 the result is `undecided(work:)` with the counted nodes, never a verdict. Choice
// (clarification 3, research D4): the shared `CheapestSolution` over a cost table per slot: for domain index i with
// term (m, l), `RingTurns.distance` between the start mode's and m's indices in the slot's allowed list (count
// |modes|; 0 for an amplitude slot) plus |l − start level|; solutions arrive in odometer order, so the keeper's strict
// improvements of (cost, changed) keep the lexicographically least value vector among ties. Steps (clarification 4,
// research D5): phase 1, slot by slot: the mode steps (`RingTurns.plan` on list indices, +1 on a tie), then the level
// steps towards 0 (to the target when it lies on the start's side and closer to 0, else to 0); phase 2, slot by slot:
// the level steps from there to the target. The pump never refuses a mode or lowering step, phase 2 climbs to the
// target's total, which is within the pump, and every level stays between the start and the target, so the puzzle
// accepts every step and the step count equals the cost. A best setting at cost 0 (the start rises within the pump)
// gives `trivial` with no steps; the whole search still runs, so the count, work and certificate are those of the
// whole space. The certificate is the search's refutation when it holds at most 65,536 entries, else nil; the raising
// count never saturates (at most 1,000,000). The target is judged again with `firstViolation` of the full setting;
// should it fail, the solver answers `undecided(work:)` rather than a witness it cannot back (this cannot happen while
// `firstViolation` is exact on full settings). Contrast (clarification 6, research D8): the shared
// `PuzzleContrast.first` over `BesselFountainPuzzle.moves(in: target)` with the judgement's reason; nil (noContrast)
// when every accepted move still rises. The contrast judgements are not counted as work. The level's move budget and
// `certifiedImpossible` flag are not read. Integers only; no clock, no random source.
import VisualCoreMath
import VisualCoreSimulation

/// A refused solve request; nothing was computed.
public enum FountainSolverError: ReasonCodedError, Sendable, Equatable {
    /// The work budget is outside 1 … ``BesselFountainSolver/maxBudget`` (the value found).
    case budget(Int)
    /// The start setting is refused: "board" when it is not a board of the level
    /// (``BesselFountainPuzzle/isBoard(_:)``: wrong slot count, a moved fixed slot, an amplitude slot off its mode, a
    /// full slot's mode outside its list, a level beyond ±L or Σ |level| over the pump).
    case start(String)

    /// The stable reason code of every solver refusal: "r3-g07.solver". Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g07.solver" }
}

/// A single puzzle move from a witness target after which the fountain does not rise, and the judgement's reason.
public struct FountainContrast: Sendable, Equatable {
    /// The puzzle move from the target (one of ``BesselFountainPuzzle/moves(in:)``, accepted by
    /// ``BesselFountainPuzzle/apply(_:to:)``).
    public let move: FountainMove
    /// ``BesselFountainBasin/judge(_:setting:)``'s reason for the moved setting: the first crown not passed, else the
    /// first lid contact (the play's `blocked` reason on a commit).
    public let reason: FountainReason

    /// A contrast of the given values (not checked). Exact; cost O(1).
    public init(move: FountainMove, reason: FountainReason) {
        self.move = move
        self.reason = reason
    }
}

/// The proof that a level rises from a start: the setting of fewest steps, the steps that reach it, what the search
/// counted, a contrasting wrong step and the certificate of the whole space.
public struct FountainWitness: Sendable, Equatable {
    /// The raising setting within the pump of fewest steps from the start (fewest changed adjustable slots, then the
    /// lexicographically least domain-index vector on a tie); a board of the level.
    public let target: FountainSetting
    /// The steps from the start to the target: phase 1 slot by slot in slot order (the mode steps, `RingTurns.plan`'s
    /// delta on list indices repeated its count, +1 on a tie; then the level steps towards 0), phase 2 slot by slot
    /// (the level steps away from 0 up to the target). Every step is accepted by ``BesselFountainPuzzle/apply(_:to:)``.
    /// Empty exactly for a trivial result.
    public let steps: [FountainMove]
    /// The number of adjustable slots whose target term differs from the start, 0 … adjustable slots (at most 4).
    public let changedSlots: Int
    /// The number of raising settings within the pump in the whole space, 1 … 1,000,000 (never saturates).
    public let raisingSettings: Int
    /// The visited search nodes (the root and every single assignment), 1 … the budget.
    public let work: Int
    /// The first puzzle move from the target (``BesselFountainPuzzle/moves(in:)`` order) that the puzzle accepts and
    /// whose setting does not rise, with the judgement's reason; nil when every accepted single step still rises
    /// (noContrast).
    public let contrast: FountainContrast?
    /// The refutation certificate of the whole space (dead ends and solutions in odometer order); nil when it would
    /// hold more than ``BesselFountainSolver/certificateLimit`` entries.
    public let certificate: ProductRefutation?

    /// A witness of the given values (not checked; ``BesselFountainSolver/solve(_:start:budget:)`` produces checked
    /// ones). Exact; cost O(steps).
    public init(target: FountainSetting, steps: [FountainMove], changedSlots: Int, raisingSettings: Int, work: Int,
                contrast: FountainContrast?, certificate: ProductRefutation?) {
        self.target = target
        self.steps = steps
        self.changedSlots = changedSlots
        self.raisingSettings = raisingSettings
        self.work = work
        self.contrast = contrast
        self.certificate = certificate
    }

    /// The number of steps: the least step count from the start (``BesselFountainSolver/stepCount(_:from:to:)``),
    /// 0 … 4 · (2 + 2 · 3) = 32. Cost: O(1). Deterministic.
    public var stepCount: Int { steps.count }

    /// True when exactly one setting rises within the pump (`raisingSettings` == 1). Cost: O(1). Deterministic.
    public var isUnique: Bool { raisingSettings == 1 }
}

/// What a solve found. Deterministic: the same level, start and budget always give the same result.
public enum FountainSolverResult: Sendable, Equatable {
    /// The start does not rise; the witness reaches the raising setting of fewest steps.
    case solved(FountainWitness)
    /// The start already rises (within the pump, being a board); the witness targets the start with no steps and 0
    /// changed slots.
    case trivial(FountainWitness)
    /// The whole search found no raising setting within the pump; `work` is the visited node count and `certificate`
    /// the refutation (nil past ``BesselFountainSolver/certificateLimit`` entries).
    case unsolvable(work: Int, certificate: ProductRefutation?)
    /// No verdict: the search would visit more nodes than the budget (`work` is the counted nodes, the budget), or,
    /// never expected, the basin did not pass the target the search chose (`work` is the work spent).
    case undecided(work: Int)
}

/// The exact, budgeted solver of Bessel Fountain levels (see the file header for the rules).
public enum BesselFountainSolver {
    /// The default work budget: 2,000,000 visited search nodes (every legal level, at most 1,000,000 settings with
    /// every domain at least 3 values, needs at most 1.5 times that many without pruning).
    public static let defaultBudget: Int = 2_000_000
    /// The largest accepted work budget: 100,000,000 visited search nodes.
    public static let maxBudget: Int = 100_000_000
    /// The most certificate entries (dead ends plus solutions) kept: 65,536.
    public static let certificateLimit: Int = 65_536

    /// The number of constraints of `level` in the basin's numbering: one per crown, one per lid, then the pump
    /// (crowns + lids + 1); 2 … 17 + 8 + 1 = 26. Cost: O(1). Deterministic.
    public static func constraintCount(_ level: BesselFountainLevel) -> Int {
        level.crowns.count + level.lids.count + 1
    }

    /// The step count from `from` to `to`: Σ over the adjustable slots of `RingTurns.distance` between the two modes'
    /// indices in the slot's allowed list (count |modes|; 0 for an amplitude slot) plus |Δlevel|; nil when either
    /// setting is not a board of the level (``BesselFountainPuzzle/isBoard(_:)``).
    ///
    /// Range: any settings; the result is 0 … 4 · (2 + 2 · 3) = 32 or nil. Cost: O(slots · modes). Deterministic.
    public static func stepCount(_ level: BesselFountainLevel, from: FountainSetting, to: FountainSetting) -> Int? {
        let puzzle: BesselFountainPuzzle = BesselFountainPuzzle(level: level)
        guard puzzle.isBoard(from) && puzzle.isBoard(to) else { return nil }
        var total: Int = 0
        for slot in level.adjustableSlots {
            guard let cost = termCost(level.slots[slot].modes, from: from.slots[slot], to: to.slots[slot]) else {
                return nil
            }
            total += cost
        }
        return total
    }

    /// Solves `level` from `start` (default: the level's `startSetting`) within `budget` visited search nodes.
    ///
    /// Range: `budget` 1 … ``maxBudget``; `start` a board of the level (``BesselFountainPuzzle/isBoard(_:)``).
    /// Deterministic and identical on every platform (integer basin, fixed search order). Cost: at most `budget` nodes
    /// (every legal level at most 1,500,000 without pruning), each one ``BesselFountainBasin/assigned(_:prefix:)`` and
    /// one ``BesselFountainBasin/firstViolation(_:assigned:)`` (O(slots · |modes| · R + crowns + lids · R)), plus one
    /// judgement of the target and at most 16 judgements for the contrast; the certificate holds at most 65,536
    /// entries.
    /// - Throws: ``FountainSolverError/budget(_:)`` for a budget out of range, then ``FountainSolverError/start(_:)``
    ///   ("board") for a start setting that is not a board of the level.
    public static func solve(_ level: BesselFountainLevel, start: FountainSetting? = nil,
                             budget: Int = defaultBudget) throws(FountainSolverError) -> FountainSolverResult {
        try solve(level, start: start, budget: budget, checkAtFullDepth: false)
    }

    /// The solve of ``solve(_:start:budget:)``, or with `checkAtFullDepth` the same search with every constraint
    /// judged only once all adjustable slots are set (plain enumeration; for the tests' early-deciding-versus-plain
    /// check).
    ///
    /// Both modes give the same kind, target, steps, changed slots, raising count and contrast; work and certificate
    /// differ (plain enumeration never cuts a branch early). Range, throws, cost and determinism: as `solve`.
    static func solve(_ level: BesselFountainLevel, start: FountainSetting?, budget: Int,
                      checkAtFullDepth: Bool) throws(FountainSolverError) -> FountainSolverResult {
        guard budget >= 1 && budget <= maxBudget else { throw .budget(budget) }
        let origin: FountainSetting = start ?? level.startSetting
        let puzzle: BesselFountainPuzzle = BesselFountainPuzzle(level: level)
        guard puzzle.isBoard(origin) else { throw .start("board") }

        let variables: [Int] = level.adjustableSlots
        var sizes: [Int] = []
        var startValues: [Int] = []
        var costs: [[Int]] = []
        for slot in variables {
            let terms: [DrumTerm] = BesselFountainBasin.domain(level, slot: slot)
            let modes: [Int] = level.slots[slot].modes
            // A board's term is always in its slot's domain, and every domain mode is in the allowed list, so a
            // missing entry can only come from a start that is not a board.
            guard let startIndex = terms.firstIndex(of: origin.slots[slot]) else { throw .start("board") }
            var row: [Int] = []
            row.reserveCapacity(terms.count)
            for term in terms {
                guard let cost = termCost(modes, from: origin.slots[slot], to: term) else { throw .start("board") }
                row.append(cost)
            }
            sizes.append(terms.count)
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
                    return BesselFountainBasin.firstViolation(
                        level, assigned: BesselFountainBasin.assigned(level, prefix: prefix))?.constraint
                },
                onSolution: { (values: [Int]) -> Void in _ = keeper.record(values) })
        } catch {
            // Domains hold 3 … 35 values, at most 4 variables, and budget and keep limit are in range, so only a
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
        let full: [DrumTerm?] = BesselFountainBasin.assigned(level, prefix: best)
        var terms: [DrumTerm] = []
        terms.reserveCapacity(full.count)
        for entry in full {
            guard let term = entry else { return .undecided(work: outcome.work) }
            terms.append(term)
        }
        guard BesselFountainBasin.firstViolation(level, assigned: full) == nil else {
            return .undecided(work: outcome.work)
        }
        let target: FountainSetting = FountainSetting(slots: terms)
        let witness: FountainWitness = FountainWitness(
            target: target, steps: steps(level, from: origin, to: target), changedSlots: keeper.bestChanged,
            raisingSettings: outcome.solutionCount, work: outcome.work, contrast: contrast(level, target: target),
            certificate: outcome.refutation)
        return keeper.bestCost == 0 ? .trivial(witness) : .solved(witness)
    }

    // MARK: - Costs

    /// The steps of one slot from `from` to `to`: `RingTurns.distance` between the modes' indices in `modes` (count
    /// |modes|) plus |Δlevel|; nil when either mode is not in `modes`. Exact; cost O(|modes|).
    static func termCost(_ modes: [Int], from: DrumTerm, to: DrumTerm) -> Int? {
        guard let first = modes.firstIndex(of: from.mode), let second = modes.firstIndex(of: to.mode) else {
            return nil
        }
        return RingTurns.distance(from: first, to: second, count: modes.count) + abs(to.level - from.level)
    }

    // MARK: - Witness parts

    /// The pump-safe steps from board `start` to board `target` of `level` (research D5): phase 1, for each adjustable
    /// slot in slot order, the mode steps (`RingTurns.plan` on list indices, its delta repeated its count) and then
    /// the level steps towards 0 (down to the target when it lies strictly on the start's side and closer to 0, not at
    /// all when it lies on that side and no closer, else down to 0); phase 2, for each adjustable slot in slot order,
    /// the level steps from there to the target. The count is the step count of ``stepCount(_:from:to:)``.
    ///
    /// Range: two boards of the level (a slot whose mode is outside its list gets no mode steps). Exact; cost
    /// O(slots · |modes| + steps).
    static func steps(_ level: BesselFountainLevel, from start: FountainSetting,
                      to target: FountainSetting) -> [FountainMove] {
        var result: [FountainMove] = []
        var lowered: [Int: Int] = [:]
        let slots: [Int] = level.adjustableSlots
        for slot in slots {
            let modes: [Int] = level.slots[slot].modes
            let from: DrumTerm = start.slots[slot]
            let to: DrumTerm = target.slots[slot]
            if let first = modes.firstIndex(of: from.mode), let second = modes.firstIndex(of: to.mode) {
                let plan: (delta: Int, count: Int) = RingTurns.plan(from: first, to: second, count: modes.count)
                for _ in 0..<plan.count { result.append(FountainMove(slot: slot, dial: .mode, direction: plan.delta)) }
            }
            let lowest: Int = lowestLevel(from: from.level, to: to.level)
            let down: Int = lowest > from.level ? 1 : -1
            for _ in 0..<abs(from.level - lowest) {
                result.append(FountainMove(slot: slot, dial: .level, direction: down))
            }
            lowered[slot] = lowest
        }
        for slot in slots {
            let current: Int = lowered[slot] ?? start.slots[slot].level
            let goal: Int = target.slots[slot].level
            let up: Int = goal > current ? 1 : -1
            for _ in 0..<abs(goal - current) { result.append(FountainMove(slot: slot, dial: .level, direction: up)) }
        }
        return result
    }

    /// The level a slot is lowered to in phase 1, from start level `start` towards target level `target`: `target`
    /// when both lie strictly on the same side of 0 and |target| < |start|; `start` when both lie strictly on the
    /// same side and |target| ≥ |start| (no lowering); else 0. Exact; cost O(1).
    static func lowestLevel(from start: Int, to target: Int) -> Int {
        let sameSide: Bool = (start > 0 && target > 0) || (start < 0 && target < 0)
        guard sameSide else { return 0 }
        return abs(target) < abs(start) ? target : start
    }

    /// The first move of ``BesselFountainPuzzle/moves(in:)`` that ``BesselFountainPuzzle/apply(_:to:)`` accepts from
    /// `target` and whose setting does not rise, with the judgement's reason (`PuzzleContrast.first`); nil when every
    /// accepted move still rises.
    ///
    /// Range: `target` a board of the level. Deterministic. Cost: at most 16 judgements; not counted as work.
    static func contrast(_ level: BesselFountainLevel, target: FountainSetting) -> FountainContrast? {
        let found: (move: FountainMove, reason: FountainReason)? = PuzzleContrast.first(
            BesselFountainPuzzle(level: level), from: target,
            reason: { (setting: FountainSetting) -> FountainReason? in
                BesselFountainBasin.judge(level, setting: setting).reason
            })
        guard let found else { return nil }
        return FountainContrast(move: found.move, reason: found.reason)
    }
}
