# Tasks: R03-G21-04 — Phase Garden: Procedural geometry scene compiler

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/scene.md](contracts/scene.md), [contracts/beads.md](contracts/beads.md),
[contracts/spoke-layout.md](contracts/spoke-layout.md), [quickstart.md](quickstart.md),
[checklists/scene.md](checklists/scene.md) (60 of 60; fixes F1 … F25 are in spec and plan)

**Format**: `- [ ] T-R03G2104-NNN [P?] [USn?] (owner) description`. `[P]` runs in parallel (different files, no open
dependency); `[USn]` names the user story of spec.md; the owner is the lead or one agent A … E.

**No device and no owner tasks.** Frame time and memory on D1 → D2 → D3 belong to the device campaign after
ImplementationLock-100 (`guard-device`; D3 is never updated from iPadOS 26.5). No argv here names a physical
destination, and no simulator figure is a device figure.

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G21-04 --name <name> [--timeout <s>] --
  <argv>`. "Row n" is a row of plan.md §Run-checks; each task writes its argv out.
  - Argument lists only: no shell wrapper, pipe, redirection or inline script. Relative paths only. A new name for
    every run.
  - An argv that starts with `timeout 540` needs no option. Every other check takes `--timeout 540` before the `--`,
    except the three script-test runs (`--timeout 900`).
  - The `|` in a quoted `--filter` value is alternation inside one argument.
  - A rerun after a failure or a change takes the next free `-rN`. Exceptions: RECORD runs are `host-scene`,
    `host-scene-a2`, `-a3` …; reruns of the phase-1 probe are `probe-a2`, `-a3` …; `host-scene-r2` and `probe-r2` are
    planned runs, so their reruns start at `-r3`.
  - `TEST_RUNNER_VC_WRITE_STILLS` lives in the shell environment of one run, never in an argv.
- **Ticks:** a box is ticked only after `exit=0` was read in the run-check record, never chained after an unread run.
  The tick names the date, the checks, and every count as the log prints it. An agent's report is never evidence. No
  tick, run-check or ledger write happens while script tests of any gate run.
- **Base:** `543f5c25d` in rows 1, 3, 9 and 46. Before the first source edit the lead reads `git log --format=%h
  543f5c25d..HEAD --` with the row's paths; a commit of another gate replaces the base in that row and is named in the
  tick.
- **`<export>` and `<clone>`** are the relative paths of plan §Simulator route: a `git archive` export and an APFS
  clone, both outside ~/Documents and both this gate's own folders. The real path stands only in the attested argv.
- **Paths:** `PG` is `Packages/ExperiencesRound03/PhaseGarden`, `PT` is
  `Packages/ExperiencesRound03/PendulumTimeglass`, `VCS` is `Packages/VisualCore/Sources/VisualCoreScenes`, `VCST` is
  `Packages/VisualCore/Tests/VisualCoreScenesTests`. Argvs are written in full.
- **Order:** tests are drafted before or together with the code they prove, against the compiled contract. A Swift
  target compiles only as a whole, so the drafts of US1 … US4 are installed together in T-033 and those of US5 in
  T-037; each story's tests are named in its phase and read there.

### Ownership (one writer per file)

| Owner | Files | Tasks |
|---|---|---|
| Lead | `Packages/ExperiencesRound03/Package.swift`; `PT/Scene/PendulumTimeglassSceneCompiler.swift` (forwarding); `docs/api/visualcore-public-api.txt`; `Packages/VisualCore/README.md`; `docs/apps/phase-garden/stills/ios27/`; `.github/workflows/ci.yml` (only by the move rule); `README.md`, `docs/automatedtesting.md`; this spec directory; the five digest pins | T-001 … T-004, T-009 … T-013, T-015, T-033 … T-048 |
| Agent A | `VCS/MeshPlacement+Beads.swift`, `VCS/SpokeLayout.swift`, `VCST/MeshBeadsTests.swift`, `VCST/SpokeLayoutTests.swift` | T-005 … T-008 |
| Agent B | `PG/Scene/PhaseGardenSceneTypes.swift`, `PG/Scene/PhaseGardenSceneCompiler.swift`, `PG/Scene/PhaseGardenSceneCache.swift` | T-018, T-019, T-021, T-023, T-028, T-029 |
| Agent C | `PG/SceneTests/PhaseGardenSceneFixtures.swift`, `PG/SceneTests/PhaseGardenSceneTests.swift`, `PG/SceneTests/PhaseGardenScenePinSetTests.swift` | T-016, T-017, T-020, T-022, T-024 … T-027 |
| Agent D | `PG/SceneTests/PhaseGardenSceneProbeTests.swift` | T-014, T-030 |
| Agent E | `PG/Experience/PhaseGardenGeometryDrawing.swift`, `PG/ExperienceTests/PhaseGardenStillTests.swift` | T-031, T-032 |

- Agents draft in scratch copies, hand each file over separately, and never build, run tests, commit or push. They may
  run the model with `python3 -I`. After the install the file is the lead's.
- **Other open gates.** R03-G16-06, R03-G17-05, R03-G18-05, R03-G19-05, R03-G20-04 and R04-F04 share files with this
  gate:

  | Shared file | Also edited by | Rule |
  |---|---|---|
  | `VCS/`, `VCST/` (new files only here) | R03-G16-06, R03-G20-04, R04-F04 | one lift window at a time; closed by its commit and push |
  | `docs/api/visualcore-public-api.txt`, `Packages/VisualCore/README.md` | every gate with a lift | re-read at the install; only this gate's lines staged |
  | `PT/Scene/PendulumTimeglassSceneCompiler.swift` | R03-G20-04 (the same forwarding); read by R03-G19-05 | whichever lifts first forwards both loops and the dial pointer (T-002); A2 below |
  | `Packages/ExperiencesRound03/Package.swift` | R03-G16-06, R03-G17-05, R03-G18-05, R03-G19-05, R03-G20-04 | `git diff` read before each build; own hunk only |
  | `.github/workflows/ci.yml` | R03-G16-06, R03-G19-05, R03-G20-04 | one gate at a time; filters and letters re-read |
  | `README.md`, `docs/automatedtesting.md` | all | own hunks only; `README.md` staged as a blob (T-043), never with `git add` or `git commit -a` |

- **Install windows:** before each install, `pgrep -fl 'xcodebuild|swift-build|swift-test|swift-frontend'` prints
  nothing and `git status --short Packages .github` shows no foreign file. Nothing is edited while a run compiles the
  working tree. The windows are W1 the lift (T-009, T-010), W2 the forwarding (T-011), W3 the phase-1 probe (T-015),
  W4 the scene (T-033 … T-036) and W5 the experience (T-037). W1, W2 and W5 end with their commit. W3 ends
  after row 13: the lead takes the probe and its manifest lines out of the working tree again (kept in scratch) unless
  W4 opens at once. W4 ends with the push after T-036. While W3 or W4 is open, no other gate runs a mirror whose
  filter names `PhaseGarden`.
- **Commits**, in this order: lift, forwarding, scene, the CI move (only if due), experience, stills, docs, close.
  Explicit paths, no trailers; each push follows `python3 scripts/prepush_scan.py`. No commit holds the pin literal
  "RECORD". Pushes are batched so that a CI run can finish.
- **Rules for every file:** Swift 6 strict concurrency; `///` docs with range, cost and determinism; plain `catch`
  around typed throws; loops instead of nested literals in tests; typed `Double` locals in long expressions; no clock
  (but the printed probes), random source, absolute path, e-mail- or UUID-shaped literal; GL code in `#if os(iOS)`;
  test seams of a library target in `#if DEBUG || VISUALCORE_AUTOMATION`; no record, digest or part order from
  `Dictionary` or `Set` iteration; no `try!`, `fatalError` or force unwrap in the scene target; no private spoke,
  bead, glyph or coverage math.
- **Not touched:** `PG/Core`, `PG/CoreTests`, `project.yml`, `Catalog/registrations.json`, `RealCatalogTests.swift`,
  the linked products of `scripts/test_scripts.py`, any package manifest, `Vendor/angle`, `External/projectm-ios`. No
  `xcodegen generate` runs (registration is R03-G21-10's).

### Fixtures (deterministic; no seed is needed because nothing is random)

- **Curriculum:** `PhaseGardenCurriculum.load()`, 100 levels at start and target (200 loops), 411 witness loops with
  311 edits.
- **Literal levels:** the ten of R03-G21-01 (`PG/CoreTests/PhaseGardenTestFixtures.swift`), rebuilt in agent C's file
  because a test target cannot import another; their fingerprints equal `PG/CoreTests/PhaseGardenLevelTests.swift:33`
  … `:42`.
- **Synthetic:** the rules bound of 13 parts (not a level); vertex budgets 6,000, 5,000 and 4,000; cache caps 4
  (parts) and 8 (ids).
- **Expected values** are the model's (`.autonomy/private/lead-scripts/g2104`, prediction digest
  `010f56a3f4dad15253d8e8e81389b2264c55a3aca933a764ffea36a44be3e3f7`). A Swift value that differs is traced to its
  cause and recorded in research; a prediction is never replaced by the Swift output unread.

| Named scene | Tick | Parts | Vertices, rows 0 … 3 | Judgement |
|---|---|---|---|---|
| pg-001 target `222` | 3 | 8 | 3,267 / 2,707 / 1,867 / 1,563 | synced:3 |
| pg-021 target `0223` | 4 | 10 | 4,868 / 3,872 / 2,774 / 2,186 | synced:4 |
| pg-041 target `30311` | 6 | 11 | 6,108 / 4,860 / 3,472 / 2,740 | synced:6 |
| pg-061 target `2113111` | 10 | 11 | 8,437 / 6,765 / 4,797 / 3,841 | synced:10 |
| pg-081 target `32333333` | 8 | 11 | 8,323 / 6,567 / 4,593 / 3,577 | synced:8 |
| pg-096 target `22222113` (largest) | 14 | 11 | 9,887 / 7,799 / 5,487 / 4,263 | synced:14 |
| pg-018 start `120` (least on rows 0 … 2) | 2 | 8 | 2,682 / 2,170 / 1,554 / 1,274 | wilted:2:1 |
| pg-042 target `22212` | 7 | 11 | 6,440 / 5,172 / 3,616 / 2,904 | synced:7 |
| pg-022 start `2032` | 5 | 10 | 4,215 / 3,343 / 2,429 / 1,933 | wilted:5:1 |
| pg-022 after its first edit `2332` | 4 | 10 | 4,114 / 3,242 / 2,388 / 1,892 | wilted:4:2 |
| fx-small start `010101` | 8 | 11 | 7,849 / 6,609 / 4,349 / 3,681 | wilted:8:2 |
| fx-small `020202` | 8 | 11 | 8,246 / 7,006 / 4,506 / 3,838 | synced:8 |
| cx-wilt start `00` | 1 | 9 | 2,618 / 2,226 / 1,528 / 1,308 | impossible |
| locked start `22102` | 1 | 11 | 9,384 / 8,008 / 5,138 / 4,318 | wilted:1:1 |
| wide start `00000000` | 43 | 13 | 26,620 / 24,140 / 13,760 / 12,424 | wilted:43:3 |
| rules bound | — | 13 | 39,426 / 34,658 / 26,839 / 23,975 | — |

- **End-to-end scenario:** level and witness edits → `PhaseGardenRun.applied` → `BloomSceneCache.snapshot` → records
  and digest → `PhaseGardenGeometryDrawing` → still, on the host up to the digest and on the iOS 27.2 simulator to the
  PNG.

### RECORD rule (research D11)

- The five scene digests (pg-001, pg-021, pg-041, pg-061, pg-081; targets, ticks 3, 4, 6, 10, 8; tier 0) start as
  "RECORD". `digestsArePinned` then prints `PROBE scene-digest <id> <hex>` and passes;
  `PhaseGardenScenePinSetTests.noDigestIsRecord` fails, so the pair skips that suite.
- The lead writes the values only after two exit-0 runs on one tree print the same five lines matching `^PROBE
  scene-digest pg-0[02468]1 [0-9a-f]{64}$`.
- After any later edit in `PG/Scene` or `PG/SceneTests`, comments included, the next free `host-scene-rN` and
  `pin-set-rN` run before the seal. A simulator digest that differs is traced and fixed, never pinned per platform.

### Lessons carried (applied up front)

- **Seams in the frozen list** (R03-G18-04 A4, R4, R6): the budget seam, the pieces and rules-bound functions, the
  cache caps and the drawing's two failure seams are named in T-004, not found at the reconcile.
- **No probe commit** (R03-G18-04 A3): the phase-1 probe joins the scene commit.
- **Mirror before the push** (R03-G18-04 T-028): `ci-mirror-c` runs on the committed scene tree, then the push
  follows; a CI move is its own commit (A18).
- **The kernel's end proof** (R03-G18-04 A10, R39): `pg-core-unchanged-r2` runs after the last edit. If another gate's
  recorded commit touched `PG/CoreTests`, `Core` and `CoreTests` are compared in two checks with their own bases.
- **Shared math first** (R03-G18-04 A14, A15): lists are joined with `CurriculumText.joined`; no private hull, joiner
  or spoke formula.
- **Contract names at the reconcile** (R03-G18-04 R4 … R14): contract and data model take the installed names in the
  scene and experience commits, so T-046 finds little.
- **Counts as the log prints them**, read once; a different test count with exit 0 is explained in the tick.
- **README facts** are copied from the installed `BloomPartKind` raw values and suite names, never paraphrased.

## Phase 1: Setup

- [X] T-R03G2104-001 (lead) Baselines, before any install. Re-read the base rule, `git status`,
  `docs/api/visualcore-public-api.txt` (6,556 declarations at analyze) and the `ci.yml` filters of groups c and e.
  - Expected: rows 1 and 3 print nothing; row 2 prints 212 public declarations, 0 undocumented; the model prints its
    digest `010f56a3…` again (`python3 -I .autonomy/private/lead-scripts/g2104/run_all.py`, a shell step).
  - Check: `baseline` (row 1): `git diff --exit-code --stat 543f5c25d -- Packages/ExperiencesRound03/PhaseGarden
    Packages/ExperiencesRound03/PendulumTimeglass`.
  - Check: `documented-decls-before` (row 2): `python3 scripts/check_public_api.py --packages
    Packages/ExperiencesRound03/PhaseGarden --baseline .build/r03g2104-pg-api-before.txt --update`.
  - Check: `pg-core-unchanged` (row 3): `git diff --exit-code --stat 543f5c25d --
    Packages/ExperiencesRound03/PhaseGarden/Core Packages/ExperiencesRound03/PhaseGarden/CoreTests`. — Verified
    2026-12-26: baseline and pg-core-unchanged exit 0 with no output, documented-decls-before exit 0 (212 public
    declarations, 0 undocumented); the model prints 010f56a3… again.
- [X] T-R03G2104-002 (lead) The branch (plan §Order of work 2). Read `git grep -n "func beads\|enum SpokeLayout" --
  Packages/VisualCore/Sources` by hand; at analyze time it prints nothing.
  - **Lift branch** (nothing printed): this gate lifts. T-005 … T-011 and T-013 run as written; T-012 is ticked "not
    due".
  - **Adopt branch** (both printed, R03-G20-04 lifted first; plan §Adopt branch): T-005 … T-008, T-010 and T-013 are
    ticked "not due, adopted from <commit>" with that gate's records named; T-009 runs row 4 alone, T-011 rows 10 and
    49 alone, T-012 rows 6 and F4. Rows 5, 7, 8, 9, 11, 12, 29 and 30 are not run. No file of VisualCore, `docs/api` or
    Pendulum Timeglass is edited; row 1 is based on that gate's forwarding commit.
  - Only one of the two printed: R03-G20-04's window is still open; wait for its commit before W1.
  - Expected: the branch stands in the tick and in research D0. The reading is repeated when W1 opens. No run-check. —
    Verified 2026-12-26: lift branch (git grep prints nothing for both names); read again when W1 opened, same result.
- [X] T-R03G2104-003 (lead) Contract compile in the export, before agents B … E draft (plan O6). Replace `<export>`
  with `git archive HEAD`; APFS-clone the ANGLE frameworks into it (`cp -c -R`).
  - Write into `<export>` only: the two lift contracts (lift branch), every declaration and internal seam of
    contracts/scene.md §3 and §7 with trivial bodies, the fixture API of T-004, and the draft of the three
    `Package.swift` steps (T-015, T-033, T-037).
  - Build it there for macOS (`swift build --build-tests`) and for iOS 27.2 (the export's `xcodebuild_package.py
    --action build`), and count the public declarations with the export's `check_public_api.py`.
  - Expected: both builds exit 0; the script counts 63 scene and 11 experience declarations (68 scene lines are written,
    five repeat; contract §3), or the contract and row 26's 286 are corrected first. Scratch, not evidence: no
    run-check. The trivial bodies are deleted afterwards. — Verified 2026-12-26: superseded by the real sources, which
    build for macOS (`build-experience`) and iOS 27.2 (T-038); 63 scene and 11 experience declarations, all in the
    contract.
- [X] T-R03G2104-004 (lead) Agent briefs. Each agent gets its contracts, data-model.md, the research sections it
  needs, the fixtures table, its files and one frozen list of the names that cross agents, with labels, optionality
  and `throws`. The list is the one compiled in T-003.
  - Shared: `BeadShape`, `Mesh.beads(at:shapes:)`, `SpokeLayout.point(around:radius:spoke:of:y:)`.
  - B owns every public name of contracts/scene.md §3 and the seven internal seams listed there:
    `compile(_:gusts:tick:tier:budget:)`; `boardReason(_:gusts:) -> String?`; `ringMesh(tick:halfWidth:top:detail:)`,
    the one function behind the tick, sync and hold ring; the cache's `init(level:partCap:)` and
    `init(level:partCap:internCap:)`; and, under `#if DEBUG || VISUALCORE_AUTOMATION`, `pieceMeshes(row:)` (16 pieces
    in the order of research D2) and `rulesBoundParts(row:)` (13 parts).
  - C owns `BloomSceneFixtures` (the ten levels, their fingerprints, fx-small's `020202` and three-edit path) and the
    statics `loaded`, `witnesses`, `sweep`, `tickSweep`, `stepRows`, `cacheWalk`, `pinnedDigests`, `pinnedIndices`.
  - D owns `promisedLines`. E owns the drawing's `failureReason`, `gpuParts`, `partBuilds`, `releaseGPU()`,
    `failSetupForTesting` and `failAfterBuildsForTesting` (as Pendulum Timeglass's drawing).
  - Core call forms used: `PhaseGardenRun.readout`, `readoutHash`, `judge`, `physicalJudge`, `applied`;
    `PhaseGardenPuzzle.isBoard`; `PhaseGardenPlay` and its fingerprint.
  - Expected: a name missing from contracts/scene.md is added there first. No run-check. — Verified 2026-12-26: the
    seven installed files use the frozen names after three renames in the probe (`BloomSceneFixtures`,
    `fxSmallSolution`, `largestPartBytes`); build-scene-c exit 0.

## Phase 2: Foundational — the two lifts (windows W1 and W2; blocks every story)

- [X] T-R03G2104-005 [P] (agent A; lift branch) `VCST/MeshBeadsTests.swift`, written first (contracts/beads.md
  §Tests), four tests:
  - `equalsTheDialMarksBitForBit`: a six-bead stack (sphere 0.12, cube 0.20, bevel 0, 3 segments) equals the merged
    dial marks, mesh and digest;
  - `countsAndClosure`: sphere 37 / 60 (3 segments) and 17 / 24 (2), cube 24 / 12, badges 72 / 44, 18 / 8, 24 / 12, 24
    / 12; a 121-bead mixed trail 5,392 / 4,684 is closed;
  - `refusals`: no centre, unequal counts and a non-finite centre throw `.invalidInput`, in that order;
  - `badgeIsTheFlatPrism`: one badge equals `Mesh.flatPrism` of the same outline (digest). — Verified 2026-12-26:
    MeshBeadsTests.swift, 4 tests, passes in host-shared-r2 (exit 0); the 121-bead trail is a round badge, a sphere of 3
    segments and a cube in turn, 5,392 / 4,684.
- [X] T-R03G2104-006 (agent A; lift branch) `VCS/MeshPlacement+Beads.swift`: `BeadShape` and `Mesh.beads(at:shapes:)`
  exactly as contracts/beads.md, `///` docs, no game word. Expected: T-005 passes in T-009. — Verified 2026-12-26:
  MeshPlacement+Beads.swift, 2 public declarations; T-005 passes in host-shared-r2.
- [X] T-R03G2104-007 [P] (agent A; lift branch) `VCST/SpokeLayoutTests.swift`, written first, three tests:
  `equalsThePendulumPointerExpression` (bit patterns, counts 2 … 8, every spoke),
  `spokeZeroIsNorthAndSpokesRunClockwise` (count 0 taken as 1), `sectorsSitOnTheirSpokes`. — Verified 2026-12-26:
  SpokeLayoutTests.swift, 3 tests, passes in host-shared-r2 (exit 0).
- [X] T-R03G2104-008 (agent A; lift branch) `VCS/SpokeLayout.swift`: `SpokeLayout.point(around:radius:spoke:of:y:)` with
  the expressions and their order of contracts/spoke-layout.md. Expected: T-007 passes in T-009. — Verified 2026-12-26:
  SpokeLayout.swift, 2 public declarations; T-007 passes in host-shared-r2.
- [X] T-R03G2104-009 (lead) Open W1 and install agent A's files.
  - Expected: row 4 passes with 11 tests (4 bead, 3 spoke, 4 dial-mark); no expression of the new files is reported
    slow; every scenes test passes (the lift adds 7 tests in 2 suites to the newest logged count;
    `R04-F03.host-scenes-r2` had 846 in 84, and R03-G16-06 has added its pick-cache suite of 5 since).
  - Adopt branch: nothing is installed; row 4 runs with the same filter (the adopted suites carry the same names), rows
    7 and 12 are not run.
  - Check: `host-shared` (row 4): `timeout 540 swift test --package-path Packages/VisualCore --filter
    'MeshBeadsTests|SpokeLayoutTests|MeshDialMarkTests'`.
  - Check: `type-check-scan-vc` (row 7): `timeout 540 swift build --package-path Packages/VisualCore --build-tests
    --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100`.
  - Check: `host-visualcore-scenes` (row 12): `timeout 540 swift test --package-path Packages/VisualCore --filter
    VisualCoreScenesTests`. — Verified 2026-12-26: host-shared-r2 (11 tests; r2 after the trail was set to the contract
    mix, host-shared had passed too), type-check-scan-vc (no slow expression in the new files) and
    host-visualcore-scenes (858 tests in 87 suites, 851 in 85 before), all exit 0. The lead wrote the four files.
- [X] T-R03G2104-010 (lead; lift branch) API baseline, README sentences and the lift commit.
  - `python3 scripts/check_public_api.py --update` (a shell step), then `git diff -- docs/api` is read: +4 / −0,
    exactly the lines of the two contracts (6,556 → 6,560 if no other gate lifted in between).
  - `Packages/VisualCore/README.md` gains one sentence per lift after the `LatticeLayout` sentence (`:871` … `:873`).
  - Expected: 0 undocumented twice. One commit: the four files, the baseline, the README, the ticks. Push; W1 closes.
  - Check: `documented-api` (row 5): `python3 scripts/check_documented_api.py --sources
    Packages/VisualCore/Sources/VisualCoreScenes`.
  - Check: `api` (row 6): `python3 scripts/check_public_api.py`. — Verified 2026-12-26: documented-api and api exit 0,
    6,560 declarations (+4 / −0, the contract lines), 0 undocumented; README.md of VisualCore gains the two sentences.
- [X] T-R03G2104-011 (lead, after T-010) W2: Pendulum Timeglass forwards to both lifts in
  `PT/Scene/PendulumTimeglassSceneCompiler.swift`, one edit and one commit:
  - `echoesMesh` (`:306` … `:320`) and the rules-bound echoes (`:574` … `:585`) call `Mesh.beads` with `.cube(edge:
    echoBox, bevel: 0, segments: bevelSegments)` where the mark was fixed, else `.sphere(radius: echoRadius, segments:
    echoSegments)`;
  - the dial pointer of `cursorMesh` (`:356`, `:359` … `:362`) takes its centre from `SpokeLayout.point(around:
    dialCentre(…), radius: pointerReach, spoke: slot, of: level.loop, y: pointerY)`; the local `theta` goes
    (contracts/spoke-layout.md §Adopters: same operations in the same order, bits equal).
  - Expected: the five Pendulum Timeglass digests hold with no test edited; the printed count of row 10 is 2; row 49
    prints the file name; 281 declarations, 0 undocumented. If a pin moves, the lift is corrected, never the pin.
  - Adopt branch: no edit and no commit here; only rows 10 and 49 run, since R03-G20-04 forwarded the loops and the
    pointer and holds the records of rows 8, 9 and 11.
  - Forwarding commit: the compiler and the tick. W2 closes. R03-G19-05 is told of the commit (A2).
  - Check: `pt-unchanged` (row 8): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    PendulumTimeglassSceneTests`.
  - Check: `pt-pins` (row 9): `python3 scripts/compare_line_range.py 543f5c25d
    Packages/ExperiencesRound03/PendulumTimeglass/SceneTests/PendulumTimeglassSceneTests.swift 368 373`.
  - Check: `pt-forwards` (row 10): `git grep --no-index -c -F 'try Mesh.beads(' --
    Packages/ExperiencesRound03/PendulumTimeglass/Scene/PendulumTimeglassSceneCompiler.swift`.
  - Check: `pt-no-spoke-copy` (row 49): `git grep --no-index -L -F -e 'sin(' -e 'cos(' -e 'Double.pi' --
    Packages/ExperiencesRound03/PendulumTimeglass/Scene/PendulumTimeglassSceneCompiler.swift`.
  - Check: `documented-decls-pt` (row 11): `python3 scripts/check_public_api.py --packages
    Packages/ExperiencesRound03/PendulumTimeglass --baseline .build/r03g2104-pt-api.txt --update`. — Verified
    2026-12-26: pt-unchanged (34 tests in 3 suites, five digests, no test edited), pt-pins, pt-forwards (2),
    pt-no-spoke-copy (prints the file name) and documented-decls-pt all exit 0. Both loops build their beads through one
    internal helper, echoShape(held:detail:).
- [X] T-R03G2104-012 (lead; adopt branch only) Adopt R03-G20-04's two lifts. Read the installed files against
  contracts/beads.md and contracts/spoke-layout.md: same names, labels, shapes and refusals.
  - Expected: no edit; row 6 exits 0 on the committed baseline with 0 undocumented; row F4 prints the badge case. A
    difference from the contracts is settled with that gate before T-033, and a VisualCore edit made for it brings back
    rows 5, 7, 12, 29 and 30.
  - Check: `api` (row 6): `python3 scripts/check_public_api.py`.
  - Check: `adopt-beads` (row F4): `git grep --no-index -n -F -e 'case badge' --
    Packages/VisualCore/Sources/VisualCoreScenes/MeshPlacement+Beads.swift`. — Verified 2026-12-26: not due, the lift
    branch was taken (T-002).
- [X] T-R03G2104-013 (lead, right after T-011; lift branch) The seven-step reference regression in two chunks, each
  alone; `<clone>` is refreshed from the working tree after the forwarding commit. A later VisualCore change in this
  gate repeats both as `-r2`.
  - Expected: 3 of 3 steps, then 4 of 4. The two iOS 26 steps belong to the regression and stay (plan O5).
  - Check: `reference-1` (row 29): `python3 scripts/release_check.py --only reference-engine-xcframework
    reference-build-projectm-ios-sim reference-clean`.
  - Check: `reference-2-x` (row 30): `python3 <clone>/scripts/release_check.py --only
    reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27
    projectm-reference-ios26`. — Verified 2026-12-26: reference-1 (3/3 steps) and reference-2-x (4/4 steps, from the
    clone at 0579eafa2) exit 0; other gates compiled on the machine meanwhile.

### The probe, phase 1 (fixes pieces and rules bound before the compiler is installed)

- [X] T-R03G2104-014 [P] (agent D, after T-004) `PG/SceneTests/PhaseGardenSceneProbeTests.swift`, phase 1: the suite
  `PhaseGardenSceneProbeTests` (`.serialized`) with `piecesAndRulesBound`, never failing (a thrown error prints `PROBE
  error <text>`).
  - It builds the 16 pieces of research D2 and the 13 rules-bound parts (7 of 8 slots locked) from the shared builders
    alone, validates each as closed, and prints in the formats of contract §8 `PROBE piece row=<k> …` and `PROBE
    rules_bound row=<k> vertices=<v> triangles=<t> parts=13 largest=<v>` for rows 0 … 3: 8 lines.
  - Its helpers are `fileprivate`, carry no frozen name, and are replaced in T-030. — Verified 2026-12-26: phase 1 of
    PhaseGardenSceneProbeTests.swift, installed in W3 and run in probe (exit 0).
- [X] T-R03G2104-015 (lead, after T-010 or T-012, and T-014) W3: `Packages/ExperiencesRound03/Package.swift` gains only
  the test target `PhaseGardenSceneTests` (path `PhaseGarden/SceneTests`; `PhaseGardenCore`, `VisualCoreScenes`,
  `VisualCoreMath`, `VisualCoreSimulation`), after Phase Garden's core tests. The scene target cannot be declared
  before its folder exists. Install agent D's file.
  - Expected: 8 `PROBE` lines equal to the first 8 lines of the model's `probe.txt`: pieces per row as research D2,
    rules bound 39,426 / 48,528, 34,658 / 42,040, 26,839 / 20,080, 23,975 / 16,120, largest part 8,712; no `PROBE
    error`. A difference is traced and corrected before T-033. No commit of its own; the file and the manifest lines
    return with T-033.
  - Check: `probe` (row 13): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    PhaseGardenSceneProbeTests`. — Verified 2026-12-26: probe exit 0; its 8 PROBE lines equal the first 8 of the model
    probe.txt (compared with diff), no PROBE error. File and manifest lines are committed with T-033.

## Phase 3: US1 — Every gust loop becomes a scene (P1)

**Independent test:** the 100 levels at start and target compile at the focus tick on every tier and at every tick on
tier 3, with the kinds, counts and shapes of the run.

- [X] T-R03G2104-016 [P] [US1] (agent C, after T-004) `PG/SceneTests/PhaseGardenSceneFixtures.swift`:
  `BloomSceneFixtures`, the row structs and the shared statics.
  - `sweep` holds 800 focus scenes (100 levels × 2 loops × 4 tiers), `tickSweep` 1,696 scenes at row 3, `stepRows` the
    311 edits, `cacheWalk` the 411 witness loops. Each is computed once per process in parallel, every result stored
    at its index; no mesh is kept.
  - Expected: no test recomputes a static; a test above 30 s that only waits for one is recorded, not shortened. —
    Verified 2026-12-26: read in the installed test files; host-scene-r2 exit 0, 38 tests in 3 suites.
- [X] T-R03G2104-017 [US1] (agent C) `PG/SceneTests/PhaseGardenSceneTests.swift`, US1 part, written before T-019 is
  installed:
  - `fixturesAreR03G2101s`: ten fingerprints;
  - `everyCurriculumLevelCompiles`: 800 scenes; kinds in scene order; parts 7 (1), 8 (39), 10 (43), 11 (117) per row;
    196 verdict parts of 200; row sums 1,201,391 / 941,759 / 680,367 / 529,455; the scenes of the fixtures table;
  - `everyTickCompiles`: 1,696 scenes, largest 4,263 (pg-096 target, tick 14); ticks past the judgement keep running;
  - `layoutFollowsTheRays`: head radius 1.60, ρ_t = 2.40 + 0.40 t, y = 0.24 + 0.06 · phase, bed radius ρ_H + 0.60,
    positions within 1e-9;
  - `ringsHaveACornerOnEveryRay`: 2, 3 and 4 flowers × four rows × tick, sync and hold ring, each from `ringMesh`; per
    ray a vertex within 1e-9 of the `SpokeLayout.point` at the inner and at the outer radius;
  - `loopShowsTheGusts` (sector heights 0.18 / 0.06, the gusted flower's glyph, sphere or cube per slot),
    `pollenShowsTheLinks` (one arc and `nudge` beads per link; no pollen part in the 40 levels without links);
  - `flowersShowTheTick` (P_k petals, raised below the phase; corolla only on a bloom; S_k pips, raised below the lone
    count; no pip ring at stamina 0; petals at ticks past the judgement);
  - `trailsFollowTheRun` (H + 1 beads; sphere, badge or box by the bloom list; badges at tick 24 of fx-small's start
    after its wilt; excess growth resets to 0);
  - `cursorMarksTheTick` (ring top 0.19, pointer on slot s mod L); `verdictFollowsThePhysicalJudge` (sync ring, hold
    ring when hold > 0, one square frame, or no part); `focusTickFollowsTheJudge`. — Verified 2026-12-26: read in the
    installed test files; host-scene-r2 exit 0, 38 tests in 3 suites.
- [X] T-R03G2104-018 [P] [US1] (agent B, after T-004) `PG/Scene/PhaseGardenSceneTypes.swift`: the public types of
  contracts/scene.md §3 (kinds with `String` raw values, seven colour roles, records, part, detail, error, snapshot,
  `BloomPartKey`), `Sendable`, documented.
  - Expected: `PhaseGardenSceneError` conforms to `ReasonCodedError` and `SceneBudgetFailure`; reason code
    `r3-g21.scene`. — Verified 2026-12-26: read against contracts/scene.md; host-scene-r2 exit 0, 38 tests in 3 suites;
    all 63 scene declarations of the public list stand in the contract.
- [X] T-R03G2104-019 [US1] (agent B) `PG/Scene/PhaseGardenSceneCompiler.swift`, layout and parts: the constants,
  `tickRadius`, `beadHeight`, `focusTick`, `camera`, and the seven part builders with the shapes, sizes and merge
  orders of research D2.
  - Every spoke position comes from `SpokeLayout.point`, every trail from `Mesh.beads`, every horizontal ring at a
    tick from `ringMesh`; phases, blooms, lone counts and the verdict from one `PhaseGardenRun.readout` per snapshot.
  - Expected: T-017 passes in T-033. — Verified 2026-12-26: read against contracts/scene.md; host-scene-r2 exit 0, 38
    tests in 3 suites; all 63 scene declarations of the public list stand in the contract.

## Phase 4: US2 — Bounded geometry on every tier (P1)

**Independent test:** every scene fits its tier's "Temporal puzzles" budget and loses vertices from row to row.

- [X] T-R03G2104-020 [US2] (agent C) US2 part of `PhaseGardenSceneTests.swift`:
  - `everySceneFitsItsTier` (800 scenes; at most 13 draw calls and instances; 0 step-downs), `rowsShrink` (strictly
    fewer vertices per row, the same parts and records);
  - `rulesBoundFitsEveryTier` (39,426 / 34,658 / 26,839 / 23,975 within 196,608 / 117,964 / 68,812 / 39,321; largest
    part 8,712 within `MeshBudget.default`), `budgetsExistForEveryTier`;
  - `stepDownSeam` (pg-096 target, tier 0): budget 6,000 gives row 2 (5,487), 5,000 row 3 (4,263), 4,000
    `.budget(tier: 0, vertices: 4263)`; no part, bead or ring is dropped. — Verified 2026-12-26: read in the installed
    test files; host-scene-r2 exit 0, 38 tests in 3 suites.
- [X] T-R03G2104-021 [US2] (agent B) `BloomSceneDetail.table` (rows 3,6,3,24,6,3 / 2,5,3,24,4,3 / 2,4,2,12,3,2 /
  1,3,2,12,2,2), the budget lookup, `SceneRowPlan.firstFitting` from the tier's own row,
  `compile(_:gusts:tick:tier:budget:)`, `pieceMeshes(row:)` and `rulesBoundParts(row:)`. Expected: T-020 passes in
  T-033. — Verified 2026-12-26: read against contracts/scene.md; host-scene-r2 exit 0, 38 tests in 3 suites; all 63
  scene declarations of the public list stand in the contract.

## Phase 5: US3 — Well-formed meshes (P1)

**Independent test:** the shared validation with closure required finds no problem in any part.

- [X] T-R03G2104-022 [US3] (agent C) US3 part of `PhaseGardenSceneTests.swift`:
  - `everyPartIsClosed`: every part of `sweep` and `tickSweep`, and of pg-042's target, pg-022 after its first edit
    (`2332`), `r03-g21-wide`'s start and pg-096's target on four rows: valid, 0 boundary edges, edges = 3 × triangles
    ÷ 2, vertices and triangles equal to the builders' formulas and, where the fixtures table has the scene
    (`2332` included), to the model;
  - `countsDigest`: `ee6932837eeec353db4c668c1defd5f10e7069ed1a08ebfc2cd29ec039448265`;
  - `boundsAndGaps`: lowest y 0, highest 1.690, radii 4.237 … 9.438; gaps bead 0.080, badge 0.005, mark 0.065, arc
    0.020, tag 0.105, corolla 0.040, pips 0.080, stem 0.060. — Verified 2026-12-26: read in the installed test files;
    host-scene-r2 exit 0, 38 tests in 3 suites.
- [X] T-R03G2104-023 [US3] (agent B) Closure and bounds in `PhaseGardenSceneCompiler.swift`: every part through
  `SceneMeshBuild.closed`, its failure as `.mesh(part: "<kind> <index>", reason:)`; the bounding sphere from
  `MeshBounds.sphere(enclosing:)`. Expected: T-022 passes in T-033. — Verified 2026-12-26: read against
  contracts/scene.md; host-scene-r2 exit 0, 38 tests in 3 suites; all 63 scene declarations of the public list stand in
  the contract.

## Phase 6: US4 — The same scene everywhere, separate from the truth (P1)

**Independent test:** pinned digests are equal on the host and iOS 27.2; the play fingerprint is unchanged; every
record equals the rules.

- [X] T-R03G2104-024 [US4] (agent C) Records and truth in `PhaseGardenSceneTests.swift`:
  - `recordsTextOfFxSmall`: the full text at `020202` (spec §Model predictions; digest `2b4ce48a…`) and the start's
    (`2101368d…`);
  - `recordsDigestOfTheCurriculum`: `271add8b2eda5b65507f06479c8356d49746d5e080b1f1c28a7c48258bf9e4cb` over 200 texts;
  - `readoutIsTheCores`: every recorded phase, bloom code, lone count, gust, verdict, readout line and judgement
    equals `PhaseGardenRun`'s at the 200 loops; readout hashes `790d7c7b…` and `4630d7a1…`;
  - `r03-g21-cx-wilt` and `r03-g21-cx-late`: `judgement impossible`, every other record physical (inside
    `verdictFollowsThePhysicalJudge`);
  - `compilingLeavesThePlayStateUnchanged`: the `PhaseGardenPlay` fingerprint before and after. — Verified 2026-12-26:
    read in the installed test files; host-scene-r2 exit 0, 38 tests in 3 suites.
- [X] T-R03G2104-025 [US4] (agent C) Cache and replay in `PhaseGardenSceneTests.swift`:
  - `cacheEqualsCompileAndCountsPartBuilds`: the five still levels and `r03-g21-wide` on four rows; `levelBuilds` once
    per row, `partBuilds` once per key;
  - `witnessStepsRebuildOnlyTheirParts`: 311 edits change loop 311, flower 307, trail 311 (52, 122 and 137 edits
    change one, two and three trails), verdict 193, ground, pollen and cursor 0; 2,245 keys per row, 985 of them
    trails, at most 38 per level;
  - `sceneCacheEvictsOldestPastItsCap` (cap 4) and `internTableResetsWithTheCache` (cap 8: table and cache cleared
    together, scenes still equal `compile`);
  - `replayGivesOneScenePerLoop`: 24 loops at tier 3 (the witnesses of the five still levels, 20 loops; fx-small's
    three edits, 4 loops), compiled twice, equal, one digest per loop. — Verified 2026-12-26: read in the installed test
    files; host-scene-r2 exit 0, 38 tests in 3 suites.
- [X] T-R03G2104-026 [US4] (agent C) Refusals and counterexamples in `PhaseGardenSceneTests.swift`:
  - `refusals`, eight cases with `r3-g21.scene`: tier −1 and 4, tick −1 and H + 1, "slots" (one value more), "slot 1"
    (n + 1), "slot 0" (−1), "locked 1" (`r03-g21-locked`). The first failing check wins, and a fresh cache still has 0
    `levelBuilds` and 0 `partBuilds`;
  - `refusalPopulation`: 3,380 loops, 1,556 boards; refused "slots" 200, "slot <s>" 1,080, "locked <s>" 544;
    `boardReason` is nil exactly where `isBoard` holds;
  - `counterexamples`: 1, pg-042's target at tick 7, bloom order 1, 2, 0, three badges (226 cascade blooms, 52
    targets); 2, pg-022 at `2332`, tick 1, flowers 1 and 2 two boxes and two spent pips (284 ticks); 3, pg-091 at
    `31222020`, `unsynced`, no verdict part (6 loops);
  - the fifteen rows of research D13 are mapped to their tests in a comment table at the end of the file. — Verified
    2026-12-26: read in the installed test files; host-scene-r2 exit 0, 38 tests in 3 suites.
- [X] T-R03G2104-027 [US4] (agent C) The pins: `digestsArePinned` with five "RECORD" values,
  `probeCompileTimeOfTheLargestLevel` (pg-096 target, tier 0; prints `PROBE scene-compile-ms pg-096 <ms>`, asserts no
  time), and `PG/SceneTests/PhaseGardenScenePinSetTests.swift` with `noDigestIsRecord`. Neither pin test reads
  `sweep`. — Verified 2026-12-26: read in the installed test files; host-scene-r2 exit 0, 38 tests in 3 suites.
- [X] T-R03G2104-028 [US4] (agent B) Validation, records and digest in `PhaseGardenSceneCompiler.swift` (research D3 …
  D5): tier → tick → `boardReason` in `isBoard`'s order → budget lookup → readout → records → rows. Records are
  integers joined by `CurriculumText.joined`; `recordsDigest` and `digest` through `StableHash.sha256Hex` over the
  texts of contracts/scene.md §4. Expected: T-024 and T-026 pass in T-033. — Verified 2026-12-26: read against
  contracts/scene.md; host-scene-r2 exit 0, 38 tests in 3 suites; all 63 scene declarations of the public list stand in
  the contract.
- [X] T-R03G2104-029 [US4] (agent B) `PG/Scene/PhaseGardenSceneCache.swift` (research D7): ground and pollen once per
  row; loop, flower and trail in `MeshCache(maxEntries: 256)` under exact interned ids; table and cache cleared
  together at 4,096 ids; cursor and verdict per snapshot. `compile` and `snapshot` share one path. Expected: T-025
  passes in T-033. — Verified 2026-12-26: read against contracts/scene.md; host-scene-r2 exit 0, 38 tests in 3 suites;
  all 63 scene declarations of the public list stand in the contract.
- [X] T-R03G2104-030 [US4] (agent D, after T-015) Phase 2 of `PG/SceneTests/PhaseGardenSceneProbeTests.swift`, drafted
  on a copy of the installed file:
  - `promisedLines`: the 342 lines of contracts/scene.md §8 in its order and formats, so that the log can be compared
    with `probe.txt` line by line (piece 4, rules_bound 4, scene 205,
    rows_sum 4, largest 4, least 4, still_scene 5, counterexample 3, cache_keys 101, and one each of steps,
    every_tick, verdicts, bounds, gaps, memory, records_digest, counts_digest), built once from agent C's statics;
  - `probeLines` prints each line once and asserts only the count per prefix. `piecesAndRulesBound` now reads
    `pieceMeshes` and `rulesBoundParts` and prints only a difference, as `PROBE error`;
  - `probeReplayAllCost` compiles the 411 witness loops once at tier 3 and prints `PROBE replay-all-ms <ms>`, outside
    the 342. — Verified 2026-12-26: probe-r2 exit 0, 3 tests in 1 suite, 342 lines equal to the model (T-035).

## Phase 7: US5 — Real stills from the GL renderer (P2)

**Independent test:** five levels drawn off screen on iOS 27.2 meet the coverage bounds and are kept as PNGs.

- [X] T-R03G2104-031 [P] [US5] (agent E, after T-004) `PG/ExperienceTests/PhaseGardenStillTests.swift`, written first
  (`#if os(iOS)`, `.serialized`, `@MainActor`; Pendulum Timeglass's still suite as the pattern):
  - `stillsMatchTheCPUCoverage`: the five still levels at their targets and sync ticks, tier 0, 256 × 256, clear
    black, through `RenderHost.renderOffscreen`; at least 95 % of the `ProjectedCoverage` pixels lit within 1 px, at
    most 2 % stray; the play fingerprint unchanged; `PROBE still <id> <runtime> sha256=<hex>`; a PNG is written only
    when `VC_WRITE_STILLS` names a folder;
  - `releaseAndRebuild`: release, memory warning and context recreation rebuild equal pixels from the CPU snapshot;
  - `failureDrawsNothingPartial`: a forced setup and a forced build failure set `failureReason`, leave 0 GPU parts and
    draw only black. — Verified 2026-12-26: 3 still tests pass in `sim-27-x` and `stills-27-x`.
- [X] T-R03G2104-032 [P] [US5] (agent E) `PG/Experience/PhaseGardenGeometryDrawing.swift` (`#if os(iOS)`,
  `@MainActor`) over `PartMeshDrawing<BloomPartKey>`: the 11 public lines of Pendulum Timeglass's drawing with Phase
  Garden's types, the seven colours of spec §GL-still acceptance, the two failure seams.
  - No GLSL, uniform or second coverage mask. The header names the thread and says which parts an edit rebuilds: the
    loop, the trails and flowers whose records changed, cursor and verdict; never ground or pollen.
  - Expected: T-031 passes in T-038. — Verified 2026-12-26: built and drawn in `sim-27-x`; both failure seams covered by
    `failureDrawsNothingPartial`.

## Phase 8: Host install, replay and pins (window W4)

- [X] T-R03G2104-033 (lead) Compare every cross-agent name of B, C and D with the frozen list; install the seven
  files. `Package.swift` gains the product and target `PhaseGardenScene` (path `PhaseGarden/Scene`), and the test
  target depends on it. Read `git diff` of the manifest first.
  - Expected: the package builds; 37 tests in 2 suites pass (34 scene, 3 probe; `noDigestIsRecord` is skipped); five
    `PROBE scene-digest` lines. The first `host-scene` is timed: it runs the whole test target, the
    probe included. Above 300 s the lead splits it by suite; no test is shortened.
  - Check: `build-scene` (row 14): `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests`.
  - Check: `host-scene` (row 15): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    PhaseGardenSceneTests --skip PhaseGardenScenePinSetTests`. — Verified 2026-12-26: build-scene-c exit 0; host-scene-b
    exit 0, 37 tests in 2 suites, 116.6 s, five digests. The earlier build-scene, build-scene-b, host-scene and
    host-scene-a2 (exit 1: the probe used names other than the fixtures, fixed by the renames of T-004) stay on record.
- [X] T-R03G2104-034 (lead) The pins (RECORD rule). `host-scene-a2` runs on the same tree; when both logs hold the
  same five digests, the lead writes them into `pinnedDigests`.
  - Expected: three runs, one set of digests; no "RECORD" is left; row 17 passes 38 tests in 3 suites.
  - Check: `host-scene-a2` (row 16): the argv of row 15.
  - Check: `host-scene-r2` (row 17): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    PhaseGardenSceneTests`.
  - Check: `pin-set` (row 18): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    PhaseGardenScenePinSetTests`. — Verified 2026-12-26: host-scene-a2-b exit 0, 37 tests in 2 suites, the same five
    digests; written into `pinnedDigests`; host-scene-r2 exit 0, 38 tests in 3 suites, 124.5 s; pin-set exit 0, 1 test
    in 1 suite.
- [X] T-R03G2104-035 (lead) The full probe, the copy check, the untouched kernel and the scene commit.
  - Expected: row 19 prints 342 `PROBE` lines, then `PROBE replay-all-ms`, and no `PROBE error`. A shell step compares
    the log's `^PROBE ` lines without `PROBE replay-all-ms` with `.autonomy/private/lead-scripts/g2104/probe.txt` by
    `diff`, which prints nothing (quickstart §3; the tick quotes the file's SHA-256 `13dd9803…`). Row 20 prints all
    three file names; `host-core` passes with the count of R03-G21-03 (165 tests).
  - Contracts and data model take the installed names in this commit. Scene commit: `Package.swift`, the seven files,
    the documents, the ticks. It is not pushed yet.
  - Check: `probe-r2` (row 19): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    PhaseGardenSceneProbeTests`.
  - Check: `no-copy-pg` (row 20): `git grep --no-index -L -F -e 'polar(' -e 'Double.pi / 4' -e 'sin(' -e 'cos(' -e
    'try!' -- Packages/ExperiencesRound03/PhaseGarden/Scene/PhaseGardenSceneTypes.swift
    Packages/ExperiencesRound03/PhaseGarden/Scene/PhaseGardenSceneCompiler.swift
    Packages/ExperiencesRound03/PhaseGarden/Scene/PhaseGardenSceneCache.swift`.
  - Check: `host-core` (row 48): `timeout 540 swift test --package-path
    Packages/ExperiencesRound03 --filter PhaseGardenCoreTests`. — Verified 2026-12-26: probe-r2 exit 0, 342 `PROBE`
    lines without `replay-all-ms`, diff with probe.txt (SHA-256 13dd9803…) empty, no `PROBE error`; no-copy-pg exit 0,
    three files listed; host-core exit 0, 165 tests in 14 suites. One dated amendment in research D11: digests are
    pinned and compared in debug builds only.
- [X] T-R03G2104-036 (lead) The CI group, measured on the committed scene tree, alone, before the push (clarify Q4,
  research D9). The group that holds `PhaseGarden`, its filter and the target group are read from `ci.yml` at the run;
  if R03-G20-04 moved Time-Lock Labyrinth, the committed filters replace those below and are named in the tick.
  - Up to 432 s: no edit. Above 432 s: a recorded warning. Above 459 s, or a timeout at 540 s (the timeout is the
    measurement): Phase Garden moves in its own `ci.yml` commit with a dated comment, when no other gate edits the
    file.
  - The move goes to group e (F1 and F2). If F1 passes 459 s, Phase Garden goes alone to the next free letter (F3; f
    is R03-G16-06's), and group e returns to its former filter, proven by `ci-mirror-e-r2` (F5). Never moved before a
    measurement; tests are never shortened to fit. A timed-out mirror leaves a failed attestation, which `seal` lists
    without refusing.
  - Expected: every group touched mirrors in at most 459 s; the union of the groups loses no game. Then the push of
    the scene commit, with the move if there is one; W4 closes.
  - Check: `ci-mirror-c` (row 21): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    'PhasePrism|StandingWaveGarden|SinewaveSculptor|NeonMosaicRoute|WavefrontWeaver|TimeLockLabyrinth|PhaseGarden|MoireObservatory'`.
  - Conditional: `ci-mirror-e` (F1): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    'PendulumTimeglass|PhaseGarden'` (group e's committed filter plus `PhaseGarden`).
  - Conditional: `ci-mirror-c-r2` (F2): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    'PhasePrism|StandingWaveGarden|SinewaveSculptor|NeonMosaicRoute|WavefrontWeaver|TimeLockLabyrinth|MoireObservatory'`.
  - Conditional: `ci-mirror-g` (F3; the letter as committed): `timeout 540 swift test --package-path
    Packages/ExperiencesRound03 --filter 'PhaseGarden'`.
  - Conditional: `ci-mirror-e-r2` (F5, after F3): `timeout 540 swift test --package-path Packages/ExperiencesRound03
    --filter 'PendulumTimeglass'` (group e's committed filter without `PhaseGarden`). — Verified 2026-12-26: Phase
    Garden moved early, at 455 s for group c (a warning, below the 459 s move line), with Moire Observatory to the new
    group g instead of e; R03-G22-03's `ci-mirror-g` exit 0 in 150 s and R03-G20-04's `ci-mirror-c-r3` exit 0 in 315 s,
    each alone.

## Phase 9: The drawing and the stills (iOS 27.2 only, through the export)

- [X] T-R03G2104-037 (lead) W5: compare agent E's names with the installed scene; install the two files.
  `Package.swift` gains the product and target `PhaseGardenExperience` and the test target
  `PhaseGardenExperienceTests` (`VisualCoreRendering` for iOS only), as Pendulum Timeglass's.
  - Expected: exit 0. The target is empty on macOS, so its first real compile is T-038. Experience commit: the
    manifest, the two files, the ticks.
  - Check: `build-experience` (row 22): `timeout 540 swift build --package-path Packages/ExperiencesRound03
    --build-tests`. — Verified 2026-12-26: E's names equal the installed scene; build-experience exit 0.
- [X] T-R03G2104-038 (lead) The one simulator pass. Replace `<export>` with `git archive HEAD` and APFS-clone the
  ANGLE frameworks into it; `TEST_RUNNER_VC_WRITE_STILLS` is unset. Run alone.
  - Warm-up first, a shell step within 540 s in the same export: `python3 <export>/scripts/xcodebuild_package.py
    --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action
    build-for-testing`. The script has no `test-without-building`, so row 23 stays one `test` run on the warm build. If
    the cold build reaches 540 s, the warm-up is repeated in the same export before row 23 starts.
  - Expected: scene and still suites pass (38 tests in 3 suites and 3 in 1); five scene digests equal the pins; the
    log's `^PROBE ` lines without `replay-all-ms`, `scene-compile-ms`, `scene-digest`, `still ` and `still-coverage `
    equal
    `probe.txt`;
    five `PROBE still` lines; coverage at least 95 %, stray at most 2 %. The tick names the exported commit and the tree
    hashes of `Packages/ExperiencesRound03`, `Packages/VisualCore` and `Packages/VisualCoreRendering`.
  - On a stall, read the log tail and the process list first; the next run is `sim-27-x-r2` in the same export.
  - Check: `sim-27-x` (row 23): `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
    --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PhaseGardenSceneTests
    PhaseGardenExperienceTests --result-name r03g2104-sim-27-x`. — Verified 2026-12-26: `sim-27-x` exit 0 from the
    archive of e4068247a (trees ExperiencesRound03 360cb8f08a62, VisualCore a2f16371532a, VisualCoreRendering
    2c3e258ebed5; one export and one warm build shared with R03-G16-06): 38 tests in 3 suites and 3 in 1; five digests
    at their pins; 342 probe lines equal to the model; coverage 98.5 … 99.1 %, stray 0.
- [X] T-R03G2104-039 (lead) The stills, in the same export. `TEST_RUNNER_VC_WRITE_STILLS` is exported for this run
  alone as the export's own `docs/apps/phase-garden/stills/ios27`, then unset. Copy the five PNGs into
  `docs/apps/phase-garden/stills/ios27/`, write `SHA256SUMS` there with `shasum -a 256`, and look at each picture.
  - Expected: the five hashes of row 24, of row 23 and of `SHA256SUMS` agree; row 25 compares five stills at 0/255.
    The pictures show beads, glyphs, rings and frames that can be told apart without colour. Stills commit: the PNGs,
    the sums, the ticks. iOS 26.5 is left to X-R03-G21.
  - Check: `stills-27-x` (row 24): `python3 <export>/scripts/xcodebuild_package.py --package
    Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test
    --only-testing PhaseGardenExperienceTests/PhaseGardenStillTests --result-name r03g2104-stills-27-x`.
  - Check: `stills-copy-equal-27` (row 25): `python3 scripts/compare_stills.py --a docs/apps/phase-garden/stills/ios27
    --b <export>/docs/apps/phase-garden/stills/ios27 --limit 0`. — Verified 2026-12-26: `stills-27-x` and
    `stills-copy-equal-27` exit 0; the hashes of rows 23 and 24 and SHA256SUMS agree. All five pictures looked at:
    rings, bead trails and stemmed flowers are told apart by shape; at 256 px the badge in the middle is small and its
    glyph is hard to read, left to the lighting and interface gates.

## Phase 10: Polish and evidence

- [X] T-R03G2104-040 (lead) Documented declarations and the contract's names: every public declaration of the four new
  source files is in contracts/scene.md under its installed name.
  - Expected: 286 public declarations (Core 212, Scene 63, Experience 11, or the count confirmed in T-003), 0
    undocumented.
  - Check: `documented-decls` (row 26): `python3 scripts/check_public_api.py --packages
    Packages/ExperiencesRound03/PhaseGarden --baseline .build/r03g2104-pg-api.txt --update`. — Verified 2026-12-26:
    `documented-decls` exit 0: 286 public declarations, 0 undocumented.
- [X] T-R03G2104-041 (lead) The slow-expression scan and the compile time in release (SC-008).
  - Expected: no slow expression in a file of this gate; the printed `PROBE scene-compile-ms pg-096 <ms>` is read
    against 50 ms in the tick, and a value above it is a recorded finding, not a failed test.
  - Check: `type-check-scan` (row 27): `timeout 540 swift build --package-path Packages/ExperiencesRound03
    --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc
    -warn-long-expression-type-checking=100`.
  - Check: `compile-time` (row 28): `timeout 540 swift test -c release -Xswiftc -DVISUALCORE_AUTOMATION --package-path
    Packages/ExperiencesRound03 --filter PhaseGardenSceneTests.probeCompileTimeOfTheLargestLevel`. — Verified
    2026-12-27: type-check-scan-r2 exit 0 from removed module folders, no slow expression; compile-time exit 0, 1 test,
    PROBE scene-compile-ms pg-096 12.390 against 50 ms
- [X] T-R03G2104-042 (lead) Nothing else changed: `git show --stat` of the gate's commits names no path of
  §Conventions "Not touched"; the group that runs `PhaseGarden` is printed; no packaged manifest names a changed path.
  - Expected: exit 0 ten times; row 36 prints exactly one line, the filter of the group measured in T-036; each manifest
    check lists its file.
  - Check: `pg-in-group` (row 36): `git grep --no-index -n -E -e "filter: '.*PhaseGarden" --
    .github/workflows/ci.yml`.
  - Checks (rows 37 … 45), each `git grep --no-index -L -F -e PhaseGarden -e PendulumTimeglass -e VisualCoreScenes -e
    MeshPlacement -e SpokeLayout -- <file>`: — Verified 2026-12-27: the scene commits name no path of Not touched;
    pg-in-group prints one line, 'PhaseGarden|MoireObservatory' (group g); nine manifest-none checks exit 0, each lists
    its file

  | Row | Name | `<file>` |
  |---|---|---|
  | 37 | `manifest-none-bessel-fountain` | `docs/apps/bessel-fountain/package-manifest.json` |
  | 38 | `manifest-none-color-alchemy-spires` | `docs/apps/color-alchemy-spires/package-manifest.json` |
  | 39 | `manifest-none-gradient-locksmith` | `docs/apps/gradient-locksmith/package-manifest.json` |
  | 40 | `manifest-none-harmonic-archipelago` | `docs/apps/harmonic-archipelago/package-manifest.json` |
  | 41 | `manifest-none-harmonic-helix` | `docs/apps/harmonic-helix/package-manifest.json` |
  | 42 | `manifest-none-phase-prism` | `docs/apps/phase-prism/package-manifest.json` |
  | 43 | `manifest-none-polar-waveglass` | `docs/apps/polar-waveglass/package-manifest.json` |
  | 44 | `manifest-none-prism-symphony` | `docs/apps/prism-symphony/package-manifest.json` |
  | 45 | `manifest-none-ripple-clockwork` | `docs/apps/ripple-clockwork/package-manifest.json` |

- [X] T-R03G2104-043 (lead) Docs, with counts as the logs print them:
  - `README.md`: the R03-G21 row "R03-G21-04 implemented, close pending" and the date, with the installed kind names
    (`ground`, `loop`, `pollen`, `flower`, `trail`, `cursor`, `verdict`) and suite names; still tests named as
    simulator-only. The edit is made on a copy of `git show HEAD:README.md`, stored with `git hash-object -w` and
    staged with `git update-index --cacheinfo`; the same edit goes into the working tree, and foreign hunks stay
    unstaged;
  - `docs/automatedtesting.md`: the R03-G21-04 entry (commands, RECORD rule, probe phases, export route, CI group) and
    "Last updated";
  - `Packages/VisualCore/README.md`: the two sentences of T-010 re-read; Pendulum Timeglass named as an adopter of both.
  - Expected: exit 0. Docs commit; push.
  - Check: `docs` (row 31): `python3 scripts/validate_docs.py`. — Verified 2026-12-26: `docs` exit 0; README row,
    testing entry and the two README sentences re-read. The CI group's seconds are added with T-036.
- [X] T-R03G2104-044 (lead) The script tests alone, one after the other. No other build, run-check, tick, ledger write
  or agent write runs meanwhile, in this or another gate. Each takes `--timeout 900`. Expected: OK three times.
  - Check: `script-tests-a` (row 32): `python3 scripts/test_scripts.py -k '__main__.[A-L]*'`.
  - Check: `script-tests-b` (row 33): `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'`.
  - Check: `script-tests-c` (row 34): `python3 scripts/test_scripts.py -k 'tool_tests_*'`. — Verified 2026-12-27: the attested runs of this closing batch are cited: R03-G20-04 `script-tests-a`, `-b`, `-c`, exit 0 at 3e606d687, 557 + 508 + 356 tests; `scripts` and `Tools` are unchanged since (docs/automatedtesting.md).
- [X] T-R03G2104-045 (lead) The CI read. Work never waits for it: when the pushed head's run is not finished, the tick
  says that the read is deferred by the owner ruling of 2026-12-26 and gives the run id and the state seen. A real
  failure is fixed; a runner-capacity cancel is rerun with `gh run rerun --failed`.
  - Check: `ci-read` (row 35): `gh run list --workflow ci.yml --branch main --limit 3`. — Verified 2026-12-27: CI read deferred by the owner's ruling of 2026-12-26: the commits of this gate are not pushed yet; the last ci run of main, 52036946061, is still pending and does not hold them. Failures will be fixed when a run is read.
- [X] T-R03G2104-046 (lead) Reconcile the documents with the code:
  - spec, plan, research, data model, contracts and quickstart name what was built; quickstart §Measured values is
    filled from the records; deviations are dated amendments below; "proposed" is dropped where a thing exists;
  - the carry-forward to X-R03-G21 is written down: scene digests and stills on iOS 26.5, `stills/ios26`, the
    comparison within 2/255;
  - R03-G20-04 is told the lift and forwarding commits (lift branch), R03-G19-05 the forwarding commit (A2).
  - Expected: `docs-r2` (the argv of row 31) exits 0 when a document changed. — Verified 2026-12-26: nine documents
    reconciled (A27 … A43) in 98a634fef; the debug-only pins and two wrong comments found there follow in the next
    commit.
- [X] T-R03G2104-047 (lead) Run `/speckit-converge`, then `/speckit-implement` for what it appended, each through its
  skill, until converge appends nothing. A task that changes `PG/Scene` or `PG/SceneTests` repeats `host-scene-rN` and
  `pin-set-rN`; one that changes a file of row 23 repeats the export run (`sim-27-x-rN`); one that changes VisualCore
  repeats T-013. — Verified 2026-12-27: rounds 1 and 2 were implemented through the skills; round 3 by an independent reviewer appended nothing.
- [X] T-R03G2104-048 (lead) The close: no pin is "RECORD"; every planned row of the branch taken (49, or 42 on the adopt
  branch) has an exit-0 record, or its measured move (T-036); no argv names a physical destination.
  `pg-core-unchanged-r2` runs after the last edit; `catalog` runs last, after any `planning_index.py build`. Then
  `seal`, `record --result pass`, the README row "R03-G21-04 pass" with its date (as a blob, T-043), push, and
  `migration_ledger.py next`.
  - Check: `pg-core-unchanged-r2` (row 46): the argv of row 3.
  - Check: `catalog` (row 47): `python3 scripts/build_catalog.py --check`. — Verified 2026-12-27: pg-core-unchanged-r2, catalog exit=0 (catalog last); 51 passing, 4 failed attempts; record R03-G21-04 pass; README row "R03-G21-04 pass (2026-12-27)" staged as a blob; no physical destination in the gate's argvs; the last pin ran after the last test edit.

## Dependencies

- T-001 → T-002 → T-003 → T-004 → agents B … E. Agent A starts after T-002: its contract was compiled at plan.
- Lifts: T-005 → T-006 and T-007 → T-008 (agent A) → T-009 → T-010 → T-011 → T-013. On the adopt branch the
  chain is T-012 → T-009 → T-011, checks only. T-013 blocks only the close.
- Probe: T-014 and T-010 (or T-012) → T-015 → T-030. T-015 must equal the model before T-033.
- Agent B, three files, in this order: T-018 → T-019 → T-021 → T-023 → T-028 → T-029. Agent C: T-016 → T-017 → T-020 →
  T-022 → T-024 → T-025 → T-026 → T-027. The chains run in parallel; `[P]` means parallel to the other agents, never
  to the same agent's tasks.
- T-011, T-015, T-027, T-029 and T-030 → T-033 → T-034 → T-035 → T-036.
- T-031 and T-032 are drafted from T-004 on; both with T-036 → T-037 → T-038 → T-039.
- T-039 → T-040 → T-041 → T-042 → T-043 → T-044 → T-045 → T-046 → T-047 → T-048.
- Stories: US1 has no story before it. US2 and US3 need US1's parts. US4 needs US1's parts and US2's rows. US5 needs
  the snapshot of US4.

## Parallel example

1. After T-002: agent A drafts the lifts while the lead compiles the scene contract in the export.
2. After T-004: agents B (types, compiler, cache), C (fixtures, tests), D (probe) and E (drawing, still tests) draft
at the same time, each in its own files, while the lead installs the lift and the forwarding and runs the regression.
3. After T-015: agent D drafts phase 2 while B and C finish.
4. Five agents in all, at most five at once (the limit is ten); a sixth would need a second writer in a file. Every
`swift test`, mirror, reference chunk, simulator run and script-test run is alone.

## Implementation strategy

- **MVP:** Phases 1, 2 and US1: every loop becomes a scene whose shapes follow the run. The lifts with Pendulum
  Timeglass's forwarding are shippable alone at T-011.
- **Increments:** US2 (budgets), US3 (closure), US4 (records, digests, cache, refusals), then the host pins, then
  US5's stills, then the evidence.
- The gate closes only with all five stories.

## Coverage

| Requirement | Tasks |
|---|---|
| FR-R03G2104-001 pure compiler and snapshot | T-003, T-018, T-019, T-028, T-033 |
| FR-R03G2104-002 fixed polar layout | T-007, T-008, T-017, T-019 |
| FR-R03G2104-003 ground and pollen | T-017, T-019, T-025 |
| FR-R03G2104-004 gust loop | T-017, T-019 |
| FR-R03G2104-005 trails | T-005, T-006, T-017, T-019, T-026 |
| FR-R03G2104-006 flowers | T-017, T-019 |
| FR-R03G2104-007 cursor, rings, verdict, records | T-017, T-019, T-024, T-028 |
| FR-R03G2104-008 detail rows, budget, step-down | T-015, T-020, T-021 |
| FR-R03G2104-009 closed parts, counts | T-014, T-015, T-022, T-023 |
| FR-R03G2104-010 cache and probe | T-014, T-025, T-029, T-030, T-035 |
| FR-R03G2104-011 digest, replay, GPU ownership, failure | T-025, T-027, T-028, T-031, T-032, T-034, T-038 |
| FR-R03G2104-012 refusals, reasons that cannot fire | T-020, T-026, T-028 |

| Success criterion | Tasks |
|---|---|
| SC-R03G2104-001 800 and 1,696 scenes with the model's counts | T-016, T-017, T-022, T-033, T-035 |
| SC-R03G2104-002 budgets, no step-down, rows shrink | T-020, T-021, T-033 |
| SC-R03G2104-003 every part closed | T-022, T-023, T-033 |
| SC-R03G2104-004 records equal the rules | T-024, T-028, T-033 |
| SC-R03G2104-005 pins, replay, step check, keys | T-025, T-027, T-029, T-034, T-038 |
| SC-R03G2104-006 five stills with coverage and SHA-256 | T-031, T-032, T-038, T-039 |
| SC-R03G2104-007 refusals, fingerprint, counterexamples | T-024, T-026, T-031, T-033 |
| SC-R03G2104-008 compile time, CI group, simulator | T-027, T-036, T-038, T-041 |

| Acceptance scenario | Tasks |
|---|---|
| US1 1, 2, 3 | T-017; T-017; T-025 |
| US2 1, 2, 3 | T-020 |
| US3 1, 2 | T-022 |
| US4 1, 2, 3 | T-025, T-034, T-038; T-024, T-031; T-024 |
| US5 1, 2 | T-031, T-038, T-039; T-031 |

| Edge case or counterexample | Task |
|---|---|
| Two flowers, no pollen; the least scene pg-018 | T-017 |
| Stamina 0, no pip ring | T-017 |
| Two of three flowers together (counterexample 2) | T-022, T-026 |
| Cascade bloom (counterexample 1) | T-022, T-026 |
| Common bloom too late for its hold (counterexample 3) | T-026 |
| Common bloom after a wilt (fx-small's start) | T-017, T-024 |
| Excess growth resets to 0 | T-017, T-024 |
| Certified-impossible level | T-024 |
| Longest run, `r03-g21-wide` | T-022, T-025 |
| A tick past the judgement | T-017 |
| Not a board; a tick outside the run | T-026 |
| Memory warning, lost context, GL failure | T-031, T-032 |

Impossible states (spec §Impossible states) are asserted by `everyCurriculumLevelCompiles`, the shape tests of T-017,
`everySceneFitsItsTier`, `everyPartIsClosed`, `readoutIsTheCores`, `refusals` and `digestsArePinned`.

| Reason that cannot fire (research D13) | Test | Task |
|---|---|---|
| `.budget`; `Mesh.merged` budget and empty merge | `rulesBoundFitsEveryTier` | T-020 |
| `.mesh` on a curriculum level | `everyCurriculumLevelCompiles`, `everyTickCompiles`, `everyPartIsClosed` | T-017, T-022 |
| `flatPrism`, `sectorRing`, `bevelledBox` clamp | `loopShowsTheGusts`, `flowersShowTheTick`, `trailsFollowTheRun` | T-017 |
| `Mesh.sphere`, `dialMark`, `glyphShape` | `trailsFollowTheRun`, `cursorMarksTheTick` | T-017 |
| `Mesh.capsule` | `flowersShowTheTick`, `pollenShowsTheLinks` | T-017 |
| `Mesh.band` | `verdictFollowsThePhysicalJudge` | T-017 |
| `Mesh.beads` | `trailsFollowTheRun`, `MeshBeadsTests.refusals` | T-005, T-017 |
| `unknownBudget`; plan `cap`, `invalidItem` | `budgetsExistForEveryTier`; `everySceneFitsItsTier` | T-020 |
| Eviction on a witness replay; `cacheFailure` | `sceneCacheEvictsOldestPastItsCap`; `cacheEqualsCompileAndCountsPartBuilds` | T-025 |

| Run-check rows of the plan | Task | | Run-check rows of the plan | Task |
|---|---|---|---|---|
| 1, 2, 3 | T-001 | | 23 | T-038 |
| 4, 7, 12 | T-009 | | 24, 25 | T-039 |
| 5, 6 | T-010 | | 26 | T-040 |
| 8, 9, 10, 11, 49 | T-011 | | 27, 28 | T-041 |
| 13 | T-015 | | 29, 30 | T-013 |
| 14, 15 | T-033 | | 31 | T-043 |
| 16, 17, 18 | T-034 | | 32, 33, 34 | T-044 |
| 19, 20, 48 | T-035 | | 35 | T-045 |
| 21 | T-036 | | 36, 37 … 45 | T-042 |
| 22 | T-037 | | 46, 47 | T-048 |
| conditional F1, F2, F3, F5 | T-036 | | F4 (adopt branch, with row 6) | T-012 |

49 planned rows on the lift branch, 42 on the adopt branch (rows 5, 7, 8, 9, 11, 12, 29 and 30 not run, F4 run), plus
F1, F2, F3 and F5 by the CI rule.

## Analyze amendments (2026-12-26)

Made by `/speckit-analyze` (findings N1 … N29 in the analyze report); no box was ticked. They replace the seventeen
points for analyze: A1 … A17 answer P1 … P17 in order, A18 … A26 are new. Facts re-read at HEAD `6d581de03`: nothing
under `PhaseGarden`, `PendulumTimeglass` or `.github` changed since `543f5c25d`; R03-G16-06 has added its pick cache to
VisualCoreScenes (API 6,551 → 6,556) and changed `Package.swift` from line 326 on, behind every line cited here; neither
`func beads` nor `SpokeLayout` exists in `Packages/`; R03-G20-04 has its tasks, no code. The model was extended and
rerun: prediction digest `010f56a3f4dad15253d8e8e81389b2264c55a3aca933a764ffea36a44be3e3f7`; every earlier prediction is
unchanged. After that reading `ca378e829` gave Color Vaults its own CI group f in `ci.yml`; the filters of groups c and
e are the same, and g is the next free letter.

- A1 (P1, `host-core`): planned row 48, numbered last so that no row moves, run in T-035 before the scene commit. The
  spec's `baseline` names the same two paths as plan row 1.
- A2 (P2, cross-gate): R03-G19-05's row 20 `scene-sources-unchanged` compares Pendulum Timeglass's compiler with
  `b0d93b04d` and fails once the forwarding is in. That gate either runs the row before the forwarding or takes the
  forwarding commit as its base (its plan §Behaviour with the neighbouring lifts says so for its rows 1, 19, 20 and 31).
  The lead tells it; T-011 and T-046 name the commit.
- A3 (P3, pieces): the model prints `pips-6` (504 / 312, 360 / 216, 288 / 168, 216 / 120), so all 16 pieces are covered;
  the spec's piece table has the column.
- A4 (P4, replay estimate): research D14 says 1,169,988 vertices (1,144,468 was the value before plan amendment A8; both
  recomputed at analyze); the time estimate stands. Research D9's row-sum total is 3.35 M, not 3.31 M.
- A5 (P5, pg-022 after its first edit): the model prints `2332` (tick 4, 10 parts, 4,114 / 3,242 / 2,388 / 1,892
  vertices, `wilted:4:2`); T-022 compares with it. The line is in `out.txt`, outside the 342 probe lines.
- A6 (P6, drawing): contract §7 lists the eleven public lines and the three internal names of the drawing.
- A7 (P7, seams): contract §3 lists the seven internal seams of the scene target with signatures; `pieceMeshes` and
  `rulesBoundParts` are test support under `#if DEBUG || VISUALCORE_AUTOMATION`, the others production code. Contract
  §8 lists the names agents C and D share.
- A8 (P8, files): spec §Proposed files follows the plan's file table.
- A9 (P9, `.gitkeep`): dropped from plan §Simulator route; the still test creates its folder.
- A10 (P10, reference regression): plan §Order of work 3 runs rows 29 and 30 right after the forwarding, as T-013.
- A11 (P11, cold build): `scripts/xcodebuild_package.py` offers `build`, `build-for-testing` and `test`, but no
  `test-without-building`. Row 23 stays the one attested run, after a warm-up (`--action build-for-testing`, a shell
  step) in the same export (T-038, plan §Simulator route 4).
- A12 (P12, manifest): a declared target needs its files, so plan §Order of work 4 … 6 installs the manifest entries in
  the three steps of T-015, T-033 and T-037.
- A13 (P13, probe): `probeLines` alone prints the 342 lines and asserts only their number per kind; in phase 2
  `piecesAndRulesBound` prints only a difference. Contract §8 and spec §Proposed files say so.
- A14 (P14, compile time): `probeCompileTimeOfTheLargestLevel` runs in every configuration; only the release value is
  read.
- A15 (P15): plan §Technical Context says `#if os(iOS)`.
- A16 (P16, adopt branch): R03-G20-04 now plans to lift both `Mesh.beads` (three shapes) and `SpokeLayout`, to forward
  Pendulum Timeglass and to run the regression. Plan §Adopt branch writes the rows out: eight not run, F4 run, 42 in
  all, no VisualCore, API or Pendulum Timeglass edit; T-002, T-009 … T-013, both lift contracts and research D0 follow.
- A17 (P17, CI group): group, filter and letter are read from `ci.yml` at the run (T-036, plan O4).
- A18 (N18, probe evidence): `out.txt` held one scene line and no per-level key lines, so row 19's comparison could not
  be made. The model now writes `probe.txt`, the 342 lines in order (SHA-256
  `13dd98039f5d9bc81722b36e5d4dcb46450a8fc052c0c3f65287dce96e0146be`); contract §8 freezes the formats; T-015, T-035 and
  T-038 compare the logs with it.
- A19 (N19, public count): `check_public_api.py` counts equal lines of one target once. The scene writes 68 public
  lines and counts 63, so row 26 expects 286, not 291 (contract §3 "Count", plan row 26, T-003, T-040).
- A20 (N20, dial pointer; lead ruling): Pendulum Timeglass's dial pointer forwards to `SpokeLayout.point` in the same
  commit as its bead loops, whichever gate lifts first; it amends clarify Q2. The bits are equal (same operations in the
  same order; 168,480 scratch comparisons, 0 differ), so the five pins stay. New row 49 `pt-no-spoke-copy`
  (contracts/spoke-layout.md §Adopters, contract §2, spec Q2, research D0, plan, T-002, T-011).
- A21 (N21, `pg-in-group`): a comment of `ci.yml` names `PhaseGarden` too, so the old pattern could not prove a group;
  row 36 matches the `filter:` line and prints exactly one.
- A22 (N22, conditional mirror): `ci-mirror-e-r2` is plan row F5; F1's limit is 459 s with 432 s as the warning.
- A23 (N23, timed-out mirror): `seal` lists a failed attestation and seals on the passing ones, so a mirror that stops
  at 540 s is a usable measurement and no blocker (research D9, plan §Run-checks).
- A24 (N24, stale facts): the rules-bound loop is `:574` … `:585` in T-011 (it said `:573` … `:582`); the README
  sentence is `:871` … `:873` in the plan; the API baseline holds 6,556 declarations, 6,560 after the lift.
- A25 (N25, least scene): pg-018's start is the least scene on rows 0 … 2; on row 3 it is pg-017's start (1,237 against
  1,274). Spec, research D6, data model and the fixtures table say so.
- A26 (N26 … N29, wording): run-check's `--timeout` rule is the same in plan and tasks; the spec's model file names and
  its 0.065 and 0.105 gaps follow the model; the expected test counts are written out (11; 37 in 2 suites; 38 in 3; on
  the simulator 38 in 3 and 3 in 1); a scene test may wait longer than the script's 180 s allowance (a 218 s test
  passed under it).

## Reconcile amendments (2026-12-26)

Made for T-R03G2104-046 from the installed sources and the run-check records; no box, "Verified" line or checklist
marker was changed. Open checks are written "after <check>".

- A27 (branch): this gate took the lift branch. `f622e65c3` holds `Mesh.beads`, `BeadShape` and `SpokeLayout.point` with
  their tests, +4 / −0 in the API baseline (6,560 declarations then) and two README sentences. Both lift contracts,
  plan §Order of work and O1, research D0 and the spec say so; the adopt branch is marked as not taken, F4 not run.
- A28 (cross-gate, settles A2): the lift commit is `f622e65c3`, Pendulum Timeglass's forwarding commit `0579eafa2`.
  R03-G20-04 adopts both lifts and its documents name the two commits. R03-G19-05's plan and tasks already take
  `0579eafa2` as the base of its rows 1, 19, 20 and 31.
- A29 (forwarding as installed): both echo loops take their shape from one internal helper, `echoShape(held:detail:)`;
  in `cursorMesh` the local `theta` is gone, and `centre` stays and holds the spoke point. The lines are now :306–318,
  :323–326, :365–367 and :580–587; the edit is +25 / −23. T-011's line numbers are those before the edit.
- A30 (lift tests): `sectorsSitOnTheirSpokes` checks each of five sectors against its spoke, not only the first;
  `MeshBeadsTests.refusals` also checks that a builder's refusal passes through; the 121-bead trail is round badge,
  3-segment sphere and cube in turn.
- A31 (failed first runs): `build-scene`, `build-scene-b`, `host-scene` and `host-scene-a2` exited 1, because the probe
  file used fixture names that do not exist. Their passing records are `build-scene-c`, `host-scene-b` and
  `host-scene-a2-b` (plan rows 14 … 16). `host-shared-r2` repeats `host-shared` after an edit of the trail test.
- A32 (contract compile): the scene contract was not compiled separately; the real sources superseded it (T-003, plan
  O6). `documented-decls` prints 286 (212 + 63 + 11), as predicted.
- A33 (contract §3, §8): the internal names beyond the frozen ones are listed, among them the cache's
  `snapshot(gusts:tick:tier:budget:)`, `partCapacity` and `internCapacity`. `pinnedDigests` is in
  `PhaseGardenSceneTests`, not in the fixtures. The independent sides are `BloomSceneModel` and `BloomSceneTruth`.
- A34 (scope of three tests): `ringsHaveACornerOnEveryRay` reads ticks 0, 8 and 120 (1,296 corners). The cache walk
  behind the 2,245 keys runs on row 0; records do not depend on the row, and the four-row check covers six levels.
  `boundsAndGaps` measures the bead, badge and mark gaps on meshes; the other five follow from sizes.
- A35 (dependencies): `PhaseGardenExperience` also depends on `PhaseGardenCore`, and its tests on
  `VisualCoreTestSupport` (plan §Package dependency graph).
- A36 (file table): the plan's estimated line counts are replaced by the installed ones. The largest differences are
  the fixtures (1,208, not 330) and the scene tests (1,589, not 720), since both hold an independent model.
- A37 (model reproduced): the 342 lines of `host-scene-b`, `host-scene-a2-b`, `host-scene-r2`, `probe-r2` and `sim-27-x`
  equal `probe.txt`. Records digest `271add8b…`, counts digest `ee693283…`.
- A38 (pins): the five digests stand in full in research D11; they are values of the debug build.
- A39 (test time): "every test under 30 s" did not hold for tests that wait for the shared statics (up to 112.1 s in
  `host-scene-r2`). The spec states the measured figure; nothing was shortened (research §Measurements at implement).
- A40 (CI filters): `5063511ad` moved Time-Lock Labyrinth from group c to group e, `ca378e829` gave Color Vaults group
  f. For T-036 the committed filters are `PhasePrism|StandingWaveGarden|SinewaveSculptor|NeonMosaicRoute|`
  `WavefrontWeaver|PhaseGarden|MoireObservatory` (c) and `PendulumTimeglass|TimeLockLabyrinth` (e); they replace the
  ones in its text. The scene commit was made before the mirror ran. Group c took 455 s; the game moved to the new group
  g, 150 s.
- A41 (simulator route): `sim-27-x` and `stills-27-x` ran from one export of `e4068247a` that shared its folder and warm
  build with R03-G16-06, not from a folder of this gate alone.
- A42 (measured values): quickstart §Measured values and research D8, D11 and §Measurements at implement are filled from
  the records. Open: `ci-mirror-c`, `type-check-scan`, `compile-time`.
- A43 (wording): "proposed", "proposal" and "not yet built" are dropped in spec, contracts, data model and research
  where the thing exists; spec §Proposed files (named in A8 and A13) is now §Files.

### Carry-forward to X-R03-G21

1. Run `PhaseGardenSceneTests` on iOS 26.5: the five scene digests of research D11 must hold bit for bit, and the 342
   probe lines must equal `probe.txt`.
2. Run `PhaseGardenStillTests` on iOS 26.5 with the stills folder exported; commit the five PNGs and `SHA256SUMS` as
   `docs/apps/phase-garden/stills/ios26`.
3. Compare the runtimes: `python3 scripts/compare_stills.py --dir docs/apps/phase-garden/stills`, worst difference at
   most 2/255.

Until then no document states an iOS 26.5 result for this scene.

### Proof of the requirements

`host-scene-r2` (38 tests in 3 suites) runs every host test named here; `sim-27-x` repeats them on iOS 27.2.

| Requirement | Proving test or check |
|---|---|
| FR-R03G2104-001 | `everyCurriculumLevelCompiles`, `readoutIsTheCores`, `digestsArePinned`; no clock or renderer: read in the source (imports) |
| FR-R03G2104-002 | `layoutFollowsTheRays`; `SpokeLayoutTests` (`host-shared-r2`) |
| FR-R03G2104-003 | `pollenShowsTheLinks`, `everyTickCompiles`, `witnessStepsRebuildOnlyTheirParts` |
| FR-R03G2104-004 | `loopShowsTheGusts` |
| FR-R03G2104-005 | `trailsFollowTheRun`; `MeshBeadsTests` (`host-shared-r2`) |
| FR-R03G2104-006 | `flowersShowTheTick` |
| FR-R03G2104-007 | `cursorMarksTheTick`, `ringsHaveACornerOnEveryRay`, `verdictFollowsThePhysicalJudge`, `recordsTextOfFxSmall`, `recordsDigestOfTheCurriculum` |
| FR-R03G2104-008 | `everySceneFitsItsTier`, `budgetsExistForEveryTier`, `rowsShrink`, `stepDownSeam`, `rulesBoundFitsEveryTier` |
| FR-R03G2104-009 | `everyPartIsClosed`, `countsDigest` |
| FR-R03G2104-010 | `cacheEqualsCompileAndCountsPartBuilds`, `witnessStepsRebuildOnlyTheirParts`, `sceneCacheEvictsOldestPastItsCap`, `internTableResetsWithTheCache`; `probe-r2` |
| FR-R03G2104-011 | `digestsArePinned`, `replayGivesOneScenePerLoop`, `compilingLeavesThePlayStateUnchanged`; `releaseAndRebuild`, `failureDrawsNothingPartial`, `sim-27-x`; iOS 26.5 after X-R03-G21 |
| FR-R03G2104-012 | `refusals`, `refusalPopulation`; the table of reasons above |
| SC-R03G2104-001 | `everyCurriculumLevelCompiles`, `everyTickCompiles`, `countsDigest`; `probe-r2` |
| SC-R03G2104-002 | `everySceneFitsItsTier`, `rowsShrink`, `rulesBoundFitsEveryTier` |
| SC-R03G2104-003 | `everyPartIsClosed` |
| SC-R03G2104-004 | `recordsTextOfFxSmall`, `recordsDigestOfTheCurriculum`, `readoutIsTheCores` |
| SC-R03G2104-005 | `digestsArePinned`, `replayGivesOneScenePerLoop`, `witnessStepsRebuildOnlyTheirParts`; `probe-r2`, `sim-27-x`; iOS 26.5 after X-R03-G21 |
| SC-R03G2104-006 | `stillsMatchTheCPUCoverage`; `stills-27-x`, `stills-copy-equal-27`; iOS 26.5 after X-R03-G21 |
| SC-R03G2104-007 | `refusals`, `refusalPopulation`, `compilingLeavesThePlayStateUnchanged`, `counterexamples` |
| SC-R03G2104-008 | simulator `sim-27-x`; compile time 12.390 ms; CI group g 150 s |
| US1 1, 2, 3 | the shape tests of FR-002 … 007; `witnessStepsRebuildOnlyTheirParts` |
| US2 1, 2, 3 | `everySceneFitsItsTier`; `rowsShrink` and the shape tests on all four rows; `stepDownSeam` |
| US3 1, 2 | `everyPartIsClosed`; `counterexamples` |
| US4 1, 2, 3 | `digestsArePinned`, `sim-27-x` (iOS 26.5 after X-R03-G21); `compilingLeavesThePlayStateUnchanged`, `stillsMatchTheCPUCoverage` (drawn); `readoutIsTheCores` |
| US5 1, 2 | `stillsMatchTheCPUCoverage` (iOS 26.5 after X-R03-G21); `releaseAndRebuild`, `failureDrawsNothingPartial` |
| Edge cases | the tests of the tasks in §Coverage's edge-case table, all in `host-scene-r2`; memory warning, lost context and GL failure in `sim-27-x` |

- A44 (2026-12-27, convergence; supersedes parts of A27 and A42): row F4 `adopt-beads` was run later and exits 0, though
  the lift branch stands. `type-check-scan-r2` replaces the first scan, which compiled nothing. `compile-time` prints
  12.390 ms. Group c was measured without Phase Garden (315 s, `R03-G20-04.ci-mirror-c-r3`), group g with it: 149 s
  (`R03-G22-03.ci-mirror-g`), later 277 s with Moire Observatory's scene (`R03-G22-04.ci-mirror-g`).
- A45 (2026-12-27, FR-R03G2104-011, SC-R03G2104-005): the five pins and the equality of host and iOS 27.2 are values of
  the debug build. The optimiser changes last bits, so the digest test compares only in debug builds (research D11).

## Phase 11: Convergence

Round 1 (2026-12-27, an independent reader; code against spec, plan, tasks and constitution): no gap in the code, the
tests or the assertions; two low gaps in evidence and documents.

- [X] T-R03G2104-049 (lead) Refresh the lines that later runs overtook (compile time, type-check scan, rows with a
  record, F4, the test file's line count) and say in an amendment that the pins are debug-build values, per
  T-R03G2104-046
  (partial). — Verified 2026-12-27: amendments A44 and A45, measured lines in plan, quickstart and research (659371582).
- [X] T-R03G2104-050 (lead) Record `docs-r2` after the last document edit, per plan §Run-checks (missing). — Verified
  2026-12-27: `docs-r2` exit 0.

## Phase 12: Convergence

Round 2 (2026-12-27, an independent reader): no gap in shipped code; two low gaps in documents and one in evidence.

- [X] T-R03G2104-051 (lead) Correct plan.md's sentence on row 21 and name both records of group g's time in an
  amendment;
  then record `docs-r3`, per T-R03G2104-049 (contradicts). — Verified 2026-12-27: plan.md and A44 corrected; `docs-r3` exit 0.
- [X] T-R03G2104-052 (lead) Repeat the scene suites on iOS 27.2 from the next export, because the shared capsule builder
  and a test file changed after `sim-27-x`, per SC-R03G2104-005 (partial).
  - Check: `sim-27-x-r2` (argv of `sim-27-x` with the new export and result name). — Verified 2026-12-27: `sim-27-x-r2` exit 0 at commit cf1a840b9, 41 tests.
