// BesselFountainReplay — feature R03-G07-02 T-R03G0702-010 and T-R03G0702-011 (agent C), tested by T-R03G0702-009
// and T-R03G0702-011 (User Stories 3, 4 and 5; FR-R03G0702-010; research D6, D7, D9;
// contracts/bessel-fountain-solver.md). The replay digest of a Bessel Fountain play and the public checks of a solver
// witness and of a refutation certificate.
//
// `digest` is the shared `PuzzleReplay.digest` over a fresh `BesselFountainPlay`: the state fingerprint before the
// first action and after every action, accepted or refused (a refused action changes nothing, so its line repeats the
// one before it; the fingerprint excludes the last tick), chained through `FingerprintChain`.
//
// A witness is checked twice (research D7), always from the level's start setting: its steps, replayed through the
// puzzle contract by the shared `PuzzleReplay.replayed` (no budget), must reach the target, and their count must equal
// the step count of the level (`BesselFountainSolver.stepCount`: Σ over the adjustable slots of the mode-ring distance
// on the allowed list plus |Δlevel|; nil when either setting is not a board); and the same steps as play actions
// (`actions(for:)`: steps on ticks 1 … n, then a commit on tick n + 1), played on a fresh play, must all be accepted
// and leave the status `solved` at the target. A witness needing more steps than the level's budget is refused by the
// play (`budgetExhausted`), and a level marked `certifiedImpossible` fails its commit (`.impossible`), so the check
// gives false for both.
//
// A certificate is checked from the level's public judgements alone (research D6), never through the solver. The
// variables are the adjustable slots in slot order, each with the domain `BesselFountainBasin.domain(level, slot:)`
// (mode-major, then level −L … L). A dead end (prefix, c) is accepted only for a prefix no longer than the variables
// whose partial setting (`BesselFountainBasin.assigned`) violates constraint c for every completion
// (`BesselFountainBasin.violates`: crown i → i, lid l → crowns + l, the pump → crowns + lids; any other number is never
// violated). A listed solution must be a full-length setting with no violation at all (`firstViolation` nil): every
// crown passed, no lid touched and Σ |level| within the pump. The tiling is confirmed by the shared
// `RefutationChecker`. Integers only; no clock, no random source.
import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// Replay digests, witness actions and the public witness and certificate checks of Bessel Fountain, built only on
/// ``BesselFountainPlay``, ``BesselFountainPuzzle``, ``BesselFountainBasin``, the solver's public step count and the
/// shared `PuzzleReplay` and `RefutationChecker`.
public enum BesselFountainReplay {
    /// The SHA-256 lowercase hex (64 characters, `PuzzleReplay.digest` over `FingerprintChain`) of the state
    /// fingerprint of a fresh play of `level`, then the fingerprint after each action of `actions` in order
    /// (accepted or refused), each fingerprint followed by LF.
    ///
    /// Range: any action list (refused actions included). Cost: O(n) play actions (a commit adds one judgement) plus
    /// O(n) hashing. Deterministic: the same level and actions give the same digest in every process and on every
    /// platform.
    public static func digest(_ level: BesselFountainLevel, actions: [BesselFountainAction]) -> String {
        let start: BesselFountainPlay = BesselFountainPlay(level: level)
        return PuzzleReplay.digest(from: start, actions: actions, apply: applyIgnoringResult,
                                   fingerprint: stateFingerprint)
    }

    /// The witness steps as play actions: step i (witness order, 0-based) as
    /// `step(slot:dial:direction:control: controlID(slot:dial:), tick: i + 1)`, then
    /// `commit(control: "commit", tick: n + 1)`; so n + 1 actions on ticks 1, 2, ….
    ///
    /// Range: any witness; the steps are not checked here (the play refuses a bad one, and every step past the
    /// budget). Cost: O(steps). Deterministic.
    public static func actions(for witness: FountainWitness) -> [BesselFountainAction] {
        var result: [BesselFountainAction] = []
        result.reserveCapacity(witness.steps.count + 1)
        var tick: Int = 1
        for move in witness.steps {
            result.append(.step(slot: move.slot, dial: move.dial, direction: move.direction,
                                control: BesselFountainAction.controlID(slot: move.slot, dial: move.dial),
                                tick: tick))
            tick += 1
        }
        result.append(.commit(control: "commit", tick: tick))
        return result
    }

    /// Whether `witness` raises the fountain of `level` under the public rules, from the level's start setting: true
    /// exactly when the target holds one term per slot; the step count equals
    /// ``BesselFountainSolver/stepCount(_:from:to:)`` from the start to the target (nil, when the target is not a
    /// board, gives false) and equals `stepCount`; the steps, replayed by `PuzzleReplay.replayed` through
    /// ``BesselFountainPuzzle`` from the start, are all listed and accepted and reach the target; and the actions of
    /// ``actions(for:)``, played on a fresh ``BesselFountainPlay``, are all accepted and leave the status solved at
    /// the target.
    ///
    /// Range: any witness; one needing more steps than the budget, or one on a level marked `certifiedImpossible`,
    /// gives false. Cost: O(steps · (slots + moves)) plus one judgement and the play's level fingerprint.
    /// Deterministic.
    public static func verify(_ level: BesselFountainLevel, witness: FountainWitness) -> Bool {
        let start: FountainSetting = level.startSetting
        let target: FountainSetting = witness.target
        guard target.slots.count == start.slots.count else { return false }
        guard let distance = BesselFountainSolver.stepCount(level, from: start, to: target) else { return false }
        guard witness.steps.count == distance && witness.stepCount == distance else { return false }
        let puzzle: BesselFountainPuzzle = BesselFountainPuzzle(level: level)
        guard let reached = PuzzleReplay.replayed(puzzle, moves: witness.steps, from: start),
              reached == target else { return false }
        var play: BesselFountainPlay = BesselFountainPlay(level: level)
        for action in actions(for: witness) {
            if case .failure = play.apply(action) { return false }
        }
        return play.state.status == .solved && play.state.setting == target
    }

    /// Re-verifies a refutation certificate of `level` from the level's public judgements (research D6) and returns
    /// the proven number of raising settings within the pump (0 for an unsolvable level, 1 for a unique one).
    ///
    /// The domain sizes must be `BesselFountainBasin.domain(level, slot:).count` per adjustable slot (slot order);
    /// every dead end must have a prefix no longer than the adjustable slots whose partial setting
    /// (``BesselFountainBasin/assigned(_:prefix:)``) violates its constraint for every completion
    /// (``BesselFountainBasin/violates(_:assigned:constraint:)``; a number outside the crowns, lids and pump is never
    /// violated); every listed solution must be a full-length setting with no violation
    /// (``BesselFountainBasin/firstViolation(_:assigned:)`` nil: every crown passed, no lid touched, the pump kept);
    /// and the entries must tile the setting space (`RefutationChecker`). The solver is never called.
    ///
    /// Range: any certificate. Cost: O(entries · slots · |modes| · R) plus the tiling check. Deterministic.
    /// - Throws: `RefutationError.size` for domain sizes that do not match the level, else the checker's refusal
    ///   (`gap`, `overlap`, `incomplete`, `notViolated`, `notSolved`, or its own `size`).
    public static func verifyCertificate(_ level: BesselFountainLevel,
                                         _ certificate: ProductRefutation) throws(RefutationError) -> Int {
        let sizes: [Int] = domainSizes(level)
        guard certificate.domainSizes == sizes else {
            throw .size("domain sizes \(certificate.domainSizes) differ from the level's \(sizes)")
        }
        let variables: Int = sizes.count
        let violates: (_ prefix: [Int], _ constraint: Int) -> Bool = { prefix, constraint in
            guard prefix.count <= variables else { return false }
            let partial: [DrumTerm?] = BesselFountainBasin.assigned(level, prefix: prefix)
            return BesselFountainBasin.violates(level, assigned: partial, constraint: constraint)
        }
        let solves: (_ setting: [Int]) -> Bool = { setting in
            guard setting.count == variables else { return false }
            let full: [DrumTerm?] = BesselFountainBasin.assigned(level, prefix: setting)
            for term in full where term == nil { return false }
            return BesselFountainBasin.firstViolation(level, assigned: full) == nil
        }
        return try RefutationChecker.verify(certificate, violates: violates, solves: solves)
    }

    /// The R03-F07 shape of a witness: the steps as the solution, the step count as the shortest length and the work
    /// as the explored count.
    ///
    /// Range: any witness. Cost: O(steps). Exact and deterministic.
    public static func pipelineParts(_ witness: FountainWitness)
        -> (solution: [FountainMove], shortest: Int, explored: Int) {
        (witness.steps, witness.stepCount, witness.work)
    }

    // MARK: - Independent variables (research D6)

    /// The domain size of every adjustable slot in slot order: `BesselFountainBasin.domain(level, slot:).count`
    /// (|modes| · (2L + 1)). Deterministic; cost O(slots · |modes| · L).
    static func domainSizes(_ level: BesselFountainLevel) -> [Int] {
        var result: [Int] = []
        for slot in level.adjustableSlots { result.append(BesselFountainBasin.domain(level, slot: slot).count) }
        return result
    }

    // MARK: - Digest parts

    /// Applies `action` to `play`, ignoring the result (a refused action leaves the play unchanged).
    private static func applyIgnoringResult(_ play: inout BesselFountainPlay, _ action: BesselFountainAction) {
        _ = play.apply(action)
    }

    /// The fingerprint of `play`'s state (``BesselFountainState/fingerprint``; the last tick excluded).
    private static func stateFingerprint(_ play: BesselFountainPlay) -> String {
        play.state.fingerprint
    }
}
