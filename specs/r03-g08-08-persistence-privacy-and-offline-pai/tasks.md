# Tasks: R03-G08-08 — Phase Prism: Persistence, privacy and offline paid completion

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/persistence.md](contracts/persistence.md), [quickstart.md](quickstart.md)

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G08-08 --name <check> -- <command>`, with
  relative paths only and a new name for each run.
- **Commits:** commit after each task with explicit paths and no trailers; `prepush_scan.py` before every push.
- **Order:** tests before the code they prove; agents draft both against the contract in parallel.
- **Ownership (no overlaps, plan.md §Project structure):**
  - The lead owns `Packages/VisualCore/Sources/VisualCoreExperience/PuzzleSession.swift` (L1),
    `Packages/ExperiencesRound03/Package.swift`, the API baseline, the package manifests, the stills under
    `docs/apps/phase-prism/stills-persistence/`, the pinned save digests (set after two agreeing host runs), the
    documents, every run and every commit.
  - Agent B drafts `Packages/VisualCore/Tests/VisualCoreExperienceTests/PuzzleMoveResultTests.swift` (new).
  - Agent H edits `perform(_:on:)` only in `BesselFountain/Scene/BesselFountainSave.swift`,
    `GradientLocksmith/Scene/GradientLocksmithSave.swift` and `ColorAlchemySpires/Scene/ColorAlchemySpiresSave.swift`.
  - Agent I edits `perform(_:on:)` only in `PrismSymphony/Scene/PrismSymphonySave.swift`,
    `RippleClockwork/Scene/RippleClockworkSave.swift` and `HarmonicArchipelago/Scene/HarmonicArchipelagoSave.swift`.
  - Agent C drafts `Core/PhasePrismSolutions.swift` and the `Core/PhasePrismPlay.swift` restore and parser edit.
  - Agent D drafts `Scene/PhasePrismSave.swift` and `Scene/PhasePrismExperienceCore.swift`.
  - Agent E drafts `CoreTests/PhasePrismSolutionsTests.swift`, `CoreTests/PhasePrismPlayRestoreTests.swift` and
    `CoreTests/PhasePrismPrivacyAuditTests.swift`.
  - Agent F drafts `SceneTests/PhasePrismSaveTests.swift`, `SceneTests/PhasePrismExperienceCoreTests.swift` and
    `SceneTests/Fixtures/save-fixtures.json`.
  - Agent G drafts `ExperienceTests/PhasePrismPersistenceStillTests.swift`.
  - Agents draft in the scratchpad only; they never build, test or commit. The lead installs and retests every draft.
- **Fixtures and seeds:** the R03-G08-03 catalog (`Core/Resources/PhasePrismCurriculum.json`) and its witnesses; the
  R03-G08-07 progress fixtures (`CoreTests/Fixtures/progress-fixtures.json`); fixed JSON save fixtures. Nothing reads
  a random source. Still levels: pp-081 (first 3 witness turns), pp-041 (watching).
- **Tags:** [device] tasks wait for ImplementationLock-100. There are no [owner] tasks.
- **Paths:** shared files are under `Packages/VisualCore/`; game files are under `Packages/ExperiencesRound03/`;
  `Core`, `CoreTests`, `Scene`, `SceneTests`, `Experience` and `ExperienceTests` are under
  `Packages/ExperiencesRound03/PhasePrism/`.

## Phase 1: Setup

- [X] T-R03G0808-001 Baseline: ExperiencesRound03 and VisualCore at R03-G08-07's recorded tests (its record commit
  aabd8e4ee); do not rerun on an unchanged commit. Re-read research §0. Expected: `git diff aabd8e4ee..HEAD --
  Packages` is empty. — Verified 2026-12-11: git diff aabd8e4ee..HEAD -- Packages empty before the edits; R03-G08-07 record aabd8e4ee is the baseline
- [X] T-R03G0808-002 (lead) `Packages/ExperiencesRound03/Package.swift`: `PhasePrismScene` + `VisualCorePersistence`;
  `PhasePrismCoreTests` + `VisualCoreTestSupport` and `VisualCoreExperience`; `PhasePrismSceneTests` +
  `VisualCorePersistence` (Phase Prism has no package manifest before its packaging gate R03-G08-10). Expected:
  `--name host-build` (`swift build --build-tests --package-path Packages/ExperiencesRound03`) exit 0. — Verified 2026-12-11: run-check host-build exit_code 0 (swift build --build-tests, ExperiencesRound03 with Persistence on Scene/SceneTests, TestSupport+Experience on CoreTests)

## Phase 2: Foundational (shared L1 and its six adopters)

- [X] T-R03G0808-003 [P] (agent B) `Packages/VisualCore/Tests/VisualCoreExperienceTests/PuzzleMoveResultTests.swift`
  (write first), with a minimal test action whose `traceKind` covers move, undo, redo, restart and commit: a failure
  gives `.rejected(reason(failure))`; a success of a move, undo, redo or restart gives `.moved`; a success of a commit
  gives `.committed(solved: true)` when `solved(state)` and `.committed(solved: false)` otherwise; `reason` is not
  called on success and `solved` is not called for a non-commit or a failure. — Verified 2026-12-11: PuzzleMoveResultTests (3 tests) pass in run-check shared-host exit_code 0
- [X] T-R03G0808-004 (lead) `Packages/VisualCore/Sources/VisualCoreExperience/PuzzleSession.swift` per
  contracts/persistence.md: `extension PuzzleMoveResult { public init<Action: TraceableAction, State, Failure: Error>(
  _ action: Action, _ result: Result<State, Failure>, reason: (Failure) -> String, solved: (State) -> Bool) }` with
  `///` docs and the file header updated. — Verified 2026-12-11: L1 in PuzzleSession.swift; shared-host exit_code 0 (105 tests, 8 suites)
- [X] T-R03G0808-005 (lead) Install B; `--name shared-host` (`swift test --package-path Packages/VisualCore --filter
  'PuzzleMoveResultTests|PuzzleSessionTests|PuzzleSaveTests|PuzzleExperienceCoreTests'`); `check_public_api.py
  --update`, then `--name api-baseline` and `--name api-documented` (with `--sources Packages/VisualCore/Sources`). — Verified 2026-12-11: shared-host exit_code 0; api-baseline exit_code 0 after --update (one added line, the L1 init); api-documented-3 exit_code 0
- [X] T-R03G0808-006 [P] (agents H and I) In each of the six `<Game>Save.swift` files named under Ownership, the body
  of `perform(_:on:)` becomes `PuzzleMoveResult(action, play.apply(action), reason: { $0.reason.rawValue }, solved:
  { <the game's solved test on the success value> })` (Harmonic Archipelago's success value is its status itself);
  the `///` doc says it uses L1; nothing else in the file changes; each game's commit action's `traceKind` is
  `.commit` (checked by reading its `TraceableAction` conformance). — Verified 2026-12-11: six perform bodies use L1 (diff only in perform and its doc); every commit traceKind .commit; adopters-a/b exit_code 0
- [X] T-R03G0808-007 (lead) The six adopters unchanged: `--name adopters-a` (`swift test --package-path
  Packages/ExperiencesRound03 --filter '(BesselFountain|GradientLocksmith|ColorAlchemySpires)(Save|ExperienceCore)
  Tests'`) and `--name adopters-b` (`'(PrismSymphony|RippleClockwork|HarmonicArchipelago)(Save|ExperienceCore)
  Tests'`): every save fixture, pinned digest and refusal code as before; no test file changes; the six package
  manifests rewritten (`--write`) in the same commit. — Verified 2026-12-11: adopters-a exit_code 0 (12 suites) and adopters-b exit_code 0 (6 suites), no test file changed; six package manifests rewritten with --write

## Phase 3: US1 — Come back to the same crystal (P1) 🎯 MVP

**Goal**: save and restore give the same digest. **Independent test**: 12 states round-trip.

- [X] T-R03G0808-008 [P] [US1] (agent E) `CoreTests/PhasePrismPlayRestoreTests.swift` (write first): the play
  restore accepts the 12 play states of US1 (built from witnesses and the step lists of spec Session 2026-12-11 Q3,
  each outcome kind asserted first: pp-001 five −1 turns open at 5/5; pp-001 witness, +1, commit `failedCommit
  beadDim:0,2,0,8/16`; pp-021 chamber 1 −1, commit `failedCommit trapLit…`; pp-021 witness, commit `solved`) and
  refuses counterexample 1 (pp-002 `solved` at [1, 3]: `statusMismatch`), counterexample 2 (pp-041 fixed chamber 0 at
  3; pp-041 packet 0 at harmonic 2: `invalidPlay`), counterexample 4 (pp-061 at its target with 1 move:
  `invalidPlay`), pp-001 at phase 2 with 2 moves (parity: `invalidPlay`) while phase 2 with 1 and 3 moves is valid, a
  phase of 4 and of −1, a wrong phase or harmonic count, moves above the budget, a negative tick, last tick below the
  moves, a failed check with last tick = moves, another level's fingerprint; accepts phase 3; the closed-form rule
  equals a breadth-first enumeration of every (setting, moves ≤ budget) pair on pp-001 … pp-004 and on two synthetic
  levels (one adjustable packet with allowed [1, 2, 3]; no adjustable variable, built through the level decoder);
  `PrismOutcome(canonicalText:)` and `PrismJudgement(canonicalText:)` invert `canonicalText` for every outcome of the
  catalog's witnesses and contrasts and refuse "failedCommit beadDim:0,02,0,8/16", "failedCommit trapLit:-1,0,1/2",
  "Solved", "open " and "failedCommit"; a restored play's next action at a tick ≤ the stored last tick is refused
  `staleTick`; undo right after a restore is refused `nothingToUndo`. — Verified 2026-12-11: PhasePrismPlayRestoreTests pass in prism-host-pinned exit_code 0 (329 tests; digests pinned after prism-host and prism-host-2 agreed on all 24); closed form equals BFS on pp-001..004, pp-081 and two synthetic levels (r03-g08-08-still decodes); the label fix state: at line 562 by the lead
- [X] T-R03G0808-009 [P] [US1] (agent C) `Core/PhasePrismPlay.swift`: the existing internal
  `PrismPlayState.init(levelFingerprint:setting:moves:lastTick:outcome:)` made `public` (no second initializer); `public
  static func restoreCheck(level:state:) -> PlayRestoreCheck` and `public init?(level:restoring:)` per research D3
  (fingerprint; "phase count = chamber count; harmonic count = packet count"; "every phase in 0 … 3 (not reduced modulo
  4)"; a fixed chamber at its start phase; "every harmonic in its packet's allowed list";
  `PlayRestoreCheck.countersInRange`; moves ≥ `dialSteps` with the parity rule (a), (b), (c); "lastTick ≥ moves, and ≥
  moves + 1 when the outcome is not open"; the outcome through `PlayRestoreCheck.status(_:playing: .open, committed:)`;
  `invalidPlay` before `statusMismatch`; an empty history); `public init?(canonicalText:)` on `PrismOutcome` and on
  `PrismJudgement`, the exact inverses, with `CurriculumText.canonicalInteger`. Every existing Play test stays green. — Verified 2026-12-11: restoreCheck, init?(level:restoring:), parsers and the public PrismPlayState init; prism-host-pinned exit_code 0 (329 tests; digests pinned after prism-host and prism-host-2 agreed on all 24)
- [X] T-R03G0808-010 [P] [US1] (agent F) `SceneTests/PhasePrismSaveTests.swift` and
  `SceneTests/Fixtures/save-fixtures.json` (write first): the 12 saved states encode canonically (sorted keys, exactly
  `kept`, `level`, `play`, `progress`, `settings`; `play` exactly `aided`, `harmonics`, `lastTick`, `moves`, `outcome`,
  `phases`; `phases` and `harmonics` integer arrays in chamber and packet order), decode equal and re-encode byte for
  byte; digests printed `PROBE save-digest <name> <hex>` and pinned after two agreeing runs. — Verified 2026-12-11: PhasePrismSaveTests pass with 12 save digests pinned; prism-host-pinned exit_code 0 (329 tests; digests pinned after prism-host and prism-host-2 agreed on all 24)
- [X] T-R03G0808-011 [P] [US1] (agent D) `Scene/PhasePrismSave.swift` per contract and data-model: `PrismCodes`
  ("r03-g08"), `PrismSaveRefusal`, `PrismCatalogCache` on `BundledCatalogCache`, `PhasePrismGame: PuzzleSessionGame`
  (no `maxSaveBytes`; play keys "aided, harmonics, lastTick, moves, outcome, phases"; `phases` or `harmonics` not an
  array of integers `damaged`; a non-string outcome `damaged`, unknown text `invalidPlay`, then `restoreCheck`
  through `PuzzleSaveRefusal.check`; `perform` through L1 with the `PrismRejectReason` raw value and `outcome ==
  .solved`; `end(of:)` `solved` for `solved`, `failed` for `impossible`, nil otherwise), `PhasePrismSave =
  PuzzleSave<PhasePrismGame>`, `PrismWatching`. — Verified 2026-12-11: PhasePrismSave.swift (no maxSaveBytes; PuzzleSaveParts.integers for the arrays); prism-host-pinned exit_code 0 (329 tests; digests pinned after prism-host and prism-host-2 agreed on all 24)
- [X] T-R03G0808-012 [P] [US1] (agent F) `SceneTests/PhasePrismExperienceCoreTests.swift` (write first):
  `ExperienceConformance.run` on seeds 1 … 3; 12 snapshot → restore → same digest; restore twice → same digest; reset
  equals a fresh prepare; settings changes leave the digest unchanged (FR-R03G0808-004); `level.open` of a locked
  level gives `r03-g08.locked`, 2.5 gives `r03-g08.not-whole`, digest unchanged (FR-R03G0808-008); `prism.phase` of
  pp-041's fixed chamber 0 gives `r03-g08.fixedChamber`, `prism.harmonic` of pp-001's packet 0
  `r03-g08.harmonicLocked`, direction 0 `r03-g08.badDirection`, chamber 5 on pp-001 `r03-g08.unknownControl`; three
  `hint.next`, snapshot, restore, solve → the level is not unaided; `hint.next` at level 3 accepted and capped;
  `controls` lists the 13 ids of research D6 in order. — Verified 2026-12-11: PhasePrismExperienceCoreTests pass with 12 state digests pinned; prism-host-pinned exit_code 0 (329 tests; digests pinned after prism-host and prism-host-2 agreed on all 24)
- [X] T-R03G0808-013 [US1] (agent D) `Scene/PhasePrismExperienceCore.swift`: a `PuzzleExperienceCore` with
  `digestDomain` "r03-g08.phase-prism.v2", `schemaVersion` 2, `gameControls` (`prism.phase [chamber 0…23, direction
  -1…1]`, `prism.harmonic [packet 0…2, direction -1…1]`), `playAction` building `.phase(chamber:direction:tick:)` and
  `.harmonic(packet:direction:tick:)`, `displayName` "Phase Prism", `firstLevelID` "pp-001", `qualityTiers` 4 with its
  own `qualityTier` and `setQualityTier(_:)` (clamped). — Verified 2026-12-11: PhasePrismExperienceCore (13 controls, domain r03-g08.phase-prism.v2); prism-host-pinned exit_code 0 (329 tests; digests pinned after prism-host and prism-host-2 agreed on all 24)

## Phase 4: US2 — Old saves still open (P1)

**Goal**: schema 1 progress migrates; newer and damaged saves are refused. **Independent test**: 6 migrations.

- [X] T-R03G0808-014 [P] [US2] (agent F, in `SceneTests/PhasePrismSaveTests.swift`): the 6 R03-G08-07 progress
  fixtures (copied into the `migrations` section of `save-fixtures.json`) migrate to schema 2 with every solved,
  unaided, card and tutorial fact kept, level = `last` or pp-001 at its start setting, unaided, default settings, no
  kept solutions; a damaged progress fails the step; a schema 3 save is refused as newer; ≥ 12 malformed saves (one
  per refusal case, plus 65,537 bytes, an extra key, a missing key, a locked level, bad settings, an unknown outcome
  text, a non-string outcome, `phases` not an array of integers, `harmonics` holding a string) give their refusals. — Verified 2026-12-11: 6 migrations, 59 malformed cases over all 8 refusals, the 65,537-byte refusal; prism-host-pinned exit_code 0 (329 tests; digests pinned after prism-host and prism-host-2 agreed on all 24)
- [X] T-R03G0808-015 [US2] (agent D, in `Scene/PhasePrismSave.swift`) the 1 → 2 step through the shared
  `PuzzleSave.migrateOneToTwo` per research D5 (no game code expected); a progress failing `PrismProgress.decode`
  fails the step. — Verified 2026-12-11: the shared PuzzleSave 1 -> 2 step, no game code (as Bessel Fountain); prism-host-pinned exit_code 0 (329 tests; digests pinned after prism-host and prism-host-2 agreed on all 24)

## Phase 5: US4 — Complete the game offline (P1)

**Goal**: 100 of 100 levels solve through the core with bundled data. **Independent test**: the witness run.

- [X] T-R03G0808-016 [US4] (agent F, in `SceneTests/PhasePrismExperienceCoreTests.swift`): play the 100 catalog
  witnesses through the core (`level.open`, each witness move `["chamber.<c>", d]` as `prism.phase [c, d]` and
  `["harmonic.<p>", d]` as `prism.harmonic [p, d]`, then `play.commit`); 100 solved, 100 kept, reconcile drops 0, the
  final save round-trips; the largest honest save of research D8 is at most 65,536 bytes and round-trips; print `PROBE
  offline-completion 100/100 bytes=<n> ms=<m>` and `PROBE worst-case-save bytes=<n>` (SC-R03G0808-006: timing
  printed, never asserted on CI). — Verified 2026-12-11: PROBE offline-completion 100/100 bytes=27351; PROBE worst-case-save bytes=38835 (<= 65,536, kept-bound 40369); prism-host-pinned exit_code 0 (329 tests; digests pinned after prism-host and prism-host-2 agreed on all 24)

## Phase 6: US5 — Nothing leaves the device (P1)

**Goal**: the save holds game facts only; the sources use no forbidden interface. **Independent test**: the audit.

- [X] T-R03G0808-017 [P] [US5] (agent E) `CoreTests/PhasePrismPrivacyAuditTests.swift`: every `.swift` file under
  `Core`, `Scene`, `Experience` (from `#filePath`) gives 0 findings through `SourcePrivacyAudit`; a seeded string
  built at run time gives its findings; print `PROBE privacy-audit files=<n> findings=0`. — Verified 2026-12-11: PROBE privacy-audit files=28 findings=0, seeded source 2 findings; prism-host-pinned exit_code 0 (329 tests; digests pinned after prism-host and prism-host-2 agreed on all 24)

## Phase 7: US3 — Kept solutions and watching (P2)

**Goal**: best solutions kept and watchable. **Independent test**: keep rule, reconciliation, watching.

- [X] T-R03G0808-018 [P] [US3] (agent E) `CoreTests/PhasePrismSolutionsTests.swift` (write first): Prism's trace
  (turn, undo, redo, restart and failed-commit cases) replays to a solve; the keep rule on pp-021 (a 5-move solve,
  then 3 keeps 3; a later 4 keeps 3; a tie keeps the older); counterexample 3 (pp-041's witness kept for pp-001)
  dropped with count 1, the level stays solved; > 64 actions dropped; kept actions encode as the action's own JSON
  (`{"phase":{"chamber":0,"direction":1,"tick":1}}`, `{"commit":{"tick":2}}`); `commit(tick:)` gives `.commit`; 100 of
  100 witnesses verify. — Verified 2026-12-11: PhasePrismSolutionsTests pass incl. failedCommitThenUndoOrRedoMirrorsThePlay after lift L2 (TraceableAction.commitEntersHistory, shared-host-2 exit 0, adopters-l2 exit 0, 21 suites); PROBE kept-witnesses 100/100; prism-host-pinned exit_code 0 (329 tests; digests pinned after prism-host and prism-host-2 agreed on all 24)
- [X] T-R03G0808-019 [P] [US3] (agent C) `Core/PhasePrismSolutions.swift` per contract and research D2:
  `PhasePrismAction: TraceableAction`, `PrismKeptSolution`, `PrismTrace`, `PrismSolutions` (`verifies` and
  `reconcile` through `KeptSolutions`). — Verified 2026-12-11: PhasePrismSolutions.swift with commitEntersHistory false (L2); prism-host-pinned exit_code 0 (329 tests; digests pinned after prism-host and prism-host-2 agreed on all 24)
- [X] T-R03G0808-020 [US3] (agent F, in `SceneTests/PhasePrismExperienceCoreTests.swift`): watching pp-001, pp-041,
  pp-096: `watchText` "Step p of n" each step, ends solved, `r03-g08.watch-end` past the end, `r03-g08.watching` for a
  play action and for `hint.next`, `r03-g08.no-solution` without one; stop restores the digest exactly
  (SC-R03G0808-007). — Verified 2026-12-11: watching pp-001, pp-041, pp-096 to a solve with watch-end, watching and no-solution refusals; prism-host-pinned exit_code 0 (329 tests; digests pinned after prism-host and prism-host-2 agreed on all 24)

## Phase 8: Simulator evidence and stills

- [X] T-R03G0808-021 (agent G) `ExperienceTests/PhasePrismPersistenceStillTests.swift` per research D10: pp-081 after
  its first 3 witness turns before save and after restore equal byte for byte (fingerprints equal first); pp-041
  watching last step equals the solved witness frame; the highest tier, the authored first view, 390 × 844, frame time
  0, no selection or preview, no celebration, clues off; stills written when `VC_WRITE_STILLS` is set
  (persist-pp081-before.png, persist-pp081-after.png, persist-pp041-witness.png, persist-pp041-watch-last.png),
  SHA-256 printed; every host destroyed with no leaked GPU object. — Verified 2026-12-11: PhasePrismPersistenceStillTests pass on sim-27.2 (persist-27-b exit_code 0) and sim-26.5 (persist-26 exit_code 0); pp-081 before = after (b0f6154b), pp-041 witness = watch-last (9830d36f), differing=0
- [X] T-R03G0808-022 (lead) Prism host run (`--name prism-host`, twice for the pins, filter
  `'PhasePrism(Solutions|PlayRestore|PrivacyAudit|Play|Save|ExperienceCore)Tests'`); simulator runs of the Prism
  suites plus the still test on sim-27.2 (`--name persist-27`) and sim-26.5 (`--name persist-26`); save digests equal
  the host's; stills into `docs/apps/phase-prism/stills-persistence/ios27` and `ios26` with SHA256SUMS; `--name
  stills-compare` (SC-R03G0808-008). — Verified 2026-12-11: prism-host and prism-host-2 agree, prism-host-pinned exit_code 0; persist-27-b and persist-26 exit_code 0 (six suites each, pins pass so digests equal the host's); stills with SHA256SUMS in docs/apps/phase-prism/stills-persistence/ios27 and ios26; stills-compare exit_code 0 (0/255 over 4 stills). persist-27 exit 64 was a result-bundle name already used by an earlier gate
- [ ] T-R03G0808-023 [device] After ImplementationLock-100, on D1–D3: real termination and relaunch mid-level,
  airplane-mode play to level 100 (evidence ids D1-R03G0808-relaunch, D2-R03G0808-relaunch, D3-R03G0808-relaunch,
  D1…D3-R03G0808-offline). Do not update D3 from iPadOS 26.5.

## Phase 9: Polish and evidence

- [X] T-R03G0808-024 Run `--name ci-local-a -- swift test --package-path Packages/ExperiencesRound03 --filter
  'BesselFountain|GradientLocksmith|ColorAlchemySpires|HarmonicArchipelago'` (CI half a) and `--name ci-local-b`
  (`'HarmonicHelix|PrismSymphony|RippleClockwork|PhasePrism'`), and `--name vc-host -- swift test --package-path
  Packages/VisualCore`; every game's privacy audit stays at 0 (SC-R03G0808-005). — Verified 2026-12-11: ci-local-a exit_code 0 (205 s), ci-local-b exit_code 0 (560 s), vc-host exit_code 0; eight privacy audits pass, findings=0
- [X] T-R03G0808-025 VisualCore changed: the reference regression in two chunks (`--name reference-1`,
  `--name reference-2`). — Verified 2026-12-11: reference-1 exit_code 0 (3/3 steps) and reference-2 exit_code 0 (4/4 steps)
- [X] T-R03G0808-026 Docs: VisualCore README (`PuzzleMoveResult.init(_:_:reason:solved:)`), `docs/automatedtesting.md`
  (Prism persistence suites, the restore parity rule and its enumeration proof, L1 and its unchanged adopters); then
  `--name docs` (`validate_docs.py`). — Verified 2026-12-11: VisualCore README names L1 and L2; docs/automatedtesting.md R03-G08-08 lesson (enumeration proof, L1 adopters, L2, largest save, result names); run-check docs exit_code 0
- [X] T-R03G0808-027 Run the script tests on their own: `--name script-tests`; then `--name autocreator`
  (`validate_autocreator.py`). — Verified 2026-12-11: script-tests exit_code 0 (376 s, run alone), autocreator exit_code 0
- [X] T-R03G0808-028 Run `/speckit-converge` and `/speckit-implement` until nothing is appended. Then the README
  R03-G08 row, `build_catalog.py --check` last (`--name catalog`), seal, record and push. — Verified 2026-12-11: converge round 1 appended T-029 (done, docs-2 exit 0); converge round 2 appended nothing; README R03-G08 row; catalog run-check last, then seal and record

## Dependencies

- T-001 → T-002 → everything else. T-003 and T-004 (parallel) → T-005 → T-006 → T-007.
- T-005 → T-011 (Prism's `perform` uses L1). T-008 and T-009 (parallel) → T-011 → T-013; T-018 and T-019 (parallel)
  feed T-011's `verifies` and `reconcile`.
- US1 (T-008 … T-013) → US2 (T-014, T-015) → US4 (T-016) → US5 (T-017) → US3 (T-018 … T-020) for the lead's runs;
  agents draft all of them at once.
- T-013 → T-021 → T-022. T-022 → T-024 … T-028.

## Parallel execution

- Round 1 (agents, all at once): B (L1 tests); H, I (adopters, against the contract's L1 signature); C, E (Prism
  core and its tests); D, F (scene and its tests); G (stills test). The lead writes L1 meanwhile.
- Lead: installs each draft, runs, pins, ticks with run-check evidence, commits.

## Implementation strategy

MVP is US1 (save and restore with equal digests); US2 and US4 are needed for the record; US3 and US5 complete it.
Every story is proven by its host suite before the simulator runs; stills come last.

## Phase 10: Convergence

- [X] T-R03G0808-029 Correct the largest-save arithmetic in research D8 and the plan's analysis amendments to the
  measured facts of `PROBE worst-case-save` (prism-host-pinned): an honest padded save keeps 641 turns (40 levels have
  an odd slack, one move left unspent) and 100 commits, 741 actions; the longest action is the harmonic form
  (`{"harmonic":{"direction":-1,"packet":2,"tick":t}}`, 2 bytes longer than the phase form); kept-bound 40,369 bytes,
  measured save 38,835 bytes; the conclusion (fits the shared 65,536) is unchanged. Then `--name docs-2`
  (`validate_docs.py`) per SC-R03G0808-006 (partial) — Verified 2026-12-11: research D8 and plan amendments carry the measured facts (641 turns, 741 actions, bound 40,369, save 38,835); docs-2 exit_code 0
