// GradientLocksmithReplay — feature R03-G06-02 T-R03G0602-009 and T-R03G0602-010 (agent C), tested by
// T-R03G0602-008 and T-R03G0602-010 (FR-R03G0602-004, 008 … 010, 012; SC-R03G0602-004 … 007; second-pass
// clarifications 1, 4 and 5; research D6, D7, D9, D10; contracts/gradient-locksmith-solver.md). The replay digest of a
// Gradient Locksmith play and the public checks of a solver witness and of a refutation certificate.
//
// `digest` is the shared `PuzzleReplay.digest` over a fresh `GradientLocksmithPlay`: the state fingerprint before the
// first action and after every action, accepted or refused (a refused action changes nothing, so its line repeats the
// one before it; the fingerprint excludes the last tick), chained through `FingerprintChain`.
//
// A witness is checked twice (research D7), always from the level's start offsets: its turns, replayed through the
// puzzle contract by the shared `PuzzleReplay.replayed` (no budget), must reach the target, and their count must equal
// the ring distance (the sum over the free wheels of `RingTurns.distance` from the start offset to the target offset);
// and the same turns as play actions (`actions(for:)`: turns on ticks 1 … n, then a commit on tick n + 1), played on a
// fresh play, must all be accepted and leave the status `solved` at the target. A witness needing more turns than the
// level's budget is refused by the play (`budgetExhausted`), and a level marked `certifiedImpossible` fails its commit
// (`.impossible`), so the check gives false for both.
//
// A certificate is checked from the level alone (research D6), sharing no code with the solver and never calling
// `firstViolation`. The variables are the free wheels in wheel order (recomputed here from the wheel kinds), each with
// the domain 0 … S − 1. The constraints are numbered as in the lock: pin i is i, seam place (s, p) is P + s · S + p.
// The decision depth of a constraint on seam s is the number of free wheels with an index at most s + 1. A dead end
// (prefix, c) is accepted only when depth(c) ≤ |prefix| and `GradientLocksmithLock.judge` of the prefix offsets
// (`prefixOffsets`) fails c: pin c unmet for c < P, else the seam place ((c − P) / S, (c − P) mod S) listed among the
// conflicts (a pinned place is never listed, so a dead end naming it is refused). A listed solution must be solved by
// `GradientLocksmithPuzzle.isSolved`. The tiling is confirmed by the shared `RefutationChecker`. Integers only; no
// clock, no random source.
import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// Replay digests, witness actions and the public witness and certificate checks of Gradient Locksmith, built only on
/// ``GradientLocksmithPlay``, ``GradientLocksmithPuzzle``, ``GradientLocksmithLock`` and the shared `PuzzleReplay`,
/// `RingTurns` and `RefutationChecker`.
public enum GradientLocksmithReplay {
    /// The SHA-256 lowercase hex (64 characters, `PuzzleReplay.digest` over `FingerprintChain`) of the state
    /// fingerprint of a fresh play of `level`, then the fingerprint after each action of `actions` in order
    /// (accepted or refused), each fingerprint followed by LF. Any action list is allowed. Deterministic: the same
    /// level and actions give the same digest in every process and on every platform. Cost O(n) play actions (a
    /// commit adds its judgement) plus O(n) hashing.
    public static func digest(_ level: GradientLocksmithLevel, actions: [GradientLocksmithAction]) -> String {
        let start: GradientLocksmithPlay = GradientLocksmithPlay(level: level)
        return PuzzleReplay.digest(from: start, actions: actions, apply: applyIgnoringResult,
                                   fingerprint: stateFingerprint)
    }

    /// The witness turns as play actions: turn i (witness order, 0-based) as
    /// `turn(wheel:direction:control: "wheel.<w>", tick: i + 1)`, then `commit(control: "commit", tick: n + 1)`; so
    /// n + 1 actions on ticks 1, 2, …. The turns are not checked here; the play refuses a bad one (and every turn past
    /// the budget). Deterministic; cost O(turns).
    public static func actions(for witness: LockWitness) -> [GradientLocksmithAction] {
        var result: [GradientLocksmithAction] = []
        result.reserveCapacity(witness.turns.count + 1)
        var tick: Int = 1
        for move in witness.turns {
            result.append(.turn(wheel: move.wheel, direction: move.direction,
                                control: GradientLocksmithAction.controlID(wheel: move.wheel), tick: tick))
            tick += 1
        }
        result.append(.commit(control: "commit", tick: tick))
        return result
    }

    /// Whether `witness` solves `level` under the public rules, from the level's start offsets: true exactly when the
    /// target holds one offset per wheel; the turn count equals the ring distance (Σ over the free wheels of
    /// `RingTurns.distance` from the start offset to the target offset, ring size S) and equals `turnCount`; the turns,
    /// replayed by `PuzzleReplay.replayed` through ``GradientLocksmithPuzzle`` from the start, are all listed and
    /// accepted and reach the target; and the actions of ``actions(for:)``, played on a fresh
    /// ``GradientLocksmithPlay``, are all accepted and leave the status solved at the target. A witness needing more
    /// turns than the budget, or a level marked `certifiedImpossible`, gives false. Deterministic; cost
    /// O(turns · W · depth) plus one judgement.
    public static func verify(_ level: GradientLocksmithLevel, witness: LockWitness) -> Bool {
        let start: LockOffsets = level.startOffsets
        let target: LockOffsets = witness.target
        guard target.wheels.count == start.wheels.count else { return false }
        var distance: Int = 0
        for wheel in freeWheels(level) {
            distance += RingTurns.distance(from: start.wheels[wheel], to: target.wheels[wheel], count: level.sectors)
        }
        guard witness.turns.count == distance && witness.turnCount == distance else { return false }
        let puzzle: GradientLocksmithPuzzle = GradientLocksmithPuzzle(level: level)
        guard let reached = PuzzleReplay.replayed(puzzle, moves: witness.turns, from: start),
              reached == target else { return false }
        var play: GradientLocksmithPlay = GradientLocksmithPlay(level: level)
        for action in actions(for: witness) {
            if case .failure = play.apply(action) { return false }
        }
        return play.state.status == .solved && play.state.offsets == target
    }

    /// Re-verifies a refutation certificate of `level` from the level alone (research D6) and returns the proven
    /// number of opening settings (0 for an unsolvable level, 1 for a unique one). The domain sizes must be S per free
    /// wheel (wheel order); every dead end must name a constraint (pins 0 … P − 1, then seam places P + s · S + p)
    /// whose decision depth (the free wheels with an index at most s + 1) its prefix reaches and which the judgement
    /// (``GradientLocksmithLock/judge(_:offsets:)``) of the prefix offsets
    /// (``GradientLocksmithLock/prefixOffsets(_:free:)``) fails: the pin unmet, or the seam place listed among the
    /// conflicts; every listed solution must be solved by ``GradientLocksmithPuzzle/isSolved(_:)``; and the entries
    /// must tile the setting space (`RefutationChecker`). A constraint number outside 0 ..< P + (W − 1) · S, a pinned
    /// seam place's number and a prefix longer than the free wheels are judged not violated.
    ///
    /// Cost: O(entries · (pins + W · S + F · W · depth)) plus the tiling check. Deterministic.
    /// - Throws: `RefutationError.size` for domain sizes that do not match the level, else the checker's refusal
    ///   (`gap`, `overlap`, `incomplete`, `notViolated`, `notSolved`, or its own `size`).
    public static func verifyCertificate(_ level: GradientLocksmithLevel,
                                         _ certificate: ProductRefutation) throws(RefutationError) -> Int {
        let free: [Int] = freeWheels(level)
        let sizes: [Int] = Array(repeating: level.sectors, count: free.count)
        guard certificate.domainSizes == sizes else {
            throw .size("domain sizes \(certificate.domainSizes) differ from the level's \(sizes)")
        }
        let depths: [Int] = decisionDepths(level)
        let pinCount: Int = level.pins.count
        let sectors: Int = level.sectors
        let variables: Int = free.count
        let puzzle: GradientLocksmithPuzzle = GradientLocksmithPuzzle(level: level)
        let violates: (_ prefix: [Int], _ constraint: Int) -> Bool = { prefix, constraint in
            guard constraint >= 0 && constraint < depths.count else { return false }
            guard depths[constraint] <= prefix.count && prefix.count <= variables else { return false }
            let offsets: LockOffsets = GradientLocksmithLock.prefixOffsets(level, free: prefix).offsets
            let judgement: LockJudgement = GradientLocksmithLock.judge(level, offsets: offsets)
            if constraint < pinCount { return !judgement.pins[constraint].holds }
            let place: Int = constraint - pinCount
            return judgement.conflicts.contains(.conflict(seam: place / sectors, spoke: place % sectors))
        }
        let solves: (_ setting: [Int]) -> Bool = { setting in
            guard setting.count == variables else { return false }
            return puzzle.isSolved(GradientLocksmithLock.prefixOffsets(level, free: setting).offsets)
        }
        return try RefutationChecker.verify(certificate, violates: violates, solves: solves)
    }

    /// The R03-F07 shape of a witness: the turns as the solution, the turn count as the shortest length and the work
    /// as the explored count. Exact; cost O(turns).
    public static func pipelineParts(_ witness: LockWitness)
        -> (solution: [LockMove], shortest: Int, explored: Int) {
        (witness.turns, witness.turnCount, witness.work)
    }

    // MARK: - Independent variable, constraint and depth computation (research D6)

    /// The free wheels of `level` in wheel order, recomputed from the wheel kinds: variable i is wheel
    /// `freeWheels(level)[i]`. Deterministic; cost O(W).
    static func freeWheels(_ level: GradientLocksmithLevel) -> [Int] {
        var result: [Int] = []
        for index in 0..<level.wheels.count where level.wheels[index].kind == .free { result.append(index) }
        return result
    }

    /// The number of constraints of `level`: pins + (W − 1) · S seam places. Deterministic; cost O(1).
    static func constraintCount(_ level: GradientLocksmithLevel) -> Int {
        level.pins.count + (level.wheels.count - 1) * level.sectors
    }

    /// Per constraint (pins in pin order, then seam places seam-major, then spoke), its decision depth: the number of
    /// free wheels with an index at most s + 1 for a constraint on seam s (0 when there are none). Deterministic; cost
    /// O(W² + pins + W · S).
    static func decisionDepths(_ level: GradientLocksmithLevel) -> [Int] {
        let free: [Int] = freeWheels(level)
        let seams: Int = level.wheels.count - 1
        var bySeam: [Int] = []
        for seam in 0..<seams {
            var count: Int = 0
            for wheel in free where wheel <= seam + 1 { count += 1 }
            bySeam.append(count)
        }
        var result: [Int] = []
        result.reserveCapacity(constraintCount(level))
        for pin in level.pins {
            result.append(pin.seam >= 0 && pin.seam < seams ? bySeam[pin.seam] : 0)
        }
        for seam in 0..<seams {
            for _ in 0..<level.sectors { result.append(bySeam[seam]) }
        }
        return result
    }

    // MARK: - Digest parts

    /// Applies `action` to `play`, ignoring the result (a refused action leaves the play unchanged).
    private static func applyIgnoringResult(_ play: inout GradientLocksmithPlay, _ action: GradientLocksmithAction) {
        _ = play.apply(action)
    }

    /// The fingerprint of `play`'s state (``GradientLocksmithState/fingerprint``; the last tick excluded).
    private static func stateFingerprint(_ play: GradientLocksmithPlay) -> String {
        play.state.fingerprint
    }
}
