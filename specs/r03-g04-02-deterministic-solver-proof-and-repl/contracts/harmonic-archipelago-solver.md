# Contract: RingTurns (VisualCoreMath), the field evaluators and the Harmonic Archipelago solver and replay

Every public declaration has `///` documentation giving its range, cost and determinism. Errors use typed throws.

## VisualCoreMath/RingTurns.swift (shared, game-free)

```swift
public enum RingTurns {
    /// min(d, count − d) for d = (to − from) mod count (non-negative remainder). Precondition count ≥ 1. O(1).
    public static func distance(from: Int, to: Int, count: Int) -> Int
    /// The shorter-way single turns: delta +1 when d ≤ count − d (a tie and d = 0 give +1), else −1;
    /// count = min(d, count − d). Precondition count ≥ 1. O(1).
    public static func plan(from: Int, to: Int, count: Int) -> (delta: Int, count: Int)
}
```

Adopters keep their signatures and forward to `RingTurns`:

- `HarmonicHelixSolver.turnsBetween` and `circularDistance`;
- `RippleClockworkSolver.cost` and `movesBetween` (dial loops only);
- `PrismSymphonySolver.turnDistance` and `turnsBetween`.

## HarmonicArchipelagoField.swift (edit)

```swift
extension HarmonicArchipelagoField {
    /// Whether `bridge` enters all its stones in order and touches no volume at every tick 0 … 6. O(7 · bridge tick).
    public static func bridgeHolds(_ level: HarmonicArchipelagoLevel, bridge: Int,
                                   settings: ArchipelagoSettings) -> Bool
    /// Whether bridges `first` < `second` keep the clearance at every tick 0 … 6 (shared-island exemption as the
    /// judge; true at clearance 0). O(7 · pair tick).
    public static func clearanceHolds(_ level: HarmonicArchipelagoLevel, first: Int, second: Int,
                                      settings: ArchipelagoSettings) -> Bool
}
```

Invariant (tested on every setting of the small levels): `judge(level, settings:).isSolved` ⇔ every `bridgeHolds` ∧
every `clearanceHolds`. The judge's output and the R03-G04-01 pins are unchanged.

## HarmonicArchipelagoSolver.swift

```swift
public enum ArchipelagoSolverError: Error, Sendable, Equatable {
    case budget(Int), start(String)                    // start: "count" or "island <i>"
    public var reasonCode: String                      // "r3-g04.solver"
}
public struct ArchipelagoContrast: Sendable, Equatable {
    public let move: HarmonicArchipelagoPuzzle.Move
    public let reason: ArchipelagoReason
}
public struct ArchipelagoWitness: Sendable, Equatable {
    public let target: ArchipelagoSettings
    public let tunes: [HarmonicArchipelagoPuzzle.Move] // variable order, shorter way, ±1 each
    public var tuneCount: Int { get }
    public let fewestMoves: Int
    public let solvingSettings: Int                    // saturating 2⁶²
    public var isUnique: Bool { get }                  // solvingSettings == 1
    public let work: Int
    public let contrast: ArchipelagoContrast?          // nil: noContrast
    public let certificate: ProductRefutation?         // nil past 65,536 entries
}
public enum ArchipelagoSolverResult: Sendable, Equatable {
    case solved(ArchipelagoWitness), trivial(ArchipelagoWitness)
    case unsolvable(work: Int, certificate: ProductRefutation?), undecided(work: Int)
}
public enum HarmonicArchipelagoSolver {
    public static let defaultBudget = 1_000_000
    public static let maxBudget = 100_000_000
    public static let certificateLimit = 65_536
    public static func constraintCount(_ level: HarmonicArchipelagoLevel) -> Int
    public static func decisionDepths(_ level: HarmonicArchipelagoLevel) -> [Int]
    public static func solve(_ level: HarmonicArchipelagoLevel, start: ArchipelagoSettings? = nil,
                             budget: Int = defaultBudget) throws(ArchipelagoSolverError) -> ArchipelagoSolverResult
}
// internal, for tests (@testable): every constraint checked only at the full depth (plain enumeration).
extension HarmonicArchipelagoSolver {
    static func solve(_ level: HarmonicArchipelagoLevel, start: ArchipelagoSettings?, budget: Int,
                      checkAtFullDepth: Bool) throws(ArchipelagoSolverError) -> ArchipelagoSolverResult
}
```

`trivial` is returned when the start settings solve: the tunes are empty and fewest moves is 0. A verdict past the
budget is never given, and `undecided(work:)` carries the counted nodes.

## HarmonicArchipelagoReplay.swift

```swift
public enum HarmonicArchipelagoReplay {
    public static func digest(_ level: HarmonicArchipelagoLevel, actions: [HarmonicArchipelagoAction]) -> String
    public static func tuneActions(for witness: ArchipelagoWitness) -> [HarmonicArchipelagoAction] // ticks 1…, commit
    public static func setActions(_ level: HarmonicArchipelagoLevel,
                                  witness: ArchipelagoWitness) -> [HarmonicArchipelagoAction]
    public static func verify(_ level: HarmonicArchipelagoLevel, witness: ArchipelagoWitness) -> Bool
    public static func verifyCertificate(_ level: HarmonicArchipelagoLevel,
                                         _ certificate: ProductRefutation) throws(RefutationError) -> Int
    public static func pipelineParts(_ witness: ArchipelagoWitness)
        -> (solution: [HarmonicArchipelagoPuzzle.Move], shortest: Int, explored: Int)
}
```

- **`digest`** appends the play's fingerprint before the first action and after each action, whether accepted or
  rejected, to a `FingerprintChain`.
- **`tuneActions`** makes `tuneMode` or `tunePhase` actions at ticks 1, 2, … and then a commit.
- **`setActions`** sets each changed control (variable order, ticks 1, 2, …) relative to the level's start, then
  commits.
- **`verify`** is true exactly when all of these hold:
  - the tunes are ±1 puzzle moves;
  - their count equals the ring distance from the level's start to the target;
  - `HarmonicArchipelagoPuzzle.apply` takes them to the target;
  - the set actions, played on a fresh play, are all accepted and the commit gives `solved`.
