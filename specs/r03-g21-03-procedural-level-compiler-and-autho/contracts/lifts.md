# Contract: lift L1 into VisualCoreMath (R03-G21-03)

L1 is accepted at clarify (spec §Clarifications, session "clarify"). It is installed and committed in its own window
before any Phase Garden compiler file (plan §Order of work, step 1). Compiled and tested at plan in a scratch copy:
3 tests in 1 suite pass; `check_public_api.py` reports exactly 3 added, 0 removed (research D1).

## Baseline lines (exactly +3; 6,522 → 6,525 declarations, the file 6,523 → 6,526 lines)

```text
VisualCoreMath | enum | public enum IndexPermutations
VisualCoreMath | func | public static func all(count: Int) -> [[Int]]
VisualCoreMath | func | public static func next(after values: [Int]) -> [Int]?
```

## §L1 `Packages/VisualCore/Sources/VisualCoreMath/IndexPermutations.swift`

```swift
/// Lexicographic permutations of small index lists: every permutation of 0 ..< n, and the successor of a given order.
///
/// A namespace without state: every member is pure and deterministic, identical on every platform.
public enum IndexPermutations {
    /// Every permutation of the indices 0 ..< `count`, in ascending lexicographic order: the identity first, the
    /// reversal last, `count`! orders in all (1 order, the empty one, for `count` 0).
    ///
    /// Range: `count` 0 … 8 (at most 40,320 orders of 8 indices); any other `count` gives []. Equal to starting at the
    /// identity and calling ``next(after:)`` until it gives nil. Determinism: exact, no state. Cost: O(`count`! ·
    /// `count`) time and memory.
    public static func all(count: Int) -> [[Int]]

    /// The next order of `values` in ascending lexicographic order (repeated values allowed, so each distinct order of
    /// a multiset appears once), or nil when `values` is already the last order (non-increasing, also for 0 or 1
    /// values).
    ///
    /// Range: any values. The step is the standard one: the rightmost i with values[i] < values[i + 1], the rightmost
    /// j > i with values[j] > values[i], swap them and reverse the suffix after i. Determinism: exact, no state. Cost:
    /// O(`values.count`).
    public static func next(after values: [Int]) -> [Int]?
}
```

The file header names the feature (R03-G21-03, FR-R03G2103-007, -012, lift L1). Standard library only; no import.

## Tests (`Packages/VisualCore/Tests/VisualCoreMathTests/IndexPermutationsTests.swift`)

Suite `IndexPermutationsTests`, 3 tests, plain loops and explicit types (CI type-check rule):

| Test | Proof |
|---|---|
| `allEqualsBruteForce` | `all(count: n)` equals an odometer brute force, n = 0 … 6 (874); `all(count: 8)`: 40,320 |
| `nextStepsMultisetsAndEnds` | [0, 0, 1, 2] steps through 12 ascending orders, then nil; [], [7], [3,3,3], [1,0] nil |
| `refusesOutOfRangeCounts` | counts −1, 9, `Int.min`, `Int.max` give []; count 0 gives [[]] |

## §Adopters (test files only; behaviour identical)

- `Packages/ExperiencesRound03/WavefrontWeaver/CoreTests/WavefrontWeaverCompilerTests.swift`: the private
  `nextPermutation(_:) -> [Int]?` (:308-319) is removed; its one call (:330) becomes
  `while let next = IndexPermutations.next(after: permutation) {`. The file already imports VisualCoreMath (:45).
- `Packages/ExperiencesRound03/NeonMosaicRoute/CoreTests/NeonMosaicRouteCurriculumTests.swift`: the private
  `nextPermutation(_ values: inout [Int]) -> Bool` (:204-221) is removed; its one call (:244) becomes
  `if let next = IndexPermutations.next(after: hues) { hues = next } else { more = false }`. The file already
  imports VisualCoreMath (:36). The removed copy returned false for fewer than 2 values; `next(after:)` gives nil
  for them, so the loop ends the same way.
- Not adopted (O1, decided by the lead at plan):
  `Packages/VisualCore/Tests/VisualCoreMathTests/TileArrangementsTests.swift:19`, the brute-force oracle of
  `TileArrangements` in the lift's own test target.

Scratch run (2026-12-26): `WavefrontWeaverCompilerTests` 31 tests pass (0.8 s); `NeonMosaicRouteCurriculumTests`
25 tests pass (32.4 s).

## README paragraph (`Packages/VisualCore/README.md`, after the "Two more (R03-G20-03)" paragraph, :668-672)

> One more (R03-G21-03), in VisualCoreMath: `IndexPermutations` (`IndexPermutations.swift`) lists every order of
> the indices 0 ..< n in ascending lexicographic order (`all(count:)`, n ≤ 8) and steps a multiset to its next order
> (`next(after:)`). Phase Garden's compiler keys its gardens over every flower relabeling with it; Wavefront Weaver's
> and Neon Mosaic Route's tests use it for their brute-force searches. Suite `IndexPermutationsTests`.
