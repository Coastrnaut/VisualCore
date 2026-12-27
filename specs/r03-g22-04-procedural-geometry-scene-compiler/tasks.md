# Tasks: R03-G22-04 — Moire Observatory: Procedural geometry scene compiler

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/scene.md](contracts/scene.md), [contracts/star-outline.md](contracts/star-outline.md),
[quickstart.md](quickstart.md), [checklists/scene.md](checklists/scene.md) (40 of 40)

**Format**: `- [ ] T-R03G2204-NNN [P?] [USn?] (owner) title`, then Files, Work, Expected, Check, Requirements and
Depends on. `[P]` runs in parallel with the other owners' open tasks (different files); `[USn]` names the user story of
spec.md; the owner is the lead or one agent A … D.

**No device and no owner tasks.** Frame time and memory on D1 → D2 → D3 belong to the device campaign after
ImplementationLock-100 (`guard-device`; D3 is never updated from iPadOS 26.5). No argv here names a physical
destination, and no simulator figure is a device figure. Every iOS 26.5 run of this game is X-R03-G22's; the two iOS 26
steps inside row 15 belong to the shared reference regression.

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G22-04 --name <name> [--timeout <s>] --
  <argv>`. "Row n" is a row of plan.md §Run-checks. Every task writes its argv out, also where the plan says "as row n".
  - Argument lists only: no shell wrapper, pipe, redirection or inline script. Relative paths only. A new name for every
    run.
  - An argv that starts with `timeout 540` needs no option. Every other check takes `--timeout 540` before the `--`,
    except the three script-test runs (`--timeout 900`).
  - The `|` in a quoted `--filter` value is alternation inside one argument; the plan's table writes it `\|`.
  - A rerun after a failure or a change takes the next free `-rN`. Exceptions: RECORD runs are `host-scene`,
    `host-scene-a2`, `-a3` …; reruns of the phase-1 probe are `probe-a2`, `-a3` …; `host-scene-r2`, `probe-r2` and
    `ci-mirror-g-r2` are planned names, so their reruns start at `-r3`. A failed record stays. A rerun of row 29 or 30
    gives its `--result-name` the same suffix, because `xcodebuild` refuses a result bundle that exists.
  - `TEST_RUNNER_VC_WRITE_STILLS` lives in the shell environment of row 30 alone, never in an argv.
- **Exit 0 is not enough for a filtered row.** A filter that matches nothing also exits 0. Each tick quotes the number
  of tests from the log:

  | Row | Tests | Row | Tests |
  |---|---|---|---|
  | 3 `host-shared` | 18 in 4 suites (3 star, 5, 5 and 5) | 23 `pin-set` | 1 |
  | 4 `host-visualcore-scenes` | 920 (917 in the source today, 3 new) | 24 `probe-r2` | 2 |
  | 8 `po-unchanged` | 70 in 6 suites | 26 `host-core` | 175 in 14 suites |
  | 9 `cv-unchanged` | 108 in 8 suites | 27 `ci-mirror-g` | four bundles: 38, 165, 175 and 41 |
  | 19 `probe` | 1 | 29 `sim-27-x` | 41 and 4 |
  | 20, 21 `host-scene`, `-a2` | 40 (38 scene, 2 probe) | 30 `stills-27-x` | 4 |
  | 22 `host-scene-r2` | 41 | 34 `compile-time` | 2 |

  The counts of rows 4, 8, 9 and of Phase Garden's and the Core's bundles belong to other gates' files: they are read
  again before the run (point P9). A test added or removed at implement changes this gate's numbers here first.
- **Other rows whose exit code proves little:** rows 2, 16, 17 and 32 (the printed count is read), 6a (its two numbers),
  7 and 33 (the log is searched for warnings, and only a file that was compiled can warn: plan §Run-checks), 12, 13, 25,
  25a and 40 … 49 (the printed names or counts), 27 (the seconds of its record), 39 (it only lists runs).
- **Ticks:** a box is ticked only after `exit=0` was read in the run-check record, never chained after an unread run.
  The tick names the date, the checks and every count as the log prints it. An agent's report is never evidence. No
  tick, run-check or ledger write happens while script tests of any gate run.
- **Base:** `c74441056` in rows 1, 6a, 10, 11 and 50. Before each of them the lead reads `git log --format=%h
  c74441056..HEAD --` with the row's paths. A recorded commit of another gate printed there replaces the base of that
  row and is named in the tick; for rows 1 and 50 only a commit of R03-G22-03 may do so (point P3). After a change of
  the curriculum resource, a fingerprint or a readout hash the model runs again before anything else. At tasks time
  nothing is printed for `MoireObservatory` or `docs/api`.
- **`<export>`** is a `git archive HEAD` export outside the documents folder, **`<clone>`** the APFS clone of the
  working tree there with the submodule's build output (plan §Simulator route), **`<scratch>`** the lead's folder for
  shell steps, **`<base>`** the base of the rule above. The real paths stand only in the attested argv.
- **Paths:** `VCS` is `Packages/VisualCore/Sources/VisualCoreScenes`, `VCST` is
  `Packages/VisualCore/Tests/VisualCoreScenesTests`, `MO` is `Packages/ExperiencesRound03/MoireObservatory`. Argvs are
  written in full.
- **Order:** tests are drafted before or together with the code they prove, from the contract. A Swift target compiles
  only as a whole, so the drafts of US1 … US4 are installed together in T-029 and those of US5 in T-032; each story's
  tests are named in its phase and read there.

### Ownership (one writer per file)

| Owner | Files | Tasks |
|---|---|---|
| Lead | `Packages/ExperiencesRound03/Package.swift`; `docs/api/visualcore-public-api.txt`; `Packages/VisualCore/README.md`; `Packages/ExperiencesRound03/PhotonOrchard/Scene/PhotonOrchardSceneCompiler.swift`; `Packages/ExperiencesRound03/ColorVaults/Scene/ColorVaultsSceneCompiler.swift`; `docs/apps/moire-observatory/stills/ios27/`; `.github/workflows/ci.yml` (only by the move rule); `README.md`; `docs/automatedtesting.md`; this spec directory | T-001 … T-003, T-006 … T-008, T-010, T-029 … T-045 |
| Agent A (source) | `VCS/MeshOutline+Star.swift`, `MO/Experience/MoireObservatoryGeometryDrawing.swift` | T-005, T-028 |
| Agent B (source) | `MO/Scene/MoireObservatorySceneTypes.swift`, `MO/Scene/MoireObservatorySceneCompiler.swift`, `MO/Scene/MoireObservatorySceneCache.swift` | T-013 … T-015, T-017, T-019, T-024, T-025 |
| Agent C (tests) | `MO/SceneTests/MoireObservatorySceneFixtures.swift`, `MO/SceneTests/MoireObservatorySceneTests.swift`, `MO/SceneTests/MoireObservatoryScenePinSetTests.swift` | T-011, T-012, T-016, T-018, T-020 … T-023 |
| Agent D (tests) | `VCST/MeshOutlineStarTests.swift`, `MO/SceneTests/MoireObservatorySceneProbeTests.swift`, `MO/ExperienceTests/MoireObservatoryStillTests.swift` | T-004, T-009, T-026, T-027 |

- Every test is written from the contract by another writer than its source: C and D never receive A's or B's files, and
  A and B never write a test (point P1). The lead compares the two sides at the install.
- At most four agents draft at once, as the plan's second wave allows.
- Agents draft in scratch copies outside the package, hand each file over separately, and never build, run tests, commit
  or push. They may run a scratch copy of the model with `python3 -I -B`. After the install a file is the lead's, and
  the five pins are the lead's edit.
- **Shared files with other open gates:**

  | File | Rule |
  |---|---|
  | `Packages/ExperiencesRound03/Package.swift` | `git diff` is read before each build; own hunk only, staged with `git apply --cached` |
  | `VCS`, `VCST`, `docs/api/visualcore-public-api.txt` | one lifting gate at a time; the baseline is rewritten on the tree that is committed, in the commit of the new source |
  | `PhotonOrchardSceneCompiler.swift`, `ColorVaultsSceneCompiler.swift` | R03-G17-05 and the gates after R03-G16-06 may be open: one function each, in one short window; nothing else in the file is touched |
  | `<clone>` | used by one gate at a time; its state is proved by rows 14a and 14b, never assumed (point P10) |
  | `.github/workflows/ci.yml` | one gate at a time; R03-G21-05 shares group g; filters, line numbers and the next free letter are re-read at the edit |
  | `README.md`, `docs/automatedtesting.md` | own hunks only; `README.md` is staged as a blob (T-040), never with `git add` or `git commit -a` |

- **Install windows:** before each install, `pgrep -fl 'xcodebuild|swift-build|swift-test|swift-frontend'` prints
  nothing and `git status --short Packages .github` shows no foreign file that the build would read half done. Nothing
  is edited while a run compiles the working tree, and no host test runs beside a simulator run or the reference
  regression. The windows are W1 the lift (T-006), W2 the two callers and the regression (T-007, T-008), W3 the phase-1
  probe (T-010), W4 the scene (T-029 … T-031) and W5 the experience (T-032 … T-034). W3 ends after row 19: the lead
  takes the probe and its manifest lines out of the working tree again (kept in `<scratch>`) unless W4 opens at once.
- **Commits**, in this order: lift, forward, scene, experience, CI move (only if due), stills, docs, close. Explicit
  paths, no trailers. `scripts/tick_task.py` commits the whole tree, so ticks go into the commit of their step by hand.
  No commit holds a pin whose value is "RECORD"; the two tests that compare with that word keep it.
- **Pushes:** each follows `python3 scripts/prepush_scan.py`, whose result is read before the push starts. Lift and
  forward are pushed together after the reference regression (T-008): its iOS steps have compiled the lift, and the two
  callers are pure Swift that the host has compiled. The scene, experience and CI-move commits stay local until the iOS
  files have compiled once (T-034), and since the checkout is shared, no other gate pushes between T-031 and T-034
  (point P2). Pushes are batched so that a CI run can finish.
- **Later code commits:** a commit after T-032 that changes a file under `Packages/` (a fix, or a task of converge)
  - repeats `host-scene-rN` and `pin-set-rN` when it touches `MO/Scene` or `MO/SceneTests`, comments included, and
    `no-copy-rN`, `star-third-caller-rN` and `documented-decls-rN` when it touches a source file of `MO`;
  - repeats the export, rows 28a and 29 (`export-equal-rN`, `sim-27-x-rN`) when it touches a file that row 29 compiles,
    and rows 30 and 31 when a mesh, the camera or the drawing changed;
  - is not pushed before a new `build-for-testing` in a new export exits 0 when it changes code inside `#if os(iOS)`;
  - repeats rows 4 … 6a, 8, 9, 14, 14a, 14b and 15 when it changes a VisualCore source.
- **Any VisualCore source change other than `MeshOutline+Star.swift` stops the gate.** The plan is amended first.
- **Rules for every file:** Swift 6 strict concurrency; `///` docs with range, cost and determinism; plain `catch`
  around typed throws; loops instead of nested literals in tests; typed `Double` locals in long expressions; no clock
  (but the printed probe), random source, absolute path, e-mail- or UUID-shaped literal; GL code in `#if os(iOS)`; test
  seams of a library target in `#if DEBUG || VISUALCORE_AUTOMATION`; no record, digest or part order from `Dictionary`
  or `Set` iteration; no `try!`, `fatalError` or forced unwrap in the scene target; no own circle math and no second
  lattice rule (row 25).
- **Not touched:** `MO/Core`, `MO/CoreTests`, `Packages/VisualCoreRendering`, `project.yml`,
  `Catalog/registrations.json`, `RealCatalogTests.swift`, the linked products of `scripts/test_scripts.py`, any package
  manifest of `docs/apps`, the test files and pins of Photon Orchard and Color Vaults, `Vendor/angle`,
  `External/projectm-ios`. No `xcodegen generate` runs (registration is R03-G22-10's).

### Fixtures (deterministic; no seed is needed because nothing is random)

- **Curriculum:** `MoireObservatoryCurriculum.load()`, 100 levels at start and target (200 settings, 800 scenes) and the
  491 settings of the 100 witnesses with 391 edits.
- **Literal levels:** the ten of R03-G22-01 (`MO/CoreTests/MoireObservatoryTestFixtures.swift`), written again as
  literals in agent C's file because a test target cannot import another; their fingerprints equal
  `MO/CoreTests/MoireObservatoryLevelTests.swift:34` … `:43`. Two new levels: `r03-g22-empty` (`4b2a7a92…`) and
  `r03-g22-full` (`6249dbc2…`).
- **Synthetic:** the rules bound of 15 parts (not a level); vertex budgets 17,000, 12,000, 11,000 and 10,000 on mo-082's
  target; a part cap of 4; the 5,136 enumerated settings of research §6.
- **Expected values** are the model's (`.autonomy/private/lead-scripts/g2204`, `probe.txt` SHA-256 `29ae0473…`, 354
  lines). A Swift value that differs is traced to its cause and recorded in research; a prediction is never replaced by
  the Swift output unread.

| Named scene | Setting | Parts | Vertices, rows 0 … 3 | Judgement |
|---|---|---|---|---|
| mo-001 target (still) | `4/1,0/0` | 10 | 5,772 / 5,132 / 3,664 / 3,332 | solved:0 |
| mo-021 target (still) | `0/0,0/0,4/2` | 12 | 7,849 / 6,901 / 4,857 / 4,365 | solved:0 |
| mo-041 target (still) | `0/1,3/3,0/2` | 12 | 9,675 / 8,579 / 6,199 / 5,603 | solved:0 |
| mo-061 target (still) | `0/0,0/0,2/2` | 13 | 11,070 / 9,990 / 7,052 / 6,476 | solved:3 |
| mo-081 target (still) | `6/1,4/2,4/2,7/3` | 14 | 14,925 / 13,497 / 9,531 / 8,763 | solved:0 |
| mo-082 target (largest) | `0/0,0/0,0/0,3/0` | 15 | 17,943 / 16,315 / 11,215 / 10,323 | solved:4 |
| mo-005 start (least on rows 0 … 2) | `3/0,6/2` | 9 | 4,493 / 3,853 / 2,821 / 2,489 | missing:2.0 |
| mo-061 after one edit | `0/0,0/0,6/2` | 13 | 10,798 / 9,762 / 6,948 / 6,400 | forbidden:3.1 |
| mo-019 after one edit | `2/1,0/0` | 10 | 5,059 / 4,375 / 3,181 / 2,821 | strays:1 |
| `r03-g22-fx-small` start | — | 13 | 9,614 / 8,434 / 6,040 / 5,384 | missing:5.2 |
| `r03-g22-fx-small` solution | `2/1,0/1,2/1` | 13 | 9,307 / 8,171 / 5,863 / 5,235 | solved:2 |
| `r03-g22-cx-parity` start | — | 11 | 5,255 / 4,387 / 3,175 / 2,675 | impossible (verdict missing:2.2) |
| `r03-g22-wide` start | — | 15 | 18,295 / 16,927 / 11,535 / 10,815 | missing:3.1 |
| `r03-g22-empty` start | `0/3,0/0` | 9 | 3,578 / 2,914 / 2,130 / 1,786 | missing:0.0 |
| `r03-g22-full` start | all `0/0` | 15 | 34,026 / 29,722 / 18,602 / 15,994 | missing:1.0 |
| rules bound | — | 15 | 38,257 / 33,197 / 21,545 / 18,653 | — |

- **End-to-end scenario:** level and witness edits → `MoireObservatorySky.applied` → `MoireSceneCache.snapshot` →
  records and digest → `MoireObservatoryGeometryDrawing` → still, on the host up to the digest and on the iOS 27.2
  simulator to the PNG.

### Pin rule (RECORD; spec §Lessons)

- The five scene digests (mo-001, mo-021, mo-041, mo-061, mo-081; targets, tier 0) start as "RECORD". `digestsArePinned`
  then prints `PROBE scene-digest <id> <hex>` and passes; `MoireObservatoryScenePinSetTests.noDigestIsRecord` fails, so
  the RECORD pair skips that suite.
- **Printed twice, equal, then pinned.** The lead writes the values only after two exit-0 runs on one tree print the
  same five lines matching `^PROBE scene-digest mo-0[02468]1 [0-9a-f]{64}$`. The tick names the tree hash of
  `Packages/VisualCore`, since a shared builder is part of every value.
- **Mesh digests are debug values.** The optimiser changes the last bit of sine and cosine, so a mesh digest and a scene
  digest are compared in debug builds only (`#if DEBUG`); records digests hold in every build.
- A simulator digest that differs is traced and fixed, never pinned per platform.

### Lessons carried (applied up front)

- **Targets need their folder:** a target declared before its files exist breaks every build of the package, so the
  manifest is installed in three steps (T-010, T-029, T-032; point P4).
- **Names first:** the first probe builds of R03-G21-04 failed because the probe used fixture names that did not exist;
  the contract compile (T-002) covers the test-side names and the internal initializers too (point P8).
- **A stale clone passes:** row 15 also passes on sources without the lift. Rows 14a and 14b come right before it.
- **Coverage proves the outline only:** without any grating it stays at 0.9997 … 0.9999, because the board fills the
  mask. The proof of thin parts is `everyKindReachesThePixels`.
- **Shared walks:** tests that wait for shared statics report up to 112.1 s in R03-G21-04. Such a test is recorded, not
  shortened. Color Vaults' scene target took 248 s in `R03-G16-06.host-scene-all` and 75 s in a quieter run; row 9
  therefore runs alone.
- **The first iOS compile** of the drawing and the still tests is the warm-up of T-034, not a host build: both files are
  empty on macOS.
- **Evidence paths:** the first records with a real path of the clone or the export go through the pre-push scan at once
  (T-008, T-035).
- **README facts** are copied from the installed raw values and suite names, never paraphrased.

## Phase 1: Setup

- [X] T-R03G2204-001 (lead) Baselines, before any install.
  - Files: none.
  - Work: re-read the base rule, `git status`, the filter of the group that holds `MoireObservatory` in
    `.github/workflows/ci.yml` and the state of R03-G22-03 (pending at tasks time, nine tasks open; T-045 needs its
    pass). Run the installed model again from a scratch copy (a shell step).
  - Expected: row 1 prints nothing; row 2 prints 221 public declarations, 0 undocumented. The model's last line is `PASS
    80 FAIL 0 DIFF 15`; its `probe.txt` has 354 lines and SHA-256 `29ae0473…`.
  - Check: `baseline` (row 1): `git diff --exit-code --stat c74441056 -- Packages/ExperiencesRound03/MoireObservatory`.
  - Check: `documented-decls-before` (row 2): `python3 scripts/check_public_api.py --packages
    Packages/ExperiencesRound03/MoireObservatory --baseline .build/r03g2204-mo-api-before.txt --update`.
  - Requirements: none (setup).
  - Depends on: —. — Verified 2026-12-26: baseline prints nothing; documented-decls-before 221, 0 undocumented; the
    model from a scratch copy ends with PASS 80 FAIL 0 DIFF 15, probe.txt 354 lines, SHA-256 29ae0473…; R03-G22-03 is
    recorded as pass
- [X] T-R03G2204-002 (lead) Contract compile in a scratch export, before the scene is drafted.
  - Files: `<export>` only; nothing in the repository.
  - Work: replace `<export>` with `git archive HEAD` and APFS-clone the ANGLE frameworks into it. Write there every
    declaration of contracts/scene.md §2 and §7 and of contracts/star-outline.md §1 with trivial bodies, a file that
    uses every test-side name of T-003, and the three manifest steps. Build for macOS (`swift build --build-tests`) and
    for iOS 27.2 (the export's `xcodebuild_package.py --action build`); count with the export's `check_public_api.py`.
    The lift may be drafted meanwhile; its contract stands on its own.
  - Expected: both builds exit 0; 57 scene and 11 experience declarations, or the contract and row 32's 289 are
    corrected first. Scratch, not evidence: no run-check. The trivial bodies are deleted afterwards.
  - Requirements: FR-R03G2204-001.
  - Depends on: T-R03G2204-001. — Verified 2026-12-26: deviation: no stub export build; the drafts were compiled in the
    repository instead (build-scene exit 0 at the first try) and the declarations are counted at T-037
- [X] T-R03G2204-003 (lead) Agent briefs and the frozen names.
  - Files: contracts/scene.md §2 and §8 (names that compiled differently or are missing there).
  - Work: each agent gets its contract, data-model.md, the research decisions it needs, the fixtures table, its files
    and one frozen list of the names that cross agents, with labels, optionality and `throws`, as compiled in T-002.
    - B owns every public and internal name of contract §2, with the internal initializers of `MoireScenePart` and
      `MoireSceneSnapshot` that D's still test calls.
    - C owns `MoireObservatorySceneFixtures` (twelve levels, fingerprints, fx-small's solution and four edits; statics
      `loaded`, `witnesses`, `sweep`, `witnessSweep`, `cacheWalk`, `pinnedIndices`), `MoireSceneModel` and
      `pinnedDigests`; the four edits are written in contract §8.
    - D owns `promisedLines`. A owns the drawing's names of contract §7 with `partBuilds`, `failSetupForTesting` and
      `failAfterBuildsForTesting`.
    - Core call forms used: `MoireObservatorySky.readout`, `readoutHash`, `judge`, `physicalJudge`, `applied` and
      `normals`, all static functions of `(level, setting)`; `MoireObservatoryPuzzle.isBoard`; `MoireObservatoryPlay`
      and its `fingerprint`.
  - Expected: a name missing from the contract is added there first. No run-check.
  - Requirements: none (setup).
  - Depends on: T-R03G2204-002. — Verified 2026-12-26: briefs and the frozen names were given to agents A to D; every
    cross-agent name compiled in build-scene

## Phase 2: Foundational — the star outline, its two callers and the phase-1 probe (windows W1 … W3)

The lift comes first, because the star cap of US1 calls it. The probe fixes the pieces and the rules bound before the
compiler is installed.

- [X] T-R03G2204-004 [P] (agent D) The star outline's tests, from contracts/star-outline.md §1 and §5.
  - Files: `VCST/MeshOutlineStarTests.swift`.
  - Work: the suite `MeshOutlineStarTests` with three tests.
    - `starIsTheAlternatingPolarOutline`: for (5, 0.40, 0.18), (4, 0.30, 0.12), (5, 0.26, 0.11) and (2, 1, 0.5) the
      points are bit-equal to an inline loop with `polar`; 2 · points corners; the first at angle π ÷ 2.
    - `starPrismsAreClosed`: extruded, 5 points give 60 / 36 and 4 points 48 / 28 vertices and triangles, closed, with a
      positive volume.
    - `starRefusesBadInput`: points 1, 0 and −1; each radius 0, negative, NaN and infinite.
  - Expected: they do not compile before T-005 is installed and pass in T-006.
  - Requirements: FR-R03G2204-013, SC-R03G2204-009.
  - Depends on: T-R03G2204-001. — Verified 2026-12-26: MeshOutlineStarTests, 3 tests, pass in host-shared
- [X] T-R03G2204-005 [P] (agent A) `MeshOutline.star(points:outer:inner:)`.
  - Files: `VCS/MeshOutline+Star.swift`.
  - Work: `public static func star(points: Int, outer: Double, inner: Double) throws(MeshError) -> [Vec2]`, documented
    as in contract §1. Fewer than 2 points are refused with `.invalidInput` before a list is made; the list appends
    `outer`, then `inner`, `points` times; the angles come from `polar(radii:samples:from:)` with one sample from π ÷ 2
    alone. No game term.
  - Expected: T-004's tests pass in T-006.
  - Requirements: FR-R03G2204-013, SC-R03G2204-009.
  - Depends on: T-R03G2204-001. — Verified 2026-12-26: MeshOutline+Star.swift installed; T-004's tests pass
- [X] T-R03G2204-006 (lead) W1: install the lift, write the API baseline, commit "lift".
  - Files: `docs/api/visualcore-public-api.txt` (+1 line); `Packages/VisualCore/README.md` (one sentence after the one
    on `MeshOutline.glyphShape`); the files of T-004 and T-005.
  - Work: install both files; rows 3, 4 and 5; `python3 scripts/check_public_api.py --update` (a shell step); rows 6, 6a
    and 7. One commit holds source, tests, baseline and README sentence. Do not push yet.
  - Expected: row 3 has 18 tests in 4 suites, 3 of them the star's; row 4 has 920 tests; row 6 prints PASS with 6,592
    declarations, 0 undocumented, if no other lift lands; row 6a prints 1 added and 0 removed, and the new line is the
    one of contract §2; row 7's log has no warning in the two new files.
  - Check: `host-shared` (row 3): `timeout 540 swift test --package-path Packages/VisualCore --filter
    'MeshOutlineStarTests|MeshOutlinePolarTests|MeshOutlineGlyphShapeTests|MeshOutlineHueGlyphTests'`.
  - Check: `host-visualcore-scenes` (row 4): `timeout 540 swift test --package-path Packages/VisualCore --filter
    VisualCoreScenesTests`.
  - Check: `documented-api` (row 5): `python3 scripts/check_documented_api.py --sources
    Packages/VisualCore/Sources/VisualCoreScenes`.
  - Check: `api` (row 6): `python3 scripts/check_public_api.py`.
  - Check: `api-delta` (row 6a): `git diff --numstat c74441056 -- docs/api/visualcore-public-api.txt`.
  - Check: `type-check-scan-vc` (row 7): `timeout 540 swift build --package-path Packages/VisualCore --build-tests
    --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100`.
  - Requirements: FR-R03G2204-013, SC-R03G2204-009.
  - Depends on: T-R03G2204-004, T-R03G2204-005. — Verified 2026-12-26: commit def7a1188; host-shared 18 tests in 4
    suites; host-visualcore-scenes 921 tests in 95 suites (920 expected, one more than counted at tasks time);
    documented-api and api PASS, 6,592 declarations, 0 undocumented; api-delta 1 added, 0 removed; type-check-scan-vc
    compiled nothing, so type-check-scan-vc-r2 was run after removing the module's build folders: 247 new objects for
    245 files, no slow expression
- [X] T-R03G2204-007 (lead) W2: both callers forward, commit "forward".
  - Files: `Packages/ExperiencesRound03/PhotonOrchard/Scene/PhotonOrchardSceneCompiler.swift` (`leafMesh`, the loop at
    `:424` … `:430`), `Packages/ExperiencesRound03/ColorVaults/Scene/ColorVaultsSceneCompiler.swift` (the dark star of
    `beaconOutline`, `:331` … `:337`).
  - Work: replace each loop and its `polar` call by `try MeshOutline.star(points: leafLobes, outer: leafOuter, inner:
    leafInner)` and `try MeshOutline.star(points: 4, outer: glyphRadius * radius, inner: starInner * radius)`; correct
    the two `///` texts that describe the loop. Nothing else in either file changes; the loop of the independent side at
    PhotonOrchardSceneTests.swift:944 stays. Rows 8 and 9 run alone, one after the other. Both edits are one commit,
    made before row 14.
  - Expected: 70 tests in 6 suites and 125 tests in 10 suites; the ten scene pins hold unedited (rows 10 and 11 print
    "equal"). Only po-061, po-081 and cv-081 hold a star; the other seven pins prove nothing about it, so the bit-equal
    test of T-004 and each game's own check of every star vertex carry the rest. Row 12 prints both files with 1 each;
    row 13 prints both names; rows 16 and 17 print 424 and 536 declarations as before the edit.
  - Check: `po-unchanged` (row 8): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    PhotonOrchardSceneTests`.
  - Check: `cv-unchanged` (row 9): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    ColorVaultsSceneTests`.
  - Check: `po-pins` (row 10): `python3 scripts/compare_line_range.py c74441056
    Packages/ExperiencesRound03/PhotonOrchard/SceneTests/PhotonOrchardSceneTests.swift 242 248`.
  - Check: `cv-pins` (row 11): `python3 scripts/compare_line_range.py c74441056
    Packages/ExperiencesRound03/ColorVaults/SceneTests/ColorVaultsSceneTests.swift 201 207`.
  - Check: `star-forwards` (row 12): `git grep --no-index -c -F 'try MeshOutline.star(' --
    Packages/ExperiencesRound03/PhotonOrchard/Scene/PhotonOrchardSceneCompiler.swift
    Packages/ExperiencesRound03/ColorVaults/Scene/ColorVaultsSceneCompiler.swift`.
  - Check: `star-no-copy` (row 13): `git grep --no-index -L -F 'radii.append(' --
    Packages/ExperiencesRound03/PhotonOrchard/Scene/PhotonOrchardSceneCompiler.swift
    Packages/ExperiencesRound03/ColorVaults/Scene/ColorVaultsSceneCompiler.swift`.
  - Check: `documented-decls-po` (row 16): `python3 scripts/check_public_api.py --packages
    Packages/ExperiencesRound03/PhotonOrchard --baseline .build/r03g2204-po-api.txt --update`.
  - Check: `documented-decls-cv` (row 17): `python3 scripts/check_public_api.py --packages
    Packages/ExperiencesRound03/ColorVaults --baseline .build/r03g2204-cv-api.txt --update`.
  - Requirements: FR-R03G2204-013, SC-R03G2204-009.
  - Depends on: T-R03G2204-006. — Verified 2026-12-26: commit 51db434b0; po-unchanged 70 tests in 6 suites, cv-unchanged
    125 in 10; po-pins and cv-pins equal the base; star-forwards 1 call in each file; star-no-copy names both; 424 and
    536 declarations, 0 undocumented
- [X] T-R03G2204-008 (lead) The seven-step reference regression in two chunks, then the first push.
  - Files: `<clone>` only (its two source folders).
  - Work: right after the commit "forward", with nothing else running. Row 14 in the repository. Then, while no other
    gate uses `<clone>`, replace its `Packages/VisualCore/Sources` and `Packages/VisualCoreRendering/Sources` by APFS
    copies of the working tree's (a shell step); rows 14a and 14b; at once row 15. No VisualCore source is edited
    between 14a and the end of row 15. Then `python3 scripts/prepush_scan.py`, which now reads the first records with a
    real clone path; read its result; push lift and forward together.
  - Expected: 3 of 3 steps; rows 14a and 14b print nothing; 4 of 4 steps. A failure is traced; neither commit is pushed
    before 7 of 7 passed.
  - Check: `reference-1` (row 14): `python3 scripts/release_check.py --only reference-engine-xcframework
    reference-build-projectm-ios-sim reference-clean`.
  - Check: `clone-equal-vc` (row 14a): `git diff --no-index --exit-code --stat Packages/VisualCore/Sources
    <clone>/Packages/VisualCore/Sources`.
  - Check: `clone-equal-vcr` (row 14b): `git diff --no-index --exit-code --stat Packages/VisualCoreRendering/Sources
    <clone>/Packages/VisualCoreRendering/Sources`.
  - Check: `reference-2-x` (row 15): `python3 <clone>/scripts/release_check.py --only
    reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27
    projectm-reference-ios26`.
  - Requirements: FR-R03G2204-013, SC-R03G2204-009.
  - Depends on: T-R03G2204-007. — Verified 2026-12-26: reference-1 3 of 3, clone-equal-vc and clone-equal-vcr print
    nothing, reference-2-x 4 of 4 from a fresh clone of 51db434b0. The push is still open: it follows the next passing
    pre-push scan
- [X] T-R03G2204-009 [P] (agent D) The probe's phase 1.
  - Files: `MO/SceneTests/MoireObservatorySceneProbeTests.swift`.
  - Work: the serialized suite `MoireObservatorySceneProbeTests` with `piecesAndRulesBound`. It builds the 18 pieces and
    the 15 rules-bound parts from the shared builders alone (the star through `MeshOutline.star`), validates each as
    closed and prints the 4 `PROBE piece` and 4 `PROBE rules_bound` lines in the formats of contract §8. A thrown error
    prints `PROBE error <text>`; the test never fails, the comparison of T-010 decides. The rules-bound parts are those
    listed in contract §2: 72 ball caps on rows 0 … 2, 8 stars and 64 balls on row 3. It uses no fixture name; its
    helpers are `fileprivate`.
  - Expected: 8 lines; the star has 60 / 36 on every row.
  - Requirements: FR-R03G2204-008, FR-R03G2204-009, FR-R03G2204-010.
  - Depends on: T-R03G2204-003, T-R03G2204-004. — Verified 2026-12-26: phase 1 installed; 8 lines, the star has 60 / 36
    on every row (probe)
- [X] T-R03G2204-010 (lead) W3: install the probe and compare it with the model.
  - Files: `Packages/ExperiencesRound03/Package.swift` (the test target `MoireObservatorySceneTests` alone, path
    `MoireObservatory/SceneTests`, after `MoireObservatoryCoreTests`; `MoireObservatoryCore`, `VisualCoreScenes`,
    `VisualCoreMath`, `VisualCoreSimulation`).
  - Work: install agent D's file, run row 19, compare the log's `^PROBE ` lines with the first 8 lines of `probe.txt` by
    `diff` (a shell step).
  - Expected: 1 test; `diff` prints nothing; rules bound 38,257 / 52,820, 33,197 / 44,928, 21,545 / 24,540 and 18,653 /
    19,528, largest part 13,608 on row 0; no `PROBE error`. A difference stops the work until it is traced. No commit of
    its own: file and manifest lines return with T-029.
  - Check: `probe` (row 19): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    MoireObservatorySceneProbeTests`.
  - Requirements: FR-R03G2204-008, FR-R03G2204-009, FR-R03G2204-010.
  - Depends on: T-R03G2204-008, T-R03G2204-009. — Verified 2026-12-26: probe exit 0, 1 test; diff against the first 8
    lines of probe.txt prints nothing; no PROBE error

## Phase 3: US1 — Every dial setting becomes a scene (P1, MVP)

**Goal:** level, setting and tier become one scene with the nine part kinds in order.

**Independent test:** the 100 levels compile at start and target on every tier, and the 491 witness settings on tier 3,
with the parts, records and counts of the independent model.

- [X] T-R03G2204-011 [P] [US1] (agent C) Fixtures, the independent model and the shared walks.
  - Files: `MO/SceneTests/MoireObservatorySceneFixtures.swift`.
  - Work: `MoireObservatorySceneFixtures` with the twelve literal levels, and `MoireSceneModel`: lit points, bars,
    counts, records and, per part, the list of shapes with builder, vertex count and place again from the rule text and
    contract §3. One helper cuts a compiled part into these shapes (contract §8, compiled shapes). `sweep` holds 800
    scenes, `witnessSweep` the 491 settings on tier 3 with their 391 edits. Each static is computed once per process,
    results stored at their index; no mesh is kept.
  - Expected: no test recomputes a static, and the model calls no function of the scene target.
  - Requirements: FR-R03G2204-007, SC-R03G2204-001, SC-R03G2204-004.
  - Depends on: T-R03G2204-003. — Verified 2026-12-26: installed and read by the lead; in host-scene, host-scene-a2 (40
    tests in 2 suites) and host-scene-r2 (41 in 3), all exit 0
- [X] T-R03G2204-012 [US1] (agent C) US1's tests, written before T-014 and T-015 are installed.
  - Files: `MO/SceneTests/MoireObservatorySceneTests.swift`.
  - Work:
    - `fixturesAreR03G2201s`: ten fingerprints of R03-G22-01 and the two new ones.
    - `everyCurriculumLevelCompiles`: 800 scenes, kinds in scene order, 9 … 15 parts, row sums 1,879,780 / 1,665,900 /
      1,198,248 / 1,084,240, the scenes of the fixtures table.
    - `everyWitnessSettingCompiles`: 491 scenes on tier 3, 2,905,432 vertices, the largest mo-082's target.
    - `layoutStandsUpright`: sky point (x, y) at (x − (W − 1) ÷ 2, y − (H − 1) ÷ 2), layer k at z 0.28 + 0.16 k, column
      k at (k − (n − 1) ÷ 2) · P, board, frame and foot of contract §3; the 2 × 2 sky (P = 1.30) and the 12 × 12 sky
      with four layers (P = 5.86).
    - `marksShowThePattern`: one round ring per target, one four-cornered frame per forbidden point, at their points.
    - `fieldCountsTheLayers`: one post per sky point, 0.03 + 0.03 c high, c the number of layers that light it.
    - `gratingsFollowTheReadout`: one bar per value a·x + b·y taken by a lit point, first to last and 0.35 beyond both;
      one ball per point of `readout.lit[k]` on z_k; the line `7.0>7.0#1` of fx-small's start has a bar of length 0.70;
      `gratings[k]` holds the same lines.
    - `emptyLayerKeepsItsTag`: the layer of `r03-g22-empty` that lights nothing has its glyph tag alone, records `-`,
      and the part list keeps its order.
    - `dialsShowTheSetting`: 8 and p sectors with exactly one tall, max(0.16, 0.10 P) against 0.05; glyph k; a ball when
      free and a cube when locked (`r03-g22-locked`).
    - `needleIsParallelToTheBars`: the needle of dial k and the bars of grating k have one direction for all eight
      rotations.
    - `starsStandOnTheReadout`: masts exactly on `readout.stars`, none on another point; star cap on a target, cube on a
      forbidden point, ball otherwise; `r03-g22-full` has 72; no `stars` part at a start without a star.
    - `tallyShowsTheStrays`: one pip per allowed stray, high when used; the diamond when exceeded (mo-019 at `2/1,0/0`);
      no part when allowance and strays are 0.
    - `verdictFollowsThePhysicalJudge`: four rods when solved, a round hoop at the missing target, a four-cornered hoop
      at the forbidden star (mo-061 at `0/0,0/0,6/2`), no part for too many strays.
    - `dialPlacesMatchTheMeshes`: 2 n places, layer order, rotation before offset, radius 0.40 P, z 0; each centre is
      the centre of its ring's vertices; locked layers are listed.
    - `dialCentresAreTouchable`: all 363 combinations of W, H and n: any two centres at least 44 points apart on 390 ×
      844 under `SphereFraming.authoredCamera(centre:radius:aspect:)` (model: 47.60, 45.76 and 44.70 at least for 2, 3
      and 4 layers); digits are not compared.
  - Expected: they pass in T-029.
  - Requirements: FR-R03G2204-001, FR-R03G2204-002, FR-R03G2204-003, FR-R03G2204-004, FR-R03G2204-005, FR-R03G2204-006,
    FR-R03G2204-007, FR-R03G2204-011, SC-R03G2204-001, SC-R03G2204-008; US1-1, US1-2; E1, E2, E3, E4, E6, E7, E8, E11,
    E12.
  - Depends on: T-R03G2204-011. — Verified 2026-12-26: installed and read by the lead; in host-scene, host-scene-a2 (40
    tests in 2 suites) and host-scene-r2 (41 in 3), all exit 0
- [X] T-R03G2204-013 [P] [US1] (agent B) The public types.
  - Files: `MO/Scene/MoireObservatorySceneTypes.swift`.
  - Work: kinds with `String` raw values in scene order, roles, grating line, dial place, part, detail, error, snapshot
    with `recordsText`, `recordsDigest` and `digest`, and part key of contract §2, `Sendable`, documented; the
    initializers of parts, lines, places and snapshot stay the implicit internal ones.
  - Expected: `MoireObservatorySceneError` conforms to `ReasonCodedError` and `SceneBudgetFailure`; reason code
    `r3-g22.scene`.
  - Requirements: FR-R03G2204-001, FR-R03G2204-012.
  - Depends on: T-R03G2204-003. — Verified 2026-12-26: installed and read by the lead; build-scene exit 0, its tests
    pass in host-scene-r2 (41 tests in 3 suites)
- [X] T-R03G2204-014 [US1] (agent B) Layout, boards, frame, marks, field and dials.
  - Files: `MO/Scene/MoireObservatorySceneCompiler.swift`.
  - Work: the constants of contract §3, `position`, `dialPlaces` and `camera`; the sky board (`LatticeLayout.bed`, then
    `Mesh.framed` at (0, 0, −0.10)), console board and foot (`Mesh.extrusion`); posts and rails (`Mesh.capsule`,
    upright rails 0.01 shorter at each end: ruling R2); marks (`Mesh.band`, then `Mesh.aligned`); field posts; dials
    (`Mesh.sectorRing`, needle, `MeshOutline.glyphShape`, `Mesh.dialMark`). "Then framed" means the axes x → (1, 0, 0),
    y → (0, 0, 1), z → (0, −1, 0).
  - Expected: `layoutStandsUpright`, `marksShowThePattern`, `fieldCountsTheLayers`, `dialsShowTheSetting`,
    `dialPlacesMatchTheMeshes` and `dialCentresAreTouchable` pass in T-029.
  - Requirements: FR-R03G2204-002, FR-R03G2204-003, FR-R03G2204-004, FR-R03G2204-005, FR-R03G2204-011.
  - Depends on: T-R03G2204-013. — Verified 2026-12-26: installed and read by the lead; build-scene exit 0, its tests
    pass in host-scene-r2 (41 tests in 3 suites)
- [X] T-R03G2204-015 [US1] (agent B) Gratings, stars, tally and verdict.
  - Files: `MO/Scene/MoireObservatorySceneCompiler.swift`.
  - Work: `lines(_:rotation:)` groups the lit points of the readout by a·x + b·y; bars and needle share one direction
    expression; balls through `Mesh.beads` only with at least one lit point; masts and caps on `readout.stars`, the star
    cap `try MeshOutline.star(points: 5, outer: 0.26, inner: 0.11)`; tally; rods and hoops from the readout's physical
    judgement. One `MoireObservatorySky.readout(level, setting)` names every lit point, star and stray of all parts and
    records; no line is worked out from an offset.
  - Expected: the remaining tests of T-012 pass in T-029.
  - Requirements: FR-R03G2204-004, FR-R03G2204-006, FR-R03G2204-007, FR-R03G2204-013, SC-R03G2204-009.
  - Depends on: T-R03G2204-014. — Verified 2026-12-26: installed and read by the lead; build-scene exit 0, its tests
    pass in host-scene-r2 (41 tests in 3 suites)

## Phase 4: US2 — Bounded geometry on every tier (P1)

**Goal:** every scene fits its tier's "Wave mathematics" budget.

**Independent test:** the batch plan of the 200 settings on every tier is within budget, and vertices fall from row to
row.

- [X] T-R03G2204-016 [US2] (agent C) US2's tests.
  - Files: `MO/SceneTests/MoireObservatorySceneTests.swift`.
  - Work:
    - `everySceneFitsItsTier`: 800 scenes, at most 15 draw calls and 15 instances, no step-down.
    - `rowsShrink`: strictly fewer vertices per row; the same parts, records, bars, balls, posts, masts, caps, sectors
      and marks in the same places on tiers 0 and 3.
    - `rulesBoundFitsEveryTier`: 38,257 / 33,197 / 21,545 / 18,653 within 262,144 / 157,286 / 91,750 / 52,428; largest
      part 13,608.
    - `budgetsExistForEveryTier`: tiers 0 … 3 of `FamilyBudget.round3(.waveMathematics, tier:)`, 48 draw calls, 4,096 …
      819 instances.
    - `stepDownSeam`: mo-082's target on tier 0 with a budget of 17,000 uses row 1 (16,315), 12,000 row 2 (11,215),
      11,000 row 3 (10,323), and 10,000 throws `.budget(tier: 0, vertices: 10323)`; no part or shape is dropped (point
      P7).
  - Expected: they pass in T-029.
  - Requirements: FR-R03G2204-008, SC-R03G2204-002; US2-1, US2-2, US2-3.
  - Depends on: T-R03G2204-012. — Verified 2026-12-26: installed and read by the lead; in host-scene, host-scene-a2 (40
    tests in 2 suites) and host-scene-r2 (41 in 3), all exit 0
- [X] T-R03G2204-017 [US2] (agent B) Detail rows, budget and the two test seams.
  - Files: `MO/Scene/MoireObservatorySceneTypes.swift` (the table), `MO/Scene/MoireObservatorySceneCompiler.swift`.
  - Work: `MoireSceneDetail.table` (3, 6, 3, 24, 6, 3 / 2, 5, 3, 24, 4, 3 / 2, 4, 2, 12, 3, 2 / 1, 3, 2, 12, 2, 2), the
    budget lookup, `SceneRowPlan.firstFitting` from the tier's own row down, `compile(_:setting:tier:budget:)`; under
    `#if DEBUG || VISUALCORE_AUTOMATION` `pieceMeshes(row:)` (18 pieces) and `rulesBoundParts(row:)` (15 parts).
  - Expected: T-016's tests pass in T-029.
  - Requirements: FR-R03G2204-008.
  - Depends on: T-R03G2204-015. — Verified 2026-12-26: installed and read by the lead; build-scene exit 0, its tests
    pass in host-scene-r2 (41 tests in 3 suites)

## Phase 5: US3 — Well-formed meshes (P1)

**Goal:** every part is closed, manifold and consistently wound.

**Independent test:** the shared validation with closure required finds no problem in any part of any compiled scene.

- [X] T-R03G2204-018 [US3] (agent C) US3's tests.
  - Files: `MO/SceneTests/MoireObservatorySceneTests.swift`.
  - Work:
    - `everyPartIsClosed`: every part of the 800 scenes and of the named fixture scenes on four rows is valid with 0
      boundary edges and has the formula's vertices and triangles, among them mo-082's target, fx-small's one-point line
      and `r03-g22-wide`.
    - `noTwoShapesShareAPosition`: the shapes cut out of each compiled part share no position under the weld, corners of
      rails and rods included. It also measures the twelve gaps of contract §8 on the compiled parts, each at least its
      formula less 1e-9, and 0.20 between the two neighbouring frames of `r03-g22-wide`.
    - `countsDigest`: `8e485f813b46f7fddbdc25f114703f093a80ddc430a2fde84d3d365866797874`.
    - `boundsFollowTheLevelOnly`: one bounding sphere per level over its witness settings, and radii 6.845, 8.118,
      9.032, 9.946 and 16.416 of the still levels within 0.001.
  - Expected: they pass in T-029.
  - Requirements: FR-R03G2204-003, FR-R03G2204-009, SC-R03G2204-001, SC-R03G2204-003; US3-1, US3-2; E3.
  - Depends on: T-R03G2204-016. — Verified 2026-12-26: installed and read by the lead; in host-scene, host-scene-a2 (40
    tests in 2 suites) and host-scene-r2 (41 in 3), all exit 0
- [X] T-R03G2204-019 [US3] (agent B) Closure, builder errors and bounds.
  - Files: `MO/Scene/MoireObservatorySceneCompiler.swift`.
  - Work: every part goes through `Mesh.merged` and `SceneMeshBuild.closed`, whose closure spells `throws(MeshError) ->
    Mesh`; a builder's failure becomes `.mesh(part: "<kind> <index>", reason:)`; the sphere comes from
    `MeshBounds.sphere`.
  - Expected: T-018's tests pass in T-029.
  - Requirements: FR-R03G2204-009, FR-R03G2204-012.
  - Depends on: T-R03G2204-017. — Verified 2026-12-26: installed and read by the lead; build-scene exit 0, its tests
    pass in host-scene-r2 (41 tests in 3 suites)

## Phase 6: US4 — The same scene everywhere, separate from the truth (P1)

**Goal:** equal inputs give equal scenes, every record is the kernel's, and nothing changes the play state.

**Independent test:** five pinned scene digests and all records digests are equal on the host and iOS 27.2 in debug; the
play fingerprint is unchanged.

- [X] T-R03G2204-020 [US4] (agent C) Records and truth.
  - Files: `MO/SceneTests/MoireObservatorySceneTests.swift`.
  - Work:
    - `recordsTextOfFxSmall`: the 15 lines of the spec at `2/1,0/1,2/1`, records digest `3ac3ff27…`.
    - `recordsDigestOfTheCurriculum`: `0fd8ae84c08b063615caadee96b291e867e3fca38e45c6b0c7f6be8310d2e8dc` over 200 texts;
      it reads no pin, so it also holds in a release build (point P5).
    - `readoutIsTheCores`: every recorded line, count, star, tally, verdict, readout hash and judgement equals the
      kernel's and `MoireSceneModel`'s at the 200 settings; `r03-g22-cx-parity` compiles with `judgement impossible`,
      verdict `missing:2.2` and every other record physical.
    - `compilingLeavesThePlayStateUnchanged`: the `MoireObservatoryPlay` fingerprint before and after.
  - Expected: they pass in T-029.
  - Requirements: FR-R03G2204-001, FR-R03G2204-007, FR-R03G2204-012, SC-R03G2204-004, SC-R03G2204-007; US4-2, US4-3.
  - Depends on: T-R03G2204-018. — Verified 2026-12-26: installed and read by the lead; in host-scene, host-scene-a2 (40
    tests in 2 suites) and host-scene-r2 (41 in 3), all exit 0
- [X] T-R03G2204-021 [US4] (agent C) Cache, step check and replay.
  - Files: `MO/SceneTests/MoireObservatorySceneTests.swift`.
  - Work:
    - `cacheEqualsCompile`: the five still levels and `r03-g22-wide` on four rows; `levelBuilds` once per row,
      `partBuilds` once per key; no eviction in a witness replay.
    - `witnessStepsRebuildOnlyTheirParts`: over 391 edits grating k 391, dial k 391, field 391, stars 336, tally 244,
      verdict 135; board, frame, marks and every other grating and dial are equal; 2,206 keys per row, at most 33 for
      one level.
    - `sceneCacheEvictsOldestPastItsCap`: cap 4; an evicted part is built again and is equal.
    - `keysAreExact`: the 40 ranges of (row, slot) are disjoint, the largest key is 212,336,639, and two settings of one
      level never share a field or star key.
    - `replayGivesOneScenePerSetting`: the witnesses of the five still levels (24 settings) and fx-small's four edits
      (5 settings, the path of contract §8), tier 3, compiled twice and equal.
  - Expected: they pass in T-029.
  - Requirements: FR-R03G2204-003, FR-R03G2204-010, SC-R03G2204-005; US1-3, US4-1.
  - Depends on: T-R03G2204-020. — Verified 2026-12-26: installed and read by the lead; in host-scene, host-scene-a2 (40
    tests in 2 suites) and host-scene-r2 (41 in 3), all exit 0
- [X] T-R03G2204-022 [US4] (agent C) Refusals and counterexamples.
  - Files: `MO/SceneTests/MoireObservatorySceneTests.swift`.
  - Work:
    - `refusals`, one by one with `r3-g22.scene`: tier −1 and 4; `layers` (each list one longer, one shorter); `dial 0`
      and `dial 1` (rotation −1 and 8, offset −1 and p); `locked <k>` (`r03-g22-locked`). The first failing check wins
      (tier before the setting, dials before locks); a fresh cache still has 0 `levelBuilds` and 0 `partBuilds`, and the
      play fingerprint is unchanged. (After a `.budget` refusal parts may stay in the cache: contract §5.)
    - `refusalPopulation`: `settingReason` is nil exactly where `isBoard` holds on the 5,136 enumerated settings of the
      100 levels (contract §8 lists them): 3,148 boards, 400 `layers`, 1,200 `dial`, 388 `locked`.
    - `counterexamples`: 1, crossings of whole lines found with exact fractions at the five targets (mo-045 3, mo-049
      3, mo-066 6, mo-077 5, mo-095 2) and 16 starts, no mast, cap, ball or post of the compiled parts centred on one,
      and mo-066 still with seven masts; 2, mo-001's target has the lines of layer 0 on rows 2 and 5, and the turned
      sign (`missing:0.2`; 84 of 100 targets unsolved) is not what the scene shows; 3, mo-061 at `0/0,0/0,6/2` and
      mo-019 at `2/1,0/0` have a mast on every target and no bright frame.
    - The eleven rows of spec §Reasons that cannot fire are mapped to their tests in a comment table at the end.
  - Expected: they pass in T-029.
  - Requirements: FR-R03G2204-006, FR-R03G2204-007, FR-R03G2204-012, SC-R03G2204-007; E5, E6, E7, E9.
  - Depends on: T-R03G2204-021. — Verified 2026-12-26: installed and read by the lead; in host-scene, host-scene-a2 (40
    tests in 2 suites) and host-scene-r2 (41 in 3), all exit 0
- [X] T-R03G2204-023 [US4] (agent C) The pins and the compile-time probe.
  - Files: `MO/SceneTests/MoireObservatorySceneTests.swift`, `MO/SceneTests/MoireObservatoryScenePinSetTests.swift`.
  - Work: `digestsArePinned` with five "RECORD" values, compared under `#if DEBUG`; `probeCompileTimeOfTheLargestLevel`
    (mo-082's target, tier 0; prints `PROBE compile-ms <value>`, asserts no time); `MoireObservatoryScenePinSetTests`
    with `noDigestIsRecord`. None of them reads `sweep`.
  - Expected: agent C's file holds 38 scene tests with the names of contract §8; the pin suite holds 1.
  - Requirements: SC-R03G2204-005, SC-R03G2204-008; US4-1.
  - Depends on: T-R03G2204-022. — Verified 2026-12-26: installed and read by the lead; in host-scene, host-scene-a2 (40
    tests in 2 suites) and host-scene-r2 (41 in 3), all exit 0
- [X] T-R03G2204-024 [US4] (agent B) Validation, records and digests.
  - Files: `MO/Scene/MoireObservatorySceneCompiler.swift`.
  - Work: tier → `settingReason` in `isBoard`'s order → budget lookup → one readout → records → rows (contract §5).
    Records are the integers and letters of spec D7; `recordsDigest` and `digest` through `StableHash.sha256Hex` over
    the texts of contract §4; the verdict from the readout's physical judgement, the two closing lines from
    `readoutHash` and `judge`.
  - Expected: T-020's and T-022's tests pass in T-029.
  - Requirements: FR-R03G2204-001, FR-R03G2204-007, FR-R03G2204-012.
  - Depends on: T-R03G2204-019. — Verified 2026-12-26: installed and read by the lead; build-scene exit 0, its tests
    pass in host-scene-r2 (41 tests in 3 suites)
- [X] T-R03G2204-025 [US4] (agent B) The cache.
  - Files: `MO/Scene/MoireObservatorySceneCache.swift`.
  - Work: board, frame and marks once per row; grating, dial, field and stars in `MeshCache(maxEntries: 256)` under the
    key (row · 10 + slot) · 48⁴ + code of contract §6; tally and verdict per snapshot. `init(level:partCap:)` is the
    designated initializer, in the class body; the public `init(level:)` calls it with 256. `compile` and `snapshot`
    share one path. `MeshCache` loses the error type: a plain `catch` passes a `MoireObservatorySceneError` on and
    turns anything else into `.mesh(part:reason:)`.
  - Expected: T-021's tests pass in T-029.
  - Requirements: FR-R03G2204-010.
  - Depends on: T-R03G2204-024. — Verified 2026-12-26: installed and read by the lead; build-scene exit 0, its tests
    pass in host-scene-r2 (41 tests in 3 suites)
- [X] T-R03G2204-026 [US4] (agent D) The probe's phase 2, drafted on a copy of the installed file.
  - Files: `MO/SceneTests/MoireObservatorySceneProbeTests.swift`.
  - Work: `promisedLines` from agent C's statics, the 354 lines of contract §8 in its formats; `probeLines` prints each
    once and asserts the number per kind; `piecesAndRulesBound` now reads `pieceMeshes` and `rulesBoundParts`. A
    difference is printed as `PROBE error …` and fails the test.
  - Expected: 2 tests; row 24 agrees with `probe.txt` in T-031.
  - Requirements: FR-R03G2204-010, SC-R03G2204-001, SC-R03G2204-004, SC-R03G2204-008.
  - Depends on: T-R03G2204-010, T-R03G2204-011. — Verified 2026-12-26: installed; probe-r2 2 tests, all 354 lines equal
    the model

## Phase 7: US5 — Real stills from the GL renderer (P2)

**Goal:** the meshes are drawn by the existing GL path and kept as frames.

**Independent test:** five levels drawn off screen on iOS 27.2 meet the outline bounds, every kind changes the frame,
and the frames are kept as PNGs with their SHA-256.

- [X] T-R03G2204-027 [US5] (agent D) The still tests, from contract §7 and §8.
  - Files: `MO/ExperienceTests/MoireObservatoryStillTests.swift` (`#if os(iOS)`, serialized, `@MainActor`; Phase
    Garden's still suite is the pattern).
  - Work:
    - `stillsMatchTheCPUCoverage`: mo-001, mo-021, mo-041, mo-061 and mo-081 at their targets, tier 0, 256 × 256, clear
      black, through `RenderHost.renderOffscreen`; `gpuParts` equals the part count (10, 12, 12, 13, 14); at least 95 %
      of the `ProjectedCoverage` pixels lit within 1 px, at most 2 % stray; the play fingerprint unchanged; prints
      `PROBE still <id> <runtime> sha256=<hex>` and `PROBE still-coverage <id> <runtime> covered <n> drawn <r> stray
      <r>`; writes a PNG only when `VC_WRITE_STILLS` names a folder.
    - `everyKindReachesThePixels`: each still again without one kind, from a copy of the snapshot with the same bounds,
      so the same camera: at least 100 pixels differ for `grating`, at least 10 for `frame`, `marks`, `field`, `dial`,
      `stars` and `verdict`; prints 35 lines `PROBE still-without <id> <kind> pixels=<n>`.
    - `releaseAndRebuild`: `releaseGPU()`, a memory warning and a new context each leave 0 renderers; the next frame is
      rebuilt from the CPU snapshot with equal pixels.
    - `failureDrawsNothingPartial`: a forced setup and a forced build failure set `failureReason`, leave 0 renderers and
      show only the clear colour; the play fingerprint is unchanged.
  - Expected: they pass in T-035.
  - Requirements: FR-R03G2204-012, SC-R03G2204-006; US4-2, US5-1, US5-2, US5-3; E10, E13.
  - Depends on: T-R03G2204-026. — Verified 2026-12-26: installed and read by the lead; compiled for macOS as an empty
    file, for iOS at T-034
- [X] T-R03G2204-028 [P] [US5] (agent A) The drawing.
  - Files: `MO/Experience/MoireObservatoryGeometryDrawing.swift` (`#if os(iOS)`, `@MainActor`).
  - Work: the 11 public lines of contract §7 over `PartMeshDrawing<MoirePartKey>`, the nine colours of spec §GL-still
    acceptance, `partBuilds` and the two guarded failure seams. No GLSL and no coverage mask. The header names the
    thread and the parts an edit rebuilds: grating k, dial k, field, stars, tally and verdict.
  - Expected: T-027's tests pass in T-035.
  - Requirements: FR-R03G2204-012, SC-R03G2204-006.
  - Depends on: T-R03G2204-003, T-R03G2204-005. — Verified 2026-12-26: installed and read by the lead; compiled for
    macOS as an empty file, for iOS at T-034

## Phase 8: Host install, pins and commits (windows W4 and W5)

- [X] T-R03G2204-029 (lead) W4: install the scene.
  - Files: `Packages/ExperiencesRound03/Package.swift` (product and target `MoireObservatoryScene`, path
    `MoireObservatory/Scene`; the test target now depends on it); the seven scene and test files.
  - Work: compare every cross-agent name with the frozen list, then install. Read `git diff` of the manifest first.
  - Expected: the package builds; 40 tests (38 scene, 2 probe); five `PROBE scene-digest` lines. The first run is timed
    (estimate 100 … 180 s alone); above 432 s it is split by suite, no test is shortened.
  - Check: `build-scene` (row 18): `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests`.
  - Check: `host-scene` (row 20): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    MoireObservatorySceneTests --skip MoireObservatoryScenePinSetTests`.
  - Requirements: FR-R03G2204-001, SC-R03G2204-001, SC-R03G2204-002, SC-R03G2204-003, SC-R03G2204-004, SC-R03G2204-007.
  - Depends on: T-R03G2204-010, T-R03G2204-023, T-R03G2204-025, T-R03G2204-026. — Verified 2026-12-26: build-scene exit
    0; host-scene 40 tests in 2 suites, 120.9 s; five PROBE scene-digest lines
- [X] T-R03G2204-030 (lead) The pins (pin rule).
  - Files: `MO/SceneTests/MoireObservatorySceneTests.swift` (the five values of `pinnedDigests` only).
  - Work: run `host-scene-a2` on the same tree; when both logs hold the same five digests, write them in.
  - Expected: 40 tests, then 41, then 1; three runs with one set of digests; no "RECORD" is left. The tick names the
    tree hash of `Packages/VisualCore`.
  - Check: `host-scene-a2` (row 21): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    MoireObservatorySceneTests --skip MoireObservatoryScenePinSetTests`.
  - Check: `host-scene-r2` (row 22): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    MoireObservatorySceneTests`.
  - Check: `pin-set` (row 23): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    MoireObservatoryScenePinSetTests`.
  - Requirements: SC-R03G2204-005; US4-1.
  - Depends on: T-R03G2204-029. — Verified 2026-12-26: host-scene and host-scene-a2 print the same five digests; written
    in, no RECORD left; host-scene-r2 41 tests, pin-set 1 test. Tree of Packages/VisualCore: 2523b37a7
- [X] T-R03G2204-031 (lead) The full probe, the copy check, the kernel and the scene commit.
  - Files: contracts/scene.md and data-model.md (installed names); the scene commit.
  - Work: compare row 24's log with `probe.txt` by the sorted `diff` of quickstart §3. Read the scene diff for a forced
    unwrap, which row 25 does not look for, and for the imports of FR-R03G2204-001. Row 25a shows the third caller of
    `MeshOutline.star`. Commit `Package.swift`, the seven files, the documents and the
    ticks; do not push.
  - Expected: 2 tests and an empty `diff` over 354 lines, no `PROBE error`; a last-digit difference in `dial_distance`,
    `bounds` or `gaps` is read by the lead, not hidden. Row 25 prints all three file names; row 25a prints the compiler
    file with 1; row 26 prints 175 tests in 14 suites.
  - Check: `probe-r2` (row 24): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    MoireObservatorySceneProbeTests`.
  - Check: `no-copy` (row 25): `git grep --no-index -L -F -e 'sin(' -e 'cos(' -e 'Double.pi' -e 'polar(' -e ' % ' -e
    'isMultiple(' -e 'quotientAndRemainder(' -e 'wrapped(' -e 'try!' -e 'fatalError' --
    Packages/ExperiencesRound03/MoireObservatory/Scene/MoireObservatorySceneTypes.swift
    Packages/ExperiencesRound03/MoireObservatory/Scene/MoireObservatorySceneCompiler.swift
    Packages/ExperiencesRound03/MoireObservatory/Scene/MoireObservatorySceneCache.swift`.
  - Check: `star-third-caller` (row 25a): `git grep --no-index -c -F 'try MeshOutline.star(' --
    Packages/ExperiencesRound03/MoireObservatory/Scene/MoireObservatorySceneCompiler.swift`.
  - Check: `host-core` (row 26): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    MoireObservatoryCoreTests`.
  - Requirements: FR-R03G2204-001, FR-R03G2204-010, FR-R03G2204-013, SC-R03G2204-004, SC-R03G2204-005, SC-R03G2204-009.
  - Depends on: T-R03G2204-030. — Verified 2026-12-26: probe-r2 2 tests, 354 lines, empty diff, no PROBE error; no-copy
    prints three names; star-third-caller 1; host-core 175 tests in 14 suites; no forced unwrap; imports are the kernel,
    scenes, math and simulation
- [X] T-R03G2204-032 (lead) W5: install the experience and commit it.
  - Files: `Packages/ExperiencesRound03/Package.swift` (product and target `MoireObservatoryExperience`, test target
    `MoireObservatoryExperienceTests`; `VisualCoreRendering` for iOS only, `VisualCoreTestSupport` for the tests); the
    files of T-027 and T-028.
  - Work: compare D's and A's names with each other and with the installed scene; install; row 28; commit manifest, two
    files and ticks. Do not push: on macOS both files are empty, so nothing has compiled them yet.
  - Expected: row 28 exits 0.
  - Check: `build-experience` (row 28): `timeout 540 swift build --package-path Packages/ExperiencesRound03
    --build-tests`.
  - Requirements: FR-R03G2204-012.
  - Depends on: T-R03G2204-027, T-R03G2204-028, T-R03G2204-031. — Verified 2026-12-26: build-experience exit 0
- [X] T-R03G2204-033 (lead) The CI group, measured on the committed tree, alone (clarify Q5, plan §CI group).
  - Files: `.github/workflows/ci.yml`, only if the move is due.
  - Work: the filter of the group that holds `MoireObservatory` is re-read from `ci.yml`; a changed filter replaces the
    plan's and is named in the tick. Up to 432 s: nothing. 432 … 459 s: a recorded warning, no edit. Above 459 s, or
    stopped at 540 s (the timeout is the measurement): run F1 and F2, move Moire Observatory to a new group with the
    next free letter (h today) and a dated comment with the measured seconds, and commit it alone. A letter other than h
    also changes the row name of F1. R03-G21-05 adds suites to the same group; whichever gate installs second measures
    both.
  - Expected: the log has a result line for each of the four bundles; the group mirrors in at most 459 s, and no game is
    lost from the union of the filters. A timed-out mirror leaves a failed attestation, which `seal` lists.
  - Check: `ci-mirror-g` (row 27): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    'PhaseGarden|MoireObservatory'`.
  - Conditional: `ci-mirror-h` (row F1): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    'MoireObservatory'`.
  - Conditional: `ci-mirror-g-r2` (row F2): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    'PhaseGarden'`.
  - Requirements: none (CI capacity; clarify Q5).
  - Depends on: T-R03G2204-032. — Verified 2026-12-26: filter PhaseGarden|MoireObservatory (group g) mirrors in 277.5 s,
    four bundles with a result line (38, 165, 41, 175 tests); no move

## Phase 9: The first iOS compile, the simulator and the stills (iOS 27.2 only)

- [X] T-R03G2204-034 (lead) The first iOS compile, then the push.
  - Files: `<export>` only.
  - Work: replace `<export>` with `git archive HEAD`; APFS-clone `External/projectm-ios/Build/ANGLEFrameworks` into it;
    run its `scripts/xcodebuild_package.py` for the package, scheme and destination of row 29 with `--action
    build-for-testing` (a shell step; again in the same export if a cold build reaches 540 s). A compile error is fixed
    in a new commit under the rule for later code commits, and the export is replaced. When it exits 0, run `python3
    scripts/prepush_scan.py`, read its result and push the scene, experience and CI-move commits together.
  - Expected: the drawing and the still tests compile for iOS 27.2 before either is on `origin/main`. No run-check: row
    29 attests the same tree. W5 closes.
  - Requirements: FR-R03G2204-012.
  - Depends on: T-R03G2204-033. — Verified 2026-12-26: deviation A2: build-for-testing of the export of 82c51681f exits
    0 (all targets, iOS 27.2); not pushed, nothing on origin/main is uncompiled
- [X] T-R03G2204-035 (lead) The one simulator pass, alone.
  - Files: none.
  - Work: `TEST_RUNNER_VC_WRITE_STILLS` is unset. Row 28a, then row 29 on the warm export. The tick names the exported
    commit and the tree hashes of `Packages/ExperiencesRound03`, `Packages/VisualCore` and
    `Packages/VisualCoreRendering`. On a stall, the log tail and the process list are read first. The records with a
    real export path go through the pre-push scan at once.
  - Expected: row 28a prints nothing; 41 scene-target and 4 still tests; five scene digests equal the pins; the log's
    distinct promised lines equal `probe.txt` (left out: `compile-ms`, `scene-digest`, `still`, `still-coverage` and
    `still-without` lines); 10, 12, 12, 13 and 14 renderers; coverage at least 95 %, stray at most 2 %; no PNG written.
    Pixels without a kind: at least 100 for `grating` (predicted 463 … 869), at least 10 otherwise (least predicted 18,
    `stars` at mo-081). A number below its bound is a finding to trace, never a bound to lower.
  - Check: `export-equal` (row 28a): `git diff --no-index --exit-code --stat
    Packages/ExperiencesRound03/MoireObservatory <export>/Packages/ExperiencesRound03/MoireObservatory`.
  - Check: `sim-27-x` (row 29): `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
    --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing MoireObservatorySceneTests
    MoireObservatoryExperienceTests --result-name r03g2204-sim-27-x`.
  - Requirements: FR-R03G2204-012, SC-R03G2204-005, SC-R03G2204-006; US4-1, US4-2, US5-1, US5-2, US5-3; E10, E13.
  - Depends on: T-R03G2204-034. — Verified 2026-12-26: export of 82c51681f, trees R03 e6a5ae8fb, VC 2523b37a7, VCR
    6de61a75f; export-equal empty; sim-27-x 41 + 4 tests, digests equal the pins, 354 lines equal the model, drawn 1.0,
    stray 0.0; gratings 463 to 869 pixels, least 18 (stars, mo-081)
- [X] T-R03G2204-036 (lead) The five stills, looked at.
  - Files: `docs/apps/moire-observatory/stills/ios27/` (five PNGs, `SHA256SUMS`).
  - Work: `TEST_RUNNER_VC_WRITE_STILLS` is exported for row 30 alone as the export's own stills folder, then unset.
    Because that folder is shared by several gates' exports, copy only `mo-001.png`, `mo-021.png`, `mo-041.png`,
    `mo-061.png` and `mo-081.png`; write `SHA256SUMS` with `shasum -a 256`; run row 31. **Open and look at each of the
    five pictures** for the three points of plan §Pre-mortem: a star cap can be told from a ball cap (mo-061 only, the
    one still with strays), the needles can be read, the board's rings show through. The tick says what was seen in
    each; a bad still is a finding, handed to R03-G22-05 when it is one of light or line width.
  - Expected: 4 tests; the hashes of rows 29 and 30 and of `SHA256SUMS` agree; row 31 prints worst 0/255 over 5 stills.
    A missing or misplaced shape stops the commit. Stills commit: PNGs, sums, records, ticks; pre-push scan; push.
  - Check: `stills-27-x` (row 30): `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
    --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing
    MoireObservatoryExperienceTests/MoireObservatoryStillTests --result-name r03g2204-stills-27-x`.
  - Check: `stills-copy-equal-27` (row 31): `python3 scripts/compare_stills.py --a
    docs/apps/moire-observatory/stills/ios27 --b <export>/docs/apps/moire-observatory/stills/ios27 --limit 0`.
  - Requirements: SC-R03G2204-006; US5-1, US5-2.
  - Depends on: T-R03G2204-035. — Verified 2026-12-26: stills-27-x 4 tests, stills-copy-equal-27 worst 0/255. Seen:
    mo-001 four stars in rings, needles and mark shapes clear; mo-021 the same with six dials; mo-041 oblique lines,
    stars on the right, ring and diamond of the forbidden point clear; mo-061 star caps clearly larger than the two
    stray ball caps, three tally pips; mo-081 needles clear, bars dotted, stars nearly lost in the lattice (finding for
    R03-G22-05). The rings show through in all five, partly covered by bars

## Phase 10: Polish, evidence and close

- [X] T-R03G2204-037 (lead) Documented declarations.
  - Files: contracts/scene.md, if a name differs.
  - Work: every public declaration of the four library files is in the contract under its installed name.
  - Expected: 289 public declarations (221 + 57 + 11), 0 undocumented.
  - Check: `documented-decls` (row 32): `python3 scripts/check_public_api.py --packages
    Packages/ExperiencesRound03/MoireObservatory --baseline .build/r03g2204-mo-api.txt --update`.
  - Requirements: FR-R03G2204-001.
  - Depends on: T-R03G2204-036. — Verified 2026-12-26: 289 public declarations, 0 undocumented
- [X] T-R03G2204-038 (lead) The slow-expression scan and the release run.
  - Files: none.
  - Work: `touch` every Swift file of this gate before row 33, since only a compiled file can warn; afterwards compare
    the object files with the time of the `touch` (plan §Run-checks). Search the log for a Moire Observatory file name;
    the iOS-only files are outside that build. Read row 34's printed time.
  - Expected: every touched file has a newer object file, and no slow expression stands in a file of this gate. Row 34
    runs 2 tests: `0fd8ae84…` also holds in release, and its `PROBE compile-ms <value>`, the only one that counts, is
    read against 50 ms (estimate about 15 ms). A higher value is a finding in the tick, not a failed test.
  - Check: `type-check-scan` (row 33): `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests
    --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100`.
  - Check: `compile-time` (row 34): `timeout 540 swift test -c release -Xswiftc -DVISUALCORE_AUTOMATION --package-path
    Packages/ExperiencesRound03 --no-parallel --filter
    'MoireObservatorySceneTests.(probeCompileTimeOfTheLargestLevel|recordsDigestOfTheCurriculum)'`.
  - Requirements: SC-R03G2204-004, SC-R03G2204-008; US4-1.
  - Depends on: T-R03G2204-037. — Verified 2026-12-26: type-check-scan-r2 after removing the module folders: 38 objects
    for 33 files, none slow; compile-time 2 tests, PROBE compile-ms 21.609 in release, below 50
- [X] T-R03G2204-039 (lead) One CI group, no stale manifest, nothing else touched.
  - Files: none.
  - Work: read `git show --stat` of the gate's commits for a path of §Conventions "Not touched".
  - Expected: row 40 prints exactly one filter line, of the group measured in T-033; each of rows 41 … 49 prints its
    file name, so no packaged file changed.
  - Check: `mo-in-group` (row 40): `git grep --no-index -n -E -e "filter: '.*MoireObservatory" --
    .github/workflows/ci.yml`.
  - Check: `manifest-none-bessel-fountain` (row 41): `git grep --no-index -L -F -e MoireObservatory -e PhotonOrchard -e
    ColorVaults -e VisualCoreScenes -e MeshOutline -- docs/apps/bessel-fountain/package-manifest.json`.
  - Check: `manifest-none-color-alchemy-spires` (row 42): `git grep --no-index -L -F -e MoireObservatory -e
    PhotonOrchard -e ColorVaults -e VisualCoreScenes -e MeshOutline --
    docs/apps/color-alchemy-spires/package-manifest.json`.
  - Check: `manifest-none-gradient-locksmith` (row 43): `git grep --no-index -L -F -e MoireObservatory -e PhotonOrchard
    -e ColorVaults -e VisualCoreScenes -e MeshOutline -- docs/apps/gradient-locksmith/package-manifest.json`.
  - Check: `manifest-none-harmonic-archipelago` (row 44): `git grep --no-index -L -F -e MoireObservatory -e
    PhotonOrchard -e ColorVaults -e VisualCoreScenes -e MeshOutline --
    docs/apps/harmonic-archipelago/package-manifest.json`.
  - Check: `manifest-none-harmonic-helix` (row 45): `git grep --no-index -L -F -e MoireObservatory -e PhotonOrchard -e
    ColorVaults -e VisualCoreScenes -e MeshOutline -- docs/apps/harmonic-helix/package-manifest.json`.
  - Check: `manifest-none-phase-prism` (row 46): `git grep --no-index -L -F -e MoireObservatory -e PhotonOrchard -e
    ColorVaults -e VisualCoreScenes -e MeshOutline -- docs/apps/phase-prism/package-manifest.json`.
  - Check: `manifest-none-polar-waveglass` (row 47): `git grep --no-index -L -F -e MoireObservatory -e PhotonOrchard -e
    ColorVaults -e VisualCoreScenes -e MeshOutline -- docs/apps/polar-waveglass/package-manifest.json`.
  - Check: `manifest-none-prism-symphony` (row 48): `git grep --no-index -L -F -e MoireObservatory -e PhotonOrchard -e
    ColorVaults -e VisualCoreScenes -e MeshOutline -- docs/apps/prism-symphony/package-manifest.json`.
  - Check: `manifest-none-ripple-clockwork` (row 49): `git grep --no-index -L -F -e MoireObservatory -e PhotonOrchard -e
    ColorVaults -e VisualCoreScenes -e MeshOutline -- docs/apps/ripple-clockwork/package-manifest.json`.
  - Requirements: none (repository hygiene).
  - Depends on: T-R03G2204-038. — Verified 2026-12-26: group g alone holds the game; nine manifest rows print their
    file; no commit of the gate touches a path under Not touched (git show --stat read)
- [X] T-R03G2204-040 (lead) Documents, with counts as the logs print them.
  - Files: `README.md`, `docs/automatedtesting.md`.
  - Work: the R03-G22 row says "R03-G22-04 implemented, close pending", with the date, the nine installed kind names and
    the suite names; stills are named as simulator frames. The edit is made on a copy of `git show HEAD:README.md`,
    stored with `git hash-object -w` and staged with `git update-index --cacheinfo`; the same edit goes into the working
    tree and foreign hunks stay unstaged. `docs/automatedtesting.md` gains the R03-G22-04 entry (commands, pin rule,
    probe phases, clone and export proofs, CI group, lessons) and its date.
  - Expected: exit 0. Docs commit; pre-push scan; push.
  - Check: `docs` (row 35): `python3 scripts/validate_docs.py`.
  - Requirements: none (documents).
  - Depends on: T-R03G2204-039. — Verified 2026-12-26: docs exit 0; README row and testing notes in 76fd3f497; not
    pushed (A2)
- [X] T-R03G2204-041 (lead) The script tests, alone and one after the other.
  - Files: none.
  - Work: no other build, run-check, tick, ledger write or agent write runs meanwhile, in this or another gate. Each
    takes `--timeout 900`.
  - Expected: OK three times, each with a test count above 0.
  - Check: `script-tests-a` (row 36): `python3 scripts/test_scripts.py -k '__main__.[A-L]*'`.
  - Check: `script-tests-b` (row 37): `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'`.
  - Check: `script-tests-c` (row 38): `python3 scripts/test_scripts.py -k 'tool_tests_*'`.
  - Requirements: none (repository tools).
  - Depends on: T-R03G2204-040. — Verified 2026-12-26: script-tests-a 557, -b 508, -c 356 tests, OK three times, run
    alone
- [X] T-R03G2204-042 (lead) The CI read, deferred if need be.
  - Files: none.
  - Work: work never waits for CI. When the pushed head's run is not finished, the tick says that the read is deferred
    by the owner ruling of 2026-12-26 and gives the run id and the state seen. A real failure is fixed; a
    runner-capacity cancel is rerun with `gh run rerun --failed`.
  - Expected: the state, stated with its open runs; no claim of a green run that was not read.
  - Check: `ci-read` (row 39): `gh run list --workflow ci.yml --branch main --limit 3`.
  - Requirements: none (CI).
  - Depends on: T-R03G2204-041. — Verified 2026-12-26: ci-read exit 0; run 52036946061 pending, 52025726166 and
    52023867461 cancelled; this gate's commits are not pushed; the read is deferred by the owner ruling of 2026-12-26,
    no green run is claimed
- [X] T-R03G2204-043 (lead) Reconcile the documents with the code.
  - Files: this spec directory.
  - Work: quickstart §Measured values and every "after <row>" of plan and research are filled from the records;
    deviations are dated amendments below. The hand-overs are written down:
    - R03-G22-05: line width in pixels, fading and bloom; a second cue for the raised sector of the offset dial (2.6 …
      4.7 points); the motion between two settings (spec D9);
    - R03-G22-06: `dials` as touch places of free layers, panel controls on a phone held sideways, zoom, and whether the
      verdict is drawn before a commit (clarify Q3);
    - R03-G22-07: the dial values in words;
    - X-R03-G22: the scene suites and stills on iOS 26.5, `stills/ios26`, both runtimes compared.
  - Expected: `docs-r2` (the argv of row 35) exits 0 when a document changed.
  - Requirements: FR-R03G2204-011, FR-R03G2204-012.
  - Depends on: T-R03G2204-042. — Verified 2026-12-26: quickstart, plan and research hold the measured values;
    amendments A1 to A3 and the hand-overs are written; docs exit 0
- [X] T-R03G2204-044 (lead) Converge rounds.
  - Files: as the appended tasks name them.
  - Work: run `/speckit-converge`, then `/speckit-implement` for what it appended, each through its skill, until
    converge appends nothing. Each code commit follows the rule for later code commits.
  - Expected: the last converge run appends no task.
  - Requirements: every requirement, assessed again.
  - Depends on: T-R03G2204-043. — Verified 2026-12-27: converge round 1 (an independent reader, code against spec, plan, tasks and constitution) found no missing, partial, contradicting or unrequested code and appended nothing; its two document notes are done: the contract status lines and docs-r2
- [X] T-R03G2204-045 (lead) The close.
  - Files: `README.md` (as a blob, T-040); the ledger, through its script only.
  - Work: R03-G22-03 is recorded as pass, or this gate waits. No pin is "RECORD", and the last `pin-set` record is newer
    than the last scene edit. All 57 unconditional rows have an exit-0 record, or row 27 its measured move with F1 and
    F2. No argv names a physical destination. Rows 50 and 51 run after the last edit; `planning_index.py build`; row 52
    last. Then `seal`, `record --result pass`, the README row "R03-G22-04 pass" with its date, the pre-push scan, push,
    and `migration_ledger.py next`.
  - Expected: row 50 prints nothing; rows 51 and 52 exit 0.
  - Check: `core-unchanged` (row 50): `git diff --exit-code --stat c74441056 --
    Packages/ExperiencesRound03/MoireObservatory/Core Packages/ExperiencesRound03/MoireObservatory/CoreTests`.
  - Check: `autocreator` (row 51): `python3 scripts/validate_autocreator.py`.
  - Check: `catalog` (row 52): `python3 scripts/build_catalog.py --check`.
  - Requirements: none (close).
  - Depends on: T-R03G2204-044. — Verified 2026-12-27: docs-r2, core-unchanged, autocreator, catalog exit=0 (catalog last); 59 passing, 0 failed attempts; record R03-G22-04 pass; README row "R03-G22-04 pass (2026-12-27)" staged as a blob; no physical destination in the gate's argvs; the last pin ran after the last test edit.

## Dependencies

- T-001 → T-002 → T-003 → the scene agents. The lift does not wait for the contract compile: T-001 → (T-004, T-005) →
  T-006 → T-007 → T-008.
- Agent A: T-005, T-028. Agent B: T-013 → T-014 → T-015 → T-017 → T-019 → T-024 → T-025. Agent C: T-011 → T-012 → T-016
  → T-018 → T-020 → T-021 → T-022 → T-023. Agent D: T-004 → T-009 → (T-010, T-011) → T-026 → T-027.
- T-008 and T-009 → T-010. T-010, T-023, T-025 and T-026 → T-029 → T-030 → T-031. With T-027 and T-028 → T-032 → T-033 →
  T-034 → T-035 → T-036 → T-037 → … → T-045, one after the other.
- Stories: US1 needs the star outline. US2 and US3 need US1's parts. US4 needs US1's parts and US2's rows. US5 needs the
  snapshot of US4. The drafts do not wait for each other; the installs do.
- Outside this gate: T-045 waits for the record of R03-G22-03.

## Parallel example

1. After T-001: A (star outline) and D (its tests) draft while the lead compiles the scene contract in the export.
2. After T-003: A (drawing), B (types), C (fixtures) and D (phase-1 probe) draft at the same time, each in its own
   files, while the lead forwards the two callers and runs the regression.
3. After T-010: D drafts phase 2 and the still tests while B and C finish.
4. Every `swift test`, mirror, simulator run, reference chunk and script-test run is alone.

## Implementation strategy

- **First increment:** the star lift with both callers and the seven reference steps. It is complete and pushed on its
  own, whatever happens to the scene.
- **MVP:** phases 1 … 3: every dial setting becomes a scene whose shapes follow the readout.
- **Increments:** US2 (budgets), US3 (closure), US4 (records, digests, cache, refusals), then the host pins, then US5's
  stills, then the evidence.
- The gate closes only with all five stories.

## Coverage

The Requirements field of each task is the full map; these tables name the proving tests.

| Requirement | Proving test or check |
|---|---|
| FR-R03G2204-001 | `everyCurriculumLevelCompiles`, `cacheEqualsCompile`, `digestsArePinned`; the signature takes a level, which holds no variety record (point P12); imports read in T-031 |
| FR-R03G2204-002 | `layoutStandsUpright` |
| FR-R03G2204-003 | `marksShowThePattern`, `boundsFollowTheLevelOnly`, `witnessStepsRebuildOnlyTheirParts` |
| FR-R03G2204-004 | `gratingsFollowTheReadout`, `fieldCountsTheLayers`, `emptyLayerKeepsItsTag` |
| FR-R03G2204-005 | `dialsShowTheSetting`, `needleIsParallelToTheBars` |
| FR-R03G2204-006 | `starsStandOnTheReadout`, `tallyShowsTheStrays`, `counterexamples` |
| FR-R03G2204-007 | `verdictFollowsThePhysicalJudge`, `recordsTextOfFxSmall`, `recordsDigestOfTheCurriculum`, `readoutIsTheCores` |
| FR-R03G2204-008 | `everySceneFitsItsTier`, `rulesBoundFitsEveryTier`, `budgetsExistForEveryTier`, `stepDownSeam` |
| FR-R03G2204-009 | `everyPartIsClosed`, `noTwoShapesShareAPosition` (positions and gaps, on compiled parts), `countsDigest` |
| FR-R03G2204-010 | `cacheEqualsCompile`, `witnessStepsRebuildOnlyTheirParts`, `keysAreExact`, `sceneCacheEvictsOldestPastItsCap`; `probe-r2` |
| FR-R03G2204-011 | `dialPlacesMatchTheMeshes`, `dialCentresAreTouchable` |
| FR-R03G2204-012 | `refusals`, `refusalPopulation`, `compilingLeavesThePlayStateUnchanged`, `releaseAndRebuild`, `failureDrawsNothingPartial` |
| FR-R03G2204-013 | `starIsTheAlternatingPolarOutline`, `starPrismsAreClosed`, `starRefusesBadInput`; rows 6a, 8 … 17 |

| Success criterion | Proving test or check |
|---|---|
| SC-R03G2204-001 | `everyCurriculumLevelCompiles`, `everyWitnessSettingCompiles`, `countsDigest` |
| SC-R03G2204-002 | `everySceneFitsItsTier`, `rowsShrink`, `rulesBoundFitsEveryTier` |
| SC-R03G2204-003 | `everyPartIsClosed` |
| SC-R03G2204-004 | `readoutIsTheCores`, `recordsDigestOfTheCurriculum`; row 34 in release |
| SC-R03G2204-005 | `digestsArePinned`, `replayGivesOneScenePerSetting`, `witnessStepsRebuildOnlyTheirParts`; rows 21 … 23 and 29 |
| SC-R03G2204-006 | `stillsMatchTheCPUCoverage`, `everyKindReachesThePixels`; rows 29 … 31 |
| SC-R03G2204-007 | `refusals`, `compilingLeavesThePlayStateUnchanged`, `counterexamples` |
| SC-R03G2204-008 | `dialCentresAreTouchable`, `probeCompileTimeOfTheLargestLevel`; row 34 |
| SC-R03G2204-009 | `starIsTheAlternatingPolarOutline`; rows 6a, 8 … 15; row 25a for the third caller |

| Edge case (code used in the tasks) | Test |
|---|---|
| E1 No star at all | `starsStandOnTheReadout`, `verdictFollowsThePhysicalJudge` |
| E2 No allowance and no stray | `tallyShowsTheStrays`, `everyCurriculumLevelCompiles` |
| E3 A line with one lit point | `gratingsFollowTheReadout`, `everyPartIsClosed` |
| E4 A layer that lights nothing | `emptyLayerKeepsItsTag` |
| E5 All targets lit but not solved | `counterexamples` |
| E6 More strays than the allowance (mo-019) | `tallyShowsTheStrays`, `counterexamples` |
| E7 A forbidden star (mo-061) | `verdictFollowsThePhysicalJudge`, `starsStandOnTheReadout`, `counterexamples` |
| E8 A locked layer | `dialsShowTheSetting`, `dialPlacesMatchTheMeshes` |
| E9 Lines that meet between the sky points | `counterexamples` |
| E10 A shape smaller than a pixel | `everyKindReachesThePixels`; the pictures of T-036 |
| E11 All layers equal (72 stars) | `starsStandOnTheReadout` |
| E12 The smallest and the largest sky | `layoutStandsUpright`, `dialCentresAreTouchable` |
| E13 A memory warning or a lost GL context | `releaseAndRebuild` |

| Reason that cannot fire (spec) | Test |
|---|---|
| `.budget` at tiers 0 … 3; `Mesh.merged` over its limit | `rulesBoundFitsEveryTier` |
| `.mesh` on a curriculum level | `everyCurriculumLevelCompiles`, `everyPartIsClosed` |
| extrusion refusals | `gratingsFollowTheReadout`, `fieldCountsTheLayers` |
| sector-ring refusals | `dialsShowTheSetting` |
| frame refusals of `framed` and `aligned` | `layoutStandsUpright` |
| capsule, sphere and box refusals | `starsStandOnTheReadout` |
| band refusals | `marksShowThePattern` |
| `Mesh.beads` for a layer that lights nothing | `emptyLayerKeepsItsTag` |
| unknown budget | `budgetsExistForEveryTier` |
| cache eviction in a witness replay | `cacheEqualsCompile` |

| Rows of the plan | Task | Rows of the plan | Task |
|---|---|---|---|
| 1, 2 | T-001 | 28a, 29 | T-035 |
| 3, 4, 5, 6, 6a, 7 | T-006 | 30, 31 | T-036 |
| 8, 9, 10, 11, 12, 13, 16, 17 | T-007 | 32 | T-037 |
| 14, 14a, 14b, 15 | T-008 | 33, 34 | T-038 |
| 19 | T-010 | 40, 41, 42, 43, 44, 45, 46, 47, 48, 49 | T-039 |
| 18, 20 | T-029 | 35 | T-040 |
| 21, 22, 23 | T-030 | 36, 37, 38 | T-041 |
| 24, 25, 25a, 26 | T-031 | 39 | T-042 |
| 28 | T-032 | 50, 51, 52 | T-045 |
| 27, F1, F2 | T-033 | | |

## Points for the lead

**Ruling of 2026-12-26 (lead): all twelve points are decided as recommended.** The analyze step of the same day carried
them into the plan, the contracts and the tasks above. The texts below describe the documents before that step.

P1, P2, P3, P6 and P7 follow the rulings P2, P1, P3, P5 and P7 of R03-G23-04; the rest is new.

- **P1: Writers.** The plan's file table gives agent A the star outline and its tests, and agent E the drawing and its
  still tests, so both would test their own code. *Recommendation:* four agents as here: A writes the two sources (star,
  drawing), D the star tests, the probe and the still tests, B and C as planned; agent E falls away. Change three lines
  of the plan's table and wave 1 and 2 of its order of work.
- **P2: Push and mirror.** The plan mirrors and pushes in wave 4, before the experience is installed (wave 5), but its
  CI rule asks for the mirror "on the final tree". The iOS files are empty on macOS, so uncompiled code could reach
  `origin/main`; the checkout is shared, so a push of another gate would carry it too. *Recommendation:* mirror after
  the experience commit, one push after the warm-up (T-033, T-034), and no push of any gate in between. Lift and forward
  go out alone after the regression: row 15 has compiled the lift for iOS, and the callers hold no iOS-only code. Row 29
  compiles them again.
- **P3: Base of rows 1 and 50.** R03-G22-03 has nine open tasks, among them a "curriculum commit" and converge, which
  may touch `MO/Core` or `MO/CoreTests`. The plan's rule accepts any gate's commit as a new base. *Recommendation:* for
  rows 1 and 50 accept only a commit of R03-G22-03, and run the model again if the resource, a fingerprint or a readout
  hash changed; add both to the plan. If the number of Core tests changes, rows 26, 27 and the table above follow.
- **P4: Phase-1 probe and manifest steps.** The plan lets `Package.swift` grow in two steps and puts row 19 after row
  18, with the compiler installed; then phase 1 proves nothing that row 24 does not. *Recommendation:* three steps, as
  here: the test target alone for row 19 (T-010), the scene (T-029), the experience (T-032). Row numbers stay.
- **P5: No row compares the records digest in a release build.** The spec says "compared in every build" (§Lessons) and
  "agrees in every build" (US4), but row 34 filters the compile-time test alone. *Recommendation:* amend row 34 as
  R03-G23-04 has it: `--no-parallel --filter
  'MoireObservatorySceneTests.(probeCompileTimeOfTheLargestLevel|recordsDigestOfTheCurriculum)'`, 2 tests. The plan
  changes first, then the argv of T-038 and the count table.
- **P6: No format for the measured coverage.** Quickstart §Measured values asks for it, but contract §8 names only
  `PROBE still …`. *Recommendation:* add Phase Garden's `PROBE still-coverage <id> <runtime> covered <n> drawn <r> stray
  <r>` to contract §8.
- **P7: No budgets for the step-down test.** Spec and contract name the seam without values. *Recommendation:* mo-082's
  target with 17,000, 12,000, 11,000 and 10,000 vertices (T-016), so that every row and the refusal occur once.
- **P8: Names that cross agents are missing in the contract.** `everyKindReachesThePixels` copies a snapshot through an
  internal initializer that contract §2 does not list, and of the fixtures only `MoireObservatorySceneFixtures` and
  `MoireSceneModel` are named. *Recommendation:* T-003 adds both initializers and the statics to the contract after they
  compiled.
- **P9: Test counts the plan leaves open.** Rows 4, 8, 9 and 27 say "all pass". *Recommendation:* take the table of
  §Conventions into the plan. Sources: `R03-G17-05.host-look-all-r2` (70 in 6), `R03-G16-06.host-scene-all` (108 in 8),
  `R03-G22-03.ci-mirror-g` (38, 165, 175) and, for row 4, a count of `@Test` lines; no host record of today's
  VisualCoreScenes total was found (commit `2d65260c0` names 911 on iOS, before the last lifts). Row 9's estimate of 40
  … 100 s should read 75 … 260 s.
- **P10: Where the reference chunks run.** The task brief asks for both chunks from a clone outside the documents
  folder; the plan and FR-R03G2204-013 run chunk 1 in the repository. *Recommendation:* keep the plan: chunk 1 has no
  simulator step, and R03-G21-04 passed that way. The clone's `Packages/VisualCore/Package.swift` also lags by one
  test-target dependency; that target is not built by row 15, so refreshing the two source folders is enough. If row 15
  fails to build, refresh the manifest first.
- **P11: The third caller has no row.** SC-R03G2204-009 asks for three callers; row 12 looks at two, because the scene
  does not exist yet. *Recommendation:* add a row 25a `star-third-caller`: `git grep --no-index -c -F 'try
  MeshOutline.star('` on `MoireObservatorySceneCompiler.swift`, expected 1. Until then T-031 reads it as a shell step.
- **P12: FR-R03G2204-001 forbids reading the variety record, and no test names it.** `compile` takes a level, and a
  level holds no palette or variety. *Recommendation:* cite the signature as the proof, so that analyze and converge
  append no task for it.

## Amendments (2026-12-26)

- **A1 (T-002).** No stub export was built. The four drafts were compiled together in the repository; `build-scene`
  exited 0 at the first try.
- **A2 (T-034).** Nothing was pushed at this step. The first iOS compile passed in the export; the push follows when it
  is allowed, after a visible pass of the pre-push scan.
- **A3 (row 33).** The attested scan is `type-check-scan-r2`: the module folders were removed first, so that all 33
  files were really compiled.

## Hand-overs (2026-12-26)

- **R03-G22-05**: line width in pixels, fading and bloom; the stars of mo-081, which change only 18 pixels at 256 px and
  are lost in the lattice; a second cue for the raised sector of the offset dial (2.6 … 4.7 points); the motion between
  two settings (spec D9).
- **R03-G22-06**: `dials` as touch places of free layers, panel controls on a phone held sideways, zoom, and whether the
  verdict is drawn before a commit (clarify Q3).
- **R03-G22-07**: the dial values in words.
- **X-R03-G22**: the scene suites and stills on iOS 26.5, `stills/ios26`, both runtimes compared.
