# Data model: R03-G15-03 — Interference Orchard curriculum

| Entity | Fields | Rules |
|---|---|---|
| `OrchardIdea` | `light`, `wrap`, `power`, `pinned`, `pair`, `dormant`, `scorch`, `wake`, `trio`, `crowd` | introduced in bands 1, 1, 2, 2, 3, 3, 4, 4, 5, 5; use as in spec §Ideas |
| `OrchardRecipe` | width, height, waveNumber, lightThreshold, scorchCap, emitterCells, pinned, target, spotCells, growth, start, slack, idea?, note? | pinned start = target; turnable target powers 1 … 3 (`silent`); builds a level R03-G15-01 accepts; target solves; slack 0 … 10; note 1 … 80 characters |
| `OrchardBandShape` | name, sides, emitters, turnable, waveNumbers, spots, mostSpots, dormant, powerShift, moves, slack, ideas, attempts | ranges within R03-G15-01; turnable ≤ emitters.lowerBound; moves within 1 … 27; attempts 1 … 10,000 |
| `OrchardCurriculumManifest` | id, seed, shapes (5), authored (10) | standard: "interference-orchard", 0x00003e65615476de |
| `OrchardCurriculumEntry` | index, band, world, tier, slot, attempt, authored, level, target, turns, moveCount, solutionCount, work, repairs, contrast?, idea?, note?, palette, variety | world = index / 10 + 1, tier = world; moveCount = turns.count; budget = moveCount + slack |
| `OrchardCurriculumError` | manifest, shape(band:reason:), recipe(index:reason:), exhausted(band:level:rejections:), schema, digest, resource | reason code "r3-g15.curriculum" |
| `InterferenceOrchardCurriculum` | id, seed, entries (100), rejections | digest over `<fingerprint> <moveCount> <target.line>` per entry |

State transitions: none (immutable values). The candidate pipeline: draft → repaired → started → level → accepted →
taught → unseen → entry; each arrow may reject with the reasons of spec clarify Q2.
