# Tasks: R03-G03-08 — Prism Symphony: Persistence, privacy and offline paid completion

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/persistence.md](contracts/persistence.md), [quickstart.md](quickstart.md)

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G03-08 --name <check> -- <command>`.
- **Commits:** commit after each task, with no trailers; `prepush_scan.py --range HEAD~1..HEAD` after each commit.
- **Order:** tests before the code they prove; agents draft both against the contract in parallel.
- **Ownership (no overlaps, plan.md §Project structure):**
  - The lead owns both `Package.swift` files, the API baseline, Helix's and Ripple's package manifests, the stills
    under `docs/apps/prism-symphony/stills-persistence/`, the pinned save digests (set after two agreeing host runs),
    the documents, every run and every commit.
  - Agent A drafts `VisualCoreExperience/PuzzleSaveParts.swift`.
  - Agent B drafts the `KeptSolutions.merge` edit of `VisualCoreSimulation/KeptSolutions.swift` and
    `VisualCoreSimulation/PuzzleWatching.swift`.
  - Agent C drafts `VisualCoreExperienceTests/PuzzleSavePartsTests.swift` and
    `VisualCoreSimulationTests/PuzzleWatchingTests.swift` (with the merge tests).
  - Agent D edits Ripple's `RippleClockworkSave.swift` and `RippleClockworkExperienceCore.swift`.
  - Agent E edits Helix's `HarmonicHelixSave.swift` and `HarmonicHelixExperienceCore.swift`.
  - Agent F drafts `PrismSymphonySolutions.swift` and the `PrismSymphonyPlay.swift` restore and status-text edit.
  - Agent G drafts `PrismSymphonySave.swift` and `PrismSymphonyExperienceCore.swift`.
  - Agent H drafts `PrismSymphonySolutionsTests.swift` and `PrismSymphonyPrivacyAuditTests.swift`.
  - Agent I drafts `PrismSymphonySaveTests.swift`, `PrismSymphonyExperienceCoreTests.swift` and
    `SceneTests/Fixtures/save-fixtures.json`.
  - Agent J drafts `ExperienceTests/PrismSymphonyPersistenceStillTests.swift`.
  - Agents draft in the scratchpad only; they never build, test or commit. The lead installs and retests every draft.
- **Fixtures and seeds:** the R03-G03-03 catalog and its witnesses; the R03-G03-07 progress fixtures; fixed JSON save
  fixtures. The models read no random source. Still levels: ps-081 (mid-level), ps-041 (watching).
- **Tags:** [device] tasks wait for ImplementationLock-100. There are no [owner] tasks.
- **Paths:** shared files are under `Packages/VisualCore/Sources/` and `Packages/VisualCore/Tests/`; `Core`,
  `CoreTests`, `Scene`, `SceneTests`, `Experience` and `ExperienceTests` are under
  `Packages/ExperiencesRound03/PrismSymphony/` unless Ripple or Helix is named.

## Phase 1: Setup

- [X] T-R03G0308-001 Baseline: ExperiencesRound03 and VisualCore at R03-G03-07's recorded tests (ci-local and vc-host
  exit 0 at its record commit); do not rerun on an unchanged commit. Re-read research §0. — Verified 2026-12-04: baseline reused: R03-G03-07 ci-local and vc-host exit 0 at record commit 09831a7af; research §0 re-read
- [X] T-R03G0308-002 (lead) `Packages/ExperiencesRound03/Package.swift`: `PrismSymphonyScene` +
  `VisualCorePersistence`; `PrismSymphonyCoreTests` + `VisualCoreTestSupport` and `VisualCoreExperience`;
  `PrismSymphonySceneTests` + `VisualCorePersistence`. `Packages/VisualCore/Package.swift`: unchanged (both test
  targets exist). Expected: `--name host-build` (`swift build --build-tests --package-path
  Packages/ExperiencesRound03`) exit 0. — Verified 2026-12-04: host-build exit 0 (.autonomy/migration/checks/R03-G03-08.host-build.json)

## Phase 2: Foundational (shared VisualCore lift; blocks every story)

- [X] T-R03G0308-003 [P] (agent C) `Tests/VisualCoreExperienceTests/PuzzleSavePartsTests.swift` (write first), over a
  test-only action and codes type: `object(_:maxBytes:keys:)` refuses 65,537 bytes before parsing (`tooLarge`), a
  non-object, an extra key and a missing key (`damaged`) and accepts 65,536 bytes; `keptList` and `keptEntries` round
  trip (`actions`, `level`, `moves`); `screenKept` strict refuses an unsorted list, a duplicate level, a > 64-action
  entry and a non-replaying entry with `badSolution(level)` in that order, and the reconciling form drops and counts
  them; `integers` refuses 1.5 and `true`; `actionText` gives sorted-key JSON (`{"commit":{"tick":5}}`); `settings`
  maps `"clues": "maybe"` to `badSettings`; `DigestBuilder.addKept` writes count, then level, moves, action count and
  action texts per solution (pinned hex). — Verified 2026-12-04: shared-host exit 0 (59 tests: PuzzleSavePartsTests 25, PuzzleWatchingTests + KeptSolutionsTests 34); api-baseline and api-documented exit 0
- [X] T-R03G0308-004 [P] (agent A) `Sources/VisualCoreExperience/PuzzleSaveParts.swift` per contract and research D1:
  `PuzzleSaveParts` (`object`, `keptList`, `keptEntries`, `screenKept`, `integers`, `actionText`, `settings`) and the
  `DigestBuilder.addKept(_:)` extension; byte-identical to Ripple's current logic; `///` docs. — Verified 2026-12-04: shared-host exit 0 (59 tests: PuzzleSavePartsTests 25, PuzzleWatchingTests + KeptSolutionsTests 34); api-baseline and api-documented exit 0
- [X] T-R03G0308-005 [P] (agent C) `Tests/VisualCoreSimulationTests/PuzzleWatchingTests.swift` (write first):
  `KeptSolutions.merge(_:into:)` inserts sorted by level, replaces only when fewer moves, keeps the old on a tie;
  `PuzzleWatching` starts at step 0 on a copy of the play, `step` applies one action and gives "Step p of n", gives
  nil past the end, and never changes the play it was started from. — Verified 2026-12-04: shared-host exit 0 (59 tests: PuzzleSavePartsTests 25, PuzzleWatchingTests + KeptSolutionsTests 34); api-baseline and api-documented exit 0
- [X] T-R03G0308-006 [P] (agent B) `Sources/VisualCoreSimulation/KeptSolutions.swift` (`merge`, addition only) and
  `Sources/VisualCoreSimulation/PuzzleWatching.swift` (`PuzzleWatching<Action, Play>`: a `SolutionWatch` and the play
  copy it drives, the apply closure supplied by the game); `///` docs. — Verified 2026-12-04: shared-host exit 0 (59 tests: PuzzleSavePartsTests 25, PuzzleWatchingTests + KeptSolutionsTests 34); api-baseline and api-documented exit 0
- [X] T-R03G0308-007 (lead) Install A–C; `--name shared-host` (`swift test --package-path Packages/VisualCore
  --filter 'PuzzleSavePartsTests|PuzzleWatchingTests|KeptSolutionsTests'`); `check_public_api.py --update`, then
  `--name api-baseline` and `--name api-documented` (with `--sources Packages/VisualCore/Sources`). — Verified 2026-12-04: shared-host exit 0 (59 tests: PuzzleSavePartsTests 25, PuzzleWatchingTests + KeptSolutionsTests 34); api-baseline and api-documented exit 0
- [X] T-R03G0308-008 [P] (agent D) Ripple adoption per research D1 in `RippleClockwork/Scene/RippleClockworkSave.swift`
  and `RippleClockwork/Scene/RippleClockworkExperienceCore.swift`: every lifted piece; `ClockWatching` becomes a
  typealias of `PuzzleWatching`; codes stay `r03-g02.…`. No Ripple test file changes. — Verified 2026-12-04: adopt-host exit 0 (Ripple + Helix suites, 473 tests, pinned save digests and codes unchanged)
- [X] T-R03G0308-009 [P] (agent E) Helix adoption per research D1 in `HarmonicHelix/Scene/HarmonicHelixSave.swift` and
  `HarmonicHelix/Scene/HarmonicHelixExperienceCore.swift`: `keptEntries`, `actionText`, `settings`, `addKept`,
  `merge`; the progress embedding, the 9e15 limit and the digest head stay. No Helix test file changes. — Verified 2026-12-04: adopt-host exit 0 (Helix suites unchanged); HarmonicHelixScene + VisualCoreSimulation
- [X] T-R03G0308-010 (lead) Ripple and Helix unchanged: `--name adopt-host` (`swift test --package-path
  Packages/ExperiencesRound03 --filter 'RippleClockwork|HarmonicHelix'`: save fixtures, pinned digests, codes);
  `check_package_manifest.py --experience r03-g01.harmonic-helix --write` and `--experience r03-g02.ripple-clockwork
  --write` in the same commit, then `--name manifests` (both without `--write`). — Verified 2026-12-04: adopt-host exit 0; manifests --write, then manifest-helix and manifest-ripple exit 0

## Phase 3: US1 — Come back to the same chord (P1) 🎯 MVP

**Goal**: save and restore give the same digest. **Independent test**: 12 states round-trip.

- [X] T-R03G0308-011 [P] [US1] (agent H) `CoreTests/PrismSymphonySolutionsTests.swift` (write first): the play
  restore accepts the 12 play states and refuses counterexamples 1 and 2 (ps-002 status mismatch; 15 moves on
  ps-082, budget 14), an index out of range, a fixed prism at index 1, a wrong fingerprint, a negative tick and an
  unknown status text; accepts an index at the end of its allowed list; `PrismStatus(text:)` inverts `text` for
  every status case; a restored play's next action at a lower tick is refused `staleTick`; undo right after a restore
  is refused. — Verified 2026-12-04: prism-host, prism-host-2 (12 save digests agree, pinned) and prism-host-pinned exit 0: Solutions 17, PrivacyAudit 4 (29 files, 0 findings), Save and ExperienceCore suites; offline 100/100 bytes=21935, worst case 40816
- [X] T-R03G0308-012 [P] [US1] (agent F) `Core/PrismSymphonyPlay.swift`: `public init?(level:restoring:)` and
  `restoreCheck` per research D3 (fingerprint equal; one index per prism in 0 … allowed − 1, a fixed prism at 0;
  0 ≤ movesSpent ≤ budget; lastTick ≥ 0; status `playing`, or exactly what the internal commit judgement gives at
  those settings and moves; empty undo and redo); internal `PrismStatus(text:)`, the exact inverse of `text`. — Verified 2026-12-04: prism-host, prism-host-2 (12 save digests agree, pinned) and prism-host-pinned exit 0: Solutions 17, PrivacyAudit 4 (29 files, 0 findings), Save and ExperienceCore suites; offline 100/100 bytes=21935, worst case 40816
- [X] T-R03G0308-013 [P] [US1] (agent I) `SceneTests/PrismSymphonySaveTests.swift` and
  `SceneTests/Fixtures/save-fixtures.json` (write first): 12 saved states (fresh; mid-level ps-023 with 3 moves; a
  turned prism; a set prism; out of moves; blocked chord; blocked conflict; solved; all 100 solved; aided by hint
  level 3; tutorial off; clues changed) encode canonically (sorted keys, exactly `kept`, `level`, `play`, `progress`,
  `settings`; `play` exactly `aided`, `indices`, `lastTick`, `movesSpent`, `status`), decode equal, re-encode byte for
  byte; digests printed `PROBE save-digest <name> <hex>` and pinned after two agreeing runs. — Verified 2026-12-04: prism-host, prism-host-2 (12 save digests agree, pinned) and prism-host-pinned exit 0: Solutions 17, PrivacyAudit 4 (29 files, 0 findings), Save and ExperienceCore suites; offline 100/100 bytes=21935, worst case 40816
- [X] T-R03G0308-014 [P] [US1] (agent G) `Scene/PrismSymphonySave.swift` per contract and data-model: `schema` 2,
  `maxBytes` 65_536 checked on raw bytes before parsing, `StrictJSON.canonical`, `PuzzleSaveParts`, decode in the order
  size, object, keys, level, progress, open, play, kept, settings with `PuzzleSaveRefusal<PrismCodes>`
  (`r03-g03.save.<case>`); strict and reconciling decodes. — Verified 2026-12-04: prism-host, prism-host-2 (12 save digests agree, pinned) and prism-host-pinned exit 0: Solutions 17, PrivacyAudit 4 (29 files, 0 findings), Save and ExperienceCore suites; offline 100/100 bytes=21935, worst case 40816
- [X] T-R03G0308-015 [P] [US1] (agent I) `SceneTests/PrismSymphonyExperienceCoreTests.swift` (write first):
  `ExperienceConformance.run` on seeds 1 … 3; 12 snapshot → restore → same digest; restore twice → same digest; reset
  equals a fresh prepare; settings changes leave the digest unchanged (FR-004); `level.open` of a locked level gives
  `r03-g03.locked`, 2.5 gives `r03-g03.not-whole`, digest unchanged (FR-008); a fixed prism's set gives
  `r03-g03.fixedPrism`; hint level 3, snapshot, restore, solve → the level is not unaided (clarification 5);
  `hint.next` at level 3 accepted and capped. — Verified 2026-12-04: prism-host, prism-host-2 (12 save digests agree, pinned) and prism-host-pinned exit 0: Solutions 17, PrivacyAudit 4 (29 files, 0 findings), Save and ExperienceCore suites; offline 100/100 bytes=21935, worst case 40816
- [X] T-R03G0308-016 [US1] (agent G) `Scene/PrismSymphonyExperienceCore.swift` per contract and research D6, D7: the 13
  controls (`prism.turn [0…23, −1…1]`, `prism.set [0…23, 0…10]`, `play.undo|redo|restart|commit`, `level.open
  [1…100]`, `hint.next`, `watch.start [1…100]`, `watch.step`, `watch.stop`, `settings.tutorial [0…1]`,
  `settings.clues [0…2]`), digest domain `r03-g03.prism-symphony.v2` (level id, play fingerprint, aided flag, progress
  digest, `addKept`), snapshot = save bytes, restore = reconciling decode, the core-owned `HintLadder` and `aided`
  flag, outcome `level-solved` / `level-failed`, `watchText`, refusals through `PuzzleRuleCode<PrismCodes>`. — Verified 2026-12-04: prism-host, prism-host-2 (12 save digests agree, pinned) and prism-host-pinned exit 0: Solutions 17, PrivacyAudit 4 (29 files, 0 findings), Save and ExperienceCore suites; offline 100/100 bytes=21935, worst case 40816

## Phase 4: US2 — Old saves still open (P1)

**Goal**: schema 1 progress migrates; newer and damaged saves are refused. **Independent test**: 6 migrations.

- [X] T-R03G0308-017 [P] [US2] (agent I, in `SceneTests/PrismSymphonySaveTests.swift`): the 6 R03-G03-07 progress
  fixtures migrate to schema 2 with every solved, unaided, card and tutorial fact kept, level = `last` or ps-001 at its
  start, unaided, default settings, no kept solutions; a damaged progress fails the step; a schema 3 save is refused as
  newer; ≥ 10 malformed saves (one per refusal case, plus 65,537 bytes, extra key, missing key, locked level, bad
  settings, unknown status text) give their refusals. — Verified 2026-12-04: prism-host, prism-host-2 (12 save digests agree, pinned) and prism-host-pinned exit 0: Solutions 17, PrivacyAudit 4 (29 files, 0 findings), Save and ExperienceCore suites; offline 100/100 bytes=21935, worst case 40816
- [X] T-R03G0308-018 [US2] (agent G, in `Scene/PrismSymphonySave.swift`) `migrateOneToTwo` per research D5. — Verified 2026-12-04: prism-host, prism-host-2 (12 save digests agree, pinned) and prism-host-pinned exit 0: Solutions 17, PrivacyAudit 4 (29 files, 0 findings), Save and ExperienceCore suites; offline 100/100 bytes=21935, worst case 40816

## Phase 5: US4 — Complete the game offline (P1)

**Goal**: 100 of 100 levels solve through the core with bundled data. **Independent test**: the witness run.

- [X] T-R03G0308-019 [US4] (agent I, in `SceneTests/PrismSymphonyExperienceCoreTests.swift`): play the 100 catalog
  witnesses through the core (`level.open`, then the sets and the commit of the committed
  `PrismSymphonyReplay.setActions`, sent as `prism.set` and `play.commit`); 100 solved, 100 kept, reconcile drops
  0, the final save ≤ 65,536 bytes and round-trips; the honest worst case of research D10 (each level's whole
  budget spent, budget + 1 actions kept, a long blocked status) fits; print `PROBE offline-completion 100/100
  bytes=<n> ms=<m>` and `PROBE worst-case-save bytes=<n>` (SC-006: timing printed, never asserted on CI). — Verified 2026-12-04: prism-host, prism-host-2 (12 save digests agree, pinned) and prism-host-pinned exit 0: Solutions 17, PrivacyAudit 4 (29 files, 0 findings), Save and ExperienceCore suites; offline 100/100 bytes=21935, worst case 40816

## Phase 6: US5 — Nothing leaves the device (P1)

**Goal**: the save holds game facts only; the sources use no forbidden interface. **Independent test**: the audit.

- [X] T-R03G0308-020 [P] [US5] (agent H) `CoreTests/PrismSymphonyPrivacyAuditTests.swift`: every `.swift` file under
  `Core`, `Scene`, `Experience` (from `#filePath`) gives 0 findings through `SourcePrivacyAudit`; a seeded string built
  by concatenation gives its findings; the save fixtures' keys are exactly the save form's (no time, identifier or
  locale). — Verified 2026-12-04: prism-host, prism-host-2 (12 save digests agree, pinned) and prism-host-pinned exit 0: Solutions 17, PrivacyAudit 4 (29 files, 0 findings), Save and ExperienceCore suites; offline 100/100 bytes=21935, worst case 40816

## Phase 7: US3 — Kept solutions and watching (P2)

**Goal**: best solutions kept and watchable. **Independent test**: keep rule, reconciliation, watching.

- [X] T-R03G0308-021 [P] [US3] (agent H, in `CoreTests/PrismSymphonySolutionsTests.swift`): Prism's trace (undo,
  redo, restart, blocked-commit cases, turn and set) replays to a solve; the keep rule (fewer keeps, tie keeps old);
  counterexample 3 (ps-006's witness kept for ps-005) dropped with count 1, the level stays solved; > 64 actions
  dropped; kept actions encode as the action's own JSON. — Verified 2026-12-04: prism-host, prism-host-2 (12 save digests agree, pinned) and prism-host-pinned exit 0: Solutions 17, PrivacyAudit 4 (29 files, 0 findings), Save and ExperienceCore suites; offline 100/100 bytes=21935, worst case 40816
- [X] T-R03G0308-022 [P] [US3] (agent F) `Core/PrismSymphonySolutions.swift` per contract and research D2:
  `PrismSymphonyAction: TraceableAction`, `PrismKeptSolution`, `PrismTrace`, `PrismSolutions` (`verifies` on a fresh
  play: ≤ 64 actions, every one accepted, ends solved, moves equal; `reconcile`). — Verified 2026-12-04: prism-host, prism-host-2 (12 save digests agree, pinned) and prism-host-pinned exit 0: Solutions 17, PrivacyAudit 4 (29 files, 0 findings), Save and ExperienceCore suites; offline 100/100 bytes=21935, worst case 40816
- [X] T-R03G0308-023 [US3] (agent I, in `SceneTests/PrismSymphonyExperienceCoreTests.swift`): watching ps-001,
  ps-041, ps-081: the core's `watchText` "Step p of n" each step, ends solved, `r03-g03.watch-end` past the end,
  `r03-g03.watching` for a play action and for `hint.next`, `r03-g03.no-solution` without one; stop restores the
  digest exactly (SC-007). — Verified 2026-12-04: prism-host, prism-host-2 (12 save digests agree, pinned) and prism-host-pinned exit 0: Solutions 17, PrivacyAudit 4 (29 files, 0 findings), Save and ExperienceCore suites; offline 100/100 bytes=21935, worst case 40816

## Phase 8: Simulator evidence and stills

- [X] T-R03G0308-024 (agent J) `ExperienceTests/PrismSymphonyPersistenceStillTests.swift` per research D9: ps-081
  mid-level (two sets) before save and after restore equal byte for byte (fingerprints equal first); ps-041 watching
  last step equals the solved witness frame; fixed tier, framing camera, beat 0, no highlight, clues off; stills
  written when `VC_WRITE_STILLS` is set, SHA-256 printed. — Verified 2026-12-04: persist-27 and persist-26 exit 0: ps-081 before/after and ps-041 watch-last/witness differing=0; stills identical on both runtimes
- [X] T-R03G0308-025 (lead) Prism host run (`--name prism-host`, twice for the pins, filter
  `'PrismSymphony(Solutions|PrivacyAudit|Save|ExperienceCore)Tests'`); simulator runs of the Prism suites plus the still
  test on sim-27.2 (`--name persist-27`) and sim-26.5 (`--name persist-26`); save digests equal the host's; stills into
  `docs/apps/prism-symphony/stills-persistence/<runtime>/` with SHA256SUMS; `--name stills-compare` (SC-008). — Verified 2026-12-04: prism-host x2 (pins), persist-27, persist-26 exit 0; 12 save digests equal host = iOS 27.2 = iOS 26.5; stills-compare exit 0
- [ ] T-R03G0308-026 [device] After ImplementationLock-100, on D1–D3: real termination and relaunch mid-level,
  airplane-mode play to level 100. Do not update D3 from iPadOS 26.5.

## Phase 9: Polish and evidence

- [X] T-R03G0308-027 Run `--name ci-local -- swift test --package-path Packages/ExperiencesRound03` and `--name
  vc-host -- swift test --package-path Packages/VisualCore`. — Verified 2026-12-04: ci-local exit 0 (438 s) and vc-host exit 0
- [X] T-R03G0308-028 VisualCore changed: the reference regression in two chunks (`--name reference-1`,
  `--name reference-2`). — Verified 2026-12-04: reference-1 and reference-2 exit 0
- [X] T-R03G0308-029 Docs: README R03-G03 row, VisualCore README (PuzzleSaveParts, merge, PuzzleWatching),
  `docs/automatedtesting.md` (Prism persistence suites, the lift's unchanged-bytes proof); render, then `--name docs`
  (`validate_docs.py`, `validate_autocreator.py`). — Verified 2026-12-04: VisualCore README and automatedtesting updated; docs exit 0 (README R03-G03 row with the record)
- [X] T-R03G0308-030 Run the script tests on their own: `--name script-tests`. — Verified 2026-12-04: script-tests exit 0, run alone
- [X] T-R03G0308-031 Run `/speckit-converge` and `/speckit-implement` until nothing is appended. Then seal, run
  `build_catalog.py --check` last, record and `next`. — Verified 2026-12-04: converge rounds 1 (1 task, T-032) and 2 (nothing appended); checks/R03-G03-08.catalog.json (exit 0) last before seal and record

## Dependencies

T-001 → T-002 → shared (T-003 … T-006 in parallel) → T-007 → (T-008, T-009 adoption with T-010, and Prism US1, US2,
US4, US5, US3 in parallel by file) → Phase 8 → Phase 9. T-016 needs T-012, T-014 and T-022; T-019 and T-023 need
T-016; T-024 needs T-016.

## Parallel execution

Round 1: agents A, B, C (shared, disjoint files). Round 2: agents D, E, F, G, H, I, J (disjoint files). The lead does
T-002 meanwhile and installs, builds and retests each round.

## Implementation strategy

MVP is US1 (save and restore). US2 and US4 complete the P1 set; US5 is the audit; US3 adds kept solutions and
watching. The shared lift lands first, with Ripple and Helix adopting it, so Prism is written against it, never
against a copy.

## Phase 10: Convergence

- [X] T-R03G0308-032 Include the 8 seen idea cards in `theHonestWorstCaseSaveFits`
  (`SceneTests/PrismSymphonyExperienceCoreTests.swift`): mark every card seen in the worst-case progress through the
  public `PrismProgress` API (the core has no card action), then encode, assert ≤ 65,536 bytes and a round trip, and
  print `PROBE worst-case-save` (research D10: all ids solved and unaided, all 8 cards seen) per SC-R03G0308-006 and
  FR-R03G0308-011 (partial). — Verified 2026-12-04: worst-case-cards exit 0: PROBE worst-case-save-cards bytes=40887 cards=8 (≤ 65,536; round-trips; D10 estimate 40,896)
