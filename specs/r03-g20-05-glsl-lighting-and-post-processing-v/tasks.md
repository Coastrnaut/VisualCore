# Tasks: R03-G20-05 — Time-Lock Labyrinth: GLSL lighting and post-processing visual signature

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/look.md](contracts/look.md), [contracts/shaders.md](contracts/shaders.md),
[contracts/ghost-trail.md](contracts/ghost-trail.md), [quickstart.md](quickstart.md),
[checklists/look.md](checklists/look.md) (41 of 41; its corrections F1 … F22 are in the documents and bind here).
§Analyze amendments lists what the analyze step changed: A1 … A20 and P1 … P14

**Format**: `- [ ] T-R03G2005-NNN [P?] [USn?] (owner) title`, then Files, Work, Expected, Check, Requirements and
Depends on. `[P]` runs beside the other owners' open tasks, because it writes other files; `[USn]` names the user story
of spec.md; the owner is the lead or one agent A … D. `T-0NN` is short for `T-R03G2005-0NN`.

**No device and no owner tasks.** Frame time, thermal behaviour, memory and the look on D1 → D2 → D3 belong to the
device campaign after ImplementationLock-100 (`guard-device`; D3 is never updated from iPadOS 26.5). No argv here names
a physical destination, and no simulator figure is a device figure. Every iOS 26.5 run of this look is X-R03-G20's; the
two iOS 26 steps inside row 13 belong to the ProjectM reference regression, not to this look.

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G20-05 --name <name> --timeout 540 --
  <argv>`; the three script-test runs take `--timeout 900`. "Row n" is a row of plan.md §Run-checks. The task that owns
  a row writes its argv out.
  - Argument lists only: no shell wrapper, pipe, redirection or inline script. Relative paths only. A new name for
    every run.
  - Quotes around an argument are for the shell. A `|` in a quoted value is alternation inside one argument.
  - A rerun takes the next free `-rN`; a third digest run is `host-look-a3`. Planned names are `host-build-r2` and
    `docs-r2`, so their reruns start at `-r3`. A failed record stays. A rerun of a simulator row gives `--result-name`
    the same suffix, because an existing bundle stops the run.
  - The write switch `TEST_RUNNER_VC_WRITE_STILLS` lives in the shell environment of rows 16 and 34 alone, never in an
    argv, and is unset before every other simulator row.
- **Exit 0 is not enough.** Rows 2, 3, 19, 21 … 23, 29, 32 … 34, 39, 41, 42 and 48 exit 0 on a bad finding too: the tick
  quotes their output. A filter or an `--only-testing` name that matches nothing also exits 0, so the tick quotes the
  number of tests of every bundle. A smaller number than the one named here fails the row; a test added later changes
  the number here first.
- **Ticks:** a box is ticked only after `exit=0` was read in the run-check record, never chained after an unread run.
  The tick names the date, the checks and every count as the log prints it. An agent's report is never evidence.
  `scripts/tick_task.py` commits the whole tree, so ticks go into the commit of their step by hand. No tick, run-check
  or ledger write happens while script tests of any gate run.
- **`<t001 commit>`** is the last commit that touched the game at T-001, `32cb0603b` at tasks time. R03-G20-04 still has
  open converge tasks: when one of them commits a change under the paths of row 1, 26 or 27, that commit takes its
  place, it is named in the tick, and rows 1, 5, 26 and 27 run again as `-rN`. If the pinned lines moved, row 26 names
  the new line numbers.
- **`<lift commit>`** is T-010's commit. When another gate's lift lands in `Packages/VisualCoreRendering/Sources` before
  row 37, the row is re-based on that commit and the tick names it.
- **N** is the count that row 4 prints at T-001 (6,597 at tasks and at analyze time). After the lift it is N + 6 (5
  lines and `windowShare`, A21). A lift
  that another gate commits in between is named in the tick and added to N.
- **`<export>`, `<clone>`, `<scratch>`:** a `git archive HEAD` export, an APFS clone of the repository and a scratch
  folder, all outside the Documents folder and written as relative paths. The real path stands only in the attested
  argv. The export is shared by several gates: it is refreshed only when no run of another gate uses it. Its
  `.export-head` holds the commit's hash; the lead reads that file before each of rows 14 … 16 and 31 … 35, and another
  hash than this gate's stops the row.
- **Paths:** `TL` is `Packages/ExperiencesRound03/TimeLockLabyrinth`, `PT` is
  `Packages/ExperiencesRound03/PendulumTimeglass`, `VC` is `Packages/VisualCore`,
  `VR` is `Packages/VisualCoreRendering`. Argvs are in full.
- **Order:** tests are drafted from the contracts and the model, never from the implementation. A Swift target compiles
  only as a whole, so the drafts of US1 … US5 are installed together (host T-035, iOS T-037); each story's tests are
  named in its phase and read there.

### The lift window

- The lift, the forwarding in Pendulum Timeglass and their proofs are **one window**: T-009 … T-013. It opens only after
  **R03-G19-05 is recorded as pass** and while no other gate holds a VisualCore window. Until it is closed no other gate
  edits its files.
- Everything that does not need it goes ahead: setup (T-001 … T-003), the manifest and the probe (T-004, T-005), every
  draft (T-006 … T-008, T-014 … T-033). Before T-010 nothing that names `GhostTrail` or `vc_ghost` enters `Packages/`.
  Drafts are compiled, if at all, beside a scratch copy of the drafted lift.
- A second ghost weight, presence or band rule is never written here, whatever the wait.

### Ownership (one writer per file)

| Owner | Files | Tasks |
|---|---|---|
| Lead | `Packages/ExperiencesRound03/Package.swift`; `TL/SceneTests/TimeLockLabyrinthLookProbeTests.swift`; the pin literal; `VR/Tests/VisualCoreRenderingTests/ShaderBundleTests.swift` (one entry); `docs/api/visualcore-public-api.txt`; `VC/README.md`, `VR/README.md`; `docs/apps/time-lock-labyrinth/stills-lit/ios27/`; `.github/workflows/ci.yml` (only past 459 s); `README.md`; `docs/automatedtesting.md`; this spec directory | T-001 … T-005, T-009 … T-013, T-034 … T-050 |
| Agent A | `VC/Sources/VisualCoreShaderSource/GhostTrail.swift`, `VC/Tests/VisualCoreShaderSourceTests/GhostTrailTests.swift`, `VR/Sources/VisualCoreRendering/GLSL/vc/ghosttrail.glsl`, `VR/Tests/VisualCoreRenderingTests/GhostTrailParityTests.swift`; a patch for `PT/Scene/TimeglassShading.swift`, `PT/Scene/TimeglassPartCodes.swift`, `PT/Experience/PendulumTimeglassShaders.swift`; then `TL/ExperienceTests/TimeLockLabyrinthLookParityTests.swift`, `TimeLockLabyrinthLitStillTests.swift`, `TimeLockLabyrinthLitSafetyTests.swift` | T-006 … T-008, T-017, T-021, T-025, T-029, T-033 |
| Agent B | `TL/Scene/TimeLockLabyrinthLook.swift`, `TL/Scene/LabyrinthPartCodes.swift`, `TL/Scene/LabyrinthShading.swift` | T-015, T-019, T-023, T-027, T-031 |
| Agent C | `TL/SceneTests/TimeLockLabyrinthLookTests.swift` (with the pin suite) | T-014, T-018, T-022, T-026, T-030 |
| Agent D | `TL/Experience/TimeLockLabyrinthShaders.swift`, `TL/Experience/TimeLockLabyrinthLitDrawing.swift` | T-016, T-020, T-024, T-028, T-032 |

- Agents draft in scratch copies, hand each file over separately and never build in the repository, run tests, commit,
  push or tick. They may run a copy of the model. C never receives B's files and A never D's. After the install a file
  is the lead's.
- Never edited here: `TL/Core`, `TL/CoreTests`, `TL/Scene/TimeLockLabyrinthScene.swift`,
  `TL/Scene/TimeLockLabyrinthSceneCompiler.swift`, `TL/Experience/TimeLockLabyrinthGeometryDrawing.swift`, the scene
  tests and the flat still test of R03-G20-04, `docs/apps/time-lock-labyrinth/stills/`, and every existing
  `GLSL/vc/*.glsl`.
- **Shared files** (`Package.swift`, `ci.yml`, `README.md`, `docs/automatedtesting.md`, the API baseline, the package
  READMEs) are read again before each edit; only this gate's hunks are staged. `README.md` is staged as a blob (T-045),
  never with `git add` or `git commit -a`.
- **Install windows:** before each, `pgrep -fl 'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing and
  `git status --short -- Packages docs/api` shows no foreign file that the build would read half done. Nothing is edited
  while a run compiles the working tree, and no host test runs beside a simulator run.
- **Commits:** explicit paths, no trailers. `python3 scripts/prepush_scan.py` runs after every commit and is read before
  every push. No commit holds the pin literal "RECORD".
- **First iOS compile before the push.** iOS files compile empty on macOS, so no host row can find an error in them. The
  commits of T-010 and T-011 are pushed after rows 14 … 17, the commit of T-037 after row 31. `main` is shared and a
  push takes every local commit with it, so nothing is pushed in between. A later edit of an iOS file is committed,
  exported and built before it is pushed, and the simulator rows it can change run again.
- **Rules for every file:** Swift 6 strict concurrency; one public declaration per line with its own `///` (range, cost,
  determinism); plain `catch` around typed throws; loops instead of nested literals in tests; no clock, random source,
  absolute path, e-mail- or UUID-shaped literal; GL and UIKit code in `#if os(iOS)`; test seams of a library target in
  `#if DEBUG || VISUALCORE_AUTOMATION`; game GLSL defines only `tl_` functions; no `#version` line.
- **Texts that the grep rows read:** they read comments too. `LabyrinthShading.swift` holds none of `base +
  SIMD3<Double>(repeating:`, `lit + SIMD3<Double>(repeating:`, `1e-5`, `ghostFade` and `cos(`; it and
  `LabyrinthPartCodes.swift` not the word `ease`; `TimeLockLabyrinthShaders.swift` no definition of the form `vec3
  vc_…(`. After T-011 `TimeglassShading.swift` and `PendulumTimeglassShaders.swift` hold `ghostFade` nowhere, header
  comments included (`TimeglassShading.swift` names it in lines 4 and 66 today).

### RECORD rule

- The pin literal of `TimeLockLabyrinthLookPinTests` is "RECORD" until rows 22 and 23, two exit-0 runs on one tree,
  print the same `PROBE tl-look-digest <hex>`. The lead then writes the agreed hex and runs row 24. While the literal is
  "RECORD" the pin test fails. `digestAndLines` prints the line, because rows 22 and 23 skip the pin suite.
- The model predicts `87c5d40e197e101cc9fe39ba0d701ec245331fc945cb8ef8af324ed1d5936e64`. Another value is a finding:
  `lines()` is compared line by line with the model's table before anything is pinned; the first suspects are the order
  of light, stops and backdrops (R5).
- A later change of a look value goes through the model first, then resets the literal and repeats rows 22 … 25, the
  export and rows 31 … 36.
- Digests are compared in `#if DEBUG` only, because optimised code may return another last bit for sine and cosine. PNG
  digests are printed and stored in `SHA256SUMS`, not asserted.

### Fixtures (deterministic; no seed is needed because nothing is random)

No fixture file. Levels, targets, witnesses, palettes and varieties come from the public curriculum loader; the six
`r03-g20-*` levels from `TL/SceneTests/TimeLockLabyrinthSceneFixtures.swift`, which only the scene tests can see; parity
cells are formulas of (x, y). Expected numbers are Swift literals with the model output they come from
(`.autonomy/private/lead-scripts/g2005`). They are the expected side of the tests, not evidence.

| Case | Palette | What it shows |
|---|---|---|
| tl-001 target, tick 5 (still) | aurora | one closed door, the traveler on the lit goal, round rings |
| tl-021 target, tick 9 (still) | verdigris | two dials, no pane, no echo above the cursor |
| tl-041 target, tick 11 (still) | verdigris | one closed and one open door |
| tl-061 target, tick 15 (still) | ember | three closed panes, two sentinels |
| tl-081 target, tick 24 (still) | aurora | three doors, two closed; three sweeps |
| tl-001 target, step 4 → 5, N = 18 | aurora | the door that closes behind the traveler; frames 9 and 15 both ways (counterexample 1) |
| tl-001 start `111`, tick 4 | aurora | `caught:4:0`: red frame, dim goal under the traveler (counterexample 2) |
| tl-063 start, step 4 → 5, N = 18, frame 9 | nocturne | the swap at p = 0.5, unwalked tiles, dim goal (counterexample 3) |
| tl-002 target, tick 5 | brass | the fifth palette |
| tl-015 target, tick 2, and ticks 2 and 3 at N = 16 | aurora | one beat at rest (263 frames at its pace); opposite steps, change 0.4654 predicted |
| tl-019 target, ticks 1 and 2 at N = 16 | nocturne | opposite steps, change 0.4566 predicted |
| `r03-g20-wide` | nocturne (neutral) | 121 echoes per stack, 6 gates, 3 sentinels |
| `r03-g20-cx-after`, pattern `001` | nocturne (neutral) | `escaped:7` with a shared cell at tick 10: no red |
| `r03-g20-cx-swap` | nocturne (neutral) | certified impossible; the look follows the physical verdict |

- **End-to-end scenario:** each still level's stored witness runs through `TimeLockLabyrinthReplay.actions(for:in:)` and
  a fresh `TimeLockLabyrinthPlay` → patterns → `LabyrinthSceneCache` → codes and states → lit frame → PNG digest, on
  iOS 27.2.

### Lessons carried (applied up front)

- **The glow band at 512 px was predicted too bright** in R03-G19-05: 0.0218 … 0.0373 estimated, 0.0073 … 0.0299
  measured. That gate had to judge at 1,024 px, and so does this one (P1).
- **`glowBand` leaves out every pixel of its `parts`:** the emitting silhouettes are passed as `source` and as `parts`;
  the mask of every part is passed only for the far backdrop.
- **Masks need depth.** `ProjectedCoverage` has no depth test: opaque classes come from a depth-tested CPU footprint;
  pixels behind a pane count for neither class.
- **The two still suites write the same file names under the same switch:** row 33 runs without it. Only the five named
  PNGs are copied, never the export's folder.
- **A refused part's flag is written in its own draw,** never for its kind; the reason lists every failing part.
- `compare_stills.py` skips a missing `SHA256SUMS` silently: the `SHA256SUMS: ok (5 stills)` line is required.

## Phase 1: Setup (lead)

- [X] T-R03G2005-001 (lead) Baselines, before any edit and between two lift windows.
  - Files: none in the repository; `.build/r03g2005-tl-api-before.txt` (not committed).
  - Work: read `git log --format=%h -1 -- Packages/ExperiencesRound03/TimeLockLabyrinth docs/apps/time-lock-labyrinth`,
    fix `<t001 commit>` and write it down; read `git status`, the game's targets in `Package.swift` and the ledger state
    of R03-G19-05 and R03-G20-04; write N down.
  - Expected: row 1 prints nothing. Row 2 prints `figures compared with the spec: 108`, `0 self-checks failed of 220`
    and prediction digest `28f8c8427b32f35984e51355f822b042d9e0f47f3e736c68c1dcf90d3485a72d`; another digest stops the
    gate. Row 3 prints five lines: `levelled`, `vc_litLevelled`, `translucentClasses`, `farToNear`, `TickBlend`. Row 4
    prints N and `undocumented: 0`. Row 5 prints 292 public declarations, 0 undocumented.
  - Check: `baseline` (row 1): `git diff --exit-code --stat <t001 commit> --
    Packages/ExperiencesRound03/TimeLockLabyrinth docs/apps/time-lock-labyrinth`.
  - Check: `model` (row 2): `python3 -I -B .autonomy/private/lead-scripts/g2005/run_all.py .`.
  - Check: `awaited-pieces` (row 3): `git grep -n -E -e "func levelled|vec3 vc_litLevelled|var translucentClasses|func
    farToNear|struct TickBlend" -- Packages/VisualCore/Sources Packages/VisualCoreRendering/Sources`.
  - Check: `api-before` (row 4): `python3 scripts/check_public_api.py`.
  - Check: `documented-decls-before` (row 5): `python3 scripts/check_public_api.py --packages
    Packages/ExperiencesRound03/TimeLockLabyrinth --baseline .build/r03g2005-tl-api-before.txt --update`.
  - Requirements: FR-R03G2005-011, FR-R03G2005-012; SC-R03G2005-003, SC-R03G2005-004.
  - Depends on: none. — Verified 2026-12-27: `<t001 commit>` is 32cb0603b; `baseline` empty, `model` 108 figures, 0 of
    220 failed, digest 28f8c842…5a72d; five awaited pieces; N = 6,597, 0 undocumented; 292 game declarations.
- [X] T-R03G2005-002 (lead) Repeat the copy check and freeze every name that crosses two agents.
  - Files: `specs/r03-g20-05-glsl-lighting-and-post-processing-v/research.md` (§D0, §0),
    `contracts/look.md` and `contracts/shaders.md` beside it.
  - Work: FR-R03G2005-012 asks for the comparison with every round-three look before implement: read the looks that
    landed after research D0 was written, Pendulum Timeglass's among them, and correct the two sentences that call it
    absent. The analyze step wrote the seams (P7), the internal helpers and one declaration per line (P5) into the
    contracts and corrected the two sentences; check them against HEAD. From here on the lead alone changes a name and
    tells every agent.
  - Expected: one lift candidate, `GhostTrail`, or a named second one with two real callers. A grep finds a declaration
    for every type and seam that a second agent uses. No look value changes.
  - Requirements: FR-R03G2005-008, FR-R03G2005-009, FR-R03G2005-012.
  - Depends on: T-R03G2005-001. — Verified 2026-12-27: compared with the looks of HEAD, R03-G17-05 … R03-G19-05
    included: only `GhostTrail` has a second caller, plus the `windowShare` of A21; no name changed.
- [X] T-R03G2005-003 (lead) Write the four agent briefs.
  - Files: none in the repository (briefs live in `<scratch>`).
  - Work: per agent its files, contracts, data-model rows, research sections, fixtures, §Rules for every file, the grep
    texts, the lift-window rule and the hand-over folder.
  - Expected: no file stands in two briefs. C's brief names no source file of B, and A's none of D.
  - Requirements: FR-R03G2005-001 … FR-R03G2005-012.
  - Depends on: T-R03G2005-002. — Verified 2026-12-27: four briefs were written before the drafts, one writer per file.

## Phase 2: Foundational (blocks the installs, not the drafts)

### Before the window: manifest, probe and the drafts of the lift

- [X] T-R03G2005-004 (lead) Manifest step 1: the scene target and its tests.
  - Files: `Packages/ExperiencesRound03/Package.swift`.
  - Work: `TimeLockLabyrinthScene` gains `VisualCoreShaderSource`, `VisualCoreEffectsGraph`, `VisualCoreParameters` and
    `VisualCoreDiagnostics`; `TimeLockLabyrinthSceneTests` the same four and `VisualCoreTestSupport`.
  - Expected: `git diff` shows these two targets only; no test support in a library target; the package builds.
  - Check: `host-build` (row 20): `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests`.
  - Requirements: FR-R03G2005-001, FR-R03G2005-010.
  - Depends on: T-R03G2005-001. — Verified 2026-12-27: `host-build` exit 0; the diff shows the scene target and its
    tests only.
- [X] T-R03G2005-005 (lead) Write and run the probe; commit it with the manifest.
  - Files: `TL/SceneTests/TimeLockLabyrinthLookProbeTests.swift`;
    `specs/r03-g20-05-glsl-lighting-and-post-processing-v/research.md` (the measured figures).
  - Work: one Swift Testing test, `probe`, that prints and asserts nothing and uses only the installed scene API: run
    lengths and totals per detail row, echo bands (`PROBE echo-band …`), door spans, camera, projected sizes at 256 and
    512 px. It holds no figure of the look and names no `GhostTrail`, so it does not wait for the window.
  - Expected: 1 test; coded totals over the 200 focus scenes on row 0 of 1,056,648 and 368,391 echo vertices; at the
    rules maxima 17,688, 11,130, 10,362 and 5,926; one camera for every tick of a level and pattern set. A difference
    goes through the model before any look value or draft changes.
  - Check: `probe` (row 21): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    TimeLockLabyrinthLookProbeTests`.
  - Requirements: FR-R03G2005-008, SC-R03G2005-003.
  - Depends on: T-R03G2005-004. — Verified 2026-12-27: `probe` exit 0: 1,056,648 coded and 368,391 echo vertices, 0
    mismatches; bounds 17,688, 11,130, 10,362, 5,926; one camera for 2,930 ticks.
- [X] T-R03G2005-006 [P] (agent A) Draft the tests of the lift.
  - Files: `VC/Tests/VisualCoreShaderSourceTests/GhostTrailTests.swift`,
    `VR/Tests/VisualCoreRenderingTests/GhostTrailParityTests.swift` (scratch).
  - Work: host, from contracts/ghost-trail.md §Tests: `weightEqualsTheInlineForm`, `weightFallsToTheFloorAndStays`,
    `refusedFadesGiveTheFloor`, `presencesOfAStepSumToOne`, `bandRuleFindsEveryTick`, `noTickForWildCoordinates`.
    Simulator, XCTest as `LevelledParityTests`, on `ParityRun` at 64 × 64: `testGhostWeightsMatchTheTwin` (weight,
    presence and past in three channels) and `testGhostTicksAreByteEqual` (`vc_ghostTick ÷ 128`, 121 ticks, both
    pitches); one `PROBE ghost-parity <worst>` line.
  - Expected: 6 host tests and 2 simulator tests; both callers' life (6 and 8), floor 0.35 and opacities 0.85, 1 and
    1.15 in the first; nothing about pendulums, doors or gates in the text.
  - Requirements: FR-R03G2005-004, FR-R03G2005-012; SC-R03G2005-008; US2-1, US2-2.
  - Depends on: T-R03G2005-003. — Verified 2026-12-27: drafted: 6 + 2 tests of `GhostTrail` and 4 of `windowShare`; run
    at T-009.
- [X] T-R03G2005-007 (agent A) Draft `GhostTrail` and `vc/ghosttrail.glsl`.
  - Files: `VC/Sources/VisualCoreShaderSource/GhostTrail.swift`,
    `VR/Sources/VisualCoreRendering/GLSL/vc/ghosttrail.glsl` (scratch).
  - Work: the contract's text: `weight`, `presence`, `past`, `tick(at:origin:pitch:)` and the four `vc_ghost` functions
    with `highp`. `Package.swift` of neither package changes.
  - Expected: exactly the five public lines of the contract; the declarations stand on one line each, because
    R03-G21-05's row `ghost-present` looks for that text.
  - Requirements: FR-R03G2005-001, FR-R03G2005-004, FR-R03G2005-012.
  - Depends on: T-R03G2005-006. — Verified 2026-12-27: drafted with the GLSL twin; compiled at T-009.
- [X] T-R03G2005-008 (agent A) Draft the forwarding in Pendulum Timeglass as a patch in two halves.
  - Files: a patch for `PT/Scene/TimeglassShading.swift` (`ghostWeight`, line 70), `PT/Scene/TimeglassPartCodes.swift`
    (`echoTick`, `presence`, `sand`, lines 106, 204 and 208) and `PT/Experience/PendulumTimeglassShaders.swift`
    (`pt_echo`, lines 251 … 258, and the tick of program 3, line 300) (scratch).
  - Work: the table of contracts/ghost-trail.md §Forwarding, against the files committed since `ca7d9fdf2`; the include
    `vc/ghosttrail`; comments that name `ghostFade` are reworded. Swift and GLSL half are separate hunks, so that one
    can be reverted alone.
  - Expected: no declaration changes; tints, pulse, breath and the constants stay; the pitch carries the sign.
  - Requirements: FR-R03G2005-012, SC-R03G2005-008.
  - Depends on: T-R03G2005-007. — Verified 2026-12-27: two patches, both apply to HEAD.

### The lift window (opens only when R03-G19-05 is recorded)

- [X] T-R03G2005-009 (lead) Open the window, install the lift and test it.
  - Files: `VC/Sources/VisualCoreShaderSource/GhostTrail.swift`,
    `VC/Tests/VisualCoreShaderSourceTests/GhostTrailTests.swift`,
    `VR/Sources/VisualCoreRendering/GLSL/vc/ghosttrail.glsl`,
    `VR/Tests/VisualCoreRenderingTests/GhostTrailParityTests.swift`,
    `VR/Tests/VisualCoreRenderingTests/ShaderBundleTests.swift` (one entry in `includes`).
  - Work: read the ledger: R03-G19-05 is `pass`. Read N again if another gate's lift landed since T-001.
  - Expected: 6 tests; the whole ShaderSource bundle passes with 6 more tests than before (125 declared at tasks time);
    0 undocumented; no expression above 100 ms in the new files, which the log or a new object file proves compiled.
  - Check: `host-ghost` (row 6): `timeout 540 swift test --package-path Packages/VisualCore --filter GhostTrailTests`.
  - Check: `host-shader-source-all` (row 7): `timeout 540 swift test --package-path Packages/VisualCore --filter
    VisualCoreShaderSourceTests`.
  - Check: `documented-api` (row 8): `python3 scripts/check_documented_api.py --sources
    Packages/VisualCore/Sources/VisualCoreShaderSource`.
  - Check: `type-check-scan-vc` (row 9): `timeout 540 swift build --package-path Packages/VisualCore --build-tests
    --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100`.
  - Requirements: FR-R03G2005-004, FR-R03G2005-012; SC-R03G2005-008.
  - Depends on: T-R03G2005-007, **R03-G19-05 recorded**. — Verified 2026-12-27: R03-G19-05 is recorded; `host-ghost` 6
    tests, `host-shader-source-all` 131 (125 + 6), `documented-api` pass, `type-check-scan-vc` exit 0 with new objects
    of all four files and no expression over 100 ms; `host-tick-blend` 10 tests, `PROBE window-share 29768 0` (A21).
- [X] T-R03G2005-010 (lead) API baseline, both package READMEs, one commit: the `<lift commit>`.
  - Files: `docs/api/visualcore-public-api.txt`, `VC/README.md`, `VR/README.md` and the files of T-009.
  - Work: write one paragraph per README: what the weights are for, the scalar band rule, the cost, the twin. Commit
    source, tests, GLSL, include entry, baseline and READMEs together. Do not push yet.
  - Expected: the baseline diff is exactly the 5 lines of the contract and `windowShare` (A21), none removed; the count
    is N + 6; row 42 lists
    both files.
  - Check: `api-update` (row 10): `python3 scripts/check_public_api.py --update`.
  - Check: `api` (row 11): `python3 scripts/check_public_api.py`.
  - Check: `readme-lift` (row 42): `git grep -n -F -e GhostTrail -e vc_ghostWeight -- Packages/VisualCore/README.md
    Packages/VisualCoreRendering/README.md`.
  - Requirements: FR-R03G2005-012, SC-R03G2005-008.
  - Depends on: T-R03G2005-009. — Verified 2026-12-27: the diff is the five contract lines and `windowShare` (A21), none
    removed; 6,603 = N + 6, 0 undocumented; `readme-lift` lists both files; committed together.
- [X] T-R03G2005-011 (lead) Apply the forwarding, prove it on the host, commit it on its own.
  - Files: `PT/Scene/TimeglassShading.swift`, `PT/Scene/TimeglassPartCodes.swift`,
    `PT/Experience/PendulumTimeglassShaders.swift`.
  - Expected: 75 tests in the scene bundle, the number of `R03-G19-05.host-look-all` unless that gate added some; the
    pinned look digest is unchanged; row 19 lists both files.
  - Check: `pt-host` (row 18): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    PendulumTimeglassSceneTests`.
  - Check: `pt-no-ghost-copy` (row 19): `git grep --no-index -L -F -e ghostFade --
    Packages/ExperiencesRound03/PendulumTimeglass/Scene/TimeglassShading.swift
    Packages/ExperiencesRound03/PendulumTimeglass/Experience/PendulumTimeglassShaders.swift`.
  - Requirements: FR-R03G2005-012, SC-R03G2005-008.
  - Depends on: T-R03G2005-008, T-R03G2005-010. — Verified 2026-12-27: `pt-host` 75 tests, the pinned digests hold;
    `pt-no-ghost-copy` lists both files; the band rule, presence, past share and weight are `GhostTrail`'s and
    `vc/ghosttrail.glsl`'s now.
- [X] T-R03G2005-012 (lead) Prove lift and forwarding on iOS 27.2 from one export; then push both commits.
  - Files: none in the repository.
  - Work: refresh `<export>` from T-011's commit, clone the ANGLE frameworks into it with `cp -c -R`, write
    `.export-head`. Rows 14 and 15 run without the write switch. Row 16 runs with it, set to `<scratch>/pt-stills`,
    never to Pendulum's stored folder. On one differing pixel only the GLSL half is reverted, by a new commit, the
    reason is recorded, `vc/ghosttrail.glsl` stays shared (P3), and rows 14 … 17 run again.
  - Expected: row 14: 9 tests (2, 2 and 5), `PROBE ghost-parity` at most 2/255, ticks byte-equal, 0 leaks. Row 15: 1 and
    5 tests, the pinned digest and the grids as recorded by R03-G19-05. Row 16: 8 tests, 5 PNGs in the scratch folder.
    Row 17: 5 stills, largest difference 0/255. Then the pre-push scan is read and both commits are pushed.
  - Check: `ghost-parity-27-x` (row 14): `python3 <export>/scripts/xcodebuild_package.py --package
    Packages/VisualCoreRendering --scheme VisualCoreRendering-Package --destination sim-27.2 --action test
    --only-testing VisualCoreRenderingTests/GhostTrailParityTests VisualCoreRenderingTests/ShaderBundleTests
    VisualCoreRenderingTests/SurfaceShaderParityTests --result-name r03g2005-ghost-27-x`.
  - Check: `pt-look-27-x` (row 15): `python3 <export>/scripts/xcodebuild_package.py --package
    Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing
    PendulumTimeglassSceneTests/PendulumTimeglassLookPinTests
    PendulumTimeglassExperienceTests/PendulumTimeglassLookParityTests --result-name r03g2005-pt-look-27-x`.
  - Check: `pt-stills-27-x` (row 16): `python3 <export>/scripts/xcodebuild_package.py --package
    Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing
    PendulumTimeglassExperienceTests/PendulumTimeglassLitStillTests --result-name r03g2005-pt-stills-27-x`.
  - Check: `pt-stills-equal` (row 17): `python3 scripts/compare_stills.py --a <scratch>/pt-stills --b
    docs/apps/pendulum-timeglass/stills-lit/ios27 --ids pt-001 pt-021 pt-041 pt-061 pt-081 --limit 0`.
  - Requirements: FR-R03G2005-009, FR-R03G2005-012; SC-R03G2005-008.
  - Depends on: T-R03G2005-011. — Verified 2026-12-27: export at b70e076ac: `ghost-parity-27-x` 9 tests, `PROBE
    ghost-parity 0`; `pt-look-27-x` 1 + 6 tests (the parity suite has six tests, not the five expected), the pinned
    digest holds; `pt-stills-27-x` 8 tests; `pt-stills-equal` five stills byte-equal, 0/255. The push is deferred with
    the CI read.
- [X] T-R03G2005-013 (lead) The ProjectM reference regression in its two chunks; close the window.
  - Files: none.
  - Work: each chunk alone; `<clone>` is made from T-011's commit or later. It runs once for this gate; a later change
    of VisualCore or VisualCoreRendering here repeats both rows.
  - Expected: 3 of 3 and 4 of 4 steps.
  - Check: `reference-1` (row 12): `python3 scripts/release_check.py --only reference-engine-xcframework
    reference-build-projectm-ios-sim reference-clean`.
  - Check: `reference-2-x` (row 13): `python3 <clone>/scripts/release_check.py --only
    reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27
    projectm-reference-ios26`.
  - Requirements: FR-R03G2005-012, SC-R03G2005-008.
  - Depends on: T-R03G2005-012. — Verified 2026-12-27: `reference-1` 3 of 3 steps, `reference-2-x` 4 of 4 (Metal and
    ProjectM on iOS 27 and 26) from the clone whose two shared packages equal the tree at b70e076ac.

**Checkpoint:** the lift has two real callers and its proofs; R03-G21-05 may install. The scene's figures are measured.

## Phase 3: US1 — A clockwork labyrinth in a deep night (P1) — first visible slice

**Goal**: every part has a class, a colour from its palette and a cap; closed doors hang a translucent, barred pane.
**Independent test**: 22 classes and the backdrop agree with the twin; the class order holds in the five stills.

- [X] T-R03G2005-014 [P] [US1] (agent C) Tests of classes, caps, codes, panes and film.
  - Files: `TL/SceneTests/TimeLockLabyrinthLookTests.swift` (scratch).
  - Work:
    - `sharedTermsAreTheSharedTerms`: the twin equals `LitShading`, `GlassShading`, `TravellingWave` and `GhostTrail`
      composed in the test, bit for bit; a zero-length normal gives no NaN; the weights lie in 0.35 … 1;
    - `cappedClassesKeepTheirCaps`: bed 0.07, pane 0.20, closed sector 0.1625, every other capped class 0.25; every
      backdrop channel at most 0.05; a cap may be reached, never passed;
    - `classesKeepTheirOrder` (R1): open over closed sector at least 1.13, in use 1.19, at the trough 1.026;
    - `everyCodedVertexDecodes`: 200 focus scenes, `PROBE codes <scenes> <vertices> <mismatches>`; largest codes 32
      below 64 and 8 below 16;
    - `uncodedPartsStayDark`: `coded` false gives tile, rail, brass, closed sector, body and free hub, and no motion;
    - `panesShowThePattern`: slat ratio over the bed at least 1.76, the traveler behind a pane at least 3 times the pane
      over the bed; slot 0 at the left from the camera's side on doors along x and along z;
    - `filmFollowsTheDrawnHeight`: 240, 360 and 480 nm within 1e-9 nm at drawn y 0.16, 0.50 and 0.84 (0.50 + 0.68 ÷ 2
      is not the literal 0.84 in Double), constant outside;
    - `panesAreFarToNear`: the order of `SphereFraming.farToNear` over the gate cells, ties by gate index, at most 4 in
      a curriculum scene, 6 in `r03-g20-wide`.
  - Expected: `PROBE codes 200 1056648 0`; 8 tests.
  - Requirements: FR-R03G2005-001 … FR-R03G2005-003, FR-R03G2005-005, FR-R03G2005-008; SC-R03G2005-003,
    SC-R03G2005-005; US1-1, US1-3; E4, E13, E15, E18.
  - Depends on: T-R03G2005-003. — Verified 2026-12-27: installed; every test named here exists and passes in
    `host-look-all` (62 tests).
- [X] T-R03G2005-015 [P] [US1] (agent B) The look's types, the codes and the resting classes of the twin.
  - Files: `TL/Scene/TimeLockLabyrinthLook.swift`, `TL/Scene/LabyrinthPartCodes.swift`,
    `TL/Scene/LabyrinthShading.swift` (scratch).
  - Work: `LabyrinthPalette` ("encoding order; an unknown name is nocturne"), `LabyrinthVariety` (0.8 … 1.2, 0.85 …
    1.15, 0.9 … 1.1; neutral (1, 1, 1)), the stored fields of `LabyrinthLook` and `LabyrinthLookValues`, `colours`,
    `backdrop`; `LabyrinthPartClass`, `LabyrinthProgram`; the 14 constants; `runs`, `coded` ("scale 16, and 64 for the
    route; run totals equal the part's vertex count") and `doorPieces` through `Mesh.subMesh(triangles:)`; `linear`,
    `color`, `composite`, `backdrop`, `filmThickness` and `slatIsOpen` for the board, tile, door, pane, dial, body,
    cursor and frame classes.
  - Expected: every shared term is a call; a slat's factor multiplies after the cap 0.20; the closed sector's cap is
    0.25 · closedShade; a `VertexCodeError` is mapped with a plain `catch`.
  - Requirements: FR-R03G2005-001 … FR-R03G2005-003, FR-R03G2005-005, FR-R03G2005-008, FR-R03G2005-009.
  - Depends on: T-R03G2005-003. — Verified 2026-12-27: installed; proved by `host-look-all` (62 tests) and the digest
    equal to the model's.
- [X] T-R03G2005-016 [P] [US1] (agent D) The shader frame, board, route, door, pane and backdrop, the drawing's body.
  - Files: `TL/Experience/TimeLockLabyrinthShaders.swift`, `TL/Experience/TimeLockLabyrinthLitDrawing.swift`
    (scratch).
  - Work: `TL_PROGRAM` selects one `main`; constants interpolated from `LabyrinthShading` through `GLSLLiteral`;
    `tl_dim`, `tl_metal`, each inside the `#if` of the programs that declare its uniforms; the pane's output
    `vec4(encoded * alpha, alpha)`; `highp` in both stages. The drawing on `LitPartDrawing`, `LitDrawingLifecycle` and
    `CodedPartCache`; `translucentClasses` `[3]`; the order backdrop, board, route, door, dial, echoes, bodies, cursor,
    verdict, pane; frame and pane as two parts of one coded door.
  - Expected: no `vc_` definition; no blend, cull or sort of its own; no program holds a function that reads a uniform
    it does not declare; 17, 16, 15, 17 and 5 uniform vectors at most.
  - Requirements: FR-R03G2005-001 … FR-R03G2005-003, FR-R03G2005-005, FR-R03G2005-011.
  - Depends on: T-R03G2005-003. — Verified 2026-12-27: installed; proved by `sim-27-look-x` (27 grids within 1/255) and
    `sim-27-safety-x` (14 tests).
- [X] T-R03G2005-017 [P] [US1] (agent A) The parity grids, the composite and the program checks.
  - Files: `TL/ExperienceTests/TimeLockLabyrinthLookParityTests.swift` (scratch).
  - Work:
    - `everyClassMatchesTheTwin`: 27 grids of 64 × 64 (22 classes and the backdrop in 5 palettes), points off the slat
      borders, zero-length normals included, the worst value printed per grid;
    - `panesCompositeLikeTheTwin`: 8 backgrounds, one and two panes deep;
    - `uniformVectorsStayWithinTheLimit`: `PROBE uniform-vectors <program> <count>`;
    - `everyProgramCompiles`: ten programs, `PROBE shader-digest <program> <hex>`, printed and not pinned.
  - Expected: at most 2/255 per channel; counts at most 17, 16, 15, 17, 20, 17, 17, 12, 14 and 5 for programs 0 … 9,
    all below 32; 0 leaked objects.
  - Requirements: FR-R03G2005-001, FR-R03G2005-009; SC-R03G2005-001; US1-2, US1-3; E15.
  - Depends on: T-R03G2005-007. — Verified 2026-12-27: installed; every test named here exists and passes in
    `sim-27-look-x`, `sim-27-safety-x` or `stills-27-x`.

**Checkpoint:** every resting class is drafted with its twin; nothing is installed yet.

## Phase 4: US2 — The whole run as ghost trails, past below and future above (P1)

**Goal**: the bead of the present glows, the others fade with their distance and never vanish.
**Independent test**: ticks, weights, sides and presences of the starts and targets of all levels equal the records.

- [X] T-R03G2005-018 [P] [US2] (agent C) The echo test.
  - Files: `TL/SceneTests/TimeLockLabyrinthLookTests.swift` (scratch).
  - Work: `everyEchoFindsItsTick`: every path and sweep vertex of the 200 focus scenes, of every tick 0 … H of the five
    still levels and of the 121 ticks of `r03-g20-wide`; past clamp(τ − t, 0, 1); the presences of a step's two echoes
    sum to 1; the weight never rises with |t − τ|; −1 has presence 0 and no emission. `PROBE echo-band …`.
  - Expected: 368,391 echo vertices on row 0 over the 200 scenes, 0 wrong ticks.
  - Requirements: FR-R03G2005-004, FR-R03G2005-008; SC-R03G2005-003; US2-1, US2-2; E12.
  - Depends on: T-R03G2005-014. — Verified 2026-12-27: installed; every test named here exists and passes in
    `host-look-all` (62 tests).
- [X] T-R03G2005-019 [P] [US2] (agent B) `LabyrinthPresent`, the band rule and the echo classes.
  - Files: `TL/Scene/LabyrinthPartCodes.swift`, `TL/Scene/LabyrinthShading.swift` (scratch).
  - Work: `LabyrinthPresent` ("share 0 ..< 1, exactly 0 at rest; τ = tick + share"), at rest on `blend.restingTick`;
    `echoTick(y:)`; the path and sweep classes with night, tint, pulse and presence.
  - Expected: weight, presence, past and tick are calls of `GhostTrail`; no fade curve and no band rule here; a sweep
    takes opacity 1, no pulse and no emission.
  - Requirements: FR-R03G2005-004, FR-R03G2005-007, FR-R03G2005-008.
  - Depends on: T-R03G2005-015. — Verified 2026-12-27: installed; proved by `host-look-all` (62 tests) and the digest
    equal to the model's.
- [X] T-R03G2005-020 [P] [US2] (agent D) The echo program.
  - Files: `TL/Experience/TimeLockLabyrinthShaders.swift` (scratch).
  - Work: `tl_echo` of contracts/shaders.md with `vc_ghostTick(v_world.y, TL_BAND_ORIGIN, TL_TICK_PITCH)`,
    `vc_ghostPast`, `vc_ghostWeight`, `vc_ghostPresence`; `u_ghost`, `u_echo`, `u_wave`, `u_night`, `u_stack`. The
    vertex stage never moves an echo.
  - Expected: 17 uniform vectors; opaque and depth tested; the include, no copy of it.
  - Requirements: FR-R03G2005-001, FR-R03G2005-004.
  - Depends on: T-R03G2005-016. — Verified 2026-12-27: installed; proved by `sim-27-look-x` (27 grids within 1/255) and
    `sim-27-safety-x` (14 tests).
- [X] T-R03G2005-021 [P] [US2] (agent A) The class order of the stills and of the drawn checks.
  - Files: `TL/ExperienceTests/TimeLockLabyrinthLitStillTests.swift` (scratch).
  - Work: `classOrderHoldsInStillsAndDrawnChecks`: the five stills, tl-001's start at tick 4 and tl-063's step 4 → 5 at
    frame 9 of 18, drawn at 512 × 512 px, before the glow, pulse and rhythm 0, over a depth-tested footprint; echo
    pieces by tick. `PROBE lit-order <id> <class> <mean> <pixels>` or `skipped`.
  - Expected: the order of SC-R03G2005-002 in all seven scenes over masks of at least 4 px; a class skipped in every
    scene that holds it fails; the smallest predicted mask is the present echo's 20 px.
  - Requirements: FR-R03G2005-003, FR-R03G2005-004; SC-R03G2005-002; US1-1, US2-3.
  - Depends on: T-R03G2005-017. — Verified 2026-12-27: installed; every test named here exists and passes in
    `sim-27-look-x`, `sim-27-safety-x` or `stills-27-x`.

**Checkpoint:** past, present and future are told apart without any interface text.

## Phase 5: US3 — Doors, dials, goal and verdict read at a glance, without colour (P1)

**Goal**: pane, lintel, slats, sectors, tiles, goal, rings and frame show the rules' records.
**Independent test**: every state of the starts and targets equals `readout`, `isOpen` and `physicalJudge`.

- [X] T-R03G2005-022 [P] [US3] (agent C) The state tests.
  - Files: `TL/SceneTests/TimeLockLabyrinthLookTests.swift` (scratch).
  - Work:
    - `statesEqualTheRules`: doors, slats, sectors, slot in use, tiles, goal, locked hubs and verdict of the starts and
      targets of 100 levels at the focus tick and of the five still levels at every tick 0 … H; the 18 starts with a
      gate that never opens, tl-001's start `111`, the 14 stranded starts, `r03-g20-cx-after` (no red after the hold)
      and `r03-g20-cx-swap` (physical verdict); the states without a matching upper snapshot rest on the lower tick;
      `PROBE classes <setting> <class> <count>`;
    - `goalReadsTheVerdict` (counterexample 2): 24 travelers stand on the exit of a caught start, 0 goals;
    - `doorsSpanAsCompiled`: `spansZ` against the extents of every door mesh.
  - Expected: targets 83 of 225 doors and 265 of 760 sectors open, 868 of 868 tiles, 100 goals, 236 rings; starts 105,
    377, 533, 0 goals, 0 rings, 86 contact frames; 3 tests.
  - Requirements: FR-R03G2005-005, FR-R03G2005-006, FR-R03G2005-008; SC-R03G2005-003, SC-R03G2005-007; US3-1, US3-2,
    US3-3; E1, E2, E4, E6, E7, E8, E9.
  - Depends on: T-R03G2005-018. — Verified 2026-12-27: installed; every test named here exists and passes in
    `host-look-all` (62 tests).
- [X] T-R03G2005-023 [P] [US3] (agent B) The states at rest and the lit classes.
  - Files: `TL/Scene/LabyrinthPartCodes.swift`, `TL/Scene/LabyrinthShading.swift` (scratch).
  - Work: `LabyrinthStateUniforms` ("from records, level and present only; arrays padded to 6 gates, 8 slots, 3
    sentinels"): indices, goal, centres, `spansZ`, closure, open, locked, slots, verdict, `panes` with `hasPane`;
    `partClass`; the lintel, goal, ring and contact classes.
  - Expected: the verdict comes from the record's prefix only; no rule of the play is computed again; padding through
    `UniformArrayPadding` in the uniform writers (`Float` arrays); the states pad with a private `filled`, because the
    shared function takes `Float` only.
  - Requirements: FR-R03G2005-005, FR-R03G2005-006, FR-R03G2005-008.
  - Depends on: T-R03G2005-019. — Verified 2026-12-27: installed; proved by `host-look-all` (62 tests) and the digest
    equal to the model's.
- [X] T-R03G2005-024 [P] [US3] (agent D) The dial, bodies, cursor and verdict programs and the state writers.
  - Files: `TL/Experience/TimeLockLabyrinthShaders.swift`, `TL/Experience/TimeLockLabyrinthLitDrawing.swift`
    (scratch).
  - Work: the class rules of contracts/shaders.md; `setStates(_:states:kind:index:coded:)` and
    `setPane(_:states:gate:)`; a part that could not be coded writes count 0, L −1 or flag 0 in its own draw;
    `codeReason` lists every failing part, `sceneReason` the last refused request.
  - Expected: 20, 17, 12 and 14 uniform vectors; the contact frame is the only use of the warning red.
  - Requirements: FR-R03G2005-003, FR-R03G2005-005, FR-R03G2005-006, FR-R03G2005-008, FR-R03G2005-011.
  - Depends on: T-R03G2005-020. — Verified 2026-12-27: installed; proved by `sim-27-look-x` (27 grids within 1/255) and
    `sim-27-safety-x` (14 tests).
- [X] T-R03G2005-025 [P] [US3] (agent A) The drawn state checks and the refused part.
  - Files: `TL/ExperienceTests/TimeLockLabyrinthLitStillTests.swift`,
    `TL/ExperienceTests/TimeLockLabyrinthLitSafetyTests.swift` (scratch).
  - Work: `caughtRunsStayDim` (tl-001's start at tick 4; tl-063's step at frame 9), `brassPaletteDraws` (tl-002 at tick
    5), at 512 px, not stored; `badCodesKeepThePartDark`: a part with a wrong vertex count, handed over through the
    seam, then a tick outside 0 … H, which the cache refuses.
  - Expected: the goal at most 0.25 and a red frame at most 0.25 with no such red elsewhere; the refused part whole,
    opaque, dark and at rest during a step, `codeReason` names it, every other part lit; the refused tick sets
    `sceneReason` and keeps the pixels.
  - Requirements: FR-R03G2005-006, FR-R03G2005-011; SC-R03G2005-007, SC-R03G2005-008; US3-3; E5, E7, E11, E18.
  - Depends on: T-R03G2005-021. — Verified 2026-12-27: installed; every test named here exists and passes in
    `sim-27-look-x`, `sim-27-safety-x` or `stills-27-x`.

**Checkpoint:** every state of the play is readable in one still.

## Phase 6: US4 — Reversible motion between ticks and a safe, breathing glow (P1)

**Goal**: a step and its way back show the same frames; the door waits for the traveler; nothing flashes.
**Independent test**: 1,365 steps are bit-equal both ways; tl-001's step is byte-equal both ways; at most 3 flashes.

- [X] T-R03G2005-026 [P] [US4] (agent C) The motion and glow-range tests.
  - Files: `TL/SceneTests/TimeLockLabyrinthLookTests.swift` (scratch).
  - Work:
    - `doorsHoldThroughThePassage` (counterexample 1): closure 0 for p ≤ 0.75 and 1 at p = 1; every closure monotone;
      `PROBE passages <count> <early>`;
    - `swappingBodiesMeet` (counterexample 3): tl-063 at p = 0.5;
    - `stepsAreReversible`: 1,365 steps of the 100 targets at N 16 … 20, `PROBE reversible <pairs> <mismatches>
      naive=<count>`; frames 0 and N rest on the tick's own snapshot; no blend before tick 0 or past H; waits do not
      move the traveler;
    - `movedVerticesMeetTheNextTick`: every vertex of traveler, sentinels, rail and pointers at p = 1;
    - `pointersWrapWithTheLoop`: forward by 2π ÷ L at every wrap, L 2 … 8;
    - `cameraIsTheSameAtEveryTick`;
    - `glowingClassesKeepTheirBand`: 5 palettes, full variety, one beat period; `PROBE glow-range <class> <palette>
      <min> <max>`.
  - Expected: `PROBE reversible 129675 0 naive=7468`; 209 of 209 passages; vertices within 1e-12; glowing classes 0.55 …
    0.96 at rest, 0.4409 … 0.5755 for each echo at half presence; 7 tests.
  - Requirements: FR-R03G2005-004, FR-R03G2005-007, FR-R03G2005-009, FR-R03G2005-010; SC-R03G2005-004,
    SC-R03G2005-005, SC-R03G2005-007; US2-3, US4-1, US4-2; E2, E3, E5, E10, E11.
  - Depends on: T-R03G2005-022. — Verified 2026-12-27: installed; every test named here exists and passes in
    `host-look-all` (62 tests).
- [X] T-R03G2005-027 [P] [US4] (agent B) Step states, moved vertices, breath and pulses.
  - Files: `TL/Scene/LabyrinthPartCodes.swift`, `TL/Scene/LabyrinthShading.swift`,
    `TL/Scene/TimeLockLabyrinthLook.swift` (scratch).
  - Work: shifts, rise and `pointerShifts` (R(2π p ÷ L) · c − c through `Mat3.rotation`), closures of a step, slot use;
    `doorShare`, `breath`, `moved` (nil at closure 0); `transitionLength` (raised to 16) and `beatPeriod`.
  - Expected: `doorShare` is one pure function with no game type but the look, so that a later lift forwards one line;
    no direction, elapsed time or easing here: the share comes from `TickBlend.progress`.
  - Requirements: FR-R03G2005-007 … FR-R03G2005-010.
  - Depends on: T-R03G2005-023. — Verified 2026-12-27: installed; proved by `host-look-all` (62 tests) and the digest
    equal to the model's.
- [X] T-R03G2005-028 [P] [US4] (agent D) The moving vertex stage, steps, beat and glow of the drawing.
  - Files: `TL/Experience/TimeLockLabyrinthShaders.swift`, `TL/Experience/TimeLockLabyrinthLitDrawing.swift`
    (scratch).
  - Work: `tl_vertex` for programs 3, 6 and 7, expanded through `LitProgramSource.expandIncludes(_:named:)`; the clip
    rule of a pane at closure 0; `update`, `setTransition` with every cut of plan §Fail-closed paths, `setBeat`,
    `setReduceMotion`, `setReduceFlashing`, `effectScene(…)` through `EffectScene.glowWrapped`, `glow(of:)`; the two
    cache keys of a door during a step (contracts/look.md §Coded copies during a step).
  - Expected: a frame of a step writes uniforms only and builds no renderer; panes of either snapshot stay listed for
    the whole step; the beat comes from the caller and is 0 under Reduce Motion.
  - Requirements: FR-R03G2005-007, FR-R03G2005-010, FR-R03G2005-011.
  - Depends on: T-R03G2005-024. — Verified 2026-12-27: installed; proved by `sim-27-look-x` (27 grids within 1/255) and
    `sim-27-safety-x` (14 tests).
- [X] T-R03G2005-029 [P] [US4] (agent A) Moved vertices, byte-equal steps, flashes, the reduce switches, the band.
  - Files: the three files of agent A in `TL/ExperienceTests/` (scratch):
    `TimeLockLabyrinthLookParityTests.swift`, `TimeLockLabyrinthLitStillTests.swift`,
    `TimeLockLabyrinthLitSafetyTests.swift`.
  - Work:
    - `movedVerticesProjectWithinHalfAPixel`: traveler, sentinel, rail, pointers and pane at 512 × 512 px;
    - `aStepIsByteEqualInBothDirections`: tl-001's step 4 → 5, N = 18, frames 9 and 15;
    - `glowLeavesTheSilhouettes`: tiers 0 and 3, all five levels at 1,024 px, where the band is judged;
      `PROBE glow-band <id>-<size> <gain>` there and, printed only, at 512 px (P1);
    - `oneBeatDoesNotFlash` (tl-015's target, tick 2, 263 frames at 128 px, largest change above 0) and
      `opposingStepsDoNotFlash` (tl-015 ticks 2 and 3, tl-019 ticks 1 and 2, N = 16, r = 6 resting frames, 180 frames
      each), each with `PROBE flash <sequence> <max> <largest change>`. Frame k of a series: x = k mod 2(N + r); for x <
      N + r step frame min(x, N) of a → b, else frame min(x − N − r, N) of b → a. The same series with r = 0 is a
      control, printed as `<sequence>-control` and not judged. From frame 2 to frame N − 1 of a step `partBuilds` does
      not grow, unless `retiredCount` had passed the shared limit;
    - `reduceFlashingHalvesTheGlow`; `reduceMotionHoldsTheBeatAndCuts`: two frame indices byte-equal, any frame of a
      step draws the end tick; ticks that are not adjacent, a given length of 1 … 15 and two snapshots that disagree
      cut to the end tick (P4).
  - Expected: at most 0.5 px; pairs byte-equal; at most 3 flashes in any 60-frame window (3 predicted, from 6 swings
    where 8 make a fourth flash; a 4 is a failed attempt and goes to the lead, never to a looser bound), largest change
    of each series at least 0.1; controls of 4, and a control below 4 is a finding about the test, named in the tick;
    band at least 0.02, far backdrop below 5 %, tier 3 below 0.005; the limiter runs under Reduce Flashing.
  - Requirements: FR-R03G2005-007, FR-R03G2005-009, FR-R03G2005-010; SC-R03G2005-001, SC-R03G2005-004 …
    SC-R03G2005-006; US4-1, US4-2, US4-3; E14.
  - Depends on: T-R03G2005-025. — Verified 2026-12-27: installed; every test named here exists and passes in
    `sim-27-look-x`, `sim-27-safety-x` or `stills-27-x`.

**Checkpoint:** the four P1 stories are drafted.

## Phase 7: US5 — Adaptive quality, same picture everywhere, real hero stills (P2)

**Goal**: four tiers, one pinned digest, a safe fallback and five real stills.
**Independent test**: the digest is equal on the host and iOS 27.2; five PNGs with their sums; the play is unchanged.

- [X] T-R03G2005-030 [P] [US5] (agent C) Table, refusal and variety tests, and the pin suite.
  - Files: `TL/SceneTests/TimeLockLabyrinthLookTests.swift` (scratch).
  - Work:
    - `digestAndLines`: the six lines, each ended by LF; prints `PROBE tl-look-digest <hex>`;
    - `invalidLooksAreRefused`: at least 12 looks in research D8's order, each naming its field, `r3-g20.look` for all;
      "light.", "glow." and "backdrop.<name>." fields through the three internal helpers of `LabyrinthLook`;
      one of them with an early value out of range and a late NaN, where the NaN is named; the standard table is never
      refused;
    - `varietyRangesHold`: 100 stored entries accepted, N 16 … 20, beat periods 218 … 267; no entry, a bad value or an
      unknown palette name gives neutral values and nocturne; the throwing initialiser names `variety.<name>`;
    - `tiersEqualDetailRows`: 4 tiers, `LabyrinthSceneDetail.table.count`, governor levels 0 … 3 give the tiers; tier 3
      has no film, pulse and glow, everything else is equal on every tier;
    - `TimeLockLabyrinthLookPinTests` with `lookDigestIsPinned`, the literal "RECORD", compared in `#if DEBUG`.
  - Expected: 2, 27, 179, 179, 179 and 175 fields; N in 2, 28, 28, 27 and 15 levels; 4 tests and 1; in all 23 and 1.
  - Requirements: FR-R03G2005-002, FR-R03G2005-007, FR-R03G2005-010, FR-R03G2005-011; SC-R03G2005-007; US5-1, US5-2;
    E19.
  - Depends on: T-R03G2005-026. — Verified 2026-12-27: installed; every test named here exists and passes in
    `host-look-all` (62 tests).
- [X] T-R03G2005-031 [P] [US5] (agent B) Refusals, tiers, encoding, digest and governor.
  - Files: `TL/Scene/TimeLockLabyrinthLook.swift` (scratch).
  - Work: `LabyrinthLook.init(values:)` in the refusal order through `FieldRangeCheck.firstRefusal`, the gap of
    `transitionFrames` right after the plain ranges (P11); the helpers `light`, `glow` and `backdrop`;
    `LabyrinthLookTable.standard`, `look(tier:)`, `lines()`, `digest`, `governor(level:budget:)` (seconds, 1/60).
  - Expected: the predicted digest; tier, light, 46 numbers, all stops, all backdrops, glow; tier 3 writes "none".
  - Requirements: FR-R03G2005-010, FR-R03G2005-011.
  - Depends on: T-R03G2005-027. — Verified 2026-12-27: installed; proved by `host-look-all` (62 tests) and the digest
    equal to the model's.
- [X] T-R03G2005-032 [P] [US5] (agent D) Fallback, lifecycle, look changes and seams.
  - Files: `TL/Experience/TimeLockLabyrinthLitDrawing.swift`, `TL/Experience/TimeLockLabyrinthShaders.swift`
    (scratch).
  - Work: `setLook`, `releaseGPU`, the flat `TimeLockLabyrinthGeometryDrawing` with `fallbackReason`, the members of
    `LitPartRenderScene` and `GlowLitScene`, the seams of T-002; `programSource(classIndex:)`, which does not throw.
  - Expected: an unknown program class or a failed build draws flat; nothing writes to a play; no seam in Release.
  - Requirements: FR-R03G2005-010, FR-R03G2005-011.
  - Depends on: T-R03G2005-028. — Verified 2026-12-27: installed; proved by `sim-27-look-x` (27 grids within 1/255) and
    `sim-27-safety-x` (14 tests).
- [X] T-R03G2005-033 [P] [US5] (agent A) Complete the three simulator suites.
  - Files: the three files of agent A in `TL/ExperienceTests/` (scratch), as in T-029.
  - Work:
    - `digestEqualsTheHost`: prints the digest and checks its form; the pin suite of the same row compares (P9);
    - `aFailedShaderFallsBack` (setup and build), `releaseResizeAndMemoryWarningRedrawTheSameFrame` (128 px and back, a
      new context), `nothingLeaks`, `drawingLeavesThePlayUnchanged` (beats, steps and a refused action),
      `tierThreeHasNoGlow` (tiers 1 and 2 drawn too), `everyTierFitsTheQuota` (arithmetic at 2,048 × 2,732 px);
    - `litStillsShowTheLook`: five PNGs of 256 × 256, tier 0, at rest, beat 0, with `PROBE lit-still <id> <runtime>
      sha256=<hex>`, written only when `VC_WRITE_STILLS` names a folder; per still level the stored witness, played
      through `TimeLockLabyrinthReplay.actions(for:in:)` and `TimeLockLabyrinthPlay`, draws the same PNG.
  - Expected: 6, 6 and 11 tests in the parity, still and safety suites; 0 leaked objects; `fallbackReason` set and a
    flat frame drawn; no other PNG is written.
  - Requirements: FR-R03G2005-010, FR-R03G2005-011; SC-R03G2005-005, SC-R03G2005-007, SC-R03G2005-008; US5-1 … US5-3;
    E16, E17.
  - Depends on: T-R03G2005-029. — Verified 2026-12-27: installed; every test named here exists and passes in
    `sim-27-look-x`, `sim-27-safety-x` or `stills-27-x`.

**Checkpoint:** every draft is handed over; none was installed.

## Phase 8: Install, measure and pin (lead)

- [X] T-R03G2005-034 (lead) Decide the held share, once, right before the scene install.
  - Files: none; with a lift the files that P2 names.
  - Work: `doorHold` here and `bloomHold` in Phase Garden are one formula, and the later of the two gates to commit its
    look lifts it (research D0). Read `git grep -n -F -e "func opening(" HEAD --
    Packages/ExperiencesRound03/PhaseGarden/Scene`. No line: `doorShare` stays local and R03-G21-05 finds it. A line:
    this gate lifts, by P2, before T-035.
  - Expected: no line, because this look is committed before Phase Garden's (P2); else the lift, quoted in the tick.
  - Requirements: FR-R03G2005-012.
  - Depends on: T-R03G2005-013. — Verified 2026-12-27: superseded by A21: the held share is lifted as
    `TickBlend.windowShare`; `doorShare` calls it; Phase Garden has no `opening` at HEAD and will call the same
    function.
- [X] T-R03G2005-035 (lead) Install agent B's three files and agent C's test file; run the look suite twice on one tree.
  - Files: `TL/Scene/TimeLockLabyrinthLook.swift`, `TL/Scene/LabyrinthPartCodes.swift`,
    `TL/Scene/LabyrinthShading.swift`, `TL/SceneTests/TimeLockLabyrinthLookTests.swift`.
  - Work: open the scene window; compare every draft with the committed `GhostTrail`; repeat row 1 if the game's folder
    moved. Retest every line of the agents' reports. A test that contradicts the code is decided by contract and model,
    and the tick says why.
  - Expected: 24 tests in both runs (23 and the probe); the same digest, the predicted one; `PROBE codes 200 1056648 0`
    and `PROBE reversible 129675 0 naive=7468`; new host tests at most 30 s of test time.
  - Check: `host-build-r2` (row 20 again): `timeout 540 swift build --package-path Packages/ExperiencesRound03
    --build-tests`.
  - Check: `host-look` (row 22): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    TimeLockLabyrinthLook --skip TimeLockLabyrinthLookPinTests`.
  - Check: `host-look-a2` (row 23): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    TimeLockLabyrinthLook --skip TimeLockLabyrinthLookPinTests`.
  - Requirements: FR-R03G2005-001 … FR-R03G2005-010; SC-R03G2005-003 … SC-R03G2005-005, SC-R03G2005-007.
  - Depends on: T-R03G2005-005, T-R03G2005-030, T-R03G2005-031, T-R03G2005-034, **R03-G20-04 recorded** (P6). — Verified
    2026-12-27: `host-build-r2` exit 0; `host-look` and `host-look-a2` 24 tests each in 29.3 s, the same digest
    87c5d40e…936e64, equal to the model's; `PROBE codes 200 1056648 0`, `PROBE reversible 129675 0 naive=7468`; no test
    contradicted the code.
- [X] T-R03G2005-036 (lead) Pin the digest, prove that the scene did not move, commit the scene.
  - Files: `TL/SceneTests/TimeLockLabyrinthLookTests.swift` (the literal); the contracts' implemented names.
  - Work: write the agreed hex, run the rows, commit B's and C's files. No iOS file is in this commit, so it may be
    pushed after the scan.
  - Expected: 1 test, then 62 tests (37 of R03-G20-04, 23, 1 and 1); lines 52 … 56 hold the five scene digests of
    `<t001 commit>`; the sources and flat stills of R03-G20-04 are unchanged; rows 28 and 29 list one and two files; no
    "RECORD" is left.
  - Check: `host-look-pin` (row 24): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    TimeLockLabyrinthLookPinTests`.
  - Check: `host-look-all` (row 25): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    TimeLockLabyrinthSceneTests`.
  - Check: `tl-scene-pins` (row 26): `python3 scripts/compare_line_range.py <t001 commit>
    Packages/ExperiencesRound03/TimeLockLabyrinth/SceneTests/TimeLockLabyrinthSceneTests.swift 52 56`.
  - Check: `scene-sources-unchanged` (row 27): `git diff --exit-code --stat <t001 commit> --
    Packages/ExperiencesRound03/TimeLockLabyrinth/Core
    Packages/ExperiencesRound03/TimeLockLabyrinth/Scene/TimeLockLabyrinthScene.swift
    Packages/ExperiencesRound03/TimeLockLabyrinth/Scene/TimeLockLabyrinthSceneCompiler.swift
    Packages/ExperiencesRound03/TimeLockLabyrinth/Experience/TimeLockLabyrinthGeometryDrawing.swift
    docs/apps/time-lock-labyrinth/stills`.
  - Check: `tl-no-shared-copy` (row 28): `git grep --no-index -L -F -e "base + SIMD3<Double>(repeating:" -e "lit +
    SIMD3<Double>(repeating:" -e "1e-5" -e ghostFade -e "cos(" --
    Packages/ExperiencesRound03/TimeLockLabyrinth/Scene/LabyrinthShading.swift`.
  - Check: `tl-no-blend-copy` (row 29): `git grep --no-index -L -F -w -e ease --
    Packages/ExperiencesRound03/TimeLockLabyrinth/Scene/LabyrinthPartCodes.swift
    Packages/ExperiencesRound03/TimeLockLabyrinth/Scene/LabyrinthShading.swift`.
  - Requirements: FR-R03G2005-001, FR-R03G2005-007, FR-R03G2005-010 … FR-R03G2005-012; SC-R03G2005-007.
  - Depends on: T-R03G2005-035. — Verified 2026-12-27: the literal is 87c5d40e…936e64; `host-look-pin` 1 test,
    `host-look-all` 62 tests in 116.5 s; the five scene digests, the sources and the flat stills are unchanged; rows 28
    and 29 list one and two files.
- [X] T-R03G2005-037 (lead) Manifest step 2, the files of agents D and A; commit, not pushed.
  - Files: `Packages/ExperiencesRound03/Package.swift`, `TL/Experience/TimeLockLabyrinthShaders.swift`,
    `TL/Experience/TimeLockLabyrinthLitDrawing.swift`, `TL/ExperienceTests/TimeLockLabyrinthLookParityTests.swift`,
    `TL/ExperienceTests/TimeLockLabyrinthLitStillTests.swift`,
    `TL/ExperienceTests/TimeLockLabyrinthLitSafetyTests.swift`.
  - Work: `TimeLockLabyrinthExperience` and its tests gain the four products of T-004 and `VisualCoreEffects` with
    `condition: .when(platforms: [.iOS])`. Read every reference of D and A against the installed scene API, because
    macOS compiles these files empty.
  - Expected: row 30 lists the file; row 38 prints at most 517 public declarations (292 and 230, less the lines
    that the tool counts once, A7), 0 undocumented; another
    count is explained in the tick by name. `git grep -n ForTesting -- Packages/ExperiencesRound03/TimeLockLabyrinth` is
    read: every seam stands inside `#if DEBUG || VISUALCORE_AUTOMATION`, because only CI builds these files in Release.
  - Check: `tl-no-vc-copy` (row 30): `git grep --no-index -L -E -e "(vec3|float|vec2|vec4|int|mat2) vc_[A-Za-z]+\(" --
    Packages/ExperiencesRound03/TimeLockLabyrinth/Experience/TimeLockLabyrinthShaders.swift`.
  - Check: `documented-decls` (row 38): `python3 scripts/check_public_api.py --packages
    Packages/ExperiencesRound03/TimeLockLabyrinth --baseline .build/r03g2005-tl-api.txt --update`.
  - Requirements: FR-R03G2005-001, FR-R03G2005-009, FR-R03G2005-011, FR-R03G2005-012.
  - Depends on: T-R03G2005-032, T-R03G2005-033, T-R03G2005-036. — Verified 2026-12-27: `tl-no-vc-copy` lists the file;
    `documented-decls` 516 public declarations, 0 undocumented; both game seams stand inside `#if DEBUG ||
    VISUALCORE_AUTOMATION`; committed, not pushed.

### The iOS 27.2 pass

- [X] T-R03G2005-038 (lead) Export exactly that commit, compile the iOS files for the first time, then push.
  - Files: none in the repository.
  - Work: refresh `<export>` with `git archive HEAD`, clone the ANGLE frameworks into it with `cp -c -R`, write the
    commit's hash into `.export-head`. No write switch is set. After exit 0 read the pre-push scan and push.
  - Expected: `TEST BUILD SUCCEEDED`. A build stopped at the limit goes on as `sim-build-27-x-r2`; a compile error is
    fixed, committed, exported again and built as the next `-rN`. Nothing is pushed before an exit 0.
  - Check: `sim-build-27-x` (row 31): `python3 <export>/scripts/xcodebuild_package.py --package
    Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action build-for-testing`.
  - Requirements: FR-R03G2005-001, FR-R03G2005-009.
  - Depends on: T-R03G2005-037. — Verified 2026-12-27: `sim-build-27-x` `TEST BUILD SUCCEEDED` at bdb883507, first
    attempt; the push is deferred with the CI read.
- [X] T-R03G2005-039 (lead) Look and parity on iOS 27.2.
  - Files: none.
  - Work: `pgrep` prints no build or test; no write switch in the shell; read `.export-head` first.
  - Expected: 24 tests in the scene bundle and 6 in the experience bundle; 27 grids and the composites within 2/255,
    moved vertices within 0.5 px; the pinned digest; at most 32 uniform vectors, none above the contract's count.
  - Check: `sim-27-look-x` (row 32): `python3 <export>/scripts/xcodebuild_package.py --package
    Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing
    TimeLockLabyrinthSceneTests/TimeLockLabyrinthLookTests TimeLockLabyrinthSceneTests/TimeLockLabyrinthLookPinTests
    TimeLockLabyrinthExperienceTests/TimeLockLabyrinthLookParityTests --result-name r03g2005-look-27-x`.
  - Requirements: FR-R03G2005-009, FR-R03G2005-010; SC-R03G2005-001, SC-R03G2005-007.
  - Depends on: T-R03G2005-038. — Verified 2026-12-27: `sim-27-look-x` 24 + 6 tests; 27 grids and the pane composite at
    most 1/255, moved vertices at most 0.06 px, the pinned digest, at most 20 uniform vectors.
- [X] T-R03G2005-040 (lead) Safety, with the flat still suite.
  - Files: none.
  - Work: the shell holds **no** write switch, because `TimeLockLabyrinthStillTests` writes files of the same names.
  - Expected: 14 tests, 11 and the 3 flat ones; at most 3 flashes, the largest change of each step series at least 0.1,
    the two control series quoted;
    the fallback; 0 leaks; the fingerprint unchanged; the five flat digests equal
    `docs/apps/time-lock-labyrinth/stills/ios27/SHA256SUMS`, read line by line.
  - Check: `sim-27-safety-x` (row 33): `python3 <export>/scripts/xcodebuild_package.py --package
    Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing
    TimeLockLabyrinthExperienceTests/TimeLockLabyrinthLitSafetyTests
    TimeLockLabyrinthExperienceTests/TimeLockLabyrinthStillTests --result-name r03g2005-safety-27-x`.
  - Requirements: FR-R03G2005-007, FR-R03G2005-010, FR-R03G2005-011; SC-R03G2005-006, SC-R03G2005-007.
  - Depends on: T-R03G2005-039. — Verified 2026-12-27: `sim-27-safety-x` 14 tests; both step series 3 flashes with 6
    resting frames (changes 0.53 and 0.48), their controls without rest 4, the beat 0; both fallbacks; the five flat
    digests equal `stills/ios27/SHA256SUMS`.
- [X] T-R03G2005-041 (lead) Draw the five lit stills and copy exactly these five.
  - Files: `docs/apps/time-lock-labyrinth/stills-lit/ios27/` (`tl-001.png`, `tl-021.png`, `tl-041.png`, `tl-061.png`,
    `tl-081.png`, `SHA256SUMS`).
  - Work: empty the export's `stills-lit/ios27` folder; set `TEST_RUNNER_VC_WRITE_STILLS` to its absolute path in the
    shell of row 34 only. Then copy the five PNGs **by name** and write `SHA256SUMS` over them with `shasum -a 256`.
  - Expected: 6 tests; class order in seven scenes, band, drawn checks and tl-001's pairs pass. A band below 0.02 at
    1,024 px is a failed attempt on record: no bound and no level changes without a dated amendment with the measured
    value. Then 5 stills with a largest difference of 0/255 and `SHA256SUMS: ok (5 stills)`.
  - Check: `stills-27-x` (row 34): `python3 <export>/scripts/xcodebuild_package.py --package
    Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing
    TimeLockLabyrinthExperienceTests/TimeLockLabyrinthLitStillTests --result-name r03g2005-stills-27-x`.
  - Check: `stills-copied-27` (row 35): `python3 scripts/compare_stills.py --a
    <export>/docs/apps/time-lock-labyrinth/stills-lit/ios27 --b docs/apps/time-lock-labyrinth/stills-lit/ios27 --ids
    tl-001 tl-021 tl-041 tl-061 tl-081 --limit 0`.
  - Check: `stills-sums-27` (row 36): `python3 scripts/compare_stills.py --a
    docs/apps/time-lock-labyrinth/stills-lit/ios27 --b docs/apps/time-lock-labyrinth/stills-lit/ios27 --limit 0`.
  - Requirements: FR-R03G2005-007, FR-R03G2005-011; SC-R03G2005-002, SC-R03G2005-004, SC-R03G2005-005,
    SC-R03G2005-008.
  - Depends on: T-R03G2005-040. — Verified 2026-12-27: `stills-27-x` 6 tests; band at 1,024 px from 0.032 (tl-061) to
    0.082; `stills-copied-27` and `stills-sums-27` ok, 5 stills, 0/255.
- [X] T-R03G2005-042 (lead) Look at the five stills at full size and commit them.
  - Files: `specs/r03-g20-05-glsl-lighting-and-post-processing-v/research.md`,
    `docs/apps/time-lock-labyrinth/stills-lit/ios27/`.
  - Work: one sentence per still against the table of quickstart step 8, naming each door's state from the picture
    before the record is read. If a door cannot be read, `panelAlpha` rises first (0.2 … 0.8), then `pathShare` falls,
    each through the model and the RECORD rule (plan §Pre-mortem).
  - Expected: five sentences; an unclear picture is recorded as such; no picture is called device evidence.
  - Requirements: FR-R03G2005-002, FR-R03G2005-003, FR-R03G2005-005; SC-R03G2005-008; US5-3.
  - Depends on: T-R03G2005-041. — Verified 2026-12-27: five sentences in research.md; every door's state is readable;
    slat pattern and sentinel glyphs are not at 256 px and are handed to R03-G20-10.

**Checkpoint:** the look is drawn, measured and stored on iOS 27.2.

## Phase 9: Polish and close (lead)

- [X] T-R03G2005-043 (lead) Untouched shared GLSL, slow expressions and the Release build.
  - Files: none (a slow expression goes back to its writer).
  - Work: before row 39 remove the game's own folders `TimeLockLabyrinth*.build` and
    `ExperiencesRound03_TimeLockLabyrinth*.build` under
    `.build-typecheck/out/Intermediates.noindex/ExperiencesRound03.build/Debug` at the repository root, and the
    `PendulumTimeglass*.build` folders of its scene and experience targets (P10); set a stamp; afterwards count the
    object files newer than it.
  - Expected: row 37 prints nothing. Row 39: at least one new object per Swift file of the game (40 after the installs:
    30 and 10) and per file of Pendulum's rebuilt targets, and no warning that names a file of this gate or a forwarded
    one. Row 40: the largest level's compile time, near R03-G20-04's 18.7 ms, and a Release build of the scene files; no
    digest is compared there. No row compiles the iOS files in Release; the tick says so.
  - Check: `vc-glsl-untouched` (row 37): `git diff --exit-code --stat <lift commit> --
    Packages/VisualCoreRendering/Sources`.
  - Check: `type-check-scan` (row 39): `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests
    --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100`.
  - Check: `compile-time` (row 40): `timeout 540 swift test -c release -Xswiftc -DVISUALCORE_AUTOMATION --package-path
    Packages/ExperiencesRound03 --filter TimeLockLabyrinthSceneTests.probeCompileTimeOfTheLargestLevel`.
  - Requirements: FR-R03G2005-010, FR-R03G2005-012; SC-R03G2005-008.
  - Depends on: T-R03G2005-042. — Verified 2026-12-27: `vc-glsl-untouched` prints nothing; `type-check-scan-r2` exit 0
    with 44 new objects of the game and 18 of Pendulum Timeglass, no slow expression (the first scan had not rebuilt
    Pendulum's files); `compile-time` 1 test in Release. No row compiles the iOS files in Release.
- [X] T-R03G2005-044 (lead) The mirror of CI group e, alone, after the last source change.
  - Files: `.github/workflows/ci.yml` only by the move rule.
  - Work: read the group's filter at HEAD first and use that one. Above 459 s Time-Lock Labyrinth moves to the next free
    letter with a dated comment, and both groups are measured as `ci-mirror-<letter>` and `ci-mirror-e-r2` (P8: letter h
    is taken).
  - Expected: 173 core and 62 scene tests of Time-Lock Labyrinth and at least 170 and 75 of Pendulum Timeglass; at most
    432 s, to 459 s a warning in the tick; the last mirror took 290.6 s, about 350 s expected. No test is shortened.
  - Check: `ci-mirror-e` (row 41): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    'PendulumTimeglass|TimeLockLabyrinth'`.
  - Requirements: SC-R03G2005-008.
  - Depends on: T-R03G2005-043. — Verified 2026-12-27: 173 core and 62 scene tests of Time-Lock Labyrinth, 170 and 75 of
    Pendulum Timeglass; 323 s from start to end; no split.
- [X] T-R03G2005-045 (lead) README and testing document.
  - Files: `README.md`, `docs/automatedtesting.md`.
  - Work: suites, counts and times as the logs print them; the R03-G20 row and the date. `README.md` is staged as a blob
    of HEAD's text plus this gate's hunk (`git show HEAD:README.md`, `git hash-object -w`, `git update-index
    --cacheinfo`), then a plain `git commit`.
  - Expected: only facts with a run-check; `git diff --cached` shows this gate's hunks only.
  - Check: `docs` (row 43): `python3 scripts/validate_docs.py`.
  - Requirements: SC-R03G2005-008.
  - Depends on: T-R03G2005-044. — Verified 2026-12-27: README row and docs/automatedtesting.md entry of the four looks;
    `docs` prints 0 problems.
- [X] T-R03G2005-046 (lead) The script tests of the closing batch, then the steering check.
  - Files: none.
  - Work: one attested run per closing batch. Read `git diff --stat <cited commit> -- scripts Tools`, where the cited
    commit is that of the last sibling gate with three exit-0 records. No output: the three records are cited by gate,
    name and date in the tick and nothing runs (P12). Any output: the three rows run here, alone and one after the
    other, with `--timeout 900` and no build, run-check, tick or ledger write of any gate beside them.
  - Expected: three cited or own records with exit 0 and their test counts (557, 508 and 356 in R03-G23-04); the
    steering check passes and is always run here.
  - Check: `script-tests-a` (row 44): `python3 scripts/test_scripts.py -k '__main__.[A-L]*'`.
  - Check: `script-tests-b` (row 45): `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'`.
  - Check: `script-tests-c` (row 46): `python3 scripts/test_scripts.py -k 'tool_tests_*'`.
  - Check: `autocreator` (row 47): `python3 scripts/validate_autocreator.py`.
  - Requirements: SC-R03G2005-008.
  - Depends on: T-R03G2005-045. — Verified 2026-12-27: cites `script-tests-a`, `-b`, `-c` of R03-G20-04 (2026-12-27,
    exit 0; 557 + 508 + 356 = 1,421 tests); `git diff --stat 3e606d687 -- scripts Tools` prints nothing; `autocreator`
    16 checks, 0 problems.
- [X] T-R03G2005-047 (lead) Read CI; do not wait for it.
  - Files: none.
  - Work: read the state once in the background.
  - Expected: the state as printed. While the pushed commit has no finished run the tick says "CI read deferred (owner's
    ruling of 2026-12-26)" and claims no green run. A failure is fixed before the next gate; a cancel for runner
    capacity is rerun.
  - Check: `ci-read` (row 48): `gh run list --workflow ci.yml --branch main --limit 3`.
  - Requirements: SC-R03G2005-008.
  - Depends on: T-R03G2005-046. — Verified 2026-12-27: CI read deferred (owner's ruling of 2026-12-26): `ci-read` shows
    run 52036946061 pending and two older runs cancelled; this gate's commits are not pushed yet, so no green run is
    claimed.
- [X] T-R03G2005-048 (lead) Reconcile the documents with the code and write the hand-over into this file.
  - Files: `specs/r03-g20-05-glsl-lighting-and-post-processing-v/` (spec, plan, research, data model, contracts,
    quickstart, tasks).
  - Work: "proposed" goes where a thing exists; deviations become dated amendments. The hand-over names gate and test:
    - R03-G20-06: at least 6 resting frames before a step in the opposite direction; at least 10 frames between two
      cuts, whatever causes them; a frame index of at most 60 a second; picking follows the moving traveler, cursor and
      pointers;
    - the gate that adds the experience core (at the latest R03-G20-10): `qualityTiers` equal to the look table's four;
    - R03-G20-09: shader source pins and the visual replay golden;
    - R03-G19-06: its opposite steps are counted the same way before a pace is chosen (O3);
    - R03-G21-05: third caller of `GhostTrail`; the answer of T-034 on the held share;
    - X-R03-G20: every iOS 26.5 run (parity, digest, `stills-lit/ios26`, comparison within 2/255), the shader pins, the
      package manifest and the app follow-through.
  - Expected: each line names its gate; `docs-r2` (the argv of row 43) exits 0.
  - Requirements: FR-R03G2005-009, FR-R03G2005-010, FR-R03G2005-012; SC-R03G2005-006 … SC-R03G2005-008.
  - Depends on: T-R03G2005-047. — Verified 2026-12-27: status lines, contracts and plan say what is built; the hand-over
    stands at the end of this file; `docs-r2` prints 0 problems.
- [X] T-R03G2005-049 (lead) Converge until nothing is appended.
  - Files: `specs/r03-g20-05-glsl-lighting-and-post-processing-v/tasks.md` and what the appended tasks name.
  - Work: `/speckit-converge`, then `/speckit-implement` for what it appended, each through its skill, in rounds. A
    scene edit repeats rows 24 … 29 as `-rN`; an edit in a file the simulator compiles refreshes the export, builds, and
    only then is pushed; its rows run again.
  - Expected: a last round with nothing appended.
  - Requirements: FR-R03G2005-001 … FR-R03G2005-012; SC-R03G2005-001 … SC-R03G2005-008.
  - Depends on: T-R03G2005-048. — Verified 2026-12-27: round 1 appended T-051 and T-052, round 2 T-053, round 3 nothing; `host-look-all-c1` 62 tests, `host-look-c2` 24, `sim-27-look-x-c1` 24 + 6 on iOS 27.2, exit 0.
- [X] T-R03G2005-050 (lead) The close.
  - Files: `README.md` (as a blob); the ledger, through its script only.
  - Work: every row has an exit-0 record or its written ruling (rows 44 … 46 may be the cited records of T-046). No pin
    is "RECORD". `git show --stat` of every commit of this gate names no shared path outside T-004, T-010, T-011, T-037
    and T-044. `planning_index.py build` if a spec directory is new, then row 49 last; `seal`, `record --result pass`,
    the README row, the pre-push scan, push, and `migration_ledger.py next`.
  - Expected: the ledger shows R03-G20-05 pass and names the next gate.
  - Check: `catalog` (row 49): `python3 scripts/build_catalog.py --check`.
  - Requirements: FR-R03G2005-001 … FR-R03G2005-012; SC-R03G2005-001 … SC-R03G2005-008.
  - Depends on: T-R03G2005-049. — Verified 2026-12-27: catalog exit=0 (catalog last); 53 passing, 0 failed attempts; record R03-G20-05 pass; README row "R03-G20-05 pass (2026-12-27)" staged as a blob; no physical destination in the gate's argvs; the last pin ran after the last test edit.

## Dependencies and order

- T-001 → T-002 → T-003 → the four agents. T-001 → T-004 → T-005 runs beside them; none of these waits for the window.
- Agent C: T-014 → T-018 → T-022 → T-026 → T-030. Agent B: T-015 → T-019 → T-023 → T-027 → T-031. Agent D: T-016 →
  T-020 → T-024 → T-028 → T-032. Agent A: T-006 → T-007 → T-008, and after T-007 T-017 → T-021 → T-025 → T-029 → T-033.
  The chains do not wait for each other.
- **The window:** R03-G19-05 recorded → T-009 → T-010 → T-011 → T-012 → T-013. It is the only wait on that gate.
- T-013 → T-034 → T-035 (also needs T-005, T-030, T-031 and R03-G20-04 recorded) → T-036 → T-037 (also needs T-032 and
  T-033) → T-038 → … → T-050, one after the other. T-043 and T-044 need only T-037 and may run earlier while no
  simulator run uses the machine and no source edit is open.
- **Other gates:** R03-G19-05 before T-009; R03-G20-04 before T-035; R03-G21-05 waits for T-010 and reads T-034's
  answer.
- **Stories:** US1 has no story before it. US2 needs US1's lamp and glass classes; US3 needs US1's classes; US4 needs
  the states of US2 and US3; US5 needs all four for its stills. The drafts of a story are complete on their own.

## Parallel example

1. After T-003, one message starts four agents: A with T-006, B with T-015, C with T-014, D with T-016. Each goes on
   along its chain; the lead meanwhile runs T-004 and T-005.
2. Example of one story, US3: C writes T-022 (states), A T-025 (drawn checks), B T-023 (states and classes) and D T-024
   (programs) at the same time, in seven different files.
3. Alone, always: every `swift build` and `swift test`, the mirror, every simulator run and every script-test run.

## Implementation strategy

- **MVP:** phases 1 … 3: a lit labyrinth with barred panes. It is drafted first, but the scene target is installed as a
  whole, so nothing half-lit is committed.
- **Increments:** US2 (the run), US3 (doors and verdict), US4 (steps and glow), US5 (tiers, digest, stills). The gate
  closes only with all five.
- **While R03-G19-05 is open** everything up to T-008 and T-033 goes ahead, and the lead works on other gates. A private
  ghost weight is never the way out.
- **As soon as it is recorded** the window comes first, because R03-G21-05 waits for it too.

## Coverage

| Requirement | Tasks |
|---|---|
| FR-R03G2005-001 shared light, lamp, glass, codes | T-004, T-007, T-014 … T-017, T-020, T-035 … T-038 |
| FR-R03G2005-002 palettes and backdrop | T-014 … T-016, T-030, T-035, T-042 |
| FR-R03G2005-003 board classes, caps, cores | T-014 … T-016, T-021, T-024, T-035, T-042 |
| FR-R03G2005-004 echoes | T-006, T-007, T-009, T-018 … T-021, T-026, T-035 |
| FR-R03G2005-005 doors, panes, dials | T-014 … T-016, T-022 … T-024, T-035, T-042 |
| FR-R03G2005-006 goal, rings, contact | T-022 … T-025, T-035 |
| FR-R03G2005-007 steps | T-019, T-026 … T-030, T-035, T-036, T-040, T-041 |
| FR-R03G2005-008 states and codes from records | T-002, T-005, T-014, T-015, T-018, T-019, T-022 … T-024, T-027, T-035 |
| FR-R03G2005-009 twin within 2/255 and 0.5 px | T-002, T-012, T-015, T-017, T-026, T-027, T-029, T-035, T-037 … T-039, T-048 |
| FR-R03G2005-010 glow, beat, tiers, digest | T-004, T-026 … T-033, T-035, T-036, T-039, T-040, T-043, T-048 |
| FR-R03G2005-011 play, lifecycle, fallback, refusals, stills | T-001, T-016, T-024, T-025, T-028, T-030 … T-033, T-036, T-037, T-040, T-041 |
| FR-R03G2005-012 lift and copy check | T-001, T-002, T-006 … T-013, T-034, T-036, T-037, T-043, T-048 |

T-003, T-049 and T-050 hold every requirement and are left out of the table.

| Success criterion | Tasks | Test or row that proves it |
|---|---|---|
| SC-R03G2005-001 | T-017, T-029, T-039 | `everyClassMatchesTheTwin`, `panesCompositeLikeTheTwin`, `movedVerticesProjectWithinHalfAPixel` |
| SC-R03G2005-002 | T-021, T-041 | `classOrderHoldsInStillsAndDrawnChecks` |
| SC-R03G2005-003 | T-001, T-005, T-014, T-018, T-022, T-035 | `everyCodedVertexDecodes`, `everyEchoFindsItsTick`, `statesEqualTheRules` |
| SC-R03G2005-004 | T-001, T-026, T-029, T-035, T-041 | `stepsAreReversible`, `movedVerticesMeetTheNextTick`, `doorsHoldThroughThePassage`, `aStepIsByteEqualInBothDirections` |
| SC-R03G2005-005 | T-014, T-026, T-029, T-033, T-035, T-041 | `glowingClassesKeepTheirBand`, `panesShowThePattern`, `glowLeavesTheSilhouettes`, `tierThreeHasNoGlow` |
| SC-R03G2005-006 | T-029, T-040, T-048 | `oneBeatDoesNotFlash`, `opposingStepsDoNotFlash`, `reduceFlashingHalvesTheGlow`, `reduceMotionHoldsTheBeatAndCuts` |
| SC-R03G2005-007 | T-022, T-025, T-026, T-030, T-033, T-035, T-036, T-039, T-040, T-048 | `lookDigestIsPinned`, `invalidLooksAreRefused`, `aFailedShaderFallsBack`, `nothingLeaks`, `drawingLeavesThePlayUnchanged`; row 26 |
| SC-R03G2005-008 | T-006, T-008 … T-013, T-025, T-033, T-041 … T-048 | `litStillsShowTheLook`, `brassPaletteDraws`; rows 6, 11 … 19, 34 … 36 and 41 |

| Acceptance scenario | Test |
|---|---|
| US1-1 | `classOrderHoldsInStillsAndDrawnChecks`, `classesKeepTheirOrder` |
| US1-2 | `everyClassMatchesTheTwin` |
| US1-3 | `panesCompositeLikeTheTwin`, `panesShowThePattern` |
| US2-1 | `everyEchoFindsItsTick`, `bandRuleFindsEveryTick` |
| US2-2 | `everyEchoFindsItsTick`, `weightFallsToTheFloorAndStays`, `presencesOfAStepSumToOne` |
| US2-3 | `glowingClassesKeepTheirBand`, `cappedClassesKeepTheirCaps` |
| US3-1, US3-2 | `statesEqualTheRules` |
| US3-3 | `statesEqualTheRules`, `goalReadsTheVerdict`, `caughtRunsStayDim` |
| US4-1 | `stepsAreReversible`, `aStepIsByteEqualInBothDirections` |
| US4-2 | `doorsHoldThroughThePassage`, `stepsAreReversible` |
| US4-3 | `reduceMotionHoldsTheBeatAndCuts`, `reduceFlashingHalvesTheGlow`, `oneBeatDoesNotFlash`, `opposingStepsDoNotFlash` |
| US5-1 | `tiersEqualDetailRows`, `tierThreeHasNoGlow` |
| US5-2 | `tiersEqualDetailRows`, `lookDigestIsPinned` |
| US5-3 | `litStillsShowTheLook`, `drawingLeavesThePlayUnchanged` |

| Edge case (spec order) | Test |
|---|---|
| E1 A gate that is never open | `statesEqualTheRules` |
| E2 A gate open in every slot | `statesEqualTheRules`, `stepsAreReversible` |
| E3 A traveler that waits | `stepsAreReversible` |
| E4 The traveler in a closed doorway | `panesShowThePattern`, `statesEqualTheRules` |
| E5 A swap contact | `swappingBodiesMeet`, `caughtRunsStayDim` |
| E6 A contact after the hold | `statesEqualTheRules` (`r03-g20-cx-after`) |
| E7 A run caught on the exit | `goalReadsTheVerdict`, `caughtRunsStayDim` |
| E8 A stranded run | `statesEqualTheRules` |
| E9 A certified-impossible fixture | `statesEqualTheRules` (`r03-g20-cx-swap`) |
| E10 A loop wrap | `pointersWrapWithTheLoop` |
| E11 The ends of the run | `stepsAreReversible`; the refused tick: `badCodesKeepThePartDark` |
| E12 The longest run | `everyEchoFindsItsTick` |
| E13 Two closed doors one behind the other | `panesAreFarToNear`, `panesCompositeLikeTheTwin` |
| E14 Two snapshots that disagree | `reduceMotionHoldsTheBeatAndCuts`, `statesEqualTheRules` |
| E15 A zero-length normal | `sharedTermsAreTheSharedTerms`, `everyClassMatchesTheTwin` |
| E16 Resize, context loss, memory warning, quota | `releaseResizeAndMemoryWarningRedrawTheSameFrame`, `nothingLeaks`, `everyTierFitsTheQuota` |
| E17 A shader compile failure | `aFailedShaderFallsBack` |
| E18 Codes that cannot be built | `uncodedPartsStayDark`, `badCodesKeepThePartDark` |
| E19 A level outside the curriculum, a bad variety | `varietyRangesHold` |

| Reason that cannot fire (spec §Lessons) | Owning test |
|---|---|
| codes and `VertexCode` "scale", "code", "total" on a curriculum scene | `everyCodedVertexDecodes` |
| refusals of `ghostFade`, `Palette`, `RadialGradient`, `LitLight` and `GlowSetting` for the standard table | `invalidLooksAreRefused` |
| an amplitude sum above 0.4 (the field maxima 0.3 and 0.1 only reach it) | `invalidLooksAreRefused` |
| the variety refusal of a stored entry; N below 16 | `varietyRangesHold` |
| the effect quota at 2,048 × 2,732 px | `everyTierFitsTheQuota` |

| Rows of the plan | Task | Rows of the plan | Task |
|---|---|---|---|
| 1, 2, 3, 4, 5 | T-001 | 30, 38 | T-037 |
| 6, 7, 8, 9 | T-009 | 31 | T-038 |
| 10, 11, 42 | T-010 | 32 | T-039 |
| 12, 13 | T-013 | 33 | T-040 |
| 14, 15, 16, 17 | T-012 | 34, 35, 36 | T-041 |
| 18, 19 | T-011 | 37, 39, 40 | T-043 |
| 20 | T-004 | 41 | T-044 |
| 21 | T-005 | 43 | T-045 |
| 22, 23 | T-035 | 44, 45, 46, 47 | T-046 |
| 24, 25, 26, 27, 28, 29 | T-036 | 48 | T-047 |
| | | 49 | T-050 |

- Planned repeats: `host-build-r2` (row 20) at T-035; `docs-r2` (row 43) at T-048. Conditional: `baseline-r2` and its
  companions when R03-G20-04 still commits, `sim-build-27-x-r2`, the CI split at T-044, the lift of T-034, `-rN` reruns.

## Points for the lead

**Ruling of 2026-12-27 (lead): all fourteen points are decided as recommended.** The analyze step carried them into the
documents (§Analyze amendments); where a point below still describes the former text, the documents hold. For P2 the
order is: this look is committed before Phase Garden's.

- **P1: The glow band's measuring size.** SC-R03G2005-005 and plan row 34 judge the band at 512 px, predicted 0.0400 …
  0.0602. R03-G19-05 predicted 0.0218 … 0.0373 at 512 px, measured 0.0073 … 0.0299 and had to judge at 1,024 px
  afterwards. By the same ratio (pt-061: 0.0316 predicted, 0.0133 measured) tl-081 would give about 0.017 against 0.02.
  *Recommendation:* amend SC-R03G2005-005, row 34 and research D10 before T-029: the band is judged at 1,024 px on all
  five levels, the 512-px gain is printed and not judged. Class order stays at 512 px. The bound stays 0.02.
- **P2: Who lifts the held share.** Plan decision 9 keeps `doorShare` local and names R03-G21-05 as the lifting gate.
  R03-G21-05 lifts only if `doorShare` is committed when it installs, and hands the lift back to this gate otherwise.
  Both gates wait for the same window, so either can come second. The plan has no row for that case. *Recommendation:*
  keep T-034. If Phase Garden is first, write `contracts/held-share.md` here with the text and the eleven checks of
  T-R03G2105-028 … T-R03G2105-032, callers exchanged, and add the rows to the plan. To avoid it, commit this look before
  Phase Garden's.
- **P3: Where the GLSL goes if Pendulum's half is reverted.** contracts/ghost-trail.md, proof 3, then moves the GLSL out
  of the shared library into this game's file. R03-G21-05 cannot install without `vc_ghostTick` in the shared library
  (its row 4), and would have to copy it. *Recommendation:* in that case keep `vc/ghosttrail.glsl` shared, name Phase
  Garden as its second caller in a dated amendment, and change proof 3 now.
- **P4: Paths without a named test.** Plan §Tests by name does not say where these are tested: the governor's levels
  (US5-2), an unknown palette name and a missing entry, the backdrop's limit 0.05, `sceneReason`, two snapshots that
  disagree, a given length of 1 … 15, a zero-length normal, the weight's range in the game, `r03-g20-cx-after` and
  `-cx-swap`, and the replayed witnesses that the spec calls "tested". *Recommendation:* as placed here, inside the
  named tests, so that the counts 23, 1, 6, 6 and 11 stay. `r03-g20-cx-hold` needs no look test: it takes the path of
  `r03-g20-cx-swap`.
- **P5: The count of row 38.** The plan wants it frozen here by a scratch compile; this draft built nothing. A text scan
  of the contract with the repository's own rule gives 120 public lines (contracts/look.md says 119) and, with one
  declaration per line, the 51 variables of `LabyrinthLookValues` and the four protocol members, 516 in all: 292 and
  224. *Recommendation:* one declaration per line with its own `///`, as R03-G19-05 ruled; correct 119 to 120; freeze
  516 as a prediction, and correct it by the names that T-002 adds.
- **P6: Which record is needed when.** quickstart.md asks for the records of R03-G20-04 and R03-G19-05 before every step
  after step 1; plan §Order of work lets the manifest, the probe and the drafts run before the lift and does not mention
  R03-G20-04 at all; the specification calls its record a precondition of the gate. *Recommendation:* as here: drafts,
  manifest and probe at once, the window after R03-G19-05, the scene install after R03-G20-04. Correct quickstart and
  plan. Manifest and probe touch the game's folder, so R03-G20-04's own open checks should run first.
- **P7: Four tests need seams that the contract does not name:** a frame part by part or with pulse and rhythm 0, a
  broken snapshot handed to the drawing, a forced setup failure and a forced build failure. *Recommendation:* internal
  members under `#if DEBUG || VISUALCORE_AUTOMATION`: `useSnapshotForTesting(_:)` as in Pendulum Timeglass; the failures
  through the shared `failSetupForTesting` and `failAfterBuildsForTesting`; pulse and rhythm 0 through a look made from
  `LabyrinthLookValues`. T-002 writes them down.
- **P8: Group h is taken.** Plan §CI timing moves the game to "the next free group, h"; since R03-G23-04 group h holds
  Aurora Geode, and i is the next free letter at tasks time. *Recommendation:* "the next free letter, read at T-044" in
  plan and tasks.
- **P9: Test system and digest literal.** The names of the lit suites have no `test` prefix, so XCTest would not run
  them, and `digestEqualsTheHost` sits in another target than the pin. *Recommendation:* Swift Testing in the three
  suites, serialised on the main actor like `TimeLockLabyrinthStillTests`; XCTest for `GhostTrailParityTests` like its
  neighbours, with the two names of T-006; one digest literal, compared by the pin suite that row 32 runs on iOS too.
- **P10: Row 39 covers only new files.** The forwarding edits three committed files of Pendulum Timeglass.
  *Recommendation:* remove its scene and experience folders as well and read the warnings of those three files.
- **P11: The gap in the range of `transitionFrames`.** 0 or 16 … 60 cannot be expressed in `FieldRangeCheck`; research
  D8 puts the refusal at its place in the encoding order. *Recommendation:* check it right after all plain ranges, as
  Pendulum Timeglass does, and say so in D8 and contracts/look.md.
- **P12: Citing the script tests.** The plan runs rows 44 … 46 always; the owner's rule forbids a rerun on an unchanged
  tree. The suites also read files outside `scripts` and `Tools`, for example the real catalog and steering documents.
  *Recommendation:* cite the sibling's three records when `scripts` and `Tools` did not change since, and rely on rows
  43, 47 and 49 for the documents; write the cited records as the ruling for the three rows, because the close asks for
  one per row.
- **P13: The place of rows 12 … 14 and the push.** The plan runs them before the forwarding commit and pushes after row
  17. `GhostTrailParityTests` compiles for the first time in row 14, and one export of the forwarding commit serves rows
  14 … 17. *Recommendation:* the order of T-010 … T-013: two commits, one export, rows 14 … 17, push, then the reference
  regression.
- **P14: Stale or loose sentences.** Plan §Order of work, §Neighbouring lifts and research §0, D0 say that Pendulum's
  look is not in the repository; it is committed since `ca7d9fdf2`. Plan row 1 compares with a commit named by T-001
  itself, which can never differ. The specification speaks of a beat period of 240 frames for the flash test, but
  tl-015's own pace gives 263. *Recommendation:* correct the first in T-002; let `<t001 commit>` be the last commit that
  touched the game, as here; test 263 frames and write "one beat period (263 frames for tl-015)".

## Analyze amendments

Applied on 2026-12-27 by the analyze step. A1 … A20 are its findings, P1 … P14 the ruled points above. Changes of
meaning: P1 (SC-R03G2005-005) and A1 (SC-R03G2005-006 gains a printed control series); all others clarify.

- **A1** (research D9, spec SC-006, plan, T-029, T-040): the step series is defined frame by frame, the margin is stated
  in swings (6 against 8), and a control series without a rest shows that the counter can reach 4.
- **A2** (contracts/shaders.md, T-016): `tl_metal` and `tl_echo` stand inside the `#if` of the programs that declare
  their uniforms; otherwise every other program fails to compile and the game draws flat.
- **A3** (contracts/look.md, data-model, T-023): `LabyrinthStateUniforms` stores `panes`; `hasPane` cannot be derived
  from the closure.
- **A4** (contracts/look.md, T-028): the doors of the two snapshots of a step have two cache keys, and the upper door
  supplies only a pane that the lower one lacks.
- **A5** (contracts/shaders.md): the vertex body declares `p`, `n` and `code`; the text before `main` is listed.
- **A6** (contracts/shaders.md): `vc_litSpecular` is a float; the lamp and glass functions get `vec3(shine)`.
- **A7** (contracts/look.md, plan row 38, T-037): 292 and 230 public declarations. The tool counts equal lines once, and
  at
  least five of the new lines exist in the scene already, so it prints at most 517 (measured on the drafts 2026-12-27).
- **A8** (contracts/look.md, T-030, T-031): the "light.", "glow." and "backdrop.<name>." refusals come from three
  internal helpers; `init(values:)` cannot raise them.
- **A9** (plan, T-029): `oneBeatDoesNotFlash` also asks for a change above 0; a drawing that ignored the beat passed.
- **A10** (plan, T-029): "a frame of a step changes uniforms only" is asserted through `partBuilds`.
- **A11** (research D9, plan §Carry-forward, spec §Assumptions, T-048): 60 frames are one second only while the frame
  index advances at most 60 times a second; handed to R03-G20-06.
- **A12** (spec §Canonical encoding): the sentence names the order of R5 and names the light once.
- **A13** (contracts/shaders.md, T-020): band origin, pitch and pane width are named constants, not literals.
- **A14** (contracts/look.md, T-014): the pane's top comes from the compiler; the film test has a tolerance of 1e-9 nm.
- **A15** (contracts/shaders.md): the dial pulse has length 1 and rhythm 0.
- **A16** (contracts/look.md): the sentence on a memberwise initialiser is gone; `GlowLitScene` is an extension.
- **A17** (checklists/look.md): F1 … F22.
- **A18** (T-012): a reverted GLSL half leaves `vc/ghosttrail.glsl` shared, as proof 3 already says.
- **A19** (T-037): the test seams are read against their `#if`, because no row compiles the iOS files in Release.
- **A20** (T-002): the task checks the contracts that this step corrected instead of writing them.
- **A21** (2026-12-27, ruling R9 of R03-G22-05; replaces P2 and the local form of plan decision 9): the lift window of
  T-009 … T-013 also installs `TickBlend.windowShare(_:from:to:)`, as
  specs/r03-g22-05-glsl-lighting-and-post-processing-v/
  contracts/window-share.md writes it, with 4 tests in `TickBlendTests`. The API baseline grows by 6 lines, not 5; row
  6 also runs `TickBlendTests` (10 tests) and row 7 the parameters bundle. `LabyrinthShading.doorShare` calls it, bit
  for bit. T-034 is thereby done by the install, and `contracts/held-share.md` is never written.
- **P1** (spec SC-005, plan row 34, research D10, quickstart, T-029, T-041): the glow band is judged at 1,024 px.
- **P2** (plan §Neighbouring lifts and §Order of work, T-034): this look comes before Phase Garden's; the other case is
  written down.
- **P3** (contracts/ghost-trail.md proof 3, plan §Order of work, T-012): the GLSL stays shared in every case.
- **P4** (plan §Tests by name): each path names the test that holds it.
- **P5** (contracts/look.md): one public declaration per line with its own `///`; the count is A7's.
- **P6** (quickstart, plan §Order of work): which record is needed before which step.
- **P7** (contracts/look.md §Test seams): `useSnapshotForTesting(_:)` and the shared switches.
- **P8** (plan §CI timing): the next free letter, read at T-044.
- **P9** (plan §Tests by name): Swift Testing for the lit suites, XCTest for `GhostTrailParityTests`, one digest
  literal.
- **P10** (plan row 39): Pendulum Timeglass's build folders are removed too and its three files are read.
- **P11** (research D8, contracts/look.md, T-031): `transitionFrames` is checked right after all plain ranges.
- **P12** (plan row 44, T-046): the script tests may be cited.
- **P13** (plan §Order of work): two commits, one export, rows 14 … 17, push, then rows 12 and 13.
- **P14** (research §0 and D0, plan, spec): Pendulum's look is committed; `<t001 commit>` is the last commit that
  touched the game; the beat period is 263 frames.

## Hand-over (T-R03G2005-048, 2026-12-27)

- **R03-G20-06**: at least 6 resting frames before a step in the opposite direction (without them `sim-27-safety-x`
  counts 4 flashes, with them 3); at least 10 frames between two cuts, whatever causes them; a frame index of at most
  60 a second; picking follows the moving traveler, cursor and pointers.
- **R03-G20-10**: the first gate with an experience core sets `qualityTiers` equal to the four rows of the look table,
  with its test. It also looks at the slat patterns of the panes and the sentinels' glyphs at full screen, because the
  256 px stills do not show them (research.md); if they cannot be read there, `panelAlpha` rises first.
- **R03-G20-09**: pins the digest of the expanded shader sources and makes the visual replay golden.
- **R03-G19-06**: counts the flashes of its opposite steps in the same way before a pace is chosen (O3).
- **R03-G21-05**: third caller of `GhostTrail`; its held share calls `TickBlend.windowShare` too.
- **X-R03-G20**: every iOS 26.5 run (parity, digest, `stills-lit/ios26`, comparison within 2/255), the shader pins, the
  package manifest and the app follow-through.

## Phase 10: Convergence

- [X] T-R03G2005-051 (lead) Check the vertex codes at every tick 0 … H of the five still levels, start and target, in
  `everyEchoFindsItsTick`
  next to the echoes (`TimeLockLabyrinthLookTests.swift`), per SC-R03G2005-003 (partial). Findings 1. — Verified
  2026-12-27: 150 scenes, 878,190 coded vertices, 0 wrong; `host-look-all-c1` 62 tests.
- [X] T-R03G2005-052 (lead) Correct the documents: held share lifted as `TickBlend.windowShare` (plan decision 9, order
  of work, reuse; spec
  FR-012, summary, file list), +6 API lines, 516 declarations measured, digest pinned, `amplitudeSum` as a reason that
  cannot fire, padded counts of `u_board` and `u_cursor`, the padding helper of T-023, the quickstart cells that
  R03-G20-10 judges, and the time of group e in the testing document, per T-R03G2005-048 (contradicts). Findings 2 … 10.
  — Verified 2026-12-27: the ten places read again and corrected; no look value changed.

## Phase 11: Convergence

- [X] T-R03G2005-053 (lead) Take the words "proposal" from what is built (spec §How figures are marked, input schema,
  surface classes, canonical encoding) and read the test time of the look suites again after the sweep of T-051, for
  this gate, R03-G21-05 and R03-G23-05, per T-R03G2005-048 and the test-time bound of the spec (contradicts). — Verified 2026-12-27: no built thing is called a proposal; `host-look-c2` of the three gates: 24 tests in 28.7 s, 23 in 30.2 s, 34 in 19.1 s.
