# Contract: the placement counter and the lock repair (internal; installed 2026-12-26, commit `7498771c0`)

In `AuroraGeodeCompiler.swift`, members of `AuroraGeodeCompiler`. Internal, tested through `@testable import`.
`GeodeDraft` is declared in compiler.md §Internal surface.

```swift
struct PlacementCount: Sendable, Equatable {
    let candidates: [AuroraGeodeSource]
    let placements: [[Int]]
    let exits: Int
}
struct Repaired: Sendable, Equatable {
    let locked: [Int]; let rounds: Int
    let placements: Int                       // the last count; 1 for a settled draft
}
static func placements(_ level: AuroraGeodeLevel, targets: [Int]) -> PlacementCount?
static func repaired(_ draft: GeodeDraft, targets: [Int], mostLocked: Int, onCount: (PlacementCount) -> Void)
    -> Result<Repaired, CurriculumRejection>
```

## What it counts

A **placement** is a set of f values (point, aim) of the f free sources, on distinct points not held by a locked source,
whose aurora together with the locked sources' equals `targets`. The function returns nil unless f is 1 or 2. It reads
geometry only through the public `AuroraGeodeCrystal.interior` and `exits`.

## Method

1. A mask has bit 3 · facet + band. `wanted` is the mask of `targets`; `lit` the union of the locked sources' fans.
2. For each interior point not held by a locked source, in `interior` order, read the eight rays (`exits` for
   directions 0 … 7, all facets of a corner tie included). The fan of aim a is the union over bands j = 0 … 2 of the ray
   a + j − 1 (mod 8) placed in band j.
3. A (point, aim) is a **candidate** when its fan lies inside `wanted`. Candidates are listed by point, then aim.
4. f = 1: placement [i] when fan i ∪ lit = wanted. f = 2: [i, j], i < j, on different points, when fan i ∪ fan j ∪ lit =
   wanted.

## Why it is exact

The aurora is the union of the fans. If a set lights exactly `wanted`, each fan lies inside `wanted`, so each value is a
candidate, and the union test is the definition. No placement is lost and none is counted twice, because i < j. Swapped
settings are one placement, so the solver's `solutionCount` = placements · f!. The locked fans need no test: the locked
sources stand at their hidden values and light a part of the hidden aurora.

Cost: 8 `exits` calls per free point (at most 81 points) plus locked sources, and at most 209,628 pair tests.

## Repair

`CurriculumRepair.repaired` (existing) with `maxRounds` 3:

- **Probe.** Count for the current locks (`invalidLevel` when the shell is refused or the counter returns nil, which
  no standard shape can give). The hidden placement must be listed (else `targetFails`). One placement →
  settled; more → `ambiguous(goal:solutions:)` with the goal as sorted candidate indices. The shared
  `CurriculumDraw.competitor` picks the first other placement.
- **Repair.** Refused (nil → `ambiguous`) when the locks reach `mostLocked` or fewer than two sources are free. Else,
  among free sources whose hidden value the competitor does not use, take the one whose hidden value appears in the
  fewest counted placements; ties go to the lowest index. Lock it at its hidden value.

The repair reads the count its probe has just made (one local variable set by the probe closure); the shared loop calls
them in turn, so it is the count for the same locks. The number of counted placements that contain a hidden value,
less one, is the number of other placements left after that lock.

## Tests (`AuroraGeodeCompilerTests`)

| Test | Checks |
|---|---|
| `counterEqualsTheSolver` | the 24 levels of `AuroraGeodeSolverFixtures.small()` (counts 0 … 4; an `unsolvable` level counts 0) and the first 20 accepted probe drafts of each of the band indices 0 … 2 (217, 241 and 129 attempts): placements · f! = `solutionCount`, and every certificate solution is a listed placement. The drafts' witness is the `Accepted` one, not a second solve. Six cases: small, band indices 0 and 1, and band index 2 in three parts (attempts 0 … 45, 46 … 87, 88 … 128 with 5, 5 and 10 accepted) |
| `counterEqualsAPlainCount` | 30 drafts, accepted or not (probe seeds, band indices 0 and 1, attempts 0 … 14; 27 have more than one placement, at most 188) against `AuroraGeodeFixtures.allSettings` judged by `AuroraGeodeReference.aurora` |
| `fanEqualsTheReadout` | the fans, read through `placements`, against `AuroraGeodeCrystal.readout` for every point and aim of three crystals; `fans(_:x:y:)` is not called directly |
| `counterRefusesThreeFreeSources` | nil for three free sources (band 4's first draft with no lock) and for four (`r03-g23-wide`) |
| `repairLocksTheRuledSource` | counterexample 2b: 107 placements, competitor `2.1/4,4.2/4`, locks s0 (6 others left; s2 would leave 26), then 7 placements and `ambiguous` |
| `repairStopsAtTheMost` | counterexample 2a: 15 placements, 144 `exits` calls, no lock allowed, `ambiguous`; one lock allowed changes nothing |

`r03-g23-worst` also has two free sources but is left out: deciding it takes 840,465 work, about one to two minutes in
a debug build.

Agreement on every solve of the real compile is asserted in `AuroraGeodeRecompileTests` through the `SolveRecord`s, at
no extra cost. A solved draft has passed the repair, so its counted number is always 1: these 110 solves prove that the
counter never overlooks a second placement on them. Counts above 1 are proven by the two tests above.
