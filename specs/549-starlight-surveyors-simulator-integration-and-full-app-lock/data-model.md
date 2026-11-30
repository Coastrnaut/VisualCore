# Data model: R02-G25-09

| Entity | Fields | Rules |
|---|---|---|
| Schema-1 example | `{level: 1, records}`: begin, tutorial dismissal, `turn (x, −1)` (x 47 → 46); seed 3_549 | 1 → 3 |
| Schema-1 restore | no won level, frontier 1, campaign, tutorial `aim` (no key), sound off, 8 of 9 left | playing |
| Schema-2 example | `{level, mode, progress, records, tutorial}`: campaign, tutorial done, frontier 2 | 2 → 3 |
| Schema-2 result | level 1: 4 actions spent (certified length 3 + 1), 2 stars, no trace | unverified, no replay |
| Control identifier | `experience.r02-g25.starlight-surveyors.<name>` for each listed name | unique |
| Identifier count | 57: 44 literal once (incl. `target`), `failure` twice (exclusive), 12 from 4 templates over x, y, z | pinned |
| Interface chunk `h4` | `STSPlayUITests` (2 tests), `STSReplayUITests` (1 test) | serial; < 90 s + setup |
| Level 1 constants | budget 9; certified length 3; trace length 5; turnable x, z; 1 checkpoint; tutorial | = Core |
| Level 1 values | x "235°" → "240°"; z "280°" → "275°"; zoom "2.5×, setting 2 of 2" → "2×, setting 1 of 2" | pinned |
| Level 1 plan | Turn X +, Turn Z −, Zoom − (9 → 8 → 7 → 6), Lock ("1 of 1 checkpoints locked"), Commit | "Won" |
