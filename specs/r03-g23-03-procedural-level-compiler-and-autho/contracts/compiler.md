# Contract: `AuroraGeodeCompiler` (installed 2026-12-26, commit `7498771c0`)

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
slots 2 … 19 and refuses others with reason "position". Authored slots go through the internal `authoredSlots`.

`compileSlot`'s entry has `index` = band · 20 + slot, with id, world, tier, palette and variety of that index. In the
catalog a level stands at its sorted place, so a test finds the stored entry by band and `slot`, moves the compiled one
to the stored index with `placed(_:manifest:index:)` and compares the canonical bytes of the **whole** entry: both are
encoded as a one-entry `AuroraGeodeCurriculum` with the stored id and seed (`encoded()`), as Phase Garden's recompile
does. An authored entry already stands at its stored index.

## Internal surface (tests use `@testable import AuroraGeodeCore`)

Type-checked at analyze with these signatures and real calls to every shared helper. `Manifest` and `Entry` are type
aliases of `AuroraGeodeCurriculumManifest` and `AuroraGeodeCurriculumEntry`; the counter's types are in
placement-counter.md.

```swift
extension AuroraGeodeCompiler {
    typealias Observer = (Event) -> Void
    typealias Candidate = Result<CurriculumCandidate<Accepted>, CurriculumRejection>
    static let shellTargets: [Int]            // [1, 0, 0, 0, 0, 0, 0, 0]
    static let authoredSeedBase: UInt64       // 1_000
    static let goalCap: Int                   // 2
    static let varietySpec: VarietySpec

    struct GeodeDraft: Sendable, Equatable {
        let width: Int; let height: Int; let cuts: [Int]
        let hidden: AuroraGeodeSetting; let prelocked: [Int]      // ascending
    }
    struct Finished: Sendable {
        let witness: AuroraGeodeWitness; let key: String; let fingerprint: String; let goal: String
    }
    struct Accepted: Sendable {                                   // one accepted level before its band is ordered
        let level: AuroraGeodeLevel                               // id "ag-key", budget 40, walked start
        let slack: Int; let witness: AuroraGeodeWitness; let repairs: Int; let goal: String
        let slot: Int; let attempt: Int
        func placed(slot: Int, attempt: Int) -> Accepted
    }
    struct SolveRecord: Sendable, Equatable {                     // one solver run
        let band: Int; let placements: Int; let freeSources: Int
        let solutionCount: Int?                                   // nil only for `undecided`
        let work: Int
        var agrees: Bool                                          // solutionCount == placements · f!
    }
    enum Event: Sendable, Equatable {
        case counted(band: Int, exits: Int)                       // one placement count
        case solved(SolveRecord)
        case filled(band: Int, slot: Int, attempt: Int)           // one accepted slot; authored: attempt = search
        case compiled(band: Int, rejections: [String: Int])       // one whole band
    }

    static func carrier(width: Int, height: Int, cuts: [Int]) -> AuroraGeodeLevel?
    static func draft(_ shape: AuroraGeodeBandShape, random: inout SeededRandom)
        -> Result<GeodeDraft, CurriculumRejection>                              // "shape", "invalidLevel"
    static func shell(_ draft: GeodeDraft, locked: [Int]) -> AuroraGeodeLevel?  // start hidden, shell targets
    static func targets(of draft: GeodeDraft) -> [Int]?                         // the hidden setting's aurora
    static func started(_ draft: GeodeDraft, locked: [Int], walk: ClosedRange<Int>, random: inout SeededRandom)
        -> Result<AuroraGeodeSetting, CurriculumRejection>                      // "walk"
    static func keyLevel(_ draft: GeodeDraft, locked: [Int], start: AuroraGeodeSetting, targets: [Int])
        -> Result<AuroraGeodeLevel, CurriculumRejection>                        // "invalidLevel"
    static func lowerBound(_ level: AuroraGeodeLevel, hidden: AuroraGeodeSetting) -> Int
    static func accept(_ level: AuroraGeodeLevel, hidden: AuroraGeodeSetting, moves: ClosedRange<Int>, slack: Int,
                       onSolve: (AuroraGeodeSolverResult) -> Void) -> Result<AuroraGeodeWitness, CurriculumRejection>
    static func finish(_ level: AuroraGeodeLevel, hidden: AuroraGeodeSetting, shape: AuroraGeodeBandShape, band: Int,
                       seen: Set<String>, goals: [String: Int], onSolve: (AuroraGeodeSolverResult) -> Void)
        -> Result<Finished, CurriculumRejection>    // outOfBand, acceptance, untaught, duplicate, repeatGoal
    static func candidate(_ shape: AuroraGeodeBandShape, band: Int, random: inout SeededRandom, seen: Set<String>,
                          goals: [String: Int], observe: Observer) -> Candidate
    static func introduction(of idea: AuroraGeodeIdea) -> Int                   // the band index that introduces it
    static func image(_ level: AuroraGeodeLevel, under symmetry: GridSymmetry, relabeling: [Int])
        -> AuroraGeodeLevel?                                                    // id "ag-key", budget 40
    static func seenKeys(of entry: Entry) -> [String]                           // geometry key, "ag-key" fingerprint
    static func rebuilt(_ level: AuroraGeodeLevel, id: String, budget: Int) -> AuroraGeodeLevel?

    static func checkAuthored(_ recipe: AuroraGeodeRecipe, index: Int, manifest: Manifest, seen: inout Set<String>,
                              goals: inout [String: Int], observe: Observer)
        throws(AuroraGeodeCurriculumError) -> Accepted
    static func authoredSlots(_ manifest: Manifest, band: Int, observe: Observer)
        throws(AuroraGeodeCurriculumError) -> [Entry]                           // both, at their stored indices
    static func compile(_ manifest: Manifest, observe: Observer)
        throws(AuroraGeodeCurriculumError) -> AuroraGeodeCurriculum
    static func compileDetailed(_ manifest: Manifest, band: Int, observe: Observer)
        throws(AuroraGeodeCurriculumError) -> (entries: [Entry], rejections: [String: Int])
    static func compileSlot(_ manifest: Manifest, band: Int, slot: Int, seen: Set<String>, goals: [String: Int],
                            observe: Observer) throws(AuroraGeodeCurriculumError) -> Entry
    static func placed(_ entry: Entry, manifest: Manifest, index: Int)
        throws(AuroraGeodeCurriculumError) -> Entry
    static func entry(_ manifest: Manifest, index: Int, accepted: Accepted, varieties: [LevelVariety])
        throws(AuroraGeodeCurriculumError) -> Entry
    static func varieties(_ manifest: Manifest) -> [LevelVariety]
}
```

Internal names of the installed file beyond this block: the constants `carrierID` ("ag-shell"), `trekSteps` 4,
`trioSources` 3 and `wideSide` 8, `factorial(_:)`, `maskBit(facet:band:)`, `fans(_:x:y:)` (the eight fan masks of a
point), `isOnePlacement(_:witness:wanted:)` and `placement(of:in:)`. The order rule of the repair, `separator`, and the
compass map, `compassImages`, are private.

- The public `compile`, `compileBand`, `compileSlot` and `accept` call the internal forms with empty closures. The
  compiler reads no clock: the write path and the tests take times in their own `observe` closure.
- **Figures of a band.** Attempts = the sum of `attempt` + 1 over the `filled` events of slots 2 … 19; solves and work
  from `solved`; `exits` from `counted`; rejections from `compiled`.
- **Assembly.** The check closure of `CurriculumBandAssembly.assemble` calls `checkAuthored` with the helper's `inout`
  seen set and the band's goal counts, which it raises itself; the candidate closure counts the attempts of its slot,
  stamps an accepted value with `placed(slot:attempt:)` and raises the goal count. `candidate` returns slot and attempt
  0, `order` = moves and the "ag-key" fingerprint. `finish` computes each key once.
- **Recompile inputs.** A test builds `seen` from `seenKeys(of:)` and `goals` from `goalKey(entry.level)` over the
  band's authored entries and its generated entries of lower `slot`.
- `introduction(of:)` gives turn and spill 0, twin and anchor 1, bevel and prism 2, trio and overlap 3, wide and trek 4.
  `CurriculumIdeas.isTaught` reads it, not the shapes' `ideas`, which are the band's label; a test holds both equal for
  the standard manifest.

## Seeds

| Use | Seed |
|---|---|
| Authored recipe i, search k | `derive(derive(S, 1000 + i), k)` |
| Generated slot s of band b, attempt k | `derive(derive(S, 20 · b + s), k)` (the shared filler's) |
| Probe of band b (0-based), attempt k | `derive(0x2303 ^ b, k)` (tests only) |

## Draw order of one attempt (normative)

1. width, height: `random.int(shape.sides)` each.
2. Cuts NE, NW, SW, SE: `random.int(0 … min(mostCut, min(w, h) − 2))` each.
3. Carrier level (id "ag-shell"): one source at (w / 2, h / 2) aimed 0, targets `[1, 0, 0, 0, 0, 0, 0, 0]`, budget 1.
   Refused → `shape`.
4. Source count: `random.int(shape.sources)`. Fewer interior points → `invalidLevel`.
5. Per source: index into the points left (`interior` order, the point removed), then aim `random.int(0 … 7)`.
6. Pre-lock count: `random.int(shape.prelocked)`; per lock an index into the unlocked sources in ascending order. Locks
   are then sorted.
7. After the repair: walk length `random.int(shape.walk)`, then the draws of `PuzzleWalk.walk`.

Every draw is taken even when its range has one value. `SeededRandom` counts no draws: a test of n draws compares the
generator after the call with a second one of the same seed after n calls of `next()` (one `int(_:)` takes one unless
its value is rejected, which happens on none of the fixtures).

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
count and then `level.fingerprint` (id "ag-key"). An authored check throws `recipe(index:reason: "idea")` when the
level lacks its idea or, at position 0, uses the idea of the band's position-1 recipe (the "second idea"); a rejected
candidate throws with its own reason. `CurriculumBandAssembly.joinBands` compares the geometry key alone across bands:
equal "ag-key" fingerprints imply equal keys. Then ids `ag-001` … `ag-100`, budgets moves + slack, world and tier, and
the variety of `LevelVarietyPlanner.planCurriculum` (scope "r03-g23") are set. A failure returns no entries.

## Key and goal

- An image maps the crystal by one of eight `GridSymmetry` cases on a `CellGrid` of (height + 1) × (width + 1) lattice
  points; the four row-column swaps use `transposedImage(of:under:)`. A compass direction maps as the sum of its axis
  steps' `stepImage`. Reflections reverse band order (bits 0 and 2 exchange).
- `geometryKey`: least fingerprint over 8 · n! images with id "ag-key" and budget 40, through
  `CanonicalJSON.leastFingerprint`.
- `goalKey`: least fingerprint over the 8 images' (width, height, cuts, targets, locked sources sorted by x, y, aim,
  free count). The start of a free source is not part of it.
- At most 48 images per level (n ≤ 3). An image the loader refuses is skipped; for a valid level none is.

## Fixtures

Values of the lead's model, computed with the unchanged model (tasks and analyze, 2026-12-26). The installed tests
assert them and pass (`host-core-r3`, `probe-full`). `S` is the standard seed, k an attempt, "slot" a band position,
bands count from 1.

| Fixture | Data | Expected |
|---|---|---|
| Standard manifest | id "aurora-geode", seed `0x0000c05be896f1c7` | the digest of catalog-resource.md §Digest |
| First draft, band 1 | slot 2, k 0: seed `c54104b5f3a06667` | 7 × 4, no cut, hidden `2.1/7`; targets 4,0,0,0,0,0,3,0; 10 draws; `ambiguous` (counterexample 2a, 15 placements) |
| First draft, band 2 | seed `f3fba274a9228a28` | 5 × 6, no cut, hidden `4.4/7,3.3/1`; targets 7,0,4,0,0,0,1,0; 12 draws; `ambiguous` |
| First draft, band 3 | seed `aba65b6f1fa24cea` | 7 × 7, cuts 0,0,0,0, hidden `1.6/3,5.1/0`; targets 6,0,3,0,6,0,1,0; 12 draws; `ambiguous` |
| First draft, band 4 | seed `cff53580033ed257` | 5 × 5, cuts 2,2,1,2, hidden `1.2/7,2.4/3,1.3/4`, s2 pre-locked; targets 4,0,1,7,6,1,3,6; 15 draft draws; repair locks s1; walked start `2.3/0,2.4/3,1.3/4`; 20 draws; `outOfBand` |
| First draft, band 5 | seed `0a75fb86aae5e78b` | 7 × 8, cuts 0,1,2,1, hidden `5.3/3,4.7/0,4.1/4`, s0 pre-locked; targets 3,0,5,2,5,2,4,0; 15 draws; `ambiguous` |
| Counterexample 1 | `r03-g23-cx-detour`, `r03-g23-fx-small` | 6 settings, 3 placements; 2 settings, 1 placement (accepted as unique) |
| Counterexample 2b | band 4, slot 2, k 3 | 107 placements; competitor `2.1/4,4.2/4`; s0 leaves 6 others, s2 26; s0 locked; 7 remain; `ambiguous` |
| Counterexample 3a | band 3, slot 2, k 8 | walk ends at `1.3/5,3.2/2`, lower bound 2: `outOfBand` |
| Counterexample 3b | band 1, slot 2, k 441 | walk ends at `1.3/4`, which solves: `invalidLevel` |
| Counterexample 3c | `r03-g23-cx-flag` | solved in 2 edits, flagged: `unverified` |
| ag-062 copies | `mirrorColumns`; `transpose`; sources relabeled 2, 0, 1 | same geometry and goal key, new fingerprint; band index 3 `duplicate`, band index 2 `untaught`; band index 3 with an empty seen set accepted |
| ag-063 mirrored | `mirrorColumns`, as ag-064 | target `4.2/4,1.3/5,3.4/1`, 4 moves, contrast s0 turn 0 `dark:2.0` (the mirrored original contrast would be s0 turn 3) |
| `duplicate` in the compile | band 2, slot 11, k 0 | `duplicate`; the catalog's only one |
| `repeatGoal` in the compile | band 1: slot 4 k 5; slot 9 k 8; slot 12 k 4 and 35; slot 15 k 13 | the five `repeatGoal` refusals |
| Unfillable band | standard manifest with band 1's attempts set to 1 | `exhausted(band: 0, level: 2, rejections: ["ambiguous": 1])` |
| Recipe 0, idea rule | search 7 instead of 149 | an accepted level using turn and spill: `recipe(index: 0, reason: "idea")` |
| Recipe 0, rejected | search 0 instead of 149 | `recipe(index: 0, reason: "ambiguous")` |
| Seed + 1 | seed `0x0000c05be896f1c8`, band 1, slot 2, empty seen set and goals | accepted at k 0, target `2.2/6` (standard seed: k 4); the standard recipe 0 is `ambiguous` there, so a whole compile throws |
| Goals | the catalog | distinct goals per band 16, 19, 20, 20, 20; 95 in all; most 2 |

The probe draws attempt k of band index b from `derive(0x2303 ^ b, k)` with empty seen set and goals. CI mode runs 100
attempts per band, one case per band:

| Band | CI mode, attempts 0 … 99 |
|---|---|
| 1 | accepted 12; ambiguous 87, outOfBand 1 |
| 2 | accepted 12; ambiguous 83, outOfBand 4, untaught 1 |
| 3 | accepted 12; ambiguous 57, outOfBand 28, untaught 3 |
| 4 | accepted 6; ambiguous 46, invalidLevel 1, outOfBand 33, shape 14 |
| 5 | accepted 1; ambiguous 78, outOfBand 21 |

Full mode (`VC_PROBE_FULL=1`) runs 1,000 attempts per band in the ten `ProbeRange` cases below, because whole bands 3, 4
and 5 pass 10 s serial (19.3, 10.6 and 11.5 s in a scratch run). Seconds are that run's (debug, serial, loaded machine);
the installed probe prints no seconds per case, so they are not measured on the installed code. All ten counts were
reproduced (`probe-full`):

| Case | Band | Attempts | Expected | Seconds |
|---|---|---|---|---|
| 1 | 1 | 0 … 999 | accepted 92; ambiguous 900, invalidLevel 3, outOfBand 5 | 1.9 |
| 2 | 2 | 0 … 999 | accepted 57; ambiguous 885, outOfBand 45, untaught 13 | 4.2 |
| 3 | 3 | 0 … 249 | accepted 30; ambiguous 146, invalidLevel 1, outOfBand 65, untaught 8 | 5.1 |
| 4 | 3 | 250 … 499 | accepted 18; ambiguous 159, invalidLevel 4, outOfBand 68, untaught 1 | 3.2 |
| 5 | 3 | 500 … 749 | accepted 29; ambiguous 148, outOfBand 69, untaught 4 | 6.6 |
| 6 | 3 | 750 … 999 | accepted 22; ambiguous 167, invalidLevel 2, outOfBand 53, untaught 6 | 4.4 |
| 7 | 4 | 0 … 499 | accepted 21; ambiguous 253, invalidLevel 7, outOfBand 159, shape 60 | 5.6 |
| 8 | 4 | 500 … 999 | accepted 17; ambiguous 265, invalidLevel 3, outOfBand 154, shape 59, untaught 2 | 5.0 |
| 9 | 5 | 0 … 499 | accepted 8; ambiguous 364, invalidLevel 4, outOfBand 124 | 8.0 |
| 10 | 5 | 500 … 999 | accepted 6; ambiguous 384, invalidLevel 1, outOfBand 109 | 3.5 |

Bands 3, 4 and 5 sum to accepted 99, 38 and 14; ambiguous 620, 518, 748; invalidLevel 7, 10, 5; outOfBand 255, 313, 233;
shape 0, 119, 0; untaught 19, 2, 0.

## Tests (`AuroraGeodeCompilerTests`, `AuroraGeodeRecompileTests`)

The counter's and the repair's tests, counterexamples 2a and 2b among them, are listed in placement-counter.md §Tests.

| Test | Checks |
|---|---|
| `carrierExistsExactlyWhenEverySideIsLeft` | widths and heights 4 … 10, 21,412 cut sets with a carrier |
| `draftFollowsTheDrawOrder` | the five first drafts of §Fixtures: every field and the number of draws |
| `imagesPreserveSolving` | eight images of ag-041, ag-062 and ag-081 keep `aurora` = targets for the mapped target |
| `mirroredAndRelabeledCopiesAreRefused` | ag-062 through `finish`: `duplicate` at band index 3, `untaught` at 2 |
| `counterexample3a`, `counterexample3b`, `counterexample3c` | the spec's three cases with their stated numbers |
| `committedFixturesFollowThePlacementRule` | fx-small accepted as one placement, cx-detour 3 placements |
| `unfillableBandNamesItsCounts` | attempts 1 → `exhausted` with the counts of §Fixtures |
| `constantsAreTheContracts`, `rebuiltChangesOnlyIdAndBudget`, `aSolvingStartIsAnInvalidLevel` | the fixed values; id and budget only; `keyLevel` refuses a solving start |
| `aDraftWithoutASideIsRefusedAsShape` | 14 of the first 100 probe attempts of band index 3, six draws each |
| `theFirstDraftOfBandFourWalksToItsStart` | sources 1 and 2 locked (one of them by the repair), 5 draws of the walk, start `2.3/0,2.4/3,1.3/4`, lower bound 2 |
| `acceptanceChecksUniquenessMovesAndBudget` | `ambiguous`, `outOfBand`, `overBudget`, a stranded and an unsolvable level both `unsolvable` |
| `recipesGiveTheStatedLevels` | ag-062 and ag-081 from their recipes |
| `keysAreEqualUnderEverySymmetryAndRelabeling`, `keysTellLevelsApart` | 48 images each of ag-062 and ag-081 with one key and one goal; other starts, locks and levels differ |
| `lowerBoundTakesTheBestRelabeling`, `ideasFollowTheirConditions`, `introductionsAreTheShapesNewIdeas` | swapped sources; each idea on one level and off another (14 levels); bands of the ideas |
| `aThirdLevelOfOneGoalIsRefused`, `bandReportsItsFiguresAndRefusals` | `repeatGoal` after `duplicate`; the compile of band indices 0 and 1 with its figures and the six refusals of §Fixtures |
| `badRecipesAreRefused`, `bandsAndSlotsOutsideTheirRangeAreRefused` | recipe 0 at search 7 and 0; bands −1 and 5, slots −1, 0, 1 and 20 |
| `rangesCoverEverySlotOnce` (recompile suite) | the 8 ranges hold each of the 100 slots once and 110 solves |
| `recompileMatchesTheResource(range)` | 8 ranges; whole-entry bytes; every `SolveRecord` agrees; the case's number of solves |

The bytes are compared on the host (`recompile-measure`, `host-core-r3`) and on iOS 27.2 (after core-27) alike.

Each recompile case asserts its number of solves (accepted slots plus refused solves) as a model literal: 25, 21, 24,
20 for bands 1 … 4 and 7, 5, 5, 3 for the four ranges of band 5, 110 in all. No sum over cases is taken, since
parallel cases share no state.
