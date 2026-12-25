# Contract: board rule, Surface Sonata solver and replay

Every public declaration has `///` documentation giving its range, cost and determinism. Errors use typed throws.
No shared declaration changes (`CheapestDialSearch.run` is used as committed at R03-G11-02).

## SurfaceSonataPuzzle.swift (additive edit)

```swift
extension SurfaceSonataPuzzle {
    /// Whether `state` is a setting the player can hold: exactly one frequency and one phase per patch (both counts
    /// equal level.amplitudes.count), every frequency 1 … 4, every phase 0 … 11, every pinned patch at its level
    /// frequency and phase. O(patches · pinned). Deterministic.
    public func isBoard(_ state: SonataSetting) -> Bool
}
```

## SurfaceSonataSolver.swift

```swift
public enum SonataSolverError: Error, ReasonCodedError, Sendable, Equatable {
    case budget(Int), start(String)                    // start: "board"
    public var reasonCode: String                      // "r3-g14.solver"
}
public struct SonataContrast: Sendable, Equatable {
    public let move: DialTurn
    public let reason: SonataJudgement                 // unsettled(teetering:, outside:, colliding:)
    public init(move: DialTurn, reason: SonataJudgement)
}
public struct SonataWitness: Sendable, Equatable {
    public let target: SonataSetting
    public let moves: [DialTurn]                       // patch by patch: frequency turns, then phase turns
    public var moveCount: Int { get }                  // moves.count
    public let changedEntries: Int                     // dials (frequency or phase) that differ from the start
    public let solutionCount: Int
    public var isUnique: Bool { get }                  // solutionCount == 1
    public let work: Int
    public let contrast: SonataContrast?               // nil: every turn from the target still solves
    public let certificate: ProductRefutation?         // nil past 131,072 entries
    public let contradictsFlag: Bool                   // solved/trivial on a certifiedImpossible level
    public init(target: SonataSetting, moves: [DialTurn], changedEntries: Int, solutionCount: Int, work: Int,
                contrast: SonataContrast?, certificate: ProductRefutation?, contradictsFlag: Bool)
}
public enum SonataSolverResult: Sendable, Equatable {
    case solved(SonataWitness), trivial(SonataWitness)
    case unsolvable(work: Int, certificate: ProductRefutation?), undecided(work: Int)
}
public enum SurfaceSonataSolver {
    public static let defaultBudget = 4_000_000
    public static let maxBudget = 100_000_000
    public static let certificateLimit = 131_072
    public static func solve(_ level: SurfaceSonataLevel, start: SonataSetting? = nil,
                             budget: Int = defaultBudget) throws(SonataSolverError) -> SonataSolverResult
}
```

`trivial` is returned when the start solves: the moves are empty. A verdict past the budget is never given;
`undecided(work:)` carries the counted nodes. The search is `CheapestDialSearch.run(sizes: [4, 12, …], start: [f − 1,
phase, …], wraps: [false, true, …], budget:, keepLimit: 131_072, violated:)`, where `violated` is nil for a prefix
shorter than the entry count and otherwise `SurfaceSonataMembrane.firstViolation(level, prefix:)` of the converted
48-value vector. A step `(index, delta)` becomes `DialTurn(control: 2 · patches[index / 2] + index % 2, direction:
delta)`; the contrast is `PuzzleContrast.first` with `physicalJudge`. A nil from the shared step maps to
`.undecided(work: 0)`; a refusal of the search other than its budget refusal maps to `.undecided(work: 0)`; a budget
refusal throws `.budget(budget)`.

## SurfaceSonataReplay.swift

```swift
public enum SurfaceSonataReplay {
    public static func digest(_ level: SurfaceSonataLevel, actions: [SurfaceSonataAction]) -> String
    public static func actions(for witness: SonataWitness, in level: SurfaceSonataLevel) -> [SurfaceSonataAction]
    public static func verify(_ level: SurfaceSonataLevel, witness: SonataWitness) -> Bool
    public static func verifyCertificate(_ level: SurfaceSonataLevel,
                                         _ certificate: ProductRefutation) throws(RefutationError) -> Int
    public static func pipelineParts(_ witness: SonataWitness) -> (solution: [DialTurn], shortest: Int, explored: Int)
}
```

- **`digest`** is `PuzzleReplay.digest` from `SurfaceSonataPlay(level:)` with the play's `apply` (result ignored)
  and the play's `fingerprint`.
- **`actions`** makes `.turn(dial: dialID(level, control: move.control), direction: move.direction, tick: i + 1)` for
  move i and `.commit(tick: n + 1)`; a move whose control has no dial id (never for a solver witness) is left out.
- **`verify`** is true exactly when the target is a board (`isBoard`),
  `PuzzleReplay.replayed(SurfaceSonataPuzzle(level:), moves:, from: level.startSetting)` is the target,
  `physicalJudge(target)` is `solved`, the move count equals the line plus ring distance sum from the start, and the
  actions on a fresh play are all accepted with a commit ending `solved` (false past the budget or on a
  `certifiedImpossible` level).
- **`verifyCertificate`** requires the domain sizes [4, 12] once per turnable patch (else `RefutationError.size`
  before any check), judges a dead end (prefix, c) as false for a prefix shorter than the entry count and otherwise
  with `SurfaceSonataMembrane.violates(level, prefix: converted, constraint: c)`, a solution as a full-length vector
  inside the domains whose converted `setting(_:values:)` exists and whose `firstViolation` is nil, and returns
  `RefutationChecker.verify`'s count.
- **`pipelineParts`** returns the moves, the move count and the work.
