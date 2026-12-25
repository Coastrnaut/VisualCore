// ColorVaultsReplay — feature R03-G16-02 T-R03G1602-006 and T-R03G1602-007 (agent B), tested by T-R03G1602-005 and
// T-R03G1602-007 (User Stories 3, 4 and 5; FR-R03G1602-009, 010, 012; research S5;
// contracts/color-vaults-solver.md). The replay digest of a Color Vaults play and the public checks of a solver witness
// and of a refutation certificate.
//
// `digest` is the shared `PuzzleReplay.digest` over a fresh `ColorVaultsPlay`: the play fingerprint before the first
// action and after every action, accepted or refused (a refused action changes nothing, so its line repeats the one
// before it; the fingerprint excludes the last tick and the undo and redo lists), chained through `FingerprintChain`.
//
// A witness is checked twice, always from the level's start setting: the target must be a board
// (`ColorVaultsPuzzle.isBoard`), solve by the field alone (`ColorVaultsField.physicalJudge`), and lie exactly the move
// count away from the start (the sum over the gates of the ring distance min(d, 12 − d), `RingTurns`); its moves,
// replayed through the puzzle contract by the shared `PuzzleReplay.replayed` (no budget), must reach the target; and
// the same moves as play actions (`actions(for:in:)`: turns on ticks 1 … n, named by the gate id "g<k>", then a commit
// on tick n + 1), played on a fresh play, must all be accepted and end `solved` at the target. A witness needing more
// turns than the level's budget is refused by the play (`budgetExhausted`), and a level marked `certifiedImpossible`
// ends its commit `impossible`, so the check gives false for both.
//
// A certificate is checked from the field's public judgements alone, never through the solver. The solver's entries
// are one per turnable gate (`ColorVaultsField.variables`, ascending), each the gate's shift (domain size 12, a ring);
// the domain sizes are compared first. A dead end (prefix, c) is accepted exactly when
// `ColorVaultsField.violates(level, prefix:, constraint: c)` (the prefix-sound judgement of the decided chambers:
// constraint 0 an astray hue target, 1 a leaking dark target, 2 a clash; a number outside the constraints is never
// violated), so a short prefix is accepted when its decided chambers already fail. A listed solution must be a
// full-length vector inside 0 … 11 whose `setting(_:values:)` exists and whose `firstViolation` is nil (the physical
// judgement is solved). The tiling is confirmed by the shared `RefutationChecker`. Integers only; no clock, no random
// source.
import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// Replay digests, witness actions and the public witness and certificate checks of Color Vaults, built only on
/// ``ColorVaultsPlay``, ``ColorVaultsPuzzle``, ``ColorVaultsField`` and the shared `PuzzleReplay`, `RingTurns` and
/// `RefutationChecker`.
public enum ColorVaultsReplay {
    /// The domain size of an entry: 12 (a gate's shift, a ring 0 … 11; ``ColorVaultsField/domainSize``).
    static let entrySize: Int = ColorVaultsField.domainSize

    /// The SHA-256 lowercase hex (64 characters, `PuzzleReplay.digest` over `FingerprintChain`) of the fingerprint of a
    /// fresh play of `level` (``ColorVaultsPlay/fingerprint``), then the fingerprint after each action of `actions` in
    /// order (accepted or refused; the play's `apply` result is ignored), each fingerprint followed by LF.
    ///
    /// Range: any action list (refused actions included). Cost: O(n) play actions (a commit adds one judgement) plus
    /// O(n) hashing and the level fingerprint once. Deterministic: the same level and actions give the same digest in
    /// every process and on every platform; never traps.
    public static func digest(_ level: ColorVaultsLevel, actions: [ColorVaultsAction]) -> String {
        let start: ColorVaultsPlay = ColorVaultsPlay(level: level)
        return PuzzleReplay.digest(from: start, actions: actions, apply: applyIgnoringResult,
                                   fingerprint: playFingerprint)
    }

    /// The witness moves as play actions: move i (witness order, 0-based) as
    /// `turn(gate: gateID(level, control: move.control), direction: move.direction, tick: i + 1)`, then
    /// `commit(tick: n + 1)` for n moves. A move whose control names no gate of the level
    /// (``ColorVaultsField/gateID(_:control:)`` is nil; never for a solver witness) is left out, its tick unused.
    ///
    /// Range: any witness; the moves are not checked here (the play refuses a bad one, and every turn past the
    /// budget). Cost: O(moves). Deterministic; never traps.
    public static func actions(for witness: VaultWitness, in level: ColorVaultsLevel) -> [ColorVaultsAction] {
        var result: [ColorVaultsAction] = []
        result.reserveCapacity(witness.moves.count + 1)
        for (index, move) in witness.moves.enumerated() {
            if let turn = action(move, in: level, tick: index + 1) { result.append(turn) }
        }
        result.append(.commit(tick: witness.moves.count + 1))
        return result
    }

    /// Whether `witness` solves `level` under the public rules, from the level's start setting: true exactly when the
    /// target is a board (``ColorVaultsPuzzle/isBoard(_:)``); ``ColorVaultsField/physicalJudge(_:_:)`` of the target
    /// is `solved`; the move count equals the ring distance sum from the start to the target
    /// (``turnCount(from:to:)``); the moves, replayed by `PuzzleReplay.replayed` through ``ColorVaultsPuzzle`` from
    /// the start, are all listed and accepted and reach the target; and the actions of ``actions(for:in:)``, played on
    /// a fresh ``ColorVaultsPlay``, are all accepted and end with the outcome `solved` at the target.
    ///
    /// Range: any witness; one needing more turns than the level budget, or one on a level marked
    /// `certifiedImpossible`, gives false. Cost: O(moves · chambers) plus two judgements and the play's level
    /// fingerprint. Deterministic; never traps.
    public static func verify(_ level: ColorVaultsLevel, witness: VaultWitness) -> Bool {
        let start: VaultSetting = level.startSetting
        let target: VaultSetting = witness.target
        let puzzle: ColorVaultsPuzzle = ColorVaultsPuzzle(level: level)
        guard puzzle.isBoard(target) else { return false }
        guard ColorVaultsField.physicalJudge(level, target) == .solved else { return false }
        guard let distance = turnCount(from: start, to: target) else { return false }
        guard witness.moves.count == distance && witness.moveCount == distance else { return false }
        guard let reached = PuzzleReplay.replayed(puzzle, moves: witness.moves, from: start),
              reached == target else { return false }
        var play: ColorVaultsPlay = ColorVaultsPlay(level: level)
        for next in actions(for: witness, in: level) {
            if case .failure = play.apply(next) { return false }
        }
        return play.outcome == .solved && play.setting == target
    }

    /// Re-verifies a refutation certificate of `level` from the field's public judgements and returns the proven
    /// number of solving settings (0 for an unsolvable level, 1 for a unique one).
    ///
    /// The domain sizes must be [12] once per variable of ``ColorVaultsField/variables(_:)`` (the turnable gates),
    /// checked before anything else; every dead end (prefix, c) must satisfy
    /// ``ColorVaultsField/violates(_:prefix:constraint:)`` (only the chambers the prefix decides are judged; a number
    /// outside the constraints is never violated); every listed solution must be a full-length vector inside 0 … 11
    /// whose ``ColorVaultsField/setting(_:values:)`` exists and whose ``ColorVaultsField/firstViolation(_:prefix:)`` is
    /// nil; and the entries must tile the setting space (`RefutationChecker`). The solver is never called; the
    /// `certifiedImpossible` flag plays no part.
    ///
    /// Range: any certificate. Cost: O(entries · chambers²) plus the tiling check. Deterministic; never traps.
    /// - Throws: `RefutationError.size` for domain sizes that do not match the level, else the checker's refusal
    ///   (`gap`, `overlap`, `incomplete`, `notViolated`, `notSolved`, or its own `size`).
    public static func verifyCertificate(_ level: ColorVaultsLevel,
                                         _ certificate: ProductRefutation) throws(RefutationError) -> Int {
        let sizes: [Int] = domainSizes(level)
        guard certificate.domainSizes == sizes else {
            throw .size("domain sizes \(certificate.domainSizes) differ from the level's \(sizes)")
        }
        let entryCount: Int = sizes.count
        let violates: (_ prefix: [Int], _ constraint: Int) -> Bool = { prefix, constraint in
            guard prefix.count <= entryCount else { return false }
            return ColorVaultsField.violates(level, prefix: prefix, constraint: constraint)
        }
        let solves: (_ setting: [Int]) -> Bool = { setting in
            guard setting.count == entryCount else { return false }
            for value in setting where value < 0 || value >= entrySize { return false }
            guard ColorVaultsField.setting(level, values: setting) != nil else { return false }
            return ColorVaultsField.firstViolation(level, prefix: setting) == nil
        }
        return try RefutationChecker.verify(certificate, violates: violates, solves: solves)
    }

    /// The R03-F07 shape of a witness (the `LevelWitness` parts): the moves as the solution, the move count as the
    /// shortest length and the work as the explored count.
    ///
    /// Range: any witness. Cost: O(moves). Exact and deterministic.
    public static func pipelineParts(_ witness: VaultWitness) -> (solution: [DialTurn], shortest: Int,
                                                                  explored: Int) {
        (witness.moves, witness.moveCount, witness.work)
    }

    // MARK: - Independent parts

    /// The domain sizes of the solver's entries of `level`: [12] once per variable of
    /// ``ColorVaultsField/variables(_:)`` (the turnable gates, ascending; 1 … 4 entries for a legal level).
    /// Deterministic; cost O(chambers · pinned).
    static func domainSizes(_ level: ColorVaultsLevel) -> [Int] {
        Array(repeating: entrySize, count: ColorVaultsField.variables(level).count)
    }

    /// The fewest turns from `start` to `target`: the sum over the gates 1 … n − 1 of `RingTurns.distance` of the
    /// shifts on the 12-step ring (0 … 6 per gate); nil when the two settings hold different shift counts. Pinned
    /// gates count like any other (a board keeps them equal, so they add 0). Deterministic; cost O(chambers).
    static func turnCount(from start: VaultSetting, to target: VaultSetting) -> Int? {
        let count: Int = start.shifts.count
        guard target.shifts.count == count else { return nil }
        var total: Int = 0
        for gate in 0..<count {
            total += RingTurns.distance(from: start.shifts[gate], to: target.shifts[gate], count: entrySize)
        }
        return total
    }

    /// The play action of a puzzle move at `tick`: a turn of the gate named by its id
    /// (``ColorVaultsField/gateID(_:control:)``) in the move's direction; nil when the control names no gate of the
    /// level. Deterministic; cost O(1).
    static func action(_ move: DialTurn, in level: ColorVaultsLevel, tick: Int) -> ColorVaultsAction? {
        guard let gate = ColorVaultsField.gateID(level, control: move.control) else { return nil }
        return .turn(gate: gate, direction: move.direction, tick: tick)
    }

    // MARK: - Digest parts

    /// Applies `action` to `play`, ignoring the result (a refused action leaves the play unchanged).
    private static func applyIgnoringResult(_ play: inout ColorVaultsPlay, _ action: ColorVaultsAction) {
        _ = play.apply(action)
    }

    /// The fingerprint of `play` (``ColorVaultsPlay/fingerprint``; the last tick and the undo and redo lists
    /// excluded).
    private static func playFingerprint(_ play: ColorVaultsPlay) -> String {
        play.fingerprint
    }
}
