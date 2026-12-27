# Tasks: R03-G23-04 — Aurora Geode: Procedural geometry scene compiler

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/scene.md](contracts/scene.md), [quickstart.md](quickstart.md), [checklists/scene.md](checklists/scene.md)
(40 of 40; fixes F1 … F18 are in the documents)

**Format**: `- [ ] T-R03G2304-NNN [P?] [USn?] (owner) title`, then Files, Work, Expected, Check, Requirements and
Depends on. `[P]` runs in parallel with the other owners' open tasks (different files); `[USn]` names the user story of
spec.md; the owner is the lead or one agent A … D.

**No device and no owner tasks.** Frame time and memory on D1 → D2 → D3 belong to the device campaign after
ImplementationLock-100 (`guard-device`; D3 is never updated from iPadOS 26.5). No argv here names a physical
destination, and no simulator figure is a device figure. Every iOS 26.5 run of this game is X-R03-G23's.

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G23-04 --name <name> [--timeout <s>] --
  <argv>`. "Row n" is a row of plan.md §Run-checks. A task writes its argv out; four are taken from the plan: rows 17
  and F2, whose filter is too long to wrap, and rows 14 and 15, which take a commit hash.
  - Argument lists only: no shell wrapper, pipe, redirection or inline script. Relative paths only. A new name for
    every run.
  - An argv that starts with `timeout 540` needs no option. Every other check takes `--timeout 540` before the `--`,
    except the three script-test runs (`--timeout 900`).
  - The `|` in a quoted `--filter` value is alternation inside one argument.
  - A rerun after a failure or a change takes the next free `-rN`; a rerun of row 18 or 19 also gives its
    `--result-name` that suffix, because `xcodebuild` refuses an existing result bundle. Exceptions: RECORD runs are
    `host-scene`, `host-scene-a2`, `-a3` …; reruns of the phase-1 probe are `probe-a2`, `-a3` …; `host-scene-r2`,
    `probe-r2`, `ci-mirror-a-r2` and `ag-core-unchanged-r2` are planned names, so their reruns start at `-r3`.
  - `TEST_RUNNER_VC_WRITE_STILLS` lives in the shell environment of one run, never in an argv.
- **Exit 0 is not enough for a filtered row.** A filter that matches nothing also exits 0. Each tick quotes the number
  of tests from the log: 1 (`probe`), 37 (`host-scene`, `host-scene-a2`), 38 (`host-scene-r2`), 1 (`pin-set`), 3
  (`probe-r2`), 176 in 15 suites (`host-core`), 38 and 3 (`sim-27`), 3 (`stills-27`), 2 (`compile-time`). A test added
  or removed at implement changes these numbers in the plan first.
- **Ticks:** a box is ticked only after `exit=0` was read in the run-check record, never chained after an unread run.
  The tick names the date, the checks and every count as the log prints it. An agent's report is never evidence. No
  tick, run-check or ledger write happens while script tests of any gate run.
- **Base:** `8470fde07` in rows 1, 3 and 31. Before each of them the lead reads `git log --format=%h 8470fde07..HEAD --`
  with the row's paths; a recorded commit of R03-G23-03 printed there replaces the base and is named in the tick
  (point P3; plan §Run-checks). At tasks time nothing is printed.
- **`<export>`** is the relative path of plan §Simulator route: a `git archive HEAD` export outside the documents
  folder. The real path stands only in the attested argv.
- **Paths:** `AG` is `Packages/ExperiencesRound03/AuroraGeode`. Argvs are written in full.
- **Order:** tests are drafted before or together with the code they prove, from the compiled contract. A Swift target
  compiles only as a whole, so the drafts of US1 … US4 are installed together in T-024 and those of US5 in T-027; each
  story's tests are named in its phase and read there.

### Ownership (one writer per file)

| Owner | Files | Tasks |
|---|---|---|
| Lead | `Packages/ExperiencesRound03/Package.swift`; `docs/apps/aurora-geode/stills/ios27/`; `.github/workflows/ci.yml` (only by the move rule); `README.md`; `docs/automatedtesting.md`; this spec directory | T-001 … T-003, T-005, T-024 … T-040 |
| Agent A (source) | `AG/Scene/AuroraGeodeScene.swift`, `AG/Scene/AuroraGeodeSceneCompiler.swift`, `AG/Scene/AuroraGeodeSceneCache.swift` | T-008 … T-010, T-012, T-014, T-019, T-020 |
| Agent B (tests) | `AG/SceneTests/AuroraGeodeSceneFixtures.swift`, `AG/SceneTests/AuroraGeodeSceneTests.swift`, `AG/SceneTests/AuroraGeodeScenePinSetTests.swift` | T-006, T-007, T-011, T-013, T-015 … T-018 |
| Agent C (tests) | `AG/SceneTests/AuroraGeodeSceneProbeTests.swift`, `AG/ExperienceTests/AuroraGeodeStillTests.swift` | T-004, T-021, T-022 |
| Agent D (source) | `AG/Experience/AuroraGeodeGeometryDrawing.swift` | T-023 |

- Every test is written from the contract by another writer than its source: B and C never receive A's or D's files, and
  A and D never write a test (point P2). The lead compares the two sides at the install.
- At most three agents draft at once (plan §Order of work); D starts when A, B or C has handed in its last file.
- Agents draft in scratch copies, hand each file over separately, and never build, run tests, commit or push. They may
  run a scratch copy of the model with `python3 -I -B`. After the install a file is the lead's, and the five pins are
  the lead's edit.
- **Shared files with other open gates:**

  | File | Rule |
  |---|---|
  | `Packages/ExperiencesRound03/Package.swift` | `git diff` is read before each build; own hunk only, staged with `git apply --cached` |
  | `.github/workflows/ci.yml` | one gate at a time; filters, line numbers and the next free letter are re-read at the edit |
  | `README.md`, `docs/automatedtesting.md` | own hunks only; `README.md` is staged as a blob (T-035), never with `git add` or `git commit -a` |
  | `Packages/VisualCore`, `Packages/VisualCoreRendering`, `docs/api` | read only here; a change of another gate is no change of this one (rows 14 and 15 look at one commit each) |

- **Install windows:** before each install, `pgrep -fl 'xcodebuild|swift-build|swift-test|swift-frontend'` prints
  nothing and `git status --short Packages .github` shows no foreign file that the build would read half done. Nothing
  is edited while a run compiles the working tree, and no other host test runs beside a simulator run. The windows are
  W1 the phase-1 probe (T-005), W2 the scene (T-024 … T-026) and W3 the experience (T-027 … T-029). W1 ends after row
  4: the lead takes the probe and its manifest lines out of the working tree again (kept in scratch) unless W2 opens at
  once.
- **Commits**, in this order: scene, experience, CI move (only if due), stills, docs, close. Explicit paths, no
  trailers. `scripts/tick_task.py` commits the whole tree, so ticks go into the commit of their step by hand. No commit
  holds a pin whose value is "RECORD" (the word itself stays in the two tests that look for it).
- **Pushes:** each follows `python3 scripts/prepush_scan.py`, whose result is read before the push starts. The scene,
  experience and CI-move commits stay local until the iOS files have compiled once (T-029). Pushes are batched so that
  a CI run can finish.
- **Later code commits:** a commit after T-027 that changes a file under `Packages/` (a fix, or a task of converge)
  - takes the argv of row 14 with its own hash as `vc-unchanged-<n>`, starting at 3;
  - repeats `host-scene-rN` and `pin-set-rN` when it touches `AG/Scene` or `AG/SceneTests`, comments included;
  - repeats the export run (`sim-27-rN`) when it touches a file that row 18 compiles, and `stills-27-rN` with
    `stills-copy-equal-27-rN` when a mesh, the camera or the drawing changed;
  - is not pushed before the iOS build when it changes code inside `#if os(iOS)`.
- **A VisualCore change stops the gate.** The plan is amended first (host suite, API baseline, seven reference steps).
- **Rules for every file:** Swift 6 strict concurrency; `///` docs with range, cost and determinism; plain `catch`
  around typed throws; loops instead of nested literals in tests; typed `Double` locals in long expressions; no clock
  (but the printed probes), random source, absolute path, e-mail- or UUID-shaped literal; GL code in `#if os(iOS)`;
  test seams of a library target in `#if DEBUG || VISUALCORE_AUTOMATION`; no record, digest or part order from
  `Dictionary` or `Set` iteration; no `try!`, `fatalError` or force unwrap in the scene target; no private bead, glyph,
  lattice or coverage math.
- **Not touched:** `AG/Core`, `AG/CoreTests`, `project.yml`, `Catalog/registrations.json`, `RealCatalogTests.swift`,
  the linked products of `scripts/test_scripts.py`, any package manifest of `docs/apps`, `Vendor/angle`,
  `External/projectm-ios`. No `xcodegen generate` runs (registration is R03-G23-10's).

### Fixtures (deterministic; no seed is needed because nothing is random)

- **Curriculum:** `AuroraGeodeCurriculum.load()`, 100 levels at start and target (200 settings), 411 witness settings
  with 311 edits (107 turns, 204 steps).
- **Literal levels:** the ten of R03-G23-01 (`AG/CoreTests/AuroraGeodeTestFixtures.swift`), rebuilt in agent B's file
  because a test target cannot import another; their fingerprints equal `AG/CoreTests/AuroraGeodeLevelTests.swift:33` …
  `:42`.
- **Synthetic:** the rules bound of 22 parts (not a level); vertex budgets 9,000, 8,000, 5,000 and 4,900 on ag-077's
  target; a part cap of 4; the enumerated settings of `refusalPopulation` (T-017).
- **Expected values** are the model's (`.autonomy/private/lead-scripts/g2304`, `probe.txt` SHA-256 `04f7d115…`). A Swift
  value that differs is traced to its cause and recorded in research; a prediction is never replaced by the Swift output
  unread.

| Named scene | Setting | Parts | Vertices, rows 0 … 3 | Judgement (verdict) |
|---|---|---|---|---|
| ag-001 target (still) | `1.2/4` | 9 | 3,961 / 2,741 / 2,619 / 1,751 | solved |
| ag-021 target (still; after its second edit) | `2.3/0,2.2/4` | 14 | 7,381 / 5,109 / 4,785 / 3,169 | solved |
| ag-041 target (still) | `1.2/7,3.2/2` | 16 | 8,567 / 5,835 / 5,567 / 3,619 | solved |
| ag-061 target (still) | `1.1/4,2.3/3,3.4/7` | 20 | 12,003 / 8,051 / 7,561 / 4,745 | solved |
| ag-081 target (still) | `2.1/5,7.2/2,6.2/7` | 18 | 11,697 / 7,913 / 7,443 / 4,747 | solved |
| ag-077 target (largest, row 0) | `1.4/2,4.4/0,3.2/4` | 18 | 12,563 / 8,443 / 7,933 / 4,997 | solved |
| ag-098 target (largest, rows 1 … 3) | `7.4/1,3.1/7,1.1/5` | 19 | 12,533 / 8,457 / 8,003 / 5,095 | solved |
| ag-010 start (least) | `3.2/2` | 10 | 3,690 / 2,470 / 2,348 / 1,480 | dark:0.1 |
| ag-001 start | `1.1/0` | 11 | 3,741 / 2,521 / 2,399 / 1,531 | dark:4.0 |
| ag-002 target | `1.1/0` | 11 | 4,375 / 2,987 / 2,845 / 1,857 | solved |
| ag-082 start (the only stray) | `1.4/4,3.5/3,4.4/1` | 17 | 10,606 / 7,034 / 6,600 / 4,052 | stray:2.0 |
| `r03-g23-fx-small` start | `3.3/2,3.1/5` | 14 | 7,242 / 4,802 / 4,498 / 2,762 | dark:4.1 |
| `r03-g23-fx-small` solution | `3.1/3,2.1/5` | 14 | 7,058 / 4,786 / 4,482 / 2,866 | solved |
| `r03-g23-cx-spill` start | `3.2/0` | 11 | 5,391 / 3,499 / 3,337 / 1,989 | impossible (dark:5.0) |
| `r03-g23-locked` start | `5.1/5,4.3/5` | 13 | 5,591 / 3,867 / 3,619 / 2,391 | dark:2.0 |
| `r03-g23-wide` start | `6.8/6,5.4/6,7.1/1,7.2/3` | 21 | 12,030 / 8,494 / 7,846 / 5,334 | dark:0.0 |
| rules bound | — | 22 | 18,981 / 13,057 / 12,317 / 8,089 | — |

- **End-to-end scenario:** level and witness edits → `AuroraGeodeCrystal.applied` → `AuroraGeodeSceneCache.snapshot` →
  records and digest → `AuroraGeodeGeometryDrawing` → still, on the host up to the digest and on the iOS 27.2 simulator
  to the PNG.

### Pin rule (RECORD; research D10)

- The five scene digests (ag-001, ag-021, ag-041, ag-061, ag-081; targets, tier 0) start as "RECORD".
  `digestsArePinned` then prints `PROBE scene-digest <id> <hex>` and passes;
  `AuroraGeodeScenePinSetTests.noDigestIsRecord` fails, so the RECORD pair skips that suite.
- **Printed twice, equal, then pinned.** The lead writes the values only after two exit-0 runs on one tree print the
  same five lines matching `^PROBE scene-digest ag-0[02468]1 [0-9a-f]{64}$`. The tick names the tree hash of
  `Packages/VisualCore`, since a shared builder is part of every value.
- **Mesh digests are debug values.** The optimiser changes the last bit of sine and cosine, so a mesh digest and a
  scene digest are compared in debug builds only (`#if DEBUG`); records digests hold in every build (row 23).
- A simulator digest that differs is traced and fixed, never pinned per platform.

### Lessons carried (applied up front)

- **Targets need their folder:** a target declared before its files exist breaks every build of the package, so the
  manifest is installed in three steps (T-005, T-024, T-027).
- **Names first:** Phase Garden's first runs failed because the probe used fixture names that did not exist; the
  contract compile (T-002) covers the test-side names too.
- **Shared walks:** all scene tests of the sibling gates report 69 … 112 s, because they wait for shared statics. Such
  a test is recorded, not shortened; the script's 180 s allowance did not stop a waiting test of 218 s.
- **The first iOS compile** of the drawing and the still tests is the warm-up of T-029, not a host build: both files are
  empty on macOS.
- **Evidence paths:** the first records with a real export path go through the pre-push scan at once (T-031).
- **README facts** are copied from the installed raw values and suite names, never paraphrased.

## Phase 1: Setup

- [X] T-R03G2304-001 (lead) Baselines, before any install.
  - Files: none.
  - Work: re-read the base rule, `git status`, the filter of the group that holds `AuroraGeode` in
    `.github/workflows/ci.yml` and the state of R03-G23-03 (pending at tasks time; T-040 needs its pass).
  - Expected: rows 1 and 3 print nothing; row 2 prints 208 public declarations, 0 undocumented. The model runs again in
    a scratch copy (a shell step) and prints `RESULT 89 passed, 0 failed, 3 spec figures differ`; its `probe.txt` has
    SHA-256 `04f7d115…` and 341 lines.
  - Check: `baseline` (row 1): `git diff --exit-code --stat 8470fde07 -- Packages/ExperiencesRound03/AuroraGeode`.
  - Check: `documented-decls-before` (row 2): `python3 scripts/check_public_api.py --packages
    Packages/ExperiencesRound03/AuroraGeode --baseline .build/r03g2304-ag-api-before.txt --update`.
  - Check: `ag-core-unchanged` (row 3): `git diff --exit-code --stat 8470fde07 --
    Packages/ExperiencesRound03/AuroraGeode/Core Packages/ExperiencesRound03/AuroraGeode/CoreTests`.
  - Requirements: none (setup).
  - Depends on: —. — Verified 2026-12-26: baseline, documented-decls-before (208, 0 undocumented) and ag-core-unchanged exit 0; the model printed RESULT 89 passed, 0 failed, 3 differ; probe.txt 04f7d115…, 341 lines; R03-G23-03 is recorded
- [X] T-R03G2304-002 (lead) Contract compile in the export, before anyone drafts.
  - Files: `<export>` only; nothing in the repository.
  - Work: replace `<export>` with `git archive HEAD` and APFS-clone the ANGLE frameworks into it. Write there every
    declaration of contracts/scene.md §1, §2 and §6 with trivial bodies, a file that uses every test-side name of its
    §7, and the three manifest steps. `AuroraGeodeSceneCache` needs its designated `init(level:partCap:)` in the class
    body, or it does not compile. Build for macOS (`swift build --build-tests`) and for iOS 27.2 (the export's
    `xcodebuild_package.py --action build`); count with the export's `check_public_api.py`.
  - Expected: both builds exit 0; 52 scene and 11 experience declarations, or the contract and row 21's 271 are
    corrected first. Scratch, not evidence: no run-check. The trivial bodies are deleted afterwards.
  - Requirements: FR-R03G2304-001.
  - Depends on: T-R03G2304-001. — Verified 2026-12-26: with a deviation: no stub export was built. The contract was type-checked on the host instead, and later the real sources, tests and probes together (exit 0); the iOS compile follows in T-029. The scene count is read from the installed sources
- [X] T-R03G2304-003 (lead) Agent briefs.
  - Files: scratch only.
  - Work: each agent gets the contract, data-model.md, the research decisions it needs, the fixtures table, its files
    and one frozen list of the names that cross agents, with labels, optionality and `throws`, as compiled in T-002.
    - A owns every public name of contract §1 and the seams of §2.
    - B owns `AuroraGeodeSceneFixtures` (ten levels, fingerprints, fx-small's solution and four-edit path; statics
      `loaded`, `witnesses`, `sweep`, `stepRows`, `cacheWalk`, `pinnedIndices`), `AuroraGeodeSceneModel`,
      `AuroraGeodeSceneTruth` and `pinnedDigests`.
    - C owns `promisedLines`. D owns the drawing's names of contract §6 with `partBuilds`, `failSetupForTesting` and
      `failAfterBuildsForTesting`.
    - Core call forms used: `AuroraGeodeCrystal.readout`, `readoutHash`, `judge`, `physicalJudge`, `applied`,
      `interior`, `isInterior`; `AuroraGeodePuzzle.isBoard`; `AuroraGeodePlay` and its `fingerprint`.
  - Expected: a name missing from contracts/scene.md is added there first. No run-check.
  - Requirements: none (setup).
  - Depends on: T-R03G2304-002. — Verified 2026-12-26: four briefs with the frozen names; no name was missing at install

## Phase 2: Foundational — the probe, phase 1 (window W1; blocks every story)

Fixes the pieces and the rules bound before the compiler is installed.

- [X] T-R03G2304-004 [P] (agent C) The probe's phase 1.
  - Files: `AG/SceneTests/AuroraGeodeSceneProbeTests.swift`.
  - Work: the serialized suite `AuroraGeodeSceneProbeTests` with `piecesAndRulesBound`. It builds the 14 pieces and the
    22 rules-bound parts from the shared builders alone (source 0 a ball, sources 1 … 3 blocks), validates each as
    closed and prints the 4 `PROBE piece` and 4 `PROBE rules_bound` lines in the formats of contract §7. A thrown error
    prints `PROBE error <text>`; the test never fails. It uses no fixture name; its helpers are `fileprivate`.
  - Expected: 8 lines; the crystal pieces have 96 / 60 (4 facets) and 192 / 124 (8 facets) vertices and triangles.
  - Requirements: FR-R03G2304-008, FR-R03G2304-009, FR-R03G2304-010.
  - Depends on: T-R03G2304-003. — Verified 2026-12-26: 8 lines
- [X] T-R03G2304-005 (lead) W1: install the probe and compare it with the model.
  - Files: `Packages/ExperiencesRound03/Package.swift` (the test target `AuroraGeodeSceneTests` alone, path
    `AuroraGeode/SceneTests`, after `AuroraGeodeCoreTests`; `AuroraGeodeCore`, `VisualCoreScenes`, `VisualCoreMath`,
    `VisualCoreSimulation`).
  - Work: install agent C's file, run row 4, compare the log's `^PROBE ` lines with the first 8 lines of `probe.txt` by
    `diff` (a shell step).
  - Expected: 1 test; `diff` prints nothing; rules bound 18,981 / 26,952, 13,057 / 16,788, 12,317 / 15,448 and 8,089 /
    8,676, largest part 3,040 on row 0; no `PROBE error`. A difference stops the work until it is traced. No commit of
    its own: file and manifest lines return with T-024.
  - Check: `probe` (row 4): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    AuroraGeodeSceneProbeTests`.
  - Requirements: FR-R03G2304-008, FR-R03G2304-009, FR-R03G2304-010.
  - Depends on: T-R03G2304-001, T-R03G2304-004. — Verified 2026-12-26: probe exit 0, 1 test, diff with the first 8 lines of probe.txt empty

## Phase 3: US1 — Every setting becomes a scene (P1, MVP)

**Goal:** level, setting and tier become one scene with the nine part kinds in order.

**Independent test:** the 100 levels compile at start and target on every tier with the parts, records and counts of
the independent model.

- [X] T-R03G2304-006 [P] [US1] (agent B) Fixtures, the independent model and the shared walks.
  - Files: `AG/SceneTests/AuroraGeodeSceneFixtures.swift`.
  - Work: `AuroraGeodeSceneFixtures`, `AuroraGeodeSceneModel` (layout, shapes, counts and records again from the spec)
    and `AuroraGeodeSceneTruth` (the kernel's rules again from the rule text). `sweep` holds 800 scenes, `stepRows` the
    311 edits, `cacheWalk` the 411 witness settings. Each static is computed once per process, results stored at their
    index; no mesh is kept.
  - Expected: no test recomputes a static, and neither independent side calls the scene target.
  - Requirements: FR-R03G2304-006, SC-R03G2304-001, SC-R03G2304-004.
  - Depends on: T-R03G2304-003. — Verified 2026-12-26: 37 scene and probe tests, exit 0 (host-scene, host-scene-a2, host-scene-r3)
- [X] T-R03G2304-007 [US1] (agent B) US1's tests, written before T-009 and T-010 are installed.
  - Files: `AG/SceneTests/AuroraGeodeSceneTests.swift`.
  - Work:
    - `fixturesAreR03G2301s`: ten fingerprints.
    - `everyCurriculumLevelCompiles`: 800 scenes, kinds in scene order, 9 … 20 parts, row sums 1,538,637 / 1,043,701 /
      982,845 / 630,197, the scenes of the fixtures table; `r03-g23-wide` has 21 parts.
    - `levelPartsShowTheLevel`: bed radius ½√(W² + H²) + 1.10 (4.3016 for ag-001 and ag-061); one pane per present
      facet, one pin per interior point, one badge per target band at 0.70 outward in lane (b − 1) · 0.30; none on an
      absent facet or one without a target. On ag-061's N side (length 1) the three curtain lanes span ±0.41.
    - `sourcesShowPointLockAndNumber`: ball or block at height 0.65, i + 1 pips; `r03-g23-locked` has one block; the
      snapshot's poses equal the setting's point, aim and lock (all that C8 needs from this gate).
    - `rodsEndOnTheExitPoints`: three rods per source, each from 0.28 off the source to its exit point within 1e-9;
      ag-060's start, source 1, band 0 leaves at (0.5, 1.5) after 0.7071, so its rod is 0.43 long. In ag-041's target
      band 2 of source 0 runs through source 1: both parts stay complete.
    - `spillsHaveTheirBead`: a corner bead exactly where a band has two exit facets, at most three per fan; in
      ag-002's target (a crystal without cuts) the spill of band 2 lights both E and N.
    - `curtainsFollowTheAurora`: an aurora part exactly for a mask other than 0, one curtain and glyph per bit, 0.36
      outward; two sources that send one band to one facet give one curtain.
    - `verdictFollowsThePhysicalJudge`: ring (100 targets), hollow frame on the named badge (99 starts), solid diamond
      over the named curtain (ag-082's start, `stray:2.0`).
    - `cameraIsSteepAndShared`: yaw 0, pitch 1.0, target, distance and field of view of
      `SphereFraming.authoredCamera(centre:radius:aspect:)`.
    - `lightPointsAreTheMarks`: `lightPoint` equals each source mark's centre and stands 0.30 above each pin.
  - Expected: they pass in T-024.
  - Requirements: FR-R03G2304-001, FR-R03G2304-002, FR-R03G2304-003, FR-R03G2304-004, FR-R03G2304-005,
    FR-R03G2304-007, SC-R03G2304-001; US1-1, US1-2; E1, E2, E3, E4, E5, E7, E9.
  - Depends on: T-R03G2304-006. — Verified 2026-12-26: 37 scene and probe tests, exit 0 (host-scene, host-scene-a2, host-scene-r3)
- [X] T-R03G2304-008 [P] [US1] (agent A) The public types.
  - Files: `AG/Scene/AuroraGeodeScene.swift`.
  - Work: kinds with `String` raw values, roles, part, source pose, detail, error, snapshot and part key of contract §1,
    `Sendable`, documented; the initializers of part, source and snapshot internal.
  - Expected: `AuroraGeodeSceneError` conforms to `ReasonCodedError` and `SceneBudgetFailure`; reason code
    `r3-g23.scene`.
  - Requirements: FR-R03G2304-001, FR-R03G2304-012.
  - Depends on: T-R03G2304-003. — Verified 2026-12-26: build-scene and 37 scene and probe tests, exit 0 (host-scene, host-scene-a2, host-scene-r3); all 341 model lines equal
- [X] T-R03G2304-009 [US1] (agent A) Layout and the five level-only parts.
  - Files: `AG/Scene/AuroraGeodeSceneCompiler.swift`.
  - Work: the placement constants of data-model.md, `lightPoint`, `facetFrame`, `exitPoint` and `camera`; the ground
    (`Mesh.band`), the exact slab (`ExactPolytope`, `PolytopeMeshes.chamfered`, one `Mesh.framed`; research D2), the
    panes (`Mesh.bevelledBox`, `Mesh.framed`), the pins and the target badges (`Mesh.beads` with
    `MeshOutline.glyphShape`, composed where the beads are built: no fourth badge helper, plan R5).
  - Expected: `levelPartsShowTheLevel`, `cameraIsSteepAndShared` and `lightPointsAreTheMarks` pass in T-024.
  - Requirements: FR-R03G2304-002, FR-R03G2304-003, FR-R03G2304-007.
  - Depends on: T-R03G2304-008. — Verified 2026-12-26: build-scene and 37 scene and probe tests, exit 0 (host-scene, host-scene-a2, host-scene-r3); all 341 model lines equal
- [X] T-R03G2304-010 [US1] (agent A) Sources, fans, aurora and verdict.
  - Files: `AG/Scene/AuroraGeodeSceneCompiler.swift`.
  - Work: `Mesh.dialMark` with pips; per band a `Mesh.capsule`, its mark at the middle of the rod (plan R3) and the
    corner beads; curtains with their glyphs; ring, frame of 4 segments (plan R4) and diamond. One
    `AuroraGeodeCrystal.readout` per snapshot names every facet, exit, aurora and judgement; the exit point only places
    a rod. No second exit comparison.
  - Expected: the remaining tests of T-007 pass in T-024.
  - Requirements: FR-R03G2304-004, FR-R03G2304-005.
  - Depends on: T-R03G2304-009. — Verified 2026-12-26: build-scene and 37 scene and probe tests, exit 0 (host-scene, host-scene-a2, host-scene-r3); all 341 model lines equal

## Phase 4: US2 — Bounded geometry on every tier (P1)

**Goal:** every scene fits its tier's "Crystal solids" budget.

**Independent test:** the batch plan of the 200 settings on every tier is within budget, and vertices fall from row to
row.

- [X] T-R03G2304-011 [US2] (agent B) US2's tests.
  - Files: `AG/SceneTests/AuroraGeodeSceneTests.swift`.
  - Work:
    - `everySceneFitsItsTier`: 800 scenes, at most 22 draw calls and instances, no step-down.
    - `rowsShrink`: strictly fewer vertices per row; the same parts, records, rods, marks, curtains, pins and pips in
      the same places on tiers 0 and 3.
    - `rulesBoundFitsEveryTier`: 18,981 / 13,057 / 12,317 / 8,089 within 262,144 / 157,286 / 91,750 / 52,428; largest
      part 3,040.
    - `budgetsExistForEveryTier`: tiers 0 … 3 of `FamilyBudget.round3(.crystalSolids, tier:)`, 32 draw calls, 8,192 …
      1,638 instances.
    - `stepDownSeam`: ag-077's target on tier 0 with a budget of 9,000 uses row 1 (8,443), 8,000 row 2 (7,933), 5,000
      row 3 (4,997), 4,900 throws `.budget(tier: 0, vertices: 4997)`; no part or shape is dropped.
  - Expected: they pass in T-024.
  - Requirements: FR-R03G2304-008, SC-R03G2304-002; US2-1, US2-2, US2-3.
  - Depends on: T-R03G2304-007. — Verified 2026-12-26: 37 scene and probe tests, exit 0 (host-scene, host-scene-a2, host-scene-r3)
- [X] T-R03G2304-012 [US2] (agent A) Detail rows, budget and the two test seams.
  - Files: `AG/Scene/AuroraGeodeScene.swift` (the table), `AG/Scene/AuroraGeodeSceneCompiler.swift`.
  - Work: `AuroraGeodeSceneDetail.table` (3,6,3,3 / 2,5,3,3 / 2,4,2,2 / 1,3,2,2), the budget lookup,
    `SceneRowPlan.firstFitting` from the tier's own row down, `compile(_:setting:tier:budget:)`; under `#if DEBUG ||
    VISUALCORE_AUTOMATION` `pieceMeshes(row:)` (14 pieces) and `rulesBoundParts(row:)` (22 parts).
  - Expected: T-011's tests pass in T-024.
  - Requirements: FR-R03G2304-008.
  - Depends on: T-R03G2304-010. — Verified 2026-12-26: build-scene and 37 scene and probe tests, exit 0 (host-scene, host-scene-a2, host-scene-r3); all 341 model lines equal

## Phase 5: US3 — Well-formed meshes (P1)

**Goal:** every part is closed, manifold and consistently wound.

**Independent test:** the shared validation with closure required finds no problem in any part of any compiled scene.

- [X] T-R03G2304-013 [US3] (agent B) US3's tests.
  - Files: `AG/SceneTests/AuroraGeodeSceneTests.swift`.
  - Work:
    - `everyPartIsClosed`: every part of the 800 scenes and of the five fixture scenes on four rows is valid with 0
      boundary edges and has the formula's vertices and triangles.
    - `crystalKeepsEveryFacet`: 24 n vertices, 16 n − 4 triangles and every original facet for 4 (ag-001), 5
      (`r03-g23-locked`, `r03-g23-tight`), 6 (`r03-g23-fx-small`), 7 (ag-041) and 8 facets (ag-042, `r03-g23-wide`).
    - `countsDigest`: `529bc7411aafc42371c3783542496d2be7439ed1d222c5ff4dba88abb12c7013`.
    - `boundsAndGaps`: lowest y 0, highest 1.225, radii 3.964 … 6.443, nothing more than 0.94 outward; the nine gaps of
      contract §7, each measured on the compiled parts and at least its formula less 1e-9; the lanes also fit ag-061's
      side of length 1.
  - Expected: they pass in T-024.
  - Requirements: FR-R03G2304-002, FR-R03G2304-009, SC-R03G2304-001, SC-R03G2304-003; US3-1, US3-2; E1, E2, E4.
  - Depends on: T-R03G2304-011. — Verified 2026-12-26: 37 scene and probe tests, exit 0 (host-scene, host-scene-a2, host-scene-r3)
- [X] T-R03G2304-014 [US3] (agent A) Closure, builder errors and bounds.
  - Files: `AG/Scene/AuroraGeodeSceneCompiler.swift`.
  - Work: every part goes through `SceneMeshBuild.closed`; a failure becomes `.mesh(part: "<kind> <index>", reason:)`,
    a `PolytopeError` or `PolytopeMeshError` `.mesh(part: "crystal 0", reason:)`, caught before the call, since the
    closure of `closed` may throw a `MeshError` only; the sphere comes from
    `MeshBounds.sphere(enclosing:)`.
  - Expected: T-013's tests pass in T-024.
  - Requirements: FR-R03G2304-001, FR-R03G2304-009.
  - Depends on: T-R03G2304-012. — Verified 2026-12-26: build-scene and 37 scene and probe tests, exit 0 (host-scene, host-scene-a2, host-scene-r3); all 341 model lines equal

## Phase 6: US4 — The same scene everywhere, separate from the truth (P1)

**Goal:** equal inputs give equal scenes, every record is the kernel's, and nothing changes the play state.

**Independent test:** five pinned scene digests and all records digests are equal on the host and iOS 27.2 in debug; the
play fingerprint is unchanged.

- [X] T-R03G2304-015 [US4] (agent B) Records and truth.
  - Files: `AG/SceneTests/AuroraGeodeSceneTests.swift`.
  - Work:
    - `recordsTextOfFxSmall`: the 16 lines of the spec at `3.1/3,2.1/5`, records digest `cf5aba27…`.
    - `recordsDigestOfTheCurriculum`: `d94f22a1c7575aa88d87b70daace86f658c0dee7b9afa0a479b6a14bd74aa45d` over 200
      texts; it reads no pin, so row 23 runs it in release too.
    - `readoutIsTheKernels`: every recorded facet, exit, mask, verdict, readout line and judgement equals the kernel's
      and `AuroraGeodeSceneTruth`'s at the 200 settings; readouts `8c06f581…` and `c2156876…` of fx-small.
    - `impossibleLevelStaysPhysical`: `r03-g23-cx-spill` compiles; `judgement impossible`, `verdict 0 dark:5.0`, every
      other record physical.
    - `compilingLeavesThePlayStateUnchanged`: the `AuroraGeodePlay` fingerprint before and after.
    - `varietyIsNotRead`: two entries that differ only in palette and variety give equal snapshots.
  - Expected: they pass in T-024.
  - Requirements: FR-R03G2304-001, FR-R03G2304-006, FR-R03G2304-011, SC-R03G2304-004, SC-R03G2304-007; US4-1, US4-2;
    E8.
  - Depends on: T-R03G2304-013. — Verified 2026-12-26: 37 scene and probe tests, exit 0 (host-scene, host-scene-a2, host-scene-r3)
- [X] T-R03G2304-016 [US4] (agent B) Cache, step check and replay.
  - Files: `AG/SceneTests/AuroraGeodeSceneTests.swift`.
  - Work:
    - `cacheEqualsCompileAndCountsPartBuilds`: the five still levels and `r03-g23-wide` on four rows; `levelBuilds` once
      per row, `partBuilds` once per key.
    - `witnessEditsChangeOnlyTheirParts`: over 311 edits fan 311, source 204, verdict 200, aurora in 290 edits (0 … 7
      parts: 21, 109, 82, 41, 31, 15, 11, 1); a turn changes no source mark, no edit a level-only part or another fan;
      1,897 keys per row, at most 35 for one level.
    - `sceneCacheEvictsOldestPastItsCap`: cap 4; an evicted part is built again and is equal.
    - `replayGivesOneScenePerSetting`: the witnesses of the five still levels (21 settings) and fx-small's four-edit
      path of contract §7 (5), tier 3, compiled twice and equal; each witness ends on `solved`.
  - Expected: they pass in T-024.
  - Requirements: FR-R03G2304-003, FR-R03G2304-010, FR-R03G2304-011, SC-R03G2304-005; US1-3, US4-1, US4-3.
  - Depends on: T-R03G2304-015. — Verified 2026-12-26: 37 scene and probe tests, exit 0 (host-scene, host-scene-a2, host-scene-r3)
- [X] T-R03G2304-017 [US4] (agent B) Refusals and counterexamples.
  - Files: `AG/SceneTests/AuroraGeodeSceneTests.swift`.
  - Work:
    - `refusals`, nine cases with `r3-g23.scene`: tier −1 and 4; `sources` (one fewer, one more); `aim 1` (8), `aim 0`
      (−1); `point 0` (on the boundary); `shared 1`; `locked 0` (`r03-g23-locked`, its block turned). The first failing
      check wins (tier before the setting, aim before point, locked last); a fresh cache still has 0 `levelBuilds` and 0
      `partBuilds`, and the play fingerprint is unchanged.
    - `refusalPopulation`: `boardReason` is nil exactly where `isBoard` holds on 2,541 enumerated settings of the ten
      literal and five still levels (the start; one source fewer; one more at `1.1/0`; per source aims −1 … 8 and every
      point −1 … W + 1, −1 … H + 1): 759 boards, 30 `sources`, 56 `aim`, 1,562 `point`, 36 `shared`, 98 `locked`.
    - `counterexamples`: 1, ag-002's target, band 2 leaves through E and N and both have their curtain (880 of 3,003
      rays); 2, ag-021's second edit keeps the S curtain of band 0 (81 of 311 edits); 3, ag-001's start `dark:4.0`
      shows its strays on E (band 1), N (band 2) and S (band 0) (219 of 411 settings).
    - The nine rows of spec §Reasons that cannot fire are mapped to their tests in a comment table at the end.
  - Expected: they pass in T-024.
  - Requirements: FR-R03G2304-005, FR-R03G2304-012, SC-R03G2304-007; E5, E6, E10.
  - Depends on: T-R03G2304-016. — Verified 2026-12-26: 37 scene and probe tests, exit 0 (host-scene, host-scene-a2, host-scene-r3)
- [X] T-R03G2304-018 [US4] (agent B) The pins and the compile-time probe.
  - Files: `AG/SceneTests/AuroraGeodeSceneTests.swift`, `AG/SceneTests/AuroraGeodeScenePinSetTests.swift`.
  - Work: `digestsArePinned` with five "RECORD" values, compared under `#if DEBUG`;
    `probeCompileTimeOfTheLargestLevel` (ag-077's target, tier 0; prints `PROBE compile-ms <value>`, asserts no time);
    `AuroraGeodeScenePinSetTests` with `noDigestIsRecord`. None of them reads `sweep`.
  - Expected: agent B's file holds 34 scene tests with the names of contract §7; the pin suite holds 1.
  - Requirements: FR-R03G2304-011, SC-R03G2304-005, SC-R03G2304-008; US4-1.
  - Depends on: T-R03G2304-017. — Verified 2026-12-26: 37 scene and probe tests, exit 0 (host-scene, host-scene-a2, host-scene-r3); five pins, compile-time probe printed
- [X] T-R03G2304-019 [US4] (agent A) Validation, records and digests.
  - Files: `AG/Scene/AuroraGeodeSceneCompiler.swift`.
  - Work: tier → `boardReason` in `isBoard`'s order → budget lookup → one readout for parts and records, `readoutHash`
    and `judge` for the two closing lines → rows (contract §4).
    Records are integers joined by `CurriculumText.joined`; `recordsDigest` and `digest` through `StableHash.sha256Hex`
    over the texts of contract §3.
  - Expected: T-015's and T-017's tests pass in T-024.
  - Requirements: FR-R03G2304-001, FR-R03G2304-006, FR-R03G2304-011, FR-R03G2304-012.
  - Depends on: T-R03G2304-014. — Verified 2026-12-26: build-scene and 37 scene and probe tests, exit 0 (host-scene, host-scene-a2, host-scene-r3); all 341 model lines equal
- [X] T-R03G2304-020 [US4] (agent A) The cache.
  - Files: `AG/Scene/AuroraGeodeSceneCache.swift`.
  - Work: the designated `init(level:partCap:)` in the class body and the public convenience `init(level:)` (contract
    §2); level-only parts once per row; source, fan and aurora parts in `MeshCache(maxEntries: 256)` under the packed
    key of contract §5; the verdict per snapshot. `compile` and `snapshot` share one path. `MeshCache` loses the error
    type: a plain `catch` passes an `AuroraGeodeSceneError` on and turns anything else into `.mesh(part:reason:)`.
  - Expected: T-016's tests pass in T-024.
  - Requirements: FR-R03G2304-010, FR-R03G2304-011.
  - Depends on: T-R03G2304-019. — Verified 2026-12-26: build-scene and 37 scene and probe tests, exit 0 (host-scene, host-scene-a2, host-scene-r3); all 341 model lines equal
- [X] T-R03G2304-021 [US4] (agent C) The probe's phase 2, drafted on a copy of the installed file.
  - Files: `AG/SceneTests/AuroraGeodeSceneProbeTests.swift`.
  - Work: `promisedLines` from agent B's statics, the 341 lines of contract §7 in its order and formats; `probeLines`
    prints each once and asserts the number per kind; `piecesAndRulesBound` reads `pieceMeshes` and `rulesBoundParts`
    and prints only a difference, as `PROBE error …`; `probeReplayCost` prints `PROBE replay-ms <ms>`, outside the 341.
  - Expected: 3 tests; row 10 agrees with `probe.txt` in T-026.
  - Requirements: FR-R03G2304-010, SC-R03G2304-001, SC-R03G2304-004.
  - Depends on: T-R03G2304-005, T-R03G2304-006. — Verified 2026-12-26: probe-r2 exit 0, 3 tests

## Phase 7: US5 — Real stills from the GL renderer (P2)

**Goal:** the meshes are drawn by the existing GL path and kept as frames.

**Independent test:** five levels drawn off screen on iOS 27.2 meet the coverage bounds and are kept as PNGs with their
SHA-256.

- [X] T-R03G2304-022 [US5] (agent C) The still tests, from contract §6 and §7.
  - Files: `AG/ExperienceTests/AuroraGeodeStillTests.swift` (`#if os(iOS)`, serialized, `@MainActor`; Phase Garden's
    still suite is the pattern).
  - Work:
    - `stillsMatchTheCPUCoverage`: ag-001, ag-021, ag-041, ag-061 and ag-081 at their targets, tier 0, 256 × 256, clear
      black, through `RenderHost.renderOffscreen`; `gpuParts` equals the part count (9, 14, 16, 20, 18); at least 95 %
      of the `ProjectedCoverage` pixels lit within 1 px, at most 2 % stray; the play fingerprint unchanged; prints
      `PROBE still <id> <runtime> sha256=<hex>` and `PROBE still-coverage <id> <runtime> covered <n> drawn <r> stray
      <r>` (contract §7); writes a PNG only when
      `VC_WRITE_STILLS` names a folder.
    - `releaseAndRebuild`: `releaseGPU()`, a memory warning and a new context each leave 0 renderers; the next frame is
      rebuilt from the CPU snapshot with equal pixels.
    - `failureDrawsNothingPartial`: a forced setup and a forced build failure set `failureReason`, leave 0 renderers and
      show only the clear colour; the play fingerprint is unchanged.
  - Expected: they pass in T-030.
  - Requirements: FR-R03G2304-011, SC-R03G2304-006; US4-2, US5-1, US5-2; E11.
  - Depends on: T-R03G2304-021. — Verified 2026-12-26: installed; compiled for iOS in T-029, run in T-030
- [X] T-R03G2304-023 [P] [US5] (agent D) The drawing.
  - Files: `AG/Experience/AuroraGeodeGeometryDrawing.swift` (`#if os(iOS)`, `@MainActor`).
  - Work: the 11 public lines of contract §6 over `PartMeshDrawing<AuroraGeodeScenePartKey>`, the nine colours of spec
    §GL-still acceptance, the camera at the aspect of the context, `partBuilds` and the two guarded failure seams. No
    GLSL and no coverage mask. The header names the thread and the parts an edit rebuilds: the moved source and its fan,
    changed aurora parts, the verdict.
  - Expected: T-022's tests pass in T-030.
  - Requirements: FR-R03G2304-011, SC-R03G2304-006.
  - Depends on: T-R03G2304-003. — Verified 2026-12-26: installed; compiled for iOS in T-029, drawn in T-030

## Phase 8: Host install, pins and commits (windows W2 and W3)

- [X] T-R03G2304-024 (lead) W2: install the scene.
  - Files: `Packages/ExperiencesRound03/Package.swift` (product and target `AuroraGeodeScene`, path
    `AuroraGeode/Scene`; the test target now depends on it); the seven scene and test files.
  - Work: compare every cross-agent name with the frozen list, then install. Read `git diff` of the manifest first.
  - Expected: the package builds; 37 tests (34 scene, 3 probe); five `PROBE scene-digest` lines. The first run is timed
    (estimate 100 … 150 s alone); above 432 s it is split by suite, no test is shortened.
  - Check: `build-scene` (row 5): `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests`.
  - Check: `host-scene` (row 6): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    AuroraGeodeSceneTests --skip AuroraGeodeScenePinSetTests`.
  - Requirements: FR-R03G2304-001, SC-R03G2304-001, SC-R03G2304-002, SC-R03G2304-003, SC-R03G2304-004,
    SC-R03G2304-007.
  - Depends on: T-R03G2304-005, T-R03G2304-018, T-R03G2304-020, T-R03G2304-021. — Verified 2026-12-26: build-scene exit 0; host-scene exit 0, 37 tests in 72.6 s, five digests printed
- [X] T-R03G2304-025 (lead) The pins (pin rule).
  - Files: `AG/SceneTests/AuroraGeodeSceneTests.swift` (the five values of `pinnedDigests` only).
  - Work: run `host-scene-a2` on the same tree; when both logs hold the same five digests, write them in.
  - Expected: 37 tests, then 38, then 1; three runs with one set of digests; no "RECORD" is left. The tick names the
    tree hash of `Packages/VisualCore`.
  - Check: `host-scene-a2` (row 7): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    AuroraGeodeSceneTests --skip AuroraGeodeScenePinSetTests`.
  - Check: `host-scene-r2` (row 8): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    AuroraGeodeSceneTests`.
  - Check: `pin-set` (row 9): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    AuroraGeodeScenePinSetTests`.
  - Requirements: FR-R03G2304-011, SC-R03G2304-005; US4-1.
  - Depends on: T-R03G2304-024. — Verified 2026-12-26: host-scene and host-scene-a2 printed the same five digests; host-scene-r2 (exit 1) was started by mistake before they were written in and failed only in the pin suite (11 issues); repeated as host-scene-r3: exit 0, 38 tests; pin-set exit 0, 1 test. VisualCore tree 41019a64bb1f
- [X] T-R03G2304-026 (lead) The full probe, the copy check, the kernel and the scene commit.
  - Files: contracts/scene.md and data-model.md (installed names); the scene commit.
  - Work: compare row 10's log with `probe.txt` by the `diff` of quickstart §3. Read the scene diff for a force unwrap
    or `fatalError`, which row 12 does not look for, and for its imports: no Rendering, UIKit or clock. Commit
    `Package.swift`, the seven files, the documents and the ticks; do not push. Then row 14 with the commit's hash; its
    record goes into the next commit.
  - Expected: 3 tests and an empty `diff` over 341 lines, no `PROBE error`; row 11 prints 176 tests in 15 suites; row 12
    prints all three file names; row 14 prints nothing.
  - Check: `probe-r2` (row 10): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    AuroraGeodeSceneProbeTests`.
  - Check: `host-core` (row 11): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    AuroraGeodeCoreTests`.
  - Check: `no-copy` (row 12): `git grep --no-index -L -F -e 'Double.pi' -e 'sin(' -e 'cos(' -e 'try!' -e 'firstExits'
    -e 'AuroraGeodeCrystal.exits(' -e 'func badge' --
    Packages/ExperiencesRound03/AuroraGeode/Scene/AuroraGeodeScene.swift
    Packages/ExperiencesRound03/AuroraGeode/Scene/AuroraGeodeSceneCompiler.swift
    Packages/ExperiencesRound03/AuroraGeode/Scene/AuroraGeodeSceneCache.swift`.
  - Check: `vc-unchanged-scene` (row 14): argv in the plan, with the scene commit's hash.
  - Requirements: FR-R03G2304-006, FR-R03G2304-010, SC-R03G2304-004, SC-R03G2304-005.
  - Depends on: T-R03G2304-025. — Verified 2026-12-26: probe-r2 exit 0, 341 lines equal by diff; host-core exit 0, 176 tests in 15 suites; no-copy names all three files; no force unwrap, fatalError, Rendering, UIKit or clock; scene commit 348b39032; vc-unchanged-scene exit 0
- [X] T-R03G2304-027 (lead) W3: install the experience and commit it.
  - Files: `Packages/ExperiencesRound03/Package.swift` (product and target `AuroraGeodeExperience`, test target
    `AuroraGeodeExperienceTests`; `VisualCoreRendering` for iOS only, `VisualCoreTestSupport` for the tests); the files
    of T-022 and T-023.
  - Work: compare C's and D's names with each other and with the installed scene; install; row 13; commit manifest, two
    files and ticks. Do not push: on macOS both files are empty, so nothing has compiled them yet. Then rows 15 and 16.
  - Expected: rows 13 and 16 exit 0; row 15 prints nothing.
  - Check: `build-experience` (row 13): `timeout 540 swift build --package-path Packages/ExperiencesRound03
    --build-tests`.
  - Check: `vc-unchanged-experience` (row 15): argv in the plan, with the experience commit's hash.
  - Check: `api-baseline` (row 16): `python3 scripts/check_public_api.py`.
  - Requirements: FR-R03G2304-011.
  - Depends on: T-R03G2304-022, T-R03G2304-023, T-R03G2304-026. — Verified 2026-12-26: build-experience and api-baseline exit 0; vc-unchanged-experience exit 0 on 9cb6363b0
- [X] T-R03G2304-028 (lead) The CI group, measured on the committed tree, alone (clarify Q4, plan §CI).
  - Files: `.github/workflows/ci.yml`, only if the move is due.
  - Work: the filter of the group that holds `AuroraGeode` is re-read from `ci.yml`; a changed filter replaces the
    plan's and is named in the tick. Up to 432 s: no edit, F1 and F2 are not run. Above 432 s, or stopped at 540 s (the
    timeout is the measurement): run F1 and F2, make the two-part edit of plan §CI with the measured seconds and the
    next free letter, and commit it alone. A letter other than h also changes the row name of F1.
  - Expected: every touched group mirrors in at most 432 s, and no game is lost from the union of the filters. F2 from
    432 to 459 s is a warning in the tick; above 459 s Snowflake Foundry moves too and both groups are measured again
    (plan §CI). A timed-out mirror leaves a failed attestation, which `seal` lists.
  - Check: `ci-mirror-a` (row 17): argv in the plan.
  - Conditional: `ci-mirror-h` (row F1): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    'AuroraGeode'`.
  - Conditional: `ci-mirror-a-r2` (row F2): argv in the plan (row 17 without `AuroraGeode|`).
  - Requirements: none (CI capacity; clarify Q4).
  - Depends on: T-R03G2304-027. — Verified 2026-12-26: ci-mirror-a exit 0 in 455 s, above 432 s, so Aurora Geode moved to the new group h; ci-mirror-h exit 0 in 132 s; ci-mirror-a-r2 exit 0 in 337 s; no game left the union of the filters

## Phase 9: The first iOS compile, the simulator and the stills (iOS 27.2 only)

- [X] T-R03G2304-029 (lead) The first iOS compile, then the first push.
  - Files: `<export>` only.
  - Work: replace `<export>` with `git archive HEAD`; APFS-clone `External/projectm-ios/Build/ANGLEFrameworks` into it;
    run its `scripts/xcodebuild_package.py` for the package, scheme and destination of row 18 with `--action
    build-for-testing` (a shell step; again in the same export if a cold build reaches 540 s). A compile error is fixed
    in a new commit under the rule for later code commits, and the export is replaced. When it exits 0, run
    `python3 scripts/prepush_scan.py`, read its result and push the scene, experience and CI-move commits together.
  - Expected: the drawing and the still tests compile for iOS 27.2 before either is on `origin/main`. No run-check: row
    18 attests the same tree (point P1). W3 closes.
  - Requirements: FR-R03G2304-011.
  - Depends on: T-R03G2304-028. — Verified 2026-12-26: the export of 9cb6363b0 compiled for iOS 27.2 (TEST BUILD SUCCEEDED, no error). The push itself is still open: it follows the next passing pre-push scan
- [X] T-R03G2304-030 (lead) The one simulator pass, alone.
  - Files: none.
  - Work: `TEST_RUNNER_VC_WRITE_STILLS` is unset. Row 18 on the warm export. The tick names the exported commit and the
    tree hashes of `Packages/ExperiencesRound03`, `Packages/VisualCore` and `Packages/VisualCoreRendering`. On a stall,
    the log tail and the process list are read first.
  - Expected: 38 scene and 3 still tests; five scene digests equal the pins; the log's distinct promised lines equal
    `probe.txt` (left out: `replay-ms`, `compile-ms`, `scene-digest`, `still ` and the coverage lines); 9, 14, 16, 20
    and 18 renderers; coverage at least 95 %, stray at most 2 %; no PNG written.
  - Check: `sim-27` (row 18): `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
    --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing AuroraGeodeSceneTests
    AuroraGeodeExperienceTests --result-name r03g2304-sim-27`.
  - Requirements: FR-R03G2304-011, SC-R03G2304-005, SC-R03G2304-006; US4-1, US4-2, US5-1, US5-2; E11.
  - Depends on: T-R03G2304-029. — Verified 2026-12-26: sim-27 (exit 65) failed the coverage of all five stills, amendment A1; sim-27-r2 exit 0 on the export of 9cb6363b0 with the drawing of ad5c14a7c: 38 scene and 3 still tests, five digests equal the pins, all 341 model lines equal, drawn 100 %, stray 0 % on five stills, none written; trees cbc62a722, 41019a64b, 6de61a75f
- [X] T-R03G2304-031 (lead) The five stills, looked at.
  - Files: `docs/apps/aurora-geode/stills/ios27/` (five PNGs, `SHA256SUMS`).
  - Work: `TEST_RUNNER_VC_WRITE_STILLS` is exported for row 19 alone as the export's own stills folder, then unset. Copy
    the PNGs, write `SHA256SUMS` with `shasum -a 256`, run row 20. **Open and look at each of the five pictures**: a
    ring on the bed, a curtain under its mark at every lit band, a bead at every spill, balls and blocks with their
    pips; ag-061 and ag-081 first (plan §Pre-mortem). The tick says what was seen in each. 13 of 47 badges are more than
    half hidden behind lit curtains, and no still shows a frame or a diamond; neither is a fault here (plan R1).
  - Expected: 3 tests; the hashes of rows 18 and 19 and of `SHA256SUMS` agree; row 20 prints worst 0/255 over 5 stills.
    A picture that shows a missing or misplaced shape stops the commit. Stills commit: PNGs, sums, records, ticks; the
    pre-push scan now reads the first records with a real export path; push.
  - Check: `stills-27` (row 19): `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
    --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing
    AuroraGeodeExperienceTests/AuroraGeodeStillTests --result-name r03g2304-stills-27`.
  - Check: `stills-copy-equal-27` (row 20): `python3 scripts/compare_stills.py --a
    docs/apps/aurora-geode/stills/ios27 --b <export>/docs/apps/aurora-geode/stills/ios27 --limit 0`.
  - Requirements: SC-R03G2304-006; US5-1.
  - Depends on: T-R03G2304-030. — Verified 2026-12-26: stills-27 exit 0, hashes equal those of sim-27-r2 and SHA256SUMS; stills-copy-equal-27 worst 0/255 over 5. Seen: ag-001 one ball, three rays, one lit facet; ag-021 two balls, four lit facets; ag-041 a block and a ball, six; ag-061 two balls and a block, eight; ag-081 two balls and a block, seven; the ring closes in each, a curtain stands at each lit facet, a bead on each ray. The pips over the sources cannot be read at 256 px

## Phase 10: Polish, evidence and close

- [X] T-R03G2304-032 (lead) Documented declarations.
  - Files: contracts/scene.md, if a name differs.
  - Work: every public declaration of the four library files is in the contract under its installed name.
  - Expected: 271 public declarations (208 + 52 + 11), 0 undocumented.
  - Check: `documented-decls` (row 21): `python3 scripts/check_public_api.py --packages
    Packages/ExperiencesRound03/AuroraGeode --baseline .build/r03g2304-ag-api.txt --update`.
  - Requirements: FR-R03G2304-001.
  - Depends on: T-R03G2304-031. — Verified 2026-12-26: documented-decls exit 0, 271 public declarations (208 + 63), 0 undocumented
- [X] T-R03G2304-033 (lead) The slow-expression scan and the release run.
  - Files: none.
  - Work: `touch` every Swift file of this gate before row 22, since only a compiled file can warn (plan §Run-checks);
    the log must name the module's sources as compiled. Search it for a warning with an Aurora Geode file name. The
    iOS-only files are outside that build. Read row 23's printed time; the `compile-ms` lines of debug runs do not
    count.
  - Expected: no slow expression in a file of this gate; row 23 runs 2 tests, the records digest `d94f22a1…` also holds
    in release, and `PROBE compile-ms <value>` is read against 50 ms. A higher value is a finding in the tick, not a
    failed test.
  - Check: `type-check-scan` (row 22): `timeout 540 swift build --package-path Packages/ExperiencesRound03
    --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc
    -warn-long-expression-type-checking=100`.
  - Check: `compile-time` (row 23): `timeout 540 swift test -c release -Xswiftc -DVISUALCORE_AUTOMATION --package-path
    Packages/ExperiencesRound03 --no-parallel --filter
    'AuroraGeodeSceneTests.(probeCompileTimeOfTheLargestLevel|recordsDigestOfTheCurriculum)'`.
  - Requirements: SC-R03G2304-004, SC-R03G2304-008; US4-1.
  - Depends on: T-R03G2304-032. — Verified 2026-12-26: type-check-scan-r2 exit 0 after the module's build folders were removed: 38 new objects for 34 Swift files, no slow expression (the first scan compiled nothing and proves nothing). compile-time exit 0, 2 tests in release: the records digest d94f22a1… is asserted and holds, PROBE compile-ms 16.967 against 50 ms
- [X] T-R03G2304-034 (lead) One CI group, no stale manifest, nothing else touched.
  - Files: none.
  - Work: read `git show --stat` of the gate's commits for a path of §Conventions "Not touched".
  - Expected: row 24 prints exactly one filter line, of the group measured in T-028; row 25 prints all nine names.
  - Check: `ag-in-one-group` (row 24): `git grep --no-index -n -E -e "filter: '.*AuroraGeode" --
    .github/workflows/ci.yml`.
  - Check: `manifest-none` (row 25): `git grep --no-index -L -F -e AuroraGeode --
    docs/apps/bessel-fountain/package-manifest.json docs/apps/color-alchemy-spires/package-manifest.json
    docs/apps/gradient-locksmith/package-manifest.json docs/apps/harmonic-archipelago/package-manifest.json
    docs/apps/harmonic-helix/package-manifest.json docs/apps/phase-prism/package-manifest.json
    docs/apps/polar-waveglass/package-manifest.json docs/apps/prism-symphony/package-manifest.json
    docs/apps/ripple-clockwork/package-manifest.json`.
  - Requirements: none (repository hygiene).
  - Depends on: T-R03G2304-033. — Verified 2026-12-26: ag-in-one-group exit 0, one filter line (group h); manifest-none exit 0, nine names; the six commits of this gate touch no path of the list Not touched
- [X] T-R03G2304-035 (lead) Documents, with counts as the logs print them.
  - Files: `README.md`, `docs/automatedtesting.md`.
  - Work: the R03-G23 row says "R03-G23-04 implemented, close pending", with the date, the nine installed kind names and
    the suite names; stills are named as simulator frames. The edit is made on a copy of `git show HEAD:README.md`,
    stored with `git hash-object -w` and staged with `git update-index --cacheinfo`; the same edit goes into the working
    tree and foreign hunks stay unstaged. `docs/automatedtesting.md` gains the R03-G23-04 entry (commands, pin rule,
    probe phases, export route, CI group, lessons) and its date.
  - Expected: exit 0. Docs commit; push.
  - Check: `docs` (row 26): `python3 scripts/validate_docs.py`.
  - Requirements: none (documents).
  - Depends on: T-R03G2304-034. — Verified 2026-12-26: README row "implemented, close pending" with the nine kinds and the suite names, staged as a blob; docs/automatedtesting.md entry; docs exit 0, 638 dossiers, 0 problems. The push is still open
- [X] T-R03G2304-036 (lead) The script tests, alone and one after the other.
  - Files: none.
  - Work: no other build, run-check, tick, ledger write or agent write runs meanwhile, in this or another gate. Each
    takes `--timeout 900`.
  - Expected: OK three times.
  - Check: `script-tests-a` (row 27): `python3 scripts/test_scripts.py -k '__main__.[A-L]*'`.
  - Check: `script-tests-b` (row 28): `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'`.
  - Check: `script-tests-c` (row 29): `python3 scripts/test_scripts.py -k 'tool_tests_*'`.
  - Requirements: none (repository tools).
  - Depends on: T-R03G2304-035. — Verified 2026-12-26: script-tests-a, -b and -c exit 0, run alone: 557 + 508 + 356 tests, OK three times
- [X] T-R03G2304-037 (lead) The CI read, deferred if need be.
  - Files: none.
  - Work: work never waits for CI. When the pushed head's run is not finished, the tick says that the read is deferred
    by the owner ruling of 2026-12-26 and gives the run id and the state seen. A real failure is fixed; a
    runner-capacity cancel is rerun with `gh run rerun --failed`.
  - Expected: the state, stated with its open runs; no claim of a green run that was not read.
  - Check: `ci-read` (row 30): `gh run list --workflow ci.yml --branch main --limit 3`.
  - Requirements: none (CI).
  - Depends on: T-R03G2304-036. — Verified 2026-12-26: ci-read exit 0: run 52036946061 pending, 52025726166 and 52023867461 cancelled; no green run is claimed. The commits of this gate are not pushed yet. Read deferred by the owner ruling of 2026-12-26
- [X] T-R03G2304-038 (lead) Reconcile the documents with the code.
  - Files: this spec directory.
  - Work: quickstart §Measured values and every "after <row>" of plan and research are filled from the records;
    deviations are dated amendments below. The hand-overs are written down:
    - R03-G23-05: translucent curtains with a readability check on ag-021, ag-061, ag-081 and the starts of ag-001 and
      ag-082 (plan R1), the diamond's height, the moving fan (Q5, C8);
    - R03-G23-06: the hit distances and one framing per level (plan R2);
    - X-R03-G23: the scene suites and stills on iOS 26.5, `stills/ios26`, both runtimes within 2/255.
  - Expected: `docs-r2` (the argv of row 26) exits 0 when a document changed.
  - Requirements: FR-R03G2304-007, FR-R03G2304-011.
  - Depends on: T-R03G2304-037. — Verified 2026-12-26: quickstart, plan and research carry the measured values, amendments A1 to A4 and the hand-overs are written; docs-r2 exit 0
- [X] T-R03G2304-039 (lead) Converge rounds.
  - Files: as the appended tasks name them.
  - Work: run `/speckit-converge`, then `/speckit-implement` for what it appended, each through its skill, until
    converge appends nothing. Each code commit follows the rule for later code commits.
  - Expected: the last converge run appends no task.
  - Requirements: every requirement, assessed again.
  - Depends on: T-R03G2304-038. — Verified 2026-12-26: round 1 of converge appended nothing (2026-12-26)
- [X] T-R03G2304-040 (lead) The close.
  - Files: `README.md` (as a blob, T-035); the ledger, through its script only.
  - Work: R03-G23-03 is recorded as pass, or this gate waits. No pin is "RECORD", and the last `pin-set` record is newer
    than the last scene edit. All 32 rows have an exit-0 record, or row 17 its measured move with F1 and F2. No argv
    names a physical destination. Row 31 runs after the last edit; `planning_index.py build`; row 32 last. Then `seal`,
    `record --result pass`, the README row "R03-G23-04 pass" with its date, the pre-push scan, push, and
    `migration_ledger.py next`.
  - Expected: row 31 prints nothing; row 32 exits 0.
  - Check: `ag-core-unchanged-r2` (row 31): `git diff --exit-code --stat 8470fde07 --
    Packages/ExperiencesRound03/AuroraGeode/Core Packages/ExperiencesRound03/AuroraGeode/CoreTests`.
  - Check: `catalog` (row 32): `python3 scripts/build_catalog.py --check`.
  - Requirements: none (close).
  - Depends on: T-R03G2304-039. — Verified 2026-12-26: ag-core-unchanged-r2, catalog exit=0 (catalog last); 36 passing, 2 failed attempts; record R03-G23-04 pass; README row "R03-G23-04 pass (2026-12-26)" staged as a blob; no physical destination in the gate's argvs; the last pin ran after the last test edit.

## Dependencies

- T-001 → T-002 → T-003 → the agents.
- Agent A: T-008 → T-009 → T-010 → T-012 → T-014 → T-019 → T-020. Agent B: T-006 → T-007 → T-011 → T-013 → T-015 →
  T-016 → T-017 → T-018. Agent C: T-004 → (T-005, T-006) → T-021 → T-022. Agent D: T-023.
- T-005, T-018, T-020 and T-021 → T-024 → T-025 → T-026. With T-022 and T-023 → T-027 → T-028 → T-029 → T-030 → T-031.
- T-031 → T-032 → … → T-040, one after the other.
- Stories: US1 has no story before it. US2 and US3 need US1's parts. US4 needs US1's parts and US2's rows. US5 needs the
  snapshot of US4. The drafts do not wait for each other; the installs do.

## Parallel example

1. After T-003: A (types), B (fixtures) and C (phase-1 probe) draft at the same time, each in its own files.
2. After T-005: C drafts phase 2 and the still tests while A and B finish; D starts when one of the three has handed in
   its last file.
3. Every `swift test`, mirror, simulator run and script-test run is alone.

## Implementation strategy

- **MVP:** phases 1 … 3: every setting becomes a scene whose shapes follow the readout.
- **Increments:** US2 (budgets), US3 (closure), US4 (records, digests, cache, refusals), then the host pins, then US5's
  stills, then the evidence.
- The gate closes only with all five stories.

## Coverage

The Requirements field of each task is the full map; these tables name the proving tests.

| Requirement | Proving test or check |
|---|---|
| FR-R03G2304-001 | `everyCurriculumLevelCompiles`, `varietyIsNotRead`, `digestsArePinned`; the signature of `compile` (P9); imports read in T-026 |
| FR-R03G2304-002 | `levelPartsShowTheLevel`, `boundsAndGaps` |
| FR-R03G2304-003 | `levelPartsShowTheLevel`, `crystalKeepsEveryFacet`, `witnessEditsChangeOnlyTheirParts` |
| FR-R03G2304-004 | `sourcesShowPointLockAndNumber`, `rodsEndOnTheExitPoints`, `spillsHaveTheirBead` |
| FR-R03G2304-005 | `curtainsFollowTheAurora`, `verdictFollowsThePhysicalJudge`, `counterexamples` |
| FR-R03G2304-006 | `recordsTextOfFxSmall`, `recordsDigestOfTheCurriculum`, `readoutIsTheKernels` |
| FR-R03G2304-007 | `cameraIsSteepAndShared`, `lightPointsAreTheMarks` |
| FR-R03G2304-008 | `everySceneFitsItsTier`, `rulesBoundFitsEveryTier`, `budgetsExistForEveryTier`, `stepDownSeam` |
| FR-R03G2304-009 | `everyPartIsClosed`, `countsDigest`, `boundsAndGaps` |
| FR-R03G2304-010 | `cacheEqualsCompileAndCountsPartBuilds`, `sceneCacheEvictsOldestPastItsCap`; `probe-r2` |
| FR-R03G2304-011 | `digestsArePinned`, `replayGivesOneScenePerSetting`, `compilingLeavesThePlayStateUnchanged`, `releaseAndRebuild`, `failureDrawsNothingPartial`; the clause on C8 by the poses (`sourcesShowPointLockAndNumber`) and the hand-over of T-038 (P8) |
| FR-R03G2304-012 | `refusals`, `refusalPopulation` |

| Edge case (code used in the tasks) | Test |
|---|---|
| E1 A crystal without cuts | `spillsHaveTheirBead`, `crystalKeepsEveryFacet` |
| E2 A side of length 1 (ag-061) | `levelPartsShowTheLevel`, `boundsAndGaps` |
| E3 The shortest ray | `rodsEndOnTheExitPoints` |
| E4 A source on another source's ray | `rodsEndOnTheExitPoints`, `everyPartIsClosed` |
| E5 Two sources, one band, one facet | `curtainsFollowTheAurora`, `counterexamples` |
| E6 Dark and stray at once | `counterexamples` |
| E7 Four sources (`r03-g23-wide`) | `everyCurriculumLevelCompiles`, `cacheEqualsCompileAndCountsPartBuilds` |
| E8 A certified-impossible level | `impossibleLevelStaysPhysical` |
| E9 A facet absent, or without target and light | `levelPartsShowTheLevel`, `curtainsFollowTheAurora` |
| E10 Not a board, or a tier outside 0 … 3 | `refusals`, `refusalPopulation` |
| E11 A memory warning or a lost GL context | `releaseAndRebuild` |

| Reason that cannot fire (spec) | Test |
|---|---|
| `budget`; `merged` over its budget | `rulesBoundFitsEveryTier` |
| the exact solid refuses | `crystalKeepsEveryFacet`, `everyPartIsClosed` |
| `framed`, `bevelledBox` refuse | `levelPartsShowTheLevel`, `curtainsFollowTheAurora` |
| `capsule` or `sphere` refuses | `rodsEndOnTheExitPoints`, `sourcesShowPointLockAndNumber` |
| `beads` refuses | `levelPartsShowTheLevel` |
| `glyphShape`, `flatPrism`, `band` refuse | `verdictFollowsThePhysicalJudge` |
| eviction during a witness replay | `witnessEditsChangeOnlyTheirParts` |

| Rows of the plan | Task | Rows of the plan | Task |
|---|---|---|---|
| 1, 2, 3 | T-001 | 18 | T-030 |
| 4 | T-005 | 19, 20 | T-031 |
| 5, 6 | T-024 | 21 | T-032 |
| 7, 8, 9 | T-025 | 22, 23 | T-033 |
| 10, 11, 12, 14 | T-026 | 24, 25 | T-034 |
| 13, 15, 16 | T-027 | 26 | T-035 |
| 17, F1, F2 | T-028 | 27, 28, 29 | T-036 |
| | | 30 | T-037 |
| | | 31, 32 | T-040 |

## Points (ruled by the lead on 2026-12-26: P1 … P10 as recommended)

Analyze carried P1 … P7 into the plan, the contract, research and quickstart, so the texts below describe the documents
before it. P8 … P10 stand in this file. P4: the lead alone edits `ci.yml`, so one writer is given.

- **P1: Push order.** Plan §Order of work 5 pushes after the CI measurement and builds for iOS only in step 6. The
  drawing and the still tests are empty on macOS, so uncompiled code would reach `origin/main`. *Recommendation:* push
  after the warm-up, as T-029 does, and change step 5. The warm-up stays a shell step, since `sim-27` attests the same
  tree; if you want a record of its own, add a row `build-27` to the plan first.
- **P2: Writer of the still tests.** The plan's file table gives agent D both the drawing and `AuroraGeodeStillTests`,
  so D would test its own code. *Recommendation:* agent C writes the still tests, as here; change that line of the plan.
- **P3: Base of rows 1, 3 and 31.** R03-G23-03 still has 12 open tasks, among them converge, which may touch `AG/Core`
  or `AG/CoreTests`. The rows would then fail without a fault of this gate, and the plan has no rule for it.
  *Recommendation:* the base rule of §Conventions; add it to the plan. If the resource or a digest changed, the model
  runs again before anything else.
- **P4: Group a without Aurora Geode may still be above 432 s.** The log of `R03-G23-03.ci-mirror-a` (352.6 s) holds
  neither the look tests of Photon Orchard nor the curriculum tests of Snowflake Foundry and Geode Locksmith, which
  are all in group a by now. The plan expects 330 … 430 s for F2 and has no rule above that. *Recommendation:* 432 …
  459 s is a recorded warning, the line the sibling gates use; above 459 s Snowflake Foundry joins the new group and
  both groups are measured again. R03-G24-03's plan has its own rule for moving that game, so agree on one writer
  first.
- **P5: No format for the measured coverage.** Quickstart §Measured values asks for it, but contract §7 names no line
  that prints it. *Recommendation:* add Phase Garden's `PROBE still-coverage <id> <runtime> covered <n> drawn <r> stray
  <r>` to contract §7.
- **P6: The refusal population is not reproducible in Swift.** The 8,000 settings of research D5 come from Python's
  random generator, and the contract gives no population. *Recommendation:* the 2,541 enumerated settings of T-017. The
  counts were computed with the plan's model on 2026-12-26: its ordered refusals and its board rule agree on all of
  them.
- **P7: No budgets for the step-down test.** Spec and contract name the seam without values. *Recommendation:* ag-077's
  target with 9,000, 8,000, 5,000 and 4,900 vertices (T-011), so that every row and the refusal occur once.
- **P8: FR-R03G2304-011 asks that a picture between two settings follows C8, and this gate builds none** (Q5).
  *Recommendation:* count the clause as met by the poses of the snapshot (`sourcesShowPointLockAndNumber`) and the
  hand-over in T-038, so that analyze and converge do not append a task for it.
- **P9: `varietyIsNotRead` proves little.** `compile` takes a level, and a level holds no palette or variety, so the
  signature already excludes both. *Recommendation:* keep the test, since the contract counts 34, and cite the signature
  as the proof.
- **P10: Number of agents.** Plan §Order of work allows three agents at once and names four. *Recommendation:* keep
  three at once with D starting last, as written here.

## Amendments (implement, 2026-12-26)

1. **A1 — The bed's still colour is (0.16, 0.20, 0.28), not (0.10, 0.12, 0.16).** `sim-27` (exit 65) drew only 92.7 …
   94.2 % of the covered pixels of the five stills, with 0 % stray. The missing pixels are the far part of the bed. The
   shared `Mesh.band` with inner radius 0 smooths its normals across the rim, so the flat bed is shaded like a dome and
   its far side gets the ambient light alone: 0.16 · 0.15 · 255 = 6, below the limit of 8 at which a pixel counts as
   lit. With 0.28 the darkest bed pixel has 11. Both limits (95 %, 8) are unchanged; no geometry, digest or pin changed.
2. **A2 — The dome shading stays and goes to R03-G23-05**, whose own shading must light the bed's flat top with the
   normal (0, 1, 0). Phase Garden's bed has the same builder (R03-G21-05).
3. **A3 — `host-scene-r2` (exit 1) was started before the pins were written in** (T-025); `host-scene-r3` replaces it.
4. **A4 — Group a took 455 s**, so Aurora Geode has its own CI group h (T-028).

## Hand-overs (2026-12-26)

- **R03-G23-05**: translucent curtains, with a readability check on ag-021, ag-061, ag-081 and the starts of ag-001 and
  ag-082 (plan R1); the pips over the sources, which cannot be read at 256 px; the diamond's height; the moving fan (Q5,
  C8); the bed's flat top lit with the normal (0, 1, 0) (A2).
- **R03-G23-06**: the hit distances and one framing per level (plan R2).
- **X-R03-G23**: the scene suites and stills on iOS 26.5, `stills/ios26`, both runtimes within 2/255.
