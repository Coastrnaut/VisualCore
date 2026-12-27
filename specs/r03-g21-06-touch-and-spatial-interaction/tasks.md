# Tasks: R03-G21-06 — Phase Garden: Touch and spatial interaction

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/interaction.md](contracts/interaction.md), [quickstart.md](quickstart.md),
[checklists/interaction.md](checklists/interaction.md) (40 of 40; its corrections F1 … F22 are in the documents and bind
here)

**Date**: 2026-12-27

**Corrected at tasks, 2026-12-27**: the nine faults found while drafting (K1 … K9) are settled in the documents. The
list stands at the end of plan.md.

**Corrected at analyze, 2026-12-27**: A1 … A17, listed there too. No task was added or removed.

**Format**: `- [ ] T-R03G2106-NNN [P?] [USn?] (owner) title`, then Files, Work, Expected, Check, Requirements and
Depends on. `[P]` runs beside the other owners' open tasks, because it writes other files; `[USn]` names the user story
of spec.md; the owner is the lead or one agent A … I. `T-0NN` is short for `T-R03G2106-0NN`; FR-0NN and SC-0NN are short
for FR-R03G2106-0NN and SC-R03G2106-0NN. Ids are three plain digits, never with a letter behind them. There are 53
tasks.

**No device and no owner tasks.** Touch latency, feel, VoiceOver and hardware keyboards on D1 → D2 → D3 belong to the
device campaign after ImplementationLock-100 (`guard-device`; D3 is never updated from iPadOS 26.5). No argv here names
a physical destination, and no simulator figure is a device figure.

**State at tasks time** (HEAD `8d9ea0669`, read, not measured by a run-check of this gate):
- The shared pieces are in HEAD: `Pickable.coded`, `TwistInputSettings`, `endForCommand()` (`40a437737`);
  `DrawnStatePacer`, `SceneAnnouncements.finished` (`ba0c2c24f`); `TickPacer`, `TickScrub`, `PuzzleSlotStrip`
  (`23e16e274`); `TickScrubSession`, `PuzzleTimeStrip` (`7ba6db2d7`). Their three gates are still pending.
- `PhaseGardenSceneTests` holds 63 tests, `PhaseGardenExperienceTests` 22. The game has 487 public declarations, 0
  undocumented. Phase Garden is in CI group g with the filter `PhaseGarden|MoireObservatory`.

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G21-06 --name <name> [--timeout <s>] --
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
- **`<export>`** is this gate's own `git archive HEAD` folder (`vc-export-g2106`), outside the Documents folder, with
  the built ANGLE frameworks cloned into it. It is written as a relative path; the real path stands only in the
  attested argv. Another gate's folder is never removed. Every simulator run of this gate starts from it on iOS 27.2;
  iOS 26.5 belongs to X-R03-G21.
- **`<scratch>`** is a folder outside the repository for drafts and briefs.
- **Paths:** `PG/` is `Packages/ExperiencesRound03/PhaseGarden/` in the ownership table; the tasks write paths in full.
- **Order:** tests are drafted before the code they prove, from the contracts, never from the code. A Swift target
  compiles only as a whole, so the host drafts of US1 … US5 are installed together (T-038) and the iOS drafts together
  (T-040); each story's tests are named in its phase and are read there.

### Ownership (one writer per file)

| Owner | Files | Tasks |
|---|---|---|
| Lead | `Packages/ExperiencesRound03/Package.swift`; `docs/apps/phase-garden/stills-input/ios27/`; `README.md`, `docs/automatedtesting.md`; `.github/workflows/ci.yml` only at the 459 s line; the pin literal; this spec directory | T-001 … T-004, T-019, T-038 … T-053 |
| Agent A | `PG/Scene/PhaseGardenPicking.swift` | T-008 |
| Agent B | `PG/Scene/PhaseGardenInteraction.swift` | T-009, T-012, T-016, T-025, T-028, T-033 |
| Agent C | `PG/Scene/PhaseGardenInputMap.swift` | T-006, T-011, T-024, T-027, T-032 |
| Agent D | `PG/SceneTests/PhaseGardenInteractionTests.swift`, `PG/SceneTests/Fixtures/interaction-transcripts.json` | T-005, T-007, T-010, T-015, T-023, T-026, T-031 |
| Agent E | `PG/SceneTests/PhaseGardenPacingTests.swift` | T-034 |
| Agent F | `PG/SceneTests/PhaseGardenHighlightTwinTests.swift`, `PG/Scene/BloomShading.swift` | T-017, T-018 |
| Agent G | `PG/Experience/PhaseGardenShaders.swift`, `PG/Experience/PhaseGardenLitDrawing.swift`, `PG/Experience/PhaseGardenGeometryDrawing.swift` | T-021, T-022, T-036 |
| Agent H | `PG/ExperienceTests/PhaseGardenInputTests.swift`, `PG/Experience/PhaseGardenLoopStrip.swift`, `PG/Experience/PhaseGardenInputView.swift` | T-013, T-014, T-029, T-030, T-035 |
| Agent I | `PG/ExperienceTests/PhaseGardenHighlightParityTests.swift`, `PG/ExperienceTests/PhaseGardenPacingFlashTests.swift` | T-020, T-037 |

- Nine agents, at most ten at once. They draft in `<scratch>`, hand each file over separately, and never build, run
  tests, tick, commit or push. After the install the file is the lead's.
- **Other gates write some of these files too:** `Package.swift`, `README.md`, `docs/automatedtesting.md` and `ci.yml`
  are read again before each edit, and only this gate's hunks are staged. `README.md` is staged only as a blob of HEAD's
  text plus this gate's hunk, never with `git add` or `git commit -a`.
- **Existing test files are not edited**, so the pinned digest lines cannot move.
- **Rules for every file:** Swift 6 strict concurrency; `///` docs with range, cost and determinism; plain `catch`
  around typed throws; loops instead of nested literals in tests; no clock, random source, absolute path, e-mail- or
  UUID-shaped literal; GL and UIKit code in `#if os(iOS)`; test seams inside `#if DEBUG || VISUALCORE_AUTOMATION`; the
  game's GLSL redefines no `vc_` function. The new suites use Swift Testing like the game's others, each named like its
  file; the GL and view suites are `@MainActor` and `.serialized`.

### Windows

- **This gate has no VisualCore window**: no change below `Packages/VisualCore` or `Packages/VisualCoreRendering`, no
  API update and no reference regression. T-049 proves it.
- **Free now:** T-001 … T-004, the highlight in the CPU twin (T-017 … T-019) and every draft.
- **No install waits for a sibling's record.** T-038 … T-040 need the four commits of §State in HEAD, and they are. If
  R03-G17-06, R03-G18-06 or R03-G19-06 still changes an adopted piece, the lead reads that commit, and the host and
  simulator rows of this gate run again on the new HEAD.
- Before each install `pgrep -fl 'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing and
  `git status --short Packages .github` shows no foreign file. Nothing is edited while a run compiles the working tree.
- **Commits:** by the lead, explicit paths, no trailers, the gate's name in every subject. Each push follows a
  `python3 scripts/prepush_scan.py` whose result was read. **The commit of T-040 holds iOS files and is not pushed
  before `sim-build-27` exited 0** (T-041). A push takes every earlier commit along, so no gate pushes in between.

### RECORD rule

- `pinnedInteractionDigest` starts as "RECORD". While it does, the test prints `PROBE pg-interaction-digest <hex>` and
  passes. Two exit-0 runs on one tree must print the same value, and in both the action lists replayed by the Core, the
  model that knows no controller, must give the same fingerprints. Then the lead writes it, and a third run asserts it.
  The fixture's `fingerprint` and `digest` fields follow the same rule.
- No commit holds the literal "RECORD" in a source or fixture file.
- The digest covers actions, not meshes, so it holds in every build type. A later change of a transcript, the controller
  or the rules' use resets it and repeats the three runs and `sim-27`.
- Existing pins are never edited: the look digest `7e22c576…7e38a35`, the scene digests and the five sums of
  `docs/apps/phase-garden/stills-lit/ios27/SHA256SUMS`. If one moves, the change is wrong, not the pin.

### Fixtures (deterministic)

Read again from the stored curriculum at tasks time; the first ticks come from the plan's rule model. They are the
expected side of `levelFactsMatchTheFixture`, not evidence. No test of this gate uses random numbers.

| Level | n, L, H | Budget | Locked slots | Start loop | First tick, start | Stored moves (slot:wind) | Used for |
|---|---|---|---|---|---|---|---|
| pg-001 | 2, 3, 4 | 5 | none | 0 2 2 | 3 | 0:2 | transcripts, step, bead tap, refusals, flash cases 4 and 5, stills |
| pg-002 | 2, 3, 4 | 5 | 0 | 1 2 1 | 3 | 2:2 | lock, orbited case, flash cases 2, 3 and 5 |
| pg-019 | 2, 3, 3 | 6 | 0 | 2 0 0 | 3 | 1:1, 2:1 | flash case 1 |
| pg-021 | 3, 4, 5 | 6 | 0, 3 | 0 3 1 3 | 3 | 1:2, 2:2 | transcripts, scrub, counterexample 2 |
| pg-041 | 3, 5, 7 | 6 | 1, 2 | 1 0 3 3 2 | 5 | 0:3, 3:1, 4:1 | transcripts, camera, picks, stills |
| pg-061 | 3, 7, 13 | 7 | 0, 3 | 2 3 3 3 0 2 1 | 6 | 1:1, 2:1, 4:1, 5:1 | two of three bloom (target, tick 3) |
| pg-081 | 3, 8, 11 | 7 | 1, 4 | 1 2 1 2 3 3 2 1 | 6 | 0:3, 2:3, 3:3, 6:3, 7:3 | transcripts, picks, stills |
| pg-096 | 3, 8, 16 | 7 | 0, 2, 3 | 2 1 2 2 1 2 2 1 | 16 | 1:2, 4:2, 5:1, 6:1, 7:3 | most pickables (81) |

- Wind 0 is calm, wind k + 1 blows on flower k.
- **`r03-g21-cx-wilt`** (`certifiedImpossible`) is rebuilt in agent D's file from
  `Packages/ExperiencesRound03/PhaseGarden/CoreTests/PhaseGardenTestFixtures.swift` (periods 3 and 3, phases 0 and 2,
  stamina 1 and 0, one link 0 to 1 with nudge 1, loop 2, all calm, hold 2, horizon 8, budget 3), because a test target
  cannot import another.
- **Transcripts:** `Fixtures/interaction-transcripts.json`, version 1, viewport 390 × 844, synthetic timestamps, 61
  transcripts (data-model.md §Fixture). A step names a part, never a pixel. Witnesses, refusals and camera cases are
  built in the tests.
- **End-to-end scenario:** each transcript runs events → controller → `PhaseGardenPlay` → fingerprint, shown tick and
  `PhaseGardenReplay` digest, on the host and on the iOS 27.2 simulator.

### Lessons carried (applied up front)

- **Look at the selected thing beside the unselected picture.** In R03-G19-06 every test passed while the rod of the
  selected pendulum was dark; only the first still showed it (`8d9ea0669`).
- The output of a selecting command must carry the new selection: it is made after the command, not in one expression.
- A command that only clears the pending value is not enough: the gesture restates its count, and the release still
  acts. `endForCommand()` comes first and a test lifts the finger afterwards.
- An unknown element id is refused before the touch is ended.
- A luminance bound needs enough pixels: 0.05 is asked only of the whole selections of the six stills.
- `LitPartDrawing.draw` does not draw a class that is missing in the order: classes 10 … 14 must stand in it.
- The lit suite writes stills into the folder of the write switch, so `sim-27-base`, `sim-27-lit` and `sim-27-pacing`
  run with the switch unset.
- A host build does not compile what stands in `#if os(iOS)`; only `sim-build-27` does. VisualCoreUI does not compile
  for the Mac, so the host sees `BloomStripButton`, never `PuzzleSlot`.
- The slow-expression scan reports only what it compiles again: this gate's build folders are removed first.
- `compare_stills.py` skips a missing `SHA256SUMS` silently: the line that names the checked sums is required.

## Phase 1: Setup

- [X] T-R03G2106-001 (lead) Baselines, before any edit.
  - Files: none.
  - Work: write HEAD down as `<base>`. It must contain `7ba6db2d7`. Read `git log --oneline` from `535fe28a2` over the
    paths of row `baseline` and the manifest, and name what moved.
  - Expected: `baseline` prints nothing, which proves a clean tree (K1). `documented-decls-before` prints 487
    declarations, 0 undocumented.
  - Check: `baseline`: `git diff --exit-code --stat <base> -- Packages/ExperiencesRound03/PhaseGarden
    docs/apps/phase-garden`.
  - Check: `documented-decls-before`: `python3 scripts/check_public_api.py --packages
    Packages/ExperiencesRound03/PhaseGarden --baseline .build/r03g2106-pg-api-before.txt --update`.
  - Requirements: exit gates of spec.md.
  - Depends on: nothing. — Verified 2026-12-27: base f027318ba holds 7ba6db2d7; no commit since 535fe28a2 touched the game or its docs; `baseline` prints nothing; 487 declarations, 0 undocumented.
- [X] T-R03G2106-002 (lead) Freeze the names that cross two agents and write the briefs.
  - Files: none.
  - Work: the frozen list is contracts/interaction.md. Each brief names its files, its contract section, the research
    decisions, the fixtures table and the tests of its tasks. A change goes into the contract first.
  - Expected: all nine agents may draft at once. Their installs wait as §Windows says.
  - Check: none here.
  - Requirements: FR-001 … FR-012.
  - Depends on: nothing. — Verified 2026-12-27: briefs given to four drafting agents, one writer per file.
- [X] T-R03G2106-003 (lead) Repeat the planning models.
  - Files: none.
  - Work: one row after the other, alone on the machine. The first four take 57 … 115 s each and use every core.
    All
    five scripts are in the ignored folder of the lead scripts, `ray_model.py` too (K4).
  - Expected: walks: at most 1 flash from the starts and 2 on the targets at rest 6. Series: never above 3. Badge to
    sector at least 1.64 and 1.54; means of raised to low petals at least 2.31. The ray rows of research D9, 0 of 100
    levels with a bead near 150 degrees. All are predictions, never evidence of the Swift code.
  - Check: `walk-model-start`: `python3 -I -B .autonomy/private/lead-scripts/g2106/walks.py start own 10`.
  - Check: `walk-model-target`: `python3 -I -B .autonomy/private/lead-scripts/g2106/walks.py target own 10`.
  - Check: `series-model-1`: `python3 -I -B .autonomy/private/lead-scripts/g2106/series.py 0.8 0 12 10`.
  - Check: `series-model-2`: `python3 -I -B .autonomy/private/lead-scripts/g2106/series.py 0.8 12 24 10`.
  - Check: `highlight-model`: `python3 -I -B .autonomy/private/lead-scripts/g2106/hl_gains.py`.
  - Check: `petals-model`: `python3 -I -B .autonomy/private/lead-scripts/g2106/petals_all.py`.
  - Check: `ray-model`: `python3 -I -B .autonomy/private/lead-scripts/g2106/ray_model.py`.
  - Requirements: FR-002, FR-006, FR-008; SC-002, SC-006, SC-007 (model parts).
  - Depends on: nothing; an idle machine. — Verified 2026-12-27: seven rows exit 0. Walks: at most 1 flash from the starts and 2 on the targets; series at most 6 swings (3 flashes); least means of raised to low petals 2.31; ray: 0 of 100 levels with a bead near 150 degrees. Predictions only.
- [X] T-R03G2106-004 (lead) Package manifest and the starter fixture.
  - Files: `Packages/ExperiencesRound03/Package.swift`;
    `Packages/ExperiencesRound03/PhaseGarden/SceneTests/Fixtures/interaction-transcripts.json` (`{ "version": 1,
    "transcripts": [] }`, no `digest`, so no "RECORD" is committed; agent D owns it afterwards).
  - Work: `PhaseGardenExperience` and `PhaseGardenExperienceTests` gain `VisualCoreUI` (package `VisualCoreRendering`,
    iOS only), as `PendulumTimeglassExperience` has it. `PhaseGardenSceneTests` gains `resources: [.copy("Fixtures")]`.
    Commit.
  - Expected: the package builds with its tests; the diff changes these three targets only.
  - Check: `host-build`: `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests`.
  - Requirements: plan §Technical Context.
  - Depends on: T-001. — Verified 2026-12-27: `host-build` exit 0; the diff changes the three targets only.

## Phase 2: Foundational (blocks every story)

- [X] T-R03G2106-005 [P] (agent D) The frame of the interaction tests.
  - Files: `Packages/ExperiencesRound03/PhaseGarden/SceneTests/PhaseGardenInteractionTests.swift` (new);
    `Packages/ExperiencesRound03/PhaseGarden/SceneTests/Fixtures/interaction-transcripts.json`.
  - Work: the decoder; the resolver of named parts (a projected triangle centre that the test's own ray test names as
    the part); the rig (level, drawn snapshot, present and upper snapshot, controller, play, tick); `r03-g21-cx-wilt`
    rebuilt. Expected values come from the Core alone or are written by hand, never from the controller. Tests:
    - `fixtureIsWellFormed`: version 1; 61 transcripts, 20, 20, 20 and 1; id and method unique together. An unknown
      version, step, method or level fails the test;
    - `levelFactsMatchTheFixture`: the fixtures table above;
    - `inputSettingsRefuseOutOfRange`: each of the six values below and above its range and, where it is a double, not
      finite; with two bad values the first in order is named; `contrastGain` below `highlightGain` is refused; the
      reason code is `r3-g21.input`;
    - `gainFollowsIncreaseContrast`: 0.2 and 0.8 by the standard settings.
  - Expected: Proven at T-038.
  - Check: none here.
  - Requirements: FR-001, FR-008, FR-012; §Input schema of spec.md.
  - Depends on: T-002. — Verified 2026-12-27: installed with T-038; `interaction-host-3` exit 0, 47 tests.
- [X] T-R03G2106-006 [P] (agent C) Settings, commands and their error.
  - Files: `Packages/ExperiencesRound03/PhaseGarden/Scene/PhaseGardenInputMap.swift` (new).
  - Work: `BloomInputGame`, `BloomInputError`, `BloomInputSettings` and `BloomKeyCommand` by the contract. Ranges and
    standards are the table of data-model.md §Settings: "The first bad value in this order throws
    `setting(name:value:)` with the reason code `r3-g21.input`." The shared `standard` has gain 0.5, so this game's
    standard goes through the checked initialiser with 0.2.
  - Expected: `inputSettingsRefuseOutOfRange` and `gainFollowsIncreaseContrast` pass at T-038.
  - Check: none here.
  - Requirements: §Input schema of spec.md; FR-006, FR-008.
  - Depends on: T-002, T-005. — Verified 2026-12-27: installed with T-038; `interaction-host-3` exit 0, 47 tests.
- [X] T-R03G2106-007 [P] (agent D) Tests of pickables and targets, written first.
  - Files: `Packages/ExperiencesRound03/PhaseGarden/SceneTests/PhaseGardenInteractionTests.swift`.
  - Work: 5 tests:
    - `pickIdsAreDisjoint`: the largest blocks under the rules: 24, 4, 3 and 484, and the blocker;
    - `pickablesCoverEveryPiece`: 100 starts: exactly the sectors, badges, marks, flowers, beads, pointer, ring and
      field of the level; links, nudge beads, verdict and bed never; a closed corolla never. The largest number (81,
      pg-096) and the bytes of the vertices are `PROBE` lines, the bytes below 1 MB;
    - `elementFramesUseTheElementIds`: flower k has the id k, loop and time their own; the set equals the ids of
      `controls`;
    - `failedCodesOnlyBlock`: an uncoded dial blocks and keeps the rows working; a flower whose codes failed is picked
      whole at rest;
    - `targetsOfEveryPick`: field, ring and beads scrub with limit H; slot parts, pointer and flowers are selectable;
      blocker and none.
  - Expected: Proven at T-038.
  - Check: none here.
  - Requirements: FR-002; SC-002, SC-005.
  - Depends on: T-005. — Verified 2026-12-27: installed with T-038; `interaction-host-3` exit 0, 47 tests.
- [X] T-R03G2106-008 (agent A) Pickables, `pick` and `target`.
  - Files: `Packages/ExperiencesRound03/PhaseGarden/Scene/PhaseGardenPicking.swift` (new).
  - Work: `BloomControl`, `BloomPick`, the ids of data-model.md §Pick ids, `pickables`, `elementPickables`, `pick` and
    `target` by the contract and research D9. The marks and beads get codes from their vertex runs, `Pickable.coded`
    cuts them; flowers and pointer are moved with `BloomShading.moved` at the drawn present, the corolla from the upper
    snapshot where it belongs there. `ScenePickCache` keeps them per snapshot pair and present. The pointer's slot
    comes from `markSlot`, which the contract freezes; the install at T-038 comes after T-019.
  - Expected: T-007 passes at T-038. Field, ring and blocker never win the 22-point fallback.
  - Check: none here.
  - Requirements: FR-002.
  - Depends on: T-007. — Verified 2026-12-27: installed with T-038; `interaction-host-3` exit 0, 47 tests.
- [X] T-R03G2106-009 [P] (agent B) Types and touch frame of the controller.
  - Files: `Packages/ExperiencesRound03/PhaseGarden/Scene/PhaseGardenInteraction.swift` (new).
  - Work: `BloomSelection`, `BloomHighlightPart`, `BloomFeedback`, `BloomInputState`, `BloomInteractionOutput`,
    `BloomPictureContent`; the stored values with one `TickScrubSession`; `init`, `reframe`, `time`, `cancel` and
    `handle`: one pick on the first `began`, then `handleTwistTouch` with `ended: false` always (research D11). A
    reframe happens only while no finger is down. Every output is made last, after the change.
  - Expected: proven by the story tests at T-038. The controller reads no clock, random source or device state.
    "Nothing here is saved, and nothing here enters the play's fingerprint."
  - Check: none here.
  - Requirements: FR-001, FR-002, FR-007.
  - Depends on: T-002, T-005. — Verified 2026-12-27: installed with T-038; `interaction-host-3` exit 0, 47 tests.

**Checkpoint:** the types stand; the stories can be drafted in parallel.

## Phase 3: US1 — Set the wind of a slot (P1) — MVP

**Goal:** a press picks a slot, a second press sets its wind for one edit.

**Independent test:** a host transcript of button presses on a compiled level gives a known action list and final
fingerprint.

- [X] T-R03G2106-010 [P] [US1] (agent D) Edit transcripts and the content of the rows.
  - Files: `Packages/ExperiencesRound03/PhaseGarden/SceneTests/PhaseGardenInteractionTests.swift`;
    `Packages/ExperiencesRound03/PhaseGarden/SceneTests/Fixtures/interaction-transcripts.json`.
  - Work: the 20 `touch` transcripts (pg-001, 021, 041, 081 × select and set; set and undo; scrub to the last tick and
    back; scrub discarded by a second finger; orbit then set). "`actions` and `ticks` are written by hand from the
    spec." Tests:
    - `touchTranscripts`: all 20: action list, ticks and fingerprint;
    - `windPressSendsOneGust`: pg-001: slot 0, then "flower 1": one `setGust(slot: "s0", flower: "f1", tick:)`, one
      edit, loop 2 2 2, both flowers bloom together at tick 3; Undo gives the edit back; "calm" instead leaves two
      edits spent;
    - `onlyWindsSendActions`: a tap on every kind of part and on empty space, a slot press, a scrub, an orbit and a
      candidate move send nothing;
    - `editKeepsTheShownTick`: tick t stays t, and the candidate becomes the wind the slot has now;
    - `witnessesEndSolved`: the stored moves of the four levels through the rows, 1, 2, 3 and 5 presses, then Check;
    - `rowContentOfEveryLevel`: 540 slots and their winds: number, symbols (flower shape, `lock.fill`), words, set,
      next (t mod L at the wanted tick, none at tick H), chosen, candidate; no wind row without a slot; earlier and
      later.
  - Expected: Proven at T-038.
  - Check: none here.
  - Requirements: FR-001, FR-003, FR-004, FR-012; SC-001, SC-003.
  - Depends on: T-007. — Verified 2026-12-27: installed with T-038; `interaction-host-3` exit 0, 47 tests.
- [X] T-R03G2106-011 [US1] (agent C) The rows' content and the slot texts.
  - Files: `Packages/ExperiencesRound03/PhaseGarden/Scene/PhaseGardenInputMap.swift`.
  - Work: `BloomStripButton` with `symbols`, `BloomLoopStrip`, `strip(level:play:selection:wantedTick:)`, `windAction`,
    `slotValue`, `nextSlot`, `selectSlotFirst`. The shapes of flower 0 … 3 are `circle.fill`, `triangle.fill`,
    `square.fill` and `diamond.fill`; the words say the same.
  - Expected: `rowContentOfEveryLevel` passes at T-038.
  - Check: none here.
  - Requirements: FR-004.
  - Depends on: T-006, T-010. — Verified 2026-12-27: installed with T-038; `interaction-host-3` exit 0, 47 tests.
- [X] T-R03G2106-012 [US1] (agent B) Selection by tap and the one `setGust`.
  - Files: `Packages/ExperiencesRound03/PhaseGarden/Scene/PhaseGardenInteraction.swift`.
  - Work: `.select` of slot parts and pointer; `selectSlot`, `setWind(w)` and `setChosen`. Every press on a wind is
    sent, also on a locked slot, an unchanged wind and after the end; the rules refuse. A wind the level does not have
    sends nothing and gives the not-possible text. No tap makes an action.
  - Expected: T-010 passes at T-038, its scrub rows with T-016.
  - Check: none here.
  - Requirements: FR-001, FR-003, FR-004.
  - Depends on: T-008, T-009, T-010, T-011. — Verified 2026-12-27: installed with T-038; `interaction-host-3` exit 0, 47 tests.
- [X] T-R03G2106-013 [P] [US1] (agent H) Simulator tests of the three rows, written first.
  - Files: `Packages/ExperiencesRound03/PhaseGarden/ExperienceTests/PhaseGardenInputTests.swift` (new).
  - Work: hosted in a window; the slot row alone is hosted for the largest case before the wrapper is finished
    (pre-mortem 8). Tests:
    - `rowAndTickButtonSizes`: loops of 2 … 8 and 2 … 4 flowers, built by hand, because the curriculum has no loop of 2
      or 6 and no fourth flower; the usable widths of windows of 390, 375 and 320 points, default text size: every
      slot, wind and tick button at least 44 × 44, none overlap; one column at an accessibility size; the height of all
      rows is a `PROBE` line;
    - `rowPressesSendOneCommand`: through `perform(_:)`: slot, wind, "Earlier" and "Later" one command each; the tick
      buttons stay without a wind row; identifiers of K7; set slots outlined under Increase Contrast; symbols add no
      accessibility element.
  - Expected: they pass at T-043.
  - Check: none here.
  - Requirements: FR-004, FR-008; SC-003.
  - Depends on: T-002. — Verified 2026-12-27: `sim-27-r2` exit 0: 17 input tests of 17.
- [X] T-R03G2106-014 [US1] (agent H) The wrapper of the rows.
  - Files: `Packages/ExperiencesRound03/PhaseGarden/Experience/PhaseGardenLoopStrip.swift` (new).
  - Work: `PhaseGardenLoopStrip`: a `PuzzleSlotStrip` for the slots over a `PuzzleTimeStrip` without title for winds
    and ticks. It copies `BloomStripButton` field by field and holds no rule.
  - Expected: T-013 passes at T-043.
  - Check: none here.
  - Requirements: FR-004, FR-008; SC-003.
  - Depends on: T-011, T-013. — Verified 2026-12-27: `sim-27-r2` exit 0: 17 input tests of 17.

## Phase 4: US2 — Scrub time (P1)

**Goal:** a drag from the trails changes the shown tick, free of charge.

**Independent test:** host transcripts of drags give the expected shown ticks, no action and an unchanged fingerprint.

- [X] T-R03G2106-015 [P] [US2] (agent D) Scrub tests and the command during a scrub.
  - Files: `Packages/ExperiencesRound03/PhaseGarden/SceneTests/PhaseGardenInteractionTests.swift`;
    `Packages/ExperiencesRound03/PhaseGarden/SceneTests/Fixtures/interaction-transcripts.json`.
  - Work: the `mixed` transcript on pg-041: a key, a button press, an assistive action and one for an unknown element,
    each during a scrub. Tests:
    - `scrubFollowsTheFinger`: pg-021 (H 5) at tick 2: 48 points right give 4, back give 2, past the end 5, to the left
      0; 12 points are one tick, 11 none; also from a bead and the ring; +x is later from behind too; the fingerprint
      never changes;
    - `discardedScrubReturns`: second finger and system cancel, 2 ticks to the left on all four levels;
    - `commandEndsTheTouch`: the tick returns first, then exactly the command's result follows; moving or lifting the
      finger changes no tick, selection or play; the same for a press on a part and on empty space; an orbit or pinch
      goes on;
    - `unknownElementChangesNothing`: an unknown element id during a scrub: equal output, no announcement, and the
      scrub goes on;
    - `scrubLetGoAtItsStart`: at 0 steps the scrub ends, the tick stays, nothing is announced, and a later command does
      not jump back;
    - `scrubWorksAfterTheEnd`: a solved pg-001 and the impossible `r03-g21-cx-wilt`;
    - `pressLengthDecides`: lifted within 0.3 s a press on the field goes to the nearest tick; a longer one does
      nothing, on every part; a drag's touch-down never jumps.
  - Expected: `commandEndsTheTouch` is written before the controller's commands. Proven at T-038.
  - Check: none here.
  - Requirements: FR-001, FR-005, FR-010, FR-011; SC-001, SC-004.
  - Depends on: T-010. — Verified 2026-12-27: installed with T-038; `interaction-host-3` exit 0, 47 tests.
- [X] T-R03G2106-016 [US2] (agent B) The scrub and the end of a touch by a command.
  - Files: `Packages/ExperiencesRound03/PhaseGarden/Scene/PhaseGardenInteraction.swift`.
  - Work: `.pending` calls `session.pend(_:steps:)` and `TickScrubSession.move(to:)`; `.commit` keeps the tick and
    reads it; `.discardPending` returns; no finger down ends it, also at 0 steps. The first step of every command:
    `session.endForCommand()`, then `TickScrubSession.endForCommand(isTouched:)`. An unknown element id is refused
    before that step.
  - Expected: T-015 passes at T-038.
  - Check: none here.
  - Requirements: FR-005, FR-010.
  - Depends on: T-012, T-015. — Verified 2026-12-27: installed with T-038; `interaction-host-3` exit 0, 47 tests.

## Phase 5: US3 — Tap to read, pick in depth and look around (P1)

**Goal:** a tap reads the nearest part, another drag moves the camera, and the selection is lit.

**Independent test:** host transcripts of taps on fixture points give the expected selection and texts; camera
transcripts keep the limits and leave the fingerprint unchanged.

### The highlight, proven on the CPU before any GL run (free now)

- [X] T-R03G2106-017 [P] [US3] (agent F) Tests of the highlight twin, written first.
  - Files: `Packages/ExperiencesRound03/PhaseGarden/SceneTests/PhaseGardenHighlightTwinTests.swift` (new).
  - Work: 9 tests with an oracle of their own and no controller type. Tests:
    - `zeroGainIsBitEqual`: every surface, every look and palette, gain 0: bit-equal to the expression of `<base>`,
      written out in the test from `LitShading` and `GlassShading`, never to a call without the argument, which is the
      same call;
    - `petalRatiosHold`: every palette and flower, gains 0.2 and 0.8: mean of raised over mean of low petals at least
      1.5, and petal by petal at the same film, 1.83 within 1e-9; over two films no ratio falls below the smaller of its
      value at gain 0 and 1.83, within 1e-9 (a ratio above 1.83 does fall);
    - `badgeRatioHolds`: at least 1.5 on top faces with the sector in use at the wind crest, at both gains; on every
      other normal that faces the camera it stays at or above the smaller of 1.5 and its value at gain 0 (it does fall
      on some);
    - `everyPieceRises`: sector, badge, mark, stem, tag, corolla, raised and low petal, bead: up at 0.2 and more at
      0.8, each as a `PROBE` line;
    - `highlightedLuminanceStaysUnderTheCaps`: linear luminance at most 0.26 for a sector and 0.40 else, below 0.55;
      the soft knee adds at most 0.0142;
    - `rolePerClass`: the part's own colour; zero for every class that is never lit;
    - `litPartsGetNoMoreLight`: weight 1 − bloom for petals and corolla, 1 − presence for a bead: nothing is added at
      full light;
    - `markSlotFollowsTheAngle`: every slot of every loop length 2 … 8, 4.1 degrees to each side, and a tenth of a
      degree before and after half-way: this slot, then the later one. Exactly half-way is not asserted;
    - `lookDigestIsUnchanged`: the constants of the look are not changed.
  - Expected: `petalRatiosHold` is written first (pre-mortem 1). They pass at T-019.
  - Check: none here.
  - Requirements: FR-008; SC-007 (CPU part).
  - Depends on: T-002. — Verified 2026-12-27: `look-twin` exit 0, 9 tests; frosted mark, badge and tag of one bright flower reach the cap at both gains and are pinned as exceptions.
- [X] T-R03G2106-018 [US3] (agent F) The highlight term of the CPU twin.
  - Files: `Packages/ExperiencesRound03/PhaseGarden/Scene/BloomShading.swift`.
  - Work: `sectorShare` 0.5, `sectorHighlightCap` 0.26, `highlightRole`, `markSlot`, and `highlight: Double = 0` on
    `linear` and `color`, by the table of data-model.md §Highlight per class. For a petal light and cap are taken
    before its brightness share. At 0 the old expression runs in a branch. The constants stay out of
    `BloomShading.constants`.
  - Expected: T-017 passes at T-019.
  - Check: none here.
  - Requirements: FR-008; SC-007.
  - Depends on: T-017. — Verified 2026-12-27: `look-twin` exit 0.
- [X] T-R03G2106-019 [US3] (lead) Install the twin and confirm both gains.
  - Files: `Packages/ExperiencesRound03/PhaseGarden/Scene/BloomShading.swift`;
    `Packages/ExperiencesRound03/PhaseGarden/SceneTests/PhaseGardenHighlightTwinTests.swift`.
  - Work: if a ratio falls below 1.5, or a piece does not rise, the gain or the sector's share is corrected in the
    documents and in T-006 first; no cap is raised. Commit, scan, push: no iOS file is in this commit.
  - Expected: 9 tests; look and scene digest lines untouched. **No GL run of this gate comes before this exit 0.**
  - Check: `look-twin`: `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    PhaseGardenHighlightTwinTests`.
  - Check: `look-pin-line`: `python3 scripts/compare_line_range.py <base>
    Packages/ExperiencesRound03/PhaseGarden/SceneTests/PhaseGardenLookTests.swift 1013 1015`.
  - Check: `scene-pin-lines`: `python3 scripts/compare_line_range.py <base>
    Packages/ExperiencesRound03/PhaseGarden/SceneTests/PhaseGardenSceneTests.swift 122 195`.
  - Requirements: FR-008; SC-007.
  - Depends on: T-001, T-018. — Verified 2026-12-27: `look-twin` 9 tests; `look-pin-line` and `scene-pin-lines` equal the base.

### Picks, readings, camera and the drawn highlight

- [X] T-R03G2106-020 [P] [US3] (agent I) Highlight parity on the simulator, written before the shaders.
  - Files: `Packages/ExperiencesRound03/PhaseGarden/ExperienceTests/PhaseGardenHighlightParityTests.swift` (new).
  - Work: 10 tests. Frames are drawn at display scale: a test reads the pixel size, it does not assume it. Tests:
    - `unselectedLitStillsAreUnchanged`: nothing selected, no camera set, 256 × 256: the five PNGs equal the sums of
      `docs/apps/phase-garden/stills-lit/ios27/SHA256SUMS`, as literals, never written, on iOS 27 only; every version
      compares the frame before a highlight with the frame after it was cleared, byte for byte;
    - `highlightMatchesTheTwin`: every lit piece within 2/255 at 0.2 and 0.8;
    - `strengthZeroEqualsTheBaseProgram`: for all five variants; and at gain 0.8 a dial and a flower without codes stay
      as they are;
    - `variantUniformVectors`: 20, 16, 13, 21 and 17 predicted, at most 32, as `PROBE` lines;
    - `baseSourcesHoldNoHighlight`: the ten base texts have the digests of `<base>`, as literals: the ten `PROBE
      shader-digest` lines in the log of run-check `R03-G21-05.sim-27-look-x-c1` (vertex and fragment text through
      `ShaderSourcePins.digest`; no shader source has changed since). Any class above 14 keeps the `#error` program;
    - `variantsStandInTheDrawOrder`: each after its base class, 13 last; a selected slot and flower are still drawn;
    - `onlyTheChosenHeadChanges`: two heads that overlap, **drawn without the glow**: outside the chosen flower's
      silhouette, trail included and grown by one pixel, every pixel stays, and no petal is drawn over a nearer head
      (pre-mortem 3);
    - `wholeSelectionsRise`: slot 1, 3, 4 and flower 1 on pg-001, 041, 081: the mean encoded luminance over all visible
      pixels of the selection rises by at least 0.05 at 0.2 and by more at 0.8, without pixels lit by bloom or present
      light;
    - `everyVisiblePieceRises`: all other slots and flowers of the three levels, and each
      single piece, again without pixels lit by bloom or present light, which get no highlight; a part without such a
      pixel is named in a `PROBE` line and not tested;
    - `highlightDoesNotGlow`: **drawn without the glow**, whose knee may add 0.0142: no highlighted pixel free of bloom
      and present light, nor within one pixel of such a part, lies above 0.40 by more than one
      8-bit step in linear light; the largest is a `PROBE` line.
  - Expected: they pass at T-041.
  - Check: none here.
  - Requirements: FR-008; SC-007.
  - Depends on: T-017. — Verified 2026-12-27: `sim-27-base` exit 0, 10 tests; shader and twin differ by at most 1 step of 255.
- [X] T-R03G2106-021 [US3] (agent G) The five highlight variants.
  - Files: `Packages/ExperiencesRound03/PhaseGarden/Experience/PhaseGardenShaders.swift`.
  - Work: classes 10 … 14 by contracts/interaction.md §Shader surface, each with its base class's program number and
    vertex text, found by `programSource(classIndex:)` and named by `fragmentName`; the mark's slot from its angle; one
    line per rule and the shared `vc_` functions, none redefined. The added lines are Swift interpolations that are
    empty for the ten base programs.
  - Expected: T-020 passes at T-041, and the 5 tests of `PhaseGardenLookParityTests` pass unedited.
  - Check: none here.
  - Requirements: FR-008; SC-007; §Portability of spec.md.
  - Depends on: T-018, T-020. — Verified 2026-12-27: `sim-27-base` 10 tests: no pixel outside a selection changes; largest value 0.4023, limit 0.4072.
- [X] T-R03G2106-022 [US3] (agent G) `setHighlight`, the drawn state and one camera for both drawings.
  - Files: `Packages/ExperiencesRound03/PhaseGarden/Experience/PhaseGardenLitDrawing.swift`;
    `Packages/ExperiencesRound03/PhaseGarden/Experience/PhaseGardenGeometryDrawing.swift`.
  - Work: `drawnPresent`, `drawnSnapshot`, `drawnUpper`, `setHighlight(_:gain:)`: the parts of the selection change
    their class; while a flower is chosen the petals of every head move to class 13, the others with strength 0;
    `translucentClasses` is 5 and 13. The flat drawing gains `camera`, nil for the authored one, and the lit one hands
    its own on. No GL call in a setter; `releaseGPU`, a tier change, a new scene and an orbit
    (`reorder()`) keep the classes and strengths. A part in `uncoded` is never highlighted.
  - Expected: T-020 and T-029 pass on the simulator.
  - Check: none here.
  - Requirements: FR-002, FR-007, FR-008; SC-004, SC-007.
  - Depends on: T-021. — Verified 2026-12-27: `sim-27-base` 10 tests: no pixel outside a selection changes; largest value 0.4023, limit 0.4072.
- [X] T-R03G2106-023 [P] [US3] (agent D) Picks, readings and the camera.
  - Files: `Packages/ExperiencesRound03/PhaseGarden/SceneTests/PhaseGardenInteractionTests.swift`.
  - Work: 10 tests:
    - `beadIsReachedByTheSlotBefore`: the first reading test (pre-mortem 6): pg-021, tick 3: "reached by slot 2, next
      slot 3", and the row marks slot 3; tick 0 has no "reached by", tick H no "next";
    - `pickingAgreesWithTheRayTest`: pg-001, 041 and 081, start, `focusTick`, 390 × 844, authored view, the 64 cell
      centres: the nearest surface, else the nearest piece but field and ring within 22 points, else nothing; no tap
      sends an action;
    - `orbitedPetalHidesTheBead`: pg-002, tick 3, yaw 0, pitch 0.20: the centre of the bead of flower 0 at tick 0 gives
      flower 1; the wanted tick stays 3;
    - `dragBesideTheFieldOrbits`: 20 points outside the field at 150 degrees on all 100 levels; also from the dial, a
      flower and empty space;
    - `touchDuringAStepHitsTheDrawnParts`: pg-001, frame 10 of 19 from tick 2 to 3: the pointer gives slot 0, the ring
      at 150 degrees its own id, the tip of petal 6 flower 0;
    - `tapsSelectAndRead`: sector, badge, mark, pointer, flower, bead (pg-001, flower 0, tick 3: blooms alone, reached
      by slot 2, next slot 0, wilts), field and ring; a hidden part is not demanded;
    - `readingsAgreeWithDescribe`: all 100 levels, start and target, every tick: phases, bloomed flowers, lone blooms
      and verdict as in `PhaseGardenRun`; pg-061 target at tick 3: flowers 0 and 2 together, but not with every flower;
      no colour word;
    - `emptyTapClears`: the wind row goes, the slot row stays; a double tap clears with its first tap and resets the
      view exactly with its second;
    - `cameraStaysWithinLimits`: pg-041 at 390 × 844 and 844 × 390: π/600 rad per point, limits at every event,
      fingerprint, tick and selection unchanged; a resize reframes only when no finger is down;
    - `anotherLevelClears`: a new controller starts at that play's `focusTick` with nothing selected; foreign input in
      the old one clears its selection, puts a scrub back to its start and only blocks.
  - Expected: 64 of 64 three times, as `PROBE` lines. Proven at T-038.
  - Check: none here.
  - Requirements: FR-002, FR-003, FR-007; SC-002, SC-004.
  - Depends on: T-015. — Verified 2026-12-27: installed with T-038; `interaction-host-3` exit 0, 47 tests.
- [X] T-R03G2106-024 [US3] (agent C) Readings.
  - Files: `Packages/ExperiencesRound03/PhaseGarden/Scene/PhaseGardenInputMap.swift`.
  - Work: `flowerValue`, `timeValue`, `reachedBy` and `verdictText` from `readout` and the level, in the forms of
    research D12; numbers, never "f0" and never a colour.
  - Expected: `readingsAgreeWithDescribe` and `beadIsReachedByTheSlotBefore` pass at T-038.
  - Check: none here.
  - Requirements: FR-003.
  - Depends on: T-011, T-023. — Verified 2026-12-27: installed with T-038; `interaction-host-3` exit 0, 47 tests.
- [X] T-R03G2106-025 [US3] (agent B) Flower, bead, field and empty taps; the camera.
  - Files: `Packages/ExperiencesRound03/PhaseGarden/Scene/PhaseGardenInteraction.swift`.
  - Work: the tick of a tap on field or ring is computed at the touch-down with `beadTick`, clamped to 0 … H, and kept
    until the touch ends. `.clearSelection`, camera events, `resetView`, `clearTouchSelection`, `twistIdleOutput`.
  - Expected: T-023 passes at T-038.
  - Check: none here.
  - Requirements: FR-003, FR-007.
  - Depends on: T-016, T-023, T-024. — Verified 2026-12-27: installed with T-038; `interaction-host-3` exit 0, 47 tests.

## Phase 6: US4 — Play without touch (P1)

**Goal:** every slot, wind, flower, tick and command by key and by assistive action, at the same cost.

**Independent test:** keyboard and accessibility transcripts for the intents of the touch transcripts give the same
action lists and fingerprints.

- [X] T-R03G2106-026 [P] [US4] (agent D) Keys, elements and equal cost.
  - Files: `Packages/ExperiencesRound03/PhaseGarden/SceneTests/PhaseGardenInteractionTests.swift`;
    `Packages/ExperiencesRound03/PhaseGarden/SceneTests/Fixtures/interaction-transcripts.json`.
  - Work: the 20 `key` and 20 `accessibility` transcripts; an orbit is "Reset view", a discarded scrub the same number
    of tick moves there and back. Tests:
    - `keyAndAccessibilityMatchTouch`: 20 of 20 each: action lists, edits and fingerprints;
    - `keyTable`: every row of the contract's table and no other; Space, ⌘Z, ⇧⌘Z and ⌘R send one action at the caller's
      tick;
    - `selectionCyclesWrap`: Tab, ⇧Tab, F and ⇧F, locked slots included, from nothing the first or last; each reads
      what a tap reads;
    - `candidateMovesAreFree`: pg-001, slot 0: ↓ twice reads "flower 1", Return sends one `setGust`; the candidate
      wraps in 0 … n;
    - `noSlotSelectedAnnounces`: ↑, ↓, Return and a wind action send nothing and say "Select a slot first";
    - `everySlotAndWindByRowAndKey`: all 540 slots and each of their winds, both ways;
    - `accessibilityControls`: at most 6 elements under the rules and 5 in the curriculum; label, value, adjustment,
      named actions; "Reset view" is no element;
    - `accessibilityActionsFollowTheTable`: the table of contracts/interaction.md row by row; focus alone selects
      nothing;
    - `outputsCarryTheNewSelection`: for every selecting, tick and wind command the output holds the selection, tick
      and scrub after it.
  - Expected: Proven at T-038.
  - Check: none here.
  - Requirements: FR-001, FR-009, FR-010, FR-011, FR-012; SC-001, SC-003, SC-005.
  - Depends on: T-023. — Verified 2026-12-27: installed with T-038; `interaction-host-3` exit 0, 47 tests.
- [X] T-R03G2106-027 [US4] (agent C) Key table and controls.
  - Files: `Packages/ExperiencesRound03/PhaseGarden/Scene/PhaseGardenInputMap.swift`.
  - Work: `history` (`SceneHistoryCommandMap`), `bindings`, `controls(level:play:selection:wantedTick:)`,
    `loopElementID` and `timeElementID`, which are no flower index.
  - Expected: `keyTable` and `accessibilityControls` pass at T-038.
  - Check: none here.
  - Requirements: FR-009, FR-010.
  - Depends on: T-024, T-026. — Verified 2026-12-27: installed with T-038; `interaction-host-3` exit 0, 47 tests.
- [X] T-R03G2106-028 [US4] (agent B) `command` and `accessibility`.
  - Files: `Packages/ExperiencesRound03/PhaseGarden/Scene/PhaseGardenInteraction.swift`.
  - Work: an unknown id first, then the step of T-016, then the command, then the output. `.resetView` is known with −1
    and with every element id. "Wind loop" decrement with nothing selected is `selectSlot(0)`, not `previousSlot`.
    Cycling through `SceneSelectionCycle`, tick moves through `TickScrub.moved`.
  - Expected: T-026, `commandEndsTheTouch` and `unknownElementChangesNothing` pass at T-038.
  - Check: none here.
  - Requirements: FR-001, FR-009, FR-010, FR-011.
  - Depends on: T-025, T-026, T-027. — Verified 2026-12-27: installed with T-038; `interaction-host-3` exit 0, 47 tests.
- [X] T-R03G2106-029 [P] [US4] (agent H) Simulator tests of view, camera and elements, written first.
  - Files: `Packages/ExperiencesRound03/PhaseGarden/ExperienceTests/PhaseGardenInputTests.swift`.
  - Work: 8 tests:
    - `touchesReachTheController`: one touch-down, one pick;
    - `keysReachTheController`: one key press, one command;
    - `elementsAndTheirActions`: flowers, "Wind loop" and "Time" with their named actions;
    - `elementsOfEveryLevelAreLargeEnough`: 100 levels, 390 × 844, authored view: at least 44 × 44 points, at most 6;
    - `objectOutsideTheViewHasNoElement`: "Reset view" brings it back; the key reaches it all the time;
    - `cameraDragOffersResetView`: the container action, only while the camera is moved;
    - `pictureAndPickingShareTheCamera`: after an orbit on pg-041 a pixel of a lit head is picked as that flower;
    - `fallbackDrawsWithTheControllersCamera`: a broken variant program gives `fallbackReason`, no highlight and the
      same view after each camera event; with no camera set it equals the R03-G21-04 picture.
  - Expected: they pass at T-043.
  - Check: none here.
  - Requirements: FR-001, FR-002, FR-007, FR-009, FR-010; SC-004, SC-005.
  - Depends on: T-013. — Verified 2026-12-27: `sim-27-r2` exit 0: 17 input tests of 17.
- [X] T-R03G2106-030 [US4] (agent H) The input view.
  - Files: `Packages/ExperiencesRound03/PhaseGarden/Experience/PhaseGardenInputView.swift` (new).
  - Work: `PhaseGardenInputView` on `SceneInteractionView`, with the conformances to `SceneInteractionDriving`,
    `TwistSelectionState` and `TwistSelectionOutput`. Element frames from `elementPickables`. No rule, no clock, no GL.
  - Expected: T-029 passes at T-043.
  - Check: none here.
  - Requirements: FR-001, FR-009, FR-010.
  - Depends on: T-022, T-028, T-029. — Verified 2026-12-27: `sim-27-r2` exit 0: 17 input tests of 17.

## Phase 7: US5 — Clear answers and a calm picture (P2)

**Goal:** every refusal answers with its cue and text, and the picture never flashes.

**Independent test:** one transcript per refusal reason gives its cue and text with an unchanged fingerprint; host
series and simulator frames of the fastest input keep the flash rules.

- [X] T-R03G2106-031 [P] [US5] (agent D) Refusals, accepted texts and the replay test.
  - Files: `Packages/ExperiencesRound03/PhaseGarden/SceneTests/PhaseGardenInteractionTests.swift`.
  - Work: 6 tests:
    - `refusalsAnswerAndKeepTheState`: the 10 cases of the table in SC-R03G2106-005 with cue and text of the refusal
      table; the locked press of pg-002 is answered once; the cue `none` is reported too; a stale tick is silent; edits
      and fingerprint unchanged;
    - `acceptedTexts`: edit, undo, redo and restart, each with the verdict the picture shows;
    - `checkTexts`: solved, impossible, "Not solved yet" with the verdict; a wilt makes its tick the wanted tick;
    - `nonFiniteEventsChangeNothing`: place and time;
    - `interactionIsDeterministic`: two controllers, equal outputs;
    - `transcriptsReplayAndDigestIsPinned`: all 61 twice with equal outputs, the action lists replayed by the Core, one
      digest over all in file order; §RECORD rule.
  - Expected: Proven at T-038. The suite then holds 47 tests.
  - Check: none here.
  - Requirements: FR-011, FR-012; SC-001, SC-005, SC-008.
  - Depends on: T-026. — Verified 2026-12-27: installed with T-038; `interaction-host-3` exit 0, 47 tests.
- [X] T-R03G2106-032 [US5] (agent C) The texts of refusals and checks.
  - Files: `Packages/ExperiencesRound03/PhaseGarden/Scene/PhaseGardenInputMap.swift`.
  - Work: `refusalText`, `impossibleText` and the check texts by the refusal table; `SceneAnnouncements` wherever a
    shared text fits; a solved play gives `SceneAnnouncements.finished`.
  - Expected: T-031 passes at T-038.
  - Check: none here.
  - Requirements: FR-011.
  - Depends on: T-027, T-031. — Verified 2026-12-27: installed with T-038; `interaction-host-3` exit 0, 47 tests.
- [X] T-R03G2106-033 [US5] (agent B) `accepted` and `rejected`.
  - Files: `Packages/ExperiencesRound03/PhaseGarden/Scene/PhaseGardenInteraction.swift`.
  - Work: cue and text of a refusal; no retry, no change. After an accepted action the candidate is the wind the slot
    has now; a wilt found by Check becomes the wanted tick.
  - Expected: T-031 passes at T-038.
  - Check: none here.
  - Requirements: FR-011.
  - Depends on: T-028, T-031, T-032. — Verified 2026-12-27: installed with T-038; `interaction-host-3` exit 0, 47 tests.
- [X] T-R03G2106-034 [P] [US5] (agent E) The game's content through the pacer.
  - Files: `Packages/ExperiencesRound03/PhaseGarden/SceneTests/PhaseGardenPacingTests.swift` (new).
  - Work: 9 tests over `TickPacer<BloomPictureContent>`, made from the standard settings. Tests:
    - `fastestInputKeepsTheRules`: 180 frames, a new wish at every frame: ticks, edits, selections, gains, levels and
      all mixed, with and without Reduce Motion: cuts at least 10 frames apart, opposite steps after at least 6, at
      rest at most 46 frames after the last change;
    - `contentChangesAreCuts`: loop, part, gain and level;
    - `candidateIsNotContent`: moving the candidate costs no cut;
    - `firstStateIsDrawnAtOnce`: for any first state;
    - `editDuringAStepIsNeverBlended`: the step ends in the old loop, then the cut waits 10 frames;
    - `newLevelIsACutOfTheSamePacer`: one pacer over both levels; until the cut the old level is answered;
    - `fallingFrameNumbersKeepTheRests`: once and again and again; the wanted state is never drawn at once;
    - `reduceMotionSwitchedMidStep`: on and off;
    - `lengthZeroGivesOnlyCuts`: as under Reduce Motion and in the flat drawing.
  - Expected: they pass at T-039.
  - Check: none here.
  - Requirements: FR-006; SC-006 (host part).
  - Depends on: T-009. — Verified 2026-12-27: `pacing-host` exit 0, 9 tests.
- [X] T-R03G2106-035 [P] [US5] (agent H) Simulator tests of `show` and of the stills, written first.
  - Files: `Packages/ExperiencesRound03/PhaseGarden/ExperienceTests/PhaseGardenInputTests.swift`.
  - Work: 7 tests:
    - `showFollowsThePacer`: hold changes nothing, a cut is `update` with `setHighlight`, a step `setStep`;
    - `refusedCutKeepsPictureAndHighlight`: `sceneReason` is set;
    - `cutToAnotherLevelChangesNothing`: picture and highlight stay;
    - `reduceMotionMidStepShowsTheEnd`: at once;
    - `fallbackAnswersCutsOnly`: with step length 0 no two changes of the flat picture lie nearer than 10 frames;
    - `uncodedDialDrawsNoHighlight`: the rows still work;
    - `selectionAndScrubStills`: pg-001, pg-041 and pg-081, each `-slot`, `-flower` and `-scrub`, as SC-008 says;
      written only when the switch names a folder.
  - Expected: they pass at T-043. The suite then holds 17 tests.
  - Check: none here.
  - Requirements: FR-006, FR-008, FR-012; SC-006, SC-008.
  - Depends on: T-029. — Verified 2026-12-27: `sim-27-r2` exit 0: 17 input tests of 17.
- [X] T-R03G2106-036 [US5] (agent G) `show`.
  - Files: `Packages/ExperiencesRound03/PhaseGarden/Experience/PhaseGardenLitDrawing.swift`.
  - Work: nothing, `update` with `setHighlight`, or `setStep`. "A cut to another level changes nothing: this drawing
    has one level. A step names no level, so the caller never passes one to the drawing of another level."
  - Expected: T-035 passes at T-043.
  - Check: none here.
  - Requirements: FR-006, FR-008.
  - Depends on: T-022, T-035. — Verified 2026-12-27: `sim-27-r2` exit 0: 17 input tests of 17.
- [X] T-R03G2106-037 [P] [US5] (agent I) The five flash cases.
  - Files: `Packages/ExperiencesRound03/PhaseGarden/ExperienceTests/PhaseGardenPacingFlashTests.swift` (new).
  - Work: 180 frames at 128 × 128 in the authored view through pacer and `show`, a new wish at every frame, nothing
    selected, the beat running with the frame index. Cases: pg-019 target, ticks 2 and 3; pg-002 target, ticks 3 and 4;
    pg-002 start, ticks 3 and 4; pg-001 at tick 3 with slot 0 between calm and flower 1; pg-001 target and pg-002
    target at tick 3, with two drawings and one pacer. `FlashCounter`, 8 × 8 regions, every 60-frame window. Tests:
    - `fiveCasesStayCalm`: at most 3 flashes each; the frames on which the picture changed equal the list the pacing
      rule gives; the largest region change over the five is at least 0.1 (0.47 predicted);
    - `fiveCasesStayCalmUnderReduceMotion`: the same with cuts only.
  - Expected: at most 3 flashes *(prediction)*. They pass at T-042.
  - Check: none here.
  - Requirements: FR-006; SC-006.
  - Depends on: T-002. — Verified 2026-12-27: `sim-27-pacing` exit 0, 2 tests over five cases.

## Phase 8: Install, measure and pin (lead)

- [X] T-R03G2106-038 (lead) Install picking, controller, input map and their tests; pin the digest.
  - Files: `Packages/ExperiencesRound03/PhaseGarden/Scene/PhaseGardenPicking.swift`;
    `Packages/ExperiencesRound03/PhaseGarden/Scene/PhaseGardenInteraction.swift`;
    `Packages/ExperiencesRound03/PhaseGarden/Scene/PhaseGardenInputMap.swift`;
    `Packages/ExperiencesRound03/PhaseGarden/SceneTests/PhaseGardenInteractionTests.swift`;
    `Packages/ExperiencesRound03/PhaseGarden/SceneTests/Fixtures/interaction-transcripts.json`.
  - Work: compare every cross reference with the frozen list first. A test that contradicts the code is decided by spec
    and contract, and the tick says why. Run 1 and run 2 on one tree; equal digests and action lists, which the Core as
    the independent model replays, are written; run 3 asserts them.
  - Expected: three runs of 47 tests and one digest; the log shows 61 transcripts, 64 of 64 points three times, 540
    slots, 10 of 10 refusals and at most 81 pickables. A failure is mended in the controller, never in the fixture.
  - Check: `interaction-host-1`, `interaction-host-2`, `interaction-host-3`, one after the other: `timeout 540 swift
    test --package-path Packages/ExperiencesRound03 --filter PhaseGardenInteractionTests`.
  - Requirements: FR-001 … FR-005, FR-007, FR-009 … FR-012; SC-001 … SC-005, SC-008.
  - Depends on: T-004, T-008, T-019, T-033. — Verified 2026-12-27: `interaction-host-1` and `-2` print one digest, `2129aab6…`, `-3` asserts it; 47 tests each, 61 transcripts, 64 of 64 points three times, at most 81 pickables. Every failure on the way was a fault of a test.
- [X] T-R03G2106-039 (lead) Install the pacing tests, run the whole scene bundle, commit the host layer.
  - Files: `Packages/ExperiencesRound03/PhaseGarden/SceneTests/PhaseGardenPacingTests.swift`.
  - Expected: 9 pacing tests. The scene bundle passes with 63 + 9 + 47 + 9 = 128 tests, the look and scene digests
    unchanged; the new suites take at most 30 s together as the logs print it. If `host-scene-all` took over 60 s
    longer than `host-look-all` of R03-G21-05, `ci-mirror-g` runs before the push and again at T-046 as `-r2`. Commit,
    scan, push.
  - Check: `pacing-host`: `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    PhaseGardenPacingTests`.
  - Check: `host-scene-all`: `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    PhaseGardenSceneTests`.
  - Requirements: FR-006, FR-012; SC-006, SC-008.
  - Depends on: T-034, T-038. — Verified 2026-12-27: `pacing-host` 9 tests; `host-scene-all` 128 tests in 9 suites, 295 s at a load of about 60, so `ci-mirror-g` runs alone before the push.
- [X] T-R03G2106-040 (lead) Install the iOS layer and commit it; the push follows the build of T-041.
  - Files: `Packages/ExperiencesRound03/PhaseGarden/Experience/PhaseGardenShaders.swift`;
    `Packages/ExperiencesRound03/PhaseGarden/Experience/PhaseGardenLitDrawing.swift`;
    `Packages/ExperiencesRound03/PhaseGarden/Experience/PhaseGardenGeometryDrawing.swift`;
    `Packages/ExperiencesRound03/PhaseGarden/Experience/PhaseGardenInputView.swift`;
    `Packages/ExperiencesRound03/PhaseGarden/Experience/PhaseGardenLoopStrip.swift`;
    `Packages/ExperiencesRound03/PhaseGarden/ExperienceTests/PhaseGardenInputTests.swift`;
    `Packages/ExperiencesRound03/PhaseGarden/ExperienceTests/PhaseGardenHighlightParityTests.swift`;
    `Packages/ExperiencesRound03/PhaseGarden/ExperienceTests/PhaseGardenPacingFlashTests.swift`.
  - Work: read agent G's shader diff and confirm that no base text changed and that every test seam stands inside its
    `#if`. Remove this game's build folders below `.build-typecheck` first.
  - Expected: no slow expression in a file of this gate, and the number of new object files, above 0, is quoted; the
    scene target builds in Release; `no-vc-copy` lists its file.
  - Check: `type-check-scan`: `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests
    --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100`.
  - Check: `release-build`: `timeout 540 swift build -c release --package-path Packages/ExperiencesRound03 --target
    PhaseGardenScene`.
  - Check: `no-vc-copy`: `git grep --no-index -L -E -e "(vec3|float|vec2|vec4|int) vc_[A-Za-z]+\(" --
    Packages/ExperiencesRound03/PhaseGarden/Experience/PhaseGardenShaders.swift`.
  - Requirements: FR-004, FR-006 … FR-010; §Portability of spec.md.
  - Depends on: T-014, T-030, T-036, T-037, T-039. — Verified 2026-12-27: `type-check-scan` 59 new objects, no slow expression in Phase Garden; `release-build` and `no-vc-copy` exit 0; base shader texts unchanged.
- [X] T-R03G2106-041 (lead) Export, build, and prove first that the recorded picture did not move.
  - Files: none.
  - Work: export the committed HEAD, clone the ANGLE frameworks into it, leave the stills switch **unset**. The tick
    names the exported commit. **`sim-27-base` is the first simulator test row.** If it fails, no later simulator row
    is run.
  - Expected: the build exits 0 (a compile error is mended in the working tree, committed, exported again and built as
    `-r2`), then the push. `sim-27-base`: 10 tests, five PNGs byte-equal. `sim-27-lit`: 19 tests of R03-G21-05 (5
    still, 5 parity, 9 safety).
  - Check: `sim-build-27`: `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
    --scheme ExperiencesRound03-Package --destination sim-27.2 --action build-for-testing`.
  - Check: `sim-27-base`: `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
    --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing
    PhaseGardenExperienceTests/PhaseGardenHighlightParityTests --result-name r03g2106-sim-27-base`.
  - Check: `sim-27-lit`: `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
    ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing
    PhaseGardenExperienceTests/PhaseGardenLitStillTests PhaseGardenExperienceTests/PhaseGardenLookParityTests
    PhaseGardenExperienceTests/PhaseGardenLitSafetyTests --result-name r03g2106-sim-27-lit`.
  - Requirements: FR-007, FR-008; SC-007.
  - Depends on: T-040. — Verified 2026-12-27: export ec3d60a4b; `sim-build-27` exit 0; `sim-27-base` 10 tests, five PNGs byte-equal; `sim-27-lit` 19 tests.
- [X] T-R03G2106-042 (lead) The flash count on iOS 27.2, before any still is taken.
  - Files: none.
  - Work: the switch stays unset.
  - Expected: 2 tests; at most 3 flashes in every case. If a case shows a fourth, `turnRest` grows in spec, data model
    and settings, never the bound; the model rows, the pin runs and this row are repeated.
  - Check: `sim-27-pacing`: `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
    --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing
    PhaseGardenExperienceTests/PhaseGardenPacingFlashTests --result-name r03g2106-sim-27-pacing`.
  - Requirements: FR-006; SC-006.
  - Depends on: T-041. — Verified 2026-12-27: `sim-27-pacing` 2 tests; at most 3 flashes (change of tick with cuts), 1 or 2 with steps; `turnRest` stays.
- [X] T-R03G2106-043 (lead) Transcripts, view, rows and stills on iOS 27.2.
  - Files: none.
  - Work: create the export's `docs/apps/phase-garden/stills-input/ios27` folder, set the switch to it for this row
    alone, clear it afterwards. Copy the stills out before the export is refreshed: a refresh deletes them.
  - Expected: 47 host-shared tests with the host's digest and 17 of the input suite, 0 failures; nine stills written;
    the interaction's `PROBE` lines equal run 3 of T-038.
  - Check: `sim-27`: `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
    ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing
    PhaseGardenSceneTests/PhaseGardenInteractionTests PhaseGardenExperienceTests/PhaseGardenInputTests --result-name
    r03g2106-sim-27`.
  - Requirements: FR-001 … FR-012; SC-001 … SC-005, SC-008.
  - Depends on: T-042. — Verified 2026-12-27: `sim-27` failed one of 17 tests: it expected the fallback only after frame 0, but the host sets the drawing up when it is made. The expectation was corrected; `sim-27-r2` at 49f407450: 47 and 17 tests, 0 failures, nine stills, the four `PROBE` lines of the host equal.
- [X] T-R03G2106-044 (lead) Copy the nine stills, look at each, commit them.
  - Files: `docs/apps/phase-garden/stills-input/ios27/` (nine PNGs, `SHA256SUMS` by `shasum -a 256`).
  - Work: each selection still is looked at in full size **beside the unselected lit still of its level**
    (`docs/apps/phase-garden/stills-lit/ios27/`). pg-041 and pg-081 have three flowers, so the chosen one must be told
    from two others. Look for a piece of the chosen part that stayed dark: in R03-G19-06 only the picture showed that
    the rod had been left out.
  - Expected: nine stills at 0/255, sums ok, the earlier stills untouched. The chosen flower is found at once; its
    phase can still be counted; (corrected 2026-12-27: a chosen slot is not found by eye, research D15; the rows carry it); the scrub still shows the last tick. One
    sentence per picture goes into research.md. A dark piece is a finding for T-018 and T-021, not a remark. iOS 26.5
    is left to X-R03-G21.
  - Check: `stills-copy-equal`: `python3 scripts/compare_stills.py --a docs/apps/phase-garden/stills-input/ios27 --b
    <export>/docs/apps/phase-garden/stills-input/ios27 --ids pg-001-slot pg-001-flower pg-001-scrub pg-041-slot
    pg-041-flower pg-041-scrub pg-081-slot pg-081-flower pg-081-scrub --limit 0`.
  - Check: `lit-stills-unchanged`: `git diff --exit-code --stat <base> -- docs/apps/phase-garden/stills
    docs/apps/phase-garden/stills-lit`.
  - Requirements: FR-008, FR-012; SC-007, SC-008.
  - Depends on: T-043. — Verified 2026-12-27: `stills-copy-equal` 0/255 over 9; `lit-stills-unchanged` empty. Looked at beside the unselected stills: flower found by trail and rim, a slot is not found by eye (research D15), the scrub shows the last tick.

## Phase 9: Polish and close (lead)

- [X] T-R03G2106-045 (lead) Documented declarations and the contract's names.
  - Files: `contracts/interaction.md` and data-model.md of the spec directory, when a name differs.
  - Expected: 0 undocumented three times (the first row counts `///` of the game, the other two the shared names it
    uses); the growth over the 487 of T-001 is listed line by line, and every new name
    stands in the contract.
  - Check: `documented-decls`: `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/PhaseGarden
    --baseline .build/r03g2106-pg-api.txt --update`.
  - Check: `documented-api-pg-scene`: `python3 scripts/check_documented_api.py --sources
    Packages/ExperiencesRound03/PhaseGarden/Scene`.
  - Check: `documented-api-pg-experience`: `python3 scripts/check_documented_api.py --sources
    Packages/ExperiencesRound03/PhaseGarden/Experience`.
  - Requirements: FR-012; CLAUDE.md rule 13.
  - Depends on: T-043. — Verified 2026-12-27: `documented-decls` 606 public, 0 undocumented, 119 more than the 487 of T-001; every new name is in the contract after three members of the driving conformance were added; `documented-api-pg-scene` and `-experience` PASS.
- [ ] T-R03G2106-046 (lead) The mirror of CI group g, alone, after the last source change.
  - Files: `.github/workflows/ci.yml` only when the limit is passed.
  - Work: read the filter of Phase Garden's group again from `ci.yml` first: R03-G22-06 shares it, and a game may have
    moved. If it differs, plan.md and this argv are corrected before the run.
  - Expected: exit 0, about 363 … 393 s *(estimate)*. Past 432 s it is repeated once on an idle machine and the value
    written into `docs/automatedtesting.md`; past 459 s Phase Garden moves to the next free letter, before the next
    push, and both groups are measured. Tests are not cut to fit.
  - Check: `ci-mirror-g`: `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    'PhaseGarden|MoireObservatory'`.
  - Requirements: exit gates of spec.md.
  - Depends on: T-043.
- [ ] T-R03G2106-047 (lead) README and testing document.
  - Files: `README.md` (staged as a blob); `docs/automatedtesting.md`.
  - Work: the R03-G21 row and the date; suites, counts, the first simulator row, the pin rule, lessons.
  - Expected: only facts with a run-check; `git diff --cached` shows this gate's hunks only.
  - Check: `docs`: `python3 scripts/validate_docs.py`.
  - Requirements: CLAUDE.md rules 16 and 17.
  - Depends on: T-044, T-045, T-046.
- [ ] T-R03G2106-048 (lead) The script tests, then the steering check.
  - Files: none.
  - Work: the three script rows alone and one after the other. No build, run-check, tick or ledger write of any gate
    runs beside them.
  - Expected: exit 0 three times with their test counts; the steering check passes.
  - Check: `script-tests-a`: `python3 scripts/test_scripts.py -k '__main__.[A-L]*'`.
  - Check: `script-tests-b`: `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'`.
  - Check: `script-tests-c`: `python3 scripts/test_scripts.py -k 'tool_tests_*'`.
  - Check: `autocreator`: `python3 scripts/validate_autocreator.py`.
  - Requirements: exit gates of spec.md.
  - Depends on: T-047.
- [ ] T-R03G2106-049 (lead) No shared package was changed.
  - Files: none.
  - Work: also read `git show --name-only` of every commit of this gate since `<base>`: a commit without the gate's
    name would escape the row (K6). If a shared fault forces a change, this gate stops, the change gets its own
    VisualCore window with API baseline and reference regression, and plan.md says so.
  - Expected: exit 0 and no output; no path below `Packages/VisualCore`, `Packages/VisualCoreRendering`, `docs/api`,
    `External/projectm-ios` or `Vendor/angle`, no `project.yml`, registration, scheme or entitlement. It is run again
    as `-r2` when T-052 appended work.
  - Check: `vc-untouched`: `git log --exit-code --oneline --grep R03-G21-06 <base>..HEAD -- Packages/VisualCore
    Packages/VisualCoreRendering`.
  - Requirements: FR-012; constitution II-a; exit gates of spec.md.
  - Depends on: T-044, T-048.
- [ ] T-R03G2106-050 (lead) Read CI; do not wait for it.
  - Files: none.
  - Expected: the state as printed. While the pushed commit has no finished run the tick says "CI read deferred"
    (owner's ruling of 2026-12-26) and claims no green run. A real failure is fixed before the next gate.
  - Check: `ci-read`: `gh run list --workflow ci.yml --branch main --limit 3`.
  - Requirements: exit gates of spec.md.
  - Depends on: T-048.
- [ ] T-R03G2106-051 (lead) Reconcile the documents with the code and write the hand-over into this file.
  - Files: the spec directory; §Hand-over below.
  - Work: fill the table "Measured values" of quickstart.md from the logs. Deviations become dated amendments. The
    hand-over names gate by gate what plan §Risks lists: R03-G21-07, R03-G21-08, R03-G21-10, R03-G22-06, X-R03-G21 and
    the device campaign.
  - Expected: no `RECORD` is left in quickstart.md; §Hand-over holds measured facts and open points, no wish.
  - Check: `docs-r2` (row `docs` again): `python3 scripts/validate_docs.py`.
  - Requirements: FR-001 … FR-012.
  - Depends on: T-049, T-050.
- [ ] T-R03G2106-052 (lead) Converge until nothing is appended.
  - Files: `tasks.md` of the spec directory and what the appended tasks name.
  - Work: `/speckit-converge`, then `/speckit-implement` for what it appended, each through its skill, in rounds. A
    change in `PG/Scene` or `PG/SceneTests` repeats the pin run (`interaction-host-4` …); one in a file the simulator
    compiles refreshes the export and repeats `sim-build-27`, `sim-27-base` and the rows that hold it. Appended tasks
    take the next three-digit numbers.
  - Expected: a last round with nothing appended.
  - Check: none here.
  - Requirements: FR-001 … FR-012; SC-001 … SC-008.
  - Depends on: T-051.
- [ ] T-R03G2106-053 (lead) The close.
  - Files: `README.md` (as a blob); the ledger, through its script only.
  - Work: every row has an exit-0 record; no pin is "RECORD"; the last pin run is later than the last test edit.
    `planning_index.py build` first if the index is stale, then `catalog` last; `seal`, `record --result pass`, the
    README row with its date, the pre-push scan, push, and `migration_ledger.py next`.
  - Expected: the ledger shows R03-G21-06 pass and names the next gate.
  - Check: `catalog`: `python3 scripts/build_catalog.py --check`.
  - Requirements: FR-001 … FR-012; SC-001 … SC-008.
  - Depends on: T-003, T-052.

## Phase 10: Nearer than the first view

Added at implement, 2026-12-27.

Reason: a planning model finds steps with the camera nearer than the first view within one change of a fourth flash.
There every change becomes a cut, as in the sibling games. `BoundedOrbit.isNearerThanAuthored` comes from
T-R03G2306-012. This phase runs before the last run of T-052.

- [ ] T-R03G2106-054 (lead) `allowsSteps`, its host test and the near flash case.
  - Files: `Packages/ExperiencesRound03/PhaseGarden/Scene/PhaseGardenInteraction.swift`,
    `Packages/ExperiencesRound03/PhaseGarden/SceneTests/PhaseGardenPacingTests.swift`,
    `Packages/ExperiencesRound03/PhaseGarden/ExperienceTests/PhaseGardenPacingFlashTests.swift`.
  - Work: `allowsSteps` is false while the orbit is nearer than its authored distance. `nearCameraAllowsNoSteps` plays
    the caller: steps at first, turned, reset and farther; cuts 10 frames apart nearer. `nearCameraStaysCalm` draws the
    case of SC-R03G2106-006 near and with the camera coming nearer inside a step; a third series with forced steps is
    printed and not judged.
  - Expected: 10 host tests; 3 tests in `sim-27-near`, at most 3 flashes *(prediction)*. If the transition shows a
    fourth, the rule needs a longer rest after a step that ended near; the bound never grows.
  - Check: `near-host`: `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    PhaseGardenPacingTests`.
  - Check: `sim-build-27-near`: `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
    --scheme ExperiencesRound03-Package --destination sim-27.2 --action build-for-testing`.
  - Check: `sim-27-near`: `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
    --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing
    PhaseGardenExperienceTests/PhaseGardenPacingFlashTests --result-name r03g2106-sim-27-near`.
  - Requirements: FR-006, FR-007; SC-006.
  - Depends on: T-042, T-R03G2306-012.

## Dependencies and order

- **Free now:** T-001, T-002, T-003 (idle machine), T-001 → T-004; F: T-017 → T-018 → T-019; every draft.
- **Host layer:** T-004, T-008, T-019, T-033 (with them D's T-031 and C's T-032) → T-038 → T-039 (with T-034).
- **iOS layer and simulator:** T-014, T-030, T-036, T-037, T-039 → T-040 → T-041 (first row `sim-27-base`) → T-042 →
  T-043 → T-044.
- **Agent chains** (drafts, each in its own files):
  - A: T-008 after T-007; its call of `markSlot` compiles once T-019 is installed.
  - B: T-009 → T-012 → T-016 → T-025 → T-028 → T-033.
  - C: T-006 → T-011 → T-024 → T-027 → T-032.
  - D: T-005 → T-007 → T-010 → T-015 → T-023 → T-026 → T-031.
  - E: T-034 after T-009. F: T-017 → T-018. G: T-021 → T-022 → T-036.
  - H: T-013 → T-014, T-029 → T-030, T-035. I: T-020, T-037.
- **Close:** T-044, T-045, T-046 → T-047 → T-048 → T-049, T-050 → T-051 → T-052 → T-053. T-003 blocks only the close.
- **Stories:** US1 has no story before it. US2 needs US1's controller. US3 needs US2's tick; its highlight stands alone.
  US4 needs US3's readings. US5 needs US4's commands.

## Parallel groups

1. At once after T-002: D (T-005), F (T-017), H (T-013), I (T-037). As soon as D's frame stands: B (T-009), C (T-006).
2. As soon as their tests stand: A (T-008), F (T-018), I (T-020), then G (T-021), E (T-034). Nine agents in all, below
   the ten allowed.
3. US1 … US5: B and C write sources while D writes the tests of the same story one step ahead; G, H and I work beside
   them.
4. Alone, always: what §Conventions names. The lead runs these.

## Implementation strategy

- **First increment:** the highlight on the CPU (T-019), which needs no other gate.
- **MVP:** US1: pick a slot, press a wind, one edit, proven by the transcripts of T-010.
- **Increments:** US2 (scrub), US3 (readings, depth, camera, highlight), US4 (keys and VoiceOver), US5 (refusals and
  pacing), then the simulator pass and the stills. The gate closes only with all five stories.
- **Early proofs:** the petal and badge ratios (T-019), the command during a scrub (T-038), the unmoved recorded picture
  (T-041) and the flash count (T-042) come before anything that rests on them.

## Traceability

| Requirement | Tasks |
|---|---|
| FR-R03G2106-001 pure controller | T-002, T-005, T-009, T-010, T-012, T-015, T-026, T-028 … T-030, T-038, T-043, T-051 … T-053 |
| FR-R03G2106-002 depth pick | T-002, T-003, T-007 … T-009, T-022, T-023, T-029, T-038, T-043, T-051 … T-053 |
| FR-R03G2106-003 tap reads | T-002, T-010, T-012, T-023 … T-025, T-038, T-043, T-051 … T-053 |
| FR-R03G2106-004 button rows | T-002, T-010 … T-014, T-038, T-040, T-043, T-051 … T-053 |
| FR-R03G2106-005 time scrub | T-002, T-015, T-016, T-038, T-043, T-051 … T-053 |
| FR-R03G2106-006 calm pacing | T-002, T-003, T-006, T-034 … T-037, T-039, T-040, T-042, T-043, T-051 … T-053 |
| FR-R03G2106-007 camera | T-002, T-009, T-022, T-023, T-025, T-029, T-038, T-040, T-041, T-043, T-051 … T-053 |
| FR-R03G2106-008 highlight | T-002, T-003, T-005, T-006, T-013, T-014, T-017 … T-022, T-035, T-036, T-040, T-041, T-043, T-044, T-051 … T-053 |
| FR-R03G2106-009 keyboard | T-002, T-026 … T-030, T-038, T-040, T-043, T-051 … T-053 |
| FR-R03G2106-010 assistive elements | T-002, T-015, T-016, T-026 … T-030, T-038, T-040, T-043, T-051 … T-053 |
| FR-R03G2106-011 refusals and costs | T-002, T-015, T-026, T-028, T-031 … T-033, T-038, T-043, T-051 … T-053 |
| FR-R03G2106-012 replay and evidence | T-002, T-005, T-010, T-026, T-031, T-035, T-038, T-039, T-043 … T-045, T-049, T-051 … T-053 |

| Success criterion | Tasks |
|---|---|
| SC-R03G2106-001 touch transcripts | T-010, T-015, T-026, T-031, T-038, T-043, T-052, T-053 |
| SC-R03G2106-002 picking | T-003, T-007, T-023, T-038, T-043, T-052, T-053 |
| SC-R03G2106-003 button sizes | T-010, T-013, T-014, T-026, T-038, T-043, T-052, T-053 |
| SC-R03G2106-004 camera limits | T-015, T-022, T-023, T-029, T-038, T-043, T-052, T-053 |
| SC-R03G2106-005 parity and refusals | T-007, T-026, T-029, T-031, T-038, T-043, T-052, T-053 |
| SC-R03G2106-006 calm picture | T-003, T-034, T-035, T-037, T-039, T-042, T-052, T-053 |
| SC-R03G2106-007 highlight and base stills | T-003, T-017 … T-022, T-041, T-044, T-052, T-053 |
| SC-R03G2106-008 replay and stills | T-031, T-035, T-038, T-039, T-043, T-044, T-052, T-053 |

| Scenario | Test | Task |
|---|---|---|
| US1-1, 2 | `windPressSendsOneGust`, `witnessesEndSolved` | T-010 |
| US1-3 | `onlyWindsSendActions`, `pickingAgreesWithTheRayTest` | T-010, T-023 |
| US1-4 | `editKeepsTheShownTick` | T-010 |
| US2-1, 2 | `scrubFollowsTheFinger` | T-015 |
| US2-3 | `discardedScrubReturns`, `commandEndsTheTouch` | T-015 |
| US2-4 | `scrubWorksAfterTheEnd` | T-015 |
| US3-1 | `orbitedPetalHidesTheBead` | T-023 |
| US3-2 | `tapsSelectAndRead` | T-023 |
| US3-3 | `dragBesideTheFieldOrbits`, `cameraStaysWithinLimits` | T-023 |
| US3-4 | `emptyTapClears` | T-023 |
| US4-1 | `candidateMovesAreFree` | T-026 |
| US4-2, 3 | `accessibilityActionsFollowTheTable`, `elementsAndTheirActions` | T-026, T-029 |
| US4-4 | `keyTable`, `keyAndAccessibilityMatchTouch` | T-026 |
| US5-1, 2 | `refusalsAnswerAndKeepTheState` | T-031 |
| US5-3 | `fastestInputKeepsTheRules`, `fiveCasesStayCalmUnderReduceMotion` | T-034, T-037 |
| US5-4 | `fastestInputKeepsTheRules`, `fiveCasesStayCalm` | T-034, T-037 |
| US5-5 | `petalRatiosHold`, `gainFollowsIncreaseContrast`, `everyVisiblePieceRises` | T-017, T-005, T-020 |

| Edge case or counterexample | Test | Task |
|---|---|---|
| Tick and slot; counterexample 2 | `beadIsReachedByTheSlotBefore`, `rowContentOfEveryLevel` | T-023, T-010 |
| A wind that is already set; a locked slot | `refusalsAnswerAndKeepTheState` | T-031 |
| Two of three flowers bloom together | `readingsAgreeWithDescribe` | T-023 |
| A sync too late for the hold | `checkTexts` | T-031 |
| A command during a touch | `commandEndsTheTouch` | T-015 |
| An assistive action for an unknown element | `unknownElementChangesNothing` | T-015 |
| A press that never moves 10 points | `pressLengthDecides` | T-015 |
| A scrub let go at 0 steps | `scrubLetGoAtItsStart` | T-015 |
| Tap during a moving step | `touchDuringAStepHitsTheDrawnParts` | T-023 |
| Several slots within 22 points | `pickingAgreesWithTheRayTest` | T-023 |
| An edit during a step | `editDuringAStepIsNeverBlended` | T-034 |
| Reduce Motion switched during a step | `reduceMotionSwitchedMidStep`, `reduceMotionMidStepShowsTheEnd` | T-034, T-035 |
| Edits faster than the picture | `fastestInputKeepsTheRules` | T-034 |
| A new level | `newLevelIsACutOfTheSamePacer`, `cutToAnotherLevelChangesNothing`, `anotherLevelClears` | T-034, T-035, T-023 |
| Input with a picture or play of another level | `anotherLevelClears` | T-023 |
| A part that cannot be seen | `tapsSelectAndRead`, `everySlotAndWindByRowAndKey` | T-023, T-026 |
| An object outside the view | `objectOutsideTheViewHasNoElement` | T-029 |
| View resize or rotation during a gesture | `cameraStaysWithinLimits` | T-023 |
| The frame index goes backwards | `fallingFrameNumbersKeepTheRests` | T-034 |
| The lit drawing fell back to the flat one | `fallbackDrawsWithTheControllersCamera`, `fallbackAnswersCutsOnly`, `lengthZeroGivesOnlyCuts` | T-029, T-035, T-034 |
| Stale tick | `refusalsAnswerAndKeepTheState` | T-031 |
| A part whose codes failed (plan §Fail-closed) | `failedCodesOnlyBlock`, `uncodedDialDrawsNoHighlight` | T-007, T-035 |
| A refused drawing request (plan §Fail-closed) | `refusedCutKeepsPictureAndHighlight` | T-035 |
| Counterexample 1, the cycling slot | `windPressSendsOneGust`, `witnessesEndSolved` | T-010 |
| Counterexample 3, the frantic finger | `fastestInputKeepsTheRules`, `fiveCasesStayCalm`, `fiveCasesStayCalmUnderReduceMotion` | T-034, T-037 |
| The highlight that hides the phase | `petalRatiosHold` | T-017 |

| Run-check row of plan.md | Task |
|---|---|
| `baseline`, `documented-decls-before` | T-001 |
| `walk-model-start`, `walk-model-target`, `series-model-1`, `series-model-2`, `highlight-model`, `petals-model`, `ray-model` | T-003 |
| `host-build` | T-004 |
| `look-twin`, `look-pin-line`, `scene-pin-lines` | T-019 |
| `interaction-host-1`, `interaction-host-2`, `interaction-host-3` | T-038 |
| `pacing-host`, `host-scene-all` | T-039 |
| `type-check-scan`, `release-build`, `no-vc-copy` | T-040 |
| `sim-build-27`, `sim-27-base`, `sim-27-lit` | T-041 |
| `sim-27-pacing` | T-042 |
| `sim-27` | T-043 |
| `stills-copy-equal`, `lit-stills-unchanged` | T-044 |
| `documented-decls`, `documented-api-pg-scene`, `documented-api-pg-experience` | T-045 |
| `ci-mirror-g` | T-046 |
| `docs` | T-047 |
| `script-tests-a`, `script-tests-b`, `script-tests-c`, `autocreator` | T-048 |
| `vc-untouched` | T-049 |
| `near-host`, `sim-build-27-near`, `sim-27-near` | T-054 |
| `ci-read` | T-050 |
| `catalog` | T-053 |

## Hand-over

Written at T-051.
