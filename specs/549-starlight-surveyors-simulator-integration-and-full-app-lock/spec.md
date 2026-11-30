# Feature Specification: R02-G25-09 — Starlight Surveyors: simulator integration and full app lock

**Feature Branch**: `549-starlight-surveyors-simulator-integration-and-full-app-lock` (spec directory only; work on
`main`)

**Created**: 2026-11-30

**Status**: Clarified

**Ledger gate**: R02-G25-09 (migration ledger, game feature of experience R02-G25) · ID namespace FR-R02G2509-###,
SC-R02G2509-###, T-R02G2509-###

**Input**: User description: the archived R02-G25-09 `/speckit-specify` prompt (round2.md), verbatim in the invocation:
"Compile actual target, XCUITest, logic test, all-level solvability and release config" for Starlight Surveyors, with
the canonical overrides of ADR-0009 and Auto-Creator.md sections 19 and 21.

Canonical overrides:
- **Feature directory and ids:** `specs/549-starlight-surveyors-simulator-integration-and-full-app-lock`;
  FR-R02G2509-###, SC-R02G2509-###, T-R02G2509-###.
- **Packaging (ADR-0009):** "compile actual target" means the one app (`Apps/VisualCore`) with the experience
  `r02-g25.starlight-surveyors` (free, a registered candidate since R02-G25-03, feature 543) linked; no per-game
  target, bundle identifier, scheme or store listing (the source's `Apps/StarlightSurveyors` and
  `Packages/GameModules/StarlightSurveyorsCore` are superseded by the experience module in
  `Packages/ExperiencesRound02/StarlightSurveyors`). The experience stays a candidate until X-R02-G25; only that gate
  makes it available.
- **Content count:** the source's "content count 82" is a milestone figure of the archived plan; the 100 certified
  levels of feature 542 (`docs/games/starlight-surveyors/levels/001.witness.json` … `100.witness.json`) stand, and
  "all-level solvability" means all 100.
- **Superseded parts of the source prompt:** price, "no IAP", the Round 2 lock and the per-round device campaign.
  **Device-only items:** the same journeys on D1/D2/D3 after ImplementationLock-100. **Owner-only items:** none.
- **Prerequisites recorded first:** R02-G25-01 … R02-G25-07 (features 541 … 547, recorded pass, the last on
  2026-11-30 at revision `b4a016a23`) and R02-G25-08 (feature 548, ready in the ledger, its baselines taken, not yet
  recorded). This feature's schema examples and regression evidence depend on what those features build (the golden
  type and the solver regression of feature 548 above all), so its implementation starts only after R02-G25-08 is
  recorded.
- **Model:** feature 539 (Crystal Quarry's simulator integration and full app lock, as built at R02-G24-09), adapted
  to turning the observatory's gimbals (Turn buttons of the turnable gimbals), changing the zoom (Zoom buttons),
  locking the pose at a checkpoint (Lock) and committing the alignment (Commit).

## Clarifications

### Session 2026-11-30

Answered autonomously under the owner's standing delegation, safest well-supported option each time, following feature
539's answers where the games agree. Facts checked in committed code (read-only, 2026-11-30):

- **Model as built (feature 539, `git log --grep R02-G24-09`):** `Apps/VisualCore/Tests/UI/CrystalQuarry` holds
  `CQSupport.swift`, `CQPlayUITests.swift` and `CQReplayUITests.swift`, run as the serial chunk `g4` of
  `release_check.py` (pinned by `test_crystal_quarry_ui_chunk` in `scripts/test_scripts.py`); the schema-1 and
  schema-2 examples (`CrystalQuarrySchemaExamples.swift`: payload in an envelope of its schema, envelope seed 3 539,
  step 0, expected digest of the restore through the migration chain) are registered with `examples:` in
  `ExperienceRegistry.swift`, and `CrystalQuarrySchemaExampleTests.swift` pins both digests as built (first host run);
  `CrystalQuarryIdentifierTests.swift` pins the names; four `AppModelTests` cases restore the examples, check
  availability, win level 1 through the engine and compare the `CQ` pins with the Core; each launch carries
  `-vcResetData -vcSkipWelcome -vcCandidates -openExperience <id>`; `CQSupport` retries a press at most three times
  and only while the read value has not moved.
- **Starlight Surveyors today:** the only entry of `ExperienceRegistry.candidates` (opening seed 0, scenario manifest
  under `DEBUG || VISUALCORE_AUTOMATION`, no `examples:`, its comment still saying "Snapshot schema 1"); the snapshot
  is at schema 3 since feature 547 (`StarlightSurveyorsExperienceCore.schemaVersion = 3`; steps 1 → 2
  `migratedToSchemaTwo`, feature 545: no won levels, levels 1 … the restored level open, campaign mode, no tutorial
  key; 2 → 3 `migratedToSchemaThree`, feature 547: every result an empty trace and `verified` false, sound off). No
  `AppModelTests` case names Starlight Surveyors.
- **Panel names:** `StarlightSurveyorsControls.identifierNames` pins 56 unique names (features 543 … 547), among them
  `actions` ("Level n: a of b actions left"), `status` ("Ready", "Aligning", "Won" or "Failed: …"), `stars` ("Best: s
  of 3 stars" or "Best: not won yet"), `turn-x-minus`, `turn-x-plus`, `turn-y-…`, `turn-z-…`, `gimbal-x`, `gimbal-y`,
  `gimbal-z` (values "235°", 5° per step), `zoom-minus`, `zoom-plus`, `zoom` ("2.5×, setting 2 of 2"), `lock` ("0 of 1
  checkpoints locked, checkpoint 1 would pass"), `unlock` ("c of K checkpoints locked"), `commit`, `undo`, `redo`,
  `dismiss-tutorial`, `level-picked`, `play-level`, `summary`, `sound`, `replay`, `replay-step`, `replay-stop` and
  `replay-position` ("Step p of n"). 43 names appear once as `port.identifier("<name>")` in the panel; `failure`
  appears on two exclusive branches; the 12 gimbal names are built from four interpolated templates
  (`turn-\(lower)-minus`, `turn-\(lower)-plus`, `gimbal-\(lower)`, `inspect-gimbal-\(name)`), and the Turn rows and
  gimbal values exist only for the level's turnable gimbals. The level picker's line reads "Level n, band b" and adds
  ", s of 3 stars" once the level is won.
- **Level 1** (`docs/games/starlight-surveyors/levels/001.witness.json`): budget 9, tutorial flag set, start pose
  x 47, y −4, z 56 steps (235°, −20°, 280°), zoom 10 quarters (2.5×) of the settings 8 and 10, turnable gimbals x and z
  (no Turn Y row), one checkpoint and one lens; the certified actions are `turn (x, +1)`, `turn (z, −1)`,
  `zoom (−1)`, `lock`, `commit` (the won report's pose: x 48, z 55, zoom 8). Only turns and zooms spend an action, so
  the plan spends 3 of 9 (9 → 8 → 7 → 6 actions left; lock and commit spend nothing); the certified length (turns and
  zooms of `solution.moves`, `certifiedLength`) is 3, so `StarlightSurveyorsProgress.stars(actionsSpent: 3, certified:
  3)` is 3, and 4 spent gives 2 stars. The verified trace of the win is those five actions, so a replay reads "Step 5 of
  5" at its end.
- **Kernel check of the schema-1 example action:** `StarlightSurveyorsPlay.apply` validates stage (playing),
  fingerprint, action, budget. `freshPlay(of:)` begins level 1 and dismisses its tutorial (stage playing); a
  `turn (x, −1)` (`gimbal.turn [0, −1]`) passes the axis rule (x is turnable), x wraps modulo 72 (47 → 46 steps,
  230°), and it spends 1 of 9 actions, so the kernel accepts it; it is not the certified first action
  (`turn (x, +1)`), and a turn never ends the level, so the play stays playing and unwon.
- **Free names:** the UI chunk keys in use end with `g4` (Crystal Quarry); `h4` appears nowhere in
  `release_check.py` (neither `UI_CHUNKS` nor `SERIAL_CHUNKS`). The two-letter initials `SS` are taken (Shader
  Studio's `SS…UITests`; `SSE` is Solar System Explorer) and `SC` is Starlit Cartouche; no UI test class, folder or
  helper uses the prefix `STS`. A new folder under `Apps/VisualCore/Tests/UI/` runs no tests until `xcodegen
  generate`; the interface tests press Buttons only, never a segmented picker.
- **Release symbols and regression:** feature 548 built the golden type `StarlightSurveyorsGolden` (listed in
  `RELEASE_FORBIDDEN` beside `CrystalQuarryGolden` in `scripts/release_check.py`) and the solver regression
  `scripts/starlight_surveyors_regression.py` over all 100 levels; both are in code (feature 548 ready, not yet
  recorded).

- Q: How do the interface tests find controls and what do they read? → A: through the identifiers the panel carries
  (`experience.r02-g25.starlight-surveyors.<name>`) as pinned in `StarlightSurveyorsControls.identifierNames` (56
  names), with a test (`StarlightSurveyorsIdentifierTests`) that every name is unique and present in the panel source:
  the 44 literal names (with `target`) once each as `port.identifier("<name>")`, `failure` on its two branches never
  shown together, and the 12 gimbal names through the four interpolated templates, each template found once and expanded
  over x, y and z; kept from features 543 … 547, extended by this feature only with `target`. The tests read `status`
  for "Won", `stars` for the stars, `actions` to confirm each turn and zoom took effect, the `gimbal-x`, `gimbal-z` and
  `zoom` values before and after each press, Lock's value before Lock, Unlock's value after it, and `replay-position`
  for the replay. Every panel text and control carries an identifier; none is exempt (the level description
  `Text(mirror.targetLabel)`, the one text without one today, gains `target`, making 57 names). Impact: FR-R02G2509-001,
  002; SC-R02G2509-006.
- Q: Which interface tests exist and how are they grouped? → A: namespace `STS` in
  `Apps/VisualCore/Tests/UI/StarlightSurveyors/STSSupport.swift`; `STSPlayUITests`
  (`testPlayingLevelOneCertifiedPlanWinsWithThreeStars`: fresh launch with `-vcResetData -vcSkipWelcome -vcCandidates
  -openExperience r02-g25.starlight-surveyors`, dismiss the tutorial, press Turn X + until `gimbal-x` reads "240°"
  (counted only when the actions left move 9 → 8), Turn Z − until `gimbal-z` reads "275°" (8 → 7), Zoom − until
  `zoom` reads "2×, setting 1 of 2" (7 → 6), check Lock's value ends "would pass", press Lock (Unlock's value "1 of 1
  checkpoints locked"), then Commit; read "Won" and "Best: 3 of 3 stars", the level picker shows level 2 open;
  `testProgressSurvivesARelaunch`: relaunch without reset after sending the app to the background, the stars and
  level 2 kept) and `STSReplayUITests` (`testReplayOfTheSolvedLevelEndsWonAndStopReturnsToTheCampaign`: after the
  win, Replay, Step until "Step 5 of 5" and won, Stop back to the campaign). A press is retried at most three times and
  only while neither the read value nor the actions count has moved. They run as a new serial chunk `h4` of
  `release_check.py` (its key checked unique, pinned by `test_starlight_surveyors_ui_chunk`), after `xcodegen
  generate`; each test stays under 90 s apart from the automation-session setup of each launch. Level 1's certified
  plan (budget 9, certified length 3, trace length 5, the poses above) is pinned in `STS` and checked against the Core
  by `testStarlightSurveyorsLevelOnePinsInSTSEqualTheCore`. Impact: FR-R02G2509-002, 007, 008, 009;
  SC-R02G2509-001.
- Q: Which earlier-schema examples are stored and where do they come from? → A:
  `StarlightSurveyorsExperienceCore.schemaOneExample()` (the schema-1 `{level, records}` saved state of a fresh play
  of level 1 with one accepted action outside the certified plan — a turn of gimbal x down, `gimbal.turn [0, −1]`,
  x 47 → 46 steps, one action spent, which the kernel accepts — still playing and unwon) and `schemaTwoExample()`
  (schema 2 `{level, mode, progress, records, tutorial}`: frontier 2, campaign mode, the tutorial done, a fresh play's
  records, level 1 solved with 4 actions spent and 2 stars, one above the certified length of 3, no trace), both
  `MigrationExample`s built in the Core (`StarlightSurveyorsSchemaExamples.swift`, modelled on
  `CrystalQuarrySchemaExamples`: envelope seed 3 549, step 0, expected digest of the restore through the chain
  1 → 2 → 3), their digests pinned as built from the first host run by `StarlightSurveyorsSchemaExampleTests`, and
  registered with `examples:`. The app's migration check restores both into schema 3: the schema-1 example with no won
  level, level 1 open, the campaign mode, the tutorial restarted at `aim` (no tutorial key) and sound off; the
  schema-2 example with level 1 solved at 2 stars, unverified with an empty trace (feature 547's reconciliation keeps
  it), so no replay is offered, and sound off. The registration's comment is corrected to schema 3.
  Impact: FR-R02G2509-003; SC-R02G2509-002.
- Q: How is the release configuration proven? → A: as for feature 539, by the app's Release build (`release_check.py`
  `app-release-build`) and the Release symbol check (`app-release-symbols`), which must find no Starlight Surveyors
  golden symbol (feature 548's `StarlightSurveyorsGolden`, listed in `RELEASE_FORBIDDEN` beside
  `CrystalQuarryGolden`) and no scenario manifest symbol; the solver regression of all 100 levels
  (`scripts/starlight_surveyors_regression.py`, feature 548) is the all-level solvability proof.
  Impact: FR-R02G2509-004, 005; SC-R02G2509-003, 004.
- Q: How is it shown that the experience stays a candidate? → A: an app unit test
  (`testStarlightSurveyorsIsACandidateAndNotAvailableWithoutTheCandidatesArgument`) that without `-vcCandidates` the
  catalog does not list `r02-g25.starlight-surveyors` and `ExperienceRegistry.all` does not contain it, while the
  candidate list does; beside it `testTheStarlightSurveyorsRegistrationRestoresItsStoredExamples` and
  `testStarlightSurveyorsOpensAsACandidateAndLevelOneIsWonByItsCertifiedPlan`; the move to `all` happens only at
  X-R02-G25. Impact: FR-R02G2509-006; SC-R02G2509-002.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - The game works inside the real app (Priority: P1) 🎯

A tester opens Starlight Surveyors from the one app on the simulator, plays level 1 with the panel's Turn, Zoom, Lock
and Commit buttons to a win, sees the stars, opens the next level, replays the best solution and returns after closing
the app to find the progress kept.

**Why this priority**: the game only matters as part of the shipped app; this is the first end-to-end proof there.

**Independent Test**: interface tests launch the app with the candidate made available for testing, drive only the
visible, labelled controls and read the experience's texts.

**Acceptance Scenarios**:

1. **Given** a fresh app on the simulator, **When** the tester dismisses the tutorial and plays level 1's certified
   solution (one turn of gimbal x up, one turn of gimbal z down, one zoom out, the lock of the only checkpoint, then the
   commit) with the panel's controls, **Then** the experience shows the level won ("Won"), the stars read "Best: 3 of
   3 stars", and level 2 is open in the level picker.
2. **Given** a won level, **When** the app is sent to the background and relaunched without reset, **Then** the same
   progress, stars and open levels are shown.
3. **Given** a solved level, **When** the tester starts the replay and steps through it, **Then** the replay ends won
   ("Step 5 of 5") and stopping it returns to the campaign.
4. **Given** the play of level 1, **When** each turn or zoom is pressed, **Then** the actions left move by one (9 → 8
   → 7 → 6) and the pressed gimbal's or the zoom's value moves to the certified pose (x "240°", z "275°", zoom "2×,
   setting 1 of 2"); Lock's value then ends "would pass", and after Lock, Unlock's value reads "1 of 1 checkpoints
   locked".

### User Story 2 - The app's logic accepts the game (Priority: P1)

The app's own unit tests open the candidate through the app's registry, play it through the app's engine, restore saved
states of every earlier schema and confirm the candidate is not listed as available.

**Why this priority**: the engine, the registry and the save path are what every shipped session runs through.

**Independent Test**: app unit tests with the registry, the engine and the stored migration examples.

**Acceptance Scenarios**:

1. **Given** the registry, **When** the stored schema-1 and schema-2 examples are restored, **Then** each restores into
   schema 3 with the digest pinned in the example: the schema-1 example with no won level and level 1 open, the
   schema-2 example with level 1 solved at 2 stars, unverified and without a replay.
2. **Given** the candidate opened through the registry and the engine, **When** level 1's certified actions are sent,
   **Then** the level is won with 3 stars, and the actions the interface test drives equal the Core's certified plan.
3. **Given** an app launched without the testing argument, **When** the catalog is listed, **Then** Starlight
   Surveyors is not among the available experiences and not in the registry's available list, while the candidate
   list holds it.

### User Story 3 - Both build configurations compile and every level is solvable (Priority: P2)

The app compiles in its debug and release configurations for the simulator with Starlight Surveyors linked, and the
solver regression proves all 100 levels solvable as certified.

**Why this priority**: a release build that does not compile, or a level that is not solvable, blocks integration,
but both are checked by existing tools once the earlier features are built.

**Independent Test**: a debug and a release simulator build of the app succeed; the regression of feature 548 passes.

**Acceptance Scenarios**:

1. **Given** the app with the experience linked, **When** it is built in the release configuration, **Then** the build
   succeeds and contains no Starlight Surveyors golden or scenario-manifest symbol.
2. **Given** the 100 certified levels, **When** the solver regression runs, **Then** 100 of 100 are solvable as
   certified.

### Edge Cases

- **Candidate visibility:** without the testing argument the game is not listed as available and cannot be opened from
  the catalog; with it, tests can open it.
- **Earlier saves:** stored saved states of every earlier schema (1 and 2) restore through the app and migrate to the
  current schema 3; the schema-1 example has no tutorial key, so its restore restarts level 1's tutorial at `aim`; a
  schema-2 win without a trace restores unverified (feature 547's reconciliation keeps it) and so offers no replay.
- **Release builds:** test-only code (scenarios, golden descriptions) is excluded from the release configuration, which
  must still compile.
- **Interface lookup:** every control the tests use has a stable identifier, so tests do not depend on wording; the
  gimbal and zoom values are read from their controls before and after each press, and Lock's value must read "would
  pass" before Lock is pressed.
- **Gimbals that are not turnable:** level 1 shows no Turn Y row; the tests never look for `turn-y-…` there, and the
  identifier check accepts names that only a level with a turnable y gimbal shows.
- **Interpolated names:** the 12 gimbal names are not literal in the panel source; the identifier check expands the
  four templates over x, y and z instead of searching for each literal.
- **Relaunch:** the interface test sends the app to the background before terminating it, so the save point runs (the
  lesson of feature 309).
- **Tutorial:** level 1 opens with its tutorial (step `aim`); the test dismisses it before playing.
- **A lost tap:** a press whose effect does not show (the actions count or the pressed value does not move) is not
  counted and is retried, at most three times; a second turn or zoom would leave the certified pose and is never sent
  once the actions count has moved.
- **Lock and commit spend nothing:** only turns and zooms spend an action, so the lock is confirmed by Unlock's value
  ("1 of 1 checkpoints locked") and the commit by the status ("Won"), not by the actions count.
- **Zoom at the end of the list:** level 1 starts at its last zoom setting, so only Zoom − moves it; Zoom + would be
  refused and is never sent.
- **New test folder:** a new folder under `Apps/VisualCore/Tests/UI/` runs no tests until the project is regenerated
  (`xcodegen generate`); the release checks only regenerate a missing project.
- **Prerequisites:** R02-G25-07 is recorded and R02-G25-08 is recorded before implementation; nothing here builds the
  progress, replay, schema or regression work of those features.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R02G2509-001**: The panel's controls MUST carry stable accessibility identifiers (experience prefix plus control
  name) in addition to their labels and values, and the list of 57 names MUST be pinned and checked unique and present
  in the panel (literal names once, `failure` on its two exclusive branches, gimbal names through their four templates
  expanded over x, y and z); no panel text or control is exempt.
- **FR-R02G2509-002**: Interface tests in the one app MUST open Starlight Surveyors with the candidate testing
  argument, win level 1 through the panel alone (buttons only, never a segmented picker), see the stars and the next
  level, relaunch with progress kept, and replay a solved level to its end ("Step 5 of 5"); a press counts only when
  its effect shows and is retried at most three times.
- **FR-R02G2509-003**: The app registration MUST store a migration example of every earlier snapshot schema (1 and 2)
  with its expected digest, pinned as built by a test, and the app's unit tests MUST restore each and open the
  candidate through the registry and engine; the registration's comment MUST state the current schema (3).
- **FR-R02G2509-004**: The app MUST compile in the debug and release configurations for the simulator with Starlight
  Surveyors linked; test-only code (the golden type, the scenario manifest) MUST be excluded from release.
- **FR-R02G2509-005**: The all-level solvability regression (feature 548) MUST pass for all 100 levels in this gate's
  evidence.
- **FR-R02G2509-006**: Starlight Surveyors MUST stay a candidate: not listed as available, not in the registry's
  available list and not openable from the catalog without the testing argument.
- **FR-R02G2509-007**: Existing tests MUST pass; the release checks that cover the app (interface test groups, app unit
  tests, app build) MUST include the new tests, under a group key not used before (`h4`, pinned by a script test); the
  reference regression passes.
- **FR-R02G2509-008**: Level 1's certified plan as the interface tests drive it MUST be pinned once in the tests'
  helper namespace and checked against the Core's certified plan by an app unit test, so a regenerated level cannot
  silently break the interface journey.
- **FR-R02G2509-009**: Interface test failures MUST name the control and the expected text, and the release checks MUST
  print one line per group (observability).

### Key Entities

- **Interface test group**: the Starlight Surveyors interface tests (namespace `STS`, play and replay journeys), named
  in the release checks' groups as the serial group `h4`.
- **Migration example**: a stored saved state of an earlier schema (1 or 2) in an envelope of that schema at step 0
  with a fixed seed, and its expected restore digest, pinned as built.
- **Certified plan pin**: level 1's actions and expected values as the interface tests drive them (budget 9, certified
  length 3, trace length 5, the certified pose's values).
- **Build configuration**: debug and release builds of the one app for the simulator.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R02G2509-001**: The interface tests win level 1, keep progress over a relaunch and replay a solved level; each
  test finishes in under 90 seconds on the simulator, not counting the simulator's automation-session setup of each app
  launch (about 30 s per launch; a relaunch test launches twice), and within the app's 180-second per-test allowance.
- **SC-R02G2509-002**: The app unit tests restore both earlier-schema examples to their pinned digests and open the
  candidate; the candidate is not listed as available.
- **SC-R02G2509-003**: Debug and release simulator builds of the app succeed; the release symbol check finds no
  forbidden symbol (no Starlight Surveyors golden or scenario-manifest symbol).
- **SC-R02G2509-004**: The solver regression passes for 100 of 100 levels.
- **SC-R02G2509-005**: Existing tests pass; the reference regression passes 7 of 7.
- **SC-R02G2509-006**: 57 of 57 pinned identifier names are unique and found in the panel.
- **SC-R02G2509-007** {device}: after ImplementationLock-100, the same journeys on D1/D2/D3 (feature 550, R02-G25-10,
  prepares them).

## Assumptions

- Interface tests follow the app's existing patterns (one namespace of helpers per experience, launch arguments,
  identifiers, short waits, at most three taps per press), as Crystal Quarry's interface tests (feature 539).
- The interface tests' 90-second bound sits inside the app's 180-second per-test allowance.
- Features 544 … 547 build the Turn, Zoom, Lock and Commit buttons, the stars text, level picker, tutorial dismissal and
  replay controls with identifiers (`StarlightSurveyorsControls.identifierNames` pins 56 names today, 57 with `target`);
  the names this feature pins follow what is built.
- This feature adds no visuals: identifiers, tests and stored examples only, so the code-only graphics and their
  licensing stay those of features 543 and 546; nothing here uses third-party material (copyright and originality).
- Layout is unchanged: the panel of features 543 … 547 on the iPhone and iPad simulators; the interface tests run on the
  iOS 27 iPhone simulator, as the app's interface chunks do.
- Determinism: the stored examples use the fixed envelope seed 3 549 and step 0 and read no clock or random source;
  the interface journey follows the certified plan of a level generated from a fixed seed.
- Accessibility audits wait for device testing (owner ruling of 2026-11-13); this feature checks identifiers, labels
  and values only.

## Traceability

| Source item (round2.md R2-G25-09) | Requirement |
|---|---|
| Compile actual target | FR-R02G2509-004 |
| XCUITest | FR-R02G2509-001, 002, 008 |
| Logic test | FR-R02G2509-003, 006, 008 |
| All-level solvability | FR-R02G2509-005 |
| Release config | FR-R02G2509-004 |
| User journeys, acceptance tests | User Stories 1 … 3; FR-R02G2509-002 |
| Schema migration | FR-R02G2509-003 |
| Error handling | Edge Cases (lost tap, refused zoom, damaged save through feature 547) |
| Deterministic tests | FR-R02G2509-002, 003, 005, 008 |
| Observability | FR-R02G2509-009 |
| Accessibility | FR-R02G2509-001 |
| Copyright and originality | Assumptions (no visuals, no third-party material) |
| Nonfunctional (time) | SC-R02G2509-001 |
| Excluded scope | device journeys (SC-R02G2509-007), price, per-game app, content count 82 |

## Excluded Scope

- Any app target, bundle identifier, scheme or store listing for the game; any price or purchase change (free tier).
- Making the experience available (X-R02-G25) and any device install, launch or test before ImplementationLock-100.
- The progress, replay, schema-3 and regression work of features 545 … 548, which this feature only uses.
- New visuals, sounds or panel controls, and any panel change beyond the identifiers (the one new identifier is
  `target` on the existing level description); system accessibility audits.
