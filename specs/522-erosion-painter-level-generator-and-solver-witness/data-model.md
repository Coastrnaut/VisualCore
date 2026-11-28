# Data model: R02-G23-02

| Entity | Fields | Rules |
|---|---|---|
| `ErosionPainterLevel` (extended) | + rainSites: [Cell]? | nil or 2 … 12 distinct cells, on the board, not an outlet or a fixed rain cell, ascending; refusals "rain site count", "rain site", "rain site taken" after the overlap checks and before "nothing playable"; omitted from the stored form and fingerprint when nil |
| `ErosionPainterManifestEntry` | number 1 … 100, plannedSeed (UInt64), band 1 … 5, budget, emphasis, concept | copied from the archived manifest |
| `ErosionPainterBandProfile` | side, relief, editable cells, rain sites, rain a, rate k, capacity q, epochs, reserve, canyon length, ridges, basin cells, t_d, t_h, plan length p | values of spec clarification Q2 (as measured, research R4); candidate bound 1 024 |
| `ErosionPainterSolution` | actions (arrangement actions, then run), work, countsByDepth, nearestMiss (loss, arrangement, failure) | countsByDepth[d] for d < plan length, none winning |
| `ErosionPainterDifficulty` | witnessLength, canyonCells, boardCells, ridges, basinCells, editableCells, rainSites, moveSpace, searchedBelow, work, nearestMiss | from the level and the solver |
| `ErosionPainterWitness` | schema 1, number, level, actions, digests, fingerprints, terminal erosion report (ledger, outlet graph, canyon depths, ridge heights, basin water, outcome), counterexample, difficulty, skipped | sorted-key JSON; newer schema → newer-schema; damaged → malformed; unbalanced ledger or no longer replaying → witness |
| `ErosionPainterCatalog` | levels (100, manifest order), digest | progression rule on witness length |

Refusals added: `generation(Int)` → `r02-g23.generation`; `witness(String)` → `r02-g23.witness`; the play's
`.action("not a rain site")`.
