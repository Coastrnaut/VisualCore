# Data model: R02-G25-02

- **`StarlightSurveyorsLevel`** (unchanged, feature 541): id `starlight-surveyors-NNN`, seed = the candidate's derived
  seed, difficulty = band, budget = manifest budget, tutorial on levels 1 … 3.
- **`StarlightSurveyorsManifestEntry`**: number 1 … 100, plannedSeed (UInt64), band 1 … 5, budget, emphasis, concept,
  keepOut; witnessPath (computed, `docs/games/starlight-surveyors/levels/NNN.witness.json`). Copied from the archived
  manifest; budgets 8 … 11, 10 … 13, 12 … 15, 14 … 17, 16 … 19 by band; emphasis, concept and keep-out repeat with
  period 5 in manifest order, 4 of each per band.
- **`StarlightSurveyorsBandProfile`**: turnable, zooms, checkpoints, pairs, plan p, bright, plain, radius, near. Values
  of spec clarification Q2 (as measured, research R4), as turnable/zooms/checkpoints/pairs/p/bright/plain/radius/near:
  2/2/1/1/3/1/4/16/16, 2/3/2/1/4/1/5/14/32, 3/3/2/2/5/2/6/12/48, 3/4/3/2/6/2/7/10/64, 3/5/3/2/7/3/8/8/64. Candidate
  bound 1,024; draw tries 64. `align aperture` gives the last checkpoint's lenses radius − 4 (12, 10, 8, 6, 4 by band);
  `commit alignment` adds one checkpoint (2, 3, 3, 4, 4 by band). Designated stars = lenses = checkpoints × pairs (at
  most 8); at most 19 stars in all.
- **`StarlightSurveyorsLoss`**: unlocked, failing, errors ([StarlightSurveyorsFraction], pair order). Ordered by
  unlocked, then failing, then the exact error sum (research R5).
- **`StarlightSurveyorsSolution`**: moves (turns, zooms and locks), actions (the moves as play actions, then
  `commit`), work, countsByDepth, posesSettled, passing (per checkpoint), nearestMissLoss, nearestMiss (the moves to
  the miss), nearestMissFailure. length = turns and zooms = p; moves.count = p + checkpoints; countsByDepth[d] for
  d < length, none winning; work ≤ 486,031.
- **`StarlightSurveyorsDifficulty`**: witnessLength, turns, zooms, checkpoints, pairs, plainStars, designatedStars,
  brightStars, lenses, smallestRadius, turnable, zoomSettings, posesSettled, passing, budgetSlack (budget −
  witnessLength), countsByDepth, work, nearestMiss. From the level and the solver.
- **`StarlightSurveyorsCounterexample`**: depth (length − 1), states (countsByDepth[depth]), countsByDepth,
  nearestMiss (loss), moves, failure, failureWords. The nearest miss's lock fails as stored.
- **`StarlightSurveyorsWitnessPair`**: star, lens, camera ([x, y, z]), u, v, residual, error (reduced fractions of the
  kernel's pair report). **`StarlightSurveyorsWitnessCheckpoint`**: checkpoint, pose, pairs.
  **`StarlightSurveyorsWitnessReport`**: checkpoints, outcome (the witness play's terminal commit report).
- **`StarlightSurveyorsWitness`**: schema 1, number, level, actions, digests, fingerprints, report, counterexample,
  difficulty, skipped. Sorted-key JSON; newer schema → `newer-schema`; damaged or a level the kernel refuses →
  `malformed`; a digest, report, candidate, solution or replay mismatch → `witness`.
- **`StarlightSurveyorsCatalog`**: levels (100, manifest order), digest. Progression rule on the witness length; band
  means 3, 4, 5, 6, 7.

Refusals added: `generation(Int)` → `r02-g25.generation`; `witness(String)` → `r02-g25.witness`. No play refusal is
added (R1).
