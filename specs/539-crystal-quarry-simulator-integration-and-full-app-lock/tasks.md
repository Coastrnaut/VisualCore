# Tasks: R02-G24-09 — Crystal Quarry: simulator integration and full app lock

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/api.md](contracts/api.md), [quickstart.md](quickstart.md). Gate R02-G24-09 (migration ledger). Evidence:
`python3 scripts/migration_ledger.py run-check --gate R02-G24-09 --name <check> -- <command>` (never a scratchpad path;
recorded only after every agent has reported). Commit after every task with its check record (no trailers). Seed 3_539;
tests stay short (< 10 s each; interface tests < 90 s plus setup, SC-R02G2409-001). No {owner} tasks; no GLSL or CPU
reference change. Prerequisites: R02-G24-04 … R02-G24-08 recorded.

## Phase 1: Setup

- [X] T-R02G2409-001 Baselines on the committed tree after R02-G24-08 is recorded: `--name baseline-host`, `--name — Verified 2026-11-29: run-checks R02-G24-09/baseline-host, baseline-timing, baseline-round02-1, -2, -3c, -3e, -3f all exit=0 after R02-G24-08's record; rendering baseline is R02-G24-08's rendering runs (exit 0)
  baseline-timing`, `--name baseline-round02-1`, `-2`, `-3c`, `-3e`, `-3f` (the five round-two filters, chunk 1
  `VoxelOrigami|MyceliumArchitect|ErosionPainter|CrystalQuarry`); the rendering baseline is R02-G24-08's rendering
  runs (exit 0)

## Phase 2: Foundational

- [X] T-R02G2409-002 Create `Packages/ExperiencesRound02/CrystalQuarry/Core/CrystalQuarrySchemaExamples.swift` — Verified 2026-11-29: run-check R02-G24-09/host exit=0: CrystalQuarry filter 315 tests incl. CrystalQuarrySchemaExampleTests 8 (schema 1 and 2 restore through 1→2→3 to level 1 with the rotate and progress kept; digests pinned; other versions nil); ExperienceRegistry examples registered (app build in T-005)
  (contracts/api.md; schema 1 "`{level: 1, records}` of a play of level 1 with one accepted rotate, the selection
  moved to rising plane 3 (planning, not committed, not won)"; schema 2 "campaign mode, the tutorial done, progress
  (frontier 2, level 1 solved with 3 actions spent and 2 stars, one above the certified count of 2), the records of a
  fresh play", "the result is kept, unverified, without a trace"; the envelope of `ErosionPainterSchemaExamples`, seed
  3_539) with `Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarrySchemaExampleTests.swift` (both
  restore through the migrations to schema 3 with level 1, the rotate and progress kept; the expected digests match;
  versions other than 1 and 2 give nil); edit `Apps/VisualCore/App/ExperienceRegistry.swift` (`examples:` with both;
  the comment "Snapshot schema 1, so no earlier example is stored yet" corrected); lead; `--name host -- swift test
  --package-path Packages/ExperiencesRound02 --filter CrystalQuarry`

## Phase 3: Story 1 — the game works inside the real app (P1) 🎯

- [X] T-R02G2409-003 [US1] Create — Verified 2026-11-29: run-check R02-G24-09/sim-27 exit=0: CrystalQuarryExperienceTests on sim-27.2 incl. CrystalQuarryIdentifierTests 5 (51 names each once, the panel source gives each once through port.identifier, failure twice on exclusive branches, the port prefixes every name experience.r02-g24.crystal-quarry.)
  `Packages/ExperiencesRound02/CrystalQuarry/ExperienceTests/CrystalQuarryIdentifierTests.swift`: the 51 names of
  `CrystalQuarryControls.identifierNames` (47 of features 533 … 536 plus `replay`, `replay-step`, `replay-stop`,
  `replay-position`) are listed once each, carry the prefix `experience.r02-g24.crystal-quarry.` through the port, and
  the panel source (`Packages/ExperiencesRound02/CrystalQuarry/Experience/CrystalQuarryControls.swift`) uses each once
  as `port.identifier("<name>")`, and `failure` exactly twice (the failure line and the explanation, never shown
  together); no panel text is exempt (spec Clarifications Q1); lead; `--name sim-27 -- python3
  scripts/xcodebuild_package.py --package Packages/ExperiencesRound02 --scheme ExperiencesRound02-Package
  --destination sim-27.2 --action test --only-testing CrystalQuarryExperienceTests`
- [X] T-R02G2409-004 [US1] Create `Apps/VisualCore/Tests/UI/CrystalQuarry/CQSupport.swift`, `CQPlayUITests.swift`, — Verified 2026-11-29: run-check R02-G24-09/app-ui exit=0: chunk g4 on iOS 27.2 (CQPlayUITests 2: level 1 won with 3 of 3 stars, progress kept over a relaunch; CQReplayUITests 1: replay to a won end, Stop returns to campaign; 3 tests 324 s, as Erosion Painter's 313 s); xcodegen generate, CQPlayUITests in the project; UI_CHUNKS g4 serial; test_crystal_quarry_ui_chunk passes
  `CQReplayUITests.swift` (agent C: spec Clarifications Q2; level 1's certified plan (`split (2, 0)`, `lift (2, 0)`,
  then the commit), the rock 5 × 4, the budget 9 and the certified count 2 pinned in `CQ`; dismiss the tutorial; the
  `plane` value starts "plane 1 of 3" (no Plane or Rotate press); Column + pressed until the `column` value starts
  "column 3 of 5" while `row` stays "row 1 of 4", each press retried at most 3 times until the value moves; Split
  counted only when the actions-left count of the `actions` text moves from 9 to 8, Lift only when it moves from 8 to
  7; then Commit; read `status` "Won" and `stars` "Best: 3 of 3 stars"; level 2 open; background before terminate on
  relaunch, the stars and level 2 kept; the replay steps (at most 5) to a won end and Stop returns to campaign); edit
  `scripts/release_check.py` (`UI_CHUNKS["g4"] = ["CQPlayUITests", "CQReplayUITests"]`, `"g4"` in `SERIAL_CHUNKS`)
  and `scripts/test_scripts.py` (`test_crystal_quarry_ui_chunk`: the key `g4` unique among the keys, its classes in no
  other chunk, no `--parallel`; any new test class above the `if __name__ == "__main__":` block) (lead);
  `xcodegen generate --spec project.yml` and a grep of the project for `CQPlayUITests`; `--name app-ui -- python3
  scripts/release_check.py --only app-build-for-testing-ios27 app-ui-ios27-g4`

## Phase 4: Story 2 — the app's logic accepts the game (P1)

- [X] T-R02G2409-005 [US2] Edit `Apps/VisualCore/Tests/Unit/AppModelTests.swift` (agent B: both examples restore — Verified 2026-11-29: run-check R02-G24-09/app-unit exit=0: 175 tests (171 before; 4 Crystal Quarry tests: stored examples restore, candidate not available without -vcCandidates, opens as a candidate and level 1 is won by its certified plan, CQ pins equal the Core)
  through the app's migration check; the candidate opens through the registry and engine and plays level 1 to a win;
  without `-vcCandidates` it is not available and not openable, `candidates` holds it and `all` does not; `CQ`'s pinned
  level 1 certified plan, rock size, budget and certified count equal the Core's); `--name app-unit -- python3
  scripts/release_check.py --only app-build-for-testing-ios27 app-unit-ios27`

## Phase 5: Story 3 — builds and solvability (P2)

- [X] T-R02G2409-006 [US3] Release build and symbols (`CrystalQuarryGolden`, `acceptanceScenarios` forbidden): — Verified 2026-11-29: run-checks R02-G24-09/release exit=0 (app-release-build, app-release-symbols: CrystalQuarryGolden and acceptanceScenarios absent) and regression exit=0 (host and simulator PASS, 100 of 100 levels)
  `--name release -- python3 scripts/release_check.py --only app-release-build app-release-symbols`; `--name
  regression -- python3 scripts/crystal_quarry_regression.py` (100 of 100 levels, SC-R02G2409-004)

## Phase 6: Regression, documentation and close

- [X] T-R02G2409-007 Docs: `docs/architecture/crystal-quarry.md` (in-app integration), — Verified 2026-11-29: docs updated (architecture in-app integration, package README, automatedtesting.md); run-checks round02-host-1, -2, -3c, -3e, -3f exit=0; script-tests exit=0 (run alone)
  `Packages/ExperiencesRound02/README.md`, `docs/automatedtesting.md`; `--name round02-host-1`, `-2`, `-3c`, `-3e`,
  `-3f`; `--name script-tests` (alone)
- [X] T-R02G2409-008 No Stage One breakage: `--name rendering-27`, `--name rendering-26`, `--name experiences`, `--name — Verified 2026-11-29: run-checks R02-G24-09/rendering-27, rendering-26, experiences, host-full all exit=0 (app-unit and app-ui are this gate's own runs)
  host-full` (app-unit and app-ui are this gate's own runs)
- [X] T-R02G2409-009 Reference regression chunk 1 (`--name reference-1`) — Verified 2026-11-29: run-check R02-G24-09/reference-1 exit=0
- [X] T-R02G2409-010 Reference regression chunk 2 (`--name reference-2`) — Verified 2026-11-29: run-check R02-G24-09/reference-2 exit=0
- [ ] T-R02G2409-011 {device} After ImplementationLock-100: the same journeys on D1/D2/D3 (SC-R02G2409-006; feature 540
  prepares them)
- [X] T-R02G2409-012 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then seal and record; — Verified 2026-11-29: /speckit-converge 2026-11-29: converged, nothing appended (T-011 device task open until ImplementationLock-100); README row and gate list updated; seal and record follow; the record push's CI run is checked with gh run list
  README row and gate list updated; after the record push, check its CI run with `gh run list`

## Dependencies and parallel work

001 → 002 (lead) → 003 (lead) → {004 (agent C; chunk `g4` and xcodegen by the lead), 005 (agent B), 006} → 007 …
010, 012. 011 stays open until device testing. Shared files (examples source, registry, project.yml, release check,
script tests, docs) stay with the lead. Agents draft in isolated copies (new files and AppModelTests only). MVP:
Stories 1 and 2. Requirement coverage: FR-R02G2409-001 → 003; FR-R02G2409-002 → 004; FR-R02G2409-003 → 002, 005;
FR-R02G2409-004 → 006; FR-R02G2409-005 → 006; FR-R02G2409-006 → 005; FR-R02G2409-007 → 004, 005, 007 … 010.
Success criteria: SC-R02G2409-001 → 004; SC-R02G2409-002 → 002, 005; SC-R02G2409-003 → 004, 005, 006 (debug through
build-for-testing, release through app-release-build); SC-R02G2409-004 → 006; SC-R02G2409-005 → 007 … 010;
SC-R02G2409-006 → 011.
