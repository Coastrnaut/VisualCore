# Data model: R02-G24-02

| Entity | Fields | Rules |
|---|---|---|
| `CrystalQuarryLevel` (unchanged) | as feature 531 | id `crystal-quarry-NNN`, seed = the candidate's derived seed, difficulty = band, budget = manifest budget, tutorial on levels 1 … 3; bedrock exactly one seed index |
| `CrystalQuarryManifestEntry` | number 1 … 100, plannedSeed (UInt64), band 1 … 5, budget, emphasis, concept | copied from the archived manifest; budgets 8 … 11, 10 … 13, 12 … 15, 14 … 17, 16 … 19 by band |
| `CrystalQuarryBandProfile` | width, height, seeds, planes, plan length p, targets, other nodes, energy slack, critical node chance, critical seam chance | values of spec clarification Q2 (as measured, research R4), as lattice/seeds/planes/p/targets/others/slack: 5 × 4/4/3/2/1/3/2, 6 × 5/4/3/2/2/3/2, 6 × 5/5/4/3/2/4/1, 7 × 6/5/4/3/3/4/1, 8 × 6/6/4/4/3/5/0; chances 1 in 2; candidate bound 1 024 |
| `CrystalQuarrySolution` | moves (puzzle moves of the plan), actions (selects where the plane changes, splits, lifts, then `commit`), work, countsByDepth, nearestMiss (loss, plan, failure) | length = moves.count; countsByDepth[d] for d < length, none winning; work ≤ 50 000 |
| `CrystalQuarryDifficulty` | witnessLength, latticeCells, chunks, planes, gemNodes, targets, criticalNodes, criticalSeams, energySlack, moveSpace, searchedBelow, work, nearestMiss | from the level and the solver; criticalNodes counts kind `critical` only (targets apart); energySlack = energy left after the witness commit |
| `CrystalQuarryCounterexample` | depth (length − 1), plans (countsByDepth[depth]), nearestMiss (loss), plan, failure, failureWords | the nearest miss's commit fails as stored |
| `CrystalQuarryWitness` | schema 1, number, level, actions, digests, fingerprints, terminal commit report (exposedSeams, targetsExposed, targets, chunks, chunkAdjacency, pieces, supported, supportGraph, energySpent, energyLeft, outcome), counterexample, difficulty, skipped | sorted-key JSON; newer schema → newer-schema; damaged → malformed; chunks off the seeds, a digest or report mismatch or no longer replaying → witness |
| `CrystalQuarryCatalog` | levels (100, manifest order), digest | progression rule on witness length; band means 2, 2, 3, 3, 4 |

Refusals added: `generation(Int)` → `r02-g24.generation`; `witness(String)` → `r02-g24.witness`. No play refusal is
added (R1).
