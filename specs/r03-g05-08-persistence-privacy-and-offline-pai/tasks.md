# Tasks: R03-G05-08 — Color Alchemy Spires: Persistence, privacy and offline paid completion

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/persistence.md](contracts/persistence.md), [quickstart.md](quickstart.md)

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G05-08 --name <check> -- <command>`, with
  relative paths only and a new name for each run.
- **Commits:** commit after each task with explicit paths and no trailers; `prepush_scan.py --range HEAD~1..HEAD`
  after each commit.
- **Order:** tests before the code they prove; agents draft both against the contract in parallel.
- **Ownership (no overlaps, plan.md §Project structure):**
  - The lead owns `Packages/ExperiencesRound03/Package.swift`, the API baseline, the package manifests of Prism,
    Ripple and Archipelago, the stills under `docs/apps/color-alchemy-spires/stills-persistence/`, the pinned save
    digests (set after two agreeing host runs), the documents, every run and every commit.
  - Agent A drafts `VisualCoreExperience/PuzzleExperienceCore.swift` (new), the `PuzzleSaveRefusal.check(_:)` addition
    in `VisualCoreExperience/PuzzleSaveForm.swift`, `VisualCoreSimulation/PlayRestoreCheck.swift` (new) and the
    `verifies` and `reconcile(_:levels:verifies:)` additions in `VisualCoreSimulation/KeptSolutions.swift`.
  - Agent B drafts `VisualCoreExperienceTests/PuzzleExperienceCoreTests.swift`,
    `VisualCoreSimulationTests/KeptSolutionsReplayTests.swift` and
    `VisualCoreSimulationTests/PlayRestoreCheckTests.swift`.
  - Agent C edits Prism's and Ripple's `Core/<Game>Solutions.swift`, `Core/<Game>Play.swift`, `Scene/<Game>Save.swift`
    and `Scene/<Game>ExperienceCore.swift`.
  - Agent D edits the same four files of Harmonic Archipelago.
  - Agent E drafts `Core/ColorAlchemySpiresSolutions.swift` and the `Core/ColorAlchemySpiresPlay.swift` restore,
    commit-rule and status-parser edit.
  - Agent F drafts `Scene/ColorAlchemySpiresSave.swift` and `Scene/ColorAlchemySpiresExperienceCore.swift`.
  - Agent G drafts `CoreTests/ColorAlchemySpiresSolutionsTests.swift`,
    `CoreTests/ColorAlchemySpiresPlayRestoreTests.swift` and `CoreTests/ColorAlchemySpiresPrivacyAuditTests.swift`.
  - Agent H drafts `SceneTests/ColorAlchemySpiresSaveTests.swift`,
    `SceneTests/ColorAlchemySpiresExperienceCoreTests.swift` and `SceneTests/Fixtures/save-fixtures.json`.
  - Agent I drafts `ExperienceTests/ColorAlchemySpiresPersistenceStillTests.swift`.
  - Agents draft in the scratchpad only; they never build, test or commit. The lead installs and retests every draft.
- **Fixtures and seeds:** the R03-G05-02 catalog and its witnesses; the R03-G05-07 progress fixtures
  (`CoreTests/Fixtures/progress-fixtures.json`); fixed JSON save fixtures. The models read no random source. Still
  levels: cas-081 (mid-level, first 3 witness moves), cas-041 (watching).
- **Tags:** [device] tasks wait for ImplementationLock-100. There are no [owner] tasks.
- **Paths:** shared files are under `Packages/VisualCore/Sources/` and `Packages/VisualCore/Tests/`; `Core`,
  `CoreTests`, `Scene`, `SceneTests`, `Experience` and `ExperienceTests` are under
  `Packages/ExperiencesRound03/ColorAlchemySpires/` unless Prism, Ripple or Archipelago is named. Harmonic Helix is
  not touched.

## Phase 1: Setup

- [X] T-R03G0508-001 Baseline: ExperiencesRound03 and VisualCore at R03-G05-07's recorded tests (its record commit
  412a5f52b); do not rerun on an unchanged commit. Re-read research §0. — Verified 2026-12-05: baseline reused:
  R03-G05-07 recorded pass at 412a5f52b, no rerun on that commit; research §0 re-read
- [X] T-R03G0508-002 (lead) `Packages/ExperiencesRound03/Package.swift`: `ColorAlchemySpiresScene` +
  `VisualCorePersistence`; `ColorAlchemySpiresCoreTests` + `VisualCoreTestSupport` and `VisualCoreExperience`;
  `ColorAlchemySpiresSceneTests` + `VisualCorePersistence`. Expected: `--name host-build` (`swift build --build-tests
  --package-path Packages/ExperiencesRound03`) exit 0. — Verified 2026-12-05: host-build exit 0
  (.autonomy/migration/checks/R03-G05-08.host-build.json)

## Phase 2: Foundational (shared VisualCore lifts L1–L3; blocks every story)

- [X] T-R03G0508-003 [P] (agent B) `Packages/VisualCore/Tests/VisualCoreSimulationTests/KeptSolutionsReplayTests.swift`
  and `PlayRestoreCheckTests.swift` (write first), over a test-only action and play: `verifies` is true for a matching
  solution and false for another level id, 0 and 65 actions, an action `apply` refuses, an unsolved end and moves
  unequal to the end's; `reconcile(_:levels:verifies:)` keeps verified solutions in order, drops an unknown level and a
  failing one and counts both, and a duplicate level id in `levels` resolves to the first; `PlayRestoreCheck` has
  exactly `valid`, `invalidPlay`, `statusMismatch`. — Verified 2026-12-05: shared-host exit 0 (PlayRestoreCheckTests 3,
  KeptSolutionsReplayTests 9, PuzzleExperienceCoreTests 9, PuzzleSave and PuzzleSession suites); api-baseline and
  api-documented exit 0
- [X] T-R03G0508-004 [P] (agent B) `Packages/VisualCore/Tests/VisualCoreExperienceTests/PuzzleExperienceCoreTests.swift`
  (write first), over a test-only `PuzzleSessionGame` and core: `controls` is `gameControls` then the eleven tail ids;
  `prepare` on a failing catalog gives "<name> catalog: <error>" and its code; `apply` of 2.5 gives
  `<prefix>.not-whole`; `reset` equals a fresh prepare and keeps the quality tier; snapshot → restore gives the same
  digest; the digest ignores the settings; `PuzzleSaveRefusal.check(.valid)` returns and `.invalidPlay` and
  `.statusMismatch` throw their cases. — Verified 2026-12-05: shared-host exit 0 (PlayRestoreCheckTests 3,
  KeptSolutionsReplayTests 9, PuzzleExperienceCoreTests 9, PuzzleSave and PuzzleSession suites); api-baseline and
  api-documented exit 0
- [X] T-R03G0508-005 [P] (agent A) `Sources/VisualCoreSimulation/PlayRestoreCheck.swift` (new),
  `Sources/VisualCoreSimulation/KeptSolutions.swift` (additions `verifies(_:levelID:fresh:apply:solvedMoves:)`,
  `reconcile(_:levels:verifies:)`), `Sources/VisualCoreExperience/PuzzleSaveForm.swift` (addition
  `PuzzleSaveRefusal.check(_:)`) and `Sources/VisualCoreExperience/PuzzleExperienceCore.swift` (new protocol with the
  default implementations of research D1 L1) per contracts/persistence.md; behaviour identical to the three games'
  current copies; `///` docs. — Verified 2026-12-05: shared-host exit 0 (PlayRestoreCheckTests 3,
  KeptSolutionsReplayTests 9, PuzzleExperienceCoreTests 9, PuzzleSave and PuzzleSession suites); api-baseline and
  api-documented exit 0
- [X] T-R03G0508-006 (lead) Install A and B; `--name shared-host` (`swift test --package-path Packages/VisualCore
  --filter 'PuzzleExperienceCoreTests|KeptSolutionsReplayTests|PlayRestoreCheckTests|PuzzleSave|PuzzleSession'`);
  `check_public_api.py --update`, then `--name api-baseline` and `--name api-documented` (with `--sources
  Packages/VisualCore/Sources`). — Verified 2026-12-05: shared-host exit 0 (PlayRestoreCheckTests 3,
  KeptSolutionsReplayTests 9, PuzzleExperienceCoreTests 9, PuzzleSave and PuzzleSession suites); api-baseline and
  api-documented exit 0
- [X] T-R03G0508-007 [P] (agent C) Prism and Ripple adoption per research D1 in `PrismSymphony/Core/
  PrismSymphonySolutions.swift`, `PrismSymphony/Core/PrismSymphonyPlay.swift`, `PrismSymphony/Scene/
  PrismSymphonySave.swift`, `PrismSymphony/Scene/PrismSymphonyExperienceCore.swift` and the same four Ripple files: the
  cores conform to `PuzzleExperienceCore` and delete the defaulted members; `verifies` and `reconcile` forward to L2;
  `PrismRestoreCheck` and `RippleClockworkPlay.RestoreCheck` become typealiases of `PlayRestoreCheck`;
  `state(from:level:)` calls `PuzzleSaveRefusal.check`. Every public name stays; no test file changes. — Verified
  2026-12-05: adopt-host exit 0 (Prism, Ripple, Archipelago suites with pinned digests, fixtures, codes and control
  lists unchanged); curriculum errors conform to ReasonCodedError; manifest-ripple/prism/archipelago exit 0
- [X] T-R03G0508-008 [P] (agent D) Archipelago adoption, the same edits in `HarmonicArchipelago/Core/
  HarmonicArchipelagoSolutions.swift`, `HarmonicArchipelago/Core/HarmonicArchipelagoPlay.swift`,
  `HarmonicArchipelago/Scene/HarmonicArchipelagoSave.swift` and `HarmonicArchipelago/Scene/
  HarmonicArchipelagoExperienceCore.swift` (`ArchipelagoRestoreCheck` a typealias). No test file changes. — Verified
  2026-12-05: adopt-host exit 0 (Prism, Ripple, Archipelago suites with pinned digests, fixtures, codes and control
  lists unchanged); curriculum errors conform to ReasonCodedError; manifest-ripple/prism/archipelago exit 0
- [X] T-R03G0508-009 (lead) Prism, Ripple and Archipelago unchanged: `--name adopt-host` (`swift test --package-path
  Packages/ExperiencesRound03 --filter 'PrismSymphony|RippleClockwork|HarmonicArchipelago'`: save fixtures, pinned
  digests, codes, control lists); `check_package_manifest.py --experience <id> --write` for r03-g02.ripple-clockwork,
  r03-g03.prism-symphony and r03-g04.harmonic-archipelago in the same commit, then `--name manifest-ripple`,
  `manifest-prism`, `manifest-archipelago` without `--write`; one sim-27.2 pass of their experience suites (`--name
  adopt-sim27`); the API baseline after the adoption. — Verified 2026-12-05: adopt-host exit 0;
  manifest-ripple/prism/archipelago exit 0; API baseline unchanged (api-baseline-2 exit 0); sim-27.2 through each game's
  regression script (adopt-regr-prism, -ripple, -archipelago exit 0: sim27 and memory PASS, golden stills
  byte-identical); the whole-target runs adopt-sim27-* failed only with .readback because memory and presenter suites
  shared a process (testing doc rule)

## Phase 3: US1 — Come back to the same spires (P1) 🎯 MVP

**Goal**: save and restore give the same digest. **Independent test**: 12 states round-trip.

- [X] T-R03G0508-010 [P] [US1] (agent G) `CoreTests/ColorAlchemySpiresPlayRestoreTests.swift` (write first): the play
  restore accepts the 12 play states of US1 and refuses counterexamples 1 and 2 (cas-002 claimed `solved` with a
  wrong-hue stack: `statusMismatch`; a disc on a rock of cas-041 and one disc of a kind more than its count:
  `invalidPlay`), a wrong stack count, a changed fixed spire, a plinth one above the height, an unknown kind, a tray
  that differs from the derived one, moves above the budget, a negative tick, and a blocked status with every move spent
  (`statusMismatch`); accepts a plinth exactly at the height and a kind used exactly at its count;
  `SpireStatus(canonicalText:)` inverts `canonicalText` for every case and refuses "blocked hue 01", "blocked hue -1"
  and "Solved"; a restored play's next action at a lower tick is refused `staleTick`; undo right after a restore is
  refused `nothingToUndo`. — Verified 2026-12-05: spires-host exit 0 (69 tests: Solutions, PlayRestore, PrivacyAudit 28
  files 0 findings, Play, Save, ExperienceCore; 12 digests pinned after two agreeing runs; offline 100/100 at 21,451
  bytes; worst case 29,620 bytes, kept bound 32,332)
- [X] T-R03G0508-011 [P] [US1] (agent E) `Core/ColorAlchemySpiresPlay.swift`: `public static func
  committedStatus(level:stacks:movesSpent:)` (the commit rule, now called by `apply` and the check), `public static func
  restoreCheck(level:state:) -> PlayRestoreCheck` and `public init?(level:restoring:)` per research D3 (fingerprint;
  "one stack per cell; a rock's stack empty; a fixed spire's stack equal to the level's; a plinth's stack 0 … heights
  discs, each a tray kind"; each kind at most its count; tray equal to the derived one; "0 ≤ movesSpent ≤ budget;
  lastTick ≥ 0"; status `playing` or exactly the commit status; `invalidPlay` before `statusMismatch`; empty undo and
  redo); `public init?(canonicalText:)` on `SpireStatus`, the exact inverse, with `CurriculumText.canonicalInteger`.
  Every existing Play test stays green. — Verified 2026-12-05: spires-host exit 0 (69 tests: Solutions, PlayRestore,
  PrivacyAudit 28 files 0 findings, Play, Save, ExperienceCore; 12 digests pinned after two agreeing runs; offline
  100/100 at 21,451 bytes; worst case 29,620 bytes, kept bound 32,332)
- [X] T-R03G0508-012 [P] [US1] (agent H) `SceneTests/ColorAlchemySpiresSaveTests.swift` and
  `SceneTests/Fixtures/save-fixtures.json` (write first): 12 saved states (fresh; mid-level cas-081 after 3 witness
  moves; after a place; after a lift; a two-high stack; out of moves; blocked hue; blocked conflict (each from the first
  catalog level and moves whose commit gives it); solved; all 100 solved; aided by hint level 3; settings changed)
  encode canonically (sorted keys, exactly `kept`, `level`, `play`, `progress`, `settings`; `play` exactly `aided`,
  `lastTick`, `movesSpent`, `stacks`, `status`; stacks bottom to top, never sorted), decode equal, re-encode byte for
  byte; digests printed `PROBE save-digest <name> <hex>` and pinned after two agreeing runs. — Verified 2026-12-05:
  spires-host exit 0 (69 tests: Solutions, PlayRestore, PrivacyAudit 28 files 0 findings, Play, Save, ExperienceCore; 12
  digests pinned after two agreeing runs; offline 100/100 at 21,451 bytes; worst case 29,620 bytes, kept bound 32,332)
- [X] T-R03G0508-013 [P] [US1] (agent F) `Scene/ColorAlchemySpiresSave.swift` per contract and data-model: `SpireCodes`
  ("r03-g05"), `SpireSaveRefusal`, `ColorAlchemySpiresGame: PuzzleSessionGame` (play keys "aided, lastTick, movesSpent,
  stacks, status"; the tray derived with `ColorAlchemySpiresField.trayLeft`, never stored; a non-string status
  `damaged`, unknown text `invalidPlay`, then `restoreCheck` through `PuzzleSaveRefusal.check`), `ColorAlchemySpiresSave
  = PuzzleSave<ColorAlchemySpiresGame>` ("at most 65,536 bytes" checked before parsing), the catalog cache,
  `SpireWatching`. — Verified 2026-12-05: spires-host exit 0 (69 tests: Solutions, PlayRestore, PrivacyAudit 28 files 0
  findings, Play, Save, ExperienceCore; 12 digests pinned after two agreeing runs; offline 100/100 at 21,451 bytes;
  worst case 29,620 bytes, kept bound 32,332)
- [X] T-R03G0508-014 [P] [US1] (agent H) `SceneTests/ColorAlchemySpiresExperienceCoreTests.swift` (write first):
  `ExperienceConformance.run` on seeds 1 … 3; 12 snapshot → restore → same digest; restore twice → same digest; reset
  equals a fresh prepare; settings changes leave the digest unchanged (FR-R03G0508-004); `level.open` of a locked level
  gives `r03-g05.locked`, 2.5 gives `r03-g05.not-whole`, digest unchanged (FR-R03G0508-008); a place on a fixed spire
  gives `r03-g05.fixedSpire` and on an empty tray kind `r03-g05.trayEmpty`; hint level 3, snapshot, restore, solve → the
  level is not unaided; `hint.next` at level 3 accepted and capped; `controls` lists the 13 ids of research D6 in order.
  — Verified 2026-12-05: spires-host exit 0 (69 tests: Solutions, PlayRestore, PrivacyAudit 28 files 0 findings, Play,
  Save, ExperienceCore; 12 digests pinned after two agreeing runs; offline 100/100 at 21,451 bytes; worst case 29,620
  bytes, kept bound 32,332)
- [X] T-R03G0508-015 [US1] (agent F) `Scene/ColorAlchemySpiresExperienceCore.swift`: a `PuzzleExperienceCore` with
  `digestDomain` "r03-g05.color-alchemy-spires.v2", `schemaVersion` 2, `gameControls` (`spire.place [cell 0…35, kind
  0…5]`, `spire.lift [cell 0…35]`), `playAction`, `displayName` "Color Alchemy Spires", `firstLevelID` "cas-001",
  `qualityTiers` 4 with its own `qualityTier` and `setQualityTier(_:)`. — Verified 2026-12-05: spires-host exit 0 (69
  tests: Solutions, PlayRestore, PrivacyAudit 28 files 0 findings, Play, Save, ExperienceCore; 12 digests pinned after
  two agreeing runs; offline 100/100 at 21,451 bytes; worst case 29,620 bytes, kept bound 32,332)

## Phase 4: US2 — Old saves still open (P1)

**Goal**: schema 1 progress migrates; newer and damaged saves are refused. **Independent test**: 6 migrations.

- [X] T-R03G0508-016 [P] [US2] (agent H, in `SceneTests/ColorAlchemySpiresSaveTests.swift`): the 6 R03-G05-07 progress
  fixtures (copied into the `migrations` section of `save-fixtures.json`) migrate to schema 2 with every solved,
  unaided, card and tutorial fact kept, level = `last` or cas-001 at its start stacks, unaided, default settings, no
  kept solutions; a damaged progress fails the step; a schema 3 save is refused as newer; ≥ 10 malformed saves (one per
  refusal case, plus 65,537 bytes, an extra key, a missing key, a locked level, bad settings, an unknown status text, a
  non-string status, a stack that is not an array of integers) give their refusals. — Verified 2026-12-05: spires-host
  exit 0 (69 tests: Solutions, PlayRestore, PrivacyAudit 28 files 0 findings, Play, Save, ExperienceCore; 12 digests
  pinned after two agreeing runs; offline 100/100 at 21,451 bytes; worst case 29,620 bytes, kept bound 32,332)
- [X] T-R03G0508-017 [US2] (agent F, in `Scene/ColorAlchemySpiresSave.swift`) the 1 → 2 step through
  `PuzzleSave.migrateOneToTwo` per research D5; a progress failing `SpireProgress.decode` fails the step. — Verified
  2026-12-05: spires-host exit 0 (69 tests: Solutions, PlayRestore, PrivacyAudit 28 files 0 findings, Play, Save,
  ExperienceCore; 12 digests pinned after two agreeing runs; offline 100/100 at 21,451 bytes; worst case 29,620 bytes,
  kept bound 32,332)

## Phase 5: US4 — Complete the game offline (P1)

**Goal**: 100 of 100 levels solve through the core with bundled data. **Independent test**: the witness run.

- [X] T-R03G0508-018 [US4] (agent H, in `SceneTests/ColorAlchemySpiresExperienceCoreTests.swift`): play the 100 catalog
  witnesses through the core (`level.open`, each witness move as `spire.place [cell, kind]` or for kind −1 `spire.lift
  [cell]`, then `play.commit`); 100 solved, 100 kept, reconcile drops 0, the final save ≤ 65,536 bytes and round-trips;
  the largest honest save of research D10 fits and stays within the computed bound; print `PROBE offline-completion
  100/100 bytes=<n> ms=<m>` and `PROBE worst-case-save bytes=<n>` (SC-R03G0508-006: timing printed, never asserted on
  CI). — Verified 2026-12-05: spires-host exit 0 (69 tests: Solutions, PlayRestore, PrivacyAudit 28 files 0 findings,
  Play, Save, ExperienceCore; 12 digests pinned after two agreeing runs; offline 100/100 at 21,451 bytes; worst case
  29,620 bytes, kept bound 32,332)

## Phase 6: US5 — Nothing leaves the device (P1)

**Goal**: the save holds game facts only; the sources use no forbidden interface. **Independent test**: the audit.

- [X] T-R03G0508-019 [P] [US5] (agent G) `CoreTests/ColorAlchemySpiresPrivacyAuditTests.swift`: every `.swift` file
  under `Core`, `Scene`, `Experience` (from `#filePath`) gives 0 findings through `SourcePrivacyAudit`; a seeded string
  built by concatenation gives its findings; the save form's keys are exactly the five (no time, identifier or locale).
  — Verified 2026-12-05: spires-host exit 0 (69 tests: Solutions, PlayRestore, PrivacyAudit 28 files 0 findings, Play,
  Save, ExperienceCore; 12 digests pinned after two agreeing runs; offline 100/100 at 21,451 bytes; worst case 29,620
  bytes, kept bound 32,332)

## Phase 7: US3 — Kept solutions and watching (P2)

**Goal**: best solutions kept and watchable. **Independent test**: keep rule, reconciliation, watching.

- [X] T-R03G0508-020 [P] [US3] (agent G) `CoreTests/ColorAlchemySpiresSolutionsTests.swift` (write first): Spires' trace
  (place, lift, undo, redo, restart, blocked-commit cases) replays to a solve; the keep rule (fewer keeps, tie keeps
  old); counterexample 3 (cas-006's witness kept for cas-005) dropped with count 1, the level stays solved; > 64 actions
  dropped; kept actions encode as the action's own JSON (`{"place":{"cell":0,"kind":0,"tick":1}}`); 100 of 100 witnesses
  verify. — Verified 2026-12-05: spires-host exit 0 (69 tests: Solutions, PlayRestore, PrivacyAudit 28 files 0 findings,
  Play, Save, ExperienceCore; 12 digests pinned after two agreeing runs; offline 100/100 at 21,451 bytes; worst case
  29,620 bytes, kept bound 32,332)
- [X] T-R03G0508-021 [P] [US3] (agent E) `Core/ColorAlchemySpiresSolutions.swift` per contract and research D2:
  `ColorAlchemySpiresAction: TraceableAction`, `SpireKeptSolution`, `SpireTrace`, `SpireSolutions` (`verifies` and
  `reconcile` through L2). — Verified 2026-12-05: spires-host exit 0 (69 tests: Solutions, PlayRestore, PrivacyAudit 28
  files 0 findings, Play, Save, ExperienceCore; 12 digests pinned after two agreeing runs; offline 100/100 at 21,451
  bytes; worst case 29,620 bytes, kept bound 32,332)
- [X] T-R03G0508-022 [US3] (agent H, in `SceneTests/ColorAlchemySpiresExperienceCoreTests.swift`): watching cas-001,
  cas-041, cas-081: `watchText` "Step p of n" each step, ends solved, `r03-g05.watch-end` past the end,
  `r03-g05.watching` for a play action and for `hint.next`, `r03-g05.no-solution` without one; stop restores the digest
  exactly (SC-R03G0508-007). — Verified 2026-12-05: spires-host exit 0 (69 tests: Solutions, PlayRestore, PrivacyAudit
  28 files 0 findings, Play, Save, ExperienceCore; 12 digests pinned after two agreeing runs; offline 100/100 at 21,451
  bytes; worst case 29,620 bytes, kept bound 32,332)

## Phase 8: Simulator evidence and stills

- [X] T-R03G0508-023 (agent I) `ExperienceTests/ColorAlchemySpiresPersistenceStillTests.swift` per research D9: cas-081
  after its first 3 witness moves before save and after restore equal byte for byte (fingerprints equal first); cas-041
  watching last step equals the solved witness frame; tier 0, the framing camera, beat 0, no selection or carry, clues
  off, 256 × 256 px; stills written when `VC_WRITE_STILLS` is set (persist-cas081-before.png, persist-cas081-after.png,
  persist-cas041-witness.png, persist-cas041-watch-last.png), SHA-256 printed; every host destroyed with no leaked GPU
  object. — Verified 2026-12-05: persist-27 and persist-26 exit 0 (PersistenceStillTests 2: cas-081 before/after and
  cas-041 witness/watch-last byte-equal, 0 differing pixels)
- [X] T-R03G0508-024 (lead) Spires host run (`--name spires-host`, twice for the pins, filter
  `'ColorAlchemySpires(Solutions|PlayRestore|PrivacyAudit|Play|Save|ExperienceCore)Tests'`); simulator runs of the
  Spires suites plus the still test on sim-27.2 (`--name persist-27`) and sim-26.5 (`--name persist-26`); save digests
  equal the host's; stills into `docs/apps/color-alchemy-spires/stills-persistence/ios27` and `ios26` with SHA256SUMS;
  `--name stills-compare` (SC-R03G0508-008). — Verified 2026-12-05: spires-host exit 0; persist-27 and persist-26 exit 0
  (55 tests each), all 24 save and state digests equal the host's on both runtimes; stills SHA256SUMS identical across
  runtimes; stills-compare exit 0
- [ ] T-R03G0508-025 [device] After ImplementationLock-100, on D1–D3: real termination and relaunch mid-level,
  airplane-mode play to level 100 (evidence ids D1-R03G0508-relaunch, D2-…, D3-…). Do not update D3 from iPadOS 26.5.

## Phase 9: Polish and evidence

- [X] T-R03G0508-026 Run `--name ci-local-a -- swift test --package-path Packages/ExperiencesRound03 --filter
  ColorAlchemySpires`, `--name ci-local-b` (the other games, whose privacy audits must still find 0, SC-R03G0508-005)
  and `--name vc-host -- swift test --package-path Packages/VisualCore`. — Verified 2026-12-05: ci-local-a exit 0
  (ColorAlchemySpires); ci-local-b1 (HarmonicHelix|PrismSymphony) and ci-local-b2 (RippleClockwork|HarmonicArchipelago)
  exit 0, split because ci-local-b took 532 s, including the four earlier privacy audits at 0; vc-host exit 0
- [X] T-R03G0508-027 VisualCore changed: the reference regression in two chunks (`--name reference-1`,
  `--name reference-2`). — Verified 2026-12-05: reference-1 and reference-2 exit 0
- [X] T-R03G0508-028 Docs: README R03-G05 row, VisualCore README (`PuzzleExperienceCore`, the kept replay,
  `PlayRestoreCheck`), `docs/automatedtesting.md` (Spires persistence suites, the lift's unchanged-bytes proof); then
  `--name docs` (`validate_docs.py`, `validate_autocreator.py`); the package manifest of Color Alchemy Spires if the
  script knows it. — Verified 2026-12-05: VisualCore README and docs/automatedtesting.md updated (commit R03-G05-08
  docs); README R03-G05 row with the record; docs exit 0; validate_autocreator PASS; check_package_manifest does not
  know r03-g05 yet (until X-R03-G05)
- [X] T-R03G0508-029 Run the script tests on their own: `--name script-tests`. — Verified 2026-12-05: script-tests exit
  0 (run alone)
- [X] T-R03G0508-030 Run `/speckit-converge` and `/speckit-implement` until nothing is appended. Then run
  `build_catalog.py --check` last, seal, record and `next`. — Verified 2026-12-05: converge rounds 1 and 2 appended
  T-031 and T-032, both implemented and verified; converge round 3 appended nothing; vc-host-2 and docs-3 exit 0;
  catalog (build_catalog.py --check) exit 0 last; sealed and recorded pass

## Phase 10: Convergence

- [X] T-R03G0508-031 Lift the whole-number control range into VisualCoreExperience: a public
  `ExperienceControl.init(id:wholeRanges:)` (each `ClosedRange<Int>` declared as its `Double` bounds), used by
  `PuzzleCoreParts` and by the Spires, Prism, Ripple and Archipelago experience cores in place of their private
  `declared(_:)` copies; Helix and round two untouched; control lists, digests and save bytes unchanged (their host
  suites, the package manifests rewritten, the API baseline, a VisualCore test of the initializer); the per-game catalog
  caches stay per game (a generic type has no static stored property). Per plan: reuse (research D1), Constitution reuse
  rule (partial) — Verified 2026-12-05: conv1-vc exit 0 (120 tests, ExperienceControlWholeRangesTests included);
  conv1-spires, conv1-prism and conv1-ripple-arch exit 0 (control lists, digests and save bytes unchanged); the three
  package manifests rewritten and checked exit 0; conv1-api and conv1-api-documented exit 0 (baseline 5,588)

## Phase 11: Convergence

- [X] T-R03G0508-032 VisualCore changed again (T-031): rerun the reference regression in two chunks on that tree
  (`--name reference-3`, `--name reference-4`, the commands of T-027) and the docs check (`--name docs-2`,
  `validate_docs.py`) after the VisualCore README edit. Per Constitution reuse rule and T-R03G0508-027 (partial) —
  Verified 2026-12-05: docs-2, reference-3 and reference-4 exit 0 on the T-031 tree

## Dependencies

T-001 → T-002 → shared (T-003, T-004, T-005 in parallel) → T-006 → (T-007, T-008 adoption with T-009, and Spires US1,
US2, US4, US5, US3 in parallel by file) → Phase 8 → Phase 9. T-013 needs T-011 and T-021; T-015 needs T-013; T-018
and T-022 need T-015; T-023 needs T-015.

## Parallel execution

Round 1: agents A and B (shared, disjoint files). Round 2: agents C, D, E, F, G, H, I (disjoint files). The lead does
T-002 meanwhile and installs, builds and retests each round.

## Implementation strategy

MVP is US1 (save and restore). US2 and US4 complete the P1 set; US5 is the audit; US3 adds kept solutions and
watching. The shared lifts land first, with Prism, Ripple and Archipelago adopting them, so Spires is written against
them, never against a copy.
