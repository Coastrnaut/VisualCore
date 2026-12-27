# Tasks: R03-G23-05 — Aurora Geode: GLSL lighting and post-processing visual signature

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/look.md](contracts/look.md), [contracts/shaders.md](contracts/shaders.md), [quickstart.md](quickstart.md),
[checklists/look.md](checklists/look.md) (42 of 42; its corrections F1 … F22 are in the documents and bind here)

**Format**: `- [ ] T-R03G2305-NNN [P?] [USn?] (owner) title`, then Files, Work, Expected, Check, Requirements and
Depends on. `[P]` runs beside the other owners' open tasks, because it writes other files; `[USn]` names the user story
of spec.md; the owner is the lead or one agent A … D. `T-0NN` is short for `T-R03G2305-0NN`.

**No device and no owner tasks.** Frame time, thermal behaviour, memory and the look on D1 → D2 → D3 belong to the
device campaign after ImplementationLock-100 (`guard-device`; D3 is never updated from iPadOS 26.5). No argv here names
a physical destination, and no simulator figure is a device figure. Every iOS 26.5 run of this look is X-R03-G23's.

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G23-05 --name <name> --timeout 540 --
  <argv>`; the three script-test runs take `--timeout 900`. "Row n" is a row of plan.md §Run-checks. A task names its
  rows; their argvs stand once, in §Run-check rows below.
  - Argument lists only: no shell wrapper, pipe, redirection or inline script. Relative paths only. A new name for
    every run. Quotes around an argument are for the shell.
  - A rerun takes the next free `-rN`, for a simulator row also in `--result-name`, because an existing bundle stops
    the run. A third digest run is `host-look-a3`. `docs-r2` is planned (T-052), so another rerun of row 33 is `-r3`.
    A failed record stays.
  - The write switch `TEST_RUNNER_VC_WRITE_STILLS` lives in the shell environment of row 25 alone, never in an argv.
    `AuroraGeodeStillTests` (row 24) writes files of the same names under the same switch.
- **Exit 0 is not enough** for rows 4, 5, 7 … 11, 16, 20, 22 … 25, 30, 32 and 38: the tick quotes their output. A filter
  or an `--only-testing` name that matches nothing also exits 0, so the tick quotes the line `Test run with <n> tests`
  of every bundle. A smaller number than the one named here fails the row; a test added later changes the number here
  first.
- **Ticks:** a box is ticked only after `exit=0` was read in the run-check record, never chained after an unread run.
  The tick names the date, the checks and every count as the log prints it. An agent's report is never evidence.
  `scripts/tick_task.py` commits the whole tree, so ticks go into the commit of their step by hand. No tick, run-check
  or ledger write happens while script tests of any gate run.
- **`<base>`** is the last commit that touched Aurora Geode at T-001, `31456159d` at tasks time.
- **`<export>`** is a `git archive HEAD` export outside the Documents folder, written as a relative path; the real path
  stands only in the attested argv. Several gates share it: it is refreshed only when no run of another gate uses it.
  The lead reads its `.export-head` before each of rows 21 … 26; another hash than this gate's stops the row.
- **`<scratch>`** is a folder outside the repository for drafts and briefs.
- **Paths:** `AG` is `Packages/ExperiencesRound03/AuroraGeode`; the spec directory is
  `specs/r03-g23-05-glsl-lighting-and-post-processing-v`.
- **Order:** within a story each agent drafts its tests from the contracts and the model before the code they prove. A
  Swift target compiles only as a whole, so the drafts of US1 … US5 are installed together (host T-038, iOS T-040);
  each story's tests are named in its phase and read there. The expected numbers come from the model
  (`.autonomy/private/lead-scripts/g2305`) and contracts/look.md §Expected values, never from the code under test,
  because one agent writes a file and its test.

### Ownership (one writer per file)

| Owner | Files | Tasks |
|---|---|---|
| Lead | `Packages/ExperiencesRound03/Package.swift`; the pin literal; `docs/apps/aurora-geode/stills-lit/ios27/`; `README.md`; `docs/automatedtesting.md`; this spec directory | T-001 … T-003, T-038 … T-054 |
| Agent A | `AG/Scene/AuroraGeodeLook.swift`, `AG/SceneTests/AuroraGeodeLookTests.swift` (with `AuroraGeodeLookPinTests`) | T-004, T-005, T-010, T-011, T-033, T-034 |
| Agent B | `AG/Scene/AuroraGeodePartCodes.swift`, `AG/SceneTests/AuroraGeodeStepTests.swift` | T-006, T-007, T-017, T-018, T-023, T-024, T-028, T-029 |
| Agent C | `AG/Scene/AuroraGeodeShading.swift`, `AG/SceneTests/AuroraGeodeReadabilityTests.swift`, `AG/SceneTests/AuroraGeodeLookProbeTests.swift` | T-008, T-012, T-013, T-019, T-020, T-025, T-030, T-035 |
| Agent D | `AG/Experience/AuroraGeodeShaders.swift`, `AG/Experience/AuroraGeodeLitDrawing.swift`, `AG/ExperienceTests/AuroraGeodeLookParityTests.swift`, `AG/ExperienceTests/AuroraGeodeLitStillTests.swift` (with `AuroraGeodeLitReadableTests`), `AG/ExperienceTests/AuroraGeodeLitSafetyTests.swift` | T-009, T-014 … T-016, T-021, T-022, T-026, T-027, T-031, T-032, T-036, T-037 |

- Agents draft in scratch copies, hand each file over separately and never build in the repository, run tests, commit,
  push or tick. They may run a copy of the model. After the install a file is the lead's.
- Never edited here: `AG/Core`, `AG/CoreTests`, the three files of `AG/Scene` and the three of `AG/SceneTests` from
  R03-G23-04 with their fixtures, `AG/Experience/AuroraGeodeGeometryDrawing.swift`,
  `AG/ExperienceTests/AuroraGeodeStillTests.swift`, `docs/apps/aurora-geode/stills/`, everything in
  `Packages/VisualCore` and `Packages/VisualCoreRendering`, `docs/api/` and `.github/workflows/ci.yml`.
- **Shared files** (`Package.swift`, `README.md`, `docs/automatedtesting.md`) are read again before each edit; only this
  gate's hunks are staged. `README.md` is staged as a blob (T-049), never with `git add` or `git commit -a`.
- **Install windows:** before each, `pgrep -fl 'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing and
  `git status --short -- Packages docs/api` shows no foreign file that the build would read half done. Nothing is edited
  while a run compiles the working tree, and no host test runs beside a simulator run.
- **Commits:** explicit paths, no trailers. `python3 scripts/prepush_scan.py` runs after every commit and is read before
  every push.
- **First iOS compile before the push.** iOS files compile empty on macOS. The commit of T-040 is pushed only after row
  21 exited 0 on an export of exactly that commit. `main` is shared and a push takes every local commit with it, so
  nothing is pushed in between. A later edit of an iOS file is committed, exported and built before it is pushed.
- **Rules for every file:** Swift 6 strict concurrency; one public declaration per line with its own `///` (range, cost,
  determinism); plain `catch` around typed throws; flat arrays and loops instead of nested literals in tests; no clock,
  random source, absolute path, e-mail- or UUID-shaped literal; GL and UIKit code in `#if os(iOS)`; test seams of a
  library target in `#if DEBUG || VISUALCORE_AUTOMATION`; game GLSL defines only `ag_` functions and `AG_` constants; no
  `#version` line. The simulator suites are Swift Testing, `@Suite(.serialized) @MainActor`, like
  `AuroraGeodeStillTests`.
- **Texts that the grep rows read:** they read comments too. `AuroraGeodeShading.swift` holds neither `albedo * base`
  nor `1e-5`; `AuroraGeodePartCodes.swift` not the word `ease`; it and `AuroraGeodeLitDrawing.swift` neither `.sorted`
  nor `.sort(`; `AuroraGeodeShaders.swift` no definition of the form `vec3 vc_…(`; `AuroraGeodeLitDrawing.swift` none of
  `vcglBlendFunc`, `GL_BLEND`, `GL_CULL_FACE` and `premultipliedAlpha`; `AuroraGeodeLook.swift` not the text
  `0.35, -0.45, 0.82`.

### The shared window share

- R03-G20-05 lifts `TickBlend.windowShare(_:from:to:)` once, together with `GhostTrail`, by
  `specs/r03-g22-05-glsl-lighting-and-post-processing-v/contracts/window-share.md`. This look calls it for its three
  windows and writes no local form, whatever the wait. This gate has no lift window and no reference regression.
- Row 5, `window-caller`, asks whether the shared function is in HEAD. Drafts may call it before; until then they are
  compiled, if at all, beside a scratch copy of that contract's text.

### RECORD rule

- The pin literal of `AuroraGeodeLookPinTests` is "RECORD" until rows 8 and 9, two exit-0 runs on one tree, print the
  same `PROBE ag-look-digest <hex>`. The lead then writes the agreed hex and runs row 10. `digestIsStable` prints the
  line, because rows 8 and 9 do not run the pin suite.
- The model predicts `346e1aa9b8345dd952058ebfc88ab03dd945f745ec4d15f7cce523bf1bb3a4b3`. Another value is a finding:
  `lines()` is compared line by line with the model's `aglook.lines()` before anything is pinned.
- A later change of a look value goes through the model first, then resets the literal and repeats rows 8 … 11, the
  export and rows 21 … 27.
- Digests are compared in `#if DEBUG` only. The five scene digests of R03-G23-04 are not pinned again. PNG digests are
  printed and stored in `SHA256SUMS`, not asserted.

### Fixtures (deterministic; no seed is needed because nothing is random)

No fixture file. A drawn scene is the text `<level id> <start or target or edit n> <tier> <beat> <frame>/<N>`. Levels,
targets, witness edits, palettes and varieties come from the public curriculum loader; the ten `r03-g23-*` levels from
`AG/SceneTests/AuroraGeodeSceneFixtures.swift`, which only the scene tests can see; parity cells are formulas of (x, y).

| Case | Palette | What it shows |
|---|---|---|
| ag-001 target (still) | quartz | three signs on W behind three curtains; the ring; counterexample 1 |
| ag-021 target (still) | obsidian | two lights, nine lit signs; one beat of 224 frames |
| ag-041 target (still) | amethyst | rays white at the light and coloured at the exit |
| ag-061 target (still) | quartz | fourteen lit signs, a side of length 1 |
| ag-081 target (still) | quartz | one, two and three dots on a cut crystal |
| ag-001 start | quartz | `dark:4.0`, the frame on the bed, three dark signs |
| ag-082 start | tourmaline | nine matched, two stray, the plate |
| ag-021 edit 2, N = 22, frames 0, 4, 11, 18, 22 | obsidian | a step both ways; counterexample 2 |
| ag-021 edit 2, N = 20, 180 frames from 21 drawn | obsidian | the worst alternation |
| ag-006 target | citrine | the fifth palette, drawn and not stored (P4) |
| `r03-g23-wide` | obsidian, neutral variety | four lights, every bevel |
| `r03-g23-cx-opposite`, `-cx-spill`, `-cx-collide` | obsidian, neutral variety | certified impossible; the look follows the physical verdict |

- **End-to-end scenario:** each still level's stored edits run through `AuroraGeodeReplay.actions(for:in:)` and a fresh
  `AuroraGeodePlay` → settings → `AuroraGeodeSceneCache` → codes and states → lit frame → PNG digest, on iOS 27.2.

### Lessons carried (applied up front)

- **The glow band was predicted 1.2 to 3 times too bright** by a sibling's ray cast (research D10). A band below 0.02 is
  a failed attempt on record and goes to the lead; no level and no bound changes without a dated ruling.
- **Masks need depth.** `ProjectedCoverage` has no depth test: opaque classes come from a depth-tested CPU footprint.
- **`CoverageLayers.glowBand` leaves out every pixel of its `parts`:** the emitting silhouettes are passed as `source`
  and as `parts`; the mask of every part only for the far backdrop.
- **A refused part's state is written in its own draw,** never for its kind; the reason lists every failing part.
- `compare_stills.py` skips a missing `SHA256SUMS` silently: the `SHA256SUMS: ok (5 stills)` line is required.

## Phase 1: Setup (lead)

- [ ] T-R03G2305-001 (lead) Baselines, before any edit.
  - Files: none in the repository; `.build/r03g2305-ag-api-before.txt` (not committed).
  - Work: read `git log --format=%h -1 -- Packages/ExperiencesRound03/AuroraGeode docs/apps/aurora-geode` and fix
    `<base>`; read `git status` and the ledger state of R03-G17-05, R03-G19-05, R03-G20-05 and R03-G21-05.
  - Expected: row 1 prints nothing. Row 2 prints `99 checks, 0 missed`, three `FINDING` lines and the look digest of the
    RECORD rule; another digest stops the gate. Row 3: 0 undocumented, 272 public declarations at tasks time. Row 4:
    four lines.
  - Check: `baseline` (row 1), `model` (row 2), `documented-decls-before` (row 3), `adopted-present` (row 4).
  - Requirements: FR-R03G2305-011, FR-R03G2305-012; SC-R03G2305-007, SC-R03G2305-008.
  - Depends on: none.
- [ ] T-R03G2305-002 (lead) Make the copy check and freeze every name that crosses two agents.
  - Files: `research.md`, `contracts/look.md`, `contracts/shaders.md` of the spec directory.
  - Work: compare the drafted twin, codes and shader functions with the committed looks of round three (P3) and write
    the result into research.md as D14. The analyze step carries §Corrections into the documents, the declarations of P1
    and the seams of P5 among them; check them against HEAD. From here on the lead alone changes a name and tells every
    agent.
  - Expected: one lift candidate, the red-flash count, or a named second one with its caller. A grep finds a declaration
    for every type, member and seam that a second agent uses. No look value changes.
  - Check: none of its own; `docs` (row 33) reads the documents at T-049.
  - Requirements: FR-R03G2305-008, FR-R03G2305-009, FR-R03G2305-012.
  - Depends on: T-R03G2305-001.
- [ ] T-R03G2305-003 (lead) Write the four agent briefs.
  - Files: none in the repository (`<scratch>`).
  - Work: per agent its files, contracts, data-model rows, research sections, fixtures, §Rules for every file, the grep
    texts, the model's output and the hand-over folder.
  - Expected: no file stands in two briefs. A, B and C know each other's contract names, D both contracts; nobody waits
    for another agent's file.
  - Check: none; the briefs are read against §Ownership.
  - Requirements: FR-R03G2305-001 … FR-R03G2305-012.
  - Depends on: T-R03G2305-002.

## Phase 2: Foundational (drafts that every story uses)

- [ ] T-R03G2305-004 [P] (agent A) Tests of palettes, variety and lengths.
  - Files: `AG/SceneTests/AuroraGeodeLookTests.swift` (scratch).
  - Work: `palettesMatchTheSpec` (25 stops, linear luminances of the spec table within 5e-4, and the class-table numbers
    that are not encoded: lamp albedo 0.30, cores of pins and dots, tint shares 0.35, 0.5 and 0.8); `backdropsStayDark`
    (every channel at most 0.05); `stepAndBeatLengths` (N 22 … 27 in 12, 18, 24, 20, 24 and 2 levels, beat 218 … 266
    stored and 218 … 267 bound, N at least 20, 0 for a cut); `varietyRefusedByName` ("variety.<name>"; no entry, a
    refused value and an unknown palette name give neutral values and obsidian; 100 stored entries accepted).
  - Expected: 4 tests; palette counts 26, 19, 17, 20 and 18 in encoding order.
  - Check: `host-look` (row 8), read at T-038.
  - Requirements: FR-R03G2305-002, FR-R03G2305-007, FR-R03G2305-010, FR-R03G2305-011; SC-R03G2305-007; E15.
  - Depends on: T-R03G2305-003.
- [ ] T-R03G2305-005 (agent A) Error, palettes, variety and the look's stored fields.
  - Files: `AG/Scene/AuroraGeodeLook.swift` (scratch).
  - Work: `AuroraGeodeLookError` with reason code `r3-g23.look`; `AuroraGeodePalette` ("encoding order; an unknown name
    is obsidian"); `AuroraGeodeVariety` ("0.8 … 1.2, 0.85 … 1.15, 0.9 … 1.1; neutral (1, 1, 1)"); `AuroraGeodeLook`
    ("tier, light, 29 numbers, 5 palettes, 5 backdrops, glow"); `colours`, `backdrop`, `stepLength`, `beatPeriod`.
  - Expected: `Palette`, `RadialGradient`, `LitLight` and `GlowSetting` are the shared types; no colour code of its own.
  - Check: `host-look` (row 8), read at T-038.
  - Requirements: FR-R03G2305-002, FR-R03G2305-007, FR-R03G2305-010.
  - Depends on: T-R03G2305-004.
- [ ] T-R03G2305-006 [P] (agent B) Tests of the codes.
  - Files: `AG/SceneTests/AuroraGeodeStepTests.swift` (scratch).
  - Work: `codesDecode`: every coded vertex of the 200 scenes and of `r03-g23-wide` decodes to its piece, on row 0 and
    on rows 1 … 3 of the still levels; `PROBE codes <vertices> <mismatches>`; `codesPastTheirRunsAreNone`: a code past
    the runs is the state "none", and a part with a wrong vertex count throws `codes(part:)`.
  - Expected: 0 mismatches; largest code 23 below 64; 30,441 vertices at the rules bound, by arithmetic over the runs
    (18,981, 10,032 and 1,428); 2 tests.
  - Check: `host-look` (row 8), read at T-038.
  - Requirements: FR-R03G2305-008; SC-R03G2305-004; E21.
  - Depends on: T-R03G2305-003.
- [ ] T-R03G2305-007 (agent B) Draw kinds, lanes, runs and coded copies.
  - Files: `AG/Scene/AuroraGeodePartCodes.swift` (scratch).
  - Work: `AuroraGeodeDrawKind` ("10 kinds; `aurora` parts of the scene become `marks` and `curtains`"),
    `AuroraGeodeLane` ("code 3k + b, 0 … 23"), `scale` 64, `runs`, `coded` ("run totals equal the part's vertex count")
    and `aurora(older:newer:)` over the union in lane order, through `VertexCode` and `Mesh.merged`; C10's table.
  - Expected: a `VertexCodeError` is mapped with a plain `catch`; ground, crystal, lattice and verdict have no runs.
  - Check: `host-look` (row 8), read at T-038.
  - Requirements: FR-R03G2305-004, FR-R03G2305-008.
  - Depends on: T-R03G2305-006.
- [ ] T-R03G2305-008 [P] (agent C) The twin's constants and its input value.
  - Files: `AG/Scene/AuroraGeodeShading.swift` (scratch).
  - Work: the 24 constants in encoding order as public statics (the GLSL writer lives in another module; the look table
    encodes them), the named numbers that are not encoded, `AuroraGeodeShadeInputs`.
  - Expected: heights that the scene compiler owns are read from it, not repeated; no second source of a constant.
  - Check: `host-look` (row 8: `encodingHasSixLines`, `palettesMatchTheSpec`), read at T-038.
  - Requirements: FR-R03G2305-001, FR-R03G2305-009, FR-R03G2305-010.
  - Depends on: T-R03G2305-003.
- [ ] T-R03G2305-009 [P] (agent D) The shader frame and the drawing's body.
  - Files: `AG/Experience/AuroraGeodeShaders.swift`, `AG/Experience/AuroraGeodeLitDrawing.swift` (scratch).
  - Work: one fragment text with `#define AG_PROGRAM`, constants through `GLSLLiteral`, the nine entries of
    `LitProgramTable`; the drawing on `LitPartDrawing`, `LitDrawingLifecycle`, `LitPartRenderScene` and
    `CodedPartCache`, the part list and draw order of contracts/shaders.md, `setCamera` with the level camera as nil.
  - Expected: no function reads a uniform that its program does not declare; no blend, cull, sort or lifecycle code of
    its own; `translucentClasses` is `[7]`.
  - Check: `ag-no-vc-copy` (row 17), `ag-no-own-pass` (row 18), run at T-040.
  - Requirements: FR-R03G2305-001, FR-R03G2305-004, FR-R03G2305-011.
  - Depends on: T-R03G2305-003.

**Checkpoint:** types, codes, constants and frame are drafted; the stories fill them.

## Phase 3: US1 — A lit geode with an aurora outside it (P1) — first visible slice

**Goal**: bed, slab with caustic lines, panes with film, pins and backdrop have their classes, caps and light.
**Independent test**: 19 surface cases and the backdrop agree with the twin; the class order holds in the five stills.

- [ ] T-R03G2305-010 [P] [US1] (agent A) Test of the key light (counterexample 3).
  - Files: `AG/SceneTests/AuroraGeodeLookTests.swift` (scratch).
  - Work: `keyLightsTheTopNotFromBelow`: `LitShading.base` on (0, 1, 0) with each tier's light and with the sibling key,
    whose components are written one by one (row 19 reads only the look's file).
  - Expected: 0.809 and 0.070 within 0.001; 1 test.
  - Check: `host-look` (row 8), read at T-038.
  - Requirements: FR-R03G2305-001; SC-R03G2305-002, SC-R03G2305-007; US1-3.
  - Depends on: T-R03G2305-005.
- [ ] T-R03G2305-011 [US1] (agent A) Light and values of the four tiers.
  - Files: `AG/Scene/AuroraGeodeLook.swift` (scratch).
  - Work: the shared `LitLight` with the key (0.35, 0.82, 0.45) and the values of contracts/look.md §Look values for
    tiers 0 … 3; `AuroraGeodeLookTable.standard` and `look(tier:)`.
  - Expected: only film share, caustic share, shimmer and glow differ between tiers.
  - Check: `ag-no-look-copy` (row 19), run at T-039.
  - Requirements: FR-R03G2305-001, FR-R03G2305-003, FR-R03G2305-010.
  - Depends on: T-R03G2305-010.
- [ ] T-R03G2305-012 [P] [US1] (agent C) Tests of caps, emitters and red share.
  - Files: `AG/SceneTests/AuroraGeodeReadabilityTests.swift` (scratch).
  - Work: `capsHold`: bed 0.05, bare slab 0.04, slab under a band 0.10, panes 0.15, pins 0.12, dark 0.04, signs 0.25
    over 5 palettes, normals (a zero-length one included), views and variety; the line contrast of FR-003 at a trace's
    centre; `emittersStandAboveTheSoftStart`: the five glowing classes over one beat, every other class at most 0.25;
    `noColourIsSaturatedRed`.
  - Expected: line contrast 1.24, 1.32 and 1.40 on tiers 0 and 1, 1.15, 1.19 and 1.24 on tier 2 at causticGlow 0.8, 1.0
    and 1.2 (limits 1.2 and 1.1); glow ranges of the spec's glow table within 0.5624 … 0.9324; largest red share 0.682,
    warning tint 0.611, both below 0.80; no NaN; 3 tests.
  - Check: `host-look` (row 8), read at T-038.
  - Requirements: FR-R03G2305-001 … FR-R03G2305-003, FR-R03G2305-006; SC-R03G2305-002, SC-R03G2305-006; US1-1; E1, E18.
  - Depends on: T-R03G2305-008.
- [ ] T-R03G2305-013 [US1] (agent C) The resting classes of bed, slab, panes, pins and backdrop.
  - Files: `AG/Scene/AuroraGeodeShading.swift` (scratch).
  - Work: `bed` with the normal rule at y 0.0999, `slab` with trace, facet distance and the cap 0.04 + 0.06 · t · line,
    `pane(facet:)` with the film thickness filmMin + (filmMax − filmMin) · k ÷ 7, `pin`, `dark`, `backdrop(at:)`,
    `encoded`.
  - Expected: every shared term is a call; lines only where t is above 0; an absent facet has the distance 1,000; the
    weight multiplies t before the largest is taken.
  - Check: `ag-no-lamp-copy` (row 14), run at T-039.
  - Requirements: FR-R03G2305-001 … FR-R03G2305-003, FR-R03G2305-009.
  - Depends on: T-R03G2305-012.
- [ ] T-R03G2305-014 [P] [US1] (agent D) Parity grids, uniform counts and the bed.
  - Files: `AG/ExperienceTests/AuroraGeodeLookParityTests.swift` (scratch).
  - Work: `surfacesMatchTheTwin`: 24 grids of 64 × 64 (19 cases and the backdrop in 5 palettes) on `ParityRun`, points
    off the bar borders, zero-length normals included, the worst value printed per grid; `uniformVectorsStayBelow32`:
    `PROBE uniform-vectors <program> <count>` for nine programs; `flatBedTop`: nearest and farthest top pixel of the
    five targets at 1,024 px.
  - Expected: at most 2/255 per channel; counts at most 8, 25, 9, 10, 15, 20, 10, 16 and 5 for programs 0 … 8; the bed
    within 2/255; 0 leaked objects; 3 tests.
  - Check: `sim-27-look-x` (row 22), read at T-042.
  - Requirements: FR-R03G2305-001, FR-R03G2305-009; SC-R03G2305-001, SC-R03G2305-002, SC-R03G2305-008; US1-2, US1-3;
    E18.
  - Depends on: T-R03G2305-009.
- [ ] T-R03G2305-015 [US1] (agent D) Lamp, slab, pane and backdrop programs.
  - Files: `AG/Experience/AuroraGeodeShaders.swift`, `AG/Experience/AuroraGeodeLitDrawing.swift` (scratch).
  - Work: programs 0, 1, 2 and 8 of contracts/shaders.md: `ag_bed`, `ag_trace`, `ag_slab`, `ag_pane`, `ag_dark`,
    `ag_backdrop`; the slab's packed facets, lights, exits and weights; `RadialBackdropFrame` centred on the camera's
    target.
  - Expected: loops of 8 facets and 12 paths with constant bounds; the first largest trace wins; `highp` in both stages.
  - Check: `ag-no-vc-copy` (row 17), run at T-040.
  - Requirements: FR-R03G2305-001 … FR-R03G2305-003, FR-R03G2305-011.
  - Depends on: T-R03G2305-014.
- [ ] T-R03G2305-016 [US1] (agent D) Class order, glow band and dark backdrop of the stills.
  - Files: `AG/ExperienceTests/AuroraGeodeLitStillTests.swift` (scratch).
  - Work: `classOrderAndGlowBand`: the five targets at 1,024 × 1,024 px, shimmer and rhythm 0; before the glow the order
    light, bead, ring, matched badge > rod, sign > slab under a ray (t above 0.25) > bare slab over depth-tested masks
    of at least 4 px outside every curtain; then the glow band at tiers 0 and 3 and the far backdrop. `PROBE lit-order`
    and `PROBE glow-band` lines.
  - Expected: the order in 5 of 5 scenes, a class skipped in all five fails; no pure black opaque part; band at least
    0.02 at tier 0 (0.0333, 0.0303, 0.0280, 0.0281 and 0.0263 predicted) and below 0.005 at tier 3; backdrop farther
    than 16 px below 5 %; 1 test.
  - Check: `stills-27-x` (row 25), read at T-045.
  - Requirements: FR-R03G2305-003, FR-R03G2305-006, FR-R03G2305-010; SC-R03G2305-002, SC-R03G2305-007; US1-1.
  - Depends on: T-R03G2305-015.

**Checkpoint:** the crystal and its floor are drafted with their twin; nothing is installed yet.

## Phase 4: US2 — Every sign is readable through the aurora (P1)

**Goal**: curtains let the signs behind them through; marks, frame and plate hide no sign.
**Independent test**: 1,632 badges of the 200 scenes reach their contrast with every opaque piece as an occluder.

- [ ] T-R03G2305-017 [P] [US2] (agent B) Test of the curtain order.
  - Files: `AG/SceneTests/AuroraGeodeStepTests.swift` (scratch).
  - Work: `curtainOrderIsFarToNear`: the 100 crystals with every lane occupied, 12 yaws and the pitches 0.35, 0.70, 1.00
    and 1.20, and `r03-g23-wide`; every overlap of two curtains by an exact ray test; `PROBE curtain-order <pairs>
    <mismatches>`. The reordered mesh keeps every triangle and its codes.
  - Expected: 35,367 overlaps over the 100 crystals, 0 wrong; at most 24 lanes; 1 test.
  - Check: `host-look` (row 8), read at T-038.
  - Requirements: FR-R03G2305-004; SC-R03G2305-004; US2-2; E2, E11, E16.
  - Depends on: T-R03G2305-007.
- [ ] T-R03G2305-018 [US2] (agent B) The order, the ordered curtain mesh and the level camera.
  - Files: `AG/Scene/AuroraGeodePartCodes.swift` (scratch).
  - Work: `order(_:level:eye:)` through `SphereFraming.farToNear`; the curtain mesh in that order through
    `VertexCode.triangles(of:codes:scale:)` and `Mesh.subMesh(triangles:)` as `ordered(_:lanes:)`;
    `AuroraGeodeStep.levelCamera(_:aspect:)` = `SphereFraming.authoredCamera` of centre (0, top ÷ 2, 0) and radius
    hypot(bed radius, top ÷ 2), top = max(1.225, 0.99 + 0.10 · (lights − 1)), yaw 0, pitch 1.0.
  - Expected: no `.sorted` and no `.sort(`; the camera reads the level and the aspect only.
  - Check: `ag-no-own-sort` (row 16), run at T-040.
  - Requirements: FR-R03G2305-004, FR-R03G2305-005, FR-R03G2305-007.
  - Depends on: T-R03G2305-017.
- [ ] T-R03G2305-019 [P] [US2] (agent C) The readability tests (counterexample 1).
  - Files: `AG/SceneTests/AuroraGeodeReadabilityTests.swift` (scratch).
  - Work: one sweep per process in a `static let`: 9 points per badge at its top (centre and eight at 0.072), every
    opaque piece as an exact occluder (a hidden point is 1 : 1), curtains composited far to near. The tests:
    `matchedBadgesReachThree`, `darkBadgesReachTwoPointFour` (tiers 0 … 3 at causticGlow 0.8 and 1.2, 12 phases of a
    beat at tier 0), `marksHideNoBadge`, `verdictHidesNoBadge` (frame and plate), `phoneViewHolds` (390 × 844),
    `levelCameraHolds` (with the 12 phases).
  - Expected: 1,289 of 1,289 at least 3.0 : 1 (least 3.24) and 343 of 343 at least 2.4 : 1 (least 2.43); a dark badge
    with nothing before it exactly 3; 0 badges covered on more than 4 points; over a beat at least 3.17 and 2.43; phone
    3.75 and 2.41; ag-001's target counts its marks; 6 tests. The dark margin on a phone is 0.01, so a miss there goes
    to the lead before any value moves.
  - Check: `host-look` (row 8), read at T-038.
  - Requirements: FR-R03G2305-004, FR-R03G2305-005; SC-R03G2305-003, SC-R03G2305-007; US2-1, US2-4; E2.
  - Depends on: T-R03G2305-013.
- [ ] T-R03G2305-020 [US2] (agent C) Curtains, badges and the resting motion of marks, frame and plate.
  - Files: `AG/Scene/AuroraGeodeShading.swift` (scratch).
  - Work: `aurora`, `stray`, `curtain(…) -> (colour, opacity)`, `over(front:opacity:back:)`, `badge(band:weight:)`,
    `sign(band:)`; in `moved`: marks + 0.40, frame − 0.10, plate + 0.19 and 1.6 times as wide in x and z only.
  - Expected: opacity 0.10 + 0.80 (1 − v)^2.5 times the shimmer gain; a gap of a stray curtain has opacity 0; curtain
    and badge do not move; the plate's top 1.415 lies below the mark's lower face 1.435.
  - Check: `host-look` (row 8), read at T-038.
  - Requirements: FR-R03G2305-004, FR-R03G2305-005, FR-R03G2305-009.
  - Depends on: T-R03G2305-019.
- [ ] T-R03G2305-021 [P] [US2] (agent D) The composite and the five check scenes on the simulator.
  - Files: `AG/ExperienceTests/AuroraGeodeLookParityTests.swift`, `AG/ExperienceTests/AuroraGeodeLitStillTests.swift`
    (scratch).
  - Work: `compositesMatchTheTwin`: one and two curtains over 8 grey steps 0 … 0.5 through the real translucent class;
    `AuroraGeodeLitReadableTests.signsAreReadable`: the targets of ag-021, ag-061 and ag-081 and the starts of ag-001
    and ag-082 with the authored camera at 1,024 px, before the glow, shimmer and rhythm 0, with and without the target
    part; nine projected points per badge; `PROBE badge-contrast …`.
  - Expected: composites within 2/255; 9, 14 and 13 matched, 3 dark and 9 matched badges at least 3 : 1 and 2.4 : 1; no
    badge in the lane of a stray curtain of ag-082; 2 tests.
  - Check: `sim-27-look-x` (row 22), read at T-042; `sim-27-readable-x` (row 23), read at T-043.
  - Requirements: FR-R03G2305-004, FR-R03G2305-005, FR-R03G2305-009; SC-R03G2305-001, SC-R03G2305-003; US2-1 … US2-3.
  - Depends on: T-R03G2305-016.
- [ ] T-R03G2305-022 [US2] (agent D) Sign and curtain programs and the translucent pass.
  - Files: `AG/Experience/AuroraGeodeShaders.swift`, `AG/Experience/AuroraGeodeLitDrawing.swift` (scratch).
  - Work: programs 5 and 7: `ag_digit`, `ag_weight`, `ag_alpha`, `ag_curtain`, `ag_moveLane`; marks and curtains as two
    parts of the coded union; the order computed when the part list is handed over.
  - Expected: rgb · α and α after fit and encode; no `discard`; a rebuild only when the set or the permutation changed;
    the named mark dark only while its plate is drawn.
  - Check: `ag-no-own-pass` (row 18), `ag-no-own-sort` (row 16), run at T-040.
  - Requirements: FR-R03G2305-004 … FR-R03G2305-006, FR-R03G2305-008.
  - Depends on: T-R03G2305-021.

**Checkpoint:** a match and a stray are told apart on every side of the crystal.

## Phase 5: US3 — Lights, rays, corners and the judgement at a glance, without colour (P1)

**Goal**: ball or block, dots, three rays with signs, corner beads, ring, frame and plate follow the records.
**Independent test**: every state of the 200 scenes equals `AuroraGeodeCrystal.readout` and `physicalJudge`.

- [ ] T-R03G2305-023 [P] [US3] (agent B) The state tests.
  - Files: `AG/SceneTests/AuroraGeodeStepTests.swift` (scratch).
  - Work: `statesEqualTheRules`: curtains, matched, stray and dark of the 200 scenes and of the ten `r03-g23-*` starts
    against the readout and the target masks; the three certified-impossible levels follow the physical verdict;
    `beadsAndDotsFollowRecords`: a bead exactly where a band has two facets, i + 1 dots, locked and free alike, the
    beads and traces of a changed light; `verdictFollowsTheRecord`: ring, frame, plate, `showsVerdict` false, the share
    in a step, an equal verdict (111 of 311 edits), a dark mark only with its plate.
  - Expected: targets 816 matched, 0 dark, 0 stray; starts 473, 343 and 224; 3 tests.
  - Check: `host-look` (row 8), read at T-038.
  - Requirements: FR-R03G2305-006 … FR-R03G2305-008; SC-R03G2305-004; US3-1 … US3-3; E1, E3, E4, E12 … E14.
  - Depends on: T-R03G2305-018.
- [ ] T-R03G2305-024 [US3] (agent B) States at rest and the verdict.
  - Files: `AG/Scene/AuroraGeodePartCodes.swift` (scratch).
  - Work: `AuroraGeodeStateUniforms` ("from records, level and step only"): lanes with three base-8 digits, poses at
    rest ("its place, 1, 0, 1, true"), paths, the slab's facet distances and the rods' full lengths (P1);
    `AuroraGeodeVerdictState` ("share 1 at rest and for an equal verdict in both snapshots; kind none at share 0").
  - Expected: facts come from integer masks and records, no float decides one; padding through `UniformArrayPadding`.
  - Check: `host-look` (row 8), read at T-038.
  - Requirements: FR-R03G2305-006, FR-R03G2305-008.
  - Depends on: T-R03G2305-023.
- [ ] T-R03G2305-025 [P] [US3] (agent C) Lights, dots, rods, beads and the verdict classes.
  - Files: `AG/Scene/AuroraGeodeShading.swift` (scratch).
  - Work: `source`, `rod(band:share:)`, `bead(band:)`, `ring(share:)`, `frame`, `plate`; the dots of contracts/look.md
    §Dots in `moved` (height 0.84, offset 0.09, scale 1.25). Their tests are `capsHold` and
    `emittersStandAboveTheSoftStart` (T-012).
  - Expected: a rod keeps the luminance 0.25 from the light's colour to its band's; ring 0.05 + (0.66 · breath − 0.05) ·
    share; frame and plate at 0.25 without glow.
  - Check: `host-look` (row 8), read at T-038.
  - Requirements: FR-R03G2305-006, FR-R03G2305-009.
  - Depends on: T-R03G2305-020.
- [ ] T-R03G2305-026 [P] [US3] (agent D) Test of the dots.
  - Files: `AG/ExperienceTests/AuroraGeodeLitStillTests.swift` (scratch).
  - Work: `dotsAreCounted`: ag-081's target at 1,024 px; connected dark regions inside each light's silhouette.
  - Expected: 1, 2 and 3 regions of at least 9 px (37 … 42 predicted); 1 test. If the three merge, research D6 names the
    fallback, which needs a ruling.
  - Check: `stills-27-x` (row 25), read at T-045.
  - Requirements: FR-R03G2305-006; SC-R03G2305-008; US3-2.
  - Depends on: T-R03G2305-022.
- [ ] T-R03G2305-027 [US3] (agent D) Source, fan and verdict programs and the state writers.
  - Files: `AG/Experience/AuroraGeodeShaders.swift`, `AG/Experience/AuroraGeodeLitDrawing.swift` (scratch).
  - Work: programs 3, 4 and 6: `ag_moveSource`, `ag_moveFan` at rest, the verdict's kinds; `setShowsVerdict`; a part
    that could not be coded writes its state "none" in its own draw; `codeReason` lists every failing part.
  - Expected: 10, 15 and 10 uniform vectors; the plate is the only use of the warning tint; no verdict part is drawn at
    share 0 or with `showsVerdict` false.
  - Check: `sim-27-look-x` (row 22), read at T-042.
  - Requirements: FR-R03G2305-006, FR-R03G2305-008, FR-R03G2305-011.
  - Depends on: T-R03G2305-026.

**Checkpoint:** every state is readable in one still without colour.

## Phase 6: US4 — A reversible step and a safe, breathing light (P1)

**Goal**: rays draw in, the light moves, rays grow; undo shows the same frames; nothing flashes.
**Independent test**: 311 edits are bit-equal both ways; ag-021's second edit is byte-equal; at most 3 flashes.

- [ ] T-R03G2305-028 [P] [US4] (agent B) The step tests (counterexample 2).
  - Files: `AG/SceneTests/AuroraGeodeStepTests.swift` (scratch).
  - Work: `keptCurtainsStand` (weight 1 in every frame; one level camera for every setting of a level);
    `endingAndNewWeights`; `mirroredUniformsAreBitEqual` (311 edits, N 20 … 27, `PROBE reversible <pairs>
    <mismatches>`, and one restart with several moved lights); `stubStaysInside`; `lastFrameIsTheNewerSnapshot`;
    `turnsTakeTheShorterWay` (a half turn goes counter-clockwise); `cutsWhenSnapshotsDiffer` (level, tier, detail row,
    N = 0, a given length of 1 … 19, both directions).
  - Expected: 2,274 kept, 350 ending at 0 from p = 0.25 on, 469 new at 0 up to p = 0.75; 0 mismatches; 53 turns by one
    or two eighths and 19 half turns; 21 edits without a changed curtain; least interior distance 0.7071 against 0.45;
    vertices within 1e-12 at p = 1; 7 tests, 13 in the suite.
  - Check: `host-look` (row 8), read at T-038.
  - Requirements: FR-R03G2305-007, FR-R03G2305-008; SC-R03G2305-005, SC-R03G2305-007; US4-1, US4-2; E3 … E8, E10.
  - Depends on: T-R03G2305-024.
- [ ] T-R03G2305-029 [US4] (agent B) The step, its shares and the poses.
  - Files: `AG/Scene/AuroraGeodePartCodes.swift` (scratch).
  - Work: `AuroraGeodeStep` ("older 0, newer 1; r, m, g derived") over `TickBlend`, `init?(frame:length:undo:)`, the
    three calls of `TickBlend.windowShare(_:from:to:)`, `AuroraGeodeLightPose`, weights of curtains, beads and traces,
    the verdict's share.
  - Expected: r = 1 − windowShare(p, 0, 0.25), m = windowShare(p, 0.25, 0.75), g = windowShare(p, 0.75, 1); no local
    form of the clamp; no easing, direction or clock here; one fan per light, the older for p < 0.5.
  - Check: `ag-no-blend-copy` (row 15), run at T-039.
  - Requirements: FR-R03G2305-007, FR-R03G2305-008, FR-R03G2305-012.
  - Depends on: T-R03G2305-028.
- [ ] T-R03G2305-030 [P] [US4] (agent C) Moving vertices, breath, shimmer and drift.
  - Files: `AG/Scene/AuroraGeodeShading.swift` (scratch).
  - Work: `moved` for a drawn source, the shortened and turned rods, marks and beads scaled by their weight, frame and
    plate by the verdict's share; breath, shimmer and drift through `TravellingWave.gain`. Their tests are those of
    T-028 and the beat phases of T-019.
  - Expected: at full length the branch is skipped and the position is unchanged; a rod's colour share is the
    unshortened one; the shimmer lowers the opacity by at most 15 % and changes no colour.
  - Check: `host-look` (row 8), read at T-038.
  - Requirements: FR-R03G2305-004, FR-R03G2305-007, FR-R03G2305-009, FR-R03G2305-010.
  - Depends on: T-R03G2305-025.
- [ ] T-R03G2305-031 [P] [US4] (agent D) Motion, byte equality, flashes, red share and the reduce switches.
  - Files: `AG/ExperienceTests/AuroraGeodeLookParityTests.swift`, `AG/ExperienceTests/AuroraGeodeLitStillTests.swift`,
    `AG/ExperienceTests/AuroraGeodeLitSafetyTests.swift` (scratch).
  - Work:
    - `movedVerticesProjectAlike`: source, fan, marks and verdict of ag-021's second edit at frames 0, 4, 11, 18 and 22,
      1,024 px;
    - `stepIsByteEqualBothWays`: the same edit at N = 22, frames 4, 11 and 18, level camera; draw calls at most 17;
    - `beatDoesNotFlash`: ag-021's target, 224 frames at 128 px; `alternationStaysSafe`: 180 frames built from the 21
      drawn at N = 20; `redShareStaysLow`: both sequences; `PROBE flash` and `PROBE red-share` lines;
    - `reduceMotionCutsAndHolds`: two frame indices byte-equal, an edit cuts, a request during a step first jumps to the
      snapshot the step was going to; `reduceFlashingHalvesTheGlow`.
  - Expected: at most 0.5 px; pairs byte-equal; at most 3 flashes in any 60-frame window (2 predicted), the largest
    change of the alternation at least 0.1 (0.138 predicted), so that the counter has something to count; red share
    below 0.80 where luminance is at least 0.01; 0.3 … 0.7 of the band's gain and the limiter on; 7 tests.
  - Check: `sim-27-look-x` (row 22) at T-042; `sim-27-safety-x` (row 24) at T-044; `stills-27-x` (row 25) at T-045.
  - Requirements: FR-R03G2305-007, FR-R03G2305-009, FR-R03G2305-010; SC-R03G2305-001, SC-R03G2305-005,
    SC-R03G2305-006, SC-R03G2305-008; US4-1 … US4-4; E8 … E10.
  - Depends on: T-R03G2305-027.
- [ ] T-R03G2305-032 [US4] (agent D) Steps, beat and glow of the drawing.
  - Files: `AG/Experience/AuroraGeodeShaders.swift`, `AG/Experience/AuroraGeodeLitDrawing.swift` (scratch).
  - Work: the moving branches of the three vertex stages with the extra varying of the rods; `update`, `setStep`,
    `setBeat`, `setReduceMotion`, `setReduceFlashing`, `effectScene(…)` through `EffectScene.glowWrapped`, `glow(of:)`.
  - Expected: a frame of a step writes uniforms only and builds no renderer; frames 0 and N draw the resting snapshot;
    `undo` runs the frames backward, a cut goes to `to`, or to `from` with `undo`; the beat is 0 under Reduce Motion; a
    non-finite beat, share or eye is replaced by its neutral value.
  - Check: `sim-27-safety-x` (row 24), read at T-044.
  - Requirements: FR-R03G2305-007, FR-R03G2305-010, FR-R03G2305-011.
  - Depends on: T-R03G2305-031.

**Checkpoint:** the four P1 stories are drafted.

## Phase 7: US5 — Adaptive quality, same picture everywhere, real hero stills (P2)

**Goal**: four tiers, one pinned digest, a safe fallback and five real stills.
**Independent test**: the digest is equal on the host and iOS 27.2; five PNGs with their sums; the play is unchanged.

- [ ] T-R03G2305-033 [P] [US5] (agent A) Table, encoding and refusal tests, and the pin suite.
  - Files: `AG/SceneTests/AuroraGeodeLookTests.swift` (scratch).
  - Work: `tableHasFourTiers` (count equals `AuroraGeodeSceneDetail.table.count`; governor levels 0 … 3 give the tiers;
    tier 3 has no film, caustic lines, shimmer and glow, P4); `encodingHasSixLines`; `digestIsStable` (prints `PROBE
    ag-look-digest <hex>`); `rangesRefuseInOrder`, `jointRulesRefuse`, `paletteRedShareRefused`,
    `glowSoftStartRefused`: at least 12 invalid looks in the refusal order, each naming its field, one with an early
    value out of range and a late NaN, where the NaN is named; `AuroraGeodeLookPinTests.lookDigestIsPinned` with the
    literal "RECORD", compared in `#if DEBUG`.
  - Expected: 2, 33, 162, 162, 162 and 158 fields, every line ended by LF; `r3-g23.look` for every refusal; the four
    standard tiers accepted; 7 tests and 1, so 12 and 1 in the file.
  - Check: `host-look` (row 8), `host-look-a2` (row 9), read at T-038; `host-look-pin` (row 10) at T-039.
  - Requirements: FR-R03G2305-002, FR-R03G2305-010, FR-R03G2305-011; SC-R03G2305-007; US5-1, US5-2; E15.
  - Depends on: T-R03G2305-011.
- [ ] T-R03G2305-034 [US5] (agent A) Refusals, encoding, digest and governor.
  - Files: `AG/Scene/AuroraGeodeLook.swift` (scratch).
  - Work: the checks of `init` in contracts/look.md §Refusal order through `FieldRangeCheck` (the gap 1 … 21 of
    `transitionFrames`, the last number, right after the plain ranges); `lines()` with `LookEncoding`, `digest`,
    `glowGraph(reduceFlashing:)`, `governor(level:budget:)`.
  - Expected: the predicted digest; stops before backdrops, tier 3 writes `none`.
  - Check: `host-look` (row 8), read at T-038.
  - Requirements: FR-R03G2305-010, FR-R03G2305-011.
  - Depends on: T-R03G2305-033.
- [ ] T-R03G2305-035 [P] [US5] (agent C) The probe.
  - Files: `AG/SceneTests/AuroraGeodeLookProbeTests.swift` (scratch).
  - Work: one test, `probe`, that prints and asserts nothing: the lines of quickstart §Expected probe lines that a host
    can give.
  - Expected: `contrast-least matched <tier> 3.24 1289`, `contrast-least dark <tier> 2.43 343`, `codes … 0`,
    `curtain-order 35367 0`, `reversible … 0`, `red-share classes 0.68`; 1 test.
  - Check: `probe` (row 7), run at T-038.
  - Requirements: FR-R03G2305-005, FR-R03G2305-008; SC-R03G2305-003 … SC-R03G2305-005.
  - Depends on: T-R03G2305-030.
- [ ] T-R03G2305-036 [P] [US5] (agent D) Stills, tiers, fallback and lifecycle tests.
  - Files: `AG/ExperienceTests/AuroraGeodeLitStillTests.swift`, `AG/ExperienceTests/AuroraGeodeLitSafetyTests.swift`
    (scratch).
  - Work:
    - `writesFiveStills`: five PNGs of 256 × 256, tier 0, at rest, beat 0, authored camera, each setting reached through
      the end-to-end scenario; `PROBE lit-still <id> <runtime> sha256=<hex>`; written only when the switch names a
      folder, then also `ag-001-start.png` and `ag-082-start.png`;
    - `tiersKeepTheFacts`: one frame per tier, the citrine target, at most 17 draw calls, a tier change during a step,
      the glow quota (P4);
    - `failureDrawsTheFlatScene`: a forced setup failure and a forced build failure set `fallbackReason`; a refused
      setting sets `sceneReason` and keeps the pixels; refused codes set `codeReason`, and curtains without codes stand
      opaque at 0.22 without bars;
    - `nothingLeaksAndPlayIsUntouched`: release, memory warning, new context and resize redraw the same frame; the play
      fingerprint before and after.
  - Expected: 4 tests; 4, 1 and 8 tests in the still, readable and safety suites; 0 leaked objects; curtains, opacity,
    bars, marks, dots, traces, steps and backdrop on every tier.
  - Check: `sim-27-safety-x` (row 24) at T-044; `stills-27-x` (row 25) at T-045.
  - Requirements: FR-R03G2305-010, FR-R03G2305-011; SC-R03G2305-007, SC-R03G2305-008; US5-1 … US5-3; E17, E19 … E21.
  - Depends on: T-R03G2305-032.
- [ ] T-R03G2305-037 [US5] (agent D) Look changes, fallback, release and seams.
  - Files: `AG/Experience/AuroraGeodeLitDrawing.swift`, `AG/Experience/AuroraGeodeShaders.swift` (scratch).
  - Work: `setLook` (both snapshots at the new detail row, the frame kept), `releaseGPU`, the flat
    `AuroraGeodeGeometryDrawing` of the snapshot a step was going to, `codeReason`, `sceneReason`, the seams of T-002.
    Opacity is a property of the program class in `LitPartDrawing`, so the opaque fallback of the curtains takes class 7
    out of `translucentClasses` for that frame and writes opacity 1.
  - Expected: nothing writes to a play; no seam in Release; the flat file is not edited.
  - Check: `sim-27-safety-x` (row 24), read at T-044.
  - Requirements: FR-R03G2305-010, FR-R03G2305-011.
  - Depends on: T-R03G2305-036.

**Checkpoint:** every draft is handed over; none was installed.

## Phase 8: Install, measure and pin (lead)

- [ ] T-R03G2305-038 (lead) Manifest step 1 and the files of A, B and C; run the look suites twice on one tree.
  - Files: `Packages/ExperiencesRound03/Package.swift`; `AG/Scene/AuroraGeodeLook.swift`,
    `AG/Scene/AuroraGeodePartCodes.swift`, `AG/Scene/AuroraGeodeShading.swift`;
    `AG/SceneTests/AuroraGeodeLookTests.swift`, `AuroraGeodeStepTests.swift`, `AuroraGeodeReadabilityTests.swift`,
    `AuroraGeodeLookProbeTests.swift` beside it.
  - Work: read row 5 first; without its two lines nothing is installed. `AuroraGeodeScene` gains
    `VisualCoreShaderSource`, `VisualCoreEffectsGraph`, `VisualCoreParameters` and `VisualCoreDiagnostics`;
    `AuroraGeodeSceneTests` the same four and `VisualCoreTestSupport`. Install the three agents' files together (P2).
    Retest every line of the agents' reports. A test that contradicts the code is decided by contract and model, and the
    tick says why.
  - Expected: row 5 prints two lines, the source and the API baseline. `git diff` of the manifest shows these two
    targets only. Row 7: 1 test. Rows 8 and 9: 34 tests (12, 13 and 9), the same digest, the predicted one. New host
    tests at most 30 s.
  - Check: `window-caller` (row 5), `host-build` (row 6), `probe` (row 7), `host-look` (row 8), `host-look-a2` (row 9).
  - Requirements: FR-R03G2305-001 … FR-R03G2305-010; SC-R03G2305-002 … SC-R03G2305-007.
  - Depends on: T-R03G2305-029, T-R03G2305-034, T-R03G2305-035, **`TickBlend.windowShare` in HEAD** (T-R03G2005-010).
- [ ] T-R03G2305-039 (lead) Pin the digest, prove that the scene did not move, commit the scene.
  - Files: `AG/SceneTests/AuroraGeodeLookTests.swift` (the literal) and the files of T-038.
  - Work: write the agreed hex, run the rows, commit. No iOS file is in this commit, so it may be pushed after the scan.
  - Expected: 1 test, then 74 (38 of R03-G23-04 and 36); lines 62 … 66 hold the five scene digests of `<base>`; the
    sources of R03-G23-04 are unchanged; rows 14, 15 and 19 list their file; no "RECORD" is left.
  - Check: `host-look-pin` (row 10), `host-scene` (row 11), `ag-scene-pins` (row 12), `scene-sources-unchanged` (row
    13), `ag-no-lamp-copy` (row 14), `ag-no-blend-copy` (row 15), `ag-no-look-copy` (row 19).
  - Requirements: FR-R03G2305-001, FR-R03G2305-007, FR-R03G2305-010 … FR-R03G2305-012; SC-R03G2305-007.
  - Depends on: T-R03G2305-038.
- [ ] T-R03G2305-040 (lead) Manifest step 2 and the files of D; commit, not pushed.
  - Files: `Packages/ExperiencesRound03/Package.swift`; `AG/Experience/AuroraGeodeShaders.swift`,
    `AG/Experience/AuroraGeodeLitDrawing.swift`; `AG/ExperienceTests/AuroraGeodeLookParityTests.swift`,
    `AuroraGeodeLitStillTests.swift`, `AuroraGeodeLitSafetyTests.swift` beside it.
  - Work: `AuroraGeodeExperience` and its tests gain the four products of T-038 and `VisualCoreEffects` with
    `condition: .when(platforms: [.iOS])`. Read every reference of D against the installed scene API. Row 20 runs after
    the commit, because it reads commit messages.
  - Expected: row 16 lists both files, rows 17 and 18 theirs; row 20 prints nothing, and a foreign commit that only
    names this gate is quoted, not counted (P8). `git grep -n ForTesting -- Packages/ExperiencesRound03/AuroraGeode` is
    read: every seam of the new files stands inside its `#if`, because only CI builds these files in Release.
  - Check: `ag-no-own-sort` (row 16), `ag-no-vc-copy` (row 17), `ag-no-own-pass` (row 18), `shared-untouched` (row 20).
  - Requirements: FR-R03G2305-001, FR-R03G2305-004, FR-R03G2305-009, FR-R03G2305-011, FR-R03G2305-012;
    SC-R03G2305-008.
  - Depends on: T-R03G2305-037, T-R03G2305-039.

### The iOS 27.2 pass

- [ ] T-R03G2305-041 (lead) Export exactly that commit, compile the iOS files for the first time, then push.
  - Files: none in the repository.
  - Work: refresh `<export>`, put the ANGLE frameworks folder into it as R03-G19-05 does, write `.export-head`. No write
    switch is set. After exit 0 read the pre-push scan and push.
  - Expected: `TEST BUILD SUCCEEDED`. A build stopped at the limit goes on as `sim-build-27-x-r2`; a compile error is
    fixed, committed, exported again and built as the next `-rN`. Nothing is pushed before an exit 0.
  - Check: `sim-build-27-x` (row 21).
  - Requirements: FR-R03G2305-001, FR-R03G2305-009.
  - Depends on: T-R03G2305-040.
- [ ] T-R03G2305-042 (lead) Look and parity on iOS 27.2.
  - Files: none.
  - Work: `pgrep` prints no build or test; no write switch in the shell; read `.export-head` first.
  - Expected: 13 tests in the scene bundle and 5 in the experience bundle; 24 grids and the composites within 2/255,
    moved vertices within 0.5 px, the pinned digest, no program above the contract's count.
  - Check: `sim-27-look-x` (row 22).
  - Requirements: FR-R03G2305-009, FR-R03G2305-010; SC-R03G2305-001, SC-R03G2305-002, SC-R03G2305-007,
    SC-R03G2305-008.
  - Depends on: T-R03G2305-041.
- [ ] T-R03G2305-043 (lead) The five check scenes on iOS 27.2.
  - Files: none.
  - Work: as T-042. Compare the least values with the model's 3.86, 3.78, 4.02, 2.78 and 3.66.
  - Expected: 1 test; 45 matched badges at least 3 : 1 and 3 dark ones at least 2.4 : 1.
  - Check: `sim-27-readable-x` (row 23).
  - Requirements: FR-R03G2305-005; SC-R03G2305-003.
  - Depends on: T-R03G2305-042.
- [ ] T-R03G2305-044 (lead) Safety, with the flat still suite.
  - Files: none.
  - Work: as T-042; the shell holds **no** write switch.
  - Expected: 11 tests, 8 and the 3 flat ones; flashes, largest change and red share as T-031; the fallback; 0 leaks;
    the fingerprint unchanged; the five flat digests equal `docs/apps/aurora-geode/stills/ios27/SHA256SUMS`, line by
    line.
  - Check: `sim-27-safety-x` (row 24).
  - Requirements: FR-R03G2305-007, FR-R03G2305-010, FR-R03G2305-011; SC-R03G2305-006, SC-R03G2305-007.
  - Depends on: T-R03G2305-043.
- [ ] T-R03G2305-045 (lead) Draw the five lit stills and copy exactly these five.
  - Files: `docs/apps/aurora-geode/stills-lit/ios27/` (`ag-001.png`, `ag-021.png`, `ag-041.png`, `ag-061.png`,
    `ag-081.png`, `SHA256SUMS`).
  - Work: empty the export's `stills-lit/ios27` folder; set `TEST_RUNNER_VC_WRITE_STILLS` to it in the shell of row 25
    only. Copy the five PNGs **by name** and write `SHA256SUMS` over them with `shasum -a 256`. The two starts stay in
    the export.
  - Expected: 4 tests; class order, band, dots and byte-equal pairs pass. A band below 0.02 is a failed attempt on
    record and goes to the lead. Then 5 stills with a largest difference of 0/255, `SHA256SUMS: ok (5 stills)`, and the
    flat stills unchanged.
  - Check: `stills-27-x` (row 25), `stills-copied-27` (row 26), `stills-sums-27` (row 27), `g2304-stills-unchanged`
    (row 28).
  - Requirements: FR-R03G2305-010, FR-R03G2305-011; SC-R03G2305-002, SC-R03G2305-005, SC-R03G2305-007,
    SC-R03G2305-008.
  - Depends on: T-R03G2305-044.
- [ ] T-R03G2305-046 (lead) Look at the seven pictures at full size and commit the five stills.
  - Files: `research.md` of the spec directory; `docs/apps/aurora-geode/stills-lit/ios27/`.
  - Work: one sentence per picture against the table of quickstart step 6, the two starts included. If ag-081 reads as
    noise, `causticShare` falls first, then `rodLevel`, each through the model and the RECORD rule.
  - Expected: seven sentences; an unclear picture is recorded as such; no picture is called device evidence.
  - Check: none of its own; the pictures are those of rows 25 … 27.
  - Requirements: FR-R03G2305-002, FR-R03G2305-005, FR-R03G2305-006, FR-R03G2305-011; SC-R03G2305-008; US5-3.
  - Depends on: T-R03G2305-045.

**Checkpoint:** the look is drawn, measured and stored on iOS 27.2.

## Phase 9: Polish and close (lead)

- [ ] T-R03G2305-047 (lead) Public declarations, slow expressions and the Release build.
  - Files: `contracts/look.md` and `contracts/shaders.md` of the spec directory (the count).
  - Work: before row 30 remove `AuroraGeode*.build` and `ExperiencesRound03_AuroraGeode*.build` under
    `.build-typecheck/out/Intermediates.noindex/ExperiencesRound03.build/Debug` (P6), set a stamp, count the newer
    object files.
  - Expected: 0 undocumented, the count against the 272 of T-001 written into the contract; no slow-expression warning
    names a file of this gate; the scene target builds in Release. No row compiles the iOS files in Release; the tick
    says so.
  - Check: `documented-decls` (row 29), `type-check-scan` (row 30), `release-build` (row 31).
  - Requirements: FR-R03G2305-011, FR-R03G2305-012; SC-R03G2305-008.
  - Depends on: T-R03G2305-046.
- [ ] T-R03G2305-048 (lead) The mirror of CI group h, alone, after the last source change.
  - Files: none.
  - Expected: 250 tests, 176 core and 74 scene; about 160 s, at most 432 s. The last mirror took 131.8 s.
  - Check: `ci-mirror-h` (row 32).
  - Requirements: SC-R03G2305-008.
  - Depends on: T-R03G2305-047.
- [ ] T-R03G2305-049 (lead) README and testing document.
  - Files: `README.md`, `docs/automatedtesting.md`.
  - Work: suites, counts and times as the logs print them; the R03-G23 row and the date. `README.md` is staged as a blob
    of HEAD's text plus this gate's hunk (`git show HEAD:README.md`, `git hash-object -w`, `git update-index
    --cacheinfo`), then a plain `git commit`; at tasks time the working tree holds another gate's hunk.
  - Expected: only facts with a run-check; `git diff --cached` shows this gate's hunks only.
  - Check: `docs` (row 33).
  - Requirements: SC-R03G2305-008.
  - Depends on: T-R03G2305-048.
- [ ] T-R03G2305-050 (lead) The script tests, then the steering check.
  - Files: none.
  - Work: rows 34 … 36 alone and one after the other, with `--timeout 900` and no build, run-check, tick or ledger write
    of any gate beside them. When `git diff --stat <cited commit> -- scripts Tools` is empty, the three exit-0 records
    of the last sibling gate are cited by gate, name and date instead and nothing runs (P9).
  - Expected: three own or cited records with exit 0 and their test counts; the steering check passes and is always run
    here.
  - Check: `script-tests-a` (row 34), `script-tests-b` (row 35), `script-tests-c` (row 36), `autocreator` (row 37).
  - Requirements: SC-R03G2305-008.
  - Depends on: T-R03G2305-049.
- [ ] T-R03G2305-051 (lead) Read CI; do not wait for it.
  - Files: none.
  - Expected: the state as printed. While the pushed commit has no finished run the tick says "CI read deferred" and
    claims no green run. A failure is fixed before the next gate.
  - Check: `ci-read` (row 38).
  - Requirements: SC-R03G2305-008.
  - Depends on: T-R03G2305-050.
- [ ] T-R03G2305-052 (lead) Reconcile the documents with the code and write the hand-over into this file.
  - Files: the spec directory (spec, plan, research, data model, contracts, quickstart, tasks).
  - Work: "proposed" goes where a thing exists; deviations become dated amendments. The hand-over names gate and test:
    - R03-G23-06: at least 20 frames between two step starts, at least 10 between two cuts, at most 60 frame indices a
      second, the level camera as the centre of the orbit;
    - R03-G23-07: when `showsVerdict` is true;
    - R03-G23-09: shader source pins and the visual replay golden;
    - R03-G23-10: `qualityTiers` equal to the look table's four, with its test;
    - X-R03-G23: every iOS 26.5 run (parity, digest, the `ios26` stills, comparison within 2/255);
    - the second look that asks: the red-flash count.
  - Expected: each line names its gate; `docs-r2` exits 0.
  - Check: `docs-r2` (row 33 again).
  - Requirements: FR-R03G2305-007, FR-R03G2305-009, FR-R03G2305-010, FR-R03G2305-012; SC-R03G2305-006 …
    SC-R03G2305-008.
  - Depends on: T-R03G2305-051.
- [ ] T-R03G2305-053 (lead) Converge until nothing is appended.
  - Files: `tasks.md` of the spec directory and what the appended tasks name.
  - Work: `/speckit-converge`, then `/speckit-implement` for what it appended, each through its skill, in rounds. A
    scene edit repeats rows 10 … 15 and 19 as `-rN`; an edit in a file the simulator compiles refreshes the export,
    builds, and only then is pushed; its rows run again.
  - Expected: a last round with nothing appended.
  - Check: the rows that the appended tasks name.
  - Requirements: FR-R03G2305-001 … FR-R03G2305-012; SC-R03G2305-001 … SC-R03G2305-008.
  - Depends on: T-R03G2305-052.
- [ ] T-R03G2305-054 (lead) The close.
  - Files: `README.md` (as a blob); the ledger, through its script only.
  - Work: every row has an exit-0 record or its written ruling (rows 34 … 36 by P9). No pin is "RECORD".
    `git show --stat` of every commit of this gate names no shared path outside `Package.swift`, `README.md` and
    `docs/automatedtesting.md`. `planning_index.py build` if a spec directory is new, then row 39 last; `seal`, `record
    --result pass`, the README row, the pre-push scan, push, and `migration_ledger.py next`.
  - Expected: the ledger shows R03-G23-05 pass and names the next gate.
  - Check: `catalog` (row 39).
  - Requirements: FR-R03G2305-001 … FR-R03G2305-012; SC-R03G2305-001 … SC-R03G2305-008.
  - Depends on: T-R03G2305-053, **R03-G17-05 and R03-G19-05 recorded** (spec §Exit gates).

## Dependencies and order

- T-001 → T-002 → T-003 → the four agents, whose chains do not wait for each other:
  - A: T-004 → T-005 → T-010 → T-011 → T-033 → T-034.
  - B: T-006 → T-007 → T-017 → T-018 → T-023 → T-024 → T-028 → T-029.
  - C: T-008 → T-012 → T-013 → T-019 → T-020 → T-025 → T-030 → T-035.
  - D: T-009 → T-014 → T-015 → T-016 → T-021 → T-022 → T-026 → T-027 → T-031 → T-032 → T-036 → T-037.
- T-038 needs the ends of A, B and C; T-039 follows it; T-040 needs T-039 and D's end; then T-041 → … → T-054, one after
  the other. T-047 and T-048 need only T-040 and may run earlier while no simulator run uses the machine and no source
  edit is open.
- **Other gates:** none blocks the start; T-001 … T-037 go ahead. T-038 waits until R03-G20-05's lift commit is in HEAD,
  whose window opens only after R03-G19-05 is recorded. R03-G17-05 and R03-G19-05 are recorded before T-054.
- **Stories:** US1 has no story before it. US2 needs US1's bed for its contrast; US3 needs US2's lanes; US4 needs the
  states of US2 and US3; US5 needs all four for its stills. The drafts of a story are complete on their own.

## Parallel examples

1. After T-003 one message starts four agents: A with T-004, B with T-006, C with T-008, D with T-009. Each goes on
   along its chain.
2. US1: A writes T-010 and T-011, C T-012 and T-013, D T-014 … T-016, in eight different files.
3. US2: B writes T-017 and T-018, C T-019 and T-020, D T-021 and T-022.
4. US3: B writes T-023 and T-024, C T-025, D T-026 and T-027.
5. US4: B writes T-028 and T-029, C T-030, D T-031 and T-032.
6. US5: A writes T-033 and T-034, C T-035, D T-036 and T-037.
7. Alone, always: every `swift build` and `swift test`, the mirror, every simulator run and every script-test run.

## Implementation strategy

- **MVP:** phases 1 … 3: a lit crystal with caustic lines. It is drafted first, but the scene target is installed as a
  whole, so nothing half-lit is committed.
- **Increments:** US2 (readable aurora), US3 (lights and judgement), US4 (steps and beat), US5 (tiers, digest, stills).
  The gate closes only with all five.

## Coverage

| Requirement | Tasks |
|---|---|
| FR-R03G2305-001 light, shared terms, bed normal | T-008 … T-015, T-038 … T-041 |
| FR-R03G2305-002 palettes, backdrop, red share | T-004, T-005, T-012, T-013, T-015, T-033, T-038, T-046 |
| FR-R03G2305-003 capped classes, caustic lines | T-011 … T-013, T-015, T-016, T-038 |
| FR-R03G2305-004 translucent curtains, order | T-007, T-009, T-017 … T-022, T-030, T-038, T-040 |
| FR-R03G2305-005 readability | T-018 … T-022, T-035, T-038, T-043, T-046 |
| FR-R03G2305-006 lights, rods, beads, verdict | T-012, T-016, T-022 … T-027, T-038, T-046 |
| FR-R03G2305-007 steps, level camera | T-004, T-005, T-018, T-023, T-028 … T-032, T-038, T-039, T-044, T-052 |
| FR-R03G2305-008 states and codes from records | T-002, T-006, T-007, T-022 … T-024, T-027 … T-029, T-035, T-038 |
| FR-R03G2305-009 twin within 2/255 and 0.5 px | T-002, T-008, T-013, T-014, T-020, T-021, T-025, T-030, T-031, T-038, T-040 … T-042, T-052 |
| FR-R03G2305-010 glow, beat, tiers, digest | T-004, T-005, T-008, T-011, T-016, T-030 … T-034, T-036 … T-039, T-042, T-044, T-045, T-052 |
| FR-R03G2305-011 play, lifecycle, fallback, refusals, stills | T-001, T-004, T-009, T-015, T-027, T-032 … T-034, T-036, T-037, T-039, T-040, T-044 … T-047 |
| FR-R03G2305-012 lift candidates, copy check | T-001, T-002, T-029, T-039, T-040, T-047, T-052 |

T-003, T-053 and T-054 hold every requirement and are left out of the table.

| Success criterion | Tasks | Test or row that proves it |
|---|---|---|
| SC-R03G2305-001 | T-014, T-021, T-031, T-042 | `surfacesMatchTheTwin`, `compositesMatchTheTwin`, `movedVerticesProjectAlike` |
| SC-R03G2305-002 | T-010, T-012, T-014, T-016, T-038, T-042, T-045 | `classOrderAndGlowBand`, `flatBedTop`, `capsHold` |
| SC-R03G2305-003 | T-019, T-021, T-035, T-038, T-043 | the six readability tests of T-019, `signsAreReadable` |
| SC-R03G2305-004 | T-006, T-017, T-023, T-035, T-038 | `codesDecode`, `statesEqualTheRules`, `beadsAndDotsFollowRecords`, `verdictFollowsTheRecord`, `curtainOrderIsFarToNear` |
| SC-R03G2305-005 | T-028, T-031, T-035, T-038, T-045 | `mirroredUniformsAreBitEqual`, `keptCurtainsStand`, `endingAndNewWeights`, `stubStaysInside`, `lastFrameIsTheNewerSnapshot`, `stepIsByteEqualBothWays` |
| SC-R03G2305-006 | T-012, T-031, T-038, T-044, T-052 | `beatDoesNotFlash`, `alternationStaysSafe`, `redShareStaysLow`, `reduceMotionCutsAndHolds`, `reduceFlashingHalvesTheGlow` |
| SC-R03G2305-007 | T-001, T-004, T-010, T-016, T-019, T-028, T-033, T-036, T-038, T-039, T-042, T-044, T-045, T-052 | `classOrderAndGlowBand`, `lookDigestIsPinned`, the refusal tests of T-033, `failureDrawsTheFlatScene`, `nothingLeaksAndPlayIsUntouched`; row 12 |
| SC-R03G2305-008 | T-001, T-014, T-026, T-031, T-036, T-040, T-042, T-045 … T-052 | `writesFiveStills`, `dotsAreCounted`, `uniformVectorsStayBelow32`, `tiersKeepTheFacts`; rows 20, 26, 27, 29 and 32 |

| Acceptance scenario | Test |
|---|---|
| US1-1 | `classOrderAndGlowBand`, `capsHold` |
| US1-2 | `surfacesMatchTheTwin` |
| US1-3 | `flatBedTop`, `keyLightsTheTopNotFromBelow` |
| US2-1 | `matchedBadgesReachThree`, `darkBadgesReachTwoPointFour`, `levelCameraHolds`, `signsAreReadable` |
| US2-2 | `curtainOrderIsFarToNear`, `compositesMatchTheTwin` |
| US2-3 | `signsAreReadable`; the picture `ag-082-start.png` at T-046 |
| US2-4 | `matchedBadgesReachThree`, `darkBadgesReachTwoPointFour` |
| US3-1 | `statesEqualTheRules` |
| US3-2 | `beadsAndDotsFollowRecords`, `dotsAreCounted` |
| US3-3 | `verdictFollowsTheRecord`, `verdictHidesNoBadge` |
| US4-1 | `mirroredUniformsAreBitEqual`, `stepIsByteEqualBothWays` |
| US4-2 | `keptCurtainsStand`, `endingAndNewWeights`, `stubStaysInside` |
| US4-3 | `reduceMotionCutsAndHolds`, `reduceFlashingHalvesTheGlow` |
| US4-4 | `alternationStaysSafe`, `redShareStaysLow` |
| US5-1 | `tableHasFourTiers`, `tiersKeepTheFacts` |
| US5-2 | `tableHasFourTiers` |
| US5-3 | `writesFiveStills`, `nothingLeaksAndPlayIsUntouched` |

| Edge case (spec order) | Test |
|---|---|
| E1 A crystal without cuts | `capsHold`, `statesEqualTheRules` |
| E2 A side of length 1 | `curtainOrderIsFarToNear`, `matchedBadgesReachThree` |
| E3 Two lights on one lane | `keptCurtainsStand`, `statesEqualTheRules` |
| E4 A corner spill | `beadsAndDotsFollowRecords`, `endingAndNewWeights` |
| E5 A turn by one or two steps | `turnsTakeTheShorterWay`; row 24 for the flashes |
| E6 A half turn | `turnsTakeTheShorterWay` |
| E7 An edit that changes no curtain | `keptCurtainsStand` |
| E8 Undo, redo and restart | `mirroredUniformsAreBitEqual`, `stepIsByteEqualBothWays` |
| E9 A request while a step runs | `reduceMotionCutsAndHolds` |
| E10 Snapshots that differ, N = 0, 1 … 19, Reduce Motion | `cutsWhenSnapshotsDiffer`, `reduceMotionCutsAndHolds` |
| E11 Four lights, 24 curtains | `curtainOrderIsFarToNear`, `codesDecode` |
| E12 A certified-impossible level | `statesEqualTheRules` (`r03-g23-cx-…`) |
| E13 `showsVerdict` false | `verdictFollowsTheRecord` |
| E14 A setting without any curtain | cannot occur; `statesEqualTheRules` asserts at least one curtain per setting |
| E15 No curriculum entry, a bad variety | `varietyRefusedByName` |
| E16 An orbited camera | `curtainOrderIsFarToNear` |
| E17 A tier change during a step | `tiersKeepTheFacts` |
| E18 A zero-length normal | `capsHold`, `surfacesMatchTheTwin` |
| E19 Resize, context loss, memory warning, quota | `nothingLeaksAndPlayIsUntouched`, `tiersKeepTheFacts` |
| E20 A shader compile failure | `failureDrawsTheFlatScene` |
| E21 Codes that cannot be built | `codesPastTheirRunsAreNone`, `failureDrawsTheFlatScene` |

## Run-check rows

Taken from plan.md §Run-checks; row 5 already in its corrected form (P7). `<base>` and `<export>` are defined in
§Conventions. `\|` in a cell is `|` inside one argument. The expected results stand in the tasks.

| Row | Name | Task | argv |
|---|---|---|---|
| 1 | `baseline` | T-001 | `git diff --exit-code --stat <base> -- Packages/ExperiencesRound03/AuroraGeode docs/apps/aurora-geode` |
| 2 | `model` | T-001 | `python3 -I -B .autonomy/private/lead-scripts/g2305/run_all.py` |
| 3 | `documented-decls-before` | T-001 | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/AuroraGeode --baseline .build/r03g2305-ag-api-before.txt --update` |
| 4 | `adopted-present` | T-001 | `git grep -n -F -e "public struct TickBlend" -e "public var translucentClasses: Set<Int>" -e "public static func farToNear(" -e "public static func levelled(" HEAD -- docs/api/visualcore-public-api.txt` |
| 5 | `window-caller` | T-038 | `git grep -n -F -e "public static func windowShare(" HEAD -- Packages/VisualCore/Sources/VisualCoreParameters docs/api/visualcore-public-api.txt` |
| 6 | `host-build` | T-038 | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` |
| 7 | `probe` | T-038 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeLookProbeTests` |
| 8 | `host-look` | T-038 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'AuroraGeodeLookTests\|AuroraGeodeStepTests\|AuroraGeodeReadabilityTests'` |
| 9 | `host-look-a2` | T-038 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'AuroraGeodeLookTests\|AuroraGeodeStepTests\|AuroraGeodeReadabilityTests'` |
| 10 | `host-look-pin` | T-039 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeLookPinTests` |
| 11 | `host-scene` | T-039 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeSceneTests` |
| 12 | `ag-scene-pins` | T-039 | `python3 scripts/compare_line_range.py <base> Packages/ExperiencesRound03/AuroraGeode/SceneTests/AuroraGeodeSceneTests.swift 62 66` |
| 13 | `scene-sources-unchanged` | T-039 | `git diff --exit-code --stat <base> -- Packages/ExperiencesRound03/AuroraGeode/Core Packages/ExperiencesRound03/AuroraGeode/Scene/AuroraGeodeScene.swift Packages/ExperiencesRound03/AuroraGeode/Scene/AuroraGeodeSceneCache.swift Packages/ExperiencesRound03/AuroraGeode/Scene/AuroraGeodeSceneCompiler.swift Packages/ExperiencesRound03/AuroraGeode/Experience/AuroraGeodeGeometryDrawing.swift` |
| 14 | `ag-no-lamp-copy` | T-039 | `git grep --no-index -L -F -e "albedo * base" -e "1e-5" -- Packages/ExperiencesRound03/AuroraGeode/Scene/AuroraGeodeShading.swift` |
| 15 | `ag-no-blend-copy` | T-039 | `git grep --no-index -L -F -w -e ease -- Packages/ExperiencesRound03/AuroraGeode/Scene/AuroraGeodePartCodes.swift` |
| 16 | `ag-no-own-sort` | T-040 | `git grep --no-index -L -E -e "\.sorted\|\.sort\(" -- Packages/ExperiencesRound03/AuroraGeode/Scene/AuroraGeodePartCodes.swift Packages/ExperiencesRound03/AuroraGeode/Experience/AuroraGeodeLitDrawing.swift` |
| 17 | `ag-no-vc-copy` | T-040 | `git grep --no-index -L -E -e "(vec3\|float\|vec2\|vec4\|int) vc_[A-Za-z]+\(" -- Packages/ExperiencesRound03/AuroraGeode/Experience/AuroraGeodeShaders.swift` |
| 18 | `ag-no-own-pass` | T-040 | `git grep --no-index -L -E -e "vcglBlendFunc\|GL_BLEND\|GL_CULL_FACE\|premultipliedAlpha" -- Packages/ExperiencesRound03/AuroraGeode/Experience/AuroraGeodeLitDrawing.swift` |
| 19 | `ag-no-look-copy` | T-039 | `git grep --no-index -L -F -e "0.35, -0.45, 0.82" -- Packages/ExperiencesRound03/AuroraGeode/Scene/AuroraGeodeLook.swift` |
| 20 | `shared-untouched` | T-040 | `git log --stat --oneline --grep=R03-G23-05 -- Packages/VisualCore Packages/VisualCoreRendering docs/api` |
| 21 | `sim-build-27-x` | T-041 | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action build-for-testing` |
| 22 | `sim-27-look-x` | T-042 | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing AuroraGeodeSceneTests/AuroraGeodeLookTests AuroraGeodeSceneTests/AuroraGeodeLookPinTests AuroraGeodeExperienceTests/AuroraGeodeLookParityTests --result-name r03g2305-look-27-x` |
| 23 | `sim-27-readable-x` | T-043 | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing AuroraGeodeExperienceTests/AuroraGeodeLitReadableTests --result-name r03g2305-readable-27-x` |
| 24 | `sim-27-safety-x` | T-044 | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing AuroraGeodeExperienceTests/AuroraGeodeLitSafetyTests AuroraGeodeExperienceTests/AuroraGeodeStillTests --result-name r03g2305-safety-27-x` |
| 25 | `stills-27-x` | T-045 | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing AuroraGeodeExperienceTests/AuroraGeodeLitStillTests --result-name r03g2305-stills-27-x` (write switch in the shell) |
| 26 | `stills-copied-27` | T-045 | `python3 scripts/compare_stills.py --a <export>/docs/apps/aurora-geode/stills-lit/ios27 --b docs/apps/aurora-geode/stills-lit/ios27 --ids ag-001 ag-021 ag-041 ag-061 ag-081 --limit 0` |
| 27 | `stills-sums-27` | T-045 | `python3 scripts/compare_stills.py --a docs/apps/aurora-geode/stills-lit/ios27 --b docs/apps/aurora-geode/stills-lit/ios27 --limit 0` |
| 28 | `g2304-stills-unchanged` | T-045 | `git diff --exit-code --stat <base> -- docs/apps/aurora-geode/stills` |
| 29 | `documented-decls` | T-047 | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/AuroraGeode --baseline .build/r03g2305-ag-api.txt --update` |
| 30 | `type-check-scan` | T-047 | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` |
| 31 | `release-build` | T-047 | `timeout 540 swift build -c release --package-path Packages/ExperiencesRound03 --target AuroraGeodeScene` |
| 32 | `ci-mirror-h` | T-048 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeode` (alone) |
| 33 | `docs` | T-049 | `python3 scripts/validate_docs.py` |
| 34 | `script-tests-a` | T-050 | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` (alone) |
| 35 | `script-tests-b` | T-050 | `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'` (alone) |
| 36 | `script-tests-c` | T-050 | `python3 scripts/test_scripts.py -k 'tool_tests_*'` (alone) |
| 37 | `autocreator` | T-050 | `python3 scripts/validate_autocreator.py` |
| 38 | `ci-read` | T-051 | `gh run list --workflow ci.yml --branch main --limit 3` |
| 39 | `catalog` | T-054 | `python3 scripts/build_catalog.py --check` (last) |

- Planned repeat: `docs-r2` (row 33) at T-052. Conditional: `sim-build-27-x-r2`, `-rN` reruns.

## Rulings (lead, 2026-12-27)

All nine points are decided as recommended, and the tasks are worded accordingly. "Replaces" names what no longer holds.

- **WS, the window share.** R03-G20-05 lifts `TickBlend.windowShare(_:from:to:)` once; this look calls it (§The shared
  window share). Replaces R4 of the spec and the lift rule of the plan.
- **P1, declarations** (T-002). The contracts get the missing types and members: blocks B2 … B7 below.
- **P2, install and commits** (T-038, T-039). A, B and C are installed together, because the look table encodes the
  constants of C's file and B's tests call C's `moved`. Rows 5 … 9, the pin, rows 10 … 15 and 19, then one commit. No
  commit holds "RECORD". Replaces windows 2 and 3 of the plan.
- **P3, copy check** (T-002). The comparison with every round-three look that FR-R03G2305-012 asks for is made there and
  stands in research.md as D14.
- **P4, paths without a named test.** They go into existing tests (block B1), so 12, 1, 13, 9, 1, 5, 4, 1 and 8 stay.
  ag-006 is the citrine target; `r03-g23-wide` stays on the host.
- **P5, seams** (T-037). `useSnapshotForTesting(_:)`, one switch that refuses the codes of a named kind, the shared
  failure seams; shimmer and rhythm 0 through a look made with its initialiser.
- **P6, row 30** (T-047). The game's build folders are removed instead of touching files.
- **P7, row 5** (T-038). Its argv finds the shared function and exits 0 with two lines. An exit 1 means that the lift is
  not in HEAD: nothing is installed.
- **P8, row 20** (T-040, T-054). It runs right after the commit of the iOS files; a foreign commit is quoted.
- **P9, script tests** (T-050). The last sibling's three exit-0 records are cited when `scripts` and `Tools` are
  unchanged since; rows 33, 37 and 39 always run.

## Corrections for the analyze step

Not yet carried into the documents. Old text is exact and occurs once in its file, except that `\|` stands for `|`;
"… (from here to) …" means everything between the two quoted ends, both included. The signatures in B2 … B7 are
proposals of this draft within ruling P1; nothing was compiled.

| # | File | Old text | New text | Ruling |
|---|---|---|---|---|
| K1 | plan.md | - **Shared code**: no change is planned. Both lift candidates stay local under a rule (§Lift candidates). | - **Shared code**: no change here. `TickBlend.windowShare` comes from the lift of R03-G20-05; the red-flash count stays local (§Lift candidates). | WS |
| K2 | plan.md | **R03-G20-05** and **R03-G21-05** matter only for the window share. | The install (window 2) waits until the `windowShare` lift of **R03-G20-05** is in HEAD (row 5). | WS |
| K3 | plan.md | two lift candidates have a rule | one shared window share, one lift candidate with a rule | WS |
| K4 | plan.md | ├── contracts/window-share.md                     (only if the lift falls due here) | (line removed) | WS |
| K5 | plan.md | three window shares through one local function | three calls of the shared `TickBlend.windowShare` | WS |
| K6 | plan.md | \| (a) window share clamp((p − from) ÷ (to − from), 0, 1) \| 0 committed. Planned: `LabyrinthShading.doorShare` (R03-G20-05, 0.75 … 1), `BloomPresent.opening` (R03-G21-05, 0.6 … 1), this gate (0 … 0.25, 0.25 … 0.75, 0.75 … 1) \| local `AuroraGeodeStep.window(_:from:to:)`; lifted here only if another caller is committed when row 5 runs \| | \| (a) window share clamp((p − from) ÷ (to − from), 0, 1) \| four looks: R03-G20-05, R03-G21-05, R03-G22-05, this gate \| lifted once by R03-G20-05 as `TickBlend.windowShare(_:from:to:)`; called here, no local form \| | WS |
| K7 | plan.md | **Who lifts first.** The first of the three gates … (from here to) … outside the Documents folder. | **Who lifts.** R03-G20-05, with `GhostTrail`, by `specs/r03-g22-05-glsl-lighting-and-post-processing-v/contracts/window-share.md`. This gate has no lift window. | WS |
| K8 | plan.md | **Without a change in VisualCore or VisualCoreRendering no reference regression runs.** | This gate changes neither VisualCore nor VisualCoreRendering, so no reference regression runs. | WS |
| K9 | plan.md | rulings R1 … R6 and spec amendments; rows 1 … 5; `<base>` fixed | rulings R1 … R6 and spec amendments; rows 1 … 4; `<base>` fixed | P7 |
| K10 | plan.md | manifest step 1; files of A, then B, then C; rows 6 … 8 \| lead \| 1: look and codes; 2: twin and tests, pin text `RECORD` | row 5; manifest step 1; files of A, B and C together; rows 6 … 9 \| lead \| none | P2 |
| K11 | plan.md | rows 9 … 13, pin between 9 and 10 \| lead \| 3: pin | pin; rows 10 … 15 and 19 \| lead \| 1: look, codes, twin and tests, pinned | P2 |
| K12 | plan.md | manifest step 2; files of D; rows 14 … 20 \| lead \| 4: iOS files, **not pushed** | manifest step 2; files of D; rows 16 … 18, after the commit row 20 \| lead \| 2: iOS files, **not pushed** | P2, P8 |
| K13 | plan.md | export of commit 4; row 21; then push; rows 22 … 28 \| lead \| 5: stills | export of commit 2; row 21; then push; rows 22 … 28 \| lead \| 3: stills | P2 |
| K14 | plan.md | converge until nothing is appended; seal and record \| lead \| 6: record | converge until nothing is appended; seal and record \| lead \| 4: record | P2 |
| K15 | plan.md | macOS compiles the iOS files empty. Commit 4 is pushed only after row 21 exited | macOS compiles the iOS files empty. Commit 2 is pushed only after row 21 exited | P2 |
| K16 | plan.md | \| 5 \| `window-caller` \| `git grep -n -F -e "func doorShare(" -e "func opening(hold:" HEAD -- Packages/ExperiencesRound03/TimeLockLabyrinth/Scene Packages/ExperiencesRound03/PhaseGarden/Scene Packages/VisualCore/Sources/VisualCoreParameters` \| exit 1: write locally; exit 0: §Lift candidates. The two names are those of the sibling contracts \| < 1 \| | \| 5 \| `window-caller` \| `git grep -n -F -e "public static func windowShare(" HEAD -- Packages/VisualCore/Sources/VisualCoreParameters docs/api/visualcore-public-api.txt` \| exit 0, two lines: the shared function in source and API baseline. No line: nothing is installed \| < 1 \| | P7 |
| K17 | plan.md | empty output, read | right after the commit of the iOS files: empty output; a foreign commit that only names this gate is quoted, not counted; at the close `git show --stat` of this gate's own commits is read | P8 |
| K18 | plan.md | the lead touches this gate's files right before, and each has a newer object file afterwards, else the row proves nothing | the lead removes `AuroraGeode*.build` and `ExperiencesRound03_AuroraGeode*.build` under `.build-typecheck/out/Intermediates.noindex/ExperiencesRound03.build/Debug` right before; each file has a newer object file afterwards, else the row proves nothing | P6 |
| K19 | plan.md | (script tests: | (script tests, which are cited from the last sibling gate instead when `git diff --stat <cited commit> -- scripts Tools` is empty: | P9 |
| K20 | plan.md | \| `writesFiveStills` \| each setting is reached | (insert the rows of block B1 before this line) | P4 |
| K21 | plan.md | - **R4 — window share.** **Recommend** the rule of §Lift candidates: local here unless a caller is committed first. | - **R4 — window share.** Replaced on 2026-12-27: R03-G20-05 lifts `TickBlend.windowShare`; this gate calls it. | WS |
| K22 | plan.md | - **The later gate of §Lift candidates**: the window share; **the second look that asks**: the red-flash count. | - **The second look that asks**: the red-flash count. | WS |
| K23 | contracts/look.md | // r = 1 − window(p, 0, 0.25) | // r = 1 − TickBlend.windowShare(p, from: 0, to: 0.25) | WS |
| K24 | contracts/look.md | // m = window(p, 0.25, 0.75) | // m = TickBlend.windowShare(p, from: 0.25, to: 0.75) | WS |
| K25 | contracts/look.md | // g = window(p, 0.75, 1) | // g = TickBlend.windowShare(p, from: 0.75, to: 1) | WS |
| K26 | contracts/look.md |     public func colours(_ palette: AuroraGeodePalette) -> [SIMD3<Double>]    // five linear stops | (insert block B2 before this line) | P1 |
| K27 | contracts/look.md |     public var digest: String { get } | (insert block B3 after this line) | P1 |
| K28 | contracts/look.md | /// A step: the shared blend of older (0) and newer (1) and its three window shares. | (insert block B4 before the closing brace of `AuroraGeodePartCodes`, two lines above this one) | P1 |
| K29 | contracts/look.md |     public let verdict: AuroraGeodeVerdictState | (insert block B5 before this line) | P1 |
| K30 | contracts/look.md | /// Every state of FR-008 for one frame. | (insert block B6 before this line) | P1 |
| K31 | contracts/look.md | - **Slab (R2)**: cap(glass | (insert block B7 before this line) | P1 |
| K32 | contracts/look.md | `moved(position:kind:code:states:)` | `moved(position:kind:index:code:states:)` | P1 |
| K33 | contracts/shaders.md | Test seams (state, draw count, vector counts, parts to hide) stand | Test seams (state, draw count, vector counts, parts to hide, `useSnapshotForTesting(_:)`, `refusedCodesForTesting: AuroraGeodeDrawKind?`; setup and build failures through the shared `failSetupForTesting` and `failAfterBuildsForTesting`) stand | P5 |
| K34 | data-model.md | \| `AuroraGeodeStateUniforms` \| lanes, poses, paths, verdict \| | \| `AuroraGeodeStateUniforms` \| lanes, poses, paths, facets, rods, homes, verdict \| | P1 |
| K35 | research.md | ## D13 — What stays unknown until a build | (insert block B8 before this line) | P3, WS |
| K36 | spec.md | - **R4: Window share of a step.** Stays local, unless a sibling's caller is committed when this gate installs. | - **R4: Window share of a step.** Replaced on 2026-12-27: R03-G20-05 lifts it once as `TickBlend.windowShare(_:from:to:)`; this look calls it and has no local form. | WS |
| K37 | spec.md | Candidates: (a) the **window share** … (from here to) … forward to it bit for bit; (b) a **red-flash count** beside | The **window share** of a step is `TickBlend.windowShare(_:from:to:)`, lifted by R03-G20-05 and called here. Candidate: a **red-flash count** beside | WS |

**B1** (plan.md, §Tests by name, checks inside the named tests; a second row for a test adds to its first)

```text
| `tableHasFourTiers` | governor levels 0 … 3 give the tiers |
| `varietyRefusedByName` | an unknown palette name and a missing entry |
| `capsHold`, `surfacesMatchTheTwin` | a zero-length normal |
| `statesEqualTheRules` | the three certified-impossible fixtures; at least one curtain per setting |
| `verdictFollowsTheRecord` | `showsVerdict` false |
| `reduceMotionCutsAndHolds` | a new request during a step |
| `tiersKeepTheFacts` | the citrine target ag-006, at most 17 draw calls, a tier change during a step, the glow quota |
| `stepIsByteEqualBothWays` | at most 17 draw calls in a step |
| `failureDrawsTheFlatScene` | `sceneReason`; `codeReason` with opaque curtains |
| `nothingLeaksAndPlayIsUntouched` | release, memory warning, new context and resize redraw the same frame |
```

**B2** (`AuroraGeodeLook`)

```swift
    /// A checked look; the parameters are the fields in encoding order, `beatPeriod` and `transitionFrames` as Int.
    /// - Throws: the first failure in the refusal order.
    public init(tier: Int, light: LitLight, bedAlbedo: Double, bedCore: Double, slabTint: Double, traceCore: Double,
                traceWidth: Double, causticPitch: Double, causticSharp: Double, causticShare: Double, filmMin: Double,
                filmMax: Double, filmIndex: Double, filmShare: Double, signLevel: Double, rodLevel: Double,
                strayLevel: Double, badgeLevel: Double, sourceLevel: Double, beadLevel: Double, ringLevel: Double,
                auroraLevel: Double, alphaFoot: Double, alphaTop: Double, alphaPower: Double, strayBars: Double,
                barShare: Double, shimmer: Double, rhythm: Double, beatPeriod: Int, transitionFrames: Int,
                palettes: [Palette], backdrops: [RadialGradient], glow: GlowSetting?) throws(AuroraGeodeLookError)
```

**B3** (`AuroraGeodeLookTable`)

```swift
    /// The governor of the shared rule over the four tiers; `budget` in seconds.
    public func governor(level: Int, budget: Double = 1.0 / 60) throws -> FrameTimeGovernor
```

**B4** (`AuroraGeodePartCodes`)

```swift
    /// `curtains` with its triangles in the order of `lanes` (the result of `order`); codes and vertices stay.
    public static func ordered(_ curtains: Mesh, lanes: [AuroraGeodeLane]) -> Mesh
```

**B5** (`AuroraGeodeStateUniforms`)

```swift
    public let facets: [Float]                                       // 8 distances by compass index, 1,000 when absent
    public let rods: [Float]                                         // per light: three full lengths and the drawn aim
    public let homes: [Float]                                        // per light: built x, z and drawn x, z
```

**B6** (new types)

```swift
/// What the verdict part shows.
public enum AuroraGeodeVerdictKind: Int, Sendable, CaseIterable { case none, ring, frame, plate }
/// The drawn verdict: its kind, the lane it names (nil for ring and none) and its share 0 … 1.
public struct AuroraGeodeVerdictState: Sendable, Equatable {
    public let kind: AuroraGeodeVerdictKind
    public let lane: AuroraGeodeLane?
    public let share: Double
}
```

**B7** (`AuroraGeodeShading.swift`; every colour is linear before fit and encode unless it is called encoded)

```swift
public struct AuroraGeodeShadeInputs: Sendable, Equatable {
    public var normal: SIMD3<Double>
    public var toViewer: SIMD3<Double>
    public var look: AuroraGeodeLook
    public var palette: AuroraGeodePalette
    public var variety: AuroraGeodeVariety
    public var beat: Int
}
public static func bed(position: SIMD3<Double>, inputs: AuroraGeodeShadeInputs) -> SIMD3<Double>
public static func facetDistance(x: Double, z: Double, states: AuroraGeodeStateUniforms) -> Double
public static func trace(x: Double, z: Double, states: AuroraGeodeStateUniforms, inputs: AuroraGeodeShadeInputs)
    -> (weight: Double, colour: SIMD3<Double>)
public static func slab(trace: Double, colour: SIMD3<Double>, facetDistance: Double,
                        inputs: AuroraGeodeShadeInputs) -> SIMD3<Double>
public static func pane(facet: Int, inputs: AuroraGeodeShadeInputs) -> SIMD3<Double>
// pin, dark, source, frame, plate: (inputs:); sign, bead, stray: (band:inputs:); badge: (band:weight:inputs:);
// rod: (band:share:inputs:); aurora: (band:height:inputs:); ring: (share:inputs:); all -> SIMD3<Double>
public static func curtain(band: Int, height: Double, matched: Bool, weight: Double,
                           inputs: AuroraGeodeShadeInputs) -> (colour: SIMD3<Double>, opacity: Double)  // encoded
public static func over(front: SIMD3<Double>, opacity: Double, back: SIMD3<Double>) -> SIMD3<Double>    // encoded
public static func backdrop(at q: Double, inputs: AuroraGeodeShadeInputs) -> SIMD3<Double>
public static func encoded(_ colour: SIMD3<Double>) -> SIMD3<Double>
public static func moved(position: SIMD3<Double>, kind: AuroraGeodeDrawKind, index: Int, code: Int,
                         states: AuroraGeodeStateUniforms) -> SIMD3<Double>   // index: the light, else 0
```

**B8** (research.md)

```text
## D14 — Copy check and the shared window share

**Decision**: the three windows of a step call `TickBlend.windowShare(_:from:to:)`, which R03-G20-05 lifts once for four
looks. **Rejected**: a local form until a second caller is committed. The comparison of this look with every round-three
look (FR-R03G2305-012) is made at T-002 and written here.
```
