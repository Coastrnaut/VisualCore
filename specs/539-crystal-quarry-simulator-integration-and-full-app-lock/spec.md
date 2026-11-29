# Feature Specification: R02-G24-09 — Crystal Quarry: simulator integration and full app lock

**Feature Branch**: `539-crystal-quarry-simulator-integration-and-full-app-lock` (spec directory only; work on
`main`)

**Created**: 2026-11-29

**Status**: Clarified

**Ledger gate**: R02-G24-09 (migration ledger, game feature of experience R02-G24) · ID namespace FR-R02G2409-###,
SC-R02G2409-###, T-R02G2409-###

**Input**: User description: the archived R02-G24-09 `/speckit-specify` prompt (round2.md), verbatim in the invocation:
"Compile actual target, XCUITest, logic test, all-level solvability and release config" for Crystal Quarry, with
the canonical overrides of ADR-0009 and Auto-Creator.md sections 19 and 21.

Canonical overrides:
- **Feature directory and ids:** `specs/539-crystal-quarry-simulator-integration-and-full-app-lock`;
  FR-R02G2409-###, SC-R02G2409-###, T-R02G2409-###.
- **Packaging (ADR-0009):** "compile actual target" means the one app (`Apps/VisualCore`) with the experience
  `r02-g24.crystal-quarry` (free, a registered candidate since R02-G24-03) linked; no per-game target, bundle
  identifier, scheme or store listing (the source's `Apps/CrystalQuarry` and `Packages/GameModules/CrystalQuarryCore`
  are superseded by the experience module in `Packages/ExperiencesRound02/CrystalQuarry`). The experience stays a
  candidate until X-R02-G24; only that gate makes it available.
- **Content count:** the source's "content count 86" is a milestone figure of the archived plan; the 100 certified
  levels of feature 532 stand, and "all-level solvability" means all 100.
- **Superseded parts of the source prompt:** price, "no IAP", the Round 2 lock and the per-round device campaign.
  **Device-only items:** the same journeys on D1/D2/D3 after ImplementationLock-100. **Owner-only items:** none.
- **Prerequisites recorded first:** R02-G24-01 … R02-G24-05 (features 531 … 535, recorded pass on 2026-11-29),
  R02-G24-06 (feature 536, in implementation), R02-G24-07 (feature 537, specified) and R02-G24-08 (feature 538,
  specified). This feature's interface tests (the replay above all), schema examples and regression evidence depend on
  what those features build, so its implementation starts only after R02-G24-08 is recorded.
- **Model:** feature 529 (Erosion Painter's simulator integration and full app lock, as built at R02-G23-09), adapted
  to moving the panel's cell cursor (Column and Row buttons), choosing the cleavage plane (Plane buttons, Rotate),
  planning a split and a lift at the cursor and committing the plan.

## Clarifications

### Session 2026-11-29

Answered autonomously under the owner's standing delegation, safest well-supported option each time, following feature
529's answers where the games agree. Facts checked in committed code (read-only, 2026-11-29):

- **Model as built (feature 529, `git log --grep R02-G23-09`):** `Apps/VisualCore/Tests/UI/ErosionPainter` holds
  `EROSupport.swift`, `EROPlayUITests.swift` and `EROReplayUITests.swift`, run as the serial chunk `f4` of
  `release_check.py` (pinned by `test_erosion_painter_ui_chunk` in `scripts/test_scripts.py`); the schema-1 and
  schema-2 examples (`ErosionPainterSchemaExamples.swift`, `ErosionPainterSchemaExampleTests.swift`) are registered
  with `examples:` in `ExperienceRegistry.swift`; `ErosionPainterIdentifierTests.swift` pins the names; four
  `AppModelTests` cases restore the examples, check availability, win level 1 through the engine and compare the `ERO`
  pins with the Core; each launch carries `-vcResetData -vcSkipWelcome -vcCandidates -openExperience <id>`.
- **Crystal Quarry today:** the only entry of `ExperienceRegistry.candidates` (opening seed 0, scenario manifest under
  `DEBUG || VISUALCORE_AUTOMATION`, no `examples:`, its comment still saying "Snapshot schema 1"); the snapshot is at
  schema 2 since feature 535 (`CrystalQuarryExperienceCore.schemaVersion = 2`, step 1 → 2 `migratedToSchemaTwo`);
  feature 537 specifies schema 3 (steps 1 → 2 → 3, `migratedToSchemaThree`: empty traces, `verified` false).
  `CrystalQuarryControls.identifierNames` pins 47 names (features 533 … 536), among them `actions` ("Level n: a of b
  actions left"), `status` ("Ready", "Planning", "Won" or "Failed: …"), `stars` ("Best: s of 3 stars"), `column` and
  `row` (values "column c of W, …" and "row r of H, …"), `column-plus`, `row-plus`, `plane` ("plane i of P, <plane
  words>"), `plane-minus`, `plane-plus`, `rotate`, `split`, `lift`, `commit`, `dismiss-tutorial`, `level-picked`,
  `play-level`, `summary` and `sound`; feature 537 adds `replay`, `replay-step`, `replay-stop` and `replay-position`.
  Every name appears once as `port.identifier("<name>")` in the panel except `failure` (two exclusive branches). The
  presenter's cursor starts at column 1, row 1 (`column = 0`, `row = 0`); a play starts with the level's first plane
  selected (`selected = level.planes[0]`).
- **Level 1** (`docs/games/crystal-quarry/levels/001.witness.json`): a 5 × 4 rock, budget 9, tutorial flag set, planes
  vertical 2, rising 3 and falling 0; the certified actions are `split (2, 0)`, `lift (2, 0)`, `commit`, with no select
  or rotate, so the split uses the default plane ("plane 1 of 3, vertical plane 2"). One split and one lift spend two actions against a certified count of two, so `CrystalQuarryProgress.stars(actionsSpent: 2, certified: 2)` is 3.
- **Free names:** the UI chunk keys in use end with `e4` (Mycelium Architect) and `f4` (Erosion Painter); `g2` and `g3`
  belong to Generative Art Studio and `g4` appears nowhere in `release_check.py`; no UI test class or folder uses the
  prefix `CQ`. A new folder under `Apps/VisualCore/Tests/UI/` runs no tests until `xcodegen generate`; the interface
  tests press Buttons only, never a segmented picker.

- Q: How do the interface tests find controls and what do they read? → A: through the identifiers the panel carries
  (`experience.r02-g24.crystal-quarry.<name>`) as pinned in `CrystalQuarryControls.identifierNames`, with a test
  (`CrystalQuarryIdentifierTests`) that every name is unique and appears once in the panel source as
  `port.identifier("<name>")`, except `failure`, which appears on two branches never shown together; kept from features
  533 … 537, extended only if this feature adds a control. The tests read `status` for "Won", `stars` for the stars,
  `actions` to confirm each split and lift took effect, the `column` and `row` values before and after each cursor
  move, the `plane` value before Split, and the replay position's value for the replay. Every panel text and control
  carries an identifier; none is exempt. Impact: FR-R02G2409-001, 002.
- Q: Which interface tests exist and how are they grouped? → A: namespace `CQ` in
  `Apps/VisualCore/Tests/UI/CrystalQuarry/CQSupport.swift`; `CQPlayUITests` (fresh launch with `-vcResetData
  -vcSkipWelcome -vcCandidates -openExperience r02-g24.crystal-quarry`: dismiss the tutorial, play level 1's certified
  plan — check the `plane` value starts "plane 1 of 3" (no plane change), press Column + until the `column` value starts
  "column 3 of 5" while `row` stays "row 1 of 4" (each press retried until the value moves), press Split (counted only
  when the actions left move from 9 to 8), Lift (8 to 7), then Commit; read "Won" and "Best: 3 of 3 stars", the level
  picker shows level 2 open; relaunch without reset after sending the app to the background: the stars and level 2 are
  kept) and `CQReplayUITests` (after the win, Replay, Step until the replay ends won, Stop back to the campaign). They
  run as a new serial chunk `g4` of `release_check.py` (its key checked unique, pinned by
  `test_crystal_quarry_ui_chunk`), after `xcodegen generate`; each test stays under 90 s apart from the
  automation-session setup of each launch. Level 1's certified plan is pinned in `CQ` and checked against the Core by
  an app unit test. Impact: FR-R02G2409-002, 007; SC-R02G2409-001.
- Q: Which earlier-schema examples are stored and where do they come from? → A:
  `CrystalQuarryExperienceCore.schemaOneExample()` (the schema-1 `{level, records}` saved state of a play of level 1
  with one accepted action other than the certified split — a rotate, which the kernel accepts because level 1's set
  holds three directions, moving the selection to rising plane 3 — which leaves the play unwon and uncommitted) and
  `schemaTwoExample()` (schema 2 with progress, the campaign mode, the tutorial done and level 1 solved with 3 actions
  spent and 2 stars, one above the certified count of 2, no trace), both `MigrationExample`s built in the Core
  (`CrystalQuarrySchemaExamples.swift`, modelled on `ErosionPainterSchemaExamples`), registered with `examples:`; the
  app's migration check restores both into schema 3 with progress kept (a result without a trace keeps its stars
  unverified, as feature 537 reconciles). The registration's comment is corrected. Impact: FR-R02G2409-003;
  SC-R02G2409-002.
- Q: How is the release configuration proven? → A: as for feature 529, by the app's Release build (`release_check.py`
  `app-release-build`) and the Release symbol check (`app-release-symbols`), which must find no Crystal Quarry golden
  symbol (feature 538's golden type, listed in `RELEASE_FORBIDDEN` beside `ErosionPainterGolden`) and no scenario
  manifest symbol; the solver regression of all 100 levels (`scripts/crystal_quarry_regression.py`, feature 538) is the
  all-level solvability proof. Impact: FR-R02G2409-004, 005; SC-R02G2409-003, 004.
- Q: How is it shown that the experience stays a candidate? → A: an app unit test that without `-vcCandidates` the
  catalog does not list `r02-g24.crystal-quarry` and `ExperienceRegistry.all` does not contain it, while the candidate
  list does; the move to `all` happens only at X-R02-G24. Impact: FR-R02G2409-006.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - The game works inside the real app (Priority: P1) 🎯

A tester opens Crystal Quarry from the one app on the simulator, plays level 1 with the panel's cursor buttons, its
Split and Lift buttons and Commit to a win, sees the stars, opens the next level, replays the best solution and returns
after closing the app to find the progress kept.

**Why this priority**: the game only matters as part of the shipped app; this is the first end-to-end proof there.

**Independent Test**: interface tests launch the app with the candidate made available for testing, drive only the
visible, labelled controls and read the experience's texts.

**Acceptance Scenarios**:

1. **Given** a fresh app on the simulator, **When** the tester opens Crystal Quarry and plays level 1's certified
   solution (a split at the level's certified cell along the selected plane, the lift of the same cell, then the
   commit) with the panel's controls, **Then** the experience shows the level won ("Won"), the stars read "Best: 3 of
   3 stars", and level 2 is open in the level picker.
2. **Given** a won level, **When** the app is relaunched, **Then** the same progress, stars and open levels are shown.
3. **Given** a solved level, **When** the tester starts the replay and steps through it, **Then** the replay ends won
   and stopping it returns to the campaign.

### User Story 2 - The app's logic accepts the game (Priority: P1)

The app's own unit tests open the candidate through the app's registry, play it through the app's engine, restore saved
states of every earlier schema and confirm the candidate is not listed as available.

**Independent Test**: app unit tests with the registry, the engine and the stored migration examples.

### User Story 3 - Both build configurations compile and every level is solvable (Priority: P2)

The app compiles in its debug and release configurations for the simulator with Crystal Quarry linked, and the solver
regression proves all 100 levels solvable as certified.

**Independent Test**: a debug and a release simulator build of the app succeed; the regression of feature 538 passes.

### Edge Cases

- **Candidate visibility:** without the testing argument the game is not listed as available and cannot be opened from
  the catalog; with it, tests can open it.
- **Earlier saves:** stored saved states of every earlier schema (1 and 2) restore through the app and migrate to the
  current schema (3, as feature 537 specifies; the snapshot is at schema 2 today, since feature 535).
- **Release builds:** test-only code (scenarios, golden descriptions) is excluded from the release configuration, which
  must still compile.
- **Interface lookup:** every control the tests use has a stable identifier, so tests do not depend on wording; the
  cursor's cell and the selected plane are read from their controls' values before Split and Lift are pressed, and
  Commit is pressed only after both actions show in the actions count.
- **Relaunch:** the interface test sends the app to the background before terminating it, so the save point runs (the
  lesson of feature 309).
- **Tutorial:** level 1 opens with its tutorial; the test dismisses it before playing.
- **A lost tap:** a press whose effect does not show (the actions count or the chosen value does not move) is not
  counted, so a lost tap cannot skew the play; a second split or lift of the same cell would be refused or change the
  plan, and is never sent once the actions count has moved.
- **Commit spends nothing:** only split and lift spend an action, so the commit is confirmed by the status ("Won"),
  not by the actions count.
- **New test folder:** a new folder under `Apps/VisualCore/Tests/UI/` runs no tests until the project is regenerated
  (`xcodegen generate`); the release checks only regenerate a missing project.
- **Prerequisites:** R02-G24-04 … 08 are recorded before implementation; nothing here builds the progress, replay,
  schema or regression work of those features.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R02G2409-001**: The panel's controls MUST carry stable accessibility identifiers (experience prefix plus control
  name) in addition to their labels and values, and the list of names MUST be pinned and checked unique.
- **FR-R02G2409-002**: Interface tests in the one app MUST open Crystal Quarry with the candidate testing argument, win
  level 1 through the panel alone (buttons only, never a segmented picker), see the stars and the next level, relaunch
  with progress kept, and replay a solved level to its end.
- **FR-R02G2409-003**: The app registration MUST store a migration example of every earlier snapshot schema (1 and 2),
  and the app's unit tests MUST restore each and open the candidate through the registry and engine.
- **FR-R02G2409-004**: The app MUST compile in the debug and release configurations for the simulator with Crystal
  Quarry linked; test-only code MUST be excluded from release.
- **FR-R02G2409-005**: The all-level solvability regression (feature 538) MUST pass in this gate's evidence.
- **FR-R02G2409-006**: Crystal Quarry MUST stay a candidate: not listed as available, not openable from the catalog
  without the testing argument.
- **FR-R02G2409-007**: Existing tests MUST pass; the release checks that cover the app (interface test groups, app unit
  tests, app build) MUST include the new tests, under a group key not used before; the reference regression passes.

### Key Entities

- **Interface test group**: the Crystal Quarry interface tests, named in the release checks' groups.
- **Migration example**: a stored saved state of an earlier schema with its expected restore.
- **Build configuration**: debug and release builds of the one app for the simulator.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R02G2409-001**: The interface tests win level 1, keep progress over a relaunch and replay a solved level; each
  test finishes in under 90 seconds on the simulator, not counting the simulator's automation-session setup of each app
  launch (about 30 s per launch; a relaunch test launches twice), and within the app's 180-second per-test allowance.
- **SC-R02G2409-002**: The app unit tests restore both earlier-schema examples and open the candidate; the candidate is
  not listed as available.
- **SC-R02G2409-003**: Debug and release simulator builds of the app succeed.
- **SC-R02G2409-004**: The solver regression passes for 100 of 100 levels.
- **SC-R02G2409-005**: Existing tests pass; the reference regression passes 7 of 7.
- **SC-R02G2409-006** {device}: after ImplementationLock-100, the same journeys on D1/D2/D3 (feature 540, R02-G24-10,
  prepares them).

## Assumptions

- Interface tests follow the app's existing patterns (one namespace of helpers per experience, launch arguments,
  identifiers, short waits), as Erosion Painter's interface tests (feature 529).
- The interface tests' 90-second bound sits inside the app's 180-second per-test allowance.
- Features 534 … 537 build the cursor, plane, split, lift and commit buttons, the stars text, level picker, tutorial
  dismissal and replay controls with identifiers (`CrystalQuarryControls.identifierNames` pins 47 names today; feature
  537 adds `replay`, `replay-step`, `replay-stop` and `replay-position`); the names this feature pins follow what is
  built.
- This feature adds no visuals: identifiers, tests and stored examples only, so the code-only graphics and their
  licensing stay those of features 533 and 536; nothing here uses third-party material.
- Layout is unchanged: the panel of features 533 … 537 on the iPhone and iPad simulators; the interface tests run on the
  iOS 27 iPhone simulator, as the app's interface chunks do.
- Observability: interface test failures name the control and the expected text; the release checks print one line per
  group.

## Traceability

| Source item (round2.md R2-G24-09) | Requirement |
|---|---|
| Compile actual target | FR-R02G2409-004 |
| XCUITest | FR-R02G2409-001, 002 |
| Logic test | FR-R02G2409-003 |
| All-level solvability | FR-R02G2409-005 |
| Release config | FR-R02G2409-004 |
| Schema migration | FR-R02G2409-003 |
| Accessibility | FR-R02G2409-001 |
| Deterministic tests | FR-R02G2409-002, 003, 005 |
| Excluded scope | device journeys (SC-R02G2409-006), price, per-game app, content count 86 |
