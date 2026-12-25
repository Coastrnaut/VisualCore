// WavefrontWeaverReplay — feature R03-G18-02 T-R03G1802-006 and T-R03G1802-007 (agent B), tested by T-R03G1802-005 and
// T-R03G1802-007 (User Stories 3, 4 and 5; FR-R03G1802-009, 010, 012; spec clarify Q3 and Q5;
// contracts/wavefront-weaver-solver.md with analyze amendments U5 and A2). The replay digest of a Wavefront Weaver play
// and the public checks of a solver witness and of a refutation certificate.
//
// `digest` is the shared `PuzzleReplay.digest` over a fresh `WavefrontWeaverPlay`: the play fingerprint before the
// first action and after every action, accepted or refused (a refused action changes nothing, so its line repeats the
// one before it; the fingerprint excludes the last tick and the undo and redo lists), chained through
// `FingerprintChain`.
//
// A witness is checked twice, always from the level's start state: the target must be a board
// (`WavefrontWeaverPuzzle.isBoard`) that the field alone weaves (`WavefrontWeaverField.physicalJudge`); its moves,
// replayed through the puzzle contract by the shared `PuzzleReplay.replayed` (no budget), must reach the target; and
// the same moves as play actions (`actions(for:in:)`: a source move `move(source: "s<k>", axis: raw value, tick: i)`
// or a phase turn `turn(source: "s<k>", direction: ±1, tick: i)` on ticks 1 … n, then a commit on tick n + 1), played
// on a fresh play, must all be accepted and end `solved` at the target. A witness needing more moves than the level's
// budget is refused by the play (`budgetExhausted`), and a level marked `certifiedImpossible` ends its commit
// `impossible`, so the check gives false for both. A move naming no source of the level has no id
// (`WavefrontWeaverField.sourceID` is nil; never on a board), so the witness has no action list and is refused.
// The check proves that the moves are legal and weave within the budget; that no shorter list exists is the solver's
// breadth-first claim, confirmed independently by `PuzzleValidator.certify`.
//
// A certificate is checked from the field's public judgements alone, never through the solver. The variables are
// `WavefrontWeaverField.domainSizes` (per source in order: its cell index if movable, the cell count; then its phase if
// tunable, 12); the domain sizes are compared first. A dead end (prefix, c) is accepted only for a prefix no longer
// than the variables for which `WavefrontWeaverField.violates(level, prefix:, constraint: c)` holds (constraint 0 a
// decided source on a rock or another decided source's cell, 1 a target some decided source reaches out of phase, 2 a
// forbidden cell every source reaches in phase; a number outside the constraints is never violated). A listed solution
// must be a full-length vector inside the domains whose `state(_:values:)` exists and whose `firstViolation` is nil
// (legal and woven). The tiling is confirmed by the shared `RefutationChecker`. Integers only; no clock, no random
// source.
import VisualCoreMath
import VisualCoreSimulation

/// Replay digests, witness actions and the public witness and certificate checks of Wavefront Weaver, built only on
/// ``WavefrontWeaverPlay``, ``WavefrontWeaverPuzzle``, ``WavefrontWeaverField`` and the shared `PuzzleReplay` and
/// `RefutationChecker`.
public enum WavefrontWeaverReplay {
    /// The SHA-256 lowercase hex (64 characters, `PuzzleReplay.digest` over `FingerprintChain`) of the fingerprint of a
    /// fresh play of `level` (``WavefrontWeaverPlay/fingerprint``), then the fingerprint after each action of
    /// `actions` in order (accepted or refused; the play's `apply` result is ignored), each fingerprint followed by LF.
    ///
    /// Range: any action list (refused actions included). Cost: O(n) play actions (each O(sources²); a commit adds one
    /// judgement) plus O(n) hashing and the level fingerprint once. Deterministic: the same level and actions give the
    /// same digest in every process and on every platform; never traps.
    public static func digest(_ level: WavefrontWeaverLevel, actions: [WavefrontWeaverAction]) -> String {
        let start: WavefrontWeaverPlay = WavefrontWeaverPlay(level: level)
        return PuzzleReplay.digest(from: start, actions: actions, apply: applyIgnoringResult,
                                   fingerprint: playFingerprint)
    }

    /// The witness moves as play actions: move i (witness order, 1-based) as
    /// `move(source: sourceID, axis: axis.rawValue, tick: i)` for a source step, or
    /// `turn(source: sourceID, direction: turn.direction, tick: i)` for a phase turn (the source is
    /// `DialTurn.control`), then `commit(tick: n + 1)` for n moves. The source id is
    /// ``WavefrontWeaverField/sourceID(_:source:)``; when any move names no source of the level (the id is nil; never
    /// on a board), the result is empty, so ``verify(_:witness:)`` gives false.
    ///
    /// Range: any witness; the moves are not checked here (the play refuses a bad one, and every move past the
    /// budget). Cost: O(moves). Deterministic; never traps.
    public static func actions(for witness: WeaveWitness, in level: WavefrontWeaverLevel) -> [WavefrontWeaverAction] {
        var result: [WavefrontWeaverAction] = []
        result.reserveCapacity(witness.moves.count + 1)
        for (index, move) in witness.moves.enumerated() {
            guard let named = action(move, in: level, tick: index + 1) else { return [] }
            result.append(named)
        }
        result.append(.commit(tick: witness.moves.count + 1))
        return result
    }

    /// Whether `witness` weaves `level` under the public rules, from the level's start state: true exactly when the
    /// target is a board (``WavefrontWeaverPuzzle/isBoard(_:)``); ``WavefrontWeaverField/physicalJudge(_:_:)`` of the
    /// target is `woven`; the witness's move count equals its number of moves; the moves, replayed by
    /// `PuzzleReplay.replayed` through ``WavefrontWeaverPuzzle`` from the start, are all listed and accepted and reach
    /// the target; and the actions of ``actions(for:in:)`` (one per move plus the commit), played on a fresh
    /// ``WavefrontWeaverPlay``, are all accepted and end with the outcome `solved` at the target.
    ///
    /// Range: any witness; one needing more moves than the level budget, one on a level marked `certifiedImpossible`,
    /// or one naming no source of the level gives false. Minimality is not judged here (see the file header). Cost:
    /// O(moves · sources²) plus two judgements and the play's level fingerprint. Deterministic; never traps.
    public static func verify(_ level: WavefrontWeaverLevel, witness: WeaveWitness) -> Bool {
        let start: WeaveState = level.startState
        let target: WeaveState = witness.target
        let puzzle: WavefrontWeaverPuzzle = WavefrontWeaverPuzzle(level: level)
        guard puzzle.isBoard(target) else { return false }
        guard WavefrontWeaverField.physicalJudge(level, target) == .woven else { return false }
        guard witness.moveCount == witness.moves.count else { return false }
        guard let reached = PuzzleReplay.replayed(puzzle, moves: witness.moves, from: start),
              reached == target else { return false }
        let listed: [WavefrontWeaverAction] = actions(for: witness, in: level)
        guard listed.count == witness.moves.count + 1 else { return false }
        var play: WavefrontWeaverPlay = WavefrontWeaverPlay(level: level)
        for next in listed {
            if case .failure = play.apply(next) { return false }
        }
        return play.outcome == .solved && play.state == target
    }

    /// Re-verifies a refutation certificate of `level` from the field's public judgements and returns the proven
    /// number of weaving placements (0 for an unsolvable level, 1 for a unique one).
    ///
    /// The domain sizes must equal ``WavefrontWeaverField/domainSizes(_:)``, checked before anything else; every dead
    /// end (prefix, c) must have a prefix no longer than the variables and satisfy
    /// ``WavefrontWeaverField/violates(_:prefix:constraint:)`` (only the sources the prefix decides are judged; a
    /// number outside 0 ..< 3 is never violated); every listed solution must be a full-length vector inside the
    /// domains whose ``WavefrontWeaverField/state(_:values:)`` exists and whose
    /// ``WavefrontWeaverField/firstViolation(_:prefix:)`` is nil; and the entries must tile the placement space
    /// (`RefutationChecker`). The solver is never called; the `certifiedImpossible` flag plays no part.
    ///
    /// Range: any certificate. Cost: O(entries · (sources² + (targets + forbidden) · sources)) plus the tiling check,
    /// O(entries · variables); at most 65,536 entries from the solver. Deterministic; never traps.
    /// - Throws: `RefutationError.size` for domain sizes that do not match the level, else the checker's refusal
    ///   (`gap`, `overlap`, `incomplete`, `notViolated`, `notSolved`, or its own `size`).
    public static func verifyCertificate(_ level: WavefrontWeaverLevel,
                                         _ certificate: ProductRefutation) throws(RefutationError) -> Int {
        let sizes: [Int] = WavefrontWeaverField.domainSizes(level)
        guard certificate.domainSizes == sizes else {
            throw .size("domain sizes \(certificate.domainSizes) differ from the level's \(sizes)")
        }
        let variables: Int = sizes.count
        let violates: (_ prefix: [Int], _ constraint: Int) -> Bool = { prefix, constraint in
            guard prefix.count <= variables else { return false }
            return WavefrontWeaverField.violates(level, prefix: prefix, constraint: constraint)
        }
        let solves: (_ values: [Int]) -> Bool = { values in
            guard values.count == variables else { return false }
            for position in 0..<variables where values[position] < 0 || values[position] >= sizes[position] {
                return false
            }
            guard WavefrontWeaverField.state(level, values: values) != nil else { return false }
            return WavefrontWeaverField.firstViolation(level, prefix: values) == nil
        }
        return try RefutationChecker.verify(certificate, violates: violates, solves: solves)
    }

    /// The R03-F07 shape of a witness (the `LevelWitness` parts): the moves as the solution, the move count as the
    /// shortest length and the work (enumeration nodes plus discovered states) as the explored count.
    ///
    /// Range: any witness. Cost: O(moves). Exact and deterministic.
    public static func pipelineParts(_ witness: WeaveWitness) -> (solution: [WeaveMove], shortest: Int,
                                                                  explored: Int) {
        (witness.moves, witness.moveCount, witness.work)
    }

    // MARK: - Independent parts

    /// The play action of a puzzle move at `tick`: a source step as
    /// `move(source: sourceID, axis: axis.rawValue, tick:)`, a phase turn as
    /// `turn(source: sourceID(control), direction:, tick:)`; nil when the move names no source of the level
    /// (``WavefrontWeaverField/sourceID(_:source:)`` is nil). Deterministic; cost O(1).
    static func action(_ move: WeaveMove, in level: WavefrontWeaverLevel, tick: Int) -> WavefrontWeaverAction? {
        switch move {
        case .move(let source, let axis):
            guard let id = WavefrontWeaverField.sourceID(level, source: source) else { return nil }
            return .move(source: id, axis: axis.rawValue, tick: tick)
        case .turn(let turn):
            guard let id = WavefrontWeaverField.sourceID(level, source: turn.control) else { return nil }
            return .turn(source: id, direction: turn.direction, tick: tick)
        }
    }

    // MARK: - Digest parts

    /// Applies `action` to `play`, ignoring the result (a refused action leaves the play unchanged).
    private static func applyIgnoringResult(_ play: inout WavefrontWeaverPlay, _ action: WavefrontWeaverAction) {
        _ = play.apply(action)
    }

    /// The fingerprint of `play` (``WavefrontWeaverPlay/fingerprint``; the last tick and the undo and redo lists
    /// excluded).
    private static func playFingerprint(_ play: WavefrontWeaverPlay) -> String {
        play.fingerprint
    }
}
