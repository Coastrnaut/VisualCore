# Research: R02-G25-08

- **R1 Re-solve every level.** Decision: run `StarlightSurveyorsSolver.solve` at the band's plan length
  (`StarlightSurveyorsBandProfile.band(StarlightSurveyorsProgress.band(of: n)).plan`: 3, 4, 5, 6, 7) on each generated
  level and require the witness's actions, `countsByDepth` equal to the counterexample's and the difficulty's with its
  last entry equal to the counterexample's `states`, `nearestMissLoss`, `nearestMiss` and `nearestMissFailure` equal to
  the counterexample's `nearestMiss`, `moves` and `failure`, `posesSettled` and `passing` equal to the difficulty's,
  and `work` equal to the difficulty's and at most `workBound` (486,031); a nil result fails naming the level.
  Rationale: a change to the sky, the checkpoint report or the search that alters any certified fact is caught; the
  work is counted, never timed (the largest catalog work is 3,234, level 92). Alternatives considered: calling
  `StarlightSurveyorsWitness.verify()` alone (rejected: it regenerates through the generator and stops at the first
  failure without naming the part; the regression must name each part).
- **R2 Generated level equals the witness's level.** Decision: compare the generated level with the witness's level part
  by part (id, seed, difficulty, stars with positions and kinds, lenses, near depth, zoom list, starting zoom, start
  angles, turnable gimbals, checkpoints, budget, tutorial) and by fingerprint, naming the first differing part (and
  the first differing star, lens or checkpoint index). Rationale: a level alteration must be named, not only detected
  by a later replay. Alternatives considered: fingerprint only (rejected: it says that, not where).
- **R3 Exact replay.** Decision: the witness's actions replay on a fresh play (`freshPlay(of:)`: begun, tutorial
  dismissed on levels 1 … 3) through `apply(_:expecting:)` with every stored fingerprint (after `begin`, after
  `dismissTutorial` on a tutorial level, then one per action) and every state digest
  (`StarlightSurveyorsWitness.digest` of `StarlightSurveyorsPuzzle.Position(pose:locks:actionsSpent:)` after each
  action), within the action budget, the commit report equal to the stored one
  (`StarlightSurveyorsWitnessReport(report:)`), a win on exactly the final `commit` and on no proper prefix of the
  actions before `commit` followed by `commit`. Rationale: the witness proves the plan wins and is minimal only at its
  end; free locks make a prefix that ends on a lock a real candidate. Alternatives considered: the witness type's
  internal replay (rejected: the regression replays independently of the code it checks).
- **R4 Golden description from the geometry.** Decision: describe each frame from the CPU geometry: the projected
  reference points of `referencePoints(_:)` grouped by their nine kinds in order (pixel coordinates in eighths, null
  where `project` gives nil); the counts of `paintOrder(_:)` by each of its 28 kinds, of `drawnPairs`, `ghostPairs`,
  held lenses (`isHeld(lens:)`), locked and total checkpoints and broken elements; the values; the palette and
  material table taken whole; JSON with sorted keys, SHA-256 via `StableHash.sha256Hex`. The broken count is the
  number of pieces carrying the broken mark among the internal `instrumentPieces(Layout(snapshot))` and
  `spritePieces(Layout(snapshot))` (the pieces the meshes draw, so the count cannot drift from the drawing).
  Rationale: as feature 538; no stored images (visuals are code); every count already has a single source in the
  Core, so, unlike feature 538's `gaugeTicks(_:)`, no geometry helper is extracted and no existing source changes.
  Alternatives considered: recounting broken marks from the failure case inside the golden type (rejected: a second
  copy of the `Layout` rule that could disagree with the drawn marks).
- **R5 Quantum fallback.** Decision: an unequal digest passes only when every position lies within one 1/8-pixel quantum
  and every other value is equal; the pinned digest must equal the digest of its pinned description. Rationale:
  floating-point rounding across toolchains may move a projected point by a quantum. Alternatives considered: a wider
  tolerance (rejected: it would hide a real one-pixel move).
- **R6 Frame actions and state.** Decision: a level frame applies the witness's actions less the final lock and
  `commit` (`certifiedActions(n)` without its last element, which is the final lock): stage `playing`, every earlier
  checkpoint locked and drawn as ghost markers, the last checkpoint's pairs passing in the preview, so the designated
  stars, held lenses, constellation lines and ray tubes are drawn; crystal fraction 0. The hero frame replays the hero
  scenario's level (`levelNumber(forSeed: manifestSeed)` = 1) after its entries (the witness plan and the commit, won)
  at crystal fraction 1. Rationale: with every lock made no preview is drawn and no designated star would be pinned;
  the hero pins the committed, crystallized picture. Alternatives considered: the opening (rejected: the level rules
  refuse a start that wins, so the opening's preview never shows the passing alignment).
- **R7 Failed frame.** Decision: level 1 at tier 0 after an immediate `commit` (failing `unfinished`, crystal fraction
  0) joins the 15 level frames and the hero frame. Rationale: none of the others draws a failure, so the broken mark
  (the first checkpoint's hollow pip) and the broken colour would otherwise be unpinned. Alternatives considered: a
  failing aperture commit (rejected: no catalog level is one action from it without inventing a plan).
- **R8 Failure value.** Decision: the description's `failure` is the case name of `snapshot.failure` (`depth`, `edge`,
  `aperture`, `glare`, `unfinished`) only in stage `failed` or `result`, null otherwise. Rationale: a playing snapshot
  carries the report's predicted failure (`unfinished` on every level frame), which is never drawn as broken (the
  `Layout` marks need stage `failed` or `result`); the case name keeps `depth` and `edge` apart, which the public
  `code` merges into `viewport`. Alternatives considered: `failure.code` (rejected: it loses the depth–edge
  difference).
- **R9 Tier-independent counts.** Decision: the element counts are those of `paintOrder(_:)`, which lays out at tier 0
  for every tier (stardust, sparkle and glow items included as listed); the per-tier drawn detail (ring and tube
  segments and sides, sparkle and stardust drawn at a tier, glow shells, star detail) is not described. Rationale:
  every element centre is the same at every tier, so the three tiers of a level share every position and count and
  differ only in the identity's tier. Alternatives considered: counting the drawn mesh per tier (rejected: tier-only
  detail, excluded by the spec).
- **R10 Groups of ten.** Decision: the solver regression runs 10 parameterised tests of 10 levels. Rationale: the
  generated level is certified once per process (cached) and the regression solves it once more; at 3,234 states
  settled at most, ten levels per test leave a margin under the 10 s rule.
- **R11 Alterations.** Decision: sixteen kinds (eleven level parts and five plan or witness kinds) on copies of levels
  1, 41 and 81, each level kind rebuilt through the public level initialiser trying a fixed candidate list in order
  (the first copy the level rules accept, with a changed fingerprint and every other part as stored; a refused
  construction is itself a named failure): a star coordinate ±1; a plain star made bright; a lens centre ±1, else its
  radius; the near depth ±1; a missing zoom setting inserted in order; another listed starting zoom; a start angle one
  5° step (x and z wrapping in 0 … 71, y within −17 … 17); a missing turnable gimbal added, else one removed; a pair's
  lens replaced by a lens its checkpoint does not use, else the last checkpoint repeated at the end; the budget ±1;
  the tutorial flag. Then the plan action (the solution's first move replaced by another legal move from the start,
  `StarlightSurveyorsPuzzle.moves(in:)`, actions rebuilt with `StarlightSurveyorsSolver.actions(_:)`); the witness
  action (the final lock removed, so the commit fails `unfinished`); a per-action fingerprint; a per-action state
  digest; the counterexample's `states` (each witness kind edited in the JSON tree and decoded with the plain
  decoder). Stars, lenses, axes, pairs, settings and values are chosen from seed 2_549 by one integer rule (indices
  tried from seed mod count, around). Rationale: feature 538's kinds adapted to this level's parts; the fallbacks
  exist because 16 band-1 levels (level 1 among them) have a checkpoint using every lens; 2_541 … 2_548 are taken
  by other Starlight Surveyors tests.
- **R12 Isolated memory bound.** Decision: the footprint bound applies only when the memory class runs alone; the full
  suite prints the readings. Rationale: a process-wide footprint in a parallel suite measures other tests.
- **R13 Golden only in test builds.** Decision: `StarlightSurveyorsGolden` compiles under DEBUG or
  VISUALCORE_AUTOMATION and is forbidden in the Release binary. Rationale: as `CrystalQuarryGolden` (feature 538).
- **R14 Baseline after the saves.** Decision: the golden manifest is generated on the committed code only after
  R02-G25-07 is recorded (05 and 06 are); the solver regression, memory check, command and CI step do not wait; until
  then the golden host tests compare against the computed manifest, and the pinned-file test is added with the file.
  Rationale: feature 547 (saves and replay) may still change the snapshot, palette or material table; the palette and
  material counts (26 and 32) are "today" counts, and the description takes both whole.
- **R15 Simulator frames.** Decision: the simulator test opens each frame's level at seed L − 1
  (`StarlightSurveyorsScenarios.seed(forLevel:)`) through the session, issues the frame's actions through the adapter,
  pins the tier and draws at 1,152 × 768; an open or failed level is drawn at time 0 (crystal fraction 0), the hero at
  the settled time of `StarlightSurveyorsTest.settledTime` after one settling still (crystal fraction 1, the glow
  faded in by the frame clock since feature 546); the presenter's `fallbackReason` must be nil. Rationale: the
  rendered frame then shows exactly the state its description pins, drawn by the real scene.
