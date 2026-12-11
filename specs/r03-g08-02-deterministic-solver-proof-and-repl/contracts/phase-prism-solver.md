# Contract: board rule, Phase Prism solver and replay

Every public declaration has `///` documentation giving its range, cost and determinism. Errors use typed throws.

## PhasePrismPuzzle.swift (additive edit)

```swift
extension PhasePrismPuzzle {
    /// Whether `state` is a setting the player can hold: one phase per chamber and one harmonic per packet; fixed
    /// chambers at their level phase; adjustable phases in 0 … 3; every harmonic in its packet's allowed list.
    /// O(chambers + packets · |allowed|). Deterministic.
    public func isBoard(_ state: PrismSetting) -> Bool
}
```

## PhasePrismSolver.swift

```swift
public enum PrismSolverError: ReasonCodedError, Sendable, Equatable {
    case budget(Int), start(String)                    // start: "board"
    public var reasonCode: String                      // "r3-g08.solver"
}
public struct PrismContrast: Sendable, Equatable {
    public let move: PrismMove
    public let reason: PrismJudgement                  // beadDim or trapLit
    public init(move: PrismMove, reason: PrismJudgement)
}
public struct PrismWitness: Sendable, Equatable {
    public let target: PrismSetting
    public let moves: [PrismMove]                      // variables order, RingTurns.plan per variable (+1 on a tie)
    public var moveCount: Int { get }                  // moves.count
    public let changedVariables: Int
    public let solutionCount: Int
    public var isUnique: Bool { get }                  // solutionCount == 1
    public let work: Int
    public let contrast: PrismContrast?                // nil: noContrast
    public let certificate: ProductRefutation?         // nil past 65,536 entries
    public let contradictsFlag: Bool                   // solved/trivial on a certifiedImpossible level
    public init(target: PrismSetting, moves: [PrismMove], changedVariables: Int, solutionCount: Int, work: Int,
                contrast: PrismContrast?, certificate: ProductRefutation?, contradictsFlag: Bool)
}
public enum PrismSolverResult: Sendable, Equatable {
    case solved(PrismWitness), trivial(PrismWitness)
    case unsolvable(work: Int, certificate: ProductRefutation?), undecided(work: Int)
}
public enum PhasePrismSolver {
    public static let defaultBudget = 4_000_000
    public static let maxBudget = 100_000_000
    public static let certificateLimit = 65_536
    public static func solve(_ level: PhasePrismLevel, start: PrismSetting? = nil,
                             budget: Int = defaultBudget) throws(PrismSolverError) -> PrismSolverResult
}
// internal, for tests (@testable): every packet judged only at the full depth (plain enumeration).
extension PhasePrismSolver {
    static func solve(_ level: PhasePrismLevel, start: PrismSetting?, budget: Int,
                      checkAtFullDepth: Bool) throws(PrismSolverError) -> PrismSolverResult
}
```

`trivial` is returned when the start solves: the moves are empty. A verdict past the budget is never given;
`undecided(work:)` carries the counted nodes. The search's `violated` is `PhasePrismCrystal.firstViolation(level,
prefix:)` (with `checkAtFullDepth`, nil for every prefix shorter than the variable count); costs are
`RingTurns.distance` per domain index; solutions go to `CheapestSolution.record`; the contrast is
`PuzzleContrast.first` with `physicalJudge`.

## PhasePrismReplay.swift

```swift
public enum PhasePrismReplay {
    public static func digest(_ level: PhasePrismLevel, actions: [PhasePrismAction]) -> String
    public static func actions(for witness: PrismWitness) -> [PhasePrismAction]   // ticks 1 … n, then commit n + 1
    public static func verify(_ level: PhasePrismLevel, witness: PrismWitness) -> Bool
    public static func verifyCertificate(_ level: PhasePrismLevel,
                                         _ certificate: ProductRefutation) throws(RefutationError) -> Int
    public static func pipelineParts(_ witness: PrismWitness)
        -> (solution: [PrismMove], shortest: Int, explored: Int)
}
```

- **`digest`** is `PuzzleReplay.digest` from `PhasePrismPlay(level:)` with the play's `apply` (result ignored) and
  `state.fingerprint`.
- **`actions`** makes `.phase(chamber:direction:tick: i + 1)` or `.harmonic(packet:direction:tick: i + 1)` for move
  i and `.commit(tick: n + 1)`.
- **`verify`** is true exactly when `PuzzleReplay.replayed(PhasePrismPuzzle(level:), moves:, from:
  level.startSetting)` is the target, `physicalJudge(target)` is `solved`, the move count equals
  `dialSteps(level, from: start, to: target)`, and the actions on a fresh play are all accepted with a commit ending
  `solved` (false past the budget or on a `certifiedImpossible` level).
- **`verifyCertificate`** requires domain sizes `domain(level, v).count` per variable, judges a dead end (prefix, c)
  with `PhasePrismCrystal.violates(level, prefix:, constraint: c)`, a solution as a full-length vector whose
  `firstViolation` is nil, and returns `RefutationChecker.verify`'s count.

## Convergence amendment (2026-12-10)

- `PrismContrast` and `PrismWitness` have public memberwise initializers, as Bessel Fountain's witness types do. The
  solver alone builds real witnesses; the initializers let the replay tests and the later curriculum compiler
  (R03-G08-03) build hand-made and tampered witnesses to prove that `verify` refuses them (T-R03G0802-016).
- `verify` also refuses a target without one entry per chamber and per packet, and `verifyCertificate` also refuses
  a listed solution that `setting(_:values:)` cannot build; both only narrow what is accepted.
