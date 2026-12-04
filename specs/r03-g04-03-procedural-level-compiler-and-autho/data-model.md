# Data model: R03-G04-03

| Entity | Fields | Rules |
|---|---|---|
| CurriculumText (shared) | static helpers only | slug 1 … maxLength of [a-z0-9-]; seed hex 16 lowercase digits; digest "<id>\n" + lines each + "\n" |
| ArchipelagoRecipe | islands, bridges, stones, volumes, clearance, drift, target, slack, idea?, note? | the level initializer validates; note 1 … 80 characters |
| ArchipelagoBandShape | name, islands, tuned, modeCount, stepCount, stonesPerBridge, volumes, clearance, overtones, drift, segments, tunes, slack, attempts | spec clarification 2 table; attempts 1 … 10,000; tunes within 1 … 30; slack 0 … 10; largest setting count ≤ 65,536 |
| ArchipelagoCurriculumManifest | id, seed, shapes (5), authored (10) | slug id; perBand 20; 2 authored per band |
| ArchipelagoCurriculumEntry | index, band, level, target, tunes, tuneCount, fewestMoves, solvingSettings, contrast, idea, note, palette, variety | solvingSettings 1; tuneCount = tunes.count ≤ budget |
| ArchipelagoCurriculum | id, seed, entries (100), rejections | digest per spec clarification 4; schema 1 resource |

Idea use (spec clarification 3): `oneBridge` always; `tuneBack` when a witness tune is −1; `sharedIsland` with an
island on ≥ 2 bridges; `storm` with a volume; `clearance` with a clearance above 0; `overtone` with a bridge holding
fixed modes; `drift` with a drift above 0. Introduction order: band 1 `oneBridge`, `tuneBack`; band 2
`sharedIsland`, `storm`; band 3 `clearance`; band 4 `overtone`; band 5 `drift`.

State: none; every value is immutable. Rejection reasons: `noCandidate`, `invalidLevel`, `targetFails`, `trivial`,
`unsolvable`, `undecided`, `uncertified`, `ambiguous`, `outOfBand`, `overBudget`, `noContrast`, `unverified`,
`duplicate`.
