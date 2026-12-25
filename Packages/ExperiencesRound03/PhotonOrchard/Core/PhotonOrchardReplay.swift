// PhotonOrchardReplay — feature R03-G17-02 T-R03G1702-006 and T-R03G1702-007 (agent B), tested by T-R03G1702-005 and
// T-R03G1702-007 (User Stories 3, 4 and 5; FR-R03G1702-009, 010, 012; research S5;
// contracts/photon-orchard-solver.md). The replay digest of a Photon Orchard play and the public checks of a solver
// witness and of a refutation certificate.
//
// `digest` is the shared `PuzzleReplay.digest` over a fresh `PhotonOrchardPlay`: the play fingerprint before the first
// action and after every action, accepted or refused (a refused action changes nothing, so its line repeats the one
// before it; the fingerprint excludes the last tick and the undo and redo lists), chained through `FingerprintChain`.
//
// A witness is checked twice, always from the level's start setting: the target must be a board
// (`PhotonOrchardPuzzle.isBoard`), solve by the field alone (`PhotonOrchardField.physicalJudge`), and lie exactly the
// move count away from the start (the sum over the prisms of the ring distance min(d, 6 − d), `RingTurns`); its moves,
// replayed through the puzzle contract by the shared `PuzzleReplay.replayed` (no budget), must reach the target; and
// the same moves as play actions (`actions(for:in:)`: turns on ticks 1 … n, named by the prism id "p<k>", then a
// commit on tick n + 1), played on a fresh play, must all be accepted and end `solved` at the target. A witness needing
// more turns than the level's budget is refused by the play (`budgetExhausted`), and a level marked
// `certifiedImpossible` ends its commit `impossible`, so the check gives false for both.
//
// A certificate is checked from the field's public judgements alone, never through the solver. The solver's entries
// are one per turnable prism (`PhotonOrchardField.variables`, ascending), each the prism's direction (domain size 6, a
// ring); the domain sizes are compared first. A dead end (prefix, c) is accepted exactly when
// `PhotonOrchardField.violates(level, prefix:, constraint: c)` (the prefix-sound judgement of the decided beams:
// constraint 0 a lost beam, 1 a wrong hue at a fruit, 2 a dark fruit once every beam is decided; a number outside the
// constraints is never violated), so a short prefix is accepted when its decided beams already fail. A listed solution
// must be a full-length vector inside 0 … 5 whose `setting(_:values:)` exists and whose `firstViolation` is nil (the
// physical judgement is solved). The tiling is confirmed by the shared `RefutationChecker`. Integers only; no clock,
// no random source.
import VisualCoreMath
import VisualCoreSimulation

/// Replay digests, witness actions and the public witness and certificate checks of Photon Orchard, built only on
/// ``PhotonOrchardPlay``, ``PhotonOrchardPuzzle``, ``PhotonOrchardField`` and the shared `PuzzleReplay`, `RingTurns`
/// and `RefutationChecker`.
public enum PhotonOrchardReplay {
    /// The domain size of an entry: 6 (a prism's direction, a ring 0 … 5; ``PhotonOrchardField/domainSize``).
    static let entrySize: Int = PhotonOrchardField.domainSize

    /// The SHA-256 lowercase hex (64 characters, `PuzzleReplay.digest` over `FingerprintChain`) of the fingerprint of a
    /// fresh play of `level` (``PhotonOrchardPlay/fingerprint``), then the fingerprint after each action of `actions`
    /// in order (accepted or refused; the play's `apply` result is ignored), each fingerprint followed by LF.
    ///
    /// Range: any action list (refused actions included). Cost: O(n) play actions (a commit adds one judgement) plus
    /// O(n) hashing and the level fingerprint once. Deterministic: the same level and actions give the same digest in
    /// every process and on every platform; never traps.
    public static func digest(_ level: PhotonOrchardLevel, actions: [PhotonOrchardAction]) -> String {
        let start: PhotonOrchardPlay = PhotonOrchardPlay(level: level)
        return PuzzleReplay.digest(from: start, actions: actions, apply: applyIgnoringResult,
                                   fingerprint: playFingerprint)
    }

    /// The witness moves as play actions: move i (witness order, 0-based) as
    /// `turn(prism: prismID(level, control: move.control), direction: move.direction, tick: i + 1)`, then
    /// `commit(tick: n + 1)` for n moves. A move whose control names no prism of the level
    /// (``PhotonOrchardField/prismID(_:control:)`` is nil; never for a solver witness) is left out, its tick unused.
    ///
    /// Range: any witness; the moves are not checked here (the play refuses a bad one, and every turn past the
    /// budget). Cost: O(moves). Deterministic; never traps.
    public static func actions(for witness: PhotonWitness, in level: PhotonOrchardLevel) -> [PhotonOrchardAction] {
        var result: [PhotonOrchardAction] = []
        result.reserveCapacity(witness.moves.count + 1)
        for (index, move) in witness.moves.enumerated() {
            if let turn = action(move, in: level, tick: index + 1) { result.append(turn) }
        }
        result.append(.commit(tick: witness.moves.count + 1))
        return result
    }

    /// Whether `witness` solves `level` under the public rules, from the level's start setting: true exactly when the
    /// target is a board (``PhotonOrchardPuzzle/isBoard(_:)``); ``PhotonOrchardField/physicalJudge(_:_:)`` of the
    /// target is `solved`; the move count equals the ring distance sum from the start to the target
    /// (``turnCount(from:to:)``); the moves, replayed by `PuzzleReplay.replayed` through ``PhotonOrchardPuzzle`` from
    /// the start, are all listed and accepted and reach the target; and the actions of ``actions(for:in:)``, played on
    /// a fresh ``PhotonOrchardPlay``, are all accepted and end with the outcome `solved` at the target.
    ///
    /// Range: any witness; one needing more turns than the level budget, or one on a level marked
    /// `certifiedImpossible`, gives false. Cost: O(moves · prisms) plus two judgements and the play's level
    /// fingerprint. Deterministic; never traps.
    public static func verify(_ level: PhotonOrchardLevel, witness: PhotonWitness) -> Bool {
        let start: PhotonSetting = level.startSetting
        let target: PhotonSetting = witness.target
        let puzzle: PhotonOrchardPuzzle = PhotonOrchardPuzzle(level: level)
        guard puzzle.isBoard(target) else { return false }
        guard PhotonOrchardField.physicalJudge(level, target) == .solved else { return false }
        guard let distance = turnCount(from: start, to: target) else { return false }
        guard witness.moves.count == distance && witness.moveCount == distance else { return false }
        guard let reached = PuzzleReplay.replayed(puzzle, moves: witness.moves, from: start),
              reached == target else { return false }
        var play: PhotonOrchardPlay = PhotonOrchardPlay(level: level)
        for next in actions(for: witness, in: level) {
            if case .failure = play.apply(next) { return false }
        }
        return play.outcome == .solved && play.setting == target
    }

    /// Re-verifies a refutation certificate of `level` from the field's public judgements and returns the proven
    /// number of solving settings (0 for an unsolvable level, 1 for a unique one).
    ///
    /// The domain sizes must be [6] once per variable of ``PhotonOrchardField/variables(_:)`` (the turnable prisms),
    /// checked before anything else; every dead end (prefix, c) must satisfy
    /// ``PhotonOrchardField/violates(_:prefix:constraint:)`` (only the beams the prefix decides are judged; a number
    /// outside the constraints is never violated); every listed solution must be a full-length vector inside 0 … 5
    /// whose ``PhotonOrchardField/setting(_:values:)`` exists and whose
    /// ``PhotonOrchardField/firstViolation(_:prefix:)`` is nil; and the entries must tile the setting space
    /// (`RefutationChecker`). The solver is never called; the `certifiedImpossible` flag plays no part.
    ///
    /// Range: any certificate. Cost: O(entries · beam walk) plus the tiling check; at most 1,296 leaves for a legal
    /// level. Deterministic; never traps.
    /// - Throws: `RefutationError.size` for domain sizes that do not match the level, else the checker's refusal
    ///   (`gap`, `overlap`, `incomplete`, `notViolated`, `notSolved`, or its own `size`).
    public static func verifyCertificate(_ level: PhotonOrchardLevel,
                                         _ certificate: ProductRefutation) throws(RefutationError) -> Int {
        let sizes: [Int] = domainSizes(level)
        guard certificate.domainSizes == sizes else {
            throw .size("domain sizes \(certificate.domainSizes) differ from the level's \(sizes)")
        }
        let entryCount: Int = sizes.count
        let violates: (_ prefix: [Int], _ constraint: Int) -> Bool = { prefix, constraint in
            guard prefix.count <= entryCount else { return false }
            return PhotonOrchardField.violates(level, prefix: prefix, constraint: constraint)
        }
        let solves: (_ setting: [Int]) -> Bool = { setting in
            guard setting.count == entryCount else { return false }
            for value in setting where value < 0 || value >= entrySize { return false }
            guard PhotonOrchardField.setting(level, values: setting) != nil else { return false }
            return PhotonOrchardField.firstViolation(level, prefix: setting) == nil
        }
        return try RefutationChecker.verify(certificate, violates: violates, solves: solves)
    }

    /// The R03-F07 shape of a witness (the `LevelWitness` parts): the moves as the solution, the move count as the
    /// shortest length and the work as the explored count.
    ///
    /// Range: any witness. Cost: O(moves). Exact and deterministic.
    public static func pipelineParts(_ witness: PhotonWitness) -> (solution: [DialTurn], shortest: Int,
                                                                   explored: Int) {
        (witness.moves, witness.moveCount, witness.work)
    }

    // MARK: - Independent parts

    /// The domain sizes of the solver's entries of `level`: [6] once per variable of
    /// ``PhotonOrchardField/variables(_:)`` (the turnable prisms, ascending; 1 … 4 entries for a legal level).
    /// Deterministic; cost O(prisms · pinned).
    static func domainSizes(_ level: PhotonOrchardLevel) -> [Int] {
        Array(repeating: entrySize, count: PhotonOrchardField.variables(level).count)
    }

    /// The fewest turns from `start` to `target`: the sum over every prism of `RingTurns.distance` of the directions
    /// on the 6-step ring (0 … 3 per prism); nil when the two settings hold different direction counts. Pinned prisms
    /// count like any other (a board keeps them equal, so they add 0). Deterministic; cost O(prisms).
    static func turnCount(from start: PhotonSetting, to target: PhotonSetting) -> Int? {
        let count: Int = start.directions.count
        guard target.directions.count == count else { return nil }
        var total: Int = 0
        for prism in 0..<count {
            total += RingTurns.distance(from: start.directions[prism], to: target.directions[prism],
                                        count: entrySize)
        }
        return total
    }

    /// The play action of a puzzle move at `tick`: a turn of the prism named by its id
    /// (``PhotonOrchardField/prismID(_:control:)``) in the move's direction; nil when the control names no prism of
    /// the level. Deterministic; cost O(1).
    static func action(_ move: DialTurn, in level: PhotonOrchardLevel, tick: Int) -> PhotonOrchardAction? {
        guard let prism = PhotonOrchardField.prismID(level, control: move.control) else { return nil }
        return .turn(prism: prism, direction: move.direction, tick: tick)
    }

    // MARK: - Digest parts

    /// Applies `action` to `play`, ignoring the result (a refused action leaves the play unchanged).
    private static func applyIgnoringResult(_ play: inout PhotonOrchardPlay, _ action: PhotonOrchardAction) {
        _ = play.apply(action)
    }

    /// The fingerprint of `play` (``PhotonOrchardPlay/fingerprint``; the last tick and the undo and redo lists
    /// excluded).
    private static func playFingerprint(_ play: PhotonOrchardPlay) -> String {
        play.fingerprint
    }
}
