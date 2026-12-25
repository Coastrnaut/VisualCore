# Contract: line overloads, board rule, Standing Wave Garden solver and replay

Every public declaration has `///` documentation giving its range, cost and determinism. Errors use typed throws.

## RingTurns.swift (VisualCoreMath, additive)

```swift
extension RingTurns {
    /// Row v has sizes[v] entries; entry i is distance(from: start[v], to: i, count: sizes[v]) when wraps[v], else
    /// |i − start[v]|. Nil when the three lists differ in length, a size is below 1 or start[v] lies outside
    /// 0 ..< sizes[v]. With every wraps[v] true it equals costRows(from:sizes:). O(n + Σ sizes). Deterministic.
    public static func costRows(from start: [Int], sizes: [Int], wraps: [Bool]) -> [[Int]]?
    /// Index by index: when wraps[v], plan(from: start[v], to: target[v], count: sizes[v]).delta repeated its count;
    /// else +1 (target above start) or −1 (below) repeated |target[v] − start[v]| times, never past 0 or sizes[v] − 1.
    /// An empty list when start equals target. Nil on unequal lengths, a size below 1 or an index outside its range.
    /// With every wraps[v] true it equals steps(from:to:sizes:). O(n + Σ steps). Deterministic.
    public static func steps(from start: [Int], to target: [Int], sizes: [Int],
                             wraps: [Bool]) -> [(index: Int, delta: Int)]?
}
```

Baseline lines are added to `docs/api/visualcore-public-api.txt` by `scripts/check_public_api.py --update`.

## StandingWaveGardenPuzzle.swift (additive edit)

```swift
extension StandingWaveGardenPuzzle {
    /// Whether `state` is a setting the player can hold: exactly where
    /// StandingWaveGardenField.dialSteps(level, from: level.startSetting, to: state) is defined (one position per
    /// wall and one mode per bed, each in its allowed list, fixed dials at their level value). O(walls + beds ·
    /// |allowed|). Deterministic.
    public func isBoard(_ state: GardenSetting) -> Bool
}
```

## StandingWaveGardenSolver.swift

```swift
public enum GardenSolverError: ReasonCodedError, Sendable, Equatable {
    case budget(Int), start(String)                    // start: "board"
    public var reasonCode: String                      // "r3-g10.solver"
}
public struct GardenContrast: Sendable, Equatable {
    public let move: StandingWaveGardenPuzzle.Move
    public let reason: GardenJudgement                 // seedOutsideSocket or thornSnagged
    public init(move: StandingWaveGardenPuzzle.Move, reason: GardenJudgement)
}
public struct GardenWitness: Sendable, Equatable {
    public let target: GardenSetting
    public let moves: [StandingWaveGardenPuzzle.Move]  // variables order; modes by ring plan (+1 on a tie), walls line
    public var moveCount: Int { get }                  // moves.count
    public let changedVariables: Int
    public let solutionCount: Int
    public var isUnique: Bool { get }                  // solutionCount == 1
    public let work: Int
    public let contrast: GardenContrast?               // nil: no contrast
    public let certificate: ProductRefutation?         // nil past 65,536 entries
    public let contradictsFlag: Bool                   // solved/trivial on a certifiedImpossible level
    public init(target: GardenSetting, moves: [StandingWaveGardenPuzzle.Move], changedVariables: Int,
                solutionCount: Int, work: Int, contrast: GardenContrast?, certificate: ProductRefutation?,
                contradictsFlag: Bool)
}
public enum GardenSolverResult: Sendable, Equatable {
    case solved(GardenWitness), trivial(GardenWitness)
    case unsolvable(work: Int, certificate: ProductRefutation?), undecided(work: Int)
}
public enum StandingWaveGardenSolver {
    public static let defaultBudget = 4_000_000
    public static let maxBudget = 100_000_000
    public static let certificateLimit = 65_536
    public static func solve(_ level: StandingWaveGardenLevel, start: GardenSetting? = nil,
                             budget: Int = defaultBudget) throws(GardenSolverError) -> GardenSolverResult
}
// internal, for tests (@testable): every constraint judged only at the full depth (plain enumeration).
extension StandingWaveGardenSolver {
    static func solve(_ level: StandingWaveGardenLevel, start: GardenSetting?, budget: Int,
                      checkAtFullDepth: Bool) throws(GardenSolverError) -> GardenSolverResult
}
```

`trivial` is returned when the start solves: the moves are empty. A verdict past the budget is never given;
`undecided(work:)` carries the counted nodes. The search's `violated` is `StandingWaveGardenField.firstViolation(level,
prefix:)` (with `checkAtFullDepth`, nil for every prefix shorter than the variable count); costs are
`RingTurns.costRows(from:sizes:wraps:)`; solutions go to `CheapestSolution.record`; moves come from
`RingTurns.steps(from:to:sizes:wraps:)`; the contrast is `PuzzleContrast.first` with `physicalJudge`. A refusal of
`ProductSearch.run` other than its budget refusal maps to `.undecided(work: 0)`; a budget refusal throws
`.budget(budget)`.

## StandingWaveGardenReplay.swift

```swift
public enum StandingWaveGardenReplay {
    public static func digest(_ level: StandingWaveGardenLevel, actions: [StandingWaveGardenAction]) -> String
    public static func actions(for witness: GardenWitness) -> [StandingWaveGardenAction]  // ticks 1 … n, commit n + 1
    public static func verify(_ level: StandingWaveGardenLevel, witness: GardenWitness) -> Bool
    public static func verifyCertificate(_ level: StandingWaveGardenLevel,
                                         _ certificate: ProductRefutation) throws(RefutationError) -> Int
    public static func pipelineParts(_ witness: GardenWitness)
        -> (solution: [StandingWaveGardenPuzzle.Move], shortest: Int, explored: Int)
}
```

- **`digest`** is `PuzzleReplay.digest` from `StandingWaveGardenPlay(level:)` with the play's `apply` (result
  ignored) and the play's `fingerprint`.
- **`actions`** makes `.step(control: move.dial.controlID, direction: move.direction, tick: i + 1)` for move i and
  `.commit(tick: n + 1)`.
- **`verify`** is true exactly when the target is a board (`isBoard`),
  `PuzzleReplay.replayed(StandingWaveGardenPuzzle(level:), moves:, from: level.startSetting)` is the target,
  `physicalJudge(target)` is `solved`, the move count equals `dialSteps(level, from: start, to: target)`, and the
  actions on a fresh play are all accepted with a commit ending `solved` (false past the budget or on a
  `certifiedImpossible` level).
- **`verifyCertificate`** requires domain sizes `domain(level, v).count` per variable (else `RefutationError.size`
  before any check), judges a dead end (prefix, c) with `StandingWaveGardenField.violates(level, prefix:, constraint:
  c)` (a prefix longer than the variable count is not violated), a solution as a full-length vector that
  `setting(_:values:)` builds and whose `firstViolation` is nil, and returns `RefutationChecker.verify`'s count.
