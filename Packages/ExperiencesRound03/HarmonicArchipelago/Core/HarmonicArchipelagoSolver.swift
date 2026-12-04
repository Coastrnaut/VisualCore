// HarmonicArchipelagoSolver — feature R03-G04-02 T-R03G0402-009 (agent C) (FR-R03G0402-001 … 006, 008, 012;
// SC-R03G0402-001 … 003, 007; clarifications 1 … 5 and second-pass clarifications 1 … 3; research D1, D2, D4, D7;
// contract specs/r03-g04-02-deterministic-solver-proof-and-repl/contracts/harmonic-archipelago-solver.md). The exact,
// budgeted solver of a Harmonic Archipelago level: the setting of fewest single tunes from a start, the ±1 tunes that
// reach it, the fewest moves (direct sets) any solution needs, the count of solving settings, a refutation certificate
// over the shared `ProductSearch` and one contrasting puzzle move with the reason a commit of it gives.
//
// Validation order (FR-R03G0402-012): budget (1 … 100,000,000), then start (default
// `HarmonicArchipelagoPlay.start(of:)`): one mode index and one phase step per island ("count"), then per island in
// level order its mode index inside its mode list and its phase step inside its ring, so a fixed control accepts only
// 0 ("island <i>" for the first bad island); the first bad value throws `ArchipelagoSolverError` (reason code
// "r3-g04.solver") before any work.
//
// Variables (clarification 1): the controls in island order, as `HarmonicArchipelagoPuzzle.moves(in:)` lists them; for
// each island its mode control when it has more than one mode (domain the mode-list length, value the mode index),
// then its phase control when it has more than one step (domain the step count, value the phase step). Fixed controls
// are not variables and stay at the start (0). Constraints (clarification 2): bridges 0 … B − 1 in level order, then,
// when the clearance is above 0, one per bridge pair i < j in pair order (i outer, j inner). A bridge constraint holds
// when `HarmonicArchipelagoField.bridgeHolds` (stones in order, no volume touched, every tick 0 … 6) and a pair when
// `HarmonicArchipelagoField.clearanceHolds` (the clearance with the shared-island exemption, every tick). A bridge
// depends on the controls of its `from` and `to` islands, a pair on those of the islands of both bridges. Its decision
// depth (second-pass clarification 1) is 1 + the largest variable index among them, or 0 when they are all fixed.
// When a prefix of p variables is assigned, the constraints of depth p are evaluated in number order on the settings
// that put the prefix's values on the first p variables and the start values on the rest; the first that fails ends
// the branch as a dead end naming it. The level is solved exactly when every constraint holds, so no dead end
// contains a solving setting. The internal `checkAtFullDepth` variant evaluates every constraint only at the full
// depth (plain enumeration with the same evaluators) for the tests' early-deciding-versus-plain comparison.
//
// Work (FR-R03G0402-005): one visited node of `ProductSearch` (the root and every single assignment); when the search
// would visit node budget + 1 the result is `undecided(work: budget)`, never a verdict. Choice (clarification 3,
// research D4): among the solving settings the least tune distance Σ `RingTurns.distance` from the start over the
// variables, then the fewest changed controls, then the lexicographically least value vector; the search reports
// solutions in odometer order (lexicographic), so keeping only strict improvements of (distance, changed) keeps the
// lexicographic minimum among ties. Fewest moves is the least number of changed controls over all solving settings.
// Tunes (FR-R03G0402-004): for each variable in order, `RingTurns.plan` single moves of its delta (+1 on an exact half
// and on a ring of 2). A best setting with no changed control (the start solves) gives `trivial` with no tunes; the
// whole search still runs, so the count, work and certificate are those of the whole space. The certificate is the
// search's refutation when it holds at most 65,536 entries, else nil; counts saturate at 2⁶² inside `ProductSearch`.
// The target is judged again with `HarmonicArchipelagoField.judge`; should it not solve, the solver answers
// `undecided(work:)` with the work spent rather than a witness it cannot back (this cannot happen while the evaluators
// decompose the judge). Contrast (clarification 5, second-pass clarification 3, research D7): the first move of
// `HarmonicArchipelagoPuzzle.moves(in: target)` whose `apply` result is not solved by the judge, with the judge's
// reason for that setting; nil (noContrast) when every move still solves. The contrast judgements are not counted as
// work. The level's move budget and `certifiedImpossible` flag are not read: a certified-impossible level is judged
// like any other. Integers only; no clock, no random source.
import VisualCoreMath
import VisualCoreSimulation

/// A refused solve request; nothing was computed.
public enum ArchipelagoSolverError: Error, Sendable, Equatable {
    /// The work budget is outside 1 … ``HarmonicArchipelagoSolver/maxBudget`` (the value found).
    case budget(Int)
    /// The start settings are refused: "count" when they do not hold one mode index and one phase step per island,
    /// else "island <i>" for the first island i whose mode index or phase step is outside its list or ring (a fixed
    /// control accepts only 0).
    case start(String)

    /// The stable reason code of every solver refusal: "r3-g04.solver". Cost: O(1).
    public var reasonCode: String { "r3-g04.solver" }
}

/// A puzzle move from a witness target that breaks the solution, and the reason a commit of it gives.
public struct ArchipelagoContrast: Sendable, Equatable {
    /// The puzzle move from the target: one control of an adjustable island tuned by −1 or +1.
    public let move: HarmonicArchipelagoPuzzle.Move
    /// `HarmonicArchipelagoField.judge`'s reason for the moved setting (the play's `blocked` reason while moves
    /// remain).
    public let reason: ArchipelagoReason

    /// A contrast of the given values (not checked). Exact; cost O(1).
    public init(move: HarmonicArchipelagoPuzzle.Move, reason: ArchipelagoReason) {
        self.move = move
        self.reason = reason
    }
}

/// The proof that a level is solvable from a start: the setting of fewest tunes, the tunes that reach it, what the
/// search counted and the certificate of the whole space.
public struct ArchipelagoWitness: Sendable, Equatable {
    /// The solving setting of least tune distance from the start (fewest changed controls, then the lexicographically
    /// least variable values on a tie); fixed controls at 0.
    public let target: ArchipelagoSettings
    /// The single ±1 tunes from the start to the target: variables in order (per island its mode, then its phase),
    /// each the shorter way round its list or ring (+1 on an exact half). Empty exactly for a trivial result.
    public let tunes: [HarmonicArchipelagoPuzzle.Move]
    /// The least number of controls whose value differs from the start over all solving settings, 0 … variables.
    public let fewestMoves: Int
    /// The number of solving settings in the whole space, 1 … 2⁶² (saturating).
    public let solvingSettings: Int
    /// The visited search nodes (the root and every single assignment), 1 … the budget.
    public let work: Int
    /// The first puzzle move from the target (`HarmonicArchipelagoPuzzle.moves(in:)` order) that does not solve, with
    /// the judge's reason; nil when every move still solves (noContrast).
    public let contrast: ArchipelagoContrast?
    /// The refutation certificate of the whole space (dead ends and solutions in odometer order); nil when it would
    /// hold more than ``HarmonicArchipelagoSolver/certificateLimit`` entries.
    public let certificate: ProductRefutation?

    /// A witness of the given values (not checked; ``HarmonicArchipelagoSolver/solve(_:start:budget:)`` produces
    /// checked ones). Exact; cost O(tunes).
    public init(target: ArchipelagoSettings, tunes: [HarmonicArchipelagoPuzzle.Move], fewestMoves: Int,
                solvingSettings: Int, work: Int, contrast: ArchipelagoContrast?, certificate: ProductRefutation?) {
        self.target = target
        self.tunes = tunes
        self.fewestMoves = fewestMoves
        self.solvingSettings = solvingSettings
        self.work = work
        self.contrast = contrast
        self.certificate = certificate
    }

    /// The number of tunes: the least tune distance from the start, 0 … Σ over the variables of domain / 2. Cost: O(1).
    public var tuneCount: Int { tunes.count }

    /// True when exactly one setting solves the level (`solvingSettings` == 1). Cost: O(1).
    public var isUnique: Bool { solvingSettings == 1 }
}

/// What a solve found. Deterministic: the same level, start and budget always give the same result.
public enum ArchipelagoSolverResult: Sendable, Equatable {
    /// The start does not solve; the witness reaches the solving setting of fewest tunes.
    case solved(ArchipelagoWitness)
    /// The start already solves; the witness targets the start with no tunes and fewest moves 0.
    case trivial(ArchipelagoWitness)
    /// The whole search found no solving setting; `work` is the visited node count and `certificate` the refutation
    /// (nil past ``HarmonicArchipelagoSolver/certificateLimit`` entries).
    case unsolvable(work: Int, certificate: ProductRefutation?)
    /// No verdict: the search would visit more nodes than the budget (`work` is the budget), or, never expected, the
    /// judge refused the target the search chose (`work` is the work spent; see the file header).
    case undecided(work: Int)
}

/// The exact, budgeted solver of Harmonic Archipelago levels (see the file header for the rules).
public enum HarmonicArchipelagoSolver {
    /// The default work budget: 1,000,000 visited search nodes.
    public static let defaultBudget: Int = 1_000_000
    /// The largest accepted work budget: 100,000,000 visited search nodes.
    public static let maxBudget: Int = 100_000_000
    /// The most certificate entries (dead ends plus solutions) kept: 65,536.
    public static let certificateLimit: Int = 65_536

    /// The number of constraints of `level`: one per bridge, plus one per bridge pair i < j when the clearance is
    /// above 0; 1 … 8 + 28. Cost: O(1). Deterministic.
    public static func constraintCount(_ level: HarmonicArchipelagoLevel) -> Int {
        let bridges: Int = level.bridges.count
        return level.clearance > 0 ? bridges + bridges * (bridges - 1) / 2 : bridges
    }

    /// The decision depth of every constraint in solver numbering (bridges, then pairs i < j when the clearance is
    /// above 0): 1 + the largest variable index among the controls of the islands it reads, or 0 when those are all
    /// fixed. Values 0 … variables (at most 16).
    ///
    /// Cost: O(constraints + islands). Deterministic; depends only on the level.
    public static func decisionDepths(_ level: HarmonicArchipelagoLevel) -> [Int] {
        let last: [Int] = lastVariables(level)
        var result: [Int] = []
        for constraint in constraints(level) {
            var depth: Int = 0
            for island in islands(level, constraint) { depth = max(depth, last[island] + 1) }
            result.append(depth)
        }
        return result
    }

    /// Solves `level` from `start` (default: ``HarmonicArchipelagoPlay/start(of:)``) within `budget` visited search
    /// nodes.
    ///
    /// Range: `budget` 1 … ``maxBudget``; `start` one in-range mode index and phase step per island (fixed controls
    /// 0). Deterministic and identical on every platform (integer field, fixed search order). Cost: at most `budget`
    /// nodes, each the evaluators of the constraints of its depth (each at most 7 ticks of its bridges), plus one
    /// judgement of the target and at most 4 · islands judgements for the contrast; the certificate holds at most
    /// 65,536 entries.
    /// - Throws: ``ArchipelagoSolverError/budget(_:)`` for a budget out of range, then
    ///   ``ArchipelagoSolverError/start(_:)`` for start settings of the wrong count or with a value out of range.
    public static func solve(_ level: HarmonicArchipelagoLevel, start: ArchipelagoSettings? = nil,
                             budget: Int = defaultBudget) throws(ArchipelagoSolverError) -> ArchipelagoSolverResult {
        try solve(level, start: start, budget: budget, checkAtFullDepth: false)
    }

    /// The solve of ``solve(_:start:budget:)``, or with `checkAtFullDepth` the same search with every constraint
    /// evaluated only once all variables are set (plain enumeration; for the tests' early-deciding-versus-plain
    /// check).
    ///
    /// Both modes give the same kind, target, tunes, fewest moves, solving count and contrast; work and certificate
    /// differ (plain enumeration never cuts a branch early). Range, throws, cost and determinism: as `solve`.
    static func solve(_ level: HarmonicArchipelagoLevel, start: ArchipelagoSettings?, budget: Int,
                      checkAtFullDepth: Bool) throws(ArchipelagoSolverError) -> ArchipelagoSolverResult {
        guard budget >= 1 && budget <= maxBudget else { throw .budget(budget) }
        let origin: ArchipelagoSettings = try checkedStart(level, start)
        let variables: [Control] = controls(level)
        var sizes: [Int] = []
        var startValues: [Int] = []
        for control in variables {
            sizes.append(control.size)
            startValues.append(control.phase ? origin.steps[control.island] : origin.modes[control.island])
        }
        let numbered: [Constraint] = constraints(level)
        let depths: [Int] = decisionDepths(level)
        var checks: [[Int]] = Array(repeating: [], count: variables.count + 1)
        for index in 0..<numbered.count {
            checks[checkAtFullDepth ? variables.count : depths[index]].append(index)
        }
        var tracker: Tracker = Tracker(startValues: startValues, sizes: sizes)
        let outcome: ProductSearchOutcome
        do {
            outcome = try ProductSearch.run(
                domainSizes: sizes, budget: budget, keepLimit: certificateLimit,
                violated: { (prefix: [Int]) -> Int? in
                    firstViolated(level, origin: origin, variables: variables, constraints: numbered,
                                  checked: checks[prefix.count], prefix: prefix)
                },
                onSolution: { (setting: [Int]) -> Void in tracker.record(setting) })
        } catch {
            // Domains hold 2 … 16 values, at most 16 variables, and budget and keep limit are in range, so only a
            // budget the shared search refuses could arrive here; it is reported as this solver's budget refusal.
            switch error {
            case .budget: throw .budget(budget)
            default: preconditionFailure("validated search inputs refused: \(error)")
            }
        }
        if !outcome.finished { return .undecided(work: budget) }
        guard let best = tracker.best else {
            return .unsolvable(work: outcome.work, certificate: outcome.refutation)
        }
        let target: ArchipelagoSettings = settings(origin, variables: variables, values: best)
        guard HarmonicArchipelagoField.judge(level, settings: target).isSolved else {
            return .undecided(work: outcome.work)
        }
        let tunes: [HarmonicArchipelagoPuzzle.Move] = tunesBetween(variables, from: startValues, to: best)
        let breaking: ArchipelagoContrast? = contrast(level, target: target)
        let witness: ArchipelagoWitness = ArchipelagoWitness(target: target, tunes: tunes,
                                                             fewestMoves: tracker.fewestMoves,
                                                             solvingSettings: outcome.solutionCount,
                                                             work: outcome.work, contrast: breaking,
                                                             certificate: outcome.refutation)
        return tracker.bestChanged == 0 ? .trivial(witness) : .solved(witness)
    }

    // MARK: - Variables and constraints

    /// One search variable: a control of an island (its mode list when `phase` is false, its phase ring when true)
    /// with `size` values 0 … size − 1, size ≥ 2.
    struct Control: Sendable, Equatable {
        /// The island index.
        let island: Int
        /// Whether the control is the phase ring (true) or the mode list (false).
        let phase: Bool
        /// The domain size: the mode-list length or the step count.
        let size: Int
    }

    /// One constraint in solver numbering: a bridge, or a bridge pair `first` < `second` (clearance above 0 only).
    enum Constraint: Sendable, Equatable {
        /// Bridge `index` must pass its stones in order and touch no volume at every tick.
        case bridge(Int)
        /// Bridges `first` < `second` must keep the clearance at every tick.
        case pair(first: Int, second: Int)
    }

    /// The variables of `level` in `HarmonicArchipelagoPuzzle.moves(in:)` order: per island its mode control (more
    /// than one mode), then its phase control (more than one step). Cost: O(islands).
    static func controls(_ level: HarmonicArchipelagoLevel) -> [Control] {
        var result: [Control] = []
        for index in 0..<level.islands.count {
            let island: ArchipelagoIsland = level.islands[index]
            if island.modes.count > 1 { result.append(Control(island: index, phase: false, size: island.modes.count)) }
            if island.steps > 1 { result.append(Control(island: index, phase: true, size: island.steps)) }
        }
        return result
    }

    /// The constraints of `level` in solver numbering: bridges 0 … B − 1, then the pairs i < j (i outer) when the
    /// clearance is above 0. Cost: O(bridges²).
    static func constraints(_ level: HarmonicArchipelagoLevel) -> [Constraint] {
        var result: [Constraint] = []
        let count: Int = level.bridges.count
        for index in 0..<count { result.append(.bridge(index)) }
        if level.clearance > 0 {
            for first in 0..<count {
                for second in (first + 1)..<count { result.append(.pair(first: first, second: second)) }
            }
        }
        return result
    }

    /// The islands whose controls `constraint` reads: a bridge's `from` and `to`, a pair's four (with repeats).
    /// Cost: O(1).
    static func islands(_ level: HarmonicArchipelagoLevel, _ constraint: Constraint) -> [Int] {
        switch constraint {
        case .bridge(let index):
            let bridge: ArchipelagoBridge = level.bridges[index]
            return [bridge.from, bridge.to]
        case .pair(let first, let second):
            let a: ArchipelagoBridge = level.bridges[first]
            let b: ArchipelagoBridge = level.bridges[second]
            return [a.from, a.to, b.from, b.to]
        }
    }

    /// Per island the largest variable index of its controls, or −1 for a fixed island. Cost: O(islands).
    private static func lastVariables(_ level: HarmonicArchipelagoLevel) -> [Int] {
        var last: [Int] = Array(repeating: -1, count: level.islands.count)
        let variables: [Control] = controls(level)
        for index in 0..<variables.count { last[variables[index].island] = index }
        return last
    }

    /// Whether `constraint` holds at `settings` through the field's public evaluators. Cost: one evaluator.
    static func holds(_ level: HarmonicArchipelagoLevel, _ constraint: Constraint,
                      settings: ArchipelagoSettings) -> Bool {
        switch constraint {
        case .bridge(let index):
            return HarmonicArchipelagoField.bridgeHolds(level, bridge: index, settings: settings)
        case .pair(let first, let second):
            return HarmonicArchipelagoField.clearanceHolds(level, first: first, second: second, settings: settings)
        }
    }

    /// The settings `origin` with `values` on the first `values.count` variables. Exact; cost O(islands).
    static func settings(_ origin: ArchipelagoSettings, variables: [Control], values: [Int]) -> ArchipelagoSettings {
        var modes: [Int] = origin.modes
        var steps: [Int] = origin.steps
        for position in 0..<values.count {
            let control: Control = variables[position]
            if control.phase {
                steps[control.island] = values[position]
            } else {
                modes[control.island] = values[position]
            }
        }
        return ArchipelagoSettings(modes: modes, steps: steps)
    }

    /// The first constraint of `checked` (in number order) that fails on the prefix `prefix` (start values on the
    /// unassigned variables), or nil. Cost: O(islands) plus the checked evaluators.
    private static func firstViolated(_ level: HarmonicArchipelagoLevel, origin: ArchipelagoSettings,
                                      variables: [Control], constraints: [Constraint], checked: [Int],
                                      prefix: [Int]) -> Int? {
        if checked.isEmpty { return nil }
        let current: ArchipelagoSettings = settings(origin, variables: variables, values: prefix)
        for index in checked where !holds(level, constraints[index], settings: current) { return index }
        return nil
    }

    // MARK: - Witness parts

    /// The single ±1 tunes from the variable values `start` to `target`: variables in order, each
    /// `RingTurns.plan(from:to:count:)` moves of its delta. Range: both in range. Exact; cost O(variables + tunes).
    static func tunesBetween(_ variables: [Control], from start: [Int],
                             to target: [Int]) -> [HarmonicArchipelagoPuzzle.Move] {
        var tunes: [HarmonicArchipelagoPuzzle.Move] = []
        for position in 0..<variables.count {
            let control: Control = variables[position]
            let plan: (delta: Int, count: Int) = RingTurns.plan(from: start[position], to: target[position],
                                                                count: control.size)
            for _ in 0..<plan.count {
                tunes.append(HarmonicArchipelagoPuzzle.Move(island: control.island, phase: control.phase,
                                                            by: plan.delta))
            }
        }
        return tunes
    }

    /// The first puzzle move from `target` (``HarmonicArchipelagoPuzzle/moves(in:)`` order, a nil `apply` skipped)
    /// whose judgement does not solve, with the judge's reason; nil when every move still solves.
    ///
    /// Range: `target` in range. Deterministic. Cost: at most 4 · islands judgements; not counted as work.
    static func contrast(_ level: HarmonicArchipelagoLevel, target: ArchipelagoSettings) -> ArchipelagoContrast? {
        let puzzle: HarmonicArchipelagoPuzzle = HarmonicArchipelagoPuzzle(level: level)
        for move in puzzle.moves(in: target) {
            guard let next = puzzle.apply(move, to: target) else { continue }
            let judgement: ArchipelagoJudgement = HarmonicArchipelagoField.judge(level, settings: next)
            if !judgement.isSolved, let reason = judgement.reason {
                return ArchipelagoContrast(move: move, reason: reason)
            }
        }
        return nil
    }

    // MARK: - Validation

    /// The validated start: ``HarmonicArchipelagoPlay/start(of:)`` when `start` is nil.
    private static func checkedStart(_ level: HarmonicArchipelagoLevel,
                                     _ start: ArchipelagoSettings?) throws(ArchipelagoSolverError)
        -> ArchipelagoSettings {
        guard let start else { return HarmonicArchipelagoPlay.start(of: level) }
        let count: Int = level.islands.count
        guard start.modes.count == count && start.steps.count == count else { throw .start("count") }
        for index in 0..<count {
            let island: ArchipelagoIsland = level.islands[index]
            let mode: Int = start.modes[index]
            let step: Int = start.steps[index]
            if mode < 0 || mode >= island.modes.count || step < 0 || step >= island.steps {
                throw .start("island \(index)")
            }
        }
        return start
    }

    // MARK: - Solutions

    /// Keeps the best solving value vector and the fewest changed controls.
    private struct Tracker {
        /// The start value of each variable.
        let startValues: [Int]
        /// The domain size of each variable.
        let sizes: [Int]
        /// The best value vector so far.
        var best: [Int]? = nil
        /// Its tune distance from the start.
        var bestDistance: Int = Int.max
        /// Its changed controls.
        var bestChanged: Int = Int.max
        /// The fewest changed controls over the solving settings seen.
        var fewestMoves: Int = Int.max

        init(startValues: [Int], sizes: [Int]) {
            self.startValues = startValues
            self.sizes = sizes
        }

        /// Records the solution `values` (one per variable, odometer order): compared by (distance, changed); the
        /// first of a tie is kept, which is the lexicographically least.
        mutating func record(_ values: [Int]) {
            var distance: Int = 0
            var changed: Int = 0
            for position in 0..<values.count {
                distance += RingTurns.distance(from: startValues[position], to: values[position],
                                               count: sizes[position])
                if values[position] != startValues[position] { changed += 1 }
            }
            fewestMoves = min(fewestMoves, changed)
            if best != nil {
                if distance > bestDistance { return }
                if distance == bestDistance && changed >= bestChanged { return }
            }
            best = values
            bestDistance = distance
            bestChanged = changed
        }
    }
}
