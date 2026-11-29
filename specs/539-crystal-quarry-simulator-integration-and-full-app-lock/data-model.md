# Data model: R02-G24-09

| Entity | Fields | Rules |
|---|---|---|
| Schema-1 example | `{level: 1, records}`: one rotate (to rising plane 3), planning, not committed, not won; seed 3_539 | 1 → 3; rotate kept |
| Schema-2 example | `{level, mode, progress, records, tutorial}`: campaign, tutorial done, frontier 2 | 2 → 3 |
| Schema-2 result | level 1: 3 actions spent (certified 2 + 1), 2 stars, no trace | kept, unverified |
| Control identifier | `experience.r02-g24.crystal-quarry.<name>` in `CrystalQuarryControls.identifierNames` | unique; once in source (`failure` twice, exclusive branches) |
| Identifier count | 51 (47 of features 533 … 536, 4 replay names of 537) | pinned |
| Interface chunk `g4` | `CQPlayUITests` (2 tests), `CQReplayUITests` (1 test) | serial; < 90 s + setup |
| Level 1 constants | `split (2, 0)`, `lift (2, 0)` (column 3, row 1), commit; plane 1 of 3; budget 9; certified 2; tutorial | = Core |
