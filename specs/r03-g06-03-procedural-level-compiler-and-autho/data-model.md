# Data model: R03-G06-03

| Entity | Fields | Rules |
|---|---|---|
| CurriculumDocument (shared) | schema, id, seed (hex text), entries, rejections, digest | sorted keys through the caller's encoder plus one LF; decoded probe → schema → document → seed round trip |
| CurriculumDocumentError (shared) | resource, schema(Int) | mapped by each game to its own error |
| LockRecipe | sectors, paintings, kinds, drivers, signs, target, pins, start, slack, idea?, note? | the level initializer validates; target a board that opens; start ≠ target; note 1 … 80 characters |
| LockBandShape | name, sectors, wheels, free, geared, chain, fixedRings, pins, moves, slack, attempts | spec band table; attempts 1 … 10,000; moves within 1 … 30; slack 0 … 10 |
| LockCurriculumManifest | id, seed, shapes (5), authored (10) | slug id; perBand 20; 2 authored per band |
| LockCurriculumEntry | index, band, level, target, turns, turnCount, changedWheels, openingSettings, contrast, idea, note, palette, variety | openingSettings 1; turnCount = turns.count ≤ budget |
| LockCurriculum | id, seed, entries (100), rejections | digest per spec clarification 4; schema 1 resource |

State: none; every value is immutable. Rejection reasons: `noCandidate`, `invalidLevel`, `targetFails`, `trivial`,
`unsolvable`, `undecided`, `uncertified`, `ambiguous`, `outOfBand`, `overBudget`, `noContrast`, `unverified`,
`duplicate`, `untaught`. Idea use and introduction: [contracts/curriculum.md](contracts/curriculum.md).
