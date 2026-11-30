# Feature Specification: R02-G25-08 — Starlight Surveyors: visual golden and solver regression

**Feature Branch**: `548-starlight-surveyors-visual-golden-solver-regression` (spec directory only; work on `main`)

**Created**: 2026-11-30

**Status**: Clarified

**Ledger gate**: R02-G25-08 (migration ledger, game feature of experience R02-G25) · ID namespace FR-R02G2508-###,
SC-R02G2508-###, T-R02G2508-###

**Input**: User description: the archived R02-G25-08 `/speckit-specify` prompt (round2.md), verbatim in the invocation:
"Execute CPU solver fixtures, screenshot baselines, memory checks and CI" for Starlight Surveyors (player mechanic:
"Rotate a 3D observatory until starlight aligns through viewports"), with the canonical overrides of ADR-0009 and
Auto-Creator.md sections 19 and 21.

Canonical overrides:
- **Feature directory and ids:** `specs/548-starlight-surveyors-visual-golden-solver-regression`; FR-R02G2508-###,
  SC-R02G2508-###, T-R02G2508-###.
- **Packaging (ADR-0009):** experience R02-G25 (`r02-g25.starlight-surveyors`, free; a registered candidate since
  R02-G25-03) in `Packages/ExperiencesRound02/StarlightSurveyors`; entitlement comes from the shared purchase
  controller (tier free). No app target, bundle identifier, XcodeGen scheme or store listing; no advertising or
  tracking of any kind.
- **Superseded parts of the source prompt:** price ("$1.99–$4.99"), "no IAP", the Round 2 lock, the per-round device
  campaign and its prior-round device prerequisites, the "content count 82" milestone figure (the 100 certified levels
  of R02-G25-02 stand) and the paths `Apps/StarlightSurveyors` and `Packages/GameModules/StarlightSurveyorsCore`.
  "Screenshot baselines" are code-computed frame descriptions compared with rendered frames (no stored images; visuals
  are code). **Device-only items:** frame time and memory on D1–D3 after ImplementationLock-100; no device is touched
  before it. **Owner-only items:** none.
- **Shared features used:** the one app's session host and frame checks, `ProcessMemory.footprint()`
  (VisualCoreRendering), the round-two host CI job, `scripts/xcodebuild_package.py`, and R02-G25-01 … 07 (the kernel,
  the 100 levels, solver and witnesses, the observatory renderer with its CPU reference, tiers and fallback, the view
  orbit and gestures, the teaching, the polish and the saves).
- **Model:** feature 538 (Crystal Quarry's visual golden and solver regression, as built at R02-G24-08: the solver and
  golden host tests, the pinned `golden-frames.json`, the simulator golden-frame and memory tests, the local command
  `scripts/crystal_quarry_regression.py`, its script tests and the named CI step), adapted to the gimbals, the zoom
  dial, the lenses, the star plate and the checkpoints of Starlight Surveyors.

### Facts this draft rests on (read-only, 2026-11-30)

- **Solver (feature 542):** `StarlightSurveyorsSolver.solve(_:maxDepth:)` is a breadth-first search by turns and zooms
  over states (pose, checkpoints locked); a passing lock joins the same layer for free; settling a state is one unit of
  work, bounded by `workBound` = 486,031 and never timed. It returns `moves`, `actions` (the turns, zooms and locks,
  then `commit`), `work`, `countsByDepth` (one entry per depth below the plan), `posesSettled`, `passing`,
  `nearestMissLoss`, `nearestMiss` and `nearestMissFailure`. The generator calls it at the band's plan length
  (`StarlightSurveyorsBandProfile.plan`: 3, 4, 5, 6, 7 for bands 1 … 5; levels 1 … 20 are band 1, 81 … 100 band 5).
- **Witnesses:** the 100 files `docs/games/starlight-surveyors/levels/NNN.witness.json` (schema 1) hold the number,
  the level (id, seed, difficulty, stars with kinds, lenses, near depth, zoom list, zoom, start, turnable gimbals,
  checkpoints of star–lens pairs, budget, tutorial, fingerprint), the actions (5 … 12, every one ending in a lock and
  `commit`), the 16-hex state digests (one per action), the play fingerprints (after `begin`, after `dismissTutorial`
  on the tutorial levels 1 … 3, then one per action), the commit report (per locked checkpoint its pose and pair
  reports; the outcome), the counterexample (`depth`, `states`, `countsByDepth`, `nearestMiss`, `moves`, `failure`,
  `failureWords`; failures of the kinds `aperture` and `edge` only), the difficulty (`work`, `countsByDepth`,
  `posesSettled`, `passing`, `nearestMiss` and the shape counts) and the skipped count. Catalog work is 39 … 3,234
  (largest on level 92); budgets 8 … 19. The catalog test pins the catalog digest `c9648992…3696e53`.
- **Catalog shape (read from the 100 witness files):** every level has 4 … 8 plain stars, 1 … 3 bright stars (the
  rule allows 4), 1 … 8 lenses, 1 … 4 checkpoints (the rule allows 6), 2 … 5 zoom settings of the 7, and 2 or 3
  turnable gimbals; in 16 band-1 levels (1, 3, 4, 5, 6, 8, 9, 10, 11, 13, 14, 15, 16, 18, 19, 20) some checkpoint uses
  every lens, so no pair's lens can be moved to a lens unused in its checkpoint. Levels 1, 41 and 81 have 1, 2 and 3
  checkpoints, 1, 4 and 6 lenses, 2, 3 and 3 turnable gimbals, and 5, 8 and 11 actions.
- **Renderer (features 543, 544, 546):** `StarlightSurveyorsSceneGeometry.referencePoints` yields nine kinds of
  reference point (drawn designated stars, bright stars, plain stars, lens compass points, bezel compass points, plate
  corners, checkpoint pips, the first actions bar, the gauge margin) and `project` maps them through the authored
  camera; `paintOrder` lists every element by its 28 kinds and is the same at every tier.
  `StarlightSurveyorsPalette.all` (module-internal) holds 26 named colours; `StarlightSurveyorsMaterial` has 32 cases,
  codes 0 … 31.
  `StarlightSurveyorsTier.all` has level-0 … level-2, which differ only in ring and tube segments and sides, sparkle
  (48, 24, 0), stardust (64, 32, 0), glow shells (2, 1, 0) and star detail; every element centre is the same at every
  tier. The feature-543 render tests draw at 1,152 × 768 levels 1, 21, 41, 61 and 81 (seeds 0, 20, 40, 60, 80) at
  every tier, at opening and after the witness plan's commit, with a 6-pixel position tolerance. The crystal fraction
  is a shader uniform only (every mesh is the same at 0 and 1): 0 unless the play is won, settling over
  `crystalSeconds` (0.5). While playing the snapshot draws only the next checkpoint's preview pairs (none once every
  checkpoint is locked) and the locked checkpoints' pairs as ghost markers. Committing the opening fails `unfinished`
  and draws the first checkpoint's pip outline in the broken colour.
- **Release and memory:** `StarlightSurveyorsInstrumentScene.release()` frees its instrument, sprite, glow and fallback
  renderers and `liveObjectCount` counts them; the presenter calls `release()` at `teardown` and in `shedCaches()`
  (memory warning) and reports `fallbackReason` (nil while the programs work). The hero scenario
  (`StarlightSurveyorsScenarios.heroEntries`, manifest seed 0) plays level 1's witness plan and its commit (won).
- **CI and seeds:** the CI job `round02-host-tests` half b's filter already includes `StarlightSurveyors`, and half b
  carries one named regression step per game, "Crystal Quarry regression (host)" the latest. The seed 2_549 appears
  nowhere in `Packages` (2_547 and 2_548 are taken by other Starlight Surveyors tests).

## Clarifications

### Session 2026-11-30

Answered autonomously under the owner's standing delegation, safest well-supported option each time, following feature
538's answers (and its committed code of R02-G24-08) where the games agree; every fact above was checked in committed
sources and content (read-only, 2026-11-30).

- Q: What exactly does the solver regression check, and how is "within its work bound" measured? → A: for every one of
  the 100 levels: the generated level (`StarlightSurveyorsExperienceCore.generated(number:)`) equals its witness's
  level part by part (id, seed, difficulty, star positions and kinds, lenses, near depth, zoom list, starting zoom,
  start angles, turnable gimbals, checkpoints, budget, tutorial) and by fingerprint; the witness's actions replay on a
  fresh play (`freshPlay(of:)`: begun, the tutorial dismissed on levels 1 … 3) to a win on exactly the final `commit`
  and not before (no proper prefix of the actions before `commit` followed by `commit` wins), within the action
  budget, with exactly its fingerprints, its per-action state digests and its commit report; and `solve` at the band's
  plan length (3, 4, 5, 6, 7) returns exactly the witness's actions, with `countsByDepth` equal to the
  counterexample's and the difficulty's and its last entry equal to the counterexample's `states`, `nearestMissLoss`,
  `nearestMiss` and `nearestMissFailure` equal to the counterexample's `nearestMiss`, `moves` and `failure`,
  `posesSettled` and `passing` equal to the difficulty's, and `work` at most `workBound` (486,031) and equal to the
  difficulty's `work` (counted, never timed; the largest is 3,234, level 92). The run is split into 10 tests of 10
  levels, each under 10 s. Impact: FR-R02G2508-001, 007; SC-R02G2508-001.
- Q: Which alterations must the regression detect, and how is each named? → A: sixteen kinds (eleven level parts and
  five plan or witness kinds), each applied to a copy of level 1 (band 1, tutorial), 41 (band 3) or 81 (band 5) and
  each producing a failure message naming the level and the part ("level 41: checkpoint differs (…)"): a star's
  position (a coordinate moved by 1), a star's kind (a plain star made bright), a lens (its centre moved by 1, else
  its radius), the near depth (±1), the zoom list (a missing setting inserted), the starting zoom (another listed
  setting), a start angle (one 5° step, x and z wrapping), the turnable gimbals (a missing gimbal added, else one
  removed), a checkpoint (a pair's lens replaced by one its checkpoint does not use; on a level where a checkpoint uses
  every lens, as on level 1, the last checkpoint repeated at the end, reported as "2 checkpoints, witness 1"), the
  action budget (±1) or the tutorial flag; each rebuilt through the public level initialiser, the first copy of a
  fixed candidate list the level rules accept whose fingerprint changes and whose other parts stay as stored (every
  kind has an accepted candidate on every catalog level, by the catalog shape above); a refused construction is itself
  a failure naming the part; then a plan action (the solution's first move replaced by another legal move from the
  start); a witness action (the final lock removed, so the commit fails `unfinished`); a per-action fingerprint; a
  per-action state digest; the counterexample's `states` count. Stars, lenses, axes, pairs, settings and values are
  chosen from the fixed seed 2_549 by one integer rule (indices tried from seed mod count, around; no random source).
  The unaltered input gives no failure. Impact: FR-R02G2508-002, 007; SC-R02G2508-002.
- Q: What is a golden frame description, which play state does each frame show, where is its digest pinned, and how is
  it regenerated? → A: the golden set is 17 frames: levels 1, 21, 41, 61 and 81 at tiers 0, 1 and 2 (the feature-543
  render-test levels), each after the witness's actions less the final lock and `commit` (stage playing, every earlier
  checkpoint locked and drawn as ghost markers, the last checkpoint's pairs passing in the preview, so the designated
  stars and held lenses are pinned; with every lock made no preview is drawn and no designated star would be pinned),
  at presentation time 0 and crystal fraction 0, the authored view orbit, no preview of steps, no grabbed ring and no
  inspection; plus the hero frame (the level the scenario manifest's hero scenario opens after its entries: level 1's
  witness plan committed, won, tier 0, crystal fraction 1) and the failed frame (level 1 at tier 0 after an immediate
  `commit`, failing `unfinished`, crystal fraction 0, so the broken mark is pinned). For each frame the Core computes,
  at 1,152 × 768: the projected pixel positions, rounded to 1/8 pixel (a point that does not project is null), of the
  CPU reference points of `referencePoints` (nine kinds, in their order); the counts of the elements of `paintOrder` by
  each of its 28 kinds (zero kept; `paintOrder` lays out at tier 0 for every tier, so its stardust, sparkle and glow
  entries are the tier-0 lists and the three tiers of a level share every count), of drawn pairs, ghost pairs, held
  lenses, locked and total checkpoints, and broken elements (0 on an open or won frame); the stage, the crystal
  fraction, the pose (three angles and the zoom), the failure (its case name, `depth`, `edge`, `aperture`, `glare` or
  `unfinished`, only in stage `failed` or `result`; null in any other stage, so the predicted failure a playing
  snapshot carries, `unfinished` on every level frame, is not described), the actions left and the budget; every
  palette colour of `StarlightSurveyorsPalette.all` as 8-bit sRGB (26 today); and every material code with its name
  (32 today, codes 0 … 31). The palette and the material table are taken whole; the tier-only parts (the ring and tube
  segments and sides, and the sparkle, stardust, glow shells and star detail each tier actually draws) are not
  described. The whole is serialized as JSON with sorted keys and hashed with SHA-256. The 17
  descriptions and their digests live in `Packages/ExperiencesRound02/StarlightSurveyors/golden-frames.json` (schema
  1); the host test recomputes each: an equal digest passes; otherwise every position must lie within one 1/8-pixel
  quantum and every other value must be equal, or the test fails naming the frame and the first differing value; each
  pinned digest must also equal the digest of its pinned description; a missing, unreadable or incomplete file fails
  naming the file and the frame. The file is rewritten only when `STARLIGHT_SURVEYORS_WRITE_GOLDEN=1` is set. The
  simulator test renders the 17 frames and checks each against the same description with the feature-543 tolerances,
  and requires the presenter's `fallbackReason` to be nil (a fallback frame fails with its reason). Every description
  is computed at frame time 0 (the scene geometry never reads the presentation time); the simulator draws the 15 level
  frames and the failed frame at time 0 (crystal fraction 0) and the hero frame at the settled time of the feature-543
  helpers (the presenter's crystal start plus `crystalSeconds`, 0.5 s, plus their 0.25 s settle margin), where the
  crystal fraction is 1 and the glow has faded in. Impact: FR-R02G2508-003, 004, 008; SC-R02G2508-003.
- Q: How is memory measured and what releases are checked? → A: on the simulator, 12 cycles of open (prepare seed 0,
  level 1), draw 3 frames at tier 0, send a memory warning, draw 1 frame, close (teardown); the footprint is read with
  `ProcessMemory.footprint()` after each cycle; every reading of cycles 2 … 12 stays within 16 MB of cycle 1's reading,
  applied only when the memory test class runs alone (`TEST_RUNNER_STARLIGHT_SURVEYORS_MEMORY_ISOLATED=1`, passed by
  xcodebuild as `STARLIGHT_SURVEYORS_MEMORY_ISOLATED`; in the full parallel suite the readings are only printed).
  After each close and each memory warning the instrument scene holds no GPU objects of its own (`liveObjectCount` is
  0), the next frame rebuilds them and passes the frame checks, and `fallbackReason` stays nil. An unavailable
  footprint fails with a named reason. Impact: FR-R02G2508-005; SC-R02G2508-004.
- Q: How do CI and the local command report, which existing tests may change, and when may the baseline be pinned? →
  A: CI's `round02-host-tests` job keeps its two halves and adds to half b, after "Crystal Quarry regression (host)",
  a named step "Starlight Surveyors regression (host)" that runs the `StarlightSurveyorsRegression` filter alone; no
  change to the halves' filters (half b already includes `StarlightSurveyors`). The local command
  `python3 scripts/starlight_surveyors_regression.py` runs the host regression filter and then the simulator
  regression test classes through `xcodebuild_package.py --only-testing` on `sim-27.2`, and prints one summary line
  per part with pass or fail and the first failing name, then an overall line; its exit code is non-zero on any
  failure; `--dry-run` prints the commands and `--skip-simulator` runs the host part only; a
  `StarlightSurveyorsRegressionTests` class of `scripts/test_scripts.py` covers it. No existing test changes. The
  baseline is pinned at this feature's implement step only once R02-G25-05 (teaching), 06 (polish) and 07 (saves) are
  recorded in the migration ledger (05 and 06 are; 07 is in progress), which the gate order guarantees before
  R02-G25-08 is recorded; if implement reaches the golden-file task earlier, that task waits while the solver
  regression, the memory check, the command and the CI step proceed, and any later change to the picture regenerates
  the file with the switch in the same commit. Impact: FR-R02G2508-006, 007, 009; SC-R02G2508-005, 006.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every level stays solvable as certified (Priority: P1) 🎯

A player can trust that every one of the 100 levels can still be won — the gimbals turned and the zoom stepped until
each checkpoint's designated stars fall inside the viewport and their lenses with no bright star glaring through, each
checkpoint locked in order and the alignment committed within the action budget — and that the certified turns and
zooms are still the fewest that do it, after any change to the code.

**Why this priority**: an unwinnable level, or a level whose certified solution is no longer the shortest, is the
worst failure a puzzle can ship.

**Independent Test**: the regression replays each level's stored witness and re-runs the certifying search on each
level; any difference from the certified solution fails with the level number.

**Acceptance Scenarios**:

1. **Given** the 100 certified levels and their witness files, **When** the regression runs, **Then** each witness
   replays to a win on exactly its commit with its stored fingerprints, state digests and report, and the search finds
   exactly the certified actions with the same states settled at each depth below the plan, the same nearest miss and
   the same work, within its work bound.
2. **Given** a level or witness altered by any of the sixteen kinds of the clarifications, **When** the regression
   runs, **Then** it fails and names the level and the part that differs.
3. **Given** a witness whose actions are cut short (the commit without the last lock), **When** it is replayed,
   **Then** the commit fails `unfinished` and the regression names the level and the witness action.

### User Story 2 - The picture does not drift (Priority: P1)

The ink backdrop and stardust, the three gold gimbal rings with their teeth, ticks and pivots, the bezel, the star
plate and its rim, the lens rings (dashed, or solid when held), the constellation lines, the ray tubes, the designated,
bright and plain stars with their halos and glare crosses, the edge and tray markers, the gap line, the ghost markers of
locked checkpoints, the gauge plate with its zoom dial, checkpoint pips and actions bars stay where the rules say they
are and in the palette, at every quality tier, so a later visual change cannot silently move or recolour them.

**Why this priority**: a star, lens or pip drawn in the wrong place or colour misleads the player about whether a ray
is aligned and which checkpoint is next.

**Independent Test**: for a fixed set of golden frames (levels, tiers and play states), the code computes the expected
frame description; its digest equals the pinned digest, and the simulator's rendered frame matches the description
within stated tolerances.

**Acceptance Scenarios**:

1. **Given** the golden set, **When** frames are rendered on the simulator, **Then** every frame matches its CPU
   description within the feature-543 tolerances and none is drawn by the fallback renderer.
2. **Given** a change to the scene geometry, palette, material table or camera, **When** the regression runs, **Then**
   the pinned digest no longer matches and the regression fails until the baseline is regenerated on purpose.
3. **Given** a frame of a failed commit, **When** its description is computed, **Then** it pins the broken mark (the
   first unlocked checkpoint's pip outline) and the broken colour; open and won frames have no broken element.
4. **Given** a level frame (the witness's actions less the final lock and commit), **When** its description is
   computed, **Then** it pins the designated stars of the last checkpoint's passing preview and the ghost markers of
   every earlier locked checkpoint.

### User Story 3 - Memory stays bounded (Priority: P2)

A player who opens and closes the game many times, or plays a long session, does not see the app grow until the system
ends it.

**Independent Test**: on the simulator, opening, drawing and closing the experience repeatedly and receiving memory
warnings keeps the app's memory footprint within a fixed bound of the first cycle and releases the game's GPU objects.

**Acceptance Scenarios**:

1. **Given** 12 open-draw-warn-close cycles, **When** the footprint is read after each, **Then** every reading of
   cycles 2 … 12 stays within 16 MB of cycle 1's (when the memory test runs alone), and no GPU object of the
   instrument scene remains after a close or a warning.
2. **Given** a memory warning or a close, **When** the next frame is drawn, **Then** the scene rebuilds its GPU
   objects and the frame passes the frame checks.

### User Story 4 - The checks run on every change (Priority: P2)

The project's continuous integration runs the host part of the regression on every push, and one documented local
command runs the whole regression, so a regression is caught before a gate is recorded.

**Independent Test**: the workflow runs the solver and golden-description checks; the local command runs host and
simulator parts and reports one summary.

**Acceptance Scenarios**:

1. **Given** a push, **When** the workflow runs, **Then** the step "Starlight Surveyors regression (host)" runs and
   passes.
2. **Given** the local command, **When** it runs, **Then** it prints one line per part with pass or fail and the first
   failing test, then an overall line, and exits non-zero on any failure; `--dry-run` prints the commands and
   `--skip-simulator` runs the host part only.

### Edge Cases

- **A baseline that must change on purpose:** regenerating it is an explicit step with an environment switch
  (`STARLIGHT_SURVEYORS_WRITE_GOLDEN=1`), never automatic, and the new file is committed with the change.
- **A missing or unreadable witness file:** the level's check fails naming the level and the file with the decoder's
  reason (`StarlightSurveyorsWitness.decode`: `malformed` or `newerSchema`); a level is never skipped.
- **A search that would exceed its bound:** the check fails with the level number instead of hanging; the bound is
  the solver's 486,031 states settled, about 150 times the largest catalog search (3,234, level 92).
- **The deepest levels:** the band-5 searches (plan length 7) are the most expensive, so the solver part runs in groups
  of 10 levels and every test stays under 10 seconds.
- **Tutorial levels (1 … 3):** the replay dismisses the tutorial after `begin`, and the fingerprint after that is
  checked as stored.
- **Free locks:** a lock spends nothing, so the plan length counts turns and zooms only; the search's per-depth counts
  include the locked states of each layer, and the regression compares them as stored.
- **An alteration with no natural candidate:** a checkpoint of level 1 uses its only lens, so no pair's lens can move;
  the checkpoint alteration then falls back to repeating the last checkpoint (always within the rule's 6), as feature
  538 fell back to removing a seam; the star kind and the turnable gimbals need no fallback, because every level has a
  plain star and fewer than 4 bright stars, and 2 or 3 turnable gimbals, one of which can always be removed.
- **An alteration the level rules refuse:** a copy refused by the initialiser (for example a moved star on one ray with
  another, a lens past the viewport, or a start that wins) is skipped for the next candidate; if every candidate is
  refused, the refusal is itself the failure naming the part.
- **Frames at a tier whose detail differs:** positions and counts shared by all tiers are checked against the same
  reference; the tier-only parts (ring and tube segments and sides, sparkle, stardust, glow shells, star detail) are
  not described.
- **Playing and committed states:** while playing, the snapshot draws the next checkpoint's preview pairs and the
  locked checkpoints' pairs as ghost markers; after a commit it draws every locked checkpoint's pairs. Each golden frame
  names its stage and crystal fraction; broken marks appear only on a failed play, never for a preview's predicted
  failure.
- **The crystal fraction:** it changes only a shader uniform, so a won frame's description holds the fraction as a value
  and the same positions as at fraction 0.
- **A star behind the eye or outside the viewport:** a reference point that does not project is null; a pair outside the
  viewport has no designated-star reference point (its edge marker is counted instead).
- **Memory measurement noise:** the bound applies to readings after the first cycle, not to a single sample, and only
  when the memory test runs in a process of its own; in the full parallel suite the readings are only printed.
- **A slower CI runner:** no wall-clock assertion runs on CI; time bounds are counted in solver work.
- **A missing, unreadable or incomplete golden manifest:** the regression fails naming the file and the frame; it is
  never regenerated without the explicit switch.
- **The renderer's fallback:** the golden frames and memory cycles use the real scene; a frame drawn by the fallback
  renderer fails with the presenter's `fallbackReason` instead of passing silently.
- **Layout and aspect:** this feature changes no interface; golden frames use one size (1,152 × 768) and the authored
  view orbit.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R02G2508-001**: The regression MUST, for every one of the 100 certified levels, check that the generated level
  equals its witness's level part by part and by fingerprint; replay the witness's actions on a fresh play (begun, the
  tutorial dismissed on levels 1 … 3) to a win on exactly the final `commit` and not before, within the budget, with
  exactly its stored fingerprints, state digests and report; and re-run the certifying search at the band's plan length,
  requiring exactly the witness's actions, the stored states settled per depth below the plan (the counterexample's and
  the difficulty's `countsByDepth`, its last entry the counterexample's `states`), the stored nearest miss (loss, moves
  and failure), the stored poses settled and passing counts, and the stored work, at most the work bound (486,031); in
  10 tests of 10 levels.
- **FR-R02G2508-002**: An altered level, plan or witness MUST make the regression fail with a message naming the level
  and the differing part ("level N: <part> differs (…)"), for each of sixteen alteration kinds: eleven level parts
  (star position, star kind, lens, near depth, zoom list, starting zoom, start angle, turnable gimbals, checkpoint,
  action budget, tutorial flag; each the first accepted copy of a fixed candidate list, with the checkpoint's fallback
  of the last checkpoint repeated where no pair's lens can move) and five plan or witness kinds (plan action, witness
  action by the final lock removed, per-action fingerprint, per-action state digest, counterexample states count),
  each applied to copies of levels 1, 41 and 81 (bands 1, 3 and 5); the parts and values altered are chosen from the
  fixed seed 2_549 by one integer rule (indices tried from seed mod count, around); a refused copy is a failure naming
  the part; the unaltered input gives no failure.
- **FR-R02G2508-003**: A golden set of 17 frames (levels 1, 21, 41, 61 and 81 at tiers 0, 1 and 2 after the witness's
  actions less the final lock and commit, the hero frame and the failed frame) MUST have a code-computed description at
  1,152 × 768 — the projected positions of the CPU reference points rounded to 1/8 pixel, the counts of drawn elements
  by kind and of drawn pairs, ghost pairs, held lenses, checkpoints and broken elements, the play values, every palette
  colour as 8-bit sRGB and every material code with its name — pinned in
  `Packages/ExperiencesRound02/StarlightSurveyors/golden-frames.json` (schema 1) with its digest (sorted-key JSON,
  SHA-256); a recomputed description matches when its digest is equal or every position lies within one 1/8-pixel
  quantum and every other value is equal; a pinned digest MUST equal the digest of its pinned description.
- **FR-R02G2508-004**: Rendered frames of the golden set on the simulator MUST match their descriptions within the
  feature-543 tolerances, drawn by the real scene (no `fallbackReason`); regenerating the baseline MUST need the
  explicit switch `STARLIGHT_SURVEYORS_WRITE_GOLDEN=1`.
- **FR-R02G2508-005**: Twelve cycles of opening (seed 0, level 1), drawing 3 frames at tier 0, a memory warning, 1 more
  frame and closing MUST keep every footprint reading of cycles 2 … 12 within 16 MB of cycle 1's (when the memory test
  runs alone, `TEST_RUNNER_STARLIGHT_SURVEYORS_MEMORY_ISOLATED=1`) and MUST leave the instrument scene with no GPU
  objects after each close and each warning, rebuilt by the next frame; an unavailable footprint MUST fail with a named
  reason.
- **FR-R02G2508-006**: The continuous-integration workflow MUST run the host part of the regression on every push in a
  named step "Starlight Surveyors regression (host)" of `round02-host-tests` half b, after "Crystal Quarry regression
  (host)", running the `StarlightSurveyorsRegression` filter, without changing the halves' filters; one documented
  local command, `python3 scripts/starlight_surveyors_regression.py`, MUST run the host part and then the simulator part
  on `sim-27.2` and print one summary line per part and an overall line, with `--dry-run` and `--skip-simulator`,
  covered by the script tests.
- **FR-R02G2508-007**: The regression MUST be deterministic (fixed seeds, no clock, no random source) and short (each
  test under 10 seconds), and MUST NOT change the game's rules, levels, witnesses, saves or state.
- **FR-R02G2508-008**: The golden-description code MUST be excluded from Release builds (test and automation builds
  only), as the golden types of the earlier games are.
- **FR-R02G2508-009**: Existing tests MUST pass unchanged; new names are documented; the seven-step reference regression
  passes in two chunks; the golden file is pinned only once R02-G25-05 … 07 are recorded.

### Key Entities

- **Solver fixture**: a certified level, its manifest entry, its certified plan and its witness file.
- **Alteration**: one of sixteen named kinds of change to one part of a level or witness (eleven level parts, five plan
  or witness kinds), applied to a copy of level 1, 41 or 81 from a fixed candidate list (with a fallback where the
  natural candidate does not exist), with the failure message it must produce.
- **Golden frame**: a level, a tier, a play state (the actions applied: the witness's less the final lock and commit,
  the hero's entries, or an immediate commit; stage and crystal fraction), a frame time and a size, with its
  code-computed description and digest.
- **Golden manifest**: `golden-frames.json`, the list of the 17 golden frames with their pinned descriptions and digests
  (schema 1), regenerated only on purpose with `STARLIGHT_SURVEYORS_WRITE_GOLDEN=1`.
- **Memory cycle**: one open, draw, warn and close of the experience with the footprint read after it.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R02G2508-001**: All 100 levels replay their witnesses and re-plan to their certified actions within the search's
  work bound; 100 of 100.
- **SC-R02G2508-002**: Each of the sixteen alteration kinds is detected and named on each of levels 1, 41 and 81
  (bands 1, 3 and 5); 48 of 48, and no failure on the unaltered input.
- **SC-R02G2508-003**: Every one of the 17 golden frames matches its description within tolerance on the simulator and
  every recomputed description matches its pinned entry; 17 of 17.
- **SC-R02G2508-004**: Over 12 open-draw-warn-close cycles, every footprint reading of cycles 2 … 12 stays within 16 MB
  of cycle 1's, and the scene holds no GPU object after each of the 12 closes and 12 memory warnings.
- **SC-R02G2508-005**: The workflow runs the host part on every push and passes; the local command runs both parts and
  prints one summary line per part and an overall line, exiting non-zero on any failure.
- **SC-R02G2508-006**: Existing tests pass; the reference regression passes 7 of 7; each new test finishes in under 10
  seconds.
- **SC-R02G2508-007** {device}: after ImplementationLock-100, frame time and memory at each tier are recorded on
  D1/D2/D3.

## Assumptions

- The 100 levels, witnesses and solver of feature 542 and the renderer, CPU reference, tiers and fallback of feature
  543 (with the view orbit and gestures of feature 544, the teaching of feature 545, the polish of feature 546 and the
  saves of feature 547) are the sources of truth; this feature adds checks, not rules.
- The 15 level frames show the witness's actions less the final lock and commit (stage playing, every earlier
  checkpoint locked and drawn as ghost markers, the last checkpoint's pairs passing in the preview, so the designated
  stars and held lenses are pinned), at frame time 0, crystal fraction 0, the authored orbit, no preview of steps, no
  grabbed ring and no inspection. The hero frame is the hero scenario's level after its entries (level 1 won), tier 0,
  crystal fraction 1; the failed frame is level 1 at tier 0 after an immediate `commit` (failing `unfinished`), crystal
  fraction 0.
- The golden baseline is pinned only once R02-G25-05, 06 and 07 are recorded (05 and 06 are; 07 is in progress), so
  the picture it pins is final for this game; the solver part, the memory check, the command and the CI step do not
  wait for it.
- The memory bound, cycle count and isolation switch follow feature 538; they are conservative simulator bounds, and
  device bounds come from the device campaign.
- Golden descriptions are compared with tolerances because GPU rasterization differs slightly between simulators.
- The solver regression solves each level once more on top of the experience core's cached certification; at the
  largest catalog work (3,234 states) a group of 10 levels fits well under 10 seconds.
- Every alteration kind has an accepted candidate on every catalog level (verified from the catalog shape: 4 … 8 plain
  stars, at most 3 bright, at most 5 zoom settings, at most 4 checkpoints, 2 or 3 turnable gimbals, every witness ending
  in a lock and `commit`), so no kind is skipped on levels 1, 41 and 81.

## Traceability

| Source item (round2.md R2-G25-08) | Requirement |
|---|---|
| CPU solver fixtures | FR-R02G2508-001, 002 |
| Screenshot baselines (code-only) | FR-R02G2508-003, 004, 008 |
| Memory checks | FR-R02G2508-005 |
| CI | FR-R02G2508-006 |
| Deterministic tests, error handling, observability | FR-R02G2508-002, 006, 007 |
| User journeys, acceptance tests | User Stories 1 … 4 and their scenarios |
| Accessibility, copyright/originality | unchanged from R02-G25-06 and R02-G25-03 (code-only visuals) |
| Schema migration | none: the golden manifest has schema 1; saves stay with R02-G25-07 |
| Traceable nonfunctional requirements | FR-R02G2508-007, 009; SC-R02G2508-006 |
| Excluded scope | see below |

## Excluded Scope

- Device measurements of frame time and memory (SC-R02G2508-007, after ImplementationLock-100); no install, launch or
  test on a physical device in this feature.
- Any change to the rules, the levels, the witnesses, the renderer's picture, the saves or the controls.
- Stored images, image models or hand-made art; the baselines are descriptions computed by code.
- The source's price, "no IAP", per-game app target, bundle identifier, scheme or store listing, and the Round 2 device
  campaign.
- System accessibility audits (they wait for device testing).
