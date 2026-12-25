# Contract: board rule, Photon Orchard solver and replay

Every public declaration has `///` documentation giving its range, cost and determinism. Errors use typed throws.
No shared declaration changes (`CheapestDialSearch.run` is used as committed at R03-G11-02).

## PhotonOrchardPuzzle.swift (additive edit)

```swift
extension PhotonOrchardPuzzle {
    /// Whether `state` is a setting the player can hold: exactly one direction per prism (the count equals
    /// level.prismCells.count), every direction 0 … 5 and every pinned prism at its level direction.
    /// O(prisms + pinned). Deterministic.
    public func isBoard(_ state: PhotonSetting) -> Bool
}
```

## PhotonOrchardSolver.swift

```swift
public enum OrchardSolverError: Error, ReasonCodedError, Sendable, Equatable {
    case budget(Int), start(String)                    // start: "board"
    public var reasonCode: String                      // "r3-g17.solver"
}
public struct OrchardContrast: Sendable, Equatable {
    public let move: DialTurn
    public let reason: PhotonJudgement                 // unripe(dark:, bruised:, lost:)
    public init(move: DialTurn, reason: PhotonJudgement)
}
public struct OrchardWitness: Sendable, Equatable {
    public let target: PhotonSetting
    public let moves: [DialTurn]                       // prism by prism in prism order
    public var moveCount: Int { get }                  // moves.count
    public let changedEntries: Int                     // prisms whose direction differs from the start
    public let solutionCount: Int
    public var isUnique: Bool { get }                  // solutionCount == 1
    public let work: Int
    public let contrast: OrchardContrast?              // nil: every turn from the target still solves
    public let certificate: ProductRefutation?         // nil past 2,048 entries
    public let contradictsFlag: Bool                   // solved/trivial on a certifiedImpossible level
    public init(target: PhotonSetting, moves: [DialTurn], changedEntries: Int, solutionCount: Int, work: Int,
                contrast: OrchardContrast?, certificate: ProductRefutation?, contradictsFlag: Bool)
}
public enum OrchardSolverResult: Sendable, Equatable {
    case solved(OrchardWitness), trivial(OrchardWitness)
    case unsolvable(work: Int, certificate: ProductRefutation?), undecided(work: Int)
}
public enum PhotonOrchardSolver {
    public static let defaultBudget = 4_000_000
    public static let maxBudget = 100_000_000
    public static let certificateLimit = 2_048
    public static func solve(_ level: PhotonOrchardLevel, start: PhotonSetting? = nil,
                             budget: Int = defaultBudget) throws(OrchardSolverError) -> OrchardSolverResult
}
```

`trivial` is returned when the start solves: the moves are empty. A verdict past the budget is never given;
`undecided(work:)` carries the counted nodes. The search is `CheapestDialSearch.run(sizes: [6, …], start: [direction
of each turnable prism], wraps: [true, …], budget:, keepLimit: 2_048, violated:)`, where `violated` is
`PhotonOrchardField.firstViolation(level, prefix:)` of the prefix itself, on every prefix. A step `(index, delta)`
becomes `DialTurn(control: prisms[index], direction: delta)`; the contrast is `PuzzleContrast.first` with
`physicalJudge`. A nil from the shared step maps to `.undecided(work: 0)`; a refusal of the search other than its
budget refusal maps to `.undecided(work: 0)`; a budget refusal throws `.budget(budget)`.

## PhotonOrchardReplay.swift

```swift
public enum PhotonOrchardReplay {
    public static func digest(_ level: PhotonOrchardLevel, actions: [PhotonOrchardAction]) -> String
    public static func actions(for witness: OrchardWitness, in level: PhotonOrchardLevel) -> [PhotonOrchardAction]
    public static func verify(_ level: PhotonOrchardLevel, witness: OrchardWitness) -> Bool
    public static func verifyCertificate(_ level: PhotonOrchardLevel,
                                         _ certificate: ProductRefutation) throws(RefutationError) -> Int
    public static func pipelineParts(_ witness: OrchardWitness) -> (solution: [DialTurn], shortest: Int,
                                                                     explored: Int)
}
```

- **`digest`** is `PuzzleReplay.digest` from `PhotonOrchardPlay(level:)` with the play's `apply` (result ignored) and
  the play's `fingerprint`.
- **`actions`** makes `.turn(prism: prismID(level, control: move.control), direction: move.direction, tick: i + 1)`
  for move i and `.commit(tick: n + 1)`; a move whose control has no prism id (never for a solver witness) is left
  out.
- **`verify`** is true exactly when the target is a board (`isBoard`),
  `PuzzleReplay.replayed(PhotonOrchardPuzzle(level:), moves:, from: level.startSetting)` is the target,
  `physicalJudge(target)` is `solved`, the move count equals the ring distance sum from the start, and the actions on
  a fresh play are all accepted with a commit ending `solved` (false past the budget or on a `certifiedImpossible`
  level).
- **`verifyCertificate`** requires the domain sizes [6] once per turnable prism (else `RefutationError.size` before
  any check), judges a dead end (prefix, c) with `PhotonOrchardField.violates(level, prefix:, constraint: c)`, a
  solution as a full-length vector inside 0 … 5 whose `setting(_:values:)` exists and whose `firstViolation` is nil,
  and returns `RefutationChecker.verify`'s count.
- **`pipelineParts`** returns the moves, the move count and the work.
