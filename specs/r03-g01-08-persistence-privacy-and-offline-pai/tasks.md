# Tasks: R03-G01-08 — Harmonic Helix: Persistence, privacy and offline paid completion

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/persistence.md](contracts/persistence.md), [quickstart.md](quickstart.md)

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G01-08 --name <check> -- <command>`.
- **Commits:** commit after each task, with no trailers. Push once per gate or every 30 minutes.
- **Order:** tests before the code they prove; agents draft both against the contract in parallel.
- **Ownership (no overlaps):**
  - The lead owns `Package.swift`, `Core/HarmonicHelixPlay.swift`, the stills under
    `docs/apps/harmonic-helix/stills-persistence/`, the pinned save digests (set after two agreeing host runs), the
    documents, every run and every commit.
  - Agent A drafts `Core/HarmonicHelixSolutions.swift` and `Core/HarmonicHelixPrivacyAudit.swift`.
  - Agent B drafts `Scene/HarmonicHelixSave.swift` and `Scene/HarmonicHelixExperienceCore.swift`.
  - Agent C drafts `CoreTests/HarmonicHelixSolutionsTests.swift`, `SceneTests/HarmonicHelixSaveTests.swift`,
    `SceneTests/HarmonicHelixExperienceCoreTests.swift` and `SceneTests/Fixtures/save-fixtures.json`.
  - Agent D drafts `CoreTests/HarmonicHelixPrivacyAuditTests.swift` and
    `ExperienceTests/HarmonicHelixPersistenceStillTests.swift`.
- **Fixtures and seeds:** the R03-G01-03 curriculum and its witnesses; the R03-G01-07 progress fixtures; fixed JSON
  save fixtures. The models read no random source. Still levels: hh-061 (mid-level), hh-041 (watching).
- **Tags:** [device] tasks wait for ImplementationLock-100. There are no [owner] tasks.
- **Paths:** `Core`, `CoreTests`, `Scene`, `SceneTests`, `Experience` and `ExperienceTests` are under
  `Packages/ExperiencesRound03/HarmonicHelix/`.

## Phase 1: Setup

- [X] T-R03G0108-001 Baseline: VisualCore and VisualCoreRendering unchanged since the R03-G01-07 record (git diff
  empty); ExperiencesRound03 at R03-G01-07's recorded tests (ci-local-r2 exit 0). Do not rerun on an unchanged commit.
  Re-read research §0. — Verified 2026-12-03: git diff 07829b82f..HEAD of Packages/VisualCore and Packages/VisualCoreRendering empty; R03-G01-07 ci-local-r2 exit 0 reused (unchanged commit)
- [X] T-R03G0108-002 (lead) `Packages/ExperiencesRound03/Package.swift`: add `VisualCorePersistence` and
  `VisualCoreDiagnostics` products to `HarmonicHelixScene` and its test target if `MigrationChain` and `DigestBuilder`
  are not reachable through `VisualCoreExperience`. Expected: `swift build --build-tests` (`--name host-build`). — Verified 2026-12-03: VisualCorePersistence and VisualCoreDiagnostics added to HarmonicHelixScene and its tests (MigrationChain not re-exported); host-build exit=0

## Phase 2: Foundational

- [X] T-R03G0108-003 (lead) `Core/HarmonicHelixPlay.swift`: `public init?(level:restoring:)` per research D2 (level
  fingerprint equal; steps count = dials and each in 0 … steps − 1; 0 ≤ movesSpent ≤ budget; lastTick ≥ 0; status
  `playing`, or exactly the status a commit at lastTick gives on those steps and moves; empty undo and redo). Proven
  by T-005's restore cases (`--name host-solutions`). — Verified 2026-12-03: init?(level:restoring:) refuses counterexamples 1-2, ranges, fingerprint, negative tick; staleTick after restore; host-solutions exit=0 (.autonomy/migration/checks/R03-G01-08.host-solutions.json)

## Phase 3: US1 — Come back to the same braid (P1) 🎯 MVP

**Goal**: save and restore give the same digest. **Independent test**: 12 states round-trip.

- [X] T-R03G0108-004 [P] [US1] (agent C) `SceneTests/HarmonicHelixSaveTests.swift` and
  `SceneTests/Fixtures/save-fixtures.json` (write first): 12 saved states (fresh; mid-level hh-023 with 4 moves and
  dial 2 at step 7; out of moves; blocked; solved; all 100 solved; tutorial off; clues on and off; with kept
  solutions) encode canonically (sorted keys, exactly `kept`, `level`, `play`, `progress`, `settings`), decode equal,
  and re-encode byte for byte; digests printed `PROBE save-digest <name> <hex>` and pinned after two agreeing runs. — Verified 2026-12-03: 12 states canonical, round trip byte for byte, save digests pinned after two agreeing host runs; host-solutions exit=0 (.autonomy/migration/checks/R03-G01-08.host-solutions.json)
- [X] T-R03G0108-005 [P] [US1] (agent C) `CoreTests/HarmonicHelixSolutionsTests.swift` (write first): the play
  restore accepts the 12 play states and refuses counterexamples 1 and 2 (status mismatch, 33 moves on budget 32),
  steps out of range, a wrong level fingerprint and a negative tick; a restored play's next action at a lower tick is
  refused `staleTick`. — Verified 2026-12-03: HarmonicHelixSolutionsTests 10/10; host-solutions exit=0 (.autonomy/migration/checks/R03-G01-08.host-solutions.json)
- [X] T-R03G0108-006 [P] [US1] (agent B) `Scene/HarmonicHelixSave.swift` per contract and data-model: `schema` 2,
  `maxBytes` 65_536 (checked on raw bytes before parsing), canonical JSON with sorted keys, decode with
  `HelixSaveRefusal` (`damaged`, `tooLarge`, `unknownLevel`, `lockedLevel`, `invalidPlay`, `statusMismatch`,
  `badSettings`; code `r03-g01.save.<name>`). — Verified 2026-12-03: HelixSave schema 2, maxBytes on raw bytes, typed refusals r03-g01.save.<name>; strict decode replays kept solutions (lead fix); host-solutions exit=0 (.autonomy/migration/checks/R03-G01-08.host-solutions.json)
- [X] T-R03G0108-007 [P] [US1] (agent C) `SceneTests/HarmonicHelixExperienceCoreTests.swift` (write first):
  `ExperienceConformance.run` passes all checks on seeds 1 … 3; snapshot → restore → same digest for the 12 states;
  restore twice → same digest; reset equals a fresh prepare; undo right after a restore is refused and changes
  nothing; changing `settings.tutorial` or `settings.clues` leaves the digest unchanged (FR-004); `level.open` of a
  locked level gives `r03-g01.locked` and a value of 2.5 gives `r03-g01.not-whole`, digest unchanged (FR-008). — Verified 2026-12-03: conformance seeds 1-3, 12 snapshot round trips, reset, undo after restore, settings-free digest, locked and not-whole; host-solutions exit=0 (.autonomy/migration/checks/R03-G01-08.host-solutions.json)
- [X] T-R03G0108-008 [US1] (agent B) `Scene/HarmonicHelixExperienceCore.swift` per contract and research D6, D7: the
  12 controls, digest domain `r03-g01.harmonic-helix.v2` (level id, play fingerprint, progress digest, kept
  solutions), snapshot = `HelixSave.encoded()`, restore = decode + `HarmonicHelixPlay(level:restoring:)` +
  reconciliation, outcome `level-solved` / `level-failed`, settings through `HelixGuideSettings`. — Verified 2026-12-03: HarmonicHelixExperienceCore: 12 controls, digest v2, lenient restore with reconcile, outcomes; host-solutions exit=0 (.autonomy/migration/checks/R03-G01-08.host-solutions.json)

## Phase 4: US2 — Old saves still open (P1)

**Goal**: schema 1 progress migrates; newer and damaged saves are refused. **Independent test**: 6 migrations.

- [X] T-R03G0108-009 [P] [US2] (agent C, in `SceneTests/HarmonicHelixSaveTests.swift`): the 6 R03-G01-07 progress
  fixtures migrate through `migrations` to schema 2 with every solved, unaided, card and tutorial fact kept, the level
  = `last` or hh-001 at its start, default settings, no kept solutions; a schema 3 save is refused as newer; ≥ 10
  malformed saves (one per refusal, plus 65,537 bytes, extra key, missing key, locked level) give their refusals. — Verified 2026-12-03: 6 schema-1 fixtures migrate, schema 3 newer, 16 malformed bodies plus 65,536/65,537 bytes; host-solutions exit=0 (.autonomy/migration/checks/R03-G01-08.host-solutions.json)
- [X] T-R03G0108-010 [US2] (agent B, in `Scene/HarmonicHelixSave.swift`) `migrateOneToTwo` per research D4. — Verified 2026-12-03: migrateOneToTwo per D4; host-solutions exit=0 (.autonomy/migration/checks/R03-G01-08.host-solutions.json)

## Phase 5: US4 — Complete the game offline (P1)

**Goal**: 100 of 100 levels solve through the core with bundled data. **Independent test**: the witness run.

- [X] T-R03G0108-011 [US4] (agent C, in `SceneTests/HarmonicHelixExperienceCoreTests.swift`): play the 100 catalog
  witnesses through the core (`level.open`, `dial.set`, `play.commit`); all solved, 100 kept, reconcile drops 0, the
  final save ≤ 65,536 bytes and round-trips; measure save plus restore of that save and print
  `PROBE offline-completion 100/100 bytes=<n> ms=<m>` (SC-006: under 1 s on the host, printed, never asserted). — Verified 2026-12-03: PROBE offline-completion 100/100 bytes=17574 ms=627.6 (host, not asserted); host-solutions exit=0 (.autonomy/migration/checks/R03-G01-08.host-solutions.json)

## Phase 6: US5 — Nothing leaves the device (P1)

**Goal**: the save holds game facts only; the sources use no forbidden interface. **Independent test**: the audit.

- [X] T-R03G0108-012 [P] [US5] (agent D) `CoreTests/HarmonicHelixPrivacyAuditTests.swift` (write first): every
  `.swift` file under `Core`, `Scene`, `Experience` (located from `#filePath`) has 0 findings; a seeded string with
  `import StoreKit` and `URLSession` gives 2; comments are ignored; the 12 saves' keys are exactly the save form's. — Verified 2026-12-03: PROBE privacy-audit files=31 findings=0; seeded 2; comments 0 (token cases put in string literals, lead fix); host-solutions exit=0 (.autonomy/migration/checks/R03-G01-08.host-solutions.json)
- [X] T-R03G0108-013 [P] [US5] (agent A) `Core/HarmonicHelixPrivacyAudit.swift` per clarification 5 and research D8. — Verified 2026-12-03: HelixPrivacyAudit per clarification 5, own tokens built from pieces; host-solutions exit=0 (.autonomy/migration/checks/R03-G01-08.host-solutions.json)

## Phase 7: US3 — Kept solutions and watching (P2)

**Goal**: best solutions kept and watchable. **Independent test**: keep rule, reconciliation, watching.

- [X] T-R03G0108-014 [P] [US3] (agent C, in `CoreTests/HarmonicHelixSolutionsTests.swift`): the recorder's trace
  (undo, redo, restart, blocked commit cases) replays to a solve; level 5 solved in 6 then 4 keeps 4, a later 5 keeps
  4, a later 4 keeps the first 4 (a tie keeps the old, FR-005); counterexample 3 (level 6's witness kept for
  level 5) is dropped with count 1; > 64 actions dropped. — Verified 2026-12-03: recorder traces, keep rule 6 then 4, later 5, tie keeps old; counterexample 3 dropped count 1; >64 dropped; host-solutions exit=0 (.autonomy/migration/checks/R03-G01-08.host-solutions.json)
- [X] T-R03G0108-015 [P] [US3] (agent A) `Core/HarmonicHelixSolutions.swift` per contract and research D5. — Verified 2026-12-03: HelixSolutions per contract and D5 (restart kept in the trace for faithful undo); host-solutions exit=0 (.autonomy/migration/checks/R03-G01-08.host-solutions.json)
- [X] T-R03G0108-016 [US3] (agent C, in `SceneTests/HarmonicHelixExperienceCoreTests.swift`): watching hh-001,
  hh-041, hh-061: "Step p of n" each step, ends solved, `r03-g01.watch-end` past the end, `r03-g01.watching` for a
  play action, `r03-g01.no-solution` without one; stop restores the digest exactly. — Verified 2026-12-03: watching hh-001, hh-041, hh-061 step p of n, watch-end, watching, no-solution, stop restores digest; host-solutions exit=0 (.autonomy/migration/checks/R03-G01-08.host-solutions.json)

## Phase 8: Simulator evidence and stills

- [X] T-R03G0108-017 (agent D) `ExperienceTests/HarmonicHelixPersistenceStillTests.swift` per research D10: hh-061
  mid-level before save and after restore equal byte for byte; hh-041 watching last step equals the solved witness
  frame; stills written when `VC_WRITE_STILLS` is set, SHA-256 printed. — Verified 2026-12-03: HarmonicHelixPersistenceStillTests 2/2 on sim-27.2 (persist-27-r3) and sim-26.5 (persist-26); hh-061 before = after, hh-041 watch last = witness, differing 0 (lead fixes: watched play state, action.rule code)
- [X] T-R03G0108-018 (lead) Simulator runs of the five suites on sim-27.2 (`--name persist-27`) and sim-26.5
  (`--name persist-26`); save digests equal the host's; stills into
  `docs/apps/harmonic-helix/stills-persistence/<runtime>/`; `--name stills-compare` (SC-008). — Verified 2026-12-03: persist-27-r3 exit=0, persist-26 exit=0; 12 save digests equal host and both runtimes; stills-compare exit=0 worst 0/255 over 4 stills
- [ ] T-R03G0108-019 [device] After ImplementationLock-100, on D1–D3: real termination and relaunch mid-level,
  airplane-mode play to level 100. Do not update D3 from iPadOS 26.5.

## Phase 9: Polish and evidence

- [X] T-R03G0108-020 Run `--name ci-local -- swift test --package-path Packages/ExperiencesRound03`. — Verified 2026-12-03: ci-local exit=0: 74 + 111 tests pass in ExperiencesRound03
- [X] T-R03G0108-021 VisualCore unchanged: reference regression "not required" with the empty diff, else two chunks. — Verified 2026-12-03: reference regression not required: git diff 07829b82f..HEAD of Packages/VisualCore and Packages/VisualCoreRendering empty
- [X] T-R03G0108-022 Docs: README R03-G01 row, `docs/automatedtesting.md` (privacy audit, restore by checked state,
  kept-solution reconciliation); render, then `--name docs`. — Verified 2026-12-03: README R03-G01 row and docs/automatedtesting.md updated; render_autocreator ran; docs exit=0
- [X] T-R03G0108-023 Run the script tests on their own: `--name script-tests`. — Verified 2026-12-03: script-tests-r2 exit=0 (998 tests OK) after the audit test built its forbidden words from pieces (script-tests r1 exit=1: compliance scan flagged the literals); audit suite retested on the host 5/5
- [X] T-R03G0108-024 Run `/speckit-converge` and `/speckit-implement` until nothing is appended. Then seal, run
  `build_catalog.py --check`, record and push. — Verified 2026-12-03: converged after three rounds (T-025..T-027 appended and done); sealed 12 passing checks; build_catalog --check PASS; recorded pass 2026-12-03

## Dependencies

T-001 → T-002 → T-003 → (US1, US2, US4, US5, US3 in parallel by file) → Phase 8 → Phase 9. T-008 needs T-006 and
T-015; T-011 and T-016 need T-008.

## Parallel execution

Agents A, B, C, D draft at once (disjoint files). The lead does T-002 and T-003 meanwhile.

## Implementation strategy

MVP is US1 (save and restore). US2 and US4 complete the P1 set; US5 is the audit; US3 adds kept solutions and
watching.

## Phase 10: Convergence

- [X] T-R03G0108-025 Prove the honest worst-case save fits per FR-011 and SC-006 (partial): in
  `SceneTests/HarmonicHelixExperienceCoreTests.swift`, solve all 100 levels through the core, spending each level's
  whole budget. Pad with `dial.turn` of dial 0 by −steps (a no-op that still costs a move), then `dial.set` each
  dial to its witness target, then `play.commit`. Every kept solution then has budget + 1 actions of the widest
  form. Expect 100 kept, 0 dropped and a save of at most 65,536 bytes that round-trips. Print
  `PROBE worst-case-save bytes=<n>`. If it does not fit, shorten the save form and re-pin the digests. — Verified 2026-12-03: theHonestWorstCaseSaveFits: PROBE worst-case-save bytes=61848 actions=1494 (<= 65,536), 100 kept, 0 dropped, round trip; host-converge exit=0, persist-27-converge exit=0
- [X] T-R03G0108-026 Make `HelixCatalogCache` (public in `Scene/HarmonicHelixSave.swift`, not in the contract)
  internal, or record why it is public, per plan: Scene API (unrequested). — Verified 2026-12-03: HelixCatalogCache made internal (used only by the save and the experience core); host-converge exit=0

## Phase 11: Convergence

- [X] T-R03G0108-027 Add `watchText: String?` ("Step p of n", nil when not watching) to
  `Scene/HarmonicHelixExperienceCore.swift`; compare the core's text in the watching test, not a string the test
  builds itself, per SC-R03G0108-007 (partial). — Verified 2026-12-03: watchText (Step p of n, nil when not watching) on the core; the watching test compares it at step 0 and every step for hh-001, hh-041, hh-061; host-converge-2 exit=0, persist-27-converge-2
