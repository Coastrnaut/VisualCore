# Data model: R03-G05-03

| Entity | Fields | Rules |
|---|---|---|
| CurriculumText (shared, additions) | static helpers only | levelID "<prefix>-" + index + 1 padded to 3 digits; isWithin lower ≥ bounds.lower and upper ≤ bounds.upper; resourceData the bytes of "<name>.json" or nil |
| LevelVarietyPlanner.planCurriculum (shared) | spec, seed, bands, perBand | seeds derive(seed, index: i) and bands i / perBand for i in 0 ..< bands · perBand |
| SpireRecipe | rows, columns, heights, cells (kind and target stack per cell), tray, beams, start, slack, idea?, note? | the level initializer validates; note 1 … 80 characters; start a board of the level other than the target |
| SpireBandShape | name, rows, columns, heights, kinds, beams, rowsOnly, rocks, fixed, spare, moves, slack, attempts | spec band table; attempts 1 … 10,000; moves within 1 … 30; slack 0 … 10; spare within 0 … 1 |
| SpireCurriculumManifest | id, seed, shapes (5), authored (10) | slug id; perBand 20; 2 authored per band |
| SpireCurriculumEntry | index, band, level, target, moves, moveCount, changedPlinths, solvingStackings, contrast, idea, note, palette, variety | solvingStackings 1; moveCount = moves.count ≤ budget |
| SpireCurriculum | id, seed, entries (100), rejections | digest per spec clarification 4; schema 1 resource |

Idea use (spec "Ideas"): `oneBeam` always; `liftFirst` when the witness has a lift; `crossing` with a plinth on a row
beam and a column beam of the same height; `rock` with a rock on a beam's line; `fixedSpire` with a fixed spire;
`scarceTray` with a kind whose tray left at the target is 0; `stacking` with a beam at height 1; `deepStack` with a
target plinth stack of 2 discs under beams at both heights; `wideBoard` with 4 rows and 4 columns. Introduction order:
band 1 `oneBeam`, `liftFirst`; band 2 `crossing`, `rock`; band 3 `fixedSpire`, `scarceTray`; band 4 `stacking`,
`deepStack`; band 5 `wideBoard`.

State: none; every value is immutable. Rejection reasons: `noCandidate`, `invalidLevel`, `targetFails`, `trivial`,
`unsolvable`, `undecided`, `uncertified`, `ambiguous`, `outOfBand`, `overBudget`, `noContrast`, `unverified`,
`duplicate`, `untaught` (a generated level that uses an idea not introduced by its band's end).
