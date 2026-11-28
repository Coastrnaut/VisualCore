# Feature Specification: R02-G22-08 — Mycelium Architect: visual golden and solver regression

**Feature Branch**: `518-mycelium-architect-visual-golden-solver-regression` (spec directory only; work on `main`)

**Created**: 2026-11-28

**Status**: Clarified

**Ledger gate**: R02-G22-08 (migration ledger, game feature of experience R02-G22) · ID namespace FR-R02G2208-###,
SC-R02G2208-###, T-R02G2208-###

**Input**: User description: the archived R02-G22-08 `/speckit-specify` prompt (round2.md), verbatim in the invocation:
"Execute CPU solver fixtures, screenshot baselines, memory checks and CI" for Mycelium Architect, with the canonical
overrides of ADR-0009 and Auto-Creator.md sections 19 and 21.

Canonical overrides:
- **Feature directory and ids:** `specs/518-mycelium-architect-visual-golden-solver-regression`; FR-R02G2208-###,
  SC-R02G2208-###, T-R02G2208-###.
- **Packaging (ADR-0009):** experience R02-G22 (`r02-g22.mycelium-architect`, free; a registered candidate since
  R02-G22-03) in `Packages/ExperiencesRound02/MyceliumArchitect`. No app target, bundle identifier, XcodeGen scheme or
  store listing.
- **Superseded parts of the source prompt:** price, "no IAP", the Round 2 lock and per-round device campaign, the
  "content count 84" figure (the 100 certified levels of R02-G22-02 stand) and the paths `Apps/MyceliumArchitect` and
  `Packages/GameModules/MyceliumArchitectCore`. "Screenshot baselines" are code-computed frame descriptions compared
  with rendered frames (no stored images; visuals are code). **Device-only items:** frame time and memory on D1–D3
  after ImplementationLock-100. **Owner-only items:** none.
- **Model:** feature 508 (Binary Gardens' visual golden and solver regression), adapted to the board, the growth and
  the gauges of Mycelium Architect.

## Clarifications

### Session 2026-11-28

Answered autonomously under the owner's standing delegation, safest well-supported option each time, following feature
508's answers where the games agree. Facts checked in committed code (read-only, 2026-11-28):
`MyceliumArchitectSolver.solve(_:maxDepth:)` certifies a level by a breadth-first search over arrangements (expanded in
ascending loss within a depth, judged by the growth), returning `actions` (the plan, then `run`), `work` (arrangements
judged, the start included), `countsByDepth`, `nearestMissLoss`, `nearestMiss` and `nearestMissFailure`, bounded by
`workBound` = 20,000; the largest catalog work is 2,219 (level 92); the 100 witness files
`docs/games/mycelium-architect/levels/NNN.witness.json` hold the number, the level, the actions, the per-action state
digests and fingerprints, the report, the counterexample (`depth`, `arrangements`, `nearestMiss`, `arrangement`,
`failure`, `failureWords`), the difficulty (`work` included) and the skipped count; the catalog test pins the catalog
digest (`3a2b82b6…b040`); the feature-513 render tests draw at 1,152 × 768, frame time 0, levels 1, 21, 41, 61 and 81
with the certified plan made and the full growth shown, at tiers level-0 … level-2, with FrameChecks probes and
tolerances; `MyceliumArchitectPalette.all` (module-internal) has 24 named colours; `MyceliumArchitectMaterial` has 24
cases, codes 0 … 23; the board scene's `release()` frees its renderers and `liveObjectCount` counts them, and the
presenter calls `release()` at teardown and on a memory warning; the hero scenario plays level 1's certified plan
without the run and shows the hero pulse; the CI job `round02-host-tests` half b's filter includes `MyceliumArchitect`
and half b carries one named regression step per game ("Binary Gardens regression (host)" the latest);
`ProcessMemory.footprint()` reads the footprint; Binary Gardens' `scripts/binary_gardens_regression.py` and
`golden-frames.json` are the models.

- Q: What exactly does the solver regression check, and how is "within its work bound" measured? → A: for every one of
  the 100 levels: the generated level (`MyceliumArchitectExperienceCore.generated(number:)`) equals its witness's level
  part by part and by fingerprint; the witness's actions replay on a fresh play (begun, the tutorial dismissed on
  levels 1 … 3) to a win on exactly the final `run` and not before (no proper prefix of the arrangement actions
  followed by `run` wins), within the budget, with exactly its fingerprints (after `begin`, after the tutorial's dismissal on levels
  1 … 3, then one per action), its per-action state digests and its terminal report; and `solve` at the band's plan length returns exactly the witness's actions, with the arrangements judged at
  the depth below the plan equal to the counterexample's `arrangements`, `nearestMissLoss` and `nearestMiss` equal to
  its `nearestMiss` and `arrangement`, and `work` at most `workBound` and equal to the witness difficulty's `work`
  (counted, never timed). The run is split into 10 tests of 10 levels, each under 10 s. Impact: FR-R02G2208-001;
  SC-R02G2208-001.
- Q: Which alterations must the regression detect and how is each named? → A: sixteen kinds, each applied to a copy of
  level 1 (band 1, tutorial), 41 (band 3) or 81 (band 5) and each producing a failure message naming the level and the
  part: a terminal's cell, a toxin cell, a rock cell, a fixed nutrient, a placement site, the root's cell, the growth
  strength or reach, the curvature or obstacle penalty, the pulses, the nutrient budget, the weight limit, the action
  budget, the seed limit or a starting seed (each rebuilt through the level initialiser, the first copy the level rules
  accept and whose fingerprint changes; a refused construction is itself a failure naming the part); a plan action; a
  witness action, a per-action fingerprint or a per-action digest; the counterexample's arrangements count. Altered
  cells are chosen from the fixed seed 2_518 (no random source). The unaltered input gives no failure. Impact:
  FR-R02G2208-002; SC-R02G2208-002.
- Q: What is a golden frame description, where is its digest pinned, and how is it regenerated? → A: the golden set is
  17 frames: levels 1, 21, 41, 61 and 81 at tiers 0, 1 and 2 (the feature-513 frame-check levels), each after all of the
  witness's arrangement actions but before the `run` (the predicted run the winning one), with the full growth shown
  (the pulses run), at presentation time 0, the authored view orbit, no preview and no inspected cell; plus the hero
  frame (the level the scenario manifest's hero scenario opens after its entries, tier 0) and the failed frame (level 1
  at tier 0 after an immediate `run`, so the broken marks are pinned). For each frame the Core computes, at 1,152 × 768:
  the projected pixel positions, rounded to 1/8 pixel (a point behind the eye is null), of the root's centre, every
  terminal's centre (terminal order), the first site, the weight gauge plate's left end, the first actions bar and the
  first terminal pip; the counts of sites, rocks, toxins, fixed and placed nutrients, blockers, seeds, grown cells at
  the shown pulse, blooms shown, open terminals, lit and total actions bars, lit and total terminal pips and broken
  elements; the shown pulse, the pulses run, the branch weight, the weight limit and the actions left; every palette
  colour of `MyceliumArchitectPalette.all` as 8-bit sRGB (24 today); and every material code with its name (24 today,
  codes 0 … 23). The palette and the material table are taken whole. The whole is serialized as JSON with sorted keys and
  hashed with SHA-256. The 17 descriptions and their digests live in
  `Packages/ExperiencesRound02/MyceliumArchitect/golden-frames.json`; the host test recomputes each: an equal digest
  passes; otherwise every position must lie within one 1/8-pixel quantum and every other value must be equal, or the
  test fails naming the frame and the first differing value; each pinned digest must also equal the digest of its pinned
  description. The file is rewritten only when `MYCELIUM_ARCHITECT_WRITE_GOLDEN=1` is set. The simulator test renders
  the 17 frames and checks each against the same description with the feature-513 tolerances. Impact:
  FR-R02G2208-003, 004; SC-R02G2208-003.
- Q: How is memory measured and what releases are checked? → A: on the simulator, 12 cycles of open (prepare seed 0,
  level 1), draw 3 frames at tier 0, send a memory warning, draw 1 frame, close (teardown); the footprint is read with
  `ProcessMemory.footprint()` after each cycle; every reading of cycles 2 … 12 stays within 16 MB of cycle 1's reading,
  applied only when the memory test class runs alone (`TEST_RUNNER_MYCELIUM_ARCHITECT_MEMORY_ISOLATED=1`; in the full
  parallel suite the readings are only printed). After each close and each memory warning the board scene holds no GPU
  objects of its own (`liveObjectCount` is 0) and the next frame rebuilds them. An unavailable footprint fails with a
  named reason. Impact: FR-R02G2208-005; SC-R02G2208-004.
- Q: How do CI and the local command report, which existing tests may change, and when may the baseline be pinned? →
  A: CI's `round02-host-tests` job keeps its two halves and adds to half b a named step "Mycelium Architect regression
  (host)" that runs the Mycelium Architect regression filter alone; no change to the halves' filters (half b already
  includes `MyceliumArchitect`). The local command `python3 scripts/mycelium_architect_regression.py` runs the host
  regression filter and then the simulator regression test classes through `xcodebuild_package.py --only-testing` on
  `sim-27.2`, and prints one summary line per part with pass or fail and the first failing name; its exit code is
  non-zero on any failure; `--dry-run` prints the commands and `--skip-simulator` runs the host part only; the script
  tests cover it. No existing test changes. The baseline is pinned now: features 514 … 517 (R02-G22-04 … 07) are
  recorded, so the picture it pins is final for this game. Impact: FR-R02G2208-006, 007, 008; SC-R02G2208-005, 006.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every level stays solvable as certified (Priority: P1) 🎯

A player can trust that every one of the 100 levels can still be won — every terminal reached by the growth without
toxin and within the weight limit, by placements and seeds within the budget, then the run — and that the certified
actions are still the fewest that do it, after any change to the code.

**Why this priority**: an unwinnable level, or a level whose certified solution is no longer the shortest, is the
worst failure a puzzle can ship.

**Independent Test**: the regression replays each level's stored witness and re-runs the certifying search on each
level; any difference from the certified solution fails with the level number.

**Acceptance Scenarios**:

1. **Given** the 100 certified levels and their witness files, **When** the regression runs, **Then** each witness
   replays to a win on exactly its final run and the search finds exactly the certified actions, with the same count of
   arrangements judged below the plan's depth and the same nearest miss, within its work bound.
2. **Given** a level or witness that was altered, **When** the regression runs, **Then** it fails and names the level
   and the part that differs.

### User Story 2 - The picture does not drift (Priority: P1)

The cave backdrop, the floor and grid, the sites, toxin pools, rocks, blockers and nutrient orbs, the emerald veins and
blooms, the seed sprouts, the root and terminal caps, the weight gauge with its limit tick, the terminal pips and the
actions bars stay where the rules say they are and in the palette, at every quality tier, so a later visual change
cannot silently move or recolour them.

**Why this priority**: a vein, cap or gauge drawn in the wrong place or colour misleads the player about the growth.

**Independent Test**: for a fixed set of golden frames (levels, tiers and shown pulses), the code computes the expected
frame description; its digest equals the pinned digest, and the simulator's rendered frame matches the description
within stated tolerances.

**Acceptance Scenarios**:

1. **Given** the golden set, **When** frames are rendered on the simulator, **Then** every frame matches its CPU
   description within the feature-513 tolerances.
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

1. **Given** a push, **When** the workflow runs, **Then** a named Mycelium Architect regression step runs and passes.
2. **Given** the local command, **When** it runs, **Then** it prints one line per part with pass or fail and exits
   non-zero on any failure.

### Edge Cases

- **A baseline that must change on purpose:** regenerating it is an explicit step with an environment switch, never
  automatic, and the new digest is committed with the change.
- **A search that would exceed its bound:** the check fails with the level number instead of hanging; the bound is
  20,000 arrangements judged, about nine times the largest catalog search (2,219).
- **The deepest levels:** the band-5 searches are the most expensive, so the solver part runs in groups and every test
  stays under 10 seconds.
- **Tutorial levels (1 … 3):** the replay dismisses the tutorial after `begin`, and the fingerprint after that is
  checked as stored.
- **Frames at a tier whose detail differs:** positions and counts shared by all tiers are checked against the same
  reference; the tier-only parts (tessellation, fuzz, spores, glow) are not described.
- **Memory measurement noise:** the bound applies after a warm-up cycle, not to a single sample.
- **A slower CI runner:** no wall-clock assertion runs on CI; time bounds are counted in solver work.
- **A missing, unreadable or incomplete golden manifest:** the regression fails naming the file and the frame; it is
  never regenerated without the explicit switch.
- **Layout and aspect:** this feature changes no interface; golden frames use one size.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R02G2208-001**: The regression MUST replay every certified level's witness to a win on exactly its final run,
  with its stored per-action fingerprints, digests and report, and MUST re-run the certifying search on every level,
  requiring the certified actions, the recorded counts of arrangements judged below the plan's depth, the recorded
  nearest miss and the recorded work, within the search's work bound.
- **FR-R02G2208-002**: An altered level, plan or witness MUST make the regression fail, naming the level and the
  differing part, for each kind of alteration listed in the clarifications.
- **FR-R02G2208-003**: A golden set of 17 frames (five levels at three tiers, the hero frame and the failed frame)
  MUST have a code-computed description (the positions, counts, values, palette and material table of clarification
  Q3) pinned in the repository with its digest; a recomputed description matches when its digest is equal or every
  position lies within one 1/8-pixel quantum and every other value is equal.
- **FR-R02G2208-004**: Rendered frames of the golden set on the simulator MUST match their descriptions within the
  feature-513 tolerances; regenerating a baseline MUST need the explicit switch `MYCELIUM_ARCHITECT_WRITE_GOLDEN=1`.
- **FR-R02G2208-005**: Repeatedly opening, drawing and closing the experience with memory warnings MUST keep the
  footprint growth within 16 MB of the first cycle and MUST release the game's GPU objects after each close and
  each warning.
- **FR-R02G2208-006**: The continuous-integration workflow MUST run the host part of the regression on every push in a
  named step; one documented local command MUST run the host and simulator parts with one summary.
- **FR-R02G2208-007**: The regression MUST be deterministic (fixed seeds, no clock, no random source) and short (each
  test under 10 seconds), and MUST NOT change the game's rules, levels, witnesses or state.
- **FR-R02G2208-008**: Existing tests MUST pass unchanged; new public names are documented; the reference regression
  passes.

### Key Entities

- **Solver fixture**: a certified level, its manifest entry, its certified plan and its witness file.
- **Golden frame**: a level, a tier, a shown pulse, a frame time and a size, with its code-computed description and
  digest.
- **Golden manifest**: the list of golden frames with their pinned descriptions and digests, regenerated only on
  purpose.
- **Memory cycle**: one open, draw, warn and close of the experience with the footprint measured after it.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R02G2208-001**: All 100 levels replay their witnesses and re-plan to their certified actions within the search's
  work bound; 100 of 100.
- **SC-R02G2208-002**: Each of the 16 kinds of alteration listed in the clarifications is detected and named; 16 of 16
  on each of levels 1, 41 and 81.
- **SC-R02G2208-003**: Every one of the 17 golden frames matches its description within tolerance and every recomputed
  description matches its pinned entry; 17 of 17.
- **SC-R02G2208-004**: Over 12 open-draw-warn-close cycles, every footprint reading of cycles 2 … 12 stays within 16 MB
  of cycle 1's, and the game's GPU objects are released after each close and each memory warning.
- **SC-R02G2208-005**: The workflow runs the host part on every push and passes; the local command runs all parts and
  prints one summary line per part and an overall line.
- **SC-R02G2208-006**: Existing tests pass; the reference regression passes 7 of 7; each test finishes in under 10
  seconds.
- **SC-R02G2208-007** {device}: after ImplementationLock-100, frame time and memory at each tier are recorded on
  D1/D2/D3.

## Assumptions

- The 100 levels, witnesses and solver of feature 512 and the renderer and CPU reference of feature 513 (with the
  orbit, ghosts and inspection ring of feature 514 and the eased lights of feature 516) are the sources of truth; this
  feature adds checks, not rules.
- The memory bound is a conservative simulator bound; device bounds come from the device campaign.
- Golden descriptions are compared with tolerances because GPU rasterization differs slightly between simulators.

## Traceability

| Source item (round2.md R2-G22-08) | Requirement |
|---|---|
| CPU solver fixtures | FR-R02G2208-001, 002 |
| Screenshot baselines (code-only) | FR-R02G2208-003, 004 |
| Memory checks | FR-R02G2208-005 |
| CI | FR-R02G2208-006 |
| Deterministic tests, error handling, observability | FR-R02G2208-002, 007 |
| Accessibility, copyright/originality | unchanged from R02-G22-06 and R02-G22-03 (code-only visuals) |
| Schema migration | none: the golden manifest has schema 1; saves stay with R02-G22-07 |
| Excluded scope | device measurements (SC-R02G2208-007), price, per-game app |
