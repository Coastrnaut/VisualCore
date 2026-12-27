# Tasks: R03-G22-05 — Moire Observatory: GLSL lighting and post-processing visual signature

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/look.md](contracts/look.md), [contracts/shaders.md](contracts/shaders.md),
[contracts/window-share.md](contracts/window-share.md), [quickstart.md](quickstart.md),
[checklists/look.md](checklists/look.md) (42 of 42; rulings R1 … R11 and corrections F1 … F22 are in the documents and
bind here)

**Format**: `- [ ] T-R03G2205-NNN [P?] [USn?] (owner) title`, then Files, Work, Expected, Check, Requirements and
Depends on. `[P]` runs beside the other owners' open tasks, because it writes other files; `[USn]` names the user story
of spec.md; the owner is the lead or one agent A … D. `T-0NN` is short for `T-R03G2205-0NN`.

**No device and no owner tasks.** Frame time, thermal behaviour, memory and the look on D1 → D2 → D3 belong to the
device campaign after ImplementationLock-100 (`guard-device`; D3 is never updated from iPadOS 26.5). No argv here names
a physical destination, and no simulator figure is a device figure. Every iOS 26.5 run of this look is X-R03-G22's.

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G22-05 --name <name> --timeout 540 --
  <argv>`; the three script-test runs take `--timeout 900`. "Row n" is a row of plan.md §Run-checks. A task names its
  rows; their argvs stand once, in §Run-check rows below.
  - Argument lists only: no shell wrapper, pipe, redirection or inline script. Relative paths only. A new name for
    every run. Quotes around an argument are for the shell.
  - A rerun takes the next free `-rN`, for a simulator row also in `--result-name`, because an existing bundle stops
    the run. A third digest run is `host-look-a3`. `docs-r2` is planned (T-046), so another rerun of row 34 is `-r3`.
    A failed record stays.
  - The write switch `TEST_RUNNER_VC_WRITE_STILLS` lives in the shell environment of row 26 alone, never in an argv.
    `MoireObservatoryStillTests` (row 25) writes files of the same names under the same switch.
- **Exit 0 is not enough** for rows 4, 6, 7, 9, 11 … 14, 20, 22, 24 … 26, 31, 33 and 39: the tick quotes their output.
  A filter or an `--only-testing` name that matches nothing also exits 0, so the tick quotes the line `Test run with <n>
  tests` of every bundle. A smaller number than the one named here fails the row; a test added later changes the number
  here first. In the good case every row exits 0: `git grep -L` does so when it lists the file.
- **Ticks:** a box is ticked only after `exit=0` was read in the run-check record, never chained after an unread run.
  The tick names the date, the checks and every count as the log prints it. An agent's report is never evidence.
  `scripts/tick_task.py` commits the whole tree, so ticks go into the commit of their step by hand. No tick, run-check
  or ledger write happens while script tests of any gate run.
- **`<base>`** is the last commit that touched Moire Observatory at T-001, `76fd3f497` at tasks time.
- **`<export>`** is a `git archive HEAD` export outside the Documents folder, written as a relative path; the real path
  stands only in the attested argv. Several gates share it: it is refreshed only when no run of another gate uses it.
  The lead reads its `.export-head` before each of rows 23 … 27; another hash than this gate's stops the row.
- **`<scratch>`** is a folder outside the repository for drafts, briefs and pictures that are not kept.
- **Paths:** `MO` is `Packages/ExperiencesRound03/MoireObservatory`; the spec directory is
  `specs/r03-g22-05-glsl-lighting-and-post-processing-v`.
- **Order:** within a story the tests are drafted from the contracts and the model, never from the code they prove: B
  writes host tests and A the code, D writes simulator tests and C the code. A Swift target compiles only as a whole, so
  the drafts of US1 … US5 are installed together (host T-033, iOS T-035); each story's tests are named in its phase and
  read there. Expected numbers come from `.autonomy/private/lead-scripts/g2205` and the contracts.

### Ownership (one writer per file)

| Owner | Files | Tasks |
|---|---|---|
| Lead | `Packages/ExperiencesRound03/Package.swift`; `MO/SceneTests/MoireObservatoryLookProbeTests.swift`; the pin literal; `docs/apps/moire-observatory/stills-lit/ios27/`; `README.md`; `docs/automatedtesting.md`; `.github/workflows/ci.yml` only by the rule of T-042; this spec directory | T-001 … T-003, T-028, T-033 … T-048 |
| Agent A | `MO/Scene/MoireObservatoryLook.swift`, `MO/Scene/MoireLineRule.swift`, `MO/Scene/MoirePartCodes.swift` (codes, change, part state), `MO/Scene/MoireShading.swift` | T-005 … T-007, T-012, T-016, T-020, T-024, T-029 |
| Agent B | `MO/SceneTests/MoireObservatoryLookTests.swift` (with `MoireObservatoryLookPinTests`), `MO/Scene/MoireFootprint.swift` (tests only, P4) | T-004, T-008, T-011, T-015, T-019, T-023, T-027 |
| Agent C | `MO/Experience/MoireObservatoryShaders.swift`, `MO/Experience/MoireObservatoryLitDrawing.swift` | T-009, T-013, T-017, T-021, T-025, T-030 |
| Agent D | `MO/ExperienceTests/MoireObservatoryLookParityTests.swift`, `MO/ExperienceTests/MoireObservatoryLitSafetyTests.swift`, `MO/ExperienceTests/MoireObservatoryLitStillTests.swift` | T-010, T-014, T-018, T-022, T-026, T-031, T-032 |

- Agents draft in scratch copies, hand each file over separately and never build in the repository, run tests, commit,
  push or tick. They may run a copy of the model. After the install a file is the lead's.
- Never edited here: `MO/Core`, `MO/CoreTests`, the three files of `MO/Scene` from R03-G22-04
  (`MoireObservatorySceneCache.swift`, `MoireObservatorySceneCompiler.swift`, `MoireObservatorySceneTypes.swift`), the
  scene tests of that gate with their fixtures, `MO/Experience/MoireObservatoryGeometryDrawing.swift`,
  `MO/ExperienceTests/MoireObservatoryStillTests.swift`, `docs/apps/moire-observatory/stills/`, everything in
  `Packages/VisualCore` and `Packages/VisualCoreRendering`, and `docs/api/`.
- **Shared files** (`Package.swift`, `README.md`, `docs/automatedtesting.md`, `ci.yml`) are read again before each edit;
  only this gate's hunks are staged. `README.md` is staged as a blob (T-043), never with `git add` or `git commit -a`.
- **Install windows:** before each, `pgrep -fl 'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing and
  `git status --short -- Packages docs/api` shows no foreign file that the build would read half done. Nothing is edited
  while a run compiles the working tree, and no host test runs beside a simulator run.
- **Commits:** explicit paths, no trailers. `python3 scripts/prepush_scan.py` runs after every commit and is read before
  every push.
- **First iOS compile before the push.** iOS files compile empty on macOS. The commit of T-035 is pushed only after row
  23 exited 0 on an export of exactly that commit. `main` is shared and a push takes every local commit with it, so
  nothing is pushed in between. A later edit of an iOS file is committed, exported and built before it is pushed.
- **Rules for every file:** Swift 6 strict concurrency; one public declaration per line with its own `///` (range, cost,
  determinism); plain `catch` around typed throws; flat arrays and loops instead of nested literals in tests; no clock,
  random source, absolute path, e-mail- or UUID-shaped literal; GL and UIKit code in `#if os(iOS)`; test code of a
  library target in `#if DEBUG || VISUALCORE_AUTOMATION`; game GLSL defines only `mo_` functions and `MO_` constants; no
  `#version` line; no own uniform named like one of `LitProgramUniforms`. Every suite is Swift Testing; the simulator
  suites are `@Suite(.serialized) @MainActor`, like `MoireObservatoryStillTests`.
- **Texts that the grep rows read:** they read comments too. `MoireShading.swift` holds neither `albedo * base` nor
  `1e-5`; `MoirePartCodes.swift` and `MoireObservatoryLitDrawing.swift` neither `.sorted` nor `.sort(`, nor `ease(`
  after another letter than l (`release(` passes, `increase(` does not); `MoireObservatoryShaders.swift` no definition
  of the form `vec3 vc_…(` and none of `fwidth`, `dFdx` and `dFdy`; `MoireObservatoryLitDrawing.swift` none of
  `vcglBlendFunc`, `GL_BLEND`, `GL_CULL_FACE` and `premultipliedAlpha`.

### The shared window share

- R03-G20-05 installs `TickBlend.windowShare(_:from:to:)` together with `GhostTrail` by
  [contracts/window-share.md](contracts/window-share.md) (its tasks T-R03G2005-009 … T-R03G2005-013; the commit is that
  of T-R03G2005-010). This look calls it twice and writes no local form, whatever the wait. Branch A of the plan is the
  only one planned: this gate has no lift window and no reference regression. B and C need a new decision of the lead.
- On 2026-12-27 the function is not in HEAD. T-001 … T-032 go ahead; T-033 waits. Row 4 asks for it right before the
  install and not earlier, because it exits 1 until then.
- Drafts may call it before. Until the lift they are compiled, if at all, beside a scratch copy of the contract's text.

### RECORD rule

- The pin literal of `MoireObservatoryLookPinTests` is "RECORD" until rows 11 and 12, two exit-0 runs on one tree, print
  the same `PROBE mo-look-digest <hex>`. The lead then writes the agreed hex and runs row 13. The probe suite, which
  rows 11 and 12 include, prints the line.
- The model predicts `4943cfa06446e91499e54078a8133ec6c70ba66a5bf18aaf24ad2e8f38af4427`. Another value is a finding:
  `lines()` is compared line by line with the model's before anything is pinned. First suspects: palettes and backdrops
  interleaved, the 14 contrast values not last, whole numbers written with a point.
- A later change of a look value goes through the model first, then resets the literal and repeats rows 11 … 14, the
  export and rows 23 … 28.
- Digests are compared in `#if DEBUG` only. The five scene digests of R03-G22-04 are not pinned again. PNG digests are
  printed and stored in `SHA256SUMS`, not asserted.

### Fixtures (deterministic; no seed is needed because nothing is random)

No fixture file. A drawn scene is the text `<level id> <start or target or edit n or setting> <tier> <beat>
<frame>/<N>`. Levels, targets, witness edits, palettes and varieties come from the public curriculum loader (resource
SHA-256 `b64e96b9…`); the rules-bound and small levels from `MO/SceneTests/MoireObservatorySceneFixtures.swift`, which
only the scene tests can see; parity cells are formulas of (x, y).

| Case | Palette | What it shows |
|---|---|---|
| mo-001 target (still) | dusk | two lattices, four stars; pools only under the stars |
| mo-021 target (still) | deepfield | three layers, a hand on each offset dial |
| mo-041 target (still) | aurora | three layers told apart by glyph and height; a locked one |
| mo-061 target (still) | aurora | stars before a dense lattice; three kinds of light over one beat of 237 frames |
| mo-081 target (still) | aurora | the densest sky: caps of 11 or 12 pixels; also with increased contrast and at tier 3 |
| mo-082 target | deepfield | least caps, 10 and 6 pixels; the rules widen; counterexample 2 |
| mo-066 target, and one dial one step off | ember | six crossings that are no pools; counterexample 1; the fifth palette |
| mo-004 start | deepfield | strays only |
| mo-019 at `2/1,0/0` | nebula | too many strays, the diamond |
| mo-061 at `0/0,0/0,6/2` | aurora | a forbidden star and the four-cornered hoop |
| mo-001 edit 1, a given N of 22, 180 frames from 23 drawn | dusk | the fastest alternation (its own pace gives N = 23) |
| mo-010 edit 2 | aurora | the largest change of a region, 0.2201 |
| the rules bound (`full`) | deepfield, neutral variety | 72 stars; every code; 38,257 vertices |

- **End-to-end scenario:** the stored edits of each still level, played as `setChange` frames of the level's own N,
  forward and once backward → codes and part states → lit frame → PNG digest equal to that of the target drawn fresh, on
  iOS 27.2 (`changesAreMirrored`, `fiveStills`).

### Lessons carried (applied up front)

- **The glow band was predicted 1.2 to 3 times too bright** by the rasters of two siblings. The band is judged at 1,024
  px. Below 0.02 it is a failed attempt on record and goes to the lead (R10); no level is raised.
- **Masks need depth.** `ProjectedCoverage` has no depth test: class masks come from the CPU footprint (P4).
- **`ProjectedCoverage.glowBand` leaves out every pixel of its `parts`:** target caps are the `source`, stars and
  verdict the `parts`.
- **A refused part's state is written in its own draw,** never for its kind; the reason lists every failing part.
- **Flattening turns the rear half of a ball away.** The winding after the vertex rule is checked by
  `verticesMatchTheTwin`, not by eye.
- `compare_stills.py` skips a missing `SHA256SUMS` silently: the `SHA256SUMS: ok (5 stills)` line is required.

## Phase 1: Setup (lead)

- [ ] T-R03G2205-001 (lead) Baselines, before any edit.
  - Files: none in the repository; `.build/r03g2205-mo-api-before.txt` (not committed).
  - Work: read `git log --format=%h -1 -- Packages/ExperiencesRound03/MoireObservatory docs/apps/moire-observatory` and
    fix `<base>`; read `git status` and the ledger state of R03-G17-05, R03-G19-05, R03-G20-05 and R03-G21-05.
  - Expected: row 1 prints nothing. Row 2 prints 60 of 60 checks, the look digest of the RECORD rule and the prediction
    digest `1c8d09237144350551c5c90a7f3080f33d8a21ae9ba1230c19c6ac7db34dc1d4`; another digest stops the gate. Row 3: 289
    public declarations, 0 undocumented. Row 6: four lines. Row 7: exactly `GLSLTokenizer.swift` and `GridScene.swift`;
    a look among them reopens FR-R03G2205-012.
  - Check: `baseline` (row 1), `model` (row 2), `documented-decls-before` (row 3), `adopted-present` (row 6),
    `line-rule-callers` (row 7).
  - Requirements: FR-R03G2205-011, FR-R03G2205-012; SC-R03G2205-008.
  - Depends on: none.
- [ ] T-R03G2205-002 (lead) Make the copy check and freeze every name that crosses two agents.
  - Files: `research.md`, `plan.md`, `contracts/look.md`, `contracts/shaders.md`, `quickstart.md`, `spec.md` of the spec
    directory.
  - Work: compare line rule, codes, fringe, twin and shader functions of the contracts with every committed look of
    round three, and with the drafts of the open siblings, and write the result into research.md as D10 (P3). The
    analyze step has put blocks B1 … B8 and the rows of §Corrections to the documents into the documents; check them
    against HEAD again. From here on the lead alone changes a name and tells every agent.
  - Expected: one lift, the window share, done elsewhere; the pixel-width line has one caller. A grep finds a
    declaration for every type, member and seam that a second agent uses. No look value changes.
  - Check: none of its own; `docs` (row 34) reads the documents at T-043.
  - Requirements: FR-R03G2205-008, FR-R03G2205-009, FR-R03G2205-012.
  - Depends on: T-R03G2205-001.
- [ ] T-R03G2205-003 (lead) Write the four agent briefs.
  - Files: none in the repository (`<scratch>`).
  - Work: per agent its files, contracts, data-model rows, research sections, fixtures, §Rules for every file, the grep
    texts, the model's output and the hand-over folder.
  - Expected: no file stands in two briefs. A and B know look.md, C and D both contracts; nobody waits for another
    agent's file.
  - Check: none; the briefs are read against §Ownership.
  - Requirements: FR-R03G2205-001 … FR-R03G2205-012.
  - Depends on: T-R03G2205-002.

## Phase 2: Foundational (drafts that every story uses)

- [ ] T-R03G2205-004 [P] (agent B) Tests of variety, lengths and codes.
  - Files: `MO/SceneTests/MoireObservatoryLookTests.swift` (scratch).
  - Work: `varietyIsCheckedAndNeutralByDefault` (each value at, below and above its bounds, named `variety.<name>`; a
    missing entry and a refused value give 1, 1, 1; an unknown palette name is deepfield; the 100 stored entries are
    accepted); `changeAndBeatFollowThePace` (N 22 … 27 in 21, 28, 16, 15, 18 and 2 levels; 18 at 18 ÷ 1.1; 0 stays 0;
    periods 218 … 267); `codesCoverEveryPart` (every vertex of the 200 start and target scenes on detail rows 0 … 3 and
    of the rules bound decodes to its shape; every code of the contract's table occurs; a part with one vertex too many
    throws `.codes(part:)`; frame and verdict return their own mesh; `kept` empty puts every star on 4 … 7).
  - Expected: 3 tests; palette counts 18, 21, 21, 19 and 21 in encoding order; largest code 16, below 64.
  - Check: `host-look` (row 11), read at T-033.
  - Requirements: FR-R03G2205-002, FR-R03G2205-007, FR-R03G2205-008, FR-R03G2205-010, FR-R03G2205-011; E5, E6, E17,
    E19.
  - Depends on: T-R03G2205-003.
- [ ] T-R03G2205-005 [P] (agent A) Error, palettes, variety, levels and the look's stored fields.
  - Files: `MO/Scene/MoireObservatoryLook.swift` (scratch).
  - Work: `MoireLookError` with reason code `r3-g22.look`; `MoirePalette` ("encoding order; an unknown name is
    deepfield"); `MoireVariety` ("0.8 … 1.2, 0.85 … 1.15, 0.9 … 1.1; neutral (1, 1, 1)"); `MoireLevels` ("the 14 values
    that increased contrast replaces"); `MoireLook` ("tier, light, two `MoireLevels`, 18 single fields, 5 palettes, 5
    backdrops, glow"); `levels`, `colours`, `backdrop` (black with increased contrast), `changeLength`, `beatPeriod`.
  - Expected: `Palette`, `RadialGradient`, `LitLight` and `GlowSetting` are the shared types; no colour code of its own.
    Initialisers and field names are those of block B1.
  - Check: `host-look` (row 11), read at T-033.
  - Requirements: FR-R03G2205-002, FR-R03G2205-007, FR-R03G2205-010.
  - Depends on: T-R03G2205-003.
- [ ] T-R03G2205-006 (agent A) The twin's constants, sizes, view and input value.
  - Files: `MO/Scene/MoireShading.swift` (scratch).
  - Work: the 5 colours and 22 numbers of data-model.md §Canonical encoding as public statics and the list `constants`;
    the sizes that are not encoded, given out for the GLSL writer in the other module; `MoireView`; `MoireShadeInputs`
    (block B2).
  - Expected: a size of the scene is read from `MoireObservatorySceneCompiler`, whose own statics are internal, and not
    written a second time; only the edge radii, `ballInset` and the half cell are literals. The constants line has 38
    values with its first word.
  - Check: `mo-no-lamp-copy` (row 18), run at T-034.
  - Requirements: FR-R03G2205-001, FR-R03G2205-003, FR-R03G2205-009.
  - Depends on: T-R03G2205-005.
- [ ] T-R03G2205-007 (agent A) Programs, runs, coded copies and the stars that stay.
  - Files: `MO/Scene/MoirePartCodes.swift` (scratch).
  - Work: `MoireProgram` ("raw values equal `MO_PROGRAM`"); `runs`, `coded` ("codes at scale 64; run totals equal the
    part's vertex count"), `kept(level:lower:upper:)` and `changingStars(_:)` (block B3), through `VertexCode` and
    `Mesh.subMesh`. Merge orders of the compiler: board, console, foot; targets before forbidden marks; field row by
    row; all bars, the beads, the tag; rotation ring, needle, offset ring, glyph, lock mark; per star mast then cap;
    pips then diamond.
  - Expected: a `VertexCodeError` is mapped to `.codes(part:)` with a plain `catch`; a star of `kept` has the codes 0 …
    3, any other 4 … 7.
  - Check: `host-look` (row 11), read at T-033.
  - Requirements: FR-R03G2205-005, FR-R03G2205-008.
  - Depends on: T-R03G2205-006.
- [ ] T-R03G2205-008 [P] (agent B) The CPU footprint with a depth test (P4).
  - Files: `MO/Scene/MoireFootprint.swift` (scratch).
  - Work: block B6: per pixel centre the front opaque shape with its class, shape number, position and normal; shapes
    are the coded parts after `MoireShading.moved`; an optional list of pixel boxes limits the work. In the form of
    `TimeglassFootprint` (R03-G19-05). Rows top down, like `StillImage`.
  - Expected: internal and under the test flag, so a Release build has no trace of it; bars and balls are left to the
    per-pixel rule; a triangle that joins two codes is refused. It knows no expected number.
  - Check: `release-build` (row 32), run at T-041.
  - Requirements: FR-R03G2205-005, FR-R03G2205-009.
  - Depends on: T-R03G2205-003.
- [ ] T-R03G2205-009 [P] (agent C) The shader frame and the drawing's body.
  - Files: `MO/Experience/MoireObservatoryShaders.swift`, `MO/Experience/MoireObservatoryLitDrawing.swift` (scratch).
  - Work: one fragment text with `#define MO_PROGRAM`, constants through `GLSLLiteral`, the ten entries of
    `LitProgramSource.table`, the writers of block B7; the drawing on `LitPartDrawing`, `LitDrawingLifecycle`,
    `LitPartRenderScene` and `CodedPartCache` in the form of `PendulumTimeglassLitDrawing`, with `MoireDrawKey` and the
    authored camera for the aspect as nil (block B8).
  - Expected: no function reads a uniform that its program does not declare; the sky's half sizes are `u_grid`; no
    blend, cull, sort or lifecycle code of its own; `translucentClasses` is `[8]`; the depth mask is off for the
    backdrop only.
  - Check: `mo-no-vc-copy` (row 17), `mo-no-own-pass` (row 19), run at T-035.
  - Requirements: FR-R03G2205-001, FR-R03G2205-008, FR-R03G2205-011.
  - Depends on: T-R03G2205-003.
- [ ] T-R03G2205-010 [P] (agent D) The parity harness and the uniform counts.
  - Files: `MO/ExperienceTests/MoireObservatoryLookParityTests.swift` (scratch).
  - Work: one 64 × 64 cell harness on `ParityRun` that writes a program's uniforms from a `MoirePartState` and its
    vertices from the cell; `uniformVectorsFit`: `PROBE uniform-vectors <program> <count>` for the ten programs.
  - Expected: at most 20, 8, 11, 8, 12, 14, 8, 10, 15 and 5 vectors without `u_mvp` for programs 0 … 9, all below 32; 1
    test.
  - Check: `sim-27-look-x` (row 24), read at T-037.
  - Requirements: FR-R03G2205-008, FR-R03G2205-009; SC-R03G2205-006.
  - Depends on: T-R03G2205-003.

**Checkpoint:** types, codes, constants, footprint and shader frame are drafted; the stories fill them.

## Phase 3: US1 — The hidden stars can be found in every level (P1) — first visible slice

**Goal**: every class has its light; caps, masts and rods follow the visibility rule.
**Independent test**: the rule holds for 333 of 333 witness settings on the twin and for seven scenes on the simulator.

- [ ] T-R03G2205-011 [P] [US1] (agent B) The visibility tests (counterexample 2) and the class light.
  - Files: `MO/SceneTests/MoireObservatoryLookTests.swift` (scratch).
  - Work: one sweep per process in a `static let`: each of the 333 settings once per tier 0 and 3 at 256 × 256 in the
    authored view, only boxes around the caps with a margin of 3 pixels, shaded for both contrast modes at shine 1 and
    the lowest breath. The tests: `everyStarIsFound` (points 1 … 5 of the rule; neighbouring caps at least 0.20 apart),
    `drawnIsNotSeen` (mo-082 and mo-081 without the size rule fail), `forbiddenStarsStandClearOfTheConsole` (the 8
    levels of research D3, one lit setting each), `lightFollowsMeaning` (the class order of data-model.md §Light at
    rest), `everyClassHasItsLight` (24 classes against literals of the model, a zero-length normal, five palettes).
  - Expected: 882 stars; least pixels 10, 6 and 21 for star, stray and fault; least contrast 3.088, 2.238 and 1.429,
    with increased contrast 4.825, 3.548 and 1.935; 0 wrong counts; beside a rod 68 stars at least 2.206 and 15 strays
    at least 1.343; a used pip at least 2.4 times a free one; no channel above 1; no NaN; 5 tests.
  - Check: `host-look` (row 11), read at T-033.
  - Requirements: FR-R03G2205-001, FR-R03G2205-002, FR-R03G2205-005, FR-R03G2205-006; SC-R03G2205-001; US1-1 … US1-3;
    E3, E4, E13.
  - Depends on: T-R03G2205-004, T-R03G2205-008.
- [ ] T-R03G2205-012 [US1] (agent A) Surface classes, cap sizes, breath and shine.
  - Files: `MO/Scene/MoireShading.swift` (scratch).
  - Work: `MoireSurface` ("24 classes; the backdrop is a function of its own"); `surface(kind:code:…)`, `colour`, one
    row of the spec's surface table per class, `backdropColour`, `encoded`, `capRadius`, `breath`, `shine`; a class with
    a set level multiplies its level by the share, a capped class its cap.
  - Expected: every shared term is a call (`LitShading`, `GlassShading.tint`, `TravellingWave.gain`); red only for
    forbidden marks and stars, the four-cornered hoop and the diamond; an uncoded part has the class of the contract's
    last column.
  - Check: `mo-no-lamp-copy` (row 18), run at T-034.
  - Requirements: FR-R03G2205-001, FR-R03G2205-002, FR-R03G2205-005, FR-R03G2205-006, FR-R03G2205-009.
  - Depends on: T-R03G2205-007.
- [ ] T-R03G2205-013 [US1] (agent C) The programs of frame, marks, field, stars, tally, verdict and backdrop.
  - Files: `MO/Experience/MoireObservatoryShaders.swift`, `MO/Experience/MoireObservatoryLitDrawing.swift` (scratch).
  - Work: programs 1, 2, 3, 5, 6, 7 and 9 of contracts/shaders.md: the surface rows with R1 and R2, the star vertex rule
    (mast and cap about the centre from `round`), the hoop's centre and share, `RadialBackdropFrame`.
  - Expected: the free pip is capped at sectorLow, the used one at consoleCap; rods never change their size; the field
    cap grows with (code ÷ n)²; `highp` in both stages.
  - Check: `mo-no-vc-copy` (row 17), run at T-035.
  - Requirements: FR-R03G2205-001, FR-R03G2205-002, FR-R03G2205-005, FR-R03G2205-006.
  - Depends on: T-R03G2205-009.
- [ ] T-R03G2205-014 [US1] (agent D) Parity of the classes, the composite, stars on screen and the glow band.
  - Files: `MO/ExperienceTests/MoireObservatoryLookParityTests.swift`,
    `MO/ExperienceTests/MoireObservatoryLitStillTests.swift` (scratch).
  - Work: `surfacesMatchTheTwin`: 31 grids (24 classes, edge opacity, fringe, five backdrops), the worst value printed
    per grid, zero-length normals and board points off the front face and off the sky's cells included, both contrast
    modes; `compositeMatchesTheTwin`: mo-041's target through the drawing's own route, gratings blended;
    `starsAreFoundOnScreen`: the rule on the five targets, mo-082's target and mo-004's start, before the glow, classes
    told apart by the footprint; `glowBand`: five targets at 1,024 px, tiers 0 and 3, `PROBE glow-band` lines.
  - Expected: at most 2/255 per channel; caps of at least 8 and 5 pixels, contrasts at least 3.0 and 1.8; band at least
    0.02 at tier 0 (0.0498, 0.0473, 0.0463, 0.0457 and 0.0364 predicted) and below 0.005 at tier 3; one host at a time;
    0 leaked objects; 4 tests.
  - Check: `sim-27-look-x` (row 24), read at T-037; `stills-27-x` (row 26), read at T-039.
  - Requirements: FR-R03G2205-001, FR-R03G2205-005, FR-R03G2205-009, FR-R03G2205-010; SC-R03G2205-001,
    SC-R03G2205-006; US1-1, US1-2; E2, E7, E13.
  - Depends on: T-R03G2205-010.

**Checkpoint:** a sky whose stars stand out is drafted with its twin; nothing is installed yet.

## Phase 4: US2 — The moiré carries the clue (P1)

**Goal**: bands of light on the board, full only under the stars, none with increased contrast.
**Independent test**: weight 1 exactly at 510 stars over 200 scenes; nothing above 0.487 near another point.

- [ ] T-R03G2205-015 [P] [US2] (agent B) The fringe tests (counterexample 1).
  - Files: `MO/SceneTests/MoireObservatoryLookTests.swift` (scratch).
  - Work: `fringeIsOneExactlyAtTheStars`: 200 scenes, every whole point of the board, the ring one step outside the sky
    included; `fringeStaysLowElsewhere`: 16 places per unit over the whole board and all crossings of the 5 targets and
    16 starts that have them; `crossingsAreNoPools`: mo-066's six, beside the plain product, and the luminance bound of
    the board at `fringeGlow` 0.8, 1.0 and 1.2.
  - Expected: 510 of 510 within 1e-9 and no other point (33 starts have none); at most 0.487 (0.4648, M), crossings at
    most 0.25, 0 beyond the sky's cells; the plain product is 1 at the six; board at most 0.16; 3 tests.
  - Check: `host-look` (row 11), read at T-033.
  - Requirements: FR-R03G2205-004; SC-R03G2205-002; US2-1 … US2-3; E1, E2, E5.
  - Depends on: T-R03G2205-011.
- [ ] T-R03G2205-016 [US2] (agent A) Phases, product and fringe weight.
  - Files: `MO/Scene/MoireShading.swift` (scratch).
  - Work: `phases(level:setting:)` ("per layer a, b, o, p; (0, 0, 0, 1) past n"), `product`, `fringe` with the window of
    `windowInner` and `windowOuter` through the shared smoothstep (`ClueReference.smoothstep`, VisualCoreParameters).
  - Expected: phases reduced with floor before the cosine; 0 outside −0.5 … W − 0.5 and −0.5 … H − 0.5; no star, count
    or verdict is read from it.
  - Check: `host-look` (row 11), read at T-033.
  - Requirements: FR-R03G2205-004, FR-R03G2205-008, FR-R03G2205-009.
  - Depends on: T-R03G2205-012.
- [ ] T-R03G2205-017 [US2] (agent C) The board program.
  - Files: `MO/Experience/MoireObservatoryShaders.swift` (scratch).
  - Work: program 0: `mo_product`, `mo_fringe` and the board row with front face, sky cells, `u_mix` and the two layer
    arrays, padded with `UniformArrayPadding`.
  - Expected: at rest the lower term is skipped (8 cosines a pixel); constant loop bounds; the fringe level 0 of
    increased contrast leaves the board's own light.
  - Check: `mo-no-derivatives` (row 21), run at T-035.
  - Requirements: FR-R03G2205-004, FR-R03G2205-009.
  - Depends on: T-R03G2205-013.
- [ ] T-R03G2205-018 [US2] (agent D) The scenes that are drawn and not stored.
  - Files: `MO/ExperienceTests/MoireObservatoryLitStillTests.swift` (scratch).
  - Work: `drawnChecks`: mo-066's target and the same sky with one dial one step off, mo-061 at `0/0,0/0,6/2`, mo-019 at
    `2/1,0/0`, mo-010's edit 2 at one middle frame and mo-001's edit at another; `PROBE drawn <scene> <digest>`; the
    pictures go beside the stills under names of their own when the write switch is set.
  - Expected: mo-066 shows seven bright groups and no more; the forbidden cube is below 0.27 and does not glow; the
    diamond and the four-cornered hoop are red; 1 test.
  - Check: `stills-27-x` (row 26), read at T-039.
  - Requirements: FR-R03G2205-004 … FR-R03G2205-006; US2-2; E3.
  - Depends on: T-R03G2205-014.

**Checkpoint:** the board points at the stars and at nothing else.

## Phase 5: US3 — Thin lines stay calm at every size (P1)

**Goal**: bars, rings, masts and balls keep a least width in pixels, dim when widened, and have soft edges.
**Independent test**: the light of a line varies by at most 10 % over 64 positions, on the simulator by at most 12 %.

- [ ] T-R03G2205-019 [P] [US3] (agent B) The line tests (counterexample 3).
  - Files: `MO/SceneTests/MoireObservatoryLookTests.swift` (scratch).
  - Work: `lineLightIsSteady` (widths 0.55, 0.75, 1.0 and 1.33 pixels, directions 90°, 63.4°, 45° and 26.6°, 64
    positions; fade and middle opacity without a jump over a growing distance), `aHardLineComesAndGoes` (the same sweep
    with a hard edge), `barsAreWidenedOnlyWhenThin` (909 bars of the 100 targets at 256 × 256, 390 × 844 and 1,170 ×
    2,532; ring, mast and ball rules at the same sizes; an edge-on plane; the widened ball mesh on 4 rows).
  - Expected: at most 10 % (8.95 %, M); the hard edge gives 0 and 1; 761, 423 and 0 bars widened, 1, 0 and 0 at the
    limit; a wide bar keeps 0.09; middle opacity never below 0.51; every ball mesh holds the disc r + g ÷ 2; an edge-on
    bar at most 0.30; 3 tests.
  - Check: `host-look` (row 11), read at T-033.
  - Requirements: FR-R03G2205-003; SC-R03G2205-003; US3-1 … US3-3; E11, E12.
  - Depends on: T-R03G2205-015.
- [ ] T-R03G2205-020 [US3] (agent A) The line rule and the vertex rules at rest.
  - Files: `MO/Scene/MoireLineRule.swift`, `MO/Scene/MoireShading.swift` (scratch).
  - Work: `MoireLineRule` ("plain numbers, no game type"); in `MoireShading` `moved` with the rules of
    contracts/shaders.md §Vertex rules for marks, masts, caps, bars and balls, `lineValues` (the twin of `v_line`) and
    `gratingOpacity` (block B5).
  - Expected: |det J| held above 1e-9; a ring grows inward only, to at most 0.16; a cap grows in the plane of the sky; a
    ball is flattened to the front plane of its bars and placed 1 ÷ 0.84 farther out; a tag does not move.
  - Check: `host-look` (row 11), read at T-033.
  - Requirements: FR-R03G2205-003, FR-R03G2205-005, FR-R03G2205-009.
  - Depends on: T-R03G2205-016.
- [ ] T-R03G2205-021 [US3] (agent C) `mo_vertex` for marks and gratings, and the translucent grating.
  - Files: `MO/Experience/MoireObservatoryShaders.swift`, `MO/Experience/MoireObservatoryLitDrawing.swift` (scratch).
  - Work: `mo_unitsPerPixel` and `mo_vertex` for programs 2 and 8, `mo_edge`, the fragment of program 8 with bar, ball
    and tag; `u_view` in pixels from the render context; the gratings handed over in the order of
    `MoirePartCodes.gratingOrder`.
  - Expected: `round` is floor(x + 0.5) after the sky offset is added; output (encoded · opacity, opacity) after fit and
    encode; no `discard`; no screen derivative; a new order only when the eye crosses the planes.
  - Check: `mo-no-derivatives` (row 21), `mo-no-own-sort-or-ease` (row 20), run at T-035.
  - Requirements: FR-R03G2205-003, FR-R03G2205-009.
  - Depends on: T-R03G2205-017.
- [ ] T-R03G2205-022 [US3] (agent D) Moved vertices and the calm line on the simulator.
  - Files: `MO/ExperienceTests/MoireObservatoryLookParityTests.swift` (scratch).
  - Work: `verticesMatchTheTwin`: marks, tooth, mast, three caps, bar, ball, one turned and one slid grating of mo-082
    at 256 × 256 and 1,024 × 1,024, projected and compared with `moved`; the winding of a flattened ball;
    `lineStaysCalm`: a grating at 0.55 px, 16 shifts of 1/16 px, summed encoded light, a hard edge as the control.
  - Expected: within 0.5 px; at most 12 %; the front half of a ball faces the viewer; 2 tests.
  - Check: `sim-27-look-x` (row 24), read at T-037.
  - Requirements: FR-R03G2205-003, FR-R03G2205-009; SC-R03G2205-003, SC-R03G2205-006; US3-1.
  - Depends on: T-R03G2205-018.

**Checkpoint:** a line is calm at 0.55 pixels, on the twin and in the shader.

## Phase 6: US4 — Dials and changes read without colour (P1)

**Goal**: a hand on every offset dial; the lattice turns or slides, stars wait for it, and an undo plays it backward.
**Independent test**: 391 witness edits at N 22 … 27 give 59,823 mirrored frames with equal bits.

- [ ] T-R03G2205-023 [P] [US4] (agent B) The tests of tooth and change.
  - Files: `MO/SceneTests/MoireObservatoryLookTests.swift` (scratch).
  - Work: `toothMarksTheOffset` (every offset dial of the 200 scenes by `moved`: one sector reaches 0.14 P, its length,
    light on the front face, points on 390 × 844), `editsAreMirrored` (every edit, N 22 … 27, all fields of
    `MoireChangeFrame` and of the part states of both sides; lengths 17 and 61 give nil; no edit touches a locked
    layer), `starsWaitForTheLattice` (what comes, goes and stays; a verdict that stays), `onlyOneLayerMoves` (nil for
    two layers, equal settings and another level; a 90° turn stays +90°; half a period goes to the higher offset; the
    draw order from both sides of the planes), `gratingsStayParallel`.
  - Expected: tooth at least 1.6 times as long (1.616, M), 2.4 times as light, 3.65 points; 59,823 of 59,823 bit-equal;
    204 turns and 187 slides; 674 come, 420 go, 80 stay; none drawn at p ≤ 0.6 or p ≥ 0.4; 256 verdicts stay; angles
    within 1e-12; 5 tests.
  - Check: `host-look` (row 11), read at T-033.
  - Requirements: FR-R03G2205-006 … FR-R03G2205-008; SC-R03G2205-004, SC-R03G2205-005; US4-1 … US4-3; E5, E7 … E11.
  - Depends on: T-R03G2205-019.
- [ ] T-R03G2205-024 [US4] (agent A) The change, the part state, the draw order and the moving rules.
  - Files: `MO/Scene/MoirePartCodes.swift`, `MO/Scene/MoireShading.swift` (scratch).
  - Work: `MoireChange` ("exactly one layer differs in exactly one of rotation and offset"), `MoireChangeFrame` ("the
    same bits for a frame and its mirror") through `TickBlend` and `windowShare`; `MoirePartState` and
    `gratingOrder(level:eye:change:)` through `SphereFraming.farToNear` (block B4); in `moved` the tooth, the motion c′,
    m′ of a grating and the shares of stars and hoops.
  - Expected: uniforms are made from lower to upper, never from old to new; an unchanged verdict has share 1; the
    changing layer is drawn lower then upper at one place; the upper grating owns the tag; a star whose share is below
    `leastShare` is not drawn.
  - Check: `mo-no-own-sort-or-ease` (row 20), run at T-035.
  - Requirements: FR-R03G2205-005 … FR-R03G2205-009.
  - Depends on: T-R03G2205-020.
- [ ] T-R03G2205-025 [US4] (agent C) The dial program, the motion and the part list of a change.
  - Files: `MO/Experience/MoireObservatoryShaders.swift`, `MO/Experience/MoireObservatoryLitDrawing.swift` (scratch).
  - Work: program 4 with the tooth; turn, slide and weight in `mo_vertex`; `setChange` and `update`; the part list of
    contracts/shaders.md §Lit drawing (stars, verdict and the changed grating twice, lower stars from
    `changingStars`); the new snapshot alone at p = 1.
  - Expected: a frame of a change writes uniforms only: no new part, renderer or coding between frame 1 and N − 1; at
    most 16 draws at rest and 19 in a change; a nil change or frame cuts to `to`; dials, field and tally are new at
    frame 0.
  - Check: `mo-no-own-sort-or-ease` (row 20), run at T-035.
  - Requirements: FR-R03G2205-006 … FR-R03G2205-008.
  - Depends on: T-R03G2205-021.
- [ ] T-R03G2205-026 [US4] (agent D) Mirrored pictures, flashes of an alternation and of cuts.
  - Files: `MO/ExperienceTests/MoireObservatoryLitSafetyTests.swift` (scratch).
  - Work: `changesAreMirrored`: one turn and one slide, three frames each, with the settled-parts seam (R4); without it
    frame 0 shows dials, field and tally of the end setting; frame N equals the end setting drawn fresh; a new edit from
    that end starts there; no part is built between the frames. `editsDoNotFlash`: mo-001 with a given N of 22, 128 ×
    128, 180 frames from the 23 distinct ones, every 60-frame window. `cutsTenFramesApart`: two settings of mo-010.
  - Expected: byte-equal pairs; at most 3 flashes (1 and 3 predicted); the largest region change of the alternation at
    least 0.1 (0.1281, M); 3 tests.
  - Check: `sim-27-safety-x` (row 25), read at T-038.
  - Requirements: FR-R03G2205-007, FR-R03G2205-010; SC-R03G2205-005, SC-R03G2205-007; US4-2, US4-3; E12, E20.
  - Depends on: T-R03G2205-022.

**Checkpoint:** cause comes before effect, and an undo is the same film backward.

## Phase 7: US5 — Safe, adaptive and the same everywhere (P2)

**Goal**: four tiers with one digest, accessibility inputs, a fallback, no leak, five stored stills.
**Independent test**: the digest equals the model's on host and iOS 27.2; no 60-frame window holds four flashes.

- [ ] T-R03G2205-027 [P] [US5] (agent B) The tests of table, refusals, governor and play, and the pin suite.
  - Files: `MO/SceneTests/MoireObservatoryLookTests.swift` (scratch).
  - Work: `encodingHasTheContractsFields`, `standardTableIsLegalAndMatchesTheSceneTiers`, `refusalsNameTheFirstField`
    (the 22 bad looks of the model's `BAD`, each through `MoireLook.init`; one of them with two faults names the first),
    `governorStepsDownTheTable`, `looksNeverTouchThePlay` (play fingerprint and the five scene digests before and after
    coding, look and change); `MoireObservatoryLookPinTests.pinnedLookDigest` with the literal "RECORD" in `#if DEBUG`.
  - Expected: 6 lines with 2, 38, 179, 179, 179 and 175 values; only shimmer and glow differ between tiers; the 22 names
    in the model's order; 30 frames over budget give one step; 5 tests and 1.
  - Check: `host-look` (row 11), `host-look-pin` (row 13), read at T-033 and T-034.
  - Requirements: FR-R03G2205-005, FR-R03G2205-010, FR-R03G2205-011; SC-R03G2205-008; US5-2, US5-3.
  - Depends on: T-R03G2205-023.
- [ ] T-R03G2205-028 [P] [US5] (lead) The probe.
  - Files: `MO/SceneTests/MoireObservatoryLookProbeTests.swift` (scratch).
  - Work: prints the eight lines of contracts/look.md §Expected probe lines from the public twin and B's footprint, for
    tier 0; asserts nothing.
  - Expected: 1 test; the eight lines, compared by reading with the model's.
  - Check: `probe` (row 9), run at T-033.
  - Requirements: FR-R03G2205-009; SC-R03G2205-001 … SC-R03G2205-005.
  - Depends on: T-R03G2205-003.
- [ ] T-R03G2205-029 [US5] (agent A) The checked look, the table, its encoding and its governor.
  - Files: `MO/Scene/MoireObservatoryLook.swift` (scratch).
  - Work: `MoireLook.init` with the refusal order of contracts/look.md through `FieldRangeCheck`; `MoireLookTable`
    ("count equals `MoireSceneDetail.table.count`"), `standard`, `lines`, `encoded`, `digest`, `governor`, `glowGraph`,
    by data-model.md §Canonical encoding.
  - Expected: the first bad field is named, `hi.` for the second mode; whole numbers without a point; all palettes, then
    all backdrops; the 14 contrast values last.
  - Check: `host-look` (row 11), read at T-033.
  - Requirements: FR-R03G2205-005, FR-R03G2205-010, FR-R03G2205-011.
  - Depends on: T-R03G2205-024.
- [ ] T-R03G2205-030 [US5] (agent C) Accessibility inputs, fallback, lifecycle, glow and seams.
  - Files: `MO/Experience/MoireObservatoryLitDrawing.swift` (scratch).
  - Work: `setReduceMotion`, `setReduceFlashing`, `setIncreasedContrast`, `setLook`, `releaseGPU`, `unlitDrawing`,
    `effectScene`, `glow(of:)`; the three reasons; the two seams of block B8 beside the shared ones.
  - Expected: Reduce Motion holds the beat at 0 and cuts; a tier step ends a running change on its `to`; a refused
    setting at either end keeps the picture; the flat drawing gets the `to` snapshot; no GL call outside setup, render
    and release.
  - Check: `mo-no-own-pass` (row 19), run at T-035.
  - Requirements: FR-R03G2205-007, FR-R03G2205-010, FR-R03G2205-011.
  - Depends on: T-R03G2205-025.
- [ ] T-R03G2205-031 [US5] (agent D) Beat, reduced modes, failures and leaks.
  - Files: `MO/ExperienceTests/MoireObservatoryLitSafetyTests.swift` (scratch).
  - Work: `beatDoesNotFlash` (mo-061, every 6th frame of 237, windows of 10 samples), `reduceFlashingHalves`,
    `reduceMotionHolds` (two indices byte-equal; a change cuts to its `to`, for an undo and for a tier step too),
    `brokenShaderFallsBack` (setup and build failure, also during a change), `badInputKeepsThePicture` (a refused
    setting at either end; a refused look; a part without codes stays whole, dim and named), `nothingLeaks` (loss,
    resize, memory warning, teardown; the play fingerprint).
  - Expected: 0 flashes over the beat (largest change 0.0108, M); 0.3 … 0.7 of the gain; the fallback reason; the
    picture byte-equal after a refusal; 0 objects; 6 tests.
  - Check: `sim-27-safety-x` (row 25), read at T-038.
  - Requirements: FR-R03G2205-007, FR-R03G2205-010, FR-R03G2205-011; SC-R03G2205-007, SC-R03G2205-008; US5-1; E14 …
    E18.
  - Depends on: T-R03G2205-026.
- [ ] T-R03G2205-032 [US5] (agent D) Five stills and the weakest tier.
  - Files: `MO/ExperienceTests/MoireObservatoryLitStillTests.swift` (scratch).
  - Work: `fiveStills`: the targets at 256 × 256, tier 0, beat 0, through `StillProbe`, written only under the write
    switch; the frame after the stored edits equals the frame of the target drawn fresh; `tiersKeepEveryClue`: mo-081 at
    tier 3 and with increased contrast.
  - Expected: five `PROBE` digests; no byte difference after the replay; the visibility rule at tier 3 and its bounds
    4.5 and 3.0 with increased contrast; no fringe and a black backdrop there; 2 tests.
  - Check: `stills-27-x` (row 26), read at T-039.
  - Requirements: FR-R03G2205-004, FR-R03G2205-005, FR-R03G2205-010, FR-R03G2205-011; SC-R03G2205-001, SC-R03G2205-008;
    US5-2, US5-3.
  - Depends on: T-R03G2205-031.

**Checkpoint:** all drafts are complete: 24 look tests, 1 pin, 1 probe on the host; 5, 9 and 5 on the simulator.

## Phase 8: Install and evidence (lead)

- [ ] T-R03G2205-033 (lead) Manifest step 1, A's and B's files and the probe; two agreeing runs.
  - Files: `Packages/ExperiencesRound03/Package.swift`; the four files of A, the two of B, the probe.
  - Work: row 4 first; with exit 1 nothing is installed. Then `MoireObservatoryScene` gains VisualCoreShaderSource,
    EffectsGraph, Parameters and Diagnostics, and `MoireObservatorySceneTests` the same four and VisualCoreTestSupport.
    Compare every literal of the tests with the model before the first run.
  - Expected: row 4 one line. Row 9: 1 test and the eight lines. Rows 11 and 12: 25 tests each (24 and the probe) and
    the same digest, the predicted one. The new tests take at most 30 s, read from the log.
  - Check: `window-present` (row 4), `host-build` (row 8), `probe` (row 9), `host-look` (row 11), `host-look-a2` (row
    12).
  - Requirements: FR-R03G2205-001 … FR-R03G2205-010; SC-R03G2205-001 … SC-R03G2205-005, SC-R03G2205-008.
  - Depends on: T-R03G2205-027 … T-R03G2205-029; **`TickBlend.windowShare` in HEAD (T-R03G2005-010)**.
- [ ] T-R03G2205-034 (lead) Pin the look digest, prove the scene unchanged, commit once.
  - Files: `MO/SceneTests/MoireObservatoryLookTests.swift` (the literal).
  - Work: write the agreed digest; rows 13 … 16 and 18; one commit of `Package.swift`, the seven files and the records.
  - Expected: 1 test; then 67 tests (41 of R03-G22-04, 24, 1 and 1); lines 70 … 74 and the scene sources unchanged. No
    commit holds "RECORD". The pre-push scan is read, then push.
  - Check: `host-look-pin` (row 13), `host-look-all` (row 14), `mo-scene-pins` (row 15), `scene-sources-unchanged` (row
    16), `mo-no-lamp-copy` (row 18).
  - Requirements: FR-R03G2205-010 … FR-R03G2205-012; SC-R03G2205-008.
  - Depends on: T-R03G2205-033.
- [ ] T-R03G2205-035 (lead) Manifest step 2, C's and D's files; commit without a push.
  - Files: `Packages/ExperiencesRound03/Package.swift`; the two files of C, the three of D.
  - Work: `MoireObservatoryExperience` and its tests gain the same four products and VisualCoreEffects (iOS only); a
    host build shows that the files compile empty on macOS (unattested). Rows 17 and 19 … 21, then the commit, then row
    22.
  - Expected: each grep lists its file, row 20 both. Row 22 shows no commit of this gate; a foreign commit whose message
    names this gate, such as R03-G20-05's lift, is quoted. Nothing is pushed.
  - Check: `mo-no-vc-copy` (row 17), `mo-no-own-pass` (row 19), `mo-no-own-sort-or-ease` (row 20), `mo-no-derivatives`
    (row 21), `shared-untouched` (row 22).
  - Requirements: FR-R03G2205-001, FR-R03G2205-003, FR-R03G2205-011, FR-R03G2205-012.
  - Depends on: T-R03G2205-030, T-R03G2205-032, T-R03G2205-034.
- [ ] T-R03G2205-036 (lead) Export exactly that commit, compile the iOS files for the first time, then push.
  - Files: none in the repository.
  - Work: refresh `<export>` with `git archive HEAD`, clone the ANGLE frameworks into it with `cp -c -R`, write the
    commit's hash into `.export-head`. No write switch is set. After exit 0 read the pre-push scan and push.
  - Expected: the test build succeeds. A build stopped at the limit goes on as `sim-build-27-x-r2`; a compile error is
    fixed, committed, exported again and built as the next `-rN`. Nothing is pushed before an exit 0.
  - Check: `sim-build-27-x` (row 23).
  - Requirements: FR-R03G2205-001, FR-R03G2205-009.
  - Depends on: T-R03G2205-035.
- [ ] T-R03G2205-037 (lead) Look and parity on iOS 27.2.
  - Files: none.
  - Work: `pgrep` prints no build or test; no write switch in the shell; read `.export-head` first.
  - Expected: 25 tests in the scene bundle (24 and the pin) and 5 in the experience bundle; 31 grids and the composite
    within 2/255, vertices within 0.5 px, the pinned digest, at most 20 uniform vectors, the line within 12 %.
  - Check: `sim-27-look-x` (row 24).
  - Requirements: FR-R03G2205-003, FR-R03G2205-009, FR-R03G2205-010; SC-R03G2205-003, SC-R03G2205-006,
    SC-R03G2205-008.
  - Depends on: T-R03G2205-036.
- [ ] T-R03G2205-038 (lead) Safety, with the flat still suite.
  - Files: none.
  - Work: as T-037; the shell holds **no** write switch.
  - Expected: 13 tests, 9 and the 4 flat ones; at most 3 flashes in every window, the largest change of the alternation
    at least 0.1; the fallback; 0 leaks; the fingerprint unchanged; the five flat digests equal
    `docs/apps/moire-observatory/stills/ios27/SHA256SUMS`, line by line.
  - Check: `sim-27-safety-x` (row 25).
  - Requirements: FR-R03G2205-007, FR-R03G2205-010, FR-R03G2205-011; SC-R03G2205-005, SC-R03G2205-007,
    SC-R03G2205-008.
  - Depends on: T-R03G2205-037.
- [ ] T-R03G2205-039 (lead) Draw the five lit stills and copy exactly these five.
  - Files: `docs/apps/moire-observatory/stills-lit/ios27/` (`mo-001.png`, `mo-021.png`, `mo-041.png`, `mo-061.png`,
    `mo-081.png`, `SHA256SUMS`).
  - Work: empty the export's `stills-lit/ios27` folder; set `TEST_RUNNER_VC_WRITE_STILLS` to it in the shell of row 26
    only. Copy the five PNGs **by name** and write `SHA256SUMS` over them with `shasum -a 256`. The other pictures go to
    `<scratch>`.
  - Expected: 5 tests; stars found in seven scenes, band, drawn checks and tiers pass. A band below 0.02 is a failed
    attempt on record and goes to the lead (R10). Then 5 stills with a largest difference of 0/255, `SHA256SUMS: ok (5
    stills)`, and the flat stills unchanged.
  - Check: `stills-27-x` (row 26), `stills-copied-27` (row 27), `stills-sums-27` (row 28), `g2204-stills-unchanged` (row
    29).
  - Requirements: FR-R03G2205-004, FR-R03G2205-005, FR-R03G2205-010, FR-R03G2205-011; SC-R03G2205-001, SC-R03G2205-006,
    SC-R03G2205-008.
  - Depends on: T-R03G2205-038.
- [ ] T-R03G2205-040 (lead) Look at the pictures at full size and commit the five stills.
  - Files: `research.md` of the spec directory; `docs/apps/moire-observatory/stills-lit/ios27/`.
  - Work: one sentence per still against the table of quickstart step 7, one per drawn check of step 8. For mo-066 and
    the same sky one step off: do the pools show which way to go (plan §Pre-mortem)? If not, `fringeVeil` falls first,
    then `barAlpha`, each through the model and the RECORD rule.
  - Expected: five sentences and the drawn checks'; an unclear picture is recorded as such; no picture is called device
    evidence.
  - Check: none of its own; the pictures are those of rows 26 … 28.
  - Requirements: FR-R03G2205-002, FR-R03G2205-004 … FR-R03G2205-006, FR-R03G2205-011; SC-R03G2205-008; US5-3.
  - Depends on: T-R03G2205-039.

**Checkpoint:** the look is drawn, measured and stored on iOS 27.2.

## Phase 9: Polish and close (lead)

- [ ] T-R03G2205-041 (lead) Public declarations, slow expressions and the Release build.
  - Files: `contracts/look.md` and `contracts/shaders.md` of the spec directory (the count).
  - Work: before row 31 remove `MoireObservatory*.build` and `ExperiencesRound03_MoireObservatory*.build` under
    `.build-typecheck/out/Intermediates.noindex/ExperiencesRound03.build/Debug` (P6), set a stamp, count the newer
    object files.
  - Expected: 0 undocumented, the count against the 289 of T-001 written into the contract; no slow-expression warning
    names a file of this gate; the scene target builds in Release without footprint and seams. No row compiles the iOS
    files in Release; the tick says so.
  - Check: `documented-decls` (row 30), `type-check-scan` (row 31), `release-build` (row 32).
  - Requirements: FR-R03G2205-011, FR-R03G2205-012; SC-R03G2205-008.
  - Depends on: T-R03G2205-040.
- [ ] T-R03G2205-042 (lead) The mirror of CI group g, alone, after the last source change.
  - Files: `.github/workflows/ci.yml` only by the move rule.
  - Work: read the group's filter at HEAD first and use that one. Above 459 s the heavier game moves to the next free
    letter (i at tasks time) with a dated comment, and both groups are measured again.
  - Expected: every test of both games, 67 of them Moire Observatory's scene tests; at most 432 s, to 459 s a warning in
    the tick; the last mirror took 277.5 s, about 340 s expected. No test is shortened.
  - Check: `ci-mirror-g` (row 33).
  - Requirements: SC-R03G2205-008.
  - Depends on: T-R03G2205-041.
- [ ] T-R03G2205-043 (lead) README and testing document.
  - Files: `README.md`, `docs/automatedtesting.md`.
  - Work: suites, counts and times as the logs print them; the R03-G22 row and the date. `README.md` is staged as a blob
    of HEAD's text plus this gate's hunk (`git show HEAD:README.md`, `git hash-object -w`, `git update-index
    --cacheinfo`), then a plain `git commit`; at tasks time the working tree holds another gate's hunk.
  - Expected: only facts with a run-check; `git diff --cached` shows this gate's hunks only.
  - Check: `docs` (row 34).
  - Requirements: SC-R03G2205-008.
  - Depends on: T-R03G2205-042.
- [ ] T-R03G2205-044 (lead) The script tests, then the steering check.
  - Files: none.
  - Work: rows 35 … 37 alone and one after the other, with `--timeout 900` and no build, run-check, tick or ledger write
    of any gate beside them. When `git diff --stat <cited commit> -- scripts Tools` is empty, the three exit-0 records
    of the last sibling gate are cited by gate, name and date instead and nothing runs (P9).
  - Expected: three own or cited records with exit 0 and their test counts; the steering check passes and is always run
    here.
  - Check: `script-tests-a` (row 35), `script-tests-b` (row 36), `script-tests-c` (row 37), `autocreator` (row 38).
  - Requirements: SC-R03G2205-008.
  - Depends on: T-R03G2205-043.
- [ ] T-R03G2205-045 (lead) Read CI; do not wait for it.
  - Files: none.
  - Work: read the state once.
  - Expected: the state as printed. While the pushed commit has no finished run the tick says "CI read deferred (owner's
    ruling of 2026-12-26)" and claims no green run. A failure is fixed before the next gate.
  - Check: `ci-read` (row 39).
  - Requirements: SC-R03G2205-008.
  - Depends on: T-R03G2205-044.
- [ ] T-R03G2205-046 (lead) Reconcile the documents with the code and write the hand-over into this file.
  - Files: the spec directory (spec, plan, research, data model, contracts, quickstart, tasks).
  - Work: "proposed" goes where a thing exists; deviations become dated amendments. The hand-over names gate and test:
    - R03-G22-06: at least 10 frames between two cuts, no new edit that cuts a running change sooner, at most 60 frame
      indices a second, the cost of about one full rebuild per two edits, the count of R8 for a moving camera, the
      player's camera through `camera`, and what the flat fallback shows in a view narrower than high;
    - R03-G22-07: the increased-contrast flag in the shared `SystemAccessibility`;
    - R03-G22-09: shader source pins and the visual replay golden;
    - R03-G22-10: `qualityTiers` equal to the look table's four, with its test;
    - X-R03-G22: every iOS 26.5 run (parity, digest, the `ios26` stills, comparison within 2/255);
    - the second look that asks: the pixel-width line.
  - Expected: each line names its gate; `docs-r2` exits 0.
  - Check: `docs-r2` (row 34 again).
  - Requirements: FR-R03G2205-007, FR-R03G2205-009, FR-R03G2205-010, FR-R03G2205-012; SC-R03G2205-006 …
    SC-R03G2205-008.
  - Depends on: T-R03G2205-045.
- [ ] T-R03G2205-047 (lead) Converge until nothing is appended.
  - Files: `tasks.md` of the spec directory and what the appended tasks name.
  - Work: `/speckit-converge`, then `/speckit-implement` for what it appended, each through its skill, in rounds. A
    scene edit repeats rows 13 … 16 and 18 as `-rN`; an edit in a file the simulator compiles refreshes the export,
    builds, and only then is pushed; its rows run again.
  - Expected: a last round with nothing appended.
  - Check: the rows that the appended tasks name.
  - Requirements: FR-R03G2205-001 … FR-R03G2205-012; SC-R03G2205-001 … SC-R03G2205-008.
  - Depends on: T-R03G2205-046.
- [ ] T-R03G2205-048 (lead) The close.
  - Files: `README.md` (as a blob); the ledger, through its script only.
  - Work: every row has an exit-0 record or its written ruling (rows 5 and 10 by P7 and P2, rows 35 … 37 by P9). No pin
    is "RECORD". `git show --stat` of every commit of this gate names no shared path outside `Package.swift`,
    `README.md`, `docs/automatedtesting.md` and, by T-042 only, `ci.yml`. `planning_index.py build` if a spec directory
    is new, then row 40 last; `seal`, `record --result pass`, the README row, the pre-push scan, push, and
    `migration_ledger.py next`.
  - Expected: the ledger shows R03-G22-05 pass and names the next gate.
  - Check: `catalog` (row 40).
  - Requirements: FR-R03G2205-001 … FR-R03G2205-012; SC-R03G2205-001 … SC-R03G2205-008.
  - Depends on: T-R03G2205-047, **R03-G17-05 and R03-G19-05 recorded** (spec §Exit gates).

## Dependencies and order

- T-001 → T-002 → T-003 → the four agents, whose chains do not wait for each other:
  - A: T-005 → T-006 → T-007 → T-012 → T-016 → T-020 → T-024 → T-029.
  - B: T-004 and T-008 → T-011 → T-015 → T-019 → T-023 → T-027.
  - C: T-009 → T-013 → T-017 → T-021 → T-025 → T-030.
  - D: T-010 → T-014 → T-018 → T-022 → T-026 → T-031 → T-032.
  - Lead beside them: T-028.
- T-033 needs the ends of A and B and T-028; T-034 follows it; T-035 needs T-034 and the ends of C and D; then T-036 → …
  → T-048, one after the other. T-041 and T-042 need only T-035 and may run earlier while no simulator run uses the
  machine and no source edit is open.
- **Other gates:** none blocks the start; T-001 … T-032 go ahead. T-033 waits until R03-G20-05's lift commit is in HEAD,
  whose window opens only after R03-G19-05 is recorded. R03-G17-05 and R03-G19-05 are recorded before T-048.
- **Stories:** US1 has no story before it. US2 needs US1's board cap; US3 needs neither; US4 needs US3's line rule for
  the moving grating and US1's caps for the shares; US5 needs all four for its stills. The drafts of a story are
  complete on their own.

## Parallel examples

1. After T-003 one message starts four agents: A with T-005, B with T-004, C with T-009, D with T-010; the lead writes
   T-028. Each goes on along its chain.
2. US1: A writes T-012, B T-011, C T-013 and D T-014, in seven different files.
3. US2: A writes T-016, B T-015, C T-017 and D T-018.
4. US3: A writes T-020, B T-019, C T-021 and D T-022.
5. US4: A writes T-024, B T-023, C T-025 and D T-026.
6. US5: A writes T-029, B T-027, C T-030, D T-031 and T-032.
7. Alone, always: every `swift build` and `swift test`, the mirror, every simulator run and every script-test run.

## Implementation strategy

- **MVP:** phases 1 … 3: a lit sky whose stars are found. It is drafted first, but the scene target is installed as a
  whole, so nothing half-lit is committed.
- **Increments:** US2 (fringes), US3 (calm lines), US4 (tooth and change), US5 (tiers, digest, stills). The gate closes
  only with all five.

## Coverage

| Requirement | Tasks |
|---|---|
| FR-R03G2205-001 light and set luminance, shared terms | T-006, T-009, T-011 … T-014, T-033, T-035, T-036 |
| FR-R03G2205-002 palettes, backdrop, no state by colour | T-004, T-005, T-011 … T-013, T-033, T-040 |
| FR-R03G2205-003 line rule, rings, masts, balls | T-006, T-019 … T-022, T-033, T-035, T-037 |
| FR-R03G2205-004 fringe | T-015 … T-018, T-032, T-033, T-039, T-040 |
| FR-R03G2205-005 stars from records, visibility | T-007, T-008, T-011 … T-014, T-018, T-020, T-024, T-027, T-029, T-032, T-033, T-039, T-040 |
| FR-R03G2205-006 tooth, posts, rods, red | T-011 … T-013, T-018, T-023 … T-025, T-033, T-040 |
| FR-R03G2205-007 change | T-004, T-005, T-023 … T-026, T-030, T-031, T-033, T-038, T-046 |
| FR-R03G2205-008 states and codes from records | T-002, T-004, T-007, T-009, T-010, T-016, T-023 … T-025, T-033 |
| FR-R03G2205-009 twin within 2/255 and 0.5 px | T-002, T-006, T-008, T-010, T-012, T-014, T-016, T-017, T-020 … T-022, T-024, T-028, T-033, T-036, T-037, T-046 |
| FR-R03G2205-010 glow, beat, tiers, digest | T-004, T-005, T-014, T-026, T-027, T-029 … T-034, T-037 … T-039, T-046 |
| FR-R03G2205-011 play, lifecycle, fallback, refusals, stills | T-001, T-004, T-009, T-027, T-029 … T-032, T-034, T-035, T-038 … T-041 |
| FR-R03G2205-012 lift candidates, copy check | T-001, T-002, T-034, T-035, T-041, T-046 |

T-003, T-047 and T-048 hold every requirement and are left out of the table.

| Success criterion | Tasks | Test or row that proves it |
|---|---|---|
| SC-R03G2205-001 | T-011, T-014, T-028, T-032, T-033, T-039 | `everyStarIsFound`, `starsAreFoundOnScreen`, `tiersKeepEveryClue` |
| SC-R03G2205-002 | T-015, T-028, T-033 | `fringeIsOneExactlyAtTheStars`, `fringeStaysLowElsewhere`, `crossingsAreNoPools` |
| SC-R03G2205-003 | T-019, T-022, T-028, T-033, T-037 | `lineLightIsSteady`, `lineStaysCalm` |
| SC-R03G2205-004 | T-023, T-028, T-033 | `toothMarksTheOffset` |
| SC-R03G2205-005 | T-023, T-026, T-028, T-033, T-038 | `editsAreMirrored`, `starsWaitForTheLattice`, `changesAreMirrored` |
| SC-R03G2205-006 | T-010, T-014, T-022, T-037, T-039, T-046 | `surfacesMatchTheTwin`, `compositeMatchesTheTwin`, `verticesMatchTheTwin`, `glowBand` |
| SC-R03G2205-007 | T-026, T-031, T-038, T-046 | `editsDoNotFlash`, `beatDoesNotFlash`, `cutsTenFramesApart`, `reduceFlashingHalves`, `reduceMotionHolds` |
| SC-R03G2205-008 | T-001, T-027, T-031 … T-034, T-037 … T-046 | `pinnedLookDigest`, `refusalsNameTheFirstField`, `brokenShaderFallsBack`, `nothingLeaks`, `looksNeverTouchThePlay`, `fiveStills`; rows 15, 16, 27 … 30, 33 |

| Acceptance scenario | Test |
|---|---|
| US1-1 | `everyStarIsFound`, `starsAreFoundOnScreen` |
| US1-2 | `lightFollowsMeaning`, `codesCoverEveryPart`, `surfacesMatchTheTwin` |
| US1-3 | `everyStarIsFound` |
| US2-1 | `fringeIsOneExactlyAtTheStars`, `fringeStaysLowElsewhere` |
| US2-2 | `crossingsAreNoPools`, `drawnChecks` |
| US2-3 | `crossingsAreNoPools`, `refusalsNameTheFirstField` |
| US3-1 | `lineLightIsSteady`, `aHardLineComesAndGoes`, `lineStaysCalm` |
| US3-2 | `barsAreWidenedOnlyWhenThin` |
| US3-3 | `lineLightIsSteady` |
| US4-1 | `toothMarksTheOffset` |
| US4-2 | `editsAreMirrored`, `changesAreMirrored` |
| US4-3 | `starsWaitForTheLattice`, `changesAreMirrored` |
| US5-1 | `reduceMotionHolds` |
| US5-2 | `tiersKeepEveryClue`, `standardTableIsLegalAndMatchesTheSceneTiers` |
| US5-3 | `governorStepsDownTheTable` |

| Edge case (spec order) | Test |
|---|---|
| E1 No star | `fringeIsOneExactlyAtTheStars` |
| E2 Lattices that agree beyond the sky's edge | `fringeIsOneExactlyAtTheStars`, `fringeStaysLowElsewhere`, `surfacesMatchTheTwin` |
| E3 A star before the frame, a rod or the console | `everyStarIsFound`, `forbiddenStarsStandClearOfTheConsole`, `drawnChecks` |
| E4 Two stars side by side | `everyStarIsFound` (mo-082) |
| E5 A layer that lights nothing | `codesCoverEveryPart` (no bar), `toothMarksTheOffset` (its dial), `fringeIsOneExactlyAtTheStars` (its wave) |
| E6 All layers equal, 72 stars | `codesCoverEveryPart` |
| E7 Two layers with the same lines | `onlyOneLayerMoves` (order), `compositeMatchesTheTwin` |
| E8 A turn by 90° | `onlyOneLayerMoves` |
| E9 An offset change of half a period | `onlyOneLayerMoves` |
| E10 A locked layer | `editsAreMirrored` |
| E11 The view from behind or edge-on | `onlyOneLayerMoves`, `barsAreWidenedOnlyWhenThin`, `surfacesMatchTheTwin` |
| E12 A view smaller than 256 pixels | `editsDoNotFlash` (drawn at 128 px), `barsAreWidenedOnlyWhenThin` |
| E13 A zero-length normal | `everyClassHasItsLight`, `surfacesMatchTheTwin` |
| E14 A shader failure, also in a change | `brokenShaderFallsBack` |
| E15 A setting the scene compiler refuses | `badInputKeepsThePicture` |
| E16 A tier step while a change runs | `reduceMotionHolds` |
| E17 A part whose codes cannot be built | `codesCoverEveryPart`, `badInputKeepsThePicture` |
| E18 A lost context, a resize or a memory warning | `nothingLeaks` |
| E19 A level outside the curriculum, a bad variety | `varietyIsCheckedAndNeutralByDefault` |
| E20 A new edit while a change runs | `changesAreMirrored` |

## Run-check rows

Taken from plan.md §Run-checks. `<base>` and `<export>` are defined in §Conventions. `\|` in a cell is `|` inside one
argument. The expected results stand in the tasks.

| Row | Name | Task | argv |
|---|---|---|---|
| 1 | `baseline` | T-001 | `git diff --exit-code --stat <base> -- Packages/ExperiencesRound03/MoireObservatory docs/apps/moire-observatory` |
| 2 | `model` | T-001 | `python3 -I -B .autonomy/private/lead-scripts/g2205/run_all.py .` |
| 3 | `documented-decls-before` | T-001 | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/MoireObservatory --baseline .build/r03g2205-mo-api-before.txt --update` |
| 4 | `window-present` | T-033 | `git grep -n -F -e "public static func windowShare(" HEAD -- Packages/VisualCore/Sources/VisualCoreParameters/TickBlend.swift` |
| 5 | `window-callers` | — | none: it falls away |
| 6 | `adopted-present` | T-001 | `git grep -n -F -e "public struct TickBlend" -e "public var translucentClasses: Set<Int>" -e "public static func farToNear(" -e "public static func levelled(" HEAD -- docs/api/visualcore-public-api.txt` |
| 7 | `line-rule-callers` | T-001 | `git grep -l -E -e "fwidth\|dFdx\|dFdy\|[pP]ixelsPerUnit\|[uU]nitsPerPixel\|minPixel\|linePixels" HEAD -- Packages/ExperiencesCreative Packages/ExperiencesRound02 Packages/ExperiencesRound03 Packages/VisualCore/Sources Packages/VisualCoreRendering/Sources` |
| 8 | `host-build` | T-033 | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` |
| 9 | `probe` | T-033 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatoryLookProbeTests` |
| 10 | `host-build-r2` | — | none: it falls away |
| 11 | `host-look` | T-033 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatoryLook --skip MoireObservatoryLookPinTests` |
| 12 | `host-look-a2` | T-033 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatoryLook --skip MoireObservatoryLookPinTests` |
| 13 | `host-look-pin` | T-034 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatoryLookPinTests` |
| 14 | `host-look-all` | T-034 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatorySceneTests` |
| 15 | `mo-scene-pins` | T-034 | `python3 scripts/compare_line_range.py <base> Packages/ExperiencesRound03/MoireObservatory/SceneTests/MoireObservatorySceneTests.swift 70 74` |
| 16 | `scene-sources-unchanged` | T-034 | `git diff --exit-code --stat <base> -- Packages/ExperiencesRound03/MoireObservatory/Core Packages/ExperiencesRound03/MoireObservatory/Scene/MoireObservatorySceneCache.swift Packages/ExperiencesRound03/MoireObservatory/Scene/MoireObservatorySceneCompiler.swift Packages/ExperiencesRound03/MoireObservatory/Scene/MoireObservatorySceneTypes.swift Packages/ExperiencesRound03/MoireObservatory/Experience/MoireObservatoryGeometryDrawing.swift` |
| 17 | `mo-no-vc-copy` | T-035 | `git grep --no-index -L -E -e "(vec3\|float\|vec2\|vec4\|int) vc_[A-Za-z]+\(" -- Packages/ExperiencesRound03/MoireObservatory/Experience/MoireObservatoryShaders.swift` |
| 18 | `mo-no-lamp-copy` | T-034 | `git grep --no-index -L -F -e "albedo * base" -e "1e-5" -- Packages/ExperiencesRound03/MoireObservatory/Scene/MoireShading.swift` |
| 19 | `mo-no-own-pass` | T-035 | `git grep --no-index -L -E -e "vcglBlendFunc\|GL_BLEND\|GL_CULL_FACE\|premultipliedAlpha" -- Packages/ExperiencesRound03/MoireObservatory/Experience/MoireObservatoryLitDrawing.swift` |
| 20 | `mo-no-own-sort-or-ease` | T-035 | `git grep --no-index -L -E -e "\.sorted\|\.sort\(\|[^l]ease\(" -- Packages/ExperiencesRound03/MoireObservatory/Scene/MoirePartCodes.swift Packages/ExperiencesRound03/MoireObservatory/Experience/MoireObservatoryLitDrawing.swift` |
| 21 | `mo-no-derivatives` | T-035 | `git grep --no-index -L -E -e "fwidth\|dFdx\|dFdy" -- Packages/ExperiencesRound03/MoireObservatory/Experience/MoireObservatoryShaders.swift` |
| 22 | `shared-untouched` | T-035 | `git log --stat --oneline --grep=R03-G22-05 -- Packages/VisualCore Packages/VisualCoreRendering docs/api` |
| 23 | `sim-build-27-x` | T-036 | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action build-for-testing` |
| 24 | `sim-27-look-x` | T-037 | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing MoireObservatorySceneTests/MoireObservatoryLookTests MoireObservatorySceneTests/MoireObservatoryLookPinTests MoireObservatoryExperienceTests/MoireObservatoryLookParityTests --result-name r03g2205-look-27-x` |
| 25 | `sim-27-safety-x` | T-038 | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing MoireObservatoryExperienceTests/MoireObservatoryLitSafetyTests MoireObservatoryExperienceTests/MoireObservatoryStillTests --result-name r03g2205-safety-27-x` (no write switch) |
| 26 | `stills-27-x` | T-039 | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing MoireObservatoryExperienceTests/MoireObservatoryLitStillTests --result-name r03g2205-stills-27-x` (write switch in the shell) |
| 27 | `stills-copied-27` | T-039 | `python3 scripts/compare_stills.py --a <export>/docs/apps/moire-observatory/stills-lit/ios27 --b docs/apps/moire-observatory/stills-lit/ios27 --ids mo-001 mo-021 mo-041 mo-061 mo-081 --limit 0` |
| 28 | `stills-sums-27` | T-039 | `python3 scripts/compare_stills.py --a docs/apps/moire-observatory/stills-lit/ios27 --b docs/apps/moire-observatory/stills-lit/ios27 --limit 0` |
| 29 | `g2204-stills-unchanged` | T-039 | `git diff --exit-code --stat <base> -- docs/apps/moire-observatory/stills` |
| 30 | `documented-decls` | T-041 | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/MoireObservatory --baseline .build/r03g2205-mo-api.txt --update` |
| 31 | `type-check-scan` | T-041 | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` |
| 32 | `release-build` | T-041 | `timeout 540 swift build -c release --package-path Packages/ExperiencesRound03 --target MoireObservatoryScene` |
| 33 | `ci-mirror-g` | T-042 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'PhaseGarden\|MoireObservatory'` (alone) |
| 34 | `docs` | T-043 | `python3 scripts/validate_docs.py` |
| 35 | `script-tests-a` | T-044 | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` (alone) |
| 36 | `script-tests-b` | T-044 | `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'` (alone) |
| 37 | `script-tests-c` | T-044 | `python3 scripts/test_scripts.py -k 'tool_tests_*'` (alone) |
| 38 | `autocreator` | T-044 | `python3 scripts/validate_autocreator.py` |
| 39 | `ci-read` | T-045 | `gh run list --workflow ci.yml --branch main --limit 3` |
| 40 | `catalog` | T-048 | `python3 scripts/build_catalog.py --check` (last) |

- Fallen away: row 5 `window-callers` (P7) and row 10 `host-build-r2` (P2); the numbers of the others stay.
- Planned repeat: `docs-r2` (row 34) at T-046. Conditional: `sim-build-27-x-r2`, `-rN` reruns.

## Points for the lead

R1 … R11 and F1 … F22 stand. The tasks above are worded as each recommendation says. **Ruled 2026-12-27:** P1 … P12 as
recommended; the analyze step carries K1 … K22 and B1 … B8 into the documents and type-checks the blocks.

- **P1, missing declarations** (T-002). The contracts describe several things only in prose that a second agent has to
  call. *Recommendation:* insert blocks B1 … B8 below; the analyze step type-checks them in a scratch copy.
- **P2, install and commits** (T-033, T-034). B's tests, the probe and A's files need each other to compile: tests call
  the twin, the probe uses B's footprint. *Recommendation:* install them together, two runs, pin, one commit; row 10
  falls away; no commit holds "RECORD". The ruling of the sibling, its P2.
- **P3, copy check** (T-002). FR-R03G2205-012 asks for a comparison with every round-three look before implement;
  research D8 compares the line rule only. *Recommendation:* make it at T-002 and write it into research.md as D10.
- **P4, one footprint, not two** (T-008). A depth-tested footprint is needed by `everyStarIsFound` on the host and by
  the still suite on the simulator, in two test bundles. *Recommendation:* one file `MO/Scene/MoireFootprint.swift`,
  internal, under `#if DEBUG || VISUALCORE_AUTOMATION`, written by B; both bundles reach it with `@testable import`. The
  other way is a copy of about 200 lines in D's file. It adds one file to the plan's table.
- **P5, seams** (T-030). The contract names one seam; `badInputKeepsThePicture` and `brokenShaderFallsBack` need more.
  *Recommendation:* `useSettledPartsForTesting(_:)`, `refuseCodesForTesting(_:)` and the shared `failSetupForTesting`
  and `failAfterBuildsForTesting`; nothing else.
- **P6, row 31** (T-041). *Recommendation:* name the two folder patterns that are removed, as the sibling does.
- **P7, rows 4 and 5** (T-033). Row 4 exits 1 until the lift is in HEAD and would leave a failed record at wave 0.
  *Recommendation:* run it right before the install; row 5 belongs to branches B and C only and falls away.
- **P8, row 22** (T-035). It greps commit messages, and the lift of another gate may name this one. *Recommendation:*
  run it after the iOS commit and quote a foreign commit instead of failing on it.
- **P9, script tests** (T-044). The suites `tool_tests_*` read `Tools` too. *Recommendation:* cite the last sibling's
  records only when `scripts` **and** `Tools` are unchanged since.
- **P10, depth mask** (T-009). The contract forbids any depth state, but the backdrop must not write depth and the
  shared pattern switches the mask by hand. *Recommendation:* allow exactly the depth mask, off for the backdrop.
- **P11, paths without a named test.** Draw order from behind, a new edit during a change, a part without codes, a
  locked layer, a zero-length normal. *Recommendation:* as placed here, inside the named tests, so that 24, 1, 1, 5, 9
  and 5 stay.
- **P12, the shared smoothstep** (T-016). It exists as `ClueReference.smoothstep` in VisualCoreParameters, an odd home
  for a general function. *Recommendation:* call it; do not lift or rename it here.

## Declarations to add to the contracts

Proposals from the tasks step; nothing here has been compiled. Each public line gets its own `///` when it is written.

**B1, contracts/look.md §Swift surface** (replaces the comments in `MoireLevels` and `MoireLook`; one line is added to
`MoireLookTable`):

```swift
// in MoireLevels: 14 `public let … : Double` in this order, and
public init(boardCap: Double, frameCap: Double, postCap: Double, mastCap: Double, skyCap: Double, consoleCap: Double,
            sectorLow: Double, barLevel: Double, ballLevel: Double, fringeLevel: Double, starLevel: Double,
            strayLevel: Double, faultCap: Double, rodLevel: Double)          // unchecked; MoireLook.init checks
// in MoireLook: `public let` for every parameter below, under its name, and the checked
public init(tier: Int, light: LitLight, levels: MoireLevels, highLevels: MoireLevels, boardAlbedo: Double,
            barAlpha: Double, linePixels: Double, lineLimit: Double, fadeFloor: Double, capShare: Double,
            capLimit: Double, toothInner: Double, fringeVeil: Double, fringePower: Int, windowInner: Double,
            windowOuter: Double, shimmerAmplitude: Double, rhythmAmplitude: Double, beatPeriod: Int,
            changeFrames: Int, starOut: Double, starIn: Double, palettes: [Palette], backdrops: [RadialGradient],
            glow: GlowSetting?) throws(MoireLookError)
// a count of palettes or backdrops other than 5, or of stops other than 5, is refused as "palette" or "backdrop"
// in MoireLookTable, internal:
init(looks: [MoireLook])
```

**B2, §The CPU twin** (in `MoireShading`, in place of its first comment; the two values stand beside it):

```swift
public static let frosted, steel, slate, red, brass: SIMD3<Double>          // one line each
public static let lampAlbedo, lockAlbedo, ringCore, redCore, glyphCore, raisedCore, raisedTint, lockBallCore,
                  lockCubeCore, mastCore, strayTint, faultCore, freeCore, usedCore, hoopCore, ringLimit, ballLimit,
                  ballPixels, capSmall, shimmerLength, leastShare, glowThreshold: Double     // one line each
// not encoded, read from the scene compiler (its name after // when it differs):
public static let starOuter, ballCapRadius, dialInner, dialOuter, markInner, ringOuter, squareOuter, barWidth, barDepth,
                  ballRadius, mastRadius, planeBase, planeStep: Double   // ballCapRadius: its capRadius, 0.13
// not encoded, rules of this look:
public static let ringEdge: Double                                           // 0.34, (markInner + ringOuter) ÷ 2
public static let squareEdge: Double                                         // 0.306, 1.02 · markInner
public static let toothEdge: Double                                          // 0.32, (dialInner + dialOuter) ÷ 2, in P
public static let ballInset: Double                                          // 0.84
public static let halfCell: Double                                           // 0.5

/// The view of one frame as the vertex stage sees it. A size or focal length below 1 or not finite counts as 1.
public struct MoireView: Sendable, Equatable {
    public let camera: OrbitCamera
    public let width: Int
    public let height: Int
    public init(camera: OrbitCamera, width: Int, height: Int)
    public init(snapshot: MoireSceneSnapshot, width: Int, height: Int)       // the authored camera for the aspect
    public var focal: Double { get }                                         // height ÷ 2 ÷ tan(fovY ÷ 2), pixels
    public var shortSide: Double { get }
    public func pixel(at position: Vec3) -> Double                           // clip w ÷ focal, world units
    public func unitsPerPixel(at position: Vec3, nx: Double, ny: Double) -> Double       // MoireLineRule's
}
/// The scalars of one shaded point; every field has the neutral default named here.
public struct MoireShadeInputs: Sendable, Equatable {
    public var base: SIMD3<Double>                                           // LitShading.base; 0
    public var specular: SIMD3<Double>                                       // LitShading.specular; 0
    public var colour: SIMD3<Double>                                         // the layer's; 1
    public var firstColour: SIMD3<Double>                                    // layer 0's, for the stray; 1
    public var starLight: SIMD3<Double>                                      // 1
    public var fringe: Double                                                // weight · level · fringeGlow; 0
    public var postShare: Double                                             // c ÷ n; 0
    public var shine: Double                                                 // 1
    public var breath: Double                                                // 1
    public var share: Double                                                 // 1
    public init()
    public init(normal: SIMD3<Double>, toViewer: SIMD3<Double>, light: LitLight)       // fills base and specular
}
```

The size is `ballCapRadius`, because the contract's method already has the name `capRadius`.

**B3, §Codes** (in `MoirePartCodes`, after `coded`):

```swift
/// The runs of a part in the merge order of the scene compiler; nil for frame and verdict. Internal: tests read it.
static func runs(_ part: MoireScenePart, snapshot: MoireSceneSnapshot, level: MoireObservatoryLevel,
                 kept: Set<MoirePoint>) -> [VertexCodeRun]?
/// The stars that both settings light. Equal settings: every star.
public static func kept(level: MoireObservatoryLevel, lower: MoireSetting, upper: MoireSetting) -> Set<MoirePoint>
/// The triangles of a coded stars mesh with the codes 4 … 7: what the lower side of a change draws.
public static func changingStars(_ coded: Mesh) -> Mesh
```

**B4, §The change** (after `MoireChangeFrame`):

```swift
/// Which of the two settings of a change a part belongs to; `single` at rest and for what is drawn once.
public enum MoireSide: Int, Sendable { case single = 0, upper = 1, lower = 2 }
/// Everything one part's draw needs beside look, palette, view and beat; made on the CPU from records only.
public struct MoirePartState: Sendable, Equatable {
    public let kind: MoirePartKind
    public let index: Int                        // the layer of a grating or dial, else 0
    public let coded: Bool
    public let layerCount: Int
    public let halfSize: SIMD2<Double>           // (W − 1) ÷ 2, (H − 1) ÷ 2
    public let longerSide: Double                // max(W, H)
    public let lowerPhases: [SIMD4<Double>]      // 4 rows a, b, o, p; the drawn setting's at rest
    public let upperPhases: [SIMD4<Double>]
    public let mix: Double                       // q, 1 at rest
    public let normal: SIMD2<Double>             // (a, b) of the layer, (1, 0) for other parts
    public let turn: Double                      // radians
    public let slide: Double                     // world units
    public let weight: Double                    // of the grating, 1 at rest
    public let tagWeight: Double                 // 0 on the lower side, else 1
    public let share: Double                     // of the codes 4 … 7 or of the verdict, 1 at rest
    public let rotationCentre: SIMD2<Double>
    public let offsetCentre: SIMD2<Double>
    public let pitch: Double                     // P
    public let raisedRotation: Int               // code 0 … 7
    public let raisedOffset: Int                 // code 9 … 14
    public let locked: Bool
    public let verdict: MoireVerdictKind
    public let verdictCentre: Vec3
    public init(part: MoireScenePart, snapshot: MoireSceneSnapshot, level: MoireObservatoryLevel,
                side: MoireSide = .single, change: MoireChange? = nil, frame: MoireChangeFrame? = nil,
                coded: Bool = true)
}
public enum MoireVerdictKind: Int, Sendable { case none = 0, rods, roundHoop, squareHoop }
public struct MoireGratingSlot: Sendable, Equatable { public let layer: Int; public let side: MoireSide }
// in MoirePartCodes:
/// The gratings far to near for an eye; the changing layer gives its lower and then its upper slot.
public static func gratingOrder(level: MoireObservatoryLevel, eye: Vec3, change: MoireChange?) -> [MoireGratingSlot]
```

**B5, §The CPU twin** (more functions of `MoireShading`):

```swift
/// Per layer a, b, o, p; four rows, (0, 0, 0, 1) past the layer count.
public static func phases(level: MoireObservatoryLevel, setting: MoireSetting) -> [SIMD4<Double>]
/// The class of a vertex; an uncoded part has the class of the contract's last column.
public static func surface(code: Int, state: MoirePartState) -> MoireSurface
/// The compiled vertex as `mo_vertex` places it (shaders.md §Vertex rules).
public static func moved(_ position: Vec3, code: Int, state: MoirePartState, view: MoireView, look: MoireLook) -> Vec3
/// The twin of `v_line`: signed offset or (x, y) from the middle, units per pixel, place along the bar.
public static func lineValues(_ position: Vec3, code: Int, state: MoirePartState, view: MoireView,
                              look: MoireLook) -> SIMD4<Double>
/// The opacity of a bar, ball or tag at `line`.
public static func gratingOpacity(code: Int, line: SIMD4<Double>, state: MoirePartState, look: MoireLook) -> Double
/// The backdrop at `q`, the distance from its centre in half diagonals.
public static func backdropColour(q: Double, look: MoireLook, palette: MoirePalette,
                                  increasedContrast: Bool) -> SIMD3<Double>
```

**B6, a new section §Footprint** (file `MoireFootprint.swift`, agent B; internal, `#if DEBUG || VISUALCORE_AUTOMATION`):

```swift
/// The front opaque shape of every pixel centre, with a depth test. Rows top down. Gratings: only the tags.
struct MoireFootprint {
    struct Shape { let state: MoirePartState; let code: Int; let number: Int; let surface: MoireSurface }
    struct Sample { let shape: Int; let position: Vec3; let normal: Vec3 }       // shape −1: the backdrop
    let width: Int
    let height: Int
    let shapes: [Shape]                          // `number` counts the runs of a part: a star is its own shape
    let samples: [Sample]                        // width · height; outside the boxes shape −2
    init(snapshot: MoireSceneSnapshot, level: MoireObservatoryLevel, look: MoireLook, view: MoireView,
         boxes: [(x: ClosedRange<Int>, y: ClosedRange<Int>)]? = nil) throws
    func mask(_ surfaces: Set<MoireSurface>) -> ProjectedCoverage                // width == height only
}
```

**B7, contracts/shaders.md §Programs and uniform vectors** (internal members of `MoireObservatoryShaders`):

```swift
static let programOrder: [Int]                   // [9, 0, 1, 2, 3, 4, 5, 6, 7, 8]
static let backdropProgram: Int                  // 9
static let backdropMesh: Mesh                    // Mesh.screenQuad
static func programSource(classIndex: Int) -> LitProgramSource
static func setLook(_ program: ShaderProgram, look: MoireLook, levels: MoireLevels, palette: MoirePalette,
                    variety: MoireVariety, state: MoirePartState)
static func setState(_ program: ShaderProgram, state: MoirePartState, view: MoireView)
static func setBeat(_ program: ShaderProgram, look: MoireLook, levels: MoireLevels, variety: MoireVariety,
                    state: MoirePartState, beat: Int)
static func setBackdrop(_ program: ShaderProgram, look: MoireLook, palette: MoirePalette, increasedContrast: Bool,
                        centre: SIMD2<Float>, halfDiagonal: Float)
```

**B8, §Lit drawing** (signatures under the member table):

```swift
public init(level: MoireObservatoryLevel, setting: MoireSetting, look: MoireLook, palette: MoirePalette,
            variety: MoireVariety, reduceFlashing: Bool = false) throws(MoireObservatorySceneError)
public var camera: OrbitCamera?
public func update(_ setting: MoireSetting)
public func setChange(from: MoireSetting, to: MoireSetting, frame: Int, length: Int? = nil)
public func setLook(_ look: MoireLook)
public func setBeat(_ frameIndex: Int)
public func setReduceMotion(_ on: Bool)
public func setReduceFlashing(_ on: Bool)
public func setIncreasedContrast(_ on: Bool)
public func releaseGPU()
public private(set) var codeReason: String?
public private(set) var sceneReason: String?                                 // fallbackReason is the protocol's
public var litLifecycle: any LitLifecycleControl<MoireObservatoryGeometryDrawing> { get }
public var litContent: MoireSceneSnapshot? { get }                           // the `to` snapshot
public func unlitDrawing() -> MoireObservatoryGeometryDrawing?
public func drawLit(_ context: RenderContext, content: MoireSceneSnapshot) throws
public static func effectScene(level: MoireObservatoryLevel, setting: MoireSetting, look: MoireLook,
                               palette: MoirePalette, variety: MoireVariety,
                               reduceFlashing: Bool) throws(MoireObservatorySceneError) -> EffectScene
public static func glow(of look: MoireLook) -> GlowSetting?                  // in `extension …: GlowLitScene`
var codings: Int { get }                                                     // internal: coded copies made so far
#if DEBUG || VISUALCORE_AUTOMATION
func useSettledPartsForTesting(_ setting: MoireSetting?)                     // nil: the real ones again
func refuseCodesForTesting(_ kind: MoirePartKind?)                           // the next hand-over codes no such part
#endif
```

The internal key is `MoireDrawKey(kind: MoirePartKind?, index: Int, side: Int)`, side 1 for `.lower`, else 0, so that a
part keeps its renderer when a change begins or ends on the upper setting.

## Corrections to the documents

Each old text stands exactly once in its file at tasks time. `\|` is `|`, `⏎` starts a new line. T-002 checks that the
analyze step carried them.

| # | File | Old text | New text |
|---|---|---|---|
| K1 | plan.md | - **Evidence**: 40 run-checks; | - **Evidence**: 40 rows, of which 5 and 10 fall away (P7, P2), and `docs-r2`; |
| K2 | plan.md | \| 0 \| preconditions; rows 1 … 7; rulings; the branch; | \| 0 \| preconditions; rows 1 … 3, 6 and 7; rulings; |
| K3 | plan.md | \| 2 \| branch B's lift window, if due; manifest step 1 (scene target and its tests), A's files, row 8; probe, row 9; B's file, row 10 \| | \| 2 \| row 4; manifest step 1 (scene target and its tests) with A's files, B's two files and the probe; rows 8 and 9 \| |
| K4 | plan.md | \| 3 \| rows 11 … 16, pin between 12 and 13; commit and push \| | \| 3 \| rows 11 … 16 and 18, pin between 12 and 13; one commit without "RECORD"; push \| |
| K5 | plan.md | C's and D's files, rows 17 … 21; commit, not pushed; | C's and D's files, rows 17 and 19 … 21; commit, not pushed; |
| K6 | plan.md | Read once, before manifest step 1 (rows 4 and 5). | Read once, right before manifest step 1 (row 4; row 5 only if the lead gives up branch A). |
| K7 | plan.md | one line: branch A; exit 1 and nothing: row 5 decides; a failed attempt is kept as the record | one line. Run right before the install; exit 1 and nothing: the lift is not in HEAD and nothing is installed |
| K8 | plan.md | \| read only when row 4 printed nothing: lines are branch B, exit 1 is branch C \| | \| falls away in branch A (P7); lines are branch B, exit 1 is branch C \| |
| K9 | plan.md | \| builds with the look tests \| | \| falls away: row 8 builds them (P2) \| |
| K10 | plan.md | when `git diff --stat <batch commit> -- scripts` is | when `git diff --stat <batch commit> -- scripts Tools` is |
| K11 | plan.md | this game's module folders in it are removed first | the folders `MoireObservatory*.build` and `ExperiencesRound03_MoireObservatory*.build` under its `out/Intermediates.noindex/ExperiencesRound03.build/Debug` are removed first |
| K12 | plan.md | \| branches A and C: empty, read; branch B: the lift's commit only \| | \| run after the iOS commit: no commit of this gate; a foreign one whose message names this gate is quoted; branch B: the lift's commit \| |
| K13 | plan.md | \| `MO/SceneTests/MoireObservatoryLookProbeTests.swift` \| new \| lead \| | \| `MO/SceneTests/MoireObservatoryLookProbeTests.swift` \| new \| lead \| ⏎ \| `MO/Scene/MoireFootprint.swift` (tests only, under the test flag) \| new \| B \| |
| K14 | plan.md | in the shape of `TimeglassFootprint` (R03-G19-05). | in the shape of `TimeglassFootprint` (R03-G19-05). It stands once, in `MO/Scene/MoireFootprint.swift` (P4). |
| K15 | plan.md | no own blend, cull or depth state (row 19) | no own blend or cull state (row 19); the depth mask is off for the backdrop only |
| K16 | plan.md | \| replay (spec §Replay) \| `editsAreMirrored`, `fiveStills` \| | \| replay (spec §Replay) \| `editsAreMirrored`, `fiveStills` \| ⏎ \| draw order of the gratings from both sides, a 90° turn, half a period \| `onlyOneLayerMoves` \| ⏎ \| a new edit from the end of a running one \| `changesAreMirrored` \| ⏎ \| a part without codes, a refused look \| `badInputKeepsThePicture` \| ⏎ \| a zero-length normal \| `everyClassHasItsLight`, `surfacesMatchTheTwin` \| |
| K17 | contracts/shaders.md | the drawing sets no blend, cull or depth state itself. | the drawing sets no blend and no cull state itself, and of the depth state only the mask: off for the backdrop, on for every part (as `PendulumTimeglassLitDrawing`). |
| K18 | contracts/shaders.md | `editsDoNotFlash` (mo-001, N = 22, 180 frames | `editsDoNotFlash` (mo-001 with a given N of 22, its own pace gives 23; 180 frames |
| K19 | contracts/look.md | Files, agent A: `MoireObservatoryLook.swift`, | Agent B: `MoireFootprint.swift` (§Footprint). Files, agent A: `MoireObservatoryLook.swift`, |
| K20 | contracts/look.md | module and never written a second time. | module and never written a second time; `MoireShading` gives them out for the GLSL writer, whose module cannot see them. |
| K21 | quickstart.md | 2. **Window share** (rows 4 and 5). | 2. **Window share** (row 4). |
| K22 | spec.md | - `MO/Scene/MoireShading.swift`: the CPU twin of colours, fringe and vertex rules. | - `MO/Scene/MoireShading.swift`: the CPU twin of colours, fringe and vertex rules. ⏎ - `MO/Scene/MoireFootprint.swift`: a depth-tested CPU footprint for the tests only. |

Besides the table: blocks B1 … B8 go to the places they name, and research.md gets §D10 after D9, written at T-002 (P3).
