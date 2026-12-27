# Tasks: R03-G16-09 — Color Vaults: Unit, integration, simulator and shader regression

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/regression.md](contracts/regression.md), [quickstart.md](quickstart.md),
[checklists/regression.md](checklists/regression.md) (40 of 40; its corrections F1 … F17 are in the documents)

**Date**: 2026-12-27

**Format**: `- [ ] T-R03G1609-NNN [P?] [USn?] (owner) title`, then Files, Work, Expected, Check, Requirements and
Depends on. `[P]` runs beside other owners' open tasks, because it writes other files. `T-0NN` is short for
`T-R03G1609-0NN`. **Free** means: may start now. **Waits** names the gate and the piece that must be in HEAD first.

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G16-09 --name <name> --timeout 540 --
  <argv>`; the script-test rows take `--timeout 900`. "Row n" is a row of plan.md §Checks; the argvs stand once, in
  §Run-check rows below. Relative paths only, no shell wrapper, pipe or redirection in an argv.
- **Reruns** take `-r2`, `-r3` … in the check name and in `--result-name`. A failed record stays.
- **Exit 0 is not enough** in rows 8, 9, 11, 13, 14, 16, 17, 18, 21 and 26: a filter that matches nothing also exits 0.
  The tick quotes the printed test count, or the file list in row 21.
- **Ticks:** only after `exit=0` was read in the record. The tick names date, checks and counts as printed. An agent's
  report is no evidence. `scripts/tick_task.py` commits the whole tree, so ticks are written by hand into the commit of
  their step. No tick, run-check or ledger write while script tests of any gate run.
- **Simulator:** iOS 27.2 only, and only through `<export>`. The exception is the reference regression, whose own steps
  include iOS 26.5. No device. Before each simulator row the lead reads `<export>/.export-head`, compares it with the
  commit that the row is meant to prove, and runs `pgrep -fl xcodebuild`.
- **`<export>`** is a `git archive` copy of a commit outside the documents folder with the ANGLE frameworks put in.
  **`<clone>`** is a clone outside that folder. **`<export-head>`** is the commit in `.export-head` of the check run.
- **`<base>`** (955e48710) is noted in T-002, after R03-G17-06's adoption in Color Vaults and its repair commit, and
  before the first commit of this gate that touches `Packages`.
- **Switches** are exported in the shell of the named row and unset right after it; they never stand in an argv:

| Switch | Set in | Unset in |
|---|---|---|
| `TEST_RUNNER_VC_WRITE_GOLDENS=1` | the write run (T-031) | every recorded row |
| `TEST_RUNNER_VC_WRITE_STILLS=<export>/docs/apps/color-vaults/stills-golden/ios27` | the write run and row 14 | all others |
| `TEST_RUNNER_COLOR_VAULTS_MEMORY_ISOLATED=1` | row 17 | all others |

- **RECORD rule:** the 15 shader pins start as `RECORD`; both fixtures start empty; counts marked RECORD are written
  from the first exit-0 run. Host figures come from the model of data-model.md and are proven by two agreeing runs of
  row 8 (T-028, the second as `-r2`) before anything is pinned from the simulator. A difference is explained in
  research.md before an expected value changes. Simulator pins come from the write run and are confirmed by a second run
  of a fresh build (row 14).
- **Commits:** explicit paths, no trailers, R03-G16-09 in every subject (row 21 finds them by it).
  `python3 scripts/prepush_scan.py` runs after every commit and its result is read before every push. The API baseline
  goes in the same push as the new public declarations.
- **First iOS compile before the push:** the iOS test files compile empty on macOS. A commit that changes them is pushed
  only after a simulator build of exactly that commit exited 0. A push takes every local commit with it.
- **No source edit** while a run compiles the working tree; no host test beside a simulator run.
- **Rules for every file:** Swift 6; one public declaration per line with `///` (range, cost, determinism); plain
  `catch` around typed throws; loops instead of nested literals in tests; no clock, random source, absolute path or
  e-mail- or UUID-shaped literal. iOS suites stand in `#if os(iOS)`; the new ones are Swift Testing,
  `@Suite(.serialized) @MainActor`, and call no XCTest helper that asserts (research D5). No assertion on elapsed time.
- **Paths:** `VC` = `Packages/VisualCore/Sources`, `VCT` = `Packages/VisualCore/Tests/VisualCoreTestSupportTests`, `P` =
  `Packages/ExperiencesRound03`, `CV` = `P/ColorVaults`, `PW` = `P/PolarWaveglass`.

### Ownership (one writer per file)

| Owner | Files | Tasks |
|---|---|---|
| A | `VC/VisualCoreTestSupport/PuzzleSessionScript.swift`, `VC/VisualCoreTestSupport/PuzzleMemoryCore.swift`, `VCT/PuzzleSessionStaleTests.swift`, `VCT/PuzzleMemoryCoreTests.swift` | T-003 … T-006 |
| B | `PW/ExperienceTests/PolarWaveglassSessionTests.swift`, `PW/ExperienceTests/PolarWaveglassMemoryTests.swift` | T-008, T-009 |
| C | `CV/Core/ColorVaultsRegression.swift`, `CV/CoreTests/ColorVaultsRegressionTests.swift` | T-013, T-014 |
| D | `CV/Scene/ColorVaultsGolden.swift`, `CV/SceneTests/ColorVaultsGoldenTests.swift` | T-015 … T-017, T-022 |
| E | `CV/ExperienceTests/ColorVaultsGoldenFrameTests.swift` | T-018 |
| F | `CV/ExperienceTests/ColorVaultsLookParityTests.swift`, `CV/ExperienceTests/ColorVaultsHighlightParityTests.swift` (comment, line 17) | T-023, T-024 |
| G | `CV/ExperienceTests/ColorVaultsSessionTests.swift` | T-020, T-021 |
| H | `CV/ExperienceTests/ColorVaultsMemoryTests.swift` | T-025 |
| I | `scripts/color_vaults_regression.py`; the script class as a separate file | T-026, T-027 |
| Lead | every shared file: `P/Package.swift`, `docs/api/visualcore-public-api.txt`, `Packages/VisualCore/README.md`, `docs/apps/polar-waveglass/package-manifest.json`, both files of `CV/ExperienceTests/Fixtures/`, `docs/apps/color-vaults/stills-golden/ios27/`, `scripts/test_scripts.py`, `README.md`, `docs/automatedtesting.md`, planning index, catalog, this spec directory; every pin value | the rest |

Agents draft in scratch copies and hand each file over. They do not build in the repository, run its tests, commit,
push or tick. After the install a file is the lead's.

### Fixtures and seeds

`CV/Core/Resources/ColorVaultsCurriculum.json` (read only; digest
`933083ea729d12b33b6a0353efe9b30479f7d4c5d5dffe13f7ce35da78a03498`), `CV/SceneTests/Fixtures/save-fixtures.json`, core
seed 0, beats 0 and 120. The tests of the lifts use literal inputs and the tally game of VisualCoreTestSupportTests. No
level is a placeholder.

### Corrections of the tasks step (accepted by the lead)

Corrected at tasks, 2026-12-27; spec.md, plan.md and research.md hold them too.

| Id | Correction | Where |
|---|---|---|
| K1 | the reference regression runs right after the adoption, so the VisualCore window closes before the simulator pass | T-012 |
| K2 | the commits of the lifts and the adoption are pushed only after a simulator build and `pw-27` | T-011, T-012 |
| K3 | three builds with three names: `-lift`, `-draft` and the plain name for the check run | T-011, T-030, T-032 |
| K4 | rows 20, 21 and 25 judge this gate's own commits; row 20 no longer names VisualCoreRendering | T-036, T-040 |
| K5 | `<base>` follows the adoption in Color Vaults and the repair commit of R03-G17-06 | T-002 |
| K6 | README and testing document come before `docs` | T-038 |
| K7 | `sim-build-27` has no `--result-name` | rows 12a, 12b, 12 |

### Amended at analyze, 2026-12-27

Findings A1 … A17 of the independent review; spec.md lists them. Tasks changed: T-002, T-005, T-007, T-013, T-014,
T-015, T-018, T-023 … T-026, T-031, T-036, T-043. No task was added or removed.

## Phase 1: Setup (lead)

- [X] T-R03G1609-001 (lead) Copy check and briefs. **Free.**
  - Files: none in the repository; briefs outside it.
  - Work: read again that every shared name of contracts/regression.md is declared where it says, that
    `PuzzleSessionScript.staleProblems` and `PuzzleMemoryCore` do not exist, and that none of the new files of plan.md
    §Files exists. Start agents A … I with their files, tasks and contract sections.
  - Expected: nothing is missing; a changed signature is corrected in the contract first.
  - Check: none (read only).
  - Requirements: FR-R03G1609-012.
  - Depends on: nothing. — Verified 2026-12-27: neither lift and none of the new files exists; drafting started, one writer per file.
- [X] T-R03G1609-002 (lead) Note `<base>` and take the two baseline rows. **Waits** only for a working tree
  without uncommitted edits of another gate in the paths below (A8; on 2026-12-27 R03-G24-04 has its VisualCore change
  there). The four tasks of R03-G17-06 it waited for are ticked and in HEAD: the adoption and VisualCore commit
  (T-R03G1706-009 and -010: L2 … L5 in `ColorVaultsPicking.swift`, `ColorVaultsInputMap.swift` and one test), its
  reference rows (-011) and its repair commit (-020). The ledger record of R03-G17-06 is not needed.
  - Files: this file (the hash of `<base>`).
  - Work: no other gate has an uncommitted edit in `CV`, `PW`, `P/Package.swift`, `Packages/VisualCore` or
    `Packages/VisualCoreRendering`, because the runs compile the working tree. The VisualCore window is not needed here;
    T-007 claims it.
  - Expected: exit 0; the number of API lines is noted (6,686 at e16220b3d); the test count at `<base>` is RECORD (371
    tests in 28 suites today, 372 expected with the one test of T-R03G1706-009).
  - Check: `api-before` (row 1), `cv-before` (row 2).
  - Requirements: FR-R03G1609-012; SC-R03G1609-007.
  - Depends on: T-001. — Verified 2026-12-27: `<base>` is 955e48710; `api-before` exit 0, 6,696 lines; `cv-before-r2` exit 0, 372 tests in 28 suites (`cv-before` was started with the unexpanded path `P` and did not run).

## Phase 2: Foundational — the two lifts, one VisualCore change of their own

**Purpose**: O3 and research D8, D9. It blocks the install of the session and memory suites, not their drafts.

- [X] T-R03G1609-003 [P] (A) Tests of the check after a stale action, before the source. **Free.**
  - Files: `VCT/PuzzleSessionStaleTests.swift` (new, 3 tests).
  - Work: (1) the cue delivered once and the text unchanged give `[]`; (2) no cue, two cues or another cue give exactly
    "`<name>`: the refusal's cue was not delivered: `<cues>`"; (3) another text gives exactly "`<name>`: the stale tick
    shows no text", and both faults give both texts in this order.
  - Expected: byte-equal texts, literal inputs; the file does not compile without T-004.
  - Check: `vc-host` (row 3, at T-007).
  - Requirements: FR-R03G1609-012.
  - Depends on: T-001. — Verified 2026-12-27: 3 tests; without the source they do not compile.
- [X] T-R03G1609-004 [P] (A) `PuzzleSessionScript.staleProblems`. **Free.**
  - Files: `VC/VisualCoreTestSupport/PuzzleSessionScript.swift` (an extension member; nothing else changes).
  - Work: signature of contracts/regression.md §7; the cue is a parameter; body of
    `PolarWaveglassSessionTests.swift:413`.
  - Expected: T-003 passes.
  - Check: `vc-host` (row 3), `documented-api` (row 4), at T-007.
  - Requirements: FR-R03G1609-012.
  - Depends on: T-003. — Verified 2026-12-27: installed; `vc-host` 242 tests in 29 suites.
- [X] T-R03G1609-005 [P] (A) Tests of the prepared core, before the source. **Free.**
  - Files: `VCT/PuzzleMemoryCoreTests.swift` (new, 3 tests on `TallyCore` of `VCT/TallyPuzzle.swift` and on a
    `TieredTallyCore` over `TallyGame` declared in this file, with four tiers and a stored tier).
  - Work: (1) the right level at tier 2 of `TieredTallyCore` records nothing and gives a core at tier 2 (`TallyCore` has
    one tier and no setter, so a forgotten `setQualityTier` would pass on it; A6); (2) another expected level records
    exactly "cycle `<n>`: opened `<id>`"; (3) a `qualityTier` closure that answers another tier records exactly "cycle
    `<n>`: tier `<t>`".
  - Expected: the records are compared as whole lists.
  - Check: `vc-host` (row 3, at T-007).
  - Requirements: FR-R03G1609-012.
  - Depends on: T-001. — Verified 2026-12-27: 3 tests; an `open` without `setQualityTier` fails all three (draft run).
- [X] T-R03G1609-006 [P] (A) `PuzzleMemoryCore.open`. **Free.**
  - Files: `VC/VisualCoreTestSupport/PuzzleMemoryCore.swift` (new).
  - Work: signature of contracts/regression.md §7: `prepare(seed:)`, `setQualityTier`, the two checks through `record`.
  - Expected: T-005 passes.
  - Check: `vc-host` (row 3), `documented-api` (row 4), at T-007.
  - Requirements: FR-R03G1609-012.
  - Depends on: T-005. — Verified 2026-12-27: installed; `vc-host` exit 0.
- [X] T-R03G1609-007 (lead) Install the lifts; baseline and README row; own commit. **Waits** for the VisualCore
  window: no other gate has a VisualCore change open (on 2026-12-27 R03-G24-04 has its window W1 open). The
  lead claims it here.
  - Files: the four of A; `docs/api/visualcore-public-api.txt`; `Packages/VisualCore/README.md` (one row, both callers).
  - Work: rows 3, 4 and 5; the diff of the baseline is read line by line. When another gate changed VisualCore after
    T-002, row 1 is taken again first as `api-before-r2`.
  - Expected: exit 0 with 6 new tests in row 3; only the lines of `staleProblems` and `PuzzleMemoryCore` are added.
    The commit holds these six files and nothing of a game. Not pushed yet.
  - Check: `vc-host` (row 3), `documented-api` (row 4), `api-update` (row 5).
  - Requirements: FR-R03G1609-012; SC-R03G1609-007.
  - Depends on: T-002, T-004, T-006. — Verified 2026-12-27: claimed the VisualCore window; `vc-host` 242 tests in 29 suites, 6 new; `documented-api` exit 0; `api-update` 6,699 lines, exactly the three new declarations added.
- [X] T-R03G1609-008 [P] (B) Polar Waveglass's session calls the first lift. **Free** to draft.
  - Files: `PW/ExperienceTests/PolarWaveglassSessionTests.swift`.
  - Work: the body of `staleProblems` (line 413) becomes one call of `PuzzleSessionScript.staleProblems` with the name
    `stale` and the cue `none`. No test name, `#expect` text, probe line, checkpoint or fixture changes.
  - Expected: the diff shows this body only; the call site stays.
  - Check: `pw-27` (row 13, at T-011).
  - Requirements: FR-R03G1609-012.
  - Depends on: T-001 (signature from the contract). — Verified 2026-12-27: `sim-build-27-lift` and `pw-27` exit 0.
- [X] T-R03G1609-009 [P] (B) Polar Waveglass's memory suite calls the second lift. **Free** to draft.
  - Files: `PW/ExperienceTests/PolarWaveglassMemoryTests.swift`.
  - Work: the body of `prepare(cycle:tier:)` (line 66) becomes one call of `PuzzleMemoryCore.open` with `pw-001`, seed 0
    and `Issue.record`.
  - Expected: the diff shows this body only.
  - Check: `pw-27` (row 13, at T-011).
  - Requirements: FR-R03G1609-012.
  - Depends on: T-001 (signature from the contract). — Verified 2026-12-27: the same two rows.
- [X] T-R03G1609-010 (lead) Install the adoption and write its manifest; commit.
  - Files: the two of B; `docs/apps/polar-waveglass/package-manifest.json` (by its tool).
  - Work: a host build compiles these files empty, so nothing is claimed from it.
  - Expected: the manifest's diff changes exactly the two test hashes; curriculum digest and 19 shader pins stay. Not
    pushed yet.
  - Check: `pw-manifest-write` (row 6), `pw-manifest` (row 7).
  - Requirements: FR-R03G1609-012.
  - Depends on: T-007, T-008, T-009. — Verified 2026-12-27: the manifest changes two test hashes only; `pw-manifest` 84 files, 19 shader pins.
- [X] T-R03G1609-011 (lead) Prove the adoption on iOS 27.2 from an export of the commit of T-010.
  - Files: none.
  - Work: export, ANGLE frameworks, build, then the two suites with all three switches unset.
  - Expected: the build exits 0; 2 tests; the pinned transcript is unchanged; no fixture in the export changed.
  - Check: `sim-build-27-lift` (row 12a), `pw-27` (row 13).
  - Requirements: FR-R03G1609-012; SC-R03G1609-007.
  - Depends on: T-010. — Verified 2026-12-27: `sim-build-27-lift` exit 0; `pw-27` 2 tests in 2 suites, transcript unchanged.
- [X] T-R03G1609-012 (lead) The reference regression in two chunks; push; the window closes.
  - Files: none.
  - Work: row 24 runs from `<clone>` at the commit of T-010. Then the pre-push scan is read, the two commits are
    pushed, and the next gate may open its VisualCore change.
  - Expected: all seven steps exit 0.
  - Check: `reference-1` (row 23), `reference-2-x` (row 24).
  - Requirements: FR-R03G1609-012; SC-R03G1609-007.
  - Depends on: T-011. — Verified 2026-12-27: `reference-1` 3 of 3, `reference-2-x` 4 of 4; the window is closed. The push follows the scan of this commit.

**Checkpoint**: two lifts, two callers, proven; no VisualCore change of this gate is open.

## Phase 3: US1 — Every vault stays solvable and a fault is named (P1) — MVP

**Goal**: 100 vaults replayed and solved again; ten alterations named. **Independent test**: the host suites, no
simulator.

- [X] T-R03G1609-013 [P] [US1] (C) Tests of the checker, before the source. **Free.**
  - Files: `CV/CoreTests/ColorVaultsRegressionTests.swift` (new, 13 tests).
  - Work: five bands of 20 levels without a failure (one test, five arguments); `digestIsPinned` (equal to
    `ColorVaultsCurriculumTests.pinnedDigest` and to the loaded digest); parts and item names; 751 turns over 100
    levels; an untouched pair; then the alterations 1 … 7 and 10 on `RegressionExpect.pair` (the file declares
    `extension ColorVaultsCurriculum: RegressionCurriculum {}`, without `@retroactive`; A12), each with its exact list
    from data-model.md §3, quoted: — Verified 2026-12-27: `cv-regression` and `cv-regression-r2`: 19 tests in 2 suites.

    | # | Kind | Entry | Change | Expected parts (model) |
    |---|---|---|---|---|
    | 1 | dropped turn | cv-001 | `turns` without its last (3 → 2); `moveCount` stays 3 | `moves`, `witness` |
    | 2 | reversed half-ring route | cv-061 | each of the six `g1 +1` → `g1 −1` | `moves` |
    | 3 | budget below the moves | cv-037 | `level.budget` 9 → 4; 5 turns | `budget`, `witness` |
    | 4 | changed move count | cv-001 | `moveCount` 3 → 4 | `fewest`, `witness` |
    | 5 | second solving setting | cv-029 | `level.targets[2]` 1 → −1 (no target) | `fewest`, `moves`, `target`, `unique` |
    | 6 | changed target | cv-001 | `target` [0, 3] → [0, 4] | `target`, `witness` |
    | 7 | changed catalog digest | pair of cv-001 | one hex digit of the expected digest flipped | `catalog digest` |
    | 10 | changed contrast (extra) | cv-001 | `contrast` → nil | `target` |

    Row 2 also on gate 1 of cv-081 and cv-100, with the control "only one of the six turns reversed gives `moves`,
    `witness`"; row 3 with the control "budget 5 gives no failure".
  - Expected: "The expected list is exact: these parts, this level, nothing for the neighbour." No search at test time.
  - Check: `cv-regression` (row 8, at T-028).
  - Requirements: FR-R03G1609-001, FR-R03G1609-002, FR-R03G1609-003; SC-R03G1609-001, SC-R03G1609-002.
  - Depends on: T-001.
- [X] T-R03G1609-014 [P] [US1] (C) The checker. **Free.**
  - Files: `CV/Core/ColorVaultsRegression.swift` (new).
  - Work: contracts/regression.md §1 on `RegressionCheck`; the stored witness through the existing
    `ColorVaultsCurriculum.witness(_:)`; its actions are split as the contract says: all but the last are the moves, the
    last is the check, never both (A4); "A thrown, undecided or unsolvable solve is `fewest`, never a pass."; `moves`,
    `unique` and the solver's half of `target` only when the solve gives a witness; a contrast difference is `target`.
  - Expected: T-013 passes; no renderer or UIKit import.
  - Check: `cv-regression` (row 8), `cv-api` (row 10), at T-028.
  - Requirements: FR-R03G1609-001, FR-R03G1609-002.
  - Depends on: T-013. — Verified 2026-12-27: `cv-regression` and `cv-regression-r2`: 19 tests in 2 suites.
- [X] T-R03G1609-015 [P] [US1] (D) The two save alterations. **Free.**
  - Files: `CV/SceneTests/ColorVaultsGoldenTests.swift` (new; 2 of its 6 tests).
  - Work, by the shared `PuzzleSaveAlteration` on the state `solved`:
    - row 8, "bit 0 of the byte after the first quote" (`insideFirstKey: true`): refusal `r03-g16.save.damaged`; and
      `ColorVaultsExperienceCore.restore(payload:seed:)` of the same bytes throws a refusal with this code (A5);
    - row 9, `solved`, cv-021, "the last turn reversed" (`alteringLast`): refusal `r03-g16.save.badSolution`.
  - Expected: exactly these refusals; the positions that the shared body repeats are accepted.
  - Check: `cv-regression` (row 8, at T-028).
  - Requirements: FR-R03G1609-003; SC-R03G1609-002.
  - Depends on: T-001. — Verified 2026-12-27: `cv-regression` and `cv-regression-r2`: 19 tests in 2 suites.

**Checkpoint**: with T-028 the story is complete on the host.

## Phase 4: US2 — The picture is pinned, frame by frame and program by program (P1)

**Goal**: 22 frames and 15 shader texts with pins. **Independent test**: one simulator suite.

- [X] T-R03G1609-016 [P] [US2] (D) Test of the frame list, before the source. **Free.**
  - Files: `CV/SceneTests/ColorVaultsGoldenTests.swift` (1 more test).
  - Work: `GoldenFrameSet.problems` is empty for the 21 `solvedFrames`; `startFrame` is `start`, cv-081, tier 0, beat 0,
    1,024 px; `frames` is `solvedFrames` then `startFrame`, 22 different keys, in the order of data-model.md §4.
  - Expected: a missing, swapped or renamed key fails with its name.
  - Check: `cv-regression` (row 8, at T-028).
  - Requirements: FR-R03G1609-004; SC-R03G1609-003.
  - Depends on: T-015 (same file). — Verified 2026-12-27: `cv-regression` and `cv-regression-r2`: 19 tests in 2 suites.
- [X] T-R03G1609-017 [P] [US2] (D) The frame list. **Free.**
  - Files: `CV/Scene/ColorVaultsGolden.swift` (new).
  - Work: contracts/regression.md §2: levels cv-001, 021, 041, 061 and 081 at tiers 0 … 3, the hero cv-100 at tier 0,
    256 px each; the frame `start`.
  - Expected: T-016 passes.
  - Check: `cv-regression` (row 8), `cv-api` (row 10), at T-028.
  - Requirements: FR-R03G1609-004.
  - Depends on: T-016. — Verified 2026-12-27: `cv-regression` and `cv-regression-r2`: 19 tests in 2 suites.
- [X] T-R03G1609-018 [P] [US2] (E) The golden frame suite. **Free** to draft.
  - Files: `CV/ExperienceTests/ColorVaultsGoldenFrameTests.swift` (new, 4 tests, 15 pins as `RECORD`).
  - Work: `goldenManifestNamesEveryFrame`, `goldenFramesMatchTheirPins`, `shaderSourcesMatchTheirPins` and
    `goldenAlterationsAreNamed`, by contracts/regression.md §3.
    - Frames: lit, no glow, beat 0, marks and highlight off, the framing camera; `start` at the start setting, all
      others at the stored target. A replaced drawing holds 0 parts.
    - Texts: "Each text is expanded by the throwing `ColorVaultsShaders.expanded(_:named:)`, equals the text the drawing
      compiles, and holds neither `#include` nor `#error`; otherwise its pin name is reported and nothing is written for
      it."
    - `pins` has one entry on each line, in the order and with the names of data-model.md §5.
    - Alterations: the shared body with `recordTask` "T-R03G1609-031" and the additional level cv-099 (A3). Then own
      expectations (A2): a renamed key gives exactly its missing and its extra key; one digit changed in
      `color-vaults-targets.frag`, compared over all 15 texts with in-memory pins, gives exactly one problem, and it
      names this program.
  - Expected: with the empty manifest and `RECORD` the suite fails by key and program name and prints
    `PROBE shader-digest <name> <sha256>`. No call of `ColorVaultsLitStillTests.finish` or `.coded`.
  - Check: `golden-27` (row 14, at T-033).
  - Requirements: FR-R03G1609-005, FR-R03G1609-006, FR-R03G1609-011; SC-R03G1609-003.
  - Depends on: T-017 (names from the contract). — Verified 2026-12-27: `golden-27-r2` exit 0, 4 tests; at the write run it failed by key and program name.
- [X] T-R03G1609-019 [P] [US2] (lead) Resource line and empty fixtures. **Free** to draft.
  - Files: `P/Package.swift` (target `ColorVaultsExperienceTests`: `resources: [.copy("Fixtures")]` with the comment of
    plan.md §Files); `CV/ExperienceTests/Fixtures/golden-frames.json`;
    `CV/ExperienceTests/Fixtures/session-transcript.json`.
  - Work: first content `{"frames": {}, "schema": 1}` and `{"checkpoints": [], "schema": 1}`, LF.
  - Expected: the diff of `Package.swift` touches this target only. Manifest and fixtures go into one commit, because
    SwiftPM refuses a resource path that does not exist.
  - Check: `ci-mirror-f` (row 11, at T-037); the compile at T-029.
  - Requirements: FR-R03G1609-005, FR-R03G1609-009.
  - Depends on: T-001. — Verified 2026-12-27: the package builds; the diff touches the one target.

**Checkpoint**: with T-031 and T-033 the frames and texts are pinned and confirmed.

## Phase 5: US4 — One whole play session (P1)

**Goal**: 12 checkpoints through the real input view, core, panel, drawing and save. **Independent test**: one simulator
suite.

- [X] T-R03G1609-020 [P] [US4] (G) The session host. **Free** to draft.
  - Files: `CV/ExperienceTests/ColorVaultsSessionTests.swift` (new; `ColorVaultsSessionHost`).
  - Work: contracts/regression.md §5: view 390 × 844, panel 390 × 240, frame 128 × 128, tier 0, beat 0, seed 0, digest
    domain `r03-g16.color-vaults`. `SceneOutputLog<String>` for the announcements. "An id that is not of this form goes
    out as gate −1, which the engine refuses." The host sends no guide record and does not call
    `ColorVaultsInteraction.accepted`.
  - Expected: conforms to `PuzzleSessionHosting` and `PuzzleSessionTestHosting`; one render host per half, destroyed
    before the restore and at the end with `#expect(host.destroyCountingLeaks() == 0)`.
  - Check: `session-27` (row 16, at T-034).
  - Requirements: FR-R03G1609-009.
  - Depends on: T-001. — Verified 2026-12-27: `session-27` exit 0; a wrong expected leak count failed at its line.
- [X] T-R03G1609-021 [P] [US4] (G) The session test. **Free** to draft.
  - Files: `CV/ExperienceTests/ColorVaultsSessionTests.swift` (1 test, `sessionMatchesThePinnedTranscript`).
  - Work: the 12 checkpoints `fresh`, `tutorial`, `stale`, `drag`, `voiceover`, `check`, `undo`, `solve`, `save`,
    `restore`, `watch-start` and `watch-end`, each with the input and the states of data-model.md §7. Step 3 through
    `staleAndLocked` with the lifted `staleProblems` and the cue `none`; steps 9 … 12 through `saveRestoreWatch`.
    Besides the transcript, plain expectations hold the states, so that a write run cannot pin a wrong session: — Verified 2026-12-27: `session-27` exit 0, 12 checkpoints.

    | Checkpoint | After (step, moves, outcome) |
    |---|---|
    | `stale` | 0, 0, open; "digest and save unchanged after each" of the two refusals |
    | `drag`, `voiceover` | 11, 1, open; then 0, 2, open |
    | `check` | "0, 2, failed: chamber 1 astray, wall 0-1 clashes" |
    | `undo` | 11, 1, open |
    | `solve` | 3, 3, solved; "cv-001 kept with 4 actions; level 2 open" |
    | `watch-start`, `watch-end` | "Step 0 of 4"; "Step 4 of 4" at step 3, checked before the watch stops |

  - Expected: refusals `r03-g16.staleTick` (no sound, text or change) and `r03-g16.locked` (text shown and announced);
    the failure sentence is the panel's: "Chamber 1 shows hue 3 (triangle, one mark), wants hue 6 (square, one mark).
    The outer vault and chamber 1 also clash."
  - Check: `session-27` (row 16, at T-034).
  - Requirements: FR-R03G1609-009, FR-R03G1609-011; SC-R03G1609-005.
  - Depends on: T-020; T-004 for the signature.

**Checkpoint**: with T-031 and T-034 the transcript is pinned and confirmed.

## Phase 6: US3 — GPU and CPU agree on every tier (P2)

**Goal**: 46 grids for 44 pairs; the tier is presentation only. **Independent test**: the parity suite; two host tests.

- [X] T-R03G1609-022 [P] [US3] (D) The tier is presentation only. **Free.**
  - Files: `CV/SceneTests/ColorVaultsGoldenTests.swift` (the last 3 of its 6 tests).
  - Work: the core's number of tiers equals the number of looks, 4; `TierChecks` on the state `mid-cv-081`; the witness
    of cv-001 played at tiers 0 … 3 gives one digest and one save.
  - Expected: a tier inside digest or save fails with its number.
  - Check: `cv-regression` (row 8, at T-028).
  - Requirements: FR-R03G1609-008.
  - Depends on: T-017 (same agent and file). — Verified 2026-12-27: `cv-regression` and `cv-regression-r2`: 19 tests in 2 suites.
- [X] T-R03G1609-023 [P] [US3] (F) The two new parity tests, before the change. **Free.**
  - Files: `CV/ExperienceTests/ColorVaultsLookParityTests.swift` (XCTest, edited in place).
  - Work: `testClassTierGridsMatchTheTwin` (33 grids, 64 × 64 cells, bound 2/255) and
    `testEveryClassAndTierPairIsCovered`: "the test counts the new grids (33), their pairs (33, none at tier 0) and all
    names (each once), and compares the set of all pairs with the 44." The first test also expects 33 compared grids
    and that the expected tables of `tube`, `floorLit` and `tileOpen` differ between tiers 1 and 2 and between tiers 2
    and 3: with an ignored tier the shader and the twin stay equal, and every grid would pass (A1).
  - Expected: a missing pair is named; the tests do not compile without T-024.
  - Check: `golden-27` (row 14, at T-033).
  - Requirements: FR-R03G1609-007; SC-R03G1609-004.
  - Depends on: T-001. — Verified 2026-12-27: `golden-27-r2`: 33 new grids, all 44 pairs.
- [X] T-R03G1609-024 [P] [US3] (F) Tiers in the parity cases. **Free.**
  - Files: `CV/ExperienceTests/ColorVaultsLookParityTests.swift`;
    `CV/ExperienceTests/ColorVaultsHighlightParityTests.swift` (header comment only).
  - Work: contracts/regression.md §4: `ParityCase.tier` (0 for every earlier grid), `atTier`, `pairSlot`, the 11
    representatives of data-model.md §6 (`tube` from `tube-b120`), `classTierCases()` by `ParityGrid.tierCases`;
    `compareSurfaceGrids` takes the look of each case's tier from one table and expects `look.tier` to be that tier. In
    the highlight suite line 17, "The text itself is not pinned (R03-G17-05 changes `cv_pool`)", becomes "The text
    itself is pinned by ColorVaultsGoldenFrameTests (R03-G16-09)" (A9).
  - Expected: "No existing case, name, count or test changes."; 6 tests become 8.
  - Check: `golden-27` (row 14, at T-033).
  - Requirements: FR-R03G1609-007; SC-R03G1609-004.
  - Depends on: T-023. — Verified 2026-12-27: `golden-27-r2`: 8 tests.

## Phase 7: US5 — Nothing left behind, and one command (P2)

**Goal**: 12 clean cycles; one local command with one summary. **Independent test**: the memory suite alone; the script
class without a process.

- [X] T-R03G1609-025 [P] [US5] (H) The memory suite. **Free** to draft.
  - Files: `CV/ExperienceTests/ColorVaultsMemoryTests.swift` (new, 1 test).
  - Work: contracts/regression.md §6 on `PuzzleMemoryCycles.run`, its core from the lifted `PuzzleMemoryCore.open`:
    "Cycles 1 … 12 at tiers 0, 1, 2, 3, 0, … (three cycles per tier); two drawings (lit, geometry); 3 frames, the
    warning, 1 frame, close; 128 × 128." The `prepare` closure ignores the shared tier and uses `tier(cycle:)`.
    The lit drawing takes the look of `core.qualityTier` and is expected to have that tier and no fallback (A10).
  - Expected: "After each warning and each close: 0 GPU parts and no leaked object." "Bound 16 × 1,048,576 bytes from
    cycle 1, only with `COLOR_VAULTS_MEMORY_ISOLATED=1`." No second test of the picture after the warning (research D7).
  - Check: `memory-27` (row 17, at T-034).
  - Requirements: FR-R03G1609-010; SC-R03G1609-006.
  - Depends on: T-001; T-006 for the signature. — Verified 2026-12-27: `memory-27-r2` exit 0 with the isolated switch.
- [X] T-R03G1609-026 [P] [US5] (I) The script class, before the script. **Free.**
  - Files: a separate file with the class `ColorVaultsRegressionTests(GameRegressionScriptCase, unittest.TestCase)`,
    handed to the lead for `scripts/test_scripts.py`.
  - Work: `TOOL`, `NAME`, `MODULE`, `HOST_FAILING` "digestIsPinned" and `SUITES` by plan.md §Tests, in the order of the
    settings; no `PRESENTER`, no `EXPERIENCE`; seven `test_…` methods of its own, one for each `check_…` body of the
    shared class (plan, `--only` and `--skip-simulator`, all parts pass, failing part named, missing runtime, missing
    stills folder, time limit). The shared class has no test method: a class with constants alone runs nothing (A7).
  - Expected: 7 tests; no process is started; the class name falls into group `[A-L]`.
  - Check: `script-tests-1` (row 26, at T-039).
  - Requirements: FR-R03G1609-011.
  - Depends on: T-001. — Verified 2026-12-27: the script class runs 7 tests; the dry run prints five parts.
- [X] T-R03G1609-027 [P] [US5] (I) The local command. **Free.**
  - Files: `scripts/color_vaults_regression.py` (new).
  - Work: contracts/regression.md §8: settings only, the parts host, sim27, sim26, memory and stills given explicitly;
    the eight suite names; the docstring says that iOS 26.5 is not claimed before X-R03-G16.
  - Expected: `--dry-run` prints five parts and starts nothing; `--only package` is refused.
  - Check: `local-command` (row 22, at T-037).
  - Requirements: FR-R03G1609-011.
  - Depends on: T-026. — Verified 2026-12-27: the script class runs 7 tests; the dry run prints five parts.

## Phase 8: Install, pin and prove (lead)

- [X] T-R03G1609-028 (lead) Install the host part; commit.
  - Files: those of C, D and I; `scripts/test_scripts.py` (the class of T-026).
  - Work: rows 8, 9 and 10. Before row 9 the lead removes the Color Vaults build folders below `.build-typecheck`, so
    that its objects are compiled again. Quickstart step 2 is done once in a scratch copy: with a budget of 5 in place
    of 4 the budget test must fail. Building and running in a scratch copy is free before `<base>`; the install is not.
  - Expected: 19 tests in 2 suites; 100 levels without a failure, 751 turns, 10 alterations with exactly their parts; no
    slow expression in a Color Vaults file; 0 undocumented declarations.
  - Check: `cv-regression` (row 8) and `cv-regression-r2`, `type-scan-cv` (row 9), `cv-api` (row 10).
  - Requirements: FR-R03G1609-001 … FR-R03G1609-004, FR-R03G1609-008; SC-R03G1609-001, SC-R03G1609-002.
  - Depends on: T-002, T-014, T-022, T-027. It does not wait for T-007. — Verified 2026-12-27: `cv-regression` twice 19 tests; `type-scan-cv` compiled 74 objects without a slow Color Vaults expression; `cv-api` 617 declarations, 0 undocumented; with a budget of 5 the budget test fails (draft copy).
- [X] T-R03G1609-029 (lead) Install the iOS part with resource line and empty fixtures; commit, **not pushed**.
  - Files: those of E, F, G, H; the three of T-019.
  - Work: a host build proves that the package resolves; it compiles the iOS files empty.
  - Expected: one commit with exactly these files.
  - Check: none here; the compile is row 12b.
  - Requirements: FR-R03G1609-005 … FR-R03G1609-007, FR-R03G1609-009, FR-R03G1609-010.
  - Depends on: T-012, T-018, T-019, T-021, T-024, T-025, T-028. — Verified 2026-12-27: one commit with the five suites, the resource line and two empty fixtures (07f0cd9a3).
- [X] T-R03G1609-030 (lead) First iOS compile from an export of the commit of T-029; then push.
  - Files: none.
  - Expected: exit 0. A fix is committed, exported and built again before the push.
  - Check: `sim-build-27-draft` (row 12b).
  - Requirements: SC-R03G1609-007.
  - Depends on: T-029. — Verified 2026-12-27: `sim-build-27-draft` exit 0 on the export of 07f0cd9a3, no error line.
- [X] T-R03G1609-031 (lead) The write run; copy back; look at the pictures; commit.
  - Files: both files of `CV/ExperienceTests/Fixtures/`; the 15 values in `ColorVaultsGoldenFrameTests.swift`;
    `docs/apps/color-vaults/stills-golden/ios27/` (22 PNG files, `SHA256SUMS`).
  - Work:
    1. In the export only, the leak line of the session suite gets one wrong expected value, and row 16's argv runs
       once with `--result-name r03g1609-leak-27`, without run-check and with every switch unset. The suite fails in any
       case, because the transcript is still empty; so the log must hold an issue at that very line (research D5, A14).
       The line is put back, and the export's file is compared with the commit.
    2. With the pin switch and the still switch set, the argv of row 14 plus
       `ColorVaultsExperienceTests/ColorVaultsSessionTests` and `--result-name r03g1609-write-27` runs once. It fails on
       purpose, is started without run-check and is no evidence. Both switches are unset.
    3. Two JSON files, 22 PNG files and the 15 `PROBE shader-digest` values are copied back; `SHA256SUMS` is written.
    4. The transcript is read against data-model.md §7 and the pictures against spec §Acceptance by GL stills, `start`
       first: dark floor, dim beacons, a red warning.
  - Expected: "Exactly 22 keys, sorted, LF."; 12 checkpoints in order; no `RECORD` left; no text with an expansion
    fault; no path, date or device name in a fixture; PNG files below 3 MB together. No other failure than the announced
    ones.
  - Check: none here; proven by T-032 … T-035.
  - Requirements: FR-R03G1609-004 … FR-R03G1609-006, FR-R03G1609-009, FR-R03G1609-011.
  - Depends on: T-030. — Verified 2026-12-27: 22 pictures looked at, 15 text pins, 12 checkpoints; details in research.md.
- [X] T-R03G1609-032 (lead) Fresh export of the commit of T-031, its still folder removed, one build.
  - Files: none.
  - Expected: `.export-head` is that commit and is noted as `<export-head>`; exit 0; all three switches unset.
  - Check: `sim-build-27` (row 12).
  - Requirements: SC-R03G1609-003, SC-R03G1609-007.
  - Depends on: T-031. — Verified 2026-12-27: `sim-build-27` exit 0 on the export of b3fb810a6.
- [X] T-R03G1609-033 [US2] [US3] (lead) Frames, texts and parity against their pins; the stills drawn again.
  - Files: none.
  - Work: only the still switch is set for row 14, and it is unset right after. Then row 15.
  - Expected: 4 and 8 tests; 22 frames, 15 texts, 46 grids for 44 pairs within 2/255; worst 0/255 over 22 stills and
    `SHA256SUMS: ok` for the committed folder.
  - Check: `golden-27` (row 14), `golden-copy-equal-27` (row 15).
  - Requirements: FR-R03G1609-004 … FR-R03G1609-007, FR-R03G1609-011; SC-R03G1609-003, SC-R03G1609-004.
  - Depends on: T-032. — Verified 2026-12-27: `golden-27-r2` exit 0 with only the still switch set, the export folder removed first: 22 frames, 15 texts, 46 grids. `golden-copy-equal-27-r2` 0/255 over 22 freshly drawn stills. The first `golden-27` ran without the switch, so `golden-copy-equal-27` had compared the committed copy with itself; both are kept, not counted.
- [X] T-R03G1609-034 [US4] [US5] (lead) Session and memory, each in a run of its own.
  - Files: none.
  - Work: row 16 with every switch unset; row 17 with the isolated switch only.
  - Expected: 1 test and 12 checkpoints; 1 test, 12 `PROBE memory` lines, every reading of cycles 2 … 12 within 16 MB of
    cycle 1, 0 GPU parts.
  - Check: `session-27` (row 16), `memory-27` (row 17).
  - Requirements: FR-R03G1609-009 … FR-R03G1609-011; SC-R03G1609-005, SC-R03G1609-006.
  - Depends on: T-033. — Verified 2026-12-27: `session-27` 1 test; `memory-27-r2` with the isolated switch, 12 readings of about 32.0 MB. The first `memory-27` lacked the switch and is not counted.
- [X] T-R03G1609-035 (lead) Every Color Vaults suite on iOS 27.2, all switches unset.
  - Files: none.
  - Work: near 540 s it is split into `suites-27-a` (Core and Scene) and `suites-27-b` (experience).
  - Expected: 0 failures; the count is RECORD and is quoted. `testLifecycleRedrawsTheFirstFrame` is among the passed
    tests: it is the evidence for US5 scenario 2.
  - Check: `suites-27` (row 18).
  - Requirements: FR-R03G1609-010, FR-R03G1609-012; SC-R03G1609-003, SC-R03G1609-007.
  - Depends on: T-034. — Verified 2026-12-27: `suites-27` exit 0: 170 + 11 + 221 Swift Testing tests and 48 XCTests, 0 failures; `testLifecycleRedrawsTheFirstFrame` passed.
- [X] T-R03G1609-036 (lead) What did not change.
  - Files: none.
  - Work: rows 19, 20, 20b and 21 at once. Row 21 lists own commits only; a commit of another gate that names R03-G16-09
    in its text is told apart by its subject and quoted. A foreign change in the paths of rows 19, 20 or 20b is a
    finding.
  - Expected: earlier stills, drawing sources, levels and existing Core and Scene files are unchanged; row 21 lists
    exactly `PuzzleSessionScript.swift`, `PuzzleMemoryCore.swift`, their two test files and the README for this gate's
    commits, and nothing in VisualCoreRendering.
  - Check: `earlier-stills` (row 19), `game-unchanged` (row 20), `core-scene-unchanged` (row 20b), `vc-lift-only` (row
    21).
  - Requirements: FR-R03G1609-012; SC-R03G1609-007.
  - Depends on: T-031. — Verified 2026-12-27: `earlier-stills`, `game-unchanged` and `core-scene-unchanged` without output; `vc-lift-only` lists 24e9e6895 with exactly the five files.
- [X] T-R03G1609-037 (lead) The mirror of CI group f and the local command, alone, after the last source change.
  - Files: none.
  - Expected: 19 tests and 2 suites more than row 2, below 432 s (read from the log, not asserted); the command ends
    with `color-vaults-regression: PASS` and has one line for host and none for parts that were not asked for.
  - Check: `ci-mirror-f` (row 11), `local-command` (row 22).
  - Requirements: FR-R03G1609-011, FR-R03G1609-012; SC-R03G1609-001, SC-R03G1609-002, SC-R03G1609-007.
  - Depends on: T-035. — Verified 2026-12-27: ci-mirror-f exit 0, 391 tests in 30 suites (372 and 28 in row 2), 101.7 s; local-command exit 0, "color-vaults-regression host: PASS" and "color-vaults-regression: PASS", no other line

## Phase 9: Polish and close (lead)

- [ ] T-R03G1609-038 (lead) README and testing document.
  - Files: `README.md`, `docs/automatedtesting.md`.
  - Work: suites, counts and times as the logs print them; the row of R03-G16 and the date; the lessons (a pin source
    that can fail, stills drawn again before a comparison, the still switch in one row only). `README.md` is staged as a
    blob of HEAD's text plus this gate's hunk, then a plain `git commit`, because the working tree may hold another
    gate's hunk.
  - Expected: only facts with a run-check; no iOS 26.5 or device result.
  - Check: `docs` (row 29).
  - Requirements: SC-R03G1609-007.
  - Depends on: T-036, T-037.
- [ ] T-R03G1609-039 (lead) The script tests, then the steering check.
  - Files: none.
  - Work: rows 26 … 28 one after the other, alone: no build, run-check, tick or ledger write of any gate beside them.
  - Expected: exit 0; 7 more tests in row 26; the steering check passes.
  - Check: `script-tests-1` (row 26), `script-tests-2` (row 27), `script-tests-3` (row 28), `steering` (row 30).
  - Requirements: FR-R03G1609-011; SC-R03G1609-007.
  - Depends on: T-038.
- [ ] T-R03G1609-040 (lead) The API baseline once more; read CI and do not wait for it.
  - Files: none.
  - Expected: exit 0; the lines that row 5 added are still there; lines of a later gate are quoted. The CI state is
    stated as printed; while the pushed commit has no finished run the tick says "CI read deferred" and claims no green
    run.
  - Check: `api` (row 25), `ci-read` (row 31).
  - Requirements: FR-R03G1609-012; SC-R03G1609-007.
  - Depends on: T-039.
- [ ] T-R03G1609-041 (lead) Reconcile the documents with the code; write the hand-over into this file.
  - Files: this spec directory.
  - Work: model figures become measured ones; deviations become dated notes. The hand-over follows plan.md §Risks and
    hand-overs: R03-G16-10, X-R03-G16, R03-G17-09, the later clean-up (seven games for the first lift, five for the
    second), and SC-008 for the device campaign as text only.
  - Expected: each line names its gate; `docs-r2` exits 0.
  - Check: `docs-r2` (row 29 again).
  - Requirements: FR-R03G1609-012; SC-R03G1609-008.
  - Depends on: T-040.
- [ ] T-R03G1609-042 (lead) Converge until nothing is appended.
  - Files: `tasks.md` and what the appended tasks name.
  - Work: `/speckit-converge`, then `/speckit-implement` for what it appended, each through its skill, in rounds. An
    edit in a file that the simulator compiles repeats T-032 … T-035 from a new export.
  - Expected: a last round with nothing appended.
  - Check: the rows that the appended tasks name.
  - Requirements: FR-R03G1609-001 … FR-R03G1609-012; SC-R03G1609-001 … SC-R03G1609-007.
  - Depends on: T-041.
- [ ] T-R03G1609-043 (lead) Nothing shared changed since the check run.
  - Files: none.
  - Work: beside the row the lead reads `git diff <export-head> -- P/Package.swift` for the Color Vaults targets; the
    row leaves that file out, because every gate of the round edits it (A15).
  - Expected: no output. Otherwise rows 12 to 18 run again from a new export (`-r2`), and this row with the new
    `<export-head>`.
  - Check: `since-export` (row 31b).
  - Requirements: FR-R03G1609-012; SC-R03G1609-003, SC-R03G1609-007.
  - Depends on: T-042.
- [ ] T-R03G1609-044 (lead) The close.
  - Files: `README.md` (as a blob); planning index and catalog by their tools; the ledger through its script only.
  - Work: every row has an exit-0 record or a written ruling; no pin is `RECORD`; no argv holds an absolute path of the
    repository or a device. `planning_index.py build` if the spec directory needs it, then row 32 last; `seal`, `record
    --result pass`, the README row, the pre-push scan read, push, and `migration_ledger.py next`.
  - Expected: the ledger shows R03-G16-09 pass and names the next gate.
  - Check: `catalog` (row 32).
  - Requirements: FR-R03G1609-001 … FR-R03G1609-012; SC-R03G1609-001 … SC-R03G1609-007.
  - Depends on: T-043.
- [ ] T-R03G1609-045 [device] Frame time and memory at each tier on D1 → D2 → D3, only after ImplementationLock-100 and
  `python3 scripts/migration_ledger.py guard-device`. Not part of this gate's record. D3 is never updated from iPadOS
  26.5.
  - Files: none here; the evidence belongs to the device campaign.
  - Check: a row of the device campaign.
  - Requirements: SC-R03G1609-008.
  - Depends on: ImplementationLock-100.

There are no owner tasks.

## Dependencies and order

- **Free now:** T-001; then all drafts at once: T-003 … T-006, T-008, T-009, T-013 … T-027. The host drafts may be built
  and run in a scratch copy.
- **R03-G17-06** (adoption in Color Vaults, repair commit, reference rows): met on 2026-12-27; nothing waits for its
  ledger record. T-002 and T-028 need a tree without uncommitted edits of another gate, not the VisualCore window: a
  committed change of another gate whose reference regression still runs does not hold them up (A8).
- **Waits for the VisualCore window:** T-007 … T-012, and through T-012 the install of the iOS suites (T-029). No other
  gate has a VisualCore change open between them.
- Lifts: T-002 → T-007 → T-010 → T-011 → T-012.
- Host part: T-002 → T-028; it can be installed while the window is open, but not while a run compiles the tree.
- Simulator part: T-012 and T-028 → T-029 → T-030 → T-031 → T-032 → T-033 → T-034 → T-035 → T-037. T-036 needs T-031.
- Close: T-038 → … → T-044, one after the other.
- **Stories:** US1 needs none of the others. US2 and US3 share the golden host suite's file (agent D) and row 14. US4
  and US5 need the lifts for their install.

## Parallel examples

1. After T-001 one message starts nine agents: A (T-003 … T-006), B (T-008, T-009), C (T-013, T-014), D (T-015, T-016,
   T-017, T-022), E (T-018), F (T-023, T-024), G (T-020, T-021), H (T-025), I (T-026, T-027). No two share a file.
2. The lead drafts T-019 meanwhile and takes T-002 as soon as the tree allows it.
3. Alone, always: every host build and test, every simulator row, every script-test row, the reference regression.

## Implementation strategy

- **MVP:** Phase 3 with T-028: 100 vaults checked on the host and in CI, faults named.
- **Increments:** the lifts close their window first; then frames, session, parity and memory are installed together,
  written once and checked from a fresh export.
- A failed row stops the chain at its task. Nothing is pinned to make a row pass.

## Traceability

| Requirement | Tasks |
|---|---|
| FR-R03G1609-001 | T-013, T-014, T-028 |
| FR-R03G1609-002 | T-013, T-014, T-028 |
| FR-R03G1609-003 | T-013, T-015, T-028 |
| FR-R03G1609-004 | T-016, T-017, T-028, T-031, T-033 |
| FR-R03G1609-005 | T-018, T-019, T-029, T-031, T-033 |
| FR-R03G1609-006 | T-018, T-029, T-031, T-033 |
| FR-R03G1609-007 | T-023, T-024, T-029, T-033 |
| FR-R03G1609-008 | T-022, T-028 |
| FR-R03G1609-009 | T-019 … T-021, T-029, T-031, T-034 |
| FR-R03G1609-010 | T-025, T-029, T-034, T-035 |
| FR-R03G1609-011 | T-018, T-021, T-026, T-027, T-031, T-033, T-034, T-037, T-039 |
| FR-R03G1609-012 | T-001 … T-012, T-035 … T-037, T-040, T-041, T-043 |

T-042 and T-044 hold every requirement and are left out.

| Success criterion | Tasks | Proof |
|---|---|---|
| SC-R03G1609-001 | T-013, T-028, T-037 | rows 8, 11 |
| SC-R03G1609-002 | T-013, T-015, T-028, T-037 | rows 8, 11 |
| SC-R03G1609-003 | T-016, T-018, T-032, T-033, T-035, T-043 | rows 14, 15, 18 |
| SC-R03G1609-004 | T-023, T-024, T-033 | row 14 |
| SC-R03G1609-005 | T-021, T-034 | row 16 |
| SC-R03G1609-006 | T-025, T-034 | row 17 |
| SC-R03G1609-007 | T-002, T-007, T-011, T-012, T-030, T-032, T-035 … T-040, T-043 | rows 11, 18, 19; the rest of the pass |
| SC-R03G1609-008 {device} | T-041 (text), T-045 | the device campaign |

| Acceptance scenario | Test or row | Tasks |
|---|---|---|
| US1-1 committed catalog | the five bands, 751 turns | T-013, T-028 |
| US1-2 budget of cv-037 | alteration 3 with its control | T-013, T-028 |
| US1-3 reversed route of cv-061 | alteration 2 with its control | T-013, T-028 |
| US1-4 changed expected digest | alteration 7 | T-013, T-028 |
| US2-1 22 frames equal their pins | `goldenFramesMatchTheirPins` | T-018, T-033 |
| US2-2 changed program text | `goldenAlterationsAreNamed`, `shaderSourcesMatchTheirPins` | T-018, T-033 |
| US2-3 the frame `start` | the lead looks at `golden-start.png` | T-031 |
| US2-4 missing, additional or renamed key | `goldenManifestNamesEveryFrame`, `goldenAlterationsAreNamed` | T-018, T-033 |
| US3-1 classes at every tier | `testClassTierGridsMatchTheTwin`, `testSurfaceGridsMatchTheTwin` | T-024, T-033 |
| US3-2 coverage of the pairs | `testEveryClassAndTierPairIsCovered` | T-023, T-033 |
| US3-3 equal digests and saves | the witness of cv-001 at each tier | T-022, T-028 |
| US4-1 stale turn, locked level | checkpoint `stale` | T-021, T-034 |
| US4-2 drag, VoiceOver, early check | checkpoints `drag`, `voiceover`, `check` | T-021, T-034 |
| US4-3 restart and solve | checkpoint `solve` | T-021, T-034 |
| US4-4 save, restore, watch | checkpoints `save` … `watch-end` | T-021, T-034 |
| US5-1 twelve cycles | `twelveCyclesReleaseTheDrawingsAndKeepTheFootprintBounded` | T-025, T-034 |
| US5-2 the picture after a warning | `testLifecycleRedrawsTheFirstFrame` (existing) and the cycles | T-034, T-035 |
| US5-3 a failing part is named | script class, failing part | T-026, T-039 |
| US5-4 NOT RUN | script class, missing runtime and missing stills folder | T-026, T-039 |

| Edge case (spec order) | Held by | Tasks |
|---|---|---|
| dark target of cv-081 | golden frames `cv-081-t0` … `-t3`, `start`; alteration 2 on cv-081 | T-013, T-018 |
| gate at half a ring | alteration 2 | T-013 |
| undo after a failed check | checkpoint `undo`: the sentence is gone | T-021 |
| two sources of the check sentence | checkpoint `check` holds the panel's; hand-over to R03-G16-10 | T-021, T-041 |
| shared code changes after the check run | `since-export` | T-043 |
| the still switch stays exported | unset after row 14; every switch read before a row | T-033 … T-035 |
| an include that no longer expands | `shaderSourcesMatchTheirPins`, also in a write run | T-018, T-031 |
| a pinned gate's adjustable element | existing input suite, in `suites-27` | T-035 |
| the memory suite in the full pass | bound only with the isolated switch | T-025, T-035 |
| last bits in an optimised build | debug builds only; no Release row pins a frame | T-032, T-033 |

## Run-check rows

The same as plan.md §Checks. `P`, `S` = `ExperiencesRound03-Package`, `E` =
`ColorVaultsExperienceTests` and `X` =
`python3 <export>/scripts/xcodebuild_package.py --package P --scheme S --destination sim-27.2` are written out in the
recorded argv. `\|` in a cell is `|` inside one argument.

| Row | Name | Task | argv |
|---|---|---|---|
| 1 | `api-before` | T-002 | `python3 scripts/check_public_api.py` |
| 2 | `cv-before` | T-002 | `timeout 540 swift test --package-path P --filter ColorVaults` |
| 3 | `vc-host` | T-007 | `timeout 540 swift test --package-path Packages/VisualCore --filter VisualCoreTestSupportTests` |
| 4 | `documented-api` | T-007 | `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources` |
| 5 | `api-update` | T-007 | `python3 scripts/check_public_api.py --update` |
| 6 | `pw-manifest-write` | T-010 | `python3 scripts/check_package_manifest.py --experience r03-g09.polar-waveglass --write` |
| 7 | `pw-manifest` | T-010 | `python3 scripts/check_package_manifest.py --experience r03-g09.polar-waveglass` |
| 8 | `cv-regression` | T-028 | `timeout 540 swift test --package-path P --filter 'ColorVaults(Regression\|Golden)Tests'` |
| 9 | `type-scan-cv` | T-028 | `timeout 540 swift build --package-path P --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` |
| 10 | `cv-api` | T-028 | `python3 scripts/check_public_api.py --packages P/ColorVaults --baseline .build/r03g1609-cv-api.txt --update` |
| 11 | `ci-mirror-f` | T-037 | `timeout 540 swift test --package-path P --filter ColorVaults` (alone) |
| 12a | `sim-build-27-lift` | T-011 | `X --action build-for-testing` |
| 12b | `sim-build-27-draft` | T-030 | `X --action build-for-testing` |
| 12 | `sim-build-27` | T-032 | `X --action build-for-testing` |
| 13 | `pw-27` | T-011 | `X --action test --only-testing PolarWaveglassExperienceTests/PolarWaveglassSessionTests PolarWaveglassExperienceTests/PolarWaveglassMemoryTests --result-name r03g1609-pw-27` |
| 14 | `golden-27` | T-033 | `X --action test --only-testing E/ColorVaultsGoldenFrameTests E/ColorVaultsLookParityTests --result-name r03g1609-golden-27` |
| 15 | `golden-copy-equal-27` | T-033 | `python3 scripts/compare_stills.py --a docs/apps/color-vaults/stills-golden/ios27 --b <export>/docs/apps/color-vaults/stills-golden/ios27 --limit 0` |
| 16 | `session-27` | T-034 | `X --action test --only-testing E/ColorVaultsSessionTests --result-name r03g1609-session-27` |
| 17 | `memory-27` | T-034 | `X --action test --only-testing E/ColorVaultsMemoryTests --result-name r03g1609-memory-27` |
| 18 | `suites-27` | T-035 | `X --action test --only-testing ColorVaultsCoreTests ColorVaultsSceneTests E --result-name r03g1609-suites-27` |
| 19 | `earlier-stills` | T-036 | `git diff --exit-code --stat <base> -- docs/apps/color-vaults/stills docs/apps/color-vaults/stills-lit docs/apps/color-vaults/stills-input docs/apps/color-vaults/stills-guide docs/apps/color-vaults/stills-persistence` |
| 20 | `game-unchanged` | T-036 | `git diff --exit-code --stat <base> -- P/ColorVaults/Experience P/ColorVaults/Core/Resources External` |
| 20b | `core-scene-unchanged` | T-036 | `git diff --exit-code --stat --diff-filter=a <base> -- P/ColorVaults/Core P/ColorVaults/Scene` |
| 21 | `vc-lift-only` | T-036 | `git log --name-only --oneline --grep=R03-G16-09 <base>..HEAD -- Packages/VisualCore Packages/VisualCoreRendering` |
| 22 | `local-command` | T-037 | `python3 scripts/color_vaults_regression.py --only host` |
| 23 | `reference-1` | T-012 | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` |
| 24 | `reference-2-x` | T-012 | `python3 <clone>/scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` |
| 25 | `api` | T-040 | `python3 scripts/check_public_api.py` |
| 26 | `script-tests-1` | T-039 | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` (alone) |
| 27 | `script-tests-2` | T-039 | `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'` (alone) |
| 28 | `script-tests-3` | T-039 | `python3 scripts/test_scripts.py -k 'tool_tests_*'` (alone) |
| 29 | `docs` | T-038 | `python3 scripts/validate_docs.py` |
| 30 | `steering` | T-039 | `python3 scripts/validate_autocreator.py` |
| 31 | `ci-read` | T-040 | `gh run list --workflow ci.yml --branch main --limit 3` |
| 31b | `since-export` | T-043 | `git diff --exit-code --stat --diff-filter=a <export-head> -- Packages/VisualCore/Sources Packages/VisualCore/Package.swift Packages/VisualCoreRendering/Sources Packages/VisualCoreRendering/Package.swift P/ColorVaults` |
| 32 | `catalog` | T-044 | `python3 scripts/build_catalog.py --check` (last) |

Planned repeats: `cv-regression-r2` (row 8) at T-028 and `docs-r2` (row 29) at T-041.
