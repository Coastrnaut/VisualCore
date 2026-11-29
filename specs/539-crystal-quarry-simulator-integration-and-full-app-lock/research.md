# Research: R02-G24-09

- **R1 — Interface test pattern.** Decision: follow feature 529 (`ERO` namespace, launch arguments, identifiers via
  `port.identifier`, a serial chunk); the namespace is `CQ` (unused by any UI test class or folder) and the chunk key
  `g4` (grepped free in `scripts/release_check.py` on 2026-11-29; `g2` and `g3` are Generative Art Studio's).
  Rationale: proven in the release checks; serial chunks avoid idle-wait timeouts with live rendering. Alternatives:
  parallel clones (rejected: the oscilloscope lesson of feature 066).
- **R2 — Driving a win through the interface.** Decision: the interface test cannot import the Core, so level 1's
  certified plan (read from `docs/games/crystal-quarry/levels/001.witness.json`: `{split: (2, 0)}`, `{lift: (2, 0)}`,
  then `{commit: {}}`; a 5 × 4 rock; budget 9; planes vertical 2, rising 3, falling 0; certified length 2; tutorial) is
  fixed in `CQSupport` and asserted equal to the Core by an app unit test. The cursor starts at (0, 0) and the play at
  the first plane; the test checks the `plane` value starts "plane 1 of 3" (no Plane or Rotate press), presses
  `column-plus` until the `column` value starts "column 3 of 5" while the `row` value stays "row 1 of 4" (each press
  retried until the value moves; presentation only, no action spent), taps `split` and counts it only when the
  `actions` text moves from 9 to 8 actions left, taps `lift` and counts it only when it moves from 8 to 7 (never a
  second press once it does: a second split or lift of the same cell would be refused or change the plan); then taps
  `commit`, which spends no action and is confirmed by `status` reading "Won". Two actions against the certified 2
  give "Best: 3 of 3 stars". Rationale: no test-only hooks; the constants are checked. Alternatives: tapping the cell
  on the canvas (rejected: depends on the camera's projection) or a debug argument that solves the level (rejected: it
  bypasses the controls under test).
- **R3 — Stored examples.** Decision: the `schemaExample(version:)` envelope of `ErosionPainterSchemaExamples`
  (payload of that schema, migrated and restored for the expected digest), seed 3_539 (2_537 and 2_538 are taken by
  `CrystalQuarryCatalogTests` and `CrystalQuarryExperienceCoreTests`, 2_539 by feature 538's alteration choice, 5_370 by
  feature 537's tests; 3_539 appears nowhere in `Packages`, `Apps` or `specs`, grep 2026-11-29). The schema-1 play holds
  one `rotate` (accepted: level 1's planes span three directions; the selection moves to rising plane 3), so it stays
  planning, uncommitted and unwon; the schema-2 result spends 3 actions against the certified 2 (2 stars by
  `CrystalQuarryProgress.stars(actionsSpent:certified:)`), with no trace. Rationale: the registry's
  `SnapshotMigrationCheck` already consumes the envelope, and the X gate's AppModelTests need registered examples for a
  schema above 1 (memory schema-examples-before-x-gate).
- **R4 — Release exclusion.** Decision: no new forbidden symbol; `CrystalQuarryGolden` is added to
  `RELEASE_FORBIDDEN` by feature 538 (beside `ErosionPainterGolden`) and `acceptanceScenarios` is already there.
  Rationale: the existing symbol check proves absence; the scenarios are compiled only under
  `DEBUG || VISUALCORE_AUTOMATION`.
- **R5 — Identifier list.** Decision: keep `CrystalQuarryControls.identifierNames` (47 names of features 533 … 536 and
  the 4 replay names of feature 537, 51 in all); a new experience test checks the names are unique, that each appears
  once in the panel source as `port.identifier("<name>")` (`failure` exactly twice, on two branches never shown
  together; checked 2026-11-29: every other of the 47 names appears exactly once) and that the prefix is
  `experience.r02-g24.crystal-quarry.`. Rationale: one identifier per shown element keeps lookups unambiguous; the list
  exists, only the in-source and prefix checks are new.
- **R6 — Visibility.** Decision: an app unit test opens the bundled catalog without `-vcCandidates` (not available, no
  tile, not opened) and checks `ExperienceRegistry.candidates` holds the id and `all` does not, as feature 529 did.
