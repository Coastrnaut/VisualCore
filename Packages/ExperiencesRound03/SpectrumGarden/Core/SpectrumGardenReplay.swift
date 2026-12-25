// SpectrumGardenReplay — feature R03-G13-02 T-R03G1302-006 and T-R03G1302-007 (agent B), tested by
// T-R03G1302-005 and T-R03G1302-007 (User Stories 3, 4 and 5; FR-R03G1302-009, 010, 012; research S5;
// contracts/spectrum-garden-solver.md). The replay digest of a Spectrum Garden play and the public checks of a solver
// witness and of a refutation certificate.
//
// `digest` is the shared `PuzzleReplay.digest` over a fresh `SpectrumGardenPlay`: the play fingerprint before the
// first action and after every action, accepted or refused (a refused action changes nothing, so its line repeats the
// one before it; the fingerprint excludes the last tick and the undo and redo lists), chained through
// `FingerprintChain`.
//
// A witness is checked twice, always from the level's start setting: the target must be a board
// (`SpectrumGardenPuzzle.isBoard`), solve by the light alone (`SpectrumGardenLight.physicalJudge`), and lie exactly
// the move count away from the start (the sum over the lamps of the ring distance min(d, 12 − d), `RingTurns`); its
// moves, replayed through the puzzle contract by the shared `PuzzleReplay.replayed` (no budget), must reach the
// target; and the same moves as play actions (`actions(for:in:)`: turns on ticks 1 … n, named by the lamp's bed id,
// then a commit on tick n + 1), played on a fresh play, must all be accepted and end `solved` at the target. A witness
// needing more turns than the level's budget is refused by the play (`budgetExhausted`), and a level marked
// `certifiedImpossible` ends its commit `impossible`, so the check gives false for both.
//
// A certificate is checked from the light's public judgements alone, never through the solver. The variables are
// `SpectrumGardenLight.variables` (the turnable lamps, row-major), each with the 12 hues 0 … 11
// (`SpectrumGardenLight.domainSize`; the domain index is the hue); the domain sizes are compared first. A dead end
// (prefix, c) is accepted only for a prefix no longer than the variables for which
// `SpectrumGardenLight.violates(level, prefix:, constraint: c)` holds (constraint 0 a decided marked flower closed,
// 1 a decided unmarked flower open; a number outside the constraints is never violated). A listed solution must be a
// full-length vector that `setting(_:values:)` builds and whose `firstViolation` is nil (the physical judgement is
// solved). The tiling is confirmed by the shared `RefutationChecker`. Integers only; no clock, no random source.
import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// Replay digests, witness actions and the public witness and certificate checks of Spectrum Garden, built only on
/// ``SpectrumGardenPlay``, ``SpectrumGardenPuzzle``, ``SpectrumGardenLight`` and the shared `PuzzleReplay`,
/// `RingTurns` and `RefutationChecker`.
public enum SpectrumGardenReplay {
    /// The SHA-256 lowercase hex (64 characters, `PuzzleReplay.digest` over `FingerprintChain`) of the fingerprint of a
    /// fresh play of `level` (``SpectrumGardenPlay/fingerprint``), then the fingerprint after each action of `actions`
    /// in order (accepted or refused; the play's `apply` result is ignored), each fingerprint followed by LF.
    ///
    /// Range: any action list (refused actions included). Cost: O(n) play actions (a commit adds one judgement) plus
    /// O(n) hashing and the level fingerprint once. Deterministic: the same level and actions give the same digest in
    /// every process and on every platform; never traps.
    public static func digest(_ level: SpectrumGardenLevel, actions: [SpectrumGardenAction]) -> String {
        let start: SpectrumGardenPlay = SpectrumGardenPlay(level: level)
        return PuzzleReplay.digest(from: start, actions: actions, apply: applyIgnoringResult,
                                   fingerprint: playFingerprint)
    }

    /// The witness moves as play actions: move i (witness order, 0-based) as
    /// `turn(lamp: bedID(level, bed: move.control), direction: move.direction, tick: i + 1)`, then
    /// `commit(tick: n + 1)`; so n + 1 actions on ticks 1, 2, …. A control outside the garden (no bed id) becomes the
    /// empty id, which the play refuses as `unknownLamp`.
    ///
    /// Range: any witness; the moves are not checked here (the play refuses a bad one, and every turn past the
    /// budget). Cost: O(moves). Deterministic; never traps.
    public static func actions(for witness: GardenWitness, in level: SpectrumGardenLevel) -> [SpectrumGardenAction] {
        var result: [SpectrumGardenAction] = []
        result.reserveCapacity(witness.moves.count + 1)
        var tick: Int = 1
        for move in witness.moves {
            result.append(action(move, in: level, tick: tick))
            tick += 1
        }
        result.append(.commit(tick: tick))
        return result
    }

    /// Whether `witness` solves `level` under the public rules, from the level's start setting: true exactly when the
    /// target is a board (``SpectrumGardenPuzzle/isBoard(_:)``); ``SpectrumGardenLight/physicalJudge(_:_:)`` of the
    /// target is `solved`; the move count equals the ring distance sum from the start to the target
    /// (``turnCount(from:to:)``); the moves, replayed by `PuzzleReplay.replayed` through ``SpectrumGardenPuzzle`` from
    /// the start, are all listed and accepted and reach the target; and the actions of ``actions(for:in:)``, played on
    /// a fresh ``SpectrumGardenPlay``, are all accepted and end with the outcome `solved` at the target.
    ///
    /// Range: any witness; one needing more turns than the level budget, or one on a level marked
    /// `certifiedImpossible`, gives false. Cost: O(moves · lamps) plus two judgements and the play's level
    /// fingerprint. Deterministic; never traps.
    public static func verify(_ level: SpectrumGardenLevel, witness: GardenWitness) -> Bool {
        let start: GardenSetting = level.startSetting
        let target: GardenSetting = witness.target
        let puzzle: SpectrumGardenPuzzle = SpectrumGardenPuzzle(level: level)
        guard puzzle.isBoard(target) else { return false }
        guard SpectrumGardenLight.physicalJudge(level, target) == .solved else { return false }
        guard let distance = turnCount(from: start, to: target) else { return false }
        guard witness.moves.count == distance && witness.moveCount == distance else { return false }
        guard let reached = PuzzleReplay.replayed(puzzle, moves: witness.moves, from: start),
              reached == target else { return false }
        var play: SpectrumGardenPlay = SpectrumGardenPlay(level: level)
        for next in actions(for: witness, in: level) {
            if case .failure = play.apply(next) { return false }
        }
        return play.outcome == .solved && play.setting == target
    }

    /// Re-verifies a refutation certificate of `level` from the light's public judgements and returns the proven
    /// number of solving settings (0 for an unsolvable level, 1 for a unique one).
    ///
    /// The domain sizes must be one ``SpectrumGardenLight/domainSize`` (12) per variable of
    /// ``SpectrumGardenLight/variables(_:)``, checked before anything else; every dead end must have a prefix no longer
    /// than the variables for which ``SpectrumGardenLight/violates(_:prefix:constraint:)`` holds (a number outside the
    /// constraints is never violated); every listed solution must be a full-length vector that
    /// ``SpectrumGardenLight/setting(_:values:)`` builds and whose ``SpectrumGardenLight/firstViolation(_:prefix:)`` is
    /// nil; and the entries must tile the setting space (`RefutationChecker`). The solver is never called; the
    /// `certifiedImpossible` flag plays no part.
    ///
    /// Range: any certificate. Cost: O(entries · (variables + panes · lamps)) plus the tiling check. Deterministic;
    /// never traps.
    /// - Throws: `RefutationError.size` for domain sizes that do not match the level, else the checker's refusal
    ///   (`gap`, `overlap`, `incomplete`, `notViolated`, `notSolved`, or its own `size`).
    public static func verifyCertificate(_ level: SpectrumGardenLevel,
                                         _ certificate: ProductRefutation) throws(RefutationError) -> Int {
        let sizes: [Int] = domainSizes(level)
        guard certificate.domainSizes == sizes else {
            throw .size("domain sizes \(certificate.domainSizes) differ from the level's \(sizes)")
        }
        let variables: Int = sizes.count
        let violates: (_ prefix: [Int], _ constraint: Int) -> Bool = { prefix, constraint in
            guard prefix.count <= variables else { return false }
            return SpectrumGardenLight.violates(level, prefix: prefix, constraint: constraint)
        }
        let solves: (_ setting: [Int]) -> Bool = { setting in
            guard setting.count == variables else { return false }
            guard SpectrumGardenLight.setting(level, values: setting) != nil else { return false }
            return SpectrumGardenLight.firstViolation(level, prefix: setting) == nil
        }
        return try RefutationChecker.verify(certificate, violates: violates, solves: solves)
    }

    /// The R03-F07 shape of a witness (the `LevelWitness` parts): the moves as the solution, the move count as the
    /// shortest length and the work as the explored count.
    ///
    /// Range: any witness. Cost: O(moves). Exact and deterministic.
    public static func pipelineParts(_ witness: GardenWitness) -> (solution: [DialTurn], shortest: Int, explored: Int) {
        (witness.moves, witness.moveCount, witness.work)
    }

    // MARK: - Independent parts

    /// The domain size of every variable of ``SpectrumGardenLight/variables(_:)`` in order: always
    /// ``SpectrumGardenLight/domainSize`` (12). Deterministic; cost O(variables).
    static func domainSizes(_ level: SpectrumGardenLevel) -> [Int] {
        Array(repeating: SpectrumGardenLight.domainSize, count: SpectrumGardenLight.variables(level).count)
    }

    /// The fewest turns from `start` to `target`: the sum over the lamps of `RingTurns.distance` on the 12-step ring
    /// (0 … 6 per lamp); nil when the two settings hold different lamp counts. Deterministic; cost O(lamps).
    static func turnCount(from start: GardenSetting, to target: GardenSetting) -> Int? {
        guard start.hues.count == target.hues.count else { return nil }
        var total: Int = 0
        for index in 0..<start.hues.count {
            total += RingTurns.distance(from: start.hues[index], to: target.hues[index],
                                        count: SpectrumGardenLight.domainSize)
        }
        return total
    }

    /// The play action of a puzzle move at `tick`: a turn of the lamp named by its bed id
    /// (``SpectrumGardenLight/bedID(_:bed:)``; the empty id outside the garden) in the move's direction.
    /// Deterministic; cost O(1).
    static func action(_ move: DialTurn, in level: SpectrumGardenLevel, tick: Int) -> SpectrumGardenAction {
        let lamp: String = SpectrumGardenLight.bedID(level, bed: move.control) ?? ""
        return .turn(lamp: lamp, direction: move.direction, tick: tick)
    }

    // MARK: - Digest parts

    /// Applies `action` to `play`, ignoring the result (a refused action leaves the play unchanged).
    private static func applyIgnoringResult(_ play: inout SpectrumGardenPlay, _ action: SpectrumGardenAction) {
        _ = play.apply(action)
    }

    /// The fingerprint of `play` (``SpectrumGardenPlay/fingerprint``; the last tick and the undo and redo lists
    /// excluded).
    private static func playFingerprint(_ play: SpectrumGardenPlay) -> String {
        play.fingerprint
    }
}
