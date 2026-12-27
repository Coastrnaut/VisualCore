# Tasks: R04-F05 — Shader variant compilation and emissive pass (Round 4)

**Input**: [spec.md](spec.md) (answers O1 … O5, amendments A1 … A8), [plan.md](plan.md) (check rows 1 … 48),
[research.md](research.md), [data-model.md](data-model.md), [contracts/shaders.md](contracts/shaders.md),
[quickstart.md](quickstart.md), [checklists/shading.md](checklists/shading.md) (CHK001 … CHK040 hold; its
corrections F1 … F23 are in the documents and bind here; CHK041 … CHK048 on renderer reuse were added at analyze and
are open until the lead evaluates them)

**Date**: 2026-12-27

**Corrected at tasks, 2026-12-27**: the twelve faults found while drafting (K1 … K12) are settled in the plan, the
quickstart and the spec. The list stands at the end of plan.md. **Ruling R-reuse** of the lead (plan.md §Rulings, 6)
adds User Story 6, FR-013 and SC-009: `LitPartDrawing` keeps a replaced renderer for the way back.

**Corrected at analyze, 2026-12-27**: L1 … L9 at the end of plan.md. No task id changed and no task was added; T-027,
T-028, T-036 and T-041 have more text, T-041 has two more rows.

**Format**: `- [ ] T-R04F05-NNN [P?] [USn?] (owner) title`, then Files, Work, Expected, Check, Requirements and Depends
on. `[P]` runs beside the other owners' open tasks, because it writes other files; `[USn]` names the user story of
spec.md; the owner is the lead or one agent A … D. `T-0NN` is short for `T-R04F05-0NN`; FR-0NN and SC-0NN are short for
FR-R04F05-0NN and SC-R04F05-0NN. Ids are three plain digits, also for a task that is added later.

**No device and no owner tasks**, so no `[device]` and no `[owner]` label occurs. Fragment cost of P2, P3 and P5, vertex
cost of `Twist` and half-float glow in saturated hues belong to the device campaign after ImplementationLock-100. No
argv here names a physical destination, and no simulator figure is a device figure.

**State at tasks time** (`ba0c2c24f` in HEAD; read, not measured by a run-check):
- The three lifts of R03-G18-06 are committed and its window is closed (corrected at analyze). R03-G19-06 and
  R03-G24-04 come before this gate. So every count before this gate is written as **the count of
  the first task** (T-001), and expected counts are that count plus a number.
- For orientation only: `@Test` functions 131 in `VisualCoreShaderSourceTests`, 50 in `VisualCoreEffectsGraphTests`, 114
  in `VisualCoreParametersTests`; 45 tests in `VisualCoreEffectsTests`, 2 in `ShaderBundleTests`, 6 in
  `LitProgramTableTests`. The drawing that R-reuse changes has 36: 9 in `LitPartDrawingTests`, 9 in
  `LitPartTranslucentTests`, 7 in `LitDrawingLifecycleTests`, 6 in `LitPartRenderSceneTests`, 5 in `StillProbeTests`.
- Both private scripts were run once more: the model prints 26 checks and both digests of quickstart.md; the audit
  script finds its 24 existing declarations and 13 missing ones.

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R04-F05 --name <name> --timeout 540 -- <argv>`.
  "Row n" is a row of plan.md §Checks; each task writes its argv out, and each row belongs to exactly one task.
  - Argument lists only: no shell wrapper, pipe, redirection or inline script. Relative paths only. The three
    script-test runs take `--timeout 900`.
  - Quotes are for the shell. The `|` in a quoted `--filter` value is alternation inside one argument.
  - A rerun takes the next free `-rN`, for a simulator test row also in `--result-name`. A failed record stays.
- **Exit 0 is not enough.** A filter or an `--only-testing` name that matches nothing also exits 0. The tick of every
  test row quotes each line `Test run with <n> tests` (Swift Testing) and `Executed <n> tests` (XCTest); together they
  give the number named here. A smaller number fails the row; a test added or dropped later changes the number here
  first. New host files hold one `@Suite struct` named as the file; new simulator files one suite or test class of that
  name, so that every filter finds them.
- **Ticks:** a box is ticked only after `exit=0` was read in the run-check record, never chained after an unread run.
  The tick names the date, the checks and every count as the log prints it. An agent's report is never evidence.
  `scripts/tick_task.py` commits the whole tree, so ticks go into the commit of their step by hand.
- **`<base>`** is HEAD at T-001, written out as a hash in every argv. It proves a clean tree and nothing about the time
  before it. `<w1>` and `<w2>` are the two package commits of this gate, `<w1-parent>` and `<w2-parent>` their parents,
  as hashes too.
- **`<export>` and `<clone>`** are written as relative paths; the real path stands only in the attested argv and holds
  no UUID-shaped part. `<export>` is this gate's own `git archive HEAD` folder (`vc-export-f05`) outside the Documents
  folder, with the built ANGLE frameworks cloned into it. `<clone>` is an APFS clone of the working tree (`cp -c -R`),
  because an export leaves the submodule empty. Another gate's folder is never removed.
- **The still switch** `TEST_RUNNER_VC_WRITE_STILLS` lives in the shell of rows 15 and 44 alone and never in an argv.
  Row 13 runs a suite that writes stills too, so it is unset there.
- **`<scratch>`** is a folder outside the repository for drafts and briefs.
- **Paths:** `VC/` is `Packages/VisualCore/`, `VR/` is `Packages/VisualCoreRendering/`. Argvs are written in full.
- **Order:** tests are drafted before the code they prove, from the contract and the data model, never from the code.
  Agents do not build, so no failing (red) run is recorded; the order is the hand-over order of the files. A Swift
  target compiles only as a whole, so the host drafts of US2 … US5 are installed together (T-033) and the rendering
  drafts together (T-036). Each story's tests are named in its phase and read there.
- **No assertion on wall-clock time.** Seconds are read from the logs. The new host tests take at most 30 s together.

### Ownership (one writer per file)

| Owner | Files | Tasks |
|---|---|---|
| Lead | `VC/Sources/VisualCoreEffectsGraph/PassSchemas.swift`; `VC/Tests/VisualCoreEffectsGraphTests/EmissiveSchemaTests.swift`; `VR/Sources/VisualCoreEffects/EffectPasses.swift`, `EffectRenderer.swift`; `VR/Tests/VisualCoreRenderingTests/ShaderBundleTests.swift`; `VR/Package.swift`; `docs/api/visualcore-public-api.txt`; `VC/README.md`, `VR/README.md`; `docs/architecture/shading-audit-round4.md`, `docs/architecture/shading-audit-round4/ios27/`; `docs/architecture/shaders.md`; `docs/automatedtesting.md`; `docs/catalog/shared-feature-map.json`; `Auto-Creator.md` (rendered); `README.md`; this spec directory; the two private scripts | T-001 … T-003, T-009, T-023, T-026, T-033 … T-051 |
| Agent A | `VC/Sources/VisualCoreShaderSource/ShadingVector.swift`, `DispersionShading.swift`, `ContourShading.swift`; `VR/Sources/VisualCoreRendering/GLSL/vc/disperse.glsl`, `contour.glsl`; `VC/Tests/VisualCoreShaderSourceTests/DispersionShadingTests.swift`, `ContourShadingTests.swift` | T-004, T-015 … T-020 |
| Agent B | `VC/Sources/VisualCoreShaderSource/VertexMotion.swift`; `VR/Sources/VisualCoreRendering/GLSL/vc/motion.glsl`; `VC/Tests/VisualCoreShaderSourceTests/VertexMotionTests.swift`, `ShaderTwinDigestTests.swift` | T-012 … T-014, T-029 |
| Agent C | `VC/Sources/VisualCoreShaderSource/LitShading+Peak.swift`; `VR/Sources/VisualCoreRendering/GLSL/vc/peak.glsl`; `VC/Sources/VisualCoreEffectsGraph/GlowSetting+Key.swift`, `EmissiveReference+Peak.swift`; `VC/Sources/VisualCoreParameters/TravellingWave+Breath.swift`; `VR/Sources/VisualCoreEffects/EffectShaders+EmissivePeak.swift`; `VC/Tests/VisualCoreShaderSourceTests/LitPeakTests.swift`; `VC/Tests/VisualCoreEffectsGraphTests/GlowKeyTests.swift`; `VC/Tests/VisualCoreParametersTests/TravellingWaveBreathTests.swift`; `VR/Tests/VisualCoreEffectsTests/EmissivePeakTests.swift`, `Round4GlowStillsTests.swift`, `EmissivePassTests.swift` (`EmissiveRun` only) | T-007, T-008, T-021, T-022, T-024, T-025, T-032 |
| Agent D | `VR/Sources/VisualCoreRendering/LitProgramTable+Stages.swift`, `LitPieceScene.swift`; `VR/Tests/VisualCoreRenderingTests/LitProgramStageTests.swift`, `LitPieceSceneTests.swift`, `Round4ShaderParityTests.swift`, `Round4ShaderStillsTests.swift`; `VR/Sources/VisualCoreRendering/LitPartDrawing.swift` and `VR/Tests/VisualCoreRenderingTests/LitPartReuseTests.swift` (R-reuse) | T-005, T-006, T-010, T-011, T-027, T-028, T-030, T-031 |

- Agents draft in `<scratch>`, hand each file over separately, and never build, run tests, tick, commit or push. After
  the install the file is the lead's.
- `scripts/`, `.github/workflows/ci.yml`, `VC/Package.swift`, `project.yml`, all experience packages, every existing
  file under `vc` and the five older suites of `LitPartDrawing` stay as they are.
- **Other gates write some lead files too:** the API baseline, both package READMEs, `README.md` and
  `docs/automatedtesting.md` are read again before each edit, and only this gate's hunks are staged. `README.md` is
  staged only as a blob of HEAD's text plus this gate's hunk, never with `git add` or `git commit -a`.
- **Rules for every file:** Swift 6 strict concurrency; `///` on every declaration with range, cost and determinism;
  the order of operations of the contract, letter for letter ("an equal formula in another order is a defect"); plain
  `catch` around typed throws; explicit types and plain loops in tests; no clock, random source, absolute path, e-mail-
  or UUID-shaped literal; GL code of tests in `#if os(iOS)`. GLSL: guard, `highp` on every declaration, "no uniform,
  texture, loop or include", no `pow`.

### One VisualCore change at a time

- Only one VisualCore change is open among all gates: from the first edit under `Packages/VisualCore`,
  `Packages/VisualCoreRendering` or `docs/api` in the working tree until it is committed and its reference rows are
  green. The order is R03-G18-06, R03-G19-06, R03-G24-04, then **this gate**. R03-G16-09 takes its small one whenever no
  other is open.
- This gate has exactly one, T-033 … T-043, in two commits: `<w1>` (T-035, `Packages/VisualCore`) and `<w2>` (T-036,
  `Packages/VisualCoreRendering`). The table of rows that wait stands in plan.md §Order of work.
- **Free before that:** T-002, T-003 and every draft (T-004 … T-032), all in `<scratch>`.
- Before each install `pgrep -fl 'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing and
  `git status --short -- Packages docs/api ':!Packages/Experiences*'` prints nothing or this gate's own files only.
  Nothing is edited while a run compiles it; for row 8 that holds for `Packages/ExperiencesRound03` of every gate.
- **Commits:** by the lead, explicit paths, no trailers. The push follows a `python3 scripts/prepush_scan.py` whose
  result was read. `<w1>` and `<w2>` are pushed together in T-043, after the iOS build (row 11) and the reference rows.
  No gate pushes from `<w2>` until row 11 has passed, because a push takes every earlier commit along.
- After T-043 no file under `Packages/` is edited. A later need opens a new change: plan first, then baseline, both
  READMEs, simulator rows and all seven reference steps again.

### Pins and fixtures (deterministic)

- **Nothing is random**, so no seed is needed. All fixtures are literals in the test files; there is no fixture file.
- **Twin digest** `d6627d0e4263027aefb35f83f486a5e15b4521193b184b7c109a2eb35b07982b` over 264 values: from the
  independent model (row 2), not from the code. A different value means that the code is wrong; it is never recorded
  anew without a change of contract, twin and shader together.
- **Motions** M0 … M3 and T0 … T3, points, angles, contours, colours and caps: data-model.md §Twin digest layout.
- **Grids** (64 × 64, tolerance 2/255) and **stills** (128 × 128): data-model.md §Parity grids and §Stills.
- **End-to-end scenario:** stage table → program cache → lit part drawing → `RenderHost.renderOffscreen` → numeric check
  → PNG, on the iOS 27.2 simulator (six stills), and glow setting → graph → validator → emissive pass → picture.
- **Recorded looks:** no stored digest, still, source pin or manifest of a recorded game changes. If one moves, the
  change is wrong, not the pin. The same holds for the build counts that recorded games and the older suites assert.

### Lessons carried (applied up front)

- **Cold iOS 26 simulator:** `reference-2-x` failed once in R04-F04 and once in R03-G17-06, in the submodule's own
  `testPrewarmWaitsForTheDelayAndANewerRequestWins`, which has a wall-clock budget. The repeat on the same sources
  passed. Only this one failure may be repeated without a change; every other is examined first.
- No host row compiles VisualCoreRendering, but CI's app build does, in Debug and Release. So row 11 comes before the
  push, and `LitPieceScene` stands inside `#if DEBUG || VISUALCORE_AUTOMATION`.
- `ProjectedCoverage.ratios` divides stray by the empty cells. The stills of this gate divide by the lit cells and
  prove with a control that a wrong pose fails.
- `compare_stills.py` skips a missing `SHA256SUMS` silently: the line that names the checked sums is required.
- The slow-expression scan reports only what it compiles again: its folder is removed first.
- `xcodebuild_package.py` keeps one build folder per destination: iOS 26.5 needs its own build row.

## Phase 1: Setup (lead)

- [X] T-R04F05-001 (lead) Base, counts and the three starting rows. **Waits until R03-G24-04 has closed its change.**
  - Files: none.
  - Work: write HEAD down as `<base>`. Read `git log --oneline 37037af35..<base>` over `Packages/VisualCore`,
    `Packages/VisualCoreRendering` and `docs/api`, and repeat the greps of plan.md §Copy check: a piece that VisualCore
    has gained meanwhile is dropped by spec §Conditions for rejection. `git grep "func breath" --
    Packages/VisualCore/Sources` decides P6 (plan §Two writers 5); on a hit T-007 and T-008 are ticked as dropped, and
    3 tests and 1 API line leave the counts below. Count the `@Test` functions of the three host bundles and the tests
    of `VisualCoreEffectsTests`, and write all counts into the tick.
  - Expected: `baseline-shader` passes with the count of the bundle; `audit-before` ends with "PASS 37 needs, 37
    declarations" and 13 names marked MISSING; `api-before` prints N and 0 undocumented.
  - Check: `baseline-shader` (row 1): `timeout 540 swift test --package-path Packages/VisualCore --filter
    VisualCoreShaderSourceTests`.
  - Check: `audit-before` (row 3): `python3 -I -B .autonomy/private/lead-scripts/r04f05/audit_round4_shading.py .
    --before-build`.
  - Check: `api-before` (row 36): `python3 scripts/check_public_api.py`.
  - Requirements: FR-001, FR-009, FR-011.
  - Depends on: **T-R03G1806-011, T-R03G1906-013 and T-R03G2404-011 (reference rows green, changes closed)**. — Verified 2026-12-27: `<base>` 49af9c053. `baseline-shader` exit 0, 131 tests in 7 suites; `audit-before` PASS 37 needs, 37 declarations, 13 names MISSING; `api-before` 6,699 public, 0 undocumented. No public `breath`, so P6 stays. `@Test` before: ShaderSource 131, EffectsGraph 50, Parameters 128; VisualCoreEffectsTests 42 XCTest and 3 Swift Testing. Since 37037af35: the lifts of R03-G16-09, -G17-06, -G18-06, -G19-06, -G24-04, none of them a piece of this gate.
- [X] T-R04F05-002 (lead) Run the independent model.
  - Files: none.
  - Expected: "PASS 26 checks"; twin digest `d6627d0e4263027aefb35f83f486a5e15b4521193b184b7c109a2eb35b07982b` over 264
    values; fixture digest `228487274c8a28a18eb4a355fe0bda64744b3e1bdd5bf6dd0b7a25df28f91623` over 311 values. They are
    predictions, never evidence of the Swift code. The tick quotes the three lines.
  - Check: `model` (row 2): `python3 -I -B .autonomy/private/lead-scripts/r04f05/r04f05_model.py`.
  - Requirements: SC-002 … SC-005 (model part).
  - Depends on: nothing. — Verified 2026-12-27: `model` exit 0: PASS 26 checks; twin digest d6627d0e… over 264 values; fixture digest 22848727… over 311 values.
- [X] T-R04F05-003 (lead) Four briefs.
  - Files: none in the repository.
  - Work: each brief names its files, its contract section, the data-model tables, the research decisions and the tests
    of its tasks. The signatures are those of the contract; a change goes into the contract first.
  - Expected: A … D may draft at once.
  - Check: none.
  - Requirements: FR-002 … FR-010.
  - Depends on: nothing. — Verified 2026-12-27: one shared brief and four orders, A to D, drafting.

## Phase 2: Foundational (used by several stories; drafts)

- [X] T-R04F05-004 [P] (agent A) The internal vector helper.
  - Files: `Packages/VisualCore/Sources/VisualCoreShaderSource/ShadingVector.swift` (new).
  - Work: `dot`, `cross`, `unit` and `turned` as contract §0. "Products and sums run left to right as written. A dot
    product is x, then y, then z." No fused multiply-add and no `SIMD.sum()`. `unit` gives nil "when the squared
    length is not finite or below 1e-20". Internal: no line in the API baseline. `LitShading` keeps its private copy.
  - Expected: no test of its own; the refusals and unit lengths of T-012 and T-015 and the digest of T-029 prove it.
  - Check: none here; proven in T-033.
  - Requirements: FR-004, FR-006.
  - Depends on: T-003. — Verified 2026-12-27: installed as in the contract; used by the twins, `host-shader` 161 tests.
- [X] T-R04F05-005 [P] (agent D) Tests of the shared piece scene, written first.
  - Files: `Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/LitPieceSceneTests.swift` (new).
  - Work: 2 tests: `piecesAreDrawnAndReleased` (two pieces of two classes with `whiteFragment`: lit pixels, `gpuParts`
    2, then 0 after teardown, 0 leaked objects) and `failedBuildIsThrownAndLeavesNoPart` (a class with a broken
    fragment: `render` throws, `gpuParts` 0).
  - Expected: they pass in T-037.
  - Check: none here.
  - Requirements: FR-012.
  - Depends on: T-003. — Verified 2026-12-27: 2 tests in `parity-27-x`, exit 0.
- [X] T-R04F05-006 (agent D) `LitPieceScene`.
  - Files: `Packages/VisualCoreRendering/Sources/VisualCoreRendering/LitPieceScene.swift` (new).
  - Work: as contract §"Lift for the tests", the whole file inside `#if DEBUG || VISUALCORE_AUTOMATION`, over one
    `LitPartDrawing<Int>`. "main actor; owns its GPU parts between setup and teardown". "A failed build or draw releases
    everything and is thrown on." The five games that hold a copy are read, not edited.
  - Expected: T-005 passes in T-037; 5 new API lines.
  - Check: none here.
  - Requirements: FR-012.
  - Depends on: T-005. — Verified 2026-12-27: its 2 tests pass in `parity-27-x`, exit 0. 5 API lines.
- [X] T-R04F05-007 [P] (agent C) Tests of `breath`, written first.
  - Files: `Packages/VisualCore/Tests/VisualCoreParametersTests/TravellingWaveBreathTests.swift` (new).
  - Work: 3 tests: `equalsGainBitForBit` (fixed rhythms, beats and periods against `gain` with core 1, wave 0, length 1,
    position 0), `wrapsAfterOnePeriod`, `degenerateInputGivesOne` (a period below 1, a rhythm that is not finite).
  - Expected: they pass in T-033.
  - Check: none here.
  - Requirements: FR-009.
  - Depends on: T-003. — Verified 2026-12-27: 3 tests, `host-parameters` 131.
- [X] T-R04F05-008 (agent C) `TravellingWave.breath` (P6).
  - Files: `Packages/VisualCore/Sources/VisualCoreParameters/TravellingWave+Breath.swift` (new).
  - Work: one call of `gain`, as contract §P6. "Range: 1 ± |rhythm|; 1 for a period below 1 or a rhythm that is not
    finite." Dropped when T-001 found a public `breath`.
  - Expected: T-007 passes in T-033; 1 new API line.
  - Check: none here.
  - Requirements: FR-009.
  - Depends on: T-007. — Verified 2026-12-27: `host-parameters` 131 tests; 1 API line.
- [X] T-R04F05-009 [P] (lead) The include list and the test target.
  - Files: `Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/ShaderBundleTests.swift` (four names:
    `vc/disperse.glsl`, `vc/contour.glsl`, `vc/motion.glsl`, `vc/peak.glsl`),
    `Packages/VisualCoreRendering/Package.swift` (test target `VisualCoreEffectsTests`: of the products
    VisualCoreScenes, VisualCoreMath, VisualCoreParameters and VisualCoreTestSupport those that T-024 and T-032
    import).
  - Work: drafted in `<scratch>`, installed in T-036. The list is what `testLibraryIsBundled` compares with the folder
    and what `testEveryIncludeCompilesAloneAndTogether` compiles, alone and all together, each twice.
  - Expected: both tests pass in T-037; no product target changes.
  - Check: none here.
  - Requirements: FR-010.
  - Depends on: T-003. — Verified 2026-12-27: both bundle tests pass in `parity-27-x`, exit 0.

## Phase 3: US1 — Each program class brings its own stages and switches (P1, agent D)

**Goal:** one checked call builds the table for all program classes of a lit game (P1).

**Independent test:** `LitProgramStageTests` alone: a table of three classes with two vertex stages compiles on the
simulator, its texts equal today's merge loop for moving stages, and a duplicate class and an unknown include are
refused.

- [X] T-R04F05-010 [P] [US1] (agent D) Tests of the stage table, written first.
  - Files: `Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/LitProgramStageTests.swift` (new).
  - Work: 8 tests:
    - `threeClassesCompileAndLink`: two vertex stages, defines on one class; 3 of 3 programs; no stage gives an empty
      table;
    - `textsEqualTheMergeLoop`: without defines, 3 of 3 pairs equal `LitProgramSource.expandIncludes` of both texts,
      byte for byte;
    - `stillClassSharesTheCache`: a still class built with `table(programs:…)` and with `table(stages:)` gives one
      compile and one cache hit;
    - `definesReachBothStages`: a switch of a `VariantCombination` changes the vertex and the fragment text;
    - `duplicateClassIsRefused`: `.duplicateClass`, also for a backdrop with the number of a class;
    - `moreThan64ClassesAreRefused`: `.tooManyClasses(65)`, before a duplicate among them is named;
    - `unknownIncludeNamesItsPlace`: in the vertex and in the fragment stage; the error holds class, stage, file and
      line;
    - `limitEqualsTheCacheSize`: `LitProgramSource.classLimit` equals `ResourceRegistry.maxCachedPrograms`.
  - Expected: they pass in T-037.
  - Check: none here.
  - Requirements: FR-002, FR-003; SC-001.
  - Depends on: T-003. — Verified 2026-12-27: 8 tests in `parity-27-x`, exit 0.
- [X] T-R04F05-011 [US1] (agent D) `LitProgramStage`, `LitProgramTableError` and `table(stages:backdrop:)`.
  - Files: `Packages/VisualCoreRendering/Sources/VisualCoreRendering/LitProgramTable+Stages.swift` (new).
  - Work: as contract §P1. "Order of checks: the count, the first repeated class (stages in order, then the backdrop),
    then the expansion in the same order, vertex before fragment." No partial table. No second variant type, cache,
    warm-up or preprocessor. `table(programs:…)` and `lookup` keep their text. A plain `catch` in `text(of:_:)`.
  - Expected: T-010 passes in T-037; 6 new API lines (11 declared, 5 with the text of existing lines of the module).
  - Check: none here.
  - Requirements: FR-002, FR-003.
  - Depends on: T-010. — Verified 2026-12-27: `LitProgramStageTests` 8 of 8 in `parity-27-x`, exit 0. 6 API lines.

## Phase 4: US2 — A deformation runs forwards and backwards alike (P1, agent B)

**Goal:** a move and a twist for the vertex stage, each with an exact inverse for positions on the CPU (P4).

**Independent test:** `VertexMotionTests` alone: original after position returns every start point within 1e-12 for
points in ±4 and the named motions; the drawn positions follow in the parity grids.

- [X] T-R04F05-012 [P] [US2] (agent B) Tests of the vertex motion, written first.
  - Files: `Packages/VisualCore/Tests/VisualCoreShaderSourceTests/VertexMotionTests.swift` (new).
  - Work: 10 tests over M0 … M3 and T0 … T3 of the data model:
    - `moveAtRestIsBitEqual`, `twistAtRestIsBitEqual`: position, original and normal, also for −0;
    - `moveReturns`, `twistReturns`: 125 points in ±4, within 1e-12;
    - `moveNormalsMatchDifferences`, `twistNormalsMatchDifferences`: central differences, within 1e-6;
    - `twistKeepsTheHeight`: the height along the axis, within 1e-12;
    - `mirroredFramesAreBitEqual`: a step from tick t to t + 1 and its undo through `TickBlend`;
    - `axisIsStoredUnit`: an axis off by just under 1e-9 is stored with length 1, one just over is refused;
    - `refusalsInOrder`: each bound of the schema just outside, and with two bad values the first in order.
  - Expected: they pass in T-033.
  - Check: none here.
  - Requirements: FR-006; SC-004.
  - Depends on: T-003. — Verified 2026-12-27: 10 tests in `host-shader`; the agent saw 14 deliberate faults fail (its report, no evidence).
- [X] T-R04F05-013 [US2] (agent B) `VertexMotion.Move` and `VertexMotion.Twist`.
  - Files: `Packages/VisualCore/Sources/VisualCoreShaderSource/VertexMotion.swift` (new).
  - Work: as contract §P4; it uses `ShadingVector`. Constraints, verbatim from data-model.md §New types: Move "unit
    axis; centre and shift within ±1e6; growth 1e-3 … 1e3"; Twist "unit axis; centre within ±1e6; rate within ±1e3". The
    angle lies within ±1e6. Checks run "in the order centre, axis, angle, growth, shift" and "centre, axis, rate". The
    inverse exists for positions only, and the text says so.
  - Expected: T-012 passes in T-033; 17 new API lines.
  - Check: none here.
  - Requirements: FR-006.
  - Depends on: T-004, T-012. — Verified 2026-12-27: `host-shader` 161 tests; 17 API lines.
- [X] T-R04F05-014 [US2] (agent B) `vc/motion.glsl`.
  - Files: `Packages/VisualCoreRendering/Sources/VisualCoreRendering/GLSL/vc/motion.glsl` (new).
  - Work: the five functions of contract §P4, with the same rest conditions as the twins; `turn` comes from the CPU.
  - Expected: it compiles alone and with all others in T-037; four grids of T-030 stay within 2/255.
  - Check: none here.
  - Requirements: FR-006, FR-010; SC-006.
  - Depends on: T-013. — Verified 2026-12-27: `move-position` 0, `move-normal` 1, `twist-position` 0, `twist-normal` 1 of 255 at worst in `parity-27-x`, exit 0.

## Phase 5: US3 — A crystal splits white light at its facets (P1, agent A)

**Goal:** three slightly different directions for red, green and blue at one facet, never a zero direction (P2).

**Independent test:** `DispersionShadingTests` alone: 35.264°, 34.733° and 34.219° at 60°; from inside at 41° only blue
is totally reflected.

- [X] T-R04F05-015 [P] [US3] (agent A) Tests of the dispersed rays, written first.
  - Files: `Packages/VisualCore/Tests/VisualCoreShaderSourceTests/DispersionShadingTests.swift` (new).
  - Work: 8 tests: `threeAnglesAtSixtyDegrees` (within 0.001°), `blueAloneIsReflectedAtFortyOne`,
    `equalRatiosGiveEqualRays` (bit-equal), `mirrorAboveTheCriticalAngle` (each channel just above its own angle:
    41.81°, 41.14°, 40.49°), `normalIsTurnedAgainstTheRay` (n and −n give equal rays),
    `rayAlongTheNormalPassesStraight`, `directionsAreUnitVectors` (a grid of angles and ratios, within 1e-12; also
    vector lengths 1e-10 and 1e150), `refusalsInOrder` (zero, not finite and too long for both vectors; ratios just
    outside 0.5 … 2 per channel).
  - Expected: they pass in T-033.
  - Check: none here.
  - Requirements: FR-004; SC-002.
  - Depends on: T-003. — Verified 2026-12-27: 8 tests in `host-shader`.
- [X] T-R04F05-016 [US3] (agent A) `DispersionShading.rays`.
  - Files: `Packages/VisualCore/Sources/VisualCoreShaderSource/DispersionShading.swift` (new).
  - Work: as contract §P2. Invariant, verbatim: "unit within 1e-12, never zero (vector lengths 1e-10 … 1e150)". "Order
    of checks: incident, normal, ratios red to blue." The text says that "a rule of play takes its refraction from
    `LatticeRefraction` only".
  - Expected: T-015 passes in T-033; 7 new API lines.
  - Check: none here.
  - Requirements: FR-004.
  - Depends on: T-004, T-015. — Verified 2026-12-27: `host-shader` 161 tests; exact grazing is now stated in the contract.
- [X] T-R04F05-017 [US3] (agent A) `vc/disperse.glsl`.
  - Files: `Packages/VisualCoreRendering/Sources/VisualCoreRendering/GLSL/vc/disperse.glsl` (new).
  - Work: `vc_dispersedRay` and `vc_dispersedRays` as the contract. "Zero input: a zero normal passes the ray on; a zero
    ray leaves along the normal; both zero give (0, 0, 1)." Not GLSL's own `refract`.
  - Expected: it compiles in T-037; the grid `dispersion` of T-030 stays within 2/255.
  - Check: none here.
  - Requirements: FR-004, FR-010; SC-006.
  - Depends on: T-016. — Verified 2026-12-27: `dispersion` 0 of 255 at worst in `parity-27-x`, exit 0.

## Phase 6: US4 — Even lines that never flicker into noise (P2, agent A)

**Goal:** a repeated line with spacing and width that fades to one even tone when it gets thinner than a pixel (P3).

**Independent test:** `ContourShadingTests` alone: 1, 0.5, 0 and 0.7 for the four values of the story.

- [X] T-R04F05-018 [P] [US4] (agent A) Tests of the contour, written first.
  - Files: `Packages/VisualCore/Tests/VisualCoreShaderSourceTests/ContourShadingTests.swift` (new).
  - Work: 7 tests: `fourValues` (within 1e-9), `meanOverOneSpacing` (0.25 at footprint 0.05 and 0.40 at 0.2; 4,000
    samples, within 1e-6), `oneToneFromHalfASpacing` (0.7 at footprints 0.5, 0.8, 1, 3 and 50, within 1e-9; amendment
    A1), `negativeValuesRepeat` (and the symmetry about a line), `valuesStayInRange` (0 … 1),
    `halfWidthZeroIsAPixelLine`, `refusalsInOrder`.
  - Expected: they pass in T-033.
  - Check: none here.
  - Requirements: FR-005; SC-003.
  - Depends on: T-003. — Verified 2026-12-27: 7 tests in `host-shader`.
- [X] T-R04F05-019 [US4] (agent A) `ContourShading.value`.
  - Files: `Packages/VisualCore/Sources/VisualCoreShaderSource/ContourShading.swift` (new).
  - Work: as contract §P3, with the edge `min(max(footprint, spacing * 1e-4), spacing * 0.5)`. "Order of checks: value,
    spacing, half width, footprint." Ranges, verbatim from spec §Input schema: "within ±1e12; 1e-6 … 1e6; 0 … spacing ÷
    4; finite and ≥ 0 (GPU: value within 512 spacings, footprint ≥ 0.02 spacings)".
  - Expected: T-018 passes in T-033; 3 new API lines.
  - Check: none here.
  - Requirements: FR-005.
  - Depends on: T-018. — Verified 2026-12-27: `host-shader` 161 tests.
- [X] T-R04F05-020 [US4] (agent A) `vc/contour.glsl`.
  - Files: `Packages/VisualCoreRendering/Sources/VisualCoreRendering/GLSL/vc/contour.glsl` (new).
  - Work: `vc_contour` as the contract; the footprint is an argument, "screen derivatives MUST NOT be used".
  - Expected: it compiles in T-037; the grid `contour` of T-030 stays within 2/255.
  - Check: none here.
  - Requirements: FR-005, FR-010; SC-006.
  - Depends on: T-019. — Verified 2026-12-27: `contour` 1 of 255 at worst in `parity-27-x`, exit 0.

## Phase 7: US5 — Every hue can glow (P2, agent C and lead)

**Goal:** a glow threshold measured by the largest channel, as one parameter with default 0, and the cap that belongs to
it (P5).

**Independent test:** `GlowKeyTests` alone: at threshold 0.55 and knee 0.2 the peak key gives 0.45 for all seven
colours, the luminance key 0 for red, blue and magenta.

- [X] T-R04F05-021 [P] [US5] (agent C) Host tests of the key and the cap, written first.
  - Files: `Packages/VisualCore/Tests/VisualCoreEffectsGraphTests/GlowKeyTests.swift`,
    `Packages/VisualCore/Tests/VisualCoreShaderSourceTests/LitPeakTests.swift` (both new).
  - Work: `GlowKeyTests`, 6 tests: `sevenColoursGlowAlike` (0.45 within 1e-4), `luminanceKeyKeepsItsZeros` (and equals
    today's prefilter bit for bit), `luminanceGraphIsTheOldGraph` (equal, and its encoded bytes equal a literal),
    `peakAddsOneEntry` (8 parameters instead of 7, nothing else), `reduceFlashingActsAsBefore` (halved intensity,
    limiter), `schemaRefusesKeysOutside` (−0.1 and 1.1; a graph without the key validates to 0). `LitPeakTests`, 4
    tests: `peakStaysAtOrBelowTheCap`, `hueRatiosAreKept`, `coloursUnderTheCapAreUnchanged`, `badCapsGiveBlack`
    (negative, NaN, infinite).
  - Expected: they pass in T-033.
  - Check: none here.
  - Requirements: FR-007, FR-008, FR-011; SC-005.
  - Depends on: T-003. — Verified 2026-12-27: 6 tests in `host-effects`, 4 in `host-shader`.
- [X] T-R04F05-022 [US5] (agent C) `GlowKey`, the graph overload, the prefilter twin and `capPeak`.
  - Files: `Packages/VisualCore/Sources/VisualCoreEffectsGraph/GlowSetting+Key.swift`,
    `Packages/VisualCore/Sources/VisualCoreEffectsGraph/EmissiveReference+Peak.swift`,
    `Packages/VisualCore/Sources/VisualCoreShaderSource/LitShading+Peak.swift` (all new).
  - Work: as contract §P5; `GlowKey` "only two values exist". `.luminance` returns the existing graph unchanged and
    calls the existing prefilter. The text of the overload names both duties of a caller with `.peak`: the setting is
    made with the peak cap as `softStartAbove`, and the look adds the key to its own encoding, because "`GlowSetting`
    gains no field, so `encodingFields` and every look encoding stay". Cap: "cap 0 … 1e6; a negative or non-finite cap
    counts as 0".
  - Expected: T-021 passes in T-033; 4 + 1 new API lines.
  - Check: none here.
  - Requirements: FR-007, FR-008.
  - Depends on: T-021. — Verified 2026-12-27: `host-effects` 56, `host-shader` 161 tests; 5 API lines.
- [X] T-R04F05-023 [P] [US5] (lead) The schema line and its test.
  - Files: `Packages/VisualCore/Tests/VisualCoreEffectsGraphTests/EmissiveSchemaTests.swift` (the table at :17–21 gains
    `"key": ParameterSpec([0], 0...1)`), `Packages/VisualCore/Sources/VisualCoreEffectsGraph/PassSchemas.swift`
    ("emissive" gains the same entry).
  - Work: the test first. Verbatim from data-model.md §Values that change shape: "7 parameters" becomes "8, `key`
    default 0, range 0 … 1"; "`EffectPassDescription.params` of a graph without `key`" keeps "the same 7". The format
    version stays 1. Drafted in `<scratch>`, installed in T-033.
  - Expected: `emissiveSchemaDeclaresDefaultsAndRanges` passes in T-033 and no other existing test is edited.
  - Check: none here.
  - Requirements: FR-007, FR-011.
  - Depends on: T-003. — Verified 2026-12-27: `host-effects` 56 tests with the changed schema test.
- [X] T-R04F05-024 [P] [US5] (agent C) Simulator tests of the peak pass, written first.
  - Files: `Packages/VisualCoreRendering/Tests/VisualCoreEffectsTests/EmissivePeakTests.swift` (new),
    `Packages/VisualCoreRendering/Tests/VisualCoreEffectsTests/EmissivePassTests.swift` (`EmissiveRun` only).
  - Work: `EmissiveRun` gains `var key: GlowKey = .luminance`; its `params` hold `key` only for peak, its reference
    measures by the key. `EmissivePeakTests`, 6 tests: `peakTextDiffersInOneLine`, `noKeyEqualsKeyZero` (frames byte
    for byte), `peakProgramIsBuiltOnFirstUse` (compile counts 3, 4, 4), `peakPictureMatchesTheTwin` (grid `glow-peak`,
    within 2/255, with its `PROBE round4-parity` line), `brokenPeakTextPassesTheInputThrough` (through the internal
    switch, also on the next frame), `peakProgramReturnsAfterAContextRebuild`.
  - Expected: they pass in T-037.
  - Check: none here.
  - Requirements: FR-007, FR-010; SC-005, SC-006.
  - Depends on: T-003. — Verified 2026-12-27: 6 tests in `parity-27-x`, exit 0. `glow-peak` 0.55 of 255 at worst.
- [X] T-R04F05-025 [US5] (agent C) `vc/peak.glsl` and the peak prefilter text.
  - Files: `Packages/VisualCoreRendering/Sources/VisualCoreRendering/GLSL/vc/peak.glsl`,
    `Packages/VisualCoreRendering/Sources/VisualCoreEffects/EffectShaders+EmissivePeak.swift` (both new).
  - Work: `vc_capPeak` as the contract. `EffectShaders.emissivePrefilterPeak` is internal and made from the existing
    text by replacing `float l = dot(s, vec3(0.2126, 0.7152, 0.0722));` with `float l = max(s.r, max(s.g, s.b));`; it
    joins none of the shader lists that existing tests count.
  - Expected: `peakTextDiffersInOneLine` and the grid `peak-cap` pass in T-037.
  - Check: none here.
  - Requirements: FR-007, FR-008, FR-010.
  - Depends on: T-022, T-024. — Verified 2026-12-27: `peakTextDiffersInOneLine` passes, `peak-cap` 1 of 255 at worst in `parity-27-x`, exit 0.
- [X] T-R04F05-026 [US5] (lead) The pass picks its prefilter; the internal test switch.
  - Files: `Packages/VisualCoreRendering/Sources/VisualCoreEffects/EffectPasses.swift` (`EmissivePass`),
    `Packages/VisualCoreRendering/Sources/VisualCoreEffects/EffectRenderer.swift`.
  - Work: `(io.params["key"]?.first ?? 0).rounded() >= 1` selects the peak program, "built on its first use, **before**
    a target is acquired", and kept in a private optional. `init` still builds three programs. "A failed build leaves
    nil and throws; `EffectRenderer` then passes the input through and does not try again before the renderer is
    invalidated." `EffectRenderer.emissivePeakFragment: String?` is internal, nil by default, and handed on beside
    `forceStandardPrecision`. Drafted in `<scratch>`, installed in T-036.
  - Expected: T-024 and every older effect test pass in T-037 and T-038; no new API line.
  - Check: none here.
  - Requirements: FR-007, FR-011.
  - Depends on: T-024, T-025. — Verified 2026-12-27: the 6 peak tests and the 45 older effect tests pass (`effects-27-x`, 53 tests); no new API line.

## Phase 8: US6 — Fast selection stays smooth (P1)

**Goal:** a change of class with an unchanged mesh never leads to a full release (ruling R-reuse).
**Independent test:** 100 selection changes between two parts build nothing after the first of each class.

- [X] T-R04F05-027 [P] [US6] (agent D) Tests of the renderer reuse, written first.
  - Files: `Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/LitPartReuseTests.swift` (new).
  - Work: 8 tests over a small private scene of its own (two flat quads; class 0 red, 1 green, 2 blue; the older test
    file is not touched):
    - `hundredSelectionsBuildNothing`: parts `a` and `b` in class 0, then 100 frames in which one of them in turn has
      class 1. At the end `partBuilds` 4, `programBuilds` 2, `retiredCount` 0; `compileCount` of the registry is the
      same after the first selection and after the last; from the third selection on each class has the same renderer
      object.
    - `everySelectionEqualsAFreshDrawing`: the first 4 selections and the cleared one, byte for byte.
    - `threeClassesCycleWithoutARelease`: one part through classes 0, 1, 2 for 30 frames: 3 part builds, 3 program
      builds and 0 retired from that part. Then 20 parts change together from class 0 to 1 and back, five times, as
      the marks do: 20 builds in the first change, none after it, `retiredCount` 0 throughout.
    - `changedMeshRetiresTheSpares`: after two classes a new mesh gives `retiredCount` 2 and one build; the earlier
      class is then a build again. A mesh and class that change together keep nothing.
    - `vanishedKeyRetiresItsSpares`: `retiredCount` 2, `gpuParts` without the part, and the returned key is built anew.
    - `refusedBuildKeepsWhatIsHeld`: with `failAfterBuildsForTesting` at `partBuilds`, a known class returns and draws;
      a new class throws, and the drawn renderer and the spare are the same objects as before.
    - `contextLossForgetsTheSpares`: `staleRejected` does not rise, and the next frame builds only what it draws.
    - `releaseLeavesNothing`: `liveTotal` is back at its start after `release()`, twice, and after teardown.
  - Expected: they pass in T-037 and on iOS 26.5 in T-040. Against today's file the first, third and sixth would
    fail; the others guard what must stay. No failing run is recorded, because agents do not build.
  - Check: none here.
  - Requirements: FR-013; SC-009.
  - Depends on: T-003. — Verified 2026-12-27: 8 tests in `parity-27-x`, exit 0.
- [X] T-R04F05-028 [US6] (agent D) Spare renderers in `LitPartDrawing`.
  - Files: `Packages/VisualCoreRendering/Sources/VisualCoreRendering/LitPartDrawing.swift` (existing; `sync`, `release`,
    `forget`, one private store and one private function).
  - Work: as contract §Renderer reuse. "A key's current class has no spare. All spares of a key have the mesh of its
    current renderer. A key without a current renderer has no spare." The state is written only after `makeRenderer` has
    returned. A spare is never released by itself, because "`ShaderMeshRenderer.release()` deletes the program for every
    holder". `draw`, both seams and every public signature stay; the seven `///` texts that the contract names are
    corrected, with the bound of `retiredCount`, the repeated key and the release order as the contract gives them.
    Before the hand-over the file is compared with HEAD again: another gate may have changed it.
  - Expected: T-027 passes in T-037 and the 36 older tests, unedited, in T-038; 0 new API lines.
  - Check: none here.
  - Requirements: FR-011, FR-013.
  - Depends on: T-027. — Verified 2026-12-27: the 8 reuse tests and the 36 older tests, unedited, pass (`litpart-27-x`); no new API line.

## Phase 9: Proofs over all stories (drafts)

- [X] T-R04F05-029 [P] (agent B) The twin digest test.
  - Files: `Packages/VisualCore/Tests/VisualCoreShaderSourceTests/ShaderTwinDigestTests.swift` (new).
  - Work: 1 test, `twinDigestEqualsTheModel`: the five fixture groups of data-model.md §Twin digest layout, 45 + 30 +
    81 + 81 + 27 = 264 values. "SHA-256 over 264 little-endian `Int64`: each value × 1e9, rounded half away from zero,
    in this order." It prints the digest and compares it with the literal of §Pins and fixtures.
  - Expected: it passes in T-033 (debug), T-034 (release) and T-038 (iOS 27.2): one digest on three builds.
  - Check: none here.
  - Requirements: FR-004 … FR-006, FR-008, FR-010; SC-002 … SC-004.
  - Depends on: T-003. — Verified 2026-12-27: `host-shader` prints the digest d6627d0e… over 264 values, equal to the model.
- [X] T-R04F05-030 [P] (agent D) The parity grids of the shader pieces.
  - Files: `Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/Round4ShaderParityTests.swift` (new).
  - Work: 8 tests: one per grid `dispersion`, `contour`, `move-position`, `move-normal`, `twist-position`,
    `twist-normal` and `peak-cap`, by the formulas of data-model.md §Parity grids, over `ParityScene`, `ParityRun` and
    `ParityGrid`; each prints `PROBE round4-parity <grid> <worst>`. And `cellsKeepTheirDistance`: |k| at least 0.00108,
    799, 799 and 1,445 totally reflected cells for red, green and blue, and 0.005 spacings from the hard edges.
  - Expected: they pass in T-037 and on iOS 26.5 in T-040; prediction 1/255 at most, limit 2/255.
  - Check: none here.
  - Requirements: FR-010; SC-006.
  - Depends on: T-003. — Verified 2026-12-27: 8 tests in `parity-27-x`, exit 0.
- [X] T-R04F05-031 [P] (agent D) Stills 1 to 4.
  - Files: `Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/Round4ShaderStillsTests.swift` (new).
  - Work: 4 tests: `stages`, `dispersion`, `contours` and `motion`, 128 × 128, each built and checked exactly as its
    row in data-model.md §Stills, through `table(stages:)` and `LitPieceScene`. Mask measure: drawn at least 0.95;
    "stray = share of the **lit** cells outside `dilated(radius: 1)` (≤ 0.02)". Each control must fail the same
    measure: the unmoved mask in `stages` and `motion`, the counter-twisted one in `motion`. Each prints `PROBE
    round4-still <id> sha256=<hex>`; the PNG is written only when the switch names a folder.
  - Expected: they pass in T-039.
  - Check: none here.
  - Requirements: FR-012; SC-008.
  - Depends on: T-003. — Verified 2026-12-27: 4 tests in `stills-27-x`, exit 0.
- [X] T-R04F05-032 [P] (agent C) Stills 5 and 6.
  - Files: `Packages/VisualCoreRendering/Tests/VisualCoreEffectsTests/Round4GlowStillsTests.swift` (new).
  - Work: 2 tests: `glow-luminance` and `glow-peak`, the same three tubes, by data-model.md §Stills. "ring of a tube =
    its mask dilated by 6 without its mask dilated by 2". Luminance key: every ring pixel of red and blue is 0, the
    ring mean of yellow above 8/255. Peak key: all three ring means above 8/255, hue within 10° of the tube.
  - Expected: they pass in T-039, and with the switch unset in T-038.
  - Check: none here.
  - Requirements: FR-012; SC-008.
  - Depends on: T-003. — Verified 2026-12-27: 2 tests in `stills-27-x`, exit 0; also in `effects-27-x` with the switch unset.

## Phase 10: Install and prove (lead; the one VisualCore change of this gate)

- [X] T-R04F05-033 (lead) Install the host layer and prove it.
  - Files: those of T-004, T-007, T-008, T-012, T-013, T-015, T-016, T-018, T-019, T-021, T-022, T-023 and T-029.
  - Work: the checks of §One VisualCore change first. Compare each file with the contract; a test that contradicts the
    code is decided by spec and contract, and the tick says why.
  - Expected: the counts of the first task plus 30, 6 and 3 tests; one digest, equal to the model's. No GLSL file, table
    or pass is touched.
  - Check: `host-shader` (row 4): `timeout 540 swift test --package-path Packages/VisualCore --filter
    VisualCoreShaderSourceTests`.
  - Check: `host-effects` (row 5): `timeout 540 swift test --package-path Packages/VisualCore --filter
    VisualCoreEffectsGraphTests`.
  - Check: `host-parameters` (row 6): `timeout 540 swift test --package-path Packages/VisualCore --filter
    VisualCoreParametersTests`.
  - Requirements: FR-004 … FR-009, FR-011; SC-002 … SC-005.
  - Depends on: T-001, T-002, T-008, T-013, T-016, T-019, T-022, T-023, T-029. — Verified 2026-12-27: `host-shader` 161 (131 + 30), `host-effects` 56 (50 + 6), `host-parameters` 131 (128 + 3); digest equal to the model.
- [X] T-R04F05-034 (lead) Release digest, recorded looks, whole package, slow expressions.
  - Files: none.
  - Work: each row alone. For row 8 no gate has a half-done edit in `Packages/ExperiencesRound03`. Remove
    `.build/typecheck-vc` before row 10.
  - Expected: `twins-release` 1 test with the same digest; `look-pins` 19 tests over 18 games, no digest moved;
    `host-full` passes, and its count is at least the sum of the three filtered runs; the scan exits 0, compiles the new
    files and names none of them (its tick quotes the number of "took … to type-check" lines of this gate's files: 0).
  - Check: `twins-release` (row 7): `timeout 540 swift test -c release -Xswiftc -enable-testing -Xswiftc
    -DVISUALCORE_AUTOMATION --package-path Packages/VisualCore --filter ShaderTwinDigestTests`.
  - Check: `look-pins` (row 8): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    'lookDigestIsPinned|pinnedLookDigest|lookDigestIsTheEncodingDigest'`.
  - Check: `host-full` (row 9): `timeout 540 swift test --package-path Packages/VisualCore`.
  - Check: `type-check-scan` (row 10): `timeout 540 swift build --package-path Packages/VisualCore --build-tests
    --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100`.
  - Requirements: FR-010, FR-011; SC-002 … SC-004, SC-007.
  - Depends on: T-033. — Verified 2026-12-27: `twins-release` 1 test, same digest; `look-pins` 19 tests over 18 games; `host-full` exit 0; `type-check-scan` compiled the 15 new files, 0 lines of them slow (the one hit, Matrix.swift:125, 664 ms, is older code).
- [X] T-R04F05-035 (lead) API baseline, README and the commit `<w1>`.
  - Files: `docs/api/visualcore-public-api.txt` (by the tool); `Packages/VisualCore/README.md` (section "Round 4
    shading (R04-F05)": P2, P3, P4, the peak cap, the glow key and `breath`, each with range, GPU twin and suite, and
    the link to the contract; the link to the audit follows only if the audit exists then).
  - Work: read `git diff -- docs/api` line by line. One commit: sources, tests, baseline, README, records, ticks. Not
    pushed.
  - Expected: N + 33 lines, 33 added and 0 removed: VisualCoreShaderSource 28 (17 + 7 + 3 + 1), VisualCoreEffectsGraph
    4, VisualCoreParameters 1; 0 undocumented.
  - Check: `api-update` (row 37): `python3 scripts/check_public_api.py --update`.
  - Requirements: FR-011, FR-012; SC-007; CLAUDE.md rule 13.
  - Depends on: T-034. — Verified 2026-12-27: `api-update` 33 added, 0 removed: 28 + 4 + 1; README section "Round 4 shading".
- [X] T-R04F05-036 (lead) Install the rendering layer, baseline, README and the commit `<w2>`.
  - Files: those of T-005, T-006, T-009, T-010, T-011, T-014, T-017, T-020, T-024, T-025, T-026, T-027, T-028, T-030,
    T-031 and T-032; `docs/api/visualcore-public-api.txt`; `Packages/VisualCoreRendering/README.md` (the stage table
    and `LitPieceScene`; the four includes with their functions; under "Emissive pass" the parameter `key`, 0 luminance
    and 1 largest channel; under "Lit part drawing" the spare renderers, their bound and what ends them).
  - Work: compare each file with the contract. See that the whole of `LitPieceScene.swift` stands inside its `#if` and
    that no existing file under `vc`, no text in `EffectShaders.swift`, no older test of `LitPartDrawing` and no
    recorded game is in the diff. Not pushed: this package has not been compiled yet.
  - Expected: N + 44 lines, 11 added and 0 removed since T-035: 6 of the stage table, 5 of `LitPieceScene`; "PASS" for
    the baseline; both documentation rows pass. They read the contracts too, so the README sections are also read by
    eye.
  - Check: `api-update-r2` (row 38): `python3 scripts/check_public_api.py --update`.
  - Check: `api` (row 27): `python3 scripts/check_public_api.py`.
  - Check: `documented-api` (row 40): `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources`.
  - Check: `documented-api-vcr` (row 41): `python3 scripts/check_documented_api.py --sources
    Packages/VisualCoreRendering/Sources`.
  - Requirements: FR-002, FR-007, FR-010 … FR-013; SC-007; CLAUDE.md rule 13.
  - Depends on: T-006, T-009, T-011, T-014, T-017, T-020, T-026, T-028, T-030, T-031, T-032, T-035. — Verified 2026-12-27: `api-update-r2` 11 added, 0 removed; `api`, `documented-api`, `documented-api-vcr` exit 0; `<w2>` 59564e164, `<w1>` 064e5ae8a.
- [X] T-R04F05-037 (lead) Export, **build for iOS 27.2 first**, then tables, includes and parity.
  - Files: none. The still switch is unset.
  - Work: export the committed HEAD and clone the ANGLE frameworks into it; the tick names the exported commit. A
    compile error is mended in the working tree, committed as a further part of `<w2>`'s package, exported again and
    built as `-r2`. A GLSL fix that changes an order of operations or a range changes contract, twin and shader
    together and repeats rows 4, 7, 9 and 14, and row 2 when the digest moves.
  - Expected: the build succeeds. `parity-27-x`: 40 tests (8 parity, 8 stage, 2 scene, 2 bundle, 6 table, 8 reuse, 6
    peak), 0 failures; eight lines `PROBE round4-parity`, each at most 2; 0 leaked GPU objects.
  - Check: `sim-build-27-x` (row 11): `python3 <export>/scripts/xcodebuild_package.py --package
    Packages/VisualCoreRendering --scheme VisualCoreRendering-Package --destination sim-27.2 --action
    build-for-testing`.
  - Check: `parity-27-x` (row 12): `python3 <export>/scripts/xcodebuild_package.py --package
    Packages/VisualCoreRendering --scheme VisualCoreRendering-Package --destination sim-27.2 --action test
    --result-name r04f05-parity-27-x --only-testing VisualCoreRenderingTests/Round4ShaderParityTests
    VisualCoreRenderingTests/LitProgramStageTests VisualCoreRenderingTests/LitPieceSceneTests
    VisualCoreRenderingTests/ShaderBundleTests VisualCoreRenderingTests/LitProgramTableTests
    VisualCoreRenderingTests/LitPartReuseTests VisualCoreEffectsTests/EmissivePeakTests`.
  - Requirements: FR-002, FR-003, FR-007, FR-010, FR-013; SC-001, SC-005, SC-006, SC-009.
  - Depends on: T-036. — Verified 2026-12-27: exported 2fde850e4. The build succeeds. `parity-27-x`: 38 tests, 0 failures. The expected 40 was a miscount: two of the six tests of `LitProgramTableTests.swift` stand in the suite `LitProgramTableGPUTests`, which the row does not name; the extra row `table-gpu-27-x` runs them. Eight `PROBE round4-parity` lines: 0, 1, 0, 1, 0, 1, 1 and 0.55, limit 2.
- [X] T-R04F05-038 (lead) The older tests of the drawing, all effect tests and the twins on iOS 27.2.
  - Files: none. The still switch is unset.
  - Expected: `litpart-27-x`: 36 tests (9 + 9 + 7 + 6 + 5), 0 failures, in unedited files. `effects-27-x`: the count of
    the first task plus 8 (6 peak, 2 stills), 0 failures, no still written. `twins-27-x`: the count of `host-shader`,
    and the digest line equal to that of T-033.
  - Check: `litpart-27-x` (row 42): `python3 <export>/scripts/xcodebuild_package.py --package
    Packages/VisualCoreRendering --scheme VisualCoreRendering-Package --destination sim-27.2 --action test --result-name
    r04f05-litpart-27-x --only-testing VisualCoreRenderingTests/LitPartDrawingTests
    VisualCoreRenderingTests/LitPartTranslucentTests VisualCoreRenderingTests/LitDrawingLifecycleTests
    VisualCoreRenderingTests/LitPartRenderSceneTests VisualCoreRenderingTests/StillProbeTests`.
  - Check: `effects-27-x` (row 13): `python3 <export>/scripts/xcodebuild_package.py --package
    Packages/VisualCoreRendering --scheme VisualCoreRendering-Package --destination sim-27.2 --action test --result-name
    r04f05-effects-27-x --only-testing VisualCoreEffectsTests`.
  - Check: `twins-27-x` (row 14): `python3 <export>/scripts/xcodebuild_package.py --package Packages/VisualCore --scheme
    VisualCore-Package --destination sim-27.2 --action test --result-name r04f05-twins-27-x --only-testing
    VisualCoreShaderSourceTests`.
  - Requirements: FR-007, FR-010, FR-011, FR-013; SC-002 … SC-005, SC-009.
  - Depends on: T-037. — Verified 2026-12-27: `litpart-27-x` 36 tests (7 + 29); `effects-27-x` 53 (45 + 8); `twins-27-x` 161, equal to `host-shader`; the digest test passes, it compares with d6627d0e….
- [X] T-R04F05-039 (lead) The six stills on iOS 27.2.
  - Files: none in the repository.
  - Work: delete `docs/architecture/shading-audit-round4/ios27` in the export if it exists, set the switch to its
    absolute path for this row alone, unset it afterwards. "The first run records what it measured; a limit is changed
    only with the reason in the tick."
  - Expected: 6 tests, 0 failures; six PNGs; six lines `PROBE round4-still`, quoted with their SHA-256.
  - Check: `stills-27-x` (row 15): `python3 <export>/scripts/xcodebuild_package.py --package
    Packages/VisualCoreRendering --scheme VisualCoreRendering-Package --destination sim-27.2 --action test
    --result-name r04f05-stills-27-x --only-testing VisualCoreRenderingTests/Round4ShaderStillsTests
    VisualCoreEffectsTests/Round4GlowStillsTests`.
  - Requirements: FR-012; SC-008.
  - Depends on: T-038. — Verified 2026-12-27: 6 tests, 0 failures, six PNGs. SHA-256: stages a6b6faac…, dispersion b9dc8376…, contours 690af4a4…, motion 33b43370…, glow-luminance 6ac25b13…, glow-peak 4fdfde53….
- [X] T-R04F05-040 (lead) The one iOS 26.5 parity run (answer O5).
  - Files: none. The still switch is unset. No stills are taken on this runtime.
  - Expected: the build succeeds in its own folder; `parity-26-x` shows the 40 tests of `parity-27-x`, 0 failures, eight
    `PROBE` lines of at most 2. It stays in this gate, because a shared feature has no X gate that could carry it.
  - Check: `sim-build-26-x` (row 39): `python3 <export>/scripts/xcodebuild_package.py --package
    Packages/VisualCoreRendering --scheme VisualCoreRendering-Package --destination sim-26.5 --action
    build-for-testing`.
  - Check: `parity-26-x` (row 16): `python3 <export>/scripts/xcodebuild_package.py --package
    Packages/VisualCoreRendering --scheme VisualCoreRendering-Package --destination sim-26.5 --action test
    --result-name r04f05-parity-26-x --only-testing VisualCoreRenderingTests/Round4ShaderParityTests
    VisualCoreRenderingTests/LitProgramStageTests VisualCoreRenderingTests/LitPieceSceneTests
    VisualCoreRenderingTests/ShaderBundleTests VisualCoreRenderingTests/LitProgramTableTests
    VisualCoreRenderingTests/LitPartReuseTests VisualCoreEffectsTests/EmissivePeakTests`.
  - Requirements: FR-010, FR-013; SC-001, SC-006, SC-009.
  - Depends on: T-039 (one simulator run at a time). — Verified 2026-12-27: `parity-26-x` 38 tests as on iOS 27.2 (see T-037 for the count), 0 failures; the same eight `PROBE` values; export 2fde850e4.
- [X] T-R04F05-041 (lead) The recorded games whose highlight or marks change a class (R-reuse).
  - Files: none in the repository.
  - Work: the write switch is set for row 44 alone, on the new folder `r04f05-highlight` in the export. The
    suites of Wavefront Weaver are in HEAD since `1c899e0c8` and stand in rows 44 and 45. A test that asks for a build
    where a class returns would contradict FR-013: none is known (research D16); if one appears, the gate stops there
    and the lead rules. Row 47 may be split by game when it comes near its limit.
  - Expected: the build succeeds. `games-input-27-x`: 49 test functions (3 + 11 + 3 + 4 + 3 + 6 input; 5, 7 and 7
    highlight parity), 0 failures. `games-lit-27-x`: 107 test functions (14 + 13 + 16 + 13 + 14 + 14, Wavefront Weaver
    10 + 13), 0 failures. `games-marks-27-x`: 56 (9 + 11 + 9 + 9 + 9 + 9). `games-seams-27-x`: 47 (9 + 8 + 9 + 10 +
    11). Counted in the files at tasks; `<base>` decides. `highlight-stills-equal`: "worst 0/255" over 9 stills and
    "SHA256SUMS: ok (9 stills)". If a picture differs, row 44 is run once on an export of `<base>`: the same
    difference there is older than this gate and is reported; otherwise R-reuse is wrong.
  - Check: `games-build-27-x` (row 43): `python3 <export>/scripts/xcodebuild_package.py --package
    Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action
    build-for-testing`.
  - Check: `games-input-27-x` (row 44): `python3 <export>/scripts/xcodebuild_package.py --package
    Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --result-name
    r04f05-games-input-27-x --only-testing BesselFountainExperienceTests/BesselFountainInputTests
    ColorVaultsExperienceTests/ColorVaultsInputTests ColorAlchemySpiresExperienceTests/ColorAlchemySpiresInputTests
    GradientLocksmithExperienceTests/GradientLocksmithInputTests PhasePrismExperienceTests/PhasePrismInputTests
    PolarWaveglassExperienceTests/PolarWaveglassInputTests ColorVaultsExperienceTests/ColorVaultsHighlightParityTests
    PhotonOrchardExperienceTests/PhotonOrchardHighlightParityTests
    WavefrontWeaverExperienceTests/WavefrontWeaverHighlightParityTests`.
  - Check: `games-lit-27-x` (row 45): `python3 <export>/scripts/xcodebuild_package.py --package
    Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --result-name
    r04f05-games-lit-27-x --only-testing BesselFountainExperienceTests/BesselFountainLitStillTests
    ColorVaultsExperienceTests/ColorVaultsLitStillTests
    ColorAlchemySpiresExperienceTests/ColorAlchemySpiresLitStillTests
    GradientLocksmithExperienceTests/GradientLocksmithLitStillTests PhasePrismExperienceTests/PhasePrismLitStillTests
    PolarWaveglassExperienceTests/PolarWaveglassLitStillTests
    WavefrontWeaverExperienceTests/WavefrontWeaverLitStillTests
    WavefrontWeaverExperienceTests/WavefrontWeaverLitSafetyTests`.
  - Check: `highlight-stills-equal` (row 46): `python3 scripts/compare_stills.py --a
    docs/apps/polar-waveglass/stills-input/ios27 --b <export>/r04f05-highlight --ids pw-001-crest pw-001-dial
    pw-001-preview pw-041-crest pw-041-dial pw-041-preview pw-081-crest pw-081-dial pw-081-preview --limit 0`.
  - Check: `games-marks-27-x` (row 47): `python3 <export>/scripts/xcodebuild_package.py --package
    Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --result-name
    r04f05-games-marks-27-x --only-testing BesselFountainExperienceTests/BesselFountainGuideTests
    ColorVaultsExperienceTests/ColorVaultsGuideTests ColorAlchemySpiresExperienceTests/ColorAlchemySpiresGuideTests
    GradientLocksmithExperienceTests/GradientLocksmithGuideTests PhasePrismExperienceTests/PhasePrismGuideTests
    PolarWaveglassExperienceTests/PolarWaveglassGuideTests`.
  - Check: `games-seams-27-x` (row 48): `python3 <export>/scripts/xcodebuild_package.py --package
    Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --result-name
    r04f05-games-seams-27-x --only-testing BesselFountainExperienceTests/BesselFountainPresenterTests
    ColorAlchemySpiresExperienceTests/ColorAlchemySpiresPresenterTests
    GradientLocksmithExperienceTests/GradientLocksmithPresenterTests
    PhasePrismExperienceTests/PhasePrismPresenterTests PolarWaveglassExperienceTests/PolarWaveglassPresenterTests`.
  - Requirements: FR-011, FR-013; SC-007, SC-009.
  - Depends on: T-040 (one simulator run at a time). — Verified 2026-12-27: `games-build-27-x` exit 0; input 49, lit 107, marks 56 tests, exit 0; `highlight-stills-equal` worst 0/255 over 9. `games-seams-27-x` ran 42 of the 47 counted, because five tests stand in `…PresenterMemoryTests` suites its filter leaves out; they ran as `games-memory-27-x` (5 tests, exit 0).
- [X] T-R04F05-042 (lead) Nothing recorded has changed.
  - Files: none.
  - Expected: no output and exit 0, four times. A fix committed after `<w2>` gets a record of its own,
    `games-unchanged-w2-r2` and up, against its parent.
  - Check: `includes-unchanged` (row 17): `git diff --exit-code --diff-filter=MDR <base> --
    Packages/VisualCoreRendering/Sources/VisualCoreRendering/GLSL`.
  - Check: `effects-text-unchanged` (row 18): `git diff --exit-code <base> --
    Packages/VisualCoreRendering/Sources/VisualCoreEffects/EffectShaders.swift
    Packages/VisualCore/Sources/VisualCoreEffectsGraph/GlowSetting.swift
    Packages/VisualCore/Sources/VisualCoreEffectsGraph/GlowSettingEncoding.swift`.
  - Check: `games-unchanged` (row 19): `git diff --exit-code <w1-parent> <w1> -- Packages/ExperiencesRound02
    Packages/ExperiencesRound03`.
  - Check: `games-unchanged-w2` (row 19): `git diff --exit-code <w2-parent> <w2> -- Packages/ExperiencesRound02
    Packages/ExperiencesRound03`.
  - Requirements: FR-010, FR-011; SC-005, SC-007.
  - Depends on: T-041 (the last possible source fix of the simulator rows). — Verified 2026-12-27: all four rows exit 0 without output; <w1> 064e5ae8a against 5cc66ec6c, <w2> 59564e164 against 064e5ae8a.
- [X] T-R04F05-043 (lead) The reference regression, alone; the push; the VisualCore change is closed.
  - Files: none. `<clone>` is made after the last source commit.
  - Work: `reference-1` in the repository, then both comparisons, then `reference-2-x` from the clone. No other build,
    test or simulator run of any gate beside them. Read the pre-push scan, then push `<w1>`, `<w2>` and any fix
    together.
  - Expected: 3 of 3 steps, both comparisons empty, 4 of 4 steps, so 7 of 7. The cold-simulator failure of §Lessons is
    repeated once as `reference-2-x-r2`. After any other failure nothing is pushed.
  - Check: `reference-1` (row 20): `python3 scripts/release_check.py --only reference-engine-xcframework
    reference-build-projectm-ios-sim reference-clean`.
  - Check: `clone-equal` (row 21): `git diff --no-index --exit-code --stat Packages/VisualCoreRendering/Sources
    <clone>/Packages/VisualCoreRendering/Sources`.
  - Check: `clone-equal-vc` (row 21): `git diff --no-index --exit-code --stat Packages/VisualCore/Sources
    <clone>/Packages/VisualCore/Sources`.
  - Check: `reference-2-x` (row 22): `python3 <clone>/scripts/release_check.py --only
    reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27
    projectm-reference-ios26`.
  - Requirements: FR-012; SC-007; constitution II-a.
  - Depends on: T-042. — Verified 2026-12-27: reference-1 3 of 3, clone-equal and clone-equal-vc empty, reference-2-x 4 of 4, so 7 of 7; pre-push scan 0 findings; pushed with bda3ed007; the VisualCore window is closed

**Checkpoint:** the six pieces and the renderer reuse are in HEAD and pushed. The next gate may open its VisualCore
change.

## Phase 11: Pictures, audit, documents and close (lead)

- [X] T-R04F05-044 (lead) Copy the six stills, look at each, commit them.
  - Files: `docs/architecture/shading-audit-round4/ios27/` (six PNGs, `SHA256SUMS` by `shasum -a 256`).
  - Expected: "worst 0/255 limit 0/255 over 6 stills" and "SHA256SUMS: ok (6 stills)". By eye: three cubes, two of them
    moved; colour fringes on the solid; lines that end in an even rim; the third slab is twisted; black between the
    tubes in both glow pictures. One sentence per picture goes into the audit.
  - Check: `stills-copy-equal` (row 23): `python3 scripts/compare_stills.py --a
    docs/architecture/shading-audit-round4/ios27 --b <export>/docs/architecture/shading-audit-round4/ios27 --limit 0`.
  - Check: `stills-sums` (row 24): `python3 scripts/compare_stills.py --a docs/architecture/shading-audit-round4/ios27
    --b docs/architecture/shading-audit-round4/ios27 --limit 0`.
  - Requirements: FR-012; SC-008.
  - Depends on: T-039, T-043. — Verified 2026-12-27: stills-copy-equal worst 0/255 over 6 stills, stills-sums ok (6 stills); each looked at, one line per picture in §5 of the audit
- [X] T-R04F05-045 (lead) The shading audit.
  - Files: `docs/architecture/shading-audit-round4.md` (new); the private audit script only when P6 was dropped.
  - Work: the six sections of plan.md §Audit: 37 needs of 25 games in 8 families, the nine portrayal needs among them,
    each with its verdict (11 covered, 9 composition, 13 gap, 3 lift, 1 for R04-F06) and its declarations by file and
    line. § 3 states for P2 three sky samples, for P3 the footprint formula, for P5 that the limiter measures
    luminance. § 6 holds the deferred work. The text may be written during Phase 10; its line numbers are read after
    T-043.
  - Expected: 37 needs and 37 declarations at their lines, 0 missing; every Swift name in backticks is public. Proof
    that the row can fail: against a copy in `<scratch>` with one changed line number the script exits 1; the tick
    quotes it.
  - Check: `audit-probe` (row 25): `python3 -I -B .autonomy/private/lead-scripts/r04f05/audit_round4_shading.py .
    --audit docs/architecture/shading-audit-round4.md`.
  - Check: `audit-names` (row 26): `python3 scripts/check_doc_names.py docs/architecture/shading-audit-round4.md`.
  - Requirements: FR-001; SC-007.
  - Depends on: T-043, T-044. — Verified 2026-12-27: audit-probe 37 needs, 37 declarations, 74 file:line entries; audit-names 20 names public; a copy with one line number changed by 3 gives "FAIL 1 misses", exit 1
- [X] T-R04F05-046 (lead) The other documents.
  - Files: `docs/architecture/shaders.md` (stage table and renderer reuse under variants, the key and its duties under
    the emissive pass, the four includes), `docs/automatedtesting.md` (suites, counts, digest rule, still measure with
    controls, "Last updated"), `docs/catalog/shared-feature-map.json` (the F05 note of rounds 3 to 12 gains "As built
    by R04-F05: …"), `Auto-Creator.md` (rendered by `python3 scripts/render_autocreator.py`), `README.md` (one row and
    the date, staged as a blob).
  - Expected: only facts with a run-check; exit 0 three times; `git diff --cached` shows this gate's hunks only.
  - Check: `render` (row 28): `python3 scripts/render_autocreator.py --check`.
  - Check: `docs` (row 29): `python3 scripts/validate_docs.py`.
  - Check: `autocreator` (row 30): `python3 scripts/validate_autocreator.py`.
  - Requirements: FR-012; CLAUDE.md rules 15 … 17.
  - Depends on: T-045. — Verified 2026-12-27: render, docs and autocreator exit 0; shaders.md, automatedtesting.md, the F05 note of the feature map and the README row name R04-F05
- [X] T-R04F05-047 (lead) The script tests, alone and one after the other.
  - Files: none.
  - Work: no build, run-check, tick or ledger write of any gate runs beside them.
  - Expected: exit 0 three times with their test counts.
  - Check: `script-tests-a` (row 31): `python3 scripts/test_scripts.py -k '__main__.[A-L]*'`.
  - Check: `script-tests-b` (row 32): `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'`.
  - Check: `script-tests-c` (row 33): `python3 scripts/test_scripts.py -k 'tool_tests_*'`.
  - Requirements: exit gates of spec.md.
  - Depends on: T-046. — Verified 2026-12-27: script-tests-a 564, script-tests-b 508 and script-tests-c 356 tests, exit 0 three times
- [X] T-R04F05-048 (lead) Read CI; do not wait for it.
  - Files: none.
  - Expected: the state as printed. While the pushed commit has no finished run the tick says "CI read deferred"
    (owner's ruling of 2026-12-26) and claims no green run. A real failure is fixed before the next gate.
  - Check: `ci-read` (row 34): `gh run list --workflow ci.yml --branch main --limit 3`.
  - Requirements: exit gates of spec.md.
  - Depends on: T-047. — Verified 2026-12-27: ci-read exit 0; CI read deferred (owner's ruling of 2026-12-26): run 52122525067 for bda3ed007 is pending, the runs before it were cancelled; no green run is claimed
- [X] T-R04F05-049 (lead) Reconcile the documents with the code.
  - Files: this spec directory.
  - Work: predictions get their measured values (grids, stills, seconds); deviations become dated amendments; "(new)"
    and "proposal" go where a thing exists. The hand-over of plan.md §Handed to later gates is checked against the
    code.
  - Expected: `git show --stat` of the gate's commits names no `project.yml`, `ci.yml`, `Vendor/angle`,
    `External/projectm-ios`, experience or app path, and no file of the five games that hold a scene copy.
  - Check: `docs-r2` (row 29 again): `python3 scripts/validate_docs.py`.
  - Requirements: FR-001 … FR-013.
  - Depends on: T-048. — Verified 2026-12-27: docs-r2 exit 0; plan.md §Measured added, proposals marked as built; the hand-over names exist in the code; the gate's commits touch no project.yml, ci.yml, Vendor/angle, External, experience or app path
- [X] T-R04F05-050 (lead) Converge until nothing is appended.
  - Files: `tasks.md` of this directory and what the appended tasks name.
  - Work: `/speckit-converge`, then `/speckit-implement` for what it appended, each through its skill, in rounds. A
    change under `Packages/` opens a new VisualCore change and repeats those of rows 4 … 22 and 42 … 48 that hold it,
    the reference rows always. Appended tasks take the next three-digit numbers.
  - Expected: a last round with nothing appended.
  - Check: the rows that the appended tasks name.
  - Requirements: FR-001 … FR-013; SC-001 … SC-009.
  - Depends on: T-049. — Verified 2026-12-27: round 1 of converge appended nothing; 13 requirements, 9 criteria and 18 scenarios read against the code; the later window of R03-G23-06 adds one file beside the gate's and changes none of them
- [X] T-R04F05-051 (lead) The close.
  - Files: `README.md` (as a blob); the ledger, through its script only.
  - Work: `audit-probe-r2` (the argv of row 25), since another gate may have moved a line. Every row has an exit-0
    record. `planning_index.py build` first if the index is stale, then `catalog` last; `seal`, `record --result pass`,
    the README row "R04-F05 pass" with its date, the pre-push scan, push, and `migration_ledger.py next`.
  - Expected: the ledger shows R04-F05 pass and names the next gate.
  - Check: `catalog` (row 35): `python3 scripts/build_catalog.py --check`.
  - Requirements: FR-001 … FR-013; SC-001 … SC-009.
  - Depends on: T-050. — Verified 2026-12-27: catalog exit=0 (catalog last); 54 passing, 0 failed attempts; record R04-F05 pass; README row "R04-F05 pass (2026-12-27)" staged as a blob; no physical destination in the gate's argvs; the last pin ran after the last test edit.

## Dependencies and order

- **Free now:** T-002, T-003, then every draft T-004 … T-032 in `<scratch>`.
- **Waits for other gates:** R03-G18-06, R03-G19-06 and R03-G24-04 closed → T-001 → T-033.
- **Agent chains** (each in its own files, all after T-003):
  - A: T-004 → T-015 → T-016 → T-017 → T-018 → T-019 → T-020.
  - B: T-012 → T-013 (needs T-004) → T-014; T-029.
  - C: T-007 → T-008; T-021 → T-022; T-024 → T-025; T-032.
  - D: T-005 → T-006; T-010 → T-011; T-027 → T-028; T-030, T-031.
  - Lead: T-009, T-023; T-026 after T-024 and T-025.
- **The VisualCore change:** T-033 → T-034 → T-035 (`<w1>`) → T-036 (`<w2>`) → T-037 (build first) → T-038 → T-039 →
  T-040 → T-041 → T-042 → T-043 (reference, push, closed).
- **Close:** T-044 → T-045 → T-046 → T-047 → T-048 → T-049 → T-050 → T-051.
- **Stories:** US1 … US6 do not need each other. Only the install joins them. US2 and US3 share `ShadingVector` (T-004).

## Parallel examples

1. At once after T-003: A (T-004), B (T-012), C (T-021), D (T-010), and the lead (T-023, T-009). Four agents, the most
   that this gate uses.
2. As soon as their tests stand: A (T-015 … T-020), B (T-013, T-014, T-029), C (T-022, T-024, T-025, T-007, T-008), D
   (T-011, T-027, T-028, T-005, T-006).
3. Then the proofs: C (T-032) beside D (T-030, T-031).
4. While the simulator runs, the lead may write the audit text (T-045) in `<scratch>`.
5. Alone, always: every `swift build` and `swift test`, every simulator run, both reference chunks, every script-test
   run.

## Implementation strategy

- **First increment:** `<w1>`, the CPU side, proven on the host with the model's digest. It is complete and correct
  alone, but no game may use it before `<w2>`.
- **MVP:** US1 with US2: the stage table and a reversible vertex motion, which the five Temporal games need first.
- **Most useful for the recorded games:** US6. It touches one file and can be proven alone by T-027 and rows 42 to 48.
- **Increments:** US3 (dispersion), US4 (contours), US5 (peak glow), then the pictures and the audit. The gate closes
  only with all six stories.
- **Early proofs:** the digest (T-033), the recorded looks (T-034), the iOS build (T-037) and the second runtime (T-040)
  come before the reference regression, so that a shader fix never makes it run twice.
- **Rollback:** revert `<w2>`, then `<w1>`. Every piece is an addition except R-reuse, which is undone by
  restoring one file and removing its test.

## Traceability

| Requirement | Tasks |
|---|---|
| FR-R04F05-001 audit with a script that can fail | T-001, T-045, T-049 … T-051 |
| FR-R04F05-002 P1, stage table | T-003, T-010, T-011, T-036, T-037, T-049 … T-051 |
| FR-R04F05-003 P1, existing variants and cache only | T-003, T-010, T-011, T-037, T-049 … T-051 |
| FR-R04F05-004 P2, dispersion | T-003, T-004, T-015 … T-017, T-029, T-033, T-049 … T-051 |
| FR-R04F05-005 P3, contour | T-003, T-018 … T-020, T-029, T-033, T-049 … T-051 |
| FR-R04F05-006 P4, motion | T-003, T-004, T-012 … T-014, T-029, T-033, T-049 … T-051 |
| FR-R04F05-007 P5, peak key | T-003, T-021 … T-026, T-033, T-036 … T-038, T-049 … T-051 |
| FR-R04F05-008 P5, graph overload and peak cap | T-003, T-021, T-022, T-025, T-029, T-033, T-049 … T-051 |
| FR-R04F05-009 P6, breath | T-001, T-003, T-007, T-008, T-033, T-049 … T-051 |
| FR-R04F05-010 library rules and 2/255 | T-003, T-009, T-014, T-017, T-020, T-024, T-025, T-029, T-030, T-034, T-036 … T-038, T-040, T-042, T-049 … T-051 |
| FR-R04F05-011 compatibility | T-001, T-021, T-023, T-026, T-028, T-033 … T-036, T-038, T-041, T-042, T-049 … T-051 |
| FR-R04F05-012 proof, `LitPieceScene`, documents | T-005, T-006, T-031, T-032, T-035, T-036, T-039, T-043, T-044, T-046, T-049 … T-051 |
| FR-R04F05-013 renderer reuse (R-reuse) | T-027, T-028, T-036 … T-038, T-040, T-041, T-049 … T-051 |

| Success criterion | Tasks |
|---|---|
| SC-R04F05-001 table of three classes, 4 refusals | T-010, T-037, T-040, T-050, T-051 |
| SC-R04F05-002 refraction angles, unit length | T-002, T-015, T-029, T-033, T-034, T-038, T-050, T-051 |
| SC-R04F05-003 contour values and means | T-002, T-018, T-029, T-033, T-034, T-038, T-050, T-051 |
| SC-R04F05-004 return, rest, normals, bounds | T-002, T-012, T-029, T-033, T-034, T-038, T-050, T-051 |
| SC-R04F05-005 peak key 0.45, old texts equal | T-002, T-021, T-024, T-033, T-037, T-038, T-042, T-050, T-051 |
| SC-R04F05-006 parity grids | T-014, T-017, T-020, T-024, T-030, T-037, T-040, T-050, T-051 |
| SC-R04F05-007 audit, pins, API, reference 7 of 7 | T-034 … T-036, T-041 … T-043, T-045, T-050, T-051 |
| SC-R04F05-008 six stills | T-031, T-032, T-039, T-044, T-050, T-051 |
| SC-R04F05-009 100 selections, 4 part and 2 program builds | T-027, T-037, T-038, T-040, T-041, T-050, T-051 |

| Scenario | Test | Task |
|---|---|---|
| US1-1 | `threeClassesCompileAndLink`, `definesReachBothStages` | T-010 |
| US1-2, 3 | `duplicateClassIsRefused`, `unknownIncludeNamesItsPlace` | T-010 |
| US2-1 | `moveAtRestIsBitEqual`, `twistAtRestIsBitEqual` | T-012 |
| US2-2 | `mirroredFramesAreBitEqual` | T-012 |
| US2-3 | `moveReturns`, `twistReturns` | T-012 |
| US3-1, 2 | `equalRatiosGiveEqualRays`, `mirrorAboveTheCriticalAngle` | T-015 |
| US3-3 | the declared text of `DispersionShading`, read against the contract | T-016, T-033 |
| US4-1, 2 | `meanOverOneSpacing`, `oneToneFromHalfASpacing` | T-018 |
| US4-3 | `valuesStayInRange` with `peakStaysAtOrBelowTheCap` | T-018, T-021 |
| US5-1 | `luminanceGraphIsTheOldGraph`, `noKeyEqualsKeyZero`, `peakProgramIsBuiltOnFirstUse` | T-021, T-024 |
| US5-2 | `peakStaysAtOrBelowTheCap`, still `glow-peak` | T-021, T-032 |
| US5-3 | `reduceFlashingActsAsBefore` | T-021 |
| US6-1 | `hundredSelectionsBuildNothing` | T-027 |
| US6-2 | `everySelectionEqualsAFreshDrawing`, pictures of row 46 | T-027, T-041 |
| US6-3 | `contextLossForgetsTheSpares`, `releaseLeavesNothing` | T-027 |

| Edge case or counterexample | Test | Task |
|---|---|---|
| P1: no classes; 65 classes; backdrop with a class's number | `threeClassesCompileAndLink`, `moreThan64ClassesAreRefused`, `duplicateClassIsRefused` | T-010 |
| P1: a define with a `GL_` name | refused by the existing `DefineSet`; its own tests stay | T-034 |
| P2: zero or too long vectors; along the normal; normal facing away | `refusalsInOrder`, `rayAlongTheNormalPassesStraight`, `normalIsTurnedAgainstTheRay` | T-015 |
| P2: zero vectors in the shader | read against the contract; no grid holds a zero vector | T-017, T-036 |
| P3: negative values, half width 0, merged lines | `negativeValuesRepeat`, `halfWidthZeroIsAPixelLine`, `refusalsInOrder` | T-018 |
| P4: growth 0, endless rate, axis off by 1e-9 | `refusalsInOrder`, `axisIsStoredUnit` | T-012 |
| P5: a stored graph without the key; a key outside 0 … 1 | `schemaRefusesKeysOutside` | T-021 |
| P5: the peak program cannot be built | `brokenPeakTextPassesTheInputThrough` | T-024 |
| P6: a period below 1 | `degenerateInputGivesOne` | T-007 |
| Counterexample 1 (blue cannot glow) | `sevenColoursGlowAlike`, stills `glow-luminance` and `glow-peak` | T-021, T-032 |
| Counterexample 2 (one vertex text, silent drop) | `textsEqualTheMergeLoop`, `duplicateClassIsRefused` | T-010 |
| Counterexample 3 (undefined at an exact value) | `oneToneFromHalfASpacing`, grid `contour` with footprint 0 | T-018, T-030 |
| Renderer reuse: mesh and class change together; vanished part; refused build; class returns under a seam | `changedMeshRetiresTheSpares`, `vanishedKeyRetiresItsSpares`, `refusedBuildKeepsWhatIsHeld` | T-027 |
| Renderer reuse: the marks change many parts at once | `threeClassesCycleWithoutARelease`, `games-marks-27-x` | T-027, T-041 |
| Counterexample 4 (selecting makes the game compile) | `hundredSelectionsBuildNothing`, `threeClassesCycleWithoutARelease` | T-027 |

| Check row of plan.md | Task |
|---|---|
| 1 `baseline-shader`, 3 `audit-before`, 36 `api-before` | T-001 |
| 2 `model` | T-002 |
| 4 `host-shader`, 5 `host-effects`, 6 `host-parameters` | T-033 |
| 7 `twins-release`, 8 `look-pins`, 9 `host-full`, 10 `type-check-scan` | T-034 |
| 37 `api-update` | T-035 |
| 38 `api-update-r2`, 27 `api`, 40 `documented-api`, 41 `documented-api-vcr` | T-036 |
| 11 `sim-build-27-x`, 12 `parity-27-x` | T-037 |
| 42 `litpart-27-x`, 13 `effects-27-x`, 14 `twins-27-x` | T-038 |
| 15 `stills-27-x` | T-039 |
| 39 `sim-build-26-x`, 16 `parity-26-x` | T-040 |
| 43 `games-build-27-x`, 44 `games-input-27-x`, 45 `games-lit-27-x`, 46 `highlight-stills-equal`, 47 `games-marks-27-x`, 48 `games-seams-27-x` | T-041 |
| 17 `includes-unchanged`, 18 `effects-text-unchanged`, 19 `games-unchanged` and `games-unchanged-w2` | T-042 |
| 20 `reference-1`, 21 `clone-equal` and `clone-equal-vc`, 22 `reference-2-x` | T-043 |
| 23 `stills-copy-equal`, 24 `stills-sums` | T-044 |
| 25 `audit-probe`, 26 `audit-names` | T-045 |
| 28 `render`, 29 `docs`, 30 `autocreator` | T-046 |
| 31 `script-tests-a`, 32 `script-tests-b`, 33 `script-tests-c` | T-047 |
| 34 `ci-read` | T-048 |
| 35 `catalog` | T-051 |

Tasks without a row of their own: T-003 (briefs), T-004 … T-032 (drafts, proven by the install tasks that they name),
T-049 (`docs-r2`), T-050.
