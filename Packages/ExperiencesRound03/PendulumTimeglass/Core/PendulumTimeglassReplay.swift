// PendulumTimeglassReplay — feature R03-G19-02 T-R03G1902-006 and T-R03G1902-007 (agent B), tested by T-R03G1902-005
// and T-R03G1902-007 (User Stories 3, 4 and 5; FR-R03G1902-009, 010, 012; spec clarify Q3 and Q5;
// contracts/solver.md). The replay digest of a Pendulum Timeglass play and the public checks of a solver witness and of
// a refutation certificate.
//
// `digest` is the shared `PuzzleReplay.digest` over a fresh `PendulumTimeglassPlay`: the play fingerprint before the
// first action and after every action, accepted or refused (a refused action changes nothing, so its line repeats the
// one before it; the fingerprint excludes the last tick and the undo and redo lists), chained through
// `FingerprintChain`, so n actions chain n + 1 fingerprints.
//
// A witness is checked twice, always from the level's start schedule: the target must be a board
// (`PendulumTimeglassPuzzle.isBoard`) that the run alone synchronizes (`PendulumTimeglassRun.physicalJudge` is
// `synced`); its toggles, replayed through the puzzle contract by the shared `PuzzleReplay.replayed` (no budget), must
// reach the target; and the same toggles as play actions (`actions(for:in:)`: toggle i as
// `toggle(pendulum: "p<k>", slot: s, tick: i + 1)`, then a commit on tick n + 1), played on a fresh play, must all be
// accepted and end `solved` at the target. A witness needing more toggles than the level's budget is refused by the
// play (`budgetExhausted`), and a level marked `certifiedImpossible` ends its commit `impossible`, so the check gives
// false for both. A toggle naming no pendulum of the level has no id (`PendulumTimeglassRun.pendulumID` is nil), so the
// witness has no action list and is refused. The check proves that the toggles are legal and synchronize within the
// budget; that no shorter list exists is the solver's claim, confirmed independently by `PuzzleValidator.certify`.
//
// A certificate is checked from the run's public judgements alone, never through the solver, never through
// `firstViolation` or `judge`. The variables are `PendulumTimeglassRun.domainSizes` (2 per free pendulum per slot);
// the domain sizes are compared first. A dead end (prefix, c) is accepted only for a prefix no longer than the
// variables for which `PendulumTimeglassRun.violates(level, prefix:, constraint: c)` holds (0 a decided pendulum never
// on its mark in the window, 1 a contact before the decided pendulums align; any other number is never violated). A
// listed solution must be a full vector of 0s and 1s whose `schedule(_:values:)` exists and whose `physicalJudge` is
// `synced` (the run itself, not the constraint form the search used; `certifiedImpossible` ignored). The tiling is
// confirmed by the shared `RefutationChecker`. Integers only; no clock, no random source.
import VisualCoreMath
import VisualCoreSimulation

/// Replay digests, witness actions and the public witness and certificate checks of Pendulum Timeglass, built only on
/// ``PendulumTimeglassPlay``, ``PendulumTimeglassPuzzle``, ``PendulumTimeglassRun`` and the shared `PuzzleReplay` and
/// `RefutationChecker`.
public enum PendulumTimeglassReplay {
    /// The SHA-256 lowercase hex (64 characters, `PuzzleReplay.digest` over `FingerprintChain`) of the fingerprint of a
    /// fresh play of `level` (``PendulumTimeglassPlay/fingerprint``), then the fingerprint after each action of
    /// `actions` in order (accepted or refused; the play's `apply` result is ignored), each fingerprint followed by LF.
    ///
    /// Range: any action list (refused actions included). Cost: O(n) play actions (each O(pendulums · loop + |id|); a
    /// commit adds one run of at most 480 bob steps) plus O(n) hashing and the level fingerprint once. Deterministic:
    /// the same level and actions give the same digest in every process and on every platform; never traps.
    public static func digest(_ level: PendulumTimeglassLevel, actions: [PendulumTimeglassAction]) -> String {
        let start: PendulumTimeglassPlay = PendulumTimeglassPlay(level: level)
        return PuzzleReplay.digest(from: start, actions: actions, apply: applyIgnoringResult,
                                   fingerprint: playFingerprint)
    }

    /// The witness toggles as play actions: toggle i (witness order, 0-based) as
    /// `toggle(pendulum: pendulumID, slot: slot, tick: i + 1)`, then `commit(tick: n + 1)` for n toggles. The id is
    /// ``PendulumTimeglassRun/pendulumID(_:pendulum:)``; when any toggle names no pendulum of the level (the id is
    /// nil), the result is empty, so ``verify(_:witness:)`` gives false.
    ///
    /// Range: any witness; the toggles are not checked here (the play refuses a bad slot, a locked pendulum and every
    /// toggle past the budget). Cost: O(toggles). Deterministic; never traps.
    public static func actions(for witness: TimeglassWitness,
                               in level: PendulumTimeglassLevel) -> [PendulumTimeglassAction] {
        var result: [PendulumTimeglassAction] = []
        result.reserveCapacity(witness.moves.count + 1)
        for (index, move) in witness.moves.enumerated() {
            guard let named = action(move, in: level, tick: index + 1) else { return [] }
            result.append(named)
        }
        result.append(.commit(tick: witness.moves.count + 1))
        return result
    }

    /// Whether `witness` synchronizes `level` under the public rules, from the level's start schedule: true exactly
    /// when the target is a board (``PendulumTimeglassPuzzle/isBoard(_:)``);
    /// ``PendulumTimeglassRun/physicalJudge(_:_:)`` of the target is `synced`; the witness's move count equals its
    /// number of toggles; the toggles, replayed by `PuzzleReplay.replayed` through ``PendulumTimeglassPuzzle`` from the
    /// start schedule, are all listed and accepted and reach the target; and the actions of ``actions(for:in:)`` (one
    /// per toggle plus the commit), played on a fresh ``PendulumTimeglassPlay``, are all accepted and end with the
    /// outcome `solved` at the target.
    ///
    /// Range: any witness; one needing more toggles than the level budget, one on a level marked
    /// `certifiedImpossible`, or one naming no pendulum of the level gives false. Minimality is not judged here (see
    /// the file header). Cost: O(toggles · pendulums · loop) plus two runs (the target's judgement and the commit) and
    /// the play's level fingerprint. Deterministic; never traps.
    public static func verify(_ level: PendulumTimeglassLevel, witness: TimeglassWitness) -> Bool {
        let target: TimeglassSchedule = witness.target
        let puzzle: PendulumTimeglassPuzzle = PendulumTimeglassPuzzle(level: level)
        guard puzzle.isBoard(target) else { return false }
        guard case .synced = PendulumTimeglassRun.physicalJudge(level, target) else { return false }
        guard witness.moveCount == witness.moves.count else { return false }
        guard let reached = PuzzleReplay.replayed(puzzle, moves: witness.moves, from: level.startSchedule),
              reached == target else { return false }
        let listed: [PendulumTimeglassAction] = actions(for: witness, in: level)
        guard listed.count == witness.moves.count + 1 else { return false }
        var play: PendulumTimeglassPlay = PendulumTimeglassPlay(level: level)
        for next in listed {
            if case .failure = play.apply(next) { return false }
        }
        return play.outcome == .solved && play.schedule == target
    }

    /// Re-verifies a refutation certificate of `level` from the run's public judgements and returns the proven number
    /// of synchronizing schedules (0 for an unsolvable level, 1 for a unique one).
    ///
    /// The domain sizes must equal ``PendulumTimeglassRun/domainSizes(_:)``, checked before any entry; every dead end
    /// (prefix, c) must have a prefix no longer than the variables and satisfy
    /// ``PendulumTimeglassRun/violates(_:prefix:constraint:)`` (only the pendulums the prefix decides are judged; a
    /// number outside 0 ..< 2 is never violated); every listed solution must be a full vector of 0s and 1s whose
    /// ``PendulumTimeglassRun/schedule(_:values:)`` exists and whose ``PendulumTimeglassRun/physicalJudge(_:_:)`` is
    /// `synced`; and the entries must tile the schedule space (`RefutationChecker`). The solver is never called; the
    /// `certifiedImpossible` flag plays no part.
    ///
    /// Range: any certificate. Cost: O(entries) runs (each at most 480 bob steps and 726 pair tests) plus the tiling
    /// check, O(entries · variables); at most 65,536 entries from the solver. Deterministic; never traps.
    /// - Throws: `RefutationError.size` naming both size lists for domain sizes that do not match the level, else the
    ///   checker's refusal (`gap`, `overlap`, `incomplete`, `notViolated`, `notSolved`, or its own `size`).
    public static func verifyCertificate(_ level: PendulumTimeglassLevel,
                                         _ certificate: ProductRefutation) throws(RefutationError) -> Int {
        let sizes: [Int] = PendulumTimeglassRun.domainSizes(level)
        guard certificate.domainSizes == sizes else {
            throw .size("domain sizes \(certificate.domainSizes) differ from the level's \(sizes)")
        }
        let variables: Int = sizes.count
        let violates: (_ prefix: [Int], _ constraint: Int) -> Bool = { prefix, constraint in
            guard prefix.count <= variables else { return false }
            return PendulumTimeglassRun.violates(level, prefix: prefix, constraint: constraint)
        }
        let solves: (_ values: [Int]) -> Bool = { values in
            guard values.count == variables else { return false }
            for value in values where value != 0 && value != 1 { return false }
            guard let schedule = PendulumTimeglassRun.schedule(level, values: values) else { return false }
            if case .synced = PendulumTimeglassRun.physicalJudge(level, schedule) { return true }
            return false
        }
        return try RefutationChecker.verify(certificate, violates: violates, solves: solves)
    }

    /// The R03-F07 shape of a witness (the `LevelWitness` parts): the toggles as the solution, the move count as the
    /// shortest length and the work (visited search nodes) as the explored count.
    ///
    /// Range: any witness. Cost: O(toggles). Exact and deterministic.
    public static func pipelineParts(_ witness: TimeglassWitness) -> (solution: [TimeglassToggle], shortest: Int,
                                                                      explored: Int) {
        (witness.moves, witness.moveCount, witness.work)
    }

    // MARK: - Independent parts

    /// The play action of a puzzle toggle at `tick`: `toggle(pendulum: pendulumID, slot:, tick:)`; nil when the toggle
    /// names no pendulum of the level (``PendulumTimeglassRun/pendulumID(_:pendulum:)`` is nil). Deterministic; cost
    /// O(1).
    static func action(_ move: TimeglassToggle, in level: PendulumTimeglassLevel,
                       tick: Int) -> PendulumTimeglassAction? {
        guard let id = PendulumTimeglassRun.pendulumID(level, pendulum: move.pendulum) else { return nil }
        return .toggle(pendulum: id, slot: move.slot, tick: tick)
    }

    // MARK: - Digest parts

    /// Applies `action` to `play`, ignoring the result (a refused action leaves the play unchanged).
    private static func applyIgnoringResult(_ play: inout PendulumTimeglassPlay, _ action: PendulumTimeglassAction) {
        _ = play.apply(action)
    }

    /// The fingerprint of `play` (``PendulumTimeglassPlay/fingerprint``; the last tick and the undo and redo lists
    /// excluded).
    private static func playFingerprint(_ play: PendulumTimeglassPlay) -> String {
        play.fingerprint
    }
}
