# Data model: R03-G23-03

All types are installed (commit `7498771c0`), `public`, `Sendable`, `Equatable`, in `AuroraGeodeCore`, unless marked
existing or internal.
"Band" is 0-based in code and 1-based in prose tables of the spec.

## AuroraGeodeIdea (String enum, `Codable`, `CaseIterable`)

`turn`, `spill`, `twin`, `anchor`, `bevel`, `prism`, `trio`, `overlap`, `wide`, `trek`; introduced two per band in
this order (bands 0 … 4) by the compiler's `introduction(of:)`; a shape's `ideas` label its band and decide nothing.
Use conditions: spec §Ideas; the code asks for two or more free sources (`twin`) and three or more sources (`trio`),
which is the same thing for every standard shape.

## AuroraGeodeBandShape

| Field | Type | Check, reason = field name |
|---|---|---|
| `name` | String | 1 … 32 characters |
| `sides` | ClosedRange<Int> | within 4 … 10 (`minSide`, `maxSide`, existing) |
| `mostCut` | Int | 0 … `sides.lowerBound` − 2 |
| `sources` | ClosedRange<Int> | within 1 … 4 (`maxSources`, existing) |
| `prelocked` | ClosedRange<Int> | within 0 … `sources.lowerBound` − 1, and `sources.upperBound` − `prelocked.lowerBound` ≤ 2 |
| `mostLocked` | Int | `prelocked.upperBound` … `sources.lowerBound` − 1 |
| `walk` | ClosedRange<Int> | within 1 … 40 |
| `moves` | ClosedRange<Int> | within 1 … 40 |
| `slack` | Int | 0 … 10, and `moves.upperBound` + `slack` ≤ 40 |
| `attempts` | Int | 1 … 10,000 |
| `ideas` | Set<AuroraGeodeIdea> | not empty |

Fields are checked in this order. The free-source bound is FR-R03G2303-003.

## AuroraGeodeRecipe

`band`, `position`, `idea`, `note`, `search`. Checks in order: band = index / 2 ("band"); position = index mod 2
("position"); note 1 … 80 characters ("note"); search 0 … 9,999 ("search"). A recipe carries no level.

## AuroraGeodeCurriculumManifest

`id` (slug of at most 64 characters), `seed` (UInt64), `shapes` (5), `authored` (10). Constants: `perBand` 20,
`authoredPerBand` 2, `bandCount` 5, `maxNoteLength` 80, `maxIDLength` 64; internal `keyID` "ag-key", `keyBudget` =
`AuroraGeodeLevel.maxBudget`, `standardID`, `standardSeed`, `maxNameLength` 32, `maxFreeSources` 2 and the bounds of the
field checks. The throwing initialiser checks id, then calls `CurriculumManifestCheck.validate`
(existing): counts of shapes and recipes, each shape, each recipe. `standard`: id "aurora-geode", seed
0x0000c05be896f1c7, the shapes of spec §Band shapes, the recipes of `AuroraGeodeCurriculum+Authored.swift` with search
indices 149, 3, 39, 7, 4, 66, 47, 100, 657, 3.

## AuroraGeodeCurriculumError (`ReasonCodedError`, `CurriculumFillFailure`, `CurriculumStoreFailure`)

| Case | Meaning |
|---|---|
| `manifest(String)` | id, or the number of shapes or recipes |
| `shape(band: Int, reason: String)` | the first bad field of a band; from the compiler also "band", "position" and "level" (the last cannot fire) |
| `recipe(index: Int, reason: String)` | a bad recipe field, "idea", or the rejection reason of its level |
| `exhausted(band: Int, level: Int, rejections: [String: Int])` | a slot without an accepted attempt |
| `schema(Int)` | another stored schema |
| `digest` | recomputed digest differs |
| `resource` | every other refusal of stored bytes |

`reasonCode` is "r3-g23.curriculum" for every case.

## Rejection reasons of a candidate, in the order they can arise

`shape` (carrier refused), `invalidLevel` (too few points, every source pre-locked, a level refused, start solved),
`targetFails` (the hidden placement is not among the counted ones; cannot fire), `ambiguous`, `walk` (cannot fire),
`outOfBand` (lower bound or move count), the other reasons of `CurriculumAcceptance` (existing: `trivial`, `unsolvable`,
`undecided`, `uncertified`, `ambiguous`, `targetFails`, `outOfBand`, `overBudget`, `noContrast`, `unverified`),
`untaught`, `duplicate`, `repeatGoal`.

## AuroraGeodeCurriculumEntry

| Field | Type | Meaning |
|---|---|---|
| `index` | Int | 0 … 99 |
| `band` | Int | index / 20 |
| `world`, `tier` | Int | index / 10 + 1 (equal) |
| `slot` | Int | 0 or 1 authored; filler position 2 … 19 generated |
| `attempt` | Int | accepted attempt (authored: the search index) |
| `authored` | Bool | index mod 20 < 2 |
| `level` | AuroraGeodeLevel (existing) | id "ag-NNN", budget moves + slack |
| `target` | AuroraGeodeSetting (existing) | the witness target |
| `moves` | [AuroraGeodeEdit] (existing) | the witness edits |
| `moveCount` | Int | number of edits |
| `solutionCount` | Int | f!: 1 or 2 |
| `work` | Int | solver work |
| `repairs` | Int | locks the repair added |
| `contrast` | AuroraGeodeContrast (existing) | the solver's contrast: the first legal edit that breaks the target, and its judgement |
| `idea`, `note` | optional | present exactly when authored |
| `palette` | String | one of the five palettes |
| `variety` | [String: Double] | `causticGlow`, `facetSheen`, `shimmerPace` |

The hidden placement and the witness target are the same placement; with two free sources they may be swapped. The
**witness target** is stored, as its `line` enters the digest.

## AuroraGeodeCurriculum

`id`, `seed`, `entries` (100, band order; within a band authored first, then generated by move count and
`fingerprint`), `rejections` (sums over the five bands), `digest`. `schema` 1; `resourceName` "AuroraGeodeCurriculum".

## Internal types of the compiler

`GeodeDraft`, `Finished`, `Accepted`, `SolveRecord` and `Event` are declared in contracts/compiler.md
§Internal surface, `PlacementCount` and `Repaired` in contracts/placement-counter.md, `StoredEntry`, `StoredContrast`
and `Refusal` in contracts/catalog-resource.md. The private `GoalImage` is what the goal key hashes. A `SolveRecord`
holds the placements counted, the free sources and the solver's `solutionCount` and work of one solve; the public
functions pass an empty observer.

## Maxima handed to the scene gates

Sides at most 8, 8 facets, 3 sources (9 band beams), 2 free sources, 6 moves, budget 8, 40 interior points (model).

## State transitions

None: entries are immutable. Play state is `AuroraGeodePlay` (existing).
