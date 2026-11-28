# Tasks: R02-G22-09 — Mycelium Architect: simulator integration and full app lock

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/api.md](contracts/api.md), [quickstart.md](quickstart.md). Gate R02-G22-09 (migration ledger). Evidence:
`python3 scripts/migration_ledger.py run-check --gate R02-G22-09 --name <check> -- <command>` (never a scratchpad path;
recorded only after every agent has reported). Commit after every task with its check record (no trailers). Seed 2_519;
tests stay short (< 10 s each; interface tests < 90 s plus setup, SC-R02G2209-001). No {owner} tasks; no GLSL or CPU
reference change. Prerequisites: R02-G22-04 … R02-G22-08 recorded.

## Phase 1: Setup

- [X] T-R02G2209-001 Baselines on the committed tree after R02-G22-08 is recorded: `--name baseline-host`, `--name — Verified 2026-11-28: 2026-11-28: baseline-host, baseline-timing, baseline-round02-1/2/3c/3e/3f exit=0 (.autonomy/migration/checks/R02-G22-09.baseline-*.json)
  baseline-timing`, `--name baseline-round02-1`, `-2`, `-3c`, `-3e`, `-3f` (the five round-two filters, chunk 1 with
  `MyceliumArchitect`); the rendering baseline is R02-G22-08's rendering runs (exit 0)

## Phase 2: Foundational

- [X] T-R02G2209-002 Create `Packages/ExperiencesRound02/MyceliumArchitect/Core/MyceliumArchitectSchemaExamples.swift` — Verified 2026-11-28: 2026-11-28: host-2 exit=0 (swift test --filter MyceliumArchitectSchemaExampleTests: 8 tests; schema 1 and 2 examples restore to schema 3, digests pinned); registry examples registered (host after the line wrap of host)
  (contracts/api.md; schema 1 "`{level: 1, records}` of a play of level 1 with a nutrient placed on the site at column
  6, row 1, accepted (playing, not won)"; schema 2 "campaign mode, the tutorial done, progress (frontier 2, level 1
  solved with 2 actions spent and 2 stars, one above the certified count of 1), the records of a fresh play", "the
  result is kept, unverified, without a trace"; the envelope of `BinaryGardensSchemaExamples`, seed 2_519) with
  `Packages/ExperiencesRound02/MyceliumArchitect/CoreTests/MyceliumArchitectSchemaExampleTests.swift` (both restore
  through the migrations to schema 3 with level 1, the nutrient and progress kept; the expected digests match; versions
  other than 1 and 2 give nil); edit `Apps/VisualCore/App/ExperienceRegistry.swift` (`examples:` with both; the schema
  comment corrected); lead; `--name host -- swift test --package-path Packages/ExperiencesRound02 --filter
  MyceliumArchitectSchemaExampleTests`

## Phase 3: Story 1 — the game works inside the real app (P1) 🎯

- [X] T-R02G2209-003 [US1] Create — Verified 2026-11-28: 2026-11-28: sim-27 exit=0 (sim-27.2, MyceliumArchitectExperienceTests: 81 tests in 11 suites; identifierNames of 56 unique names, the failure explanation given its own name explanation, each used once in the panel)
  `Packages/ExperiencesRound02/MyceliumArchitect/ExperienceTests/MyceliumArchitectIdentifierTests.swift`: the 55 names
  of `MyceliumArchitectControls.identifierNames` are listed once each, carry the prefix
  `experience.r02-g22.mycelium-architect.` through the port, and the panel source
  (`Experience/MyceliumArchitectControls.swift`) uses each exactly once as `port.identifier("<name>")`; the level line
  carries none (spec Clarifications Q1); lead; `--name sim-27 -- python3 scripts/xcodebuild_package.py --package
  Packages/ExperiencesRound02 --scheme ExperiencesRound02-Package --destination sim-27.2 --action test --only-testing
  MyceliumArchitectExperienceTests`
- [X] T-R02G2209-004 [US1] Create `Apps/VisualCore/Tests/UI/MyceliumArchitect/MYCSupport.swift`, `MYCPlayUITests.swift`, — Verified 2026-11-28: 2026-11-28: app-ui exit=0 (app-build-for-testing-ios27 pass; app-ui-ios27-e4: MYCPlayUITests 2 and MYCReplayUITests 1 pass, 3 tests in 311 s); namespace MYC because MA is Microscopic Aurora's; chunk e4 serial with its script test; xcodegen generated
  `MYCReplayUITests.swift` (agent C: spec Clarifications Q2; level 1's certified plan (`root.seed [2]`, east, "direction
  east, 3 of 8", then the run) and the budget 9 pinned in `MYC`; dismiss the tutorial; Direction + pressed until the
  `direction` value reads east, each press retried until the value moves; Seed counted only when the actions-left count
  of the `actions` text moves from 9 to 8; then Run; read the canvas win text "Every terminal was reached and opened."
  and "Best: 3 of 3 stars"; level 2 open; background before terminate on relaunch; the replay steps to a won end and Stop
  returns to campaign); edit `scripts/release_check.py` (`UI_CHUNKS["e4"]`, `"e4"` in `SERIAL_CHUNKS`) and
  `scripts/test_scripts.py` (the key `e4` checked unique among the keys; any new test class above the
  `if __name__ == "__main__":` block); `xcodegen generate --spec project.yml` and a grep of the project for
  `MYCPlayUITests`; `--name app-ui -- python3 scripts/release_check.py --only app-build-for-testing-ios27
  app-ui-ios27-e4`

## Phase 4: Story 2 — the app's logic accepts the game (P1)

- [X] T-R02G2209-005 [US2] Edit `Apps/VisualCore/Tests/Unit/AppModelTests.swift` (agent B: both examples restore through — Verified 2026-11-28: 2026-11-28: app-unit exit=0 (build-for-testing pass, app-unit-ios27 pass: 167 tests, up from 163; four Mycelium Architect app tests: stored examples restore, a candidate not available without -vcCandidates, opens and wins level 1, MYC pins equal the Core)
  the app's migration check; the candidate opens through the registry and engine and plays level 1 to a win; without
  `-vcCandidates` it is not available and not openable, `candidates` holds it and `all` does not; `MYC`'s pinned level 1
  certified plan and budget equal the Core's); `--name app-unit -- python3 scripts/release_check.py --only
  app-build-for-testing-ios27 app-unit-ios27`

## Phase 5: Story 3 — builds and solvability (P2)

- [X] T-R02G2209-006 [US3] Release build and symbols (`MyceliumArchitectGolden`, `acceptanceScenarios` forbidden): — Verified 2026-11-28: 2026-11-28: release exit=0 (app-release-build and app-release-symbols pass; MyceliumArchitectGolden and acceptanceScenarios forbidden); regression exit=0 (mycelium_architect_regression.py, 100 of 100 levels)
  `--name release -- python3 scripts/release_check.py --only app-release-build app-release-symbols`; `--name regression
  -- python3 scripts/mycelium_architect_regression.py` (100 of 100 levels, SC-R02G2209-004)

## Phase 6: Regression, documentation and close

- [X] T-R02G2209-007 Docs: `docs/architecture/mycelium-architect.md` (in-app integration), — Verified 2026-11-28: 2026-11-28: docs (architecture in-app integration, package README, automatedtesting); validate_docs PASS; round02-host-1/2/3c/3e/3f exit=0; script-tests exit=0, run alone
  `Packages/ExperiencesRound02/README.md`, `docs/automatedtesting.md`; `--name round02-host-1`, `-2`, `-3c`, `-3e`,
  `-3f`; `--name script-tests` (alone)
- [X] T-R02G2209-008 No Stage One breakage: `--name rendering-27`, `--name rendering-26`, `--name experiences`, `--name — Verified 2026-11-28: 2026-11-28: rendering-27, rendering-26, experiences, host-full exit=0; app-unit recorded at T-005
  host-full` (app-unit and app-ui are this gate's own runs)
- [X] T-R02G2209-009 Reference regression chunk 1 (`--name reference-1`) — Verified 2026-11-28: 2026-11-28: reference-1 exit=0
- [X] T-R02G2209-010 Reference regression chunk 2 (`--name reference-2`) — Verified 2026-11-28: 2026-11-28: reference-2 exit=0
- [ ] T-R02G2209-011 {device} After ImplementationLock-100: the same journeys on D1/D2/D3 (SC-R02G2209-006; feature 520
  prepares them)
- [X] T-R02G2209-012 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then seal and record; — Verified 2026-11-28: 2026-11-28: converge round 1 converged (nothing appended); README row and gate list updated
  README row and gate list updated; after the record push, check its CI run with `gh run list`

## Dependencies and parallel work

001 → 002 (lead) → 003 (lead) → {004 (agent C), 005 (agent B), 006} → 007 … 010, 012. 011 stays open until device
testing. Shared files (examples source, registry, project.yml, release check, script tests, docs) stay with the lead.
Agents draft in isolated copies (new files and AppModelTests only). MVP: Stories 1 and 2. Requirement coverage:
FR-001 → 003; FR-002 → 004; FR-003 → 002, 005; FR-004 → 006; FR-005 → 006; FR-006 → 005; FR-007 → 004, 005, 007 … 010.
