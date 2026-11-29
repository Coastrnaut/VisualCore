# Feature Specification: R02-G24-08 — Crystal Quarry: visual golden and solver regression

**Feature Branch**: `538-crystal-quarry-visual-golden-solver-regression` (spec directory only; work on `main`)

**Created**: 2026-11-29

**Status**: Clarified

**Ledger gate**: R02-G24-08 (migration ledger, game feature of experience R02-G24) · ID namespace FR-R02G2408-###,
SC-R02G2408-###, T-R02G2408-###

**Input**: User description: the archived R02-G24-08 `/speckit-specify` prompt (round2.md), verbatim in the invocation:
"Execute CPU solver fixtures, screenshot baselines, memory checks and CI" for Crystal Quarry, with the canonical
overrides of ADR-0009 and Auto-Creator.md sections 19 and 21.

Canonical overrides:
- **Feature directory and ids:** `specs/538-crystal-quarry-visual-golden-solver-regression`; FR-R02G2408-###,
  SC-R02G2408-###, T-R02G2408-###.
- **Packaging (ADR-0009):** experience R02-G24 (`r02-g24.crystal-quarry`, free; a registered candidate since
  R02-G24-03) in `Packages/ExperiencesRound02/CrystalQuarry`. No app target, bundle identifier, XcodeGen scheme or
  store listing.
- **Superseded parts of the source prompt:** price, "no IAP", the Round 2 lock and per-round device campaign, the
  "content count 86" figure (a milestone figure of the source; the 100 certified levels of R02-G24-02 stand) and the
  paths `Apps/CrystalQuarry` and `Packages/GameModules/CrystalQuarryCore`. "Screenshot baselines" are code-computed
  frame descriptions compared with rendered frames (no stored images; visuals are code). **Device-only items:** frame
  time and memory on D1–D3 after ImplementationLock-100. **Owner-only items:** none.
- **Model:** feature 528 (Erosion Painter's visual golden and solver regression), adapted to the slab, the fractures,
  the gems and the gauges of Crystal Quarry.

## Clarifications

### Session 2026-11-29

Answered autonomously under the owner's standing delegation, safest well-supported option each time, following feature
528's answers where the games agree. Facts checked in committed code (read-only, 2026-11-29):
`CrystalQuarrySolver.solve(_:maxDepth:)` certifies a level by a breadth-first search over plans (a plan is its splits
in order and its lifts as a set; expanded in ascending loss within a depth, each judged by
`CrystalQuarryRock.report`), returning `moves`, `actions` (a `select` before each split on another plane, the splits
and lifts, then `commit`), `work` (plans judged, the start included), `countsByDepth`, `nearestMissLoss`,
`nearestMiss` and `nearestMissFailure`, bounded by `workBound` = 50,000; the generator calls it with the band's plan
length (`CrystalQuarryBandProfile.plan`: 2, 2, 3, 3, 4); the largest catalog work is 1,840 (level 94); the 100 witness
files `docs/games/crystal-quarry/levels/NNN.witness.json` (schema 1) hold the number, the level, the actions, the
per-action plan digests, the fingerprints (after `begin`, after `dismissTutorial` on the three tutorial levels 1 … 3,
then one per action), the report (`exposedSeams`, `targetsExposed`, `targets`, `chunks`, `chunkAdjacency`, `pieces`,
`supported`, `supportGraph`, `energySpent`, `energyLeft`, `outcome`), the counterexample (`depth`, `plans`,
`nearestMiss`, `plan`, `failure`, `failureWords`), the difficulty (`work` and `searchedBelow` included) and the skipped
count; the catalog test pins the catalog digest (`eae8c1a8…07501ef`); the feature-533 render tests draw at
1,152 × 768, levels 1, 21, 41, 61 and 81 (seeds 0, 20, 40, 60, 80) at tiers level-0 … level-2 (`CrystalQuarryTier.all`:
bevel segments 3, 1, 0; sparkle 48, 24, 0; dust 64, 32, 0; glow shells 2, 1, 0), at opening and after the certified
plan's commit (won, lift fraction 1), against `CrystalQuarrySceneGeometry.referencePoints` and `project` with a
6-pixel position tolerance; the reference points are of eight kinds (largest chunk, gem, critical ring, selected
plane, fracture, lifted, gauge margin, actions bar); `CrystalQuarryPalette.all` (module-internal) has 27 named
colours; `CrystalQuarryMaterial` has 30 cases, codes 0 … 29; the snapshot carries `liftFraction`, `time` and the
orbit (`CrystalQuarryViewOrbit.authored` from every initialiser, no preview, no inspected cell); the board scene's
`release()` frees its renderers and `liveObjectCount` counts them, and the presenter calls `release()` at
`teardown` and in `shedCaches()` (memory warning); the hero scenario (`CrystalQuarryScenarios.heroEntries`) plays
level 1's certified plan and its commit; the CI job `round02-host-tests` half b's filter already includes
`CrystalQuarry` and half b carries one named regression step per game ("Erosion Painter regression (host)" the
latest); `ProcessMemory.footprint()` reads the footprint; Erosion Painter's `scripts/erosion_painter_regression.py`,
`golden-frames.json` (schema 1, 17 frames), `ErosionPainterGolden.swift` (Core, excluded from the release audit) and
the four `ErosionPainterRegression*Tests` (R02-G23-08) are the models; the seed 2_538 is taken (the neighbour seed of
`CrystalQuarryExperienceCoreTests`) and 2_539 is used nowhere in `Packages`.

- Q: What exactly does the solver regression check, and how is "within its work bound" measured? → A: for every one of
  the 100 levels: the generated level (`CrystalQuarryExperienceCore.generated(number:)`) equals its witness's level
  part by part and by fingerprint; the witness's actions replay on a fresh play (begun, the tutorial dismissed on
  levels 1 … 3) to a win on exactly the final `commit` and not before (no proper prefix of the planning actions
  followed by `commit` wins), within the energy and the action budget, with exactly its fingerprints, its per-action
  plan digests and its report; and `solve` at the band's plan length returns exactly the witness's actions, with
  `countsByDepth` at the depth below the plan equal to the counterexample's `plans` and their sum equal to the
  difficulty's `searchedBelow`, `nearestMissLoss`, `nearestMiss` and `nearestMissFailure` equal to its `nearestMiss`,
  `plan` and `failure`, and `work` at most `workBound` (50,000) and equal to the witness difficulty's `work` (counted,
  never timed; the largest is 1,840). The run is split into 10 tests of 10 levels, each under 10 s. Impact:
  FR-R02G2408-001, 007; SC-R02G2408-001.
- Q: Which alterations must the regression detect and how is each named? → A: sixteen kinds (eleven level parts and
  five plan or witness kinds), each applied to a copy of level 1 (band 1, tutorial), 41 (band 3) or 81 (band 5) and
  each producing a failure message naming the level and the part ("level 41: seam differs (…)"): the lattice size,
  a chunk seed's cell, the bedrock set, a cleavage plane, a node's cell, a node's kind, a seam's endpoint, a seam's
  critical flag, the energy, the action budget or the tutorial flag (each rebuilt through the public level
  initialiser, the first copy of a fixed candidate list the level rules accept and whose fingerprint changes; a
  refused construction is itself a failure naming the part); a plan action; a witness action (one the commit does not
  win with), a per-action fingerprint or a per-action plan digest; the counterexample's `plans` count. Cells, planes
  and values are chosen from the fixed seed 2_539 by one integer rule (indices tried from seed mod count, around; no
  random source). The unaltered input gives no failure. Impact: FR-R02G2408-002, 007; SC-R02G2408-002.
- Q: What is a golden frame description, where is its digest pinned, and how is it regenerated? → A: the golden set is
  17 frames: levels 1, 21, 41, 61 and 81 at tiers 0, 1 and 2 (the feature-533 render-test levels), each after all of
  the witness's planning actions but before the `commit` (stage playing, the predicted report drawn as ghosts, lifted
  pieces raised 0.05, dashed outlines), at presentation time 0 and lift fraction 0, the authored view orbit, no preview
  and no inspected cell; plus the hero frame (the level the scenario manifest's hero scenario opens after its entries:
  level 1's certified plan committed, won, tier 0, lift fraction 1) and the failed frame (level 1 at tier 0 after an
  immediate `commit` of the start plan, failing `buried`, lift fraction 1, so the broken mark is pinned). For each
  frame the Core computes, at 1,152 × 768: the projected pixel positions, rounded to 1/8 pixel (a point behind the eye
  is null), of the CPU reference points (`referencePoints`: the largest chunk's cell, every gem, every critical ring,
  the selected plane, the first fracture, every lifted piece, the gauge margin and the first actions bar); the counts
  of pieces, lifted and supported pieces, chunk edges, fracture edges and grooves, gems by kind, targets exposed and in
  all, seams exposed and in all, planes, gauge ticks, filled and total pips, lit and total actions bars and broken
  elements; the stage, the lift fraction, the selected plane, the fit scale, the energy spent, left and in all, the
  actions left and the budget; every palette colour of `CrystalQuarryPalette.all` as 8-bit sRGB (27 today); and every
  material code with its name (30 today, codes 0 … 29). The palette and the material table are taken whole; the
  tier-only parts (bevel segments, sparkle points, dust motes, glow shells) are not described. The whole is serialized
  as JSON with sorted keys and hashed with SHA-256. The 17 descriptions and their digests live in
  `Packages/ExperiencesRound02/CrystalQuarry/golden-frames.json` (schema 1); the host test recomputes each: an equal
  digest passes; otherwise every position must lie within one 1/8-pixel quantum and every other value must be equal,
  or the test fails naming the frame and the first differing value; each pinned digest must also equal the digest of
  its pinned description; a missing, unreadable or incomplete file fails naming the file and the frame. The file is
  rewritten only when `CRYSTAL_QUARRY_WRITE_GOLDEN=1` is set. The simulator test renders the 17 frames and checks each
  against the same description with the feature-533 tolerances. Impact: FR-R02G2408-003, 004; SC-R02G2408-003.
- Q: How is memory measured and what releases are checked? → A: on the simulator, 12 cycles of open (prepare seed 0,
  level 1), draw 3 frames at tier 0, send a memory warning, draw 1 frame, close (teardown); the footprint is read with
  `ProcessMemory.footprint()` after each cycle; every reading of cycles 2 … 12 stays within 16 MB of cycle 1's reading,
  applied only when the memory test class runs alone (`TEST_RUNNER_CRYSTAL_QUARRY_MEMORY_ISOLATED=1`, passed by
  xcodebuild as `CRYSTAL_QUARRY_MEMORY_ISOLATED`; in the full parallel suite the readings are only printed). After
  each close and each memory warning the board scene holds no GPU objects of its own (`liveObjectCount` is 0) and the
  next frame rebuilds them. An unavailable footprint fails with a named reason. Impact: FR-R02G2408-005;
  SC-R02G2408-004.
- Q: How do CI and the local command report, which existing tests may change, and when may the baseline be pinned? →
  A: CI's `round02-host-tests` job keeps its two halves and adds to half b, after "Erosion Painter regression (host)",
  a named step "Crystal Quarry regression (host)" that runs the `CrystalQuarryRegression` filter alone; no change to
  the halves' filters (half b already includes `CrystalQuarry`). The local command
  `python3 scripts/crystal_quarry_regression.py` runs the host regression filter and then the simulator regression
  test classes through `xcodebuild_package.py --only-testing` on `sim-27.2`, and prints one summary line per part with
  pass or fail and the first failing name, then an overall line; its exit code is non-zero on any failure; `--dry-run`
  prints the commands and `--skip-simulator` runs the host part only; the script tests cover it. No existing test
  changes. The baseline is pinned at this feature's implement step only once R02-G24-05 (teaching), 06 (polish:
  lights, blaze fades) and 07 (saves) are recorded in the migration ledger, which the gate order guarantees before
  R02-G24-08 is recorded; if implement reaches the golden-file task earlier, that task waits while the solver
  regression, the memory check, the command and the CI step proceed, and any later change to the picture regenerates
  the file with the switch in the same commit. Impact: FR-R02G2408-006, 007, 008; SC-R02G2408-005, 006.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every level stays solvable as certified (Priority: P1) 🎯

A player can trust that every one of the 100 levels can still be won — every target gem exposed by splits along the
level's cleavage planes and lifts of the freed pieces, without cleaving or carrying a critical gem, without leaving a
piece unsupported and within the energy and the action budget, then the commit — and that the certified actions are
still the fewest that do it, after any change to the code.

**Why this priority**: an unwinnable level, or a level whose certified solution is no longer the shortest, is the
worst failure a puzzle can ship.

**Independent Test**: the regression replays each level's stored witness and re-runs the certifying search on each
level; any difference from the certified solution fails with the level number.

**Acceptance Scenarios**:

1. **Given** the 100 certified levels and their witness files, **When** the regression runs, **Then** each witness
   replays to a win on exactly its commit and the search finds exactly the certified actions, with the same counts of
   plans judged below the plan's depth and the same nearest miss, within its work bound.
2. **Given** a level or witness that was altered, **When** the regression runs, **Then** it fails and names the level
   and the part that differs.

### User Story 2 - The picture does not drift (Priority: P1)

The quarry backdrop and floor, the slate pieces with their strata and bevels, bedrock, the chunk edges, the fracture
lines and their ghosts, the grooves, the seams and their molten cores, the target stars and facets, the critical discs
and rings, the plain gems, the plane lines and the selected plane, the lift outlines, the energy gauge with its ticks,
the pips and the actions bars stay where the rules say they are and in the palette, at every quality tier, so a later
visual change cannot silently move or recolour them.

**Why this priority**: a gem, seam or gauge drawn in the wrong place or colour misleads the player about which rock
holds a target and what a split will cost.

**Independent Test**: for a fixed set of golden frames (levels, tiers and play states), the code computes the expected
frame description; its digest equals the pinned digest, and the simulator's rendered frame matches the description
within stated tolerances.

**Acceptance Scenarios**:

1. **Given** the golden set, **When** frames are rendered on the simulator, **Then** every frame matches its CPU
   description within the feature-533 tolerances.
2. **Given** a change to the scene geometry, palette, material table or camera, **When** the regression runs, **Then**
   the pinned digest no longer matches and the regression fails until the baseline is regenerated on purpose.

### User Story 3 - Memory stays bounded (Priority: P2)

A player who opens and closes the game many times, or plays a long session, does not see the app grow until the system
ends it.

**Independent Test**: on the simulator, opening, drawing and closing the experience repeatedly and receiving memory
warnings keeps the app's memory footprint within a fixed bound of the first cycle and releases the game's GPU objects.

**Acceptance Scenarios**:

1. **Given** repeated open-draw-warn-close cycles, **When** the footprint is read after each, **Then** every reading
   after the first stays within the bound of the first, and no GPU object of the game remains after a close or a
   warning.

### User Story 4 - The checks run on every change (Priority: P2)

The project's continuous integration runs the host part of the regression on every push, and one documented local
command runs the whole regression, so a regression is caught before a gate is recorded.

**Independent Test**: the workflow runs the solver and golden-description checks; the local command runs host and
simulator parts and reports one summary.

**Acceptance Scenarios**:

1. **Given** a push, **When** the workflow runs, **Then** a named Crystal Quarry regression step runs and passes.
2. **Given** the local command, **When** it runs, **Then** it prints one line per part with pass or fail and exits
   non-zero on any failure.

### Edge Cases

- **A baseline that must change on purpose:** regenerating it is an explicit step with an environment switch, never
  automatic, and the new digest is committed with the change.
- **A search that would exceed its bound:** the check fails with the level number instead of hanging; the bound is
  the solver's 50,000 plans judged, about 27 times the largest catalog search (1,840, level 94).
- **The deepest levels:** the band-5 searches are the most expensive, so the solver part runs in groups and every test
  stays under 10 seconds.
- **Tutorial levels (1 … 3):** the replay dismisses the tutorial after `begin`, and the fingerprint after that is
  checked as stored.
- **Frames at a tier whose detail differs:** positions and counts shared by all tiers are checked against the same
  reference; the tier-only parts (bevel segments, sparkle points, dust motes, glow shells) are not described.
- **Planned and committed states:** a frame while planning draws the predicted report as a ghost (fracture ghosts,
  lifted pieces raised 0.05, dashed outlines); after a commit the pieces are inset and lifted by the lift fraction.
  Each golden frame names its state and lift fraction, and broken marks appear only on a failed play.
- **Memory measurement noise:** the bound applies after a warm-up cycle, not to a single sample.
- **A slower CI runner:** no wall-clock assertion runs on CI; time bounds are counted in solver work.
- **A missing, unreadable or incomplete golden manifest:** the regression fails naming the file and the frame; it is
  never regenerated without the explicit switch.
- **Layout and aspect:** this feature changes no interface; golden frames use one size.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R02G2408-001**: The regression MUST replay every certified level's witness to a win on exactly its commit,
  with its stored per-action fingerprints, digests and report, and MUST re-run the certifying search on every level,
  requiring the certified actions, the recorded counts of plans judged below the plan's depth, the recorded nearest
  miss and the recorded work, within the search's work bound.
- **FR-R02G2408-002**: An altered level, plan or witness MUST make the regression fail, naming the level and the
  differing part, for each kind of alteration listed in the clarifications.
- **FR-R02G2408-003**: A golden set of 17 frames (five levels at three tiers, the hero frame and the failed frame)
  MUST have a code-computed description (positions, counts, values, palette and material table, as settled in the
  clarifications) pinned in the repository with its digest; a recomputed description matches when its digest is
  equal or every position lies within one 1/8-pixel quantum and every other value is equal.
- **FR-R02G2408-004**: Rendered frames of the golden set on the simulator MUST match their descriptions within the
  feature-533 tolerances; regenerating a baseline MUST need the explicit switch `CRYSTAL_QUARRY_WRITE_GOLDEN=1`.
- **FR-R02G2408-005**: Repeatedly opening, drawing and closing the experience with memory warnings MUST keep the
  footprint growth within 16 MB of the first cycle and MUST release the game's GPU objects after each close and
  each warning.
- **FR-R02G2408-006**: The continuous-integration workflow MUST run the host part of the regression on every push in a
  named step; one documented local command MUST run the host and simulator parts with one summary.
- **FR-R02G2408-007**: The regression MUST be deterministic (fixed seeds, no clock, no random source) and short (each
  test under 10 seconds), and MUST NOT change the game's rules, levels, witnesses or state.
- **FR-R02G2408-008**: Existing tests MUST pass unchanged; new public names are documented; the reference regression
  passes.

### Key Entities

- **Solver fixture**: a certified level, its manifest entry, its certified plan and its witness file.
- **Golden frame**: a level, a tier, a play state (stage, plan and lift fraction), a frame time and a size, with its
  code-computed description and digest.
- **Golden manifest**: the list of golden frames with their pinned descriptions and digests, regenerated only on
  purpose.
- **Memory cycle**: one open, draw, warn and close of the experience with the footprint measured after it.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R02G2408-001**: All 100 levels replay their witnesses and re-plan to their certified actions within the search's
  work bound; 100 of 100.
- **SC-R02G2408-002**: Each kind of alteration listed in the clarifications is detected and named on each of levels
  1, 41 and 81 (bands 1, 3 and 5); every kind of every level.
- **SC-R02G2408-003**: Every one of the 17 golden frames matches its description within tolerance and every recomputed
  description matches its pinned entry; 17 of 17.
- **SC-R02G2408-004**: Over 12 open-draw-warn-close cycles, every footprint reading of cycles 2 … 12 stays within 16 MB
  of cycle 1's, and the game's GPU objects are released after each close and each memory warning.
- **SC-R02G2408-005**: The workflow runs the host part on every push and passes; the local command runs all parts and
  prints one summary line per part and an overall line.
- **SC-R02G2408-006**: Existing tests pass; the reference regression passes 7 of 7; each test finishes in under 10
  seconds.
- **SC-R02G2408-007** {device}: after ImplementationLock-100, frame time and memory at each tier are recorded on
  D1/D2/D3.

## Assumptions

- The 100 levels, witnesses and solver of feature 532 and the renderer and CPU reference of feature 533 (with the
  view orbit and gestures of feature 534, the teaching of feature 535, the polish of feature 536 and the saves of
  feature 537) are the sources of truth; this feature adds checks, not rules.
- The golden baseline is pinned only once R02-G24-05 … 07 are recorded, so the picture it pins is final for this game;
  the solver part does not wait for them.
- The memory bound is a conservative simulator bound; device bounds come from the device campaign.
- Golden descriptions are compared with tolerances because GPU rasterization differs slightly between simulators.

## Traceability

| Source item (round2.md R2-G24-08) | Requirement |
|---|---|
| CPU solver fixtures | FR-R02G2408-001, 002 |
| Screenshot baselines (code-only) | FR-R02G2408-003, 004 |
| Memory checks | FR-R02G2408-005 |
| CI | FR-R02G2408-006 |
| Deterministic tests, error handling, observability | FR-R02G2408-002, 007 |
| Accessibility, copyright/originality | unchanged from R02-G24-06 and R02-G24-03 (code-only visuals) |
| Schema migration | none: the golden manifest has schema 1; saves stay with R02-G24-07 |
| Excluded scope | device measurements (SC-R02G2408-007), price, per-game app |
