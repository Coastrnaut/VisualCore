# Data model: R03-G14-03 — Surface Sonata curriculum

| Entity | Fields | Rules |
|---|---|---|
| `SonataIdea` | `settle`, `wrap`, `stop`, `pinned`, `pair`, `chorus`, `wide`, `teeter`, `trio`, `clash` | introduced in bands 1, 1, 2, 2, 3, 3, 4, 4, 5, 5; use as in spec §Ideas |
| `SonataRecipe` | amplitudes, pinned, target, beads, cradleStarts, cradleLengths, start, slack, idea?, note? | pinned start = target; builds a level R03-G14-01 accepts; target solves; turnable amplitudes distinct; slack 0 … 10; note 1 … 80 characters |
| `SonataBandShape` | name, patches, turnable, beads, mostBeads, cradleLengths, frequencyShift, moves, slack, ideas, attempts | ranges within R03-G14-01; moves within 1 … 27; attempts 1 … 10,000 |
| `SonataCurriculumManifest` | id, seed, shapes (5), authored (10) | standard: "surface-sonata", 0x0000ee33507247b6 |
| `SonataCurriculumEntry` | index, band, world, tier, slot, attempt, authored, level, target, turns, moveCount, solutionCount, work, repairs, contrast?, idea?, note?, palette, variety | world = index / 10 + 1, tier = world; moveCount = turns.count; budget = moveCount + slack |
| `SonataCurriculumError` | manifest, shape(band:reason:), recipe(index:reason:), exhausted(band:level:rejections:), schema, digest, resource | reason code "r3-g14.curriculum" |
| `SurfaceSonataCurriculum` | id, seed, entries (100), rejections | digest over `<fingerprint> <moveCount> <target.line>` per entry |
| `CyclicProfile.rests` (VisualCoreMath) | function | rest per index, nil where teetering |
| `CurriculumSlotFill` (VisualCoreSimulation) | candidate, attempt, rejections | one filler position |

State transitions: none (immutable values). The candidate pipeline: draft → repaired → started → level → accepted →
taught → unseen → entry; each arrow may reject with the reason of spec clarify Q2.
