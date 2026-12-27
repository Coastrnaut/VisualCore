# Tasks: R03-G20-04 — Time-Lock Labyrinth: Procedural geometry scene compiler

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/scene.md](contracts/scene.md), [contracts/beads.md](contracts/beads.md), [quickstart.md](quickstart.md),
[checklists/scene.md](checklists/scene.md) (59 of 59; fixes F1 … F22 are in spec and plan), and R03-G21-04's
[spoke-layout.md](../r03-g21-04-procedural-geometry-scene-compiler/contracts/spoke-layout.md) (installed)

**Format**: `- [ ] T-R03G2004-NNN [P?] [USn?] (owner) description`. `[P]` runs in parallel with the other owners' tasks
(different files); `[USn]` names the user story of spec.md; the owner is the lead or one agent B … E.

**No device and no owner tasks.** Frame time and memory on D1 → D2 → D3 belong to the device campaign after
ImplementationLock-100 (`guard-device`; D3 is never updated from iPadOS 26.5). No argv here names a physical
destination, and no simulator figure is a device figure. Every iOS 26.5 run of this game is X-R03-G20's.

## The shared builders (settled at analyze, 2026-12-26)

R03-G21-04 implemented first: `f622e65c3` lifted `BeadShape`, `Mesh.beads(at:shapes:)` and
`SpokeLayout.point(around:radius:spoke:of:y:)` with their tests, API lines and README sentences, and `0579eafa2`
forwards Pendulum Timeglass's two bead loops and its dial pointer, its five digests unchanged. This gate adopts both and
edits no VisualCore, API or Pendulum Timeglass file.

- T-005 … T-010 and T-040 are **not due, adopted from f622e65c3**. The lead closes each box with exactly these words and
  the date; that is not evidence of this gate, the evidence is R03-G21-04's records. They run nothing.
- 46 tasks: 39 due, 7 not due. 31 run-checks, plus the conditional row 43 with its two reruns.

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G20-04 --name <name> [--timeout <s>] --
  <argv>`. "Row n" is a row of plan.md §Run-checks (rows 5 … 12 and 32 … 34
  were the lift's and are not used); each task writes its argv out.
  - Argument lists only: no shell wrapper, pipe, redirection or inline script. Relative paths only. A new name for
    every run.
  - An argv that starts with `timeout 540` needs no option. Every other check takes `--timeout 540` before the `--`,
    except the three script-test runs (`--timeout 900`).
  - The `|` in a quoted `--filter` value is alternation inside one argument.
  - A rerun after a failure or a change takes the next free `-rN`. Exceptions: RECORD runs are `host-scene`,
    `host-scene-a2`, `-a3` …; reruns of the phase-1 probe are `probe-a2`, `-a3` …; `host-scene-r2`, `probe-r2`,
    `ci-mirror-c-r2` and `tl-core-unchanged-r2` are planned names, so their reruns start at `-r3`.
  - `TEST_RUNNER_VC_WRITE_STILLS` lives in the shell environment of one run, never in an argv.
- **Ticks:** a box is ticked only after `exit=0` was read in the run-check record, never chained after an unread run.
  The tick names the date, the checks, and every count as the log prints it. An agent's report is never evidence. No
  tick, run-check or ledger write happens while script tests of any gate run.
- **Base:** `f622e65c3` in rows 1, 3 and 35. Just before each of them the lead reads `git log --format=%h
  f622e65c3..HEAD --` with the row's paths; the newest printed commit replaces the base in that row and is named in the
  tick. At analyze nothing is printed and the three diffs are empty.
- **`<export>`** is the relative path of plan §Simulator route: a `git archive` export under the lead's scratch folder,
  outside ~/Documents and this gate's own. The real path stands only in the attested argv.
- **Paths:** `TL` is `Packages/ExperiencesRound03/TimeLockLabyrinth`, `VCS` is
  `Packages/VisualCore/Sources/VisualCoreScenes`. Argvs are written in full.
- **Order:** tests are drafted before or together with the code they prove, against the compiled contract. A Swift
  target compiles only as a whole, so the drafts of US1 … US4 are installed together in T-031 and those of US5 in
  T-035; each story's tests are named in its phase and read there.

### Ownership (one writer per file)

| Owner | Files | Tasks |
|---|---|---|
| Lead | `Packages/ExperiencesRound03/Package.swift`; `.github/workflows/ci.yml`; `docs/apps/time-lock-labyrinth/stills/ios27/`; `README.md`, `docs/automatedtesting.md`; this spec directory; the five digest pins | T-001 … T-004, T-011, T-013, T-031 … T-039, T-041 … T-046 |
| Agent B | `TL/Scene/TimeLockLabyrinthScene.swift`, `TL/Scene/TimeLockLabyrinthSceneCompiler.swift` | T-016, T-017, T-019, T-021, T-026, T-027 |
| Agent C | `TL/SceneTests/TimeLockLabyrinthSceneFixtures.swift`, `TL/SceneTests/TimeLockLabyrinthSceneTests.swift` (with the suite `TimeLockLabyrinthPinSetTests`) | T-014, T-015, T-018, T-020, T-022 … T-025 |
| Agent D | `TL/SceneTests/TimeLockLabyrinthSceneProbeTests.swift` | T-012, T-028 |
| Agent E | `TL/Experience/TimeLockLabyrinthGeometryDrawing.swift`, `TL/ExperienceTests/TimeLockLabyrinthStillTests.swift` | T-029, T-030 |

- Agents draft in scratch copies, hand each file over separately, and never build, run tests, commit or push. They may
  run the model with `python3 -I -B`. After the install the file is the lead's.
- **Other open gates** that share files with this one:

  | Gate | Shared file | Rule |
  |---|---|---|
  | R03-G21-04 | `Package.swift` (its scene and experience targets); `ci.yml` (its measured move may put `PhaseGarden` into group e) | own hunk only; no W2 or W3 while its `PhaseGarden` files stand half done in the working tree; T-034 starts from the filters as committed |
  | R03-G16-06 | `Package.swift`, `ColorVaults/` | its lift (`cd247bff2`) and group f (`ca378e829`) are committed; own hunks only |
  | R03-G17-05 | `Package.swift`, the API baseline; `ci.yml` only if group a passes 459 s (it may then pick group e or the next free letter) | one `ci.yml` window at a time; group e is measured again by whoever joins last; g belongs to whoever commits it first |
  | R03-G18-05 | `Package.swift`; its suites stay in group c | no `ci.yml` conflict; group c is re-measured in T-034 |
  | R03-G19-05 | `Package.swift`; look suites in group e | T-034 measures whatever is in group e |
  | R04-F04 | `VCS/MeshPlacement.swift` (`Mesh.capsule` forwards), the API baseline; its `digestsArePinned` run reads the scene pins of every game | no T-032 while its forward is uncommitted; after it, `host-scene-rN` proves the pins |
  | all | `README.md`, `docs/automatedtesting.md` | own hunks only; `README.md` staged as a blob (T-041), never with `git add` or `git commit -a` |

- **Install windows:** before each install, `pgrep -fl 'xcodebuild|swift-build|swift-test|swift-frontend'` prints
  nothing and `git status --short Packages .github` shows no foreign file that the build would read half done. Nothing
  is edited while a run compiles the working tree. The windows are W2 the phase-1 probe (T-013), W3 the scene and the CI
  move (T-031 … T-034) and W4 the experience (T-035). W2 ends after row 13: the lead takes the probe and its manifest
  lines out of the working tree again (kept in scratch) unless W3 opens at once. While W2 or W3 is open, no other gate
  runs a mirror whose filter names `TimeLockLabyrinth`.
- **Commits**, in this order: scene, CI move, experience, stills, docs, close. Explicit paths,
  no trailers; `scripts/tick_task.py` commits the whole tree, so ticks go into the commit of their step. Each push
  follows `python3 scripts/prepush_scan.py`. No commit holds the pin literal "RECORD". Pushes are batched so that a CI
  run can finish.
- **Rules for every file:** Swift 6 strict concurrency; `///` docs with range, cost and determinism; plain `catch`
  around typed throws; loops instead of nested literals in tests; typed `Double` locals in long
  expressions; no clock (but the printed probes), random source, absolute path, e-mail- or UUID-shaped literal; GL code
  in `#if os(iOS)`; test seams of a library target in `#if DEBUG || VISUALCORE_AUTOMATION`; no record, digest or part
  order from `Dictionary` or `Set` iteration; no `try!`, `fatalError` or force unwrap in the scene target; no private
  bead, spoke, glyph, lattice or coverage math.
- **Not touched:** `TL/Core`, `TL/CoreTests`, `project.yml`, `Catalog/registrations.json`, `RealCatalogTests.swift`,
  the linked products of `scripts/test_scripts.py`, any package manifest of `docs/apps`, `Vendor/angle`,
  `External/projectm-ios`. No `xcodegen generate` runs (registration is R03-G20-10's).

### Fixtures (deterministic; no seed is needed because nothing is random)

- **Curriculum:** `TimeLockLabyrinthCurriculum.load()`, 100 levels at start and target (200 pattern sets), 462 witness
  settings with 362 toggles.
- **Literal levels:** `r03-g20-fx-small`, `-cx-swap`, `-cx-after`, `-locked` and `-wide`, rebuilt in agent C's file
  from `TL/CoreTests/TimeLockLabyrinthTestFixtures.swift:63` … `:163`, because a test target cannot import another;
  their fingerprints equal `TL/CoreTests/TimeLockLabyrinthLevelTests.swift:34`, `:35`, `:37`, `:40` and `:42`.
- **Synthetic:** the rules bound of 25 parts (12 × 12, route 32, 6 gates closed at the shown slot with 5 locked, loop
  8, 3 sentinels, horizon 120, hold 6); vertex budgets 11,000 and 7,000; cache cap 4.
- **Expected values** are the models' (`.autonomy/private/lead-scripts/g2004`: `run_all.py`, prediction digest
  `60725005a7ea971eacb5666ba2db6aeae6a3b76816d5a356cc8a2d3497453947`, and `derive.py`, derived digest
  `32a7a4cd3b86827b4fdd10f4125c37a49ba125399f90a5d4889db7dd9fd2a7b8`; both printed again at analyze), and `probe.py`,
  whose output `probe.txt` is the 343 promised lines (SHA-256
  `fb8edeecc8257dc971519f678a7c51af354918adfe4bfb6596e3c9697b4b7d04`). A Swift value
  that differs is traced to its cause and recorded in research; a prediction is never replaced by the Swift output
  unread.

| Named scene | Tick | Parts | Vertices, rows 0 … 3 | Judgement |
|---|---|---|---|---|
| tl-001 target `010` | 5 | 11 | 3,815 / 2,769 / 2,445 / 1,721 | escaped:5 |
| tl-021 target | 9 | 13 | 5,542 / 3,950 / 3,540 / 2,440 | escaped:9 |
| tl-041 target | 11 | 13 | 6,005 / 4,383 / 3,903 / 2,783 | escaped:11 |
| tl-061 target | 15 | 17 | 10,104 / 7,204 / 6,538 / 4,522 | escaped:15 |
| tl-081 target | 24 | 19 | 11,907 / 9,103 / 8,301 / 6,369 | escaped:24 |
| tl-087 target (largest at rows 0 and 2) | 27 | 21 | 15,438 / 11,404 / 10,516 / 7,748 | escaped:27 |
| tl-010 start (least) | 3 | 11 | 2,934 / 2,140 / 1,888 / 1,336 | caught:3:0 |
| fx-small start | 17 | 16 | 9,397 / — / — / 4,439 | stranded |
| fx-small `0001\|1000\|0010` | 15 | 17 | 9,522 / — / — / 4,412 | escaped:15 |
| cx-swap start `00` | 3 | 11 | 4,021 / — / — / 2,155 | impossible |
| cx-after `001` | 7 | 11 | 4,424 / — / — / 2,170 | escaped:7 |
| wide start | 120 | 24 | 32,879 / — / — / 22,289 | stranded |
| rules bound | — | 25 | 37,003 / 30,191 / 27,604 / 23,000 | — |

- The largest scene at rows 1 and 3 is tl-098's target (11,407 and 7,761 vertices).
- **End-to-end scenario:** level and witness toggles → `TimeLockLabyrinthRun.applied` →
  `LabyrinthSceneCache.snapshot` → records and digest → `TimeLockLabyrinthGeometryDrawing` → still, on the host up to
  the digest and on the iOS 27.2 simulator to the PNG.

### RECORD rule

- The five scene digests (tl-001, tl-021, tl-041, tl-061, tl-081; targets, ticks 5, 9, 11, 15, 24; tier 0) start as
  "RECORD". `digestsArePinned` then prints `PROBE scene-digest <id> <hex>` and passes;
  `TimeLockLabyrinthPinSetTests.noDigestIsRecord` fails, so the RECORD pair skips that suite.
- The lead writes the values only after two exit-0 runs on one tree print the same five lines matching `^PROBE
  scene-digest tl-0[02468]1 [0-9a-f]{64}$`.
- After any later edit in `TL/Scene` or `TL/SceneTests`, comments included, the next free `host-scene-rN` and
  `pin-set-rN` run before the seal. A simulator digest that differs is traced and fixed, never pinned per platform.

### Lessons carried (applied up front)

- **Seams in the frozen list** (R03-G18-04): the budget seam, the pieces and rules-bound functions, the cache cap and
  the drawing's two failure seams are named in T-004, not found at the reconcile.
- **Targets need their folder:** a target declared in `Package.swift` before its files exist breaks every build of the
  package, so the manifest is installed in three steps (T-013, T-031, T-035).
- **Mirror and move before the push:** the scene commit is pushed together with the CI move, so group c never runs the
  scene suites.
- **BSD `grep -L` exits 1 when it lists a file;** the "no copy" checks use `git grep --no-index -L`, which exits 0.
- **Shared walks:** Pendulum Timeglass's scene run took 104.8 s, on 2026-12-26 192.1 s beside other work
  (`R03-G21-04.pt-unchanged`), its iOS 27.2 run 147.8 s. A test above 30 s that only
  waits for a shared `static let` is recorded, not shortened.
- **README facts** are copied from the installed `LabyrinthPartKind` raw values and suite names, never paraphrased.

## Phase 1: Setup

- [X] T-R03G2004-001 (lead) Baselines, before any install. Re-read the base rule, `git status`, the API baseline (N at
  T-001, +0 by this gate; 6,560 at analyze) and the `ci.yml` filters of every group.
  - Expected: rows 1 and 3 print nothing; row 2 prints `public declarations: 223; undocumented: 0`; both models print
    their digests and `probe.py` its 343 lines again (`python3 -I -B`, a shell step).
  - Check: `baseline` (row 1): `git diff --exit-code --stat f622e65c3 --
    Packages/ExperiencesRound03/TimeLockLabyrinth
    Packages/VisualCore/Sources/VisualCoreScenes/MeshPlacement+Beads.swift
    Packages/VisualCore/Sources/VisualCoreScenes/SpokeLayout.swift
    Packages/VisualCore/Sources/VisualCoreScenes/MeshPlacement+DialMark.swift`.
  - Check: `documented-decls-before` (row 2): `python3 scripts/check_public_api.py --packages
    Packages/ExperiencesRound03/TimeLockLabyrinth --baseline .build/r03g2004-tl-api-before.txt --update`.
  - Check: `tl-core-unchanged` (row 3): `git diff --exit-code --stat f622e65c3 --
    Packages/ExperiencesRound03/TimeLockLabyrinth/Core Packages/ExperiencesRound03/TimeLockLabyrinth/CoreTests`. —
    Verified 2026-12-26: baseline, documented-decls-before and tl-core-unchanged exit 0; both diffs empty with base
    f622e65c3 (git log names no newer commit), "public declarations: 223; undocumented: 0", API baseline N = 6,560;
    digests 60725005… and 32a7a4cd…; probe.py prints probe.txt again (SHA-256 fb8edeec…).
- [X] T-R03G2004-002 (lead) Confirm the settled branch (research D0). Read `git grep -n -E 'func beads\(|enum
  SpokeLayout' -- Packages/VisualCore/Sources`, `git status --short Packages/VisualCore` and `git log --oneline -1
  0579eafa2`.
  - Expected: both names are printed from committed files, the status prints nothing, and the forwarding commit is in
    the history. The tick names `f622e65c3` and `0579eafa2`; T-005 … T-010 and T-040 are closed with "not due, adopted
    from f622e65c3". No run-check. — Verified 2026-12-26: both names print from committed files, `git status --short
    Packages/VisualCore` is empty, forwarding commit 0579eafa2 is in the history; adopted from f622e65c3.
- [X] T-R03G2004-003 (lead) Contract compile in the export, before agents B … E draft (spec §Lessons). Replace
  `<export>` with `git archive HEAD` and APFS-clone the ANGLE frameworks into it (`cp -c -R`).
  - Write into `<export>` only: every declaration of contracts/scene.md §3 (its internal seams too) and §4 with trivial
    bodies, the fixture API of T-004 and the three `Package.swift` steps (T-013, T-031, T-035).
  - Build it there for macOS (`swift build --build-tests`) and for iOS 27.2 (the export's `xcodebuild_package.py
    --action build`), and count the public declarations with the export's `check_public_api.py`.
  - Expected: both builds exit 0; 58 scene and 11 experience lines, or the contract and row 25's 292 are corrected
    first. Scratch, not evidence: no run-check. The trivial bodies are deleted afterwards. At analyze both blocks
    compiled against the built modules (macOS and the iOS simulator) and counted 58 and 11; the fixture API and the
    manifest steps were not compiled there. — Verified 2026-12-26: contract stubs compiled in agent B's export, logs
    read by the lead: macOS target `TimeLockLabyrinthSceneTests` exit 0, iOS simulator triple (experience test target)
    exit 0; 58 scene and 11 experience declarations, 0 undocumented. Not stubbed: agent C's fixture API; the whole
    package compiles at T-031.
- [X] T-R03G2004-004 (lead) Agent briefs. Each agent gets its contracts, data-model.md, the research decisions it needs,
  the fixtures table, its files and one frozen list of the names that cross agents, with labels, optionality and
  `throws`. The list is the one compiled in T-003.
  - Shared: `BeadShape`, `Mesh.beads(at:shapes:)`, `SpokeLayout.point(around:radius:spoke:of:y:)`.
  - B owns every public name of contracts/scene.md §3 and its §Internal seams, with those signatures: `validate`,
    `boardReason`, `compile(_:patterns:tick:tier:budget:)`, `pieceMeshes(row:)` (14 pieces), `rulesBoundParts(row:)`
    (25 parts), the cache's `init(level:cap:)` and `snapshot(patterns:tick:tier:budget:)`, and `recordsText`. Its part
    builders are its own; no test calls them.
  - C owns `LabyrinthSceneFixtures` (the five levels, their fingerprints, fx-small's solution and its three-toggle
    path) and the statics `loaded`, `witnesses`, `sweep`, `tickSweep`, `stepRows`, `cacheWalk`, `promisedProbeLines`,
    `pinnedDigests`, `pinnedIndices`, `milliseconds`.
  - D owns no crossing name. E owns the drawing's names of contracts/scene.md §4, `LabyrinthPartKey`, `partBuilds`,
    `failSetupForTesting` and `failAfterBuildsForTesting` included (as Pendulum Timeglass's drawing).
  - Core call forms used: `TimeLockLabyrinthRun.readout`, `readoutHash`, `judge`, `physicalJudge`, `applied`;
    `TimeLockLabyrinthPuzzle.isBoard`; `TimeLockLabyrinthPlay` and its `fingerprint`; `BodyContact.swapped`
    (VisualCoreMath).
  - Agents C and D get the format table of contracts/scene.md §5 and the model's `probe.txt`.
  - Expected: a name missing from contracts/scene.md is added there first. No run-check. — Verified 2026-12-26: both
    briefs name the contract's signatures as the frozen list; no name was added.

## Phase 2: Foundational — the shared builders and the phase-1 probe (blocks every story)

### The lift: not due, adopted from f622e65c3

- [X] T-R03G2004-005 The lift's tests. Not due, adopted from f622e65c3: `MeshBeadsTests` (4) and `SpokeLayoutTests` (3)
  are R03-G21-04's T-005 and T-007; FR-005, FR-007. — Verified 2026-12-26: not due, adopted from f622e65c3.
- [X] T-R03G2004-006 The lift's two source files. Not due, adopted from f622e65c3 (R03-G21-04 T-006, T-008). — Verified
  2026-12-26: not due, adopted from f622e65c3.
- [X] T-R03G2004-007 The install and the shared suites. Not due, adopted from f622e65c3 (R03-G21-04 T-009:
  `host-shared-r2` 11 tests, `host-visualcore-scenes` 858 in 87 suites, `type-check-scan-vc`). — Verified 2026-12-26:
  not due, adopted from f622e65c3.
- [X] T-R03G2004-008 Pendulum Timeglass's forwarding. Not due, adopted from f622e65c3; the forwarding itself is
  `0579eafa2` (R03-G21-04 T-011: `pt-unchanged`, `pt-pins`, `pt-forwards`, `pt-no-spoke-copy`, `documented-decls-pt`). —
  Verified 2026-12-26: not due, adopted from f622e65c3.
- [X] T-R03G2004-009 API baseline and README sentences. Not due, adopted from f622e65c3 (R03-G21-04 T-010: `api`,
  `documented-api`). — Verified 2026-12-26: not due, adopted from f622e65c3.
- [X] T-R03G2004-010 The reference regression. Not due, adopted from f622e65c3 (R03-G21-04 T-013: `reference-1` and
  `reference-2-x`, exit 0). It becomes due only if this gate changes a VisualCore file (T-045). — Verified 2026-12-26:
  not due, adopted from f622e65c3.

### Adoption and the phase-1 probe (window W2)

- [X] T-R03G2004-011 (lead) Adopt the installed builders without an edit. `git diff --stat f622e65c3 --` with the two
  files is empty (row 1), and contracts/beads.md, corrected at analyze, says what they do. `git diff` of
  `Packages/VisualCore`, `docs/api` and `Packages/ExperiencesRound03/PendulumTimeglass` stays empty for this gate from
  here to the close.
  - Expected: 11 tests in 2 suites pass (4 bead, 3 spoke, and the 4 dial-mark tests, which are free functions). No
    reference regression is due.
  - Check: `host-shared` (row 4): `timeout 540 swift test --package-path Packages/VisualCore --filter
    'MeshBeadsTests|SpokeLayoutTests|MeshDialMarkTests'`. — Verified 2026-12-26: host-shared exit 0, 11 tests in 2
    suites and the free dial-mark tests; no edit of the shared files.
- [X] T-R03G2004-012 [P] (agent D, after T-004) `TL/SceneTests/TimeLockLabyrinthSceneProbeTests.swift`, phase 1: the
  suite `TimeLockLabyrinthSceneProbeTests` (`.serialized`) with `piecesAndRulesBound`, never failing (a thrown error
  prints `PROBE error <text>`); FR-009, FR-010.
  - It builds the 14 pieces and the 25 rules-bound parts from the shared builders alone, validates each as closed, and
    prints `PROBE piece row=<k> …` and `PROBE rules_bound row=<k> vertices=<v> triangles=<t> parts=25 largest=<v>` for
    rows 0 … 3: 8 lines. Its helpers are `fileprivate`, carry no frozen name, and are replaced in T-028. — Verified
    2026-12-26: phase 1 of TimeLockLabyrinthSceneProbeTests.swift (SHA-256 07b46d15…), run in probe (exit 0).
- [X] T-R03G2004-013 (lead, after T-011 and T-012) W2: `Packages/ExperiencesRound03/Package.swift` gains only
  the test target `TimeLockLabyrinthSceneTests` (path `TimeLockLabyrinth/SceneTests`; `TimeLockLabyrinthCore`,
  `VisualCoreScenes`, `VisualCoreMath`, `VisualCoreSimulation`), after the core tests. Install agent D's file.
  - Expected: 1 test passes; 8 `PROBE` lines equal to the first eight of `probe.txt`: the pieces of spec §Model
    predictions, rules bound 37,003 / 39,168, 30,191 / 28,716, 27,604 / 21,780, 23,000 / 14,944, largest part 8,712; no
    `PROBE error`. A difference is traced and corrected before T-031. No commit of its own; the file and the lines
    return with T-031.
  - Check: `probe` (row 13): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    TimeLockLabyrinthSceneProbeTests`. — Verified 2026-12-26: probe exit 0, 1 test; its 8 PROBE lines equal the first 8
    of probe.txt (diff empty), no PROBE error. The file and the manifest lines were taken out again (kept in scratch);
    they return with T-031.

## Phase 3: US1 — Every pattern set becomes a scene (P1)

**Independent test:** the 100 levels at start and target compile at the focus tick on every tier and at every tick on
tier 3, with the kinds, counts and shapes of the run.

- [X] T-R03G2004-014 [P] [US1] (agent C, after T-004) `TL/SceneTests/TimeLockLabyrinthSceneFixtures.swift`:
  `LabyrinthSceneFixtures`, the row structs and the test helpers.
  - `sweep` holds 800 focus scenes (100 levels × 2 pattern sets × 4 tiers), `tickSweep` 2,930 scenes at tier 3 (one
    cache per pattern set), `stepRows` the 362 toggles at the horizon tick, `cacheWalk` the 462 witness settings on
    four rows. Each is computed once per process in parallel, every result stored at its index; no mesh is kept.
  - Expected: no test recomputes a static. — Verified 2026-12-26: `host-scene`, `host-scene-a2` and `host-scene-r2` exit
    0 (36, 36 and 37 tests); both suites and the probe read the shared statics.
- [X] T-R03G2004-015 [US1] (agent C) `TL/SceneTests/TimeLockLabyrinthSceneTests.swift`, US1 part, 15 tests, written
  before T-017 is installed; FR-001 … FR-007:
  - `fixturesAreR03G2001s`: five fingerprints;
  - `everyCurriculumLevelCompiles`: 800 scenes; kinds in scene order (every door before every dial); parts per scene 10
    (2), 11 (38), 13 (46), 14 (11), 15 (35), 16 (1), 17 (31), 19 (20), 21 (16); 186 verdict parts of 200; row sums
    1,490,489 / 1,086,721 / 984,541 / 705,261; the scenes of the fixtures table;
  - `everyTickCompiles`: 2,930 scenes, largest 7,761; ticks past the judgement keep running;
  - `layoutFollowsTheGrid`: cell centres of `LatticeLayout.cellCentre`, y_t = 1.60 + 0.25 t, the bed (margin 0.40)
    holds the plan extent, lowest y 0, highest at most 1.70 + 0.25 H;
  - `routeAndCorridorsFollowTheLevel` (a diamond entry, squares, the exit ring; rail and glyph-j badge per sentinel);
  - `doorsFollowTheShownSlot` (panel exactly when closed in slot s mod L; posts across the step into the gate),
    `dialsFollowThePatterns` (sector 0.18 open, 0.06 closed; sphere hub free, cube hub locked);
  - `pathFollowsTheRun` (H + 1 echoes on the run's cells; box exactly where `LabyrinthTick.waited`, sphere at tick 0),
    `pathUsesTheSharedStack` (the path mesh digest equals a direct `Mesh.beads` call),
    `sweepsFollowTheSentinels` (a glyph-j prism on the sentinel's cell of every tick);
  - `bodiesStandAtTheTick`; `cursorMarksTheTick` (rail at y_s, every pointer equal to `SpokeLayout.point` of slot s mod
    L at radius 0.50, y 1.10);
  - `verdictFollowsThePhysicalJudge` (hold + 1 rings, one square frame, halfway for a swap, or no part);
    `focusTickFollowsTheJudge` (arrival, contact, horizon);
  - `oneToggleChangesOnlyItsGate`: at one tick only door k, dial k, path, traveler, verdict and the records may differ.
    — Verified 2026-12-26: `host-scene`, `host-scene-a2` and `host-scene-r2` exit 0 (36, 36 and 37 tests); the US1 tests
    are among them, with the 205 scene lines equal to the model's.
- [X] T-R03G2004-016 [P] [US1] (agent B, after T-004) `TL/Scene/TimeLockLabyrinthScene.swift`: the public types of
  contracts/scene.md §3 (kinds with `String` raw values, eleven colour roles, records, part, detail, error, snapshot),
  `Sendable`, documented.
  - Expected: `TimeLockLabyrinthSceneError` conforms to `SceneBudgetFailure` with `tier(Int)`, `tick(Int)`,
    `patterns(reason:)`, `budget(tier:vertices:)`, `mesh(part:reason:)`; `reasonCode` is `r3-g20.scene`. — Verified
    2026-12-26: `host-scene`, `host-scene-a2` and `host-scene-r2` exit 0 (36, 36 and 37 tests); the types compile and
    the refusal texts are tested.
- [X] T-R03G2004-017 [US1] (agent B) `TL/Scene/TimeLockLabyrinthSceneCompiler.swift`, layout and parts: `timeBase`,
  `tickPitch`, `tickY`, `cellCentre`, `focusTick`, `camera`, and the eleven part builders with the shapes, sizes and
  merge orders of contracts/scene.md §3.
  - Cells come from `LatticeLayout`, the path from `Mesh.beads`, the pointers from `SpokeLayout.point`, dials from
    `Mesh.sectorRing` and `Mesh.dialMark`; route index, waits, cells, contacts and verdict from one
    `TimeLockLabyrinthRun.readout` and `physicalJudge` per snapshot, never a second rule: the validated
    patterns are passed as they are (`normalized` is internal to the core and changes no board), and a sentinel's offset
    is the index of its readout cell in `level.corridor(j)` minus its amplitude. Expected: T-015 passes in
    T-031. — Verified 2026-12-26: `host-scene`, `host-scene-a2` and `host-scene-r2` exit 0 (36, 36 and 37 tests); no
    `sin(`, `cos(` or `Double.pi` in the two scene files.

## Phase 4: US2 — Bounded geometry on every tier (P1)

**Independent test:** every scene fits its tier's "Temporal puzzles" budget and loses vertices from row to row.

- [X] T-R03G2004-018 [US2] (agent C) US2 part of `TimeLockLabyrinthSceneTests.swift`, 5 tests; FR-008:
  - `everySceneFitsItsTier` (800 scenes, at most 25 draw calls and instances, 0 step-downs, strictly fewer vertices per
    row with the same parts and records);
  - `overBudgetStepsDown` (tl-087's target, tier 0, budget 11,000: row 2 with 10,516 vertices, nothing dropped);
  - `tooSmallBudgetIsRefused` (budget 7,000: `.budget(tier: 0, vertices: 7748)`);
  - `rulesBoundFitsEveryTier` (37,003 / 30,191 / 27,604 / 23,000 within 196,608 / 117,964 / 68,812 / 39,321; largest
    part 8,712 within `MeshBudget.default`); `budgetsExistForEveryTier`. — Verified 2026-12-26: `host-scene`,
    `host-scene-a2` and `host-scene-r2` exit 0 (36, 36 and 37 tests); the four row sums, the largest and least lines
    equal the model's.
- [X] T-R03G2004-019 [US2] (agent B) `LabyrinthSceneDetail.table` (rows 3,6,3,24,6,3 / 2,5,3,18,4,3 / 2,4,2,12,3,2 /
  1,3,2,8,2,2), the budget lookup, `SceneRowPlan.firstFitting` from the tier's own row,
  `compile(_:patterns:tick:tier:budget:)`, `pieceMeshes(row:)` and `rulesBoundParts(row:)`. Expected: T-018 passes in
  T-031. — Verified 2026-12-26: `host-scene`, `host-scene-a2` and `host-scene-r2` exit 0 (36, 36 and 37 tests); the
  budget tests of T-018 pass on it.

## Phase 5: US3 — Well-formed meshes (P1)

**Independent test:** the shared validation with closure required finds no problem in any part.

- [X] T-R03G2004-020 [US3] (agent C) US3 part of `TimeLockLabyrinthSceneTests.swift`, 2 tests; FR-009:
  - `everyPartIsClosed`: every part of `sweep` and `tickSweep` is valid, 0 boundary edges, edges = 3 × triangles ÷ 2;
    the counts digest over the 200 focus scenes is
    `22d827fb2776a10fd029c511727dafd6ac8a42753fe24f3e3f52876ffedbce5c`;
  - `edgeLevelsAreClosed`: tl-001's target, tl-063's start, `r03-g20-wide`'s start at tick 120, tl-087's target and
    tl-010's start on four rows: closed, counts equal to the builders' formulas and, where the fixtures table has the
    scene, to the model. — Verified 2026-12-26: `host-scene`, `host-scene-a2` and `host-scene-r2` exit 0 (36, 36 and 37
    tests); the counts digest equals the model's.
- [X] T-R03G2004-021 [US3] (agent B) Closure and bounds in `TimeLockLabyrinthSceneCompiler.swift`: every part through
  `SceneMeshBuild.closed`, its failure as `.mesh(part: "<kind> <index>", reason:)`; the bounding sphere from
  `MeshBounds.sphere(enclosing:)` (still radii 3.7523, 5.3871, 5.7700, 5.4608, 6.3190). Expected: T-020 passes in
  T-031. — Verified 2026-12-26: `host-scene`, `host-scene-a2` and `host-scene-r2` exit 0 (36, 36 and 37 tests); the
  closure and bounds tests of T-020 pass on it.

## Phase 6: US4 — The same scene everywhere, separate from the truth (P1)

**Independent test:** pinned digests are equal on the host and iOS 27.2; the play fingerprint is unchanged; every
record equals the rules.

- [X] T-R03G2004-022 [US4] (agent C) Records and truth in `TimeLockLabyrinthSceneTests.swift`, 3 tests; FR-007, FR-011:
  - `recordsEqualTheRun`: route indices, waits, sweeps, dials, doors, readout line, verdict and judgement of all 200
    pattern sets equal the rules'; the full texts of spec §Model predictions for fx-small's solution (`7ee528a0…`),
    tl-001's target (`24bbd19c…`) and cx-swap's start (`820271f9…`, `judgement impossible`, `caught:3:0s@3,2`);
  - `recordsDigestEqualsTheModel`: `5cf6284cc9bd70d40ed7bc4478a1d520c163c3fde8a7fbdaaa33e432506afad0`;
  - `compilingLeavesThePlayStateUnchanged`: the play fingerprint before and after `compile` and `snapshot`. — Verified
    2026-12-26: `host-scene`, `host-scene-a2` and `host-scene-r2` exit 0 (36, 36 and 37 tests); the records digest
    equals the model's.
- [X] T-R03G2004-023 [US4] (agent C) Replay, steps and cache in `TimeLockLabyrinthSceneTests.swift`, 4 tests; FR-010,
  FR-011:
  - `replayGivesOneDigestPerPatternSet`: 26 settings at tier 3 (the witnesses of the five still levels, 22; fx-small's
    three toggles, 4), compiled twice, equal, one digest per pattern set;
  - `stepsChangeOnlyTheirParts`: 362 toggles at the horizon tick change dial 362, path 285, verdict 244, traveler 122,
    door 109, nothing else ("changed": absent from one scene, or mesh or records differ);
  - `cacheEqualsCompileAndCountsPartBuilds`: the five still levels and `r03-g20-wide` on four rows equal `compile`;
    2,151 keys per row over the 100 witnesses, at most 45 per level (tl-097), 8,604 in all;
  - `sceneCacheEvictsOldestPastItsCap`: cap 4, scenes still equal `compile`. — Verified 2026-12-26: `host-scene`,
    `host-scene-a2` and `host-scene-r2` exit 0 (36, 36 and 37 tests); the steps and the 101 cache lines equal the
    model's.
- [X] T-R03G2004-024 [US4] (agent C) Refusals and counterexamples in `TimeLockLabyrinthSceneTests.swift`, 2 tests;
  FR-012:
  - `refusals`, each with reason code `r3-g20.scene`: tier −1 and 4; tick −1 and H + 1; `patterns(reason:)` "gates" (a
    gate count other than the level's), "gate <k>" (a list not exactly `loop` values of 0 or 1: too short, and a 2),
    "locked <k>" ("locked 1" on `r03-g20-locked`). The first failing check wins in the order tier, tick, gates, gate,
    locked; a fresh cache still has 0 `levelBuilds` and 0 `partBuilds`. The population of 1,100 mutated sets gives 175
    boards, 200 "gates", 675 "gate <k>", 50 "locked <k>", and `boardReason` is nil exactly where `isBoard` holds;
  - `counterexamplesAreCaught`: 1, tl-001's target reads waits `001100`, never `001010` (1,489 of 7,618 readings
    differ); 2, tl-063's start `0001|0100|0001` gives `caught:5:1s@12,13` and a frame at y 2.725 (42 of 296 are
    swaps); 3, tl-001's start `111` gives `caught:4:0@3` and no ring (77 of 296 on the exit);
  - the rows of spec §Reasons that cannot fire are mapped to their tests in a comment table at the end of the file. —
    Verified 2026-12-26: `host-scene`, `host-scene-a2` and `host-scene-r2` exit 0 (36, 36 and 37 tests); the refusal
    population gives the model's counts.
- [X] T-R03G2004-025 [US4] (agent C) Pins and probe lines in `TimeLockLabyrinthSceneTests.swift`, 3 tests and the pin
  suite; FR-010, FR-011:
  - `digestsArePinned` with five "RECORD" values; `TimeLockLabyrinthPinSetTests.noDigestIsRecord`; neither reads
    `sweep`;
  - `promisedProbeLines`, the 343 lines of data model §5 built once from the statics in the formats of
    contracts/scene.md §5 (piece 4, rules_bound 4, scene 205, rows_sum 4, largest 4, least 4, still_scene 5,
    counterexample 3, cache_keys 101, and one each of steps, every_tick, verdicts, bounds, gaps, memory, records_digest,
    counts_digest, echo_stack), and `probeListsEveryPromisedField`, which counts them per kind and in all;
  - `probeCompileTimeOfTheLargestLevel` (tl-087's target, tier 0; prints `PROBE scene-compile-ms tl-087 <ms>`, asserts
    no time). — Verified 2026-12-26: `host-scene`, `host-scene-a2` and `host-scene-r2` exit 0 (36, 36 and 37 tests);
    `pin-set` exit 0 (1 test).
- [X] T-R03G2004-026 [US4] (agent B) Validation, records and digest in `TimeLockLabyrinthSceneCompiler.swift`: tier →
  tick → `boardReason` in `isBoard`'s order → budget lookup → readout → records → rows; nothing is built before the
  checks pass.
  - Records are the integers of data model §3, lists joined with `CurriculumText.joined`; `recordsDigest` and `digest`
    through `StableHash.sha256Hex` over "tl-scene 1\n<tier> <detail row>\n", per part "<kind> <index> <mesh digest>
    <records>\n", "readout <hex>\n" and "judgement <text>\n". Expected: T-022 and T-024 pass in T-031. — Verified
    2026-12-26: `host-scene`, `host-scene-a2` and `host-scene-r2` exit 0 (36, 36 and 37 tests); five scene digests agree
    in all three runs.
- [X] T-R03G2004-027 [US4] (agent B) `LabyrinthSceneCache` in `TimeLockLabyrinthSceneCompiler.swift` (research D6):
  ground, route, corridors and sweeps once per row; door, dial, path, traveler and sentinel in `MeshCache(maxEntries:
  256)` under `kind << 56 | row << 52 | index << 48 | value`; cursor and verdict per snapshot. `compile` and `snapshot`
  share one path. Expected: T-023 passes in T-031. — Verified 2026-12-26: `host-scene`, `host-scene-a2` and
  `host-scene-r2` exit 0 (36, 36 and 37 tests); the cache tests of T-023 pass on it.
- [X] T-R03G2004-028 [US4] (agent D, after T-013) Phase 2 of `TL/SceneTests/TimeLockLabyrinthSceneProbeTests.swift`,
  drafted on a copy of the installed file; it asserts nothing:
  - `piecesAndRulesBound` prints the 241 lines of `promisedProbeLines` other than `cache_keys` and `steps`, builds the
    first eight again through `pieceMeshes` and `rulesBoundParts`, and prints only a difference, as `PROBE error`;
  - `probeCacheAndSteps` prints the 101 `cache_keys` lines and the `steps` line, then compiles the 462 witness settings
    once at tier 3 and prints `PROBE replay-all-ms <ms>`, outside the 343. — Verified 2026-12-26: `probe-r2` exit 0, 2
    tests, no `PROBE error` line.

## Phase 7: US5 — Real stills from the GL renderer (P2)

**Independent test:** five levels drawn off screen on iOS 27.2 meet the coverage bounds and are kept as PNGs.

- [X] T-R03G2004-029 [P] [US5] (agent E, after T-004) `TL/ExperienceTests/TimeLockLabyrinthStillTests.swift`, written
  first (`#if os(iOS)`, `.serialized`, `@MainActor`; Pendulum Timeglass's still suite as the pattern), 3 tests; FR-011:
  - `stillsMatchTheCPUCoverage`: the five still levels at their targets, ticks 5, 9, 11, 15, 24, parts 11, 13, 13, 17,
    19, tier 0, 256 × 256, clear black, through `RenderHost.renderOffscreen`; at least 95 % of the `ProjectedCoverage`
    pixels lit within 1 px, at most 2 % stray; the play fingerprint unchanged; `PROBE still <id> <runtime>
    sha256=<hex>`; a PNG is written only when `VC_WRITE_STILLS` names a folder;
  - `releaseAndRebuild`: release, memory warning and context recreation rebuild equal pixels from the CPU snapshot;
  - `failureDrawsNothingPartial`: a forced setup and a forced build failure set `failureReason`, leave 0 GPU parts and
    draw only the clear colour; the snapshot is unchanged. — Verified 2026-12-26: `sim-27` and `stills-27` exit 0, each
    with 3 still tests in 1 suite on iOS 27.2; drawn 1.0 and stray 0.0 in all five stills.
- [X] T-R03G2004-030 [P] [US5] (agent E) `TL/Experience/TimeLockLabyrinthGeometryDrawing.swift` (`#if os(iOS)`,
  `@MainActor`) over `PartMeshDrawing`: the 11 public lines of contracts/scene.md §4, the eleven colours of spec
  §GL-still acceptance, the two failure seams, `partBuilds`.
  - No GLSL, uniform or second coverage mask. The docs say which parts an update rebuilds. Expected: T-029 passes in
    T-036. — Verified 2026-12-26: `build-experience-x` exit 0; the 3 still tests of T-029, which draw through
    `TimeLockLabyrinthGeometryDrawing`, pass on iOS 27.2 (`sim-27`).

## Phase 8: Host install, pins and the CI move (window W3)

- [X] T-R03G2004-031 (lead) Compare every cross-agent name of B, C and D with the frozen list; install the five files.
  `Package.swift` gains the product and target `TimeLockLabyrinthScene` (path `TimeLockLabyrinth/Scene`; Core,
  `VisualCoreScenes`, `VisualCoreMath`, `VisualCoreSimulation`), and the test target depends on it. Read `git diff` of
  the manifest first.
  - Expected: the package builds; 36 tests in 2 suites pass (34 scene, 2 probe); five `PROBE scene-digest` lines. The
    first run is timed (estimate 100 … 200 s alone, up to twice that beside other work). Above 432 s the lead splits it
    by suite; no test is shortened.
  - Check: `build-scene` (row 14): `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests`.
  - Check: `host-scene` (row 15): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    TimeLockLabyrinthSceneTests --skip TimeLockLabyrinthPinSetTests`. — Verified 2026-12-26: `build-scene` and
    `host-scene` exit 0; 36 tests in 2 suites in 92.7 s on a busy machine (below 432 s, so no split).
- [X] T-R03G2004-032 (lead) The pins (RECORD rule). `host-scene-a2` runs on the same tree; when both logs hold the
  same five digests, the lead writes them into `pinnedDigests`.
  - Expected: 36 tests in 2 suites, then 37 in 3, then 1 in 1; one set of digests; no "RECORD" is left.
  - Check: `host-scene-a2` (row 16): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    TimeLockLabyrinthSceneTests --skip TimeLockLabyrinthPinSetTests`.
  - Check: `host-scene-r2` (row 17): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    TimeLockLabyrinthSceneTests`.
  - Check: `pin-set` (row 18): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    TimeLockLabyrinthPinSetTests`. — Verified 2026-12-26: `host-scene-a2` 36 tests in 2 suites (124.9 s),
    `host-scene-r2` 37 in 3 (92.2 s), `pin-set` 1 in 1, all exit 0; the five digests of both RECORD runs agree and equal
    the drafting agent's; no pin reads "RECORD".
- [X] T-R03G2004-033 (lead) The full probe and the scene commit.
  - Expected: 2 tests pass; 343 promised `PROBE` lines, then `PROBE replay-all-ms`; no `PROBE error`. A shell step
    compares them with the model: the promised kinds of the log, sorted, `diff` empty against the sorted `probe.txt`
    (contracts/scene.md §5).
  - The lead also reads the two scene files for a private bead, spoke, glyph or lattice expression; `sin(`, `cos(` and
    `Double.pi` occur in neither.
  - Contracts and data model take the installed names in this commit. Scene commit: `Package.swift`, the five files,
    the documents, the ticks. It is not pushed yet.
  - Check: `probe-r2` (row 19): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    TimeLockLabyrinthSceneProbeTests`. — Verified 2026-12-26: `probe-r2` exit 0; the 343 promised lines equal the
    model's `probe.txt` (diff empty); `replay-all-ms` 18,203.9 under load. The two scene files hold no private
    trigonometry.
- [X] T-R03G2004-034 (lead) The CI move (clarify Q1, research D9), measured on the committed scene tree, each mirror
  alone, before the push. The filters and letters of `.github/workflows/ci.yml` are re-read first (`:316` group c,
  `:333` group e, `:337` group f at analyze). `TimeLockLabyrinth` leaves group c and joins group e, with a dated
  comment. The argvs below are those of tasks time; a filter that another gate changed replaces them and is named in the
  tick.
  - Up to 432 s: nothing more. Above 432 s: a recorded warning. Above 459 s, or a timeout at 540 s (the timeout is the
    measurement): `TimeLockLabyrinth` goes alone to the next free letter (g at analyze; f is Color Vaults') and group e
    returns to its former filter. Tests are never shortened to fit.
  - `ci-mirror-e` also runs Pendulum Timeglass's `digestsArePinned` on this tree: its five pins hold (SC-007).
  - Expected: group e about 280 … 380 s, longer beside other work, with 414 tests at tasks-time filters (Pendulum
    Timeglass 34 and 170, Time-Lock Labyrinth 37 and 173); group c about 360 s (397.6 s at `R03-G21-03.ci-mirror-c`,
    less about 36 s); the union of the groups loses no game. Its own commit, then the push of both commits; W3 closes.
  - Check: `ci-mirror-e` (row 28): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    'PendulumTimeglass|TimeLockLabyrinth'`.
  - Check: `ci-mirror-c-r2` (row 29): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    'PhasePrism|StandingWaveGarden|SinewaveSculptor|NeonMosaicRoute|WavefrontWeaver|PhaseGarden|MoireObservatory'`.
  - Check: `tl-in-group-e` (row 30, after the commit): `git grep --no-index -n -F -e "filter:
    'PendulumTimeglass|TimeLockLabyrinth'" -- .github/workflows/ci.yml` (the literal is the committed filter line).
  - Check: `tl-not-in-group-c` (row 31): `git grep --no-index -L -E -e "filter: 'PhasePrism.*TimeLockLabyrinth" --
    .github/workflows/ci.yml` (exit 0: the file is listed).
  - Conditional: `ci-mirror-g` (row 43; the letter as committed): `timeout 540 swift test --package-path
    Packages/ExperiencesRound03 --filter 'TimeLockLabyrinth'`, with `ci-mirror-e-r2` on group e's former filter and
    `tl-in-group-e-r2` on the new group's filter line. — Verified 2026-12-26: `ci-mirror-e` exit 0 in 290 s with
    Time-Lock Labyrinth in group e; `ci-mirror-c-r2` exit 0 in 455 s, above the 432 s warning line, so Phase Garden and
    Moire Observatory moved to a new group g (1769e6c06); `ci-mirror-c-r3` exit 0 in 315 s; `tl-in-group-e` and
    `tl-not-in-group-c` exit 0.

## Phase 9: The drawing and the stills (iOS 27.2 only, through the export)

- [X] T-R03G2004-035 (lead) W4: compare agent E's names with the installed scene; install the two files.
  `Package.swift` gains the product and target `TimeLockLabyrinthExperience` and the test target
  `TimeLockLabyrinthExperienceTests` (`VisualCoreRendering` for iOS only), as Pendulum Timeglass's.
  - Expected: exit 0. The target is empty on macOS, so its first real compile is row 21. Experience commit: the
    manifest, the two files, the ticks. W4 closes.
  - Check: `build-experience` (row 20): `timeout 540 swift build --package-path Packages/ExperiencesRound03
    --build-tests`. — Verified 2026-12-26: `build-experience` exit 0 on the installed manifest; the iOS files compile
    for the first time in `build-experience-x`.
- [X] T-R03G2004-036 (lead) The one simulator pass. Replace `<export>` with `git archive HEAD` and APFS-clone the
  ANGLE frameworks into it (never a symbolic link into ~/Documents); `TEST_RUNNER_VC_WRITE_STILLS` and `VC_RUN_AUDITS`
  are unset. Build first (`scripts/xcodebuild_package.py` has `build-for-testing` and refuses `--only-testing` with
  it; it has no `test-without-building`, so row 22 builds again incrementally), then test, each alone.
  - The script passes `-default-test-execution-time-allowance 180`. A test that waits for a shared static may pass
    180 s: a Swift Testing test of 218 s passed under it (R03-G21-04 analyze N29). The longest test is read in the log;
    only a failure by the allowance makes the lead split the run by suite (`-rN`), never a shorter test.
  - Expected: row 21 exits 0; row 22 runs 40 tests (37 in 3 suites, 3 in 1 suite); five scene digests and the 343 lines
    equal the host's; five `PROBE still` lines; coverage at least 95 %, stray at most 2 %. The tick names the exported
    commit.
  - A cold build that reaches 540 s continues as `build-experience-x-r2` in the same export. On a stall, read the log
    tail and the process list first.
  - Check: `build-experience-x` (row 21): `python3 <export>/scripts/xcodebuild_package.py --package
    Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action
    build-for-testing`.
  - Check: `sim-27` (row 22): `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
    --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing
    TimeLockLabyrinthSceneTests TimeLockLabyrinthExperienceTests --result-name r03g2004-sim-27`. — Verified 2026-12-26:
    `build-experience-x` and `sim-27` exit 0 on iOS 27.2 from an export of 7a6141d6f: 37 tests in 3 suites (104.4 s,
    longest test 93.7 s) and 3 tests in 1 suite; the five scene digests equal the host's, and the 343 distinct probe
    lines without times equal those of `host-scene-r2`.
- [X] T-R03G2004-037 (lead) The stills, in the same export. `TEST_RUNNER_VC_WRITE_STILLS` is exported for this run
  alone as the export's own `docs/apps/time-lock-labyrinth/stills/ios27`, then unset. Copy the five PNGs into
  `docs/apps/time-lock-labyrinth/stills/ios27/`, write `SHA256SUMS` there with `shasum -a 256`, and look at each
  picture.
  - Expected: 3 tests pass; the five hashes of row 23, of row 22 and of `SHA256SUMS` agree; row 24 compares five
    stills at 0/255. The pictures show tiles, doors, dials, beads, glyphs and rings that can be told apart without
    colour. Stills commit: the PNGs, the sums, the ticks; then row 41 (the first records with a real export path are in
    the outgoing commits, plan O5) and the push.
  - Check: `stills-27` (row 23): `python3 <export>/scripts/xcodebuild_package.py --package
    Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test
    --only-testing TimeLockLabyrinthExperienceTests/TimeLockLabyrinthStillTests --result-name r03g2004-stills-27`.
  - Check: `stills-copy-equal` (row 24): `python3 scripts/compare_stills.py --a
    docs/apps/time-lock-labyrinth/stills/ios27 --b <export>/docs/apps/time-lock-labyrinth/stills/ios27 --limit 0`.
  - Check: `prepush` (row 41; attested once, here; every other push runs the same command plainly): `python3
    scripts/prepush_scan.py`. — Verified 2026-12-26: `stills-27` exit 0; the five hashes of `sim-27`, `stills-27` and
    `SHA256SUMS` agree; `stills-copy-equal` 0/255 over 5 stills. All five pictures were looked at: tiles, doors, dials,
    sentinels, bead columns, the timeline and the goal ring can be told apart by shape; the glyphs on the dials are only
    a few pixels wide at 256 x 256. The pre-push scan runs before the push.

## Phase 10: Polish, evidence and close

- [X] T-R03G2004-038 (lead) Documented declarations: every public declaration of the three new library files is in
  contracts/scene.md under its installed name.
  - Expected: `public declarations: 292; undocumented: 0` (223 at T-001, +69: Scene 58, Experience 11, or the count
    confirmed in T-003).
  - Check: `documented-decls` (row 25): `python3 scripts/check_public_api.py --packages
    Packages/ExperiencesRound03/TimeLockLabyrinth --baseline .build/r03g2004-tl-api.txt --update`. — Verified
    2026-12-26: `documented-decls` exit 0: 292 public declarations, 0 undocumented (223 + 69).
- [X] T-R03G2004-039 (lead) The slow-expression scan and the compile time in release (SC-008).
  - Expected: no slow expression in a file of this gate; 1 test passes; the printed `PROBE scene-compile-ms tl-087
    <ms>` is read against 50 ms in the tick (estimate about 19 ms), and a value above it is a recorded finding, not a
    failed test.
  - Check: `type-check-scan` (row 26): `timeout 540 swift build --package-path Packages/ExperiencesRound03
    --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc
    -warn-long-expression-type-checking=100`.
  - Check: `compile-time` (row 27): `timeout 540 swift test -c release -Xswiftc -DVISUALCORE_AUTOMATION --package-path
    Packages/ExperiencesRound03 --filter TimeLockLabyrinthSceneTests.probeCompileTimeOfTheLargestLevel`. — Verified
    2026-12-27: type-check-scan-r2 exit 0 from removed module folders, no slow expression; compile-time exit 0, 1 test,
    PROBE scene-compile-ms tl-087 18.652 against 50 ms
- [X] T-R03G2004-040 The packaged-game manifests. Not due, adopted from f622e65c3: this gate changes no file that a
  packaged game links. — Verified 2026-12-26: not due, adopted from f622e65c3.
- [X] T-R03G2004-041 (lead) Docs, with counts as the logs print them:
  - `README.md`: the R03-G20 row "R03-G20-04 implemented, close pending" and the date, with the installed kind names
    (`ground`, `route`, `corridors`, `door`, `dial`, `path`, `sweep`, `traveler`, `sentinel`, `cursor`, `verdict`) and
    suite names; still tests named as simulator-only. The edit is made on a copy of `git show HEAD:README.md`, stored
    with `git hash-object -w` and staged with `git update-index --cacheinfo`; the same edit goes into the working tree,
    and foreign hunks stay unstaged;
  - `docs/automatedtesting.md`: the R03-G20-04 entry (commands, adoption, RECORD rule, probe phases, export route, CI
    group) and "Last updated";
  - Expected: exit 0. Docs commit; push.
  - Check: `docs` (row 36): `python3 scripts/validate_docs.py`. — Verified 2026-12-26: README row and testing entry
    written with the counts of the logs; `docs` is recorded with the next document commit; the group seconds are added
    with T-034.
- [X] T-R03G2004-042 (lead) The script tests alone, one after the other. No other build, run-check, tick, ledger write
  or agent write runs meanwhile, in this or another gate. Each takes `--timeout 900`. Expected: OK three times (557,
  508 and 356 tests at R04-F03).
  - Check: `script-tests-a` (row 37): `python3 scripts/test_scripts.py -k '__main__.[A-L]*'`.
  - Check: `script-tests-b` (row 38): `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'`.
  - Check: `script-tests-c` (row 39): `python3 scripts/test_scripts.py -k 'tool_tests_*'`. — Verified 2026-12-27: `script-tests-a`, `-b` and `-c` exit 0 at 3e606d687 with nothing beside them: 557, 508 and 356 tests, OK.
- [X] T-R03G2004-043 (lead) The CI read. Work never waits for it: when the pushed head's run is not finished, the tick
  says that the read is deferred by the owner ruling of 2026-12-26 and gives the run id and the state seen. A real
  failure is fixed; a runner-capacity cancel is rerun with `gh run rerun --failed`.
  - Check: `ci-read` (row 40): `gh run list --workflow ci.yml --branch main --limit 3`. — Verified 2026-12-27: CI read deferred by the owner's ruling of 2026-12-26: the commits of this gate are not pushed yet; the last ci run of main, 52036946061, is still pending and does not hold them. Failures will be fixed when a run is read.
- [X] T-R03G2004-044 (lead) Reconcile the documents with the code:
  - spec, plan, research, data model, contracts and quickstart name what was built; the measured values of research
    §Measurements are filled from the records; deviations are dated amendments below; "proposed" is dropped where a
    thing exists;
  - the carry-forward to X-R03-G20 is written down: scene digests and stills on iOS 26.5, `stills/ios26`, the
    comparison within 2/255;
  - the look items for R03-G20-05 stay named (plan §Pre-mortem: far-tick translucency, interpolation, door pulse).
  - Expected: `docs-r2` (the argv of row 36) exits 0 when a document changed. — Verified 2026-12-26: eight documents
    reconciled (A30 … A47) in bb6374af0; the cx-hold scene and the debug-only pins found there follow in the next
    commit.
- [X] T-R03G2004-045 (lead) Run `/speckit-converge`, then `/speckit-implement` for what it appended, each through its
  skill, until converge appends nothing. A task that changes `TL/Scene` or `TL/SceneTests` repeats `host-scene-rN` and
  `pin-set-rN`; one that changes a file compiled by row 22 repeats the export run (`sim-27-rN`), and the stills if the
  drawing changed; one that changes a VisualCore file makes T-010 due: the host suite of
  the file, the API baseline and the seven reference steps in two chunks. — Verified 2026-12-27: rounds 1 and 2 were implemented through the skills; round 3 by an independent reviewer appended nothing.
- [X] T-R03G2004-046 (lead) The close: no pin is "RECORD" (the last `pin-set` record is newer than the last scene edit);
  every planned row has an exit-0 record; the seven tasks not due are closed with their words; no argv names a physical
  destination. Row 35 runs after the last edit; `catalog` runs last, after any `planning_index.py build`. Then `seal`,
  `record --result pass`, the README row "R03-G20-04 pass" with its date (as a blob, T-041), push, and
  `migration_ledger.py next`.
  - Check: `tl-core-unchanged-r2` (row 35): `git diff --exit-code --stat f622e65c3 --
    Packages/ExperiencesRound03/TimeLockLabyrinth/Core Packages/ExperiencesRound03/TimeLockLabyrinth/CoreTests`.
  - Check: `catalog` (row 42): `python3 scripts/build_catalog.py --check`. — Verified 2026-12-27: tl-core-unchanged-r2, catalog exit=0 (catalog last); 38 passing, 1 failed attempts; record R03-G20-04 pass; README row "R03-G20-04 pass (2026-12-27)" staged as a blob; no physical destination in the gate's argvs; the last pin ran after the last test edit.

## Dependencies

- T-001 → T-002 → T-003 → T-004 → agents B … E.
- T-002 → T-011. Probe: T-011 and T-012 → T-013 → T-028. T-013 must equal the model before T-031.
- Agent B, two files, in this order: T-016 → T-017 → T-019 → T-021 → T-026 → T-027. Agent C, two files: T-014 → T-015 →
  T-018 → T-020 → T-022 → T-023 → T-024 → T-025. The chains run in parallel; `[P]` means parallel to the other agents,
  never to the same agent's tasks.
- T-013, T-025, T-027 and T-028 → T-031 → T-032 → T-033 → T-034.
- T-029 and T-030 are drafted from T-004 on; both with T-034 → T-035 → T-036 → T-037.
- T-037 → T-038 → T-039 → T-041 → T-042 → T-043 → T-044 → T-045 → T-046.
- Stories: US1 has no story before it. US2 and US3 need US1's parts. US4 needs US1's parts and US2's rows. US5 needs
  the snapshot of US4.

## Parallel example

1. After T-004: agents B (types, compiler, cache), C (fixtures, tests), D (probe) and E (drawing, still tests) draft at
the same time, each in its own files, while the lead does the adoption check (T-011).
2. After T-013: agent D drafts phase 2 while B and C finish.
3. Four agents (the limit is ten); one more would need a second writer in a file. Every `swift test`, mirror, simulator
run and script-test run is alone.

## Implementation strategy

- **MVP:** Phases 1, 2 and US1: every pattern set becomes a scene whose shapes follow the run.
- **Increments:** US2 (budgets), US3 (closure), US4 (records, digests, cache, refusals), then the host pins and the CI
  move, then US5's stills, then the evidence.
- The gate closes only with all five stories.

## Coverage

| Requirement | Tasks |
|---|---|
| FR-R03G2004-001 pure compiler and snapshot | T-003, T-015, T-016, T-026, T-031 |
| FR-R03G2004-002 fixed layout | T-015, T-017 |
| FR-R03G2004-003 ground, route, corridors, sweeps | T-015, T-017, T-027 |
| FR-R03G2004-004 doors and dials | T-015, T-017 |
| FR-R03G2004-005 path through the shared beads | T-011, T-015, T-017, T-024 |
| FR-R03G2004-006 traveler and sentinels | T-015, T-017 |
| FR-R03G2004-007 cursor, verdict, records | T-011, T-015, T-017, T-022, T-026 |
| FR-R03G2004-008 detail rows, budget, step-down | T-013, T-018, T-019 |
| FR-R03G2004-009 closed parts, counts | T-012, T-013, T-020, T-021 |
| FR-R03G2004-010 cache, step rule, probe | T-012, T-023, T-025, T-027, T-028, T-033 |
| FR-R03G2004-011 digest, replay, GPU ownership, failure | T-023, T-025, T-026, T-029, T-030, T-032, T-036 |
| FR-R03G2004-012 refusals, reasons that cannot fire | T-018, T-024, T-026 |

| Success criterion | Tasks |
|---|---|
| SC-R03G2004-001 800 and 2,930 scenes with the model's counts | T-014, T-015, T-020, T-031, T-033 |
| SC-R03G2004-002 budgets, no step-down, rows shrink | T-018, T-019, T-031 |
| SC-R03G2004-003 every part closed | T-020, T-021, T-031 |
| SC-R03G2004-004 records equal the rules | T-022, T-026, T-031 |
| SC-R03G2004-005 pins, replay, step check, keys | T-023, T-025, T-027, T-032, T-033, T-036 |
| SC-R03G2004-006 five stills with coverage and SHA-256 | T-029, T-030, T-036, T-037 |
| SC-R03G2004-007 refusals, fingerprint, counterexamples, Pendulum Timeglass's pins | T-022, T-024, T-029, T-031; T-011, T-034 |
| SC-R03G2004-008 compile time, CI group, simulator | T-025, T-034, T-036, T-039 |

| Acceptance scenario | Tasks |
|---|---|
| US1 1, 2, 3 | T-015; T-015; T-015, T-023 |
| US2 1, 2, 3 | T-018 |
| US3 1, 2 | T-020 |
| US4 1, 2, 3 | T-023, T-025, T-032, T-036; T-022, T-029; T-022 |
| US5 1, 2 | T-029, T-036, T-037; T-029 |

| Edge case or counterexample | Task |
|---|---|
| One gate, one sentinel; the least scene tl-010 | T-015, T-020 |
| Traveler waits before a closed door (counterexample 1) | T-015, T-020, T-024 |
| Traveler stays on the exit | T-015, T-022 |
| Locked gate, cube hub | T-015, T-024 |
| Contact by swap (counterexample 2) | T-020, T-024 |
| Contact during the hold (counterexample 3) | T-024 |
| Contact after the hold, `r03-g20-cx-after` | T-015 |
| Certified-impossible level | T-022 |
| Longest run, `r03-g20-wide` | T-020, T-023 |
| A tick past the judgement | T-015 |
| Not a board; a tick outside the run | T-024 |
| Memory warning, lost context, GL failure | T-029, T-030 |

Impossible states (spec §Impossible states) are asserted by `everyCurriculumLevelCompiles`, the shape tests of T-015,
`recordsEqualTheRun`, `everySceneFitsItsTier`, `everyPartIsClosed`, `refusals` and `digestsArePinned`. The rows of spec
§Reasons that cannot fire name their tests; those are T-015 (shape builders, `.mesh`), T-018 (`.budget`, `Mesh.merged`,
plan and budget table), T-020 (closure), T-023 (eviction, `cacheFailure`) and T-011 (`MeshBeadsTests.refusals`,
R03-G21-04's).

| Run-check rows of the plan | Task |
|---|---|
| 1, 2, 3 | T-001 |
| 4 | T-011 |
| 13 | T-013 |
| 14, 15 | T-031 |
| 16, 17, 18 | T-032 |
| 19 | T-033 |
| 20 | T-035 |
| 21, 22 | T-036 |
| 23, 24, 41 | T-037 |
| 25 | T-038 |
| 26, 27 | T-039 |
| 28, 29, 30, 31 (conditional 43) | T-034 |
| 35, 42 | T-046 |
| 36 | T-041 |
| 37, 38, 39 | T-042 |
| 40 | T-043 |
| 5 … 12, 32, 33, 34 | not used (the lift's; R03-G21-04) |
| Total | 31 |

## Analyze amendments (2026-12-26)

Made by `/speckit-analyze` (findings N1 … N29 in the analyze report); no box was ticked. They replace the seventeen
points for analyze: A1 … A17 answer P1 … P17 in order, A18 … A29 are new. Facts were read at HEAD `e7816844f`; the two
models print their digests unchanged.

- A1 (P1, `host-shared`): the filter names three suites everywhere, `MeshBeadsTests|SpokeLayoutTests|MeshDialMarkTests`:
  11 tests in 2 suites (the four dial-mark tests are free functions), as `R03-G21-04.host-shared-r2` ran them.
- A2 (P2, pointer): settled by R03-G21-04, which forwards Pendulum Timeglass's pointer to `SpokeLayout.point` in
  `0579eafa2` with the bead loops.
- A3 (P3, file lists): settled by the adoption. `SpokeLayout.swift` and the lift's three other files are R03-G21-04's;
  no file list of this gate names them as new.
- A4 (P4, manifest): plan §Order of work installs the manifest in the three steps of T-013, T-031 and T-035.
- A5 (P5, CI move): plan §Order of work measures and moves right after the scene commit and pushes both commits
  together.
- A6 (P6, reference regression): not due here; R03-G21-04 ran the seven steps after the lift.
- A7 (P7, group c): 397.6 s at `R03-G21-03.ci-mirror-c` less Time-Lock Labyrinth's about 36 s gives about 360 s; the
  350.2 s of `R03-G20-03.ci-mirror-c` already held Wavefront Weaver's scene suites. Spec Q1, §Lessons, plan row 29 and
  research D9 say so.
- A8 (P8, seams): contract §3 lists the internal seams with signatures. `pieceMeshes` and `rulesBoundParts` serve tests
  only, so they stand under `#if DEBUG || VISUALCORE_AUTOMATION`; the part builders are agent B's own.
- A9 (P9, probe lines): contract §5 freezes the formats. `rows_sum` is four lines; one `echo_stack` line for Time-Lock
  Labyrinth. The model prints all 343 lines (`probe.py`, `probe.txt`, SHA-256
  `fb8edeecc8257dc971519f678a7c51af354918adfe4bfb6596e3c9697b4b7d04`); T-013, T-033 and T-036 compare with them.
- A10 (P10, modules): plan §Technical Context puts `BatchPlanner`, `FamilyBudget` and `MeshCache` into
  `VisualCoreScenes`, `BodyContact` and `StableHash` into `VisualCoreMath`, `CurriculumText` into
  `VisualCoreSimulation`; `ShuttleStep` is no longer named, since the scene does not call it.
- A11 (P11, agents): agents draft only; plan §Order of work starts with the contract compile (T-003).
- A12 (P12, base): one base, `f622e65c3`, in rows 1, 3 and 35. Row 1 names the game, the two adopted files and the dial
  mark; Pendulum Timeglass's scene folder left it, since this gate's row must not follow another gate's edits.
- A13 (P13, R03-G19-05): settled; the commit its row 20 needs is R03-G21-04's `0579eafa2`. R03-G19-05's look checklist
  and plan already say that it takes the forwarding commit as its base; its lead writes the hash at its T-001.
- A14 (P14, 180 s allowance): no split now; T-036 says what is read and what a failure leads to.
- A15 (P15, group e): filters, lines and letters are re-read at T-034; f is taken (`ca378e829`), g is the next free one.
- A16 (P16, `prepush`): attested once in T-037, run plainly before every other push; plan row 41 says so.
- A17 (P17, pointer condition): `SpokeLayout.point` is used without a condition (contract §3).
- A18 (N18, core access): `TimeLockLabyrinthRun.normalized` and `run` are internal to the core. The scene passes the
  validated board to `readout`; plan §Architecture and T-017 say so.
- A19 (N19, sentinel offset): `LabyrinthTick` has cells, no offsets. The offset is the index of the cell in
  `level.corridor(j)` minus the amplitude, with no second shuttle walk (contract §3).
- A20 (N20, Pendulum Timeglass's pins): the clause of SC-007 is proven by `R03-G21-04.pt-unchanged` and on this gate's
  tree by `ci-mirror-e`.
- A21 (N21, largest scene): tl-087's target is the largest at rows 0 and 2; at rows 1 and 3 it is tl-098's target
  (11,407 and 7,761). Spec, contract and the fixtures table say so.
- A22 (N22, declarations): 60 public lines are written, 58 counted: `text` and `tier` occur twice; `tick` and `index` do
  not. Counted by the script on the compiled block.
- A23 (N23, contract against the installed file): contracts/beads.md gives the three messages, the clamps and the suite
  names as installed; its lift and branch sections are gone.
- A24 (N24, neighbours): the table of other gates and the install windows follow the commits made since tasks; W1 is not
  used.
- A25 (N25, drawing): contract §4 lists the internal names, `LabyrinthPartKey` included.
- A26 (N26, run time): `R03-G21-04.pt-unchanged` took 192.1 s against 104.8 s before; the estimates of T-031 and T-034
  say "alone". The rules at 432 s and 459 s are unchanged.
- A27 (N27, probe comparison): the log is compared sorted, since two tests print and iOS runs suites side by side.
- A28 (N28, checklists): the ticked items stay as they were evaluated; a dated note in each names the settled branch.
- A29 (N29, counts): 46 tasks (39 due, 7 not due), 31 run-checks and conditional row 43; row numbers keep their gaps.

## Reconcile amendments (2026-12-26)

Made at T-044 against the installed code (scene `87294cf0d`, experience `450442e97`, stills `c0f022336`, CI move
`5063511ad`) and the 17 run-check records present, all exit 0. No box and no Verified line was changed. Ids continue the
analyze amendments.

- A30 (shared beads, wider use): not only the path calls `Mesh.beads`; the route tiles, the rails and badges, the sweeps
  and the sentinels do too, with `.badge` and `.cube` beads. Shapes and counts are the planned ones (343 probe lines
  equal to the model). Spec clarification 6, research D2 and both contracts say so; the spec's "a third game lifts the
  sweep" is gone, since the sweep needs no lift.
- A31 (level-only meshes): `LabyrinthSceneCache` keeps them in a table keyed by the detail row, read by key only;
  research D6 and data model §4 said "fixed array".
- A32 (internal names): contract §3 and data model §2 add `LabyrinthVerdict`, `LabyrinthSceneRecords`,
  `LabyrinthLevelMeshes`, `boundLevel`, `partCapacity` and `closingLines`. The frozen names of T-004 are as installed.
- A33 (probe list): `probeListsEveryPromisedField` also compares the SHA-256 of all 343 lines with `probe.txt`'s. A
  fifth shared walk, `fixtureRows` (5 fixture scenes on 4 rows), is named. The walks print plain `scene-tests` lines.
- A34 (still lines): the still suite also prints `PROBE still-coverage`; spec, contract §6 and data model §5 name it.
- A35 (order of work): the CI move was committed after the experience and the stills, not before them, and five seconds
  before `ci-mirror-e` started, not after its result. At the reconcile the tracked `origin/main` held none of the four
  commits, so group c has not run the scene suites in CI. T-034's limits still apply to the mirrors before the push.
  Plan §Order of work says so.
- A36 (CI lines): group c :316, group e :335, group f :339 of `ci.yml` (group e was :333, f :337 at analyze). Spec
  §Lessons and research D9 say so. Group times: e 290 s, c 455 s, then 315 s without the two games of the new group g.
- A37 (measurements): research §Measurements holds exit codes, times, test counts, the five digests, the five stills and
  the walk times; plan §Summary and §Host SwiftPM commands replace their estimates by them. `type-check-scan` and
  `compile-time` have not run: their values stay "after" the check.
- A38 (test times): in the full runs all 34 scene tests report 69 … 101 s on the host and 78 … 94 s on iOS 27.2, because
  they wait for the shared walks. Recorded, not shortened. The rule "under 30 s on its own" was not measured per test.
- A39 (compile time in debug): the printed `scene-compile-ms` of the full runs (887.8 … 4,106.4) are taken beside the
  walks and are no reading of SC-008.
- A40 (source lines): `24d68d8d8` (R04-F04) moved the functions of `MeshPlacement.swift` by three lines; Pendulum
  Timeglass's targets and pointer moved too. Spec, research D1 and plan O6 give the current lines.
- A41 (installed): "proposed", "proposal" and "not yet built" are dropped in the spec, data model and contract §3, §4
  and §6; 58 + 11 public declarations are confirmed (`documented-decls`, 292, 0 undocumented).
- A42 (carried forward to X-R03-G20): the scene suites on iOS 26.5 with the five pinned digests unchanged; the still
  suite on iOS 26.5; five PNGs and `SHA256SUMS` in `docs/apps/time-lock-labyrinth/stills/ios26`; the comparison of the
  two runtimes within 2/255 (`compare_stills.py --dir docs/apps/time-lock-labyrinth/stills`). Plan §Run-checks holds
  the list.
- A43 (carried forward to R03-G20-05): the look items are far-tick translucency (the ghost echoes of ticks far from the
  shown one), the interpolation between ticks, and the door pulse, with emission (plan §Pre-mortem).
- A44 (T-037's wording): its Verified line speaks of glyphs "on the dials". The dials carry sectors and a hub; the
  glyphs are on the rail badges, the sweeps and the sentinels' tags. The line is left as written.
- A45 (`prepush`): T-037 lists the check; no `R03-G20-04.prepush` record exists yet, since nothing was pushed after the
  stills. It is due at that push and before T-046 counts the records.
- A46 (without a test): the edge case names two certified-impossible fixtures; the scene tests compile `r03-g20-cx-swap`
  only. `r03-g20-cx-hold` has no scene test here.
- A47 (`docs`): T-041 is ticked, and its `docs` record is still to come, as its Verified line says.

- A48 (2026-12-27, convergence; supersedes A46): `cxHold()` has its scene test, its pinned fingerprint and its expected
  records (T-R03G2004-047).
- A49 (2026-12-27, FR-R03G2004-011, SC-R03G2004-005): the five pins and the equality of host and iOS 27.2 are values of
  the debug build. The optimiser changes last bits, so the digest test compares only in debug builds.
- A50 (2026-12-27, spec clarification 2): the gap of 0.02 between exit ring and tile is that of the nominal radii. The
  ring is a polygon and the tile's corners stand at 45°, so the least radial gap is 0.0152 at row 1 (18 segments) and
  0.0057 at row 2 (12 segments). The shapes stay apart on every row; no geometry changes.

- A51 (2026-12-27, supersedes A45): the push after the stills (c0f022336) happened on 2026-12-26 without a `prepush`
  record of this gate. That push is not attested; the record is made before the next one.

## Phase 11: Convergence

Round 1 (2026-12-27, an independent reader; code against spec, plan, tasks and constitution): no gap in shipped code;
seven low gaps in tests, evidence and documents.

- [X] T-R03G2004-047 (lead) Pin the fingerprint of the rebuilt level `r03-g20-cx-hold`, compare its records with the
  expected ones, and correct the comments ("five" literal levels; cell 0 is front left, row 0 is the front row), per
  spec §Edge Cases and §Lessons (partial). — Verified 2026-12-27: the sixth literal level is pinned and its records are
  compared (32cb0603b); comments corrected.
- [X] T-R03G2004-048 (lead) Repeat the host scene suite and record `pin-set-r2` after that edit, per the RECORD rule and
  T-R03G2004-046 (partial).
  - Check: `host-scene-r3` (argv of `host-scene`). Check: `pin-set-r2` (argv of `pin-set`). — Verified 2026-12-27:
    `host-scene-r4` exit 0, 37 tests in 3 suites (`host-scene-r3` ran twice at once by mistake and is not cited);
    `pin-set-r2` exit 0.
- [X] T-R03G2004-049 (lead) Repeat the scene tests on iOS 27.2 from the next export, per SC-R03G2004-005 (partial).
  - Check: `sim-27-r2` (argv of `sim-27` with the new export and result name). — Verified 2026-12-27: `sim-27-r2` exit 0
    on iOS 27.2 from the export of 2521e66eb: 37 + 3 tests, digests as on the host.
- [X] T-R03G2004-050 (lead) Documents: the pins and the platform equality are debug-build values (FR-011); the gap
  between exit ring and tile is nominal, with the per-row values; the lines of `research.md`, `quickstart.md`, `spec.md`
  §Status and A46 that the later runs overtook; then record `docs`, per FR-R03G2004-011 and T-R03G2004-044
  (contradicts). — Verified 2026-12-27: amendments A48 … A50 and the measured lines stand; `docs` and `docs-r2` exit 0.

## Phase 12: Convergence

Round 2 (2026-12-27, an independent reader): no gap in shipped code; one low gap in evidence.

- [X] T-R03G2004-051 (lead) Record `prepush` (plan row 41) before the next push and say in an amendment that the push
  after the stills was not attested, per T-R03G2004-037 (missing). — Verified 2026-12-27: `prepush` exit 0 over 127 outgoing commits, 0 findings; amendment A51.
