# Contract: board rule, Spectrum Garden solver and replay

Every public declaration has `///` documentation giving its range, cost and determinism. Errors use typed throws.
No shared declaration changes (`CheapestDialSearch.run` is used as committed at R03-G11-02).

## SpectrumGardenPuzzle.swift (additive edit)

```swift
extension SpectrumGardenPuzzle {
    /// Whether `state` is a setting the player can hold: exactly one hue per lamp (hues.count == level.lamps.count),
    /// every hue 0 … 11, every pinned lamp at its level hue. O(lamps · pinned). Deterministic.
    public func isBoard(_ state: GardenSetting) -> Bool
}
```

## SpectrumGardenSolver.swift

```swift
public enum GardenSolverError: Error, ReasonCodedError, Sendable, Equatable {
    case budget(Int), start(String)                    // start: "board"
    public var reasonCode: String                      // "r3-g13.solver"
}
public struct GardenContrast: Sendable, Equatable {
    public let move: DialTurn
    public let reason: GardenJudgement                 // mismatched(closed:, stray:)
    public init(move: DialTurn, reason: GardenJudgement)
}
public struct GardenWitness: Sendable, Equatable {
    public let target: GardenSetting
    public let moves: [DialTurn]                       // variables order; ring plan per lamp (+1 on a tie at 6)
    public var moveCount: Int { get }                  // moves.count
    public let changedVariables: Int
    public let solutionCount: Int
    public var isUnique: Bool { get }                  // solutionCount == 1
    public let work: Int
    public let contrast: GardenContrast?               // nil: every turn from the target still solves
    public let certificate: ProductRefutation?         // nil past 65,536 entries
    public let contradictsFlag: Bool                   // solved/trivial on a certifiedImpossible level
    public init(target: GardenSetting, moves: [DialTurn], changedVariables: Int, solutionCount: Int, work: Int,
                contrast: GardenContrast?, certificate: ProductRefutation?, contradictsFlag: Bool)
}
public enum GardenSolverResult: Sendable, Equatable {
    case solved(GardenWitness), trivial(GardenWitness)
    case unsolvable(work: Int, certificate: ProductRefutation?), undecided(work: Int)
}
public enum SpectrumGardenSolver {
    public static let defaultBudget = 4_000_000
    public static let maxBudget = 100_000_000
    public static let certificateLimit = 65_536
    public static func solve(_ level: SpectrumGardenLevel, start: GardenSetting? = nil,
                             budget: Int = defaultBudget) throws(GardenSolverError) -> GardenSolverResult
}
// internal, for tests (@testable): every constraint judged only at the full depth (plain enumeration).
extension SpectrumGardenSolver {
    static func solve(_ level: SpectrumGardenLevel, start: GardenSetting?, budget: Int,
                      checkAtFullDepth: Bool) throws(GardenSolverError) -> GardenSolverResult
}
```

`trivial` is returned when the start solves: the moves are empty. A verdict past the budget is never given;
`undecided(work:)` carries the counted nodes. The search's `violated` is `SpectrumGardenLight.firstViolation(level,
prefix:)` (with `checkAtFullDepth`, nil for every prefix shorter than the variable count); the search, keeper, cost rows
and steps are `CheapestDialSearch.run(sizes: [12, …], start:, wraps: [true, …], budget:, keepLimit: 65_536,
violated:)`; a step `(index, delta)` becomes `DialTurn(control: variables[index], direction: delta)`; the contrast is
`PuzzleContrast.first` with `physicalJudge`. A nil from the shared step maps to `.undecided(work: 0)`; a refusal of the
search other than its budget refusal maps to `.undecided(work: 0)`; a budget refusal throws `.budget(budget)`.

## SpectrumGardenReplay.swift

```swift
public enum SpectrumGardenReplay {
    public static func digest(_ level: SpectrumGardenLevel, actions: [SpectrumGardenAction]) -> String
    public static func actions(for witness: GardenWitness, in level: SpectrumGardenLevel) -> [SpectrumGardenAction]
    public static func verify(_ level: SpectrumGardenLevel, witness: GardenWitness) -> Bool
    public static func verifyCertificate(_ level: SpectrumGardenLevel,
                                         _ certificate: ProductRefutation) throws(RefutationError) -> Int
    public static func pipelineParts(_ witness: GardenWitness) -> (solution: [DialTurn], shortest: Int, explored: Int)
}
```

- **`digest`** is `PuzzleReplay.digest` from `SpectrumGardenPlay(level:)` with the play's `apply` (result ignored)
  and the play's `fingerprint`.
- **`actions`** makes `.turn(lamp: bedID(level, bed: move.control), direction: move.direction, tick: i + 1)` for move
  i and `.commit(tick: n + 1)` (the level is needed for the bed ids, unlike Sinewave Sculptor's dial ids).
- **`verify`** is true exactly when the target is a board (`isBoard`),
  `PuzzleReplay.replayed(SpectrumGardenPuzzle(level:), moves:, from: level.startSetting)` is the target,
  `physicalJudge(target)` is `solved`, the move count equals the ring distance sum from the start, and the actions on
  a fresh play are all accepted with a commit ending `solved` (false past the budget or on a `certifiedImpossible`
  level).
- **`verifyCertificate`** requires one domain size 12 per variable (else `RefutationError.size` before any check),
  judges a dead end (prefix, c) with `SpectrumGardenLight.violates(level, prefix:, constraint: c)` (a prefix longer
  than the variable count is not violated), a solution as a full-length vector that `setting(_:values:)` builds and
  whose `firstViolation` is nil, and returns `RefutationChecker.verify`'s count.
- **`pipelineParts`** returns the moves, the move count and the work.
