# Tasks: R03-G06-08 — Gradient Locksmith: Persistence, privacy and offline paid completion

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/persistence.md](contracts/persistence.md), [quickstart.md](quickstart.md)

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G06-08 --name <check> -- <command>`, with
  relative paths only and a new name for each run.
- **Commits:** commit after each task with explicit paths and no trailers; `prepush_scan.py` before every push.
- **Order:** tests before the code they prove; agents draft both against the contract in parallel.
- **Ownership (no overlaps, plan.md §Project structure):**
  - The lead owns `Packages/ExperiencesRound03/Package.swift`, the API baseline, the package manifests of the five
    adopting games, the stills under `docs/apps/gradient-locksmith/stills-persistence/`, the pinned save digests (set
    after two agreeing host runs), the documents, every run and every commit.
  - Agent A drafts `VisualCoreSimulation/BundledCatalogCache.swift` (new).
  - Agent B drafts `VisualCoreSimulationTests/BundledCatalogCacheTests.swift` (new).
  - Agent C edits the catalog caches in `HarmonicHelix/Scene/HarmonicHelixSave.swift`,
    `RippleClockwork/Scene/RippleClockworkSave.swift` and `PrismSymphony/Scene/PrismSymphonySave.swift`.
  - Agent D edits the catalog caches in `HarmonicArchipelago/Scene/HarmonicArchipelagoSave.swift` and
    `ColorAlchemySpires/Scene/ColorAlchemySpiresSave.swift`.
  - Agent E drafts `Core/GradientLocksmithSolutions.swift` and the `Core/GradientLocksmithPlay.swift` restore and
    status-parser edit.
  - Agent F drafts `Scene/GradientLocksmithSave.swift` and `Scene/GradientLocksmithExperienceCore.swift`.
  - Agent G drafts `CoreTests/GradientLocksmithSolutionsTests.swift`,
    `CoreTests/GradientLocksmithPlayRestoreTests.swift` and `CoreTests/GradientLocksmithPrivacyAuditTests.swift`.
  - Agent H drafts `SceneTests/GradientLocksmithSaveTests.swift`,
    `SceneTests/GradientLocksmithExperienceCoreTests.swift` and `SceneTests/Fixtures/save-fixtures.json`.
  - Agent I drafts `ExperienceTests/GradientLocksmithPersistenceStillTests.swift`.
  - Agents draft in the scratchpad only; they never build, test or commit. The lead installs and retests every draft.
- **Fixtures and seeds:** the R03-G06-03 catalog and its witnesses; the R03-G06-07 progress fixtures
  (`CoreTests/Fixtures/progress-fixtures.json`); fixed JSON save fixtures. The models read no random source. Still
  levels: gl-081 (mid-level, first 3 witness turns), gl-041 (watching).
- **Tags:** [device] tasks wait for ImplementationLock-100. There are no [owner] tasks.
- **Paths:** shared files are under `Packages/VisualCore/Sources/` and `Packages/VisualCore/Tests/`; `Core`,
  `CoreTests`, `Scene`, `SceneTests`, `Experience` and `ExperienceTests` are under
  `Packages/ExperiencesRound03/GradientLocksmith/` unless another game is named.

## Phase 1: Setup

- [X] T-R03G0608-001 Baseline: ExperiencesRound03 and VisualCore at R03-G06-07's recorded tests (its record commit
  b3dffb36e); do not rerun on an unchanged commit. Re-read research §0. Expected: `git diff b3dffb36e..HEAD --
  Packages` is empty. — Verified 2026-12-06: 2026-12-06: git diff b3dffb36e..HEAD -- Packages empty; R03-G06-07 record b3dffb36e is the baseline
- [X] T-R03G0608-002 (lead) `Packages/ExperiencesRound03/Package.swift`: `GradientLocksmithScene` +
  `VisualCorePersistence`; `GradientLocksmithCoreTests` + `VisualCoreTestSupport` and `VisualCoreExperience`;
  `GradientLocksmithSceneTests` + `VisualCorePersistence` (it already has
  `VisualCoreExperience`). Expected: `--name host-build`
  (`swift build --build-tests --package-path Packages/ExperiencesRound03`) exit 0. — Verified 2026-12-06: 2026-12-06: run-check R03-G06-08 host-build exit 0

## Phase 2: Foundational (shared VisualCore lift L1; blocks the adoption and the Locksmith save)

- [X] T-R03G0608-003 [P] (agent B) `Packages/VisualCore/Tests/VisualCoreSimulationTests/BundledCatalogCacheTests.swift`
  (write first): a cache over a counting loader calls it exactly once across three `catalog()` calls and returns the
  same value; a failing loader's typed error is thrown, equal, on every call, and the loader is not retried;
  `level(_:in:level:id:)` finds the first entry with the id, returns nil for an unknown id and for an empty list, and
  resolves a duplicate id to the first. — Verified 2026-12-06: 2026-12-06: run-check R03-G06-08 shared-host exit 0 (6 tests)
- [X] T-R03G0608-004 [P] (agent A) `Sources/VisualCoreSimulation/BundledCatalogCache.swift` (new) per
  contracts/persistence.md: `public struct BundledCatalogCache<Catalog: Sendable, Failure: Error>: Sendable` with
  `init(load:)`, `catalog() throws(Failure)` and `static level(_:in:level:id:)`; `///` docs with cost and range. — Verified 2026-12-06: 2026-12-06: run-check R03-G06-08 shared-host exit 0
- [X] T-R03G0608-005 (lead) Install A and B; `--name shared-host` (`swift test --package-path Packages/VisualCore
  --filter BundledCatalogCacheTests`); `check_public_api.py --update`, then `--name api-baseline` and `--name
  api-documented` (with `--sources Packages/VisualCore/Sources`). — Verified 2026-12-06: 2026-12-06: shared-host, api-baseline (6137 declarations) and api-documented exit 0
- [X] T-R03G0608-006 [P] (agent C) Helix, Ripple and Prism adoption per research D1: in each `Scene/<Game>Save.swift`
  the `<Game>CatalogCache` enum keeps its name and members; `loaded` becomes a `BundledCatalogCache`, `catalog()`
  returns `try loaded.catalog()`, and `level(_:in:)` calls `BundledCatalogCache.level` over `catalog.entries`
  (`id(number:)` unchanged). No test file changes. — Verified 2026-12-06: 2026-12-06: run-check adopt-a exit 0 (Helix, Ripple, Prism suites unchanged)
- [X] T-R03G0608-007 [P] (agent D) Archipelago and Spires adoption: the same edit in
  `HarmonicArchipelago/Scene/HarmonicArchipelagoSave.swift` and `ColorAlchemySpires/Scene/ColorAlchemySpiresSave.swift`.
  No test file changes. — Verified 2026-12-06: 2026-12-06: run-check adopt-b exit 0 (Archipelago, Spires suites unchanged)
- [X] T-R03G0608-008 (lead) The five games unchanged: `--name adopt-a` (`swift test --package-path
  Packages/ExperiencesRound03 --filter 'HarmonicHelix|RippleClockwork|PrismSymphony'`) and `--name adopt-b`
  (`'HarmonicArchipelago|ColorAlchemySpires'`): every save fixture, pinned digest, refusal code and control list as
  before; `check_package_manifest.py --experience <id> --write` for the five games in the same commit, then
  `--name manifest-<game>` without `--write`. — Verified 2026-12-06: 2026-12-06: adopt-a, adopt-b and manifest-helix/ripple/prism/archipelago/spires exit 0

## Phase 3: US1 — Come back to the same lock (P1) 🎯 MVP

**Goal**: save and restore give the same digest. **Independent test**: 12 states round-trip.

- [X] T-R03G0608-009 [P] [US1] (agent G) `CoreTests/GradientLocksmithPlayRestoreTests.swift` (write first): the play
  restore accepts the 12 play states of US1 (built from witnesses and the named turns of research D10) and refuses
  counterexample 1 (gl-002 claimed `solved` at its start offsets: `statusMismatch`) and counterexample 2 (gl-041's
  fixed wheel 0 turned, and its geared wheel 2 one step out of step with wheel 1: `invalidPlay`), a wrong offset
  count, offsets S and −1, moves above the budget, a negative tick, another level's fingerprint, and a blocked status
  with every move spent (`statusMismatch`); accepts offset S − 1 on a free wheel and every offset the drive tree
  reaches on gl-081 and gl-082 (each free wheel turned by k, followers dragged); `LockStatus(canonicalText:)` inverts
  `canonicalText` for every case and refuses "blocked pinUnmet 01 0", "blocked conflict -1 2", "Solved" and "failed
  bored"; a restored play's next action at a lower tick is refused `staleTick`; undo right after a restore is refused
  `nothingToUndo`. — Verified 2026-12-06: 2026-12-06: run-check locksmith-host exit 0 (73 tests; digests pinned after two agreeing runs)
- [X] T-R03G0608-010 [P] [US1] (agent E) `Core/GradientLocksmithPlay.swift`: `public static func
  restoreCheck(level:state:) -> PlayRestoreCheck` and `public init?(level:restoring:)` per research D3 (fingerprint;
  "one offset per wheel, each in 0 … S − 1"; a fixed wheel at its start; a geared wheel g at (start_g + sign(g) ·
  (offset_r − start_r)) mod S for its root r; "0 ≤ movesSpent ≤ budget; lastTick ≥ 0"; status `playing` or exactly
  `committedStatus`; `invalidPlay` before `statusMismatch`; an empty history); `LockStatus.canonicalText` public and
  `public init?(canonicalText:)`, the exact inverse, with `CurriculumText.canonicalInteger`. Every existing Play test
  stays green. — Verified 2026-12-06: 2026-12-06: run-check locksmith-host exit 0 (73 tests; digests pinned after two agreeing runs)
- [X] T-R03G0608-011 [P] [US1] (agent H) `SceneTests/GradientLocksmithSaveTests.swift` and
  `SceneTests/Fixtures/save-fixtures.json` (write first): the 12 saved states of research D10 encode canonically
  (sorted keys, exactly `kept`, `level`, `play`, `progress`, `settings`; `play` exactly `aided`, `lastTick`,
  `movesSpent`, `offsets`, `status`; offsets in wheel order), decode equal, re-encode byte for byte; the conflict state
  is found by the rule of clarification Q3 and its level and turns are printed `PROBE conflict-state <id> <turns>`;
  digests printed `PROBE save-digest <name> <hex>` and pinned after two agreeing runs. — Verified 2026-12-06: 2026-12-06: run-check locksmith-host exit 0 (73 tests; digests pinned after two agreeing runs)
- [X] T-R03G0608-012 [P] [US1] (agent F) `Scene/GradientLocksmithSave.swift` per contract and data-model: `LockCodes`
  ("r03-g06"), `LockSaveRefusal`, `LockCatalogCache` on `BundledCatalogCache`, `GradientLocksmithGame:
  PuzzleSessionGame` (play keys "aided, lastTick, movesSpent, offsets, status"; offsets not an integer array
  `damaged`; a non-string status `damaged`, unknown text `invalidPlay`, then `restoreCheck` through
  `PuzzleSaveRefusal.check`; `perform` maps the play's refusal to its `LockRejectReason` raw value),
  `GradientLocksmithSave = PuzzleSave<GradientLocksmithGame>` ("at most 65,536 bytes" checked before parsing),
  `LockWatching`. — Verified 2026-12-06: 2026-12-06: run-check locksmith-host exit 0 (73 tests; digests pinned after two agreeing runs)
- [X] T-R03G0608-013 [P] [US1] (agent H) `SceneTests/GradientLocksmithExperienceCoreTests.swift` (write first):
  `ExperienceConformance.run` on seeds 1 … 3; 12 snapshot → restore → same digest; restore twice → same digest; reset
  equals a fresh prepare; settings changes leave the digest unchanged (FR-R03G0608-004); `level.open` of a locked level
  gives `r03-g06.locked`, 2.5 gives `r03-g06.not-whole`, digest unchanged (FR-R03G0608-008); `lock.turn` of gl-001's
  wheel 0 gives `r03-g06.fixedWheel`, of gl-041's wheel 2 `r03-g06.gearedWheel`, direction 0 `r03-g06.badDirection`;
  three `hint.next`, snapshot, restore, solve → the level is not unaided; `hint.next` at level 3 accepted and capped;
  `controls` lists the 12 ids of research D6 in order. — Verified 2026-12-06: 2026-12-06: run-check locksmith-host exit 0 (73 tests; digests pinned after two agreeing runs)
- [X] T-R03G0608-014 [US1] (agent F) `Scene/GradientLocksmithExperienceCore.swift`: a `PuzzleExperienceCore` with
  `digestDomain` "r03-g06.gradient-locksmith.v2", `schemaVersion` 2, `gameControls` (`lock.turn [wheel 0…5, direction
  -1…1]`), `playAction` with canonical control ids, `displayName` "Gradient Locksmith", `firstLevelID` "gl-001",
  `qualityTiers` 4 with its own `qualityTier` and `setQualityTier(_:)`. — Verified 2026-12-06: 2026-12-06: run-check locksmith-host exit 0 (73 tests; digests pinned after two agreeing runs)

## Phase 4: US2 — Old saves still open (P1)

**Goal**: schema 1 progress migrates; newer and damaged saves are refused. **Independent test**: 6 migrations.

- [X] T-R03G0608-015 [P] [US2] (agent H, in `SceneTests/GradientLocksmithSaveTests.swift`): the 6 R03-G06-07 progress
  fixtures (copied into the `migrations` section of `save-fixtures.json`) migrate to schema 2 with every solved,
  unaided, card and tutorial fact kept, level = `last` or gl-001 at its start offsets, unaided, default settings, no
  kept solutions; a damaged progress fails the step; a schema 3 save is refused as newer; ≥ 10 malformed saves (one per
  refusal case, plus 65,537 bytes, an extra key, a missing key, a locked level, bad settings, an unknown status text, a
  non-string status, offsets that are not an array of integers) give their refusals. — Verified 2026-12-06: 2026-12-06: run-check locksmith-host exit 0 (73 tests; digests pinned after two agreeing runs)
- [X] T-R03G0608-016 [US2] (agent F, in `Scene/GradientLocksmithSave.swift`) the 1 → 2 step through
  `PuzzleSave.migrateOneToTwo` per research D5; a progress failing `LockProgress.decode` fails the step. — Verified 2026-12-06: 2026-12-06: met by the shared PuzzleSave.migrateOneToTwo (plan I2); locksmith-host exit 0 proves the 6 migrations

## Phase 5: US4 — Complete the game offline (P1)

**Goal**: 100 of 100 levels solve through the core with bundled data. **Independent test**: the witness run.

- [X] T-R03G0608-017 [US4] (agent H, in `SceneTests/GradientLocksmithExperienceCoreTests.swift`): play the 100 catalog
  witnesses through the core (`level.open`, each witness pair as `lock.turn [wheel, direction]`, then `play.commit`);
  100 solved, 100 kept, reconcile drops 0, the final save ≤ 65,536 bytes and round-trips; the largest honest save of
  research D8 fits; print `PROBE offline-completion 100/100 bytes=<n> ms=<m>` and `PROBE worst-case-save bytes=<n>`
  (SC-R03G0608-006: timing printed, never asserted on CI). — Verified 2026-12-06: 2026-12-06: locksmith-host exit 0 (PROBE offline-completion 100/100 bytes=39908; worst-case-save bytes=55500 of 65536)

## Phase 6: US5 — Nothing leaves the device (P1)

**Goal**: the save holds game facts only; the sources use no forbidden interface. **Independent test**: the audit.

- [X] T-R03G0608-018 [P] [US5] (agent G) `CoreTests/GradientLocksmithPrivacyAuditTests.swift`: every `.swift` file
  under `Core`, `Scene`, `Experience` (from `#filePath`) gives 0 findings through `SourcePrivacyAudit`; a seeded string
  built by concatenation gives its findings; the save form's keys are exactly the five (no time, identifier or locale). — Verified 2026-12-06: 2026-12-06: locksmith-host exit 0 (PROBE privacy-audit files=28 findings=0)

## Phase 7: US3 — Kept solutions and watching (P2)

**Goal**: best solutions kept and watchable. **Independent test**: keep rule, reconciliation, watching.

- [X] T-R03G0608-019 [P] [US3] (agent G) `CoreTests/GradientLocksmithSolutionsTests.swift` (write first): Locksmith's
  trace (turn, undo, redo, restart, blocked-commit cases) replays to a solve; the keep rule on gl-021 (a 5-move solve,
  then 3 keeps 3; a later 4 keeps 3; a tie keeps the older); counterexample 3 (gl-041's witness kept for gl-005)
  dropped with count 1, the level stays solved; > 64 actions dropped; kept actions encode as the action's own JSON
  (`{"turn":{"control":"wheel.1","direction":1,"tick":1,"wheel":1}}`, `{"commit":{"control":"commit","tick":2}}`);
  `commit(tick:)` gives the canonical control; 100 of 100 witnesses verify. — Verified 2026-12-06: 2026-12-06: run-check locksmith-host exit 0 (73 tests; digests pinned after two agreeing runs)
- [X] T-R03G0608-020 [P] [US3] (agent E) `Core/GradientLocksmithSolutions.swift` per contract and research D2:
  `GradientLocksmithAction: TraceableAction`, `LockKeptSolution`, `LockTrace`, `LockSolutions` (`verifies` and
  `reconcile` through `KeptSolutions`). — Verified 2026-12-06: 2026-12-06: run-check locksmith-host exit 0 (73 tests; digests pinned after two agreeing runs)
- [X] T-R03G0608-021 [US3] (agent H, in `SceneTests/GradientLocksmithExperienceCoreTests.swift`): watching gl-001,
  gl-041, gl-082: `watchText` "Step p of n" each step, ends solved, `r03-g06.watch-end` past the end,
  `r03-g06.watching` for a play action and for `hint.next`, `r03-g06.no-solution` without one; stop restores the digest
  exactly (SC-R03G0608-007). — Verified 2026-12-06: 2026-12-06: run-check locksmith-host exit 0 (73 tests; digests pinned after two agreeing runs)

## Phase 8: Simulator evidence and stills

- [X] T-R03G0608-022 (agent I) `ExperienceTests/GradientLocksmithPersistenceStillTests.swift` per research D10: gl-081
  after its first 3 witness turns before save and after restore equal byte for byte (fingerprints equal first); gl-041
  watching last step equals the solved witness frame; the highest tier, the authored first view, 390 × 844, beat 0, no
  selection or preview, celebration 0, clues off; stills written when `VC_WRITE_STILLS` is set
  (persist-gl081-before.png, persist-gl081-after.png, persist-gl041-witness.png, persist-gl041-watch-last.png), SHA-256
  printed; every host destroyed with no leaked GPU object. — Verified 2026-12-06: 2026-12-06: persist-27 and persist-26 exit 0 (PersistenceStillTests 2: gl-081 before/after and gl-041 witness/watch-last differing=0)
- [X] T-R03G0608-023 (lead) Locksmith host run (`--name locksmith-host`, twice for the pins, filter
  `'GradientLocksmith(Solutions|PlayRestore|PrivacyAudit|Play|Save|ExperienceCore)Tests'`); simulator runs of the
  Locksmith suites plus the still test on sim-27.2 (`--name persist-27`) and sim-26.5 (`--name persist-26`); save
  digests equal the host's; stills into `docs/apps/gradient-locksmith/stills-persistence/ios27` and `ios26` with
  SHA256SUMS; `--name stills-compare` (SC-R03G0608-008). — Verified 2026-12-06: 2026-12-06: locksmith-host, persist-27, persist-26 exit 0 (save-digest pins equal on host and both runtimes); stills ios27 and ios26 with SHA256SUMS identical across runtimes; stills-compare exit 0
- [ ] T-R03G0608-024 [device] After ImplementationLock-100, on D1–D3: real termination and relaunch mid-level,
  airplane-mode play to level 100 (evidence ids D1-R03G0608-relaunch, D2-…, D3-…). Do not update D3 from iPadOS 26.5.

## Phase 9: Polish and evidence

- [X] T-R03G0608-025 Run `--name ci-local-a -- swift test --package-path Packages/ExperiencesRound03 --filter
  GradientLocksmith` and `--name vc-host -- swift test --package-path Packages/VisualCore`; the other games' suites,
  including their privacy audits at 0 (SC-R03G0608-005), are the adopt-a and adopt-b runs of T-008. — Verified 2026-12-06: 2026-12-06: ci-local-a and vc-host exit 0; the other games' suites and audits are adopt-a and adopt-b (exit 0)
- [X] T-R03G0608-026 VisualCore changed: the reference regression in two chunks (`--name reference-1`,
  `--name reference-2`). — Verified 2026-12-06: 2026-12-06: reference-1 and reference-2 exit 0 (the seven-step ProjectM reference regression)
- [X] T-R03G0608-027 Docs: README R03-G06 row (with the record), VisualCore README (`BundledCatalogCache`),
  `docs/automatedtesting.md` (Locksmith persistence suites, the lift's unchanged-bytes proof); then `--name docs`
  (`validate_docs.py`). — Verified 2026-12-06: 2026-12-06: VisualCore README (BundledCatalogCache) and docs/automatedtesting.md updated; docs exit 0; the README R03-G06 row is updated with the record
- [X] T-R03G0608-028 Run the script tests on their own: `--name script-tests`. — Verified 2026-12-06: 2026-12-06: script-tests exit 0 (run alone)
- [X] T-R03G0608-029 Run `/speckit-converge` and `/speckit-implement` until nothing is appended. Then run
  `build_catalog.py --check` last (`--name catalog`), seal, record, update the README and push. — Verified 2026-12-06: 2026-12-06: converge round 1 appended T-030, T-031 (done); round 2 appended nothing (copy check: shapes only); catalog check exit 0 (last); sealed and recorded pass

## Dependencies

- T-001 → T-002 → everything else. T-003 and T-004 (parallel) → T-005 → T-006 and T-007 (parallel) → T-008.
- T-005 → T-012 (the Locksmith cache uses L1). T-009 and T-010 (parallel) → T-012 → T-014; T-019 and T-020
  (parallel) feed T-012's `verifies` and `reconcile`.
- US1 (T-009 … T-014) → US2 (T-015, T-016) → US4 (T-017) → US5 (T-018) → US3 (T-019 … T-021) for the lead's runs;
  agents draft all of them at once.
- T-014 → T-022 → T-023. T-023 → T-025 … T-029.

## Parallel execution

- Round 1 (agents): A, B (L1); E, G (Locksmith core and its tests); F, H (scene and its tests); I (stills test).
- Round 2 (agents, after T-005): C, D (adoption).
- Lead: installs each round, runs, pins, ticks with run-check evidence, commits.

## Implementation strategy

MVP is US1 (save and restore with equal digests); US2 and US4 are needed for the record; US3 and US5 complete it.
Every story is proven by its host suite before the simulator runs; stills come last.

## Phase 10: Convergence

Converge round 1 (2026-12-06). Found by assessing the code against the spec, plan and tasks (every requirement has
host and simulator evidence: locksmith-host, persist-27, persist-26, stills-compare), plus the round-three copy check
(`clones_g0608.py`, eight normalised lines, name and identifier modes) over the new Locksmith Save, ExperienceCore,
Solutions and Play files and the five earlier games. The Save and Solutions spans are the delegations, case tables and
closure arguments research D1 classes as shapes; the Play spans before line 330 are R03-G06-01 code outside this scope.
One logic copy remains: the restore check's counter range and status verdict.

- [X] T-R03G0608-030 (agent J) Lift the restore verdict's shared rules into
  `Packages/VisualCore/Sources/VisualCoreSimulation/PlayRestoreCheck.swift`: `static func countersInRange(movesSpent:
  budget:lastTick:) -> Bool` (0 ≤ moves spent ≤ budget and last tick ≥ 0) and `static func status<Status: Equatable>(_
  stored: Status, playing: Status, committed: () -> Status) -> PlayRestoreCheck` (`valid` for `playing` without
  calling `committed`, `valid` when equal to it, else `statusMismatch`); tests in
  `Packages/VisualCore/Tests/VisualCoreSimulationTests/PlayRestoreCheckTests.swift` (bounds 0, budget, budget + 1, −1,
  tick −1; `committed` not called for `playing`); API baseline. Per FR-R03G0608-012 and the owner's reuse ruling of
  2026-12-03 (partial: the verdict is written out in Locksmith, Spires, Archipelago, Prism and Ripple, the counter
  range also in Helix). — Verified 2026-12-06: 2026-12-06: shared-host-2 (PlayRestoreCheckTests 9), api-baseline-2 (6139) and api-documented-2 exit 0
- [X] T-R03G0608-031 (agent K) Adopt T-030 in the `restoreCheck` (Helix: `init?(level:restoring:)`) of
  `GradientLocksmithPlay.swift`, `ColorAlchemySpiresPlay.swift`, `HarmonicArchipelagoPlay.swift`,
  `PrismSymphonyPlay.swift`, `RippleClockworkPlay.swift` and `HarmonicHelixPlay.swift` (counters only), each order of
  checks unchanged; then `adopt-c` (Helix, Ripple, Prism), `adopt-d` (Archipelago, Spires), `locksmith-host-2`, the six
  package manifests rewritten and checked (`manifest-<game>-2`), `vc-host-2`, `api-baseline-2`, `api-documented-2`
  per FR-R03G0608-012 (partial). — Verified 2026-12-06: 2026-12-06: adopt-c, adopt-d, locksmith-host-2, vc-host-2 exit 0; five manifests rewritten, manifest-<game>-2 exit 0 (Locksmith has no package manifest until R03-G06-10's registration); API checks are T-030's
