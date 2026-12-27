# Tasks: R03-G25-04 — Geode Locksmith: Procedural geometry scene compiler

**Date**: 2026-12-27

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/scene.md](contracts/scene.md), [quickstart.md](quickstart.md), [checklists/scene.md](checklists/scene.md)
(40 of 40; the findings F1 … F16 and the corrections K1 … K8 and A1 … A11 are in the documents)

**Format**: `- [ ] T-R03G2504-NNN [P?] [USn?] (owner) title`, then Start, Files, Work, Expected, Check, Requirements and
Depends on. `[P]` runs in parallel with the other owners' open tasks (different files); `[USn]` names the user story of
spec.md; the owner is the lead or one agent A … D. `T-0NN` is short for `T-R03G2504-0NN`.

**No device and no owner tasks.** Frame time and memory on D1 → D2 → D3 belong to the device campaign after
ImplementationLock-100 (`guard-device`; D3 is never updated from iPadOS 26.5). No argv here names a physical
destination, and no simulator figure is a device figure. Every iOS 26.5 run of this game is X-R03-G25's.

## What this gate waits for

R03-G24-04 makes and commits six pieces of VisualCore, with this game's forwards, API baseline and reference regression
(its `contracts/lift.md`). This gate only consumes them. It changes no file of `Packages/VisualCore`,
`Packages/VisualCoreRendering`, `docs/api` or `GeodeLocksmith/Core`. At tasks time none of the six is in HEAD.

| Short | Piece | Needed by |
|---|---|---|
| L1 | `CurriculumBandAssembly.assemble(…, stamped:)` | `host-core` only (T-010) |
| L2 | `HexSymmetry.facetIndex(_:)`, `images(of:shift:)` | `host-core` only (T-010) |
| L3 | `CurriculumDocument.standsInPlace(bands:perBand:idPrefix:place:)` | `host-core` only (T-010) |
| L4 | `CurriculumRepair.locked(_:maxRounds:mostLocked:probe:variables:)` | `host-core` only (T-010) |
| L5 | `HexLayout.point(_:origin:)`, `direction(_:)` | every placed part: T-011 … T-013, T-015 … T-018, `refusalOrder` of T-019, T-021 … T-024, T-026 |
| L6 | `ProjectedCoverage.nearest(_:viewProjection:size:)` | T-014 (`readabilityFloors`), T-015 (pixels of `denseGeode`), T-026 (`everyKindIsSeen`) |

Each task has a **Start** line:

- **free**: it can be started and finished now.
- **waits for …**: nothing of it is installed, compiled in the repository or run before T-010 is ticked. T-010 needs
  R03-G24-04's lift commit (T-R03G2404-010) and its green reference rows (T-R03G2404-011). An agent may draft its text
  in scratch from the signatures of the lift contract. No local layout, no local raster and no fallback is written,
  however long the wait (plan R1).

A second wait: T-031 measures CI group a only after R03-G24-04 has moved Snowflake Foundry to group h
(T-R03G2404-037).

**One VisualCore change at a time** (R03-G24-04's ruling R4). The order there names this gate after R03-G24-04. This
gate opens no such window, so it takes no turn and holds nobody up; R04-F05 need not wait for it.

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G25-04 --name <name> [--timeout <s>] --
  <argv>`. "Row n" is a row of plan.md §Run-checks. A task writes its argv out; only the filter of rows 23 and F2 is
  read again from `ci.yml` at the run.
  - Argument lists only: no shell wrapper, pipe, redirection or inline script. Relative paths only. A new name for
    every run.
  - An argv that starts with `timeout 540` needs no option. Every other check takes `--timeout 540` before the `--`,
    except the three script-test runs (`--timeout 900`).
  - The `|` in a quoted `--filter` value is alternation inside one argument.
  - A rerun takes the next free `-rN`; a rerun of row 19 or 20 also gives its `--result-name` that suffix, because
    `xcodebuild` refuses an existing result bundle. RECORD runs are `host-scene`, `host-scene-a2`, `-a3` …; reruns of
    the phase-1 probe are `probe-a2`, `-a3` …; `host-scene-r2`, `probe-r2` and `ci-mirror-a-r2` are planned names, so
    their reruns start at `-r3`.
  - `TEST_RUNNER_VC_WRITE_STILLS` lives in the shell environment of row 20 alone, never in an argv.
- **Exit 0 is not enough for a filtered row.** A filter that matches nothing also exits 0. Each tick quotes the number
  of tests from the log: 191 in 14 suites (`host-core`), 3 (`pieces`), 1 (`probe`), 26 (`host-scene`, `host-scene-a2`),
  27 (`host-scene-r2`), 1 (`pin-set`), 2 (`probe-r2`, `compile-time`), 27 and 4 (`sim-27`), 4 (`stills-27`). A test
  added or removed at implement changes these numbers in the plan first.
- **Ticks:** a box is ticked only after `exit=0` was read in the run-check record, never chained after an unread run.
  The tick names the date, the checks and every count as the log prints it. An agent's report is never evidence. No
  tick, run-check or ledger write happens while script tests of any gate run.
- **`<base>`** (955e48710) is HEAD before the first code change of this gate; T-001 writes the hash here.
  **`<lift commit>`** (2e6c46214) is
  T-R03G2404-010's, or a later commit of that gate that touches `GL/Core`; T-010 writes it here.
- **`<export>`** is the relative path of plan §Simulator route: a `git archive HEAD` export outside the documents
  folder. The real path stands only in the attested argv. An export shared with another gate is replaced only when no
  run of that gate uses it.
- **Paths:** `GL` is `Packages/ExperiencesRound03/GeodeLocksmith`. Argvs are written in full.
- **Order:** tests are drafted before or together with the code they prove, from the contract. A Swift target compiles
  only as a whole, so the drafts of US1 … US4 are installed together in T-027 and those of US5 in T-030; each story's
  tests are named in its phase and read there.

### Ownership (one writer per file; plan §Files)

| Owner | Files | Tasks |
|---|---|---|
| Lead | `Packages/ExperiencesRound03/Package.swift`; `docs/apps/geode-locksmith/stills/ios27/`; `.github/workflows/ci.yml` (only by the move rule); `README.md`; `docs/automatedtesting.md`; the five pins; this spec directory | T-001 … T-003, T-009, T-010, T-027 … T-041 |
| Agent A (source; W1 … W4) | `GL/Scene/GeodeLocksmithSceneTypes.swift`, `GL/Scene/GeodeLocksmithSceneCrystals.swift`, `GL/Scene/GeodeLocksmithSceneCompiler.swift`, `GL/Scene/GeodeLocksmithSceneCache.swift` | T-004, T-005, T-012, T-013, T-016, T-018, T-020, T-022 |
| Agent B (tests; W5, W6) | `GL/SceneTests/GeodeLocksmithSceneFixtures.swift`, `GL/SceneTests/GeodeLocksmithSceneTests.swift`, `GL/SceneTests/GeodeLocksmithScenePinSetTests.swift` | T-006, T-007, T-011, T-014, T-015, T-017, T-019, T-021, T-023 |
| Agent C (tests; W7, W9) | `GL/SceneTests/GeodeLocksmithSceneProbeTests.swift`, `GL/ExperienceTests/GeodeLocksmithStillTests.swift` | T-008, T-024, T-026 |
| Agent D (source; W8) | `GL/Experience/GeodeLocksmithGeometryDrawing.swift` | T-025 |

- Every test is written from the contract by another writer than its source: B and C never receive A's or D's files, and
  A and D never write a test. The lead compares the two sides at the install.
- Agents draft in scratch copies, hand each file over separately, and never build, run tests, commit, push or tick. They
  may run a scratch copy of the model. After the install a file is the lead's.
- **Shared files with other open gates**, R03-G24-04 first of all:

  | File | Rule |
  |---|---|
  | `Packages/ExperiencesRound03/Package.swift` | `git diff` is read before each build; own hunk only, staged with `git apply --cached` |
  | `.github/workflows/ci.yml` | one gate at a time; filters, line numbers and the next free letter are re-read at the edit |
  | `README.md`, `docs/automatedtesting.md` | own hunks only; `README.md` is staged as a blob (T-036), never with `git add` or `git commit -a`; at tasks time the working tree holds a foreign hunk of it |

- **Install windows:** before each install, `pgrep -fl 'xcodebuild|swift-build|swift-test|swift-frontend'` prints
  nothing and `git status --short Packages .github` shows no foreign file that the build would read half done. Nothing
  is edited while a run compiles the working tree, and no other host test runs beside a simulator run. The windows are
  W1 the pieces (T-009), W2 the scene (T-027 … T-029) and W3 the experience (T-030 … T-032).
- **Commits**, in this order: pieces, scene, experience, stills, docs, close; the CI move, if due, stands alone after
  the experience commit. Explicit paths, no trailers. `scripts/tick_task.py` commits the whole tree, so ticks go into
  the commit of their step by hand. No commit holds a pin whose value is "RECORD" (the word itself stays in the two
  tests that look for it).
- **Pushes:** each follows `python3 scripts/prepush_scan.py`, whose result is read before the push starts. The
  experience commit stays local until row 18 has compiled the iOS files (T-032), since they are empty on macOS.
- **Every other code commit** of this gate takes the argv of row 14 with its own hash as `vc-unchanged-<n>` (plan
  §Run-checks). The pieces commit is `vc-unchanged-1`; fixes and tasks of converge count on from 2. Such a commit also
  - repeats `host-scene-rN` and `pin-set-rN` when it touches `GL/Scene` or `GL/SceneTests`, comments included;
  - repeats the export and `sim-27-rN` when it touches a file that row 18 compiles, and `stills-27-rN` with
    `stills-copy-equal-27-rN` when a mesh, the camera or the drawing changed.
- **A VisualCore change stops the gate.** The plan is amended first (host suite, API baseline, seven reference steps).
- **Rules for every file:** Swift 6 strict concurrency; `///` docs with range, cost and determinism on every public
  member; plain `catch` around typed throws; loops instead of nested literals in tests; typed `Double` locals in long
  expressions; no clock (but the printed probe), random source, absolute path, e-mail- or UUID-shaped literal; GL code
  in `#if os(iOS)`; test seams of the experience target in `#if DEBUG || VISUALCORE_AUTOMATION`; no record, digest or
  part order from `Dictionary` or `Set` iteration.
- **Texts that row 12 reads**, comments included: none of the four files of `GL/Scene` holds `sin(`, `cos(`, `try!`,
  `onCutSide` or `MeshOutline.star`.
- **Not touched:** `GL/Core`, `GL/CoreTests`, `project.yml`, `Catalog/registrations.json`, any package manifest of
  `docs/apps`, `Vendor/angle`, `External/projectm-ios`. No `xcodegen generate` runs (registration is R03-G25-10's).

### Fixtures (deterministic; no seed is needed because nothing is random)

- **Curriculum:** `GeodeLocksmithCurriculum.load()`, 100 levels at start and target (200 settings), 466 witness settings
  with 366 edits.
- **Literal levels:** the ten kernel levels `r03-g25-…`, rebuilt in agent B's file because they are internal to
  `GeodeLocksmithCoreTests`; their fingerprints equal `GL/CoreTests/GeodeLocksmithGeodeTests.swift:58` … `:67`.
- **Synthetic:** the dense level (R = 3, 36 crystals, 36 targets, no lock; start `000/2/0`); the rules bound of 12 parts
  (not a level); vertex budgets 9,000, 7,000, 5,000 and 4,800 on gl-088's target; a part cap of 2; the 550 settings of
  contract §4.
- **Expected values** are the model's (`probe.txt`, 341 lines). A Swift value that differs is traced to its cause and
  recorded in research; a prediction is never replaced by the Swift output unread.

| Named scene | Setting | Parts | Vertices, rows 0 … 3 | Judgement |
|---|---|---|---|---|
| gl-093 target (still, tier 3; most crystals) | `440/3/0` | 11 | 9,690 / 7,906 / 5,578 / 4,426 | solved |
| gl-100 target (still, tier 3) | `333/1/-1` | 11 | 8,598 / 6,958 / 4,846 / 3,694 | solved |
| gl-001 target (still, pin) | `20/5/0` | 9 | 7,090 / 5,630 / 4,034 / 2,882 | solved |
| gl-021 target (still, pin) | `34/5/1` | 9 | 7,498 / 6,038 / 4,346 / 3,194 | solved |
| gl-041 target (still, pin) | `45/4/1` | 9 | 8,434 / 6,866 / 4,922 / 3,770 | solved |
| gl-061 target (still, pin) | `443/1/1` | 11 | 8,547 / 6,915 / 4,983 / 3,831 | solved |
| gl-081 target (still, pin) | `031/0/0` | 11 | 8,667 / 6,927 / 4,935 / 3,783 | solved |
| gl-001 start (still) | `30/5/0` | 10 | 7,054 / 5,594 / 3,998 / 2,846 | missing:1.0 |
| gl-003 start (still) | `20/4/1` | 10 | 7,174 / 5,750 / 4,094 / 2,942 | excess:-2.1 |
| gl-088 target (largest) | `252/5/2` | 11 | 10,311 / 8,499 / 6,099 / 4,947 | solved |
| gl-023 start (least) | `14/0/0` | 10 | 6,430 / 5,042 / 3,614 / 2,462 | missing:0.1 |
| gl-015 start (counterexample 1) | `21/5/0` | 10 | 7,258 / 5,798 / 4,154 / 3,002 | missing:2.-1 |
| `r03-g25-fx-small` solution | `43/2/1` | 9 | 6,874 / 5,486 / 3,962 / 2,810 | solved |
| `r03-g25-wide` start | `341/5/3` | 12 | 10,275 / 8,427 / 5,847 / 4,695 | missing:0.-3 |
| rules bound | — | 12 | 17,112 / 14,664 / 10,488 / 9,336 | — |

- **End-to-end scenario:** level and witness edits → `GeodeLocksmithReplay.actions` →
  `GeodeLocksmithSceneCache.snapshot` → records and digest → `GeodeLocksmithGeometryDrawing` → still, on the host up to
  the digest and on the iOS 27.2 simulator to the PNG.

### Pin rule (RECORD)

- The five scene digests (gl-001, gl-021, gl-041, gl-061, gl-081; targets, tier 0) start as "RECORD".
  `pinnedDigestsMatch` then prints `PROBE scene-digest <id> <hex>` and passes;
  `GeodeLocksmithScenePinSetTests.noDigestIsRecord` fails, so the RECORD pair skips that suite.
- **Printed twice, equal, then pinned.** The lead writes the values only after two exit-0 runs on one tree print the
  same five lines. The tick names the tree hash of `Packages/VisualCore`, since a shared builder is part of every value.
- Mesh and scene digests are compared in debug builds only (`#if DEBUG`), because the optimiser may change last bits;
  records digests hold in every build (row 22).
- A simulator digest that differs is traced and fixed, never pinned per platform.

## Phase 1: Setup

- [X] T-R03G2504-001 (lead) Install the corrected model, then take the baselines.
  - Start: free.
  - Files: `.autonomy/private/lead-scripts/g2504/` (the model, not tracked); this file (`<base>`).
  - Work: install the model as corrected by K1 and K8, run it in a scratch copy (quickstart §1) and write `<base>` into
    §Conventions. The documents already hold K1 … K8.
  - Expected: `plan_run.py` ends with `RESULT all checks passed`; `probe.txt` has 341 lines; its `memory` line reads
    `row0=659904 row3=355776`, and its SHA-256 is
    `96efc4e1da316a42c74463b5b9163137d551c46a6598ad89b73f4f55b387487d`, as in contract §8. Row 1 prints nothing;
    row 2 prints 198 public declarations, 0 undocumented.
  - Check: `baseline` (row 1): `git diff --exit-code --stat <base> -- Packages/ExperiencesRound03/GeodeLocksmith`.
  - Check: `documented-decls-before` (row 2): `python3 scripts/check_public_api.py --packages
    Packages/ExperiencesRound03/GeodeLocksmith --baseline .build/r03g2504-gl-api-before.txt --update`.
  - Requirements: none (setup).
  - Depends on: —. — Verified 2026-12-27: model ends with "all checks passed", 341 lines, SHA-256 96efc4e1…; `baseline` empty; 198 declarations, 0 undocumented.
- [X] T-R03G2504-002 (lead) Contract compile, before anyone drafts.
  - Start: free (a scratch stub stands for L5 and L6; it never enters the repository).
  - Files: scratch only.
  - Work: type-check every declaration of contracts/scene.md §1 and §2.1 and a file that uses every test-side name of
    its §7, in Swift 6 mode against the built modules.
  - Expected: no error; 51 scene and 11 experience declarations, or contract and plan are corrected first. Scratch, not
    evidence: no run-check.
  - Requirements: FR-R03G2504-001.
  - Depends on: T-R03G2504-001. — Verified 2026-12-27: every declaration of contract §1 and §2.1 and the test-side names of §7 compile in Swift 6 mode against the real modules; done by the source writer before its first file, no fault.
- [X] T-R03G2504-003 (lead) Agent briefs.
  - Start: free.
  - Files: scratch only.
  - Work: each agent gets contract, data model, the research decisions it needs, the fixtures table, the L5 and L6
    signatures of the lift contract, its files and one frozen list of the names that cross agents.
    - A owns every public name of contract §1 and the seams of §2.1.
    - B owns `GeodeLocksmithSceneFixtures`, `GeodeLocksmithSceneModel` and `GeodeLocksmithSceneTests.pinnedDigests`.
    - C owns the probe's line builder. D owns the drawing's names with `failSetupForTesting` and
      `failAfterBuildsForTesting`.
    - Core call forms used: `GeodeLocksmithGeode.readout`, `readoutHash`, `judge`, `physicalJudge`, `placed`;
      `GeodeLocksmithPuzzle.isBoard`; `GeodeLocksmithReplay.actions`; the play's `fingerprint`.
  - Expected: a name missing from contracts/scene.md is added there first. No run-check.
  - Requirements: none (setup).
  - Depends on: T-R03G2504-002. — Verified 2026-12-27: briefs given; a source writer (A, C, D) and a test writer (B).

## Phase 2: Foundational — types, solids, model and the first probe (window W1)

Nothing here needs a lift. There is no VisualCore task: the lifts are R03-G24-04's.

- [X] T-R03G2504-004 [P] (agent A) The public types.
  - Start: free.
  - Files: `GL/Scene/GeodeLocksmithSceneTypes.swift`.
  - Work: kinds, roles, part, ring pose, detail table, error, snapshot and part key of contract §1, documented; the
    memberwise initialisers internal. Data model, verbatim: "scene order is `allCases`; raw values are the words of the
    records"; "mesh closed; records integers and fixed words; (kind, index) unique"; "(96, 2, 4), (72, 1, 3), (48, 0,
    3), (24, 0, 3)"; "9 … 12 parts; drawCalls = parts; detailTier ≥ tier; `verdict` and `judgement` disagree only on a
    certified-impossible level".
  - Expected: `GeodeLocksmithSceneError` conforms to `ReasonCodedError` and `SceneBudgetFailure`; reason code
    `r3-g25.scene`.
  - Requirements: FR-R03G2504-001, FR-R03G2504-012.
  - Depends on: T-R03G2504-003. — Verified 2026-12-27: installed; the package builds.
- [X] T-R03G2504-005 (agent A) The twelve exact solids.
  - Start: free.
  - Files: `GL/Scene/GeodeLocksmithSceneCrystals.swift`.
  - Work: the recipes of contract §2.2 in thousandths of a step through `ExactPolytope` and `PolytopeMeshes.mesh`;
    `PolytopeMeshes.chamfered` for the block alone; one immutable `static let` table of `Result` values. Data model,
    verbatim: "twelve exact solids, immutable".
    A failed solid throws `.mesh(part: "<shape>", reason:)`; `rowParts` names kind and index later (T-018).
  - Expected: `solidsKeepEveryFace` (T-007) passes in T-009, row 5b.
  - Requirements: FR-R03G2504-004, FR-R03G2504-009.
  - Depends on: T-R03G2504-004. — Verified 2026-12-27: `pieces` 3 tests, `probe` equal to the model.
- [X] T-R03G2504-006 [P] (agent B) Fixtures, the independent model and the shared walks.
  - Start: free (the model has its own layout formula from C1 and calls neither the scene target nor `HexLayout`).
  - Files: `GL/SceneTests/GeodeLocksmithSceneFixtures.swift`.
  - Work: `GeodeLocksmithSceneFixtures` (ten literal levels, the dense level, the 550 settings) and
    `GeodeLocksmithSceneModel` (rules, layout, counts and records again, from contract §2 … §4). The walks over 800
    scenes, 366 edits and the cache keys come with T-011, because they compile scenes; each is computed once per
    process with one Dispatch job per level, and no mesh is kept.
  - Expected: no test recomputes a walk.
  - Requirements: FR-R03G2504-006, SC-R03G2504-001, SC-R03G2504-004.
  - Depends on: T-R03G2504-003. — Verified 2026-12-27: installed; `pieces` exit 0.
- [X] T-R03G2504-007 (agent B) The three tests that need no placed part.
  - Start: free.
  - Files: `GL/SceneTests/GeodeLocksmithSceneTests.swift` (its first version).
  - Work:
    - `fixturesMatchTheKernel`: ten judgement digests; readouts `dce7103b…`, `c28f5afb…` and `b8d0269b…` of
      `r03-g25-fx-small` at `51/1/1`, `43/2/1` and `43/1/1`.
    - `modelReproducesTheCommittedFacts`: 60 levels with R = 2 and 40 with R = 3, 366 edits (195 ring turns, 86 cut
      turns, 85 shifts), 466 settings, all 100 witnesses end `solved`, 94 starts `missing` and 6 `excess`.
    - `solidsKeepEveryFace`: counts, faces, heights and reach of contract §2.2 for four shapes and three bevel levels;
      every half-space keeps a face; closed; at most 30 cuts.
  - Expected: they pass in T-009, row 5b.
  - Requirements: FR-R03G2504-004, FR-R03G2504-009, SC-R03G2504-003; US3-2.
  - Depends on: T-R03G2504-006. — Verified 2026-12-27: `pieces`: 3 tests. The ten "fingerprints" are the judgement digests of the kernel tests (D1).
- [X] T-R03G2504-008 [P] (agent C) The probe's phase 1.
  - Start: free.
  - Files: `GL/SceneTests/GeodeLocksmithSceneProbeTests.swift`.
  - Work: the serialized suite `GeodeLocksmithSceneProbeTests` with `piecesAndRulesBound`. It builds the 18 pieces and
    the 12 rules-bound parts per row from the shared builders alone, validates each as closed and prints the 4 `PROBE
    piece` and 4 `PROBE rules_bound` lines of contract §8. A thrown error prints `PROBE error <text>`. It uses no
    fixture name and no name of the scene target; its helpers are `fileprivate`.
  - Expected: 8 lines equal to lines 1 … 8 of `probe.txt`.
  - Requirements: FR-R03G2504-008, FR-R03G2504-009, FR-R03G2504-010.
  - Depends on: T-R03G2504-003. — Verified 2026-12-27: `probe` exit 0, 8 lines.
- [X] T-R03G2504-009 (lead) W1: install the pieces, compare the probe, commit.
  - Start: free.
  - Files: `Packages/ExperiencesRound03/Package.swift` (product and target `GeodeLocksmithScene`, test target
    `GeodeLocksmithSceneTests`, as in plan §Package.swift); the files of T-004 … T-008.
  - Work: install; run row 5b, the three tests of T-007; run row 5; compare its `^PROBE ` lines with the first 8 of
    `probe.txt` by `diff` (a shell step). Commit the manifest hunk, five files and ticks; then `vc-unchanged-1`; scan;
    push. T-005 and T-007 are ticked only after row 5b was read.
  - Expected: row 5b runs 3 tests; row 5 runs 1 test; `diff` prints nothing; rules bound 17,112 / 9,360, 14,664 / 7,968,
    10,488 / 5,280 and 9,336 / 4,752, largest part 5,184; no `PROBE error`. A difference stops the work until it is
    traced. `vc-unchanged-1` prints nothing.
  - Check: `pieces` (row 5b): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    GeodeLocksmithSceneTests.GeodeLocksmithSceneTests`.
  - Check: `probe` (row 5): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    GeodeLocksmithSceneProbeTests`.
  - Check: `vc-unchanged-1` (form of row 14): `git diff --exit-code --stat <pieces commit>^ <pieces commit> --
    Packages/VisualCore Packages/VisualCoreRendering docs/api`.
  - Requirements: FR-R03G2504-008, FR-R03G2504-009, FR-R03G2504-010; US3-2.
  - Depends on: T-R03G2504-005, T-R03G2504-007, T-R03G2504-008. — Verified 2026-12-27: `pieces` 3 tests; `probe` 8 lines equal lines 1 to 8 of the model; `vc-unchanged-1` empty for a4217a993.

## Phase 3: Adoption check (opens everything that waits)

- [X] T-R03G2504-010 (lead) The six lifts are in HEAD, and this game's stored digests stayed.
  - Start: **waits for L1, L2, L3, L4, L5 and L6**: R03-G24-04's lift commit with this game's forwards.
  - Files: none.
  - Work: row 3, then row 4. Compare the installed signatures of L5 and L6 with contract §6; a changed name is written
    into the contract and the briefs before any install. Read in R03-G24-04's ledger records that its API baseline and
    reference regression passed. Its row 8b (`documented-decls-gl`) shows that this game kept its 198 declarations.
    Write the lift commit into §Conventions.
  - Expected: row 3 prints **each of its seven patterns** at least once (exit 0 holds for one); row 4 prints 191 tests
    in 14 suites. If a pattern is missing, stop: the box stays open and no local copy is written.
  - Check: `lift-in-head` (row 3): `git grep -n -F -e "enum HexLayout" -e "func nearest(_ meshes" -e "func
    standsInPlace(" -e "func facetIndex(" -e "func images(of cells" -e "func locked(" -e "stamped:" HEAD --
    Packages/VisualCore/Sources` (each pattern is one argument on one line).
  - Check: `host-core` (row 4): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    GeodeLocksmithCoreTests`.
  - Requirements: none (prerequisite; spec C9, Q2).
  - Depends on: T-R03G2404-010 and T-R03G2404-011 of R03-G24-04; T-R03G2504-001. — Verified 2026-12-27: `lift-in-head` prints each of the seven patterns; `host-core` 191 tests in 14 suites; names and signatures equal contract §6; lift commit 2e6c46214, regression 7 of 7.

## Phase 4: US1 — Every setting becomes a scene (P1, MVP)

**Goal:** level, setting and tier become one scene with the eight part kinds in order.

**Independent test:** the 100 levels compile at start and target on every tier with the parts, records and counts of
the independent model.

- [X] T-R03G2504-011 [P] [US1] (agent B) US1's tests, written before T-012 and T-013 are installed.
  - Start: waits for L5 (the walks call the compiler).
  - Files: `GL/SceneTests/GeodeLocksmithSceneTests.swift`, `GL/SceneTests/GeodeLocksmithSceneFixtures.swift` (walks).
  - Work:
    - `placementFollowsTheLayout`: every crystal within 0.2802 of its cell; stud and cut places; block frames, seat
      and fault places and the verdict's radius (contract §7, A11); `cellCentre`, `cutEnds`; the camera has yaw 0, pitch
      1.1 and the shared target, distance and field of view.
    - `curriculumMatchesTheModel`: 800 scenes with 9 or 10 parts for R = 2 and 11 or 12 for R = 3, counts, records,
      closed, in budget, falling rows, ring and cut poses equal to the setting, one sphere per R (radius 3.459046 and
      4.457017) with every vertex inside to 1e-9; row sums 1,568,316 / 1,262,372 / 899,420 / 669,020; the fixtures
      table.
    - `standingCrystalsAreTheKey`: the cells with `+` are the kernel's key in all 200 settings, and on rows 0 and 3 the
      height of each crystal in the mesh says the same (contract §7; 97 full and 103 stub blocks have equal counts).
    - `stepsChangeOnlyTheirParts`: over 366 edits shell 195, crystals 467, cut 171, verdict 104, fault 159; geode,
      druse and seats 0; gl-053 and gl-080, whose ring 2 is locked, are among them, and so are the two witness settings
      with an empty key (gl-060 at `13/5/-2`, gl-086 at `334/2/-3`): stubs only, `missing`.
    - `gapsAtEveryCut`: 72 cuts, 30 for R = 2 and 42 for R = 3, with the bounds of contract §7, the end
      triangles to the core marks included.
    - `endsStayOnTheRim`: at every cut, ±R included, both triangle middles lie on the rim's middle line and both tips
      point to the kept side.
    - `counterexamples`: gl-015 at `21/5/0` has a stub on 2.-1 (20 settings of this kind); gl-001's start draws the
      unwanted 0.1 beside `missing:1.0` (91 starts); gl-002 from `51/4/2` to `51/4/1` moves the ridge with an equal key
      (16 edits).
  - Expected: they pass in T-027.
  - Requirements: FR-R03G2504-002, FR-R03G2504-003, FR-R03G2504-004, FR-R03G2504-005, FR-R03G2504-006,
    FR-R03G2504-007, SC-R03G2504-001, SC-R03G2504-002, SC-R03G2504-003, SC-R03G2504-007; US1-1, US1-2, US1-3; E1 … E5,
    E8.
  - Depends on: T-R03G2504-007, T-R03G2504-010. — Verified 2026-12-27: installed with T-027; `host-scene-r2` exit 0, 27 tests.
- [X] T-R03G2504-012 [P] [US1] (agent A) Places, camera and the level-only parts.
  - Start: waits for L5.
  - Files: `GL/Scene/GeodeLocksmithSceneCompiler.swift`.
  - Work: `cellCentre`, `cutFrame`, `cutEnds`, `camera`; `geodeMesh` (floor, core, rim, crust), `druseMesh`,
    `seatsMesh` with the pieces, sizes and merge order of contract §2.5. Every place comes through `HexLayout`; one
    `Mesh.framed` per crystal, scale 0.001.
  - Expected: `placementFollowsTheLayout` and the level-only half of `curriculumMatchesTheModel` pass in T-027.
  - Requirements: FR-R03G2504-002, FR-R03G2504-003, FR-R03G2504-007.
  - Depends on: T-R03G2504-005, T-R03G2504-010. — Verified 2026-12-27: installed with T-027; `host-scene-r2` exit 0, 27 tests.
- [X] T-R03G2504-013 [US1] (agent A) Shells, crystals, cut, verdict and fault.
  - Start: waits for L5.
  - Files: `GL/Scene/GeodeLocksmithSceneCompiler.swift`.
  - Work: `shellMesh` with its stud, `crystalsMesh` (a block turns with its ring, a pointed crystal keeps turn 0),
    `cutMesh`, `verdictMesh`, `faultMesh`. The two stars come from `MeshOutline.polar` from 0. One
    `GeodeLocksmithGeode.readout` per snapshot names placed cells, key and judgement; the scene has no side test.
  - Expected: the remaining tests of T-011 pass in T-027.
  - Requirements: FR-R03G2504-003, FR-R03G2504-004, FR-R03G2504-005, FR-R03G2504-006.
  - Depends on: T-R03G2504-012. — Verified 2026-12-27: installed with T-027; `host-scene-r2` exit 0, 27 tests.
- [X] T-R03G2504-014 [US1] (agent B) `readabilityFloors`.
  - Start: waits for L5 and **L6**.
  - Files: `GL/SceneTests/GeodeLocksmithSceneTests.swift`.
  - Work: 200 settings on rows 0 and 3 at 256 × 256 through `ProjectedCoverage.nearest`, one Dispatch job per level. The
    meshes are the rim alone (vertices 72 ..< 216, triangles 40 ..< 112 of the geode part), seats, shells, crystals,
    cut, verdict and fault. Count pixels per piece by the triangle index and contract §2.5; each end triangle on its
    own. Print every least value as `PROBE readability …`.
  - Expected: it passes in T-027 with the floors standing crystal 90, stub 45, seat 50, verdict 70, fault mark 28, ridge
    100, each end triangle 28, stud 6. The model's least values are 113, 58, 65, 88, 35, 136, 36 and 9 on row 0 and 116,
    72, 65, 88, 35, 136, 36 and 8 on row 3.
  - Requirements: SC-R03G2504-006.
  - Depends on: T-R03G2504-011. — Verified 2026-12-27: installed with T-027; `host-scene-r2` exit 0, 27 tests.

## Phase 5: US2 — Bounded geometry on every tier (P1)

**Goal:** every scene fits its tier's "Crystal solids" budget.

**Independent test:** the batch plan of the 200 settings on every tier is within budget, and vertices fall from row to
row (`curriculumMatchesTheModel`, T-011).

- [X] T-R03G2504-015 [US2] (agent B) US2's tests.
  - Start: waits for L5; the visible pixels of `denseGeode` also wait for L6.
  - Files: `GL/SceneTests/GeodeLocksmithSceneTests.swift`.
  - Work:
    - `stepDownAndRefusal`: gl-088's target on tier 0 with vertex budgets 9,000 → row 1 (8,499), 7,000 → row 2 (6,099),
      5,000 → row 3 (4,947), 4,800 → `.budget(tier: 0, vertices: 4947)`; no part or rule element is dropped. The four
      budgets of `FamilyBudget.round3(.crystalSolids, tier:)` hold 262,144, 157,286, 91,750 and 52,428 vertices.
    - `denseGeode` (contract §7): at `000/2/0` 21 stand and 15 are stubs, 12 parts, 16,023 vertices and 8,730 triangles
      on row 0, `missing:-3.1`; at `000/0/3` all 36 stand, 11 parts, 16,959 and 9,328, `solved`; at `100/2/0` the
      crystal records and meshes equal those of `000/2/0` while the stud of ring 1 moved; at the first two settings, on
      rows 0 and 3, every standing crystal, stub and seat keeps its floor of SC-R03G2504-006 (model: 122, 64, 73).
  - Expected: they pass in T-027.
  - Requirements: FR-R03G2504-003, FR-R03G2504-008, SC-R03G2504-002; US2-1, US2-2, US2-3; E6, E7.
  - Depends on: T-R03G2504-014. — Verified 2026-12-27: installed with T-027; `host-scene-r2` exit 0, 27 tests.
- [X] T-R03G2504-016 [US2] (agent A) Detail rows, budget and step-down.
  - Start: waits for L5 (it plans placed parts).
  - Files: `GL/Scene/GeodeLocksmithSceneCompiler.swift`, `GL/Scene/GeodeLocksmithSceneCache.swift`.
  - Work: the budget lookup and `SceneRowPlan.firstFitting` over 4 rows from the tier's own row down; the internal
    `snapshot(setting:tier:budget:)`. Data model, verbatim: "vertices per scene, rows 0 … 3 | 17,112 / 14,664 / 10,488 /
    9,336"; "parts, draw calls | 12 of 32".
  - Expected: T-015's tests pass in T-027.
  - Requirements: FR-R03G2504-008.
  - Depends on: T-R03G2504-013. — Verified 2026-12-27: installed with T-027; `host-scene-r2` exit 0, 27 tests.

## Phase 6: US3 — Well-formed meshes (P1)

**Goal:** every part is closed, manifold and consistently wound.

**Independent test:** the shared validation with closure required finds no problem in any part of any compiled scene
(`curriculumMatchesTheModel`; the solids in `solidsKeepEveryFace`, T-007).

- [X] T-R03G2504-017 [US3] (agent B) `piecesMatchTheTable`.
  - Start: waits for L5 (seats, druse, studs and crystals are placed).
  - Files: `GL/SceneTests/GeodeLocksmithSceneTests.swift`.
  - Work: every piece of contract §2.5 through the seams on four rows: vertices, triangles, merge order and the first
    vertex of each piece as the sum of the counts before it; no two pieces of a part share a position; every part has 0
    boundary edges.
  - Expected: it passes in T-027.
  - Requirements: FR-R03G2504-009, SC-R03G2504-003; US3-1, US3-2.
  - Depends on: T-R03G2504-015. — Verified 2026-12-27: installed with T-027; `host-scene-r2` exit 0, 27 tests.
- [X] T-R03G2504-018 [US3] (agent A) Closure, builder errors and bounds.
  - Start: waits for L5.
  - Files: `GL/Scene/GeodeLocksmithSceneCompiler.swift`.
  - Work: every part goes through `SceneMeshBuild.closed`; a failure becomes `.mesh(part: "<kind> <index>", reason:)`,
    a failed solid too: druse and crystals are built first, a `.mesh` error of theirs is renamed, and the finished mesh
    goes to `closed` (contract §2.2); the sphere comes from `MeshBounds.sphere(enclosing: [geode])`.
  - Expected: T-017's test and the sphere of T-011 pass in T-027.
  - Requirements: FR-R03G2504-001, FR-R03G2504-002, FR-R03G2504-009.
  - Depends on: T-R03G2504-016. — Verified 2026-12-27: installed with T-027; `host-scene-r2` exit 0, 27 tests.

## Phase 7: US4 — The same scene everywhere, separate from the truth (P1)

**Goal:** equal inputs give equal scenes, every record is the kernel's, and nothing changes the play state.

**Independent test:** five pinned scene digests and all records digests are equal on the host and iOS 27.2 in debug; the
play fingerprint is unchanged.

- [X] T-R03G2504-019 [US4] (agent B) The refusals.
  - Start: `refusalPopulation` is free (it calls only `boardReason` and `isBoard`); `refusalOrder` waits for L5, because
    it calls `compile`.
  - Files: `GL/SceneTests/GeodeLocksmithSceneTests.swift`.
  - Work:
    - `refusalPopulation`: the 550 settings of contract §4: 382 boards, 30 `rings`, 68 `turn`, 30 `normal`, 30
      `offset`, 10 `locked`; `boardReason` is nil exactly where `isBoard` holds.
    - `refusalOrder`: tier −1 and 4, and one input per reason, each `r3-g25.scene`; the first failing check wins; a
      fresh cache still has 0 `levelBuilds` and 0 `partBuilds`, and the play fingerprint is unchanged.
    - The eight rows of spec §Reasons that cannot fire are mapped to their tests in a comment table.
  - Expected: they pass in T-027.
  - Requirements: FR-R03G2504-012, SC-R03G2504-007; E10.
  - Depends on: T-R03G2504-007; for `refusalOrder` also T-R03G2504-010. — Verified 2026-12-27: installed with T-027; `host-scene-r2` exit 0, 27 tests.
- [X] T-R03G2504-020 [US4] (agent A) Validation and the record texts.
  - Start: free (integers only; it is the first part of the file that T-012 continues).
  - Files: `GL/Scene/GeodeLocksmithSceneCompiler.swift`.
  - Work: `validate` and `boardReason` in the order of contract §4; `shellText`, `crystalsText` and the texts of the
    other kinds of contract §3. The snapshot's digests stand in T-004.
  - Expected: `refusalPopulation` passes in T-027.
  - Requirements: FR-R03G2504-001, FR-R03G2504-006, FR-R03G2504-012.
  - Depends on: T-R03G2504-004. — Verified 2026-12-27: installed with T-027; `host-scene-r2` exit 0, 27 tests.
- [X] T-R03G2504-021 [US4] (agent B) Records, cache, replay and the play state.
  - Start: waits for L5.
  - Files: `GL/SceneTests/GeodeLocksmithSceneTests.swift`.
  - Work:
    - `recordsDigestOfTheCurriculum`: `81412dcf96f5a3323b0c1d377e50b91162dbc9d22896534daf8ab4ea91bcbcf6` over 200
      texts, and `cb7c26555619851ac32972a18034259d7d81b942fadcc72b9e1201365aae11a4` for `r03-g25-fx-small` at `43/2/1`.
      It reads no pin, so row 22 runs it in release too.
    - `replayTwice`: the witnesses of the five pinned levels (23 settings), tier 3, compiled twice and equal; each ends
      on `solved`.
    - `cacheEqualsFreshAndCounts`: a cached snapshot equals a fresh one; `levelBuilds` once per row, `partBuilds` once
      per key; 1,408 keys on one row, at most 24 for one level, at most 84 on four rows.
    - `evictionRebuildsEqual`: part limit 2; an evicted part is built again and is equal.
    - `impossibleLevelsStayPhysical`: the three `r03-g25-cx-…` levels compile; the last line reads `judgement
      impossible`, verdict and fault stay physical.
    - `compilingLeavesThePlayStateAlone`: the play fingerprint before and after.
  - Expected: they pass in T-027.
  - Requirements: FR-R03G2504-001, FR-R03G2504-006, FR-R03G2504-010, FR-R03G2504-011, SC-R03G2504-004; US4-1, US4-2,
    US4-3; E9.
  - Depends on: T-R03G2504-017, T-R03G2504-019. — Verified 2026-12-27: installed with T-027; `host-scene-r2` exit 0, 27 tests.
- [X] T-R03G2504-022 [US4] (agent A) The cache and the snapshot.
  - Start: waits for L5.
  - Files: `GL/Scene/GeodeLocksmithSceneCache.swift`.
  - Work: validation → budget → one readout → rows; geode, druse and seats once per row; shell, crystals and cut in
    `MeshCache(maxEntries: 256)` under the packed key of contract §5, the cut without a row; verdict and fault per
    snapshot. `compile` and `snapshot` share one path. `MeshCache` loses the error type: a plain `catch` passes a
    `GeodeLocksmithSceneError` on. Data model, verbatim: "one level per cache; 256 keyed parts".
  - Expected: T-021's tests pass in T-027.
  - Requirements: FR-R03G2504-001, FR-R03G2504-010, FR-R03G2504-011.
  - Depends on: T-R03G2504-018, T-R03G2504-020. — Verified 2026-12-27: installed with T-027; `host-scene-r2` exit 0, 27 tests.
- [X] T-R03G2504-023 [US4] (agent B) The pins and the compile-time probe.
  - Start: waits for L5.
  - Files: `GL/SceneTests/GeodeLocksmithSceneTests.swift`, `GL/SceneTests/GeodeLocksmithScenePinSetTests.swift`.
  - Work: `pinnedDigestsMatch` with five "RECORD" values, compared under `#if DEBUG`;
    `probeCompileTimeOfTheLargestLevel` (gl-088's target, tier 0; prints `PROBE compile-ms <value>`, asserts no time);
    `GeodeLocksmithScenePinSetTests` with `noDigestIsRecord`.
  - Expected: agent B's file holds 24 scene tests with the names of contract §7; the pin suite holds 1.
  - Requirements: FR-R03G2504-011, SC-R03G2504-005, SC-R03G2504-008; US4-1.
  - Depends on: T-R03G2504-021. — Verified 2026-12-27: installed with T-027; `host-scene-r2` exit 0, 27 tests.
- [X] T-R03G2504-024 [US4] (agent C) The probe's phase 2, drafted on a copy of the installed file.
  - Start: waits for L5.
  - Files: `GL/SceneTests/GeodeLocksmithSceneProbeTests.swift`.
  - Work: `probeLines` prints the 341 lines of contract §8 once, in order, from agent B's walks. The `memory` line is
    the sum of `Mesh.byteSize` over the rules-bound parts of rows 0 and 3: 659,904 and 355,776. `piecesAndRulesBound`
    builds its pieces again through the seams and now prints only a difference, as `PROBE error …`.
  - Expected: 2 tests; row 10 agrees with `probe.txt` in T-029.
  - Requirements: FR-R03G2504-010, SC-R03G2504-001, SC-R03G2504-004.
  - Depends on: T-R03G2504-009, T-R03G2504-011. — Verified 2026-12-27: `probe-r2` exit 0, 2 tests; its 341 lines equal `probe.txt`.

## Phase 8: US5 — Real stills from the GL renderer (P2)

**Goal:** the meshes are drawn by the existing GL path and kept as frames.

**Independent test:** nine settings drawn off screen on iOS 27.2 meet both measures of spec §GL-still acceptance and are
kept as PNGs with their SHA-256.

- [X] T-R03G2504-025 [P] [US5] (agent D) The drawing.
  - Start: free (it reads a finished snapshot and needs only T-004's types and the camera's signature).
  - Files: `GL/Experience/GeodeLocksmithGeometryDrawing.swift` (`#if os(iOS)`, `@MainActor`).
  - Work: the public members of contract §1 over `PartMeshDrawing<GeodeLocksmithScenePartKey>`, the eight colours of
    spec §GL-still acceptance, the camera at the aspect of the context, `MemoryWarningObserver`, `ClearColorScene`,
    `GLState.resetForVisualCore`, the internal `partBuilds` and the two guarded failure seams. No GLSL.
  - Expected: T-026's tests pass in T-033.
  - Requirements: FR-R03G2504-011, SC-R03G2504-006.
  - Depends on: T-R03G2504-004. — Verified 2026-12-27: compiled for iOS 27.2 by `sim-build`, exit 0.
- [X] T-R03G2504-026 [US5] (agent C) The still tests.
  - Start: waits for L5 (snapshots); `everyKindIsSeen` also waits for **L6**.
  - Files: `GL/ExperienceTests/GeodeLocksmithStillTests.swift` (`#if os(iOS)`, serialized, `@MainActor`).
  - Work:
    - `stillsMatchTheCPUCoverage`: the nine stills of the spec in its order, gl-093 first, 256 × 256, black, through
      `RenderHost.renderOffscreen`; `gpuParts` 11, 11, 9, 9, 9, 11, 11, 10, 10; at least 95 % of the
      `ProjectedCoverage` pixels lit within 1 px, at most 2 % stray; the play fingerprint unchanged; prints `PROBE still
      …` and `PROBE still-coverage …`; writes a PNG only when the switch names a folder.
    - `everyKindIsSeen`: each still again without the parts of one kind, same camera. Of the pixels where `nearest`,
      given the whole parts, has that kind in front, there is at least one, and at least half differ in a colour
      channel; prints `PROBE still-kind …`.
    - `releaseAndRebuild`: `releaseGPU()`, a memory warning and a new context each leave 0 renderers; the next frame is
      rebuilt from the CPU snapshot with equal pixels. `update` from gl-001's start to its target raises `partBuilds`
      by the number of new or different meshes, and an equal snapshot by 0.
    - `failureDrawsNothingPartial`: a forced setup and a forced build failure set `failureReason`, leave 0 renderers and
      show only the clear colour; the play fingerprint is unchanged.
  - Expected: they pass in T-033.
  - Requirements: FR-R03G2504-011, SC-R03G2504-006; US4-2, US5-1, US5-2, US5-3; E11.
  - Depends on: T-R03G2504-024. — Verified 2026-12-27: compiled for iOS 27.2 by `sim-build`, exit 0; the run is T-033.

## Phase 9: Host install, pins and commits (windows W2 and W3)

- [X] T-R03G2504-027 (lead) W2: install the scene.
  - Start: waits for L5 and L6.
  - Files: the four source and four test files of `GL/Scene` and `GL/SceneTests`.
  - Work: compare every cross-agent name with the frozen list, then install. Time the first run.
  - Expected: 26 tests (24 scene, 2 probe); five `PROBE scene-digest` lines; every least value of `readabilityFloors`
    printed. The host time is read against the target of 30 s (plan R4) and never asserted; no run passes 540 s.
  - Check: `host-scene` (row 6): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    GeodeLocksmithSceneTests --skip GeodeLocksmithScenePinSetTests`.
  - Requirements: FR-R03G2504-001, SC-R03G2504-001, SC-R03G2504-002, SC-R03G2504-003, SC-R03G2504-004,
    SC-R03G2504-006, SC-R03G2504-007.
  - Depends on: T-R03G2504-010, T-R03G2504-022, T-R03G2504-023, T-R03G2504-024. — Verified 2026-12-27: `host-scene` exit 0, 26 tests in 56 s; every floor of `readabilityFloors` held. The bound from an end triangle to the core marks is corrected to 1.765 (1.785 was the disc).
- [X] T-R03G2504-028 (lead) The pins (pin rule).
  - Start: waits for L5 and L6 (through T-027).
  - Files: `GL/SceneTests/GeodeLocksmithSceneTests.swift` (the five values of `pinnedDigests` only).
  - Work: run `host-scene-a2` on the same tree; when both logs hold the same five digests, write them in. Only then
    start rows 8 and 9.
  - Expected: 26 tests, then 27, then 1; three runs with one set of digests; no "RECORD" is left.
  - Check: `host-scene-a2` (row 7): the argv of row 6.
  - Check: `host-scene-r2` (row 8): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    GeodeLocksmithSceneTests`.
  - Check: `pin-set` (row 9): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    GeodeLocksmithScenePinSetTests`.
  - Requirements: FR-R03G2504-011, SC-R03G2504-005; US4-1.
  - Depends on: T-R03G2504-027. — Verified 2026-12-27: `host-scene`, `-a2` and `-r2` hold one set of five digests; `pin-set` 1 test; no "RECORD" is left.
- [X] T-R03G2504-029 (lead) The full probe, the copy check and the scene commit.
  - Start: waits for L5 and L6 (through T-028).
  - Files: contracts/scene.md and data-model.md (installed names); the scene commit.
  - Work: compare the whole `^PROBE ` output of row 10 with `probe.txt` by the `diff` of quickstart §4. Read the scene
    diff for a force unwrap or `fatalError` and for its imports: no Rendering, UIKit or clock. Commit, then row 14;
    scan; push. The record of row 14 goes into the next commit.
  - Expected: 2 tests and an empty `diff` over 341 lines; row 12 prints all four file names; row 14 prints nothing.
  - Check: `probe-r2` (row 10): the argv of row 5.
  - Check: `no-copy` (row 12): `git grep --no-index -L -F -e "sin(" -e "cos(" -e "try!" -e "onCutSide" -e
    "MeshOutline.star" -- Packages/ExperiencesRound03/GeodeLocksmith/Scene/GeodeLocksmithSceneTypes.swift
    Packages/ExperiencesRound03/GeodeLocksmith/Scene/GeodeLocksmithSceneCrystals.swift
    Packages/ExperiencesRound03/GeodeLocksmith/Scene/GeodeLocksmithSceneCompiler.swift
    Packages/ExperiencesRound03/GeodeLocksmith/Scene/GeodeLocksmithSceneCache.swift`.
  - Check: `vc-unchanged-scene` (row 14): `git diff --exit-code --stat <scene commit>^ <scene commit> --
    Packages/VisualCore Packages/VisualCoreRendering docs/api`.
  - Requirements: FR-R03G2504-006, FR-R03G2504-010, SC-R03G2504-004.
  - Depends on: T-R03G2504-028. — Verified 2026-12-27: `probe-r2` 341 lines, empty diff; `no-copy` prints all four names; scene commit ede332bda, `vc-unchanged-scene` empty.
- [X] T-R03G2504-030 (lead) W3: install the experience and commit it.
  - Start: waits for L5 and L6 (through T-029).
  - Files: `Packages/ExperiencesRound03/Package.swift` (product and target `GeodeLocksmithExperience`, test target
    `GeodeLocksmithExperienceTests`); the files of T-025 and T-026.
  - Work: compare C's and D's names with each other and with the installed scene; install; row 11; commit; rows 15 and
    16. Do not push: on macOS both files are empty, so nothing has compiled them yet.
  - Expected: rows 11 and 16 exit 0; row 15 prints nothing.
  - Check: `build-tests` (row 11): `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests`.
  - Check: `vc-unchanged-experience` (row 15): the argv of row 14 with the experience commit's hash.
  - Check: `api-baseline` (row 16): `python3 scripts/check_public_api.py`.
  - Requirements: FR-R03G2504-011.
  - Depends on: T-R03G2504-025, T-R03G2504-026, T-R03G2504-029. — Verified 2026-12-27: `build-tests` and `api-baseline` exit 0; drawing commit 49f407450, `vc-unchanged-experience` empty.
- [ ] T-R03G2504-031 (lead) The CI group, measured on the committed tree, alone (clarify Q3, plan §CI).
  - Start: waits for R03-G24-04's `ci.yml` commit (T-R03G2404-037: Snowflake Foundry from group a to h).
  - Files: `.github/workflows/ci.yml` and `docs/automatedtesting.md`, only if the move is due.
  - Work: read group a's filter again. Up to 432 s: no edit, and F1 and F2 are not run. Above it, or stopped at 540 s:
    make the edit of plan §CI with the measured seconds and the next free letter, commit it alone, run F1 and F2. If
    R03-G24-04 took the letter i for a ninth group, this game takes the next one, and F1 is renamed.
  - Expected: every touched group mirrors in at most 432 s, and no game is lost from the union of the filters.
  - Check: `ci-mirror-a` (row 23): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter <group
    a's filter, re-read>`.
  - Conditional: `ci-mirror-i` (row F1): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    GeodeLocksmith`.
  - Conditional: `ci-mirror-a-r2` (row F2): row 23 with the new filter.
  - Requirements: none (CI capacity).
  - Depends on: T-R03G2504-030.

## Phase 10: The simulator and the stills (iOS 27.2 only)

- [X] T-R03G2504-032 (lead) The first iOS compile, then the push.
  - Start: waits for L5 and L6 (through T-030).
  - Files: `<export>` only.
  - Work: replace `<export>` with `git archive HEAD`; clone the prebuilt ANGLE frameworks into it; row 18. A compile
    error is fixed in a new commit, and the export is replaced. When row 18 exits 0, run the pre-push scan, read its
    result and push.
  - Expected: exit 0; the drawing and the still tests compile for iOS 27.2 before either is on `origin/main`.
  - Check: `sim-build` (row 18): `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
    --scheme ExperiencesRound03-Package --destination sim-27.2 --action build-for-testing`.
  - Requirements: FR-R03G2504-011.
  - Depends on: T-R03G2504-030 (not T-031, so that a late `ci.yml` commit does not hold up the simulator). — Verified 2026-12-27: `sim-build` exit 0 at 49f407450; scan of 21 commits 0 findings, pushed as 8cc9ff2b0.
- [X] T-R03G2504-033 (lead) The one simulator pass, alone.
  - Start: waits for L5 and L6 (through T-032).
  - Files: none.
  - Work: the still switch is unset. The tick names the exported commit and the tree hashes of
    `Packages/ExperiencesRound03`, `Packages/VisualCore` and `Packages/VisualCoreRendering`.
  - Expected: 27 scene and 4 still tests; five scene digests equal the pins; the 341 promised lines equal `probe.txt`
    (the command of quickstart §6 leaves the other `PROBE` lines out);
    coverage at least 95 %, stray at most 2 %; no PNG written.
  - Check: `sim-27` (row 19): `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
    --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing GeodeLocksmithSceneTests
    GeodeLocksmithExperienceTests --result-name r03g2504-sim-27`.
  - Requirements: FR-R03G2504-011, SC-R03G2504-005, SC-R03G2504-006; US4-1, US4-2, US5-1, US5-2, US5-3; E11.
  - Depends on: T-R03G2504-032. — Verified 2026-12-27: `sim-27` exit 0 at 49f407450: 27 scene and 4 still tests; five digests equal the pins; all 341 promised lines equal `probe.txt`; coverage 100 %, stray 0 %; no PNG written.
- [X] T-R03G2504-034 (lead) The nine stills, looked at.
  - Start: waits for L5 and L6 (through T-033).
  - Files: `docs/apps/geode-locksmith/stills/ios27/` (nine PNGs, `SHA256SUMS`).
  - Work: export the still switch for row 20 alone, then unset it. Copy the PNGs, write `SHA256SUMS`, run row 21.
    **Open and look at each of the nine pictures**, gl-093 first: can each of its 19 crystals be told as standing or
    cleaved? Then gl-001 at its start: the stub in a hexagon must not look like a match. The tick says what was seen in
    each. The stud is a dot; that is handed over, not a fault here. If gl-093 or gl-100 misses a floor, clarify Q5 names
    the way out. Commit PNGs, sums, records and ticks; scan; push.
  - Expected: 4 tests; the hashes of rows 19 and 20 and of `SHA256SUMS` agree; row 21 prints worst 0/255 over 9 stills.
    A missing or misplaced shape stops the commit.
  - Check: `stills-27` (row 20): `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
    --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing
    GeodeLocksmithExperienceTests/GeodeLocksmithStillTests --result-name r03g2504-stills-27`.
  - Check: `stills-copy-equal-27` (row 21): `python3 scripts/compare_stills.py --a
    docs/apps/geode-locksmith/stills/ios27 --b <export>/docs/apps/geode-locksmith/stills/ios27 --limit 0`.
  - Requirements: SC-R03G2504-006; US5-1, US5-2.
  - Depends on: T-R03G2504-033. — Verified 2026-12-27: `stills-27` 4 tests; `stills-copy-equal-27` 0/255 over 9. Seen: gl-001-start, the stub in its hexagon shows the grey triangle and no match; gl-003-start, the star marks the excess crystal; gl-001, -021, -041, -061, -081, every crystal told at once, a disc says solved; gl-093, 17 of 19 told at once, the two standing blocks only by height and ring; gl-100, blocks tell better. No shape missing. The finding goes to R03-G25-05 (plan §Risks handed to later gates).

## Phase 11: Polish, evidence and close

Every task of this phase waits for L5 and L6 through T-034.

- [X] T-R03G2504-035 (lead) Declarations, slow expressions, the release build and the release run.
  - Start: waits (through T-034).
  - Files: contracts/scene.md, if a name or the count differs.
  - Work: before row 17 the module's build folders under `.build-typecheck` are removed and the new object files are
    counted. Search its log for a warning with a Geode Locksmith file name; the iOS files are outside that build.
    Read row 22's printed time.
  - Expected: about 260 public declarations (198 + 51 + 11), 0 undocumented; no slow expression in a file of this gate;
    row 22b exits 0 without `VISUALCORE_AUTOMATION`; row 22 runs 2 tests, the records digest `81412dcf…` holds in
    release, and `PROBE compile-ms <value>` is read against 50 ms. A higher value is a finding in the tick, not a failed
    test.
  - Check: `documented-decls` (row 13): `python3 scripts/check_public_api.py --packages
    Packages/ExperiencesRound03/GeodeLocksmith --baseline .build/r03g2504-gl-api.txt --update`.
  - Check: `type-check-scan` (row 17): `timeout 540 swift build --package-path Packages/ExperiencesRound03
    --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc
    -warn-long-expression-type-checking=100`.
  - Check: `release-build` (row 22b): `timeout 540 swift build -c release --package-path Packages/ExperiencesRound03
    --target GeodeLocksmithScene`.
  - Check: `compile-time` (row 22): `timeout 540 swift test -c release -Xswiftc -DVISUALCORE_AUTOMATION --package-path
    Packages/ExperiencesRound03 --no-parallel --filter
    'GeodeLocksmithSceneTests.(probeCompileTimeOfTheLargestLevel|recordsDigestOfTheCurriculum)'`.
  - Requirements: FR-R03G2504-001, SC-R03G2504-004, SC-R03G2504-008; US4-1.
  - Depends on: T-R03G2504-034 (not T-031, which waits for another gate). — Verified 2026-12-27: `documented-decls` 260, 0 undocumented; `type-check-scan` found one test expression at 114 ms, split into a loop, `type-check-scan-r2` 38 objects and none slow, `host-scene-r2-r3` 27 tests; `release-build` exit 0; `compile-time` 2 tests, records digest holds, `PROBE compile-ms 10.3`.
- [ ] T-R03G2504-036 (lead) Documents, with counts as the logs print them.
  - Start: waits (through T-035).
  - Files: `README.md`, `docs/automatedtesting.md`.
  - Work: the R03-G25 row says "R03-G25-04 implemented, close pending", with the date, the eight kind names and the
    suite names; stills are named as simulator frames. The README edit is made on a copy of `git show HEAD:README.md`,
    stored with `git hash-object -w` and staged with `git update-index --cacheinfo`; the same edit goes into the working
    tree and foreign hunks stay unstaged. `docs/automatedtesting.md` gains the entry of this gate (commands, pin rule,
    probe phases, CI group, lessons) and its date.
  - Expected: exit 0. Docs commit; scan; push.
  - Check: `docs` (row 24): `python3 scripts/validate_docs.py`.
  - Requirements: none (documents).
  - Depends on: T-R03G2504-031, T-R03G2504-035.
- [ ] T-R03G2504-037 (lead) The script tests, alone and one after the other, then the steering check.
  - Start: waits (through T-036).
  - Files: none.
  - Work: no other build, run-check, tick, ledger write or agent write runs meanwhile, in this or another gate. The
    three script-test rows take `--timeout 900`.
  - Expected: OK three times; row 25 exits 0.
  - Check: `script-tests-a` (row 26): `python3 scripts/test_scripts.py -k '__main__.[A-L]*'`.
  - Check: `script-tests-b` (row 27): `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'`.
  - Check: `script-tests-c` (row 28): `python3 scripts/test_scripts.py -k 'tool_tests_*'`.
  - Check: `autocreator` (row 25): `python3 scripts/validate_autocreator.py`.
  - Requirements: none (repository tools).
  - Depends on: T-R03G2504-036.
- [ ] T-R03G2504-038 (lead) The CI read, deferred if need be.
  - Start: waits (through T-037).
  - Files: none.
  - Work: work never waits for CI. When the pushed head's run is not finished, the tick says that the read is deferred
    by the owner ruling of 2026-12-26 and gives the state seen. A real failure is fixed.
  - Expected: the state, stated honestly; no claim of a green run that was not read.
  - Check: `ci-read` (row 29): `gh run list --workflow ci.yml --branch main --limit 3`.
  - Requirements: none (CI).
  - Depends on: T-R03G2504-037.
- [ ] T-R03G2504-039 (lead) Reconcile the documents with the code.
  - Start: waits (through T-038).
  - Files: this spec directory.
  - Work: measured values go into research §Open until Swift runs and quickstart; deviations are dated amendments below.
    The hand-overs of plan §Risks handed to later gates are written down here for R03-G25-05 (a turning ring must be
    lifted by more than 0.62 or crossfaded; stud and ridge need contrast), R03-G25-06 (cells 42.4 and 32.1 pt apart),
    R03-G25-07 (when verdict and fault are drawn) and X-R03-G25 (iOS 26.5, both runtimes compared).
  - Expected: `docs-r2` (the argv of row 24) exits 0.
  - Requirements: FR-R03G2504-007, FR-R03G2504-011.
  - Depends on: T-R03G2504-038.
- [ ] T-R03G2504-040 (lead) Converge rounds.
  - Start: waits (through T-039).
  - Files: as the appended tasks name them.
  - Work: `/speckit-converge`, then `/speckit-implement` for what it appended, each through its skill, until converge
    appends nothing. Each code commit follows §Conventions "Every other code commit".
  - Expected: the last converge run appends no task.
  - Requirements: every requirement, assessed again.
  - Depends on: T-R03G2504-039.
- [ ] T-R03G2504-041 (lead) The close.
  - Start: waits (through T-040).
  - Files: `README.md` (as a blob, T-036); the ledger, through its script only.
  - Work: no pin is "RECORD", and the last `pin-set` record is newer than the last scene edit. Row 29b prints nothing;
    if another gate changed the core meanwhile, its commit becomes the base of a rerun and the tick names it. All 33
    rows have an exit-0 record, or row 23 its measured move with F1 and F2. No argv names a physical destination. `git
    show --stat` of this gate's commits names no path of §Conventions
    "Not touched". `planning_index.py build`, then row 30 last. Then `seal`, `record --result pass`, the README row
    "R03-G25-04 pass" with its date, the pre-push scan, push, and `migration_ledger.py next`.
  - Expected: row 30 exits 0; the ledger shows R03-G25-04 pass.
  - Check: `gl-core-unchanged` (row 29b): `git diff --exit-code --stat <lift commit> --
    Packages/ExperiencesRound03/GeodeLocksmith/Core Packages/ExperiencesRound03/GeodeLocksmith/CoreTests`.
  - Check: `catalog` (row 30): `python3 scripts/build_catalog.py --check`.
  - Requirements: none (close).
  - Depends on: T-R03G2504-040.

## Dependencies

- T-001 → T-002 → T-003 → the agents.
- **Free chain:** T-004 → T-005; T-006 → T-007; T-008; these → T-009. Beside it T-020, T-025 (both after T-004) and
  `refusalPopulation` of T-019 (after T-007).
- **T-010 opens the rest.** It depends on R03-G24-04's lift window (its T-010 and T-011), not on that gate's record.
- Agent A: T-004 → T-005 and T-020 → T-012 → T-013 → T-016 → T-018 → T-022. Agent B: T-006 → T-007 → T-019 (free part) →
  T-011 → T-014 → T-015 → T-017 → T-021 → T-023. Agent C: T-008 → T-024 → T-026. Agent D: T-025.
- T-022, T-023 and T-024 → T-027 → T-028 → T-029. With T-025 and T-026 → T-030 → T-032 → T-033 → T-034.
  T-030 → T-031, which also waits for R03-G24-04's `ci.yml` commit. T-034 → T-035. T-031 and T-035 → T-036 → … →
  T-041, one after the other.
- Stories: US1 has no story before it. US2 and US3 need US1's parts. US4 needs US1's parts and US2's rows. US5 needs the
  snapshot of US4. The drafts do not wait for each other; the installs do.

## Parallel groups

| Group | When | Tasks |
|---|---|---|
| 1 | after T-003, free | A: T-004; B: T-006; C: T-008 |
| 2 | after T-004, free | A: T-005, then T-020; B: T-007, then `refusalPopulation`; D: T-025 |
| 3 | after T-010 | A: T-012 … T-022; B: T-011 … T-023; C: T-024, then T-026 |

Every `swift test`, mirror, simulator run and script-test run is alone and the lead's.

## Implementation strategy

- **First, whatever R03-G24-04 does:** phases 1 and 2. They prove the exact solids, the piece table and the rules bound,
  and are committed. T-020 and T-025 follow as drafts.
- **MVP:** phases 3 and 4: every setting becomes a scene whose shapes follow the readout.
- **Increments:** US2 (budgets), US3 (closure), US4 (records, digests, cache, refusals), then the host pins, then US5's
  stills, then the evidence.
- If the lift is still missing after phase 2, this gate rests there and the lead works on another ready gate.
- The gate closes only with all five stories.

## Traceability

| Requirement | Proving test or check |
|---|---|
| FR-R03G2504-001 | `curriculumMatchesTheModel`, `replayTwice`, `pinnedDigestsMatch`; the signature of `compile`; imports read in T-029 |
| FR-R03G2504-002 | `placementFollowsTheLayout`, `curriculumMatchesTheModel` (sphere) |
| FR-R03G2504-003 | `placementFollowsTheLayout`, `piecesMatchTheTable`, `stepsChangeOnlyTheirParts` |
| FR-R03G2504-004 | `standingCrystalsAreTheKey`, `placementFollowsTheLayout`, `solidsKeepEveryFace` |
| FR-R03G2504-005 | `gapsAtEveryCut`, `endsStayOnTheRim` |
| FR-R03G2504-006 | `placementFollowsTheLayout` (fault cell, verdict shape), `curriculumMatchesTheModel`, `recordsDigestOfTheCurriculum`, `counterexamples` |
| FR-R03G2504-007 | `placementFollowsTheLayout` (camera, `cellCentre`, `cutEnds`) |
| FR-R03G2504-008 | `stepDownAndRefusal`, `denseGeode`, `curriculumMatchesTheModel`; `probe` (rules bound) |
| FR-R03G2504-009 | `piecesMatchTheTable`, `solidsKeepEveryFace`, `curriculumMatchesTheModel` |
| FR-R03G2504-010 | `cacheEqualsFreshAndCounts`, `evictionRebuildsEqual`; `probe-r2` |
| FR-R03G2504-011 | `pinnedDigestsMatch`, `replayTwice`, `compilingLeavesThePlayStateAlone`, `releaseAndRebuild`, `failureDrawsNothingPartial`; the clause on C8 by the poses (`curriculumMatchesTheModel`) and the hand-over of T-039 |
| FR-R03G2504-012 | `refusalOrder`, `refusalPopulation` |

| Success criterion | Proving test or check |
|---|---|
| SC-R03G2504-001 | `curriculumMatchesTheModel`, `standingCrystalsAreTheKey`; `probe-r2` |
| SC-R03G2504-002 | `curriculumMatchesTheModel`, `stepDownAndRefusal` |
| SC-R03G2504-003 | `curriculumMatchesTheModel`, `piecesMatchTheTable` |
| SC-R03G2504-004 | `recordsDigestOfTheCurriculum`; `probe-r2`, `compile-time` |
| SC-R03G2504-005 | `pinnedDigestsMatch`, `noDigestIsRecord`; `sim-27` |
| SC-R03G2504-006 | `readabilityFloors`, `stillsMatchTheCPUCoverage`, `everyKindIsSeen` |
| SC-R03G2504-007 | `refusalOrder`, `counterexamples` |
| SC-R03G2504-008 | `probeCompileTimeOfTheLargestLevel`; `compile-time` |

| Scenario | Test |
|---|---|
| US1-1 | `curriculumMatchesTheModel` |
| US1-2 | `standingCrystalsAreTheKey` |
| US1-3 | `stepsChangeOnlyTheirParts` |
| US2-1, US2-2 | `curriculumMatchesTheModel` |
| US2-3 | `stepDownAndRefusal` |
| US3-1 | `curriculumMatchesTheModel`, `piecesMatchTheTable` |
| US3-2 | `solidsKeepEveryFace` |
| US4-1 | `pinnedDigestsMatch`, `recordsDigestOfTheCurriculum` (also in release) |
| US4-2 | `compilingLeavesThePlayStateAlone`, `stillsMatchTheCPUCoverage` |
| US4-3 | `replayTwice` |
| US5-1 | `stillsMatchTheCPUCoverage` (gl-093 first), `readabilityFloors`; the look of T-034 |
| US5-2 | `stillsMatchTheCPUCoverage` |
| US5-3 | `failureDrawsNothingPartial` |

| Edge case (spec order) | Test |
|---|---|
| E1 The cut at offset R or −R | `endsStayOnTheRim`, `gapsAtEveryCut` |
| E2 An empty key | `stepsChangeOnlyTheirParts` (gl-060, gl-086) |
| E3 A cleaved crystal on a wanted cell | `counterexamples` 1 |
| E4 Missing and excess at once | `counterexamples` 2 |
| E5 Two settings with the same key | `counterexamples` 3 |
| E6 A ring that looks alike after a turn | `denseGeode` |
| E7 A full ring and 36 wanted cells | `denseGeode` |
| E8 A locked ring 2 with a free ring 1 | `stepsChangeOnlyTheirParts` (gl-053, gl-080), `curriculumMatchesTheModel` |
| E9 A certified-impossible level | `impossibleLevelsStayPhysical` |
| E10 Not a board, or a tier outside 0 … 3 | `refusalOrder`, `refusalPopulation` |
| E11 A memory warning or a lost GL context | `releaseAndRebuild` |

| Reason that cannot fire (spec) | Test |
|---|---|
| `budget`; `merged` over its budget | `piecesAndRulesBound`, `denseGeode` |
| the exact solid refuses | `solidsKeepEveryFace` |
| `framed`, `sectorRing`, `flatPrism`, `polar`, `glyphShape`, `beads` refuse | `piecesMatchTheTable` |
| an empty crystals or seats part | `curriculumMatchesTheModel` |
| eviction during a witness replay | `cacheEqualsFreshAndCounts` |

| Rows of the plan | Task | Rows of the plan | Task |
|---|---|---|---|
| 1, 2 | T-001 | 18 | T-032 |
| 3, 4 | T-010 | 19 | T-033 |
| 5, 5b | T-009 | 20, 21 | T-034 |
| 6 | T-027 | 13, 17, 22, 22b | T-035 |
| 7, 8, 9 | T-028 | 24 | T-036; again in T-039 |
| 10, 12, 14 | T-029 | 25, 26, 27, 28 | T-037 |
| 11, 15, 16 | T-030 | 29 | T-038 |
| 23, F1, F2 | T-031 | 29b, 30 | T-041 |

## Points (accepted by the lead, 2026-12-27)

Corrected at tasks, 2026-12-27: K1 … K8 are in the documents as follows.

- **K1: Bytes per vertex.** 32, not 64: 659,904 bytes on row 0 and 355,776 on row 3 (spec §Model predictions, data
  model §Limits). The probe line `memory` changed, so `probe.txt` has the new SHA-256 `96efc4e1…` (contract §8,
  quickstart §1).
- **K2: The slow-expression scan** counts after the module's build folders were removed (plan §Run-checks; T-035).
- **K3: New row 29b**, `gl-core-unchanged` (plan; T-041).
- **K4: `denseGeode`** has settings, counts and floors (contract §7; T-015). The filled geode's least pixels were
  measured again with the cut and the marks: 122, 55 and 53 over all cuts instead of 122, 90 and 73.
- **K5: The empty key** is named under `stepsChangeOnlyTheirParts` (contract §7; T-011).
- **K6: Push order** (plan §Order of work; T-032).
- **K7: New row 22b**, `release-build` (plan; T-035).
- **K8: The model's largest part** prints 5,184. No document held the wrong 6,048.

Corrected at analyze, 2026-12-27: A1 … A11, listed in plan §Corrected at analyze.
