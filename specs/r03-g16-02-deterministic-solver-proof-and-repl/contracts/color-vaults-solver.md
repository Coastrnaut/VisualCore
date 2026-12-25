# Contract: board rule, Color Vaults solver and replay

Every public declaration has `///` documentation giving its range, cost and determinism. Errors use typed throws.
No shared declaration changes (`CheapestDialSearch.run` is used as committed at R03-G11-02).

## ColorVaultsPuzzle.swift (additive edit)

```swift
extension ColorVaultsPuzzle {
    /// Whether `state` is a setting the player can hold: exactly one shift per chamber (the count equals
    /// level.parents.count), every shift 0 … 11, shift 0 for chamber 0 and every pinned gate at its level shift.
    /// O(chambers). Deterministic.
    public func isBoard(_ state: VaultSetting) -> Bool
}
```

## ColorVaultsSolver.swift

```swift
public enum VaultSolverError: Error, ReasonCodedError, Sendable, Equatable {
    case budget(Int), start(String)                    // start: "board"
    public var reasonCode: String                      // "r3-g16.solver"
}
public struct VaultContrast: Sendable, Equatable {
    public let move: DialTurn
    public let reason: VaultJudgement                  // unmatched(astray:, leaks:, clashes:)
    public init(move: DialTurn, reason: VaultJudgement)
}
public struct VaultWitness: Sendable, Equatable {
    public let target: VaultSetting
    public let moves: [DialTurn]                       // gate by gate in chamber order
    public var moveCount: Int { get }                  // moves.count
    public let changedEntries: Int                     // gates whose shift differs from the start
    public let solutionCount: Int
    public var isUnique: Bool { get }                  // solutionCount == 1
    public let work: Int
    public let contrast: VaultContrast?                // nil: every turn from the target still solves
    public let certificate: ProductRefutation?         // nil past 32,768 entries
    public let contradictsFlag: Bool                   // solved/trivial on a certifiedImpossible level
    public init(target: VaultSetting, moves: [DialTurn], changedEntries: Int, solutionCount: Int, work: Int,
                contrast: VaultContrast?, certificate: ProductRefutation?, contradictsFlag: Bool)
}
public enum VaultSolverResult: Sendable, Equatable {
    case solved(VaultWitness), trivial(VaultWitness)
    case unsolvable(work: Int, certificate: ProductRefutation?), undecided(work: Int)
}
public enum ColorVaultsSolver {
    public static let defaultBudget = 4_000_000
    public static let maxBudget = 100_000_000
    public static let certificateLimit = 32_768
    public static func solve(_ level: ColorVaultsLevel, start: VaultSetting? = nil,
                             budget: Int = defaultBudget) throws(VaultSolverError) -> VaultSolverResult
}
```

`trivial` is returned when the start solves: the moves are empty. A verdict past the budget is never given;
`undecided(work:)` carries the counted nodes. The search is `CheapestDialSearch.run(sizes: [12, …], start: [shift of
each turnable gate], wraps: [true, …], budget:, keepLimit: 32_768, violated:)`, where `violated` is
`ColorVaultsField.firstViolation(level, prefix:)` of the prefix itself, on every prefix. A step `(index, delta)`
becomes `DialTurn(control: gates[index], direction: delta)`; the contrast is `PuzzleContrast.first` with
`physicalJudge`. A nil from the shared step maps to `.undecided(work: 0)`; a refusal of the search other than its
budget refusal maps to `.undecided(work: 0)`; a budget refusal throws `.budget(budget)`.

## ColorVaultsReplay.swift

```swift
public enum ColorVaultsReplay {
    public static func digest(_ level: ColorVaultsLevel, actions: [ColorVaultsAction]) -> String
    public static func actions(for witness: VaultWitness, in level: ColorVaultsLevel) -> [ColorVaultsAction]
    public static func verify(_ level: ColorVaultsLevel, witness: VaultWitness) -> Bool
    public static func verifyCertificate(_ level: ColorVaultsLevel,
                                         _ certificate: ProductRefutation) throws(RefutationError) -> Int
    public static func pipelineParts(_ witness: VaultWitness) -> (solution: [DialTurn], shortest: Int, explored: Int)
}
```

- **`digest`** is `PuzzleReplay.digest` from `ColorVaultsPlay(level:)` with the play's `apply` (result ignored) and
  the play's `fingerprint`.
- **`actions`** makes `.turn(gate: gateID(level, control: move.control), direction: move.direction, tick: i + 1)` for
  move i and `.commit(tick: n + 1)`; a move whose control has no gate id (never for a solver witness) is left out.
- **`verify`** is true exactly when the target is a board (`isBoard`),
  `PuzzleReplay.replayed(ColorVaultsPuzzle(level:), moves:, from: level.startSetting)` is the target,
  `physicalJudge(target)` is `solved`, the move count equals the ring distance sum from the start, and the actions on
  a fresh play are all accepted with a commit ending `solved` (false past the budget or on a `certifiedImpossible`
  level).
- **`verifyCertificate`** requires the domain sizes [12] once per turnable gate (else `RefutationError.size` before
  any check), judges a dead end (prefix, c) with `ColorVaultsField.violates(level, prefix:, constraint: c)`, a
  solution as a full-length vector inside 0 … 11 whose `setting(_:values:)` exists and whose `firstViolation` is nil,
  and returns `RefutationChecker.verify`'s count.
- **`pipelineParts`** returns the moves, the move count and the work.
