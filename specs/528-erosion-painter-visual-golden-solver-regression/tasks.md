# Tasks: R02-G23-08 — Erosion Painter: visual golden and solver regression

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/](contracts/), [quickstart.md](quickstart.md). Gate R02-G23-08 (migration ledger). Evidence:
`python3 scripts/migration_ledger.py run-check --gate R02-G23-08 --name <check> -- <command>` (never a scratchpad path;
recorded only after every agent has reported). Commit after every task with its check record (no trailers). Seed 2_528;
tests stay short (< 10 s each); no wall-clock assertion. No agent runs host tests while a baseline or chain runs.
Features 514 … 517 (R02-G23-04 … 07) are recorded, so the golden baseline is written on final code.

## Phase 1: Setup

- [X] T-R02G2308-001 Baselines on the committed tree after R02-G23-07 is recorded: `--name baseline-host`, `--name — Verified 2026-11-29: baseline-host, baseline-timing, baseline-round02-1/2/3c/3e/3f exit=0 (.autonomy/migration/checks/R02-G23-08.baseline-*.json); rendering baseline: R02-G23-07's rendering runs exit 0
  baseline-timing`, `--name baseline-round02-1`, `-2`, `-3c`, `-3e`, `-3f` (the five round-two filters, chunk 1 with
  `ErosionPainter`)

## Phase 2: Story 1 — every level stays solvable as certified (P1) 🎯

- [X] T-R02G2308-002 [P] [US1] Create `Packages/ExperiencesRound02/ErosionPainter/CoreTests/ErosionPainterRegressionSolverTests.swift` (agent B: for every — Verified 2026-11-29: run-check R02-G23-08/host exit=0 (306 Swift Testing tests in 25 suites, 37 XCTest; all 100 levels re-certified: level parts, replay, prefixes, re-plan with counterexample and work; 15 level-part plus 3 witness/plan alteration kinds named). Artifacts now say eighteen kinds (the sixteen was carried over from feature 518)
  level in ten groups of 10, "the generated level equals its witness's level (part by part and by fingerprint); the
  witness's actions replay on a fresh play to a win on exactly the final run and not before, within the budget, with its
  fingerprints (after begin, after the tutorial on levels 1 … 3, then one per action), digests and report; solve at the
  band's plan length returns exactly the witness's actions with the arrangements judged below the plan's depth,
  nearestMissLoss, nearestMiss and work equal to the witness's, with work ≤ 20,000"; the eighteen named alterations of
  clarification Q2 applied to levels 1, 41 and 81 (a starting height, an editable cell, a canyon cell's target height or
  drain, a ridge's guard, a basin cell, an outlet, a rain site, a fixed cloud, the erosion rate, the capacity, the
  epochs, the rain amount, the reserve, the depth or drainage tolerance, the action budget or the cloud limit; a plan action; a witness
  action, a per-action fingerprint or digest; the counterexample's arrangements count), cells and values chosen from seed
  2_528, each failing naming the level and the part, the unaltered input giving no failure); `--name host --
  swift test --package-path Packages/ExperiencesRound02 --filter ErosionPainterRegressionSolverTests`

## Phase 3: Story 2 — the picture does not drift (P1)

- [X] T-R02G2308-003 [US2] Create `Packages/ExperiencesRound02/ErosionPainter/Core/Presentation/ErosionPainterGolden.swift` (DEBUG or VISUALCORE_AUTOMATION; — Verified 2026-11-29: golden source (17 frames, DEBUG/automation only) and pinned golden-frames.json (schema 1, 17 digests); ErosionPainterGolden added to RELEASE_FORBIDDEN; evidence run-check R02-G23-08/host-2 exit=0 with the T-004 tests
  "17 frames: levels 1, 21, 41, 61, 81 at tiers 0 … 2, each after all of the witness's arrangement actions but not the
  run, the epochs run shown, presentation time 0, the authored orbit, no preview and no inspected cell, plus the hero
  frame of `scenario-manifest.json` at tier 0 (`ErosionPainterScenarios.heroEpoch(_:)`) and the failed frame (level 1
  at tier 0 after an immediate run); at 1,152 × 768: the CPU reference points (grid centre, highest top, every outlet
  notch, every ridge, the first basin cell, every cloud, the largest streak, the ledger margin, the first actions bar), positions rounded to 1/8 px and a
  point behind the eye null; the counts and values of the spec's clarification Q3; every colour of
  `ErosionPainterPalette.all` (module-internal) as 8-bit sRGB and every `ErosionPainterMaterial` code with its
  name; JSON with sorted keys; SHA-256"; manifest; compare with the one-quantum fallback and the pinned-digest
  self-check), generate `Packages/ExperiencesRound02/ErosionPainter/golden-frames.json` (schema 1) with `EROSION_PAINTER_WRITE_GOLDEN=1`, and add
  `ErosionPainterGolden` to `RELEASE_FORBIDDEN` in `scripts/release_check.py`
- [X] T-R02G2308-004 [P] [US2] Create `Packages/ExperiencesRound02/ErosionPainter/CoreTests/ErosionPainterRegressionGoldenTests.swift` (agent C: every frame's — Verified 2026-11-29: run-check R02-G23-08/host-2 exit=0 (319 Swift Testing tests in 26 suites; 13 golden tests: fixed set, descriptions from the geometry, pinned file and digests, one-quantum fallback, every failure named)
  recomputed description matches its pinned one; each pinned digest equals the digest of its pinned description; a
  moved position beyond a quantum, a changed colour, material entry or count, a missing frame, an unknown frame, schema
  ≠ 1 and a hand-edited description all fail naming the frame and the first differing value; the file is rewritten only
  with the switch); `--name host-2 -- swift test --package-path Packages/ExperiencesRound02 --filter
  ErosionPainterRegressionGoldenTests`

## Phase 4: Stories 2 and 3 — simulator frames and memory (P1, P2)

- [X] T-R02G2308-005 [US2] [US3] Create `Packages/ExperiencesRound02/ErosionPainter/ExperienceTests/ErosionPainterRegressionGoldenFrameTests.swift` and — Verified 2026-11-29: run-check R02-G23-08/sim-27-3 exit=0 (77 tests in 10 suites on iOS 27.2: 17 golden frames against their descriptions, 3 memory tests) and sim-27-memory exit=0 (memory class alone with TEST_RUNNER_EROSION_PAINTER_MEMORY_ISOLATED=1, 12 cycles 28.71 to 29.06 MB, bound asserted); sim-27 and sim-27-2 exit=65: level 1's broken mark has no clear point (behind the far edge), so the mark is checked on a level-2 redraw and, with no clear point, by at least one broken pixel (140 seen)
  `Packages/ExperiencesRound02/ErosionPainter/ExperienceTests/ErosionPainterRegressionMemoryTests.swift` (agent C: the 17 frames rendered and checked against
  their descriptions with the feature-523 tolerances; points on screen where the description puts them; 12
  open-draw-warn-close cycles (prepare seed 0, level 1, 3 frames at tier 0, a memory warning, 1 frame, teardown) with
  `ProcessMemory.footprint()`, cycles 2 … 12 within 16 MB of cycle 1 when
  `TEST_RUNNER_EROSION_PAINTER_MEMORY_ISOLATED=1`, readings printed otherwise; the board scene's `liveObjectCount` 0
  after each close and warning and rebuilt by the next frame; an unavailable footprint fails with a named reason);
  `--name sim-27 -- python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound02 --scheme
  ExperiencesRound02-Package --destination sim-27.2 --action test --only-testing ErosionPainterExperienceTests`

## Phase 5: Story 4 — the checks run on every change (P2)

- [X] T-R02G2308-006 [P] [US4] Create `scripts/erosion_painter_regression.py` (agent B: host filter — Verified 2026-11-29: run-check R02-G23-08/regression exit=0 (host PASS, simulator PASS, overall PASS); the script's 6 tests in scripts/test_scripts.py pass (full script tests at T-011); CI step 'Erosion Painter regression (host)' added to round02 half b, no filter change
  `ErosionPainterRegression`, then the simulator classes through `xcodebuild_package.py --only-testing` on
  `sim-27.2` with the isolation variable; one summary line per part with pass or fail and the first failing name;
  non-zero exit on any failure; `--dry-run` and `--skip-simulator`; usage lines naming this script) and its test class,
  handed over as a separate file and inserted by the lead into `scripts/test_scripts.py`, and add the named step
  "Erosion Painter regression (host)" to half b of the `round02-host-tests` job in `.github/workflows/ci.yml` (no
  filter change); `--name regression -- python3 scripts/erosion_painter_regression.py`

## Phase 6: Regression, documentation and close

- [X] T-R02G2308-007 Docs: `docs/architecture/erosion-painter.md` (regression net), — Verified 2026-11-29: docs updated (architecture regression net, package README, automatedtesting.md); run-checks R02-G23-08/round02-host-1, -2, -3c, -3e, -3f all exit=0
  `Packages/ExperiencesRound02/README.md`, `docs/automatedtesting.md`; `--name round02-host-1`, `-2`, `-3c`, `-3e`,
  `-3f` (the chunks of T-001)
- [X] T-R02G2308-008 No Stage One breakage: `--name rendering-27`, `--name rendering-26`, `--name experiences`, — Verified 2026-11-29: run-checks R02-G23-08/rendering-27, rendering-26, experiences, host-full, app-unit all exit=0
  `--name host-full`, `--name app-unit`
- [X] T-R02G2308-009 Reference regression chunk 1 (`--name reference-1`) — Verified 2026-11-29: run-check R02-G23-08/reference-1 exit=0 (engine xcframework, projectM iOS simulator build, clean)
- [X] T-R02G2308-010 Reference regression chunk 2 (`--name reference-2`) — Verified 2026-11-29: run-check R02-G23-08/reference-2 exit=0 (4 of 4: projectM reference iOS 27 and 26, ANGLE rendering iOS 27 and 26)
- [X] T-R02G2308-011 Script tests, run alone (`--name script-tests`) — Verified 2026-11-29: run-check R02-G23-08/script-tests exit=0 (run alone)
- [ ] T-R02G2308-012 {device} After ImplementationLock-100, on D1, D2 and D3: frame time and memory of the golden levels
  (SC-R02G2308-007). Not run before the lock.
- [X] T-R02G2308-013 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then seal and record; — Verified 2026-11-29: /speckit-converge 2026-11-29: converged, nothing appended (T-012 device task open until ImplementationLock-100); README row and gate list updated; seal and record follow
  README row and gate list updated

## Dependencies and parallel work

001 → {002 (agent B), 003 (lead) → 004 (agent C), 005 (agent C), 006 (agent B)} → 007 … 011, 013. 012 is a {device}
task outside this campaign. Agent B may draft 002 in an isolated copy before 001, but runs no host tests while the
lead's baselines or chain run. Shared files (golden source, release list, workflow, script tests, docs) stay with the
lead. MVP: Story 1. Requirement coverage: FR-001/002 → 002; FR-003/004 → 003, 004, 005; FR-005 → 005; FR-006 → 006;
FR-007 → 002 … 006; FR-008 → 007 … 011.
