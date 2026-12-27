# Tasks: R03-G19-06 — Pendulum Timeglass: Touch and spatial interaction

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/interaction.md](contracts/interaction.md), [contracts/shared.md](contracts/shared.md),
[quickstart.md](quickstart.md), [checklists/interaction.md](checklists/interaction.md) (40 of 40; its corrections
F1 … F20 are in the documents and bind here)

**Date**: 2026-12-27

**Corrected at tasks, 2026-12-27**: the eleven faults found while drafting (K1 … K11) are settled in the plan, both
contracts, the data model, the quickstart and the spec. The list stands at the end of plan.md.

**Corrected at analyze, 2026-12-27**: five faults (A1 … A5) and ruling R7 (`symbols` of `PuzzleSlot`). The list stands
at the end of plan.md. The number of tasks stays 60.

**Format**: `- [ ] T-R03G1906-NNN [P?] [USn?] (owner) title`, then Files, Work, Expected, Check, Requirements and
Depends on. `[P]` runs beside the other owners' open tasks, because it writes other files; `[USn]` names the user story
of spec.md; the owner is the lead or one agent A … I. `T-0NN` is short for `T-R03G1906-0NN`; FR-0NN and SC-0NN are short
for FR-R03G1906-0NN and SC-R03G1906-0NN. Ids are three plain digits, never with a letter behind them, also for a task
that is added later: the validator reads nothing else.

**No device and no owner tasks.** Touch latency, feel, VoiceOver and hardware keyboards on D1 → D2 → D3 belong to the
device campaign after ImplementationLock-100 (`guard-device`; D3 is never updated from iPadOS 26.5). No argv here names
a physical destination, and no simulator figure is a device figure.

**State at tasks time** (HEAD `83694c331`, read, not measured by a run-check):
- The lifts L2 … L5 of R03-G17-06 are in HEAD since `40a437737`: `Pickable.coded`, `TwistInputSettings`,
  `endForCommand()` and `Mesh.mergedOrFirst`. Its reference rows are green.
- The public API baseline holds 6,614 declarations. R03-G18-06 will add 19 (L1 `DrawnStatePacer`, L2 `CarrySession`, L3
  `SceneAnnouncements.finished`), so 6,633 are expected when this gate's window opens, and 6,674 after it.
- `VisualCoreScenesTests` holds 934 tests and `VisualCoreParametersTests` 100; R03-G18-06 plans 14 more in each.
- `PendulumTimeglassSceneTests` holds 75 tests. The game has 430 public declarations, 0 undocumented.

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G19-06 --name <name> [--timeout <s>] --
  <argv>`. The names are the rows of plan.md §Run-checks; each task writes its argv out, and each row belongs to exactly
  one task.
  - Argument lists only: no shell wrapper, pipe, redirection or inline script. Relative paths only. A new name for
    every run.
  - Every check takes `--timeout 540` before the `--`, except the three script-test runs (`--timeout 900`).
  - Quotes are for the shell. The `|` in a quoted `--filter` value is alternation inside one argument.
  - A rerun takes the next free `-rN`, for a simulator test row also in `--result-name`. Pin reruns take
    `interaction-host-4` and up. A failed record stays.
  - The write switch `TEST_RUNNER_VC_WRITE_STILLS` lives in the shell environment of row `sim-27` alone, never in an
    argv.
- **Exit 0 is not enough.** A filter or an `--only-testing` name that matches nothing also exits 0. The tick of every
  test row quotes each line `Test run with <n> tests` and `Executed <n> tests`; the number must be above 0. A smaller
  number than the one named here fails the row; a test added or dropped later changes the number here first. The two
  type-check scans exit 0 with warnings too: their tick quotes the number of new object files, which must be above 0,
  and of "took … to type-check" lines that name a file of this gate, which must be 0.
- **Ticks:** a box is ticked only after `exit=0` was read in the run-check record, never chained after an unread run.
  The tick names the date, the checks and every count as the log prints it. An agent's report is never evidence.
  `scripts/tick_task.py` commits the whole tree, so ticks go into the commit of their step by hand.
- **No assertion on wall-clock time.** Times are read from the logs and compared by the lead.
- **`<base>`** is HEAD at T-001, written out as a hash in every argv. It must contain `40a437737`. One value serves
  the gate.
- **`<export>` and `<clone>`** are written as relative paths; the real path stands only in the attested argv. `<export>`
  is this gate's own `git archive HEAD` folder (`vc-export-g1906`), outside the Documents folder, with the built ANGLE
  frameworks cloned into it. `<clone>` is an APFS clone of the working tree (`cp -c -R`), because an export leaves the
  submodule empty. Another gate's folder is never removed. Every simulator run of this gate starts from `<export>` on
  iOS 27.2. The only exception is the reference regression, whose steps name their own destinations.
- **`<scratch>`** is a folder outside the repository for drafts and briefs.
- **Paths:** `VC/` is `Packages/VisualCore/`, `VR/` is `Packages/VisualCoreRendering/`, `PT/` is
  `Packages/ExperiencesRound03/PendulumTimeglass/`. Argvs are written in full.
- **Order:** tests are drafted before the code they prove, from the contracts, never from the code. A Swift target
  compiles only as a whole, so the host drafts of US1 … US5 are installed together (T-045) and the iOS drafts
  together (T-047); each story's tests are named in its phase and are read there.

### Ownership (one writer per file)

| Owner | Files | Tasks |
|---|---|---|
| Lead | `Packages/ExperiencesRound03/Package.swift`; `docs/api/visualcore-public-api.txt`; `VC/README.md`, `VR/README.md`; `docs/apps/pendulum-timeglass/stills-input/ios27/`; `README.md`, `docs/automatedtesting.md`; `.github/workflows/ci.yml` only at the 459 s line; the pin literal; this spec directory | T-001 … T-004, T-011 … T-013, T-027, T-045 … T-060 |
| Agent A | `VC/Sources/VisualCoreParameters/TickPacer.swift`, `VC/Tests/VisualCoreParametersTests/TickPacerTests.swift`, `VC/Sources/VisualCoreScenes/TickScrub.swift`, `VC/Tests/VisualCoreScenesTests/TickScrubTests.swift` | T-005 … T-008 |
| Agent B | `VR/Sources/VisualCoreUI/PuzzleSlotStrip.swift`, `VR/Tests/VisualCoreUITests/PuzzleSlotStripTests.swift`, `PT/Experience/PendulumTimeglassSlotStrip.swift` | T-009, T-010, T-022 |
| Agent C | `PT/Scene/PendulumTimeglassPicking.swift`, `PT/Scene/PendulumTimeglassInteraction.swift` | T-017, T-018, T-021, T-024, T-030, T-036, T-041 |
| Agent D | `PT/Scene/PendulumTimeglassInputMap.swift` | T-015, T-020, T-029, T-035, T-040 |
| Agent E | `PT/SceneTests/PendulumTimeglassInteractionTests.swift`, `PT/SceneTests/Fixtures/interaction-transcripts.json`, `PT/SceneTests/PendulumTimeglassPacingTests.swift` | T-014, T-016, T-019, T-023, T-028, T-034, T-039, T-042 |
| Agent F | `PT/Scene/TimeglassShading.swift`, `PT/SceneTests/PendulumTimeglassHighlightTwinTests.swift` | T-025, T-026 |
| Agent G | `PT/Experience/PendulumTimeglassShaders.swift`, `PT/Experience/PendulumTimeglassLitDrawing.swift`, `PT/Experience/PendulumTimeglassGeometryDrawing.swift` | T-032, T-033, T-043 |
| Agent H | `PT/Experience/PendulumTimeglassInputView.swift`, `PT/ExperienceTests/PendulumTimeglassInputTests.swift` | T-037, T-038 |
| Agent I | `PT/ExperienceTests/PendulumTimeglassHighlightParityTests.swift`, `PT/ExperienceTests/PendulumTimeglassPacingFlashTests.swift` | T-031, T-044 |

- Agents draft in `<scratch>`, hand each file over separately, and never build, run tests, tick, commit or push. After
  the install the file is the lead's.
- **Other gates write some of these files too:** `Package.swift`, `README.md`, `docs/automatedtesting.md`, `ci.yml`, the
  API baseline and both package READMEs are read again before each edit, and only this gate's hunks are staged.
  `README.md` is staged only as a blob of HEAD's text plus this gate's hunk, never with `git add` or `git commit -a`.
- **Rules for every file:** Swift 6 strict concurrency; `///` docs with range, cost and determinism; plain `catch`
  around typed throws; loops instead of nested literals in tests; no clock, random source, absolute path, e-mail- or
  UUID-shaped literal; GL and UIKit code in `#if os(iOS)`; test seams inside `#if DEBUG || VISUALCORE_AUTOMATION`; the
  game's GLSL redefines no `vc_` function.

### Windows

- **One VisualCore window is open among all gates.** The order is R03-G17-06 (closed), R03-G18-06, **this gate**, then
  R03-G24-04. This gate has exactly one, T-011 … T-013, for `TickPacer`, `TickScrub` and `PuzzleSlotStrip`. It
  opens only when the reference rows of R03-G18-06 are green (T-R03G1806-011), and it closes when T-013 is
  recorded.
- **Free before that:** T-001 … T-004, the highlight in the CPU twin (T-025, T-026, T-027) and every
  draft. Nothing else is installed earlier: the controller needs `TickScrub`, its texts need
  `SceneAnnouncements.finished`, and `show` needs `TickPacer`.
- **The other windows:** the manifest (T-004), the twin (T-027), the host layer (T-045, T-046) and the
  iOS layer (T-047). Each is closed by its commit.
- Before each install `pgrep -fl 'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing and
  `git status --short Packages docs/api .github` shows no foreign file. Nothing is edited while a run compiles the
  working tree.
- **Commits:** by the lead, explicit paths, no trailers. Each push follows a `python3 scripts/prepush_scan.py` whose
  result was read. Two commits are not pushed at once: T-012's waits for T-013, and T-047's for the first
  simulator build (T-048). A push takes every earlier commit along, so no gate pushes in between.

### RECORD rule

- `pinnedInteractionDigest` starts as "RECORD". While it does, the test prints `PROBE pt-interaction-digest <hex>` and
  passes. Two exit-0 runs on one tree must print the same value. Then the lead writes it, and a third run asserts it.
  The fixture's `fingerprint` and `digest` fields follow the same rule.
- No commit holds the literal "RECORD" in a source or fixture file.
- The digest covers actions, not meshes, so it holds in every build type. A later change of a transcript, the
  controller or the rules' use resets it and repeats the three runs and `sim-27`.
- Existing pins are never edited: the look digest `79133aac…c756d`, the five scene digests and the five sums of
  `docs/apps/pendulum-timeglass/stills-lit/ios27/SHA256SUMS`. If one moves, the change is wrong, not the pin.

### Fixtures (deterministic)

The levels are those of the stored curriculum. The values were read again from the stored JSON at tasks time; the first
ticks and judgements come from the plan's rule model. They are the expected side of `levelFactsMatchTheFixture`, not
evidence. Only the seeded series of `TickPacerTests` use random numbers, from a generator with a fixed seed that is
written out in the test.

| Level | n, L, H | Window | Budget | Locked | First tick (start) | Start holds by slot | Witness | Used for |
|---|---|---|---|---|---|---|---|---|
| pt-001 | 1, 2, 10 | 10 | 6 | none | 10 | -, - | p0:0, p0:1 | transcripts, refusals, stills |
| pt-003 | 1, 3, 10 | 10 | 5 | none | 10 | 0; -; 0 | p0:1 | budget |
| pt-013 | 1, 2, 6 | 6 | 5 | none | 6 | 0; - | p0:1 | flash cases 2 and 5 |
| pt-021 | 2, 4, 5 | 5 | 6 | p1 | 5 | 0,1; -; 0; 1 | p0:1, p0:3 | transcripts, lock |
| pt-032 | 2, 3, 5 | 5 | 6 | p0 | 4 (contact) | 1; 1; - | p1:0, p1:1 | flash case 3 |
| pt-033 | 2, 3, 5 | 5 | 6 | p0 | 5 | 0; 0; - | p1:0, p1:1 | flash case 1, counterexample 2 |
| pt-041 | 2, 3, 10 | 10 | 6 | none | 10 | 1; 0,1; 0,1 | p0:1, p0:2, p1:0 | transcripts, echo tap, camera, stills |
| pt-049 | 2, 4, 8 | 7 … 8 | 6 | none | 7 | -; 0,1; 0,1; 0,1 | p0:0, p1:0, p1:3 | depth, picks, shared position |
| pt-053 | 2, 3, 5 | 3 … 5 | 6 | none | 3 | 0; 1; 0 | p0:1, p1:0, p1:2 | flash case 4 |
| pt-058 | 2, 3, 6 | 5 … 6 | 7 | none | 1 (swap) | -; 0,1; - | p0:0, p0:2, p1:0, p1:2 | swap reading |
| pt-081 | 4, 4, 5 | 5 | 11 | p3 | 5 | 0,1; 0,3; 2; 0,3 | 9 toggles | transcripts, picks, stills |

- "Start holds by slot" lists for slot 0, 1, … the pendulums that are held; "p0:1" is a toggle of slot 1 of pendulum 0.
- **`r03-g19-cx-swap`** (`certifiedImpossible`) is rebuilt in agent E's file from
  `PT/CoreTests/PendulumTimeglassTestFixtures.swift` (width 6, pivots 3 and 2, amplitudes 2 and 2, offsets 0 and 2,
  directions −1 and −1, marks 2 and 1, loop 2, no holds, horizon 7, window 4 … 7, budget 4), because a test target
  cannot import another.
- **Transcripts:** `Fixtures/interaction-transcripts.json`, version 1, viewport 390 × 844, synthetic timestamps. 61
  transcripts: 20 `touch`, 20 `key` and 20 `accessibility` with the same ids (four levels × five gestures of SC-001),
  and one `mixed` (a command during a scrub, pt-041). A step names a part, never a pixel. Witnesses, refusals and camera
  cases are built in the tests.
- **End-to-end scenario:** each transcript runs events → controller → `PendulumTimeglassPlay.apply` → fingerprint, shown
  tick and `PendulumTimeglassReplay` digest, on the host and on the iOS 27.2 simulator.

### Lessons carried (applied up front)

- **Cold iOS 26 simulator:** in R03-G17-06 `reference-2-x` failed once (3 of 4), because the submodule's own test
  `testPrewarmWaitsForTheDelayAndANewerRequestWins` has a wall-clock budget of about 3 seconds. The repeat on the same
  sources passed. Only this one failure may be repeated without a change; every other is examined first.
- **A command that only clears the pending value is not enough:** the gesture restates its count, and the release still
  acts. Nine games had this fault. Here `endForCommand()` comes first and a test lifts the finger afterwards.
- `LitPartDrawing.draw` does not draw a class that is missing in the order: classes 8 and 9 must stand in it (K3).
- The lit suite writes stills into the folder of the write switch, so `sim-27-base`, `sim-27-lit` and `sim-27-pacing`
  run with the switch unset (K4).
- VisualCoreUI does not compile for the Mac, so no host row sees `PuzzleSlotStrip` (K6).
- A host build does not compile what stands in `#if os(iOS)`; only `sim-build-27` does.
- Frames are drawn at display scale: a simulator test reads the pixel size, it does not assume it.
- The slow-expression scan reports only what it compiles again: this gate's build folders are removed first.
- `compare_stills.py` skips a missing `SHA256SUMS` silently: the line that names the checked sums is required.

## Phase 1: Setup

- [X] T-R03G1906-001 (lead) Baselines, before any edit.
  - Files: none.
  - Work: write HEAD down as `<base>`. Read `git log --oneline dc0ecec2c..<base>` over the paths of row `baseline` and
    `Packages/ExperiencesRound03/Package.swift`: the plan read the sources at `dc0ecec2c`. At tasks time only the
    manifest had moved (`34c837f07`, Photon Orchard's targets).
  - Expected: `baseline` prints nothing (a clean tree); `api-before` prints 0 undocumented and 6,614 declarations, or
    6,633 when R03-G18-06's lift is in HEAD; `documented-decls-before` prints 430 declarations, 0 undocumented.
  - Check: `baseline`: `git diff --exit-code --stat <base> -- Packages/ExperiencesRound03/PendulumTimeglass
    Packages/VisualCoreRendering/Sources docs/apps/pendulum-timeglass`.
  - Check: `api-before`: `python3 scripts/check_public_api.py`.
  - Check: `documented-decls-before`: `python3 scripts/check_public_api.py --packages
    Packages/ExperiencesRound03/PendulumTimeglass --baseline .build/r03g1906-pt-api-before.txt --update`.
  - Requirements: exit gates of spec.md.
  - Depends on: nothing. — Verified 2026-12-27: `<base>` is a8a4325a3; `baseline`, `api-before` (6,633 declarations, the
    lift of R03-G18-06 included) and `documented-decls-before` (430) exit 0, 0 undocumented.
- [X] T-R03G1906-002 (lead) Freeze the names that cross two agents and write the nine briefs.
  - Files: none in the repository.
  - Work: the frozen list is contracts/shared.md and contracts/interaction.md. Each brief names its files, its contract
    section, the research decisions, the fixtures table and the tests of its tasks. A change goes into the contract
    first.
  - Expected: all nine agents may draft at once; their installs wait as §Windows says.
  - Check: none.
  - Requirements: FR-001 … FR-012.
  - Depends on: nothing. — Verified 2026-12-27: one brief for all nine letters, seven drafting agents; the contracts are
    the frozen name list.
- [X] T-R03G1906-003 (lead) Repeat the planning models.
  - Files: none.
  - Work: one row after the other, alone on the machine, because the models use every core. The first took 401 s of its
    540 s.
  - Expected: the flash search repeats the table of research D1: at rest 6 no case above 3 flashes, the worst pt-013
    from its start, ticks 1 to 2. The pacer series and the falling frame numbers stay at 3 flashes or below. They are
    predictions, never evidence of the Swift code.
  - Check: `flash-model`: `python3 -I -B .autonomy/private/lead-scripts/g1906/flash_search.py`.
  - Check: `pacer-model`: `python3 -I -B .autonomy/private/lead-scripts/g1906/pacer_series.py 10`.
  - Check: `reset-model`: `python3 -I -B .autonomy/private/lead-scripts/g1906/pacer_reset.py 10`.
  - Check: `edited-model`: `zsh .autonomy/private/lead-scripts/g1906/reduced.sh 14`; the decisive orders of D15 only.
  - Requirements: FR-006; SC-006 (model part).
  - Depends on: nothing; an idle machine. — Verified 2026-12-27: four rows exit 0. At rest 6 walks of 5 steps give at most 3 flashes, the worst pt-013 from its start (6 swings); series and falling frame numbers at most 3. `edited-model` was run as `edit_check.py 14 6,10 2 replay`, the one line inside `reduced.sh`, because a run-check takes no shell script: 60 series, most 7 swings (3 flashes). Predictions only.
- [X] T-R03G1906-004 (lead) Package manifest and the starter fixture.
  - Files: `Packages/ExperiencesRound03/Package.swift`;
    `Packages/ExperiencesRound03/PendulumTimeglass/SceneTests/Fixtures/interaction-transcripts.json` (version 1, no
    transcripts; agent E owns it afterwards).
  - Work: `PendulumTimeglassExperience` and `PendulumTimeglassExperienceTests` gain `VisualCoreUI` (package
    `VisualCoreRendering`, `condition: .when(platforms: [.iOS])`), as Color Vaults' targets have it.
    `PendulumTimeglassSceneTests` gains `resources: [.copy("Fixtures")]`. Commit.
  - Expected: the package builds with its tests; the diff changes these three targets only.
  - Check: `host-build`: `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests`.
  - Requirements: plan §Technical Context.
  - Depends on: T-001. — Verified 2026-12-27: `host-build` exit 0; three targets changed. The transcripts of agent E replaced the starter before the first commit of the folder.

## Phase 2: Foundational (blocks every story)

### The three shared pieces and their own VisualCore window

- [X] T-R03G1906-005 [P] (agent A) Tests of `TickScrub`, written first.
  - Files: `Packages/VisualCore/Tests/VisualCoreScenesTests/TickScrubTests.swift` (new).
  - Work: 5 tests: `tickClampsAtBothEnds`, `overshootAndReturn` (start 2, last 5: +9 gives 5, back to +2 gives 4, to 0
    gives 2), `movedSaturates` (`Int.max` and `Int.min` steps), `initRefusesOutOfRange` (start −1, start above last,
    last −1), `startIsKept`.
  - Expected: every case of contracts/shared.md §2 "Tests" has its test. Proven in T-011.
  - Check: none here.
  - Requirements: FR-005; SC-001.
  - Depends on: T-002. — Verified 2026-12-27: installed at T-011; `scrub-host` exit 0, 5 tests.
- [X] T-R03G1906-006 (agent A) `TickScrub`.
  - Files: `Packages/VisualCore/Sources/VisualCoreScenes/TickScrub.swift` (new).
  - Work: the type exactly as contracts/shared.md §2. "The wanted tick: `start` + `steps`, clamped to 0 … `last`." The
    sum uses the overflow-reporting form. No game word.
  - Expected: T-005 passes in T-011.
  - Check: none here.
  - Requirements: FR-005.
  - Depends on: T-005. — Verified 2026-12-27: installed at T-011; `scrub-host` exit 0, 5 tests.
- [X] T-R03G1906-007 [P] (agent A) Tests of `TickPacer`, written first.
  - Files: `Packages/VisualCore/Tests/VisualCoreParametersTests/TickPacerTests.swift` (new).
  - Work: 14 tests, all by frame numbers, 180-frame series: `everyTableRow` (the ten rows of the state table),
    `cutsLieTenFramesApart` (P1), `oppositeStepRests` (P2, also a step after a cut), `stepIsDrawnToItsEnd` (P3),
    `stepsJoinAdjacentTicksOfOneContent` (P4), `newestStateIsAtRestWithinTheBound` (P5: 46 frames with N 20),
    `sameCallsSameAnswers` (P6, also a repeated frame), `fallingFrameNeverDrawsAtOnce` (P7: at rest, inside a step,
    again and again), `stepLengthSwitchedMidStep` (Reduce Motion on and off), `anotherContentIsACut`,
    `skippedFramesEndTheStep`, `extremeFramesDoNotTrap`, `matchesTheReferencePacer` (200 seeded series against a plain
    list of changes written in the test), `initRefusesOutOfRange` (turnRest 5 and 61, cutGap 9 and 61).
  - Expected: P7 is among the first tests written (pre-mortem 1). Proven in T-011.
  - Check: none here.
  - Requirements: FR-006; SC-006 (host part).
  - Depends on: T-002. — Verified 2026-12-27: installed at T-011; `pacer-host` exit 0, 14 tests.
- [X] T-R03G1906-008 (agent A) `TickPacer`.
  - Files: `Packages/VisualCore/Sources/VisualCoreParameters/TickPacer.swift` (new).
  - Work: `TickState`, `TickPicture` and `TickPacer` exactly as contracts/shared.md §1, over one `DrawnStatePacer`:
    `state(at:wanted:)` for cuts and at rest, `record(_:at:)` on every frame of a step, `isReady(at:)` never before a
    step. "one `DrawnStatePacer` (drawn state, frame of the last change), running step, last direction, last frame,
    whether the count is fresh"; "nothing is queued" (data-model.md §Entities).
  - Expected: T-007 passes in T-011.
  - Check: none here.
  - Requirements: FR-006; SC-006.
  - Depends on: T-007. — Verified 2026-12-27: installed at T-011; `pacer-host` exit 0, 14 tests.
- [X] T-R03G1906-009 [P] (agent B) Tests of the shared slot strip, written first.
  - Files: `Packages/VisualCoreRendering/Tests/VisualCoreUITests/PuzzleSlotStripTests.swift` (new, `#if os(iOS)`).
  - Work: 6 XCTests: `testColumnsForEveryCount` (2 … 8 cells at 296, 351 and 366 points and three cell sizes, also a
    tiny and an infinite width), `testButtonsAreLargeAndDoNotOverlap` (hosted at 366 points for L 2 … 8: each at least
    44 × 44; L 8 is one row of 352), `testOneActionPerPress`, `testLabelsValuesAndIdentifiers`,
    `testOneColumnAtAnAccessibilitySize`, `testSymbolsKeepTheCell` (R7: `symbols` is empty by default; a slot with two
    symbols, and one with an unknown name, keeps its 44 × 44 cell at L 8 in one row of 352; the symbols add no
    accessibility element, and label and value stay the caller's words).
  - Expected: they compile in T-013 and pass in T-051.
  - Check: none here.
  - Requirements: FR-004; SC-003.
  - Depends on: T-002. — Verified 2026-12-27: `sim-27-strip-r2` exit 0; its 6 tests are among the 13.
- [X] T-R03G1906-010 (agent B) `PuzzleSlotStrip`.
  - Files: `Packages/VisualCoreRendering/Sources/VisualCoreUI/PuzzleSlotStrip.swift` (new).
  - Work: `PuzzleSlot`, `PuzzleSlotGrid` and `PuzzleSlotStrip` as contracts/shared.md §3: touching cells, the visible
    shape inset by 2 points, `contentShape(Rectangle())`, a tall filled bar for a set slot, a triangle for the marked
    one, a frame for the chosen one, `symbols` beside the number and hidden from accessibility (R7). All texts are the
    caller's.
  - Expected: T-009 passes in T-051.
  - Check: none here.
  - Requirements: FR-004; SC-003.
  - Depends on: T-009. — Verified 2026-12-27: `sim-27-strip-r2` exit 0, 13 tests.
- [X] T-R03G1906-011 (lead) Open the VisualCore window and install the three pieces with their tests. **The window
  opens only when the reference rows of R03-G18-06 are green.**
  - Files: the six files of T-005 … T-010.
  - Work: read the exit-0 records `reference-1`, `reference-2-x` and `visualcore-tests` of R03-G18-06 first, see that
    its lift commit is in HEAD and that no other gate has a VisualCore change open. Compare the installed
    `DrawnStatePacer` with contract L1 of that gate line by line. `api-before` is read again as `-r2`; it must print
    the number that R03-G18-06 recorded (6,633 expected).
  - Expected: 5 tests of `TickScrub`, 14 of `TickPacer`; the scan compiles the new host files and names none of them.
  - Check: `scrub-host`: `timeout 540 swift test --package-path Packages/VisualCore --filter TickScrubTests`.
  - Check: `pacer-host`: `timeout 540 swift test --package-path Packages/VisualCore --filter TickPacerTests`.
  - Check: `type-check-scan-vc`: `timeout 540 swift build --package-path Packages/VisualCore --build-tests
    --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100`.
  - Requirements: FR-005, FR-006, FR-012; SC-006.
  - Depends on: T-001, T-006, T-008, T-010, **T-R03G1806-011 (reference rows of R03-G18-06 green, its window
    closed)**. — Verified 2026-12-27: opened after the green reference rows of R03-G18-06 (its T-011); `scrub-host` 5
    tests, `pacer-host` 14 tests, `type-check-scan-vc` exit 0 with 300 new objects and no slow line of this gate.
    `api-before` was already 6,633, so no `-r2` was needed.
- [X] T-R03G1906-012 (lead) API baseline, both package READMEs and the lift commit.
  - Files: `docs/api/visualcore-public-api.txt` (by the tool), `Packages/VisualCore/README.md` (one paragraph on
    `TickPacer` beside `TickBlend`, one on `TickScrub`), `Packages/VisualCoreRendering/README.md` (one on
    `PuzzleSlotStrip`).
  - Work: read `git diff -- docs/api` before the commit. One commit holds the pieces with their tests, the baseline, the
    READMEs and the ticks. It is not pushed here but after T-013.
  - Expected: only added lines, 41 of them: 15 of `TickPacer.swift`, 8 of `TickScrub.swift` and 18 of
    `PuzzleSlotStrip.swift`, so 6,674 after 6,633. The strip declares 23, but five have the text of existing lines of
    VisualCoreUI. No line is lost; 0 undocumented.
  - Check: `api-update`: `python3 scripts/check_public_api.py --update`.
  - Check: `api`: `python3 scripts/check_public_api.py`.
  - Check: `documented-api-parameters`: `python3 scripts/check_documented_api.py --sources
    Packages/VisualCore/Sources/VisualCoreParameters`.
  - Check: `documented-api-scenes`: `python3 scripts/check_documented_api.py --sources
    Packages/VisualCore/Sources/VisualCoreScenes`.
  - Check: `documented-api-ui`: `python3 scripts/check_documented_api.py --sources
    Packages/VisualCoreRendering/Sources/VisualCoreUI`.
  - Requirements: FR-012; CLAUDE.md rule 13.
  - Depends on: T-011. — Verified 2026-12-27: `api-update` and `api` exit 0: 41 lines added, none lost, 6,674
    declarations, 0 undocumented; the three documented-api rows exit 0; both package READMEs have their paragraphs.
- [X] T-R03G1906-013 (lead) Compile the strip for iOS, run the reference regression in two chunks and the VisualCore
  tests, each alone; push. Then the VisualCore window closes.
  - Files: none. `<export>` and `<clone>` are made after the lift commit.
  - Expected: the build succeeds; 3 of 3 and 4 of 4 steps; every test of the two bundles passes (at least 948 + 5 and
    114 + 14 test declarations). `sim-build-27-ui` is a build without a test: the first simulator test row of this
    gate stays `sim-27-base`. The cold-simulator failure of §Lessons is repeated once as `reference-2-x-r2` on the
    same sources. After any other failure nothing is pushed. A later VisualCore change of this gate opens a new window
    and repeats the rows of T-011 … T-013.
  - Check: `sim-build-27-ui`: `python3 <export>/scripts/xcodebuild_package.py --package Packages/VisualCoreRendering
    --scheme VisualCoreRendering-Package --destination sim-27.2 --action build-for-testing`.
  - Check: `reference-1`: `python3 scripts/release_check.py --only reference-engine-xcframework
    reference-build-projectm-ios-sim reference-clean`.
  - Check: `reference-2-x`: `python3 <clone>/scripts/release_check.py --only reference-test-anglerendering-ios27
    reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26`.
  - Check: `visualcore-tests`: `timeout 540 swift test --package-path Packages/VisualCore --filter
    'VisualCoreParametersTests|VisualCoreScenesTests'`.
  - Requirements: FR-012; constitution II-a; exit gates of spec.md.
  - Depends on: T-012. — Verified 2026-12-27: `sim-build-27-ui` exit 0 from the export of 23e16e274; `reference-1` 3/3, `reference-2-x` 4/4, `visualcore-tests` 953 and 128 tests. The window is closed.

**Checkpoint:** the three pieces are in HEAD. R03-G24-04 may open its window; R03-G20-06 and R03-G21-06 may adopt them.

### The frame of the pure layer

- [X] T-R03G1906-014 [P] (agent E) The frame of the interaction tests.
  - Files: `Packages/ExperiencesRound03/PendulumTimeglass/SceneTests/PendulumTimeglassInteractionTests.swift` (new),
    `Packages/ExperiencesRound03/PendulumTimeglass/SceneTests/Fixtures/interaction-transcripts.json`.
  - Work: the decoder, the resolver of named parts (a projected triangle centre that the test's own ray test names as
    the part), the rig (level, drawn snapshot and present, controller, play, tick), and `r03-g19-cx-swap` rebuilt.
    Tests:
    - `fixtureIsWellFormed`: version 1, 61 transcripts, id and method unique, 20, 20, 20 and 1, rising times; "An
      unknown version, step or level fails the test.";
    - `levelFactsMatchTheFixture`: the fixtures table above;
    - `inputSettingsRefuseOutOfRange`: each of the six values below, above and, where it is a double, non-finite; with
      two bad values the first in order is named; `contrastGain` below `highlightGain` is refused;
    - `gainFollowsIncreaseContrast`: 0.2 and 0.8 by the standard settings.
  - Expected: expected values are computed by the Core alone or written by hand, never by the controller. They pass at
    T-045.
  - Check: none here.
  - Requirements: FR-001, FR-008, FR-012; §Input schema of spec.md.
  - Depends on: T-002. — Verified 2026-12-27: passed at T-045 (`interaction-host-3`, 43 tests).
- [X] T-R03G1906-015 [P] (agent D) Settings and their error.
  - Files: `Packages/ExperiencesRound03/PendulumTimeglass/Scene/PendulumTimeglassInputMap.swift` (new).
  - Work: `TimeglassInputGame`, `TimeglassInputError`, `TimeglassInputSettings` and `TimeglassKeyCommand` by
    contracts/interaction.md. Ranges and standards, verbatim from data-model.md §Settings: — Verified 2026-12-27: passed at T-045 (`interaction-host-3`, 43 tests).

    | Setting | Range | Standard | Checked by |
    |---|---|---|---|
    | `stepTravel` | 8 … 64 points | 24 | shared settings (L3) |
    | `touchRadius` | 22 … 44 points | 22 | shared settings (L3) |
    | `highlightGain` | 0 … 1 | 0.2, to be measured | shared settings (L3) |
    | `contrastGain` | `highlightGain` … 1 | 0.8, to be measured | this game |
    | `turnRest` | 6 … 60 frames | 6 | this game, and `TickPacer.init?` |
    | `cutGap` | 10 … 60 frames | 10 | this game, and `TickPacer.init?` |

    "The first bad value in this order throws `setting(name:value:)` with the reason code `r3-g19.input`. NaN and
    infinity are bad values. Integers are reported as doubles." The shared `standard` has gain 0.5, so this game's
    standard goes through the checked initialiser with 0.2.
  - Expected: `inputSettingsRefuseOutOfRange` and `gainFollowsIncreaseContrast` pass at T-045.
  - Check: none here.
  - Requirements: §Input schema of spec.md; FR-006, FR-008.
  - Depends on: T-002.
- [X] T-R03G1906-016 [P] (agent E) Tests of pickables and targets, written first.
  - Files: `Packages/ExperiencesRound03/PendulumTimeglass/SceneTests/PendulumTimeglassInteractionTests.swift`.
  - Work: `pickIdsAreDisjoint` (the largest blocks under the rules: 32, 4, 4, 4, 484, 1 and 1);
    `pickablesCoverEveryPiece` (100 starts: exactly the slots, badges, pendulums, marks, echoes and the field of the
    level; bed, beam, rails and verdict never; the largest number and the bytes of their vertices as a `PROBE` line);
    `failedCodesGiveAWholePart` (a dial with forged records gives its pendulum without a slot);
    `targetsOfEveryPick` (field and echo scrub with limit H, dial, pendulum and mark are selectable, blocker, none).
  - Expected: they pass at T-045.
  - Check: none here.
  - Requirements: FR-002; SC-002.
  - Depends on: T-014. — Verified 2026-12-27: passed at T-045 (`interaction-host-3`, 43 tests).
- [X] T-R03G1906-017 (agent C) Pickables, `pick` and `target`.
  - Files: `Packages/ExperiencesRound03/PendulumTimeglass/Scene/PendulumTimeglassPicking.swift` (new).
  - Work: `TimeglassControl`, `TimeglassPick`, the ids, `pickables`, `elementPickables`, `pick` and `target` by
    contracts/interaction.md and research D10. `Pickable.coded` cuts dials and marks, `TimeglassPartCodes.echoTick(z:)`
    the echoes; pendulums are deformed with `TimeglassShading.deformed` at the present. Bounds, verbatim: "k < n, s < L,
    0 ≤ t ≤ H"; "one per touch-down". Ids, verbatim from data-model.md §Pick ids: — Verified 2026-12-27: passed at T-045 (`interaction-host-3`, 43 tests).

    | Block | Id | Largest under the rules |
    |---|---|---|
    | slots | `slotBase` + 8 k + s | 32 |
    | badges, pendulums, marks | base + k | 4 each |
    | echoes | `echoBase` + 128 k + t | 484 |
    | time field | `timeID` | 1 |
    | blocker (a snapshot of another level, a part without a name) | `blockerID` | 1 |

    "At most 77 in the curriculum and 529 under the rules [M]; the picker takes 4,096."
  - Expected: T-016 passes at T-045; field and blocker never win the 22-point fallback.
  - Check: none here.
  - Requirements: FR-002.
  - Depends on: T-016.
- [X] T-R03G1906-018 [P] (agent C) Types and touch frame of the controller.
  - Files: `Packages/ExperiencesRound03/PendulumTimeglass/Scene/PendulumTimeglassInteraction.swift` (new).
  - Work: `TimeglassSelection`, `TimeglassFeedback`, `TimeglassInputState`, `TimeglassInteractionOutput`,
    `TimeglassPictureContent`, the stored values and `init` of `PendulumTimeglassInteraction`, `reframe`, `time`,
    `cancel` and `handle`: one pick through `ScenePickCache` on the first `began`, then `handleTwistTouch` with
    `ended: false` always (research D9). Constraints, verbatim from data-model.md §Entities: selection "nil or valid for
    the level; locked pendulums too"; wanted tick "0 … H always; starts at `focusTick`; kept after a toggle"; output
    "actions (0 or 1), selection, pending, wanted tick, camera changed, feedback". "Nothing here is saved, and nothing
    here enters the play's fingerprint."
  - Expected: proven by the story tests at T-045. The controller reads no clock, random source or device state.
  - Check: none here.
  - Requirements: FR-001, FR-002, FR-007.
  - Depends on: T-002. — Verified 2026-12-27: passed at T-045 (`interaction-host-3`, 43 tests).

## Phase 3: US1 — Hold or free a slot (P1) — MVP

**Goal:** a tap selects a pendulum, and one press of its strip holds or frees one slot for one edit.

**Independent test:** a host transcript of a scene tap and a strip press on a compiled level gives a known action list
and final fingerprint.

- [X] T-R03G1906-019 [P] [US1] (agent E) Toggle transcripts and the strip's content.
  - Files: `Packages/ExperiencesRound03/PendulumTimeglass/SceneTests/PendulumTimeglassInteractionTests.swift`,
    `Packages/ExperiencesRound03/PendulumTimeglass/SceneTests/Fixtures/interaction-transcripts.json`.
  - Work: the 20 `touch` transcripts (pt-001, 021, 041, 081 × select and toggle; toggle and undo; scrub to tick 0 and
    back; scrub discarded by a second finger; orbit then toggle), "`actions` and `ticks` are written by hand from the
    spec." Tests:
    - `touchTranscripts`: all 20, action list, ticks and fingerprint;
    - `stripPressSendsOneToggle`: pt-001, pendulum 0, slot 0: one toggle, one edit, the schedule is
      `PendulumTimeglassRun.applied` of the old one; pressed again it is free and two edits are spent; Undo instead
      gives the edit back;
    - `toggleKeepsTheShownTick`;
    - `witnessesEndSolved`: the stored witnesses of the four levels through the strip, 2, 2, 3 and 9 toggles, then
      Check;
    - `stripContentOfEveryLevel`: 236 pendulums, 881 slots: number, held, next (t mod L, none at tick H), chosen, title
      with ", locked", earlier and later; nil with nothing selected.
  - Expected: they pass at T-045.
  - Check: none here.
  - Requirements: FR-001, FR-003, FR-004, FR-012; SC-001, SC-003.
  - Depends on: T-016. — Verified 2026-12-27: passed at T-045 (`interaction-host-3`, 43 tests).
- [X] T-R03G1906-020 [P] [US1] (agent D) The strip's content and the slot texts.
  - Files: `Packages/ExperiencesRound03/PendulumTimeglass/Scene/PendulumTimeglassInputMap.swift`.
  - Work: `TimeglassStripSlot`, `TimeglassStrip`, `strip(level:play:selection:wantedTick:)`, `slotText`, `toggleAction`,
    `pendulumLabel`, `lockedText`, `selectPendulumFirst`.
  - Expected: `stripContentOfEveryLevel` passes at T-045.
  - Check: none here.
  - Requirements: FR-004.
  - Depends on: T-015. — Verified 2026-12-27: passed at T-045 (`interaction-host-3`, 43 tests).
- [X] T-R03G1906-021 [US1] (agent C) Selection by tap and the one toggle.
  - Files: `Packages/ExperiencesRound03/PendulumTimeglass/Scene/PendulumTimeglassInteraction.swift`.
  - Work: `.select` of slot, badge and pendulum; `toggleSlot(s)` and `toggleChosen` send exactly one
    `.toggle(pendulum: "p<k>", slot:, tick:)`. On a locked pendulum they send nothing and give `.cue(.lockPendulum)` and
    the lock text, only while play is open. No tap makes an action.
  - Expected: T-019 passes at T-045, the scrub rows with T-024.
  - Check: none here.
  - Requirements: FR-001, FR-003, FR-004.
  - Depends on: T-017, T-018, T-020, T-019. — Verified 2026-12-27: passed at T-045 (`interaction-host-3`, 43 tests).
- [X] T-R03G1906-022 [P] [US1] (agent B) The game's slot strip.
  - Files: `Packages/ExperiencesRound03/PendulumTimeglass/Experience/PendulumTimeglassSlotStrip.swift` (new).
  - Work: `PendulumTimeglassSlotStrip` over `PuzzleSlotStrip`, with name, "Earlier" and "Later" in a second row of
    `PuzzlePanelRow` and `PuzzlePanelButton`; both rows stack by `PuzzlePanelRow.stacks(at:)`. Words "held" and "free",
    value "held, next"; held slots are outlined under Increase Contrast. A press calls `perform` once.
  - Expected: `testStripAndTickButtonSizes` and `testStripPressSendsOneToggle` (T-037) pass at T-050.
  - Check: none here.
  - Requirements: FR-004, FR-008; SC-003.
  - Depends on: T-010, T-020. — Verified 2026-12-27: `sim-27-r2` exit 0; `testStripAndTickButtonSizes` and `testStripPressSendsOneToggle` pass.

## Phase 4: US2 — Scrub time (P1)

**Goal:** a drag on the bed of echoes changes the shown tick, free of charge.

**Independent test:** host transcripts of drags give the expected shown ticks, no action and an unchanged fingerprint.

- [X] T-R03G1906-023 [P] [US2] (agent E) Scrub tests and the command during a scrub.
  - Files: `Packages/ExperiencesRound03/PendulumTimeglass/SceneTests/PendulumTimeglassInteractionTests.swift`,
    `Packages/ExperiencesRound03/PendulumTimeglass/SceneTests/Fixtures/interaction-transcripts.json`.
  - Work: the `mixed` transcript on pt-041: a key, a strip press and an accessibility command, each during a scrub.
    Tests:
    - `scrubFollowsTheFinger`: pt-021 (H 5) at tick 2: 48 points right give 4, back give 2, past the end 5, to the left
      0; the fingerprint never changes; also from an echo; screen +x is later with the camera behind the machine too;
    - `discardedScrubReturns`: second finger and system cancel, at least 2 ticks to the left;
    - `commandEndsTheTouch`: each time the tick returns first, then exactly the command's result follows, and moving or
      lifting the finger changes no tick, selection or play; the same for a press on a control and on empty space; an
      orbit goes on;
    - `scrubLetGoAtItsStart`: at 0 steps the scrub ends, the tick stays, nothing is announced, and a later command does
      not jump back;
    - `scrubWorksAfterTheEnd`: a solved pt-001 and the impossible fixture;
    - `pressOnTheBed`: a tap within 0.3 s goes to the nearest tick, a longer press does nothing, a drag's touch-down
      never jumps.
  - Expected: `commandEndsTheTouch` is written before the input view (pre-mortem 4). They pass at T-045.
  - Check: none here.
  - Requirements: FR-005, FR-011; SC-001, SC-004.
  - Depends on: T-019. — Verified 2026-12-27: passed at T-045 (`interaction-host-3`, 43 tests).
- [X] T-R03G1906-024 [US2] (agent C) The scrub and the end of a touch by a command.
  - Files: `Packages/ExperiencesRound03/PendulumTimeglass/Scene/PendulumTimeglassInteraction.swift`.
  - Work: the rules of contracts/interaction.md: `.pending` calls `session.pend(_:steps:)` and moves the `TickScrub`;
    `.commit` keeps the tick and reads it; `.discardPending` returns. The scrub "exists only during a scrub; discarded →
    wanted tick = start; ends when no pointer is down, also at 0 steps" (data-model.md). The private first step of
    every command: `session.endForCommand()`, the tick back to `start`, and the flag for a press on empty space.
  - Expected: T-023 passes at T-045.
  - Check: none here.
  - Requirements: FR-005.
  - Depends on: T-021, T-006, T-023. — Verified 2026-12-27: passed at T-045 (`interaction-host-3`, 43 tests).

## Phase 5: US3 — Tap to read, pick in depth and look around (P1)

**Goal:** a tap reads the nearest part, another drag moves the camera, and the selected pendulum is lit.

**Independent test:** host transcripts of taps on fixture points give the expected selection and texts; camera
transcripts keep the limits and leave the fingerprint unchanged.

### The gain, proven on the CPU before any GL run (free before the VisualCore window)

- [X] T-R03G1906-025 [P] [US3] (agent F) Tests of the highlight twin, written first.
  - Files: `Packages/ExperiencesRound03/PendulumTimeglass/SceneTests/PendulumTimeglassHighlightTwinTests.swift` (new).
  - Work: 6 tests with an oracle of their own, no controller type:
    - `zeroGainIsBitEqual`: every `TimeglassPartClass`, the four looks, gain 0;
    - `everyPartRisesAtBothGains`: chosen slot, other slots, badge, bob and tag of pendulum 0 on pt-001, pt-041 and
      pt-081 at their start; area-weighted mean encoded luminance over the triangles that face the authored camera, at
      0, 0.2, 0.5 and 0.8, each as a `PROBE` line; at 0.2 at least 0.05 above 0, at 0.8 above 0.2;
    - `dialShareAndChosenSlot`: 0.5 on the rest of the dial, the full strength on the chosen slot;
    - `highlightedLuminanceStaysUnderTheCap`: linear luminance at most 0.40, below the glow threshold 0.55 (A2: not the
      encoded value, which is 0.67 there);
    - `rolePerClass`: sand, brass, steel or the pendulum's own colour;
    - `lookDigestIsUnchanged`.
  - Expected: least gain about 0.055 at 0.2, and at 0.5 bob and tag at the cap *(prediction, research D11)*. They pass
    at T-027.
  - Check: none here.
  - Requirements: FR-008; SC-007 (CPU part).
  - Depends on: T-002. — Verified 2026-12-27: installed at T-027, 6 tests.
- [X] T-R03G1906-026 [US3] (agent F) The highlight term of the CPU twin.
  - Files: `Packages/ExperiencesRound03/PendulumTimeglass/Scene/TimeglassShading.swift`.
  - Work: `dialShare`, `highlightRole(_:colour:)` and `highlight: Double = 0` on `linear` and `color`: after the class
    cap, colour + role · s capped at max(cap, 0.40). `TimeglassShading.constants` does not change.
  - Expected: T-025 passes at T-027.
  - Check: none here.
  - Requirements: FR-008; SC-007.
  - Depends on: T-025. — Verified 2026-12-27: installed at T-027, 6 tests.
- [X] T-R03G1906-027 [US3] (lead) Install the twin and confirm the gain 0.2.
  - Files: those of T-025 and T-026; spec.md, data-model.md and both contracts only if the gain changes.
  - Expected: 6 tests; look digest line and scene digest lines untouched. **No GL run of this gate comes before this
    exit 0.** If a part gains less than 0.05 at 0.2, or nothing at 0.8, the gain is corrected in the documents and in
    T-015 first; the cap is not raised. Commit.
  - Check: `look-twin`: `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    PendulumTimeglassHighlightTwinTests`.
  - Check: `look-pin-line`: `python3 scripts/compare_line_range.py <base>
    Packages/ExperiencesRound03/PendulumTimeglass/SceneTests/PendulumTimeglassLookTests.swift 60 60`.
  - Check: `scene-pin-lines`: `python3 scripts/compare_line_range.py <base>
    Packages/ExperiencesRound03/PendulumTimeglass/SceneTests/PendulumTimeglassSceneTests.swift 369 373`.
  - Requirements: FR-008; SC-007.
  - Depends on: T-001, T-026. — Verified 2026-12-27: `look-twin` 6 tests, least rise 0.0549 at 0.2 and 0.0065 more at 0.8; `look-pin-line` and `scene-pin-lines` exit 0. The badges of the other pendulums rise by 0.041 … 0.045 but show at most 3 pixels at still size: SC-007 and research D11 say so.

### Picks, readings, camera and the drawn highlight

- [X] T-R03G1906-028 [P] [US3] (agent E) Picks, readings and the camera.
  - Files: `Packages/ExperiencesRound03/PendulumTimeglass/SceneTests/PendulumTimeglassInteractionTests.swift`.
  - Work:
    - `echoIsReachedByTheSlotBefore`, the first reading test (pre-mortem 5): pt-033, tick 3: "reached by slot 2, next
      slot 0"; the strip marks slot 0 only; tick 0 has no "reached by", tick H no "next";
    - `pickingAgreesWithTheRayTest`: pt-001, 049 and 081, start, `focusTick`, 390 × 844, authored view, the 64 cell
      centres of the 8 × 8 lattice: the nearest surface, else the nearest piece but the field within 22 points, else
      nothing; no tap sends an action;
    - `orbitedBobHidesItsEcho`: pt-049, tick 1, yaw 0, pitch 0.20: pendulum 0, no echo, the wanted tick stays 1;
    - `dragBesideTheFieldOrbits`: 20 points beside the bed; also from a dial, a pendulum, a mark and empty space;
    - `tapDuringAStepHitsTheDrawnBob`: half a step on pt-001;
    - `tapsSelectAndRead`: slot, badge, pendulum, mark, echo (pt-041, pendulum 0, tick 4), bed;
    - `readingsAgreeWithDescribe`: all 100 levels, start and target, every tick: position, mark, held or free and
      contact as in `PendulumTimeglassRun.describe(_:_:tick:)`; pt-058 at tick 1 "swap places"; pt-049 at tick 8 a
      shared position while the verdict stays synced;
    - `emptyTapClears`; a double tap on empty space and "Reset view" return the authored view exactly;
    - `cameraStaysWithinLimits`: pt-041 at 390 × 844 and 844 × 390: π/600 rad per point, yaw, pitch and distance within
      the limits at every event, fingerprint, tick and selection unchanged, a resize reframes when no finger is down;
    - `anotherLevelClears`: a new controller for another level has no selection, no scrub and that play's `focusTick`; a
      snapshot or play of another level in the old one clears its selection, puts a scrub back to its start, sends no
      action and only blocks (A4).
  - Expected: 64 of 64 three times, as `PROBE` lines. They pass at T-045.
  - Check: none here.
  - Requirements: FR-002, FR-003, FR-007; SC-002, SC-004.
  - Depends on: T-023. — Verified 2026-12-27: passed at T-045 (`interaction-host-3`, 43 tests).
- [X] T-R03G1906-029 [P] [US3] (agent D) Readings.
  - Files: `Packages/ExperiencesRound03/PendulumTimeglass/Scene/PendulumTimeglassInputMap.swift`.
  - Work: `pendulumValue` and `timeValue` from `readout` and the level, in the forms of research D12; numbers, never
    "p0" and never a colour. The next slot is t mod L for t < H, the slot that led to t is (t − 1) mod L for t > 0.
  - Expected: `readingsAgreeWithDescribe` and `echoIsReachedByTheSlotBefore` pass at T-045.
  - Check: none here.
  - Requirements: FR-003.
  - Depends on: T-020. — Verified 2026-12-27: passed at T-045 (`interaction-host-3`, 43 tests).
- [X] T-R03G1906-030 [US3] (agent C) Echo, field, mark and empty taps; the camera.
  - Files: `Packages/ExperiencesRound03/PendulumTimeglass/Scene/PendulumTimeglassInteraction.swift`.
  - Work: the tick of a tap on the field is computed at the touch-down, from the pick after the reframe, and kept until
    the touch ends. `.clearSelection`, camera events, `resetView`, `clearTouchSelection`, `twistIdleOutput`. A pendulum
    keeps its chosen slot when it was selected already, else slot 0.
  - Expected: T-028 passes at T-045.
  - Check: none here.
  - Requirements: FR-003, FR-007.
  - Depends on: T-024, T-029, T-028. — Verified 2026-12-27: passed at T-045 (`interaction-host-3`, 43 tests).
- [X] T-R03G1906-031 [P] [US3] (agent I) Highlight parity on the simulator, written before the shaders.
  - Files: `Packages/ExperiencesRound03/PendulumTimeglass/ExperienceTests/PendulumTimeglassHighlightParityTests.swift`
    (new).
  - Work: 8 XCTests:
    - `testUnselectedLitStillsAreUnchanged`: no selection, no camera set, 256 × 256: the five PNGs equal the sums of
      `docs/apps/pendulum-timeglass/stills-lit/ios27/SHA256SUMS`, as literals, never written;
    - `testHighlightMatchesTheTwin`: every lit role within 2/255 at 0.2 and 0.8;
    - `testStrengthZeroAndUncoveredCodesEqualTheBaseProgram`;
    - `testVariantUniformVectors`: 22 and 19 predicted, at most 32, as `PROBE` lines;
    - `testBaseSourcesHoldNoHighlight`: classes 0 … 7;
    - `testVariantsStandInTheDrawOrder`: `drawOrder` is 7, 0, 2, 8, 3, 1, 4, 9, 5, 6; a selected dial and pendulum are
      still drawn;
    - `testEverySelectedPartRises`: pt-001, 041 and 081, chosen slot, rest of the dial, badge, bob and tag: at least
      0.05 at `highlightGain`, more at `contrastGain`;
    - `testHighlightDoesNotGlow`: at both gains no lit pixel, decoded to linear light, lies above 0.40 by more than one
      8-bit step, so none reaches the glow threshold 0.55; the largest value is a `PROBE` line (A2).
  - Expected: they pass at T-048.
  - Check: none here.
  - Requirements: FR-008; SC-007.
  - Depends on: T-025. — Verified 2026-12-27: `sim-27-base-r2` and `sim-27-r2` exit 0; all 8 parity tests pass.
- [X] T-R03G1906-032 [US3] (agent G) The two highlight variants.
  - Files: `Packages/ExperiencesRound03/PendulumTimeglass/Experience/PendulumTimeglassShaders.swift`.
  - Work: `dialHighlightProgram` 8 and `pendulumHighlightProgram` 9 by contracts/interaction.md §Shader surface; class
    9 takes the deforming vertex text of class 4; the new `drawOrder` holds both and the new
    `variantTable` their sources. `programOrder`, `partPrograms` and `table` are not edited, because
    `testShaderDigestsArePrinted` (R03-G19-05, in `sim-27-lit`) asserts exactly the eight recorded programs (A1). The
    texts of classes 0 … 7 stay byte for
    byte: the added lines are Swift interpolations that are empty for them.
  - Expected: T-031 passes at T-048, and the 6 tests of `PendulumTimeglassLookParityTests` pass unedited; no `vc_`
    function is redefined.
  - Check: none here.
  - Requirements: FR-008; SC-007; §Portability of spec.md.
  - Depends on: T-026, T-031. — Verified 2026-12-27: the 8 parity tests pass and `sim-27-lit-r2` holds the 6 look parity tests of R03-G19-05.
- [X] T-R03G1906-033 [US3] (agent G) `setHighlight`, the drawn state and one camera for both drawings.
  - Files: `Packages/ExperiencesRound03/PendulumTimeglass/Experience/PendulumTimeglassLitDrawing.swift`,
    `Packages/ExperiencesRound03/PendulumTimeglass/Experience/PendulumTimeglassGeometryDrawing.swift`.
  - Work: `camera` (nil draws `PendulumTimeglassSceneCompiler.camera` of the drawn snapshot), `drawnPresent`,
    `drawnSnapshot` and `setHighlight(_:gain:)`: the selected dial and pendulum change their class and codes (dial
    s … s, pendulum 2 … 3), nothing is coded again; an uncoded part is lit whole. The flat drawing gains the same
    `camera`, handed over in `unlitDrawing()` and in the setter. `drawLit` passes `drawOrder` (A1). No GL call in a
    setter; `releaseGPU` and a tier change keep camera and highlight.
  - Expected: T-031 and T-037 pass on the simulator.
  - Check: none here.
  - Requirements: FR-002, FR-007, FR-008; SC-007.
  - Depends on: T-032. — Verified 2026-12-27: `sim-27-r2` exit 0; the camera, fallback, uncoded dial and highlight tests pass.

## Phase 6: US4 — Play without touch (P1)

**Goal:** every pendulum, slot, tick and command by key and by accessibility action, at the same cost.

**Independent test:** keyboard and accessibility transcripts for the same intents as the touch transcripts give the same
action lists and fingerprints.

- [X] T-R03G1906-034 [P] [US4] (agent E) Keys, elements and equal cost.
  - Files: `Packages/ExperiencesRound03/PendulumTimeglass/SceneTests/PendulumTimeglassInteractionTests.swift`,
    `Packages/ExperiencesRound03/PendulumTimeglass/SceneTests/Fixtures/interaction-transcripts.json`.
  - Work: the 20 `key` and 20 `accessibility` transcripts; an orbit is "Reset view", a discarded scrub the same number
    of tick moves and back. Tests:
    - `keyAndAccessibilityMatchTouch`: 20 of 20 each, action lists, edits and fingerprints;
    - `keyTable`: every row of FR-009 and no other; Space, ⌘Z, ⇧⌘Z and ⌘R send one action at the caller's tick;
    - `selectionCyclesWrap`: Tab and Shift-Tab with locked pendulums, ↑ and ↓ in 0 … L − 1, from nothing the first or
      last; each reads what a tap reads;
    - `nothingSelectedAnnounces`: ↑, ↓ and Return send nothing and say "Select a pendulum first";
    - `everySlotByKey`: 881 slots chosen by Tab and ↓;
    - `accessibilityControls`: over 100 starts at most 4 pendulum elements and one time element; label, value,
      adjustment, the five named actions; "Reset view" is no element; the ids are `pendulumBase` + k and `timeID`, the
      same set as `elementPickables` gives (A3);
    - `accessibilitySelectsFirst`: activate reads as a tap and sends nothing; an adjustment of another pendulum
      selects it at slot 0 first; the time element's activate reads again; focus alone selects nothing.
  - Expected: they pass at T-045.
  - Check: none here.
  - Requirements: FR-009, FR-010, FR-011, FR-012; SC-003, SC-005.
  - Depends on: T-028. — Verified 2026-12-27: passed at T-045 (`interaction-host-3`, 43 tests).
- [X] T-R03G1906-035 [US4] (agent D) Key table and controls.
  - Files: `Packages/ExperiencesRound03/PendulumTimeglass/Scene/PendulumTimeglassInputMap.swift`.
  - Work: `history` (`SceneHistoryCommandMap`), `bindings`, `controls(level:play:selection:wantedTick:)`.
  - Expected: `keyTable` and `accessibilityControls` pass at T-045.
  - Check: none here.
  - Requirements: FR-009, FR-010.
  - Depends on: T-029, T-034. — Verified 2026-12-27: passed at T-045 (`interaction-host-3`, 43 tests).
- [X] T-R03G1906-036 [US4] (agent C) `command` and `accessibility`.
  - Files: `Packages/ExperiencesRound03/PendulumTimeglass/Scene/PendulumTimeglassInteraction.swift`.
  - Work: both begin with the private step of T-024, before any selection. Cycling through `SceneSelectionCycle`, tick
    moves through `TickScrub.moved`. The table of accessibility actions in contracts/interaction.md, row by row.
  - Expected: T-034 and `commandEndsTheTouch` pass at T-045.
  - Check: none here.
  - Requirements: FR-009, FR-010, FR-011.
  - Depends on: T-030, T-035. — Verified 2026-12-27: passed at T-045 (`interaction-host-3`, 43 tests).
- [X] T-R03G1906-037 [P] [US4] (agent H) Simulator tests of view, strip, camera, drawing and stills, written first.
  - Files: `Packages/ExperiencesRound03/PendulumTimeglass/ExperienceTests/PendulumTimeglassInputTests.swift` (new).
  - Work: 14 XCTests:
    - `testTouchesReachTheController`, `testKeysReachTheController`, `testElementsAndTheirActions`;
    - `testObjectOutsideTheViewHasNoElement`: Reset view brings it back, the key reaches it all the time;
    - `testCameraDragOffersResetView`: the container action, only while the camera is moved;
    - `testPictureAndPickingShareTheCamera`: a pixel of a lit bob after an orbit is picked as that pendulum;
    - `testFallbackDrawsWithTheControllersCamera`: a broken variant program gives `fallbackReason`, no highlight and the
      same view; with no camera set it equals the R03-G19-04 picture;
    - `testUncodedDialIsLitWhole`;
    - `testShowFollowsThePacer`: hold changes nothing, a cut is `update` with `setHighlight`, a step `setTransition`;
    - `testRefusedCutKeepsPictureAndHighlight`;
    - `testPictureOfAnotherLevelChangesNothing`;
    - `testStripAndTickButtonSizes`: the wrapper hosted at 366 points for L 2 … 8, default text size: every slot button,
      "Earlier" and "Later" at least 44 × 44, no overlap; one column at an accessibility size;
    - `testStripPressSendsOneToggle`: through `perform(_:)`; also held slots outlined under Increase Contrast;
    - `testSelectionSlotAndScrubStills` (SC-008): pt-001, pt-041 and pt-081, each `-selection`, `-slot` and `-scrub`;
      written only when the switch names a folder.
  - Expected: they pass at T-050.
  - Check: none here.
  - Requirements: FR-002, FR-004, FR-006, FR-007, FR-008, FR-009, FR-010, FR-012; SC-003, SC-008.
  - Depends on: T-002. — Verified 2026-12-27: `sim-27-r2` exit 0; all 14 input tests pass.
- [X] T-R03G1906-038 [US4] (agent H) The input view.
  - Files: `Packages/ExperiencesRound03/PendulumTimeglass/Experience/PendulumTimeglassInputView.swift` (new).
  - Work: `PendulumTimeglassInputView` on `SceneInteractionView`, with the conformances to `SceneInteractionDriving`,
    `TwistSelectionState` and `TwistSelectionOutput`, by contracts/interaction.md. Element frames from
    `elementPickables`. No rule, no clock, no GL.
  - Expected: T-037 passes at T-050.
  - Check: none here.
  - Requirements: FR-001, FR-009, FR-010.
  - Depends on: T-036, T-037. — Verified 2026-12-27: `sim-27-r2` exit 0; touches, keys and elements reach the controller.

## Phase 7: US5 — Clear answers and a calm picture (P2)

**Goal:** every refusal answers with its cue and text, and the picture never flashes.

**Independent test:** one transcript per refusal reason surfaces its cue and text with an unchanged fingerprint; host
schedules and simulator frames of the fastest input sequences keep the flash rules.

- [X] T-R03G1906-039 [P] [US5] (agent E) Refusals, accepted texts and the replay test.
  - Files: `Packages/ExperiencesRound03/PendulumTimeglass/SceneTests/PendulumTimeglassInteractionTests.swift`.
  - Work: `refusalsAnswerAndKeepTheState`, 10 cases (SC-005): — Verified 2026-12-27: passed at T-045 (`interaction-host-3`, 43 tests).

    | # | Case | Set-up | Cue | Text |
    |---|---|---|---|---|
    | 1 | `levelEnded`, solved | pt-001 after its witness and an accepted Check | `none` | "Solved — this level is finished" |
    | 2 | `levelEnded`, impossible | `r03-g19-cx-swap` after Check | `none` | "No schedule synchronizes this machine" |
    | 3 | `staleTick` | pt-001, the tick of the last accepted action again | `none` | nothing |
    | 4 | `unknownPendulum` | pt-001, a raw toggle of "p1" | `shakePendulum` | the shared not-possible text |
    | 5 | `badSlot` | pt-001, a raw toggle of slot 2 | `shakePendulum` | the shared not-possible text |
    | 6 | `lockedPendulum` | pt-021, a raw toggle of "p1" | `lockPendulum` | "Pendulum 1 is locked" |
    | 7 | locked strip press | pt-021, pendulum 1 selected | `lockPendulum` | "Pendulum 1 is locked", once; no action |
    | 8 | `budgetExhausted` | pt-003 after five toggles of slot 0 | `flashBudget` | the shared no-moves text |
    | 9 | `nothingToUndo` | pt-001 at its start | `none` | the shared text |
    | 10 | `nothingToRedo` | pt-001 at its start | `none` | the shared text |

    Also: `lockedPressAfterTheEndIsLevelEnded` (pt-021 solved: the toggle is sent, the rules refuse it);
    `acceptedTexts` (toggle, undo, redo, restart, with and without a selection); `commitTexts` (solved, shared position,
    swap, unsynced, impossible; a contact makes its tick the wanted tick); `nonFiniteEventsChangeNothing`;
    `interactionIsDeterministic` (two controllers, equal outputs); `transcriptsReplayAndDigestIsPinned` (all 61 twice
    with equal outputs, the action lists replayed by the Core, the digest over all in file order, the RECORD rule).
  - Expected: they pass at T-045. The suite then holds 43 tests.
  - Check: none here.
  - Requirements: FR-011, FR-012; SC-001, SC-005, SC-008.
  - Depends on: T-034.
- [X] T-R03G1906-040 [P] [US5] (agent D) The texts of refusals and checks.
  - Files: `Packages/ExperiencesRound03/PendulumTimeglass/Scene/PendulumTimeglassInputMap.swift`.
  - Work: `refusalText`, `commitText`, `impossibleText` by the refusal table of spec.md; `SceneAnnouncements` wherever a
    shared text fits; a solved play gives `SceneAnnouncements.finished`, never `solved`, which offers an undo that the
    rules refuse.
  - Expected: T-039 passes at T-045.
  - Check: none here.
  - Requirements: FR-011.
  - Depends on: T-035. — Verified 2026-12-27: passed at T-045 (`interaction-host-3`, 43 tests).
- [X] T-R03G1906-041 [US5] (agent C) `accepted` and `rejected`.
  - Files: `Packages/ExperiencesRound03/PendulumTimeglass/Scene/PendulumTimeglassInteraction.swift`.
  - Work: the cue and the text of a refusal; no retry, no change. After an accepted Check with a contact the contact's
    tick becomes the wanted tick.
  - Expected: T-039 passes at T-045.
  - Check: none here.
  - Requirements: FR-011.
  - Depends on: T-036, T-040, T-039. — Verified 2026-12-27: passed at T-045 (`interaction-host-3`, 43 tests).
- [X] T-R03G1906-042 [P] [US5] (agent E) The game's content through the pacer.
  - Files: `Packages/ExperiencesRound03/PendulumTimeglass/SceneTests/PendulumTimeglassPacingTests.swift` (new).
  - Work: 6 tests over `TickPacer<TimeglassPictureContent>`, made from the standard settings:
    - `fastestInputKeepsTheRules`: 180 frames, a new wanted state at every frame: alternating ticks, alternating edits,
      both mixed, alternating selections, selections mixed with ticks, alternating gain; with and without Reduce Motion:
      cuts at least 10 frames apart, opposite steps after at least 6, the last wanted state reached;
    - `contentChangesAreCuts`: schedule, selection, chosen slot, gain and level;
    - `firstStateIsDrawnAtOnce`;
    - `editDuringAStepIsNeverBlended`: the step ends in the old schedule, then the cut waits 10 frames;
    - `newLevelIsACutOfTheSamePacer`: the old level is answered until then, one pacer over both levels;
    - `fallingFrameNumbersKeepTheRests`: once, and again and again.
  - Expected: they pass at T-046.
  - Check: none here.
  - Requirements: FR-006; SC-006 (host part).
  - Depends on: T-007. — Verified 2026-12-27: passed at T-046, 6 tests.
- [X] T-R03G1906-043 [US5] (agent G) `show`.
  - Files: `Packages/ExperiencesRound03/PendulumTimeglass/Experience/PendulumTimeglassLitDrawing.swift`.
  - Work: `show(_ picture: TickPicture<TimeglassPictureContent>)`: nothing, `update` with `setHighlight`, or
    `setTransition`. "A cut whose `update` is refused leaves the highlight too. A cut to another level changes nothing:
    this drawing has one level. A step names no level" (A5).
  - Expected: `testShowFollowsThePacer` and its two neighbours pass at T-050.
  - Check: none here.
  - Requirements: FR-006, FR-008.
  - Depends on: T-008, T-033. — Verified 2026-12-27: `sim-27-r2` exit 0; `testShowFollowsThePacer`, `testRefusedCutKeepsPictureAndHighlight` and `testPictureOfAnotherLevelChangesNothing` pass.
- [X] T-R03G1906-044 [P] [US5] (agent I) The five flash cases.
  - Files: `Packages/ExperiencesRound03/PendulumTimeglass/ExperienceTests/PendulumTimeglassPacingFlashTests.swift`
    (new).
  - Work: 2 XCTests, `testFiveCasesStayCalm` and `testFiveCasesStayCalmUnderReduceMotion`: 180 frames at 128 × 128 in
    the authored view through pacer and `show`, a new wish at every frame: pt-033 target, ticks 2 and 3; pt-013
    **start**, ticks 1 and 2; pt-032 target, ticks 1 and 2; pt-053 target at tick 1, slot 0 of pendulum 1 toggled;
    pt-013 target at tick 2, slot 0 of pendulum 0 toggled. `FlashCounter`, 8 × 8 regions, every 60-frame window, at
    most 3 flashes. Each case prints its flashes and its largest region change; the first test asserts at least 0.1
    over the five together.
    Added 2026-12-27 (D15): `testEditedCasesStayCalm` and `testEditedCasesStayCalmUnderReduceMotion` with the three
    worst orders after an edit, each wish on the frame after the last was taken; they also print the counted swings.
  - Expected: 1, 2, 1, 3 and at most 3 flashes *(prediction)*. They pass at T-049.
  - Check: none here.
  - Requirements: FR-006; SC-006.
  - Depends on: T-002. — Verified 2026-12-27: `sim-27-pacing-r3` exit 0, 4 XCTests; the five first cases 1, 2, 1, 3 and 3 flashes.

## Phase 8: Install, measure and pin (lead)

- [X] T-R03G1906-045 (lead) Install the controller, the picking, the input map and their tests; pin the digest.
  - Files: those of agents C, D and E without the pacing tests; the pin literal and the fixture's recorded fields.
  - Work: compare every cross reference with the frozen list first. A test that contradicts the code is decided by spec
    and contract, and the tick says why. Run 1 and run 2 on one tree; equal digests are written; run 3 asserts them.
  - Expected: three runs of 43 tests and one digest; the log shows 61 transcripts, 64 of 64 points three times, 881
    slots, 10 of 10 refusals and at most 77 pickables. A failure of `commandEndsTheTouch` is mended in the controller,
    never in the fixture.
  - Check: `interaction-host-1`, `interaction-host-2`, `interaction-host-3`, one after the other: `timeout 540 swift
    test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassInteractionTests`.
  - Requirements: FR-001 … FR-005, FR-007, FR-009 … FR-012; SC-001 … SC-005, SC-008.
  - Depends on: T-004, T-027, T-013, T-041. — Verified 2026-12-27: `interaction-host-1` and `-2` print one digest, `d00feb3e…`, `-3` asserts it; 43 tests each, 61 transcripts, 64 of 64 points three times, 881 slots, at most 77 pickables. The test draft found a fault before the first run: Tab and activate gave the old selection; mended in the controller.
- [X] T-R03G1906-046 (lead) Install the pacing tests, run the whole scene bundle, commit the host layer.
  - Files: that of T-042; contracts and data model when a name changed.
  - Expected: 6 pacing tests; the scene bundle passes with at least 75 + 43 + 6 + 6 = 130 tests, the look digest and the
    five scene digests unchanged; the new suites take at most 30 s together as the logs print it. Commit, scan, push.
  - Check: `pacing-host`: `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    PendulumTimeglassPacingTests`.
  - Check: `host-scene-all`: `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    PendulumTimeglassSceneTests`.
  - Requirements: FR-006, FR-012; SC-006, SC-008.
  - Depends on: T-045, T-042. — Verified 2026-12-27: `pacing-host` 6 tests in 0.9 s, `host-scene-all` 130 tests; the new suites take 23 s. Look and scene digests unchanged.
- [X] T-R03G1906-047 (lead) Install the iOS layer and commit it; the push follows the build of T-048.
  - Files: those of T-022, T-031, T-032, T-033, T-037, T-038, T-043 and T-044.
  - Work: read agent G's shader diff and confirm that no text of classes 0 … 7 changed and that every test seam stands
    inside its `#if`. Remove this game's build folders below `.build-typecheck` first.
  - Expected: no slow expression in a host-compiled file of this gate; the scene target builds in Release; `no-vc-copy`
    lists its file.
  - Check: `type-check-scan`: `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests
    --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100`.
  - Check: `release-build`: `timeout 540 swift build -c release --package-path Packages/ExperiencesRound03 --target
    PendulumTimeglassScene`.
  - Check: `no-vc-copy`: `git grep --no-index -L -E -e "(vec3|float|vec2|vec4|int) vc_[A-Za-z]+\(" --
    Packages/ExperiencesRound03/PendulumTimeglass/Experience/PendulumTimeglassShaders.swift`.
  - Requirements: FR-004, FR-006 … FR-010; §Portability of spec.md.
  - Depends on: T-022, T-038, T-043, T-044, T-046. — Verified 2026-12-27: shader diff read, classes 0 … 7 unchanged; `type-check-scan-r2` 0 slow expressions with 52 new objects of the game, `release-build-r2` and `no-vc-copy-r2` exit 0, the latter lists the shader file.
- [X] T-R03G1906-048 (lead) Export, build, and prove first that the recorded picture did not move.
  - Files: none.
  - Work: export the committed HEAD, clone the ANGLE frameworks into it, leave the stills switch **unset**. The tick
    names the exported commit. **`sim-27-base` is the first simulator test row.** If it fails, no later simulator row
    is run.
  - Expected: the build succeeds (a compile error is mended in the working tree, committed, exported again and built as
    `-r2`), then the push. `sim-27-base`: 8 XCTests, five PNGs byte-equal, parity at most 2/255, vectors at most 32.
    `sim-27-lit`: 28 XCTests (8 still, 6 parity and 14 safety tests of R03-G19-05), 0 failures.
  - Check: `sim-build-27`: `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
    --scheme ExperiencesRound03-Package --destination sim-27.2 --action build-for-testing`.
  - Check: `sim-27-base`: `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
    --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing
    PendulumTimeglassExperienceTests/PendulumTimeglassHighlightParityTests --result-name r03g1906-sim-27-base`.
  - Check: `sim-27-lit`: `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
    --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing
    PendulumTimeglassExperienceTests/PendulumTimeglassLitStillTests
    PendulumTimeglassExperienceTests/PendulumTimeglassLookParityTests
    PendulumTimeglassExperienceTests/PendulumTimeglassLitSafetyTests --result-name r03g1906-sim-27-lit`.
  - Requirements: FR-007, FR-008; SC-007.
  - Depends on: T-027, T-047. — Verified 2026-12-27: `sim-build-27` and `-r2` exit 0; `sim-27-base-r2` 8 tests with the five recorded pictures byte-equal, `sim-27-lit-r2` 28 tests. Exported commit of `-r2`: 8d9ea0669.
- [X] T-R03G1906-049 (lead) The flash count on iOS 27.2, before any still is taken.
  - Files: none. The switch stays unset.
  - Expected: 4 XCTests; at most 3 flashes in all eight cases; the largest region change of the five at least 0.1. If a
    case shows a fourth flash, `turnRest` grows in spec, data model and settings, never the bound; the model rows, the
    pin runs and this row are repeated.
  - Check: `sim-27-pacing`: `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
    --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing
    PendulumTimeglassExperienceTests/PendulumTimeglassPacingFlashTests --result-name r03g1906-sim-27-pacing`.
  - Requirements: FR-006; SC-006.
  - Depends on: T-048. — Verified 2026-12-27: `sim-27-pacing-r3` exit 0 on the export of 3671146e9: at most 3 flashes in all eight cases; the worst edited order has 7 swings, as the model said; largest region change 0.1767 of the five, 0.1959 of the edited. `sim-27-pacing` and `-r2` hold the five cases only.
- [X] T-R03G1906-050 (lead) Transcripts, view, strip, parity and stills on iOS 27.2.
  - Files: none in the repository.
  - Work: create the export's `docs/apps/pendulum-timeglass/stills-input/ios27` folder, set the switch to its absolute
    path for this row alone, clear it afterwards.
  - Expected: 43 host-shared tests with the host's digest, and 22 XCTests (14 input, 8 parity), 0 failures; nine stills
    written; every `PROBE` line of the interaction equal to run 3 of T-045.
  - Check: `sim-27`: `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
    ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing
    PendulumTimeglassSceneTests/PendulumTimeglassInteractionTests
    PendulumTimeglassExperienceTests/PendulumTimeglassInputTests
    PendulumTimeglassExperienceTests/PendulumTimeglassHighlightParityTests --result-name r03g1906-sim-27`.
  - Requirements: FR-001 … FR-012; SC-001, SC-003, SC-005, SC-007, SC-008.
  - Depends on: T-049. — Verified 2026-12-27: `sim-27-r2` exit 0: 43 controller tests and 22 XCTests; nine stills written.
- [X] T-R03G1906-051 (lead) The shared strip on iOS 27.2.
  - Files: none. The switch is unset.
  - Expected: 10 XCTests (6 and the 4 of `PuzzlePanelControlsTests`), 0 failures. A fault in the strip opens a new
    VisualCore window.
  - Check: `sim-27-strip`: `python3 <export>/scripts/xcodebuild_package.py --package Packages/VisualCoreRendering
    --scheme VisualCoreRendering-Package --destination sim-27.2 --action test --only-testing
    VisualCoreUITests/PuzzleSlotStripTests VisualCoreUITests/PuzzlePanelControlsTests --result-name
    r03g1906-sim-27-strip`.
  - Requirements: FR-004; SC-003.
  - Depends on: T-048. — Verified 2026-12-27: `sim-27-strip-r2` exit 0, 13 tests: 6 of the slot strip, 3 of the time strip, 4 of the panel controls.
- [X] T-R03G1906-052 (lead) Copy the nine stills, look at each, commit them.
  - Files: `docs/apps/pendulum-timeglass/stills-input/ios27/` (nine PNGs, `SHA256SUMS` by `shasum -a 256`).
  - Expected: nine stills at 0/255, sums ok, the earlier stills untouched. In each picture the selected pendulum is
    found, at once or, on pt-081, at the width of a phone (reworded at implement, 2026-12-27; see research.md); the
    chosen slot is brighter than its neighbours; the scrub picture shows another tick than the
    level's first. One sentence per picture goes into research.md. iOS 26.5 is left to X-R03-G19.
  - Check: `stills-copy-equal`: `python3 scripts/compare_stills.py --a docs/apps/pendulum-timeglass/stills-input/ios27
    --b <export>/docs/apps/pendulum-timeglass/stills-input/ios27 --ids pt-001-selection pt-001-slot pt-001-scrub
    pt-041-selection pt-041-slot pt-041-scrub pt-081-selection pt-081-slot pt-081-scrub --limit 0`.
  - Check: `lit-stills-unchanged`: `git diff --exit-code --stat <base> -- docs/apps/pendulum-timeglass/stills
    docs/apps/pendulum-timeglass/stills-lit`.
  - Requirements: FR-012; SC-007, SC-008.
  - Depends on: T-050. — Verified 2026-12-27: `stills-copy-equal` exit 0, 9 stills at difference 0; `lit-stills-unchanged` exit 0; each picture looked at, also at the width of a phone; on pt-081 the selection is recognisable, not striking (research.md).

## Phase 9: Polish and close (lead)

- [X] T-R03G1906-053 (lead) Documented declarations and the contract's names.
  - Files: `contracts/interaction.md`, `data-model.md` of the spec directory when a name differs.
  - Expected: 0 undocumented three times; the growth over the 430 of T-001 is listed line by line, and every new name
    stands in the contract. Equal text in one folder counts once.
  - Check: `documented-decls`: `python3 scripts/check_public_api.py --packages
    Packages/ExperiencesRound03/PendulumTimeglass --baseline .build/r03g1906-pt-api.txt --update`.
  - Check: `documented-api-pt-scene`: `python3 scripts/check_documented_api.py --sources
    Packages/ExperiencesRound03/PendulumTimeglass/Scene`.
  - Check: `documented-api-pt-experience`: `python3 scripts/check_documented_api.py --sources
    Packages/ExperiencesRound03/PendulumTimeglass/Experience`.
  - Requirements: FR-012; CLAUDE.md rule 13.
  - Depends on: T-050. — Verified 2026-12-27: `documented-decls` 543 declarations after 430, 0 undocumented; every new name stands in the contract, which gained the three members every input view has; both documented-api rows exit 0.
- [ ] T-R03G1906-054 (lead) The mirror of CI group e, alone, after the last source change.
  - Files: none; `.github/workflows/ci.yml` only when the limit is passed.
  - Expected: exit 0, about 354 … 384 s *(estimate)*. Past 432 s it is repeated once on an idle machine and the value
    written into `docs/automatedtesting.md`; past 459 s Pendulum Timeglass moves to the next free group letter, read
    from `ci.yml` then, before the push, and both groups are measured. Tests are not cut to fit.
  - Check: `ci-mirror-e`: `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    'PendulumTimeglass|TimeLockLabyrinth'`.
  - Requirements: exit gates of spec.md.
  - Depends on: T-050.
- [ ] T-R03G1906-055 (lead) README and testing document.
  - Files: `README.md` (the R03-G19 row and the date, staged as a blob), `docs/automatedtesting.md` (suites, counts, the
    first simulator row, pin rule, "Last updated").
  - Expected: only facts with a run-check; `git diff --cached` shows this gate's hunks only.
  - Check: `docs`: `python3 scripts/validate_docs.py`.
  - Requirements: CLAUDE.md rules 16 and 17.
  - Depends on: T-051, T-052, T-053, T-054.
- [ ] T-R03G1906-056 (lead) The script tests, then the steering check.
  - Files: none.
  - Work: the three script rows alone and one after the other. No build, run-check, tick or ledger write of any gate
    runs beside them.
  - Expected: exit 0 three times with their test counts; the steering check passes.
  - Check: `script-tests-a`: `python3 scripts/test_scripts.py -k '__main__.[A-L]*'`.
  - Check: `script-tests-b`: `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'`.
  - Check: `script-tests-c`: `python3 scripts/test_scripts.py -k 'tool_tests_*'`.
  - Check: `autocreator`: `python3 scripts/validate_autocreator.py`.
  - Requirements: exit gates of spec.md.
  - Depends on: T-055.
- [ ] T-R03G1906-057 (lead) Read CI; do not wait for it.
  - Files: none.
  - Expected: the state as printed. While the pushed commit has no finished run the tick says "CI read deferred"
    (owner's ruling of 2026-12-26) and claims no green run. A real failure is fixed before the next gate.
  - Check: `ci-read`: `gh run list --workflow ci.yml --branch main --limit 3`.
  - Requirements: exit gates of spec.md.
  - Depends on: T-056.
- [ ] T-R03G1906-058 (lead) Reconcile the documents with the code and write the hand-over into this file.
  - Files: the spec directory.
  - Work: fill the table "Measured values" of quickstart.md from the logs; predictions get their measured values;
    deviations become dated amendments. The hand-over names, gate by gate, the rows of plan §Risks handed to later
    gates: R03-G19-07 (clue marks, cues), R03-G19-08 (`qualityTiers` 4), R03-G19-10 (60 frame numbers a second, one
    pacer over level changes, the new level's drawing on the frame of the cut), R03-G20-06 and R03-G21-06 (adopt the
    three pieces, count their own flashes), X-R03-G19 (iOS 26.5, still comparison) and the device campaign.
  - Expected: `git show --stat` of the gate's commits names no `project.yml`, registration, scheme, entitlement,
    `Vendor/angle` or `External/projectm-ios` path.
  - Check: `docs-r2` (row `docs` again): `python3 scripts/validate_docs.py`.
  - Requirements: FR-001 … FR-012.
  - Depends on: T-057.
- [ ] T-R03G1906-059 (lead) Converge until nothing is appended.
  - Files: `tasks.md` of the spec directory and what the appended tasks name.
  - Work: `/speckit-converge`, then `/speckit-implement` for what it appended, each through its skill, in rounds. A
    change in `PT/Scene` or `PT/SceneTests` repeats the pin run (`interaction-host-4` …); one in a file the simulator
    compiles refreshes the export and repeats `sim-build-27`, `sim-27-base` and the rows that hold it; one in
    VisualCore opens a new window. Appended tasks take the next three-digit numbers.
  - Expected: a last round with nothing appended.
  - Check: the rows that the appended tasks name.
  - Requirements: FR-001 … FR-012; SC-001 … SC-008.
  - Depends on: T-058.
- [ ] T-R03G1906-060 (lead) The close.
  - Files: `README.md` (as a blob); the ledger, through its script only.
  - Work: every row has an exit-0 record; no pin is "RECORD"; the last pin run is later than the last test edit.
    `planning_index.py build` first if the index is stale, then `catalog` last; `seal`, `record --result pass`, the
    README row "R03-G19-06 pass" with its date, the pre-push scan, push, and `migration_ledger.py next`.
  - Expected: the ledger shows R03-G19-06 pass and names the next gate.
  - Check: `catalog`: `python3 scripts/build_catalog.py --check`.
  - Requirements: FR-001 … FR-012; SC-001 … SC-008.
  - Depends on: T-003, T-059.

## Phase 10: Second lift and the lit rod

Added at implement, 2026-12-27.

Reason: the plan of R03-G20-06 would have copied two pieces of this game (CLAUDE.md rule 13), and the first stills showed
that a lit bob alone is not found among four pendulums. This phase runs before T-053.

- [X] T-R03G1906-061 (lead) `TickScrubSession`, its tests and its adoption.
  - Files: `Packages/VisualCore/Sources/VisualCoreScenes/TickScrubSession.swift`,
    `Packages/VisualCore/Tests/VisualCoreScenesTests/TickScrubSessionTests.swift`,
    `Packages/ExperiencesRound03/PendulumTimeglass/Scene/PendulumTimeglassInteraction.swift`.
  - Expected: S1 … S4 of contracts/shared.md §4 pass; the interaction digest does not move.
  - Check: `scrub-host-r2`, `interaction-host-4`, `documented-api-scenes-r2`, `type-check-scan-vc-r2`.
  - Requirements: FR-R03G1906-004; CLAUDE.md rule 13. Depends on: T-R03G1906-042. — Verified 2026-12-27: `scrub-host-r2` 10 tests, `interaction-host-4` 43 tests with the unchanged digest, `documented-api-scenes-r2` and `type-check-scan-vc-r2` exit 0.
- [X] T-R03G1906-062 (lead) `PuzzleTimeStrip`, its tests and its adoption.
  - Files: `Packages/VisualCoreRendering/Sources/VisualCoreUI/PuzzleTimeStrip.swift`,
    `Packages/VisualCoreRendering/Tests/VisualCoreUITests/PuzzleTimeStripTests.swift`,
    `Packages/ExperiencesRound03/PendulumTimeglass/Experience/PendulumTimeglassSlotStrip.swift`,
    `Packages/ExperiencesRound03/PendulumTimeglass/ExperienceTests/PendulumTimeglassInputTests.swift`.
  - Expected: contracts/shared.md §5; the strip tests of the game pass with unchanged texts, identifiers and sizes.
  - Check: `sim-build-27-ui-r2`, `sim-27-strip-r2`, `documented-api-ui-r2`.
  - Requirements: FR-R03G1906-004; SC-R03G1906-003. Depends on: T-R03G1906-061. — Verified 2026-12-27: `sim-build-27-ui-r2` and `sim-27-strip-r2` exit 0 (13 tests), `documented-api-ui-r2` exit 0.
- [X] T-R03G1906-063 (lead) API baseline and the reference regression of the second VisualCore window.
  - Files: `docs/api/visualcore-public-api.txt`, both package READMEs.
  - Expected: 6,686 public declarations, 12 added and none removed; 7 of 7 reference steps; `visualcore-tests-r2`
    without a failure. No other gate has a VisualCore change open until then.
  - Check: `api-update-r2`, `api-r2`, `reference-1-r2`, `reference-2-x-r2`, `visualcore-tests-r2`.
  - Requirements: CLAUDE.md rule 13; constitution II-a. Depends on: T-R03G1906-062. — Verified 2026-12-27: `api-r2` 6,686 declarations, 12 added, none removed; `reference-1-r2` 3 of 3 and `reference-2-x-r2` 4 of 4 steps; `visualcore-tests-r2` 958 and 128 tests. The window is closed.
- [X] T-R03G1906-064 (lead) The selected pendulum's rod is lit (codes 1 … 3).
  - Files: `PendulumTimeglassLitDrawing.swift`, `PendulumTimeglassHighlightParityTests.swift`,
    `PendulumTimeglassHighlightTwinTests.swift` of Pendulum Timeglass.
  - Expected: eleven lit grids, the shadow alone unlit; the rod rises by at least 0.05 wherever it has 8 visible
    pixels; the five recorded stills are unchanged; nine new stills, looked at beside the unselected ones.
  - Check: `look-twin-r2`, `sim-27-base-r2`, `sim-27-lit-r2`, `sim-27-r2`.
  - Requirements: FR-R03G1906-007; SC-R03G1906-007. Depends on: T-R03G1906-046. — Verified 2026-12-27: `look-twin-r2` 6 tests, `sim-27-base-r2` 8, `sim-27-lit-r2` 28, `sim-27-r2` 43 and 22; rod rises 0.1141 … 0.1394 at gain 0.2 where it has 8 pixels or more; five recorded stills byte-equal.

## Phase 11: Nearer than the first view

Added at implement, 2026-12-27.

Reason: a planning model finds up to 5 flashes a second when steps are played with the camera nearer than the first
view. There every change becomes a cut. `BoundedOrbit.isNearerThanAuthored` comes with the VisualCore change of
R03-G23-06 (T-R03G2306-012).

- [ ] T-R03G1906-065 (lead) `allowsSteps`, its host test and the near flash cases.
  - Files: `Packages/ExperiencesRound03/PendulumTimeglass/Scene/PendulumTimeglassInteraction.swift`,
    `Packages/ExperiencesRound03/PendulumTimeglass/SceneTests/PendulumTimeglassPacingTests.swift`,
    `Packages/ExperiencesRound03/PendulumTimeglass/ExperienceTests/PendulumTimeglassPacingFlashTests.swift`.
  - Work: `allowsSteps` is false while the orbit is nearer than its authored distance. `nearCameraAllowsNoSteps` plays
    the caller: steps at first, turned, reset and farther; cuts 10 frames apart nearer. `testNearCameraStaysCalm` draws
    the two cases of SC-R03G1906-006 near and with the camera coming nearer inside a step; a third series with forced
    steps is printed and not judged.
  - Expected: 7 host tests; 5 XCTests, at most 3 flashes *(prediction)*. If a transition shows a fourth, the rule needs
    a longer rest after a step that ended near; the bound never grows.
  - Check: `near-host`: `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    PendulumTimeglassPacingTests`.
  - Check: `sim-build-27-near`: `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
    --scheme ExperiencesRound03-Package --destination sim-27.2 --action build-for-testing`.
  - Check: `sim-27-near`: `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
    --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing
    PendulumTimeglassExperienceTests/PendulumTimeglassPacingFlashTests --result-name r03g1906-sim-27-near`.
  - Requirements: FR-R03G1906-006, FR-R03G1906-007; SC-R03G1906-006.
  - Depends on: T-R03G1906-063, T-R03G2306-012.

## Dependencies and order

- **Free now:** T-001, T-002 → T-003, T-004; F: T-025 → T-026 → T-027 (gain confirmed); every
  draft.
- **VisualCore window:** A: T-005 → T-006, T-007 → T-008; B: T-009 → T-010 → **T-R03G1806-011
  green** → T-011 → T-012 → T-013 (the window closes; **R03-G24-04 comes next**).
- **Host layer:** T-004, T-027, T-013 → T-045 → T-046.
- **iOS layer and simulator:** T-046 → T-047 → T-048 (first row `sim-27-base`) → T-049 → T-050 → T-052;
  T-051 after T-048.
- **Agent chains** (drafts; free from T-002 on, each in its own files):
  - C: T-018, T-017 → T-021 → T-024 → T-030 → T-036 → T-041.
  - D: T-015 → T-020 → T-029 → T-035 → T-040.
  - E: T-014 → T-016 → T-019 → T-023 → T-028 → T-034 → T-039; T-042 after T-007.
  - G: T-032 → T-033 → T-043. H: T-037 → T-038. I: T-031, T-044. B: T-022 after T-010.
- **Close:** T-052, T-051, T-053, T-054 → T-055 → T-056 → T-057 → T-058 → T-059 → T-060.
  T-003 needs an idle machine and blocks only the close.
- **Stories:** US1 has no story before it. US2 needs US1's selection. US3 needs US2's tick; its highlight stands alone.
  US4 needs US3's readings. US5 needs US4's commands and the pacer.

## Parallel groups

1. At once after T-002: A (T-005, T-007), B (T-009), C (T-018), D (T-015), E (T-014), F
   (T-025), H (T-037), I (T-044). Eight agents.
2. As soon as their tests stand: A (T-006, T-008), B (T-010, then T-022), C (T-017), F (T-026), I
   (T-031), then G (T-032). Nine agents in all, below the ten allowed.
3. US1 … US5: C and D write sources while E writes the tests of the same story one step ahead; G, H and I work beside
   them.
4. Alone, always: every `swift build` and `swift test`, the models, both reference chunks, the mirror, every simulator
   run and every script-test run.

## Implementation strategy

- **First increment, shippable alone:** the window commit (T-012) with its green reference rows: three pieces that three
  games use.
- **MVP:** US1: select a pendulum, press a slot, one edit, proven by the toggle transcripts of T-019.
- **Increments:** US2 (scrub), US3 (readings, depth, camera, highlight), US4 (keys and VoiceOver), US5 (refusals and
  pacing), then the simulator pass and the stills. The gate closes only with all five stories.
- **Early proofs:** the gain on the CPU (T-027), the pacer with falling frame numbers (T-011), the command during a
  scrub (T-045), the unmoved recorded picture (T-048) and the flash count (T-049) come before anything that
  rests on them.

## Traceability

| Requirement | Tasks |
|---|---|
| FR-R03G1906-001 pure controller, one flow, one action per intent | T-002, T-014, T-018, T-019, T-021, T-038, T-045, T-050, T-058 … T-060 |
| FR-R03G1906-002 one pick on the drawn picture and present | T-002, T-016 … T-018, T-028, T-033, T-037, T-045, T-050, T-058 … T-060 |
| FR-R03G1906-003 a tap selects and reads, no action | T-002, T-019, T-021, T-028 … T-030, T-045, T-050, T-058 … T-060 |
| FR-R03G1906-004 slot strip, one toggle per press | T-002, T-009, T-010, T-019 … T-022, T-037, T-045, T-047, T-050, T-051, T-058 … T-060 |
| FR-R03G1906-005 scrub, shown tick, commands end a touch | T-002, T-005, T-006, T-011, T-023, T-024, T-045, T-050, T-058 … T-060 |
| FR-R03G1906-006 one frame-indexed pacer | T-002, T-003, T-007, T-008, T-011, T-015, T-037, T-042 … T-044, T-046, T-047, T-049, T-050, T-058 … T-060 |
| FR-R03G1906-007 bounded orbit, pinch, reset | T-002, T-018, T-028, T-030, T-033, T-037, T-045, T-047, T-048, T-050, T-058 … T-060 |
| FR-R03G1906-008 highlight of the selected pendulum | T-002, T-014, T-015, T-022, T-025 … T-027, T-031 … T-033, T-037, T-043, T-047, T-048, T-050, T-058 … T-060 |
| FR-R03G1906-009 keyboard table | T-002, T-034 … T-038, T-045, T-047, T-050, T-058 … T-060 |
| FR-R03G1906-010 accessibility elements and actions | T-002, T-034 … T-038, T-045, T-047, T-050, T-058 … T-060 |
| FR-R03G1906-011 refusals, cue and text | T-002, T-023, T-034, T-036, T-039 … T-041, T-045, T-050, T-058 … T-060 |
| FR-R03G1906-012 deterministic replay, equal results | T-002, T-011 … T-014, T-019, T-034, T-037, T-039, T-045, T-046, T-050, T-052, T-053, T-058 … T-060 |

| Success criterion | Tasks |
|---|---|
| SC-R03G1906-001 20 touch transcripts and the command during a scrub | T-005, T-019, T-023, T-039, T-045, T-050, T-059, T-060 |
| SC-R03G1906-002 64 points on three levels | T-016, T-028, T-045, T-059, T-060 |
| SC-R03G1906-003 strip and tick buttons, every slot by key | T-009, T-010, T-019, T-022, T-034, T-037, T-045, T-050, T-051, T-059, T-060 |
| SC-R03G1906-004 camera transcripts | T-023, T-028, T-045, T-059, T-060 |
| SC-R03G1906-005 key and accessibility transcripts, 10 refusals | T-034, T-039, T-045, T-050, T-059, T-060 |
| SC-R03G1906-006 calm picture | T-003, T-007, T-008, T-011, T-042, T-044, T-046, T-049, T-059, T-060 |
| SC-R03G1906-007 highlight and the unmoved recorded stills | T-025 … T-027, T-031 … T-033, T-048, T-050, T-052, T-059, T-060 |
| SC-R03G1906-008 replay twice, nine stills | T-037, T-039, T-045, T-046, T-050, T-052, T-059, T-060 |

| Scenario | Test | Task |
|---|---|---|
| US1-1, 2 | `stripPressSendsOneToggle` | T-019 |
| US1-3 | `pickingAgreesWithTheRayTest`, `tapsSelectAndRead` | T-028 |
| US1-4 | `toggleKeepsTheShownTick` | T-019 |
| US2-1, 2 | `scrubFollowsTheFinger` | T-023 |
| US2-3 | `discardedScrubReturns`, `commandEndsTheTouch` | T-023 |
| US2-4 | `scrubWorksAfterTheEnd` | T-023 |
| US3-1 | `orbitedBobHidesItsEcho` | T-028 |
| US3-2 | `tapsSelectAndRead`, `readingsAgreeWithDescribe` | T-028 |
| US3-3 | `dragBesideTheFieldOrbits`, `cameraStaysWithinLimits` | T-028 |
| US3-4 | `emptyTapClears` | T-028 |
| US4-1, 4 | `keyTable`, `keyAndAccessibilityMatchTouch` | T-034 |
| US4-2, 3 | `accessibilityControls`, `accessibilitySelectsFirst` | T-034 |
| US5-1, 2 | `refusalsAnswerAndKeepTheState` (7, 8) | T-039 |
| US5-3, 4 | `fastestInputKeepsTheRules`; `testFiveCasesStayCalmUnderReduceMotion`, `testFiveCasesStayCalm` | T-042, T-044 |
| US5-5 | `gainFollowsIncreaseContrast`, `testEverySelectedPartRises`, `testStripPressSendsOneToggle` | T-014, T-031, T-037 |

| Edge case or counterexample | Test | Task |
|---|---|---|
| Tick and slot; at the last tick; counterexample 2 | `echoIsReachedByTheSlotBefore`, `stripContentOfEveryLevel` | T-028, T-019 |
| One toggle, many ticks | `stripPressSendsOneToggle` (whole schedule) | T-019 |
| Shared position after the synced tick; swap | `readingsAgreeWithDescribe` | T-028 |
| Second finger or cancel; a command during a touch | `discardedScrubReturns`, `commandEndsTheTouch` | T-023 |
| Press on the bed; scrub let go at its first tick | `pressOnTheBed`, `scrubLetGoAtItsStart` | T-023 |
| The next level; a selection the next level lacks | `newLevelIsACutOfTheSamePacer`, `testPictureOfAnotherLevelChangesNothing`, `anotherLevelClears` | T-042, T-037, T-028 |
| Tap during a moving step | `tapDuringAStepHitsTheDrawnBob` | T-028 |
| A tap within 22 points of several dials; counterexample 1 | `pickingAgreesWithTheRayTest` | T-028 |
| Edits faster than the picture; an edit during a step | `fastestInputKeepsTheRules`, `editDuringAStepIsNeverBlended` | T-042 |
| A part whose codes failed | `failedCodesGiveAWholePart`, `testUncodedDialIsLitWhole` | T-016, T-037 |
| View resize during a gesture | `cameraStaysWithinLimits` | T-028 |
| The frame index goes backwards or repeats | `fallingFrameNeverDrawsAtOnce`, `sameCallsSameAnswers`, `fallingFrameNumbersKeepTheRests` | T-007, T-042 |
| Lit drawing fell back | `testFallbackDrawsWithTheControllersCamera` | T-037 |
| A refused drawing request | `testRefusedCutKeepsPictureAndHighlight` | T-037 |
| Stale tick | `refusalsAnswerAndKeepTheState` (3) | T-039 |
| Counterexample 3 (the frantic finger) | `cutsLieTenFramesApart`, `testFiveCasesStayCalm` | T-007, T-044 |

| Run-check row of plan.md | Task |
|---|---|
| `baseline`, `api-before`, `documented-decls-before` | T-001 |
| `flash-model`, `pacer-model`, `reset-model` | T-003 |
| `host-build` | T-004 |
| `scrub-host`, `pacer-host`, `type-check-scan-vc` | T-011 |
| `api-update`, `api`, `documented-api-parameters`, `documented-api-scenes`, `documented-api-ui` | T-012 |
| `sim-build-27-ui`, `reference-1`, `reference-2-x`, `visualcore-tests` | T-013 |
| `look-twin`, `look-pin-line`, `scene-pin-lines` | T-027 |
| `interaction-host-1`, `interaction-host-2`, `interaction-host-3` | T-045 |
| `pacing-host`, `host-scene-all` | T-046 |
| `type-check-scan`, `release-build`, `no-vc-copy` | T-047 |
| `sim-build-27`, `sim-27-base`, `sim-27-lit` | T-048 |
| `sim-27-pacing` | T-049 |
| `sim-27` | T-050 |
| `sim-27-strip` | T-051 |
| `stills-copy-equal`, `lit-stills-unchanged` | T-052 |
| `documented-decls`, `documented-api-pt-scene`, `documented-api-pt-experience` | T-053 |
| `ci-mirror-e` | T-054 |
| `docs` | T-055 |
| `script-tests-a`, `script-tests-b`, `script-tests-c`, `autocreator` | T-056 |
| `near-host`, `sim-build-27-near`, `sim-27-near` | T-065 |
| `ci-read` | T-057 |
| `catalog` | T-060 |

## Hand-over

- **R03-G19-07**: a mark of its own shape for the selected pendulum and the chosen slot; on pt-081 the selection is
  recognisable by its paler rod, not striking (research.md). Onboarding.
- **R03-G19-08**: `qualityTiers` of the core equals the looks of the drawing, with a package test.
- **R03-G19-10**: the cues; the frame index at 60 per second, also on a 120 Hz display; one pacer kept over a level
  change, which swaps drawing and level only when it returns the new level; the drawn snapshot for the input view.
- **Flat fallback, for R03-G19-10** (found at the checklist of R03-G20-06, 2026-12-27): the caller asks the pacer
  as under Reduce Motion as soon as the drawing reports a `fallbackReason`. The flat drawing cannot blend, so a step
  would jump at a frame that the pacer does not count.
- **X-R03-G19**: the same classes on iOS 26.5 and the nine stills within 2/255.
- **Device campaign**, prepared rows behind `guard-device`: touch latency, finger reach, VoiceOver, hardware keyboards.
