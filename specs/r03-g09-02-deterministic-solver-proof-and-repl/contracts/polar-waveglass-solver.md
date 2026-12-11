# Contract: ring helpers, board rule, Polar Waveglass solver and replay

Every public declaration has `///` documentation giving its range, cost and determinism. Errors use typed throws.

## RingTurns.swift (VisualCoreMath, additive)

```swift
extension RingTurns {
    /// Row v has sizes[v] entries; entry i is distance(from: start[v], to: i, count: sizes[v]). Nil when the lists
    /// differ in length, a size is below 1 or start[v] lies outside 0 ..< sizes[v]. O(Σ sizes). Deterministic.
    public static func costRows(from start: [Int], sizes: [Int]) -> [[Int]]?
    /// Index by index, plan(from: start[v], to: target[v], count: sizes[v]).delta repeated its count; an empty list
    /// when start equals target. Nil on unequal lengths, a size below 1 or an index outside its ring.
    /// O(n + Σ steps). Deterministic.
    public static func steps(from start: [Int], to target: [Int], sizes: [Int]) -> [(index: Int, delta: Int)]?
}
```

Baseline lines are added to `docs/api/visualcore-public-api.txt` by `scripts/check_public_api.py --update`.

## PolarWaveglassPuzzle.swift (additive edit)

```swift
extension PolarWaveglassPuzzle {
    /// Whether `state` is a setting the player can hold: exactly where
    /// PolarWaveglassRim.dialSteps(level, from: level.startSetting, to: state) is defined (one entry per lens in each
    /// list, petals and amplitude in their allowed lists, twists in 0 … 23, fixed twists at their level value).
    /// O(lenses · |allowed|). Deterministic.
    public func isBoard(_ state: PolarSetting) -> Bool
}
```

## PolarWaveglassSolver.swift

```swift
public enum PolarSolverError: ReasonCodedError, Sendable, Equatable {
    case budget(Int), start(String)                    // start: "board"
    public var reasonCode: String                      // "r3-g09.solver"
}
public struct PolarContrast: Sendable, Equatable {
    public let move: PolarWaveglassPuzzle.Move
    public let reason: PolarJudgement                  // gateMissed, crestOutsideWindow, strayCrest or shardCrossed
    public init(move: PolarWaveglassPuzzle.Move, reason: PolarJudgement)
}
public struct PolarWitness: Sendable, Equatable {
    public let target: PolarSetting
    public let moves: [PolarWaveglassPuzzle.Move]      // variables order, RingTurns.steps (+1 on a tie)
    public var moveCount: Int { get }                  // moves.count
    public let changedVariables: Int
    public let solutionCount: Int
    public var isUnique: Bool { get }                  // solutionCount == 1
    public let work: Int
    public let contrast: PolarContrast?                // nil: no contrast
    public let certificate: ProductRefutation?         // nil past 65,536 entries
    public let contradictsFlag: Bool                   // solved/trivial on a certifiedImpossible level
    public init(target: PolarSetting, moves: [PolarWaveglassPuzzle.Move], changedVariables: Int, solutionCount: Int,
                work: Int, contrast: PolarContrast?, certificate: ProductRefutation?, contradictsFlag: Bool)
}
public enum PolarSolverResult: Sendable, Equatable {
    case solved(PolarWitness), trivial(PolarWitness)
    case unsolvable(work: Int, certificate: ProductRefutation?), undecided(work: Int)
}
public enum PolarWaveglassSolver {
    public static let defaultBudget = 4_000_000
    public static let maxBudget = 100_000_000
    public static let certificateLimit = 65_536
    public static func solve(_ level: PolarWaveglassLevel, start: PolarSetting? = nil,
                             budget: Int = defaultBudget) throws(PolarSolverError) -> PolarSolverResult
}
// internal, for tests (@testable): every constraint judged only at the full depth (plain enumeration).
extension PolarWaveglassSolver {
    static func solve(_ level: PolarWaveglassLevel, start: PolarSetting?, budget: Int,
                      checkAtFullDepth: Bool) throws(PolarSolverError) -> PolarSolverResult
}
```

`trivial` is returned when the start solves: the moves are empty. A verdict past the budget is never given;
`undecided(work:)` carries the counted nodes. The search's `violated` is `PolarWaveglassRim.firstViolation(level,
prefix:)` (with `checkAtFullDepth`, nil for every prefix shorter than the variable count); costs are
`RingTurns.costRows`; solutions go to `CheapestSolution.record`; moves come from `RingTurns.steps`; the contrast is
`PuzzleContrast.first` with `physicalJudge`.

## PolarWaveglassReplay.swift

```swift
public enum PolarWaveglassReplay {
    public static func digest(_ level: PolarWaveglassLevel, actions: [PolarWaveglassAction]) -> String
    public static func actions(for witness: PolarWitness) -> [PolarWaveglassAction]  // ticks 1 … n, commit n + 1
    public static func verify(_ level: PolarWaveglassLevel, witness: PolarWitness) -> Bool
    public static func verifyCertificate(_ level: PolarWaveglassLevel,
                                         _ certificate: ProductRefutation) throws(RefutationError) -> Int
    public static func pipelineParts(_ witness: PolarWitness)
        -> (solution: [PolarWaveglassPuzzle.Move], shortest: Int, explored: Int)
}
```

- **`digest`** is `PuzzleReplay.digest` from `PolarWaveglassPlay(level:)` with the play's `apply` (result ignored)
  and the play's `fingerprint`.
- **`actions`** makes `.step(control: move.variable.controlID, direction: move.direction, tick: i + 1)` for move i
  and `.commit(tick: n + 1)`.
- **`verify`** is true exactly when the target has one entry per lens in each list,
  `PuzzleReplay.replayed(PolarWaveglassPuzzle(level:), moves:, from: level.startSetting)` is the target,
  `physicalJudge(target)` is `solved`, the move count equals `dialSteps(level, from: start, to: target)`, and the
  actions on a fresh play are all accepted with a commit ending `solved` (false past the budget or on a
  `certifiedImpossible` level).
- **`verifyCertificate`** requires domain sizes `domain(level, v).count` per variable, judges a dead end (prefix, c)
  with `PolarWaveglassRim.violates(level, prefix:, constraint: c)`, a solution as a full-length vector that
  `setting(_:values:)` builds and whose `firstViolation` is nil, and returns `RefutationChecker.verify`'s count.

Convergence amendment (2026-12-11, T-R03G0902-016): `solve` maps a refusal of the shared `ProductSearch.run` other
than its budget refusal to `.undecided(work: 0)` instead of trapping (fail closed: no verdict). With domains of the
level ranges, at most 12 variables, the budget checked first and the keep limit 65,536, no such refusal is expected;
the mapping exists so that a later change of the shared search cannot crash the game. A budget refusal still throws
`PolarSolverError.budget(budget)`. `verifyCertificate` refuses wrong domain sizes before calling the checker
(`RefutationError.size`), and its judges treat a prefix longer than the variable count as not violated and a vector
of the wrong length as not solving.
