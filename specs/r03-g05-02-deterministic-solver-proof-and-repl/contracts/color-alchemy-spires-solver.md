# Contract: BoundedStacks (VisualCoreMath), the field evaluators and the Color Alchemy Spires solver and replay

Every public declaration has `///` documentation giving its range, cost and determinism. Errors use typed throws.

## VisualCoreMath/BoundedStacks.swift (shared, game-free)

```swift
public enum BoundedStacks {
    /// 1 + alphabet + … + alphabet^maxHeight; nil when it would exceed 2⁶². Preconditions alphabet ≥ 1,
    /// maxHeight ≥ 0. O(maxHeight).
    public static func count(alphabet: Int, maxHeight: Int) -> Int?
    /// The stack (bottom first) at `rank` in the order: shorter first, then lexicographic from the bottom; rank 0 is
    /// []. Nil when rank is outside 0 ..< count or the count is nil. O(maxHeight).
    public static func stack(at rank: Int, alphabet: Int, maxHeight: Int) -> [Int]?
    /// The rank of `stack`; nil when it is taller than maxHeight, holds a symbol outside 0 ..< alphabet, or the
    /// count is nil. O(maxHeight).
    public static func rank(of stack: [Int], alphabet: Int, maxHeight: Int) -> Int?
    /// The fewest pops and pushes from `from` to `to`: pop down to the longest common bottom part, then push the rest
    /// of `to` bottom up. O(|from| + |to|).
    public static func edit(from: [Int], to: [Int]) -> (pops: Int, pushes: [Int])
    /// pops + pushes.count of ``edit(from:to:)``. O(|from| + |to|).
    public static func distance(from: [Int], to: [Int]) -> Int
}
```

## ColorAlchemySpiresField.swift (additive edit)

```swift
extension ColorAlchemySpiresField {
    /// Whether kind `kind` is not overdrawn: trayLeft[kind] ≥ 0 (true for a kind outside the tray). O(cells · heights).
    public static func trayHolds(_ level: ColorAlchemySpiresLevel, kind: Int, stacks: SpireStacks) -> Bool
    /// Whether beam `beam` arrives with its target (the judge's arrival); false for a beam outside the level.
    /// O(line length).
    public static func beamHolds(_ level: ColorAlchemySpiresLevel, beam: Int, stacks: SpireStacks) -> Bool
    /// Whether `level.grid.pairs[pair]` holds no equal kind at any height (the judge's conflict test); true for a
    /// pair outside the grid. O(heights).
    public static func pairHolds(_ level: ColorAlchemySpiresLevel, pair: Int, stacks: SpireStacks) -> Bool
}
```

Invariant (tested on every stacking of the small levels): `ColorAlchemySpiresPuzzle.isSolved(stacks)` ⇔ every
`trayHolds` ∧ every `beamHolds` ∧ every `pairHolds`, for every stacking whose rocks and fixed spires are the level's
and whose stacks fit the heights. The judge's output and the R03-G05-01 pins are unchanged.

## ColorAlchemySpiresSolver.swift

```swift
public enum SpireSolverError: Error, Sendable, Equatable {
    case budget(Int), start(String)                    // start: "board"
    public var reasonCode: String                      // "r3-g05.solver"
}
public struct SpireContrast: Sendable, Equatable {
    public let move: SpireMove
    public let reason: SpireBlock
}
public struct SpireWitness: Sendable, Equatable {
    public let target: SpireStacks
    public let moves: [SpireMove]                      // every lift (plinth order, top down), then every place
    public var moveCount: Int { get }
    public let changedPlinths: Int
    public let solvingStackings: Int                   // saturating 2⁶²
    public var isUnique: Bool { get }                  // solvingStackings == 1
    public let work: Int
    public let contrast: SpireContrast?                // nil: noContrast
    public let certificate: ProductRefutation?         // nil past 65,536 entries
}
public enum SpireSolverResult: Sendable, Equatable {
    case solved(SpireWitness), trivial(SpireWitness)
    case unsolvable(work: Int, certificate: ProductRefutation?), undecided(work: Int)
}
public enum ColorAlchemySpiresSolver {
    public static let defaultBudget = 1_000_000
    public static let maxBudget = 100_000_000
    public static let certificateLimit = 65_536
    public static func constraintCount(_ level: ColorAlchemySpiresLevel) -> Int   // kinds + beams + grid pairs
    public static func decisionDepths(_ level: ColorAlchemySpiresLevel) -> [Int]  // tray kinds: 1 (checked at ≥ 1)
    public static func solve(_ level: ColorAlchemySpiresLevel, start: SpireStacks? = nil,
                             budget: Int = defaultBudget) throws(SpireSolverError) -> SpireSolverResult
}
// internal, for tests (@testable): every constraint checked only at the full depth (plain enumeration).
extension ColorAlchemySpiresSolver {
    static func solve(_ level: ColorAlchemySpiresLevel, start: SpireStacks?, budget: Int,
                      checkAtFullDepth: Bool) throws(SpireSolverError) -> SpireSolverResult
}
```

`trivial` is returned when the start solves: the moves are empty and the move count is 0. A verdict past the budget is
never given, and `undecided(work:)` carries the counted nodes.

## ColorAlchemySpiresReplay.swift

```swift
public enum ColorAlchemySpiresReplay {
    public static func digest(_ level: ColorAlchemySpiresLevel, actions: [ColorAlchemySpiresAction]) -> String
    public static func actions(for witness: SpireWitness) -> [ColorAlchemySpiresAction] // ticks 1 … n, then commit
    public static func verify(_ level: ColorAlchemySpiresLevel, witness: SpireWitness) -> Bool
    public static func verifyCertificate(_ level: ColorAlchemySpiresLevel,
                                         _ certificate: ProductRefutation) throws(RefutationError) -> Int
    public static func pipelineParts(_ witness: SpireWitness)
        -> (solution: [SpireMove], shortest: Int, explored: Int)
}
```

- **`digest`** appends the play's fingerprint before the first action and after each action, whether accepted or
  rejected, to a `FingerprintChain`.
- **`actions`** makes `place` or `lift` actions at ticks 1 … n and a `commit` at tick n + 1.
- **`verify`** is true exactly when all of these hold:
  - every move is accepted by `ColorAlchemySpiresPuzzle.apply` from the level's start, and the last board is the
    target;
  - the move count equals Σ `BoundedStacks.distance` from the level's start to the target;
  - the actions, played on a fresh play, are all accepted and the commit gives `solved` (so false when the count
    exceeds the budget or the level is `certifiedImpossible`).
- **`verifyCertificate`** recomputes the plinths, constraints and depths, judges a dead end on the prefix board
  (assigned plinths their ranked stacks, others empty) only at or past the constraint's depth (a tray kind at any
  depth ≥ 1), judges a solution with `ColorAlchemySpiresPuzzle.isSolved`, and returns `RefutationChecker.verify`'s
  count.
