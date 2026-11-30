# Tasks: R02-G25-07 — Starlight Surveyors: persistence and replay

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/api.md](contracts/api.md), [quickstart.md](quickstart.md). Gate R02-G25-07 (migration ledger). Evidence:
`python3 scripts/migration_ledger.py run-check --gate R02-G25-07 --name <check> -- <command>` (never a scratchpad path;
recorded only after every agent has reported and its draft is retested in the repository; read `exit=` before ticking;
a rerun after a fix takes the next suffix, `host-6`, `sim-27-2` …). Commit after every task with its check record (no
trailers). Seed 5_470 (+ group; 2_547 is `StarlightSurveyorsCatalogTests.noveltySeed`, 2_541 … 2_546, 2_548 and 2_556
other Starlight Surveyors tests'; SplitMix64 in each new test file); tests stay short (< 10 s each, asserted locally
only, never on CI), explicit types and plain loops (no nested closure literals). The `host-2` and `host-3` checks run
`swift test --package-path Packages/ExperiencesRound02 --filter StarlightSurveyors`; `host-4` and `host-5` the filters
`StarlightSurveyorsPersistence` and `StarlightSurveyorsReplayCatalog`; the `sim-27` check runs `python3
scripts/xcodebuild_package.py --package Packages/ExperiencesRound02 --scheme ExperiencesRound02-Package --destination
sim-27.2 --action test --only-testing StarlightSurveyorsExperienceTests`; the other commands are verbatim in
[quickstart.md](quickstart.md). Prefix `Packages/ExperiencesRound02/StarlightSurveyors/` below is written out in full
for every file. Model: feature 537's tasks and Crystal Quarry's committed code (a38f392e6 … 73790be67), with its lessons
in the first pass (the scenario manifest digests the progress, now written with traces, so it is regenerated in T-003
with `UPDATE_SCENARIO_MANIFEST=1`; round02-host in five chunks, Starlight Surveyors in chunk 1, filter
`VoxelOrigami|MyceliumArchitect|ErosionPainter|CrystalQuarry|StarlightSurveyors`). Departures from 537 bound by the
clarifications: the trace is the winning play's effective actions (`winningTrace(play)` reads only `play.records`, no
shadow replay: an action names an axis and a step, never a piece); a lock taken back by an unlock leaves with that
unlock, an undone failed commit never enters; one replay step per trace action, a lock its own step; reconciliation
requires the trace's turns and zooms to be at most `actionsSpent` and does NOT bound `actionsSpent` by the budget
(research R7). No {owner} task; one {device} task; no GLSL, `Package.swift`, `project.yml` or VisualCore API change (no
API baseline update). Agents run no `swift test` during baselines. Prerequisites: R02-G25-04, R02-G25-05 and
R02-G25-06 recorded (features 544, 545, 546).

## Phase 1: Setup

- [X] T-R02G2507-001 Baselines on the committed tree after R02-G25-06 is recorded, once on that commit: — Verified 2026-11-30: 2026-11-30: baseline-host, baseline-timing, baseline-round02-1, -2, -3c, -3e, -3f exit=0 (.autonomy/migration/checks/R02-G25-07.baseline-*.json)
  `--name baseline-host` (`swift test --package-path Packages/VisualCore`), `--name baseline-timing` (the five timing
  tests with `VC_TIMING_ASSERTS=1`, names verbatim from `R02-G25-06.baseline-timing.json`), `--name
  baseline-round02-1` (`VoxelOrigami|MyceliumArchitect|ErosionPainter|CrystalQuarry|StarlightSurveyors`), `-2`,
  `-3c`, `-3e`, `-3f` (filters of `.autonomy/migration/checks/R02-G25-06.*.json`); the rendering baseline is
  R02-G25-06's rendering runs (exit 0)

## Phase 2: Story 2 — reconcilable scores (P1) 🎯

- [X] T-R02G2507-002 [P] [US2] Edit — Verified 2026-11-30: 2026-11-30: host-2 exit=0 (.autonomy/migration/checks/R02-G25-07.host-2.json)
  `Packages/ExperiencesRound02/StarlightSurveyors/Core/StarlightSurveyorsProgress.swift` (Result gains "`trace` is
  [StarlightSurveyorsAction], the winning effective actions in the order played: the turns, zooms and locks not undone
  and not taken back by an unlock (that unlock left out too), no failed commit, then `.commit`" and "`verified` is true
  for a win recorded under schema 3"; `init(actionsSpent:stars:)` stays (empty trace, unverified) beside
  `init(actionsSpent:stars:trace:verified:)`; the private `Entry` gains optional `trace` and `verified`: JSON
  `{"actionsSpent", "level", "stars", "trace", "verified"}` "with `trace` written only when not empty and `verified`
  only when true" (absent = empty and false, so an untraced result keeps its schema-2 bytes; an unknown action is a
  decoding error; the decoder's checks stay); `record(level:actionsSpent:certified:mode:trace:)` stores a verified
  result for a campaign or daily win, replacing only "when it spends fewer turns and zooms (ties keep the earlier
  trace)"; `record(level:actionsSpent:certified:mode:)` stays (unverified); practice and replay record nothing;
  `drop(level:)` (reconciliation only, frontier kept); mode `replay(level:)` as `{"level": n, "mode": "replay"}`, valid
  for 1 … 100, `awardsStars` and `opensLevels` false, `budget(base:)` the campaign `base`) and create
  `Packages/ExperiencesRound02/StarlightSurveyors/Core/StarlightSurveyorsReconciliation.swift` (`maxTraceLength` 64;
  "winningTrace(_ play)": one pass over `play.records` keeping a net list that mirrors the kernel's undo stack (each
  accepted turn, zoom, lock, unlock or commit record appends and clears the redo list, undo moves the last net entry to
  the redo list, redo moves it back, event records skipped), then in order each unlock removes the latest kept lock
  before it and every commit entry is dropped, then one `.commit`; no kernel step; an honest trace "holds at most 31 (24
  turns and zooms, 6 locks, the commit)", the certified ones 5 … 12; "verifies(level:result:)": a fresh play of the
  certified level (`generated(number:)`, campaign budget, begun with its tutorial dismissed as `freshPlay(of:)`)
  "accepts 1 … 64 actions ending in its only commit with a win, the trace equals `winningTrace` of the replayed play, it
  spends at most `actionsSpent` turns and zooms, and `stars` equals the stars rule for `actionsSpent` and the certified
  length (`certifiedLength(solution.moves)`)"; no budget bound on `actionsSpent`; a verified result with an empty trace
  or a level that cannot be generated never verifies; "reconcile(progress) → (progress, dropped)": "untraced, unverified
  results are kept unverified"; frontier restored as saved; no clock or random token, the file sits in `Core/` where
  `StarlightSurveyorsInvariantTests` scans it) with
  `Packages/ExperiencesRound02/StarlightSurveyors/CoreTests/StarlightSurveyorsReconciliationTests.swift` (agent B: every
  certified level's witness actions as a trace verify; `winningTrace` over undo, redo, lock, unlock, an undone failed
  commit and a lock taken back after a later turn equals the effective actions; edited stars, actions spent below the
  trace's turns and zooms, a changed trace step, and an illegal, failing, commit-less, after-commit, unlock-holding or
  overlong (65-action) trace are dropped and counted; a verified empty trace dropped; untraced kept; frontier unchanged)
  and the `Packages/ExperiencesRound02/StarlightSurveyors/CoreTests/StarlightSurveyorsProgressTests.swift` updates for
  traces (agent B: traced records, ties keep the earlier trace, practice and replay record nothing, the replay mode's
  Codable form and validity, Codable with traces, schema-2 entries decode unchanged); `--name host-2`

## Phase 3: Stories 1 and 3 — save, migrate, replay (P1, P2)

- [X] T-R02G2507-003 [US1] [US2] [US3] Edit — Verified 2026-11-30: 2026-11-30: host-3 exit=0 (.autonomy/migration/checks/R02-G25-07.host-3.json; 288 tests)
  `Packages/ExperiencesRound02/StarlightSurveyors/Core/Presentation/StarlightSurveyorsExperienceCore.swift` (schema 3,
  the sorted-key JSON object `{"level", "mode", "progress", "records", "sound", "tutorial"}`; migration 2 → 3
  (`migratedToSchemaThree(_:)`: "2 → 3 gives every result an empty trace and `verified: false` and sets `sound`
  false"; 1 → 2 is feature 545's `migratedToSchemaTwo(_:)`); `MigrationChain(currentVersion: 3)`; digest domain
  `"r02-g25.starlight-surveyors.v3"` over the level number, the play fingerprint, the progress with its traces and
  verified flags and the mode (never the tutorial step, the sound choice, the dropped count, the crystal fraction or
  committedAt, the preview, the grabbed ring, the inspected target, the orbit, the hint level, the light levels, the
  quality tier or a time); a campaign or daily win records `winningTrace(play)` (not in replay or practice); restore
  reconciles and exposes `reconciliationDropped` (not digested, not in `==`), and a refused restore throws a
  `StarlightSurveyorsRestoreRefusal` (`damaged`, `levelNumber(n)`, `kernel(error)`, unchanged) whose reason is kept for
  diagnostics (FR-R02G2507-009); rules `noReplay` "r02-g25.no-replay", `replayEnd` "r02-g25.replay-end", `replay`
  "r02-g25.replay"; actions "replay.start [1…100]" (`r02-g25.no-replay` without a verified traced result, restarts
  during a replay), "replay.step" (`r02-g25.replay-end` after the last or once the play has left `playing`,
  `r02-g25.no-replay` outside replay), "replay.stop" (campaign at that level, the frontier when it is not open;
  `r02-g25.no-replay` outside replay); controls 13 → 17; `replayControls`, `canReplay(level:)`, `replayPosition` (the
  play's turn, zoom, lock and commit records, internal `actionRecordCount(_:)`), `replayLength` (0 outside replay),
  `isReplaying`; every other control in replay refused with `r02-g25.replay` except `replay.start`, `replay.step`,
  `replay.stop`, `tutorial.dismiss` and `settings.sound`, nothing recorded; replay plays the certified level with the
  campaign budget, tutorial done, presentation at its defaults, `hint(level:)` nil, and never records; "a saved
  replay's action records must be a prefix of the verified trace with no unlock, undo or redo record, else the payload
  is `damaged`" (`checkReplayPrefix(_:trace:)`, event records skipped), as is a replay mode naming another level; a
  restored replay whose result was dropped or is unverified returns to campaign at that level (the frontier when it is
  not open), the crystal state cleared; "settings.sound [0 … 1]" (`soundRange` 0...1) sets `soundOn` (non-whole values
  `r02-g25.not-whole`, allowed in every mode), snapshotted under `"sound"` ("always written, read as off when
  absent"), part of `==` and not digested, off at opening, reset and migration; `///` on every new public name),
  `Packages/ExperiencesRound02/StarlightSurveyors/Core/Presentation/StarlightSurveyorsScenarios.swift` (wrong value
  counts of the four new controls) and the regenerated
  `Packages/ExperiencesRound02/StarlightSurveyors/scenario-manifest.json` (`UPDATE_SCENARIO_MANIFEST=1`),
  `Packages/ExperiencesRound02/StarlightSurveyors/Core/Presentation/StarlightSurveyorsFeedbackPlan.swift`
  (`refusalText(code:)` words "There is no saved solution to replay for this level.", "The replay is over.", "Stop the
  replay first."; a replay step planned like the action it applies; replay start and stop like a level or mode change
  ("Level n, band b, replay." / "… campaign."); a replayed win claims no stars; `modeName(.replay) == "replay"`) with
  the updates named in clarification Q5 in place —
  `Packages/ExperiencesRound02/StarlightSurveyors/CoreTests/StarlightSurveyorsExperienceCoreTests.swift` (`actionIDs`
  and the count 13 → 17, `schemaVersion` 2 → 3, `digestDomain` v2 → v3, the manifest's control list; migrations 1 → 3
  and 2 → 3, reconciliation on restore, replay rules and codes, the hint nil in replay, a replay saved mid-way restores
  while a changed, reordered, unlock-, undo- or redo-carrying replay or one naming another level is refused `damaged`,
  the sound setting),
  `Packages/ExperiencesRound02/StarlightSurveyors/CoreTests/StarlightSurveyorsProgressionCoreTests.swift`
  (`schemaVersion` and `digestDomain`, the control list and `Core.controls.count` 13 → 17,
  `MigrationError.newerVersion(3)` → 4, the newer snapshot `schemaVersion: 3` → 4 with `.newerSchema(found: 4,
  current: 3)`; replay and sound beside the modes; 1 → 2 → 3 migration of every level; the schema-2
  `,"tutorial":"lock"}` suffix check kept) and
  `Packages/ExperiencesRound02/StarlightSurveyors/CoreTests/StarlightSurveyorsFeedbackPlanTests.swift` (added cases
  only: the three codes, the replay step, replay start and stop, a replayed win);
  `StarlightSurveyorsGestureControllerTests.swift` is not edited (both sides derived); lead; `--name host-3`
- [X] T-R02G2507-004 [P] [US1] [US2] Create — Verified 2026-11-30: 2026-11-30: host-4 exit=0 (.autonomy/migration/checks/R02-G25-07.host-4.json)
  `Packages/ExperiencesRound02/StarlightSurveyors/CoreTests/StarlightSurveyorsPersistenceTests.swift` (agent C, against
  `specs/547-starlight-surveyors-persistence-and-replay/contracts/api.md`: 500 seeded reachable states round-trip with
  equal digests, the sound choice on and off included and never digested; schema 1 and schema 2 payloads of 100 + 100
  seeded states migrate and restore with progress kept, results unverified and sound off; 200 seeded saves: honest
  results survive, edited ones (stars, actions spent below what the trace spends, a trace step, an illegal, failing,
  commit-less, unlock-holding or overlong trace, a verified result without a trace) are dropped and counted, the
  frontier never changes; damaged payloads (unknown trace action, invalid progress, unknown mode or tutorial step)
  refused and schema 4 refused as `snapshot.newer-schema`; FR-R02G2507-005: the same save restores to an equal digest
  twice and the daily level depends only on the date given; SplitMix64 streams from seed 5_470 + group, explicit
  types, plain loops); `--name host-4` (SC-R02G2507-001, 002, 003)
- [X] T-R02G2507-005 [P] [US3] Create — Verified 2026-11-30: 2026-11-30: host-5 exit=0 (.autonomy/migration/checks/R02-G25-07.host-5.json)
  `Packages/ExperiencesRound02/StarlightSurveyors/CoreTests/StarlightSurveyorsReplayCatalogTests.swift` (agent C): for
  each of the 100 certified levels (10 groups of 10, each under 10 s; the levels certified once per process) win the
  level in campaign through the adapter with its certified actions (`StarlightSurveyorsSolver.actions(_:)`, the commit
  last), check the stored trace equals the witness actions (5 … 12), then `replay.start [level]` and `replay.step` to
  the end, checking each step's play fingerprint against the witness file's recorded fingerprints (step i equals
  fingerprint i + 1, i + 2 on the tutorial levels 1 … 3, counting from 1; read as `StarlightSurveyorsCatalogTests`
  reads `docs/games/starlight-surveyors/levels/NNN.witness.json`; an isolated copy without them fails, never skips),
  the replay ending won with `r02-g25.replay-end` on a further step, and the progress unchanged; `--name host-5`
  (SC-R02G2507-004)

## Phase 4: Panel and simulator proof

- [X] T-R02G2507-006 [US3] Edit — Verified 2026-11-30: 2026-11-30: presenter and controls compiled and exercised by the sim-27 run of T-007 (71 tests); identity and accessibility tests edited in place pass
  `Packages/ExperiencesRound02/StarlightSurveyors/Experience/StarlightSurveyorsPresenter.swift` and
  `Packages/ExperiencesRound02/StarlightSurveyors/Experience/StarlightSurveyorsControls.swift` (`startReplay(port:)`,
  `stepReplay(port:)`, `stopReplay(port:)`; Replay for a verified solved level, Step and Stop with labels and values,
  identifiers `replay`, `replay-step`, `replay-stop`, `replay-position` (in `identifierNames`) laid out as the rest of
  the panel (button rows that become columns at accessibility text sizes, wrapping text, `readableWidth` 520);
  `absorbReplay(_:)` fills the mirror's `replayAvailable`, `replaying`, `replayPosition`, `replayLength`
  (`replayPositionLabel` "Step p of n", `replayStepValue` "step p of n", `replayStopValue` "n steps", `replayValue`
  "level n"); the mirror's `modeName(.replay)` is "replay"; the commit step's crystallization starts at
  `noteShown(time:)` as after any won commit (0.5 s after the first frame, at once under Reduce Motion or Reduce
  Flashing, `crystalAtOnce`); the Sound button calls `saveSound(on: !mirror.soundOn)`, which sends `settings.sound`,
  and `absorbSaved(_:previous:)` applies `core.soundOn` on the first core and on change, replacing R02-G25-06's
  presenter-held choice (`setSound(on:)` stays the presentation path); the dropped results announced once per
  presenter (`droppedAnnounced`) as `state` by `droppedText(_:)` / `droppedPlan(_:)` (trigger `droppedTrigger`
  "dropped"): "n saved results could not be checked and were removed." or "1 saved result could not be checked and was
  removed."; refused replay actions logged by bare code in `refusalLog` as other refusals (FR-R02G2507-009)); lead;
  update in place
  `Packages/ExperiencesRound02/StarlightSurveyors/ExperienceTests/StarlightSurveyorsExperienceIdentityTests.swift`
  (schema version, digest, action ids) and
  `Packages/ExperiencesRound02/StarlightSurveyors/ExperienceTests/StarlightSurveyorsAccessibilityTests.swift` (the
  Sound button's action, now `saveSound(on: !mirror.soundOn)`, and the identifier names gaining the four replay
  identifiers; the tests that drive `setSound(on:)` keep it); `StarlightSurveyorsGestureWiringTests.swift` is not
  edited
- [X] T-R02G2507-007 [P] [US3] Create — Verified 2026-11-30: 2026-11-30: sim-27 exit=0 (.autonomy/migration/checks/R02-G25-07.sim-27.json; 71 tests incl. 5 replay tests); no agent-file fix, so no host-6
  `Packages/ExperiencesRound02/StarlightSurveyors/ExperienceTests/StarlightSurveyorsReplayTests.swift` (agent C, with
  the presenter's exact texts in its brief: replay through the port reproduces the fingerprints action by action and
  ends won; orbit, inspection and preview allowed and other actions refused `r02-g25.replay` and announced "Stop the
  replay first." during replay; progress unchanged; the dropped announcement exactly once; the saved sound choice
  applied on open; the stored schema examples of the app registry come with R02-G25-09); `--name sim-27`
  (SC-R02G2507-006), then `--name host-6` after any fix to B's or C's files

## Phase 5: Regression, documentation and close

- [X] T-R02G2507-008 Docs: `docs/architecture/starlight-surveyors.md` (persistence and replay: schema 3, — Verified 2026-11-30: 2026-11-30: round02-host-1, -2, -3c, -3e, -3f exit=0 (.autonomy/migration/checks/R02-G25-07.round02-host-*.json)
  reconciliation, replay, sound setting), `Packages/ExperiencesRound02/README.md`, `docs/automatedtesting.md` (the new
  tests and the round-two chunks); `--name round02-host-1`, `-2`, `-3c`, `-3e`, `-3f` (the filters of the baselines;
  Starlight Surveyors in chunk 1)
- [X] T-R02G2507-009 No Stage One breakage: `--name rendering-27`, `--name rendering-26`, `--name experiences`, — Verified 2026-11-30: 2026-11-30: rendering-27, rendering-26, experiences, host-full, app-unit exit=0 (.autonomy/migration/checks/R02-G25-07.{rendering-27,rendering-26,experiences,host-full,app-unit}.json)
  `--name host-full`, `--name app-unit` (`python3 scripts/release_check.py --only app-build-for-testing-ios27
  app-unit-ios27`, because of the schema changes)
- [X] T-R02G2507-010 Reference regression chunk 1 (`--name reference-1`) — Verified 2026-11-30: 2026-11-30: reference-1 exit=0 (.autonomy/migration/checks/R02-G25-07.reference-1.json)
- [X] T-R02G2507-011 Reference regression chunk 2 (`--name reference-2`) — Verified 2026-11-30: 2026-11-30: reference-2 exit=0 (.autonomy/migration/checks/R02-G25-07.reference-2.json)
- [X] T-R02G2507-012 Script tests, run alone as `python3 scripts/test_scripts.py` (`--name script-tests`; no run-check — Verified 2026-11-30: 2026-11-30: script-tests exit=0 (.autonomy/migration/checks/R02-G25-07.script-tests.json)
  or tick meanwhile)
- [ ] T-R02G2507-013 {device} After ImplementationLock-100: a save survives a real app termination on D1, then D2 and
  D3 (D3 stays on iPadOS 26.5) (SC-R02G2507-007)
- [X] T-R02G2507-014 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then seal and record; — Verified 2026-11-30: 2026-11-30: converged in one round (nothing appended); README updated; seal and record follow
  README row (persistence and replay) and gate list updated, round-two game-feature count 246 → 247

## Dependencies and parallel work

R02-G25-06 recorded → 001 → 002 (agent B) → {003 (lead), 004 and 005 (agent C, against the contract)} → 004, 005
retested after 003 → 006 (lead) with 007 (agent C, drafted from the presenter's exact texts) → 008 … 012, 014; 013
stays open until device testing. Agent B may draft in an isolated copy before 001 but runs no `swift test` during
baselines. One writer per file: B owns `StarlightSurveyorsProgress.swift`, `StarlightSurveyorsReconciliation.swift`,
`StarlightSurveyorsReconciliationTests.swift` and `StarlightSurveyorsProgressTests.swift`; C
`StarlightSurveyorsPersistenceTests.swift`, `StarlightSurveyorsReplayCatalogTests.swift` and
`StarlightSurveyorsReplayTests.swift`; the adapter, scenarios, manifest, feedback plan and its tests, the core,
progression, identity and accessibility tests, presenter, controls, docs and README stay with the lead. Agents do not
build in the repository, commit or push. Parallel: 002 ([P], before the lead's adapter work), 004 and 005 ([P], beside
003), 007 ([P], beside 006). No `{owner}` task. Not needed: `catalog-search`, `packages` (no registration or catalog
change), `xcodegen generate` (no app file added); CI's round02 half b filter already includes `StarlightSurveyors`.

Implementation strategy: MVP Stories 1 and 2 (traces and reconciliation in the Core, then schema 3, migration, digest
v3 and reconcile on restore in the adapter with the persistence tests), then Story 3 (replay in the core, the replay
catalog test, the panel and the simulator replay tests), then regression and close.

Coverage: FR-R02G2507-001 → 003, 004; FR-R02G2507-002 → 003, 004; FR-R02G2507-003 → 002, 003, 004;
FR-R02G2507-004 → 003, 005, 006, 007; FR-R02G2507-005 → 004; FR-R02G2507-006 → 003, 008 … 012; FR-R02G2507-007 →
003, 004, 006, 007; FR-R02G2507-008 → 003, 006, 007; FR-R02G2507-009 → 003, 006; SC-R02G2507-001 → 004;
SC-R02G2507-002 → 004; SC-R02G2507-003 → 002, 004; SC-R02G2507-004 → 005; SC-R02G2507-005 → 001, 008 … 012;
SC-R02G2507-006 → 007; SC-R02G2507-007 → 013.
