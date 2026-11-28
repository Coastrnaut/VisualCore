# Research: R02-G22-08

- **R1 Re-solve every level.** Decision: run `MyceliumArchitectSolver.solve` at the band's plan length on each
  generated level and require the witness's actions, the counterexample's arrangements count below the plan's depth,
  `nearestMissLoss` and `nearestMiss` equal to the counterexample's, and `work` equal to the difficulty's and at most
  `workBound` (20,000). Rationale: a change to the growth or the search that alters any certified fact is caught; the
  work is counted, never timed (the largest catalog work is 2,219, level 92).
- **R2 Generated level equals the witness's level.** Decision: compare the generated level with the witness's level part
  by part (board, root, terminals, rocks, toxins, fixed nutrients, sites, strength, reach, penalties, pulses, budgets,
  limits, seeds, tutorial) and by fingerprint, naming the first differing part. Rationale: a level alteration must be
  named, not only detected by a later replay.
- **R3 Exact replay.** Decision: the witness's actions replay on a fresh play (begun, tutorial dismissed on levels
  1 … 3) with every per-action fingerprint and digest, a win on exactly the final `run` and on no proper prefix
  followed by `run`. Rationale: the witness proves the plan wins and is minimal only at its end.
- **R4 Golden description from the geometry.** Decision: describe each frame from the CPU geometry (projected root,
  terminals, first site, gauge left end, first actions bar and first terminal pip; the counts; the shown pulse, pulses
  run, weight, limit and actions left; the palette and material table taken whole), JSON with sorted keys, SHA-256 via
  `StableHash.sha256Hex`. Rationale: as feature 508; no stored images (visuals are code).
- **R5 Quantum fallback.** Decision: an unequal digest passes only when every position lies within one 1/8-pixel quantum
  and every other value is equal; the pinned digest must equal the digest of its pinned description. Rationale:
  floating-point rounding across toolchains may move a projected point by a quantum.
- **R6 Frame actions and pulse.** Decision: a level frame applies all of the witness's arrangement actions but not the
  run, with the full growth shown (the pulses run), as the feature-513 frame checks do; the hero frame replays the hero
  scenario's entries (the certified plan and `heroPulse(_:)`). Rationale: the predicted growth is drawn, not a won
  level, so every terminal and vein is visible.
- **R7 Failed frame.** Decision: level 1 at tier 0 after an immediate `run` joins the 15 frame-check frames and the hero
  frame. Rationale: none of the others draws a failure, so the broken marks and the failure palette would otherwise be
  unpinned.
- **R8 Groups of ten.** Decision: the solver regression runs 10 parameterised tests of 10 levels. Rationale: the
  certifying catalog tests of feature 512 run well inside the budget; ten levels per test leave a margin under the
  10 s rule.
- **R9 Alterations.** Decision: sixteen kinds on copies of levels 1, 41 and 81, each level kind rebuilt through the level
  initialiser trying a fixed candidate list in order (the first copy the level rules accept and whose fingerprint
  changes; a refused construction is itself a named failure); cells and values chosen from seed 2_518 by a fixed integer
  rule. Rationale: feature 508's thirteen kinds adapted to this level's parts.
- **R10 Isolated memory bound.** Decision: the footprint bound applies only when the memory class runs alone; the full
  suite prints the readings. Rationale: a process-wide footprint in a parallel suite measures other tests.
- **R11 Golden only in test builds.** Decision: `MyceliumArchitectGolden` compiles under DEBUG or VISUALCORE_AUTOMATION
  and is forbidden in the Release binary. Rationale: as `BinaryGardensGolden` (feature 508).
- **R12 Baseline now.** Decision: the golden manifest is generated on the committed code after R02-G22-07 is recorded.
  Rationale: features 514 … 517 are all recorded, so the scene, presenter, lights and scenario manifest are final.
