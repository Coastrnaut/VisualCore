// PrismSymphonySolver — feature R03-G03-02 T-R03G0302-008 (agent B) (FR-R03G0302-001 … 006, 008, 011;
// SC-R03G0302-001 … 003, 007; clarifications 1 … 7 and 10; research D2, D3, D7; contract
// specs/r03-g03-02-deterministic-solver-proof-and-repl/contracts/prism-symphony-solver.md). The exact, budgeted solver
// of a Prism Symphony level: the setting of fewest prism turns from a start, the ±1 turns that reach it, the fewest
// direct sets any solution needs, the count of solving settings, a refutation certificate over the shared
// `ProductSearch` and one contrasting puzzle move with the block reason a commit of it gives.
//
// Validation order: budget (1 … 100,000,000), then start (default the level's start settings): one index per prism
// ("count"), then each index inside its prism's allowed list ("prism <p>"); the first bad value throws
// `PrismSolverError` (reason code "r3-g03.solver") before any work.
//
// Variables and constraints (clarifications 2 and 7, research D2): the variables are the adjustable prisms in level
// order, variable i taking the indices 0 … allowed.count − 1 ascending; fixed prisms stay at index 0. Constraints are
// numbered junctions first (level order), then the listed neighbour pairs (stored order), then the implied pairs
// (`PrismSymphonyLevel.impliedPairs` order). A junction depends on the prisms path[0 ..< at[v]] of each voice v; a
// pair on the prisms path[0 ..< k] of each of its two positions. Its decision depth is 1 + the variable index of its
// last adjustable dependency, or 0 when it depends on fixed prisms only. When a prefix of p variables is assigned, the
// constraints of depth p are checked in number order with the hues of `PrismSymphonyField.hues` (unassigned variables
// at index 0: no decided constraint reads them); the first violated one ends the branch as a dead end naming it. A
// junction is violated when `ChordKind.roots(sounding:)` of its three hues, filtered to its fixed root when it has
// one, is empty; a pair when its two hues are equal. This is exactly the judge's rule, so no dead end contains a
// solving setting. The internal `checkAtFullDepth` variant checks every constraint only at the full depth (a plain
// enumeration with the same judgement) for the propagating-versus-plain comparison of the tests.
//
// Work (clarification 6): one visited node of `ProductSearch` (the root and every single assignment); when the search
// would visit node budget + 1 the result is `undecided(work: budget)`, never a verdict. Every surviving full setting
// is judged again with `PrismSymphonyField.judge`; should the two ever disagree the solver answers
// `undecided(work:)` with the work spent rather than a witness it cannot back (this cannot happen: both apply the
// same rules to the same hues).
//
// Choice (clarification 1, research D3): among the solving settings the least turn distance Σ over adjustable prisms
// of min(d, n − d), d = (target − start) mod n, then the fewest changed prisms, then the lexicographically least
// index vector. Fewest sets is the least number of changed prisms over all solving settings. Turns: for each
// adjustable prism in level order, d moves of +1 when d ≤ n − d (an exact half turns +1), else n − d moves of −1. A
// best setting at distance 0 (the start solves) gives `trivial` with no turns; the whole search still runs, so the
// count, work and certificate are those of the whole space. The certificate is the search's refutation when it holds
// at most 65,536 entries, else nil. Contrast (clarification 5, research D7): `PrismSymphonyPuzzle.moves(in: target)`
// in order (adjustable prisms in level order, −1 before +1); the first whose judgement does not solve, with
// `PrismSymphonyPlay.block(of:)` of that judgement; nil (noContrast) when every move still solves. The contrast
// judgements are not counted as work. The level's move budget and `certifiedImpossible` flag are not read: a
// certified-impossible level is judged like any other. Integers only; no clock, no random source.
import VisualCoreMath
import VisualCoreSimulation

/// A refused solve request; nothing was computed.
public enum PrismSolverError: Error, Sendable, Equatable {
    /// The work budget is outside 1 … ``PrismSymphonySolver/maxBudget`` (the value found).
    case budget(Int)
    /// The start settings are refused: "count" when they do not hold one index per prism, else "prism <p>" for the
    /// first prism p whose index is outside its allowed list (a fixed prism accepts only 0).
    case start(String)

    /// The stable reason code of every solver refusal: "r3-g03.solver". Cost: O(1).
    public var reasonCode: String { "r3-g03.solver" }
}

/// A puzzle move from a witness target that breaks the solution, and the block reason a commit of it gives.
public struct PrismContrast: Sendable, Equatable {
    /// The puzzle move from the target: an adjustable prism turned by −1 or +1.
    public let move: PrismMove
    /// `PrismSymphonyPlay`'s block rule applied to the judgement of the moved setting.
    public let block: PrismBlock

    /// A contrast of the given values (not checked). Exact; cost O(1).
    public init(move: PrismMove, block: PrismBlock) {
        self.move = move
        self.block = block
    }
}

/// The proof that a level is solvable from a start: the setting of fewest turns, the turns that reach it, what the
/// search counted and the certificate of the whole space.
public struct PrismWitness: Sendable, Equatable {
    /// The solving setting of least turn distance from the start (fewest changed prisms, then the lexicographically
    /// least indices on a tie); fixed prisms at 0.
    public let target: PrismSettings
    /// The single ±1 turns from the start to the target: adjustable prisms in level order, each the shorter way round
    /// its allowed list (+1 on an exact half). Empty exactly for a trivial result.
    public let turns: [PrismMove]
    /// The least number of prisms whose index differs from the start over all solving settings, 0 … prisms.
    public let fewestSets: Int
    /// The number of solving settings in the whole space, 1 … 2⁶² (saturating).
    public let solvingSettings: Int
    /// The visited search nodes (the root and every single assignment), 1 … the budget.
    public let work: Int
    /// The first puzzle move from the target (−1 before +1, adjustable prisms in level order) that does not solve,
    /// with its block; nil when every move still solves (noContrast).
    public let contrast: PrismContrast?
    /// The refutation certificate of the whole space (dead ends and solutions in odometer order); nil when it would
    /// hold more than ``PrismSymphonySolver/certificateLimit`` entries.
    public let certificate: ProductRefutation?

    /// A witness of the given values (not checked; ``PrismSymphonySolver/solve(_:start:budget:)`` produces checked
    /// ones). Exact; cost O(turns).
    public init(target: PrismSettings, turns: [PrismMove], fewestSets: Int, solvingSettings: Int, work: Int,
                contrast: PrismContrast?, certificate: ProductRefutation?) {
        self.target = target
        self.turns = turns
        self.fewestSets = fewestSets
        self.solvingSettings = solvingSettings
        self.work = work
        self.contrast = contrast
        self.certificate = certificate
    }

    /// The number of turns: the least turn distance from the start, 0 … Σ allowed.count / 2. Cost: O(1).
    public var turnCount: Int { turns.count }

    /// True when exactly one setting solves the level (`solvingSettings` == 1). Cost: O(1).
    public var isUnique: Bool { solvingSettings == 1 }
}

/// What a solve found. Deterministic: the same level, start and budget always give the same result.
public enum PrismSolverResult: Sendable, Equatable {
    /// The start does not solve; the witness reaches the solving setting of fewest turns.
    case solved(PrismWitness)
    /// The start already solves; the witness targets the start with no turns.
    case trivial(PrismWitness)
    /// The whole search found no solving setting; `work` is the visited node count and `certificate` the refutation
    /// (nil past ``PrismSymphonySolver/certificateLimit`` entries).
    case unsolvable(work: Int, certificate: ProductRefutation?)
    /// No verdict: the search would visit more nodes than the budget (`work` is the budget), or, never expected, the
    /// judge refused a setting the search reported (`work` is the work spent; see the file header).
    case undecided(work: Int)
}

/// The exact, budgeted solver of Prism Symphony levels (see the file header for the rules).
public enum PrismSymphonySolver {
    /// The default work budget: 1,000,000 visited search nodes.
    public static let defaultBudget: Int = 1_000_000
    /// The largest accepted work budget: 100,000,000 visited search nodes.
    public static let maxBudget: Int = 100_000_000
    /// The most certificate entries (dead ends plus solutions) kept: 65,536.
    public static let certificateLimit: Int = 65_536

    /// The number of constraints of `level`: junctions + listed neighbour pairs + implied pairs (at most
    /// 6 + 32 + 72). Cost: O(prisms · path). Deterministic.
    public static func constraintCount(_ level: PrismSymphonyLevel) -> Int {
        level.junctions.count + level.neighbours.count + level.impliedPairs.count
    }

    /// The decision depth of every constraint in solver numbering (junctions, listed pairs, implied pairs): 1 + the
    /// index in ``PrismSymphonyLevel/adjustablePrisms`` of its last adjustable dependency, or 0 when it depends on
    /// fixed prisms only. Values 0 … adjustable prisms.
    ///
    /// Cost: O(constraints · path). Deterministic; depends only on the level.
    public static func decisionDepths(_ level: PrismSymphonyLevel) -> [Int] {
        var variableOf: [Int] = Array(repeating: -1, count: level.prisms.count)
        let variables: [Int] = level.adjustablePrisms
        for index in 0..<variables.count { variableOf[variables[index]] = index }
        var result: [Int] = []
        for constraint in constraints(level) {
            var depth: Int = 0
            for prism in dependencies(level, constraint) where variableOf[prism] >= 0 {
                depth = max(depth, variableOf[prism] + 1)
            }
            result.append(depth)
        }
        return result
    }

    /// Solves `level` from `start` (default: the level's start settings) within `budget` visited search nodes.
    ///
    /// Range: `budget` 1 … ``maxBudget``; `start` one index per prism inside its allowed list. Deterministic and
    /// identical on every platform (integer hues, fixed search order). Cost: at most `budget` nodes, each one hue
    /// table (O(prisms)) and the constraints of its depth, plus one judgement per solving setting and at most
    /// 2 · adjustable prisms judgements for the contrast; the certificate holds at most 65,536 entries.
    /// - Throws: ``PrismSolverError/budget(_:)`` for a budget out of range, then ``PrismSolverError/start(_:)`` for
    ///   start settings of the wrong count or with an index out of range.
    public static func solve(_ level: PrismSymphonyLevel, start: PrismSettings? = nil,
                             budget: Int = defaultBudget) throws(PrismSolverError) -> PrismSolverResult {
        try solve(level, start: start, budget: budget, checkAtFullDepth: false)
    }

    /// The solve of ``solve(_:start:budget:)``, or with `checkAtFullDepth` the same search with every constraint
    /// checked only once all variables are set (plain enumeration; for the tests' propagating-versus-plain check).
    ///
    /// Both modes give the same target, turns, fewest sets, solving count and contrast; work and certificate differ
    /// (plain enumeration never cuts a branch early). Range, throws and determinism: as `solve`.
    static func solve(_ level: PrismSymphonyLevel, start: PrismSettings?, budget: Int,
                      checkAtFullDepth: Bool) throws(PrismSolverError) -> PrismSolverResult {
        guard budget >= 1 && budget <= maxBudget else { throw .budget(budget) }
        let origin: PrismSettings = try checkedStart(level, start)
        let variables: [Int] = level.adjustablePrisms
        var domainSizes: [Int] = []
        for prism in variables { domainSizes.append(level.prisms[prism].allowed.count) }
        let numbered: [PrismConstraint] = constraints(level)
        let depths: [Int] = decisionDepths(level)
        var checks: [[Int]] = Array(repeating: [], count: variables.count + 1)
        for index in 0..<numbered.count {
            checks[checkAtFullDepth ? variables.count : depths[index]].append(index)
        }
        var tracker: Tracker = Tracker(level: level, origin: origin, variables: variables)
        let outcome: ProductSearchOutcome
        do {
            outcome = try ProductSearch.run(
                domainSizes: domainSizes, budget: budget, keepLimit: certificateLimit,
                violated: { (prefix: [Int]) -> Int? in
                    firstViolated(level, variables: variables, constraints: numbered,
                                  checked: checks[prefix.count], prefix: prefix)
                },
                onSolution: { (setting: [Int]) -> Void in tracker.record(setting) })
        } catch {
            // Domains hold 2 … 11 values, at most 24 variables, and budget and keep limit are in range, so only a
            // budget the shared search refuses could arrive here; it is reported as this solver's budget refusal.
            switch error {
            case .budget: throw .budget(budget)
            default: preconditionFailure("validated search inputs refused: \(error)")
            }
        }
        if !outcome.finished { return .undecided(work: budget) }
        if tracker.disagreed { return .undecided(work: outcome.work) }
        guard let target = tracker.best else {
            return .unsolvable(work: outcome.work, certificate: outcome.refutation)
        }
        let settings: PrismSettings = PrismSettings(indices: target)
        let turns: [PrismMove] = turnsBetween(level, from: origin, to: settings)
        let witness: PrismWitness = PrismWitness(target: settings, turns: turns, fewestSets: tracker.fewestSets,
                                                 solvingSettings: outcome.solutionCount, work: outcome.work,
                                                 contrast: contrast(level, target: settings),
                                                 certificate: outcome.refutation)
        return turns.isEmpty ? .trivial(witness) : .solved(witness)
    }

    // MARK: - Constraints

    /// One constraint in solver numbering: a junction by index, or a neighbour pair (listed or implied).
    enum PrismConstraint: Sendable, Equatable {
        /// Junction `index` must sound its chord (at its fixed root when it has one).
        case junction(Int)
        /// The two positions of the pair must carry different hues.
        case pair(NeighbourPair)
    }

    /// The constraints of `level` in solver numbering: junctions, listed pairs, implied pairs. Cost: O(prisms · path).
    static func constraints(_ level: PrismSymphonyLevel) -> [PrismConstraint] {
        var result: [PrismConstraint] = []
        for index in 0..<level.junctions.count { result.append(.junction(index)) }
        for pair in level.neighbours { result.append(.pair(pair)) }
        for pair in level.impliedPairs { result.append(.pair(pair)) }
        return result
    }

    /// The prisms `constraint` reads: path[0 ..< k] of each voice position it compares (with repeats). Cost: O(path).
    static func dependencies(_ level: PrismSymphonyLevel, _ constraint: PrismConstraint) -> [Int] {
        var positions: [VoicePosition] = []
        switch constraint {
        case .junction(let index):
            let junction: ChordJunction = level.junctions[index]
            for voice in 0..<PrismSymphonyLevel.voiceCount {
                positions.append(VoicePosition(voice: voice, k: junction.at[voice]))
            }
        case .pair(let pair):
            positions.append(pair.a)
            positions.append(pair.b)
        }
        var prisms: [Int] = []
        for position in positions {
            let path: [Int] = level.voices[position.voice].path
            for step in 0..<position.k { prisms.append(path[step]) }
        }
        return prisms
    }

    /// Whether `constraint` holds on the hue table `hues` (the judge's chord and pair rules). Cost: O(12).
    static func holds(_ level: PrismSymphonyLevel, _ constraint: PrismConstraint, hues: [[HueStep]]) -> Bool {
        switch constraint {
        case .junction(let index):
            let junction: ChordJunction = level.junctions[index]
            var sounding: [HueStep] = []
            for voice in 0..<PrismSymphonyLevel.voiceCount { sounding.append(hues[voice][junction.at[voice]]) }
            let roots: [HueStep] = junction.kind.roots(sounding: sounding)
            guard let fixed = junction.root else { return !roots.isEmpty }
            for root in roots where root.rawValue == fixed { return true }
            return false
        case .pair(let pair):
            return hues[pair.a.voice][pair.a.k] != hues[pair.b.voice][pair.b.k]
        }
    }

    /// The first constraint of `checked` (in number order) violated by the variable prefix `prefix`, or nil.
    /// Unassigned variables and fixed prisms are at index 0. Cost: one hue table plus the checked constraints.
    private static func firstViolated(_ level: PrismSymphonyLevel, variables: [Int], constraints: [PrismConstraint],
                                      checked: [Int], prefix: [Int]) -> Int? {
        if checked.isEmpty { return nil }
        var indices: [Int] = Array(repeating: 0, count: level.prisms.count)
        for position in 0..<prefix.count { indices[variables[position]] = prefix[position] }
        let table: [[HueStep]] = PrismSymphonyField.hues(level, PrismSettings(indices: indices))
        for constraint in checked where !holds(level, constraints[constraint], hues: table) { return constraint }
        return nil
    }

    // MARK: - Witness parts

    /// The turn distance from `start` to `target`: Σ over adjustable prisms of min(d, n − d), d = (target − start)
    /// mod n (``RingTurns/distance(from:to:count:)``). Range: both settings one in-range index per prism. Exact; cost
    /// O(prisms).
    static func turnDistance(_ level: PrismSymphonyLevel, from start: PrismSettings, to target: PrismSettings) -> Int {
        var total: Int = 0
        for prism in level.adjustablePrisms {
            let count: Int = level.prisms[prism].allowed.count
            total += RingTurns.distance(from: start.indices[prism], to: target.indices[prism], count: count)
        }
        return total
    }

    /// The single ±1 turns from `start` to `target`: adjustable prisms in level order, d turns of +1 when d ≤ n − d,
    /// else n − d turns of −1 (``RingTurns/plan(from:to:count:)``). Range: both settings in range. Exact; cost
    /// O(prisms + turns).
    static func turnsBetween(_ level: PrismSymphonyLevel, from start: PrismSettings,
                             to target: PrismSettings) -> [PrismMove] {
        var turns: [PrismMove] = []
        for prism in level.adjustablePrisms {
            let count: Int = level.prisms[prism].allowed.count
            let plan: (delta: Int, count: Int) = RingTurns.plan(from: start.indices[prism], to: target.indices[prism],
                                                                count: count)
            for _ in 0..<plan.count { turns.append(PrismMove(prism: prism, delta: plan.delta)) }
        }
        return turns
    }

    /// The first puzzle move from `target` (``PrismSymphonyPuzzle/moves(in:)`` order, a nil `apply` skipped) whose
    /// judgement does not solve, with `PrismSymphonyPlay`'s block of that judgement; nil when every move still solves.
    ///
    /// Range: `target` in range. Deterministic. Cost: at most 2 · adjustable prisms judgements; not counted as work.
    static func contrast(_ level: PrismSymphonyLevel, target: PrismSettings) -> PrismContrast? {
        let found: (move: PrismMove, reason: PrismBlock)? = PuzzleContrast.first(
            PrismSymphonyPuzzle(level: level), from: target,
            reason: { (next: PrismSettings) -> PrismBlock? in
                let judgement: PrismJudgement = PrismSymphonyField.judge(level, next)
                return judgement.isSolved ? nil : PrismSymphonyPlay.block(of: judgement)
            })
        guard let found else { return nil }
        return PrismContrast(move: found.move, block: found.reason)
    }

    // MARK: - Validation

    /// The validated start: the level's start settings when `start` is nil.
    private static func checkedStart(_ level: PrismSymphonyLevel,
                                     _ start: PrismSettings?) throws(PrismSolverError) -> PrismSettings {
        guard let start else { return level.startSettings }
        guard start.indices.count == level.prisms.count else { throw .start("count") }
        for prism in 0..<level.prisms.count
        where start.indices[prism] < 0 || start.indices[prism] >= level.prisms[prism].allowed.count {
            throw .start("prism \(prism)")
        }
        return start
    }

    // MARK: - Solutions

    /// Keeps the best solving setting, the fewest sets and whether the judge ever disagreed with the search.
    private struct Tracker {
        let level: PrismSymphonyLevel
        let origin: PrismSettings
        let variables: [Int]
        /// The best full index vector so far.
        var best: [Int]? = nil
        /// Its turn distance from the origin.
        var bestTurns: Int = Int.max
        /// Its changed prisms.
        var bestChanged: Int = Int.max
        /// The fewest changed prisms over the solving settings seen.
        var fewestSets: Int = Int.max
        /// Set when the search reported a setting the judge does not solve.
        var disagreed: Bool = false

        init(level: PrismSymphonyLevel, origin: PrismSettings, variables: [Int]) {
            self.level = level
            self.origin = origin
            self.variables = variables
        }

        /// Records the solution `setting` (variable values): judged again, then compared by (turns, changed, indices).
        mutating func record(_ setting: [Int]) {
            var indices: [Int] = Array(repeating: 0, count: level.prisms.count)
            for position in 0..<setting.count { indices[variables[position]] = setting[position] }
            let settings: PrismSettings = PrismSettings(indices: indices)
            guard PrismSymphonyField.judge(level, settings).isSolved else {
                disagreed = true
                return
            }
            let turns: Int = PrismSymphonySolver.turnDistance(level, from: origin, to: settings)
            var changed: Int = 0
            for prism in 0..<indices.count where indices[prism] != origin.indices[prism] { changed += 1 }
            fewestSets = min(fewestSets, changed)
            if let current = best {
                if turns > bestTurns { return }
                if turns == bestTurns && changed > bestChanged { return }
                if turns == bestTurns && changed == bestChanged && !Self.precedes(indices, current) { return }
            }
            best = indices
            bestTurns = turns
            bestChanged = changed
        }

        /// Whether `a` comes before `b` lexicographically (equal lengths).
        static func precedes(_ a: [Int], _ b: [Int]) -> Bool {
            for i in 0..<min(a.count, b.count) where a[i] != b[i] { return a[i] < b[i] }
            return false
        }
    }
}
