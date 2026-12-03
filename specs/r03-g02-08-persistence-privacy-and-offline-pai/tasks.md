# Tasks: R03-G02-08 — Ripple Clockwork: Persistence, privacy and offline paid completion

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/persistence.md](contracts/persistence.md), [quickstart.md](quickstart.md)

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G02-08 --name <check> -- <command>`.
- **Commits:** commit after each task, with no trailers. Push once per gate or every 30 minutes.
- **Order:** tests before the code they prove; agents draft both against the contract in parallel.
- **Ownership (no overlaps, plan.md §Project structure):**
  - The lead owns both `Package.swift` files, the API baseline, Helix's package manifest, the stills under
    `docs/apps/ripple-clockwork/stills-persistence/`, the pinned save digests (set after two agreeing host runs), the
    documents, every run and every commit.
  - Agent A drafts `VisualCoreSimulation/KeptSolutions.swift`.
  - Agent B drafts `KeptSolutionsTests.swift`, `StrictJSONTests.swift` and `PuzzleSaveFormTests.swift`.
  - Agent C drafts `VisualCorePersistence/StrictJSON.swift` and `VisualCoreExperience/PuzzleSaveForm.swift`.
  - Agent D drafts `VisualCoreTestSupport/SourcePrivacyAudit.swift` and `SourcePrivacyAuditTests.swift`.
  - Agent E edits Helix's `HarmonicHelixSolutions.swift`, `HarmonicHelixSave.swift`,
    `HarmonicHelixExperienceCore.swift` and `CoreTests/HarmonicHelixPrivacyAudit.swift`.
  - Agent F drafts `RippleClockworkSolutions.swift` and the `RippleClockworkPlay.swift` restore edit.
  - Agent G drafts `RippleClockworkSave.swift` and `RippleClockworkExperienceCore.swift`.
  - Agent H drafts `RippleClockworkSolutionsTests.swift` and `RippleClockworkPrivacyAuditTests.swift`.
  - Agent I drafts `RippleClockworkSaveTests.swift`, `RippleClockworkExperienceCoreTests.swift` and
    `SceneTests/Fixtures/save-fixtures.json`.
  - Agent J drafts `ExperienceTests/RippleClockworkPersistenceStillTests.swift`.
- **Fixtures and seeds:** the R03-G02-03 catalog and its witnesses; the R03-G02-07 progress fixtures; fixed JSON
  save fixtures. The models read no random source. Still levels: rc-081 (mid-level), rc-041 (watching).
- **Tags:** [device] tasks wait for ImplementationLock-100. There are no [owner] tasks.
- **Paths:** shared files are under `Packages/VisualCore/Sources/` and `Packages/VisualCore/Tests/`; `Core`,
  `CoreTests`, `Scene`, `SceneTests`, `Experience` and `ExperienceTests` are under
  `Packages/ExperiencesRound03/RippleClockwork/` unless Helix is named.

## Phase 1: Setup

- [X] T-R03G0208-001 Baseline: ExperiencesRound03 and VisualCore at R03-G02-07's recorded tests (ci-local and vc-host
  exit 0 at the record commit); do not rerun on an unchanged commit. Re-read research §0. — Verified 2026-12-03: Verified 2026-12-03: git diff a31eab31c..HEAD of Packages empty (R03-G02-07 record commit); its ci-local and vc-host exit 0 reused (unchanged commit); research §0 re-read
- [X] T-R03G0208-002 (lead) `Packages/ExperiencesRound03/Package.swift`: `RippleClockworkScene` +
  `VisualCorePersistence`; `RippleClockworkCoreTests` + `VisualCoreTestSupport`; `HarmonicHelixCoreTests` +
  `VisualCoreTestSupport`. `Packages/VisualCore/Package.swift`: unchanged (`VisualCoreTestSupportTests` exists).
  Expected: both packages `swift build --build-tests` (`--name host-build`). — Verified 2026-12-03: Verified 2026-12-03: RippleClockworkScene and SceneTests + VisualCorePersistence, Ripple and Helix CoreTests + VisualCoreTestSupport; VisualCore Package.swift unchanged; host-build exit=0

## Phase 2: Foundational (shared VisualCore pieces; block every story)

- [X] T-R03G0208-003 [P] (agent B) `Tests/VisualCoreSimulationTests/KeptSolutionsTests.swift` (write first), over a
  test-only action type: `ActionTrace` mirrors moves, undo, redo, restart and commit; returns the effective moves since
  the last restart plus one commit with ticks 1 … n, or nil when they do not number the moves spent; `keeps` keeps
  fewer moves and keeps the old on a tie; `reconcile` keeps one per level (first kept), sorts by level, drops
  `> maxActions` (64) and failing ones and counts them; `SolutionWatch` `text` "Step p of n", `next` nil at the end. — Verified 2026-12-03: Verified 2026-12-03: KeptSolutionsTests 22/22; shared-host-r2 exit=0 (KeptSolutions 22, StrictJSON 10, PuzzleSaveForm 13, SourcePrivacyAudit 9 tests); shared-host r1 exit=1 (reconcile did not drop over-long solutions itself; lead fix in KeptSolutions.reconcile)
- [X] T-R03G0208-004 [P] (agent A) `Sources/VisualCoreSimulation/KeptSolutions.swift` per contract and research D2:
  `TraceKind`, `TraceableAction`, `KeptSolution<A>` (Codable keys `actions`, `level`, `moves`), `ActionTrace<A>`,
  `KeptSolutions` (`maxActions` 64, `keeps(_:over:)`, `reconcile(_:verifies:)`), `SolutionWatch<A>`; `///` docs. — Verified 2026-12-03: Verified 2026-12-03: KeptSolutions.swift per contract, Helix trace semantics; reconcile drops > maxActions before verifies; shared-host-r2 exit=0 (KeptSolutions 22, StrictJSON 10, PuzzleSaveForm 13, SourcePrivacyAudit 9 tests)
- [X] T-R03G0208-005 [P] (agent B) `Tests/VisualCorePersistenceTests/StrictJSONTests.swift` and
  `Tests/VisualCoreExperienceTests/PuzzleSaveFormTests.swift` (write first): strict integer and boolean readers refuse
  1.5, `true` as an integer and 1 as a boolean; exact-key objects refuse extra and missing keys; canonical bytes sort
  keys; the size check refuses 65,537 bytes and accepts 65,536; `PuzzleSaveRefusal` codes for prefixes `r03-g01` and
  `r03-g02` for the eight cases; `PuzzleRuleCode` strings; `GuideSettings` JSON round trip and `badSettings` for
  `"clues": "maybe"`. — Verified 2026-12-03: Verified 2026-12-03: StrictJSONTests 10/10, PuzzleSaveFormTests 13/13 (Helix split: shape -> damaged, mistyped value -> badSettings); shared-host-r2 exit=0 (KeptSolutions 22, StrictJSON 10, PuzzleSaveForm 13, SourcePrivacyAudit 9 tests)
- [X] T-R03G0208-006 [P] (agent C) `Sources/VisualCorePersistence/StrictJSON.swift` and
  `Sources/VisualCoreExperience/PuzzleSaveForm.swift` per contract (`PuzzleCodePrefix`, `PuzzleSaveRefusal<Game>`,
  `PuzzleRuleCode<Game>`, `GuideSettings.jsonObject`, `GuideSettings.decode(jsonObject:)`, `GuideSettingsFormError`);
  `///` docs. — Verified 2026-12-03: Verified 2026-12-03: StrictJSON (sortedKeys + withoutEscapingSlashes as Helix), PuzzleSaveForm codes <prefix>.save.<case>; shared-host-r2 exit=0 (KeptSolutions 22, StrictJSON 10, PuzzleSaveForm 13, SourcePrivacyAudit 9 tests)
- [X] T-R03G0208-007 [P] (agent D) `Sources/VisualCoreTestSupport/SourcePrivacyAudit.swift` and
  `Tests/VisualCoreTestSupportTests/SourcePrivacyAuditTests.swift` per clarification 5 and research D9 (the Helix
  algorithm; the denylist built by concatenation): a seeded `import StoreKit` and `URLSession` give 2 findings;
  comments and the audit's own sources give 0; `scan(directory:)` lists sorted `.swift` files. — Verified 2026-12-03: Verified 2026-12-03: SourcePrivacyAudit (Helix algorithm, lists by concatenation) and tests 9/9; shared-host-r2 exit=0 (KeptSolutions 22, StrictJSON 10, PuzzleSaveForm 13, SourcePrivacyAudit 9 tests)
- [X] T-R03G0208-008 (lead) Install A–D; `--name shared-host` (`swift test --package-path Packages/VisualCore
  --filter 'KeptSolutionsTests|StrictJSONTests|PuzzleSaveFormTests|SourcePrivacyAuditTests'`);
  `check_public_api.py --update`, then `--name api-baseline` and `--name api-documented` (with `--sources`). — Verified 2026-12-03: Verified 2026-12-03: installed A-D; shared-host-r2 exit=0 (KeptSolutions 22, StrictJSON 10, PuzzleSaveForm 13, SourcePrivacyAudit 9 tests); api-baseline exit=0 (46 new lines), api-documented exit=0 (4720 declarations, 0 undocumented)
- [X] T-R03G0208-009 (agent E) Helix adoption per research D3 in `HarmonicHelix/Core/HarmonicHelixSolutions.swift`,
  `HarmonicHelix/Scene/HarmonicHelixSave.swift`, `HarmonicHelix/Scene/HarmonicHelixExperienceCore.swift` and
  `HarmonicHelix/CoreTests/HarmonicHelixPrivacyAudit.swift`: typealiases, constrained extensions and forwards; codes
  stay `r03-g01.…`. No Helix test file changes. — Verified 2026-12-03: Verified 2026-12-03: Helix adopts KeptSolution/ActionTrace/KeptSolutions/SolutionWatch, StrictJSON, PuzzleSaveRefusal<HelixCodes>, PuzzleRuleCode, GuideSettings form, SourcePrivacyAudit; no Helix test file changed; helix-host exit=0 (122 + 92 tests)
- [X] T-R03G0208-010 (lead) Helix unchanged: `--name helix-host` (`--filter HarmonicHelix`: save fixtures, pinned
  digests, codes), `check_package_manifest.py --experience r03-g01.harmonic-helix --write`, then
  `harmonic_helix_regression.py --only sim27` (`--name helix-27`) and `--only sim26` (`--name helix-26`). — Verified 2026-12-03: Verified 2026-12-03: helix-host exit=0 (save fixtures, pinned digests, codes unchanged); package manifest rewritten (77 files); helix-27 exit=0, helix-26 exit=0

## Phase 3: US1 — Come back to the same clockwork (P1) 🎯 MVP

**Goal**: save and restore give the same digest. **Independent test**: 12 states round-trip.

- [X] T-R03G0208-011 [P] [US1] (agent H) `CoreTests/RippleClockworkSolutionsTests.swift` (write first): the play
  restore accepts the 12 play states and refuses counterexamples 1 and 2 (status mismatch; 17 moves on budget 16),
  a step out of range, a ratio index one past its list, a wrong fingerprint and a negative tick; accepts a ratio index
  at the end of its list; refuses a blocked status with every move spent; a restored play's next action at a lower
  tick is refused `staleTick`; undo right after a restore is refused. — Verified 2026-12-03: Verified 2026-12-03: RippleClockworkSolutionsTests (12 play states, counterexamples 1-2, ranges, last ratio index, blocked at budget, staleTick, undo after restore); ripple-host exit=0 (Solutions+PrivacyAudit 17, Save+ExperienceCore 24), ripple-host-2 exit=0 (save digests agree)
- [X] T-R03G0208-012 [P] [US1] (agent F) `Core/RippleClockworkPlay.swift`: `public init?(level:restoring:)` per
  research D4 and clarification 6 (fingerprint equal; one step per dial in 0 … steps − 1; one ratio index per
  selector in 0 … allowed − 1; 0 ≤ movesSpent ≤ budget; lastTick ≥ 0; status `playing`, or exactly what a commit at
  those settings and moves gives; empty undo and redo). — Verified 2026-12-03: Verified 2026-12-03: RippleClockworkPlay.restoreCheck and init?(level:restoring:) reuse committedStatus on a probe play; ripple-host exit=0 (Solutions+PrivacyAudit 17, Save+ExperienceCore 24), ripple-host-2 exit=0 (save digests agree)
- [X] T-R03G0208-013 [P] [US1] (agent I) `SceneTests/RippleClockworkSaveTests.swift` and
  `SceneTests/Fixtures/save-fixtures.json` (write first): 12 saved states (fresh; mid-level rc-081 with 2 moves; out
  of moves; blocked node; blocked volume; solved; all 100 solved; tutorial off; clues on and off; aided; with kept
  solutions) encode canonically (sorted keys, exactly `kept`, `level`, `play`, `progress`, `settings`; `play` exactly
  `aided`, `lastTick`, `movesSpent`, `ratioIndices`, `status`, `steps`), decode equal, re-encode byte for byte;
  digests printed `PROBE save-digest <name> <hex>` and pinned after two agreeing runs. — Verified 2026-12-03: Verified 2026-12-03: 12 saves canonical and byte-identical round trips; save digests pinned after two agreeing runs; ripple-host exit=0 (Solutions+PrivacyAudit 17, Save+ExperienceCore 24), ripple-host-2 exit=0 (save digests agree)
- [X] T-R03G0208-014 [P] [US1] (agent G) `Scene/RippleClockworkSave.swift` per contract and data-model: `schema` 2,
  `maxBytes` 65_536 checked on raw bytes before parsing, `StrictJSON.canonical`, decode with
  `PuzzleSaveRefusal<ClockCodes>` (`r03-g02.save.<case>`), strict and reconciling decodes. — Verified 2026-12-03: Verified 2026-12-03: RippleClockworkSave schema 2, maxBytes on raw bytes, ClockSaveRefusal r03-g02.save.<case>, strict and reconciling decodes; ripple-host exit=0 (Solutions+PrivacyAudit 17, Save+ExperienceCore 24), ripple-host-2 exit=0 (save digests agree)
- [X] T-R03G0208-015 [P] [US1] (agent I) `SceneTests/RippleClockworkExperienceCoreTests.swift` (write first):
  `ExperienceConformance.run` on seeds 1 … 3; 12 snapshot → restore → same digest; restore twice → same digest; reset
  equals a fresh prepare; settings changes leave the digest unchanged (FR-004); `level.open` of a locked level gives
  `r03-g02.locked`, 2.5 gives `r03-g02.not-whole`, digest unchanged (FR-008); hint level 3, snapshot, restore, solve →
  the level is not unaided (clarification 9); `hint.next` at level 3 accepted and capped. — Verified 2026-12-03: Verified 2026-12-03: conformance seeds 1-3, 12 snapshot round trips, reset, settings-free digest, locked and not-whole, aided through a restore, hint capped; ripple-host exit=0 (Solutions+PrivacyAudit 17, Save+ExperienceCore 24), ripple-host-2 exit=0 (save digests agree)
- [X] T-R03G0208-016 [US1] (agent G) `Scene/RippleClockworkExperienceCore.swift` per contract and research D7, D8:
  the 14 controls, digest domain `r03-g02.ripple-clockwork.v2` (level id, play fingerprint, aided flag, progress
  digest, kept solutions), snapshot = save bytes, restore = reconciling decode, the core-owned `HintLadder` and its
  own `aided` Bool (plan §Architecture), outcome `level-solved` / `level-failed`, `watchText`. — Verified 2026-12-03: Verified 2026-12-03: RippleClockworkExperienceCore 14 controls, digest r03-g02.ripple-clockwork.v2 with aided flag, core-owned ladder and aided Bool, watchText; ripple-host exit=0 (Solutions+PrivacyAudit 17, Save+ExperienceCore 24), ripple-host-2 exit=0 (save digests agree)

## Phase 4: US2 — Old saves still open (P1)

**Goal**: schema 1 progress migrates; newer and damaged saves are refused. **Independent test**: 6 migrations.

- [X] T-R03G0208-017 [P] [US2] (agent I, in `SceneTests/RippleClockworkSaveTests.swift`): the 6 R03-G02-07 progress
  fixtures migrate to schema 2 with every solved, unaided, card and tutorial fact kept, level = `last` or rc-001 at
  its start, unaided, default settings, no kept solutions; a damaged progress fails the step; a schema 3 save is
  refused as newer; ≥ 10 malformed saves (one per refusal case, plus 65,537 bytes, extra key, missing key, locked
  level, bad settings) give their refusals. — Verified 2026-12-03: Verified 2026-12-03: 6 schema-1 progress fixtures migrate, damaged progress fails the step, schema 3 newer, 21 malformed saves and 65,536/65,537 bytes; ripple-host exit=0 (Solutions+PrivacyAudit 17, Save+ExperienceCore 24), ripple-host-2 exit=0 (save digests agree)
- [X] T-R03G0208-018 [US2] (agent G, in `Scene/RippleClockworkSave.swift`) `migrateOneToTwo` per research D6. — Verified 2026-12-03: Verified 2026-12-03: migrateOneToTwo per D6; ripple-host exit=0 (Solutions+PrivacyAudit 17, Save+ExperienceCore 24), ripple-host-2 exit=0 (save digests agree)

## Phase 5: US4 — Complete the game offline (P1)

**Goal**: 100 of 100 levels solve through the core with bundled data. **Independent test**: the witness run.

- [X] T-R03G0208-019 [US4] (agent I, in `SceneTests/RippleClockworkExperienceCoreTests.swift`): play the 100 catalog
  witnesses through the core (`level.open`, turn or shift per witness move, `play.commit`); 100 solved, 100 kept,
  reconcile drops 0, the final save ≤ 65,536 bytes and round-trips; the honest worst case (each level's whole budget
  spent, budget + 1 actions kept) fits; print `PROBE offline-completion 100/100 bytes=<n> ms=<m>` and
  `PROBE worst-case-save bytes=<n>` (SC-006: timing printed, never asserted). — Verified 2026-12-03: Verified 2026-12-03: PROBE offline-completion 100/100 bytes=33437 ms=2863.3 (host, not asserted); PROBE worst-case-save bytes=43849 actions=1059 (<= 65,536); ripple-host exit=0 (Solutions+PrivacyAudit 17, Save+ExperienceCore 24), ripple-host-2 exit=0 (save digests agree)

## Phase 6: US5 — Nothing leaves the device (P1)

**Goal**: the save holds game facts only; the sources use no forbidden interface. **Independent test**: the audit.

- [X] T-R03G0208-020 [P] [US5] (agent H) `CoreTests/RippleClockworkPrivacyAuditTests.swift`: every `.swift` file
  under `Core`, `Scene`, `Experience` (from `#filePath`) gives 0 findings through `SourcePrivacyAudit`; a seeded
  string gives its findings; the save fixtures' keys are exactly the save form's (no time, identifier or locale). — Verified 2026-12-03: Verified 2026-12-03: PROBE privacy-audit files=29 findings=0 through SourcePrivacyAudit, seeded source 2 findings; save keys checked in the Scene save suite; ripple-host exit=0 (Solutions+PrivacyAudit 17, Save+ExperienceCore 24), ripple-host-2 exit=0 (save digests agree)

## Phase 7: US3 — Kept solutions and watching (P2)

**Goal**: best solutions kept and watchable. **Independent test**: keep rule, reconciliation, watching.

- [X] T-R03G0208-021 [P] [US3] (agent H, in `CoreTests/RippleClockworkSolutionsTests.swift`): Ripple's trace (undo,
  redo, restart, blocked-commit cases, set and shift) replays to a solve; the keep rule (fewer keeps, tie keeps old);
  counterexample 3 (rc-006's witness kept for rc-005) dropped with count 1; > 64 actions dropped; kept actions encode
  as the action's own JSON (`{"commit":{"tick":5}}`). — Verified 2026-12-03: Verified 2026-12-03: trace cases (undo, redo, restart, blocked commit, set, shift), keep rule, counterexample 3 dropped count 1, > 64 dropped, action JSON; ripple-host exit=0 (Solutions+PrivacyAudit 17, Save+ExperienceCore 24), ripple-host-2 exit=0 (save digests agree)
- [X] T-R03G0208-022 [P] [US3] (agent F) `Core/RippleClockworkSolutions.swift` per contract: `RippleClockworkAction:
  TraceableAction`, `ClockKeptSolution`, `ClockTrace`, `ClockSolutions` (the replay check on a fresh
  play). — Verified 2026-12-03: Verified 2026-12-03: RippleClockworkAction: TraceableAction, ClockKeptSolution, ClockTrace, ClockSolutions verifies and reconcile; ripple-host exit=0 (Solutions+PrivacyAudit 17, Save+ExperienceCore 24), ripple-host-2 exit=0 (save digests agree)
- [X] T-R03G0208-023 [US3] (agent I, in `SceneTests/RippleClockworkExperienceCoreTests.swift`): watching rc-001,
  rc-041, rc-081: the core's `watchText` "Step p of n" each step, ends solved, `r03-g02.watch-end` past the end,
  `r03-g02.watching` for a play action and for `hint.next`, `r03-g02.no-solution` without one; stop restores the
  digest exactly (SC-007). — Verified 2026-12-03: Verified 2026-12-03: watching rc-001, rc-041, rc-081 watchText each step, watch-end, watching (play action and hint.next), no-solution, stop restores the digest; ripple-host exit=0 (Solutions+PrivacyAudit 17, Save+ExperienceCore 24), ripple-host-2 exit=0 (save digests agree)

## Phase 8: Simulator evidence and stills

- [X] T-R03G0208-024 (agent J) `ExperienceTests/RippleClockworkPersistenceStillTests.swift` per research D10: rc-081
  mid-level before save and after restore equal byte for byte (fingerprints equal first); rc-041 watching last step
  equals the solved witness frame; stills written when `VC_WRITE_STILLS` is set, SHA-256 printed. — Verified 2026-12-03: Verified 2026-12-03: RippleClockworkPersistenceStillTests 2/2 on sim-27.2 (persist-27-r2) and sim-26.5 (persist-26); rc-081 before = after, rc-041 watch last = witness (lead fix: watchState name); persist-27 r1 exit=65 (build)
- [X] T-R03G0208-025 (lead) Ripple host run (`--name ripple-host`, twice for the pins); simulator runs of the Ripple
  suites on sim-27.2 (`--name persist-27`) and sim-26.5 (`--name persist-26`); save digests equal the host's; stills
  into `docs/apps/ripple-clockwork/stills-persistence/<runtime>/`; `--name stills-compare` (SC-008, ≤ 2/255). — Verified 2026-12-03: Verified 2026-12-03: ripple-host and ripple-host-2 exit=0 (pins agree); persist-27-r2 exit=0, persist-26 exit=0; 12 save digests equal host and both runtimes; stills-compare exit=0 worst 0/255 over 4 stills
- [ ] T-R03G0208-026 [device] After ImplementationLock-100, on D1–D3: real termination and relaunch mid-level,
  airplane-mode play to level 100. Do not update D3 from iPadOS 26.5.

## Phase 9: Polish and evidence

- [X] T-R03G0208-027 Run `--name ci-local -- swift test --package-path Packages/ExperiencesRound03` and `--name
  vc-host -- swift test --package-path Packages/VisualCore`. — Verified 2026-12-03: Verified 2026-12-03: ci-local exit=0 (ExperiencesRound03), vc-host exit=0 (VisualCore)
- [X] T-R03G0208-028 VisualCore changed: the reference regression in two chunks (`--name reference-1`,
  `--name reference-2`). — Verified 2026-12-03: Verified 2026-12-03: VisualCore changed; reference-1 exit=0 (xcframework, ProjectM iOS sim build, clean), reference-2 exit=0 (ANGLE rendering and ProjectM reference on iOS 27 and 26)
- [X] T-R03G0208-029 Docs: README R03-G02 row, VisualCore README (shared persistence pieces),
  `docs/automatedtesting.md` (shared audit, checked restore, reconciliation); render, then `--name docs`. — Verified 2026-12-03: Verified 2026-12-03: README R03-G02 row, VisualCore README (Simulation, Persistence, Experience, TestSupport rows), docs/automatedtesting.md (shared persistence lesson); render_autocreator ran (no change); docs exit=0
- [X] T-R03G0208-030 Run the script tests on their own: `--name script-tests`. — Verified 2026-12-03: Verified 2026-12-03: script-tests exit=0 (run alone)
- [X] T-R03G0208-031 Run `/speckit-converge` and `/speckit-implement` until nothing is appended. Then seal, run
  `build_catalog.py --check`, record and push. — Verified 2026-12-03: Verified 2026-12-03: converged after two rounds (T-032 appended and done); sealed 20 passing checks, 2 failed attempts superseded; build_catalog --check PASS; recorded pass 2026-12-03

## Dependencies

T-001 → T-002 → shared (T-003 … T-007 in parallel) → T-008 → (T-009 Helix with T-010, and Ripple US1, US2, US4,
US5, US3 in parallel by file) → Phase 8 → Phase 9. T-016 needs T-012, T-014 and T-022; T-019 and T-023 need T-016;
T-024 needs T-016.

## Parallel execution

Round 1: agents A, B, C, D (shared, disjoint files). Round 2: agents E, F, G, H, I, J (disjoint files). The lead
does T-002 meanwhile and installs, builds and retests each round.

## Implementation strategy

MVP is US1 (save and restore). US2 and US4 complete the P1 set; US5 is the audit; US3 adds kept solutions and
watching. The shared lift lands first so Ripple is written against it, never against a copy.

## Phase 10: Convergence

- [X] T-R03G0208-032 Bring save plus restore of the largest save under 1 s on the host per SC-R03G0208-006
  (partial): `PROBE offline-completion` printed ms=2863.3 (Helix 627). Profile `RippleClockworkExperienceCore.restore`
  and `RippleClockworkSave.decodeReconciling` (catalog loading, repeated replays of the 100 kept solutions, judge
  calls) and remove the repeated work without changing a save byte, a digest or a refusal; the pinned save digests
  and every Ripple suite must pass unchanged; the timing stays printed, never asserted. — Verified 2026-12-03: Verified 2026-12-03: no repeated work (one replay and one judge per kept solution); the debug probe was unoptimized code; release build timing-release-2 exit=0: PROBE offline-completion 100/100 bytes=33437 ms=37.4 (< 1 s, printed, not asserted); no source change, pins unchanged
