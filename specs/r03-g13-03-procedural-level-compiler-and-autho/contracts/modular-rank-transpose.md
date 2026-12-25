# Contract: the two shared steps (VisualCoreMath)

## `VisualCoreMath/ModularRank.swift`

```swift
public enum ModularRank {
    /// The rank of `rows` over GF(prime); entries reduced into 0 ..< prime. nil when prime < 2 or not prime, or the
    /// rows have different lengths. An empty matrix (no rows or no columns) has rank 0. O(r · c · min(r, c)).
    public static func rank(_ rows: [[Int]], modulo prime: Int) -> Int?
    /// True when no non-zero vector x over Zₙ has rows · x ≡ 0 (mod n): rank == column count over GF(p) for every
    /// distinct prime p dividing n. nil when n < 2 or the rows are ragged. No columns: true.
    public static func columnsIndependent(_ rows: [[Int]], modulo n: Int) -> Bool?
}
```

Tests: rank against brute-force span counting on random matrices up to 4 × 4 modulo 2, 3, 5, 7; negative and large
entries reduced; nil cases; `columnsIndependent` against a walk of every Z₁₂ⁿ vector (n ≤ 3, as built) on random 0/1
tables of up to 6 rows, and against `CurriculumIdeas.firstTwin`'s notion (a dependent pair of equal columns);
deterministic.

## `VisualCoreMath/CellGrid+Transpose.swift`

```swift
extension CellGrid {
    /// The grid with rows and columns swapped (columns × rows). Never fails for a valid grid.
    public var transposed: CellGrid { get }
    /// The cell of ``transposed`` that `cell` moves to under `symmetry` when it swaps rows and columns
    /// (`quarterTurn` (c, R − 1 − r), `threeQuarterTurn` (C − 1 − c, r), `transpose` (c, r), `antiTranspose`
    /// (C − 1 − c, R − 1 − r)); nil for the other four symmetries or a cell outside 0 ..< count. On a square grid it
    /// equals `image(of:under:)`. O(1).
    public func transposedImage(of cell: Int, under symmetry: GridSymmetry) -> Int?
}
```

Tests: every size 2 … 6 × 2 … 6: a bijection onto `transposed`, 4-adjacency kept, the documented formulas, equality
with `image(of:under:)` on squares, nil cases.

## As built (T-R03G1303-033)

- Both functions also return nil for a modulus above 46,340 (products of two reduced entries then stay below 2³¹, and
  trial division of n stays cheap); the limit is a private constant, so no public declaration was added.
- No rows means no columns: `rank` gives 0 and `columnsIndependent` gives true.
- `transposedImage(of:under:)` uses the same four formulas as `image(of:under:)`; only the target index changes to
  row′ · R + column′ (the transposed grid has R columns). `transposed` swaps the sizes of a valid grid and never
  fails.
