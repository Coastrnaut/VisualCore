# Contract: shared keeper and contrast, board rule, Bessel Fountain solver and replay

Every public declaration has `///` documentation giving its range, cost and determinism. Errors use typed throws.

## VisualCoreSimulation/CheapestSolution.swift (shared, game-free)

```swift
public struct CheapestSolution: Sendable, Equatable {
    /// The start value of each position and, per position, the cost of each value (`costs[p][v]`).
    public let start: [Int]
    public let costs: [[Int]]
    /// The kept vector (nil before the first accepted record), its cost and its changed positions.
    public private(set) var best: [Int]?
    public private(set) var bestCost: Int          // Int.max before the first accepted record
    public private(set) var bestChanged: Int       // Int.max before the first accepted record
    /// The fewest changed positions over every accepted record (Int.max before the first) and their number.
    public private(set) var fewestChanged: Int
    public private(set) var recorded: Int
    /// O(1). Not checked: `record` refuses what does not fit.
    public init(start: [Int], costs: [[Int]])
    /// Records the solution `values`: false (nothing changes) when values.count ≠ start.count, start.count ≠
    /// costs.count, or a value lies outside 0 ..< costs[p].count; otherwise true, and the vector is kept when nothing
    /// is kept yet or (Σ costs[p][values[p]], changed) is strictly smaller than (bestCost, bestChanged). Solutions
    /// recorded in odometer order therefore keep the lexicographically least among ties. O(positions).
    @discardableResult public mutating func record(_ values: [Int]) -> Bool
}
```

## VisualCoreSimulation/PuzzleContrast.swift (shared, game-free)

```swift
public enum PuzzleContrast {
    /// The first move of `rules.moves(in: target)` that `rules.apply(_:to:)` accepts and whose result `reason` judges
    /// failing (non-nil), with that reason; nil when every accepted move still solves. Deterministic;
    /// O(moves · (apply + reason)).
    public static func first<Rules: PuzzleRules, Reason>(_ rules: Rules, from target: Rules.State,
                                                         reason: (Rules.State) -> Reason?)
        -> (move: Rules.Move, reason: Reason)?
}
```

## BesselFountainPuzzle.swift (additive edit)

```swift
extension BesselFountainPuzzle {
    /// Whether `state` is a setting the player can hold: one term per slot; fixed slots at their term; amplitude slots
    /// at their mode; full slots' modes in their allowed list; every |level| ≤ L; Σ |level| ≤ pump. O(slots · modes).
    public func isBoard(_ state: FountainSetting) -> Bool
}
```

## BesselFountainSolver.swift

```swift
public enum FountainSolverError: ReasonCodedError, Sendable, Equatable {
    case budget(Int), start(String)                    // start: "board"
    public var reasonCode: String                      // "r3-g07.solver"
}
public struct FountainContrast: Sendable, Equatable {
    public let move: FountainMove
    public let reason: FountainReason
}
public struct FountainWitness: Sendable, Equatable {
    public let target: FountainSetting
    public let steps: [FountainMove]                   // phase 1 (mode, lowering), phase 2 (raising), slot order
    public var stepCount: Int { get }                  // steps.count
    public let changedSlots: Int
    public let raisingSettings: Int
    public var isUnique: Bool { get }                  // raisingSettings == 1
    public let work: Int
    public let contrast: FountainContrast?             // nil: noContrast
    public let certificate: ProductRefutation?         // nil past 65,536 entries
}
public enum FountainSolverResult: Sendable, Equatable {
    case solved(FountainWitness), trivial(FountainWitness)
    case unsolvable(work: Int, certificate: ProductRefutation?), undecided(work: Int)
}
public enum BesselFountainSolver {
    public static let defaultBudget = 2_000_000
    public static let maxBudget = 100_000_000
    public static let certificateLimit = 65_536
    public static func constraintCount(_ level: BesselFountainLevel) -> Int   // crowns + lids + 1
    /// Σ over the adjustable slots of the mode-ring distance on the allowed list plus |Δlevel|; nil when either
    /// setting is not a board of the level.
    public static func stepCount(_ level: BesselFountainLevel, from: FountainSetting, to: FountainSetting) -> Int?
    public static func solve(_ level: BesselFountainLevel, start: FountainSetting? = nil,
                             budget: Int = defaultBudget) throws(FountainSolverError) -> FountainSolverResult
}
// internal, for tests (@testable): every constraint checked only at the full depth (plain enumeration).
extension BesselFountainSolver {
    static func solve(_ level: BesselFountainLevel, start: FountainSetting?, budget: Int,
                      checkAtFullDepth: Bool) throws(FountainSolverError) -> FountainSolverResult
}
```

`trivial` is returned when the start rises (it is within the pump, being a board): the steps are empty and the step
count is 0. A verdict past the budget is never given, and `undecided(work:)` carries the counted nodes.

## BesselFountainReplay.swift

```swift
public enum BesselFountainReplay {
    public static func digest(_ level: BesselFountainLevel, actions: [BesselFountainAction]) -> String
    public static func actions(for witness: FountainWitness) -> [BesselFountainAction] // ticks 1 … n, then commit
    public static func verify(_ level: BesselFountainLevel, witness: FountainWitness) -> Bool
    public static func verifyCertificate(_ level: BesselFountainLevel,
                                         _ certificate: ProductRefutation) throws(RefutationError) -> Int
    public static func pipelineParts(_ witness: FountainWitness)
        -> (solution: [FountainMove], shortest: Int, explored: Int)
}
```

- **`digest`** is `PuzzleReplay.digest` from `BesselFountainPlay(level:)` with the play's `apply` (result ignored)
  and `state.fingerprint`.
- **`actions`** makes `.step(slot:dial:direction:control: controlID(slot:dial:), tick: i + 1)` for step i and a
  `.commit(control: "commit", tick: n + 1)`.
- **`verify`** is true exactly when all of these hold:
  - `PuzzleReplay.replayed(BesselFountainPuzzle(level:), moves: steps, from: level.startSetting)` is the target;
  - the step count equals `stepCount(level, from: start, to: target)`;
  - the actions, played on a fresh play, are all accepted and the commit gives `solved` (so false when the count
    exceeds the budget or the level is `certifiedImpossible`).
- **`verifyCertificate`** requires domain sizes `domain(level, slot:).count` per adjustable slot, judges a dead end
  (prefix, c) with `BesselFountainBasin.violates(level, assigned: assigned(level, prefix:), constraint: c)` for a
  prefix no longer than the variables (false otherwise), and a solution as a full-length setting whose
  `firstViolation` is nil. It returns `RefutationChecker.verify`'s count.
