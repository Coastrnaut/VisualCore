// GeodeLocksmithReplay — feature R03-G25-02 T-R03G2502-009, 013 and 017 (agent D) (User Stories 1, 3 and 5;
// FR-R03G2502-004, 009, 010, 012; SC-R03G2502-004, 006, 007; research S7, S8, S11; contracts/solver.md §Behaviour).
// The public checks of the solver's output and the replay digest of Geode Locksmith, each written from the level and
// the shared steps alone, never from the solver's search:
// - `digest`: the shared `PuzzleReplay.digest` chain of the play's fingerprints before the first action and after each;
// - `actions(for:in:)`: a witness as play actions, edit i on tick i + 1 (ring ids `g<k>`), then a commit;
// - `verify`: a witness re-checked step by step (board, physical judgement, edit count, replay, actions, play);
// - `verifyCertificate`: a refutation certificate re-checked through the shared `RefutationChecker`;
// - `pipelineParts`: the R03-F07 shape of a witness (edits, move count, work).
// Integers only; no clock, no random source; deterministic on every platform.
import VisualCoreMath
import VisualCoreSimulation

/// Replay digests, witness actions and the public witness and certificate checks of Geode Locksmith.
///
/// Every member is a pure function of its arguments: deterministic on every platform, no clock, no random source.
public enum GeodeLocksmithReplay {
    /// The shared ``PuzzleReplay`` digest of the play's fingerprint before the first action and after each action
    /// (`actions.count + 1` fingerprints; refusals chain the unchanged fingerprint). 64 lowercase hex digits.
    ///
    /// Cost: `actions.count + 1` fingerprints plus one judgement per commit. Deterministic.
    public static func digest(_ level: GeodeLocksmithLevel, actions: [GeodeLocksmithAction]) -> String {
        PuzzleReplay.digest(from: GeodeLocksmithPlay(level: level), actions: actions, apply: applyIgnoringResult,
                            fingerprint: playFingerprint)
    }

    /// The play actions of `witness`: edit i on tick i + 1 (ring ids `g<k>`), then the commit on tick n + 1; empty
    /// when a ring edit names no ring of `level`.
    ///
    /// Cost: O(n). Deterministic.
    public static func actions(for witness: GeodeLocksmithWitness,
                               in level: GeodeLocksmithLevel) -> [GeodeLocksmithAction] {
        var result: [GeodeLocksmithAction] = []
        result.reserveCapacity(witness.moves.count + 1)
        for (index, move) in witness.moves.enumerated() {
            guard let named = action(move, in: level, tick: index + 1) else { return [] }
            result.append(named)
        }
        result.append(.commit(tick: witness.moves.count + 1))
        return result
    }

    /// Whether `witness` solves `level` under the public rules from the level's start state. Six steps, checked in
    /// this order, the first failing one deciding; the solver is never called:
    ///
    /// 1. the target is a board (``GeodeLocksmithPuzzle/isBoard(_:)``);
    /// 2. its ``GeodeLocksmithGeode/physicalJudge(_:_:)`` is `solved`;
    /// 3. `moveCount` equals the edit distance from the level's start (`GeodeLocksmithSolver.editDistance`);
    /// 4. `PuzzleReplay.replayed` of the edits from the level's start reaches the target;
    /// 5. ``actions(for:in:)`` has `moves.count + 1` entries (no edit names a ring outside the level);
    /// 6. a fresh ``GeodeLocksmithPlay`` accepts every action and ends `solved` with `state == target`.
    ///
    /// The false cases and the step that decides each: a witness past the level budget at step 6, where the play
    /// refuses edit budget + 1 with `budgetExhausted` (cx-short); a `certifiedImpossible` level at step 6, where the
    /// commit ends `impossible` (cx-flag); a trivial witness (0 edits) at step 3, because a level's start never solves
    /// (the loader refuses it with `startSolved`) and so lies at distance at least 1; fx-small's witness with its last
    /// edit dropped at step 3 (3 edits against distance 4); with its target one edit off (`53/2/1`, `missing:-1.1`)
    /// at step 2; with its first edit swapped to cut− at step 4 (the replay reaches `43/0/1`).
    ///
    /// Cost: one judgement, O(R) for the distance, O(n · R) for the replay and the play, one judgement per commit.
    /// Deterministic.
    public static func verify(_ level: GeodeLocksmithLevel, witness: GeodeLocksmithWitness) -> Bool {
        let target: GeodeLocksmithState = witness.target
        let puzzle: GeodeLocksmithPuzzle = GeodeLocksmithPuzzle(level: level)
        guard puzzle.isBoard(target) else { return false }
        guard GeodeLocksmithGeode.physicalJudge(level, target) == .solved else { return false }
        guard let distance = GeodeLocksmithSolver.editDistance(level, from: level.startState, to: target),
              witness.moveCount == distance else { return false }
        guard let reached = PuzzleReplay.replayed(puzzle, moves: witness.moves, from: level.startState),
              reached == target else { return false }
        let listed: [GeodeLocksmithAction] = actions(for: witness, in: level)
        guard listed.count == witness.moves.count + 1 else { return false }
        var play: GeodeLocksmithPlay = GeodeLocksmithPlay(level: level)
        for next in listed {
            if case .failure = play.apply(next) { return false }
        }
        return play.outcome == .solved && play.state == target
    }

    /// Re-verifies `certificate` from the level alone and returns the proven solution count: domain sizes first
    /// (they must equal ``GeodeLocksmithGeode/domainSizes(_:)``), then the shared `RefutationChecker` with
    /// ``GeodeLocksmithGeode/violates(_:prefix:constraint:)`` for dead ends (false for a prefix longer than the
    /// variables) and, for solutions, a full vector that names a state with no violated constraint. Never the solver
    /// or the commit judgement; `certifiedImpossible` plays no part.
    ///
    /// Cost: O(entries · (R + crystals)). Deterministic.
    /// - Throws: the first ``RefutationError`` (`size` before any entry, then `gap`, `overlap`, `incomplete`,
    ///   `notViolated`, `notSolved`).
    public static func verifyCertificate(_ level: GeodeLocksmithLevel,
                                         _ certificate: ProductRefutation) throws(RefutationError) -> Int {
        let sizes: [Int] = GeodeLocksmithGeode.domainSizes(level)
        guard certificate.domainSizes == sizes else {
            throw .size("domain sizes \(certificate.domainSizes) differ from the level's \(sizes)")
        }
        let violates: (_ prefix: [Int], _ constraint: Int) -> Bool = { prefix, constraint in
            guard prefix.count <= sizes.count else { return false }
            return GeodeLocksmithGeode.violates(level, prefix: prefix, constraint: constraint)
        }
        let solves: (_ values: [Int]) -> Bool = { values in
            guard GeodeLocksmithGeode.state(level, values: values) != nil else { return false }
            return GeodeLocksmithGeode.firstViolation(level, prefix: values) == nil
        }
        return try RefutationChecker.verify(certificate, violates: violates, solves: solves)
    }

    /// The parts R03-F07's shared pipeline takes from a witness: its edits, their count and its work.
    ///
    /// Exact; cost O(n) to copy the edits. Deterministic.
    public static func pipelineParts(_ witness: GeodeLocksmithWitness)
        -> (solution: [GeodeLocksmithEdit], shortest: Int, explored: Int) {
        (witness.moves, witness.moveCount, witness.work)
    }

    /// The play action of puzzle edit `move` on `tick`; nil when a ring edit names no ring of `level` (no id).
    /// Exact; cost O(1). Deterministic.
    static func action(_ move: GeodeLocksmithEdit, in level: GeodeLocksmithLevel, tick: Int) -> GeodeLocksmithAction? {
        switch move {
        case let .turnCut(step):
            return .turnCut(step: step, tick: tick)
        case let .shiftCut(step):
            return .shiftCut(step: step, tick: tick)
        case let .turnRing(ring, step):
            guard let id = GeodeLocksmithGeode.ringID(ring, rings: level.rings) else { return nil }
            return .turnRing(ring: id, step: step, tick: tick)
        }
    }

    /// Applies `action` to `play` in place, ignoring the result (a refusal leaves the play unchanged).
    private static func applyIgnoringResult(_ play: inout GeodeLocksmithPlay, _ action: GeodeLocksmithAction) {
        _ = play.apply(action)
    }

    /// The fingerprint of `play` (level fingerprint, state line, edits, outcome; not the tick).
    private static func playFingerprint(_ play: GeodeLocksmithPlay) -> String {
        play.fingerprint
    }
}
