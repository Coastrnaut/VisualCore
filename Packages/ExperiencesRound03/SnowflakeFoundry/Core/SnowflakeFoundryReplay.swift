// SnowflakeFoundryReplay — feature R03-G24-02 T-R03G2402-009, 013 and 017 (agent D) (FR-R03G2402-004, 009, 010, 012;
// User Stories 1, 3 and 5; SC-R03G2402-004, 006, 007; research S7, S10; contracts/solver.md §Behaviour). The public
// checks of the solver's output and the replay digest of Snowflake Foundry, each written from the level and the
// shared steps alone, never from the solver:
// - `digest`: the shared `PuzzleReplay.digest` chain of the play's fingerprints (level fingerprint, rule line, edits,
//   outcome; not the tick) before the first action and after each one, a refused action repeating the fingerprint;
// - `actions(for:in:)`: a witness as play actions, edit i on tick i + 1 with dial ids `k1` … `k6`, then a commit;
// - `verify`: a witness re-checked step by step (board, physical judgement, count, replay, actions, play);
// - `verifyCertificate`: a refutation certificate re-checked through the shared `RefutationChecker` with the level's
//   own constraint test (`SnowflakeFoundryMould.violates`) and physical judgement; `certifiedImpossible` plays no part;
// - `pipelineParts`: the R03-F07 shape of a witness (edits, move count, work).
// Integers only; no clock, no random source; deterministic on every platform.
import VisualCoreMath
import VisualCoreSimulation

/// Replay digests, witness actions and the public witness and certificate checks of Snowflake Foundry.
///
/// Every member is a pure function of its arguments: deterministic on every platform, no clock, no random source.
public enum SnowflakeFoundryReplay {
    /// The replay digest of `actions` played on a fresh play of `level`: `PuzzleReplay.digest(from:
    /// SnowflakeFoundryPlay(level:), actions:, apply:, fingerprint:)`, the SHA-256 (64 lowercase hex digits) of the
    /// play's fingerprint before the first action and after each action, each followed by LF. A refused action leaves
    /// the play unchanged, so its fingerprint repeats the previous one; the tick is not fingerprinted.
    ///
    /// Range: any action list, refused actions included. Cost: `actions.count + 1` fingerprints plus one judgement per
    /// commit. Deterministic.
    public static func digest(_ level: SnowflakeFoundryLevel, actions: [SnowflakeFoundryAction]) -> String {
        let start: SnowflakeFoundryPlay = SnowflakeFoundryPlay(level: level)
        return PuzzleReplay.digest(from: start, actions: actions, apply: applyIgnoringResult,
                                   fingerprint: playFingerprint)
    }

    /// The witness edits as play actions: edit i becomes `.set(dial: id, value:, tick: i + 1)` with `id =
    /// SnowflakeFoundryMould.dialID(dial)` (`k1` … `k6`), then `.commit(tick: n + 1)` for n edits; `[]` when an edit
    /// names a dial outside 0 … 5 (no id). `level` is accepted for symmetry with the other games and not read (dial
    /// ids need no level).
    ///
    /// Range: n + 1 actions for n edits of dials 0 … 5. Cost: O(n). Deterministic.
    public static func actions(for witness: SnowflakeFoundryWitness,
                               in level: SnowflakeFoundryLevel) -> [SnowflakeFoundryAction] {
        var result: [SnowflakeFoundryAction] = []
        result.reserveCapacity(witness.moves.count + 1)
        for (index, move) in witness.moves.enumerated() {
            guard let named = action(move, tick: index + 1) else { return [] }
            result.append(named)
        }
        result.append(.commit(tick: witness.moves.count + 1))
        return result
    }

    /// Whether `witness` solves `level` under the public rules from the level's start rule. The steps run in this
    /// order and the first failing one decides:
    ///
    /// 1. the target is a board of the level (`SnowflakeFoundryPuzzle.isBoard`);
    /// 2. `SnowflakeFoundryMould.physicalJudge` of the target is `solved` — a target one edit off (fx-small's
    ///    `012021`) fails here with `missing:1.-3`;
    /// 3. `moveCount == changedEntries` — a changed count (5 with fx-small's 4 edits) fails here;
    /// 4. `PuzzleReplay.replayed(SnowflakeFoundryPuzzle(level:), moves:, from: level.startRule)` equals the target —
    ///    a dropped edit fails here (fx-small without k6→1 reaches `112020`), and so does a trivial witness (0 edits),
    ///    because a level's start never solves (the loader refuses it, `startSolved`);
    /// 5. ``actions(for:in:)`` has `moves.count + 1` entries;
    /// 6. a fresh `SnowflakeFoundryPlay(level:)` accepts every action and ends `solved` with `rule == target` — a
    ///    witness past the level budget fails here (the play refuses edit budget + 1 with `budgetExhausted`; cx-short),
    ///    and so does one on a `certifiedImpossible` level (the commit ends `impossible`; cx-flag).
    ///
    /// Range: any witness; never traps. Cost: two judgements, one replay of n edits over at most 12 moves each, and a
    /// play of n + 1 actions with one judgement. Deterministic.
    public static func verify(_ level: SnowflakeFoundryLevel, witness: SnowflakeFoundryWitness) -> Bool {
        let target: SnowflakeFoundryRule = witness.target
        let puzzle: SnowflakeFoundryPuzzle = SnowflakeFoundryPuzzle(level: level)
        guard puzzle.isBoard(target) else { return false }
        guard SnowflakeFoundryMould.physicalJudge(level, target) == .solved else { return false }
        guard witness.moveCount == witness.changedEntries else { return false }
        guard let reached = PuzzleReplay.replayed(puzzle, moves: witness.moves, from: level.startRule),
              reached == target else { return false }
        let listed: [SnowflakeFoundryAction] = actions(for: witness, in: level)
        guard listed.count == witness.moves.count + 1 else { return false }
        var play: SnowflakeFoundryPlay = SnowflakeFoundryPlay(level: level)
        for next in listed {
            if case .failure = play.apply(next) { return false }
        }
        return play.outcome == .solved && play.rule == target
    }

    /// Re-verifies a refutation certificate of `level` from the level alone and returns the proven solution count.
    /// First the domain sizes: when they differ from `SnowflakeFoundryMould.domainSizes(level)` the certificate is
    /// refused with `.size` naming both size lists, before any entry is read. Then the shared
    /// `RefutationChecker.verify` (tiling, then every entry) with `SnowflakeFoundryMould.violates(level, prefix:,
    /// constraint:)` for dead ends and, for solutions, `SnowflakeFoundryMould.rule(level, values:)` non-nil with
    /// `physicalJudge` `solved`. Never the solver, `judge` or `firstViolation`; `certifiedImpossible` plays no part.
    ///
    /// Range: at most 3^6 = 729 entries for a valid level. Cost: O(entries · F) for the tiling plus one three-valued
    /// growth per dead end and one judgement per solution. Deterministic.
    /// - Throws: `RefutationError.size` for other domain sizes, else the checker's first refusal (`size`, `gap`,
    ///   `overlap`, `incomplete`, `notViolated`, `notSolved`).
    public static func verifyCertificate(_ level: SnowflakeFoundryLevel,
                                         _ certificate: ProductRefutation) throws(RefutationError) -> Int {
        let sizes: [Int] = SnowflakeFoundryMould.domainSizes(level)
        guard certificate.domainSizes == sizes else {
            throw .size("domain sizes \(certificate.domainSizes) differ from the level's \(sizes)")
        }
        let violates: (_ prefix: [Int], _ constraint: Int) -> Bool = { prefix, constraint in
            SnowflakeFoundryMould.violates(level, prefix: prefix, constraint: constraint)
        }
        let solves: (_ values: [Int]) -> Bool = { values in
            guard let rule = SnowflakeFoundryMould.rule(level, values: values) else { return false }
            return SnowflakeFoundryMould.physicalJudge(level, rule) == .solved
        }
        return try RefutationChecker.verify(certificate, violates: violates, solves: solves)
    }

    /// The R03-F07 pipeline shape of a witness: `(witness.moves, witness.moveCount, witness.work)` — the solution, its
    /// length and the search nodes visited. Exact; cost O(n) to copy the edits. Deterministic.
    public static func pipelineParts(_ witness: SnowflakeFoundryWitness)
        -> (solution: [SnowflakeFoundryEdit], shortest: Int, explored: Int) {
        (witness.moves, witness.moveCount, witness.work)
    }

    /// The play action of puzzle edit `move` on `tick`: `.set(dial: SnowflakeFoundryMould.dialID(move.dial), value:
    /// move.value, tick: tick)`; nil when the dial lies outside 0 … 5 (no id). The value is not checked (the play
    /// refuses one outside 0 … 2). Exact; cost O(1). Deterministic.
    static func action(_ move: SnowflakeFoundryEdit, tick: Int) -> SnowflakeFoundryAction? {
        guard let id = SnowflakeFoundryMould.dialID(move.dial) else { return nil }
        return .set(dial: id, value: move.value, tick: tick)
    }

    /// Applies `action` to `play` in place, ignoring the result (a refusal leaves the play unchanged). Cost: one
    /// `SnowflakeFoundryPlay.apply`. Deterministic.
    private static func applyIgnoringResult(_ play: inout SnowflakeFoundryPlay, _ action: SnowflakeFoundryAction) {
        _ = play.apply(action)
    }

    /// The fingerprint of `play` (`SnowflakeFoundryPlay.fingerprint`: level fingerprint, rule line, edits, outcome;
    /// not the tick). Cost O(1) plus one canonical JSON hash. Deterministic.
    private static func playFingerprint(_ play: SnowflakeFoundryPlay) -> String {
        play.fingerprint
    }
}
