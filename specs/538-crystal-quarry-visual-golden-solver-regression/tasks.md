# Tasks: R02-G24-08 — Crystal Quarry: visual golden and solver regression

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/](contracts/), [quickstart.md](quickstart.md). Gate R02-G24-08 (migration ledger). Evidence:
`python3 scripts/migration_ledger.py run-check --gate R02-G24-08 --name <check> -- <command>` (never a scratchpad path;
recorded only after every agent has reported). Commit after every task with its check record (no trailers). Seed 2_539;
tests stay short (< 10 s each); no wall-clock assertion. No agent runs host tests while a baseline or chain runs.
Features 535 … 537 (R02-G24-05 … 07) must be recorded before T-R02G2408-001 and before the golden baseline is written,
so the baseline is written on final code; the solver regression (T-R02G2408-002) may be drafted earlier (spec Q5).

## Phase 1: Setup

- [X] T-R02G2408-001 Baselines on the committed tree after R02-G24-07 is recorded: `--name baseline-host`, `--name — Verified 2026-11-29: run-checks R02-G24-08/baseline-host, baseline-timing, baseline-round02-1, -2, -3c, -3e, -3f all exit=0 after R02-G24-07's record
  baseline-timing`, `--name baseline-round02-1`, `-2`, `-3c`, `-3e`, `-3f` (the five round-two filters, chunk 1
  `VoxelOrigami|MyceliumArchitect|ErosionPainter|CrystalQuarry`)

## Phase 2: Story 1 — every level stays solvable as certified (P1) 🎯

- [X] T-R02G2408-002 [P] [US1] Create — Verified 2026-11-29: run-check R02-G24-08/host exit=0: CrystalQuarryRegressionSolverTests 16 tests (100 levels in 10 groups, 16 alteration kinds on levels 1, 41, 81; on the complete seam graphs of levels 1 and 41 the seam-endpoint alteration removes a seam)
  `Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarryRegressionSolverTests.swift` (agent B: for every
  level in ten groups of 10, "the generated level (`CrystalQuarryExperienceCore.generated(number:)`) equals its
  witness's level part by part (id, seed, difficulty, width, height, chunk seeds, bedrock, nodes, seams, planes,
  energy, budget, tutorial) and by fingerprint; the witness's actions replay on a fresh play (`freshPlay(of:)`: begun,
  the tutorial dismissed on levels 1 … 3) to a win on exactly the final `commit` and not before (no proper prefix of
  the planning actions followed by `commit` wins), within the energy and the action budget, with exactly its
  fingerprints (after `begin`, after `dismissTutorial` on levels 1 … 3, then one per action), its per-action plan
  digests and its report; `solve` at the band's plan length (`CrystalQuarryBandProfile.plan`: 2, 2, 3, 3, 4) returns
  exactly the witness's actions, with `countsByDepth` at the depth below the plan equal to the counterexample's
  `plans` and their sum equal to the difficulty's `searchedBelow`, `nearestMissLoss`, `nearestMiss` and
  `nearestMissFailure` equal to its `nearestMiss`, `plan` and `failure`, and `work` equal to the difficulty's `work`
  and ≤ 50,000 (`workBound`; counted, never timed; the largest is 1,840, level 94)"; the 16 alteration kinds of
  clarification Q2 applied to copies of levels 1, 41 and 81 (the lattice size, a chunk seed's cell, the bedrock set, a
  cleavage plane, a node's cell, a node's kind, a seam's endpoint, a seam's critical flag, the energy, the action
  budget, the tutorial flag, each rebuilt through the public level initialiser from a fixed candidate list, the first
  accepted copy whose fingerprint changes, a refused construction itself a named failure; a plan action; a witness
  action the commit does not win with, a per-action fingerprint or a per-action plan digest; the counterexample's
  `plans` count), cells, planes and values chosen from seed 2_539 (indices tried from seed mod count, around), each
  failing naming the level and the part ("level 41: seam differs (…)"), the unaltered input giving no failure);
  `--name host -- swift test --package-path Packages/ExperiencesRound02 --filter CrystalQuarryRegressionSolverTests`

## Phase 3: Story 2 — the picture does not drift (P1)

- [X] T-R02G2408-003 [US2] Extract the internal `gaugeTicks(_:)` (the tick x positions `gauge(_:_:)` draws: every 10 — Verified 2026-11-29: run-check R02-G24-08/host-geometry exit=0 (CrystalQuarry filter 307 tests incl. geometry and render: gaugeTicks extraction keeps output unchanged); golden-frames.json written with CRYSTAL_QUARRY_WRITE_GOLDEN=1 after R02-G24-05 … 07 recorded; CrystalQuarryGolden added to RELEASE_FORBIDDEN
  energy units from 0 to the energy, plus the spent boundary unless it coincides) in
  `Packages/ExperiencesRound02/CrystalQuarry/Core/Presentation/CrystalQuarrySceneGeometry.swift` and call it from
  `gauge(_:_:)`, output unchanged (`--name host-geometry -- swift test --package-path Packages/ExperiencesRound02
  --filter CrystalQuarry`; the existing geometry and render tests prove it); create
  `Packages/ExperiencesRound02/CrystalQuarry/Core/Presentation/CrystalQuarryGolden.swift` (DEBUG or
  VISUALCORE_AUTOMATION; "17 frames: levels 1, 21, 41, 61, 81 at tiers 0 … 2, each after all of the witness's
  planning actions but not the `commit` (stage playing, the predicted report drawn as ghosts, lifted pieces raised
  0.05, dashed outlines), presentation time 0, lift fraction 0, the authored orbit, no preview and no inspected cell,
  plus the `hero` frame (level `levelNumber(forSeed: manifestSeed)` = 1 after `heroEntries`: the certified plan and
  the commit, won, tier 0, lift fraction 1) and the `failed` frame (level 1 at tier 0 after an immediate `commit` of
  the start plan, failing `buried`, lift fraction 1); at 1,152 × 768: the CPU reference points of
  `referencePoints(_:)` (largest chunk, every gem, every critical ring, the selected plane, the first fracture, every
  lifted piece, the gauge margin, the first actions bar), positions rounded to 1/8 px and a point behind the eye or a
  missing element null; the counts and values of the spec's clarification Q3 (gauge ticks from `gaugeTicks(_:)`,
  broken elements 0 on an open or won level); every colour of `CrystalQuarryPalette.all` (module-internal, 27 today)
  as 8-bit sRGB and every `CrystalQuarryMaterial` code with its name (30 today, codes 0 … 29), both taken whole; the
  tier-only parts not described; JSON with sorted keys; SHA-256 via `StableHash.sha256Hex`"; manifest; compare with
  the one-quantum fallback and the pinned-digest self-check), generate
  `Packages/ExperiencesRound02/CrystalQuarry/golden-frames.json` (schema 1) with `CRYSTAL_QUARRY_WRITE_GOLDEN=1` only
  once R02-G24-05 … 07 are recorded, and add `CrystalQuarryGolden` to `RELEASE_FORBIDDEN` in
  `scripts/release_check.py`
- [X] T-R02G2408-004 [P] [US2] Create — Verified 2026-11-29: run-check R02-G24-08/host-2 exit=0: CrystalQuarryRegressionGoldenTests 13 tests (17 frames match pinned descriptions, digest self-check, named failures for moved positions, colours, materials, counts, values, missing/unknown frames, schema, unreadable file, hand edits; writer tried on a temporary file)
  `Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarryRegressionGoldenTests.swift` (agent C: the fixed
  set of 17 frames in order; every frame's recomputed description matches its pinned one; each pinned digest equals
  the digest of its pinned description; a moved position beyond a quantum, a changed colour, material entry, count or
  value, a missing frame, an unknown frame, schema ≠ 1, a missing or unreadable file and a hand-edited description all
  fail naming the file or frame and the first differing value; the file is rewritten only with the switch, tried on a
  temporary file); `--name host-2 -- swift test --package-path Packages/ExperiencesRound02 --filter
  CrystalQuarryRegressionGoldenTests`

## Phase 4: Stories 2 and 3 — simulator frames and memory (P1, P2)

- [X] T-R02G2408-005 [US2] [US3] Create — Verified 2026-11-29: run-checks R02-G24-08/sim-27 exit=0 (CrystalQuarryExperienceTests 75 tests on sim-27.2: 17 golden frames drawn and checked against their descriptions) and sim-27-memory exit=0 (12 cycles, isolated, within 16 MB; liveObjectCount 0 after each close and warning)
  `Packages/ExperiencesRound02/CrystalQuarry/ExperienceTests/CrystalQuarryRegressionGoldenFrameTests.swift` and
  `Packages/ExperiencesRound02/CrystalQuarry/ExperienceTests/CrystalQuarryRegressionMemoryTests.swift` (agent C: the
  17 frames opened through the session, their actions issued, the tier pinned, drawn at 1,152 × 768 (an open level at
  any time, a committed one at the settled time, lift fraction 1) and checked against their descriptions with the
  feature-533 tolerances of `CrystalQuarryTest` (6-pixel clearance, colour tolerances); points on screen where the
  description puts them; 12 open-draw-warn-close cycles (prepare seed 0, level 1, 3 frames at tier 0, a memory
  warning, 1 frame, teardown) with `ProcessMemory.footprint()`, cycles 2 … 12 within 16 MB of cycle 1 when
  `TEST_RUNNER_CRYSTAL_QUARRY_MEMORY_ISOLATED=1`, readings printed otherwise; the board scene's `liveObjectCount` 0
  after each close and warning and rebuilt by the next frame; an unavailable footprint fails with a named reason);
  `--name sim-27 -- python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound02 --scheme
  ExperiencesRound02-Package --destination sim-27.2 --action test --only-testing CrystalQuarryExperienceTests`;
  `--name sim-27-memory` (the same with `TEST_RUNNER_CRYSTAL_QUARRY_MEMORY_ISOLATED=1` and `--only-testing
  CrystalQuarryExperienceTests/CrystalQuarryRegressionMemoryTests`)

## Phase 5: Story 4 — the checks run on every change (P2)

- [X] T-R02G2408-006 [P] [US4] Create `scripts/crystal_quarry_regression.py` (agent B: host filter — Verified 2026-11-29: run-check R02-G24-08/regression exit=0 (scripts/crystal_quarry_regression.py: host filter CrystalQuarryRegression, then the simulator golden-frame and memory classes on sim-27.2 isolated); CrystalQuarryRegressionTests 6 tests pass; CI step 'Crystal Quarry regression (host)' added to half b
  `CrystalQuarryRegression`, then the simulator classes `CrystalQuarryRegressionGoldenFrameTests` and
  `CrystalQuarryRegressionMemoryTests` through `xcodebuild_package.py --only-testing` on `sim-27.2` with the isolation
  variable; one summary line per part with pass or fail and the first failing name, then an overall line; non-zero exit
  on any failure; `--dry-run` and `--skip-simulator`; usage lines naming this script) and its test class
  `CrystalQuarryRegressionTests`, handed over as a separate file and inserted by the lead into
  `scripts/test_scripts.py`, and add the named step "Crystal Quarry regression (host)" to half b of the
  `round02-host-tests` job in `.github/workflows/ci.yml`, after "Erosion Painter regression (host)" (no filter
  change; half b already includes `CrystalQuarry`); `--name regression -- python3 scripts/crystal_quarry_regression.py`

## Phase 6: Regression, documentation and close

- [X] T-R02G2408-007 Docs: `docs/architecture/crystal-quarry.md` (regression net), — Verified 2026-11-29: docs updated (architecture regression net, package README, automatedtesting.md); run-checks round02-host-1, -2, -3c, -3e, -3f exit=0
  `Packages/ExperiencesRound02/README.md`, `docs/automatedtesting.md`; `--name round02-host-1`, `-2`, `-3c`, `-3e`,
  `-3f` (the chunks of T-R02G2408-001)
- [X] T-R02G2408-008 No Stage One breakage: `--name rendering-27`, `--name rendering-26`, `--name experiences`, — Verified 2026-11-29: run-checks R02-G24-08/rendering-27, rendering-26, experiences, host-full, app-unit all exit=0
  `--name host-full`, `--name app-unit`
- [X] T-R02G2408-009 Reference regression chunk 1 (`--name reference-1`) — Verified 2026-11-29: run-check R02-G24-08/reference-1 exit=0
- [X] T-R02G2408-010 Reference regression chunk 2 (`--name reference-2`) — Verified 2026-11-29: run-check R02-G24-08/reference-2 exit=0
- [X] T-R02G2408-011 Script tests, run alone (`--name script-tests -- python3 scripts/test_scripts.py`; no run-check or — Verified 2026-11-29: run-check R02-G24-08/script-tests exit=0 (run alone)
  tick meanwhile)
- [ ] T-R02G2408-012 {device} After ImplementationLock-100, on D1, D2 and D3: frame time and memory of the golden levels
  at each tier (SC-R02G2408-007). Not run before the lock.
- [X] T-R02G2408-013 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then seal and record; — Verified 2026-11-29: /speckit-converge 2026-11-29: converged, nothing appended (T-012 device task open until ImplementationLock-100); README row and gate list updated; seal and record follow
  README row and gate list updated

## Dependencies and parallel work

001 → {002 (agent B), 003 (lead) → 004 (agent C), 005 (agent C), 006 (agent B)} → 007 … 011, 013. 012 is a {device}
task outside this campaign. Within 003 the `gaugeTicks(_:)` extraction comes first and the golden file is written only
once R02-G24-05 … 07 are recorded; if they are not, the golden-file step waits while 002, 005's memory class and 006
proceed. Agent B may draft 002 in an isolated copy before 001 (the solver, levels and witnesses are fixed since
R02-G24-02), but runs no host tests while the lead's baselines or chain run. Shared files (scene geometry, golden
source, golden manifest, release list, workflow, script tests, docs) stay with the lead. MVP: Story 1. Requirement
coverage: FR-R02G2408-001/002 → 002; FR-R02G2408-003/004 → 003, 004, 005; FR-R02G2408-005 → 005; FR-R02G2408-006 →
006; FR-R02G2408-007 → 002 … 006; FR-R02G2408-008 → 007 … 011. Success criteria: SC-R02G2408-001 → 002;
SC-R02G2408-002 → 002; SC-R02G2408-003 → 003, 004, 005; SC-R02G2408-004 → 005; SC-R02G2408-005 → 006, 011;
SC-R02G2408-006 → 007 … 010; SC-R02G2408-007 → 012.
