# Tasks: R03-G20-06 — Time-Lock Labyrinth: Touch and spatial interaction

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/interaction.md](contracts/interaction.md), [quickstart.md](quickstart.md),
[checklists/interaction.md](checklists/interaction.md) (40 of 40; its corrections F1 … F22 are in the documents and bind
here)

**Date**: 2026-12-27

**Corrected at tasks, 2026-12-27**: the ten faults found while drafting (K1 … K10) are settled in the documents. The
list stands at the end of plan.md.

**Format**: `- [ ] T-R03G2006-NNN [P?] [USn?] (owner) title`, then Files, Work, Expected, Check, Requirements and
Depends on. `[P]` runs beside the other owners' open tasks, because it writes other files; `[USn]` names the user story
of spec.md; the owner is the lead or one agent A … I. `T-0NN` is short for `T-R03G2006-0NN`; FR-0NN and SC-0NN are short
for FR-R03G2006-0NN and SC-R03G2006-0NN. Ids are three plain digits, never with a letter behind them. There are 56
tasks.

**No device and no owner tasks.** Touch latency, feel, VoiceOver and hardware keyboards on D1 → D2 → D3 belong to the
device campaign after ImplementationLock-100 (`guard-device`; D3 is never updated from iPadOS 26.5). No argv here names
a physical destination, and no simulator figure is a device figure.

**State at tasks time** (HEAD `955e48710`, read, not measured by a run-check of this gate):
- The shared pieces are in HEAD: `Pickable.coded`, `TwistInputSettings`, `endForCommand()` (`40a437737`);
  `DrawnStatePacer`, `SceneAnnouncements.finished` (`ba0c2c24f`); `TickPacer`, `TickScrub`, `PuzzleSlotStrip`
  (`23e16e274`); `TickScrubSession`, `PuzzleTimeStrip` (`7ba6db2d7`). Their three gates are still pending.
- `TimeLockLabyrinthSceneTests` holds 62 tests, `TimeLockLabyrinthExperienceTests` 26. The game has 516 public
  declarations, 0 undocumented. It is in CI group e with the filter `PendulumTimeglass|TimeLockLabyrinth`. Its sources
  did not change since `022f47700`.

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G20-06 --name <name> [--timeout <s>] --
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
  test row quotes each line `Test run with <n> tests`; the number must be above 0. A smaller number than the one named
  here fails the row; a test added or dropped later changes the number here first. The type-check scan exits 0 with
  warnings too: its tick quotes the number of new object files, which must be above 0, and of "took … to type-check"
  lines that name a file of this gate, which must be 0.
- **Ticks:** a box is ticked only after `exit=0` was read in the run-check record, never chained after an unread run.
  The tick names the date, the checks and every count as the log prints it. An agent's report is never evidence.
  `scripts/tick_task.py` commits the whole tree, so ticks go into the commit of their step by hand.
- **No assertion on wall-clock time.** Times are read from the logs and compared by the lead.
- **Alone, always:** every build, every test run, the models, the mirror, every simulator run and every script-test run.
- **`<base>`** is HEAD at T-001, written out as a hash in every argv. One value serves the gate.
- **`<export>`** is this gate's own `git archive HEAD` folder (`vc-export-g2006`), outside the Documents folder, with
  the built ANGLE frameworks cloned into it. It is written as a relative path; the real path stands only in the
  attested argv. Another gate's folder is never removed. Every simulator run of this gate starts from it on iOS 27.2;
  iOS 26.5 belongs to X-R03-G20.
- Drafts and briefs lie in a folder outside the repository; no argv names it. The model writes into
  `.build/r03g2006-model/`, which git ignores (corrected at analyze, 2026-12-27).
- **Paths:** `TL/` is `Packages/ExperiencesRound03/TimeLockLabyrinth/` in the ownership table; the tasks write
  paths in full.
- **Order:** tests are drafted before the code they prove, from the contracts, never from the code. A Swift target
  compiles only as a whole, so the host drafts of US1 … US5 are installed together (T-040) and the iOS drafts together
  (T-043); each story's tests are named in its phase and are read there.

### Ownership (one writer per file)

| Owner | Files | Tasks |
|---|---|---|
| Lead | `Packages/ExperiencesRound03/Package.swift`; `docs/apps/time-lock-labyrinth/stills-input/ios27/`; `README.md`, `docs/automatedtesting.md`; `.github/workflows/ci.yml` only at the 459 s line; the pin literal; this spec directory | T-001 … T-004, T-019, T-040 … T-056 |
| Agent A | `TL/SceneTests/TimeLockLabyrinthPickingTests.swift`, `TL/Scene/TimeLockLabyrinthPicking.swift` | T-007, T-008, T-023 |
| Agent B | `TL/Scene/TimeLockLabyrinthInteraction.swift` | T-009, T-012, T-016, T-026, T-029, T-034 |
| Agent C | `TL/SceneTests/TimeLockLabyrinthPacingTests.swift`, `TL/Scene/TimeLockLabyrinthPacing.swift` | T-035, T-036 |
| Agent D | `TL/Scene/TimeLockLabyrinthInputMap.swift` | T-006, T-011, T-025, T-028, T-033 |
| Agent E | `TL/SceneTests/TimeLockLabyrinthInteractionTests.swift`, `TL/SceneTests/Fixtures/interaction-transcripts.json` | T-005, T-010, T-015, T-024, T-027, T-032 |
| Agent F | `TL/SceneTests/TimeLockLabyrinthHighlightTwinTests.swift`, `TL/Scene/LabyrinthShading.swift` | T-017, T-018 |
| Agent G | `TL/Experience/TimeLockLabyrinthShaders.swift`, `TL/ExperienceTests/TimeLockLabyrinthLookParityTests.swift`, `TL/Experience/TimeLockLabyrinthLitDrawing.swift`, `TL/Experience/TimeLockLabyrinthGeometryDrawing.swift` | T-021, T-022, T-038 |
| Agent H | `TL/ExperienceTests/TimeLockLabyrinthInputTests.swift`, `TL/Experience/TimeLockLabyrinthSlotStrip.swift`, `TL/Experience/TimeLockLabyrinthInputView.swift` | T-013, T-014, T-030, T-031, T-037 |
| Agent I | `TL/ExperienceTests/TimeLockLabyrinthHighlightParityTests.swift`, `TL/ExperienceTests/TimeLockLabyrinthPacingFlashTests.swift` | T-020, T-039 |

- Nine agents, at most ten at once. They draft in `<scratch>`, hand each file over separately, and never build, run
  tests, tick, commit or push. After the install the file is the lead's.
- **Other gates write some of these files too:** `Package.swift`, `README.md`, `docs/automatedtesting.md` and `ci.yml`
  are read again before each edit, and only this gate's hunks are staged. `README.md` is staged only as a blob of HEAD's
  text plus this gate's hunk, never with `git add` or `git commit -a`.
- **Existing test files are not edited**, so the pinned digest lines cannot move. The one exception is a single line of
  `TimeLockLabyrinthLookParityTests.swift` (T-021).
- **Rules for every file:** Swift 6 strict concurrency; `///` docs with range, cost and determinism; plain `catch`
  around typed throws; loops instead of nested literals in tests; no clock, random source, absolute path, e-mail- or
  UUID-shaped literal; GL and UIKit code in `#if os(iOS)`; test seams inside `#if DEBUG || VISUALCORE_AUTOMATION`; the
  game's GLSL redefines no `vc_` function. The new suites use Swift Testing like the game's others, each named like its
  file; the GL and view suites are `@MainActor` and `.serialized`.

### Windows

- **This gate has no VisualCore window**: no change below `Packages/VisualCore` or `Packages/VisualCoreRendering`, no
  API update and no reference regression. T-052 proves it.
- **Free now:** T-001 … T-004, the highlight in the CPU twin (T-017 … T-019) and every draft.
- **No install waits for a sibling's record.** T-040 … T-043 need the four commits of §State in HEAD, and they are. If
  R03-G17-06, R03-G18-06 or R03-G19-06 still changes an adopted piece, the lead reads that commit, and the rows that use
  the piece run again on the new HEAD. Only the record of this gate comes after theirs (T-056).
- Before each install `pgrep -fl 'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing and
  `git status --short Packages .github` shows no foreign file. Nothing is edited while a run compiles the working tree.
- **Commits:** by the lead, explicit paths, no trailers, the gate's name in every subject. Each push follows a
  `python3 scripts/prepush_scan.py` whose result was read. **The commit of T-043 holds iOS files and is not pushed
  before `sim-build-27` exited 0** (T-044). A push takes every earlier commit along, so no gate pushes in between.

### RECORD rule

- `pinnedInteractionDigest` starts as "RECORD". While it does, the test prints `PROBE tl-interaction-digest <hex>` and
  passes. Two exit-0 runs on one tree must print the same value, and in both the action lists replayed by the Core, the
  model that knows no controller, must give the same fingerprints. Then the lead writes it, and a third run asserts it.
  The fixture's `fingerprint` and `digest` fields follow the same rule.
- No commit holds the literal "RECORD" in a source or fixture file; the starter fixture has no `digest` (T-004).
- The digest covers actions, not meshes, so it holds in every build type. A later change of a transcript, the controller
  or the rules' use resets it and repeats the three runs and `sim-27`.
- Existing pins are never edited: the look digest `87c5d40e…5936e64`, the five scene digests and the five sums of
  `docs/apps/time-lock-labyrinth/stills-lit/ios27/SHA256SUMS`. If one moves, the change is wrong, not the pin.

### Fixtures (deterministic)

Read again from the stored curriculum at tasks time. They are the expected side of `levelFactsMatchTheFixture`, not
evidence. No test of this gate uses random numbers.

| Level | Grid; gates, L, H; sentinels | Budget | Locked | `focusTick`, start and target | Start pattern per gate | Stored moves (gate:slot) | Used for |
|---|---|---|---|---|---|---|---|
| tl-001 | 4 × 4; 1, 3, 6; 1 | 6 | none | 4, 5 | 111 | 0:0, 0:2 | transcripts, scrub, readings, refusals, picks, stills |
| tl-015 | 4 × 3; 1, 2, 5; 1 | 6 | none | 1, 4 | 10 | 0:0, 0:1 | flash cases 1 and 6 |
| tl-019 | 4 × 3; 1, 2, 4; 1 | 6 | none | 3, 4 | 10 | 0:0, 0:1 | flash case 5 |
| tl-021 | 8 × 4; 2, 3, 9; 1 | 6 | 1 | 6, 9 | 001, 110 | 0:0, 0:2 | transcripts, lock |
| tl-026 | 7 × 4; 2, 3, 8; 1 | 6 | 1 | 4, 8 | 100, 011 | 0:0, 0:1 | picks, step pick |
| tl-027 | 8 × 3; 2, 3, 11; 1 | 6 | 1 | 6, 9 | 010, 011 | 0:0, 0:1 | flash cases 3 and 8 |
| tl-041 | 8 × 5; 2, 3, 12; 1 | 6 | none | 8, 11 | 011, 111 | 0:2, 1:0, 1:1 | transcripts, camera, stills |
| tl-043 | 6 × 3; 2, 2, 7; 2 | 6 | none | 1, 7 | 10, 00 | 0:0, 0:1, 1:1 | flash case 7, an edited schedule |
| tl-061 | 7 × 4; 3, 3, 17; 2 | 7 | 0 | 9, 15 | 010, 001, 010 | 1:1, 1:2, 2:1, 2:2 | order of the panes |
| tl-071 | 6 × 5; 2, 3, 15; 1 | 7 | none | 10, 14 | 010, 001 | 0:1, 0:2, 1:1, 1:2 | step length, flash case 2 |
| tl-076 | 5 × 4; 3, 3, 19; 2 | 8 | 0 | 10, 17 | 111, 001, 101 | 1:1, 1:2, 2:0, 2:1, 2:2 | a gate before a sentinel |
| tl-078 | 7 × 4; 3, 3, 14; 1 | 8 | 2 | 9, 12 | 110, 100, 001 | 0:0, 0:1, 0:2, 1:0, 1:2 | flash case 4 |
| tl-081 | 6 × 6; 3, 4, 26; 3 | 8 | none | 4, 24 | 1000, 1101, 1011 | 0:0, 0:3, 1:1, 1:3, 2:0, 2:3 | transcripts, picks, stills |
| tl-098 | 8 × 7; 4, 5, 30; 3 | 10 | 3 | 14, 28 | 11011, 01111, 10000, 00100 | 0:1, 0:3, 0:4, 1:1, 1:3, 1:4, 2:0, 2:2 | the crowded picture |

- 1 is an open slot, 0 a closed one, slot 0 first. The curriculum has 760 slots and 225 gates.
- **`r03-g20-cx-swap`** and **`r03-g20-cx-after`** stand in `TimeLockLabyrinthSceneFixtures.swift` of the same test
  target and are used from there. The level that is too late for its hold is tl-001 with horizon 5, built in the test.
- **Transcripts:** `Fixtures/interaction-transcripts.json`, version 1, viewport 390 × 844, synthetic timestamps, 61
  transcripts (data-model.md §Fixture). A step names a part, never a pixel. Witnesses, refusals and camera cases are
  built in the tests.
- **End-to-end scenario:** each transcript runs events → controller → `TimeLockLabyrinthPlay` → fingerprint, wanted tick
  and `TimeLockLabyrinthReplay` digest, on the host and on the iOS 27.2 simulator.

### Lessons carried (applied up front)

- **Look at the selected thing beside the unselected picture.** In R03-G19-06 every test passed while the rod of the
  selected pendulum was dark; only the first still showed it (`8d9ea0669`).
- The output of a selecting command must carry the new selection: it is made after the command, not in one expression.
- A command that only clears the pending value is not enough: the gesture restates its count, and the release still
  acts. `endForCommand()` comes first and a test lifts the finger afterwards.
- An unknown element id is refused before the touch is ended.
- **Look at the crowded level before a still is committed**, at 256 pixels and at phone width (R03-G19-06).
- A demand that the model itself breaks is no test: "more at 0.8" is asked on top faces and as pixel means only (K7).
- Cap, twin and "nothing else changed" are read without the glow; its knee adds up to 0.014 (K3).
- A test that compares a default argument with the same argument written out cannot fail.
- A luminance bound needs enough pixels: 0.05 is asked only of the whole selections of the three stills.
- `LitPartDrawing.draw` does not draw a class that is missing in the order: classes 10 … 12 must stand in it.
- The lit suite writes stills into the folder of the write switch, so `sim-27-base`, `sim-27-lit` and `sim-27-pacing`
  run with the switch unset.
- A host build does not compile what stands in `#if os(iOS)`; only `sim-build-27` does. VisualCoreUI does not compile
  for the Mac, so the host sees `LabyrinthStripSlot`, never `PuzzleSlot`.
- The slow-expression scan reports only what it compiles again: this gate's build folders are removed first.
- `compare_stills.py` skips a missing `SHA256SUMS` silently: the line that names the checked sums is required.

## Phase 1: Setup

- [X] T-R03G2006-001 (lead) Baselines, before any edit.
  - Files: none.
  - Work: write HEAD down as `<base>`; it must contain `7ba6db2d7`. Read `git log --oneline 022f47700..HEAD` over the
    paths of row `baseline` and over the manifest, and name what moved.
  - Expected: `baseline` prints nothing: the game's sources did not move since the plan. `documented-decls-before`
    prints 516 declarations, 0 undocumented. If either differs, the plan is read again before any draft.
  - Check: `baseline`: `git diff --exit-code --stat 022f47700 -- Packages/ExperiencesRound03/TimeLockLabyrinth
    docs/apps/time-lock-labyrinth`.
  - Check: `documented-decls-before`: `python3 scripts/check_public_api.py --packages
    Packages/ExperiencesRound03/TimeLockLabyrinth --baseline .build/r03g2006-tl-api-before.txt --update`.
  - Requirements: exit gates of spec.md.
  - Depends on: nothing. — Verified 2026-12-27: `<base>` fe52b9247. `baseline` empty: nothing of the game moved since 022f47700; `documented-decls-before` 516, 0 undocumented.
- [X] T-R03G2006-002 (lead) Freeze the names that cross two agents and write the briefs.
  - Files: none.
  - Work: the frozen list is contracts/interaction.md with K1 … K10 and A1 … A17. Each brief names its files, its
    contract section, the research decisions, the fixtures table below and the tests of its tasks. A change goes into
    the contract first.
  - Expected: all nine agents may draft at once. Their installs wait as §Windows says.
  - Check: none here.
  - Requirements: FR-001 … FR-012.
  - Depends on: nothing. — Verified 2026-12-27: one shared brief; four writers instead of nine letters (sources, tests, look, view), tests and sources by different agents; still one writer per file.
- [ ] T-R03G2006-003 (lead) Repeat the planning models.
  - Files: none.
  - Work: one row after the other, alone on the machine. The frames and toggles of the `mixed-…` rows are made first
    with the calls of quickstart.md §Model; each call stays under 290 s.
  - Expected: turn: travel error at most 2.3e-13 points. Gains: every part rises at 0.16, and on the SC-008 levels
    more at 0.8. Find: 635, 153 and 111 pixels. Memory below 1 MB. No mixed series above 7 swings, which is 3 flashes
    (7 only on tl-071). All are predictions, never evidence of the Swift code.
  - Check: `still-check`: `python3 -I -B .autonomy/private/lead-scripts/g2006/still_check.py`. It is the first row; if
    it fails, the others are not run.
  - Check: `turn-model`: `python3 -I -B .autonomy/private/lead-scripts/g2006/quarter_turn.py`.
  - Check: `gain-model`: `python3 -I -B .autonomy/private/lead-scripts/g2006/gain_model.py`.
  - Check: `find-model`: `python3 -I -B .autonomy/private/lead-scripts/g2006/find_model.py`.
  - Check: `pane-model`: `python3 -I -B .autonomy/private/lead-scripts/g2006/pane_order.py`.
  - Check: `memory-model`: `python3 -I -B .autonomy/private/lead-scripts/g2006/memory_model.py`.
  - Check: `mixed-model`: `python3 -I -B .autonomy/private/lead-scripts/g2006/mixed_series.py series
    .build/r03g2006-model/frames 12`.
  - Check: `mixed-orders`: `python3 -I -B .autonomy/private/lead-scripts/g2006/mixed_series.py ordered
    .build/r03g2006-model/frames 0 100 1 12`.
  - Check: `mixed-highlights`: `python3 -I -B .autonomy/private/lead-scripts/g2006/mixed_series.py ordered
    .build/r03g2006-model/frames 0 100 2 12`.
  - Check: `mixed-toggles`: `python3 -I -B .autonomy/private/lead-scripts/g2006/mixed_series.py ordered
    .build/r03g2006-model/toggles 0 100 1 12`.
  - Requirements: FR-005 … FR-008; SC-006, SC-007 (model parts).
  - Depends on: nothing; an idle machine.
- [X] T-R03G2006-004 (lead) Package manifest and the starter fixture.
  - Files: `Packages/ExperiencesRound03/Package.swift`;
    `Packages/ExperiencesRound03/TimeLockLabyrinth/SceneTests/Fixtures/interaction-transcripts.json` (new; agent E owns
    it afterwards).
  - Work: `TimeLockLabyrinthExperience` and `TimeLockLabyrinthExperienceTests` gain `VisualCoreUI` (package
    `VisualCoreRendering`, iOS only), as `PendulumTimeglassExperience` has it. `TimeLockLabyrinthSceneTests` gains
    `resources: [.copy("Fixtures")]`. The starter is `{ "version": 1, "transcripts": [] }`, without a `digest` (K10).
    Commit.
  - Expected: `awaited-pieces` prints seven lines. The package builds with its tests; the manifest diff changes these
    three targets only.
  - Check: `awaited-pieces`: `git grep -n -E -e "public struct
    (TickPacer|TickScrub|DrawnStatePacer|PuzzleSlotStrip|TickScrubSession|PuzzleTimeStrip)[<: ]" -e "static let
    finished" -- Packages/VisualCore/Sources Packages/VisualCoreRendering/Sources`.
  - Check: `host-build`: `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests`.
  - Requirements: FR-012; plan §Technical Context.
  - Depends on: T-001. — Verified 2026-12-27: `awaited-pieces` seven lines; `host-build` exit 0; the manifest diff touches the three named targets only.

## Phase 2: Foundational (blocks every story)

- [X] T-R03G2006-005 [P] (agent E) The frame of the interaction tests.
  - Files: `Packages/ExperiencesRound03/TimeLockLabyrinth/SceneTests/TimeLockLabyrinthInteractionTests.swift` (new);
    `Packages/ExperiencesRound03/TimeLockLabyrinth/SceneTests/Fixtures/interaction-transcripts.json`.
  - Work: the decoder with the assistive step (K6); the resolver of named parts (a projected triangle centre that the
    test's own ray test names as the part, else the nearest uncovered triangle); the rig (level, drawn scene, present,
    controller, play, tick). `LabyrinthSceneFixtures.cxSwap()` and `cxAfter()` exist and are used as they stand.
    Expected values come from the Core alone or are written by hand, never from the controller. Tests:
    - `fixtureIsWellFormed`: version 1; 61 transcripts, 20 touch, 20 key, 20 access and 1 command-during-scrub; id and
      method unique together. An unknown version, step, method or level fails the test;
    - `levelFactsMatchTheFixture`: the fixtures table above;
    - `inputSettingsRefuseOutOfRange`: each of the six values below and above its range and, where it is a double, not
      finite; with two bad values the first in order is named; `contrastGain` below `highlightGain` is refused; the
      reason code is `r3-g20.input`;
    - `gainFollowsIncreaseContrast`: 0.16 and 0.8 by the standard settings.
  - Expected: They pass at T-041.
  - Check: none here.
  - Requirements: FR-001, FR-008, FR-012; §Input schema of spec.md.
  - Depends on: T-002. — Verified 2026-12-27: installed; its named tests exist and pass in `host-scene-all` (144 tests in 10 suites, exit 0).
- [X] T-R03G2006-006 [P] (agent D) Settings, commands and their error.
  - Files: `Packages/ExperiencesRound03/TimeLockLabyrinth/Scene/TimeLockLabyrinthInputMap.swift` (new).
  - Work: `LabyrinthInputGame`, `LabyrinthInputError`, `LabyrinthInputSettings` and `LabyrinthKeyCommand` by the
    contract. Ranges, standards and the order of the checks are the table of data-model.md §Settings.
  - Expected: `inputSettingsRefuseOutOfRange` and `gainFollowsIncreaseContrast` pass at T-041.
  - Check: none here.
  - Requirements: §Input schema of spec.md; FR-006, FR-008.
  - Depends on: T-002, T-005. — Verified 2026-12-27: installed; its named tests exist and pass in `host-scene-all` (144 tests in 10 suites, exit 0).
- [X] T-R03G2006-007 [P] (agent A) Tests of pickables and targets, written first.
  - Files: `Packages/ExperiencesRound03/TimeLockLabyrinth/SceneTests/TimeLockLabyrinthPickingTests.swift` (new).
  - Work: 7 tests:
    - `pickIdsAreDisjoint`: the blocks at the rules' limits: 54, 6, 6, 4, 2 and 3, and the blocker; at most 75;
    - `pickablesCoverEveryPart`: 100 starts: exactly the slots, hubs, frames, drawn panes, echo fields, traveler,
      sentinels and rail of the level; board, route tiles, sentinel rails, verdict marks and pointer spheres never;
      the rail is code 0 of the cursor part alone. The largest number (41 predicted: tl-082, 087, 094, 096 and 099,
      during a step into a tick with other doors closed; 40 at rest at `focusTick`; tl-098 has 40 there and 41 with its
      target schedule, corrected at implementation, 2026-12-27) and the bytes are `PROBE`
      lines, the bytes below 1 MB. The 100 compiled starts are one `static let` of the suite, because each sweep costs
      8 s in a debug build (corrected at analyze, 2026-12-27);
    - `echoFieldsGiveTheirTick`: every body and tick of tl-001, tl-061 and tl-098: the centre of the echo and 0.10
      above and below it give its tick; a height that is not finite gives nothing;
    - `elementFramesUseTheElementIds`: gate k has the id k, Time has 16; the set equals the ids of `controls`;
    - `failedCodesPickTheWholeGate`: an uncoded dial gives its gate without a slot;
    - `foreignSceneOnlyBlocks`: a snapshot of another level gives the blocker only;
    - `targetsOfEveryPick`: echoes and rail scrub with limit H; slots, gates, traveler and sentinels are selectable;
      blocker and none.
  - Expected: they pass at T-040.
  - Check: none here.
  - Requirements: FR-002; SC-002.
  - Depends on: T-002. — Verified 2026-12-27: installed; its named tests exist and pass in `host-scene-all` (144 tests in 10 suites, exit 0).
- [X] T-R03G2006-008 (agent A) Pickables, `pick` and `target`.
  - Files: `Packages/ExperiencesRound03/TimeLockLabyrinth/Scene/TimeLockLabyrinthPicking.swift` (new).
  - Work: `LabyrinthControl`, `LabyrinthPick`, `LabyrinthDrawnScene` and `TimeLockLabyrinthPicking` by the contract and
    data-model.md §Pick ids. `Pickable.coded` cuts dials and rail; one echo field per body shares the snapshot's
    vertices; traveler, sentinels, panes and rail stand where `LabyrinthStateUniforms` puts them at the drawn present.
    The resting pickables are cut once per snapshot.
  - Expected: T-007 passes at T-040.
  - Check: none here.
  - Requirements: FR-002.
  - Depends on: T-007. — Verified 2026-12-27: installed; its named tests exist and pass in `host-scene-all` (144 tests in 10 suites, exit 0).
- [X] T-R03G2006-009 [P] (agent B) Types, `ScrubTurn` and the touch frame of the controller.
  - Files: `Packages/ExperiencesRound03/TimeLockLabyrinth/Scene/TimeLockLabyrinthInteraction.swift` (new).
  - Work: `LabyrinthSelection`, `LabyrinthFeedback`, `LabyrinthInputState`, `LabyrinthInteractionOutput`; the stored
    values with one `TickScrubSession`; `init`, `reframe`, `time`, `cancel` and `handle` in the four steps of contract
    §Rules: end a stale turn, turn the location, `handleTwistTouch` with `ended: false` always, end the turn when no
    pointer is left. `turn.begin(at:)` is called for an echo or the rail only. Every output is made last, after the
    change.
  - Expected: proven by the story tests at T-041. The controller reads no clock, random source or device state.
  - Check: none here.
  - Requirements: FR-001, FR-002, FR-005, FR-007.
  - Depends on: T-002, T-005. — Verified 2026-12-27: installed; its named tests exist and pass in `host-scene-all` (144 tests in 10 suites, exit 0).

**Checkpoint:** the types stand; the stories can be drafted in parallel.

## Phase 3: US1 — Open or close a slot (P1) — MVP

**Goal:** a tap picks a gate, a press on the strip toggles one slot for one edit.

**Independent test:** a host transcript of a scene tap and a strip press on a compiled level gives a known action list
and final fingerprint.

- [X] T-R03G2006-010 [P] [US1] (agent E) Edit transcripts and the content of the strip.
  - Files: `Packages/ExperiencesRound03/TimeLockLabyrinth/SceneTests/TimeLockLabyrinthInteractionTests.swift`;
    `Packages/ExperiencesRound03/TimeLockLabyrinth/SceneTests/Fixtures/interaction-transcripts.json`.
  - Work: the 20 `touch` transcripts (tl-001, 021, 041, 081 × select and toggle; toggle and undo; scrub to the last
    tick and back; scrub discarded by a second finger; orbit then toggle). Actions and ticks are written by hand from
    the spec. Tests:
    - `touchTranscripts`: all 20: action list, wanted ticks and fingerprint;
    - `slotPressSendsOneToggle`: tl-001: gate 0, then slot 2: one `.toggle(gate: "g0", slot: 2, tick:)`, one edit, the
      schedule is `TimeLockLabyrinthRun.applied` of the old one; slot 2 again leaves two edits spent; Undo instead
      gives the edit back;
    - `pressWithoutEffectSaysSo`: tl-001, slot 0: the edit is spent, the run is equal, the text ends with "the run is
      unchanged"; slot 2 changes the run and the text does not say it;
    - `onlySlotPressesSendActions`: a tap on every kind of part and on empty space, a scrub, an orbit, a gate change
      and a slot move send nothing;
    - `toggleKeepsTheShownTick`: tick t stays t on all four levels;
    - `witnessesEndSolved`: the stored moves of the four levels through the strip, 2, 2, 3 and 6 presses, then Check;
    - `stripContentOfEveryLevel`: 760 slots: number, open, next (t mod L at the wanted tick, none at tick H), chosen;
      the title with ", locked"; no slot without a selection; earlier and later.
  - Expected: They pass at T-041.
  - Check: none here.
  - Requirements: FR-001, FR-003, FR-004, FR-012; SC-001, SC-003.
  - Depends on: T-005. — Verified 2026-12-27: installed; its named tests exist and pass in `host-scene-all` (144 tests in 10 suites, exit 0).
- [X] T-R03G2006-011 [US1] (agent D) The strip's content and the slot texts.
  - Files: `Packages/ExperiencesRound03/TimeLockLabyrinth/Scene/TimeLockLabyrinthInputMap.swift`.
  - Work: `LabyrinthStrip`, `LabyrinthStripSlot`, `strip(level:play:selection:wantedTick:)`, `slotText`,
    `toggleAction`, `gateLabel`, `selectGateFirst`.
  - Expected: `stripContentOfEveryLevel` passes at T-041.
  - Check: none here.
  - Requirements: FR-004.
  - Depends on: T-006, T-010. — Verified 2026-12-27: installed; its named tests exist and pass in `host-scene-all` (144 tests in 10 suites, exit 0).
- [X] T-R03G2006-012 [US1] (agent B) Selection by tap and the one toggle.
  - Files: `Packages/ExperiencesRound03/TimeLockLabyrinth/Scene/TimeLockLabyrinthInteraction.swift`.
  - Work: `.select` of slots, hub, frame and pane: a gate that was selected keeps its chosen slot, another starts at
    slot 0. `toggleSlot(s)` and `toggleChosen` choose the slot and send one toggle; on a locked gate they send nothing
    while the play is open, and send it after the end. No tap makes an action.
  - Expected: T-010 passes at T-041, its scrub rows with T-016.
  - Check: none here.
  - Requirements: FR-001, FR-003, FR-004.
  - Depends on: T-008, T-009, T-010, T-011. — Verified 2026-12-27: installed; its named tests exist and pass in `host-scene-all` (144 tests in 10 suites, exit 0).
- [X] T-R03G2006-013 [P] [US1] (agent H) Simulator tests of the strip, written first.
  - Files: `Packages/ExperiencesRound03/TimeLockLabyrinth/ExperienceTests/TimeLockLabyrinthInputTests.swift` (new).
  - Work: hosted in a window. Tests:
    - `slotAndTickButtonSizes`: loops of 2 … 8, built by hand, because the curriculum stops at 5; a 390-point window,
      default text size: every slot button and both tick buttons at least 44 × 44, one row, none overlap; at an
      accessibility size the strip stacks;
    - `pressesSendOneCommand`: through `perform(_:)`: slot, "Earlier" and "Later" one command each; the tick buttons
      stay without a selection; the identifiers of the contract;
    - `openIsToldByShapeAndWord`: both states differ in symbol and word; open slots are outlined under Increase
      Contrast; symbols add no accessibility element.
  - Expected: they pass at T-046.
  - Check: none here.
  - Requirements: FR-004, FR-008; SC-003.
  - Depends on: T-002. — Verified 2026-12-27: installed; the input suite passes with 18 tests in `sim-27`.
- [X] T-R03G2006-014 [US1] (agent H) The wrapper of the strip.
  - Files: `Packages/ExperiencesRound03/TimeLockLabyrinth/Experience/TimeLockLabyrinthSlotStrip.swift` (new).
  - Work: `TimeLockLabyrinthSlotStrip` over the shared `PuzzleTimeStrip`. It copies `LabyrinthStripSlot` field by field
    into `PuzzleSlot` and holds no rule.
  - Expected: T-013 passes at T-046.
  - Check: none here.
  - Requirements: FR-004, FR-008; SC-003.
  - Depends on: T-011, T-013. — Verified 2026-12-27: installed; the input suite passes with 18 tests in `sim-27`.

## Phase 4: US2 — Climb through time (P1)

**Goal:** a drag up from the echoes changes the shown tick, free of charge.

**Independent test:** host transcripts of drags give the expected shown ticks, no action and an unchanged fingerprint.

- [X] T-R03G2006-015 [P] [US2] (agent E) Turn and scrub tests, and the command during a scrub.
  - Files: `Packages/ExperiencesRound03/TimeLockLabyrinth/SceneTests/TimeLockLabyrinthInteractionTests.swift`;
    `Packages/ExperiencesRound03/TimeLockLabyrinth/SceneTests/Fixtures/interaction-transcripts.json`.
  - Work: the transcript "tl-041/command-during-scrub": a key, a strip press and an assistive action, each during a
    scrub. `orbitTouchesAreNotTurned` and `commandEndsTheTouch` are written before the controller's scrub (pre-mortems
    3 and 9). Tests:
    - `orbitTouchesAreNotTurned`: 100 orbit touches give outputs and camera equal, bit for bit, to the shared flow
      without `ScrubTurn`; also the first orbit after a scrub;
    - `turnMapsUpToLater`: (dx, dy) becomes (−dy, dx) about the touch-down, for a second finger too; no pivot passes
      the point unchanged; a point that is not finite stays so;
    - `scrubFollowsTheFinger`: tl-001 (H 6) at tick 2: 48 points up give 4, back give 2, past the end 6, down 0; 11.9
      points are no tick, 12.1 are one, 35.9 are one and 36.1 are two; exact halves are not asserted, because rounding
      can fall on either side. Sideways changes nothing; also from the rail and from below the board; the fingerprint
      never changes;
    - `discardedScrubReturns`: second finger and system cancel, on all four levels;
    - `commandEndsTheTouch`: the tick returns first, then exactly the command's result follows; moving or lifting the
      finger changes no tick, selection or play; the same for a press on a part and on empty space; an orbit or pinch
      goes on;
    - `unknownElementChangesNothing`: an unknown element id, −1 with any action but `.resetView`, and an action the
      element does not have, each during a scrub: equal state, no announcement, and the scrub goes on;
    - `scrubLetGoAtItsStart`: at 0 steps the scrub ends, the tick stays, nothing is announced, and a later command does
      not jump back;
    - `scrubWorksAfterTheEnd`: a solved tl-001 and the impossible `r03-g20-cx-swap`;
    - `pressLengthDecides`: lifted within 0.3 s a press on an echo goes to its tick; a longer one does nothing, on
      every part; a drag's touch-down never jumps.
  - Expected: They pass at T-041.
  - Check: none here.
  - Requirements: FR-001, FR-005, FR-010, FR-011; SC-001, SC-004, SC-005.
  - Depends on: T-010. — Verified 2026-12-27: installed; its named tests exist and pass in `host-scene-all` (144 tests in 10 suites, exit 0).
- [X] T-R03G2006-016 [US2] (agent B) The scrub and the end of a touch by a command.
  - Files: `Packages/ExperiencesRound03/TimeLockLabyrinth/Scene/TimeLockLabyrinthInteraction.swift`.
  - Work: `.pending` calls `session.pend(_:steps:)` and `TickScrubSession.move(to:)`; `.commit` keeps the tick and
    reads it; `.discardPending` returns; no finger down ends it, also at 0 steps. The first step of every command:
    `session.endForCommand()`, then `scrub.endForCommand(isTouched:)`. An unknown element id is refused before that
    step.
  - Expected: T-015 passes at T-041.
  - Check: none here.
  - Requirements: FR-005, FR-010.
  - Depends on: T-012, T-015. — Verified 2026-12-27: installed; its named tests exist and pass in `host-scene-all` (144 tests in 10 suites, exit 0).

## Phase 5: US3 — Tap to read, pick in depth and look around (P1)

**Goal:** a tap reads the nearest part, another drag moves the camera, and the selected gate is lit.

**Independent test:** host transcripts of taps on fixture points give the expected selection and texts; camera
transcripts keep the limits and leave the fingerprint unchanged.

### The highlight, proven on the CPU before any GL run (free now)

- [X] T-R03G2006-017 [P] [US3] (agent F) Tests of the highlight twin, written first.
  - Files: `Packages/ExperiencesRound03/TimeLockLabyrinth/SceneTests/TimeLockLabyrinthHighlightTwinTests.swift` (new).
  - Work: 10 tests with an oracle of their own and no controller type. All values are taken without the glow (K3).
    Tests:
    - `zeroGainIsBitEqual`: every class, look, palette and 60 normals at gain 0: bit-equal to the expression of
      `<base>`, written out in the test from the shared shading functions, never to a call without the argument, which
      is the same call;
    - `ringAndOtherTilesStay`: an escaped level with the traveler on the exit (pre-mortem 12): the lit ring and every
      other tile are bit-equal with a gate selected at 0.16 and 0.8;
    - `lintelLightStays`: a fully open lintel (openness 1) has the same colour at 0, 0.16 and 0.8 within 1e-12 per
      channel, because `GlassShading.tint` computes metal + (light − metal) · 1 and the last bit may differ: it does in
      1,745 of 4,000 tried cases, by 4.4e-16 at most. At openness 0.5 the metal's half rises and the light's half is the
      light times 0.5 (pre-mortem 5) (corrected at analyze, 2026-12-27);
    - `everyPartRises`: frame, tile (walked 0, 0.5, 1), open and closed slot, chosen or not, in use or not, free and
      locked hub: over 400 normals and five views, on faces turned to the view, the encoded luminance rises at 0.16, by
      0.031 at least *(prediction)*; the least per part is a `PROBE` line;
    - `strongGainRisesFurtherOnTopFaces`: on faces that look up every part rises more at 0.8 than at 0.16, the walked
      tile by 0.028 *(prediction)*. Other normals are not asked: a walked tile that faces the lamp stands at the cap at
      both gains (K7);
    - `highlightedLuminanceStaysUnderTheCap`: linear luminance at most 0.40 within 1e-9 for every lit part, below 0.55;
    - `chosenSlotOutshinesItsDial`: two slots in the same state on the same normal: the chosen one is brighter at 0.16
      and not darker at 0.8. A closed chosen slot is not compared with an open one;
    - `tileShareIsCappedAtOne`: strength min(2 · gain, 1);
    - `rolePerClass`: brass, the palette stop, frosted or steel; zero for every class that is never lit;
    - `lookDigestIsUnchanged`: the constants of the look are not changed.
  - Expected: they pass at T-019.
  - Check: none here.
  - Requirements: FR-008; SC-007 (CPU part).
  - Depends on: T-002. — Verified 2026-12-27: installed; its named tests exist and pass in `host-scene-all` (144 tests in 10 suites, exit 0).
- [X] T-R03G2006-018 [US3] (agent F) The highlight term of the CPU twin.
  - Files: `Packages/ExperiencesRound03/TimeLockLabyrinth/Scene/LabyrinthShading.swift`.
  - Work: `dialShare` 0.6, `tileShare` 2, `highlightRole`, and `highlight: Double = 0` on `linear` and `color`, by
    contract §Shader surface. At 0 the old expression runs in a branch, without the raised cap. The lintel is two
    terms: only its metal is lit. The constants stay out of the look digest.
  - Expected: T-017 passes at T-019.
  - Check: none here.
  - Requirements: FR-008; SC-007.
  - Depends on: T-017. — Verified 2026-12-27: installed; its named tests exist and pass in `host-scene-all` (144 tests in 10 suites, exit 0).
- [X] T-R03G2006-019 [US3] (lead) Install the twin and confirm both gains.
  - Files: `Packages/ExperiencesRound03/TimeLockLabyrinth/Scene/LabyrinthShading.swift`;
    `Packages/ExperiencesRound03/TimeLockLabyrinth/SceneTests/TimeLockLabyrinthHighlightTwinTests.swift`.
  - Work: if a part does not rise, the gain or a share is corrected in the documents and in T-006 first; no cap is
    raised. Commit, scan, push: no iOS source is in this commit.
  - Expected: 10 tests; look and scene digest lines untouched. **No GL run of this gate comes before this exit 0.**
  - Check: `look-twin`: `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    TimeLockLabyrinthHighlightTwinTests`.
  - Check: `look-pin-lines`: `python3 scripts/compare_line_range.py <base>
    Packages/ExperiencesRound03/TimeLockLabyrinth/SceneTests/TimeLockLabyrinthLookTests.swift 73 75`.
  - Check: `scene-pin-lines`: `python3 scripts/compare_line_range.py <base>
    Packages/ExperiencesRound03/TimeLockLabyrinth/SceneTests/TimeLockLabyrinthSceneTests.swift 52 56`.
  - Requirements: FR-008; SC-007.
  - Depends on: T-001, T-018. — Verified 2026-12-27: `look-twin` 10 tests, `look-pin-lines` and `scene-pin-lines` exit 0; all three ran after the first GL rows, not before as asked; the twin was the same commit.

### Picks, readings, camera and the drawn highlight

- [X] T-R03G2006-020 [P] [US3] (agent I) Highlight parity on the simulator, written before the shaders.
  - Files: `Packages/ExperiencesRound03/TimeLockLabyrinth/ExperienceTests/TimeLockLabyrinthHighlightParityTests.swift`
    (new).
  - Work: 15 tests. A test reads the pixel size, it does not assume it. Masks come from the test's own projection of
    the parts. Pixels behind a drawn pane, on the light of an open lintel, and within one pixel of either are left out
    of twin, rise and cap. Tests:
    - `unselectedLitStillsAreUnchanged`: nothing selected, no camera set, 256 × 256, with the glow: the five PNGs equal
      the sums of `docs/apps/time-lock-labyrinth/stills-lit/ios27/SHA256SUMS`, as literals, never written, on iOS 27
      only (K4);
    - `clearedHighlightLeavesNoTrace`: every iOS version: the frame before a highlight and the frame after it was
      cleared are equal, byte for byte;
    - `highlightMatchesTheTwin`: **without the glow**: every lit part within 2/255 at 0.16 and 0.8;
    - `strengthZeroEqualsTheBaseProgram`: all three variants at strength 0 against their base classes;
    - `uncodedPartsKeepTheBaseProgram`: at gain 0.8 a dial, a door and a route without codes are drawn as unselected,
      byte for byte; the coded parts of the same gate are lit (K1);
    - `variantUniformVectors`: 23, 18 and 19 predicted, at most 32, as `PROBE` lines;
    - `baseSourcesHoldNoHighlight`: the ten base texts have the digests of `<base>`, as literals: the ten `PROBE
      shader-digest` lines in the log of run-check `R03-G20-05.sim-27-look-x-c1` (vertex and fragment text through
      `ShaderSourcePins.digest`). Classes 10 … 12 have names and texts of their own, class 13 the `#error` program
      (K2);
    - `variantsStandInTheDrawOrder`: route, 12, door, 11, dial, 10, the panes last; the selected frame, tile and dial
      are drawn;
    - `wholeSelectionsRise`: gate 0 of tl-001, gate 1 of tl-041 and tl-081, slot 0: the mean encoded luminance over all
      visible pixels of the selection rises by at least 0.05 at 0.16 and by more at 0.8;
    - `everyVisiblePartRises`: the same gates: frame, tile, hub and each slot rises at 0.16 and more at 0.8, as pixel
      means; a part without a visible pixel is named in a `PROBE` line and not tested;
    - `sixtyPixelsRise`: at least 60 pixels up by 0.05 on each of the three pictures, as the stills are drawn; 635, 153
      and 111 predicted, as `PROBE` lines;
    - `onlyTheSelectionChanges`: **without the glow**, tl-081 gate 1 at the start and tl-001 with its target at
      tick 6, where the exit is lit: outside the silhouettes of frame, tile and dial, taken without the panes and grown
      by one pixel, every pixel stays;
    - `highlightDoesNotGlow`: **without the glow**: no lit pixel lies above 0.40 by more than one 8-bit step in linear
      light, and none reaches 0.55; the largest is a `PROBE` line;
    - `panesAreDrawnFarToNear`: tl-061 at yaw 0.6: panes 2, 1, 0; at 0.6 + π: 0, 1, 2, as literals
      (corrected at analyze, 2026-12-27);
    - `litAndFlatShareTheCamera`: the same two views: one vertex projects within 0.5 points in both drawings.
  - Expected: they pass at T-044.
  - Check: none here.
  - Requirements: FR-007, FR-008; SC-004, SC-007.
  - Depends on: T-017. — Verified 2026-12-27: installed; `sim-27-base` (15 tests, shader against twin at most 1/255), `sim-27-lit` (26) and `sim-27-pacing` (2) exit 0.
- [X] T-R03G2006-021 [US3] (agent G) The three highlight variants.
  - Files: `Packages/ExperiencesRound03/TimeLockLabyrinth/Experience/TimeLockLabyrinthShaders.swift`;
    `Packages/ExperiencesRound03/TimeLockLabyrinth/ExperienceTests/TimeLockLabyrinthLookParityTests.swift` (one line,
    near 865: the unknown class is 13, no longer 10).
  - Work: classes 10, 11 and 12 by contract §Shader surface, each with its base class's program number and vertex text.
    `programSource`, `fragment`, the fragment names and the table find 0 … 12, the variants by their base kind; from 13
    on the shared `#error` program stays (K2). The added lines are Swift interpolations that are empty for the ten base
    programs. No `vc_` function is redefined.
  - Expected: T-020 passes at T-044; the 6 tests of the look parity suite pass with that one line changed.
  - Check: none here.
  - Requirements: FR-008; SC-007; §Portability of spec.md.
  - Depends on: T-018, T-020. — Verified 2026-12-27: installed; `sim-27-base` (15 tests, shader against twin at most 1/255), `sim-27-lit` (26) and `sim-27-pacing` (2) exit 0.
- [X] T-R03G2006-022 [US3] (agent G) `setHighlight`, the camera, the order of the panes and the drawn state.
  - Files: `Packages/ExperiencesRound03/TimeLockLabyrinth/Experience/TimeLockLabyrinthLitDrawing.swift`;
    `Packages/ExperiencesRound03/TimeLockLabyrinth/Experience/TimeLockLabyrinthGeometryDrawing.swift`.
  - Work: `camera`, `drawnScene`, `drawnPresent`, the internal `highlighted` and `highlightStrength` for tests, as the
    sibling has them, `setHighlight(_:gain:)`: frame, dial and route change their class; a part whose codes failed
    stays in its base class with strength 0 (K1). Panes are ordered with `SphereFraming.farToNear` and handed over
    again only when the order changed. The flat drawing gains `camera`, and the lit one hands its own on. No GL call
    in a setter; `releaseGPU` and a tier change keep camera and highlight. A seam that refuses the codes of a part is
    `useSnapshotForTesting(_:)` (exists); a new one would stand inside `#if DEBUG || VISUALCORE_AUTOMATION`.
  - Expected: T-020 and T-030 pass on the simulator.
  - Check: none here.
  - Requirements: FR-002, FR-007, FR-008; SC-004, SC-007.
  - Depends on: T-021. — Verified 2026-12-27: installed; `sim-27-base` (15 tests, shader against twin at most 1/255), `sim-27-lit` (26) and `sim-27-pacing` (2) exit 0.
- [X] T-R03G2006-023 [P] [US3] (agent A) Picks in depth, during a step and over the lattice.
  - Files: `Packages/ExperiencesRound03/TimeLockLabyrinth/SceneTests/TimeLockLabyrinthPickingTests.swift`.
  - Work: the ray test of the lattice is written from triangles and the camera alone and calls neither the picker nor
    `Pickable`. Tests:
    - `gateHidesTheSentinel`: tl-076, start, tick 1, 390 × 844, authored view: the test projects the centre of
      sentinel 0, finds it within 1 point of (204, 505), and that point gives gate 0, not sentinel 0;
    - `drawnTravelerIsPicked`: tl-026, target, frame 9 of 18 from tick 5 to 6: (236, 456) gives the traveler, and so do
      the eight points 4 points around it; on either picture at rest none of the nine does, and the middle one gives
      gate 0 (corrected at analyze, 2026-12-27);
    - `latticeAgreesWithTheRayTest`: tl-001, tl-026 and tl-081, start, `focusTick`, the 64 cell centres: the nearest
      surface, else the nearest piece within 22 points, else nothing;
    - `panePickedOnlyWhereDrawn`: a pane rolled up half-way is hit in its drawn half and not in the other.
  - Expected: 64 of 64 three times, as `PROBE` lines. They pass at T-040. The suite then holds 11 tests.
  - Check: none here.
  - Requirements: FR-002; SC-002.
  - Depends on: T-008. — Verified 2026-12-27: installed; its named tests exist and pass in `host-scene-all` (144 tests in 10 suites, exit 0).
- [X] T-R03G2006-024 [P] [US3] (agent E) Readings, taps and the camera.
  - Files: `Packages/ExperiencesRound03/TimeLockLabyrinth/SceneTests/TimeLockLabyrinthInteractionTests.swift`.
  - Work: 11 tests:
    - `enteredSlotIsNotTheNextSlot`: the first reading test (pre-mortem 7): tl-001, target, tick 5: "tick 5, entered
      gate 0 through slot 1, next slot 2", and the strip marks slot 2 alone;
    - `echoTapKeepsTheGate`: tl-001, start, gate 0 selected, the traveler's echo of tick 2: wanted tick 2, gate 0 stays
      selected;
    - `drawnTravelerIsRead`: US3 scenario 2 through the controller: the traveler's reading at the wanted tick;
    - `latticeTapsSendNothing`: the 192 points of T-023 as taps: no action;
    - `tapsSelectAndRead`: slot, hub, frame, pane, echo, traveler, sentinel with its tag, rail; a hidden part is not
      demanded;
    - `readingsAgreeWithDescribe`: all 100 levels, start and target, every tick: cells, gates, slots, contact and
      verdict as in `TimeLockLabyrinthRun`; "at gate k", never "blocked" unless the traveler waited; no colour word;
    - `lateAndDecidedReadings`: `r03-g20-cx-after`: a reading beyond the judgement says that the outcome was decided;
    - `emptyTapClears`: the slots go, the tick buttons stay; a double tap clears with its first tap and resets the view
      exactly with its second;
    - `cameraStaysWithinLimits`: tl-041 at 390 × 844 and 844 × 390: π/600 rad per point, limits at every event,
      fingerprint, tick and selection unchanged; a resize reframes only when no finger is down; an edit never does;
    - `dragsElsewhereOrbit`: from empty space, a door, the traveler and a sentinel;
    - `anotherLevelClears`: a new controller starts at that play's `focusTick` with nothing selected; foreign input in
      the old one clears its selection, puts a scrub back and only blocks.
  - Expected: They pass at T-041.
  - Check: none here.
  - Requirements: FR-002, FR-003, FR-007; SC-002, SC-004.
  - Depends on: T-015. — Verified 2026-12-27: installed; its named tests exist and pass in `host-scene-all` (144 tests in 10 suites, exit 0).
- [X] T-R03G2006-025 [US3] (agent D) Readings.
  - Files: `Packages/ExperiencesRound03/TimeLockLabyrinth/Scene/TimeLockLabyrinthInputMap.swift`.
  - Work: `gateValue`, `timeValue`, `bodyValue` from `describe`, `readout` and the level: numbers, never "g0" and never
    a colour. The slot that led to t is (t − 1) mod L, the next one t mod L for t < H.
  - Expected: `readingsAgreeWithDescribe` and `enteredSlotIsNotTheNextSlot` pass at T-041.
  - Check: none here.
  - Requirements: FR-003.
  - Depends on: T-011, T-024. — Verified 2026-12-27: installed; its named tests exist and pass in `host-scene-all` (144 tests in 10 suites, exit 0).
- [X] T-R03G2006-026 [US3] (agent B) Echo, body, rail and empty taps; the camera.
  - Files: `Packages/ExperiencesRound03/TimeLockLabyrinth/Scene/TimeLockLabyrinthInteraction.swift`.
  - Work: an echo gives its tick and keeps the selection; bodies and rail read at the wanted tick. `.clearSelection`,
    camera events, `resetView`, `clearTouchSelection`, `twistIdleOutput`.
  - Expected: T-024 passes at T-041.
  - Check: none here.
  - Requirements: FR-003, FR-007.
  - Depends on: T-016, T-024, T-025. — Verified 2026-12-27: installed; its named tests exist and pass in `host-scene-all` (144 tests in 10 suites, exit 0).

## Phase 6: US4 — Play without touch (P1)

**Goal:** every gate, slot, tick and command by key and by assistive action, at the same cost.

**Independent test:** keyboard and accessibility transcripts for the intents of the touch transcripts give the same
action lists and fingerprints.

- [X] T-R03G2006-027 [P] [US4] (agent E) Keys, elements and equal cost.
  - Files: `Packages/ExperiencesRound03/TimeLockLabyrinth/SceneTests/TimeLockLabyrinthInteractionTests.swift`;
    `Packages/ExperiencesRound03/TimeLockLabyrinth/SceneTests/Fixtures/interaction-transcripts.json`.
  - Work: the 20 `key` and 20 `access` transcripts. The partner of an orbit is "Reset view" (key 0, and `["view",
    "reset"]`), that of a second finger the same number of tick moves there and back. Tests:
    - `keyAndAccessibilityMatchTouch`: 20 of 20 each: action lists, edits and fingerprints;
    - `keyTable`: every row of FR-009 and no other; Space, ⌘Z, ⇧⌘Z and ⌘R send one action at the caller's tick;
    - `gateCycleWraps`: Tab and ⇧Tab, locked gates included, from nothing the first or last; each reads what a tap
      reads;
    - `slotMovesAreFree`: ↑ and ↓ wrap in 0 … L − 1, read open or closed and spend nothing; Return toggles the chosen
      slot once;
    - `nothingSelectedAnnounces`: ↑, ↓ and Return send nothing and say "Select a gate first";
    - `everySlotByStripAndKey`: all 760 slots, both ways;
    - `accessibilityControls`: at most 7 elements under the rules and 5 in the curriculum, gates by number, then Time;
      label, value, adjustment, named actions; "Reset view" is no element;
    - `accessibilityActionsFollowTheTable`: the contract's table row by row; on a gate that is not selected increment
      gives slot 1 and decrement slot L − 1, because slot 0 is chosen first; focus alone selects nothing;
    - `resetViewIsTheContainersAction`: `accessibility(.resetView, control: -1, …)` and a known element id equal
      `command(.resetView)`;
    - `outputsCarryTheNewSelection`: for every selecting, slot and tick command the output holds the selection, tick
      and scrub after it (pre-mortem 11).
  - Expected: They pass at T-041.
  - Check: none here.
  - Requirements: FR-001, FR-009, FR-010, FR-011, FR-012; SC-001, SC-003, SC-005.
  - Depends on: T-024. — Verified 2026-12-27: installed; its named tests exist and pass in `host-scene-all` (144 tests in 10 suites, exit 0).
- [X] T-R03G2006-028 [US4] (agent D) Key table and controls.
  - Files: `Packages/ExperiencesRound03/TimeLockLabyrinth/Scene/TimeLockLabyrinthInputMap.swift`.
  - Work: `history` (`SceneHistoryCommandMap`), `bindings`, `controls(level:play:selection:wantedTick:)`.
  - Expected: `keyTable` and `accessibilityControls` pass at T-041.
  - Check: none here.
  - Requirements: FR-009, FR-010.
  - Depends on: T-025, T-027. — Verified 2026-12-27: installed; its named tests exist and pass in `host-scene-all` (144 tests in 10 suites, exit 0).
- [X] T-R03G2006-029 [US4] (agent B) `command` and `accessibility`.
  - Files: `Packages/ExperiencesRound03/TimeLockLabyrinth/Scene/TimeLockLabyrinthInteraction.swift`.
  - Work: an unknown id first, then the step of T-016, then the command, then the output. Id −1 is known for
    `.resetView` only (K6). Cycling through `SceneSelectionCycle`, tick moves through `TickScrub.moved`.
  - Expected: T-027, `commandEndsTheTouch` and `unknownElementChangesNothing` pass at T-041.
  - Check: none here.
  - Requirements: FR-001, FR-009, FR-010, FR-011.
  - Depends on: T-026, T-027, T-028. — Verified 2026-12-27: installed; its named tests exist and pass in `host-scene-all` (144 tests in 10 suites, exit 0).
- [X] T-R03G2006-030 [P] [US4] (agent H) Simulator tests of view, camera and elements, written first.
  - Files: `Packages/ExperiencesRound03/TimeLockLabyrinth/ExperienceTests/TimeLockLabyrinthInputTests.swift`.
  - Work: 8 tests:
    - `touchesReachTheController`: one touch-down, one pick;
    - `keysReachTheController`: one key press, one command;
    - `elementsAndTheirActions`: the gates and "Time" with their named actions; Reset view through the shared view
      reaches `command(.resetView)`;
    - `elementsOfEveryLevelAreLargeEnough`: 100 levels, 390 × 844, authored view: at least 44 × 44 points, at most 5;
    - `objectOutsideTheViewHasNoElement`: "Reset view" brings it back; the key reaches it all the time;
    - `cameraDragOffersResetView`: the container action, only while the camera is moved;
    - `pictureAndPickingShareTheCamera`: after an orbit on tl-041 a pixel of a lit frame is picked as that gate;
    - `fallbackDrawsWithTheControllersCamera`: `failAfterBuildsForTesting` (exists) set to the number of parts built
      so far breaks the next variant; that gives `fallbackReason`, no highlight and the same view after each camera
      event (corrected at analyze, 2026-12-27).
  - Expected: they pass at T-046.
  - Check: none here.
  - Requirements: FR-001, FR-002, FR-007, FR-009, FR-010; SC-004, SC-005.
  - Depends on: T-013. — Verified 2026-12-27: installed; the input suite passes with 18 tests in `sim-27`.
- [X] T-R03G2006-031 [US4] (agent H) The input view.
  - Files: `Packages/ExperiencesRound03/TimeLockLabyrinth/Experience/TimeLockLabyrinthInputView.swift` (new).
  - Work: `TimeLockLabyrinthInputView` on `SceneInteractionView`, with the conformances to `SceneInteractionDriving`,
    `TwistSelectionState` and `TwistSelectionOutput`. Element frames from `elementPickables`. No rule, no clock, no GL.
  - Expected: T-030 passes at T-046.
  - Check: none here.
  - Requirements: FR-001, FR-009, FR-010.
  - Depends on: T-022, T-029, T-030. — Verified 2026-12-27: installed; the input suite passes with 18 tests in `sim-27`.

## Phase 7: US5 — Clear answers and a calm picture (P2)

**Goal:** every refusal answers with its cue and text, and the picture never flashes.

**Independent test:** one transcript per refusal reason gives its cue and text with an unchanged fingerprint; host
series and simulator frames of the fastest input keep the flash rules.

- [X] T-R03G2006-032 [P] [US5] (agent E) Refusals, accepted texts and the replay test.
  - Files: `Packages/ExperiencesRound03/TimeLockLabyrinth/SceneTests/TimeLockLabyrinthInteractionTests.swift`.
  - Work: 7 tests:
    - `refusalsAnswerAndKeepTheState`: the 11 cases of the table in SC-R03G2006-005 with cue and text of the refusal
      table; the cue `none` is reported too; a stale tick is silent; edits and fingerprint unchanged;
    - `lockedStripPress`: tl-021, gate 1: cue and text once, no toggle, no edit; after the end the toggle is sent and
      refused as `levelEnded`;
    - `acceptedTexts`: toggle, undo, redo and restart, with and without a selection;
    - `checkTexts`: solved, impossible, shared cell, swapped places, not arrived, and "too late to hold it" on tl-001
      with horizon 5 and its target schedule; a contact makes its tick the wanted tick;
    - `nonFiniteEventsChangeNothing`: place and time;
    - `interactionIsDeterministic`: two controllers, equal outputs;
    - `transcriptsReplayAndDigestIsPinned`: all 61 twice with equal outputs, the action lists replayed by the Core, one
      digest over all in file order; §RECORD rule.
  - Expected: They pass at T-041. The suite then holds 48 tests.
  - Check: none here.
  - Requirements: FR-011, FR-012; SC-001, SC-005, SC-008.
  - Depends on: T-027. — Verified 2026-12-27: installed; its named tests exist and pass in `host-scene-all` (144 tests in 10 suites, exit 0).
- [X] T-R03G2006-033 [US5] (agent D) The texts of refusals and checks.
  - Files: `Packages/ExperiencesRound03/TimeLockLabyrinth/Scene/TimeLockLabyrinthInputMap.swift`.
  - Work: `lockedText`, `refusalText`, `commitText`, `impossibleText` by the refusal table; `SceneAnnouncements`
    wherever a shared text fits; a solved play gives `SceneAnnouncements.finished`.
  - Expected: T-032 passes at T-041.
  - Check: none here.
  - Requirements: FR-011.
  - Depends on: T-028, T-032. — Verified 2026-12-27: installed; its named tests exist and pass in `host-scene-all` (144 tests in 10 suites, exit 0).
- [X] T-R03G2006-034 [US5] (agent B) `accepted` and `rejected`.
  - Files: `Packages/ExperiencesRound03/TimeLockLabyrinth/Scene/TimeLockLabyrinthInteraction.swift`.
  - Work: cue and text of a refusal; no retry, no change. The run before and after a toggle is compared for "the run is
    unchanged". A contact found by Check becomes the wanted tick.
  - Expected: T-032 passes at T-041.
  - Check: none here.
  - Requirements: FR-011.
  - Depends on: T-029, T-032, T-033. — Verified 2026-12-27: installed; its named tests exist and pass in `host-scene-all` (144 tests in 10 suites, exit 0).
- [X] T-R03G2006-035 [P] [US5] (agent C) Tests of the step length and the pacer, written first.
  - Files: `Packages/ExperiencesRound03/TimeLockLabyrinth/SceneTests/TimeLockLabyrinthPacingTests.swift` (new).
  - Work: 13 tests. The expected frames come from the rests alone, never from the pacer. Tests:
    - `sixteenFramesAreRefused`: the first test (pre-mortem 2): tl-071 with 16 frames throws `stepLength`; 0 and 20
      are taken;
    - `stepLengthOfEveryLevel`: 100 levels: the floor is 16 … 20 frames; one frame less throws;
    - `fastestInputKeepsTheRules`: 180 frames, a new wish at every frame: ticks, edits, selections, gains, levels and
      all mixed, with and without Reduce Motion: cuts at least 16 frames apart, opposite steps and steps after a cut
      after at least 16;
    - `lastWishRestsWithin56Frames`: at rest at most 56 frames after the last wish; the largest is a `PROBE` line;
    - `longRunsTurnAfterTheRest`: tl-071, start, from tick 10 one on, two back, two on;
    - `contentChangesAreCuts`: schedule, selection, chosen slot, gain and level;
    - `gainWithoutSelectionIsNoChange`: Increase Contrast switched with nothing selected gives `hold`;
    - `editDuringAStepIsNeverBlended`: the step ends in the old schedule, then the cut waits 16 frames;
    - `firstStateIsDrawnAtOnce`: for any first state;
    - `newLevelIsACutOfTheSamePacer`: one pacer over both levels; until the cut the old level is answered;
    - `fallingFrameNumbersKeepTheRests`: once and again and again; the wanted state is never drawn at once;
    - `reduceMotionSwitchedMidStep`: on and off at frame 10 of a step;
    - `lengthZeroGivesOnlyCuts`: as under Reduce Motion and in the flat drawing.
  - Expected: they pass at T-040.
  - Check: none here.
  - Requirements: FR-006; SC-006 (host part).
  - Depends on: T-002. — Verified 2026-12-27: installed; its named tests exist and pass in `host-scene-all` (144 tests in 10 suites, exit 0).
- [X] T-R03G2006-036 [US5] (agent C) Step length, picture content and the one door to the pacer.
  - Files: `Packages/ExperiencesRound03/TimeLockLabyrinth/Scene/TimeLockLabyrinthPacing.swift` (new).
  - Work: `LabyrinthStepLength`, `LabyrinthPictureContent`, `LabyrinthPicturePacer` by the contract. The gain is stored
    as 0 with nothing selected. A step that is too short is refused, never lengthened.
  - Expected: T-035 passes at T-040.
  - Check: none here.
  - Requirements: FR-006.
  - Depends on: T-006, T-009, T-035. — Verified 2026-12-27: installed; its named tests exist and pass in `host-scene-all` (144 tests in 10 suites, exit 0).
- [X] T-R03G2006-037 [P] [US5] (agent H) Simulator tests of `show`, of the stills and of the crowded level, written
  first.
  - Files: `Packages/ExperiencesRound03/TimeLockLabyrinth/ExperienceTests/TimeLockLabyrinthInputTests.swift`.
  - Work: 7 tests:
    - `showFollowsThePacer`: hold changes nothing, a cut is `update` with `setHighlight`, a step `setTransition`;
    - `refusedCutKeepsPictureAndHighlight`: `sceneReason` is set;
    - `cutToAnotherLevelChangesNothing`: picture and highlight stay;
    - `reduceMotionMidStepShowsTheEnd`: at once;
    - `fallbackAnswersCutsOnly`: with step length 0 no two changes of the flat picture lie nearer than 16 frames;
    - `selectionSlotAndScrubStills`: tl-001, tl-041 and tl-081, each `-selection`, `-slot` and `-scrub`, as SC-008
      says; written only when the switch names a folder;
    - `crowdedLevelPictures`: gate 0 of tl-098 and gate 1 of tl-082, slot 0, start, gain 0.16, at 256 × 256 and at 390
      × 844, each beside its unselected frame, eight pictures: written into the folder `look` below the switch's
      folder, for the eye only (K8).
  - Expected: they pass at T-046. The suite then holds 18 tests.
  - Check: none here.
  - Requirements: FR-006, FR-008, FR-012; SC-006, SC-008.
  - Depends on: T-030. — Verified 2026-12-27: installed; the input suite passes with 18 tests in `sim-27`.
- [X] T-R03G2006-038 [US5] (agent G) `show`.
  - Files: `Packages/ExperiencesRound03/TimeLockLabyrinth/Experience/TimeLockLabyrinthLitDrawing.swift`.
  - Work: nothing, `update` with `setHighlight`, or `setTransition`, by the contract. A cut to another level changes
    nothing.
  - Expected: T-037 passes at T-046.
  - Check: none here.
  - Requirements: FR-006, FR-008.
  - Depends on: T-022, T-036, T-037. — Verified 2026-12-27: installed; `sim-27-base` (15 tests, shader against twin at most 1/255), `sim-27-lit` (26) and `sim-27-pacing` (2) exit 0.
- [X] T-R03G2006-039 [P] [US5] (agent I) The eight flash cases.
  - Files: `Packages/ExperiencesRound03/TimeLockLabyrinth/ExperienceTests/TimeLockLabyrinthPacingFlashTests.swift`
    (new).
  - Work: 180 frames at 128 × 128 in the authored view with the glow, through `LabyrinthPicturePacer` and `show`, the
    beat running with the frame index. The cases and the wish rule are those of the table of SC-R03G2006-006; cases 6
    and 7 leave the stored schedules, case 8 has a highlight at gain 0.8. A round that does not return to its start
    makes the test fail (corrected at analyze, 2026-12-27). `FlashCounter`, 8 × 8 regions, every 60-frame window.
    Tests:
    - `eightCasesStayCalm`: at most 3 flashes each; the frames of the cuts and steps the pacer answered equal
      the list computed from the rests, and on every frame `drawnScene`, `drawnPresent`, `highlighted` and
      `highlightStrength` equal what was answered: `pacer.shown` at rest and in the last frame, the running step else
      (K5) (corrected at analyze, 2026-12-27); the largest region change over
      the eight is at least 0.1;
    - `eightCasesStayCalmUnderReduceMotion`: the same with cuts only.
  - Expected: at most 3 flashes *(prediction)*. They pass at T-045.
  - Check: none here.
  - Requirements: FR-006; SC-006.
  - Depends on: T-002. — Verified 2026-12-27: installed; `sim-27-base` (15 tests, shader against twin at most 1/255), `sim-27-lit` (26) and `sim-27-pacing` (2) exit 0.

## Phase 8: Install, measure and pin (lead)

- [X] T-R03G2006-040 (lead) Install the host layer; run picking and pacing.
  - Files: `Packages/ExperiencesRound03/TimeLockLabyrinth/Scene/TimeLockLabyrinthPicking.swift`;
    `Packages/ExperiencesRound03/TimeLockLabyrinth/SceneTests/TimeLockLabyrinthPickingTests.swift`;
    `Packages/ExperiencesRound03/TimeLockLabyrinth/Scene/TimeLockLabyrinthPacing.swift`;
    `Packages/ExperiencesRound03/TimeLockLabyrinth/SceneTests/TimeLockLabyrinthPacingTests.swift`;
    `Packages/ExperiencesRound03/TimeLockLabyrinth/Scene/TimeLockLabyrinthInteraction.swift`;
    `Packages/ExperiencesRound03/TimeLockLabyrinth/Scene/TimeLockLabyrinthInputMap.swift`;
    `Packages/ExperiencesRound03/TimeLockLabyrinth/SceneTests/TimeLockLabyrinthInteractionTests.swift`;
    `Packages/ExperiencesRound03/TimeLockLabyrinth/SceneTests/Fixtures/interaction-transcripts.json`.
  - Work: compare every cross reference with the frozen list first. A test that contradicts the code is decided by spec
    and contract, and the tick says why.
  - Expected: 11 and 13 tests; the log shows 64 of 64 points three times, at most 41 pickables, and no wish older than
    56 frames.
  - Check: `picking-host`: `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    TimeLockLabyrinthPickingTests`.
  - Check: `pacing-host`: `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    TimeLockLabyrinthPacingTests`.
  - Requirements: FR-002, FR-006; SC-002, SC-006.
  - Depends on: T-004, T-019, T-023, T-034, T-036. — Verified 2026-12-27: `picking-host` 11 and `pacing-host` 13 tests, exit 0; 64 of 64 points on tl-001, 026 and 081, at most 41 pickables, oldest wish 55 frames.
- [X] T-R03G2006-041 (lead) Run the transcripts and pin the digest.
  - Files: `Packages/ExperiencesRound03/TimeLockLabyrinth/SceneTests/TimeLockLabyrinthInteractionTests.swift`;
    `Packages/ExperiencesRound03/TimeLockLabyrinth/SceneTests/Fixtures/interaction-transcripts.json`.
  - Work: run 1 and run 2 on one tree; only when both print one digest and equal action lists, which the Core as the
    independent model replays, are the values written; run 3 asserts them.
  - Expected: three runs of 48 tests and one digest; the log shows 61 transcripts, 760 slots and 11 of 11 refusals. A
    failure is mended in the controller, never in the fixture.
  - Check: `interaction-host-1`, `interaction-host-2`, `interaction-host-3`, one after the other: `timeout 540 swift
    test --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthInteractionTests`.
  - Requirements: FR-001 … FR-005, FR-007, FR-009 … FR-012; SC-001 … SC-005, SC-008.
  - Depends on: T-040. — Verified 2026-12-27: runs 1 and 2 print the same 63 lines; 61 fingerprints and both digests pinned; run 3 asserts them, 48 tests, exit 0 three times.
- [X] T-R03G2006-042 (lead) Run the whole scene bundle and commit the host layer.
  - Files: none.
  - Expected: 62 + 10 + 11 + 13 + 48 = 144 tests, the look and scene digests unchanged; the new suites take at most 30
    s together as the logs print it. If this row took over 60 s longer than the 111 … 116 s of R03-G20-05,
    `ci-mirror-e` runs before the push and again at T-049 as `-r2` (K10). Commit, scan, push.
  - Check: `host-scene-all`: `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    TimeLockLabyrinthSceneTests`.
  - Requirements: FR-006, FR-012; SC-006, SC-008.
  - Depends on: T-041. — Verified 2026-12-27: `host-scene-all` 144 tests in 138 s with other builds on the machine, 22 s over the longest earlier run, so no early mirror; look and scene digests unchanged. Committed; the push waits for the iOS build.
- [ ] T-R03G2006-043 (lead) Install the iOS layer and commit it; the push follows the build of T-044.
  - Files: `Packages/ExperiencesRound03/TimeLockLabyrinth/Experience/TimeLockLabyrinthShaders.swift`;
    `Packages/ExperiencesRound03/TimeLockLabyrinth/ExperienceTests/TimeLockLabyrinthLookParityTests.swift`;
    `Packages/ExperiencesRound03/TimeLockLabyrinth/Experience/TimeLockLabyrinthLitDrawing.swift`;
    `Packages/ExperiencesRound03/TimeLockLabyrinth/Experience/TimeLockLabyrinthGeometryDrawing.swift`;
    `Packages/ExperiencesRound03/TimeLockLabyrinth/Experience/TimeLockLabyrinthInputView.swift`;
    `Packages/ExperiencesRound03/TimeLockLabyrinth/Experience/TimeLockLabyrinthSlotStrip.swift`;
    `Packages/ExperiencesRound03/TimeLockLabyrinth/ExperienceTests/TimeLockLabyrinthInputTests.swift`;
    `Packages/ExperiencesRound03/TimeLockLabyrinth/ExperienceTests/TimeLockLabyrinthHighlightParityTests.swift`;
    `Packages/ExperiencesRound03/TimeLockLabyrinth/ExperienceTests/TimeLockLabyrinthPacingFlashTests.swift`.
  - Work: read agent G's shader diff and confirm that no base text changed, that one line of the look parity test did,
    and that every test seam stands inside its `#if`. Remove this game's build folders below `.build-typecheck` first.
  - Expected: no slow expression in a file of this gate, and the number of new object files, above 0, is quoted; the
    scene target builds in Release; `one-pacer-door` prints `TimeLockLabyrinthPacing.swift` alone; `no-vc-copy` lists
    its file.
  - Check: `type-check-scan`: `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests
    --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100`.
  - Check: `release-build`: `timeout 540 swift build -c release --package-path Packages/ExperiencesRound03 --target
    TimeLockLabyrinthScene`.
  - Check: `one-pacer-door`: `git grep --no-index -c -E -e "TickPacer[<(]" --
    Packages/ExperiencesRound03/TimeLockLabyrinth/Scene Packages/ExperiencesRound03/TimeLockLabyrinth/Experience`.
  - Check: `no-vc-copy`: `git grep --no-index -L -E -e "(vec3|float|vec2|vec4|int) vc_[A-Za-z]+\(" --
    Packages/ExperiencesRound03/TimeLockLabyrinth/Experience/TimeLockLabyrinthShaders.swift`.
  - Requirements: FR-004, FR-006 … FR-010; §Portability of spec.md.
  - Depends on: T-014, T-031, T-038, T-039, T-042.
- [X] T-R03G2006-044 (lead) Export, build, and prove first that the recorded picture did not move.
  - Files: none.
  - Work: export the committed HEAD, clone the ANGLE frameworks into it, leave the stills switch **unset**. The tick
    names the exported commit. **`sim-27-base` is the first simulator test row.** If it fails, no later simulator row
    is run.
  - Expected: the build exits 0 (a compile error is mended in the working tree, committed, exported again and built as
    `-r2`), and only then the push. `sim-27-base`: 15 tests, five PNGs byte-equal, at least 60 pixels three times;
    fewer on tl-081 means `tileShare` 3 in documents, twin and shader, and T-019 again. `sim-27-lit`: 26 tests of
    R03-G20-04 and -05.
  - Check: `sim-build-27`: `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
    --scheme ExperiencesRound03-Package --destination sim-27.2 --action build-for-testing`.
  - Check: `sim-27-base`: `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
    --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing
    TimeLockLabyrinthExperienceTests/TimeLockLabyrinthHighlightParityTests --result-name r03g2006-sim-27-base`.
  - Check: `sim-27-lit`: `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
    ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing
    TimeLockLabyrinthExperienceTests/TimeLockLabyrinthLitStillTests
    TimeLockLabyrinthExperienceTests/TimeLockLabyrinthLookParityTests
    TimeLockLabyrinthExperienceTests/TimeLockLabyrinthLitSafetyTests
    TimeLockLabyrinthExperienceTests/TimeLockLabyrinthStillTests --result-name r03g2006-sim-27-lit`.
  - Requirements: FR-007, FR-008; SC-004, SC-007.
  - Depends on: T-043. — Verified 2026-12-27: exported a68c22605; build exit 0 at the first try; `sim-27-base` 15 tests with 609, 148 and 102 pixels, five PNGs unchanged; `sim-27-lit` 26 tests, exit 0.
- [X] T-R03G2006-045 (lead) The flash count on iOS 27.2, before any still is taken.
  - Files: none.
  - Work: the switch stays unset.
  - Expected: 2 tests; at most 3 flashes in every case; case 2 is the nearest, 7 changes predicted. If a case shows a
    fourth after a turn of several steps, the step length grows by 4 frames; after a cut, both rests become 20, in
    spec, data model and settings, never the bound; the `mixed-…` rows, `pacing-host`, the pin runs and this row are
    repeated.
  - Check: `sim-27-pacing`: `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
    --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing
    TimeLockLabyrinthExperienceTests/TimeLockLabyrinthPacingFlashTests --result-name r03g2006-sim-27-pacing`.
  - Requirements: FR-006; SC-006.
  - Depends on: T-044. — Verified 2026-12-27: `sim-27-pacing` 2 tests, exit 0; at most 3 flashes in each of the eight cases with motion and 2 with Reduce Motion; the rests stay 16.
- [X] T-R03G2006-046 (lead) Transcripts, view, strip and pictures on iOS 27.2.
  - Files: none.
  - Work: create the export's `docs/apps/time-lock-labyrinth/stills-input/ios27` folder, set the switch to it for this
    row alone, clear it afterwards. Copy the pictures out before the export is refreshed: a refresh deletes them.
  - Expected: 48 host-shared tests with the host's digest and 18 of the input suite, 0 failures; nine stills and eight
    pictures in `look` written; the interaction's `PROBE` lines equal run 3 of T-041.
  - Check: `sim-27`: `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
    ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing
    TimeLockLabyrinthSceneTests/TimeLockLabyrinthInteractionTests
    TimeLockLabyrinthExperienceTests/TimeLockLabyrinthInputTests --result-name r03g2006-sim-27`.
  - Requirements: FR-001 … FR-012; SC-001 … SC-005, SC-008.
  - Depends on: T-045. — Verified 2026-12-27: `sim-27` 48 and 18 tests, exit 0; its `PROBE tl-` lines equal run 3 of the host; nine stills and eight pictures written.
- [X] T-R03G2006-047 (lead) Look at the crowded level, then at the nine stills; only then copy and commit.
  - Files: `docs/apps/time-lock-labyrinth/stills-input/ios27/` (nine PNGs, `SHA256SUMS` by `shasum -a 256`).
  - Work: **first the eight pictures of `look`**: tl-098, the most crowded level, and tl-082 gate 1, which has the
    fewest lit pixels (40 predicted), at 256 × 256 and at phone width, beside the unselected frame. Then each still in
    full size beside the unselected lit still of its level. Look for a piece of the selected gate that stayed dark: in
    R03-G19-06 only the picture showed that the rod had been left out. `look` is not committed.
  - Expected: the selected gate is told from its neighbours at both sizes; frame, tile and dial are lit where they are
    visible; an open lintel and the exit ring are not darker; the scrub stands between two ticks. If the gate is not
    found, `tileShare` becomes 3 first. On tl-082 the gates stand so close that the model picture does not tell gate 1
    from gate 0; that alone is no failure of the row, it is named in the hand-over. Whatever is still open is named in
    the hand-over to R03-G20-07. Nine stills at 0/255, sums ok, the earlier stills untouched. One sentence per picture
    goes into research.md. A dark piece is a finding for T-018 and T-021, not a remark. iOS 26.5 is left to X-R03-G20.
  - Check: `stills-copy-equal`: `python3 scripts/compare_stills.py --a docs/apps/time-lock-labyrinth/stills-input/ios27
    --b <export>/docs/apps/time-lock-labyrinth/stills-input/ios27 --ids tl-001-selection tl-001-slot tl-001-scrub
    tl-041-selection tl-041-slot tl-041-scrub tl-081-selection tl-081-slot tl-081-scrub --limit 0`.
  - Check: `lit-stills-unchanged`: `git diff --exit-code --stat <base> -- docs/apps/time-lock-labyrinth/stills
    docs/apps/time-lock-labyrinth/stills-lit`.
  - Requirements: FR-008, FR-012; SC-007, SC-008.
  - Depends on: T-046. — Verified 2026-12-27: all 17 pictures looked at (research.md §Pictures seen); `stills-copy-equal` 0/255 over 9, `lit-stills-unchanged` empty. Open for R03-G20-07: tl-082 gate 1 is not found by eye, the chosen slot hardly shows in the picture.

## Phase 9: Polish and close (lead)

- [ ] T-R03G2006-048 (lead) Documented declarations and the contract's names.
  - Files: `contracts/interaction.md` and data-model.md of the spec directory, when a name differs.
  - Expected: `documented-decls`: 0 undocumented, and the growth over the 516 of T-001 is listed line by line; every
    new name stands in the contract. The two `documented-api-…` rows prove only that each shared name the game uses is
    in the VisualCore documents (K10).
  - Check: `documented-decls`: `python3 scripts/check_public_api.py --packages
    Packages/ExperiencesRound03/TimeLockLabyrinth --baseline .build/r03g2006-tl-api.txt --update`.
  - Check: `documented-api-tl-scene`: `python3 scripts/check_documented_api.py --sources
    Packages/ExperiencesRound03/TimeLockLabyrinth/Scene`.
  - Check: `documented-api-tl-experience`: `python3 scripts/check_documented_api.py --sources
    Packages/ExperiencesRound03/TimeLockLabyrinth/Experience`.
  - Requirements: FR-012; CLAUDE.md rule 13.
  - Depends on: T-046.
- [ ] T-R03G2006-049 (lead) The mirror of CI group e, alone, after the last source change.
  - Files: `.github/workflows/ci.yml` only when the limit is passed.
  - Work: read the filter of this game's group again from `ci.yml` first: a game may have moved. If it differs, plan.md
    and this argv are corrected before the run.
  - Expected: exit 0, about 384 … 444 s *(estimate)*. Past 432 s it is repeated once on an idle machine and the value
    written into `docs/automatedtesting.md`; past 459 s this game moves to the next free letter, before the push, and
    both groups are measured. Tests are not cut to fit.
  - Check: `ci-mirror-e`: `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    'PendulumTimeglass|TimeLockLabyrinth'`.
  - Requirements: exit gates of spec.md.
  - Depends on: T-046.
- [ ] T-R03G2006-050 (lead) README and testing document.
  - Files: `README.md` (staged as a blob); `docs/automatedtesting.md`.
  - Work: the R03-G20 row and the date; suites, counts, the first simulator row, the pin rule, lessons.
  - Expected: only facts with a run-check; `git diff --cached` shows this gate's hunks only.
  - Check: `docs`: `python3 scripts/validate_docs.py`.
  - Requirements: CLAUDE.md rules 16 and 17.
  - Depends on: T-047, T-048, T-049.
- [ ] T-R03G2006-051 (lead) The script tests, then the steering check.
  - Files: none.
  - Work: the three script rows alone and one after the other. No build, run-check, tick or ledger write of any gate
    runs beside them.
  - Expected: exit 0 three times with their test counts; the steering check passes.
  - Check: `script-tests-a`: `python3 scripts/test_scripts.py -k '__main__.[A-L]*'`.
  - Check: `script-tests-b`: `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'`.
  - Check: `script-tests-c`: `python3 scripts/test_scripts.py -k 'tool_tests_*'`.
  - Check: `autocreator`: `python3 scripts/validate_autocreator.py`.
  - Requirements: exit gates of spec.md.
  - Depends on: T-050.
- [ ] T-R03G2006-052 (lead) No shared code and nothing of the sibling was changed.
  - Files: none.
  - Work: read the output: each commit it prints must name another gate. Also read `git show --name-only` of every
    commit of this gate since `<base>`. If a shared fault forces a change, this gate stops, the change gets its own
    VisualCore window with API baseline and reference regression, and plan.md says so.
  - Expected: no commit of this gate and none without a gate in the list; no path of this gate below
    `External/projectm-ios` or `Vendor/angle`, no `project.yml`, registration, scheme or entitlement. It is run again
    as `-r2` when T-055 appended work.
  - Check: `shared-untouched`: `git log --oneline <base>..HEAD -- Packages/VisualCore Packages/VisualCoreRendering
    Packages/ExperiencesRound03/PendulumTimeglass docs/api`.
  - Requirements: FR-012; constitution II-a; exit gates of spec.md.
  - Depends on: T-047, T-051.
- [ ] T-R03G2006-053 (lead) Read CI; do not wait for it.
  - Files: none.
  - Expected: the state as printed. While the pushed commit has no finished run the tick says "CI read deferred"
    (owner's ruling of 2026-12-26) and claims no green run. A real failure is fixed before the next gate.
  - Check: `ci-read`: `gh run list --workflow ci.yml --branch main --limit 3`.
  - Requirements: exit gates of spec.md.
  - Depends on: T-051.
- [ ] T-R03G2006-054 (lead) Reconcile the documents with the code and write the hand-over into this file.
  - Files: the spec directory; §Hand-over below.
  - Work: fill the table "Values to be measured" of quickstart.md from the logs. Deviations become dated amendments.
    The hand-over names gate by gate what plan §Risks lists: R03-G20-07 (marks with a shape of their own, cues),
    R03-G20-08, R03-G20-10 (one pacer over levels, 60 frames a second, cuts for the flat fallback), X-R03-G20 and the
    device campaign.
  - Expected: no `RECORD` is left in quickstart.md; §Hand-over holds measured facts and open points, no wish.
  - Check: `docs-r2` (row `docs` again): `python3 scripts/validate_docs.py`.
  - Requirements: FR-001 … FR-012.
  - Depends on: T-052, T-053.
- [ ] T-R03G2006-055 (lead) Converge until nothing is appended.
  - Files: `tasks.md` of the spec directory and what the appended tasks name.
  - Work: `/speckit-converge`, then `/speckit-implement` for what it appended, each through its skill, in rounds. A
    change in `TL/Scene` or `TL/SceneTests` repeats the pin run (`interaction-host-4` …); one in a file the simulator
    compiles refreshes the export and repeats `sim-build-27`, `sim-27-base` and the rows that hold it. Appended tasks
    take the next three-digit numbers.
  - Expected: a last round with nothing appended.
  - Check: none here.
  - Requirements: FR-001 … FR-012; SC-001 … SC-008.
  - Depends on: T-054.
- [ ] T-R03G2006-056 (lead) The close.
  - Files: `README.md` (as a blob); the ledger, through its script only.
  - Work: **R03-G17-06, R03-G18-06 and R03-G19-06 are recorded first**; only this step waits for them. Every row has an
    exit-0 record; no pin is "RECORD"; the last pin run is later than the last test edit. `planning_index.py build`
    first if the index is stale, then `catalog` last; `seal`, `record --result pass`, the README row with its date, the
    pre-push scan, push, and `migration_ledger.py next`.
  - Expected: the ledger shows R03-G20-06 pass and names the next gate.
  - Check: `catalog`: `python3 scripts/build_catalog.py --check`.
  - Requirements: FR-001 … FR-012; SC-001 … SC-008.
  - Depends on: T-003, T-055.

## Phase 10: Nearer than the first view

Added at implement, 2026-12-27.

Reason: a planning model finds 4 flashes a second when steps are played with the camera nearer than the first view.
There every change becomes a cut. `BoundedOrbit.isNearerThanAuthored` comes from T-R03G2306-012. This phase runs before
the last run of T-055.

- [ ] T-R03G2006-057 (lead) `allowsSteps`, its host test and the near flash cases.
  - Files: `Packages/ExperiencesRound03/TimeLockLabyrinth/Scene/TimeLockLabyrinthInteraction.swift`,
    `Packages/ExperiencesRound03/TimeLockLabyrinth/Scene/TimeLockLabyrinthPacing.swift` (doc text),
    `Packages/ExperiencesRound03/TimeLockLabyrinth/SceneTests/TimeLockLabyrinthPacingTests.swift`,
    `Packages/ExperiencesRound03/TimeLockLabyrinth/ExperienceTests/TimeLockLabyrinthPacingFlashTests.swift`.
  - Work: `allowsSteps` is false while the orbit is nearer than its authored distance; the caller then passes true to
    `picture(at:wanted:reduceMotion:)`, whose signature stays. `nearCameraAllowsNoSteps` plays the caller: steps at
    first, turned, reset and farther; cuts 16 frames apart nearer. `nearCameraStaysCalm` draws the two cases of
    SC-R03G2006-006 near and with the camera coming nearer inside a step; a third series with forced steps is printed
    and not judged.
  - Expected: one host test more than in `pacing-host`; 3 tests in `sim-27-near`, at most 3 flashes *(prediction)*. If a
    transition shows a fourth, the rule needs a longer rest after a step that ended near; the bound never grows.
  - Check: `near-host`: `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    TimeLockLabyrinthPacingTests`.
  - Check: `sim-build-27-near`: `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
    --scheme ExperiencesRound03-Package --destination sim-27.2 --action build-for-testing`.
  - Check: `sim-27-near`: `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
    --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing
    TimeLockLabyrinthExperienceTests/TimeLockLabyrinthPacingFlashTests --result-name r03g2006-sim-27-near`.
  - Requirements: FR-006, FR-007; SC-006.
  - Depends on: T-045, T-R03G2306-012.

## Dependencies and order

- **Free now:** T-001, T-002, T-003 (idle machine), T-001 → T-004; F: T-017 → T-018 → T-019; every draft.
- **Host layer:** T-004, T-019, T-023, T-034, T-036 → T-040 → T-041 → T-042.
- **iOS layer and simulator:** T-014, T-031, T-038, T-039, T-042 → T-043 → T-044 (first row `sim-27-base`) → T-045 →
  T-046 → T-047.
- **Agent chains** (drafts, each in its own files):
  - A: T-007 → T-008 → T-023. B: T-009 → T-012 → T-016 → T-026 → T-029 → T-034.
  - C: T-035 → T-036. D: T-006 → T-011 → T-025 → T-028 → T-033.
  - E: T-005 → T-010 → T-015 → T-024 → T-027 → T-032. F: T-017 → T-018.
  - G: T-021 → T-022 → T-038. H: T-013 → T-014, T-030 → T-031, T-037. I: T-020, T-039.
- **Close:** T-047, T-048, T-049 → T-050 → T-051 → T-052, T-053 → T-054 → T-055 → T-056. T-003 blocks only the close,
  and so do the three sibling records.
- **Stories:** US1 has no story before it. US2 needs US1's controller. US3 needs US2's tick; its highlight stands alone.
  US4 needs US3's readings. US5 needs US4's commands; its pacing stands alone.

## Parallel groups

1. At once after T-002: A (T-007), C (T-035), E (T-005), F (T-017), H (T-013), I (T-039). As soon as E's frame stands:
   B (T-009), D (T-006).
2. As soon as their tests stand: A (T-008), F (T-018), I (T-020), then G (T-021). Nine agents in all, below the ten
   allowed.
3. US1 … US5: B and D write sources while E writes the tests of the same story one step ahead; G, H and I work beside
   them.
4. Alone, always: what §Conventions names. The lead runs these.

## Implementation strategy

- **First increment:** the highlight on the CPU (T-019).
- **MVP:** US1: tap a gate, press a slot, one edit, proven by the transcripts of T-010.
- **Increments:** US2 (scrub), US3 (readings, depth, camera, highlight), US4 (keys and VoiceOver), US5 (refusals and
  pacing), then the simulator pass and the stills. The gate closes only with all five stories.
- **Early proofs:** the rise of every part (T-019), the refused step length (T-040), the turn and the command during a
  scrub (T-041), the unmoved recorded picture (T-044), the flash count (T-045) and the look at the crowded level (T-047)
  come before anything that rests on them.

## Traceability

| Requirement | Tasks |
|---|---|
| FR-R03G2006-001 controller | T-002, T-005, T-009, T-010, T-012, T-015, T-027, T-029 … T-031, T-041, T-046, T-054 … T-056 |
| FR-R03G2006-002 pick | T-002, T-007 … T-009, T-022 … T-024, T-030, T-040, T-041, T-046, T-054 … T-056 |
| FR-R03G2006-003 tap | T-002, T-010, T-012, T-024 … T-026, T-041, T-046, T-054 … T-056 |
| FR-R03G2006-004 slot strip | T-002, T-010 … T-014, T-041, T-043, T-046, T-054 … T-056 |
| FR-R03G2006-005 scrub | T-002, T-003, T-009, T-015, T-016, T-041, T-046, T-054 … T-056 |
| FR-R03G2006-006 calm picture | T-002, T-003, T-006, T-035 … T-040, T-042, T-043, T-045, T-046, T-054 … T-056 |
| FR-R03G2006-007 camera | T-002, T-003, T-009, T-020, T-022, T-024, T-026, T-030, T-041, T-043, T-044, T-046, T-054 … T-056 |
| FR-R03G2006-008 highlight | T-002, T-003, T-005, T-006, T-013, T-014, T-017 … T-022, T-037, T-038, T-043, T-044, T-046, T-047, T-054 … T-056 |
| FR-R03G2006-009 keys | T-002, T-027 … T-031, T-041, T-043, T-046, T-054 … T-056 |
| FR-R03G2006-010 assistive elements | T-002, T-015, T-016, T-027 … T-031, T-041, T-043, T-046, T-054 … T-056 |
| FR-R03G2006-011 refusals and cost | T-002, T-015, T-027, T-029, T-032 … T-034, T-041, T-046, T-054 … T-056 |
| FR-R03G2006-012 replay and reuse | T-002, T-004, T-005, T-010, T-027, T-032, T-037, T-041, T-042, T-046 … T-048, T-052, T-054 … T-056 |

| Success criterion | Tasks |
|---|---|
| SC-R03G2006-001 touch transcripts | T-010, T-015, T-027, T-032, T-041, T-046, T-055, T-056 |
| SC-R03G2006-002 picks | T-007, T-023, T-024, T-040, T-041, T-046, T-055, T-056 |
| SC-R03G2006-003 sizes and reach | T-010, T-013, T-014, T-027, T-041, T-046, T-055, T-056 |
| SC-R03G2006-004 camera limits | T-015, T-020, T-022, T-024, T-030, T-041, T-044, T-046, T-055, T-056 |
| SC-R03G2006-005 equal cost and refusals | T-015, T-027, T-030, T-032, T-041, T-046, T-055, T-056 |
| SC-R03G2006-006 calm picture | T-003, T-035, T-037, T-039, T-040, T-042, T-045, T-055, T-056 |
| SC-R03G2006-007 highlight | T-003, T-017 … T-022, T-044, T-047, T-055, T-056 |
| SC-R03G2006-008 replay and stills | T-032, T-037, T-041, T-042, T-046, T-047, T-055, T-056 |

| Scenario | Test | Task |
|---|---|---|
| US1-1, 2 | `slotPressSendsOneToggle` | T-010 |
| US1-3 | `pressWithoutEffectSaysSo` | T-010 |
| US1-4 | `onlySlotPressesSendActions`, `latticeTapsSendNothing` | T-010, T-024 |
| US1-5 | `toggleKeepsTheShownTick` | T-010 |
| US2-1, 2 | `scrubFollowsTheFinger` | T-015 |
| US2-3 | `discardedScrubReturns`, `commandEndsTheTouch` | T-015 |
| US2-4 | `scrubWorksAfterTheEnd` | T-015 |
| US3-1 | `gateHidesTheSentinel` | T-023 |
| US3-2 | `drawnTravelerIsPicked`, `drawnTravelerIsRead` | T-023, T-024 |
| US3-3 | `echoTapKeepsTheGate`, `readingsAgreeWithDescribe` | T-024 |
| US3-4 | `dragsElsewhereOrbit`, `cameraStaysWithinLimits` | T-024 |
| US3-5 | `emptyTapClears` | T-024 |
| US4-1 | `slotMovesAreFree` | T-027 |
| US4-2, 3 | `accessibilityActionsFollowTheTable`, `elementsAndTheirActions` | T-027, T-030 |
| US4-4 | `keyTable`, `keyAndAccessibilityMatchTouch` | T-027 |
| US5-1 | `lockedStripPress` | T-032 |
| US5-2 | `refusalsAnswerAndKeepTheState` | T-032 |
| US5-3 | `fastestInputKeepsTheRules`, `lastWishRestsWithin56Frames`, `eightCasesStayCalmUnderReduceMotion` | T-035, T-039 |
| US5-4 | `fastestInputKeepsTheRules`, `eightCasesStayCalm` | T-035, T-039 |
| US5-5 | `gainFollowsIncreaseContrast`, `openIsToldByShapeAndWord`, `everyVisiblePartRises` | T-005, T-013, T-020 |

| Edge case or counterexample | Test | Task |
|---|---|---|
| Tick and slot; counterexample 2 | `enteredSlotIsNotTheNextSlot`, `stripContentOfEveryLevel` | T-024, T-010 |
| A closed door around the traveler | `readingsAgreeWithDescribe` | T-024 |
| A toggle that changes nothing above the board | `pressWithoutEffectSaysSo` | T-010 |
| At the last tick | `stripContentOfEveryLevel` | T-010 |
| Echoes after the judgement | `lateAndDecidedReadings` | T-024 |
| On the exit but not solved; too late for the hold | `checkTexts` | T-032 |
| Second finger or system cancel during a scrub | `discardedScrubReturns` | T-015 |
| A command during a touch | `commandEndsTheTouch`, `unknownElementChangesNothing` | T-015 |
| A press on an echo that never moves 10 points | `pressLengthDecides` | T-015 |
| A finger at half a tick | `scrubFollowsTheFinger` | T-015 |
| A scrub let go on its first tick | `scrubLetGoAtItsStart` | T-015 |
| A tap near several echoes | `echoFieldsGiveTheirTick`, `tapsSelectAndRead` | T-007, T-024 |
| A tap within 22 points of several gates | `latticeAgreesWithTheRayTest` | T-023 |
| Tap during a moving step | `drawnTravelerIsPicked`, `drawnTravelerIsRead` | T-023, T-024 |
| A pane is see-through but solid to a tap | `panePickedOnlyWhereDrawn` | T-023 |
| Hidden parts | `everySlotByStripAndKey` | T-027 |
| Bright is not open | `openIsToldByShapeAndWord`, `chosenSlotOutshinesItsDial` | T-013, T-017 |
| The lit floor tile | `tileShareIsCappedAtOne`, `highlightedLuminanceStaysUnderTheCap` | T-017 |
| View from below | `scrubFollowsTheFinger`, `cameraStaysWithinLimits` | T-015, T-024 |
| Edits faster than the picture | `fastestInputKeepsTheRules` | T-035 |
| An edit during a step | `editDuringAStepIsNeverBlended` | T-035 |
| Reduce Motion switched during a step | `reduceMotionSwitchedMidStep`, `reduceMotionMidStepShowsTheEnd` | T-035, T-037 |
| An edit moves the picture's frame | `cameraStaysWithinLimits` | T-024 |
| A level change | `newLevelIsACutOfTheSamePacer`, `cutToAnotherLevelChangesNothing`, `anotherLevelClears` | T-035, T-037, T-024 |
| A picture of another level at touch-down | `foreignSceneOnlyBlocks`, `anotherLevelClears` | T-007, T-024 |
| A part whose codes failed | `failedCodesPickTheWholeGate`, `uncodedPartsKeepTheBaseProgram` | T-007, T-020 |
| View resize or rotation during a gesture | `cameraStaysWithinLimits` | T-024 |
| The frame index goes backwards | `fallingFrameNumbersKeepTheRests` | T-035 |
| Lit drawing fell back to flat | `fallbackDrawsWithTheControllersCamera`, `fallbackAnswersCutsOnly`, `lengthZeroGivesOnlyCuts` | T-030, T-037, T-035 |
| A refused drawing request | `refusedCutKeepsPictureAndHighlight` | T-037 |
| Stale tick | `refusalsAnswerAndKeepTheState` | T-032 |
| Counterexample 1, the neighbour's slot | `latticeTapsSendNothing`, `slotAndTickButtonSizes` | T-024, T-013 |
| Counterexample 3, a long scrub that turns back | `longRunsTurnAfterTheRest`, `eightCasesStayCalm`, `sixteenFramesAreRefused` | T-035, T-039 |
| A step shorter than the level's own | `sixteenFramesAreRefused`, `stepLengthOfEveryLevel` | T-035 |

| Run-check row of plan.md | Task |
|---|---|
| `baseline`, `documented-decls-before` | T-001 |
| `still-check`, `turn-model`, `gain-model`, `find-model`, `pane-model`, `memory-model`, `mixed-model`, `mixed-orders`, `mixed-highlights`, `mixed-toggles` | T-003 |
| `awaited-pieces`, `host-build` | T-004 |
| `look-twin`, `look-pin-lines`, `scene-pin-lines` | T-019 |
| `picking-host`, `pacing-host` | T-040 |
| `interaction-host-1`, `interaction-host-2`, `interaction-host-3` | T-041 |
| `host-scene-all` | T-042 |
| `type-check-scan`, `release-build`, `one-pacer-door`, `no-vc-copy` | T-043 |
| `sim-build-27`, `sim-27-base`, `sim-27-lit` | T-044 |
| `sim-27-pacing` | T-045 |
| `sim-27` | T-046 |
| `stills-copy-equal`, `lit-stills-unchanged` | T-047 |
| `documented-decls`, `documented-api-tl-scene`, `documented-api-tl-experience` | T-048 |
| `ci-mirror-e` | T-049 |
| `docs` | T-050 |
| `script-tests-a`, `script-tests-b`, `script-tests-c`, `autocreator` | T-051 |
| `shared-untouched` | T-052 |
| `near-host`, `sim-build-27-near`, `sim-27-near` | T-057 |
| `ci-read` | T-053 |
| `catalog` | T-056 |

## Hand-over

Written at T-054.
