# Tasks: R03-G22-06 — Moire Observatory: Touch and spatial interaction

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/interaction.md](contracts/interaction.md), [quickstart.md](quickstart.md),
[checklists/interaction.md](checklists/interaction.md) (40 of 40; its corrections F1 … F14 are in the documents and bind
here)

**Date**: 2026-12-27

**Corrected at tasks, 2026-12-27**: the seven faults found while drafting (K1 … K7) are settled in the documents. The
list stands at the end of plan.md.

**Corrected at analyze, 2026-12-27**: A1 … A11, at the end of plan.md. The largest: no pacer of this game's own; the
shared `BlendPacer` comes with the VisualCore window of R03-G23-06.

**Format**: `- [ ] T-R03G2206-NNN [P?] [USn?] (owner) title`, then Files, Work, Expected, Check, Requirements and
Depends on. `[P]` runs beside the other owners' open tasks, because it writes other files; `[USn]` names the user story
of spec.md; the owner is the lead or one agent A … J. `T-0NN` is short for `T-R03G2206-0NN`; FR-0NN and SC-0NN are short
for FR-R03G2206-0NN and SC-R03G2206-0NN. Ids are three plain digits, never with a letter behind them. There are 64
tasks.

**No device and no owner tasks.** Touch latency, feel, VoiceOver and hardware keyboards on D1 → D2 → D3 belong to the
device campaign after ImplementationLock-100 (`guard-device`; D3 is never updated from iPadOS 26.5). No argv here names
a physical destination, and no simulator figure is a device figure.

**State at tasks time** (HEAD `ec3d60a4b`, read, not measured by a run-check of this gate):
- The shared pieces are in HEAD: `Pickable.coded`, `TwistInputSettings`, `endForCommand()` (`40a437737`);
  `SceneAnnouncements.finished` (`ba0c2c24f`); `PuzzleSlotStrip` with `PuzzleSlot.symbols` (`23e16e274`). Their three
  gates are still pending. **Not in HEAD: `BlendPacer`** (§Windows).
- `MoireObservatoryCoreTests` holds 175 tests, `MoireObservatorySceneTests` 67, `MoireObservatoryExperienceTests` 23.
  The game has 515 public declarations, 0 undocumented. Its sources did not change since the plan's commit `c894fc568`.
- `ci.yml` still has group g with `PhaseGarden|MoireObservatory`, and h is the last group. Phase Garden's suites of
  R03-G21-06 are in HEAD, so the next push already runs them in g; T-004 should not wait.

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G22-06 --name <name> [--timeout <s>] --
  <argv>`. The names are the rows of plan.md §Run-checks. Each task writes its argv out in full, each row belongs to
  exactly one task, and no name is shortened anywhere.
  - Argument lists only: no shell wrapper, pipe, redirection or inline script. Relative paths only. A new name for every
    run.
  - Every check takes `--timeout 540` before the `--`, except the three script-test runs (`--timeout 900`).
  - Quotes are for the shell. The `|` in a quoted `--filter` value is alternation inside one argument.
  - A rerun takes the next free `-rN`, for a simulator test row also in `--result-name`. Pin reruns take
    `interaction-host-4` and up. A failed record stays.
- **Environment switches.** A row that needs one names it. Two rows do, each for itself alone, and the variable is
  cleared afterwards. A switch is never part of an argv.

  | Row | Switch | Removed before the run |
  |---|---|---|
  | `sim-27-look` | `TEST_RUNNER_VC_WRITE_LOOK=<scratch>/look` | `<scratch>/look` |
  | `sim-27` | `TEST_RUNNER_VC_WRITE_STILLS=<export>/docs/apps/moire-observatory/stills-input/ios27` | that folder of the export |

  Without the removal an export of a commit that already holds the stills would be compared with its own committed copy.
- **Exit 0 is not enough.** A filter or an `--only-testing` name that matches nothing also exits 0. The tick of every
  test row quotes each line `Test run with <n> tests`; the number must be above 0. A smaller number than the one named
  here fails the row; a test added or dropped later changes the number here first. The type-check scan exits 0 with
  warnings too: its tick quotes the number of new object files, which must be above 0, and of "took … to type-check"
  lines that name a file of this gate, which must be 0.
- **Ticks:** a box is ticked only after `exit=0` was read in the run-check record, never chained after an unread run.
  The tick names the date, the checks and every count as the log prints it. An agent's report is never evidence.
  `scripts/tick_task.py` commits the whole tree, so ticks go into the commit of their step by hand. One row must fail:
  `core-reading-old`, exit 1.
- **No assertion on wall-clock time.** Times are read from the logs and compared by the lead.
- **CPU budget of the new host suites: 60 seconds** of user and system time for the three together, by row
  `cpu-new-suites`, which runs them alone and already built. The figure is a limit that was set, not a measurement.
  Above it a test looks at fewer levels where the documents do not ask for all; no criterion is cut.
- **Alone, always:** every build, every test run, the models, both mirrors, every simulator run and every script-test
  run.
- **`<base>`** is HEAD at T-001, written out as a hash in every argv. One value serves the gate.
- **`<export>`** is this gate's own `git archive HEAD` folder (`vc-export-g2206`), outside the Documents folder, with
  the built ANGLE frameworks cloned into it. It is written as a relative path; the real path stands only in the attested
  argv. Another gate's folder is never removed. Every simulator run of this gate starts from it on iOS 27.2; iOS 26.5
  belongs to X-R03-G22.
- **`<scratch>`** is a folder outside the repository for drafts, briefs and the look pictures.
- **Paths:** `MO/` is `Packages/ExperiencesRound03/MoireObservatory/` in the ownership table; the tasks write paths in
  full.
- **Order:** tests are drafted before the code they prove, from the contracts, never from the code. A Swift target
  compiles only as a whole, so the host drafts of US1 … US5 are installed together (T-046) and the iOS drafts together
  (T-049); each story's tests are named in its phase and are read there.

### Ownership (one writer per file)

| Owner | Files | Tasks |
|---|---|---|
| Lead | `Packages/ExperiencesRound03/Package.swift`; `docs/apps/moire-observatory/stills-input/ios27/`; `README.md`, `docs/automatedtesting.md`; `.github/workflows/ci.yml`; the literals of pin and shader digests; this spec directory | T-001 … T-005, T-007, T-022, T-025, T-046 … T-064 |
| Agent A | `MO/Scene/MoireObservatoryPicking.swift` | T-011 |
| Agent B | `MO/Scene/MoireObservatoryInteraction.swift` | T-012, T-014, T-017, T-028, T-034, T-039 |
| Agent C | `MO/Scene/MoireObservatoryInputMap.swift` | T-009, T-016, T-027, T-033, T-038 |
| Agent D | `MO/SceneTests/MoireObservatoryInteractionTests.swift`, `MO/SceneTests/Fixtures/interaction-transcripts.json` | T-008, T-010, T-013, T-015, T-026, T-032, T-037 |
| Agent E | `MO/SceneTests/MoireObservatoryPacingTests.swift`, `MO/Scene/MoirePicture.swift` | T-040, T-041 |
| Agent F | `MO/SceneTests/MoireObservatoryHighlightTwinTests.swift`, `MO/Scene/MoireShading.swift`, `MO/Scene/MoirePartCodes.swift` | T-023, T-024 |
| Agent G | `MO/Experience/MoireObservatoryShaders.swift`, `MO/Experience/MoireObservatoryLitDrawing.swift`, `MO/Experience/MoireObservatoryGeometryDrawing.swift` | T-030, T-043 |
| Agent H | `MO/ExperienceTests/MoireObservatoryInputTests.swift`, `MO/Experience/MoireObservatoryDialStrip.swift`, `MO/Experience/MoireObservatoryInputView.swift` | T-018, T-019, T-031, T-035, T-036, T-042 |
| Agent I | `MO/ExperienceTests/MoireObservatoryHighlightParityTests.swift`, `MO/ExperienceTests/MoireObservatoryPacingFlashTests.swift`, `MO/ExperienceTests/MoireObservatoryLookPictureTests.swift` | T-006, T-029, T-044, T-045 |
| Agent J | `MO/CoreTests/MoireObservatorySkyTests.swift`, `MO/Core/MoireObservatorySky.swift` | T-020, T-021 |

- Ten agents, the most allowed at once. They draft in `<scratch>`, hand each file over separately, and never build, run
  tests, tick, commit or push. After the install the file is the lead's.
- **Other gates write some of these files too:** `Package.swift`, `README.md`, `docs/automatedtesting.md` and `ci.yml`
  are read again before each edit, and only this gate's hunks are staged. Any of them may hold uncommitted hunks of
  another gate. `README.md` is staged only as a blob of HEAD's text plus this gate's hunk, never with `git add` or `git
  commit -a`.
- **Existing test files are not edited**, except `MoireObservatorySkyTests.swift` (T-020), which holds no pinned digest.
  So the pin lines cannot move.
- **Rules for every file:** Swift 6 strict concurrency; `///` docs with range, cost and determinism; plain `catch`
  around typed throws; loops instead of nested literals in tests; no clock, random source, absolute path, e-mail- or
  UUID-shaped literal; GL and UIKit code in `#if os(iOS)`; test seams inside `#if DEBUG || VISUALCORE_AUTOMATION`; the
  game's GLSL redefines no `vc_` function. The new suites use Swift Testing like the game's others, each named like its
  file; the GL and view suites are `@MainActor` and `.serialized`.

### Windows

- **This gate has no VisualCore window**: no change below `Packages/VisualCore` or `Packages/VisualCoreRendering`, no
  API update and no reference regression. T-060 proves it.
- **Free now:** T-001 … T-007, the reading in the Core (T-020 … T-022), the highlight in the CPU twin (T-023 … T-025)
  and every draft but those of the next point.
- **The window commit.** T-040 … T-044 use `BlendPacer` or `BlendPaint` and start when the commit of the VisualCore
  window of R03-G23-06 is in HEAD; T-046 and all that follows it wait with them. The lead then reads `BlendPacer.swift`
  against contracts/interaction.md §Picture and pacing, and reads that `BlendPacerTests` hold: the first picture, the
  newest wish, a blend that no wish, picture or length breaks off, length 0 in the middle of a blend, a falling index
  once and repeatedly, and equal gaps. A rule that is missing there gets a test in T-040, and the counts here grow.
- **No install waits for a sibling's record.** The commits of §State are in HEAD. If R03-G17-06, R03-G18-06 or
  R03-G19-06 still changes an adopted piece, the lead reads that commit, and the rows that use the piece run again on
  the new HEAD. Only the record of this gate comes after theirs (T-064).
- Before each install `pgrep -fl 'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing and `git status
  --short Packages .github` shows no foreign file. Nothing is edited while a run compiles the working tree.
- **Commits:** by the lead, explicit paths, no trailers; the subject of every commit that holds
  code begins with `R03-G22-06` (`vc-untouched` reads that). Each push follows a `python3
  scripts/prepush_scan.py` whose result was read. **The commit of T-049 holds iOS files and is not pushed before
  `sim-build-27` exited 0** (T-050). A push takes every earlier commit along, so no gate pushes in between.

### RECORD rule

- `pinnedInteractionDigest` starts as "RECORD". While it does, the test prints `PROBE mo-interaction-digest <hex>` and
  passes. Two exit-0 runs on one tree must print the same value, and in both the action lists replayed by the Core, the
  model that knows no controller, must give the same fingerprints. Then the lead writes it, and a third run asserts it.
  The fixture's `fingerprint` and `digest` fields follow the same rule.
- No commit holds the literal "RECORD" in a source or fixture file; the starter fixture has no `digest` (T-005).
- The digest covers actions, not meshes, so it holds in every build type. A later change of a transcript, the controller
  or the rules' use resets it and repeats the three runs and `sim-27`.
- Existing pins are never edited: the look digest, the scene and records digests on the pin lines, and the five sums of
  `docs/apps/moire-observatory/stills-lit/ios27/SHA256SUMS`. If one moves, the change is wrong, not the pin.

### Fixtures (deterministic)

Read again from the stored curriculum at tasks time. They are the expected side of `levelFactsMatchTheFixture`, not
evidence. A dial is written `turn k` or `shift k` for layer k, a setting as rotation/offset per layer.

| Level | Sky; periods | Start | Locked | Budget | Allowed strays | Target setting | Stored moves | Used for |
|---|---|---|---|---|---|---|---|---|
| mo-001 | 5 × 6; 3, 4 | 5/1,0/0 | none | 4 | 0 | 4/1,0/0 | turn 0 = 4 | transcripts, picks, refusals, stills, flash cases 1, 2 and 5 |
| mo-015 | 4 × 4; 3, 4 | 0/0,5/0 | none | 5 | 0 | 0/0,6/3 | turn 1 = 6, shift 1 = 3 | flash cases 6 and 8 |
| mo-016 | 4 × 4; 3, 3 | 3/0,4/1 | none | 5 | 0 | 4/1,4/1 | turn 0 = 4, shift 0 = 1 | flash case 3 |
| mo-021 | 5 × 7; 3, 3, 4 | 7/1,0/0,3/2 | none | 6 | 0 | 0/0,0/0,4/2 | turn 0 = 0, shift 0 = 0, turn 2 = 4 | transcripts, flash case 5 |
| mo-026 | 5 × 6; 3, 4, 4 | 0/0,1/0,2/1 | none | 5 | 0 | 0/0,2/0,2/0 | turn 1 = 2, shift 2 = 0 | flash case 7 |
| mo-041 | 8 × 8; 4, 4, 3 | 1/2,3/3,7/1 | layer 1 | 7 | 0 | 0/1,3/3,0/2 | turn 0 = 0, shift 0 = 1, turn 2 = 0, shift 2 = 2 | transcripts, lock, camera, picks, stills |
| mo-081 | 12 × 10; 4, 3, 3, 5 | 7/2,3/0,3/0,7/3 | layer 3 | 8 | 0 | 6/1,4/2,4/2,7/3 | turn 0 = 6, shift 0 = 1, turn 1 = 4, shift 1 = 2, turn 2 = 4, shift 2 = 2 | transcripts, picks, fallback camera, stills |
| mo-082 | 10 × 12; 3, 3, 6, 4 | 7/2,7/2,1/1,3/0 | layer 3 | 8 | 4 | 0/0,0/0,0/0,3/0 | turn 0 = 0, shift 0 = 0, turn 1 = 0, shift 1 = 0, turn 2 = 0, shift 2 = 0 | flash case 4, blind look |

The three worst orders of `orders-model`; pictures in the order they are taken, the first at rest:

| Flash case | Level | Pictures | Swings, moving / cuts [M] |
|---|---|---|---|
| 6 | mo-015 | 4/0,5/0; the edit shift 1 = 3 as a blend; then restart, undo, restart, undo, restart | 5 / 4 |
| 7 | mo-026 | 5/0,1/0,2/3; the edit shift 2 = 0 as a blend; then restart, undo, restart, undo, restart | 5 / 4 |
| 8 | mo-015 | 4/0,5/0; 4/0,5/3 with turn 1 lit; the start unlit; 4/0,5/3 with turn 1 lit; the same with shift 1 lit; the start unlit; 4/0,5/3 with turn 1 lit | 4 / 3 |

- **From `MoireObservatorySceneFixtures.swift`** of the same test target: `r03-g22-cx-parity` (impossible),
  `r03-g22-cx-forbidden` (its setting 2/1,6/1 lights the forbidden point (0, 1)), `r03-g22-fx-small` (2/1,4/1,2/1 lights
  the forbidden point (6, 5)), `r03-g22-wide` (12 × 12 points, four layers) and `r03-g22-full`. The file is not edited.
- **Transcripts:** `Fixtures/interaction-transcripts.json`, version 1, viewport 390 × 844, synthetic timestamps, 61
  transcripts (data-model.md §Fixture). A step names a part, never a pixel. Witnesses, refusals and camera cases are
  built in the tests.
- **Seeds.** Random orders come from a small generator written in the test with the fixed seeds 2206 (walks of the
  pacer) and 1 (the walk of flash case 2). No test uses the system's random source.
- **End-to-end scenario:** each transcript runs events → controller → `MoireObservatoryPlay` → fingerprint and
  `MoireObservatoryReplay` digest, on the host and on the iOS 27.2 simulator.

### Lessons carried (applied up front)

- **Search the worst order, not only the worst state** (R03-G19-06). Wishes that replace each other and settings a
  player made belong into the flash model and into the simulator cases (K1).
- **A row that compares stills first removes the drawn folder** and sets the still switch for that row alone (K3).
- **The blind look is a task of its own, before any still** (K4). A picture that everybody knows proves nothing.
- The output of a selecting command must carry the new selection: it is made after the command, not in one expression.
- `endForCommand()` comes first, and a test lifts the finger afterwards. It leaves a press on empty space alone, so the
  controller's own flag is needed (F2).
- An unknown element id is refused before the touch is ended.
- `LitPartDrawing.draw` does not draw a class that is missing in the order: class 10 must stand in `drawOrder`.
- Cap, twin and margin are read without the glow; its knee adds up to 0.0142.
- Pixels of two frames are never compared to find a change of the picture, because the beat moves. The cuts and blends
  the drawing took are compared instead.
- The older still suites write into the folder of the still switch, so every simulator row but `sim-27` runs with it
  unset.
- A host build does not compile what stands in `#if os(iOS)`; only `sim-build-27` does. VisualCoreUI does not compile
  for the Mac, so the host sees `MoireRowButton`, never `PuzzleSlot`.
- The slow-expression scan reports only what it compiles again: this game's build folders are removed first.
- A test that compares a default argument with the same argument written out cannot fail.
- `compare_stills.py` skips a missing `SHA256SUMS` silently: the line that names the checked sums is required.

## Phase 1: Setup

- [X] T-R03G2206-001 (lead) Baselines, before any edit.
  - Files: none.
  - Work: write HEAD down as `<base>`; it must contain `23e16e274`. Read `git log --oneline c894fc568..HEAD` over the
    paths of row `baseline`, over the manifest and over `ci.yml`, and name what moved.
  - Expected: `baseline` prints nothing, and the log names no commit that touches the game's sources.
    `documented-decls-before` prints 515 declarations, 0 undocumented. If either differs, the plan is read again before
    any draft.
  - Check: `baseline`: `git diff --exit-code --stat <base> -- Packages/ExperiencesRound03/MoireObservatory
    docs/apps/moire-observatory`.
  - Check: `documented-decls-before`: `python3 scripts/check_public_api.py --packages
    Packages/ExperiencesRound03/MoireObservatory --baseline .build/r03g2206-mo-api-before.txt --update`.
  - Requirements: exit gates of spec.md.
  - Depends on: nothing. — Verified 2026-12-27: `<base>` 78e12cb30. `baseline` empty; since c894fc568 only the manifest moved, no source of the game; `documented-decls-before` 515, 0 undocumented.
- [ ] T-R03G2206-002 (lead) Freeze the names that cross two agents, compile the one that was never compiled, write the
  briefs.
  - Files: none.
  - Work: the frozen list is contracts/interaction.md with K1 … K7 and A1 … A11. **`pacedLength` was added after the
    type check of the contract**, so the lead compiles it first: in a scratch copy of `<base>` with the contract's
    stubs, `MoireObservatoryLitDrawing` gains the member with its real body, and one caller hands it to
    `BlendPacer.paint(at:wanted:length:next:)`, written as a stub from the contract of R03-G23-06; `xcodebuild` for the
    generic iOS simulator (K7). Then each brief names its files, its contract section, the research decisions, the
    fixtures table below and the tests of its tasks. A later change goes into the contract first.
  - Expected: the scratch build exits 0; the tick quotes its last line and says that it proves types only. The sentence
    of the contract that names the gap is replaced by the result. All ten agents may draft at once.
  - Check: none here.
  - Requirements: FR-001 … FR-012.
  - Depends on: T-001.
- [X] T-R03G2206-003 (lead) Repeat the planning models and the search for the worst orders.
  - Files: none.
  - Work: one row after the other, alone on the machine. `orders-model` reads what the pacer can take, not what is
    wished: the newest wish wins, so any order of taken pictures is the order of some player's wishes (research D1).
  - Expected: `orders-model`: 5, 5 and 4 swings with blends and 4, 4 and 3 as cuts, so 2 flashes each; it exits 1 above
    5 swings. `pacing-model`: no walk above 2 flashes at 16 frames, the worst mo-082 between shift 3 and turn 1.
    `frames-model`: 65, 516 and 0 overlapping pairs of ring boxes. `highlight-model`: rise at least 0.134 and 0.102,
    margin at least 0.078 and 0.054, ratio 2.30. All are predictions. If an order above 5 swings appears, `cutGap`
    grows in documents and settings before anything is installed.
  - Check: `pacing-model`: `python3 -B .autonomy/private/lead-scripts/g2206/pacing_model.py 2`.
  - Check: `orders-model`: `python3 -B .autonomy/private/lead-scripts/g2206/orders_model.py cases`.
  - Check: `frames-model`: `python3 -B .autonomy/private/lead-scripts/g2206/frames_model.py`.
  - Check: `highlight-model`: `python3 -B .autonomy/private/lead-scripts/g2206/highlight_model.py`.
  - Requirements: FR-007, FR-008, FR-010; SC-003, SC-006, SC-007.
  - Depends on: T-001. — Verified 2026-12-27: orders-model, pacing-model, frames-model and highlight-model exit 0; 5, 5 and 4 swings give 2 flashes; the figures are model predictions
- [X] T-R03G2206-004 (lead) Moire Observatory gets its own CI group.
  - Files: `.github/workflows/ci.yml`; `docs/automatedtesting.md`.
  - Work: read both files again first. By plan §CI groups: the entry `- group: i` with `filter: 'MoireObservatory'`
    directly after group h, with a comment that names this gate, the date and the 333 s; the filter of group g becomes
    `'PhaseGarden'`, and its comment says that Moire Observatory left. The testing document has no table of groups:
    its opening list (near line 18, "a new group g") and the entry on `round03-host-tests` (near line 76, "three parts",
    "four") get the new group in the same commit; dated entries further down stay. No script or script test names the
    groups (searched at analyze). If Phase Garden or another
    game took the letter i in the meantime, the plan's rule for that case holds, and plan and argv are corrected before
    the run.
  - Expected: exit 0, about 230 … 250 s before this gate's tests *(estimate)*; the time is written into the testing
    document. No other job names g or i. Commit, scan, push, before the first host test of this gate is pushed.
  - Check: `ci-mirror-i`: `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatory`.
  - Requirements: exit gates of spec.md.
  - Depends on: T-001. — Verified 2026-12-27: ci-mirror-i exit 0, 242 tests in 183 s before this gate's tests; group i holds Moire Observatory alone, no other job names g or i; the testing document names the groups and times
- [X] T-R03G2206-005 (lead) Manifest links and the starter fixture.
  - Files: `Packages/ExperiencesRound03/Package.swift`;
    `Packages/ExperiencesRound03/MoireObservatory/SceneTests/Fixtures/interaction-transcripts.json` (new; `{ "version":
    1, "transcripts": [] }`, no `digest`; agent D owns it afterwards).
  - Work: `MoireObservatoryExperience` and `MoireObservatoryExperienceTests` gain `VisualCoreUI` (package
    `VisualCoreRendering`, iOS only), as `PhaseGardenExperience` has it. `MoireObservatorySceneTests` gains `resources:
    [.copy("Fixtures")]`. Only this gate's hunk is staged. Commit.
  - Expected: the package builds with its tests; the staged diff changes these three targets only.
  - Check: `host-build`: `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests`.
  - Requirements: plan §Technical Context.
  - Depends on: T-001. — Verified 2026-12-27: `host-build` exit 0; the manifest diff touches the three named targets only.
- [ ] T-R03G2206-006 [P] (agent I) The test that prints the ten recorded shader texts.
  - Files: `Packages/ExperiencesRound03/MoireObservatory/ExperienceTests/MoireObservatoryHighlightParityTests.swift`
    (new).
  - Work: no log of R03-G22-05 holds digests of the shader texts, so they are printed once before the shaders are edited
    (K2). The suite starts with one test:
    - `baseSourcesHoldNoHighlight`: for each of the ten classes of `programOrder` the vertex and the fragment text
      through `ShaderSourcePins.digest`, as `PROBE shader-digest <class> <vertex> <fragment>`; neither text holds
      `u_highlight`. With an empty list of literals it only prints; with the ten pairs it compares them.
  - Expected: proven at T-007.
  - Check: none here.
  - Requirements: FR-007; SC-007.
  - Depends on: T-002.
- [ ] T-R03G2206-007 (lead) Print the digests of `<base>`'s shader texts.
  - Files: `Packages/ExperiencesRound03/MoireObservatory/ExperienceTests/MoireObservatoryHighlightParityTests.swift`.
  - Work: install and commit the test alone, export that commit, clone the ANGLE frameworks into the export, build. No
    shader source has changed since `<base>` (`git diff <base>` over `Experience/` is empty and quoted). Then the ten
    pairs are written into the test as literals; agent I goes on from that file. The commit is pushed after the build.
  - Expected: 1 test, ten `PROBE shader-digest` lines. All switches are unset.
  - Check: `sim-build-27-digests`: `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
    --scheme ExperiencesRound03-Package --destination sim-27.2 --action build-for-testing`.
  - Check: `sim-27-digests`: `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
    --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing
    MoireObservatoryExperienceTests/MoireObservatoryHighlightParityTests --result-name r03g2206-sim-27-digests`.
  - Requirements: FR-007; SC-007.
  - Depends on: T-005, T-006.

## Phase 2: Foundational (blocks every story)

- [ ] T-R03G2206-008 [P] (agent D) The frame of the interaction tests.
  - Files: `Packages/ExperiencesRound03/MoireObservatory/SceneTests/MoireObservatoryInteractionTests.swift` (new);
    `Packages/ExperiencesRound03/MoireObservatory/SceneTests/Fixtures/interaction-transcripts.json`.
  - Work: the decoder; the resolver of named parts (a projected point that the test's own ray test names as the part);
    the walk along the drawn ring in steps of at most 10 points; the rig (level, drawn scene, controller, play, tick).
    Expected values come from the Core alone or are written by hand, never from the controller. Tests:
    - `fixtureIsWellFormed`: version 1; 61 transcripts, 20, 20, 20 and 1; id and method unique together. An unknown
      version, step, method or level fails the test;
    - `levelFactsMatchTheFixture`: the fixtures table above;
    - `inputSettingsRefuseOutOfRange`: each of the five values below and above its range and, where it is a double, not
      finite; with two bad values the first in order is named; `contrastGain` below `highlightGain` is refused; `cutGap`
      15 is refused; the reason code is `r3-g22.input`;
    - `gainFollowsIncreaseContrast`: 1.0 and 1.0 by the standard settings, 0.4 and 0.9 by others.
  - Expected: proven at T-047.
  - Check: none here.
  - Requirements: FR-001, FR-007, FR-008, FR-012; §Input schema of spec.md.
  - Depends on: T-002.
- [ ] T-R03G2206-009 [P] (agent C) Settings, commands and their error.
  - Files: `Packages/ExperiencesRound03/MoireObservatory/Scene/MoireObservatoryInputMap.swift` (new).
  - Work: `MoireInputGame`, `MoireInputError`, `MoireInputSettings` and `MoireKeyCommand` by the contract. The shared
    standard has gain 0.5, so this game's standard goes through the checked initialiser with 1.0. The first bad value in
    the order of data-model.md §Settings is thrown.
  - Expected: `inputSettingsRefuseOutOfRange` and `gainFollowsIncreaseContrast` pass at T-047.
  - Check: none here.
  - Requirements: FR-007, FR-008; §Input schema of spec.md.
  - Depends on: T-002, T-008.
- [ ] T-R03G2206-010 [P] (agent D) Tests of dial ids, pickables and targets, written first.
  - Files: `Packages/ExperiencesRound03/MoireObservatory/SceneTests/MoireObservatoryInteractionTests.swift`.
  - Work: tests:
    - `dialIdsAndTheirValues`: all 600 dials: index 2k and 2k + 1 and back, nil outside the level; 8 or p places;
      `setting(_:to:in:)` changes one value and gives nil for a value the dial does not have; a stored offset is
      wrapped;
    - `pickIdsAreDisjoint`: the blocks of data-model.md §Pick ids on `r03-g22-wide`;
    - `pickablesCoverEveryPiece`: 100 starts and targets and the first stored edit as a blend: exactly the dials, discs,
      lock marks, stars, field and blockers of the level; gratings, tags, posts, rings, frame, pips and verdict never.
      The largest numbers, at most 47 and 66, and the bytes of the shapes are `PROBE` lines; the bytes stay below 1 MB;
    - `elementFramesUseTheElementIds`: dials 0 … 2n − 1 and the sky, 8;
    - `failedCodesOnlyBlock`: a dial whose codes failed blocks;
    - `targetsOfEveryPick`: the table of the contract, a free and a locked layer, open and ended;
    - `foreignSceneOnlyBlocks`: with a scene of another level every part blocks.
    A near miss of a mast is no surface hit: the first pass answers only for what lies under the touch.
  - Expected: proven at T-047.
  - Check: none here.
  - Requirements: FR-001, FR-002, FR-004.
  - Depends on: T-008.
- [ ] T-R03G2206-011 (agent A) Dial ids, pickables, `pick` and `target`.
  - Files: `Packages/ExperiencesRound03/MoireObservatory/Scene/MoireObservatoryPicking.swift` (new).
  - Work: **`MoireDialID` is handed over first**, because B, C, E, F and G use it. Then `MoireControl`, `MoirePick`,
    `MoireDrawnScene` and `MoireObservatoryPicking` by the contract and research D4: a cap is a sphere of its drawn
    radius, made for the view at each touch-down; dials, discs, locks, field and blockers are cached per scene in
    `ScenePickCache`; two passes; from behind no dial wins.
  - Expected: T-010 and the picks of T-026 pass at T-047.
  - Check: none here.
  - Requirements: FR-002, FR-004.
  - Depends on: T-002, T-010.
- [ ] T-R03G2206-012 [P] (agent B) Types and touch frame of the controller.
  - Files: `Packages/ExperiencesRound03/MoireObservatory/Scene/MoireObservatoryInteraction.swift` (new).
  - Work: `MoireDialPreview`, `MoireFeedback`, `MoireInteractionOutput`; the stored values with one
    `TwistControlSession`; `init`, `reframe`, `time`, `cancel`, `shownSetting`, `wantedPicture` and `handle`: one pick
    on the first `began`, after the reframe, and a reframe only while no finger is down. Every output is made last,
    after the change.
  - Expected: proven by the story tests at T-047. The controller reads no clock, random source or device state. The
    names of T-009, T-011 and T-041 are taken from the contract; the file compiles only with theirs, at T-046.
  - Check: none here.
  - Requirements: FR-001, FR-002, FR-006.
  - Depends on: T-002, T-008.

**Checkpoint:** the types stand; the stories can be drafted in parallel.

## Phase 3: US1 — Turn a dial (P1) — MVP

**Goal:** a dial follows the finger; lifting it costs one edit.

**Independent test:** host transcripts of turns on compiled levels give known action lists and final fingerprints.

- [ ] T-R03G2206-013 [P] [US1] (agent D) Turn transcripts and the touch while it lasts.
  - Files: `Packages/ExperiencesRound03/MoireObservatory/SceneTests/MoireObservatoryInteractionTests.swift`;
    `Packages/ExperiencesRound03/MoireObservatory/SceneTests/Fixtures/interaction-transcripts.json`.
  - Work: the 20 `touch` transcripts (mo-001, 021, 041, 081 × one place; four places on; out and back; second finger;
    orbit, then turn) and the `mixed` one. `actions` and `edits` are written by hand from the spec. Tests:
    - `touchTranscripts`: all 20: action list, edits and fingerprint;
    - `turnSendsOneEdit`: mo-001, turn 0 by 24 points anticlockwise: one `setRotation` to 4, one of 4 edits, four
      targets lit, the preview shown on the way;
    - `fourPlacesBackCostOneEdit`: 5 → 1 the other way round;
    - `turnBackSendsNothing`: on to 1, back to 5: no action, no cue, the dial's reading only;
    - `droppedTurnReturns`: second finger and system cancel: the shown setting is the play's again;
    - `ringDirectionAndSideways`: clockwise is higher on both dials; within 8 points of the centre and with the ring
      edge on, travel to the right is higher;
    - `countStopsBeforeAFullTurn`: 7 and p − 1 places either way, and the way back starts at once;
    - `pressLengthDecides`: lifted within 0.3 s it selects, later it does nothing;
    - `turnReplacesAKeyPreview`: the turn counts from the play's value, and a key's preview does not come back;
    - `commandEndsTheTouch`: the `mixed` transcript on mo-041; Escape during a turn keeps the selection, Return sends
      nothing, an arrow counts from the play's value; Tab during a press on empty space keeps its dial after the lift;
    - `previewAfterTheLastEdit`: free to look at, sent and refused on release;
    - `savedDuringATurnEqualsBefore`: the play before, during and restored;
    - `witnessesEndSolved`: the stored solutions of the four levels by turns, 1, 3, 4 and 6 edits, then Check.
  - Expected: proven at T-047.
  - Check: none here.
  - Requirements: FR-001, FR-003, FR-004, FR-011, FR-012; SC-001, SC-005, SC-008.
  - Depends on: T-010.
- [ ] T-R03G2206-014 [US1] (agent B) A turn, its preview and its one edit.
  - Files: `Packages/ExperiencesRound03/MoireObservatory/Scene/MoireObservatoryInteraction.swift`.
  - Work: `apply` for `.pending` and `.commit` of a dial, `clearTouchSelection`, `twistIdleOutput`; `session.pend` with
    the count, the preview wrapped from the play's value; one action on release, none at 0 places. The private flag that
    a command or an input of another level sets while a pointer is down, cleared by the next `began` with none down;
    while it is set only the camera may change.
  - Expected: T-013 passes at T-047, its command rows with T-034.
  - Check: none here.
  - Requirements: FR-001, FR-004, FR-011.
  - Depends on: T-011, T-012, T-013.

## Phase 4: US2 — Choose the value on the buttons (P1)

**Goal:** a press picks a dial, a second press sets its value.

**Independent test:** button presses give the action lists of the turn transcripts; sizes are measured in the simulator.

- [ ] T-R03G2206-015 [P] [US2] (agent D) Tests of the two rows.
  - Files: `Packages/ExperiencesRound03/MoireObservatory/SceneTests/MoireObservatoryInteractionTests.swift`.
  - Work: tests:
    - `rowContentOfEveryLevel`: 600 dial buttons and their values: number, layer shape, `lock.fill`, "turn" or "shift",
      set, preview, chosen, words; no value row without a selection;
    - `dialPressSelectsAndSendsNothing`: also a locked one, which then has a value row;
    - `valuePressSendsOnce`: mo-001, "layer 0, turn", "4": the action of `turnSendsOneEdit`; with a key's preview of
      another value exactly the pressed one is sent and the preview is gone; the value in use is sent and refused as
      unchanged;
    - `everyDialByRowAndKey`: all 520 free dials and each of their values by a press and by arrows with Return.
  - Expected: proven at T-047.
  - Check: none here.
  - Requirements: FR-005, FR-009, FR-011; SC-003, SC-005.
  - Depends on: T-010.
- [ ] T-R03G2206-016 [US2] (agent C) The content of the rows.
  - Files: `Packages/ExperiencesRound03/MoireObservatory/Scene/MoireObservatoryInputMap.swift`.
  - Work: `MoireRowButton`, `MoireRows`, `rows(level:play:selection:pending:)`, `dialLabel`, `dialValue`, `previewText`.
    The shapes of layers 0 … 3 are `circle.fill`, `triangle.fill`, `square.fill` and `diamond.fill`; the words say the
    same.
  - Expected: `rowContentOfEveryLevel` passes at T-047.
  - Check: none here.
  - Requirements: FR-005.
  - Depends on: T-009, T-011, T-015.
- [ ] T-R03G2206-017 [US2] (agent B) `selectDial` and `setValue`.
  - Files: `Packages/ExperiencesRound03/MoireObservatory/Scene/MoireObservatoryInteraction.swift`.
  - Work: another dial drops the preview, the same one keeps it. Every press on a value is sent, also on a locked layer,
    for the value in use and after the end; the rules refuse. A value the dial does not have sends nothing.
  - Expected: T-015 passes at T-047.
  - Check: none here.
  - Requirements: FR-001, FR-005, FR-011.
  - Depends on: T-014, T-016.
- [ ] T-R03G2206-018 [P] [US2] (agent H) Simulator tests of the rows, written first.
  - Files: `Packages/ExperiencesRound03/MoireObservatory/ExperienceTests/MoireObservatoryInputTests.swift` (new).
  - Work: tests:
    - `rowButtonSizes`: 2 … 4 layers, periods 2 … 6, at 390, 375 and 320 points, default text size: every button at
      least 44 × 44, none overlap; the height of both rows is a `PROBE` line. At the largest text size the rows wrap and
      nothing is cut off;
    - `rowMarksDoNotNeedColour`: set, preview and chosen differ in shape and in words, also with Increase Contrast;
    - `rowIdentifiersAndPresses`: "moire-observatory.dials.slot-0" and "moire-observatory.values.slot-4" exist, and a
      press gives `selectDial` or `setValue` once.
  - Expected: they pass at T-054.
  - Check: none here.
  - Requirements: FR-005; SC-003.
  - Depends on: T-002.
- [ ] T-R03G2206-019 [US2] (agent H) The dial row over the value row.
  - Files: `Packages/ExperiencesRound03/MoireObservatory/Experience/MoireObservatoryDialStrip.swift` (new).
  - Work: `MoireObservatoryDialStrip`: two shared `PuzzleSlotStrip`s, `MoireRowButton` turned into `PuzzleSlot`.
  - Expected: T-018 passes at T-054.
  - Check: none here.
  - Requirements: FR-005.
  - Depends on: T-016, T-018.

## Phase 5: US3 — Read the sky and look around (P1)

**Goal:** a tap says what a point is; drags look around; the chosen dial is lit.

**Independent test:** taps on fixture points give the expected texts, camera transcripts keep the limits and the
fingerprint.

### The reading of a forbidden star, in the Core (free now)

- [ ] T-R03G2206-020 [P] [US3] (agent J) The test of the reading, written first.
  - Files: `Packages/ExperiencesRound03/MoireObservatory/CoreTests/MoireObservatorySkyTests.swift`.
  - Work: the loop that demands "stray" for every star that is no target (near line 973) is narrowed to stars that are
    neither target nor forbidden, and asks a forbidden star for "a forbidden star" and never "stray". New test:
    - `aLitForbiddenPointIsAForbiddenStar`: the whole sentence for (0, 1) of `r03-g22-cx-forbidden` at 2/1,6/1, written
      out.
  - Expected: 17 tests; on the old source this suite fails (T-022).
  - Check: none here.
  - Requirements: FR-003.
  - Depends on: T-002.
- [ ] T-R03G2206-021 [US3] (agent J) The reading itself.
  - Files: `Packages/ExperiencesRound03/MoireObservatory/Core/MoireObservatorySky.swift`.
  - Work: `describe(_:_:point:)` says "forbidden, a forbidden star"; its doc comment lists the fourth text. Judgement,
    counts and every other text stay.
  - Expected: T-020 passes at T-022.
  - Check: none here.
  - Requirements: FR-003.
  - Depends on: T-020.
- [ ] T-R03G2206-022 (lead) Prove the fault, install the reading, run the whole Core bundle.
  - Files: `Packages/ExperiencesRound03/MoireObservatory/CoreTests/MoireObservatorySkyTests.swift`;
    `Packages/ExperiencesRound03/MoireObservatory/Core/MoireObservatorySky.swift`.
  - Work: install the test alone and run `core-reading-old` (K5); then the source, then the other two rows.
  - Expected: `core-reading-old` exits 1 and its log names the new test and the narrowed one; this is the one record of
    the gate that must fail. `core-reading`: 17 tests. `core-all`: 176 tests, no digest or fingerprint changed. Commit,
    scan, push.
  - Check: `core-reading-old`, `core-reading`, one after the other: `timeout 540 swift test --package-path
    Packages/ExperiencesRound03 --filter MoireObservatorySkyTests`.
  - Check: `core-all`: `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    MoireObservatoryCoreTests`.
  - Requirements: FR-003; exit gates of spec.md.
  - Depends on: T-004, T-021.

### The highlight, proven on the CPU before any GL run (free now)

- [ ] T-R03G2206-023 [P] [US3] (agent F) Tests of the highlight twin, written first.
  - Files: `Packages/ExperiencesRound03/MoireObservatory/SceneTests/MoireObservatoryHighlightTwinTests.swift` (new).
  - Work: tests:
    - `highlightDoublesDialColours`: against an oracle written in the test: colour after the cap times 1 + s for
      `raised`, `sector` and `consoleGlyph` at s 0.25, 0.5 and 1; s above 1 counts as 1;
    - `otherClassesIgnoreIt`: every other class, exactly equal;
    - `zeroRunsTheOldExpression`: s = 0 against the oracle of the old expression, exactly equal;
    - `litCodesNameOneDial`: 0 … 8 and 9 … 15, 16 in neither; on the 100 starts every sector, needle and glyph of a dial
      lies in its own range alone;
    - `raisedKeepsItsRatio`: raised to low at least 2.2 with and without the highlight, in both looks and all palettes;
    - `litColourStaysBelowAStray`: at most 0.40 in linear light at gain 1.
  - Expected: proven at T-025.
  - Check: none here.
  - Requirements: FR-007; SC-007 (CPU part).
  - Depends on: T-002.
- [ ] T-R03G2206-024 [US3] (agent F) The highlight term of the CPU twin and the lit codes.
  - Files: `Packages/ExperiencesRound03/MoireObservatory/Scene/MoireShading.swift`;
    `Packages/ExperiencesRound03/MoireObservatory/Scene/MoirePartCodes.swift`.
  - Work: `colour(_:inputs:look:levels:highlight:)` with the default 0, for which the expression of R03-G22-05 runs
    unchanged; `litCodes(_:)`.
  - Expected: T-023 passes at T-025.
  - Check: none here.
  - Requirements: FR-007.
  - Depends on: T-023.
- [ ] T-R03G2206-025 (lead) Prove the highlight on the CPU.
  - Files: `Packages/ExperiencesRound03/MoireObservatory/SceneTests/MoireObservatoryHighlightTwinTests.swift`;
    `Packages/ExperiencesRound03/MoireObservatory/Scene/MoireShading.swift`;
    `Packages/ExperiencesRound03/MoireObservatory/Scene/MoirePartCodes.swift`.
  - Work: install, run, commit, scan, push.
  - Expected: 6 tests; the pin lines are those of `<base>`. **No highlighted GL run of this gate comes before this exit
    0.**
  - Check: `look-twin`: `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    MoireObservatoryHighlightTwinTests`.
  - Check: `look-pin-line`: `python3 scripts/compare_line_range.py <base>
    Packages/ExperiencesRound03/MoireObservatory/SceneTests/MoireObservatoryLookTests.swift 835 835`.
  - Check: `scene-pin-lines`: `python3 scripts/compare_line_range.py <base>
    Packages/ExperiencesRound03/MoireObservatory/SceneTests/MoireObservatorySceneTests.swift 69 75`.
  - Check: `scene-records-lines`: `python3 scripts/compare_line_range.py <base>
    Packages/ExperiencesRound03/MoireObservatory/SceneTests/MoireObservatorySceneTests.swift 1071 1103`.
  - Requirements: FR-007; SC-007 (CPU part).
  - Depends on: T-004, T-024.

### Depth, taps and camera

- [ ] T-R03G2206-026 [P] [US3] (agent D) Tests of depth, readings and camera.
  - Files: `Packages/ExperiencesRound03/MoireObservatory/SceneTests/MoireObservatoryInteractionTests.swift`.
  - Work: tests:
    - `latticeAgreesWithTheRayTest`: mo-001, 041 and 081 at their start, 390 × 844: 64 points each name what the test's
      own ray test names; 192 taps send nothing;
    - `starsWinAtTheirCaps`: every star of the start and target settings of the three levels at the centre of its cap
      and at 0.8 of its drawn radius to four sides, among them (0, 2) of mo-001, whose board point lies at column −1;
    - `fromBehindNoDialIsTaken`: yaw 0.6 + π, with and without the fallback;
    - `theGapBelongsToADial`: the console between two dials gives the nearer one; board rim and back give nothing. With
      a star's mast in reach the nearer of mast and dial wins, both ways round: among the touches is one on mo-081 at
      1,024 × 768 about 1 point beside a dial and about 21 beside the mast of (9, 0), near (561.8, 395.3), which
      gives the dial; at (561, 372) the star's cap is hit and wins (corrected at implement, 2026-12-27). The test's own
      projection finds the places;
    - `blendPicksBothSkies`: during a blend the dials of the target and the stars of both settings;
    - `barsPassThrough`: a grating bar in front of the board: the board's point is read;
    - `tapsReadAndSendNothing`: dial, locked dial, lock mark of a free and of a locked layer, star, plain point, board:
      reading, selection, no action;
    - `skyTapKeepsTheDial`: selection, light and preview stay;
    - `emptyTapClears`: selection and preview; a double tap returns the view;
    - `skyTextsAgreeWithTheCore`: every point of ten levels at start and target and the two forbidden fixtures: role,
      star and layers equal the Core's reading; a forbidden star is never called stray;
    - `dragsElsewhereOrbit`: from the sky, a locked dial and empty space at π/600 a point; the play never changes;
    - `cameraStaysWithinLimits`: mo-041 at 390 × 844 and 844 × 390: every event, a pinch, a resize during a drag, the
      exact reset;
    - `anotherLevelClears`: scene or play of another level: nothing selected, nothing sent.
  - Expected: proven at T-047.
  - Check: none here.
  - Requirements: FR-002, FR-003, FR-006; SC-002, SC-004.
  - Depends on: T-010.
- [ ] T-R03G2206-027 [US3] (agent C) The readings of the sky.
  - Files: `Packages/ExperiencesRound03/MoireObservatory/Scene/MoireObservatoryInputMap.swift`.
  - Work: `skyText`, `skyPoints`, `verdictText` over `MoireObservatorySky`; own words, the Core's facts. No second rule
    for stars or verdicts.
  - Expected: `skyTextsAgreeWithTheCore` passes at T-047.
  - Check: none here.
  - Requirements: FR-003.
  - Depends on: T-016, T-021, T-026.
- [ ] T-R03G2206-028 [US3] (agent B) Taps that read, the orbit and another level.
  - Files: `Packages/ExperiencesRound03/MoireObservatory/Scene/MoireObservatoryInteraction.swift`.
  - Work: `.select` of dial, lock and sky; `.empty`; orbit, pinch and reset through `BoundedOrbit`; the clearing on a
    foreign level.
  - Expected: T-026 passes at T-047.
  - Check: none here.
  - Requirements: FR-003, FR-006.
  - Depends on: T-017, T-027.
- [ ] T-R03G2206-029 [P] [US3] (agent I) Highlight parity on the GPU, written first.
  - Files: `Packages/ExperiencesRound03/MoireObservatory/ExperienceTests/MoireObservatoryHighlightParityTests.swift`.
  - Work: beside `baseSourcesHoldNoHighlight` (T-006), which now compares its ten literals, tests:
    - `recordedStillsStayByteEqual`: nothing selected, no camera set, 256 × 256: the five sums of
      `stills-lit/ios27/SHA256SUMS`, on iOS 27 only;
    - `clearedHighlightRestoresThePicture`: before a highlight and after it was cleared, byte-equal, on every version;
    - `everyDialMatchesItsTwin`: mo-001, 041 and 081 at their start, every dial in turn, both looks, without the glow,
      within 2/255; the other dial of the layer is unchanged; at least 186 lit pixels each at 256 × 256;
    - `theLitDialStandsOut`: at 256 × 256 and 390 × 844: rise at least 0.10 and 0.08, at least 0.04 lighter than every
      other dial, raised to low at least 2.2; the least of each is a `PROBE` line. This margin decides, not the eye;
    - `highlightDuringAChange`: the light of `to` stands from frame 0 and stays through the blend;
    - `uncodedDialIsNeverLit`: class 4 stays;
    - `uniformVectorsOfTheVariantFit`: below 32, printed;
    - `litAndFlatShareTheCamera`: after an orbit both drawings use the same one.
  - Expected: the literals of T-007 are in the file. They pass at T-050.
  - Check: none here.
  - Requirements: FR-006, FR-007; SC-004, SC-007.
  - Depends on: T-007.
- [ ] T-R03G2206-030 [US3] (agent G) Program 10, the highlight and one camera.
  - Files: `Packages/ExperiencesRound03/MoireObservatory/Experience/MoireObservatoryShaders.swift`;
    `Packages/ExperiencesRound03/MoireObservatory/Experience/MoireObservatoryLitDrawing.swift`;
    `Packages/ExperiencesRound03/MoireObservatory/Experience/MoireObservatoryGeometryDrawing.swift`.
  - Work: contract §Shader surface: `dialHighlightProgram`, `drawOrder` with 10 directly after 4, `variantTable`;
    `programOrder` and `table` stay. The added lines are interpolations that are empty for the ten base programs.
    `setHighlight`, `drawnScene`, `pacedLength`; `camera` in the flat drawing, handed over on every change and when the
    fallback is made; with nil it frames for the shape of the view.
  - Expected: T-029 passes at T-050.
  - Check: none here.
  - Requirements: FR-006, FR-007, FR-008.
  - Depends on: T-007, T-011, T-024, T-029.
- [ ] T-R03G2206-031 [P] [US3] (agent H) Simulator tests of view and fallback camera, written first.
  - Files: `Packages/ExperiencesRound03/MoireObservatory/ExperienceTests/MoireObservatoryInputTests.swift`.
  - Work: tests:
    - `viewFeedsTheController`: synthetic touches through `MoireObservatoryInputView` give the actions of the host
      transcript;
    - `fallbackShowsTheWholeScene`: mo-081 at 390 × 844 pixels, flat drawing: no vertex outside the view;
    - `fallbackFollowsTheCamera`: the camera set before and after the programs are lost.
  - Expected: they pass at T-054.
  - Check: none here.
  - Requirements: FR-001, FR-006; SC-004.
  - Depends on: T-018.

## Phase 6: US4 — Play without touch (P1)

**Goal:** every dial, value and marked point by keys and by assistive actions, at the same cost.

**Independent test:** key and accessibility transcripts equal the touch transcripts action by action.

- [ ] T-R03G2206-032 [P] [US4] (agent D) Key and accessibility transcripts and elements.
  - Files: `Packages/ExperiencesRound03/MoireObservatory/SceneTests/MoireObservatoryInteractionTests.swift`;
    `Packages/ExperiencesRound03/MoireObservatory/SceneTests/Fixtures/interaction-transcripts.json`.
  - Work: the 20 `key` and 20 `accessibility` transcripts, with the partners of data-model.md §Fixture. Tests:
    - `keyAndAccessibilityMatchTouch`: 20 of 20 each equal the touch rows in actions, edits and fingerprint;
    - `buttonsMatchKeys`: the key rows replayed with presses;
    - `keyTable`: 13 bindings, no key twice; each command's effect;
    - `candidateMovesAreFree`: ← four times on mo-001 and Return: one action to 1; back at the play's value the preview
      is gone;
    - `keysWithoutADial`: →, ← and Return announce "Select a dial first"; Return without a preview reads;
    - `selectionCyclesThroughLockedDials`: Tab from nothing gives dial 0, ⇧Tab the last one;
    - `skyCursorVisitsMarkedPoints`: targets, forbidden points, stray stars in stored order, by key and by element; a
      point that left the list;
    - `escapeDropsPreviewThenDial`: in this order;
    - `accessibilityActionsFollowTheTable`: adjust, activate, "Set" and the four history actions; a locked dial has no
      adjust;
    - `unknownElementChangesNothing`: during a turn: the turn goes on and the output equals the idle one; −1 only with
      reset;
    - `elementFramesAreLargeAndDistinct`: 100 levels at 390 × 844, 844 × 390 and 1,024 × 768: 700 frames of at least 44
      × 44 points inside the window, no dial's centre inside another dial's frame; overlaps and sky frames over a centre
      are `PROBE` lines;
    - `dialCentresAreAFingerApart`: at least 44 points on 390 × 844.
  - Expected: proven at T-047.
  - Check: none here.
  - Requirements: FR-009, FR-010, FR-011, FR-012; SC-001, SC-003, SC-005.
  - Depends on: T-013, T-015.
- [ ] T-R03G2206-033 [US4] (agent C) Bindings, elements and texts of the candidate.
  - Files: `Packages/ExperiencesRound03/MoireObservatory/Scene/MoireObservatoryInputMap.swift`.
  - Work: `bindings` with `SceneHistoryCommandMap`, `controls(level:play:pending:)`, `selectDialFirst`, `setAction`.
    Dials by index, then the sky, 8; locked dials static.
  - Expected: T-032 passes at T-047.
  - Check: none here.
  - Requirements: FR-009, FR-010.
  - Depends on: T-027, T-032.
- [ ] T-R03G2206-034 [US4] (agent B) `command` and `accessibility`.
  - Files: `Packages/ExperiencesRound03/MoireObservatory/Scene/MoireObservatoryInteraction.swift`.
  - Work: the id is looked up before anything else; then `session.endForCommand()`, then the command on what is left.
    `moveValue` sets `session.pending` directly. `clear` asks first whether this step dropped a turn. Undo, redo,
    restart and check drop the preview and send one action.
  - Expected: T-032 passes at T-047.
  - Check: none here.
  - Requirements: FR-001, FR-009, FR-010, FR-011.
  - Depends on: T-028, T-033.
- [ ] T-R03G2206-035 [P] [US4] (agent H) Simulator tests of elements and keys, written first.
  - Files: `Packages/ExperiencesRound03/MoireObservatory/ExperienceTests/MoireObservatoryInputTests.swift`.
  - Work: tests:
    - `elementsAndTheirActions`: order, labels, values, traits and actions of mo-041, grown frames, "Reset view" only
      while the camera is moved;
    - `keyCommandsReachTheController`: every binding has a title and arrives once;
    - `anotherLevelStartsANewController`: selection and preview are gone, the view is the authored one.
  - Expected: they pass at T-054.
  - Check: none here.
  - Requirements: FR-001, FR-009, FR-010; SC-003.
  - Depends on: T-031.
- [ ] T-R03G2206-036 [US4] (agent H) The input view.
  - Files: `Packages/ExperiencesRound03/MoireObservatory/Experience/MoireObservatoryInputView.swift` (new).
  - Work: `MoireObservatoryInputView` over `SceneInteractionView`; the three conformances of the contract; identifier
    "moire-observatory-input". No rule of its own; its texts are the titles of the eight game keys (corrected at
    implement, 2026-12-27).
  - Expected: T-031 and T-035 pass at T-054.
  - Check: none here.
  - Requirements: FR-001, FR-006, FR-009, FR-010.
  - Depends on: T-034, T-035.

## Phase 7: US5 — Clear answers and a calm picture (P2)

**Goal:** every refusal is explained; the picture never flashes.

**Independent test:** one transcript per refusal reason; host series and simulator frames of the fastest and the worst
input.

- [ ] T-R03G2206-037 [P] [US5] (agent D) Refusals, texts and the pinned digest.
  - Files: `Packages/ExperiencesRound03/MoireObservatory/SceneTests/MoireObservatoryInteractionTests.swift`;
    `Packages/ExperiencesRound03/MoireObservatory/SceneTests/Fixtures/interaction-transcripts.json`.
  - Work: tests:
    - `refusalsAnswerAndKeepTheState`: the 11 cases of SC-005, nine reasons: cue, text, equal fingerprint, preview
      dropped, no retry;
    - `lockedDragExplainsOnceAndOrbits`: mo-041, dial and lock mark of layer 1; the arrow gives the same;
    - `endedPlayExplains`: solved and impossible: a drag, an arrow and an adjustment, on a locked dial too; the view
      stays until the finger is lifted;
    - `acceptedActionsAreRead`: every sentence of §Replay for an edit, undo, redo, restart, both checks and a candidate;
    - `checkJudgesThePlayNotThePreview`: a solved preview and Space: "Not solved yet";
    - `nonFiniteEventsChangeNothing`: place and time;
    - `rebuildsOfTheSeededWalk`: the scenes of 24 walked settings are compiled and counted; their time is a `PROBE` line
      and never compared;
    - `transcriptsReplayAndDigestIsPinned`: all 61 twice with equal outputs, the action lists replayed by the Core, one
      digest over all in file order; §RECORD rule.
  - Expected: they pass at T-047. The suite then holds 61 tests.
  - Check: none here.
  - Requirements: FR-003, FR-004, FR-011, FR-012; SC-001, SC-005, SC-008.
  - Depends on: T-032.
- [ ] T-R03G2206-038 [US5] (agent C) The texts of refusals and checks.
  - Files: `Packages/ExperiencesRound03/MoireObservatory/Scene/MoireObservatoryInputMap.swift`.
  - Work: `lockedText`, `refusalText`, `commitText`, `endedText`, `impossibleText` by the refusal table;
    `SceneAnnouncements` wherever a shared text fits; `.finished`, never `.solved`.
  - Expected: T-037 passes at T-047.
  - Check: none here.
  - Requirements: FR-011.
  - Depends on: T-033, T-037.
- [ ] T-R03G2206-039 [US5] (agent B) `accepted` and `rejected`.
  - Files: `Packages/ExperiencesRound03/MoireObservatory/Scene/MoireObservatoryInteraction.swift`.
  - Work: sentence and verdict of an accepted action, cue and text of a refusal; no retry, no change of the play; a
    refused edit drops its preview.
  - Expected: T-037 passes at T-047.
  - Check: none here.
  - Requirements: FR-011.
  - Depends on: T-034, T-038.
- [ ] T-R03G2206-040 [P] [US5] (agent E) Tests of this game's pictures through the shared pacer, written first.
  - Files: `Packages/ExperiencesRound03/MoireObservatory/SceneTests/MoireObservatoryPacingTests.swift` (new).
  - Work: the expected frames come from the rules alone, never from the pacer. The machine itself is tested by
    `BlendPacerTests` in VisualCore. Tests:
    - `fastestInputKeepsTheGap`: 180 frames, a new wish at every frame: values of one dial, of two dials, selections,
      gains, levels and all mixed, with lengths 0, 18, 22, 27 and 60: starts at least 16 frames apart, at most 4 in any
      60 frames, and no blend is broken off. The gaps come from `MoirePicture.pacer(_:)`, for 16 and for 30;
    - `worstOrdersAreReachable`: the wish lists of flash cases 6 … 8, with wishes between that are never drawn, give
      exactly the pictures the model named, on the frames 0, 16, 16 + max(N, 16) and then every 16: the first picture is
      a cut (corrected at implement, 2026-12-27);
    - `lastWishRestsInTime`: at most 2N frames, 54 at N = 27, 15 for cuts; the largest is a `PROBE` line;
    - `oneDialBlendsTheRestCuts`: one dial by any number of places blends; two dials, level, light or gain alone cut;
      light with one dial is the blend, lit from frame 0;
    - `gainWithoutADialIsNoChange`: stored as 0;
    - `lengthZeroMidBlend`: length 0 from frame 10 of a blend, once for good, as at a lost program, and once only for a
      while, as with Reduce Motion on and off: the blend plays to its end, then only cuts, 16 frames apart, until the
      length is back;
    - `newLevelIsACutOfTheSamePacer`: until the cut the old level is answered.
  - Expected: 7 tests; they pass at T-046.
  - Check: none here.
  - Requirements: FR-008; SC-006 (host part).
  - Depends on: T-002, T-003, the window commit of R03-G23-06 (§Windows).
- [ ] T-R03G2206-041 [US5] (agent E) The picture and its rule for a blend.
  - Files: `Packages/ExperiencesRound03/MoireObservatory/Scene/MoirePicture.swift` (new).
  - Work: `MoirePicture` with `pacer(_:)` and `next(_:_:)`, and the name `MoirePaint` for `BlendPaint<MoirePicture>`, by
    the contract. No pacer, no gap and no frame number of its own.
  - Expected: T-040 passes at T-046.
  - Check: none here.
  - Requirements: FR-008.
  - Depends on: T-009, T-011, T-040, the window commit of R03-G23-06.
- [ ] T-R03G2206-042 [P] [US5] (agent H) Simulator tests of `show` and the stills, written first.
  - Files: `Packages/ExperiencesRound03/MoireObservatory/ExperienceTests/MoireObservatoryInputTests.swift`.
  - Work: tests:
    - `showFollowsThePacer`: hold changes nothing, a cut is `update` with `setHighlight`, a blend `setChange`;
    - `refusedSettingKeepsPictureAndLight`: `sceneReason` is set;
    - `pictureOfAnotherLevelChangesNothing`: cut and blend;
    - `reduceMotionMidBlendShowsTheEnd`: at once, `pacedLength` 0;
    - `lostProgramsPaceAsCutsOnly`: two ways. With `failSetupForTesting` the render host sets the drawing up when it is
      made, so `fallbackReason` stands and `pacedLength` is 0 **from the first frame on**; no frame is expected to be
      lit. With `failAfterBuildsForTesting` set to the builds made so far, the first lit dial fails in `render`: that
      frame is drawn flat, `pacedLength` is 0 from the next call. In both 60 frames of alternating edits reach the flat
      drawing as cuts only, 16 frames apart;
    - `inputStills`: mo-001, mo-041 and mo-081, each `-turn`, `-shift` and `-preview` as quickstart.md says; written
      only when the switch names a folder; the digests are printed.
  - Expected: they pass at T-054. The suite then holds 15 tests.
  - Check: none here.
  - Requirements: FR-007, FR-008, FR-012; SC-006, SC-008.
  - Depends on: T-035, the window commit of R03-G23-06.
- [ ] T-R03G2206-043 [US5] (agent G) `show`.
  - Files: `Packages/ExperiencesRound03/MoireObservatory/Experience/MoireObservatoryLitDrawing.swift`.
  - Work: nothing, `update` with `setHighlight`, or `setChange` with the highlight of `to`, by the contract.
  - Expected: T-042 passes at T-054.
  - Check: none here.
  - Requirements: FR-007, FR-008.
  - Depends on: T-030, T-041, T-042.
- [ ] T-R03G2206-044 [P] [US5] (agent I) The flash cases, the worst orders among them.
  - Files: `Packages/ExperiencesRound03/MoireObservatory/ExperienceTests/MoireObservatoryPacingFlashTests.swift` (new).
  - Work: 180 frames at 128 × 128 in the authored view with the glow, through the shared `BlendPacer` and `show`, the
    beat running with the frame index; `FlashCounter`, 8 × 8 regions, every 60-frame window. The five cases of SC-006
    with a new wish at every frame, then the three orders that `orders-model` names (K1): each wish is replaced by the
    next one the frame after it was taken, and two wishes that must never be drawn are put between. Tests:
    - `fiveCasesStayCalm`: at most 2 flashes each; cuts and blends of the drawing equal the pacer's answers; the largest
      region change over the five is at least 0.1;
    - `fiveCasesStayCalmUnderReduceMotion`: the same with cuts only;
    - `worstOrdersStayCalm`: cases 6 … 8 on settings a player made; at most 2 flashes; the most swings of each are a
      `PROBE` line beside the model's figure;
    - `worstOrdersStayCalmUnderReduceMotion`: the same with cuts only.
    In all four the most swings of one region from one start to the next are a `PROBE` line: the bound rests on 1 (A1).
  - Expected: at most 2 flashes *(prediction)*. They pass at T-051.
  - Check: none here.
  - Requirements: FR-008; SC-006.
  - Depends on: T-002, T-003, the window commit of R03-G23-06.
- [ ] T-R03G2206-045 [P] [US5] (agent I) The pictures of the blind look.
  - Files: `Packages/ExperiencesRound03/MoireObservatory/ExperienceTests/MoireObservatoryLookPictureTests.swift` (new).
  - Work: mo-082 after its stored solution (12 stars, eight dials), gain 1.0, with the glow, authored view. Test:
    - `picturesForTheBlindLook`: all eight dials, each at 256 × 256 and at 390 × 844: 16 different pictures. Files go
      into `small/` and `tall/`, each named by the first eight hex digits of the SHA-256 of its own bytes, so neither
      the test nor its author knows which is which; the key, name to dial, goes into `key/key.txt` below the same folder
      and is not printed. Without the switch the pictures are drawn and checked for 12 stars and for being different,
      and nothing is written.
  - Expected: it passes at T-052.
  - Check: none here.
  - Requirements: FR-007; SC-007.
  - Depends on: T-002.

## Phase 8: Install, measure and pin (lead)

- [ ] T-R03G2206-046 (lead) Install the host layer; run the pacing tests.
  - Files: `Packages/ExperiencesRound03/MoireObservatory/Scene/MoireObservatoryPicking.swift`;
    `Packages/ExperiencesRound03/MoireObservatory/Scene/MoirePicture.swift`;
    `Packages/ExperiencesRound03/MoireObservatory/SceneTests/MoireObservatoryPacingTests.swift`;
    `Packages/ExperiencesRound03/MoireObservatory/Scene/MoireObservatoryInteraction.swift`;
    `Packages/ExperiencesRound03/MoireObservatory/Scene/MoireObservatoryInputMap.swift`;
    `Packages/ExperiencesRound03/MoireObservatory/SceneTests/MoireObservatoryInteractionTests.swift`;
    `Packages/ExperiencesRound03/MoireObservatory/SceneTests/Fixtures/interaction-transcripts.json`.
  - Work: compare every cross reference with the frozen list first. A test that contradicts the code is decided by spec
    and contract, and the tick says why.
  - Expected: 7 tests; the log shows no start nearer than 16 frames and no wish older than 54.
  - Check: `pacing-host`: `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    MoireObservatoryPacingTests`.
  - Requirements: FR-008; SC-006.
  - Depends on: T-005, T-022, T-025, T-039, T-041.
- [ ] T-R03G2206-047 (lead) Run the transcripts and pin the digest.
  - Files: `Packages/ExperiencesRound03/MoireObservatory/SceneTests/MoireObservatoryInteractionTests.swift`;
    `Packages/ExperiencesRound03/MoireObservatory/SceneTests/Fixtures/interaction-transcripts.json`.
  - Work: run 1 and run 2 on one tree; only when both print one digest and equal action lists, which the Core as the
    independent model replays, are the values written; run 3 asserts them.
  - Expected: three runs of 61 tests and one digest; the log shows 61 transcripts, 64 of 64 points three times, 520 free
    dials, 11 of 11 refusals, at most 47 and 66 pickables. A failure is mended in the controller, never in the fixture.
  - Check: `interaction-host-1`, `interaction-host-2`, `interaction-host-3`, one after the other: `timeout 540 swift
    test --package-path Packages/ExperiencesRound03 --filter MoireObservatoryInteractionTests`.
  - Requirements: FR-001 … FR-006, FR-009 … FR-012; SC-001 … SC-005, SC-008.
  - Depends on: T-046.
- [ ] T-R03G2206-048 (lead) The whole scene bundle, the CPU time of the new suites, and the commit of the host layer.
  - Files: none.
  - Work: the CPU row runs directly after a build of the same tree and alone (K6). Its three lines `real`, `user` and
    `sys` stand at the end of the log.
  - Expected: 67 + 6 + 7 + 61 = 141 tests, the look, scene and records digests unchanged. `user` plus `sys` of
    `cpu-new-suites` at most 60 s for 74 tests; the figure goes into quickstart.md. Commit, scan, push.
  - Check: `host-scene-all`: `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    MoireObservatorySceneTests`.
  - Check: `cpu-new-suites`: `/usr/bin/time -p timeout 540 swift test --skip-build --package-path
    Packages/ExperiencesRound03 --filter 'MoireObservatory(Interaction|Pacing|HighlightTwin)Tests'`.
  - Requirements: FR-008, FR-012; SC-006, SC-008.
  - Depends on: T-047.
- [ ] T-R03G2206-049 (lead) Install the iOS layer and commit it; the push follows the build of T-050.
  - Files: `Packages/ExperiencesRound03/MoireObservatory/Experience/MoireObservatoryShaders.swift`;
    `Packages/ExperiencesRound03/MoireObservatory/Experience/MoireObservatoryLitDrawing.swift`;
    `Packages/ExperiencesRound03/MoireObservatory/Experience/MoireObservatoryGeometryDrawing.swift`;
    `Packages/ExperiencesRound03/MoireObservatory/Experience/MoireObservatoryInputView.swift`;
    `Packages/ExperiencesRound03/MoireObservatory/Experience/MoireObservatoryDialStrip.swift`;
    `Packages/ExperiencesRound03/MoireObservatory/ExperienceTests/MoireObservatoryInputTests.swift`;
    `Packages/ExperiencesRound03/MoireObservatory/ExperienceTests/MoireObservatoryHighlightParityTests.swift`;
    `Packages/ExperiencesRound03/MoireObservatory/ExperienceTests/MoireObservatoryLookPictureTests.swift`;
    `Packages/ExperiencesRound03/MoireObservatory/ExperienceTests/MoireObservatoryPacingFlashTests.swift`.
  - Work: read agent G's shader diff and confirm that no base text changed and that every test seam stands inside its
    `#if`. Remove this game's build folders below
    `.build-typecheck` first.
  - Expected: no slow expression in a file of this gate, and the number of new object files, above 0, is quoted; the
    scene target builds in Release; `no-vc-copy` lists its file.
  - Check: `type-check-scan`: `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests
    --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100`.
  - Check: `release-build`: `timeout 540 swift build -c release --package-path Packages/ExperiencesRound03 --target
    MoireObservatoryScene`.
  - Check: `no-vc-copy`: `git grep --no-index -L -E -e "(vec3|float|vec2|vec4|int) vc_[A-Za-z]+\(" --
    Packages/ExperiencesRound03/MoireObservatory/Experience/MoireObservatoryShaders.swift`.
  - Requirements: FR-005 … FR-010; §Portability of spec.md.
  - Depends on: T-019, T-036, T-043, T-044, T-045, T-048.
- [ ] T-R03G2206-050 (lead) Export, build, and prove first that the recorded picture did not move.
  - Files: none.
  - Work: export the committed HEAD anew, clone the ANGLE frameworks into it, both switches **unset**. The tick names
    the exported commit. **`sim-27-base` is the first simulator test row.** If it fails, no later simulator row is run.
  - Expected: the build exits 0 (a compile error is mended in the working tree, committed, exported again and built as
    `-r2`), and only then the push. `sim-27-base`: 9 tests, ten texts equal to the literals, five PNGs byte-equal,
    margin at least 0.04. `sim-27-lit`: 23 tests of R03-G22-04 and -05.
  - Check: `sim-build-27`: `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
    --scheme ExperiencesRound03-Package --destination sim-27.2 --action build-for-testing`.
  - Check: `sim-27-base`: `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
    ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing
    MoireObservatoryExperienceTests/MoireObservatoryHighlightParityTests --result-name r03g2206-sim-27-base`.
  - Check: `sim-27-lit`: `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
    ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing
    MoireObservatoryExperienceTests/MoireObservatoryStillTests
    MoireObservatoryExperienceTests/MoireObservatoryLitStillTests
    MoireObservatoryExperienceTests/MoireObservatoryLookParityTests
    MoireObservatoryExperienceTests/MoireObservatoryLitSafetyTests --result-name r03g2206-sim-27-lit`.
  - Requirements: FR-006, FR-007; SC-004, SC-007.
  - Depends on: T-049.
- [ ] T-R03G2206-051 (lead) The flash count on iOS 27.2, before any picture is judged.
  - Files: none.
  - Work: both switches stay unset.
  - Expected: 4 tests; at most 2 flashes in each of the eight cases, moving and with Reduce Motion. The most swings of
    one start are read too: more than 1 breaks the premise of the bound and is a finding even at 2 flashes. If a case
    shows a third, `cutGap` grows, in spec, data model and settings, never the bound; `orders-model`, `pacing-host`, the
    pin runs and this row are repeated.
  - Check: `sim-27-pacing`: `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
    --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing
    MoireObservatoryExperienceTests/MoireObservatoryPacingFlashTests --result-name r03g2206-sim-27-pacing`.
  - Requirements: FR-008; SC-006.
  - Depends on: T-050.
- [ ] T-R03G2206-052 (lead) Draw the pictures of the blind look.
  - Files: none.
  - Work: remove `<scratch>/look`, set `TEST_RUNNER_VC_WRITE_LOOK` to it for this row alone, clear it afterwards. Move
    the folder `key` out of `look` unread.
    Then copy the first two names, in the order of the alphabet, of `small` and of `tall` into the empty folder
    `<scratch>/look-shown`, which holds nothing else.
  - Expected: 1 test; 16 PNGs with neutral names, dated by this run. The key stays unread.
  - Check: `sim-27-look` (with `TEST_RUNNER_VC_WRITE_LOOK=<scratch>/look`): `python3
    <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package
    --destination sim-27.2 --action test --only-testing MoireObservatoryExperienceTests/MoireObservatoryLookPictureTests
    --result-name r03g2206-sim-27-look`.
  - Requirements: FR-007; SC-007.
  - Depends on: T-051.
- [ ] T-R03G2206-053 (lead) The blind look, before any still exists.
  - Files: `specs/r03-g22-06-touch-and-spatial-interaction/quickstart.md` (the answer).
  - Work: a person or a fresh agent who has seen neither this file, the test, the log nor the key gets this order and
    nothing else. A fresh agent could open the repository, so its order also says: open these four files and nothing
    else, search nothing, run nothing. The lead reads the list of what it opened; one other file makes the look void,
    and another looker gets the next two names of each size.
    - **Shown:** the four files of `<scratch>/look-shown`, one after the other, each in full size. No unselected picture
      beside them.
    - **Told:** "Each picture shows a board with a sky and below it a console. The console has four columns, numbered 0
      to 3 from the left. Each column has two round dials, the upper one called turn, the lower one shift. In each
      picture one of the eight dials is selected. Write down which one, how sure you are, and what you saw it by. Then
      count the stars and say whether you can tell each from its neighbours."
    - **Not told:** that the selection is a light, how the files got their names, which picture is large, or that a
      wrong answer has consequences.
    - The answers are written down in full first; only then is the key opened and compared.
  - Expected: four of four dials named. The stars counted, 12 in each, are recorded beside it; a wrong count goes to
    R03-G22-07 and stops nothing here. The words go into quickstart.md and into the tick. The
    measured margin of T-050 decides about the light; this look can only stop the stills. **After one wrong or unsure
    answer no still is taken:** the selection shape of R03-G22-07 is brought forward as a new task with the next free
    number, spec and plan are amended, T-050 … T-053 run again with new pictures and another looker. The gain is not
    raised.
  - Check: none here.
  - Requirements: FR-007; SC-007.
  - Depends on: T-052.
- [ ] T-R03G2206-054 (lead) Transcripts, view, rows and stills on iOS 27.2.
  - Files: none.
  - Work: remove the export's folder `docs/apps/moire-observatory/stills-input/ios27` if it exists and make it empty
    (K3), set `TEST_RUNNER_VC_WRITE_STILLS` to it for this row alone, clear it afterwards. Copy the pictures out before
    the export is refreshed: a refresh deletes them.
  - Expected: 61 host-shared tests with the host's digest and 15 of the input suite, 0 failures; nine stills, each newer
    than the start of the run; the interaction's `PROBE` lines equal run 3 of T-047.
  - Check: `sim-27` (with `TEST_RUNNER_VC_WRITE_STILLS=<export>/docs/apps/moire-observatory/stills-input/ios27`):
    `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
    ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing
    MoireObservatorySceneTests/MoireObservatoryInteractionTests
    MoireObservatoryExperienceTests/MoireObservatoryInputTests --result-name r03g2206-sim-27`.
  - Requirements: FR-001 … FR-012; SC-001 … SC-005, SC-008.
  - Depends on: T-053.
- [ ] T-R03G2206-055 (lead) Look at the nine stills; only then copy and commit.
  - Files: `docs/apps/moire-observatory/stills-input/ios27/` (nine PNGs, `SHA256SUMS` by `shasum -a 256`).
  - Work: each still in full size beside the unselected lit still of its level. Look for a sector, needle or glyph of
    the chosen dial that stayed dark, for light on the other dial of the layer, and for a preview that does not stand at
    its value.
  - Expected: nine stills at 0/255 against the freshly drawn ones, sums ok, the earlier stills untouched. One sentence
    per picture goes into research.md. A dark piece is a finding for T-024 and T-030, not a remark.
  - Check: `stills-copy-equal`: `python3 scripts/compare_stills.py --a docs/apps/moire-observatory/stills-input/ios27
    --b <export>/docs/apps/moire-observatory/stills-input/ios27 --ids mo-001-turn mo-001-shift mo-001-preview
    mo-041-turn mo-041-shift mo-041-preview mo-081-turn mo-081-shift mo-081-preview --limit 0`.
  - Check: `lit-stills-unchanged`: `git diff --exit-code --stat <base> -- docs/apps/moire-observatory/stills
    docs/apps/moire-observatory/stills-lit`.
  - Requirements: FR-007, FR-012; SC-007, SC-008.
  - Depends on: T-054.

## Phase 9: Polish and close (lead)

- [ ] T-R03G2206-056 (lead) Documented declarations and the contract's names.
  - Files: `contracts/interaction.md` and data-model.md of the spec directory, when a name differs.
  - Expected: `documented-decls`: 0 undocumented, and the growth over the 515 of T-001 is listed line by line; every new
    name stands in the contract. The two `documented-api-mo-…` rows prove only that each shared name the game uses is in
    the VisualCore documents.
  - Check: `documented-decls`: `python3 scripts/check_public_api.py --packages
    Packages/ExperiencesRound03/MoireObservatory --baseline .build/r03g2206-mo-api.txt --update`.
  - Check: `documented-api-mo-scene`: `python3 scripts/check_documented_api.py --sources
    Packages/ExperiencesRound03/MoireObservatory/Scene`.
  - Check: `documented-api-mo-experience`: `python3 scripts/check_documented_api.py --sources
    Packages/ExperiencesRound03/MoireObservatory/Experience`.
  - Requirements: FR-012; CLAUDE.md rule 13.
  - Depends on: T-054.
- [ ] T-R03G2206-057 (lead) Both CI mirrors, alone, after the last source change.
  - Files: `.github/workflows/ci.yml` only when a limit is passed.
  - Work: read the filters of groups g and i again from `ci.yml` first: a game may have moved. Then `ci-mirror-i-r2`
    with the argv of `ci-mirror-i` (T-004), then this row.
  - Expected: exit 0 twice, i about 250 … 280 s and g about 220 … 250 s *(estimates)*. Past 432 s a mirror is repeated
    once on an idle machine and the value written into `docs/automatedtesting.md`; past 459 s the game moves to the next
    free letter. Tests are not cut to fit.
  - Check: `ci-mirror-g`: `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhaseGarden`.
  - Requirements: exit gates of spec.md.
  - Depends on: T-054.
- [ ] T-R03G2206-058 (lead) README and testing document.
  - Files: `README.md` (staged as a blob); `docs/automatedtesting.md`.
  - Work: the R03-G22 row and the date; suites, counts, CPU time, the times of both groups, the first simulator row, the
    rule of the removed still folder, lessons.
  - Expected: only facts with a run-check; `git diff --cached` shows this gate's hunks only.
  - Check: `docs`: `python3 scripts/validate_docs.py`.
  - Requirements: CLAUDE.md rules 16 and 17.
  - Depends on: T-055, T-056, T-057.
- [ ] T-R03G2206-059 (lead) The script tests, then the steering check.
  - Files: none.
  - Work: the three script rows alone and one after the other. No build, run-check, tick or ledger write of any gate
    runs beside them.
  - Expected: exit 0 three times with their test counts; the steering check passes.
  - Check: `script-tests-a`: `python3 scripts/test_scripts.py -k '__main__.[A-L]*'`.
  - Check: `script-tests-b`: `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'`.
  - Check: `script-tests-c`: `python3 scripts/test_scripts.py -k 'tool_tests_*'`.
  - Check: `autocreator`: `python3 scripts/validate_autocreator.py`.
  - Requirements: exit gates of spec.md.
  - Depends on: T-058.
- [ ] T-R03G2206-060 (lead) No shared code was changed.
  - Files: none.
  - Work: read `git show --name-only` of every commit of this gate since `<base>` too, because the row sees only commits
    whose subject begins with the gate's name. If a shared fault forces a change, this gate stops, the change gets its
    own VisualCore window with API baseline and reference regression, and plan.md says so.
  - Expected: the row prints nothing; no path of this gate below `External/projectm-ios` or `Vendor/angle`, no
    `project.yml`, registration, scheme or entitlement. It is run again as `-r2` when T-063 appended work.
  - Check: `vc-untouched`: `git log --exit-code --oneline --grep ^R03-G22-06 <base>..HEAD -- Packages/VisualCore
    Packages/VisualCoreRendering`.
  - Requirements: FR-012; constitution II-a; exit gates of spec.md.
  - Depends on: T-055, T-059.
- [ ] T-R03G2206-061 (lead) Read CI; do not wait for it.
  - Files: none.
  - Expected: the state as printed. While the pushed commit has no finished run the tick says "CI read deferred"
    (owner's ruling of 2026-12-26) and claims no green run. A real failure is fixed before the next gate.
  - Check: `ci-read`: `gh run list --workflow ci.yml --branch main --limit 3`.
  - Requirements: exit gates of spec.md.
  - Depends on: T-059.
- [ ] T-R03G2206-062 (lead) Reconcile the documents with the code and write the hand-over into this file.
  - Files: the spec directory; §Hand-over below.
  - Work: fill the table "Measured values" of quickstart.md from the logs. Deviations become dated amendments. The
    hand-over names gate by gate what plan §Risks lists: R03-G22-07 (own shape, cues, assistive wiring), R03-G22-08,
    R03-G22-09, R03-G22-10 (one pacer over levels, 60 frame indices a second, new drawing on the cut, `pacedLength` on
    every frame), X-R03-G22 and the device campaign.
  - Expected: no `RECORD` is left in quickstart.md; §Hand-over holds measured facts and open points, no wish. `docs-r2`
    (the argv of row `docs`) exits 0.
  - Check: none here.
  - Requirements: FR-001 … FR-012.
  - Depends on: T-060, T-061.
- [ ] T-R03G2206-063 (lead) Converge until nothing is appended.
  - Files: `tasks.md` of the spec directory and what the appended tasks name.
  - Work: `/speckit-converge`, then `/speckit-implement` for what it appended, each through its skill, in rounds. A
    change in `MO/Scene` or `MO/SceneTests` repeats the pin run (`interaction-host-4` …); one in a file the simulator
    compiles refreshes the export and repeats `sim-build-27`, `sim-27-base` and the rows that hold it. **A refreshed
    export holds the committed stills**: before `sim-27` runs again its `ios27` folder is removed, as in T-054. Appended
    tasks take the next three-digit numbers.
  - Expected: a last round with nothing appended.
  - Check: none here.
  - Requirements: FR-001 … FR-012; SC-001 … SC-008.
  - Depends on: T-062.
- [ ] T-R03G2206-064 (lead) The close.
  - Files: `README.md` (as a blob); the ledger, through its script only.
  - Work: **R03-G17-06, R03-G18-06 and R03-G19-06 are recorded first**; only this step waits for them. Every row has an
    exit-0 record, `core-reading-old` its exit 1; no pin is "RECORD"; the last pin run is later than the last test edit.
    `planning_index.py build` first if the index is stale, then `catalog` last; `seal`, `record --result pass`, the
    README row with its date, the pre-push scan, push, and `migration_ledger.py next`.
  - Expected: the ledger shows R03-G22-06 pass and names the next gate.
  - Check: `catalog`: `python3 scripts/build_catalog.py --check`.
  - Requirements: FR-001 … FR-012; SC-001 … SC-008.
  - Depends on: T-003, T-063.

## Dependencies and order

- **Free now:** T-001 → T-002, T-003, T-004, T-005; T-006 → T-007; J: T-020 → T-021 → T-022; F: T-023 → T-024 → T-025;
  every draft.
- **After the window commit of R03-G23-06:** T-040 → T-041; T-042 → T-043; T-044; then the two layers below.
- **Host layer:** T-005, T-022, T-025, T-039, T-041 → T-046 → T-047 → T-048.
- **iOS layer and simulator:** T-019, T-036, T-043, T-044, T-045, T-048 → T-049 → T-050 (first row `sim-27-base`) →
  T-051 → T-052 → T-053 → T-054 → T-055.
- **Agent chains** (drafts, each in its own files):
  - A: T-011.
  - B: T-012 → T-014 → T-017 → T-028 → T-034 → T-039.
  - C: T-009 → T-016 → T-027 → T-033 → T-038.
  - D: T-008 → T-010 → T-013 → T-015 → T-026 → T-032 → T-037.
  - E: T-040 → T-041.
  - F: T-023 → T-024.
  - G: T-030 → T-043.
  - H: T-018 → T-019 → T-031 → T-035 → T-036 → T-042.
  - I: T-006 → T-029 → T-044 → T-045.
  - J: T-020 → T-021.
- **Close:** T-055, T-056, T-057 → T-058 → T-059 → T-060, T-061 → T-062 → T-063 → T-064. The three sibling records block
  only the close.
- **Stories:** US1 has no story before it. US2 needs US1's controller. US3 needs US2's selection; its reading and its
  highlight stand alone. US4 needs US3's sky. US5 needs US4's commands; its pacing stands alone.

## Parallel groups

1. At once after T-002: D (T-008), F (T-023), H (T-018), I (T-006, T-045), J (T-020). After the models and the window
   commit E (T-040) and I (T-044). As soon as D's frame stands: B (T-012), C (T-009).
2. As soon as their tests stand: A (T-011), whose `MoireDialID` comes first, and G (T-030). Ten agents in all, the most
   allowed.
3. US1 … US5: B and C write sources while D writes the tests of the same story one step ahead; G, H and I work beside
   them.
4. Alone, always: what §Conventions names. The lead runs these.

## Implementation strategy

- **First increments:** the reading in the Core (T-022) and the highlight on the CPU (T-025).
- **MVP:** US1: turn a dial, lift, one edit, proven by the transcripts of T-013.
- **Increments:** US2 (rows), US3 (readings, depth, camera, highlight), US4 (keys and VoiceOver), US5 (refusals and
  pacing), then the simulator pass and the stills. The gate closes only with all five stories.
- **Early proofs:** the never compiled `pacedLength` (T-002), the worst orders (T-003), the shader digests (T-007), the
  command during a turn (T-047), the unmoved recorded picture (T-050), the flash count (T-051) and the blind look
  (T-053) come before anything that rests on them.

## Traceability

| Requirement | Tasks |
|---|---|
| FR-R03G2206-001 one controller | T-002, T-008, T-010, T-012 … T-014, T-017, T-031, T-034 … T-036, T-047, T-054, T-062 … T-064 |
| FR-R03G2206-002 depth pick | T-002, T-010 … T-012, T-026, T-047, T-054, T-062 … T-064 |
| FR-R03G2206-003 taps | T-002, T-013, T-020 … T-022, T-026 … T-028, T-037, T-047, T-054, T-062 … T-064 |
| FR-R03G2206-004 turning a dial | T-002, T-010, T-011, T-013, T-014, T-037, T-047, T-054, T-062 … T-064 |
| FR-R03G2206-005 button rows | T-002, T-015 … T-019, T-047, T-049, T-054, T-062 … T-064 |
| FR-R03G2206-006 camera | T-002, T-012, T-026, T-028 … T-031, T-036, T-047, T-049, T-050, T-054, T-062 … T-064 |
| FR-R03G2206-007 highlight | T-002, T-003, T-006 … T-009, T-023 … T-025, T-029, T-030, T-042, T-043, T-045, T-049, T-050, T-052 … T-055, T-062 … T-064 |
| FR-R03G2206-008 calm picture | T-002, T-003, T-008, T-009, T-030, T-040 … T-044, T-046, T-048, T-049, T-051, T-054, T-062 … T-064 |
| FR-R03G2206-009 keys | T-002, T-015, T-032 … T-036, T-047, T-049, T-054, T-062 … T-064 |
| FR-R03G2206-010 assistive elements | T-002, T-003, T-032 … T-036, T-047, T-049, T-054, T-062 … T-064 |
| FR-R03G2206-011 refusals and cost | T-002, T-013 … T-015, T-017, T-032, T-034, T-037 … T-039, T-047, T-054, T-062 … T-064 |
| FR-R03G2206-012 replay and evidence | T-002, T-008, T-013, T-032, T-037, T-042, T-047, T-048, T-054 … T-056, T-060, T-062 … T-064 |

| Success criterion | Tasks |
|---|---|
| SC-R03G2206-001 touch transcripts | T-013, T-032, T-037, T-047, T-054, T-063, T-064 |
| SC-R03G2206-002 picks | T-026, T-047, T-054, T-063, T-064 |
| SC-R03G2206-003 sizes and reach | T-003, T-015, T-018, T-032, T-035, T-047, T-054, T-063, T-064 |
| SC-R03G2206-004 camera | T-026, T-029, T-031, T-047, T-050, T-054, T-063, T-064 |
| SC-R03G2206-005 equal cost and refusals | T-013, T-015, T-032, T-037, T-047, T-054, T-063, T-064 |
| SC-R03G2206-006 calm picture | T-003, T-040, T-042, T-044, T-046, T-048, T-051, T-063, T-064 |
| SC-R03G2206-007 highlight and base stills | T-003, T-006, T-007, T-023, T-025, T-029, T-045, T-050, T-052, T-053, T-055, T-063, T-064 |
| SC-R03G2206-008 replay and stills | T-013, T-037, T-042, T-047, T-048, T-054, T-055, T-063, T-064 |

| Scenario | Test | Task |
|---|---|---|
| US1-1 | `turnSendsOneEdit` | T-013 |
| US1-2 | `turnBackSendsNothing` | T-013 |
| US1-3 | `fourPlacesBackCostOneEdit` | T-013 |
| US1-4 | `droppedTurnReturns` | T-013 |
| US2-1, 3 | `valuePressSendsOnce` | T-015 |
| US2-2 | `dialPressSelectsAndSendsNothing` | T-015 |
| US3-1 | `starsWinAtTheirCaps` | T-026 |
| US3-2 | `barsPassThrough` | T-026 |
| US3-3 | `skyTapKeepsTheDial` | T-026 |
| US3-4 | `dragsElsewhereOrbit` | T-026 |
| US3-5 | `fromBehindNoDialIsTaken` | T-026 |
| US4-1, 2 | `candidateMovesAreFree`, `keyAndAccessibilityMatchTouch` | T-032 |
| US4-3 | `accessibilityActionsFollowTheTable`, `elementsAndTheirActions` | T-032, T-035 |
| US4-4 | `skyCursorVisitsMarkedPoints` | T-032 |
| US4-5 | `keyTable`, `accessibilityActionsFollowTheTable` | T-032 |
| US5-1 | `lockedDragExplainsOnceAndOrbits` | T-037 |
| US5-2 | `refusalsAnswerAndKeepTheState` | T-037 |
| US5-3 | `fastestInputKeepsTheGap`, `lastWishRestsInTime`, `fiveCasesStayCalm` | T-040, T-044 |
| US5-4 | `lengthZeroMidBlend`, `reduceMotionMidBlendShowsTheEnd` | T-040, T-042 |
| US5-5 | `theLitDialStandsOut`, `raisedKeepsItsRatio` | T-029, T-023 |

| Edge case or counterexample | Test | Task |
|---|---|---|
| A turn past the end of a dial | `countStopsBeforeAFullTurn` | T-013 |
| A turn over 0 places | `turnBackSendsNothing` | T-013 |
| A press that never moves 10 points | `pressLengthDecides` | T-013 |
| A preview left by keys | `turnReplacesAKeyPreview`, `escapeDropsPreviewThenDial`, `checkJudgesThePlayNotThePreview` | T-013, T-032, T-037 |
| A command during a touch | `commandEndsTheTouch`, `unknownElementChangesNothing` | T-013, T-032 |
| The value that is already set | `valuePressSendsOnce`, `refusalsAnswerAndKeepTheState` | T-015, T-037 |
| A preview after the last edit is spent | `previewAfterTheLastEdit` | T-013 |
| A finished level | `endedPlayExplains` | T-037 |
| A dial behind something | `latticeAgreesWithTheRayTest`, `everyDialByRowAndKey` | T-026, T-015 |
| A dial seen from behind or edge on | `fromBehindNoDialIsTaken`, `ringDirectionAndSideways` | T-026, T-013 |
| Between two dials | `theGapBelongsToADial` | T-026 |
| Two sky points under one finger | `latticeAgreesWithTheRayTest`, `skyCursorVisitsMarkedPoints` | T-026, T-032 |
| A dial, star or point outside the view | `elementsAndTheirActions`, `everyDialByRowAndKey` | T-035, T-015 |
| A change of several dials at once | `oneDialBlendsTheRestCuts` | T-040 |
| Turning during a running change | `fastestInputKeepsTheGap`; `BlendPacerTests` of R03-G23-06 | T-040, §Windows |
| Reduce Motion switched during a change | `lengthZeroMidBlend`, `reduceMotionMidBlendShowsTheEnd` | T-040, T-042 |
| Input with a picture or play of another level | `anotherLevelClears`, `foreignSceneOnlyBlocks` | T-026, T-010 |
| A new level | `newLevelIsACutOfTheSamePacer`, `pictureOfAnotherLevelChangesNothing`, `anotherLevelStartsANewController` | T-040, T-042, T-035 |
| Restored play | `savedDuringATurnEqualsBefore`; the first picture: `BlendPacerTests` | T-013, §Windows |
| Fallback drawing | `lostProgramsPaceAsCutsOnly`, `lengthZeroMidBlend`, `fallbackFollowsTheCamera`, `fallbackShowsTheWholeScene` | T-042, T-040, T-031 |
| A touch during a blend | `blendPicksBothSkies` | T-026 |
| A part whose codes failed | `failedCodesOnlyBlock`, `uncodedDialIsNeverLit` | T-010, T-029 |
| The frame index falls back | `BlendPacerTests` of R03-G23-06 | §Windows |
| A setting the drawing refuses | `refusedSettingKeepsPictureAndLight` | T-042 |
| A forbidden star called a stray one | `aLitForbiddenPointIsAForbiddenStar`, `skyTextsAgreeWithTheCore` | T-020, T-026 |
| Wishes that replace each other; edited settings | `worstOrdersAreReachable`, `worstOrdersStayCalm`, `worstOrdersStayCalmUnderReduceMotion` | T-040, T-044 |
| Counterexample 1, the ticking dial | `fourPlacesBackCostOneEdit`, `touchTranscripts` | T-013 |
| Counterexample 2, the star that reads as another point | `starsWinAtTheirCaps` | T-026 |
| Counterexample 3, the highlight nobody sees | `theLitDialStandsOut`, `picturesForTheBlindLook` | T-029, T-045 |
| Counterexample 4, the trembling hand | `fastestInputKeepsTheGap`, `fiveCasesStayCalmUnderReduceMotion` | T-040, T-044 |

| Run-check row of plan.md | Task |
|---|---|
| `baseline`, `documented-decls-before` | T-001 |
| `pacing-model`, `orders-model`, `frames-model`, `highlight-model` | T-003 |
| `ci-mirror-i` | T-004 |
| `host-build` | T-005 |
| `sim-build-27-digests`, `sim-27-digests` | T-007 |
| `core-reading-old`, `core-reading`, `core-all` | T-022 |
| `look-twin`, `look-pin-line`, `scene-pin-lines`, `scene-records-lines` | T-025 |
| `pacing-host` | T-046 |
| `interaction-host-1`, `interaction-host-2`, `interaction-host-3` | T-047 |
| `host-scene-all`, `cpu-new-suites` | T-048 |
| `type-check-scan`, `release-build`, `no-vc-copy` | T-049 |
| `sim-build-27`, `sim-27-base`, `sim-27-lit` | T-050 |
| `sim-27-pacing` | T-051 |
| `sim-27-look` | T-052 |
| `sim-27` | T-054 |
| `stills-copy-equal`, `lit-stills-unchanged` | T-055 |
| `documented-decls`, `documented-api-mo-scene`, `documented-api-mo-experience` | T-056 |
| `ci-mirror-g` | T-057 |
| `docs` | T-058 |
| `script-tests-a`, `script-tests-b`, `script-tests-c`, `autocreator` | T-059 |
| `vc-untouched` | T-060 |
| `ci-read` | T-061 |
| `catalog` | T-064 |

## Hand-over

Written at T-062.
