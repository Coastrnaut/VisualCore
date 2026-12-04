# Data model: R03-G03-03

| Entity | Fields | Rules |
|---|---|---|
| CurriculumCandidate (shared) | value, order, fingerprint, key | ordered by (order, fingerprint) |
| CurriculumBandFill (shared) | generated, rejections, seen | generated count = perBand − authored |
| PrismRecipe | prisms, voices, junctions, neighbours, target, slack, idea?, note? | the level initializer validates; note ≤ 80 characters |
| PrismBandShape | name, adjustable, listLengths, fixed, shared, junctions, kinds, fixedRoots, pairs, turns, slack, attempts | spec clarification 2 table; attempts 1 … 10,000; turns within 1 … 30; slack 0 … 10 |
| PrismCurriculumManifest | id, seed, shapes (5), authored (10) | slug id; perBand 20; 2 authored per band |
| PrismCurriculumEntry | index, band, level, target, turns, turnCount, fewestSets, solvingSettings, contrast, idea, note, palette, variety | solvingSettings 1; turnCount = turns.count ≤ budget |
| PrismCurriculum | id, seed, entries (100), rejections | digest per spec clarification 4; schema 1 resource |

Idea use (spec clarification 3): `oneChord` always; `turnBack` when a witness turn is −1; `twoChords` with ≥ 2
junctions or a diminished junction; `sharedPrism` with a prism on ≥ 2 voices; `neighbours` with a listed pair;
`fixedRoot` with a rooted junction or a suspended junction; `newChords` with an augmented or quartal junction.
Introduction order: band 1 `oneChord`, `turnBack`; band 2 `twoChords`, `sharedPrism`; band 3 `neighbours`; band 4
`fixedRoot`; band 5 `newChords`.

State: none; every value is immutable. Rejection reasons: `noCandidate`, `invalidLevel`, `targetFails`, `trivial`,
`unsolvable`, `undecided`, `uncertified`, `ambiguous`, `outOfBand`, `overBudget`, `noContrast`, `unverified`,
`duplicate`.
