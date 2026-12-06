# Tasks: R03-G07-08 — Bessel Fountain: Persistence, privacy and offline paid completion

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/persistence.md](contracts/persistence.md), [quickstart.md](quickstart.md)

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G07-08 --name <check> -- <command>`, with
  relative paths only and a new name for each run.
- **Commits:** commit after each task with explicit paths and no trailers; `prepush_scan.py` before every push.
- **Order:** tests before the code they prove; agents draft both against the contract in parallel.
- **Ownership (no overlaps, plan.md §Project structure):**
  - The lead owns `Packages/VisualCore/Sources/VisualCoreExperience/PuzzleSave.swift` (L1),
    `Packages/ExperiencesRound03/Package.swift`, the API baseline, the stills under
    `docs/apps/bessel-fountain/stills-persistence/`, the pinned save digests (set after two agreeing host runs), the
    documents, every run and every commit.
  - Agent B drafts `Packages/VisualCore/Tests/VisualCoreExperienceTests/PuzzleSaveLimitTests.swift` (new).
  - Agent C drafts `Core/BesselFountainSolutions.swift` and the `Core/BesselFountainPlay.swift` restore and
    status-parser edit.
  - Agent D drafts `Scene/BesselFountainSave.swift` and `Scene/BesselFountainExperienceCore.swift`.
  - Agent E drafts `CoreTests/BesselFountainSolutionsTests.swift`, `CoreTests/BesselFountainPlayRestoreTests.swift`
    and `CoreTests/BesselFountainPrivacyAuditTests.swift`.
  - Agent F drafts `SceneTests/BesselFountainSaveTests.swift`, `SceneTests/BesselFountainExperienceCoreTests.swift` and
    `SceneTests/Fixtures/save-fixtures.json`.
  - Agent G drafts `ExperienceTests/BesselFountainPersistenceStillTests.swift`.
  - Agents draft in the scratchpad only; they never build, test or commit. The lead installs and retests every draft.
- **Fixtures and seeds:** the R03-G07-03 catalog and its witnesses; the R03-G07-07 progress fixtures
  (`CoreTests/Fixtures/progress-fixtures.json`); fixed JSON save fixtures. The models read no random source. Still
  levels: bf-081 (mid-level, first 3 witness steps), bf-041 (watching).
- **Tags:** [device] tasks wait for ImplementationLock-100. There are no [owner] tasks.
- **Paths:** shared files are under `Packages/VisualCore/`; `Core`, `CoreTests`, `Scene`, `SceneTests`, `Experience`
  and `ExperienceTests` are under `Packages/ExperiencesRound03/BesselFountain/`.

## Phase 1: Setup

- [X] T-R03G0708-001 Baseline: ExperiencesRound03 and VisualCore at R03-G07-07's recorded tests (its record commit
  4e8250a7a); do not rerun on an unchanged commit. Re-read research §0. Expected: `git diff 4e8250a7a..HEAD --
  Packages` is empty. — Verified 2026-12-06: 2026-12-06: git diff 4e8250a7a..HEAD -- Packages empty; R03-G07-07 record 4e8250a7a is the baseline
- [X] T-R03G0708-002 (lead) `Packages/ExperiencesRound03/Package.swift`: `BesselFountainScene` +
  `VisualCorePersistence`; `BesselFountainCoreTests` + `VisualCoreTestSupport` and `VisualCoreExperience`;
  `BesselFountainSceneTests` + `VisualCorePersistence`. Expected: `--name host-build` (`swift build --build-tests
  --package-path Packages/ExperiencesRound03`) exit 0. — Verified 2026-12-06: 2026-12-06 run-check host-build exit=0 (.autonomy/migration/checks/R03-G07-08.host-build.json)

## Phase 2: Foundational (shared L1; blocks the Fountain save)

- [X] T-R03G0708-003 [P] (agent B) `Packages/VisualCore/Tests/VisualCoreExperienceTests/PuzzleSaveLimitTests.swift`
  (write first): a test game that declares nothing has `PuzzleSave.maxBytes` 65,536 (65,537 raw bytes `tooLarge`
  before parsing, a 65,536-byte payload parsed); a test game declaring 131,072 accepts a well-formed 70,000-byte save
  and refuses 131,073 raw bytes `tooLarge` before parsing; the refusal code is `<prefix>.save.tooLarge` for both. — Verified 2026-12-06: 2026-12-06 agent B's 6 tests installed; run-check shared-host exit=0 (PuzzleSaveLimitTests passed, 79 tests in 4 suites)
- [X] T-R03G0708-004 (lead) `Packages/VisualCore/Sources/VisualCoreExperience/PuzzleSave.swift` per
  contracts/persistence.md: `PuzzleGame` gains `static var maxSaveBytes: Int { get }`, a protocol extension returns
  65,536, `PuzzleSave.maxBytes` returns `Game.maxSaveBytes`; `///` docs and the file header updated. — Verified 2026-12-06: 2026-12-06 L1 in PuzzleSave.swift; run-check shared-host exit=0
- [X] T-R03G0708-005 (lead) Install B; `--name shared-host` (`swift test --package-path Packages/VisualCore --filter
  'PuzzleSaveLimitTests|PuzzleSaveTests|PuzzleSavePartsTests|PuzzleSessionTests'`); `check_public_api.py --update`,
  then `--name api-baseline` and `--name api-documented` (with `--sources Packages/VisualCore/Sources`). — Verified 2026-12-06: 2026-12-06 run-checks shared-host, api-baseline, api-documented exit=0 (6247 declarations, 0 undocumented)
- [X] T-R03G0708-006 (lead) The six earlier games unchanged: `--name earlier-a` (`swift test --package-path
  Packages/ExperiencesRound03 --filter '(HarmonicHelix|RippleClockwork|PrismSymphony)(Save|ExperienceCore)Tests'`)
  and `--name earlier-b` (`'(HarmonicArchipelago|ColorAlchemySpires|GradientLocksmith)(Save|ExperienceCore)Tests'`):
  every save fixture, pinned digest, refusal code and the 65,537-byte `tooLarge` case as before; no test file changes. — Verified 2026-12-06: 2026-12-06 run-checks earlier-a exit=0 (28+21 tests) and earlier-b exit=0 (34+31 tests); no earlier test file changed

## Phase 3: US1 — Come back to the same fountain (P1) 🎯 MVP

**Goal**: save and restore give the same digest. **Independent test**: 12 states round-trip.

- [X] T-R03G0708-007 [P] [US1] (agent E) `CoreTests/BesselFountainPlayRestoreTests.swift` (write first): the play
  restore accepts the 12 play states of US1 (built from witnesses and the named steps of research D10) and refuses
  counterexample 1 (bf-002 claimed `solved` at its start setting: `statusMismatch`) and counterexample 2 (bf-084's
  fixed slot 2 at level 0, and its levels at Σ |level| = 7 over pump 6 with each within ±2: `invalidPlay`), a wrong
  term count, an amplitude slot at another mode, a full slot's mode outside its list, a level of ±(L + 1), moves above
  the budget, a negative tick, another level's fingerprint, and a blocked status with every move spent
  (`statusMismatch`); accepts a level of exactly ±L and Σ |level| = P where a level allows it, and every setting of
  bf-081 and bf-084 reached by stepping one adjustable dial; `FountainStatus(canonicalText:)` inverts `canonicalText`
  for every case and refuses "blocked crownUnmet 03", "blocked lidContact -1 2", "Solved" and "failed bored"; a
  restored play's next action at a lower tick is refused `staleTick`; undo right after a restore is refused
  `nothingToUndo`. — Verified 2026-12-06: 2026-12-06 run-checks fountain-host and fountain-host-2 exit=0 (42 core + 35 scene tests; pins 24/24, placeholders 0)
- [X] T-R03G0708-008 [P] [US1] (agent C) `Core/BesselFountainPlay.swift`: `public static func
  restoreCheck(level:state:) -> PlayRestoreCheck` and `public init?(level:restoring:)` per research D3 (fingerprint;
  "one term per slot"; a fixed slot at its start term; an amplitude slot at its start mode; a full slot's mode in its
  list; "every level in −L … L"; "Σ |level| ≤ P"; `PlayRestoreCheck.countersInRange`; the status through
  `PlayRestoreCheck.status(_:playing:committed:)`; `invalidPlay` before `statusMismatch`; an empty history);
  `public init?(canonicalText:)` on `FountainStatus`, the exact inverse, with `CurriculumText.canonicalInteger`. Every
  existing Play test stays green. — Verified 2026-12-06: 2026-12-06 run-checks fountain-host and fountain-host-2 exit=0 (42 core + 35 scene tests; pins 24/24, placeholders 0)
- [X] T-R03G0708-009 [P] [US1] (agent F) `SceneTests/BesselFountainSaveTests.swift` and
  `SceneTests/Fixtures/save-fixtures.json` (write first): the 12 saved states of research D10 encode canonically
  (sorted keys, exactly `kept`, `level`, `play`, `progress`, `settings`; `play` exactly `aided`, `lastTick`,
  `movesSpent`, `setting`, `status`; `setting` as `[mode, level]` pairs in slot order), decode equal, re-encode byte
  for byte; the lid-contact state is found by the rule of spec Session Q3 and printed `PROBE lid-state <id> <steps>`;
  digests printed `PROBE save-digest <name> <hex>` and pinned after two agreeing runs. — Verified 2026-12-06: 2026-12-06 run-checks fountain-host and fountain-host-2 exit=0 (42 core + 35 scene tests; pins 24/24, placeholders 0)
- [X] T-R03G0708-010 [P] [US1] (agent D) `Scene/BesselFountainSave.swift` per contract and data-model:
  `FountainCodes` ("r03-g07"), `FountainSaveRefusal`, `FountainCatalogCache` on `BundledCatalogCache`,
  `BesselFountainGame: PuzzleSessionGame` (`maxSaveBytes` 131,072; play keys "aided, lastTick, movesSpent, setting,
  status"; a setting that is not an array of two-integer arrays `damaged`; a non-string status `damaged`, unknown text
  `invalidPlay`, then `restoreCheck` through `PuzzleSaveRefusal.check`; `perform` maps the play's refusal to its
  `FountainRejectReason` raw value), `BesselFountainSave = PuzzleSave<BesselFountainGame>`, `FountainWatching`. — Verified 2026-12-06: 2026-12-06 run-checks fountain-host and fountain-host-2 exit=0 (42 core + 35 scene tests; pins 24/24, placeholders 0)
- [X] T-R03G0708-011 [P] [US1] (agent F) `SceneTests/BesselFountainExperienceCoreTests.swift` (write first):
  `ExperienceConformance.run` on seeds 1 … 3; 12 snapshot → restore → same digest; restore twice → same digest; reset
  equals a fresh prepare; settings changes leave the digest unchanged (FR-R03G0708-004); `level.open` of a locked
  level gives `r03-g07.locked`, 2.5 gives `r03-g07.not-whole`, digest unchanged (FR-R03G0708-008); `fountain.step`
  of bf-084's fixed slot 2 gives `r03-g07.fixedSlot`, the mode dial of bf-001's amplitude slot 0
  `r03-g07.modeLocked`, direction 0 `r03-g07.badDirection`, slot 3 on bf-001 `r03-g07.unknownControl`; three
  `hint.next`, snapshot, restore, solve → the level is not unaided; `hint.next` at level 3 accepted and capped;
  `controls` lists the 12 ids of research D6 in order. — Verified 2026-12-06: 2026-12-06 run-checks fountain-host and fountain-host-2 exit=0 (42 core + 35 scene tests; pins 24/24, placeholders 0)
- [X] T-R03G0708-012 [US1] (agent D) `Scene/BesselFountainExperienceCore.swift`: a `PuzzleExperienceCore` with
  `digestDomain` "r03-g07.bessel-fountain.v2", `schemaVersion` 2, `gameControls` (`fountain.step [slot 0…3, dial
  0…1, direction -1…1]`), `playAction` with canonical control ids (`BesselFountainAction.controlID(slot:dial:)`),
  `displayName` "Bessel Fountain", `firstLevelID` "bf-001", `qualityTiers` 4 with its own `qualityTier` and
  `setQualityTier(_:)`. — Verified 2026-12-06: 2026-12-06 run-checks fountain-host and fountain-host-2 exit=0 (42 core + 35 scene tests; pins 24/24, placeholders 0)

## Phase 4: US2 — Old saves still open (P1)

**Goal**: schema 1 progress migrates; newer and damaged saves are refused. **Independent test**: 6 migrations.

- [X] T-R03G0708-013 [P] [US2] (agent F, in `SceneTests/BesselFountainSaveTests.swift`): the 6 R03-G07-07 progress
  fixtures (copied into the `migrations` section of `save-fixtures.json`) migrate to schema 2 with every solved,
  unaided, card and tutorial fact kept, level = `last` or bf-001 at its start setting, unaided, default settings, no
  kept solutions; a damaged progress fails the step; a schema 3 save is refused as newer; ≥ 10 malformed saves (one
  per refusal case, plus 131,073 bytes, an extra key, a missing key, a locked level, bad settings, an unknown status
  text, a non-string status, a setting that is not an array of two-integer arrays) give their refusals. — Verified 2026-12-06: 2026-12-06 run-checks fountain-host and fountain-host-2 exit=0 (42 core + 35 scene tests; pins 24/24, placeholders 0)
- [X] T-R03G0708-014 [US2] (agent D, in `Scene/BesselFountainSave.swift`) the 1 → 2 step through the shared
  `PuzzleSave.migrateOneToTwo` per research D5 (no game code expected); a progress failing `FountainProgress.decode`
  fails the step. — Verified 2026-12-06: 2026-12-06 run-checks fountain-host and fountain-host-2 exit=0 (42 core + 35 scene tests; pins 24/24, placeholders 0)

## Phase 5: US4 — Complete the game offline (P1)

**Goal**: 100 of 100 levels solve through the core with bundled data. **Independent test**: the witness run.

- [X] T-R03G0708-015 [US4] (agent F, in `SceneTests/BesselFountainExperienceCoreTests.swift`): play the 100 catalog
  witnesses through the core (`level.open`, each witness triple as `fountain.step [slot, dial, direction]` with dial
  mode 0 and level 1, then `play.commit`); 100 solved, 100 kept, reconcile drops 0, the final save round-trips; the
  largest honest save of research D8 is above 65,536 and at most 131,072 bytes and round-trips; print `PROBE
  offline-completion 100/100 bytes=<n> ms=<m>` and `PROBE worst-case-save bytes=<n>` (SC-R03G0708-006: timing printed,
  never asserted on CI). — Verified 2026-12-06: 2026-12-06 run-checks fountain-host and fountain-host-2 exit=0 (42 core + 35 scene tests; pins 24/24, placeholders 0); PROBE offline-completion 100/100 bytes=48678; PROBE worst-case-save bytes=68831 (> 65,536, ≤ 131,072: L1 kept)

## Phase 6: US5 — Nothing leaves the device (P1)

**Goal**: the save holds game facts only; the sources use no forbidden interface. **Independent test**: the audit.

- [X] T-R03G0708-016 [P] [US5] (agent E) `CoreTests/BesselFountainPrivacyAuditTests.swift`: every `.swift` file
  under `Core`, `Scene`, `Experience` (from `#filePath`) gives 0 findings through `SourcePrivacyAudit`; a seeded
  string built by concatenation gives its findings; the save form's keys are exactly the five (no time, identifier or
  locale); print `PROBE privacy-audit files=<n> findings=0`. — Verified 2026-12-06: 2026-12-06 run-checks fountain-host and fountain-host-2 exit=0 (42 core + 35 scene tests; pins 24/24, placeholders 0)

## Phase 7: US3 — Kept solutions and watching (P2)

**Goal**: best solutions kept and watchable. **Independent test**: keep rule, reconciliation, watching.

- [X] T-R03G0708-017 [P] [US3] (agent E) `CoreTests/BesselFountainSolutionsTests.swift` (write first): Fountain's
  trace (step, undo, redo, restart, blocked-commit cases) replays to a solve; the keep rule on bf-021 (a 5-move solve,
  then 3 keeps 3; a later 4 keeps 3; a tie keeps the older); counterexample 3 (bf-041's witness kept for bf-001)
  dropped with count 1, the level stays solved; > 64 actions dropped; kept actions encode as the action's own JSON
  (`{"step":{"control":"slot.0.level","dial":"level","direction":1,"slot":0,"tick":1}}`,
  `{"commit":{"control":"commit","tick":2}}`); `commit(tick:)` gives the canonical control; 100 of 100 witnesses
  verify. — Verified 2026-12-06: 2026-12-06 run-checks fountain-host and fountain-host-2 exit=0 (42 core + 35 scene tests; pins 24/24, placeholders 0)
- [X] T-R03G0708-018 [P] [US3] (agent C) `Core/BesselFountainSolutions.swift` per contract and research D2:
  `BesselFountainAction: TraceableAction`, `FountainKeptSolution`, `FountainTrace`, `FountainSolutions`
  (`verifies` and `reconcile` through `KeptSolutions`). — Verified 2026-12-06: 2026-12-06 run-checks fountain-host and fountain-host-2 exit=0 (42 core + 35 scene tests; pins 24/24, placeholders 0)
- [X] T-R03G0708-019 [US3] (agent F, in `SceneTests/BesselFountainExperienceCoreTests.swift`): watching bf-001,
  bf-041, bf-084: `watchText` "Step p of n" each step, ends solved, `r03-g07.watch-end` past the end,
  `r03-g07.watching` for a play action and for `hint.next`, `r03-g07.no-solution` without one; stop restores the
  digest exactly (SC-R03G0708-007). — Verified 2026-12-06: 2026-12-06 run-checks fountain-host and fountain-host-2 exit=0 (42 core + 35 scene tests; pins 24/24, placeholders 0)

## Phase 8: Simulator evidence and stills

- [X] T-R03G0708-020 (agent G) `ExperienceTests/BesselFountainPersistenceStillTests.swift` per research D10: bf-081
  after its first 3 witness steps before save and after restore equal byte for byte (fingerprints equal first); bf-041
  watching last step equals the solved witness frame; the highest tier, the authored first view, 390 × 844, frame time
  0, no selection or preview, celebration factor 1, clues off; stills written when `VC_WRITE_STILLS` is set
  (persist-bf081-before.png, persist-bf081-after.png, persist-bf041-witness.png, persist-bf041-watch-last.png),
  SHA-256 printed; every host destroyed with no leaked GPU object. — Verified 2026-12-06: 2026-12-06 run-checks persist-27 and persist-26 exit=0 (BesselFountainPersistenceStillTests 2/2; bf-081 before = after, bf-041 watch-last = witness, byte-equal)
- [X] T-R03G0708-021 (lead) Fountain host run (`--name fountain-host`, twice for the pins, filter
  `'BesselFountain(Solutions|PlayRestore|PrivacyAudit|Play|Save|ExperienceCore)Tests'`); simulator runs of the
  Fountain suites plus the still test on sim-27.2 (`--name persist-27`) and sim-26.5 (`--name persist-26`); save
  digests equal the host's; stills into `docs/apps/bessel-fountain/stills-persistence/ios27` and `ios26` with
  SHA256SUMS; `--name stills-compare` (SC-R03G0708-008). — Verified 2026-12-06: 2026-12-06 run-checks fountain-host, fountain-host-2, persist-27, persist-26 exit=0 (62 tests per simulator; 24 save and state digests equal to the host's on both); stills-compare exit=0 (ios27 = ios26, SHA256SUMS)
- [ ] T-R03G0708-022 [device] After ImplementationLock-100, on D1–D3: real termination and relaunch mid-level,
  airplane-mode play to level 100 (evidence ids D1-R03G0708-relaunch, D2-R03G0708-relaunch, D3-R03G0708-relaunch,
  D1…D3-R03G0708-offline). Do not update D3 from iPadOS 26.5.

## Phase 9: Polish and evidence

- [X] T-R03G0708-023 Run `--name ci-local-a -- swift test --package-path Packages/ExperiencesRound03 --filter
  'BesselFountain|GradientLocksmith|ColorAlchemySpires|HarmonicArchipelago'` (CI half a) and `--name ci-local-b`
  (`'HarmonicHelix|PrismSymphony|RippleClockwork'`), and `--name vc-host -- swift test --package-path
  Packages/VisualCore`; the earlier games' privacy audits stay at 0 (SC-R03G0708-005). — Verified 2026-12-06: 2026-12-06 run-checks ci-local-a, ci-local-b and vc-host exit=0 (no failure; privacy audits findings=0)
- [X] T-R03G0708-024 VisualCore changed: the reference regression in two chunks (`--name reference-1`,
  `--name reference-2`). — Verified 2026-12-06: 2026-12-06 run-checks reference-1 and reference-2 exit=0 (seven-step ProjectM reference regression)
- [X] T-R03G0708-025 Docs: README R03-G07 row (with the record), VisualCore README (`PuzzleGame.maxSaveBytes`),
  `docs/automatedtesting.md` (Fountain persistence suites, the per-game limit and its unchanged-boundary proof); then
  `--name docs` (`validate_docs.py`). — Verified 2026-12-06: 2026-12-06 VisualCore README (PuzzleGame.maxSaveBytes) and docs/automatedtesting.md updated; run-check docs exit=0; README R03-G07 row with the record
- [X] T-R03G0708-026 Run the script tests on their own: `--name script-tests`. — Verified 2026-12-06: 2026-12-06 run-check script-tests exit=0 (ledger tree unchanged)
- [X] T-R03G0708-027 Run `/speckit-converge` and `/speckit-implement` until nothing is appended. Then run
  `build_catalog.py --check` last (`--name catalog`), seal, record, update the README and push. — Verified 2026-12-06: 2026-12-06 converge round 1 appended T-028 (done, fountain-host-3 exit=0); round 2 appended nothing; run-check catalog exit=0 (last)

## Dependencies

- T-001 → T-002 → everything else. T-003 and T-004 (parallel) → T-005 → T-006.
- T-005 → T-010 (the Fountain game declares `maxSaveBytes`). T-007 and T-008 (parallel) → T-010 → T-012; T-017 and
  T-018 (parallel) feed T-010's `verifies` and `reconcile`.
- US1 (T-007 … T-012) → US2 (T-013, T-014) → US4 (T-015) → US5 (T-016) → US3 (T-017 … T-019) for the lead's runs;
  agents draft all of them at once.
- T-012 → T-020 → T-021. T-021 → T-023 … T-027.

## Parallel execution

- Round 1 (agents, all at once): B (L1 tests); C, E (Fountain core and its tests); D, F (scene and its tests);
  G (stills test). The lead writes L1 meanwhile.
- Lead: installs each draft, runs, pins, ticks with run-check evidence, commits.

## Implementation strategy

MVP is US1 (save and restore with equal digests); US2 and US4 are needed for the record; US3 and US5 complete it.
Every story is proven by its host suite before the simulator runs; stills come last.

## Phase 10: Convergence

- [X] T-R03G0708-028 Correct the `///` doc of `BesselFountainGame.maxSaveBytes` in
  `Packages/ExperiencesRound03/BesselFountain/Scene/BesselFountainSave.swift`: the largest honest save is measured at
  68,831 bytes (`PROBE worst-case-save bytes=68831`, 801 kept actions), not "near 73 KB" (research D8's estimate);
  then `--name fountain-host-3` exit 0 per SC-R03G0708-006 (partial) — Verified 2026-12-06: 2026-12-06 doc corrected to the measured 68,831 bytes; run-check fountain-host-3 exit=0 (PROBE worst-case-save bytes=68831)
