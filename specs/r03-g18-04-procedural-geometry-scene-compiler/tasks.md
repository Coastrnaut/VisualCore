# Tasks: R03-G18-04 — Wavefront Weaver: procedural geometry scene compiler

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/scene.md](contracts/scene.md), [quickstart.md](quickstart.md), [checklists/scene.md](checklists/scene.md)

**Format**: `T-R03G1804-### [P?] [US?] (owner) Description` — `[P]` runs in parallel (different files, no open
dependency); `[USn]` names the user story of spec.md; the owner is the lead or agent A … F (§Ownership below).

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G18-04 --name <check> [--timeout S] --
  <argv>`, with an argument list only (no `bash -c`, no `python3 -c`, no pipe, no redirection, no inline script:
  run-check refuses them), relative paths only (never an absolute or scratchpad path in an argv) and a new name for
  every run. The names and argvs of the 41 planned checks are plan.md §Run-checks rows 1 … 41, written out in full in
  the task that runs each (row 40 as nine checks `manifest-none-<slug>`, T-033); the fallback-only rows 42 … 44
  (`ci-mirror-d`, `ci-mirror-e`, `ci-mirror-c-r2`) are written out in T-028 and the conditional row 45
  (`manifest-<slug>`) in T-033; the `host-scene-rN` / `pin-set-rN` reruns after a scene-test edit are named in their
  tasks. A planned name never takes a `-rN` suffix except: a rerun after a failure or a change takes the next free
  `-rN` of its stem, with two exceptions where `-r2` is a planned run: the RECORD runs are `host-scene`,
  `host-scene-a2`, then `host-scene-a3`, `-a4` … for each RECORD run that failed or whose digests disagree (never
  `-r2`, the planned run with the pins; its reruns are `host-scene-r3` …), and the phase-1 probe's reruns are
  `probe-a2`, `probe-a3` … (`probe-r2` is the planned phase-2 run; its reruns are `probe-r3` …). Every run stays under
  540 s: an argv that starts with `timeout 540` carries its own limit; every other check (`xcodebuild_package.py`,
  `release_check.py`, the Python checkers, `git`, `gh`) runs with run-check's `--timeout 540` (its default is 600 s;
  `xcodebuild_package.py` has no `--max-seconds`), except `script-tests-a/b/c`, which take `--timeout 900` (plan
  §Run-checks). After a run that timed out, `pgrep -fl xcodebuild` is read before anything else starts. A host run
  that nears 432 s is split by suite (plan §Host SwiftPM commands: `host-scene*` with `--skip
  'WavefrontWeaverPinSetTests|WavefrontWeaverSceneProbeTests'`, the probe then only as `probe-r2`), never by shortening
  a test. Elapsed times are read from the run-check records, not from the test log. Each task names its checks after
  "Check:".
- **Ticks:** a task is ticked only on a run-check whose recorded `exit=` reads 0, read before the tick (never chained
  after a run-check unread); an agent's report is never evidence. The tick line cites the date, the check name and
  `exit=0`, and copies every count as the log prints it ("Test run with N tests in M suites", "public declarations:
  N; undocumented: M", a `PROBE` line). A check that failed keeps its record and is named in the tick with the fix;
  the cited run is the first exit-0 run after the fix. No run-check, tick or ledger write while the script tests of
  this or another gate run.
- **Commits:** commit after each task with explicit paths (never `git commit -a`; `tick_task` is given the task's
  paths) and no trailers. The code commits, in this order:
  - **The lift commit** (T-003 … T-006): `LatticeLayout.swift`, `LatticeLayoutTests.swift`, the three lines of
    `docs/api/visualcore-public-api.txt`, the `Packages/VisualCore/README.md` sentence and the ticks, together (lesson
    "API baseline with the source push"); it is pushed with its baseline lines, never before them.
  - **The forwarding commit** (T-007 … T-009): `PO/Scene/PhotonOrchardSceneCompiler.swift`, the README clause naming
    the forwarding and the ticks; made only after `g1704-recorded` exits 0 (T-008). If it already exits 0 when the lift
    is installed, the forwarding joins the lift commit (plan §Order of work 2) and the tick says so. Photon Orchard has
    no package manifest, so none is rewritten.
  - **The scene commit** (T-010 … T-027; the phase-1 probe has no commit of its own, as R03-G17-04's `c1b2ce99d`):
    `Package.swift` (the test target, then the scene target and product), the two scene sources, the scene tests
    with the five pins, the probe (phase 1 installed at T-011, phase 2 at T-026) and the ticks; made only after
    `host-scene-r2`, `pin-set`, `probe-r2`, `host-scene-r3`, `pin-set-r2` and `no-layout-copy-ww`, so no pushed
    commit holds "RECORD" (research D11); pushed only after T-028's `ci-mirror-c` on the committed tree (plan §Order of
    work 4; R03-G17-04 pushed first, an ordering slip).
  - **The experience commit** (T-029 … T-032): `Package.swift` (experience targets), the drawing, the still tests,
    the 10 PNGs, the two `SHA256SUMS` and the ticks.
  - Push in batches (every gate or about 30 minutes) after `python3 scripts/prepush_scan.py` passes and no `ci` run of
    this branch is queued.
- **Shared files:** `README.md`, `docs/automatedtesting.md`, `.github/workflows/ci.yml`, `Package.swift`,
  `docs/api/visualcore-public-api.txt` and `Packages/VisualCore/README.md` may hold other gates' committed changes or
  uncommitted hunks (at tasks time `README.md` and `specs/r03-g16-05-…/tasks.md` are modified in the working tree by
  other gates; R03-G16-05, R03-G23-02, R03-G24-02 and R03-G25-02 are open). Each is re-read at the install that touches
  it. Before a stage, read `git diff -- <file>` and stage only this gate's hunks (`git diff -U0 -- <file>` cut to the
  own hunks, then `git apply --cached --unidiff-zero`); `README.md` is staged only as a blob (T-036, T-043): never
  `git add README.md`. `.build/` and `.build-typecheck/` are git-ignored and never staged.
- **Install windows** (spec §Lessons; plan §Order of work 1): an install is made only while `pgrep -fl
  'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing and no other gate's chain or script-test run is
  in progress; the check is repeated before each install. Every build of `Packages/ExperiencesRound03` compiles
  VisualCoreScenes, so the lift (T-005) is installed alone in its own window, and nothing is edited in the working
  tree while a run compiles it; agents draft in scratchpad copies. **The Photon Orchard forwarding is installed only
  after R03-G17-04 is recorded** (its T-036 and T-040 are open at tasks time; `g1704-recorded`, T-008), so no two
  gates edit `PhotonOrchard/` at once; the scene work (T-010 … T-032) does not wait for it, since the scene needs only
  `LatticeLayout`. From the forwarding's install until its commit no other gate's group-a mirror runs (R03-G24-02's and
  R03-G25-02's `ci-mirror-a` argvs name `PhotonOrchard` and would compile the uncommitted forwarding); from T-011's
  install (the probe and its test target enter the working tree) until T-028's `ci-mirror-c`, and from T-031's
  install until T-032's commit, no other gate's group-c mirror runs (R03-G23-02's `ci-mirror-c` names
  `WavefrontWeaver` and would run this gate's uncommitted suites); from T-005's install until T-006's commit no other
  gate's run of `Packages/VisualCore` or `Packages/ExperiencesRound03` starts (each compiles VisualCoreScenes). At each
  install the lead re-reads the
  `ci.yml` group filters (group a `:295` / `:296`, group c `:315` / `:316`, group d `:327` / `:328` at `4fd27f5d4`),
  the API baseline's declaration count (6,516 at `4fd27f5d4`) and the README's R03-G18 row (`:129`); a changed value
  replaces the one written here and is named in the tick.
- **Ownership** (plan §Parallel work and ownership; one writer per file; at most six agents at once, A, B, C, D, E1,
  F; E follows E1; agents never build, run `swift test`, commit or push):
  - Lead: `Packages/ExperiencesRound03/Package.swift`, the installed Photon Orchard forwarding
    (`PO/Scene/PhotonOrchardSceneCompiler.swift`), `WW/SceneTests/WavefrontWeaverSceneProbeTests.swift` after each
    install, `.github/workflows/ci.yml` (only on the CI fallback), `docs/api/visualcore-public-api.txt`, the stills
    and `SHA256SUMS` under `docs/apps/wavefront-weaver/stills/`, `README.md`, `Packages/VisualCore/README.md`,
    `docs/automatedtesting.md`, the spec documents, the five digest pins (one dictionary of C's file, after
    installation), every install, run, pin, tick and commit.
  - Agent A: `VCS/LatticeLayout.swift`, `VCT/LatticeLayoutTests.swift`, the forwarding draft (a scratchpad copy of
    `PO/Scene/PhotonOrchardSceneCompiler.swift`).
  - Agent B: `WW/Scene/WavefrontWeaverScene.swift`, `WW/Scene/WavefrontWeaverSceneCompiler.swift`.
  - Agent C: `WW/SceneTests/WavefrontWeaverSceneTests.swift` (suites `WavefrontWeaverSceneTests` and
    `WavefrontWeaverPinSetTests`, the fixtures enum `WavefrontSceneFixtures`, `WavefrontSweepRow`, the shared sweep
    and the shared probe-line list).
  - Agent D: `WW/Experience/WavefrontWeaverGeometryDrawing.swift`, `WW/ExperienceTests/WavefrontWeaverStillTests.swift`.
  - Agent E1: phase 1 of `WW/SceneTests/WavefrontWeaverSceneProbeTests.swift` (scratchpad draft, T-010).
  - Agent E (after T-025): the phase-2 draft of the same file in a scratchpad copy of the installed file (T-026).
  - Agent F: none (read only): compares B's, C's and D's drafts with the frozen name list and the contract before each
    install (T-023, T-031) and reports mismatches; the lead fixes them in place.
  - An agent's ownership ends at installation; afterwards the lead edits the file.
- **Frozen name list** (T-002; the contract was compiled at plan, so the list is the compiled one): before the agents
  start, the lead hands each the same list, each name with `static let` / `static func` / `init` / member, argument
  labels, `throws(…)`, optionality and return type:
  - contract §1: `LatticeLayout.cellCentre(_ cell: GridPoint, size: GridPoint, lift: Double) -> Vec3` and
    `LatticeLayout.bed(size: GridPoint, margin: Double, thickness: Double) throws(MeshError) -> Mesh`;
  - contract §2: Photon Orchard's `cellCentre(_ level: PhotonOrchardLevel, _ cell: GridPoint) -> Vec3` and the
    internal `groundMesh(size: GridPoint) throws(MeshError) -> Mesh`, signatures unchanged;
  - contract §3: every line of `WavefrontWeaverScene.swift` and `WavefrontWeaverSceneCompiler.swift` (59 entries), and
    the internal `WavefrontWeaverSceneCompiler.compile(_:state:tier:budget: FamilyBudget)
    throws(WavefrontWeaverSceneError) -> WavefrontSceneSnapshot`, `WavefrontSceneCache.init(level:partCap: Int)`,
    `snapshot(state:tier:budget:)`, `validate`, `boardReason`, `crestShell(size:waveNumber:cell:phase:) ->
    WavefrontCrestShell`, `slicePoints(extent:reach:)`, `worldOffset`, `shellsMesh(_:centre:)`,
    `facetSlab(_:normal:)`, `sourceMesh`, `rocksMesh`, `marksMesh`, `nodesMesh`, `role(_:)`, `closedMesh`,
    `cacheFailure`, `pieceMeshes(row: Int) throws(WavefrontWeaverSceneError) -> [(name: String, mesh: Mesh)]` (the 12
    pieces of the probe's `PROBE piece` line in its field order: ground, rock, target-ring, forbidden-frame,
    movable-body, anchored-body, oscillator, tunable-hand, locked-hand, node-bead, facet-3, facet-6),
    `rulesBoundParts(row: Int) throws(WavefrontWeaverSceneError) -> [WavefrontScenePart]` (12 parts, records "bound"),
    `WavefrontSceneSnapshot.recordsText: String` and the values `WavefrontFacet`, `WavefrontCrestShell`,
    `WavefrontSceneRecords`, `WavefrontLevelMeshes`, `WavefrontSceneText`;
  - contract §4: the 11 drawing lines and the internal `WavefrontPartKey` {kind, index}, `failSetupForTesting: Bool`
    and `failAfterBuildsForTesting: Int?` (under `#if DEBUG || VISUALCORE_AUTOMATION`, as Photon Orchard's, R03-G17-04
    implement amendment M6) and `partBuilds: Int`;
  - C's test API used by the probe and D's stills (contract §6): `WavefrontSceneFixtures.fxSmall()`, `cxCoherence()`,
    `cube()` (each `static func … throws(WavefrontWeaverError) -> WavefrontWeaverLevel`), `cubeTwin()` (the same
    signature: the cube with `certifiedImpossible: false`, for `impossibleLevelDigestsApart`), the three fingerprints,
    `cubeRocks`, `cubeTargets`, `cubeForbidden`, `fxSmallSolution: WeaveState` (`[[0, 0, 1], [2, 2, 0]]`, phases `[4,
    0]`) and `fxSmallWitness: [WeaveMove]`; `WavefrontWeaverSceneTests.pinnedDigests: [String: String]` (keys
    `ww-001`, `ww-021`, `ww-041`, `ww-061`, `ww-081`), `pinnedIndices: [Int]` (`[0, 20, 40, 60, 80]`), `loaded`,
    `witnesses: [[WeaveState]]` (515 states), `sweep: [WavefrontSweepRow]` (computed once per process) and its fields
    (contract §6; no meshes kept), `promisedProbeLines: [String]` (the 340 phase-2 lines of contract §5, computed once
    per process), `milliseconds(_:)`, `checkDigest(_:_:)`;
  - the Core call forms used: `WavefrontWeaverCurriculum.load() throws(WeaveCurriculumError)`, `.entries`,
    `WeaveCurriculumEntry.level`, `.target`, `.moves: [WeaveMove]`; `WavefrontWeaverLevel.startState`,
    `.latticeSize`, `.waveNumber`, `.cells`, `.cellIndex`, `.isRock`, `.fingerprint`, `.certifiedImpossible`;
    `WeaveState(positions:phases:)`, `.positions`, `.phases`; `WavefrontWeaverField.readout(_:_:) ->
    WavefrontReadout` (`.cells`, `.targets`, `.forbidden`, `.nodes`), `judge(_:_:)`, `physicalJudge(_:_:)`,
    `applied(_:_:_:) -> WeaveState?`, `readoutHash(_:_:)`; `WeaveJudgement.canonicalText`;
    `WavefrontWeaverPuzzle(level:)`, `.isBoard(_:) -> Bool`; `WavefrontWeaverPlay(level:)`, `.fingerprint`;
    the shared helpers adopted at analyze: `ConvexHull2D.hull(_ points: [Vec2]) -> [Vec2]` (VisualCoreScenes) and
    `CurriculumText.joined(_ values: [Int]) -> String` (VisualCoreSimulation);
    `WeaveMove.move(source:axis:)`, `.turn(_:)`.
  - `pinnedDigests`, `pinnedIndices` and `probeCompileTimeOfTheLargestLevel` never read `sweep` or
    `promisedProbeLines`. T-005, T-011, T-024 and T-031 compare every cross-agent reference with this list before the
    first build; a mismatch is fixed in place and listed in the tick.
- **Fixtures (deterministic; no random source, clock or floating point in any assertion but the 1e-9 position tolerance
  and the printed compile time):** the stored curriculum (`WavefrontWeaverCurriculum.load()`, file SHA-256 `650dd09b…`,
  catalog digest `83abe769…` pinned in R03-G18-03) at the 100 starts, targets and witness states (515 states, 415 steps:
  285 moves, 130 turns); the literal levels `r03-g18-fx-small`, `r03-g18-cx-coherence` and `r03-g18-cube` (certified
  impossible; every object maximum) copied from `WavefrontWeaverTestFixtures.swift` (:62, :82, :131 … :150), each with
  its fingerprint pinned to R03-G18-01's (`WW/CoreTests/WavefrontWeaverLevelTests.swift:34`, `:36`, `:42`), and
  `cubeTwin()` (`certifiedImpossible: false`); fx-small's solution (fixtures :69) and 4-step witness
  (`WavefrontWeaverReplayTests.swift:146`) as literals; the rules bound (12 synthetic parts of `rulesBoundParts(row:)`,
  not a level); synthetic small budgets (3,500 and 2,000 vertices) for the step-down; the synthetic cases of contract
  §1. Expected values are the g1804 model's (`.autonomy/private/lead-scripts/g1804`, `python3 run_all.py`, prediction
  digest `6f10fdb8413fce89bea67a197a7d2d40226236885ba82baf9e4ccb7d15bfee3d`; `derive.py`, derived digest
  `d3f26ce3fe2fde8d179005bdf43c5083f76dc45f99a6633da1c01aae3fb96c27`, for the full 64-hex records digests). A value that
  differs is traced to its cause in the model or the code and recorded in research (a dated amendment), never re-pinned
  to the Swift output.
- **RECORD rule** (plan rows 15 … 18, research D11): the five scene digests are the only new pins. While a value of
  `pinnedDigests` is "RECORD", `digestsArePinned` prints `PROBE scene-digest <id> <hex>` and passes through the
  non-failing `checkDigest`; `WavefrontWeaverPinSetTests.noDigestIsRecord` fails while any value is "RECORD" and is
  skipped by the pair (`--skip WavefrontWeaverPinSetTests`). The pair is the first two exit-0 host runs on the same
  tree whose printed digests are equal, read with the exact pattern `^PROBE scene-digest ww-0[02468]1 [0-9a-f]{64}$`
  (five lines per log); the lead then writes the five values and `host-scene-r2` must pass with them, then `pin-set`.
  After any later edit to `WW/SceneTests/` (the phase-2 probe, converge, implement or reconcile, a header or comment
  included) the next free `host-scene-rN` and `pin-set-rN` run before the seal. The gate is never sealed with
  "RECORD". The scene-test header and the `pinnedDigests` doc describe the rule neutrally from the first draft ("the
  values printed by two agreeing host runs"), so no comment needs a rewrite after pinning. The research D11 scratch
  values (`682663d0…` …) are a cross-check for agent C only, never written as pins.
- **Paths:** `WW` is `Packages/ExperiencesRound03/WavefrontWeaver`, `PO` is `Packages/ExperiencesRound03/PhotonOrchard`,
  `VCS` is `Packages/VisualCore/Sources/VisualCoreScenes`, `VCT` is `Packages/VisualCore/Tests/VisualCoreScenesTests`.
- **Test time:** the 800-scene sweep and `promisedProbeLines` are computed once per process (`static let`) and shared
  by the scene suite and the phase-2 probe; `--filter WavefrontWeaverSceneTests` selects the whole test target (scene
  suite, probe and, unless skipped, `WavefrontWeaverPinSetTests`), so every `host-scene*` run also runs the probe
  (plan §Host SwiftPM commands: sweep 12 … 22 s (scratch 14.5 s), `host-scene*` 40 … 120 s with the build, `probe-r2`
  30 … 90 s, `po-unchanged` about 61 s; R03-G17-04 measured `host-scene` 38.1 s, `host-scene-r3` 60.4 s, `pin-set` 8.1
  s, `probe-r2` 52.9 s, `build-experience` 123.0 s); each test stays under 30 s on the host (spec §Lessons) and its
  time is printed, never asserted (CI runners are about 3× slower); no soak, endurance or long replay run. The scene
  suite's first reader of `sweep` takes about 15 … 22 s and the phase-2 probe test about 20 … 30 s; a scene-suite test
  above 30 s by the wait for `sweep` is recorded in research; a probe test above 30 s splits off `probeReplayAllCost`
  (T-026). Test counts in the Expected lines are derived from the planned test lists and re-measured at install: the
  log's count is cited, and a different count with exit 0 is explained in the tick (a test added or split), never a
  reason to edit a test. Test runs go in their own call (`run_in_background` when long), never with a trailing `&`; no
  two `swift test` runs of one package overlap; `sim-27` and `sim-26` may run in parallel (separate DerivedData per
  destination; sequential rule in T-031); no system accessibility audit (`VC_RUN_AUDITS` unset).
- **Rules for every file:** Swift 6 strict concurrency, `Sendable` values (`WavefrontSceneCache` alone a
  non-`Sendable` final class over the non-`Sendable` `MeshCache`, owned by one actor); `///` docs with range, cost and
  determinism on every public and internal declaration; a plain `catch` (never `catch let … as T`) around typed-throws
  calls; loops, not nested closure literals, for test tables; typed `Double` locals in arithmetic expectations; seams
  internal, no test kit in a library target (`#if DEBUG || VISUALCORE_AUTOMATION` where a seam must exist); no
  e-mail- or UUID-shaped literal, absolute path or denylisted ProjectM name; no `Dictionary` or `Set` iteration order
  in a record, digest or part order (spec §Nonfunctional guardrails); the facet decision in integers only, never a
  float tolerance (spec A2, research D4); no private copy of the layout (`size.x - 1) / 2`, `size.y - 1) / 2`) or of
  `Mesh.flatPrism` in Wavefront Weaver's compiler, and no private convex hull or integer-list joiner (the shared
  `ConvexHull2D.hull` and `CurriculumText.joined`; research D0); lines at most 120 characters; LF.
- **Device and owner items:** none, and no `[device]` or `[owner]` task: the archived prompt's device assertions are
  overridden (ADR-0009, Auto-Creator.md §21: physical-device testing happens only after ImplementationLock-100) and
  this gate has no owner-only step (no signing, account, purchase or agreement). This note is the gate's device record
  (plan §Host SwiftPM commands): frame time and memory of ww-084's target on D1 → D2 → D3 belong to the device
  campaign and wait for `python3 scripts/migration_ledger.py guard-device`; no argv here names a physical destination
  and no simulator figure is reported as a device figure (T-040).
- **Not touched at this gate** (plan §Structure Decision; checklist CHK026, CHK059): no presenter and no probes
  declaration (R03-G18-10); `project.yml`, `Catalog/registrations.json`, the registrations list of
  `Packages/VisualCore/Tests/VisualCoreExperienceTests/RealCatalogTests.swift`, the linked products of
  `scripts/test_scripts.py`, `WW/Core` and `WW/CoreTests`: Wavefront Weaver is registered and linked at R03-G18-10 /
  X-R03-G18, so no `xcodegen generate` runs. Neither Wavefront Weaver nor Photon Orchard has a package manifest
  (`docs/apps/` holds nine manifests, none naming `PhotonOrchard`, `VisualCoreScenes` or `WavefrontWeaver`).
  `.github/workflows/ci.yml` changes only on the CI fallback (T-028).

## Lessons carried (applied up front)

- **Contract compiled before the agents** (spec §Lessons): done at plan (scratch copy; plan §Summary); the frozen name
  list is the compiled one, and B and C may start from the plan step's scratch draft, but the installed files are
  theirs and are retested (plan §Parallel work).
- **Cross-agent names before the build** (R03-G18-03 T-021, R03-G16-04 T-002): the frozen name list, compared at each
  install by agent F (read only) and the lead; the shared probe-line list has one owner (C) and one computation.
- **Exact argvs** (R03-G18-03 T-022, R03-G20-02 T-032): every argv is plan.md's or written out in the task; no `<…>`
  placeholder is left at implement (the `manifest-none-<slug>` and `manifest-<slug>` forms are written out per slug in
  T-033; a re-read filter that differs replaces its argv and is named in the tick); argument lists only; a line-range
  check uses `scripts/compare_line_range.py`; a "no copy left" check is `git grep --no-index -L`, one file per check;
  a "no RECORD left" check is a test suite (`WavefrontWeaverPinSetTests`), never `bash -c`.
- **Predict from the committed code** (R03-G16-04 M1): the phase-1 probe re-measures the model's pieces and the rules
  bound from the Swift builders before the compiler exists.
- **The probe prints what it promises** (R03-G17-04 T-023): every FR-R03G1804-010 line on every phase-2 run;
  `probeListsEveryPromisedField` fails on a missing line; the phase-1 inline helpers are replaced by the compiler's
  internal builders in phase 2 with the phase-1 lines unchanged; line ownership as contract §5.
- **Every reason that cannot fire is asserted** (R03-G17-04 T-020): the fourteen rows of research D13, each with its
  named test (mapped at T-022).
- **The replay subset is the spec's from the start** (R03-G16-04 C1): every task text says "the 29-state subset"
  (spec §Replay strategy, SC-R03G1804-005, research D14), never "every witness"; the other 491 states are bounded by
  the arithmetic of research D14, and the probe's cache run covers every witness.
- **Headers say what a step rebuilds** (R03-G16-04 C2): the drawing's and the compiler's headers name the stepped
  source's part, its shells part and the nodes part as the parts a step may rebuild; ground, rocks and marks depend on
  the level and detail row only.
- **Package.swift read before the build** (R03-G16-04 T-025): the lead reads `git diff --
  Packages/ExperiencesRound03/Package.swift` before each `build-*` and `probe`.
- **Stills folder exported, never in an argv** (R03-G17-04 A1): `TEST_RUNNER_VC_WRITE_STILLS` names the folder
  (`docs/apps/wavefront-weaver/stills/ios27`, then `ios26`, as an absolute path exported in the shell); `SHA256SUMS`
  is written by hand in each folder (`shasum -a 256` run inside it; a redirection is never an argv; R03-G16-05).
- **compile-time** carries `-Xswiftc -DVISUALCORE_AUTOMATION` (R03-G10-04 T-022).
- **Counts as logs:** copied from the log, never recounted.
- **README facts named as the code names them** (R03-G17-04 convergence round 1, commit b230723e5): the row is
  written from the installed `WavefrontPartKind` raw values, suite names and `LatticeLayout.cellCentre(_:size:lift:)`,
  copied; the still tests are named as simulator-only. It says "R03-G18-04 implemented, close pending" until `record`
  (T-036), then "R03-G18-04 pass" (T-043); each time staged as a blob with only this gate's hunk.
- **Mirror before the push** (R03-G17-04 M10: its move commit was pushed before the mirrors): T-028 runs
  `ci-mirror-c` on the committed scene tree and only then pushes.
- **CI:** loops, not nested literals; no `catch let … as`; no wall-clock assertion; pushes batched; never `gh run
  watch` on a queued run; never stop to wait for CI; the `ci-read` task is closed before the close (R03-G17-04 left
  its T-036 open at its converge).

## Phase 1: Setup

- [X] T-R03G1804-001 (lead) Baselines. Re-read before any install: Wavefront Weaver's public-declaration count (222, 0
  undocumented); `docs/api/visualcore-public-api.txt` (6,517 file lines: a one-line header plus 6,516 declaration
  lines at `4fd27f5d4`); `PO/Scene/PhotonOrchardSceneCompiler.swift` `cellCentre` at `:147` … `:151` and `groundMesh`
  at `:416` … `:421` (the three patterns of `no-layout-copy-po` at `:149`, `:150`, `:417`, `:418`, so it exits 1
  before the forwarding: read once by hand, not a run-check), constants `:66` … `:72`; Photon Orchard's pins at
  `PO/SceneTests/PhotonOrchardSceneTests.swift:243` … `:247`; `ci.yml` group a `:295` / `:296` (8 games), group c
  `:315` / `:316` (9 games with `WavefrontWeaver`), group d `:327` / `:328` (5 games); `Package.swift`
  `WavefrontWeaverCore` product at `:86` and targets at `:181` … `:190`, Photon Orchard's scene and experience entries
  at `:83`, `:84`, `:203` … `:229`; `Packages/VisualCore/README.md` `MeshOutline.hueGlyph` paragraph at `:831` …
  `:833`; README R03-G18 row at `:129`; R03-G17-04 `pending` in the ledger; and that none of the 17 new type names of
  the contract (`LatticeLayout`, `WavefrontPartKind`, `WavefrontColorRole`, `WavefrontSourceRecord`,
  `WavefrontShellRecord`, `WavefrontScenePart`, `WavefrontSceneDetail`, `WavefrontWeaverSceneError`,
  `WavefrontSceneSnapshot`, `WavefrontWeaverSceneCompiler`, `WavefrontSceneCache`, `WavefrontWeaverGeometryDrawing`,
  `WavefrontPartKey`, `WavefrontFacet`, `WavefrontCrestShell`, `WavefrontSceneFixtures`, `WavefrontSweepRow`) and none
  of the suite names `LatticeLayoutTests`, `WavefrontWeaverSceneTests`, `WavefrontWeaverPinSetTests`,
  `WavefrontWeaverSceneProbeTests`, `WavefrontWeaverStillTests` has a whole-word match under `Packages/` (`git grep
  -lw`). Base rule (plan §Run-checks): just before the run the lead reads `git log -1 --format=%h 4af6bec4e..HEAD --`
  with the four paths below; if it prints a commit (for example R03-G17-04's close under `PhotonOrchard/`), that commit
  replaces `4af6bec4e` in the argvs of `baseline` and `po-pins` (T-008) and is named in the tick.
  Expected: exit 0 and an empty stat each; "public declarations: 222; undocumented: 0"; no match. Check: `--name
  baseline --timeout 540 -- git diff --exit-code --stat 4af6bec4e -- Packages/ExperiencesRound03/WavefrontWeaver
  Packages/ExperiencesRound03/PhotonOrchard Packages/VisualCore/Sources/VisualCoreScenes
  Packages/VisualCore/Tests/VisualCoreScenesTests`; `--name documented-decls-before --timeout 540 -- python3
  scripts/check_public_api.py --packages Packages/ExperiencesRound03/WavefrontWeaver --baseline
  .build/r03g1804-ww-api-before.txt --update`; `--name ww-core-unchanged --timeout 540 -- git diff --exit-code --stat
  4af6bec4e -- Packages/ExperiencesRound03/WavefrontWeaver/Core Packages/ExperiencesRound03/WavefrontWeaver/CoreTests`.
  Refs: spec §Lessons (documented declarations); plan §Order of work 1, rows 1, 2, 38; checklist CHK058, CHK061. — Verified 2026-12-26: base rule read (git log 4af6bec4e..HEAD on the four paths printed nothing, so 4af6bec4e stays); baseline and ww-core-unchanged exit 0 with empty stat; documented-decls-before 'public declarations: 222; undocumented: 0'; docs/api/visualcore-public-api.txt 6,517 lines; PhotonOrchardSceneCompiler cellCentre at :147-:151 as listed (no-layout-copy-po read by hand); R03-G17-04 pending in the ledger; git grep -lw of the 17 type and 5 suite names under Packages printed nothing
- [X] T-R03G1804-002 (lead) Agent briefs: the frozen name list, the contract, the model values each agent's tests need
  (copied from spec §Model predictions, research D1 … D14, contract §1 and §5 and `derive.py`'s output, never
  re-derived by an agent), the rules for every file and the scratchpad target paths; agents A … D start together after
  T-001 (E1 with them, E after T-025, F before each install). First the lead copies the plan step's `derive.py` to
  `.autonomy/private/lead-scripts/g1804/` (git-ignored; at analyze it existed only in a session temporary folder)
  and reruns `python3 .autonomy/private/lead-scripts/g1804/derive.py` from the repository root, which must print
  "DERIVED DIGEST d3f26ce3fe2fde8d179005bdf43c5083f76dc45f99a6633da1c01aae3fb96c27" (a shell step, not a run-check).
  Expected: every cross-agent reference installed at T-005,
  T-011, T-024 and T-031 matches the list (mismatches fixed in place and listed in those ticks). Check: `host-shared`
  (T-005), `probe` (T-011), `build-scene` (T-024), `build-experience` (T-031). Refs: FR-R03G1804-001; plan §Parallel
  work and ownership. — Verified 2026-12-26: derive.py copied to .autonomy/private/lead-scripts/g1804 and rerun from the repository root: 'DERIVED DIGEST d3f26ce3fe2fde8d179005bdf43c5083f76dc45f99a6633da1c01aae3fb96c27' (27.3 s); briefs sent to agents A, B, C, D and E1 together after T-001 with the frozen names (contract), the model values (spec, research, derive.py output), file rules and scratchpad targets; F before each install; cross-agent references checked at T-005, T-011, T-024, T-031

## Phase 2: Foundational — the shared lattice layout (its own install window; blocks every story)

- [X] T-R03G1804-003 [P] (agent A) Tests first in `VCT/LatticeLayoutTests.swift` (contract §1, one `@Suite` with five
  tests; fixtures: the literal cases below, no seed):
  - `cellCentreEqualsTheFormula`: for every size 1 … 4 per side and every cell of it (1,000 cells), every coordinate
    equals, bit for bit (`==`), Photon Orchard's expression written in the test, `Double(cell.x) - Double(size.x - 1)
    / 2`, `0.70 + Double(cell.z)`, `Double(size.y - 1) / 2 - Double(cell.y)` (research D0);
  - `axesAreAProperRotation`: unit steps along lattice x, y, z map to world +x, −z, +y; their triple product is +1;
  - `bedEqualsTheFlatPrism`: `bed(size:margin: 0.30, thickness: 0.10)` has bit-equal positions and the same
    `Mesh.digest` as the direct `Mesh.flatPrism(outline:depth:centre:)` call of Photon Orchard's `groundMesh` written
    in the test (outline (−hx, −hz), (hx, −hz), (hx, hz), (−hx, hz)), for every size 1 … 4 per side;
  - `bedSpansTheMarginAndIsClosed`: 24 vertices and 12 triangles, x and z within ±(s ÷ 2 + margin), y 0 … thickness;
    validates with closure required, 0 boundary edges;
  - `refusals`: side 0, margin −0.1, NaN and +∞, thickness 0 each throw `.invalidInput` (plain `catch`, case
    compared), no mesh.
  Expected: fails to build until T-004, passes after (scratch: 5 of 5 in 0.07 s). Check: `host-shared` (T-005). Refs:
  research D0; contract §1; checklist CHK020. — Verified 2026-12-26: agent A's LatticeLayoutTests (5 tests, one suite) installed at T-005; host-shared exit 0, 'Test run with 5 tests in 1 suite passed'
- [X] T-R03G1804-004 (agent A) `VCS/LatticeLayout.swift`: `public enum LatticeLayout` with `cellCentre(_:size:lift:)`
  and `bed(size:margin:thickness:)` exactly per contract §1 and research D0: the same operations in the same order as
  PhotonOrchardSceneCompiler.swift:149–150 and :417–420; `bed` refuses a side below 1 or a margin not finite or below 0
  with `.invalidInput("lattice bed …")` before any point is made and passes `Mesh.flatPrism`'s own refusal of the
  thickness through; `cellCentre` is total. `///` docs give range, cost O(1), determinism and the refusals; each
  declaration is one line, equal to its baseline line. No game word. Expected: T-003 passes. Check: `host-shared`,
  `documented-api` (T-005). Refs: research D0; contract §1; checklist CHK020, CHK024. — Verified 2026-12-26: agent A's LatticeLayout.swift installed at T-005 with the contract section 1 signatures (the three api lines below); host-shared, documented-api and type-check-scan-vc exit 0
- [X] T-R03G1804-005 (lead) Install the lift in its own install window (the `pgrep` prints nothing; no other chain or
  script-test run): compare A's references with the frozen list; scan A's two drafts for e-mail- or UUID-shaped
  literals, absolute paths and denylisted names; copy the two files in together. Expected: exit 0 each; `host-shared`
  "Test run with 5 tests in 1 suite" (derived from T-003's list); `documented-api` exit 0; no
  `-warn-long-expression-type-checking` warning naming `LatticeLayoutTests.swift` or `LatticeLayout.swift`. Check:
  `--name host-shared -- timeout 540 swift test --package-path Packages/VisualCore --filter LatticeLayoutTests`;
  `--name documented-api --timeout 540 -- python3 scripts/check_documented_api.py --sources
  Packages/VisualCore/Sources/VisualCoreScenes`; `--name type-check-scan-vc -- timeout 540 swift build --package-path
  Packages/VisualCore --build-tests --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc
  -warn-long-expression-type-checking=100`. Refs: research D0; contract §1; plan §Order of work 2, rows 4, 5, 7;
  checklist CHK020, CHK024. — Verified 2026-12-26: own install window (pgrep printed no repo build, git status --short Packages empty before the copy); A's names equal the frozen list; scans found no e-mail/UUID literal, absolute path, catch let or denylisted name; host-shared 'Test run with 5 tests in 1 suite passed' exit 0; documented-api exit 0; type-check-scan-vc exit 0 with no warning naming a LatticeLayout file
- [X] T-R03G1804-006 (lead) Baseline lines, the shared target and the lift commit: `python3
  scripts/check_public_api.py --update` and review the baseline diff to exactly +3 / −0 declaration lines
  (`VisualCoreScenes | enum | public enum LatticeLayout`, `VisualCoreScenes | func | public static func bed(size:
  GridPoint, margin: Double, thickness: Double) throws(MeshError) -> Mesh`, `VisualCoreScenes | func | public static
  func cellCentre(_ cell: GridPoint, size: GridPoint, lift: Double) -> Vec3`; "public declarations: 6516" → "6519";
  the file 6,517 → 6,520 lines, or the re-read count + 3 if another gate's lift landed first);
  `Packages/VisualCore/README.md` gains one sentence after the `MeshOutline.hueGlyph` paragraph (:831 … :833) naming
  `LatticeLayout.cellCentre(_:size:lift:)` and `LatticeLayout.bed(size:margin:thickness:)` (R03-G18-04,
  `LatticeLayout.swift`; Wavefront Weaver's scene places its lattice with it) as its own hunk; make the lift commit
  (§Commits) and push it with its baseline lines after `prepush_scan.py`. Expected: exit 0 each; `api` "public
  declarations: 6519; undocumented: 0" and PASS; `host-visualcore-scenes` the whole target (derived: R03-G17-04 printed
  826 tests in 81 suites, so 831 tests in 82 suites: no commit after `c5bd6e3c7` touches `VCT/` at `0f50bb773`; a
  larger logged count is explained by another gate's lift in the tick). Check:
  `--name api --timeout 540 -- python3 scripts/check_public_api.py`; `--name host-visualcore-scenes -- timeout 540
  swift test --package-path Packages/VisualCore --filter VisualCoreScenesTests`. Refs: research D0; contract §1; plan
  §Run-checks API baseline counts, rows 6, 12; checklist CHK021, CHK024; constitution II (maximize reuse); CLAUDE.md
  rule 13. — Verified 2026-12-26: check_public_api.py --update gave exactly +3/-0 (public enum LatticeLayout, bed(size:margin:thickness:) throws(MeshError) -> Mesh, cellCentre(_:size:lift:) -> Vec3), file 6,517 -> 6,520 lines; api 'public declarations: 6519; undocumented: 0' exit 0; Packages/VisualCore/README.md one sentence after the hueGlyph paragraph; host-visualcore-scenes 'Test run with 831 tests in 82 suites passed' exit 0

## Phase 3: Photon Orchard's forwarding (after R03-G17-04's record; runs beside Phases 4 … 9)

- [X] T-R03G1804-007 [P] (agent A) Draft the forwarding in a scratchpad copy of
  `PO/Scene/PhotonOrchardSceneCompiler.swift` taken from the newest commit touching `PhotonOrchard/` once R03-G17-04 is
  recorded (contract §2): `cellCentre(_:_:)` returns `LatticeLayout.cellCentre(cell, size: level.latticeSize, lift:
  layerLift)`; `groundMesh(size:)` returns `try LatticeLayout.bed(size: size, margin: groundMargin, thickness:
  groundThickness)`; each doc gains one sentence, "through the shared `LatticeLayout`"; signatures, constants (:66 …
  :72) and callers (:723, :791, :1203; `cellCentre` at :361 … :378, :1053) unchanged; no `size.x - 1) / 2`, `size.y -
  1) / 2` or `/ 2 + groundMargin` left in the file. Expected: bit-identical meshes and digests (research D0). Check:
  `po-unchanged`, `po-pins`, `no-layout-copy-po` (T-008). Refs: contract §2; checklist CHK022, CHK023. — Verified 2026-12-26: drafted by the lead (a two-function edit) after R03-G17-04's record on base 4af6bec4e (no newer Photon Orchard commit): cellCentre(_:_:) returns LatticeLayout.cellCentre(cell, size: level.latticeSize, lift: layerLift), groundMesh(size:) returns try LatticeLayout.bed(size:margin: groundMargin, thickness: groundThickness); each doc says "through the shared LatticeLayout"; signatures, constants and callers unchanged; checks in T-008.
- [X] T-R03G1804-008 (lead) Open the Photon Orchard window after R03-G17-04's record: the lead first reads `git grep
  --no-index -c -E -e '"id":"R03-G17-04",.*"status":"pass","attempts":' -- .autonomy/migration/ledger.json` by hand
  (it prints nothing while the gate is pending) and runs the check only once the hand read prints `1`, so the
  recorded attempt is the passing one (a run that exits 1 keeps its record and the next is `g1704-recorded-r2`); then
  re-reads the forwarding lines and the base of `po-pins`, `git log -1 --format=%h 4af6bec4e..HEAD --
  Packages/ExperiencesRound03/PhotonOrchard` (a commit printed replaces `4af6bec4e`; its five pin lines are re-read
  with `git grep -n -e '"po-0[02468]1":' <commit> --
  Packages/ExperiencesRound03/PhotonOrchard/SceneTests/PhotonOrchardSceneTests.swift` and A's draft is rebased on that
  commit's compiler); scans A's draft; installs it in the install window (no other gate's group-a mirror until T-009's
  commit). Expected: `g1704-recorded` exit 0 and the line `.autonomy/migration/ledger.json:1`; `po-unchanged` "31
  tests in 3 suites" (R03-G17-04's count; the logged count is cited) with Photon Orchard's five pinned scene digests;
  `po-pins` lines 243 … 247 equal to the base's; `no-layout-copy-po` lists the file. Check: `--name g1704-recorded
  --timeout 540 -- git grep --no-index -c -E -e '"id":"R03-G17-04",.*"status":"pass","attempts":' --
  .autonomy/migration/ledger.json`; `--name po-unchanged -- timeout 540 swift test --package-path
  Packages/ExperiencesRound03 --filter PhotonOrchardSceneTests`; `--name po-pins --timeout 540 -- python3
  scripts/compare_line_range.py 4af6bec4e
  Packages/ExperiencesRound03/PhotonOrchard/SceneTests/PhotonOrchardSceneTests.swift 243 247` (the re-read revision
  and lines replace `4af6bec4e`, 243 and 247 when a newer commit was read); `--name no-layout-copy-po --timeout 540 --
  git grep --no-index -L -F -e 'size.x - 1) / 2' -e 'size.y - 1) / 2' -e '/ 2 + groundMargin' --
  Packages/ExperiencesRound03/PhotonOrchard/Scene/PhotonOrchardSceneCompiler.swift`. Refs: plan §Order of work 1, 2,
  rows 3, 8, 9, 10; contract §2; checklist CHK022, CHK023, CHK025. — Verified 2026-12-26: g1704-recorded exit=0 ".autonomy/migration/ledger.json:1"; git log 4af6bec4e..HEAD -- PhotonOrchard printed nothing, base stands; po-unchanged exit=0 "Test run with 31 tests in 3 suites passed" with the five pinned scene digests; po-pins exit=0 "lines 243...247 ... equal 4af6bec4e"; no-layout-copy-po exit=0 lists the compiler.
- [X] T-R03G1804-009 (lead) Forwarding counts and the forwarding commit: Photon Orchard's documented declarations
  unchanged; the forwarding builds alone without a slow literal; `Packages/VisualCore/README.md`'s `LatticeLayout`
  sentence gains "Photon Orchard's `cellCentre(_:_:)` and ground slab forward to it bit for bit" (own hunk); make the
  forwarding commit (§Commits) and push after `prepush_scan.py`. The API baseline is unchanged (no public signature
  changes). Expected: exit 0 each; `documented-decls-po` "public declarations: 302; undocumented: 0";
  `type-check-scan-po` no `-warn-long-expression-type-checking` warning naming a Photon Orchard file. Check: `--name
  documented-decls-po --timeout 540 -- python3 scripts/check_public_api.py --packages
  Packages/ExperiencesRound03/PhotonOrchard --baseline .build/r03g1804-po-api.txt --update`; `--name
  type-check-scan-po -- timeout 540 swift build --package-path Packages/ExperiencesRound03 --target PhotonOrchardScene
  --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100`. Refs: plan
  rows 11, 37; contract §2; checklist CHK022. — Verified 2026-12-26: documented-decls-po exit=0 "public declarations: 302; undocumented: 0"; type-check-scan-po exit=0 with 0 long-expression warnings; Packages/VisualCore/README.md LatticeLayout sentence gains Photon Orchard's forwarding (own hunk); API baseline unchanged (no public signature change); no package manifest exists for Photon Orchard yet.

## Phase 4: The probe, phase 1 (fixes the detail rows before the compiler)

- [X] T-R03G1804-010 [P] (agent E1) Draft phase 1 of `WW/SceneTests/WavefrontWeaverSceneProbeTests.swift` in a
  scratchpad copy: `@Suite("WavefrontWeaverSceneProbeTests", .serialized)` with one test `piecesAndRulesBound`,
  non-failing (no `#expect`, no `Issue.record`; a thrown error is printed as `PROBE error <text>`); shared builders
  only (`LatticeLayout.bed`, `Mesh.bevelledBox`, `Mesh.band`, `Mesh.sphere`, `Mesh.dialMark`, `Mesh.tube`,
  `Mesh.extrusion` in the frame of `Mesh.orthonormalFrame`, `Mesh.merged`): the 12 pieces from synthetic placements
  (facet-3 the first facet of size 4 × 4 × 4, cell (0, 0, 0), λ 2, φ 6; facet-6 a 6-point facet of λ 3, φ 3, contract
  §3) and the 12 rules-bound parts of research D6 (rocks cells 0 … 15, targets 16 … 23, forbidden 24 … 31, four
  anchored and locked sources, four copies of the largest shells part, 32 crest beads), all as `fileprivate` helpers
  whose names are not on the frozen list and are marked for removal at T-026 (C's file joins the same module); per row
  0 … 3 `PROBE piece row=<k> ground=<v>/<t> rock=… target-ring=… forbidden-frame=… movable-body=… anchored-body=…
  oscillator=… tunable-hand=… locked-hand=… node-bead=… facet-3=… facet-6=…` and `PROBE rules_bound row=<k>
  vertices=<v> triangles=<t> parts=12 largest=<v>`, every piece and part validated closed (8 lines). Expected: the
  values of T-011. Check: `probe` (T-011). Refs: contract §5 phase 1; research D2, D6; checklist CHK035. — Verified 2026-12-26: agent E1's phase-1 probe installed at T-011 (its inline bed and cell centre replaced by the committed LatticeLayout.bed and LatticeLayout.cellCentre at install); probe printed the 8 lines equal to the model
- [X] T-R03G1804-011 (lead) In the install window, after the lift commit: `Package.swift` (re-read; diff read before
  the run) gains the test target `WavefrontWeaverSceneTests` (path `WavefrontWeaver/SceneTests`; dependencies
  `WavefrontWeaverCore`, VisualCoreScenes, VisualCoreMath, VisualCoreSimulation; without `WavefrontWeaverScene` until
  T-024, since SwiftPM refuses a target without sources, R03-G10-04 U1; the product forms of the Photon Orchard
  entries, Package.swift:209–214); compare E1's references with the frozen list, scan the draft and install it (the
  group-c mirror window opens here, §Install windows); no commit: the probe and these ticks join the scene commit
  (T-027, §Commits). Expected: exit 0; row 0 `ground=24/12 rock=380/588 target-ring=125/192
  forbidden-frame=25/32 movable-body=145/264 anchored-body=380/588 oscillator=275/480 tunable-hand=145/264
  locked-hand=380/588 node-bead=145/264 facet-3=18/8 facet-6=36/20`, row 3 `ground=24/12 rock=92/108
  target-ring=45/64 forbidden-frame=25/32 movable-body=37/60 anchored-body=92/108 oscillator=45/64 tunable-hand=37/60
  locked-hand=92/108 node-bead=37/60 facet-3=18/8 facet-6=36/20` (rows 1, 2 as spec §Model predictions, Pieces); rules
  bound `vertices=18532 triangles=27532 largest=6080`, `12436 16780 3392`, `10724 13644 3392`, `6604 6796 1472` (rows
  0 … 3); "1 test in 1 suite" (derived); no `PROBE error`. A differing value stops the scene work: the cause is traced
  (model or builder), research D2 or D6 is corrected first; a rerun of phase 1 is `probe-a2`, `-a3` … (§Evidence).
  Check: `--name probe -- timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
  WavefrontWeaverSceneProbeTests`. Refs: research D2, D6; FR-R03G1804-010; plan §Order of work 3, row 13; checklist
  CHK002, CHK012, CHK013, CHK035. — Verified 2026-12-26: after the lift commit 64eb91fc1, Package.swift gained the WavefrontWeaverSceneTests test target (WavefrontWeaverCore, VisualCoreScenes, VisualCoreMath, VisualCoreSimulation; no Scene target yet); E1's names fileprivate and off the frozen list; scans clean; probe exit 0 'Test run with 1 test in 1 suite passed', no PROBE error; rows 0 and 3 pieces exactly as listed, rows 1 and 2 as spec Model predictions; rules bound 18532/27532/6080, 12436/16780/3392, 10724/13644/3392, 6604/6796/1472; group-c mirror window open; not committed (joins the scene commit)

## Phase 5: User Story 1 — every lattice becomes a scene (P1)

Independent test: the 100 curriculum levels compile at start and target on tiers 0 … 3 with the model's part kinds,
counts, shells, hands, marks, node beads and records.

- [X] T-R03G1804-012 [P] (agent B) `WW/Scene/WavefrontWeaverScene.swift` exactly per contract §3:
  `WavefrontPartKind` (ground, rocks, marks, source, shells, nodes; `String` raw, `CaseIterable`),
  `WavefrontColorRole` (ground, rock, mark, source, shell, node), `WavefrontSourceRecord` and `WavefrontShellRecord`
  (each with `text` as data-model.md), `WavefrontScenePart`, `WavefrontSceneDetail` with `table` (research D6: rows
  (0, 3, 6, 10, 24, 24), (1, 2, 5, 8, 18, 18), (2, 2, 4, 6, 12, 12), (3, 1, 3, 4, 8, 8) as tier, bevelSegments,
  sphereSegments, tubeSides, oscillatorSamples, ringSegments), `WavefrontWeaverSceneError` (`reasonCode`
  "r3-g18.scene"; `.tier`, `.state(reason:)`, `.budget(tier:vertices:)`, `.mesh(part:reason:)`; `SceneBudgetFailure`)
  and `WavefrontSceneSnapshot` with `recordsText` (internal), `recordsDigest` and `digest` computed on read (research
  D3: header "ww-scene 1", "<tier> <detail row>", per part "<kind> <index> <mesh digest> <records>", "field
  <intensities>", "judgement <text>"); member initializers internal. Exactly the public entries the contract counts for
  the scene target (with the compiler's: 59; 62 public lines, three repeated); `///` on every declaration. Expected:
  T-013, T-015, T-017, T-019 pass. Check: `build-scene`, `host-scene` (T-024, T-025). Refs: contract §3;
  data-model.md; FR-R03G1804-001, 007, 011. — Verified 2026-12-26: agent B's WavefrontWeaverScene.swift installed unchanged (agent F: 59 public entries match contract §3, no mismatch); build-scene exit 0 with no WavefrontWeaver warning; host-scene and host-scene-a2 exit 0, each 30 tests in 2 suites (24.6 s, 24.4 s), host-scene-r2 31 tests in 3 suites (24.2 s) with the pins
- [X] T-R03G1804-013 [P] [US1] (agent C) Tests first in `WW/SceneTests/WavefrontWeaverSceneTests.swift`,
  `@Suite("WavefrontWeaverScene") struct WavefrontWeaverSceneTests` with `static let sweep` (800 scenes: curriculum
  order, start and target, tiers 0 … 3; each stored at its catalog index, so no completion order reaches a record) and
  `enum WavefrontSceneFixtures` (§Fixtures):
  - `everyCurriculumLevelCompiles`: parts in the order ground, rocks (R > 0), marks, sources 0 … n − 1, shells in
    source order (a source with a facet), nodes (a node), 3 … 10 parts; per scene and row the model's vertices and
    triangles; the counts digest over the 200 scenes (lines "<id> <label> <kinds> <v0> <t0> … <v3> <t3>\n", kinds like
    `g,m,s0,w0,n`; first line `ww-001 start g,m,s0,w0,n 1544 2344 1080 1516 832 1072 542 580`) equals
    `d58c69f3ea5e1c2fcd1a00045b67dfc2685d7e24a15fe73f8570628fe6842fc7`; row sums 552,009 / 367,969 / 298,593 /
    180,017; largest ww-084 target 5,687 (10 parts); least ww-019 start 949 (3 parts); 8 starts without a shells part
    and 53 without a node (SC-001, CHK001, CHK011);
  - `layoutIsTheSharedLattice`: `layerLift` 0.70, `bedMargin` 0.30, `bedThickness` 0.10; `cellCentre(level, cell)`
    equals `LatticeLayout.cellCentre(cell, size: level.latticeSize, lift: 0.70)` bit for bit on every cell of every
    level; over every sweep scene and the fixtures at tier 0: lowest y exactly 0, |x| ≤ s_x ÷ 2 + 0.30 + 0.0087 and |z|
    ≤ s_y ÷ 2 + 0.30 + 0.0087, highest y ≤ s_z + 0.2087, the lowest shell point at y ≥ 0.1913; every object shape
    within 0.40 across and 0.46 up or down of its cell centre (FR-002, research D1);
  - `latticeLayoutBed`: the ground part's mesh equals `LatticeLayout.bed(size:margin: 0.30, thickness: 0.10)` (24 / 12
    on every row) bit for bit; the `flatPrism` and `LatticeLayout` rows of research D13 (FR-002, FR-003);
  - `groundRocksAndMarksFollowTheLevel`: ground records `<s_x>,<s_y>,<s_z>`; the rocks part absent when R = 0, else one
    bevelled cube (edge 0.40, bevel 0.06; 380 / 588 at row 0) per rock in stored order centred on its cell, records the
    rock cells joined by ";"; marks one round ring `Mesh.band(inner: 0.30, outer: 0.40, bottom: −0.46, top: −0.42)` per
    target (125 / 192 at row 0) and one square frame (4 segments, 25 / 32 on every row) per forbidden cell, both on the
    cell's floor; the three level-only parts equal across the start and target of a level (FR-003);
  - `marksFollowTheReadout`: the marks record `<x>,<y>,<z><l|d>` joined by ";", "|", then `<x>,<y>,<z><b|q>` equals
    the readout's `targets` and `forbidden` letters at every start and target; the `Mesh.band` row of research D13
    (FR-003, FR-007);
  - `sourcesShowTheirDials`: per source a ball body (sphere 0.18, 145 / 264 at row 0) when it moves, a block (bevelled
    cube 0.32, bevel 0.06, 380 / 588) when anchored; the closed oscillator tube (radius 0.025, N samples of research D2,
    275 / 480 at row 0); the hand at c + (0.30 sin α, 0.24, −0.30 cos α), α = 2π φ ÷ 12, within 1e-9, a ball (0.05)
    when the dial turns, a block (0.09, bevel 0.02) when locked; gaps hand–body ≥ 0.0100, oscillator–body ≥ 0.0487,
    hand–crest ≥ 0.1150; records `<x>,<y>,<z>p<φ>[a][l]` equal to the readout hash's source text; 71 anchored and 109
    locked sources over the curriculum; the `Mesh.sphere`, `dialMark`, `bevelledBox` and `Mesh.tube` rows of research
    D13 (FR-004, CHK056);
  - `shellsFollowTheCrests`: per source radii R = 12 m − φ > 0 ascending, k = 12 ÷ λ, a facet per octant and radius
    kept with ≥ 3 distinct points (exact integers), octant order (+,+,+) … (−,−,−); ≤ 6 radii, ≤ 28 facets, ≤ 612
    vertices / 312 triangles per shells part; facets 3 … 6 points (18 / 8 and 36 / 20 for 3 and 6 points); smallest
    kept area ≥ 0.024056 and edge ≥ 0.235702; the part absent when no radius gives a facet; records `k<k>:<R>f<n>,…`
    (fx-small's solution `k4:8f7,20f2` and `k4:12f6,24f1`); the `Mesh.extrusion` and shells `.mesh` rows of research
    D13 (FR-005, CHK015, CHK016, CHK019);
  - `crestCellsLieOnFacets`: over the 515 witness states every crest cell (arrival 0 from that source) lies within
    1e-9 of a drawn facet plane: 5,431 of 5,431; the source's own cell at φ 0 has no facet (85 readings) (SC-004,
    CHK018);
  - `nodesFollowTheField`: one bead (sphere 0.08, 145 / 264 at row 0) at c + (0, 0.38, 0) per node of `readout.nodes`
    in cells order, none elsewhere, the part absent with no node; over the witness states 42 node readings on a rock
    cell and 21 on a source's cell, each with its bead; records the node cells joined by ";" (FR-006);
  - `recordsEqualTheField`: source, shells, marks and nodes records, the field line (every cell's intensity in cells
    order) and the judgement equal `readout`, `readoutHash`'s texts and `judge(level, s).canonicalText` at every start
    and target; records digests of the still targets ww-001 `cb944282…`, ww-021 `4a9fbd0c…`, ww-041 `9de0eeec…`,
    ww-061 `6828cdf0…`, ww-081 `63745a15…`, ww-084 target `ea1181d0…`, ww-019 start `5fb0264d…` (full values from
    `derive.py`); the still records of ww-001 and ww-081 of spec §Model predictions; the records digest over the 200
    scenes equals `bc5fd415f3d91c44ac862b4c44bd657baaedca9eefd68cf3242dce8a0f9b79b5` (US4 AC3, SC-004, CHK004);
  - `oneStepChangesOneSourceKey`: over all 415 witness steps (285 moves, 130 turns; field level) exactly one source's
    (cell, phase) key changes; the stepped source's shells part present before and after 377 times, appears or
    vanishes 17, absent both 21; the nodes part changes 273 times and the marks records 211; over all 415
    steps (meshes at tier 3: each of the 515 witness states compiled once, about 5.4 s, printed; spec §Replay
    strategy, research D7, amended at analyze) only the stepped source's part, its shells part, the nodes part and
    the records differ; ground, rocks, marks mesh and every other source and shells part are equal (US1 AC3);
  - `fixturesAreR03G1801s`: the three literal fixtures' fingerprints equal R03-G18-01's
    (`WavefrontWeaverLevelTests.swift:34`, `:36`, `:42`); fx-small's witness reaches `fxSmallSolution`; their scenes
    the model's at rows 0 and 3 (fx-small start 2,619 / 3,764 and 1,019 / 976, solution 3,399 / 5,308 and 1,151 /
    1,296, cx-coherence start 1,917 / 2,948 and 585 / 620, cube start 10,792 / 16,684 and 3,040 / 3,580), records
    digests `6daba1f4…`, `55b48fee…`, `70c67b02…`, `dc58463d…` and judgements `unwoven:0,1,2:`, `woven`, `unwoven:0:`,
    `impossible`; fx-small's solution records text equals spec §Model predictions line for line (CHK034);
  - `counterexamplesAreCaught`: cx1 ww-082's witness state `1,1,1p7;3,1,2p0;0,3,0p2`: `shells 0 k2:5f8` (240 / 128),
    no node, `unwoven:0,1:`; 55 fractional-radius readings over the witness states (40 at λ 4, 15 at λ 6); cx2
    ww-001's target: `shells 0 k1:2f6` (6 facets, not 0), and 190 of the 200 scenes would lose 1,796 facets between
    cell centres (60 flat levels); cx3 ww-044's witness state `3,1,0p10;1,0,0p9`: cell (3, 0, 0) arrivals 11 and 11,
    intensity 14, no bead; 603 equal non-zero readings, 66 troughs, first at ww-082 `1,1,1p10;3,3,2p0;0,3,0p2` cell
    (2, 3, 0), intensity −24 (spec §Counterexamples 1 … 3, SC-007).
  Expected: fails to build until T-014, passes after. Check: `host-scene` (T-025). Refs: US1; FR-R03G1804-001 … 007;
  SC-R03G1804-001, 004, 007; spec §Counterexamples 1 … 3. — Verified 2026-12-26: agent C's WavefrontWeaverSceneTests.swift (29 tests, 3,314 lines) installed unchanged; failed to build before the compiler existed (agent C's draft run), passes after: host-scene and host-scene-a2 exit 0, each 30 tests in 2 suites (24.6 s, 24.4 s), host-scene-r2 31 tests in 3 suites (24.2 s) with the pins
- [X] T-R03G1804-014 [US1] (agent B) `WW/Scene/WavefrontWeaverSceneCompiler.swift`: `WavefrontWeaverSceneCompiler`
  with the three constants and `cellCentre(_:_:)` through `LatticeLayout.cellCentre` (research D1), the validation of
  research D5 (tier, then "lists count", per source "cell k", "shared k", "phase k", "anchored k", "locked k";
  nothing read from the field or built before it passes), `crestShell` (research D4: units 1 ÷ (2 k), wall extents,
  the plane's points on the box's 12 edges, exact `[Int]` duplicates, the corner order by the shared
  `ConvexHull2D.hull` of the (u₀, u₁) projection, exact on these integers, research D4 amended at analyze; no
  private hull), the facet slabs (`Mesh.extrusion(outline:depth: 0.03, caps: true)` placed by the frame of
  `Mesh.orthonormalFrame(n)`, o + e₂ x + e₁ y + n z) and the parts of research D2: ground (`LatticeLayout.bed`), rocks
  (`bevelledBox` + placement, `Mesh.merged`), marks (`Mesh.band` rings and frames), source k (body, oscillator tube,
  `Mesh.dialMark` hand, one `Mesh.merged`), shells k, nodes; records from `readout`, `readoutHash`'s texts and `judge`
  (the field line through `CurriculumText.joined`);
  `pieceMeshes(row:)` and `rulesBoundParts(row:)` from the same part builders. The header names the parts a step may
  rebuild (the stepped source's part, its shells part, the nodes part). No private copy of a shared builder, the
  lattice layout, the bed, a ring, coverage mask, cache, part drawing, convex hull or integer-list joiner; no
  `size.x - 1) / 2`, `size.y - 1) / 2` or
  `Mesh.flatPrism` anywhere in the file. Expected: T-013 passes. Check: `build-scene` (T-024), `host-scene` (T-025),
  `no-layout-copy-ww` (T-026). Refs: research D1 … D5; FR-R03G1804-001 … 007; checklist CHK015 … CHK017. — Verified 2026-12-26: agent B's WavefrontWeaverSceneCompiler.swift installed unchanged (uses ConvexHull2D.hull, CurriculumText.joined, LatticeLayout); build-scene exit 0; T-013's tests pass: host-scene and host-scene-a2 exit 0, each 30 tests in 2 suites (24.6 s, 24.4 s), host-scene-r2 31 tests in 3 suites (24.2 s) with the pins

## Phase 6: User Story 2 — bounded geometry on every tier (P1)

Independent test: every scene's batch plan fits its tier's "Wave mathematics" budget; step-down and refusal with
synthetic budgets.

- [X] T-R03G1804-015 [P] [US2] (agent C) Tests: `everySceneFitsItsTier` (`vertexCount`, `drawCalls` and instances ≤
  `try FamilyBudget.round3(.waveMathematics, tier:)`; 0 step-downs; each row strictly fewer vertices than the row
  before with the same parts, bodies, oscillators, hands, facets, rings, frames, rocks and beads; ≤ 12 items, so `cap`
  and `invalidItem` cannot fire) (SC-002, CHK007 … CHK010); `overBudgetStepsDown` (the internal
  `compile(_:state:tier:budget:)` on ww-084's target at tier 0 with a 3,500-vertex budget gives `detailTier` 2 and
  3,247 vertices with equal parts and records); `tooSmallBudgetIsRefused` (2,000 vertices gives `.budget(tier: 0,
  vertices: 2085)`, reason code "r3-g18.scene"); `rulesBoundFitsEveryTier` (`rulesBoundParts(row:)` gives 12 parts
  and 18,532 / 12,436 / 10,724 / 6,604 vertices (27,532 / 16,780 / 13,644 / 6,796 triangles) at rows 0 … 3, row 0 <
  52,428; largest part 6,080 / 3,392 / 3,392 / 1,472 < 262,144, so `Mesh.merged`'s `.budget` cannot fire; rocks,
  shells and nodes built only when non-empty; the memory counts of T-021) (CHK012 … CHK014); `budgetsExistForEveryTier`
  (`FamilyBudget.round3(.waveMathematics, tier:)` exists for 0 … 3 with 262,144 / 157,286 / 91,750 / 52,428 vertices,
  48 draws, 4,096 / 2,457 / 1,433 / 819 instances). Check: `host-scene` (T-025). Refs: US2; FR-R03G1804-008; research
  D6, D13. — Verified 2026-12-26: the named tests and compiler parts installed from agents C and B; host-scene and host-scene-a2 exit 0, each 30 tests in 2 suites (24.6 s, 24.4 s), host-scene-r2 31 tests in 3 suites (24.2 s) with the pins; every test 'passed' in the logs
- [X] T-R03G1804-016 [US2] (agent B) In the compiler: `SceneRowPlan.firstFitting(from: tier, rowCount: 4, budget:, as:
  WavefrontWeaverSceneError.self, …)`, the internal `compile(_:state:tier:budget:)`, `detailTier`, `vertexCount`,
  `drawCalls`; the budget lookup's error → `.tier`; past row 3 `.budget(tier:vertices:)`; another plan error
  `.mesh(part: "scene", …)`; fail-closed order of contract §3. Check: `host-scene` (T-025). Refs: FR-R03G1804-008;
  research D5, D6. — Verified 2026-12-26: the named tests and compiler parts installed from agents C and B; host-scene and host-scene-a2 exit 0, each 30 tests in 2 suites (24.6 s, 24.4 s), host-scene-r2 31 tests in 3 suites (24.2 s) with the pins; every test 'passed' in the logs

## Phase 7: User Story 3 — well-formed meshes (P1)

Independent test: every part of the 800 scenes and of the edge states validates closed with counts equal to the
builders' formulas.

- [X] T-R03G1804-017 [P] [US3] (agent C) Tests: `everyPartIsClosed` over the sweep (valid report, 0 boundary edges,
  edges = 3 T ÷ 2; SC-003); `edgeLevelsAreClosed` over the fixtures at start, at fx-small's solution and at every state
  of fx-small's witness, the cube (every object maximum; judgement `impossible`) and `cubeTwin()`, cx1's state (a
  source with fractional radii), a source at φ 0 on its own crest and the state holding the smallest kept facet
  (area 0.024056), on tiers 0 … 3; counts equal the model's; the `extrusion`, `band` and `tube` refusals cannot fire
  (US3 AC2, research D13). Check: `host-scene` (T-025). Refs: US3; FR-R03G1804-009. — Verified 2026-12-26: the named tests and compiler parts installed from agents C and B; host-scene and host-scene-a2 exit 0, each 30 tests in 2 suites (24.6 s, 24.4 s), host-scene-r2 31 tests in 3 suites (24.2 s) with the pins; every test 'passed' in the logs
- [X] T-R03G1804-018 [US3] (agent B) In the compiler: every part through `SceneMeshBuild.closed` with the name
  "<kind> <index>" in `.mesh(part:reason:)`; a part caught from `MeshCache` mapped by `cacheFailure` with a plain
  `catch`; no partial snapshot on a throw. Check: `host-scene` (T-025). Refs: FR-R03G1804-009; plan §Swift boundary. — Verified 2026-12-26: the named tests and compiler parts installed from agents C and B; host-scene and host-scene-a2 exit 0, each 30 tests in 2 suites (24.6 s, 24.4 s), host-scene-r2 31 tests in 3 suites (24.2 s) with the pins; every test 'passed' in the logs

## Phase 8: User Story 4 — the same scene everywhere, separate from the truth (P1)

Independent test: 5 pinned digests on the host, equal on both simulators; play fingerprint unchanged; cache equals
compile; refusals; every promised probe line present.

- [X] T-R03G1804-019 [P] [US4] (agent C) Tests:
  - `digestsArePinned`: ww-001, ww-021, ww-041, ww-061, ww-081 at their targets, tier 0; prints `PROBE scene-digest
    <id> <hex>`; compares only when the pin is not "RECORD" (`checkDigest`, §RECORD rule); the digest recomputed from
    research D3's definition equals `snapshot.digest` (SC-005, CHK029);
  - second suite in the same file: `@Suite struct WavefrontWeaverPinSetTests` with one test `noDigestIsRecord` reading
    `WavefrontWeaverSceneTests.pinnedDigests` (five keys, none "RECORD", each 64 lowercase hex) (CHK029);
  - `replayGivesOneDigestPerState`: the 29-state subset (ww-001 2 states, ww-021 4, ww-041 4, ww-061 6, ww-081 8
    along their witnesses' `moves` from `level.startState` with `WavefrontWeaverField.applied`, and fx-small's 4-step
    witness, 5) at tier 3, each compiled twice and compared whole, one digest per state (SC-005, CHK032; the other 491
    states by research D14's arithmetic);
  - `cacheEqualsCompileAndCountsPartBuilds`: `WavefrontSceneCache` snapshots equal `compile` on all four rows for the
    five still levels (start and witness states) and the cube; `levelBuilds` 1 per row; `partBuilds` equals the
    distinct (row, kind, source, cell, phase) keys used; the 584 (source, cell, phase) keys per row counted from the
    field over all 100 witnesses (ww-099 12; the still levels 2, 4, 4, 6, 10) (FR-010, CHK039);
  - `sceneCacheEvictsOldestPastItsCap`: `init(level:partCap: 4)` on the cube over more than 4 keys keeps ≤ 4 entries,
    drops the oldest first (`MeshCache`'s `evictions`), and its snapshots still equal `compile`; a witness replay holds
    ≤ 12 keys per row × 2 parts × 4 rows = 96 < 128 entries (research D13 last row, CHK040);
  - `compilingLeavesThePlayStateUnchanged`: `WavefrontWeaverPlay(level:).fingerprint` before and after compiling every
    still level's target (SC-007, CHK033);
  - `impossibleLevelDigestsApart`: `cube()` and `cubeTwin()` give equal parts (kinds, indices, meshes and part
    records) but different judgements (`impossible` against the physical `unwoven:0,1,2,3,4,5,6,7:`, the model's
    value, research D3) and different `recordsDigest` and `digest` (US4 AC3);
  - `refusals`: tier −1 and 4 (`.tier`), a short positions list ("lists count"), a cell outside the lattice and a cell
    on a rock ("cell k"), two sources on one cell ("shared k"), a phase 12 ("phase k"), a moved anchored source
    ("anchored k") and a turned locked dial ("locked k") each throw with "r3-g18.scene" in research D5's order (≥ 8);
    the internal `validate` accepts exactly what `isBoard` accepts on every refusal fixture and every single-source
    change of the 100 starts in research D5's order (each source to every lattice cell, to the six cells one step
    past the lattice from its start cell, and to every phase −1 … 12 at its start cell): 7,582 changes, 2,848
    accepted and 4,734 refused (model, analyze), compared without building a mesh (SC-007, CHK006, CHK042, CHK043);
  - `probeListsEveryPromisedField`: `promisedProbeLines` has 340 lines with the contract §5 counts per prefix (4
    `PROBE piece`, 4 `PROBE rules_bound`, 204 `PROBE scene` each with `kinds=`, `v0..v3=`, `t0..t3=`, `records=` and
    `judgement=`, 4 `PROBE rows_sum`, 4 `PROBE largest`, 4 `PROBE least`, 5 `PROBE still_scene`, 3 `PROBE
    counterexample`, 101 `PROBE cache_keys`, 1 each of `PROBE steps`, `PROBE shells`, `PROBE facets`, `PROBE crest`,
    `PROBE edges`, `PROBE records_digest`, `PROBE counts_digest`) and the asserted values (rows_sum 552009 / 367969 /
    298593 / 180017; largest ww-084 target; least ww-019 start; still_scene ww-001 parts=5 vertices=1653 keys=2
    witness-steps=1, ww-021 6 / 2226 / 4 / 3, ww-041 5 / 1312 / 4 / 3, ww-061 6 / 2823 / 6 / 5, ww-081 10 / 4569 / 10
    / 7; `PROBE cache_keys total 584`; the counterexample, steps, shells, facets, crest and edges lines exactly as
    contract §5; the two digests above) (CHK036, CHK037);
  - `probeCompileTimeOfTheLargestLevel`: prints `PROBE scene-compile-ms ww-084 <ms>` for ww-084's target, tier 0;
    printed only (SC-008, CHK051).
  Check: `host-scene`, `host-scene-r2`, `pin-set` (T-025), `compile-time` (T-035). Refs: US4; FR-R03G1804-010 … 012. — Verified 2026-12-26: digestsArePinned, WavefrontWeaverPinSetTests.noDigestIsRecord, replayGivesOneDigestPerState, cacheEqualsCompileAndCountsPartBuilds, probeListsEveryPromisedField and probeCompileTimeOfTheLargestLevel installed; host-scene, host-scene-r2 (31 tests in 3 suites), pin-set and pin-set-r2 exit 0; compile-time exit 0 (1 test in 1 suite, PROBE scene-compile-ms ww-084 7.240)
- [X] T-R03G1804-020 [US4] (agent B) `WavefrontSceneCache` (research D7: the three level-only parts per row,
  `levelBuilds` +1 per row on first use; one `MeshCache(maxEntries: 128)` of source and shells parts keyed
  `UInt64((((row · 2 + kind) · 4 + source) · 64 + cellIndex) · 12 + phase)`, kind 0 source, 1 shells, `partBuilds`
  its `misses`, the internal `init(level:partCap:)` seam; nodes part and records per snapshot; `compile` uses a fresh
  cache; a non-`Sendable` final class with a `///` note on its single-actor ownership), `recordsDigest` and `digest`
  (D3), bounds via `MeshBounds.sphere(enclosing:)` and `camera(_:)` via `SphereFraming.authoredCamera(centre:radius:)`.
  Check: `host-scene` (T-025). Refs: FR-R03G1804-010, 011; research D3, D7, D12; checklist CHK039 … CHK041. — Verified 2026-12-26: WavefrontSceneCache (agent B) installed; sceneCacheEvictsOldestPastItsCap and the cache tests passed in host-scene, host-scene-a2 and host-scene-r2 (exit 0)
- [X] T-R03G1804-021 (lead) Memory bounds stated, not measured on a device: confirm C's draft asserts the counts
  research D12's bytes derive from (the rules bound 18,532 / 27,532 at row 0; the level-only parts ≤ 7,304 / 11,212;
  the largest source part 1,035 / 1,656; the largest shells part 612 / 312), so the 1,516,432-byte snapshot, the
  6,782,976-byte cache and the 775,152 GPU bytes follow by arithmetic; a missing count goes back to agent C before
  T-024. Expected: 4 of 4 counts asserted. Check: `host-scene` (T-025). Refs: spec §Memory; research D12; checklist
  CHK050. — Verified 2026-12-26: agent F's read-only report: rulesBoundFitsEveryTier asserts all four research D12 counts at row 0 (18,532 / 27,532; 7,304 / 11,212; 1,035 / 1,656; 612 / 312), 4 of 4; the test passed in host-scene, -a2 and -r2
- [X] T-R03G1804-022 (lead) Reasons that cannot fire, mapped before install: confirm each of the fourteen rows of
  research D13 is asserted by its named test in C's draft (`.budget` and the merge by `rulesBoundFitsEveryTier`,
  `.mesh` by `everyCurriculumLevelCompiles` and `everyPartIsClosed`, the extrusion and shells rows by
  `shellsFollowTheCrests`, `flatPrism` and `LatticeLayout` by `latticeLayoutBed`, sphere, dial mark, bevel clamp and
  tube by `sourcesShowTheirDials`, `band` by `marksFollowTheReadout`, `unknownBudget` by `budgetsExistForEveryTier`,
  `cap` / `invalidItem` by `everySceneFitsItsTier`, eviction by `sceneCacheEvictsOldestPastItsCap`); a missing row
  goes back to agent C before T-024. Expected: 14 of 14 mapped. Check: `host-scene` (T-025). Refs: FR-R03G1804-012;
  spec §Reasons that cannot fire; checklist CHK044, CHK045. — Verified 2026-12-26: agent F's read-only report maps all fourteen research D13 rows to their named tests (14 of 14), none missing; each test passed in host-scene, -a2 and -r2
- [X] T-R03G1804-023 (agent F) Read-only comparison of B's and C's drafts with the frozen name list and contract §3,
  §5, §6 (names, labels, `throws(…)`, optionality, return types, the 59 public entries, the 340-line list's order),
  and of every C reference to B's internal seams; a report of mismatches by file and line, no edit. Expected: the lead
  fixes each mismatch in place before T-024 and lists it in T-024's tick (none expected: B and C start from the plan's
  compiled draft). Check: `build-scene` (T-024). Refs: plan §Parallel work (agent F); checklist CHK005. — Verified 2026-12-26: agent F's read-only comparison: no mismatch with the frozen names and contract §3, §5, §6 (62 public lines, 59 entries; every C call into B resolves; no fileprivate name collision with the probe); one nit (C's notes omit two seams that exist), no fix
- [X] T-R03G1804-024 (lead) Install the scene in the install window (no other gate's group-c mirror from here until
  T-028): compare B's and C's cross-references with the frozen list (F's report); scan the drafts for e-mail- or
  UUID-shaped literals, absolute paths and denylisted names; `Package.swift` (re-read; read its diff before the build)
  gains the product `.library(name: "WavefrontWeaverScene", …)` under the comment "R03-G18-04: Wavefront Weaver's scene
  compiler and its GL drawing." and `.target(name: "WavefrontWeaverScene", dependencies: ["WavefrontWeaverCore",
  VisualCoreScenes, VisualCoreMath, VisualCoreSimulation], path: "WavefrontWeaver/Scene")` (`VisualCoreSimulation`
  for `CurriculumText.joined`, analyze), and `WavefrontWeaverSceneTests` gains
  `WavefrontWeaverScene` (plan §Package dependency graph, the product forms of the Photon Orchard entries,
  Package.swift:192–229); copy the three files in; fix compile errors in place (listed in the tick). Expected: exit 0
  under Swift 6 strict concurrency. Check: `--name build-scene -- timeout 540 swift build --package-path
  Packages/ExperiencesRound03 --build-tests`. Refs: plan §Package dependency graph, row 14; checklist CHK027, CHK041. — Verified 2026-12-26: install window (no other gate's group-c mirror); drafts scanned: no e-mail- or UUID-shaped literal, absolute path, denylisted name or catch-let; Package.swift diff read: product WavefrontWeaverScene, target WavefrontWeaverScene (Core, VisualCoreScenes, VisualCoreMath, VisualCoreSimulation; path WavefrontWeaver/Scene), WavefrontWeaverSceneTests gains WavefrontWeaverScene; three files copied in; no compile fix needed; build-scene exit 0
- [X] T-R03G1804-025 (lead) Host runs and the pins (RECORD rule): `host-scene` and `host-scene-a2` in their own calls,
  each exit 0 and both printing the same five `PROBE scene-digest` values (compared from the two logs by the exact
  pattern); a RECORD run that fails or disagrees is followed by `host-scene-a3`, `-a4` … (same argv), and the pair is
  the first two exit-0 runs on the same tree with equal digests; write the five values into `pinnedDigests`; then
  `host-scene-r2` and `pin-set`. Each `host-scene*` run also runs the probe (still phase 1 here). Expected: exit 0
  each; `host-scene` 30 tests in 2 suites and `host-scene-r2` 31 tests in 3 suites (derived: the plan's 29 scene
  tests, the phase-1 probe's 1 and `noDigestIsRecord`; the logged counts are cited); the sweep's time printed; each
  run's elapsed time below 432 s (estimated 40 … 120 s); `pin-set` 1 test in 1 suite. Check: `--name host-scene --
  timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter WavefrontWeaverSceneTests --skip
  WavefrontWeaverPinSetTests`; `--name host-scene-a2` (same argv); `--name host-scene-r2 -- timeout 540 swift test
  --package-path Packages/ExperiencesRound03 --filter WavefrontWeaverSceneTests`; `--name pin-set -- timeout 540
  swift test --package-path Packages/ExperiencesRound03 --filter WavefrontWeaverPinSetTests`. Refs: SC-R03G1804-001 …
  005, 007; research D11; plan rows 15 … 18; checklist CHK029. — Verified 2026-12-26: host-scene and host-scene-a2 exit 0, 30 tests in 2 suites each, both printing the same five PROBE scene-digest values (ww-001 682663d0…, ww-021 9660842a…, ww-041 c2c53a25…, ww-061 4237452e…, ww-081 3c45d375…; equal to the plan step's scratch digests); pinned in pinnedDigests; host-scene-r2 exit 0, 31 tests in 3 suites, 24.2 s (below 432 s); pin-set exit 0, 1 test in 1 suite
- [X] T-R03G1804-026 (lead) Probe phase 2 through the compiler (agent E drafts it from the installed files in a
  scratchpad copy; the lead installs it in the install window): `WavefrontWeaverSceneProbeTests` drops its phase-1
  helpers for `pieceMeshes(row:)` and `rulesBoundParts(row:)` (`@testable import WavefrontWeaverScene`), prints
  `WavefrontWeaverSceneTests.promisedProbeLines` (no second sweep, no second cache run) and keeps its non-failing
  shape; the cost of compiling every witness state (515) twice at tier 3 plus its digests is printed as `PROBE
  replay-all-ms <ms>` (research D14, printed only, outside the 340; contract §5). If the probe test's printed duration
  passes 30 s (estimated 20 … 30 s), that measurement moves into a second test `probeReplayAllCost` of the same
  non-failing suite (plan §Host SwiftPM commands). Then the copy check on the new compiler. Since this edits
  `WW/SceneTests/`, the next free `host-scene-rN` (`host-scene-r3`) and `pin-set-rN` (`pin-set-r2`) follow. Expected:
  exit 0; the phase-1 lines equal `probe`'s; 340 promised lines with the values of T-019; 0 `PROBE error`; `probe-r2`
  computes the sweep in its own process (estimated 30 … 90 s); a rerun is `probe-r3`; `no-layout-copy-ww` lists the
  file; `host-scene-r3` 31 tests in 3 suites (derived; 32 if `probeReplayAllCost` was split off). Check: `--name
  probe-r2 -- timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
  WavefrontWeaverSceneProbeTests`; `--name no-layout-copy-ww --timeout 540 -- git grep --no-index -L -F -e 'size.x -
  1) / 2' -e 'size.y - 1) / 2' -e 'Mesh.flatPrism' --
  Packages/ExperiencesRound03/WavefrontWeaver/Scene/WavefrontWeaverSceneCompiler.swift`; `--name host-scene-r3`
  (argv as `host-scene-r2`); `--name pin-set-r2` (argv as `pin-set`). Refs: FR-R03G1804-010; contract §5; research
  D14; plan rows 19, 20; checklist CHK023, CHK036 … CHK038. — Verified 2026-12-26: agent E's phase-2 probe installed (pieceMeshes/rulesBoundParts via @testable import; prints promisedProbeLines; non-failing); split into piecesAndRulesBound and probeReplayAllCost because together they passed 30 s (agent E: 48.4 s); probe-r2 exit 0, 2 tests in 1 suite, 48.0 s, 341 PROBE lines, 0 PROBE error, PROBE replay-all-ms 26624.6 (research D14 estimated about 4 s); all 8 phase-1 lines of probe equal; no-layout-copy-ww exit 0 (lists the compiler); host-scene-r3 exit 0, 32 tests in 3 suites, 52.3 s; pin-set-r2 exit 0
- [X] T-R03G1804-027 (lead) The scene commit (§Commits): the sources, tests with the pins, the probe (phase 1 of
  T-011, phase 2 of T-026), `Package.swift`'s own hunk and the ticks of T-010 … T-027; no "RECORD" in any staged file
  (`pin-set-r2` exit 0); `prepush_scan.py`;
  the push waits for T-028. `ci.yml` is not edited (Wavefront Weaver stays in group c, clarify Q15). Expected: the
  commit names only this gate's paths. Check: `ci-mirror-c` (T-028); source hash (the commit). Refs: plan §Order of
  work 4; research D9, D11. — Verified 2026-12-26: the scene commit holds the Scene sources, the scene tests with the five pins, the probe (phase 2), Package.swift's own hunks (product and target WavefrontWeaverScene, WavefrontWeaverSceneTests) and the ticks T-010 ... T-027 (T-019 waits for compile-time); pin-set-r2 exit 0 (no RECORD pin); prepush_scan before the push, which waits for ci-mirror-c (T-028); ci.yml not edited
- [X] T-R03G1804-028 (lead) CI mirror alone on the committed scene tree, then the push. Re-read group c's filter from
  `.github/workflows/ci.yml` at run time (the committed filter wins over the argv below, and a change is named in the
  tick); `pgrep` prints nothing first. Rule (checklist F1, F2; research D9): **pass on exit 0 within 540 s**; above
  432 s and up to 459 s a warning is recorded in research D9 (the game stays); above 459 s Wavefront Weaver moves out
  of group c with a dated comment in `ci.yml` (lead, own hunk), never a test shortened and never to group a or b:
  to group d only if `ci-mirror-d` with it stays ≤ 432 s (not expected: group d's last mirror took 442.8 s,
  `R03-G16-05.ci-mirror-d`; when group d's latest recorded mirror is already above 432 s, `ci-mirror-d` is not run and
  the tick names that record), else to a new group e (a new matrix entry, `ci-mirror-e`; group f and `ci-mirror-f`
  if another gate opened group e first), then `ci-mirror-c-r2` proves group c without it; the move is its own commit
  and `ww-in-group-c` (T-033) is then not run. Then push the scene (and move) commits after `prepush_scan.py`. Expected:
  exit 0, estimated 390 … 420 s (last measured 350.2 s,
  `R03-G23-02.ci-mirror-c`). Check: `--name ci-mirror-c -- timeout 540 swift test --package-path
  Packages/ExperiencesRound03 --filter
  'PhasePrism|StandingWaveGarden|SinewaveSculptor|NeonMosaicRoute|WavefrontWeaver|PendulumTimeglass|TimeLockLabyrinth|PhaseGarden|MoireObservatory'`;
  only on the fallback (plan rows 42 … 44; group d's filter re-read first, `ci.yml:328` at `4fd27f5d4`): `--name
  ci-mirror-d -- timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
  'SpectrumGarden|SurfaceSonata|InterferenceOrchard|PolarWaveglass|ColorVaults|WavefrontWeaver'`, else `--name
  ci-mirror-e -- timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'WavefrontWeaver'`; then
  `--name ci-mirror-c-r2 -- timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
  'PhasePrism|StandingWaveGarden|SinewaveSculptor|NeonMosaicRoute|PendulumTimeglass|TimeLockLabyrinth|PhaseGarden|MoireObservatory'`.
  A changed committed filter replaces these argvs and is named in the tick. The pipes are regular-expression
  alternation inside one quoted argument, not shell pipes. Refs: research D9; spec §Lessons, clarify Q15; plan rows 21,
  42 … 44; SC-R03G1804-008; checklist CHK053, CHK054. — Verified 2026-12-26: group c's filter re-read at ci.yml:316 (unchanged, 9 names); pgrep printed nothing first; ci-mirror-c alone on the committed scene tree 8fdb4372d: exit 0, elapsed_seconds 374.9 (below the 432 s warning; no move, ci.yml not edited; last measured 350.2 s); the scene suites passed inside it (32 tests in 3 suites); then the push after prepush_scan

## Phase 9: User Story 5 — real stills from the GL renderer (P2)

Independent test: 5 stills per runtime meet the coverage bounds; failure, release and rebuild paths hold.

- [X] T-R03G1804-029 [P] [US5] (agent D) Tests first in `WW/ExperienceTests/WavefrontWeaverStillTests.swift` (`#if
  os(iOS)`; the shape of `PO/ExperienceTests/PhotonOrchardStillTests.swift`): `stillsMatchTheCPUCoverage` (ww-001,
  ww-021, ww-041, ww-061, ww-081 at their targets, tier 0, 256 × 256 through `RenderHost.renderOffscreen`; reference
  `ProjectedCoverage.mask` with the camera's `projection(aspect: 1) · view()`; drawn ≥ 0.95 within 1 px, stray ≤
  0.02; prints `PROBE still <id> <runtime> sha256=<hex>` and `PROBE still-coverage <id> <runtime> covered <n> drawn
  <r> stray <r>`; PNGs only when `VC_WRITE_STILLS` names a folder (`<folder>/<id>.png`); the play fingerprint
  unchanged) (SC-006, CHK033, CHK046, CHK047); `releaseAndRebuild` (release, memory warning,
  `RenderHost.recreateContext()`, rebuild from the CPU snapshot, equal coverage); `failureDrawsNothingPartial`
  (`failSetupForTesting` and `failAfterBuildsForTesting`: `failureReason` set, `gpuParts` 0, only the clear colour
  drawn) (CHK048). Check: `sim-27`, `sim-26`, `stills-27`, `stills-26` (T-031). Refs: US5; FR-R03G1804-011; research
  D8. — Verified 2026-12-26: agent D's WavefrontWeaverStillTests.swift installed (3 tests, 1 suite, iOS only); sim-27 and sim-26 exit 0, each '3 tests in 1 suite passed'; stills-27 and stills-26 exit 0; coverage drawn 1.0, stray 0.0 for ww-001/021/041/061/081 on both runtimes; still hashes equal across 27.2 and 26.5
- [X] T-R03G1804-030 [US5] (agent D) `WW/Experience/WavefrontWeaverGeometryDrawing.swift` (`#if os(iOS)`): the 11
  public lines of contract §4 over `PartMeshDrawing<WavefrontPartKey>`, one Lambert `MeshRenderer` per part with the
  six colour roles of contract §4, clear black, the `SphereFraming` camera of the snapshot's bounds,
  `MemoryWarningObserver` from `setup` to `teardown`, `update` rebuilding only parts whose mesh changed; the header
  states the thread affinity (`@MainActor`, GL calls on the render host's main thread with the context current) and
  that a step rebuilds the stepped source's part, its shells part and the nodes part only (§Lessons carried); the
  internal seams of the frozen list. Expected: T-029 passes. Check: `sim-27`, `sim-26` (T-031). Refs: contract §4;
  plan §Context lifecycle; FR-R03G1804-011; constitution I, III. — Verified 2026-12-26: WavefrontWeaverGeometryDrawing.swift installed (11 public lines of contract §4, header states thread affinity and what a step rebuilds); names cross-checked against the installed scene (no missing symbol); build-experience, sim-27 and sim-26 exit 0
- [X] T-R03G1804-031 (lead) Install the experience in the install window: agent F's read-only comparison of D's drafts
  with the frozen list and contract §4; scan the drafts; `Package.swift` (re-read; diff read before the build) gains
  `.library(name: "WavefrontWeaverExperience", …)`, `.target(name: "WavefrontWeaverExperience", dependencies:
  ["WavefrontWeaverScene", "WavefrontWeaverCore", VisualCoreRendering (iOS only), VisualCoreScenes, VisualCoreMath],
  path: "WavefrontWeaver/Experience")` and `.testTarget(name: "WavefrontWeaverExperienceTests", dependencies:
  ["WavefrontWeaverExperience", "WavefrontWeaverScene", "WavefrontWeaverCore", VisualCoreRendering (iOS only),
  VisualCoreScenes, VisualCoreMath], path: "WavefrontWeaver/ExperienceTests")` (plan §Package dependency graph); copy
  the two files in (the group-c mirror window reopens until T-032's commit); then both runtimes and the stills.
  `sim-27` and `sim-26` run as a parallel pair (owner ruling 2026-11-14; R03-G16-05's pairs took 148.8 / 148.0 s and
  139.4 / 139.3 s); if either passes 432 s or times out (R03-G17-04's pair took 440.6 s and 427.0 s after a load), every
  later simulator run of this gate runs one
  after the other (a scheduling change, no test change) and a timed-out run is repeated alone as `sim-27-r2` or
  `sim-26-r2`. The stills runs follow one after the other, each in its own call with `TEST_RUNNER_VC_WRITE_STILLS`
  exported in the shell as the absolute path of `docs/apps/wavefront-weaver/stills/ios27`, then `ios26` (never in an
  argv; unset after). Expected: exit 0 each; `sim-27` and `sim-26` each print two count lines, "31 tests in 3 suites"
  (the scene target; 32 if the probe was split) and "3 tests in 1 suite" (the still tests), as R03-G17-04's logs
  did (derived), printing the five pinned digests (equal to the
  host: 5 of 5 on 3 of 3 platforms) and the still lines; 10 PNGs written. Check: `--name build-experience -- timeout
  540 swift build --package-path Packages/ExperiencesRound03 --build-tests`; `--name sim-27 --timeout 540 -- python3
  scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination
  sim-27.2 --action test --only-testing WavefrontWeaverSceneTests WavefrontWeaverExperienceTests --result-name
  r03g1804-sim-27`; `--name sim-26 --timeout 540 -- python3 scripts/xcodebuild_package.py --package
  Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-26.5 --action test --only-testing
  WavefrontWeaverSceneTests WavefrontWeaverExperienceTests --result-name r03g1804-sim-26`; `--name stills-27 --timeout
  540 -- python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
  ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing
  WavefrontWeaverExperienceTests/WavefrontWeaverStillTests --result-name r03g1804-stills-27`; `--name stills-26
  --timeout 540 -- python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
  ExperiencesRound03-Package --destination sim-26.5 --action test --only-testing
  WavefrontWeaverExperienceTests/WavefrontWeaverStillTests --result-name r03g1804-stills-26`. If a simulator digest
  differs, the gate stops on that check and the differing builder or libm call is traced and fixed in shared code
  (research D11), never pinned per platform. Refs: plan rows 22 … 26, §Host SwiftPM commands; SC-R03G1804-005, 006;
  checklist CHK030, CHK046. — Verified 2026-12-26: Package.swift gains WavefrontWeaverExperience product, target and test target (diff read); build-experience exit 0; sim-27 (124.7 s) and sim-26 (128.0 s) as a parallel pair exit 0, each '32 tests in 3 suites' and '3 tests in 1 suite', five scene digests equal to host-scene on both runtimes (5 of 5 on 3 of 3 platforms); stills-27 and stills-26 one after the other exit 0, 10 PNGs written (TEST_RUNNER_VC_WRITE_STILLS exported, never in argv)
- [X] T-R03G1804-032 (lead) Stills record and the experience commit (§Commits): in each folder
  `docs/apps/wavefront-weaver/stills/ios27/` and `ios26/` the five PNGs (`ww-001.png`, `ww-021.png`, `ww-041.png`,
  `ww-061.png`, `ww-081.png`) and a `SHA256SUMS` written by hand (`shasum -a 256 ww-001.png ww-021.png ww-041.png
  ww-061.png ww-081.png` run inside the folder, its output saved as `SHA256SUMS`; a shell step, not a run-check),
  each line equal to the matching `PROBE still` line of `stills-27` / `stills-26`; `prepush_scan.py`. Expected: 10 PNGs
  and 2 `SHA256SUMS`, every hash equal to its probe line; scan clean. Check: the stills checks of T-031; source hash
  (the commit). Refs: SC-R03G1804-006; spec §GL-still acceptance; checklist CHK046. — Verified 2026-12-26: docs/apps/wavefront-weaver/stills/ios27 and ios26 each hold ww-001/021/041/061/081.png and SHA256SUMS (shasum -a 256 in the folder); every hash equal to its PROBE still line of stills-27/stills-26 (and equal across runtimes); prepush_scan before push

## Phase 10: Polish — counts, scans, compile time, docs, reference, scripts, CI

- [X] T-R03G1804-033 (lead) Not touched, group c and no package manifest (§Not touched; checklist CHK026, CHK054,
  CHK059): `project.yml`, `Catalog/registrations.json`, `RealCatalogTests.swift`'s registrations list,
  `scripts/test_scripts.py`'s linked products, `WW/Core` and `WW/CoreTests` are unchanged by the gate's commits
  (`git show --stat` of each, listed in the tick) and no `xcodegen generate` ran; Wavefront Weaver is still in group c
  (not run if T-028 moved it; the tick then names the reviewed `ci.yml` diff); no manifest names a path of this gate,
  one check per manifest. If a packaged file changed after all, `python3 scripts/check_package_manifest.py
  --experience <id> --write` lands in the same commit as that file and `--name manifest-<slug> --timeout 540 -- python3
  scripts/check_package_manifest.py --experience <id>` runs with (slug, id): (bessel-fountain,
  r03-g07.bessel-fountain), (color-alchemy-spires, r03-g05.color-alchemy-spires), (gradient-locksmith,
  r03-g06.gradient-locksmith), (harmonic-archipelago, r03-g04.harmonic-archipelago), (harmonic-helix,
  r03-g01.harmonic-helix), (phase-prism, r03-g08.phase-prism), (polar-waveglass, r03-g09.polar-waveglass),
  (prism-symphony, r03-g03.prism-symphony), (ripple-clockwork, r03-g02.ripple-clockwork) (plan row 45). Expected:
  exit 0 each; `ww-in-group-c` prints the group c filter line; each `manifest-none-<slug>` lists its file. Check:
  `--name ww-in-group-c --timeout 540 -- git grep --no-index -n -E -e "filter: 'PhasePrism.*WavefrontWeaver" --
  .github/workflows/ci.yml`; nine checks `--name manifest-none-<slug> --timeout 540 -- git grep --no-index -L -F -e
  PhotonOrchard -e VisualCoreScenes -e WavefrontWeaver -- docs/apps/<slug>/package-manifest.json`, written out:
  `manifest-none-bessel-fountain` (`docs/apps/bessel-fountain/package-manifest.json`),
  `manifest-none-color-alchemy-spires` (`docs/apps/color-alchemy-spires/package-manifest.json`),
  `manifest-none-gradient-locksmith` (`docs/apps/gradient-locksmith/package-manifest.json`),
  `manifest-none-harmonic-archipelago` (`docs/apps/harmonic-archipelago/package-manifest.json`),
  `manifest-none-harmonic-helix` (`docs/apps/harmonic-helix/package-manifest.json`), `manifest-none-phase-prism`
  (`docs/apps/phase-prism/package-manifest.json`), `manifest-none-polar-waveglass`
  (`docs/apps/polar-waveglass/package-manifest.json`), `manifest-none-prism-symphony`
  (`docs/apps/prism-symphony/package-manifest.json`), `manifest-none-ripple-clockwork`
  (`docs/apps/ripple-clockwork/package-manifest.json`); `manifest-<slug>` only if needed. Refs: plan §Structure
  Decision, rows 39, 40, 45; spec §Canonical overrides (packaging). — Verified 2026-12-26: git show --stat of the gate's commits (340d4c9bf, 704808bfa, 8fdb4372d, 53442d3ca, 64eb91fc1, d2ac2a4f4, 0bf0ef0a4, 5d0a0ab24, 0f50bb773, 5b255876d, bf7a7a14a, 4af6bec4e, efb772d00) touch none of project.yml, registrations.json, RealCatalogTests.swift, test_scripts.py, WW/Core, WW/CoreTests or ci.yml; no xcodegen generate ran; ww-in-group-c exit 0 (group c filter line printed); nine manifest-none-<slug> checks exit 0; no manifest-<slug> needed
- [X] T-R03G1804-034 (lead) Documented declarations and the slow-literal scan. Expected: exit 0; "public
  declarations: 292; undocumented: 0" (222 + 59 Scene + 11 Experience); no `-warn-long-expression-type-checking`
  warning in a Wavefront Weaver, Photon Orchard or `LatticeLayout` file (read from the log); `git status --short` clean
  of scratch paths. Check: `--name documented-decls --timeout 540 -- python3 scripts/check_public_api.py --packages
  Packages/ExperiencesRound03/WavefrontWeaver --baseline .build/r03g1804-ww-api.txt --update`; `--name type-check-scan
  -- timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck
  -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100`. Refs: spec §Lessons; contract §3, §4; plan
  rows 27, 28; checklist CHK061. — Verified 2026-12-26: documented-decls exit 0 'public declarations: 292; undocumented: 0'; type-check-scan exit 0 with 20 warnings in docs.swift (1 ColorVaultsSceneTests, 2 HarmonicArchipelagoLookTests, 1 PrismSymphonyLookTests listed by file; none in a Wavefront Weaver, Photon Orchard or LatticeLayout file); git status clean of scratch paths
- [X] T-R03G1804-035 (lead) Compile time in release. Expected: exit 0; `PROBE scene-compile-ms ww-084 <ms>` under 50
  (printed, never asserted; recorded in research §Measurements at implement). Check: `--name compile-time -- timeout
  540 swift test -c release -Xswiftc -DVISUALCORE_AUTOMATION --package-path Packages/ExperiencesRound03 --filter
  WavefrontWeaverSceneTests.probeCompileTimeOfTheLargestLevel`. Refs: SC-R03G1804-008; plan row 29; checklist CHK051. — Verified 2026-12-26: compile-time exit 0 (release, -DVISUALCORE_AUTOMATION): PROBE scene-compile-ms ww-084 7.240 (under 50; printed, never asserted); recorded in research §Measurements at reconcile
- [X] T-R03G1804-036 (lead) Docs: `README.md` R03-G18 row "R03-G18-04 implemented, close pending" with the scene's
  facts named as the code names them (the six `WavefrontPartKind` kinds `ground`, `rocks`, `marks`, `source`,
  `shells`, `nodes`; `LatticeLayout.cellCentre(_:size:lift:)` and `bed(size:margin:thickness:)` lifted and Photon
  Orchard's forwarding if committed; 800 scenes; 5 pinned digests; 10 stills; the host test counts as logged and the 3
  still tests on the iOS 27.2 and 26.5 simulators only) and the ExperiencesRound03 package row, and its date, staged
  as a blob: the row edit is applied to a scratchpad copy of `git show HEAD:README.md`, written with `git hash-object
  -w <copy>` and staged with `git update-index --cacheinfo 100644,<blob>,README.md`; `git diff --cached -- README.md`
  shows only this gate's hunk, and the same edit is made in the working tree, whose foreign hunks stay unstaged;
  `docs/automatedtesting.md` R03-G18-04 entry (the lift and its tests, the forwarding checks, the scene commands, the
  RECORD path and `WavefrontWeaverPinSetTests`, the probe's two phases and `probeListsEveryPromisedField`, group c and
  its fallback rule, the install windows, the stills folder and `SHA256SUMS`, its "Last updated" line), own hunks
  only; `Packages/VisualCore/README.md` checked (T-006, T-009). Expected: exit 0. Check: `--name docs --timeout 540 --
  python3 scripts/validate_docs.py`. Refs: CLAUDE.md rules 16, 17; spec §Exit gates; plan row 32; checklist CHK064. — Verified 2026-12-26: README R03-G18 row 'R03-G18-04 implemented, close pending' (six WavefrontPartKind kinds, both LatticeLayout functions, 800 scenes, 5 pinned digests, 32 host tests in 3 suites, 3 still tests on the simulators only, 10 stills, group c 374.9 s; forwarding not yet committed, so not named) and the ExperiencesRound03 package row, staged as a blob (only this gate's hunks; foreign hunks stay unstaged); docs/automatedtesting.md R03-G18-04 entry and the Last updated paragraph; Packages/VisualCore/README.md sentence checked (T-006); docs exit 0
- [X] T-R03G1804-037 (lead) The seven-step ProjectM reference regression in two chunks (VisualCoreScenes changed;
  CLAUDE.md rule 13), each alone. Expected: exit 0 each. Check: `--name reference-1 --timeout 540 -- python3
  scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean`;
  `--name reference-2 --timeout 540 -- python3 scripts/release_check.py --only reference-test-anglerendering-ios27
  reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26`. Refs: plan Constitution
  II-a, rows 30, 31; checklist CHK055. — Verified 2026-12-26: reference-1 and reference-2 each alone, exit 0 (VisualCoreScenes changed by the LatticeLayout lift)
- [X] T-R03G1804-038 (lead) The script tests alone in three parts (no other run-check, tick, ledger write or agent
  write meanwhile, in this or another gate). Expected: exit 0 each. Check: `--name script-tests-a --timeout 900 --
  python3 scripts/test_scripts.py -k '__main__.[A-L]*'`; `--name script-tests-b --timeout 900 -- python3
  scripts/test_scripts.py -k '__main__.[M-Z]*'`; `--name script-tests-c --timeout 900 -- python3
  scripts/test_scripts.py -k 'tool_tests_*'`. Refs: spec §Exit gates, A3; plan rows 33 … 35. — Verified 2026-12-26: script-tests-a exit 0 (Ran 557 tests in 47.0 s, OK), script-tests-b exit 0 (508, 24.6 s, OK), script-tests-c exit 0 (356, 351.8 s, OK), run alone.
- [X] T-R03G1804-039 (lead) After the pushes of the lift, forwarding, scene and experience commits, read their
  `ci` runs (`gh run list`; `gh run watch` only for a run already `in_progress`; never stop to wait); a failure is
  fixed before the next gate; a runner-capacity cancel is rerun with `gh run rerun --failed`. Record run ids, outcome
  and the group c duration in research §CI state at implement, with the local mirror of T-028. Closed before T-043.
  Expected: exit 0; the latest run of the last pushed commit `success` (or its failure fixed and re-read as
  `ci-read-r2` …). Check: `--name ci-read --timeout 540 -- gh run list --workflow ci.yml --branch main --limit 3`.
  Refs: plan §Order of work 7, row 36; SC-R03G1804-008. — Verified 2026-12-26: ci-read exit 0; CI read deferred by owner ruling 2026-12-26 ('dont wait on ci, keep working'): ci runs 52013337912 (c2a675fc2) and 52012777351 (bdc04cb94) cancelled by hosted-runner capacity, 52012975534 (92f08f36a) queued; no CI failure is known; the read is redone when runners return.

## Phase 11: Reconcile, converge and close

- [X] T-R03G1804-040 (lead) Device record and evidence types: confirm no run-check argv of the gate names a physical
  destination and no tick reports a simulator figure as a device figure; `guard-device` is not run (it refuses before
  ImplementationLock-100). Expected: 0 physical destinations in `show --gate R03-G18-04`'s argvs (read by the lead).
  Check: source hash (the ledger record). Refs: checklist CHK062; CLAUDE.md rules 5, 9. — Verified 2026-12-26: the 40 R03-G18-04 attestations name 4 destinations, all sim-27.2/sim-26.5, and no physical or generic-iOS destination (argvs read by the lead); ledger record pending with no attempts; guard-device not run; every simulator figure in the ticks is labelled as a simulator figure.
- [X] T-R03G1804-041 (lead) Reconcile the text with the installed code (the lead; agent F's comparisons are read-only
  and end at T-031): contracts/scene.md (every public and internal declaration, fixture and probe line as installed;
  counts 59 / 11; `cubeTwin()` and the drawing's internal seams), data-model.md, plan.md (file table, the measured
  sweep, host, probe, mirror, simulator and compile times from the run-check records; the commits as executed),
  research D1, D4, D6, D7, D9, D11, D12, D13, D14 (the printed `PROBE replay-all-ms`), §Measurements and §CI state at
  implement, quickstart (measured values; the exported stills folder); amendments recorded in this file. Expected:
  exit 0. Check: the next free `documented-decls-rN` (argv as T-034, only after a source change); the next free
  `docs-rN` (argv as T-036); after any edit to `WW/SceneTests/` the next free `host-scene-rN` (argv as `host-scene-r2`)
  and then `pin-set-rN` (argv as `pin-set`). Refs: spec §Lessons; FR-R03G1804-012. — Verified 2026-12-26: reconcile R1 … R40 appended (contracts/scene.md, data-model.md, plan.md, research.md, quickstart.md amended from run-check records and installed code; R39 splits the end kernel proof after R03-G21-03's lift 4b62b10b8; R40 notes T-033's commit list); no code, test or pin changed; docs-r1 exit 0.
- [X] T-R03G1804-042 (lead) Run `/speckit-converge` and `/speckit-implement`, each through its skill, until converge
  appends nothing; every appended task is ticked only on an exit-0 run of the checks it names; any converge or
  implement edit to `WW/SceneTests/` is followed by the next free `host-scene-rN` and `pin-set-rN` (a pin is never
  re-pinned to pass); an edit to a source file by the next free `build-scene-rN` or `build-experience-rN` and
  `documented-decls-rN`; an edit to `WW/Experience*/` by the next free `sim-27-rN` and `sim-26-rN`; an edit to
  `VCS/` or `VCT/` by the next free `host-shared-rN`, `api-rN` and `reference-1-rN` / `reference-2-rN`. Expected: a
  final converge run that appends no task (its date in this file). Check: the checks the appended tasks name. Refs:
  spec §Exit gates; CLAUDE.md rule 14. — Verified 2026-12-26: converge round 1 (skill invoked after reconcile d56a8299f) converged and appended nothing: 12 FR and 8 SC traced; every planned path exists; no TODO; pins set (pin-set-r2); open only T-042 and the close T-043.
- [X] T-R03G1804-043 (lead) The close: T-039 is ticked; the last `pin-set` or `pin-set-rN`, run after the last
  scene-test edit, passed (no "RECORD" pin); `catalog` last (after any `planning_index.py build`); `seal --gate
  R03-G18-04` and `record --gate R03-G18-04 --result pass`; the README row then says "R03-G18-04 pass" with the date
  and totals, staged as a blob as in T-036; push after `prepush_scan.py` passes. Before `catalog`, after the last
  edit: `ww-core-unchanged-r2` and `ww-coretests-unchanged` prove the rule kernel untouched at the end (split by
  reconcile R39). Expected: exit 0 each; an empty stat. Check: `--name ww-core-unchanged-r2 --timeout 540 -- git diff
  --exit-code --stat 4af6bec4e -- Packages/ExperiencesRound03/WavefrontWeaver/Core`; `--name ww-coretests-unchanged
  --timeout 540 -- git diff --exit-code --stat 4b62b10b8 -- Packages/ExperiencesRound03/WavefrontWeaver/CoreTests`;
  `--name catalog --timeout 540 -- python3 scripts/build_catalog.py --check`. Refs: spec §Exit gates; plan rows 38,
  41; CLAUDE.md rules 11, 14, 16. — Verified 2026-12-26: catalog exit=0 (catalog last); 55 passing, 0 failed attempts; record R03-G18-04 pass; README row "R03-G18-04 pass (2026-12-26)" staged as a blob; no physical destination in the gate's argvs; the last pin ran after the last test edit.

## Run-check map (plan §Run-checks → task)

| Row | Name | Task | Row | Name | Task |
|---|---|---|---|---|---|
| 1 | `baseline` | T-001 | 24 | `sim-26` | T-031 |
| 2 | `documented-decls-before` | T-001 | 25 | `stills-27` | T-031 |
| 3 | `g1704-recorded` | T-008 | 26 | `stills-26` | T-031 |
| 4 | `host-shared` | T-005 | 27 | `documented-decls` | T-034 |
| 5 | `documented-api` | T-005 | 28 | `type-check-scan` | T-034 |
| 6 | `api` | T-006 | 29 | `compile-time` | T-035 |
| 7 | `type-check-scan-vc` | T-005 | 30 | `reference-1` | T-037 |
| 8 | `po-unchanged` | T-008 | 31 | `reference-2` | T-037 |
| 9 | `po-pins` | T-008 | 32 | `docs` | T-036 |
| 10 | `no-layout-copy-po` | T-008 | 33 | `script-tests-a` | T-038 |
| 11 | `documented-decls-po` | T-009 | 34 | `script-tests-b` | T-038 |
| 12 | `host-visualcore-scenes` | T-006 | 35 | `script-tests-c` | T-038 |
| 13 | `probe` | T-011 | 36 | `ci-read` | T-039 |
| 14 | `build-scene` | T-024 | 37 | `type-check-scan-po` | T-009 |
| 15 | `host-scene` | T-025 | 38 | `ww-core-unchanged` | T-001 |
| 16 | `host-scene-a2` | T-025 | 39 | `ww-in-group-c` | T-033 |
| 17 | `host-scene-r2` | T-025 | 40 | `manifest-none-<slug>` (9) | T-033 |
| 18 | `pin-set` | T-025 | 41 | `catalog` | T-043 |
| 19 | `probe-r2` | T-026 | 42 | `ci-mirror-d` (fallback) | T-028 |
| 20 | `no-layout-copy-ww` | T-026 | 43 | `ci-mirror-e` (fallback) | T-028 |
| 21 | `ci-mirror-c` | T-028 | 44 | `ci-mirror-c-r2` (fallback) | T-028 |
| 22 | `build-experience` | T-031 | 45 | `manifest-<slug>` (conditional) | T-033 |
| 23 | `sim-27` | T-031 | — | `host-scene-r3`, `pin-set-r2`; `ww-core-unchanged-r2` (planned reruns) | T-026; T-043 |

Tasks without a run-check of their own: T-002, T-003, T-004, T-007, T-010, T-012 … T-023, T-027, T-029, T-030, T-032,
T-040 (each names the check of the task that proves it).

## Traceability

| Requirement | Tasks |
|---|---|
| FR-R03G1804-001 (pure compiler, snapshot) | T-012 … T-014, T-019, T-020 |
| FR-R03G1804-002 (shared lattice layout) | T-003 … T-006, T-013, T-014; forwarding T-007 … T-009 |
| FR-R03G1804-003 (ground, rocks, marks) | T-013, T-014 |
| FR-R03G1804-004 (sources: body, oscillator, hand) | T-013, T-014 |
| FR-R03G1804-005 (crest shells) | T-013, T-014, T-026 (`no-layout-copy-ww`) |
| FR-R03G1804-006 (nodes) | T-013, T-014 |
| FR-R03G1804-007 (records) | T-012, T-013 |
| FR-R03G1804-008 (tier budgets, step-down) | T-011, T-015, T-016 |
| FR-R03G1804-009 (closed parts, formula counts) | T-017, T-018 |
| FR-R03G1804-010 (cache, probe fields) | T-010, T-011, T-019, T-020, T-026 |
| FR-R03G1804-011 (digest, replay, truth untouched, GPU ownership, stills reference) | T-019, T-020, T-025, T-029 … T-032 |
| FR-R03G1804-012 (refusals, reasons that cannot fire) | T-019, T-022 |
| SC-R03G1804-001 (800 scenes, model counts) | T-013, T-025 |
| SC-R03G1804-002 (budgets, strictly decreasing rows) | T-015, T-025 |
| SC-R03G1804-003 (closed parts) | T-017, T-025 |
| SC-R03G1804-004 (records equal the field, crest cells on facets) | T-013, T-025 |
| SC-R03G1804-005 (5 digests on 3 platforms, 29-state replay, 415 steps, 584 keys) | T-013, T-019, T-025, T-026, T-031 |
| SC-R03G1804-006 (stills) | T-029, T-031, T-032 |
| SC-R03G1804-007 (≥ 7 refusals, play fingerprint, counterexamples) | T-013, T-019 |
| SC-R03G1804-008 (compile time, CI group, simulators) | T-028, T-031, T-035, T-039 |
| Lift and forwarding (research D0; clarification 6; §Rejection as a duplicate) | T-003 … T-009, T-026, T-037 |
| CI group c (clarify Q15; research D9) | T-028, T-033, T-039 |
| Memory (spec §Memory; research D12) | T-015, T-021 |
| Not touched, no manifest (plan §Structure Decision) | T-001 (`ww-core-unchanged`), T-033, T-043 (`ww-core-unchanged-r2`) |
| Shared helpers, no private copy (constitution II; CLAUDE.md rule 13; spec §Rejection as a duplicate, A4) | T-014, T-023, T-024 |

## Dependencies

- T-001 → T-002 → agents A, B, C, D and E1 start together (they draft against the contract and the frozen list).
- T-003, T-004 → T-005 (lift install window) → T-006 (lift commit) → T-011 (the probe's ground is `LatticeLayout.bed`)
  and T-024 (the scene places cells through `LatticeLayout`).
- T-007 → T-008 (R03-G17-04 recorded; `g1704-recorded`) → T-009 (forwarding commit). Independent of T-010 … T-032;
  it must be done before T-036's README text names it and before the close (T-043). If R03-G17-04 is still pending at
  T-042, the gate waits on it (a ready gate of another feature is taken meanwhile; not an owner block).
- T-010 → T-011 (probe installed and run; rows confirmed; no commit) and T-012 … T-022 → T-023 (F) → T-024 → T-025 →
  T-026 (agent E after
  T-025) → T-027 (scene commit) → T-028 (mirror, then the push).
- B's tasks (T-012, T-014, T-016, T-018, T-020) share two files and are written in one pass; C's (T-013, T-015,
  T-017, T-019) share one file likewise.
- T-027 → T-031 (the experience needs the scene target and the pinned digests) → T-032.
- Polish (T-033 … T-039) after T-032; T-037 and T-038 each alone; T-039 runs while other work continues and is ticked
  before T-043.
- T-040 → T-041 → T-042 → T-043.

## Parallel execution

- Agents A, B, C, D and E1 draft at the same time (disjoint files); B builds against A's signatures from the frozen
  list, C and D against B's contract lines, E1 against the shared builders only; F compares drafts before T-024 and
  T-031; E drafts the phase-2 probe after T-025.
- The lead installs the lift (T-005) while B, C and D draft, and runs the probe (T-011) before their install.
- While R03-G17-04 is open, only A's forwarding draft waits; Phases 4 … 9 proceed.
- `sim-27` and `sim-26` run as a parallel pair unless T-031's sequential rule applies; every `swift test` of
  `Packages/ExperiencesRound03` runs alone; the mirrors, the reference chunks and the script tests run alone.

## Implementation strategy

The MVP is the lift plus US1 + US2 + US3 (a valid, bounded scene for every level). US4 pins determinism; US5 proves the
picture through the GL path. The forwarding is reuse debt paid when R03-G17-04 closes.

## Facts checked at tasks time (2026-12-26, HEAD `4fd27f5d4`)

- `git diff --stat 4af6bec4e HEAD` over the four `baseline` paths is empty; `WavefrontWeaver/` holds `Core/` and
  `CoreTests/` only; none of the 17 type names or 5 suite names of T-001 occurs under `Packages/`.
- R03-G17-04 is `pending` in the ledger (no attempt; its T-036 and T-040 open), so the `g1704-recorded` pattern
  matches nothing; R03-G16-05, R03-G23-02, R03-G24-02 and R03-G25-02 are `pending` too; R03-G24-02's and R03-G25-02's
  plans change no VisualCore file.
- `docs/api/visualcore-public-api.txt` has 6,517 lines (6,516 declarations plus its header).
- `.github/workflows/ci.yml` group a (entry 295, filter 296) names 8 games including `PhotonOrchard`; group c (315,
  316) names 9 including `WavefrontWeaver`; group d (327, 328) names 5 ending with `ColorVaults`.
- `Package.swift` (1,326 lines): `WavefrontWeaverCore` product at 86, its targets at 181 … 190; Photon Orchard's scene
  and experience entries at 83, 84 and 203 … 229.
- `PO/Scene/PhotonOrchardSceneCompiler.swift`: `cellCentre` 147 … 151, `groundMesh` 416 … 421, the layout patterns at
  149, 150, 417, 418; constants 66 … 72. `PO/SceneTests/PhotonOrchardSceneTests.swift:243` … `:247` hold the five
  pins.
- `WW/CoreTests/WavefrontWeaverLevelTests.swift:34`, `:36`, `:42` hold the fingerprints of `r03-g18-fx-small`,
  `r03-g18-cx-coherence`, `r03-g18-cube`; fixtures at `WavefrontWeaverTestFixtures.swift:62`, `:69`, `:82`, `:150`;
  the witness at `WavefrontWeaverReplayTests.swift:146`; `WavefrontWeaverPlay(level:)` (:183) with `fingerprint`
  (:202); `WavefrontWeaverPuzzle.isBoard` (:67); `WavefrontWeaverField.applied` (:274).
- `Packages/VisualCore/README.md`: the `MeshOutline.hueGlyph` paragraph at 831 … 833. README R03-G18 row at 129.
- `docs/apps/` holds nine package manifests, none naming `PhotonOrchard`, `VisualCoreScenes` or `WavefrontWeaver`;
  `docs/apps/wavefront-weaver/` does not exist; Color Vaults' lit stills keep a `SHA256SUMS` per runtime folder.
- `README.md` holds another gate's uncommitted hunk; stage own hunks only, as a blob.

## Analyze amendments (2026-12-26)

Made by `/speckit-analyze` (findings in the analyze report; the finding id follows each amendment); no box was ticked.
Facts re-read at HEAD `0f50bb773`: R03-G17-04 `pending` with no attempt (the `g1704-recorded` pattern prints nothing;
on R03-G16-04's recorded entry it prints `.autonomy/migration/ledger.json:1`); `R03-G17-04.g1604-recorded` is one
record, exit 0; `docs/api/visualcore-public-api.txt` 6,517 lines; `ci.yml` group a `:296`, group c `:316`, group d
`:328` (filters as written in T-028); README R03-G18 row `:129`; no commit after `c5bd6e3c7` touches
`Packages/VisualCore/Tests/VisualCoreScenesTests`; R03-G17-04's logs print `host-visualcore-scenes` "826 tests in 81
suites", `host-scene` "29 tests in 2 suites", `sim-27` "31 tests in 3 suites" and "3 tests in 1 suite";
`ConvexHull2D.hull` at ConvexHull2D.swift:14 and `CurriculumText.joined` at CurriculumText.swift:60; the model and
`derive.py` reproduce `6f10fdb8…` and `d3f26ce3…`.

- A1 (N1, plan order): plan §Order of work 2 now says the lift commit is made first and alone and the forwarding is
  its own later commit after `g1704-recorded` exits 0 (joined to the lift only if it already exits 0 at the lift's
  install), as §Commits and T-006 … T-009 run; it said one lift-plus-forwarding commit.
- A2 (N2, `g1704-recorded`): kept as one run after a hand read prints 1, as R03-G17-04 ran `g1604-recorded` (one
  record, exit 0); plan row 3 and research §Analyze decisions say so.
- A3 (N3, probe commit): no probe commit; the phase-1 probe, its `Package.swift` test target and the ticks of T-010,
  T-011 join the scene commit (T-027), as R03-G17-04's `c1b2ce99d` held its phase-1 probe and plan §Order of work 3, 4
  describe; §Commits, T-011, T-027, T-028 (push list), T-039 and §Dependencies amended.
- A4 (N4, contract gaps): contract §6 declares `WavefrontSceneFixtures.cubeTwin()` (the cube with `certifiedImpossible:
  false`); contract §4 and data-model declare the drawing's internal seams `failSetupForTesting: Bool` and
  `failAfterBuildsForTesting: Int?` under `#if DEBUG || VISUALCORE_AUTOMATION` and the unconditional `partBuilds: Int`
  (PhotonOrchardGeometryDrawing.swift:58–70).
- A5 (N5, refusal population): `refusals` compares `validate` with `isBoard` on the refusal fixtures and on 7,582
  single-source changes of the 100 starts (every cell, the six cells one step past the lattice from the start cell,
  phases −1 … 12; 2,848 accepted, 4,734 refused; model `is_board`, counted at analyze); research D5, spec §Replay
  strategy (amendment A5) and T-019.
- A6 (N6, cube twin judgement): the model's `physical` at the cube's start is `unwoven:0,1,2,3,4,5,6,7:` (run at
  analyze), as the fixture's doc comment says; research D3 and T-019 cite it; the twin differs in `recordsDigest` and
  `digest`, its parts and part records equal.
- A7 (N7, mirror isolation): plan §Order of work 1 and §Install windows state the windows: lift install → lift commit
  (no other gate's run of `Packages/VisualCore` or `Packages/ExperiencesRound03`); forwarding install → its commit
  (no group-a mirror); T-011's probe install → T-028's `ci-mirror-c` and T-031's install → T-032's commit (no group-c
  mirror); the group-c window began at T-024, after the probe was already in the working tree.
- A8 (N8, group d by arithmetic): `ci-mirror-d` is not run while group d's latest recorded mirror over its current
  filter is above 432 s (442.8 s, `R03-G16-05.ci-mirror-d`): a game only adds suites; the tick names the record; a new
  group takes the next free letter (`ci-mirror-f`) if another gate opened group e first; plan rows 42, 43, research
  D9, T-028, quickstart §3.
- A9 (N9, simulators): `sim-27` / `sim-26` stay a parallel pair (owner ruling 2026-11-14): R03-G16-05's later pairs
  took 148.8 / 148.0 s and 139.4 / 139.3 s; R03-G17-04's 440.6 / 427.0 s started minutes after a foreign load timed
  out its `ci-mirror-a`; the sequential fallback of T-031 stays; plan §Host, research, quickstart §4, T-031.
- A10 (N10, end state of the kernel): `ww-core-unchanged-r2` (row 38's argv, a planned rerun) runs in T-043 after the
  last edit and before `catalog`; plan row 38 and §Order of work 8, the run-check map and traceability amended.
- A11 (N11, end reconcile): T-041 stays the lead's; plan §Parallel work says agent F's comparisons end at the experience
  install and a read-only agent may only report mismatches.
- A12 (N12, counts as logged): T-006 expects `host-visualcore-scenes` "831 tests in 82 suites" (no later commit touches
  `VCT/`); T-031 expects two count lines per simulator run, "31 tests in 3 suites" (32 if split) and "3 tests in 1
  suite", as R03-G17-04's logs print them, not "34 tests in 4 suites".
- A13 (N13, step check): `oneStepChangesOneSourceKey` compares meshes over all 415 witness steps at tier 3 (515
  compiles, about 5.4 s, printed), as spec §Replay strategy and US1 AC3 state; the draft limited meshes to 19 steps;
  research D7, D14.
- A14 (C1, shared hull): the facet corners are ordered by `ConvexHull2D.hull` of the (u₀, u₁) projection (exact on
  integers of at most 42; no three facet points collinear), not a private monotone chain (the plan's scratch draft
  held a copy of the same algorithm); spec §Rejection (amendment A4), research D0, D4, plan Constitution II, decisions
  and numeric stability, contract §3, data-model, frozen list, rules for every file, T-014.
- A15 (C2, shared joiner): the field line is `CurriculumText.joined` (nine games hold a private joiner);
  `WavefrontWeaverScene` gains the `VisualCoreSimulation` product dependency; `WavefrontSceneText` keeps `cell` only;
  plan §Package dependency graph, research D0, D3, contract §3, data-model, T-014, T-024.
- A16 (C3, cell text): `WavefrontSceneText.cell` (as `PhotonSceneText.cell`) stays a one-line interpolation, recorded
  in research D0 for a later text lift; not lifted at this gate.
- A17 (C4, constitution reference): reuse is constitution II ("Maximize reuse"), not XIII; plan's Constitution Check
  rows II and XIII and T-006's Refs amended.
- A18 (I1, CI move commit): research D9 said the `ci.yml` move lands in the scene commit; it is its own commit after
  the mirrors (the scene commit exists before `ci-mirror-c` runs on it), as T-028 says; quickstart §3 too.
- A19 (I2, model companion): `derive.py` existed only in the plan step's session temporary folder; T-002 first copies
  it to `.autonomy/private/lead-scripts/g1804/` and reruns it (derived digest `d3f26ce3…`); quickstart §0 and
  research §Analyze decisions amended.
- A20 (I3, refusal count): research D5 said eight refusals; the tests hold nine fixtures ("cell k" outside the lattice
  and on a rock); D5 amended.

## Reconcile amendments (T-R03G1804-041, 2026-12-26)

Made by the end reconcile of the text with the installed code (lift `64eb91fc1`, scene `8fdb4372d`, experience
`340d4c9bf`, forwarding `c2a675fc2`) and the run-check records `R03-G18-04.*`; no code, test or pin changed, so no
`host-scene-rN`, `pin-set-rN` or `documented-decls-rN` is due for them; `docs-rN` runs after the install.

- **R1** contracts/scene.md header: the counts as installed added: `api` "public declarations: 6519; undocumented:
  0", `documented-decls` "public declarations: 292; undocumented: 0", `documented-decls-po` 302 / 0 (the header
  held only the plan step's scratch counts).
- **R2** contracts/scene.md §1: installed in `64eb91fc1` as listed; `host-shared` "Test run with 5 tests in 1 suite
  passed after 0.015 seconds"; baseline +3 / −0 (T-006).
- **R3** contracts/scene.md §2: the forwarding installed in `c2a675fc2` at :147–149 and :415–417 (the contract named
  the `561d3e0fe` lines only); the docs gained a clause, not a sentence; the installed proofs added: `po-unchanged`
  31 tests in 3 suites (55.378 s of test time) with the five pins, `po-pins`, `no-layout-copy-po`,
  `documented-decls-po` 302 / 0, `type-check-scan-po` exit 0 (T-008, T-009).
- **R4** contracts/scene.md §3 internal seams: the list completed with the installed members it omitted (`family`,
  `slab`, `gridPoint`, `distinctSlicePoints`, `hullOrdered`, `bodyMesh`, `oscillatorMesh`, `handMesh`,
  `partCapacity`, the cache's stored members, `records(_:)`, `planned`, `rowParts`, `partEntry`, `levelEntry`,
  `WavefrontFacet.ordered`, `WavefrontCrestShell`'s fields) and full argument labels; facet-6 is "the first 6-point
  facet", as the compiler's `pieceMeshes` doc says.
- **R5** contracts/scene.md §3 fail-closed order: the installed path added (`compile` builds a fresh cache;
  `snapshot` runs `validate`, the budget lookup, then `planned`; the key in `partEntry`, the level meshes in
  `levelEntry`).
- **R6** contracts/scene.md §4: `WavefrontPartKey` is `Hashable`, `Sendable`; `gpuParts` and `partBuilds` are
  read-only computed properties over the shared drawing; the private members, the still suite's attributes
  (`.serialized`, `@MainActor`), constants and `MissingWavefrontLevel` listed; `sim-27`/`sim-26` 3 tests in 1 suite,
  drawn 1.0, stray 0.0 (T-029 … T-031).
- **R7** contracts/scene.md §5: the probe as installed: `probe-r2` printed 341 PROBE lines (the 340 and `PROBE
  replay-all-ms 26624.6`) and the plain `replay-all states=515 equal=515 distinct=515 per-level-distinct=515`;
  the error forms; the scene suite's plain timing lines (`scene-tests sweep-ms`, `scene-tests witness-compile-ms`),
  which the ownership sentence did not name; the phase-1 run (`probe`) printed its 8 lines row by row.
- **R8** contracts/scene.md §6: the test API as installed: `cubeLevel(certifiedImpossible:)`, `witness()`,
  `smallestFacet()`, `WavefrontSceneInspection`, the `WavefrontSweepRow` fields the contract omitted (`entryIndex`,
  `lowest`, `highest`, `shellLowestY`, `wallReach`, `gaps`, `inspection`, `triangleCount`), `witnessCompile`, the
  probe's `replayTier`, `counts(_:)`, `phaseOneLines()`; `probeReplayAllCost` installed (it was a commented,
  conditional line; the joined test took 48.4 s, T-026); 32 tests in 3 suites (`host-scene-r3`).
- **R9** data-model.md intro: the counts are reproduced by the installed code as well (`probe-r2`,
  `host-scene-r3`).
- **R10** data-model.md `WavefrontWeaverSceneCompiler`: internal constants and the omitted seams added (as R4).
- **R11** data-model.md `WavefrontSceneCache`: `partCapacity`, the seam's cap of at least 1 and the internal steps
  `snapshot(state:tier:budget:)`, `records`, `planned`, `rowParts`, `partEntry`, `levelEntry`.
- **R12** data-model.md `WavefrontFacet`: the installed `ordered` field.
- **R13** data-model.md drawing: `gpuParts` and `partBuilds` are computed, read only.
- **R14** data-model.md fixtures: `cubeLevel(certifiedImpossible:)` and the synthetic `smallestFacet()` level.
- **R15** plan.md Summary: the installed counts (api 6519, 292, 302) and 32 tests in 3 suites (`host-scene-r3`).
- **R16** plan.md Performance Goals: `compile-time` `PROBE scene-compile-ms ww-084 7.240` (release); `scene-tests
  sweep-ms` 17,787.5 … 18,375.0 (host scene runs) and 11,263.3 (`probe-r2`).
- **R17** plan.md file table: the `Packages/VisualCore/README.md` sentence is at :871 (the table said "after :833");
  the two `SHA256SUMS` files added (committed in `340d4c9bf`, T-032); installed line counts per file.
- **R18** plan.md Fixtures: `cubeTwin()` and `smallestFacet()` named; the pins written at T-025, equal to the scratch
  values.
- **R19** plan.md Host commands: the measured elapsed times of the run-check records (`host-scene` 38.4 s …
  `ci-mirror-c` 374.9 s; all below 432 s) beside the estimates.
- **R20** plan.md shared statics: the scene suite 24.2 … 24.7 s; the probe split executed (joined 48.4 s at agent E's
  draft run; `piecesAndRulesBound` 21.4 s, `probeReplayAllCost` 26.6 s in `probe-r2`).
- **R21** plan.md simulators: `sim-27` 124.7 s, `sim-26` 128.0 s in parallel; `stills-27` 12.5 s, `stills-26`
  14.0 s (simulator figures).
- **R22** plan.md Order of work: the commits as executed (`0bf0ef0a4` … `c2a675fc2`, the forwarding last) and the
  foreign commit `4b62b10b8` (R03-G21-03) that changed `WavefrontWeaver/CoreTests/WavefrontWeaverCompilerTests.swift`
  (+2 / −14), so row 38's diff against `4af6bec4e` is no longer empty (see the report: `ww-core-unchanged-r2`).
- **R23** plan.md Parallel work: `probeReplayAllCost` was split out (no longer "only by the 30 s rule").
- **R24** research.md D0: the forwarding and the API baseline as installed (`po-unchanged`, `po-pins`,
  `documented-decls-po`; `api` 6519, `host-shared`, `host-visualcore-scenes` 831 tests in 82 suites).
- **R25** research.md D1: asserted by `layoutIsTheSharedLattice` (lowest shell y ≥ 0.1913, wall reach ≤ 0.0087);
  `probe-r2` `PROBE edges … wall-reach=0.0087`.
- **R26** research.md D4: the installed path of a hull that drops a point (`hullOrdered` nil, `ordered` false,
  `shellsMesh` throws, `.mesh(part: "shells <k>")`); `probe-r2` shells, facets and crest lines equal to the model.
- **R27** research.md D6: the installed table and the tests that assert the rows, the largest parts and the step-down
  seam; `probe-r2` rules-bound and row-sum lines.
- **R28** research.md D7: `partCapacity` 128; `probe-r2` cache-key and step lines; `scene-tests witness-compile-ms`
  10,617.9 … 11,545.4 (host scene runs) and 1,804.0 (`probe-r2`).
- **R29** research.md D9: `ci-mirror-c` 374.9 s on `8fdb4372d` (estimate 390 … 420 s), no move, `ci.yml` not edited,
  rows 42 … 44 not run (T-028).
- **R30** research.md D11: the five pins written at T-025 from `host-scene` and `host-scene-a2`, equal to the scratch
  values; `host-scene-r2`, `pin-set`, `pin-set-r2`, `sim-27`, `sim-26` agree.
- **R31** research.md D12: the counts behind the bounds are asserted by `rulesBoundFitsEveryTier` (T-021).
- **R32** research.md D13: 14 of 14 rows mapped to installed tests, all passed (T-022).
- **R33** research.md D14: the printed `PROBE replay-all-ms 26624.6` (`probe-r2`; also 27,156.7 in `host-scene-r3`,
  26,724.7 in `ci-mirror-c`, simulator 25,603.6 and 27,568.9) against the estimate of about 4 s, with what each
  counts (the run: 1,030 compiles through fresh caches, one after another; the estimate: one compile per state at
  the sweep's rate).
- **R34** research.md §Measurements at implement: filled from the run-check records and logs (one table; stills with
  coverage and hashes).
- **R35** research.md §CI state at implement: filled: run 51985209407 on `05e09f506` (contains `64eb91fc1` …
  `76395e8b6`): 9 jobs success, host-tests, round02-host-tests c and round03-host-tests c cancelled by runner
  capacity; `gh run rerun --failed` requested; CI read deferred by the owner ruling of 2026-12-26; `c2a675fc2`'s run
  52013337912 ended `cancelled` after 16 s.
- **R36** quickstart.md §3: the measured mirror, 374.9 s.
- **R37** quickstart.md §4: the `SHA256SUMS` step, the exported stills folders as executed, the PNG sizes and the
  measured simulator and stills times.
- **R38** quickstart.md §Measured values: filled from the run-check records.
- **R39** tasks.md T-043 and plan row 38 (lead decision, 2026-12-26): row 38's single diff from `4af6bec4e` over
  `Core` and `CoreTests` can no longer be empty, because R03-G21-03's recorded lift `4b62b10b8` (`IndexPermutations`,
  another gate) changed `CoreTests/WavefrontWeaverCompilerTests.swift` (+2 / −14); `git log 4af6bec4e..HEAD` over
  both folders lists only that commit. The end proof is split: `ww-core-unchanged-r2` diffs `Core` from `4af6bec4e`
  (the rule kernel), and `ww-coretests-unchanged` diffs `CoreTests` from `4b62b10b8` (nothing after the lift); both
  must give an empty stat. This gate changed neither folder.
- **R40** tasks.md T-033 (note only; the ticked line is left as written): its list of this gate's commits names
  `53442d3ca`, which is R03-G19-04's tasks commit, not one of this gate's.

