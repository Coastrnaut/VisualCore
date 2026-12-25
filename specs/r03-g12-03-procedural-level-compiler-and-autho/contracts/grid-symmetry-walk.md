# Contract: board symmetries and the puzzle walk (R03-G12-03, shared)

Every public declaration has `///` documentation giving its range, cost and determinism. Lines at most 120
characters. A proposal until built; public names may change only with an analyze note.

## VisualCoreMath/GridSymmetry.swift (agent A)

```swift
public enum GridSymmetry: String, Sendable, Hashable, Codable, CaseIterable {
    case identity, quarterTurn, halfTurn, threeQuarterTurn, mirrorRows, mirrorColumns, transpose, antiTranspose
}
extension CellGrid {
    public var symmetries: [GridSymmetry] { get }
    public func image(of cell: Int, under symmetry: GridSymmetry) -> Int?
}
```

- Cell (r, c) of an R × C grid maps to: `identity` (r, c); `quarterTurn` (c, R − 1 − r) (clockwise); `halfTurn`
  (R − 1 − r, C − 1 − c); `threeQuarterTurn` (C − 1 − c, r); `mirrorRows` (R − 1 − r, c); `mirrorColumns`
  (r, C − 1 − c); `transpose` (c, r); `antiTranspose` (C − 1 − c, R − 1 − r). The image is on the same grid.
- `symmetries`: all 8 in case order when rows == columns, else `[.identity, .halfTurn, .mirrorRows,
  .mirrorColumns]`.
- `image(of:under:)`: nil when `contains(cell)` is false or `symmetry` is not in `symmetries`. O(1).
- Tests (`GridSymmetryTests`): counts 8 and 4 on 3 × 3 and 3 × 4; each listed symmetry is a bijection on the cells
  and maps `pairs` onto `pairs`; the 8 images of a cell on 3 × 3 by hand; quarter turn four times is the identity;
  nil for a quarter turn of 3 × 4 and for cells −1 and count; 1 × 1 and 6 × 6 edges.

## VisualCoreSimulation/PuzzleWalk.swift (agent B)

```swift
public enum PuzzleWalk {
    public static func walk<Rules: PuzzleRules>(_ rules: Rules, from start: Rules.State, steps: Int,
                                                random: inout SeededRandom) -> [Rules.Move]?
}
```

- Steps below 0: nil (no draw). 0: `[]` (no draw). Each step: `rules.moves(in: state)` in order, filtered to the
  moves whose `apply` result is non-nil and is not the state the walk was in just before its last move (the first
  step keeps every move with a non-nil result); none left: nil; otherwise one move drawn with
  `random.int(0 ... count − 1)`. The
  result replays: `PuzzleReplay.replayed(rules, moves: result, from: start)` is non-nil.
- Deterministic for a given `random`; one draw per step. Cost O(steps · (moves(in:) + count · apply)).
- Tests (`PuzzleWalkTests`, game-free rules defined in the test file, for example a counter on a line 0 … 4 with
  moves ±1): no step returns to the state two steps back while another move exists; a line of 2 states (only one
  move each way) gives nil at step 2; same seed, same walk; negative steps nil; 0 steps empty; replay reaches a state.
