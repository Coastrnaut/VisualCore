# Feature Specification: R02-G23-09 — Erosion Painter: simulator integration and full app lock

**Feature Branch**: `529-erosion-painter-simulator-integration-and-full-app-lock` (spec directory only; work on
`main`)

**Created**: 2026-11-29

**Status**: Clarified

**Ledger gate**: R02-G23-09 (migration ledger, game feature of experience R02-G23) · ID namespace FR-R02G2309-###,
SC-R02G2309-###, T-R02G2309-###

**Input**: User description: the archived R02-G23-09 `/speckit-specify` prompt (round2.md), verbatim in the invocation:
"Compile actual target, XCUITest, logic test, all-level solvability and release config" for Erosion Painter, with
the canonical overrides of ADR-0009 and Auto-Creator.md sections 19 and 21.

Canonical overrides:
- **Feature directory and ids:** `specs/529-erosion-painter-simulator-integration-and-full-app-lock`;
  FR-R02G2309-###, SC-R02G2309-###, T-R02G2309-###.
- **Packaging (ADR-0009):** "compile actual target" means the one app (`Apps/VisualCore`) with the experience
  `r02-g23.erosion-painter` (free, a registered candidate) linked; no per-game target, bundle identifier, scheme
  or store listing (the source's `Apps/ErosionPainter` and `Packages/GameModules/ErosionPainterCore` are superseded by
  the experience module in `Packages/ExperiencesRound02/ErosionPainter`). The experience stays a candidate until
  X-R02-G23.
- **Superseded parts of the source prompt:** price, "no IAP", the Round 2 lock and the per-round device campaign.
  **Device-only items:** the same journeys on D1/D2/D3 after ImplementationLock-100. **Owner-only items:** none.
- **Prerequisites recorded first:** R02-G23-04 … R02-G23-07 (features 524 … 527, recorded pass on 2026-11-28 and
  2026-11-29) and R02-G23-08 (feature 528, implemented, its evidence running). This feature's interface tests, schema
  examples and regression evidence depend on what those features build, so its implementation starts only after
  R02-G23-08 is recorded.
- **Model:** feature 519 (Mycelium Architect's simulator integration and full app lock), adapted to moving the panel's
  cell cursor (Column and Row buttons), choosing a tool (Raise, Lower, Spillway, Rain, Clear rain), applying it at the
  cursor and running the erosion.

## Clarifications

### Session 2026-11-29

Answered autonomously under the owner's standing delegation, safest well-supported option each time, following feature
519's answers where the games agree. Facts checked in committed code (read-only, 2026-11-29):

- **Model as built (feature 519):** `Apps/VisualCore/Tests/UI/MyceliumArchitect` holds `MYCSupport.swift`,
  `MYCPlayUITests.swift` and `MYCReplayUITests.swift`, run as the serial chunk `e4` of `release_check.py`; the schema-1
  and schema-2 examples are registered with `examples:`; each launch carries `-vcResetData -vcSkipWelcome -vcCandidates
  -openExperience <id>`.
- **Erosion Painter today:** the only entry of `ExperienceRegistry.candidates` (opening seed 0, scenario manifest under
  `DEBUG || VISUALCORE_AUTOMATION`, no `examples:`, its comment still saying "Snapshot schema 1"); the snapshot is at
  schema 3 since feature 527. `ErosionPainterControls.identifierNames` already pins 55 names (features 523 … 527), among
  them `actions` ("Level n: a of b actions left"), `status` ("Won" after a win), `stars` ("Best: s of 3 stars"),
  `column` and `row` (values "column c of w, …" and "row r of h, …"), `column-plus`, `row-plus`, `cell`, `spillway`
  (the cursor cell's spillway), `run`, `dismiss-tutorial`, `level-picked`, `play-level`, `replay`, `replay-step`,
  `replay-position` and `replay-stop`. The cursor starts at column 1, row 1 (0, 0).
- **Level 1** (`docs/games/erosion-painter/levels/001.witness.json`): a 6 × 6 board, budget 9, editable cells (2, 1),
  (4, 1) and (5, 1), tutorial flag set; the certified plan is `cell.spillway [2, 1]` then `erosion.run`, one counted
  action.
- **Free names:** the UI chunk keys in use run to `e4`; `f4` is free; no UI test class or folder uses the prefix `ERO`.

- Q: How do the interface tests find controls and what do they read? → A: through the identifiers the panel carries
  (`experience.r02-g23.erosion-painter.<name>`) as pinned in `ErosionPainterControls.identifierNames`, with a test that
  every name is unique and appears once in the panel source — as `port.identifier("<name>")`, or as the `name:` of a
  tool button for the four `tool-` names — except `failure`, which appears on two branches never shown together (the
  failure line and the explanation); kept from features 523 … 527, extended only if this feature adds a control. The
  tests read `status` for "Won", `stars` for the stars, `actions` to confirm each action took effect, the `column` and
  `row` values before and after each cursor move, and the replay position's value for the replay. Every panel text and
  control carries an identifier (the level and actions line is `actions`); none is exempt. Impact: FR-R02G2309-001, 002.
- Q: Which interface tests exist and how are they grouped? → A: namespace `ERO` in
  `Apps/VisualCore/Tests/UI/ErosionPainter/EROSupport.swift`; `EROPlayUITests` (fresh launch with `-vcResetData
  -vcSkipWelcome -vcCandidates -openExperience r02-g23.erosion-painter`: dismiss the tutorial, play level 1's certified
  plan — press Column + until the `column` value starts "column 3 of 6" and Row + until the `row` value starts "row 2
  of 6" (each press retried until the value moves), press Spillway (counted only when the actions-left count moves from
  9 to 8), then Run; read "Won" and "Best: 3 of 3 stars", the level picker shows level 2 open; relaunch without reset
  after sending the app to the background: the stars and level 2 are kept) and `EROReplayUITests` (after the win,
  Replay, Step until the replay ends won, Stop back to the campaign). They run as a new serial chunk `f4` of
  `release_check.py` (its key checked unique); each test stays under 90 s apart from the automation-session setup of
  each launch. Level 1's certified plan is pinned in `ERO` and checked against the Core by an app unit test. Impact:
  FR-R02G2309-002, 007; SC-R02G2309-001.
- Q: Which earlier-schema examples are stored and where do they come from? → A:
  `ErosionPainterExperienceCore.schemaOneExample()` (the schema-1 saved state of a play of level 1 with one accepted
  action other than the certified spillway — a raise of the editable cell at column 4, row 1, accepted by the kernel as
  the host test proves — which leaves the play unwon and still playing) and `schemaTwoExample()` (schema 2 with
  progress, the campaign mode, the tutorial done and level 1 solved with 2 actions spent and 2 stars, one above the
  certified count of 1, no trace), both `MigrationExample`s built in the Core (`ErosionPainterSchemaExamples.swift`,
  modelled on `MyceliumArchitectSchemaExamples`), registered with `examples:`; the app's migration check restores both
  into schema 3 with progress kept (a schema-2 result without a trace keeps its stars unverified, as feature 527
  reconciles). The registration's comment is corrected. Impact: FR-R02G2309-003; SC-R02G2309-002.
- Q: How is the release configuration proven? → A: as for feature 519, by the app's Release build (`release_check.py`
  `app-release-build`) and the Release symbol check (`app-release-symbols`), which must find no `ErosionPainterGolden`
  and no scenario manifest symbol; the solver regression of all 100 levels (`scripts/erosion_painter_regression.py`,
  feature 528) is the all-level solvability proof. Impact: FR-R02G2309-004, 005; SC-R02G2309-003, 004.
- Q: How is it shown that the experience stays a candidate? → A: an app unit test that without `-vcCandidates` the
  catalog does not list `r02-g23.erosion-painter` and `ExperienceRegistry.all` does not contain it, while the candidate
  list does; the move to `all` happens only at X-R02-G23. Impact: FR-R02G2309-006.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - The game works inside the real app (Priority: P1) 🎯

A tester opens Erosion Painter from the one app on the simulator, plays level 1 with the panel's cursor buttons,
its tool buttons, Apply at cursor and Run to a win, sees the stars, opens the next level, replays the best solution and
returns after closing the app to find the progress kept.

**Why this priority**: the game only matters as part of the shipped app; this is the first end-to-end proof there.

**Independent Test**: interface tests launch the app with the candidate made available for testing, drive only the
visible, labelled controls and read the experience's texts.

**Acceptance Scenarios**:

1. **Given** a fresh app on the simulator, **When** the tester opens Erosion Painter and plays level 1's certified
   solution (one spillway cut at the level's certified cell, then the run of the erosion) with the panel's controls,
   **Then** the experience shows the level won, the stars read "Best: 3 of 3 stars", and level 2 is open in the level
   picker.
2. **Given** a won level, **When** the app is relaunched, **Then** the same progress, stars and open levels are shown.
3. **Given** a solved level, **When** the tester starts the replay and steps through it, **Then** the replay ends won
   and stopping it returns to the campaign.

### User Story 2 - The app's logic accepts the game (Priority: P1)

The app's own unit tests open the candidate through the app's registry, play it through the app's engine, restore saved
states of every earlier schema and confirm the candidate is not listed as available.

**Independent Test**: app unit tests with the registry, the engine and the stored migration examples.

### User Story 3 - Both build configurations compile and every level is solvable (Priority: P2)

The app compiles in its debug and release configurations for the simulator with Erosion Painter linked, and the solver
regression proves all 100 levels solvable as certified.

**Independent Test**: a debug and a release simulator build of the app succeed; the regression of feature 528 passes.

### Edge Cases

- **Candidate visibility:** without the testing argument the game is not listed as available and cannot be opened from
  the catalog; with it, tests can open it.
- **Earlier saves:** stored saved states of every earlier schema (1 and 2) restore through the app and migrate to the
  current schema (3).
- **Release builds:** test-only code (scenarios, golden descriptions) is excluded from the release configuration, which
  must still compile.
- **Interface lookup:** every control the tests use has a stable identifier, so tests do not depend on wording; the
  cursor's cell and the chosen tool are read from their controls' values before Apply at cursor is pressed, and Run is
  pressed only after the action shows in the actions count.
- **Relaunch:** the interface test sends the app to the background before terminating it, so the save point runs (the
  lesson of feature 309).
- **Tutorial:** level 1 opens with its tutorial; the test dismisses it before playing.
- **A lost tap:** a press whose effect does not show (the actions count or the chosen value does not move) is not
  counted, so a lost tap cannot skew the play; a second cut at the same cell would be refused and is never sent once
  the actions count has moved.
- **Prerequisites:** R02-G23-04 … 08 are recorded before implementation; nothing here builds the progress, replay or
  schema work of those features.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R02G2309-001**: The panel's controls MUST carry stable accessibility identifiers (experience prefix plus control
  name) in addition to their labels and values, and the list of names MUST be pinned and checked unique.
- **FR-R02G2309-002**: Interface tests in the one app MUST open Erosion Painter with the candidate testing argument, win
  level 1 through the panel alone, see the stars and the next level, relaunch with progress kept, and replay a solved
  level to its end.
- **FR-R02G2309-003**: The app registration MUST store a migration example of every earlier snapshot schema (1 and 2),
  and the app's unit tests MUST restore each and open the candidate through the registry and engine.
- **FR-R02G2309-004**: The app MUST compile in the debug and release configurations for the simulator with Erosion
  Painter linked; test-only code MUST be excluded from release.
- **FR-R02G2309-005**: The all-level solvability regression (feature 528) MUST pass in this gate's evidence.
- **FR-R02G2309-006**: Erosion Painter MUST stay a candidate: not listed as available, not openable from the catalog
  without the testing argument.
- **FR-R02G2309-007**: Existing tests MUST pass; the release checks that cover the app (interface test groups, app unit
  tests, app build) MUST include the new tests; the reference regression passes.

### Key Entities

- **Interface test group**: the Erosion Painter interface tests, named in the release checks' groups.
- **Migration example**: a stored saved state of an earlier schema with its expected restore.
- **Build configuration**: debug and release builds of the one app for the simulator.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R02G2309-001**: The interface tests win level 1, keep progress over a relaunch and replay a solved level; each
  test finishes in under 90 seconds on the simulator, not counting the simulator's automation-session setup of each app
  launch (about 30 s per launch; a relaunch test launches twice), and within the app's 180-second per-test allowance.
- **SC-R02G2309-002**: The app unit tests restore both earlier-schema examples and open the candidate; the candidate is
  not listed as available.
- **SC-R02G2309-003**: Debug and release simulator builds of the app succeed.
- **SC-R02G2309-004**: The solver regression passes for 100 of 100 levels.
- **SC-R02G2309-005**: Existing tests pass; the reference regression passes 7 of 7.
- **SC-R02G2309-006** {device}: after ImplementationLock-100, the same journeys on D1/D2/D3 (feature 530, R02-G23-10,
  prepares them).

## Assumptions

- Interface tests follow the app's existing patterns (one namespace of helpers per experience, launch arguments,
  identifiers, short waits), as Mycelium Architect's interface tests (feature 519).
- The interface tests' 90-second bound sits inside the app's 180-second per-test allowance.
- Features 525 … 527 build the stars text, level picker, tutorial dismissal and replay controls with identifiers, as
  their requirements FR-R02G2305-008 and FR-R02G2307-008 demand; the names this feature pins follow what is built.
- This feature adds no visuals: identifiers, tests and stored examples only, so the code-only graphics and their
  licensing stay those of features 523 and 526; nothing here uses third-party material.
- Layout is unchanged: the panel of features 523 … 527 on the iPhone and iPad simulators; the interface tests run on the
  iOS 27 iPhone simulator, as the app's interface chunks do.
- Observability: interface test failures name the control and the expected text; the release checks print one line per
  group.

## Traceability

| Source item (round2.md R2-G23-09) | Requirement |
|---|---|
| Compile actual target | FR-R02G2309-004 |
| XCUITest | FR-R02G2309-001, 002 |
| Logic test | FR-R02G2309-003 |
| All-level solvability | FR-R02G2309-005 |
| Release config | FR-R02G2309-004 |
| Schema migration | FR-R02G2309-003 |
| Accessibility | FR-R02G2309-001 |
| Deterministic tests | FR-R02G2309-002, 003, 005 |
| Excluded scope | device journeys (SC-R02G2309-006), price, per-game app |
