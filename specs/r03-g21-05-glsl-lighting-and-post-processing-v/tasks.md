# Tasks: R03-G21-05 — Phase Garden: GLSL lighting and post-processing visual signature

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/look.md](contracts/look.md), [contracts/motion.md](contracts/motion.md),
[contracts/shaders.md](contracts/shaders.md), [quickstart.md](quickstart.md),
[checklists/look.md](checklists/look.md) (40 of 40; fixes F1 … F18 are in the documents; its five rulings bind here)

**Format**: `- [ ] T-R03G2105-NNN [P?] [USn?] (owner) title`, then Files, Work, Expected, Check, Requirements and
Depends on. `[P]` runs beside the other owners' open tasks, because it writes other files; `[USn]` names the user story
of spec.md; the owner is the lead or one agent A … D. `T-0NN` is short for `T-R03G2105-0NN`.

**No device and no owner tasks.** Frame time, thermal behaviour, memory and the look on D1 → D2 → D3 belong to the
device campaign after ImplementationLock-100 (`guard-device`; D3 is never updated from iPadOS 26.5). No argv here names
a physical destination, and no simulator figure is a device figure. Every iOS 26.5 run of this look is X-R03-G21's.

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G21-05 --name <name> --timeout 540 --
  <argv>`; the three script-test runs take `--timeout 900`. "Row n" is a row of plan.md §Run-checks. Each task writes
  its argv out.
  - Argument lists only: no shell wrapper, pipe, redirection or inline script. Relative paths only. A new name for
    every run.
  - Quotes around an argument are for the shell. The `|` in a quoted value is alternation inside one argument.
  - A rerun takes the next free `-rN`; a third digest run is `host-look-a3`; a probe rerun is `probe-a2`. Planned
    names are `host-build-r2`, `ghost-present-r2` and `baseline-r2`, so their reruns start at `-r3`. A failed record
    stays. A rerun of rows 23 … 25 gives `--result-name` the same suffix, because an existing bundle stops the run.
  - The write switch `TEST_RUNNER_VC_WRITE_STILLS` lives in the shell environment of row 25 alone, never in an argv.
- **Exit 0 is not enough.** Rows 4, 5, 7, 9 … 12, 16, 20, 21, 23 … 25, 30, 32 and 38 exit 0 on a bad finding too: the
  tick quotes their output. A filter or an `--only-testing` name that matches nothing also exits 0, so the tick quotes
  `Test run with <n> tests` for every bundle: 1 (row 7), 23 (rows 9, 10), 1 (row 11), 63 (row 12), 24 and 5 (row 23),
  12 (row 24), 5 (row 25), 63, 165 and at least 175 (row 32). A smaller number fails the row. A test added later
  changes the number in the plan first. Every new suite is Swift Testing (contracts/shaders.md §Simulator tests).
- **Ticks:** a box is ticked only after `exit=0` was read in the run-check record, never chained after an unread run.
  The tick names the date, the checks and every count as the log prints it. An agent's report is never evidence.
  `scripts/tick_task.py` commits the whole tree and pushes, so ticks go into the commit of their step by hand. No tick,
  run-check or ledger write happens while script tests of any gate run.
- **Two rows may end in exit 1 without a fault:** row 4 while the lift is missing (its repeat is T-026) and
  `held-caller`, whose exit 1 is the answer "not committed" (T-027). Both stay on record as they are.
- **Conditional tasks** (T-028 … T-032) run only when `held-caller` exits 0. When it exits 1 their boxes are ticked with
  the text "not needed: `held-caller` exit 1" and that record as proof.
- **`<base>`** is the last commit that touched Phase Garden at T-001, `10d8407c5` at tasks time. R03-G21-04 still has
  open tasks: when its converge commits a change under the paths of row 1 or 14, that commit becomes `<base>`, it is
  named in the tick, and rows 1, 3 and 13 run again as `-rN`.
- **`<export>`, `<clone>`, `<scratch>`:** `<export>` is a `git archive HEAD` export outside the Documents folder,
  `<scratch>` a folder beside it, `<clone>` a clone of the repository there; all are relative paths, and the real path
  stands only in the attested argv.
- **The export is shared by several gates.** It is refreshed only when no run of another gate uses it. Its
  `.export-head` holds the commit's hash. The lead reads that file before each of rows 22 … 26; another hash than
  T-038's stops the row until the export is this gate's again.
- **Paths:** `PG` is `Packages/ExperiencesRound03/PhaseGarden`, `VC` is `Packages/VisualCore`. Argvs are in full.
- **Order:** tests are drafted from the contracts and the model, never from the implementation. A Swift target compiles
  only as a whole, so the drafts of US1 … US5 are installed together (host T-033 … T-035, iOS T-037); each story's
  tests are named in its phase and read there.

### The GhostTrail rule

- `GhostTrail` and `vc/ghosttrail.glsl` are R03-G20-05's lift and are not in HEAD at tasks time (branch B of the plan).
  Until T-026 is ticked, no task installs, builds, tests or commits a file that names `GhostTrail` or `vc_ghost`.
- `PhaseGardenLook.swift` names neither and still waits (checklist ruling 5). So does every other file of the agents.
- Agents draft in scratch copies from `specs/r03-g20-05-glsl-lighting-and-post-processing-v/contracts/ghost-trail.md`.
  A draft may be compiled only beside a scratch copy of the drafted lift, and that copy is never committed here.
- The names used: `GhostTrail.weight(age:life:curve:ghostFloor:opacity:)`, `presence(tick:present:)`,
  `past(tick:present:)`, `tick(at:origin:pitch:)`; `vc_ghostWeight`, `vc_ghostPresence`, `vc_ghostPast`, `vc_ghostTick`.
- Phase Garden passes the computed scalar √(x² + z²), origin 2.40 and pitch 0.40. A second ghost weight or band rule is
  never written, in no branch.

### Ownership (one writer per file)

| Owner | Files | Tasks |
|---|---|---|
| Lead | `Packages/ExperiencesRound03/Package.swift`; `PG/SceneTests/PhaseGardenLookProbeTests.swift`; the pin literal; `docs/apps/phase-garden/stills-lit/ios27/`; `.github/workflows/ci.yml` (only past 459 s); `README.md`; `docs/automatedtesting.md`; this spec directory; with a lift also `docs/api/visualcore-public-api.txt`, `Packages/VisualCore/README.md` and `Packages/ExperiencesRound03/TimeLockLabyrinth/Scene/LabyrinthShading.swift` | T-001 … T-005, T-026 … T-028, T-031 … T-050 |
| Agent A (source) | `PG/Scene/PhaseGardenLook.swift`, `PG/Scene/BloomPartCodes.swift`, `PG/Scene/BloomShading.swift`; with a lift `VC/Sources/VisualCoreParameters/TickBlend.swift` | T-008, T-012, T-016, T-020, T-024, T-030 |
| Agent B (tests) | `PG/SceneTests/PhaseGardenLookTests.swift`; with a lift `VC/Tests/VisualCoreParametersTests/TickBlendTests.swift` | T-006, T-010, T-014, T-018, T-022, T-029 |
| Agent C (source) | `PG/Experience/PhaseGardenShaders.swift`, `PG/Experience/PhaseGardenLitDrawing.swift` | T-009, T-013, T-017, T-021, T-025 |
| Agent D (tests) | `PG/ExperienceTests/PhaseGardenLookParityTests.swift`, `PG/ExperienceTests/PhaseGardenLitSafetyTests.swift`, `PG/ExperienceTests/PhaseGardenLitStillTests.swift` | T-007, T-011, T-015, T-019, T-023 |

- Four agents draft at once, the number of wave 1. B never receives A's files and D never C's; A and C write no test.
  C and D read the contracts, not A's draft.
- Agents hand each file over separately and never build in the repository, run tests, commit, push or tick. They may run
  a scratch copy of the model. After the install a file is the lead's.
- Never edited here: `PG/Core`, `PG/CoreTests`, `PG/Scene/PhaseGardenSceneTypes.swift`,
  `PG/Scene/PhaseGardenSceneCompiler.swift`, `PG/Scene/PhaseGardenSceneCache.swift`,
  `PG/Experience/PhaseGardenGeometryDrawing.swift`, the four files of `PG/SceneTests` and the still test of
  R03-G21-04, `docs/apps/phase-garden/stills/`, every `GLSL/vc/*.glsl`, and all of VisualCore and VisualCoreRendering
  outside the lift window.
- **Shared files** (`Package.swift`, `ci.yml`, `README.md`, `docs/automatedtesting.md`, the API baseline) are read again
  before each edit; only this gate's hunks are staged. `README.md` is staged as a blob (T-045), never with `git add` or
  `git commit -a`.
- **Install windows:** before each, `pgrep -fl 'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing and
  `git status --short -- Packages docs/api` shows no foreign file that the build would read half done. Nothing is edited
  while a run compiles the working tree, and no host test runs beside a simulator run. The windows are the lift (T-031,
  only if due), the scene (T-033 … T-036) and the experience (T-037, T-038), each closed by its commit.
- **Commits:** explicit paths, no trailers. `python3 scripts/prepush_scan.py` runs after every commit and is read before
  every push. No commit holds the pin literal "RECORD".
- **First iOS compile before the push.** C's and D's files compile empty on macOS, so no host row can find an error in
  them. T-037's commit is pushed only after row 22 exited 0 on an export of exactly that commit. `main` is shared and a
  push takes every local commit with it, so nothing at all is pushed in between. Every later edit of an iOS file, a fix
  after rows 23 … 25 or a converge task included, is committed, exported and built (`sim-build-27-x-rN`) before it is
  pushed, and the simulator rows it can change run again.
- **Rules for every file:** Swift 6 strict concurrency; `///` docs with range, cost and determinism on every public
  declaration; plain `catch` around typed throws; loops instead of nested literals in tests; no clock, random source,
  absolute path, e-mail- or UUID-shaped literal; GL and UIKit code in `#if os(iOS)`; test seams of a library target in
  `#if DEBUG || VISUALCORE_AUTOMATION`; game GLSL defines only `pg_` functions; no `#version` line.
- **Texts that the grep rows read:** they read comments too. `BloomShading.swift` holds neither `albedo * base` nor
  `1e-5`; it, `BloomPartCodes.swift` and `PhaseGardenShaders.swift` hold neither `ghostFade` nor `0.5).rounded(.down)`;
  `BloomPartCodes.swift` not the word `ease`; `PhaseGardenShaders.swift` no definition of the form `vec3 vc_…(`;
  `PhaseGardenLitDrawing.swift` none of `vcglBlendFunc`, `GL_BLEND`, `GL_CULL_FACE`, `premultipliedAlpha`
  (`vcglDepthMask` is allowed: contracts/shaders.md §Drawing); it and `BloomPartCodes.swift` neither `.sorted` nor
  `.sort(`.

### RECORD rule

- The pin literal of `PhaseGardenLookPinTests` is "RECORD" until rows 9 and 10, two exit-0 runs on one tree, print the
  same `PROBE pg-look-digest <hex>`. The line comes from `encodedFieldCounts`, because these rows do not run the pin
  suite. The lead then writes the agreed hex and runs row 11. While the literal is "RECORD" the pin test fails.
- The model predicts `7e22c576174bcc5f175564c235b534bab37180ea8ca3b089cbfea27af7e38a35`. Another value is a finding:
  `encoded()` is compared line by line with the model's `pg_look.lines()` before anything is pinned.
- A later change of a look value goes through the model first, then resets the literal and repeats rows 9 … 12, the
  export and rows 22 … 27.
- Digests are compared in `#if DEBUG` only, because optimised code may return another last bit for sine and cosine. PNG
  digests are printed and stored in `SHA256SUMS`, not asserted.

### Fixtures (deterministic; no seed is needed because nothing is random)

No fixture file. Levels, targets, moves, palettes and varieties come from `PhaseGardenCurriculum.load()`; the ten
`r03-g21-*` levels from `BloomSceneFixtures` (`PG/SceneTests/PhaseGardenSceneFixtures.swift:31`), which only the scene
tests can see; parity cells are formulas of (x, y). Expected numbers are Swift literals with the model line they come
from (`.autonomy/private/lead-scripts/g2105`). They are the expected side of the tests, not evidence.

| Case | Palette | What it shows |
|---|---|---|
| pg-001 target `222`, tick 3 (still) | nightbloom | two open lit heads; the flash scene between ticks 2 and 3 at N = 16; at tick 4 the lit hold ring |
| pg-021 target `0223`, tick 4 (still) | meadow | three lit heads and a calm sector; beat period 255; Reduce Flashing; tiers 1 … 3 |
| pg-041 target `30311`, tick 5 (still) | dawn | 17 of 21 petals raised; emitters are three beads |
| pg-061 target `2113111`, tick 10 (still) | meadow | three lit heads, sync ring reached, hold 3 ahead; births of tick 9 (counterexample 3) |
| pg-081 target `32333333`, tick 7 (still) | lilac | 26 of 30 petals raised |
| pg-042 target `22212`, step 6 → 7, N = 18 | lilac | the cascade; frames 9 and 15 both ways (counterexample 1) |
| pg-022 target `2312`, tick 1 | amber | two of three corollas open, both dark; hold 0 |
| pg-005 start `120`, tick 4 | nightbloom | `wilted:2:0`, all flowers bloom at tick 4, dark (counterexample 2) |
| pg-061 start, tick 6 | meadow | `wilted:6:2`: red frame, grey flower 2 |
| `r03-g21-wide` | nightbloom (neutral) | 121 beads on each of 4 trails; 4 links; stamina 6 |
| `r03-g21-cx-wilt`, `r03-g21-cx-late` | nightbloom (neutral) | certified impossible; physically wilted and unsynced |

- **End-to-end scenario:** each still level's stored moves run through `PhaseGardenReplay.actions(for:in:)` and
  `PhaseGardenPlay` → gust loop → `BloomSceneCache` → codes and states → lit frame → PNG digest, on iOS 27.2.

### Lessons carried (applied up front)

- **Only the five named PNGs are copied**, never the export's whole folder: today a sixth, unstored picture made a sums
  row of R03-G18-05 count six files.
- **A band can miss its bound by a hair on the simulator.** po-081 of R03-G17-05 gave 0.01976 against 0.02 today. Here a
  miss is a failed attempt on record, and only a dated amendment of SC-R03G2105-005 with the measured value lets the
  gate go on (checklist ruling 1). R03-G19-05 had to judge its band at 1,024 px after 512 px missed on four levels; here
  all five are at 1,024 px from the start. No bound is lowered silently, no level raised to pass.
- **An over-quota test needs a graph that really exceeds 256 MiB.** At a view large enough for this look's own graph the
  lit targets themselves no longer fit. R03-G19-05 makes the graph heavier at 2,048 px until the validator refuses it
  (16 passes there); `quotaHoldsOnEveryTier` does the same after its arithmetic.
- **A rough raster was 1.2 to 3 times too bright** (R03-G19-05). Here pg-001 and pg-061 at 512 px, and pg-041 and pg-081
  at 1,024 px, have less margin than a factor of 3 (research D8).
- **Masks need depth.** `ProjectedCoverage` has no depth test; opaque classes come from a depth-tested CPU footprint,
  petals from pixels under exactly one petal, and the bed and the parts behind heads from the frame without petals.
- **`glowBand` leaves out every pixel of `parts`:** the emitting silhouettes are passed as `source` and as `parts`; the
  mask of every part is passed only for the far backdrop.
- **The two still suites write the same file names under the same switch:** row 24 runs without it.
- **A refused part's uniform is written in its own draw,** never for its kind; the reason lists every failing part.

## Phase 1: Setup (lead)

- [X] T-R03G2105-001 (lead) Baselines, before any draft is installed.
  - Files: none in the repository; `.build/r03g2105-pg-api-before.txt` (not committed).
  - Work: read `git log --format=%h -1 -- Packages/ExperiencesRound03/PhaseGarden docs/apps/phase-garden`, fix `<base>`
    and write it down; read `git status`, the Phase Garden targets of `Package.swift` and the ledger state of
    R03-G21-04.
  - Expected: row 1 prints nothing. Row 2 prints `figures compared with the spec: 118, differing: 0`, `74 of 74 checks
    passed` and prediction digest `c3ca26672538b13987dcc8a2763077e7746fdeb2780e30f9e2a82a2303443516`; another digest
    stops the gate. Row 3 prints 286 public declarations, 0 undocumented.
  - Check: `baseline` (row 1): `git diff --exit-code --stat <base> -- Packages/ExperiencesRound03/PhaseGarden
    docs/apps/phase-garden`.
  - Check: `model` (row 2): `python3 -I -B .autonomy/private/lead-scripts/g2105/run_all.py`.
  - Check: `documented-decls-before` (row 3): `python3 scripts/check_public_api.py --packages
    Packages/ExperiencesRound03/PhaseGarden --baseline .build/r03g2105-pg-api-before.txt --update`.
  - Requirements: FR-R03G2105-011, SC-R03G2105-003, SC-R03G2105-004.
  - Depends on: none. — Verified 2026-12-27: `<base>` is 10d8407c5; `baseline` prints nothing; `model` 118 figures, 0
    differing, 74 of 74, the expected prediction digest; `documented-decls-before` 286, 0 undocumented.
- [X] T-R03G2105-002 (lead) Which branch holds: `GhostTrail` in HEAD or not, and the four adopted pieces.
  - Files: none.
  - Work: run both rows and read their output. Compare the four signatures with `contracts/translucent.md` and
    `contracts/level.md` of R03-G17-05 and `contracts/tick-blend.md` of R03-G19-05.
  - Expected: row 5 lists four lines (`TickBlend`, `translucentClasses`, `farToNear`, `levelled`). Row 4 in branch B:
    exit 1 and no output, kept on record as a failed attempt; in branch A: one Swift and one GLSL line. One line alone
    also exits 0 and counts as missing. In both branches the drafts go on.
  - Check: `ghost-present` (row 4): `git grep -n -F -e "public static func tick(at coordinate: Double, origin: Double,
    pitch: Double) -> Int" -e "float vc_ghostTick(highp float coordinate" HEAD -- Packages/VisualCore/Sources
    Packages/VisualCoreRendering/Sources`.
  - Check: `adopted-present` (row 5): `git grep -n -F -e "public struct TickBlend" -e "public var translucentClasses:
    Set<Int>" -e "public static func farToNear(" -e "public static func levelled(" HEAD --
    docs/api/visualcore-public-api.txt`.
  - Requirements: FR-R03G2105-001, FR-R03G2105-012.
  - Depends on: T-R03G2105-001. — Verified 2026-12-27: branch A: `ghost-present` one Swift and one GLSL line;
    `adopted-present` four lines.

## Phase 2: Foundational (lead; blocks the installs)

- [X] T-R03G2105-003 (lead) Freeze every name that crosses two agents, in the contracts.
  - Files: `specs/r03-g21-05-glsl-lighting-and-post-processing-v/contracts/look.md`, `contracts/motion.md` and
    `contracts/shaders.md` beside it.
  - Work: the analyze step wrote the declarations (points P1, P3): `BloomDrawKind`, `BloomSurface`, `BloomShadeInputs`,
    `BloomStateUniforms`, `BloomPartCodes`, `BloomShading`, the drawing and its seams. Read them once against the
    sibling types and the committed `GhostTrail` contract, and freeze them: from here on the lead alone changes a name,
    and tells every agent.
  - Expected: a grep finds a declaration for every type and seam that a second agent uses. No look value changes.
  - Requirements: FR-R03G2105-008, FR-R03G2105-009.
  - Depends on: T-R03G2105-002. — Verified 2026-12-27: every shared type and seam has its declaration in
    contracts/look.md, motion.md or shaders.md; the held share is settled in contracts/motion.md; no look value changed.
- [X] T-R03G2105-004 (lead) Write the four agent briefs.
  - Files: none in the repository (briefs live in `<scratch>`).
  - Work: per agent its files, contracts, data-model rows, research sections, fixtures, §Rules for every file, the grep
    texts, the GhostTrail rule with the committed contract, and the hand-over folder.
  - Expected: no file stands in two briefs. B's brief names no source file of A and D's none of C.
  - Requirements: FR-R03G2105-001 … FR-R03G2105-012.
  - Depends on: T-R03G2105-003. — Verified 2026-12-27: one common brief and four assignments; no file stands in two; B's
    names no source of A as a pattern, D's none of C.
- [X] T-R03G2105-005 (lead) Draft `PhaseGardenLookProbeTests` in `<scratch>`.
  - Files: `PG/SceneTests/PhaseGardenLookProbeTests.swift` (a scratch copy until T-034).
  - Work: one Swift Testing test, `probe`, that prints and asserts nothing. It calls the frozen names of
    `BloomPartCodes`, `BloomPresent` and `BloomStateUniforms`, and `GhostTrail.tick`, so it waits for the lift like A's
    files.
  - Expected: the six lines `PROBE codes`, `bead-band`, `births`, `petal-order`, `reversible` and `blooms` with the
    fields of contracts/motion.md §Expected probe lines.
  - Requirements: SC-R03G2105-003, SC-R03G2105-004.
  - Depends on: T-R03G2105-004. — Verified 2026-12-27: one test, `probe`; its six lines equal the model's in the row of
    that name (T-034).

**Checkpoint:** the names are fixed and four agents can draft without asking each other. Nothing is installed.

## Phase 3: US1 — A garden of glass flowers in the night (P1) — MVP

**Goal**: every part kind has a class, a program, a cap and a palette backdrop; the heads are ordered glass.
**Independent test**: classes keep caps and order in the twin; 28 grids and the composite agree within 2/255; in five
stills at 512 px the class order holds.

- [X] T-R03G2105-006 [P] [US1] (agent B) The frame of the look tests and the class tests.
  - Files: `PG/SceneTests/PhaseGardenLookTests.swift` (scratch).
  - Work: suite `PhaseGardenLookTests` in Swift Testing, with one static sweep of the 200 scenes per process.
    - `classOrderAndCaps`: each class equals its formula of spec §Surface classes, written out in the test from
      `LitShading`, `GlassShading` and `TravellingWave`, over 256 normals, 4 views and 5 palettes; caps 0.25 and 0.07
      may be reached, never passed; the class luminance order; every backdrop channel at most 0.05; a zero normal and a
      zero view give no NaN; a present bead behind one petal is at least twice as luminous as the bed behind it;
    - `rosetteMeetsEveryBead`: line 1 at every bead of a whole tick on the spokes of 2 … 4 flowers, 0 halfway and inside
      radius 2.20; the weight is the shared one;
    - `petalOrderIsExact`: 3 … 12 petals and 720 eye directions; ties by index for an eye straight above a head; 2P
      order changes in one turn.
  - Expected: 205,200 pairs, 0 wrong; bead over bed 2.34 … 3.73; bed 0.0380 at its darkest top face.
  - Requirements: FR-R03G2105-001 … FR-R03G2105-003, FR-R03G2105-005; US1-1, US1-3; E9, E11, E17, E19, E21.
  - Depends on: T-R03G2105-004. — Verified 2026-12-27: agent B's draft installed in 57810c7b5; every named test exists
    and passes in `host-look`, `host-look-a2` and `host-look-all`.
- [X] T-R03G2105-007 [P] [US1] (agent D) The parity suite and the class footprint of the still suite.
  - Files: `PG/ExperienceTests/PhaseGardenLookParityTests.swift`, `PG/ExperienceTests/PhaseGardenLitStillTests.swift`
    (scratch).
  - Work: both files in `#if os(iOS)`, Swift Testing, on the main actor, serialized.
    - `gpuMatchesTwin`: 28 grids of 64 × 64 through `ParityRun` (the 23 cases of SC-R03G2105-001 and 5 backdrops) over
      normals, views, palettes, ages, codes, states and beats, with zero-normal cells;
    - `petalsCompositeLikeTheTwin`: 8 backgrounds, one and two petals deep, far to near;
    - `uniformVectorsStayInBudget`: `PROBE uniform-vectors <program> <count>`;
    - in the still file: the CPU footprint with a depth test (local, checklist ruling 2), petal masks under exactly one
      petal, and the order part of `litStillsShowTheLook` at 512 px, pulse and rhythm 0, before the glow, with `PROBE
      lit-order <id> <class> <mean> <pixels>` or `skipped`; bed and parts behind heads from the frame without petals.
  - Expected: at most 2/255 per channel; vectors at most 11, 17, 17, 13, 10, 18, 14, 9, 10 and 5 for programs 0 … 9; a
    class skipped in every scene that holds it fails; 0 leaked objects.
  - Requirements: FR-R03G2105-009; SC-R03G2105-001, SC-R03G2105-002; US1-1, US1-2, US1-3; E18, E21.
  - Depends on: T-R03G2105-004. — Verified 2026-12-27: agent D's draft installed in e28061eea; its tests pass on iOS
    27.2: 5 parity, 9 safety and 5 still tests.
- [X] T-R03G2105-008 [P] [US1] (agent A) The look's types and the classes of the twin.
  - Files: `PG/Scene/PhaseGardenLook.swift`, `PG/Scene/BloomShading.swift`, `PG/Scene/BloomPartCodes.swift` (scratch).
  - Work: `BloomPalette` ("encoding order; an unknown name is nightbloom"), `BloomVariety` (0.8 … 1.2, 0.85 … 1.15, 0.9
    … 1.1; neutral (1, 1, 1)), the stored fields of `BloomLook`, `colours`, `backdrop`; the 14 constants; `rosette`,
    `linear`, `color`, `composite` and `backdrop` of `BloomShading` with the bed, dial, mark, pollen, stem, pip,
    corolla, petal, ring and frame classes; the petal order through `SphereFraming.farToNear` and `SpokeLayout.point`.
  - Expected: every shared term is a call; a petal's share multiplies after the cap 0.25; no sort of its own.
  - Requirements: FR-R03G2105-001 … FR-R03G2105-003, FR-R03G2105-005, FR-R03G2105-009.
  - Depends on: T-R03G2105-004. — Verified 2026-12-27: agent A's draft installed in 57810c7b5; its names stand in the
    sources and its tests pass in `host-look` and `host-look-a2` (23 each); digest 7e22c576…7e38a35 as the model.
- [X] T-R03G2105-009 [P] [US1] (agent C) The shader frame, the ground, petal and backdrop programs, the drawing's body.
  - Files: `PG/Experience/PhaseGardenShaders.swift`, `PG/Experience/PhaseGardenLitDrawing.swift` (scratch).
  - Work: `PG_PROGRAM` selects one `main`; constants interpolated from `BloomShading` through `GLSLLiteral`; `pg_dim`,
    `pg_rosette`; the petal output `vec4(encoded * α, α)`; `highp` in every stage. The drawing on `LitPartDrawing`,
    `LitDrawingLifecycle` and `CodedPartCache`, `translucentClasses` `[5]`, the program order of contracts/motion.md,
    heads and petals far to near, a petal part rebuilt only when its permutation changed.
  - Expected: no `vc_` definition; no blend or cull state of its own and no depth call but `vcglDepthMask`; every
    declared uniform is used.
  - Requirements: FR-R03G2105-001 … FR-R03G2105-003, FR-R03G2105-005.
  - Depends on: T-R03G2105-004. — Verified 2026-12-27: agent C's draft installed in e28061eea; it compiles for iOS 27.2
    and passes `sim-27-look-x` and `sim-27-safety-x`.

**Checkpoint:** every class is drafted with its twin.

## Phase 4: US2 — The whole run as ghost trails and petal ages (P1)

**Goal**: the bead of the present glows, the others fade and never vanish; petals show the same history.
**Independent test**: ticks, births, weights and presences of the starts and targets of all levels equal the records.

- [X] T-R03G2105-010 [P] [US2] (agent B) The ghost and birth tests.
  - Files: `PG/SceneTests/PhaseGardenLookTests.swift` (scratch).
  - Work:
    - `beadsDecodeToTheirTick`: every bead vertex of the 200 scenes, of every tick of the five still levels and of the
      121 ticks and 4 trails of `r03-g21-wide`, by `GhostTrail.tick` over √(x² + z²);
    - `ghostWeightsStayInRange`: never rising with |t − τ|, 0.35 … 1; past clamp(τ − t, 0, 1); the presences of the two
      beads of a step sum to 1; a legal age never reaches the refusal of the shared fade;
    - `birthsComeFromTheTrail`: births do not fall with j, lie between the last bloom (or tick 0) and s, and two petals
      share one exactly when one tick raised both;
    - `agesAreNotIndices` (counterexample 3): pg-061's target at tick 9, flower 0.
  - Expected: 0 wrong ticks; 17,305 raised petals, 5,760 born with their neighbour; pg-061's births 4, 5, 5, 6, 6, 7, 7,
    8, 9, 9.
  - Requirements: FR-R03G2105-004, FR-R03G2105-005, FR-R03G2105-008; SC-R03G2105-003, SC-R03G2105-007; US2-1, US2-2,
    US2-3; E16.
  - Depends on: T-R03G2105-006. — Verified 2026-12-27: agent B's draft installed in 57810c7b5; every named test exists
    and passes in `host-look`, `host-look-a2` and `host-look-all`.
- [X] T-R03G2105-011 [P] [US2] (agent D) Beads in the grids and in the footprint.
  - Files: `PG/ExperienceTests/PhaseGardenLookParityTests.swift`, `PG/ExperienceTests/PhaseGardenLitStillTests.swift`
    (scratch).
  - Work: the past, present and future bead cells of `gpuMatchesTwin`, with ticks read by the band rule at radii on and
    beside each centre; the bead pieces of the footprint by tick, for the `lit-order` lines past, present and future.
  - Expected: at most 2/255; the present bead above every capped class in all five stills.
  - Requirements: FR-R03G2105-004, FR-R03G2105-009; SC-R03G2105-001, SC-R03G2105-002; US2-2.
  - Depends on: T-R03G2105-007. — Verified 2026-12-27: agent D's draft installed in e28061eea; its tests pass on iOS
    27.2: 5 parity, 9 safety and 5 still tests.
- [X] T-R03G2105-012 [P] [US2] (agent A) `BloomPresent`, births, weights and the bead class.
  - Files: `PG/Scene/BloomPartCodes.swift`, `PG/Scene/BloomShading.swift` (scratch).
  - Work: `BloomPresent` ("share exactly 0 at rest; τ = tick + share"), at rest on `blend.restingTick`; births and
    share_j of `BloomStateUniforms` from the trail record; the bead class with night, tint, pulse and presence.
  - Expected: weight, presence, past and tick are calls of `GhostTrail`; no fade curve and no band rule here.
  - Requirements: FR-R03G2105-004, FR-R03G2105-005, FR-R03G2105-007, FR-R03G2105-008.
  - Depends on: T-R03G2105-008. — Verified 2026-12-27: agent A's draft installed in 57810c7b5; its names stand in the
    sources and its tests pass in `host-look` and `host-look-a2` (23 each); digest 7e22c576…7e38a35 as the model.
- [X] T-R03G2105-013 [P] [US2] (agent C) The trail program.
  - Files: `PG/Experience/PhaseGardenShaders.swift` (scratch).
  - Work: `t = vc_ghostTick(length(v_world.xz), PG_TICK_ORIGIN, PG_TICK_PITCH)`, then `vc_ghostPast`, `vc_ghostWeight`
    and `vc_ghostPresence`; `u_ghost`, `u_bead`, `u_wave`, `u_stack`. The vertex stage never moves a bead.
  - Expected: 14 uniform vectors; include `vc/ghosttrail.glsl`, no copy of it.
  - Requirements: FR-R03G2105-001, FR-R03G2105-004.
  - Depends on: T-R03G2105-009. — Verified 2026-12-27: agent C's draft installed in e28061eea; it compiles for iOS 27.2
    and passes `sim-27-look-x` and `sim-27-safety-x`.

**Checkpoint:** past, present and future are told apart without any interface text.

## Phase 5: US3 — Wind, growth, bloom, life and verdict read at a glance, without colour (P1)

**Goal**: sectors, petals, corollas, pips, links, rings and the frame show the rules' records.
**Independent test**: every state of the starts and targets at every tick equals `readout` and `physicalJudge`.

- [X] T-R03G2105-014 [P] [US3] (agent B) Codes and states.
  - Files: `PG/SceneTests/PhaseGardenLookTests.swift` (scratch).
  - Work:
    - `codesDecodeToTheirPiece`: the runs of contracts/motion.md in 200 scenes on 4 rows, a level without links and
      flowers without pips included; the largest code is 29;
    - `statesEqualTheRules`: sectors, petals, corollas, light, pips, links, rings and grey against
      `PhaseGardenRun.readout` and `physicalJudge` at every tick 0 … H of all starts and targets, and for the two
      certified-impossible fixtures, whose look follows the physical verdict;
    - `lostGardenStaysDark` (counterexample 2): pg-005's start at tick 4 and the 7 of 411 witness loops;
    - `uncodedPartsAreDark`: a part without its last vertex and the triangles that used it, built through `@testable
      import PhaseGardenScene`; code 0 or L = −1 emits nothing and moves nothing, in `surface`, `inputs` and `moved`
      with `coded` false.
  - Expected: 1,003,192 coded vertices on row 0, 0 mismatches; targets 485 of 540 gusting, 0 of 2,255 petals raised, 280
    of 280 corollas open and lit, 91 of 91 links, 139 of 139 pips; starts 392, 771, 126 open and 0 lit, 35, 139 and 96
    frames.
  - Requirements: FR-R03G2105-006, FR-R03G2105-008, FR-R03G2105-011; SC-R03G2105-003, SC-R03G2105-007; US3-1, US3-2,
    US3-3; E1, E3, E5, E7, E8, E9, E10, E12, E13, E24.
  - Depends on: T-R03G2105-010. — Verified 2026-12-27: agent B's draft installed in 57810c7b5; every named test exists
    and passes in `host-look`, `host-look-a2` and `host-look-all`.
- [X] T-R03G2105-015 [P] [US3] (agent D) The drawn state checks and the refused part.
  - Files: `PG/ExperienceTests/PhaseGardenLitStillTests.swift`, `PG/ExperienceTests/PhaseGardenLitSafetyTests.swift`
    (scratch).
  - Work: `drawnChecks`: pg-022 at tick 1, pg-005's start at tick 4, pg-061's start at tick 6 and pg-001 at tick 4, at
    512 px, not stored, over footprint masks. `refusedCodesDrawDark`: a flower with a wrong vertex count, handed over
    through the seam; then a tick outside 0 … H, which the cache refuses.
  - Expected: open dark corollas at most 0.25; a red frame at most 0.25 and no red elsewhere; a grey flower; the hold
    ring at least 0.55. The refused flower is whole, opaque and dark, `codeReason` names it, every other part is lit;
    the refused tick sets `sceneReason` and keeps the pixels.
  - Requirements: FR-R03G2105-006, FR-R03G2105-011; SC-R03G2105-007, SC-R03G2105-008; US3-2, US3-3; E4, E5, E8, E11,
    E15, E24.
  - Depends on: T-R03G2105-011. — Verified 2026-12-27: agent D's draft installed in e28061eea; its tests pass on iOS
    27.2: 5 parity, 9 safety and 5 still tests.
- [X] T-R03G2105-016 [P] [US3] (agent A) Codes, the flower's split and the resting states.
  - Files: `PG/Scene/BloomPartCodes.swift`, `PG/Scene/BloomShading.swift` (scratch).
  - Work: `runs(_:snapshot:level:)` at scale 64 ("codes 0 … 29; run totals equal the part's vertex count"), coded copies
    through `VertexCode`, plant, corolla and petals through `VertexCode.triangles(of:codes:scale:)` and
    `Mesh.subMesh(triangles:)`, `surface` and `inputs` of the twin; slots, links, pips, corollas, light, grey, y and h
    of `BloomStateUniforms`. The verdict record is read before any bloom code. The uncoded cases of the twin.
  - Expected: no rule of the play is computed again; the readout and the judgement text are never parsed.
  - Requirements: FR-R03G2105-006, FR-R03G2105-008, FR-R03G2105-011.
  - Depends on: T-R03G2105-012. — Verified 2026-12-27: agent A's draft installed in 57810c7b5; its names stand in the
    sources and its tests pass in `host-look` and `host-look-a2` (23 each); digest 7e22c576…7e38a35 as the model.
- [X] T-R03G2105-017 [P] [US3] (agent C) The loop, pollen, plant, corolla, cursor and verdict programs.
  - Files: `PG/Experience/PhaseGardenShaders.swift`, `PG/Experience/PhaseGardenLitDrawing.swift` (scratch).
  - Work: the class rules of contracts/shaders.md, with every array index clamped to its length as in the twin (P8);
    `codeReason` listing all failing parts, `sceneReason`; a refused part's coded flag is written in its own draw.
  - Expected: 17, 17, 13, 10, 9 and 10 uniform vectors; the wilt frame is the only red.
  - Requirements: FR-R03G2105-003, FR-R03G2105-006, FR-R03G2105-008, FR-R03G2105-011.
  - Depends on: T-R03G2105-013. — Verified 2026-12-27: agent C's draft installed in e28061eea; it compiles for iOS 27.2
    and passes `sim-27-look-x` and `sim-27-safety-x`.

**Checkpoint:** every state of the play is readable in one still.

## Phase 6: US4 — Reversible motion between ticks and a safe, breathing glow (P1)

**Goal**: a step and its way back show the same frames; the ring fills before it opens; nothing flashes.
**Independent test**: 748 steps are bit-equal both ways; pg-042's step is byte-equal both ways; at most 3 flashes.

- [X] T-R03G2105-018 [P] [US4] (agent B) The motion and glow-range tests.
  - Files: `PG/SceneTests/PhaseGardenLookTests.swift` (scratch).
  - Work:
    - `stepIsReversible`: every adjacent tick pair of the 100 target runs at the stored paces and at N 16 … 20; frames 0
      and N rest on the snapshot's own tick; no blend for ticks that are not adjacent;
    - `ringFillsBeforeItOpens`: at p = 0.6 every petal of a blooming flower is raised and its new corolla's share is 0;
      each share is monotone before and after 0.6; a hand-built pair of records with blooms in two ticks running closes
      and opens again without light (it occurs in no run; the records need `@testable import PhaseGardenScene`);
    - `bloomNeverShrinksFirst` (counterexample 1): pg-042's step 6 → 7;
    - `stepEndsOnTheUpperMesh`: `moved` at p = 1 against the upper snapshot's vertices, loop wraps included;
    - `cameraIsConstantOverTicks`: one camera for every tick of a level;
    - `glowRangesAtRest`: 5 palettes, the full variety ranges and a beat period.
  - Expected: 748 steps, 14,235 frame pairs, 0 mismatches; 419 of 419 blooms full first; vertices within 1e-12; glowing
    classes 0.55 … 0.96 (bead 0.7281 … 0.9010, bloom 0.5624 … 0.9324, hold ring 0.7517 … 0.9100), others at most their
    cap.
  - Requirements: FR-R03G2105-004, FR-R03G2105-007, FR-R03G2105-009, FR-R03G2105-010; SC-R03G2105-004, SC-R03G2105-005,
    SC-R03G2105-007; US2-4, US4-1, US4-2; E2, E6, E14, E15.
  - Depends on: T-R03G2105-014. — Verified 2026-12-27: agent B's draft installed in 57810c7b5; every named test exists
    and passes in `host-look`, `host-look-a2` and `host-look-all`.
- [X] T-R03G2105-019 [P] [US4] (agent D) Moved vertices, flashes, Reduce Motion, Reduce Flashing and the band.
  - Files: the three files of agent D in `PG/ExperienceTests/PhaseGardenLookParityTests.swift`,
    `PG/ExperienceTests/PhaseGardenLitSafetyTests.swift` and `PG/ExperienceTests/PhaseGardenLitStillTests.swift`
    (scratch).
  - Work:
    - `movedVerticesProjectLikeTheTwin`;
    - `beatNeverFlashes` (pg-021's target, tick 4, 255 frames, 128 px) and `bloomToAndFroNeverFlashes` (pg-001, ticks 2
      and 3, N = 16, 60 frames), each with `PROBE flash <sequence> <max> <largest change>`;
    - `reduceMotionCutsAndHolds`: a tick cuts and two frame indices are byte-equal; ticks that are not adjacent cut to
      the end tick; `BloomPartCodes.joins` refuses two snapshots that differ in level, gusts, tier or detail row (P9);
      `reduceFlashingHalvesTheGlow` (pg-021 at 512 px);
    - `glowBandAndDarkBackdrop`: tiers 0 and 3, coverage masks only, 1,024 px for all five
      stills, one host at a time, `PROBE glow-band <id> <tier> <px> <gain>`;
    - `cascadeStepIsReversible`: pg-042, frames 9 and 15 of N = 18, forward and backward.
  - Expected: at most 0.5 px; at most 3 flashes in any 60-frame window and a largest change of at least 0.1 in the
    alternation (0.2807, M); Reduce Flashing keeps 0.3 … 0.7 of the gain and runs the limiter; gain at least 0.02 (M:
    0.0453, 0.0922, 0.0477, 0.0613, 0.0386), far backdrop below 5 %, tier 3 below 0.005; the pairs byte-equal.
  - Requirements: FR-R03G2105-007, FR-R03G2105-009, FR-R03G2105-010; SC-R03G2105-001, SC-R03G2105-004 …
    SC-R03G2105-006; US4-1, US4-3; E2, E20.
  - Depends on: T-R03G2105-015. — Verified 2026-12-27: agent D's draft installed in e28061eea; its tests pass on iOS
    27.2: 5 parity, 9 safety and 5 still tests.
- [X] T-R03G2105-020 [P] [US4] (agent A) Step shares, moved vertices, breath and pulses.
  - Files: `PG/Scene/BloomPartCodes.swift`, `PG/Scene/BloomShading.swift`, `PG/Scene/PhaseGardenLook.swift` (scratch).
  - Work: `growth(hold:)` and `opening(hold:)` (the held share stands in this one function, so that T-027's answer
    changes one line); the step column of contracts/motion.md; height scales; the pointer shifted by R(φ)·c − c;
    `moved`; `stepLength`, `beatPeriod`, `glowGraph(reduceFlashing:)`.
  - Expected: no direction, elapsed time or easing here; the share comes from `TickBlend.progress`.
  - Requirements: FR-R03G2105-007 … FR-R03G2105-010, FR-R03G2105-012.
  - Depends on: T-R03G2105-016. — Verified 2026-12-27: agent A's draft installed in 57810c7b5; its names stand in the
    sources and its tests pass in `host-look` and `host-look-a2` (23 each); digest 7e22c576…7e38a35 as the model.
- [X] T-R03G2105-021 [P] [US4] (agent C) The moving vertex stage, steps, beat and glow of the drawing.
  - Files: `PG/Experience/PhaseGardenShaders.swift`, `PG/Experience/PhaseGardenLitDrawing.swift` (scratch).
  - Work: `pg_vertex` for programs 3, 4, 5 and 7, expanded through `LitProgramSource.expandIncludes(_:named:)`;
    `setStep(from:to:frame:length:)` and `camera` with every cut of contracts/motion.md §Present; the corolla part
    listed for the whole step; `setBeat`, `setReduceMotion`, `setReduceFlashing`, `effectScene(…)` through
    `EffectScene.glowWrapped`.
  - Expected: a frame of a step writes uniforms only; the beat comes from the caller and is 0 under Reduce Motion.
  - Requirements: FR-R03G2105-007, FR-R03G2105-010.
  - Depends on: T-R03G2105-017. — Verified 2026-12-27: agent C's draft installed in e28061eea; it compiles for iOS 27.2
    and passes `sim-27-look-x` and `sim-27-safety-x`.

**Checkpoint:** the four P1 stories are drafted.

## Phase 7: US5 — Adaptive quality, same picture everywhere, real hero stills (P2)

**Goal**: four tiers, one pinned digest, a safe fallback and five real stills; the installs and the iOS 27.2 pass.
**Independent test**: the digest is equal on the host and iOS 27.2; five PNGs with their sums; the play is unchanged.

### Drafts

- [X] T-R03G2105-022 [P] [US5] (agent B) Table, refusal and play tests, and the pin suite.
  - Files: `PG/SceneTests/PhaseGardenLookTests.swift` (scratch).
  - Work:
    - `lookTableIsComplete`: four tiers; light, palettes, ghosts, glass and steps equal on every tier; tier 3 without
      film, pulse and glow; Reduce Flashing halves the intensity and adds the limiter; standard values never refused;
    - `encodedFieldCounts`: the six lines, each ended by LF; prints `PROBE pg-look-digest <hex>`;
    - `refusalsNameTheirField`: the 14 looks of contracts/look.md §Refusals and the variety values, in the refusal
      order, the NaN of filmIndex named before bedAlbedo 2; says that pulse plus rhythm above 0.4 cannot fire;
    - `varietySweep`: 100 stored entries accepted, N 16 … 20, beat periods 218 … 265; no entry or a bad value: neutral;
    - `tiersEqualDetailRows`: the count equals `BloomSceneDetail.table.count`; governor levels 0 … 3 give the tiers;
    - `playIsUntouched`: a look, a refused action and a step leave `PhaseGardenPlay.fingerprint` unchanged;
    - `PhaseGardenLookPinTests` with `lookDigestIsPinned`, the literal "RECORD", compared in `#if DEBUG`.
  - Expected: 23 tests and 1 test; 2, 29, 179, 179, 179 and 175 fields; N in 5, 32, 31, 22 and 10 levels.
  - Requirements: FR-R03G2105-002, FR-R03G2105-010, FR-R03G2105-011; SC-R03G2105-007; US5-1, US5-2; E25.
  - Depends on: T-R03G2105-018. — Verified 2026-12-27: agent B's draft installed in 57810c7b5; every named test exists
    and passes in `host-look`, `host-look-a2` and `host-look-all`.
- [X] T-R03G2105-023 [P] [US5] (agent D) Complete the three simulator suites.
  - Files: `PG/ExperienceTests/PhaseGardenLookParityTests.swift`, `PG/ExperienceTests/PhaseGardenLitSafetyTests.swift`,
    `PG/ExperienceTests/PhaseGardenLitStillTests.swift` (scratch).
  - Work:
    - `lookDigestOnTheSimulator`: prints the digest and checks its form; the pin suite of the same row compares (P7);
    - `forcedFailureDrawsFlat`, `lifecycleLeavesNothing` (release, memory warning, new context, resize; same pixels),
      `playIsUntouchedByDrawing`, `quotaHoldsOnEveryTier` (arithmetic at 2,048 × 2,732 px, then the heavier graph at
      2,048 px: `EffectGraphError.overQuota`, the lit scene without a glow, one pixel in 101 compared);
    - `tiersKeepTheLook`: pg-021 at tiers 1, 2 and 3 at 512 px;
    - the end of `litStillsShowTheLook`: five PNGs of 256 × 256, tier 0, at rest, beat 0, with `PROBE lit-still <id>
      <runtime> sha256=<hex>`, written only when `VC_WRITE_STILLS` names a folder; per still level the stored moves,
      played through `PhaseGardenReplay.actions(for:in:)` and `PhaseGardenPlay`, draw the same PNG (P6).
  - Expected: 5, 9 and 5 tests; 0 leaked objects; `fallbackReason` set and a flat frame drawn; no other PNG is written.
  - Requirements: FR-R03G2105-010, FR-R03G2105-011; SC-R03G2105-002, SC-R03G2105-007, SC-R03G2105-008; US5-1, US5-3;
    E1, E22, E23.
  - Depends on: T-R03G2105-019. — Verified 2026-12-27: agent D's draft installed in e28061eea; its tests pass on iOS
    27.2: 5 parity, 9 safety and 5 still tests.
- [X] T-R03G2105-024 [P] [US5] (agent A) Refusals, tiers, encoding, digest and governor.
  - Files: `PG/Scene/PhaseGardenLook.swift` (scratch).
  - Work: `BloomLook.init` in the refusal order, through `FieldRangeCheck.firstRefusal`; `BloomLookTable.standard`,
    `look(tier:)`, `lines()`, `encoded()`, `digest`, `governor(level:budget:)` (seconds, 1/60).
  - Expected: the predicted digest; all palettes, then all backdrops, in the order of `BloomPalette`.
  - Requirements: FR-R03G2105-010, FR-R03G2105-011.
  - Depends on: T-R03G2105-020. — Verified 2026-12-27: agent A's draft installed in 57810c7b5; its names stand in the
    sources and its tests pass in `host-look` and `host-look-a2` (23 each); digest 7e22c576…7e38a35 as the model.
- [X] T-R03G2105-025 [P] [US5] (agent C) Fallback, lifecycle, look changes and seams.
  - Files: `PG/Experience/PhaseGardenLitDrawing.swift`, `PG/Experience/PhaseGardenShaders.swift` (scratch).
  - Work: `setLook`, `releaseGPU`, the flat `PhaseGardenGeometryDrawing` with `fallbackReason`, `codeReason` and
    `sceneReason`, the witnesses of `LitPartRenderScene` and `GlowLitScene`, the seams of T-003; `PROBE shader-digest`.
  - Expected: an unknown program class or a failed build draws flat; nothing writes to a play; no seam in Release.
  - Requirements: FR-R03G2105-010, FR-R03G2105-011.
  - Depends on: T-R03G2105-021. — Verified 2026-12-27: agent C's draft installed in e28061eea; it compiles for iOS 27.2
    and passes `sim-27-look-x` and `sim-27-safety-x`.

### The gate between the drafts and the installs

- [X] T-R03G2105-026 [US5] (lead) The lift is there: repeat row 4 as `ghost-present-r2`.
  - Files: none.
  - Work: nothing of this gate enters `Packages/` before this box is ticked. Wait for R03-G20-05's lift commit, never by
    polling a run; take other work meanwhile. Then read both lines, read `GhostTrail.swift` and `vc/ghosttrail.glsl`,
    and compare every draft with the committed signatures. Repeat row 1 on the same `<base>`. In branch A of T-002 the
    repeats run too.
  - Expected: two lines beginning with `HEAD:`, one under each `Sources` folder; one alone exits 0 too and is not
    enough. Row 1 prints nothing. A draft that differs goes back to its agent.
  - Repeat: `ghost-present-r2` (row 4): `git grep -n -F -e "public static func tick(at coordinate: Double, origin:
    Double, pitch: Double) -> Int" -e "float vc_ghostTick(highp float coordinate" HEAD -- Packages/VisualCore/Sources
    Packages/VisualCoreRendering/Sources`.
  - Repeat: `baseline-r2` (row 1): `git diff --exit-code --stat <base> -- Packages/ExperiencesRound03/PhaseGarden
    docs/apps/phase-garden`.
  - Requirements: FR-R03G2105-001, FR-R03G2105-004, FR-R03G2105-012.
  - Depends on: T-R03G2105-005, T-R03G2105-022, T-R03G2105-023, T-R03G2105-024, T-R03G2105-025. — Verified 2026-12-27:
    `ghost-present-r2` two `HEAD:` lines; `baseline-r2` prints nothing.
- [X] T-R03G2105-027 [US5] (lead) Decide the held share, once, right after T-026.
  - Files: none.
  - Work: run `held-caller` and write the answer into the tick. Exit 1: `BloomPresent.opening` keeps its local line, row
    21 expects no output, and R03-G20-05 lifts later. Exit 0: this gate lifts, T-028 … T-032.
  - Expected: one of the two answers. A `doorShare` that is committed later changes nothing here.
  - Check: `held-caller` (decision): `git grep -n -F -e "func doorShare(" HEAD --
    Packages/ExperiencesRound03/TimeLockLabyrinth/Scene`.
  - Requirements: FR-R03G2105-012.
  - Depends on: T-R03G2105-026. — Verified 2026-12-27: `held-caller` exits 0, but names the shared
    `TickBlend.windowShare` of bf8f61303, which already holds the lift; both `growth` and `opening` call it. The argv
    that
    ran is `git grep -n -F -e 'public static func windowShare(' HEAD --
    Packages/VisualCore/Sources/VisualCoreParameters`, before `ghost-present-r2`.
- [X] T-R03G2105-028 [US5] (lead) Conditional: write the contract of the held-share lift.
  - Files: `specs/r03-g21-05-glsl-lighting-and-post-processing-v/contracts/held-share.md`.
  - Work: one function on `TickBlend` (checklist ruling 3): signature, `///` text, refusals, test names and number, the
    exact baseline lines, the README paragraph with the function's name, which `held-readme` looks for, and the
    forwarding line of `LabyrinthShading.doorShare`.
  - Expected: clamp((p − hold) ÷ (1 − hold), 0, 1) in the order of operations of `doorShare`, so both callers stay bit
    for bit.
  - Requirements: FR-R03G2105-012.
  - Depends on: T-R03G2105-027. — Verified 2026-12-27: not needed: R03-G20-05 lifted the function in bf8f61303 with its
    tests, baseline, README text and the reference regression (its T-010 … T-013); nothing of VisualCore changed in this
    gate.
- [X] T-R03G2105-029 [P] [US5] (agent B) Conditional: draft the tests of the lift from that contract.
  - Files: `VC/Tests/VisualCoreParametersTests/TickBlendTests.swift` (scratch).
  - Work: ends and hold exact, monotone, clamped outside 0 … 1, bit-equal to the inline form at holds 0.6 and 0.75.
  - Expected: the contract's number of tests; the six committed tests stay.
  - Requirements: FR-R03G2105-012, SC-R03G2105-008.
  - Depends on: T-R03G2105-028. — Verified 2026-12-27: not needed: R03-G20-05 lifted the function in bf8f61303 with its
    tests, baseline, README text and the reference regression (its T-010 … T-013); nothing of VisualCore changed in this
    gate.
- [X] T-R03G2105-030 [P] [US5] (agent A) Conditional: draft the lifted function and its call in `BloomPresent.opening`.
  - Files: `VC/Sources/VisualCoreParameters/TickBlend.swift`, `PG/Scene/BloomPartCodes.swift` (scratch).
  - Work: the function of the contract; `opening(hold:)` calls it.
  - Expected: nothing about doors or flowers in the shared text; no existing declaration changes.
  - Requirements: FR-R03G2105-012.
  - Depends on: T-R03G2105-028. — Verified 2026-12-27: not needed: R03-G20-05 lifted the function in bf8f61303 with its
    tests, baseline, README text and the reference regression (its T-010 … T-013); nothing of VisualCore changed in this
    gate.
- [X] T-R03G2105-031 [US5] (lead) Conditional: the lift window, one commit.
  - Files: `VC/Sources/VisualCoreParameters/TickBlend.swift`,
    `VC/Tests/VisualCoreParametersTests/TickBlendTests.swift`, `docs/api/visualcore-public-api.txt`,
    `Packages/VisualCore/README.md`, `Packages/ExperiencesRound03/TimeLockLabyrinth/Scene/LabyrinthShading.swift`.
  - Work: only while no other gate holds a VisualCore window. Count N first, install, test, forward `doorShare`, update
    the baseline, write the README paragraph, commit source, tests, baseline, README and forwarding together.
  - Expected: N, then N plus the contract's lines, none removed; more tests than HEAD's 6 in `TickBlendTests`; Time-Lock
    Labyrinth's scene target with the number of its last record and its look digest unchanged.
  - Conditional: `held-api-before` (lift row): `python3 scripts/check_public_api.py`.
  - Conditional: `held-host` (lift row): `timeout 540 swift test --package-path Packages/VisualCore --filter
    TickBlendTests`.
  - Conditional: `held-api-update` (lift row): `python3 scripts/check_public_api.py --update`.
  - Conditional: `held-api` (lift row): `python3 scripts/check_public_api.py`.
  - Conditional: `held-documented` (lift row): `python3 scripts/check_documented_api.py --sources
    Packages/VisualCore/Sources/VisualCoreParameters`.
  - Conditional: `held-other-look` (lift row): `timeout 540 swift test --package-path Packages/ExperiencesRound03
    --filter TimeLockLabyrinthSceneTests`.
  - Conditional: `held-params-all` (lift row): `timeout 540 swift test --package-path Packages/VisualCore --filter
    VisualCoreParametersTests`.
  - Conditional: `held-type-check` (lift row): `timeout 540 swift build --package-path Packages/VisualCore --build-tests
    --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100`.
  - Conditional: `held-readme` (lift row): `git grep -n -F -e "<function>" -- Packages/VisualCore/README.md`.
  - Requirements: FR-R03G2105-012, SC-R03G2105-008.
  - Depends on: T-R03G2105-029, T-R03G2105-030. — Verified 2026-12-27: not needed: R03-G20-05 lifted the function in
    bf8f61303 with its tests, baseline, README text and the reference regression (its T-010 … T-013); nothing of
    VisualCore changed in this gate.
- [X] T-R03G2105-032 [US5] (lead) Conditional: the ProjectM reference regression in its two chunks.
  - Files: none.
  - Work: each chunk alone; `<clone>` is made from the lift commit. A later change of VisualCore repeats both.
  - Expected: 3 of 3 and 4 of 4 steps.
  - Conditional: `reference-1` (lift row): `python3 scripts/release_check.py --only reference-engine-xcframework
    reference-build-projectm-ios-sim reference-clean`.
  - Conditional: `reference-2-x` (lift row): `python3 <clone>/scripts/release_check.py --only
    reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27
    projectm-reference-ios26`.
  - Requirements: FR-R03G2105-012, SC-R03G2105-008.
  - Depends on: T-R03G2105-031. — Verified 2026-12-27: not needed: R03-G20-05 lifted the function in bf8f61303 with its
    tests, baseline, README text and the reference regression (its T-010 … T-013); nothing of VisualCore changed in this
    gate.

### Installs on the host

- [X] T-R03G2105-033 [US5] (lead) Manifest step 1 and agent A's three files.
  - Files: `Packages/ExperiencesRound03/Package.swift`, `PG/Scene/PhaseGardenLook.swift`,
    `PG/Scene/BloomPartCodes.swift`, `PG/Scene/BloomShading.swift`.
  - Work: open the scene window. `PhaseGardenScene` gains `VisualCoreShaderSource`, `VisualCoreEffectsGraph`,
    `VisualCoreParameters` and `VisualCoreDiagnostics`; `PhaseGardenSceneTests` the same four and
    `VisualCoreTestSupport`. Install A's files in the same step.
  - Expected: `git diff` shows these two targets only; no test support in a library target; the package builds.
  - Check: `host-build` (row 6): `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests`.
  - Requirements: FR-R03G2105-001, FR-R03G2105-008, FR-R03G2105-010.
  - Depends on: T-R03G2105-032. — Verified 2026-12-27: `host-build` complete; two targets gain the four products, the
    tests also VisualCoreTestSupport.
- [X] T-R03G2105-034 [US5] (lead) Install and run the probe.
  - Files: `PG/SceneTests/PhaseGardenLookProbeTests.swift`.
  - Work: compare the six lines with contracts/motion.md §Expected probe lines by reading; the probe never fails. A
    difference goes through the model before any other step.
  - Expected: 1 test; `200 1003192 0`, `121 4 0`, `17305 0`, `205200 0`, `14235 0` and `419 0`.
  - Check: `probe` (row 7): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    PhaseGardenLookProbeTests`.
  - Requirements: SC-R03G2105-003, SC-R03G2105-004.
  - Depends on: T-R03G2105-033. — Verified 2026-12-27: `probe` 1 test: 200 1003192 0; 121 4 0; 17305 0; 205200 0; 14235
    0; 419 0.
- [X] T-R03G2105-035 [US5] (lead) Install agent B's file and run the look suite twice on one tree.
  - Files: `PG/SceneTests/PhaseGardenLookTests.swift`.
  - Work: retest every line of the agents' reports. A test that contradicts the code is decided by contract and model,
    and the tick says why.
  - Expected: 23 tests in both runs; the same `PROBE pg-look-digest`, the predicted one; new host tests about 30 s
    (measured 29.8 and 30.1 s).
  - Check: `host-build-r2` (row 8): `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests`.
  - Check: `host-look` (row 9): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    PhaseGardenLookTests --skip PhaseGardenLookPinTests`.
  - Check: `host-look-a2` (row 10): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    PhaseGardenLookTests --skip PhaseGardenLookPinTests`.
  - Requirements: FR-R03G2105-001 … FR-R03G2105-010; SC-R03G2105-003 … SC-R03G2105-005, SC-R03G2105-007.
  - Depends on: T-R03G2105-034. — Verified 2026-12-27: 23 tests in both runs (29.8 and 30.1 s), same digest
    7e22c576…7e38a35, the predicted one. The rows gained `--skip PhaseGardenLookPinTests`, because the filter also meets
    the pin suite. No test and no contract contradicted the code.
- [X] T-R03G2105-036 [US5] (lead) Pin the digest, prove that the scene did not move, commit the scene.
  - Files: `PG/SceneTests/PhaseGardenLookTests.swift` (the literal).
  - Work: write the agreed hex, run the rows, then commit manifest step 1, A's and B's files, the probe and the
    contracts' implemented names. No iOS file is in this commit, so it may be pushed after the scan.
  - Expected: 1 test, then 63 tests (38 of R03-G21-04, 23, 1, 1); the five scene digests in lines 122 … 128 and the
    sources of R03-G21-04 equal `<base>`; no "RECORD" is left.
  - Check: `host-look-pin` (row 11): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    PhaseGardenLookPinTests`.
  - Check: `host-look-all` (row 12): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    PhaseGardenSceneTests`.
  - Check: `pg-scene-pins` (row 13): `python3 scripts/compare_line_range.py <base>
    Packages/ExperiencesRound03/PhaseGarden/SceneTests/PhaseGardenSceneTests.swift 122 128`.
  - Check: `scene-sources-unchanged` (row 14): `git diff --exit-code --stat <base> --
    Packages/ExperiencesRound03/PhaseGarden/Core
    Packages/ExperiencesRound03/PhaseGarden/Scene/PhaseGardenSceneCache.swift
    Packages/ExperiencesRound03/PhaseGarden/Scene/PhaseGardenSceneCompiler.swift
    Packages/ExperiencesRound03/PhaseGarden/Scene/PhaseGardenSceneTypes.swift
    Packages/ExperiencesRound03/PhaseGarden/Experience/PhaseGardenGeometryDrawing.swift`.
  - Requirements: FR-R03G2105-010, FR-R03G2105-011; SC-R03G2105-007.
  - Depends on: T-R03G2105-035. — Verified 2026-12-27: `host-look-pin` 1; `host-look-all` 63 tests in 6 suites (124.8
    s); `pg-scene-pins` lines 122 … 128 equal; `scene-sources-unchanged` prints nothing; committed as 57810c7b5.
- [X] T-R03G2105-037 [US5] (lead) Manifest step 2, the files of agents C and D, the copy checks; commit, not pushed.
  - Files: `Packages/ExperiencesRound03/Package.swift`, `PG/Experience/PhaseGardenShaders.swift`,
    `PG/Experience/PhaseGardenLitDrawing.swift`, `PG/ExperienceTests/PhaseGardenLookParityTests.swift`,
    `PG/ExperienceTests/PhaseGardenLitSafetyTests.swift`, `PG/ExperienceTests/PhaseGardenLitStillTests.swift`.
  - Work: `PhaseGardenExperience` and its tests gain the four products of T-033 and `VisualCoreEffects` with `condition:
    .when(platforms: [.iOS])`. Read every reference of C and D against the installed scene API, because macOS compiles
    these files empty. Commit, then run row 21, which reads commit messages (P5).
  - Expected: rows 15 … 20 list every file they name: one, three, one, one, one and two. Row 21 prints nothing, or with
    a lift exactly T-031's commit. A commit of another gate that only names this one is quoted as such.
  - Check: `pg-no-lamp-copy` (row 15): `git grep --no-index -L -F -e "albedo * base" -e "1e-5" --
    Packages/ExperiencesRound03/PhaseGarden/Scene/BloomShading.swift`.
  - Check: `pg-no-ghost-copy` (row 16): `git grep --no-index -L -F -e "ghostFade" -e "0.5).rounded(.down)" --
    Packages/ExperiencesRound03/PhaseGarden/Scene/BloomShading.swift
    Packages/ExperiencesRound03/PhaseGarden/Scene/BloomPartCodes.swift
    Packages/ExperiencesRound03/PhaseGarden/Experience/PhaseGardenShaders.swift`.
  - Check: `pg-no-blend-copy` (row 17): `git grep --no-index -L -F -w -e ease --
    Packages/ExperiencesRound03/PhaseGarden/Scene/BloomPartCodes.swift`.
  - Check: `pg-no-vc-copy` (row 18): `git grep --no-index -L -E -e "(vec3|float|vec2|vec4|int) vc_[A-Za-z]+\(" --
    Packages/ExperiencesRound03/PhaseGarden/Experience/PhaseGardenShaders.swift`.
  - Check: `pg-no-own-pass` (row 19): `git grep --no-index -L -E -e
    "vcglBlendFunc|GL_BLEND|GL_CULL_FACE|premultipliedAlpha" --
    Packages/ExperiencesRound03/PhaseGarden/Experience/PhaseGardenLitDrawing.swift`.
  - Check: `pg-no-own-sort` (row 20): `git grep --no-index -L -E -e "\.sorted|\.sort\(" --
    Packages/ExperiencesRound03/PhaseGarden/Scene/BloomPartCodes.swift
    Packages/ExperiencesRound03/PhaseGarden/Experience/PhaseGardenLitDrawing.swift`.
  - Check: `shared-untouched` (row 21): `git log --stat --oneline --grep=R03-G21-05 -- Packages/VisualCore
    Packages/VisualCoreRendering docs/api`.
  - Requirements: FR-R03G2105-001, FR-R03G2105-005, FR-R03G2105-007, FR-R03G2105-012; SC-R03G2105-008.
  - Depends on: T-R03G2105-036. — Verified 2026-12-27: the six copy rows list one, three (`-r2`, after the shaders were
    there), one, one, one and two files; `shared-untouched` prints nothing; committed as e28061eea.

### The iOS 27.2 pass

- [X] T-R03G2105-038 [US5] (lead) Export exactly that commit, compile the iOS files for the first time, then push.
  - Files: none in the repository.
  - Work: refresh `<export>` with `git archive HEAD`, clone the ANGLE frameworks folder into it with `cp -c -R`, write
    the commit's hash into `.export-head`. No write switch is set. After exit 0 read the pre-push scan and push.
  - Expected: `TEST BUILD SUCCEEDED`. A build stopped at the limit goes on as `sim-build-27-x-r2`; a compile error is
    fixed, committed, exported again and built as the next `-rN`. Nothing is pushed before an exit 0.
  - Check: `sim-build-27-x` (row 22): `python3 <export>/scripts/xcodebuild_package.py --package
    Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action build-for-testing`.
  - Requirements: FR-R03G2105-001, FR-R03G2105-009.
  - Depends on: T-R03G2105-037. — Verified 2026-12-27: `sim-build-27-x` prints TEST BUILD SUCCEEDED at e28061eea; the
    push follows the pre-push scan.
- [X] T-R03G2105-039 [US5] (lead) Look and parity on iOS 27.2.
  - Files: none.
  - Work: `pgrep` prints no build or test; no write switch in the shell; read `.export-head` first.
  - Expected: 24 tests in the scene bundle and 5 in the experience bundle; 28 grids and the composite within 2/255,
    moved vertices within 0.5 px; the pinned digest; at most 32 uniform vectors and none above the contract's count.
  - Check: `sim-27-look-x` (row 23): `python3 <export>/scripts/xcodebuild_package.py --package
    Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing
    PhaseGardenSceneTests/PhaseGardenLookTests PhaseGardenSceneTests/PhaseGardenLookPinTests
    PhaseGardenExperienceTests/PhaseGardenLookParityTests --result-name r03g2105-look-27-x`.
  - Requirements: FR-R03G2105-009, FR-R03G2105-010; SC-R03G2105-001, SC-R03G2105-007.
  - Depends on: T-R03G2105-038. — Verified 2026-12-27: 24 and 5 tests; 28 grids and the composite within 1/255; vertices
    moved at most 0.092 px apart; pinned digest; at most 18 uniform vectors.
- [X] T-R03G2105-040 [US5] (lead) Safety, with the flat still suite.
  - Files: none.
  - Work: the shell holds **no** write switch, because `PhaseGardenStillTests` writes files of the same names.
  - Expected: 12 tests, 9 and the 3 flat ones; at most 3 flashes, largest change of the alternation at least 0.1; the
    fallback; 0 leaks; the five flat digests equal `docs/apps/phase-garden/stills/ios27/SHA256SUMS`, read line by line.
  - Check: `sim-27-safety-x` (row 24): `python3 <export>/scripts/xcodebuild_package.py --package
    Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing
    PhaseGardenExperienceTests/PhaseGardenLitSafetyTests PhaseGardenExperienceTests/PhaseGardenStillTests --result-name
    r03g2105-safety-27-x`.
  - Requirements: FR-R03G2105-007, FR-R03G2105-010, FR-R03G2105-011; SC-R03G2105-006, SC-R03G2105-007.
  - Depends on: T-R03G2105-039. — Verified 2026-12-27: 12 tests; alternation 2 flashes (0.300), beat 0 (0.045), Reduce
    Flashing 0.500; both fallbacks; five flat digests equal SHA256SUMS.
- [X] T-R03G2105-041 [US5] (lead) Draw the five lit stills and copy exactly these five.
  - Files: `docs/apps/phase-garden/stills-lit/ios27/` (`pg-001.png`, `pg-021.png`, `pg-041.png`, `pg-061.png`,
    `pg-081.png`, `SHA256SUMS`).
  - Work: empty the export's `stills-lit/ios27` folder; set `TEST_RUNNER_VC_WRITE_STILLS` to its absolute path in the
    shell of row 25 only. Then copy the five PNGs **by name**, never the folder, and write `SHA256SUMS` over them with
    `shasum -a 256`.
  - Expected: 5 tests; class order, drawn checks and pg-042's pair pass; `glow-band` at least 0.02 at
    1,024 px in all five. A miss is a failed attempt: checklist ruling 1. Then 5 stills with a
    largest difference of 0/255, `SHA256SUMS: ok (5 stills)`, and the flat stills unchanged.
  - Check: `stills-27-x` (row 25): `python3 <export>/scripts/xcodebuild_package.py --package
    Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing
    PhaseGardenExperienceTests/PhaseGardenLitStillTests --result-name r03g2105-stills-27-x`.
  - Check: `stills-copied-27` (row 26): `python3 scripts/compare_stills.py --a
    <export>/docs/apps/phase-garden/stills-lit/ios27 --b docs/apps/phase-garden/stills-lit/ios27 --ids pg-001 pg-021
    pg-041 pg-061 pg-081 --limit 0`.
  - Check: `stills-sums-27` (row 27): `python3 scripts/compare_stills.py --a docs/apps/phase-garden/stills-lit/ios27
    --b docs/apps/phase-garden/stills-lit/ios27 --limit 0`.
  - Check: `g2104-stills-unchanged` (row 28): `git diff --exit-code --stat <base> -- docs/apps/phase-garden/stills`.
  - Requirements: FR-R03G2105-010, FR-R03G2105-011; SC-R03G2105-002, SC-R03G2105-004, SC-R03G2105-005, SC-R03G2105-008.
  - Depends on: T-R03G2105-040. — Verified 2026-12-27: 5 tests; glow band 0.038 … 0.091 at 1,024 px in all five;
    `stills-copied-27` and `stills-sums-27` ok, 5 stills; `g2104-stills-unchanged` exit 0.
- [X] T-R03G2105-042 [US5] (lead) Look at the five stills at full size and commit them.
  - Files: `specs/r03-g21-05-glsl-lighting-and-post-processing-v/research.md`,
    `docs/apps/phase-garden/stills-lit/ios27/`.
  - Work: one sentence per still against the table of quickstart step 6. If the heads of pg-081 cannot be counted,
    `petalAlpha` rises first, then `filmShare` falls, both through the model and the RECORD rule (plan §Pre-mortem).
  - Expected: five sentences; an unclear picture is recorded as such; no picture is called device evidence.
  - Requirements: FR-R03G2105-002, FR-R03G2105-003; SC-R03G2105-008; US5-3.
  - Depends on: T-R03G2105-041. — Verified 2026-12-27: five sentences in research.md D12; petals of pg-041 and pg-081
    are recorded as too small at 256 px and were looked at once at 1,024 px; stills committed in a88352267.

**Checkpoint:** the look is drawn, measured and stored on iOS 27.2.

## Phase 8: Polish and close (lead)

- [X] T-R03G2105-043 (lead) Documented declarations, slow expressions and the Release build.
  - Files: `specs/r03-g21-05-glsl-lighting-and-post-processing-v/contracts/look.md` (the count).
  - Work: write the count of row 29 into the contract. Before row 30 the lead touches this gate's Swift files, because
    `.build-typecheck` is shared and incremental; each touched file must then have an object file
    in that folder newer than the `touch`, else the row proves nothing and runs again as `-r2`. The tick quotes a log
    line that names `PhaseGardenScene` or `PhaseGardenSceneTests` when there is one.
  - Expected: 0 undocumented; no warning that names a file of this gate; the scene target builds without the seams. No
    row compiles the iOS files in Release; the tick says so.
  - Check: `documented-decls` (row 29): `python3 scripts/check_public_api.py --packages
    Packages/ExperiencesRound03/PhaseGarden --baseline .build/r03g2105-pg-api.txt --update`.
  - Check: `type-check-scan` (row 30): `timeout 540 swift build --package-path Packages/ExperiencesRound03
    --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc
    -warn-long-expression-type-checking=100`.
  - Check: `release-build` (row 31): `timeout 540 swift build -c release --package-path Packages/ExperiencesRound03
    --target PhaseGardenScene`.
  - Requirements: FR-R03G2105-012, SC-R03G2105-008.
  - Depends on: T-R03G2105-042. — Verified 2026-12-27: 487 declarations against 286, 0 undocumented; type scan exit 0
    with 47 new objects after the game's folders were removed, no slow expression; PhaseGardenScene builds in Release.
    No row compiles the iOS files in Release.
- [X] T-R03G2105-044 (lead) The mirror of CI group g, alone, after the last source change.
  - Files: `.github/workflows/ci.yml` only by the move rule.
  - Work: read the group's filter at HEAD first and use that one. Conditional split, only above 459 s: `ci-time-<game>`
    per game, the heavier game moves to the next free letter, then `ci-mirror-<letter>` and `ci-mirror-g-r2`.
  - Expected: 63 scene and 165 core tests of Phase Garden and at least 175 of Moire Observatory; at most 432 s, to 459 s
    a warning in the tick; the last mirror took 149.2 s. No test is shortened.
  - Check: `ci-mirror-g` (row 32): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    'PhaseGarden|MoireObservatory'`.
  - Requirements: SC-R03G2105-008.
  - Depends on: T-R03G2105-043. — Verified 2026-12-27: 63 scene and 165 core tests of Phase Garden, 67 and 175 of Moire
    Observatory; 333 s from start to end, below 432 s; no split.
- [X] T-R03G2105-045 (lead) README and testing document.
  - Files: `README.md`, `docs/automatedtesting.md`.
  - Work: suites, counts and times as the logs print them; the R03-G21 row and the date. `README.md` is staged as a blob
    of HEAD's text plus this gate's hunk (`git show HEAD:README.md`, `git hash-object -w`, `git update-index
    --cacheinfo`), then a plain `git commit`.
  - Expected: only facts with a run-check; `git diff --cached` shows this gate's hunks only.
  - Check: `docs` (row 33): `python3 scripts/validate_docs.py`.
  - Requirements: SC-R03G2105-008.
  - Depends on: T-R03G2105-044. — Verified 2026-12-27: README row and docs/automatedtesting.md entry of the four looks;
    `docs` prints 0 problems.
- [X] T-R03G2105-046 (lead) The script tests, alone, one after the other, then the steering check.
  - Files: none.
  - Work: no build, run-check of another gate, tick or ledger write runs beside them; the three runs take `--timeout
    900`.
  - Expected: three runs with exit 0 and the counts as printed; the steering check passes.
  - Check: `script-tests-a` (row 34): `python3 scripts/test_scripts.py -k '__main__.[A-L]*'`.
  - Check: `script-tests-b` (row 35): `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'`.
  - Check: `script-tests-c` (row 36): `python3 scripts/test_scripts.py -k 'tool_tests_*'`.
  - Check: `autocreator` (row 37): `python3 scripts/validate_autocreator.py`.
  - Requirements: SC-R03G2105-008.
  - Depends on: T-R03G2105-045. — Verified 2026-12-27: cites `script-tests-a`, `-b`, `-c` of R03-G20-04 (2026-12-27,
    exit 0; 557 + 508 + 356 = 1,421 tests); `git diff --stat 3e606d687 -- scripts Tools` prints nothing; `autocreator`
    16 checks, 0 problems.
- [X] T-R03G2105-047 (lead) Read CI; do not wait for it.
  - Files: none.
  - Work: read the state once in the background.
  - Expected: the state as printed. While the pushed commit has no finished run the tick says "CI read deferred (owner's
    ruling of 2026-12-26)" and claims no green run. A failure is fixed before the next gate; a cancel for runner
    capacity is rerun.
  - Check: `ci-read` (row 38): `gh run list --workflow ci.yml --branch main --limit 3`.
  - Requirements: SC-R03G2105-008.
  - Depends on: T-R03G2105-046. — Verified 2026-12-27: CI read deferred (owner's ruling of 2026-12-26): `ci-read` shows
    run 52036946061 pending and two older runs cancelled; this gate's commits are not pushed yet, so no green run is
    claimed.
- [X] T-R03G2105-048 (lead) Reconcile the documents with the code and write the hand-over into this file.
  - Files: `specs/r03-g21-05-glsl-lighting-and-post-processing-v/` (spec, plan, data model, contracts, tasks).
  - Work: "proposed" goes where a thing exists; deviations become dated amendments. The hand-over names gate and test:
    - R03-G20-05: lifts the held share and forwards both callers, when T-027 said exit 1;
    - R03-G21-06: at least 10 frames between two cuts; the pointer's legibility; the petal order of the play camera;
    - R03-G21-09: shader source pins and the visual replay golden; R03-G21-10: `qualityTiers` equal to the look table;
    - X-R03-G21: every iOS 26.5 run;
    - VisualCoreScenes: the depth-tested class footprint, a lift candidate with Pendulum Timeglass's as the other copy.
  - Expected: each line names its gate; `docs-r2` (the argv of row 33) exits 0.
  - Requirements: FR-R03G2105-009, FR-R03G2105-010, FR-R03G2105-012; SC-R03G2105-006 … SC-R03G2105-008.
  - Depends on: T-R03G2105-047. — Verified 2026-12-27: status lines, contracts and plan say what is built; the hand-over
    stands at the end of this file; `docs-r2` prints 0 problems.
- [X] T-R03G2105-049 (lead) Converge until nothing is appended.
  - Files: `specs/r03-g21-05-glsl-lighting-and-post-processing-v/tasks.md` and what the appended tasks name.
  - Work: `/speckit-converge`, then `/speckit-implement` for what it appended, each through its skill, in rounds. A
    scene edit repeats rows 11 … 14 as `-rN`; an edit in a file the simulator compiles refreshes the export, builds, and
    only then is pushed; its rows run again.
  - Expected: a last round with nothing appended.
  - Requirements: FR-R03G2105-001 … FR-R03G2105-012; SC-R03G2105-001 … SC-R03G2105-008.
  - Depends on: T-R03G2105-048. — Verified 2026-12-27: round 1 appended T-051 and T-052, rounds 2 and 3 nothing here; `host-look-all-c1` 63 tests, `host-look-c2` 23, `sim-27-look-x-c1` 24 + 5 on iOS 27.2, exit 0.
- [X] T-R03G2105-050 (lead) The close.
  - Files: `README.md` (as a blob); the ledger, through its script only.
  - Work: R03-G21-04 is recorded as pass, or this gate waits. The proofs of the adopted pieces are green (P4). Every row
    has an exit-0 record or its written ruling: row 4 through `ghost-present-r2`. `git show --stat` of every commit of
    this gate names no shared path outside T-031's. No pin is "RECORD". `planning_index.py build` if a spec directory is
    new, then row 39 last; `seal`, `record --result pass`, the README row, the pre-push scan, push, and
    `migration_ledger.py next`.
  - Expected: the ledger shows R03-G21-05 pass and names the next gate.
  - Check: `catalog` (row 39): `python3 scripts/build_catalog.py --check`.
  - Requirements: FR-R03G2105-001 … FR-R03G2105-012; SC-R03G2105-001 … SC-R03G2105-008.
  - Depends on: T-R03G2105-049. — Verified 2026-12-27: catalog exit=0 (catalog last); 44 passing, 0 failed attempts; record R03-G21-05 pass; README row "R03-G21-05 pass (2026-12-27)" staged as a blob; no physical destination in the gate's argvs; the last pin ran after the last test edit.

## Dependencies

- T-001 → T-002 → T-003 → T-004 → the probe draft T-005 and the four agents.
- Agent B: T-006 → T-010 → T-014 → T-018 → T-022. Agent D: T-007 → T-011 → T-015 → T-019 → T-023. Agent A: T-008 →
  T-012 → T-016 → T-020 → T-024. Agent C: T-009 → T-013 → T-017 → T-021 → T-025. The chains do not wait for each other.
- T-005, T-022 … T-025 and **R03-G20-05's lift commit** → T-026 → T-027 → (T-028 … T-032, only with a lift) → T-033.
- T-033 → T-034 → … → T-050, one after the other. T-043 and T-044 need only T-037 and may run earlier while no simulator
  run uses the machine and no source edit is open.
- **Other gates:** R03-G20-05 (the lift) before T-033; R03-G21-04 recorded before T-050; R03-G17-05 and R03-G19-05 with
  green proofs before T-050 (P4).
- **Stories:** US1 has no story before it. US2 needs US1's lamp and glass classes; US3 needs US1's classes; US4 needs
  the states of US2 and US3; US5 needs all four for its stills. The drafts of a story are complete on their own.

## Parallel example

1. After T-004, one message starts four agents: A with T-008, B with T-006, C with T-009, D with T-007. Each goes on
   along its chain; the lead writes the probe (T-005).
2. Example of one story, US3: B writes T-014 (states), D T-015 (drawn checks), A T-016 (codes and states) and C T-017
   (programs) at the same time, in eight different files.
3. Alone, always: every `swift build` and `swift test`, the mirror, every simulator run and every script-test run.

## Implementation strategy

- **MVP:** phases 1 … 3: a lit garden with ordered glass heads. It is drafted first, but the scene target is installed
  as a whole, so nothing half-lit is committed.
- **Increments:** US2 (the run), US3 (the verdict), US4 (steps and glow), US5 (tiers, digest, stills). The gate closes
  only with all five.
- **While the lift is missing** everything up to T-025 goes ahead in scratch copies, and the lead works on other gates.
  A private ghost weight is never the way out.

## Coverage

| Requirement | Tasks |
|---|---|
| FR-R03G2105-001 shared light, lamp, glass, codes | T-002, T-006, T-008, T-009, T-013, T-026, T-033, T-035, T-037, T-038 |
| FR-R03G2105-002 palettes and backdrop | T-006, T-008, T-009, T-022, T-035, T-042 |
| FR-R03G2105-003 capped classes, rosette | T-006, T-008, T-009, T-017, T-035, T-042 |
| FR-R03G2105-004 beads | T-010 … T-013, T-018, T-026, T-035 |
| FR-R03G2105-005 petals, order, births | T-006, T-008 … T-010, T-012, T-035, T-037 |
| FR-R03G2105-006 bloom light, rings, wilt | T-014 … T-017, T-035 |
| FR-R03G2105-007 steps | T-012, T-018 … T-021, T-035, T-037, T-040 |
| FR-R03G2105-008 states and codes from records | T-003, T-010, T-012, T-014, T-016, T-017, T-020, T-033, T-035 |
| FR-R03G2105-009 twin within 2/255 and 0.5 px | T-003, T-007, T-008, T-011, T-018 … T-020, T-038, T-039, T-048 |
| FR-R03G2105-010 glow, beat, tiers, digest | T-018 … T-025, T-033, T-035, T-036, T-039 … T-041, T-048 |
| FR-R03G2105-011 play, lifecycle, fallback, refusals, stills | T-001, T-014 … T-017, T-022 … T-025, T-036, T-040, T-041 |
| FR-R03G2105-012 reuse and the held share | T-002, T-020, T-026 … T-032, T-037, T-043, T-048 |

T-004, T-049 and T-050 hold every requirement and are left out of the table.

| Success criterion | Tasks | Test or row that proves it |
|---|---|---|
| SC-R03G2105-001 | T-007, T-011, T-019, T-039 | `gpuMatchesTwin`, `petalsCompositeLikeTheTwin`, `movedVerticesProjectLikeTheTwin` |
| SC-R03G2105-002 | T-007, T-011, T-023, T-041 | `litStillsShowTheLook` |
| SC-R03G2105-003 | T-001, T-005, T-010, T-014, T-034, T-035 | `codesDecodeToTheirPiece`, `beadsDecodeToTheirTick`, `statesEqualTheRules` |
| SC-R03G2105-004 | T-001, T-005, T-018, T-019, T-034, T-035, T-041 | `stepIsReversible`, `stepEndsOnTheUpperMesh`, `ringFillsBeforeItOpens`, `cascadeStepIsReversible` |
| SC-R03G2105-005 | T-018, T-019, T-035, T-041 | `glowRangesAtRest`, `glowBandAndDarkBackdrop` |
| SC-R03G2105-006 | T-019, T-040, T-048 | `beatNeverFlashes`, `bloomToAndFroNeverFlashes`, `reduceFlashingHalvesTheGlow`, `reduceMotionCutsAndHolds` |
| SC-R03G2105-007 | T-010, T-014, T-015, T-018, T-022, T-023, T-035, T-036, T-039, T-040, T-048 | `lookDigestIsPinned`, `refusalsNameTheirField`, `forcedFailureDrawsFlat`, `lifecycleLeavesNothing`, `playIsUntouchedByDrawing` |
| SC-R03G2105-008 | T-015, T-023, T-029, T-031, T-032, T-037, T-041 … T-048 | `drawnChecks`; rows 21, 25 … 28 and 32 |

| Acceptance scenario | Test |
|---|---|
| US1-1 | `classOrderAndCaps`, `litStillsShowTheLook` |
| US1-2 | `gpuMatchesTwin` |
| US1-3 | `petalsCompositeLikeTheTwin`, `classOrderAndCaps`, `petalOrderIsExact` |
| US2-1 | `beadsDecodeToTheirTick` |
| US2-2 | `ghostWeightsStayInRange`, `gpuMatchesTwin` |
| US2-3 | `birthsComeFromTheTrail`, `agesAreNotIndices` |
| US2-4 | `glowRangesAtRest` |
| US3-1 | `statesEqualTheRules` |
| US3-2 | `statesEqualTheRules`, `lostGardenStaysDark`, `drawnChecks` |
| US3-3 | `statesEqualTheRules`, `drawnChecks` |
| US4-1 | `stepIsReversible`, `cascadeStepIsReversible` |
| US4-2 | `ringFillsBeforeItOpens`, `stepEndsOnTheUpperMesh` |
| US4-3 | `reduceMotionCutsAndHolds`, `reduceFlashingHalvesTheGlow`, `beatNeverFlashes`, `bloomToAndFroNeverFlashes` |
| US5-1 | `lookTableIsComplete`, `tiersKeepTheLook` |
| US5-2 | `tiersEqualDetailRows`, `lookDigestIsPinned` |
| US5-3 | `litStillsShowTheLook`, `playIsUntouchedByDrawing` |

| Edge case (spec order) | Test |
|---|---|
| E1 A sync tick | `statesEqualTheRules`, `litStillsShowTheLook` |
| E2 The cascade of pg-042 | `bloomNeverShrinksFirst`, `cascadeStepIsReversible` |
| E3 A lone bloom | `statesEqualTheRules` |
| E4 Two of three flowers bloom (pg-022) | `drawnChecks` |
| E5 A common bloom in a lost run | `lostGardenStaysDark`, `drawnChecks` |
| E6 Blooms in two ticks running | `ringFillsBeforeItOpens` (hand-built records, P9) |
| E7 Stamina 0, or all pips spent | `codesDecodeToTheirPiece`, `statesEqualTheRules` |
| E8 A wilt | `statesEqualTheRules`, `drawnChecks` |
| E9 Two flowers and no links | `codesDecodeToTheirPiece`, `rosetteMeetsEveryBead` |
| E10 Hold 0 | `statesEqualTheRules` |
| E11 The tick ring over the sync or hold ring | `classOrderAndCaps`, `drawnChecks` (pg-001, tick 4) |
| E12 `unsynced` | `statesEqualTheRules` |
| E13 A certified-impossible fixture | `statesEqualTheRules` |
| E14 A loop wrap | `stepEndsOnTheUpperMesh` |
| E15 The ends of the run | `stepIsReversible`; the refused tick: `refusedCodesDrawDark` (P9) |
| E16 The longest run | `beadsDecodeToTheirTick` |
| E17 An eye straight above a head | `petalOrderIsExact` |
| E18 A petal over a sliver of itself | `petalsCompositeLikeTheTwin` (two petals deep stay inside the cap) |
| E19 An orbiting camera | `petalOrderIsExact` |
| E20 Two snapshots that disagree | `reduceMotionCutsAndHolds` (P9) |
| E21 A zero-length normal | `classOrderAndCaps`, `gpuMatchesTwin` |
| E22 Resize, context loss, memory warning, quota | `lifecycleLeavesNothing`, `quotaHoldsOnEveryTier` |
| E23 A shader compile failure | `forcedFailureDrawsFlat` |
| E24 Codes that cannot be built | `uncodedPartsAreDark`, `refusedCodesDrawDark` |
| E25 A level outside the curriculum | `varietySweep` |

| Rows of the plan | Task | Rows of the plan | Task |
|---|---|---|---|
| 1, 2, 3 | T-001 | 22 | T-038 |
| 4, 5 | T-002 | 23 | T-039 |
| 6 | T-033 | 24 | T-040 |
| 7 | T-034 | 25, 26, 27, 28 | T-041 |
| 8, 9, 10 | T-035 | 29, 30, 31 | T-043 |
| 11, 12, 13, 14 | T-036 | 32 | T-044 |
| 15, 16, 17, 18, 19, 20, 21 | T-037 | 33 | T-045 |
| | | 34, 35, 36, 37 | T-046 |
| | | 38 | T-047 |
| | | 39 | T-050 |

- Planned repeats: `ghost-present-r2` (row 4) and `baseline-r2` (row 1) at T-026; `docs-r2` (row 33) at T-048.
- The decision `held-caller` is at T-027. Conditional: the nine lift rows at T-031, `reference-1` and `reference-2-x` at
  T-032, the CI split at T-044, and `-rN` reruns.

## Points for the lead

**Ruling of 2026-12-26 (lead): all twelve points are decided as recommended.** The analyze step has carried them into
the plan and the contracts. The texts below keep the state in which they were found.

- **P1: Names that two agents need are not declared.** contracts/look.md:108 uses `BloomDrawKind`, which no document
  defines. `BloomPartCodes` is described but has no declarations beside `runs(_:level:)`, and `BloomStateUniforms` and
  `BloomShadeInputs` have no field names. A, B, C and D would each invent them. *Recommendation:* freeze them in T-003
  before the briefs; `BloomDrawKind` as a public enum of the nine drawn kinds ground, loop, pollen, plant, corolla,
  petals, trail, cursor and verdict with raw values 0 … 8, equal to `PG_PROGRAM`.
- **P2: The test system of the simulator suites is open.** Plan §Run-checks makes the tick quote `Test run with <n>
  tests` and says that XCTest's line means nothing. The lit suites of the sibling looks are XCTest: there the
  experience bundle prints `Executed 5 tests` (R03-G19-05, `sim-27-look-x`), and XCTest would not even run a function
  named `gpuMatchesTwin`. *Recommendation:* Swift Testing in all three suites, as `PhaseGardenStillTests` and the
  contract's names imply; write it into contracts/shaders.md.
- **P3: Three tests need seams that the contract does not name:** the frame without the petal parts, a broken snapshot
  handed to the drawing, and a forced build failure. *Recommendation:* internal seams under `#if DEBUG ||
  VISUALCORE_AUTOMATION`, with the names of the siblings: `drawOrderForTesting` and `useSnapshotForTesting(_:)`; the
  failure through the shared lifecycle. T-003 writes them down.
- **P4: Row 4 proves that `GhostTrail` is committed, not that it is right.** R03-G20-05 commits the lift first and runs
  its reference regression and `ghost-parity-27-x` afterwards. The spec asks for the four pieces "with their proofs
  green", and plan R1 for three other gates to be recorded before the lift. *Recommendation:* install after
  `ghost-present-r2`; ask for the green proofs, and for R03-G21-04's record, only at T-050. The ledger itself enforces
  R03-G21-04 alone. If a proof fails later, the affected rows here run again.
- **P5: Row 21 runs too early in the plan's order, and foreign commits can appear in it.** It reads commit messages, so
  before T-037's commit it cannot see that commit; and R03-G20-05's lift may well name this gate as a caller.
  *Recommendation:* run it right after the commit, as here; quote a foreign commit instead of failing the row; at the
  close read `git show --stat` of this gate's own commits.
- **P6: `PhaseGardenReplay` gives no state.** `verify` returns a Bool, so "replayed through `PhaseGardenReplay`" cannot
  draw anything. *Recommendation:* play `actions(for:in:)` on a `PhaseGardenPlay` and compile its gust loop, as
  R03-G18-05 does; correct the sentence in contracts/shaders.md.
- **P7: One digest literal or two.** `lookDigestOnTheSimulator` lies in another test target than the pin. Photon Orchard
  keeps a second literal there and had to change it in both places today. *Recommendation:* one literal. The simulator
  test prints the digest, and `PhaseGardenLookPinTests`, which row 23 runs on iOS too, compares it. The host line comes
  from `encodedFieldCounts`, since rows 9 and 10 do not run the pin suite.
- **P8: The vertex snippet does not clamp its indices.** contracts/shaders.md says that both twins clamp them, but its
  code reads `u_rise[i / 4][i % 4]` and `u_rise[j / 4][j % 4]` unclamped. *Recommendation:* clamp i to 0 … 5 and j to 0
  … 11 in the snippet; legal codes never reach the clamp.
- **P9: Paths without a named test.** `sceneReason`, the cut between two snapshots that disagree, and blooms in two
  ticks running stand in spec and plan, but in no test description. *Recommendation:* put them into
  `refusedCodesDrawDark`, `reduceMotionCutsAndHolds` and `ringFillsBeforeItOpens`, as here, so that the counts 23, 5, 9
  and 5 stay.
- **P10: The place of `transitionFrames` in the refusal order.** Its range 0 or 16 … 60 has a gap, which
  `FieldRangeCheck` cannot express. Pendulum Timeglass checks it after all plain ranges. *Recommendation:* the same
  here, and one clause in contracts/look.md §Refusals.
- **P11: The lift window has no named writers and fewer rows than the earlier lifts.** The plan does not say who writes
  source and tests; here A drafts the function, B its tests, and the lead forwards `doorShare`. No row runs the whole
  Parameters test target, scans the slow expressions of VisualCore or proves the README paragraph, which the spec
  promises. *Recommendation:* if the lift is due, add `held-params-all`, `held-type-check` and `held-readme` to
  contracts/held-share.md with the argvs of R03-G19-05's rows 6, 8 and 36. If `held-caller` exits 1 nothing is needed.
- **P12: Another gate can refresh the shared export between two of our runs.** The plan writes the hash beside the
  export but never reads it again. *Recommendation:* read `.export-head` before each of rows 22 … 26, as §Conventions
  says.
- **Note of 2026-12-27** (ruling R9 of R03-G22-05): R03-G20-05 installs `TickBlend.windowShare(_:from:to:)`.
  P2 and R2 of this gate are answered: `opening(hold:)` and `growth(hold:)` call it, T-R03G2105-028 … 032 find nothing
  to lift, and `held-caller` is read as "the shared function stands in HEAD".

## Hand-over (T-R03G2105-048, 2026-12-27)

- **R03-G21-06**: at least 10 frames between two cuts; the legibility of the pointer; the petal order seen from the play
  camera.
- **R03-G21-09**: pins the digest of the expanded shader sources and makes the visual replay golden.
- **R03-G21-10**: `qualityTiers` equal to the four rows of the look table, with its test; counts the petals of pg-041
  and pg-081 at full screen (research.md D12).
- **X-R03-G21**: every iOS 26.5 run (parity, digest, `stills-lit/ios26`, comparison within 2/255).
- **VisualCoreScenes**: the depth-tested class footprint of the still suite is a lift candidate; Pendulum Timeglass
  holds the other copy.
- The held share needed no lift here: R03-G20-05 brought `TickBlend.windowShare` (bf8f61303).

## Phase 9: Convergence

- [X] T-R03G2105-051 (lead) Check the vertex codes at every tick 0 … H of the five still levels, start and target
  (`PhaseGardenLookTests.swift`), under a counter of their own, per SC-R03G2105-003 (partial). Finding 1. — Verified
  2026-12-27: 90 scenes, 195,020 coded vertices, 0 wrong; `host-look-all-c1` 63 tests.
- [X] T-R03G2105-052 (lead) Give plan row 8 its record `host-build-r2`, and correct the documents: probe names that
  nobody prints, the argv and
  time of `held-caller`, the measured test time of 30 s, the band gains of T-019, the filter of the quickstart, and the
  sentences that still call `GhostTrail`, the held share or built things future, per T-R03G2105-048 (contradicts).
  Findings 2 … 8. — Verified 2026-12-27: `host-build-r2` exit 0; the places read again and corrected.
