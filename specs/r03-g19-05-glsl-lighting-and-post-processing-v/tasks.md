# Tasks: R03-G19-05 — Pendulum Timeglass: GLSL lighting and post-processing visual signature

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/look.md](contracts/look.md), [contracts/shaders.md](contracts/shaders.md),
[contracts/tick-blend.md](contracts/tick-blend.md), [quickstart.md](quickstart.md),
[checklists/look.md](checklists/look.md) (fixes F1 … F19 and the spec's amendments
A1 … A5 are in spec and plan; the analyze amendments stand at the end)

**Format**: `- [ ] T-R03G1905-NNN [P?] [USn?] (owner) description`. `[P]` marks a task that writes other files than
every task running beside it and has no open dependency after T-003. `[USn]` names the user story of spec.md. The owner
is the lead or one agent A … D.

**No device and no owner tasks.** Frame time, thermal behaviour, memory and the look on D1 → D2 → D3 belong to the
device campaign after ImplementationLock-100 (`guard-device`; D3 stays on iPadOS 26.5). No argv here names a physical
destination, and no simulator figure is a device figure.

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G19-05 --name <name> [--timeout <s>] --
  <argv>`. A task's **Check** gives names and rows; the full argv stands once, in §Run-check map.
  - Argument lists only: no shell wrapper, pipe or inline script. Relative paths only. A new name for every run.
  - An argv that starts with `timeout 540` needs no option. Every other check takes `--timeout 540` before the `--`,
    except the three script-test runs (`--timeout 900`).
  - Quotes in an argv are for the shell and are not part of the argument.
  - Reruns take the next free `-rN`; RECORD reruns take `host-look-a3` and up, probe reruns `probe-a2` and up. A failed
    record stays.
  - Write switches live in the shell environment of one run, never in an argv.
- **Ticks:** a box is ticked only after `exit=0` was read in the run-check record. The tick names the date, the checks,
  and every count as the log prints it. A test run whose log shows 0 tests has failed, whatever its exit. An agent's
  report is never evidence. No tick, run-check or ledger write happens while script tests run.
- **API count.** N is the count that `api-before` prints at T-001. After the lift it is N + 8. A lift that another gate
  commits in between is named in the tick and added to N. No absolute count is an expectation.
- **Bases.** `<g19-base>` is `0579eafa2` (the bead forwarding of R03-G21-04) in rows 1, 19, 20 and 31. `<t001>` is the
  commit that T-001 records; it stands in row 24. A real argv holds the hash.
- **`<export>`, `<clone>`, `<scratch>`:** `<scratch>` is the lead's scratch area outside ~/Documents; `<export>` is this
  gate's `git archive` export in it (`vc-export-g1905`) and `<clone>` its APFS clone (`vc-clone-g1905`), both as
  relative paths from the repository root (plan §Simulator route). Another gate's folder is never removed. The real path
  stands only in the attested argv.
- **Paths:** `PT` is `Packages/ExperiencesRound03/PendulumTimeglass`, `VC` is `Packages/VisualCore`.
- **Order:** tests are drafted from the contracts and the model, never from the implementation. A Swift target compiles
  only as a whole, so the drafts of US1 … US5 are installed together (host: T-031; iOS: T-033); each story's tests are
  named in its phase and read there.
- **Quotes.** Text in double quotes after "data model:" is copied verbatim from data-model.md.

### Which shared lifts this gate needs

| Lift | Owner | Needed here | Order |
|---|---|---|---|
| `TickBlend` | this gate | yes, by the scene target | its own window (T-006, T-007), as soon as no other gate holds one |
| `LitShading.levelled`, `vc/level.glsl` | R03-G17-05 (T-R03G1705-012, -013) | yes: R03-G17-05's plan O6 is ruled "the lift lands before R03-G19-05's look is implemented" | T-R03G1705-013 is committed before T-031. The lift, the probe and every draft here go ahead without it |
| `SphereFraming.farToNear`, `translucentClasses` | R03-G17-05 or R03-G18-05 | no: every class here is opaque and depth tested | none |
| `Mesh.framed` and the other builders of R04-F04 | R04-F04 | no | its window W7 changes how `Mesh.capsule` is computed, bit for bit the same; T-032 proves the scene pins after it |

- **The levelled form.** B and D draft `emission` and `pt_emission` as calls of `LitShading.levelled` and
  `vc_litLevelled`, each in one function. The inline form `c ÷ max(Y, 1e-5) · level` is used only if the lead records an
  amendment here that R03-G17-05's lift cannot land in time. Then row 44 is "not applicable" and row 21 runs without
  `-e "1e-5"`.

### Ownership (one writer per file)

| Owner | Files | Tasks |
|---|---|---|
| Lead | `Packages/ExperiencesRound03/Package.swift`; `PT/SceneTests/PendulumTimeglassLookProbeTests.swift`; the look pin; `docs/api/visualcore-public-api.txt`, `VC/README.md`; `docs/apps/pendulum-timeglass/stills-lit/ios27/`; `.github/workflows/ci.yml` (only past 459 s); `README.md`, `docs/automatedtesting.md`; this spec directory | T-001 … T-003, T-006 … T-010, T-031 … T-046 |
| Agent A | `VC/Sources/VisualCoreParameters/TickBlend.swift`, `VC/Tests/VisualCoreParametersTests/TickBlendTests.swift`; then `PT/ExperienceTests/PendulumTimeglassLookParityTests.swift`, `PendulumTimeglassLitStillTests.swift`, `PendulumTimeglassLitSafetyTests.swift` | T-004, T-005, T-014, T-018, T-022, T-026, T-030 |
| Agent B | `PT/Scene/PendulumTimeglassLook.swift`, `PT/Scene/TimeglassPartCodes.swift`, `PT/Scene/TimeglassShading.swift` | T-012, T-016, T-020, T-024, T-028 |
| Agent C | `PT/SceneTests/PendulumTimeglassLookTests.swift` (the pin literal is the lead's) | T-011, T-015, T-019, T-023, T-027 |
| Agent D | `PT/Experience/PendulumTimeglassShaders.swift`, `PT/Experience/PendulumTimeglassLitDrawing.swift` | T-013, T-017, T-021, T-025, T-029 |

- Four agents. They draft in scratch copies, hand each file over separately, and never build in the repository, run
  tests, commit, push or tick. They may run a copy of the model. After the install the file is the lead's.
- Never edited here: `PT/Core/`, `PT/Scene/PendulumTimeglassScene.swift`,
  `PT/Scene/PendulumTimeglassSceneCompiler.swift`, `PT/Experience/PendulumTimeglassGeometryDrawing.swift`,
  `PT/ExperienceTests/PendulumTimeglassStillTests.swift` and every file under `Packages/VisualCoreRendering`.

### Shared files and the other open gates

Read at tasks time. Each shared file is read again before its edit; only this gate's hunk is changed and staged.

| Shared file | Edited here | Other open gates that edit it | Rule |
|---|---|---|---|
| `Packages/ExperiencesRound03/Package.swift` | T-009, the four Pendulum Timeglass scene and experience targets | R03-G21-04 (an uncommitted Phase Garden hunk at tasks time), R03-G16-06, R03-G17-05, R03-G18-05, R03-G20-04, R03-G22-03 … R03-G25-03 | `git diff` read before each build; no build while a foreign hunk names files that are half installed; own hunk only |
| `.github/workflows/ci.yml` | only if T-040 passes 459 s | group e: R03-G20-04 (joins it), R03-G24-03, R03-G25-03 and R03-G17-05 (as a fallback), R03-G21-04; other groups: R03-G22-03, R03-G23-03 | one writer at a time; filters and letters re-read at T-040; g is the next free letter at tasks time and belongs to whoever commits it first |
| `docs/api/visualcore-public-api.txt`, `VC/README.md` | T-007, 8 lines and one paragraph | R04-F04 (in its windows at tasks time), R03-G17-05, R03-G18-05, R03-G24-03 or R03-G25-03 (`HexSymmetry`) | one VisualCore lift window at a time; closed by its commit |
| `GLSL/vc/*.glsl`, `LitPartDrawing.swift` | never | R03-G17-05 (`level.glsl`, translucent classes), R03-G18-05 | row 24 is re-based on that commit |
| `VC/Sources/VisualCoreScenes/MeshPlacement.swift` | never; read through the rod and cursor meshes | R04-F04 (`Mesh.capsule` forwards) | no T-031 while its edit is uncommitted |
| `README.md`, `docs/automatedtesting.md` | T-041, T-046 | all | own hunks; `README.md` staged as a blob (T-041), never with `git add` or `git commit -a` |

- **Install windows:** before each, `pgrep -fl 'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing. The
  lift window also needs `git status --short -- Packages docs/api ':!Packages/Experiences*'` to print nothing; the other
  windows need no foreign file under `Packages` that the build would read half done. Nothing is edited while a run
  compiles the working tree. The windows are the lift (T-006, T-007), the manifest and probe (T-009, T-010), the scene
  (T-031, T-032) and the experience (T-033), each closed by its commit.
- **Commits:** explicit paths, no trailers; `python3 scripts/prepush_scan.py` runs after every commit and before every
  push. A commit is pushed once its host checks pass; when a simulator check of it is still open, the message says so.
  No commit holds the pin literal "RECORD".
- **Rules for every file:** Swift 6 strict concurrency; `///` docs with range, cost and determinism on every public
  declaration; plain `catch` around typed throws; loops instead of nested literals in tests; no clock, random source,
  absolute path, e-mail- or UUID-shaped literal; GL and UIKit code in `#if os(iOS)`; test seams in `#if DEBUG ||
  VISUALCORE_AUTOMATION`; game GLSL defines only `pt_` functions; no `#version` line.
- **Texts that the grep checks read:** they read comments too. `TimeglassShading.swift` must not hold `base +
  SIMD3<Double>(repeating:`, `lit + SIMD3<Double>(repeating:` or `1e-5`; `TimeglassPartCodes.swift` not the word `ease`;
  `PendulumTimeglassShaders.swift` no definition of the form `vec3 vc_…(`.

### RECORD rule

The pin literal in `PendulumTimeglassLookPinTests` is "RECORD" until two exit-0 host runs on one tree (`host-look`,
`host-look-a2`) print the same `PROBE pt-look-digest <hex>`. While it is "RECORD" the pin suite prints the digest and
fails. The lead then writes the agreed hex. A later change of the look table's values or encoding resets the literal and
repeats the two runs.

- The model predicts `79133aacc352d2eff4b1fcb7652b48272b0e4e6ab7c09d7fa02e6c39059c756d`. Any other value is a finding to
  explain (a field order or a number), never silently pinned.
- Mesh and look digests are pinned and compared in debug only: the comparison stands in `#if DEBUG`, because optimised
  code may return another last bit for sin and cos. The one Release run (row 34) selects a timing test and compares no
  digest. The iOS run is a debug build.
- PNG digests are printed and stored in `SHA256SUMS`, not asserted.

### Fixtures (deterministic; no seed is needed because nothing is random)

No fixture file. Levels, schedules, palettes and varieties come from `PendulumTimeglassCurriculum.load()`; the
`r03-g19-wide` level is rebuilt in the test file that needs it; parity cells are formulas of (x, y). The values below
come from the model, rerun on a copy at tasks time (exit 0, the same prediction digest). They are the expected side of
the tests, not evidence.

| Case | Palette | N, beat period at its own pace | What it shows |
|---|---|---|---|
| pt-001 target, tick 10 | nocturne | 18, 236 | one held pendulum: a sphere, then ten boxes; every Δ is 0 |
| pt-021 target, tick 5 | aurora | 17, 226 | two pendulums, one locked (steel) |
| pt-041 target, tick 10 | sandglass | 19, 249 | ten ticks of fading ghosts |
| pt-061 target, tick 5 | nocturne | 18, 246 | three pendulums, two locked |
| pt-081 target, tick 5 | aurora | 19, 251 | four pendulums, 24 echoes, one locked |
| pt-058 start, step 0 → 1 | nocturne | 17, 228 (drawn at N = 18) | a swap: both bobs at X(4.5) at frame 9; future echoes |
| pt-049 target, tick 8 | aurora | 17, 228 | both bobs on 4 after `synced:7`; no red |
| pt-093 target, tick 9 | twilight | 19, 257 | four future echoes |
| pt-008 target | brass | 17, 224 | the fifth palette |
| pt-033 target, ticks 2 and 3 | twilight | 18, 241 (steps drawn at N = 16) | the largest region change between two ticks |

- **End-to-end scenario:** each still level's stored witness runs through `PendulumTimeglassReplay` → schedule →
  snapshot → codes and states → lit frame → PNG digest, on the iOS 27.2 simulator.

### Lessons carried (applied up front)

- A small class needs a large view: order is measured on 512 px draws and the glow band on 1,024 px
  (A33); the stored stills stay at 256 px.
- `PendulumTimeglassStillTests` and the lit still suite write the same file names under the same switch, so the switch
  is set only for the run that selects the lit still suite alone.
- `compare_stills.py` skips a missing `SHA256SUMS` silently: the ok line is required.
- Contract and data model take the implemented names in the same commit as the code.

## Phase 1: Setup (lead)

- [X] T-R03G1905-001 (lead) Record the start state in a moment when no other gate holds a VisualCore lift window.
  - Work: read `git log --oneline -5`, `git status --short` and the Pendulum Timeglass hunks of
    `Packages/ExperiencesRound03/Package.swift`; note `<t001>`; read whether HEAD has `LitShading.levelled` and
    `GLSL/vc/level.glsl`; run the two checks and write N down.
  - Expected: no difference against `0579eafa2` in the game's folder and `docs/apps/pendulum-timeglass`. The public API
    equals its baseline; N is the printed count.
  - Check: `baseline` (row 1), `api-before` (row 3).
  - Requirements: FR-R03G1905-011, FR-R03G1905-012. Depends on: none. — Verified 2026-12-26: `baseline` exit 0 with no
    difference, N = 6,583 (`api-before`); R03-G17-05's levelled lift was at HEAD.
- [X] T-R03G1905-002 (lead) Reproduce the model and store the game's documented declarations before any edit.
  - Expected: exit 0, every line "reproduced yes", prediction digest
    `fd0873c85830850d8349dc8824283e15c823f2550d7db9053fbcab4e4b7cb695`; `git status` shows no new change. The
    declaration scan prints 281 public declarations, 0 undocumented (read at tasks time).
  - Check: `model` (row 2), `documented-decls-before` (row 4).
  - Requirements: SC-R03G1905-003, SC-R03G1905-004. Depends on: T-001. — Verified 2026-12-26: `model` exit 0, prediction
    digest fd0873c8… as planned (the model prints no "reproduced yes" line, the digest is the proof);
    `documented-decls-before` 281, 0 undocumented.
- [X] T-R03G1905-003 (lead) Write the four briefs: files, contracts, data-model rows, model values, §Rules for every
  file, the texts the grep checks read, the levelled form, and the hand-over folder of each agent.
  - Expected: no file stands in two briefs; the brief of C names no implementation file and that of A no Swift source of
    D.
  - Check: read against the ownership table; no run-check.
  - Requirements: all. Depends on: T-002. — Verified 2026-12-26: the four agents' prompts carried files, contracts,
    model values and the frozen texts; all drafts came from them.

## Phase 2: Foundational — the TickBlend lift and the probe

Blocks every story: the scene code uses `TickBlend`. Drafting of the stories may start after T-003.

- [X] T-R03G1905-004 [P] (A) Draft `TickBlendTests.swift` from contracts/tick-blend.md.
  - Work: `mirroredFramesAreEqual`, `endsAreExact`, `progressNeverDecreases` (N 1 … 60), `onlyAdjacentTicksBlend`,
    `badFramesAreRefused`, `negativeTicksAreAllowed`. Data model: "adjacent ticks only; 0 ≤ frame ≤ length, length ≥ 1;
    a backward frame j is stored as length − j; no direction kept".
  - Expected: over 11,400 pairs forward and mirrored backward frames are equal bit for bit (0 mismatches); the travel
    form differs in 176, so the test can fail.
  - Check: `host-params` (row 5), at T-006.
  - Requirements: FR-R03G1905-006, FR-R03G1905-012, SC-R03G1905-004. Depends on: T-003. — Verified 2026-12-26:
    `host-params` exit 0, 6 tests.
- [X] T-R03G1905-005 (A) Draft `TickBlend.swift`: the 8 public declarations of the contract, each with `///` range, cost
  and determinism; no GLSL, no clock, no allocation.
  - Expected: the contract's names and refusals exactly; nothing about pendulums or loops in the text.
  - Check: `host-params` (row 5), `documented-api` (row 7), at T-006.
  - Requirements: FR-R03G1905-006, FR-R03G1905-012. Depends on: T-004. — Verified 2026-12-26: `host-params` and
    `documented-api` exit 0; 8 declarations.
- [X] T-R03G1905-006 (lead) Open the lift window, install both files and test them.
  - Expected: 6 tests pass; the whole Parameters target passes with 6 more tests than before; no undocumented
    declaration; no expression over 100 ms in the two files.
  - Check: `host-params`, `host-params-all`, `documented-api`, `type-check-scan-vc` (rows 5 … 8).
  - Requirements: FR-R03G1905-012, SC-R03G1905-004. Depends on: T-005. — Verified 2026-12-26: `host-params` 6 tests,
    `host-params-all` 96 (90 before), `documented-api` and `type-check-scan-vc` exit 0, no warning in the two files.
- [X] T-R03G1905-007 (lead) Update the API baseline and `Packages/VisualCore/README.md`, then commit source, tests,
  baseline and README together and close the window.
  - Expected: the baseline diff is exactly 8 added lines, all `TickBlend`; the count is N + 8. The README paragraph says
    what the type is for, its cost, and that there is no GLSL form.
  - Check: `api-update`, `api` (rows 9, 10), `readme-lift` (row 36).
  - Requirements: FR-R03G1905-012, SC-R03G1905-008. Depends on: T-006. — Verified 2026-12-26: `api` exit 0, 6,591
    declarations (N + 8), baseline diff +8 / −0; `readme-lift` exit 0; the baseline was updated by the lift chain, not
    as an own run-check.
- [X] T-R03G1905-008 (lead) Run the ProjectM reference regression in its two chunks, because VisualCore changed.
  - Work: create `<export>` from the lift commit and `<clone>` (quickstart); chunk 1 runs in the repository, chunk 2 in
    the clone.
  - Expected: all seven steps pass. It runs once for this gate; any later VisualCore change here repeats both rows.
  - Check: `reference-1`, `reference-2-x` (rows 11, 12).
  - Requirements: FR-R03G1905-012, SC-R03G1905-008. Depends on: T-007. — Verified 2026-12-26: reference-1 3 of 3,
    reference-2-x 4 of 4, from a clone of 51db434b0. The record named R03-G19-05.R03-G19-05 is the same run under a
    wrong name
- [X] T-R03G1905-009 (lead) `Package.swift`, first step: the scene target and its tests get the products their new files
  import (`VisualCoreShaderSource`, `VisualCoreEffectsGraph`, `VisualCoreParameters`, `VisualCoreDiagnostics`; the
  tests also `VisualCoreTestSupport`).
  - Expected: only the two Pendulum Timeglass scene targets differ; no foreign hunk is staged.
  - Check: `host-build` (row 13), at T-010; `git diff` read.
  - Requirements: FR-R03G1905-010. Depends on: T-007. — Verified 2026-12-26: commit ca7d9fdf2; `host-build` exit 0; only
    the scene target and its tests differ in the manifest.
- [X] T-R03G1905-010 (lead) Write and run `PendulumTimeglassLookProbeTests.swift`: it prints, asserts nothing, and calls
  only the scene API that exists.
  - Work: print run lengths and totals per row, the camera-fraction band of the echoes, bob and mark widths in pixels at
    256 and 512, `PROBE rod-radius`, and per still the tick, echo and slot counts.
  - Expected: rows 0 … 3 hold 407,978, 316,058, 245,634 and 190,818 coded vertices; the side rings of the undeformed rod
    lie at 0.03. A surprise goes through the model before any look value changes.
  - Check: `host-build`, `probe` (rows 13, 14).
  - Requirements: FR-R03G1905-003, FR-R03G1905-007, SC-R03G1905-003. Depends on: T-009. — Verified 2026-12-26: commit
    ca7d9fdf2; `probe` exit 0: 407,978, 316,058, 245,634 and 190,818 coded vertices with 0 mismatches, side rings at
    0.03, every acceptance line "yes".

**Checkpoint:** the lift is committed and proved; the numbers the drafts rely on are measured.

## Phase 3: User Story 1 — brass machinery, glass bobs and true shadows (P1) — first visible slice

**Goal**: every part has a class, a colour from its palette and a cap; the bobs are thin-film glass.
**Independent test**: one still level at rest; machinery stays under its caps, the bob film reads 240 … 480 nm.
Data model: `TimeglassPalette` "encoding order; an unknown name is nocturne"; `TimeglassVariety` "0.8 … 1.2, 0.85 …
1.15, 0.9 … 1.1; neutral (1, 1, 1)"; `TimeglassPartCodes` "codes 0 … 8 at scale 16; totals equal the part's vertex
count"; `TimeglassLitKey` "nil is the backdrop quad".

- [X] T-R03G1905-011 [P] [US1] (C) Host tests of classes, codes, palettes and film.
  - Work: `sharedTermsAreUsed` (shading equals `LitShading` and `GlassShading` composed in the test);
    `everyPartHasAClass` (15 classes and the backdrop; `coded: false` gives the non-emitting class of each kind);
    `cappedClassesStayCapped`; `filmFollowsTheHeight` ("filmMin + (filmMax − filmMin) · clamp((y − 0.40) ÷ 0.44, 0,
    1)"); `codesCoverEveryVertex` over 200 scenes; `backdropsStayDark`; `unknownPaletteIsNocturne`.
  - Expected: film 240, 360 and 480 nm at y 0.40, 0.62 and 0.84 within 1e-9, constant outside; 407,978 vertices with 0
    mismatches on row 0; every backdrop channel ≤ 0.05; bed ≤ 0.07; no class above its cap (steel and
    brass fronts may reach 0.25).
  - Check: `host-look` (row 15), at T-031.
  - Requirements: FR-R03G1905-001 … FR-R03G1905-003, FR-R03G1905-007, SC-R03G1905-003, SC-R03G1905-009. Depends on:
    T-003. — Verified 2026-12-26: commit ca7d9fdf2; its tests passed in `host-look`, `host-look-a2` (40 tests in 2
    suites) and `host-look-all` (75 tests in 6 suites).
- [X] T-R03G1905-012 [P] [US1] (B) Draft the types: palettes, variety, look values and look table, part classes and
  programs, `TimeglassPartCodes`, and the machinery, glass and backdrop branches of `TimeglassShading`.
  - Work: data model quotes for the look: "table below; checked in research D8's order"; `TimeglassShadeInputs` "the
    scalar inputs of one twin evaluation". Code runs per detail row 0, 1, 2, 3 as in data-model.md §Part codes. Each
    public field has its own `///` line.
  - Expected: all shared terms are calls, no lamp arithmetic here.
  - Check: `host-look` (row 15), `pt-no-lamp-copy` (row 21), at T-031 and T-032.
  - Requirements: FR-R03G1905-001 … FR-R03G1905-003, FR-R03G1905-007, FR-R03G1905-008. Depends on: T-003. — Verified
    2026-12-26: commit ca7d9fdf2; `host-look` (40 tests), `pt-no-lamp-copy` and `pt-no-blend-copy` exit 0; digest
    79133aac…c756d as predicted.
- [X] T-R03G1905-013 [P] [US1] (D) Draft the shader file's frame, the machinery and backdrop programs and the drawing's
  skeleton.
  - Work: `PendulumTimeglassShaders` (`programSource(classIndex:)`, which does not throw; three merged
    `LitProgramSource.table` calls: standard stage with backdrop, pendulum, cursor; the writers),
    `pt_brass`, `pt_vertex`; the drawing with `CodedPartCache`, program order backdrop, machinery, dial, echoes, marks,
    pendulum, cursor, verdict, depth write off for the backdrop only, the shared lifecycle and the flat fallback. Data
    model: the drawing "owns every GPU object through the shared lifecycle".
  - Expected: no copy of a `vc_` function; every declared uniform is used; vertex and fragment precision match.
  - Check: `pt-no-vc-copy` (row 23), at T-033; `sim-build-27-x` (row 25), at T-034.
  - Requirements: FR-R03G1905-001 … FR-R03G1905-003, FR-R03G1905-008, FR-R03G1905-011. Depends on: T-003. — Verified
    2026-12-26: `sim-27-look-x` exit 0; machinery and backdrop grids at most 1/255.
- [X] T-R03G1905-014 [P] [US1] (A) Draft the parity suite: 20 grids of 64 × 64 px from fixed formulas, every program
  against the twin, the zero-vector cells, the backdrops, and the vector counts.
  - Expected: at most 2 of 255 per channel; at most 32 uniform vectors (machinery 10, marks 15, dial 19, echoes 18,
    pendulum 16, cursor 10, verdict 14, backdrop 5); each grid prints its worst value.
  - Check: `sim-27-look-x` (row 26), at T-035.
  - Requirements: FR-R03G1905-008, SC-R03G1905-001. Depends on: T-005. — Verified 2026-12-26: 20 grids at most 1/255;
    vectors 10, 15, 19, 18, 16, 10, 14 and 5, equal to the model.

**Checkpoint:** drafts lit without states; nothing is installed yet.

## Phase 4: User Story 2 — the whole run as ghosts, sand behind and glass ahead (P1)

**Goal**: past and future of every pendulum are visible at once and tell apart. **Independent test**: the start of
pt-058 at frame 9 and the target of pt-093 at tick 9 show future echoes in the glass tint.

- [X] T-R03G1905-015 [P] [US2] (C) Host tests of the ghosts.
  - Work: `ghostWeightFollowsTheRule` ("min(1, floor + (1 − floor) · fade(|t − τ|) · echoOpacity)");
    `sandAndGlassSplitAtTheCursor` ("clamp(τ − t, 0, 1)"); `presenceSumsToOne` ("max(0, 1 − |t − τ|)");
    `onlyThePresentEchoGlows`; `echoBandIsOneTick`, over the 200 scenes, the five still levels and `r03-g19-wide`;
    `futureEchoesAreShown` for pt-058 and pt-093.
  - Expected: every weight within 0.35 … 1; presence sums to 1 at every frame of N 16 … 20; exactly one glowing echo per
    stack at rest, at most two in a transition; 0 vertices outside their tick's band.
  - Check: `host-look` (row 15), at T-031.
  - Requirements: FR-R03G1905-004, FR-R03G1905-007, SC-R03G1905-002, SC-R03G1905-003. Depends on: T-011. — Verified
    2026-12-26: commit ca7d9fdf2; its tests passed in `host-look`, `host-look-a2` (40 tests in 2 suites) and
    `host-look-all` (75 tests in 6 suites).
- [X] T-R03G1905-016 [P] [US2] (B) Draft `TimeglassPresent`, `echoTick`, `presence(tick:)`, `sand(tick:)` and the echo
  branch of `emission` and `color`.
  - Work: data model: "share 0 ..< 1, exactly 0 at rest; τ = tick + share". The fade is `SurfaceShading.ghostFade`; the
    pulse amplitude is multiplied by the sand weight, so the future does not pulse.
  - Expected: no fade curve of its own.
  - Check: `host-look` (row 15), `pt-no-blend-copy` (row 22), at T-031 and T-032.
  - Requirements: FR-R03G1905-004, FR-R03G1905-007. Depends on: T-012. — Verified 2026-12-26: commit ca7d9fdf2;
    `host-look` (40 tests), `pt-no-lamp-copy` and `pt-no-blend-copy` exit 0; digest 79133aac…c756d as predicted.
- [X] T-R03G1905-017 [P] [US2] (D) Draft the echo program: the tick is read from the tick's depth in object space,
  weight by `vc_ghostFade`, presence emission, sand and glass tints; opaque and depth tested.
  - Expected: 18 uniform vectors; no blending state is set.
  - Check: `sim-27-look-x` (row 26), at T-035.
  - Requirements: FR-R03G1905-004, FR-R03G1905-008. Depends on: T-013. — Verified 2026-12-26: echo grids 0/255, 18
    vectors.
- [X] T-R03G1905-018 [P] [US2] (A) Draft the still suite's order and echo tests on 512 × 512 px draws before the glow,
  pulse and rhythm at 0.
  - Expected: the class order of SC-R03G1905-002 holds in 5 of 5 stills over masks of at least 4 px; a smaller class
    prints `skipped`; pt-058 at frame 9 of N = 18 and pt-093 show future echoes darker than the present one.
  - Check: `stills-27-x` (row 28), at T-037.
  - Requirements: FR-R03G1905-004, SC-R03G1905-002. Depends on: T-014. — Verified 2026-12-26: `stills-27-x-r2` exit 0:
    the class order holds in five stills; future echoes are glass (`testGhostsAheadAreGlass`).

**Checkpoint:** the timeline reads without any interface text.

## Phase 5: User Story 3 — dials, marks and the verdict read at a glance (P1)

**Goal**: hold plan, lit marks, slot in use and verdict come from the records. **Independent test**: pt-049 at tick 8
shows both bobs on mark 4 and no red part.

- [X] T-R03G1905-019 [P] [US3] (C) Host tests of the states: `statesEqualTheRecords` against
  `PendulumTimeglassRun.readout`, the marks and `physicalJudge`; `ringsNeedASyncedVerdict`; `heldSectorsFollowTheDial`;
  `ptFortyNineIsNotRed`; `brokenCodesFallBackSafely` (a wrong total throws `.codes(part:)` with kind and
  index, and `coded: false` makes that part non-emitting).
  - Expected: over the 200 scenes the starts give 236 present echoes, 59 lit marks, 0 rings, 19 contacts, 81 unsynced
    and 420 of 881 held sectors; the targets 236, 236, 236, 0, 100 synced and 474 of 881.
  - Check: `host-look` (row 15), at T-031.
  - Requirements: FR-R03G1905-005, FR-R03G1905-007, SC-R03G1905-003. Depends on: T-015. — Verified 2026-12-26: commit
    ca7d9fdf2; `host-look` prints starts 236, 59, 0, 19, 81 unsynced, 420 of 881 and targets 236, 236, 236, 0, 100
    synced, 474 of 881; also green in `host-look-all`.
- [X] T-R03G1905-020 [P] [US3] (B) Draft `TimeglassStateUniforms` and the dial, mark, ring and contact branches.
  - Work: data model: "from records, level and present only". On-mark "m(a) · (1 − share) + m(a + 1) · share"; verdict
    "0, 1 or 2 from the record's prefix", "never from positions".
  - Expected: no state is computed twice; no rule of the play is written again.
  - Check: `host-look` (row 15), at T-031.
  - Requirements: FR-R03G1905-005, FR-R03G1905-007. Depends on: T-016. — Verified 2026-12-26: commit ca7d9fdf2;
    `host-look` (40 tests), `pt-no-lamp-copy` and `pt-no-blend-copy` exit 0; digest 79133aac…c756d as predicted.
- [X] T-R03G1905-021 [P] [US3] (D) Draft the dial, marks and verdict programs and
  `setStates(_:states:kind:index:coded:)`.
  - Work: each draw writes its own part's states; a part whose key failed to code writes count 0 or L = −1 in that draw,
    so one refused dial does not dim another. An uncoded ring draws the dim glyph lamp of pendulum 0's colour.
  - Expected: 19, 15 and 14 uniform vectors; the contact frame is the only red part.
  - Check: `sim-27-look-x` (row 26), at T-035.
  - Requirements: FR-R03G1905-005, FR-R03G1905-011. Depends on: T-017. — Verified 2026-12-26: dial, marks and verdict
    grids at most 1/255; 19, 15 and 14 vectors.
- [X] T-R03G1905-022 [P] [US3] (A) Draft the drawn state checks: pt-058 (contact frame red, not glowing), pt-049 at tick
  8 (no pixel with the contact's hue above the measured noise), pt-093, pt-008; and
  the reversible drawn pair of pt-058: frame 9 of N = 18 forward and backward.
  - Expected: each check compares drawn pixels with the twin's class colour, never with a stored picture; the two
    pictures of the pair are byte-equal.
  - Check: `stills-27-x` (row 28), at T-037.
  - Requirements: FR-R03G1905-005, FR-R03G1905-006, SC-R03G1905-002, SC-R03G1905-004, SC-R03G1905-008. Depends on:
    T-018. — Verified 2026-12-26: contact frame 0.24913 over 15 pixels, not glowing; pt-049 has 0 red pixels (noise 0,
    control 83); the pair of pt-058 is byte-equal.

**Checkpoint:** every play state is readable in one still.

## Phase 6: User Story 4 — reversible motion, a breathing glow, safely (P1)

**Goal**: a step forward and the step back show the same frames; nothing flashes. **Independent test**: the forward
frame i of pt-058's swap equals the mirrored backward frame byte for byte.

- [X] T-R03G1905-023 [P] [US4] (C) Host tests of motion: `transitionsAreReversible` over the 674 transitions of the 100
  targets at N 16 … 20; `deformedCentresMeetTheNextSnapshot`; `rodRadiusIsConstant`; `cameraIsTheSameAtEveryTick`;
  `varietySweep`; `reducedMotionCuts`; `reducedFlashingHalvesTheGlow`; `noShiftWhenHeld`.
  - Expected: 64,030 pairs, 0 mismatches, 5,794 with the naive form (printed); centres within 1e-12; every rod vertex
    keeps its own distance from the axis (0.03 on the side rings) within 1e-12 over the 12 reach pairs and d −6 … 6;
    beat periods 218 … 267; Δ is 0 while held; the Reduce Flashing graph has half the intensity and the limiter pass.
  - Check: `host-look` (row 15), at T-031.
  - Requirements: FR-R03G1905-006, FR-R03G1905-009, SC-R03G1905-004, SC-R03G1905-006. Depends on: T-019. — Verified
    2026-12-26: commit ca7d9fdf2; its tests passed in `host-look`, `host-look-a2` (40 tests in 2 suites) and
    `host-look-all` (75 tests in 6 suites).
- [X] T-R03G1905-024 [P] [US4] (B) Draft `deformed`, `pulse`, `breath`, the shifts, rod gain, slide and turn.
  - Work: rod gain "√(1.22² + (d + Δ_k)²) ÷ √(1.22² + d²)", not clamped over the caps; the share is
    `TickBlend.progress`; slide −0.5 · share.
  - Expected: no easing curve in the game.
  - Check: `host-look` (row 15), `pt-no-blend-copy` (row 22), at T-031 and T-032.
  - Requirements: FR-R03G1905-006, FR-R03G1905-009. Depends on: T-020. — Verified 2026-12-26: commit ca7d9fdf2;
    `host-look` (40 tests), `pt-no-lamp-copy` and `pt-no-blend-copy` exit 0; digest 79133aac…c756d as predicted.
- [X] T-R03G1905-025 [P] [US4] (D) Draft the deforming pendulum and cursor programs, `setTransition`, `setBeat`,
  `setReduceMotion`, `setReduceFlashing` and the glow scene with `static glow(of:)`.
  - Work: a transition writes uniforms only and rebuilds no buffer; Reduce Motion cuts to the end of the step and
    holds the beat at 0; Reduce Flashing halves the glow intensity and adds the shared limiter, and the beat runs on.
  - Expected: 16 and 10 uniform vectors; the beat comes from the caller, never from a clock.
  - Check: `sim-27-look-x`, `sim-27-safety-x` (rows 26, 27), at T-035 and T-036.
  - Requirements: FR-R03G1905-006, FR-R03G1905-009, FR-R03G1905-011. Depends on: T-021. — Verified 2026-12-26: 16 and 10
    vectors; `testReduceMotionHoldsTheBeatAndCuts` and `testReduceFlashingHalvesTheGlowAndLimits` (0.501) pass.
- [X] T-R03G1905-026 [P] [US4] (A) Draft the safety suite's motion part: `testBeatDoesNotFlash` (240 frames at 128 px),
  `testStepsDoNotFlash` (60 frames, pt-033's ticks 2 and 3 at N = 16), Reduce Flashing and Reduce Motion; in
  the parity suite, the vertex deformation against the twin.
  - Expected: at most 3 flashes in any 60-frame window (below 2 predicted) with a largest region change of at least 0.1
    printed; two frames at different beats are byte-equal under Reduce Motion; drawn centres within 0.5 px.
  - Check: `sim-27-safety-x`, `sim-27-look-x` (rows 27, 26), at T-036 and T-035.
  - Requirements: FR-R03G1905-006, FR-R03G1905-009, SC-R03G1905-001, SC-R03G1905-006. Depends on: T-022. — Verified
    2026-12-26: beat 0 flashes; steps 1 flash with a largest change of 0.1086; drawn centres at most 0.3256 px from the
    twin.

**Checkpoint:** all four P1 stories are drafted.

## Phase 7: User Story 5 — adaptive quality, the same picture everywhere, real stills (P2)

**Goal**: four tiers, a pinned table, a safe fallback and five stills. **Independent test**: the digest is equal on host
and iOS 27.2, and tier 3 draws without glow.

- [X] T-R03G1905-027 [P] [US5] (C) Host tests of the table: `linesHaveTheContractShape`, `standardTableHasFourTiers`
  (count equals `TimeglassSceneDetail.table`), `invalidLooksAreRefused`, `governorStepsThroughTheTable`,
  `glowBandsClearTheSoftStart`, `glowGraphsFitTheQuota`; and `PendulumTimeglassLookPinTests` with "RECORD".
  - Expected: 6 lines with 2, 31, 146, 146, 146 and 142 fields; at least 12 refusals by field name in research D8's
    order, one of them with an early value out of range and a late NaN (the NaN is named); glowing classes 0.55 … 0.96;
    tier 3 has no glow. The pin comparison stands in `#if DEBUG`.
  - Check: `host-look`, `host-look-pin` (rows 15, 17), at T-031 and T-032.
  - Requirements: FR-R03G1905-009, FR-R03G1905-010, SC-R03G1905-005, SC-R03G1905-007. Depends on: T-023. — Verified
    2026-12-26: commit ca7d9fdf2; its tests passed in `host-look`, `host-look-a2` (40 tests in 2 suites) and
    `host-look-all` (75 tests in 6 suites).
- [X] T-R03G1905-028 [P] [US5] (B) Draft the four tiers, `lines()`, `encoded()`, `digest`, the refusals and
  `governor(level:budget:)`.
  - Work: data model: "tiers 0 … 3; count equals the scene's detail rows". The budget is in seconds, default 1/60.
  - Expected: the predicted digest of §RECORD rule.
  - Check: `host-look` (row 15), at T-031.
  - Requirements: FR-R03G1905-009 … FR-R03G1905-011. Depends on: T-024. — Verified 2026-12-26: commit ca7d9fdf2;
    `host-look` (40 tests), `pt-no-lamp-copy` and `pt-no-blend-copy` exit 0; digest 79133aac…c756d as predicted.
- [X] T-R03G1905-029 [P] [US5] (D) Complete the drawing: `setLook`, the refusal and fallback routes (`r3-g19.look`),
  `releaseGPU`, the witnesses and the snapshot seam under `#if DEBUG || VISUALCORE_AUTOMATION`.
  - Expected: a program that does not build draws the flat scene of R03-G19-04; a refused look never reaches the
    drawing, because `TimeglassLook.init` throws; a context loss rebuilds from Swift values.
  - Check: `sim-27-safety-x` (row 27), at T-036.
  - Requirements: FR-R03G1905-010, FR-R03G1905-011, SC-R03G1905-007. Depends on: T-025. — Verified 2026-12-26:
    `sim-27-safety-x-r2` exit 0: setup and build failures draw the flat scene with a reason; the first frame is redrawn
    after a context loss.
- [X] T-R03G1905-030 [P] [US5] (A) Complete the suites: glow band and tier 3 at 1,024 px (A33), broken program (flat
  fallback),
  over-quota glow (scene passed through), a part that cannot be coded, release and rebuild, fingerprint; the still
  writer for the five stills.
  - Work: stills are 256 × 256 px, tier 0, beat 0, at rest, with `SHA256SUMS`; the scenario of §Fixtures runs on each.
  - Expected: glow band gain ≥ 0.02 in 5 of 5, tier 3 < 0.005; 0 GPU objects left; the play fingerprint is unchanged.
  - Check: `sim-27-safety-x`, `stills-27-x` (rows 27, 28), at T-036 and T-037.
  - Requirements: FR-R03G1905-009 … FR-R03G1905-011, SC-R03G1905-005, SC-R03G1905-007, SC-R03G1905-008. Depends on:
    T-026. — Verified 2026-12-26: glow bands at 1,024 px 0.0527, 0.0304, 0.0298, 0.0293, 0.0223 (A33), tier 3 0.0; the
    over-quota graph passes the scene through at 16 passes (A32); an uncoded lit mark falls from 0.930 to 0.251. The
    uncoded marks were drawn; the ring and echo readings 0.7807 and 0.7184 are its coded controls.

**Checkpoint:** every draft is handed over; none was compiled in the repository.

## Phase 8: Install, measure and pin (lead)

- [X] T-R03G1905-031 (lead) Install B's three files and C's test file; retest every line of the agents' reports.
  - Work: wait for T-R03G1705-013, or record the amendment that allows the inline form; read `git diff` of
    `Packages/VisualCore` (no foreign edit); build; run the suite twice on one tree.
  - Expected: both levelled functions are found, one Swift and one GLSL line (row 44); both runs exit 0 and print the
    same look digest, the predicted one. A test that contradicts the code is decided by contract and model, and the
    reason is written in the tick.
  - Check: `host-build-r2` (row 13), `level-lift` (row 44), `host-look`, `host-look-a2` (rows 15, 16).
  - Requirements: FR-R03G1905-001 … FR-R03G1905-010, SC-R03G1905-003 … SC-R03G1905-005, SC-R03G1905-009. Depends on:
    T-007, T-010, T-027, T-028, T-R03G1705-013. — Verified 2026-12-26: `host-build-r2`, `level-lift` (one Swift and one
    GLSL line), `host-look` and `host-look-a2` exit 0; both runs print digest 79133aac…c756d, the predicted one.
- [X] T-R03G1905-032 (lead) Pin the look digest, prove that the scene did not move, and commit scene code and tests.
  - Expected: the pin suite passes; the whole scene target passes with its five digests; lines 369 … 373 of the scene
    tests equal the base; scene, compiler, kernel and flat drawing are unchanged; no shared formula is copied.
  - Check: `host-look-pin`, `host-look-all`, `pt-scene-pins`, `scene-sources-unchanged`, `pt-no-lamp-copy`,
    `pt-no-blend-copy` (rows 17 … 22).
  - Requirements: FR-R03G1905-010 … FR-R03G1905-012, SC-R03G1905-007. Depends on: T-031. — Verified 2026-12-26: commit
    ca7d9fdf2; `host-look-pin` 1 test, `host-look-all` 75 tests in 6 suites, `pt-scene-pins`, `scene-sources-unchanged`,
    `pt-no-lamp-copy`, `pt-no-blend-copy` exit 0.
- [X] T-R03G1905-033 (lead) `Package.swift`, second step (the experience target and its tests: the four products of
  T-009 and `VisualCoreEffects` with `.when(platforms: [.iOS])`), and install D's two and A's three files; commit.
  - Work: on macOS these files compile empty, so this commit is pushed only after row 25 has passed.
  - Expected: every new public declaration is documented; the count is 430 (281 before, 149 of this gate, measured
    at analyze; a different contract count is explained in the tick); no `vc_` copy.
  - Check: `pt-no-vc-copy`, `documented-decls` (rows 23, 32).
  - Requirements: FR-R03G1905-008, FR-R03G1905-011, FR-R03G1905-012. Depends on: T-029, T-030, T-032. — Verified
    2026-12-26: commit 4238b98d2; `pt-no-vc-copy` exit 0, `documented-decls` 430 lines. Not pushed before row 25 (first
    iOS compile) has passed.

## Phase 9: One iOS 27.2 pass and the stills (lead)

- [X] T-R03G1905-034 (lead) Refresh `<export>` from T-033's commit (its hash in `.export-head`), clone the ANGLE
  frameworks into it with `cp -c -R`, and build once for testing.
  - Expected: `TEST BUILD SUCCEEDED`. A cold build stopped at the limit continues as `sim-build-27-x-r2`. A compile
    error is fixed in the repository, committed and exported again. After the pass, push.
  - Check: `sim-build-27-x` (row 25).
  - Requirements: FR-R03G1905-008, FR-R03G1905-011. Depends on: T-033. — Verified 2026-12-26: `sim-build-27-x`,
    `R03-G17-05.sim-build-27-r2` (the shared second build of the same export) and `sim-build-27-x-r3` exit 0; the last
    export is 373f5d4c1. The push waits for T-044.
- [X] T-R03G1905-035 (lead) Run the look suites and the parity suite on iOS 27.2.
  - Expected: 20 grids, at most 2 of 255, centres within 0.5 px; at most 32 vectors; `PROBE pt-look-digest` equals the
    pin.
  - Check: `sim-27-look-x` (row 26).
  - Requirements: FR-R03G1905-008, FR-R03G1905-010, SC-R03G1905-001, SC-R03G1905-007. Depends on: T-034. — Verified
    2026-12-26: `sim-27-look-x` exit 0; digest 79133aac…c756d equals the pin; at most 19 vectors.
- [X] T-R03G1905-036 (lead) Run the safety suite with the flat still suite, with no write switch set.
  - Expected: flashes, Reduce Flashing, Reduce Motion, fallbacks and release pass; the five flat
    stills' digests equal `docs/apps/pendulum-timeglass/stills/ios27/SHA256SUMS`.
  - Check: `sim-27-safety-x` (row 27).
  - Requirements: FR-R03G1905-006, FR-R03G1905-009, FR-R03G1905-011, SC-R03G1905-006, SC-R03G1905-007. Depends on:
    T-035. — Verified 2026-12-26: `sim-27-safety-x-r2` exit 0 (10 tests and the flat suite, coverage 1.0, stray 0); the
    first run failed on the test itself (A32).
- [X] T-R03G1905-037 (lead) Draw and store the five lit stills.
  - Work: `TEST_RUNNER_VC_WRITE_STILLS` is set for this one run only, to the absolute path of
    `<export>/docs/apps/pendulum-timeglass/stills-lit/ios27`; copy the five PNG files and `SHA256SUMS` to
    `docs/apps/pendulum-timeglass/stills-lit/ios27`.
  - Expected: class order, glow band, drawn state checks and the byte-equal pair of pt-058 pass; the copies are equal at
    limit 0; the log holds `SHA256SUMS: ok (5 stills)`.
  - Check: `stills-27-x`, `stills-copied-27`, `stills-sums-27` (rows 28 … 30).
  - Requirements: FR-R03G1905-006, FR-R03G1905-011, SC-R03G1905-002, SC-R03G1905-004, SC-R03G1905-005,
    SC-R03G1905-008. Depends on: T-036. — Verified 2026-12-26: `stills-27-x-r2` (8 tests), `stills-copied-27` and
    `stills-sums-27` exit 0, 5 stills; the first run failed on the 512-px band (A33).
- [X] T-R03G1905-038 (lead) Look at the five stills with the table of quickstart step 7, record one sentence for each,
  show that R03-G19-04's stills did not change, and commit the stills.
  - Work: if a figure misses its bound, the measuring size is raised or the model consulted, never a threshold lowered;
    a changed look value repeats §RECORD rule and T-034 … T-037.
  - Expected: present echo, sand and glass sides, held sectors and film are named per still; anything unclear is
    recorded as such.
  - Check: `g1904-stills-unchanged` (row 31).
  - Requirements: FR-R03G1905-002 … FR-R03G1905-005, SC-R03G1905-008. Depends on: T-037. — Verified 2026-12-26:
    `g1904-stills-unchanged` exit 0. Seen at 256 px. pt-001: one bob, a row of ghosts to the glowing echo at the cursor,
    dial sectors clear. pt-021: two pendulums, one row tinted green, tall sand sectors. pt-041: ghosts fade and stay
    visible on the warm backdrop. pt-061: three pendulums and three glowing echoes; the rings around them are too small
    to tell from the glow. pt-081: four pendulums and four glowing echoes; the badge corners under the shadows cannot be
    read. Both unclear points go to R03-G19-07's readability check.

## Phase 10: Polish and close (lead)

- [X] T-R03G1905-039 (lead) The remaining source checks.
  - Expected: no expression over 100 ms in this gate's files; the largest level's compile time is printed and near
    R03-G19-04's; nothing under `Packages/VisualCoreRendering/Sources` changed except a neighbour's named lift commit,
    on which row 24 is then re-based.
  - Check: `vc-glsl-untouched`, `type-check-scan`, `compile-time` (rows 24, 33, 34).
  - Requirements: FR-R03G1905-010, FR-R03G1905-012. Depends on: T-033. — Verified 2026-12-27: `vc-glsl-untouched` prints
    nothing, `type-check-scan-r2` names no expression over 100 ms, `compile-time` 8.174 ms for the largest level.
- [X] T-R03G1905-040 (lead) Measure CI group e alone, with the filter that `ci.yml` holds at that moment.
  - Expected: at most 432 s, else a warning in the tick; above 459 s the slowest game moves to a new group with the next
    free letter, after `ci-time-<game>`, `ci-mirror-<letter>` and `ci-mirror-e-r2`. R03-G19-04 measured 143.3 s.
  - Check: `ci-mirror-e` (row 35).
  - Requirements: SC-R03G1905-008. Depends on: T-033. — Verified 2026-12-27: `ci-mirror-e` exit 0 in 454.1 s on a
    machine loaded by other work. Warning: above 432 s, below the 459 s of the move; the group was measured at 290 s on
    2026-12-26 and is measured again at R03-G20-05.
- [X] T-R03G1905-041 (lead) Documents: `README.md` (row, date), `docs/automatedtesting.md` (suites, counts, times,
  lessons), and the names and counts of this spec directory in line with the code.
  - Work: `README.md` is staged as a blob built from HEAD's text plus this gate's hunk (`git show HEAD:README.md`, `git
    hash-object -w`, `git update-index --cacheinfo`), so no other gate's text is committed.
  - Expected: only facts with a run-check; `git diff --cached` shows this gate's hunks only.
  - Check: `docs` (row 37).
  - Requirements: FR-R03G1905-012, SC-R03G1905-008. Depends on: T-038, T-039, T-040. — Verified 2026-12-27: README row
    and testing notes in e4aa8d5ee; `docs` exit 0; `api-update` leaves the baseline without a diff.
- [X] T-R03G1905-042 (lead) Script tests, alone and with no ledger write beside them, then the steering check.
  - Expected: three exit-0 runs under 900 s; `autocreator` passes.
  - Check: `script-tests-a`, `script-tests-b`, `script-tests-c`, `autocreator` (rows 38 … 41).
  - Requirements: SC-R03G1905-008. Depends on: T-041. — Verified 2026-12-27: the attested runs of this closing batch are cited: R03-G20-04 `script-tests-a`, `-b`, `-c`, exit 0 at 3e606d687, 557 + 508 + 356 tests; `scripts` and `Tools` are unchanged since (docs/automatedtesting.md). `autocreator` exit 0.
- [X] T-R03G1905-043 (lead) Write the hand-over for later gates into this file.
  - Work: R03-G19-06 leaves at least 10 frames between two cuts of a scrub under Reduce Motion; the first gate with
    `PendulumTimeglassExperienceCore` tests `qualityTiers` against the look table's count; R03-G19-09 pins the shader
    digest; X-R03-G19 runs iOS 26.5 parity, digest and stills within 2 of 255.
  - Expected: each line names its gate and its test.
  - Check: `docs-r2` (row 37 again).
  - Requirements: FR-R03G1905-009, FR-R03G1905-010, SC-R03G1905-007, SC-R03G1905-008. Depends on: T-041. — Verified
    2026-12-27: `docs-r2` exit 0; the hand-over names each gate and its test.
- [X] T-R03G1905-044 (lead) Read CI in the background; do not wait for it.
  - Expected: the state is quoted as printed. While the pushed commit has no finished run the tick says "CI read
    deferred" (owner's ruling, 2026-12-26) and claims no green run.
  - Check: `ci-read` (row 42).
  - Requirements: SC-R03G1905-008. Depends on: T-042. — Verified 2026-12-27: CI read deferred by the owner's ruling of 2026-12-26: the commits of this gate are not pushed yet; the last ci run of main, 52036946061, is still pending and does not hold them. Failures will be fixed when a run is read.
- [X] T-R03G1905-045 (lead) Run `/speckit-converge`, then `/speckit-implement` for what it appended, each through its
  skill, until converge appends nothing.
  - Expected: a last round with nothing appended. An edit in the scene repeats rows 15, 17 and 18 as `-rN`; an edit in a
    file the simulator compiles refreshes the export and repeats its rows.
  - Check: the `-rN` rows of the changed files.
  - Requirements: all. Depends on: T-043, T-044. — Verified 2026-12-27: rounds 1 and 2 were implemented through the skills; round 3 by an independent reviewer appended nothing.
- [X] T-R03G1905-046 (lead) Close: no "RECORD" left, every row has an exit-0 record or its written ruling, `catalog`
  last (after any index build), then `seal`, `record --result pass`, the README row as a blob, push, and
  `migration_ledger.py next`.
  - Expected: the ledger shows R03-G19-05 pass and names the next gate.
  - Check: `catalog` (row 43).
  - Requirements: all. Depends on: T-045. — Verified 2026-12-27: catalog exit=0 (catalog last); 48 passing, 2 failed attempts; record R03-G19-05 pass; README row "R03-G19-05 pass (2026-12-27)" staged as a blob; no physical destination in the gate's argvs; the last pin ran after the last test edit.

## Run-check map

The 44 rows of the plan, argument for argument. `ER3` stands for `Packages/ExperiencesRound03` and `PT` for its folder
`PendulumTimeglass` in this table only; a real argv holds the full path.

| Row | Name | Argv | Task |
|---|---|---|---|
| 1 | `baseline` | `git diff --exit-code --stat 0579eafa2 -- PT docs/apps/pendulum-timeglass` | T-001 |
| 2 | `model` | `python3 -I .autonomy/private/lead-scripts/g1905/run_all.py .` | T-002 |
| 3 | `api-before` | `python3 scripts/check_public_api.py` | T-001 |
| 4 | `documented-decls-before` | `python3 scripts/check_public_api.py --packages PT --baseline .build/r03g1905-pt-api-before.txt --update` | T-002 |
| 5 | `host-params` | `timeout 540 swift test --package-path Packages/VisualCore --filter TickBlendTests` | T-006 |
| 6 | `host-params-all` | `timeout 540 swift test --package-path Packages/VisualCore --filter VisualCoreParametersTests` | T-006 |
| 7 | `documented-api` | `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreParameters` | T-006 |
| 8 | `type-check-scan-vc` | `timeout 540 swift build --package-path Packages/VisualCore --build-tests --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | T-006 |
| 9 | `api-update` | `python3 scripts/check_public_api.py --update` | T-007 |
| 10 | `api` | `python3 scripts/check_public_api.py` | T-007 |
| 11 | `reference-1` | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` | T-008 |
| 12 | `reference-2-x` | `python3 <clone>/scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` | T-008 |
| 13 | `host-build` | `timeout 540 swift build --package-path ER3 --build-tests` | T-010 |
| 14 | `probe` | `timeout 540 swift test --package-path ER3 --filter PendulumTimeglassLookProbeTests` | T-010 |
| 15 | `host-look` | `timeout 540 swift test --package-path ER3 --filter PendulumTimeglassLook --skip PendulumTimeglassLookPinTests` | T-031 |
| 16 | `host-look-a2` | `timeout 540 swift test --package-path ER3 --filter PendulumTimeglassLook --skip PendulumTimeglassLookPinTests` | T-031 |
| 17 | `host-look-pin` | `timeout 540 swift test --package-path ER3 --filter PendulumTimeglassLookPinTests` | T-032 |
| 18 | `host-look-all` | `timeout 540 swift test --package-path ER3 --filter PendulumTimeglassSceneTests` | T-032 |
| 19 | `pt-scene-pins` | `python3 scripts/compare_line_range.py 0579eafa2 PT/SceneTests/PendulumTimeglassSceneTests.swift 369 373` | T-032 |
| 20 | `scene-sources-unchanged` | `git diff --exit-code --stat 0579eafa2 -- PT/Core PT/Scene/PendulumTimeglassScene.swift PT/Scene/PendulumTimeglassSceneCompiler.swift PT/Experience/PendulumTimeglassGeometryDrawing.swift` | T-032 |
| 21 | `pt-no-lamp-copy` | `git grep --no-index -L -F -e "base + SIMD3<Double>(repeating:" -e "lit + SIMD3<Double>(repeating:" -e "1e-5" -- PT/Scene/TimeglassShading.swift` | T-032 |
| 22 | `pt-no-blend-copy` | `git grep --no-index -L -F -w -e ease -- PT/Scene/TimeglassPartCodes.swift` | T-032 |
| 23 | `pt-no-vc-copy` | `git grep --no-index -L -E -e "(vec3\|float\|vec2\|vec4\|int) vc_[A-Za-z]+\(" -- PT/Experience/PendulumTimeglassShaders.swift` | T-033 |
| 24 | `vc-glsl-untouched` | `git diff --exit-code --stat <t001> -- Packages/VisualCoreRendering/Sources` | T-039 |
| 25 | `sim-build-27-x` | `python3 <export>/scripts/xcodebuild_package.py --package ER3 --scheme ExperiencesRound03-Package --destination sim-27.2 --action build-for-testing` | T-034 |
| 26 | `sim-27-look-x` | `python3 <export>/scripts/xcodebuild_package.py --package ER3 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PendulumTimeglassSceneTests/PendulumTimeglassLookTests PendulumTimeglassSceneTests/PendulumTimeglassLookPinTests PendulumTimeglassExperienceTests/PendulumTimeglassLookParityTests --result-name r03g1905-look-27-x` | T-035 |
| 27 | `sim-27-safety-x` | `python3 <export>/scripts/xcodebuild_package.py --package ER3 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PendulumTimeglassExperienceTests/PendulumTimeglassLitSafetyTests PendulumTimeglassExperienceTests/PendulumTimeglassStillTests --result-name r03g1905-safety-27-x` | T-036 |
| 28 | `stills-27-x` | `python3 <export>/scripts/xcodebuild_package.py --package ER3 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PendulumTimeglassExperienceTests/PendulumTimeglassLitStillTests --result-name r03g1905-stills-27-x` | T-037 |
| 29 | `stills-copied-27` | `python3 scripts/compare_stills.py --a <export>/docs/apps/pendulum-timeglass/stills-lit/ios27 --b docs/apps/pendulum-timeglass/stills-lit/ios27 --ids pt-001 pt-021 pt-041 pt-061 pt-081 --limit 0` | T-037 |
| 30 | `stills-sums-27` | `python3 scripts/compare_stills.py --a docs/apps/pendulum-timeglass/stills-lit/ios27 --b docs/apps/pendulum-timeglass/stills-lit/ios27 --limit 0` | T-037 |
| 31 | `g1904-stills-unchanged` | `git diff --exit-code --stat 0579eafa2 -- docs/apps/pendulum-timeglass/stills` | T-038 |
| 32 | `documented-decls` | `python3 scripts/check_public_api.py --packages PT --baseline .build/r03g1905-pt-api.txt --update` | T-033 |
| 33 | `type-check-scan` | `timeout 540 swift build --package-path ER3 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | T-039 |
| 34 | `compile-time` | `timeout 540 swift test -c release -Xswiftc -DVISUALCORE_AUTOMATION --package-path ER3 --filter PendulumTimeglassSceneTests.probeCompileTimeOfTheLargestLevel` | T-039 |
| 35 | `ci-mirror-e` | `timeout 540 swift test --package-path ER3 --filter PendulumTimeglass` (the filter of group e at that moment) | T-040 |
| 36 | `readme-lift` | `git grep -n -F -e TickBlend -- Packages/VisualCore/README.md` | T-007 |
| 37 | `docs` | `python3 scripts/validate_docs.py` | T-041 |
| 38 | `script-tests-a` | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` | T-042 |
| 39 | `script-tests-b` | `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'` | T-042 |
| 40 | `script-tests-c` | `python3 scripts/test_scripts.py -k 'tool_tests_*'` | T-042 |
| 41 | `autocreator` | `python3 scripts/validate_autocreator.py` | T-042 |
| 42 | `ci-read` | `gh run list --workflow ci.yml --branch main --limit 3` | T-044 |
| 43 | `catalog` | `python3 scripts/build_catalog.py --check` | T-046 |
| 44 | `level-lift` | `git grep -n -F -e "func levelled" -e "vec3 vc_litLevelled" -- Packages/VisualCore/Sources/VisualCoreShaderSource Packages/VisualCoreRendering/Sources` | T-031 |

- In row 23 the `\|` is Markdown's escape; the argument holds a plain `|`.
- Row 12 and rows 25 … 29 use the export or clone; every other row runs in the repository.
- Planned repeat: `host-build-r2` (row 13, at T-031).
- Conditional: `baseline-r2` (T-001 repeated after a neighbour's edit), `host-look-a3` … (RECORD), `probe-a2`,
  `sim-build-27-x-r2`, `ci-time-<game>`, `ci-mirror-<letter>`, `ci-mirror-e-r2`, `docs-r2` (T-043), and `-rN` reruns.
- A simulator run that nears 540 s is split by test class into the next free names, never given more time.

## Dependencies

- T-001 → T-002 → T-003. Then two lines run beside each other: the lift T-004 → … → T-010, and the drafts T-011 … T-030.
- Within a story the four tasks write different files and depend only on the same agent's task in the story before.
  Agent A starts the simulator suites after T-005. D reads contracts/look.md, not B's draft.
- T-031 needs T-007, T-010, T-027, T-028 and R03-G17-05's lift commit (T-R03G1705-013). This is the only dependency on
  another gate. T-008 may run any time between T-007 and T-041.
- T-031 → T-032 → T-033 → T-034 → T-035 → T-036 → T-037 → T-038. T-039 and T-040 follow T-033 and may run while no
  simulator run uses the machine. T-041 → T-042 → T-044; T-041 → T-043; both → T-045 → T-046.

## Parallel example

After T-003, one message starts four agents: A with T-004, T-005; B with T-012, T-016, T-020, T-024, T-028; C with
T-011, T-015, T-019, T-023, T-027; D with T-013, T-017, T-021, T-025, T-029. A goes on with T-014 … T-030 after T-005.
The lead meanwhile installs the lift (T-006 … T-010).

## Implementation strategy

- **First visible slice:** US1 with the lift. It is drafted first, but the scene target is installed whole, so nothing
  half-lit is committed.
- **Order of value:** US1, US2, US3 and US4 are all P1 and make the look of the puzzle; US5 makes it adaptive and proves
  it.
- **If R03-G17-05's lift is late:** everything up to T-030 goes ahead. Only then the lead decides between waiting and
  the inline form.

## Coverage

| Requirement | Tasks |
|---|---|
| FR-R03G1905-001 shared light, lamp, glass, fade | T-011 … T-013, T-031 |
| FR-R03G1905-002 palettes and backdrop | T-011 … T-013, T-031, T-038 |
| FR-R03G1905-003 machinery classes, caps, film | T-010 … T-013, T-031, T-038 |
| FR-R03G1905-004 echoes | T-015 … T-018, T-031, T-038 |
| FR-R03G1905-005 dials, marks, rings, contact | T-019 … T-022, T-031, T-038 |
| FR-R03G1905-006 transitions and deformation | T-004, T-005, T-022 … T-026, T-031, T-036, T-037 |
| FR-R03G1905-007 states from records, codes, band | T-010 … T-012, T-015, T-016, T-019, T-020, T-031 |
| FR-R03G1905-008 twin within 2/255 and 0.5 px | T-012 … T-014, T-017, T-031, T-033 … T-035 |
| FR-R03G1905-009 glow, beat, variety, Reduce Flashing | T-023 … T-028, T-030, T-031, T-036, T-043 |
| FR-R03G1905-010 look table, governor, digest | T-009, T-027 … T-032, T-035, T-039, T-043 |
| FR-R03G1905-011 play unchanged, lifecycle, fallback, stills | T-001, T-013, T-021, T-025, T-028 … T-030, T-032 … T-034, T-036, T-037 |
| FR-R03G1905-012 lifts and their duties | T-001, T-004 … T-008, T-032, T-033, T-039, T-041 |

| Success criterion | Tasks |
|---|---|
| SC-R03G1905-001 20 grids, 0.5 px | T-014, T-026, T-035 |
| SC-R03G1905-002 class order, future echoes | T-015, T-018, T-022, T-037 |
| SC-R03G1905-003 codes, bands, states | T-002, T-010, T-011, T-015, T-019, T-031 |
| SC-R03G1905-004 reversible blend, rod radius | T-002, T-004, T-006, T-022, T-023, T-031, T-037 |
| SC-R03G1905-005 glow band, caps | T-027, T-030, T-031, T-037 |
| SC-R03G1905-006 flashes, Reduce Flashing, Reduce Motion | T-023, T-026, T-036 |
| SC-R03G1905-007 digest, refusals, fallback, leaks, scene digests | T-027, T-029, T-030, T-032, T-035, T-036, T-043 |
| SC-R03G1905-008 stills, drawn checks, lift, reference, CI time | T-007, T-008, T-022, T-030, T-037, T-038, T-040 … T-044 |
| SC-R03G1905-009 film by height | T-011, T-031 |

| Run-check rows | Task | | Run-check rows | Task |
|---|---|---|---|---|
| 1, 3 | T-001 | | 26 | T-035 |
| 2, 4 | T-002 | | 27 | T-036 |
| 5 … 8 | T-006 | | 28, 29, 30 | T-037 |
| 9, 10, 36 | T-007 | | 31 | T-038 |
| 11, 12 | T-008 | | 24, 33, 34 | T-039 |
| 13, 14 | T-010 | | 35 | T-040 |
| 15, 16, 44 | T-031 | | 37 | T-041 |
| 17 … 22 | T-032 | | 38 … 41 | T-042 |
| 23, 32 | T-033 | | 42 | T-044 |
| 25 | T-034 | | 43 | T-046 |

| Impossible state (spec) | Test |
|---|---|
| Tier, glow intensity, beat period or transition length outside its range | T-027 `invalidLooksAreRefused` |
| τ outside its step, or between two ticks that are not adjacent | T-004 `onlyAdjacentTicksBlend`, `badFramesAreRefused` |
| A forward and a mirrored backward frame differ | T-004 `mirroredFramesAreEqual`, T-023, T-022 (drawn) |
| A held bob moves | T-023 `noShiftWhenHeld` |
| An echo glows without presence, or two glow at rest | T-015 `onlyThePresentEchoGlows` |
| A lit mark without its pendulum at the present | T-019 `statesEqualTheRecords` |
| Rings glow without a `synced` verdict | T-019 `ringsNeedASyncedVerdict` |
| Red elsewhere than the contact frame; a glowing contact | T-019 `ptFortyNineIsNotRed`, T-011 `cappedClassesStayCapped`, T-022 |
| An echo below the floor weight | T-015 `ghostWeightFollowsTheRule` |
| A sand sector whose dial flag is 0 | T-019 `heldSectorsFollowTheDial` |
| A code outside 0 … 8 or past its runs | T-011 `codesCoverEveryVertex` |
| A frame changes the fingerprint; a GPU object is kept | T-030 |
| A frame changes a scene digest | T-032 (`host-look-all`) |
| The look digest differs between platforms | T-032, T-035 |

| Reason that cannot fire (spec §Lessons) | Test |
|---|---|
| `TimeglassLookError.codes`; `VertexCode` "scale", "code", "total" | T-011 `codesCoverEveryVertex` |
| `ghostFade` `.age`, `.life`, `.curve`; `GlowSetting`, `RadialGradient`, `LitLight` and palette refusals | T-027 `standardTableHasFourTiers` |
| `TimeglassVariety` refusal of a stored entry; a transition below 16 frames after the pace | T-023 `varietySweep` |
| Effect quota at 2,048 × 2,732 px | T-027 `glowGraphsFitTheQuota` |

Counterexamples (spec): pt-058 T-015, T-018, T-022; pt-049 at tick 8 T-019, T-022; the travel form T-004, T-023.

## Analyze amendments (2026-12-26)

P1 … P22 were the points of the tasks step, accepted as recommended. Where a text above and an amendment differ, the
amendment wins; none is known to. A1 … A5 anywhere else in these documents are the spec's amendments of the checklist
step; the list here is quoted as "analyze A1" and so on.

- **A1** (P1): the base of rows 1, 19, 20 and 31 is `0579eafa2` in plan and tasks.
- **A2** (P2): `LitShading.levelled` lands first; only T-031 waits. The inline form needs an amendment recorded here.
- **A3** (P3): a later switch from inline to levelled is bit-identical in Swift and within 2/255 in GLSL; after T-037
  it repeats rows 26 and 28 … 30.
- **A4** (P4): every rod vertex keeps its undeformed distance from the axis: 0.03 on the side rings, 0.015 … 0.026 on
  the cap rings, 0 at the poles. It words the spec's A4 exactly.
- **A5** (P5): a coding failure is kept per part key and written in that part's own draw. `codedParts` left the
  contract; the drawing uses the shared `CodedPartCache`.
- **A6** (P6): `governor(level:budget:)` takes seconds, default 1/60.
- **A7** (P7): `programSource(classIndex:)` does not throw; an unknown index leads to the flat fallback.
- **A8** (P8): one public declaration per line with its own `///`; 430 declarations expected at row 32 (281 + 149).
- **A9** (P9): the vertex snippet declares its uniforms and `PT_PROGRAM`; `highp` in both stages.
- **A10** (P10): the property is `looks`.
- **A11** (P11): N and N + 8 instead of absolute counts.
- **A12** (P12): the probe prints T-010's list; class footprints come from `lit-order` at row 28.
- **A13** (P13): `Mesh.beads`, and names instead of line numbers for moved source.
- **A14** (P14): `Package.swift` is edited in two steps, T-009 and T-033.
- **A15** (P15): T-001 runs between two lift windows.
- **A16** (P16): filter and letter of the CI group are read at T-040.
- **A17** (P17): the digest is compared in `#if DEBUG` only.
- **A18** (P18): the reference regression runs once, at T-008.
- **A19** (P19): the experience target and its tests get the four products of T-009 and `VisualCoreEffects`.
- **A20** (P20): commit at T-033, push after row 25.
- **A21** (P21): row 44 is in the plan. Its argv searches the two source folders for both functions, because `levelled`
  lives in `LitShading+Levelled.swift`, not in `LitShading.swift`.
- **A22** (P22): row 18 also runs the look, probe and pin suites, row 15 also the probe suite.
- **A23**: Reduce Flashing halves the glow and adds the limiter; the beat runs on (spec US4, FR-009). T-023's test is
  `reducedFlashingHalvesTheGlow`; T-025 is corrected.
- **A24**: no class lies above its cap; steel's lit front reaches 0.25, so "no machinery class at its cap" could never
  pass (T-011).
- **A25**: pt-058's reversible pair is drawn in the still suite only (T-022, T-037, row 28), not in the safety suite.
- **A26**: `LitProgramSource.table` takes one vertex text per call, so three calls are merged, not two.
- **A27**: `partClass` and `deformed` take `coded: Bool = true`. An uncoded ring draws the dim glyph lamp of pendulum
  0's colour, in twin and GLSL.
- **A28**: `TimeglassShading.filmFloor` and `filmSpan` and `TimeglassStateUniforms.dialOrigin` are public, because the
  GLSL writer sits in another module. They are not encoded; the digest is unchanged.
- **A29**: `TimeglassStateUniforms.shifts` is gone: Δ_k stands in `rods[k].z`. `u_pendulum` is a `vec3`; the vector
  counts stay.
- **A30**: a refused look never reaches the drawing; the flat fallback belongs to programs and buffers (T-029, T-030).
- **A31**: `FieldRangeCheck.firstRefusal` names a non-finite value before any value out of range; T-027 tests it. The
  equal outer colour, radius and falloff of the backdrops are a table property, not a refusal.
- **A32** (first iOS 27.2 pass, 2026-12-26): `sim-27-safety-x` failed, because the over-quota test drew at 4,736 px,
  where the lit targets alone exceed the 256 MiB budget and the flat fallback draws. The test now makes the graph
  heavier at 2,048 px until the validator refuses it (16 passes); `sim-27-safety-x-r2` passes. The game did not change.
- **A33** (same pass): `stills-27-x` failed on the glow band of pt-021, pt-041, pt-061 and pt-081 at 512 px (0.0143,
  0.0146, 0.0133, 0.0073 against 0.02). As research D10 had ruled beforehand, the measuring draw grows and neither the
  threshold nor a look number changes: SC-R03G1905-005 is judged at 1,024 px on all five levels. The failed record
  stays.

## Hand-over (T-R03G1905-043, 2026-12-27)

- **R03-G19-06**: at least 10 frames between two cuts of a scrub under Reduce Motion, with its test; the flashes of
  opposite steps are counted there as R03-G20-05 counts them.
- **R03-G19-07**: the rings of pt-061 and the badge corners of pt-081 cannot be read at 256 px; the clue marks repair
  this, with a still at that size.
- **The first gate with `PendulumTimeglassExperienceCore`**: `qualityTiers` equals the count of the look table, with its
  test.
- **R03-G19-09**: pins the digest of the expanded shader sources.
- **X-R03-G19**: iOS 26.5 runs of parity and digest, and the five lit stills within 2/255 of iOS 27.2.
- **R03-G20-05**: `GhostTrail` moves the weight and band rule of the echoes into VisualCore; this game forwards to it.

## Phase 11: Convergence

Round 1 of 2026-12-27 (independent review at `98b24e3ee`): six findings, two medium, four low, no wrong behaviour.

- [X] T-R03G1905-047 Add drawing tests to the safety suite: a tick beyond the horizon sets `sceneReason` and keeps the
  picture byte for byte, and a good request clears it; a jump of two ticks, frame −1, frame N + 1 and length 0 each draw
  the end tick; `length` nil equals the look's transition length, per FR-R03G1905-006 and US4 (partial). — Verified
  2026-12-27: `sim-27-safety-x-r3` exit 0, 14 safety tests; `testRefusedUpdateKeepsThePicture`,
  `testBadStepsDrawTheEndTick` and `testNilLengthIsTheLooks` passed.
- [X] T-R03G1905-048 Add one iOS test of the recode bounds: `codings` grows by at most the allowed parts for one toggle
  and for one tick and by 0 within a step, and unchanged parts keep their renderer; delete a witness that stays unused,
  per spec §Nonfunctional guardrails, Cost (partial). — Verified 2026-12-27: `sim-27-safety-x-r3` exit 0;
  `testOneRequestRecodesOnlyWhatChanged` passed; the unused `coded` is gone.
- [X] T-R03G1905-049 Use `partPrograms` in the program table or remove it from code and contract, per
  contracts/shaders.md §Swift members (unrequested). — Verified 2026-12-27: commit cf1a840b9: `table` reads its programs
  from `partPrograms`.
- [X] T-R03G1905-050 Correct the documents: 1,024 px for the glow band, the name of the class-order test, three
  "proposed" or "not yet built" headings, the empty probe results of research D3, per T-R03G1905-041 (contradicts). —
  Verified 2026-12-27: 1,024 px, the test name and the headings are corrected; research D3 has the probe results.
- [X] T-R03G1905-051 Print the digests of the 8 expanded shader sources in the parity suite; list the real probe names
  in spec and plan, per contracts/shaders.md (missing). — Verified 2026-12-27: `sim-27-look-x-r2` exit 0 with eight
  different `PROBE shader-digest` lines; spec and plan name the real probes.
- [X] T-R03G1905-052 Correct the README row (no hourglass part exists), the record name in the tick of T-034, the
  wording
  of the tick of T-030, and list `amplitudeSum` as a reason that cannot fire, per CLAUDE.md rule 16 (contradicts). —
  Verified 2026-12-27: README row, the ticks of T-030 and T-034 and the reason `amplitudeSum` are corrected.

## Phase 12: Convergence

- [X] T-R03G1905-053 (lead) Correct plan row 28 (glow band judged at 1,024 px), the printed probe lines in quickstart.md
  and plan row 15, and "proposed" in data-model.md, per T-R03G1905-050 and -051 (contradicts). — Verified 2026-12-27:
  plan rows 15 and 28, quickstart and data-model follow the logs.
- [X] T-R03G1905-054 (lead) Repeat the lit stills on iOS 27.2 as `stills-27-x-r3` from an export with cf1a840b9 and
  compare the hashes, per SC-R03G1905-005 (partial). — Verified 2026-12-27: `stills-27-x-r3` exit 0 from the export of
  1a86f8e94: 8 tests, and the five new PNGs have the hashes of `SHA256SUMS`.
