# Contract: the placement counter and the lock repair (proposed, internal)

In `AuroraGeodeCompiler.swift`. Internal, tested through `@testable import`.

```swift
struct PlacementCount: Sendable, Equatable {
    let candidates: [AuroraGeodeSource]
    let placements: [[Int]]
    let exits: Int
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

- **Probe.** Count for the current locks. The hidden placement must be listed (else `targetFails`). One placement →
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
| `counterEqualsTheSolver` | fixtures with at most two free sources and 20 accepted drafts of each of bands 0 … 2: placements · f! = `solutionCount`, and every certificate solution is a listed placement |
| `counterEqualsAPlainCount` | 30 small drafts (accepted or not) against `AuroraGeodeFixtures.allSettings` judged by `AuroraGeodeReference.aurora` |
| `fanEqualsTheReadout` | fan masks against `AuroraGeodeCrystal.readout` for every point and aim of three crystals |
| `counterRefusesThreeFreeSources` | `r03-g23-wide` (four sources, none locked): nil |
| `repairLocksTheRuledSource` | counterexample 2b: 107 placements, competitor `2.1/4,4.2/4`, locks s0 (6 others left; s2 would leave 26), then 7 placements and `ambiguous` |
| `repairStopsAtTheMost` | counterexample 2a: 15 placements, no lock allowed, `ambiguous` |

`counterEqualsTheSolver` on every solve of the real compile is asserted in `AuroraGeodeRecompileTests` through the
`SolveRecord` observer, at no extra cost.
