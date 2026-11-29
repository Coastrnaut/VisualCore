# Tasks: R02-G23-09 — Erosion Painter: simulator integration and full app lock

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/api.md](contracts/api.md), [quickstart.md](quickstart.md). Gate R02-G23-09 (migration ledger). Evidence:
`python3 scripts/migration_ledger.py run-check --gate R02-G23-09 --name <check> -- <command>` (never a scratchpad path;
recorded only after every agent has reported). Commit after every task with its check record (no trailers). Seed 2_529;
tests stay short (< 10 s each; interface tests < 90 s plus setup, SC-R02G2309-001). No {owner} tasks; no GLSL or CPU
reference change. Prerequisites: R02-G23-04 … R02-G23-08 recorded.

## Phase 1: Setup

- [X] T-R02G2309-001 Baselines on the committed tree after R02-G23-08 is recorded: `--name baseline-host`, `--name — Verified 2026-11-29: run-checks R02-G23-09/baseline-host, baseline-timing, baseline-round02-1, -2, -3c, -3e, -3f all exit=0 on the committed tree after R02-G23-08's record; rendering baseline = R02-G23-08's rendering-27/26 exit=0
  baseline-timing`, `--name baseline-round02-1`, `-2`, `-3c`, `-3e`, `-3f` (the five round-two filters, chunk 1 with
  `ErosionPainter`); the rendering baseline is R02-G23-08's rendering runs (exit 0)

## Phase 2: Foundational

- [X] T-R02G2309-002 Create `Packages/ExperiencesRound02/ErosionPainter/Core/ErosionPainterSchemaExamples.swift` — Verified 2026-11-29: run-check R02-G23-09/host exit=0 (8 schema-example tests: both restore to schema 3, digests pinned, registry check no problems, other versions nil) and host-2 exit=0 (327 tests in 27 suites); registry stores both examples, comment corrected
  (contracts/api.md; schema 1 "`{level: 1, records}` of a play of level 1 with the editable cell at column 4, row 1
  raised, accepted (playing, not won)"; schema 2 "campaign mode, the tutorial done, progress (frontier 2, level 1
  solved with 2 actions spent and 2 stars, one above the certified count of 1), the records of a fresh play", "the
  result is kept, unverified, without a trace"; the envelope of `MyceliumArchitectSchemaExamples`, seed 2_529) with
  `Packages/ExperiencesRound02/ErosionPainter/CoreTests/ErosionPainterSchemaExampleTests.swift` (both restore
  through the migrations to schema 3 with level 1, the raise and progress kept; the expected digests match; versions
  other than 1 and 2 give nil); edit `Apps/VisualCore/App/ExperienceRegistry.swift` (`examples:` with both; the schema
  comment corrected); lead; `--name host -- swift test --package-path Packages/ExperiencesRound02 --filter
  ErosionPainterSchemaExampleTests`

## Phase 3: Story 1 — the game works inside the real app (P1) 🎯

- [X] T-R02G2309-003 [US1] Create — Verified 2026-11-29: run-check R02-G23-09/sim-27 exit=0 (82 tests in 11 suites on iOS 27.2; 5 identifier tests: 55 names as built, failure on two exclusive branches, tool buttons' names, port prefix, unique)
  `Packages/ExperiencesRound02/ErosionPainter/ExperienceTests/ErosionPainterIdentifierTests.swift`: the 55 names of
  `ErosionPainterControls.identifierNames` are listed once each, carry the prefix `experience.r02-g23.erosion-painter.`
  through the port, and the panel source (`Experience/ErosionPainterControls.swift`) uses each once as
  `port.identifier("<name>")` or, for the four `tool-` names, as `name: "<name>"` of a tool button, and `failure`
  exactly twice (the failure line and the explanation, never shown together); no panel text is exempt (spec
  Clarifications Q1); lead; `--name sim-27 -- python3 scripts/xcodebuild_package.py --package
  Packages/ExperiencesRound02 --scheme ExperiencesRound02-Package --destination sim-27.2 --action test --only-testing
  ErosionPainterExperienceTests`
- [X] T-R02G2309-004 [US1] Create `Apps/VisualCore/Tests/UI/ErosionPainter/EROSupport.swift`, `EROPlayUITests.swift`, — Verified 2026-11-29: run-check R02-G23-09/app-ui exit=0 (chunk f4, 3 tests on the iOS 27.2 phone: play 83 s, relaunch 142 s, replay 82 s); xcodegen regenerated, EROPlayUITests in the project; chunk key f4 script test passes
  `EROReplayUITests.swift` (agent C: spec Clarifications Q2; level 1's certified plan (`cell.spillway [2, 1]`, then the
  run), the board 6 × 6 and the budget 9 pinned in `ERO`; dismiss the tutorial; Column + pressed until the `column`
  value starts "column 3 of 6" and Row + until the `row` value starts "row 2 of 6", each press retried until the value
  moves; Spillway counted only when the actions-left count of the `actions` text moves from 9 to 8; then Run; read
  `status` "Won" and "Best: 3 of 3 stars"; level 2 open; background before terminate on relaunch; the replay steps to a
  won end and Stop returns to campaign); edit `scripts/release_check.py` (`UI_CHUNKS["f4"]`, `"f4"` in `SERIAL_CHUNKS`)
  and `scripts/test_scripts.py` (the key `f4` checked unique among the keys; any new test class above the `if __name__
  == "__main__":` block); `xcodegen generate --spec project.yml` and a grep of the project for `EROPlayUITests`; `--name
  app-ui -- python3 scripts/release_check.py --only app-build-for-testing-ios27 app-ui-ios27-f4`

## Phase 4: Story 2 — the app's logic accepts the game (P1)

- [X] T-R02G2309-005 [US2] Edit `Apps/VisualCore/Tests/Unit/AppModelTests.swift` (agent B: both examples restore through — Verified 2026-11-29: run-check R02-G23-09/app-unit exit=0; the four new Erosion Painter app tests passed (examples restore, candidate not available, opens and wins level 1, ERO pins equal the Core)
  the app's migration check; the candidate opens through the registry and engine and plays level 1 to a win; without
  `-vcCandidates` it is not available and not openable, `candidates` holds it and `all` does not; `ERO`'s pinned level 1
  certified plan, board size and budget equal the Core's); `--name app-unit -- python3 scripts/release_check.py --only
  app-build-for-testing-ios27 app-unit-ios27`

## Phase 5: Story 3 — builds and solvability (P2)

- [X] T-R02G2309-006 [US3] Release build and symbols (`ErosionPainterGolden`, `acceptanceScenarios` forbidden): — Verified 2026-11-29: run-check R02-G23-09/release exit=0 (app-release-build, app-release-symbols: ErosionPainterGolden and acceptanceScenarios absent) and regression exit=0 (host and simulator PASS, 100 of 100 levels)
  `--name release -- python3 scripts/release_check.py --only app-release-build app-release-symbols`; `--name regression
  -- python3 scripts/erosion_painter_regression.py` (100 of 100 levels, SC-R02G2309-004)

## Phase 6: Regression, documentation and close

- [X] T-R02G2309-007 Docs: `docs/architecture/erosion-painter.md` (in-app integration), — Verified 2026-11-29: docs updated (architecture in-app integration, package README, automatedtesting.md); run-checks round02-host-1, -2, -3c, -3e, -3f exit=0; script-tests exit=0 (845 tests, run alone)
  `Packages/ExperiencesRound02/README.md`, `docs/automatedtesting.md`; `--name round02-host-1`, `-2`, `-3c`, `-3e`,
  `-3f`; `--name script-tests` (alone)
- [X] T-R02G2309-008 No Stage One breakage: `--name rendering-27`, `--name rendering-26`, `--name experiences`, `--name — Verified 2026-11-29: run-checks R02-G23-09/rendering-27, rendering-26, experiences, host-full all exit=0 (app-unit and app-ui are this gate's own runs, exit=0)
  host-full` (app-unit and app-ui are this gate's own runs)
- [X] T-R02G2309-009 Reference regression chunk 1 (`--name reference-1`) — Verified 2026-11-29: run-check R02-G23-09/reference-1 exit=0
- [X] T-R02G2309-010 Reference regression chunk 2 (`--name reference-2`) — Verified 2026-11-29: run-check R02-G23-09/reference-2 exit=0 (4 of 4)
- [ ] T-R02G2309-011 {device} After ImplementationLock-100: the same journeys on D1/D2/D3 (SC-R02G2309-006; feature 530
  prepares them)
- [X] T-R02G2309-012 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then seal and record; — Verified 2026-11-29: /speckit-converge 2026-11-29: converged, nothing appended (T-011 device task open until ImplementationLock-100); README row and gate list updated; seal and record follow; the record push's CI run is checked with gh run list
  README row and gate list updated; after the record push, check its CI run with `gh run list`

## Dependencies and parallel work

001 → 002 (lead) → 003 (lead) → {004 (agent C), 005 (agent B), 006} → 007 … 010, 012. 011 stays open until device
testing. Shared files (examples source, registry, project.yml, release check, script tests, docs) stay with the lead.
Agents draft in isolated copies (new files and AppModelTests only). MVP: Stories 1 and 2. Requirement coverage:
FR-001 → 003; FR-002 → 004; FR-003 → 002, 005; FR-004 → 006; FR-005 → 006; FR-006 → 005; FR-007 → 004, 005, 007 … 010.
