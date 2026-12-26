// TimeLockLabyrinthReplay — feature R03-G20-02 T-R03G2002-013 and T-R03G2002-015 (agent D), tested by
// T-R03G2002-012 and T-R03G2002-014 (User Stories 3, 4 and 5; FR-R03G2002-008, 009, 010, 012; SC-R03G2002-004 … 007;
// research S8, S9, S14; contracts/solver.md). The replay digest of a Time-Lock Labyrinth play and the public checks
// of a solver witness and of a refutation certificate.
//
// `digest` is the shared `PuzzleReplay.digest` over a fresh `TimeLockLabyrinthPlay`: the play fingerprint before the
// first action and after every action, accepted or refused (a refused action changes nothing, so its line repeats the
// one before it; the fingerprint excludes the last tick and the undo and redo lists), chained through
// `FingerprintChain`, so n actions chain n + 1 fingerprints.
//
// A witness is checked twice, always from the level's start patterns: the target must be a board
// (`TimeLockLabyrinthPuzzle.isBoard`) that the run alone lets escape (`TimeLockLabyrinthRun.physicalJudge` is
// `escaped`); its move count must equal its changed entries; its toggles, replayed through the puzzle contract by the
// shared `PuzzleReplay.replayed` (no budget), must reach the target; and the same toggles as play actions
// (`actions(for:in:)`: toggle i as `toggle(gate: "g<k>", slot: s, tick: i + 1)`, then a commit on tick n + 1, research
// S14), played on a fresh play, must all be accepted and end `solved` at the target. A witness needing more toggles
// than the level's budget is refused by the play (`budgetExhausted`), and a level marked `certifiedImpossible` ends its
// commit `impossible`, so the check gives false for both. A toggle naming no gate of the level has no id
// (`TimeLockLabyrinthRun.gateID` is nil), so the witness has no action list and is refused. The check proves that the
// toggles are legal and escape within the budget; that no shorter list exists is the solver's claim, confirmed
// independently by `PuzzleValidator.certify`.
//
// A certificate is checked from the run's public judgements alone (research S8), never through the solver, never
// through `firstViolation` or `judge`. The variables are `TimeLockLabyrinthRun.domainSizes` (2 per free gate per
// slot); the domain sizes are compared first. A dead end (prefix, c) is accepted only for a prefix no longer than the
// variables for which `TimeLockLabyrinthRun.violates(level, prefix:, constraint: c)` holds (0 the traveler cannot
// arrive and hold the exit by the horizon, 1 a contact on the fixed part of the run; any other number is never
// violated). A listed solution must be a full vector of 0s and 1s whose `patterns(_:values:)` exist and whose
// `physicalJudge` is `escaped` (the run itself, not the constraint form the search used; `certifiedImpossible`
// ignored). The tiling is confirmed by the shared `RefutationChecker`. Integers only; no clock, no random source.
import VisualCoreMath
import VisualCoreSimulation

/// Replay digests, witness actions and the public witness and certificate checks of Time-Lock Labyrinth, built only
/// on ``TimeLockLabyrinthPlay``, ``TimeLockLabyrinthPuzzle``, ``TimeLockLabyrinthRun`` and the shared `PuzzleReplay`
/// and `RefutationChecker`.
public enum TimeLockLabyrinthReplay {
    /// The SHA-256 lowercase hex (64 characters, `PuzzleReplay.digest` over `FingerprintChain`) of the fingerprint of a
    /// fresh play of `level` (``TimeLockLabyrinthPlay/fingerprint``), then the fingerprint after each action of
    /// `actions` in order (accepted or refused; the play's `apply` result is ignored), each fingerprint followed by LF.
    ///
    /// Range: any action list (refused actions included). Cost: O(n) play actions (each O(gates · loop + |id|); a
    /// commit adds one run of at most 120 traveler moves, 360 sentinel steps and 726 pair tests) plus O(n) hashing and
    /// the level fingerprint once. Deterministic: the same level and actions give the same digest in every process and
    /// on every platform; never traps.
    public static func digest(_ level: TimeLockLabyrinthLevel, actions: [TimeLockLabyrinthAction]) -> String {
        let start: TimeLockLabyrinthPlay = TimeLockLabyrinthPlay(level: level)
        return PuzzleReplay.digest(from: start, actions: actions, apply: applyIgnoringResult,
                                   fingerprint: playFingerprint)
    }

    /// The witness toggles as play actions (research S14): toggle i (witness order, 0-based) as
    /// `toggle(gate: gateID, slot: slot, tick: i + 1)`, then `commit(tick: n + 1)` for n toggles, so n + 1 actions on
    /// strictly increasing ticks from 1 (never `staleTick`). The id is ``TimeLockLabyrinthRun/gateID(_:gate:)``; when
    /// any toggle names no gate of the level (the id is nil), the result is empty, so ``verify(_:witness:)`` gives
    /// false.
    ///
    /// Range: any witness; the toggles are not checked here (the play refuses a bad slot, a locked gate and every
    /// toggle past the budget). Cost: O(toggles). Deterministic; never traps.
    public static func actions(for witness: LabyrinthWitness,
                               in level: TimeLockLabyrinthLevel) -> [TimeLockLabyrinthAction] {
        var result: [TimeLockLabyrinthAction] = []
        result.reserveCapacity(witness.moves.count + 1)
        for (index, move) in witness.moves.enumerated() {
            guard let named = action(move, in: level, tick: index + 1) else { return [] }
            result.append(named)
        }
        result.append(.commit(tick: witness.moves.count + 1))
        return result
    }

    /// Whether `witness` lets the traveler escape `level` under the public rules (FR-R03G2002-009), from the level's
    /// start patterns: true exactly when the target is a board (``TimeLockLabyrinthPuzzle/isBoard(_:)``);
    /// ``TimeLockLabyrinthRun/physicalJudge(_:_:)`` of the target is `escaped`; the witness's move count equals its
    /// changed entries; the toggles, replayed by `PuzzleReplay.replayed` through ``TimeLockLabyrinthPuzzle`` from the
    /// start patterns, are all listed and accepted and reach the target; and the actions of ``actions(for:in:)`` (one
    /// per toggle plus the commit), played on a fresh ``TimeLockLabyrinthPlay``, are all accepted and end with the
    /// outcome `solved` at the target.
    ///
    /// Range: any witness; one needing more toggles than the level budget, one on a level marked
    /// `certifiedImpossible`, or one naming no gate of the level gives false. Minimality is not judged here (see the
    /// file header). Cost: O(toggles · gates · loop) plus two runs (the target's judgement and the commit) and the
    /// play's level fingerprint. Deterministic; never traps.
    public static func verify(_ level: TimeLockLabyrinthLevel, witness: LabyrinthWitness) -> Bool {
        let target: LabyrinthPatterns = witness.target
        let puzzle: TimeLockLabyrinthPuzzle = TimeLockLabyrinthPuzzle(level: level)
        guard puzzle.isBoard(target) else { return false }
        guard case .escaped = TimeLockLabyrinthRun.physicalJudge(level, target) else { return false }
        guard witness.moveCount == witness.changedEntries else { return false }
        guard let reached = PuzzleReplay.replayed(puzzle, moves: witness.moves, from: level.startPatterns),
              reached == target else { return false }
        let listed: [TimeLockLabyrinthAction] = actions(for: witness, in: level)
        guard listed.count == witness.moves.count + 1 else { return false }
        var play: TimeLockLabyrinthPlay = TimeLockLabyrinthPlay(level: level)
        for next in listed {
            if case .failure = play.apply(next) { return false }
        }
        return play.outcome == .solved && play.patterns == target
    }

    /// Re-verifies a refutation certificate of `level` from the run's public judgements (research S8) and returns the
    /// proven number of escaping pattern sets (0 for an unsolvable level, 1 for a unique one).
    ///
    /// The domain sizes must equal ``TimeLockLabyrinthRun/domainSizes(_:)``, checked before any entry; every dead end
    /// (prefix, c) must have a prefix no longer than the variables and satisfy
    /// ``TimeLockLabyrinthRun/violates(_:prefix:constraint:)`` (a number outside 0 ..< 2 is never violated); every
    /// listed solution must be a full vector of 0s and 1s whose ``TimeLockLabyrinthRun/patterns(_:values:)`` exist and
    /// whose ``TimeLockLabyrinthRun/physicalJudge(_:_:)`` is `escaped`; and the entries must tile the pattern space
    /// (`RefutationChecker`). The solver, `judge` and `firstViolation` are never called; the `certifiedImpossible`
    /// flag plays no part.
    ///
    /// Range: any certificate. Cost: O(entries) runs (each at most 120 traveler moves, 360 sentinel steps and 726 pair
    /// tests) plus the tiling check, O(entries · variables); at most 65,536 entries from the solver. Deterministic;
    /// never traps.
    /// - Throws: `RefutationError.size` naming both size lists for domain sizes that do not match the level, else the
    ///   checker's refusal (`gap`, `overlap`, `incomplete`, `notViolated`, `notSolved`, or its own `size`).
    public static func verifyCertificate(_ level: TimeLockLabyrinthLevel,
                                         _ certificate: ProductRefutation) throws(RefutationError) -> Int {
        let sizes: [Int] = TimeLockLabyrinthRun.domainSizes(level)
        guard certificate.domainSizes == sizes else {
            throw .size("domain sizes \(certificate.domainSizes) differ from the level's \(sizes)")
        }
        let variables: Int = sizes.count
        let violates: (_ prefix: [Int], _ constraint: Int) -> Bool = { prefix, constraint in
            guard prefix.count <= variables else { return false }
            return TimeLockLabyrinthRun.violates(level, prefix: prefix, constraint: constraint)
        }
        let solves: (_ values: [Int]) -> Bool = { values in
            guard values.count == variables else { return false }
            for value in values where value != 0 && value != 1 { return false }
            guard let patterns = TimeLockLabyrinthRun.patterns(level, values: values) else { return false }
            if case .escaped = TimeLockLabyrinthRun.physicalJudge(level, patterns) { return true }
            return false
        }
        return try RefutationChecker.verify(certificate, violates: violates, solves: solves)
    }

    /// The R03-F07 shape of a witness (the `LevelWitness` parts, FR-R03G2002-012): the toggles as the solution, the
    /// move count as the shortest length and the work (visited search nodes) as the explored count.
    ///
    /// Range: any witness. Cost: O(toggles) to copy the list. Exact and deterministic.
    public static func pipelineParts(_ witness: LabyrinthWitness)
        -> (solution: [LabyrinthToggle], shortest: Int, explored: Int) {
        (witness.moves, witness.moveCount, witness.work)
    }

    // MARK: - Independent parts

    /// The play action of a puzzle toggle at `tick`: `toggle(gate: gateID, slot:, tick:)`; nil when the toggle names
    /// no gate of the level (``TimeLockLabyrinthRun/gateID(_:gate:)`` is nil). Range: any toggle and tick.
    /// Deterministic; cost O(1).
    static func action(_ move: LabyrinthToggle, in level: TimeLockLabyrinthLevel,
                       tick: Int) -> TimeLockLabyrinthAction? {
        guard let id = TimeLockLabyrinthRun.gateID(level, gate: move.gate) else { return nil }
        return .toggle(gate: id, slot: move.slot, tick: tick)
    }

    // MARK: - Digest parts

    /// Applies `action` to `play`, ignoring the result (a refused action leaves the play unchanged). Deterministic;
    /// cost one play action.
    private static func applyIgnoringResult(_ play: inout TimeLockLabyrinthPlay, _ action: TimeLockLabyrinthAction) {
        _ = play.apply(action)
    }

    /// The fingerprint of `play` (``TimeLockLabyrinthPlay/fingerprint``; the last tick and the undo and redo lists
    /// excluded). Deterministic; cost O(gates · loop) plus one hash.
    private static func playFingerprint(_ play: TimeLockLabyrinthPlay) -> String {
        play.fingerprint
    }
}
