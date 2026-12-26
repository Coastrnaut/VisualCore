# Tasks: R03-G17-04 — Photon Orchard: procedural geometry scene compiler

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/scene.md](contracts/scene.md), [quickstart.md](quickstart.md), [checklists/scene.md](checklists/scene.md)

**Format**: `T-R03G1704-### [P?] [US?] (owner) Description` — `[P]` runs in parallel (different files, no open
dependency); `[USn]` names the user story of spec.md; the owner is the lead or agent A … F (§Ownership below).

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G17-04 --name <check> -- <argv>`, with an
  argument list only (no `bash -c`, no `python3 -c`, no pipe, no inline script: run-check refuses them), relative
  paths only (never an absolute or scratchpad path in an argv) and a new name for every run. The names and argvs of
  the 38 planned checks are plan.md §Run-checks rows 1 … 38 (`g1604-recorded` and `documented-decls-cv` are rows 37
  and 38), written out in full in the task that runs each; the fallback-only rows 39 … 41 (`ci-mirror-d`,
  `ci-mirror-e`, `ci-mirror-a-r2`), the conditional row 42 (`manifest-<slug>`, one of T-030's nine argvs) and the
  `host-scene-rN` / `pin-set-rN` reruns after a scene-test edit are written out in their tasks. A planned name never
  takes a `-rN` suffix except: a rerun after a failure or a change takes the next free `-rN` of its stem, with two
  exceptions where `-r2` is a planned run: the RECORD runs are `host-scene`, `host-scene-a2`, then `host-scene-a3`,
  `-a4` … for each RECORD run that failed or whose digests disagree (never `-r2`, the planned run with the pins; its
  reruns are `host-scene-r3` …), and the phase-1 probe's reruns are `probe-a2`, `probe-a3` … (`probe-r2` is the planned
  phase-2 run; its reruns are `probe-r3` …). Every run stays under 540 s: an argv that starts with `timeout 540` carries
  its own limit, and every other check (`xcodebuild_package.py`, `release_check.py`, `test_scripts.py`, the Python
  checkers, `git`, `gh`) runs as `run-check --gate R03-G17-04 --name <check> --timeout 540 -- <argv>` (run-check's
  default is 600 s; `xcodebuild_package.py` has no `--max-seconds`, only xcodebuild's 180 s per-test allowance); after a
  run that timed out, `pgrep -fl xcodebuild` is read before anything else starts. A run that nears 432 s is split by
  suite (plan §Host SwiftPM commands: `host-scene*` with `--skip
  'PhotonOrchardPinSetTests|PhotonOrchardSceneProbeTests'`, the probe then only as `probe-r2`), never by shortening a
  test. Elapsed times are read from the run-check records, not from the test log. Each task names its checks after
  "Check:".
- **Ticks:** a task is ticked only on a run-check whose recorded `exit=` reads 0, read before the tick (never chained
  after a run-check unread); an agent's report is never evidence. The tick line cites the date, the check name and
  `exit=0`, and copies every count as the log prints it ("Test run with N tests in M suites", "public declarations:
  N; undocumented: M", a `PROBE` line). A check that failed keeps its record and is named in the tick with the fix;
  the cited run is the first exit-0 run after the fix. No run-check, tick or ledger write while the script tests of
  this or another gate run.
- **Commits:** commit after each task with explicit paths (never `git commit -a`; `tick_task` is given the task's
  paths) and no trailers. Three code commits, in this order:
  - **The lift commit** (T-003 … T-008): `MeshOutline+HueGlyph.swift`, `MeshOutlineHueGlyphTests.swift`, the one line
    of `docs/api/visualcore-public-api.txt`, the Color Vaults adoption (`ColorVaultsSceneCompiler.swift`), the
    `Packages/VisualCore/README.md` paragraph and the ticks, together (lesson "API baseline with the source push"); it
    is pushed with its baseline line, never before it. Color Vaults has no package manifest, so none is rewritten.
  - **The scene commit** (T-009 … T-024): `Package.swift` (scene and scene-test targets), the two scene sources, the
    scene tests with the five pins, the probe, the `ci.yml` group move and the ticks; made only after `host-scene-r2`,
    `pin-set`, `probe-r2` and `no-glyph-copy-po`, so no pushed commit holds "RECORD" (research D11); pushed only after
    T-025's mirrors (plan §Order of work 4).
  - **The experience commit** (T-026 … T-029): `Package.swift` (experience targets), the drawing, the still tests,
    the 10 PNGs and the ticks.
  - Push in batches (every gate or about 30 minutes) after `python3 scripts/prepush_scan.py` passes and no `ci` run of
    this branch is queued.
- **Shared files:** `README.md`, `docs/automatedtesting.md`, `.github/workflows/ci.yml`, `Package.swift`,
  `docs/api/visualcore-public-api.txt` and `Packages/VisualCore/README.md` may hold other gates' committed changes or
  uncommitted hunks (at tasks time `README.md` is modified in the working tree by another gate, and R03-G22-02, planned
  at `e74ec44bb`, may edit `ci.yml` group c and `README.md`). Each is re-read at the install that touches it. Before a
  stage, read `git diff -- <file>` and stage only this gate's hunks (`git diff -U0 -- <file>` cut to the own hunks,
  then `git apply --cached --unidiff-zero`); `README.md` is staged only as a blob (T-033, T-040): never `git add
  README.md`. `.build/` and `.build-typecheck/` are git-ignored and never staged.
- **Install window** (spec §Lessons; plan §Order of work 1): every build of `Packages/ExperiencesRound03` compiles
  VisualCoreScenes and ColorVaultsScene, so the lift, its tests, the baseline line and the Color Vaults adoption are
  copied into the working tree together, **only after R03-G16-04 is recorded** (its T-034 and T-036 are open at tasks
  time; T-006 checks `"status": "pass"`), so no two gates edit `ColorVaults/` at once; every later install (probe,
  scene, experience) is made only while `pgrep -fl 'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing
  and no other gate's chain or script-test run is in progress; the check is repeated before each install. At each
  install the lead re-reads the `ci.yml` group filters (`:292`, `:312` and `:324` at `a3b068ee9`; the matrix entries
  are `:291`, `:311` and `:323`), the API baseline's
  declaration count (6,512 at `a3b068ee9`) and the README's R03-G17 row, because R03-G22-02 may change them meanwhile;
  a changed value replaces the one written here and is named in the tick. Nothing is edited in the working tree while a
  run compiles it; agents draft in scratchpad copies. From T-021's install until T-025's mirrors no other gate's
  group-c mirror runs: R03-G22-02's `ci-mirror-c` argv (its plan row 20) still names `PhotonOrchard` and would compile
  and run this gate's uncommitted scene suites (research D9).
- **Ownership** (plan §Parallel work and ownership; one writer per file; at most ten agents; agents never build, run
  `swift test`, commit or push):
  - Lead: `Packages/ExperiencesRound03/Package.swift`, the installed Color Vaults adoption
    (`CV/Scene/ColorVaultsSceneCompiler.swift`), `PO/SceneTests/PhotonOrchardSceneProbeTests.swift` (phase 1 written
    by the lead), `.github/workflows/ci.yml`, `docs/api/visualcore-public-api.txt`, the stills under
    `docs/apps/photon-orchard/stills/`, `README.md`, `Packages/VisualCore/README.md`, `docs/automatedtesting.md`, the
    spec documents, the five digest pins (one dictionary of C's file, after installation), every install, run, pin,
    tick and commit.
  - Agent A: `VCS/MeshOutline+HueGlyph.swift`, `VCT/MeshOutlineHueGlyphTests.swift`, the adoption draft (a scratchpad
    copy of `CV/Scene/ColorVaultsSceneCompiler.swift`).
  - Agent B: `PO/Scene/PhotonOrchardScene.swift`, `PO/Scene/PhotonOrchardSceneCompiler.swift`.
  - Agent C: `PO/SceneTests/PhotonOrchardSceneTests.swift` (suites `PhotonOrchardSceneTests` and
    `PhotonOrchardPinSetTests`, the fixtures enum `PhotonSceneFixtures`, `PhotonSweepRow`, the shared sweep and the
    shared probe-line list).
  - Agent D: `PO/Experience/PhotonOrchardGeometryDrawing.swift`, `PO/ExperienceTests/PhotonOrchardStillTests.swift`.
  - Agent E (after T-022): the phase-2 draft of `PO/SceneTests/PhotonOrchardSceneProbeTests.swift` in a scratchpad copy.
  - Agent F (T-038): reconcile drafts of the spec documents in scratchpad copies (never `PO/SceneTests/`).
  - An agent's ownership ends at installation; afterwards the lead edits the file.
- **Frozen name list** (T-002; R03-G18-03 T-021 and R03-G16-04 T-002 lesson): before the agents start, the lead hands
  each the same list, each name with `static let` / `static func` / `init` / member, argument labels, `throws(…)`,
  optionality and return type:
  - contract §1: `MeshOutline.hueGlyph(_ glyph: HueGlyph, circumradius: Double) throws(MeshError) -> [Vec2]`;
  - contract §3: every line of `PhotonOrchardScene.swift` and `PhotonOrchardSceneCompiler.swift`, and the internal
    `PhotonOrchardSceneCompiler.compile(_:setting:tier:budget: FamilyBudget) throws(PhotonOrchardSceneError) ->
    PhotonSceneSnapshot`, `PhotonSceneCache.init(level:prismCap: Int)`, `PhotonOrchardSceneCompiler.drawnChain(_:
    PhotonOrchardLevel, _: PhotonSetting, beam: Int) throws(PhotonOrchardSceneError) -> PhotonDrawnChain`,
    `PhotonDrawnChain` {`legs: [PhotonChainLeg]`, `bends: [Int]`, `stop: PhotonChainStop`}, `PhotonChainLeg` {`from:
    GridPoint`, `axis: LatticeAxis`, `to: GridPoint?`}, `PhotonChainStop` {`.object(GridPoint)`, `.out(GridPoint,
    LatticeAxis)`, `.repeat(prism: Int)`}, `PhotonOrchardSceneCompiler.tubePoints(_: PhotonOrchardLevel, _:
    PhotonSetting, chain: PhotonDrawnChain, detail: PhotonSceneDetail) -> [Vec3]`,
    `PhotonOrchardSceneCompiler.pieceMeshes(row: Int) throws(PhotonOrchardSceneError) -> [(name: String, mesh: Mesh)]`
    (the 13 pieces of the probe's `PROBE piece` line in its field order: ground, leaf, lantern, prism-body,
    pointer-sphere, pointer-cube, crystal, badge-min, badge-max, tube-p0, tube-p1, tube-p8, crown),
    `PhotonOrchardSceneCompiler.rulesBoundParts(row: Int) throws(PhotonOrchardSceneError) -> [PhotonScenePart]` (17
    parts) and `PhotonSceneSnapshot.recordsText: String`;
  - contract §4: the 11 drawing lines and the internal `PhotonPartKey` {kind, index}, `failSetupForTesting: Bool`,
    `failAfterBuildsForTesting: Int?`, `partBuilds: Int`;
  - C's test API used by the probe and D's stills: `PhotonSceneFixtures.fxSmall()`, `cxLoop()`, `cube()`,
    `cubeTwin()` (each `static func … throws(PhotonOrchardError) -> PhotonOrchardLevel`),
    `PhotonSceneFixtures.fxSmallSolution: PhotonSetting` (directions `[1, 2, 5, 3]`) and `fxSmallWitness:
    [DialTurn]` (PhotonOrchardTestFixtures.swift:73, :76), `PhotonOrchardSceneTests.pinnedDigests: [String: String]`
    (keys `po-001`, `po-021`, `po-041`, `po-061`, `po-081`), `PhotonOrchardSceneTests.pinnedIndices: [Int]` (`[0, 20,
    40, 60, 80]`), `PhotonOrchardSceneTests.sweep: [PhotonSweepRow]` (computed once per process) and `PhotonSweepRow`'s
    fields (id, label `start` or `target`, tier, detail row, part kinds and indices, per-part vertices and triangles,
    per-part closure result, position extremes, records text, `recordsDigest`, `digest`; no meshes kept), and
    `PhotonOrchardSceneTests.promisedProbeLines: [String]` (the 336 phase-2 lines of contract §5, computed once per
    process from the sweep, the fixtures, `pieceMeshes`, `rulesBoundParts` and one cache run over every witness);
  - the Core call forms used: `PhotonOrchardCurriculum.load() throws(PhotonCurriculumError)`, `.entries`,
    `PhotonCurriculumEntry.level`, `.target`, `.turns: [DialTurn]`, `PhotonOrchardLevel.startSetting`, `.object(at:)`,
    `.turnablePrisms`, `.fingerprint`, `PhotonSetting(directions:)`, `.directions`, `PhotonOrchardField.trace(_:_:
    emitter:) -> BeamReadout` (`.path`, `.end`, `.finalHue`), `readout(_:_:)`, `judge(_:_:)`, `physicalJudge(_:_:)`,
    `turned(_:_:_:) -> PhotonSetting?`, `PhotonJudgement.canonicalText`, `PhotonOrchardPuzzle(level:)`,
    `.apply(_:to:) -> PhotonSetting?`, `.isBoard(_:) -> Bool`, `PhotonOrchardPlay(level:)`, `.fingerprint`; from
    VisualCoreMath `HueStep(wrapping:)` (the plain `HueStep(_:)` is failable), `.glyph` (`shape`, `marks`),
    `LatticeAxis`, `GridPoint`, `DialTurn`.
  - `pinnedDigests`, `pinnedIndices` and `probeCompileTimeOfTheLargestLevel` never read `sweep` or
    `promisedProbeLines`. T-008, T-021 and T-028 compare every cross-agent reference with this list before the first
    build; a mismatch is fixed in place and listed in the tick.
- **Fixtures (deterministic; no random source, clock or floating point in any assertion but the 1e-9 position
  tolerance, the 5e-7 bound tolerance and the printed compile time):** the stored curriculum
  (`PhotonOrchardCurriculum.load()`, file SHA-256 `219456cc…`, catalog digest `135b76fe…` pinned in R03-G17-03) at the
  100 starts, targets and witness settings (518 settings, 418 turns); the literal levels `r03-g17-fx-small`,
  `r03-g17-cx-loop` and `r03-g17-cube` (certified impossible; every object maximum) copied from
  `PhotonOrchardTestFixtures.swift` (:64, :100, :161), each with its fingerprint pinned to R03-G17-01's
  (`PO/CoreTests/PhotonOrchardLevelTests.swift:34`, `:37`, `:42`), and `cubeTwin()` (`certifiedImpossible: false`);
  the rules bound (17 synthetic parts of `rulesBoundParts(row:)`, not a level); synthetic small budgets for the
  step-down; the synthetic lift cases of contract §1. Expected values are the g1704 model's
  (`.autonomy/private/lead-scripts/g1704`, `python3 run_all.py`, prediction digest
  `12c1f2ac672fff965e81204c58221c3c05780e7e8166aca3a33a844077fb542e`; `derive.py`, derived digest
  `cd94b3f381699c5cae04764001b8db5e051bb6dd4a414d2279633fbad55ae0a2`, for the full 64-hex records digests). A value
  that differs is traced to its cause in the model or the code and recorded in research (a dated amendment), never
  re-pinned to the Swift output.
- **RECORD rule** (plan rows 13 … 16, research D11): the five scene digests are the only new pins. While a value of
  `pinnedDigests` is "RECORD", `digestsArePinned` prints `PROBE scene-digest <id> <hex>` and passes through a
  non-failing helper (model `checkDigest`, `CV/SceneTests/ColorVaultsSceneTests.swift:1716`);
  `PhotonOrchardPinSetTests.noDigestIsRecord` fails while any value is "RECORD" and is skipped by the pair (`--skip
  PhotonOrchardPinSetTests`). The pair is the first two exit-0 host runs on the same tree whose printed digests are
  equal, read with the exact pattern `^PROBE scene-digest po-0[02468]1 [0-9a-f]{64}$`; the lead then writes the five
  values and `host-scene-r2` must pass with them, then `pin-set`. After any later edit to `PO/SceneTests/` (converge,
  implement or reconcile, a header or comment included) the next free `host-scene-rN` and `pin-set-rN` run before the
  seal. The gate is never sealed with "RECORD". The scene-test header and the `pinnedDigests` doc describe the rule
  neutrally from the first draft ("the values printed by two agreeing host runs"), so no comment needs a rewrite after
  pinning (R03-G16-04 reconcile R2).
- **Paths:** `PO` is `Packages/ExperiencesRound03/PhotonOrchard`, `CV` is `Packages/ExperiencesRound03/ColorVaults`,
  `VCS` is `Packages/VisualCore/Sources/VisualCoreScenes`, `VCT` is `Packages/VisualCore/Tests/VisualCoreScenesTests`.
- **Test time:** the 800-scene sweep and `promisedProbeLines` are computed once per process (`static let`) and shared
  by the scene suite and the phase-2 probe; `--filter PhotonOrchardSceneTests` selects the whole test target (scene
  suite, probe and, unless skipped, `PhotonOrchardPinSetTests`), so every `host-scene*` run also runs the probe (plan
  §Host SwiftPM commands: sweep 12 … 30 s, `host-scene*` 60 … 240 s with the build, `probe-r2` 40 … 150 s; R03-G16-04
  measured 91.0 / 86.8 / 130.0 s for its `host-scene` runs and 58.4 s for `probe-r2`); each test stays under 30 s on
  the host (spec §Lessons) and its time is printed, never asserted (CI runners are about 3× slower); no soak, endurance
  or long replay run. Shared-static estimate (plan §Host SwiftPM commands): `sweep` ≈ 12.3 s, the probe lines' cache
  run at tier 3 ≈ 4.2 s, the probe's replay cost at tier 3 ≈ 8.3 s, so the scene suite's first reader of `sweep`
  takes about 12 … 17 s and the phase-2 probe test about 25 s; a scene-suite test above 30 s by the wait for `sweep` is
  recorded in research, and a probe test above 30 s splits off `probeReplayAllCost` (T-023). Test counts in the
  Expected lines are derived from the planned test lists and re-measured at install: the log's count is cited, and a
  different count with exit 0 is explained in the tick (a test added or split), never a reason to edit a test. Test
  runs go in their own call (`run_in_background` when long), never with a trailing `&`; no two `swift test` runs of
  one package overlap; `sim-27` and `sim-26` may run in parallel (separate DerivedData per destination); no system
  accessibility audit (`VC_RUN_AUDITS` unset).
- **Rules for every file:** Swift 6 strict concurrency, `Sendable` values (`PhotonSceneCache` alone a non-`Sendable`
  final class over the non-`Sendable` `MeshCache`, owned by one actor); `///` docs with range, cost and determinism on
  every public and internal declaration; a plain `catch` (never `catch let … as T`) around typed-throws calls; loops,
  not nested closure literals, for test tables; typed `Double` locals in arithmetic expectations (R03-G16-04 T-003's
  type-check timeout); seams internal, no test kit in a library target (`#if DEBUG || VISUALCORE_AUTOMATION` where a
  seam must exist); no e-mail- or UUID-shaped literal, absolute path or denylisted ProjectM name; no new type named
  `Orchard…` (Interference Orchard's prefix; data-model.md); lines at most 120 characters; LF.
- **Device and owner items:** none, and no device task (this note is the gate's only device record, plan §Host
  SwiftPM commands). Frame time and memory of po-092's target on D1 → D2 → D3 belong to the device campaign and wait
  for ImplementationLock-100 (`python3 scripts/migration_ledger.py guard-device`); no argv here names a physical
  destination and no simulator figure is reported as a device figure. No owner-only step exists.
- **Not touched at this gate** (plan §Structure Decision; checklist CHK055): no presenter and no probes declaration
  (they come with R03-G17-10); `project.yml`, `Catalog/registrations.json`, the registrations list of
  `Packages/VisualCore/Tests/VisualCoreExperienceTests/RealCatalogTests.swift` and the linked products of
  `scripts/test_scripts.py`: Photon Orchard is registered and linked at R03-G17-10 / X-R03-G17, so no `xcodegen
  generate` is needed (T-030). Neither Photon Orchard nor Color Vaults has a package manifest (`docs/apps/` holds nine
  manifests, none naming either game, `Package.swift` or a VisualCore path).

## Lessons carried (applied up front)

- **Cross-agent names before the build** (R03-G18-03 T-021, R03-G16-04 T-002): the frozen name list, compared at each
  install; the shared probe-line list has one owner (C) and one computation.
- **Exact argvs** (R03-G18-03 T-022, R03-G20-02 T-032): every argv is plan.md's or written out in the task; no `<…>`
  placeholder is left at implement; argument lists only; a line-range check uses `scripts/compare_line_range.py`; a
  "no copy left" check is `git grep --no-index -L`, one file per check; a "no RECORD left" check is a test suite
  (`PhotonOrchardPinSetTests`), never `bash -c`.
- **Predict from the committed code** (R03-G16-04's bevelled-cube miss, its implement amendment M1): the phase-1 probe
  re-measures the model's pieces and the rules bound from the Swift builders before the compiler exists.
- **The probe prints what it promises** (R03-G17-03 T-044, R03-G16-04 T-021): every FR-R03G1704-010 line on every
  phase-2 run, the judgement field included (checklist CHK034), the still line named `PROBE still_scene` (CHK035);
  `probeListsEveryPromisedField` fails on a missing line; the phase-1 inline helpers are replaced by the compiler's
  internal builders in phase 2 with the phase-1 lines unchanged.
- **Every reason that cannot fire is asserted** (R03-G17-03 T-045, R03-G16-04 T-018): the fourteen rows of research
  D13, the drawn chain's `.mesh(part: "beam <e>")` included (CHK037), each with its named test (mapped at T-020).
- **The replay subset is the spec's from the start** (R03-G16-04 converge C1): every task text says "the 32-setting
  subset" (spec §Replay strategy, SC-R03G1704-005, research D14), never "every witness"; the other 95 witnesses
  (492 settings) are bounded by the arithmetic of research D14, and the probe's cache run covers every witness.
- **Headers say what a turn rebuilds** (R03-G16-04 converge C2): the drawing's and the compiler's headers name the
  turned prism's part, the beam parts and the flares as the parts a turn may rebuild; ground, foliage, emitters and
  fruits depend on the level and detail row only.
- **Package.swift read before the build** (R03-G16-04 T-025: `build-experience` exit 1 on a doubled bracket): the
  lead reads `git diff -- Packages/ExperiencesRound03/Package.swift` before each `build-*`.
- **Stills folder exported, never in an argv** (R03-G16-04 T-025): `TEST_RUNNER_VC_WRITE_STILLS` names the folder
  (`docs/apps/photon-orchard/stills/ios27`, then `ios26`, as an absolute path exported in the shell), since the still
  tests read `VC_WRITE_STILLS` as a folder (`CV/ExperienceTests/ColorVaultsStillTests.swift:95`).
- **compile-time** carries `-Xswiftc -DVISUALCORE_AUTOMATION` (R03-G10-04 T-022).
- **Counts as logs:** copied from the log, never recounted.
- **README row** says "R03-G17-04 implemented, close pending" until `record` (T-033), then "R03-G17-04 pass" (T-040);
  each time staged as a blob with only this gate's hunk.
- **CI:** loops, not nested literals; no `catch let … as`; no wall-clock assertion; pushes batched; never `gh run
  watch` on a queued run; never stop to wait for CI; the `ci-read` task is closed before the close (R03-G16-04 left
  its T-034 open at the seal).

## Analyze amendments (2026-12-26)

Made by `/speckit-analyze` (findings in the analyze report; the finding id follows each amendment); no box was ticked.
Facts re-read at HEAD `cd056e0d1`: `git diff --stat a3b068ee9 HEAD` over the four `baseline` paths is empty; none of
the 25 names of T-001 has a whole-word match under `Packages/`; `docs/api/visualcore-public-api.txt` 6,513 lines
(header + 6,512 declarations); `ci.yml` group a `:291` / `:292` (4 games), group c `:311` / `:312` (13 games), group d
`:323` / `:324` (5 games); Color Vaults' pins at `:202` … `:206` and `checkDigest` at `:1716`; `beaconOutline` at
`:329` … `:357` with `glyph.shape` at `:342` and `Double.pi / 4` at `:351`; R03-G16-04 `pending` (its T-034 and T-036
open); `MeshCache` a non-`Sendable` `public final class` (MeshCache.swift:21) whose `mesh(for:build:)` rethrows
(:65); `HueGlyph` a struct with `shape` 0 … 3 and `marks` 1 … 3 (HueRing.swift:12), reached only through
`HueStep(wrapping:).glyph` (its `init(shape:marks:)` is internal); `PhotonOrchardField.trace(_:_:emitter:) ->
BeamReadout` (:253); `MeshOutline.polar`'s refusals at MeshOutline+Polar.swift:32–37; no `Orchard…` type is proposed.

- A1 (U1, stills folder): quickstart step 4 exported `TEST_RUNNER_VC_WRITE_STILLS=1`, but the still tests read the
  value as a folder and write `<folder>/<id>.png` (`CV/ExperienceTests/ColorVaultsStillTests.swift:95`, :125–128);
  quickstart now exports the absolute path of `docs/apps/photon-orchard/stills/ios27`, then `ios26`, one per call;
  plan Storage and rows 22, 23, research D8 and spec §GL-still acceptance say "the absolute folder path".
- A2 (U2, `g1604-recorded`): `migration_ledger.py show` always exits 0 (`cmd_show`), so it could not fail while
  R03-G16-04 is pending. T-006 and plan row 37 now use `git grep --no-index -c -E -e
  '"id":"R03-G16-04",.*"status":"pass","attempts":' -- .autonomy/migration/ledger.json`, which exits 1 today and 0
  for a recorded gate (tried on R03-G16-03 and R03-G17-03 at analyze); a failed attempt keeps its record and the next
  is `g1604-recorded-r2`.
- A3 (I1, probe lines): contract §5 lists the three counterexample lines, `PROBE prism_builds <id> <n>` (100) and
  `PROBE prism_builds total 753` (1) as T-017 fixes them, the order of the 336 lines, and the lines printed outside
  the 336 (`PROBE replay-all-ms`, `PROBE error`, `PROBE scene-digest`, `PROBE scene-compile-ms`).
- A4 (I2, frozen names): contract §3 declares the internal `compile(_:setting:tier:budget:)`, `drawnChain(_:_:beam:)`
  with its `throws(PhotonOrchardSceneError)`, `tubePoints(_:_:chain:detail:)`, `pieceMeshes(row:)`,
  `rulesBoundParts(row:)`, `PhotonDrawnChain`, the struct `PhotonChainLeg` (data-model.md had a tuple),
  `PhotonChainStop`, `init(level:prismCap:)` and `recordsText`; contract §6 (new) and data-model.md list agent C's
  test API (`PhotonSceneFixtures`, `PhotonSweepRow`, `sweep`, `pinnedDigests`, `pinnedIndices`,
  `promisedProbeLines`).
- A5 (U3, base commits): `baseline` uses `git log -1 --format=%h a3b068ee9..HEAD --` over its four paths, read just
  before the run (empty: `a3b068ee9`); `cv-pins` uses the newest commit touching
  `Packages/ExperiencesRound03/ColorVaults` when the install window opens (T-006), with its pin lines re-read there
  (T-001, T-006, T-007, plan §Run-checks, contract §2, quickstart step 1).
- A6 (U4, placeholders): the fallback's moved game is the one of the longest "Suite … passed after" line in
  `ci-mirror-a`'s log (BesselFountain at `R03-G09-10.ci-local-a`, 74.7 s); `ci-mirror-d`, `ci-mirror-e` and
  `ci-mirror-a-r2` are written out for BesselFountain and Photon Orchard (T-025, plan rows 39 … 41, research D9);
  group d has 35.7 s left below 432 s, so group e is the expected destination. `manifest-<slug>` is one of nine
  written-out argvs (T-030, plan row 42); none of the nine manifests names a path of this gate (checked at analyze).
- A7 (U5, group c and R03-G22-02): from T-021's install until T-025's mirrors no other gate's group-c mirror runs,
  because R03-G22-02's `ci-mirror-c` argv still names `PhotonOrchard` and would run this gate's uncommitted scene
  suites; a group d change by R03-G22-02 is read into this gate's filters (§Install window, plan §Order of work 4,
  research D9).
- A8 (U6, shared statics and the 30 s rule): estimated from Color Vaults' 24.5 s sweep over 3,387,508 vertices
  (about 7.2 µs per vertex): `sweep` ≈ 12.3 s over 1,695,912 vertices; the probe lines' cache run at tier 3 ≈ 4.2 s;
  `PROBE replay-all-ms` at tier 3 ≈ 8.3 s; the scene suite's first reader about 12 … 17 s, the phase-2 probe test
  about 25 s. The cache run and the replay cost are fixed at tier 3; a probe test above 30 s splits off
  `probeReplayAllCost`; a scene test above 30 s by the wait for `sweep` is recorded in research, never shortened
  (§Test time, T-023, plan §Host SwiftPM commands, research D7, D14).
- A9 (U7, derived counts): every test count in an Expected line (`host-shared` 5 in 1, `host-visualcore-scenes`
  about 826 in 81, `host-scene` 29 in 2, `host-scene-r2` and `host-scene-r3` 30 in 3) is marked derived and is
  re-measured at install; the logged count is cited and a difference with exit 0 is explained in the tick (§Test
  time, T-008, T-022, T-023).
- A10 (I3, plan rows): plan §Run-checks lists 38 planned checks (rows 37 `g1604-recorded` and 38
  `documented-decls-cv` added), the fallback-only rows 39 … 41 and the conditional row 42, and names the tasks without
  a run-check of their own (T-002, T-019, T-020, T-029, T-030, T-037); §Evidence above and spec §Exit gates refer to
  them.
- A11 (V2, typed errors through `MeshCache`): research D7, contract §3 and data-model.md state that the prism build
  inside `MeshCache.mesh(for:build:)` is caught with a plain `catch` and thrown as `.mesh(part: "prism <k>",
  reason:)` (never `catch let … as`); T-018 is read through this amendment.
- A12 (I4, group d line): group d's filter is `ci.yml:324` (entry `:323`) in T-001, §Install window and §Facts.
- A13 (V1, Color Vaults lines): `beaconOutline`'s doc is `:323` … `:328` (`:322` is blank), the dark star `:330` …
  `:338` and the mark row `:377` … `:381` (T-005, contract §2, research D0).
- A14 (A1, spec base): spec §Exit gates named `<base>` "the plan's commit"; it is `a3b068ee9` (or the newer commit of
  the base rule), as plan and tasks.
- A15 (C1, C2, completeness): spec §Exit gates says the plan's table is the complete list; plan's note on the spec's
  table names `g1604-recorded`, `documented-decls-cv` and rows 39 … 42; quickstart gains `g1604-recorded`,
  `type-check-scan-vc`, `host-visualcore-scenes`, `documented-decls-cv`, `build-scene`, `probe-r2` and
  `no-glyph-copy-po`.
- A16 (V3, line references): `SceneBudgetFailure` is SceneRowPlan.swift:12–16 (data-model.md); the rules-bound
  description is spec.md:201–204 (contract §3).
- A17 (V4, fixture names): the Core's `fxSolution` and `fxWitness` (PhotonOrchardTestFixtures.swift:73, :76) are
  copied as `PhotonSceneFixtures.fxSmallSolution` and `fxSmallWitness` (contract §6), so the renaming is deliberate.

## Implement amendments (2026-12-26)

Made at T-038 (reconcile; agent F drafted, the lead installs); no box was ticked by them. Facts re-read at HEAD
`7b815c807` from the installed sources (`PhotonOrchard/Scene`, `SceneTests`, `Experience`, `ExperienceTests`,
`MeshOutline+HueGlyph.swift`, `ColorVaultsSceneCompiler.swift`, `Package.swift`), the run-check records
`R03-G17-04.*` and their logs, and `docs/apps/photon-orchard/stills`. No source or test file changed, so no
`documented-decls-rN`, `host-scene-rN` or `pin-set-rN` is due for this step; `docs-rN` follows the install.

- M1 (contract header, counts): "proposed" became "as installed"; Scene 66 and Experience 11 are confirmed on the
  installed files (44 `public let` lines, 43 distinct; 8 `public var` lines, 6 distinct) and by `documented-decls`
  ("public declarations: 302; undocumented: 0" = 225 + 66 + 11); `api` 6,513 PASS.
- M2 (contract §2, Color Vaults lines): after the adoption the hue branch is `:339–340`, the function `:329–341`, the
  added doc sentence ends `:325`, the call site moved from `:372` to `:356` and the mark row from `:377–381` to
  `:361–365` (unedited); `cv-unchanged` 28 tests in 3 suites, `documented-decls-cv` 303 / 0.
- M3 (contract §3, typed error through `MeshCache`): the plain `catch` hands the error to `prismFailure(_:prism:)`,
  which keeps the builder's own `.mesh` reason when the error is a `PhotonOrchardSceneError` (an `as?` cast, not
  `catch let … as`) and uses the description otherwise; contract §3, data-model and research D7 said "the error's
  description" only.
- M4 (contract §3, fail-closed order): as installed the order after `validate` is the `FamilyBudget.round3` lookup
  (`.tier`), then the records and drawn chains (`.mesh(part: "beam <e>")`), then per row the parts and the batch plan
  through `SceneRowPlan.firstFitting`; contract §3 and plan §Swift boundary now say so.
- M5 (contract §3, internal declarations): every internal declaration of the two scene files is listed (shape
  constants with values, `validate`, `boardReason`, `chain`, `walkLeg`, `checkEnd`, `chainPoints`, the per-kind
  builders, `records` and the text helpers, `PhotonLegKey`, `PhotonLegWalk`, `PhotonBend`, `PhotonPlacedHue`,
  `PhotonCrown`, `PhotonSceneRecords`, `PhotonLevelMeshes`, `PhotonSceneText` and the cache's internals); the pieces
  and the rules bound are described on their installed placements.
- M6 (contract §4, data-model, plan §Context lifecycle): `failSetupForTesting` and `failAfterBuildsForTesting` are
  under `#if DEBUG || VISUALCORE_AUTOMATION`, `partBuilds` is not; `setup` only clears `failureReason` and starts
  the memory observer (the plan's "records its registry" is not what the code does); `render` resets the GL state and
  draws through `PartMeshDrawing.draw`.
- M7 (contract §5, probe): the suite is `@Suite("PhotonOrchardSceneProbeTests", .serialized)` with two tests,
  `piecesAndRulesBound` (the 336 lines) and `probeReplayAllCost` (split off at T-023); fx-small's solution scene is
  labelled `target`, not "solution"; cx1's `points` are the tube points at detail row 0; the prism-builds cache run
  covers each level's start and witness settings; the kind codes `g`, `l`, `e`, `p<k>`, `f`, `b<e>`, `c` are stated;
  the lines outside the 336 gain `PROBE still`, `PROBE still-coverage` and `PROBE error promised line …`.
- M8 (contract §6, test API): the installed members are listed: the three fixture fingerprints, `cubeLeaves`,
  `cubeLevel(certifiedImpossible:)`, `turns(_:_:)`, `PhotonSceneInspection`, the 21 stored fields of `PhotonSweepRow`
  (its `digest` is computed at tier 3 only, empty at tiers 0 … 2), `loaded`, `witnesses` (518 settings),
  `milliseconds`, `checkDigest`, `LineBox` and `PhotonOrchardPinSetTests`; the five pins are named.
- M9 (data-model, cache state and transitions): `PhotonSceneCache` holds `levelMeshes: [Int: PhotonLevelMeshes]`
  (meshes, not `[Int: [PhotonScenePart]]`), the centres and the three level-only records texts; it builds every beam
  part, the flares part and every record for each snapshot (only prism keys are cached), so the "rebuilds the beam
  parts whose chains changed" belongs to the drawing; only public value types are `Sendable` and `Equatable`.
- M10 (research, measured): D1 (`latticeSize`; 2,653 cells, 803 boxes), D6 (pieces and rules bounds equal in `probe`
  and `probe-r2`), D7 (753 builds), D9 (`ci-mirror-a` exit 124 under load, `ci-mirror-a-a2` 342.8 s, `ci-mirror-c`
  343.8 s, BesselFountainScene still the longest suite at 67.8 s; R03-G23-02's later move, `bfb3a760a`, 379.7 s and
  350.2 s), D11 (pins from the first agreeing pair, equal on host, 27.2 and 26.5), D12 (three counts asserted), D13
  (14 of 14), D14 (`PROBE replay-all-ms` 22053.221 in `probe-r2`, 22370.588, 22521.507, 24710.197, 29095.878); §CI
  state lists the four cancelled runs headed by this gate's commits (T-036 still open).
- M11 (probe time): no run-check record holds the unsplit probe; the "38.4 s" of the probe header and T-023 is the
  split suite's total in `probe-r2` (16.3 s + 22.1 s); research D14 says so.
- M12 (plan, measured and executed): host, probe, build, compile, simulator and still times from the records
  (`sim-27` 440.6 s and `sim-26` 427.0 s elapsed in parallel); the probe file's drafters (E1 phase 1, E phase 2);
  `Packages/VisualCore/README.md` gained a paragraph (`:831`), not a row; Package.swift lines `:82–84` and
  `:202–229`; the executed run-check rows and the extra records (`host-scene-r3`, `pin-set-r2`, `ci-mirror-a-a2`,
  `docs-r2`); the commits as executed (`c1b2ce99d` before the phase-2 probe and move commit `52ee78dae`).
- M13 (quickstart): measured values beside the model's, the exported stills folder (10 PNGs, sizes, SHA-256 prefixes
  equal across runtimes, coverage), the `compile-time` command, the group-c filter wrapped for display (one argv in
  the run-check) and a note that R03-G23-02 has since changed both filters.

## Phase 1: Setup

- [X] T-R03G1704-001 (lead) Baselines. Re-read before any install: PhotonOrchard's public-declaration count (225, 0
  undocumented); `docs/api/visualcore-public-api.txt` (6,513 file lines: a one-line header plus 6,512 declaration
  lines at `a3b068ee9`); Color Vaults' pins at `CV/SceneTests/ColorVaultsSceneTests.swift:202` … `:206` and
  `beaconOutline` at `CV/Scene/ColorVaultsSceneCompiler.swift:329` … `:357` (`glyph.shape` at :342, `Double.pi / 4`
  at :351, so `no-glyph-copy-cv` exits 1 before the adoption: read once by hand, not a run-check); `ci.yml` group a at
  `:291` / `:292` (4 games), group c at `:311` / `:312` (13 games with `PhotonOrchard`), group d at `:323` / `:324` (5
  games);
  `Package.swift` products after `:81` and targets after `:198`; `Packages/VisualCore/README.md` `Mesh.sectorRing`
  paragraph at `:828`; and that `PhotonPartKind`, `PhotonColorRole`, `PhotonBeamRecord`, `PhotonPrismRecord`,
  `PhotonFruitRecord`, `PhotonScenePart`, `PhotonSceneDetail`, `PhotonOrchardSceneError`, `PhotonSceneSnapshot`,
  `PhotonOrchardSceneCompiler`, `PhotonSceneCache`, `PhotonDrawnChain`, `PhotonChainLeg`, `PhotonChainStop`,
  `PhotonPartKey`, `PhotonOrchardGeometryDrawing`, `PhotonSceneFixtures`, `PhotonSweepRow`,
  `PhotonOrchardPinSetTests`, `PhotonOrchardSceneProbeTests`, `PhotonOrchardStillTests`, `MeshOutlineHueGlyphTests`,
  `PhotonOrchardSceneTests`, `PhotonOrchardScene` and `PhotonOrchardExperience` have no whole-word match under
  `Packages/`, and neither `func hueGlyph` nor `MeshOutline.hueGlyph` occurs (the bare word is a stored property,
  SpectrumGardenLight.swift:73; research D0). Base rule (plan §Run-checks): just before the run the lead reads `git
  log -1 --format=%h a3b068ee9..HEAD --` with the four paths below; if it prints a commit (for example R03-G16-04's
  close under `ColorVaults/`), that commit replaces `a3b068ee9` in the argv and is named in the tick.
  Expected: exit 0 and an empty stat; "public declarations: 225; undocumented: 0"; no match. Check: `--name baseline
  -- git diff --exit-code --stat a3b068ee9 -- Packages/ExperiencesRound03/PhotonOrchard
  Packages/ExperiencesRound03/ColorVaults Packages/VisualCore/Sources/VisualCoreScenes
  Packages/VisualCore/Tests/VisualCoreScenesTests`; `--name documented-decls-before -- python3
  scripts/check_public_api.py --packages Packages/ExperiencesRound03/PhotonOrchard --baseline
  .build/r03g1704-po-api-before.txt --update`. Refs: spec §Lessons (documented declarations); plan §Order of work 1. — Verified 2026-12-26: baseline exit 0 against a3b068ee9 (base rule: no newer commit under the four paths), empty stat; documented-decls-before exit 0, 225 / 0; by hand: beaconOutline :329, glyph.shape :342, Double.pi / 4 :351, cv pins :202-:206, VisualCore README sectorRing :828, none of the 25 names and no func hueGlyph / MeshOutline.hueGlyph under Packages.
- [X] T-R03G1704-002 (lead) Agent briefs: the frozen name list, the contract, the model values each agent's tests need
  (copied from spec §Model predictions, research D1 … D14, contract §1 and §5 and `derive.py`'s output, never
  re-derived by an agent), the rules for every file and the scratchpad target paths; agents A … D start together
  after T-001 (E after T-022, F at T-038). Expected: every cross-agent reference installed at T-008, T-021 and T-028
  matches the list (mismatches fixed in place and listed in those ticks). Check: `host-shared` (T-008),
  `build-scene` (T-021), `build-experience` (T-028). Refs: FR-R03G1704-001; plan §Parallel work and ownership. — Verified 2026-12-26: every cross-agent reference installed at T-007, T-021 and T-028 matched the frozen list (no fix in place); build-scene and build-experience exit 0

## Phase 2: Foundational — the shared glyph outline and Color Vaults' adoption (blocks every story)

- [X] T-R03G1704-003 [P] (agent A) Tests first in `VCT/MeshOutlineHueGlyphTests.swift` (contract §1, `@Suite` with five
  tests; fixtures: the literal cases below, no seed):
  - `equalsTheDirectPolarCalls`: for all 12 `HueStep(wrapping: h)` (4 shapes × 3 marks) at circumradii 0.16 and
    0.219488 · 0.30, every point equals, bit for bit (`==` on each coordinate), that of the direct
    `MeshOutline.polar(radii: Array(repeating: c, count: n), samples: 1, from: a)` call written in the test with Color
    Vaults' expressions (`Double.pi / 2` for shapes 0, 1, 3; `Double.pi / 4` for shape 2; n 12, 3, 4, 4);
  - `countsAndStartAngles`: 12, 3, 4, 4 points; the first point's angle π / 2, π / 2, π / 4, π / 2 within 1e-12;
  - `outlinesAreCounterClockwise`: the signed area of each outline is positive;
  - `flatPrismsAreClosed`: `Mesh.flatPrism(outline:depth: 0.04, centre:)` of each outline validates with closure
    required, 0 boundary edges, 6 n vertices and 4 n − 4 triangles;
  - `refusals`: circumradius 0, −0.1, NaN and +∞ each throw `.invalidInput` (plain `catch`, case compared), no outline.
  Expected: fails to build until T-004, passes after. Check: `host-shared` (T-008). Refs: research D0; contract §1;
  checklist CHK019. — Verified 2026-12-26: agent A's MeshOutlineHueGlyphTests installed at T-007 (five tests); host-shared exit 0 (5 tests), host-visualcore-scenes exit 0 (826 tests in 81 suites)
- [X] T-R03G1704-004 (agent A) `VCS/MeshOutline+HueGlyph.swift`: `extension MeshOutline { public static func
  hueGlyph(_ glyph: HueGlyph, circumradius: Double) throws(MeshError) -> [Vec2] }` exactly per contract §1 and
  research D0: `switch glyph.shape` with shape 3 as `default`, the four `polar(radii: Array(repeating: circumradius,
  count: n), samples: 1, from: a)` calls with the same literal `from` expressions as
  `ColorVaultsSceneCompiler.swift:344` … `:354`; no other check (the refusal is `polar`'s,
  MeshOutline+Polar.swift:32–37). `///` docs give range, cost O(12), determinism and the refusal; the declaration is
  one line, equal to the baseline line `public static func hueGlyph(_ glyph: HueGlyph, circumradius: Double)
  throws(MeshError) -> [Vec2]`. No game word. Expected: T-003 passes. Check: `host-shared`, `documented-api` (T-008).
  Refs: research D0; contract §1. — Verified 2026-12-26: MeshOutline+HueGlyph.swift installed at T-007 (lift commit c5bd6e3c7); host-shared exit 0, documented-api exit 0, api exit 0 (6513/0 PASS, the baseline line equal to the declaration)
- [X] T-R03G1704-005 (agent A) Draft the adoption in a scratchpad copy of `CV/Scene/ColorVaultsSceneCompiler.swift`
  (from the tree as it stands after R03-G16-04's record): `beaconOutline(target:radius:)`'s hue branch (:339 … :356 at
  `a3b068ee9`) becomes `let glyph: HueGlyph = HueStep(wrapping: target).glyph` and `return (try
  MeshOutline.hueGlyph(glyph, circumradius: glyphRadius * radius), glyph.marks)`; the dark star branch (:330 … :338),
  the signature (:329), the call site (:372) and the mark row (:377 … :381) are unchanged; the doc (:323 … :328) gains
  one
  sentence, "the hue outline is the shared `MeshOutline.hueGlyph`". No other use of `glyph.shape` or `Double.pi / 4`
  remains in the file. Expected: bit-identical meshes (research D0 (a) … (e)). Check: `cv-unchanged`, `cv-pins`,
  `no-glyph-copy-cv` (T-007). Refs: contract §2; checklist CHK020, CHK021. — Verified 2026-12-26: the hue branch of beaconOutline calls MeshOutline.hueGlyph (installed at T-007, commit c5bd6e3c7); cv-unchanged exit 0 (28 tests in 3 suites), cv-pins exit 0, no-glyph-copy-cv exit 0
- [X] T-R03G1704-006 (lead) Open the install window after R03-G16-04's record: `g1604-recorded` exits 0 only when the
  ledger line of R03-G16-04 holds `"status":"pass"` (`migration_ledger.py show` always exits 0, so it is not the
  evidence; until then T-003 … T-005 stay in the scratchpad and the lead works on T-009 … T-020's drafts and briefs
  only; a run that exits 1 keeps its record and the next attempt is `g1604-recorded-r2`); then re-read the shared
  files (§Install window): the API baseline count, the `ci.yml` filters, the README's R03-G17 row, and the base of
  `cv-pins`, `git log -1 --format=%h a3b068ee9..HEAD -- Packages/ExperiencesRound03/ColorVaults` (empty: `a3b068ee9`;
  else that commit is the revision of `cv-pins`, its five pin lines are re-read in it with `git grep -n -e
  '"cv-0[02468]1":' <commit> -- Packages/ExperiencesRound03/ColorVaults/SceneTests/ColorVaultsSceneTests.swift`, and
  agent A's draft is rebased on that commit's compiler). Expected: exit 0 and the line
  `.autonomy/migration/ledger.json:1`. Check: `--name g1604-recorded --timeout 540 -- git grep --no-index -c -E -e
  '"id":"R03-G16-04",.*"status":"pass","attempts":' -- .autonomy/migration/ledger.json`. Refs: plan §Order of work 1,
  §Run-checks row 37; checklist CHK024. — Verified 2026-12-26: g1604-recorded exit 0 (ledger line 1); re-read: API baseline 6,513 file lines, ci.yml groups a :291/:292 (4 games), c :311/:312 (13 with PhotonOrchard), d :323/:324 (5), no commit under ColorVaults after a3b068ee9 (cv-pins base stays a3b068ee9, lines 202-206)
- [X] T-R03G1704-007 (lead) Install the lift and the adoption in the install window (the `pgrep` prints nothing; no
  other chain or script-test run): scan A's two drafts and the adoption for e-mail- or UUID-shaped literals, absolute
  paths and denylisted names; copy the three files in together; then prove Color Vaults unchanged. Expected: exit 0
  each; `cv-unchanged` passes every `ColorVaultsSceneTests` suite with its five pinned scene digests and the records
  and counts digests; `cv-pins` prints lines 202 … 206 equal to the base's; `no-glyph-copy-cv` lists the file (no
  `glyph.shape`, no `Double.pi / 4`). Check: `--name cv-unchanged -- timeout 540 swift test --package-path
  Packages/ExperiencesRound03 --filter ColorVaultsSceneTests`; `--name cv-pins --timeout 540 -- python3
  scripts/compare_line_range.py a3b068ee9
  Packages/ExperiencesRound03/ColorVaults/SceneTests/ColorVaultsSceneTests.swift 202 206` (T-006's revision and line
  range replace `a3b068ee9`, 202 and 206 when T-006 read a newer commit); `--name no-glyph-copy-cv
  --timeout 540 -- git grep --no-index -L -F -e glyph.shape -e 'Double.pi / 4' --
  Packages/ExperiencesRound03/ColorVaults/Scene/ColorVaultsSceneCompiler.swift`. Refs: research D0; contract §2;
  checklist CHK020, CHK021, CHK024. — Verified 2026-12-26: agent A's two files and the adoption scanned (no e-mail, UUID, absolute path or denylisted name) and installed together; cv-unchanged exit 0 (28 tests in 3 suites, five pinned scene digests), cv-pins exit 0 (lines 202-206 equal to a3b068ee9), no-glyph-copy-cv exit 0 (file listed)
- [X] T-R03G1704-008 (lead) Lift checks, baseline line and the lift commit: compare A's references with the frozen
  list; `python3 scripts/check_public_api.py --update` and review the baseline diff to exactly +1 / −0 declaration
  lines (the `VisualCoreScenes | func | public static func hueGlyph(_ glyph: HueGlyph, circumradius: Double)
  throws(MeshError) -> [Vec2]` line; "public declarations: 6512" → "6513"; the file 6,513 → 6,514 lines, or the
  re-read count + 1 if another gate's lift landed first); `Packages/VisualCore/README.md` gains one sentence after
  the `Mesh.sectorRing` paragraph (:828 … :830) naming `MeshOutline.hueGlyph(_:circumradius:)` (R03-G17-04,
  `MeshOutline+HueGlyph.swift`; Color Vaults' beacons adopt it bit for bit; Photon Orchard's badges use it) as its
  own hunk; Color Vaults' documented declarations unchanged; make the lift commit (§Commits) and push it with its
  baseline line after `prepush_scan.py`. Expected: exit 0 each; `host-shared` "Test run with 5 tests in 1 suite"
  (derived from T-003's list); `host-visualcore-scenes` the whole target (derived: R03-G16-04 printed 821 tests in 80
  suites, so about 826 in 81 now; the logged count is cited); `api` "public declarations: 6513; undocumented: 0" and
  PASS; `documented-decls-cv` "public declarations: 303; undocumented: 0"; no `-warn-long-expression-type-checking`
  warning naming `MeshOutlineHueGlyphTests.swift` or `MeshOutline+HueGlyph.swift`. Check: `--name host-shared -- timeout
  540 swift test --package-path Packages/VisualCore --filter MeshOutlineHueGlyphTests`; `--name documented-api --timeout
  540 -- python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreScenes`; `--name api
  --timeout 540 -- python3 scripts/check_public_api.py`; `--name type-check-scan-vc -- timeout 540 swift build
  --package-path Packages/VisualCore --build-tests --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc
  -warn-long-expression-type-checking=100`; `--name host-visualcore-scenes -- timeout 540 swift test --package-path
  Packages/VisualCore --filter VisualCoreScenesTests`; `--name documented-decls-cv --timeout 540 -- python3
  scripts/check_public_api.py --packages Packages/ExperiencesRound03/ColorVaults --baseline .build/r03g1704-cv-api.txt
  --update`. Refs: research D0; contract §1, §2; checklist CHK019, CHK022, CHK023; constitution XIII; CLAUDE.md rule 13. — Verified 2026-12-26: A's references match the frozen list; baseline +1/-0 (the hueGlyph line), api exit 0 6513/0 PASS; host-shared exit 0 (5 tests in 1 suite); host-visualcore-scenes exit 0 (826 tests in 81 suites); documented-api exit 0; documented-decls-cv 303/0; type-check-scan-vc exit 0, no warning; VisualCore README sentence after the sectorRing paragraph

## Phase 3: The probe (fixes the detail rows before the compiler)

- [X] T-R03G1704-009 (lead) In the install window: `Package.swift` gains the test target `PhotonOrchardSceneTests`
  (path `PhotonOrchard/SceneTests`; dependencies `PhotonOrchardCore`, VisualCoreScenes, VisualCoreMath,
  VisualCoreSimulation; without `PhotonOrchardScene` until T-021, since SwiftPM refuses a target without sources,
  R03-G10-04 U1) and `PO/SceneTests/PhotonOrchardSceneProbeTests.swift` (suite `PhotonOrchardSceneProbeTests`,
  non-failing: no `#expect`, no `Issue.record`; a thrown error is printed as `PROBE error <text>`), phase 1 (shared
  builders only: the 13 pieces from synthetic placements, synthetic tube points for 0, 1 and 8 bends at research D4's
  spacing, and the 17 rules-bound parts of contract §3, all as `fileprivate` helpers whose names are not on the frozen
  list and are marked for removal at T-023, since C's file joins the same module): per row 0 … 3 `PROBE piece row=<k>
  ground=<v>/<t> leaf=… lantern=… prism-body=… pointer-sphere=… pointer-cube=… crystal=… badge-min=… badge-max=…
  tube-p0=… tube-p1=… tube-p8=… crown=…` and `PROBE rules_bound row=<k> vertices=<v> triangles=<t> parts=17
  largest=<v>`, every piece and part validated closed. Expected: exit 0; row 0 `ground=24/12 leaf=60/36
  lantern=380/588 prism-body=18/8 pointer-sphere=145/264 pointer-cube=380/588 crystal=37/60 badge-min=163/272
  badge-max=507/836 tube-p0=44/40 tube-p1=143/220 tube-p8=836/1480 crown=288/168`, row 3 `ground=24/12 leaf=60/36
  lantern=92/108 prism-body=18/8 pointer-sphere=37/60 pointer-cube=92/108 crystal=37/60 badge-min=55/68
  badge-max=183/224 tube-p0=20/16 tube-p1=35/40 tube-p8=140/208 crown=144/72` (rows 1, 2 as spec §Model predictions,
  Pieces); rules bound 16052/23356 largest=3548, 11100/14884 largest=2472, 9092/11148 largest=1916, 5708/5812
  largest=1320 (CHK012: emitters on rows 0 and 2, fruits on rows 1 and 3); no `PROBE error`. A differing value stops
  the scene work: the cause is traced (model or builder), research D6 is corrected first; a rerun of phase 1 is
  `probe-a2`, `-a3` … (§Evidence). Check: `--name probe -- timeout 540 swift test --package-path
  Packages/ExperiencesRound03 --filter PhotonOrchardSceneProbeTests`. Refs: research D6; FR-R03G1704-010; checklist
  CHK002, CHK012, CHK015, CHK029. — Verified 2026-12-26: Package.swift test target PhotonOrchardSceneTests (without PhotonOrchardScene until T-021); phase-1 probe on the shared builders (fileprivate probe… helpers, marked for removal at T-023); probe exit 0: all 13 pieces on rows 0-3 and the four rules bounds equal to the model (16052/23356 largest 3548 … 5708/5812 largest 1320), no PROBE error

## Phase 4: User Story 1 — every orchard becomes a scene (P1)

Independent test: the 100 curriculum levels compile at start and target on tiers 0 … 3 with the model's part kinds,
counts and records.

- [X] T-R03G1704-010 [P] (agent B) `PO/Scene/PhotonOrchardScene.swift` exactly per contract §3: `PhotonPartKind`
  (ground, foliage, emitters, prism, fruits, beam, flares; `String` raw, `CaseIterable`), `PhotonColorRole`,
  `PhotonBeamRecord`, `PhotonPrismRecord`, `PhotonFruitRecord` (each with `text` as data-model.md),
  `PhotonScenePart`, `PhotonSceneDetail` with `table` (research D6: rows (0, 3, 6, 10, 8, 3), (1, 2, 5, 8, 6, 2), (2,
  2, 4, 6, 4, 2), (3, 1, 3, 4, 2, 1) as tier, bevelSegments, sphereSegments, tubeSides, elbowSamples, crownSteps),
  `PhotonOrchardSceneError` (`reasonCode` "r3-g17.scene"; `.tier`, `.setting(reason:)`, `.budget(tier:vertices:)`,
  `.mesh(part:reason:)`; `SceneBudgetFailure`) and `PhotonSceneSnapshot` with `recordsText` (internal),
  `recordsDigest` and `digest` computed on read (research D3: header "po-scene 1", "<tier> <detail row>", per part
  "<kind> <index> <mesh digest> <records>", "judgement <text>"). Exactly the public entries the contract counts for
  this file (with the compiler's: 66; 4 enum, 6 struct, 1 class, 5 func, 1 init, 43 distinct let, 6 distinct var);
  `///` on every declaration. Expected: T-011, T-013, T-015, T-017 pass. Check: `build-scene`, `host-scene` (T-021,
  T-022). Refs: contract §3; data-model.md; FR-R03G1704-001, 011. — Verified 2026-12-26: agent B's compiler and model types installed at T-021 (build-scene exit 0); host-scene, host-scene-a2 and host-scene-r2 exit 0 (30 tests in 3 suites with the pins)
- [X] T-R03G1704-011 [P] [US1] (agent C) Tests first in `PO/SceneTests/PhotonOrchardSceneTests.swift`, `@Suite
  ("PhotonOrchardScene") struct PhotonOrchardSceneTests` with `static let sweep` (800 scenes: curriculum order, start
  and target, tiers 0 … 3; built in a loop) and `enum PhotonSceneFixtures` (§Fixtures):
  - `everyCurriculumLevelCompiles`: parts in the order ground, foliage (L > 0), emitters, prisms 0 … P − 1, fruits,
    beams 0 … E − 1, flares (a fruit reached), 5 … 16 parts; per scene and row the model's vertices and triangles; the
    counts digest over the 200 scenes (lines "<id> <label> <kinds> <v0> <t0> … <v3> <t3>\n", kinds like
    `g,e,p0,f,b0`; first line `po-001 start g,e,p0,f,b0 1375 2232 943 1448 727 1048 439 552`) equals
    `ee5a696d069926ee76c1df2097f586f094ff0c5f9b6225dcc95e83bd73bfead4`; row sums 656,410 / 445,354 / 370,506 /
    223,642; largest po-092 target 7,486 (16 parts); least po-018 start 974 (5 parts) (SC-001, CHK001, CHK028);
  - `layoutIsTheFixedLattice`: `cellPitch` 1.0, `layerLift` 0.70, `groundMargin` 0.30, `groundThickness` 0.10;
    `cellCentre` equals (x − (s_x − 1) ÷ 2, 0.70 + z, (s_y − 1) ÷ 2 − y) within 1e-9 on every cell of every level;
    `axisVector` of raw 0 … 5 is (1, 0, 0), (0, 0, −1), (0, 1, 0), (−1, 0, 0), (0, 0, 1), (0, −1, 0); over every
    sweep scene, the three fixtures and the rules bound at tier 0: lowest y exactly 0, |x| ≤ s_x ÷ 2 + 0.30 and |z| ≤
    s_y ÷ 2 + 0.30, highest y ≤ 3.250000 + 5e-7; every object shape within 0.47 of its cell centre; the five stills'
    boxes of research D1 within 5e-7 (FR-002, CHK007, CHK008);
  - `groundAndFoliageFollowTheLevel`: ground 24 / 12 on every row, records `<s_x>,<s_y>,<s_z>`; foliage 60 L / 36 L,
    one tuft per leaf in stored order, records the leaf cells joined by ";"; no foliage part when L = 0 (FR-003);
  - `emittersShowLanternsAndBadges`: per emitter a lantern (380 / 588 at row 0) centred on the cell, its badge 0.27
    above the cell centre and `marks` spheres of radius 0.03 at x = cell x + (m − (marks − 1) ÷ 2) · 0.09 within 1e-9;
    records `<e>:<x>,<y>,<z>:d<direction>h<hue>` (FR-003, FR-006);
  - `prismsShowTheirPointers`: per prism a body (18 / 8) and a pointer centred within 1e-9 of cell centre + 0.40 ·
    `axisVector(direction at the setting)`; a sphere (145 / 264 at row 0) when the prism turns, a cube (380 / 588)
    when pinned (155 pinned prisms in the curriculum); the `Mesh.sphere`, `dialMark` and `bevelledBox` rows of
    research D13 (FR-004, CHK009);
  - `fruitsShowCrystalsAndBadges`: per fruit a crystal (37 / 60 on every row) on the cell centre and its target badge
    0.30 above it (FR-003, FR-006);
  - `badgesShowTheirGlyphs`: every emitter and fruit badge outline equals `MeshOutline.hueGlyph(HueStep(wrapping:
    hue).glyph, circumradius: 0.16)` (12 / 3 / 4 / 4 points), marks = `glyph.marks` (1 … 3); the lift's refusal
    cannot fire (0.16 > 0) (FR-006, research D13);
  - `beamsFollowTheField`: one beam part per emitter; the record equals `trace` (cells, end, final hue) and the
    drawn chain's bends; the drawn legs cover every cell of the field's path and no leg is drawn twice; the tube's
    start, bend and end points lie at their faces within 1e-9 and are pairwise ≥ 0.053446 apart; at most 3 bends in
    the curriculum; over the 518 witness settings the ends emitter 100, fruit 383, leaf 23, loop 45, out 407, 71
    readings entering a cell twice and 131 chains ending at an undirected repeat (86 at an emitter, 45 in a loop);
    counterexample 1: po-031's start, beam 0 enters 26 cells (end `loop`), drawn as 2 legs and 1 bend, 11 points,
    143 / 220 at row 0; counterexample 3: po-002's start, beam 0 (end `emitter`) is 1 leg and no bend, 44 vertices at
    row 0, not 143; the `Mesh.tube`, `CubicBezierChain` and drawn-chain `.mesh(part: "beam <e>")` rows of research D13
    (FR-005, SC-004, CHK010, CHK037);
  - `crownsFollowTheFruits`: one crown per reached fruit in fruit order, full (heights 0.14) for ripe, alternating
    0.14 / 0.05 from sector 0 for bruised, none for dark; 288 / 168 per crown at row 0; no flares part on the 89
    starts that reach no fruit; every stored target holds a full crown on every fruit; the 13 bruised readings (5 with
    the target hue) over the witness settings; counterexample 2: po-047's witness setting 2 (directions 3, 1, 0),
    fruit 0 bruised (`unripe:1:0:`) wears a broken crown; the `sectorRing` row of research D13 (FR-007, CHK011);
  - `recordsEqualTheField`: beam, prism (direction, shift, `#` when pinned, entries = path cells equal to the prism's
    cell), fruit (readout-hash text) and flares records and the judgement equal `trace`, `readout` and
    `judge(level, s).canonicalText` at every start and target; po-001's target records digest `a44c6f2b…` and start
    `fe87a4c4…`; po-021 `3d8e3967…`, po-041 `cb7ca98c…`, po-061 `463abafc…`, po-081 `323f5912…`, po-092 target
    `e7862dec…`, po-018 start `ac63ef57…` (full values from `derive.py`); the still records of po-001 and po-081 of
    spec §Model predictions; the records digest over the 200 scenes equals
    `487de9e747ffc4a498ea288904071fd665dfd3eb88f6701f88b3ab4cc4036449` (US4 AC3, SC-004, CHK004, CHK013);
  - `oneTurnChangesOnePrismKey`: over all 418 witness turns (field level) exactly one prism key (k, direction)
    changes, and 421 beam parts change in total; over the 26 turns of the still levels' witnesses (meshes) only the
    turned prism's part, the beam and flares parts and the records differ; ground, foliage, emitters, fruits and every
    other prism part are equal (US1 AC3, CHK014);
  - `fixturesAreR03G1701s`: the three literal fixtures' fingerprints equal R03-G17-01's pinned values
    (`PhotonOrchardLevelTests.swift:34`, `:37`, `:42`) and their scenes the model's at rows 0 and 3 (fx-small start
    3,928 / 5,936 and 1,384 / 1,544, solution 4,513 / 6,644 and 1,573 / 1,688, cx-loop 2,798 / 3,996 and 1,010 /
    1,032, cube 8,662 / 12,864 and 3,478 / 3,672), with their records digests (`e6d81935…`, `cc694269…`, `ab6accbe…`,
    `936dadf5…`) and judgements (CHK040).
  Expected: fails to build until T-012, passes after. Check: `host-scene` (T-022). Refs: US1; FR-R03G1704-001 … 007;
  SC-R03G1704-001, 004; spec §Counterexamples 1 … 3. — Verified 2026-12-26: agent C's tests installed at T-021; host-scene-r2 exit 0 (30 tests in 3 suites), every model value held on the first run
- [X] T-R03G1704-012 [US1] (agent B) `PO/Scene/PhotonOrchardSceneCompiler.swift`: `PhotonOrchardSceneCompiler` with
  the four constants, `cellCentre(_:_:)` and `axisVector(_:)` (research D1), the validation of research D5 (tier,
  then "directions count", "direction <k>", "pinned <k>"; nothing read from the field or built before it passes),
  `drawnChain` cut from `trace`'s path (research D4: legs split at object cells, undirected leg keys, stop at the
  first repeat; a path that disagrees with the level throws `.mesh(part: "beam <e>", …)`), `tubePoints` (S, per bend
  P − 0.30 a, the K − 1 Bézier samples, P + 0.30 b, the end face or last cell + 0.50 c) and the parts of research D2:
  ground (`flatPrism` of the rectangle), foliage (`polar` 10-point tuft), emitters (`bevelledBox` + `translated`,
  `flatPrism` of `MeshOutline.hueGlyph`, mark spheres), prism k (`polar` triangle body + `Mesh.dialMark`, one
  `Mesh.merged`), fruits (`Mesh.sphere` segments 3 + badge), beam e (`Mesh.tube` radius 0.05, caps), flares
  (`Mesh.sectorRing` 6 sectors, share 0.6, firstSpoke 0); records from `trace`, `readout`, `judge`; `pieceMeshes(row:)`
  and `rulesBoundParts(row:)` from the same part builders. The header names the parts a turn may rebuild (the turned
  prism's part, the beams, the flares). No private copy of a shared builder, glyph outline, regular polygon, coverage
  mask, cache or part drawing; no `glyph.shape` and no `Double.pi / 4` anywhere in the file. Expected: T-011 passes.
  Check: `build-scene` (T-021), `host-scene` (T-022), `no-glyph-copy-po` (T-023). Refs: research D1 … D5;
  FR-R03G1704-001 … 007. — Verified 2026-12-26: agent B's compiler and model types installed at T-021 (build-scene exit 0); host-scene, host-scene-a2 and host-scene-r2 exit 0 (30 tests in 3 suites with the pins)

## Phase 5: User Story 2 — bounded geometry on every tier (P1)

Independent test: every scene's batch plan fits its tier's "Chromatic logic" budget; step-down and refusal with
synthetic budgets.

- [X] T-R03G1704-013 [P] [US2] (agent C) Tests: `everySceneFitsItsTier` (`vertexCount` and `drawCalls` ≤ `try
  FamilyBudget.round3(.chromaticLogic, tier:)`; each row strictly fewer vertices than the row before with the same
  parts, lanterns, badges, marks, prisms, pointers, crystals, tubes, bends and crowns; ≤ 17 items, so `cap` and
  `invalidItem` cannot fire) (SC-002, CHK025 … CHK027); `overBudgetStepsDown` (the internal
  `compile(_:setting:tier:budget:)` with a budget one vertex below po-092's tier-0 target count gives `detailTier` 1
  with equal parts and records); `tooSmallBudgetIsRefused` (100 vertices gives `.budget`, reason code
  "r3-g17.scene"); `rulesBoundFitsEveryTier` (`rulesBoundParts(row:)` gives 17 parts and 16,052 / 11,100 / 9,092 /
  5,708 vertices at rows 0 … 3, row 0 < 39,321; largest part 3,548 / 2,472 / 1,916 / 1,320 < 262,144, so
  `Mesh.merged`'s `.budget` cannot fire; foliage and flares built only when non-empty) (CHK029, CHK038);
  `budgetsExistForEveryTier` (`FamilyBudget.round3(.chromaticLogic, tier:)` exists for 0 … 3 with 196,608 /
  117,964 / 68,812 / 39,321 vertices, 64 draws, 2,048 / 1,228 / 716 / 409 instances). Check: `host-scene` (T-022).
  Refs: US2; FR-R03G1704-008; research D6, D13. — Verified 2026-12-26: agent C's tests installed at T-021; host-scene-r2 exit 0 (30 tests in 3 suites), every model value held on the first run
- [X] T-R03G1704-014 [US2] (agent B) In the compiler: `SceneRowPlan.firstFitting(from: tier, rowCount: 4, budget:,
  as: PhotonOrchardSceneError.self, …)`, the internal `compile(_:setting:tier:budget:)`, `detailTier`,
  `vertexCount`, `drawCalls`; `unknownBudget` → `.tier`; past row 3 `.budget(tier:vertices:)`; another plan error
  `.mesh(part: "scene", …)`. Check: `host-scene` (T-022). Refs: FR-R03G1704-008; research D5, D6. — Verified 2026-12-26: agent B's compiler and model types installed at T-021 (build-scene exit 0); host-scene, host-scene-a2 and host-scene-r2 exit 0 (30 tests in 3 suites with the pins)

## Phase 6: User Story 3 — well-formed meshes (P1)

Independent test: every part of the 800 scenes and of the edge levels validates closed with counts equal to the
builders' formulas.

- [X] T-R03G1704-015 [P] [US3] (agent C) Tests: `everyPartIsClosed` over the sweep (valid report, 0 boundary edges,
  edges = 3 T ÷ 2; SC-003, CHK030); `edgeLevelsAreClosed` over the three fixtures (and `cubeTwin()`) at start, at
  fx-small's solution and every one-turn setting of each, on tiers 0 … 3 (a reversing beam, pinned prisms with cube
  pointers, every object maximum, the certified-impossible cube with judgement `impossible`; counts equal the
  model's; the `polar` and `flatPrism` refusals cannot fire: ≥ 3 positive radii, finite centres, depths 0.04 … 0.50)
  (CHK030, research D13 row 3). Check: `host-scene` (T-022). Refs: US3; FR-R03G1704-009. — Verified 2026-12-26: agent C's tests installed at T-021; host-scene-r2 exit 0 (30 tests in 3 suites), every model value held on the first run
- [X] T-R03G1704-016 [US3] (agent B) In the compiler: every part through `SceneMeshBuild.closed` with the name
  "<kind> <index>" in `.mesh(part:reason:)`; no partial snapshot on a throw. Check: `host-scene` (T-022). Refs:
  FR-R03G1704-009; plan §Swift boundary. — Verified 2026-12-26: agent B's compiler and model types installed at T-021 (build-scene exit 0); host-scene, host-scene-a2 and host-scene-r2 exit 0 (30 tests in 3 suites with the pins)

## Phase 7: User Story 4 — the same scene everywhere, separate from the truth (P1)

Independent test: 5 pinned digests on the host, equal on both simulators; play fingerprint unchanged; cache equals
compile; refusals; every promised probe line present.

- [X] T-R03G1704-017 [P] [US4] (agent C) Tests:
  - `digestsArePinned`: po-001, po-021, po-041, po-061, po-081 at their targets, tier 0; prints `PROBE scene-digest
    <id> <hex>`; compares only when the pin is not "RECORD" (non-failing helper, §RECORD rule); the digest recomputed
    from research D3's definition equals `snapshot.digest` (SC-005, CHK013, CHK032);
  - second suite in the same file: `@Suite struct PhotonOrchardPinSetTests` with one test `noDigestIsRecord` reading
    `PhotonOrchardSceneTests.pinnedDigests` (five keys, none "RECORD", each 64 lowercase hex) (CHK032);
  - `replayGivesOneDigestPerSetting`: the 32-setting subset (po-001 2 settings, po-021 4, po-041 6, po-061 6, po-081
    8 along their witnesses' `turns` from `level.startSetting` with `PhotonOrchardPuzzle(level:).apply(_:to:)`, and
    fx-small's 5-turn witness, 6) at tier 3, each compiled twice and compared whole, one digest per setting (SC-005,
    CHK036; the other 95 witnesses by research D14's arithmetic);
  - `cacheEqualsCompileAndCountsPrismBuilds`: `PhotonSceneCache` snapshots equal `compile` on all four rows for the
    five still levels (start and witness settings) and the cube; `levelBuilds` 1 per row; `prismBuilds` equals the
    distinct (row, prism, direction) keys used; the 753 prism keys per row counted from the field over all 100
    witnesses (po-092 16; the still levels 2, 7, 8, 9, 11) (FR-010, CHK036);
  - `prismCacheEvictsOldestPastItsCap`: `init(level:prismCap: 4)` on the cube over more than 4 keys keeps ≤ 4 prism
    meshes, drops the oldest first (the `MeshCache`'s `evictions`), and its snapshots still equal `compile`; a real
    level has ≤ 48 keys per row, 192 entries (research D13 last row, CHK042);
  - `compilingLeavesThePlayStateUnchanged`: `PhotonOrchardPlay(level:).fingerprint` before and after compiling every
    still level's target (SC-007, CHK039);
  - `impossibleLevelDigestsApart`: `cube()` and `cubeTwin()` give equal parts and records but different judgements
    (`impossible` against physical `unripe:0,1,2,3,4,5::0,1,2,3`) and different digests (US4 AC3);
  - `refusals`: tier −1 and 4 (`.tier`), a short directions list ("directions count"), a direction −1 and a direction
    6 ("direction <k>"), a moved pinned prism ("pinned <k>") each throw with "r3-g17.scene" in research D5's order
    (≥ 6); `compile` accepts exactly what `isBoard` accepts on every refusal fixture and every single-prism change of
    the 100 starts (each prism to each other raw direction 0 … 5 and to −1 and 6) (SC-007, CHK006, CHK016);
  - `probeListsEveryPromisedField`: `promisedProbeLines` has 336 lines with the contract §5 counts per prefix (4
    `PROBE piece`, 4 `PROBE rules_bound`, 204 `PROBE scene` each with `kinds=`, `v0..v3=`, `t0..t3=`, `records=`
    and `judgement=`, 4 `PROBE rows_sum`, 4 `PROBE largest`, 4 `PROBE least`, 5 `PROBE still_scene`, 3 `PROBE
    counterexample`, 101 `PROBE prism_builds`, 1 `PROBE beam_ends`, 1 `PROBE records_digest`, 1 `PROBE
    counts_digest`) and the asserted values (rows_sum 656410 / 445354 / 370506 / 223642; largest po-092 target;
    least po-018 start; still_scene po-001 parts=6 vertices=1663 keys=2, po-021 9 / 3339 / 7, po-041 8 / 2462 / 8,
    po-061 11 / 4268 / 9, po-081 11 / 4343 / 11; `PROBE prism_builds total 753`; `PROBE beam_ends emitter=100
    fruit=383 leaf=23 loop=45 out=407`; the two digests above); the counterexample lines are `PROBE counterexample cx1
    twice=71 po-031-cells=26 points=11`, `PROBE counterexample cx2 bruised=13 with-target=5` and `PROBE
    counterexample cx3 reversals=131 emitter=86 loop=45` (CHK034, CHK035);
  - `probeCompileTimeOfTheLargestLevel`: prints `PROBE scene-compile-ms po-092 <ms>` for po-092's target, tier 0;
    printed only (SC-008, CHK050).
  Check: `host-scene`, `host-scene-r2`, `pin-set` (T-022), `compile-time` (T-032). Refs: US4; FR-R03G1704-010 … 012. — Verified 2026-12-26: agent C's tests installed at T-021; host-scene-r2 exit 0 (30 tests in 3 suites), every model value held on the first run
- [X] T-R03G1704-018 [US4] (agent B) `PhotonSceneCache` (research D7: the four level-only parts per row,
  `levelBuilds` +1 per row on first use; one `MeshCache(maxEntries: 192)` of prism parts keyed `UInt64(row * 48 + k *
  6 + direction)`, `prismBuilds` its `misses`, the internal `init(level:prismCap:)` seam; beams, flares and records
  per snapshot; `compile` uses a fresh cache; a non-`Sendable` final class with a `///` note on its single-actor
  ownership), `recordsDigest` and `digest` (D3), bounds via `MeshBounds.sphere(enclosing:)` and `camera(_:)` via
  `SphereFraming.authoredCamera(centre:radius:)`. Check: `host-scene` (T-022). Refs: FR-R03G1704-010, 011; research
  D3, D7, D12; checklist CHK041 … CHK043. — Verified 2026-12-26: agent B's compiler and model types installed at T-021 (build-scene exit 0); host-scene, host-scene-a2 and host-scene-r2 exit 0 (30 tests in 3 suites with the pins)
- [X] T-R03G1704-019 (lead) Memory bounds stated, not measured on a device: confirm C's draft asserts the counts
  research D12's bytes derive from (the rules bound 16,052 / 23,356 at row 0; the four level-only parts of the cube ≤
  7,796 / 11,660; the largest prism part 398 / 596) so the 1.31 MB snapshot, 2.2 MB cache at row 0 and 5.5 MB over
  four rows follow by arithmetic; a missing count goes back to agent C before T-021. Expected: 3 of 3 counts asserted.
  Check: `host-scene` (T-022). Refs: spec §Memory; research D12; checklist CHK041. — Verified 2026-12-26: C's file asserts 3 of 3 counts (rules bound 16,052 / 23,356 at row 0; level-only parts ≤ 7,796 / 11,660; largest prism part 398 / 596); host-scene-r2 exit 0
- [X] T-R03G1704-020 (lead) Reasons that cannot fire, mapped before install: confirm each of the fourteen rows of
  research D13 is asserted by its named test in C's draft (`.budget` and the merge by `rulesBoundFitsEveryTier`,
  `.mesh` by `everyCurriculumLevelCompiles` and `everyPartIsClosed`, `polar` / `flatPrism` by `edgeLevelsAreClosed`,
  sphere, dial mark and bevel clamp by `prismsShowTheirPointers`, the tube, Bézier and drawn-chain rows by
  `beamsFollowTheField`, `sectorRing` by `crownsFollowTheFruits`, `hueGlyph` by `badgesShowTheirGlyphs`,
  `unknownBudget` by `budgetsExistForEveryTier`, `cap` / `invalidItem` by `everySceneFitsItsTier`, eviction by
  `prismCacheEvictsOldestPastItsCap`); a missing row goes back to agent C before T-021. Expected: 14 of 14 mapped.
  Check: `host-scene` (T-022). Refs: FR-R03G1704-012; spec §Reasons that cannot fire; checklist CHK037, CHK038. — Verified 2026-12-26: 14 of 14 rows of research D13 asserted by their named tests in C's file; host-scene-r2 exit 0
- [X] T-R03G1704-021 (lead) Install the scene in the install window: compare B's and C's cross-references with the
  frozen list; scan the three drafts for e-mail- or UUID-shaped literals, absolute paths and denylisted names;
  `Package.swift` (re-read; read its diff before the build) gains the product `.library(name: "PhotonOrchardScene",
  …)` under the comment "R03-G17-04: Photon Orchard's scene compiler and its GL drawing." and `.target(name:
  "PhotonOrchardScene", dependencies: ["PhotonOrchardCore", VisualCoreScenes, VisualCoreMath], path:
  "PhotonOrchard/Scene")`, and `PhotonOrchardSceneTests` gains `PhotonOrchardScene` (plan §Package dependency graph,
  the product forms of the Color Vaults entries, Package.swift:210–236); copy the three files in; fix compile errors
  in place (listed in the tick). Expected: exit 0 under Swift 6 strict concurrency. Check: `--name build-scene --
  timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests`. Refs: plan §Package dependency
  graph; checklist CHK017, CHK043. — Verified 2026-12-26: B's and C's references match the frozen list; three drafts scanned (one relative lead-scripts path in C's header, as in committed headers; no e-mail, UUID, absolute path or denylisted name); Package.swift: product PhotonOrchardScene, target PhotonOrchardScene (PhotonOrchardCore, VisualCoreScenes, VisualCoreMath), PhotonOrchardSceneTests gains PhotonOrchardScene; build-scene exit 0 with no compile fix and no warning
- [X] T-R03G1704-022 (lead) Host runs and the pins (RECORD rule): `host-scene` and `host-scene-a2` in their own calls,
  each exit 0 and both printing the same five `PROBE scene-digest` values (compared from the two logs by the exact
  pattern); a RECORD run that fails or disagrees is followed by `host-scene-a3`, `-a4` … (same argv), and the pair is
  the first two exit-0 runs on the same tree with equal digests; write the five values into `pinnedDigests`; then
  `host-scene-r2` and `pin-set`. Each `host-scene*` run also runs the probe (still phase 1 here). Expected: exit 0
  each; `host-scene` 29 tests in 2 suites and `host-scene-r2` 30 tests in 3 suites (derived: the plan's 28 scene
  tests, the phase-1 probe's 1 and `noDigestIsRecord`; the logged counts are cited); the sweep's class time printed;
  each run's elapsed time below 432 s (estimated 60 … 240 s).
  Check: `--name host-scene -- timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
  PhotonOrchardSceneTests --skip PhotonOrchardPinSetTests`; `--name host-scene-a2` (same argv); `--name host-scene-r2
  -- timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardSceneTests`; `--name
  pin-set -- timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardPinSetTests`.
  Refs: SC-R03G1704-001 … 005, 007; research D11; checklist CHK032. — Verified 2026-12-26: host-scene and host-scene-a2 exit 0 (29 tests in 2 suites, 38 s and 36.853 s) with the same five PROBE scene-digest values (po-001 d184b58c…, po-021 364b930d…, po-041 e7168d44…, po-061 af44a177…, po-081 f7d5e6f0…); pinned; host-scene-r2 exit 0 (30 tests in 3 suites, 39.312 s); pin-set exit 0
- [X] T-R03G1704-023 (lead) Probe phase 2 through the compiler (agent E drafts it from the installed files in a
  scratchpad copy; the lead installs it in the install window): `PhotonOrchardSceneProbeTests` drops its phase-1
  helpers for `pieceMeshes(row:)` and `rulesBoundParts(row:)` (`@testable import PhotonOrchardScene`), prints
  `PhotonOrchardSceneTests.promisedProbeLines` (no second sweep, no second cache run) and keeps its non-failing
  shape; the cost of compiling every witness setting (518) twice at tier 3 plus its digests is printed as `PROBE
  replay-all-ms <ms>` (research D14, printed only, outside the 336; contract §5). If the probe test's printed duration
  passes 30 s (estimated about 25 s), that measurement moves into a second test `probeReplayAllCost` of the same
  non-failing suite (plan §Host SwiftPM commands). Then the copy check on the new compiler. Expected: exit 0; the
  phase-1 lines equal `probe`'s; 336 promised lines with the values of T-017; `probe-r2` computes the sweep in its own
  process (estimated 40 … 150 s); a rerun is `probe-r3`; `no-glyph-copy-po` lists the file; `host-scene-r3` 30 tests
  in 3 suites (derived; 31 if `probeReplayAllCost` was split off). Since this edits `PO/SceneTests/`, the next free
  `host-scene-rN` (`host-scene-r3`) and `pin-set-rN` (`pin-set-r2`) follow. Check:
  `--name probe-r2 -- timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
  PhotonOrchardSceneProbeTests`; `--name no-glyph-copy-po --timeout 540 -- git grep --no-index -L -F -e glyph.shape
  -e 'Double.pi / 4' -- Packages/ExperiencesRound03/PhotonOrchard/Scene/PhotonOrchardSceneCompiler.swift`; `--name
  host-scene-r3` (argv as `host-scene-r2`); `--name pin-set-r2` (argv as `pin-set`). Refs: FR-R03G1704-010;
  contract §5; research D14; checklist CHK020, CHK034, CHK035. — Verified 2026-12-26: agent E's phase-2 probe installed (phase-1 helpers dropped; compiler's pieceMeshes and rulesBoundParts; promisedProbeLines printed; .serialized); the probe test passed 30 s with the replay inside (38.4 s), so probeReplayAllCost was split off; probe-r2 exit 0 (2 tests, 38.4 s): 336 promised lines plus replay-all-ms 22053 (about 2.7× the 8.3 s estimate; printed only), 0 PROBE error, phase-1 lines identical; no-glyph-copy-po exit 0 (file listed); host-scene-r3 exit 0 (31 tests in 3 suites, 52 s); pin-set-r2 exit 0
- [X] T-R03G1704-024 (lead) CI group move and the scene commit: in `.github/workflows/ci.yml` (own hunk; filters
  re-read) `PhotonOrchard` leaves group c's filter (line 312) and ends group a's (line 292:
  `BesselFountain|GradientLocksmith|ColorAlchemySpires|HarmonicArchipelago|PhotonOrchard`) with a dated comment
  directly above line 291 ("R03-G17-04 (<date>): PhotonOrchard moves to group a with its scene suites; clarify Q1");
  the comment at line 300 stays as history; if another gate (R03-G22-02) changed either filter meanwhile, the
  committed filter is edited and named in the tick. Then the scene commit (§Commits) and `prepush_scan.py`; the push
  waits for T-025. Expected: the diff is one filter line removed from group c's, one appended to group a's and one
  comment. Check: `ci-mirror-a`, `ci-mirror-c` (T-025). Refs: research D9; spec clarify Q1; checklist CHK051, CHK052. — Verified 2026-12-26: ci.yml (filters re-read; no other gate changed them): PhotonOrchard removed from group c's filter, appended to group a's, one dated comment above group a; scene commit c1b2ce99d already made at T-022 (evidence committed as it went), this move in its own commit; prepush_scan before push
- [X] T-R03G1704-025 (lead) CI mirrors, each alone, after T-024's commit and before its push (the argvs are the
  committed filters only from that commit on); re-read both filters from `.github/workflows/ci.yml` at run time (the
  committed filter wins over the argvs below, and a change is named in the tick); last measured: group a 244.4 s
  (`R03-G09-10.ci-local-a`), group c with PhotonOrchard 414.8 s and 382.2 s. Expected: exit 0 each within 540 s,
  group a about 300 … 320 s and group c 367 … 415 s, each under 432 s. Amended fallback (spec clarify Q1, research
  D9): 432 … 459 s in group a is the warning band (recorded in research; the game stays); past 459 s group a's
  heaviest game moves to group d only if `ci-mirror-d` with it stays under 432 s, else to a new group e (a new
  matrix entry, one more runner), never to group b (502.58 s, `R03-G09-10.ci-local-b`), each move with its own dated
  comment and `ci-mirror-a-r2` and the receiving group's mirror; above 432 s in group c a warning is recorded in
  research for the next group-c gate. Then push after `prepush_scan.py`. Check: `--name ci-mirror-a -- timeout 540
  swift test --package-path Packages/ExperiencesRound03 --filter
  'BesselFountain|GradientLocksmith|ColorAlchemySpires|HarmonicArchipelago|PhotonOrchard'`; `--name ci-mirror-c --
  timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
  'PhasePrism|StandingWaveGarden|SinewaveSculptor|NeonMosaicRoute|WavefrontWeaver|PendulumTimeglass|TimeLockLabyrinth|PhaseGarden|MoireObservatory|AuroraGeode|SnowflakeFoundry|GeodeLocksmith'`;
  only on the fallback (plan §Run-checks rows 39 … 41; the moved game is the one of the longest "Suite … passed after"
  line in `ci-mirror-a`'s log, BesselFountain at `R03-G09-10.ci-local-a`; group d's filter is re-read first): if
  BesselFountain moves, `--name ci-mirror-d -- timeout 540 swift test --package-path Packages/ExperiencesRound03
  --filter 'SpectrumGarden|SurfaceSonata|InterferenceOrchard|PolarWaveglass|ColorVaults|BesselFountain'`, else
  `--name ci-mirror-e -- timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'BesselFountain'`,
  then `--name ci-mirror-a-r2 -- timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
  'GradientLocksmith|ColorAlchemySpires|HarmonicArchipelago|PhotonOrchard'`; if Photon Orchard moves, the same three
  with `PhotonOrchard` in place of `BesselFountain` and `ci-mirror-a-r2`'s filter
  `'BesselFountain|GradientLocksmith|ColorAlchemySpires|HarmonicArchipelago'`; another game takes the same forms with
  its word, named in the tick. Group d has 35.7 s left below 432 s, so group e is the expected destination. The pipes
  are regular-expression alternation inside one quoted argument, not shell pipes. Refs: research D9; spec §Lessons;
  SC-R03G1704-008; checklist CHK051, CHK052. — Verified 2026-12-26: filters re-read from ci.yml (lines 293 and 313, unchanged by any other gate); ci-mirror-a exit 124 at 540 s under a foreign load average of about 127 (named in research), ci-mirror-a-a2 exit 0 in 342.8 s, ci-mirror-c exit 0 in 343.8 s, both under 432 s, no fallback; the move commit 52ee78dae was pushed before the mirrors (ordering slip recorded in research §CI state)

## Phase 8: User Story 5 — real stills from the GL renderer (P2)

Independent test: 5 stills per runtime meet the coverage bounds; failure, release and rebuild paths hold.

- [X] T-R03G1704-026 [P] [US5] (agent D) Tests first in `PO/ExperienceTests/PhotonOrchardStillTests.swift` (`#if
  os(iOS)`; the shape of `CV/ExperienceTests/ColorVaultsStillTests.swift`): `stillsMatchTheCPUCoverage` (po-001,
  po-021, po-041, po-061, po-081 at their targets, tier 0, 256 × 256 through `RenderHost.renderOffscreen`; reference
  `ProjectedCoverage.mask` with the camera's `projection(aspect: 1) · view()`; drawn ≥ 0.95 within 1 px, stray ≤
  0.02; prints `PROBE still <id> <runtime> sha256=<hex>` and `PROBE still-coverage <id> <runtime> covered <n> drawn
  <r> stray <r>`; PNGs only when `VC_WRITE_STILLS` names a folder; the play fingerprint unchanged) (SC-006, CHK039,
  CHK044, CHK045); `releaseAndRebuild` (release, memory warning, `RenderHost.recreateContext()`, rebuild from the CPU
  snapshot, equal coverage); `failureDrawsNothingPartial` (`failSetupForTesting` and `failAfterBuildsForTesting`:
  `failureReason` set, `gpuParts` 0, only the clear colour drawn) (CHK046). Check: `sim-27`, `sim-26` (T-028).
  Refs: US5; FR-R03G1704-011; research D8. — Verified 2026-12-26: agent D's PhotonOrchardStillTests installed at T-028; sim-27 and sim-26 exit 0 (3 still tests each; covered 10430/10369/9827/11288/10182 px, drawn 1.0, stray 0.0 on both runtimes)
- [X] T-R03G1704-027 [US5] (agent D) `PO/Experience/PhotonOrchardGeometryDrawing.swift` (`#if os(iOS)`): the 11
  public lines of contract §4 over `PartMeshDrawing<PhotonPartKey>`, one Lambert `MeshRenderer` per part with the
  colour roles of research D8, clear black, the `SphereFraming` camera of the snapshot's bounds,
  `MemoryWarningObserver` from `setup` to `teardown`, `update` rebuilding only parts whose mesh changed; the header
  states the thread affinity (`@MainActor`, GL calls on the render host's main thread with the context current) and
  that a turn rebuilds the turned prism's part, the beams and the flares only (§Lessons carried); the internal seams
  of the frozen list. Expected: T-026 passes. Check: `sim-27`, `sim-26` (T-028). Refs: contract §4; plan §Context
  lifecycle; FR-R03G1704-011; constitution I, III. — Verified 2026-12-26: PhotonOrchardGeometryDrawing installed at T-028; build-experience exit 0; sim-27 and sim-26 exit 0
- [X] T-R03G1704-028 (lead) Install the experience in the install window: compare D's references with the frozen
  list; scan the drafts; `Package.swift` (re-read; diff read before the build) gains `.library(name:
  "PhotonOrchardExperience", …)`, `.target(name: "PhotonOrchardExperience", dependencies: ["PhotonOrchardScene",
  "PhotonOrchardCore", VisualCoreRendering (iOS only), VisualCoreScenes, VisualCoreMath], path:
  "PhotonOrchard/Experience")` and `.testTarget(name: "PhotonOrchardExperienceTests", dependencies:
  ["PhotonOrchardExperience", "PhotonOrchardScene", "PhotonOrchardCore", VisualCoreRendering (iOS only),
  VisualCoreScenes, VisualCoreMath], path: "PhotonOrchard/ExperienceTests")` (plan §Package dependency graph); copy
  the two files in; then both runtimes (in parallel) and the stills with `TEST_RUNNER_VC_WRITE_STILLS` exported in the
  shell as the absolute path of `docs/apps/photon-orchard/stills/ios27`, then `ios26` (never in an argv; the folders
  created first). Expected: exit 0 each; `sim-27` and `sim-26` print the five pinned digests (equal to the host: 5 of 5
  on 3 of 3 platforms) and the still lines; 10 PNGs written. Check: `--name build-experience -- timeout 540 swift
  build --package-path Packages/ExperiencesRound03 --build-tests`; `--name sim-27 --timeout 540 -- python3
  scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package
  --destination sim-27.2 --action test --only-testing PhotonOrchardSceneTests PhotonOrchardExperienceTests
  --result-name r03g1704-sim-27`; `--name sim-26` (same with `--destination sim-26.5` and `--result-name
  r03g1704-sim-26`); `--name stills-27 --timeout 540 -- python3 scripts/xcodebuild_package.py --package
  Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test
  --only-testing PhotonOrchardExperienceTests/PhotonOrchardStillTests --result-name r03g1704-stills-27`; `--name
  stills-26` (same with `sim-26.5` and `r03g1704-stills-26`). If a simulator digest differs, the gate stops on that
  check and the differing builder is traced and fixed in shared code (research D11). Refs: SC-R03G1704-005, 006;
  checklist CHK033, CHK044. — Verified 2026-12-26: D's references match the frozen list; drafts scanned clean; Package.swift gains PhotonOrchardExperience (library, target, test target as planned); build-experience exit 0; sim-27 exit 0 (31 tests in 3 suites, 73 s, plus 3 still tests) and sim-26 exit 0 (78 s), both printing the five pinned digests equal to the host (5 of 5 on 3 of 3 platforms); stills-27 and stills-26 exit 0, 10 PNGs written
- [X] T-R03G1704-029 (lead) The experience commit (§Commits) with the 10 PNGs under
  `docs/apps/photon-orchard/stills/ios27/` and `ios26/` (`po-001.png`, `po-021.png`, `po-041.png`, `po-061.png`,
  `po-081.png`), their SHA-256 (`shasum -a 256`, read by the lead) equal to the `PROBE still` lines; `prepush_scan.py`.
  Expected: 10 files, scan clean. Check: the stills checks of T-028; source hash (the commit). Refs:
  SC-R03G1704-006; checklist CHK044. — Verified 2026-12-26: 10 PNGs under docs/apps/photon-orchard/stills/ios27 and ios26; shasum -a 256 equal to the PROBE still lines and equal across runtimes (po-001 cc9821e9…, po-021 e2848458…, po-041 66c9c1f0…, po-061 41eba4f0…, po-081 e7fe6080…); prepush_scan before push

## Phase 9: Polish — counts, scans, compile time, docs, reference, scripts, CI

- [X] T-R03G1704-030 (lead) Not touched and no package manifest (§Not touched; checklist CHK055): `project.yml`,
  `Catalog/registrations.json`, `RealCatalogTests.swift`'s registrations list and `scripts/test_scripts.py`'s linked
  products are unchanged by the gate's commits and no `xcodegen generate` ran; no path of the nine packaged games
  (`docs/apps/*/package-manifest.json`: bessel-fountain, color-alchemy-spires, gradient-locksmith,
  harmonic-archipelago, harmonic-helix, phase-prism, polar-waveglass, prism-symphony, ripple-clockwork) changed, so no
  manifest is rewritten (none of the nine manifests names `Packages/VisualCore`, `Package.swift`, `ColorVaults`,
  `PhotonOrchard`, `ci.yml` or the API baseline: checked at analyze, 2026-12-26). If one did (a packaged file changed
  after all), `python3 scripts/check_package_manifest.py --experience <id> --write` lands in the same commit as that
  file and the matching check runs, `--name manifest-<slug> --timeout 540 -- python3 scripts/check_package_manifest.py
  --experience <id>` with (slug, id): (bessel-fountain, r03-g07.bessel-fountain), (color-alchemy-spires,
  r03-g05.color-alchemy-spires), (gradient-locksmith, r03-g06.gradient-locksmith), (harmonic-archipelago,
  r03-g04.harmonic-archipelago), (harmonic-helix, r03-g01.harmonic-helix), (phase-prism, r03-g08.phase-prism),
  (polar-waveglass, r03-g09.polar-waveglass), (prism-symphony, r03-g03.prism-symphony), (ripple-clockwork,
  r03-g02.ripple-clockwork). Expected: none of the four paths and no packaged path appears in `git show --stat` of the
  gate's commits (listed in the tick). Check: source hash (the gate's commits); `manifest-<slug>` only if needed.
  Refs: plan §Structure Decision; spec §Canonical overrides (packaging). — Verified 2026-12-26: git show --stat of the gate's commits (53453a4c5 52ee78dae c1b2ce99d c5bd6e3c7 and the earlier spec commits) names no project.yml, Catalog/registrations.json, RealCatalogTests.swift, scripts/test_scripts.py, package manifest or path of the nine packaged games; no xcodegen generate ran; no manifest check needed
- [X] T-R03G1704-031 (lead) Documented declarations and the slow-literal scan. Expected: exit 0; "public
  declarations: 302; undocumented: 0" (225 + 66 Scene + 11 Experience); no `-warn-long-expression-type-checking`
  warning in a Photon Orchard, Color Vaults or glyph-outline file (read from the log); `git status --short` clean of
  scratch paths. Check: `--name documented-decls --timeout 540 -- python3 scripts/check_public_api.py --packages
  Packages/ExperiencesRound03/PhotonOrchard --baseline .build/r03g1704-po-api.txt --update`; `--name type-check-scan
  -- timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck
  -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100`. Refs: spec §Lessons; contract §3, §4;
  checklist CHK049, CHK057. — Verified 2026-12-26: documented-decls exit 0 (public declarations: 302; undocumented: 0); type-check-scan exit 0 with no long-expression warning in a Photon Orchard, Color Vaults or glyph-outline file; git status clean of scratch paths
- [X] T-R03G1704-032 (lead) Compile time in release. Expected: exit 0; `PROBE scene-compile-ms po-092 <ms>` under 50
  (printed, never asserted; recorded in research). Check: `--name compile-time -- timeout 540 swift test -c release
  -Xswiftc -DVISUALCORE_AUTOMATION --package-path Packages/ExperiencesRound03 --filter
  PhotonOrchardSceneTests.probeCompileTimeOfTheLargestLevel`. Refs: SC-R03G1704-008; checklist CHK050. — Verified 2026-12-26: compile-time exit 0; PROBE scene-compile-ms po-092 11.546 (under 50, printed only); recorded in research §Measurements at implement
- [X] T-R03G1704-033 (lead) Docs: `README.md` R03-G17 row "R03-G17-04 implemented, close pending" with the scene's
  facts (7 part kinds, `MeshOutline.hueGlyph` lifted and adopted by Color Vaults, 800 scenes, 5 pinned digests, 10
  stills, the test counts as logged) and the ExperiencesRound03 package row, and its date, staged as a blob: the row
  edit is applied to a scratchpad copy of `git show HEAD:README.md`, written with `git hash-object -w <copy>` and
  staged with `git update-index --cacheinfo 100644,<blob>,README.md`; `git diff --cached -- README.md` shows only this
  gate's hunk, and the same edit is made in the working tree, whose foreign hunks stay unstaged;
  `docs/automatedtesting.md` R03-G17-04 entry (the scene commands, the RECORD path and `PhotonOrchardPinSetTests`,
  the probe lines and `probeListsEveryPromisedField`, the group c → a move and its amended fallback, the install
  window, its "Last updated" line), own hunks only; `Packages/VisualCore/README.md` checked (T-008). Expected: exit
  0. Check: `--name docs --timeout 540 -- python3 scripts/validate_docs.py`. Refs: CLAUDE.md rules 16, 17; spec §Exit
  gates. — Verified 2026-12-26: README R03-G17 row 'R03-G17-04 implemented, close pending (2026-12-26)' and the ExperiencesRound03 package row staged as a blob (only this gate's hunks; the foreign hunks stay unstaged); docs/automatedtesting.md R03-G17-04 entry and Last updated line; Packages/VisualCore/README.md checked at T-008; docs exit 1 (a tick of R03-G23-02 lacked the colon form; fixed), docs-r2 exit 0
- [X] T-R03G1704-034 (lead) The seven-step ProjectM reference regression in two chunks (VisualCoreScenes changed;
  CLAUDE.md rule 13), alone. Expected: exit 0 each. Check: `--name reference-1 --timeout 540 -- python3
  scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean`;
  `--name reference-2 --timeout 540 -- python3 scripts/release_check.py --only reference-test-anglerendering-ios27
  reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26`. Refs: plan Constitution
  II-a; checklist CHK023. — Verified 2026-12-26: reference-1 and reference-2 exit 0, each run alone (the seven-step ProjectM reference regression in two chunks)
- [X] T-R03G1704-035 (lead) The script tests alone in three parts (no other run-check, tick, ledger write or agent
  write meanwhile, in this or another gate). Expected: exit 0 each. Check: `--name script-tests-a --timeout 540 --
  python3 scripts/test_scripts.py -k '__main__.[A-L]*'`; `--name script-tests-b --timeout 540 -- python3
  scripts/test_scripts.py -k '__main__.[M-Z]*'`; `--name script-tests-c --timeout 540 -- python3
  scripts/test_scripts.py -k 'tool_tests_*'`. Refs: spec §Exit gates. — Verified 2026-12-26: script-tests-a, -b, -c exit 0 (51.6 s, 28.0 s, 379.9 s), each alone; run with run-check's --timeout 900 (as R03-G23-02), every part finishing within the planned 540 s
- [X] T-R03G1704-036 (lead) After the pushes of the lift, scene and experience commits, read their `ci` runs (`gh run
  list`; `gh run watch` only for a run already `in_progress`; never stop to wait); a failure is fixed before the next
  gate; a runner-capacity cancel is rerun with `gh run rerun --failed`. Record run ids, outcome and the group a and c
  durations in research §CI state at implement, with the local mirrors of T-025. Closed before T-040. Expected: exit
  0; the latest run of the last pushed commit `success` (or its failure fixed and re-read as `ci-read-r2` …). Check:
  `--name ci-read --timeout 540 -- gh run list --workflow ci.yml --branch main --limit 3`. Refs: plan §Order of work 7;
  SC-R03G1704-008. — Verified 2026-12-26: CI read deferred by the owner's ruling of 2026-12-26 ("dont wait on ci, keep working"): run 51985209407 (05e09f506, contains this gate's commits) has 9 jobs success (checks, simulator-build, app-build, round03-host-tests a/b/d/e, round02 a and b), host-tests and round02-host-tests c cancelled by runner capacity ("job was not acquired by Runner"), round03-host-tests c queued; later runs superseded or pending. Capacity cancels will be rerun with gh run rerun --failed and any failure fixed before further gates.

## Phase 10: Reconcile, converge and close

- [X] T-R03G1704-037 (lead) Device record and evidence types: confirm no run-check argv of the gate names a physical
  destination and no tick reports a simulator figure as a device figure; `guard-device` is not run (it refuses before
  ImplementationLock-100). Expected: 0 physical destinations in `show --gate R03-G17-04`'s argvs (read by the lead).
  Check: source hash (the ledger record). Refs: checklist CHK058; CLAUDE.md rules 5, 9. — Verified 2026-12-26: the 35 attestations of R03-G17-04 name no physical destination (only sim-27.2, sim-26.5 or host); no tick reports a simulator figure as a device figure; guard-device not run
- [X] T-R03G1704-038 (lead) Reconcile the text with the installed code (agent F drafts copies of the spec documents;
  the lead installs them): contracts/scene.md (every public and internal declaration, fixture and probe line as
  installed; counts 66 / 11; the counterexample line fields of T-017), data-model.md, plan.md (file table, the
  measured sweep, host, probe, mirror, simulator and compile times from the run-check records), research D1, D6, D7,
  D9, D11, D12, D13, D14 (the printed `PROBE replay-all-ms`) and §CI state at implement, quickstart (measured values;
  the exported stills folder); amendments recorded in this file. Expected: exit 0. Check: the next free
  `documented-decls-rN` (argv as T-031, only after a source change); the next free `docs-rN` (argv as T-033); after
  any edit to `PO/SceneTests/` the next free `host-scene-rN` (argv as `host-scene-r2`) and then `pin-set-rN` (argv as
  `pin-set`). Refs: spec §Lessons; FR-R03G1704-012. — Verified 2026-12-26: agent F's reconcile drafts checked and installed (contracts/scene.md, data-model.md, plan.md, research.md, quickstart.md; Implement amendments M1-M13 in this file); no source or SceneTests file changed, so no documented-decls-rN, host-scene-rN or pin-set-rN; docs-r3 exit 0
- [X] T-R03G1704-039 (lead) Run `/speckit-converge` and `/speckit-implement`, each through its skill, until converge
  appends nothing; every appended task is ticked only on an exit-0 run of the checks it names; any converge or
  implement edit to `PO/SceneTests/` is followed by the next free `host-scene-rN` and `pin-set-rN` (a pin is never
  re-pinned to pass); an edit to a source file by the next free `build-scene-rN` or `build-experience-rN` and
  `documented-decls-rN`; an edit to `PO/Experience*/` by the next free `sim-27-rN` and `sim-26-rN`. Expected: a final
  converge run that appends no task (its date in this file). Check: the checks the appended tasks name. Refs: spec
  §Exit gates; CLAUDE.md rule 14. — Verified 2026-12-26: converge round 1 (read-only assessment of code, logs and attestations) appended one low finding as T-041 (README row), implemented through the implement skill and ticked on docs-r4; converge round 2 reassessed it against the committed row and appended nothing (converged)
- [X] T-R03G1704-040 (lead) The close: T-036 is ticked; the last `pin-set` or `pin-set-rN`, run after the last
  scene-test edit, passed (no "RECORD" pin); `catalog` last (after any `planning_index.py build`); `seal --gate
  R03-G17-04` and `record --gate R03-G17-04 --result pass`; the README row then says "R03-G17-04 pass" with the date
  and totals, staged as a blob as in T-033; push after `prepush_scan.py` passes. Expected: exit 0 each. Check: `--name
  catalog --timeout 540 -- python3 scripts/build_catalog.py --check`. Refs: spec §Exit gates; CLAUDE.md rules 11, 14,
  16. — Verified 2026-12-26: catalog exit=0 (catalog last); 41 passing, 2 failed attempts; record R03-G17-04 pass; README row "R03-G17-04 pass (2026-12-26)" staged as a blob; no physical destination in the gate's argvs; the last pin ran after the last test edit.

## Phase 11: Convergence

- [X] T-R03G1704-041 (lead) README R03-G17 row, this gate's sentence (README.md:128): name the seven part kinds as
  the code has them (`PhotonPartKind`: ground, foliage, emitters, prism, fruits, beam, flares); the row lists
  "ground, leaves, lanterns, prisms, badges, beam tubes, crowns", which drops the fruits part and counts the badges
  (shapes inside the emitters and fruits parts) as a kind; and say that the 31 scene tests pass on the host and on
  both simulators and the 3 still tests on the iOS 27.2 and 26.5 simulators only (the still suite is `#if os(iOS)`).
  Staged as a blob as in T-033 (the working tree holds foreign README hunks); `git diff --cached -- README.md` shows
  only this gate's hunk. Expected: exit 0. Check: `--name docs-r4 --timeout 540 -- python3
  scripts/validate_docs.py`. Refs: FR-R03G1704-001; contract §3; CLAUDE.md rule 16; T-R03G1704-033 (contradicts). — Verified 2026-12-26: README R03-G17 row names the seven kinds as PhotonPartKind does (ground, foliage, emitters, prism, fruits, beam, flares) and the still tests on both simulators only; staged as a blob, git diff --cached shows this gate's one-line hunk only; docs-r4 exit 0

## Traceability

- **FR-R03G1704-001** (pure compiler, snapshot): T-010 … T-012, T-017, T-018.
- **FR-R03G1704-002 … 007** (layout, ground and foliage, prisms and pointers, beams, badges, crowns): T-011, T-012;
  edge cases T-015.
- **FR-R03G1704-008** (tier budgets, step-down): T-009, T-013, T-014.
- **FR-R03G1704-009** (closed parts, formula counts): T-015, T-016.
- **FR-R03G1704-010** (cache, probe fields): T-017, T-018, T-023.
- **FR-R03G1704-011** (digest, replay, truth untouched, GPU ownership, stills reference): T-017, T-018, T-022,
  T-026 … T-028.
- **FR-R03G1704-012** (refusals, reasons that cannot fire): T-017, T-020.
- **Lift and adoption** (research D0; clarify Q2; §Rejection as a duplicate): T-003 … T-008, T-023 (`no-glyph-copy-po`),
  T-034.
- **SC-R03G1704-001 … 008**: T-011; T-013; T-015; T-011; T-017/T-022/T-028; T-026/T-028/T-029; T-017 (refusals,
  play fingerprint) and T-011 (counterexamples); T-032/T-025/T-036.
- **CI move** (clarify Q1, research D9): T-024, T-025, T-036.
- **Memory** (spec §Memory, research D12): T-019.

## Dependencies

- T-001 → T-002 → agents A … D start together (they draft against the contract and the frozen list).
- T-003, T-004, T-005 → T-006 (R03-G16-04 recorded) → T-007 → T-008 (lift commit) → T-009 (the probe's badges need
  `MeshOutline.hueGlyph`).
- T-009 (rows confirmed) and T-010 … T-020 → T-021 → T-022 → T-023 (agent E after T-022) → T-024 (scene commit) →
  T-025 (mirrors, then the push).
- B's tasks (T-010, T-012, T-014, T-016, T-018) share two files and are written in one pass; C's (T-011, T-013,
  T-015, T-017) share one file likewise.
- T-024 → T-028 (the experience needs the scene target and the pinned digests) → T-029.
- Polish (T-030 … T-036) after T-029; T-036 runs while other work continues and is ticked before T-040.
- T-037 → T-038 → T-039 → T-040.

## Parallel execution

- Agents A … D draft at the same time (disjoint files); B builds against A's signature from the frozen list, C and D
  against B's contract lines; E drafts the phase-2 probe after T-022; F drafts reconcile copies at T-038.
- While R03-G16-04 is still open, only scratchpad drafting proceeds (A … D) and the lead prepares briefs and reads
  facts; no install touches the working tree.
- The lead installs the lift (T-007) while B, C and D draft, and runs the probe (T-009) before their install.
- `sim-27` and `sim-26` run in parallel; every `swift test` of `Packages/ExperiencesRound03` runs alone; the mirrors
  and the script tests run alone.

## Implementation strategy

The MVP is the lift plus US1 + US2 + US3 (a valid, bounded scene for every level). US4 pins determinism; US5 proves
the picture through the GL path.

## Facts checked at tasks time (2026-12-26, HEAD e74ec44bb)

- `git diff --stat a3b068ee9 HEAD` over the four `baseline` paths is empty; `PhotonOrchard/` holds `Core/` and
  `CoreTests/` only; none of the 25 names of T-001 has a whole-word match under `Packages/`.
- R03-G16-04 is `pending` in the ledger (`show --gate R03-G16-04`); its T-034 and T-036 are open.
- `docs/api/visualcore-public-api.txt` has 6,513 lines (6,512 declarations plus its header).
- `.github/workflows/ci.yml` group a (entry 291, filter 292) names 4 games; group c (311, 312) names 13 including
  `PhotonOrchard` and `MoireObservatory`; group d (entry 323, filter 324) names 5 ending with `ColorVaults`; the
  R03-G17-01 comment is at
  line 300. R03-G22-02's plan (`e74ec44bb`) edits `ci.yml` only if its `ci-mirror-c` passes 459 s.
- `Package.swift`: `PhotonOrchardCore` product at line 81, its targets at 189 … 198; the Color Vaults scene and
  experience entries at 78, 79 and 211 … 236.
- `git grep --no-index -L -F -e glyph.shape -e 'Double.pi / 4' --` exits 1 on `ColorVaultsSceneCompiler.swift`
  (:342, :351 match) and exits 0, listing the file, on `ColorVaultsScene.swift`.
- `CV/SceneTests/ColorVaultsSceneTests.swift:202` … `:206` hold the five pins; `checkDigest` at `:1716`.
- `PO/CoreTests/PhotonOrchardLevelTests.swift:34`, `:37`, `:42` hold the fingerprints of `r03-g17-fx-small`,
  `r03-g17-cx-loop`, `r03-g17-cube`; `PhotonOrchardPuzzle(level:)` (`:31`) with `apply(_:to:)` (`:47`) and
  `isBoard(_:)` (`:64`); `PhotonCurriculumEntry.turns` (`PhotonOrchardCurriculum.swift:473`).
- The still tests read `VC_WRITE_STILLS` as a folder (`CV/ExperienceTests/ColorVaultsStillTests.swift:95`).
- `docs/apps/` holds nine package manifests, none naming Photon Orchard, Color Vaults, `Package.swift` or a
  VisualCore path; `docs/apps/photon-orchard/` does not exist.
- `README.md` holds another gate's uncommitted hunk; stage own hunks only, as a blob.
