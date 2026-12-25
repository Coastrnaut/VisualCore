# Data model: R03-G10-03

| Entity | Fields | Rules |
|---|---|---|
| CurriculumProbe (shared) | settled; ambiguous(goal, solutions) | the probe's answer to one repair round |
| CurriculumRepair (shared) | repaired(recipe, maxRounds, probe, repair) | probe failure returned as is; round limit, no competitor or refused repair: "ambiguous" |
| CurriculumDraw.indices (shared) | values, domains | nil for mismatched counts or a value outside its domain |
| CurriculumAcceptance.accept (shared) | witness?, kind, summary, moves, slack, largestBudget, replays | the committed verdict order; replays only after every other check |
| CanonicalJSON.leastFingerprint (shared) | images | smallest fingerprint as a string; nil for none |
| CurriculumBandAssembly.joinBands (shared) | bandCount, band, key, position | bands in order; rejections summed; the later entry of a repeated key throws exhausted(["duplicate": 1]) |
| CurriculumStoreFailure, decodeCatalog (shared) | resource, schema(n), digest; data, schema, build, digest | unreadable → resource; schema → schema(n); digest last → digest |
| GardenIdea | wallDial, modeDial, thorn, trough, restingSeed, twoWalls, bedChange, twoModes, fourWalls, practice | introduced in bands 1, 1, 2, 2, 3, 3, 4, 4, 5; `practice` a tag only |
| GardenRecipe | width, walls (start positions, allowed lists), beds (start modes, allowed lists, amplitudes), seeds (sockets), thorns, target, slack, idea?, note? | the level initializer validates; target a board that solves; start ≠ target; note 1 … 80 characters |
| GardenBandShape | name, walls, widths, dials, wallDials, modeDials, wallList, modeList, maxAmplitude, seeds, thorns, halfWidth, ideas, moves, slack, attempts | spec band table; attempts 1 … 10,000; moves within 1 … 32; slack 0 … 10 |
| GardenCurriculumManifest | id, seed, shapes (5), authored (10) | slug id of 1 … 64; perBand 20; 2 authored per band |
| GardenCurriculumEntry | index, band, world, tier, authored, level, target, moves, moveCount, changedVariables, solutionCount, work, contrast?, idea?, note?, palette, variety | solutionCount 1; moveCount = moves.count ≤ budget; world = index / 10 + 1; tier = world |
| StandingWaveGardenCurriculum | id, seed, entries (100), rejections | digest per spec clarification 4; schema 1 resource |
| GardenCurriculumError | manifest, shape, recipe, exhausted, schema, digest, resource | reason code "r3-g10.curriculum"; conforms to CurriculumFillFailure and CurriculumStoreFailure |

Standard shapes (spec band table; the probe may only narrow them):

| Band | name | walls | widths | dials | wallDials | modeDials | wallList | modeList | seeds | thorns | halfWidth | ideas | moves | slack |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | first-dial | 1…1 | 12…24 | 1…1 | 1 | 1 | 2…4 | 2…3 | 1…2 | 0…0 | 0…3 | wallDial, modeDial | 1…3 | 4 |
| 2 | thorns-and-troughs | 1…2 | 16…32 | 2…2 | 1 | 1 | 3…6 | 2…4 | 2…3 | 1…2 | 1…4 | + thorn, trough | 2…5 | 3 |
| 3 | two-walls | 2…2 | 24…48 | 2…3 | 2 | 1 | 5…8 | 2…4 | 3…5 | 1…3 | 1…4 | + restingSeed, twoWalls | 3…7 | 3 |
| 4 | changing-beds | 2…3 | 32…64 | 3…3 | 2 | 2 | 4…8 | 3…5 | 4…6 | 1…3 | 1…5 | + bedChange, twoModes | 4…9 | 2 |
| 5 | four-walls | 3…4 | 48…96 | 3…4 | 3 | 2 | 5…8 | 3…6 | 5…8 | 2…4 | 1…5 | + fourWalls | 5…12 | 2 |

Amplitude 1 … 4 in every band. Attempts 2,000 per level in every band (tuned after the first compile if needed,
never above 10,000). Names are proposals.

State: none; every value is immutable. Rejection reasons: `noCandidate`, `invalidLevel`, `targetFails`, `trivial`,
`unsolvable`, `undecided`, `uncertified`, `ambiguous`, `outOfBand`, `overBudget`, `noContrast`, `unverified`,
`duplicate`, `untaught`. Idea use and introduction: [contracts/curriculum.md](contracts/curriculum.md).

Stored entry (schema 1, sorted keys): `authored`, `band`, `changedVariables`, `contrast` ({`move`: [control,
direction], `reason`: judgement text}; absent when nil), `idea` and `note` (absent when nil), `index`, `level` (the
level's canonical JSON object), `moveCount`, `moves` ([control, direction] rows, control `bed<j>.mode` or
`wall<i>.position`), `palette`, `solutionCount`, `target` ({modes, walls}), `tier`, `variety`, `work`, `world`.
