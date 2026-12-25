// NeonMosaicRouteReplay — feature R03-G12-02 T-R03G1202-009 and T-R03G1202-010 (agent C), tested by
// T-R03G1202-008 and T-R03G1202-010 (User Stories 3, 4 and 5; FR-R03G1202-009, 010, 012; research S6, S7, S9;
// contracts/neon-mosaic-route-solver.md with analyze amendment U1). The replay digest of a Neon Mosaic Route play and
// the public checks of a solver witness and of a refutation certificate.
//
// `digest` is the shared `PuzzleReplay.digest` over a fresh `NeonMosaicRoutePlay`: the play fingerprint before the
// first action and after every action, accepted or refused (a refused action changes nothing, so its line repeats the
// one before it; the fingerprint excludes the last tick), chained through `FingerprintChain`.
//
// A witness is checked twice (research S7), always from the level's start arrangement: the target must be a board
// (`NeonMosaicRoutePuzzle.isBoard`) that the wave alone solves (`NeonMosaicRouteWave.physicalJudge`); every swap must
// name two squares that have ids (`NeonMosaicRouteWave.squareID`; a swap touching a wall or a square off the board has
// none, so it is never turned into an action and the witness is refused, analyze amendment U1); the swaps, replayed
// through the puzzle contract by the shared `PuzzleReplay.replayed` (no budget), must reach the target; and the same
// swaps as play actions (`actions(for:level:)`: swaps on ticks 1 … n, then a commit on tick n + 1), played on a fresh
// play, must all be accepted and end `solved` at the target. A witness needing more swaps than the level's budget is
// refused by the play (`budgetExhausted`), and a level marked `certifiedImpossible` ends its commit `impossible`, so
// the check gives false for both.
//
// A certificate is checked from the level's public judgements alone (research S6), never through the solver. The
// variables are `NeonMosaicRouteWave.variables` (the movable squares in row-major order), each with the domain
// `NeonMosaicRouteWave.domain` (the distinct movable start hues, ascending); the domain sizes are compared first. A
// dead end (prefix, c) is accepted only for a prefix no longer than the variables for which
// `NeonMosaicRouteWave.violates(level, prefix:, constraint: c)` holds (constraint 0 the multiset bound, 1 the wave
// refuted while decided; a number outside the constraints is never violated). A listed solution must be a full-length
// vector that `arrangement(_:values:)` builds (in-domain indices using the movable multiset exactly) and whose
// `firstViolation` is nil (the physical judgement is solved). The tiling is confirmed by the shared
// `RefutationChecker`. Integers only; no clock, no random source.
import VisualCoreMath
import VisualCoreSimulation

/// Replay digests, witness actions and the public witness and certificate checks of Neon Mosaic Route, built only on
/// ``NeonMosaicRoutePlay``, ``NeonMosaicRoutePuzzle``, ``NeonMosaicRouteWave`` and the shared `PuzzleReplay` and
/// `RefutationChecker`.
public enum NeonMosaicRouteReplay {
    /// The SHA-256 lowercase hex (64 characters, `PuzzleReplay.digest` over `FingerprintChain`) of the fingerprint of a
    /// fresh play of `level` (``NeonMosaicRoutePlay/fingerprint``), then the fingerprint after each action of
    /// `actions` in order (accepted or refused; the play's `apply` result is ignored), each fingerprint followed by LF.
    ///
    /// Range: any action list (refused actions included). Cost: O(n · open squares) play actions (a commit adds one
    /// judgement) plus O(n) hashing and the level fingerprint once. Deterministic: the same level and actions give the
    /// same digest in every process and on every platform; never traps.
    public static func digest(_ level: NeonMosaicRouteLevel, actions: [NeonMosaicRouteAction]) -> String {
        let start: NeonMosaicRoutePlay = NeonMosaicRoutePlay(level: level)
        return PuzzleReplay.digest(from: start, actions: actions, apply: applyIgnoringResult,
                                   fingerprint: playFingerprint)
    }

    /// The witness swaps as play actions: swap i (witness order, 0-based) as `.swap(first: squareID(swap.first),
    /// second: squareID(swap.second), tick: i + 1)`, then `.commit(tick: n + 1)` for n swaps; so at most n + 1 actions
    /// on strictly increasing ticks. A swap naming a square without an id (a wall or a square off the board) is never
    /// emitted (``verify(_:witness:)`` refuses such a witness); the other ticks are unchanged.
    ///
    /// Range: any witness; the swaps are not checked here (the play refuses a bad one, and every swap past the
    /// budget). Cost: O(swaps · walls). Deterministic; never traps.
    public static func actions(for witness: MosaicWitness, level: NeonMosaicRouteLevel) -> [NeonMosaicRouteAction] {
        var result: [NeonMosaicRouteAction] = []
        result.reserveCapacity(witness.swaps.count + 1)
        for index in 0..<witness.swaps.count {
            if let next = action(level, witness.swaps[index], tick: index + 1) { result.append(next) }
        }
        result.append(.commit(tick: witness.swaps.count + 1))
        return result
    }

    /// Whether `witness` solves `level` under the public rules, from the level's start arrangement: true exactly when
    /// the target is a board (``NeonMosaicRoutePuzzle/isBoard(_:)``); ``NeonMosaicRouteWave/physicalJudge(_:_:)`` of
    /// the target is `solved`; both squares of every swap have an id (``NeonMosaicRouteWave/squareID(_:square:)``);
    /// the swaps, replayed by `PuzzleReplay.replayed` through ``NeonMosaicRoutePuzzle`` from the start, are all listed
    /// and accepted and reach the target; and the actions of ``actions(for:level:)``, played on a fresh
    /// ``NeonMosaicRoutePlay``, are all accepted and end with the outcome `solved` at the target.
    ///
    /// Range: any witness; one needing more swaps than the level budget, or one on a level marked
    /// `certifiedImpossible`, gives false. Cost: O(swaps · squares · walls) plus two judgements and the play's level
    /// fingerprint. Deterministic; never traps.
    public static func verify(_ level: NeonMosaicRouteLevel, witness: MosaicWitness) -> Bool {
        let start: MosaicArrangement = level.startArrangement
        let target: MosaicArrangement = witness.target
        let puzzle: NeonMosaicRoutePuzzle = NeonMosaicRoutePuzzle(level: level)
        guard puzzle.isBoard(target) else { return false }
        guard NeonMosaicRouteWave.physicalJudge(level, target) == .solved else { return false }
        for swap in witness.swaps where action(level, swap, tick: 1) == nil { return false }
        guard let reached = PuzzleReplay.replayed(puzzle, moves: witness.swaps, from: start),
              reached == target else { return false }
        var play: NeonMosaicRoutePlay = NeonMosaicRoutePlay(level: level)
        for next in actions(for: witness, level: level) {
            if case .failure = play.apply(next) { return false }
        }
        return play.outcome == .solved && play.arrangement == target
    }

    /// Re-verifies a refutation certificate of `level` from the level's public judgements (research S6) and returns
    /// the proven number of solving arrangements (0 for an unsolvable level, 1 for a unique one).
    ///
    /// The domain sizes must be `NeonMosaicRouteWave.domain(level).count` for each variable of
    /// ``NeonMosaicRouteWave/variables(_:)``; every dead end must have a prefix no longer than the variables for which
    /// ``NeonMosaicRouteWave/violates(_:prefix:constraint:)`` holds (a number outside 0 ..< 2 is never violated);
    /// every listed solution must be a full-length vector that ``NeonMosaicRouteWave/arrangement(_:values:)`` builds
    /// and whose ``NeonMosaicRouteWave/firstViolation(_:prefix:)`` is nil; and the entries must tile the index space
    /// (`RefutationChecker`). The solver is never called; the `certifiedImpossible` flag plays no part.
    ///
    /// Range: any certificate. Cost: O(entries · squares · walls) plus the tiling check, O(entries · variables).
    /// Deterministic; never traps.
    /// - Throws: `RefutationError.size` for domain sizes that do not match the level, else the checker's refusal
    ///   (`gap`, `overlap`, `incomplete`, `notViolated`, `notSolved`, or its own `size`).
    public static func verifyCertificate(_ level: NeonMosaicRouteLevel,
                                         _ certificate: ProductRefutation) throws(RefutationError) -> Int {
        let sizes: [Int] = domainSizes(level)
        guard certificate.domainSizes == sizes else {
            throw .size("domain sizes \(certificate.domainSizes) differ from the level's \(sizes)")
        }
        let variables: Int = sizes.count
        let context: MosaicSearchContext = MosaicSearchContext(level)
        let violates: (_ prefix: [Int], _ constraint: Int) -> Bool = { prefix, constraint in
            guard prefix.count <= variables else { return false }
            return NeonMosaicRouteWave.violates(context, prefix: prefix, constraint: constraint)
        }
        let solves: (_ values: [Int]) -> Bool = { values in
            guard values.count == variables else { return false }
            guard NeonMosaicRouteWave.arrangement(level, values: values) != nil else { return false }
            return NeonMosaicRouteWave.firstViolation(context, prefix: values) == nil
        }
        return try RefutationChecker.verify(certificate, violates: violates, solves: solves)
    }

    /// The R03-F07 shape of a witness (research S9): the swaps as the solution, the swap count as the shortest length
    /// and the work (search nodes plus breadth-first states) as the explored count.
    ///
    /// Range: any witness. Cost: O(swaps). Exact and deterministic.
    public static func pipelineParts(_ witness: MosaicWitness) -> (solution: [CellPair], shortest: Int, explored: Int) {
        (witness.swaps, witness.swapCount, witness.work)
    }

    // MARK: - Independent parts (research S6, S7)

    /// The domain size of every variable of ``NeonMosaicRouteWave/variables(_:)`` in order: the number of distinct
    /// movable start hues, the same for each variable. Deterministic; cost O(squares log squares).
    static func domainSizes(_ level: NeonMosaicRouteLevel) -> [Int] {
        let size: Int = NeonMosaicRouteWave.domain(level).count
        return Array(repeating: size, count: NeonMosaicRouteWave.variables(level).count)
    }

    /// The play action of a puzzle swap at `tick`: `.swap` of the ids of its two squares; nil when either square has
    /// no id (a wall or a square off the board). Deterministic; cost O(walls).
    static func action(_ level: NeonMosaicRouteLevel, _ swap: CellPair, tick: Int) -> NeonMosaicRouteAction? {
        guard let first = NeonMosaicRouteWave.squareID(level, square: swap.first),
              let second = NeonMosaicRouteWave.squareID(level, square: swap.second) else { return nil }
        return .swap(first: first, second: second, tick: tick)
    }

    // MARK: - Digest parts

    /// Applies `action` to `play`, ignoring the result (a refused action leaves the play unchanged).
    private static func applyIgnoringResult(_ play: inout NeonMosaicRoutePlay, _ action: NeonMosaicRouteAction) {
        _ = play.apply(action)
    }

    /// The fingerprint of `play` (``NeonMosaicRoutePlay/fingerprint``; the last tick and the undo and redo lists
    /// excluded).
    private static func playFingerprint(_ play: NeonMosaicRoutePlay) -> String {
        play.fingerprint
    }
}
