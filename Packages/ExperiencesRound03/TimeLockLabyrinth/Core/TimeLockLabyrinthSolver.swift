// TimeLockLabyrinthSolver — feature R03-G20-02 T-R03G2002-011 (agent C) (FR-R03G2002-001 … 008, 011; clarifications
// of the specify and clarify sessions of 2026-12-25; research S4 … S7, S10; contract
// specs/r03-g20-02-deterministic-solver-proof-and-repl/contracts/solver.md). The exact, budgeted solver of a Time-Lock
// Labyrinth level: the gate patterns of fewest toggles from a start, the toggles that reach them, the count of escaping
// pattern sets, a refutation certificate over the shared `ProductSearch` and one contrasting toggle with the judgement
// it earns. It writes no search of its own: the shared, game-free `BinaryBlockSearch.run` (every slot of a free gate a
// two-position line over `CheapestDialSearch.run`) and `BlockJudgementMemo` (one kept judgement per whole-gate depth)
// carry it, lifted from Pendulum Timeglass's solver (R03-G19-02) into VisualCoreSimulation by this feature.
//
// Validation order (clarify Q8): budget (1 … 100,000,000), then start (default the level's `startPatterns`), which
// must be a board of the level (`TimeLockLabyrinthPuzzle.isBoard`, "board"); the first refusal throws
// `LabyrinthSolverError` (reason code "r3-g20.solver") before any work.
//
// Entries (research S5): `TimeLockLabyrinthRun.domainSizes(level)`, per free gate in index order, per slot 0 ..< loop,
// one entry of 2 values (1 = open); entry e is free gate `freeGates[e / loop]`, slot `e % loop`. Locked gates are not
// entries; `patterns(_:values:)` keeps their stored patterns. The start entry (k, s) is
// `origin.gates[freeGates[k]][s]`.
// Constraints (R03-G20-01): 0 the traveler cannot arrive and hold the exit by the horizon, 1 a contact on the fixed
// part of the run. Dead ends: at every prefix, the root included, `TimeLockLabyrinthRun.firstViolation(level,
// prefix:)`, sound on prefixes (a free gate is decided only once all its `loop` slots are in the prefix, and the run
// waits for the first gate the traveler stands before undecided) and exact on full vectors, so a solution is a pattern
// set the run lets escape physically (`certifiedImpossible` plays no part).
//
// Whole-gate memo (research S1, S10): the judgement of a prefix of length m equals that of its first c · loop entries
// (c = m / loop), so `BlockJudgementMemo(blockSize: loop, blocks: F)` keeps one judgement per depth c = 0 … F − 1
// (F free gates, at most 6; keys of at most 40 entries) and runs the timeline only when a node's key differs from the
// kept one; a full vector is judged once and not kept. The work, the results and the certificate are those of
// `firstViolation` at every node; only the timeline runs fall (fx-small 3,281 of 6,151 nodes).
//
// Work and choice (research S6): one visited node of `ProductSearch` (the root and every single assignment); when the
// search would visit node budget + 1 the result is `undecided(work:)` with the counted nodes. The shared keeper gives
// each entry cost 0 at its start value and 1 otherwise, so the cost is the toggle count; solutions arrive in odometer
// order, so ties keep the first vector. The toggles are `BinaryBlockSearch`'s, entry by entry in index order (free gate
// ascending, slot ascending), each `BlockToggle(block: b, slot: s, _)` mapped to `LabyrinthToggle(gate: freeGates[b],
// slot: s)`; toggles commute, so the puzzle accepts each one and the toggle count equals the cost. A best vector at
// cost 0 gives `trivial`; the whole search still runs, so the count, the work and the certificate are those of the
// whole space. The certificate is the search's refutation when it holds at most 65,536 entries, else nil. The target
// is judged again: its patterns must exist and `physicalJudge` be `escaped`, else `undecided(work:)` rather than a
// witness the solver cannot back. Contrast (research S7): the shared `PuzzleContrast.first` over
// `TimeLockLabyrinthPuzzle.moves(in: target)` with the physical judgement when it is not `escaped`; a toggle of a slot
// the traveler never reads keeps the escape, so the contrast is not always the first listed toggle, and nil when every
// toggle still escapes; not counted as work. `contradictsFlag` is the level's `certifiedImpossible` on a solved or
// trivial result. A nil from the shared step (never for a board) and a refusal of the shared search other than its
// budget refusal give `undecided(work: 0)`. Never traps; integers only; no clock, no random source.
import VisualCoreMath
import VisualCoreSimulation

/// A refused solve request; nothing was computed.
///
/// Cost: O(1). Deterministic.
public enum LabyrinthSolverError: Error, ReasonCodedError, Sendable, Equatable {
    /// The work budget is outside 1 … ``TimeLockLabyrinthSolver/maxBudget`` (the value found).
    case budget(Int)
    /// The start patterns are refused: "board" when they are not a board of the level
    /// (``TimeLockLabyrinthPuzzle/isBoard(_:)``: not one list per gate, a list not `loop` long, a value other than 0
    /// and 1, or a locked gate's stored pattern changed).
    case start(String)

    /// The stable reason code of every solver refusal: "r3-g20.solver". Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g20.solver" }
}

/// A single toggle from a witness target after which the traveler no longer escapes, and the judgement it earns.
///
/// Cost: O(1) per stored member. Deterministic.
public struct LabyrinthContrast: Sendable, Equatable {
    /// The toggle from the target (one of ``TimeLockLabyrinthPuzzle/moves(in:)``, accepted by
    /// ``TimeLockLabyrinthPuzzle/apply(_:to:)``): one free gate's slot opened or closed.
    public let move: LabyrinthToggle
    /// ``TimeLockLabyrinthRun/physicalJudge(_:_:)`` of the toggled patterns: `caught(tick:sentinel:)` or `stranded`;
    /// never `escaped` or `impossible`.
    public let reason: LabyrinthJudgement

    /// A contrast of the given values (not checked). Exact; cost O(1).
    public init(move: LabyrinthToggle, reason: LabyrinthJudgement) {
        self.move = move
        self.reason = reason
    }
}

/// The proof that the traveler escapes from a start: the gate patterns of fewest toggles, the toggles that reach them,
/// what the search counted, a contrasting wrong toggle and the certificate of the whole space.
///
/// Cost: O(1) per stored member. Deterministic.
public struct LabyrinthWitness: Sendable, Equatable {
    /// The escaping patterns of fewest toggles from the start (the first entry vector in odometer order on a tie); a
    /// board of the level whose ``TimeLockLabyrinthRun/physicalJudge(_:_:)`` is `escaped`.
    public let target: LabyrinthPatterns
    /// The toggles from the start to the target, entry by entry (free gate ascending, slot ascending). Every toggle is
    /// accepted by ``TimeLockLabyrinthPuzzle/apply(_:to:)`` in turn. Empty exactly for a trivial result.
    public let moves: [LabyrinthToggle]
    /// The number of slots (entries) in which the target differs from the start, 0 … 48; equals ``moveCount``.
    public let changedEntries: Int
    /// The number of escaping pattern sets of the free gates in the whole space, 1 … 2⁴⁸.
    public let solutionCount: Int
    /// The visited search nodes (the root and every single assignment), 1 … the budget.
    public let work: Int
    /// The first toggle from the target (``TimeLockLabyrinthPuzzle/moves(in:)`` order) whose patterns do not let the
    /// traveler escape, with ``TimeLockLabyrinthRun/physicalJudge(_:_:)``'s judgement; nil when every toggle from the
    /// target still escapes (no contrast).
    public let contrast: LabyrinthContrast?
    /// The refutation certificate of the whole space (dead ends and solutions in odometer order, domain sizes
    /// ``TimeLockLabyrinthRun/domainSizes(_:)``); nil when it would hold more than
    /// ``TimeLockLabyrinthSolver/certificateLimit`` entries.
    public let certificate: ProductRefutation?
    /// True when the level is marked `certifiedImpossible` although this witness lets the traveler escape (R03-G20-03
    /// refuses such a level).
    public let contradictsFlag: Bool

    /// A witness of the given values (not checked; ``TimeLockLabyrinthSolver/solve(_:start:budget:)`` produces checked
    /// ones). Exact; cost O(moves).
    public init(target: LabyrinthPatterns, moves: [LabyrinthToggle], changedEntries: Int, solutionCount: Int,
                work: Int, contrast: LabyrinthContrast?, certificate: ProductRefutation?, contradictsFlag: Bool) {
        self.target = target
        self.moves = moves
        self.changedEntries = changedEntries
        self.solutionCount = solutionCount
        self.work = work
        self.contrast = contrast
        self.certificate = certificate
        self.contradictsFlag = contradictsFlag
    }

    /// The number of toggles: the fewest from the start to any escaping pattern set, 0 … 48. Cost: O(1).
    /// Deterministic.
    public var moveCount: Int { moves.count }

    /// True when exactly one pattern set escapes (`solutionCount` == 1). Cost: O(1). Deterministic.
    public var isUnique: Bool { solutionCount == 1 }
}

/// What a solve found. Deterministic: the same level, start and budget always give the same result.
///
/// Cost: O(1) per stored member.
public enum LabyrinthSolverResult: Sendable, Equatable {
    /// The start does not escape; the witness reaches the escaping patterns of fewest toggles.
    case solved(LabyrinthWitness)
    /// The start already escapes (a board other than the level's start, which never does); the witness targets the
    /// start with no toggles and 0 changed entries.
    case trivial(LabyrinthWitness)
    /// The whole search found no escaping pattern set; `work` is the visited node count and `certificate` the
    /// refutation (nil past ``TimeLockLabyrinthSolver/certificateLimit`` entries).
    case unsolvable(work: Int, certificate: ProductRefutation?)
    /// No verdict: the search would visit more nodes than the budget (`work` is the counted nodes, the budget), the
    /// shared search refused for a reason other than its budget or its entries were malformed (`work` 0), or, never
    /// expected, the physical judgement did not pass the target the search chose (`work` is the work spent).
    case undecided(work: Int)
}

/// The exact, budgeted solver of Time-Lock Labyrinth levels (see the file header for the rules).
///
/// Every member is a pure function of its arguments: deterministic on every platform, integer arithmetic only.
public enum TimeLockLabyrinthSolver {
    /// The default work budget: 4,000,000 visited search nodes (the largest test level searched to the end,
    /// r03-g20-fx-small, needs 6,151; r03-g20-wide stays undecided at it).
    public static let defaultBudget: Int = 4_000_000
    /// The largest accepted work budget: 100,000,000 visited search nodes.
    public static let maxBudget: Int = 100_000_000
    /// The most certificate entries (dead ends plus solutions) kept: 65,536.
    public static let certificateLimit: Int = 65_536

    /// Solves `level` from `start` (default: the level's `startPatterns`) within `budget` visited search nodes.
    ///
    /// Range: `budget` 1 … ``maxBudget``; `start` a board of the level (``TimeLockLabyrinthPuzzle/isBoard(_:)``).
    /// Deterministic and identical on every platform (integer run, fixed search order). Cost: at most `budget` nodes,
    /// with one timeline run (at most 120 traveler moves, 360 shuttle steps and 726 pair tests) per node whose length
    /// is a multiple of the loop, plus one physical judgement of the target and at most 48 judgements for the contrast;
    /// the certificate holds at most 65,536 entries; memory one prefix of at most 48 entries and at most 6 kept
    /// judgements.
    /// - Throws: ``LabyrinthSolverError/budget(_:)`` for a budget out of range, then ``LabyrinthSolverError/start(_:)``
    ///   ("board") for start patterns that are not a board of the level.
    public static func solve(_ level: TimeLockLabyrinthLevel, start: LabyrinthPatterns? = nil,
                             budget: Int = defaultBudget) throws(LabyrinthSolverError) -> LabyrinthSolverResult {
        try searched(level, start: start, budget: budget).result
    }
}

// MARK: - The search (research S10: the timeline runs are observed by the tests through `@testable import`)

extension TimeLockLabyrinthSolver {
    /// ``solve(_:start:budget:)`` together with the number of timeline runs (``TimeLockLabyrinthRun``'s
    /// `firstViolation` calls) the whole-gate memo made: once per visited node whose length is a multiple of the loop
    /// and whose key differs from the kept one, and once per full vector.
    ///
    /// Range, refusals and cost as ``solve(_:start:budget:)``; `timelineRuns` is at most the work (fx-small 3,281 of
    /// 6,151 nodes). Deterministic.
    static func searched(_ level: TimeLockLabyrinthLevel, start: LabyrinthPatterns?, budget: Int)
        throws(LabyrinthSolverError) -> (result: LabyrinthSolverResult, timelineRuns: Int) {
        guard budget >= 1 && budget <= maxBudget else { throw .budget(budget) }
        let origin: LabyrinthPatterns = start ?? level.startPatterns
        guard TimeLockLabyrinthPuzzle(level: level).isBoard(origin) else { throw .start("board") }

        let free: [Int] = level.freeGates
        let loop: Int = level.loop
        var startValues: [Int] = []
        startValues.reserveCapacity(free.count * loop)
        // A board holds one list of exactly `loop` values per gate, so every slot read below exists; the guard keeps
        // it trap-free.
        for gate in free {
            guard gate >= 0, gate < origin.gates.count, origin.gates[gate].count == loop else {
                return (.undecided(work: 0), 0)
            }
            for slot in 0..<loop { startValues.append(origin.gates[gate][slot]) }
        }

        var memo: BlockJudgementMemo = BlockJudgementMemo(blockSize: loop, blocks: free.count)
        let found: BinaryBlockOutcome?
        do {
            found = try BinaryBlockSearch.run(
                blockSize: loop, blocks: free.count, start: startValues, budget: budget, keepLimit: certificateLimit,
                violated: { (prefix: [Int]) -> Int? in
                    memo.judge(prefix, using: { (judged: [Int]) -> Int? in
                        TimeLockLabyrinthRun.firstViolation(level, prefix: judged)
                    })
                })
        } catch {
            // Sizes are 2, at most 48 entries, and budget and keep limit are in range, so only a budget the shared
            // search refuses is expected here; any other refusal gives no verdict (never a trap).
            switch error {
            case .budget: throw .budget(budget)
            default: return (.undecided(work: 0), memo.runs)
            }
        }
        let runs: Int = memo.runs
        // Lengths agree and every start entry is 0 or 1, so the shared step answers; a nil (never expected) gives no
        // verdict.
        guard let outcome = found else { return (.undecided(work: 0), runs) }
        let dial: CheapestDialOutcome = outcome.dial
        let work: Int = dial.search.work
        if !dial.search.finished { return (.undecided(work: work), runs) }
        guard let best = dial.best else {
            return (.unsolvable(work: work, certificate: dial.search.refutation), runs)
        }
        guard let target = TimeLockLabyrinthRun.patterns(level, values: best),
              case .escaped = TimeLockLabyrinthRun.physicalJudge(level, target),
              let toggles = outcome.toggles else {
            return (.undecided(work: work), runs)
        }
        var moves: [LabyrinthToggle] = []
        moves.reserveCapacity(toggles.count)
        for toggle in toggles {
            // Toggles name blocks inside the free gates; anything else (never expected) gives no verdict rather than
            // a witness the solver cannot back.
            guard toggle.block >= 0, toggle.block < free.count else { return (.undecided(work: work), runs) }
            moves.append(LabyrinthToggle(gate: free[toggle.block], slot: toggle.slot))
        }
        let witness: LabyrinthWitness = LabyrinthWitness(
            target: target, moves: moves, changedEntries: dial.bestChanged, solutionCount: dial.search.solutionCount,
            work: work, contrast: contrast(level, target: target), certificate: dial.search.refutation,
            contradictsFlag: level.certifiedImpossible)
        return (dial.bestCost == 0 ? .trivial(witness) : .solved(witness), runs)
    }

    // MARK: - Witness parts

    /// The first toggle of ``TimeLockLabyrinthPuzzle/moves(in:)`` that ``TimeLockLabyrinthPuzzle/apply(_:to:)`` accepts
    /// from `target` and whose patterns do not let the traveler escape, with
    /// ``TimeLockLabyrinthRun/physicalJudge(_:_:)``'s judgement (`PuzzleContrast.first`, research S7); nil when every
    /// toggle still escapes. A toggle of a slot the traveler never reads keeps the escape, so this is not always the
    /// first listed toggle.
    ///
    /// Range: `target` a board of the level. Deterministic. Cost: at most 48 judgements; not counted as work.
    static func contrast(_ level: TimeLockLabyrinthLevel, target: LabyrinthPatterns) -> LabyrinthContrast? {
        let found: (move: LabyrinthToggle, reason: LabyrinthJudgement)? = PuzzleContrast.first(
            TimeLockLabyrinthPuzzle(level: level), from: target,
            reason: { (patterns: LabyrinthPatterns) -> LabyrinthJudgement? in
                let judgement: LabyrinthJudgement = TimeLockLabyrinthRun.physicalJudge(level, patterns)
                if case .escaped = judgement { return nil }
                return judgement
            })
        guard let found else { return nil }
        return LabyrinthContrast(move: found.move, reason: found.reason)
    }
}
