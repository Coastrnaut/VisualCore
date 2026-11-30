# Research: R02-G25-09

- **R1 — Interface test pattern.** Decision: follow feature 539 (`CQ` namespace, launch arguments
  `-vcResetData -vcSkipWelcome -vcCandidates -openExperience <id>`, identifiers via `port.identifier`, a serial
  chunk); the namespace is `STS` (unused by any UI test class, folder or helper; `SS` is Shader Studio's, `SSE` Solar
  System Explorer's, `SC` Starlit Cartouche's) in `Apps/VisualCore/Tests/UI/StarlightSurveyors/`, and the chunk key
  `h4` (grepped free in `scripts/release_check.py` on 2026-11-30; `UI_CHUNKS` ends at `g4`, Crystal Quarry's).
  Rationale: proven in the release checks; serial chunks avoid idle-wait timeouts with live rendering. Alternatives:
  parallel clones (rejected: the oscilloscope lesson of feature 066); a two-letter `SS` namespace (rejected: taken).
- **R2 — Driving a win through the interface.** Decision: the interface test cannot import the Core, so level 1's
  certified plan (read from `docs/games/starlight-surveyors/levels/001.witness.json`: actions `turn (x, +1)`,
  `turn (z, −1)`, `zoom (−1)`, `lock`, `commit`; budget 9; start pose x 47, y −4, z 56 steps; zoom 10 quarters of the
  settings 8 and 10; turnable x and z; one checkpoint; tutorial) is fixed in `STSSupport` and asserted equal to the
  Core by an app unit test. After Dismiss tutorial the test presses Turn X + (`turn-x-plus`) and counts it only when
  the `gimbal-x` value reads "240°" and the `actions` text moves from 9 to 8 actions left; Turn Z − (`turn-z-minus`)
  until "275°" and 8 → 7; Zoom − (`zoom-minus`) until the `zoom` value reads "2×, setting 1 of 2" and 7 → 6 (each
  press retried while neither value moved, at most 3 times, never a second press once one moved: a second turn or
  zoom would leave the certified pose); checks the `lock` value ends "would pass"; presses Lock, confirmed by the
  `unlock` value "1 of 1 checkpoints locked" (a lock spends nothing); presses Commit, confirmed by `status` reading
  "Won". Three actions against the certified length 3 give "Best: 3 of 3 stars". Rationale: no test-only hooks; the
  constants are checked; the gimbal and zoom values are the feature 546 adjustable elements' values
  (`StarlightSurveyorsFeedbackPlan.gimbalValue`, `zoomValue`, `lockValue`, `unlockValue`). Alternatives: dragging
  the canvas (rejected: depends on the orbit gesture and projection) or a debug argument that solves the level
  (rejected: it bypasses the controls under test).
- **R3 — Stored examples.** Decision: the `schemaExample(version:)` envelope of `CrystalQuarrySchemaExamples`
  (payload of that schema, migrated through `migrations` and restored for the expected digest, written by
  `writeDigest(into:)` into a `DigestBuilder(domain: id.rawValue)`), seed 3_549 (no Swift source in `Packages`,
  `Apps` or `specs` uses 3_549 or 3549, grep 2026-11-30; 5_470 is feature 547's). The schema-1 play holds one
  `turn (x, −1)` (accepted: x is turnable; 47 → 46 steps; 1 of 9 actions spent; not the certified first action), so
  it stays playing and unwon; the schema-2 result spends 4 actions against the certified length 3
  (`StarlightSurveyorsProgress.certifiedLength(certified.solution.moves)`; `solution.moves.count` is 4 because the
  lock is a move) and so earns 2 stars by `StarlightSurveyorsProgress.stars(actionsSpent:certified:)`, with no trace.
  Rationale: the registry's migration check already consumes the envelope, and the X gate's AppModelTests need
  registered examples for a schema above 1 (memory schema-examples-before-x-gate). Alternatives: `solution.moves.count`
  as the certified count (rejected: it counts the lock and would give 3 stars to the schema-2 result).
- **R4 — Restore expectations.** Decision: the schema-1 example restores into schema 3 with no won level, frontier 1,
  campaign mode, the tutorial at `aim` (no tutorial key; `StarlightSurveyorsTutorialStep.initial(level: 1)`) and
  sound off; the schema-2 example with level 1 solved at 2 stars, `verified` false and an empty trace (kept by
  `StarlightSurveyorsReconciliation.reconcile`, which replays only results with a trace or marked verified), so
  `canReplay(level: 1)` is false, frontier 2, tutorial `done`, sound off. Rationale: those are feature 545 and 547's
  migration rules as built. Alternatives: none.
- **R5 — Release exclusion.** Decision: no new forbidden symbol; `StarlightSurveyorsGolden` is in
  `RELEASE_FORBIDDEN` (added by feature 548 beside `CrystalQuarryGolden`) and `acceptanceScenarios` is already there.
  Rationale: the existing symbol check proves absence; the scenario manifest is compiled only under
  `DEBUG || VISUALCORE_AUTOMATION`.
- **R6 — Identifier list.** Decision: extend `StarlightSurveyorsControls.identifierNames` (the 56 names of features
  543 … 547) with `target`, added as `.accessibilityIdentifier(port.identifier("target"))` on the level description
  `Text(mirror.targetLabel)`, the one panel text without an identifier (57 names); a new experience test checks the
  names are unique and lower-case tokens; that each of the 44 literal names appears once in the panel source as
  `port.identifier("<name>")`; that `failure` appears exactly twice, on the branches `if let failure =
  mirror.failureText, mirror.explanation == nil {` and `if let explanation = mirror.explanation {`; that each of the
  four templates `port.identifier("turn-\(lower)-minus")`, `…("turn-\(lower)-plus")`, `…("gimbal-\(lower)")` and
  `…("inspect-gimbal-\(name)")` appears once and its expansion over x, y and z gives exactly the 12 listed gimbal
  names; that the source holds 50 `port.identifier(` calls in all (44 + 2 + 4); and that the port prefix is
  `experience.r02-g25.starlight-surveyors.` for every name (`StarlightSurveyorsTest.open`). Checked 2026-11-30 before
  `target`: 49 calls, 45 of them literal (43 names once, `failure` twice), 4 templates. Rationale: one identifier per
  shown element keeps lookups unambiguous; the interpolated names cannot be found as literals. Alternatives: rewriting
  the panel to literal names (rejected: the feature adds no control and changes the panel only by the `target`
  identifier).
- **R7 — Visibility.** Decision: an app unit test opens the bundled catalog without `-vcCandidates` (not available, no
  tile, not opened) and checks `ExperienceRegistry.candidates` holds the id and `all` does not, as feature 539 did;
  with `DebugLaunch.candidatesArgument` the engine (`ExperienceEngine<StarlightSurveyorsExperienceCore>`, seed 0)
  plays level 1's certified actions (`gimbal.turn [0, 1]`, `gimbal.turn [2, −1]`, `zoom.step [−1]`,
  `checkpoint.lock`, `alignment.commit`) to the won outcome with 3 actions spent, 3 stars, a verified five-action
  trace, `canReplay(level: 1)` and level 2 open. Rationale: proves the registry and engine path without the interface.
- **R8 — Progress over a relaunch.** Decision: the relaunch backgrounds the app first (the save point, feature 309),
  terminates it and launches without `-vcResetData`; the level picker (`level-plus` to "Level 2, band …", no further,
  `level-minus` to "Level 1, band b, 3 of 3 stars") reads the kept progress; `next-level` reads "level 2" after the
  win. Rationale: the picker's values are Buttons' values, readable without a segmented picker.
