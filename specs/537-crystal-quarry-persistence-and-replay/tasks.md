# Tasks: R02-G24-07 — Crystal Quarry: persistence and replay

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/api.md](contracts/api.md), [quickstart.md](quickstart.md). Gate R02-G24-07 (migration ledger). Evidence:
`python3 scripts/migration_ledger.py run-check --gate R02-G24-07 --name <check> -- <command>` (never a scratchpad path;
recorded only after every agent has reported). Commit after every task with its check record (no trailers). Seed 5_370
(+ group; 2_537 is `CrystalQuarryCatalogTests.noveltySeed`, 2_535 feature 535's); tests stay short (< 10 s each,
asserted locally only). No {owner} tasks; one {device} task; no GLSL change; no VisualCore API change. Model: feature
527's tasks, with its lessons taken into the first pass (the scenario manifest digests the progress, now written with
traces, so it is regenerated in T-003 with `UPDATE_SCENARIO_MANIFEST=1`) and round02-host in five chunks (Crystal
Quarry in chunk 1, filter `VoxelOrigami|MyceliumArchitect|ErosionPainter|CrystalQuarry`). Departures from 527 bound by
the clarifications: the trace is the winning plan (`winningTrace(play)`), not the net records; one replay step per
trace action, a select its own step; reconciliation requires the trace's spent actions to be at most `actionsSpent`
and does NOT bound `actionsSpent` by the level's budget (research R7: 535's count includes undone splits and lifts).
Prerequisites: R02-G24-04, R02-G24-05 and R02-G24-06 recorded (features 534, 535, 536).

## Phase 1: Setup

- [X] T-R02G2407-001 Baselines on the committed tree after R02-G24-06 is recorded: `--name baseline-host`, `--name — Verified 2026-11-29: baseline-host, baseline-timing, baseline-round02-1/2/3c/3e/3f exit=0 (2026-11-29, .autonomy/migration/checks/R02-G24-07.baseline-*.json)
  baseline-timing`, `--name baseline-round02-1`, `-2`, `-3c`, `-3e`, `-3f` (the five round-two filters; chunk 1
  `VoxelOrigami|MyceliumArchitect|ErosionPainter|CrystalQuarry`); rendering baseline: R02-G24-06's rendering runs

## Phase 2: Story 2 — reconcilable scores (P1) 🎯

- [X] T-R02G2407-002 [P] [US2] Edit `Packages/ExperiencesRound02/CrystalQuarry/Core/CrystalQuarryProgress.swift` — Verified 2026-11-29: run-check R02-G24-07/host-2 exit=0 (reconciliation: witness traces verify on all 100 levels, detoured plays give the witness, 200 seeded walks replay, every edited result refused, reconcile drops 4 of 6 keeping the frontier; progress: traced records, ties keep the earlier trace, replay mode, 300 seeded records; replay case added to the mode switches)
  (Result gains "trace: [CrystalQuarryAction]" (the winning plan: `select(plane)` where needed, `split(name)`,
  `lift(name)`, then the one `.commit`) and "verified: Bool"; `record(level:actionsSpent:certified:mode:trace:)`
  stores a verified result for a campaign or daily win, replacing only when it spends fewer actions (ties keep the
  earlier result and trace); practice and replay record nothing; `drop(level:)` (reconciliation only, frontier kept);
  result JSON `{"actionsSpent", "level", "stars", "trace", "verified"}` with `trace` written only when not empty and
  `verified` only when true, so schema 2 payloads stay decodable (missing trace = empty, missing verified = false);
  mode `replay(level:)` as `{"level": n, "mode": "replay"}`, awarding no stars and opening nothing) and create
  `Packages/ExperiencesRound02/CrystalQuarry/Core/CrystalQuarryReconciliation.swift` (`maxTraceLength` 64;
  "winningTrace(_ play) → the splits and lifts still in the final plan, in the order accepted, each named by its
  piece's name cell, a `select(plane)` before each split whose plane is not the one then selected (from the level's
  first plane), then `.commit`": one pass over `play.records` on a fresh play of `play.level`, undone actions not
  redone, splits taken back by `unsplit` and lifts taken back by `unlift` left out with their take-backs, select and
  rotate records dropped, events skipped; an honest trace holds at most 49 actions (24 splits and lifts, 24 selects,
  the commit), the certified ones 3 … 7; "verifies(level:result:)": a fresh play of the certified level
  (`generated(number:)`, campaign budget, tutorial dismissed as `freshPlay(of:)`) accepts 1 … 64 actions, the last the
  only `commit`, ending won; the trace equals `winningTrace` of the replayed play (a rotate, an unsplit, an unlift, an
  unneeded select or a non-name cell never verifies); the replayed play's `actionsSpent` is at most the result's
  `actionsSpent` (no budget bound on `actionsSpent`); `stars` equals 535's stars rule for `actionsSpent` against the
  certified length (`solution.moves.count`); a verified result with an empty trace or a level that cannot be
  generated never verifies; "reconcile(progress) → (progress, dropped)": untraced unverified results kept unverified;
  frontier restored as saved) with
  `Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarryReconciliationTests.swift` (agent B: every
  certified level's witness actions as a trace verify; `winningTrace` over undo, redo, unsplit, unlift, select and
  rotate sequences equals the plan; edited stars, actions spent below the trace's spent actions, a changed trace step,
  and an illegal, failing, commit-less, after-commit or overlong (65-action) trace are dropped and counted; a verified
  empty trace dropped; untraced kept; frontier unchanged) and the
  `Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarryProgressTests.swift` updates for traces (traced
  records, ties keep the earlier trace, replay records nothing, Codable with traces); `--name host-2 -- swift test
  --package-path Packages/ExperiencesRound02 --filter CrystalQuarry`

## Phase 3: Stories 1 and 3 — save, migrate, replay (P1, P2)

- [X] T-R02G2407-003 [US1] [US2] [US3] Edit — Verified 2026-11-29: run-check R02-G24-07/host-3 exit=0 (265 Swift Testing + XCTest in the CrystalQuarry filter: schema 3 with sound, migrations 1->2->3 for every level, digest v3, 19 controls, wins record their winning trace, replay rules and codes, mid-way replays restore and altered ones are refused damaged, restore reconciles; manifest regenerated)
  `Packages/ExperiencesRound02/CrystalQuarry/Core/Presentation/CrystalQuarryExperienceCore.swift` (schema 3, the
  sorted-key JSON object `{"level", "mode", "progress", "records", "sound", "tutorial"}`; migration 2 → 3
  (`migratedToSchemaThree(_:)`: every result an empty trace and `verified` false, `"sound"` false; 1 → 2 is
  R02-G24-05's step); digest domain `"r02-g24.crystal-quarry.v3"` over the level number, the play fingerprint, the
  progress with its traces and verified flags and the mode (never the tutorial step, the sound choice, the dropped
  count, the lift fraction or committedAt, the preview, the inspected cell, the orbit, the hint level, the quality tier
  or a time); a campaign or daily win records `winningTrace(play)` (not in replay or practice); restore reconciles and
  exposes `reconciliationDropped` (not digested, not in `==`), and a refused restore throws a
  `CrystalQuarryRestoreRefusal` (`damaged`, `levelNumber(n)`, `kernel(error)`) whose reason is kept for diagnostics
  (FR-R02G2407-009); actions "replay.start [1…100]" (`r02-g24.no-replay` without a verified traced result, restarts
  during a replay), "replay.step" (`r02-g24.replay-end` after the last or once the play is won, `r02-g24.no-replay`
  outside replay), "replay.stop" (campaign at that level, the frontier when it is not open; `r02-g24.no-replay`
  outside replay); controls 15 → 19; `replayControls`, `canReplay(level:)`, `replayPosition` (the play's select,
  split, lift and commit records), `replayLength`; every other control in replay refused with `r02-g24.replay` except
  `replay.start`, `replay.step`, `replay.stop`, `tutorial.dismiss` and `settings.sound`; replay plays the certified
  level with the campaign budget, tutorial done, presentation at its defaults, hint empty, and never records; a
  restored replay whose select, split, lift and commit records are not exactly the first actions of its level's
  verified trace (in order, no rotate, unsplit, unlift, undo or redo) or whose mode names another level is refused as
  `damaged`; a replay whose result was dropped or is unverified returns to campaign at that level (the frontier when it
  is not open); "settings.sound [0 … 1]" sets `soundOn` (non-whole values `r02-g24.not-whole`, allowed in every mode),
  snapshotted in schema 3 under `"sound"`, part of `==` and not digested, off at opening, reset and migration),
  `Packages/ExperiencesRound02/CrystalQuarry/Core/Presentation/CrystalQuarryScenarios.swift` (wrong value counts of
  the four new controls) and the regenerated `Packages/ExperiencesRound02/CrystalQuarry/scenario-manifest.json`
  (`UPDATE_SCENARIO_MANIFEST=1`),
  `Packages/ExperiencesRound02/CrystalQuarry/Core/Presentation/CrystalQuarryFeedbackPlan.swift` (refusal words "There
  is no saved solution to replay for this level.", "The replay is over.", "Stop the replay first."; a replay step
  planned like the action it applies; replay start and stop like a fresh opening; a replayed win claims no stars;
  `modeName(.replay) == "replay"`) with the updates named in clarification Q5 in place —
  `Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarryExperienceCoreTests.swift` (`actionIDs` and the
  count 15 → 19, `schemaVersion` 2 → 3, the newer-schema refusal test's literal 3 → 4, `digestDomain` v2 → v3, the
  manifest's control list; migrations 1 → 3 and 2 → 3, reconciliation on restore, replay rules and codes, a replay
  saved mid-way restores while a changed, reordered, rotate-, unsplit-, unlift- or undo-carrying replay is refused
  `damaged`, the sound setting),
  `Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarryProgressionCoreTests.swift` (schema 2 → 3 and the
  payload keys; replay and sound beside the modes; 1 → 2 → 3 migration of every level),
  `Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarryViewOrbitTests.swift` (`schemaVersion == 2` → 3
  only), `Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarryGestureControllerTests.swift` (only if
  features 534 … 536 made it pin the control list) and
  `Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarryFeedbackPlanTests.swift` (added cases for the three
  codes and the replay step only); `--name host-3 -- swift test --package-path Packages/ExperiencesRound02 --filter
  CrystalQuarry`
- [X] T-R02G2407-004 [P] [US1] [US2] Create — Verified 2026-11-29: run-check R02-G24-07/host-4 exit=0: CrystalQuarryPersistenceTests 11 tests (500 round trips, 100+100 migrations, 200 honest and edited saves)
  `Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarryPersistenceTests.swift` (agent C, against
  `specs/537-crystal-quarry-persistence-and-replay/contracts/api.md`: 500 seeded reachable states round-trip with equal
  digests, the sound choice on and off included and never digested; schema 1 and schema 2 payloads of 100 + 100 seeded
  states migrate and restore with progress kept and sound off; 200 seeded saves: honest results survive, edited ones
  (stars, actions spent below what the trace spends, a trace step, an illegal, failing, commit-less or overlong trace)
  are dropped and counted, the frontier never changes; damaged payloads refused and schema 4 refused as
  `snapshot.newer-schema`; FR-R02G2407-005: the same save restores to an equal digest twice and the daily level
  depends only on the date given; SplitMix64 streams from seed 5_370 + group, explicit types, plain loops); `--name
  host-4 -- swift test --package-path Packages/ExperiencesRound02 --filter CrystalQuarry` (SC-R02G2407-001, 002, 003)
- [X] T-R02G2407-005 [P] [US3] Create — Verified 2026-11-29: run-check R02-G24-07/host-5 exit=0: CrystalQuarryReplayCatalogTests (100 levels in 10 groups of 10: each won, trace verified, replayed step by step to the witness fingerprints)
  `Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarryReplayCatalogTests.swift`: for each of the 100
  certified levels (10 groups of 10, each under 10 s; the levels certified once per process) win the level in
  campaign through the adapter with its certified actions (the commit last), check the stored trace equals the
  witness actions, then `replay.start [level]` and `replay.step` to the end, checking each step's play fingerprint
  against the witness file's recorded fingerprints (step i equals fingerprint i + 1, i + 2 on the tutorial levels
  1 … 3; read as `CrystalQuarryCatalogTests` reads `docs/games/crystal-quarry/levels/NNN.witness.json`), the replay
  ending won with `r02-g24.replay-end` on a further step, and the progress unchanged; agent C; `--name host-5 -- swift
  test --package-path Packages/ExperiencesRound02 --filter CrystalQuarry` (SC-R02G2407-004)

## Phase 4: Panel and simulator proof

- [X] T-R02G2407-006 [US3] Edit `Packages/ExperiencesRound02/CrystalQuarry/Experience/CrystalQuarryPresenter.swift` — Verified 2026-11-29: run-check R02-G24-07/sim-27 exit=0: CrystalQuarryExperienceTests 68 tests on sim-27.2 (CrystalQuarryReplayTests 5: replay of level 1 step by step, refusals in words, mid-way save, sound saved through settings.sound)
  and `Packages/ExperiencesRound02/CrystalQuarry/Experience/CrystalQuarryControls.swift` (`startReplay(port:)`,
  `stepReplay(port:)`, `stopReplay(port:)`; Replay for a verified solved level, Step and Stop with labels and values,
  identifiers `replay`, `replay-step`, `replay-stop`, `replay-position` and the position "Step p of n"; the mirror's
  `replayAvailable`, `replaying`, `replayPosition`, `replayLength` and `soundOn` from the core; the commit step's rise
  starts at `noteShown(time:)` as after any commit (0.5 s after the first frame, at once under Reduce Motion); the
  Sound toggle sends `settings.sound` through `saveSound(on:port:)` and the presenter applies the restored `soundOn`
  when the experience opens, replacing R02-G24-06's presenter-held choice; the dropped results announced once as
  `state` by `droppedText(_:)`: "n saved results could not be checked and were removed." or "1 saved result could not
  be checked and was removed."; refused replay actions logged by bare code in `refusalLog` as other refusals
  (FR-R02G2407-009)) and create
  `Packages/ExperiencesRound02/CrystalQuarry/ExperienceTests/CrystalQuarryReplayTests.swift` (agent C, with the
  presenter's exact texts in its brief: replay through the port reproduces the fingerprints action by action and ends
  won; orbit and inspection allowed and other actions refused `r02-g24.replay` during replay; progress unchanged; the
  dropped announcement exactly once; the saved sound choice applied on open); update in place
  `Packages/ExperiencesRound02/CrystalQuarry/ExperienceTests/CrystalQuarryExperienceIdentityTests.swift` (schema
  version, action ids) and
  `Packages/ExperiencesRound02/CrystalQuarry/ExperienceTests/CrystalQuarryAccessibilityTests.swift` (the control list
  and the presenter-held sound choice, now the state's `soundOn`) only where they assert them, and
  `Packages/ExperiencesRound02/CrystalQuarry/ExperienceTests/CrystalQuarryGestureWiringTests.swift` only if it pins the
  control list; the stored schema examples of the app registry come with R02-G24-09; `--name sim-27 -- python3
  scripts/xcodebuild_package.py --package Packages/ExperiencesRound02 --scheme ExperiencesRound02-Package --destination
  sim-27.2 --action test --only-testing CrystalQuarryExperienceTests` (SC-R02G2407-006)

## Phase 5: Regression, documentation and close

- [X] T-R02G2407-007 Docs: `docs/architecture/crystal-quarry.md` (persistence and replay: schema 3, reconciliation, — Verified 2026-11-29: docs updated (architecture persistence and replay, package README, automatedtesting.md); run-checks round02-host-1, -2, -3c, -3e, -3f exit=0
  replay, sound setting), `Packages/ExperiencesRound02/README.md`, `docs/automatedtesting.md` (the new tests and the
  round-two chunks); `--name round02-host-1`, `-2`, `-3c`, `-3e`, `-3f` (the five round-two filters; chunk 1
  `VoxelOrigami|MyceliumArchitect|ErosionPainter|CrystalQuarry`)
- [X] T-R02G2407-008 No Stage One breakage: `--name rendering-27`, `--name rendering-26`, `--name experiences`, `--name — Verified 2026-11-29: run-checks R02-G24-07/rendering-27, rendering-26, experiences, host-full, app-unit all exit=0
  host-full`, `--name app-unit`
- [X] T-R02G2407-009 Reference regression chunk 1 (`--name reference-1`) — Verified 2026-11-29: run-check R02-G24-07/reference-1 exit=0
- [X] T-R02G2407-010 Reference regression chunk 2 (`--name reference-2`) — Verified 2026-11-29: run-check R02-G24-07/reference-2 exit=0
- [X] T-R02G2407-011 Script tests, run alone (`--name script-tests`) — Verified 2026-11-29: run-check R02-G24-07/script-tests exit=0 (run alone)
- [ ] T-R02G2407-012 {device} After ImplementationLock-100: a save survives a real app termination on D1/D2/D3
  (SC-R02G2407-007)
- [X] T-R02G2407-013 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then seal and record; — Verified 2026-11-29: /speckit-converge 2026-11-29: converged, nothing appended (T-012 device task open until ImplementationLock-100); README row and gate list updated; seal and record follow
  `README.md` row and gate list updated

## Dependencies and parallel work

001 → 002 (agent B) → {003 (lead), 004 and 005 (agent C, against the contract)} → 004, 005 retested after 003 → 006
(lead; agent C writes the simulator tests) → 007 … 011, 013. 012 stays open until device testing. Agent B may start in
an isolated copy before 001 (its files are the progress and a new reconciliation file with their tests). Shared files
(adapter, scenarios, manifest, feedback plan, presenter, panel, docs) stay with the lead; one writer per file; agents
do not build in the repository, commit or push. MVP: Stories 1 and 2. Requirement coverage: FR-001/002/007 → 003, 004;
FR-003 → 002, 003, 004; FR-004 → 003, 005, 006; FR-005 → 004; FR-006 → 003, 007 … 011; FR-008 → 003, 006;
FR-009 → 003, 006. Success criteria: SC-001/002/003 → 004 (SC-003 also 002); SC-004 → 005; SC-005 → 001, 007 … 011;
SC-006 → 006; SC-007 → 012.
