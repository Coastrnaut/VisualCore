# Data model: R03-G12-03 — Neon Mosaic Route curriculum

| Entity | Fields | Rules |
|---|---|---|
| `MosaicIdea` | `swap`, `pin`, `wall`, `stride`, `echo`, `backward`, `bigBoard`, `crowd`, `maze`, `practice` | introduced in bands 1, 1, 2, 2, 3, 3, 4, 4, 5; `practice` a tag only |
| `MosaicRecipe` | rows, columns, walls, delta, source, target (one hue per open square), pinned, start (one hue per open square), slack, idea?, note? | builds a level (start as hues) that R03-G12-01 accepts; target solves (`physicalJudge`); start a permutation of the movable target hues with pins equal; slack 0 … 10; note 1 … 80 characters |
| `MosaicBoardSize` | rows, columns | each 2 … 6 |
| `MosaicBandShape` | name, sizes, walls, deltas, movable, extraPins, arrangements, walk, moves, slack, ideas, attempts | ranges within the R03-G12-01 limits; deltas strictly ascending within 1 … 11; arrangements 1 … 1,000,000; walk within 1 … 60; moves within 1 … 50; attempts 1 … 10,000; no `practice` in ideas |
| `MosaicCurriculumManifest` | id, seed, shapes (5), authored (10) | id a slug of at most 64 characters; standard: "neon-mosaic-route", 0x0000c20858c7204b |
| `MosaicCurriculumEntry` | index, band, world, tier, authored, level, target, swaps, swapCount, solutionCount, work, states, contrast?, idea?, note?, palette, variety | world = index / 10 + 1, tier = world; swapCount = swaps.count; budget = swapCount + slack |
| `MosaicCurriculumError` | manifest, shape(band:reason:), recipe(index:reason:), exhausted(band:level:rejections:), schema, digest, resource | reason code "r3-g12.curriculum" |
| `NeonMosaicRouteCurriculum` | id, seed, entries (100), rejections | digest over `<fingerprint> <swapCount> <target.line>` per entry |
| `GridSymmetry` (VisualCoreMath) | 8 cases | `CellGrid.symmetries`: 8 on a square grid, else `identity`, `halfTurn`, `mirrorRows`, `mirrorColumns` |

State transitions: none (immutable values). The candidate pipeline: draft → repaired → walked → level → accepted →
taught → unseen → entry; each arrow may reject with the reason of the plan's architecture.
