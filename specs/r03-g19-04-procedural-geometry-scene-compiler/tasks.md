# Tasks: R03-G19-04 — Pendulum Timeglass: procedural geometry scene compiler

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/scene.md](contracts/scene.md), [quickstart.md](quickstart.md), [checklists/scene.md](checklists/scene.md)
(fixes F1 … F17), [checklists/requirements.md](checklists/requirements.md)

**Format**: `T-R03G1904-### [P?] [US?] (owner) Description` — `[P]` runs in parallel (different files, no open
dependency); `[USn]` names the user story of spec.md; the owner is the lead or agent A, B, C, D, E1, E or F
(§Ownership below).

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G19-04 --name <check> [--timeout S] --
  <argv>`, with an argument list only (no `bash -c`, no `python3 -c`, no pipe, no redirection, no inline script:
  run-check refuses them), relative paths only (never an absolute or scratchpad path in an argv) and a new name for
  every run. The names and argvs of the 42 planned checks are plan.md §Run-checks rows 1 … 42, written out in full in
  the task that runs each (row 41 as nine checks `manifest-none-<slug>`, T-031); the fallback-only rows 43 … 44
  (`ci-mirror-e`, `ci-mirror-c-r2`) are written out in T-026 and the conditional row 45 (`manifest-<slug>`) in T-031;
  the planned reruns `host-scene-r3`, `pin-set-r2` (T-024) and `pt-core-unchanged-r2` (T-041) are named in their
  tasks. A planned name never takes a `-rN` suffix except: a rerun after a failure or a change takes the next free
  `-rN` of its stem, with three exceptions where `-r2` is a planned run: the RECORD runs are `host-scene`,
  `host-scene-a2`, then `host-scene-a3`, `-a4` … for each RECORD run that failed or whose digests disagree (never
  `-r2`, the planned run with the pins; its reruns are `host-scene-r3` …); the phase-1 probe's reruns are
  `probe-a2`, `probe-a3` … (`probe-r2` is the planned phase-2 run; its reruns are `probe-r3` …); and a rerun of
  `ci-mirror-c` after a failure that is not the move is `ci-mirror-c-a2`, `-a3` … (`ci-mirror-c-r2` is the
  fallback's planned run on the committed move; analyze A9). The name `docs` is free (at analyze the ledger holds
  `R03-G19-04.docs-checklist` and `R03-G19-04.docs-tasks`). Every run stays under 540 s: an argv that
  starts with `timeout 540` carries its own limit; every other check (`xcodebuild_package.py`, `release_check.py`, the
  Python checkers, `git`, `gh`) runs with run-check's `--timeout 540` (its default is 600 s; `xcodebuild_package.py`
  has no `--max-seconds`), except `script-tests-a/b/c`, which take `--timeout 900` (plan §Run-checks). After a run
  that timed out, `pgrep -fl xcodebuild` is read before anything else starts. A host run that nears 432 s is split by
  suite (plan §Host SwiftPM commands: `host-scene*` with `--skip
  'PendulumTimeglassPinSetTests|PendulumTimeglassSceneProbeTests'`, the probe then only as `probe-r2`), never by
  shortening a test. Elapsed times are read from the run-check records, not from the test log. Each task names its
  checks after "Check:".
- **Ticks:** a task is ticked only on a run-check whose recorded `exit=` reads 0, read before the tick (never chained
  after a run-check unread); an agent's report is never evidence. The tick line ("— Verified YYYY-MM-DD: …", appended
  to the task as R03-G18-04 does) cites the date, the check name and `exit=0`, and copies every count as the log
  prints it ("Test run with N tests in M suites", "public declarations: N; undocumented: M", a `PROBE` line). A check
  that failed keeps its record and is named in the tick with the fix; the cited run is the first exit-0 run after the
  fix. No run-check, tick or ledger write while the script tests of this or another gate run.
- **Commits:** commit after each task with explicit paths (never `git commit -a`; `tick_task` is given the task's
  paths) and no trailers. The code commits, in this order:
  - **The lift commit** (T-003 … T-007): `MeshOutline+HueGlyph.swift`, `MeshOutlineGlyphShapeTests.swift`, the one
    line of `docs/api/visualcore-public-api.txt`, the `Packages/VisualCore/README.md` sentence and the ticks, together
    (lesson "API baseline with the source push"); it is pushed with its baseline line, never before it. It edits no
    Color Vaults or Photon Orchard file and needs no other gate's record (plan §Order of work 2).
  - **The scene commit** (T-008 … T-025; the phase-1 probe has no commit of its own, as R03-G17-04's `c1b2ce99d` and
    R03-G18-04's T-011): `Package.swift` (this gate's hunks only: the test target, then the scene target and product),
    the two scene sources, the scene tests with the five pins, the probe (phase 1 installed at T-009, phase 2 at T-024)
    and the ticks; made only after `host-scene-r2`, `pin-set`, `probe-r2`, `no-glyph-copy-pt`, `host-scene-r3` and
    `pin-set-r2`, so no pushed commit holds "RECORD" (research D11); pushed only after T-026's `ci-mirror-c` on the
    committed tree (plan §Order of work 4).
  - **The CI move commit** (T-026, fallback only): the dated `ci.yml` hunk moving Pendulum Timeglass to group e, its
    own commit after the scene commit (R03-G18-04 analyze A18: the scene commit exists before `ci-mirror-c` runs on
    it), proven by `ci-mirror-e` and `ci-mirror-c-r2` before either is pushed.
  - **The experience commit** (T-027 … T-030): `Package.swift` (experience target and test target, this gate's hunks),
    the drawing, the still tests, the 10 PNGs, the two `SHA256SUMS` and the ticks.
  - Push in batches (every gate or about 30 minutes) after `python3 scripts/prepush_scan.py` passes and no `ci` run of
    this branch is queued.
- **Shared files:** `README.md`, `docs/automatedtesting.md`, `.github/workflows/ci.yml`, `Package.swift`,
  `docs/api/visualcore-public-api.txt` and `Packages/VisualCore/README.md` may hold other gates' committed changes or
  uncommitted hunks (at tasks time `README.md`, `Package.swift` and `specs/r03-g18-04-…/tasks.md` are modified in the
  working tree by R03-G18-04, which also holds `WavefrontWeaver/Scene/` and `WavefrontWeaver/SceneTests/` uncommitted;
  R03-G16-05, R03-G17-04, R03-G18-04, R03-G20-03, R03-G23-02, R03-G24-02 and R03-G25-02 are open). Each is re-read at
  the install that touches it. Before a stage, read `git diff -- <file>` and stage only this gate's hunks (`git diff
  -U0 -- <file>` cut to the own hunks, then `git apply --cached --unidiff-zero`); `README.md` is staged only as a blob
  (T-034, T-041): never `git add README.md`. `.build/` and `.build-typecheck/` are git-ignored and never staged.
- **Install windows** (spec §Lessons; plan §Order of work 1; checklist F2; analyze A2, A6): an install is made only
  while `pgrep -fl 'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing, no other gate's chain, mirror or
  script-test run is in progress, and `git status --short -- Packages/VisualCore Packages/VisualCoreRendering
  Packages/ExperiencesRound03` prints nothing but this gate's own files (`PendulumTimeglass/` and this gate's
  `Package.swift` hunks): `swift test --filter` builds every target of the package and the simulator runs also compile
  `VisualCoreRendering` for iOS, so the evidence must be the commit's. The check is repeated before each install.
  R03-G18-04's `ci-mirror-c` (its T-028) runs on its committed scene tree and compiles `VisualCoreScenes`, so **the
  lift (T-005) waits for the record `.autonomy/migration/checks/R03-G18-04.ci-mirror-c.json`** (read by hand; and for
  its `ci-mirror-e` / `ci-mirror-c-r2` records if its fallback fired): at analyze both have happened (scene commit
  `8fdb4372d`; mirror 374.9 s, exit 0, no move, `704808bfa`), so T-005 waits only for a clean tree and for any later
  R03-G18-04 install in progress to be committed (its experience T-031 … T-032, its Photon Orchard forwarding T-008 …
  T-009). R03-G20-03's lift (`CellGrid.stepImage` and
  `ShuttleStep.starts` in VisualCoreMath, +2 API lines) is another install over `Packages/VisualCore`: whichever lift
  installs second waits for the first's commit, and its API count is the re-read count plus its own lines. Agents
  draft in scratchpad copies; nothing is edited in the working tree while a run compiles it. Mirror isolation (plan
  §Order of work 1): from T-005's install until T-007's commit no other gate's run of `Packages/VisualCore` or
  `Packages/ExperiencesRound03` starts (group a names `PhotonOrchard`, group d `ColorVaults`; each compiles
  VisualCoreScenes); from T-009's install (the probe and its test target enter the working tree) until T-026's
  `ci-mirror-c`, and from T-029's install until T-030's commit, no other gate's group-c mirror runs (R03-G18-04's,
  R03-G20-03's and R03-G23-02's `ci-mirror-c` argvs name `PendulumTimeglass`). T-009 follows T-007 and so follows
  `R03-G18-04.ci-mirror-c`: that mirror never compiles this gate's uncommitted probe, and this gate's mirror measures
  both games (clarify Q9). At each install the lead re-reads the `ci.yml` group filters (group c `:315` / `:316`, group
  d `:327` / `:328` at `8fdb4372d`; no group e), the API baseline's declaration count (6,519 at `8fdb4372d`) and the
  README's R03-G19 row (`:130`); a changed value replaces the one written here and is named in the tick.
- **Ownership** (plan §Parallel work and ownership; one writer per file; at most six agents at once, A, B, C, D, E1,
  F; E follows E1; agents never build, run `swift test`, commit or push):
  - Lead: `Packages/ExperiencesRound03/Package.swift`, every install,
    `PT/SceneTests/PendulumTimeglassSceneProbeTests.swift` after each install, `.github/workflows/ci.yml` (only on the
    CI fallback), `docs/api/visualcore-public-api.txt`, the stills and `SHA256SUMS` under
    `docs/apps/pendulum-timeglass/stills/`, `README.md`, `Packages/VisualCore/README.md`, `docs/automatedtesting.md`,
    the spec documents, the five digest pins (one dictionary of C's file, after installation), every run, pin, tick and
    commit.
  - Agent A: `VCS/MeshOutline+HueGlyph.swift` (`glyphShape` and the `hueGlyph` forwarding),
    `VCT/MeshOutlineGlyphShapeTests.swift`.
  - Agent B: `PT/Scene/PendulumTimeglassScene.swift`, `PT/Scene/PendulumTimeglassSceneCompiler.swift`.
  - Agent C: `PT/SceneTests/PendulumTimeglassSceneTests.swift` (suites `PendulumTimeglassSceneTests` and
    `PendulumTimeglassPinSetTests`, the fixtures enum `TimeglassSceneFixtures`, `TimeglassSweepRow`, `TimeglassStepRow`,
    the shared sweeps, the step rows and the shared probe-line list).
  - Agent D: `PT/Experience/PendulumTimeglassGeometryDrawing.swift`,
    `PT/ExperienceTests/PendulumTimeglassStillTests.swift`.
  - Agent E1: phase 1 of `PT/SceneTests/PendulumTimeglassSceneProbeTests.swift` (scratchpad draft, T-008).
  - Agent E (after T-023): the phase-2 draft of the same file in a scratchpad copy of the installed file (T-024).
  - Agent F: none (read only): compares B's, C's and D's drafts with the frozen name list and the contract before each
    install (T-021, T-029) and reports mismatches; the lead fixes them in place. F's comparisons end at T-029.
  - An agent's ownership ends at installation; afterwards the lead edits the file.
- **Frozen name list** (T-002; the contract was compiled at plan, so the list is the compiled one): before the agents
  start, the lead hands each the same list, each name with `static let` / `static func` / `init` / member, argument
  labels, `throws(…)`, optionality and return type:
  - contract §1: `MeshOutline.glyphShape(_ shape: Int, circumradius: Double) throws(MeshError) -> [Vec2]`;
    `hueGlyph(_ glyph: HueGlyph, circumradius: Double) throws(MeshError) -> [Vec2]` (signature unchanged, body `try
    glyphShape(glyph.shape, circumradius: circumradius)`);
  - contract §2: Color Vaults' and Photon Orchard's sources unchanged (no name of theirs is touched);
  - contract §3: every public line of `PendulumTimeglassScene.swift` and `PendulumTimeglassSceneCompiler.swift` (63
    public lines, 60 entries: `pendulum`, `tier`, `text` repeat), and the internal names: the 46 constants (`pastZ` …
    `ringHalf`), `family`, `compile(_:schedule:tick:tier:budget:)`, `validate`, `boardReason(_:_:) -> String?`,
    `bedMesh(width:pendulums:horizon:)`, `beamMesh(width:detail:)`, `badgeMesh(shape:radius:centre:)`, `marksMesh(_:)`,
    `windowMesh(width:first:last:detail:)`, `dialCentre(_:count:)`, `dialMesh(pendulum:count:held:detail:)`,
    `echoesMesh(_:record:detail:)`, `pendulumMesh(_:pendulum:position:detail:)`, `cursorMesh(_:tick:detail:)`,
    `ringMesh(at:segments:)`, `role(_:)`, `closedMesh(_:index:_:)`, `cacheFailure(_:kind:index:)`,
    `records(_:schedule:tick:)`, `dialText(mask:loop:locked:)`, `pieceMeshes(row:) -> [(name: String, mesh: Mesh)]` (the
    15 pieces of the probe's `PROBE piece` line in its field order: bed, box, free-bob, capsule, shadow, synced-ring,
    contact-frame, dial-3, dial-8, echo-sphere, echo-box, glyph-0, glyph-1, glyph-2, glyph-3), `rulesBoundParts(row:) ->
    [TimeglassScenePart]` (18 synthetic parts), `TimeglassSceneCache.partCapacity` (256), `init(level:partCap:)`,
    `snapshot(schedule:tick:tier:budget:)`, the values `TimeglassVerdictShape`, `TimeglassSceneRecords`,
    `TimeglassLevelMeshes`, `TimeglassSceneText` (`flags(_:)` only: every integer list is joined by the shared
    `CurriculumText.joined`, analyze A3) and the extension `TimeglassSceneSnapshot.recordsText: String`;
  - contract §4: the 11 drawing lines and the internal `TimeglassPartKey` {kind, index}, `failSetupForTesting: Bool`
    and `failAfterBuildsForTesting: Int?` (under `#if DEBUG || VISUALCORE_AUTOMATION`, as Photon Orchard's,
    PhotonOrchardGeometryDrawing.swift:58–70) and `partBuilds: Int` (read only);
  - C's test API used by the probe and D's stills (contract §6): `TimeglassSceneFixtures.fingerprints`, `fxSmall()`,
    `cxSwap()`, `cxAfter()`, `locked()`, `wide()` (each `static func … throws(PendulumTimeglassError) ->
    PendulumTimeglassLevel`), `fxSolution` (`[[], [], [2], [1, 2]]`), `cxAfterSolution` (`1|0`),
    `schedule(_ holds: [[Int]]) -> TimeglassSchedule`; `PendulumTimeglassSceneTests.pinnedDigests: [String: String]`
    (keys `pt-001`, `pt-021`, `pt-041`, `pt-061`, `pt-081`), `pinnedIndices: [Int]` (`[0, 20, 40, 60, 80]`),
    `loaded: Result<PendulumTimeglassCurriculum, TimeglassCurriculumError>`, `witnesses: [[TimeglassSchedule]]` (466
    settings, 366 steps), `sweep: [TimeglassSweepRow]` (800 rows) and `tickSweep` (1,548 rows), each computed once
    per process in parallel and stored by index, and the row fields of contract §6 (no meshes kept),
    `stepRows: [TimeglassStepRow]` (the 366 witness steps, one row each: id, step, toggled pendulum, the names of the
    parts whose mesh differs and whether the records differ; computed once per process in parallel per level, stored
    by index; read by `oneToggleChangesOnlyItsPendulum` and by the `steps` line; analyze A1),
    `promisedProbeLines: [String]` (the 342 phase-2 lines of contract §5, computed once per process; the 1,795-key
    witness cache walk runs inside it, one `TimeglassSceneCache` per level),
    `milliseconds(_:)`, `checkDigest(_:_:)`; `PendulumTimeglassPinSetTests.noDigestIsRecord()`;
    `PendulumTimeglassSceneProbeTests.piecesAndRulesBound()`, `probeCacheAndSteps()`;
  - the Core call forms used: `PendulumTimeglassCurriculum.load() throws(TimeglassCurriculumError)` (:678), `.entries`,
    `TimeglassCurriculumEntry.level`, `.target`, `.moves`; `PendulumTimeglassLevel` (`width`, `pivots`, `marks`, `loop`,
    `startHolds`, `locked`, `horizon`, `window`, `pendulumCount`, `startSchedule`, `fingerprint` :287,
    `certifiedImpossible`); `TimeglassSchedule` (`holds`, `isHeld`, `line`); `PendulumTimeglassRun.readout` (:137),
    `judge` (:153), `physicalJudge` (:162), `applied` (:185), `readoutHash` (:268); `TimeglassReadout` (`ticks`,
    `judgement`), `TimeglassTick` (Run.swift:51: `tick`, `positions`, `held`, `contact`),
    `TimeglassJudgement.canonicalText`, `BodyContact.swapped`; `PendulumTimeglassPuzzle(level:)` (:31) and
    `.isBoard` (:67);
    `PendulumTimeglassPlay(level:)` (:169) and `.fingerprint` (:188); `HueStep(wrapping:).glyph` (VisualCoreMath,
    HueRing.swift:68, :86, :123, test side only); `CurriculumText.joined(_:)` (VisualCoreSimulation,
    CurriculumText.swift:60; analyze A3). These member names were read in the committed Core at tasks time (§Facts)
    and re-read at analyze; an agent never guesses another.
  - `pinnedDigests`, `pinnedIndices` and `probeCompileTimeOfTheLargestLevel` never read `sweep`, `tickSweep` or
    `promisedProbeLines`. T-005, T-009, T-022 and T-029 compare every cross-agent reference with this list before the
    first build; a mismatch is fixed in place and listed in the tick.
- **Fixtures (deterministic; no random source, clock or floating point in any assertion but the 1e-9 position tolerance
  and the printed compile time):** the stored curriculum (`PendulumTimeglassCurriculum.load()`, file SHA-256
  `9eb661fd…`, catalog digest `1a6bfd92…` pinned in R03-G19-03) at the 100 start and target schedules at their focus
  ticks, at every tick 0 … H of those 200 schedules (1,548 scenes at row 3) and along their witnesses (466 settings, 366
  steps); the literal levels `r03-g19-fx-small`, `r03-g19-cx-swap`, `r03-g19-cx-after`, `r03-g19-locked` and
  `r03-g19-wide` copied from `PendulumTimeglassTestFixtures.swift` (`TimeglassFixtures`, :57, :69, :86, :111, :127;
  `Level(` at :58, :70, :87, :112, :128), each with its fingerprint pinned to R03-G19-01's
  (`PT/CoreTests/PendulumTimeglassLevelTests.swift:33`, `:34`, `:36`, `:39`, `:41`); fx-small's solution `-|-|2|1,2`
  (fixtures :64) and cx-after's solution `1|0` as literals; the rules bound (18 synthetic parts of
  `rulesBoundParts(row:)`, not a level); synthetic small budgets (5,000 and 3,000 vertices) for the step-down; the
  literal shapes and radii of contract §1. Expected values are the g1904 model's
  (`.autonomy/private/lead-scripts/g1904`, `python3 run_all.py`, prediction digest
  `a99cf75d3fd26af8873994085d0d3abac64ac01bd12b84add76ab23c589c3f97`; `derive.py`, derived digest
  `f1a6d69dc09f40483b13dc2a38685db659b9ad7e6079ae2dba7d8588adc81af3`, for the full 64-hex records digests and the 342
  probe lines). A value that differs is traced to its cause in the model or the code and recorded in research (a dated
  amendment), never re-pinned to the Swift output.
- **RECORD rule** (plan rows 17 … 20, research D11): the five scene digests are the only new pins. While a value of
  `pinnedDigests` is "RECORD", `digestsArePinned` prints `PROBE scene-digest <id> <hex>` and passes through the
  non-failing `checkDigest`; `PendulumTimeglassPinSetTests.noDigestIsRecord` fails while any value is "RECORD" and is
  skipped by the pair (`--skip PendulumTimeglassPinSetTests`). The pair is the first two exit-0 host runs on the same
  tree whose printed digests are equal, read with the exact pattern `^PROBE scene-digest pt-0[02468]1 [0-9a-f]{64}$`
  (five lines per log); the lead then writes the five values and `host-scene-r2` must pass with them, then `pin-set`.
  After any later edit to `PT/SceneTests/` (the phase-2 probe, converge, implement or reconcile, a header or comment
  included) the next free `host-scene-rN` and `pin-set-rN` run before the seal. The gate is never sealed with
  "RECORD". The scene-test header and the `pinnedDigests` doc describe the rule neutrally from the first draft ("the
  values printed by two agreeing host runs"), so no comment needs a rewrite after pinning. The research D11 scratch
  values (`ef0263e5…`, `c67f099c…`, `ace6f955…`, `438ede83…`, `36fb7c02…`) are a cross-check for agent C only, never
  written as pins.
- **Paths:** `PT` is `Packages/ExperiencesRound03/PendulumTimeglass`, `CV` is `Packages/ExperiencesRound03/ColorVaults`,
  `PO` is `Packages/ExperiencesRound03/PhotonOrchard`, `VCS` is `Packages/VisualCore/Sources/VisualCoreScenes`, `VCT`
  is `Packages/VisualCore/Tests/VisualCoreScenesTests`.
- **Test time:** the 800-scene `sweep`, the 1,548-scene `tickSweep`, the 366 `stepRows` and `promisedProbeLines` (its
  witness part in parallel per level, one `TimeglassSceneCache` per level, never shared) are computed once per process
  (`static let`) and shared by the scene suite and the phase-2 probe; `--filter PendulumTimeglassSceneTests` selects the
  whole test target (scene suite, probe and, unless skipped, `PendulumTimeglassPinSetTests`), so every `host-scene*` run
  also runs the probe (plan §Host SwiftPM commands: sweep 7 … 15 s and tick sweep 3 … 8 s in parallel (scratch 6.7 s for
  800 compiles in debug), the cache and step run 8 … 15 s in parallel, `host-scene*` 50 … 130 s with the build,
  `probe-r2` 40 … 100 s, `cv-unchanged` about 95 s, `po-unchanged` about 60 s; R03-G17-04 measured `host-scene-r3`
  60.4 s, `pin-set` 8.1 s, `probe-r2` 52.9 s, `cv-unchanged` 93.8 s, `host-shared` 11.6 s, `host-visualcore-scenes`
  29.8 s, `build-experience` 123.0 s, `type-check-scan` 20.5 s, `compile-time` 70.4 s); each test stays under 30 s on
  the host (spec §Lessons) and its time is printed, never asserted (CI runners are about 3× slower); no soak, endurance
  or long replay run. A scene-suite test above 30 s by the wait for a shared `static let` is recorded in research; the
  witness cache walk and the step walk run once, inside those statics (analyze A1): `probeCacheAndSteps` only prints
  their lines and times its own serial compile of the 466 witness settings (`PROBE replay-all-ms`). Test counts in the
  Expected lines are derived from the planned test lists and re-measured at install: the log's count is cited, and a
  different count with exit 0 is explained in the tick (a test added or split), never a reason to edit a test. Test runs
  go in their own call (`run_in_background` when long), never with a trailing `&`; no two `swift test` runs of one
  package overlap; `sim-27` and `sim-26` may run in parallel (separate DerivedData per destination; sequential rule in
  T-029); no system accessibility audit (`VC_RUN_AUDITS` unset).
- **Rules for every file:** Swift 6 strict concurrency, `Sendable` values (`TimeglassSceneCache` alone a non-`Sendable`
  final class over the non-`Sendable` `MeshCache`, owned by one actor, MeshCache.swift:18–21); `///` docs with range,
  cost and determinism on every public and internal declaration; a plain `catch` (never `catch let … as T`) around
  typed-throws calls; loops, not nested closure literals, for test tables; typed `Double` locals in arithmetic
  expectations; seams internal, no test kit in a library target (`#if DEBUG || VISUALCORE_AUTOMATION` where a seam must
  exist); no e-mail- or UUID-shaped literal, absolute path or denylisted ProjectM name; no `Dictionary` or `Set`
  iteration order in a record, digest or part order, and no parallel completion order (each sweep result stored at its
  index; spec §Nonfunctional guardrails, checklist F11); the run read from one `PendulumTimeglassRun.readout` per
  snapshot, held flags from `TimeglassTick.held` (slot (t − 1) mod L), the verdict from `physicalJudge` only (research
  D4; counterexamples 1 … 3); no private glyph outline (`MeshOutline.polar(` or `Double.pi / 4`) in the compiler, no
  private copy of a sector ring, coverage mask, cache or part drawing (research D0); lines at most 120 characters; LF.
- **Device and owner items:** none, and no `[device]` or `[owner]` task: the archived prompt's device assertions are
  overridden (ADR-0009, Auto-Creator.md §21: physical-device testing happens only after ImplementationLock-100) and
  this gate has no owner-only step (no signing, account, purchase or agreement). This note is the gate's device record
  (plan §Host SwiftPM commands, last bullet): frame time and memory of pt-093's target on D1 → D2 → D3 belong to the
  device campaign and wait for `python3 scripts/migration_ledger.py guard-device`; no argv here names a physical
  destination and no simulator figure is reported as a device figure (T-038).
- **Not touched at this gate** (plan §Structure Decision; checklist CHK028, CHK073): no presenter and no probes
  declaration (R03-G19-10); no GLSL, shader source or look (R03-G19-05's; checklist F8; analyze A12);
  `project.yml`, `Catalog/registrations.json`, the registrations list of
  `Packages/VisualCore/Tests/VisualCoreExperienceTests/RealCatalogTests.swift`, the linked products of
  `scripts/test_scripts.py`, `PT/Core` and `PT/CoreTests`, and every source of Color Vaults and Photon Orchard:
  Pendulum Timeglass is registered and linked at R03-G19-10 / X-R03-G19, so no `xcodegen generate` runs. Pendulum
  Timeglass has no package manifest (`docs/apps/pendulum-timeglass/` does not exist), and none of the nine manifests
  under `docs/apps/` names `PendulumTimeglass`, `VisualCoreScenes` or `MeshOutline`. `.github/workflows/ci.yml` changes
  only on the CI fallback (T-026).

## Lessons carried (applied up front)

- **Contract compiled before the agents** (spec §Lessons): done at plan (scratch copy; plan §Summary); the frozen name
  list is the compiled one, and A, B and D may start from the plan step's scratch drafts, but the installed files are
  theirs and are retested (plan §Parallel work).
- **Cross-agent names before the build** (R03-G18-03 T-021, R03-G16-04 T-002): the frozen name list, compared at each
  install by agent F (read only) and the lead; the shared probe-line list has one owner (C) and one computation.
- **Exact argvs** (R03-G18-03 T-022, R03-G20-02 T-032): every argv is plan.md's or written out in the task; no `<…>`
  placeholder is left at implement (the `manifest-none-<slug>` and `manifest-<slug>` forms are written out per slug in
  T-031; a re-read filter that differs replaces its argv and is named in the tick); argument lists only; a line-range
  check uses `scripts/compare_line_range.py`; a "no copy left" check is `git grep --no-index -L`, one file per check; a
  "no RECORD left" check is a test suite (`PendulumTimeglassPinSetTests`), never `bash -c`.
- **Every adopter of a changed shared function proven** (plan §Lessons; research D0, spec A2): `hueGlyph` has two
  callers, Color Vaults (ColorVaultsSceneCompiler.swift:340) and Photon Orchard (PhotonOrchardSceneCompiler.swift:468,
  tests :916, :1596); both scene targets run with their pins (`cv-unchanged`, `po-unchanged`) and their pin lines are
  compared with the base (`cv-pins`, `po-pins`).
- **Install window over the whole package** (checklist F2): no other gate's uncommitted file in
  `Packages/VisualCore` or `Packages/ExperiencesRound03` at any install (§Install windows).
- **Predict from the committed code** (R03-G16-04 M1): the phase-1 probe re-measures the model's pieces and the rules
  bound from the Swift builders before the compiler exists; the plan-step compile already corrected the rules-bound
  triangles (spec amendment A1).
- **The probe prints what it promises** (R03-G17-04 T-023; checklist F7): every FR-R03G1904-010 line on every phase-2
  run; `probeListsEveryPromisedField` fails on a missing line; the phase-1 inline helpers are replaced by the
  compiler's internal builders in phase 2 with the phase-1 lines unchanged; line ownership as contract §5
  (`piecesAndRulesBound` 240 lines, `probeCacheAndSteps` 101 + 1 lines and `PROBE replay-all-ms`).
- **Every reason that cannot fire is asserted** (R03-G17-04 T-020; checklist F5, F6): the fourteen rows of research
  D13, each with its named test (mapped at T-020).
- **The replay subset is the spec's from the start** (R03-G16-04 C1): every task text says "the 29-schedule subset"
  (spec §Replay strategy, SC-R03G1904-005, research D14), never "every witness"; the other 441 schedules are bounded by
  the arithmetic of research D14, the step check covers all 366 steps and the probe's cache run covers every witness.
- **Headers say what a step rebuilds** (R03-G16-04 C2; spec amendment A5): the drawing's and the compiler's headers
  name the toggled pendulum's dial, echoes and pendulum parts (and the verdict, built per snapshot) as what a toggle
  may rebuild, and the cursor and the pendulum parts as what a new tick may rebuild; ground, frame, marks and window
  depend on the level and detail row only.
- **Package.swift read before the build** (R03-G16-04 T-025): the lead reads `git diff --
  Packages/ExperiencesRound03/Package.swift` before each `build-*` and `probe`.
- **Stills folder exported, never in an argv** (R03-G17-04 A1): `TEST_RUNNER_VC_WRITE_STILLS` names the folder
  (`docs/apps/pendulum-timeglass/stills/ios27`, then `ios26`, as an absolute path exported in the shell);
  `SHA256SUMS` is written by hand in each folder (`shasum -a 256` run inside it; a redirection is never an argv;
  R03-G16-05).
- **compile-time** carries `-Xswiftc -DVISUALCORE_AUTOMATION` (R03-G10-04 T-022).
- **Counts as logs:** copied from the log, never recounted.
- **README facts named as the code names them** (R03-G17-04 convergence round 1, commit b230723e5): the row is
  written from the installed `TimeglassPartKind` raw values, suite names and `MeshOutline.glyphShape(_:circumradius:)`,
  copied; the still tests are named as simulator-only. It says "R03-G19-04 implemented, close pending" until `record`
  (T-034), then "R03-G19-04 pass" (T-041); each time staged as a blob with only this gate's hunk.
- **Mirror before the push** (R03-G17-04 M10): T-026 runs `ci-mirror-c` on the committed scene tree and only then
  pushes; a CI move is its own commit (R03-G18-04 analyze A18).
- **CI:** loops, not nested literals; no `catch let … as`; no wall-clock assertion; pushes batched; never `gh run
  watch` on a queued run; never stop to wait for CI; the `ci-read` task is closed before the close (R03-G17-04 left
  its T-036 open at its converge).

## Phase 1: Setup

- [X] T-R03G1904-001 (lead) Baselines. Re-read before any install: Pendulum Timeglass's public-declaration count (210, 0
  undocumented); `docs/api/visualcore-public-api.txt` (6,520 file lines: a one-line header plus 6,519 declaration lines
  at `d402044fc`; `glowBand` at `:3797`, `gridPoint` `:3798`, `hueGlyph` `:3800`); `VCS/MeshOutline+HueGlyph.swift` (34
  lines; `hueGlyph` doc `:12` … `:21`, body `:22` … `:33`, the four `polar` calls at `:25`, `:27`, `:29`, `:31`); the
  callers `CV/Scene/ColorVaultsSceneCompiler.swift:340` and `PO/Scene/PhotonOrchardSceneCompiler.swift:468`; the pins at
  `CV/SceneTests/ColorVaultsSceneTests.swift:202` … `:206` and `PO/SceneTests/PhotonOrchardSceneTests.swift:243` …
  `:247`; `ci.yml` group c `:315` / `:316` (9 games with `PendulumTimeglass`), group d `:327` / `:328`, no group e;
  `Package.swift` `PendulumTimeglassCore` product at `:89` … `:90` and targets at `:171` … `:181`, Photon Orchard's
  scene and experience entries at `:83`, `:84`, `:218` … `:245` (at `8fdb4372d`, with R03-G18-04's committed scene
  entries; analyze A10); `Packages/VisualCore/README.md` `MeshOutline.hueGlyph` paragraph at `:831` … `:833` and
  R03-G18-04's `LatticeLayout` sentence at `:834` … `:836`; README R03-G19 row at `:130`; and that none of the new type
  names of the contract (`TimeglassPartKind`, `TimeglassColorRole`, `TimeglassEchoRecord`, `TimeglassPendulumRecord`,
  `TimeglassScenePart`, `TimeglassSceneDetail`, `PendulumTimeglassSceneError`, `TimeglassSceneSnapshot`,
  `PendulumTimeglassSceneCompiler`, `TimeglassSceneCache`, `PendulumTimeglassGeometryDrawing`, `TimeglassPartKey`,
  `TimeglassVerdictShape`, `TimeglassSceneRecords`, `TimeglassLevelMeshes`, `TimeglassSceneText`,
  `TimeglassSceneFixtures`, `TimeglassSweepRow`, `TimeglassStepRow`, `glyphShape`) and none of the suite names
  `MeshOutlineGlyphShapeTests`, `PendulumTimeglassSceneTests`, `PendulumTimeglassPinSetTests`,
  `PendulumTimeglassSceneProbeTests`, `PendulumTimeglassStillTests` has a whole-word match under `Packages/` (`git grep
  -lw`). Base rule (plan §Run-checks): just before each of `baseline`, `pt-core-unchanged`, `cv-pins` and `po-pins`
  runs, the lead reads `git log -1 --format=%h 234d47211..HEAD --` with that check's paths; if it prints a commit (for
  example R03-G17-04's close or R03-G18-04's forwarding under `PhotonOrchard/`), that commit replaces `234d47211` in
  that argv (and for `po-pins` its five pin lines are re-read in that commit) and is named in the tick. Expected: exit 0
  and an empty stat each; "public declarations: 210; undocumented: 0"; no match. Check: `--name baseline --timeout 540
  -- git diff --exit-code --stat 234d47211 -- Packages/ExperiencesRound03/PendulumTimeglass
  Packages/VisualCore/Sources/VisualCoreScenes/MeshOutline+HueGlyph.swift
  Packages/VisualCore/Tests/VisualCoreScenesTests/MeshOutlineHueGlyphTests.swift`; `--name documented-decls-before
  --timeout 540 -- python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/PendulumTimeglass
  --baseline .build/r03g1904-pt-api-before.txt --update`; `--name pt-core-unchanged --timeout 540 -- git diff
  --exit-code --stat 234d47211 -- Packages/ExperiencesRound03/PendulumTimeglass/Core
  Packages/ExperiencesRound03/PendulumTimeglass/CoreTests`. Refs: spec §Lessons (documented declarations); plan §Order
  of work 1, rows 1 … 3; checklist CHK027, CHK075. — Verified 2026-12-26: base rule read (git log 234d47211..HEAD on both path sets printed nothing; base stays 234d47211); baseline, documented-decls-before (210/0) and pt-core-unchanged exit 0; docs/api 6,520 lines, glowBand :3797, gridPoint :3798, hueGlyph :3800; MeshOutline+HueGlyph.swift 34 lines; no whole-word match under Packages/ for the 20 new names and 5 suites; Package.swift moved by R03-G18-04's experience commit 340d4c9bf: PendulumTimeglassCore product :91, targets :173 ... :182 (re-read at install)
- [X] T-R03G1904-002 (lead) Agent briefs: the frozen name list, the contract, the model values each agent's tests need
  (copied from spec §Model predictions, research D1 … D14, contract §1 and §5 and `derive.py`'s output, never re-derived
  by an agent), the rules for every file and the scratchpad target paths; agents A, B, C, D and E1 start together after
  T-001 (E after T-023, F before each install). First the lead reruns, from the repository root, `python3
  .autonomy/private/lead-scripts/g1904/run_all.py` (prediction digest `a99cf75d…`, 26 of 26 reproduced) and `python3
  .autonomy/private/lead-scripts/g1904/derive.py`, which must print "derived digest
  f1a6d69dc09f40483b13dc2a38685db659b9ad7e6079ae2dba7d8588adc81af3", and `python3
  .autonomy/private/lead-scripts/g1904/refusal_population.py`, which must print "population 3428 accepted 1354 refused
  2074 slots 200 slot 694 locked 1180 mismatch 0" (shell steps, not run-checks; the files are beside the model,
  git-ignored; the population script is copied there from the analyze step, analyze A5). Expected: every cross-agent
  reference installed at T-005, T-009, T-022 and T-029 matches the list (mismatches fixed in place and listed in those
  ticks). Check: `host-shared` (T-005), `probe` (T-009), `build-scene` (T-022), `build-experience` (T-029). Refs:
  FR-R03G1904-001; plan §Parallel work and ownership. — Verified 2026-12-26: (converge round 1, T-042) briefs delivered to agents A, B, C, D, E1, E and F with the frozen list, contract and model values; reruns from the repository root today: run_all.py sha256(out.txt) a99cf75d3fd26af8873994085d0d3abac64ac01bd12b84add76ab23c589c3f97, derive.py 'derived digest f1a6d69dc09f40483b13dc2a38685db659b9ad7e6079ae2dba7d8588adc81af3', refusal_population.py 'population 3428 accepted 1354 refused 2074 slots 200 slot 694 locked 1180 mismatch 0'; host-shared, probe, build-scene and build-experience exit 0

## Phase 2: Foundational — the `MeshOutline.glyphShape` lift (its own install window; blocks every story)

- [X] T-R03G1904-003 [P] (agent A) Tests first in `VCT/MeshOutlineGlyphShapeTests.swift` (contract §1, one `@Suite`
  `MeshOutlineGlyphShapeTests` with five tests; fixtures: the literal shapes and radii below, no seed):
  - `equalsTheDirectPolarCalls`: shapes −1, 0, 1, 2, 3, 4 and `Int.max` at radii 0.30, 0.16, 0.10 and 0.219488 ·
    0.30 give bit patterns (`Double.bitPattern`) equal to the direct `MeshOutline.polar(radii:samples:from:)` call of
    that shape written in the test (12 from π / 2, 3 from π / 2, 4 from π / 4, else 4 from π / 2);
  - `hueGlyphForwardsBitForBit`: for the 12 `HueStep(wrapping:)` glyphs, `hueGlyph(glyph, circumradius:)` equals
    `glyphShape(glyph.shape, circumradius:)` bit for bit at the four radii;
  - `countsStartsAndOrientation`: 12 / 3 / 4 / 4 points; the first point's angle π / 2, π / 2, π / 4, π / 2 within
    1e-12; positive signed area;
  - `prismsAndTagsAreClosed`: `Mesh.flatPrism` (depth 0.04) and `Mesh.extrusion` (depth 0.03, caps) of every shape
    validate with closure required, 0 boundary edges, 72 / 44, 18 / 8, 24 / 12, 24 / 12 vertices / triangles;
  - `refusals`: circumradius 0, −0.1, NaN and +∞ each throw `.invalidInput` for every shape (plain `catch`, case
    compared), no outline.
  Expected: fails to build until T-004, passes after (scratch: 5 of 5, with `MeshOutlineHueGlyphTests` 5 of 5). Check:
  `host-shared` (T-005). Refs: research D0; contract §1; checklist CHK021. — Verified 2026-12-26: agent A's MeshOutlineGlyphShapeTests (5 tests, one suite) installed at T-005; host-shared exit 0 'Test run with 10 tests in 2 suites passed'; host-visualcore-scenes 836 tests in 83 suites
- [X] T-R03G1904-004 (agent A) `VCS/MeshOutline+HueGlyph.swift`: `public static func glyphShape(_ shape: Int,
  circumradius: Double) throws(MeshError) -> [Vec2]` exactly per contract §1: today's `hueGlyph` body (:23 … :32)
  keyed by `shape`, the same four `polar` calls in the same order; `hueGlyph` becomes `try glyphShape(glyph.shape,
  circumradius: circumradius)`, its doc (:12 … :21) kept and gaining "through ``glyphShape(_:circumradius:)``"; the
  file header names R03-G19-04 T-R03G1904-004 beside R03-G17-04's line. `///` docs on `glyphShape` give range (any
  `shape`, `circumradius` finite and > 0), points 12, 3, 4 or 4, cost O(12), determinism and the refusal; the
  declaration is one line, equal to its baseline line. No game word. Expected: T-003 passes;
  `MeshOutlineHueGlyphTests` unchanged and passing. Check: `host-shared`, `documented-api` (T-005). Refs: research D0;
  contract §1; checklist CHK021, CHK026. — Verified 2026-12-26: MeshOutline+HueGlyph.swift installed (52 lines; glyphShape declared :40, hueGlyph forwards to it); host-shared, documented-api, type-check-scan-vc exit 0; cv/po pins unchanged (T-006)
- [X] T-R03G1904-005 (lead) Install the lift in its own install window (§Install windows: the `pgrep` prints nothing, no
  other chain, mirror or script-test run, `git status --short -- Packages/VisualCore Packages/VisualCoreRendering
  Packages/ExperiencesRound03` empty, and the record `R03-G18-04.ci-mirror-c` exists; analyze A2, A6): compare A's
  references with the frozen list; scan A's two drafts for e-mail- or UUID-shaped literals, absolute paths, `catch let`
  and denylisted names; copy the two files in together. Expected: exit 0 each; `host-shared` "Test run with 10 tests in
  2 suites" (derived: 5 new, 5 of `MeshOutlineHueGlyphTests`); `documented-api` exit 0; no
  `-warn-long-expression-type-checking` warning naming `MeshOutlineGlyphShapeTests.swift` or
  `MeshOutline+HueGlyph.swift`. Check: `--name host-shared -- timeout 540 swift test --package-path Packages/VisualCore
  --filter 'MeshOutlineGlyphShapeTests|MeshOutlineHueGlyphTests'`; `--name documented-api --timeout 540 -- python3
  scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreScenes`; `--name type-check-scan-vc --
  timeout 540 swift build --package-path Packages/VisualCore --build-tests --scratch-path .build/typecheck-vc -Xswiftc
  -Xfrontend -Xswiftc -warn-long-expression-type-checking=100`. The pipe in the filter is regular-expression alternation
  inside one quoted argument. Refs: research D0; contract §1; plan §Order of work 2, rows 4, 5, 7; checklist CHK021,
  CHK026, CHK030. — Verified 2026-12-26: own install window (pgrep printed nothing; git status of VisualCore, VisualCoreRendering, ExperiencesRound03 empty; R03-G18-04.ci-mirror-c recorded); A's only new name glyphShape equals the frozen list; scans clean (no e-mail/UUID literal, absolute path, catch let or denylisted name); host-shared 'Test run with 10 tests in 2 suites passed', documented-api and type-check-scan-vc exit 0, no warning naming the two files
- [X] T-R03G1904-006 (lead) The two adopters, still inside the lift's window (before its commit; no source of theirs
  edited): Color Vaults' and Photon Orchard's scene targets pass with their pins; their pin lines equal the base's;
  their declaration counts unchanged. Base rule first (§T-001): `git log -1 --format=%h 234d47211..HEAD --
  Packages/ExperiencesRound03/ColorVaults/SceneTests/ColorVaultsSceneTests.swift` and the same for
  `Packages/ExperiencesRound03/PhotonOrchard` (a printed commit replaces `234d47211` in that argv and its pin lines are
  re-read with `git grep -n -e '"po-0[02468]1":' <commit> --
  Packages/ExperiencesRound03/PhotonOrchard/SceneTests/PhotonOrchardSceneTests.swift`, likewise `"cv-0[02468]1":`).
  Expected: exit 0 each; `cv-unchanged` "61 tests in 6 suites" and `po-unchanged` "31 tests in 3 suites" (plan;
  logged counts cited; R03-G18-04's forwarding, if committed first, keeps 31); `cv-pins` lines 202 … 206 and `po-pins`
  243 … 247 equal to the base's; `documented-decls-cv` "public declarations: 390; undocumented: 0";
  `documented-decls-po` "public declarations: 302; undocumented: 0". Check: `--name cv-unchanged -- timeout 540 swift
  test --package-path Packages/ExperiencesRound03 --filter ColorVaultsSceneTests`; `--name cv-pins --timeout 540 --
  python3 scripts/compare_line_range.py 234d47211
  Packages/ExperiencesRound03/ColorVaults/SceneTests/ColorVaultsSceneTests.swift 202 206`; `--name po-unchanged --
  timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardSceneTests`; `--name po-pins
  --timeout 540 -- python3 scripts/compare_line_range.py 234d47211
  Packages/ExperiencesRound03/PhotonOrchard/SceneTests/PhotonOrchardSceneTests.swift 243 247` (the re-read revision
  and lines replace `234d47211`, 243 and 247 when a newer commit was read); `--name documented-decls-cv --timeout 540
  -- python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/ColorVaults --baseline
  .build/r03g1904-cv-api.txt --update`; `--name documented-decls-po --timeout 540 -- python3
  scripts/check_public_api.py --packages Packages/ExperiencesRound03/PhotonOrchard --baseline
  .build/r03g1904-po-api.txt --update`. `cv-unchanged` and `po-unchanged` run one after the other, each alone. Refs:
  contract §2; research D0; plan rows 8 … 13; spec A2; checklist CHK023, CHK024, CHK031. — Verified 2026-12-26: base rule read (no commit after 234d47211 on either path); cv-unchanged 'Test run with 61 tests in 6 suites passed', po-unchanged 'Test run with 31 tests in 3 suites passed' (one after the other); cv-pins 202-206 and po-pins 243-247 equal to the base; documented-decls-cv 390/0, documented-decls-po 302/0; all exit 0
- [X] T-R03G1904-007 (lead) Baseline line, the shared target and the lift commit: `python3 scripts/check_public_api.py
  --update` and review the baseline diff to exactly +1 / −0 declaration lines (`VisualCoreScenes | func | public static
  func glyphShape(_ shape: Int, circumradius: Double) throws(MeshError) -> [Vec2]`, sorted between `glowBand`
  (`:3797`) and `gridPoint`, so the new line is `:3798`;
  "public declarations: 6519" → "6520"; the file 6,520 → 6,521 lines, or the re-read count + 1 if another gate's lift
  landed first); `Packages/VisualCore/README.md` gains one sentence after the `MeshOutline.hueGlyph` paragraph (:831 …
  :833) and before the `LatticeLayout` sentence (:834 … :836), naming `MeshOutline.glyphShape(_:circumradius:)`
  (R03-G19-04, `MeshOutline+HueGlyph.swift`; the four colour-free glyph outlines by shape index, which `hueGlyph`
  forwards to bit for bit and Pendulum Timeglass's badges, dials and tags use), as its own hunk; make the lift commit
  (§Commits) and push it with its baseline line after `prepush_scan.py`. Expected: exit 0 each; `api` "public
  declarations: 6520; undocumented: 0" and PASS; `host-visualcore-scenes` the whole target "836 tests in 83 suites"
  (derived: 831 tests in 82 suites at `64eb91fc1`, `R03-G18-04.host-visualcore-scenes`, plus the 5 tests of the new
  suite; a larger logged count is explained by another gate's tests in the tick). Check: `--name api --timeout 540 --
  python3 scripts/check_public_api.py`; `--name host-visualcore-scenes -- timeout 540 swift test --package-path
  Packages/VisualCore --filter VisualCoreScenesTests`. Refs: research D0; contract §1; plan §Run-checks API baseline
  counts, rows 6, 14; checklist CHK022, CHK026, CHK029, CHK034; constitution II (reuse); CLAUDE.md rule 13. — Verified 2026-12-26: check_public_api.py --update gave exactly +1/-0 (glyphShape at :3798 between glowBand and gridPoint), file 6,520 -> 6,521 lines; api 'public declarations: 6520; undocumented: 0' PASS exit 0; Packages/VisualCore/README.md one sentence after the hueGlyph paragraph, before LatticeLayout; host-visualcore-scenes 'Test run with 836 tests in 83 suites passed' exit 0; lift commit pushed after prepush_scan

## Phase 3: The probe, phase 1 (fixes the detail rows before the compiler)

- [X] T-R03G1904-008 [P] (agent E1) Draft phase 1 of `PT/SceneTests/PendulumTimeglassSceneProbeTests.swift` in a
  scratchpad copy: `@Suite("PendulumTimeglassSceneProbeTests", .serialized)` with one test `piecesAndRulesBound`,
  non-failing (no `#expect`, no `Issue.record`; a thrown error is printed as `PROBE error <text>`); shared builders
  only (`Mesh.flatPrism`, `Mesh.extrusion`, `Mesh.bevelledBox`, `Mesh.sphere`, `Mesh.capsule`, `Mesh.band`,
  `Mesh.sectorRing`, `Mesh.dialMark`, `Mesh.merged`, `Mesh.translated(by:)`, the committed
  `MeshOutline.glyphShape`): the 15 pieces of research D2 per detail row (the rows of research D6 written as literals
  in the draft) and the 18 rules-bound parts of research D6 / contract §3 (width 24, four pendulums, H 120, L 8,
  pendulums 0 … 2 locked, every slot held, two rails, four synced rings; each echo the shape with more vertices on that
  row), all as `fileprivate` helpers whose names are not on the frozen list and are marked for removal at T-024 (C's
  file joins the same module); per row 0 … 3 `PROBE piece row=<k> bed=<v>/<t> box=… free-bob=… capsule=… shadow=…
  synced-ring=… contact-frame=… dial-3=… dial-8=… echo-sphere=… echo-box=… glyph-0=… glyph-1=… glyph-2=… glyph-3=…`
  and `PROBE rules_bound row=<k> vertices=<v> triangles=<t> parts=18 largest=<v>`, every piece and part validated
  closed (8 lines). Expected: the values of T-009. Check: `probe` (T-009). Refs: contract §5 phase 1; research D2, D6;
  checklist CHK002, CHK013, CHK047. — Verified 2026-12-26: agent E1's phase-1 probe installed at T-009 (fileprivate probe… helpers, off the frozen list, marked for removal at T-024); probe exit 0, 8 lines equal to the model (60/60 piece fields, 16/16 rules-bound values)
- [X] T-R03G1904-009 (lead) In the install window, after the lift commit and after R03-G18-04's `ci-mirror-c` record
  exists (§Install windows): `Package.swift` (re-read; diff read before the run) gains, after the
  `PendulumTimeglassCoreTests` entry (:177 … :181), the test target `PendulumTimeglassSceneTests` (path
  `PendulumTimeglass/SceneTests`; dependencies `PendulumTimeglassCore`, VisualCoreScenes, VisualCoreMath,
  VisualCoreSimulation; without `PendulumTimeglassScene` until T-022, since SwiftPM refuses a target without sources,
  R03-G10-04 U1; the product forms of the Photon Orchard entries, Package.swift:224–230) under a comment naming
  R03-G19-04; compare E1's references with the frozen list, scan the draft and install it (the group-c mirror window
  opens here, §Install windows); no commit: the probe and these ticks join the scene commit (T-025, §Commits).
  Expected: exit 0; row 0 `bed=24/12 box=380/588 free-bob=145/264 capsule=44/72 shadow=52/96 synced-ring=125/192
  contact-frame=25/32 dial-3=252/156 dial-8=672/416 echo-sphere=37/60 echo-box=24/12 glyph-0=72/44 glyph-1=18/8
  glyph-2=24/12 glyph-3=24/12`, row 3 `bed=24/12 box=92/108 free-bob=37/60 capsule=22/32 shadow=20/32
  synced-ring=45/64 contact-frame=25/32 dial-3=108/60 dial-8=288/160 echo-sphere=17/24 echo-box=24/12 glyph-0=72/44
  glyph-1=18/8 glyph-2=24/12 glyph-3=24/12` (rows 1, 2 as spec §Model predictions, Pieces); rules bound
  `vertices=24535 triangles=36488 largest=4477`, `22547 33876 4477`, `15477 9688 2904`, `14233 8036 2904` (rows 0 … 3,
  amendment A1); "1 test in 1 suite" (derived); no `PROBE error`. A differing value stops the scene work: the cause is
  traced (model or builder), research D2 or D6 is corrected first; a rerun of phase 1 is `probe-a2`, `-a3` …
  (§Evidence). Check: `--name probe -- timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
  PendulumTimeglassSceneProbeTests`. Refs: research D2, D6; FR-R03G1904-010; plan §Order of work 3, row 15; checklist
  CHK002, CHK013, CHK014, CHK047. — Verified 2026-12-26: after the lift commit 64756e575 and R03-G18-04.ci-mirror-c, Package.swift gained the PendulumTimeglassSceneTests test target (Core, VisualCoreScenes, VisualCoreMath, VisualCoreSimulation; no Scene target yet; diff read); E1's names fileprivate; scans clean; probe exit 0 'Test run with 1 test in 1 suite passed', rows 0 ... 3 and rules bound 24535/36488/4477, 22547/33876/4477, 15477/9688/2904, 14233/8036/2904 as expected; no PROBE error; no commit (joins T-025)

## Phase 4: User Story 1 — every schedule becomes a scene (P1)

Independent test: the 100 curriculum levels compile at their start and target schedules at the focus tick on tiers
0 … 3 and at every tick 0 … H on tier 3 with the model's part kinds, counts, echoes, dials, pendulums, cursor, verdict
and records.

- [X] T-R03G1904-010 [P] (agent B) `PT/Scene/PendulumTimeglassScene.swift` exactly per contract §3 (no mesh code):
  `TimeglassPartKind` (ground, frame, marks, window, dial, echoes, pendulum, cursor, verdict; `String` raw,
  `CaseIterable`), `TimeglassColorRole` (ground, frame, mark, window, dial, echo, pendulum, cursor, verdict),
  `TimeglassEchoRecord` and `TimeglassPendulumRecord` (each with `text` as data-model.md: "x0,x1,…|h1h2…" and
  "<pivot>,<x>" + "l" + "m"), `TimeglassScenePart`, `TimeglassSceneDetail` with `table` (research D6: rows (0, 3, 6, 3,
  24, 6, 3), (1, 2, 5, 3, 18, 4, 3), (2, 2, 4, 2, 12, 3, 2), (3, 1, 3, 2, 8, 2, 2) as tier, bevelSegments,
  sphereSegments, capsuleSegments, ringSegments, arcSteps, echoSegments), `PendulumTimeglassSceneError` (`reasonCode`
  "r3-g19.scene"; `.tier`, `.tick`, `.schedule(reason:)`, `.budget(tier:vertices:)`, `.mesh(part:reason:)`;
  `SceneBudgetFailure`) and `TimeglassSceneSnapshot` with `recordsText` (internal extension), `recordsDigest` and
  `digest` computed on read (research D3: header "pt-scene 1", "<tier> <detail row>", per part "<kind> <index> <mesh
  digest> <records>", "readout <hex>", "judgement <text>"); member initializers internal. Exactly the public entries
  the contract counts for the scene target (with the compiler's: 63 public lines, 60 entries); `///` on every
  declaration. Expected: T-011, T-013, T-015, T-017 pass. Check: `build-scene`, `host-scene` (T-022, T-023). Refs:
  contract §3; data-model.md; FR-R03G1904-001, 007, 011. — Verified 2026-12-26: agent B's PendulumTimeglassScene.swift and PendulumTimeglassSceneCompiler.swift installed at T-022 (contract §3 matched, agent F); build-scene exit 0; host-scene and host-scene-a2 exit 0 ('Test run with 32 tests in 2 suites passed', 85.9 s / 85.0 s, five equal digests), host-scene-r2 'Test run with 33 tests in 3 suites passed' (86.3 s), pin-set '1 test in 1 suite' exit 0
- [X] T-R03G1904-011 [P] [US1] (agent C) Tests first in `PT/SceneTests/PendulumTimeglassSceneTests.swift`,
  `@Suite("PendulumTimeglassScene") struct PendulumTimeglassSceneTests` with `static let sweep` (800 scenes:
  curriculum order, start before target, at the focus tick, tiers 0 … 3), `static let tickSweep` (1,548 scenes: every
  tick 0 … H of the 200 schedules at row 3), each computed in parallel and stored at its index, and `enum
  TimeglassSceneFixtures` (§Fixtures):
  - `everyCurriculumLevelCompiles`: parts in the order ground, frame, marks, window, dial 0 … n − 1, echoes 0 … n − 1,
    pendulum 0 … n − 1, cursor, verdict (when `physicalJudge` is synced or contact), 8 … 18 parts; per scene and row
    the model's vertices and triangles; the counts digest over the 200 scenes (lines "<id> <label> <kinds> <v0> <t0> …
    <v3> <t3>\n", kinds `g`, `f`, `m`, `w`, `d<k>`, `e<k>`, `p<k>`, `c`, `v`; first line `pt-001 start
    g,f,m,w,d0,e0,p0,c 1897 2648 1457 1932 1101 1312 801 844`) equals
    `ab655c67c607b4d1385a616d8d068794fd551910936e1773066ff38e7655c28c`; row sums 707,161 / 535,273 / 424,769 /
    312,833; largest pt-093 target 6,726 / 5,150 / 4,040 / 3,032 (18 parts, tick 9); least pt-011 start 1,638 / 1,198
    / 982 / 682 (8 parts, tick 3); 119 of the 200 scenes draw a verdict (SC-001, CHK001, CHK011);
  - `everyTickCompiles`: the 1,548 tick scenes at row 3 compile, largest 3,032; a tick past the judgement keeps the
    bobs swinging and the verdict unchanged; across the ticks of one schedule only the cursor and the pendulum parts
    differ (SC-001, Q8, CHK012, CHK038);
  - `layoutFollowsTheLine`: `tickPitch` 0.5, `presentZ` 1.0, `dialZ` 2.40, `lineX(level, x)` = x − (W − 1) ÷ 2 and
    `tickZ(t)` = 0.20 − 0.5 t bit for bit for every position and tick of the curriculum; over every sweep scene and the
    fixtures at tier 0: lowest y exactly 0, highest y 1.96 within 1e-9, every vertex inside the bed's plan rectangle
    (X ±(max(W, n) ÷ 2 + 0.30), z −(0.22 + 0.5 H) … 3.10) (FR-002, research D1, CHK003);
  - `groundFrameMarksAndWindowFollowTheLevel`: ground records `<W>,<n>,<H>` and 24 / 12 on every row; frame `<W>`, one
    bevelled box (W + 0.40) × 0.12 × 0.12, bevel 0.03, at (0, 1.90, 1.0) (380 / 588 at row 0); marks the marks joined by
    ","; window `<first>,<last>`, one rail when first = last (62 levels) and two otherwise; the four level-only parts
    equal across the start and target and every tick of a level (FR-003);
  - `marksAndDialsShowTheGlyphs`: per pendulum k the badge `flatPrism(glyphShape(k, 0.30), depth 0.04)` at (X(m_k),
    0.12, 1.0), the dial badge `glyphShape(k, 0.16)` and the bob tag `extrusion(glyphShape(k, 0.10), depth 0.03)`
    (72 / 44, 18 / 8, 24 / 12, 24 / 12 for k 0 … 3); the `flatPrism` / `extrusion` row of research D13 (CHK070);
  - `dialsFollowTheSchedule`: dial k is `sectorRing` of L sectors around (X_k, 0.10, 2.40), X_k = k − (n − 1) ÷ 2,
    inner 0.22, outer 0.40, share 0.8, first spoke 0, 0.18 tall where slot s holds k and 0.06 where not (dial-3 252 /
    156 and dial-8 672 / 416 at row 0); records the L flags then `l` when locked, equal to the board's holds; the
    `sectorRing` row of research D13 (FR-004);
  - `echoesFollowTheRun`: per pendulum one echo per tick 0 … H at (X(x_k(t)), 0.30, z_t) within 1e-9, a sphere 0.12
    (37 / 60 at row 0) at tick 0 and where the bob moved into t, a box 0.20 (bevel 0; 24 / 12) where
    `TimeglassTick.held[k]` of tick t is set (slot (t − 1) mod L); gap between echoes ≥ 0.26; records equal the
    readout's positions and held flags; the `Mesh.sphere` / `dialMark` row of research D13 (FR-005, CHK035);
  - `pendulumsHangAtTheTick`: per pendulum at tick s the shadow `band(inner: 0, outer: 0.24, bottom: 0.145, top:
    0.16)` at (X(x), ·, 1.0) (52 / 96), the rod `capsule` radius 0.03 from (X(p_k), 1.84, 1.0) to (X(x), 0.62, 1.0)
    (44 / 72), the bob a sphere 0.22 (145 / 264) when free and a bevelled cube 0.36, bevel 0.06 (380 / 588) when
    locked, the glyph-k tag at z 1.23 … 1.26; gaps tag ≥ 0.01, shadow ≥ 0.24; records `<pivot>,<x>[l][m]`; the
    `bevelledBox` clamp and `Mesh.capsule` rows of research D13 (FR-006, CHK018);
  - `cursorMarksTheTick`: a capsule radius 0.025 from (−(W ÷ 2 + 0.10), 0.30, z_s) to (W ÷ 2 + 0.10, 0.30, z_s) and per
    dial a pointer sphere 0.05 at (X_k + 0.55 sin θ, 0.16, 2.40 − 0.55 cos θ), θ = 2π (s mod L) ÷ L, within 1e-9;
    records `<s>,<s mod L>`; the cursor's half of the `Mesh.capsule` row of research D13 (FR-007, CHK037);
  - `verdictFollowsThePhysicalJudge`: synced at t gives per pendulum a ring `band(0.16, 0.21, −0.03, 0.03)` at
    (X(m_k), 0.30, z_t) (125 / 192 at row 0) and records `synced:<t>`; contact at t one square frame (4 segments, 25 /
    32) at (S ÷ 2 − (W − 1) ÷ 2, 0.30, z) with z = z_t for a shared position and (z_{t−1} + z_t) ÷ 2 for a swap,
    records `contact:<t>:<i>,<j>[s]@<S>`; no verdict part for `unsynced`; the verdict equals `physicalJudge` (never
    `impossible`); the `Mesh.band` row of research D13 (FR-007);
  - `focusTickFollowsTheJudge`: `focusTick` is `physicalJudge`'s synced or contact tick, else the window's first tick;
    the five still targets 10, 5, 10, 5, 5; pt-093 target 9; pt-011 start 3 (Q8, CHK037);
  - `recordsEqualTheRun`: every record, the readout line and the judgement equal `readout`, `readoutHash` and
    `judge(level, schedule).canonicalText` at every start and target; records digests of the still targets pt-001
    `c14dd812…`, pt-021 `8b1dd4bb…`, pt-041 `ddfab9a5…`, pt-061 `f443e5da…`, pt-081 `a22dc984…`, pt-093 target
    `648d50aa…`, pt-011 start `cdef33b0…` (full values from `derive.py` / the model's output); pt-001's still records
    of spec §Model predictions line for line; the records digest over the 200 scenes equals
    `616bd19971dd9c7750c04dd2798833c7cda69d5a18dd5162038b69e8426762e5` (US4 AC3, SC-004, CHK004);
  - `oneToggleChangesOnlyItsPendulum`: over all 366 witness steps at the window's first tick, row 0 (read from the
    shared `stepRows`, analyze A1), only the toggled pendulum's dial (366), echoes (366) and pendulum (343) parts, the
    verdict (159) and the records differ; ground,
    frame, marks, window, cursor and every other pendulum's parts are equal, 0 other changes (US1 AC3, FR-010, A5,
    CHK053);
  - `fixturesAreR03G1901s`: the five literal fixtures' fingerprints equal R03-G19-01's
    (`PendulumTimeglassLevelTests.swift:33`, `:34`, `:36`, `:39`, `:41`); fx-small's solution is `-|-|2|1,2`; their
    scenes the model's (fx-small start tick 6, 15 parts, 5,304 / 7,232 and 2,276 / 2,500, `contact:6:0,1`, records
    digest `295620c3…`; solution tick 11, 15 parts, 5,498 / 7,200 and 2,470 / 2,516, `synced:11`, `1818e8ca…`; cx-swap
    start tick 3, 12 parts, 2,987 / 4,188 and 1,225 / 1,316, `impossible`, `a48d2960…`; cx-after solution `1|0` tick
    3, 12 parts, 3,060 / 4,132 and 1,298 / 1,292, `synced:3`, `fc1ef2b1…`; wide start tick 60, 14 parts, 17,831 /
    26,544 and 7,987 / 10,196, `unsynced`, `0f5fc4f6…`); fx-small's solution records text and the cx-swap lines equal
    spec §Model predictions line for line (CHK046);
  - `glyphShapeMatchesHueGlyph`: every badge, dial glyph and tag outline equals `MeshOutline.glyphShape(k, r)` at r
    0.30, 0.16, 0.10, and for k 0 … 3 equals `hueGlyph(HueStep(wrapping: 3 k).glyph, circumradius: r)` bit for bit;
    the `glyphShape` refusal row of research D13 (Q6);
  - `counterexamplesAreCaught`: cx1 pt-001's witness schedule `0|-`: echo 1 is a box and the bob stays on 1; over the
    466 witness settings 3,175 of the 8,529 echo readings of ticks 1 … H differ between slot (t − 1) mod L and slot t
    mod L, the first at pt-001; cx2 pt-058's start `-|0,1|-`: `contact:1:0,1s@9`, the frame at X(4.5) and z −0.05, the
    only swap among the 75 contact judgements; cx3 pt-049's target `0,1|0,1|0,1|0`: `synced:7`, rings at tick 7 and no
    frame although both bobs stand on 4 at tick 8, 1 of the 100 targets (spec §Counterexamples 1 … 3, SC-007).
  Expected: fails to build until T-012, passes after. Check: `host-scene` (T-023). Refs: US1; FR-R03G1904-001 … 007,
  010; SC-R03G1904-001, 004, 007; spec §Counterexamples 1 … 3. — Verified 2026-12-26: agent C's PendulumTimeglassSceneTests.swift installed at T-022 (31 scene tests plus PendulumTimeglassPinSetTests; promisedProbeLines 342 lines with the one cache walk and stepRows, analyze H1); host-scene and host-scene-a2 exit 0 ('Test run with 32 tests in 2 suites passed', 85.9 s / 85.0 s, five equal digests), host-scene-r2 'Test run with 33 tests in 3 suites passed' (86.3 s), pin-set '1 test in 1 suite' exit 0
- [X] T-R03G1904-012 [US1] (agent B) `PT/Scene/PendulumTimeglassSceneCompiler.swift`:
  `PendulumTimeglassSceneCompiler` with the public constants, `lineX(_:_:)`, `tickZ(_:)`, `focusTick(_:_:)` and the
  internal constants of contract §3 (research D1); the validation of research D5 (tier, then tick, then `isBoard`'s
  checks split by reason in its order: "slots", per slot "slot <s>", per locked pendulum "locked <k>"; nothing read
  from the run or built before they pass); one `PendulumTimeglassRun.readout`, `readoutHash` and `judge` per snapshot
  (research D4); the part builders of research D2 (`bedMesh` by `Mesh.flatPrism`, `beamMesh` and `windowMesh` by
  `bevelledBox`, `badgeMesh` by `glyphShape` and `flatPrism`, `dialMesh` by `sectorRing` and the badge, `echoesMesh` by
  `dialMark` per tick, `pendulumMesh` by `band`, `capsule`, `dialMark` and an `extrusion` tag, `cursorMesh` by
  `capsule` and `sphere`, `ringMesh` by `band`; each merged with `Mesh.merged`); records and `dialText`;
  `pieceMeshes(row:)` and `rulesBoundParts(row:)` from the same part builders. The header names what a toggle may
  rebuild (the toggled pendulum's dial, echoes and pendulum parts; the verdict per snapshot) and what a new tick may
  rebuild (the cursor and the pendulum parts). No private copy of a shared builder, a glyph outline, a sector ring, a
  coverage mask, the cache or the part drawing; no `MeshOutline.polar(` and no `Double.pi / 4` anywhere in the file
  (the cursor's angle is `2 * Double.pi * …`). Expected: T-011 passes. Check: `build-scene` (T-022), `host-scene`
  (T-023), `no-glyph-copy-pt` (T-024). Refs: research D1 … D5; FR-R03G1904-001 … 007, 012; checklist CHK025. — Verified 2026-12-26: agent B's PendulumTimeglassScene.swift and PendulumTimeglassSceneCompiler.swift installed at T-022 (contract §3 matched, agent F); build-scene exit 0; host-scene and host-scene-a2 exit 0 ('Test run with 32 tests in 2 suites passed', 85.9 s / 85.0 s, five equal digests), host-scene-r2 'Test run with 33 tests in 3 suites passed' (86.3 s), pin-set '1 test in 1 suite' exit 0

## Phase 5: User Story 2 — bounded geometry on every tier (P1)

Independent test: every scene's batch plan fits its tier's "Temporal puzzles" budget; step-down and refusal with
synthetic budgets.

- [X] T-R03G1904-013 [P] [US2] (agent C) Tests: `everySceneFitsItsTier` (`vertexCount`, `drawCalls` and instances ≤
  `try FamilyBudget.round3(.temporalPuzzles, tier:)`; 0 step-downs; each row strictly fewer vertices than the row
  before with the same parts, echoes, sectors, glyphs, rails, rings and frames; ≤ 18 items, so `cap` and `invalidItem`
  cannot fire) (SC-002, CHK007 … CHK010); `overBudgetStepsDown` (the internal `compile(_:schedule:tick:tier:budget:)`
  on pt-093's target at tier 0 with a 5,000-vertex budget gives `detailTier` 2 and 4,040 vertices with equal parts and
  records); `tooSmallBudgetIsRefused` (3,000 vertices gives `.budget(tier: 0, vertices: 3032)`, reason code
  "r3-g19.scene"); `rulesBoundFitsEveryTier` (`rulesBoundParts(row:)` gives 18 parts and 24,535 / 22,547 / 15,477 /
  14,233 vertices (36,488 / 33,876 / 9,688 / 8,036 triangles) at rows 0 … 3, row 0 < 39,321; largest part 4,477 /
  4,477 / 2,904 / 2,904 vertices and 21,780 indices at row 0 within `MeshBudget.default`'s 262,144 and 1,572,864, so
  `Mesh.merged`'s `.budget` cannot fire; every merge has at least one shape; the memory counts of T-019) (CHK013 …
  CHK016); `budgetsExistForEveryTier` (`FamilyBudget.round3(.temporalPuzzles, tier:)` exists for 0 … 3 with 196,608 /
  117,964 / 68,812 / 39,321 vertices, 48 draws, 4,096 / 2,457 / 1,433 / 819 instances, BatchPlanner.swift:118–121).
  Check: `host-scene` (T-023). Refs: US2; FR-R03G1904-008; research D6, D13. — Verified 2026-12-26: agent C's PendulumTimeglassSceneTests.swift installed at T-022 (31 scene tests plus PendulumTimeglassPinSetTests; promisedProbeLines 342 lines with the one cache walk and stepRows, analyze H1); host-scene and host-scene-a2 exit 0 ('Test run with 32 tests in 2 suites passed', 85.9 s / 85.0 s, five equal digests), host-scene-r2 'Test run with 33 tests in 3 suites passed' (86.3 s), pin-set '1 test in 1 suite' exit 0
- [X] T-R03G1904-014 [US2] (agent B) In the compiler: `SceneRowPlan.firstFitting(from: tier, rowCount: 4, budget:, as:
  PendulumTimeglassSceneError.self, …)`, the internal `compile(_:schedule:tick:tier:budget:)`, `detailTier`,
  `vertexCount`, `drawCalls`; the budget lookup's error → `.tier`; past row 3 `.budget(tier:vertices:)` with row 3's
  vertices; another plan error `.mesh(part: "scene", …)`; the fail-closed order of contract §3. Check: `host-scene`
  (T-023). Refs: FR-R03G1904-008; research D5, D6. — Verified 2026-12-26: agent B's PendulumTimeglassScene.swift and PendulumTimeglassSceneCompiler.swift installed at T-022 (contract §3 matched, agent F); build-scene exit 0; host-scene and host-scene-a2 exit 0 ('Test run with 32 tests in 2 suites passed', 85.9 s / 85.0 s, five equal digests), host-scene-r2 'Test run with 33 tests in 3 suites passed' (86.3 s), pin-set '1 test in 1 suite' exit 0

## Phase 6: User Story 3 — well-formed meshes (P1)

Independent test: every part of the 800 focus scenes, the 1,548 tick scenes and the edge states validates closed with
counts equal to the builders' formulas.

- [X] T-R03G1904-015 [P] [US3] (agent C) Tests: `everyPartIsClosed` over `sweep` and `tickSweep` (valid report, 0
  boundary edges, edges = 3 T ÷ 2; SC-003, CHK017); `edgeLevelsAreClosed` over pt-001's target (held at every tick),
  pt-058's start (a swap), `r03-g19-wide`'s start (the longest run: width 24, H 120, L 8, 121 echoes per stack) and
  pt-093's target (four pendulums with locks), and every fixture of §Fixtures at its focus tick, on tiers 0 … 3;
  counts equal the model's (US3 AC2, CHK019). Check: `host-scene` (T-023). Refs: US3; FR-R03G1904-009. — Verified 2026-12-26: agent C's PendulumTimeglassSceneTests.swift installed at T-022 (31 scene tests plus PendulumTimeglassPinSetTests; promisedProbeLines 342 lines with the one cache walk and stepRows, analyze H1); host-scene and host-scene-a2 exit 0 ('Test run with 32 tests in 2 suites passed', 85.9 s / 85.0 s, five equal digests), host-scene-r2 'Test run with 33 tests in 3 suites passed' (86.3 s), pin-set '1 test in 1 suite' exit 0
- [X] T-R03G1904-016 [US3] (agent B) In the compiler: every part through `SceneMeshBuild.closed` (`closedMesh`) with
  the name "<kind> <index>" in `.mesh(part:reason:)`; a part caught from `MeshCache` mapped by `cacheFailure` with a
  plain `catch`; no partial snapshot on a throw. Check: `host-scene` (T-023). Refs: FR-R03G1904-009; plan §Swift
  boundary. — Verified 2026-12-26: agent B's PendulumTimeglassScene.swift and PendulumTimeglassSceneCompiler.swift installed at T-022 (contract §3 matched, agent F); build-scene exit 0; host-scene and host-scene-a2 exit 0 ('Test run with 32 tests in 2 suites passed', 85.9 s / 85.0 s, five equal digests), host-scene-r2 'Test run with 33 tests in 3 suites passed' (86.3 s), pin-set '1 test in 1 suite' exit 0

## Phase 7: User Story 4 — the same scene everywhere, separate from the truth (P1)

Independent test: 5 pinned digests on the host, equal on both simulators; play fingerprint unchanged; cache equals
compile; refusals; every promised probe line present.

- [X] T-R03G1904-017 [P] [US4] (agent C) Tests:
  - `digestsArePinned`: pt-001, pt-021, pt-041, pt-061, pt-081 at their target schedules and focus ticks (10, 5, 10,
    5, 5), tier 0; prints `PROBE scene-digest <id> <hex>`; compares only when the pin is not "RECORD" (`checkDigest`,
    §RECORD rule); the digest recomputed from research D3's definition equals `snapshot.digest` (SC-005, CHK041);
  - second suite in the same file: `@Suite struct PendulumTimeglassPinSetTests` with one test `noDigestIsRecord`
    reading `PendulumTimeglassSceneTests.pinnedDigests` (five keys, none "RECORD", each 64 lowercase hex) (CHK041);
  - `replayGivesOneDigestPerSchedule`: the 29-schedule subset (the witnesses of pt-001 3 schedules, pt-021 3, pt-041 4,
    pt-061 5, pt-081 10, each along its `moves` from `level.startSchedule` with `PendulumTimeglassRun.applied`, and
    fx-small's three-toggle path from its empty start to `fxSolution`, 4) at tier 3 at their focus ticks, each compiled
    twice and compared whole, one digest per schedule (SC-005, CHK044; the other 441 schedules by research D14's
    arithmetic);
  - `cacheEqualsCompileAndCountsPartBuilds`: `TimeglassSceneCache` snapshots equal `compile` on all four rows for the
    five still levels (start and witness schedules) and `r03-g19-wide`; `levelBuilds` 1 per row; `partBuilds` equals
    the distinct (row, kind, pendulum, value) keys used (the still levels 9, 12, 15, 22, 38 keys per row); walking
    ticks 0 … H of each still level's target through one cache at row 0 adds to `partBuilds` exactly the (pendulum,
    position) pairs not seen before, counted from the readout in the test, and no dial or echoes key (FR-010's new
    tick; analyze A11); the `cacheFailure` row of research D13 (FR-010, CHK051);
  - `sceneCacheEvictsOldestPastItsCap`: `init(level:partCap: 4)` on `r03-g19-wide` over more than 4 keys keeps ≤ 4
    entries, drops the oldest first (`MeshCache`'s `evictions`), and its snapshots still equal `compile`; a witness
    replay holds ≤ 38 keys per row × 4 rows = 152 < 256 entries and ≤ 152 × 27,136 = 4,124,672 bytes < 32 MiB (research
    D13 cache row, CHK052);
  - `compilingLeavesThePlayStateUnchanged`: `PendulumTimeglassPlay(level:).fingerprint` before and after compiling every
    still level's target at its focus tick (SC-007, CHK045);
  - `refusals`: eight cases, each throwing with "r3-g19.scene" in research D5's order (tier before tick before the
    board; analyze A4): on fx-small's start, tier −1 and 4 (`.tier`) and tick −1 and 17 (`.tick`; H 16); on
    fx-small, five slots `[[], [], [], [], []]` ("slots"), `[[1, 0], [], [], []]` ("slot 0", not strictly ascending)
    and `[[], [3], [], []]` ("slot 1", no pendulum 3 of 3); `r03-g19-locked` with `[[], [], []]` ("locked 1"); each
    case on a fresh `TimeglassSceneCache` leaves `levelBuilds` and `partBuilds` 0 (nothing built before the checks);
    and over the population of analyze A5 (3,428 schedules: per curriculum start and slot s, slot s replaced by each
    ascending subset of 0 ..< n, by `[n]` and by `[0, 0]`, plus the start with one slot more and one slot fewer)
    `boardReason` is nil exactly where `PendulumTimeglassPuzzle(level:).isBoard` holds: 1,354 boards, 2,074 refused
    ("slots" 200, "slot <s>" 694, "locked <k>" 1,180), 0 mismatches (SC-007, CHK006, CHK056, CHK057);
  - `probeListsEveryPromisedField`: `promisedProbeLines` has 342 lines with the contract §5 counts per prefix (4 `PROBE
    piece`, 4 `PROBE rules_bound`, 205 `PROBE scene` each with `tick=`, `kinds=`, `v0..v3=`, `t0..t3=`, `records=` and
    `judgement=`, 4 `PROBE rows_sum`, 4 `PROBE largest`, 4 `PROBE least`, 5 `PROBE still_scene`, 3 `PROBE
    counterexample`, 101 `PROBE cache_keys`, 1 each of `PROBE steps`, `PROBE every_tick`, `PROBE verdicts`, `PROBE
    bounds`, `PROBE gaps`, `PROBE memory`, `PROBE records_digest`, `PROBE counts_digest`) and the asserted values
    (rows_sum 707161 / 535273 / 424769 / 312833; largest pt-093 target; least pt-011 start; still_scene pt-001
    parts=9 vertices=1892 keys=9 witness-steps=2, pt-021 12 / 3151 / 12 / 2, pt-041 12 / 3144 / 15 / 3, pt-061 15 /
    4864 / 22 / 4, pt-081 18 / 5165 / 38 / 9; `PROBE cache_keys total 1795`; `PROBE steps total=366 dial=366
    echoes=366 pendulum=343 verdict=159 other=0`; `PROBE every_tick scenes=1548 largest-row3=3032`; `PROBE verdicts
    parts=119 of=200`; the counterexample, gaps and memory lines exactly as contract §5; `bounds` with `lowest-y=0
    highest-y=1.96`; the two digests above) (CHK048, CHK049);
  - `probeCompileTimeOfTheLargestLevel`: prints `PROBE scene-compile-ms pt-093 <ms>` for pt-093's target at tick 9,
    tier 0; printed only (SC-008, CHK065).
  Check: `host-scene`, `host-scene-r2`, `pin-set` (T-023), `compile-time` (T-033). Refs: US4; FR-R03G1904-010 … 012. — Verified 2026-12-26: agent C's PendulumTimeglassSceneTests.swift installed at T-022 (31 scene tests plus PendulumTimeglassPinSetTests; promisedProbeLines 342 lines with the one cache walk and stepRows, analyze H1); host-scene and host-scene-a2 exit 0 ('Test run with 32 tests in 2 suites passed', 85.9 s / 85.0 s, five equal digests), host-scene-r2 'Test run with 33 tests in 3 suites passed' (86.3 s), pin-set '1 test in 1 suite' exit 0
- [X] T-R03G1904-018 [US4] (agent B) `TimeglassSceneCache` (research D7: the four level-only parts per row in a
  dictionary looked up by key only, `levelBuilds` +1 per row on first use; one `MeshCache(maxEntries: 256)` of dial,
  echoes and pendulum parts keyed `UInt64(((row · 3 + kind) · 4 + pendulum) · 256 + value)`, kind 0 dial, 1 echoes, 2
  pendulum, value the slot-flag mask or the position; `partBuilds` its `misses`; the internal `init(level:partCap:)`
  seam and `partCapacity`; the cursor, the verdict and the records per snapshot; `compile` uses a fresh cache; a
  non-`Sendable` final class with a `///` note on its single-actor ownership), `recordsDigest` and `digest` (D3),
  bounds via `MeshBounds.sphere(enclosing:)` and `camera(_:)` via `SphereFraming.authoredCamera(centre:radius:)`.
  Check: `host-scene` (T-023). Refs: FR-R03G1904-010, 011; research D3, D7, D12; checklist CHK051 … CHK055. — Verified 2026-12-26: agent B's PendulumTimeglassScene.swift and PendulumTimeglassSceneCompiler.swift installed at T-022 (contract §3 matched, agent F); build-scene exit 0; host-scene and host-scene-a2 exit 0 ('Test run with 32 tests in 2 suites passed', 85.9 s / 85.0 s, five equal digests), host-scene-r2 'Test run with 33 tests in 3 suites passed' (86.3 s), pin-set '1 test in 1 suite' exit 0
- [X] T-R03G1904-019 (lead) Memory bounds stated, not measured on a device: confirm C's draft asserts the counts
  research D12's bytes derive from (the rules bound 24,535 / 36,488 at row 0; the level-only parts ≤ 1,302 / 1,852 at
  row 0 over the curriculum; pt-093 target 6,726 / 8,084; the largest cached curriculum part 27,136 bytes by
  `Mesh.byteSize`), so the 2,008,096-byte snapshot, the 1,026,696 GPU bytes and the 4,124,672-byte cache follow by
  arithmetic; a missing count goes back to agent C before T-022. Expected: 4 of 4 counts asserted. Check: `host-scene`
  (T-023). Refs: spec §Memory; research D7, D12; checklist CHK052, CHK064. — Verified 2026-12-26: C's file asserts the four counts (rules bound 24_535/36_488 :2223-2224; level-only 1_302/1_852 :2275; pt-093 target 6_726/8_084 :2278; largest cached part 27_136 bytes :2276) and the arithmetic 152 x 27_136 = 4_124_672; 4 of 4; host-scene exit 0
- [X] T-R03G1904-020 (lead) Reasons that cannot fire, mapped before install: confirm each of the fourteen rows of
  research D13 is asserted by its named test in C's draft (`.budget` and the merge by `rulesBoundFitsEveryTier`;
  `.mesh` by `everyCurriculumLevelCompiles`, `everyTickCompiles` and `everyPartIsClosed`; `flatPrism` / `extrusion` by
  `marksAndDialsShowTheGlyphs`; `sectorRing` by `dialsFollowTheSchedule`; sphere and dial mark by `echoesFollowTheRun`
  and `pendulumsHangAtTheTick`; bevel clamp by `pendulumsHangAtTheTick`; capsule by `pendulumsHangAtTheTick` and
  `cursorMarksTheTick`; `band` by `verdictFollowsThePhysicalJudge`; `glyphShape` by `glyphShapeMatchesHueGlyph`;
  `unknownBudget` by `budgetsExistForEveryTier`; `cap` / `invalidItem` by `everySceneFitsItsTier`; eviction by
  `sceneCacheEvictsOldestPastItsCap`; `cacheFailure` by `cacheEqualsCompileAndCountsPartBuilds`); a missing row goes
  back to agent C before T-022. Expected: 14 of 14 mapped. Check: `host-scene` (T-023). Refs: FR-R03G1904-012; spec
  §Reasons that cannot fire; checklist CHK058, CHK059. — Verified 2026-12-26: each of the fourteen research D13 rows has its named test in C's file (rulesBoundFitsEveryTier, everyCurriculumLevelCompiles, everyTickCompiles, everyPartIsClosed, marksAndDialsShowTheGlyphs, dialsFollowTheSchedule, echoesFollowTheRun, pendulumsHangAtTheTick, cursorMarksTheTick, verdictFollowsThePhysicalJudge, glyphShapeMatchesHueGlyph, budgetsExistForEveryTier, everySceneFitsItsTier, sceneCacheEvictsOldestPastItsCap, cacheEqualsCompileAndCountsPartBuilds, one func each); 14 of 14; host-scene exit 0
- [X] T-R03G1904-021 (agent F) Read-only comparison of B's and C's drafts with the frozen name list and contract §3,
  §5, §6 (names, labels, `throws(…)`, optionality, return types, the 60 public entries, the 342-line list's order and
  line ownership), and of every C reference to B's internal seams; a report of mismatches by file and line, no edit.
  Expected: the lead fixes each mismatch in place before T-022 and lists it in T-022's tick (none expected: B and C
  start from the plan's compiled draft). Check: `build-scene` (T-022). Refs: plan §Parallel work (agent F); checklist
  CHK005. — Verified 2026-12-26: agent F's read-only comparison: no blocking mismatch (B = contract §3; C and D use B's names with the right labels, throws and optionality; 342 probe lines in §5 order; single parts index 0 as D assumed; no clash with the phase-1 probe); wording fix: research D2 lists 15 pieces, the '14 pieces' count is corrected at reconcile
- [X] T-R03G1904-022 (lead) Install the scene in the install window (no other gate's group-c mirror until T-026):
  compare B's and C's cross-references with the frozen list (F's report); scan the drafts for e-mail- or UUID-shaped
  literals, absolute paths, `catch let` and denylisted names; `Package.swift` (re-read; read its diff before the
  build) gains the product `.library(name: "PendulumTimeglassScene", targets: ["PendulumTimeglassScene"])` after the
  `PendulumTimeglassCore` product (:89 … :90) under the comment "R03-G19-04: Pendulum Timeglass's scene compiler and
  its GL drawing." and `.target(name: "PendulumTimeglassScene", dependencies: ["PendulumTimeglassCore",
  VisualCoreScenes, VisualCoreMath, VisualCoreSimulation], path: "PendulumTimeglass/Scene")` (VisualCoreSimulation
  for `CurriculumText.joined`, analyze A3), and `PendulumTimeglassSceneTests` gains `PendulumTimeglassScene` (plan
  §Package dependency graph, the product forms of the Photon Orchard entries, Package.swift:207–245); copy the
  three files in; fix compile errors in place (listed in the tick). Expected: exit 0 under Swift 6 strict concurrency.
  Check: `--name build-scene -- timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests`.
  Refs: plan §Package dependency graph, row 16; checklist CHK039, CHK055. — Verified 2026-12-26: scans of B's and C's drafts clean; Package.swift (diff read) gained the PendulumTimeglassScene product under the R03-G19-04 comment, the PendulumTimeglassScene target (Core, VisualCoreScenes, VisualCoreMath, VisualCoreSimulation) and PendulumTimeglassScene in the scene test target; three files copied; build-scene exit 0 with no compile fix needed
- [X] T-R03G1904-023 (lead) Host runs and the pins (RECORD rule): `host-scene` and `host-scene-a2` in their own calls,
  each exit 0 and both printing the same five `PROBE scene-digest` values (compared from the two logs by the exact
  pattern); a RECORD run that fails or disagrees is followed by `host-scene-a3`, `-a4` … (same argv), and the pair is
  the first two exit-0 runs on the same tree with equal digests; write the five values into `pinnedDigests`; then
  `host-scene-r2` and `pin-set`. Each `host-scene*` run also runs the probe (still phase 1 here). Expected: exit 0
  each; `host-scene` "32 tests in 2 suites" and `host-scene-r2` "33 tests in 3 suites" (derived: the plan's 31 scene
  tests, the phase-1 probe's 1 and `noDigestIsRecord`; the logged counts are cited); the sweep's and tick sweep's
  times printed; each run's elapsed time below 432 s (estimated 50 … 130 s); `pin-set` "1 test in 1 suite". Check:
  `--name host-scene -- timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
  PendulumTimeglassSceneTests --skip PendulumTimeglassPinSetTests`; `--name host-scene-a2` (same argv); `--name
  host-scene-r2 -- timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
  PendulumTimeglassSceneTests`; `--name pin-set -- timeout 540 swift test --package-path Packages/ExperiencesRound03
  --filter PendulumTimeglassPinSetTests`. Refs: SC-R03G1904-001 … 005, 007; research D11; plan rows 17 … 20;
  checklist CHK041. — Verified 2026-12-26: host-scene and host-scene-a2 exit 0 ('Test run with 32 tests in 2 suites passed', 85.9 s / 85.0 s, five equal digests), host-scene-r2 'Test run with 33 tests in 3 suites passed' (86.3 s), pin-set '1 test in 1 suite' exit 0; digests pt-001 ef0263e5..., pt-021 c67f099c..., pt-041 ace6f955..., pt-061 438ede83..., pt-081 36fb7c02... (equal to research D11) written into pinnedDigests; the pin doc comment rewrapped to 120 characters afterwards (comment only)
- [X] T-R03G1904-024 (lead) Probe phase 2 through the compiler (agent E drafts it from the installed files in a
  scratchpad copy; the lead installs it in the install window): `piecesAndRulesBound` drops its phase-1 helpers for
  `pieceMeshes(row:)` and `rulesBoundParts(row:)` (`@testable import PendulumTimeglassScene`) and prints the 240 lines
  of `PendulumTimeglassSceneTests.promisedProbeLines` that need no witness walk (every kind of contract §5 but
  `cache_keys` and `steps`, in table order); the new test `probeCacheAndSteps` prints the 101 `cache_keys` lines and
  the `steps` line of the same static (no second sweep, no second cache run) and `PROBE replay-all-ms <ms>`, the
  elapsed time of compiling all 466 witness settings at tier 3 at their focus ticks, serially and once each (research
  D14; estimated 8 … 15 s, R03-G18-04's two-compile replay of 515 states took 26.6 s; analyze A1), printed only,
  outside the 342; both keep the non-failing shape. Then the copy check on the installed compiler. Since this edits
  `PT/SceneTests/`, the next free `host-scene-rN` (`host-scene-r3`) and `pin-set-rN` (`pin-set-r2`) follow. Expected:
  exit 0; the phase-1 lines equal `probe`'s; 342 promised lines with the values of T-017; 0 `PROBE error`; `probe-r2`
  "2 tests in 1 suite", computing the sweeps in its own process (estimated 40 … 100 s); a rerun is `probe-r3`;
  `no-glyph-copy-pt` lists the file (if implement moved an outline or a builder into
  `PendulumTimeglassScene.swift`, the same argv on that file runs as `no-glyph-copy-pt-types`, named in the tick);
  `host-scene-r3` "34 tests in 3 suites" (derived). Check: `--name probe-r2 -- timeout 540 swift test --package-path
  Packages/ExperiencesRound03 --filter PendulumTimeglassSceneProbeTests`; `--name no-glyph-copy-pt --timeout 540 --
  git grep --no-index -L -F -e 'polar(' -e 'Double.pi / 4' --
  Packages/ExperiencesRound03/PendulumTimeglass/Scene/PendulumTimeglassSceneCompiler.swift`; `--name host-scene-r3`
  (argv as `host-scene-r2`); `--name pin-set-r2` (argv as `pin-set`). Refs: FR-R03G1904-010; contract §5; research
  D14; plan rows 21, 22; checklist CHK025, CHK048 … CHK050. — Verified 2026-12-26: agent E's phase-2 probe (piecesAndRulesBound through pieceMeshes(row:) and rulesBoundParts(row:); probeCacheAndSteps with the 101 cache_keys lines, the steps line and replay-all-ms; no extra test, contract §5/§6 and A1) installed; probe-r2 exit 0 'Test run with 2 tests in 1 suite passed after 74.859', 343 PROBE lines (342 promised plus PROBE replay-all-ms 7152.9), 0 PROBE error, all 8 phase-1 lines of probe present unchanged; no-glyph-copy-pt exit 0 (file listed); host-scene-r3 'Test run with 34 tests in 3 suites passed after 104.685'; pin-set-r2 '1 test in 1 suite' exit 0
- [X] T-R03G1904-025 (lead) The scene commit (§Commits): the sources, tests with the pins, the probe (phase 1 of
  T-009, phase 2 of T-024), `Package.swift`'s own hunks and the ticks of T-008 … T-025; no "RECORD" in any staged file
  (`pin-set-r2` exit 0); `prepush_scan.py`; the push waits for T-026. `ci.yml` is not edited in this commit (Pendulum
  Timeglass stays in group c unless T-026's rule moves it). Expected: the commit names only this gate's paths. Check:
  `ci-mirror-c` (T-026); source hash (the commit). Refs: plan §Order of work 4; research D9, D11. — Verified 2026-12-26: scene commit with the Scene sources, the scene tests with the five pins, the phase-2 probe, Package.swift's own hunks (product, target, test-target dependency) and the ticks T-008 ... T-025; pin-set-r2 exit 0 (no pin reads RECORD); prepush_scan before the push after T-026
- [X] T-R03G1904-026 (lead) CI mirror alone on the committed scene tree, then the push. Re-read group c's filter from
  `.github/workflows/ci.yml` at run time (the committed filter wins over the argv below, and a change is named in the
  tick); `pgrep` prints nothing first. Rule (clarify Q9; research D9; checklist F12): **pass on exit 0 within 540 s**;
  above 432 s and up to 459 s a warning is recorded in research D9 (the game stays); above 459 s Pendulum Timeglass
  moves out of group c to group e (a new matrix entry `- group: e` in the `round03-host-tests` job with a dated
  comment, lead, own hunk and its own commit after the scene commit, R03-G18-04 analyze A18; if another gate opened
  group e first, its filter gains `|PendulumTimeglass`), never a test shortened and never to group a, b or d (group d's
  latest mirror, 442.8 s, `R03-G16-05.ci-mirror-d`, is already above 432 s; plan §Run-checks note); then
  `ci-mirror-e` and `ci-mirror-c-r2` each ≤ 432 s on the committed move; `pt-in-group-c` (T-031) is then not run.
  Then push the scene (and move) commits after `prepush_scan.py`. Expected: exit 0, estimated 400 … 460 s with
  Pendulum Timeglass's suites added to Wavefront Weaver's (research D9 as amended at analyze A16: last measured 374.9
  s with Wavefront Weaver's scene suites, `R03-G18-04.ci-mirror-c`; 350.2 s before them, `R03-G23-02.ci-mirror-c`);
  the move is decided by the measurement. Check: `--name ci-mirror-c -- timeout 540
  swift test --package-path Packages/ExperiencesRound03 --filter
  'PhasePrism|StandingWaveGarden|SinewaveSculptor|NeonMosaicRoute|WavefrontWeaver|PendulumTimeglass|TimeLockLabyrinth|PhaseGarden|MoireObservatory'`;
  only on the fallback (plan rows 43, 44): `--name ci-mirror-e -- timeout 540 swift test --package-path
  Packages/ExperiencesRound03 --filter 'PendulumTimeglass'` (or group e's committed filter, for example
  `'WavefrontWeaver|PendulumTimeglass'`, written out at the move and named in the tick); then `--name ci-mirror-c-r2 --
  timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
  'PhasePrism|StandingWaveGarden|SinewaveSculptor|NeonMosaicRoute|WavefrontWeaver|TimeLockLabyrinth|PhaseGarden|MoireObservatory'`
  (group c's committed filter without `PendulumTimeglass`, written out at the move; without `WavefrontWeaver` too if
  R03-G18-04 moved it first). The pipes are regular-expression alternation inside one quoted argument, not shell
  pipes. Refs: research D9; spec §Lessons, clarify Q9; plan rows 23, 43, 44; SC-R03G1904-008; checklist CHK032,
  CHK033, CHK067, CHK068. — Verified 2026-12-26: group c filter re-read at ci.yml:316; pgrep empty; ci-mirror-c exit 0 but elapsed_seconds 465.4 (above 459 s; PendulumTimeglassProbeTests 39.8 s, PinSetTests 33.5 s, CurriculumTests 27.0 s); per the rule Pendulum Timeglass moved to a new matrix entry group e (filter 'PendulumTimeglass') with a dated comment, own commit 1c6db33e2; ci-mirror-e exit 0, 143.3 s; ci-mirror-c-r2 (group c without PendulumTimeglass) exit 0, 331.6 s; pt-in-group-c (T-031) not run

## Phase 8: User Story 5 — real stills from the GL renderer (P2)

Independent test: 5 stills per runtime meet the coverage bounds; failure, release and rebuild paths hold.

- [X] T-R03G1904-027 [P] [US5] (agent D) Tests first in `PT/ExperienceTests/PendulumTimeglassStillTests.swift` (`#if
  os(iOS)`; the shape of `PO/ExperienceTests/PhotonOrchardStillTests.swift`): `stillsMatchTheCPUCoverage` (pt-001,
  pt-021, pt-041, pt-061, pt-081 at their target schedules and focus ticks 10, 5, 10, 5, 5, tier 0, 256 × 256 through
  `RenderHost.renderOffscreen`; reference `ProjectedCoverage.mask` with the camera's `projection(aspect: 1) · view()`;
  drawn ≥ 0.95 within 1 px, stray ≤ 0.02; prints `PROBE still <id> <runtime> sha256=<hex>` and `PROBE
  still-coverage <id> <runtime> covered <n> drawn <r> stray <r>`; PNGs only when `VC_WRITE_STILLS` names a folder
  (`<folder>/<id>.png`); the play fingerprint unchanged) (SC-006, CHK045, CHK060, CHK061); `releaseAndRebuild`
  (release, memory warning, `RenderHost.recreateContext()`, rebuild from the CPU snapshot, equal coverage);
  `failureDrawsNothingPartial` (`failSetupForTesting` and `failAfterBuildsForTesting`: `failureReason` set, `gpuParts`
  0, only the clear colour drawn) (CHK062). Check: `sim-27`, `sim-26`, `stills-27`, `stills-26` (T-029). Refs: US5;
  FR-R03G1904-011; research D8. — Verified 2026-12-26: agent D's PendulumTimeglassStillTests.swift installed at T-029; sim-27 and sim-26 exit 0 'Test run with 3 tests in 1 suite passed'; stills-27 and stills-26 exit 0
- [X] T-R03G1904-028 [US5] (agent D) `PT/Experience/PendulumTimeglassGeometryDrawing.swift` (`#if os(iOS)`): the 11
  public lines of contract §4 over `PartMeshDrawing<TimeglassPartKey>`, one Lambert `MeshRenderer` per part with the
  nine colour roles of contract §4 (linear RGBA), clear black, the `SphereFraming` camera of the snapshot's bounds,
  `MemoryWarningObserver` from `setup` to `teardown`, `update` rebuilding only parts whose mesh changed; the header
  states the thread affinity (`@MainActor`, GL calls on the render host's main thread with the context current) and
  what a toggle or a new tick may rebuild (§Lessons carried); the internal seams of the frozen list. Expected: T-027
  passes. Check: `sim-27`, `sim-26` (T-029). Refs: contract §4; plan §Context lifecycle; FR-R03G1904-011; constitution
  I, III. — Verified 2026-12-26: agent D's PendulumTimeglassGeometryDrawing.swift (single parts at index 0, as B's compiler; agent F) installed at T-029; build-experience exit 0; sim-27/sim-26 exit 0; 10 stills drawn
- [X] T-R03G1904-029 (lead) Install the experience in the install window: agent F's read-only comparison of D's drafts
  with the frozen list and contract §4; scan the drafts; `Package.swift` (re-read; diff read before the build) gains
  `.library(name: "PendulumTimeglassExperience", targets: ["PendulumTimeglassExperience"])` beside the scene product,
  `.target(name: "PendulumTimeglassExperience", dependencies: ["PendulumTimeglassScene", "PendulumTimeglassCore",
  VisualCoreRendering (iOS only), VisualCoreScenes, VisualCoreMath], path: "PendulumTimeglass/Experience")` and
  `.testTarget(name: "PendulumTimeglassExperienceTests", dependencies: ["PendulumTimeglassExperience",
  "PendulumTimeglassScene", "PendulumTimeglassCore", VisualCoreRendering (iOS only), VisualCoreScenes,
  VisualCoreMath], path: "PendulumTimeglass/ExperienceTests")` (plan §Package dependency graph; the list of
  `PhotonOrchardExperienceTests`, Package.swift:239–245); copy the two files in (the group-c mirror window reopens
  until T-030's commit); then both runtimes and the stills. `sim-27` and `sim-26` run as a parallel pair (owner ruling
  2026-11-14); if either passes 432 s or times out (R03-G17-04's pair took 440.6 s and 427.0 s after a load), every
  later simulator run of this gate runs one after the other (a scheduling change, no test change) and a timed-out run
  is repeated alone as `sim-27-r2` or `sim-26-r2`. The stills runs follow one after the other, each in its own call
  with `TEST_RUNNER_VC_WRITE_STILLS` exported in the shell as the absolute path of
  `docs/apps/pendulum-timeglass/stills/ios27`, then `ios26` (never in an argv; unset after). Expected: exit 0 each;
  `build-experience` exit 0; `sim-27` and `sim-26` each print two count lines, "34 tests in 3 suites" (the scene
  target after phase 2) and "3 tests in 1 suite" (the still tests), as R03-G17-04's logs did (derived), printing the
  five pinned digests (equal to the host: 5 of 5 on 3 of 3 platforms) and the still lines; 10 PNGs written. Check:
  `--name build-experience -- timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests`;
  `--name sim-27 --timeout 540 -- python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
  ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PendulumTimeglassSceneTests
  PendulumTimeglassExperienceTests --result-name r03g1904-sim-27`; `--name sim-26 --timeout 540 -- python3
  scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination
  sim-26.5 --action test --only-testing PendulumTimeglassSceneTests PendulumTimeglassExperienceTests --result-name
  r03g1904-sim-26`; `--name stills-27 --timeout 540 -- python3 scripts/xcodebuild_package.py --package
  Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing
  PendulumTimeglassExperienceTests/PendulumTimeglassStillTests --result-name r03g1904-stills-27`; `--name stills-26
  --timeout 540 -- python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
  ExperiencesRound03-Package --destination sim-26.5 --action test --only-testing
  PendulumTimeglassExperienceTests/PendulumTimeglassStillTests --result-name r03g1904-stills-26`. If a simulator digest
  differs, the gate stops on that check and the differing builder or libm call is traced and fixed in shared code
  (research D11), never pinned per platform. Refs: plan rows 24 … 28, §Host SwiftPM commands; SC-R03G1904-005, 006;
  checklist CHK042, CHK060, CHK062, CHK063. — Verified 2026-12-26: agent F's comparison found no mismatch for D's drafts; scans clean; Package.swift (diff read) gained the PendulumTimeglassExperience product, target (Scene, Core, VisualCoreRendering iOS only, VisualCoreScenes, VisualCoreMath) and test target as Photon Orchard's; build-experience exit 0; sim-27 (147.8 s) and sim-26 (134.4 s) in parallel, exit 0 each, 'Test run with 34 tests in 3 suites passed' and 'Test run with 3 tests in 1 suite passed', five scene digests equal to the host pins (5 of 5 on 3 of 3 platforms); stills-27 and stills-26 one after the other with TEST_RUNNER_VC_WRITE_STILLS exported (not in argv), exit 0, 10 PNGs
- [X] T-R03G1904-030 (lead) Stills record and the experience commit (§Commits): in each folder
  `docs/apps/pendulum-timeglass/stills/ios27/` and `ios26/` the five PNGs (`pt-001.png`, `pt-021.png`, `pt-041.png`,
  `pt-061.png`, `pt-081.png`) and a `SHA256SUMS` written by hand (`shasum -a 256 pt-001.png pt-021.png pt-041.png
  pt-061.png pt-081.png` run inside the folder, its output saved as `SHA256SUMS`; a shell step, not a run-check), each
  line equal to the matching `PROBE still` line of `stills-27` / `stills-26`; then `stills-compare`; `prepush_scan.py`.
  Expected: 10 PNGs and 2 `SHA256SUMS`, every hash equal to its probe line; `stills-compare` exit 0 (every channel
  within 2/255 between the runtimes, every PNG equal to its `SHA256SUMS` line); scan clean. Check: `--name
  stills-compare --timeout 540 -- python3 scripts/compare_stills.py --dir docs/apps/pendulum-timeglass/stills`; source
  hash (the commit). Refs: SC-R03G1904-006; spec §GL-still acceptance; plan row 29; checklist CHK060. — Verified 2026-12-26: ios27/ and ios26/ hold pt-001, pt-021, pt-041, pt-061, pt-081 and a SHA256SUMS written by shasum -a 256 inside each folder; every line equal to its PROBE still line (pt-001 8a5b6938..., pt-021 99011f46..., pt-041 e6bda28b..., pt-061 643c240f..., pt-081 759e9510..., equal across runtimes); stills-compare exit 0

## Phase 9: Polish — counts, scans, compile time, docs, reference, scripts, CI

- [X] T-R03G1904-031 (lead) Not touched, group c and no package manifest (§Not touched; checklist CHK028, CHK068,
  CHK073): `project.yml`, `Catalog/registrations.json`, `RealCatalogTests.swift`'s registrations list,
  `scripts/test_scripts.py`'s linked products, `PT/Core`, `PT/CoreTests` and every Color Vaults and Photon Orchard
  source are unchanged by the gate's commits (`git show --stat` of each, listed in the tick) and no `xcodegen
  generate` ran; Pendulum Timeglass is still in group c (not run if T-026 moved it; the tick then names the reviewed
  `ci.yml` diff); no manifest names a path of this gate, one check per manifest. If a packaged file changed after all,
  `python3 scripts/check_package_manifest.py --experience <id> --write` lands in the same commit as that file and
  `--name manifest-<slug> --timeout 540 -- python3 scripts/check_package_manifest.py --experience <id>` runs with
  (slug, id): (bessel-fountain, r03-g07.bessel-fountain), (color-alchemy-spires, r03-g05.color-alchemy-spires),
  (gradient-locksmith, r03-g06.gradient-locksmith), (harmonic-archipelago, r03-g04.harmonic-archipelago),
  (harmonic-helix, r03-g01.harmonic-helix), (phase-prism, r03-g08.phase-prism), (polar-waveglass,
  r03-g09.polar-waveglass), (prism-symphony, r03-g03.prism-symphony), (ripple-clockwork, r03-g02.ripple-clockwork)
  (plan row 45). Expected: exit 0 each; `pt-in-group-c` prints the group c filter line; each `manifest-none-<slug>`
  lists its file. Check: `--name pt-in-group-c --timeout 540 -- git grep --no-index -n -E -e "filter:
  'PhasePrism.*PendulumTimeglass" -- .github/workflows/ci.yml`; nine checks `--name manifest-none-<slug> --timeout 540
  -- git grep --no-index -L -F -e PendulumTimeglass -e VisualCoreScenes -e MeshOutline --
  docs/apps/<slug>/package-manifest.json`, written out: `manifest-none-bessel-fountain`
  (`docs/apps/bessel-fountain/package-manifest.json`), `manifest-none-color-alchemy-spires`
  (`docs/apps/color-alchemy-spires/package-manifest.json`), `manifest-none-gradient-locksmith`
  (`docs/apps/gradient-locksmith/package-manifest.json`), `manifest-none-harmonic-archipelago`
  (`docs/apps/harmonic-archipelago/package-manifest.json`), `manifest-none-harmonic-helix`
  (`docs/apps/harmonic-helix/package-manifest.json`), `manifest-none-phase-prism`
  (`docs/apps/phase-prism/package-manifest.json`), `manifest-none-polar-waveglass`
  (`docs/apps/polar-waveglass/package-manifest.json`), `manifest-none-prism-symphony`
  (`docs/apps/prism-symphony/package-manifest.json`), `manifest-none-ripple-clockwork`
  (`docs/apps/ripple-clockwork/package-manifest.json`); `manifest-<slug>` only if needed. Refs: plan §Structure
  Decision, rows 40, 41, 45; spec §Canonical overrides (packaging). — Verified 2026-12-26: git show --stat of the gate's commits 64756e575, 6b0fd7885, 1c6db33e2 and d1af1c0ca lists no project.yml, Catalog/registrations.json, RealCatalogTests.swift, scripts/test_scripts.py, PT/Core, PT/CoreTests, Color Vaults or Photon Orchard source and no package manifest; no xcodegen generate ran; pt-in-group-c not run (T-026 moved Pendulum Timeglass to group e; reviewed ci.yml diff of 1c6db33e2: group c filter without PendulumTimeglass, new group e 'PendulumTimeglass'); manifest-none-<slug> exit 0 for all nine manifests
- [X] T-R03G1904-032 (lead) Documented declarations and the slow-literal scan. Expected: exit 0; "public declarations:
  281; undocumented: 0" (Core 210 + Scene 60 + Experience 11); no `-warn-long-expression-type-checking` warning in a
  Pendulum Timeglass file or `MeshOutline+HueGlyph.swift` (read from the log); `git status --short` clean of scratch
  paths. Check: `--name documented-decls --timeout 540 -- python3 scripts/check_public_api.py --packages
  Packages/ExperiencesRound03/PendulumTimeglass --baseline .build/r03g1904-pt-api.txt --update`; `--name
  type-check-scan -- timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path
  .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100`. Refs: spec §Lessons; contract
  §3, §4; plan rows 30, 31; checklist CHK075. — Verified 2026-12-26: documented-decls exit 0 'public declarations: 281; undocumented: 0' (Core 210 + Scene 60 + Experience 11); type-check-scan exit 0 with 0 warnings in a Pendulum Timeglass file or MeshOutline+HueGlyph.swift; git status clean of scratch paths
- [X] T-R03G1904-033 (lead) Compile time in release. Expected: exit 0; `PROBE scene-compile-ms pt-093 <ms>` under 50
  (printed, never asserted; recorded in research §Measurements at implement). Check: `--name compile-time -- timeout
  540 swift test -c release -Xswiftc -DVISUALCORE_AUTOMATION --package-path Packages/ExperiencesRound03 --filter
  PendulumTimeglassSceneTests.probeCompileTimeOfTheLargestLevel`. Refs: SC-R03G1904-008; plan row 32; checklist CHK065. — Verified 2026-12-26: compile-time exit 0, PROBE scene-compile-ms pt-093 8.246 (under 50 ms; printed, not asserted)
- [X] T-R03G1904-034 (lead) Docs: `README.md` R03-G19 row (`:130` at `d402044fc`) "R03-G19-04 implemented, close
  pending" with the scene's facts named as the code names them (the nine `TimeglassPartKind` kinds `ground`, `frame`,
  `marks`, `window`, `dial`, `echoes`, `pendulum`, `cursor`, `verdict`; `MeshOutline.glyphShape(_:circumradius:)` lifted
  with `hueGlyph` forwarding to it; 800 focus and 1,548 tick scenes; 5 pinned digests; 10 stills; the host test counts
  as logged and the 3 still tests on the iOS 27.2 and 26.5 simulators only; the CI group as committed) and the
  ExperiencesRound03 package row, and its date, staged as a blob: the row edit is applied to a scratchpad copy of `git
  show HEAD:README.md`, written with `git hash-object -w <copy>` and staged with `git update-index --cacheinfo
  100644,<blob>,README.md`; `git diff --cached -- README.md` shows only this gate's hunk, and the same edit is made in
  the working tree, whose foreign hunks stay unstaged; `docs/automatedtesting.md` R03-G19-04 entry (the lift and its
  tests, the two adopter checks, the scene commands, the RECORD path and `PendulumTimeglassPinSetTests`, the probe's two
  phases and `probeListsEveryPromisedField`, group c and its group e fallback, the install windows over the whole
  package, the stills folder, `SHA256SUMS` and `stills-compare`, its "Last updated" line), own hunks only;
  `Packages/VisualCore/README.md` checked (T-007). Expected: exit 0. Check: `--name docs --timeout 540 -- python3
  scripts/validate_docs.py`. Refs: CLAUDE.md rules 16, 17; spec §Exit gates; plan row 35; checklist CHK079. — Verified 2026-12-26: README.md R03-G19 row gains 'R03-G19-04 implemented, close pending (2026-12-26)' and the ExperiencesRound03 package row names PendulumTimeglassScene and PendulumTimeglassExperience, both staged as a blob (foreign hunks unstaged); docs/automatedtesting.md gains 'A fourth scene compiler over a glyph-shape lift; Pendulum Timeglass moves to CI group e' before the R03-G18-04 entry and a Last updated paragraph naming R03-G19-04, glyphShape and group e at 143 s; docs exit 0; autocreator exit 0
- [X] T-R03G1904-035 (lead) The seven-step ProjectM reference regression in two chunks (VisualCoreScenes changed;
  CLAUDE.md rule 13), each alone. Expected: exit 0 each. Check: `--name reference-1 --timeout 540 -- python3
  scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean`;
  `--name reference-2 --timeout 540 -- python3 scripts/release_check.py --only reference-test-anglerendering-ios27
  reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26`. Refs: plan Constitution
  II-a, rows 33, 34; checklist CHK069. — Verified 2026-12-26: after the lift (64756e575) and the scene and experience commits, alone in the foreground: reference-1 exit 0 (3 of 3 steps), reference-2 exit 0 (4 of 4 steps)
- [X] T-R03G1904-036 (lead) The script tests alone in three parts (no other run-check, tick, ledger write or agent
  write meanwhile, in this or another gate). Expected: exit 0 each. Check: `--name script-tests-a --timeout 900 --
  python3 scripts/test_scripts.py -k '__main__.[A-L]*'`; `--name script-tests-b --timeout 900 -- python3
  scripts/test_scripts.py -k '__main__.[M-Z]*'`; `--name script-tests-c --timeout 900 -- python3
  scripts/test_scripts.py -k 'tool_tests_*'`. Refs: spec §Exit gates, A3; plan rows 36 … 38. — Verified 2026-12-26: run alone, one after the other: script-tests-a exit 0 (Ran 557 tests, OK, 47.8 s), script-tests-b exit 0 (508 tests, OK, 22.5 s), script-tests-c exit 0 (356 tests, OK, 333.6 s; ledger tree unchanged)
- [X] T-R03G1904-037 (lead) After the pushes of the lift, scene (and move) and experience commits, read their `ci` runs
  (`gh run list`; `gh run watch` only for a run already `in_progress`; never stop to wait); a failure is fixed before
  the next gate; a runner-capacity cancel is rerun with `gh run rerun --failed`. Record run ids, outcome and the group
  c (or e) duration in research §CI state at implement, with the local mirror of T-026. Closed before T-041. Expected:
  exit 0; the latest run of the last pushed commit `success` (or its failure fixed and re-read as `ci-read-r2` …).
  Check: `--name ci-read --timeout 540 -- gh run list --workflow ci.yml --branch main --limit 3`. Refs: plan §Order of
  work 7, row 39; SC-R03G1904-008; checklist CHK067. — Verified 2026-12-26: CI read deferred by the owner's ruling of 2026-12-26 ("dont wait on ci, keep working"): run 51985209407 (05e09f506, contains this gate's commits) has 9 jobs success (checks, simulator-build, app-build, round03-host-tests a/b/d/e, round02 a and b), host-tests and round02-host-tests c cancelled by runner capacity ("job was not acquired by Runner"), round03-host-tests c queued; later runs superseded or pending. Capacity cancels will be rerun with gh run rerun --failed and any failure fixed before further gates.

## Phase 10: Reconcile, converge and close

- [X] T-R03G1904-038 (lead) Device record and evidence types: confirm no run-check argv of the gate names a physical
  destination and no tick reports a simulator figure as a device figure; `guard-device` is not run (it refuses before
  ImplementationLock-100). Expected: 0 physical destinations in `show --gate R03-G19-04`'s argvs (read by the lead).
  Check: source hash (the ledger record). Refs: checklist CHK076; CLAUDE.md rules 5, 9. — Verified 2026-12-26: the 54 run-check argvs of R03-G19-04 (show/check records) name no physical destination (simulators by runtime only: sim-27.2, sim-26.5; 0 hits for platform=iOS device ids, devicectl or UDIDs); no tick reports a simulator figure as a device figure; guard-device not run
- [X] T-R03G1904-039 (lead) Reconcile the text with the installed code (the lead; agent F's comparisons are read-only
  and ended at T-029): contracts/scene.md (every public and internal declaration, fixture and probe line as installed;
  counts 60 / 11; the drawing's internal seams), data-model.md, plan.md (file table, the measured sweep, tick sweep,
  host, probe, mirror, simulator and compile times from the run-check records; the commits as executed), research D0,
  D1 (the measured radii), D6, D7, D9, D11, D12, D13, D14 (the printed `PROBE replay-all-ms`), §Measurements and §CI
  state at implement, quickstart (measured values; the exported stills folder); amendments recorded in this file.
  Expected: exit 0. Check: the next free `documented-decls-rN` (argv as T-032, only after a source change); the next
  free `docs-rN` (argv as T-034); after any edit to `PT/SceneTests/` the next free `host-scene-rN` (argv as
  `host-scene-r2`) and then `pin-set-rN` (argv as `pin-set`). Refs: spec §Lessons; FR-R03G1904-012. — Verified 2026-12-26: research, plan, data-model, quickstart and contract scene.md reconciled with the installed code and records (drafted read-only, every placeholder filled by the lead from the logs); '14 pieces' corrected to 15 in the frozen list, T-009's text, the contract, the plan and the probe's comment (:56, :58), then host-scene-r4 exit 0 'Test run with 34 tests in 3 suites passed after 95.415' and pin-set-r3 exit 0; contract §6 changed to the installed changedParts rule; amendments R1-R7 recorded; docs exit 0
- [X] T-R03G1904-040 (lead) Run `/speckit-converge` and `/speckit-implement`, each through its skill, until converge
  appends nothing; every appended task is ticked only on an exit-0 run of the checks it names; any converge or implement
  edit to `PT/SceneTests/` is followed by the next free `host-scene-rN` and `pin-set-rN` (a pin is never re-pinned to
  pass); an edit to a scene source by the next free `build-scene-rN`, `host-scene-rN`, `no-glyph-copy-pt-rN` and
  `documented-decls-rN`; an edit to `PT/Experience*/` by the next free `build-experience-rN`, `sim-27-rN` and
  `sim-26-rN`; an edit to `VCS/` or `VCT/` by the next free `host-shared-rN`, `cv-unchanged-rN`, `po-unchanged-rN`,
  `api-rN` and `reference-1-rN` / `reference-2-rN`. Expected: a final converge run that appends no task (its date in
  this file). Check: the checks the appended tasks name. Refs: spec §Exit gates; CLAUDE.md rule 14. — Verified 2026-12-26: /speckit-converge round 1 appended Phase 11 T-042 (T-002's tick), /speckit-implement ticked T-042 and T-002 on reproduced evidence (e677894de), /speckit-converge round 2 appended nothing (final converge 2026-12-26); no source or test edit in the loop, so no rerun was due
- [X] T-R03G1904-041 (lead) The close: T-037 is ticked; the last `pin-set` or `pin-set-rN`, run after the last
  scene-test edit, passed (no "RECORD" pin); before `catalog`, after the last edit: `pt-core-unchanged-r2` (row 3's
  argv, planned rerun) proves the rule kernel untouched at the end (base rule re-read); `catalog` last (after any
  `planning_index.py build`); `seal --gate R03-G19-04` and `record --gate R03-G19-04 --result pass`; the README row then
  says "R03-G19-04 pass" with the date and totals, staged as a blob as in T-034; push after `prepush_scan.py` passes.
  Expected: exit 0 each; an empty stat. Check: `--name pt-core-unchanged-r2 --timeout 540 -- git diff --exit-code
  --stat 234d47211 -- Packages/ExperiencesRound03/PendulumTimeglass/Core
  Packages/ExperiencesRound03/PendulumTimeglass/CoreTests`; `--name catalog --timeout 540 -- python3
  scripts/build_catalog.py --check`. Refs: spec §Exit gates; plan rows 3, 42; CLAUDE.md rules 11, 14, 16. — Verified 2026-12-26: pt-core-unchanged-r2, catalog exit=0 (catalog last); 59 passing, 0 failed attempts; record R03-G19-04 pass; README row "R03-G19-04 pass (2026-12-26)" staged as a blob; no physical destination in the gate's argvs; the last pin ran after the last test edit.

## Run-check map (plan §Run-checks → task)

| Row | Name | Task | Row | Name | Task |
|---|---|---|---|---|---|
| 1 | `baseline` | T-001 | 24 | `build-experience` | T-029 |
| 2 | `documented-decls-before` | T-001 | 25 | `sim-27` | T-029 |
| 3 | `pt-core-unchanged` | T-001 | 26 | `sim-26` | T-029 |
| 4 | `host-shared` | T-005 | 27 | `stills-27` | T-029 |
| 5 | `documented-api` | T-005 | 28 | `stills-26` | T-029 |
| 6 | `api` | T-007 | 29 | `stills-compare` | T-030 |
| 7 | `type-check-scan-vc` | T-005 | 30 | `documented-decls` | T-032 |
| 8 | `cv-unchanged` | T-006 | 31 | `type-check-scan` | T-032 |
| 9 | `cv-pins` | T-006 | 32 | `compile-time` | T-033 |
| 10 | `po-unchanged` | T-006 | 33 | `reference-1` | T-035 |
| 11 | `po-pins` | T-006 | 34 | `reference-2` | T-035 |
| 12 | `documented-decls-cv` | T-006 | 35 | `docs` | T-034 |
| 13 | `documented-decls-po` | T-006 | 36 | `script-tests-a` | T-036 |
| 14 | `host-visualcore-scenes` | T-007 | 37 | `script-tests-b` | T-036 |
| 15 | `probe` | T-009 | 38 | `script-tests-c` | T-036 |
| 16 | `build-scene` | T-022 | 39 | `ci-read` | T-037 |
| 17 | `host-scene` | T-023 | 40 | `pt-in-group-c` | T-031 |
| 18 | `host-scene-a2` | T-023 | 41 | `manifest-none-<slug>` (9) | T-031 |
| 19 | `host-scene-r2` | T-023 | 42 | `catalog` | T-041 |
| 20 | `pin-set` | T-023 | 43 | `ci-mirror-e` (fallback) | T-026 |
| 21 | `probe-r2` | T-024 | 44 | `ci-mirror-c-r2` (fallback) | T-026 |
| 22 | `no-glyph-copy-pt` | T-024 | 45 | `manifest-<slug>` (conditional) | T-031 |
| 23 | `ci-mirror-c` | T-026 | — | `host-scene-r3`, `pin-set-r2`; `pt-core-unchanged-r2` (planned reruns) | T-024; T-041 |

Tasks without a run-check of their own: T-002, T-003, T-004, T-008, T-010 … T-021, T-025, T-027, T-028, T-038 (each
names the check of the task that proves it).

## Traceability

| Requirement | Tasks |
|---|---|
| FR-R03G1904-001 (pure compiler, snapshot) | T-010 … T-012, T-017, T-018 |
| FR-R03G1904-002 (fixed layout, bed holds the extent) | T-011, T-012 |
| FR-R03G1904-003 (ground, frame, marks, window) | T-011, T-012 |
| FR-R03G1904-004 (dials) | T-011, T-012 |
| FR-R03G1904-005 (echoes, held slot (t − 1) mod L) | T-011, T-012 |
| FR-R03G1904-006 (pendulum: shadow, rod, bob, tag) | T-011, T-012 |
| FR-R03G1904-007 (cursor, verdict from `physicalJudge`, records) | T-010 … T-012 |
| FR-R03G1904-008 (tier budgets, step-down) | T-009, T-013, T-014 |
| FR-R03G1904-009 (closed parts, formula counts) | T-015, T-016 |
| FR-R03G1904-010 (cache, toggle rebuilds ≤ 3 parts, probe fields) | T-008, T-009, T-011, T-017, T-018, T-024 |
| FR-R03G1904-011 (digest, replay, truth untouched, GPU ownership, stills reference) | T-017, T-018, T-023, T-027 … T-030 |
| FR-R03G1904-012 (refusals in order, nothing built first, the A5 population, reasons that cannot fire) | T-012, T-017, T-020 |
| SC-R03G1904-001 (800 + 1,548 scenes, model counts) | T-011, T-023 |
| SC-R03G1904-002 (budgets, strictly decreasing rows) | T-013, T-023 |
| SC-R03G1904-003 (closed parts) | T-015, T-023 |
| SC-R03G1904-004 (records equal the run) | T-011, T-023 |
| SC-R03G1904-005 (5 digests on 3 platforms, 29-schedule replay, 366 steps, 1,795 keys) | T-011, T-017, T-023, T-024, T-029 |
| SC-R03G1904-006 (stills) | T-027, T-029, T-030 |
| SC-R03G1904-007 (≥ 5 refusals, play fingerprint, counterexamples) | T-011, T-017 |
| SC-R03G1904-008 (compile time, CI group, simulators) | T-026, T-029, T-033, T-037 |
| Lift and adopters (research D0; clarification 6; spec A2) | T-003 … T-007, T-011 (`glyphShapeMatchesHueGlyph`), T-024 (`no-glyph-copy-pt`), T-035 |
| CI group c, fallback e (clarify Q9; research D9) | T-026, T-031, T-037 |
| Memory (spec §Memory; research D12) | T-013, T-019 |
| Not touched, no manifest (plan §Structure Decision) | T-001 (`pt-core-unchanged`), T-031, T-041 (`pt-core-unchanged-r2`) |
| Shared helpers, no private copy (constitution II; CLAUDE.md rule 13; spec §Rejection as a duplicate) | T-004, T-012, T-021, T-022, T-024 |

## Dependencies

- T-001 → T-002 → agents A, B, C, D and E1 start together (they draft against the contract and the frozen list).
- R03-G18-04's scene commit (`8fdb4372d`, landed) and its `ci-mirror-c` record (its T-028; with its fallback mirrors
  if they ran), and any later install of R03-G18-04 committed → T-005: the install window needs a package tree without
  another gate's uncommitted file and no other gate's mirror running (§Install windows; checklist F2; analyze A2).
  R03-G18-04's next install (experience or forwarding) then waits for T-007's commit. R03-G20-03's lift and this lift
  install one after the other, the second after the first's commit.
- T-003, T-004 → T-005 (lift install window) → T-006 (adopters) → T-007 (lift commit) → T-009 (the probe's badges are
  `glyphShape`) and T-022 (the scene's glyphs are `glyphShape`).
- R03-G18-04's `ci-mirror-c` record → T-005 → T-009 (mirror isolation in both directions; analyze A2).
- T-008 → T-009 (probe installed and run; rows confirmed; no commit) and T-010 … T-020 → T-021 (F) → T-022 → T-023 →
  T-024 (agent E after T-023) → T-025 (scene commit) → T-026 (mirror, then the push; the CI move, if any, its own
  commit).
- B's tasks (T-010, T-012, T-014, T-016, T-018) share two files and are written in one pass; C's (T-011, T-013, T-015,
  T-017) share one file likewise.
- T-025 → T-029 (the experience needs the scene target and the pinned digests) → T-030.
- Polish (T-031 … T-037) after T-030; T-035 and T-036 each alone; T-037 runs while other work continues and is ticked
  before T-041.
- T-038 → T-039 → T-040 → T-041.

## Parallel execution

- Agents A, B, C, D and E1 draft at the same time (disjoint files): A the lift and its tests; B builds against A's
  signature from the frozen list; C and D against B's contract lines; E1 against the shared builders and the lifted
  `glyphShape` only; F compares drafts before T-022 and T-029; E drafts the phase-2 probe after T-023.
- Example launch after T-002 (one message, five agents): A → `MeshOutline+HueGlyph.swift`,
  `MeshOutlineGlyphShapeTests.swift`; B → the two `PT/Scene/` files; C → `PendulumTimeglassSceneTests.swift`; D → the
  drawing and the still tests; E1 → the phase-1 probe. Each writes only its scratchpad copies.
- The lead installs the lift (T-005 … T-007) while B, C and D draft, and runs the probe (T-009) before their install.
- `sim-27` and `sim-26` run as a parallel pair unless T-029's sequential rule applies; every `swift test` of
  `Packages/ExperiencesRound03` runs alone (`cv-unchanged`, `po-unchanged`, `probe`, `host-scene*` one at a time); the
  mirrors, the reference chunks and the script tests run alone.

## Implementation strategy

The MVP is the lift plus US1 + US2 + US3 (a valid, bounded scene for every schedule and tick). US4 pins determinism;
US5 proves the picture through the GL path. The lift is committed first and alone (API baseline with the source), and
its two adopters are proven unchanged in the same window.

## Facts checked at tasks time (2026-12-26, HEAD `d402044fc`)

- `git log -1 --format=%h 234d47211..HEAD` prints nothing for the paths of `baseline`, for
  `CV/SceneTests/ColorVaultsSceneTests.swift` and for `PO/`; the newest commit touching `PO/` is `53453a4c5`
  (R03-G17-04 experience), older than `234d47211`. `PendulumTimeglass/` holds `Core/` and `CoreTests/` only;
  `docs/apps/pendulum-timeglass/` does not exist.
- The working tree holds R03-G18-04's uncommitted `Package.swift` hunks (its scene product and targets; 1,342 lines
  against 1,326 committed), `WavefrontWeaver/Scene/`, `WavefrontWeaver/SceneTests/`, `README.md` and its tasks.md;
  R03-G18-04 has records up to `build-scene` and none for `ci-mirror-c`. Hence the lift waits (§Install windows).
- Ledger: R03-G16-05, R03-G17-04, R03-G18-04, R03-G19-04, R03-G20-03, R03-G23-02, R03-G24-02 and R03-G25-02 are
  `pending`; R03-G19-04 holds one record, `docs-checklist`.
- `docs/api/visualcore-public-api.txt` has 6,520 lines (6,519 declarations plus its header); `glowBand` `:3797`,
  `gridPoint` `:3798`, `hueGlyph` `:3800`.
- `VCS/MeshOutline+HueGlyph.swift` has 34 lines: doc `:12` … `:21`, `hueGlyph` `:22` … `:33` (polar calls `:25`, `:27`,
  `:29`, `:31`); `VCT/` holds `MeshOutlineHueGlyphTests.swift` and `LatticeLayoutTests.swift`, no glyph-shape test.
- `hueGlyph(` callers outside VisualCore: `CV/Scene/ColorVaultsSceneCompiler.swift:340`,
  `PO/Scene/PhotonOrchardSceneCompiler.swift:468`, `PO/SceneTests/PhotonOrchardSceneTests.swift:916`, `:1596`. Pins:
  `ColorVaultsSceneTests.swift:202` … `:206` (`cv-001` … `cv-081`), `PhotonOrchardSceneTests.swift:243` … `:247`.
- `.github/workflows/ci.yml`: round-three group c entry `:315`, filter `:316` (nine games, `WavefrontWeaver` and
  `PendulumTimeglass` included, as T-026's argv); group d `:327` / `:328` (five games ending `ColorVaults`); no group e.
  Records: `R03-G23-02.ci-mirror-c` 350.2 s, `R03-G16-05.ci-mirror-d` 442.8 s.
- `Package.swift` at HEAD (1,326 lines): `PendulumTimeglassCore` product `:87` … `:88`, its target and test target
  `:169` … `:179`; Photon Orchard's scene and experience products `:83`, `:84`, targets `:203` … `:229`.
- `Packages/VisualCore/README.md`: `hueGlyph` paragraph `:831` … `:833`, `LatticeLayout` sentence `:834` … `:836`.
  README R03-G19 row `:130` (R03-G18 row `:129`).
- `PT/CoreTests/PendulumTimeglassLevelTests.swift:33`, `:34`, `:36`, `:39`, `:41` hold the fingerprints of
  `r03-g19-fx-small`, `-cx-swap`, `-cx-after`, `-locked`, `-wide`; `PendulumTimeglassTestFixtures.swift`: `enum
  TimeglassFixtures` `:37`, `Level(` at `:58`, `:70`, `:87`, `:112`, `:128`, `fxSolution` `:64`.
- Core: `PendulumTimeglassCurriculum.load()` `:678`; `PendulumTimeglassLevel.fingerprint` `:287`; `TimeglassTick`
  Run.swift `:51`; `readout` `:137`, `judge` `:153`, `physicalJudge` `:162`, `applied` `:185`, `readoutHash` `:268`;
  `PendulumTimeglassPuzzle.isBoard` `:67`; `PendulumTimeglassPlay` `:110`, `init(level:)` `:169`, `fingerprint` `:188`.
  `HueStep` and `HueGlyph` live in VisualCoreMath (HueRing.swift `:68`, `:12`). `BatchPlanner.swift:118` … `:121` hold
  the `.temporalPuzzles` rows. `PhotonOrchardGeometryDrawing.swift` has 196 lines; `PhotonOrchardStillTests.swift`
  reads `VC_WRITE_STILLS` (`:96`). `CurriculumText.joined` at `CurriculumText.swift:60` (VisualCoreSimulation).
- `docs/apps/` holds nine package manifests; `git grep -l -e PendulumTimeglass -e VisualCoreScenes -e MeshOutline`
  over them prints nothing (exit 1). `scripts/compare_stills.py` takes `--dir` (folders `ios27`, `ios26`; checks
  `SHA256SUMS`).
- `derive.py` rerun from the repository root prints "derived digest
  f1a6d69dc09f40483b13dc2a38685db659b9ad7e6079ae2dba7d8588adc81af3", 342 phase-2 lines by kind as contract §5, the still
  scenes 9 / 1,892 / 9 / 2 … 18 / 5,165 / 38 / 9, the replay subset 25 + 4 = 29 and 813,161 row-3 vertices.

## Analyze amendments (2026-12-26)

Made by `/speckit-analyze` (findings in the analyze report; the finding id follows each amendment); no box was ticked.
The eight open points of the tasks draft (O1 … O8) are settled here. Facts re-read at HEAD `69be9f771` (after the
tasks commit R03-G18-04 landed its scene commit `8fdb4372d` and its group c mirror `704808bfa`): `git status --short
-- Packages/VisualCore Packages/VisualCoreRendering Packages/ExperiencesRound03` prints nothing; R03-G18-04 holds
records up to `host-scene-r3`, `pin-set-r2`, `probe-r2`, `no-layout-copy-ww` and `ci-mirror-c` (374.9 s, exit 0,
Wavefront Weaver stays in group c); R03-G19-04 holds
`docs-checklist` and `docs-tasks`; `Package.swift` 1,343 lines (`PendulumTimeglassCore` product `:89` … `:90`,
targets `:171` … `:181`, Photon Orchard's scene, experience and test entries `:218` … `:245`); the API baseline 6,520
lines, "public declarations: 6519" (`glowBand` `:3797`, `gridPoint` `:3798`, `hueGlyph` `:3800`); `ci.yml` group c
`:315` / `:316`, group d `:327` / `:328`, no group e; README R03-G19 row `:130`; every Core member and fixture line of
the frozen list as written; `HueStep(wrapping: 3 k).glyph.shape` is k for k 0 … 3 (HueRing.swift:123); logs:
`R03-G18-04.host-scene` "30 tests in 2 suites", `host-scene-r2` "31 tests in 3 suites", `host-scene-r3` "32 tests in 3
suites", `host-visualcore-scenes` "831 tests in 82 suites"; `R03-G17-04.sim-27` "31 tests in 3 suites" and "3 tests
in 1 suite", `probe-r2` "2 tests in 1 suite"; `git grep --no-index -L` exits 0 only when it lists the file (git 2.54).

- A1 (H1, O5; probe ownership and the step walk): the 1,795-key witness cache walk runs once per process inside
  `promisedProbeLines` (one `TimeglassSceneCache` per level, in parallel per level), and the 366-step walk once inside
  the new `stepRows: [TimeglassStepRow]` (contract §6), read by `oneToggleChangesOnlyItsPendulum` and by the `steps`
  line, so the 732 step compiles run once; `probeCacheAndSteps` prints those lines from the statics and times a serial,
  single compile of the 466 witness settings at tier 3 for `PROBE replay-all-ms` (estimated 8 … 15 s). The draft's
  header said the cache and step run "lives in `probeCacheAndSteps`", contract §6 said the probe "runs the cache", while
  T-017 and T-024 read one static. Header §Test time, §Ownership, frozen list, T-001, T-011, T-024; contract §5, §6;
  plan §Host SwiftPM commands; research D7, D14.
- A2 (H2, O7; install order): the lift (T-005) waits for `R03-G18-04.ci-mirror-c` (and its fallback mirrors if they
  ran), not only for its scene commit: that mirror runs on R03-G18-04's committed tree and compiles `VisualCoreScenes`,
  which the uncommitted lift would contaminate, and the lift window forbids it anyway. At analyze the record exists
  (374.9 s, `704808bfa`), so the order is met. T-009 then follows it through T-007. R03-G18-04's later installs wait for
  T-007's commit; R03-G20-03's lift (VisualCoreMath, +2) and this lift install one after the other, the second
  re-reading the API count. §Install windows, T-005, §Dependencies; plan §Order of work 1; quickstart §0.
- A3 (M3, O1; shared joiner): integer lists in the records (ground, marks, window, echo positions) are joined by
  `CurriculumText.joined` (VisualCoreSimulation, CurriculumText.swift:60), as R03-G18-04 analyze A15 did;
  `TimeglassSceneText` keeps `flags(_:)` only; `PendulumTimeglassScene` gains the VisualCoreSimulation product. The
  public count is unchanged (internal helper). Frozen list, T-022; contract §3; data-model; plan §Package dependency
  graph; research D0.
- A4 (M1, O3; refusal count): eight cases (tier −1 and 4, tick −1 and 17, "slots", "slot 0" not ascending, "slot 1"
  naming no pendulum, "locked 1"), each named with its level and schedule; a refused snapshot on a fresh cache leaves
  `levelBuilds` and `partBuilds` 0 (FR-012's "nothing is built before the checks"). Research D5 and checklist CHK057
  said seven. T-017; research D5; checklist CHK057.
- A5 (M2, O4; refusal population): `refusals` also compares `boardReason` with `isBoard` over 3,428 schedules (per
  curriculum start and slot s: slot s replaced by each ascending subset of 0 ..< n, by `[n]` and by `[0, 0]`; plus
  each start with one slot more and one fewer): 1,354 boards, 2,074 refused ("slots" 200, "slot <s>" 694, "locked
  <k>" 1,180), counted at analyze from the stored curriculum by `refusal_population.py` (copied to
  `.autonomy/private/lead-scripts/g1904/`, rerun at T-002). No compile, so no time cost. T-002, T-017; research D5.
- A6 (M5; simulator sources in the window): the install-window status check also names `Packages/VisualCoreRendering`,
  which `sim-27`, `sim-26`, `stills-27` and `stills-26` compile for iOS. §Install windows, T-005; plan §Order of work
  1; quickstart §0.
- A7 (M4, O2; CI move commit): the `ci.yml` move is its own commit after the scene commit (the scene commit exists
  before `ci-mirror-c` runs on it), as §Commits and T-026 say and R03-G18-04 analyze A18 decided; research D9 said "in
  the scene commit" and quickstart §3 named no commit. Research D9; quickstart §3.
- A8 (V1, O6; derived counts): confirmed from the logs of the same shapes: `host-shared` 10 tests in 2 suites,
  `host-visualcore-scenes` 836 in 83, `probe` 1 in 1, `host-scene` 32 in 2, `host-scene-r2` 33 in 3, `pin-set` 1 in
  1, `probe-r2` 2 in 1, `host-scene-r3` 34 in 3, `sim-27` / `sim-26` 34 in 3 and 3 in 1, `api` 6,520,
  `documented-decls` 281; plan §Host SwiftPM commands now states them. The logged count is still the one cited.
- A9 (M6; mirror rerun name): a `ci-mirror-c` rerun after a failure that is not the move is `ci-mirror-c-a2` …, so
  `ci-mirror-c-r2` stays the fallback's planned run on the committed move (plan row 44). §Evidence; plan §Run-checks.
- A10 (L2, L3; line refs): T-001, T-009, T-022 and T-029 cite `Package.swift` lines at `8fdb4372d` (+2 for Pendulum
  Timeglass's entries, +16 for Photon Orchard's after R03-G18-04's scene entries); §Install windows cites
  `8fdb4372d`; §Evidence names both R03-G19-04 records. §Facts stays as read at tasks time.
- A11 (L7; a new tick): `cacheEqualsCompileAndCountsPartBuilds` walks ticks 0 … H of each still target through one
  cache and checks that `partBuilds` grows only by the (pendulum, position) pairs not seen before (counted from the
  readout in the test), so FR-010's "a new tick only the pendulum parts whose position changed" has a test. T-017.
- A12 (L5; shader scope): §Not touched states no GLSL, shader source or look (R03-G19-05's; checklist F8); the
  `git show --stat` review of T-031 covers it.
- A13 (L1; four glyphs): `glyphShapeMatchesHueGlyph` compares `glyphShape(k, r)` with `hueGlyph(HueStep(wrapping:
  3 k).glyph, …)` for k 0 … 3 (four pendulums; shape 3 is reachable at step 9), not 0 … 2. T-011.
- A14 (L4, L8, L9; wording): T-007 places the baseline line between `glowBand` (`:3797`) and `gridPoint`, new
  `:3798`; research D6 gives the largest part as vertices / triangles (4,477 / 7,260 at rows 0 and 1, 2,904 / 1,452 at
  rows 2 and 3); contract §5's `cache_keys total` row reads "its witness settings (466 in all)".
- A15 (V2, O8; adopters in the lift window): kept as planned: `cv-unchanged` and `po-unchanged` (about 95 s and 60 s)
  run inside the lift window before T-007's commit, so the lift commit carries the adopters' proof (lesson "every
  adopter of a changed shared function proven"); running them after the commit would not shorten the window, since
  their evidence needs the same clean tree.
- A16 (L10; mirror estimate): R03-G18-04's group c mirror with Wavefront Weaver's scene suites took 374.9 s (+24.7 s
  over `R03-G23-02.ci-mirror-c`'s 350.2 s), below research D9's 470 … 520 s for both games; T-026 and research D9
  now estimate 400 … 460 s with Pendulum Timeglass's suites added. The rule (432 s warning, 459 s move) is unchanged
  and the move is decided by the measurement.

## Reconcile amendments (2026-12-26)

Made at T-039 by the lead (agent F's comparisons ended at T-029) against the installed code (lift `64756e575`, scene
`6b0fd7885`, CI move `1c6db33e2`, experience `d1af1c0ca`) and the run-check records; no box is ticked by
this section.

- R1 (piece count; agent F, T-021): the probe's `PROBE piece` line has 15 pieces (bed, box, free-bob, capsule,
  shadow, synced-ring, contact-frame, dial-3, dial-8, echo-sphere, echo-box, glyph-0 … glyph-3: 7 + 2 + 2 + 4), as
  research D2 lists and `pieceMeshes(row:)` builds (its doc says 15). "14 pieces" is corrected in the frozen list
  (§Frozen name list), T-009's text (wording only; its tick stands), contract §3, plan §Summary and the probe's doc
  comment (PendulumTimeglassSceneProbeTests.swift:56, :58), after which `host-scene-r4` and `pin-set-r3` run.
- R2 (`TimeglassStepRow.changed`; agent F, T-021): the installed `changedParts` names a part present in only one of
  the two scenes or whose mesh or records differ; contract §6 and data-model now say so (the frozen text said "whose
  mesh differs") and add the `failure` field. With this rule the step line prints the model's counts (366 / 366 /
  343 / 159, other 0). The code is kept.
- R3 (CI group; T-026): the mirror rule fired: `ci-mirror-c` 465.4 s > 459 s; Pendulum Timeglass is in group e
  (`1c6db33e2`); `ci-mirror-e` 143.3 s, `ci-mirror-c-r2` 331.6 s. Research D9, plan §Summary, §Decisions and rows
  23, 40, 43 and 44 (row 44's argv written out as run) and quickstart §3 say so; `pt-in-group-c` (T-031) is not run
  and its tick names the reviewed `ci.yml` diff.
- R4 (pins; T-023): research D11 holds the five pinned digests in full; they equal the scratch cross-check values,
  and every host run and both mirrors printed them.
- R5 (measurements): research §Measurements at implement, plan §Technical Context and §Host SwiftPM commands, and
  quickstart §Measured values hold the elapsed times of the records and the shared walks' times. The plan's walk
  estimates held only in `probe-r2`; in the full runs the walks took about 3 … 11 times their upper estimates and the
  tests that read them report 33 … 99 s (waits on the shared statics, recorded as §Test time asks; no test shortened,
  nothing asserted on time). Research D14: `PROBE replay-all-ms 7152.9`.
- R6 (installed facts): contract §1 (the lift file 52 lines, `glyphShape` :40, baseline line :3798), §3 (the cache's
  further internal members), §4 (the drawing 206 lines over `PartMeshDrawing<TimeglassPartKey>`, `gpuParts`
  computed), §5 (the probe output as printed), §6 (the test-side helper types); data-model the same; plan the
  `Package.swift` lines and the commits as executed.
- R7 (figures recorded at reconcile): `sim-27` 147.8 s and `sim-26` 134.4 s (34 in 3 and 3 in 1 each, digests
  equal to the host), `stills-27`, `stills-26` and `stills-compare` exit 0 (worst 0/255), `documented-decls` 281 / 0,
  `type-check-scan` clean, `compile-time` pt-093 8.246 ms; research, plan and quickstart hold them; `ci-read` is
  recorded at T-037.

## Phase 11: Convergence

- [X] T-R03G1904-042 (lead) Tick T-002 on its reproduced evidence: rerun from the repository root `run_all.py`
  (sha256 `a99cf75d…`), `derive.py` ("derived digest f1a6d69d…") and `refusal_population.py` ("population 3428
  accepted 1354 refused 2074 … mismatch 0"), cite its four checks (`host-shared`, `probe`, `build-scene`,
  `build-experience`, exit 0) and tick T-002 per T-R03G1904-002 (partial). — Verified 2026-12-26: the three reruns reproduce (a99cf75d…, f1a6d69d…, 3428/1354/2074 mismatch 0) and the four checks are exit 0; T-002 ticked
