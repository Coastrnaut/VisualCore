// SurfaceSonataReplay — feature R03-G14-02 T-R03G1402-006 and T-R03G1402-007 (agent B), tested by
// T-R03G1402-005 and T-R03G1402-007 (User Stories 3, 4 and 5; FR-R03G1402-009, 010, 012; research S5;
// contracts/surface-sonata-solver.md). The replay digest of a Surface Sonata play and the public checks of a solver
// witness and of a refutation certificate.
//
// `digest` is the shared `PuzzleReplay.digest` over a fresh `SurfaceSonataPlay`: the play fingerprint before the
// first action and after every action, accepted or refused (a refused action changes nothing, so its line repeats the
// one before it; the fingerprint excludes the last tick and the undo and redo lists), chained through
// `FingerprintChain`.
//
// A witness is checked twice, always from the level's start setting: the target must be a board
// (`SurfaceSonataPuzzle.isBoard`), solve by the roll alone (`SurfaceSonataMembrane.physicalJudge`), and lie exactly the
// move count away from the start (the sum over the patches of the frequency line distance |Δf| plus the phase ring
// distance min(d, 12 − d), `RingTurns`); its moves, replayed through the puzzle contract by the shared
// `PuzzleReplay.replayed` (no budget), must reach the target; and the same moves as play actions
// (`actions(for:in:)`: turns on ticks 1 … n, named by the dial id "f<k>" or "p<k>", then a commit on tick n + 1),
// played on a fresh play, must all be accepted and end `solved` at the target. A witness needing more turns than the
// level's budget is refused by the play (`budgetExhausted`), and a level marked `certifiedImpossible` ends its commit
// `impossible`, so the check gives false for both.
//
// A certificate is checked from the membrane's public judgements alone, never through the solver. The solver's
// entries are two per turnable patch (`SurfaceSonataMembrane.variables`, ascending): frequency − 1 (domain size 4, a
// line) then phase (domain size 12, a ring); the domain sizes are compared first. A full entry vector e converts to
// the membrane's 48-value form 12 · e[2i] + e[2i + 1] per patch. A dead end (prefix, c) is accepted only for a full
// prefix whose converted form `SurfaceSonataMembrane.violates(level, prefix:, constraint: c)` (constraint 0 a teeter,
// 1 a bead outside its cradle, 2 a collision; a number outside the constraints is never violated); a shorter prefix
// is never refuted, since every height depends on every patch. A listed solution must be a full-length vector inside
// the domains whose converted form `setting(_:values:)` builds and whose `firstViolation` is nil (the physical
// judgement is solved). The tiling is confirmed by the shared `RefutationChecker`. Integers only; no clock, no random
// source.
import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// Replay digests, witness actions and the public witness and certificate checks of Surface Sonata, built only on
/// ``SurfaceSonataPlay``, ``SurfaceSonataPuzzle``, ``SurfaceSonataMembrane`` and the shared `PuzzleReplay`,
/// `RingTurns` and `RefutationChecker`.
public enum SurfaceSonataReplay {
    /// The domain size of a frequency entry: 4 (frequency − 1, a line 0 … 3).
    static let frequencySize: Int = 4

    /// The domain size of a phase entry: 12 (the phase, a ring 0 … 11).
    static let phaseSize: Int = SurfaceSonataLevel.phaseCount

    /// The SHA-256 lowercase hex (64 characters, `PuzzleReplay.digest` over `FingerprintChain`) of the fingerprint of a
    /// fresh play of `level` (``SurfaceSonataPlay/fingerprint``), then the fingerprint after each action of `actions`
    /// in order (accepted or refused; the play's `apply` result is ignored), each fingerprint followed by LF.
    ///
    /// Range: any action list (refused actions included). Cost: O(n) play actions (a commit adds one judgement) plus
    /// O(n) hashing and the level fingerprint once. Deterministic: the same level and actions give the same digest in
    /// every process and on every platform; never traps.
    public static func digest(_ level: SurfaceSonataLevel, actions: [SurfaceSonataAction]) -> String {
        let start: SurfaceSonataPlay = SurfaceSonataPlay(level: level)
        return PuzzleReplay.digest(from: start, actions: actions, apply: applyIgnoringResult,
                                   fingerprint: playFingerprint)
    }

    /// The witness moves as play actions: move i (witness order, 0-based) as
    /// `turn(dial: dialID(level, control: move.control), direction: move.direction, tick: i + 1)`, then
    /// `commit(tick: n + 1)` for n moves. A move whose control names no dial of the level
    /// (``SurfaceSonataMembrane/dialID(_:control:)`` is nil; never for a solver witness) is left out, its tick unused.
    ///
    /// Range: any witness; the moves are not checked here (the play refuses a bad one, and every turn past the
    /// budget). Cost: O(moves). Deterministic; never traps.
    public static func actions(for witness: SonataWitness, in level: SurfaceSonataLevel) -> [SurfaceSonataAction] {
        var result: [SurfaceSonataAction] = []
        result.reserveCapacity(witness.moves.count + 1)
        for (index, move) in witness.moves.enumerated() {
            if let turn = action(move, in: level, tick: index + 1) { result.append(turn) }
        }
        result.append(.commit(tick: witness.moves.count + 1))
        return result
    }

    /// Whether `witness` solves `level` under the public rules, from the level's start setting: true exactly when the
    /// target is a board (``SurfaceSonataPuzzle/isBoard(_:)``); ``SurfaceSonataMembrane/physicalJudge(_:_:)`` of the
    /// target is `solved`; the move count equals the line plus ring distance sum from the start to the target
    /// (``turnCount(from:to:)``); the moves, replayed by `PuzzleReplay.replayed` through ``SurfaceSonataPuzzle`` from
    /// the start, are all listed and accepted and reach the target; and the actions of ``actions(for:in:)``, played on
    /// a fresh ``SurfaceSonataPlay``, are all accepted and end with the outcome `solved` at the target.
    ///
    /// Range: any witness; one needing more turns than the level budget, or one on a level marked
    /// `certifiedImpossible`, gives false. Cost: O(moves · patches) plus two judgements and the play's level
    /// fingerprint. Deterministic; never traps.
    public static func verify(_ level: SurfaceSonataLevel, witness: SonataWitness) -> Bool {
        let start: SonataSetting = level.startSetting
        let target: SonataSetting = witness.target
        let puzzle: SurfaceSonataPuzzle = SurfaceSonataPuzzle(level: level)
        guard puzzle.isBoard(target) else { return false }
        guard SurfaceSonataMembrane.physicalJudge(level, target) == .solved else { return false }
        guard let distance = turnCount(from: start, to: target) else { return false }
        guard witness.moves.count == distance && witness.moveCount == distance else { return false }
        guard let reached = PuzzleReplay.replayed(puzzle, moves: witness.moves, from: start),
              reached == target else { return false }
        var play: SurfaceSonataPlay = SurfaceSonataPlay(level: level)
        for next in actions(for: witness, in: level) {
            if case .failure = play.apply(next) { return false }
        }
        return play.outcome == .solved && play.setting == target
    }

    /// Re-verifies a refutation certificate of `level` from the membrane's public judgements and returns the proven
    /// number of solving settings (0 for an unsolvable level, 1 for a unique one).
    ///
    /// The domain sizes must be [4, 12] once per variable of ``SurfaceSonataMembrane/variables(_:)`` (frequency − 1,
    /// then phase), checked before anything else; every dead end must have a full prefix whose converted form
    /// (12 · e[2i] + e[2i + 1] per patch) violates its constraint by
    /// ``SurfaceSonataMembrane/violates(_:prefix:constraint:)`` (a shorter prefix and a number outside the constraints
    /// are never violated); every listed solution must be a full-length vector inside the domains whose converted
    /// form ``SurfaceSonataMembrane/setting(_:values:)`` builds and whose
    /// ``SurfaceSonataMembrane/firstViolation(_:prefix:)`` is nil; and the entries must tile the setting space
    /// (`RefutationChecker`). The solver is never called; the `certifiedImpossible` flag plays no part.
    ///
    /// Range: any certificate. Cost: O(entries · (variables + 24 · (patches + beads) + beads²)) plus the tiling
    /// check. Deterministic; never traps.
    /// - Throws: `RefutationError.size` for domain sizes that do not match the level, else the checker's refusal
    ///   (`gap`, `overlap`, `incomplete`, `notViolated`, `notSolved`, or its own `size`).
    public static func verifyCertificate(_ level: SurfaceSonataLevel,
                                         _ certificate: ProductRefutation) throws(RefutationError) -> Int {
        let sizes: [Int] = domainSizes(level)
        guard certificate.domainSizes == sizes else {
            throw .size("domain sizes \(certificate.domainSizes) differ from the level's \(sizes)")
        }
        let entryCount: Int = sizes.count
        let violates: (_ prefix: [Int], _ constraint: Int) -> Bool = { prefix, constraint in
            guard prefix.count == entryCount, let values = converted(prefix) else { return false }
            return SurfaceSonataMembrane.violates(level, prefix: values, constraint: constraint)
        }
        let solves: (_ setting: [Int]) -> Bool = { setting in
            guard setting.count == entryCount, let values = converted(setting) else { return false }
            guard SurfaceSonataMembrane.setting(level, values: values) != nil else { return false }
            return SurfaceSonataMembrane.firstViolation(level, prefix: values) == nil
        }
        return try RefutationChecker.verify(certificate, violates: violates, solves: solves)
    }

    /// The R03-F07 shape of a witness (the `LevelWitness` parts): the moves as the solution, the move count as the
    /// shortest length and the work as the explored count.
    ///
    /// Range: any witness. Cost: O(moves). Exact and deterministic.
    public static func pipelineParts(_ witness: SonataWitness) -> (solution: [DialTurn], shortest: Int, explored: Int) {
        (witness.moves, witness.moveCount, witness.work)
    }

    // MARK: - Independent parts

    /// The domain sizes of the solver's entries of `level`: [4, 12] once per variable of
    /// ``SurfaceSonataMembrane/variables(_:)`` (the turnable patches, ascending). Deterministic; cost O(patches).
    static func domainSizes(_ level: SurfaceSonataLevel) -> [Int] {
        var result: [Int] = []
        for _ in SurfaceSonataMembrane.variables(level) {
            result.append(frequencySize)
            result.append(phaseSize)
        }
        return result
    }

    /// The membrane's 48-value form of an entry vector: 12 · e[2i] + e[2i + 1] for each pair; nil for an odd length
    /// or an entry outside its domain (frequency entry 0 … 3, phase entry 0 … 11). Deterministic; cost O(entries).
    static func converted(_ entries: [Int]) -> [Int]? {
        guard entries.count % 2 == 0 else { return nil }
        var result: [Int] = []
        result.reserveCapacity(entries.count / 2)
        var index: Int = 0
        while index < entries.count {
            let frequency: Int = entries[index]
            let phase: Int = entries[index + 1]
            guard frequency >= 0, frequency < frequencySize, phase >= 0, phase < phaseSize else { return nil }
            result.append(phaseSize * frequency + phase)
            index += 2
        }
        return result
    }

    /// The fewest turns from `start` to `target`: the sum over the patches of |Δfrequency| (a line; the dial stops at
    /// 1 and 4) plus `RingTurns.distance` of the phases on the 12-step ring (0 … 6 per patch); nil when the two
    /// settings hold different patch counts. Deterministic; cost O(patches).
    static func turnCount(from start: SonataSetting, to target: SonataSetting) -> Int? {
        let count: Int = start.frequencies.count
        guard start.phases.count == count, target.frequencies.count == count,
              target.phases.count == count else { return nil }
        var total: Int = 0
        for patch in 0..<count {
            total += abs(target.frequencies[patch] - start.frequencies[patch])
            total += RingTurns.distance(from: start.phases[patch], to: target.phases[patch], count: phaseSize)
        }
        return total
    }

    /// The play action of a puzzle move at `tick`: a turn of the dial named by its id
    /// (``SurfaceSonataMembrane/dialID(_:control:)``) in the move's direction; nil when the control names no dial of
    /// the level. Deterministic; cost O(1).
    static func action(_ move: DialTurn, in level: SurfaceSonataLevel, tick: Int) -> SurfaceSonataAction? {
        guard let dial = SurfaceSonataMembrane.dialID(level, control: move.control) else { return nil }
        return .turn(dial: dial, direction: move.direction, tick: tick)
    }

    // MARK: - Digest parts

    /// Applies `action` to `play`, ignoring the result (a refused action leaves the play unchanged).
    private static func applyIgnoringResult(_ play: inout SurfaceSonataPlay, _ action: SurfaceSonataAction) {
        _ = play.apply(action)
    }

    /// The fingerprint of `play` (``SurfaceSonataPlay/fingerprint``; the last tick and the undo and redo lists
    /// excluded).
    private static func playFingerprint(_ play: SurfaceSonataPlay) -> String {
        play.fingerprint
    }
}
