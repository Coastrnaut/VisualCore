// PhasePrismReplay — feature R03-G08-02 T-R03G0802-006 and T-R03G0802-007 (agent B), tested by T-R03G0802-005 and
// T-R03G0802-007 (User Stories 3, 4 and 5; FR-R03G0802-009, 010, 012; research P6, P7, P9;
// contracts/phase-prism-solver.md). The replay digest of a Phase Prism play and the public checks of a solver witness
// and of a refutation certificate.
//
// `digest` is the shared `PuzzleReplay.digest` over a fresh `PhasePrismPlay`: the state fingerprint before the first
// action and after every action, accepted or refused (a refused action changes nothing, so its line repeats the one
// before it; the fingerprint excludes the last tick), chained through `FingerprintChain`.
//
// A witness is checked twice (research P7), always from the level's start setting: its moves, replayed through the
// puzzle contract by the shared `PuzzleReplay.replayed` (no budget), must reach the target, the target must solve by
// the light alone (`PhasePrismCrystal.physicalJudge`), and the move count must equal the fewest dial steps from the
// start to the target (`PhasePrismCrystal.dialSteps`; nil when either setting is not a board); and the same moves as
// play actions (`actions(for:)`: moves on ticks 1 … n, then a commit on tick n + 1), played on a fresh play, must all
// be accepted and end `solved` at the target. A witness needing more moves than the level's budget is refused by the
// play (`budgetExhausted`), and a level marked `certifiedImpossible` ends its commit `impossible`, so the check gives
// false for both.
//
// A certificate is checked from the level's public judgements alone (research P6), never through the solver. The
// variables are `PhasePrismCrystal.variables` (adjustable harmonics in packet order, then adjustable chambers by
// layer, then lane), each with the domain `PhasePrismCrystal.domain`. A dead end (prefix, c) is accepted only for a
// prefix no longer than the variables for which `PhasePrismCrystal.violates(level, prefix:, constraint: c)` holds:
// packet c is judged by the prefix (its harmonic and every adjustable chamber of its light cone assigned) and fails,
// which holds for every completion. A listed solution must be a full-length vector of in-domain indices whose
// `firstViolation` is nil (every packet judged, none failing: the physical judgement is solved). The tiling is
// confirmed by the shared `RefutationChecker`. Integers only; no clock, no random source.
import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// Replay digests, witness actions and the public witness and certificate checks of Phase Prism, built only on
/// ``PhasePrismPlay``, ``PhasePrismPuzzle``, ``PhasePrismCrystal`` and the shared `PuzzleReplay` and
/// `RefutationChecker`.
public enum PhasePrismReplay {
    /// The SHA-256 lowercase hex (64 characters, `PuzzleReplay.digest` over `FingerprintChain`) of the state
    /// fingerprint of a fresh play of `level`, then the fingerprint after each action of `actions` in order
    /// (accepted or refused), each fingerprint followed by LF.
    ///
    /// Range: any action list (refused actions included). Cost: O(n) play actions (a commit adds one judgement) plus
    /// O(n) hashing. Deterministic: the same level and actions give the same digest in every process and on every
    /// platform.
    public static func digest(_ level: PhasePrismLevel, actions: [PhasePrismAction]) -> String {
        let start: PhasePrismPlay = PhasePrismPlay(level: level)
        return PuzzleReplay.digest(from: start, actions: actions, apply: applyIgnoringResult,
                                   fingerprint: stateFingerprint)
    }

    /// The witness moves as play actions: move i (witness order, 0-based) as
    /// `phase(chamber:direction:tick: i + 1)` for a chamber dial or `harmonic(packet:direction:tick: i + 1)` for a
    /// harmonic dial, then `commit(tick: n + 1)`; so n + 1 actions on ticks 1, 2, ….
    ///
    /// Range: any witness; the moves are not checked here (the play refuses a bad one, and every move past the
    /// budget). Cost: O(moves). Deterministic.
    public static func actions(for witness: PrismWitness) -> [PhasePrismAction] {
        var result: [PhasePrismAction] = []
        result.reserveCapacity(witness.moves.count + 1)
        var tick: Int = 1
        for move in witness.moves {
            result.append(action(move, tick: tick))
            tick += 1
        }
        result.append(.commit(tick: tick))
        return result
    }

    /// Whether `witness` solves `level` under the public rules, from the level's start setting: true exactly when
    /// the target holds one phase per chamber and one harmonic per packet; ``PhasePrismCrystal/physicalJudge(_:_:)``
    /// of the target is `solved`; the move count equals ``PhasePrismCrystal/dialSteps(_:from:to:)`` from the start
    /// to the target (nil, when either is not a board, gives false) and equals `moveCount`; the moves, replayed by
    /// `PuzzleReplay.replayed` through ``PhasePrismPuzzle`` from the start, are all listed and accepted and reach the
    /// target; and the actions of ``actions(for:)``, played on a fresh ``PhasePrismPlay``, are all accepted and end
    /// with the outcome `solved` at the target.
    ///
    /// Range: any witness; one needing more moves than the level budget, or one on a level marked
    /// `certifiedImpossible`, gives false. Cost: O(moves · (variables + chambers + packets)) plus two judgements and
    /// the play's level fingerprint. Deterministic.
    public static func verify(_ level: PhasePrismLevel, witness: PrismWitness) -> Bool {
        let start: PrismSetting = level.startSetting
        let target: PrismSetting = witness.target
        guard target.phases.count == level.chambers.count,
              target.harmonics.count == level.packets.count else { return false }
        guard PhasePrismCrystal.physicalJudge(level, target) == .solved else { return false }
        guard let distance = PhasePrismCrystal.dialSteps(level, from: start, to: target) else { return false }
        guard witness.moves.count == distance && witness.moveCount == distance else { return false }
        let puzzle: PhasePrismPuzzle = PhasePrismPuzzle(level: level)
        guard let reached = PuzzleReplay.replayed(puzzle, moves: witness.moves, from: start),
              reached == target else { return false }
        var play: PhasePrismPlay = PhasePrismPlay(level: level)
        for next in actions(for: witness) {
            if case .failure = play.apply(next) { return false }
        }
        return play.state.outcome == .solved && play.state.setting == target
    }

    /// Re-verifies a refutation certificate of `level` from the level's public judgements (research P6) and returns
    /// the proven number of solving settings (0 for an unsolvable level, 1 for a unique one).
    ///
    /// The domain sizes must be `PhasePrismCrystal.domain(level, v).count` per variable of
    /// ``PhasePrismCrystal/variables(_:)``; every dead end must have a prefix no longer than the variables for which
    /// ``PhasePrismCrystal/violates(_:prefix:constraint:)`` holds (packet `constraint` judged by the prefix and
    /// failing; a number outside the packets is never violated); every listed solution must be a full-length vector
    /// of in-domain indices whose ``PhasePrismCrystal/firstViolation(_:prefix:)`` is nil; and the entries must tile
    /// the setting space (`RefutationChecker`). The solver is never called.
    ///
    /// Range: any certificate. Cost: O(entries · (variables + chambers + packets · readout)) plus the tiling check.
    /// Deterministic.
    /// - Throws: `RefutationError.size` for domain sizes that do not match the level, else the checker's refusal
    ///   (`gap`, `overlap`, `incomplete`, `notViolated`, `notSolved`, or its own `size`).
    public static func verifyCertificate(_ level: PhasePrismLevel,
                                         _ certificate: ProductRefutation) throws(RefutationError) -> Int {
        let sizes: [Int] = domainSizes(level)
        guard certificate.domainSizes == sizes else {
            throw .size("domain sizes \(certificate.domainSizes) differ from the level's \(sizes)")
        }
        let variables: Int = sizes.count
        let violates: (_ prefix: [Int], _ constraint: Int) -> Bool = { prefix, constraint in
            guard prefix.count <= variables else { return false }
            return PhasePrismCrystal.violates(level, prefix: prefix, constraint: constraint)
        }
        let solves: (_ setting: [Int]) -> Bool = { setting in
            guard setting.count == variables else { return false }
            guard PhasePrismCrystal.setting(level, values: setting) != nil else { return false }
            return PhasePrismCrystal.firstViolation(level, prefix: setting) == nil
        }
        return try RefutationChecker.verify(certificate, violates: violates, solves: solves)
    }

    /// The R03-F07 shape of a witness: the moves as the solution, the move count as the shortest length and the work
    /// as the explored count.
    ///
    /// Range: any witness. Cost: O(moves). Exact and deterministic.
    public static func pipelineParts(_ witness: PrismWitness)
        -> (solution: [PrismMove], shortest: Int, explored: Int) {
        (witness.moves, witness.moveCount, witness.work)
    }

    // MARK: - Independent variables (research P6)

    /// The domain size of every variable of ``PhasePrismCrystal/variables(_:)`` in order: |allowed| for an adjustable
    /// packet, 4 for an adjustable chamber. Deterministic; cost O(variables · |allowed|).
    static func domainSizes(_ level: PhasePrismLevel) -> [Int] {
        var result: [Int] = []
        for variable in PhasePrismCrystal.variables(level) {
            result.append(PhasePrismCrystal.domain(level, variable).count)
        }
        return result
    }

    /// The play action of a puzzle move at `tick`: a phase step for a chamber dial, a harmonic step for a packet.
    static func action(_ move: PrismMove, tick: Int) -> PhasePrismAction {
        switch move.variable {
        case let .chamber(chamber): return .phase(chamber: chamber, direction: move.direction, tick: tick)
        case let .harmonic(packet): return .harmonic(packet: packet, direction: move.direction, tick: tick)
        }
    }

    // MARK: - Digest parts

    /// Applies `action` to `play`, ignoring the result (a refused action leaves the play unchanged).
    private static func applyIgnoringResult(_ play: inout PhasePrismPlay, _ action: PhasePrismAction) {
        _ = play.apply(action)
    }

    /// The fingerprint of `play`'s state (``PrismPlayState/fingerprint``; the last tick excluded).
    private static func stateFingerprint(_ play: PhasePrismPlay) -> String {
        play.state.fingerprint
    }
}
