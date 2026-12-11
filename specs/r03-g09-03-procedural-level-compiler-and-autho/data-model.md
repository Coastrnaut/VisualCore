# Data model: R03-G09-03

| Entity | Fields | Rules |
|---|---|---|
| CurriculumDraw (shared) | start(target, sizes, halfWidths, moves, tries, random, distance, solves); competitor(goal, solutions) | nil before any draw on bad input; skip equal, then solving, then distance nil or outside moves; first other solution |
| PolarIdea | twistDial, amplitudeDial, petalDial, shard, twoModes, fixedLens, twinTwists, threeModes, fourModes, practice | introduced in bands 1, 1, 2, 2, 3, 3, 4, 4, 5; `practice` a tag only |
| PolarRecipe | base, lenses (start values, allowed lists, twist flags), gates, shards, target, slack, idea?, note? | the level initializer validates; target a board that solves; start ≠ target; note 1 … 80 characters |
| PolarBandShape | name, lenses, dials, twistDials, kinds, listSizes, maxAmplitude, shards, halfWidth, moves, slack, attempts | spec band table; attempts 1 … 10,000; moves within 1 … 32; slack 0 … 10 |
| PolarCurriculumManifest | id, seed, shapes (5), authored (10) | slug id of 1 … 64; perBand 20; 2 authored per band |
| PolarCurriculumEntry | index, band, world, tier, authored, level, target, moves, moveCount, changedVariables, solutionCount, work, contrast?, idea?, note?, palette, variety | solutionCount 1; moveCount = moves.count ≤ budget; world = index / 10 + 1; tier = world |
| PolarCurriculum | id, seed, entries (100), rejections | digest per spec clarification 4; schema 1 resource |
| PolarCurriculumError | manifest, shape, recipe, exhausted, schema, digest, resource | reason code "r3-g09.curriculum" |

Standard shapes (spec band table; the probe may only narrow them):

| Band | name | lenses | dials | twistDials | kinds | listSizes | maxAmplitude | shards | halfWidth | moves | slack |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | first-twist | 1…1 | 1…1 | 1 | amplitude, twist | 2…4 | 4 | 0…0 | 0…3 | 1…3 | 4 |
| 2 | petals-and-shards | 1…1 | 2…2 | 1 | all | 2…3 | 4 | 1…3 | 0…3 | 2…5 | 3 |
| 3 | two-lenses | 2…2 | 2…3 | 1 | all | 2…3 | 4 | 1…4 | 0…3 | 3…7 | 3 |
| 4 | twin-twists | 2…3 | 3…3 | 2 | all | 2…3 | 4 | 2…6 | 0…3 | 4…9 | 2 |
| 5 | four-lenses | 3…4 | 3…4 | 2 | all | 2…3 | 3 | 2…8 | 0…3 | 5…12 | 2 |

Attempts 2,000 per level in every band (tuned after the first compile if needed, never above 10,000). Names are
proposals.

State: none; every value is immutable. Rejection reasons: `noCandidate`, `invalidLevel`, `targetFails`, `trivial`,
`unsolvable`, `undecided`, `uncertified`, `ambiguous`, `outOfBand`, `overBudget`, `noContrast`, `unverified`,
`duplicate`, `untaught`. Idea use and introduction: [contracts/curriculum.md](contracts/curriculum.md).

Stored entry (schema 1, sorted keys): `authored`, `band`, `changedVariables`, `contrast` ({`move`: [control,
direction], `reason`: judgement text}; absent when nil), `idea` and `note` (absent when nil), `index`, `level` (the
level's canonical JSON object), `moveCount`, `moves` ([control, direction] rows, control "lens<i>.<dial>"),
`palette`, `solutionCount`, `target` ({amplitudes, petals, twists}), `tier`, `variety`, `work`, `world`.
