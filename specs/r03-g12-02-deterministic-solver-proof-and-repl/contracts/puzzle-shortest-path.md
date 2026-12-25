# Contract: PuzzleShortestPath (VisualCoreSimulation, new)

Every public declaration has `///` documentation giving its range, cost and determinism. Errors use typed throws.

```swift
public enum ShortestPathError: ReasonCodedError, Sendable, Equatable {
    case budget(Int)                                   // a budget below 1
    public var reasonCode: String                      // "vc.shortest.budget"
}
public enum ShortestPathOutcome<Rules: PuzzleRules>: Sendable, Equatable {
    case found(moves: [Rules.Move], target: Rules.State, explored: Int)  // first shortest list in move order
    case exhausted(explored: Int)                      // every reachable state discovered, none a goal
    case unfinished(explored: Int)                     // discovering one more state would exceed the budget
}
public enum PuzzleShortestPath {
    /// Breadth-first search from `start`: the start is discovered first and tested; discovered states are expanded
    /// in discovery order, each state's moves in `rules.moves(in:)` order; a move whose `apply` is nil or reaches a
    /// discovered state is skipped; every newly discovered state records its parent and move and is tested by
    /// `isGoal` at once. `explored` counts discovered states, the start included, and never exceeds `budget`.
    /// The moves of `found` are the lexicographically first shortest list (by index in each state's move list).
    /// Cost: O(explored · (branching + state hashing)); memory one entry per discovered state. Deterministic.
    public static func search<Rules: PuzzleRules>(_ rules: Rules, from start: Rules.State, budget: Int,
                                                  isGoal: (Rules.State) -> Bool)
        throws(ShortestPathError) -> ShortestPathOutcome<Rules>
}
```

Tests (`PuzzleShortestPathTests.swift`): a hand-written breadth-first search over random small graphs wrapped as
`PuzzleRules` (fixed seeds) gives the same outcome; a start goal gives `found([], start, 1)`; an isolated start gives
`exhausted(1)`; budget 1 on a non-goal start with moves gives `unfinished(1)`; budget 0 throws `.budget(0)`; refused
moves are skipped; ties take the first move in order. Baseline lines are added to `docs/api/visualcore-public-api.txt`
by `scripts/check_public_api.py --update`.
