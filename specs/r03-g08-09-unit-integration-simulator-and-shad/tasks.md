# Tasks: R03-G08-09 — Phase Prism: Unit, integration, simulator and shader regression

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/regression.md](contracts/regression.md), [quickstart.md](quickstart.md),
[checklists/regression.md](checklists/regression.md)

**Date**: 2026-12-11

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G08-09 --name <check> -- <command>`, with
  relative paths only in the argv and a new name for each run (a rerun takes a numbered suffix, `-2`, and the failed
  run stays on record). The check names are those of plan.md §Compile and test plan; `PKG` and `PP` are as defined
  there (`PKG` = `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
  ExperiencesRound03-Package --action test`; `PP` = `PhasePrismExperienceTests/PhasePrism`).
- **Commits:** commit after each task with explicit paths and no trailers (never `git commit -a`); pushes at gate
  boundaries or about every 30 minutes, each after `python3 scripts/prepush_scan.py` passes; the API baseline goes
  in the same push as the new public declarations.
- **Order:** tests before the code they prove; agents draft both against contracts/regression.md in parallel. The
  shared lifts Q1 and Q2 and their three adopters are installed, proven and committed before any of Phase Prism's
  own files is installed (Phase 2 before Phase 3).
- **Ownership (one writer per file; overlapping writers are rejected, plan.md §Source code and ownership):**
  - The lead (A) owns `Packages/ExperiencesRound03/Package.swift`, `Packages/VisualCore/README.md`,
    `docs/api/visualcore-public-api.txt`, `scripts/test_scripts.py` (agent G hands over a snippet file),
    `scripts/experience_regression.py` and `.github/workflows/ci.yml` (both unchanged), the fixtures
    `PhasePrism/ExperienceTests/Fixtures/golden-frames.json` and `session-transcript.json` (written only with the
    switch), the 20 shader pin values, the stills under `docs/apps/phase-prism/stills-golden/`, the package manifests
    `docs/apps/<game>/package-manifest.json`, `README.md`, `docs/automatedtesting.md`, the ledger, every build, run
    and commit.
  - Agent H: `Packages/VisualCore/Sources/VisualCoreTestSupport/ParityTierPairs.swift` (new, Q1),
    `Packages/VisualCore/Sources/VisualCoreTestSupport/GoldenFrameSuite.swift` (Q2 added),
    `Packages/VisualCore/Tests/VisualCoreTestSupportTests/ParityTierPairsTests.swift` (new) and the Q2 cases in
    `Packages/VisualCore/Tests/VisualCoreTestSupportTests/GoldenFrameSuiteTests.swift`.
  - Agent I: `ColorAlchemySpires/ExperienceTests/ColorAlchemySpiresLookParityTests.swift`,
    `ColorAlchemySpiresGoldenFrameTests.swift`; `GradientLocksmith/ExperienceTests/GradientLocksmithLookParityTests
    .swift`, `GradientLocksmithGoldenFrameTests.swift`; `BesselFountain/ExperienceTests/BesselFountainLookParityTests
    .swift`, `BesselFountainGoldenFrameTests.swift` (under `Packages/ExperiencesRound03/`; adoption bodies only).
  - Agent B: `Core/PhasePrismRegression.swift`, `CoreTests/PhasePrismRegressionTests.swift`.
  - Agent C: `Scene/PhasePrismGolden.swift`, `SceneTests/PhasePrismGoldenTests.swift`.
  - Agent D: `ExperienceTests/PhasePrismGoldenFrameTests.swift`.
  - Agent E: `ExperienceTests/PhasePrismLookParityTests.swift` (existing; class × tier grids added).
  - Agent F: `ExperienceTests/PhasePrismSessionTests.swift`.
  - Agent G: `ExperienceTests/PhasePrismMemoryTests.swift`, `scripts/phase_prism_regression.py` and a snippet file of
    its script test class (in its scratchpad copy).
  - No agent creates or edits a fixture, a still, a manifest, `Package.swift` or `scripts/test_scripts.py`; no two
    agents hold the same file. Agents draft in scratchpad copies only: no build, no test, no commit, no edit of the
    repository tree. The lead installs every draft and retests it before a task is ticked (an agent's report is not
    evidence). At most ten concurrent agents; H and I first, B … G drafted alongside against the contract.
- **Fixtures and seeds:** the R03-G08-03 catalog `Core/Resources/PhasePrismCurriculum.json` and its 100 witnesses
  (pin `eff1263751797ad1d46ef0b802ba9da458e011befcf5c16555fbcd3b2b8d6279`); the R03-G08-08 save fixtures
  `SceneTests/Fixtures/save-fixtures.json`; the golden set of clarification 1; the session script of clarification 3
  on pp-001 at seed 0; core seed 0 everywhere a core is prepared. No test reads a clock or a random source; a
  shared-kit test uses literal inputs only.
- **Earlier games' bytes:** the seven earlier games' fixtures, pins, stills, `PROBE` lines and script output are not
  touched; the three adopters change only their two test files' bodies (FR-R03G0809-012) and their manifests' hashes
  of those two files.
- **Tags:** [P] parallel (different files, no dependency); [US#] user story; [device] waits for
  ImplementationLock-100 (`python3 scripts/migration_ledger.py guard-device`). There are no [owner] tasks.
- **Paths:** `Core`, `CoreTests`, `Scene`, `SceneTests`, `Experience` and `ExperienceTests` without a game prefix are
  under `Packages/ExperiencesRound03/PhasePrism/`; a game prefix (`BesselFountain/…`) is under
  `Packages/ExperiencesRound03/`.
- **GL suites:** every new or extended `ExperienceTests` file is wrapped in `#if os(iOS)` (the target also builds
  on the macOS host) and declares `@Suite(.serialized) @MainActor` (GL on the main thread, one `RenderHost` per
  suite), as the existing Phase Prism suites do.
- **Task fields:** each task names its file, expected behaviour, falsifiable assertion, fixture or seed, run-check
  name, agent and prerequisites (`Needs:`).

## Phase 1: Setup

- [X] T-R03G0809-001 (lead) Baseline: ExperiencesRound03 and VisualCore at R03-G08-08's recorded tests (record commit
  a3dbc1599, source revision 6f98e13d8); do not rerun on an unchanged commit. Re-read research §0 and D11. Assert:
  `git diff a3dbc1599..HEAD -- Packages` is empty before the first edit. Check: none (read only). Needs: nothing. — Verified 2026-12-11: git diff a3dbc1599..HEAD -- Packages empty before the first edit.
- [X] T-R03G0809-002 (lead) `Packages/ExperiencesRound03/Package.swift`: `PhasePrismCore` gains
  `VisualCoreExperience`; `PhasePrismExperienceTests` gains `resources: [.copy("Fixtures")]`; seed
  `ExperienceTests/Fixtures/` with `golden-frames.json` and `session-transcript.json` at schema 1 and empty content
  (`{"frames": {}, "schema": 1}`, `{"checkpoints": [], "schema": 1}`) until generated. No earlier game's target
  changes. Expected: the package resolves and builds with tests. Assert: `git diff` of `Package.swift` touches only
  the two Phase Prism targets. Check: `--name host-build` (`swift build --build-tests --package-path
  Packages/ExperiencesRound03`) exit 0. Needs: T-001. — Verified 2026-12-11: host-build exit 0 (R03-G08-09.host-build); Package.swift diff touches only PhasePrismCore and PhasePrismExperienceTests.
- [X] T-R03G0809-003 (lead) Reuse check: every shared piece named in contracts/regression.md is declared with its
  R03-G02-09 … R03-G07-09 signature (`grep` of the declarations in `Packages/VisualCore/Sources/VisualCoreExperience`,
  `VisualCoreTestSupport` and `Packages/VisualCoreRendering/Sources`); the existing
  `GoldenFrameSuite.shaderSources(vertexName:vertex:fragments:expand:)` is the form Q2 extends; no `ParityTierPairs`
  declaration exists yet; the agents' briefs name the pieces and nothing is copied. Check: `--name api-before`
  (`python3 scripts/check_public_api.py`) exit 0. While the agents draft, the adopters' baseline on the unchanged
  tree: `--name adopters-before-sim27` (`PKG --destination sim-27.2 --result-name g0809-adopters-before-sim27
  --only-testing` the six suites of T-013) and `--name adopters-before-sim26` (`sim-26.5`,
  `g0809-adopters-before-sim26`) exit 0; their `PROBE look-parity` lines are T-013's baseline (the sealed
  R03-G05/G06/G07-09 logs predate later changes to these suites and to the shared includes). Needs: T-001. — Verified 2026-12-11: api-before exit 0; no ParityTierPairs or vertices: form declared; adopters-before-sim27 and -sim26 exit 0 (6 suites, 29 tests, 191 PROBE look-parity lines each, identical sets).

## Phase 2: Foundational (shared lifts Q1 and Q2, then their three adopters)

**Purpose**: research D11. Blocks every Phase Prism file: D (T-020) is written on Q2 and E (T-021) on Q1.

- [X] T-R03G0809-004 [P] (agent H) `Packages/VisualCore/Tests/VisualCoreTestSupportTests/ParityTierPairsTests.swift`
  (new; write first), Swift Testing, literal inputs, loops instead of nested closure literals (CI type-check):
  `ParityGrid.pair(slot: 2, tier: 3, tierCount: 4) == 11` and `pair(slot: 0, tier: 0, tierCount: 4) == 0`;
  `everyPair(slots: [0, 1], tierCount: 2) == [0, 1, 2, 3]` and `everyPair(slots: [], tierCount: 4)` is empty;
  `pairs(_:tierCount:slot:tier:)` over five literal cases, one with a nil slot, equals the set of the other four's
  `pair` values (the nil one skipped); `tierCases(representatives:in:tiers:name:make:)` over a literal case list with
  two cases named `base-a` returns, for representatives `[("x", "base-a"), ("missing", "none"), ("y", "base-b")]`
  and tiers `1 ..< 4`, exactly six cases in the order x-1, x-2, x-3, y-1, y-2, y-3, built from the first `base-a`
  (asserted by a field only that case carries), with `make` receiving the class name and tier in that order; an empty
  representative list gives an empty array. Each assertion fails if the encoding becomes `tier * slots + slot`, if a
  nil slot is counted or if the last duplicate base is taken. Check: `vc-host` (T-008). Needs: T-003. — Verified 2026-12-11: vc-host exit 0 (196 passed, ParityTierPairsTests and the Q2 cases listed).
- [X] T-R03G0809-005 [P] (agent H) `Packages/VisualCore/Sources/VisualCoreTestSupport/ParityTierPairs.swift` (new):
  `extension ParityGrid` with `pair(slot:tier:tierCount:)`, `everyPair(slots:tierCount:)`,
  `pairs(_:tierCount:slot:tier:)` and `tierCases(representatives:in:tiers:name:make:)` exactly as the contract's Q1
  section; file header naming R03-G08-09 T-R03G0809-005 (agent H), research D11 and the three adopters' line ranges;
  `///` on every public declaration with cost and determinism; pure, no Testing import, no UIKit, test-only (rule
  R5, the same target and guards as `ParityTables.swift`). Expected: T-004 passes. Check: `vc-host` (T-008).
  Needs: T-003. — Verified 2026-12-11: vc-host exit 0 (196 passed, ParityTierPairsTests and the Q2 cases listed).
- [X] T-R03G0809-006 [P] (agent H) `Packages/VisualCore/Tests/VisualCoreTestSupportTests/GoldenFrameSuiteTests.swift`
  (Q2 cases added; existing tests unchanged): `programs(count: 3, name: { "p\($0)" })` is `[("p0", 0), ("p1", 1),
  ("p2", 2)]` and `programs(count: 0, …)` is empty; `shaderSources(vertices:fragments:expand:)` with two vertex
  stages and three programs returns the names in the order vertex, backdrop-vertex, p0, p1, p2 with each text from
  its closure; a throwing second vertex stage and a throwing program 1 give exactly two issues, the
  `vertexIssue(name:error:)` text then the `fragmentIssue` text, in source order, and the other sources still
  listed; the existing one-vertex form `shaderSources(vertexName:vertex:fragments:expand:)` returns the same sources
  and issues as the new form with one vertex stage on the same literal inputs (byte-equal names, texts and issues).
  Fails if a stage is reordered, an issue text changes or a failing source drops the rest. Literal inputs; no
  bundle. Check: `vc-host` (T-008). Needs: T-003. — Verified 2026-12-11: vc-host exit 0 (196 passed, ParityTierPairsTests and the Q2 cases listed).
- [X] T-R03G0809-007 [P] (agent H) `Packages/VisualCore/Sources/VisualCoreTestSupport/GoldenFrameSuite.swift` (Q2
  added): `static func shaderSources<Part>(vertices: [(name: String, text: () throws -> String)], fragments:
  [(name: String, partClass: Part)], expand: (Part) throws -> String) -> (sources: [(name: String, text: String)],
  issues: [String])` and `static func programs(count: Int, name: (Int) -> String) -> [(name: String, partClass:
  Int)]`; the existing one-vertex form becomes a call of the new one inside `withoutActuallyEscaping(vertex)` (an
  array element is an escaping closure; the parameter stays non-escaping; signature, defaults and output unchanged);
  the file header names the addition; `///` on both. Expected: T-006 and every existing GoldenFrameSuiteTests case
  pass. Check: `vc-host` (T-008). Needs: T-003. — Verified 2026-12-11: vc-host exit 0 (196 passed, ParityTierPairsTests and the Q2 cases listed).
- [X] T-R03G0809-008 (lead) Install T-004 … T-007; `--name vc-host` (`swift test --package-path Packages/VisualCore
  --filter VisualCoreTestSupportTests`) exit 0 with `ParityTierPairsTests` and the Q2 cases listed among the passed
  tests. Needs: T-004 … T-007. — Verified 2026-12-11: vc-host exit 0 (R03-G08-09.vc-host; 196 tests passed).
- [X] T-R03G0809-009 (lead) API baseline and docs of the lift: `python3 scripts/check_public_api.py --update`, then
  `--name api` (`python3 scripts/check_public_api.py`) exit 0 with only the six Q1/Q2 lines added to
  `docs/api/visualcore-public-api.txt` (the existing `shaderSources` line unchanged); `--name documented-api`
  (`python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources`) exit 0;
  `Packages/VisualCore/README.md` names `ParityTierPairs` (Q1) and the two `GoldenFrameSuite` members (Q2) with their
  adopters. Needs: T-008. — Verified 2026-12-11: baseline +6 lines (shaderSources one-vertex line unchanged); api exit 0; documented-api exit 0; VisualCore README names Q1/Q2.
- [X] T-R03G0809-010 [P] (agent I) Color Alchemy Spires adopts Q1 and Q2: in
  `ColorAlchemySpires/ExperienceTests/ColorAlchemySpiresLookParityTests.swift` `tierCases` (217-229) becomes a
  `ParityGrid.tierCases` call with the game's own representative table and `tierCase` closure, the `everyPair` loop
  (533-536; the `#expect` on 537 stays) becomes `ParityGrid.everyPair`, the pair insert of `compareTierGrids` (425)
  becomes `ParityGrid.pair`; in
  `ColorAlchemySpiresGoldenFrameTests.swift` `shaderSources()` (147-165) becomes one call of the Q2
  `shaderSources(vertices:fragments:expand:)` and `fragmentPrograms()` (83-89) a call of `programs(count:name:)`;
  `expandedFragment` stays. Assert (lead reads the diff): every `@Test` name, case name, `#expect` text and `PROBE`
  format string is byte-equal before and after (`grep -n '@Test\|#expect\|PROBE'` lists equal); no fixture, pin or
  still changes. Fixture: the committed R03-G05-09 manifest and pins. Check: `adopters-sim27`, `adopters-sim26`
  (T-013). Needs: T-007 (Q2 signature), T-005 (Q1 signature). — Verified 2026-12-11: @Test/#expect/PROBE lines byte-equal before and after; adopters-sim27 and -sim26 exit 0.
- [X] T-R03G0809-011 [P] (agent I) Gradient Locksmith adopts Q1 and Q2: `GradientLocksmithLookParityTests.swift`
  `tierCases` (192-203), `everyPair` (495-498), the pair insert of `compareTierGrids` (362);
  `GradientLocksmithGoldenFrameTests.swift` `shaderSources()` (153-171) and `fragmentPrograms()` (89-95); same
  assertions and limits as T-010. Fixture: the committed R03-G06-09 manifest and pins. Check: `adopters-sim27`,
  `adopters-sim26` (T-013). Needs: T-005, T-007. — Verified 2026-12-11: @Test/#expect/PROBE lines byte-equal before and after; adopters-sim27 and -sim26 exit 0.
- [X] T-R03G0809-012 [P] (agent I) Bessel Fountain adopts Q1 and Q2: `BesselFountainLookParityTests.swift`
  `classTierCases` (205-217), `listedPairs` (219-227), the `everyPair` loop (510-513; the `#expect`s on 514-516 stay),
  the pair insert of
  `compareGrids` (~405) and the `wanted` sets (448, 460-461, 616); `BesselFountainGoldenFrameTests.swift`
  `shaderSources()` (160-178) and `fragmentPrograms()` (96-102); same assertions and limits as T-010 (the 48 class ×
  tier pairs and their 30 `<class>-tier<t>` names unchanged). Fixture: the committed R03-G07-09 manifest, 16 pins
  and stills. Check: `adopters-sim27`, `adopters-sim26` (T-013). Needs: T-005, T-007. — Verified 2026-12-11: @Test/#expect/PROBE lines byte-equal before and after; adopters-sim27 and -sim26 exit 0.
- [X] T-R03G0809-013 (lead) Install T-010 … T-012; run the three adopters' LookParity and GoldenFrame suites on
  sim-27.2 and sim-26.5 in parallel: `--name adopters-sim27` (`PKG --destination sim-27.2 --result-name
  g0809-adopters-sim27 --only-testing` the six suites `ColorAlchemySpiresExperienceTests/
  ColorAlchemySpiresLookParityTests`, `…GoldenFrameTests`, and the Gradient Locksmith and Bessel Fountain pairs) and
  `--name adopters-sim26` (`sim-26.5`, `g0809-adopters-sim26`) exit 0. Assert: 0 failures (every golden digest and
  `shaderSourcesMatchTheirPins` pin still matches); the `PROBE look-parity` lines equal, as sorted sets, those of
  `adopters-before-sim27` / `adopters-before-sim26` (T-003); no `PROBE shader-digest` line is printed; no
  stills written (no `TEST_RUNNER_VC_WRITE_STILLS` in the environment); `git status --short` lists only the six test
  files. Needs: T-009, T-010 … T-012. — Verified 2026-12-11: adopters-sim27 and adopters-sim26 exit 0 (29 tests each); 191 PROBE look-parity lines equal the adopters-before sets on both runtimes; 0 PROBE shader-digest lines; no stills written.
- [X] T-R03G0809-014 (lead) Re-record the three adopters' manifests: `--name adopters-manifest-write` (`python3
  scripts/check_package_manifest.py --experience r03-g05.color-alchemy-spires --write`, then
  `r03-g06.gradient-locksmith`, `r03-g07.bessel-fountain`, one run-check each: `adopters-manifest-write-spires`,
  `-locksmith`, `-fountain`; run-check takes one argv, no shell); then `--name
  color-alchemy-spires-package`, `--name gradient-locksmith-package`, `--name bessel-fountain-package` (each
  `check_package_manifest.py --experience <id>`) exit 0. Assert: `git diff` of each manifest changes only the
  hashes of `<Game>LookParityTests.swift` and `<Game>GoldenFrameTests.swift` (curriculum digest and shader pins
  unchanged). Commit the adoption with the manifests. Needs: T-013. — Verified 2026-12-11: adopters-manifest-write-spires/-locksmith/-fountain exit 0; the three <game>-package checks exit 0; each manifest diff changes only the LookParity and GoldenFrame test hashes.

**Checkpoint**: Q1 and Q2 shared, documented and baselined; three adopters proven unchanged on both runtimes. Phase
Prism's own files may now be installed.

## Phase 3: US1 — Every crystal stays solvable as certified (P1) 🎯 MVP

**Goal**: witness replay and re-solve for 100 levels; every catalog alteration named. **Independent test**: the host
suites.

- [X] T-R03G0809-015 [P] [US1] (agent B) `CoreTests/PhasePrismRegressionTests.swift` (write first; `extension
  PrismCurriculum: RegressionCurriculum {}` here): the shipped catalog gives 0 failures, split by band (5 tests of
  20 levels through `RegressionExpect.band`, printing the shared `PROBE regression band=<b> levels=20 failures=0` (b = 0
  … 4 as `index / 20`; `index` is 0-based), each under 10 s); 100
  of 100 witnesses replay through `PhasePrismPlay` (`PhasePrismReplay.actions(for:)`, ticks 1 … n, commit at n + 1)
  to `solved` with exactly `moveCount` moves at the stored target; each of the five catalog kinds on an in-memory
  copy gives its named failures and no other level fails (research D2): budget pp-037 7 → 3 (counterexample 2) gives
  exactly `level pp-037 budget` and `level pp-037 witness`; witness target (pp-001's chamber 0 target phase 2 → 3)
  gives `target` and `witness`; witness moves (pp-001's `chamber.0` +1 → −1) gives `moves` and `witness`; level
  layout (trap 0 removed from the first catalog entry, in index order, whose removal admits a second solving
  setting; the test asserts such an entry exists; if none does, the first entry whose one packet's `allowed` harmonics
  widened by one value admits a second solving setting, recorded in research D2) gives `unique` plus exactly the parts
  the first run names (recorded
  in research D2 at implement, never a superset fixed in advance); the curriculum digest through
  `RegressionExpect.digestAlterationProblems` gives `level catalog digest`; a stored `moveCount` other than the move
  list's length gives `witness`; `PrismRegression.pinnedCurriculumDigest` equals
  `PhasePrismCurriculumTests.pinnedDigest` and `PrismCurriculum.load().digest`. Plain `catch` on typed throws.
  Fixture: `PhasePrismCurriculum.json`. Check: `host-regression`, `serial-times` (T-019). Needs: T-014. — Verified 2026-12-11: host-regression exit 0; 5 bands PROBE regression band=b levels=20 failures=0; layout pp-021 trap-removed-0 names fewest, moves, target, unique (pinned, research D2); stored moveCount 1 -> 2 names fewest and witness.
- [X] T-R03G0809-016 [P] [US1] (agent B) `Core/PhasePrismRegression.swift`: `PrismRegression`
  (`pinnedCurriculumDigest`, `catalogItem`, `parts` witness, budget, fewest, moves, unique, target, digest,
  `check(catalog:digest:)`, `check(entry:)`) on `RegressionCheck` and `RegressionCheck.replay` per contract and
  data-model.md; re-solve with `PhasePrismSolver.solve(level, start: nil, budget: defaultBudget)` (thrown, undecided
  or unsolvable is `fewest`; `moves`, `unique` and the solver's `target` judged only with a witness, a trivial one
  included); each part at most once per level; sorted failures; `///` on every public declaration; plain `catch`.
  Expected: T-015 passes. Check: `host-regression` (T-019). Needs: T-002, T-014. — Verified 2026-12-11: PrismRegression on RegressionCheck; host-regression exit 0; every public declaration documented.
- [X] T-R03G0809-017 [P] [US1] (agent C) `SceneTests/PhasePrismGoldenTests.swift` (write first): the golden set
  (`GoldenFrameSet.problems` empty: 21 frames, keys `pp-001-t0` … `pp-081-t3` level-major, then `hero`, tick 0, size
  256, hero pp-100); a flipped save byte and an altered kept solution of the R03-G08-08 save fixtures refused by name
  through `PuzzleSaveAlteration` (`r03-g08.*` refusal codes; the refused restore leaves the digest unchanged); the
  100 witnesses solve through `PhasePrismExperienceCore.prepare(seed: 0)` with `CoreDriver.witnessRun`
  (`level.open`, `prism.phase [chamber, direction]` or `prism.harmonic [packet, direction]` per stored move,
  `play.commit`) with the moves spent exact, printing `PROBE core-witness solved=100/100`; `TierChecks.problems`
  empty for tiers 0 … 3 (FR-R03G0809-008: digest and save bytes unchanged, reset keeps the tier). Fixtures:
  `SceneTests/Fixtures/save-fixtures.json`, the catalog. Check: `host-regression`, `serial-times` (T-019).
  Needs: T-014. — Verified 2026-12-11: host-regression exit 0; PROBE core-witness solved=100/100; GoldenFrameSet 21 frames; flipped and kept-solution saves refused by name with the digest unchanged; TierChecks empty.
- [X] T-R03G0809-018 [P] [US1] (agent C) `Scene/PhasePrismGolden.swift`: `PrismGolden` (`heroKey` "hero",
  `heroLevel` pp-100, `levels` pp-001, pp-021, pp-041, pp-061, pp-081, `tiers` 4, `beat` 0, `size` 256, `frames` from
  `GoldenFrameSet.frames`) with `///` docs. Expected: T-017 passes. Check: `host-regression` (T-019). Needs: T-014. — Verified 2026-12-11: PrismGolden (hero pp-100, pp-001 ... pp-081, 4 tiers, beat 0, 256); host-regression exit 0.
- [X] T-R03G0809-019 [US1] (lead) Install T-015 … T-018; `--name host-regression` (`swift test --package-path
  Packages/ExperiencesRound03 --filter PhasePrism`) exit 0; `--name serial-times` (`swift test --package-path
  Packages/ExperiencesRound03 --no-parallel --filter "PhasePrismRegressionTests|PhasePrismGoldenTests"`) exit 0 with
  every test under 10 s (FR-R03G0809-012; measured locally, never asserted on CI). The game modules are outside the
  API baseline and `documented-api`'s sources (as at R03-G07-09); the `///` docs of `PrismRegression` and
  `PrismGolden` are read in the diff. Needs: T-015 … T-018. — Verified 2026-12-11: host-regression exit 0 (208 tests); serial-times exit 0, slowest test 0.80 s.

## Phase 4: US2 — The picture does not drift (P1)

**Goal**: 21 pinned frames, 20 shader pins, 32 parity pairs on both runtimes. **Independent test**: the golden and
parity suites on sim-27.2 and sim-26.5.

- [X] T-R03G0809-020 [P] [US2] (agent D) `ExperienceTests/PhasePrismGoldenFrameTests.swift` on `GoldenFrameSuite`:
  the manifest names every frame (`GoldenFrameSuite.wanted`); the 21 frames of `PrismGolden.frames` drawn by
  `PhasePrismLitDrawing` alone (no glow pass) through `PhasePrismLitStillTests.entry` and `drawing(entry, setting:
  entry.target, tier:)`, `setBeat(0)`, `setClues(false)`, no highlight, no `setCelebration` call, the R03-G08-05
  framing, 256 × 256, through `GoldenFrameRender` and `GoldenManifest.checkOrWrite`, equal their pins; the drawing's
  `codeReason` and `sceneReason` are nil; the 20 expanded sources through Q2 (`shaderSources(vertices: [("vertex",
  …), ("backdrop-vertex", …)], fragments: programs(count: 18, name: PhasePrismShaders.fragmentName(program:)),
  expand:)`, program 6 through `backdropFragment`, each via `PhasePrismShaders.expanded(_:named:)`) pass
  `ShaderSourcePins.check`, the pins starting `RECORD` (a `RECORD` pin fails and prints `PROBE shader-digest <name>
  <sha256>`); `GoldenManifest.alterationProblems` names a missing, an extra and a malformed entry, `hero`, and the
  `phase-prism-rings.frag` pin for an edited rings source (counterexample 1); stills written only when
  `VC_WRITE_STILLS` is set. Fixture: `ExperienceTests/Fixtures/golden-frames.json`. Check: `sim27-golden`,
  `sim26-golden` (T-023). Needs: T-009 (Q2), T-018, T-002 (Fixtures folder). — Verified 2026-12-11: sim27-golden and sim26-golden exit 0; 21 of 21 frames equal their pins; 20 of 20 shader pins pass; alterations named.
- [X] T-R03G0809-021 [P] [US2] (agent E) `ExperienceTests/PhasePrismLookParityTests.swift`: 18 new `<class>-tier<t>`
  grids (metal, pointer, source at packet 0 and beat 120, ringFull, ringDim, cageLit, the others at beat 0; tiers
  1 … 3) built with Q1 `ParityGrid.tierCases(representatives:in:tiers:name:make:)` from the existing tier-0 cases,
  each at its own tier's look of `PrismLookTable.standard`, 64 × 64 cells, every cell within 2/255 through
  `ParityScene` and `ParityGrid.inspect`, printing `PROBE look-parity <case> <worst>`; a new test
  `classTierGridsMatchTheTwin` asserts `ParityGrid.pairs(existing + new, tierCount: 4, slot:, tier:)` equals
  `ParityGrid.everyPair(slots: Array(0 ..< 8), tierCount: 4)` (32 pairs; removing any one new case fails it naming
  the missing pair); the 18 cases form a new list `classTierCases` (never appended to `tierCases`); the new test draws
  them (18 grids), checks every name of `cases`, `tierCases`, `highlightCases` and `classTierCases` is unique, and calls
  `pairs` with `slot: { $0.partClass?.rawValue }` so the backdrop grids are skipped; `slot(_:)` and the three
  single-tier `wanted` sets (460, 472-473, 565) adopt `pair` only (`everyPair` only in the new 32-pair test); the
  existing tests
  `shadingMatchesTheTwinOnEveryCell`, `tierGridsMatchTheTwin`, `highlightGridsMatchTheTwin`, `lookDigestIsPrinted`,
  `unselectedLitStillsAreUnchanged` and every existing case keep their names, tolerance, `#expect` texts and probe
  lines. Seeds: fixed beats 0 and 120. Check: `sim27-golden`, `sim26-golden` (T-023). Needs: T-009 (Q1). — Verified 2026-12-11: sim27-golden and sim26-golden exit 0; classTierGridsMatchTheTwin passes (18 new grids, 32 of 32 pairs within 2/255); 72 PROBE look-parity lines per runtime.
- [X] T-R03G0809-022 [US2] (lead) Install T-020 and T-021; generate the manifest on sim-27.2 with
  `TEST_RUNNER_VC_WRITE_GOLDENS=1` exported (the write run fails on purpose and is not attested); fill the 20 shader
  pins from its `PROBE shader-digest` lines; assert `golden-frames.json` holds exactly the 21 keys, schema 1, keys
  sorted, LF, no path, UUID, date or device name; commit fixture and pins. Needs: T-020, T-021. — Verified 2026-12-11: write run on sim-27.2 (not attested, failed on purpose) wrote golden-frames.json with exactly 21 keys, schema 1, sorted, LF, no path or UUID; the 20 pins filled from its PROBE shader-digest lines; LookParity passed in the same run (classTierGridsMatchTheTwin included).
- [X] T-R03G0809-023 [US2] (lead) Golden and parity suites with stills on both runtimes in parallel, the still
  directory given only through an exported `TEST_RUNNER_VC_WRITE_STILLS` (never in the argv, so no absolute path
  reaches the evidence): `--name sim27-golden` (`PKG --destination sim-27.2 --result-name g0809-sim27-golden
  --only-testing PPGoldenFrameTests PPLookParityTests`, stills to `docs/apps/phase-prism/stills-golden/ios27`) and
  `--name sim26-golden` (`sim-26.5`, `g0809-sim26-golden`, `…/ios26`) exit 0: 21 of 21 frames equal their pins, 20
  of 20 shader pins pass, 32 of 32 pairs within 2/255; 21 PNG stills per runtime with `SHA256SUMS`. Needs: T-022. — Verified 2026-12-11: sim27-golden (20.1 s) and sim26-golden (21.8 s) exit 0, 11 tests each; 21 PNG stills per runtime (their SHA-256 values are printed by stills-compare; no SHA256SUMS file, as Bessel Fountain's folder); the still folder given only through the exported variable.
- [X] T-R03G0809-024 [US2] (lead) `--name stills-compare` (`python3 scripts/compare_stills.py --dir
  docs/apps/phase-prism/stills-golden`) exit 0: worst difference at most 2/255 over the 21 stills (SC-R03G0809-003).
  Needs: T-023. — Verified 2026-12-11: stills-compare exit 0, worst 0/255 over 21 stills.

## Phase 5: US3 — A real session works end to end (P1)

**Goal**: 12 checkpoints equal one transcript on both runtimes. **Independent test**: the session suite.

- [X] T-R03G0809-025 [P] [US3] (agent F) `ExperienceTests/PhasePrismSessionTests.swift`: one host of
  `PhasePrismInputView` (390 × 844), `PhasePrismExperienceCore` (seed 0, pp-001, `CoreDriver`), `PhasePrismGuideView`
  and the lit drawing (tier 0, beat 0, 128 × 128) on `PuzzleSessionHosting` and `PuzzleSessionTestHosting`, through
  the 12 checkpoints of clarification 3 in order: `fresh`; `tutorial` (step 1); `stale` (through
  `PuzzleSessionScript.staleAndLocked`: `r03-g08.staleTick` refused silently, then `r03-g08.locked` (`lockedNumber` 2,
  as Bessel Fountain's) with its text
  shown and announced, digest and save unchanged both times); `drag` (a touch sweep of chamber 0's dial by −1: phase
  1 → 0); `voiceover` (`accessibilityIncrement()` of element 0: phase 0 → 1, no limit refuses); `check` (commit at
  phase 1: `failedCommit`, the status names the dark bead); `undo` (the state the first run shows, research D6:
  expected phase 0 with one move spent; the lead records it in T-026); `solve` (restart, `chamber.0` +1, commit:
  solved and kept); `save`, `restore` (a new core and view), `watch-start`, `watch-end` through
  `PuzzleSessionScript.saveRestoreWatch`; each checkpoint records name, core digest, frame SHA-256 and the
  accessibility value "status: <text>" then " | <label>: <value>" for elements 0, 100 and 1000
  (`SessionCheckpoint`), compared or written by `SessionTranscript.checkOrWrite`. Assert: a refused action leaves
  the digest unchanged; every checkpoint equals the transcript entry of the same name and index. Fixture:
  `ExperienceTests/Fixtures/session-transcript.json`. Check: `sim27-session`, `sim26-session` (T-027).
  Needs: T-002, T-018. — Verified 2026-12-11: sim27-session and sim26-session exit 0; 12 PROBE session lines each; refused actions leave the digest unchanged.
- [X] T-R03G0809-026 [US3] (lead) Install T-025; generate the transcript on sim-27.2 with
  `TEST_RUNNER_VC_WRITE_GOLDENS=1` exported (the write run fails on purpose, not attested); assert 12 entries in the
  clarified order, schema 1, keys sorted, LF; write the observed `undo` state into this task's tick text and research
  D6; commit the fixture. Needs: T-025. — Verified 2026-12-11: write run on sim-27.2 (not attested) wrote 12 checkpoints in the clarified order, schema 1, LF, no path or UUID; observed undo: phase 0 (pointer up, 0 of 4), one move spent, play open (research D6).
- [X] T-R03G0809-027 [US3] (lead) `--name sim27-session` (`PKG --destination sim-27.2 --result-name
  g0809-sim27-session --only-testing PPSessionTests`) and `--name sim26-session` (`sim-26.5`,
  `g0809-sim26-session`) exit 0: 12 of 12 checkpoints equal the one transcript on both runtimes (SC-R03G0809-004).
  Needs: T-026. — Verified 2026-12-11: sim27-session (7.9 s) and sim26-session (8.2 s) exit 0; 12 of 12 checkpoints equal the one transcript on both runtimes.

## Phase 6: US4 — Opening and closing never grows the game (P2)

**Goal**: 12 cycles inside 16 MB and 0 live GPU parts. **Independent test**: the memory suite alone.

- [X] T-R03G0809-028 [P] [US4] (agent G) `ExperienceTests/PhasePrismMemoryTests.swift`: 12 cycles through
  `PuzzleMemoryCycles.run` in the `FootprintCycles.recordMessages` frame: prepare (seed 0, pp-001, tier 0), the lit
  drawing (`PhasePrismLitDrawing(level:setting:look:palette:reduceFlashing:)` with `PrismPalette(name:)` of pp-001's
  curriculum entry (level and core carry no palette), beat 0, framing camera,
  `#expect(drawing.look.tier == core.qualityTier)`) then the
  geometry drawing (`PhasePrismGeometryDrawing(snapshot:)` of `PhasePrismSceneCompiler.compile` at the core's tier),
  each on its own host after the previous cycle: 3 frames, a memory warning, 1 frame, close; assert `gpuParts` 0
  after each warning and each close and `codeReason` / `sceneReason` / `failureReason` nil; print `PROBE memory
  cycle=<n> footprint=<bytes>`; the bound 16 × 1,048,576 bytes relative to cycle 1 applied only when
  `FootprintCycles.isolatedKey(game: "phase-prism")` (`PHASE_PRISM_MEMORY_ISOLATED`) is "1". Fails if one GPU part
  survives a close. Check: `memory` (T-029). Needs: T-002. — Verified 2026-12-11: memory exit 0; 12 PROBE memory lines, growth 131,072 bytes relative to cycle 1 (bound 16,777,216); gpuParts 0 after each warning and close.
- [X] T-R03G0809-029 [US4] (lead) Install T-028; `--name memory` (`python3 scripts/phase_prism_regression.py --only
  memory`: the suite alone on sim-27.2 with `TEST_RUNNER_PHASE_PRISM_MEMORY_ISOLATED=1`, never in a process with a
  still suite) exit 0 (SC-R03G0809-005). Needs: T-028, T-030 (the script). — Verified 2026-12-11: memory (phase_prism_regression.py --only memory, isolated on sim-27.2) exit 0.

## Phase 7: US5 — The checks run on every change, from one shared implementation (P2)

**Goal**: one command, CI's host part, earlier games unchanged. **Independent test**: the script tests and the
eight commands.

- [X] T-R03G0809-030 [P] [US5] (agent G) `scripts/phase_prism_regression.py`: settings only,
  `Settings.for_game("PhasePrism", "phase-prism", ("Guide", "Input", "LitStill", "LookParity", "PersistenceStill",
  "Still", "Session"), parts=("host", "sim27", "sim26", "memory", "stills"), description=__doc__)` (research D10);
  no presenter run, no package part; plus a snippet file `PhasePrismRegressionTests(GameRegressionScriptCase,
  unittest.TestCase)` (`TOOL` `phase_prism_regression`, `NAME` `phase-prism`, `MODULE` `PhasePrism`, `SUITES`,
  `HOST_FAILING` a real Phase Prism host test name, the seven `check_*` methods, a settings test asserting the five
  parts, two simulator runs, the golden suite alone with stills first and `TEST_RUNNER_PHASE_PRISM_MEMORY_ISOLATED=1`).
  Fixture: the dry-run plan text (no subprocess). Check: `script-tests` (T-031). Needs: T-002. — Verified 2026-12-11: settings as specified (five parts); script-tests exit 0 with the new class.
- [X] T-R03G0809-031 [US5] (lead) `scripts/test_scripts.py`: paste the snippet class; the earlier classes unchanged
  (`git diff` adds lines only); `--name script-tests` (`python3 scripts/test_scripts.py`) exit 0, run alone (no
  run-check, tick or other writer of `.autonomy/migration` meanwhile; no agent `swift test` running). Assert: the new
  class covers dry-run plan, `--only`, `--skip-simulator`, pass, fail naming the part and NOT RUN for a missing
  runtime. Needs: T-030. — Verified 2026-12-11: snippet pasted (git diff adds 56 lines, removes none); script-tests exit 0, run alone.
- [X] T-R03G0809-032 [US5] (lead) `--name phase-prism-regression` (`python3 scripts/phase_prism_regression.py`) exit
  0, printing host, sim27, sim26, memory and stills as PASS and one total line (SC-R03G0809-007). Needs: T-019,
  T-024, T-027, T-029, T-031. — Verified 2026-12-11: phase-prism-regression exit 0 (542 s): host, sim27, sim26, memory and stills PASS and one total PASS line; stills rewritten byte-identically.
- [X] T-R03G0809-033 [US5] (lead) The seven earlier games' commands with `--only host`: `--name
  fountain-regression`, `--name locksmith-regression`, `--name spires-regression`, `--name archipelago-regression`,
  `--name prism-regression` (Prism Symphony), `--name ripple-regression`, `--name helix-regression` exit 0 with
  their summaries byte-equal in form to the sealed ones; CI's round-three host job, half b filter
  `'HarmonicHelix|PrismSymphony|RippleClockwork|PhasePrism'`, already runs the new host suites (no `ci.yml` edit).
  Needs: T-014, T-019. — Verified 2026-12-11: fountain-, locksmith-, spires-, archipelago-, prism-, ripple- and helix-regression (--only host) exit 0, each ending '<game>-regression: PASS'; CI half b filter already includes PhasePrism (no ci.yml edit).

## Phase 8: Polish and cross-cutting

- [X] T-R03G0809-034 (lead) Every Phase Prism suite on sim-27.2 and sim-26.5 in parallel: `--name sim27-all`,
  `--name sim26-all` (`PKG … --only-testing PhasePrismCoreTests PhasePrismSceneTests PhasePrismExperienceTests`,
  split by test class with `--only-testing` if a run nears 540 s) exit 0 (FR-R03G0809-010, SC-R03G0809-006).
  Needs: T-032. — Verified 2026-12-11: sim27-all (217 s) and sim26-all (219 s) exit 0: 208 Core, 44 Scene and 140 Experience tests on each runtime.
- [X] T-R03G0809-035 (lead) `--name ci-local-a` (`swift test --package-path Packages/ExperiencesRound03 --filter
  "BesselFountain|GradientLocksmith|ColorAlchemySpires|HarmonicArchipelago"`) and `--name ci-local-b` (`--filter
  "HarmonicHelix|PrismSymphony|RippleClockwork|PhasePrism"`) exit 0, each in its own foreground call. Needs: T-033. — Verified 2026-12-11: ci-local-a (205 s) and ci-local-b (562 s) exit 0.
- [X] T-R03G0809-036 (lead) VisualCore changed (Q1, Q2): the seven-step reference regression in two chunks, `--name
  reference-1` (`python3 scripts/release_check.py --only reference-engine-xcframework
  reference-build-projectm-ios-sim reference-clean`) and `--name reference-2` (`--only
  reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27
  projectm-reference-ios26`) exit 0. Needs: T-009. — Verified 2026-12-11: reference-1 (23 s) and reference-2 (28 s) exit 0.
- [X] T-R03G0809-037 (lead) The other four package manifests unchanged: `--name harmonic-archipelago-package`,
  `--name harmonic-helix-package`, `--name prism-symphony-package`, `--name ripple-clockwork-package` (each
  `python3 scripts/check_package_manifest.py --experience r03-g0N.<game>`) exit 0; Phase Prism has no manifest until
  R03-G08-10. Needs: T-014. — Verified 2026-12-11: harmonic-archipelago-, harmonic-helix-, prism-symphony- and ripple-clockwork-package exit 0; Phase Prism has no manifest until R03-G08-10.
- [X] T-R03G0809-038 (lead) `docs/automatedtesting.md`: the R03-G08-09 lesson (the copy check's lifts Q1 and Q2 and
  their byte-equal adoption proven by the adopters' simulator probe lines and re-recorded manifests; the 32-pair
  coverage test; the 20 expanded shader pins; stills only through an exported `TEST_RUNNER_VC_WRITE_STILLS`; the
  observed `undo` checkpoint). Needs: T-034. — Verified 2026-12-11: docs/automatedtesting.md R03-G08-09 lesson and Last updated line; docs exit 0.
- [X] T-R03G0809-039 (lead) `README.md` R03-G08 row and date (regression: 100 witnesses and re-solves, 21 golden
  frames, 20 shader pins, 32 parity pairs, 12-checkpoint session, 12 memory cycles; lifts Q1, Q2); then `--name docs`
  (`python3 scripts/validate_docs.py`) and `--name docs-steering` (`python3 scripts/validate_autocreator.py`) exit 0.
  Needs: T-038. — Verified 2026-12-11: README R03-G08 row (R03-G08-09 pass, lifts Q1/Q2, regression spec link) and counts (79 round-three game features, R03-G08-01 ... R03-G08-09); docs and docs-steering exit 0.
- [ ] T-R03G0809-040 [device] After ImplementationLock-100 (`guard-device` passes): frame time and memory at each of
  the four tiers on D1–D3 (SC-R03G0809-008). Do not update D3 from iPadOS 26.5. Not part of this gate's record.
- [X] T-R03G0809-041 (lead) `/speckit-converge`, then `/speckit-implement` on what it appended, again until nothing
  is appended. Needs: T-039. — Verified 2026-12-11: convergence round 2 appended nothing (round 1 appended T-044 ... T-047, all closed)
- [X] T-R03G0809-042 (lead) `--name catalog` (`python3 scripts/build_catalog.py --check`) exit 0 as the last closing
  check, after any `planning_index.py build`. Needs: T-041. — Verified 2026-12-11: --name catalog (build_catalog.py --check) exit 0, run last
- [X] T-R03G0809-043 (lead) Seal and record R03-G08-09 (`migration_ledger.py`), commit, `prepush_scan.py`, push to
  `origin main`; then `next`. Needs: T-042. — Verified 2026-12-11: sealed and recorded pass; pushed after prepush_scan PASS

## Dependencies

- T-001 → T-002, T-003 → Phase 2: T-004 … T-007 (agent H, parallel) → T-008 → T-009; T-010 … T-012 (agent I,
  drafted against the contract's Q1/Q2 signatures) → T-013 → T-014.
- T-014 → every Phase Prism install: US1 (T-015 … T-019) → US2 (T-020 … T-024), US3 (T-025 … T-027) and US4
  (T-028, T-029) are independent of each other and share only the Fixtures folder of T-002 (each fixture has one
  writer, the lead); T-029 needs the script of T-030.
- US5: T-030 → T-031; T-032 needs T-019, T-024, T-027, T-029, T-031; T-033 needs T-014 and T-019.
- Polish: T-034 … T-037 after US5; T-038 → T-039 → T-041 → T-042 → T-043. T-040 waits for ImplementationLock-100.
- No two tasks write the same file: the shared `GoldenFrameSuite.swift` and its tests are H's alone; each adopter
  file is I's alone; `PhasePrismLookParityTests.swift` is E's alone; fixtures, stills, manifests, `Package.swift`,
  `test_scripts.py`, the baseline and every document are the lead's.

## Parallel examples

- Round 1 (agents at once, at most ten): H (T-004 … T-007), I (T-010 … T-012), B (T-015, T-016), C (T-017, T-018),
  D (T-020), E (T-021), F (T-025), G (T-028, T-030): eight agents. D and E draft against the contract's Q1/Q2
  signatures and are installed only after T-014.
- Simulator runs: sim-27.2 and sim-26.5 in parallel (adopters, golden, session, all); the memory suite alone;
  verify-style runs never overlap; no source edit while a run compiles the working tree.

## Implementation strategy

Lifts first (Phase 2), proven byte-equal in the three adopters on both runtimes and committed with their manifests.
Then MVP US1 (host regression), then US2 and US3 (simulator goldens and session), US4, and US5 last, since its command
runs the other parts. Closing checks, docs, converge, catalog last, seal and record.

## Phase 9: Convergence

- [X] T-R03G0809-044 (lead) Run `--name vc-host-all` (`swift test --package-path Packages/VisualCore`) exit 0 once after
  the lifts Q1/Q2, as plan.md's compile and test plan (Analysis amendment 7) requires per plan: vc-host-all (missing) — Verified 2026-12-11: vc-host-all exit 0 (43 s): every VisualCore host suite passed.
- [X] T-R03G0809-045 (lead) Before T-043, `gh run list` shows the `ci` run of 45eeb5991 or a later commit completed
  `success`, round-three host half b included; fix any failure first per SC-R03G0809-007, FR-R03G0809-011 (partial) — Verified 2026-12-11: ci run 48753569698 on 6deed8fb9 (after 45eeb5991; app-build 45 -> 60 minutes after run 48746395490 was cut in the cache save) completed success, all eight jobs, round-three host halves a and b included
- [X] T-R03G0809-046 (agent B) `PhasePrism/CoreTests/PhasePrismRegressionTests.swift`: in-memory pair tests for the
  two spec edge cases — pp-001's stored move replaced by a step of a fixed or locked dial (`witness` named, only
  pp-001 fails) and pp-001 marked `certifiedImpossible` (the failing parts named for pp-001 only, pinned from the
  first run); check `host-regression-2` per spec §Edge cases (partial) — Verified 2026-12-11: host-regression-2 exit 0 (14 tests): a stored move on pp-001's locked harmonic names moves and witness; pp-001 marked certifiedImpossible names witness; only pp-001 fails.
- [X] T-R03G0809-047 (lead) spec.md §Input schema: the `VC_WRITE_STILLS` row says golden stills only (the session
  suite writes none, as in every earlier game); `docs-2` (`python3 scripts/validate_docs.py`) exit 0 per spec §Input
  schema (contradicts) — Verified 2026-12-11: spec.md VC_WRITE_STILLS row says golden stills only; docs-2 exit 0.
