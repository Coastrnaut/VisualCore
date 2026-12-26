// MoireObservatoryReplay — feature R03-G22-02 T-R03G2202-009 and T-R03G2202-013 (agent D), tested by T-R03G2202-008,
// T-R03G2202-011 and T-R03G2202-012 (User Stories 1, 3, 4 and 5; FR-R03G2202-009, 010, 012; research S7, S8, S10;
// contracts/solver.md). The replay digest of a Moire Observatory play, the play actions of a solver witness and the
// public checks of a witness and of a refutation certificate.
//
// `digest` is the shared `PuzzleReplay.digest` over a fresh `MoireObservatoryPlay`: the play fingerprint before the
// first action and after every action, accepted or refused (a refused action changes nothing, so its fingerprint
// repeats the one before it; the fingerprint covers the level fingerprint, the setting line, the edits spent and the
// outcome, never the last tick or the undo and redo lists), chained through `FingerprintChain`.
//
// A witness is checked from the level's start setting with the public rules only, in this order, the first failing
// step deciding: the target must be a board (`MoireObservatoryPuzzle.isBoard`); its physical judgement
// (`MoireObservatorySky.physicalJudge`) must be `solved`; its move count must equal its changed entries; its edits,
// replayed through the puzzle contract by the shared `PuzzleReplay.replayed` (no budget), must reach the target; the
// same edits as play actions (`actions(for:in:)`: edit i, 0-based, as `setRotation` or `setOffset` of layer `l<k>` at
// tick i + 1, then `commit(tick: n + 1)`) must be n + 1 actions; and played on a fresh play they must all be accepted
// and end `solved` at the target. Minimality is the solver's claim, confirmed independently by
// `PuzzleValidator.certify`.
//
// A certificate is checked from the level alone, never through the solver, `judge` or `firstViolation`. The variables
// are `MoireObservatorySky.domainSizes` (8 rotations, then p offsets, per free layer in order); the domain sizes are
// compared first. A dead end (prefix, c) is accepted only when `MoireObservatorySky.violates(level, prefix:,
// constraint: c)` holds (0 a target is not a star, 1 a forbidden point is a star, 2 too many strays; any other number
// is never violated); a listed solution must be a full-length vector whose setting `MoireObservatorySky.setting`
// builds and whose `physicalJudge` is `solved` (`certifiedImpossible` plays no part). The tiling is confirmed by the
// shared `RefutationChecker`. Integers only; no clock, no random source.
import VisualCoreMath
import VisualCoreSimulation

/// Replay digests, witness actions and the public witness and certificate checks of Moire Observatory, built only on
/// ``MoireObservatoryPlay``, ``MoireObservatoryPuzzle``, ``MoireObservatorySky`` and the shared `PuzzleReplay` and
/// `RefutationChecker`.
public enum MoireObservatoryReplay {
    /// The SHA-256 lowercase hex (64 characters, `PuzzleReplay.digest` over `FingerprintChain`) of the fingerprint of
    /// a fresh play of `level` (``MoireObservatoryPlay/fingerprint``), then the fingerprint after each action of
    /// `actions` in order (accepted or refused; the play's `apply` result is ignored), so `actions.count + 1`
    /// fingerprints.
    ///
    /// Range: any action list (refused actions included; an empty list hashes the start fingerprint alone). Cost:
    /// O(n) play actions (each O(layers + |id|), a commit adding one judgement of at most 144 points of 4 layers) plus
    /// O(n) fingerprints and hashing, and the level fingerprint once. Deterministic: the same level and actions give
    /// the same digest in every process and on every platform; never traps.
    public static func digest(_ level: MoireObservatoryLevel, actions: [MoireObservatoryAction]) -> String {
        let start: MoireObservatoryPlay = MoireObservatoryPlay(level: level)
        return PuzzleReplay.digest(from: start, actions: actions, apply: applyIgnoringResult,
                                   fingerprint: playFingerprint)
    }

    /// The witness edits as play actions: edit i (0-based, witness order) as `setRotation(layer: id, value: v, tick:
    /// i + 1)` for a rotation edit or `setOffset(layer: id, value: v, tick: i + 1)` for an offset edit, then
    /// `commit(tick: n + 1)` for n edits. The id is ``MoireObservatorySky/layerID(_:layer:)`` (`l<k>`); when any
    /// edit's layer is outside 0 … layers − 1 (the id is nil; never for an edit of a board), the result is empty, so
    /// ``verify(_:witness:)`` gives false.
    ///
    /// Range: any witness; the values are not checked here (the play refuses a bad one, a locked layer and every edit
    /// past the budget). Cost: O(edits). Deterministic; never traps.
    public static func actions(for witness: MoireWitness,
                               in level: MoireObservatoryLevel) -> [MoireObservatoryAction] {
        var result: [MoireObservatoryAction] = []
        result.reserveCapacity(witness.moves.count + 1)
        for (index, move) in witness.moves.enumerated() {
            guard let named = action(move, in: level, tick: index + 1) else { return [] }
            result.append(named)
        }
        result.append(.commit(tick: witness.moves.count + 1))
        return result
    }

    /// Whether `witness` reveals `level` under the public rules, from the level's start setting: true exactly when
    /// every step below holds; they are checked in this order and the first failing step gives false.
    ///
    /// 1. The board step: the target is a board (``MoireObservatoryPuzzle/isBoard(_:)``).
    /// 2. The judgement step: ``MoireObservatorySky/physicalJudge(_:_:)`` of the target is `solved`.
    /// 3. The count step: the witness's move count equals its changed entries.
    /// 4. The replay step: the edits, replayed by `PuzzleReplay.replayed` through ``MoireObservatoryPuzzle`` from
    ///    ``MoireObservatoryLevel/startSetting``, are all accepted and reach the target.
    /// 5. The listing step: ``actions(for:in:)`` gives `moves.count + 1` actions.
    /// 6. The play step: the actions, played on a fresh ``MoireObservatoryPlay``, are all accepted.
    /// 7. The outcome step: the play ends with the outcome `solved` and the setting equal to the target.
    ///
    /// The false cases and the step at which each fails:
    /// - a witness needing more edits than the level budget: the play step (the play refuses edit budget + 1 with
    ///   `budgetExhausted`; r03-g22-fx-b3's fourth edit);
    /// - a witness on a level marked `certifiedImpossible`: the outcome step (every action is accepted, but the
    ///   commit ends `impossible`; r03-g22-cx-flag);
    /// - a trivial witness (0 edits, its target a solving start other than the level's): the replay step, because a
    ///   level's own start never solves (the loader refuses it, `startSolved`), so the empty edit list stays at the
    ///   start and does not reach the target;
    /// - a dropped edit (r03-g22-fx-small's witness without its last edit l2 o1 and with changed entries 3, so the
    ///   count agrees): the replay step, the edits reaching `2/1,0/1,2/3`, not the target;
    /// - a target one edit off (r03-g22-fx-small's edits with the target `2/1,1/1,2/1`): the judgement step, the
    ///   target judging `missing:5.2`;
    /// - a changed count (r03-g22-fx-small's 4 edits with changed entries 5): the count step;
    /// - a target that is not a board: the board step; an edit naming no layer of the level fails the replay step
    ///   (the puzzle refuses it) before the listing step could.
    ///
    /// Minimality is not judged here. Cost: O(edits · layers) for the puzzle replay plus O(edits · layers) for the
    /// play, two judgements (the target's and the commit's, each at most 144 points of 4 layers) and the play's level
    /// fingerprint. Deterministic; never traps.
    public static func verify(_ level: MoireObservatoryLevel, witness: MoireWitness) -> Bool {
        let target: MoireSetting = witness.target
        let puzzle: MoireObservatoryPuzzle = MoireObservatoryPuzzle(level: level)
        guard puzzle.isBoard(target) else { return false }
        guard case .solved = MoireObservatorySky.physicalJudge(level, target) else { return false }
        guard witness.moveCount == witness.changedEntries else { return false }
        guard let reached = PuzzleReplay.replayed(puzzle, moves: witness.moves, from: level.startSetting),
              reached == target else { return false }
        let listed: [MoireObservatoryAction] = actions(for: witness, in: level)
        guard listed.count == witness.moves.count + 1 else { return false }
        var play: MoireObservatoryPlay = MoireObservatoryPlay(level: level)
        for next in listed {
            if case .failure = play.apply(next) { return false }
        }
        return play.outcome == .solved && play.setting == target
    }

    /// Re-verifies a refutation certificate of `level` from the level alone and returns the proven number of
    /// revealing settings (0 for an unsolvable level, 1 for a unique one).
    ///
    /// The domain sizes must equal ``MoireObservatorySky/domainSizes(_:)``, checked before any entry (`.size` naming
    /// both lists); then `RefutationChecker.verify` confirms the tiling, every dead end (prefix, c) with
    /// ``MoireObservatorySky/violates(_:prefix:constraint:)`` (a number outside 0 ..< 3 is never violated) and every
    /// listed solution with ``MoireObservatorySky/setting(_:values:)`` non-nil and
    /// ``MoireObservatorySky/physicalJudge(_:_:)`` `solved`. The solver, ``MoireObservatorySky/judge(_:_:)`` and
    /// ``MoireObservatorySky/firstViolation(_:prefix:)`` are never called; the `certifiedImpossible` flag plays no
    /// part.
    ///
    /// Range: any certificate. Cost: one sky evaluation (at most 144 points of 4 layers) per entry plus the tiling
    /// check, O(entries · variables); at most 65,536 entries from the solver. Deterministic; never traps.
    /// - Throws: `RefutationError.size` for domain sizes that differ from the level's, else the checker's refusal
    ///   (`gap`, `overlap`, `incomplete`, `notViolated`, `notSolved`, or its own `size`, for example `size("setting")`
    ///   for a listed solution shorter than the variables).
    public static func verifyCertificate(_ level: MoireObservatoryLevel,
                                         _ certificate: ProductRefutation) throws(RefutationError) -> Int {
        let sizes: [Int] = MoireObservatorySky.domainSizes(level)
        guard certificate.domainSizes == sizes else {
            throw .size("domain sizes \(certificate.domainSizes) differ from the level's \(sizes)")
        }
        let violates: (_ prefix: [Int], _ constraint: Int) -> Bool = { prefix, constraint in
            MoireObservatorySky.violates(level, prefix: prefix, constraint: constraint)
        }
        let solves: (_ values: [Int]) -> Bool = { values in
            guard let setting = MoireObservatorySky.setting(level, values: values) else { return false }
            if case .solved = MoireObservatorySky.physicalJudge(level, setting) { return true }
            return false
        }
        return try RefutationChecker.verify(certificate, violates: violates, solves: solves)
    }

    /// The R03-F07 shape of a witness (the `LevelWitness` parts): the edits as the solution, the move count as the
    /// shortest length and the work (search nodes, each one sky evaluation) as the explored count.
    ///
    /// Range: any witness. Cost: O(1) (the edit list is shared, not copied). Exact and deterministic.
    public static func pipelineParts(_ witness: MoireWitness)
        -> (solution: [MoireDialEdit], shortest: Int, explored: Int) {
        (witness.moves, witness.moveCount, witness.work)
    }

    // MARK: - Independent parts

    /// The play action of a puzzle edit at `tick`: `setRotation(layer: id, value:, tick:)` for a rotation edit or
    /// `setOffset(layer: id, value:, tick:)` for an offset edit, with id ``MoireObservatorySky/layerID(_:layer:)``;
    /// nil when the layer is outside 0 … layers − 1 (the id is nil). Locked layers get an id (the play refuses them)
    /// and the value is passed unchecked (the play refuses one outside its dial). Deterministic; cost O(1).
    static func action(_ move: MoireDialEdit, in level: MoireObservatoryLevel, tick: Int) -> MoireObservatoryAction? {
        guard let id = MoireObservatorySky.layerID(level, layer: move.layer) else { return nil }
        switch move.dial {
        case .rotation: return .setRotation(layer: id, value: move.value, tick: tick)
        case .offset: return .setOffset(layer: id, value: move.value, tick: tick)
        }
    }

    // MARK: - Digest parts

    /// Applies `action` to `play`, ignoring the result (a refused action leaves the play unchanged). Deterministic;
    /// cost one play action.
    private static func applyIgnoringResult(_ play: inout MoireObservatoryPlay, _ action: MoireObservatoryAction) {
        _ = play.apply(action)
    }

    /// The fingerprint of `play` (``MoireObservatoryPlay/fingerprint``; the last tick and the undo and redo lists
    /// excluded). Deterministic; cost O(layers) plus the hash.
    private static func playFingerprint(_ play: MoireObservatoryPlay) -> String {
        play.fingerprint
    }
}
