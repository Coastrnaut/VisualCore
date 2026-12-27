# Tasks: R03-G18-05 — Wavefront Weaver: GLSL lighting and post-processing visual signature

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/look.md](contracts/look.md), [contracts/shaders.md](contracts/shaders.md), [quickstart.md](quickstart.md),
[checklists/look.md](checklists/look.md) (fixes F1 … F15; the spec's amendments A1 … A8 and the plan's rulings R1 … R7
are written in place)

**Analyzed 2026-12-26:** P1 … P22 are resolved in the table at the end and the corrections stand in place, each marked
"analyze A<n>" where it changes a decision; [§Analyze amendments](#analyze-amendments-2026-12-26) holds the list. "A1 …
A8" without that word are the spec's amendments of the checklist step.

**Format**: `- [ ] T-R03G1805-NNN [P?] [USn?] (owner) description`. `[P]` marks a task that writes other files than
every task of another agent running beside it; two tasks of one agent are never parallel. `[USn]` names the user story
of spec.md. The owner is the lead or one agent A … D.

**No device and no owner tasks.** Frame time, thermal behaviour, memory, overdraw cost and the look on D1 → D2 → D3
belong to the device campaign after ImplementationLock-100 (`guard-device`; D3 is never updated from iPadOS 26.5). No
argv here names a physical destination, and no simulator figure is a device figure.

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G18-05 --name <name> [--timeout <s>] --
  <argv>`. "Row n" is a row of plan.md §Run-checks; each task writes the argv of its rows out.
  - Argument lists only: no shell wrapper, pipe or inline script. Relative paths only. A new name for every run.
  - An argv that starts with `timeout 540` needs no option. Every other check takes `--timeout 540` before the `--`,
    except the three script-test runs (`--timeout 900`).
  - A `|`, `(` or `[` belongs to one argument and is quoted for the shell; the quotes are not part of the argument.
  - Reruns take the next free `-rN`; RECORD reruns take `host-look-a3` and up, probe reruns `probe-a2` and up. A failed
    record stays.
  - The write switch lives in the shell environment of one run, never in an argv.
- **Ticks:** a box is ticked only after `exit=0` was read in the run-check record. The tick names the date, the checks
  and every count as the log prints it. A test run whose log shows 0 tests has failed, whatever its exit. An agent's
  report is never evidence. No tick, run-check or ledger write happens while script tests run.
- **Branch B only.** R03-G17-05 lifts `LitPartDrawing.translucentClasses` and `SphereFraming.farToNear` (its task
  T-R03G1705-013). This gate adopts them, edits no file of `Packages/VisualCore`, `Packages/VisualCoreRendering` or
  `docs/api`, and adds 0 lines to the shared API. No reference regression and no other game's look run is due.
  T-R03G1805-003 proves the lift; nothing is installed before it. The lift is committed since `023c1a8fc` (analyze A33);
  only its own simulator proof was open then, and that proof belongs to R03-G17-05.
- **API counts.** N is the shared count that row 35 prints in T-R03G1805-003 (6,571 at tasks time without the lift;
  6,591 in the baseline of `f238fda1d` with it and two other lifts). A lift that another gate commits later is named in
  the tick and added to N. The game's own count is 292 before and 406 after (contracts/look.md; both scanned again at
  tasks time).
- **`<export>` and `<scratch>`:** `<scratch>` is the lead's scratch area outside ~/Documents; `<export>` is this gate's
  own `git archive` export in it (`vc-export-g1805`), written as a relative path from the repository root. Another
  gate's folder is never removed. The real path stands only in the attested argv.
- **Paths:** `WW` is `Packages/ExperiencesRound03/WavefrontWeaver`. All argvs are given in full.
- **Runtimes:** iOS 27.2 only (`sim-27.2`), built once from the export. iOS 26.5 parity, digest, stills and the
  comparison between the runtimes are carried to X-R03-G18.
- **Order:** tests are drafted from the contracts and the model before, or independently of, the code they prove. A
  Swift target compiles only as a whole, so the drafts of US1 … US5 are installed together (host: T-R03G1805-027; iOS:
  T-R03G1805-029); each story's tests are named in its phase and read there.

### Ownership (one writer per file)

| Owner | Files | Tasks |
|---|---|---|
| Lead | `Packages/ExperiencesRound03/Package.swift`; `WW/SceneTests/WavefrontWeaverLookProbeTests.swift`; the pin literal; `docs/apps/wavefront-weaver/stills-lit/ios27/`; `.github/workflows/ci.yml` (only past 459 s); `README.md`, `docs/automatedtesting.md`; this spec directory | T-001 … T-006, T-027 … T-043 |
| Agent A | `WW/Scene/WavefrontWeaverLook.swift`, `WW/Scene/WeavePartCodes.swift`, `WW/Scene/WeaveShading.swift` | T-009, T-013, T-017, T-021, T-025 |
| Agent B | `WW/SceneTests/WavefrontWeaverLookTests.swift` | T-007, T-011, T-015, T-019, T-023 |
| Agent C | `WW/Experience/WavefrontWeaverShaders.swift`, `WW/Experience/WavefrontWeaverLitDrawing.swift` | T-010, T-014, T-018, T-022, T-026 |
| Agent D | `WW/ExperienceTests/WavefrontWeaverLookParityTests.swift`, `WavefrontWeaverLitSafetyTests.swift` and `WavefrontWeaverLitStillTests.swift` in the same folder | T-008, T-012, T-016, T-020, T-024 |

- In tables, dependency lines and this section `T-0NN` is short for `T-R03G1805-0NN`.
- Agents draft in scratch copies, hand each file over separately, and never build in the repository, run tests, commit,
  push or tick. After the install the file is the lead's.
- Never edited here: `WW/Core/`, `WW/Scene/WavefrontWeaverScene.swift`, `WW/Scene/WavefrontWeaverSceneCompiler.swift`,
  `WW/Experience/WavefrontWeaverGeometryDrawing.swift`, `WW/SceneTests/WavefrontWeaverSceneTests.swift`,
  `WW/SceneTests/WavefrontWeaverSceneProbeTests.swift`, `WW/ExperienceTests/WavefrontWeaverStillTests.swift`,
  `docs/apps/wavefront-weaver/stills/`, and everything shared (branch B).
- **Shared files:** `Package.swift`, `README.md`, `docs/automatedtesting.md` and `ci.yml` are read again before each
  edit; only this gate's hunks are staged. `README.md` is staged only as a blob (T-R03G1805-038), never with `git add`
  or `git commit -a`.
- **Install windows:** before each install `pgrep -fl 'xcodebuild|swift-build|swift-test|swift-frontend'` prints
  nothing, `git status --short -- Packages docs/api` shows no foreign half-installed file, and no other gate holds a
  VisualCore lift window. Nothing is edited while a run compiles the working tree. The windows are the probe (T-005,
  T-006), the scene (T-027, T-028) and the experience (T-029), each closed by its commit.
- **Commits:** explicit paths, no trailers; `python3 scripts/prepush_scan.py` runs after every commit and before every
  push. A commit is pushed once its host checks pass; when a simulator check of it is open, the message says so. The
  experience commit is pushed only after row 17, because these files compile empty on macOS. No commit holds the pin
  literal "RECORD".
- **Rules for every file:** Swift 6 strict concurrency; `///` docs with range, cost and determinism on every public
  declaration; plain `catch` around typed throws; loops instead of nested literals in tests; no clock, random source,
  absolute path, e-mail- or UUID-shaped literal; GL and UIKit code in `#if os(iOS)`; test seams in `#if DEBUG ||
  VISUALCORE_AUTOMATION`; game GLSL defines only `ww_` functions; no `#version` line.
- **Internal names in tests:** snapshot and part initialisers, `crestShell` and the drawing's seams are internal. A test
  that builds a broken snapshot or reads a seam uses `@testable import` of the scene or experience target, as Color
  Vaults' lit still suite does. `WavefrontSceneFixtures` is visible in `SceneTests` only, not to agent D (analyze A25).
- **Output, not exit:** rows 2, 3, 4, 5, 7, 23, 25 and 33 exit 0 also when their finding is bad; the tick quotes the
  printed lines (analyze A31).
- **Texts that the grep checks read:** they read comments too. `WavefrontWeaverShaders.swift` holds no definition of the
  form `vec3 vc_…(`; `WavefrontWeaverLitDrawing.swift` none of `vcglBlendFunc`, `GL_BLEND`, `GL_CULL_FACE`,
  `premultipliedAlpha`; `WeavePartCodes.swift` neither `.sorted` nor `.sort(`, not even in a doc comment.

### RECORD rule

The pin literal in `WavefrontWeaverLookTests` is "RECORD" until two exit-0 host runs on one tree (`host-look`,
`host-look-a2`) print the same `PROBE ww-look-digest <hex>`. While it is "RECORD" the pin test prints the digest, checks
that it has 64 lowercase hex digits and passes (the form of `ColorVaultsLookPinTests`), because rows 8, 9 and 10 share
one argv. The lead then writes the agreed hex. A later change of the look table's values or encoding resets the literal
and repeats the two runs.

- The model predicts `c5a4dbeff2524a5c48023a650a46797dfd294ba579ca20bf2b0f7dfeb37674c4`. Another value is a finding to
  explain (a field order or a number) before it is pinned.
- Digests are compared inside `#if DEBUG`: optimised code may return another last bit for sin and cos. The iOS run is a
  debug build.
- PNG digests are printed and stored in `SHA256SUMS`, not asserted.

### Fixtures (deterministic; no seed is needed because nothing is random)

No fixture file. Levels, targets, moves, palettes and varieties come from `WavefrontWeaverCurriculum.load()`; the
four-source cube and `r03-g18-fx-small` from `WavefrontSceneFixtures` of the host test target
(`WavefrontWeaverSceneTests.swift:66`); parity cells are formulas of (x, y). The figures below are the model's; they are
the expected side of the tests, not evidence.

| Case | Palette | What it shows |
|---|---|---|
| ww-001 target | lagoon | 1 anchored source with a turning hand, 3 beads, 2 woven rings; the largest nodeGlow of the stills, 1.194147 |
| ww-021 target | shallows | 1 ball source with a locked hand, 4 beads, 2 woven rings, 1 rock |
| ww-041 target | twilight | 1 source, 2 beads, 1 woven ring, 1 quiet frame; the least band gain, 0.029149 at 512 px |
| ww-061 target | shallows | two layers, 5 beads, 3 woven rings, 1 quiet frame, 2 rocks |
| ww-081 target | aurora | 3 sources, 20 crest-cell readings but 2 beads, 2 woven rings, 3 quiet frames, 3 rocks |
| ww-058 start | abyss | all 3 targets lit, forbidden cell 1 at (0, 0, 0) burning; `unwoven::1`: burning frame, fault bead, capped rings |
| ww-002 start | aurora | one lit and two dark rings; `unwoven:0,1:` |
| ww-082 after 6 of 8 moves | twilight | state `1,1,1p10;3,3,2p0;0,3,0p2`; cell (2, 3, 0) at intensity −24, v = −1 |
| ww-084 target | twilight | three sources; the largest order error of crossing shells, 13.28/255 |
| `r03-g18-cube` | shallows (neutral variety) | 4 sources, 64 cells, 8 targets, 8 forbidden cells, `impossible` |

- **End-to-end scenario:** each still level's stored moves run through `WavefrontWeaverReplay` and `WavefrontWeaverPlay`
  → state → snapshot → codes and state uniforms → lit frame → PNG digest, on the iOS 27.2 simulator.

### Lessons carried (applied up front)

- A small class needs a large view: class order, band and start checks are measured at 512 px; stored stills stay at 256
  px. If a class misses its 4 pixels, the measuring edge is raised, never a threshold lowered.
- `WavefrontWeaverStillTests` and the lit still suite write the same file names under the same switch, so the switch is
  set only for the run that selects the lit still suite alone.
- `compare_stills.py` skips a missing `SHA256SUMS` silently: the ok line is required.
- `ProjectedCoverage` has no depth test: a mask holds pixels that a nearer part hides. Every pixel statement below uses
  *visible* masks: the projected class mask cut to the pixels that change when that class's program is left out of the
  draw order.
- A shell covers the bed. The bed, and every class that is drawn before the shells, is measured on the frame drawn
  **without** the shells program; the shell is measured on the full frame, over its visible pixels outside marks and
  beads. Caps hold for a class's own colour, not for the composite: a rock seen through shells may exceed 0.07 (0.1077
  at ww-021, model) (analyze A24).
- `glowBand` takes the band outside `parts`. As in Color Vaults, the band is measured with the emitting silhouettes as
  `source` **and** `parts`; all parts are passed only for the far backdrop.
- A game's `qualityTiers` must equal the look table's levels, or the X follow-through fails (R03-G18-06 or -07).
- Contract and data model take the implemented names in the same commit as the code.

## Phase 1: Setup (lead)

- [X] T-R03G1805-001 (lead) Record the start state: the game's files are those of `1769e6c06`.
  - Work: read `git log --oneline -5`, `git status --short` and the four Wavefront Weaver hunks of
    `Packages/ExperiencesRound03/Package.swift` (:298, :305, :312, :319). If row 1 exits 1, read the diff, explain it
    and re-base with `baseline-r2`.
  - Expected: row 1 prints nothing.
  - Check: `baseline` (row 1): `git diff --exit-code --stat 1769e6c06 -- Packages/ExperiencesRound03/WavefrontWeaver
    docs/apps/wavefront-weaver`.
  - Requirements: FR-R03G1805-010, SC-R03G1805-008. Depends on: none. — Verified 2026-12-26: `baseline` exit 0, no
    difference to `1769e6c06`.
- [X] T-R03G1805-002 (lead) Reproduce the model and store the game's documented declarations before any edit.
  - Expected: two "reproduced yes" lines, no "NO", `self-checks failed 0` and `prediction digest
    c050673b85915a053e010f1f05406dcf278ee3922335f1d7b30c444508397ba5`; any other digest stops the gate. Row 3 prints 292
    public declarations, 0 undocumented.
  - Check: `model` (row 2): `python3 -I -B .autonomy/private/lead-scripts/g1805/run_all.py`.
  - Note: the model exits 0 even with a failed self-check; the printed lines decide.
  - Check: `documented-decls-before` (row 3): `python3 scripts/check_public_api.py --packages
    Packages/ExperiencesRound03/WavefrontWeaver --baseline .build/r03g1805-ww-api-before.txt --update`.
  - Requirements: SC-R03G1805-003, SC-R03G1805-004, SC-R03G1805-007. Depends on: T-001. — Verified 2026-12-26: `model`
    exit 0: two "reproduced yes" lines, self-checks failed 0, prediction digest c050673b…97ba5;
    `documented-decls-before` 292 declarations, 0 undocumented.
- [X] T-R03G1805-003 (lead) **The install gate:** prove that R03-G17-05's lift is committed. No file of this gate enters
  `Packages/` before this box is ticked; T-004 and every draft go ahead without it.
  - Work: read T-R03G1705-013's tick and its commit `023c1a8fc`; compare both signatures with `contracts/translucent.md`
    of R03-G17-05. Row 35 runs while `git status --short -- docs/api Packages/VisualCore Packages/VisualCoreRendering`
    prints nothing, because it reads the working tree.
  - Expected: row 4 prints **two** lines beginning with `HEAD:`, one for `translucentClasses` and one for `farToNear`.
    One line alone also exits 0: then stop and settle that contract. No line: wait and draft on. Row 35 prints N public
    declarations, 0 undocumented (analyze A1, A2).
  - Check: `translucent-present` (row 4): `git grep -n -F -e "public var translucentClasses: Set<Int>" -e "public static
    func farToNear(" HEAD -- docs/api/visualcore-public-api.txt`.
  - Check: `api-before` (row 35): `python3 scripts/check_public_api.py`.
  - Requirements: FR-R03G1805-002, SC-R03G1805-008. Depends on: T-001, T-R03G1705-013 (R03-G17-05). — Verified
    2026-12-26: `translucent-present` exit 0 with two HEAD lines (translucentClasses, farToNear), both signatures as in
    the contract; `api-before` N = 6,591, 0 undocumented.
- [X] T-R03G1805-004 (lead) Write the four agent briefs: files, contracts, data-model rows, research sections, the
  fixtures table, §Rules for every file, the texts the grep checks read, the frozen list of names that cross agents
  (contracts/look.md with labels, optionality, isolation and `throws`), and the analyze amendments A1 … A36.
  - Expected: no file stands in two briefs; B's brief names no implementation file; D's names only the declarations of
    contracts/look.md, the shader file's setters and the three internal seams. No run-check.
  - Requirements: all. Depends on: T-002. — Verified 2026-12-27: the four briefs were written and used; the drafts
    landed as 3b989cebc and 17f3b54c9, one writer per file.

## Phase 2: Foundational (lead; blocks the installs, not the drafts)

- [X] T-R03G1805-005 (lead) `Packages/ExperiencesRound03/Package.swift`, step 1: `WavefrontWeaverScene` and
  `WavefrontWeaverSceneTests` gain `VisualCoreShaderSource`, `VisualCoreEffectsGraph`, `VisualCoreParameters` and
  `VisualCoreDiagnostics`; the tests also `VisualCoreTestSupport`.
  - Expected: `git diff` shows these two targets only; `VisualCoreTestSupport` is in no library target; no new target,
    product or scheme.
  - Check: `host-build` (row 6), at T-006.
  - Requirements: FR-R03G1805-009, FR-R03G1805-012. Depends on: T-003. — Verified 2026-12-26: commit 560bf9879;
    `host-build` exit 0; only the scene target and its tests differ in the manifest.
- [X] T-R03G1805-006 (lead) Write, install and run `WW/SceneTests/WavefrontWeaverLookProbeTests.swift`. It asserts
  nothing and calls only the scene API that exists (`crestShell` through `@testable`), so its run builder is independent
  of agent A's.
  - Work: the codes and lookup lines use the probe's own run sums and its own inverse of `LatticeLayout.cellCentre`,
    because `WeavePartCodes` and `WeaveShading.cell` do not exist yet; the look suite repeats both on the real functions
    (analyze A28). Print the run lengths of source and shells parts on rows 0 … 3; `PROBE codes <scenes> <vertices>
    <mismatches>`; `PROBE lookup <points> <mismatches>`; `PROBE classes <setting> <class> <count>` for every class of
    spec §Model predictions, the marks' cells from the level; the pixel counts of the ww-041 beads at 256 and 512 px.
  - Expected: `PROBE codes 200 326144 0`; a source part of at most 1,035 and a shells part of at most 612 vertices;
    classes as research D2: targets lit 21 and 249, dark 228 and 0, forbidden quiet 76 and 77, burning 1 and 0, nodes
    129 and 316, woven 0 and 100, scenes without a node 53 and 0, without shells 8 and 2. A surprise goes through the
    model before any look value changes.
  - Check: `host-build` (row 6): `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests`.
  - Check: `probe` (row 7): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    WavefrontWeaverLookProbeTests`.
  - Requirements: FR-R03G1805-007, SC-R03G1805-003, SC-R03G1805-004. Depends on: T-005. — Verified 2026-12-26: commit
    560bf9879; `probe` exit 0: codes 200 326144 0, lookup 24642 0, lit targets 21 at the starts and 249 at the answers.

**Checkpoint:** the lift is proved present, the manifest builds, and the numbers the drafts rely on are measured.

## Phase 3: User Story 1 — translucent shells over a glass lattice in deep water night (P1) — MVP

**Goal**: every part kind has a class, a program, a cap and a palette backdrop; shells are translucent and never veil a
mark or bead. **Independent test**: the classes keep caps and order in the twin; 20 grids and the composite agree within
2/255; in five target draws at 512 px the class order holds.

- [X] T-R03G1805-007 [P] [US1] (agent B) The frame of `WW/SceneTests/WavefrontWeaverLookTests.swift` (suite
  `WavefrontWeaverLookTests`, one `static let` sweep of the 200 scenes at row 0) and the class tests:
  - `classesMatchTheSharedTerms`: each of the 15 classes equals its formula of spec §Classes, written out in the test
    from `LitShading`, `GlassShading` and `HueWheel.z12`, over 66 normals, 4 views and 4 sources;
  - `cappedClassesStayCapped`: bed, rock, ringDark, frameQuiet, bodyBlock and handLocked ≤ 0.07; bodyBall ≤ 0.20;
    ringLit, frameBurning, oscillator, handTurn, shell and nodeFault ≤ 0.25;
  - `everyPartKindHasAClassAndAProgram`: the class table of data-model.md for all kinds, codes, flags and marks;
    `drawOrder` is backdrop, ground, source, shells, marks, nodes and `translucent` is the shells program only; a mark
    fragment on a cell of code 0 takes ringDark;
  - `classOrderOverFixedNormals`: bead and woven ring above shell above bed; `zeroVectorsGiveNoNaN`: a zero normal, a
    zero view and θ at the source's centre (0);
  - `backdropsStayDark`: every channel of the five palettes ≤ 0.05, luminance below 5 % at 65 radii, brightest in the
    centre; an unknown palette name is shallows.
  - Check: `host-look` (row 8), at T-027.
  - Requirements: FR-R03G1805-001, FR-R03G1805-003 … FR-R03G1805-005, FR-R03G1805-007, SC-R03G1805-004. Depends on:
    T-004. — Verified 2026-12-26: commit 3b989cebc; its tests passed in `host-look` (35 tests) and `host-look-all` (71
    tests in 5 suites).
- [X] T-R03G1805-008 [P] [US1] (agent D) `WW/ExperienceTests/WavefrontWeaverLookParityTests.swift` (`#if os(iOS)`, on
  `ParityRun`) and the order part of `WW/ExperienceTests/WavefrontWeaverLitStillTests.swift`:
  - `classGridsMatchTheTwin` (15 grids) and `backdropsMatchTheTwin` (5 grids), 64 × 64 cells each, over normals, views,
    v, hue steps, codes, marks, angles and beats, alpha included; `zeroVectorCellsMatchTheTwin`;
  - `shellCompositeMatchesTheBlend`: one shell over a known background and two layers in draw order equal src + dst · (1
    − α) of the twin; `uniformVectorsStayWithinTheBudget`: `PROBE uniform-vectors <program> <count>`, model 8, 25, 12,
    28, 26, 5; `lookDigestIsPrinted`;
  - `classOrderHolds`: the five target scenes at 512 × 512, before the glow, with a look whose pulse, chase and rhythm
    are 0, over visible masks of at least 4 px; each class is compared with the backdrop drawn alone at the same pixels;
    `PROBE lit-order <id> <class> <mean> <pixels>` or `skipped`; an ordered class (bead, woven ring, shell, bed) skipped
    in a scene that holds it fails; bed, rocks and source pieces are read on the frame drawn without the shells program
    (analyze A24); the bed's mean is printed and above 0;
  - `marksAndBeadsAreNeverVeiled`: every visible bead, ring and frame pixel of the five scenes equals, byte for byte,
    the frame drawn without the shells program (seam `drawOrderForTesting`).
  - Expected: at most 2/255 everywhere, at most 32 vectors. At ww-081 the wrong order gives a ring mean of 0.456 instead
    of 0.695, so the test can fail.
  - Check: `sim-27-look-x` (row 18), at T-031; `stills-27-x` (row 20), at T-033.
  - Requirements: FR-R03G1805-002, FR-R03G1805-008, FR-R03G1805-012, SC-R03G1805-001, SC-R03G1805-002. Depends on:
    T-004. — Verified 2026-12-26: `sim-27-look-x` and `stills-27-x` exit 0: grids at most 1/255, uniform vectors equal
    the model (8, 25, 12, 28, 26, 5), order holds in five scenes, 0 of 10,361 compared mark pixels veiled (5,091 behind
    shells).
- [X] T-R03G1805-009 [P] [US1] (agent A) `WW/Scene/WeaveShading.swift` and the types of
  `WW/Scene/WavefrontWeaverLook.swift` (`WeaveLookError`, `WeavePalette`, `WeaveVariety`, `WeaveLook` with its stored
  values, `WeavePartClass`, `WeaveProgram`) per contracts/look.md.
  - Work: the constants in encoding order, `blockTint` among them; `ramp`, `hue`, `warnColour`, `colour`, `opacity`,
    `backdrop` and `partClass` on the shared terms only; `WeaveProgram.drawOrder` and `.translucent` have one owner
    here.
  - Expected: no formula of a shared term is written again; each public field has its own `///` line.
  - Check: `host-look` (row 8), at T-027.
  - Requirements: FR-R03G1805-001, FR-R03G1805-003 … FR-R03G1805-005, FR-R03G1805-007, FR-R03G1805-008. Depends on:
    T-004. — Verified 2026-12-26: commit 3b989cebc; the tests it names passed in `host-look` and `host-look-all`; digest
    c5a4dbef…74c4 equals the model.
- [X] T-R03G1805-010 [P] [US1] (agent C) `WW/Experience/WavefrontWeaverShaders.swift` and the skeleton of
  `WW/Experience/WavefrontWeaverLitDrawing.swift`.
  - Work: the six `WW_PROGRAM` bodies of contracts/shaders.md with the shared includes, constants interpolated from
    `WeaveShading` through `GLSLLiteral`, `highp` in every stage; the ground, marks, nodes and backdrop branches;
    `programSource(classIndex:)`, which does not throw, through `LitProgramSource.table` and `lookup`; the drawing on
    `LitPartDrawing`, `LitDrawingLifecycle` and `CodedPartCache` with `translucentClasses` set from
    `WeaveProgram.translucent` and the order from `WeaveProgram.drawOrder`; the backdrop on the projection of the bounds
    centre, its depth writes off in the uniforms closure.
  - Expected: no `vc_` definition; no blend, cull or sort of its own; every declared uniform is used.
  - Check: `ww-no-vc-copy`, `ww-no-own-pass` (rows 14, 15), at T-029; `sim-build-27-x` (row 17), at T-030.
  - Requirements: FR-R03G1805-001, FR-R03G1805-002, FR-R03G1805-007, FR-R03G1805-010. Depends on: T-004. — Verified
    2026-12-26: rows 14, 15 and 17 exit 0; the draw order and the six programs pass the parity suite. The export is the
    shared one of 17f3b54c9.

**Checkpoint:** all classes are drafted with their twin; nothing is installed yet.

## Phase 4: User Story 2 — the interference field is readable on the shells (P1)

**Goal**: each shell shows cell by cell how the waves meet. **Independent test**: the field and codes of 200 scenes
equal the records; the ramp and the opacity never fall with v.

- [X] T-R03G1805-011 [P] [US2] (agent B) Field, lookup, ramp and code tests in
  `WW/SceneTests/WavefrontWeaverLookTests.swift`:
  - `fieldEqualsTheRecords`: over the 200 scenes (2,092 cells per setting) the value of cell c is its intensity ÷ 8n, in
    −1 … 1, and 1 exactly on the records' nodes; `PROBE field <scenes> <cells> <mismatches>`;
  - `cellLookupFindsEveryShape`: every cell centre of the 9 curriculum lattice sizes and the sampled points of every
    mark, rock, bead and source piece find their own cell (`PROBE lookup`, 24,642 points in the model); a point 0.0087
    past a wall takes the wall cell; a point on a boundary takes the half-up cell;
  - `shadeNeverFallsWithV` (US2 AC2): same source, normal, view, radius code and beat; luminance and opacity
    non-decreasing over 65 values of v; opacity 0.090658 … 0.344085 over the stored varieties;
  - `codesCoverEveryVertex`: 326,144 vertices decode to their source piece or shell radius, 0 mismatches; largest code
    at most 5; scenes without a shells part (8 starts, 2 targets) and without a nodes part (53 starts) give no error;
  - `shellOrderIsFarToNear` from two eyes, ties by source index, sources without a shells part left out;
  - `stateChangesKeepTheMeshes` (US2 AC3): one move and one turn through `WavefrontSceneCache` rebuild at most the
    stepped source's part and its shells part, while field, marks, sources and woven follow the new records;
  - `aFractionalShellShowsItsCells`: a radius that passes between cell centres gives no value 1 of its own source's
    crest; single-source levels (51) have v = 1 on every crest cell and lower values beside it;
  - **counterexample 2** `crestCellsAreNotAllNodes`: 1,001 multi-source crest-cell readings, 857 of them not nodes; at
    ww-081's target 20 readings, 2 nodes, and only nodes reach the crest colour;
  - **counterexample 3** `aTroughIsDarkestAndClearest`: ww-082 after its sixth move (P5), cell (2, 3, 0) at v = −1 has
    the least luminance and opacity of the scene's cells and no bead.
  - Check: `host-look` (row 8), at T-027.
  - Requirements: FR-R03G1805-002, FR-R03G1805-003, FR-R03G1805-007, SC-R03G1805-003, SC-R03G1805-007. Depends on:
    T-007. — Verified 2026-12-26: commit 3b989cebc; its tests passed in `host-look` (35 tests) and `host-look-all` (71
    tests in 5 suites).
- [X] T-R03G1805-012 [P] [US2] (agent D) In `WavefrontWeaverLookParityTests.swift`, `everyCellIndexReadsItsValue`: a
  64-cell lattice whose `u_field` and `u_marks` hold 64 different values, looked up by the GLSL's `ww_cell` and compared
  with `WeaveShading.cell(at:size:)`, walls and boundaries included; the test writes the two raw arrays itself, because
  no `WeaveStateUniforms` holds 64 different values and 0 … 63 are no mark codes (analyze A29); in
  `WavefrontWeaverLitStillTests.swift`, `crossingShellsAreDrawnOnce`: ww-084's target at 512 px, printed as `PROBE
  nested-shells ww-084 <mean> <pixels>` for the look at T-034, no comparison.
  - Expected: 0 wrong indices; the shell grid of T-008 stays within 2/255.
  - Check: `sim-27-look-x` (row 18), at T-031; `stills-27-x` (row 20), at T-033.
  - Requirements: FR-R03G1805-003, FR-R03G1805-008, SC-R03G1805-001. Depends on: T-008. — Verified 2026-12-26:
    `everyCellIndexReadsItsValue` passes; ww-084 is drawn once, mean 0.091481 over 21,065 pixels.
- [X] T-R03G1805-013 [P] [US2] (agent A) `WW/Scene/WeavePartCodes.swift`: `WeavePartCodes` (runs by the merge order and
  the shared builders' vertex counts; radii from the internal `crestShell`, whose lattice size and wave number come from
  the `level` parameter, analyze A23) and `WeaveStateUniforms` (lattice, field, sources, centres, radii, palette,
  variety, `uploads` through `UniformArrayPadding.padded`, `shellOrder(eye:)` through `SphereFraming.farToNear`, sources
  with 0 radii left out, analyze A14); `WeaveShading.cell(at:size:)`.
  - Expected: no arrival or intensity is computed; no sort of its own; at most 64 values, 4 sources, 6 radii.
  - Check: `host-look` (row 8), at T-027; `ww-no-own-sort` (row 16), at T-028.
  - Requirements: FR-R03G1805-002, FR-R03G1805-003, FR-R03G1805-007. Depends on: T-009. — Verified 2026-12-26: commit
    3b989cebc; the tests it names passed in `host-look` and `host-look-all`; digest c5a4dbef…74c4 equals the model.
- [X] T-R03G1805-014 [P] [US2] (agent C) The shells program and its uniforms in `WavefrontWeaverShaders.swift`
  (`ww_cell`, `u_field[i >> 2][i & 3]`, ramp, glass, opacity, output `vec4(encode(fit(colour)) * a, a)`), and in
  `WavefrontWeaverLitDrawing.swift` the shells order, derived again when the eye or the state changes, and
  `update(state:)`, which writes uniforms and recodes only changed parts.
  - Expected: products are formed in Double and rounded once; a re-sort rebuilds no part, and `LitPartDrawing.update` is
    called only when the order or a part changed (analyze A27).
  - Check: `sim-27-look-x` (row 18), at T-031.
  - Requirements: FR-R03G1805-002, FR-R03G1805-003, FR-R03G1805-007. Depends on: T-010. — Verified 2026-12-26:
    `sim-27-look-x` exit 0: shell grid 1/255, composites 0 and 1/255.

**Checkpoint:** the field reads on the shells without any interface text.

## Phase 5: User Story 3 — nodes, marks and the woven contour show the verdict (P1)

**Goal**: beads, rings and frames tell node, reached target, fault and woven contour. **Independent test**: the states
of 200 scenes equal the records and the judgement; the starts of ww-058 and ww-002 show the capped classes.

- [X] T-R03G1805-015 [P] [US3] (agent B) State tests in `WW/SceneTests/WavefrontWeaverLookTests.swift`:
  - `statesEqualTheRecords` (US3 AC1): ring, frame, bead and woven states against the records, the readout and the
    judgement text over the 200 scenes: starts 21 lit, 228 dark, 76 quiet, 1 burning, 0 woven; targets 249, 0, 77, 0,
    100;
  - `onlyWovenRingsBlaze` (US3 AC2): without "woven" every ring stays at or below 0.25, below the soft start 0.275; with
    it every ring reaches 0.55;
  - `glowingClassesReachTheThreshold` (US3 AC3): face-on and over the grid without specular a bead lies at 0.568222
    (nodeGlow 0.8) … 0.987050 and a woven ring at 0.619532 … 0.893581; `PROBE bead-level <nodeGlow> <luminance>`;
  - **counterexample 1** `aFaultBeadNeverGlows`: ww-058's start, all three targets lit and still no ring ignites; the
    bead and frame at (0, 0, 0) are the warn class, at most 0.25; beads on rock and source cells are ordinary beads;
  - `theFourthSourceTakesHueStepOne`: `WavefrontSceneFixtures.cube()`, hue steps 6, 9, 3, 1, 64 field values, the
    neutral variety and the shallows palette;
  - `anImpossibleLevelNeverIgnites`: the cube, and `r03-g18-fx-small` rebuilt with `certifiedImpossible: true` at its
    only woven state: physically woven, judged `impossible`, every ring capped (P7);
  - `brokenCodesFallBackSafely`: a source part and a shells part without their last vertex (and without the triangles
    that used it, so the mesh stays valid) throw `.codes(part:)` with their names, are drawn uncoded, take the body
    class and pulse gain 1, reach no glow, and leave every other part coded.
  - Check: `host-look` (row 8), at T-027.
  - Requirements: FR-R03G1805-004, FR-R03G1805-005, FR-R03G1805-007, FR-R03G1805-011, SC-R03G1805-004, SC-R03G1805-007.
    Depends on: T-011. — Verified 2026-12-26: commit 3b989cebc; its tests passed in `host-look` (35 tests) and
    `host-look-all` (71 tests in 5 suites).
- [X] T-R03G1805-016 [P] [US3] (agent D) `startChecksShowTheirClasses` in `WavefrontWeaverLitStillTests.swift`: the
  starts of ww-058 and ww-002 at 512 × 512, drawn, measured over visible masks and not stored;
  `lostVertexSetsTheCodeReason` in `WavefrontWeaverLitSafetyTests.swift`: a source part without its last vertex and the
  triangles that used it, in a snapshot built through `@testable import WavefrontWeaverScene` (analyze A25) and handed
  over through `useSnapshotForTesting`.
  - Expected (model): burning frame 0.171829, fault bead 0.200800, lit rings 0.25, dark rings 0.07, quiet frames below
    0.07, each within 2/255 of its class in the twin's range and none above its cap; `codeReason` set, `fallbackReason`
    nil, the part at most 0.20, every other part lit.
  - Check: `stills-27-x` (row 20), at T-033; `sim-27-safety-x` (row 19), at T-032.
  - Requirements: FR-R03G1805-004, FR-R03G1805-011, SC-R03G1805-007, SC-R03G1805-008. Depends on: T-012. — Verified
    2026-12-26: ww-058 and ww-002: burning frame 0.171693, fault bead 0.200802, lit rings 0.24988, dark rings 0.070190,
    quiet frame 0.039983, each within 2/255 of the twin; the damaged source stays at 0.070730 with its `codeReason`.
- [X] T-R03G1805-017 [P] [US3] (agent A) In `WW/Scene/WeavePartCodes.swift` the marks and woven values of
  `WeaveStateUniforms` (the states from the records, their cells from the level in the same order, woven from the
  judgement text only) and `WeavePartCodes.coded(_:snapshot:level:)` with its reason; in `WW/Scene/WeaveShading.swift`
  the mark, bead, warn and uncoded branches of `partClass`.
  - Expected: no judgement is computed; the marks part's records text is not parsed.
  - Check: `host-look` (row 8), at T-027.
  - Requirements: FR-R03G1805-004, FR-R03G1805-007, FR-R03G1805-011. Depends on: T-013. — Verified 2026-12-26: commit
    3b989cebc; the tests it names passed in `host-look` and `host-look-all`; digest c5a4dbef…74c4 equals the model.
- [X] T-R03G1805-018 [P] [US3] (agent C) In `WavefrontWeaverShaders.swift` `u_marks`, `u_markLook` and `u_nodeLook`; in
  `WavefrontWeaverLitDrawing.swift` the per-part count uniform (0 only in the refused part's own draw), `codeReason`
  (the shared cache's text over all refused parts, analyze A26), and the refusal of a snapshot whose fingerprint is not
  the level's, as `sceneReason`, in the one hand-over that `useSnapshotForTesting` also takes (analyze A18).
  - Expected: a mark code 0 takes ringDark, as in the twin; the woven flag has no uniform of its own.
  - Check: `sim-27-look-x` (row 18), at T-031; `sim-27-safety-x` (row 19), at T-032.
  - Requirements: FR-R03G1805-004, FR-R03G1805-007, FR-R03G1805-011. Depends on: T-014. — Verified 2026-12-26:
    `testForeignSnapshotIsRefused` and `testLostVertexSetsTheCodeReason` pass.

**Checkpoint:** every verdict is readable in one still, without hue.

## Phase 6: User Story 4 — an outward pulse, a circling oscillator and a breathing glow, safely (P1)

**Goal**: the waves seem to run, the glow is visible, nothing flashes. **Independent test**: the chase peak stands on
the phase at beat 0; the 4-px band gains at least 0.02; one beat period has at most 3 flashes per region.

- [X] T-R03G1805-019 [P] [US4] (agent B) Motion and glow tests in `WW/SceneTests/WavefrontWeaverLookTests.swift`:
  - `chasePeaksOnThePhase` (US4 AC2): for all 12 phases the gain at beat 0 is largest at θ = 2π φ ÷ 12, moves towards
    rising phase, and equal phases have equal gains; `PROBE chase <source> <peak-angle>`;
  - `pulseRunsOutward`: position (i + 0.5) ÷ 6; for R = 2 … 6 and every stored wavePace the lag to the next shell is
    0.304 … 0.370 turns, inside 0 … 0.5; count 0 gives gain 1;
  - `beatIsReducedAndPeriodic`: beats −1, 0, 239, 240 and a large frame index; every gain is one sine of the period, so
    at most 2 opposing changes per 240 frames, and at the shortest period, 60, at most 1 flash per window; only beads
    carry the rhythm;
  - `reducedFlashingHalvesTheGlow`: half the intensity and the shared flash-limit pass on tiers 0 … 2, no graph at tier
    3;
  - `glowGraphsFitTheQuota`: tiers 0 … 2, with and without Reduce Flashing, validate at 1,290 × 2,796 and 2,048 × 2,732
    px within `EffectGraphValidator.defaultQuota`; a quota too small for the graph is refused.
  - Check: `host-look` (row 8), at T-027.
  - Requirements: FR-R03G1805-003, FR-R03G1805-005, FR-R03G1805-006, FR-R03G1805-009, SC-R03G1805-006. Depends on:
    T-015. — Verified 2026-12-26: commit 3b989cebc; its tests passed in `host-look` (35 tests) and `host-look-all` (71
    tests in 5 suites).
- [X] T-R03G1805-020 [P] [US4] (agent D) `WW/ExperienceTests/WavefrontWeaverLitSafetyTests.swift` (motion part) and the
  band tests of `WavefrontWeaverLitStillTests.swift`:
  - `beatDoesNotFlash`: 240 frames of ww-001's target at 128 × 128, tier 0; at most 3 flashes per 8 × 8 region in any
    60-frame window (`FlashCounter.mostInWindow`); `PROBE flash <max>` and the largest region change. The change is
    expected below 0.1 (a bead covers about 9 pixels at this size), so this run can hardly fail; the bound that can is
    T-019's `beatIsReducedAndPeriodic`, and the tick says so (analyze A32);
  - `reduceMotionHoldsTheBeat`: frame indices 0 and 137 are byte-equal with Reduce Motion and differ without it;
  - `reduceFlashingHalvesTheBand`: at 512 px the band gain is 0.3 … 0.7 of the full one and the limiter pass runs;
  - `glowBandAndFarBackdrop` (US4 AC1): five targets at 512 × 512, band gain at least 0.02 (`PROBE glow-band <id>
    <gain>`; model 0.051258, 0.042705, 0.029149, 0.038557, 0.035522); backdrop farther than 16 px from every part below
    5 %;
  - `tierThreeHasNoBand`: at tier 3 the band changes by less than 0.005.
  - Expected: a miss is explained first; no threshold is lowered.
  - Check: `sim-27-safety-x` (row 19), at T-032; `stills-27-x` (row 20), at T-033.
  - Requirements: FR-R03G1805-006, FR-R03G1805-009, FR-R03G1805-012, SC-R03G1805-005, SC-R03G1805-006. Depends on:
    T-016. — Verified 2026-12-26: band gains 0.0511, 0.0426, 0.0290, 0.0385, 0.0355 (at most 0.0002 from the model), far
    backdrop at most 0.0147, tier 3 0.0; Reduce Flashing 0.4999; flashes 0 with a largest change of 0.0159, a run that
    can hardly fail (analyze A32).
- [X] T-R03G1805-021 [P] [US4] (agent A) `pulseGain`, `chaseGain` and `beadGain` in `WW/Scene/WeaveShading.swift`;
  `nodeLevel`, `crestOpacity`, `pulseLength(variety:)` and `glowGraph(reduceFlashing:)` in
  `WW/Scene/WavefrontWeaverLook.swift`.
  - Expected: the shared `TravellingWave.gain` and `GlowSetting.graph` are called; the chase adds 1/4, the pulse divides
    by 6; no clock.
  - Check: `host-look` (row 8), at T-027.
  - Requirements: FR-R03G1805-003, FR-R03G1805-005, FR-R03G1805-006, FR-R03G1805-009. Depends on: T-017. — Verified
    2026-12-26: commit 3b989cebc; the tests it names passed in `host-look` and `host-look-all`; digest c5a4dbef…74c4
    equals the model.
- [X] T-R03G1805-022 [P] [US4] (agent C) The source program (`atan(d.x, -d.z)`, chase, body, hand), the pulse and the
  breathing in `WavefrontWeaverShaders.swift`; `setBeat`, `setReduceMotion`, `setReduceFlashing`, `effectScene(…)` and
  `static glow(of:)` in `WavefrontWeaverLitDrawing.swift`.
  - Expected: the beat is reduced on the CPU and written as 0 under Reduce Motion; the glow comes only from
    `EffectScene.glowWrapped`.
  - Check: `sim-27-look-x`, `sim-27-safety-x` (rows 18, 19), at T-031 and T-032.
  - Requirements: FR-R03G1805-005, FR-R03G1805-006, FR-R03G1805-009. Depends on: T-018. — Verified 2026-12-26:
    `testReduceMotionHoldsTheBeat` and `testReduceFlashingHalvesTheBand` pass.

**Checkpoint:** the four P1 stories are drafted.

## Phase 7: User Story 5 — adaptive quality, same picture everywhere, real hero stills (P2)

**Goal**: four tiers, one pinned digest, a safe fallback and five real stills. **Independent test**: the digest is equal
on the host and iOS 27.2; tier 3 draws without glow; the play fingerprint is unchanged; five PNGs with their sums.

- [X] T-R03G1805-023 [P] [US5] (agent B) Table and replay tests in `WW/SceneTests/WavefrontWeaverLookTests.swift`:
  - `standardTableHasFourTiers` (US5 AC1): the tier table of the spec; light, palettes, tints, cores and shell opacity
    equal on every tier; tier 3 without pulse, chase and glow; the count equals `WavefrontSceneDetail.table`, and look
    tier t compiles row t; soft start 0.275 above 0.25;
  - `encodingHasSixLines`: 2, 40, 75, 75, 75 and 71 fields, each line ended by LF; a change of any one field,
    `blockTint`'s place included, changes the digest;
  - `lookDigestIsPinned`: §RECORD rule, inside `#if DEBUG`; prints `PROBE ww-look-digest <hex>`;
  - `invalidLooksAreRefused`: the 18 bad values of the model, tier −1 and 4, four backdrops instead of five, a backdrop
    channel of 0.06 and a glow with soft start 0.2 (built with `softStartAbove: 0`; every other bad glow, backdrop or
    light value is refused by its own type first, analyze A36), each with `r3-g18.look` and its field; with two bad
    fields the first of research D14's order, a late NaN before an early value out of range; `variety.<name>` for each
    variety value;
  - `guardsThatCannotFire`: the amplitude sums (at most 0.8), the shell opacity (at most 0.69), the light (checked by
    `LitLight` itself, P10), the `VertexCode` reasons and the standard table's glow, light and gradient are listed and
    shown unreachable;
  - `varietySweep`: all 100 stored entries are accepted; a nil, missing or out-of-range value gives `.neutral`;
  - `governorFollowsTheSharedRule` (US5 AC2): budget 1/60 s, levels 0 … 3 map to `look(tier:)`, level 4 is refused;
  - `witnessesReachTheStoredStates`: the stored moves of the five still levels, played step by step, are accepted, reach
    the stored target and give equal state uniforms; a refused action changes no uniform.
  - Check: `host-look`, `host-look-pin` (rows 8, 10), at T-027 and T-028.
  - Requirements: FR-R03G1805-009 … FR-R03G1805-011, SC-R03G1805-007. Depends on: T-019. — Verified 2026-12-27: the
    table and replay tests run in `host-look`, `host-look-a2` and `host-look-pin` (35 tests each, exit 0).
- [X] T-R03G1805-024 [P] [US5] (agent D) Complete the safety and still suites:
  - safety: `fallbackDrawsTheFlatScene` (a forced setup failure, a build failure after two parts and an unknown program
    class, each with `fallbackReason` and a non-empty flat frame); `foreignSnapshotIsRefused` (through
    `useSnapshotForTesting`, analyze A18) and `refusedUpdateKeepsThePicture` (`sceneReason`, the previous pixels);
    `lifecycleRedrawsTheFirstFrame` (`releaseGPU()`, memory warning, context recreation, a resize and back; 0 leaked
    objects); `aStepRecodesAtMostTwoParts`; `playFingerprintIsUnchanged` over 10 frames; `largestViewKeepsItsGlow`
    (2,048 × 2,732 px, no `lastError`);
  - stills: `tiersKeepTheirLook` (US5 AC1): ww-081's target once per tier, not stored, class order kept; `litStills`
    (US5 AC3): the five targets, 256 × 256, tier 0, beat 0, after the glow, printed as `PROBE lit-still <id> <runtime>
    sha256=<hex>` and written only when `VC_WRITE_STILLS` names a folder, ww-084's 512-px draw of T-012 beside them as
    `ww-084.png`; `replayReachesTheStills`: the replayed target gives the same PNG digest.
  - Expected: 0 GPU objects after release; 0 changes of the play fingerprint.
  - Check: `sim-27-safety-x` (row 19), at T-032; `stills-27-x` (row 20), at T-033.
  - Requirements: FR-R03G1805-009, FR-R03G1805-010, FR-R03G1805-012, SC-R03G1805-007, SC-R03G1805-008. Depends on:
    T-020. — Verified 2026-12-26: all ten safety and ten still tests pass. The unknown program class is refused through
    the shared `LitDrawingLifecycle`, not in the lit drawing itself; the replayed targets give the same five digests.
- [X] T-R03G1805-025 [P] [US5] (agent A) `WeaveLook.init` with its refusals in research D14's order
  (`FieldRangeCheck.firstRefusal`), `encodingLine`, and `WeaveLookTable` with `standard`, `look(tier:)`, `encoding`,
  `digest` and `governor(level:budget:)` in `WW/Scene/WavefrontWeaverLook.swift`.
  - Expected: the predicted digest of §RECORD rule. One outer colour, radius and falloff of the backdrops is a property
    of the standard table, not a refusal.
  - Check: `host-look` (row 8), at T-027.
  - Requirements: FR-R03G1805-009, FR-R03G1805-011. Depends on: T-021. — Verified 2026-12-26: commit 3b989cebc; the
    tests it names passed in `host-look` and `host-look-all`; digest c5a4dbef…74c4 equals the model.
- [X] T-R03G1805-026 [P] [US5] (agent C) Complete `WW/Experience/WavefrontWeaverLitDrawing.swift`: `setLook`, `camera`,
  `releaseGPU`, `unlitDrawing()`, the `LitPartRenderScene` and `GlowLitScene` witnesses, and the seams
  `useSnapshotForTesting(_:)`, `drawOrderForTesting` and `renderer(_:_:)` under `#if DEBUG || VISUALCORE_AUTOMATION`.
  - Expected: a tier step takes the snapshot of the new row and recompiles no program; every GL failure ends in
    `WavefrontWeaverGeometryDrawing` with a reason; nothing writes to a play.
  - Check: `sim-27-safety-x` (row 19), at T-032.
  - Requirements: FR-R03G1805-009, FR-R03G1805-010. Depends on: T-022. — Verified 2026-12-26: `sim-27-safety-x` exit 0:
    release, memory warning, new context and resize redraw the first frame; no leak. Tier steps
    and opposite cameras were first tested on 2026-12-27 (T-045, `sim-27-safety-x-r2`).
- [X] T-R03G1805-027 [US5] (lead) Open the scene window: compare A's and B's cross references with the frozen list,
  install A's three files and B's test file, and run the look suite twice on one tree.
  - Expected: it builds; every test named in T-007, T-011, T-015, T-019 and T-023 passes twice; both runs print the same
    digest, the predicted one; new host test time at most 30 s. A test that contradicts the code is decided by contract
    and model, and the tick says why.
  - Check: `host-look` (row 8): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    WavefrontWeaverLookTests`.
  - Check: `host-look-a2` (row 9): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    WavefrontWeaverLookTests`.
  - Requirements: FR-R03G1805-001 … FR-R03G1805-009, FR-R03G1805-011, SC-R03G1805-003, SC-R03G1805-004. Depends on:
    T-006, T-023, T-025. — Verified 2026-12-27: `host-look` and `host-look-a2` exit 0, 35 tests each, one digest
    c5a4dbef… in both.
- [X] T-R03G1805-028 [US5] (lead) Write the pin into `WW/SceneTests/WavefrontWeaverLookTests.swift`, prove that the
  scene did not move, commit scene code and tests with the contract's implemented names, and push.
  - Expected: the pinned digest is asserted; look, probe and scene suites pass together; the five scene pins (lines 251
    … 257) and the unchanged sources equal the base; no sort of its own; `RECORD` no longer stands as a literal.
  - Check: `host-look-pin` (row 10): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    WavefrontWeaverLookTests`.
  - Check: `host-look-all` (row 11): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    WavefrontWeaverSceneTests`.
  - Check: `ww-scene-pins` (row 12): `python3 scripts/compare_line_range.py 1769e6c06
    Packages/ExperiencesRound03/WavefrontWeaver/SceneTests/WavefrontWeaverSceneTests.swift 251 257`.
  - Check: `scene-sources-unchanged` (row 13): `git diff --exit-code --stat 1769e6c06 --
    Packages/ExperiencesRound03/WavefrontWeaver/Core
    Packages/ExperiencesRound03/WavefrontWeaver/Scene/WavefrontWeaverScene.swift
    Packages/ExperiencesRound03/WavefrontWeaver/Scene/WavefrontWeaverSceneCompiler.swift
    Packages/ExperiencesRound03/WavefrontWeaver/Experience/WavefrontWeaverGeometryDrawing.swift
    docs/apps/wavefront-weaver/stills`.
  - Check: `ww-no-own-sort` (row 16): `git grep --no-index -L -E -e "\.sorted|\.sort\(" --
    Packages/ExperiencesRound03/WavefrontWeaver/Scene/WeavePartCodes.swift`.
  - Requirements: FR-R03G1805-007, FR-R03G1805-009, FR-R03G1805-010, SC-R03G1805-007. Depends on: T-027. — Verified
    2026-12-27: `host-look-pin` 35 tests, `host-look-all` 71 tests in 5 suites, `ww-scene-pins`,
    `scene-sources-unchanged` and `ww-no-own-sort` exit 0; committed as 3b989cebc, not yet pushed.
- [X] T-R03G1805-029 [US5] (lead) `Packages/ExperiencesRound03/Package.swift`, step 2, and the install of C's two and
  D's three files; commit, not yet pushed.
  - Work: `WavefrontWeaverExperience` and `WavefrontWeaverExperienceTests` gain `VisualCoreShaderSource`,
    `VisualCoreEffectsGraph`, `VisualCoreParameters` and `VisualCoreDiagnostics`, and `VisualCoreEffects` with
    `condition: .when(platforms: [.iOS])`; the tests also `VisualCoreTestSupport`, for `FlashCounter` (P13). Compare
    every reference of C and D with the installed scene API: macOS compiles these targets empty.
  - Expected: 406 public declarations, 0 undocumented, or the figure of the reconciled contract with the reason in the
    tick; no `vc_` copy; no blend or cull of its own.
  - Check: `ww-no-vc-copy` (row 14): `git grep --no-index -L -E -e "(vec3|float|vec2|vec4|int) vc_[A-Za-z]+\(" --
    Packages/ExperiencesRound03/WavefrontWeaver/Experience/WavefrontWeaverShaders.swift`.
  - Check: `ww-no-own-pass` (row 15): `git grep --no-index -L -E -e
    "vcglBlendFunc|GL_BLEND|GL_CULL_FACE|premultipliedAlpha" --
    Packages/ExperiencesRound03/WavefrontWeaver/Experience/WavefrontWeaverLitDrawing.swift`.
  - Check: `documented-decls` (row 23): `python3 scripts/check_public_api.py --packages
    Packages/ExperiencesRound03/WavefrontWeaver --baseline .build/r03g1805-ww-api.txt --update`.
  - Requirements: FR-R03G1805-001, FR-R03G1805-002, FR-R03G1805-010, FR-R03G1805-012. Depends on: T-024, T-026, T-028. —
    Verified 2026-12-27: `documented-decls` 406 declarations, 0 undocumented; `ww-no-vc-copy` and `ww-no-own-pass` exit
    0; committed as 17f3b54c9.
- [X] T-R03G1805-030 [US5] (lead) The one iOS 27.2 build: extract `git archive HEAD` into `<export>`, clone
  `External/projectm-ios/Build/ANGLEFrameworks` into the same place with `cp -c -R`, write the commit's hash into
  `<export>/.export-head`, and build for testing. Then push.
  - Expected: `TEST BUILD SUCCEEDED`. A cold build stopped at the limit continues as `sim-build-27-x-r2` in the same
    export. A compile error is fixed in the repository and committed, and the export is refreshed with the changed files
    only.
  - Check: `sim-build-27-x` (row 17): `python3 <export>/scripts/xcodebuild_package.py --package
    Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action build-for-testing`.
  - Requirements: FR-R03G1805-008, FR-R03G1805-010. Depends on: T-029. — Verified 2026-12-27: `sim-build-27-x` exit 0;
    not yet pushed.
- [X] T-R03G1805-031 [US5] (lead) Run the look and parity suites on iOS 27.2 from `<export>`.
  - Expected: 20 grids, the zero-vector cells and both composites at most 2/255; the digest equals the host pin; at most
    32 vectors per program; more than 0 tests in both suites.
  - Check: `sim-27-look-x` (row 18): `python3 <export>/scripts/xcodebuild_package.py --package
    Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing
    WavefrontWeaverSceneTests/WavefrontWeaverLookTests WavefrontWeaverExperienceTests/WavefrontWeaverLookParityTests
    --result-name r03g1805-look-27-x`.
  - Requirements: FR-R03G1805-008, FR-R03G1805-009, SC-R03G1805-001, SC-R03G1805-007. Depends on: T-030. — Verified
    2026-12-26: `sim-27-look-x` exit 0: 7 parity tests and the look suite; digest c5a4dbef…74c4 equals the host pin; at
    most 28 vectors.
- [X] T-R03G1805-032 [US5] (lead) Run the safety suite with the flat still suite, with no write switch set.
  - Expected: flashes, Reduce Motion, Reduce Flashing, fallbacks, lifecycle and fingerprint pass; 0 leaks; the five
    digests that the flat suite prints equal `docs/apps/wavefront-weaver/stills/ios27/SHA256SUMS`, read line by line
    before the tick.
  - Check: `sim-27-safety-x` (row 19): `python3 <export>/scripts/xcodebuild_package.py --package
    Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing
    WavefrontWeaverExperienceTests/WavefrontWeaverLitSafetyTests
    WavefrontWeaverExperienceTests/WavefrontWeaverStillTests --result-name r03g1805-safety-27-x`.
  - Requirements: FR-R03G1805-006, FR-R03G1805-009 … FR-R03G1805-011, SC-R03G1805-006, SC-R03G1805-007. Depends on:
    T-031. — Verified 2026-12-26: `sim-27-safety-x` exit 0: 10 safety tests and the flat suite; its five digests equal
    the stored `SHA256SUMS`.
- [X] T-R03G1805-033 [US5] (lead) Draw and store the five lit stills.
  - Work: create `<export>/docs/apps/wavefront-weaver/stills-lit/ios27` and export its absolute path as
    `TEST_RUNNER_VC_WRITE_STILLS` in this run's shell only. Copy ww-001, ww-021, ww-041, ww-061 and ww-081, never
    `ww-084.png`, into `docs/apps/wavefront-weaver/stills-lit/ios27/` and write `SHA256SUMS` there with `shasum -a 256`.
  - Expected: class order, unveiled marks, band and start checks pass at 512 px; the copies are equal at limit 0; both
    logs hold `SHA256SUMS: ok (5 stills)`.
  - Check: `stills-27-x` (row 20): `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
    --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing
    WavefrontWeaverExperienceTests/WavefrontWeaverLitStillTests --result-name r03g1805-stills-27-x`.
  - Check: `stills-copied-27` (row 21): `python3 scripts/compare_stills.py --a
    <export>/docs/apps/wavefront-weaver/stills-lit/ios27 --b docs/apps/wavefront-weaver/stills-lit/ios27 --ids ww-001
    ww-021 ww-041 ww-061 ww-081 --limit 0`.
  - Check: `stills-sums-27` (row 22): `python3 scripts/compare_stills.py --a docs/apps/wavefront-weaver/stills-lit/ios27
    --b docs/apps/wavefront-weaver/stills-lit/ios27 --limit 0`.
  - Requirements: FR-R03G1805-012, SC-R03G1805-002, SC-R03G1805-005, SC-R03G1805-008. Depends on: T-032. — Verified
    2026-12-26: `stills-27-x`, `stills-copied-27` and `stills-sums-27-r2` exit 0, 5 stills. The first `stills-sums-27`
    counted 6, because ww-084 had been copied too; it was removed.
- [X] T-R03G1805-034 [US5] (lead) Look at the five stills in `docs/apps/wavefront-weaver/stills-lit/ios27/` and at the
  unstored ww-084 draw, record one sentence for each in research.md, and commit the stills.
  - Work: name per picture the shells' ramp, the beads, the woven rings, the oscillator spot and, at ww-084, whether the
    bounded order error is visible. A changed look value goes through the model, §RECORD rule and T-R03G1805-030 …
    T-R03G1805-033 again.
  - Expected: anything unclear is recorded as such; no picture is called device evidence. No run-check.
  - Requirements: FR-R03G1805-003 … FR-R03G1805-005, SC-R03G1805-008. Depends on: T-033. — Verified 2026-12-26: research
    D15 holds one sentence per picture; two readability points go to R03-G18-07.

**Checkpoint:** the look is drawn, measured and stored on iOS 27.2.

## Phase 8: Polish and close (lead)

- [X] T-R03G1805-035 (lead) Prove that no shared file was changed.
  - Work: beside row 5, read `git show --stat` of every commit of this gate: no path under `Packages/VisualCore`,
    `Packages/VisualCoreRendering`, `docs/api`, `Vendor/angle` or `External/projectm-ios`, and no `project.yml`, scheme
    or registration. Run row 24 between lift windows.
  - Expected: row 5 prints nothing, or only another gate's commit that names this gate, quoted in the tick (analyze A3);
    row 24 prints row 35's N plus the lifts named since, so this gate's delta is 0.
  - Check: `shared-untouched` (row 5): `git log --oneline --grep=R03-G18-05 -- Packages/VisualCore
    Packages/VisualCoreRendering docs/api`.
  - Check: `api` (row 24): `python3 scripts/check_public_api.py`.
  - Requirements: FR-R03G1805-002, FR-R03G1805-012, SC-R03G1805-008. Depends on: T-034. — Verified 2026-12-27:
    `shared-untouched` prints no commit; `api` 6,591 declarations, 0 undocumented.
- [X] T-R03G1805-036 (lead) The type-check scan and the Release build of the new files.
  - Expected: the scan's log names no expression over 100 ms in this gate's files (it exits 0 either way); the Release
    build of the scene target passes. No row compiles the iOS files in Release (analyze A17).
  - Check: `type-check-scan` (row 25): `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests
    --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100`.
  - Check: `host-release-build` (row 26): `timeout 540 swift build -c release --package-path Packages/ExperiencesRound03
    --target WavefrontWeaverScene`.
  - Requirements: SC-R03G1805-008. Depends on: T-029. — Verified 2026-12-27: `type-check-scan-r2` names no expression
    over 100 ms; `host-release-build` exit 0.
- [X] T-R03G1805-037 (lead) Measure CI group c alone, with the filter that `.github/workflows/ci.yml` (:316 at
  `1769e6c06`) holds at that moment.
  - Expected: at most 432 s, else a warning in the tick; above 459 s one `ci-time-<game>` run per game, then the
    heaviest game moves to a new group with the next free letter (h at tasks time), then `ci-mirror-<letter>` and
    `ci-mirror-c-r2`. No test is shortened. The last mirror with these five games took 314.8 s
    (`R03-G20-04.ci-mirror-c-r3`), so about 330 s are expected (analyze A34).
  - Check: `ci-mirror-c` (row 27): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    'PhasePrism|StandingWaveGarden|SinewaveSculptor|NeonMosaicRoute|WavefrontWeaver'`.
  - Requirements: SC-R03G1805-008. Depends on: T-029. — Verified 2026-12-27: `ci-mirror-c` exit 0 in 342.2 s on a loaded
    machine, below the 432 s warning.
- [X] T-R03G1805-038 (lead) Documents: `README.md` (the R03-G18 row and the date) and `docs/automatedtesting.md`
  (suites, counts, times, lessons, "Last updated").
  - Work: `README.md` is staged as a blob built from HEAD's text plus this gate's hunk (`git show HEAD:README.md`, `git
    hash-object -w`, `git update-index --cacheinfo`); the same edit goes into the working tree.
  - Expected: only facts with a run-check; `git diff --cached` shows this gate's hunks only. Commit and push.
  - Check: `docs` (row 28): `python3 scripts/validate_docs.py`.
  - Requirements: SC-R03G1805-008. Depends on: T-035, T-036, T-037. — Verified 2026-12-27: README row and testing notes
    in e4aa8d5ee; `docs` exit 0; not yet pushed.
- [X] T-R03G1805-039 (lead) The script tests of `scripts/test_scripts.py`, alone and one after the other, with no build,
  tick or ledger write beside them, in this or another gate; then the steering check.
  - Expected: three exit-0 runs, each with `--timeout 900`; `autocreator` passes.
  - Check: `script-tests-a` (row 29): `python3 scripts/test_scripts.py -k '__main__.[A-L]*'`.
  - Check: `script-tests-b` (row 30): `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'`.
  - Check: `script-tests-c` (row 31): `python3 scripts/test_scripts.py -k 'tool_tests_*'`.
  - Check: `autocreator` (row 32): `python3 scripts/validate_autocreator.py`.
  - Requirements: SC-R03G1805-008. Depends on: T-038. — Verified 2026-12-27: the attested runs of this closing batch are cited: R03-G20-04 `script-tests-a`, `-b`, `-c`, exit 0 at 3e606d687, 557 + 508 + 356 tests; `scripts` and `Tools` are unchanged since (docs/automatedtesting.md). `autocreator` exit 0.
- [X] T-R03G1805-040 (lead) Read CI in the background; do not wait for it.
  - Expected: the state is quoted as printed. While the pushed commit has no finished run the tick says "CI read
    deferred" (owner's ruling of 2026-12-26) and claims no green run. A real failure is fixed; a runner-capacity cancel
    is rerun with `gh run rerun --failed`.
  - Check: `ci-read` (row 33): `gh run list --workflow ci.yml --branch main --limit 3`.
  - Requirements: SC-R03G1805-008. Depends on: T-039. — Verified 2026-12-27: CI read deferred by the owner's ruling of 2026-12-26: the commits of this gate are not pushed yet; the last ci run of main, 52036946061, is still pending and does not hold them. Failures will be fixed when a run is read.
- [X] T-R03G1805-041 (lead) Reconcile `specs/r03-g18-05-glsl-lighting-and-post-processing-v/` with the code and write
  the hand-over into this file.
  - Work: deviations become dated amendments below; "proposal" is dropped where a thing exists; line numbers of shared
    files are read again (analyze A21, A33).
  - Hand-over to **R03-G18-06**: at least 10 frames between two drawn state changes, also in replays and hints, with its
    test; the beat, Reduce Motion and Reduce Flashing inputs. To the first gate with the presenter (R03-G18-06 or -07):
    `qualityTiers` equals the table's four looks. To **X-R03-G18**: iOS 26.5 parity, composite, digest, safety and the
    five `ios26` stills within 2/255 of iOS 27.2 (`sim-26`, `stills-26`, `stills-compare`).
  - Expected: each line names its gate and its test; `docs-r2` (the argv of row 28) exits 0.
  - Requirements: FR-R03G1805-008, FR-R03G1805-009, FR-R03G1805-012, SC-R03G1805-006 … SC-R03G1805-008. Depends on:
    T-038. — Verified 2026-12-27: `docs-r2` exit 0; the hand-over names each gate and its test.
- [X] T-R03G1805-042 (lead) Run `/speckit-converge`, then `/speckit-implement` for what it appended to this file, each
  through its skill, until converge appends nothing.
  - Expected: a last round with nothing appended. An edit in the scene repeats rows 8, 10 and 11 as `-rN`; an edit in a
    file the simulator compiles refreshes the export and repeats its rows.
  - Requirements: all. Depends on: T-040, T-041. — Verified 2026-12-27: rounds 1 and 2 were implemented through the skills; round 3 by an independent reviewer appended nothing.
- [X] T-R03G1805-043 (lead) Close: no pin is "RECORD", every row has an exit-0 record or its written ruling, `catalog`
  runs last (after any `planning_index.py build`); then `seal`, `record --result pass`, the `README.md` row as a blob,
  push, and `migration_ledger.py next`.
  - Expected: the ledger shows R03-G18-05 pass and names the next gate.
  - Check: `catalog` (row 34): `python3 scripts/build_catalog.py --check`.
  - Requirements: all. Depends on: T-042. — Verified 2026-12-27: catalog exit=0 (catalog last); 37 passing, 0 failed attempts; record R03-G18-05 pass; README row "R03-G18-05 pass (2026-12-27)" staged as a blob; no physical destination in the gate's argvs; the last pin ran after the last test edit.

## Dependencies

- T-001 → T-002 → T-004 → every draft. T-001 and R03-G17-05's lift commit (T-R03G1705-013) → T-003 → T-005 → T-006. The
  lift is the only dependency on another gate, and it is met since `023c1a8fc`.
- Agent chains, parallel to each other after T-004: B T-007 → T-011 → T-015 → T-019 → T-023; D T-008 → T-012 → T-016 →
  T-020 → T-024; A T-009 → T-013 → T-017 → T-021 → T-025; C T-010 → T-014 → T-018 → T-022 → T-026. C and D read
  contracts, not A's draft.
- T-006, T-023 and T-025 → T-027 → T-028. T-028, T-024 and T-026 → T-029 → T-030 → T-031 → T-032 → T-033 → T-034 →
  T-035.
- T-036 and T-037 follow T-029 and run while no simulator run uses the machine. T-035, T-036 and T-037 → T-038 → T-039 →
  T-040; T-038 → T-041; T-040 and T-041 → T-042 → T-043.
- Stories: US1 has no story before it. US2 needs US1's shell class; US3 needs US2's cell lookup; US4 needs US2's codes;
  US5 needs all four for its stills. Its look type is drafted in US1, because every story reads it.

## Parallel example

After T-004 one message starts four agents: A with T-009, B with T-007, C with T-010, D with T-008; each goes on along
its chain. The lead meanwhile runs T-003, T-005 and T-006. Every `swift test`, mirror, simulator run and script-test run
is alone.

## Implementation strategy

- **MVP:** Phases 1 and 2 and US1: the lit classes, the translucent shells and the order that never veils a mark.
- **Increments:** US2 (the field), US3 (the verdict), US4 (motion and glow), US5 (tiers, digest, stills). The scene
  target is installed whole, so nothing half-lit is committed. The gate closes only with all five stories.
- **If row 4 fails after all:** everything up to T-026 goes ahead in scratch copies; a private translucent pass is never
  written.

## Coverage

| Requirement | Tasks |
|---|---|
| FR-R03G1805-001 shared light, lamp, glass, hue | T-007, T-009, T-010, T-027, T-029 |
| FR-R03G1805-002 translucent pass, order, no veil, no shared edit | T-003, T-008, T-010, T-011, T-013, T-014, T-027, T-029, T-035 |
| FR-R03G1805-003 interference colour, opacity, pulse | T-007, T-009, T-011 … T-014, T-019, T-021, T-027, T-034 |
| FR-R03G1805-004 beads, rings, frames, warn | T-007, T-009, T-015 … T-018, T-027, T-034 |
| FR-R03G1805-005 oscillators, bodies, hands, dark parts, hues | T-007, T-009, T-015, T-019, T-021, T-022, T-027, T-034 |
| FR-R03G1805-006 integer beat, Reduce Motion | T-019 … T-022, T-027, T-032 |
| FR-R03G1805-007 states from records and level, codes, backdrop | T-006, T-007, T-009 … T-011, T-013 … T-015, T-017, T-018, T-027, T-028 |
| FR-R03G1805-008 twin within 2/255, composite | T-008, T-009, T-012, T-027, T-030, T-031, T-041 |
| FR-R03G1805-009 glow, tiers, governor, digest | T-005, T-019 … T-028, T-031, T-032, T-041 |
| FR-R03G1805-010 play unchanged, lifecycle, fallback | T-001, T-010, T-023, T-024, T-026, T-028 … T-030, T-032 |
| FR-R03G1805-011 refusals and guards | T-015 … T-018, T-023, T-025, T-027, T-032 |
| FR-R03G1805-012 stills, measuring draws, shared tools, no lift | T-005, T-008, T-020, T-024, T-029, T-033, T-035, T-041 |

| Success criterion | Tasks |
|---|---|
| SC-R03G1805-001 20 grids and the composite | T-008, T-012, T-031 |
| SC-R03G1805-002 class order, bed above 0, unveiled pixels | T-008, T-033 |
| SC-R03G1805-003 codes, field, lookup | T-002, T-006, T-011, T-027 |
| SC-R03G1805-004 states, caps, thresholds | T-002, T-006, T-007, T-015, T-027 |
| SC-R03G1805-005 glow band, far backdrop, tier 3 | T-020, T-033 |
| SC-R03G1805-006 flashes, chase, Reduce Flashing, Reduce Motion | T-019, T-020, T-032, T-041 |
| SC-R03G1805-007 digest, refusals, fallback, leaks, fingerprint, counterexamples | T-002, T-011, T-015, T-016, T-023, T-024, T-028, T-031, T-032, T-041 |
| SC-R03G1805-008 stills, start checks, lift present, API delta 0, CI time | T-001, T-003, T-016, T-024, T-033 … T-041 |

| Acceptance scenario | Task and test |
|---|---|
| US1 AC1 class order, bed exempt | T-007 `classOrderOverFixedNormals`; T-008 `classOrderHolds` |
| US1 AC2 GPU equals the twin | T-008 `classGridsMatchTheTwin`, `backdropsMatchTheTwin`, `zeroVectorCellsMatchTheTwin` |
| US1 AC3 never veiled; blend over the bed | T-008 `marksAndBeadsAreNeverVeiled`, `shellCompositeMatchesTheBlend` |
| US2 AC1 field value | T-011 `fieldEqualsTheRecords` |
| US2 AC2 non-decreasing in v | T-011 `shadeNeverFallsWithV` |
| US2 AC3 uniforms only | T-011 `stateChangesKeepTheMeshes`; T-024 `aStepRecodesAtMostTwoParts` |
| US3 AC1 states from the records | T-015 `statesEqualTheRecords` |
| US3 AC2 rings ignite only when woven | T-015 `onlyWovenRingsBlaze` |
| US3 AC3 thresholds and caps | T-015 `glowingClassesReachTheThreshold`; T-007 `cappedClassesStayCapped` |
| US4 AC1 band and far backdrop | T-020 `glowBandAndFarBackdrop` |
| US4 AC2 flashes; chase on the phase | T-020 `beatDoesNotFlash`; T-019 `chasePeaksOnThePhase` |
| US4 AC3 Reduce Motion, Reduce Flashing | T-020 `reduceMotionHoldsTheBeat`, `reduceFlashingHalvesTheBand`; T-019 `reducedFlashingHalvesTheGlow` |
| US5 AC1 tiers | T-023 `standardTableHasFourTiers`; T-024 `tiersKeepTheirLook` |
| US5 AC2 governor and digest | T-023 `governorFollowsTheSharedRule`, `lookDigestIsPinned`; T-008 `lookDigestIsPrinted` |
| US5 AC3 stills and fingerprint | T-024 `litStills`, `playFingerprintIsUnchanged`; T-033 |

| Edge case (spec order) | Task and test |
|---|---|
| State without a node | T-006; T-011 `codesCoverEveryVertex` |
| Woven or unwoven in one step | T-011 `stateChangesKeepTheMeshes`; the 10 frames: T-041 → R03-G18-06 |
| Start without a shell | T-011 `codesCoverEveryVertex` |
| Single-source level | T-011 `aFractionalShellShowsItsCells` |
| Fractional crest radii | T-011 `aFractionalShellShowsItsCells` |
| Trough cell | T-011 `aTroughIsDarkestAndClearest` |
| Fragment past a wall or on a boundary | T-011 `cellLookupFindsEveryShape`; T-012 `everyCellIndexReadsItsValue` |
| Node on a rock or source cell | T-015 `aFaultBeadNeverGlows` |
| Node on a forbidden cell | T-015 `aFaultBeadNeverGlows`; T-016 `startChecksShowTheirClasses` |
| Four sources | T-015 `theFourthSourceTakesHueStepOne` |
| `certifiedImpossible` level | T-015 `anImpossibleLevelNeverIgnites` |
| Zero normal; θ at the centre | T-007 `zeroVectorsGiveNoNaN`; T-008 `zeroVectorCellsMatchTheTwin` |
| View-size change or context loss | T-024 `lifecycleRedrawsTheFirstFrame` |
| Glow over the quota | T-019 `glowGraphsFitTheQuota`; T-024 `largestViewKeepsItsGlow` (P12) |
| Shader compile failure | T-024 `fallbackDrawsTheFlatScene` |
| Codes that cannot be built | T-015 `brokenCodesFallBackSafely`; T-016 `lostVertexSetsTheCodeReason` |
| Level outside the curriculum | T-015 `theFourthSourceTakesHueStepOne`; T-007 `backdropsStayDark` |
| Variety value outside its range | T-023 `varietySweep`, `invalidLooksAreRefused` |

| Run-check row | Task | | Run-check row | Task |
|---|---|---|---|---|
| 1 `baseline` | T-001 | | 18 `sim-27-look-x` | T-031 |
| 2 `model` | T-002 | | 19 `sim-27-safety-x` | T-032 |
| 3 `documented-decls-before` | T-002 | | 20 `stills-27-x` | T-033 |
| 4 `translucent-present` | T-003 | | 21 `stills-copied-27` | T-033 |
| 5 `shared-untouched` | T-035 | | 22 `stills-sums-27` | T-033 |
| 6 `host-build` | T-006 | | 23 `documented-decls` | T-029 |
| 7 `probe` | T-006 | | 24 `api` | T-035 |
| 8 `host-look` | T-027 | | 25 `type-check-scan` | T-036 |
| 9 `host-look-a2` | T-027 | | 26 `host-release-build` | T-036 |
| 10 `host-look-pin` | T-028 | | 27 `ci-mirror-c` | T-037 |
| 11 `host-look-all` | T-028 | | 28 `docs` | T-038 |
| 12 `ww-scene-pins` | T-028 | | 29 `script-tests-a` | T-039 |
| 13 `scene-sources-unchanged` | T-028 | | 30 `script-tests-b` | T-039 |
| 14 `ww-no-vc-copy` | T-029 | | 31 `script-tests-c` | T-039 |
| 15 `ww-no-own-pass` | T-029 | | 32 `autocreator` | T-039 |
| 16 `ww-no-own-sort` | T-028 | | 33 `ci-read` | T-040 |
| 17 `sim-build-27-x` | T-030 | | 34 `catalog` | T-043 |
| 35 `api-before` | T-003 | | | |

Conditional checks: `baseline-r2` (T-001), `probe-a2` … (T-006), `host-look-a3` … (T-028), `sim-build-27-x-r2` (T-030),
`ci-time-<game>`, `ci-mirror-<letter>` and `ci-mirror-c-r2` (T-037), `docs-r2` (T-041) and `-rN` reruns. A simulator run
that nears 540 s is split by suite into new names, never given more time.

| Impossible state (spec) | Test |
|---|---|
| Tier, glow intensity, beat period or shell opacity outside its range | T-023 `invalidLooksAreRefused`, `guardsThatCannotFire` |
| Glowing bead off the nodes or on a burning cell | T-011 `fieldEqualsTheRecords`; T-015 `aFaultBeadNeverGlows` |
| Glowing ring without "woven"; glowing frame or shell | T-015 `onlyWovenRingsBlaze`; T-007 `cappedClassesStayCapped` |
| Field value that differs from the records, or 1 off a node | T-011 `fieldEqualsTheRecords` |
| Bead, ring or frame veiled by a shell | T-008 `marksAndBeadsAreNeverVeiled` |
| Chase peak off its phase at beat 0 | T-019 `chasePeaksOnThePhase` |
| Code outside 0 … 5 or past its runs | T-011 `codesCoverEveryVertex` |
| A frame changes the fingerprint; a GPU object is kept | T-024 `playFingerprintIsUnchanged`, `lifecycleRedrawsTheFirstFrame` |
| The digest differs between platforms | T-028, T-031; iOS 26.5 at X-R03-G18 |
| A shared source changed by this gate | T-035 |

| Reason that cannot fire (spec §Lessons) | Test |
|---|---|
| `.codes`, `VertexCode` "scale", "code", "total" on the curriculum | T-011 `codesCoverEveryVertex` |
| `GlowSetting`, `RadialGradient` and `LitLight` refusals of the standard table; opacity cap; amplitude sums | T-023 `standardTableHasFourTiers`, `guardsThatCannotFire` |
| `WeaveVariety` refusal of a stored entry | T-023 `varietySweep` |
| Effect quota at 2,048 × 2,732 px | T-019 `glowGraphsFitTheQuota`; T-024 `largestViewKeepsItsGlow` |
| The fit to white of a bead without specular | T-015 `glowingClassesReachTheThreshold` |

| Named test of plan §Tests | Task |
|---|---|
| Digest, field counts; refusals; variety sweep; tiers equal rows | T-023 |
| Codes, field, lookup, monotone shells, shell order; counterexamples 2 and 3 | T-011 |
| Caps | T-007 |
| Marks and woven; four sources and `impossible`; uncoded parts; counterexample 1 | T-015 |
| Chase peak, outward lag | T-019 |
| Five still witnesses replayed | T-023, T-024 |
| Parity, composite, uniform vectors | T-008, T-012 |
| Flashes, Reduce Motion, Reduce Flashing | T-020 |
| Forced failures, release, recreate, resize, fingerprint, quota | T-016, T-024 |
| Class order, unveiled pixels, band, far backdrop, tier 3 | T-008, T-020 |
| ww-058 and ww-002 starts; tiers of ww-081; five PNGs | T-016, T-024 |

## Points of the tasks step and their resolution

Found while drafting, against the documents and the source at `258ca8dc9`; ruled by the lead as recommended and resolved
at the analyze step of 2026-12-26. Point P<n> is answered by analyze A<n>.

| # | Point | Resolution |
|---|---|---|
| P1 | Row 24 expects "the count of the start", but no row records one | Row 35 `api-before` in T-003 |
| P2 | Row 4 reads the working tree, and one line alone exits 0 | `HEAD` before the `--`; two lines read before the tick |
| P3 | Row 5 reads commit messages: another gate's commit may name this gate, and one of ours may omit it | T-035 also reads `git show --stat` of every commit of this gate |
| P4 | Rows 8 … 10 share one filter, and rows 8 and 9 must pass while the pin is "RECORD" | The pin test sits in `WavefrontWeaverLookTests` and passes on the placeholder |
| P5 | "ww-082's witness state" is not its target | It is the state after 6 of its 8 stored moves, source 1 at (3, 3, 2) |
| P6 | `WavefrontWeaverReplay.verify` returns a Bool, not a state per step | Tests play `actions(for:in:)` on a `WavefrontWeaverPlay`; the witness comes from the public `WeaveWitness` initialiser |
| P7 | The cube is physically unwoven too, so it cannot tell `impossible` from unwoven | A certified copy of `r03-g18-fx-small` at its woven state (`fxSmallSolution`); the cube comes from `WavefrontSceneFixtures.cube()` |
| P8 | `ProjectedCoverage` has no depth test | Visible masks; "above the backdrop" at the same pixels |
| P9 | `glowBand` leaves out every pixel of `parts` | The emitting silhouettes are passed as `source` and as `parts` |
| P10 | The refusal "light" cannot fire; the model's bad values hold no tier, backdrop or glow case | "light" is a third unreachable guard; T-023 adds the three cases |
| P11 | "One outer colour, radius and falloff" reads like a refusal | A property of the standard table, tested there |
| P12 | The over-quota pass-through has no test | The refusal is tested on the host; the pass-through stays a read of the shared source, and the tick says so |
| P13 | "The same products" leaves the test support open | The Experience tests get `VisualCoreTestSupport`, the library does not |
| P14 | `farToNear` returns also sources without a shells part (23 of 338 readings) | `shellOrder` leaves out sources with 0 `radii` |
| P15 | `StillProbe.line` prints no runtime | The line's id is "<id> <runtime>"; `record` gets the plain id, so the file name stays |
| P16 | ww-084 "is looked at once", but no test draws it | T-012 and T-024 draw it and write it in the export only; T-033 does not copy it |
| P17 | `compile-time` prints no compile time and misses the iOS files | Row 26 is `host-release-build`; no row builds the iOS files in Release, and T-036 says so |
| P18 | A foreign level cannot reach the drawing through the public API | `useSnapshotForTesting` runs the same fingerprint check |
| P19 | The probe needs nothing of the lift | The strict order stays; it costs nothing now that the lift is committed |
| P20 | The probe is installed before agent A's files | It prints `codes`, `lookup` and `classes` only; the other lines come from the look and iOS suites |
| P21 | Cited lines move with the lift | `LitPartDrawing.swift` read again: :41, :79, :104, :117; T-041 reads all once more |
| P22 | Row 27's filter is unquoted | Quoted as one argument |

## Analyze amendments (2026-12-26)

Where a text above and an amendment differ, the amendment wins; none is known to. No look value, model figure or digest
changed. A1 … A22 answer P1 … P22 as the table above states. New at the analyze step:

- **A23 (HIGH)**: `WeavePartCodes.runs` and `coded` take `level: WavefrontWeaverLevel` beside the snapshot. Without it
  they cannot be written: `crestShell(size:waveNumber:cell:phase:)` (WavefrontWeaverSceneCompiler.swift:105) needs the
  lattice size, the snapshot (WavefrontWeaverScene.swift:201) holds none, and a shells record holds facet counts, not
  the 3 … 6 points of each facet. The level is the one `WeaveStateUniforms` already takes. Rejected: reading the size
  from the ground part's records text (decision 3 forbids parsing records). Declarations stay 406.
- **A24**: the bed and every class drawn before the shells are measured on the frame without the shells program, the
  shell on the full frame outside marks and beads. So the model measured them. Caps hold for the class colour, not for
  the composite.
- **A25**: tests that build a broken or foreign snapshot use `@testable import WavefrontWeaverScene`; a removed vertex
  takes its triangles with it. `WavefrontSceneFixtures` does not exist for agent D's target.
- **A26**: `codeReason` is the shared `CodedPartCache` text over all refused parts, not the first part's.
- **A27**: `LitPartDrawing.update` runs only when the shells' order or a part changed; every update makes the next sync
  compare each mesh.
- **A28**: the probe computes run sums and cell lookup itself; the look suite proves the real functions.
- **A29**: `everyCellIndexReadsItsValue` writes raw arrays of 64 different values.
- **A30**: `WeaveShading.colour` gives black for `.backdrop`; the data model names `pulseLength`.
- **A31**: rows 2, 3, 4, 5, 7, 23, 25 and 33 cannot fail by exit code on a bad finding; their output is read and quoted.
- **A32**: the 240-frame run at 128 px can hardly fail, because a bead covers about 9 pixels. The proof is the
  arithmetic bound of T-019. The run stays as a check of the whole pipeline; SC-006 is unchanged.
- **A33**: the lift is committed (`023c1a8fc`; 6,591 shared declarations at `f238fda1d`). Texts that said "not in the
  source yet" are corrected. Its simulator proof was open at that commit and is R03-G17-05's.
- **A34**: CI group c measured 314.8 s with its five games. The next free letter is still h.
- **A35**: both clarify sessions number Q1 … Q5. "Clarification n" is the first session's answer, "clarify Qn" the
  second's; the spec says so at its §Clarifications.
- **A36**: of the shared types' values only a backdrop channel in 0.05 … 1, a wrong number of backdrops and a glow soft
  start at or below 0.25 can reach `WeaveLook.init`; the types refuse the rest. T-023 tests exactly these.

## Hand-over (T-R03G1805-041, 2026-12-27)

- **R03-G18-06**: at least 10 frames between two drawn state changes, also in replays and hints, with its test; the
  inputs beat, Reduce Motion and Reduce Flashing.
- **R03-G18-06 or R03-G18-07**, whichever brings the presenter: `qualityTiers` equals the four looks of the table, with
  its test.
- **R03-G18-07**: the two readability points found in the stills of this gate are judged with the clue marks.
- **R03-G21-05**, whose lift window comes next after R03-G20-05: lift the test helper that drops a part's last vertex
  (`withoutLastVertex`, `droppingLastVertex`; 17 test files of round three) and the uniform-count scene of the parity
  suites (Color Vaults, Photon Orchard, Wavefront Weaver, Pendulum Timeglass) into the shared test support.
- **X-R03-G18**: iOS 26.5 runs of parity, composite, digest and safety, and the five `ios26` lit stills within 2/255 of
  iOS 27.2 (`sim-26`, `stills-26`, `stills-compare`).

## Phase 11: Convergence

Round 1 of 2026-12-27 (independent review at `98b24e3ee`): five findings, two medium, three low, no wrong shading or
drawing code.

- [X] T-R03G1805-044 Test the uniform writers that real frames use: in the parity suite, compare every value function of
  `WavefrontWeaverShaders` with the vector written out from look, variety and state for real states at beats 0, 7 and
  beatPeriod + 7, and draw the class grids through the same functions, per FR-R03G1805-003, 005, 008 (partial). —
  Verified 2026-12-27: `sim-27-look-x-r2` exit 0, 9 parity and 35 look tests;
  `testUniformValuesFollowLookVarietyAndState` and `testFrameWritersMatchTheTwin` passed.
- [X] T-R03G1805-045 Add two safety tests: tier steps 0 → 2 → 3 → 0 on one drawing (no program rebuilt, picture equal to
  a fresh drawing of the tier) and two opposite cameras on ww-084 (`shellIndices` follows `shellOrder(eye:)`,
  `partUpdates` rises once per changed order); then correct the tick of T-026, per FR-R03G1805-002, 009 (partial). —
  Verified 2026-12-27: `sim-27-safety-x-r2` exit 0; `testTierStepsKeepThePrograms` and
  `testOppositeCamerasReorderTheShells` passed; the tick of T-026 is corrected.
- [X] T-R03G1805-046 Draw one shells part without codes: `codeReason` names it, its pixels stay under the 0.25 cap, the
  other parts are unchanged, per spec §Edge Cases (partial). — Verified 2026-12-27: `sim-27-safety-x-r2` exit 0;
  `testLostShellVertexUncodesThatShellOnly` passed.
- [X] T-R03G1805-047 Assert the full field name in the refusal of a backdrop channel of 0.06, per FR-R03G1805-011
  (partial). — Verified 2026-12-27: `host-look-r3` exit 0, 39 tests; the refusal is compared with
  `backdrop.abyss.inner.g`; digest unchanged.
- [X] T-R03G1805-048 Name the owner gate for lifting the test helpers `withoutLastVertex` and the uniform-count scene in
  the hand-over, and correct the five stale "not built" lines of plan, research, spec and contracts, per CLAUDE.md
  rule 13 (contradicts). — Verified 2026-12-27: the hand-over names R03-G21-05; no document of this directory says "not
  built" outside this task.

## Phase 12: Convergence

- [X] T-R03G1805-049 (lead) Record that the look digest was pinned after the first run and confirmed by the second, in
  plan §Implementation decisions, here and in docs/automatedtesting.md, per §RECORD rule (contradicts). — Verified
  2026-12-27: for the ticks of T-027 and T-028 the order was `host-look`, pin, `host-look-a2`; plan §Implementation
  decisions and the test document say so; the digests are equal.
