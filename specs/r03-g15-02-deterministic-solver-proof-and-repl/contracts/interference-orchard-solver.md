# Contract: board rule, Interference Orchard solver and replay

Every public declaration has `///` documentation giving its range, cost and determinism. Errors use typed throws.
No shared declaration changes (`CheapestDialSearch.run` is used as committed at R03-G11-02).

## InterferenceOrchardPuzzle.swift (additive edit)

```swift
extension InterferenceOrchardPuzzle {
    /// Whether `state` is a setting the player can hold: exactly one power and one phase per emitter (both counts
    /// equal level.emitterCells.count), every power 0 … 3, every phase 0 … 11, every pinned emitter at its level
    /// power and phase. O(emitters · pinned). Deterministic.
    public func isBoard(_ state: OrchardSetting) -> Bool
}
```

## InterferenceOrchardSolver.swift

```swift
public enum OrchardSolverError: Error, ReasonCodedError, Sendable, Equatable {
    case budget(Int), start(String)                    // start: "board"
    public var reasonCode: String                      // "r3-g15.solver"
}
public struct OrchardContrast: Sendable, Equatable {
    public let move: DialTurn
    public let reason: OrchardJudgement                 // unripe(scorched:, unlit:, woken:)
    public init(move: DialTurn, reason: OrchardJudgement)
}
public struct OrchardWitness: Sendable, Equatable {
    public let target: OrchardSetting
    public let moves: [DialTurn]                       // emitter by emitter: power turns, then phase turns
    public var moveCount: Int { get }                  // moves.count
    public let changedEntries: Int                     // dials (power or phase) that differ from the start
    public let solutionCount: Int
    public var isUnique: Bool { get }                  // solutionCount == 1
    public let work: Int
    public let contrast: OrchardContrast?               // nil: every turn from the target still solves
    public let certificate: ProductRefutation?         // nil past 131,072 entries
    public let contradictsFlag: Bool                   // solved/trivial on a certifiedImpossible level
    public init(target: OrchardSetting, moves: [DialTurn], changedEntries: Int, solutionCount: Int, work: Int,
                contrast: OrchardContrast?, certificate: ProductRefutation?, contradictsFlag: Bool)
}
public enum OrchardSolverResult: Sendable, Equatable {
    case solved(OrchardWitness), trivial(OrchardWitness)
    case unsolvable(work: Int, certificate: ProductRefutation?), undecided(work: Int)
}
public enum InterferenceOrchardSolver {
    public static let defaultBudget = 4_000_000
    public static let maxBudget = 100_000_000
    public static let certificateLimit = 131_072
    public static func solve(_ level: InterferenceOrchardLevel, start: OrchardSetting? = nil,
                             budget: Int = defaultBudget) throws(OrchardSolverError) -> OrchardSolverResult
}
```

`trivial` is returned when the start solves: the moves are empty. A verdict past the budget is never given;
`undecided(work:)` carries the counted nodes. The search is `CheapestDialSearch.run(sizes: [4, 12, …], start: [power,
phase, …], wraps: [false, true, …], budget:, keepLimit: 131_072, violated:)`, where `violated` is nil for a prefix
shorter than the entry count and otherwise `InterferenceOrchardField.firstViolation(level, prefix:)` of the converted
48-value vector. A step `(index, delta)` becomes `DialTurn(control: 2 · emitters[index / 2] + index % 2, direction:
delta)`; the contrast is `PuzzleContrast.first` with `physicalJudge`. A nil from the shared step maps to
`.undecided(work: 0)`; a refusal of the search other than its budget refusal maps to `.undecided(work: 0)`; a budget
refusal throws `.budget(budget)`.

## InterferenceOrchardReplay.swift

```swift
public enum InterferenceOrchardReplay {
    public static func digest(_ level: InterferenceOrchardLevel, actions: [InterferenceOrchardAction]) -> String
    public static func actions(for witness: OrchardWitness,
                               in level: InterferenceOrchardLevel) -> [InterferenceOrchardAction]
    public static func verify(_ level: InterferenceOrchardLevel, witness: OrchardWitness) -> Bool
    public static func verifyCertificate(_ level: InterferenceOrchardLevel,
                                         _ certificate: ProductRefutation) throws(RefutationError) -> Int
    public static func pipelineParts(_ witness: OrchardWitness) -> (solution: [DialTurn], shortest: Int, explored: Int)
}
```

- **`digest`** is `PuzzleReplay.digest` from `InterferenceOrchardPlay(level:)` with the play's `apply` (result ignored)
  and the play's `fingerprint`.
- **`actions`** makes `.turn(dial: dialID(level, control: move.control), direction: move.direction, tick: i + 1)` for
  move i and `.commit(tick: n + 1)`; a move whose control has no dial id (never for a solver witness) is left out.
- **`verify`** is true exactly when the target is a board (`isBoard`),
  `PuzzleReplay.replayed(InterferenceOrchardPuzzle(level:), moves:, from: level.startSetting)` is the target,
  `physicalJudge(target)` is `solved`, the move count equals the line plus ring distance sum from the start, and the
  actions on a fresh play are all accepted with a commit ending `solved` (false past the budget or on a
  `certifiedImpossible` level).
- **`verifyCertificate`** requires the domain sizes [4, 12] once per turnable emitter (else `RefutationError.size`
  before any check), judges a dead end (prefix, c) as false for a prefix shorter than the entry count and otherwise
  with `InterferenceOrchardField.violates(level, prefix: converted, constraint: c)`, a solution as a full-length vector
  inside the domains whose converted `setting(_:values:)` exists and whose `firstViolation` is nil, and returns
  `RefutationChecker.verify`'s count.
- **`pipelineParts`** returns the moves, the move count and the work.
