# Tasks: R02-G25-05 — Starlight Surveyors: progression and player teaching

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/api.md](contracts/api.md), [quickstart.md](quickstart.md). Gate R02-G25-05 (migration ledger). Evidence:
`python3 scripts/migration_ledger.py run-check --gate R02-G25-05 --name <check> -- <command>` (never a scratchpad path;
recorded only after every agent has reported and its draft is retested in the repository; read `exit=` before ticking;
a rerun after a fix takes the next suffix, `host-5`, `sim-27-2` …). Commit after every task with its check record (no
trailers). Seed 2_545 (SplitMix64 in the tests); tests stay short (< 10 s each, asserted locally only, never on CI),
explicit types and plain loops (no nested closure literals). Every `host` check runs `swift test --package-path
Packages/ExperiencesRound02 --filter StarlightSurveyors`; the `sim-27` check runs `python3
scripts/xcodebuild_package.py --package Packages/ExperiencesRound02 --scheme ExperiencesRound02-Package --destination
sim-27.2 --action test --only-testing StarlightSurveyorsExperienceTests`; the other commands are verbatim in
[quickstart.md](quickstart.md). Prefix `Packages/ExperiencesRound02/StarlightSurveyors/` below is written out in full
for every file. Agents B and C model their files on Crystal Quarry's (feature 535: `CrystalQuarryHints.swift`,
`CrystalQuarryProgress.swift`) and draft new files only, in isolated copies; agents run no `swift test` during
baselines. No {owner} task; one {device} task (the spec's device-only checks wait for ImplementationLock-100). No GLSL,
`Package.swift`, `project.yml` or VisualCore change: the texts are panel text; the CPU reference for hints and failures
is the kernel itself (`StarlightSurveyorsPuzzle`, `StarlightSurveyorsSky`, `StarlightSurveyorsSolver`).

## Phase 1: Setup

- [X] T-R02G2505-001 Baselines on the committed tree after R02-G25-04 is recorded (`5f25b0523`), once on that commit: — Verified 2026-11-29: 2026-11-29: baseline-host, baseline-timing, baseline-round02-1, -2, -3c, -3e, -3f exit=0 (.autonomy/migration/checks/R02-G25-05.baseline-*.json)
  `--name baseline-host` (`swift test --package-path Packages/VisualCore`), `--name baseline-timing` (the five timing
  tests with `VC_TIMING_ASSERTS=1`, names verbatim from `R02-G25-04.baseline-timing.json`), `--name
  baseline-round02-1` (`VoxelOrigami|MyceliumArchitect|ErosionPainter|CrystalQuarry|StarlightSurveyors`), `-2`,
  `-3c`, `-3e`, `-3f` (filters of `.autonomy/migration/checks/R02-G25-04.*.json`); the rendering baseline is
  R02-G25-04's rendering runs (exit 0)

## Phase 2: Stories 2 and 3 — hints and failure explanation (P1) 🎯

- [X] T-R02G2505-002 [P] [US2] [US3] Create — Verified 2026-11-29: 2026-11-29: host-2 exit=0 (.autonomy/migration/checks/R02-G25-05.host-2.json)
  `Packages/ExperiencesRound02/StarlightSurveyors/Core/StarlightSurveyorsHints.swift` (contract
  `StarlightSurveyorsHintPlan`, `StarlightSurveyorsHintKind` turn, zoom, lock, commit, stuck, retry,
  `StarlightSurveyorsHint` with `commitText`, `failedText`, `stuckText`, `kind(of:)` (unlock: nil) and
  `moveText(level:move:position:on:)`, `StarlightSurveyorsHints` with `workBound` 15,000, `maxActions` 8,
  `plan(_:certified:workBound:)`, `hint(level:play:certified:)` and the internal `search(_:workBound:)` returning the
  work; data model: the plan's moves are "the witness's remaining moves while pose and locks equal those after a prefix
  of the witness's moves and the actions left cover their turns and zooms; else the first winning path of the (pose,
  locked) search within min(actions left, 8) turns and zooms; empty when the report already wins; nil when a locked
  checkpoint fails, none is found or 15,000 states would be settled" — the prefix compared on
  `StarlightSurveyorsPuzzle.Position`'s pose and locks (never `actionsSpent`), a failing locked checkpoint found by
  `StarlightSurveyorsSolver.passes`, the search over the solver's `steps` and `stepped(_:_:_:)` in the contract's
  order, a lock only when the next checkpoint passes, never unlock or a refused step; the hint: "won, loading,
  tutorial, paused, `result` after a win: none; failed: retry text; never changes the state; back to level 1 after any
  change of the play"; level 1 the kind ("Turn a gimbal", "Change the zoom", "Lock the checkpoint"), level 2 which
  ("Turn gimbal y down", "Zoom out" or "Zoom in", "Lock checkpoint 2"), level 3 the exact step in the level's words
  (`StarlightSurveyorsPose.degrees(_:)`, `zoomWords(_:)`, `StarlightSurveyorsPose.words`); the texts of clarification
  Q1 and Q3 verbatim, the stuck text "No way to win was found in the actions left: undo or unlock, or retry the
  level." at every level; `StarlightSurveyorsFailureExplanation` with `advice` and `sentence(_:level:)`: "the level's
  `failureDescription` (depth, edge, aperture, glare, unfinished), first letter capitalised, then ". Undo the last
  action or retry the level."") with
  `Packages/ExperiencesRound02/StarlightSurveyors/CoreTests/StarlightSurveyorsHintsTests.swift` (per band of 20 every
  opening's plan is the witness and exact hints re-asked after every action, then the commit, win with the certified
  turns and zooms, 5 groups; 200 seeded reachable states (seed 2_545 + group, 8 × 25: 0 … 4 random legal actions,
  unlocks included, from a random certified opening, sometimes one undone) every exact hint accepted by the kernel,
  stuck only when an independent brute force (depth-first over `StarlightSurveyorsPuzzle` positions, locks judged by
  `StarlightSurveyorsSky.report`, memo per (pose, locks, depth left)) finds no win within min(actions left, 8), work
  ≤ 15,000; 500 seeded failures (seed 2_545 + 100 + quarter, 4 × 125, every fifth aimed at depth, edge, aperture,
  glare, unfinished in turn; depth by the shortest turn route, in practice mode (budget 24) when the campaign budget is
  short; glare on levels 36 and 41 with 2 and 6 turns and zooms) explained with their true checkpoint, star, lens,
  edge and measured values in the texts of clarification Q3; a hint never changes the play; refused steps and unlock
  never suggested; the commit text when the report wins; the work bound refuses a search set below the space); agent
  B; `--name host-2`

## Phase 3: Stories 1 and 4 — tutorial and progress (P1, P2)

- [X] T-R02G2505-003 [P] [US1] [US4] Create — Verified 2026-11-29: 2026-11-29: host-3 exit=0 (.autonomy/migration/checks/R02-G25-05.host-3.json)
  `Packages/ExperiencesRound02/StarlightSurveyors/Core/StarlightSurveyorsProgress.swift` (contract
  `StarlightSurveyorsTutorialStep` aim, lock, commit, done with `tutorialLevels` 1 … 3, `initial(tutorial:)`,
  `initial(level:)`, `advances(_:)`, `locksThisOpening(_:)`, `text`, `advanced(afterAction:locksThisOpening:ended:)`,
  `dismissed()` and the texts of clarification Q2 verbatim; data model: "levels 1 … 3; aim → lock after an accepted
  turn, zoom or lock; lock → commit once a lock is in this opening's records; any → done at the level's end; dismiss →
  done (always accepted, a no-op at done); unlock, undo and redo never move it (a redo only by ending the level); it
  never moves back"; `StarlightSurveyorsProgress` with `Result`, `levels`, `levelsPerBand` 20, `bands`, `starRange`,
  `dailyEpochYear` 2026, `dailyMultiplier` 9, `dailyYears` 1 … 9999, `best(_:)`, `stars(of:)`, `band(of:)`,
  `open(through:)`, `isOpen(_:)`, `nextOpen(after:)`, `stars(actionsSpent:certified:)` (3 at most the certified
  length, 2 at most that + 2, else 1), `actionsSpent(_:)` (turn and zoom records, undone ones included),
  `certifiedLength(_:)`, `record(level:actionsSpent:certified:mode:)`, `dailyLevel(year:month:day:)`,
  `daysFromEpoch(year:month:day:)` and `encoded()`: "level 1 open (a fresh opening of level N opens 1 … N); a
  campaign win opens the next; a better result replaces a worse, never the reverse; stars 1 … 3, count ≥ 1; bands of
  20 ("Band b of 5")"; `StarlightSurveyorsMode` campaign, practice, daily(level:) with `practiceBudget` 24,
  `budget(base:)`, `awardsStars`, `opensLevels`, `isValid`: "daily = (days since 2026-01-01 × 9) mod 100 + 1, years
  1 … 9999, impossible dates refused `r02-g25.date`; practice budget 24, no stars, opens nothing; daily records but
  opens nothing", negative day counts wrapped into 0 … 99, proleptic Gregorian in integer arithmetic) with
  `Packages/ExperiencesRound02/StarlightSurveyors/CoreTests/StarlightSurveyorsProgressTests.swift` (tutorial on
  levels 1 … 3 by the witnesses, aim → lock → commit → done; 500 seeded (seed 2_545) step walks never moving back;
  dismissal at `done` and off the tutorial levels a no-op; the star edges; a 100-level progress script; every date
  2026-01-01 … 2036-12-31 in 1 … 100 against an independent day count, every 100 consecutive days visiting each level
  once; the known values 2026-01-01 → 1, 2026-01-02 → 10, 2026-11-29 → 89, 2027-01-01 → 86, 2025-12-31 → 92,
  2028-02-29 → 2, 2036-12-31 → 54; impossible dates such as 2027-02-29 nil; Codable round trips); agent C; `--name
  host-3`

## Phase 4: Adapter, scenarios, presenter

- [X] T-R02G2505-004 [US4] Edit — Verified 2026-11-29: 2026-11-29: host-4 exit=0 (.autonomy/migration/checks/R02-G25-05.host-4.json; 235 tests in the StarlightSurveyors filter)
  `Packages/ExperiencesRound02/StarlightSurveyors/Core/Presentation/StarlightSurveyorsExperienceCore.swift` (controls
  appended in this order `level.select [1 … 100]`, `mode.daily [1 … 9999, 1 … 12, 1 … 31]`, `mode.practice`,
  `mode.campaign`, `tutorial.dismiss` (8 → 13); `StarlightSurveyorsExperienceRule.locked` `"r02-g25.locked"`, `.date`
  `"r02-g25.date"`, non-whole values `r02-g25.not-whole`; `practiceLevel(of:)` with budget 24 on a copy of the level
  (`StarlightSurveyorsLevel.budgets.upperBound`), no stars, no unlocks; the daily level playable while locked in the
  campaign, a daily win recording that level's best result and opening nothing; `mode.campaign` the current level
  fresh (the frontier level when it is not open); choosing a level or mode starts a fresh play (records dropped,
  tutorial at `initial(level:)`); presentation "reset at an opening, `level.select`, a mode change, `level.next`, reset
  and restore" (hint level, crystal fraction, preview, grabbed ring, inspected target, orbit, quality tier, never
  digested or snapshotted); `progress`, `mode`, `tutorial`, `certifiedMoves`, `certifiedActionCount`, `band`,
  `hint(level:)`, `failureExplanation` from `generated(number:)`'s certified plan (cached once per process); digest
  domain `"r02-g25.starlight-surveyors.v2"`; snapshot schema 2: "migration from schema 1; damaged or out-of-range
  payloads throw `.damaged`, the level `.levelNumber`, a refused trace `.kernel`; digest v2 over level, play
  fingerprint, progress, mode", payload `{"level", "mode", "progress", "records", "tutorial"}` (sorted keys), the
  tutorial step snapshotted but not digested, `migrations` (1 → 2) and `migratedToSchemaTwo(_:)` per clarification
  Q5; `level.next` to the next open level in campaign mode, refused `r02-g25.locked` when none (no wrap from 100 to
  1); no level gated by payment) with tests in
  `Packages/ExperiencesRound02/StarlightSurveyors/CoreTests/StarlightSurveyorsProgressionCoreTests.swift` (the five
  controls and their refusals, a locked daily level played without opening it, practice budget 24 without stars, a
  schema-2 round trip reproducing the digest, the migration of a schema-1 payload of every level 1 … 100 from the
  stored witnesses in 10 groups, every malformed payload refused with its error, newer payloads refused); update in
  place only the assertions plan.md names in
  `Packages/ExperiencesRound02/StarlightSurveyors/CoreTests/StarlightSurveyorsExperienceCoreTests.swift` (13 action
  ids, schema 2, digest v2, "100 wraps to 1" → refused `r02-g25.locked`, the manifest's control list),
  `Packages/ExperiencesRound02/StarlightSurveyors/CoreTests/StarlightSurveyorsViewOrbitTests.swift`
  (`thePresentationStateReturnsToItsDefaults` first wins the certified plan, research R11) and
  `Packages/ExperiencesRound02/StarlightSurveyors/ExperienceTests/StarlightSurveyorsExperienceIdentityTests.swift`
  (schema 2, the action ids, the step text instead of `StarlightSurveyorsPresenter.tutorial`); update
  `Packages/ExperiencesRound02/StarlightSurveyors/Core/Presentation/StarlightSurveyorsScenarios.swift`
  (`nextLevel(after:) -> Int?`, nil after 100, `moveOnEntries(_:)` with the refusal then `level.select [1]` from 100;
  the rejection scenario gains the wrong-count, out-of-range, not-whole, locked and date rows) and regenerate
  `Packages/ExperiencesRound02/StarlightSurveyors/scenario-manifest.json` (`UPDATE_SCENARIO_MANIFEST=1`); lead;
  `--name host-4`
- [X] T-R02G2505-005 [US1] [US2] [US3] [US4] Edit — Verified 2026-11-29: 2026-11-29: sim-27 exit=0 (.autonomy/migration/checks/R02-G25-05.sim-27.json; 54 tests incl. 12 teaching tests); no fix to B's or C's files, so no host-5
  `Packages/ExperiencesRound02/StarlightSurveyors/Experience/StarlightSurveyorsPresenter.swift` (the tutorial step
  text replacing the single `tutorial` sentence; the hint at its current level — "Hint" raises the level 1 → 2 → 3,
  any play change resets it — searched by the nonisolated `hintTexts(_:certified:) -> [String]?` in `Task.detached`
  with a generation counter raised by every new search and every hidden hint, a finished search owning the hint only
  when its generation is current and its play equals the presenter's, "Finding a hint…" meanwhile; the failure
  explanation in the existing `failure` row replacing `StarlightSurveyorsMirror.failureText`; "Band b of 5", the goal
  "Win in at most k turns and zooms for 3 stars" and "Best: s of 3 stars" or "Best: not won yet"; `refusalText(code:)`
  words for `r02-g25.locked` ("that level is not open yet: win the level before it", "there is no next open level")
  and `r02-g25.date` ("that date does not exist"), logged as refusals are; the local calendar date for Daily, never
  leaving the device; wrapping panel text, never over the instrument) and
  `Packages/ExperiencesRound02/StarlightSurveyors/Experience/StarlightSurveyorsControls.swift` (research R14: teaching
  block — `tutorial`, "Dismiss tutorial" `dismiss-tutorial`, "Hint" `hint` with value "none shown" or "level n of 3",
  `hint-text`, `failure`, `band`, `goal`, `stars`; progress block — `mode`, "Campaign" `campaign`, "Daily" `daily`,
  "Practice" `practice`, "Level -" `level-minus` and "Level +" `level-plus` over the open levels with band and stars
  in `level-picked`'s label, "Play level" `play-level`; Buttons only, never a segmented picker or stepper, each with
  label, value and identifier; existing identifiers unchanged); agent D writes
  `Packages/ExperiencesRound02/StarlightSurveyors/ExperienceTests/StarlightSurveyorsTeachingTests.swift` (the panel
  shows the tutorial steps, the three hint levels equal to the Core's texts, a stale search never owning the hint,
  hints followed to a 3-star win, the failure explanation, band, goal and stars; Practice, Daily, Campaign and the
  level picker reach the adapter; locked and impossible-date refusals read in words), given the presenter's exact
  texts; lead (presenter, controls); `--name sim-27`, then `--name host-5` after any fix to B's or C's files

## Phase 5: Regression, documentation and close

- [X] T-R02G2505-006 Docs: `docs/architecture/starlight-surveyors.md` (teaching and progression), — Verified 2026-11-29: 2026-11-29: round02-host-1, -2, -3c, -3e, -3f exit=0 (.autonomy/migration/checks/R02-G25-05.round02-host-*.json)
  `Packages/ExperiencesRound02/README.md`, `docs/automatedtesting.md`; `--name round02-host-1`, `-2`, `-3c`, `-3e`,
  `-3f` (the filters of the baselines; Starlight Surveyors in chunk 1)
- [X] T-R02G2505-007 No Stage One breakage: `--name rendering-27`, `--name rendering-26`, `--name experiences`, — Verified 2026-11-29: 2026-11-29: rendering-27, rendering-26, experiences, host-full, app-unit exit=0 (.autonomy/migration/checks/R02-G25-05.{rendering-27,rendering-26,experiences,host-full,app-unit}.json)
  `--name host-full`, `--name app-unit` (`python3 scripts/release_check.py --only app-build-for-testing-ios27
  app-unit-ios27`, as at R02-G24-05, because the snapshot schema changes)
- [X] T-R02G2505-008 Reference regression chunk 1 (`--name reference-1`) — Verified 2026-11-29: 2026-11-29: reference-1 exit=0 (.autonomy/migration/checks/R02-G25-05.reference-1.json)
- [X] T-R02G2505-009 Reference regression chunk 2 (`--name reference-2`) — Verified 2026-11-29: 2026-11-29: reference-2 exit=0 (.autonomy/migration/checks/R02-G25-05.reference-2.json)
- [X] T-R02G2505-010 Script tests, run alone as `python3 scripts/test_scripts.py` (`--name script-tests`) — Verified 2026-11-29: 2026-11-29: script-tests exit=0 (.autonomy/migration/checks/R02-G25-05.script-tests.json)
- [ ] T-R02G2505-011 {device} After ImplementationLock-100: panel layout on iPad, the texts' legibility, VoiceOver and
  the hint search's frame cost on D1, then D2 and D3 (D3 stays on iPadOS 26.5) (FR-R02G2505-008)
- [X] T-R02G2505-012 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then seal and record; — Verified 2026-11-29: 2026-11-29: converged in one round (nothing appended; the contract already lists every added public name); README updated; seal and record follow
  README row (teaching and progression) and gate list updated, round-two game-feature count 244 → 245

## Dependencies and parallel work

R02-G25-04 recorded → 001 → {002 (agent B), 003 (agent C)} → 004 (lead) → 005 (lead; agent D writes the teaching
tests) → 006 … 010, 012; 011 stays open until device testing. Agents B and C may draft their new files in isolated
copies before 001 but run no `swift test` during baselines. One writer per file: B owns `StarlightSurveyorsHints.swift`
and its tests, C `StarlightSurveyorsProgress.swift` and its tests, D `StarlightSurveyorsTeachingTests.swift`; the
adapter, scenarios, manifest, presenter, controls, the progression core tests, the changed existing tests, docs and
README stay with the lead. Parallel: 002 and 003 ([P]); 005's teaching tests are drafted alongside the presenter from
its exact texts. No `{owner}` task. Not needed: `catalog-search`, `packages` (no registration or catalog change).

Implementation strategy: MVP Stories 2 and 3 (hints and failure explanation in the Core), then tutorial and progress,
then the adapter (schema 2, digest v2, the five controls) with scenarios and manifest, then the presenter and panel,
then regression and close.

Coverage: FR-R02G2505-001 → 003, 005; FR-R02G2505-002 → 002, 005; FR-R02G2505-003 → 002, 005; FR-R02G2505-004 →
003, 004, 005; FR-R02G2505-005 → 003, 004; FR-R02G2505-006 → 004; FR-R02G2505-007 → 004, 006 … 010; FR-R02G2505-008
→ 005, 011; FR-R02G2505-009 → 002, 003, 004; FR-R02G2505-010 → 004, 005; SC-R02G2505-001 → 003, 005;
SC-R02G2505-002 → 002, 005; SC-R02G2505-003 → 002; SC-R02G2505-004 → 003, 004; SC-R02G2505-005 → 004;
SC-R02G2505-006 → 004, 006 … 010.
