# Contract: `AuroraGeodeCompiler` (proposed)

A caseless public enum in `AuroraGeode/Core/AuroraGeodeCompiler.swift`. Pure functions; no clock, system random source,
file or solver-independent judgement.

## Public surface

```swift
public enum AuroraGeodeCompiler {
    public static let workBudget: Int          // AuroraGeodeSolver.defaultBudget
    public static let maxRepairs: Int          // 3
    public static func compile(_ manifest: AuroraGeodeCurriculumManifest)
        throws(AuroraGeodeCurriculumError) -> AuroraGeodeCurriculum
    public static func compileBand(_ manifest: AuroraGeodeCurriculumManifest, band: Int)
        throws(AuroraGeodeCurriculumError) -> [AuroraGeodeCurriculumEntry]
    public static func compileSlot(_ manifest: AuroraGeodeCurriculumManifest, band: Int, slot: Int,
                                   seen: Set<String>, goals: [String: Int])
        throws(AuroraGeodeCurriculumError) -> AuroraGeodeCurriculumEntry
    public static func accept(_ level: AuroraGeodeLevel, hidden: AuroraGeodeSetting, moves: ClosedRange<Int>,
                              slack: Int) -> Result<AuroraGeodeWitness, CurriculumRejection>
    public static func ideas(_ level: AuroraGeodeLevel, witness: AuroraGeodeWitness) -> Set<AuroraGeodeIdea>
    public static func geometryKey(_ level: AuroraGeodeLevel) -> String
    public static func goalKey(_ level: AuroraGeodeLevel) -> String
}
```

`compileBand` and `compileSlot` refuse a band outside 0 … 4 with `shape(band:reason: "band")`; `compileSlot` handles
slots 2 … 19 and refuses others with reason "position" (authored slots go through `compileBand`'s authored check,
reached in tests by an internal `authoredSlots(_:band:)`).

`compileSlot`'s entry has `index` = band · 20 + slot, with world, tier and variety of that index. In the catalog a level
stands at its sorted place, so comparisons with the resource find the stored entry by band and `slot`, rebuild the
level with the stored id, and compare the canonical bytes of level, target, moves, work, repairs, attempt and contrast.

## Seeds

| Use | Seed |
|---|---|
| Authored recipe i, search k | `derive(derive(S, 1000 + i), k)` |
| Generated slot s of band b, attempt k | `derive(derive(S, 20 · b + s), k)` (the shared filler's) |
| Probe of band b (0-based), attempt k | `derive(0x2303 ^ b, k)` (tests only) |

## Draw order of one attempt (normative)

1. width, height: `random.int(shape.sides)` each.
2. Cuts NE, NW, SW, SE: `random.int(0 … min(mostCut, min(w, h) − 2))` each.
3. Carrier level: one source at (w / 2, h / 2) aimed 0, targets `[1, 0, 0, 0, 0, 0, 0, 0]`, budget 1. Refused → `shape`.
4. Source count: `random.int(shape.sources)`. Fewer interior points → `invalidLevel`.
5. Per source: index into the points left (`interior` order, the point removed), then aim `random.int(0 … 7)`.
6. Pre-lock count: `random.int(shape.prelocked)`; per lock an index into the unlocked sources in ascending order. Locks
   are then sorted.
7. After the repair: walk length `random.int(shape.walk)`, then the draws of `PuzzleWalk.walk`.

Every draw is taken even when its range has one value.

## One attempt

1. **Draft** (above).
2. **Target**: `AuroraGeodeCrystal.aurora` of the hidden setting on the shell level (id "ag-key", start = hidden
   setting, shell targets, budget 40). The shell's start never solves: a source always lights three bands.
3. **Repair**: contracts/placement-counter.md.
4. **Walk** on the shell with the final locks, `PuzzleReplay.replayed` for its end.
5. **Build** the level: the walked start, final locks, target, id "ag-key", budget 40. Refused (start solves) →
   `invalidLevel`.
6. **Lower bound**: over the relabelings of the free sources, the least sum of (1 if the aim differs) + the larger of
   the two coordinate distances. Outside `shape.moves` → `outOfBand`. It never exceeds the true edit count, so a value
   above the range proves the level is too long. A value below the range is refused too, by rule, although a detour
   could bring the true count into it.
7. **Accept**: `AuroraGeodeSolver.solve(level)` at the default budget, then `CurriculumAcceptance.accept` with every
   check. `stranded` and `unsolvable` map to `.unsolvable`. `unique` = `solutionCount` equals f! **and** every
   certificate solution is a relabeling of the hidden placement. `targetMatches` = the witness target is one too. The
   replay check verifies the witness on the level rebuilt with budget moves + slack.
8. **Ideas** through `CurriculumIdeas.isTaught` → else `untaught`.
9. **Seen**: key or "ag-key" fingerprint already used → `duplicate`.
10. **Goal**: two levels of the band already have the goal → `repeatGoal`.

## Band and catalog

`CurriculumBandAssembly.assemble` runs the two authored checks, then the filler; generated levels are sorted by move
count and then `level.fingerprint` (id "ag-key"). An authored check throws `recipe(index:reason: "idea")` when the level
lacks its idea or, at position 0, uses the band's second idea; a rejected candidate throws with its own reason.
`CurriculumBandAssembly.joinBands` refuses a key shared across bands. Then ids `ag-001` … `ag-100`, budgets moves +
slack, world and tier, and the variety of `LevelVarietyPlanner.planCurriculum` (scope "r03-g23") are set. A failure
returns no entries.

## Key and goal

- An image maps the crystal by one of eight `GridSymmetry` cases on a `CellGrid` of (height + 1) × (width + 1) lattice
  points; the four row-column swaps use `transposedImage(of:under:)`. A compass direction maps as the sum of its axis
  steps' `stepImage`. Reflections reverse band order (bits 0 and 2 exchange).
- `geometryKey`: least fingerprint over 8 · n! images with id "ag-key" and budget 40, through
  `CanonicalJSON.leastFingerprint`.
- `goalKey`: least fingerprint over the 8 images' (width, height, cuts, targets, locked sources sorted by x, y, aim,
  free count). The start of a free source is not part of it.
- At most 48 images per level (n ≤ 3). An image the loader refuses is skipped; for a valid level none is.

## Tests (`AuroraGeodeCompilerTests`, `AuroraGeodeRecompileTests`)

| Test | Checks |
|---|---|
| `carrierExistsExactlyWhenEverySideIsLeft` | widths and heights 4 … 10, 21,412 cut sets |
| `draftFollowsTheDrawOrder` | three derived seeds against model literals |
| `imagesPreserveSolving` | eight images of three catalog-like levels keep `aurora` = targets for the mapped target |
| `mirroredAndRelabeledCopiesAreRefused` | ag-062: `duplicate` in band 3, `untaught` in band 2 (0-based) |
| `counterexample2a` … `counterexample3c` | the spec's five cases with their stated numbers |
| `committedFixturesFollowThePlacementRule` | fx-small accepted as one placement, cx-detour 3 placements |
| `unfillableBandNamesItsCounts` | attempts 1 → `exhausted` with the counts |
| `recompileMatchesTheResource(range)` | 8 ranges; every solve's counter = solver; the case's number of solves |

Each recompile case asserts its number of solves (accepted slots plus refused solves) as a model literal: 25, 21, 24,
20 for bands 1 … 4 and 7, 5, 5, 3 for the four ranges of band 5, 110 in all. No sum over cases is taken, since
parallel cases share no state.
