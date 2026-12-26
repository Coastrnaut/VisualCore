// AuroraGeodeReplay — feature R03-G23-02 T-R03G2302-012 and T-R03G2302-016 (agent D) (User Stories 1, 3 and 5;
// FR-R03G2302-009, 010, 012; SC-R03G2302-004, 006; research S7, S8, S9; contracts/solver.md §Core:
// `AuroraGeodeReplay.swift`). The public checks of the solver's output and the replay digest of Aurora Geode:
// - `digest`: the shared `PuzzleReplay.digest` over a fresh `AuroraGeodePlay`; n + 1 play fingerprints for n actions
//   (the start first), a refused action chaining the unchanged fingerprint again. The play fingerprint covers the
//   level fingerprint, the setting line, the edits spent and the outcome, never the tick.
// - `actions(for:in:)`: a witness's edits as play actions on ticks 1 … n (ids `s<k>` from
//   `AuroraGeodeCrystal.sourceID`), then the commit on tick n + 1.
// - `verify`: the witness re-checked from the public rules only (board, physical judgement, the shared
//   `PuzzleReplay.replayed` from the level's start, then a fresh play of the actions that must end solved).
// - `verifyCertificate`: the shared `RefutationChecker.verify` with the crystal's own constraint form
//   (`AuroraGeodeCrystal.violates`, `setting(_:values:)`, `firstViolation`), after a domain-size check; never the
//   solver and never `AuroraGeodeCrystal.judge`.
// - `pipelineParts`: the (solution, shortest, explored) parts of R03-F07's shared pipeline.
// No own breadth-first queue and no own odometer: every search here is a shared VisualCoreSimulation helper. Integers
// only; no clock, no random source, no global state.
import VisualCoreMath
import VisualCoreSimulation

/// Replay digests, witness actions and the public witness and certificate checks of Aurora Geode.
///
/// Every member is a pure function of its arguments: deterministic on every platform, thread-agnostic, no state.
public enum AuroraGeodeReplay {
    /// The replay digest of `actions` on a fresh play of `level`: the shared ``PuzzleReplay`` digest of the play's
    /// fingerprint before the first action and after each action, so `actions.count + 1` fingerprints. A refused
    /// action leaves the play unchanged and chains the same fingerprint again; an empty list hashes the start
    /// fingerprint alone. Ticks are not covered (the fingerprint excludes them).
    ///
    /// - Returns: 64 lowercase hexadecimal digits (SHA-256 of the chain).
    /// - Complexity: O(actions · (n + one judgement per commit)) plus one canonical fingerprint per step.
    ///   Deterministic: equal in every process and on every platform.
    public static func digest(_ level: AuroraGeodeLevel, actions: [AuroraGeodeAction]) -> String {
        PuzzleReplay.digest(from: AuroraGeodePlay(level: level), actions: actions, apply: applyIgnoringResult,
                            fingerprint: playFingerprint)
    }

    /// The play actions of `witness` on `level`: edit i (0-based) becomes `.turn(source:aim:tick:)` or
    /// `.step(source:direction:tick:)` on tick i + 1 with the id ``AuroraGeodeCrystal/sourceID(_:source:)`` of its
    /// source, then `.commit(tick:)` on tick n + 1, so n + 1 actions. Empty when any edit names a source outside the
    /// level (which a witness of the solver never does).
    ///
    /// - Complexity: O(n). Deterministic.
    public static func actions(for witness: AuroraGeodeWitness, in level: AuroraGeodeLevel) -> [AuroraGeodeAction] {
        var result: [AuroraGeodeAction] = []
        result.reserveCapacity(witness.moves.count + 1)
        for (index, move) in witness.moves.enumerated() {
            guard let named = action(move, in: level, tick: index + 1) else { return [] }
            result.append(named)
        }
        result.append(.commit(tick: witness.moves.count + 1))
        return result
    }

    /// Whether `witness` solves `level` under the public rules from the level's start setting. The checks run in
    /// this order and the first failing one gives false:
    /// 1. the target is a board of the level (``AuroraGeodePuzzle/isBoard(_:)``);
    /// 2. ``AuroraGeodeCrystal/physicalJudge(_:_:)`` of the target is `solved` (the judgement step);
    /// 3. ``AuroraGeodeWitness/moveCount`` equals the number of edits (structural; `moveCount` is computed);
    /// 4. the shared `PuzzleReplay.replayed` of the edits from the level's start reaches the target (the replay
    ///    comparison);
    /// 5. ``actions(for:in:)`` lists n + 1 actions;
    /// 6. a fresh ``AuroraGeodePlay`` accepts every action and ends `solved` with the target as its setting (the play).
    ///
    /// The false cases and the step that refuses each: a witness with more edits than the level's budget, the play's
    /// refusal of edit budget + 1 (`budgetExhausted`, step 6); a level marked `certifiedImpossible`, the commit's
    /// `impossible` (step 6), although the replay reaches the target; a trivial witness (0 edits, its own start as
    /// target), the replay comparison (step 4), because a level's start never solves (the loader refuses
    /// `startSolved`); a witness with its last edit dropped, the replay comparison (step 4); a target one edit away
    /// that does not solve, the physical judgement (step 2); edits reordered so that one steps onto another source's
    /// point, the replay comparison (step 4, `replayed` is nil).
    ///
    /// - Complexity: O(n · moves per setting) for the replay plus n + 1 play actions and two judgements.
    ///   Deterministic; never calls the solver.
    public static func verify(_ level: AuroraGeodeLevel, witness: AuroraGeodeWitness) -> Bool {
        let puzzle: AuroraGeodePuzzle = AuroraGeodePuzzle(level: level)
        let target: AuroraGeodeSetting = witness.target
        guard puzzle.isBoard(target) else { return false }
        guard AuroraGeodeCrystal.physicalJudge(level, target) == .solved else { return false }
        guard witness.moveCount == witness.moves.count else { return false }
        guard let reached = PuzzleReplay.replayed(puzzle, moves: witness.moves, from: level.startSetting),
              reached == target else { return false }
        let listed: [AuroraGeodeAction] = actions(for: witness, in: level)
        guard listed.count == witness.moves.count + 1 else { return false }
        var play: AuroraGeodePlay = AuroraGeodePlay(level: level)
        for next in listed {
            if case .failure = play.apply(next) { return false }
        }
        return play.outcome == .solved && play.setting == target
    }

    /// Re-verifies `certificate` against the crystal's public constraint form and returns the number of solutions it
    /// proves. First the domain sizes must equal ``AuroraGeodeCrystal/domainSizes(_:)`` of `level` (else
    /// ``RefutationError/size(_:)`` naming both size lists, before any entry); then the shared
    /// ``RefutationChecker/verify(_:violates:solves:)`` checks the tiling and each entry: a dead end must violate its
    /// constraint by ``AuroraGeodeCrystal/violates(_:prefix:constraint:)`` (a prefix longer than the variables never
    /// does), a solution must map to a setting (``AuroraGeodeCrystal/setting(_:values:)``) with no violation
    /// (``AuroraGeodeCrystal/firstViolation(_:prefix:)`` nil). Never calls the solver or
    /// ``AuroraGeodeCrystal/judge(_:_:)``.
    ///
    /// - Throws: the first ``RefutationError`` (`size`, `gap`, `overlap`, `incomplete`, `notViolated`, `notSolved`).
    /// - Complexity: O(entries · variables) for the tiling plus one constraint evaluation per entry.
    ///   Deterministic.
    public static func verifyCertificate(_ level: AuroraGeodeLevel,
                                         _ certificate: ProductRefutation) throws(RefutationError) -> Int {
        let sizes: [Int] = AuroraGeodeCrystal.domainSizes(level)
        guard certificate.domainSizes == sizes else {
            throw .size("domain sizes \(certificate.domainSizes) differ from the level's \(sizes)")
        }
        let variables: Int = sizes.count
        let violates: (_ prefix: [Int], _ constraint: Int) -> Bool = { prefix, constraint in
            guard prefix.count <= variables else { return false }
            return AuroraGeodeCrystal.violates(level, prefix: prefix, constraint: constraint)
        }
        let solves: (_ values: [Int]) -> Bool = { values in
            guard AuroraGeodeCrystal.setting(level, values: values) != nil else { return false }
            return AuroraGeodeCrystal.firstViolation(level, prefix: values) == nil
        }
        return try RefutationChecker.verify(certificate, violates: violates, solves: solves)
    }

    /// The parts R03-F07's shared pipeline takes from a witness: its edits, their count (the shortest edit count, as
    /// the walk is breadth-first) and its work (``AuroraGeodeWitness/work``, enumeration nodes plus walk states).
    ///
    /// - Complexity: O(1) (the edit list is shared, not copied). Deterministic.
    public static func pipelineParts(_ witness: AuroraGeodeWitness)
        -> (solution: [AuroraGeodeEdit], shortest: Int, explored: Int) {
        (witness.moves, witness.moveCount, witness.work)
    }

    /// The play action of the puzzle edit `move` on `tick`: `.turn(source:aim:tick:)` for a turn,
    /// `.step(source:direction:tick:)` for a step, with the id ``AuroraGeodeCrystal/sourceID(_:source:)``; nil when
    /// the edit's source lies outside the level. O(1); deterministic.
    static func action(_ move: AuroraGeodeEdit, in level: AuroraGeodeLevel, tick: Int) -> AuroraGeodeAction? {
        guard let id = AuroraGeodeCrystal.sourceID(level, source: move.source) else { return nil }
        switch move.kind {
        case .turn: return .turn(source: id, aim: move.direction, tick: tick)
        case .step: return .step(source: id, direction: move.direction, tick: tick)
        }
    }

    /// Applies `action` to `play`, ignoring the result (a refusal leaves the play unchanged).
    private static func applyIgnoringResult(_ play: inout AuroraGeodePlay, _ action: AuroraGeodeAction) {
        _ = play.apply(action)
    }

    /// The play's fingerprint (``AuroraGeodePlay/fingerprint``).
    private static func playFingerprint(_ play: AuroraGeodePlay) -> String {
        play.fingerprint
    }
}
