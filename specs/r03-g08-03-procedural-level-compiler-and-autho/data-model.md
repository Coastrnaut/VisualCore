# Data model: R03-G08-03

| Entity | Fields | Rules |
|---|---|---|
| CurriculumSolveKind (shared) | solved, trivial, unsolvable, undecided | — |
| CurriculumSolveSummary (shared) | kind, certified?, unique, targetMatches?, moveCount, hasContrast | nil skips that check |
| CurriculumAcceptance (shared) | verdict(summary, moves, slack, largestBudget, replays) | first failure in the fixed order, else nil |
| PrismRecipe | lanes, layers, chambers (start phases), packets (start harmonics, beads), traps, target, slack, idea?, note? | the level initializer validates; target a board that solves; start ≠ target; note 1 … 80 characters |
| PrismBandShape | name, lanes, layers, packets, dials, dialSize, adjustable, fixed, arms, beads, traps, moves, slack, attempts | spec band table; attempts 1 … 10,000; moves within 1 … 32; slack 0 … 10 |
| PrismCurriculumManifest | id, seed, shapes (5), authored (10) | slug id; perBand 20; 2 authored per band |
| PrismCurriculumEntry | index, band, level, target, moves, moveCount, changedVariables, solutionCount, contrast, idea, note, palette, variety | solutionCount 1; moveCount = moves.count ≤ budget |
| PrismCurriculum | id, seed, entries (100), rejections | digest per spec clarification 4; schema 1 resource |

State: none; every value is immutable. Rejection reasons: `noCandidate`, `invalidLevel`, `targetFails`, `trivial`,
`unsolvable`, `undecided`, `uncertified`, `ambiguous`, `outOfBand`, `overBudget`, `noContrast`, `unverified`,
`duplicate`, `untaught`. Idea use and introduction: [contracts/curriculum.md](contracts/curriculum.md).
