# Contract: lift L1 into VisualCoreMath (R03-G21-03)

L1 is accepted at clarify (spec §Clarifications, session "clarify"). It was installed and committed in its own window
before any Phase Garden compiler file (plan §Order of work, step 1): lift commit 4b62b10b8 (2026-12-26, T-001,
T-003 … T-009). Compiled and tested at plan in a scratch copy, then in the repository: `host-vc` 3 tests in 1 suite;
`documented-api-vc` PASS; `type-check-scan-vc` 0 long-expression warnings naming the files; `check_public_api.py
--update` exactly +3 / −0 and `api-lift` "public declarations: 6525; undocumented: 0"; `host-vc-math` 515 tests in 68
suites (512 in 67 before, + 3 in 1); `reference-1` 3/3 and `reference-2` 4/4 after the push (research D1). The
signatures and documentation below are the installed ones, unchanged from the plan's contract.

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

The installed file header reads "IndexPermutations — feature R03-G21-03 T-R03G2103-004 (agent A) (FR-R03G2103-007,
-012; lift L1; spec clarify session "clarify", Q2; contract …/contracts/lifts.md §L1)". Standard library only; no
import. `all(count:)` is the identity followed by every `next(after:)` step until nil.

## Tests (`Packages/VisualCore/Tests/VisualCoreMathTests/IndexPermutationsTests.swift`)

Suite `IndexPermutationsTests`, 3 tests, plain loops and explicit types (CI type-check rule):

| Test | Proof |
|---|---|
| `allEqualsBruteForce` | `all(count: n)` equals an odometer brute force, n = 0 … 6 (874), and stepping `next(after:)` from the identity, n = 0 … 8; `all(count: 8)`: 40,320, identity first, reversal last |
| `nextStepsMultisetsAndEnds` | [0, 0, 1, 2] steps through 12 ascending orders to [2, 1, 0, 0], then nil; [], [7], [3,3,3], [1,0] nil; [0, 1] → [1, 0] |
| `refusesOutOfRangeCounts` | counts −1, 9, `Int.min`, `Int.max` give []; count 0 gives [[]] |

Installed result: `host-vc` "Test run with 3 tests in 1 suite" (0.063 s).

## §Adopters (test files only; behaviour identical)

- `Packages/ExperiencesRound03/WavefrontWeaver/CoreTests/WavefrontWeaverCompilerTests.swift`: the private
  `nextPermutation(_:) -> [Int]?` (:308-319 before the lift) is removed; its one call became
  `while let next = IndexPermutations.next(after: permutation) {` (:318 as installed). The file already imported
  VisualCoreMath; one header line names the adoption (:43, T-R03G2103-005).
- `Packages/ExperiencesRound03/NeonMosaicRoute/CoreTests/NeonMosaicRouteCurriculumTests.swift`: the private
  `nextPermutation(_ values: inout [Int]) -> Bool` (:204-221 before the lift) is removed; its one call became
  `if let next = IndexPermutations.next(after: hues) { hues = next } else { more = false }` (:225 as installed). The
  file already imported VisualCoreMath; one header line names the adoption (:34, T-R03G2103-006). The removed copy
  returned false for fewer than 2 values; `next(after:)` gives nil for them, so the loop ends the same way.
- Not adopted (O1, decided by the lead at plan):
  `Packages/VisualCore/Tests/VisualCoreMathTests/TileArrangementsTests.swift:19`, the brute-force oracle of
  `TileArrangements` in the lift's own test target.

Scratch run (2026-12-26): `WavefrontWeaverCompilerTests` 31 tests pass (0.8 s); `NeonMosaicRouteCurriculumTests`
25 tests pass (32.4 s). Installed (`ww-unchanged`, `nmr-unchanged`): 31 tests in 1 suite (0.79 s) and 25 tests in
1 suite (32.3 s), the same counts as before the lift.

## README paragraph (`Packages/VisualCore/README.md`, after the "Two more (R03-G20-03)" paragraph, :668-672)

Installed at :674-677, before "## Spatial controls" (now :679), as worded below.

> One more (R03-G21-03), in VisualCoreMath: `IndexPermutations` (`IndexPermutations.swift`) lists every order of
> the indices 0 ..< n in ascending lexicographic order (`all(count:)`, n ≤ 8) and steps a multiset to its next order
> (`next(after:)`). Phase Garden's compiler keys its gardens over every flower relabeling with it; Wavefront Weaver's
> and Neon Mosaic Route's tests use it for their brute-force searches. Suite `IndexPermutationsTests`.
