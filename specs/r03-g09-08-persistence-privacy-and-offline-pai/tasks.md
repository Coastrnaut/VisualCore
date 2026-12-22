# Tasks: R03-G09-08 — Polar Waveglass: Persistence, privacy and offline paid completion

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/persistence.md](contracts/persistence.md), [quickstart.md](quickstart.md)

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G09-08 --name <check> -- <command>`, with
  relative paths only and a new name for each run.
- **Commits:** commit after each task with explicit paths and no trailers; `prepush_scan.py` before every push.
- **Order:** tests before the code they prove; agents draft both against the contract in parallel.
- **Ownership (no overlaps, plan.md §Project structure):**
  - The lead owns `Packages/VisualCore/Sources/VisualCoreMath/RingTurns.swift` (L1),
    `Packages/ExperiencesRound03/Package.swift`, the API baseline, the package manifests, the stills under
    `docs/apps/polar-waveglass/stills-persistence/`, the pinned save digests (set after two agreeing host runs), the
    documents, every run and every commit.
  - Agent B drafts `Packages/VisualCore/Tests/VisualCoreMathTests/RingTurnsHoldsTests.swift` (new).
  - Agent H edits only the private `reachable(level:setting:moves:distance:)` of
    `Packages/ExperiencesRound03/PhasePrism/Core/PhasePrismPlay.swift` (and its `///` doc).
  - Agent C drafts `Core/PolarWaveglassSolutions.swift` and the `Core/PolarWaveglassPlay.swift` state, restore and
    parser edit.
  - Agent D drafts `Scene/PolarWaveglassSave.swift` and `Scene/PolarWaveglassExperienceCore.swift`.
  - Agent E drafts `CoreTests/PolarWaveglassSolutionsTests.swift`, `CoreTests/PolarWaveglassPlayRestoreTests.swift`
    and `CoreTests/PolarWaveglassPrivacyAuditTests.swift`.
  - Agent F drafts `SceneTests/PolarWaveglassSaveTests.swift`, `SceneTests/PolarWaveglassExperienceCoreTests.swift`
    and `SceneTests/Fixtures/save-fixtures.json`.
  - Agent G drafts `ExperienceTests/PolarWaveglassPersistenceStillTests.swift`.
  - Agents draft in the scratchpad only; they never build, test or commit. The lead installs and retests every draft.
- **Fixtures and seeds:** the R03-G09-03 catalog (`Core/Resources/PolarWaveglassCurriculum.json`) and its witnesses
  and contrasts; the R03-G09-07 progress fixtures (`CoreTests/Fixtures/progress-fixtures.json`); fixed JSON save
  fixtures. Nothing reads a random source. Still levels: pw-081 (first 3 witness steps), pw-041 (watching).
- **Stray case:** the stray-crest state comes from `PolarWaveglassFeedbackTests.firstStray` (CoreTests). The
  CoreTests restore test asserts it and prints `PROBE stray-case <level> <judgement> <control> <direction>`; the
  SceneTests fixture stores that level and step as data, and the CoreTests test asserts the fixture equals the scan
  (no copy of the scan in SceneTests).
- **Carried lessons (R03-G08-08):** `commitEntersHistory` is false (Polar's commit records nothing in history); the
  state type has a public initializer; the largest save is measured, its arithmetic recorded from the probe; digests
  are pinned only after two agreeing host runs; test literals use loops, not nested closures (CI type-check time).
- **Tags:** [device] tasks wait for ImplementationLock-100. There are no [owner] tasks.
- **Paths:** shared files are under `Packages/VisualCore/`; game files are under `Packages/ExperiencesRound03/`;
  `Core`, `CoreTests`, `Scene`, `SceneTests`, `Experience` and `ExperienceTests` are under
  `Packages/ExperiencesRound03/PolarWaveglass/`.

## Phase 1: Setup

- [X] T-R03G0908-001 Baseline: ExperiencesRound03 and VisualCore at R03-G09-07's recorded tests (its record commit
  d43db6b11); do not rerun on an unchanged commit. Re-read research §0. Expected: `git diff d43db6b11..HEAD --
  Packages` is empty. — Verified 2026-12-22: git diff d43db6b11..HEAD -- Packages empty before the edits; R03-G09-07 record d43db6b11 is the baseline
- [X] T-R03G0908-002 (lead) `Packages/ExperiencesRound03/Package.swift`: `PolarWaveglassScene` +
  `VisualCorePersistence`; `PolarWaveglassSceneTests` + `VisualCorePersistence` (Core and CoreTests already have what
  they need, research §0). Expected: `--name host-build` (`swift build --build-tests --package-path
  Packages/ExperiencesRound03`) exit 0. — Verified 2026-12-22: run-check host-build exit_code 0 (swift build --build-tests, Persistence on PolarWaveglassScene and SceneTests)

## Phase 2: Foundational (shared L1 and its adopter)

- [X] T-R03G0908-003 [P] (agent B) `Packages/VisualCore/Tests/VisualCoreMathTests/RingTurnsHoldsTests.swift` (write
  first): `RingTurns.holds(moves:sizes:distances:)` equals a breadth-first enumeration of exact-length ±1 walks on
  every product of up to 3 rings with sizes in {2, 3, 4, 5, 24} and moves 0 … 12 (each (position, moves) pair); no
  ring: true only for moves 0; false for moves < 0, counts that differ, a size below 2, a distance below 0 or above
  size / 2; the documented cases: ring 3 at distance 0 needs moves 0, 2, 3, 4, …(1 false); ring 4 at distance 1 needs
  odd moves. Deterministic, no random source. — Verified 2026-12-22: RingTurnsHoldsTests (4 tests, BFS over 54 ring lists, moves 0-12) pass in run-check l1-host-2 exit_code 0 (first attempt l1-host failed to compile: unqualified static members, fixed)
- [X] T-R03G0908-004 (lead) `Packages/VisualCore/Sources/VisualCoreMath/RingTurns.swift` per contracts/persistence.md:
  `public static func holds(moves: Int, sizes: [Int], distances: [Int]) -> Bool` with `///` docs (range, cost O(rings),
  the parity argument) and the file header updated (R03-G09-08 L1). — Verified 2026-12-22: RingTurns.holds in VisualCoreMath with docs; l1-host-2 exit_code 0 (16 tests, 2 suites)
- [X] T-R03G0908-005 (lead) Install B; `--name l1-host` (`swift test --package-path Packages/VisualCore --filter
  'RingTurns'`); `check_public_api.py --update`, then `--name api-baseline` and `--name api-documented-math`
  (`check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreMath`). — Verified 2026-12-22: l1-host-2 exit_code 0; api-baseline exit_code 0 after --update (one added line); api-documented-math exit_code 0
- [X] T-R03G0908-006 (agent H) `PhasePrism/Core/PhasePrismPlay.swift`: the body of the private `reachable` becomes one
  call of `RingTurns.holds` with the adjustable chambers (size 4, distance `RingTurns.distance(from: start, to: phase,
  count: 4)`) and adjustable packets (size |allowed|, distance between the start and saved harmonic indices); the packet
  distance over allowed-list indices as `dialSteps` measures it; the caller's `moves ≥ distance` check stays (holds
  re-checks it harmlessly); the no-variable behaviour unchanged; the `///` doc says it uses L1; nothing else in the file
  changes. — Verified 2026-12-22: PhasePrismPlay.reachable now one RingTurns.holds call (diff only in that body and its doc); adopter-prism exit_code 0
- [X] T-R03G0908-007 (lead) Phase Prism unchanged: `--name adopter-prism` (`swift test --package-path
  Packages/ExperiencesRound03 --filter 'PhasePrism(PlayRestore|Play|Save|ExperienceCore)Tests'`): every BFS proof,
  save fixture, pinned digest and refusal code as before, no test file changed; `check_package_manifest.py
  --experience r03-g08.phase-prism --write` in the same commit, then `--name manifest-prism` (the check) exit 0. — Verified 2026-12-22: adopter-prism exit_code 0 (37 + 24 tests, no test file changed); manifest rewritten with --write, manifest-prism exit_code 0

## Phase 3: US1 — Come back to the same disk (P1) 🎯 MVP

**Goal**: save and restore give the same digest. **Independent test**: 14 states round-trip.

- [X] T-R03G0908-008 [P] [US1] (agent E) `CoreTests/PolarWaveglassPlayRestoreTests.swift` (write first): the play
  restore accepts the play states of US1, built by the named step lists of spec Session 2026-12-22 Q3 with each outcome
  kind asserted first (pw-001 lens 0 twist −1 ×6 open at 6/6; pw-001 twist −1, commit `failedCommit gateMissed:0`;
  pw-002 witness, amplitude +1, commit `failedCommit crestOutsideWindow:0,144`; pw-022 witness, amplitude +1, commit
  `failedCommit shardCrossed:0,16,22`; the `firstStray` case, commit `failedCommit strayCrest…` with `PROBE stray-case`;
  pw-021 witness, commit `solved`); refuses counterexample 1 (pw-002 `solved` at its start: `statusMismatch`),
  counterexample 2 (pw-041 lens 1 twist 5; pw-041 lens 0 petals 2: `invalidPlay`), counterexample 4 (pw-081 at its
  target with 1 move: `invalidPlay`), a twist of 24 and of −1 (not reduced), a list length other than the lens count,
  moves above the budget, the spec's parity cases (pw-001 at twist 0 with 3 moves invalid, with 2 and 4 valid; pw-021 at
  its start with 1 move invalid, with 3 valid), `lastTick` null with moves 1, null with a `failedCommit`, a negative
  tick, an open tick below moves − 1, a failed check with tick = moves − 1, another level's fingerprint; accepts twist
  23, `lastTick` null at 0 moves open, and a fresh restored play's first action at tick 0; the closed form equals a
  breadth-first enumeration of every (setting, moves ≤ budget) pair on the 10 catalog levels with the fewest states and
  on two synthetic levels (an adjustable list of 3; no adjustable dial, built through the level decoder);
  `PolarWaveglassPlay.Outcome(canonicalText:)` inverts `canonicalText` for every catalog witness and contrast outcome
  and refuses "failedCommit gateMissed:01", "failedCommit strayCrest:-1,2", "Solved", "open " and "failedCommit"; a
  restored play's next action at a tick ≤ the stored tick is refused `staleTick`; undo right after a restore is refused
  `nothingToUndo`; the stray step list in `SceneTests/Fixtures/save-fixtures.json` equals the scan's. — Verified 2026-12-22: PolarWaveglassPlayRestoreTests pass; closed form = BFS on 12 catalog levels and 2 synthetic; PROBE stray-case pw-025 strayCrest:1,135 lens0.petals -1; polar-host-pinned exit_code 0 (79 tests; 28 digests pinned after polar-host and polar-host-2 agreed)
- [X] T-R03G0908-009 [P] [US1] (agent C) `Core/PolarWaveglassPlay.swift`: `public struct PolarPlayState` with a public
  memberwise initializer (`levelFingerprint`, `setting`, `moves`, `lastTick: Int?`, `outcome`) and `fingerprint`
  equal to the play's current bytes (the play's `fingerprint` forwards to it); `public var state`; `public static func
  restoreCheck(level:state:) -> PlayRestoreCheck` and `public init?(level:restoring:)` per research D3 (fingerprint;
  "each list's length = lens count"; "every petal count in its lens's allowedPetals, every amplitude in its
  allowedAmplitudes"; "every twist in 0 … 23 (not reduced), a twist that is not adjustable at its start"; "0 ≤ moves ≤
  budget"; `dialSteps` then `RingTurns.holds` over the adjustable dials; the tick rule "nil only with moves 0 and open;
  otherwise ≥ 0, ≥ moves − 1 when open, ≥ moves otherwise"; the outcome through `PlayRestoreCheck.status(_:playing:
  .open, committed:)` with the play's own commit judgement; `invalidPlay` before `statusMismatch`; an empty history);
  `public init?(canonicalText:)` on `PolarWaveglassPlay.Outcome` over `PolarCurriculum.judgement(text:)` with the
  round-trip check. Every existing Play test stays green. — Verified 2026-12-22: PolarPlayState (public init, fingerprint bytes unchanged: polar-existing exit_code 0, 284 tests), restoreCheck over RingTurns.holds, init?(level:restoring:), Outcome(canonicalText:); polar-host-pinned exit_code 0 (79 tests; 28 digests pinned after polar-host and polar-host-2 agreed)
- [X] T-R03G0908-010 [P] [US1] (agent F) `SceneTests/PolarWaveglassSaveTests.swift` and
  `SceneTests/Fixtures/save-fixtures.json` (write first; sections `saves`, `migrations`, `malformed`): the 14 saved
  states encode canonically (sorted keys, exactly `kept`, `level`, `play`, `progress`, `settings`; `play` exactly
  `aided`, `amplitudes`, `lastTick`, `moves`, `outcome`, `petals`, `twists`; integer arrays in lens order; the fresh
  state's `"lastTick":null`), decode equal and re-encode byte for byte; digests printed `PROBE save-digest <name>
  <hex>` and pinned after two agreeing runs. — Verified 2026-12-22: PolarWaveglassSaveTests with 14 save digests pinned; polar-host-pinned exit_code 0 (79 tests; 28 digests pinned after polar-host and polar-host-2 agreed)
- [X] T-R03G0908-011 [P] [US1] (agent D) `Scene/PolarWaveglassSave.swift` per contract and data-model: `PolarCodes`
  ("r03-g09"), `PolarSaveRefusal`, `PolarCatalogCache` on `BundledCatalogCache`, `PolarWaveglassGame:
  PuzzleSessionGame` (no `maxSaveBytes`; play keys "aided, amplitudes, lastTick, moves, outcome, petals, twists";
  lists through `PuzzleSaveParts.integers`, else `damaged`; `lastTick` `NSNull` → nil or an integer, else `damaged`;
  a non-string outcome `damaged`, unknown text `invalidPlay`, then `restoreCheck` through `PuzzleSaveRefusal.check`;
  `perform` through the shared `PuzzleMoveResult(_:_:reason:solved:)` with the reason's raw value and `outcome ==
  .solved`; `end(of:)` `solved` for `solved`, `failed` for `impossible`, nil otherwise), `PolarWaveglassSave =
  PuzzleSave<PolarWaveglassGame>`, `PolarWatching`. — Verified 2026-12-22: PolarWaveglassSave.swift (no maxSaveBytes, null lastTick, shared PuzzleMoveResult); polar-host-pinned exit_code 0 (79 tests; 28 digests pinned after polar-host and polar-host-2 agreed)
- [X] T-R03G0908-012 [P] [US1] (agent F) `SceneTests/PolarWaveglassExperienceCoreTests.swift` (write first):
  `ExperienceConformance.run` on seeds 1 … 3; 14 snapshot → restore → same digest; restore twice → same digest; reset
  equals a fresh prepare; settings changes leave the digest unchanged (FR-R03G0908-004); `level.open` of a locked
  level gives `r03-g09.locked`, 2.5 gives `r03-g09.not-whole`, digest unchanged (FR-R03G0908-008); `polar.amplitude`
  of pw-001's lens 0 gives `r03-g09.fixedDial`, direction 0 `r03-g09.badDirection`, lens 3 on pw-001
  `r03-g09.unknownControl`, a seventh step on pw-001 `r03-g09.budgetExhausted`; three `hint.next`, snapshot,
  restore, solve → the level is not unaided; `hint.next` at level 3 accepted and capped; a restored solved save
  refuses every play action `r03-g09.levelEnded`; a restored out-of-moves save refuses a step
  `r03-g09.budgetExhausted`, judges a commit and accepts restart; `controls` lists the 14 ids of research D6 in
  order. — Verified 2026-12-22: PolarWaveglassExperienceCoreTests with 14 state digests pinned, refusals and restored ended states; polar-host-pinned exit_code 0 (79 tests; 28 digests pinned after polar-host and polar-host-2 agreed)
- [X] T-R03G0908-013 [US1] (agent D) `Scene/PolarWaveglassExperienceCore.swift`: a `PuzzleExperienceCore` with
  `digestDomain` "r03-g09.polar-waveglass.v2", `schemaVersion` 2, `gameControls` (`polar.petals`, `polar.amplitude`,
  `polar.twist`, each `[lens 0…3, direction -1…1]`), `playAction` building `.step(control: "lens<i>.<dial>",
  direction:tick:)`, `displayName` "Polar Waveglass", `firstLevelID` "pw-001", `qualityTiers` 4 with its own
  `qualityTier` and `setQualityTier(_:)` (clamped). — Verified 2026-12-22: PolarWaveglassExperienceCore (14 controls, domain r03-g09.polar-waveglass.v2, 4 tiers); polar-host-pinned exit_code 0 (79 tests; 28 digests pinned after polar-host and polar-host-2 agreed)

## Phase 4: US2 — Old saves still open (P1)

**Goal**: schema 1 progress migrates; newer and damaged saves are refused. **Independent test**: 6 migrations.

- [X] T-R03G0908-014 [P] [US2] (agent F, in `SceneTests/PolarWaveglassSaveTests.swift`): the 6 R03-G09-07 progress
  fixtures (copied into `migrations`) migrate to schema 2 with every solved, unaided, card and tutorial fact kept,
  level = `last` or pw-001 at its start setting, `lastTick` null, unaided, default settings, no kept solutions; a
  damaged progress fails the step; a schema 3 save is refused as newer; ≥ 14 malformed saves (one per refusal case and
  per FR-002 check, plus 65,537 bytes, an extra key, a missing key, a locked level, bad settings, an unknown outcome
  text, a non-string outcome, `petals` not an array of integers, `lastTick` a string, the parity case) give their
  refusals; a save of exactly 65,536 bytes is accepted. — Verified 2026-12-22: 6 migrations, 77 malformed cases, 65,536 accepted and 65,537 refused; polar-host-pinned exit_code 0 (79 tests; 28 digests pinned after polar-host and polar-host-2 agreed)
- [X] T-R03G0908-015 [US2] (agent D, in `Scene/PolarWaveglassSave.swift`) the 1 → 2 step through the shared
  `PuzzleSave.migrateOneToTwo` per research D5 (no game code expected); a progress failing `PolarProgress.decode` fails
  the step. — Verified 2026-12-22: the shared PuzzleSave 1 -> 2 step, no game code; polar-host-pinned exit_code 0 (79 tests; 28 digests pinned after polar-host and polar-host-2 agreed)

## Phase 5: US4 — Complete the game offline (P1)

**Goal**: 100 of 100 levels solve through the core with bundled data. **Independent test**: the witness run.

- [X] T-R03G0908-016 [US4] (agent F, in `SceneTests/PolarWaveglassExperienceCoreTests.swift`): play the 100 catalog
  witnesses through the core (`level.open`, each witness move `["lens<i>.<dial>", d]` as `polar.<dial> [i, d]`, then
  `play.commit`); 100 solved, 100 kept, reconcile drops 0, the final save round-trips; the largest honest save of
  research D8 is at most 65,536 bytes and round-trips; print `PROBE offline-completion 100/100 bytes=<n> ms=<m>` and
  `PROBE worst-case-save bytes=<n> kept-bound=<b>` (SC-R03G0908-006: timing printed, never asserted on CI); the lead
  records the measured numbers in research D8. — Verified 2026-12-22: PROBE offline-completion 100/100 bytes=35893; PROBE worst-case-save bytes=51747 kept-bound=52776 (research D8 updated); polar-host-pinned exit_code 0 (79 tests; 28 digests pinned after polar-host and polar-host-2 agreed)

## Phase 6: US5 — Nothing leaves the device (P1)

**Goal**: the save holds game facts only; the sources use no forbidden interface. **Independent test**: the audit.

- [X] T-R03G0908-017 [P] [US5] (agent E) `CoreTests/PolarWaveglassPrivacyAuditTests.swift`: every `.swift` file under
  `Core`, `Scene`, `Experience` (from `#filePath`) gives 0 findings through `SourcePrivacyAudit`; a seeded string built
  at run time gives its findings; print `PROBE privacy-audit files=<n> findings=0`. — Verified 2026-12-22: PROBE privacy-audit files=30 findings=0, seeded source 2 findings; polar-host-pinned exit_code 0 (79 tests; 28 digests pinned after polar-host and polar-host-2 agreed)

## Phase 7: US3 — Kept solutions and watching (P2)

**Goal**: best solutions kept and watchable. **Independent test**: keep rule, reconciliation, watching.

- [X] T-R03G0908-018 [P] [US3] (agent E) `CoreTests/PolarWaveglassSolutionsTests.swift` (write first): Polar's trace
  (step, undo, redo, restart and failed-commit cases; a failed commit then undo mirrors the play, since a commit is not
  in history) replays to a solve; the keep rule on pw-021 (a longer solve, then a shorter keeps the shorter; a later
  longer keeps it; a tie keeps the older); counterexample 3 (pw-002's witness kept for pw-001) dropped with count 1,
  the level stays solved; > 64 actions dropped; kept actions encode as the action's own JSON
  (`{"step":{"control":"lens0.twist","direction":1,"tick":1}}`, `{"commit":{"tick":2}}`); `commit(tick:)` gives
  `.commit`; `commitEntersHistory` is false; 100 of 100 witnesses verify. — Verified 2026-12-22: PolarWaveglassSolutionsTests pass (commitEntersHistory false, keep rule, counterexample 3, 64-action bound); PROBE kept-witnesses 100/100; polar-host-pinned exit_code 0 (79 tests; 28 digests pinned after polar-host and polar-host-2 agreed)
- [X] T-R03G0908-019 [P] [US3] (agent C) `Core/PolarWaveglassSolutions.swift` per contract and research D2:
  `PolarWaveglassAction: TraceableAction` (step → move; `commitEntersHistory` false), `PolarKeptSolution`,
  `PolarTrace`, `PolarSolutions` (`verifies` and `reconcile` through `KeptSolutions`). — Verified 2026-12-22: PolarWaveglassSolutions.swift; polar-host-pinned exit_code 0 (79 tests; 28 digests pinned after polar-host and polar-host-2 agreed)
- [X] T-R03G0908-020 [US3] (agent F, in `SceneTests/PolarWaveglassExperienceCoreTests.swift`): watching pw-001,
  pw-041, pw-090: `watchText` "Step p of n" each step, ends solved, `r03-g09.watch-end` past the end,
  `r03-g09.watching` for a play action and for `hint.next`, `r03-g09.no-solution` without one; stop restores the
  digest exactly (SC-R03G0908-007). — Verified 2026-12-22: watching pw-001, pw-041, pw-090 with watch-end, watching and no-solution refusals; polar-host-pinned exit_code 0 (79 tests; 28 digests pinned after polar-host and polar-host-2 agreed)

## Phase 8: Simulator evidence and stills

- [X] T-R03G0908-021 (agent G) `ExperienceTests/PolarWaveglassPersistenceStillTests.swift` per research D10: pw-081
  after its first 3 witness steps before save and after restore equal byte for byte (fingerprints equal first);
  pw-041 watching last step equals the solved witness frame; the highest tier, the authored first view, 390 × 844,
  frame time 0, no selection or preview, no celebration, clues off; stills written to `TEST_RUNNER_VC_WRITE_STILLS`'s
  directory when set (persist-pw081-before.png, persist-pw081-after.png, persist-pw041-witness.png,
  persist-pw041-watch-last.png), SHA-256 printed; every host destroyed with no leaked GPU object. — Verified 2026-12-22: PolarWaveglassPersistenceStillTests pass on sim-27.2 (persist-27 exit_code 0) and sim-26.5 (persist-26 exit_code 0); pw-081 before = after (bc911e1a), pw-041 watch-last = witness (dd549a32), differing=0
- [X] T-R03G0908-022 (lead) Polar host run (`--name polar-host`, then `polar-host-2` for the pins, filter
  `'PolarWaveglass(Solutions|PlayRestore|PrivacyAudit|Play|Save|ExperienceCore)Tests'`, then `polar-host-pinned`);
  simulator runs of the Polar suites plus the still test on sim-27.2 (`--name persist-27`) and sim-26.5 (`--name
  persist-26`); save digests equal the host's; stills into `docs/apps/polar-waveglass/stills-persistence/ios27` and
  `ios26` with SHA256SUMS; `--name stills-compare` (SC-R03G0908-008). — Verified 2026-12-22: polar-host and polar-host-2 agree, polar-host-pinned exit_code 0; persist-27 and persist-26 exit_code 0 (six suites, pins pass so digests equal the host's); stills with SHA256SUMS; stills-compare exit_code 0 (worst 0/255)
- [ ] T-R03G0908-023 [device] After ImplementationLock-100, on D1–D3: real termination and relaunch mid-level,
  airplane-mode play to level 100 (evidence ids D1-R03G0908-relaunch, D2-R03G0908-relaunch, D3-R03G0908-relaunch,
  D1…D3-R03G0908-offline). Do not update D3 from iPadOS 26.5.

## Phase 9: Polish and evidence

- [X] T-R03G0908-024 Run CI's round-three groups locally: `--name ci-local-a -- swift test --package-path
  Packages/ExperiencesRound03 --filter 'BesselFountain|GradientLocksmith|ColorAlchemySpires|HarmonicArchipelago'`,
  `--name ci-local-b` (`'HarmonicHelix|PrismSymphony|RippleClockwork'`), `--name ci-local-c`
  (`'PhasePrism|PolarWaveglass'`), and `--name vc-host -- swift test --package-path Packages/VisualCore`; every game's
  privacy audit stays at 0 (SC-R03G0908-005). — Verified 2026-12-22: ci-local-a, ci-local-b, ci-local-c and visualcore-tests exit_code 0; every privacy audit findings=0
- [X] T-R03G0908-025 VisualCore changed: the reference regression in two chunks (`--name reference-1`,
  `--name reference-2`). — Verified 2026-12-22: reference-1 exit_code 0 (3/3) and reference-2 exit_code 0 (4/4)
- [X] T-R03G0908-026 Docs: VisualCore README (`RingTurns.holds`), `docs/automatedtesting.md` (Polar persistence
  suites, the optional-tick rule, the walk-parity lift and its enumeration proof, the largest save); then `--name docs`
  (`validate_docs.py`). — Verified 2026-12-22: VisualCore README names RingTurns.holds; docs/automatedtesting.md R03-G09-08 lesson (L1 and its proof, null tick, stray fixture, largest save, suites); run-check docs exit_code 0
- [X] T-R03G0908-027 Run the script tests on their own: `--name script-tests`; then `--name autocreator`
  (`validate_autocreator.py`). — Verified 2026-12-22: script-tests exit_code 0 (run alone), autocreator exit_code 0
- [X] T-R03G0908-028 Run `/speckit-converge` and `/speckit-implement` until nothing is appended. Then the README
  R03-G09 row, `build_catalog.py --check` last (`--name catalog`), seal, record and push. — Verified 2026-12-22: converge round 1 appended nothing; README R03-G09 row; catalog exit_code 0

## Dependencies

- T-001 → T-002 → everything else. T-003 and T-004 (parallel) → T-005 → T-006 → T-007.
- T-005 → T-009 (Polar's restore uses L1). T-008 and T-009 (parallel) → T-011 → T-013; T-018 and T-019 (parallel)
  feed T-011's `verifies` and `reconcile`.
- US1 (T-008 … T-013) → US2 (T-014, T-015) → US4 (T-016) → US5 (T-017) → US3 (T-018 … T-020) for the lead's runs;
  agents draft all of them at once.
- T-013 → T-021 → T-022. T-022 → T-024 … T-028.

## Parallel execution

- Round 1 (agents, all at once): B (L1 tests); H (Phase Prism adoption, against the contract's L1 signature); C, E
  (Polar core and its tests); D, F (scene and its tests); G (stills test). The lead writes L1 meanwhile.
- Lead: installs each draft, runs, pins, ticks with run-check evidence, commits.

## Implementation strategy

MVP is US1 (save and restore with equal digests); US2 and US4 are needed for the record; US3 and US5 complete it.
Every story is proven by its host suite before the simulator runs; stills come last.
