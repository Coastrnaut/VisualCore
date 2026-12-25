// SinewaveSculptorReplay — feature R03-G11-02 T-R03G1102-009 and T-R03G1102-010 (agent C), tested by
// T-R03G1102-008 and T-R03G1102-010 (User Stories 3, 4 and 5; FR-R03G1102-009, 010, 012; research S6, S7, S9;
// contracts/sinewave-sculptor-solver.md). The replay digest of a Sinewave Sculptor play and the public checks of a
// solver witness and of a refutation certificate.
//
// `digest` is the shared `PuzzleReplay.digest` over a fresh `SinewaveSculptorPlay`: the play fingerprint before the
// first action and after every action, accepted or refused (a refused action changes nothing, so its line repeats the
// one before it; the fingerprint excludes the last tick), chained through `FingerprintChain`.
//
// A witness is checked twice (research S7), always from the level's start setting: the target must be a board
// (`SinewaveSculptorPuzzle.isBoard`), solve by the loop alone (`SinewaveSculptorLoop.physicalJudge`), and lie exactly
// the move count away from the start (`SinewaveSculptorLoop.dialSteps`); its moves, replayed through the puzzle
// contract by the shared `PuzzleReplay.replayed` (no budget), must reach the target; and the same moves as play
// actions (`actions(for:)`: steps on ticks 1 … n, then a commit on tick n + 1), played on a fresh play, must all be
// accepted and end `solved` at the target. A witness needing more moves than the level's budget is refused by the play
// (`budgetExhausted`), and a level marked `certifiedImpossible` ends its commit `impossible`, so the check gives false
// for both.
//
// A certificate is checked from the level's public judgements alone (research S6), never through the solver. The
// variables are `SinewaveSculptorLoop.variables` (the adjustable dials in harmonic order, amplitude before phase:
// `harmonic0.amplitude`, `harmonic0.phase`, `harmonic1.amplitude`, …), each with the domain
// `SinewaveSculptorLoop.domain`; the domain sizes are compared first. A dead end (prefix, c) is accepted only for a
// prefix no longer than the variables for which `SinewaveSculptorLoop.violates(level, prefix:, constraint: c)` holds
// (constraint 0 the windows in order, judged on a partial prefix over reach boxes; 1 + v void v, judged on a full
// prefix only; a number outside the constraints is never violated). A listed solution must be a full-length vector of
// in-domain indices that `setting(_:values:)` builds and whose `firstViolation` is nil (the physical judgement is
// solved). The tiling is confirmed by the shared `RefutationChecker`. Integers only; no clock, no random source.
import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// Replay digests, witness actions and the public witness and certificate checks of Sinewave Sculptor, built only on
/// ``SinewaveSculptorPlay``, ``SinewaveSculptorPuzzle``, ``SinewaveSculptorLoop`` and the shared `PuzzleReplay` and
/// `RefutationChecker`.
public enum SinewaveSculptorReplay {
    /// The SHA-256 lowercase hex (64 characters, `PuzzleReplay.digest` over `FingerprintChain`) of the fingerprint of a
    /// fresh play of `level` (``SinewaveSculptorPlay/fingerprint``), then the fingerprint after each action of
    /// `actions` in order (accepted or refused; the play's `apply` result is ignored), each fingerprint followed by LF.
    ///
    /// Range: any action list (refused actions included). Cost: O(n) play actions (a commit adds one judgement) plus
    /// O(n) hashing and the level fingerprint once. Deterministic: the same level and actions give the same digest in
    /// every process and on every platform; never traps.
    public static func digest(_ level: SinewaveSculptorLevel, actions: [SinewaveSculptorAction]) -> String {
        let start: SinewaveSculptorPlay = SinewaveSculptorPlay(level: level)
        return PuzzleReplay.digest(from: start, actions: actions, apply: applyIgnoringResult,
                                   fingerprint: playFingerprint)
    }

    /// The witness moves as play actions: move i (witness order, 0-based) as
    /// `step(control: move.dial.controlID, direction: move.direction, tick: i + 1)`, then `commit(tick: n + 1)`; so
    /// n + 1 actions on ticks 1, 2, ….
    ///
    /// Range: any witness; the moves are not checked here (the play refuses a bad one, and every step past the
    /// budget). Cost: O(moves). Deterministic; never traps.
    public static func actions(for witness: SculptorWitness) -> [SinewaveSculptorAction] {
        var result: [SinewaveSculptorAction] = []
        result.reserveCapacity(witness.moves.count + 1)
        var tick: Int = 1
        for move in witness.moves {
            result.append(action(move, tick: tick))
            tick += 1
        }
        result.append(.commit(tick: tick))
        return result
    }

    /// Whether `witness` solves `level` under the public rules, from the level's start setting: true exactly when the
    /// target is a board (``SinewaveSculptorPuzzle/isBoard(_:)``); ``SinewaveSculptorLoop/physicalJudge(_:_:)`` of the
    /// target is `solved`; the move count equals ``SinewaveSculptorLoop/dialSteps(_:from:to:)`` from the start to the
    /// target; the moves, replayed by `PuzzleReplay.replayed` through ``SinewaveSculptorPuzzle`` from the start, are
    /// all accepted and reach the target; and the actions of ``actions(for:)``, played on a fresh
    /// ``SinewaveSculptorPlay``, are all accepted and end with the outcome `solved` at the target.
    ///
    /// Range: any witness; one needing more moves than the level budget, or one on a level marked
    /// `certifiedImpossible`, gives false. Cost: O(moves · (harmonics + |allowed|)) plus two judgements and the play's
    /// level fingerprint. Deterministic; never traps.
    public static func verify(_ level: SinewaveSculptorLevel, witness: SculptorWitness) -> Bool {
        let start: LoopSetting = level.startSetting
        let target: LoopSetting = witness.target
        let puzzle: SinewaveSculptorPuzzle = SinewaveSculptorPuzzle(level: level)
        guard puzzle.isBoard(target) else { return false }
        guard SinewaveSculptorLoop.physicalJudge(level, target) == .solved else { return false }
        guard let distance = SinewaveSculptorLoop.dialSteps(level, from: start, to: target) else { return false }
        guard witness.moves.count == distance && witness.moveCount == distance else { return false }
        guard let reached = PuzzleReplay.replayed(puzzle, moves: witness.moves, from: start),
              reached == target else { return false }
        var play: SinewaveSculptorPlay = SinewaveSculptorPlay(level: level)
        for next in actions(for: witness) {
            if case .failure = play.apply(next) { return false }
        }
        return play.outcome == .solved && play.setting == target
    }

    /// Re-verifies a refutation certificate of `level` from the level's public judgements (research S6) and returns
    /// the proven number of solving settings (0 for an unsolvable level, 1 for a unique one).
    ///
    /// The domain sizes must be `SinewaveSculptorLoop.domain(level, v).count` per variable of
    /// ``SinewaveSculptorLoop/variables(_:)``; every dead end must have a prefix no longer than the variables for which
    /// ``SinewaveSculptorLoop/violates(_:prefix:constraint:)`` holds (a number outside the constraints is never
    /// violated); every listed solution must be a full-length vector of in-domain indices that
    /// ``SinewaveSculptorLoop/setting(_:values:)`` builds and whose ``SinewaveSculptorLoop/firstViolation(_:prefix:)``
    /// is nil; and the entries must tile the setting space (`RefutationChecker`). The solver is never called; the
    /// `certifiedImpossible` flag plays no part.
    ///
    /// Range: any certificate. Cost: O(entries · (variables + 24 · harmonics + 24² · windows + 24 · voids)) plus the
    /// tiling check. Deterministic; never traps.
    /// - Throws: `RefutationError.size` for domain sizes that do not match the level, else the checker's refusal
    ///   (`gap`, `overlap`, `incomplete`, `notViolated`, `notSolved`, or its own `size`).
    public static func verifyCertificate(_ level: SinewaveSculptorLevel,
                                         _ certificate: ProductRefutation) throws(RefutationError) -> Int {
        let sizes: [Int] = domainSizes(level)
        guard certificate.domainSizes == sizes else {
            throw .size("domain sizes \(certificate.domainSizes) differ from the level's \(sizes)")
        }
        let variables: Int = sizes.count
        let violates: (_ prefix: [Int], _ constraint: Int) -> Bool = { prefix, constraint in
            guard prefix.count <= variables else { return false }
            return SinewaveSculptorLoop.violates(level, prefix: prefix, constraint: constraint)
        }
        let solves: (_ setting: [Int]) -> Bool = { setting in
            guard setting.count == variables else { return false }
            guard SinewaveSculptorLoop.setting(level, values: setting) != nil else { return false }
            return SinewaveSculptorLoop.firstViolation(level, prefix: setting) == nil
        }
        return try RefutationChecker.verify(certificate, violates: violates, solves: solves)
    }

    /// The R03-F07 shape of a witness (research S9): the moves as the solution, the move count as the shortest length
    /// and the work as the explored count.
    ///
    /// Range: any witness. Cost: O(moves). Exact and deterministic.
    public static func pipelineParts(_ witness: SculptorWitness)
        -> (solution: [SinewaveSculptorPuzzle.Move], shortest: Int, explored: Int) {
        (witness.moves, witness.moveCount, witness.work)
    }

    // MARK: - Independent variables (research S6)

    /// The domain size of every variable of ``SinewaveSculptorLoop/variables(_:)`` in order: |allowed amplitudes| for
    /// an amplitude dial, |allowed phases| for a phase dial. Deterministic; cost O(variables).
    static func domainSizes(_ level: SinewaveSculptorLevel) -> [Int] {
        var result: [Int] = []
        for dial in SinewaveSculptorLoop.variables(level) {
            result.append(SinewaveSculptorLoop.domain(level, dial).count)
        }
        return result
    }

    /// The play action of a puzzle move at `tick`: a step of the dial named by the move's ``LoopDial/controlID`` in
    /// the move's direction. Deterministic; cost O(1).
    static func action(_ move: SinewaveSculptorPuzzle.Move, tick: Int) -> SinewaveSculptorAction {
        .step(control: move.dial.controlID, direction: move.direction, tick: tick)
    }

    // MARK: - Digest parts

    /// Applies `action` to `play`, ignoring the result (a refused action leaves the play unchanged).
    private static func applyIgnoringResult(_ play: inout SinewaveSculptorPlay, _ action: SinewaveSculptorAction) {
        _ = play.apply(action)
    }

    /// The fingerprint of `play` (``SinewaveSculptorPlay/fingerprint``; the last tick and the undo and redo lists
    /// excluded).
    private static func playFingerprint(_ play: SinewaveSculptorPlay) -> String {
        play.fingerprint
    }
}
