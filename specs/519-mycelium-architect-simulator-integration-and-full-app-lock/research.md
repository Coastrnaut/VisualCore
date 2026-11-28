# Research: R02-G22-09

- **R1 — Interface test pattern.** Decision: follow feature 509 (`BG` namespace, launch arguments, identifiers via
  `port.identifier`, a serial chunk); the namespace is `MYC` (unused by any UI test class or folder; `MA` belongs to Microscopic Aurora, found at implement by agent B) and the chunk key
  `e4` (grepped free in `scripts/release_check.py` on 2026-11-28). Rationale: proven in the release checks; serial
  chunks avoid idle-wait timeouts with live rendering. Alternatives: parallel clones (rejected: the oscilloscope lesson
  of feature 066).
- **R2 — Driving a win through the interface.** Decision: the interface test cannot import the Core, so level 1's
  certified plan (read from `docs/games/mycelium-architect/levels/001.witness.json`: `{seed: 2}`, then `{run: {}}`;
  budget 9; four sites; tutorial) is fixed in `MYCSupport` and asserted equal to the Core by an app unit test. The test
  presses `direction-plus` (each press retried until the `direction` value moves) until the value reads "direction
  east, 3 of 8" (presentation only, no action spent), taps `seed` and counts it only when the `actions` text moves from
  9 to 8 actions left (never a second press once it does: a second seed in the same direction would be refused); then
  taps `run`, which spends no action. Rationale: no test-only hooks; the constants are checked. Alternatives: tapping
  the root on the canvas (rejected: depends on the camera's projection) or a debug argument that solves the level
  (rejected: it bypasses the controls under test).
- **R3 — Stored examples.** Decision: the `schemaExample(version:)` envelope of `BinaryGardensSchemaExamples` (payload
  of that schema, migrated and restored for the expected digest), seed 2_519. The schema-1 play places a nutrient on
  the site at column 6, row 1 (a legal non-certified action, proven accepted by the host test), so it stays playing and
  unwon; the schema-2 result spends 2 actions against the certified 1 (2 stars by feature 515's rule). Rationale: the
  registry's `SnapshotMigrationCheck` already consumes the envelope, and the X gate's AppModelTests need registered
  examples for a schema above 1 (memory schema-examples-before-x-gate).
- **R4 — Release exclusion.** Decision: no new forbidden symbol; `MyceliumArchitectGolden` was added to
  `RELEASE_FORBIDDEN` by feature 518 and `acceptanceScenarios` is already there. Rationale: the existing symbol check
  proves absence; the scenarios are compiled only under `DEBUG || VISUALCORE_AUTOMATION`.
- **R5 — Identifier list.** Decision: keep `MyceliumArchitectControls.identifierNames` (55 names, features 513 … 517) and add `explanation` (56), since
  the failure explanation shared `failure` with the failure line (found at implement, as feature 509 found it);
  a new experience test checks the names are unique, that each appears exactly once as `port.identifier("<name>")` in
  the panel source and that the prefix is `experience.r02-g22.mycelium-architect.`. Rationale: one identifier per
  element keeps lookups unambiguous; the list exists, only the once-in-source and prefix checks are new.
- **R6 — Visibility.** Decision: an app unit test opens the bundled catalog without `-vcCandidates` (not available, no
  tile, not opened) and checks `ExperienceRegistry.candidates` holds the id and `all` does not, as feature 509 did.
