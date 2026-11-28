# Tasks: R02-G22-07 — Binary Gardens: persistence and replay

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/api.md](contracts/api.md), [quickstart.md](quickstart.md). Gate R02-G22-07 (migration ledger). Evidence:
`python3 scripts/migration_ledger.py run-check --gate R02-G22-07 --name <check> -- <command>` (never a scratchpad path;
recorded only after every agent has reported). Commit after every task with its check record (no trailers). Seed 2_517;
tests stay short (< 10 s each). No {owner} tasks; one {device} task; no GLSL change. Model: feature 507's tasks, with
its lesson taken into the first pass (the scenario manifest digests the progress, now written with traces, so it is
regenerated in T-003 with `UPDATE_SCENARIO_MANIFEST=1`) and round02-host in five chunks (Mycelium Architect in chunk 1).
Prerequisites: R02-G22-04, R02-G22-05 and R02-G22-06 recorded (they are).

## Phase 1: Setup

- [X] T-R02G2207-001 Baselines on the committed tree after R02-G22-06 is recorded: `--name baseline-host`, `--name — Verified 2026-11-28: 2026-11-28: baseline-host, baseline-timing, baseline-round02-1/2/3c/3e/3f exit=0 (.autonomy/migration/checks/R02-G22-07.baseline-*.json)
  baseline-timing`, `--name baseline-round02-1`, `-2`, `-3c`, `-3e`, `-3f` (the five round-two filters)

## Phase 2: Story 2 — reconcilable scores (P1) 🎯

- [X] T-R02G2207-002 [P] [US2] Edit `Packages/ExperiencesRound02/MyceliumArchitect/Core/MyceliumArchitectProgress.swift` — Verified 2026-11-28: 2026-11-28: host-1 exit=0 (swift test --filter MyceliumArchitect: 268 Swift Testing + 33 XCTest; Reconciliation 27, Progress 25; all 100 witnesses verify); mode replay added to the two mode-name switches (feedback plan, presenter)
  (Result gains "trace: [MyceliumArchitectAction]" (effective `.nutrient(cell)`, `.blocker(cell)`, `.clear(cell)`,
  `.seed(direction)` and `.unseed(direction)` actions, then `.run`) and "verified: Bool";
  `record(level:actionsSpent:certified:mode:trace:)` stores a verified result, replacing only when it spends fewer
  actions (ties keep the earlier trace); `drop(level:)`; encoding keeps schema 2 payloads decodable (missing trace =
  empty, missing verified = false); mode "replay(level:)" that awards no stars and opens nothing) and create
  `Packages/ExperiencesRound02/MyceliumArchitect/Core/MyceliumArchitectReconciliation.swift` ("netTrace(records): the actions
  of the arrangement and run records, each undo removing the last effective action and each redo
  restoring it"; "reconcile(progress) → (progress, dropped): a result with a trace is kept only when a fresh play of its
  certified level (campaign budget) replays the trace to a win, the actions the trace spends are at most actionsSpent
  and its stars equal the stars rule for actionsSpent and the certified action count; a trace over 64 actions, with an
  action the kernel refuses, an action after the run or no final run never verifies; a result marked verified with an
  empty trace is dropped; untraced unverified results kept unverified; frontier unchanged") with
  `Packages/ExperiencesRound02/MyceliumArchitect/CoreTests/MyceliumArchitectReconciliationTests.swift` (agent B: every certified
  level's witness actions plus the run as a trace verify; edited stars, actions spent below the trace's actions, a
  changed trace step, and an illegal, failing, run-less or overlong trace are dropped and counted; untraced kept;
  frontier unchanged; netTrace over undo and redo sequences, a failed run undone included) and the
  `Packages/ExperiencesRound02/MyceliumArchitect/CoreTests/MyceliumArchitectProgressTests.swift` updates for traces;
  `--name host-1 -- swift test --package-path Packages/ExperiencesRound02 --filter MyceliumArchitect`

## Phase 3: Stories 1 and 3 — save, migrate, replay (P1, P2)

- [X] T-R02G2207-003 [US1] [US2] [US3] Edit — Verified 2026-11-28: 2026-11-28: host-2 exit=0 (swift test --filter MyceliumArchitect: 276 Swift Testing + 33 XCTest; schema 3, digest v3, migrations 1→3 and 2→3, reconciliation on restore, replay rules, sound setting; manifest regenerated; Q5 assertions updated in place)
  `Packages/ExperiencesRound02/MyceliumArchitect/Core/Presentation/MyceliumArchitectExperienceCore.swift` (schema 3, migration 2 → 3
  "results with an empty trace and verified false, sound off" (1 → 2 is R02-G22-05's step), digest domain
  `"r02-g22.mycelium-architect.v3"` over the level, the play fingerprint, the progress with its traces and the mode (never
  the tutorial step, the shown pulse, the sound choice or the dropped count); a campaign or daily win records the winning
  effective-action trace; restore reconciles and exposes `reconciliationDropped` (not digested), and a refused restore throws a
  `MyceliumArchitectRestoreRefusal` whose reason is kept for diagnostics (FR-R02G2207-009); actions "replay.start
  [1…100]" (`r02-g22.no-replay` without a verified traced result), "replay.step" (`r02-g22.replay-end` after the last or
  once ended), "replay.stop" (campaign at that level, the frontier when it is not open); every other play action in
  replay refused with `r02-g22.replay` except `tutorial.dismiss`, `growth.show` (presentation) and `settings.sound`;
  replay starts with the pulses run shown, after each step the pulses run are shown, replay never records, and the tutorial is done in
  replay; a restored replay whose records are not exactly the first actions of its level's verified trace (arrangement
  actions then the run, in order, no undo or redo) is refused as `damaged`; a replay whose
  result was dropped on restore returns to campaign; "settings.sound [0 … 1]" sets `soundOn` (non-whole values
  `r02-g22.not-whole`), snapshotted in schema 3 under `"sound"`, part of `==` and not digested, off after migration),
  `Packages/ExperiencesRound02/MyceliumArchitect/Core/Presentation/MyceliumArchitectScenarios.swift` and the regenerated
  `Packages/ExperiencesRound02/MyceliumArchitect/scenario-manifest.json`,
  `Packages/ExperiencesRound02/MyceliumArchitect/Core/Presentation/MyceliumArchitectFeedbackPlan.swift` (refusal words "There is no saved
  solution to replay for this level.", "The replay is over.", "Stop the replay first."; a replay step announced like
  the action it applies; a replayed win claims no stars) with the updates named in clarification Q5 in place —
  `Packages/ExperiencesRound02/MyceliumArchitect/CoreTests/MyceliumArchitectExperienceCoreTests.swift` (control list, schema 3,
  the newer-schema refusal test's literal versions, digest v3, migrations 1 → 3 and 2 → 3, reconciliation on restore,
  replay rules and codes, a replay saved mid-way restores while a changed, reordered or undo-carrying replay is refused
  `damaged`, the sound setting), `MyceliumArchitectProgressionCoreTests.swift`, `MyceliumArchitectPreviewTests.swift`
  (only if it asserts the schema) and `MyceliumArchitectFeedbackPlanTests.swift`; `--name host-2 -- swift test --package-path
  Packages/ExperiencesRound02 --filter MyceliumArchitect`
- [X] T-R02G2207-004 [P] [US1] [US2] Create — Verified 2026-11-28: 2026-11-28: host-3 exit=0 (MyceliumArchitectPersistenceTests: 9 functions, 41 cases — 500 round trips, 100+100 migrations, 200 reconciled saves, daily by date); full filter 287 Swift Testing + 33 XCTest pass
  `Packages/ExperiencesRound02/MyceliumArchitect/CoreTests/MyceliumArchitectPersistenceTests.swift` (agent C: 500 seeded
  states round-trip with equal digests, the sound choice included and never digested; schema 1 and 2 payloads of 100
  seeded states migrate and restore with progress kept; 200 seeded saves: honest results survive, edited ones are
  dropped and counted; FR-R02G2207-005: the same save restores to an equal digest twice and the daily level depends
  only on the date given); `--name host-3 -- swift test --package-path Packages/ExperiencesRound02 --filter
  MyceliumArchitect`
- [X] T-R02G2207-005 [P] [US3] Create — Verified 2026-11-28: 2026-11-28: host-4 exit=0 (MyceliumArchitectReplayCatalogTests: every certified level won then replayed against its witness fingerprints, 10 groups)
  `Packages/ExperiencesRound02/MyceliumArchitect/CoreTests/MyceliumArchitectReplayCatalogTests.swift`: for each of the 100
  certified levels (10 groups of 10, each under 10 s) win the level in campaign through the adapter with its certified
  actions and the run, then `replay.start [level]` and `replay.step` to the end, checking each step's play fingerprint
  against the witness file's recorded fingerprints (as `MyceliumArchitectWitnessTests` reads
  `docs/games/mycelium-architect/levels/NNN.witness.json`), the replay ending won, the pulses run shown and the progress
  unchanged; agent C; `--name host-4 -- swift test --package-path Packages/ExperiencesRound02 --filter MyceliumArchitect`
  (SC-R02G2207-004)

## Phase 4: Panel and simulator proof

- [X] T-R02G2207-006 [US3] Edit `Packages/ExperiencesRound02/MyceliumArchitect/Experience/MyceliumArchitectPresenter.swift` — Verified 2026-11-28: 2026-11-28: sim-27 exit=0 (sim-27.2, MyceliumArchitectExperienceTests: 69 tests in 8 suites; 6 replay tests; the Sound toggle saves through settings.sound; one accessibility assertion updated in place)
  and `Packages/ExperiencesRound02/MyceliumArchitect/Experience/MyceliumArchitectControls.swift` (Replay for a verified solved
  level, Step and Stop with labels and values, the replay position; the Sound toggle sends `settings.sound` and the
  presenter applies the restored `soundOn` when the experience opens, replacing R02-G22-06's presenter-held choice; the
  dropped results announced once: "n saved results could not be checked and were removed."; refused replay actions
  logged by bare code in `refusalLog` as other refusals (FR-R02G2207-009)) and create
  `Packages/ExperiencesRound02/MyceliumArchitect/ExperienceTests/MyceliumArchitectReplayTests.swift` (agent C: replay through
  the port reproduces the fingerprints action by action and ends won; pulse scrubbing allowed and other actions refused
  during replay; progress unchanged; the dropped announcement once; the saved sound choice applied on open); update in
  place `Packages/ExperiencesRound02/MyceliumArchitect/ExperienceTests/MyceliumArchitectExperienceIdentityTests.swift` and
  `MyceliumArchitectAccessibilityTests.swift` only where they assert the schema version or the presenter-held sound choice; the stored schema
  examples of the app registry come with R02-G22-09; `--name sim-27 -- python3 scripts/xcodebuild_package.py --package
  Packages/ExperiencesRound02 --scheme ExperiencesRound02-Package --destination sim-27.2 --action test --only-testing
  MyceliumArchitectExperienceTests`

## Phase 5: Regression, documentation and close

- [X] T-R02G2207-007 Docs: `docs/architecture/mycelium-architect.md` (persistence and replay), — Verified 2026-11-28: 2026-11-28: round02-host-1/2/3c/3e/3f exit=0; docs: architecture persistence section, package README, automatedtesting
  `Packages/ExperiencesRound02/README.md`, `docs/automatedtesting.md`; `--name round02-host-1`, `-2`, `-3c`, `-3e`,
  `-3f` (the five round-two filters)
- [X] T-R02G2207-008 No Stage One breakage: `--name rendering-27`, `--name rendering-26`, `--name experiences`, `--name — Verified 2026-11-28: 2026-11-28: rendering-27, rendering-26, experiences, host-full, app-unit exit=0
  host-full`, `--name app-unit`
- [X] T-R02G2207-009 Reference regression chunk 1 (`--name reference-1`) — Verified 2026-11-28: 2026-11-28: reference-1 exit=0 (.autonomy/migration/checks/R02-G22-07.reference-1.json)
- [X] T-R02G2207-010 Reference regression chunk 2 (`--name reference-2`) — Verified 2026-11-28: 2026-11-28: reference-2 exit=0 (.autonomy/migration/checks/R02-G22-07.reference-2.json)
- [X] T-R02G2207-011 Script tests, run alone (`--name script-tests`) — Verified 2026-11-28: 2026-11-28: script-tests exit=0, run alone (.autonomy/migration/checks/R02-G22-07.script-tests.json)
- [ ] T-R02G2207-012 {device} After ImplementationLock-100: a save survives a real app termination on D1/D2/D3
  (SC-R02G2207-007)
- [X] T-R02G2207-013 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then seal and record; — Verified 2026-11-28: 2026-11-28: converge round 1 appended nothing (converged); README row and gate list updated
  README row and gate list updated

## Dependencies and parallel work

001 → 002 (agent B) → {003 (lead), 004 (agent C, against the contract)} → 005 (after 003) → 006 (lead; agent C writes
the simulator tests) → 007 … 011, 013. 012 stays open until device testing. Agent B may start in an isolated copy
before 001 (its files are the progress and a new reconciliation file). Shared files (adapter, scenarios, feedback,
presenter, panel, docs) stay with the lead. MVP: Stories 1 and 2. Requirement coverage: FR-001/002/005/007 → 003, 004;
FR-003 → 002, 003, 004; FR-004 → 003, 005, 006; FR-006 → 007 … 011; FR-008 → 003, 006; FR-009 → 003, 006.
