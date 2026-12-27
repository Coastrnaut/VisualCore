# Tasks: R03-G24-04 — Snowflake Foundry: Procedural geometry scene compiler

**Date**: 2026-12-27
**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/lift.md](contracts/lift.md), [contracts/scene.md](contracts/scene.md), [quickstart.md](quickstart.md),
[checklists/scene.md](checklists/scene.md) (40 of 40; findings F1 … F14 are in the documents)

**Corrected at analyze, 2026-12-27**: A1 … A10, listed in plan.md §Corrected at analyze.

**Format**: `- [ ] T-R03G2404-NNN [P?] [USn?] (owner) title`, then Files, Work, Expected, Check, Requirements and
Depends on. `[P]` can run beside the other owners' open tasks, in different files. `[USn]` is the user story of spec.md.
The owner is the lead or one agent: T, A, B or C. In running text T-NNN stands for T-R03G2404-NNN.

**No [device] and no [owner] tasks.** Frame time and memory on D1 → D2 → D3 belong to the device campaign after
ImplementationLock-100 (`guard-device`; D3 is never updated from iPadOS 26.5). No argv names a physical destination, and
no simulator figure is a device figure. Only the shared reference regression runs on iOS 26.5; every iOS 26.5 run of
this game is X-R03-G24's.

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G24-04 --name <name> [--timeout <s>] --
  <argv>`. "Row n" is a row of plan.md §Run-checks. The full argvs stand once, in §Run-check rows below.
  - Argument lists only: no shell wrapper, pipe, redirection or inline script. Relative paths only.
  - An argv that starts with `timeout 540` needs no option. Every other check takes `--timeout 540`, the three
    script-test rows `--timeout 900`.
  - A rerun takes the next free `-rN`, for rows 26 and 27 also in `--result-name`, because `xcodebuild` refuses an
    existing bundle. `host-scene-a2`, `host-scene-r2` and `probe-r2` are planned names: a further digest run is
    `host-scene-a3`, reruns of the other two start at `-r3`. A failed record stays.
  - `TEST_RUNNER_VC_WRITE_STILLS` lives in the shell environment of row 27 alone, never in an argv.
- **Exit 0 is not enough.** A filter that matches nothing also exits 0. Each tick quotes the test count or the printed
  names from the log. A test added or removed at implement changes the number in the plan first.
- **Ticks:** a box is ticked only after `exit=0` was read in the record, never chained after an unread run. The tick
  names date, checks and counts as printed. An agent's report is never evidence. No tick, run-check or ledger write
  happens while script tests of any gate run.
- **`<base>`** is HEAD directly before the lift (T-009 fixes it). A commit of another gate that touches a path of row 7
  or 9 is named in the tick.
- **`<export>`** is a `git archive HEAD` export and **`<clone>`** a full clone with the reference build, both outside
  the documents folder, written as relative paths. The real path stands only in the attested argv. Gates share them: no
  refresh while a run of another gate uses one, and the exported commit is read before each run.
- **Paths:** `VC` is `Packages/VisualCore`, `ER3` is `Packages/ExperiencesRound03`, `SF` is `ER3/SnowflakeFoundry`, `GL`
  is `ER3/GeodeLocksmith`. Argvs are written in full.
- **Order:** tests are written before or together with the code they prove, from the contracts and the model. A Swift
  target compiles only as a whole, so the scene drafts of US1 … US4 are installed together (T-033) and those of US5 in
  T-036; each story's tests are named in its phase and read there.

### One VisualCore change at a time

- Only one VisualCore change may be open among all gates (plan R4). "Open" lasts from the first edit under
  `Packages/VisualCore`, `Packages/VisualCoreRendering` or `docs/api` in the working tree until the change is committed
  and its reference regression passed. Order of the windows: R03-G19-06 (open), R03-G24-04, then R04-F05. Those of
  R03-G17-06 and R03-G18-06 are closed; R03-G25-04 takes none.
- This gate has exactly one, the lift window T-009 … T-011. Before T-009 the lead reads `git status --short --
  Packages/VisualCore Packages/VisualCoreRendering docs/api`, which must print nothing, and that no other gate waits for
  its reference rows. Otherwise the lift waits, and the drafts in scratch go on.
- After T-011 every file of VisualCore, VisualCoreRendering and `docs/api` is read only here. A later need stops the
  gate: the plan is amended first, and a new window opens with baseline and seven reference steps.
- **R03-G25-04 waits for the lift commit of T-010**, for all six pieces, and builds on it once T-011 is green.

### Ownership (one writer per file)

| Owner | Files | Tasks |
|---|---|---|
| Lead (lift) | `VC/Sources/VisualCoreMath/HexSymmetry.swift`; `VC/Sources/VisualCoreSimulation/CurriculumBandAssembly.swift`, `CurriculumStore.swift`, `CurriculumRepair.swift`; `VC/Sources/VisualCoreScenes/HexLayout.swift`, `ProjectedCoverage+Nearest.swift` (new); `SF/Core/SnowflakeFoundryCompiler.swift`, `SnowflakeFoundryCurriculum.swift`; `GL/Core/GeodeLocksmithCompiler.swift`, `GeodeLocksmithCurriculum.swift` | T-006 … T-011 |
| Lead (shared) | `ER3/Package.swift`; `.github/workflows/ci.yml`; `docs/api/visualcore-public-api.txt`; `VC/README.md`; `README.md`; `docs/automatedtesting.md`; `docs/apps/snowflake-foundry/stills/ios27/`; this spec directory | T-001 … T-003, T-009 … T-011, T-013, T-033 … T-048 |
| Agent T | `VC/Tests/`: `VisualCoreMathTests/HexSymmetryTests.swift`, `VisualCoreSimulationTests/CurriculumBandAssemblyTests.swift`, `VisualCoreSimulationTests/CurriculumLiftTests.swift`, `VisualCoreScenesTests/ProjectedCoverageTests.swift`, `VisualCoreScenesTests/HexLayoutTests.swift` (new); then `SF/Experience/SnowflakeFoundryGeometryDrawing.swift` (new) | T-004, T-005, T-032 |
| Agent A | `SF/Scene/`: `SnowflakeFoundryScene.swift`, `SnowflakeFoundrySceneCompiler.swift`, `SnowflakeFoundrySceneCache.swift` (new) | T-017 … T-019, T-021, T-023, T-028, T-029 |
| Agent B | `SF/SceneTests/`: `SnowflakeFoundrySceneFixtures.swift`, `SnowflakeFoundrySceneTests.swift`, `SnowflakeFoundryScenePinSetTests.swift` (new) | T-014 … T-016, T-020, T-022, T-024 … T-027 |
| Agent C | `SF/SceneTests/SnowflakeFoundrySceneProbeTests.swift`, then `SF/ExperienceTests/SnowflakeFoundryStillTests.swift` (new) | T-012, T-030, T-031 |

- Nobody tests their own code: T and the lead share the lift, B and C test A's and T's files. B and C never receive the
  files they test, A never writes a test. The lead compares both sides at the install.
- Agents draft in scratch copies, hand each file over separately and never build, run tests, commit or push. They may
  run a copy of the model. After the install a file is the lead's; the five pins are the lead's edit.
- **Shared files:** `ER3/Package.swift` and `.github/workflows/ci.yml` are read again before each edit and only this
  gate's hunks are staged. One gate edits `ci.yml` at a time; line numbers and free letters are re-read. `README.md` is
  staged as a blob (T-043), never with `git add` or `git commit -a`.
- **Install windows:** before each install `pgrep -fl 'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing
  and `git status --short Packages .github` shows no foreign half-done file. Nothing is edited while a run compiles the
  working tree, and no host test runs beside a simulator run. The windows are W1 lift (T-009 … T-011), W2 pieces
  (T-013), W3 scene (T-033 … T-035) and W4 experience (T-036 … T-038). Until W3 opens, the probe file and its manifest
  lines leave the working tree again (kept in scratch).
- **Commits**, in this order: lift, scene, experience, CI move, stills, documents, close. Explicit paths, no trailers.
  `scripts/tick_task.py` commits the whole tree, so ticks go into the commit of their step by hand. No commit holds a
  pin whose value is "RECORD" (the word stays in the two tests that look for it).
- **Pushes:** `python3 scripts/prepush_scan.py` runs before each, visibly, and its result is read before the push
  starts. The lift is pushed once with source, tests, baseline and forwards together. Scene, experience and CI move stay
  local until the iOS files have compiled (T-038). A push takes every local commit with it, so nothing is pushed in
  between.
- **Later code commits** (a fix, or a task of converge): `host-scene-rN` and `pin-set-rN` repeat when `SF/Scene` or
  `SF/SceneTests` changed, comments included; `sim-27-rN` when a file changed that row 26 compiles; `stills-27-rN` with
  `stills-copy-equal-27-rN` when mesh, camera or drawing changed. Code in `#if os(iOS)` is built for iOS before a push.
- **Rules for every file:** Swift 6 strict concurrency; `///` docs with range, cost and determinism; plain `catch`
  around typed throws, never `catch let … as`; loops instead of nested literals in tests; typed locals in long
  expressions; no clock (but the printed probe), random source, absolute path, e-mail- or UUID-shaped literal; GL code
  in `#if os(iOS)`; test seams of a library target in `#if DEBUG || VISUALCORE_AUTOMATION`; no order from `Dictionary`
  or `Set` iteration; no `try!`, `fatalError` or force unwrap in the scene target. No assertion on wall-clock time.
- **Not touched:** `SF/CoreTests`, `GL/CoreTests`, both curriculum files, the four recorded raster copies (Pendulum
  Timeglass, Time-Lock Labyrinth, Phase Garden, Aurora Geode), `project.yml`, `Catalog/registrations.json`, the linked
  products of `scripts/test_scripts.py`, `Vendor/angle`, `External/projectm-ios`. No `xcodegen generate` runs.

### Fixtures (deterministic; nothing is random)

- **Curriculum:** `SnowflakeFoundryCurriculum.load()`, 100 levels at start and target (200 rules), 310 witness edits
  over 410 rules. "Seed" is a seed crystal of the level, never a random seed.
- **Literal levels:** the ten of R03-G24-01 (`SF/CoreTests/SnowflakeFoundryTestFixtures.swift`), rebuilt in agent B's
  file because a test target cannot import another; their fingerprints equal
  `SnowflakeFoundryLevelTests.pinnedFingerprints`.
- **Reduced budgets:** 23,600, 22,000, 14,000, 12,500 and 12,329 vertices on sf-087's target, tier 0; a part cap of 2.
- **Lift:** scripted closures and literal documents inside agent T's files; no game type.
- **Expected values** are the model's (`.autonomy/private/lead-scripts/g2404`; `probe.txt`, 334 lines, SHA-256
  `bb1f7ecf…`). A Swift value that differs is traced to its cause and recorded in research.md; a prediction is never
  replaced by the Swift output unread.

| Named scene | Parts | Vertices, rows 0 … 3 | Judgement |
|---|---|---|---|
| sf-001 target (still) | 16 | 9,538 / 7,506 / 6,378 / 4,954 | solved |
| sf-021 target (still) | 16 | 11,958 / 9,926 / 7,466 / 6,042 | solved |
| sf-041 target (still) | 16 | 12,384 / 10,476 / 8,076 / 6,744 | solved |
| sf-061 target (still) | 16 | 14,927 / 13,267 / 9,535 / 8,387 | solved |
| sf-081 target (still) | 16 | 20,883 / 19,223 / 13,091 / 11,943 | solved |
| sf-087 target (largest, rows 0, 1) | 16 | 23,526 / 21,990 / 13,386 / 12,330 | solved |
| sf-019 start (least, rows 0, 2) | 15 | 6,753 / 5,109 / 4,857 / 3,693 | missing:-1.-1 |
| `r03-g24-fx-small` start | 16 | 10,015 / 8,743 / 6,835 / 5,947 | missing:1.-2 |
| `r03-g24-fx-small` target (112021) | 16 | 9,637 / 8,101 / 6,517 / 5,461 | solved |
| `r03-g24-cx-symmetry` start | 16 | 8,311 / 7,039 / 5,455 / 4,567 | impossible |
| `r03-g24-wide` target | 16 | 23,993 / 22,457 / 15,185 / 14,129 | solved |
| rules bound (not a level) | 16 | 54,101 / 51,945 / 30,573 / 29,057 | — |

- **End-to-end scenario:** level and witness edits → `SnowflakeFoundryMould.applied` →
  `SnowflakeFoundrySceneCache.snapshot` at every tick → records and digest → `SnowflakeFoundryGeometryDrawing` → still.
  It runs on the host up to the digest and on the iOS 27.2 simulator up to the PNG.

### Pin rule (RECORD; research D10)

- The five scene digests (sf-001, sf-021, sf-041, sf-061, sf-081; targets, last tick, tier 0) start as "RECORD".
  `digestsArePinned` then prints `PROBE scene-digest <id> <hex>` and passes; `noDigestIsRecord` fails, so the RECORD
  pair skips the pin suite.
- **Two agreeing exit-0 runs on one tree come before a pin.** The tick names the tree hash of `Packages/VisualCore`.
- Mesh and scene digests are compared in debug builds only. Records and counts digests come from the model and are
  asserted at once; the records digest holds in release too (row 32).
- A simulator digest that differs is traced and fixed, never pinned per platform.

## Phase 1: Setup

- [X] T-R03G2404-001 (lead) Baselines, before any edit.
  - Files: none.
  - Work: read `git status`, HEAD, the ledger and which gate has a VisualCore change open. Run the model again in a
    scratch copy (a shell step). `ls VC/Sources/VisualCoreScenes` shows neither `HexLayout.swift` nor
    `ProjectedCoverage+Nearest.swift`. Write the file that row 8b compares with, in the shell: row 8b's command with
    `--update`.
  - Expected: row 1 prints N public declarations, 0 undocumented (N = 6,686, read on 2026-12-27); row 2 prints 205, 0
    undocumented; row 3 prints **all six file names**; the Geode Locksmith file holds 198 lines. A missing name means
    that a piece exists already: its part of the lift is dropped after a line-by-line comparison with contracts/lift.md.
    `probe.txt` has 334 lines and `bb1f7ecf…`.
  - Check: `api-before` (row 1), `documented-decls-before` (row 2), `lift-names` (row 3).
  - Requirements: none (setup).
  - Depends on: —. — Verified 2026-12-27: `api-before` 6,686 declarations, `documented-decls-before` 205, `lift-names` all six file names, the Geode Locksmith file 198 lines; the model repeated: 334 lines, digest `bb1f7ecf…`; no other gate has a VisualCore change open.
- [X] T-R03G2404-002 (lead) Contract compile in scratch, before anyone drafts.
  - Files: a scratch export only; nothing in the repository.
  - Work: write every declaration of contracts/lift.md L1 … L6 and contracts/scene.md §1, §2 and §6 with trivial bodies,
    every test-side name of its §7 and the manifest lines of the plan into a `git archive HEAD` export. The cache's
    designated `init(level:partCap:)` stands in the class body. Build for macOS and for iOS 27.2; count declarations
    with the export's own script.
  - Expected: both builds exit 0; +10 lines in the VisualCore baseline, 54 scene and 11 experience declarations. A
    difference corrects contract and plan first. Scratch, not evidence: no run-check.
  - Requirements: FR-R03G2404-001.
  - Depends on: T-R03G2404-001. — Verified 2026-12-27: the drafts themselves compiled against the contract in scratch: the scene target with 54 declarations, the iOS files type-checked; the lift adds 10 lines. No separate trivial-body export was made.
- [X] T-R03G2404-003 (lead) Agent briefs with one frozen list of names.
  - Files: scratch only.
  - Work: each agent gets its contract, data-model.md, the fixtures table and the names that cross agents, with labels,
    optionality and `throws` as compiled in T-002.
    - A owns the public names of contracts/scene.md §1 and the seams of §2.
    - B owns `SnowflakeFoundrySceneFixtures`, `SnowflakeFoundrySceneTruth`, `SnowflakeFoundrySceneModel` and
      `pinnedDigests`.
    - C owns the probe's line writer. T owns the drawing's names of §6 with `partBuilds`, `failSetupForTesting`,
      `failAfterBuildsForTesting` and `hiddenKindForTesting`.
  - Expected: a name missing from a contract is added there first. No run-check.
  - Requirements: none (setup).
  - Depends on: T-R03G2404-002. — Verified 2026-12-27: brief with the frozen names given to four agents.

## Phase 2: Foundational — the six lifts (window W1; own commit)

**Blocks every story, and R03-G25-04.** The drafts T-004 … T-008 stand in scratch and may start before the window opens.

- [X] T-R03G2404-004 [P] (agent T) Tests of L1 … L4, written before their code.
  - Files: `VC/Tests/VisualCoreMathTests/HexSymmetryTests.swift`,
    `VC/Tests/VisualCoreSimulationTests/CurriculumBandAssemblyTests.swift`,
    `VC/Tests/VisualCoreSimulationTests/CurriculumLiftTests.swift`.
  - Work, 12 tests:
    - L2: `facetIndexMatchesFormImage` (12 symmetries × 6 facets), `facetIndexWraps`, `imagesAreSortedAndShifted`.
    - L1: `stampedValuesCarrySlotAndAttempt` (a scripted candidate with rejections),
      `stampedEqualsPlainApartFromTheStamp`, `checkedValuesAreNotStamped`.
    - L3: `placesHold`; `everyMisplacementIsRefused` (count, band, index, id, missing id, level that is no object,
      product out of range: false, never a trap).
    - L4: `lockedTakesTheFewestLeft`, `lockedTakesTheFirstOnATie`, `lockedRefuses` (rounds spent, most locked, no
      variable, no difference), `lockedKeepsAProbeFailure`.
  - Expected: they do not compile without T-006 and pass in T-009.
  - Requirements: spec C10, Q5; contracts/lift.md L1 … L4.
  - Depends on: T-R03G2404-003. — Verified 2026-12-27: `lift-tests` exit 0: 64 tests, of which 22 new.
- [X] T-R03G2404-005 (agent T) Tests of L5 and L6.
  - Files: `VC/Tests/VisualCoreScenesTests/HexLayoutTests.swift` (new),
    `VC/Tests/VisualCoreScenesTests/ProjectedCoverageTests.swift`.
  - Work, 10 tests:
    - L5: `originIsPlusZero` (z of cell 0.0 is +0, not −0), `neighboursAreOneApart`, `placeEqualsCell`,
      `originMovesEveryPoint`, `directionsMatchTheRing`.
    - L6: `nearestCoversTheMask` (shapes without an edge through a pixel centre), `nearestTakesTheNearerMesh`,
      `nearestKeepsTheFirstOnATie`, `nearestNamesTheTriangle`, `nearestSkipsATriangleBehindTheEye` (and one beyond the
      far plane).
  - Expected: they do not compile without T-007 and pass in T-009. The `nearest` tests stand in `#if DEBUG ||
    VISUALCORE_AUTOMATION`.
  - Requirements: spec C10, Q5; contracts/lift.md L5, L6.
  - Depends on: T-R03G2404-004. — Verified 2026-12-27: `lift-tests` exit 0, the suites of HexLayout and ProjectedCoverage included.
- [X] T-R03G2404-006 [P] (lead) Draft L1 … L4 in scratch.
  - Files: `VC/Sources/VisualCoreSimulation/CurriculumBandAssembly.swift`,
    `VC/Sources/VisualCoreMath/HexSymmetry.swift`, `VC/Sources/VisualCoreSimulation/CurriculumStore.swift`,
    `VC/Sources/VisualCoreSimulation/CurriculumRepair.swift`.
  - Work: `assemble(…, stamped:)` over the existing `assemble`; `facetIndex(_:)` and `images(of:shift:)`;
    `standsInPlace(bands:perBand:idPrefix:place:)`; `locked(_:maxRounds:mostLocked:probe:variables:)` over the existing
    `repaired`. Signatures and rules exactly as in contracts/lift.md. No game's name but in the header comment.
  - Expected: additive only; no existing line of behaviour changes.
  - Requirements: spec C10, Q5; CLAUDE.md rule 13.
  - Depends on: T-R03G2404-002. — Verified 2026-12-27: `lift-tests` exit 0; additive diff read line by line.
- [X] T-R03G2404-007 (lead) Draft L5 and L6 in scratch.
  - Files: `VC/Sources/VisualCoreScenes/HexLayout.swift`, `VC/Sources/VisualCoreScenes/ProjectedCoverage+Nearest.swift`
    (both new).
  - Work: the namespace `HexLayout` with `rowStep`, both `point` forms and `direction`, letter for letter as R03-G25-04
    calls it; `nearest(_:viewProjection:size:)` and the internal `visitInside`, guarded by `#if DEBUG ||
    VISUALCORE_AUTOMATION`. x = origin.x + (q + r ÷ 2), z = origin.z − r · `rowStep`. Depth starts at 1 and "less" wins.
  - Expected: no copy of a raster is edited; no Release code uses `nearest`.
  - Requirements: spec C1, C10, Q5; FR-R03G2404-002.
  - Depends on: T-R03G2404-006. — Verified 2026-12-27: `lift-tests` exit 0; a face exactly on the far plane is dropped only within rounding, the contract says so now.
- [X] T-R03G2404-008 (lead) Draft the forwards of both games in scratch.
  - Files: `SF/Core/SnowflakeFoundryCompiler.swift`, `SF/Core/SnowflakeFoundryCurriculum.swift`,
    `GL/Core/GeodeLocksmithCompiler.swift`, `GL/Core/GeodeLocksmithCurriculum.swift`.
  - Work, by contracts/lift.md §Forwards:
    - Snowflake Foundry: `compileBand` calls L1, both counters go; `repaired` calls L4; `imageBounds` uses `facetIndex`;
      `imageCells` goes, its callers use `images`; `built` calls L3; `checkPlaces` and `storedID` go.
    - Geode Locksmith: `compileDetailed` calls L1; `repaired` calls L4 with place 2 + p → free ring p and no variable
      when fewer than two rings are free; `normalImage` keeps its range guard and forwards; `imagePairs` maps `images`;
      `built` calls L3; `checkPlaces` and `storedID` go.
    - Both: rounds are `result.count − initial.count`; `Accepted.placed` stays.
  - Expected: no public line of either game changes (205 and 198); no test and no curriculum file is touched.
  - Requirements: spec C10; contracts/lift.md §Forwards.
  - Depends on: T-R03G2404-007. — Verified 2026-12-27: `host-core` 182 and `host-core-gl` 191 tests, digests unchanged; diffs of both games read.
- [X] T-R03G2404-009 (lead) Open W1: install pieces, tests and forwards; prove that nothing moved.
  - Files: the ten sources of T-006 … T-008 and the five test files of T-004 and T-005.
  - Work: **waits for its turn after R03-G19-06, and until no other gate has a VisualCore change open** (§One
    VisualCore change at a time). Fix `<base>` as HEAD. If another gate's commit changed `docs/api` since
    T-001, `api-before-r2` gives the new N. Install, then run the rows one after the other. Row 30 runs here, before the
    commit; the build folders of the changed modules under `.build/typecheck-vc` are removed first and the new object
    files counted.
  - Expected: row 4: 64 tests in 5 suites (42 before, 22 new); row 5: 182 tests in 14 suites; row 6: 191 tests in 14
    suites; row 7 prints nothing; row 10: 10 tests more than the module had (953 → 963 when nothing else landed); row 30
    names no file of the lift. Catalog digests `b1f46071…` and `e18d068d…`, rejection counts, fingerprints and replay
    digests are unchanged, since no test file changed. A moved pin stops the work; it is never re-recorded.
  - Check: `lift-tests` (row 4), `host-core` (row 5), `host-core-gl` (row 6), `core-tests-unchanged` (row 7),
    `host-visualcore-scenes` (row 10), `type-check-scan-vc` (row 30).
  - Requirements: spec C10, Q5; contracts/lift.md L1 … L6.
  - Depends on: T-R03G2404-005, T-R03G2404-008, **R03-G19-06 through its window, no VisualCore change of
    another gate open**. — Verified 2026-12-27: base e91e0ab49; `lift-tests` 64, `host-core` 182, `host-core-gl` 191, `host-visualcore-scenes` 968 (958 before), `core-tests-unchanged` empty, `type-check-scan-vc` names only Matrix.swift, 629 new objects.
- [X] T-R03G2404-010 (lead) API baseline, README paragraph, manifests and **the lift commit**.
  - Files: `docs/api/visualcore-public-api.txt`, `VC/README.md`; a `docs/apps/<game>/package-manifest.json` only if a
    forwarding game has one.
  - Work: `python3 scripts/check_public_api.py --update` in the shell, then read the diff: Math 2, Simulation 2, Scenes
    6. One paragraph in `VC/README.md`. Look for a package manifest of both forwarding games (`ls docs/apps`, and
    `EXPERIENCES` in `scripts/check_package_manifest.py`): one that went stale is written again with `--write` and goes
    **into the same commit**. At tasks time neither game has one, so nothing is due; the tick says what was found. One
    commit: six VisualCore sources, five test files, four forwards, baseline, README paragraph, records, ticks.
  - Expected: row 8 prints N + 10 (6,696 if nothing else lands), 0 undocumented; row 8b prints 198, 0 undocumented and
    PASS, so no declaration of Geode Locksmith changed; row 9 prints 10 added and 0 removed; `git show --stat HEAD`
    lists only the files named here.
  - Check: `api-after` (row 8), `documented-decls-gl` (row 8b), `api-delta` (row 9).
  - Requirements: spec C10, Q5; CLAUDE.md rule 13.
  - Depends on: T-R03G2404-009. — Verified 2026-12-27: `api-after` 6,696 and 0 undocumented, `documented-decls-gl` 198, `api-delta` 10 added and 0 removed; neither game has a package manifest.
- [X] T-R03G2404-011 (lead) The seven-step ProjectM reference regression, the push, and the end of W1.
  - Files: none.
  - Work: row 11 in the repository. Then `<clone>` is an APFS clone of the committed tree with the reference build; rows
    12 and 13 prove that it holds this tree, row 14 runs from it. Each row alone. No gate edits VisualCore until row 14
    has passed. Read the pre-push scan, push, and tell R03-G25-04 the commit.
  - Expected: 3 of 3 steps, both comparisons empty, 4 of 4 steps. A failure is repaired in this window before anyone
    builds on the lift.
  - Check: `reference-1` (row 11), `clone-equal-vc` (row 12), `clone-equal-vcr` (row 13), `reference-2-x` (row 14).
  - Requirements: spec §Exit gates; CLAUDE.md rule 13; constitution II-a.
  - Depends on: T-R03G2404-010. — Verified 2026-12-27: `reference-1` 3 of 3, both clone comparisons empty, `reference-2-x` 4 of 4; scan 0 findings, pushed as ac16ec712. The window is closed.

**Checkpoint:** the six pieces are in HEAD, both games are unchanged, and the next gate may open its VisualCore window.

## Phase 3: Foundational — the piece probe (window W2)

- [X] T-R03G2404-012 [P] (agent C) The probe's phase 1.
  - Files: `SF/SceneTests/SnowflakeFoundrySceneProbeTests.swift`.
  - Work: the serialized suite `SnowflakeFoundrySceneProbeTests` with `piecesAndRulesBound` alone. It builds the 14
    pieces and the 16 parts of the rules bound per row from the shared builders and `HexLayout`, validates each as
    closed, and prints the 4 `PROBE piece` and 4 `PROBE rules_bound` lines of contracts/scene.md §7. A thrown error
    prints `PROBE error <text>`. No name of agent A or B is used; helpers are `fileprivate`.
  - Expected: 1 test, 8 lines.
  - Requirements: FR-R03G2404-008, FR-R03G2404-009, FR-R03G2404-010.
  - Depends on: T-R03G2404-003. — Verified 2026-12-27: `probe` exit 0: 1 test, 8 lines.
- [X] T-R03G2404-013 (lead) W2: install the probe and compare it with the model.
  - Files: `ER3/Package.swift` (test target `SnowflakeFoundrySceneTests` alone, without the scene dependency),
    agent C's file.
  - Work: run row 15 and compare its `^PROBE ` lines with lines 1 … 8 of `probe.txt` by `diff` (a shell step).
  - Expected: 1 test; `diff` prints nothing; rules bound 54,101 / 51,945 / 30,573 / 29,057 vertices, largest part 24,624
    on row 0. A difference stops the work until it is traced. No commit of its own.
  - Check: `probe` (row 15).
  - Requirements: FR-R03G2404-008, FR-R03G2404-009, FR-R03G2404-010.
  - Depends on: T-R03G2404-011, T-R03G2404-012. — Verified 2026-12-27: `probe` exit 0; its 8 lines equal lines 1 to 8 of the model's file, rules bound 54,101 to 29,057 vertices included.

## Phase 4: US1 — Every rule and tick becomes a scene (P1, MVP)

**Goal:** level, rule, tick and tier become one scene with the eleven part kinds in order.

**Independent test:** the 100 levels at start and target on every tier at the last tick, and on tier 3 at every tick,
have the parts, records and counts of the independent model.

- [X] T-R03G2404-014 [P] [US1] (agent B) Fixtures, truth, model and shared walks.
  - Files: `SF/SceneTests/SnowflakeFoundrySceneFixtures.swift`.
  - Work: ten literal levels with fingerprints; `SnowflakeFoundrySceneTruth` (growth, ages, arms, judgement from the
    rule text); `SnowflakeFoundrySceneModel` (layout, shapes, counts, records from the spec). One sweep per process with
    a cache per level: 800 scenes at the last tick and 1,004 on row 3 at every tick. Closure is checked once per
    distinct mesh. No mesh is kept beyond its check.
  - Expected: no test computes a walk again; neither independent side calls the scene target.
  - Requirements: FR-R03G2404-006; SC-R03G2404-001, SC-R03G2404-004.
  - Depends on: T-R03G2404-003. — Verified 2026-12-27: its named tests exist and pass in `host-scene` and `host-scene-a2` (43 tests each, exit 0).
- [X] T-R03G2404-015 [US1] (agent B) Tests of the level's parts and the dials.
  - Files: `SF/SceneTests/SnowflakeFoundrySceneTests.swift`.
  - Work, 9 tests:
    - `fixturesAreR03G2401s`: ten fingerprints.
    - `everyCurriculumLevelCompiles`, `everyTickCompilesOnTierThree`: order, parts (16 in 134 scenes, 15 in 65, 14 in
      sf-058's start; 13 … 15 before the last tick), vertices, triangles; row sums 2,249,058 / 1,911,962 / 1,506,650 /
      1,270,482.
    - `outlineIsTheFacets`: facet i is d(i−1) + d(i+1) − d(i) + 1 long; six sides and six bars on the shortest mould.
    - `cellShapesStayInsideTheWalls`: also on moulds that are not symmetric; plinth to wall at least 0.1678.
    - `levelPartsShowTheLevel`: one bar per facet, plinth per target cell, stud per other cell, star per seed; no
      `studs` part on sf-058.
    - `dialsShowCountValueAndLock`: k tall tiles, disc, spire or ring, ball or bar.
    - `clockShowsTheTick`: T pips, the first `tick` tall.
    - `pointsAreTheMarks`: `cellPoint` and `dialPoint` against the meshes; a dial index outside 0 … 5 is clamped.
    - `levelPartsShowTheLevel`, `dialsShowCountValueAndLock` and `clockShowsTheTick` read shape n as vertex run n and
      compare its place with record n (contracts/scene.md §7, Record order).
  - Expected: they pass in T-033.
  - Requirements: FR-R03G2404-001 … FR-R03G2404-004, FR-R03G2404-007, FR-R03G2404-009; SC-R03G2404-001; US1-1,
    US3-2; E2.
  - Depends on: T-R03G2404-014. — Verified 2026-12-27: its named tests exist and pass in `host-scene` and `host-scene-a2` (43 tests each, exit 0).
- [X] T-R03G2404-016 [US1] (agent B) Tests of growth, verdict, camera and visibility.
  - Files: `SF/SceneTests/SnowflakeFoundrySceneTests.swift`.
  - Work, 8 tests:
    - `spiresStandOnTheFrame`, `spireHeightIsTheAge` (0.42 + 0.06 · age high; the age restarts after a thaw),
      `armsJoinTheNeighbours` (each pair once, no `arms` part without a pair), `starStandsUnderASpire` (every tick),
      all against the test-side growth. Spires and arms are read as vertex runs in record order.
    - `verdictOnlyAtTheLastTick`: nil and no part before; rule 101000 of sf-046 shows the target at tick 4 of 5 without
      a frame.
    - `verdictFollowsThePhysicalJudge`: 98 cups, 2 fences, 100 frames at the named cells.
    - `cameraIsSteepAndShared`: yaw 0, pitch 1.0 and the shared target, distance and field of view.
    - `shapesStayVisible`: the scenes and floors of contracts/scene.md §7 through `ProjectedCoverage.nearest`; all least
      values are printed beside the model's.
  - Expected: they pass in T-033.
  - Requirements: FR-R03G2404-005, FR-R03G2404-007, FR-R03G2404-009; US1-2; E1, E3.
  - Depends on: T-R03G2404-015, **lift L6** (T-R03G2404-010) for the installed run. — Verified 2026-12-27: its named tests exist and pass in `host-scene` and `host-scene-a2` (43 tests each, exit 0).
- [X] T-R03G2404-017 [P] [US1] (agent A) The public types.
  - Files: `SF/Scene/SnowflakeFoundryScene.swift`.
  - Work: kinds, roles, part, ice, detail, error, snapshot and part key of contracts/scene.md §1, `Sendable`,
    documented; the initializers of part, ice and snapshot stay internal. Data-model constraints, verbatim:
    - "scene order is `allCases`; raw values are the words of records and digests";
    - "closed mesh; (kind, index) unique; index is the dial 0 … 5, else 0";
    - "row-major, exactly `frames[tick]`; age = tick − frozenAt, 0 … 8";
    - "rows 3,6,3,12,yes / 2,5,3,12,yes / 2,4,2,4,no / 1,3,2,4,no";
    - "14 … 16 parts at the last tick, 13 … 15 before; `verdict` nil before the last tick".
  - Expected: the error conforms to `ReasonCodedError` and `SceneBudgetFailure`; reason code `r3-g24.scene`.
  - Requirements: FR-R03G2404-001, FR-R03G2404-012.
  - Depends on: T-R03G2404-003. — Verified 2026-12-27: installed and read; the tests written for it pass in `host-scene` (43 tests, full sweep, exit 0).
- [X] T-R03G2404-018 [US1] (agent A) Layout, the six level parts, camera and points.
  - Files: `SF/Scene/SnowflakeFoundrySceneCompiler.swift`.
  - Work: `SnowflakeFoundrySceneLayout` ("the only place that turns bounds into world positions") with origin (−cx, 0,
    cr · `rowStep`), P = max(1.2, 0.24 · longer side) and `consoleNorth`; mould, rim, studs, target, seeds, console from
    `flatPrism`, `bevelledBox`, `framed`, `beads` and `star` in the merge order of §3; `cellPoint`, `dialPoint`,
    `dialPitch`, `camera`. An empty part is left out.
  - Expected: the tests of T-015 on these parts pass in T-033.
  - Requirements: FR-R03G2404-002, FR-R03G2404-003, FR-R03G2404-007.
  - Depends on: T-R03G2404-017, **lift L5** (T-R03G2404-010) for the installed build. — Verified 2026-12-27: installed and read; the tests written for it pass in `host-scene` (43 tests, full sweep, exit 0).
- [X] T-R03G2404-019 [US1] (agent A) Dials, clock, ice, arms and verdict.
  - Files: `SF/Scene/SnowflakeFoundrySceneCompiler.swift`.
  - Work: one `SnowflakeFoundryMould.readout` per snapshot names frames, target and judgement. `iceAges`; spires of the
    two profiles; arms per cell and direction 0, 1, 2 from the frame alone; the solved frame, whose rods stop 0.05 short
    of the corners; cup and fence with flat normals. No second growth, neighbour count or judgement.
  - Expected: the other tests of T-015 and T-016 pass in T-033.
  - Requirements: FR-R03G2404-004, FR-R03G2404-005.
  - Depends on: T-R03G2404-018. — Verified 2026-12-27: installed and read; the tests written for it pass in `host-scene` (43 tests, full sweep, exit 0).

## Phase 5: US2 — Bounded geometry on every tier (P1)

**Goal:** every scene fits its tier's "Crystal solids" budget.

**Independent test:** the batch plan of every level, both rules and all tiers is within budget, and vertices fall from
row to row.

- [X] T-R03G2404-020 [US2] (agent B) US2's tests.
  - Files: `SF/SceneTests/SnowflakeFoundrySceneTests.swift`.
  - Work, 5 tests: `everySceneFitsItsTier` (at most 16 draw calls and instances, no step-down); `rowsShrink` (strictly
    fewer vertices, the same shapes in the same places and heights on tiers 0 and 3); `rulesBoundFitsEveryTier` (below
    262,144 / 157,286 / 91,750 / 52,428); `budgetsExistForEveryTier`; `stepDownSeam` (sf-087's target, tier 0: budgets
    23,600 / 22,000 / 14,000 / 12,500 use rows 0 / 1 / 2 / 3; 12,329 is refused with `budget(tier: 0, vertices:
    12330)`).
  - Expected: they pass in T-033.
  - Requirements: FR-R03G2404-008; SC-R03G2404-002, SC-R03G2404-007; US2-1, US2-2, US2-3.
  - Depends on: T-R03G2404-016. — Verified 2026-12-27: its named tests exist and pass in `host-scene` and `host-scene-a2` (43 tests each, exit 0).
- [X] T-R03G2404-021 [US2] (agent A) Detail rows, budget and the two seams.
  - Files: `SF/Scene/SnowflakeFoundryScene.swift` (the table), `SF/Scene/SnowflakeFoundrySceneCompiler.swift`.
  - Work: the four rows of C7; `FamilyBudget.round3(.crystalSolids, tier:)`; `SceneRowPlan.firstFitting` from the tier's
    own row down; `compile(…, budget:)`; under `#if DEBUG || VISUALCORE_AUTOMATION` `pieceMeshes(row:)` (14 pieces) and
    `rulesBoundParts(row:)` (16 parts).
  - Expected: T-020's tests pass in T-033.
  - Requirements: FR-R03G2404-008.
  - Depends on: T-R03G2404-019. — Verified 2026-12-27: installed and read; the tests written for it pass in `host-scene` (43 tests, full sweep, exit 0).

## Phase 6: US3 — Well-formed meshes (P1)

**Goal:** every part is closed, manifold and consistently wound.

**Independent test:** the shared validation with closure required finds no problem in any part of any compiled scene.

- [X] T-R03G2404-022 [US3] (agent B) US3's tests.
  - Files: `SF/SceneTests/SnowflakeFoundrySceneTests.swift`.
  - Work, 3 tests:
    - `everyPartIsClosed`: every distinct part of the sweeps (10,842 meshes in the model; 6,942 in the short sweep)
      passed the compiler's validation, and the sample of contracts/scene.md §7 has no problem and no boundary edge.
    - `shapesKeepTheirGaps`: the gaps of data-model.md, among them plinth to plinth 0.0647, wall bar to wall bar 0.1578
      over 26,520 moulds, arm to arm 0.20 and 0.24, spire to spire 0.6189 (at least 0.56); no position is shared by two
      shapes of a part, the solved frame included, whose rods stay 0.0266 apart.
    - `countsDigests`: `8fae55ae500132def61a6aace2f8d7c63a99aea41b9a5f5a312b10e785fddcfe` (last ticks) and
      `ddef682670542a902f7a9c2d7ba99615c30065cd02ca345fc815064bacf03543` (every tick).
  - Expected: they pass in T-033.
  - Requirements: FR-R03G2404-009; SC-R03G2404-001, SC-R03G2404-003; US3-1, US3-2.
  - Depends on: T-R03G2404-020. — Verified 2026-12-27: its named tests exist and pass in `host-scene` and `host-scene-a2` (43 tests each, exit 0).
- [X] T-R03G2404-023 [US3] (agent A) Closure, builder errors and bounds.
  - Files: `SF/Scene/SnowflakeFoundrySceneCompiler.swift`.
  - Work: every part goes through `SceneMeshBuild.closed`; a failure becomes `.mesh(part:reason:)`; the sphere comes
    from `MeshBounds.sphere(enclosing:)`. Within a part the shapes are merged in record order with one vertex count per
    shape and row.
  - Expected: T-022's tests pass in T-033.
  - Requirements: FR-R03G2404-001, FR-R03G2404-009.
  - Depends on: T-R03G2404-021. — Verified 2026-12-27: installed and read; the tests written for it pass in `host-scene` (43 tests, full sweep, exit 0).

## Phase 7: US4 — The same scene everywhere, separate from the truth (P1)

**Goal:** equal inputs give equal scenes, every record is the kernel's, and nothing changes the play state.

**Independent test:** five pinned scene digests and all records digests are equal on the host and iOS 27.2 in debug
builds; the play fingerprint is unchanged.

- [X] T-R03G2404-024 [US4] (agent B) Records and truth.
  - Files: `SF/SceneTests/SnowflakeFoundrySceneTests.swift`.
  - Work, 7 tests:
    - `recordsTextOfFxSmall`: the text of spec §Model predictions at 112021, tick 4, digest `3bd95407…`.
    - `recordsDigestOfTheCurriculum`: `270a534a7f0023e654826fd61534d66a550fb341d7f3806ff48092c76832b621`; it reads no
      pin, so row 32 runs it in release too.
    - `recordsDigestOfEveryTick`: `af8afd9b278d446229acba2be7a710458742074f37ee3092c23d03a68ad5e02a`.
    - `readoutIsTheKernels`; `impossibleLevelStaysPhysical` (cx-symmetry: verdict `excess:0.-2`, judgement
      `impossible`).
    - `playStateIsUnchanged`: the fingerprint before and after; `varietyIsNotRead`: two entries that differ only in
      palette and variety give equal snapshots, and the levels of sf-001 and sf-041 with another id and budget give
      equal parts, ice, records and digest (contracts/scene.md §7).
  - Expected: they pass in T-033.
  - Requirements: FR-R03G2404-001, FR-R03G2404-006, FR-R03G2404-011; SC-R03G2404-004, SC-R03G2404-007; US4-1, US4-2;
    E7.
  - Depends on: T-R03G2404-022. — Verified 2026-12-27: its named tests exist and pass in `host-scene` and `host-scene-a2` (43 tests each, exit 0).
- [X] T-R03G2404-025 [US4] (agent B) Cache, step check and replay.
  - Files: `SF/SceneTests/SnowflakeFoundrySceneTests.swift`.
  - Work, 4 tests:
    - `cacheEqualsCompile`: `levelBuilds` once per row, `partBuilds` once per key; a clock once per row; at most 132
      keys (sf-100) on one row and nothing evicted there; `ruleNumber` gives 729 different numbers 0 … 728.
    - `witnessEditsChangeOnlyTheirParts`: over 310 edits the dial changes 310 times, the ice 303, the arms 301, the
      verdict 253; no other part changes; the edit of sf-027 that sets dial 1 from thaw to freeze changes only the dial
      and the readout line.
    - `cacheEvictsAndRebuildsEqual`: part cap 2.
    - `replayGivesOneScenePerRuleAndTick`: the witnesses of the five still levels and fx-small's path, every tick, tier
      3, twice and equal; the last scene of each shows `solved`.
  - Expected: they pass in T-033.
  - Requirements: FR-R03G2404-003, FR-R03G2404-010, FR-R03G2404-011; US1-3, US4-1, US4-3; E4.
  - Depends on: T-R03G2404-024. — Verified 2026-12-27: its named tests exist and pass in `host-scene` and `host-scene-a2` (43 tests each, exit 0).
- [X] T-R03G2404-026 [US4] (agent B) Refusals and counterexamples.
  - Files: `SF/SceneTests/SnowflakeFoundrySceneTests.swift`.
  - Work, 3 tests:
    - `refusals`: `tier` (−1, 4), `tick` (−1, T + 1), `dials`, `dial <i>`, `locked <i>` with `r3-g24.scene`; the first
      failing check wins; both build counters and the play fingerprint are unchanged.
    - `refusalPopulation`: 3,720 rules of the five still levels: 531 boards, 3,114 `locked`, 60 `dial`, 15 `dials`, and
      `boardReason` is nil exactly where `isBoard` holds.
    - `counterexamples`: each wrong scene is built on the test side and shown to differ: sf-022 with eight spires
      instead of six; sf-041's start with 1 of 24 faults marked (16 missing, 8 too much); sf-001 with one sixth turned
      five times (13 cells, 6 outside the mould).
    - A comment table at the end maps §Impossible states and §Reasons that cannot fire to their tests.
  - Expected: they pass in T-033.
  - Requirements: FR-R03G2404-005, FR-R03G2404-012; SC-R03G2404-007; E3, E5, E6, E8.
  - Depends on: T-R03G2404-025. — Verified 2026-12-27: its named tests exist and pass in `host-scene` and `host-scene-a2` (43 tests each, exit 0).
- [X] T-R03G2404-027 [US4] (agent B) The pins.
  - Files: `SF/SceneTests/SnowflakeFoundrySceneTests.swift`, `SF/SceneTests/SnowflakeFoundryScenePinSetTests.swift`.
  - Work: `digestsArePinned` with five "RECORD" values, compared under `#if DEBUG`; `SnowflakeFoundryScenePinSetTests`
    with `noDigestIsRecord`. Neither reads the sweep.
  - Expected: the scene suite holds 40 tests with the names of contracts/scene.md §7, the pin suite 1.
  - Requirements: FR-R03G2404-011; SC-R03G2404-005; US4-1.
  - Depends on: T-R03G2404-026. — Verified 2026-12-27: `pin-set` was left out of the first two runs by row 16 and passes with the five values (1 test, exit 0).
- [X] T-R03G2404-028 [US4] (agent A) Validation, records and digests.
  - Files: `SF/Scene/SnowflakeFoundrySceneCompiler.swift`.
  - Work: the order of contracts/scene.md §5: tier → tick → `boardReason` in `isBoard`'s order → budget lookup → one
    readout → rows. Records by §4 with one LF at the end; `recordsDigest` and `digest` as SHA-256 of the texts given
    there; `readoutHash` and `judge` give the closing lines.
  - Expected: T-024's and T-026's tests pass in T-033.
  - Requirements: FR-R03G2404-001, FR-R03G2404-006, FR-R03G2404-011, FR-R03G2404-012.
  - Depends on: T-R03G2404-023. — Verified 2026-12-27: installed and read; the tests written for it pass in `host-scene` (43 tests, full sweep, exit 0).
- [X] T-R03G2404-029 [US4] (agent A) The cache.
  - Files: `SF/Scene/SnowflakeFoundrySceneCache.swift`.
  - Work: the designated `init(level:partCap:)` in the class body; level parts once per row; dial, clock, arms and ice
    in `MeshCache(maxEntries: 256)` under key = ((row · 4 + kind) · 8 + index) · 8192 + code; the verdict per snapshot.
    `compile` asks a fresh cache. A plain `catch` passes a `SnowflakeFoundrySceneError` on and turns anything else into
    `.mesh(part:reason:)`.
  - Expected: T-025's tests pass in T-033.
  - Requirements: FR-R03G2404-010, FR-R03G2404-011.
  - Depends on: T-R03G2404-028. — Verified 2026-12-27: installed and read; the tests written for it pass in `host-scene` (43 tests, full sweep, exit 0).
- [X] T-R03G2404-030 [US4] (agent C) The probe's phase 2.
  - Files: `SF/SceneTests/SnowflakeFoundrySceneProbeTests.swift`.
  - Work: `probeLines` prints the 334 lines of contracts/scene.md §7 once, in order, from agent B's shared walks;
    `piecesAndRulesBound` reads `pieceMeshes` and `rulesBoundParts` and prints only a difference, as `PROBE error …`;
    `probeCompileTimeOfTheLargestLevel` prints `PROBE compile-ms <value>` for sf-087's target on tier 0 and asserts
    nothing.
  - Expected: 3 tests; row 20 agrees with `probe.txt` in T-035.
  - Requirements: FR-R03G2404-010; SC-R03G2404-001, SC-R03G2404-004, SC-R03G2404-008.
  - Depends on: T-R03G2404-012, T-R03G2404-014. Drafted on a copy of the phase-1 file; installed after T-013. — Verified 2026-12-27: `probe-r2` 3 tests, 334 lines equal to the model's probe.txt.

## Phase 8: US5 — Real stills from the GL renderer (P2)

**Goal:** the meshes are drawn by the existing GL path and kept as frames.

**Independent test:** five levels drawn off screen on iOS 27.2 meet the coverage and omission bounds and are kept as
PNGs with their SHA-256.

- [X] T-R03G2404-031 [US5] (agent C) The still tests, from contracts/scene.md §6 and §7.
  - Files: `SF/ExperienceTests/SnowflakeFoundryStillTests.swift` (`#if os(iOS)`, serialized, `@MainActor`).
  - Work, 4 tests:
    - `stillsMatchTheCPUCoverage`: sf-001, sf-021, sf-041, sf-061, sf-081 at their targets, last tick, tier 0, 256 ×
      256, black clear colour; 16 renderers each; at least 95 % covered, at most 2 % stray; the play fingerprint
      unchanged; prints `PROBE still …` and `PROBE still-coverage …`; writes a PNG only when `VC_WRITE_STILLS` names a
      folder.
    - `everyKindIsSeen`: each frame again without one kind (`hiddenKindForTesting`): at least 100 pixels differ, 60 for
      clock and arms, 10 for studs and seeds.
    - `releaseAndRebuild`: `releaseGPU()`, a memory warning and a new context leave 0 renderers; the next frame has
      equal pixels.
    - `failureDrawsNothingPartial`: a forced setup and a forced build failure set `failureReason` and show only the
      clear colour.
  - Expected: they pass in T-039.
  - Requirements: FR-R03G2404-011; SC-R03G2404-006; US4-2, US5-1, US5-2, US5-3; E9.
  - Depends on: T-R03G2404-030. — Verified 2026-12-27: installed; compiles for iOS and passes in `sim-27` (4 still tests).
- [X] T-R03G2404-032 [P] [US5] (agent T) The drawing.
  - Files: `SF/Experience/SnowflakeFoundryGeometryDrawing.swift` (`#if os(iOS)`, `@MainActor`).
  - Work: the public lines of contracts/scene.md §6 over `PartMeshDrawing<SnowflakeFoundryScenePartKey>`, the eleven
    colours of spec §GL-still acceptance, the camera at the context's aspect, `partBuilds` and the three guarded seams.
    No GLSL and no coverage mask.
  - Expected: T-031's tests pass in T-039.
  - Requirements: FR-R03G2404-011; SC-R03G2404-006.
  - Depends on: T-R03G2404-003, T-R03G2404-005 (the same agent). — Verified 2026-12-27: installed; compiles for iOS and passes in `sim-27` (4 still tests).

## Phase 9: Host install, pins, commits and the CI move (windows W3 and W4)

- [X] T-R03G2404-033 (lead) W3: install the scene.
  - Files: `ER3/Package.swift` (product and target `SnowflakeFoundryScene`; the test target now depends on it); the
    seven files of agents A, B and C under `SF/Scene` and `SF/SceneTests`.
  - Work: compare every cross-agent name with the frozen list and read the manifest's diff first. Then row 16.
  - Expected: 43 tests (40 scene, 3 probe); five `PROBE scene-digest` lines; the least visible areas beside the model's.
    The time is noted, never asserted; near 540 s the run is split by suite, no test is shortened.
  - Check: `host-scene` (row 16).
  - Requirements: FR-R03G2404-001 … FR-R03G2404-010, FR-R03G2404-012; SC-R03G2404-001 … SC-R03G2404-004,
    SC-R03G2404-007.
  - Depends on: T-R03G2404-011, T-R03G2404-013, T-R03G2404-027, T-R03G2404-029, T-R03G2404-030. — Verified 2026-12-27: `host-scene` exit 0, 43 tests in 102 s with other work on the machine, five digest lines.
- [X] T-R03G2404-034 (lead) The pins (pin rule).
  - Files: `SF/SceneTests/SnowflakeFoundrySceneTests.swift` (the five values of `pinnedDigests` only).
  - Work: row 17 on the same tree. Only when both logs hold the same five digests are they written in; then rows 18 and
    19.
  - Expected: 43, then 44, then 1 test; one set of digests; no "RECORD" is left as a value.
  - Check: `host-scene-a2` (row 17), `host-scene-r2` (row 18), `pin-set` (row 19).
  - Requirements: FR-R03G2404-011; SC-R03G2404-005; US4-1.
  - Depends on: T-R03G2404-033. — Verified 2026-12-27: both logs hold the same five digests; pinned; `host-scene-r2` 44 tests, `pin-set` 1 test, exit 0.
- [X] T-R03G2404-035 (lead) The full probe, the copy check and the scene commit.
  - Files: `contracts/scene.md` and `data-model.md` of the spec directory (installed names).
  - Work: compare row 20's log with `probe.txt` by the shell line of quickstart §Host. Read the scene's diff for a force
    unwrap, `fatalError`, a clock, Rendering or UIKit. Commit manifest, seven files, documents and ticks; do not push.
  - Expected: 3 tests and an empty `diff` over 334 lines, no `PROBE error`; row 21 prints all three file names.
  - Check: `probe-r2` (row 20), `no-copy` (row 21).
  - Requirements: FR-R03G2404-006, FR-R03G2404-010; SC-R03G2404-004.
  - Depends on: T-R03G2404-034. — Verified 2026-12-27: `probe-r2` equals probe.txt over 334 lines (empty diff), `no-copy` prints all three files; no force unwrap, fatalError, clock, UIKit or Rendering import in the scene.
- [X] T-R03G2404-036 (lead) W4: install the experience and commit it.
  - Files: `ER3/Package.swift` (product and target `SnowflakeFoundryExperience`, test target
    `SnowflakeFoundryExperienceTests`); the files of T-031 and T-032.
  - Work: compare C's and T's names with each other and with the installed scene, install, row 22, commit. Do not push:
    both files are empty on macOS, so nothing has compiled them yet.
  - Expected: the package builds with all four new targets.
  - Check: `build-experience` (row 22).
  - Requirements: FR-R03G2404-011.
  - Depends on: T-R03G2404-031, T-R03G2404-032, T-R03G2404-035. — Verified 2026-12-27: `build-experience` exit 0 with the four new targets; installed, not pushed until the first iOS build.
- [X] T-R03G2404-037 (lead) Snowflake Foundry moves from CI group a to group h, measured on the committed tree.
  - Files: `.github/workflows/ci.yml`.
  - Work: re-read both filters; a filter that another gate changed replaces the plan's and is named in the tick. Run
    rows 24 and 25, each alone. Then two edits in job `round03-host-tests`: group a loses `SnowflakeFoundry|`, group h
    becomes `AuroraGeode|SnowflakeFoundry` with the dated comment of plan §CI. Commit it alone, then row 33.
  - Expected: row 24: 476 tests (250 of Aurora Geode, 182 core and 44 scene; the first number may have grown) in at most
    432 s; row 25 without Snowflake Foundry, also at most 432 s; row 33 prints exactly one filter line, group h. No game
    is lost from the union of the filters. Above 432 s for group h the game gets a ninth group with the next free
    letter, measured again before the push.
  - Check: `ci-mirror-h` (row 24), `ci-mirror-a` (row 25), `sf-in-one-group` (row 33).
  - Requirements: spec C11.
  - Depends on: T-R03G2404-036. — Verified 2026-12-27: ci-mirror-h 476 tests in 249 s, ci-mirror-a in 355 s, both under 432 s; sf-in-one-group prints one line, group h; the filters still name 25 games

## Phase 10: The iOS 27.2 pass and the stills

- [X] T-R03G2404-038 (lead) The first iOS compile, then the push.
  - Files: `<export>` only.
  - Work: replace `<export>` with `git archive HEAD`; APFS-clone `External/projectm-ios/Build/ANGLEFrameworks` to the
    same place in it; build with the first simulator command of quickstart (a shell step, `build-for-testing`). A
    compile error is fixed in a new commit and the export replaced. Then row 31, since otherwise only CI builds in
    release. After both exit 0 read the pre-push scan and push scene, experience and CI move together.
  - Expected: `TEST BUILD SUCCEEDED` before any iOS file is on `origin/main`; it needs no run-check, because row 26
    attests the same tree. Row 31: the scene target builds in release without the guarded test support.
  - Check: `release-build` (row 31).
  - Requirements: FR-R03G2404-011.
  - Depends on: T-R03G2404-037. — Verified 2026-12-27: the export's test build of the iOS files passed before the push, release-build exit 0, pre-push scan 0 findings, pushed with bda3ed007
- [X] T-R03G2404-039 (lead) The one simulator pass, alone.
  - Files: none.
  - Work: `TEST_RUNNER_VC_WRITE_STILLS` is unset. The tick names the exported commit and the tree hashes of
    `Packages/ExperiencesRound03`, `Packages/VisualCore` and `Packages/VisualCoreRendering`.
  - Expected: 44 scene and 4 still tests; the five digests equal the pins; 16 renderers per still; coverage at least 95
    %, stray at most 2 %; the omission bounds; no PNG written.
  - Check: `sim-27` (row 26).
  - Requirements: FR-R03G2404-011; SC-R03G2404-005, SC-R03G2404-006; US4-1, US4-2, US5-1, US5-2, US5-3; E9.
  - Depends on: T-R03G2404-038. — Verified 2026-12-27: exported a68c22605, package trees 047785cb1 b26474696 9855a5071 ; 44 scene and 4 still tests, exit 0; five digests equal the pins, covered 1.0, stray 0.0. It ran before the CI move of T-037, which touches no source.
- [X] T-R03G2404-040 (lead) The five stills, looked at.
  - Files: `docs/apps/snowflake-foundry/stills/ios27/` (five PNGs, `SHA256SUMS`; new).
  - Work: export the write switch for row 27 alone, then unset it. Copy the PNGs, write `SHA256SUMS`, run row 28. **Open
    and look at each picture**: hexagonal mould with north up, plinths under the spires, stars at the seeds, six dials
    with one to six tall tiles, a closed frame; sf-081 first (plan §Pre-mortem 1). The tick says what was seen. Commit
    and push.
  - Expected: 4 tests; the hashes of rows 26 and 27 and of `SHA256SUMS` agree; row 28 prints worst 0/255 over 5 stills.
    A missing or misplaced shape stops the commit. No still shows a cup or a fence, and that is no fault here.
  - Check: `stills-27` (row 27), `stills-copy-equal-27` (row 28).
  - Requirements: SC-R03G2404-006; US5-1.
  - Depends on: T-R03G2404-039. — Verified 2026-12-27: `stills-27` 4 tests, hashes of both rows and of SHA256SUMS agree, `stills-copy-equal-27` 0/255 over 5. Seen in all five: closed hexagonal mould, amber plinths under pale spires, seed stars, six dials; the high tiles are told from low ones only by a thin bright south side and the studs are faint, handed to R03-G24-05.

## Phase 11: Polish, evidence and close

- [X] T-R03G2404-041 (lead) Documented declarations.
  - Files: `contracts/scene.md` of the spec directory, if a name differs.
  - Expected: 270 public declarations (205 + 54 + 11), 0 undocumented.
  - Check: `documented-decls` (row 23).
  - Requirements: FR-R03G2404-001.
  - Depends on: T-R03G2404-040. — Verified 2026-12-27: documented-decls exit 0, 270 public declarations, 0 undocumented; no name differs from the contract
- [ ] T-R03G2404-042 (lead) Slow expressions and the compile time.
  - Files: none.
  - Work: before row 29 remove this game's module build folders under `.build-typecheck`, since only a newly compiled
    file can warn, and count the new object files. Then row 32.
  - Expected: no slow expression names a file of this gate; row 32 runs 2 tests, the records digest `270a534a…` holds,
    and `PROBE compile-ms <value>` is read against 50 ms. A higher value is a finding in the tick, not a failed test.
  - Check: `type-check-scan` (row 29), `compile-time` (row 32).
  - Requirements: SC-R03G2404-004, SC-R03G2404-008; US4-1.
  - Depends on: T-R03G2404-041.
- [ ] T-R03G2404-043 (lead) Documents, with counts as the logs print them.
  - Files: `README.md`, `docs/automatedtesting.md`.
  - Work: the R03-G24 row says "R03-G24-04 implemented, close pending" with the date, the eleven kinds and the suite
    names; stills are named as simulator frames. `README.md` is edited as a copy of `git show HEAD:README.md`, stored
    with `git hash-object -w` and staged with `git update-index --cacheinfo`; foreign hunks stay unstaged.
    `docs/automatedtesting.md` gains the entry of this gate and names Snowflake Foundry in group h. Commit and push.
  - Expected: both rows exit 0; only facts with a run-check.
  - Check: `docs` (row 34), `autocreator` (row 35).
  - Requirements: none (documents).
  - Depends on: T-R03G2404-042.
- [ ] T-R03G2404-044 (lead) The script tests: cited while `scripts` and `Tools` are unchanged, else run.
  - Files: none.
  - Work: `git diff --stat 3e606d687 -- scripts Tools` (a shell step). When it prints nothing, the attested records of
    the sibling gate R03-G20-04, `script-tests-a`, `-b`, `-c` at `3e606d687` (exit 0; 557 + 508 + 356 = 1,421 tests),
    are cited in the tick by gate, name and commit, and nothing runs (plan R5). When either tree changed, all three rows
    run here, alone and one after the other: no build, run-check, tick, ledger write or agent write runs beside them, in
    this or another gate. A newer sibling record may be cited by the same rule.
  - Expected: three cited or own records with exit 0 and their test counts.
  - Check: `script-tests-a` (row 36), `script-tests-b` (row 37), `script-tests-c` (row 38).
  - Requirements: none (repository tools).
  - Depends on: T-R03G2404-043.
- [ ] T-R03G2404-045 (lead) The CI read, deferred if need be.
  - Files: none.
  - Work: work never waits for CI. While the pushed head's run is not finished, the tick says "CI read deferred" (owner
    ruling of 2026-12-26) and gives the run id and the state seen. A real failure is fixed before the next gate; a
    runner-capacity cancel is rerun with `gh run rerun --failed`.
  - Expected: the state as printed; no claim of a green run that was not read.
  - Check: `ci-read` (row 39).
  - Requirements: none (CI).
  - Depends on: T-R03G2404-044.
- [ ] T-R03G2404-046 (lead) Reconcile the documents with the code.
  - Files: this spec directory.
  - Work: measured values replace estimates; deviations become dated amendments below. The hand-overs of plan §Hand-over
    are written down with what was measured: R03-G24-05 (arm codes, seed star and studs at phone size, cup and fence,
    the picture between two ticks by C8), R03-G24-06 (hit centres, one framing per level, reset angles yaw 0 and pitch
    1.0), R03-G24-07 (when the verdict is drawn, dial distances under its bars), R03-G25-04 (all six pieces), X-R03-G24
    (iOS 26.5, `stills/ios26`, both runtimes within 2/255, app linking).
  - Expected: `docs-r2` (the argv of row 34) exits 0 when a document changed.
  - Requirements: FR-R03G2404-007, FR-R03G2404-011.
  - Depends on: T-R03G2404-045.
- [ ] T-R03G2404-047 (lead) Converge rounds.
  - Files: as the appended tasks name them.
  - Work: `/speckit-converge`, then `/speckit-implement` for what it appended, each through its skill, until converge
    appends nothing. Code commits follow §Conventions, Later code commits.
  - Expected: the last round appends no task.
  - Requirements: every requirement, assessed again.
  - Depends on: T-R03G2404-046.
- [ ] T-R03G2404-048 (lead) The close.
  - Files: `README.md` (as a blob, T-043); the ledger, through its script only.
  - Work: all 41 rows have an exit-0 record or a written ruling (rows 36 … 38 by plan R5). No pin is "RECORD", and the
    last `pin-set` record is newer than the last scene edit. No argv names a physical destination. `planning_index.py
    build`, then row 40 last. Then `seal`, `record --result pass`, the README row "R03-G24-04 pass" with its date, the
    pre-push scan, push, and `migration_ledger.py next`.
  - Expected: row 40 exits 0; the ledger shows R03-G24-04 pass.
  - Check: `catalog` (row 40).
  - Requirements: none (close).
  - Depends on: T-R03G2404-047.

## Dependencies

- T-001 → T-002 → T-003 → the agents. The lead's drafts T-006 → T-007 → T-008 need only T-002.
- **Lift:** T-005 and T-008 → T-009 → T-010 → T-011. T-009 also waits for R03-G19-06 and until no
  other gate has a VisualCore change open.
- Agent T: T-004 → T-005 → T-032. Agent C: T-012 → T-030 (with T-014) → T-031.
- Agent A: T-017 → T-018 → T-019 → T-021 → T-023 → T-028 → T-029. Agent B: T-014 → T-015 → T-016 → T-020 → T-022 →
  T-024 → T-025 → T-026 → T-027.
- T-011 and T-012 → T-013. T-013, T-027, T-029 and T-030 → T-033 → T-034 → T-035. With T-031 and T-032 → T-036 →
  T-037 → … → T-048, one after the other.
- **Stories:** US1 has no story before it. US2 and US3 need US1's parts, US4 needs US1's parts and US2's rows, US5 needs
  the snapshot of US4. The drafts do not wait for each other; the installs do.
- **Other gates:** R03-G25-04 waits for T-010 and T-011, and for T-037 before its own edit of `ci.yml`. No task here
  waits for R03-G25-04.

## Parallel example

1. After T-002 and T-003: agent T (T-004), agent C (T-012), agent B (T-014), agent A (T-017) and the lead (T-006) draft
   at the same time, in different files.
2. While T-009 waits for another gate's VisualCore change, all four agents go on to the end of their chains.
3. Every `swift build`, `swift test`, mirror, reference step, simulator run and script-test run is alone.

## Implementation strategy

- **First delivery:** phase 2. The lift has its own value: R03-G25-04 and both curricula use it, and it is proved before
  any scene code is installed.
- **MVP:** phases 1 … 4: every rule and tick becomes a scene whose shapes follow the readout.
- **Increments:** US2 (budgets), US3 (closure), US4 (records, digests, cache, refusals), then the pins, US5's stills,
  and the evidence.
- The gate closes only with all five stories.

## Traceability

| Requirement | Tasks | Proving test or check |
|---|---|---|
| FR-R03G2404-001 | T-017, T-023, T-028 | `everyCurriculumLevelCompiles`, `everyTickCompilesOnTierThree`, `varietyIsNotRead`, `digestsArePinned`; imports read in T-035 |
| FR-R03G2404-002 | T-007, T-018 | `outlineIsTheFacets`, `cellShapesStayInsideTheWalls`; `HexLayoutTests` |
| FR-R03G2404-003 | T-018, T-029 | `levelPartsShowTheLevel`, `witnessEditsChangeOnlyTheirParts` |
| FR-R03G2404-004 | T-019 | `dialsShowCountValueAndLock`, `clockShowsTheTick` |
| FR-R03G2404-005 | T-019 | `spiresStandOnTheFrame`, `spireHeightIsTheAge`, `armsJoinTheNeighbours`, `starStandsUnderASpire`, `verdictOnlyAtTheLastTick`, `verdictFollowsThePhysicalJudge`, `shapesStayVisible`, `counterexamples` |
| FR-R03G2404-006 | T-028 | `recordsTextOfFxSmall`, `recordsDigestOfTheCurriculum`, `recordsDigestOfEveryTick`, `readoutIsTheKernels` |
| FR-R03G2404-007 | T-018, T-046 | `cameraIsSteepAndShared`, `pointsAreTheMarks` |
| FR-R03G2404-008 | T-021 | `everySceneFitsItsTier`, `rowsShrink`, `rulesBoundFitsEveryTier`, `budgetsExistForEveryTier`, `stepDownSeam` |
| FR-R03G2404-009 | T-019, T-023 | `everyPartIsClosed`, `countsDigests`, `shapesKeepTheirGaps`; record order by `levelPartsShowTheLevel`, `dialsShowCountValueAndLock`, `clockShowsTheTick`, `spiresStandOnTheFrame`, `armsJoinTheNeighbours` |
| FR-R03G2404-010 | T-029, T-030 | `cacheEqualsCompile`, `witnessEditsChangeOnlyTheirParts`, `cacheEvictsAndRebuildsEqual`; `probe`, `probe-r2` |
| FR-R03G2404-011 | T-028, T-029, T-032 | `digestsArePinned`, `replayGivesOneScenePerRuleAndTick`, `playStateIsUnchanged`, `releaseAndRebuild`, `failureDrawsNothingPartial`; C8 by the snapshot's `ice` and the hand-over of T-046 |
| FR-R03G2404-012 | T-017, T-028 | `refusals`, `refusalPopulation` |

| Success criterion | Tasks | Proof |
|---|---|---|
| SC-R03G2404-001 | T-015, T-033, T-035 | rows 16, 20 |
| SC-R03G2404-002 | T-020, T-033 | row 16 |
| SC-R03G2404-003 | T-022, T-033 | row 16 |
| SC-R03G2404-004 | T-024, T-033, T-042 | rows 16, 20, 32 |
| SC-R03G2404-005 | T-034, T-039 | rows 16 … 19, 26 |
| SC-R03G2404-006 | T-039, T-040 | rows 26 … 28 |
| SC-R03G2404-007 | T-020, T-024, T-026, T-033 | row 16 |
| SC-R03G2404-008 | T-030, T-042 | row 32 |

| Scenario | Proving test |
|---|---|
| US1-1 parts in order | `everyCurriculumLevelCompiles`, `everyTickCompilesOnTierThree` |
| US1-2 spires, arms and pips of tick t | `spiresStandOnTheFrame`, `armsJoinTheNeighbours`, `clockShowsTheTick` |
| US1-3 an edit changes one dial | `witnessEditsChangeOnlyTheirParts` |
| US2-1 within budget | `everySceneFitsItsTier`, `budgetsExistForEveryTier` |
| US2-2 fewer vertices, the same shapes | `rowsShrink` |
| US2-3 step-down | `stepDownSeam` |
| US3-1 closed | `everyPartIsClosed` |
| US3-2 the shortest side | `outlineIsTheFacets`, `shapesKeepTheirGaps` |
| US4-1 equal digests | `digestsArePinned`; `sim-27`, `compile-time` |
| US4-2 play state unchanged | `playStateIsUnchanged`, `stillsMatchTheCPUCoverage` |
| US4-3 a witness replayed | `replayGivesOneScenePerRuleAndTick` |
| US5-1 coverage | `stillsMatchTheCPUCoverage` |
| US5-2 omission | `everyKindIsSeen` |
| US5-3 failure draws nothing partial | `failureDrawsNothingPartial` |

| Edge case (code used in the tasks) | Test |
|---|---|
| E1 One seed, no ice beside it: no `arms` part | `armsJoinTheNeighbours`, `everyTickCompilesOnTierThree` |
| E2 A target that fills the mould (sf-058) | `levelPartsShowTheLevel`, `everyCurriculumLevelCompiles` |
| E3 A cell that thaws and freezes again | `spireHeightIsTheAge`, `counterexamples` |
| E4 An edit that leaves the last frame as it was | `witnessEditsChangeOnlyTheirParts` |
| E5 Missing and too much at once | `counterexamples` |
| E6 The largest mould (`r03-g24-wide`) | the scene lines of `probe-r2`; `rulesBoundFitsEveryTier` |
| E7 A certified-impossible level | `impossibleLevelStaysPhysical` |
| E8 Not a board, or a tick or tier out of range | `refusals`, `refusalPopulation` |
| E9 A memory warning or a lost GL context | `releaseAndRebuild` |

| Lift | Source | Test suite | Used by |
|---|---|---|---|
| L1 stamped assembly | T-006 | `CurriculumBandAssemblyTests` | both compilers (T-008) |
| L2 facet and cell images | T-006 | `HexSymmetryTests` | both compilers |
| L3 place check | T-006 | `CurriculumLiftTests` | both curricula |
| L4 fewest-left repair | T-006 | `CurriculumLiftTests` | both compilers |
| L5 `HexLayout` | T-007 | `HexLayoutTests` | T-018; R03-G25-04 |
| L6 `nearest` | T-007 | `ProjectedCoverageTests` | T-016; R03-G25-04 |

## Corrected at tasks, 2026-12-27

The lead accepted K1 … K10 of the tasks step; plan.md §Rulings lists them. They stand in the tasks above: K1 in §One
VisualCore change at a time, K2 in T-009 and T-042, K3 in T-009, K4 in §Dependencies, K5 to K7 in T-001 and T-010, K8 in
T-002, K9 in T-012 and T-030, K10 in the names of T-011. Citing script-test records (T-044) is plan R5.

## Run-check rows

The argvs of plan.md with its short forms written out. In a table cell `\|` is a plain `|`; quotes are for the shell.

| Row | Name | Task | Argv |
|---|---|---|---|
| 1 | `api-before` | T-001 | `python3 scripts/check_public_api.py` |
| 2 | `documented-decls-before` | T-001 | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/SnowflakeFoundry --baseline .build/r03g2404-sf-api-before.txt --update` |
| 3 | `lift-names` | T-001 | `git grep --no-index -L -F -e 'func facetIndex' -e 'func images(of' -e 'stamped:' -e 'func standsInPlace' -e 'static func locked' -e 'enum HexLayout' -e 'func nearest(_ meshes' -- Packages/VisualCore/Sources/VisualCoreMath/HexSymmetry.swift Packages/VisualCore/Sources/VisualCoreSimulation/CurriculumBandAssembly.swift Packages/VisualCore/Sources/VisualCoreSimulation/CurriculumStore.swift Packages/VisualCore/Sources/VisualCoreSimulation/CurriculumRepair.swift Packages/VisualCore/Sources/VisualCoreScenes/ProjectedCoverage.swift Packages/VisualCore/Sources/VisualCoreScenes/LatticeLayout.swift` |
| 4 | `lift-tests` | T-009 | `timeout 540 swift test --package-path Packages/VisualCore --filter 'HexSymmetryTests\|CurriculumBandAssemblyTests\|CurriculumLiftTests\|HexLayoutTests\|ProjectedCoverageTests'` |
| 5 | `host-core` | T-009 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter SnowflakeFoundryCoreTests` |
| 6 | `host-core-gl` | T-009 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter GeodeLocksmithCoreTests` |
| 7 | `core-tests-unchanged` | T-009 | `git diff --exit-code --stat <base> -- Packages/ExperiencesRound03/SnowflakeFoundry/CoreTests Packages/ExperiencesRound03/GeodeLocksmith/CoreTests Packages/ExperiencesRound03/SnowflakeFoundry/Core/Resources Packages/ExperiencesRound03/GeodeLocksmith/Core/Resources` |
| 8 | `api-after` | T-010 | `python3 scripts/check_public_api.py` |
| 8b | `documented-decls-gl` | T-010 | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/GeodeLocksmith --baseline .build/r03g2404-gl-api-before.txt` |
| 9 | `api-delta` | T-010 | `git diff --numstat <base> -- docs/api/visualcore-public-api.txt` |
| 10 | `host-visualcore-scenes` | T-009 | `timeout 540 swift test --package-path Packages/VisualCore --filter VisualCoreScenesTests` |
| 11 | `reference-1` | T-011 | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` |
| 12 | `clone-equal-vc` | T-011 | `git diff --no-index --exit-code --stat Packages/VisualCore/Sources <clone>/Packages/VisualCore/Sources` |
| 13 | `clone-equal-vcr` | T-011 | `git diff --no-index --exit-code --stat Packages/VisualCoreRendering/Sources <clone>/Packages/VisualCoreRendering/Sources` |
| 14 | `reference-2-x` | T-011 | `python3 <clone>/scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` |
| 15 | `probe` | T-013 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter SnowflakeFoundrySceneProbeTests` |
| 16 | `host-scene` | T-033 | `env VC_FULL_SWEEP=1 timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter SnowflakeFoundrySceneTests --skip SnowflakeFoundryScenePinSetTests` |
| 17 | `host-scene-a2` | T-034 | `env VC_FULL_SWEEP=1 timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter SnowflakeFoundrySceneTests --skip SnowflakeFoundryScenePinSetTests` |
| 18 | `host-scene-r2` | T-034 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter SnowflakeFoundrySceneTests` |
| 19 | `pin-set` | T-034 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter SnowflakeFoundryScenePinSetTests` |
| 20 | `probe-r2` | T-035 | `env VC_FULL_SWEEP=1 timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter SnowflakeFoundrySceneProbeTests` |
| 21 | `no-copy` | T-035 | `git grep --no-index -L -F -e 'sin(' -e 'cos(' -e 'try!' -e 'squareRoot' -e 'func neighbours' -- Packages/ExperiencesRound03/SnowflakeFoundry/Scene/SnowflakeFoundryScene.swift Packages/ExperiencesRound03/SnowflakeFoundry/Scene/SnowflakeFoundrySceneCompiler.swift Packages/ExperiencesRound03/SnowflakeFoundry/Scene/SnowflakeFoundrySceneCache.swift` |
| 22 | `build-experience` | T-036 | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` |
| 23 | `documented-decls` | T-041 | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/SnowflakeFoundry --baseline .build/r03g2404-sf-api.txt --update` |
| 24 | `ci-mirror-h` | T-037 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'AuroraGeode\|SnowflakeFoundry'` |
| 25 | `ci-mirror-a` | T-037 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'BesselFountain\|GradientLocksmith\|ColorAlchemySpires\|HarmonicArchipelago\|PhotonOrchard\|GeodeLocksmith'` |
| 26 | `sim-27` | T-039 | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing SnowflakeFoundrySceneTests SnowflakeFoundryExperienceTests --result-name r03g2404-sim-27` |
| 27 | `stills-27` | T-040 | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing SnowflakeFoundryExperienceTests/SnowflakeFoundryStillTests --result-name r03g2404-stills-27` |
| 28 | `stills-copy-equal-27` | T-040 | `python3 scripts/compare_stills.py --a docs/apps/snowflake-foundry/stills/ios27 --b <export>/docs/apps/snowflake-foundry/stills/ios27 --limit 0` |
| 29 | `type-check-scan` | T-042 | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` |
| 30 | `type-check-scan-vc` | T-009 | `timeout 540 swift build --package-path Packages/VisualCore --build-tests --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` |
| 31 | `release-build` | T-038 | `timeout 540 swift build -c release --package-path Packages/ExperiencesRound03 --target SnowflakeFoundryScene` |
| 32 | `compile-time` | T-042 | `timeout 540 swift test -c release -Xswiftc -DVISUALCORE_AUTOMATION --package-path Packages/ExperiencesRound03 --no-parallel --filter 'SnowflakeFoundryScene(Probe)?Tests.(probeCompileTimeOfTheLargestLevel\|recordsDigestOfTheCurriculum)'` |
| 33 | `sf-in-one-group` | T-037 | `git grep -n -E -e "filter: '.*SnowflakeFoundry" -- .github/workflows/ci.yml` |
| 34 | `docs` | T-043 | `python3 scripts/validate_docs.py` |
| 35 | `autocreator` | T-043 | `python3 scripts/validate_autocreator.py` |
| 36 | `script-tests-a` | T-044 | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` |
| 37 | `script-tests-b` | T-044 | `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'` |
| 38 | `script-tests-c` | T-044 | `python3 scripts/test_scripts.py -k 'tool_tests_*'` |
| 39 | `ci-read` | T-045 | `gh run list --workflow ci.yml --branch main --limit 3` |
| 40 | `catalog` | T-048 | `python3 scripts/build_catalog.py --check` |
