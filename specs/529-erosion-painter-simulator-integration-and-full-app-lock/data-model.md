# Data model: R02-G23-09

| Entity | Fields | Rules |
|---|---|---|
| Schema-1 example | `{level: 1, records}`: a raise of cell (4, 1), playing, not won; seed 2_529 | 1 → 3; raise kept |
| Schema-2 example | `{level, mode, progress, records, tutorial}`: campaign, tutorial done, frontier 2 | 2 → 3 |
| Schema-2 result | level 1: 2 actions spent (certified 1 + 1), 2 stars, no trace | kept, unverified |
| Control identifier | `experience.r02-g23.erosion-painter.<name>` in `ErosionPainterControls.identifierNames` | unique; once in source (`failure` twice, exclusive branches) |
| Identifier count | 55 (features 523 … 527) | pinned |
| Interface chunk `f4` | `EROPlayUITests` (2 tests), `EROReplayUITests` (1 test) | serial; < 90 s + setup |
| Level 1 constants | `cell.spillway [2, 1]` (column 3, row 2), run; budget 9; tutorial | = Core |
