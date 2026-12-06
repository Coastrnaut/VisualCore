# Data model: R03-G07-03

| Entity | Fields | Rules |
|---|---|---|
| CurriculumBandAssembly (shared) | assemble(band, shapeCount, perBand, authored, authoredCount, attempts, seed, as, check, candidate) | band in 0 ..< shapeCount; authoredCount ≥ (band + 1) · authored; authored values first, then the filler's |
| CurriculumBandAssembled (shared) | values, rejections | values.count = perBand on success |
| FountainRecipe | rings, limit, pump, kinds, modes, target, start, crowns, lids, slack, idea?, note? | the level initializer validates; target a board that rises; start ≠ target; note 1 … 80 characters |
| FountainBandShape | name, rings, slots, adjustable, full, modes, fixed, limit, binds, crowns, halfWidth, lids, moves, slack, attempts | spec band table; attempts 1 … 10,000; moves within 1 … 32; slack 0 … 10 |
| FountainCurriculumManifest | id, seed, shapes (5), authored (10) | slug id; perBand 20; 2 authored per band |
| FountainCurriculumEntry | index, band, level, target, steps, stepCount, changedSlots, raisingSettings, contrast, idea, note, palette, variety | raisingSettings 1; stepCount = steps.count ≤ budget |
| FountainCurriculum | id, seed, entries (100), rejections | digest per spec clarification 4; schema 1 resource |

State: none; every value is immutable. Rejection reasons: `noCandidate`, `invalidLevel`, `targetFails`, `trivial`,
`unsolvable`, `undecided`, `uncertified`, `ambiguous`, `outOfBand`, `overBudget`, `noContrast`, `unverified`,
`duplicate`, `untaught`. Idea use and introduction: [contracts/curriculum.md](contracts/curriculum.md).
