// PhaseGardenReplay — feature R03-G21-02 T-R03G2102-010 and T-R03G2102-014 (agent D), tested by T-R03G2102-009,
// T-R03G2102-012 and T-R03G2102-013 (User Stories 3 and 5; FR-R03G2102-009, 010, 012; research S8, S9, S11;
// contracts/solver.md). The replay digest of a Phase Garden play, the play actions of a solver witness and the public
// checks of a witness and of a refutation certificate.
//
// `digest` is the shared `PuzzleReplay.digest` over a fresh `PhaseGardenPlay`: the play fingerprint before the first
// action and after every action, accepted or refused (a refused action changes nothing, so its fingerprint repeats
// the one before it; the fingerprint covers the level fingerprint, the loop line, the edits spent and the outcome,
// never the last tick or the undo and redo lists), chained through `FingerprintChain`.
//
// A witness is checked from the level's start loop with the public rules only: the target must be a board
// (`PhaseGardenPuzzle.isBoard`) that the physical run syncs (`PhaseGardenRun.physicalJudge`); its move count must
// equal its changed entries; its edits, replayed through the puzzle contract by the shared `PuzzleReplay.replayed`
// (no budget), must reach the target; and the same edits as play actions (`actions(for:in:)`: edit i, 0-based, as
// `setGust(slot: "s<k>", flower: "calm" or "f<k>", tick: i + 1)`, then `commit(tick: n + 1)`), played on a fresh
// play, must all be accepted and end `solved` at the target. A witness needing more edits than the level's budget is
// refused by the play (`budgetExhausted`), and a level marked `certifiedImpossible` ends its commit `impossible`, so
// the check gives false for both. An edit whose slot or value has no id (never on a board) gives no action list, so
// the witness is refused. Minimality is the solver's claim, confirmed independently by `PuzzleValidator.certify`.
//
// A certificate is checked from the level alone, never through the solver, `judge` or `firstViolation`. The variables
// are `PhaseGardenRun.domainSizes` (n + 1 values per free slot, free slots in order); the domain sizes are compared
// first. A dead end (prefix, c) is accepted only when `PhaseGardenRun.violates(level, prefix:, constraint: c)` holds
// (0 the garden can no longer sync with its hold by the horizon, 1 a wilt on the fixed part of the run; any other
// number is never violated); a listed solution must be a full-length vector whose loop `PhaseGardenRun.gusts` builds
// and whose `physicalJudge` is `synced` (`certifiedImpossible` plays no part). The tiling is confirmed by the shared
// `RefutationChecker`. Integers only; no clock, no random source.
import VisualCoreMath
import VisualCoreSimulation

/// Replay digests, witness actions and the public witness and certificate checks of Phase Garden, built only on
/// ``PhaseGardenPlay``, ``PhaseGardenPuzzle``, ``PhaseGardenRun`` and the shared `PuzzleReplay` and
/// `RefutationChecker`.
public enum PhaseGardenReplay {
    /// The SHA-256 lowercase hex (64 characters, `PuzzleReplay.digest` over `FingerprintChain`) of the fingerprint of a
    /// fresh play of `level` (``PhaseGardenPlay/fingerprint``), then the fingerprint after each action of `actions` in
    /// order (accepted or refused; the play's `apply` result is ignored), so `actions.count + 1` fingerprints.
    ///
    /// Range: any action list (refused actions included; an empty list hashes the start fingerprint alone). Cost:
    /// O(n) play actions (each O(loop + |id|), a commit adding one run of at most 120 ticks) plus O(n) fingerprints
    /// and hashing, and the level fingerprint once. Deterministic: the same level and actions give the same digest in
    /// every process and on every platform; never traps.
    public static func digest(_ level: PhaseGardenLevel, actions: [PhaseGardenAction]) -> String {
        let start: PhaseGardenPlay = PhaseGardenPlay(level: level)
        return PuzzleReplay.digest(from: start, actions: actions, apply: applyIgnoringResult,
                                   fingerprint: playFingerprint)
    }

    /// The witness edits as play actions: edit i (0-based, witness order) as
    /// `setGust(slot: slotID, flower: flowerID, tick: i + 1)`, then `commit(tick: n + 1)` for n edits. The ids are
    /// ``PhaseGardenRun/slotID(_:slot:)`` (`s<k>`) and ``PhaseGardenRun/flowerID(_:value:)`` (`calm` or `f<k>`); when
    /// any edit's slot is outside 0 … loop − 1 or its value outside 0 … n (an id is nil; never for a board), the result
    /// is empty, so ``verify(_:witness:)`` gives false.
    ///
    /// Range: any witness; the edits are not checked here (the play refuses a bad one, and every edit past the
    /// budget). Cost: O(edits). Deterministic; never traps.
    public static func actions(for witness: BloomWitness, in level: PhaseGardenLevel) -> [PhaseGardenAction] {
        var result: [PhaseGardenAction] = []
        result.reserveCapacity(witness.moves.count + 1)
        for (index, move) in witness.moves.enumerated() {
            guard let named = action(move, in: level, tick: index + 1) else { return [] }
            result.append(named)
        }
        result.append(.commit(tick: witness.moves.count + 1))
        return result
    }

    /// Whether `witness` syncs `level` under the public rules, from the level's start loop: true exactly when the
    /// target is a board (``PhaseGardenPuzzle/isBoard(_:)``); ``PhaseGardenRun/physicalJudge(_:_:)`` of the target is
    /// `synced`; the witness's move count equals its changed entries; the edits, replayed by `PuzzleReplay.replayed`
    /// through ``PhaseGardenPuzzle`` from ``PhaseGardenLevel/startGusts``, are all listed and accepted and reach the
    /// target; and the `moves.count + 1` actions of ``actions(for:in:)``, played on a fresh ``PhaseGardenPlay``, are
    /// all accepted and end with the outcome `solved` and the loop equal to the target.
    ///
    /// Range: any witness; one needing more edits than the level budget (refused `budgetExhausted`), one on a level
    /// marked `certifiedImpossible` (the commit ends `impossible`), a trivial one on an unsynced start (its target is
    /// the start, which the physical judge does not call `synced`) or one naming no slot or value of the level gives
    /// false. Minimality is not judged here. Cost:
    /// O(edits · loop · n) for the puzzle replay plus O(edits · loop) for the play, two runs (the target's judgement
    /// and the commit) and the play's level fingerprint. Deterministic; never traps.
    public static func verify(_ level: PhaseGardenLevel, witness: BloomWitness) -> Bool {
        let target: GustLoop = witness.target
        let puzzle: PhaseGardenPuzzle = PhaseGardenPuzzle(level: level)
        guard puzzle.isBoard(target) else { return false }
        guard case .synced = PhaseGardenRun.physicalJudge(level, target) else { return false }
        guard witness.moveCount == witness.changedEntries else { return false }
        guard let reached = PuzzleReplay.replayed(puzzle, moves: witness.moves, from: level.startGusts),
              reached == target else { return false }
        let listed: [PhaseGardenAction] = actions(for: witness, in: level)
        guard listed.count == witness.moves.count + 1 else { return false }
        var play: PhaseGardenPlay = PhaseGardenPlay(level: level)
        for next in listed {
            if case .failure = play.apply(next) { return false }
        }
        return play.outcome == .solved && play.gusts == target
    }

    /// Re-verifies a refutation certificate of `level` from the level alone and returns the proven number of syncing
    /// loops (0 for an unsolvable level, 1 for a unique one).
    ///
    /// The domain sizes must equal ``PhaseGardenRun/domainSizes(_:)``, checked before any entry (`.size` naming both
    /// lists); then `RefutationChecker.verify` confirms the tiling, every dead end (prefix, c) with
    /// ``PhaseGardenRun/violates(_:prefix:constraint:)`` (a number outside 0 ..< 2 is never violated) and every listed
    /// solution with ``PhaseGardenRun/gusts(_:values:)`` non-nil and ``PhaseGardenRun/physicalJudge(_:_:)`` `synced`.
    /// The solver, ``PhaseGardenRun/judge(_:_:)`` and ``PhaseGardenRun/firstViolation(_:prefix:)`` are never called;
    /// the `certifiedImpossible` flag plays no part.
    ///
    /// Range: any certificate. Cost: one run (at most 120 ticks) per entry plus the tiling check, O(entries ·
    /// variables); at most 65,536 entries from the solver. Deterministic; never traps.
    /// - Throws: `RefutationError.size` for domain sizes that differ from the level's, else the checker's refusal
    ///   (`gap`, `overlap`, `incomplete`, `notViolated`, `notSolved`, or its own `size`).
    public static func verifyCertificate(_ level: PhaseGardenLevel,
                                         _ certificate: ProductRefutation) throws(RefutationError) -> Int {
        let sizes: [Int] = PhaseGardenRun.domainSizes(level)
        guard certificate.domainSizes == sizes else {
            throw .size("domain sizes \(certificate.domainSizes) differ from the level's \(sizes)")
        }
        let violates: (_ prefix: [Int], _ constraint: Int) -> Bool = { prefix, constraint in
            PhaseGardenRun.violates(level, prefix: prefix, constraint: constraint)
        }
        let solves: (_ values: [Int]) -> Bool = { values in
            guard let loop = PhaseGardenRun.gusts(level, values: values) else { return false }
            if case .synced = PhaseGardenRun.physicalJudge(level, loop) { return true }
            return false
        }
        return try RefutationChecker.verify(certificate, violates: violates, solves: solves)
    }

    /// The R03-F07 shape of a witness (the `LevelWitness` parts): the edits as the solution, the move count as the
    /// shortest length and the work (search nodes, each one timeline run) as the explored count.
    ///
    /// Range: any witness. Cost: O(1) (the edit list is shared, not copied). Exact and deterministic.
    public static func pipelineParts(_ witness: BloomWitness) -> (solution: [GustEdit], shortest: Int, explored: Int) {
        (witness.moves, witness.moveCount, witness.work)
    }

    // MARK: - Independent parts

    /// The play action of a puzzle edit at `tick`: `setGust(slot: slotID, flower: flowerID, tick:)` with
    /// ``PhaseGardenRun/slotID(_:slot:)`` and ``PhaseGardenRun/flowerID(_:value:)``; nil when the slot is outside
    /// 0 … loop − 1 or the value outside 0 … n (an id is nil). Locked slots get an id (the play refuses them).
    /// Deterministic; cost O(1).
    static func action(_ move: GustEdit, in level: PhaseGardenLevel, tick: Int) -> PhaseGardenAction? {
        guard let slot = PhaseGardenRun.slotID(level, slot: move.slot),
              let flower = PhaseGardenRun.flowerID(level, value: move.value) else { return nil }
        return .setGust(slot: slot, flower: flower, tick: tick)
    }

    // MARK: - Digest parts

    /// Applies `action` to `play`, ignoring the result (a refused action leaves the play unchanged). Deterministic;
    /// cost one play action.
    private static func applyIgnoringResult(_ play: inout PhaseGardenPlay, _ action: PhaseGardenAction) {
        _ = play.apply(action)
    }

    /// The fingerprint of `play` (``PhaseGardenPlay/fingerprint``; the last tick and the undo and redo lists
    /// excluded). Deterministic; cost O(loop).
    private static func playFingerprint(_ play: PhaseGardenPlay) -> String {
        play.fingerprint
    }
}
