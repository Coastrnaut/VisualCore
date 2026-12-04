# Tasks: R03-G04-08 — Harmonic Archipelago: Persistence, privacy and offline paid completion

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/persistence.md](contracts/persistence.md), [quickstart.md](quickstart.md)

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G04-08 --name <check> -- <command>`.
- **Commits:** commit after each task, with no trailers; `prepush_scan.py --range HEAD~1..HEAD` after each commit.
- **Order:** tests before the code they prove; agents draft both against the contract in parallel.
- **Ownership (no overlaps, plan.md §Project structure):**
  - The lead owns `Packages/ExperiencesRound03/Package.swift`, the API baseline, the package manifests of Helix,
    Ripple and Prism, the stills under `docs/apps/harmonic-archipelago/stills-persistence/`, the pinned save digests
    (set after two agreeing host runs), the documents, every run and every commit.
  - Agent A drafts the `PuzzleSaveParts.swift` additions and `VisualCoreExperience/PuzzleCoreParts.swift`.
  - Agent B drafts `VisualCoreExperienceTests/PuzzleCorePartsTests.swift` (with the progress-part tests).
  - Agent C edits Prism's `PrismSymphonySave.swift` and `PrismSymphonyExperienceCore.swift` and Ripple's
    `RippleClockworkSave.swift` and `RippleClockworkExperienceCore.swift`.
  - Agent D edits Helix's `HarmonicHelixSave.swift` and `HarmonicHelixExperienceCore.swift`.
  - Agent E drafts `HarmonicArchipelagoSolutions.swift` and the `HarmonicArchipelagoPlay.swift` restore and status
    parser edit.
  - Agent F drafts `HarmonicArchipelagoSave.swift` and `HarmonicArchipelagoExperienceCore.swift`.
  - Agent G drafts `HarmonicArchipelagoSolutionsTests.swift` and `HarmonicArchipelagoPrivacyAuditTests.swift`.
  - Agent H drafts `HarmonicArchipelagoSaveTests.swift`, `HarmonicArchipelagoExperienceCoreTests.swift` and
    `SceneTests/Fixtures/save-fixtures.json`.
  - Agent I drafts `ExperienceTests/HarmonicArchipelagoPersistenceStillTests.swift`.
  - Agents draft in the scratchpad only; they never build, test or commit. The lead installs and retests every draft.
- **Fixtures and seeds:** the R03-G04-02 catalog and its witnesses; the R03-G04-07 progress fixtures; fixed JSON save
  fixtures. The models read no random source. Still levels: ha-081 (mid-level), ha-041 (watching).
- **Tags:** [device] tasks wait for ImplementationLock-100. There are no [owner] tasks.
- **Paths:** shared files are under `Packages/VisualCore/Sources/` and `Packages/VisualCore/Tests/`; `Core`,
  `CoreTests`, `Scene`, `SceneTests`, `Experience` and `ExperienceTests` are under
  `Packages/ExperiencesRound03/HarmonicArchipelago/` unless Prism, Ripple or Helix is named.

## Phase 1: Setup

- [X] T-R03G0408-001 Baseline: ExperiencesRound03 and VisualCore at R03-G04-07's recorded tests (ci-local and vc-host
  exit 0 at its record commit 0b86539eb); do not rerun on an unchanged commit. Re-read research §0. — Verified 2026-12-04: baseline reused: R03-G04-07 ci-local and vc-host exit 0 at record commit 0b86539eb; research §0 re-read
- [X] T-R03G0408-002 (lead) `Packages/ExperiencesRound03/Package.swift`: `HarmonicArchipelagoScene` +
  `VisualCorePersistence`; `HarmonicArchipelagoCoreTests` + `VisualCoreTestSupport` and `VisualCoreExperience`;
  `HarmonicArchipelagoSceneTests` + `VisualCorePersistence`. `Packages/VisualCore/Package.swift`: unchanged (the test
  target exists). Expected: `--name host-build` (`swift build --build-tests --package-path
  Packages/ExperiencesRound03`) exit 0. — Verified 2026-12-04: host-build exit 0 (.autonomy/migration/checks/R03-G04-08.host-build.json)

## Phase 2: Foundational (shared VisualCore lift; blocks every story)

- [X] T-R03G0408-003 [P] (agent B) `Tests/VisualCoreExperienceTests/PuzzleCorePartsTests.swift` (write first), over a
  test-only action, progress rules and codes type: `whole` accepts −2³¹, 0 and 2³¹ and refuses 2³¹ + 1, 1.5, NaN and
  ∞; `refuse("x")` is `.rejected(.rule(code: "x"))`; `solvedCode`/`failedCode` are "level-solved"/"level-failed";
  `tailControls(levelNumbers: 1...100, hints: true)` lists the eleven ids in order with their ranges and `hints: false`
  the ten without `hint.next`; `applyGuideSetting` maps tutorial 0/1 and clues 0/1/2 and returns false for another
  control; `progressObject` → `progressValue` round-trips a progress byte for byte, and a non-object, a non-JSON value
  and a progress failing its decode are `damaged`; `keptIsValid` refuses an unsolved level, an unknown level, 0 and 65
  actions and negative moves, and accepts 1 and 64. — Verified 2026-12-04: shared-host-2 exit 0 (57 tests: PuzzleCorePartsTests 21, PuzzleSavePartsTests 25, CurriculumTextTests 11 with canonicalInteger); api-baseline and api-documented exit 0
- [X] T-R03G0408-004 [P] (agent A) `Sources/VisualCoreExperience/PuzzleSaveParts.swift` (additions:
  `progressObject`, `progressValue(_:codes:)`, `keptIsValid(_:progress:known:)`) and
  `Sources/VisualCoreExperience/PuzzleCoreParts.swift` (new) per contract and research D1; behaviour identical to
  Prism's and Ripple's current private copies; `///` docs. — Verified 2026-12-04: shared-host-2 exit 0 (57 tests: PuzzleCorePartsTests 21, PuzzleSavePartsTests 25, CurriculumTextTests 11 with canonicalInteger); api-baseline and api-documented exit 0
- [X] T-R03G0408-005 (lead) Install A and B; `--name shared-host` (`swift test --package-path Packages/VisualCore
  --filter 'PuzzleCorePartsTests|PuzzleSavePartsTests'`); `check_public_api.py --update`, then `--name api-baseline`
  and `--name api-documented` (with `--sources Packages/VisualCore/Sources`). — Verified 2026-12-04: shared-host-2 exit 0 (57 tests: PuzzleCorePartsTests 21, PuzzleSavePartsTests 25, CurriculumTextTests 11 with canonicalInteger); api-baseline and api-documented exit 0
- [X] T-R03G0408-006 [P] (agent C) Prism and Ripple adoption per research D1 in `PrismSymphony/Scene/
  PrismSymphonySave.swift`, `PrismSymphony/Scene/PrismSymphonyExperienceCore.swift`, `RippleClockwork/Scene/
  RippleClockworkSave.swift` and `RippleClockwork/Scene/RippleClockworkExperienceCore.swift`: every lifted piece;
  public `wholeLimit`, `solvedCode` and `failedCode` stay as aliases; control lists unchanged (Ripple keeps
  `selector.shift` in third place). No test file changes. — Verified 2026-12-04: adopt-host exit 0 (Prism 171, Ripple 92 tests), manifests refreshed, manifest-prism/manifest-ripple exit 0
- [X] T-R03G0408-007 [P] (agent D) Helix adoption per research D1 in `HarmonicHelix/Scene/HarmonicHelixSave.swift` and
  `HarmonicHelix/Scene/HarmonicHelixExperienceCore.swift`: `progressObject`, `refuse`, the outcome codes,
  `tailControls(…, hints: false)`, `applyGuideSetting`; its 9e15 whole limit, its sorted-keys progress value and its
  kept check stay. No Helix test file changes. — Verified 2026-12-04: adopt-host exit 0 (Helix 122 tests), manifest-helix exit 0
- [X] T-R03G0408-008 (lead) Prism, Ripple and Helix unchanged: `--name adopt-host` (`swift test --package-path
  Packages/ExperiencesRound03 --filter 'PrismSymphony|RippleClockwork|HarmonicHelix'`: save fixtures, pinned
  digests, codes, control lists); `check_package_manifest.py --experience <id> --write` for r03-g01.harmonic-helix,
  r03-g02.ripple-clockwork and r03-g03.prism-symphony in the same commit, then the three checks without `--write`. — Verified 2026-12-04: R03-G04-08.adopt-host exit 0, 385 tests, digests and refusal codes unchanged

## Phase 3: US1 — Come back to the same islands (P1) 🎯 MVP

**Goal**: save and restore give the same digest. **Independent test**: 12 states round-trip.

- [X] T-R03G0408-009 [P] [US1] (agent G) `CoreTests/HarmonicArchipelagoSolutionsTests.swift` (write first): the play
  restore accepts 12 play states and refuses counterexamples 1 and 2 (ha-002 claimed `solved` at its start settings:
  `statusMismatch`; 15 moves on ha-082, budget 14: `invalidPlay`), a mode index out of range, a phase step out of
  range, a fixed control at 1, a wrong count of modes, a wrong fingerprint and a negative tick; accepts a mode index
  and a phase step at the end of their ranges; `ArchipelagoStatus(canonicalText:)` inverts `canonicalText` for every
  status case and refuses "blocked crossing 01 2", "blocked crossing -1 2" and "Solved"; a restored play's next action
  at a lower tick is refused `staleTick`; undo right after a restore is refused `nothingToUndo`. — Verified 2026-12-04: archipelago-host and archipelago-host-2 exit 0 (Core 104, Scene 174 tests); blocked states from the catalog (ha-001, ha-022, ha-041)
- [X] T-R03G0408-010 [P] [US1] (agent E) `Core/HarmonicArchipelagoPlay.swift`: `ArchipelagoRestoreCheck`,
  `public static func restoreCheck(level:state:)` and `public init?(level:restoring:)` per research D3 (fingerprint
  equal; one mode and one step per island in 0 … modes − 1 and 0 … steps − 1; 0 ≤ movesSpent ≤ budget; lastTick ≥ 0;
  status `playing`, or exactly what the internal commit judgement gives there; `invalidPlay` before
  `statusMismatch`; empty undo and redo); `public init?(canonicalText:)` on `ArchipelagoStatus`, the exact inverse. — Verified 2026-12-04: archipelago-host and archipelago-host-2 exit 0 (Core 104, Scene 174 tests)
- [X] T-R03G0408-011 [P] [US1] (agent H) `SceneTests/HarmonicArchipelagoSaveTests.swift` and
  `SceneTests/Fixtures/save-fixtures.json` (write first): 12 saved states (fresh; mid-level ha-023 with 2 moves; a
  tuned phase; a set mode; out of moves; blocked missedStone; blocked touchedVolume; blocked crossing (each from the
  first catalog level and setting whose commit gives it); solved; all 100 solved; aided by hint level 3; settings
  changed) encode canonically (sorted keys, exactly `kept`, `level`, `play`, `progress`, `settings`; `play` exactly
  `aided`, `lastTick`, `modes`, `movesSpent`, `status`, `steps`), decode equal, re-encode byte for byte; digests
  printed `PROBE save-digest <name> <hex>` and pinned after two agreeing runs. — Verified 2026-12-04: archipelago-host and archipelago-host-2 exit 0 (Core 104, Scene 174 tests); 12 save digests pinned, archipelago-host-3 exit 0 with pins mandatory
- [X] T-R03G0408-012 [P] [US1] (agent F) `Scene/HarmonicArchipelagoSave.swift` per contract and data-model:
  `schema` 2, `maxBytes` 65_536 checked on raw bytes before parsing, `StrictJSON.canonical`, `PuzzleSaveParts`
  (object, progress, kept entries and screening with `keptIsValid`, settings), decode in the order size, object, keys,
  level, progress, open, play, kept entries, settings, screening with `PuzzleSaveRefusal<ArchipelagoCodes>`
  (`r03-g04.save.<case>`); strict and reconciling decodes; `ArchipelagoCatalogCache`. — Verified 2026-12-04: archipelago-host and archipelago-host-2 exit 0 (Core 104, Scene 174 tests)
- [X] T-R03G0408-013 [P] [US1] (agent H) `SceneTests/HarmonicArchipelagoExperienceCoreTests.swift` (write first):
  `ExperienceConformance.run` on seeds 1 … 3; 12 snapshot → restore → same digest; restore twice → same digest; reset
  equals a fresh prepare; settings changes leave the digest unchanged (FR-004); `level.open` of a locked level gives
  `r03-g04.locked`, 2.5 gives `r03-g04.not-whole`, digest unchanged (FR-008); a mode tune on a one-mode island gives
  `r03-g04.fixedIsland`; hint level 3, snapshot, restore, solve → the level is not unaided (clarification 5);
  `hint.next` at level 3 accepted and capped; `controls` lists the 15 ids of research D6 in order. — Verified 2026-12-04: archipelago-host and archipelago-host-2 exit 0 (Core 104, Scene 174 tests)
- [X] T-R03G0408-014 [US1] (agent F) `Scene/HarmonicArchipelagoExperienceCore.swift` per contract and research D6,
  D7: the 15 controls (`island.tuneMode [0…7, −1…1]`, `island.tunePhase [0…7, −1…1]`, `island.setMode [0…7, 0…5]`,
  `island.setPhase [0…7, 0…15]`, then `PuzzleCoreParts.tailControls(levelNumbers: 1...100, hints: true)`), digest
  domain `r03-g04.harmonic-archipelago.v2` (level id, play fingerprint, aided flag, progress digest, `addKept`),
  snapshot = save bytes, restore = reconciling decode, the core-owned `HintLadder` and `aided` flag, outcome through
  `PuzzleCoreParts`, `watchText`, refusals through `PuzzleRuleCode<ArchipelagoCodes>`, `qualityTiers` 4. — Verified 2026-12-04: archipelago-host and archipelago-host-2 exit 0 (Core 104, Scene 174 tests)

## Phase 4: US2 — Old saves still open (P1)

**Goal**: schema 1 progress migrates; newer and damaged saves are refused. **Independent test**: 6 migrations.

- [X] T-R03G0408-015 [P] [US2] (agent H, in `SceneTests/HarmonicArchipelagoSaveTests.swift`): the 6 R03-G04-07 progress
  fixtures (the six objects of `CoreTests/Fixtures/progress-fixtures.json`, copied into the `migrations` section of
  `save-fixtures.json`, since the scene test bundle cannot read the core test bundle) migrate to schema 2 with every
  solved, unaided, card and tutorial fact kept, level = `last` or ha-001 at its start, unaided, default settings, no
  kept solutions; a damaged progress fails the step; a schema 3 save is refused as newer; ≥ 10 malformed saves (one per
  refusal case, plus 65,537 bytes, extra key, missing key, locked level, bad settings, unknown status text, a non-string
  status) give their refusals. — Verified 2026-12-04: archipelago-host and archipelago-host-2 exit 0 (Core 104, Scene 174 tests); 6 migrations
- [X] T-R03G0408-016 [US2] (agent F, in `Scene/HarmonicArchipelagoSave.swift`) `migrateOneToTwo` per research D5. — Verified 2026-12-04: archipelago-host and archipelago-host-2 exit 0 (Core 104, Scene 174 tests)

## Phase 5: US4 — Complete the game offline (P1)

**Goal**: 100 of 100 levels solve through the core with bundled data. **Independent test**: the witness run.

- [X] T-R03G0408-017 [US4] (agent H, in `SceneTests/HarmonicArchipelagoExperienceCoreTests.swift`): play the 100
  catalog witnesses through the core (`level.open`, then `HarmonicArchipelagoReplay.tuneActions` of each entry's
  witness sent as `island.tuneMode` / `island.tunePhase` and `play.commit`); 100 solved, 100 kept, reconcile drops 0,
  the final save ≤ 65,536 bytes and round-trips; the honest worst case of research D10 (each level's whole budget
  spent, budget + 1 actions kept, all 8 cards seen, a long blocked status) fits; print `PROBE offline-completion
  100/100 bytes=<n> ms=<m>` and `PROBE worst-case-save bytes=<n>` (SC-006: timing printed, never asserted on CI). — Verified 2026-12-04: archipelago-host and archipelago-host-2 exit 0 (Core 104, Scene 174 tests); offline-completion 100/100 at 29,366 bytes, worst case 41,819 bytes

## Phase 6: US5 — Nothing leaves the device (P1)

**Goal**: the save holds game facts only; the sources use no forbidden interface. **Independent test**: the audit.

- [X] T-R03G0408-018 [P] [US5] (agent G) `CoreTests/HarmonicArchipelagoPrivacyAuditTests.swift`: every `.swift` file
  under `Core`, `Scene`, `Experience` (from `#filePath`) gives 0 findings through `SourcePrivacyAudit`; a seeded
  string built by concatenation gives its findings; the save form's keys are exactly the five (no time, identifier or
  locale). — Verified 2026-12-04: archipelago-host and archipelago-host-2 exit 0 (Core 104, Scene 174 tests); privacy-audit 28 files, 0 findings

## Phase 7: US3 — Kept solutions and watching (P2)

**Goal**: best solutions kept and watchable. **Independent test**: keep rule, reconciliation, watching.

- [X] T-R03G0408-019 [P] [US3] (agent G, in `CoreTests/HarmonicArchipelagoSolutionsTests.swift`): Archipelago's trace
  (undo, redo, restart, blocked-commit cases, tune and set) replays to a solve; the keep rule (fewer keeps, tie keeps
  old); counterexample 3 (ha-006's witness kept for ha-005) dropped with count 1, the level stays solved; > 64 actions
  dropped; kept actions encode as the action's own JSON (`{"tunePhase":{"by":1,"island":0,"tick":1}}`). — Verified 2026-12-04: archipelago-host and archipelago-host-2 exit 0 (Core 104, Scene 174 tests); witness-solutions 100, longest 9
- [X] T-R03G0408-020 [P] [US3] (agent E) `Core/HarmonicArchipelagoSolutions.swift` per contract and research D2:
  `HarmonicArchipelagoAction: TraceableAction`, `ArchipelagoKeptSolution`, `ArchipelagoTrace`, `ArchipelagoSolutions`
  (`verifies` on a fresh play: level id equal, 1 … 64 actions, every one accepted, ends solved, moves equal;
  `reconcile`). — Verified 2026-12-04: archipelago-host and archipelago-host-2 exit 0 (Core 104, Scene 174 tests)
- [X] T-R03G0408-021 [US3] (agent H, in `SceneTests/HarmonicArchipelagoExperienceCoreTests.swift`): watching ha-001,
  ha-041, ha-081: the core's `watchText` "Step p of n" each step, ends solved, `r03-g04.watch-end` past the end,
  `r03-g04.watching` for a play action and for `hint.next`, `r03-g04.no-solution` without one; stop restores the
  digest exactly (SC-007). — Verified 2026-12-04: archipelago-host and archipelago-host-2 exit 0 (Core 104, Scene 174 tests)

## Phase 8: Simulator evidence and stills

- [X] T-R03G0408-022 (agent I) `ExperienceTests/HarmonicArchipelagoPersistenceStillTests.swift` per research D9:
  ha-081 mid-level (its first two witness tunes) before save and after restore equal byte for byte (fingerprints
  equal first); ha-041 watching last step equals the solved witness frame; tier 0, the framing camera, membrane tick
  0, no selection, clues off, 256 × 256 px; stills written when `VC_WRITE_STILLS` is set
  (persist-ha081-before.png, persist-ha081-after.png, persist-ha041-witness.png, persist-ha041-watch-last.png),
  SHA-256 printed; every host destroyed with no leaked GPU object. — Verified 2026-12-04: persist-27 and persist-26 exit 0; ha081 before = after (0890451a…), ha041 watch-last = witness (97288b70…) on both runtimes
- [X] T-R03G0408-023 (lead) Archipelago host run (`--name archipelago-host`, twice for the pins, filter
  `'HarmonicArchipelago(Solutions|PrivacyAudit|Save|ExperienceCore)Tests'`); simulator runs of the Archipelago suites
  plus the still test on sim-27.2 (`--name persist-27`) and sim-26.5 (`--name persist-26`); save digests equal the
  host's; stills into `docs/apps/harmonic-archipelago/stills-persistence/<runtime>/` with SHA256SUMS;
  `--name stills-compare` (SC-008). — Verified 2026-12-04: archipelago-host, -2, -3 exit 0; persist-27 and persist-26 exit 0 (52 tests each), 12 save digests equal the host's; stills-compare exit 0 (worst 0/255)
- [ ] T-R03G0408-024 [device] After ImplementationLock-100, on D1–D3: real termination and relaunch mid-level,
  airplane-mode play to level 100 (evidence ids D1-R03G0408-relaunch, D2-…, D3-…). Do not update D3 from iPadOS 26.5.

## Phase 9: Polish and evidence

- [X] T-R03G0408-025 Run `--name ci-local-a -- swift test --package-path Packages/ExperiencesRound03 --filter
  HarmonicArchipelago`, `--name ci-local-b` (the other games) and `--name vc-host -- swift test --package-path
  Packages/VisualCore`. — Verified 2026-12-04: ci-local-a exit 0 (278 tests), ci-local-b exit 0 (761 tests), vc-host exit 0
- [X] T-R03G0408-026 VisualCore changed: the reference regression in two chunks (`--name reference-1`,
  `--name reference-2`). — Verified 2026-12-04: reference-1 and reference-2 exit 0
- [X] T-R03G0408-027 Docs: README R03-G04 row, VisualCore README (`PuzzleCoreParts`, the progress parts),
  `docs/automatedtesting.md` (Archipelago persistence suites, the lift's unchanged-bytes proof); render, then
  `--name docs` (`validate_docs.py`, `validate_autocreator.py`); the package manifest of Harmonic Archipelago if the
  script knows it. — Verified 2026-12-04: README R03-G04 row and package row, VisualCore README (PuzzleCoreParts, save parts, canonicalInteger), docs/automatedtesting.md; docs and docs-steering exit 0
- [X] T-R03G0408-028 Run the script tests on their own: `--name script-tests`. — Verified 2026-12-04: script-tests exit 0 (run alone, ledger tree unchanged)
- [ ] T-R03G0408-029 Run `/speckit-converge` and `/speckit-implement` until nothing is appended. Then run
  `build_catalog.py --check` last, seal, record and `next`.

## Dependencies

T-001 → T-002 → shared (T-003, T-004 in parallel) → T-005 → (T-006, T-007 adoption with T-008, and Archipelago US1,
US2, US4, US5, US3 in parallel by file) → Phase 8 → Phase 9. T-014 needs T-010, T-012 and T-020; T-017 and T-021 need
T-014; T-022 needs T-014.

## Parallel execution

Round 1: agents A and B (shared, disjoint files). Round 2: agents C, D, E, F, G, H, I (disjoint files). The lead does
T-002 meanwhile and installs, builds and retests each round.

## Implementation strategy

MVP is US1 (save and restore). US2 and US4 complete the P1 set; US5 is the audit; US3 adds kept solutions and
watching. The shared lift lands first, with Prism, Ripple and Helix adopting it, so Archipelago is written against it,
never against a copy.

## Phase 10: Convergence

- [X] T-R03G0408-030 Lift the save flow Prism Symphony and Harmonic Archipelago share (encoded, decode,
  decodeReconciling, parse with strict and reconciling screening, migrateOneToTwo, the catalog cache) into a generic
  `PuzzleSave` in `Packages/VisualCore/Sources/VisualCoreExperience/` over a game protocol that supplies the play
  object's keys, writer and reader, the level lookup and the opening play; `PrismSymphonySave` and
  `HarmonicArchipelagoSave` become thin conformances with every save byte, digest and refusal code unchanged
  (`adopt-host`, Archipelago pins); tests, `///` docs and API baseline per FR-R03G0408-012 (partial) — Verified 2026-12-04: PuzzleSave lifted; shared-session exit 0 (43 tests); session-prism, session-ripple, session-archipelago exit 0 with all pinned save digests unchanged; api-baseline-2, api-documented-3 exit 0
- [X] T-R03G0408-031 Lift the experience-core session Prism Symphony and Harmonic Archipelago share (action dispatch
  of the tail controls, watching start/step/stop, recordSolve with the kept merge, openLevel, snapshot and restore,
  reset, outcome, digest tail) into a generic `PuzzleSession` in `VisualCoreExperience`; Prism's and Archipelago's
  cores keep only their island or prism controls and play actions; Ripple Clockwork and Harmonic Helix adopt the
  pieces that match their shape with pins unchanged, the rest recorded in plan §Implement amendments per
  FR-R03G0408-012 (partial) — Verified 2026-12-04: PuzzleSession lifted; Prism, Ripple and Archipelago adopt (session-* exit 0, 825 tests); Helix does not fit (no aided flag), recorded as plan I3; manifests refreshed, manifest-prism-2 and manifest-ripple-2 exit 0
- [X] T-R03G0408-032 Measure save plus restore of the full-budget save in a release build (`swift test -c release
  -Xswiftc -enable-testing`, scratch build path outside the session folder, `--name worst-case-release`) and record
  the value; under 1 s per SC-R03G0408-006 (partial) — Verified 2026-12-04: worst-case-release exit 0: save plus restore of the 41,748-byte full-budget save 23.9 ms in release (debug 3,462 ms); 100-level save 23.2 ms

## Phase 11: Convergence

- [X] T-R03G0408-033 Lift the apply prelude (declared-control check, then whole numbers refused `<prefix>.not-whole`,
  then the session's tail controls, else unknown control) as `PuzzleSession.apply(_:controls:playAction:)` and the
  one-step migration chain as `PuzzleSave.migrations`; Prism Symphony, Ripple Clockwork and Harmonic Archipelago
  use them with every refusal code and pin unchanged (session-* reruns), tests, docs and API baseline per
  FR-R03G0408-012 (partial) — Verified 2026-12-04: shared-session-2 exit 0 (47 tests); ci-local-a-3 (278) and ci-local-b-3 (761) exit 0 with every pin unchanged; vc-host-3, reference-5, reference-6, manifest checks, api-baseline-3, api-documented-4 exit 0
- [X] T-R03G0408-034 Remove `ArchipelagoCatalogCache.id(number:)`, which has no caller after the lift, per plan I3
  (unrequested) — Verified 2026-12-04: ArchipelagoCatalogCache.id(number:) removed; build exit 0, ci-local-a-2 to follow
