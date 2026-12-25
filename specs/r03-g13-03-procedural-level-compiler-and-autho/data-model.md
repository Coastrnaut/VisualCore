# Data model: R03-G13-03 — Spectrum Garden curriculum

| Entity | Fields | Rules |
|---|---|---|
| `GardenIdea` | `bloom`, `wrap`, `shared`, `stray`, `pane`, `pinned`, `triple`, `hub`, `aimed`, `crowd` | introduced in bands 1, 1, 2, 2, 3, 3, 4, 4, 5, 5; use as in spec §Ideas |
| `GardenRecipe` | rows, columns, lamps, flowers, pinned, panes (transfers in pair order), target (one hue per lamp), unmarkedBlooms (one per unmarked flower, in flower order), pattern, start (one hue per lamp), slack, idea?, note? | marked blooms = target mixes; unmarked blooms ≠ target mix; pinned start = target; builds a level R03-G13-01 accepts; slack 0 … 10; note 1 … 80 characters |
| `GardenBoardSize` | rows, columns | each 2 … 6 |
| `GardenBandShape` | name, sizes, turnable, pinned, flowers, marked, drawsTransfers, moves, slack, ideas, attempts | ranges within R03-G13-01; turnable within 1 … 5; moves within 1 … 56; attempts 1 … 10,000 |
| `GardenCurriculumManifest` | id, seed, shapes (5), authored (10) | standard: "spectrum-garden", 0x00000d20d4eac3c6 |
| `GardenCurriculumEntry` | index, band, world, tier, authored, level, target, turns, moveCount, solutionCount, work, contrast?, idea?, note?, palette, variety | world = index / 10 + 1, tier = world; moveCount = turns.count; budget = moveCount + slack |
| `GardenCurriculumError` | manifest, shape(band:reason:), recipe(index:reason:), exhausted(band:level:rejections:), schema, digest, resource | reason code "r3-g13.curriculum" |
| `SpectrumGardenCurriculum` | id, seed, entries (100), rejections | digest over `<fingerprint> <moveCount> <target.line>` per entry |
| `ModularRank` (VisualCoreMath) | namespace | `rank(_:modulo:)`, `columnsIndependent(_:modulo:)` |
| `CellGrid` transposed (VisualCoreMath) | `transposed`, `transposedImage(of:under:)` | the four row–column swapping symmetries |

State transitions: none (immutable values). The candidate pipeline: draft → repaired → started → level → accepted →
taught → unseen → entry; each arrow may reject with the reason of the plan's architecture.
