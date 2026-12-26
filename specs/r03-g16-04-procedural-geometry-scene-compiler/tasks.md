# Tasks: R03-G16-04 — Color Vaults: procedural geometry scene compiler

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/scene.md](contracts/scene.md), [quickstart.md](quickstart.md), [checklists/scene.md](checklists/scene.md)

**Format**: `T-R03G1604-### [P?] [US?] (owner) Description` — `[P]` runs in parallel (different files, no open
dependency); `[USn]` names the user story of spec.md; the owner is the lead or agent A … D (§Ownership below).

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G16-04 --name <check> -- <argv>`, with an
  argument list only (no `bash -c`, no `python3 -c`, no pipe, no inline script: run-check refuses them), relative
  paths only (never an absolute or scratchpad path in an argv) and a new name for every run. The names and argvs of
  the 29 planned checks are plan.md §Run-checks, written out in full in the task that runs each; the checks this file
  adds beside them (`documented-decls-before`, `gl-pins`, `type-check-scan-vc`, `build-scene`, `build-experience`,
  `ci-read`, and the `host-scene-rN` / `pin-set-rN` reruns after a scene-test edit) are written out in their tasks.
  A planned name never takes a `-rN` suffix except: a rerun after a failure or a change takes the next free `-rN` of
  its stem, with two exceptions where `-r2` is a planned run: the RECORD runs are `host-scene`, `host-scene-a2`,
  then `host-scene-a3`, `-a4` … for each RECORD run that failed or whose digests disagree (never `-r2`, the planned
  run with the pins; its reruns are `host-scene-r3` …), and the phase-1 probe's reruns are `probe-a2`, `probe-a3` …
  (`probe-r2` is the planned phase-2 run; its reruns are `probe-r3` …). Every run stays under 540 s: an argv that
  starts with `timeout 540` carries its own limit, and every other check (`xcodebuild_package.py`,
  `release_check.py`, `test_scripts.py`, the Python checkers, `git`, `gh`) runs as `run-check --gate R03-G16-04
  --name <check> --timeout 540 -- <argv>` (run-check's default is 600 s; `xcodebuild_package.py` has no
  `--max-seconds`, only xcodebuild's 180 s per-test allowance); after a run that timed out, `pgrep -fl xcodebuild`
  is read before anything else starts. A run that nears 432 s is split by whole test classes into `<check>-a` and
  `<check>-b`. Each task names its checks after "Check:".
- **Ticks:** a task is ticked only on a run-check whose recorded `exit=` reads 0, read before the tick (never chained
  after a run-check unread); an agent's report is never evidence. The tick line cites the date, the check name and
  `exit=0`, and copies every count as the log prints it ("Test run with N tests in M suites", "public declarations:
  N; undocumented: M", a `PROBE` line). A check that failed keeps its record and is named in the tick with the fix;
  the cited run is the first exit-0 run after the fix. No run-check, tick or ledger write while the script tests of
  this or another gate run.
- **Commits:** commit after each task with explicit paths (never `git commit -a`; `tick_task` is given the task's
  paths) and no trailers. Three code commits, in this order:
  - **The lift commit** (T-003 … T-007): `MeshPlacement+SectorRing.swift`, `MeshSectorRingTests.swift`, the one line
    of `docs/api/visualcore-public-api.txt`, the Gradient Locksmith adoption, its rewritten
    `docs/apps/gradient-locksmith/package-manifest.json`, the `Packages/VisualCore/README.md` row and the ticks,
    together (lessons "API baseline with the source push", "package manifest after a packaged edit").
  - **The scene commit** (T-008 … T-022): `Package.swift` (scene targets), the two scene sources, the scene tests with
    the five pins, the probe, the `ci.yml` group move and the ticks; made only after `host-scene-r2` and `pin-set`, so
    no pushed commit holds "RECORD" (research D11).
  - **The experience commit** (T-023 … T-026): `Package.swift` (experience targets), the drawing, the still tests,
    the 10 PNGs and the ticks.
  - Push in batches (every gate or about 30 minutes) after `python3 scripts/prepush_scan.py` passes and no `ci` run of
    this branch is queued; the lift commit is pushed with its baseline line, never before it.
  - **Shared files:** `README.md`, `docs/automatedtesting.md`, `.github/workflows/ci.yml` and
    `Packages/VisualCore/README.md` may hold other gates' uncommitted hunks (at tasks time `README.md` is modified in
    the working tree by another gate). Before a stage, read `git diff -- <file>` and stage only this gate's hunks
    (`git diff -U0 -- <file>` cut to the own hunks, then `git apply --cached --unidiff-zero`); never `git add` such a
    file whole when a foreign hunk is present. `.build/` and `.build-typecheck/` are git-ignored and never staged.
- **Install window** (spec §Lessons; plan §Order of work 1): every build of `Packages/ExperiencesRound03` compiles
  VisualCoreScenes, so the lift, its tests, the baseline line and the adoption are copied into the working tree
  together, and every later install (probe, scene, experience) is made, only while `pgrep -fl
  'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing and no other gate's chain or script-test run is
  in progress; the check is repeated before each install. Nothing is edited in the working tree while a run compiles
  it; agents draft in scratchpad copies.
- **Ownership** (plan §Parallel work and ownership, whose agent letters match this file since analyze; one writer
  per file; at most ten agents; agents never build, run `swift test`, commit or push):
  - Lead: `Packages/ExperiencesRound03/Package.swift`, `GL/Scene/GradientLocksmithSceneCompiler.swift` (the
    adoption), `CV/SceneTests/ColorVaultsSceneProbeTests.swift`, `.github/workflows/ci.yml`,
    `docs/api/visualcore-public-api.txt`, `docs/apps/gradient-locksmith/package-manifest.json`, the stills under
    `docs/apps/color-vaults/stills/`, `README.md`, `Packages/VisualCore/README.md`, `docs/automatedtesting.md`, the
    spec documents, the five digest pins (one dictionary of C's file, after installation), every install, run, pin,
    tick and commit.
  - Agent A: `VCS/MeshPlacement+SectorRing.swift`, `VCT/MeshSectorRingTests.swift`.
  - Agent B: `CV/Scene/ColorVaultsScene.swift`, `CV/Scene/ColorVaultsSceneCompiler.swift`.
  - Agent C: `CV/SceneTests/ColorVaultsSceneTests.swift` (suites `ColorVaultsSceneTests` and
    `ColorVaultsPinSetTests`, the fixtures enum `VaultSceneFixtures` and the shared sweep).
  - Agent D: `CV/Experience/ColorVaultsGeometryDrawing.swift`, `CV/ExperienceTests/ColorVaultsStillTests.swift`.
  - An agent's ownership ends at installation; afterwards the lead edits the file.
- **Frozen name list** (T-002; R03-G18-03 T-021 lesson): before the agents start, the lead hands each the same list,
  each name with `static let` / `static func` / `init` / member, argument labels, `throws(…)`, optionality and return
  type: contract §1 (`Mesh.sectorRing`), §3 (every line of `ColorVaultsScene.swift` and
  `ColorVaultsSceneCompiler.swift`, the internal `compile(_:setting:tier:budget: FamilyBudget)` and
  `VaultSceneCache.init(level:gateCap:)`), §4 (the 11 drawing lines and the internal seams `failSetupForTesting:
  Bool`, `failAfterBuildsForTesting: Int?`, `partBuilds: Int`, the internal `VaultPartKey` {kind, index}); C's test
  API used by the lead's probe and D's stills: `VaultSceneFixtures.fxSmall()`, `cxClash()`, `dozen()`,
  `rulesMaximum()` (each `static func … throws(ColorVaultsError) -> ColorVaultsLevel`),
  `ColorVaultsSceneTests.pinnedDigests: [String: String]` (keys `cv-001`, `cv-021`, `cv-041`, `cv-061`, `cv-081`),
  `ColorVaultsSceneTests.pinnedIndices: [Int]` (`[0, 20, 40, 60, 80]`), `ColorVaultsSceneTests.sweep:
  [VaultSweepRow]` (computed once per process) and `VaultSweepRow`'s fields (id, label `start` or `target`, tier,
  detail row, part kinds and indices, per-part vertices and triangles, per-part closure result, position extremes,
  records text, `recordsDigest`, `digest`; no meshes kept, research D12); the Core call forms used:
  `ColorVaultsCurriculum.load() throws(VaultCurriculumError)`, `VaultCurriculumEntry.level`, `.target`, `.turns:
  [DialTurn]`, `ColorVaultsLevel.startSetting` (there is no `ColorVaultsLevel.start`; `ColorVaultsPuzzle.start`
  returns the same setting), `ColorVaultsPuzzle(level:)`, `.apply(_:to:) -> VaultSetting?`, `.isBoard(_:) -> Bool`,
  `ColorVaultsField.readout`, `hues`, `lit`, `judge`, `physicalJudge`, `ColorVaultsPlay(level:)`, `.fingerprint`;
  from VisualCoreMath `HueStep(wrapping:)` (the plain `HueStep(_:)` is failable), `isOnArc(from:width:)`, `.glyph`
  (`shape`, `marks`), `DialTurn`. `pinnedDigests`, `pinnedIndices` and `probeCompileTimeOfTheLargestLevel` never
  read `sweep`. T-007, T-019 and T-025 compare every cross-agent reference with this list before the first build.
- **Fixtures (deterministic; no random source, clock or floating point in any assertion but the 1e-9 position
  tolerance and the printed compile time):** the stored curriculum (`ColorVaultsCurriculum.load()`, digest
  `933083ea…` pinned in R03-G16-03) at the 100 starts, targets and witness settings; the literal levels
  `r03-g16-fx-small`, `r03-g16-cx-clash` (certified impossible) and `r03-g16-dozen`, each with its fingerprint
  pinned to R03-G16-01's (`CV/CoreTests/ColorVaultsLevelTests.swift:33`, `:34`, `:38`); the rules maximum (parents
  [−1, 0, 0, 0, 1, 1, 1, 2, 2, 2, 3, 3], source 2, every shift 0, every filter width 0, gates 2 … 11 pinned, target 2
  on every inner chamber: 21 clashing walls, 15 parts); synthetic small budgets for the step-down; the synthetic
  lift cases of contract §1. Expected values are the g1604 model's (`.autonomy/private/lead-scripts/g1604`,
  `python3 run_all.py`, prediction digest `ea25dd9e32fc0979b426ca9b1c5c77f3af772ac906e61f8a3c200813d2ff4cbc`, and
  `derive.py` for the two curriculum digests). A value that differs is traced to its cause in the model or the code
  and recorded in research (a Tuning note), never re-pinned to the Swift output.
- **RECORD rule** (plan rows 9 … 12, research D11): the five scene digests are the only new pins. While a value of
  `pinnedDigests` is "RECORD", `digestsArePinned` prints `PROBE scene-digest <id> <hex>` and passes through a
  non-failing helper (model `digestIsPinned`, `WavefrontWeaver/CoreTests/WavefrontWeaverCurriculumTests.swift:874`
  … `:886`); `ColorVaultsPinSetTests.noDigestIsRecord` fails while any value is "RECORD" and is skipped by the pair
  (`--skip ColorVaultsPinSetTests`). The pair is the first two exit-0 host runs on the same tree whose printed
  digests are equal, read with the exact pattern `^PROBE scene-digest cv-0[02468]1 [0-9a-f]{64}$`; the lead then
  writes the five values and `host-scene-r2` must pass with them, then `pin-set`. After any later edit to
  `CV/SceneTests/` (converge, implement or reconcile) the next free `host-scene-rN` and `pin-set-rN` run before the
  seal. The gate is never sealed with "RECORD".
- **Paths:** `CV` is `Packages/ExperiencesRound03/ColorVaults`, `GL` is `Packages/ExperiencesRound03/GradientLocksmith`,
  `VCS` is `Packages/VisualCore/Sources/VisualCoreScenes`, `VCT` is `Packages/VisualCore/Tests/VisualCoreScenesTests`.
- **Test time:** the 800-scene sweep is computed once per process (`static let sweep`) and shared by the scene suite
  and the probe; `--filter ColorVaultsSceneTests` selects the whole test target (scene suite, probe and, unless
  skipped, `ColorVaultsPinSetTests`), so every `host-scene*` run also runs the probe (plan §Host SwiftPM commands:
  about 60 … 240 s estimated with the build, R03-G10-04 measured 47 … 49 s; `probe-r2` about 50 … 150 s in its own
  process); each test class's time is printed, never asserted (CI runners are about 3× slower); no soak,
  endurance or long replay run. Test runs go in their own call (`run_in_background` when long), never with a trailing
  `&`; no two `swift test` runs of one package overlap; `sim-27` and `sim-26` may run in parallel (separate
  DerivedData per destination); no system accessibility audit (`VC_RUN_AUDITS` unset).
- **Rules for every file:** Swift 6 strict concurrency, `Sendable` values; `///` docs with range, cost and
  determinism on every public and internal declaration; a plain `catch` (never `catch let … as T`) around
  typed-throws calls; loops, not nested closure literals, for test tables; seams internal, no test kit in a library
  target (`#if DEBUG || VISUALCORE_AUTOMATION` where a seam must exist); no e-mail- or UUID-shaped literal, absolute
  path or denylisted ProjectM name; lines at most 120 characters; LF.
- **Device and owner items:** none, and no device task (this note is the gate's only device record, plan §Host
  SwiftPM commands). Frame time and memory of cv-096's start on D1 → D2 → D3 belong to the device
  campaign and wait for ImplementationLock-100 (`python3 scripts/migration_ledger.py guard-device`); no argv here names
  a physical destination and no simulator figure is reported as a device figure. No owner-only step exists.
- **Not touched at this gate** (plan §Structure Decision, §Technical Context XcodeGen; checklist CHK054): no
  presenter and no probes declaration (they come with R03-G16-10); `project.yml`, `Catalog/registrations.json`, the
  registrations list of
  `Packages/VisualCore/Tests/VisualCoreExperienceTests/RealCatalogTests.swift` and the linked products of
  `scripts/test_scripts.py`: Color Vaults is registered and linked at R03-G16-10 / X-R03-G16; Gradient Locksmith's
  products stay linked as they are (`project.yml:362`–`366`), so no `xcodegen generate` is needed (T-027).

## Lessons carried (applied up front)

- **Cross-agent names before the build** (R03-G18-03 T-021): the frozen name list, compared at install.
- **Exact argvs** (R03-G18-03 T-022, R03-G20-02 T-032): every argv is plan.md's or written out in the task; no `<…>`
  placeholder is left at implement; argument lists only; a line-range check uses `scripts/compare_line_range.py`; a
  "no RECORD left" check is a test suite (`ColorVaultsPinSetTests`) or `grep -L`, never `bash -c`.
- **Predict from the committed code** (R03-G10-04's 15 % miss): the probe re-measures the model's pieces from the
  Swift builders before the compiler exists.
- **The probe prints what it promises** (R03-G17-03 T-044): every FR-R03G1604-010 line on every phase-2 run; the
  probe's inline layout copy of phase 1 is replaced by `ColorVaultsSceneCompiler.layout` in phase 2 with its phase-1
  lines unchanged (R03-G10-04 T-031).
- **Every reason that cannot fire is asserted** (R03-G17-03 T-045): the twelve rows of research D10, each with its
  named test (audited at T-032).
- **compile-time** carries `-Xswiftc -DVISUALCORE_AUTOMATION` (R03-G10-04 T-022: without it a DEBUG-only kit fails in
  release).
- **Counts as logs:** copied from the log, never recounted.
- **README row** says "R03-G16-04 implemented, close pending" until `record` (T-031), then "R03-G16-04 pass" (T-036).
- **CI:** loops, not nested literals; no `catch let … as`; no wall-clock assertion; pushes batched; never `gh run
  watch` on a queued run; never stop to wait for CI.

## Analyze amendments (2026-12-25)

Made by `/speckit-analyze` (findings in the analyze report); no box was ticked. Facts re-read at HEAD 413789c6a: the
inputs of `baseline` are unchanged since 8e14dc566; "public declarations: 218; undocumented: 0" for ColorVaults;
`docs/api/visualcore-public-api.txt` 6,511 lines (header + 6,510 declarations); Gradient Locksmith's five pins at
`GradientLocksmithSceneTests.swift:53` … `:57`; `ci.yml:312` (group c, 14 games with `ColorVaults`) and `:323`
(group d, 4 games); `swift test --skip` exists (Swift 6.4; used by `R03-G16-03.host-bootstrap`).

- I1 (agent letters): plan.md (source tree, order of work, ownership table, scene-test owner) and contracts/scene.md
  (§1 → agent A, §3 → agent B with tests by agent C, §4 → agent D) now use this file's letters: A lift, B compiler,
  C tests, D drawing; the Ownership bullet no longer points at a mismatch.
- I2 (RECORD naming): plan §Run-checks, spec §Exit gates, research D11 and this file's §Evidence, §RECORD rule and
  T-020 agree: RECORD runs `host-scene`, `host-scene-a2`, then `-a3`, `-a4` … for a failed or disagreeing run; the
  pair is the first two exit-0 runs on the same tree with equal digests; `host-scene-r2` is the run with the pins
  (reruns `-r3` …).
- I3 (probe naming): a phase-1 `probe` rerun is `probe-a2` …, since `probe-r2` is the planned phase-2 run (§Evidence,
  T-008, T-021, plan §Run-checks, spec §Exit gates).
- U1 (filter scope and time): `--filter ColorVaultsSceneTests` selects the whole test target (scene suite, probe and,
  unless skipped, `ColorVaultsPinSetTests`); from phase 2 the probe shares the sweep; `pinnedDigests`,
  `pinnedIndices` and `probeCompileTimeOfTheLargestLevel` never read it. Estimated `host-scene*` 60 … 240 s with the
  build and `probe-r2` 50 … 150 s against the 540 s limit (R03-G10-04 measured 47 … 49 s and 16.7 s); above 432 s a
  run is split by suite (§Test time, T-020, T-021, plan §Host SwiftPM commands, contract §5, quickstart step 3).
- V1 (frozen names): `ColorVaultsLevel.start` does not exist; the list, T-016 and the replay test use
  `ColorVaultsLevel.startSetting`; `HueStep(wrapping:)` replaces the failable `HueStep(_:)` in T-010.
- V3 (run limit): `xcodebuild_package.py` has no `--max-seconds` and run-check's default timeout is 600 s; every
  check whose argv lacks `timeout 540` runs with `run-check … --timeout 540` (§Evidence, T-025, plan §Run-checks).
- C1 (slow literals in VisualCore tests): T-007 adds `type-check-scan-vc` (R03-G20-02's argv), since
  `type-check-scan` never compiles `MeshSectorRingTests.swift`.
- U2 (pins after edits): after any edit to `CV/SceneTests/` once the pins are written (converge, implement,
  reconcile, a header included), the next free `host-scene-rN` and `pin-set-rN` run before the seal (§RECORD rule,
  T-035, T-036, plan §Order of work 8, research D11, spec §Exit gates).
- I4 (mirror order): T-030 runs only after T-022's committed `ci.yml` move (the `ci-mirror-c` argv is group c's
  filter without `ColorVaults`); Dependencies, plan §Run-checks row 21 and §Order of work 6, research D9 and spec
  §Exit gates say so; group c's latest mirror with `ColorVaults` (384.0 s, `R03-G20-02.ci-mirror-c`) is recorded.
- U3 (experience test target): T-025 and plan §Package dependency graph give `ColorVaultsExperienceTests`' full
  dependency list (as `StandingWaveGardenExperienceTests` at 263c01177) and the exact product forms.
- I5 (device): no device task; the header note (§Device and owner items) is the only device record; plan §Host
  SwiftPM commands, plan Constitution Check V and checklist CHK057 no longer speak of a tagged task.
- I6 (nothing of R03-G16-10): spec §Canonical overrides, plan §Structure Decision and §Not touched: no presenter,
  probes declaration, registration, `project.yml` link or `xcodegen generate` in this gate.
- A1 (API baseline counts): 6,511 file lines = header + 6,510 declarations; +1 means one declaration line added and
  none removed (6,511 declarations, 6,512 file lines; T-007, contract §1, spec §Lessons, plan, CHK029).
- A2 (y tolerance): T-010 and spec §Model predictions give the 5e-7 rationale (micrometre printing; 1.0532 evaluates
  to 1.0532000000000001 in binary64).
- K1, K2 (constitution III and the one-lane rule): plan §Context lifecycle states the drawing's thread affinity;
  plan §Host SwiftPM commands cites the owner ruling for parallel simulator runtimes.
- U4 (identity): plan §Game identity and spec §Rejection as a duplicate separate Color Vaults' picture from Gradient
  Locksmith's despite the shared ring; the shader signature stays with R03-G16-05.
- Smaller fixes: wheelMesh cited at :197 … :239 (line 196 is blank); research D0 (f) argues why the ring's new
  refusals cannot fire for Gradient Locksmith (offset checked at :171); contract §1 states the count for inner > 0;
  T-008's phase-1 helpers are `fileprivate`; research's dangling "notes.md", "T-probe" and "T-close" references and
  checklist CHK011 and CHK015's "notes N1/N2" are replaced; SC-007's traceability names T-010; one research line
  over 120 characters rewrapped.

## Implement amendments (2026-12-25)

- M1 (bevelled cube): `Mesh.bevelledBox` of a cube with b bevel segments has 6 (2 b + 2)² − 4 vertices, not
  6 (2 b + 2)²: it welds 4 (measured 380 / 212 / 212 / 92 at rows 0 … 3 in `PhasePrismLookTests.swift:124` and
  `PolarWaveglassLookTests.swift:152`). The model (`scene.py`) is corrected; triangle counts are unchanged. Prediction
  digest `ea25dd9e…` (was `1bbf98a8…`), counts-digest-200 `8de3a573…` (was `ea06a13f…`), records-digest-200
  `aae02070…` unchanged. Every count with a pinned gate drops by 4 per pinned gate: pinned gate 1,100 / 788 / 644 /
  380 vertices at rows 0 … 3; rules maximum 21,727 / 15,523 / 12,077 / 7,527; largest cv-096 start 15,721 / 11,421 /
  8,767 / 5,513; row sums 1,276,758 / 938,586 / 715,558 / 456,606; stills cv-021 5,658, cv-041 5,278, cv-061 6,027,
  cv-081 10,148; fixtures fx-small 8,441, cx-clash 5,803, dozen 14,983; cache bound ≤ 28.5 MB over four rows. Updated
  in spec (§Lessons, §Clarifications Q3 and facts, guardrails, SC-001, §Model predictions, §Limits, §Memory), plan,
  research (header, D2, D3, D4, D7, D12, §Implement amendment), quickstart, this file (§Fixtures, T-008, T-010,
  T-012, T-021) and the checklists (scene.md CHK001, CHK017, CHK018, CHK032, CHK044, CHK047, CHK051; requirements.md
  validation note). No ticked task changed.

## Reconcile amendments (2026-12-25)

- R1: contract §3, §4 and §5 list every internal declaration, test fixture and probe level as installed (phase 2
  replaced phase 1: two tests, `@testable import`, the literal levels `r03-g16-probe-pieces` and
  `r03-g16-probe-star`); data-model cache fields and internal types; plan measured times, agent letters and the
  commit split (the CI move is its own commit `d8af791d7`, group d's filter now at `ci.yml` line 324); research D1,
  D4, D7, D9, D10 and D11 measured, the mirrors 415 s (c) and 396 s (d); quickstart measured values.
- R2: the scene-test header and the `pinnedDigests` doc no longer describe the pins as pending (comments only;
  `host-scene-r3` 28 tests in 3 suites and `pin-set-r2` exit 0 after it).

## Converge amendments (2026-12-25)

- C1 (T-R03G1604-037): SC-R03G1604-005 and spec §Exit gates now state the replay subset the tests run (59 settings
  at tier 3, all 751 turns on the field, the cache on 5 levels and the rules maximum) and refer to research §Converge
  amendment for the arithmetic bound on the other 95 witnesses; T-010's and T-016's "every witness" wording is read
  through this amendment.
- C2 (T-R03G1604-038): the drawing header no longer lists the targets among the parts a turn rebuilds.

## Phase 1: Setup

- [X] T-R03G1604-001 (lead) Baselines and the base commit. The inputs are unchanged since the clarify commit
  `8e14dc566` (research header) in the working tree; re-read before any install: ColorVaults' public-declaration
  count (218, 0 undocumented); `docs/api/visualcore-public-api.txt` (6,510 distinct declaration lines, 6,511 file
  lines with its header, at `15a86aab1`); Gradient Locksmith's pins at
  `GL/SceneTests/GradientLocksmithSceneTests.swift:53` … `:57` and `wheelMesh` at
  `GL/Scene/GradientLocksmithSceneCompiler.swift:197` … `:239`; group c's filter at
  `.github/workflows/ci.yml:312` (holds `ColorVaults`) and group d's at `:323` (4 games); `Package.swift` products
  after `:76` and targets after `:206`; and that `sectorRing`, `ColorVaultsScene`, `ColorVaultsSceneCompiler`,
  `ColorVaultsSceneError`, `VaultPartKind`, `VaultColorRole`, `VaultChamberRecord`, `VaultGateRecord`,
  `VaultTargetRecord`, `VaultScenePart`, `VaultSceneDetail`, `VaultSceneSnapshot`, `VaultRoom`, `VaultSceneCache`,
  `VaultPartKey`, `ColorVaultsGeometryDrawing`, `VaultSceneFixtures`, `VaultSweepRow`, `ColorVaultsPinSetTests`,
  `ColorVaultsSceneProbeTests` and `ColorVaultsStillTests` have no whole-word match under `Packages/`. If a later
  commit than `8e14dc566` changed a baseline path, that commit replaces it in `baseline` and the reason is noted in
  the tick. Expected: exit 0 and an empty stat; "public declarations: 218; undocumented: 0"; no match. Check:
  `--name baseline -- git diff --exit-code --stat 8e14dc566 -- Packages/ExperiencesRound03/ColorVaults
  Packages/ExperiencesRound03/GradientLocksmith Packages/VisualCore/Sources/VisualCoreScenes
  Packages/VisualCore/Tests/VisualCoreScenesTests docs/apps/gradient-locksmith`; `--name documented-decls-before --
  python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/ColorVaults --baseline
  .build/r03g1604-cv-api-before.txt --update`. Refs: spec §Lessons (documented declarations); plan §Order of work 1. — Verified 2026-12-25: baseline exit 0 (empty stat since 8e14dc566; last commit under the paths ac8a5f921 is older); documented-decls-before 218/0; none of the 21 new names has a whole-word match under Packages/; GL pins at SceneTests.swift:53-57; group c filter ci.yml:312, group d :323 (4 games); API baseline 6,511 file lines
- [X] T-R03G1604-002 (lead) Agent briefs: the frozen name list, the contract, the model values each agent's tests
  need (copied from spec §Model predictions, research D1 … D12 and contract §1, never re-derived by an agent), the
  rules for every file and the scratchpad target paths; agents A … D start together after T-001. Expected: every
  cross-agent reference installed at T-007, T-019 and T-025 matches the list (mismatches fixed in place and listed in
  those ticks). Check: `host-shared` (T-007), `build-scene` (T-019), `build-experience` (T-025). Refs:
  FR-R03G1604-001, plan §Parallel work and ownership. — Verified 2026-12-25: briefs with the frozen name list, contract and model values handed to agents A-D (scratchpad brief); every cross-agent reference compiled: host-shared, build-scene and build-experience-r2 exit 0 (build-experience exit 1 was the lead's own Package.swift bracket typo, fixed in place)

## Phase 2: Foundational — the shared sector ring and Gradient Locksmith's adoption (blocks every story)

- [X] T-R03G1604-003 [P] (agent A) Tests first in `VCT/MeshSectorRingTests.swift` (contract §1, `@Suite` with six
  tests; fixtures: the literal cases below, no seed):
  - `equalsTheDirectCalls`: for S in 3 … 12, firstSpoke 0 ..< S, share 0.9, 0.3 and 0.8, steps 1 … 4, bases
    (0, 0, 0) and (1.5, 0.28, −2.25), alternating heights 0.06 / 0.18: `Mesh.digest` equals that of `Mesh.merged` of
    the direct `MeshOutline.annularSector` + `Mesh.flatPrism` calls written in the test with Gradient Locksmith's
    expressions (`Double.pi / 2 - 2 * Double.pi * Double(q) / Double(S)`, `share * (2 * Double.pi / Double(S)) / 2`);
  - `countsFollowTheFormula`: 6 S (2 steps + 2) vertices, S (8 steps + 4) triangles; S 12, steps 4: 720 and 432;
  - `validatesClosed`: share 0.8 and 0.9 rings validate with closure required, 0 boundary edges;
  - `hueZeroPointsNorth`: sector 0 of firstSpoke 0 has its outline centroid in direction (0, ·, −1) from the base
    within 1e-12; sectors run clockwise seen from above (sector 3 of 12 points to +x);
  - `toothBaseIsExact`: `(0.17 - 0.06 / 2) + 0.06 / 2 == 0.17`, and a ring with base y 0.14 and heights 0.06 equals
    the direct teeth centred at y 0.17 (digest);
  - `refusals`: heights `[]`, a NaN base, share 0, −0.1, 1.1 and NaN, firstSpoke −1 and S each throw `.invalidInput`
    (plain `catch`, case compared); a height 0 and inner ≥ outer throw the builders' `.invalidInput`.
  Expected: fails to build until T-004, passes after. Check: `host-shared` (T-007). Refs: research D0;
  checklist CHK026, CHK027, CHK045; FR-R03G1604-004. — Verified 2026-12-25: MeshSectorRingTests (6 tests, one suite) installed from agent A; host-shared exit 0 (6 tests in 1 suite passed); the tooth-base expect rewritten with typed Double locals after a type-check timeout, same arithmetic
- [X] T-R03G1604-004 (agent A) `VCS/MeshPlacement+SectorRing.swift`: `extension Mesh { public static func
  sectorRing(around base: Vec3, inner: Double, outer: Double, heights: [Double], share: Double, firstSpoke: Int,
  steps: Int) throws(MeshError) -> Mesh }` exactly per contract §1 and research D0: refusals in the order no sector,
  non-finite base, share outside (0, 1], firstSpoke outside 0 ..< S, before any build; sector j is spoke
  q = (j + firstSpoke) mod S, the angle, half span and centre written with the contract's exact expressions; merged
  in sector order; the outline, prism and merge errors pass through. `///` docs give range, cost (6 S (2 steps + 2)
  vertices), determinism and that a share of 1 makes neighbours touch; the declaration fits the baseline line
  `public static func sectorRing(around base: Vec3, inner: Double, outer: Double, heights: [Double],` (the line
  break after `heights: [Double],` as the contract writes it). No game word. Expected: T-003 passes. Check:
  `host-shared`, `documented-api` (T-007). Refs: research D0; contract §1. — Verified 2026-12-25: Mesh.sectorRing installed (MeshPlacement+SectorRing.swift, contract §1 signature, refusals in contract order); host-shared, host-visualcore-scenes (821 tests in 80 suites), documented-api and api exit 0
- [X] T-R03G1604-005 (lead) Draft the adoption in a scratchpad copy of `GL/Scene/GradientLocksmithSceneCompiler.swift`:
  `wheelMesh` (:197 … :239) becomes the two `Mesh.sectorRing` calls of contract §2 (blocks around (0, 0, 0) with
  `share: blockShare`, `firstSpoke: offset`, `steps: detail.arcSteps`; for `.geared` teeth around
  `Vec3(0, toothCentre - toothDepth / 2, 0)` with `share: toothShare`, `steps: 1`), the handle sphere appended as
  today and one `Mesh.merged(meshes)`; the locals `sectorAngle`, `blockHalf`, `toothHalf` go, `outlineAngle` stays
  (LockPartCodes uses it). Expected: bit-identical meshes (research D0 (a) … (e)). Check: `gl-unchanged`, `gl-pins`,
  `manifest-gl` (T-006). Refs: contract §2; checklist CHK027, CHK028; plan §Decisions (ring). — Verified 2026-12-25: adoption drafted by agent A in the scratchpad (wheelMesh -21/+7 lines, sectorAngle/blockHalf/toothHalf removed, outlineAngle kept); installed at T-006; gl-unchanged, gl-pins, manifest-gl exit 0
- [X] T-R03G1604-006 (lead) Install the lift and the adoption in the install window (the `pgrep` prints nothing; no
  other chain or script-test run): scan A's two drafts and the adoption for e-mail- or UUID-shaped literals,
  absolute paths and denylisted names; copy the four files in together; then prove Gradient Locksmith unchanged and
  refresh its manifest: `python3 scripts/check_package_manifest.py --experience r03-g06.gradient-locksmith --write`
  (only the compiler's hash moves; read the diff). Expected: exit 0 each; `gl-unchanged` passes every Gradient
  Locksmith host suite with its five pinned scene digests; `gl-pins` prints lines 53 … 57 equal to `8e14dc566`'s.
  Check: `--name gl-unchanged -- timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
  GradientLocksmith`; `--name gl-pins -- python3 scripts/compare_line_range.py 8e14dc566
  Packages/ExperiencesRound03/GradientLocksmith/SceneTests/GradientLocksmithSceneTests.swift 53 57`; `--name
  manifest-gl -- python3 scripts/check_package_manifest.py --experience r03-g06.gradient-locksmith`. Refs: research
  D0; checklist CHK028; spec §Exit gates. — Verified 2026-12-25: install window (pgrep empty); scan clean; gl-unchanged exit 0 (208 tests in 17 suites, five pinned scene digests unchanged); gl-pins exit 0 (lines 53-57 equal to 8e14dc566); manifest-gl exit 0 after --write (only the compiler hash moved)
- [X] T-R03G1604-007 (lead) Lift checks, baseline line and the lift commit: compare A's references with the frozen
  list; `python3 scripts/check_public_api.py --update` and review the baseline diff to exactly +1 / −0 declaration
  lines (the `VisualCoreScenes | func | public static func sectorRing(around base: Vec3, inner: Double, outer: Double,
  heights: [Double],` line; "public declarations: 6510" → "6511"; the file, with its one-line header, 6,511 → 6,512
  lines); `Packages/VisualCore/README.md` VisualCoreScenes row names `Mesh.sectorRing` (own hunk); the slow-literal
  scan of the VisualCore test file (R03-G20-02's `type-check-scan-vc`; `type-check-scan` of T-028 builds only
  `Packages/ExperiencesRound03` and its dependencies' sources, never `MeshSectorRingTests.swift`); make the lift
  commit (§Commits) and push it with its baseline line after `prepush_scan.py`. Expected: exit 0 each; `host-shared`
  "Test run with 6 tests in 1 suite"; `host-visualcore-scenes` the whole target; `api` "public declarations: 6511;
  undocumented: 0" and PASS; no `-warn-long-expression-type-checking` warning naming `MeshSectorRingTests.swift` or
  `MeshPlacement+SectorRing.swift`. Check: `--name host-shared -- timeout 540 swift test --package-path
  Packages/VisualCore --filter MeshSectorRingTests`; `--name documented-api -- python3
  scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreScenes`; `--name api -- python3
  scripts/check_public_api.py`; `--name type-check-scan-vc -- timeout 540 swift build --package-path
  Packages/VisualCore --build-tests --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc
  -warn-long-expression-type-checking=100`; `--name host-visualcore-scenes -- timeout 540 swift test --package-path
  Packages/VisualCore --filter VisualCoreScenesTests`. Refs: research D0; checklist CHK026, CHK029, CHK030;
  constitution XIII; CLAUDE.md rule 13. — Verified 2026-12-25: A's references match the frozen list; api baseline +1/-0 (the sectorRing line; 6,511 declarations, 6,512 file lines); host-shared, documented-api, api, type-check-scan-vc (0 long-expression warnings), host-visualcore-scenes exit 0; Packages/VisualCore/README.md names Mesh.sectorRing

## Phase 3: The probe (fixes the detail rows before the compiler)

- [X] T-R03G1604-008 (lead) In the install window: `Package.swift` gains the test target `ColorVaultsSceneTests`
  (path `ColorVaults/SceneTests`; dependencies `ColorVaultsCore`, VisualCoreScenes, VisualCoreMath,
  VisualCoreSimulation; without `ColorVaultsScene` until T-019, since SwiftPM refuses a target without sources,
  R03-G10-04 U1) and `CV/SceneTests/ColorVaultsSceneProbeTests.swift` (suite `ColorVaultsSceneProbeTests`,
  non-failing: no `#expect`, no `Issue.record`; a thrown error is printed as `PROBE error <text>`), phase 1 (shared
  shapes only; an inline copy of the research D1 layout and a literal rules-maximum level, both marked for removal at
  T-021, as `fileprivate` helpers whose names are not on the frozen list, since C's file joins the same module):
  per row 0 … 3 `PROBE piece row
  <r> tile <v> <t> gate-turn <v> <t> gate-pinned <v> <t> floor <v> <t> tube <v> <t> bar <v> <t> beacon-circle3 <v>
  <t> star <v> <t>` and `PROBE rules-max row <r> vertices <v> parts 15`, the rules maximum's parts validated closed.
  Expected: exit 0; row 0 `tile 60 36 gate-turn 865 696 gate-pinned 1100 1020 floor 36 20 tube 209 340 bar 74 128
  beacon-circle3 507 836 star 48 28`, row 3 `tile 24 12 gate-turn 325 204 gate-pinned 380 252 floor 36 20 tube 45 56
  bar 22 32 beacon-circle3 183 224 star 48 28` (rows 1, 2 as spec §Model predictions); rules maximum 21727, 15523,
  12077, 7527. A differing value stops the scene work: the cause is traced (model or builder), research D4 is
  corrected first; a rerun of phase 1 is `probe-a2`, `-a3` … (§Evidence). Check: `--name probe -- timeout 540 swift
  test --package-path Packages/ExperiencesRound03 --filter ColorVaultsSceneProbeTests`. Refs: research D4;
  FR-R03G1604-010; checklist CHK002, CHK017, CHK018. — Verified 2026-12-25: probe exit 0 (1 test); every PROBE piece line for rows 0-3 equals the corrected model (row 0 gate-pinned 1100 1020, row 3 380 252) and rules-max 21727/15523/12077/7527 with parts 15, no PROBE error (every part closed); the first model's 1104/21767 values came from a cube formula 4 vertices too high (Implement amendments)

## Phase 4: User Story 1 — every vault becomes a scene (P1)

Independent test: the 100 curriculum levels compile at start and target on tiers 0 … 3 with the model's part kinds,
counts and records.

- [X] T-R03G1604-009 [P] (agent B) `CV/Scene/ColorVaultsScene.swift` exactly per contract §3: `VaultPartKind` (vault,
  gate, lights, targets, clashes), `VaultColorRole`, `VaultChamberRecord`, `VaultGateRecord`, `VaultTargetRecord`
  (each with `text` as data-model.md), `VaultScenePart`, `VaultSceneDetail` with `table` (research D4: rows (0, 4, 6,
  4, 3, 10, 16), (1, 3, 5, 3, 2, 8, 12), (2, 2, 4, 3, 2, 6, 8), (3, 1, 3, 2, 1, 4, 6) as tier, arcSteps, sphere,
  capsule, bevel, tubeSides, pathSamples), `ColorVaultsSceneError` (`reasonCode` "r3-g16.scene"; `.tier`,
  `.setting(reason:)`, `.budget(tier:vertices:)`, `.mesh(part:reason:)`; `SceneBudgetFailure`) and
  `VaultSceneSnapshot` with `recordsDigest` and `digest` computed on read (research D3: header "cv-scene 1", "<tier>
  <detail row>", per part "<kind> <index> <mesh digest> <records>", "judgement <text>"). Exactly the 74 public lines
  the contract counts; `///` on every declaration. Expected: T-010, T-012, T-014, T-016 pass. Check: `build-scene`,
  `host-scene` (T-019, T-020). Refs: contract §3; data-model.md; FR-R03G1604-001, 011. — Verified 2026-12-25: ColorVaultsScene.swift installed from agent B (74 public lines, 0 undocumented in iso); build-scene, host-scene and host-scene-a2 (RECORD pair, five equal digests), host-scene-r2 (27 tests in 3 suites) and pin-set exit 0
- [X] T-R03G1604-010 [P] [US1] (agent C) Tests first in `CV/SceneTests/ColorVaultsSceneTests.swift`, `@Suite
  ("ColorVaultsScene") struct ColorVaultsSceneTests` with `static let sweep` (800 scenes: curriculum order, start and
  target, tiers 0 … 3; built in a loop) and `enum VaultSceneFixtures` (§Fixtures):
  - `everyCurriculumLevelCompiles`: parts in the order vault, gates 1 … n − 1, lights (L > 0), targets, clashes
    (C > 0), 3 … 15 parts; per scene and row the model's vertices and triangles; the counts digest over the 200
    scenes (lines "<id> <label> <kinds> <v0> <t0> … <v3> <t3>\n", kinds like `v0,g1,l0,t0,c0`) equals
    `8de3a57387640a931e72ddabd3c8e650e8bc7cbdc4c018203991225e89890dd7`; row sums 1,276,758 / 938,586 / 715,558 /
    456,606; largest cv-096 start 15,721; least cv-019 start 1,106 (3 parts) (SC-001, CHK001, CHK022, CHK032);
  - `layoutIsTheFixedNest`: `vaultRadius` 4.0, `childShare` 0.38, `childOffset` 0.5, `floorStep` 0.14,
    `floorThickness` 0.10; every `VaultRoom` equals research D1 within 1e-9 (radii 4.0, 1.52, 0.5776, 0.219488 by
    depth); and the **plan box** (CHK015): over every sweep scene, the three fixtures and the rules maximum at tier 0,
    every vertex has |x| ≤ 3.464851, |z| ≤ 4.000000 + 1e-12, y ≥ 0 with the lowest y exactly 0; the largest |x|
    over the sweep is 2 cos(π/6) + 1.52 · 1.14 = 3.4648508… within 1e-9 (a depth-1 pointer on the east or west tile;
    reached at cv-034, cv-082, cv-086, cv-089, cv-097); the highest y ≤ 1.218700 + 5e-7 over scenes with a lit
    depth-1 chamber and ≤ 1.053200 + 5e-7 without a lit inner chamber (FR-002, CHK004, CHK015). The tolerance 5e-7 is
    half the model's printing unit (lengths are printed as micrometre integers, so a printed bound stands for a true
    maximum within ±5e-7), and binary64 rounding alone can exceed the decimal bound: a depth-1 beacon's top mark is
    0.24 + 0.535 · 1.52, which evaluates to 1.0532000000000001 > 1.0532; 5e-7 is far above that error and far below
    any geometric step (the smallest, 0.01 r at depth 3, is 2.2e-3);
  - `vaultHasOneFloorPerChamber`: 36 n vertices, 20 n triangles at every row; hexagon outlines keep 6 points on
    every row (FR-003, CHK005);
  - `gatesShowTheirFilterAndPointer`: per gate 12 tiles, height 0.18 r exactly where
    `HueStep(wrapping: i).isOnArc(from: HueStep(wrapping: start), width:)` holds else 0.06 r; the pointer centre
    within 1e-9 of (x + 1.08 r cos φ_h, bottom + h_h +
    0.07 r, z − 1.08 r sin φ_h) for the chamber's readout hue h; a sphere (row 0: 865 vertices per gate) when the
    gate turns, a cube (1,100) when pinned; counterexample 1: at cv-011's target gate 1's pointer is on tile 2 (hue),
    not tile 9 (shift), and at cv-081's target gate 2's on tile 4 (FR-004, SC-004, CHK008, CHK009, CHK044);
  - `lightsFollowTheField`: one tube exactly per `ColorVaultsField.lit` inner chamber, in chamber order, (Q + 3)
    (sides + 1) vertices each, each end within 1e-9 of P0 and P3 of research D2; no lights part when L = 0 (the 9
    all-dark starts, cv-008, cv-019); counterexample 2: no tube into cv-081's chamber 3 at its target (FR-005,
    CHK011);
  - `targetsShowTheirGlyphs`: one beacon per targeted inner chamber; the 264 hue targets by `HueStep(wrapping: t).glyph`
    (shape raw ÷ 3, marks raw mod 3 + 1, outline points 12 / 3 / 4 / 4), the 24 dark targets as the star (48 / 28),
    `holds` equal to `targetHolds == true` (FR-006, CHK012);
  - `clashesFollowTheJudgement`: one bar per clashing wall of `judge` (physical for a certified level), in its
    order, y = max(top_a, top_b) + 0.30 + 0.01 i; the 20 clash starts have a clashes part, no stored target has one;
    counterexample 3: cv-027's target has no bar although chambers 0/3 and 2/4 share hues (FR-007, CHK022, CHK024);
  - `recordsEqualTheField`: chamber, gate (blocked = parent lit ∧ on the arc), lights, target and clash records and
    the judgement equal `readout`, `lit` and `judge` at every start and target; cv-001's target records digest
    `675045207d36bced…` and start `a611647d7118de3a…`; the still records of cv-001 and cv-081 of spec §Model
    predictions; the records digest over the 200 scenes equals
    `aae02070dc576c04d9c994a0e43ac13d00fd311cf7b0572fcfbde2c76603d161` (US4 AC3, CHK003, CHK010, CHK013);
  - `oneTurnChangesOnlyItsSubtree`: over every witness turn, only the gate parts of the turned gate's subtree (1 … 8
    gates), the lights and clashes parts and the records differ; vault, targets and other gates equal (US1 AC3,
    CHK014);
  - `fixturesAreR03G1601s`: the three literal fixtures' fingerprints equal R03-G16-01's pinned values
    (`ColorVaultsLevelTests.swift:33`, `:34`, `:38`) and their start counts at row 0 equal the model (fx-small
    8,441 / 8,972, cx-clash 5,803 / 6,292, dozen 14,983 / 15,516) (CHK025).
  Expected: fails to build until T-011, passes after. Check: `host-scene` (T-020). Refs: US1; FR-R03G1604-001 … 007;
  SC-R03G1604-001, 004; spec §Counterexamples 1 … 3. — Verified 2026-12-25: ColorVaultsSceneTests.swift installed from agent C (25 scene tests, pin-set suite, shared 800-scene sweep; corrected cube values; cut to 50-72 s per run); build-scene, host-scene and host-scene-a2 (RECORD pair, five equal digests), host-scene-r2 (27 tests in 3 suites) and pin-set exit 0
- [X] T-R03G1604-011 [US1] (agent B) `CV/Scene/ColorVaultsSceneCompiler.swift`: `ColorVaultsSceneCompiler` with the
  five constants, `layout(_:)` (research D1, rooms in chamber order, children in chamber order), `hueAngle(_:)`, the
  validation of research D5 (tier, then "shifts count", "shift 0", "shift <k>", "pinned <k>"; nothing built before
  it passes) and the parts of research D2: the vault (`MeshOutline.polar` hexagon + `Mesh.flatPrism` per chamber),
  gate k (`Mesh.sectorRing` share 0.8, firstSpoke 0, heights 0.18 r / 0.06 r by `isOnArc`, plus `Mesh.dialMark` at
  the hue tile, one `Mesh.merged`), lights (`CubicBezierChain` → Q + 1 samples → `Mesh.tube`), targets (glyph or star
  prism + mark spheres), clashes (`Mesh.capsule`); records from `ColorVaultsField.readout`, `lit`, `judge`,
  `physicalJudge`. No private copy of a shared builder, regular polygon, coverage mask or part drawing. Expected:
  T-010 passes. Check: `build-scene` (T-019), `host-scene` (T-020). Refs: research D1 … D5; FR-R03G1604-001 … 007. — Verified 2026-12-25: ColorVaultsSceneCompiler.swift installed from agent B (records digest aae02070..., counts digest 8de3a573..., gate-builds 1,732, every part closed, plan box within 3.464851); build-scene, host-scene and host-scene-a2 (RECORD pair, five equal digests), host-scene-r2 (27 tests in 3 suites) and pin-set exit 0

## Phase 5: User Story 2 — bounded geometry on every tier (P1)

Independent test: every scene's batch plan fits its tier's "Chromatic logic" budget; step-down and refusal with
synthetic budgets.

- [X] T-R03G1604-012 [P] [US2] (agent C) Tests: `everySceneFitsItsTier` (`vertexCount` and `drawCalls` ≤ `try
  FamilyBudget.round3(.chromaticLogic, tier:)`; each row strictly fewer vertices than the row before with the same
  parts, tiles, pointers, tubes, beacons, marks and bars; ≤ 15 items, so `cap` and `invalidItem` cannot fire) (SC-002,
  CHK031, CHK034); `overBudgetStepsDown` (the internal `compile(_:setting:tier:budget:)` with a budget one vertex below
  cv-096's tier-0 count gives `detailTier` 1 with equal parts and records); `tooSmallBudgetIsRefused` (100 vertices
  gives `.budget`, reason code "r3-g16.scene"); `rulesMaximumFitsEveryTier` (21,727 / 15,523 / 12,077 / 7,527 at
  rows 0 … 3, row 0 < 39,321; largest part 5,577 < 262,144, so `Mesh.merged`'s `.budget` cannot fire);
  `budgetsExistForEveryTier` (`FamilyBudget.round3(.chromaticLogic, tier:)` exists for 0 … 3 with 196,608 / 117,964
  / 68,812 / 39,321 vertices and 64 draws). Check: `host-scene` (T-020). Refs: US2; FR-R03G1604-008; research D4,
  D10. — Verified 2026-12-25: ColorVaultsSceneTests.swift installed from agent C (25 scene tests, pin-set suite, shared 800-scene sweep; corrected cube values; cut to 50-72 s per run); build-scene, host-scene and host-scene-a2 (RECORD pair, five equal digests), host-scene-r2 (27 tests in 3 suites) and pin-set exit 0
- [X] T-R03G1604-013 [US2] (agent B) In the compiler: `SceneRowPlan.firstFitting(from: tier, rowCount: 4, budget:,
  as: ColorVaultsSceneError.self, …)`, the internal `compile(_:setting:tier:budget:)`, `detailTier`, `vertexCount`,
  `drawCalls`; `unknownBudget` → `.tier`; past row 3 `.budget(tier:vertices:)`; another plan error `.mesh(part:
  "scene", …)`. Check: `host-scene` (T-020). Refs: FR-R03G1604-008; research D5. — Verified 2026-12-25: ColorVaultsSceneCompiler.swift installed from agent B (records digest aae02070..., counts digest 8de3a573..., gate-builds 1,732, every part closed, plan box within 3.464851); build-scene, host-scene and host-scene-a2 (RECORD pair, five equal digests), host-scene-r2 (27 tests in 3 suites) and pin-set exit 0

## Phase 6: User Story 3 — well-formed meshes (P1)

Independent test: every part of the 800 scenes and of the edge levels validates closed with counts equal to the
builders' formulas.

- [X] T-R03G1604-014 [P] [US3] (agent C) Tests: `everyPartIsClosed` over the sweep (valid report, 0 boundary edges,
  edges = 3 T ÷ 2; SC-003, CHK016); `edgeLevelsAreClosed` over the three fixtures and the rules maximum at start and
  every one-turn setting on tiers 0 … 3 (depth-3 rooms of radius 0.219488, pinned and width-0 gates, a dark target
  that holds, the certified-impossible level with judgement `impossible`; counts equal the model's; the `polar` and
  `annularSector` refusals cannot fire: radii ≥ 0.219488 · 1.04 > 0, inner < outer) (CHK033, CHK043, D10 row 4).
  Check: `host-scene` (T-020). Refs: US3; FR-R03G1604-009. — Verified 2026-12-25: ColorVaultsSceneTests.swift installed from agent C (25 scene tests, pin-set suite, shared 800-scene sweep; corrected cube values; cut to 50-72 s per run); build-scene, host-scene and host-scene-a2 (RECORD pair, five equal digests), host-scene-r2 (27 tests in 3 suites) and pin-set exit 0
- [X] T-R03G1604-015 [US3] (agent B) In the compiler: every part through `SceneMeshBuild.closed` with the name
  "<kind> <index>" in `.mesh(part:reason:)`; no partial snapshot on a throw. Check: `host-scene` (T-020). Refs:
  FR-R03G1604-009; plan §Swift boundary. — Verified 2026-12-25: ColorVaultsSceneCompiler.swift installed from agent B (records digest aae02070..., counts digest 8de3a573..., gate-builds 1,732, every part closed, plan box within 3.464851); build-scene, host-scene and host-scene-a2 (RECORD pair, five equal digests), host-scene-r2 (27 tests in 3 suites) and pin-set exit 0

## Phase 7: User Story 4 — the same scene everywhere, separate from the truth (P1)

Independent test: 5 pinned digests on the host, equal on both simulators; play fingerprint unchanged; cache equals
compile; refusals.

- [X] T-R03G1604-016 [P] [US4] (agent C) Tests:
  - `digestsArePinned`: cv-001, cv-021, cv-041, cv-061, cv-081 at their targets, tier 0; prints `PROBE scene-digest
    <id> <hex>`; compares only when the pin is not "RECORD" (non-failing helper, §RECORD rule); the digest recomputed
    from research D3's definition equals `snapshot.digest` (SC-005, CHK013, CHK036);
  - second suite in the same file: `@Suite struct ColorVaultsPinSetTests` with one test `noDigestIsRecord` reading
    `ColorVaultsSceneTests.pinnedDigests` (five keys, none "RECORD", each 64 hex) (CHK037);
  - `replayGivesOneDigestPerSetting`: each entry's `turns` applied from `level.startSetting` with
    `ColorVaultsPuzzle(level:).apply(_:to:)` give one digest per setting, equal on a second compile (SC-005, CHK039);
  - `cacheEqualsCompileAndCountsGateBuilds`: `VaultSceneCache` snapshots over each start and witness equal `compile`;
    `levelBuilds` 1 per row; `gateBuilds` 1,732 per row in total (cv-081 56) (FR-010, CHK039);
  - `gateCacheEvictsOldestPastItsCap`: `init(level:gateCap: 4)` on the rules maximum keeps ≤ 4 gate meshes, drops the
    oldest first, snapshots still equal `compile`; a real level has ≤ 132 keys < 256 (D10 row 12, CHK047);
  - `compilingLeavesThePlayStateUnchanged`: `ColorVaultsPlay.fingerprint` before and after compiling (SC-007,
    CHK040);
  - `impossibleLevelDigestsApart`: `r03-g16-cx-clash` and the same level with `certifiedImpossible: false` give equal
    parts and records but different digests and judgements (`impossible` against physical `unmatched:3::`) (CHK023);
  - `refusals`: tier −1 and 4, a short shifts list ("shifts count"), outer shift 1 ("shift 0"), a shift 12 ("shift
    <k>"), a moved pinned gate ("pinned <k>") each throw with "r3-g16.scene" in research D5's order; `compile` accepts
    exactly what `isBoard` accepts on every refusal fixture and every one-turn neighbour of the 100 starts (SC-007
    ≥ 6, CHK007, CHK019);
  - `probeCompileTimeOfTheLargestLevel`: prints `PROBE scene-compile-ms cv-096 <ms>` for cv-096's start, tier 0;
    printed only (SC-008, CHK048).
  Check: `host-scene`, `host-scene-r2`, `pin-set` (T-020), `compile-time` (T-029). Refs: US4; FR-R03G1604-010 … 012. — Verified 2026-12-25: ColorVaultsSceneTests.swift installed from agent C (25 scene tests, pin-set suite, shared 800-scene sweep; corrected cube values; cut to 50-72 s per run); build-scene, host-scene and host-scene-a2 (RECORD pair, five equal digests), host-scene-r2 (27 tests in 3 suites) and pin-set exit 0
- [X] T-R03G1604-017 [US4] (agent B) `VaultSceneCache` (research D6: vault and targets per row, gate meshes keyed by
  (row, gate, hue), cap 256 per row through the internal `init(level:gateCap:)`, oldest first; lights, clashes and
  records per snapshot; `compile` uses a fresh cache), `recordsDigest` and `digest` (D3), bounds via
  `MeshBounds.sphere(enclosing:)` and `camera(_:)` via `SphereFraming.authoredCamera(centre:radius:)`. Check:
  `host-scene` (T-020). Refs: FR-R03G1604-010, 011; research D3, D6. — Verified 2026-12-25: ColorVaultsSceneCompiler.swift installed from agent B (records digest aae02070..., counts digest 8de3a573..., gate-builds 1,732, every part closed, plan box within 3.464851); build-scene, host-scene and host-scene-a2 (RECORD pair, five equal digests), host-scene-r2 (27 tests in 3 suites) and pin-set exit 0
- [X] T-R03G1604-018 (lead) Reasons that cannot fire, mapped before install: confirm each of the twelve rows of
  research D10 is asserted by its named test in C's draft (the `Mesh.tube` and `CubicBezierChain` rows by
  `lightsFollowTheField`, the capsule by `clashesFollowTheJudgement`, the ring and dial mark by
  `gatesShowTheirFilterAndPointer`, …); a missing row goes back to agent C before T-019. Expected: 12 of 12 mapped.
  Check: `host-scene` (T-020). Refs: FR-R03G1604-012; checklist CHK050, CHK051. — Verified 2026-12-25: 12 of 12 research D10 rows mapped to named tests in C's draft (notes list); host-scene exit 0
- [X] T-R03G1604-019 (lead) Install the scene in the install window: compare B's and C's cross-references with the
  frozen list; scan the three drafts for e-mail- or UUID-shaped literals, absolute paths and denylisted names;
  `Package.swift` gains the product `.library(name: "ColorVaultsScene", …)` under the comment "R03-G16-04: Color
  Vaults' scene compiler and its GL drawing." and `.target(name: "ColorVaultsScene", dependencies:
  ["ColorVaultsCore", VisualCoreScenes, VisualCoreMath], path: "ColorVaults/Scene")`, and `ColorVaultsSceneTests`
  gains `ColorVaultsScene`; copy the three files in; fix compile errors in place (listed in the tick). Expected:
  exit 0. Check: `--name build-scene -- timeout 540 swift build --package-path Packages/ExperiencesRound03
  --build-tests`. Refs: plan §Package dependency graph; checklist CHK020. — Verified 2026-12-25: install window (no repo build running); scans clean; Package.swift gains the ColorVaultsScene product and target and the scene-test dependency; build-scene exit 0 with no compile error
- [X] T-R03G1604-020 (lead) Host runs and the pins (RECORD rule): `host-scene` and `host-scene-a2` in their own calls,
  each exit 0 and both printing the same five `PROBE scene-digest` values (compared from the two logs by the exact
  pattern); a RECORD run that fails or disagrees is followed by `host-scene-a3`, `-a4` … (same argv), and the pair is
  the first two exit-0 runs on the same tree with equal digests; write the five values into `pinnedDigests`; then
  `host-scene-r2` and `pin-set`. Each `host-scene*` run also runs the probe (still phase 1 here), since the filter
  selects the whole test target (§Test time). Expected: exit 0 each; the sweep's class time printed (about 35 … 52
  s) and each run's elapsed time below 432 s (estimated 60 … 240 s with the build). Check: `--name host-scene --
  timeout 540 swift test
  --package-path Packages/ExperiencesRound03 --filter ColorVaultsSceneTests --skip ColorVaultsPinSetTests`; `--name
  host-scene-a2` (same argv); `--name host-scene-r2 -- timeout 540 swift test --package-path
  Packages/ExperiencesRound03 --filter ColorVaultsSceneTests`; `--name pin-set -- timeout 540 swift test
  --package-path Packages/ExperiencesRound03 --filter ColorVaultsPinSetTests`. Refs: SC-R03G1604-001 … 005, 007;
  research D11; checklist CHK036, CHK037. — Verified 2026-12-25: host-scene (60.5 s) and host-scene-a2 (72.2 s) exit 0 with the same five PROBE scene-digest values (cv-001 bbbc9c02..., cv-021 af5b9e60..., cv-041 5b223435..., cv-061 9ef3f5d4..., cv-081 7eb2e3bf...); pinned; host-scene-r2 exit 0 (27 tests in 3 suites, 107.8 s); pin-set exit 0
- [X] T-R03G1604-021 (lead) Probe phase 2 through the compiler: `ColorVaultsSceneProbeTests` replaces its inline
  layout with `ColorVaultsSceneCompiler.layout` and its rules-maximum literal with `VaultSceneFixtures.rulesMaximum()`,
  and reads `ColorVaultsSceneTests.sweep` and `VaultSceneFixtures`
  (no second sweep), and prints every FR-R03G1604-010 line of contract §5: `PROBE scene …` for the 200 curriculum
  scenes and the three fixtures, `PROBE rows-sum`, `PROBE largest`, `PROBE least`, `PROBE still <id> parts …` for
  the five stills, `PROBE counterexample 1 206 targets 103`, `… 2 44 targets 13`, `… 3 55 levels 35`, `PROBE
  gate-builds <id> <n>` and `PROBE gate-builds-total 1732`, `PROBE records-digest-200 <hex>`, `PROBE
  counts-digest-200 <hex>`. Expected: exit 0; the phase-1 lines equal `probe`'s; rows-sum 1276758, 938586, 715558,
  456606; largest row 0 cv-096 start 15721; least row 0 cv-019 start 1106; still parts cv-001 4 (1,315), cv-021 7
  (5,658), cv-041 7 (5,278), cv-061 7 (6,027), cv-081 11 (10,148); records-digest-200 `aae02070…`, counts-digest-200
  `8de3a573…`; `probe-r2` computes the sweep in its own process (estimated 50 … 150 s); a rerun is `probe-r3`.
  Check: `--name probe-r2 -- timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
  ColorVaultsSceneProbeTests`. Refs: FR-R03G1604-010; checklist CHK003, CHK024, CHK032. — Verified 2026-12-25: phase-2 probe installed from a drafting agent (compiler layout, VaultSceneFixtures.rulesMaximum(), the shared sweep, Probe* helpers removed, @testable import for the mesh functions, two small literal levels for the beacon and star pieces); probe-r2 exit 0 (2 tests, 33.6 s, 334 PROBE lines, 0 errors): phase-1 lines equal; rows-sum 1276758/938586/715558/456606; largest cv-096 15721; least cv-019 1106; stills cv-001 1,315, cv-021 5,658, cv-041 5,278, cv-061 6,027, cv-081 10,148 at row 0; counterexamples 206/103, 44/13, 55/35; gate-builds-total 1732; records aae02070..., counts 8de3a573...
- [X] T-R03G1604-022 (lead) CI group move and the scene commit: in `.github/workflows/ci.yml` (own hunk) `ColorVaults`
  leaves group c's filter (line 312) and ends group d's (line 323:
  `SpectrumGarden|SurfaceSonata|InterferenceOrchard|PolarWaveglass|ColorVaults`) with a dated comment in the block
  above line 323 ("R03-G16-04 (2026-12-25): ColorVaults moves to group d with its scene suites; clarify 4"); if
  another gate changed either filter meanwhile, the committed filter is edited and named in the tick. Then the scene
  commit (§Commits) and `prepush_scan.py`. Expected: quickstart step 6 holds. Check: `ci-mirror-c`, `ci-mirror-d`
  (T-030). Refs: research D9; spec clarify 4; checklist CHK021, CHK049. — Verified 2026-12-25: ci.yml own hunk (ColorVaults leaves group c, ends group d, dated comment), committed as d8af791d7 after the scene commit 801b3ea8a; ci-mirror-c 415 s and ci-mirror-d 396 s exit 0 (T-030); prepush_scan passed at its push

## Phase 8: User Story 5 — real stills from the GL renderer (P2)

Independent test: 5 stills per runtime meet the coverage bounds; failure, release and rebuild paths hold.

- [X] T-R03G1604-023 [P] [US5] (agent D) Tests first in `CV/ExperienceTests/ColorVaultsStillTests.swift` (`#if
  os(iOS)`; shape of `StandingWaveGardenStillTests` at commit `263c01177`): `stillsMatchTheCPUCoverage` (cv-001,
  cv-021, cv-041, cv-061, cv-081 at their targets, tier 0, 256 × 256 through `RenderHost.renderOffscreen`; reference
  `ProjectedCoverage.mask` with the camera's `projection(aspect: 1) · view()`; drawn ≥ 0.95 within 1 px, stray ≤ 0.02;
  prints `PROBE still <id> <runtime> sha256=<hex>` and `PROBE still-coverage <id> <runtime> covered <n> drawn <r>
  stray <r>`; PNGs only when `VC_WRITE_STILLS` is set; the play fingerprint unchanged) (SC-006, CHK040, CHK041);
  `releaseAndRebuild` (release, memory warning, `RenderHost.recreateContext()`, rebuild from the CPU snapshot, equal
  coverage); `failureDrawsNothingPartial` (`failSetupForTesting` and `failAfterBuildsForTesting`: `failureReason`
  set, `gpuParts` 0, only the clear colour drawn) (CHK042). Check: `sim-27`, `sim-26` (T-025). Refs: US5;
  FR-R03G1604-011; research D7. — Verified 2026-12-25: ColorVaultsStillTests.swift installed from agent D (3 tests: coverage, stills, digests); build-experience-r2, sim-27 and sim-26 (27 scene tests + 3 still tests each; five scene digests equal to the host's, 5 of 5 on 3 of 3 platforms), stills-27 and stills-26 exit 0
- [X] T-R03G1604-024 [US5] (agent D) `CV/Experience/ColorVaultsGeometryDrawing.swift` (`#if os(iOS)`): the 11 public
  lines of contract §4 over `PartMeshDrawing<VaultPartKey>`, one Lambert `MeshRenderer` per part with the colour
  roles of research D7, clear black, the `SphereFraming` camera of the snapshot's bounds, `MemoryWarningObserver`
  from `setup` to `teardown`, `update` rebuilding only parts whose mesh changed; the internal seams of the frozen
  list. Expected: T-023 passes. Check: `sim-27`, `sim-26` (T-025). Refs: contract §4; plan §Context lifecycle;
  FR-R03G1604-011; constitution I, III. — Verified 2026-12-25: ColorVaultsGeometryDrawing.swift installed from agent D (11 public lines, #if os(iOS)); build-experience-r2, sim-27 and sim-26 (27 scene tests + 3 still tests each; five scene digests equal to the host's, 5 of 5 on 3 of 3 platforms), stills-27 and stills-26 exit 0; coverage covered 12995-13102, drawn 1.0, stray 0.0
- [X] T-R03G1604-025 (lead) Install the experience in the install window: compare D's references with the frozen
  list; scan the drafts; `Package.swift` gains `.library(name: "ColorVaultsExperience", …)`, `.target(name:
  "ColorVaultsExperience", dependencies: ["ColorVaultsScene", "ColorVaultsCore", VisualCoreRendering (iOS only),
  VisualCoreScenes, VisualCoreMath], path: "ColorVaults/Experience")` and `.testTarget(name:
  "ColorVaultsExperienceTests", dependencies: ["ColorVaultsExperience", "ColorVaultsScene", "ColorVaultsCore",
  VisualCoreRendering (iOS only), VisualCoreScenes, VisualCoreMath], path: "ColorVaults/ExperienceTests")` (plan
  §Package dependency graph; the products as written there); copy the two files in; then both runtimes (in
  parallel) and the stills with `TEST_RUNNER_VC_WRITE_STILLS` exported in the shell (the absolute path of
  `docs/apps/color-vaults/stills/ios27`, then `ios26`; never in an argv). Expected: exit 0 each; `sim-27` and `sim-26`
  print the five pinned digests (equal to the host, 5 of 5 on 3 of 3 platforms) and the still lines; 10 PNGs written.
  The four simulator checks run with run-check's `--timeout 540` (§Evidence). Check: `--name build-experience --
  timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests`; `--name sim-27 -- python3
  scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
  --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing ColorVaultsSceneTests
  ColorVaultsExperienceTests --result-name r03g1604-sim-27`; `--name sim-26` (same with `--destination sim-26.5`
  and `--result-name r03g1604-sim-26`); `--name stills-27 -- python3 scripts/xcodebuild_package.py --package
  Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test
  --only-testing ColorVaultsExperienceTests/ColorVaultsStillTests --result-name r03g1604-stills-27`; `--name
  stills-26` (same with `sim-26.5` and `r03g1604-stills-26`). If a simulator digest differs, the gate stops on that
  check and the differing builder is traced and fixed in shared code (research D11). Refs: SC-R03G1604-005, 006;
  checklist CHK038, CHK041, CHK046. — Verified 2026-12-25: install window (no xcodebuild); scans clean; Package.swift gains the ColorVaultsExperience product, target and test target; build-experience exit 1 on the lead's doubled bracket, build-experience-r2 exit 0; sim-27, sim-26 (parallel), stills-27, stills-26 exit 0 with TEST_RUNNER_VC_WRITE_STILLS exported in the shell; 10 PNGs written
- [X] T-R03G1604-026 (lead) The experience commit (§Commits) with the 10 PNGs under
  `docs/apps/color-vaults/stills/ios27/` and `ios26/` (`cv-001.png` … `cv-081.png`, their SHA-256 equal to the
  `PROBE still` lines); `prepush_scan.py`. Expected: 10 files, scan clean. Check: the stills checks of T-025; source
  hash (the commit). Refs: SC-R03G1604-006; checklist CHK041. — Verified 2026-12-25: 10 PNGs under docs/apps/color-vaults/stills/ios27 and ios26, SHA-256 equal to the PROBE still lines (cv-001 975c1619..., cv-021 cc7b289e..., cv-041 6946756c..., cv-061 0c5aa84c..., cv-081 0a22131c..., identical on both runtimes); prepush_scan.py passes

## Phase 9: Polish — counts, scans, CI, reference, scripts

- [X] T-R03G1604-027 (lead) Not touched at this gate (§Not touched; checklist CHK054): `project.yml`,
  `Catalog/registrations.json`, `RealCatalogTests.swift`'s registrations list and `scripts/test_scripts.py`'s linked
  products are unchanged by the gate's commits, and no `xcodegen generate` ran (no app target links Color Vaults;
  Gradient Locksmith's links unchanged). Expected: none of the four paths appears in `git show --stat` of the gate's
  commits (listed in the tick). Check: source hash (the gate's commits). Refs: plan §Structure Decision; spec
  §Canonical overrides (packaging). — Verified 2026-12-25: none of project.yml, Catalog/registrations.json, RealCatalogTests.swift or scripts/test_scripts.py appears in git show --stat of the gate's 16 commits (28f6735c4 d8af791d7 801b3ea8a bdbb4b6bd 93e804ae4 90691537f 0b3f9dbd8 a36509aab 413789c6a 15a86aab1 2f9c6895a 491fa2944 0e4242edb f33625d04 8e14dc566 a6b6555ac)
- [X] T-R03G1604-028 (lead) Documented declarations and the slow-literal scan. Expected: exit 0; "public
  declarations: 303; undocumented: 0" (218 + 74 Scene + 11 Experience); no `-warn-long-expression-type-checking`
  warning in the Color Vaults or sector-ring files (read from the log). Check: `--name documented-decls -- python3
  scripts/check_public_api.py --packages Packages/ExperiencesRound03/ColorVaults --baseline
  .build/r03g1604-cv-api.txt --update`; `--name type-check-scan -- timeout 540 swift build --package-path
  Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc
  -warn-long-expression-type-checking=100`. Refs: spec §Lessons; contract §3 Counts; checklist CHK058. — Verified 2026-12-25: documented-decls 'public declarations: 303; undocumented: 0' (218 + 74 + 11); type-check-scan exit 0 with no long-expression warning naming a Color Vaults or sector-ring file
- [X] T-R03G1604-029 (lead) Compile time in release. Expected: exit 0; `PROBE scene-compile-ms cv-096 <ms>` under 50
  (printed, never asserted; recorded in research). Check: `--name compile-time -- timeout 540 swift test -c release
  -Xswiftc -DVISUALCORE_AUTOMATION --package-path Packages/ExperiencesRound03 --filter
  ColorVaultsSceneTests.probeCompileTimeOfTheLargestLevel`. Refs: SC-R03G1604-008; checklist CHK048. — Verified 2026-12-25: compile-time exit 0 (release, VISUALCORE_AUTOMATION): PROBE scene-compile-ms cv-096 18.898, under 50; recorded in research at T-035
- [X] T-R03G1604-030 (lead) CI mirrors, alone, in Phase 9, never before T-022's `ci.yml` move is committed: the
  `ci-mirror-c` argv below is group c's filter without `ColorVaults`, which is the committed filter only from that
  commit on (run earlier, it would time a filter CI does not run). Re-read both filters from
  `.github/workflows/ci.yml` at run time (the committed filter wins over the argv below, and a change is named in the
  tick); group c's last mirror with `ColorVaults` took 384.0 s (`R03-G20-02.ci-mirror-c`). Expected: exit 0
  each within 540 s; group c about 361 … 383 s, group d about 366 … 383 s; above 432 s a warning is recorded in
  research for the next gate of that group; past 459 s the group's heaviest game moves (own `ci.yml` hunk, dated
  comment) and the mirrors rerun as `-r2`. Check: `ci-mirror-c` and `ci-mirror-d` as in the table below (plan rows
  21, 22; the pipes are regular-expression alternation inside one quoted argument, not shell pipes). Refs: research
  D9; spec §Lessons; SC-R03G1604-008; checklist CHK049. — Verified 2026-12-25: filters re-read from ci.yml, equal to the argvs; ci-mirror-c exit 0 in 415 s (13 games, above the estimate, below 432 s) and ci-mirror-d exit 0 in 396 s (ColorVaults 28 tests in 3 suites, 58 s), each alone; no move

| Check | Argv after `--name <check> --` |
|---|---|
| `ci-mirror-c` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'PhasePrism\|StandingWaveGarden\|SinewaveSculptor\|NeonMosaicRoute\|PhotonOrchard\|WavefrontWeaver\|PendulumTimeglass\|TimeLockLabyrinth\|PhaseGarden\|MoireObservatory\|AuroraGeode\|SnowflakeFoundry\|GeodeLocksmith'` |
| `ci-mirror-d` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'SpectrumGarden\|SurfaceSonata\|InterferenceOrchard\|PolarWaveglass\|ColorVaults'` |

- [X] T-R03G1604-031 (lead) Docs: `README.md` R03-G16 row "R03-G16-04 implemented, close pending" with the scene's
  facts (5 part kinds, `Mesh.sectorRing`, 800 scenes, 5 pinned digests, 10 stills) and the ExperiencesRound03
  package row, and its date; `docs/automatedtesting.md` R03-G16-04 entry (the scene commands, the RECORD path and
  `ColorVaultsPinSetTests`, the probe lines, the group c → d move, the install window, its "Last updated" line);
  `Packages/VisualCore/README.md` checked (T-007); shared files staged by own hunks only. Expected: exit 0. Check:
  `--name docs -- python3 scripts/validate_docs.py`. Refs: CLAUDE.md rules 16, 17; spec §Exit gates. — Verified 2026-12-25: README R03-G16 row 'R03-G16-04 implemented, close pending' (5 part kinds, Mesh.sectorRing, 800 scenes, 5 pinned digests, 10 stills) and the ExperiencesRound03 package row, staged by own hunks; testing doc R03-G16-04 entry and Last updated line; Packages/VisualCore/README.md checked (T-007 paragraph present); docs exit 0 (611 dossiers, 0 problems)
- [X] T-R03G1604-032 (lead) The seven-step ProjectM reference regression in two chunks (VisualCoreScenes changed;
  CLAUDE.md rule 13), alone. Expected: exit 0 each. Check: `--name reference-1 -- python3 scripts/release_check.py
  --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean`; `--name reference-2 --
  python3 scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26
  projectm-reference-ios27 projectm-reference-ios26`. Refs: plan Constitution II-a; checklist CHK030. — Verified 2026-12-25: reference-1 and reference-2 exit 0, each alone
- [X] T-R03G1604-033 (lead) The script tests alone in three parts (no other run-check, tick, ledger write or agent
  write meanwhile, in this or another gate). Expected: exit 0 each. Check: `--name script-tests-a -- python3
  scripts/test_scripts.py -k '__main__.[A-L]*'`; `--name script-tests-b -- python3 scripts/test_scripts.py -k
  '__main__.[M-Z]*'`; `--name script-tests-c -- python3 scripts/test_scripts.py -k 'tool_tests_*'`. Refs: spec §Exit
  gates. — Verified 2026-12-25: script-tests-a, -b and -c exit 0, alone (no other run-check, tick or ledger write meanwhile)
- [X] T-R03G1604-034 (lead) After the pushes of the lift, scene and experience commits, read their `ci` runs (`gh
  run list`; `gh run watch` only for a run already `in_progress`; never stop to wait); a failure is fixed before the
  next gate; a runner-capacity cancel is rerun with `gh run rerun --failed`. Record run ids, outcome and the group c
  and d durations in research §CI state at implement. Check: `--name ci-read -- gh run list --workflow ci.yml --branch
  main --limit 3`. Refs: plan §Order of work 7. — Verified 2026-12-26: ci-read exit 0; run 51898274382 on dc8dd48ea (lift, scene and experience commits inside) success in every job, group c 1,927 s and group d 1,610 s job time; three queued runs cancelled for runner capacity; research §CI state at implement

## Phase 10: Reconcile and close

- [X] T-R03G1604-035 (lead) Reconcile the text with the installed code: contracts/scene.md (every public and internal
  declaration and fixture name as installed; counts 74 / 11), data-model.md, plan.md (file table and agent letters,
  the measured sweep, mirror and compile times), research D1 (plan box), D4, D9, D10, D11 and §CI state at implement,
  quickstart; the test file headers carry no stale "RECORD" or "not yet confirmed" wording once a run confirmed the
  value; amendments recorded in this file. Expected: exit 0. Check: the next free `documented-decls-rN` (argv as
  T-028, only after a source change); the next free `docs-rN` (argv as T-031); after any edit to `CV/SceneTests/`
  (a header included) the next free `host-scene-rN` (argv as `host-scene-r2`) and then `pin-set-rN` (argv as
  `pin-set`). Refs: spec §Lessons; FR-R03G1604-012. — Verified 2026-12-25: contract, data model, plan, research and quickstart reconciled to the installed code from a drafting agent's copies (Reconcile amendments R1, R2); scene-test comments only: host-scene-r3 exit 0 (28 tests in 3 suites) and pin-set-r2 exit 0; documented-decls-r2 303/0; docs-r2 exit 0
- [X] T-R03G1604-036 (lead) Run `/speckit-converge` and `/speckit-implement`, each through its skill, until converge
  appends nothing; every appended task is ticked only on an exit-0 run of the checks it names, and any converge or
  implement edit to `CV/SceneTests/` is followed by the next free `host-scene-rN` and `pin-set-rN` (a pin is never
  re-pinned to pass). Then the close: the last `pin-set` or `pin-set-rN`, run after the last scene-test edit,
  passed (no "RECORD" pin); `catalog` last (after any `planning_index.py build`); `seal --gate R03-G16-04`
  and `record --gate R03-G16-04 --result pass`; the README row then says "R03-G16-04 pass" with the date and totals
  (own hunk); push after `prepush_scan.py` passes. Expected: exit 0 each. Check: the checks the appended tasks name;
  `--name catalog -- python3 scripts/build_catalog.py --check`. Refs: spec §Exit gates; CLAUDE.md rules 14, 16. — Verified 2026-12-26: converge round 1 appended T-037 and T-038 (implemented: docs-r3, build-experience-r3, documented-decls-r3 exit 0); converge round 2 appended nothing; pin-set-r2 exit 0 after the last scene-test edit; catalog exit 0 last; sealed (42 passing); recorded pass; README row 'R03-G16-04 pass (2026-12-26)'

## Traceability

- **FR-R03G1604-001** (pure compiler, snapshot): T-009 … T-011, T-016, T-017.
- **FR-R03G1604-002 … 007** (layout and plan box, vault, gates, lights, targets, clashes): T-010, T-011; edge cases
  T-014.
- **FR-R03G1604-008** (tier budgets, step-down): T-008, T-012, T-013.
- **FR-R03G1604-009** (closed parts, formula counts): T-014, T-015.
- **FR-R03G1604-010** (cache, probe fields): T-016, T-017, T-021.
- **FR-R03G1604-011** (digest, replay, truth untouched, GPU ownership, stills reference): T-016, T-017, T-020,
  T-023 … T-025.
- **FR-R03G1604-012** (refusals, reasons that cannot fire): T-016, T-018.
- **Lift and adoption** (research D0; §Rejection as a duplicate): T-003 … T-007, T-032.
- **SC-R03G1604-001 … 008**: T-010; T-012; T-014; T-010; T-016/T-020/T-025; T-023/T-025/T-026; T-010/T-016 (the
  counterexamples are T-010's tests, the refusals and the play fingerprint T-016's); T-029/T-030/T-034.
- **Checklist CHK015** (plan box x ±3.464851): T-010 `layoutIsTheFixedNest`.

## Dependencies

- T-001 → T-002 → agents A … D start together (they draft against the contract and the frozen list).
- T-003, T-004, T-005 → T-006 → T-007 (lift commit) → T-008 (the probe needs `Mesh.sectorRing`).
- T-008 (rows confirmed) and T-009 … T-018 → T-019 → T-020 → T-021 → T-022 (scene commit).
- B's tasks (T-009, T-011, T-013, T-015, T-017) share two files and are written in one pass; C's (T-010, T-012,
  T-014, T-016) share one file likewise.
- T-022 → T-025 (the experience needs the scene target and the pinned digests) → T-026.
- Polish (T-027 … T-034) after T-026; T-030 needs T-022's committed `ci.yml` move (its `ci-mirror-c` argv is
  valid only from then on); T-034 runs while other work continues.
- T-035 → T-036.

## Parallel execution

- Agents A … D draft at the same time (disjoint files); B builds against A's signature from the frozen list, C and D
  against B's contract lines.
- The lead runs the adoption (T-005, T-006) while A drafts, and the probe (T-008) while B, C and D draft.
- `sim-27` and `sim-26` run in parallel; every `swift test` of `Packages/ExperiencesRound03` runs alone.

## Implementation strategy

The MVP is the lift plus US1 + US2 + US3 (a valid, bounded scene for every level). US4 pins determinism; US5 proves
the picture through the GL path.

## Facts checked at tasks time (2026-12-25, HEAD 15a86aab1)

- `git diff --stat 8e14dc566 HEAD` over the five `baseline` paths is empty; `ColorVaults/` holds `Core/` and
  `CoreTests/` only.
- `docs/api/visualcore-public-api.txt` has 6,511 lines (6,510 declarations plus its header).
- `.github/workflows/ci.yml` group c (line 312) names 14 games including `ColorVaults`; group d (line 323) names 4
  (`SpectrumGarden|SurfaceSonata|InterferenceOrchard|PolarWaveglass`).
- `Package.swift`: `ColorVaultsCore` product at line 76, its targets at 197 … 206.
- Gradient Locksmith's pins at `GradientLocksmithSceneTests.swift:53` … `:57`; `project.yml:362` … `366` link its
  three products; `scripts/test_scripts.py:1813` … `1814` list them as linked products.
- `ColorVaultsLevelTests.swift:33`, `:34`, `:38` hold the fingerprints of `r03-g16-fx-small`, `r03-g16-cx-clash`,
  `r03-g16-dozen`; `ColorVaultsPuzzle(level:)` (`:33`) with `apply(_:to:)` (`:49`) and `isBoard(_:)` (`:68`);
  `VaultCurriculumEntry.turns` (`ColorVaultsCurriculum.swift:409`).
- The RECORD helper model is `digestIsPinned` at `WavefrontWeaverCurriculumTests.swift:874` … `:886`;
  `scripts/compare_line_range.py` is tracked (R03-G20-02).
- `README.md` holds another gate's uncommitted hunk; stage own hunks only.

## Phase 11: Convergence

- [X] T-R03G1604-037 Make the replay evidence and its text agree: the tests replay the five still levels and the three
  fixtures at tier 3 (59 settings, each compiled twice), check the field over all 751 witness turns and the meshes over
  51, and check the cache against compile on 5 levels plus the rules maximum, while SC-R03G1604-005, spec §Exit gates
  and T-010/T-016 say "every stored witness"; record a dated amendment in spec, tasks and research that states the
  bounded subset and the arithmetic bound for the other 95 witnesses (711 turns: the same `ColorVaultsPuzzle.apply`, a
  compile that is a pure function of level, setting and row, the counts and records of all 800 scenes in the sweep, the
  probe's cache run over every witness to 1,732 gate builds), per SC-R03G1604-005 and CLAUDE.md rule 7 (short tests)
  (partial). Check: the next free `docs-rN`. — Verified 2026-12-25: dated converge amendment in spec (SC-R03G1604-005, §Exit gates), research (§Converge amendment with the arithmetic bound for the other 95 witnesses and the cost of running them) and tasks (C1); docs-r3 exit 0
- [X] T-R03G1604-038 Correct the header of `CV/Experience/ColorVaultsGeometryDrawing.swift` (lines 12-15): a turn
  rebuilds the turned subtree's gates, the lights and the clashes; the targets mesh depends on the level and detail row
  only (clarify 2; `ColorVaultsSceneCompiler.swift` uses the cached `fixed.targets`), per FR-R03G1604-010 (contradicts).
  Check: the next free `build-experience-rN` and `documented-decls-rN`. — Verified 2026-12-25: drawing header corrected (the targets mesh depends on the level and detail row only; comments only); build-experience-r3 exit 0; documented-decls-r3 303/0
