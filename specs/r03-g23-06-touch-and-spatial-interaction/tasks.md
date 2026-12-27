# Tasks: R03-G23-06 — Aurora Geode: Touch and spatial interaction

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/interaction.md](contracts/interaction.md), [quickstart.md](quickstart.md),
[checklists/interaction.md](checklists/interaction.md) (40 of 40; its corrections F1 … F12 are in the documents and
bind here)

**Date**: 2026-12-27

**Format**: `- [ ] T-R03G2306-0NN [P] [USn] (owner) title`, then Files, Work, Expected, Check, Requirements and
Depends on. `[P]` runs beside the other owners' open tasks, because it writes other files; `[USn]` names the user
story of spec.md; the owner is the lead or one agent, SOURCES, TESTS, LOOK or VIEW. `T-0NN` is short for
`T-R03G2306-0NN`; FR-0NN and SC-0NN are short for FR-R03G2306-0NN and SC-R03G2306-0NN. Ids are three plain digits,
also for a task that is added later. There are 62 tasks.

**Corrected at analyze, 2026-12-27**: A1 … A16, at the end of plan.md. The largest: `framing-host` counts 43
older tests, not 49; a running blend whose frame difference overflows is over; `sim-27-lit` runs 21 tests; the model
rows can fail; the row `clone-equal-vc` is new. T-003 needs the corrected scripts in the private folder.

**No device and no owner tasks**, so no `[device]` and no `[owner]` label occurs. Latency, feel, VoiceOver and
hardware keyboards on D1 → D2 → D3 belong to the device campaign after ImplementationLock-100 (`guard-device`; D3 is
never updated from iPadOS 26.5). No argv here names a physical destination, and no simulator figure is a device
figure.

**State at tasks time** (HEAD `37cfe1373`, read, not measured by a run-check of this gate):
- `AuroraGeodeCoreTests` holds 176 tests, `AuroraGeodeSceneTests` 74, `AuroraGeodeExperienceTests` 21. The game has
  460 public declarations, 0 undocumented. No commit since the plan's `49f407450` touches its sources.
- The scene tests have no fixture folder and no `resources`; the experience target and its tests do not link
  `VisualCoreUI`. Both come with T-004.
- The VisualCore window of R04-F05 is **still open**: its two commits are in HEAD, its regression and push
  (T-R04F05-043) are not done.
- Group h of `ci.yml` has the filter `AuroraGeode` alone. T-R03G2404-037 moves Snowflake Foundry into it.
- The working tree holds uncommitted hunks of R03-G24-04 in `Package.swift`, in its game's folder and in `README.md`.

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G23-06 --name <name> --timeout 540 --
  <argv>`; the three script-test rows take `--timeout 900`. The names are the rows of plan.md §Run-checks. Each row
  belongs to exactly one task, and its argv is written out there in one line.
  - Argument lists only: no shell wrapper, pipe, redirection or inline script. Relative paths only, also for
    `<export>` and `<clone>`. A new name for every run.
  - Quotes are for the shell. The `|` in a quoted `--filter` value is alternation inside one argument.
  - A rerun takes the next free `-rN`, for a simulator test row also in `--result-name`. Pin reruns take
    `interaction-host-4` and up. A failed record stays.
- **Environment switches.** Two rows need one, each for itself alone; the variable is cleared afterwards and is never
  part of an argv. Without the removal an export of a commit that already holds the stills would be compared with its
  own copy.

  | Row | Switch | Removed before the run |
  |---|---|---|
  | `sim-27-look` | `TEST_RUNNER_VC_WRITE_LOOK=<scratch>/look` | `<scratch>/look` |
  | `sim-27` | `TEST_RUNNER_VC_WRITE_STILLS=<export>/docs/apps/aurora-geode/stills-input/ios27` | that folder of the export |

- **Exit 0 is not enough.**
  - A filter or an `--only-testing` name that matches nothing also exits 0. The tick of every test row quotes each
    line `Test run with <n> tests`. A number smaller than the one named here fails the row; a test added or dropped
    later changes the number here first.
  - The model rows exit 1 on a wrong figure: `flash-bound-start` and `flash-bound-walk` above 5 swings, `frames-model`
    for a frame under 44 points or outside, `arrows-model` above 40 degrees, `flash-near` when a figure of research D2
    does not come out. The tick quotes their last lines all the same.
  - The type-check scan exits 0 with warnings too. Its tick quotes the number of new object files, above 0, and of
    "took … to type-check" lines that name a file of this gate, which must be 0.
- **Ticks:** a box is ticked only after `exit=0` was read in the record, never chained after an unread run. The tick
  names the date, the checks and every count as the log prints it. An agent's report is never evidence.
  `scripts/tick_task.py` commits the whole tree, so ticks go into the commit of their step by hand.
- **No assertion on wall-clock time.** Times are read from the logs and compared by the lead.
- **CPU budget of the four new host suites: 60 seconds** of `user` plus `sys` together, by row `cpu-new-suites`. The
  figure is a limit that was set, not a measurement. Above it a test looks at fewer levels where the documents do not
  ask for all; no criterion is cut.
- **Alone, always:** every build, every test run, the models, the reference regression, the CI mirror, every simulator
  run and every script-test run.
- **`<base>`** is HEAD at T-001, written out as a hash in every argv. One value serves the gate.
- **`<export>`** is this gate's own `git archive HEAD` folder outside the Documents folder, with the built ANGLE
  frameworks cloned into it. Another gate's folder is never removed. Every simulator run of this game starts from it
  on iOS 27.2; iOS 26.5 belongs to X-R03-G23. The only iOS 26 runs here are the two of the reference regression.
- **`<clone>`** is an APFS clone of the working tree outside the Documents folder, made after the window's commit.
- **`<scratch>`** is a folder outside the repository for drafts, briefs and the look pictures.
- **Order:** tests are drafted before the code they prove, from the contract, never from the code. A Swift target
  compiles only as a whole, and the new files name each other's types, so the host drafts of US1 … US5 are installed
  together (T-044) and the iOS drafts together (T-048). Each story's tests are named in its phase and are read there.

### Ownership (one writer per file)

AG is `Packages/ExperiencesRound03/AuroraGeode`, VC is `Packages/VisualCore`; the tasks write paths in full.

| Owner | Files | Tasks |
|---|---|---|
| SOURCES | `VC/Sources/VisualCoreScenes/SphereFraming.swift`, `SphereFramer.swift`; `VC/Sources/VisualCoreParameters/BlendPacer.swift`; `AG/Scene/AuroraGeodePicking.swift`, `AuroraGeodeInteraction.swift`, `AuroraGeodeInputMap.swift` | T-008, T-010, T-015, T-017, T-018, T-020, T-022, T-028, T-033, T-037 |
| TESTS | `VC/Tests/VisualCoreScenesTests/SphereViewTests.swift`; `VC/Tests/VisualCoreParametersTests/BlendPacerTests.swift`; `AG/SceneTests/AuroraGeodePickingTests.swift`, `AuroraGeodeInteractionTests.swift`, `Fixtures/interaction-transcripts.json` | T-007, T-009, T-014, T-016, T-019, T-021, T-027, T-032, T-036 |
| LOOK | `AG/Scene/AuroraGeodeShading.swift`, `AuroraGeodePartCodes.swift`; `AG/SceneTests/AuroraGeodeHighlightTwinTests.swift`; `AG/Experience/AuroraGeodeShaders.swift`, `AuroraGeodeLitDrawing.swift`, `AuroraGeodeGeometryDrawing.swift`; `AG/ExperienceTests/AuroraGeodeHighlightParityTests.swift`, `AuroraGeodePacingFlashTests.swift`, `AuroraGeodeLookPictureTests.swift` | T-005, T-025, T-026, T-029, T-030, T-041 … T-043 |
| VIEW | `AG/Scene/AuroraGeodePicture.swift`; `AG/SceneTests/AuroraGeodePacingTests.swift`; `AG/Experience/AuroraGeodeInputView.swift`, `AuroraGeodeLightStrip.swift`; `AG/ExperienceTests/AuroraGeodeInputTests.swift` | T-023, T-024, T-031, T-034, T-035, T-038 … T-040 |
| Lead | `Packages/ExperiencesRound03/Package.swift`; `docs/api/visualcore-public-api.txt`; `Packages/VisualCore/README.md`; `README.md`, `docs/automatedtesting.md`; `.github/workflows/ci.yml`; `docs/apps/aurora-geode/stills-input/ios27/`; the literals of pin and shader digests; this spec directory | T-001 … T-004, T-006, T-011 … T-013, T-044 … T-062 |

- The four agents and their files are those of plan.md. They draft in `<scratch>`, hand
  each file over separately, and never build, run tests, tick, commit or push. After the install the file is the
  lead's.
- **Other gates write some of the lead's files too.** `Package.swift`, `README.md`, `docs/automatedtesting.md` and
  `ci.yml` are read again before each edit, and only this gate's hunks are staged. `README.md` is staged only as a
  blob of HEAD's text plus this gate's hunk, never with `git add` or `git commit -a`.
- **No existing test file is edited**, so the pin lines cannot move.
- **Rules for every file:** Swift 6 strict concurrency; `///` docs with range, cost and determinism; plain `catch`
  around typed throws; loops instead of nested literals in tests; no clock, random source, absolute path, e-mail- or
  UUID-shaped literal; GL and UIKit code in `#if os(iOS)`; test seams inside `#if DEBUG || VISUALCORE_AUTOMATION`; the
  game's GLSL redefines no `vc_` function. The new suites use Swift Testing, each named like its file; the GL and view
  suites are `@MainActor` and `.serialized`.

### The VisualCore window

- **Opens** only when T-R04F05-043 is ticked: R04-F05 has committed, regressed and pushed its own change. Drafting
  (T-007 … T-010) is free before that; no file below `Packages/VisualCore` is installed.
- **Content:** `SphereView` with its five functions and the framer, `BlendPacer` and `BlendPaint`, their tests, the
  API baseline and the package README. Nothing of the game, nothing of another gate. It is one commit, `<w>` (T-012),
  of its own.
- **Closes** with T-013: the reference regression in two chunks alone on the machine, then the push.
- **Moire Observatory waits for `<w>`, the commit of T-012.** T-R03G2206-040 … 044 start when `<w>` is in HEAD;
  T-R03G2206-046 and all that follows it wait with them. Its lead then reads `BlendPacer.swift` and `BlendPacerTests`
  (T-009) against its own list. A fault that T-013 finds is mended before the push, so its installs are safest after
  T-013.
- **No other window of any gate opens between the first install of T-011 and the push of T-013.**

### Other windows and commits

- **Free now:** T-001 … T-006 and every draft. The commit of T-006 is pushed only when R04-F05 allows a push: no gate
  pushes between its second window commit and its regression.
- Before each install `pgrep -fl 'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing, and `git status
  --short Packages .github` shows no foreign file, or the foreign gate's files are known to build. Nothing is edited
  while a run compiles the working tree.
- **Commits:** by the lead, explicit paths, no trailers, subject beginning with `R03-G23-06`. Each push follows a
  `python3 scripts/prepush_scan.py` whose result was read, never through a pipe. **The commit of T-048 holds iOS files
  and is not pushed before `sim-build-27` exited 0** (T-049).

### RECORD rule

- `pinnedInteractionDigest` starts as "RECORD". While it does, the test prints `PROBE ag-interaction-digest <hex>` and
  passes. Two exit-0 runs on one tree must print the same value, and in both the action lists replayed by the Core,
  the model that knows no controller, must give the same fingerprints. Then the lead writes it, and a third run
  asserts it. The fields `fingerprint` and `replayDigest` of the fixture follow the same rule.
- No commit holds the literal "RECORD" in a source or fixture file.
- A later change of a transcript, the controller or the rules' use resets the pin and repeats the three runs and
  `sim-27`.
- Existing pins are never edited: the look digest, the scene digests, and the five sums of
  `docs/apps/aurora-geode/stills-lit/ios27/SHA256SUMS`. If one moves, the change is wrong, not the pin.

### Fixtures (deterministic)

Read from the stored curriculum at tasks time: the expected side of `levelFactsMatchTheFixture`, not evidence. A light
is written place/aim, aims are 0 east, 2 north, 4 west, 6 south, counterclockwise.

| Level | Size; cuts | Start | Locked | Budget | Target setting | Stored moves | Used for |
|---|---|---|---|---|---|---|---|
| ag-001 | 5 × 4; none | 1.1/0 | none | 5 | 1.2/4 | turn s0 = 4, step s0 = 2 | transcripts, picks, refusals, stills |
| ag-002 | 4 × 4; none | 1.1/6 | none | 4 | 1.1/0 | turn s0 = 0 | flash case 1 |
| ag-010 | 4 × 4; none | 3.2/2 | none | 4 | 3.2/0 | turn s0 = 0 | near camera, counterexample 1 |
| ag-013 | 4 × 5; none | 1.3/7 | none | 4 | 1.3/6 | turn s0 = 6 | flash cases 5 and 6 |
| ag-021 | 5 × 4; none | 2.3/3, 2.2/7 | none | 5 | 2.3/0, 2.2/4 | turn s0 = 0, turn s1 = 4 | transcripts, `occupied`, flash case 4 |
| ag-026 | 4 × 4; none | 2.1/7, 1.2/6 | light 1 | 5 | 3.2/0, 1.2/6 | turn s0 = 0, step s0 = 1 | flash case 2 |
| ag-041 | 7 × 5; 1, 1, 1, 0 | 1.2/7, 1.4/1 | light 0 | 6 | 1.2/7, 3.2/2 | turn s1 = 2, step s1 = 7 twice | transcripts, lock, camera, picks, stills |
| ag-069 | 4 × 4; 1, 0, 0, 1 | 3.2/6, 2.1/7, 1.2/6 | light 1 | 6 | 1.3/7, 2.1/7, 1.2/1 | turn s0 = 7, step s0 = 3, step s0 = 4, turn s2 = 1 | two lights at once are a cut |
| ag-080 | 5 × 5; 2, 1, 0, 1 | 3.4/7, 3.1/3, 1.1/3 | lights 1, 2 | 6 | 2.1/6, 3.1/3, 1.1/3 | turn s0 = 6, step s0 = 5 twice, step s0 = 7 | flash case 5 |
| ag-081 | 8 × 5; 1, 1, 2, 2 | 3.1/3, 7.2/2, 7.4/3 | light 1 | 7 | 2.1/5, 7.2/2, 6.2/7 | turn s0 = 5, step s0 = 4, turn s2 = 7, step s2 = 5, step s2 = 6 | transcripts, picks, stills |
| ag-083 | 5 × 7; 1, 0, 2, 2 | 3.2/1, 2.2/5, 3.5/7 | lights 1, 2 | 7 | 4.6/0, 2.2/5, 3.5/7 | turn s0 = 0, step s0 = 1, step s0 = 2 three times | flash case 3 |
| ag-088 | 7 × 8; 2, 1, 2, 2 | 3.3/1, 1.6/3, 6.2/7 | light 2 | 7 | 3.1/6, 2.6/2, 6.2/7 | turn s0 = 6, step s0 = 5, step s0 = 7, turn s1 = 2, step s1 = 0 | halo, blind look |

- All 100 levels together: 220 lights, 128 of them free, 311 stored moves.
- **From `AuroraGeodeSceneFixtures.swift`** of the same test target, which is not edited: `r03-g23-cx-opposite`
  (impossible) and `r03-g23-wide` (10 × 10, four lights).
- **Transcripts:** `Fixtures/interaction-transcripts.json`, 81 cases (data-model.md §Fixture), viewport 390 × 844,
  synthetic timestamps. "Coordinates are computed once from the level camera, rounded to 0.25 points and stored; the
  test never derives them from the code it tests." The three host cases on commands during a touch and the 13 refusals
  stand in the test.
- **Seeds.** Random series come from a small generator written in the test with the fixed seed 2306. No test uses the
  system's random source.
- **End-to-end scenario:** each transcript runs events → controller → `AuroraGeodePlay` → fingerprint and
  `AuroraGeodeReplay` digest, on the host and on the iOS 27.2 simulator.

### Lessons carried (applied up front)

- The output of a selecting command must carry the new selection: it is made after the command, not in one expression.
- `forget()` comes first, and a test lifts the finger afterwards. It leaves a press on empty space alone, so the
  controller reads `suppressed` before it applies any event (F3).
- An unknown element id is refused before the touch is ended.
- `LitPartDrawing.draw` does not draw a class that is missing in the order. A part's class is set when the parts are
  handed over, so a change of the light must hand them over again.
- `HandlePicker` returns an index only and `ScenePicker` a world distance only. Whoever compares rod and lane projects
  both and measures on the screen.
- With the setup seam `fallbackReason` stands before frame 0; a program that fails when first drawn sets it in
  `render`. Both are tested, and no lit first frame is expected in the first case.
- Pixels of two frames are never compared to find a change of the picture, because the beat moves. The pacer's answers
  are compared instead.
- The older still suites write into the folder of the still switch, so every simulator row but `sim-27` runs with it
  unset.
- A host build does not compile what stands in `#if os(iOS)`. VisualCoreUI does not compile for the Mac, so the host
  sees `AuroraGeodeRowButton`, never `PuzzleSlot`.
- A test that compares a default argument with the same argument written out cannot fail.
- `compare_stills.py` skips a missing `SHA256SUMS` silently: the line that names the checked sums is required.

## Phase 1: Setup

- [X] T-R03G2306-001 (lead) Baselines, before any edit.
  - Files: none.
  - Work: write HEAD down as `<base>`. Read `git log --oneline 49f407450..HEAD` over the paths of row `baseline`, over
    the manifest and over `ci.yml`, and name what moved.
  - Expected: `baseline` prints nothing; below `Packages/VisualCore/Sources` only R04-F05 has moved. `api-before`
    agrees, its count is noted. `documented-decls-before` prints 460 declarations, 0 undocumented. If a source of the
    game moved, the plan is read again before any draft.
  - Check: `baseline`: `git diff --exit-code --stat <base> -- Packages/ExperiencesRound03/AuroraGeode Packages/VisualCore/Sources docs/apps/aurora-geode`
  - Check: `api-before`: `python3 scripts/check_public_api.py`
  - Check: `documented-decls-before`: `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/AuroraGeode --baseline .build/r03g2306-ag-api-before.txt --update`
  - Requirements: exit gates of spec.md.
  - Depends on: nothing. — Verified 2026-12-27: base f62699f09; baseline empty; api-before 6,743 declarations; documented-decls-before 460, 0 undocumented; since 49f407450 only R04-F05 moved below VisualCore/Sources (9 files)
- [ ] T-R03G2306-002 (lead) Freeze the names that cross two agents, compile the one that was never compiled, write the
  four briefs.
  - Files: `specs/r03-g23-06-touch-and-spatial-interaction/contracts/interaction.md` (the sentence on T-002).
  - Work: **the Scene part of `allowsSteps` was compiled at analyze**, with its real body, now
    `!orbit.isNearerThanAuthored`. Left is its iOS caller: in a scratch copy of `<base>` with the contract's stubs it
    hands `allowsSteps ? drawing.pacedLength : 0` to `BlendPacer.paint` with `AuroraGeodePicture.next`;
    the Scene part by `swift build`, the iOS part for the generic simulator. Then each brief names its files, its
    contract section, the research decisions, the fixtures table and the tests of its tasks. A later change goes into
    the contract first.
  - Expected: both scratch builds exit 0; the tick quotes their last lines and says that they prove types only. The
    contract's sentence that names T-002 is replaced by the result. All four agents may draft at once.
  - Check: none here.
  - Requirements: FR-001 … FR-012.
  - Depends on: T-001.
- [ ] T-R03G2306-003 (lead) Repeat the planning models.
  - Files: none.
  - Work: first the corrected `run_bound.py`, `run_frames.py` and `run_arrows.py` of analyze replace those in the
    private folder. Then one row after the other, alone on the machine.
  - Expected: both `flash-bound` rows print at most 5 swings, 2 flashes, for all 100 levels at 36 and 16.
    `flash-near`: near cuts at most 4 swings, a near step 8. `frames-model`: 0 frames under 44 points and 0 outside in
    both windows. `arrows-model`: at most 35.7 degrees. Five times exit 0. All are predictions. If an order above 5
    swings appears, the
    gaps grow in documents and settings before anything is installed.
  - Check: `flash-bound-start`: `python3 -B .autonomy/private/lead-scripts/g2306/run_bound.py 4 0 100 1 start 36,16,0`
  - Check: `flash-near`: `python3 -B .autonomy/private/lead-scripts/g2306/near_model.py`
  - Check: `flash-bound-walk`: `python3 -B .autonomy/private/lead-scripts/g2306/run_bound.py 4 0 100 1 walk 36,16,0`
  - Check: `frames-model`: `python3 -B .autonomy/private/lead-scripts/g2306/run_frames.py`
  - Check: `arrows-model`: `python3 -B .autonomy/private/lead-scripts/g2306/run_arrows.py`
  - Requirements: FR-005, FR-008, FR-010; SC-003, SC-006.
  - Depends on: T-001.
- [X] T-R03G2306-004 (lead) Manifest links and the starter fixture.
  - Files: `Packages/ExperiencesRound03/Package.swift`;
    `Packages/ExperiencesRound03/AuroraGeode/SceneTests/Fixtures/interaction-transcripts.json` (new; `{ "transcripts":
    [], "version": 1 }`; TESTS owns it afterwards).
  - Work: `AuroraGeodeExperience` and `AuroraGeodeExperienceTests` gain `VisualCoreUI` (package `VisualCoreRendering`,
    iOS only), as `PhaseGardenExperience` has it. `AuroraGeodeSceneTests` gains `resources: [.copy("Fixtures")]`. The
    file holds uncommitted hunks of R03-G24-04: only this gate's hunk is staged. Commit.
  - Expected: the package builds with its tests; the staged diff changes these three targets only.
  - Check: `host-build`: `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests`
  - Requirements: plan §Technical Context.
  - Depends on: T-001. — Verified 2026-12-27: host-build exit 0; the manifest diff touches AuroraGeodeSceneTests, AuroraGeodeExperience and AuroraGeodeExperienceTests only
- [ ] T-R03G2306-005 [P] (LOOK) The test that prints the nine recorded shader texts.
  - Files: `Packages/ExperiencesRound03/AuroraGeode/ExperienceTests/AuroraGeodeHighlightParityTests.swift` (new).
  - Work: no log of R03-G23-05 holds digests of the shader texts, so they are printed once before the shaders are
    edited (F4). The suite starts with one test:
    - `baseSourcesHoldNoHighlight`: for each of the nine programs the vertex and the fragment text through
      `ShaderSourcePins.digest`, as `PROBE shader-digest <program> <vertex> <fragment>`; no text holds `u_ag_halo` or
      `u_ag_raise`. With an empty list of literals it only prints; with the nine pairs it compares them.
  - Expected: proven at T-006.
  - Check: none here.
  - Requirements: FR-007; SC-007.
  - Depends on: T-002.
- [ ] T-R03G2306-006 (lead) Print the digests of the shader texts before any shader edit.
  - Files: `Packages/ExperiencesRound03/AuroraGeode/ExperienceTests/AuroraGeodeHighlightParityTests.swift`.
  - Work: install and commit the test alone, export that commit, clone the ANGLE frameworks into the export, build.
    `git diff <base>` over the game's `Experience/` is empty and quoted. Then the nine pairs are written into the test
    as literals; LOOK goes on from that file. All switches are unset. The push waits for R04-F05 (§Other windows and
    commits).
  - Expected: 1 test, nine `PROBE shader-digest` lines. A text that includes shared GLSL would move with it: if
    another gate edits such an include before T-049, the row runs again on a commit without this gate's shader edits.
  - Check: `sim-build-27-digests`: `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action build-for-testing`
  - Check: `sim-27-digests`: `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing AuroraGeodeExperienceTests/AuroraGeodeHighlightParityTests --result-name r03g2306-sim-27-digests`
  - Requirements: FR-007; SC-007.
  - Depends on: T-004, T-005.

## Phase 2: The VisualCore window (blocks the installs of this gate and of R03-G22-06)

- [X] T-R03G2306-007 [P] (TESTS) Tests of the authored view, written first.
  - Files: `Packages/VisualCore/Tests/VisualCoreScenesTests/SphereViewTests.swift` (new).
  - Work: **the file keeps its own copy of the old expressions** with the literals 0.6, 0.35, −1.2, 1.2, 2.2, 0.5, 4,
    1.8 and 0.25 and compares bit patterns. Comparing the default with `view: .standard` proves nothing. Tests:
    - `defaultsKeepTheOldBits`: both `authoredCamera`, both `orbitLimits`, `reframed` and the framer's first orbit and
      camera, called without a view, at aspects 0.2, 0.46, 1 and 2.1 and radii from 0.01 to 250,000, against that
      copy;
    - `standardIsTheOldView`: yaw 0.6, pitch 0.35, range −1.2 … 1.2, as literals;
    - `steepViewsLookWhereTheySay`: yaw 0 with pitch 1.0 and 1.1: the eye computed in the test, yaw range `yaw` ± π;
    - `pitchStopsAtTheRange`: range 0.6 … 1.2, drags far beyond both ends;
    - `badValuesFallBack`: each value not finite gives the standard one; the range is clamped to
      `OrbitCamera.pitchLimit`, the pitch into the range; a range wholly outside the limit; ± 0;
    - `limitsNeverTrap`: `orbitLimits` for every bad view above, both forms: the two `try!` are reached and pass;
    - `reframeKeepsViewAndOffsets`: an orbit turned and zoomed keeps its offsets for a new aspect; one at rest moves
      to the new first view;
    - `framerCarriesItsView`: `view` is stored, `reframe` uses it, distance, near and far do not depend on it.
  - Expected: 8 tests, proven at T-011.
  - Check: none here.
  - Requirements: FR-006; SC-004; checklist F6.
  - Depends on: T-002. — Verified 2026-12-27: 8 tests, pass in framing-host
- [X] T-R03G2306-008 (SOURCES) `SphereView`, five functions and the framer.
  - Files: `Packages/VisualCore/Sources/VisualCoreScenes/SphereFraming.swift`;
    `Packages/VisualCore/Sources/VisualCoreScenes/SphereFramer.swift`.
  - Work: by the contract. `SphereView` with a total `init`: "finite; pitch inside the range; range inside ±
    `OrbitCamera.pitchLimit`". `view: SphereView = .standard` is the last parameter of both `authoredCamera`, both
    `orbitLimits`, `reframed` and `SphereFramer.init`. The old expressions stay as they are; only the constants come
    from the view. `camera(orbit:radius:)`, `authoredDistance`, `adaptedAspect` and `CarrySession.reframe` do not
    change.
  - Expected: T-007 passes at T-011.
  - Check: none here.
  - Requirements: FR-006.
  - Depends on: T-007. — Verified 2026-12-27: framing-host 51 tests; host-other-framers 41, 41 and 47 tests with unchanged pins
- [X] T-R03G2306-009 [P] (TESTS) Tests of the shared pacer with the cases of both games, written first.
  - Files: `Packages/VisualCore/Tests/VisualCoreParametersTests/BlendPacerTests.swift` (new).
  - Work: expected frames come from the table of the contract, never from the pacer. Every test runs with the gaps
    **36/16 and 16/16** where the gap matters, and with **both kinds of `next`**: Moire Observatory's `(wanted,
    true)`, blends of 18 … 27 frames, and Aurora Geode's, which may name a picture between, blends of 22 … 27. Tests:
    - `firstPictureIsACut`: at index 0, at a negative and at a large index;
    - `equalWishHolds`: any number of frames, no gap is used up;
    - `cutThenCutGap`: the next start on frame `cutGap`, not before;
    - `blendRunsToItsEnd`: frames 0 … length − 1 with the length it began with, whatever is wished or passed on the
      way; then `cut(to)` once, or the next start directly;
    - `laterOfGapAndLengthDecides`: 36/16 with 27: next start on frame 36; 16/16 with 27: on frame 27; 16/16 with 9:
      on 16;
    - `newestWishWins`: a wish a frame during a blend and during a gap: only the last is started, none is queued;
    - `nextMayNameAPictureBetween`: a cut to it first, then the blend after `cutGap`;
    - `nextNamingTheShownPictureHolds`: no start, no gap; it is asked again on the next frame;
    - `nextIsAskedOnlyWhenDue`: never during a blend, a gap or at rest;
    - `lengthZeroCuts`: 0 and below, for good and for a while;
    - `lengthZeroInMidBlend`: the running blend plays to its end, then only cuts;
    - `repeatedIndexChangesNothing`: the same index twice and five times, at rest, in a gap and in a blend;
    - `fallingIndexEndsABlend`: `cut(to)`, and `cutGap` counts from that frame;
    - `fallingIndexInAGapHolds`: once and **repeatedly**: `hold`, the gap counts anew, the wish is never drawn at
      once, and it is drawn when the index rises again;
    - `missedFramesAreSkipped`: a blend of which the index jumps over the end;
    - `extremeIndicesDoNotTrap`: `Int.min`, `Int.max` and the way between them, at rest, in a gap and **in a running
      blend**: the difference overflows, the gap is over, and the blend is over with `cut(to)` or the next start;
    - `gapsBelowOneCountAsOne`: 0 and negative;
    - `seededSeriesKeepTheRules`: seed 2306, both gap pairs, both `next`, 2,000 frames each with random wishes,
      lengths and skips: starts obey the gaps, no blend is broken, `shown` is the end of what was answered, the last
      wish comes to rest.
  - Expected: 18 tests, proven at T-011.
  - Check: none here.
  - Requirements: FR-008; SC-006; checklist F5.
  - Depends on: T-002. — Verified 2026-12-27: 18 tests, pass in pacer-host
- [X] T-R03G2306-010 (SOURCES) `BlendPaint` and `BlendPacer`.
  - Files: `Packages/VisualCore/Sources/VisualCoreParameters/BlendPacer.swift` (new).
  - Work: by the contract and its table: "nothing is queued; a blend is never cut short by a wish". The frame
    differences to the last start and to a running blend's start are both taken with overflow reported. No game, no
    ProjectM type and no clock in names or docs
    beyond "a picture".
  - Expected: T-009 passes at T-011.
  - Check: none here.
  - Requirements: FR-008.
  - Depends on: T-009. — Verified 2026-12-27: pacer-host 18 tests
- [X] T-R03G2306-011 (lead) Open the window: install both lifts, prove them and the games that use the framer.
  - Files: `Packages/VisualCore/Sources/VisualCoreScenes/SphereFraming.swift`;
    `Packages/VisualCore/Sources/VisualCoreScenes/SphereFramer.swift`;
    `Packages/VisualCore/Sources/VisualCoreScenes/BoundedOrbit.swift` with its tests (added 2026-12-27);
    `Packages/VisualCore/Sources/VisualCoreParameters/BlendPacer.swift`;
    `Packages/VisualCore/Tests/VisualCoreScenesTests/SphereViewTests.swift`;
    `Packages/VisualCore/Tests/VisualCoreParametersTests/BlendPacerTests.swift`.
  - Work: **first read that T-R04F05-043 is ticked** and that no other gate's window is open. Install, then the rows.
    The existing framing, framer, reframe and carry tests are not edited. Remove `.build/typecheck-vc` first, or the
    scan reports only what it compiles again.
  - Expected: `framing-host`: the 8 new and the 43 older tests (framer 6, framing 8, aspects 7, reframed 4,
    carry 14, twist reframe 4), so 51. `pacer-host`: 18. `visualcore-tests`: no
    failure. `host-other-framers`: Color Vaults, Wavefront Weaver and Photon Orchard keep their pinned transcripts;
    they are a sample, CI runs all games. The scan names no file of the window.
  - Check: `framing-host`: `timeout 540 swift test --package-path Packages/VisualCore --filter 'SphereViewTests|SphereFram|CarrySessionTests|TwistSessionReframe'`
  - Check: `orbit-host`: `timeout 540 swift test --package-path Packages/VisualCore --filter BoundedOrbitTests`
  - Check: `pacer-host`: `timeout 540 swift test --package-path Packages/VisualCore --filter BlendPacerTests`
  - Check: `visualcore-tests`: `timeout 540 swift test --package-path Packages/VisualCore --filter 'VisualCoreParametersTests|VisualCoreScenesTests'`
  - Check: `host-other-framers`: `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'ColorVaultsInteractionTests|WavefrontWeaverInteractionTests|PhotonOrchardInteractionTests'`
  - Check: `type-check-scan-vc`: `timeout 540 swift build --package-path Packages/VisualCore --build-tests --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100`
  - Requirements: FR-006, FR-008; SC-004, SC-006.
  - Depends on: T-008, T-010, T-R04F05-043. — Verified 2026-12-27: orbit-host 12, framing-host 51, pacer-host 18, visualcore-tests 149 and 977, host-other-framers 129 tests; type-check-scan-vc names only Matrix.swift, 1,064 objects
- [X] T-R03G2306-012 (lead) API baseline, package README, and the commit `<w>`.
  - Files: `docs/api/visualcore-public-api.txt`; `Packages/VisualCore/README.md`.
  - Work: `api-update`, then read the diff line by line. The package README gains a section on `BlendPacer` beside the
    other pacers, with the table and the two pairs of gaps, and one on `SphereView` beside `SphereFramer`;
    `SphereView`, `BlendPaint`, `BlendPacer` and `paint` stand there by name. Commit code, tests, baseline and README
    together, nothing else.
  - Expected: one more new line for `BoundedOrbit.isNearerThanAuthored` (added 2026-12-27), and
    exactly six changed lines (both `authoredCamera`, both `orbitLimits`, `reframed`, `SphereFramer.init`)
    and only new lines of the contract, about 14 as the file counts, because it lists no enum case. The two documented
    rows find every name. The tick names the hash: **this commit is what R03-G22-06 waits for.**
  - Check: `api-update`: `python3 scripts/check_public_api.py --update`
  - Check: `api`: `python3 scripts/check_public_api.py`
  - Check: `documented-api-scenes`: `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreScenes`
  - Check: `documented-api-parameters`: `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreParameters`
  - Requirements: CLAUDE.md rule 13; constitution II.
  - Depends on: T-011. — Verified 2026-12-27: commit 57c4c509c; api-update, api and both documented rows exit 0; six changed lines, 14 new
- [X] T-R03G2306-013 (lead) The reference regression, alone; the push; the window is closed.
  - Files: none. `<clone>` is made after `<w>`.
  - Work: `reference-1` in the repository, then `clone-equal-vc`, then `reference-2-x` from the clone. No other build,
    test or simulator run of any gate beside them. Read the
    pre-push scan, then push.
  - Expected: 3 of 3 and 4 of 4 steps, so 7 of 7; `clone-equal-vc` prints nothing. A simulator that failed cold is
    repeated once as `reference-2-x-r2`.
    After any other failure nothing is pushed.
  - Check: `reference-1`: `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean`
  - Check: `clone-equal-vc`: `git diff --no-index --exit-code --stat Packages/VisualCore/Sources <clone>/Packages/VisualCore/Sources`
  - Check: `reference-2-x`: `python3 <clone>/scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26`
  - Requirements: constitution II-a; exit gates of spec.md.
  - Depends on: T-012. — Verified 2026-12-27: reference-1 3 of 3, clone-equal-vc empty, reference-2-x 4 of 4, so 7 of 7; pre-push scan of 7 commits 0 findings; pushed with this commit; the window is closed

**Checkpoint:** both lifts are in HEAD and pushed. The next gate may open its window; Moire Observatory may install.

## Phase 3: Foundational (blocks every story; drafts are free beside the window)

- [ ] T-R03G2306-014 [P] (TESTS) The frame of the interaction tests.
  - Files: `Packages/ExperiencesRound03/AuroraGeode/SceneTests/AuroraGeodeInteractionTests.swift` (new);
    `Packages/ExperiencesRound03/AuroraGeode/SceneTests/Fixtures/interaction-transcripts.json`.
  - Work: the decoder and the rig (level, snapshot, controller, play, tick). Expected values come from the Core alone
    or are written by hand, never from the controller. Tests:
    - `fixtureIsWellFormed`: 81 cases: 20 "touch", 20 "row", 20 "key", 20 "access" and the mixed one on ag-041; `id`
      unique; an unknown version, method, phase or level fails the test;
    - `levelFactsMatchTheFixture`: the fixtures table above, and 128 free lights and 311 stored moves in all;
    - `inputSettingsRefuseOutOfRange`: `touchRadius` 22 … 44, `moveFraction` 0.25 … 1, `highlightGain` 0 … 1,
      `stepGap` 36 … 90, `cutGap` 16 … 60: each below and above, and each double as NaN and infinity; with two bad
      values the first in this order is named; integers are reported as doubles; the reason code is `r3-g23.input`;
      the standard is 22, 0.5, 1.0, 36, 16;
    - `gainFollowsIncreaseContrast`: 1 with it, else `highlightGain`.
  - Expected: proven at T-046.
  - Check: none here.
  - Requirements: FR-001, FR-007, FR-008, FR-012; §Input schema of spec.md.
  - Depends on: T-002.
- [ ] T-R03G2306-015 (SOURCES) Settings, commands and their error.
  - Files: `Packages/ExperiencesRound03/AuroraGeode/Scene/AuroraGeodeInputMap.swift` (new).
  - Work: `AuroraGeodeInputError`, `AuroraGeodeInputSettings`, `AuroraGeodeKeyCommand` by the contract. "The first bad
    value in this order throws `AuroraGeodeInputError(name:value:)` with the reason code `r3-g23.input`. NaN and
    infinity are bad values."
  - Expected: `inputSettingsRefuseOutOfRange` and `gainFollowsIncreaseContrast` pass at T-046.
  - Check: none here.
  - Requirements: FR-007, FR-008; §Input schema of spec.md.
  - Depends on: T-002, T-014.
- [ ] T-R03G2306-016 [P] (TESTS) Tests of picking, sense of turn and frames, written first.
  - Files: `Packages/ExperiencesRound03/AuroraGeode/SceneTests/AuroraGeodePickingTests.swift` (new).
  - Work: the test holds its own projection and its own order of FR-002, the front one of several rods hit included.
    Tests:
    - `controlIndicesRoundTrip`: 2k and 2k + 1 and back for all 220 lights, nil outside the level;
    - `pickIdsAreDisjoint`: rods 16 … 27, lanes 32 … 55, lights 0 … 3 in a list of their own, on `r03-g23-wide`;
    - `pickablesOfEveryLevel`: 100 starts and targets: at most 4 lights, 12 rods and 24 lanes, in the curriculum 3, 9
      and 24; every facet with three lanes, badge or not; curtains, marks, panes, pins, plate, ring and bed never;
    - `elementFramesUseTheElementIds`: 0 … 2n − 1 and the crystal, 8; "move" the ball, "aim" the fan;
    - `latticeAgreesWithTheOrder`: ag-001, 041 and 081 at their start, 390 × 844: the 64 cell centres of an 8 × 8
      lattice over the screen rectangle of the bed name what the own test names, with the level camera, 192 of 192,
      and again at pitch 0.6;
    - `badgesReadTheirFacet`: every badge of the three levels, 3, 8 and 13, at its centre in the level camera; on
      ag-081 at least one of them has a curtain in front by the test's own ray;
    - `freeRodsComeBeforeLockedOnes`: ag-081 at its start, 390 × 844, level camera: a place within 2 points of a rod of
      the locked light 1 and within 22 of a free one names the free light [M: 24 such places on a grid of 3 points];
      where no free rod is within 22 points the locked light is named;
    - `laneWinsATie`: with `AuroraGeodePickables` made by hand: a rod without length on the lane's own point gives equal
      distances and the facet; a nearer rod the fan; a thick rod that the ray hits, whose centre line is farther away
      than the lane, the facet. The lattice cannot show this: none of its 384 points tells the difference [M];
    - `turnFollowsTheSeenSense`: all eight aims, pitch 0.6, 1.0 and 1.2, yaw 0, 90 and 180 degrees: a finger that goes
      counterclockwise as seen from above raises the aim; within 8 points of the centre `lastAim` stays; a full circle
      ends at the first aim;
    - `moveNeedsHalfAStep`: below `moveFraction` lattice steps or below 10 points nil; the eight neighbours by the
      nearest eighth; far past the neighbour the same direction;
    - `unusableViewsPickNothing`: viewport, touch or camera not finite, a viewport of 0: nil, no trap.
  - Expected: 11 tests, proven at T-044.
  - Check: none here.
  - Requirements: FR-002, FR-004, FR-010; SC-002.
  - Depends on: T-002.
- [ ] T-R03G2306-017 (SOURCES) Controls, pickables, pick, direction and aim.
  - Files: `Packages/ExperiencesRound03/AuroraGeode/Scene/AuroraGeodePicking.swift` (new).
  - Work: **`AuroraGeodeControl` is handed over first**, because LOOK and VIEW use it. Then the rest by the contract
    and research D4: `HandlePicker` on the lights, `ScenePicker` on the free rods and only without one on the locked
    ones, `HandlePicker` on the lanes. **The rod's distance is that of the touch to its projected centre line, also
    when the ray hits it**, as in the model and the contract; a lane that is not farther wins. A refusal of a picker
    gives nil.
  - Expected: T-016 passes at T-044.
  - Check: none here.
  - Requirements: FR-002, FR-004, FR-010.
  - Depends on: T-016.
- [ ] T-R03G2306-018 (SOURCES) Types and touch frame of the controller.
  - Files: `Packages/ExperiencesRound03/AuroraGeode/Scene/AuroraGeodeInteraction.swift` (new).
  - Work: `AuroraGeodePreview`, `AuroraGeodeFeedback`, `AuroraGeodeInteractionOutput`; `AuroraGeodeStep.levelView`
    (yaw 0, pitch 1.0, range 0.6 … 1.2); the controller with one `CarrySession<AuroraGeodeTouchPart, Int>` and one
    `SphereFramer` with that view and the centre and radius of the level camera; `init`, `orbit`, `camera`,
    `allowsSteps`, `reframe`, `time`, `cancel`, `previewSetting`, `wantedPicture`, `action`, and `handle`: one pick on
    the first `began`, a reframe only while no finger is down. `session.suppressed` is read before any event is
    applied, `settle()` comes last, and every output is made after the change.
  - Expected: proven by the story tests at T-046. The controller reads no clock, random source or device state.
    `levelRadius` (T-026) and the picture (T-039) are taken from the contract; the file compiles only with theirs, at
    T-044.
  - Check: none here.
  - Requirements: FR-001, FR-002, FR-006, FR-008.
  - Depends on: T-008, T-014, T-015, T-017.

**Checkpoint:** the types stand; the stories can be drafted in parallel.

## Phase 4: US1 — Move and turn a light (P1) — MVP

**Goal:** a light or its fan follows the finger; lifting it costs one edit.

**Independent test:** host transcripts of drags on compiled levels give known action lists and final fingerprints.

- [ ] T-R03G2306-019 [P] [US1] (TESTS) Touch transcripts and the touch while it lasts.
  - Files: `Packages/ExperiencesRound03/AuroraGeode/SceneTests/AuroraGeodeInteractionTests.swift`;
    `Packages/ExperiencesRound03/AuroraGeode/SceneTests/Fixtures/interaction-transcripts.json`.
  - Work: the 20 "touch" cases (ag-001, 021, 041, 081 × half turn; one place; out and back; second finger; orbit, then
    one place) with the free light of the lowest number, and the mixed one on ag-041. `actions` are written by hand
    from the spec. Tests:
    - `touchTranscripts`: all 20: action list, edits and fingerprint;
    - `halfTurnCostsOneEdit`: ag-001, a rod swung to the west: one `turn` to 4, one of 5 edits, the preview shown on
      the way;
    - `pullNorthSolvesTheFirstLevel`: then one `step` in direction 2, and Check ends it as solved;
    - `backToTheStartSendsNothing`: out and back, both kinds: no action, no cue;
    - `droppedDragReturns`: second finger, system cancel and a resize: `previewSetting` is nil again;
    - `pullOutsideIsRefused`: ag-001 to the south: no preview, the step is sent on lifting, `bumpFacet` and its text,
      no edit;
    - `pressLengthDecides`: lifted within 0.3 s it selects, later it does nothing;
    - `dragReplacesAKeyPreview`: and a key's preview does not come back when the drag is dropped;
    - `commandEndsTheTouch`: the mixed case, a key, a button press and an accessibility command each during a drag,
      and the three host cases: Escape during a drag drops it and keeps the selection; Tab during a press on empty
      space selects, and the lift clears nothing; a preview left by keys, then a drag dropped by a second finger,
      leaves none. Return sends nothing, an arrow counts from the value in use, a running camera drag goes on;
    - `previewAfterTheLastEdit`: free to look at, sent and refused on release;
    - `savedDuringADragEqualsBefore`: the play before, during and restored;
    - `witnessesEndSolved`: the stored solutions of the four levels by drags, 2, 2, 3 and 5 edits, then Check.
  - Expected: 12 tests, proven at T-046.
  - Check: none here.
  - Requirements: FR-001, FR-003, FR-004, FR-011, FR-012; SC-001, SC-005, SC-008.
  - Depends on: T-014.
- [ ] T-R03G2306-020 [US1] (SOURCES) A pull or a swing, its preview and its one edit.
  - Files: `Packages/ExperiencesRound03/AuroraGeode/Scene/AuroraGeodeInteraction.swift`.
  - Work: `.hover` and `.drop` of a free light and its fan: direction and aim measured on the plane of the lights from
    the camera of the touch-down; target nil over the starting value; one action on lifting. `.select` alone does not
    replace a preview left by keys, `.hover` does. `forget()` for a command and for input of another level.
  - Expected: T-019 passes at T-046, its command rows with T-033.
  - Check: none here.
  - Requirements: FR-001, FR-004, FR-011.
  - Depends on: T-018, T-019.

## Phase 5: US2 — Choose the direction on the buttons (P1)

**Goal:** a press picks a control, a second press does the direction.

**Independent test:** button presses give the action lists of the touch transcripts; sizes are measured in the
simulator.

- [ ] T-R03G2306-021 [P] [US2] (TESTS) Tests of the two rows and the 20 row transcripts.
  - Files: `Packages/ExperiencesRound03/AuroraGeode/SceneTests/AuroraGeodeInteractionTests.swift`;
    `Packages/ExperiencesRound03/AuroraGeode/SceneTests/Fixtures/interaction-transcripts.json`.
  - Work: the "row" cases, with "Reset view" for the orbit and the other control of the light for the second finger.
    Tests:
    - `rowContentOfEveryLevel`: 440 control buttons and their eight directions, clockwise from north, 2, 1, 0, 7, 6,
      5, 4, 3: number, kind, lock symbol, set, preview, chosen, label and value in words; no direction row without a
      selection;
    - `controlPressSelectsAndSendsNothing`: also a locked one; the same control keeps a preview, another drops it;
    - `directionPressSendsOnce`: ag-001, "light 1, aim", "west": the action of `halfTurnCostsOneEdit`; with a key's
      preview of another direction exactly the pressed one is sent and the preview is gone; the aim in use is sent and
      refused as `unchanged`;
    - `everyFreeLightByRowAndKey`: all 128 free lights, both kinds, each of the eight directions by a press and by
      arrows with Return: the same single action;
    - `storedSolutionsByTheRows`: 100 levels end solved with 311 edits together.
  - Expected: 5 tests, proven at T-046.
  - Check: none here.
  - Requirements: FR-005, FR-009, FR-011; SC-001, SC-003, SC-005.
  - Depends on: T-019.
- [ ] T-R03G2306-022 [US2] (SOURCES) The content of the rows, `select` and `setDirection`.
  - Files: `Packages/ExperiencesRound03/AuroraGeode/Scene/AuroraGeodeInputMap.swift`;
    `Packages/ExperiencesRound03/AuroraGeode/Scene/AuroraGeodeInteraction.swift`.
  - Work: `AuroraGeodeRowButton`, `AuroraGeodeRows`, `rowOrder`, `rows`, `arrowEighth`, `label`, `value`,
    `previewText`. Every press on a direction is sent, also for a locked light, for the aim in use and after the end;
    the rules refuse. A direction outside 0 … 7 sends nothing.
  - Expected: T-021 passes at T-046.
  - Check: none here.
  - Requirements: FR-001, FR-005, FR-011.
  - Depends on: T-020, T-021.
- [ ] T-R03G2306-023 [P] [US2] (VIEW) Simulator tests of the rows, written first.
  - Files: `Packages/ExperiencesRound03/AuroraGeode/ExperienceTests/AuroraGeodeInputTests.swift` (new).
  - Work: tests:
    - `rowButtonSizes`: 1 … 4 lights at 390, 375 and 320 points, default text size: every button of both rows at least
      44 × 44, none overlap; the height of both rows is a `PROBE` line. At the largest text size the rows wrap and
      nothing is cut off;
    - `rowMarksDoNotNeedColour`: aim in use, preview and chosen differ in shape and in words, also with Increase
      Contrast;
    - `rowIdentifiersAndPresses`: "aurora-geode.lights.slot-0" and "aurora-geode.directions.slot-4" exist, and a press
      gives `select` or `setDirection` once.
  - Expected: they pass at T-053.
  - Check: none here.
  - Requirements: FR-005; SC-003.
  - Depends on: T-002.
- [ ] T-R03G2306-024 [US2] (VIEW) The control row over the direction row.
  - Files: `Packages/ExperiencesRound03/AuroraGeode/Experience/AuroraGeodeLightStrip.swift` (new).
  - Work: `AuroraGeodeLightStrip`: two shared `PuzzleSlotStrip`s, `AuroraGeodeRowButton` turned into `PuzzleSlot`. No
    text and no rule of its own.
  - Expected: T-023 passes at T-053.
  - Check: none here.
  - Requirements: FR-005.
  - Depends on: T-004, T-023.

## Phase 6: US3 — Read the crystal and look around (P1)

**Goal:** a tap says what a light feeds and what a side wants; drags look around; the chosen light is lit.

**Independent test:** taps on fixture points give the expected texts, camera transcripts keep the limits and the
fingerprint.

- [ ] T-R03G2306-025 [P] [US3] (LOOK) Tests of the highlight twin, written first.
  - Files: `Packages/ExperiencesRound03/AuroraGeode/SceneTests/AuroraGeodeHighlightTwinTests.swift` (new).
  - Work: tests:
    - `haloFollowsItsOracle`: 0.40 · gain for a distance of 0.30 … 0.50 from the light's axis, else 0, and the upper
      face of the slab in the colour of the light at that luminance; gains 0.25, 0.5 and 1;
    - `raisedRodsFollowTheirOracle`: rods and signs times 1 + 0.6 · gain, then at most 0.40; "move" raises nothing;
    - `zeroRunsTheOldExpression`: `slab`, `rod` and `sign` at 0 against the test's own copy of the old expression,
      exactly equal;
    - `haloMovesWithTheLight`: x and z at three shares of a step, in both directions;
    - `highlightNeedsControlAndGain`: nil without a control and at gain 0; a picture without a control stores gain 0;
    - `haloStandsOutFromTheFloor`: every light of the 100 starts: contrast to the unlit floor at least 4; the least is
      a `PROBE` line;
    - `levelRadiusIsTheLevelCameras`: 100 levels: the radius reproduces `levelCamera` in target, distance, yaw and
      pitch.
  - Expected: 7 tests, proven at T-044.
  - Check: none here.
  - Requirements: FR-006, FR-007; SC-004, SC-007 (CPU part).
  - Depends on: T-002.
- [ ] T-R03G2306-026 [US3] (LOOK) The highlight of the CPU twin.
  - Files: `Packages/ExperiencesRound03/AuroraGeode/Scene/AuroraGeodeShading.swift`;
    `Packages/ExperiencesRound03/AuroraGeode/Scene/AuroraGeodePartCodes.swift`.
  - Work: `AuroraGeodeHighlight`, `AuroraGeodeStateUniforms.halo`, `AuroraGeodeStep.levelRadius`, which shares one
    expression with `levelCamera`, and the last parameter of `slab`, `rod` and `sign`. At 0 today's expression runs.
  - Expected: T-025 passes at T-044. The files name `AuroraGeodeControl` (T-017) and `AuroraGeodePicture` (T-039), so
    they compile only with them.
  - Check: none here.
  - Requirements: FR-006, FR-007.
  - Depends on: T-017, T-025.
- [ ] T-R03G2306-027 [P] [US3] (TESTS) Tests of readings and camera.
  - Files: `Packages/ExperiencesRound03/AuroraGeode/SceneTests/AuroraGeodeInteractionTests.swift`.
  - Work: tests:
    - `tapsReadAndSendNothing`: light, fan, locked light and facet: reading, selection, no action; the 192 lattice
      points of T-016 as taps send nothing;
    - `facetTapKeepsTheLight`: selection, gain and preview stay; on ag-081 the badge behind a curtain is read;
    - `emptyTapClears`: selection and preview; a double tap returns the view and keeps the play;
    - `facetTextsAgreeWithTheCore`: every facet of all levels at start and target: wanted and received bands, the
      verdict and the names of lights and directions equal `AuroraGeodeCrystal`'s facts; nil for a facet the level
      does not have; no text names a colour alone;
    - `dragsElsewhereOrbit`: from a facet, empty space and a locked light at π/600 a point; the play never changes;
    - `cameraStaysWithinLimits`: ag-041 at 390 × 844 and 844 × 390: every event, a pinch, a resize during a drag; yaw
      0 ± π, pitch 0.6 … 1.2, distance 1.2 … 4 radii, more in portrait;
    - `resetGivesTheLevelCamera`: target, distance, yaw and pitch equal `AuroraGeodeStep.levelCamera` exactly, never
      yaw 0.6 and pitch 0.35; also the first camera before any touch;
    - `anotherLevelClears`: scene or play of another level: nothing selected, picked or sent.
  - Expected: 8 tests, proven at T-046.
  - Check: none here.
  - Requirements: FR-002, FR-003, FR-006; SC-002, SC-004.
  - Depends on: T-021.
- [ ] T-R03G2306-028 [US3] (SOURCES) Readings, taps, the orbit and another level.
  - Files: `Packages/ExperiencesRound03/AuroraGeode/Scene/AuroraGeodeInputMap.swift`;
    `Packages/ExperiencesRound03/AuroraGeode/Scene/AuroraGeodeInteraction.swift`.
  - Work: `facetText`, `verdictText` over `AuroraGeodeCrystal`, own words, the Core's facts, no second rule; `.select`
    of light, fan and facet; `.empty`; orbit, pinch and reset; the facet cursor, which is never put out; the clearing
    on a foreign level.
  - Expected: T-027 passes at T-046.
  - Check: none here.
  - Requirements: FR-003, FR-006.
  - Depends on: T-022, T-027.
- [ ] T-R03G2306-029 [P] [US3] (LOOK) Highlight parity on the GPU, written first.
  - Files: `Packages/ExperiencesRound03/AuroraGeode/ExperienceTests/AuroraGeodeHighlightParityTests.swift`.
  - Work: beside `baseSourcesHoldNoHighlight` (T-005), which now compares its nine literals, tests:
    - `recordedStillsStayByteEqual`: nothing selected, the snapshot's authored camera, 256 × 256: the five sums of
      `stills-lit/ios27/SHA256SUMS`, on iOS 27 only;
    - `clearedHighlightRestoresThePicture`: before a highlight and after it was cleared, byte-equal;
    - `everyLightMatchesItsTwin`: ag-001, 041, 081 and 088 at their start, every light in turn, "move" and "aim",
      without the glow, within 2/255;
    - `haloIsSeenAtEveryLight`: contrast at least 4 and at least 60 changed pixels at 256 × 256 for each of these
      lights, round the selected light and round no other; the least of both is a `PROBE` line;
    - `highlightDuringAStep`: three shares of a step with the light selected: the halo is at the drawn place, the
      class is in the order of both snapshots;
    - `highlightClassesAreTheirOwn`: 10 and 11 build in every slot, class 9 and stride · count do not, no class of a
      pin or an existing part is met;
    - `uniformVectorsOfTheNewPrograms`: at most 32, printed *(predicted 26 and 16)*;
    - `litAndFlatShareTheCamera`: after an orbit, before and after the programs are lost, both drawings use the same
      camera; with none set both keep their recorded pictures.
  - Expected: 9 tests with T-005's; they pass at T-049.
  - Check: none here.
  - Requirements: FR-006, FR-007; SC-004, SC-007.
  - Depends on: T-006.
- [ ] T-R03G2306-030 [US3] (LOOK) Programs 10 and 11, the highlight and one camera.
  - Files: `Packages/ExperiencesRound03/AuroraGeode/Experience/AuroraGeodeShaders.swift`;
    `Packages/ExperiencesRound03/AuroraGeode/Experience/AuroraGeodeLitDrawing.swift`;
    `Packages/ExperiencesRound03/AuroraGeode/Experience/AuroraGeodeGeometryDrawing.swift`.
  - Work: contract §AuroraGeodeExperience. Program 10 is the slab's text with `uniform highp vec4 u_ag_halo;`, 11 the
    fan's with `uniform mediump vec4 u_ag_raise;`, one insertion each; the nine texts stay. `slotStride` becomes 12,
    and its doc comments with it. The two are constants beside `AuroraGeodeProgram` with a table of their own that
    `programSource(classIndex:)` also looks in; number 9 stays unknown. `setHighlight` **hands the parts over again
    when a lit class changes**, and `drawOrder` names the same class in both snapshots. `pacedLength`; `setCamera` of
    the flat drawing, reached from the lit one on every change and when `unlitDrawing()` makes a fallback.
  - Expected: T-029 passes at T-049.
  - Check: none here.
  - Requirements: FR-006, FR-007, FR-008.
  - Depends on: T-006, T-026, T-029.
- [ ] T-R03G2306-031 [P] [US3] (VIEW) Simulator tests of view and camera, written first.
  - Files: `Packages/ExperiencesRound03/AuroraGeode/ExperienceTests/AuroraGeodeInputTests.swift`.
  - Work: tests:
    - `viewFeedsTheController`: synthetic touches through `AuroraGeodeInputView` give the actions of the host
      transcript;
    - `stepIsPickedWhereItLeads`: in the middle of a step the pick uses `litContent`, the setting the step goes to;
    - `fallbackFollowsTheCamera`: the camera set before and after the programs are lost, and after each event of a
      camera transcript.
  - Expected: they pass at T-053.
  - Check: none here.
  - Requirements: FR-001, FR-002, FR-006; SC-004.
  - Depends on: T-023.

## Phase 7: US4 — Play without touch (P1)

**Goal:** every light, direction and facet by keys and by assistive actions, at the same cost.

**Independent test:** key and accessibility transcripts equal the touch transcripts action by action.

- [ ] T-R03G2306-032 [P] [US4] (TESTS) Key and accessibility transcripts, elements, frames and arrows.
  - Files: `Packages/ExperiencesRound03/AuroraGeode/SceneTests/AuroraGeodeInteractionTests.swift`;
    `Packages/ExperiencesRound03/AuroraGeode/SceneTests/Fixtures/interaction-transcripts.json`.
  - Work: the 20 "key" and 20 "access" cases, with the partners of SC-005: "Reset view" for the orbit; Escape by key
    and the other control of the light by assistive action for the second finger. Tests:
    - `keyRowAndAccessMatchTouch`: 20 of 20 each: identical action lists, edits and fingerprints;
    - `keyTable`: 13 bindings, no key twice, each command's effect;
    - `candidateMovesAreFree`: ag-001: → four times and Return: one `turn` to 4; "move" and → once: north, and Return
      sends it; ← starts a move at north-west; arrows wrap, an aim's preview is none at the aim in use, a move's never
      goes back to none;
    - `keysWithoutASelection`: →, ← and Return announce "Select a light first"; Return without a preview reads and
      sends nothing;
    - `selectionCyclesThroughLockedLights`: Tab from nothing gives light 0's "aim", ⇧Tab the last "move";
    - `facetCursorVisitsEverySide`: F, ⇧F and the "Crystal" element, wrapping;
    - `escapeDropsPreviewThenSelection`: in this order;
    - `accessibilityActionsFollowTheTable`: adjust, activate, "Set" and the four history actions; a locked light is
      static text with the history actions; one adjustment sends nothing; focus alone changes nothing;
    - `unknownElementChangesNothing`: during a drag: the drag goes on, and the output equals the idle one;
    - `elementFramesAreLargeEnough`: 100 levels, start and every setting of the stored solutions, 390 × 844 and 844 ×
      390: 2,413 frames in each window, all at least 44 × 44 points and inside it; overlaps are a `PROBE` line;
    - `arrowsFollowTheCamera`: 8 directions, yaws 0, 45 … 315 degrees and 22 on either side, pitch 0.6, 1.0 and 1.2:
      at most 40 degrees from the drawn direction, eight different arrows; the largest angle is a `PROBE` line.
  - Expected: 11 tests, proven at T-046.
  - Check: none here.
  - Requirements: FR-005, FR-009, FR-010, FR-011, FR-012; SC-001, SC-003, SC-005.
  - Depends on: T-027.
- [ ] T-R03G2306-033 [US4] (SOURCES) Bindings, elements, `command` and `accessibility`.
  - Files: `Packages/ExperiencesRound03/AuroraGeode/Scene/AuroraGeodeInputMap.swift`;
    `Packages/ExperiencesRound03/AuroraGeode/Scene/AuroraGeodeInteraction.swift`.
  - Work: `bindings` with `SceneHistoryCommandMap`, `controls`, `crystalElementID` 8, `selectLightFirst`. The element
    id is looked up before anything else; then `forget()`, then the command on what is left, by data-model.md §State
    changes. `clear` asks first whether this step dropped a carry. Undo, redo, restart and check drop the preview and
    send one action.
  - Expected: T-032 passes at T-046.
  - Check: none here.
  - Requirements: FR-001, FR-009, FR-010, FR-011.
  - Depends on: T-028, T-032.
- [ ] T-R03G2306-034 [P] [US4] (VIEW) Simulator tests of elements and keys, written first.
  - Files: `Packages/ExperiencesRound03/AuroraGeode/ExperienceTests/AuroraGeodeInputTests.swift`.
  - Work: tests:
    - `elementsAndTheirActions`: order, labels, values, traits and actions of ag-041, grown frames, "Reset view" only
      while the camera is moved, an element outside the view is absent;
    - `keyCommandsReachTheController`: every binding has a title and arrives once;
    - `anotherLevelStartsANewController`: selection and preview are gone, the view is the level camera.
  - Expected: they pass at T-053.
  - Check: none here.
  - Requirements: FR-001, FR-009, FR-010; SC-003.
  - Depends on: T-031.
- [ ] T-R03G2306-035 [US4] (VIEW) The input view.
  - Files: `Packages/ExperiencesRound03/AuroraGeode/Experience/AuroraGeodeInputView.swift` (new).
  - Work: `AuroraGeodeInputView` over `SceneInteractionView`; the three conformances of the contract; identifier
    "aurora-geode-input"; `title(_:)` for each command. No rule and no text of its own.
  - Expected: T-031 and T-034 pass at T-053.
  - Check: none here.
  - Requirements: FR-001, FR-006, FR-009, FR-010.
  - Depends on: T-004, T-034.

## Phase 8: US5 — Clear answers and a calm picture (P2)

**Goal:** every refusal is explained; the picture never flashes.

**Independent test:** one transcript per refusal reason; host series and simulator frames of the fastest and the worst
input.

- [ ] T-R03G2306-036 [P] [US5] (TESTS) Refusals, texts and the pinned digest.
  - Files: `Packages/ExperiencesRound03/AuroraGeode/SceneTests/AuroraGeodeInteractionTests.swift`;
    `Packages/ExperiencesRound03/AuroraGeode/SceneTests/Fixtures/interaction-transcripts.json`.
  - Work: tests:
    - `refusalsAnswerAndKeepTheState`: the 13 cases of SC-005, all eleven reasons: cue, text, equal fingerprint,
      preview dropped, no retry;
    - `lockedDragExplainsOnceAndOrbits`: ag-041, light 0 and its fan: `lockSource`, "Light 1 is locked", once; the
      arrow gives the same;
    - `endedPlayExplains`: solved and impossible: drag and arrow, on a locked light too, give the text of `levelEnded`
      once; the view turns only from the locked light;
    - `acceptedActionsAreRead`: every sentence of §Replay for an edit, undo, redo, restart, the three checks and a
      candidate, also "not possible there";
    - `checkJudgesThePlayNotThePreview`: a solved preview and Space: "Not solved yet";
    - `nonFiniteEventsChangeNothing`: place and time;
    - `transcriptsReplayAndDigestIsPinned`: all 81 twice with equal outputs, the action lists replayed by the Core,
      one digest over all in file order; §RECORD rule.
  - Expected: 7 tests; the suite then holds 47. They pass at T-046.
  - Check: none here.
  - Requirements: FR-003, FR-004, FR-011, FR-012; SC-001, SC-005, SC-008.
  - Depends on: T-032.
- [ ] T-R03G2306-037 [US5] (SOURCES) The texts, `accepted` and `rejected`.
  - Files: `Packages/ExperiencesRound03/AuroraGeode/Scene/AuroraGeodeInputMap.swift`;
    `Packages/ExperiencesRound03/AuroraGeode/Scene/AuroraGeodeInteraction.swift`.
  - Work: `lockedText`, `refusalText`, `commitText`, `impossibleText` by the refusal table; `SceneAnnouncements`
    wherever a shared text fits; `.finished`, never the shared solved text. No retry, no change of the play; a refused
    edit drops its preview.
  - Expected: T-036 passes at T-046.
  - Check: none here.
  - Requirements: FR-011.
  - Depends on: T-033, T-036.
- [ ] T-R03G2306-038 [P] [US5] (VIEW) Tests of this game's pictures through the shared pacer, written first.
  - Files: `Packages/ExperiencesRound03/AuroraGeode/SceneTests/AuroraGeodePacingTests.swift` (new).
  - Work: expected frames come from the rules alone. The machine itself is tested by T-009. Tests:
    - `fastestInputKeepsTheGaps`: 180 frames, a new wish at every frame: values of one light, of two lights,
      selections, gains, levels and all mixed, with lengths 0, 22 and 27: no start less than 36 frames after a step's
      start or 16 after a cut, no step broken off;
    - `lastWishRestsInTime`: at most 36 frames for light, gain, level or several lights, 63 for one light's setting,
      79 with another control lit; the largest is a `PROBE` line;
    - `onlyOneLightSteps`: one light by place or by aim steps; two lights cut, among them the restart of ag-069;
      another level cuts;
    - `newLightIsACutBeforeTheStep`: the shown setting with the wanted light, the step 16 frames later;
    - `lengthZeroCutsBothTogether`: light and setting in one cut;
    - `gainWithoutAControlIsNoChange`: stored as 0;
    - `lengthZeroInMidStep`: the step plays to its end, then only cuts, until the length is back;
    - `nearCameraOnlyCuts`: the controller's camera at 1.2 radii: `allowsSteps` is false and every answer a cut; at
      the level camera's distance and pitch 0.6, and farther away, a change of one light is a step; true again exactly
      after a reset. An orbit turned at 844 × 390 and reframed to 390 × 844: false until the reset; one at rest: true;
    - `newLevelIsACutOfTheSamePacer`: until the cut the old level is answered.
  - Expected: 9 tests; they pass at T-045.
  - Check: none here.
  - Requirements: FR-008; SC-006 (host part).
  - Depends on: T-002.
- [ ] T-R03G2306-039 [US5] (VIEW) The picture and its rule for a step.
  - Files: `Packages/ExperiencesRound03/AuroraGeode/Scene/AuroraGeodePicture.swift` (new).
  - Work: `AuroraGeodePicture` with `pacer(_:)` and `next(shown:wanted:length:)` by the table of the contract. "Gain 0
    without a control." No pacer, no gap and no frame number of its own.
  - Expected: T-038 passes at T-045.
  - Check: none here.
  - Requirements: FR-008.
  - Depends on: T-010, T-017, T-038.
- [ ] T-R03G2306-040 [P] [US5] (VIEW) Simulator tests of `show` and the stills, written first.
  - Files: `Packages/ExperiencesRound03/AuroraGeode/ExperienceTests/AuroraGeodeInputTests.swift`.
  - Work: tests:
    - `showFollowsThePacer`: hold changes nothing, a cut is `update` with `setHighlight`, a blend `setStep` with
      `undo: false`;
    - `refusedSettingKeepsPictureAndLight`: `sceneReason` is set;
    - `pictureOfAnotherLevelChangesNothing`: cut and blend;
    - `reduceMotionInMidStepShowsTheEnd`: at once, `pacedLength` 0;
    - `lostProgramsPaceAsCutsOnly`: with `failSetupForTesting` the length is 0 from the first frame on; with
      `failAfterBuildsForTesting` set to the builds made so far, the first light ever lit in this drawing (a later one
      may be a spare and builds nothing) fails in `render` and the length
      is 0 from the next call; in both the edits reach the flat drawing as cuts only;
    - `inputStills`: ag-001, 041 and 081, each `-aim`, `-move` and `-preview`: 256 × 256, gain 1.0, level camera, the
      level's start, at rest, free light with the lowest number; the preview is the first step of the stored solution.
      Written only when the switch names a folder; the digests are printed.
  - Expected: 6 tests; the suite then holds 15. They pass at T-053.
  - Check: none here.
  - Requirements: FR-007, FR-008, FR-012; SC-006, SC-008.
  - Depends on: T-034.
- [ ] T-R03G2306-041 [US5] (LOOK) `show`.
  - Files: `Packages/ExperiencesRound03/AuroraGeode/Experience/AuroraGeodeLitDrawing.swift`.
  - Work: by the contract: nothing, `update` with `setHighlight`, or `setStep(…, undo: false)`. A refused setting
    leaves the light as it was; a picture of another level changes nothing.
  - Expected: T-040 passes at T-053.
  - Check: none here.
  - Requirements: FR-007, FR-008.
  - Depends on: T-030, T-040.
- [ ] T-R03G2306-042 [P] [US5] (LOOK) The six flash cases, the near camera and the old gaps.
  - Files: `Packages/ExperiencesRound03/AuroraGeode/ExperienceTests/AuroraGeodePacingFlashTests.swift` (new).
  - Work: the table of SC-006 as it stands: 180 frames at 128 × 128, level camera, first quality tier, gain 1, the
    glow on, the beat from index 0, through `BlendPacer` and `show`; `FlashCounter`, 8 × 8 regions, every 60-frame
    window. Cases 1 … 5 are played in a loop, the state before the arrow at rest first, the pictures given to the
    pacer directly, each on the first frame the rule allows. Case 6 is a seeded walk over legal edits with changing
    selections on ag-013. Tests:
    - `sixCasesStayCalm`: at most 2 flashes each; the starts in the pacer's answers equal the rule; the largest region
      change over cases 1 … 5 is at least 0.1 and a `PROBE` line;
    - `sixCasesStayCalmUnderReduceMotion`: the same with cuts only;
    - `nearCameraStaysCalm`: case 2 once at 1.2 radii and pitch 0.6: every change a cut, at most 2 flashes;
    - `oldGapsForTheRecord`: case 2 with a `BlendPacer` of 30 and 12, which the settings refuse: the count is a
      `PROBE` line *(predicted 3)* and is not asserted.
    In all of them the most swings of one region in a window are a `PROBE` line: the bound has no spare swing.
  - Expected: 4 tests; they pass at T-050.
  - Check: none here.
  - Requirements: FR-008; SC-006.
  - Depends on: T-002, T-003.
- [ ] T-R03G2306-043 [P] [US5] (LOOK) The pictures of the blind look.
  - Files: `Packages/ExperiencesRound03/AuroraGeode/ExperienceTests/AuroraGeodeLookPictureTests.swift` (new).
  - Work: ag-088 at its start, gain 1.0, with the glow, level camera, "move" selected. Test:
    - `picturesForTheBlindLook`: its three lights, each at 256 × 256 and at 390 × 844: six different pictures. **The
      test, the log and this file must not tell the order**: `look-1` … `look-3` are the small, `look-4` … `look-6`
      the tall ones, each group sorted by the SHA-256 of its files; if both groups then have the same order of lights,
      the tall one is reversed. The key goes to `key/key.txt` below the same folder and is not printed. Without the
      switch the pictures are drawn and checked for being different, and nothing is written.
  - Expected: 1 test; it passes at T-051.
  - Check: none here.
  - Requirements: FR-007; SC-007.
  - Depends on: T-002.

## Phase 9: Install, measure and pin (lead)

- [ ] T-R03G2306-044 (lead) Install the host layer; prove picking and the highlight on the CPU.
  - Files: `Packages/ExperiencesRound03/AuroraGeode/Scene/AuroraGeodePicking.swift`;
    `Packages/ExperiencesRound03/AuroraGeode/Scene/AuroraGeodeInteraction.swift`;
    `Packages/ExperiencesRound03/AuroraGeode/Scene/AuroraGeodeInputMap.swift`;
    `Packages/ExperiencesRound03/AuroraGeode/Scene/AuroraGeodePicture.swift`;
    `Packages/ExperiencesRound03/AuroraGeode/Scene/AuroraGeodeShading.swift`;
    `Packages/ExperiencesRound03/AuroraGeode/Scene/AuroraGeodePartCodes.swift`;
    `Packages/ExperiencesRound03/AuroraGeode/SceneTests/AuroraGeodePickingTests.swift`;
    `Packages/ExperiencesRound03/AuroraGeode/SceneTests/AuroraGeodeInteractionTests.swift`;
    `Packages/ExperiencesRound03/AuroraGeode/SceneTests/AuroraGeodePacingTests.swift`;
    `Packages/ExperiencesRound03/AuroraGeode/SceneTests/AuroraGeodeHighlightTwinTests.swift`;
    `Packages/ExperiencesRound03/AuroraGeode/SceneTests/Fixtures/interaction-transcripts.json`.
  - Work: compare every cross reference with the frozen list first. A test that contradicts the code is decided by
    spec and contract, and the tick says why.
  - Expected: `picking-host`: 11 tests, 192 of 192 points at each of the two cameras, 24 of 24 badges. `look-twin`: 7
    tests, least contrast at least 4 *(predicted 4.48)*. The pin lines are those of `<base>`. **No highlighted GL run
    of this gate comes before `look-twin` exited 0.**
  - Check: `picking-host`: `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodePickingTests`
  - Check: `look-twin`: `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeHighlightTwinTests`
  - Check: `look-pin-line`: `python3 scripts/compare_line_range.py <base> Packages/ExperiencesRound03/AuroraGeode/SceneTests/AuroraGeodeLookTests.swift 84 84`
  - Check: `scene-pin-lines`: `python3 scripts/compare_line_range.py <base> Packages/ExperiencesRound03/AuroraGeode/SceneTests/AuroraGeodeSceneTests.swift 62 154`
  - Requirements: FR-002, FR-004, FR-007, FR-010; SC-002, SC-007 (CPU part).
  - Depends on: T-004, T-013, T-026, T-037, T-039.
- [ ] T-R03G2306-045 (lead) Run the pacing tests.
  - Files: `Packages/ExperiencesRound03/AuroraGeode/SceneTests/AuroraGeodePacingTests.swift`.
  - Expected: 9 tests; no start nearer than 36 or 16 frames, no wish older than 79, no step from near.
  - Check: `pacing-host`: `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodePacingTests`
  - Requirements: FR-008; SC-006.
  - Depends on: T-044.
- [ ] T-R03G2306-046 (lead) Run the transcripts and pin the digest.
  - Files: `Packages/ExperiencesRound03/AuroraGeode/SceneTests/AuroraGeodeInteractionTests.swift`;
    `Packages/ExperiencesRound03/AuroraGeode/SceneTests/Fixtures/interaction-transcripts.json`.
  - Work: run 1 and run 2 on one tree, one after the other; only when both print one digest and equal action lists,
    which the Core as the independent model replays, are the values written; run 3 asserts them.
  - Expected: three runs of 47 tests and one digest; the log shows 81 cases, 128 free lights, 311 edits, 13 of 13
    refusals, 2,413 frames per window with 0 too small and 0 outside, arrows within 40 degrees. A failure is mended in
    the controller, never in the fixture.
  - Check: `interaction-host-1`: `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeInteractionTests`
  - Check: `interaction-host-2`: `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeInteractionTests`
  - Check: `interaction-host-3`: `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeInteractionTests`
  - Requirements: FR-001 … FR-006, FR-009 … FR-012; SC-001 … SC-005, SC-008.
  - Depends on: T-045.
- [ ] T-R03G2306-047 (lead) The whole scene bundle, the CPU time of the new suites, and the commit of the host layer.
  - Files: none.
  - Work: the CPU row runs directly after a build of the same tree and alone. Its lines `real`, `user` and `sys` stand
    at the end of the log.
  - Expected: 74 + 11 + 47 + 9 + 7 = 148 tests, look and scene digests unchanged. `user` plus `sys` of
    `cpu-new-suites` at most 60 s for 74 tests; the figure goes into quickstart.md. Commit, scan, push.
  - Check: `host-scene-all`: `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeSceneTests`
  - Check: `cpu-new-suites`: `/usr/bin/time -p timeout 540 swift test --skip-build --package-path Packages/ExperiencesRound03 --filter 'AuroraGeode(Picking|Interaction|Pacing|HighlightTwin)Tests'`
  - Requirements: FR-008, FR-012; SC-006, SC-008.
  - Depends on: T-046.
- [ ] T-R03G2306-048 (lead) Install the iOS layer and commit it; the push follows the build of T-049.
  - Files: `Packages/ExperiencesRound03/AuroraGeode/Experience/AuroraGeodeShaders.swift`;
    `Packages/ExperiencesRound03/AuroraGeode/Experience/AuroraGeodeLitDrawing.swift`;
    `Packages/ExperiencesRound03/AuroraGeode/Experience/AuroraGeodeGeometryDrawing.swift`;
    `Packages/ExperiencesRound03/AuroraGeode/Experience/AuroraGeodeInputView.swift`;
    `Packages/ExperiencesRound03/AuroraGeode/Experience/AuroraGeodeLightStrip.swift`;
    `Packages/ExperiencesRound03/AuroraGeode/ExperienceTests/AuroraGeodeInputTests.swift`;
    `Packages/ExperiencesRound03/AuroraGeode/ExperienceTests/AuroraGeodeHighlightParityTests.swift`;
    `Packages/ExperiencesRound03/AuroraGeode/ExperienceTests/AuroraGeodePacingFlashTests.swift`;
    `Packages/ExperiencesRound03/AuroraGeode/ExperienceTests/AuroraGeodeLookPictureTests.swift`.
  - Work: read LOOK's shader diff and confirm that no base text changed and that every test seam stands inside its
    `#if`. Remove this game's build folders below `.build-typecheck` first.
  - Expected: no slow expression in a file of this gate, and the number of new object files, above 0, is quoted; the
    scene target builds in Release; `no-vc-copy` lists its file.
  - Check: `type-check-scan`: `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100`
  - Check: `release-build`: `timeout 540 swift build -c release --package-path Packages/ExperiencesRound03 --target AuroraGeodeScene`
  - Check: `no-vc-copy`: `git grep --no-index -L -E -e "(vec3|float|vec2|vec4|int) vc_[A-Za-z]+\(" -- Packages/ExperiencesRound03/AuroraGeode/Experience/AuroraGeodeShaders.swift`
  - Requirements: FR-005 … FR-010; §Non-functional guardrails of spec.md.
  - Depends on: T-024, T-035, T-041, T-042, T-043, T-047.
- [ ] T-R03G2306-049 (lead) Export, build, and prove first that the recorded picture did not move.
  - Files: none.
  - Work: export the committed HEAD anew, clone the ANGLE frameworks into it, both switches **unset**. The tick names
    the exported commit. **`sim-27-base` is the first simulator test row.** If it fails, no later simulator row is
    run.
  - Expected: the build exits 0 (a compile error is mended in the working tree, committed, exported again and built as
    `-r2`), and only then the push. `sim-27-base`: 9 tests, nine texts equal to the literals, five PNGs byte-equal,
    contrast at least 4 and at least 60 pixels. `sim-27-lit`: 21 tests, 3 + 4 + 1 + 5 + 8, all of R03-G23-04 and -05.
  - Check: `sim-build-27`: `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action build-for-testing`
  - Check: `sim-27-base`: `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing AuroraGeodeExperienceTests/AuroraGeodeHighlightParityTests --result-name r03g2306-sim-27-base`
  - Check: `sim-27-lit`: `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing AuroraGeodeExperienceTests/AuroraGeodeStillTests AuroraGeodeExperienceTests/AuroraGeodeLitStillTests AuroraGeodeExperienceTests/AuroraGeodeLitReadableTests AuroraGeodeExperienceTests/AuroraGeodeLookParityTests AuroraGeodeExperienceTests/AuroraGeodeLitSafetyTests --result-name r03g2306-sim-27-lit`
  - Requirements: FR-006, FR-007; SC-004, SC-007.
  - Depends on: T-048.
- [ ] T-R03G2306-050 (lead) The flash count on iOS 27.2, before any picture is judged.
  - Files: none.
  - Work: both switches stay unset.
  - Expected: 4 tests; at most 2 flashes in each of the six cases, moving and with Reduce Motion, and in the near
    case. If a case shows a third, a gap grows, in spec, data model and settings, never the bound; the models,
    `pacing-host`, the pin runs and this row are repeated, and no later simulator row is run before.
  - Check: `sim-27-pacing`: `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing AuroraGeodeExperienceTests/AuroraGeodePacingFlashTests --result-name r03g2306-sim-27-pacing`
  - Requirements: FR-008; SC-006.
  - Depends on: T-049.
- [ ] T-R03G2306-051 (lead) Draw the six pictures of the blind look.
  - Files: none.
  - Work: remove `<scratch>/look`, set the switch for this row alone, clear it afterwards. Move the folder `key` out
    of `look` unread. The still switch stays unset.
  - Expected: 1 test; `look-1.png` … `look-6.png`, dated by this run, nothing else in the folder. The key stays
    unread.
  - Check: `sim-27-look` (with `TEST_RUNNER_VC_WRITE_LOOK=<scratch>/look`): `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing AuroraGeodeExperienceTests/AuroraGeodeLookPictureTests --result-name r03g2306-sim-27-look`
  - Requirements: FR-007; SC-007.
  - Depends on: T-050.
- [ ] T-R03G2306-052 (lead) The blind look, before any still exists.
  - Files: `specs/r03-g23-06-touch-and-spatial-interaction/quickstart.md` (the answers).
  - Work: by the order of SC-007. A person or a fresh agent who has seen neither this file, the test, the log nor the
    key gets this order and nothing else. An agent's order also says: open these six files only, search nothing, run
    nothing. The lead reads the list of what it opened; any other file makes the look void, and another looker is
    asked.
    - **Shown:** the six files, one after the other, each in full size. No unselected picture beside them.
    - **Told:** "Three lights hang in a crystal. In each picture one of them is selected. Say which one, by its place
      in the picture, how sure you are, and by what you saw it."
    - **Not told:** that the mark is a ring on the floor, how often each light comes, this specification, or that a
      wrong answer has consequences.
    - The six answers are written down in full first; only then is the key opened and compared.
  - Expected: six of six. The words go into quickstart.md and into the tick. **A wrong or an unsure answer counts as
    wrong: no still is taken.** The selection shape of R03-G23-07 is brought forward as a new task with the next free
    number, spec and plan are amended, and T-049 … T-052 run again with new pictures and another looker. The gain is
    not raised.
  - Check: none here.
  - Requirements: FR-007; SC-007.
  - Depends on: T-051.
- [ ] T-R03G2306-053 (lead) Transcripts, view, rows and stills on iOS 27.2.
  - Files: none.
  - Work: remove the export's folder `docs/apps/aurora-geode/stills-input/ios27` if it exists and make it empty, set
    the switch for this row alone, clear it afterwards. Copy the pictures out before the export is refreshed: a
    refresh deletes them.
  - Expected: 47 host-shared tests with the host's digest and 15 of the input suite, 0 failures; nine stills, each
    newer than the start of the run; the interaction's `PROBE` lines equal run 3 of T-046.
  - Check: `sim-27` (with `TEST_RUNNER_VC_WRITE_STILLS=<export>/docs/apps/aurora-geode/stills-input/ios27`): `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing AuroraGeodeSceneTests/AuroraGeodeInteractionTests AuroraGeodeExperienceTests/AuroraGeodeInputTests --result-name r03g2306-sim-27`
  - Requirements: FR-001 … FR-012; SC-001, SC-003 … SC-006, SC-008.
  - Depends on: T-052.
- [ ] T-R03G2306-054 (lead) Look at the nine stills; only then copy and commit.
  - Files: `docs/apps/aurora-geode/stills-input/ios27/` (nine PNGs, `SHA256SUMS` by `shasum -a 256`).
  - Work: each still in full size beside the unselected lit still of its level. Look for a halo round another light, a
    rod or sign of the chosen fan that stayed dark, a halo hidden under a pane, and a preview that does not stand at
    its place.
  - Expected: nine stills at 0/255 against the freshly drawn ones, sums ok, the earlier stills untouched. One sentence
    per picture goes into research.md. A dark or missing piece is a finding for T-026 and T-030, not a remark.
  - Check: `stills-copy-equal`: `python3 scripts/compare_stills.py --a docs/apps/aurora-geode/stills-input/ios27 --b <export>/docs/apps/aurora-geode/stills-input/ios27 --ids ag-001-aim ag-001-move ag-001-preview ag-041-aim ag-041-move ag-041-preview ag-081-aim ag-081-move ag-081-preview --limit 0`
  - Check: `lit-stills-unchanged`: `git diff --exit-code --stat <base> -- docs/apps/aurora-geode/stills docs/apps/aurora-geode/stills-lit`
  - Requirements: FR-007, FR-012; SC-007, SC-008.
  - Depends on: T-053.

## Phase 10: Polish and close (lead)

- [ ] T-R03G2306-055 (lead) Documented declarations and the contract's names.
  - Files: `contracts/interaction.md` and data-model.md of the spec directory, when a name differs.
  - Expected: `documented-decls`: 0 undocumented, and the growth over the 460 of T-001 is listed line by line; every
    new name stands in the contract. The two `documented-api-ag-…` rows prove only that each shared name the game uses
    is in the VisualCore documents.
  - Check: `documented-decls`: `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/AuroraGeode --baseline .build/r03g2306-ag-api.txt --update`
  - Check: `documented-api-ag-scene`: `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/AuroraGeode/Scene`
  - Check: `documented-api-ag-experience`: `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/AuroraGeode/Experience`
  - Requirements: FR-012; CLAUDE.md rule 13.
  - Depends on: T-053.
- [ ] T-R03G2306-056 (lead) The CI mirror of group h, alone, after the last source change.
  - Files: `.github/workflows/ci.yml` only when the limit is passed.
  - Work: **read the filter of group h from `ci.yml` first** and use that one: `AuroraGeode` alone until
    T-R03G2404-037 has moved Snowflake Foundry in. The argv below is the state after the move; the plan's row says the
    same.
  - Expected: exit 0; 331 … 371 s with Snowflake Foundry *(estimate)*, else about 190 … 210 s. Core and scene of this
    game: 176 + 148 = 324 tests. Past 432 s the row is repeated once on an idle machine; if it stays above, Snowflake
    Foundry moves to the next free letter, Aurora Geode stays, and `docs/automatedtesting.md` says so. Tests are not
    cut to fit.
  - Check: `ci-mirror-h`: `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'AuroraGeode|SnowflakeFoundry'`
  - Requirements: exit gates of spec.md.
  - Depends on: T-053.
- [ ] T-R03G2306-057 (lead) README and testing document.
  - Files: `README.md` (staged as a blob); `docs/automatedtesting.md`.
  - Work: the R03-G23 row and the date; suites, counts, CPU time, the time of group h, the first simulator row, the
    shared `BlendPacer` and `SphereView`, lessons.
  - Expected: only facts with a run-check; `git diff --cached` shows this gate's hunks only.
  - Check: `docs`: `python3 scripts/validate_docs.py`
  - Requirements: CLAUDE.md rules 16 and 17.
  - Depends on: T-054, T-055, T-056.
- [ ] T-R03G2306-058 (lead) The script tests, then the steering check.
  - Files: none.
  - Work: the three script rows alone and one after the other, each with `--timeout 900`. No build, run-check, tick or
    ledger write of any gate runs beside them.
  - Expected: exit 0 three times with their test counts; the steering check passes.
  - Check: `script-tests-a`: `python3 scripts/test_scripts.py -k '__main__.[A-L]*'`
  - Check: `script-tests-b`: `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'`
  - Check: `script-tests-c`: `python3 scripts/test_scripts.py -k 'tool_tests_*'`
  - Check: `autocreator`: `python3 scripts/validate_autocreator.py`
  - Requirements: exit gates of spec.md.
  - Depends on: T-057.
- [ ] T-R03G2306-059 (lead) Read CI; do not wait for it.
  - Files: none.
  - Expected: the state as printed. While the pushed commit has no finished run the tick says "CI read deferred"
    (owner's ruling of 2026-12-26) and claims no green run. A real failure is fixed before the next gate.
  - Check: `ci-read`: `gh run list --workflow ci.yml --branch main --limit 3`
  - Requirements: exit gates of spec.md.
  - Depends on: T-058.
- [ ] T-R03G2306-060 (lead) Reconcile the documents with the code and write the hand-over into this file.
  - Files: the spec directory; §Hand-over below.
  - Work: fill the table "Measured values" of quickstart.md from the logs. Deviations become dated amendments. The
    hand-over names gate by gate what plan §Risks lists: R03-G23-07 (own shape, look for Increase Contrast, assistive
    wiring), R03-G23-08, R03-G23-09, R03-G23-10 (one pacer over levels, 60 frame indices a second at 120 Hz, new
    drawing on the cut, the length asked for on every frame, the six cases on the full screen in every tier with an
    orbited and a near camera), X-R03-G23 and the device campaign.
  - Expected: no `RECORD` is left in quickstart.md; §Hand-over holds measured facts and open points, no wish.
    `docs-r2` (the argv of row `docs`) exits 0.
  - Check: none here.
  - Requirements: FR-001 … FR-012.
  - Depends on: T-059.
- [ ] T-R03G2306-061 (lead) Converge until nothing is appended.
  - Files: `tasks.md` of the spec directory and what the appended tasks name.
  - Work: `/speckit-converge`, then `/speckit-implement` for what it appended, each through its skill, in rounds. A
    change in the game's `Scene` or `SceneTests` repeats the pin run (`interaction-host-4` …); one in a file the
    simulator compiles refreshes the export and repeats `sim-build-27`, `sim-27-base` and the rows that hold it. **A
    refreshed export holds the committed stills**: before `sim-27` runs again its `ios27` folder is removed, as in
    T-053. A change below `Packages/VisualCore` needs a window of its own with T-011 … T-013 again. Appended tasks
    take the next numbers.
  - Expected: a last round with nothing appended.
  - Check: none here.
  - Requirements: FR-001 … FR-012; SC-001 … SC-008.
  - Depends on: T-060.
- [ ] T-R03G2306-062 (lead) The close.
  - Files: `README.md` (as a blob); the ledger, through its script only.
  - Work: every row has an exit-0 record; no pin is "RECORD"; the last pin run is later than the last test edit.
    `planning_index.py build` first if the index is stale, then `catalog` last; `seal`, `record --result pass`, the
    README row with its date, the pre-push scan, push, and `migration_ledger.py next`.
  - Expected: the ledger shows R03-G23-06 pass and names the next gate.
  - Check: `catalog`: `python3 scripts/build_catalog.py --check`
  - Requirements: FR-001 … FR-012; SC-001 … SC-008.
  - Depends on: T-003, T-061.

## Dependencies and order

- **Free now:** T-001 → T-002, T-003, T-004; T-005 → T-006; every draft.
- **The window, first of all installs:** T-R04F05-043 → T-011 → T-012 (`<w>`) → T-013. Drafts: T-007 → T-008, T-009 →
  T-010.
- **R03-G22-06** starts T-R03G2206-040 … 044 and 046 with `<w>` in HEAD.
- **Host layer:** T-004, T-013, T-026, T-037, T-039 → T-044 → T-045 → T-046 → T-047.
- **iOS layer and simulator:** T-024, T-035, T-041 … T-043, T-047 → T-048 → T-049 (first row `sim-27-base`) → T-050 →
  T-051 → T-052 → T-053 → T-054.
- **Agent chains** (drafts, each in its own files):
  - SOURCES: T-008, T-010 → T-015 → T-017 → T-018 → T-020 → T-022 → T-028 → T-033 → T-037.
  - TESTS: T-007, T-009 → T-014 → T-016 → T-019 → T-021 → T-027 → T-032 → T-036.
  - LOOK: T-005 → T-025 → T-026 → T-029 → T-030 → T-041; T-042 and T-043 at any time.
  - VIEW: T-023 → T-024 → T-031 → T-034 → T-035 → T-040; T-038 → T-039.
- **Close:** T-054, T-055, T-056 → T-057 → T-058 → T-059 → T-060 → T-061 → T-062.
- **Stories:** US1 has no story before it. US2 needs US1's controller, US3 US2's selection; its highlight stands
  alone. US4 needs US3's readings. US5 needs US4's commands; its pacing needs only the window.

## Parallel groups

1. At once after T-002: TESTS (T-007, T-009), LOOK (T-005, T-025), VIEW (T-023, T-038). As soon as its tests stand:
   SOURCES (T-008, T-010).
2. Beside the window, which is the lead's: TESTS and SOURCES go on with Phase 3 one step apart, LOOK with T-026 and
   T-029, VIEW with T-024 and T-031. Nobody touches a file below `Packages/VisualCore`.
3. US1 … US5: SOURCES writes while TESTS writes the tests of the same story one step ahead; LOOK and VIEW work beside
   them. Four agents, no more.
4. Alone, always: what §Conventions names. The lead runs these.

## Implementation strategy

- **First increment:** the VisualCore window. It serves two games and stands without the rest of this gate.
- **MVP:** US1: pull or swing, lift, one edit, proven by the transcripts of T-019.
- **Increments:** US2 (rows), US3 (readings, camera, highlight), US4 (keys and VoiceOver), US5 (refusals and pacing),
  then the simulator pass and the stills. The gate closes only with all five stories.
- **Early proofs:** the iOS caller of `allowsSteps` (T-002), the bound of the models (T-003), the shader digests
  (T-006), the unchanged framing (T-011), the unmoved recorded picture (T-049), the flash count (T-050) and the blind
  look (T-052) come before anything that rests on them.

## Traceability

| Requirement | Tasks |
|---|---|
| FR-R03G2306-001 one controller | T-002, T-014, T-018 … T-020, T-022, T-031, T-033 … T-035, T-046, T-053, T-060 … T-062 |
| FR-R03G2306-002 depth pick | T-002, T-016 … T-018, T-027, T-031, T-044, T-046, T-053, T-060 … T-062 |
| FR-R03G2306-003 tap reads | T-002, T-019, T-027, T-028, T-036, T-046, T-053, T-060 … T-062 |
| FR-R03G2306-004 dragging | T-002, T-016, T-017, T-019, T-020, T-036, T-044, T-046, T-053, T-060 … T-062 |
| FR-R03G2306-005 button rows | T-002, T-003, T-021 … T-024, T-032, T-046, T-048, T-053, T-060 … T-062 |
| FR-R03G2306-006 camera | T-002, T-007, T-008, T-011, T-018, T-025 … T-031, T-035, T-046, T-048, T-049, T-053, T-060 … T-062 |
| FR-R03G2306-007 highlight | T-002, T-005, T-006, T-014, T-015, T-025, T-026, T-029, T-030, T-040, T-041, T-043, T-044, T-048, T-049, T-051 … T-054, T-060 … T-062 |
| FR-R03G2306-008 calm pacing | T-002, T-003, T-009 … T-011, T-014, T-015, T-018, T-030, T-038 … T-042, T-045, T-047, T-048, T-050, T-053, T-060 … T-062 |
| FR-R03G2306-009 keyboard | T-002, T-021, T-032 … T-035, T-046, T-048, T-053, T-060 … T-062 |
| FR-R03G2306-010 assistive elements | T-002, T-003, T-016, T-017, T-032 … T-035, T-044, T-046, T-048, T-053, T-060 … T-062 |
| FR-R03G2306-011 refusals and costs | T-002, T-019 … T-022, T-032, T-033, T-036, T-037, T-046, T-053, T-060 … T-062 |
| FR-R03G2306-012 replay and evidence | T-002, T-014, T-019, T-032, T-036, T-040, T-046, T-047, T-053 … T-055, T-060 … T-062 |

| Success criterion | Tasks |
|---|---|
| SC-R03G2306-001 touch transcripts | T-019, T-021, T-032, T-036, T-046, T-053, T-061, T-062 |
| SC-R03G2306-002 picking | T-016, T-027, T-044, T-046, T-061, T-062 |
| SC-R03G2306-003 target sizes | T-003, T-021, T-023, T-032, T-034, T-046, T-053, T-061, T-062 |
| SC-R03G2306-004 camera | T-007, T-011, T-025, T-027, T-029, T-031, T-046, T-049, T-053, T-061, T-062 |
| SC-R03G2306-005 parity and refusals | T-019, T-021, T-032, T-036, T-046, T-053, T-061, T-062 |
| SC-R03G2306-006 calm picture | T-003, T-009, T-011, T-038, T-040, T-042, T-045, T-047, T-050, T-053, T-061, T-062 |
| SC-R03G2306-007 highlight and base stills | T-005, T-006, T-025, T-029, T-043, T-044, T-049, T-051, T-052, T-054, T-061, T-062 |
| SC-R03G2306-008 replay and stills | T-019, T-036, T-040, T-046, T-047, T-053, T-054, T-061, T-062 |

| Scenario | Test | Task |
|---|---|---|
| US1-1, 2 | `halfTurnCostsOneEdit`, `pullNorthSolvesTheFirstLevel` | T-019 |
| US1-3 | `backToTheStartSendsNothing` | T-019 |
| US1-4 | `droppedDragReturns` | T-019 |
| US1-5 | `pullOutsideIsRefused` | T-019 |
| US2-1, 3 | `directionPressSendsOnce` | T-021 |
| US2-2 | `controlPressSelectsAndSendsNothing` | T-021 |
| US3-1 | `badgesReadTheirFacet`, `facetTapKeepsTheLight` | T-016, T-027 |
| US3-2 | `facetTapKeepsTheLight` | T-027 |
| US3-3 | `dragsElsewhereOrbit` | T-027 |
| US3-4 | `resetGivesTheLevelCamera` | T-027 |
| US4-1, 2 | `candidateMovesAreFree` | T-032 |
| US4-3 | `accessibilityActionsFollowTheTable`, `elementsAndTheirActions` | T-032, T-034 |
| US4-4 | `facetCursorVisitsEverySide` | T-032 |
| US4-5 | `keyTable`, `accessibilityActionsFollowTheTable` | T-032 |
| US5-1 | `lockedDragExplainsOnceAndOrbits` | T-036 |
| US5-2 | `refusalsAnswerAndKeepTheState`, `previewAfterTheLastEdit` | T-036, T-019 |
| US5-3 | `fastestInputKeepsTheGaps`, `lastWishRestsInTime`, `sixCasesStayCalm` | T-038, T-042 |
| US5-4 | `lengthZeroInMidStep`, `reduceMotionInMidStepShowsTheEnd` | T-038, T-040 |
| US5-5 | `haloIsSeenAtEveryLight` | T-029 |

| Edge case or counterexample | Test | Task |
|---|---|---|
| A press that never moves 10 points | `pressLengthDecides` | T-019 |
| A pull outside or onto a light | `pullOutsideIsRefused`, `refusalsAnswerAndKeepTheState` | T-019, T-036 |
| A full circle; near the centre | `turnFollowsTheSeenSense` | T-016 |
| A pull past the neighbour | `moveNeedsHalfAStep` | T-016 |
| A preview left by keys | `dragReplacesAKeyPreview`, `candidateMovesAreFree`, `escapeDropsPreviewThenSelection`, `checkJudgesThePlayNotThePreview` | T-019, T-032, T-036 |
| A command during a touch | `commandEndsTheTouch`, `unknownElementChangesNothing` | T-019, T-032 |
| The aim that is already set | `directionPressSendsOnce` | T-021 |
| A preview after the last edit is spent | `previewAfterTheLastEdit` | T-019 |
| A finished level | `endedPlayExplains` | T-036 |
| A light whose fan is short | `everyFreeLightByRowAndKey` | T-021 |
| A change while zoomed in | `nearCameraOnlyCuts`, `nearCameraStaysCalm` | T-038, T-042 |
| A window turned after an orbit | `nearCameraOnlyCuts` | T-038 |
| Zooming in during a step | `lengthZeroInMidBlend`, `lengthZeroInMidStep` (the step ends); its flashes are not tested here, R03-G23-10 | T-009, T-038 |
| A light or facet outside the view | `elementsAndTheirActions` | T-034 |
| Several lights at once | `onlyOneLightSteps` | T-038 |
| A new light with a new setting | `newLightIsACutBeforeTheStep`, `lengthZeroCutsBothTogether` | T-038 |
| Wishes during a running step | `newestWishWins`, `fastestInputKeepsTheGaps` | T-009, T-038 |
| Reduce Motion switched during a step | `lengthZeroInMidBlend`, `reduceMotionInMidStepShowsTheEnd` | T-009, T-040 |
| Input of another level; a new level | `anotherLevelClears`, `newLevelIsACutOfTheSamePacer`, `pictureOfAnotherLevelChangesNothing`, `anotherLevelStartsANewController` | T-027, T-038, T-040, T-034 |
| Restored play | `savedDuringADragEqualsBefore`, `firstPictureIsACut` | T-019, T-009 |
| Fallback drawing | `lostProgramsPaceAsCutsOnly`, `fallbackFollowsTheCamera` | T-040, T-031 |
| Reframed only with no finger down | `cameraStaysWithinLimits`, `droppedDragReturns` | T-027, T-019 |
| The frame index falls back or overflows | `fallingIndexEndsABlend`, `fallingIndexInAGapHolds`, `extremeIndicesDoNotTrap` | T-009 |
| A setting the drawing refuses | `refusedSettingKeepsPictureAndLight` | T-040 |
| A touch during a step | `stepIsPickedWhereItLeads` | T-031 |
| Counterexample 1, the gap that was handed over | `nearCameraOnlyCuts`, `sixCasesStayCalm`, `flash-bound-start` with ag-010 | T-038, T-042, T-003 |
| Counterexample 2, the badge behind glass | `badgesReadTheirFacet` | T-016 |
| Counterexample 3, the reset that goes elsewhere | `resetGivesTheLevelCamera` | T-027 |
| Counterexample 4, the lit rods nobody sees | `picturesForTheBlindLook` and the look itself | T-043, T-052 |
| Counterexample 5, the ticking fan | `halfTurnCostsOneEdit` | T-019 |

| Run-check row of plan.md | Task |
|---|---|
| `baseline`, `api-before`, `documented-decls-before` | T-001 |
| `flash-bound-start`, `flash-near`, `flash-bound-walk`, `frames-model`, `arrows-model` | T-003 |
| `host-build` | T-004 |
| `sim-build-27-digests`, `sim-27-digests` | T-006 |
| `framing-host`, `pacer-host`, `visualcore-tests`, `host-other-framers`, `type-check-scan-vc` | T-011 |
| `api-update`, `api`, `documented-api-scenes`, `documented-api-parameters` | T-012 |
| `reference-1`, `clone-equal-vc`, `reference-2-x` | T-013 |
| `look-twin`, `look-pin-line`, `scene-pin-lines`, `picking-host` | T-044 |
| `pacing-host` | T-045 |
| `interaction-host-1`, `interaction-host-2`, `interaction-host-3` | T-046 |
| `host-scene-all`, `cpu-new-suites` | T-047 |
| `type-check-scan`, `release-build`, `no-vc-copy` | T-048 |
| `sim-build-27`, `sim-27-base`, `sim-27-lit` | T-049 |
| `sim-27-pacing` | T-050 |
| `sim-27-look` | T-051 |
| `sim-27` | T-053 |
| `stills-copy-equal`, `lit-stills-unchanged` | T-054 |
| `documented-decls`, `documented-api-ag-scene`, `documented-api-ag-experience` | T-055 |
| `ci-mirror-h` | T-056 |
| `docs` | T-057 |
| `autocreator`, `script-tests-a`, `script-tests-b`, `script-tests-c` | T-058 |
| `ci-read` | T-059 |
| `catalog` | T-062 |

## Hand-over

Written at T-060.
