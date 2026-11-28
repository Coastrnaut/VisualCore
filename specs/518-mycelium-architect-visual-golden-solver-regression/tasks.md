# Tasks: R02-G22-08 — Mycelium Architect: visual golden and solver regression

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/](contracts/), [quickstart.md](quickstart.md). Gate R02-G22-08 (migration ledger). Evidence:
`python3 scripts/migration_ledger.py run-check --gate R02-G22-08 --name <check> -- <command>` (never a scratchpad path;
recorded only after every agent has reported). Commit after every task with its check record (no trailers). Seed 2_518;
tests stay short (< 10 s each); no wall-clock assertion. No agent runs host tests while a baseline or chain runs.
Features 514 … 517 (R02-G22-04 … 07) are recorded, so the golden baseline is written on final code.

## Phase 1: Setup

- [X] T-R02G2208-001 Baselines on the committed tree after R02-G22-07 is recorded: `--name baseline-host`, `--name — Verified 2026-11-28: 2026-11-28: baseline-host, baseline-timing, baseline-round02-1/2/3c/3e/3f exit=0 (.autonomy/migration/checks/R02-G22-08.baseline-*.json)
  baseline-timing`, `--name baseline-round02-1`, `-2`, `-3c`, `-3e`, `-3f` (the five round-two filters, chunk 1 with
  `MyceliumArchitect`)

## Phase 2: Story 1 — every level stays solvable as certified (P1) 🎯

- [X] T-R02G2208-002 [P] [US1] Create `Packages/ExperiencesRound02/MyceliumArchitect/CoreTests/MyceliumArchitectRegressionSolverTests.swift` (agent B: for every — Verified 2026-11-28: 2026-11-28: host exit=0 (MyceliumArchitectRegressionSolverTests: 16 tests — all 100 levels in 10 groups match their witnesses and re-solve exactly within 20,000; sixteen alterations named on levels 1, 41, 81)
  level in ten groups of 10, "the generated level equals its witness's level (part by part and by fingerprint); the
  witness's actions replay on a fresh play to a win on exactly the final run and not before, within the budget, with its
  fingerprints (after begin, after the tutorial on levels 1 … 3, then one per action), digests and report; solve at the
  band's plan length returns exactly the witness's actions with the arrangements judged below the plan's depth,
  nearestMissLoss, nearestMiss and work equal to the witness's, with work ≤ 20,000"; the sixteen named alterations of
  clarification Q2 applied to levels 1, 41 and 81 (a terminal's cell, a toxin cell, a rock cell, a fixed nutrient, a
  placement site, the root's cell, the growth strength or reach, the curvature or obstacle penalty, the pulses, the
  nutrient budget, the weight limit, the action budget, the seed limit or a starting seed; a plan action; a witness
  action, a per-action fingerprint or digest; the counterexample's arrangements count), cells and values chosen from seed
  2_518, each failing naming the level and the part, the unaltered input giving no failure); `--name host --
  swift test --package-path Packages/ExperiencesRound02 --filter MyceliumArchitectRegressionSolverTests`

## Phase 3: Story 2 — the picture does not drift (P1)

- [X] T-R02G2208-003 [US2] Create `Packages/ExperiencesRound02/MyceliumArchitect/Core/Presentation/MyceliumArchitectGolden.swift` (DEBUG or VISUALCORE_AUTOMATION; — Verified 2026-11-28: 2026-11-28: MyceliumArchitectGolden (DEBUG or VISUALCORE_AUTOMATION), golden-frames.json pinned (schema 1, 17 frames) with MYCELIUM_ARCHITECT_WRITE_GOLDEN=1; MyceliumArchitectGolden added to RELEASE_FORBIDDEN; host-2 exit=0
  "17 frames: levels 1, 21, 41, 61, 81 at tiers 0 … 2, each after all of the witness's arrangement actions but not the
  run, the full growth shown, presentation time 0, the authored orbit, no preview and no inspected cell, plus the hero
  frame of `scenario-manifest.json` at tier 0 (`MyceliumArchitectScenarios.heroPulse(_:)`) and the failed frame (level 1
  at tier 0 after an immediate run); at 1,152 × 768: the root, every terminal (terminal order), the first site, the
  weight gauge plate's left end, the first actions bar and the first terminal pip, positions rounded to 1/8 px and a
  point behind the eye null; the counts and values of the spec's clarification Q3; every colour of
  `MyceliumArchitectPalette.all` (module-internal) as 8-bit sRGB and every `MyceliumArchitectMaterial` code with its
  name; JSON with sorted keys; SHA-256"; manifest; compare with the one-quantum fallback and the pinned-digest
  self-check), generate `Packages/ExperiencesRound02/MyceliumArchitect/golden-frames.json` (schema 1) with `MYCELIUM_ARCHITECT_WRITE_GOLDEN=1`, and add
  `MyceliumArchitectGolden` to `RELEASE_FORBIDDEN` in `scripts/release_check.py`
- [X] T-R02G2208-004 [P] [US2] Create `Packages/ExperiencesRound02/MyceliumArchitect/CoreTests/MyceliumArchitectRegressionGoldenTests.swift` (agent C: every frame's — Verified 2026-11-28: 2026-11-28: host-2 exit=0 (MyceliumArchitectRegressionGoldenTests: 13 tests; full filter 300 Swift Testing + 33 XCTest pass)
  recomputed description matches its pinned one; each pinned digest equals the digest of its pinned description; a
  moved position beyond a quantum, a changed colour, material entry or count, a missing frame, an unknown frame, schema
  ≠ 1 and a hand-edited description all fail naming the frame and the first differing value; the file is rewritten only
  with the switch); `--name host-2 -- swift test --package-path Packages/ExperiencesRound02 --filter
  MyceliumArchitectRegressionGoldenTests`

## Phase 4: Stories 2 and 3 — simulator frames and memory (P1, P2)

- [X] T-R02G2208-005 [US2] [US3] Create `Packages/ExperiencesRound02/MyceliumArchitect/ExperienceTests/MyceliumArchitectRegressionGoldenFrameTests.swift` and — Verified 2026-11-28: 2026-11-28: sim-27 exit=0 (sim-27.2, MyceliumArchitectExperienceTests: 76 tests in 10 suites; 17 golden frames rendered against their descriptions; 12 memory cycles with releases checked)
  `Packages/ExperiencesRound02/MyceliumArchitect/ExperienceTests/MyceliumArchitectRegressionMemoryTests.swift` (agent C: the 17 frames rendered and checked against
  their descriptions with the feature-513 tolerances; points on screen where the description puts them; 12
  open-draw-warn-close cycles (prepare seed 0, level 1, 3 frames at tier 0, a memory warning, 1 frame, teardown) with
  `ProcessMemory.footprint()`, cycles 2 … 12 within 16 MB of cycle 1 when
  `TEST_RUNNER_MYCELIUM_ARCHITECT_MEMORY_ISOLATED=1`, readings printed otherwise; the board scene's `liveObjectCount` 0
  after each close and warning and rebuilt by the next frame; an unavailable footprint fails with a named reason);
  `--name sim-27 -- python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound02 --scheme
  ExperiencesRound02-Package --destination sim-27.2 --action test --only-testing MyceliumArchitectExperienceTests`

## Phase 5: Story 4 — the checks run on every change (P2)

- [X] T-R02G2208-006 [P] [US4] Create `scripts/mycelium_architect_regression.py` (agent B: host filter — Verified 2026-11-28: 2026-11-28: regression exit=0 (scripts/mycelium_architect_regression.py: host and simulator parts pass, memory bound isolated); test class MyceliumArchitectRegressionTests (6) in scripts/test_scripts.py; CI step 'Mycelium Architect regression (host)' in half b
  `MyceliumArchitectRegression`, then the simulator classes through `xcodebuild_package.py --only-testing` on
  `sim-27.2` with the isolation variable; one summary line per part with pass or fail and the first failing name;
  non-zero exit on any failure; `--dry-run` and `--skip-simulator`; usage lines naming this script) and its test class,
  handed over as a separate file and inserted by the lead into `scripts/test_scripts.py`, and add the named step
  "Mycelium Architect regression (host)" to half b of the `round02-host-tests` job in `.github/workflows/ci.yml` (no
  filter change); `--name regression -- python3 scripts/mycelium_architect_regression.py`

## Phase 6: Regression, documentation and close

- [X] T-R02G2208-007 Docs: `docs/architecture/mycelium-architect.md` (regression net), — Verified 2026-11-28: 2026-11-28: round02-host-1/2/3c/3e/3f exit=0; docs: architecture regression section, package README, automatedtesting
  `Packages/ExperiencesRound02/README.md`, `docs/automatedtesting.md`; `--name round02-host-1`, `-2`, `-3c`, `-3e`,
  `-3f` (the chunks of T-001)
- [X] T-R02G2208-008 No Stage One breakage: `--name rendering-27`, `--name rendering-26`, `--name experiences`, — Verified 2026-11-28: 2026-11-28: rendering-27, rendering-26, experiences, host-full, app-unit exit=0
  `--name host-full`, `--name app-unit`
- [X] T-R02G2208-009 Reference regression chunk 1 (`--name reference-1`) — Verified 2026-11-28: 2026-11-28: reference-1 exit=0 (.autonomy/migration/checks/R02-G22-08.reference-1.json)
- [X] T-R02G2208-010 Reference regression chunk 2 (`--name reference-2`) — Verified 2026-11-28: 2026-11-28: reference-2 exit=0 (.autonomy/migration/checks/R02-G22-08.reference-2.json)
- [X] T-R02G2208-011 Script tests, run alone (`--name script-tests`) — Verified 2026-11-28: 2026-11-28: script-tests exit=0, run alone (.autonomy/migration/checks/R02-G22-08.script-tests.json)
- [ ] T-R02G2208-012 {device} After ImplementationLock-100, on D1, D2 and D3: frame time and memory of the golden levels
  (SC-R02G2208-007). Not run before the lock.
- [X] T-R02G2208-013 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then seal and record; — Verified 2026-11-28: 2026-11-28: converge round 1 appended nothing (converged); README row and gate list updated
  README row and gate list updated

## Dependencies and parallel work

001 → {002 (agent B), 003 (lead) → 004 (agent C), 005 (agent C), 006 (agent B)} → 007 … 011, 013. 012 is a {device}
task outside this campaign. Agent B may draft 002 in an isolated copy before 001, but runs no host tests while the
lead's baselines or chain run. Shared files (golden source, release list, workflow, script tests, docs) stay with the
lead. MVP: Story 1. Requirement coverage: FR-001/002 → 002; FR-003/004 → 003, 004, 005; FR-005 → 005; FR-006 → 006;
FR-007 → 002 … 006; FR-008 → 007 … 011.
