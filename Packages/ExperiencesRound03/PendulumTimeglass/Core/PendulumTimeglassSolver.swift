// PendulumTimeglassSolver — feature R03-G19-02 T-R03G1902-004 (agent A) (FR-R03G1902-001 … 008, 011; clarifications
// of the specify and clarify sessions of 2026-12-25; research S1, S2, S4, S5, S6, S10; contract
// specs/r03-g19-02-deterministic-solver-proof-and-repl/contracts/solver.md). The exact, budgeted solver of a Pendulum
// Timeglass level: the schedule of fewest toggles from a start, the toggles that reach it, the count of synchronizing
// schedules, a refutation certificate over the shared `ProductSearch` and one contrasting toggle with the judgement it
// earns. Modelled on Photon Orchard's solver (R03-G17-02), over the shared, game-free `CheapestDialSearch.run`
// unchanged: every hold bit is a two-position switch, a line (`wraps` false), not a ring.
//
// Validation order (clarify Q4): budget (1 … 100,000,000), then start (default the level's `startSchedule`), which must
// be a board of the level (`PendulumTimeglassPuzzle.isBoard`, "board"); the first refusal throws
// `TimeglassSolverError` (reason code "r3-g19.solver") before any work.
//
// Entries (research S4): `PendulumTimeglassRun.domainSizes(level)`, per free pendulum in index order, per slot
// 0 ..< loop, one entry of 2 values (1 = held); entry e is free pendulum `freePendulums[e / loop]`, slot `e % loop`.
// Locked pendulums are not entries; `schedule(_:values:)` holds them at their start slots. The start entry is 1
// exactly when that pendulum is listed in the start's slot. Constraints (R03-G19-01): 0 a decided pendulum never on
// its mark in the window, 1 a contact among the decided pendulums before they align (or no alignment). Dead ends: at
// every prefix, the root included, `PendulumTimeglassRun.firstViolation(level, prefix:)`, sound on prefixes (only
// pendulums whose whole loop is in the prefix are judged) and exact on full vectors, so a solution is a schedule the
// run synchronizes physically (`certifiedImpossible` plays no part).
//
// Whole-loop memo (clarify Q2, research S2): the judgement of a prefix of length m equals that of its first c · loop
// entries (c = m / loop), so the internal `TimeglassJudgementMemo` keeps one judgement per whole-loop depth
// c = 0 … F − 1 (F free pendulums, at most 4; keys of at most 24 entries) and runs the timeline only when a node's key
// differs from the kept one; a full vector (c = F) is judged once and not kept. The work count, the results and the
// certificate are those of `firstViolation` at every node; only the timeline runs fall (fx-small 721 of 1,351 nodes).
//
// Work and choice (research S1, S5): one visited node of `ProductSearch` (the root and every single assignment); when
// the search would visit node budget + 1 the result is `undecided(work:)` with the counted nodes. The shared keeper
// over `RingTurns.costRows(from:sizes:wraps:)` with `wraps` all false gives each entry cost 0 at its start value and 1
// otherwise, so the cost is the toggle count; solutions arrive in odometer order, so ties keep the first vector. Steps:
// `RingTurns.steps(from:to:sizes:wraps:)` entry by entry in index order (free pendulum ascending, slot ascending), each
// (e, ±1) mapped to `TimeglassToggle(pendulum: freePendulums[e / loop], slot: e % loop)`; toggles commute, so the
// puzzle accepts each one and the toggle count equals the cost. A best vector at cost 0 gives `trivial`; the whole
// search still runs, so the count, the work and the certificate are those of the whole space. The certificate is the
// search's refutation when it holds at most 65,536 entries, else nil. The target is judged again: its schedule must
// exist and `physicalJudge` be `synced`, else `undecided(work:)` rather than a witness the solver cannot back.
// Contrast (research S6): the shared `PuzzleContrast.first` over `PendulumTimeglassPuzzle.moves(in: target)` with the
// physical judgement when it is not `synced`; a toggle can keep the alignment, so the contrast is not always the first
// listed toggle, and nil when every toggle still synchronizes; not counted as work. `contradictsFlag` is the level's
// `certifiedImpossible` on a solved or trivial result. A nil from the shared step (never for a board) and a refusal of
// the shared search other than its budget refusal give `undecided(work: 0)`. Never traps; integers only; no clock, no
// random source.
import VisualCoreMath
import VisualCoreSimulation

/// A refused solve request; nothing was computed.
public enum TimeglassSolverError: Error, ReasonCodedError, Sendable, Equatable {
    /// The work budget is outside 1 … ``PendulumTimeglassSolver/maxBudget`` (the value found).
    case budget(Int)
    /// The start schedule is refused: "board" when it is not a board of the level
    /// (``PendulumTimeglassPuzzle/isBoard(_:)``: not `loop` slots, a slot not strictly ascending, an index of no
    /// pendulum, or a locked pendulum's holds changed).
    case start(String)

    /// The stable reason code of every solver refusal: "r3-g19.solver". Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g19.solver" }
}

/// A single toggle from a witness target after which the level no longer synchronizes, and the judgement it earns.
public struct TimeglassContrast: Sendable, Equatable {
    /// The toggle from the target (one of ``PendulumTimeglassPuzzle/moves(in:)``, accepted by
    /// ``PendulumTimeglassPuzzle/apply(_:to:)``): one free pendulum's hold in one slot switched on or off.
    public let move: TimeglassToggle
    /// ``PendulumTimeglassRun/physicalJudge(_:_:)`` of the toggled schedule: `contact(tick:first:second:)` or
    /// `unsynced`; never `synced` or `impossible`.
    public let reason: TimeglassJudgement

    /// A contrast of the given values (not checked). Exact; cost O(1).
    public init(move: TimeglassToggle, reason: TimeglassJudgement) {
        self.move = move
        self.reason = reason
    }
}

/// The proof that a level synchronizes from a start: the schedule of fewest toggles, the toggles that reach it, what
/// the search counted, a contrasting wrong toggle and the certificate of the whole space.
public struct TimeglassWitness: Sendable, Equatable {
    /// The synchronizing schedule of fewest toggles from the start (the first entry vector in odometer order on a
    /// tie); a board of the level whose ``PendulumTimeglassRun/physicalJudge(_:_:)`` is `synced`.
    public let target: TimeglassSchedule
    /// The toggles from the start to the target, entry by entry (free pendulum ascending, slot ascending). Every
    /// toggle is accepted by ``PendulumTimeglassPuzzle/apply(_:to:)`` in turn. Empty exactly for a trivial result.
    public let moves: [TimeglassToggle]
    /// The number of hold bits (entries) in which the target differs from the start, 0 … 32; equals ``moveCount``.
    public let changedEntries: Int
    /// The number of synchronizing schedules of the free pendulums in the whole space, 1 … 2³².
    public let solutionCount: Int
    /// The visited search nodes (the root and every single assignment), 1 … the budget.
    public let work: Int
    /// The first toggle from the target (``PendulumTimeglassPuzzle/moves(in:)`` order) whose schedule does not
    /// synchronize, with ``PendulumTimeglassRun/physicalJudge(_:_:)``'s judgement; nil when every toggle from the
    /// target still synchronizes (no contrast).
    public let contrast: TimeglassContrast?
    /// The refutation certificate of the whole space (dead ends and solutions in odometer order, domain sizes
    /// ``PendulumTimeglassRun/domainSizes(_:)``); nil when it would hold more than
    /// ``PendulumTimeglassSolver/certificateLimit`` entries.
    public let certificate: ProductRefutation?
    /// True when the level is marked `certifiedImpossible` although this witness synchronizes it (R03-G19-03 refuses
    /// such a level).
    public let contradictsFlag: Bool

    /// A witness of the given values (not checked; ``PendulumTimeglassSolver/solve(_:start:budget:)`` produces checked
    /// ones). Exact; cost O(moves).
    public init(target: TimeglassSchedule, moves: [TimeglassToggle], changedEntries: Int, solutionCount: Int,
                work: Int, contrast: TimeglassContrast?, certificate: ProductRefutation?, contradictsFlag: Bool) {
        self.target = target
        self.moves = moves
        self.changedEntries = changedEntries
        self.solutionCount = solutionCount
        self.work = work
        self.contrast = contrast
        self.certificate = certificate
        self.contradictsFlag = contradictsFlag
    }

    /// The number of toggles: the fewest from the start to any synchronizing schedule, 0 … 32. Cost: O(1).
    /// Deterministic.
    public var moveCount: Int { moves.count }

    /// True when exactly one schedule synchronizes (`solutionCount` == 1). Cost: O(1). Deterministic.
    public var isUnique: Bool { solutionCount == 1 }
}

/// What a solve found. Deterministic: the same level, start and budget always give the same result.
public enum TimeglassSolverResult: Sendable, Equatable {
    /// The start does not synchronize; the witness reaches the synchronizing schedule of fewest toggles.
    case solved(TimeglassWitness)
    /// The start already synchronizes (a board other than the level's start, which never does); the witness targets
    /// the start with no toggles and 0 changed entries.
    case trivial(TimeglassWitness)
    /// The whole search found no synchronizing schedule; `work` is the visited node count and `certificate` the
    /// refutation (nil past ``PendulumTimeglassSolver/certificateLimit`` entries).
    case unsolvable(work: Int, certificate: ProductRefutation?)
    /// No verdict: the search would visit more nodes than the budget (`work` is the counted nodes, the budget), the
    /// shared search refused for a reason other than its budget or its entries were malformed (`work` 0), or, never
    /// expected, the physical judgement did not pass the target the search chose (`work` is the work spent).
    case undecided(work: Int)
}

/// The exact, budgeted solver of Pendulum Timeglass levels (see the file header for the rules).
public enum PendulumTimeglassSolver {
    /// The default work budget: 4,000,000 visited search nodes (the largest test level searched to the end,
    /// r03-g19-quad, needs 14,701).
    public static let defaultBudget: Int = 4_000_000
    /// The largest accepted work budget: 100,000,000 visited search nodes.
    public static let maxBudget: Int = 100_000_000
    /// The most certificate entries (dead ends plus solutions) kept: 65,536.
    public static let certificateLimit: Int = 65_536

    /// Solves `level` from `start` (default: the level's `startSchedule`) within `budget` visited search nodes.
    ///
    /// Range: `budget` 1 … ``maxBudget``; `start` a board of the level (``PendulumTimeglassPuzzle/isBoard(_:)``).
    /// Deterministic and identical on every platform (integer run, fixed search order). Cost: at most `budget` nodes,
    /// with one timeline run (at most 480 shuttle steps and 726 pair tests) per node whose length is a multiple of the
    /// loop, plus one physical judgement of the target and at most 32 judgements for the contrast; the certificate
    /// holds at most 65,536 entries; memory one prefix of at most 32 entries and at most 4 kept judgements.
    /// - Throws: ``TimeglassSolverError/budget(_:)`` for a budget out of range, then ``TimeglassSolverError/start(_:)``
    ///   ("board") for a start schedule that is not a board of the level.
    public static func solve(_ level: PendulumTimeglassLevel, start: TimeglassSchedule? = nil,
                             budget: Int = defaultBudget) throws(TimeglassSolverError) -> TimeglassSolverResult {
        try searched(level, start: start, budget: budget).result
    }
}

// MARK: - The search (research S10: the timeline runs are observed by the tests through `@testable import`)

extension PendulumTimeglassSolver {
    /// ``solve(_:start:budget:)`` together with the number of timeline runs (``PendulumTimeglassRun``'s
    /// `firstViolation` calls) the whole-loop memo made: once per visited node whose length is a multiple of the loop.
    ///
    /// Range, refusals and cost as ``solve(_:start:budget:)``; `timelineRuns` is at most the work (fx-small 721 of
    /// 1,351 nodes). Deterministic.
    static func searched(_ level: PendulumTimeglassLevel, start: TimeglassSchedule?, budget: Int)
        throws(TimeglassSolverError) -> (result: TimeglassSolverResult, timelineRuns: Int) {
        guard budget >= 1 && budget <= maxBudget else { throw .budget(budget) }
        let origin: TimeglassSchedule = start ?? level.startSchedule
        guard PendulumTimeglassPuzzle(level: level).isBoard(origin) else { throw .start("board") }

        let free: [Int] = level.freePendulums
        let loop: Int = level.loop
        let sizes: [Int] = PendulumTimeglassRun.domainSizes(level)
        let count: Int = sizes.count
        let wraps: [Bool] = Array(repeating: false, count: count)
        // A board holds exactly `loop` slots, so every slot read below exists; the guard keeps it trap-free.
        guard loop >= 1, count == free.count * loop, origin.holds.count == loop else {
            return (.undecided(work: 0), 0)
        }
        var startValues: [Int] = []
        startValues.reserveCapacity(count)
        for pendulum in free {
            for slot in 0..<loop { startValues.append(origin.holds[slot].contains(pendulum) ? 1 : 0) }
        }

        var memo: TimeglassJudgementMemo = TimeglassJudgementMemo(level: level)
        let found: CheapestDialOutcome?
        do {
            found = try CheapestDialSearch.run(
                sizes: sizes, start: startValues, wraps: wraps, budget: budget, keepLimit: certificateLimit,
                violated: { (prefix: [Int]) -> Int? in memo.judge(prefix) })
        } catch {
            // Sizes are 2, at most 32 entries, and budget and keep limit are in range, so only a budget the shared
            // search refuses is expected here; any other refusal gives no verdict (never a trap).
            switch error {
            case .budget: throw .budget(budget)
            default: return (.undecided(work: 0), memo.runs)
            }
        }
        let runs: Int = memo.runs
        // Lengths agree, sizes are 2 and every start entry is 0 or 1, so the cost rows exist; a nil (never expected)
        // gives no verdict.
        guard let outcome = found else { return (.undecided(work: 0), runs) }
        let work: Int = outcome.search.work
        if !outcome.search.finished { return (.undecided(work: work), runs) }
        guard let best = outcome.best else {
            return (.unsolvable(work: work, certificate: outcome.search.refutation), runs)
        }
        guard let target = PendulumTimeglassRun.schedule(level, values: best),
              case .synced = PendulumTimeglassRun.physicalJudge(level, target),
              let steps = outcome.steps else {
            return (.undecided(work: work), runs)
        }
        var moves: [TimeglassToggle] = []
        moves.reserveCapacity(steps.count)
        for step in steps {
            // Steps carry deltas of +1 or −1 at indices inside the entries; anything else (never expected) gives no
            // verdict rather than a witness the solver cannot back.
            guard step.index >= 0, step.index < count, step.delta == 1 || step.delta == -1 else {
                return (.undecided(work: work), runs)
            }
            moves.append(TimeglassToggle(pendulum: free[step.index / loop], slot: step.index % loop))
        }
        let witness: TimeglassWitness = TimeglassWitness(
            target: target, moves: moves, changedEntries: outcome.bestChanged,
            solutionCount: outcome.search.solutionCount, work: work, contrast: contrast(level, target: target),
            certificate: outcome.search.refutation, contradictsFlag: level.certifiedImpossible)
        return (outcome.bestCost == 0 ? .trivial(witness) : .solved(witness), runs)
    }

    // MARK: - Witness parts

    /// The first toggle of ``PendulumTimeglassPuzzle/moves(in:)`` that ``PendulumTimeglassPuzzle/apply(_:to:)``
    /// accepts from `target` and whose schedule does not synchronize, with
    /// ``PendulumTimeglassRun/physicalJudge(_:_:)``'s judgement (`PuzzleContrast.first`, research S6); nil when every
    /// toggle still synchronizes. A toggle can keep the alignment (a bob held on its mark), so this is not always the
    /// first listed toggle.
    ///
    /// Range: `target` a board of the level. Deterministic. Cost: at most 32 judgements; not counted as work.
    static func contrast(_ level: PendulumTimeglassLevel, target: TimeglassSchedule) -> TimeglassContrast? {
        let found: (move: TimeglassToggle, reason: TimeglassJudgement)? = PuzzleContrast.first(
            PendulumTimeglassPuzzle(level: level), from: target,
            reason: { (schedule: TimeglassSchedule) -> TimeglassJudgement? in
                let judgement: TimeglassJudgement = PendulumTimeglassRun.physicalJudge(level, schedule)
                if case .synced = judgement { return nil }
                return judgement
            })
        guard let found else { return nil }
        return TimeglassContrast(move: found.move, reason: found.reason)
    }
}

// MARK: - The whole-loop judgement memo (clarify Q2, research S2)

/// The search's judgement of prefixes with one kept judgement per whole-loop depth: the run decides a free pendulum
/// only once all `loop` of its entries are in the prefix, so a prefix of length m is judged as its first c · loop
/// entries (c = m / loop). Depth c = 0 … F − 1 keeps one (key, judgement) pair, the key the first c · loop entries; a
/// node whose key matches reuses the kept judgement, otherwise the timeline runs and the pair is replaced; a full
/// vector (c = F) is judged and not kept, as no node descends from it.
///
/// Memory: at most F ≤ 4 kept pairs with keys of at most 24 entries; no state set. Deterministic.
struct TimeglassJudgementMemo: Sendable {
    /// The level whose run judges the prefixes.
    let level: PendulumTimeglassLevel
    /// The loop length, 2 … 8 for a checked level.
    let loop: Int
    /// The number of free pendulums F, 1 … 4 for a checked level: the depths 0 … F − 1 that keep a judgement.
    let depths: Int
    /// The kept key of every depth (nil before the first judgement at that depth).
    private var keys: [[Int]?]
    /// The kept judgement of every depth, valid where ``keys`` holds a key.
    private var judgements: [Int?]
    /// The timeline runs so far: one per ``PendulumTimeglassRun/firstViolation(_:prefix:)`` call.
    private(set) var runs: Int

    /// A memo for `level` with nothing kept and no run. Cost O(F).
    init(level: PendulumTimeglassLevel) {
        self.level = level
        self.loop = level.loop
        self.depths = level.freePendulums.count
        self.keys = Array(repeating: nil, count: level.freePendulums.count)
        self.judgements = Array(repeating: nil, count: level.freePendulums.count)
        self.runs = 0
    }

    /// The number of kept judgements, 0 … F. Cost O(F).
    var keptCount: Int {
        var kept: Int = 0
        for key in keys where key != nil { kept += 1 }
        return kept
    }

    /// ``PendulumTimeglassRun/firstViolation(_:prefix:)`` of `prefix`, reusing the kept judgement of its whole-loop
    /// depth when the key matches. Equal to the run's judgement on every prefix of entries 0 or 1 (a pendulum whose
    /// loop is only partly in the prefix is not judged). Cost: O(prefix) for the key, plus one timeline run on a miss
    /// or a full vector.
    mutating func judge(_ prefix: [Int]) -> Int? {
        let depth: Int = loop >= 1 ? prefix.count / loop : depths
        guard depth < depths else {
            runs += 1
            return PendulumTimeglassRun.firstViolation(level, prefix: prefix)
        }
        let key: [Int] = Array(prefix.prefix(depth * loop))
        if let kept = keys[depth], kept == key { return judgements[depth] }
        runs += 1
        let judgement: Int? = PendulumTimeglassRun.firstViolation(level, prefix: prefix)
        keys[depth] = key
        judgements[depth] = judgement
        return judgement
    }
}
