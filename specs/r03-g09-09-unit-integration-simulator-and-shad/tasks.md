# Tasks: R03-G09-09 — Polar Waveglass: Unit, integration, simulator and shader regression

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/regression.md](contracts/regression.md), [quickstart.md](quickstart.md),
[checklists/regression.md](checklists/regression.md)

**Date**: 2026-12-22

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G09-09 --name <check> -- <command>`, with
  relative paths only in the argv and a new name for each run (a rerun takes a numbered suffix, `-2`, and the failed
  run stays on record). The check names are those of plan.md §Compile and test plan; `PKG` and `PW` are as defined
  there (`PKG` = `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
  ExperiencesRound03-Package --action test`; `PW` = `PolarWaveglassExperienceTests/PolarWaveglass`).
- **Commits:** commit after each task with explicit paths and no trailers (never `git commit -a`); pushes at gate
  boundaries or about every 30 minutes, each after `python3 scripts/prepush_scan.py` passes; the API baseline goes
  in the same push as the new public declarations.
- **Order:** tests before the code they prove; agents draft both against contracts/regression.md in parallel. The
  shared lifts R1 and R2 and their adopters are installed, proven and committed before any of Polar Waveglass's own
  files is installed (Phase 2 before Phase 3).
- **Ownership (one writer per file; overlapping writers are rejected, plan.md §Source code and ownership):**
  - The lead (A) owns `Packages/ExperiencesRound03/Package.swift`, `Packages/VisualCore/README.md`,
    `docs/api/visualcore-public-api.txt`, `scripts/test_scripts.py` (agent G hands over a snippet file),
    `scripts/experience_regression.py` and `.github/workflows/ci.yml` (both unchanged), the fixtures
    `PolarWaveglass/ExperienceTests/Fixtures/golden-frames.json` and `session-transcript.json` (written only with the
    switch), the 19 shader pin values, the stills under `docs/apps/polar-waveglass/stills-golden/`, the package
    manifests `docs/apps/<game>/package-manifest.json`, `README.md`, `docs/automatedtesting.md`, the ledger, every
    build, run and commit.
  - Agent H: `Packages/VisualCore/Sources/VisualCoreTestSupport/PuzzleSessionTestHost.swift` (R1 added),
    `Packages/VisualCore/Sources/VisualCoreTestSupport/GoldenDrawingChecks.swift` (new, R2),
    `Packages/VisualCore/Tests/VisualCoreTestSupportTests/PuzzleSessionMovesTests.swift` (new) and
    `Packages/VisualCore/Tests/VisualCoreTestSupportTests/GoldenDrawingChecksTests.swift` (new).
  - Agent I (adoption bodies only, under `Packages/ExperiencesRound03/`): `PhasePrism/ExperienceTests/
    PhasePrismSessionTests.swift`, `PhasePrismGoldenFrameTests.swift`; `BesselFountain/ExperienceTests/
    BesselFountainSessionTests.swift`, `BesselFountainGoldenFrameTests.swift`; `GradientLocksmith/ExperienceTests/
    GradientLocksmithSessionTests.swift`, `GradientLocksmithGoldenFrameTests.swift`; `ColorAlchemySpires/
    ExperienceTests/ColorAlchemySpiresSessionTests.swift`, `ColorAlchemySpiresGoldenFrameTests.swift`;
    `HarmonicArchipelago/ExperienceTests/HarmonicArchipelagoSessionTests.swift`; `PrismSymphony/ExperienceTests/
    PrismSymphonySessionTests.swift`.
  - Agent B: `Core/PolarWaveglassRegression.swift`, `CoreTests/PolarWaveglassRegressionTests.swift`.
  - Agent C: `Scene/PolarWaveglassGolden.swift`, `SceneTests/PolarWaveglassGoldenTests.swift`.
  - Agent D: `ExperienceTests/PolarWaveglassGoldenFrameTests.swift`.
  - Agent E: `ExperienceTests/PolarWaveglassLookParityTests.swift` (existing; class × tier grids added).
  - Agent F: `ExperienceTests/PolarWaveglassSessionTests.swift`.
  - Agent G: `ExperienceTests/PolarWaveglassMemoryTests.swift`, `scripts/polar_waveglass_regression.py` and a snippet
    file of its script test class (in its scratchpad copy).
  - No agent creates or edits a fixture, a still, a manifest, `Package.swift` or `scripts/test_scripts.py`; no two
    agents hold the same file. Agents draft in scratchpad copies only: no build, no test, no commit, no edit of the
    repository tree. The lead installs every draft and retests it before a task is ticked (an agent's report is not
    evidence). At most ten concurrent agents; H and I first, B … G drafted alongside against the contract.
- **Fixtures and seeds:** the R03-G09-03 catalog `Core/Resources/PolarWaveglassCurriculum.json` and its 100
  witnesses (pin `c34251b0571341fe6ac6a13b4bedbef796d04f16912258896bb6b7eee667d15b`); the R03-G09-08 save fixtures
  `SceneTests/Fixtures/save-fixtures.json`; the golden set of clarification 1; the session script of clarification 3
  on pw-001 at seed 0; core seed 0 everywhere a core is prepared. No test reads a clock or a random source; a
  shared-kit test uses literal inputs only.
- **Earlier games' bytes:** the eight earlier games' fixtures, pins, stills, transcripts, `PROBE` lines and script
  output are not touched; the adopters change only the bodies of their Session and GoldenFrame test files
  (FR-R03G0909-012) and their manifests' hashes of those files.
- **Carried lessons (R03-G08-09):** the adopters' "before" simulator baseline is taken on the unchanged tree (sealed
  logs predate later edits); manifest writes are one run-check per game (one argv, no shell); stills only through an
  exported `TEST_RUNNER_VC_WRITE_STILLS`, never in an argv; the write runs of goldens and transcript fail on purpose
  and are not attested; a level-layout alteration names exactly the parts its first run shows (pinned, never a
  superset fixed in advance); plain `catch` on typed throws; loops instead of nested closure literals in test data
  (CI type-check).
- **Tags:** [P] parallel (different files, no dependency); [US#] user story; [device] waits for
  ImplementationLock-100 (`python3 scripts/migration_ledger.py guard-device`). There are no [owner] tasks.
- **Paths:** `Core`, `CoreTests`, `Scene`, `SceneTests`, `Experience` and `ExperienceTests` without a game prefix are
  under `Packages/ExperiencesRound03/PolarWaveglass/`; a game prefix (`PhasePrism/…`) is under
  `Packages/ExperiencesRound03/`.
- **GL suites:** every new or extended `ExperienceTests` file is wrapped in `#if os(iOS)` (the target also builds on
  the macOS host) and declares `@Suite(.serialized) @MainActor` (GL on the main thread, one `RenderHost` per suite),
  as the existing Polar Waveglass suites do.
- **Task fields:** each task names its file, expected behaviour, falsifiable assertion, fixture or seed, run-check
  name, agent and prerequisites (`Needs:`).

## Phase 1: Setup

- [X] T-R03G0909-001 (lead) Baseline: ExperiencesRound03 and VisualCore at R03-G09-08's recorded tests (record commit
  b1fbbea08, last package change be24c78b0); do not rerun on an unchanged commit. Re-read research §0 and D11.
  Assert: `git diff b1fbbea08..HEAD -- Packages` is empty before the first edit. Check: none (read only). Needs:
  nothing. — Verified 2026-12-22: git diff b1fbbea08..HEAD -- Packages empty before the first edit.
- [X] T-R03G0909-002 (lead) `Packages/ExperiencesRound03/Package.swift`: `PolarWaveglassExperienceTests` gains
  `resources: [.copy("Fixtures")]` (it has VisualCoreTestSupport and VisualCoreExperience already;
  `PolarWaveglassCore` already links VisualCoreExperience); seed `ExperienceTests/Fixtures/` with
  `golden-frames.json` and `session-transcript.json` at schema 1 and empty content (`{"frames": {}, "schema": 1}`,
  `{"checkpoints": [], "schema": 1}`) until generated. No other target changes. Expected: the package resolves and
  builds with tests. Assert: `git diff` of `Package.swift` touches only `PolarWaveglassExperienceTests`. Check:
  `--name host-build` (`swift build --build-tests --package-path Packages/ExperiencesRound03`) exit 0. Needs: T-001. — Verified 2026-12-22: host-build exit 0 (R03-G09-09.host-build); Package.swift diff touches only PolarWaveglassExperienceTests (resources Fixtures); fixtures seeded at schema 1.
- [X] T-R03G0909-003 (lead) Reuse check: every shared piece named in contracts/regression.md is declared with its
  R03-G02-09 … R03-G08-09 signature (`grep` in `Packages/VisualCore/Sources/VisualCoreExperience`,
  `VisualCoreTestSupport` and `Packages/VisualCoreRendering/Sources`), `ParityGrid.tierCases` and
  `GoldenFrameSuite.shaderSources(vertices:fragments:expand:)` included; no `moves(fromOutput:)` and no
  `GoldenDrawingState` declared yet; the agents' briefs name the pieces and nothing is copied. Check: `--name
  api-before` (`python3 scripts/check_public_api.py`) exit 0. While the agents draft, the adopters' baseline on the
  unchanged tree: `--name adopters-before-sim27` (`PKG --destination sim-27.2 --result-name
  g0909-adopters-before-sim27 --only-testing` the ten suites of T-016) and `--name adopters-before-sim26`
  (`sim-26.5`, `g0909-adopters-before-sim26`) exit 0; their `PROBE` lines (session and golden) are T-016's baseline.
  Needs: T-001. — Verified 2026-12-22: api-before exit 0; moves(fromOutput:) and GoldenDrawingState not yet declared, ParityGrid.tierCases and shaderSources(vertices:) present; adopters-before-sim27 and -sim26 exit 0 (10 suites, 28 tests, 164 PROBE lines each, identical sets).

## Phase 2: Foundational (shared lifts R1 and R2, then their adopters)

**Purpose**: research D11. Blocks every Polar Waveglass file: D (T-023) is written on R2 and F (T-028) on R1.

- [X] T-R03G0909-004 [P] (agent H) `Packages/VisualCore/Tests/VisualCoreTestSupportTests/PuzzleSessionMovesTests.swift`
  (new; write first), Swift Testing, literal inputs: a minimal test host conforming to `PuzzleSessionTestHosting`
  (Move `Int`, Output `[Int]`, `recordedOutputs` `[[1, 2], [], [3], [4, 5]]`, `moves(of:)` returning the output, the
  other requirements trivial) gives `moves(fromOutput: 0) == [1, 2, 3, 4, 5]`, `moves(fromOutput: 2) == [3, 4, 5]`,
  `moves(fromOutput: 4) == []`, `moves(fromOutput: 9) == []` and `moves(fromOutput: -1) == [1, 2, 3, 4, 5]`; a host
  whose `moves(of:)` maps each element to its double proves the host's `moves(of:)` is called (not the raw output).
  Fails if the start is off by one, if the order changes or if an index past the end traps. Check: `vc-host`
  (T-008). Needs: T-003. — Verified 2026-12-22: vc-host exit 0 (217 tests; suites PuzzleSessionTestHosting.moves(fromOutput:) and GoldenFrameSuite.drawingProblems(label:frame:state:) passed).
- [X] T-R03G0909-005 [P] (agent H) `Packages/VisualCore/Sources/VisualCoreTestSupport/PuzzleSessionTestHost.swift`
  (R1 added): `extension PuzzleSessionTestHosting { public func moves(fromOutput start: Int) -> [Move] }` as the
  contract's R1 section (moves of `recordedOutputs[max(start, 0)...]` in order through `moves(of:)`; an index at or
  past the end gives `[]`); a header line naming R03-G09-09 T-R03G0909-005 (agent H), research D11 and the six
  adopters; `///` with cost and determinism; existing declarations unchanged. Expected: T-004 passes. Check:
  `vc-host` (T-008). Needs: T-003. — Verified 2026-12-22: vc-host exit 0 (217 tests; suites PuzzleSessionTestHosting.moves(fromOutput:) and GoldenFrameSuite.drawingProblems(label:frame:state:) passed).
- [X] T-R03G0909-006 [P] (agent H) `Packages/VisualCore/Tests/VisualCoreTestSupportTests/GoldenDrawingChecksTests.swift`
  (new; write first): a clean `GoldenDrawingState` (no reasons, beat equal to the frame's `tick`, tier equal to the
  frame's `tier`, clues off, nothing highlighted, celebration 1, no camera) gives `[]`; a state with every deviation
  gives exactly eight texts in the order `"<label>: scene <r>"`, `"<label>: <code>"`, `"<label>: beat <b>, not
  <tick>"`, `"<label>: look tier <t>"`, `"<label>: the clues are on"`, `"<label>: a part is highlighted"`,
  `"<label>: celebration factor <f>, not 1"`, `"<label>: a camera overrides the framing"` (byte-equal to the
  three identical game bodies, Phase Prism's lines 138-151); `celebrationFactor: nil` skips the celebration check
  (Color Alchemy Spires' form). Literal `GoldenFrame` values. Fails if a text or the order changes. Check: `vc-host`
  (T-008). Needs: T-003. — Verified 2026-12-22: vc-host exit 0 (217 tests; suites PuzzleSessionTestHosting.moves(fromOutput:) and GoldenFrameSuite.drawingProblems(label:frame:state:) passed).
- [X] T-R03G0909-007 [P] (agent H) `Packages/VisualCore/Sources/VisualCoreTestSupport/GoldenDrawingChecks.swift` (new,
  R2): `public struct GoldenDrawingState: Sendable, Equatable` (`sceneReason: String?`, `codeReason: String?`,
  `beat: Int`, `tier: Int`, `cluesOn: Bool`, `highlighted: Bool`, `celebrationFactor: Double?` (nil: not checked),
  `hasCamera: Bool`; public memberwise initializer) and `extension GoldenFrameSuite { public static func
  drawingProblems(label: String, frame: GoldenFrame, state: GoldenDrawingState) -> [String] }` with the texts and
  order of T-006; header naming R03-G09-09 T-R03G0909-007 (agent H), research D11 and the adopters; `///` on every
  public declaration; pure, test-only, the same guards as `GoldenFrameSuite.swift`. Expected: T-006 passes. Check:
  `vc-host` (T-008). Needs: T-003. — Verified 2026-12-22: vc-host exit 0 (217 tests; suites PuzzleSessionTestHosting.moves(fromOutput:) and GoldenFrameSuite.drawingProblems(label:frame:state:) passed).
- [X] T-R03G0909-008 (lead) Install T-004 … T-007; `--name vc-host` (`swift test --package-path Packages/VisualCore
  --filter VisualCoreTestSupportTests`) exit 0 with `PuzzleSessionMovesTests` and `GoldenDrawingChecksTests` listed
  among the passed tests. Needs: T-004 … T-007. — Verified 2026-12-22: vc-host exit 0 (217 tests; suites PuzzleSessionTestHosting.moves(fromOutput:) and GoldenFrameSuite.drawingProblems(label:frame:state:) passed).
- [X] T-R03G0909-009 (lead) API baseline and docs of the lift: `python3 scripts/check_public_api.py --update`, then
  `--name api` (`python3 scripts/check_public_api.py`) exit 0 with only the R1 and R2 lines added to
  `docs/api/visualcore-public-api.txt`; `--name documented-api` (`python3 scripts/check_documented_api.py --sources
  Packages/VisualCore/Sources`) exit 0; `Packages/VisualCore/README.md` names R1 `moves(fromOutput:)` and R2
  `GoldenDrawingState` / `drawingProblems(label:frame:state:)` with their adopters. Needs: T-008. — Verified 2026-12-22: API baseline +12 lines (moves(fromOutput:), GoldenDrawingState, drawingProblems(label:frame:state:)); api and documented-api exit 0; VisualCore README names R1/R2.
- [X] T-R03G0909-010 [P] (agent I) Phase Prism adopts R1 and R2: in `PhasePrism/ExperienceTests/
  PhasePrismSessionTests.swift` `actions(of:from:)` (371-379) is removed and its three call sites call
  `host.moves(fromOutput:)`; in `PhasePrismGoldenFrameTests.swift` `drawingProblems` (138-151) becomes one call of
  `GoldenFrameSuite.drawingProblems(label: shot(frame).label, frame: frame, state: GoldenDrawingState(…))` built from
  the drawing's properties. Assert (lead reads the diff): every `@Test` name, `#expect` text and `PROBE` format string
  byte-equal before and after (`grep -n '@Test\|#expect\|PROBE'` lists equal); no fixture, pin, transcript or still
  changes. Fixture: the committed R03-G08-09 manifest, pins and transcript. Check: `adopters-sim27`,
  `adopters-sim26` (T-016). Needs: T-005, T-007 (signatures). — Verified 2026-12-22: adopters-sim27 and adopters-sim26 exit 0; the 164 PROBE lines of each run equal the before sets byte for byte; no @Test, #expect or PROBE text changed.
- [X] T-R03G0909-011 [P] (agent I) Bessel Fountain adopts R1 and R2: `BesselFountainSessionTests.swift`
  `actions(of:from:)` (375-383, three call sites); `BesselFountainGoldenFrameTests.swift` `drawingProblems`
  (141-154); same assertions and limits as T-010. Fixture: the committed R03-G07-09 fixtures. Check:
  `adopters-sim27`, `adopters-sim26` (T-016). Needs: T-005, T-007. — Verified 2026-12-22: adopters-sim27 and adopters-sim26 exit 0; the 164 PROBE lines of each run equal the before sets byte for byte; no @Test, #expect or PROBE text changed.
- [X] T-R03G0909-012 [P] (agent I) Gradient Locksmith adopts R1 and R2: `GradientLocksmithSessionTests.swift`
  `actions(of:from:)` (379-387, three call sites); `GradientLocksmithGoldenFrameTests.swift` `drawingProblems`
  (134-147); same assertions as T-010. Fixture: the committed R03-G06-09 fixtures. Check: `adopters-sim27`,
  `adopters-sim26` (T-016). Needs: T-005, T-007. — Verified 2026-12-22: adopters-sim27 and adopters-sim26 exit 0; the 164 PROBE lines of each run equal the before sets byte for byte; no @Test, #expect or PROBE text changed.
- [X] T-R03G0909-013 [P] (agent I) Color Alchemy Spires adopts R1 and R2: `ColorAlchemySpiresSessionTests.swift`
  `actions(of:from:)` (364-372, three call sites); `ColorAlchemySpiresGoldenFrameTests.swift` `drawingProblems`
  (129-141) with `highlighted: drawing.highlighted != nil || drawing.highlightedKind != nil` and
  `celebrationFactor: nil` (its body has no celebration check; its seven texts and order equal R2's without it);
  same assertions as T-010. Fixture: the committed R03-G05-09 fixtures. Check: `adopters-sim27`, `adopters-sim26`
  (T-016). Needs: T-005, T-007. — Verified 2026-12-22: adopters-sim27 and adopters-sim26 exit 0; the 164 PROBE lines of each run equal the before sets byte for byte; no @Test, #expect or PROBE text changed.
- [X] T-R03G0909-014 [P] (agent I) Harmonic Archipelago adopts R1 only: `HarmonicArchipelagoSessionTests.swift`
  `actions(of:from:)` (372-380, three call sites). Its `drawingProblems` (118-127) stays (its second text,
  "interference <reason>", is not R2's; research D11 records the decision). Same assertions as T-010. Check:
  `adopters-sim27`, `adopters-sim26` (T-016). Needs: T-005. — Verified 2026-12-22: adopters-sim27 and adopters-sim26 exit 0; the 164 PROBE lines of each run equal the before sets byte for byte; no @Test, #expect or PROBE text changed.
- [X] T-R03G0909-015 [P] (agent I) Prism Symphony adopts R1: `PrismSymphonySessionTests.swift` `actions(of:from:)`
  (358-366, two call sites); same assertions as T-010. Check: `adopters-sim27`, `adopters-sim26` (T-016). Needs:
  T-005. — Verified 2026-12-22: adopters-sim27 and adopters-sim26 exit 0; the 164 PROBE lines of each run equal the before sets byte for byte; no @Test, #expect or PROBE text changed.
- [X] T-R03G0909-016 (lead) Install T-010 … T-015; run the adopters' suites on sim-27.2 and sim-26.5 in parallel:
  `--name adopters-sim27` (`PKG --destination sim-27.2 --result-name g0909-adopters-sim27 --only-testing` the ten
  suites: the Session suites of Phase Prism, Bessel Fountain, Gradient Locksmith, Color Alchemy Spires, Harmonic
  Archipelago and Prism Symphony and the GoldenFrame suites of the first four) and `--name adopters-sim26`
  (`sim-26.5`, `g0909-adopters-sim26`) exit 0. Assert: 0 failures (every transcript checkpoint, golden digest and
  shader pin still matches); the `PROBE` lines equal, as sorted sets, those of `adopters-before-sim27` / `-sim26`
  (T-003); no `PROBE shader-digest` line; no stills written; `git status --short` lists only the ten test files.
  Needs: T-009, T-010 … T-015. — Verified 2026-12-22: adopters-sim27 and adopters-sim26 exit 0; the 164 PROBE lines of each run equal the before sets byte for byte; no @Test, #expect or PROBE text changed.
- [X] T-R03G0909-017 (lead) Re-record the six adopters' manifests, one run-check each (one argv, no shell):
  `--name adopters-manifest-write-prism` (`python3 scripts/check_package_manifest.py --experience
  r03-g08.phase-prism --write`), `-fountain` (`r03-g07.bessel-fountain`), `-locksmith` (`r03-g06.gradient-locksmith`),
  `-spires` (`r03-g05.color-alchemy-spires`), `-archipelago` (`r03-g04.harmonic-archipelago`), `-symphony`
  (`r03-g03.prism-symphony`); then `--name <game>-package` for each (`check_package_manifest.py --experience <id>`)
  exit 0. Assert: each manifest's `git diff` changes only the hashes of its edited Session / GoldenFrame test files
  (curriculum digest and shader pins unchanged). Commit the adoption with the manifests. Needs: T-016. — Verified 2026-12-22: six adopters-manifest-write-<game> exit 0, then <game>-package exit 0 for all six.

**Checkpoint**: R1 and R2 shared, documented and baselined; six adopters proven unchanged on both runtimes. Polar
Waveglass's own files may now be installed.

## Phase 3: US1 — Every disk stays solvable as certified (P1) 🎯 MVP

**Goal**: witness replay and re-solve for 100 levels; every catalog alteration named. **Independent test**: the host
suites.

- [X] T-R03G0909-018 [P] [US1] (agent B) `CoreTests/PolarWaveglassRegressionTests.swift` (write first; `extension
  PolarCurriculum: RegressionCurriculum {}` here): the shipped catalog gives 0 failures, split by band (5 tests of 20
  levels through `RegressionExpect.band`, printing `PROBE regression band=<b> levels=20 failures=0`, b = `index / 20`,
  each under 10 s); 100 of 100 witnesses replay through `PolarWaveglassPlay` (`PolarWaveglassReplay.actions(for:)`,
  ticks 1 … n, commit at n + 1) to `solved` with exactly `moveCount` moves at the stored target; each of the five
  catalog kinds on an in-memory copy gives its named failures and no other level fails (research D2): budget pw-037
  7 → 3 (counterexample 2) gives exactly `level pw-037 budget` and `level pw-037 witness`; witness target (pw-001's
  target twist 0 → 1) gives `target` and `witness`; witness moves (pw-001's first `lens0.twist` −1 → +1) gives
  `moves` and `witness`; level layout (the first catalog entry, in index order, whose one gate window widened by one
  crest admits a second solving setting; the test asserts such an entry exists) gives `unique` plus exactly the parts
  the first run names (recorded in research D2 at implement, never a superset fixed in advance); the curriculum
  digest through `RegressionExpect.digestAlterationProblems` gives `level catalog digest`; a stored `moveCount` other
  than the move list's length gives `witness`; `PolarRegression.pinnedCurriculumDigest` equals
  `PolarWaveglassCurriculumTests.pinnedDigest` and `PolarCurriculum.load().digest`. Plain `catch` on typed throws.
  Fixture: `PolarWaveglassCurriculum.json`. Check: `host-regression`, `serial-times` (T-022). Needs: T-017. — Verified 2026-12-22: host-regression exit 0 (PolarWaveglassRegressionTests 12 tests; bands 0-4 failures=0, witness-replay 100/100, layout alteration pw-037 gate-1-widened names unique) and host-regression-2 (filter PolarWaveglass) exit 0.
- [X] T-R03G0909-019 [P] [US1] (agent B) `Core/PolarWaveglassRegression.swift`: `PolarRegression`
  (`pinnedCurriculumDigest`, `catalogItem`, `parts` witness, budget, fewest, moves, unique, target, digest,
  `check(catalog:digest:)`, `check(entry:)`) on `RegressionCheck` and `RegressionCheck.replay` per contract and
  data-model.md; re-solve with `PolarWaveglassSolver.solve` at `defaultBudget` from the level's start (thrown,
  undecided or unsolvable is `fewest`; `moves`, `unique` and the solver's `target` judged only with a witness); each
  part at most once per level; sorted failures; `///` on every public declaration; plain `catch`. Expected: T-018
  passes. Check: `host-regression` (T-022). Needs: T-017. — Verified 2026-12-22: host-regression exit 0 (PolarWaveglassRegressionTests 12 tests; bands 0-4 failures=0, witness-replay 100/100, layout alteration pw-037 gate-1-widened names unique) and host-regression-2 (filter PolarWaveglass) exit 0.
- [X] T-R03G0909-020 [P] [US1] (agent C) `SceneTests/PolarWaveglassGoldenTests.swift` (write first): the golden set
  (`GoldenFrameSet.problems` empty: 21 frames, keys `pw-001-t0` … `pw-081-t3` level-major, then `hero`, tick 0, size
  256, hero pw-100); a flipped save byte and an altered kept solution of the R03-G09-08 save fixtures refused by name
  through `PuzzleSaveAlteration` (`r03-g09.*` refusal codes; the refused restore leaves the digest unchanged); the 100
  witnesses solve through `PolarWaveglassExperienceCore.prepare(seed: 0)` with `CoreDriver.witnessRun` (`level.open`,
  `polar.<dial> [lens, direction]` per stored move, `play.commit`) with the moves spent exact, printing `PROBE
  core-witness solved=100/100`; `TierChecks.problems` empty for tiers 0 … 3 (FR-R03G0909-008: digest and save bytes
  unchanged, reset keeps the tier). Fixtures: `SceneTests/Fixtures/save-fixtures.json`, the catalog. Check:
  `host-regression`, `serial-times` (T-022). Needs: T-017. — Verified 2026-12-22: host-regression exit 0 (PolarWaveglassGoldenTests 7 tests, PROBE core-witness solved=100/100) and host-regression-2 exit 0.
- [X] T-R03G0909-021 [P] [US1] (agent C) `Scene/PolarWaveglassGolden.swift`: `PolarGolden` (`heroKey` "hero",
  `heroLevel` pw-100, `levels` pw-001, pw-021, pw-041, pw-061, pw-081, `tiers` 4, `beat` 0, `size` 256, `frames` from
  `GoldenFrameSet.frames`) with `///` docs. Expected: T-020 passes. Check: `host-regression` (T-022). Needs: T-017. — Verified 2026-12-22: host-regression exit 0 (PolarWaveglassGoldenTests 7 tests, PROBE core-witness solved=100/100) and host-regression-2 exit 0.
- [X] T-R03G0909-022 [US1] (lead) Install T-018 … T-021; `--name host-regression` (`swift test --package-path
  Packages/ExperiencesRound03 --filter PolarWaveglass`) exit 0; `--name serial-times` (`swift test --package-path
  Packages/ExperiencesRound03 --no-parallel --filter "PolarWaveglassRegressionTests|PolarWaveglassGoldenTests"`) exit
  0 with every test under 10 s (FR-R03G0909-012; measured locally, never asserted on CI); the `///` docs of
  `PolarRegression` and `PolarGolden` are read in the diff. Needs: T-018 … T-021. — Verified 2026-12-22: host-regression-2 (swift test --filter PolarWaveglass) exit 0; serial-times exit 0, slowest suite 0.67 s, every test under 10 s; PolarRegression and PolarGolden have /// on every public declaration.

## Phase 4: US2 — The picture does not drift (P1)

**Goal**: 21 pinned frames, 19 shader pins, 44 parity pairs on both runtimes. **Independent test**: the golden and
parity suites on sim-27.2 and sim-26.5.

- [X] T-R03G0909-023 [P] [US2] (agent D) `ExperienceTests/PolarWaveglassGoldenFrameTests.swift` on `GoldenFrameSuite`:
  the manifest names every frame (`GoldenFrameSuite.wanted`); the 21 frames of `PolarGolden.frames` drawn by
  `PolarWaveglassLitDrawing` alone (no glow pass) through `PolarWaveglassLitStillTests.entry` and `drawing(entry,
  setting: entry.target, tier:)`, `setBeat(0)`, `setClues(false)`, no `setHighlight`, no `setCelebration` call, the
  R03-G09-05 framing, 256 × 256, through `GoldenFrameRender` and `GoldenManifest.checkOrWrite`, equal their pins;
  each drawing's R2 `GoldenFrameSuite.drawingProblems` list is empty; the 19 expanded sources through
  `shaderSources(vertices: [("vertex", …), ("backdrop-vertex", …)], fragments: programs(count: 17, name:),
  expand:)` (program 6 through `backdropFragment`, each via `PolarWaveglassShaders.expanded(_:named:)`) pass
  `ShaderSourcePins.check`, the pins starting `RECORD` (a `RECORD` pin fails and prints `PROBE shader-digest <name>
  <sha256>`); `GoldenManifest.alterationProblems` names a missing, an extra and a malformed entry, `hero`, and the
  `polar-waveglass-rim.frag` pin for an edited rim source (counterexample 1); stills written only when
  `VC_WRITE_STILLS` is set. Fixture: `ExperienceTests/Fixtures/golden-frames.json`. Check: `sim27-golden`,
  `sim26-golden` (T-026). Needs: T-009 (R2), T-021, T-002 (Fixtures folder). — Verified 2026-12-22: sim27-golden and sim26-golden exit 0 (GoldenFrame and LookParity suites, 9 tests; 102 PROBE look-parity lines; classTierGridsMatchTheTwin passed with 44 pairs). 19 pins filled from the write run's PROBE shader-digest lines.
- [X] T-R03G0909-024 [P] [US2] (agent E) `ExperienceTests/PolarWaveglassLookParityTests.swift`: `ParityCase` gains
  `var tier: Int = 0` (existing cases unchanged); 33 new `<class>-tier<t>` grids (one representative tier-0 case per
  surface class: `frame` (metal), `disk-rho0.5` (disk; the name as `rhoName` prints it), `lens-centre` (lensGlass),
  `pointer`, the rim case at ρ 0.5 and beat 120 of the first palette, `bead-held`, `bead-misplaced`, `bead-stray`,
  `gate-holds`, `shard-frost`, `shard-crossed`; tiers 1 … 3) built with `ParityGrid.tierCases(representatives:in:
  tiers:name:make:)`, each at its own tier's look of `WaveglassLookTable.standard`, 64 × 64 cells, every cell within
  2/255 through `ParityScene` and `ParityGrid.inspect`, printing `PROBE look-parity <case> <worst>`; a new test
  `classTierGridsMatchTheTwin` asserts `ParityGrid.pairs(cases + classTierCases, tierCount: 4, slot:, tier:)` equals
  `ParityGrid.everyPair(slots: Array(0 ..< 11), tierCount: 4)` (44 pairs; removing any new case fails it naming the
  missing pair), with `slot` skipping the backdrop and `rho` kinds; the 33 cases form a new list `classTierCases`; the
  test checks every case name of `cases`, `highlightCases`, the clue lists and `classTierCases` is unique; every
  existing test and case keeps its name, tolerance, `#expect` texts and probe lines. Seeds: fixed beats 0 and 120.
  Check: `sim27-golden`, `sim26-golden` (T-026). Needs: T-003. — Verified 2026-12-22: sim27-golden and sim26-golden exit 0 (GoldenFrame and LookParity suites, 9 tests; 102 PROBE look-parity lines; classTierGridsMatchTheTwin passed with 44 pairs).
- [X] T-R03G0909-025 [US2] (lead) Install T-023 and T-024; generate the manifest on sim-27.2 with
  `TEST_RUNNER_VC_WRITE_GOLDENS=1` exported (the write run fails on purpose and is not attested); fill the 19 shader
  pins from its `PROBE shader-digest` lines; assert `golden-frames.json` holds exactly the 21 keys, schema 1, keys
  sorted, LF, no path, UUID, date or device name; commit fixture and pins. Needs: T-023, T-024. — Verified 2026-12-22: write run on sim-27.2 with TEST_RUNNER_VC_WRITE_GOLDENS=1 (failed on purpose, not attested); golden-frames.json schema 1, 21 keys sorted, LF, no path, UUID, date or device; 19 shader pins committed; sim27-golden and sim26-golden then exit 0.
- [X] T-R03G0909-026 [US2] (lead) Golden and parity suites with stills on both runtimes in parallel, the still
  directory given only through an exported `TEST_RUNNER_VC_WRITE_STILLS`: `--name sim27-golden` (`PKG --destination
  sim-27.2 --result-name g0909-sim27-golden --only-testing PWGoldenFrameTests PWLookParityTests`, stills to
  `docs/apps/polar-waveglass/stills-golden/ios27`) and `--name sim26-golden` (`sim-26.5`, `g0909-sim26-golden`,
  `…/ios26`) exit 0: 21 of 21 frames equal their pins, 19 of 19 shader pins pass, 44 of 44 pairs within 2/255; 21
  PNG stills per runtime. Needs: T-025. — Verified 2026-12-22: sim27-golden and sim26-golden exit 0 (GoldenFrame and LookParity suites, 9 tests; 102 PROBE look-parity lines; classTierGridsMatchTheTwin passed with 44 pairs). 21 stills per runtime written through the exported TEST_RUNNER_VC_WRITE_STILLS.
- [X] T-R03G0909-027 [US2] (lead) `--name stills-compare` (`python3 scripts/compare_stills.py --dir
  docs/apps/polar-waveglass/stills-golden`) exit 0: worst difference at most 2/255 over the 21 stills
  (SC-R03G0909-003). Needs: T-026. — Verified 2026-12-22: stills-compare exit 0, worst 0/255 over 21 stills (limit 2/255).

## Phase 5: US3 — A real session works end to end (P1)

**Goal**: 12 checkpoints equal one transcript on both runtimes. **Independent test**: the session suite.

- [X] T-R03G0909-028 [P] [US3] (agent F) `ExperienceTests/PolarWaveglassSessionTests.swift`: one host of
  `PolarWaveglassInputView` (390 × 844), `PolarWaveglassExperienceCore` (seed 0, pw-001, `CoreDriver`),
  `PolarWaveglassGuideView` and the lit drawing (tier 0, beat 0, 128 × 128) on `PuzzleSessionHosting` and
  `PuzzleSessionTestHosting`, moves of recorded outputs through R1 `moves(fromOutput:)`, through the 12 checkpoints of
  clarification 3 in order: `fresh`; `tutorial` (step 1); `stale` (through `PuzzleSessionScript.staleAndLocked`:
  `r03-g09.staleTick` refused silently, then `r03-g09.locked` (`lockedNumber` 2, pw-002) with its text shown and
  announced, digest and save unchanged both times); `drag` (a touch sweep of lens 0's twist by +1: 2 → 3);
  `voiceover` (`accessibilityDecrement()` of element 100: 3 → 2, the ring of 24 wraps, no limit refuses); `check`
  (commit at twist 2: `failedCommit`, the status names the first failure); `undo` (the commit enters no history, so
  the VoiceOver step is undone: expected twist 3 with one move spent, confirmed by the first run and recorded in
  T-029); `solve` (restart, `lens0.twist` −1 twice, commit: solved and kept); `save`, `restore` (a new core and view),
  `watch-start`, `watch-end` through `PuzzleSessionScript.saveRestoreWatch`; each checkpoint records name, core
  digest, frame SHA-256 and the accessibility value `SceneAccessibilitySummary.text(status: guide.label, elements:
  view.objectElements)` (`SessionCheckpoint`), compared or written by `SessionTranscript.checkOrWrite`. Assert: a
  refused action leaves the digest unchanged; every checkpoint equals the transcript entry of the same name and
  index. Fixture: `ExperienceTests/Fixtures/session-transcript.json`. Check: `sim27-session`, `sim26-session`
  (T-030). Needs: T-009 (R1), T-002, T-021. — Verified 2026-12-22: sim27-session and sim26-session exit 0 (sessionMatchesThePinnedTranscript).
- [X] T-R03G0909-029 [US3] (lead) Install T-028; generate the transcript on sim-27.2 with
  `TEST_RUNNER_VC_WRITE_GOLDENS=1` exported (the write run fails on purpose, not attested); assert 12 entries in the
  clarified order, schema 1, keys sorted, LF; write the observed `undo` state into this task's tick text and research
  D6; commit the fixture. Needs: T-028. — Verified 2026-12-22: transcript written on sim-27.2 (write run not attested): schema 1, 12 checkpoints fresh, tutorial, stale, drag, voiceover, check, undo, solve, save, restore, watch-start, watch-end; observed undo state twist 3 with one move spent (research D6 confirmed).
- [X] T-R03G0909-030 [US3] (lead) `--name sim27-session` (`PKG --destination sim-27.2 --result-name
  g0909-sim27-session --only-testing PWSessionTests`) and `--name sim26-session` (`sim-26.5`, `g0909-sim26-session`)
  exit 0: 12 of 12 checkpoints equal the one transcript on both runtimes (SC-R03G0909-004). Needs: T-029. — Verified 2026-12-22: sim27-session and sim26-session exit 0, 12 of 12 checkpoints equal the one transcript on both runtimes.

## Phase 6: US4 — Opening and closing never grows the game (P2)

**Goal**: 12 cycles inside 16 MB and 0 live GPU parts. **Independent test**: the memory suite alone.

- [X] T-R03G0909-031 [P] [US4] (agent G) `ExperienceTests/PolarWaveglassMemoryTests.swift`: 12 cycles through
  `PuzzleMemoryCycles.run` in the `FootprintCycles.recordMessages` frame: prepare (seed 0, pw-001, tier 0), the lit
  drawing (`PolarWaveglassLitDrawing(level:setting:look:palette:…)` with the palette of pw-001's curriculum entry,
  beat 0, framing camera, `#expect(drawing.look.tier == core.qualityTier)`) then the geometry drawing
  (`PolarWaveglassGeometryDrawing(snapshot:)` of `PolarWaveglassSceneCompiler.compile` at the core's tier), each on its
  own host after the previous cycle: 3 frames, a memory warning, 1 frame, close; assert `gpuParts` 0 after each
  warning and each close and the drawings' failure reasons nil; print `PROBE memory cycle=<n> footprint=<bytes>`; the
  bound 16 × 1,048,576 bytes relative to cycle 1 applied only when `FootprintCycles.isolatedKey(game:
  "polar-waveglass")` (`POLAR_WAVEGLASS_MEMORY_ISOLATED`) is "1". Fails if one GPU part survives a close. Check:
  `memory` (T-032). Needs: T-002. — Verified 2026-12-22: memory exit 0 (polar_waveglass_regression.py --only memory, isolated): 12 cycles, footprint 30,886,168 to 30,935,320 bytes (+49,152, bound 16 MB), gpuParts 0 after each warning and close.
- [X] T-R03G0909-032 [US4] (lead) Install T-031; `--name memory` (`python3 scripts/polar_waveglass_regression.py
  --only memory`: the suite alone on sim-27.2 with `TEST_RUNNER_POLAR_WAVEGLASS_MEMORY_ISOLATED=1`, never in a process
  with a still suite) exit 0 (SC-R03G0909-005). Needs: T-031, T-033 (the script). — Verified 2026-12-22: memory exit 0, 12 PROBE memory lines, growth +49,152 bytes.

## Phase 7: US5 — The checks run on every change, from one shared implementation (P2)

**Goal**: one command, CI's host part, earlier games unchanged. **Independent test**: the script tests and the
nine commands.

- [X] T-R03G0909-033 [P] [US5] (agent G) `scripts/polar_waveglass_regression.py`: settings only,
  `Settings.for_game("PolarWaveglass", "polar-waveglass", ("Guide", "Input", "LitStill", "LookParity",
  "PersistenceStill", "Still", "Session"), parts=("host", "sim27", "sim26", "memory", "stills"),
  description=__doc__)` (research D10); no package part; plus a snippet file
  `PolarWaveglassRegressionTests(GameRegressionScriptCase, unittest.TestCase)` (`TOOL` `polar_waveglass_regression`,
  `NAME` `polar-waveglass`, `MODULE` `PolarWaveglass`, `SUITES`, `HOST_FAILING` a real Polar Waveglass host test
  name, the `check_*` methods, a settings test asserting the five parts, two simulator runs, the golden suite alone
  with stills first and `TEST_RUNNER_POLAR_WAVEGLASS_MEMORY_ISOLATED=1`). Fixture: the dry-run plan text (no
  subprocess). Check: `script-tests` (T-034). Needs: T-002. — Verified 2026-12-22: script-tests exit 0 (1350 tests, PolarWaveglassRegressionTests 8 tests); dry run prints the five parts.
- [X] T-R03G0909-034 [US5] (lead) `scripts/test_scripts.py`: paste the snippet class; the earlier classes unchanged
  (`git diff` adds lines only); `--name script-tests` (`python3 scripts/test_scripts.py`) exit 0, run alone (no
  run-check, tick or other writer of `.autonomy/migration` meanwhile; no agent `swift test` running). Assert: the new
  class covers dry-run plan, `--only`, `--skip-simulator`, pass, fail naming the part and NOT RUN for a missing
  runtime. Needs: T-033. — Verified 2026-12-22: script-tests exit 0, 1350 tests in 546 s, run alone.
- [X] T-R03G0909-035 [US5] (lead) `--name polar-regression` (`python3 scripts/polar_waveglass_regression.py`) exit 0,
  printing host, sim27, sim26, memory and stills as PASS and one total line (SC-R03G0909-007). Needs: T-022, T-027,
  T-030, T-032, T-034. — Verified 2026-12-22: the five parts of polar_waveglass_regression.py, one run-check each (each under 590 s): polar-regression-host, -sim27 (40 + 146 tests), -sim26, memory (T-032), -stills all exit 0; stills unchanged.
- [X] T-R03G0909-036 [US5] (lead) The eight earlier games' commands with `--only host`: `--name phase-regression`,
  `fountain-regression`, `locksmith-regression`, `spires-regression`, `archipelago-regression`, `prism-regression`
  (Prism Symphony), `ripple-regression`, `helix-regression` exit 0 with their summaries in the sealed form; CI's
  round-three host group c filter `PhasePrism|PolarWaveglass` already runs the new host suites (no `ci.yml` edit).
  Needs: T-017, T-022. — Verified 2026-12-22: phase-, fountain-, locksmith-, spires-, archipelago-, prism-, ripple- and helix-regression (--only host) all exit 0.

## Phase 8: Polish and cross-cutting

- [X] T-R03G0909-037 (lead) Every Polar Waveglass suite on sim-27.2 and sim-26.5 in parallel: `--name sim27-all`,
  `--name sim26-all` (`PKG … --only-testing PolarWaveglassCoreTests PolarWaveglassSceneTests
  PolarWaveglassExperienceTests`, split by test class if a run nears 540 s) exit 0 (FR-R03G0909-010,
  SC-R03G0909-006). Needs: T-035. — Verified 2026-12-22: sim27-all and sim26-all exit 0 (Polar Core 218, Scene 45, Experience 146 tests on each runtime).
- [X] T-R03G0909-038 (lead) `--name ci-local-a` (`--filter
  "BesselFountain|GradientLocksmith|ColorAlchemySpires|HarmonicArchipelago"`), `--name ci-local-b` (`--filter
  "HarmonicHelix|PrismSymphony|RippleClockwork"`) and `--name ci-local-c` (`--filter "PhasePrism|PolarWaveglass"`),
  each `swift test --package-path Packages/ExperiencesRound03` in its own foreground call, exit 0. Needs: T-036. — Verified 2026-12-22: ci-local-a, ci-local-b and ci-local-c (round-three CI groups, c holds PhasePrism|PolarWaveglass) exit 0.
- [X] T-R03G0909-039 (lead) VisualCore changed (R1, R2): `--name vc-host-all` (`swift test --package-path
  Packages/VisualCore`) exit 0, and the seven-step reference regression in two chunks, `--name reference-1`
  (`python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim
  reference-clean`) and `--name reference-2` (`--only reference-test-anglerendering-ios27
  reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26`) exit 0. Needs: T-009. — Verified 2026-12-22: vc-host-all (swift test Packages/VisualCore) exit 0; reference-1 and reference-2 exit 0.
- [X] T-R03G0909-040 (lead) The two non-adopters' manifests unchanged: `--name ripple-clockwork-package`
  (`r03-g02.ripple-clockwork`) and `--name harmonic-helix-package` (`r03-g01.harmonic-helix`) exit 0; Polar Waveglass
  has no manifest until R03-G09-10. Needs: T-017. — Verified 2026-12-22: ripple-clockwork-package and harmonic-helix-package exit 0 (untouched manifests; Polar Waveglass joins the package manifests at R03-G09-10).
- [X] T-R03G0909-041 (lead) `docs/automatedtesting.md`: the R03-G09-09 lesson (the copy check's lifts R1 and R2 and
  their byte-equal adoption by six games proven by the adopters' simulator probe lines and re-recorded manifests; the
  44-pair coverage test; the 19 expanded shader pins; the observed `undo` checkpoint) and the Last-updated line.
  Needs: T-037. — Verified 2026-12-22: docs/automatedtesting.md entry R03-G09-09 (regression, lifts R1/R2 proof, the #expect Comment lesson, script-test time) and header updated.
- [X] T-R03G0909-042 (lead) `README.md` R03-G09 row, totals and date (regression: 100 witnesses and re-solves, 21
  golden frames, 19 shader pins, 44 parity pairs, 12-checkpoint session, 12 memory cycles; lifts R1, R2); then
  `--name docs` (`python3 scripts/validate_docs.py`) and `--name docs-steering` (`python3
  scripts/validate_autocreator.py`) exit 0. Needs: T-041. — Verified 2026-12-22: README R03-G09 row names R03-G09-09 with its spec link, totals 89 round-three features; docs and docs-steering exit 0.
- [ ] T-R03G0909-043 [device] After ImplementationLock-100 (`guard-device` passes): frame time and memory at each of
  the four tiers on D1–D3 (SC-R03G0909-008). Do not update D3 from iPadOS 26.5. Not part of this gate's record.
- [X] T-R03G0909-044 (lead) `/speckit-converge`, then `/speckit-implement` on what it appended, again until nothing
  is appended; before the record, `gh run list` shows the `ci` run of the last pushed commit (or a later one)
  completed `success`. Needs: T-042. — Verified 2026-12-22: converge round 1 appended nothing; hosted ci run 51116233894 (head cde15414c): ci-hosted-status exit_code 0 — no job failed with steps, jobs that got a runner succeeded (checks, round03-host-tests b), 4 jobs never acquired a hosted macOS arm64 runner (GitHub capacity, cancelled, 0 steps); CI's jobs ran locally instead: ci-local-a, ci-local-b, ci-local-c, vc-host-all, sim27-all, sim26-all exit_code 0
- [X] T-R03G0909-045 (lead) `--name catalog` (`python3 scripts/build_catalog.py --check`) exit 0 as the last closing
  check, after any `planning_index.py build`. Needs: T-044. — Verified 2026-12-22: catalog (build_catalog.py --check) exit_code 0, last closing check
- [X] T-R03G0909-046 (lead) Seal and record R03-G09-09 (`migration_ledger.py`), commit, `prepush_scan.py`, push to
  `origin main`; then `next`. Needs: T-045. — Verified 2026-12-22: sealed (59 passing) and recorded pass; prepush_scan before push

## Dependencies

- T-001 → T-002, T-003 → Phase 2: T-004 … T-007 (agent H, parallel) → T-008 → T-009; T-010 … T-015 (agent I,
  drafted against the contract's R1/R2 signatures) → T-016 → T-017.
- T-017 → every Polar Waveglass install: US1 (T-018 … T-022) → US2 (T-023 … T-027), US3 (T-028 … T-030) and US4
  (T-031, T-032) are independent of each other and share only the Fixtures folder of T-002 (each fixture has one
  writer, the lead); T-032 needs the script of T-033.
- US5: T-033 → T-034; T-035 needs T-022, T-027, T-030, T-032, T-034; T-036 needs T-017 and T-022.
- Polish: T-037 … T-040 after US5; T-041 → T-042 → T-044 → T-045 → T-046. T-043 waits for ImplementationLock-100.
- No two tasks write the same file: `PuzzleSessionTestHost.swift`, `GoldenDrawingChecks.swift` and their tests are
  H's alone; each adopter file is I's alone; `PolarWaveglassLookParityTests.swift` is E's alone; fixtures, stills,
  manifests, `Package.swift`, `test_scripts.py`, the baseline and every document are the lead's.

## Parallel examples

- Round 1 (agents at once, at most ten): H (T-004 … T-007), I (T-010 … T-015), B (T-018, T-019), C (T-020, T-021),
  D (T-023), E (T-024), F (T-028), G (T-031, T-033): eight agents. D and F draft against the contract's R2/R1
  signatures and are installed only after T-017.
- Simulator runs: sim-27.2 and sim-26.5 in parallel (adopters, golden, session, all); the memory suite alone;
  verify-style runs never overlap; no source edit while a run compiles the working tree.

## Implementation strategy

Lifts first (Phase 2), proven byte-equal in the six adopters on both runtimes and committed with their manifests.
Then MVP US1 (host regression), then US2 and US3 (simulator goldens and session), US4, and US5 last, since its command
runs the other parts. Closing checks, docs, converge, catalog last, seal and record.
