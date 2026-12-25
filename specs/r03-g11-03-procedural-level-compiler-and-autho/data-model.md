# Data model: R03-G11-03

| Entity | Fields | Rules |
|---|---|---|
| CurriculumIdeas.isTaught (shared) | ideas, band, introduction | false at the first idea introduced after `band`; true for the empty set |
| CurriculumIdeas.firstTwin (shared) | settings, target, key | the target's key computed once; the first other setting with an equal key; nil for none |
| SculptorIdea | amplitudeDial, phaseDial, void, twoDials, counterRotation, silence, threeDials, windowChain, fourHarmonics, practice | introduced in bands 1, 1, 2, 2, 3, 3, 4, 4, 5; `practice` a tag only |
| SculptorRecipe | harmonics (frequencies, start amplitudes and phases, allowed lists), windows, voids, target, slack, idea?, note? | the level initializer validates; target a setting that solves; start ≠ target; note 1 … 80 characters |
| SculptorBandShape | name, harmonics, negative, silence, dials, amplitudeList, phaseList, windows, voids, halfWidth, ideas, moves, slack, attempts | spec band table; as built the manifest bounds are harmonics within 2 … 6, dials 1 … 12, amplitudeList 2 … 9, phaseList 2 … 8, windows 1 … 8, voids 0 … 8, halfWidth 0 … 64, moves within 1 … 32, slack 0 … 10, attempts 1 … 10,000 (`negative` and `silence` are flags, unchecked) |
| SculptorCurriculumManifest | id, seed, shapes (5), authored (10) | slug id of 1 … 64; perBand 20; 2 authored per band |
| SculptorCurriculumEntry | index, band, world, tier, authored, level, target, moves, moveCount, changedVariables, solutionCount, work, contrast?, idea?, note?, palette, variety | solutionCount 1; moveCount = moves.count ≤ budget; world = index / 10 + 1; tier = world |
| SinewaveSculptorCurriculum | id, seed, entries (100), rejections | digest per spec clarification 4; schema 1 resource |
| SculptorCurriculumError | manifest, shape, recipe, exhausted, schema, digest, resource | reason code "r3-g11.curriculum"; conforms to CurriculumFillFailure and CurriculumStoreFailure |

Standard shapes (spec band table; the probe may only narrow them):

| Band | name | harmonics | negative | silence | dials | amplitudeList | phaseList | windows | voids | halfWidth | ideas | moves | slack |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | first-dial | 2…2 | no | no | 1…1 | 2…4 | 3…6 | 2…3 | 0…0 | 6…16 | amplitudeDial, phaseDial | 1…3 | 4 |
| 2 | voids | 2…3 | no | no | 2…2 | 2…4 | 3…6 | 2…4 | 0…2 | 10…28 | + void, twoDials | 2…5 | 3 |
| 3 | counter-rotation | 3…3 | yes | yes | 2…2 | 2…4 | 3…8 | 3…4 | 0…3 | 10…28 | + counterRotation, silence | 3…7 | 3 |
| 4 | window-chains | 3…3 | yes | yes | 3…3 | 3…5 | 4…8 | 3…6 | 0…3 | 8…24 | + threeDials, windowChain | 4…9 | 2 |
| 5 | five-harmonics | 4…5 | yes | yes | 3…4 | 3…5 | 4…8 | 4…8 | 0…4 | 8…24 | + fourHarmonics | 6…12 | 2 |

Target amplitudes: harmonic 0 3 … 6; the others 1 … 4, or 1 … 3 with four or more harmonics. Attempts 2,000 per level
in every band (tuned after the first compile if needed, never above 10,000). Names are proposals.

State: none; every value is immutable. Rejection reasons: `noCandidate`, `draft`, `twin`, `invalidLevel`,
`targetFails`, `trivial`, `unsolvable`, `undecided`, `uncertified`, `ambiguous`, `outOfBand`, `overBudget`,
`noContrast`, `unverified`, `duplicate`, `untaught` (`draft` and `twin` counted only by the probe; `generate` redraws
them internally). Idea use and introduction: [contracts/curriculum.md](contracts/curriculum.md).

Stored entry (schema 1, sorted keys): `authored`, `band`, `changedVariables`, `contrast` ({`move`: [control,
direction], `reason`: judgement text}; absent when nil), `idea` and `note` (absent when nil), `index`, `level` (the
level's canonical JSON object), `moveCount`, `moves` ([control, direction] rows, control `harmonic<i>.amplitude` or
`harmonic<i>.phase`), `palette`, `solutionCount`, `target` ({amplitudes, phases}), `tier`, `variety`, `work`, `world`.
