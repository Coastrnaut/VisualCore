# Contract: PuzzleReplay (VisualCoreSimulation), the board rule and the Gradient Locksmith solver and replay

Every public declaration has `///` documentation giving its range, cost and determinism. Errors use typed throws.

## VisualCoreSimulation/PuzzleReplay.swift (shared, game-free)

```swift
public enum PuzzleReplay {
    /// The `FingerprintChain` digest of `fingerprint(start)` and of `fingerprint(play)` after `apply` of each action
    /// in order (actions.count + 1 fingerprints). Deterministic; O(actions · (apply + fingerprint)).
    public static func digest<Play, Action>(from start: Play, actions: [Action],
                                            apply: (inout Play, Action) -> Void,
                                            fingerprint: (Play) -> String) -> String
    /// The state `rules` reaches from `start` by `moves`, or nil at the first move that `rules.moves(in:)` does not
    /// list or `rules.apply(_:to:)` refuses; `start` for no moves. Deterministic; O(moves · (moves(in:) + apply)).
    public static func replayed<Rules: PuzzleRules>(_ rules: Rules, moves: [Rules.Move],
                                                    from start: Rules.State) -> Rules.State?
}
```

## GradientLocksmithPuzzle.swift (additive edit)

```swift
extension GradientLocksmithPuzzle {
    /// Whether `state` is a setting the player can reach: one offset per wheel, each in 0 … S − 1, and equal to
    /// `GradientLocksmithLock.prefixOffsets(level, free: state's free-wheel offsets).offsets` (fixed wheels at their
    /// start, geared wheels where their root puts them). O(W · depth).
    public func isBoard(_ state: LockOffsets) -> Bool
}
```

## GradientLocksmithSolver.swift

```swift
public enum LockSolverError: Error, Sendable, Equatable {
    case budget(Int), start(String)                    // start: "board"
    public var reasonCode: String                      // "r3-g06.solver"
}
public struct LockContrast: Sendable, Equatable {
    public let move: LockMove
    public let reason: LockReason
}
public struct LockWitness: Sendable, Equatable {
    public let target: LockOffsets
    public let turns: [LockMove]                       // free wheel by free wheel, RingTurns.plan's delta
    public var turnCount: Int { get }
    public let changedWheels: Int
    public let openingSettings: Int
    public var isUnique: Bool { get }                  // openingSettings == 1
    public let work: Int
    public let contrast: LockContrast?                 // nil: noContrast
    public let certificate: ProductRefutation?         // nil past 65,536 entries
}
public enum LockSolverResult: Sendable, Equatable {
    case solved(LockWitness), trivial(LockWitness)
    case unsolvable(work: Int, certificate: ProductRefutation?), undecided(work: Int)
}
public enum GradientLocksmithSolver {
    public static let defaultBudget = 1_000_000
    public static let maxBudget = 100_000_000
    public static let certificateLimit = 65_536
    public static func constraintCount(_ level: GradientLocksmithLevel) -> Int   // pins + (wheels − 1) · sectors
    public static func decisionDepths(_ level: GradientLocksmithLevel) -> [Int]  // per constraint number
    public static func solve(_ level: GradientLocksmithLevel, start: LockOffsets? = nil,
                             budget: Int = defaultBudget) throws(LockSolverError) -> LockSolverResult
}
// internal, for tests (@testable): every constraint checked only at the full depth (plain enumeration).
extension GradientLocksmithSolver {
    static func solve(_ level: GradientLocksmithLevel, start: LockOffsets?, budget: Int,
                      checkAtFullDepth: Bool) throws(LockSolverError) -> LockSolverResult
}
```

`trivial` is returned when the start opens: the turns are empty and the turn count is 0. A verdict past the budget is
never given, and `undecided(work:)` carries the counted nodes.

## GradientLocksmithReplay.swift

```swift
public enum GradientLocksmithReplay {
    public static func digest(_ level: GradientLocksmithLevel, actions: [GradientLocksmithAction]) -> String
    public static func actions(for witness: LockWitness) -> [GradientLocksmithAction] // ticks 1 … n, then commit
    public static func verify(_ level: GradientLocksmithLevel, witness: LockWitness) -> Bool
    public static func verifyCertificate(_ level: GradientLocksmithLevel,
                                         _ certificate: ProductRefutation) throws(RefutationError) -> Int
    public static func pipelineParts(_ witness: LockWitness)
        -> (solution: [LockMove], shortest: Int, explored: Int)
}
```

- **`digest`** is `PuzzleReplay.digest` from `GradientLocksmithPlay(level:)` with the play's `apply` (result
  ignored) and `state.fingerprint`.
- **`actions`** makes `.turn(wheel:direction:control: "wheel.<w>", tick: i + 1)` for turn i and a
  `.commit(control: "commit", tick: n + 1)`.
- **`verify`** is true exactly when all of these hold:
  - `PuzzleReplay.replayed(GradientLocksmithPuzzle(level:), moves: turns, from: level.startOffsets)` is the target;
  - the turn count equals Σ `RingTurns.distance` from the level's start to the target over the free wheels;
  - the actions, played on a fresh play, are all accepted and the commit gives `solved` (so false when the count
    exceeds the budget or the level is `certifiedImpossible`).
- **`verifyCertificate`** recomputes the free wheels and depths, and judges a dead end (prefix, c) as violated only
  when depth(c) ≤ |prefix| and `judge` of `prefixOffsets(prefix)` fails c (pin c unmet for c < P; seam place
  ((c − P) / S, (c − P) mod S) listed in `conflicts` otherwise); a solution with `GradientLocksmithPuzzle.isSolved`.
  It returns `RefutationChecker.verify`'s count, and requires domain sizes of S per free wheel.
