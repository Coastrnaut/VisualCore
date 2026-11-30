# Tasks: R02-G25-08 — Starlight Surveyors: visual golden and solver regression

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/api.md](contracts/api.md), [quickstart.md](quickstart.md). Gate R02-G25-08 (migration ledger). Evidence:
`python3 scripts/migration_ledger.py run-check --gate R02-G25-08 --name <check> -- <command>` (never a scratchpad path;
recorded only after every agent has reported and its draft is retested in the repository; read `exit=` before ticking;
a rerun after a fix takes the next suffix, `host-4`, `sim-27-2` …). Commit after every task with its check record (no
trailers). Seed 2_549 for the alterations (2_541 … 2_548 are other Starlight Surveyors tests'; "indices tried from seed
mod count, around; no random source"); tests stay short (< 10 s each, asserted locally only, never on CI), explicit
types and plain loops (no nested closure literals); work is counted, never timed. The `host` check runs `swift test
--package-path Packages/ExperiencesRound02 --filter StarlightSurveyorsRegressionSolverTests`, `host-2` the filter
`StarlightSurveyorsRegressionGoldenTests`, `host-3` the filter `StarlightSurveyors` (every existing test unchanged);
the `sim-27` check runs `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound02 --scheme
ExperiencesRound02-Package --destination sim-27.2 --action test --only-testing StarlightSurveyorsExperienceTests`; the
other commands are verbatim in [quickstart.md](quickstart.md). Prefix `Packages/ExperiencesRound02/StarlightSurveyors/`
below is written out in full for every file. Model: feature 538's tasks and Crystal Quarry's committed code of
R02-G24-08, departing where the plan says: no geometry helper is extracted (every count has one source in the Core, the
broken count read from the internal `instrumentPieces(_:)` and `spritePieces(_:)`), no existing Starlight Surveyors
source is edited, and no `host-geometry` check. No {owner} task; one {device} task; no GLSL, `Package.swift`,
`project.yml` or VisualCore API change (no API baseline update), no state or save change. Agents run no `swift test`
during baselines or a chain of the lead. Prerequisites: R02-G25-05 and R02-G25-06 recorded; R02-G25-07 (feature 547)
recorded before T-R02G2508-001 and before the golden manifest is pinned, so the baseline is written on final code; the
solver regression (T-R02G2508-002) may be drafted earlier, because the solver, levels and witnesses are fixed since
R02-G25-02 (spec Q5).

## Phase 1: Setup

- [X] T-R02G2508-001 Baselines on the committed tree after R02-G25-07 is recorded, once on that commit: — Verified 2026-11-30: 2026-11-30: baseline-host, baseline-timing, baseline-round02-1, -2, -3c, -3e, -3f exit=0 (.autonomy/migration/checks/R02-G25-08.baseline-*.json)
  `--name baseline-host` (`swift test --package-path Packages/VisualCore`), `--name baseline-timing` (the five timing
  tests with `VC_TIMING_ASSERTS=1`, names verbatim from `R02-G25-07.baseline-timing.json`), `--name
  baseline-round02-1` (`VoxelOrigami|MyceliumArchitect|ErosionPainter|CrystalQuarry|StarlightSurveyors`), `-2`,
  `-3c`, `-3e`, `-3f` (filters of `.autonomy/migration/checks/R02-G25-07.*.json`); the rendering baseline is
  R02-G25-07's rendering runs (exit 0)

## Phase 2: Story 1 — every level stays solvable as certified (P1) 🎯

- [X] T-R02G2508-002 [P] [US1] Create — Verified 2026-11-30: 2026-11-30: host exit=0 (.autonomy/migration/checks/R02-G25-08.host.json; 18 tests, 48 of 48 alterations named)
  `Packages/ExperiencesRound02/StarlightSurveyors/CoreTests/StarlightSurveyorsRegressionSolverTests.swift` (agent B:
  10 tests of 10 levels; for every level "the generated level (`StarlightSurveyorsExperienceCore.generated(number:)`)
  equals its witness's level part by part (id, seed, difficulty, star positions and kinds, lenses, near depth, zoom
  list, starting zoom, start angles, turnable gimbals, checkpoints, budget, tutorial) and by fingerprint"; the
  witness's actions replay on a fresh play (`freshPlay(of:)`: begun, the tutorial dismissed on levels 1 … 3) "to a win
  on exactly the final `commit` and not before (no proper prefix of the actions before `commit` followed by `commit`
  wins), within the action budget, with exactly its fingerprints, its per-action state digests and its commit report"
  (`StarlightSurveyorsWitness.digest(_:)` of each `Position(pose:locks:actionsSpent:)`,
  `StarlightSurveyorsWitnessReport(report:)`); "`solve` at the band's plan length (3, 4, 5, 6, 7) returns exactly the
  witness's actions, with `countsByDepth` equal to the counterexample's and the difficulty's and its last entry equal
  to the counterexample's `states`, `nearestMissLoss`, `nearestMiss` and `nearestMissFailure` equal to the
  counterexample's `nearestMiss`, `moves` and `failure`, `posesSettled` and `passing` equal to the difficulty's, and
  `work` at most `workBound` (486,031) and equal to the difficulty's `work`" (counted, never timed; the largest 3,234,
  level 92); a missing or unreadable witness fails naming the level and the file with the decoder's `malformed` or
  `newerSchema` reason, never skipped; a nil search fails with the level number; the sixteen alteration kinds of
  clarification Q2 on copies of levels 1, 41 and 81: "a star's position (a coordinate ±1); a star's kind (a plain star
  made bright); a lens (its centre ±1, else its radius); the near depth (±1); the zoom list (a missing setting
  inserted); the starting zoom (another listed setting); a start angle (one 5° step, x and z wrapping); the turnable
  gimbals (a missing gimbal added, else one removed); a checkpoint (a pair's lens replaced by one its checkpoint does
  not use, else the last checkpoint repeated, reported as "2 checkpoints, witness 1" on level 1); the action budget
  (±1); the tutorial flag", each rebuilt through the public level initialiser, "the first accepted copy of a fixed
  candidate list whose fingerprint changes and whose other parts stay as stored; a refused construction is itself a
  named failure"; then "a plan action (the solution's first move replaced by another legal move from the start); a
  witness action (the final lock removed, so the commit fails `unfinished`); a per-action fingerprint; a per-action
  state digest; the counterexample's `states` count"; each failing "level N: <part> differs (…)", 48 of 48, and the
  unaltered input giving no failure); `--name host`

## Phase 3: Story 2 — the picture does not drift (P1)

- [X] T-R02G2508-003 [US2] Create — Verified 2026-11-30: 2026-11-30: host-3 exit=0 (.autonomy/migration/checks/R02-G25-08.host-3.json; existing StarlightSurveyors tests unchanged); RELEASE_FORBIDDEN gains StarlightSurveyorsGolden
  `Packages/ExperiencesRound02/StarlightSurveyors/Core/Presentation/StarlightSurveyorsGolden.swift` (lead; `#if DEBUG
  || VISUALCORE_AUTOMATION`; the contract's `StarlightSurveyorsGolden`: `Frame` (name, level, tier, time, actions,
  commits, crystal fraction), width 1,152, height 768, schema 1, quantum 8, levels [1, 21, 41, 61, 81], time 0,
  `failedLevel` 1, `writeSwitch` `STARLIGHT_SURVEYORS_WRITE_GOLDEN`, `heroLevel`, `colourNames`; `frames`: "17, fixed
  order", names `level-NN-tier-T`, `hero`, `failed`: a level frame's actions are
  `StarlightSurveyorsScenarios.certifiedActions(level)` "without its last element (the final lock), `commits` false,
  crystal fraction 0; the hero's are `certifiedActions(heroLevel)`, `commits` true, crystal fraction 1; the failed
  frame's are empty, `commits` true, crystal fraction 0"; `snapshot(_:)` builds
  `StarlightSurveyorsSceneSnapshot(play:crystalFraction:levelNumber:time:)` from `freshPlay(of:)` after the actions
  (each through `apply(_:expecting:)`) and the commit when `commits`, a level outside the catalog throws;
  `description(_:)`: identity (name, level, tier, width, height, quantum), positions from `referencePoints(_:)` by kind
  in order ("rounded to 1/8 pixel, stored in eighths, null for a point `project` does not map"), counts (each of the 28
  kinds of `StarlightSurveyorsElement.Kind` from `paintOrder(_:)`, zero kept; drawnPairs, ghostPairs, heldLenses,
  lockedCheckpoints, checkpoints, broken from the broken marks of `instrumentPieces` and `spritePieces`, "0 on an open
  or won frame"), values (stage, crystalFraction "an integer in millionths, rounded", pose {x, y, z, zoom}, failure
  "the failure's case name in stage `failed` or `result`, else null", actionsLeft, budget), palette (every colour of
  `StarlightSurveyorsPalette.all`, 26 today, as {name: [r, g, b]} in 8-bit sRGB) and materials (every case of
  `StarlightSurveyorsMaterial`, 32 today, codes 0 … 31, as [{code, name}]), both taken whole, the tier-only parts not
  described; JSON with sorted keys; `digest(_:)` SHA-256 via `StableHash.sha256Hex`; `manifest()`
  `{"schema":1,"frames":{name: {"description":…, "digest":…}}}`; `writeIfRequested(to:environment:)` false without
  the switch; `compare(_:pinned:)` nil when equal or within one quantum, else the frame and the first differing value,
  or a pinned digest that is not the digest of its pinned description), and add `StarlightSurveyorsGolden` to
  `RELEASE_FORBIDDEN` in `scripts/release_check.py`; no other source edited (the file sits in `Core/Presentation/`,
  outside the kernel invariant scan); `--name host-3`
- [X] T-R02G2508-004 [P] [US2] Create — Verified 2026-11-30: 2026-11-30: golden-frames.json pinned with STARLIGHT_SURVEYORS_WRITE_GOLDEN=1 after R02-G25-07 was recorded (sha256 8d71fa97…); host-2 exit=0 without the switch (.autonomy/migration/checks/R02-G25-08.host-2.json; 13 tests)
  `Packages/ExperiencesRound02/StarlightSurveyors/CoreTests/StarlightSurveyorsRegressionGoldenTests.swift` (agent C,
  against the contract: the fixed set of 17 frames in order; every frame's recomputed description matches its pinned
  one; each pinned digest equals the digest of its pinned description; a moved position beyond a quantum, a changed
  colour, material entry, count or value, a missing frame, an unknown frame, schema ≠ 1, a missing or unreadable file
  and a hand-edited description all fail naming the file or frame and the first differing value; a level frame's
  failure null while playing, the failed frame's `unfinished` with broken > 0, the hero's won with crystal fraction
  1,000,000; the file is rewritten only with the switch, tried on a temporary file; until the manifest is pinned the
  checks run against `manifest()`, the pinned-file test added with the file (research R14)); then the lead, once
  R02-G25-07 is recorded, generates `Packages/ExperiencesRound02/StarlightSurveyors/golden-frames.json` (schema 1)
  once with `STARLIGHT_SURVEYORS_WRITE_GOLDEN=1` and checks it again without the switch; `--name host-2`

## Phase 4: Stories 2 and 3 — simulator frames and memory (P1, P2)

- [X] T-R02G2508-005 [P] [US2] [US3] Create — Verified 2026-11-30: 2026-11-30: sim-27 exit=0 (.autonomy/migration/checks/R02-G25-08.sim-27.json) and sim-27-memory exit=0 with the isolation variable (.autonomy/migration/checks/R02-G25-08.sim-27-memory.json)
  `Packages/ExperiencesRound02/StarlightSurveyors/ExperienceTests/StarlightSurveyorsRegressionGoldenFrameTests.swift`
  and `Packages/ExperiencesRound02/StarlightSurveyors/ExperienceTests/StarlightSurveyorsRegressionMemoryTests.swift`
  (agent C: the 17 frames opened through the session at seed L − 1 (`StarlightSurveyorsScenarios.seed(forLevel:)`),
  their actions issued through the adapter, the tier pinned, drawn at 1,152 × 768 (the 15 level frames and the failed
  frame at time 0, crystal fraction 0; the hero at `StarlightSurveyorsTest.settledTime` after one settling still,
  crystal fraction 1) and checked against their descriptions with the feature-543 tolerances of
  `StarlightSurveyorsTest` (6-pixel clearance, colour tolerances), the presenter's `fallbackReason` nil (a fallback
  frame fails with its reason); 12 open-draw-warn-close cycles (prepare seed 0, level 1, 3 frames at tier 0, a memory
  warning, 1 frame, teardown) with `ProcessMemory.footprint()` after each cycle, "every reading of cycles 2 … 12 stays
  within 16 MB of cycle 1's reading" when `TEST_RUNNER_STARLIGHT_SURVEYORS_MEMORY_ISOLATED=1` (seen as
  `STARLIGHT_SURVEYORS_MEMORY_ISOLATED`), readings printed otherwise; the instrument scene's `liveObjectCount` 0 after
  each close and each warning and rebuilt by the next frame, which passes the frame checks; an unavailable footprint
  fails with a named reason); `--name sim-27`; `--name sim-27-memory` (the same with
  `TEST_RUNNER_STARLIGHT_SURVEYORS_MEMORY_ISOLATED=1` in the environment and `--only-testing
  StarlightSurveyorsExperienceTests/StarlightSurveyorsRegressionMemoryTests`)

## Phase 5: Story 4 — the checks run on every change (P2)

- [X] T-R02G2508-006 [P] [US4] Create `scripts/starlight_surveyors_regression.py` (agent B: host filter — Verified 2026-11-30: 2026-11-30: regression exit=0 (.autonomy/migration/checks/R02-G25-08.regression.json); CI step 'Starlight Surveyors regression (host)' added to half b; StarlightSurveyorsRegressionTests in scripts/test_scripts.py (run with the script tests)
  `StarlightSurveyorsRegression`, then the simulator classes `StarlightSurveyorsRegressionGoldenFrameTests` and
  `StarlightSurveyorsRegressionMemoryTests` through `xcodebuild_package.py --only-testing` on `sim-27.2` with the
  isolation variable; one summary line per part (`starlight-surveyors-regression <part>: PASS|FAIL …`) with the first
  failing name, then an overall line; non-zero exit on any failure; `--dry-run` prints the commands and
  `--skip-simulator` runs the host part only; usage lines naming this script) and its test class
  `StarlightSurveyorsRegressionTests`, handed over as a separate file and inserted by the lead into
  `scripts/test_scripts.py`; the lead adds the named step "Starlight Surveyors regression (host)" (the
  `StarlightSurveyorsRegression` filter alone) to half b of the `round02-host-tests` job in `.github/workflows/ci.yml`,
  after "Crystal Quarry regression (host)" (no filter change; half b already includes `StarlightSurveyors`); `--name
  regression -- python3 scripts/starlight_surveyors_regression.py`

## Phase 6: Regression, documentation and close

- [X] T-R02G2508-007 Docs: `docs/architecture/starlight-surveyors.md` (regression net, golden set, local command), — Verified 2026-11-30: 2026-11-30: round02-host-1, -2, -3c, -3e, -3f exit=0 (.autonomy/migration/checks/R02-G25-08.round02-host-*.json)
  `Packages/ExperiencesRound02/README.md`, `docs/automatedtesting.md` (the new tests, the command, the write switch,
  the isolated memory bound, Starlight Surveyors in round-two chunk 1); `--name round02-host-1`, `-2`, `-3c`, `-3e`,
  `-3f` (the chunks of T-R02G2508-001)
- [X] T-R02G2508-008 No Stage One breakage: `--name rendering-27`, `--name rendering-26`, `--name experiences`, — Verified 2026-11-30: 2026-11-30: rendering-27, rendering-26, experiences, host-full, app-unit exit=0 (.autonomy/migration/checks/R02-G25-08.{rendering-27,rendering-26,experiences,host-full,app-unit}.json)
  `--name host-full`, `--name app-unit` (`python3 scripts/release_check.py --only app-build-for-testing-ios27
  app-unit-ios27`)
- [X] T-R02G2508-009 Reference regression chunk 1 (`--name reference-1`) — Verified 2026-11-30: 2026-11-30: reference-1 exit=0 (.autonomy/migration/checks/R02-G25-08.reference-1.json)
- [X] T-R02G2508-010 Reference regression chunk 2 (`--name reference-2`) — Verified 2026-11-30: 2026-11-30: reference-2 exit=0 (.autonomy/migration/checks/R02-G25-08.reference-2.json)
- [X] T-R02G2508-011 Script tests, run alone as `python3 scripts/test_scripts.py` (`--name script-tests`; no run-check — Verified 2026-11-30: 2026-11-30: script-tests exit=0 (.autonomy/migration/checks/R02-G25-08.script-tests.json; includes StarlightSurveyorsRegressionTests)
  or tick meanwhile)
- [ ] T-R02G2508-012 {device} After ImplementationLock-100: frame time and memory of the golden levels at each tier on
  D1, then D2 and D3 (D3 stays on iPadOS 26.5) (SC-R02G2508-007). Not run before the lock.
- [X] T-R02G2508-013 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then seal and record; — Verified 2026-11-30: 2026-11-30: converged in one round (nothing appended); README updated; seal and record follow
  README row (visual golden and solver regression) and gate list updated, round-two game-feature count 247 → 248

## Dependencies and parallel work

R02-G25-07 recorded → 001 → {002 (agent B; may be drafted earlier in an isolated copy), 003 (lead) → 004 (agent C,
against the contract; the manifest pinned by the lead after R02-G25-07 is recorded), 005 (agent C), 006 (agent B)} → 007
… 011, 013; 012 stays open until device testing. If 004's pinning step is reached before R02-G25-07 is recorded, it
waits while 002, 005's memory class and 006 proceed; any later change to the picture regenerates the file with the
switch in the same commit. One writer per file: B owns `StarlightSurveyorsRegressionSolverTests.swift`,
`scripts/starlight_surveyors_regression.py` and the script-test draft; C owns
`StarlightSurveyorsRegressionGoldenTests.swift`, `StarlightSurveyorsRegressionGoldenFrameTests.swift` and
`StarlightSurveyorsRegressionMemoryTests.swift`; the golden source, `golden-frames.json`, `scripts/release_check.py`,
`.github/workflows/ci.yml`, `scripts/test_scripts.py`, docs and README stay with the lead. Agents do not build in the
repository, commit or push, and run no `swift test` while a baseline or a chain of the lead runs. Parallel: 002 ([P],
beside 003), 004 and 005 ([P], against the contract beside 003), 006 ([P], beside 004 and 005). No `{owner}` task. Not
needed: `catalog-search`, `packages` (no registration or catalog change), `xcodegen generate` (no app file added),
`host-geometry` (no geometry edit).

Implementation strategy: MVP Story 1 (the solver regression over all 100 levels and the 48 alterations), then Story 2
(the golden source and its host tests, pinned after R02-G25-07, then the simulator frames), Story 3 (the memory
cycles), Story 4 (the local command, its script test and the CI step), then regression and close.

Coverage: FR-R02G2508-001 → 002; FR-R02G2508-002 → 002; FR-R02G2508-003 → 003, 004; FR-R02G2508-004 → 003, 004,
005; FR-R02G2508-005 → 005; FR-R02G2508-006 → 006, 011; FR-R02G2508-007 → 002 … 006; FR-R02G2508-008 → 003, 008;
FR-R02G2508-009 → 001, 003, 004, 007 … 011; SC-R02G2508-001 → 002; SC-R02G2508-002 → 002; SC-R02G2508-003 → 003,
004, 005; SC-R02G2508-004 → 005; SC-R02G2508-005 → 006, 011; SC-R02G2508-006 → 001, 007 … 011; SC-R02G2508-007 → 012.
