# Research: R02-G24-08

- **R1 Re-solve every level.** Decision: run `CrystalQuarrySolver.solve` at the band's plan length on each generated
  level and require the witness's actions, `countsByDepth` at the depth below the plan equal to the counterexample's
  `plans` and its sum equal to the difficulty's `searchedBelow`, `nearestMissLoss`, `nearestMiss` and
  `nearestMissFailure` equal to the counterexample's `nearestMiss`, `plan` and `failure`, and `work` equal to the
  difficulty's and at most `workBound` (50,000). Rationale: a change to the rock, the report or the search that alters
  any certified fact is caught; the work is counted, never timed (the largest catalog work is 1,840, level 94).
- **R2 Generated level equals the witness's level.** Decision: compare the generated level with the witness's level part
  by part (id, seed, difficulty, width, height, chunk seeds, bedrock, nodes, seams, planes, energy, budget, tutorial)
  and by fingerprint, naming the first differing part. Rationale: a level alteration must be named, not only detected
  by a later replay.
- **R3 Exact replay.** Decision: the witness's actions replay on a fresh play (`freshPlay(of:)`: begun, tutorial
  dismissed on levels 1 … 3) with every per-action fingerprint and plan digest, within the energy and the action
  budget, the report equal to the stored one, a win on exactly the final `commit` and on no proper prefix of the
  planning actions followed by `commit`. Rationale: the witness proves the plan wins and is minimal only at its end.
- **R4 Golden description from the geometry.** Decision: describe each frame from the CPU geometry (the projected
  reference points of `referencePoints(_:)`; the counts; the stage, lift fraction, selected plane, fit scale, energy
  and actions; the palette and material table taken whole), JSON with sorted keys, SHA-256 via `StableHash.sha256Hex`.
  The counts come from the snapshot and report (pieces, lifted, supported, exposed nodes and seams), the level (gems by
  kind, targets, seams, planes), `paintOrder(_:)` (grooves), the internal `pips(_:)` and `litActions(_:)` and the
  `Layout` failure marks. The gauge ticks have no count today (they are computed inside the drawing function
  `gauge(_:_:)`), so their positions are extracted into an internal `gaugeTicks(_:)` that `gauge(_:_:)` then calls,
  with unchanged output (the existing geometry and render tests prove it). Rationale: as feature 528; no stored images
  (visuals are code); one source for the ticks, so the count cannot drift from the drawing. Alternative rejected:
  recomputing the tick rule inside the golden type, a second copy that could disagree with the drawn gauge.
- **R5 Quantum fallback.** Decision: an unequal digest passes only when every position lies within one 1/8-pixel quantum
  and every other value is equal; the pinned digest must equal the digest of its pinned description. Rationale:
  floating-point rounding across toolchains may move a projected point by a quantum.
- **R6 Frame actions and state.** Decision: a level frame applies all of the witness's planning actions but not the
  `commit` (stage `playing`, the predicted report drawn as ghosts, lifted pieces raised by the ghost lift 0.05, dashed
  outlines), lift fraction 0; the hero frame replays the hero scenario's entries (level 1's certified plan and its
  commit, won) at lift fraction 1. Rationale: the predicted fractures and lifts are drawn on an open level, so every
  fracture ghost, lift outline and gem is visible; the hero pins the committed, settled picture.
- **R7 Failed frame.** Decision: level 1 at tier 0 after an immediate `commit` of the start plan (failing `buried`,
  lift fraction 1) joins the 15 level frames and the hero frame. Rationale: none of the others draws a failure, so the
  broken mark and the broken colour would otherwise be unpinned.
- **R8 Groups of ten.** Decision: the solver regression runs 10 parameterised tests of 10 levels. Rationale: the
  certifying catalog tests of feature 532 run well inside the budget; ten levels per test leave a margin under the
  10 s rule.
- **R9 Alterations.** Decision: sixteen kinds (eleven level parts and five plan or witness kinds) on copies of levels
  1, 41 and 81, each level kind rebuilt through the public level initialiser trying a fixed candidate list in order
  (the first copy the level rules accept and whose fingerprint changes; a refused construction is itself a named
  failure); cells, planes and values chosen from seed 2_539 by one integer rule (indices tried from seed mod count,
  around). Rationale: feature 528's kinds adapted to this level's parts; 2_538 is taken by
  `CrystalQuarryExperienceCoreTests`.
- **R10 Isolated memory bound.** Decision: the footprint bound applies only when the memory class runs alone; the full
  suite prints the readings. Rationale: a process-wide footprint in a parallel suite measures other tests.
- **R11 Golden only in test builds.** Decision: `CrystalQuarryGolden` compiles under DEBUG or VISUALCORE_AUTOMATION
  and is forbidden in the Release binary. Rationale: as `ErosionPainterGolden` (feature 528).
- **R12 Baseline after the polish.** Decision: the golden manifest is generated on the committed code only after
  R02-G24-05 … 07 are recorded; the solver regression, memory check, command and CI step do not wait. Rationale:
  features 535 … 537 (teaching, lights and blaze fades, saves) may still change the scene, palette or material table;
  the palette and material counts (27 and 30) are "today" counts, and the description takes both whole.
- **R13 Simulator frames.** Decision: the simulator test opens each frame's level through the session, issues the
  frame's actions, pins the tier and draws at 1,152 × 768; an open level is drawn at any time (the ghost lift does not
  depend on time), a committed one at the settled time (lift fraction 1, as the feature-533 frame checks). Rationale:
  the rendered frame then shows exactly the state its description pins.
