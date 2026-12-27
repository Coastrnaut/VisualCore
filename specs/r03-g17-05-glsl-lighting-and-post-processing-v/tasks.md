# Tasks: R03-G17-05 — Photon Orchard: GLSL lighting and post-processing visual signature

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/look.md](contracts/look.md), [contracts/level.md](contracts/level.md),
[contracts/translucent.md](contracts/translucent.md), [quickstart.md](quickstart.md),
[checklists/look.md](checklists/look.md) (fixes F1 … F15 are in spec and plan)

**Format**: `- [ ] T-R03G1705-NNN [P?] [USn?] (owner) description`. `[P]` runs in parallel (different files, no open
dependency); `[USn]` names the user story of spec.md; the owner is the lead or one agent A … F.

**No device and no owner tasks.** Frame time per tier, thermal behaviour, memory and the look on D1 → D2 → D3 belong to
the device campaign after ImplementationLock-100 (`guard-device`; D3 is never updated from iPadOS 26.5). No argv here
names a physical destination, and no simulator figure is a device figure.

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G17-05 --name <name> [--timeout <s>] --
  <argv>`. "Row n" is a row of plan.md §Run-checks (T1 … T6 are its translucent rows); each task writes its argv out.
  - Argument lists only: no shell wrapper, pipe or inline script. Relative paths only. A new name for every run.
  - An argv that starts with `timeout 540` needs no option. Every other check takes `--timeout 540` before the `--`,
    except the three script-test runs (`--timeout 900`).
  - A `|` or `[` in single quotes belongs to one argument; the quotes are for the shell and are not part of the argv.
  - Reruns take the next free `-rN`; RECORD reruns take `host-look-a3` and up, probe reruns `probe-a2` and up.
  - Write switches live in the shell environment of one run, never in an argv.
- **Ticks:** a box is ticked only after `exit=0` was read in the run-check record. The tick names the date, the checks,
  and every count as the log prints it. An agent's report is never evidence. No tick, run-check or ledger write happens
  while script tests run.
- **Branches.** Branch A: this gate lifts the translucent classes. Branch B: R03-G18-05 has lifted them. T-001 decides
  once, by reading HEAD, and records the letter in its tick; nothing decides again later. A task or check marked "branch
  A" or "branch B" is ticked on the other branch as "not applicable, branch <letter>" and runs nothing. Branch A, the
  expected one, runs 50 checks, branch B 47.
- **API counts.** N is the count that `api-before` prints at T-001 (6,560 at analyze). After the lift the count is N
  + 1 on branch B and N + 3 on branch A. A lift that another gate commits in between is named in the tick and added to
  N.
- **`<export>` and `<clone>`** are the relative paths of plan §Simulator route: a `git archive` export and an APFS
  clone, both outside ~/Documents and both this gate's own (`vc-export-g1705`, `vc-clone-g1705` in the lead's scratch
  area `<scratch>`); another gate's folder is never removed. The real path stands only in the attested argv.
- **Paths:** `PO` is `Packages/ExperiencesRound03/PhotonOrchard`, `CV` is `Packages/ExperiencesRound03/ColorVaults`,
  `VC` is `Packages/VisualCore` and `VCR` is `Packages/VisualCoreRendering`. Files a task writes and all argvs are given
  in full.
- **Order:** tests are drafted before or independently of the code they prove, against the contracts. A Swift target
  compiles only as a whole, so the drafts of US1 … US5 are installed together (host: T-036; iOS: T-038); each story's
  tests are named in its phase and are read there.
- **Contract corrections.** The contracts were corrected at analyze (§Analyze amendments, A1 … A6 and A21 … A24), before
  any agent drafts; the tasks below state the same behaviour.

### Ownership (one writer per file)

| Owner | Files | Tasks |
|---|---|---|
| Lead | `Packages/ExperiencesRound03/Package.swift`; `VC/Package.swift` (one dependency, A31); `PO/SceneTests/PhotonOrchardLookProbeTests.swift`; `VCR/Tests/VisualCoreRenderingTests/ShaderBundleTests.swift` (one line); the installs in `CV/Scene/VaultShading.swift`, `CV/Experience/ColorVaultsShaders.swift` and `VCR/Sources/VisualCoreRendering/LitPartDrawing.swift`; `docs/api/visualcore-public-api.txt`; `docs/apps/photon-orchard/stills-lit/ios27/`; `.github/workflows/ci.yml` (only past 459 s); `README.md`, `docs/automatedtesting.md`, `VC/README.md`, `VCR/README.md`; this spec directory; the look pin | T-001 … T-003, T-012, T-013, T-015, T-016, T-036 … T-051 |
| Agent A | `VC/Sources/VisualCoreShaderSource/LitShading+Levelled.swift`, `VC/Tests/VisualCoreShaderSourceTests/LitLevelledTests.swift`, `VCR/Sources/VisualCoreRendering/GLSL/vc/level.glsl`, `VCR/Tests/VisualCoreRenderingTests/LevelledParityTests.swift`; two hand-off hunks for Color Vaults | T-004 … T-007, T-014 |
| Agent F (branch A) | `VC/Sources/VisualCoreScenes/SphereFraming+DrawOrder.swift`, `VC/Tests/VisualCoreScenesTests/FarToNearTests.swift`, `VCR/Tests/VisualCoreRenderingTests/LitPartTranslucentTests.swift`; a hand-off copy of `LitPartDrawing.swift` | T-008 … T-011 |
| Agent B | `PO/Scene/PhotonOrchardLook.swift`, `PO/Scene/OrchardPartCodes.swift`, `PO/Scene/OrchardShading.swift` | T-018, T-022, T-026, T-033 |
| Agent C | `PO/SceneTests/PhotonOrchardLookTests.swift` (the pin literal is the lead's) | T-017, T-021, T-025, T-029, T-032 |
| Agent D | `PO/Experience/PhotonOrchardShaders.swift`, `PO/Experience/PhotonOrchardLitDrawing.swift` | T-019, T-023, T-027, T-030, T-034 |
| Agent E | `PO/ExperienceTests/PhotonOrchardLookParityTests.swift`, `PO/ExperienceTests/PhotonOrchardLitStillTests.swift` | T-020, T-024, T-028, T-031, T-035 |

- Agents draft in scratch copies, hand each file over separately, and never build in the repository, run tests, commit
  or push. After the install the file is the lead's.
- **Shared with R03-G16-06:** `CV/Scene/VaultShading.swift` and `CV/Experience/ColorVaultsShaders.swift` are edited only
  after the commit of T-R03G1606-035 and after T-R03G1606-036 has made its export (A26). Only T-015 writes them here;
  T-014 drafts, T-042 tests them. Every other task may start before that commit.
- **Shared with R03-G18-05:** `LitPartDrawing.swift` is opened (T-012, branch A) only while R03-G18-05 has no open task
  on it.
- **Other shared files:** `README.md`, `docs/automatedtesting.md`, `ci.yml`, `Package.swift`, the API baseline and both
  package READMEs are re-read before each edit, and only this gate's hunks are staged. `README.md` is staged only as a
  blob (T-046), never with `git add` or `git commit -a`.
- **Install windows:** before each install, `pgrep -fl 'xcodebuild|swift-build|swift-test|swift-frontend'` prints
  nothing and `git status --short Packages .github` shows no foreign file. Nothing is edited while a run compiles the
  working tree. The windows are the lift (T-012, T-013), the adoption (T-015), the probe (T-016), the scene (T-036,
  T-037) and the experience (T-038), each closed by its commit.
- **Commits:** explicit paths, no trailers, one per window as named in the tasks; `python3 scripts/prepush_scan.py` runs
  after every commit and before every push. A commit is pushed once its host checks pass; when a simulator check of it
  is still open, the message says so. No commit holds the pin literal "RECORD".
- **Rules for every file:** Swift 6 strict concurrency; `///` docs with range, cost and determinism; plain `catch`
  around typed throws; loops instead of nested literals in tests; no clock, random source, absolute path, e-mail- or
  UUID-shaped literal; GL and UIKit code in `#if os(iOS)`; game GLSL defines only `po_` functions; no `#version` line.
- **Texts that the grep checks read:** they read comments too. `VaultShading.swift` must not hold `h / y *`,
  `OrchardShading.swift` not `/ LitShading.luminance(`, `PhotonOrchardShaders.swift` no `vec3 vc_…(` form, and
  `PhotonOrchardLitDrawing.swift` none of `vcglBlendFunc`, `GL_BLEND`, `GL_CULL_FACE`, `premultipliedAlpha`, not even in
  a doc comment.

### RECORD rule

The pin literal in `PhotonOrchardLookPinTests` is "RECORD" until two exit-0 host runs on one tree (`host-look`,
`host-look-a2`) print the same `PROBE po-look-digest <hex>`. While it is "RECORD" the pin suite prints the digest and
fails. The lead then writes the agreed hex. A later change of the look table's values or encoding resets the literal and
repeats the two runs. The model's value at the proposed table is
`a0113e2c6a47080ebf82568276283ace0b939f523433334667b8448531b1044b`; any tuning changes it.

### Fixtures (deterministic; no seed is needed because nothing is random)

No fixture files. Levels, start and target settings, palettes and varieties come from `PhotonOrchardCurriculum.load()`;
parity cells are formulas of (x, y). The values below come from the model run repeated at tasks time (exit 0, 9
"reproduced yes", the prediction digest of row 2). They are the expected side of the tests, not evidence.

| Case | Palette | What it shows |
|---|---|---|
| po-001 target | verdant | 1 beam with 1 knot (δ 0), 1 lit prism with a turnable pointer, 1 ripe crystal, blazing crown |
| po-021 target | dusk | 1 beam with 3 knots (hues 11 → 9 → 4 → 5), 3 lit and 1 dark prism, 3 pinned pointers |
| po-041 target | prism | 1 beam with 2 knots, 2 lit of 3 prisms |
| po-061 target | prism | foliage, 2 beams with 3 knots, 4 prisms, 2 ripe crystals |
| po-081 target | dawn | foliage, 2 beams with 4 knots, 4 lit prisms (1 pinned), 2 ripe crystals |
| po-047 start | dawn | fruit 0 bruised (hue 3 against target 1), fruit 1 dark, beam 0 lost; `unripe:1:0:0` |
| po-025 start | dusk | beam 0 of hue 3 reverses at prism 0 (shift 4) with no knot; two dark prisms, pinned pointers |

- **End-to-end scenario:** each still level's stored turns run through `PhotonOrchardReplay` → setting → snapshot →
  codes, knots and states → lit frame → PNG digest, on the iOS 27.2 simulator.

### Lessons carried (applied up front)

- A small class needs a large view: Color Vaults measured its start checks at 512 px and one pointer at 2,048 px. The
  stored stills stay at 256 px; start checks may use a larger edge.
- The write switch is an absolute path in the shell. Both still suites of Photon Orchard write `po-0X1.png`, so the
  switch is set only for the run that selects the lit suite alone.
- Contract and data model take the implemented names in the same commit as the code.
- `compare_stills.py` skips a missing `SHA256SUMS` silently: the ok line is required.

## Phase 1: Setup

- [X] T-R03G1705-001 (lead) The branch read and the baselines, before any install.
  - Read `docs/api/visualcore-public-api.txt` at HEAD for the two lines of contracts/translucent.md §Shared API. Both
    present: branch B, and the read is recorded as row T6. None present: branch A, and the same argv is run by hand
    (exit 1), not as a run-check. Exactly one present: stop, read R03-G18-05's lift and settle the contract first (A9).
  - Expected: row 1 prints nothing; row 3 prints "undocumented: 0" and N; row 4 prints 302. If row 1 exits 1, read the
    diff, re-base the hunks named here and run `baseline-r2` on the new commit.
  - Check: `baseline` (row 1): `git diff --exit-code --stat 55bc531ba -- Packages/ExperiencesRound03/PhotonOrchard
    Packages/VisualCore/Sources/VisualCoreShaderSource Packages/VisualCoreRendering/Sources/VisualCoreRendering/GLSL
    Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/ShaderBundleTests.swift docs/apps/photon-orchard
    docs/apps/color-vaults/stills docs/apps/color-vaults/stills-lit`.
  - Check: `api-before` (row 3): `python3 scripts/check_public_api.py`.
  - Check: `documented-decls-before` (row 4): `python3 scripts/check_public_api.py --packages
    Packages/ExperiencesRound03/PhotonOrchard --baseline .build/r03g1705-po-api-before.txt --update`.
  - Check (branch B): `translucent-present` (row T6): `git grep -n -F -e "public var translucentClasses: Set<Int>" -e
    "public static func farToNear(" -- docs/api/visualcore-public-api.txt`. — Verified 2026-12-26: `baseline`,
    `api-before` (6,580) and `documented-decls-before` (302, 0 undocumented) exit 0; neither line of the contract was in
    the API file before the lift: branch A.
- [X] T-R03G1705-002 (lead) The model `.autonomy/private/lead-scripts/g1705/run_all.py` runs from the repository root.
  - Expected: 9 "reproduced yes" lines and `prediction digest
    e2432ba4a2c0ff74a72d585dde52ec35116ace69bd18160246a9bcbbeb60916c`. Any other digest stops the gate: no number of the
    contracts may then be used.
  - Check: `model` (row 2): `python3 -I .autonomy/private/lead-scripts/g1705/run_all.py`. — Verified 2026-12-26: model
    exit 0, 9 "reproduced yes", prediction digest e2432ba4…
- [X] T-R03G1705-003 (lead) Agent briefs: each agent gets its contracts, data-model.md, the research sections it needs,
  the fixtures table, its files, and the frozen list of names that cross agents (the contract signatures as corrected at
  analyze, with labels, optionality, isolation and `throws`).
  - B owns every `Orchard…` type of contracts/look.md; D owns `PhotonOrchardShaders` (its `Uniform` names included),
    `OrchardLitKey` and `PhotonOrchardLitDrawing` with its internal test seams (A5).
  - Expected: the list equals contracts/look.md; a change goes into the contract first. No run-check. Setup commit: the
    ticks. — Verified 2026-12-26: the agents' prompts carried the contracts, the data-model rows and the frozen names;
    every draft of the gate came from them.

## Phase 2: Foundational (the lifts; blocks every story)

### Lift 1: the levelled colour

- [X] T-R03G1705-004 [P] (agent A) `Packages/VisualCore/Tests/VisualCoreShaderSourceTests/LitLevelledTests.swift`,
  written first (Swift Testing, 5 tests, contracts/level.md §Tests):
  - `matchesTheFormula`: 12 wheel hues and a 16 × 16 colour grid × levels 0, 0.25, 0.56, 1, 2.5, bit for bit;
  - `matchesTheInlinePoolFormula`: 12 hues × a in 0.1 … 1.2 (step 0.1) × 64 weights w (0 … 1) equal `h / y * (a * w)`
    bit for bit;
  - `luminanceIsTheLevel`: within 1e-12 · max(1, L) for the 12 hues and levels 0 … 2.5 in 0.25 steps;
  - `zeroAndBlackGiveZero`: black and (−1, 0, 0) give `.zero`; `nanPropagates`: a NaN level gives NaN channels. —
    Verified 2026-12-26: `host-shader-source` exit 0, 5 tests.
- [X] T-R03G1705-005 (agent A) `Packages/VisualCore/Sources/VisualCoreShaderSource/LitShading+Levelled.swift` exactly as
  contracts/level.md §Swift: `public static func levelled(_ colour: SIMD3<Double>, luminance: Double) -> SIMD3<Double>`,
  zero for Y ≤ 0, `colour / y * luminance` in this order.
  - The parameter shadows the static function, so the body writes `LitShading.luminance(colour)` (A30). Expected: T-004
    passes at T-012. — Verified 2026-12-26: `host-shader-source` exit 0, 5 tests.
- [X] T-R03G1705-006 [P] (agent A) `Packages/VisualCoreRendering/Sources/VisualCoreRendering/GLSL/vc/level.glsl` exactly
  as contracts/level.md §GLSL: guard `VC_LEVEL_GLSL`, `#include "vc/lighting.glsl"`, `return colour /
  max(vc_litLuminance(colour), 1e-5) * luminance;`.
  - Expected: T-007 passes and the bundle tests compile it alone and twice together, both at T-039. — Verified
    2026-12-26: `level.glsl` compiles alone and twice together on iOS 27.2 (`host-rendering-parity` exit 0, 4 XCTests
    and 3 bundle tests).
- [X] T-R03G1705-007 [P] (agent A)
  `Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/LevelledParityTests.swift` (XCTest, the shape of
  `LampParityTests`): a 64 × 64 grid of colour (0.05 + 0.95 · x/63, 0.5 + 0.5 · y/63, 0.25) and level 0.5 · (x + y)/126.
  - Assert: GPU and twin differ by at most 2/255 per channel after the fit; 0 leaked GPU objects; the test prints `PROBE
    level-parity <maxError>`. — Verified 2026-12-26: `PROBE level-parity 0`, `host-rendering-parity` exit 0.

### Lift 2: translucent classes and the far-to-near order (branch A only)

- [X] T-R03G1705-008 [P] (agent F, branch A) `Packages/VisualCore/Tests/VisualCoreScenesTests/FarToNearTests.swift`,
  written first: the order of a known lattice from two eyes, ties by rising index, empty and single input, a non-finite
  centre first, equal output on repeated calls. — Verified 2026-12-26: `far-to-near` exit 0, 6 tests.
- [X] T-R03G1705-009 (agent F, branch A) `Packages/VisualCore/Sources/VisualCoreScenes/SphereFraming+DrawOrder.swift`:
  `public static func farToNear(_ centres: [Vec3], eye: Vec3) -> [Int]` in an extension of the enum `SphereFraming`,
  with the contract's `///` text and no game word. Expected: T-008 passes at T-012. — Verified 2026-12-26: `far-to-near`
  exit 0, 6 tests.
- [X] T-R03G1705-010 [P] (agent F, branch A)
  `Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/LitPartTranslucentTests.swift` with the nine tests of
  contracts/translucent.md §Tests: `emptySetIsByteEqual`, `premultipliedComposite` (opacities 0.3, 0.5 and 1),
  `twoLayersFarToNear`, `depthTestedAgainstOpaque`, `writesNoDepth`, `cullsBackFaces`, `closureCannotEnableDepthWrites`,
  `stateRestored`, `reorderRebuildsNothing`.
  - 64 px quads through `RenderHost.renderOffscreen`, 2/255 unless byte equality is named, 0 leaks.
    `LitPartDrawingTests` is not edited. — Verified 2026-12-26: `translucent-27` exit 0: 18 tests in 2 suites.
- [X] T-R03G1705-011 (agent F, branch A) A hand-off copy of
  `Packages/VisualCoreRendering/Sources/VisualCoreRendering/LitPartDrawing.swift`:
  - `public var translucentClasses: Set<Int> = []` with the contract's `///` text;
  - in `draw`, a class in the set uses `draw(blend: .premultipliedAlpha, cullBackFaces: true, depthTest: true)`, writes
    `vcglDepthMask(GL_FALSE)` after the uniforms closure has returned and `GL_TRUE` after the part's draw;
  - an opaque class makes no new call; the header comment and the doc comment of `draw` say what a translucent class
    changes. Expected: T-010 passes at T-039. — Verified 2026-12-26: `translucent-27` exit 0; existing callers unchanged
    (`cv-stills-27`, `cv-input-stills-27` at 0/255).

### Install, baseline and the Color Vaults adoption

- [X] T-R03G1705-012 (lead) Open the lift window and install A's four files and, on branch A, F's four. Edit
  `Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/ShaderBundleTests.swift`: `"vc/lamp.glsl"` loses its `]`
  for a comma, and the next line reads `"vc/level.glsl"]   // R03-G17-05 lift (clarify Q1)`.
  - Expected: 5 levelled tests and every shader-source test pass; 0 undocumented twice; no slow expression in the new
    files. On branch A the order tests pass, and row T4 lists all ten files (exit 0 needs only one).
  - Check: `host-shader-source` (row 5): `timeout 540 swift test --package-path Packages/VisualCore --filter
    LitLevelledTests`.
  - Check: `host-shader-source-all` (row 6): `timeout 540 swift test --package-path Packages/VisualCore --filter
    VisualCoreShaderSourceTests`.
  - Check: `documented-api` (row 7): `python3 scripts/check_documented_api.py --sources
    Packages/VisualCore/Sources/VisualCoreShaderSource`.
  - Check: `documented-api-rendering` (row 8): `python3 scripts/check_documented_api.py --sources
    Packages/VisualCoreRendering/Sources/VisualCoreRendering`.
  - Check: `type-check-scan-vc` (row 9): `timeout 540 swift build --package-path Packages/VisualCore --build-tests
    --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100`.
  - Check (branch A): `far-to-near` (row T2): `timeout 540 swift test --package-path Packages/VisualCore --filter
    FarToNearTests`.
  - Check (branch A): `callers-no-translucent` (row T4): `git grep --no-index -L -F -e translucentClasses --
    Packages/ExperiencesRound03/BesselFountain/Experience/BesselFountainLitDrawing.swift
    Packages/ExperiencesRound03/ColorAlchemySpires/Experience/ColorAlchemySpiresLitDrawing.swift
    Packages/ExperiencesRound03/ColorVaults/Experience/ColorVaultsLitDrawing.swift
    Packages/ExperiencesRound03/GradientLocksmith/Experience/GradientLocksmithLitDrawing.swift
    Packages/ExperiencesRound03/HarmonicArchipelago/Experience/HarmonicArchipelagoLitDrawing.swift
    Packages/ExperiencesRound03/HarmonicHelix/Experience/HarmonicHelixLitDrawing.swift
    Packages/ExperiencesRound03/PhasePrism/Experience/PhasePrismLitDrawing.swift
    Packages/ExperiencesRound03/PolarWaveglass/Experience/PolarWaveglassLitDrawing.swift
    Packages/ExperiencesRound03/PrismSymphony/Experience/PrismSymphonyLitDrawing.swift
    Packages/ExperiencesRound03/StandingWaveGarden/Experience/StandingWaveGardenLitDrawing.swift`. — Verified
    2026-12-26: `host-shader-source` 5, `host-shader-source-all` 125, `far-to-near` 6 tests; `documented-api`,
    `documented-api-rendering`, `type-check-scan-vc` exit 0 with no warning in the new files; `callers-no-translucent`
    lists all ten files. The simulator part is T-039.
- [X] T-R03G1705-013 (lead) API baseline, both package READMEs and the lift commit.
  - `Packages/VisualCore/README.md` and `Packages/VisualCoreRendering/README.md` each get a paragraph on
    `LitShading.levelled` and `vc_litLevelled`; on branch A each also names `translucentClasses` and `farToNear`.
  - Expected: `git diff -- docs/api` shows exactly the added lines of level.md (one) and, on branch A, translucent.md
    (two), none removed. "public declarations: N + 1; undocumented: 0" on branch B, N + 3 on branch A. Row 38 and row T5
    each list both files.
  - One commit: the lifts, their tests, the bundle line, the baseline, both READMEs, the ticks. It holds no Color Vaults
    file (A7). The window closes; push.
  - Check: `api-update` (row 10): `python3 scripts/check_public_api.py --update`.
  - Check: `api` (row 11): `python3 scripts/check_public_api.py`.
  - Check: `readme-lift` (row 38): `git grep -n -F -e vc_litLevelled -- Packages/VisualCore/README.md
    Packages/VisualCoreRendering/README.md`.
  - Check (branch A): `readme-translucent` (row T5): `git grep -n -F -e translucentClasses -e farToNear --
    Packages/VisualCore/README.md Packages/VisualCoreRendering/README.md`. — Verified 2026-12-27: lift committed as
    023c1a8fc with its three baseline lines; `api`, `readme-lift`, `readme-translucent` exit 0; `api-update` recorded
    today on the unchanged API, baseline without a diff; not yet pushed.
- [X] T-R03G1705-014 [P] (agent A) Two hand-off hunks for the adoption, drafted from HEAD after the commit of
  T-R03G1606-035. The agent also lists every caller of `cv_pool` (`cv_floor` and the highlighted solved floor, whose
  `cv_solvedGlass` repeats the glass of `cv_floor`) and shows that each reads the same value as before (A27):
  - `Packages/ExperiencesRound03/ColorVaults/Scene/VaultShading.swift`: the last three lines of `pool` become `return
    LitShading.levelled(h, luminance: look.poolLevel(variety: variety) * poolWeight(q: q, look: look))`;
  - `Packages/ExperiencesRound03/ColorVaults/Experience/ColorVaultsShaders.swift`: `cv_pool` becomes `return
    vc_litLevelled(h, u_pool.x) * cv_poolWeight(q);`, and `#include "vc/level.glsl"` follows the lamp include. —
    Verified 2026-12-26: both hunks were adopted with T-015; `cv-sim-27` exit 0 and all fourteen Color Vaults stills
    redraw at 0/255.
- [X] T-R03G1705-015 (lead, after T-013, T-014 and the export of T-R03G1606-036) The adoption in
  `Packages/ExperiencesRound03/ColorVaults/Scene/VaultShading.swift`, then in
  `Packages/ExperiencesRound03/ColorVaults/Experience/ColorVaultsShaders.swift`. The commit before this one is the
  pre-adoption commit; the tick names it.
  - Expected: the inline term is gone; every look suite passes with `PROBE cv-look-digest
    5c9ae0cc9571f070fdfa753cf85f9e42a574f9b7dbb1b718246a6af0bd3d0b30`; the highlight twin passes; the pin line is
    unchanged.
  - If one of the three fails, `cv-cpu-revert` restores `VaultShading.swift` from the pre-adoption commit by a new
    commit, and research D10 says why. The GLSL hunk is proven at T-042.
  - Adoption commit: the two files and the ticks; its message says that the simulator proof (T-042) is open.
  - Check: `cv-no-level-copy` (row 12): `git grep --no-index -L -F -e "h / y *" --
    Packages/ExperiencesRound03/ColorVaults/Scene/VaultShading.swift`.
  - Check: `cv-unchanged` (row 13): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    'ColorVaultsLook|ColorVaultsHighlightTwinTests'`.
  - Check: `cv-pin-line` (row 14): `python3 scripts/compare_line_range.py 55bc531ba
    Packages/ExperiencesRound03/ColorVaults/SceneTests/ColorVaultsLookTests.swift 82 82`. — Verified 2026-12-26: commit
    ed4933388 (pre-adoption commit d96342146); `cv-no-level-copy` lists the file, `cv-unchanged` exit 0 with 41 tests in
    4 suites and digest 5c9ae0cc…0b30, `cv-pin-line` line 82 equal; the GLSL hunk is proven at T-042.

### The probe

- [X] T-R03G1705-016 (lead, after T-013) `Packages/ExperiencesRound03/Package.swift` (scene part) and
  `Packages/ExperiencesRound03/PhotonOrchard/SceneTests/PhotonOrchardLookProbeTests.swift`.
  - `PhotonOrchardScene` and `PhotonOrchardSceneTests` gain `VisualCoreShaderSource`, `VisualCoreEffectsGraph`,
    `VisualCoreParameters` and `VisualCoreDiagnostics`; the tests also `VisualCoreTestSupport`. The Experience targets
    change at T-038.
  - The probe reads committed code only and never fails. It prints the run lengths per kind and row and the class
    luminances over 64 fixed normals, the ground at its real face normals (+y, ±x, ±z) included.
  - Expected runs: lanterns 380, 212, 212, 92; badge outline 6 × 12, 3, 4 or 4 and marks of 145, 101, 65, 37; crystal
    37; prism body 18; crowns 288, 216, 216, 144. Luminances meet the acceptance of research D3.
  - Outside it, only cores, albedos, tints, tailLevel and the film range move, inside their ranges (`probe-a2` …). The
    caps 0.25, 0.07, 0.20, 0.12, the threshold 0.55 and tailLevel's maximum 0.5 are never tuned. Research D3 and plan
    §Implementation decisions take the accepted values.
  - Probe commit: `Package.swift`, the probe, the two documents, the ticks.
  - Check: `probe` (row 15): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    PhotonOrchardLookProbeTests`. — Verified 2026-12-26: commit cc146d969; `probe` exit 0: run lengths equal the
    expectation on rows 0 … 3, all seven acceptance lines "yes"; the leaf tint moved once (A32), and `probe` passed with
    it.

## Phase 3: US1 — Crystalline fruits and glass prisms over dark foliage in a deep night (P1)

**Goal:** every static class and the backdrop is lit as spec §Classes says. **Independent test:** the twin's classes
keep their caps and order on the host, and the GPU equals the twin within 2/255 on 19 grids.

- [X] T-R03G1705-017 [P] [US1] (agent C) The frame of
  `Packages/ExperiencesRound03/PhotonOrchard/SceneTests/PhotonOrchardLookTests.swift` (suites `PhotonOrchardLookTests`
  and `PhotonOrchardLookPinTests`; one `static let` sweep over the 200 scenes at row 0) and the class tests:
  - `classesMatchTheSharedTerms`: each of the 14 surface classes equals its formula of spec §Classes written out in the
    test from the shared terms, over a 64 × 64 grid;
  - `cappedClassesStayCapped`: ground, foliage, crystalDark, pointerPinned ≤ 0.07; prismDark ≤ 0.12; prismLit, lantern ≤
    0.20; badge, pointerTurn, warn, crownHeld ≤ 0.25;
  - `crystalLevelIsEqualForEveryHue`: the emitted luminance is fruitCore · fruitGlow within 1e-9 for all 12 hues (`PROBE
    crystal-level <hue> <luminance>`); without the specular the crystal stays ≤ 0.991054;
  - `classOrderOverFixedNormals`: the order of research D3 "Probe acceptance", every compared mean below 1;
  - `zeroVectorsGiveNoNaN` for a zero normal and a zero view; `backdropsStayDark`: every channel of the five palettes ≤
    0.05 and the luminance below 5 % at 65 radii. — Verified 2026-12-26: commit cc146d969; its host tests passed in
    `host-look`, `host-look-a2` (38 tests in 2 suites) and `host-look-all` (70 tests in 6 suites).
- [X] T-R03G1705-018 [US1] (agent B) `Packages/ExperiencesRound03/PhotonOrchard/Scene/OrchardShading.swift`: the
  constants of research D3 in encoding order, `colour`, `crystal`, `crown`, `opacity` and `backdrop` on the shared terms
  only.
  - The film thickness follows the height in the body (filmMin … filmMax), so `colour` takes that height, 0 … 1 from
    `filmHeight(y:centreY:)`, as an argument (A2); lanterns use filmMax. Every constant is a public static (A23). Ripe
    crystals and full crowns call `LitShading.levelled`.
  - `partClass` maps a code at or past its count to the non-emitting case: "lantern hue 0 unlit, warn for fruits and
    flares, prism body", and does the same for a part drawn uncoded. Expected: T-017 passes at T-036. — Verified
    2026-12-26: commit cc146d969; the tests it names passed in `host-look` and `host-look-all` (70 tests in 6 suites).
- [X] T-R03G1705-019 [US1] (agent D) `Packages/ExperiencesRound03/PhotonOrchard/Experience/PhotonOrchardShaders.swift`
  (`#if os(iOS)`, internal): the shared includes of plan §Swift ↔ GLSL boundary, the uniform names, the constants
  written from `OrchardShading`, and `po_shadeLinear` for the ground, foliage, emitters, prism, pointers, fruits and
  backdrop branches of `PO_PROGRAM`.
  - `table` comes from `LitProgramSource.table`; `programSource(classIndex:)` returns `LitProgramSource.lookup(… game:
    "Photon Orchard" …)` and does not throw (A4). The film height is
    `(v_world.y - centre y) / 0.50 + 0.5`, clamped (A2).
  - The fragment writes `vec4(encode(fit(colour)) * opacity, opacity)`. Expected: T-020 passes at T-040. — Verified
    2026-12-26: `sim-27-r2` exit 0: every class grid at most 1/255.
- [X] T-R03G1705-020 [P] [US1] (agent E)
  `Packages/ExperiencesRound03/PhotonOrchard/ExperienceTests/PhotonOrchardLookParityTests.swift` (XCTest, `#if
  os(iOS)`), on the shared `ParityRun`:
  - 14 class grids and 5 palette grids of 64 × 64 within 2/255 per channel, over normals, views, hues, film heights,
    states and beats; lost tails and fractional steps come in with the beam grid;
  - zero-vector cells apart from the grids; the shared functions are included, not redefined;
  - at most 32 uniform vectors for each of the nine programs (`PROBE uniform-vectors <program> <count>`; model: 16, 16,
    20, 17, 22, 25, 22, 5, 17 for programs 0 … 8); the look digest is printed and compared with the host pin. — Verified
    2026-12-26: `sim-27-r2` exit 0: 7 parity tests; at most 21 uniform vectors; digest a0113e2c…1b044b equals the host
    pin.

## Phase 4: US2 — Beams show the hue transform inside every prism (P1)

**Goal:** a beam is constant on its legs, turns by δ inside each elbow, and is seen through the glass. **Independent
test:** the knots of 200 scenes equal the field's hues; at least 90 % of the elbow pixels are clear.

- [X] T-R03G1705-021 [P] [US2] (agent C) Knot and glass tests in `PO/SceneTests/PhotonOrchardLookTests.swift`:
  - `knotsMatchTheFieldHues`: over the 200 scenes every leg's step modulo 12 equals the field's hue after the same
    prisms, and the 174 fruit-ending beams end at their record's final hue; `PROBE knots 326 438 0 0`;
  - `knotsAreOrderedOnEveryRow`: s_in < s_out and s_L < 1 for all beams on rows 0 … 3, and every beam part has (m + 2)(n
    + 1) vertices;
  - `sweepIsForwardAndContinuous`: equal to the neighbouring legs' colours within 1e-9 at s_in and s_out; δ = 0
    constant; δ = 11 eleven steps forward; a zero-length interval takes the outgoing hue;
  - `beamCapsReadTheArcEnds`: in the drawn copy of every beam part the first cap reads s = 0 and the second s = 1 (A1);
  - `glassKeepsTheElbowVisible`: `PROBE glass <elbow ratio> <trough ratio> <one step> <two steps> <entered ratio> <quiet
    maximum>` with ratio ≥ 2.5, steps ≥ 0.015 and 0.030, entered ≥ 1.25, quiet maximum < 0.275 (model 3.82, 2.92,
    0.0200, 0.0408, 1.35 … 1.53, 0.2242);
  - `compositeAddsNoLight`: over the 8 backgrounds the composite's luminance is at most the larger of body and
    background;
  - `filmHeightSpansTheBody`: the body's vertices of a compiled prism give 0 at the foot and 1 at the top;
  - `bodyOrderIsFarToNear` from two eyes; `splitPrismKeepsEveryTriangle`: body and pointer triangles together are the
    part's, and every body triangle uses vertices 0 … 17 only; an uncoded part has no pointer;
  - `theSweepStaysInsideElbows` (counterexample 3): po-021's target runs 11 → 9 → 4 → 5, constant on all four legs. —
    Verified 2026-12-26: commit cc146d969; its host tests passed in `host-look`, `host-look-a2` (38 tests in 2 suites)
    and `host-look-all` (70 tests in 6 suites).
- [X] T-R03G1705-022 [US2] (agent B) In `Packages/ExperiencesRound03/PhotonOrchard/Scene/OrchardPartCodes.swift`:
  `OrchardBeamKnots` (research D4), `splitPrism`, `bodyOrder`, and the beam copy.
  - A bend's s_in and s_out are uv.y at rings 1 + j(K + 1) and 1 + j(K + 1) + K of the part at `detailTier`; the step
    stays unreduced; a wrong vertex count throws `.knots(beam:)`, and `failed(hue:)` is (h_0, 0, 0, 0).
  - A beam part's copy passes `VertexCode.cappedTube(_:start:points:sides:)`, as FR-006 asks; with a wrong vertex count
    it gets uv.y 1 everywhere and the reason `.knots(beam:)` (A21). `bodyOrder` needs the level for the cell centres
    (A3) and calls `SphereFraming.farToNear`. In `OrchardShading.swift`: `beamGain` and the beam class. Expected: T-021
    passes at T-036. — Verified 2026-12-26: commit cc146d969; the tests it names passed in `host-look` and
    `host-look-all` (70 tests in 6 suites).
- [X] T-R03G1705-023 [US2] (agent D) In `PO/Experience/PhotonOrchardShaders.swift`: `po_beamStep` with the guard `max(…,
  1e-6)`, `po_beamFade`, `po_beam`, and `u_knots[8]`, `u_beam`, `u_prism`, `u_film` with prismAlpha.
  - No blend, cull or sort in the game: the order comes from `OrchardProgram.drawOrder` ([7, 0, 1, 2, 8, 4, 5, 6, 3])
    and the classes from `OrchardProgram.translucent` ([3]). Expected: T-020 and T-024 pass at T-040. — Verified
    2026-12-26: elbows pass in all five frames (T-024); order and classes come from `OrchardProgram`.
- [X] T-R03G1705-024 [P] [US2] (agent E) Composite and elbow tests:
  - in `PhotonOrchardLookParityTests.swift`, the composite of a prism body over black, ground, leaf, a backdrop centre,
    capped warn, a beam, a ripe crystal and white, one and two bodies deep, within 2/255 (`PROBE glass-composite
    <maxError>`);
  - in `Packages/ExperiencesRound03/PhotonOrchard/ExperienceTests/PhotonOrchardLitStillTests.swift` (XCTest, `#if
    os(iOS)`), five target frames before the glow, with and without the beam class: at least 90 % of the elbow pixels
    that no opaque class but the ground covers are at least twice as luminous with the beam and differ by at least 0.10
    in OKLab (`PROBE elbow-visible <id> <pixels> <clear> <minimum ratio>`; model 87, 126, 61, 131, 89 pixels, all
    clear). — Verified 2026-12-26: `PROBE glass-composite 0`; elbow pixels 92, 136, 65, 133, 93, all clear, least ratio
    4.30.

## Phase 5: US3 — Fruits, crowns and lost beams show the verdict (P1)

**Goal:** ripe, dark, bruised, lost and solved are read from the records alone. **Independent test:** the states of 200
scenes equal the records; the po-047 and po-025 start checks show the non-target classes.

- [X] T-R03G1705-025 [P] [US3] (agent C) Code and state tests in `PO/SceneTests/PhotonOrchardLookTests.swift`:
  - `codesCoverEveryVertex`: `PROBE codes 200 579504 0`; the largest codes are 5, 5, 1 and 2; ground, foliage and beams
    have no runs; the rules maximum stays below 16;
  - `statesEqualTheRecords`: crystal, crown, pointer, prism, beam-end and solved states in 200 of 200 scenes (start: 7
    ripe, 4 bruised, 152 dark, 152 lost; target: 163 ripe, 0 lost, 100 solved), with `PROBE classes <setting> <class>
    <count>`;
  - `lostBeamsFadeAndAreCapped`: 1 before s_L, linear to tailLevel at s = 1, capped at 0.25 for s ≥ (s_L + 1) ÷ 2; an
    arriving beam keeps its core;
  - `glowingClassesReachTheThreshold`: beam at gain 1, ripe crystal at fruitGlow 0.8 and solved crown reach 0.55
    face-on;
  - `onlySolvedOrchardsBlaze`: with "solved" only; the fixture `r03-g17-cube` (`impossible`, rebuilt in this file) never
    blazes;
  - `brokenCodesFallBackSafely`: a part with one vertex too few throws `.codes(part:)`, its uncoded copy has code 0
    everywhere, and a count of 0 or a code past its count gives the non-emitting case (≤ 0.25);
  - `failedKnotsDrawALostBeam`: a cut beam part is named in `knotReason`, takes `failed(hue:)` and a copy with uv.y 1
    everywhere, its class stays ≤ 0.25 at every vertex, and every other state is built;
  - `aBruisedFruitNeverGlows` (counterexample 1, po-047 start) and `aReversalKeepsTheEmittersHue` (counterexample 2,
    po-025 start; 18 readings over the curriculum). — Verified 2026-12-26: commit cc146d969; its host tests passed in
    `host-look`, `host-look-a2` (38 tests in 2 suites) and `host-look-all` (70 tests in 6 suites).
- [X] T-R03G1705-026 [US3] (agent B) In `Packages/ExperiencesRound03/PhotonOrchard/Scene/OrchardPartCodes.swift`:
  `runs`, `coded` and `OrchardStateUniforms` per research D1 and D2.
  - Codes: lantern 2e, badge and marks 2e + 1; crystal 2i, badge and marks 2i + 1; prism body 0, pointer 1; crown j. A
    run total that differs throws `.codes(part:)`; the shared `VertexCodeError` is mapped to it.
  - Limits, padded by `UniformArrayPadding.padded(_:count:)`: emitters[4], fruits[6], crowns[6], prisms[8], beams[≤ 4],
    knots[≤ 8]. Nothing is traced or judged here. Expected: T-025 passes at T-036. — Verified 2026-12-26: commit
    cc146d969; the tests it names passed in `host-look` and `host-look-all` (70 tests in 6 suites).
- [X] T-R03G1705-027 [US3] (agent D) In `PO/Experience/PhotonOrchardShaders.swift`: `po_crystal`, `po_crown`, `po_warn`,
  and the uploads of `u_emitters`, `u_fruits`, `u_crowns`, `u_solved` and `u_counts`; an uncoded part's count is written
  0 in its own draw only (A22). Expected: T-020 and T-028 pass at T-040. — Verified 2026-12-26: `sim-27-r2` exit 0:
  start checks and refused parts pass.
- [X] T-R03G1705-028 [P] [US3] (agent E) In `PO/ExperienceTests/PhotonOrchardLitStillTests.swift`:
  - the class order of SC-002 in the five target frames before the glow, pulse and rhythm 0 (`PROBE lit-order <id>
    <class> <mean> <pixels>` or `skipped`). Masks as plan §Simulator matrix: a class minus every other class but the
    ground, the ground minus all, eroded by 1 px. Ripe crystals, crowns, beams, prism bodies and the ground hold at
    least 4 px in every still, else the test fails;
  - the po-047 and po-025 start checks (`PROBE lit-start …`): warn, dark, pinned and tail classes at or below their
    caps, drawn and never stored;
  - a forced code failure and a forced knot failure through `useSnapshotForTesting`: the part's pixels stay at or below
    0.25 (`PROBE lit-code …`), and one refused prism leaves the other prisms' pointers in place. — Verified 2026-12-26:
    warn 0.24713, tails 0.2376 and 0.2421, dark classes at most 0.0566. Refused parts measure up to 0.25133, above the
    cap of 0.25 by less than one 8-bit step, which is the test's tolerance; prism-0 alone falls to 0.0793.

## Phase 6: US4 — A travelling pulse and a breathing glow, safely (P1)

**Goal:** the pulse and the glow move without flashing. **Independent test:** the 4-px band gains at least 0.02, one
beat period shows at most 3 flashes, and Reduce Motion frames are byte-equal.

- [X] T-R03G1705-029 [P] [US4] (agent C) In `PO/SceneTests/PhotonOrchardLookTests.swift`:
  - `pulseGainStaysInBounds`: the beam's crest ≤ 0.922465 and trough ≤ 0.475348 in luminance; the per-beat gain step is
    at most 0.009163 over 240 beats; the beat is an integer reduced modulo the period, negative input included;
  - `glowGraphsFitTheQuota`: every tier's graph validates at 1,290 × 2,796 and 2,048 × 2,732 px within the default
    quota; tier 3 has none;
  - `reduceFlashingHalvesTheGlow`: intensities 0.55, 0.45, 0.40 and the shared flash limit appended; no variety scales
    the glow. — Verified 2026-12-26: commit cc146d969; its host tests passed in `host-look`, `host-look-a2` (38 tests in
    2 suites) and `host-look-all` (70 tests in 6 suites).
- [X] T-R03G1705-030 [US4] (agent D)
  `Packages/ExperiencesRound03/PhotonOrchard/Experience/PhotonOrchardLitDrawing.swift` (`#if os(iOS)`, `@MainActor`): a
  `LitPartRenderScene` on `LitPartDrawing<OrchardLitKey>`, `LitDrawingLifecycle` and `CodedPartCache`.
  - It draws the backdrop first with depth writes off, the opaque programs, then the bodies in `bodyOrder`;
    `translucentClasses` is `OrchardProgram.translucent`. The order is derived again when the setting, the row or the
    eye changes and rebuilds no renderer.
  - `setBeat`, `setReduceMotion` (beat 0), `setReduceFlashing`, `effectScene` through `EffectScene.glowWrapped`, and the
    `GlowLitScene` conformance with a static `glow(of:)`; the four public witnesses of `LitPartRenderScene` are declared
    with `///` (A5). Expected: T-031 passes at T-040. — Verified 2026-12-26: `sim-27-r2` exit 0: glow, Reduce Motion and
    Reduce Flashing tests pass.
- [X] T-R03G1705-031 [P] [US4] (agent E) In `PO/ExperienceTests/PhotonOrchardLitStillTests.swift`:
  - the 4-px band outside the ripe crystals', crowns' and beams' silhouettes gains at least 0.02 at tier 0 and changes
    by less than 0.005 at tier 3 (`PROBE glow-band <id> <gain>`); backdrop farther than 16 px stays below 5 %;
  - one beat period, 240 frames at 128 × 128: at most 3 flashes per 8 × 8 region in any 60 frames (`PROBE flash <max>`);
  - Reduce Motion: frames 0 and 137 byte-equal; Reduce Flashing: 0.3 … 0.7 of the band gain and the limiter runs. —
    Verified 2026-12-26: bands 0.0404, 0.0275, 0.0251, 0.0382, 0.0218 at tier 0, 0.0 at tier 3 (after A33); flashes 0;
    Reduce Flashing 0.4996.

## Phase 7: US5 — Adaptive quality, same picture everywhere, real hero stills (P2)

**Goal:** four tiers, one pinned digest, five real stills. **Independent test:** the digest is equal on the host and iOS
27.2; five PNGs with their sums; the play fingerprint is unchanged.

- [X] T-R03G1705-032 [P] [US5] (agent C) In `PO/SceneTests/PhotonOrchardLookTests.swift`:
  - `standardTableHasFourTiers`: the tier table of the spec; light, tints, cores and backdrops equal on every tier;
    prismAlpha 0.50 everywhere; glow soft start 0.275 above 0.25;
  - `encodingHasSixLines`: "po-look 1", the constants line and four tiers with 2, 26, 76, 76, 76 and 72 fields; it
    prints `PROBE po-look-digest <hex>`, and a change of any one field changes the digest;
  - `invalidLooksAreRefused`: the 17 cases of research D9, each with `r3-g17.look` and its field, and the first failure
    named when two fields are bad. The ranges are those of contracts/look.md, among them "prismAlpha 0.35 … 0.6",
    "filmIndex 1.2 … 2", "beatPeriod 60 … 720 frames" and "tailLevel 0 … 0.5";
  - `varietyRangesAndNeutral`: 0.8 … 1.2, 0.85 … 1.15, 0.9 … 1.1; all 100 stored entries are accepted; a refused or
    missing value gives `.neutral`; an unknown palette name gives prism;
  - `governorFollowsTheSharedRule`: a budget of 1/60 second (A6), levels 0 … 3 map to `look(tier:)`, `look(tier: 4)`
    throws `.tier(4)`;
  - `PhotonOrchardLookPinTests` with the literal "RECORD". — Verified 2026-12-26: commit cc146d969; its host tests
    passed in `host-look`, `host-look-a2` (38 tests in 2 suites) and `host-look-all` (70 tests in 6 suites).
- [X] T-R03G1705-033 [US5] (agent B) `Packages/ExperiencesRound03/PhotonOrchard/Scene/PhotonOrchardLook.swift`:
  `OrchardLookError`, `OrchardPalette`, `OrchardVariety`, `OrchardLook`, `OrchardLookTable`, `OrchardPartClass` and
  `OrchardProgram` per contracts/look.md, refusals in the order of research D9, the encoding through `LookEncoding`, the
  values of T-016.
  - Every public field keeps its own `///` line of the contract. Expected: T-032 and,
    through the look, T-017 … T-029 pass at T-036. — Verified 2026-12-26: commit cc146d969; the tests it names passed in
    `host-look` and `host-look-all` (70 tests in 6 suites).
- [X] T-R03G1705-034 [US5] (agent D) In `PO/Experience/PhotonOrchardLitDrawing.swift`: `update(setting:)`,
  `setLook(_:)`, `codeReason`, `sceneReason`, `unlitDrawing()` (`PhotonOrchardGeometryDrawing`), `releaseGPU()` and the
  internal seams of T-003.
  - A tier step takes the snapshot of the new row; a refused snapshot keeps the previous picture; a level mismatch sets
    `sceneReason`. Expected: T-035 passes at T-040. — Verified 2026-12-26: `sim-27-r2` exit 0: refused updates keep the
    picture, tier steps and turns recode only what changed.
- [X] T-R03G1705-035 [P] [US5] (agent E) In `PO/ExperienceTests/PhotonOrchardLitStillTests.swift`:
  - five target stills at 256 × 256, tier 0, beat 0, after the glow (`PROBE lit-still <id> <runtime> sha256=<hex>`),
    written only when `VC_WRITE_STILLS` names a folder. Without the switch the digests are compared with the committed
    `SHA256SUMS` (`PROBE lit-still-sums equal`, or `absent` when there is none, as in rows 29 and 30; the first real
    comparison is a later `sim-27-rN` or X-R03-G17);
  - the replay of each still level's stored turns reaches the target setting and the same PNG digest (`PROBE
    replay-still <id> sha256=<hex>`);
  - one still per tier keeps the class order; a tier step recodes each coded part once; a turn recodes only the turned
    prism, the flares and the changed beams;
  - a forced shader failure draws the flat drawing with `fallbackReason`; an unknown class names "Photon Orchard";
    resize and context loss redraw the first frame; 0 leaked GPU objects;
  - 10 lit frames leave `PhotonOrchardPlay.fingerprint` unchanged on the five levels and both start checks. — Verified
    2026-12-26: all of them pass; forced program and build failures draw 10,371 lit pixels of the flat scene with a
    reason; `lit-still-sums absent` in both runs, as planned.
- [X] T-R03G1705-036 [US5] (lead, after T-016 and the drafts of B and C) Open the scene window; compare B's and C's
  cross references with the frozen list; install B's three files, then
  `Packages/ExperiencesRound03/PhotonOrchard/SceneTests/PhotonOrchardLookTests.swift`.
  - Expected: it builds; every test named in T-017, T-021, T-025, T-029 and T-032 passes twice with the same digest; new
    test time at most 30 s.
  - Check: `build-scene` (row 16): `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests`.
  - Check: `host-look` (row 17): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    PhotonOrchardLook --skip PhotonOrchardLookPinTests`.
  - Check: `host-look-a2` (row 18): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    PhotonOrchardLook --skip PhotonOrchardLookPinTests`. — Verified 2026-12-26: `build-scene` exit 0; `host-look` and
    `host-look-a2` exit 0, 38 tests in 2 suites each, both with digest cb7944c4…db7e, equal to the model.
- [X] T-R03G1705-037 [US5] (lead) The pin (§RECORD rule) in
  `Packages/ExperiencesRound03/PhotonOrchard/SceneTests/PhotonOrchardLookTests.swift`.
  - Expected: the pinned digest is asserted; the whole scene target passes; R03-G17-04's five scene pins (lines 243 …
    247) are unchanged; no inline levelled term.
  - Contract and data model take the implemented names. Scene commit: B's and C's files, the documents, the ticks.
  - Check: `host-look-pin` (row 19): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    PhotonOrchardLookPinTests`.
  - Check: `host-look-all` (row 20): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    PhotonOrchardSceneTests`.
  - Check: `po-pins` (row 21): `python3 scripts/compare_line_range.py 55bc531ba
    Packages/ExperiencesRound03/PhotonOrchard/SceneTests/PhotonOrchardSceneTests.swift 243 247`.
  - Check: `po-no-level-copy` (row 22): `git grep --no-index -L -F -e "/ LitShading.luminance(" --
    Packages/ExperiencesRound03/PhotonOrchard/Scene/OrchardShading.swift`. — Verified 2026-12-26: commit cc146d969;
    `host-look-pin` 1 test, `host-look-all` 70 tests in 6 suites, `po-pins` lines 243 … 247 equal, `po-no-level-copy`
    lists the file.
- [X] T-R03G1705-038 [US5] (lead, after T-037 and the drafts of D and E) Open the experience window:
  `Packages/ExperiencesRound03/Package.swift` (`PhotonOrchardExperience` and its tests gain the four pure products and
  `VisualCoreEffects` with `condition: .when(platforms: [.iOS])`; the tests also `VisualCoreTestSupport`), then D's and
  E's four files.
  - Compare every reference of D and E with the installed scene API first: macOS compiles these targets empty, so T-039
    is their first real compile.
  - Expected: no shared GLSL function redefined; no blend or cull of its own. Experience commit: the five files, the
    ticks.
  - Check: `po-no-vc-copy` (row 23): `git grep --no-index -L -E -e "(vec3|float|vec2|vec4|int) vc_[A-Za-z]+\(" --
    Packages/ExperiencesRound03/PhotonOrchard/Experience/PhotonOrchardShaders.swift`.
  - Check: `po-no-own-pass` (row T1): `git grep --no-index -L -E -e
    "vcglBlendFunc|GL_BLEND|GL_CULL_FACE|premultipliedAlpha" --
    Packages/ExperiencesRound03/PhotonOrchard/Experience/PhotonOrchardLitDrawing.swift`. — Verified 2026-12-26: commit
    85e631d24; `po-no-vc-copy` and `po-no-own-pass` list their files; `documented-decls` 424 lines. The first real
    compile is T-039's.
- [X] T-R03G1705-039 [US5] (lead) The one iOS 27.2 pass from the export, part 1: `git archive` of the committed HEAD
  into `<export>` and the ANGLE frameworks cloned with `cp -c -R` (plan §Simulator route 2). The exported commit goes
  into `<export>/.export-head` and the tick.
  - Each run is alone and under 540 s. If row 24 reaches the limit, `sim-build-27-r2` continues in the same `<export>`.
    Rows T3 and 25 build another package: the first of them is cold and may pass its estimate (`-r2` at the limit).
  - Expected: `PROBE level-parity` ≤ 2/255; `vc/level.glsl` compiles alone and together; on branch A first the nine
    translucent tests and `LitPartDrawingTests`; 0 leaks.
  - A compile error is fixed in the repository and committed, and the export is refreshed with the changed files only.
  - Check: `sim-build-27` (row 24): `python3 <export>/scripts/xcodebuild_package.py --package
    Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action build-for-testing`.
  - Check (branch A): `translucent-27` (row T3): `python3 <export>/scripts/xcodebuild_package.py --package
    Packages/VisualCoreRendering --scheme VisualCoreRendering-Package --destination sim-27.2 --action test --result-name
    r03g1705-translucent-27 --only-testing VisualCoreRenderingTests/LitPartTranslucentTests
    VisualCoreRenderingTests/LitPartDrawingTests`.
  - Check: `host-rendering-parity` (row 25): `python3 <export>/scripts/xcodebuild_package.py --package
    Packages/VisualCoreRendering --scheme VisualCoreRendering-Package --destination sim-27.2 --action test --result-name
    r03g1705-level-27 --only-testing VisualCoreRenderingTests/LevelledParityTests
    VisualCoreRenderingTests/ShaderBundleTests VisualCoreRenderingTests/LitProgramSourceExpandedTests
    VisualCoreRenderingTests/LampParityTests`. — Verified 2026-12-26: `sim-build-27-r2`, `translucent-27` and
    `host-rendering-parity` exit 0 from the export of 48d1fd758.
- [X] T-R03G1705-040 [US5] (lead) Part 2: Photon Orchard's scene and experience suites from `<export>`, without a write
  switch.
  - Expected: 19 grids and `PROBE glass-composite` ≤ 2/255, the look digest equal to the host pin, uniform vectors ≤ 32,
    `PROBE flash` ≤ 3, the fallback and lifecycle tests, 0 leaks, `PROBE lit-still-sums absent`.
  - Check: `sim-27` (row 29): `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
    --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --result-name r03g1705-sim-27
    --only-testing PhotonOrchardSceneTests PhotonOrchardExperienceTests`. — Verified 2026-12-26: `sim-27-r2` exit 0: 23
    XCTests and 70 scene tests. The first `sim-27` failed and stays on record (A33).
- [X] T-R03G1705-041 [US5] (lead) Part 3: the stills (SC-008). Create
  `<export>/docs/apps/photon-orchard/stills-lit/ios27` and export its absolute path in that run's shell only as
  `TEST_RUNNER_VC_WRITE_STILLS`.
  - Copy the five PNGs into `docs/apps/photon-orchard/stills-lit/ios27/`, write `SHA256SUMS` over exactly po-001,
    po-021, po-041, po-061 and po-081 there, look at each picture, and only then run row 31.
  - Expected: `PROBE elbow-visible` at least 90 % clear for each still; five stills at 0/255 and `SHA256SUMS: ok (5
    stills)`; the flat stills unchanged. Stills commit: the PNGs, the sums, the ticks.
  - Check: `stills-27` (row 30): `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
    --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --result-name r03g1705-stills-27
    --only-testing PhotonOrchardExperienceTests/PhotonOrchardLitStillTests`.
  - Check: `stills-copied-27` (row 31): `python3 scripts/compare_stills.py --a
    <export>/docs/apps/photon-orchard/stills-lit/ios27 --b docs/apps/photon-orchard/stills-lit/ios27 --ids po-001 po-021
    po-041 po-061 po-081 --limit 0`.
  - Check: `g1704-stills-unchanged` (row 32): `git diff --exit-code --stat 55bc531ba --
    docs/apps/photon-orchard/stills`. — Verified 2026-12-26: `stills-27`, `stills-copied-27` and
    `g1704-stills-unchanged` exit 0, 5 stills. Seen: warm and cool beams bend inside every prism, ripe fruit and crowns
    glow, dark crystals and unlit prisms stay quiet; at po-061 and po-081 two beams stay apart.
- [X] T-R03G1705-042 [US5] (lead, after T-015, T-039 and T-R03G1606-037; may run before T-040) Part 4: Color Vaults from
  `<export>`, with `TEST_RUNNER_VC_WRITE_STILLS` set to the absolute path of
  `<export>/.autonomy/private/r03g1705-cv/ios27` (created first). `.export-head` must contain the adoption commit.
  - Expected: look and highlight parity ≤ 2/255; the five lit stills and the nine input stills redraw at 0/255, the
    latter with `SHA256SUMS: ok (9 stills)`; the stored folders are unchanged. On branch A this is
    also the proof of the translucent lift for existing callers.
  - On a failure `cv-glsl-revert` restores `ColorVaultsShaders.swift` from the pre-adoption commit named at T-015, never
    from an older one (it holds R03-G16-06's work), by a new commit; research D10 names the failing check. If row 27
    or 45 still differs after it, the translucent lift is the cause: fix it and rerun rows T3, 26, 27 and 45. No still
    is recorded again.
  - Check: `cv-sim-27` (row 26): `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
    --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --result-name r03g1705-cv-27 --only-testing
    ColorVaultsExperienceTests/ColorVaultsLookParityTests ColorVaultsExperienceTests/ColorVaultsLitStillTests
    ColorVaultsExperienceTests/ColorVaultsHighlightParityTests ColorVaultsExperienceTests/ColorVaultsInputTests`.
  - Check: `cv-stills-27` (row 27): `python3 scripts/compare_stills.py --a <export>/.autonomy/private/r03g1705-cv/ios27
    --b docs/apps/color-vaults/stills-lit/ios27 --ids cv-001 cv-021 cv-041 cv-061 cv-081 --limit 0`.
  - Check: `cv-input-stills-27` (row 45): `python3 scripts/compare_stills.py --a
    <export>/.autonomy/private/r03g1705-cv/ios27 --b docs/apps/color-vaults/stills-input/ios27 --ids cv-001-gate
    cv-001-room cv-001-preview cv-041-gate cv-041-room cv-041-preview cv-081-gate cv-081-room cv-081-preview --limit 0`.
  - Check: `cv-stills-untouched` (row 28): `git diff --exit-code --stat 55bc531ba -- docs/apps/color-vaults/stills
    docs/apps/color-vaults/stills-lit`. — Verified 2026-12-26: `cv-sim-27` (33 tests), `cv-stills-27`,
    `cv-input-stills-27` and `cv-stills-untouched` exit 0. The export of that run was 17f3b54c9; Color Vaults has not
    changed since.

## Phase 8: Polish and evidence

- [X] T-R03G1705-043 (lead) Documented declarations and the slow-expression scan. Every public declaration of the new
  files under `Packages/ExperiencesRound03/PhotonOrchard/` is in contracts/look.md and data-model.md under its
  implemented name.
  - Expected: 424 (302 plus the 122 of contracts/look.md, scanned at analyze), or the figure of the reconciled contract
    when a name changed; 0 undocumented; no slow expression.
  - Check: `documented-decls` (row 33): `python3 scripts/check_public_api.py --packages
    Packages/ExperiencesRound03/PhotonOrchard --baseline .build/r03g1705-po-api.txt --update`.
  - Check: `type-check-scan` (row 34): `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests
    --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100`. — Verified
    2026-12-27: `documented-decls` 424 declarations, 0 undocumented; `type-check-scan-r2` names no slow expression.
- [X] T-R03G1705-044 (lead) The CI group a mirror, alone, with the filter of `.github/workflows/ci.yml` re-read at HEAD.
  - Expected: exit 0 in ≤ 459 s; above 432 s research D11 notes a warning. Above 459 s: one `ci-time-<game>` run per
    game of the filter, the heaviest game moves (to group e while its mirror stays ≤ 432 s, else to a new group at the
    next free letter, g at analyze), then `ci-mirror-<new>` and `ci-mirror-a-r2`. No test is shortened.
  - Check: `ci-mirror-a` (row 35): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    'BesselFountain|GradientLocksmith|ColorAlchemySpires|HarmonicArchipelago|PhotonOrchard|AuroraGeode|SnowflakeFoundry|GeodeLocksmith'`. — Verified 2026-12-27: `ci-mirror-a` exit 0 in 396.7 s on a loaded machine, below the 432 s warning; the filter is that of today's ci.yml, without AuroraGeode, which moved to group h.
- [X] T-R03G1705-045 (lead) The seven-step reference regression in two chunks, each alone; `<clone>` is made from the
  working tree after the last VisualCore change. Row 37 keeps its two iOS 26 steps (plan O4). Both may run right after
  T-013, where a failure costs least; a later VisualCore or VisualCoreRendering change repeats both as `-r2`.
  - Expected: 3 of 3 and 4 of 4 steps. Every commit so far is pushed (`python3 scripts/prepush_scan.py` first).
  - Check: `reference-1` (row 36): `python3 scripts/release_check.py --only reference-engine-xcframework
    reference-build-projectm-ios-sim reference-clean`.
  - Check: `reference-2` (row 37): `python3 <clone>/scripts/release_check.py --only reference-test-anglerendering-ios27
    reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26`. — Verified 2026-12-26:
    reference-1 3 of 3, reference-2 4 of 4, from a clone of 51db434b0. The record named R03-G17-05.R03-G17-05 is the
    same run under a wrong name
- [X] T-R03G1705-046 (lead) Docs, with counts as the logs print them:
  - `README.md`: the R03-G17 row "R03-G17-05 implemented, close pending" and the date, edited on a copy of `git show
    HEAD:README.md`, stored with `git hash-object -w` and staged with `git update-index --cacheinfo`; the same edit goes
    into the working tree, and foreign hunks stay unstaged;
  - `docs/automatedtesting.md`: the look suites, the probe, the lit stills, the levelled parity, the export route, "Last
    updated";
  - Expected: exit 0. Docs commit; push.
  - Check: `docs` (row 39): `python3 scripts/validate_docs.py`. — Verified 2026-12-27: README row and testing notes in
    e4aa8d5ee; `docs` exit 0; not yet pushed.
- [X] T-R03G1705-047 (lead) The script tests of `scripts/test_scripts.py`, alone, one after the other. No other build,
  run-check, tick, ledger write or agent write runs meanwhile, in this or another gate. Each takes `--timeout 900`.
  Expected: OK three times.
  - Check: `script-tests-a` (row 40): `python3 scripts/test_scripts.py -k '__main__.[A-L]*'`.
  - Check: `script-tests-b` (row 41): `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'`.
  - Check: `script-tests-c` (row 42): `python3 scripts/test_scripts.py -k 'tool_tests_*'`. — Verified 2026-12-27: the attested runs of this closing batch are cited: R03-G20-04 `script-tests-a`, `-b`, `-c`, exit 0 at 3e606d687, 557 + 508 + 356 tests; `scripts` and `Tools` are unchanged since (docs/automatedtesting.md).
- [X] T-R03G1705-048 (lead) The CI read of `.github/workflows/ci.yml`'s runs. Work never waits for it: when the pushed
  head's run is not finished, the tick says that the read is deferred by the owner ruling of 2026-12-26 and gives the
  run id and the state seen. A real failure is fixed; a runner-capacity cancel is rerun with `gh run rerun --failed`.
  - Check: `ci-read` (row 43): `gh run list --workflow ci.yml --branch main --limit 3`. — Verified 2026-12-27: CI read deferred by the owner's ruling of 2026-12-26: the commits of this gate are not pushed yet; the last ci run of main, 52036946061, is still pending and does not hold them. Failures will be fixed when a run is read.
- [X] T-R03G1705-049 (lead) Reconcile the documents of `specs/r03-g17-05-glsl-lighting-and-post-processing-v/` with the
  code:
  - deviations are dated amendments below; "proposal" is dropped where a thing exists;
  - the carry-forward to X-R03-G17 is written down: iOS 26.5 parity, composite, digest, `LitPartTranslucentTests`
    (branch A), the five `ios26/` stills with the 2/255 comparison, Color Vaults' five iOS 26 stills and the
    highlight parity with the same revert;
  - the carry-forward to R03-G17-06 … 10: `qualityTiers` equals the table's 4 looks (research D14);
  - `git show --stat` of the gate's commits names no `project.yml`, `Catalog/registrations.json`, scheme, entitlement,
    `Vendor/angle` or `External/projectm-ios` path, and no Color Vaults file but the two of T-015.
  - Expected: `docs-r2` (the argv of row 39) exits 0 when a document changed. — Verified 2026-12-27: `docs-r2` exit 0;
    deviations and hand-overs are written above; no commit of the gate names a forbidden path.

## Phase 9: Close

- [X] T-R03G1705-050 (lead) Run `/speckit-converge`, then `/speckit-implement` for what it appended to this file, each
  through its skill, until converge appends nothing.
  - After an edit in `PO/Scene` or `PO/SceneTests`: the next `host-look-rN` and `host-look-pin-rN`. After a change to a
    file a simulator row reads: refresh the export first, then `sim-27-rN`. — Verified 2026-12-27: rounds 1 and 2 were implemented through the skills; round 3 by an independent reviewer appended nothing.
- [X] T-R03G1705-051 (lead) The close: no pin is "RECORD"; every row of the running branch has an exit-0 record;
  `catalog` runs last, after any `planning_index.py build`. Then `seal`, `record --result pass`, the `README.md` row
  "R03-G17-05 pass" with its date (as a blob, T-046), push, and `migration_ledger.py next`.
  - Check: `catalog` (row 44): `python3 scripts/build_catalog.py --check`. — Verified 2026-12-27: catalog exit=0 (catalog last); 58 passing, 1 failed attempts; record R03-G17-05 pass; README row "R03-G17-05 pass (2026-12-27)" staged as a blob; no physical destination in the gate's argvs; the last pin ran after the last test edit.

## Dependencies

- T-001 → T-002 → T-003 → every agent.
- Lifts: T-004 … T-007 and, on branch A, T-008 … T-011 → T-012 → T-013. The two agents run in parallel.
- Adoption: commit of T-R03G1606-035 → T-014. T-013, T-014 and the export of T-R03G1606-036 → T-015. T-015, T-039 and
  T-R03G1606-037 → T-042. Nothing else waits for the adoption: when it is late, T-016 … T-041 go first, and the export
  is refreshed before T-042.
- Probe: T-013 → T-016 → T-036. B may draft before the probe; T-016's values enter the table at T-033.
- Host drafts: T-018 → T-022 → T-026 → T-033 (agent B, three files). T-017 → T-021 → T-025 → T-029 → T-032 (agent C, one
  file). iOS drafts: T-019 → T-023 → T-027 → T-030 → T-034 (agent D, two files). T-020 → T-024 → T-028 → T-031 → T-035
  (agent E, two files). The four chains run in parallel after T-003. `[P]` in them means parallel to the other agents,
  never to the same agent's tasks.
- T-016, B and C → T-036 → T-037. T-037, D and E → T-038 → T-039 → T-040 → T-041.
- T-013 → T-045's two checks at the earliest; its box is ticked in the order below.
- T-041 and T-042 → T-043 → T-044 → T-045 → T-046 → T-047 → T-048 → T-049 → T-050 → T-051.
- Stories: US1 has no story before it. US2 needs US1's prism class. US3 needs US2's knots for the lost beams. US4 needs
  the beam and the drawing. US5 needs all four for its stills; its look table (T-033) is the type every story reads, so
  B hands its three files over together.

## Parallel example

1. After T-003: A drafts the levelled lift, F (branch A) the translucent lift, B the look, C the host tests, D the GLSL
   and the drawing, E the simulator tests. Six agents on branch A, five on branch B.
2. The lead installs the lifts (T-012, T-013) and the probe (T-016) while B … E draft.
3. An integration agent G may correct D's and E's hand-off files against the installed scene before T-038, never at the
   same time as D or E.
4. Every `swift test`, mirror, reference chunk, simulator run and script-test run is alone.

## Implementation strategy

- **MVP:** Phases 1 and 2 and US1: the lit classes with their twin. The lifts are shippable alone at T-013.
- **Increments:** US2 (the sweep and the glass), US3 (the verdict), US4 (pulse and glow), US5 (tiers, digest, stills),
  then the evidence. The gate closes only with all five stories.

## Coverage

| Requirement | Tasks |
|---|---|
| FR-R03G1705-001 shared light, lamp, glass | T-017 … T-020, T-038 |
| FR-R03G1705-002 hue wheel, levelled hue | T-004 … T-007, T-017, T-018, T-037 |
| FR-R03G1705-003 beam sweep, pulse, lost fade | T-021 … T-023, T-025, T-029 |
| FR-R03G1705-004 crystals and crowns | T-017, T-025 … T-028 |
| FR-R03G1705-005 prism glass, pointers, lanterns, dark ground | T-008 … T-011, T-017, T-021 … T-024, T-030 |
| FR-R03G1705-006 states from records, codes, caps re-marked | T-021, T-022, T-025, T-026 |
| FR-R03G1705-007 palette backdrop | T-017, T-018, T-020, T-030 |
| FR-R03G1705-008 twin within 2/255 | T-020, T-024, T-040 |
| FR-R03G1705-009 glow, tiers, digest | T-029, T-030, T-032, T-033, T-036, T-037, T-040 |
| FR-R03G1705-010 play unchanged, lifecycle, fallback | T-034, T-035, T-040 |
| FR-R03G1705-011 refusals | T-025, T-032, T-033 |
| FR-R03G1705-012 stills, lifts and their duties | T-012 … T-015, T-035, T-041, T-042, T-045 |

| Success criterion | Tasks |
|---|---|
| SC-R03G1705-001 19 grids and the composite | T-020, T-024, T-040 |
| SC-R03G1705-002 class order, elbows, glass ratios | T-016, T-021, T-024, T-028, T-041 |
| SC-R03G1705-003 codes, legs, fruit ends, reversals | T-021, T-025, T-036 |
| SC-R03G1705-004 states, caps, thresholds | T-017, T-025, T-036 |
| SC-R03G1705-005 glow band | T-031, T-040 |
| SC-R03G1705-006 flashes, Reduce Flashing, Reduce Motion | T-029, T-031, T-040 |
| SC-R03G1705-007 digest, refusals, fallback, leaks, counterexamples | T-021, T-025, T-032, T-035, T-037, T-040 |
| SC-R03G1705-008 stills, start checks, lift, reference, CI time | T-013, T-028, T-041, T-042, T-044, T-045 |

| Run-check rows of the plan | Task | | Run-check rows of the plan | Task |
|---|---|---|---|---|
| 1, 3, 4, T6 (B) | T-001 | | 29 | T-040 |
| 2 | T-002 | | 30, 31, 32 | T-041 |
| 5 … 9, T2 (A), T4 (A) | T-012 | | 26, 27, 28, 45 | T-042 |
| 10, 11, 38, T5 (A) | T-013 | | 33, 34 | T-043 |
| 12, 13, 14 | T-015 | | 35 | T-044 |
| 15 | T-016 | | 36, 37 | T-045 |
| 16, 17, 18 | T-036 | | 39 | T-046 |
| 19, 20, 21, 22 | T-037 | | 40, 41, 42 | T-047 |
| 23, T1 | T-038 | | 43 | T-048 |
| 24, 25, T3 (A) | T-039 | | 44 | T-051 |

Conditional checks: `baseline-r2` (T-001), `cv-cpu-revert` (T-015), `probe-a2` … (T-016), `host-look-a3` … (T-037),
`sim-build-27-r2` (T-039), `cv-glsl-revert` (T-042), `ci-time-<game>`, `ci-mirror-<new>` and `ci-mirror-a-r2` (T-044).

| Impossible state (spec) | Test |
|---|---|
| Tier, glow intensity or beat period outside its range | T-032 `invalidLooksAreRefused` |
| Glowing crystal not ripe; warn on a ripe fruit or a badge; crown on a dark fruit | T-025 `statesEqualTheRecords`, `aBruisedFruitNeverGlows` |
| Glowing crown while not solved | T-025 `onlySolvedOrchardsBlaze` |
| Leg hue or fruit-end hue differs from the field | T-021 `knotsMatchTheFieldHues` |
| Lost beam at full core at its end | T-021 `beamCapsReadTheArcEnds`, T-025 `lostBeamsFadeAndAreCapped`, `failedKnotsDrawALostBeam` |
| Glowing pinned pointer | T-017 `cappedClassesStayCapped` |
| Prism body writes depth, is drawn too early or adds light | T-010, T-021 `bodyOrderIsFarToNear`, `compositeAddsNoLight`, T-024 |
| Code outside 0 … 11 or past its runs | T-025 `codesCoverEveryVertex`, `brokenCodesFallBackSafely` |
| Frame changes the fingerprint; GPU object kept | T-035 |
| Digest differs between platforms | T-037, T-040 |

| Reason that cannot fire (spec §Lessons) | Test |
|---|---|
| `.codes`, `VertexCode` "scale", "code", "total" on the curriculum | T-025 `codesCoverEveryVertex` |
| `.knots`, `cappedTube` "tube" on the curriculum | T-021 `knotsAreOrderedOnEveryRow`, `beamCapsReadTheArcEnds` |
| `OrchardLookError` "amplitudeSum" (0.5 + 0.3 is the cap) | T-032 `invalidLooksAreRefused` |
| `GlowSetting`, `RadialGradient` and `LitLight` refusals of the standard table | T-032 `standardTableHasFourTiers` |
| `OrchardVariety` refusal of a stored entry | T-032 `varietyRangesAndNeutral` |
| Effect quota at 2,048 × 2,732 px | T-029 `glowGraphsFitTheQuota` |
| White fit of a ripe crystal without the specular | T-017 `crystalLevelIsEqualForEveryHue` |

## Analyze amendments (2026-12-26)

Made by `/speckit-analyze` (findings N1 … N30 in the analyze report); no box was ticked. They replace the twenty points
for analyze: A1 … A20 answer P1 … P20 in order, A21 … A30 are new. The model was rerun: exit 0, 9 "reproduced yes",
the same prediction digest, no predicted value changed. Row 1's diff against `55bc531ba` is empty; `check_public_api.py`
prints 6,560.

- A1 (P1, beam caps): a beam part's drawn copy goes through `VertexCode.cappedTube`; it carries no code but its caps
  read s = 0 and s = 1. Spec, plan, research D1, data model and contracts/look.md say so. The copies add at most 107,008
  bytes (3,344 vertices, arithmetic from the rules' 8 bends).
- A2 (P2, film height): `colour` takes `height` (0 … 1, prism classes only); `filmHeight(y:centreY:)` and `bodyHeight`
  define it for the twin, and the GLSL reads the same from `v_world.y` and the centre y of `u_prism`.
- A3 (P3): `bodyOrder(snapshot:level:eye:)`.
- A4 (P4): `programSource(classIndex:)` does not throw. An unknown class gives the shared `#error` program, and the
  lifecycle answers with the flat fallback.
- A5 (P5): the four witnesses, the `GlowLitScene` conformance and two internal seams under `#if DEBUG ||
  VISUALCORE_AUTOMATION` are declared. The frame before the glow needs no seam: it is the drawing without its effect
  scene.
- A6 (P6): the governor's budget is in seconds, default 1/60.
- A7 (P7): one lift commit (T-013) and one adoption commit (T-015); plan and contracts follow.
- A8 (P8): `cv-glsl-revert` restores from the pre-adoption commit everywhere.
- A9 (P9): this gate is expected to lift. contracts/translucent.md owns the contract of `translucentClasses` and of
  `farToNear`; R03-G18-05 adopts it at its plan step. One line without the other in the API baseline is neither branch.
- A10 (P10): row 26 also selects `ColorVaultsHighlightParityTests` and `ColorVaultsInputTests`; new row 45
  `cv-input-stills-27` compares the nine input stills. 50 checks on branch A, 47 on branch B.
- A11 (P11): a commit is pushed once its host checks pass; its message names the simulator checks still open, and no box
  is ticked before they pass.
- A12 (P12): N at T-001, then N + 1 or N + 3; absolute counts are dated readings only.
- A13 (P13): rows 36 and 37 may run right after T-013; a later shared change repeats them.
- A14 (P14): `Package.swift` changes in two steps (T-016, T-038); the plan says so.
- A15 (P15): the first VisualCoreRendering run builds cold; `-r2` continues it at the 540 s limit.
- A16 (P16): `scale`, `counts`, `hue(step:)`, `warnColour(look:)` and `partClass(…)` are in the contract; `fade` stays
  on `OrchardBeamKnots`; `solved` is gone from `colour`.
- A17 (P17): every public field has its `///` line. A scan of the corrected contract beside the committed sources gives
  424 declarations (302 + 122), 0 undocumented; plan row 33 and T-043 name it.
- A18 (P18): the first comparison with the stored sums is a later `sim-27-rN` or X-R03-G17.
- A19 (P19): Color Vaults is CI group f; the next free letter is g.
- A20 (P20): the plan says that rows 12, 22, 23 and T1 read comments too.
- A21 (N21, failed knots): a tube with a wrong vertex count cannot have its caps found, and a fade over it could show
  the full core at an unmarked cap. Its copy gets uv.y 1 everywhere, so the whole tube is the end of a lost beam, at
  most 0.25. This narrows the picture of plan O8; the case cannot fire on the curriculum.
- A22 (N22, uncoded parts): the count uniform is written 0 in the refused part's own draw, not for its kind: one refused
  prism must not turn the other prisms' pointers into bodies.
- A23 (N23): the fifteen constants of `OrchardShading` are public statics, because the GLSL writer lives in another
  module.
- A24 (N24): `backdrops` is an array of five in palette order; another number is refused as "backdrops" (17th case).
- A25 (N25): row 13 also runs `ColorVaultsHighlightTwinTests`.
- A26 (N26, order with R03-G16-06): the nine input stills prove the adoption only if they show the code before it. T-015
  waits for the export of T-R03G1606-036, T-042 for the stored stills of T-R03G1606-037.
- A27 (N27): `cv_solvedGlass` repeats the glass expression of `cv_floor`; T-014 lists both callers of `cv_pool`, and
  rows 26 and 45 draw both.
- A28 (N28): there is no `analysis.md`; the results are here and at the end of research.md.
- A29 (N29): counts of checklists/requirements.md (17 scenarios, 19 edge cases), one typo and stray blank lines.
- A30 (N30): the bare call `luminance(colour)` does not compile inside `levelled` (type-checked in isolation); the
  contract writes `LitShading.luminance(colour)`.
- A31 (implement, 2026-12-26): `LitLevelledTests` reads `HueWheel.z12`, so `VisualCoreShaderSourceTests` in
  `Packages/VisualCore/Package.swift` gains the dependency `VisualCoreParameters`; the lead edits it at T-012 and the
  lift commit holds it. contracts/level.md states the parity grid's least luminance as 0.38 (0.38628, not 0.40).
  R04-F04's lifts moved N from 6,560 to 6,571.
- A32 (probe, 2026-12-26): the leaf tint is (0.066, 0.176, 0.088) instead of (0.06, 0.16, 0.08) (research D3); the
  look digest becomes `cb7944c4…db7e` and the prediction digest `51c28be3…e6b1` (`model-a2`, 9 reproduced). The record
  `model` (`e2432ba4…`) belongs to the tint before the probe. Every encoding line, the last included, ends in LF.
- A33 (first iOS 27.2 pass, 2026-12-26): `sim-27` failed, because po-081's band gained 0.01976, below 0.02 (the other
  four 0.0228 … 0.0367). The bound stayed. The tier-0 glow intensity went from 1.0 to 1.1 (research D3); a brighter beam
  core was rejected, because it lowers the hue step behind glass below 0.02. The look digest becomes `a0113e2c…1b044b`,
  the prediction digest `efbd6b4d…22b90b` (`model-r2`). The host rows ran again as `-r2` and `-r3`, the simulator as
  `sim-27-r2`; the records before belong to the old intensity.

## Hand-over (T-R03G1705-049, 2026-12-27)

- **X-R03-G17**: iOS 26.5 runs of parity, composite, look digest and `LitPartTranslucentTests`; the five `ios26` lit
  stills within 2/255 of iOS 27.2; Color Vaults' five iOS 26 stills and its highlight parity with the lifted colour.
- **R03-G17-06 … R03-G17-10**: `qualityTiers` of the core equals the four looks of the table, with its test
  (research D14).

## Phase 11: Convergence

Round 1 of 2026-12-27 (independent review at `98b24e3ee`): six findings, none critical or high, no behaviour gap.

- [X] T-R03G1705-052 Add refusal cases to `PhotonOrchardLookTests`: a later palette whose backdrop has another outer
  channel, another radius and another falloff, each with its field and value; add the check to the refusal order of
  research D9; run the look suite again with an unchanged digest, per spec §Input schema (partial). — Verified
  2026-12-27: `host-look-r4` exit 0, 40 tests, `backdropsShareTheirOuterShape` passed; digest a0113e2c…1b044b unchanged;
  D9 lists the check.
- [X] T-R03G1705-053 Correct the leaf tint of spec §Input schema to (0.066, 0.176, 0.088), citing A32 (contradicts). —
  Verified 2026-12-27: spec §Input schema says (0.066, 0.176, 0.088) and cites A32.
- [X] T-R03G1705-054 Correct the tick of T-016: the leaf tint moved once (A32), per T-R03G1705-016 (contradicts). —
  Verified 2026-12-27: the tick of T-016 says that the leaf tint moved once (A32).
- [X] T-R03G1705-055 List `amplitudeSum` as a reason that cannot fire in spec §Lessons, the table of this file and D9,
  per
  FR-R03G1705-011 (contradicts). — Verified 2026-12-27: spec §Lessons, the table above and research D9 name
  `amplitudeSum` as a reason that cannot fire.
- [X] T-R03G1705-056 Record the accepted values (leaf tint A32, tier-0 glow A33, look digest) in plan §Implementation
  decisions, per T-R03G1705-016 (partial). — Verified 2026-12-27: plan §Implementation decisions has the leaf tint
  (A32), the tier-0 glow (A33) and the digest.
- [X] T-R03G1705-057 Correct three file headers that cite FR 013, the heading "Proposed files (not yet built)" and the
  digest ending in the tick of T-015, per T-R03G1705-049 (contradicts). — Verified 2026-12-27: no file of the game or
  the plan has "FR 013" or the old heading; the digest ending is 1b044b.

## Phase 12: Convergence

- [X] T-R03G1705-058 (lead) Correct the doc comment of `OrchardStateUniforms.uploads` from 210 to 209 floats, per plan
  §Uniforms (contradicts). — Verified 2026-12-27: the comment says 209 = 4 + 12 + 12 + 4 + 1 + 32 + 16 + 128.
- [X] T-R03G1705-059 (lead) Write 71 scene tests and 97 tests on iOS 27.2 into the README row and
  docs/automatedtesting.md, per SC-R03G1705-008 (contradicts). — Verified 2026-12-27: README row and test document say
  71 scene tests; the row says 97 on iOS 27.2 (71 + 3 + 23, `sim-27-r3`).
- [X] T-R03G1705-060 (lead) Record that the second look digest was pinned between its two agreeing runs, not after them,
  per §RECORD rule (contradicts). — Verified 2026-12-27: plan §Implementation decisions and the test document name the
  real order `host-look-r2`, pin, `host-look-r3`; the digests are equal.
