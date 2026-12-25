# Contract: board rule, Neon Mosaic Route solver and replay

Every public declaration has `///` documentation giving its range, cost and determinism. Errors use typed throws.

## NeonMosaicRoutePuzzle.swift (additive edit)

```swift
extension NeonMosaicRoutePuzzle {
    /// Whether `state` is an arrangement the player can hold: one hue per open square, every pinned square at its
    /// level hue, and the movable squares' hues (in `variables` order) all in `domain(level)` and giving back the same
    /// arrangement through `NeonMosaicRouteWave.arrangement(level, values:)` (the movable multiset). O(squares log
    /// squares). Deterministic.
    public func isBoard(_ state: MosaicArrangement) -> Bool
}
```

## NeonMosaicRouteSolver.swift

```swift
public enum MosaicSolverError: ReasonCodedError, Sendable, Equatable {
    case budget(Int), start(String)                    // start: "board"
    public var reasonCode: String                      // "r3-g12.solver"
}
public struct MosaicContrast: Sendable, Equatable {
    public let swap: CellPair
    public let judgement: MosaicJudgement              // forked or stalled
    public init(swap: CellPair, judgement: MosaicJudgement)
}
public struct MosaicWitness: Sendable, Equatable {
    public let target: MosaicArrangement
    public let swaps: [CellPair]                       // first shortest list in move order
    public var swapCount: Int { get }                  // swaps.count
    public let solutionCount: Int                      // distinct solving arrangements, reachable or not
    public var isUnique: Bool { get }                  // solutionCount == 1
    public let searchWork: Int                         // ProductSearch nodes
    public let states: Int                             // arrangements discovered by the breadth-first step
    public var work: Int { get }                       // searchWork + states
    public let contrast: MosaicContrast?               // nil: no contrast
    public let certificate: ProductRefutation?         // nil past 65,536 entries
    public let contradictsFlag: Bool                   // solved/trivial on a certifiedImpossible level
    public init(target: MosaicArrangement, swaps: [CellPair], solutionCount: Int, searchWork: Int, states: Int,
                contrast: MosaicContrast?, certificate: ProductRefutation?, contradictsFlag: Bool)
}
public enum MosaicSolverResult: Sendable, Equatable {
    case solved(MosaicWitness), trivial(MosaicWitness)
    case stranded(solutionCount: Int, reachable: Int, work: Int, certificate: ProductRefutation?)
    case unsolvable(work: Int, certificate: ProductRefutation?), undecided(work: Int)
}
public enum NeonMosaicRouteSolver {
    public static let defaultBudget = 4_000_000
    public static let maxBudget = 100_000_000
    public static let certificateLimit = 65_536
    public static func solve(_ level: NeonMosaicRouteLevel, start: MosaicArrangement? = nil,
                             budget: Int = defaultBudget) throws(MosaicSolverError) -> MosaicSolverResult
}
// internal, for tests (@testable): constraints judged only at full depth (plain enumeration).
extension NeonMosaicRouteSolver {
    static func solve(_ level: NeonMosaicRouteLevel, start: MosaicArrangement?, budget: Int,
                      checkAtFullDepth: Bool) throws(MosaicSolverError) -> MosaicSolverResult
}
```

Order: budget, board, `ProductSearch.run` (unfinished → `undecided`; no solution → `unsolvable`), then
`PuzzleShortestPath.search(PackedMosaicPuzzle(level), from: code(start), budget: budget − searchWork, isGoal:
physicalJudge == .solved)`: `found` with no moves → `trivial`, `found` → `solved`, `exhausted` → `stranded` (reachable
= explored), `unfinished` → `undecided(work: searchWork + explored)`; a remaining budget of 0 gives
`undecided(work: searchWork)` without calling the step. The target is re-judged (`firstViolation` of its
value vector nil and `physicalJudge` solved); a disagreement gives `undecided`. A refusal of the search other than its
budget refusal maps to `.undecided(work: 0)`; a budget refusal throws `.budget(budget)`.

## NeonMosaicRouteReplay.swift

```swift
public enum NeonMosaicRouteReplay {
    public static func digest(_ level: NeonMosaicRouteLevel, actions: [NeonMosaicRouteAction]) -> String
    public static func actions(for witness: MosaicWitness, level: NeonMosaicRouteLevel) -> [NeonMosaicRouteAction]
    public static func verify(_ level: NeonMosaicRouteLevel, witness: MosaicWitness) -> Bool
    public static func verifyCertificate(_ level: NeonMosaicRouteLevel,
                                         _ certificate: ProductRefutation) throws(RefutationError) -> Int
    public static func pipelineParts(_ witness: MosaicWitness) -> (solution: [CellPair], shortest: Int, explored: Int)
}
```

- **`digest`** is `PuzzleReplay.digest` from `NeonMosaicRoutePlay(level:)` with the play's `apply` (result ignored)
  and the play's `fingerprint`.
- **`actions`** makes `.swap(first: squareID(level, swap.first), second: squareID(level, swap.second), tick: i + 1)`
  for swap i and `.commit(tick: n + 1)` (the level is needed for the square ids). Witness swaps lie on open squares,
  so both ids exist; a swap whose id is nil is never emitted, and `verify` is false for such a witness.
- **`verify`** is true exactly when the target is a board, `PuzzleReplay.replayed(NeonMosaicRoutePuzzle(level:),
  moves: swaps, from: level.startArrangement)` is the target, `physicalJudge(target)` is `solved`, and the actions on
  a fresh play are all accepted with a commit ending `solved` (false past the budget or on a flagged level).
- **`verifyCertificate`** requires the domain sizes `domain(level).count` for each variable (else
  `RefutationError.size` before any check), judges a dead end with `violates(level, prefix:, constraint:)`, a
  solution as a full-length vector that `arrangement(_:values:)` builds and whose `firstViolation` is nil, and returns
  `RefutationChecker.verify`'s count.
- **`pipelineParts`** = (swaps, swapCount, work).
