# Research: R02-G23-09

- **R1 — Interface test pattern.** Decision: follow feature 519 (`MYC` namespace, launch arguments, identifiers via
  `port.identifier`, a serial chunk); the namespace is `ERO` (unused by any UI test class or folder) and the chunk key
  `f4` (grepped free in `scripts/release_check.py` on 2026-11-29). Rationale: proven in the release checks; serial
  chunks avoid idle-wait timeouts with live rendering. Alternatives: parallel clones (rejected: the oscilloscope lesson
  of feature 066).
- **R2 — Driving a win through the interface.** Decision: the interface test cannot import the Core, so level 1's
  certified plan (read from `docs/games/erosion-painter/levels/001.witness.json`: `{spillway: (2, 1)}`, then
  `{run: {}}`; a 6 × 6 board; budget 9; editable cells (2, 1), (4, 1), (5, 1); tutorial) is fixed in `EROSupport` and
  asserted equal to the Core by an app unit test. The cursor starts at (0, 0); the test presses `column-plus` until the
  `column` value starts "column 3 of 6" and `row-plus` until the `row` value starts "row 2 of 6" (each press retried
  until the value moves; presentation only, no action spent), taps `spillway` and counts it only when the `actions` text
  moves from 9 to 8 actions left (never a second press once it does: a second spillway on the same cell would be
  refused); then taps `run`, which spends no action. Rationale: no test-only hooks; the constants are checked.
  Alternatives: tapping the cell on the canvas (rejected: depends on the camera's projection) or a debug argument that
  solves the level (rejected: it bypasses the controls under test).
- **R3 — Stored examples.** Decision: the `schemaExample(version:)` envelope of `MyceliumArchitectSchemaExamples`
  (payload of that schema, migrated and restored for the expected digest), seed 2_529. The schema-1 play raises the
  editable cell at column 4, row 1 (a legal non-certified action, proven accepted by the host test), so it stays playing
  and unwon; the schema-2 result spends 2 actions against the certified 1 (2 stars by feature 525's rule). Rationale:
  the registry's `SnapshotMigrationCheck` already consumes the envelope, and the X gate's AppModelTests need registered
  examples for a schema above 1 (memory schema-examples-before-x-gate).
- **R4 — Release exclusion.** Decision: no new forbidden symbol; `ErosionPainterGolden` was added to
  `RELEASE_FORBIDDEN` by feature 528 and `acceptanceScenarios` is already there. Rationale: the existing symbol check
  proves absence; the scenarios are compiled only under `DEBUG || VISUALCORE_AUTOMATION`.
- **R5 — Identifier list.** Decision: keep `ErosionPainterControls.identifierNames` (55 names, features 523 … 527);
  a new experience test checks the names are unique, that each appears once in the panel source (as
  `port.identifier("<name>")`, or as `name: "<name>"` of a tool button for the four `tool-` names; `failure` exactly
  twice, on the failure line and the explanation, which are never shown together) and that the prefix is
  `experience.r02-g23.erosion-painter.`. Rationale: one identifier per shown element keeps lookups unambiguous; the
  list exists, only the in-source and prefix checks are new.
- **R6 — Visibility.** Decision: an app unit test opens the bundled catalog without `-vcCandidates` (not available, no
  tile, not opened) and checks `ExperienceRegistry.candidates` holds the id and `all` does not, as feature 519 did.
