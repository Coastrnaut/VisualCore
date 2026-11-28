# Data model: R02-G22-09

| Entity | Fields | Rules |
|---|---|---|
| Schema-1 example | `{level: 1, records}`: a nutrient on site (6, 1), playing, not won; seed 2_519 | 1 → 3; nutrient kept |
| Schema-2 example | `{level, mode, progress, records, tutorial}`: campaign, tutorial done, frontier 2 | 2 → 3 |
| Schema-2 result | level 1: 2 actions spent (certified 1 + 1), 2 stars, no trace | kept, unverified |
| Control identifier | `experience.r02-g22.mycelium-architect.<name>` in `MyceliumArchitectControls.identifierNames` | unique, once |
| Identifier count | 56: the 55 of features 513 … 517 plus `explanation` (feature 519) | pinned |
| Interface chunk `e4` | `MYCPlayUITests` (2 tests), `MYCReplayUITests` (1 test) | serial; < 90 s + setup |
| Level 1 constants | `root.seed [2]` (east, 3 of 8), run; budget 9; tutorial | = Core |
