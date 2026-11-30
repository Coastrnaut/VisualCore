# Tasks: R02-G25-09 — Starlight Surveyors: simulator integration and full app lock

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/api.md](contracts/api.md), [quickstart.md](quickstart.md). Gate R02-G25-09 (migration ledger). Evidence:
`python3 scripts/migration_ledger.py run-check --gate R02-G25-09 --name <check> -- <command>` (never a scratchpad path;
recorded only after every agent has reported and its draft is retested in the repository; read `exit=` before ticking;
a rerun after a fix takes the next suffix, `host-2`, `app-ui-2` …). Commit after every task with its check record (no
trailers). Seed 3_549 (the examples' envelope, step 0; no clock or random source); tests stay short (< 10 s each,
asserted locally only, never on CI; interface tests < 90 s plus about 30 s of setup per launch, SC-R02G2509-001),
explicit types and plain loops (no nested closure literals). The commands of each check are verbatim in
[plan.md](plan.md) (Evidence checks) and [quickstart.md](quickstart.md). No {owner} task; one {device} task; no GLSL,
`Package.swift`, VisualCore API or CPU reference change (no API baseline update); the one panel change is the `target`
identifier. Agents run no `swift test` during baselines or a chain of the lead. Prerequisites: R02-G25-01 …
R02-G25-07 recorded; R02-G25-08 (feature 548) recorded before T-R02G2509-001.

## Phase 1: Setup

- [X] T-R02G2509-001 Baselines on the committed tree after R02-G25-08 is recorded, once on that commit: — Verified 2026-11-30: Verified 2026-11-30: run-checks R02-G25-09/baseline-host, baseline-timing, baseline-round02-1, -2, -3c, -3e, -3f all exit=0 after R02-G25-08's record
  `--name baseline-host` (`swift test --package-path Packages/VisualCore`), `--name baseline-timing` (the five timing
  tests with `VC_TIMING_ASSERTS=1`, names verbatim from `R02-G25-08.baseline-timing.json`), `--name
  baseline-round02-1` (`VoxelOrigami|MyceliumArchitect|ErosionPainter|CrystalQuarry|StarlightSurveyors`), `-2`,
  `-3c`, `-3e`, `-3f` (filters of `.autonomy/migration/checks/R02-G25-08.baseline-round02-*.json`); the rendering
  baseline is R02-G25-08's rendering runs (exit 0)

## Phase 2: Foundational

- [X] T-R02G2509-002 Create — Verified 2026-11-30: Verified 2026-11-30: run-check R02-G25-09/host exit=0 (341 tests in 27 suites, StarlightSurveyorsSchemaExampleTests 8; digests schema 1 372bb2d7…, schema 2 daa9ffcf…)
  `Packages/ExperiencesRound02/StarlightSurveyors/Core/StarlightSurveyorsSchemaExamples.swift` (contracts/api.md:
  `schemaExamplePayload(version:)`, `schemaExample(version:seed:)`, `schemaOneExample()`, `schemaTwoExample()`; the
  envelope of `CrystalQuarrySchemaExamples`, seed 3_549, step 0; schema 1 `{level: 1, records}` of a fresh play of
  level 1 with one accepted `turn (x, −1)` (`gimbal.turn [0, −1]`, x 47 → 46 steps, 1 of 9 actions spent), playing and
  unwon; schema 2 `{level, mode, progress, records, tutorial}`: campaign, the tutorial done, frontier 2, a fresh play's
  records, level 1 solved with 4 actions spent and 2 stars against
  `StarlightSurveyorsProgress.certifiedLength(solution.moves)` (3), no trace) with
  `Packages/ExperiencesRound02/StarlightSurveyors/CoreTests/StarlightSurveyorsSchemaExampleTests.swift` (both restore
  through 1 → 2 → 3: schema 1 with no won level, frontier 1, campaign, tutorial `aim`, sound off, 8 of 9 left;
  schema 2 with level 1 at 2 stars, `verified` false, an empty trace, `canReplay(level: 1)` false, frontier 2, tutorial
  `done`, sound off; the digests pinned as built from the first host run; versions other than 1 and 2 give nil); edit
  `Apps/VisualCore/App/ExperienceRegistry.swift` (`examples: [schemaOneExample(), schemaTwoExample()].compactMap
  { $0 }` on `starlightSurveyors`; the comment "Snapshot schema 1, so no earlier example is stored yet" corrected to
  schema 3); lead; `--name host -- swift test --package-path Packages/ExperiencesRound02 --filter
  StarlightSurveyors`

## Phase 3: Story 1 — the game works inside the real app (P1) 🎯

- [X] T-R02G2509-003 [US1] Edit — Verified 2026-11-30: Verified 2026-11-30: run-check R02-G25-09/sim-27 exit=0 (85 tests in 11 suites on iOS 27.2, StarlightSurveyorsIdentifierTests 6: 57 names, 50 identifier calls)
  `Packages/ExperiencesRound02/StarlightSurveyors/Experience/StarlightSurveyorsControls.swift`
  (`.accessibilityIdentifier(port.identifier("target"))` on the level description `Text(mirror.targetLabel)`;
  `target` added to `identifierNames`, 57 names) and create
  `Packages/ExperiencesRound02/StarlightSurveyors/ExperienceTests/StarlightSurveyorsIdentifierTests.swift` (the 57
  names unique lower-case tokens; each of the 44 literal names (with `target`) once as `port.identifier("<name>")` in
  the panel source; `failure` exactly twice, on the exclusive branches `if let failure = mirror.failureText,
  mirror.explanation == nil {` and `if let explanation = mirror.explanation {`; each of the four templates
  `turn-\(lower)-minus`, `turn-\(lower)-plus`, `gimbal-\(lower)`, `inspect-gimbal-\(name)` once, expanded over x, y
  and z to exactly the 12 listed gimbal names; 50 `port.identifier(` calls in all (44 + 2 + 4); the port prefixes
  every name `experience.r02-g25.starlight-surveyors.` (`StarlightSurveyorsTest.open`); no panel text exempt, spec
  Clarifications Q1); lead; `--name sim-27 -- python3 scripts/xcodebuild_package.py --package
  Packages/ExperiencesRound02 --scheme ExperiencesRound02-Package --destination sim-27.2 --action test
  --only-testing StarlightSurveyorsExperienceTests`
- [X] T-R02G2509-004 [US1] Edit `scripts/release_check.py` (`UI_CHUNKS["h4"] = ["STSPlayUITests", — Verified 2026-11-30: Verified 2026-11-30: grep -n '"h4"' scripts/release_check.py finds UI_CHUNKS line 353 and SERIAL_CHUNKS line 358; test_starlight_surveyors_ui_chunk added (script tests run alone in T-012)
  "STSReplayUITests"]` after `g4`, `"h4"` in `SERIAL_CHUNKS`; the key grepped free first) and `scripts/test_scripts.py`
  (`test_starlight_surveyors_ui_chunk`: the key `h4` once among the keys, its classes in no other chunk, serial, no
  `--parallel`; any new test class above the `if __name__ == "__main__":` block); lead; `grep -n '"h4"'
  scripts/release_check.py` finds both entries (the script tests run alone in T-R02G2509-012)
- [X] T-R02G2509-005 [P] [US1] Create `Apps/VisualCore/Tests/UI/StarlightSurveyors/STSSupport.swift`, — Verified 2026-11-30: Verified 2026-11-30: xcodegen generate; run-check R02-G25-09/app-ui exit=0 (app-build-for-testing-ios27 pass; app-ui-ios27-h4 pass, 3 tests: STSPlayUITests 2, STSReplayUITests 1, 0 failures, 326.9 s)
  `Apps/VisualCore/Tests/UI/StarlightSurveyors/STSPlayUITests.swift` and
  `Apps/VisualCore/Tests/UI/StarlightSurveyors/STSReplayUITests.swift` (agent C: spec Clarifications Q2 and research
  R2, R8; namespace `STS` with level 1 pinned (budget 9, certified length 3, trace length 5, turnable x and z, one
  checkpoint, the values x "235°" → "240°", z "280°" → "275°", zoom "2.5×, setting 2 of 2" → "2×, setting 1 of 2");
  launch `-vcResetData -vcSkipWelcome -vcCandidates -openExperience r02-g25.starlight-surveyors`; dismiss the
  tutorial; Turn X + (`turn-x-plus`) counted only when `gimbal-x` reads "240°" and `actions` moves 9 → 8, Turn Z −
  (`turn-z-minus`) "275°" and 8 → 7, Zoom − (`zoom-minus`) "2×, setting 1 of 2" and 7 → 6, each press retried at most
  3 times while neither value moved and never pressed again once one moved; no Turn Y or Zoom + press; `lock` value
  ends "would pass"; Lock, then `unlock` reads "1 of 1 checkpoints locked"; Commit; `status` "Won", `stars` "Best: 3
  of 3 stars", level 2 open (`next-level`, the level picker); `testProgressSurvivesARelaunch`: background before
  terminate, relaunch without reset, the stars and level 2 kept; `STSReplayUITests`: Replay, Step at most 5 times to
  "Step 5 of 5" and won, Stop back to the campaign; Buttons only, never a segmented picker; failures name the control
  and the expected text); the lead copies the drafts in, runs `xcodegen generate --spec project.yml` and greps the
  project for `STSPlayUITests`; `--name app-ui -- python3 scripts/release_check.py --only app-build-for-testing-ios27
  app-ui-ios27-h4`

## Phase 4: Story 2 — the app's logic accepts the game (P1)

- [X] T-R02G2509-006 [P] [US2] Edit `Apps/VisualCore/Tests/Unit/AppModelTests.swift` (agent B, research R4, R7: — Verified 2026-11-30: Verified 2026-11-30: run-check R02-G25-09/app-unit exit=0 (179 tests, 0 failures; 175 before plus the four Starlight Surveyors cases: examples restored, candidate not available without -vcCandidates, level 1 won by the certified plan, STS pins equal the Core)
  `testTheStarlightSurveyorsRegistrationRestoresItsStoredExamples` (both examples restore through the app's migration
  check to their pinned digests); `testStarlightSurveyorsIsACandidateAndNotAvailableWithoutTheCandidatesArgument`
  (no tile, not openable; `ExperienceRegistry.candidates` holds the id, `all` does not);
  `testStarlightSurveyorsOpensAsACandidateAndLevelOneIsWonByItsCertifiedPlan` (with
  `DebugLaunch.candidatesArgument`, `ExperienceEngine<StarlightSurveyorsExperienceCore>` seed 0, `gimbal.turn [0, 1]`,
  `gimbal.turn [2, −1]`, `zoom.step [−1]`, `checkpoint.lock`, `alignment.commit`: won, 3 spent, 3 stars, a verified
  five-action trace, `canReplay(level: 1)`, level 2 open); `testStarlightSurveyorsLevelOnePinsInSTSEqualTheCore`
  (`STS`'s pins equal the Core's)); `--name app-unit -- python3 scripts/release_check.py --only
  app-build-for-testing-ios27 app-unit-ios27`

## Phase 5: Story 3 — builds and solvability (P2)

- [X] T-R02G2509-007 [US3] Release build and symbols (`StarlightSurveyorsGolden`, `acceptanceScenarios` forbidden, — Verified 2026-11-30: Verified 2026-11-30: run-check R02-G25-09/release exit=0 (app-release-build pass, app-release-symbols pass); run-check R02-G25-09/regression exit=0 (host PASS, simulator PASS: 100 of 100 levels)
  both already in `RELEASE_FORBIDDEN`): `--name release -- python3 scripts/release_check.py --only app-release-build
  app-release-symbols`; `--name regression -- python3 scripts/starlight_surveyors_regression.py` (100 of 100 levels,
  SC-R02G2509-004)

## Phase 6: Regression, documentation and close

- [X] T-R02G2509-008 Docs: `docs/architecture/starlight-surveyors.md` (in-app integration, the stored examples, the — Verified 2026-11-30: Verified 2026-11-30: docs updated (architecture in-app integration, package README, automatedtesting.md); run-checks round02-host-1, -2, -3c, -3e, -3f exit=0
  identifiers, chunk `h4`), `Packages/ExperiencesRound02/README.md`, `docs/automatedtesting.md` (the `STS` tests, chunk
  `h4`, the identifier test); `--name round02-host-1`, `-2`, `-3c`, `-3e`, `-3f` (the chunks of T-R02G2509-001)
- [X] T-R02G2509-009 No Stage One breakage: `--name rendering-27`, `--name rendering-26`, `--name experiences`, — Verified 2026-11-30: Verified 2026-11-30: run-checks R02-G25-09/rendering-27, rendering-26, experiences, host-full all exit=0
  `--name host-full` (app-unit and app-ui are this gate's own runs)
- [X] T-R02G2509-010 Reference regression chunk 1 (`--name reference-1`) — Verified 2026-11-30: Verified 2026-11-30: run-check R02-G25-09/reference-1 exit=0
- [X] T-R02G2509-011 Reference regression chunk 2 (`--name reference-2`) — Verified 2026-11-30: Verified 2026-11-30: run-check R02-G25-09/reference-2 exit=0
- [X] T-R02G2509-012 Script tests, run alone as `python3 scripts/test_scripts.py` (`--name script-tests`; no run-check — Verified 2026-11-30: Verified 2026-11-30: run-check R02-G25-09/script-tests exit=0 (875 tests, run alone; test_starlight_surveyors_ui_chunk included)
  or tick meanwhile)
- [ ] T-R02G2509-013 {device} After ImplementationLock-100: the same journeys on D1, then D2 and D3 (D3 stays on
  iPadOS 26.5) (SC-R02G2509-007; feature 550 prepares them). Not run before the lock.
- [X] T-R02G2509-014 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then seal and record; — Verified 2026-11-30: Verified 2026-11-30: /speckit-converge 2026-11-30: converged, nothing appended (T-013 device task open until ImplementationLock-100); README row, gate list and count 248 → 249 updated; seal and record follow; the record push's CI run is checked with gh run list
  README row (simulator integration and full app lock) and gate list updated, round-two game-feature count 248 → 249;
  after the record push, check its CI run with `gh run list`

## Dependencies and parallel work

R02-G25-08 recorded → 001 → 002 (lead) → 003 (lead) → 004 (lead) → {005 (agent C; xcodegen by the lead), 006
(agent B)} → 007 → 008 … 012, 014; 013 stays open until device testing. One writer per file: C owns `STSSupport.swift`,
`STSPlayUITests.swift` and `STSReplayUITests.swift`; B owns `AppModelTests.swift`; the examples source and its test,
`StarlightSurveyorsControls.swift`, the identifier test, `ExperienceRegistry.swift`, `scripts/release_check.py`,
`scripts/test_scripts.py`, the regenerated project, docs and README stay with the lead. Agents draft in isolated
copies, do not build in the repository, commit or push, and run no `swift test` while a baseline or a chain of the lead
runs. Parallel: 005 and 006 ([P], separate files, after 002 … 004). No `{owner}` task. Not needed: `catalog-search`,
`packages` (no registration summary or catalog change), CI edits (`StarlightSurveyors` is already in round-two host
half b's filter).

Implementation strategy: MVP Stories 1 and 2 (examples and registration, identifiers, the interface journeys and the
app unit tests), then Story 3 (release build, symbols, all-level regression), then regression and close.

Coverage: FR-R02G2509-001 → 003; FR-R02G2509-002 → 004, 005; FR-R02G2509-003 → 002, 006; FR-R02G2509-004 → 005,
006, 007; FR-R02G2509-005 → 007; FR-R02G2509-006 → 006; FR-R02G2509-007 → 004, 005, 006, 008 … 012; FR-R02G2509-008
→ 005, 006; FR-R02G2509-009 → 004, 005, 007; SC-R02G2509-001 → 005; SC-R02G2509-002 → 002, 006; SC-R02G2509-003 →
005, 006, 007 (debug through build-for-testing, release through app-release-build); SC-R02G2509-004 → 007;
SC-R02G2509-005 → 008 … 012; SC-R02G2509-006 → 003; SC-R02G2509-007 → 013.
