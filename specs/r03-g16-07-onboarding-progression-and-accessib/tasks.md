# Tasks: R03-G16-07 — Color Vaults: Onboarding, progression and accessibility

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/core.md](contracts/core.md), [contracts/scene.md](contracts/scene.md),
[contracts/experience.md](contracts/experience.md), [quickstart.md](quickstart.md),
[checklists/guide.md](checklists/guide.md) (fixes F1 … F17). The clarify answers Q1 … Q5 and the plan's rulings
R1 … R8 are written in place in those documents.

**Status**: draft of 2026-12-26. Nothing here is built. The points P1 … P17 at the end were ruled by the lead on
2026-12-26 as recommended; the tasks and, since the analyze step, the other documents follow them.

**Format**: `- [ ] T-R03G1607-NNN [P?] [USn?] (owner) description`. `[P]` marks a task that writes other files than
every task of another agent running beside it; two tasks of one agent are never parallel. `[USn]` names the user story
of spec.md. The owner is the lead or one agent A … D.

**No device and no owner tasks.** VoiceOver, Switch Control, the largest Dynamic Type sizes, legibility at arm's length,
the feel of the tutorial and every system accessibility audit belong to the device campaign after
ImplementationLock-100 (`guard-device`; D3 is never updated from iPadOS 26.5). No argv here names a physical
destination, and no simulator figure is a device figure.

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G16-07 --name <name> [--timeout <s>] --
  <argv>`. "Row n" is a row of plan.md §Run-checks; each task writes the argv of its rows out.
  - Argument lists only: no shell wrapper, pipe or inline script. Relative paths only. A new name for every run.
  - An argv that starts with `timeout 540` needs no option. Every other check takes `--timeout 540` before the `--`,
    except the three script-test runs (`--timeout 900`).
  - A `|`, `(`, `[` or `*` belongs to one argument and is quoted for the shell; the quotes are not part of the argument.
  - Reruns take the next free `-rN`; pin reruns take `progress-host-4` and up. A failed record stays.
  - The write switch lives in the shell environment of one run (row 26), never in an argv.
- **Ticks:** a box is ticked only after `exit=0` was read in the run-check record. The tick names the date, the checks
  and every count as the log prints it. An agent's report is never evidence. No tick, run-check or ledger write happens
  while script tests run, in this or another gate.
- **Expected test counts:** a filter that matches nothing exits 0, so a run counts only when its log names the suites
  and numbers: progress 7, tutorial 7, feedback 10, clues 12, first view 4, guide 11. The iOS classes of this game are
  XCTest classes ("Executed n tests"); the host suites are Swift Testing suites ("Test run with n tests"). A log that
  holds both kinds is read for both lines.
- **`<base>`** is the commit that records R03-G16-06. The levelled floor pool of R03-G17-05 is already below it
  (`ed4933388`). T-R03G1607-001 writes the real hash into its tick; the argvs below keep the placeholder.
- **`<export>`** is this gate's own `git archive` export (`vc-export-g1607`), outside ~/Documents, written as a relative
  path from the repository root. Another gate's folder is never removed. The real path stands only in the attested argv.
- **Paths:** `CV` is `Packages/ExperiencesRound03/ColorVaults`. Argvs are given in full.
- **Runtimes:** iOS 27.2 only (`sim-27.2`), built once from the export. The iOS 26.5 pass, its six stills and the
  comparison within 2/255 are carried to X-R03-G16.
- **Order:** tests are drafted from the contracts and the model, never from an implementation, before or beside the code
  they prove. A Swift target compiles only as a whole, so the drafts of all stories are installed together, target by
  target: Core (T-R03G1607-028), Scene (T-R03G1607-030), Experience (T-R03G1607-031). Each story's tests are named in
  its phase and are read there.
- In tables, dependency lines and point texts `T-0NN` is short for `T-R03G1607-0NN`.

### Ownership (one writer per file)

| Owner | Files | Tasks |
|---|---|---|
| Lead | `Packages/ExperiencesRound03/Package.swift`; `CV/Scene/VaultShading.swift`; `CV/Scene/ColorVaultsInputMap.swift`; the digests in `CV/CoreTests/Fixtures/progress-fixtures.json` once installed; `docs/apps/color-vaults/stills-guide/ios27/`; `.github/workflows/ci.yml` (only past 459 s); `README.md`, `docs/automatedtesting.md`; this spec directory | T-001 … T-004, T-018, T-019, T-028 … T-044 |
| Agent A | `CV/Core/ColorVaultsProgress.swift`, `CV/Core/ColorVaultsTutorial.swift`, `CV/Core/ColorVaultsTutorial+Text.swift`, `CV/Core/ColorVaultsFeedback.swift`, `CV/Scene/ColorVaultsClues.swift` | T-005, T-007, T-013, T-015, T-017, T-024 |
| Agent B | `CV/CoreTests/ColorVaultsTutorialTests.swift`, `CV/CoreTests/ColorVaultsProgressTests.swift`, `CV/CoreTests/ColorVaultsFeedbackTests.swift`, `CV/CoreTests/Fixtures/progress-fixtures.json` | T-006, T-008, T-009, T-012, T-014 |
| Agent C | `CV/Experience/ColorVaultsShaders.swift`, `CV/Experience/ColorVaultsLitDrawing.swift`, `CV/Experience/ColorVaultsGuideViews.swift` | T-010, T-020, T-021, T-026 |
| Agent D | `CV/SceneTests/ColorVaultsCluesTests.swift`, `CV/SceneTests/ColorVaultsFirstViewTests.swift`, `CV/ExperienceTests/ColorVaultsGuideTests.swift` | T-011, T-016, T-022, T-023, T-025, T-027 |

- The plan's owner column names the same four agents (P2). No agent writes both a source file and its test.
- Agents draft in scratch copies, hand each file over separately, and never build, run tests, commit, push or tick.
  After the install the file is the lead's.
- **R03-G16-06 is open in the same game** (its tasks T-R03G1606-041 script tests, -042 CI read, -044 converge and -045
  close). Until it is recorded this gate installs nothing; the drafts go ahead.
  - Files built or edited there that this gate may touch: `CV/Scene/ColorVaultsInputMap.swift` (the room `hint:` only),
    `CV/Scene/VaultShading.swift` (the `clueCoverage` additions only), `CV/Experience/ColorVaultsShaders.swift` and
    `CV/Experience/ColorVaultsLitDrawing.swift` (the clue classes and the celebration factor only), and the Color Vaults
    targets of `Packages/ExperiencesRound03/Package.swift`. If its converge changes one of them, the draft is based
    again on the new text before the install.
  - Its pins stay unchanged: the interaction digest (`ColorVaultsInteractionTests.swift` line 48), the look digest
    (`ColorVaultsLookTests.swift` line 82), the five scene digests (`ColorVaultsSceneTests.swift` lines 202 … 206), the
    nine digests of `ColorVaultsInputTests.inputStillDigests` and every stored still.
- Never edited here: every existing file under `CV/Core/`; `CV/Scene/ColorVaultsInteraction.swift`,
  `ColorVaultsPicking.swift`, `ColorVaultsLook.swift`, `ColorVaultsScene.swift`, `ColorVaultsSceneCompiler.swift` and
  `VaultPartCodes.swift`; `CV/Experience/ColorVaultsInputView.swift` and `ColorVaultsGeometryDrawing.swift`; every
  existing test and fixture file of the game; the folders `stills`, `stills-lit` and `stills-input` under
  `docs/apps/color-vaults/`; everything in `Packages/VisualCore`, `Packages/VisualCoreRendering` and `docs/api`.
- **No shared API change.** Other gates may land shared lifts meanwhile (plan fix F8): then their commits are named in
  the evidence, `git log --stat` shows that no commit of this gate touches a shared file, and row 20 gets a later base.
- **Shared files:** `Package.swift`, `README.md`, `docs/automatedtesting.md` and `ci.yml` are read again before each
  edit; only this gate's hunks are staged. `README.md` is staged only as a blob (T-R03G1607-039), never with `git add`
  or `git commit -a`.
- **Install windows:** before each install `pgrep -fl 'xcodebuild|swift-build|swift-test|swift-frontend'` prints
  nothing, and `git status --short -- Packages docs/api` shows no foreign half-installed file. Nothing is edited while a
  run compiles the working tree. The windows are the manifest (T-004), Core (T-028, T-029), Scene (T-030) and
  Experience (T-031), each closed by its commit.
- **Commits:** explicit paths, no trailers; `python3 scripts/prepush_scan.py` runs after every commit and before every
  push. A commit is pushed once its host checks pass; when a simulator check of it is open, the message says so. The
  experience commit is pushed only after row 25, because these files compile empty on macOS. No commit holds an
  unpinned digest.

### Rules for every file

- Swift 6 strict concurrency; explicit types; loops instead of nested closures in test literals.
- `///` docs with range, cost and determinism on every public declaration; plain `catch` around typed throws.
- No clock, random source, device state, wall-clock assertion, absolute path, e-mail- or UUID-shaped literal.
- GL and UIKit code in `#if os(iOS)`. No test support enters a library target; internal state is read by `@testable`.
- Game GLSL defines only `cv_` functions. The text of `ColorVaultsShaders.swift`, comments included, holds no
  definition of the form `float vc_…(`, because row 17 reads the whole file.
- A body that a shared type already has is called, not written again (spec §Rejection as a duplicate).

### Pin rule for the progress digests

The six `sha256` values of `CV/CoreTests/Fixtures/progress-fixtures.json` are 64 zeros until two exit-0 host runs on one
tree (`progress-host-1`, `progress-host-2`) print the same `PROBE cv-progress-digest <name> <hex>` lines. While a value
is 64 zeros, `canonicalBytesAndDigests` prints the digest, checks that it has 64 lowercase hex digits and passes,
because rows 5, 6 and 7 share one argv (P4). The lead then writes the agreed values, and `progress-host-3` asserts them.
A value that differs from the model is explained before it is pinned. The model predicts (research D3):

| Progress | Bytes | SHA-256 |
|---|---|---|
| `fresh` | 77 | `5db5054222568b026fafe7002ea250243f3af546c8285abec0f9d9651e095455` |
| `first-solve` | 97 | `6a2720508c6ef5fcf526acba0c0217b5bbd6cfcd503905a0b14ebef98ed0adef` |
| `chain-1-5` | 142 | `9e6b43b4857e6ae969cb2f26bd7335516974c0f6f6570571c595bfd2b5207bc5` |
| `band1-skip-card` | 195 | `119a422a2346a2f552d2484d861cc623608de8060f3fb1427a3d9dac07ad12cf` |
| `band4-skip` | 475 | `16dbec441c626b096a91864e28eab99865f61778faa9a9589c9430fc21405b60` |
| `all-100` | 1,950 | `e10aac5bc1701b56f85e39a5e87b9e3d47f631cd00822e21db447e9342cf4ed3` |

### Fixtures (deterministic; no seed is needed because nothing is random)

Levels, witnesses, targets and notes come from `ColorVaultsCurriculum.load()` (stored, 100 levels). The figures were
read again from the stored curriculum at tasks time; they are the expected side of the tests, not evidence.

| Case | State | What it shows |
|---|---|---|
| cv-001, g1 +1 ×4 | hues 3, 7; target 6 on room 1; budget 7 | astray and lit; still `cv-001-past-clues` |
| cv-001 at its target, factor 1.25 | hues 3, 6 | still `cv-001-celebration-reduced` |
| cv-042, g1 +1 ×2 | hues 5, 9, 1, 6; room 2 dark; room 3 lit, wants dark | leak only; still `cv-042-leak-clues` |
| cv-042, g1 one turn past its answer | room 1 dark, wants hue 9 | astray and dark |
| cv-061, g1 one turn past its answer | hues 7, 6, 6, 3, 4; targets 5, 6 and 8 on rooms 1, 2 and 4 | astray 1 and 4, clash 1–2 |
| cv-081 at its start | hues 3, 1, 10, 7, 0, 11, 3, 8, 8; room 6 dark; rooms 1 and 7 at depth 1; 3, 5, 6, 8 at depth 3 | stills `cv-081-start-clues`, `cv-081-close-clues`, `cv-081-portrait` |
| Clash only, outer vault | parents −1, 0, 0; source 3; shifts 0, 1, 0; clear filters; target hue 4 on room 1 | rooms 0 and 2 both hue 3 |
| Clash only, two rooms (P5) | the same with shifts 0, 1, 1 | rooms 1 and 2 both hue 4 |
| Impossible | `VaultFixtures.cxClash()` of `CV/CoreTests/ColorVaultsTestFixtures.swift` (read only) | a check reports `impossible` |

- **End-to-end scenario:** a scripted new player opens cv-001, turns, is refused once, solves, opens cv-002, solves it,
  acknowledges, and the progress records both levels: actions → `ColorVaultsPlay` → sentence, tutorial event and
  progress → list and panel. The host proves the values (T-006, T-009), the iOS 27.2 simulator the views (T-011).

### Lessons carried (applied up front)

- A still of 256 px shows a depth-1 mark with about 5 pixels on its short axis, and a pattern needs about 12. The marks'
  stills are therefore 1,024 × 1,024 px (P8).
- `compare_stills.py` skips a missing `SHA256SUMS` silently: the line `SHA256SUMS: ok` is required.
- A package manifest that names a resource folder needs that folder, so the `resources:` line enters with the fixture.
- Contract and data model take the implemented names in the same commit as the code.

## Phase 1: Setup (lead)

- [X] T-R03G1607-001 (lead) Record the start state: R03-G16-06 is recorded, and the game and the shared sources are
  those of `<base>`.
  - Work: read `python3 scripts/migration_ledger.py show R03-G16-06`, `git log --oneline -5` and `git status --short`;
    choose `<base>`; read that `git log <base> -- Packages/ExperiencesRound03/ColorVaults/Scene/VaultShading.swift`
    names the levelled pool of R03-G17-05. If row 1 exits 1, read the diff, explain it and re-base as `baseline-r2`.
  - Expected: row 1 prints nothing.
  - Check: `baseline` (row 1): `git diff --exit-code --stat <base> -- Packages/ExperiencesRound03/ColorVaults
    Packages/VisualCore/Sources Packages/VisualCoreRendering/Sources docs/apps/color-vaults`.
  - Requirements: FR-R03G1607-008, FR-R03G1607-012, SC-R03G1607-008. Depends on: T-R03G1606-045 (R03-G16-06). — Verified 2026-12-26: `baseline` exit 0, nothing printed; `<base>` = f696a363d, the R03-G16-06 record; its log of VaultShading.swift names the levelled pool ed4933388.
- [X] T-R03G1607-002 (lead) Store both API counts before any edit and run the planning model once.
  - Work: copy the model into `.autonomy/private/lead-scripts/g1607`, then `python3 -I -B
    .autonomy/private/lead-scripts/g1607/g1607_model.py` from the repository root (quickstart step 1), read-only, no
    run-check (P7).
  - Expected: the model ends with `RESULT PASS`. Row 2 prints the shared count N (6,591 at tasks time) and 0
    undocumented. Row 3 prints 486 declarations of the game and 0 undocumented (scanned at tasks time).
  - Check: `api-before` (row 2): `python3 scripts/check_public_api.py`.
  - Check: `cv-api-before` (row 3): `python3 scripts/check_public_api.py --packages
    Packages/ExperiencesRound03/ColorVaults --baseline .build/r03g1607-cv-api-before.txt --update`.
  - Requirements: SC-R03G1607-008. Depends on: T-001. — Verified 2026-12-26: `api-before` exit 0 (matches the baseline of 6,591), `cv-api-before` 486 lines, exit 0; the model ends with RESULT PASS.
- [X] T-R03G1607-003 (lead) Write the four agent briefs from this file (`tasks.md`; P1 … P17 are ruled): files,
  contracts, data-model rows, research sections, §Rules for every file, the fixtures table and the frozen list of names
  that cross agents (the three contracts with labels, optionality and isolation).
  - Expected: no file stands in two briefs; B's and D's briefs name no implementation draft, only the contracts, the
    existing sources and the shared types. No run-check.
  - Requirements: all. Depends on: none (it may run while R03-G16-06 closes). — Verified 2026-12-26: four briefs, agents A to D, one writer per file; drafts compared and installed by the lead.

## Phase 2: Foundational (blocks the installs and US1's idea cards)

- [X] T-R03G1607-004 (lead) `Packages/ExperiencesRound03/Package.swift`: the dependencies of plan §Technical Context.
  - Work: `ColorVaultsCore` gains `VisualCoreExperience`; `ColorVaultsCoreTests` gains `VisualCoreExperience` and
    `VisualCoreTestSupport`; `ColorVaultsScene` gains `VisualCoreExperience` and `VisualCoreSimulation`;
    `ColorVaultsSceneTests` gains `VisualCoreExperience`; `ColorVaultsExperience` and `ColorVaultsExperienceTests` gain
    `VisualCoreExperience` and `VisualCoreSimulation`. The line `resources: [.copy("Fixtures")]` of
    `ColorVaultsCoreTests` follows in T-028, with the fixture (P6).
  - Expected: `git diff` shows these six targets only; no new target, product, scheme or edge inside VisualCore; no
    test support in a library target. The build exits 0. Commit.
  - Check: `host-build` (row 4): `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests`.
  - Requirements: FR-R03G1607-001, FR-R03G1607-010, FR-R03G1607-011. Depends on: T-002. — Verified 2026-12-26: `host-build` exit 0; the diff names the six Color Vaults targets only.
- [X] T-R03G1607-005 [P] (agent A) `CV/Core/ColorVaultsProgress.swift` per contracts/core.md: `VaultLevelRules`,
  `VaultProgress`, `VaultLevelList`.
  - Constraint (data-model): "prefix `cv-`, 100 levels, 20 per band, band opening 10, finished step 4, reason code
    `r3-g16.progress`, header "Every vault is open", cards cv-021, cv-022, cv-041, cv-042, cv-061, cv-062, cv-081,
    cv-082".
  - Expected: constants and two typealiases only, 11 public declarations; no list, rule or encoding body.
  - Check: `progress-host-1` (row 5), at T-028.
  - Requirements: FR-R03G1607-003, FR-R03G1607-004, FR-R03G1607-011. Depends on: T-003. — Verified 2026-12-26: `progress-host-3` 7 tests, `documented-core` exit 0.

**Checkpoint:** the manifest builds, and the progress type that US1 and US2 share is drafted.

## Phase 3: User Story 1 — Learn by playing (P1) — MVP

**Goal**: four instructions, one at a time, and eight idea cards, each once. **Independent test**: a scripted action
list for cv-001 and cv-002 gives the instruction after each action.

- [X] T-R03G1607-006 [P] [US1] (agent B) `CV/CoreTests/ColorVaultsTutorialTests.swift`, 7 tests:
  - `contractHasFourStepsAndTexts`: id `color-vaults-basics`; steps `turn`, `check`, `ring`, `free` with the four texts
    of data-model §Core values, written out; `text` of an unknown step is empty; `event` is `.moved` for `.turn` and
    nil for undo, redo, restart and commit;
  - `transcriptShowsEachInstructionOnce`: accepted turns, the solve of cv-001, the solve of cv-002, then acknowledge
    show the 4 instructions in order, each once, and end finished; cv-002 solved by eight turns down also completes
    `ring`, and before that check the play is out of moves;
  - `refusalsAndControlsCompleteNothing`: a refused turn (a stale tick), a turn of pinned gate 2 of cv-022, undo, redo,
    restart and a failed check advance nothing; a sweep brought back to 0 sends no action, so there is no event;
  - `restoreLandsOnEveryStep`: steps 0 … 4; below 0 gives step 0, above 4 finished;
  - `instructionsOnlyOnLevelsOneAndTwo`: nil on cv-003 … cv-100 and nil while disabled;
  - `cardsShowTheCatalogNoteOnce`: the eight card levels give their catalog note until the progress records the card;
    no other level has a card; nil while disabled; an empty note table gives no card (P12);
  - `tenLessonsSolveOnlyAtTheirLastTurn`: all 10 rows of spec §Lessons through the core: every listed turn is accepted,
    moves and budgets equal the table, and the check solves only after the last turn (10 of 10).
  - Check: `tutorial-host` (row 8), at T-029.
  - Requirements: FR-R03G1607-001, FR-R03G1607-002, SC-R03G1607-001. Depends on: T-003. — Verified 2026-12-26: `tutorial-host` exit 0, 7 tests.
- [X] T-R03G1607-007 [P] [US1] (agent A) `CV/Core/ColorVaultsTutorial.swift` and
  `CV/Core/ColorVaultsTutorial+Text.swift` per contracts/core.md.
  - Work: `contract`, `cardLevels`, `text`, `event`, `restore`, `instruction`, `ideaCard` on the shared
    `TutorialContract`, `TutorialContractProgress` and `LevelProgress`; the internal `cardNotes` from the curriculum,
    empty when it does not load; the empty conformance to `PuzzleTutorialText`.
  - Constraint (data-model): "`turn` → `check` → `ring` → `free` → finished, only by the events above."
  - Expected: 8 public declarations; four texts and one event mapping are the only own bodies.
  - Check: `tutorial-host` (row 8), at T-029.
  - Requirements: FR-R03G1607-001, FR-R03G1607-002. Depends on: T-005. — Verified 2026-12-26: `tutorial-host` 7 tests, `documented-core` exit 0.

**Checkpoint:** the tutorial is drafted with its proof.

## Phase 4: User Story 2 — Choose a level (P1)

**Goal**: 100 levels in 5 bands, each locked, open or solved, with a reason for every refusal. **Independent test**: the
open set after every prefix of 6 solve sequences equals the rule.

- [X] T-R03G1607-008 [P] [US2] (agent B) `CV/CoreTests/Fixtures/progress-fixtures.json`, schema 1 (data-model §Progress
  fixture): keys `schema`, `format`, `sequences`, `progresses`, `malformed`.
  - Constraints (data-model): sequences "`fresh`, `chain-1-5`, `band1-ten-skipping-020`, `all-100`, `band4-skip`,
    `unaided-marks`"; progresses "the six of research D3"; malformed "`schema` 2; `unknownLevel` cv-101; `duplicate`
    cv-001; `unaidedNotSolved` cv-002; `cardNotAuthored` cv-001; `tutorialStep` 5".
  - Expected: 6 sequences, 6 progresses with 64 zeros as `sha256`, 6 malformed inputs; the open sets are worked out by
    hand from the rule, not read from the code.
  - Check: `progress-host-1` (row 5), at T-028.
  - Requirements: FR-R03G1607-003, FR-R03G1607-011, SC-R03G1607-002, SC-R03G1607-007. Depends on: T-006. — Verified 2026-12-26: `progress-host-1` … `-3` exit 0; the six digests equal the SHA-256 of the fixture's canonical texts and the model's.
- [X] T-R03G1607-009 [P] [US2] (agent B) `CV/CoreTests/ColorVaultsProgressTests.swift`, 7 tests:
  - `rulesCarryVaultValues`: the eight constants of data-model; `cardIDsAreTheIdeaLevels`: the card ids are the levels
    whose catalog idea the spec's lesson table shows by card;
  - `openingRuleHoldsOverEveryPrefix`: for all 100 levels, after every prefix of the 6 sequences: level 1 open; level
    k + 1 with level k solved; the first level of band b + 1 with 10 levels of band b solved; nothing else;
  - `canonicalBytesAndDigests`: §Pin rule; byte lengths 77, 97, 142, 195, 475 and 1,950; each at most 4 KB and the cap
    16,384; decode and encode again byte for byte;
  - `malformedFixturesAreRefused`: 6 of 6 with the typed `LevelProgressError` case and value;
  - `listShowsBandsStatesAndLastLevel`: 5 bands of 20; "Level 23, band 2, solved, unaided"; the list opens at the last
    opened level (cv-037); opening a solved level again keeps its solved mark; all solved gives "Every vault is open";
  - `lockedLevelsGiveTheirReason`: "Locked: solve level k first.", for a band opener "Locked: solve level k or 10 levels
    of band b."; an unknown level is refused with "No such level."; the progress is unchanged after each refusal.
  - Check: `progress-host-1` (row 5), at T-028.
  - Requirements: FR-R03G1607-003, FR-R03G1607-004, FR-R03G1607-011, SC-R03G1607-002, SC-R03G1607-007. Depends on:
    T-008. — Verified 2026-12-26: `progress-host-1`, `-2` and `-3` exit 0, 7 tests each.
- [X] T-R03G1607-010 [P] [US2] (agent C) `CV/Experience/ColorVaultsGuideViews.swift` per contracts/experience.md:
  `ColorVaultsLevelListView`, `ColorVaultsGuideView` and the internal `GuidePanelView` initialiser with prefix "cv".
  - Expected: 2 public declarations, no view body.
  - Check: `guide-sim-27` (row 26), at T-033.
  - Requirements: FR-R03G1607-004, FR-R03G1607-009. Depends on: T-003. — Verified 2026-12-26: guide-sim-27-r2 exit 0, 11 tests on iOS 27.2; testLevelListAndPanel and testLargestTextWraps pass; 2 public declarations, no view body; documented-experience exit 0
- [X] T-R03G1607-011 [P] [US2] (agent D) `CV/ExperienceTests/ColorVaultsGuideTests.swift` (`#if os(iOS)`, XCTest class
  `ColorVaultsGuideTests`), first part, 2 tests:
  - `testLevelListAndPanel`: 100 cells, each at least 44 by 44 points; three different state symbols and the unaided
    mark; a fresh list reports `onOpen("cv-001")` and refuses cv-002 with its reason; a list whose last level is cv-037
    is scrolled to it; the panel shows and announces the instruction, then replaces it with the sentence; every button
    is at least 44 by 44 points; the hint button reads "Hint" with the ladder level as its value; identifiers start
    with "cv.";
  - `testLargestTextWraps`: at the largest text size the longest sentence (123 characters, cv-023 one turn past) and the
    longest
    card wrap, and no panel sentence is cut off.
  - Expected: both read only the shared views' public interface. This is no system accessibility audit.
  - Check: `guide-sim-27` (row 26), at T-033.
  - Requirements: FR-R03G1607-004, FR-R03G1607-009, SC-R03G1607-008. Depends on: T-003. — Verified 2026-12-26: guide-sim-27-r2 exit 0, 11 tests on iOS 27.2. The first run (guide-sim-27, exit 65) failed in both tests through the test itself: cv-037 was already visible in a list 480 points high (now 240), and a play before any check has no sentence (now after a check); no product change

**Checkpoint:** progression is drafted from rule to view.

## Phase 5: User Story 3 — Understand what happened (P1)

**Goal**: one exact sentence for every outcome and a hint that is always right. **Independent test**: one state per
status kind against its sentence; hints against the solver's witness on 100 levels.

- [X] T-R03G1607-012 [P] [US3] (agent B) `CV/CoreTests/ColorVaultsFeedbackTests.swift`, first part, 9 tests:
  - `sevenKindsHaveTheirSentence` (7 of 7): the texts of data-model §Check sentence, written out: "Chamber 1 shows hue
    7 (square, two marks), wants hue 6 (square, one mark)."; "Chamber 1 is dark, wants hue 9 (diamond, one mark).";
    "Chamber 3 is lit, wants dark."; clash only on two rooms (P5): "Chambers 1 and 2 are both lit hue 4 (triangle, two
    marks): neighbours may not match."; solved, impossible and out of moves; nil for `.open` with moves left; prints
    `PROBE cv-sentence <level> <text>`;
  - `clashClauseFollowsAnotherKind`: cv-061 gives "Chamber 1 shows hue 6 (square, one mark), wants hue 5 (triangle,
    three marks). Chambers 1 and 2 also clash." (counterexample 3);
  - `outerVaultIsNamed`: a check of cv-001 at its start ends with "The outer vault and chamber 1 also clash."; the
    outer-vault test level gives "The outer vault and chamber 2 are both lit hue 3 (triangle, one mark): neighbours may
    not match.";
  - `outOfMovesComesFirst`: cv-001 the long way (budget 7 spent), cv-002 after eight turns down before its check, a
    failed check with the budget spent; a failed check followed by a turn with moves left clears the sentence, and one
    that spends the last move gives the shared text; an ended play never does;
  - `hintLevelsNameTheWitness`: cv-001 at its start gives "Work on gate 1.", "Turn gate 1 up one hue (clockwise)." and
    "Turn gate 1 until chamber 1 shows hue 6 (square, one mark): 3 turns."; a turn of −1 reads "down one hue
    (counter-clockwise)"; one turn reads "1 turn"; a tie of six turns goes up; level 0 gives `.none`, 4 counts as 3; a
    level other than the play's own gives `.none` (P15);
  - `levelTwoHintsSolveEveryLevel`: following the second level from all 100 starts solves within the budget (100 of
    100), and every named gate is turnable;
  - `levelThreeNamesTheFinalHue`: the named hue is that of chamber k at the witness target (100 of 100);
  - `specialHints`: already solving, not enough moves, no answer in time (a budget of 1), solved ("The vault is open."),
    impossible and unsolvable; `nothingToAcknowledge` is "Nothing to acknowledge." and `outOfMovesSentence` the shared
    text (spec §Invalid actions);
  - `hintsChangeNothing`: setting, moves and fingerprint are equal before and after; the ladder returns to 0 after an
    accepted turn, undo, redo and restart, and the aided flag stays.
  - Check: `feedback-host` (row 9), at T-029.
  - Requirements: FR-R03G1607-005 … FR-R03G1607-007, SC-R03G1607-003, SC-R03G1607-004. Depends on: T-009. — Verified 2026-12-26: `feedback-host` exit 0, 10 tests with the tenth of T-014.
- [X] T-R03G1607-013 [P] [US3] (agent A) `CV/Core/ColorVaultsFeedback.swift`, first part: `VaultHint` and
  `VaultGuideFeedback` without `roomHint`, per contracts/core.md.
  - Work: the precedence of data-model §Check sentence ("first match wins"); the hint through `GuideHintRoute` with cost
    `witness.moveCount` and moves left `level.budget − play.moves`; `.none` when `level` is not `play.level` (P15); the
    gate number through `ColorVaultsField.control(_:id:)`; counted turns through `GuideSentences.counted`.
  - Constraint (contract): "`isOutOfMoves` is true exactly when the play has not ended (`!play.outcome.hasEnded`, so
    also after a failed check) and `play.moves` ≥ `play.level.budget`."
  - Expected: the four shared sentences are taken from `GuideSentences`; a judgement that names a chamber the readout
    lacks gives nil; 9 public declarations with T-015.
  - Check: `feedback-host` (row 9), at T-029.
  - Requirements: FR-R03G1607-005 … FR-R03G1607-007. Depends on: T-007. — Verified 2026-12-26: `feedback-host` 10 tests; `PROBE cv-hint-solves 100/100`, `documented-core` exit 0.

**Checkpoint:** every outcome has its words.

## Phase 6: User Story 4 — Play without colour or without sight (P1)

**Goal**: every lit floor and every beacon carries a mark that hue-blind players can compare, and VoiceOver hears what
is missing. **Independent test**: marks against their CPU twin, marks against the rule on 100 levels, room hints on
every case.

- [X] T-R03G1607-014 [P] [US4] (agent B) `CV/CoreTests/ColorVaultsFeedbackTests.swift`, the tenth test,
  `roomHintsOfEveryCase`: nil without a target, when it holds and for a chamber outside the readout; "Needs darkness."
  for a leaking star; "Needs light." for the right hue in the dark; otherwise "Raise the hue by d." or "Lower the hue by
  d." with d in 1 … 6, raise on a tie of 6, also for a dark room with a wrong hue; cv-001 past its answer gives "Lower
  the hue by 1." (counterexample 1).
  - Check: `feedback-host` (row 9), at T-029.
  - Requirements: FR-R03G1607-009, SC-R03G1607-003. Depends on: T-012. — Verified 2026-12-26: `feedback-host` exit 0, the tenth test included.
- [X] T-R03G1607-015 [P] [US4] (agent A) `CV/Core/ColorVaultsFeedback.swift`: `roomHint(_:readout:)` with
  `HueStep.difference(to:)`, per data-model §Room hint.
  - Check: `feedback-host` (row 9), at T-029.
  - Requirements: FR-R03G1607-009. Depends on: T-013. — Verified 2026-12-26: `feedback-host` exit 0, 10 tests.
- [X] T-R03G1607-016 [P] [US4] (agent D) `CV/SceneTests/ColorVaultsCluesTests.swift`, the mark tests, 8 of its 12:
  - `fourteenMarksAreDistinct`: 12 hue marks (solid for one mark in the hue's name, stripes for two, dots for three) and
    the 2 star marks (star solid, star crosshatch), pairwise different;
  - `constantsHold`: `cellShare` 0.5, `antialias` 0.08, `darkening` 0.45;
  - `equalMarksExactlyWhenTheTargetHolds`: all 100 levels at start and target, 576 targets (model): a hue target holds
    exactly when its room is lit and floor and beacon carry equal marks; every star follows its room;
  - `darkFloorsCarryNoMark`: `floorKind` is nil exactly in the dark; `beaconKind` is nil without a target;
  - `coverageZeroIsBitEqual`: `linear` and `color` with coverage 0, negative or not finite equal the earlier result bit
    for bit over every class, highlight included; the backdrop ignores coverage;
  - `coverageDarkensAfterTheCap`: the factor is 1 − 0.45 · c for c in 0 … 1; `clueCoverage(nil, …)` is 0, as is any
    radius that is not finite and positive;
  - `centreOfARoomIsTheMiddleOfAMark`: `cluePoint` of the centre lies in the middle of a cell in x and z; the triangle
    of a floor points to −z, as its beacon's outline does; `beaconCentre` of every room of the fixture levels is the
    middle of its compiled beacon in x and z, at top + 0.40 r;
  - `controlsCarryRoomHints`: on the five fixture levels every room element has the `roomHint` of its chamber; ids,
    order, labels, values, kinds, actions and gate elements equal the R03-G16-06 ones; no gate has a hint.
  - Check: `clues-host` (row 10), at T-030.
  - Requirements: FR-R03G1607-008, FR-R03G1607-009, SC-R03G1607-005. Depends on: T-011. — Verified 2026-12-26: `clues-host` exit 0, 12 tests with the comfort tests.
- [X] T-R03G1607-017 [P] [US4] (agent A) `CV/Scene/ColorVaultsClues.swift`, first part: `VaultClueKind` and
  `VaultClueSet` per contracts/scene.md, on `HueGlyphClue`, `SurfaceClueMark`, `ClueShape` and `CluePattern`.
  - Constraints (data-model): "cell share 0.5, antialias 0.08, darkening 0.45"; "beacon | star, room dark | star,
    solid"; "beacon | star, room lit | star, crosshatch"; "gate, tube, clash bar, backdrop | any | none".
  - Constraint (contract): "`cluePoint` = (p.x − c.x, p.y − c.y, c.z − p.z) + `cellShare` · radius ÷ 2 in each axis."
  - Expected: `beaconCentre(_:)` reads the internal `ColorVaultsSceneCompiler.glyphLift`; the compiler is not edited.
  - Check: `clues-host` (row 10), at T-030.
  - Requirements: FR-R03G1607-008. Depends on: T-015. — Verified 2026-12-26: `clues-host` exit 0, 12 tests.
- [X] T-R03G1607-018 [US4] (lead) `CV/Scene/VaultShading.swift`: the defaulted last argument `clueCoverage: Double = 0`
  on `linear` and `color`, and `clueCoverage(_:position:normal:centre:radius:)`, per contracts/scene.md.
  - Constraint (contract): "`linear` multiplies its result by 1 − 0.45 · c, c = `clueCoverage` clamped to 0 … 1 and 0
    when not finite. c = 0 returns the earlier result bit for bit."
  - Expected: the coverage comes from `SurfaceClue`; the factor from `VaultClueSet.darkening`; the levelled pool of
    R03-G17-05 is not touched; one more public declaration.
  - Check: `clues-host` (row 10) and `cv-look-pin-line` (row 14), at T-030.
  - Requirements: FR-R03G1607-008, SC-R03G1607-005. Depends on: T-017. — Verified 2026-12-26: clues-host exit 0 (12 tests), cv-look-pin-line exit 0; the look pin is unchanged
- [X] T-R03G1607-019 [US4] (lead) `CV/Scene/ColorVaultsInputMap.swift`: `controls(level:play:)` passes
  `VaultGuideFeedback.roomHint` as the room's `ObjectControl.hint`; its signature stays.
  - Constraint (contract): "Ids, order, labels, values, actions and gate elements do not change."
  - Expected: one argument in the room loop; the header comment names it. The interaction digest and transcripts stay.
  - Check: `host-scene-all` (row 13) and `cv-interaction-pin` (row 16), at T-030.
  - Requirements: FR-R03G1607-009. Depends on: T-015. — Verified 2026-12-26: `clues-host` and `firstview-host` exit 0; the room hint is read from the controls.
- [X] T-R03G1607-020 [P] [US4] (agent C) `CV/Experience/ColorVaultsShaders.swift`: classes 9 … 12 with `CV_CLUE` per
  contracts/experience.md §Shader surface.
  - Work: `cluePrograms`, `clueVariant(of:)`, `isClueVariant(_:)`, the additions to `highlightVariant`, `baseProgram`
    and `isHighlightVariant`; `partFragment`, `table` and `fragmentName(classIndex:)` for the clue classes;
    `programOrder` [5, 0, 9, 1, 2, 3, 10, 4, 6, 11, 7, 8, 12]; the table and the unknown-class text for 0 … 12;
    `cv_cluePoint`, `cv_hueMark`, `cv_starMark` on `vc_hueClueSurface` and `vc_clueSurface`; `targetRoomFloats(_:)` (44
    floats, centres from `VaultClueSet.beaconCentre`) and `setTargetRooms`; the three constants written from
    `VaultClueSet`.
  - Constraint (data-model): "`u_targetRooms` | `vec4[11]` | 10, 12 | x, top + 0.40 r, z, r of each target's room,
    target order; unused slots 0". "A radius of 0 gives cell 0 and so coverage 0."
  - Expected: `linear *= 1.0 - 0.45 * mark;` stands after the highlight and before `cv_fitEncode`; floors take c.y = 0;
    a code at or past its count, a dark floor and an uncoded part keep mark 0; the preprocessed text of classes 0 … 8 is
    unchanged; uniform vectors 41, 39, 44 and 42 (model), limit 44; `highlightPrograms` stays 6, 7, 8.
  - Check: `cv-no-vc-copy` (row 17), at T-031; `guide-sim-27` (row 26), at T-033.
  - Requirements: FR-R03G1607-008, SC-R03G1607-005. Depends on: T-010. — Verified 2026-12-26: guide-sim-27-r2 exit 0, 11 tests on iOS 27.2; marks within 1/255 of the twin; 41, 39, 44 and 42 uniform vectors for classes 9 … 12
- [X] T-R03G1607-021 [P] [US4] (agent C) `CV/Experience/ColorVaultsLitDrawing.swift`: `setClues(_:)` and the internal
  `cluesOn`.
  - Work: `publishParts` chooses class 9 or 10, or 11 or 12 while the part is selected; the shortcut for "nothing
    highlighted" also asks for marks off; the clue classes of the targets get `setTargetRooms` in every draw.
  - Constraint (contract): "The same value twice does nothing. The flat fallback draws no mark."
  - Expected: no mesh is coded again; with marks off the handed list is the earlier one.
  - Check: `guide-sim-27` (row 26), at T-033; `earlier-sim-27` (row 27), at T-034.
  - Requirements: FR-R03G1607-008. Depends on: T-020. — Verified 2026-12-26: guide-sim-27-r2 exit 0, 11 tests on iOS 27.2 and earlier-sim-27 exit 0, 35 tests; with marks off the frames equal the earlier ones
- [X] T-R03G1607-022 [P] [US4] (agent D) `CV/ExperienceTests/ColorVaultsGuideTests.swift`, the mark tests, 6 of 11. The
  grids draw the production clue fragments over positions that are linear on the screen; cells that a pixel edge of the
  pattern crosses are skipped and counted:
  - `testMarksMatchTheTwin`: 12 lit floors, a dark floor, 12 dim and 12 held beacons, both stars, a solved floor and an
    uncoded part, each within 2/255 of `VaultShading.color` with `clueCoverage`; `PROBE mark-parity <case> <worst>`; a
    previewed setting gives the same bytes as a new drawing at that setting (US4 AC3; P10);
  - `testMarksWithHighlightMatchTheTwin`: classes 11 and 12 within 2/255;
  - `testCluesOffFramesAreUnchanged`: never set, set to false, and on then off give equal bytes and the classes 0 and 3;
    on changes the frame and publishes 9 and 10, or 11 and 12 while selected;
  - `testCluesReturnAfterRelease`: the marked frame is byte-equal after `releaseGPU()` and after a new context, with 0
    leaked objects;
  - `testClueUniformCounts`: `PROBE uniform-vectors <class> <count>`, 41, 39, 44 and 42 for classes 9 … 12, at most 44;
  - `testFallbackShowsTheNotice`: a drawing forced to the flat fallback with marks on gives "Hue marks need the full
    renderer." in the panel; none with marks off or on the lit path.
  - Check: `guide-sim-27` (row 26), at T-033.
  - Requirements: FR-R03G1607-008, SC-R03G1607-005. Depends on: T-016. — Verified 2026-12-26: guide-sim-27-r2 exit 0, 11 tests on iOS 27.2; the six mark tests pass; worst difference 1/255 (limit 2/255); 0 leaked objects

**Checkpoint:** the four P1 stories are drafted.

## Phase 7: User Story 5 — Calm visuals and a full first view (P2)

**Goal**: no flash and no shake for players who switch them off, and the whole vault in the first view. **Independent
test**: the celebration against the flash limiter, the cue list, 200 projected first views.

- [X] T-R03G1607-023 [P] [US5] (agent D) `CV/SceneTests/ColorVaultsCluesTests.swift`, the comfort tests, the last 4 of
  12:
  - `cuesMapAndFollowComfort`: `shakeGate` → `shake`, `lockGate` → `lock`, `flashBudget` → `flashBudget`, `none` →
    `none`; a 0.25 s wobble for a pinned gate; none of shake and wobble under Reduce Motion; the counter outlined for
    1 s under Reduce Flashing, else a pulse; the beat held at 0 and the camera transition `.cut` under Reduce Motion;
    every `GuideSettings` value with every system flag leaves the play's fingerprint and the progress bytes equal (P11);
  - `noticeOnlyUnderTheFallback`: both `notice` functions, nil unless marks are on and the fallback is active;
  - `reducedCelebrationIsNeverClipped`: 1.0 to 1.25 over 1.0 s at 60 Hz through
    `FlashLimiterModel(limitPerSecond: 0.3)`, difference at most 1e-9 (largest step 0.00417 against 0.005 allowed); the
    full pulse reaches 1.6, is back at 1 after 0.6 s and would be clipped, so the test can fail;
  - `solvedPreviewIsLimited`: a preview that crosses the answer back and forth moves the displayed mean by at most 0.3
    per second.
  - Check: `clues-host` (row 10), at T-030.
  - Requirements: FR-R03G1607-010, FR-R03G1607-011, SC-R03G1607-006. Depends on: T-022. — Verified 2026-12-26: `clues-host` exit 0, 12 tests.
- [X] T-R03G1607-024 [P] [US5] (agent A) `CV/Scene/ColorVaultsClues.swift`: `VaultComfortMapping` per contracts/scene.md
  on `GuideComfort`, `GuideRefusalCue`, `GuideCuePresentation` and `GuideSentences`.
  - Constraint (data-model): "held beat; notice "Hue marks need the full renderer.""
  - Expected: one switch over the four cues is the only own body; with T-017 17 public declarations.
  - Check: `clues-host` (row 10), at T-030.
  - Requirements: FR-R03G1607-010. Depends on: T-017. — Verified 2026-12-26: `clues-host` exit 0, 12 tests.
- [X] T-R03G1607-025 [P] [US5] (agent D) `CV/SceneTests/ColorVaultsFirstViewTests.swift`, 4 tests through
  `ColorVaultsInteraction`:
  - `twoHundredFirstViewsKeepTheMargin`: 100 levels at 390 × 844 and 844 × 390; every room's floor centre, every gate's
    pointer at the start and every beacon's centre at least 22 points inside; `PROBE first-view <passed>/<views>` and
    the smallest margins (model 43.8 and 110.9 points);
  - `squareViewIsTheAuthoredCamera`: target, yaw, pitch, distance and field of view equal the R03-G16-04 camera;
  - `resetViewReturns`: after orbit and pinch, "Reset view" gives the first view again;
  - `fixtureElementsAreLargeAndOrdered`: cv-001, cv-021, cv-041, cv-061 and cv-081: gates 1 … n − 1, the outer vault,
    rooms 1 … n − 1; "Reset view" is an action of the view, no element, so the host asserts that the orbit reads moved
    after a drag and not before (the view side is `testCameraDragOffersResetView` in row 27); every visible frame at
    least 44 by 44 points after `SceneElement.grown(minimum: 44, viewport:)`, the depth-3 gates among them; every
    turnable gate is adjustable, and every element carries the history actions, so no turn needs a drag.
  - Expected: 200 of 200. A miss is no reason to move a pin; an amendment decides.
  - Check: `firstview-host` (row 11), at T-030.
  - Requirements: FR-R03G1607-009, FR-R03G1607-012, SC-R03G1607-008. Depends on: T-023. — Verified 2026-12-26: `firstview-host` exit 0, 4 tests, `PROBE first-view 200/200`; least margins 43.8 (cv-072) and 111.0 points (cv-054).
- [X] T-R03G1607-026 [P] [US5] (agent C) The celebration: `celebrationFactor(_:)` and `setCelebration(_:look:variety:
  factor:)` in `CV/Experience/ColorVaultsShaders.swift`; `setCelebration(factor:)` and the internal `celebrationFactor`
  in `CV/Experience/ColorVaultsLitDrawing.swift`.
  - Constraint (contract): "`setCelebration` clamps to 1 … 2, 1 when not finite. Factor 1 writes the look's uniform
    bits."
  - Expected: every part draw writes `u_pool.w` = solvedGain · f, `u_core.y` = beaconCore · f and `u_core.z` =
    starCore · f, formed in Double and rounded once; no other component changes; no uniform is added.
  - Check: `guide-sim-27` (row 26), at T-033.
  - Requirements: FR-R03G1607-010, SC-R03G1607-006. Depends on: T-021. — Verified 2026-12-26: guide-sim-27-r2 exit 0, 11 tests on iOS 27.2; testCelebrationFactorOneIsUnchanged passes
- [X] T-R03G1607-027 [P] [US5] (agent D) `CV/ExperienceTests/ColorVaultsGuideTests.swift`, the last 3 of 11:
  - `testReduceMotionFramesAreEqual`: with Reduce Motion and marks on, two frames 0.5 s apart are byte-equal; without it
    they differ;
  - `testCelebrationFactorOneIsUnchanged`: factor 1, −3 and a factor that is not finite give the frame without a
    factor; 5 equals 2; 1.25 brightens only the solved pools, held beacons and held stars, read from the lit drawing
    alone, because the glow pass spreads their light over their neighbours;
  - `testGuideStills`: the six stills at the sizes and cameras of P8, tier 0, beat 0, after the glow, printed as `PROBE
    still <id> <runtime> sha256=<hex>` and written only when `VC_WRITE_STILLS` names a folder. In greyscale each marked
    still differs from the same view with marks off. In `cv-081-close-clues` the luminance ratio of a fully covered
    pixel to the same pixel with marks off is at least 1.2 on every lit depth-1 floor, over more than 0 pixels each
    (P9); `PROBE mark-contrast <still> <lowest ratio>`.
  - Expected (model, before the glow): 1.54 steady, 1.51 at the reduced celebration's end, 1.23 at the pulse's peak. A
    miss is explained first; the limit is not lowered.
  - Check: `guide-sim-27` (row 26), at T-033.
  - Requirements: FR-R03G1607-010, FR-R03G1607-012, SC-R03G1607-005, SC-R03G1607-006, SC-R03G1607-008. Depends on:
    T-025. — Verified 2026-12-26: guide-sim-27-r2 exit 0, 11 tests on iOS 27.2; six stills written. In the first run testGuideStills failed on 3 of 586 pixels of the floor side wall, where no mark is drawn; the contrast test now judges the top face only: lowest ratio 1.46 (room 1) and 1.52 (room 7), limit 1.2 unchanged

**Checkpoint:** every file is drafted; nothing but the manifest is installed.

## Phase 8: Install and host evidence (lead)

- [X] T-R03G1607-028 (lead) Open the Core window: compare A's and B's cross references with the frozen list, install
  A's four Core files and B's four files under `CV/CoreTests/`, add `resources: [.copy("Fixtures")]` to
  `ColorVaultsCoreTests` in `Packages/ExperiencesRound03/Package.swift`, and run the progress suite twice on one tree.
  - Expected: 7 tests twice; six equal `PROBE cv-progress-digest` lines, the predicted ones. A test that contradicts the
    code is decided by contract and model, and the tick says why.
  - Check: `progress-host-1` (row 5): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    ColorVaultsProgressTests`.
  - Check: `progress-host-2` (row 6): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    ColorVaultsProgressTests`.
  - Requirements: FR-R03G1607-003, FR-R03G1607-004, FR-R03G1607-011, SC-R03G1607-002, SC-R03G1607-007. Depends on:
    T-004, T-014, T-015. — Verified 2026-12-26: `progress-host-1` and `-2` exit 0, 7 tests each, six equal digests, the predicted ones.
- [X] T-R03G1607-029 (lead) Write the six digests into `CV/CoreTests/Fixtures/progress-fixtures.json`, run the Core
  suites and the nine earlier progress suites, commit with the contract's implemented names, and push.
  - Expected: progress 7 with no value of 64 zeros left, tutorial 7, feedback 10; row 12's log names nine suites, their
    digests unchanged; 0 undocumented. By eye: the `PROBE cv-sentence` line of cv-001 (quickstart step 2).
  - Check: `progress-host-3` (row 7): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    ColorVaultsProgressTests`.
  - Check: `tutorial-host` (row 8): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    ColorVaultsTutorialTests`.
  - Check: `feedback-host` (row 9): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    ColorVaultsFeedbackTests`.
  - Check: `earlier-progress` (row 12): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    <nine suites>`, the filter in the table below, written there on one line because it is one argument.
  - Check: `documented-core` (row 21): `python3 scripts/check_documented_api.py --sources
    Packages/ExperiencesRound03/ColorVaults/Core`.
  - Requirements: FR-R03G1607-001 … FR-R03G1607-007, FR-R03G1607-011, SC-R03G1607-001 … SC-R03G1607-004,
    SC-R03G1607-007. Depends on: T-028. — Verified 2026-12-26: `progress-host-3` 7, `tutorial-host` 7, `feedback-host` 10 tests, `earlier-progress` nine suites (96 tests), `documented-core`, all exit 0; no zero digest left. The push is open.

  | Placeholder of row 12 | Value (a table writes `\|` for a plain vertical bar; the argv carries the plain one) |
  |---|---|
  | `<nine suites>` | `"(PrismSymphony\|ColorAlchemySpires\|BesselFountain\|HarmonicArchipelago\|PhasePrism\|PolarWaveglass\|HarmonicHelix\|RippleClockwork\|GradientLocksmith)ProgressTests"` |

- [X] T-R03G1607-030 (lead) Open the Scene window: install A's `CV/Scene/ColorVaultsClues.swift`, the lead's
  `VaultShading.swift` and `ColorVaultsInputMap.swift` and D's two files under `CV/SceneTests/`; prove that nothing
  earlier moved; commit and push.
  - Expected: clues 12, first view 4 with `PROBE first-view 200/200`; row 13 names 10 suites with 125 tests (109 at
    `<base>` and 16 new; 298 s for the 108 before; near 540 s it
    is split by suite into new names); three pins unchanged; 0 undocumented.
  - Check: `clues-host` (row 10): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    ColorVaultsCluesTests`.
  - Check: `firstview-host` (row 11): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    ColorVaultsFirstViewTests`.
  - Check: `host-scene-all` (row 13): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    ColorVaultsSceneTests`.
  - Check: `cv-look-pin-line` (row 14): `python3 scripts/compare_line_range.py <base>
    Packages/ExperiencesRound03/ColorVaults/SceneTests/ColorVaultsLookTests.swift 82 82`.
  - Check: `cv-scene-pins` (row 15): `python3 scripts/compare_line_range.py <base>
    Packages/ExperiencesRound03/ColorVaults/SceneTests/ColorVaultsSceneTests.swift 202 206`.
  - Check: `cv-interaction-pin` (row 16): `python3 scripts/compare_line_range.py <base>
    Packages/ExperiencesRound03/ColorVaults/SceneTests/ColorVaultsInteractionTests.swift 48 48`.
  - Check: `documented-scene` (row 22): `python3 scripts/check_documented_api.py --sources
    Packages/ExperiencesRound03/ColorVaults/Scene`.
  - Requirements: FR-R03G1607-008 … FR-R03G1607-010, FR-R03G1607-012, SC-R03G1607-005, SC-R03G1607-006,
    SC-R03G1607-008. Depends on: T-018, T-019, T-024, T-025, T-029. — Verified 2026-12-26: clues-host 12 tests, firstview-host 4 tests with first-view 200/200, host-scene-all 125 tests in 10 suites in 82 s, cv-look-pin-line, cv-scene-pins, cv-interaction-pin and documented-scene all exit 0; committed, the push follows with the next passing scan
- [X] T-R03G1607-031 (lead) Open the Experience window: install C's three files under `CV/Experience/` and D's
  `CV/ExperienceTests/ColorVaultsGuideTests.swift`; commit, not yet pushed.
  - Work: compare every reference of C and D with the installed scene API, because macOS compiles these files empty.
    Compare the two baselines of rows 3 and 18 with the contracts, line by line.
  - Expected: no `vc_` definition; 536 declarations, 50 more than row 3 (28 Core, 18 Scene, 4 Experience; `linear` and
    `color` count once as before), or the figure of the reconciled contract with the reason in the tick; 0 undocumented;
    no slow-expression warning in the log for a new file. The scan sees the iOS-only files empty, so the lead reads them
    for nested closures in long literals (plan §Run-checks).
  - Check: `cv-no-vc-copy` (row 17): `git grep --no-index -L -E -e "(vec3|float|vec2|vec4|int) vc_[A-Za-z]+\(" --
    Packages/ExperiencesRound03/ColorVaults/Experience/ColorVaultsShaders.swift`.
  - Check: `cv-api` (row 18): `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/ColorVaults
    --baseline .build/r03g1607-cv-api.txt --update`.
  - Check: `documented-experience` (row 23): `python3 scripts/check_documented_api.py --sources
    Packages/ExperiencesRound03/ColorVaults/Experience`.
  - Check: `type-check-scan` (row 24): `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests
    --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100`.
  - Requirements: FR-R03G1607-004, FR-R03G1607-008, FR-R03G1607-010. Depends on: T-026, T-027, T-030. — Verified 2026-12-26: cv-no-vc-copy, cv-api (536 declarations, 486 before), documented-experience and type-check-scan all exit 0; the scan built 55 of 55 ColorVaults files anew without a slow-expression warning; commit 5612ade3f

**Checkpoint:** the host proves the rules, texts, marks and first views; the iOS files are committed.

## Phase 9: One iOS 27.2 pass from the export (lead)

- [X] T-R03G1607-032 (lead) Extract `git archive HEAD` into `<export>`, clone
  `External/projectm-ios/Build/ANGLEFrameworks` into the same place with `cp -c -R`, write the commit's hash into
  `<export>/.export-head`, and build for testing once. Then push.
  - Expected: `TEST BUILD SUCCEEDED`. A cold build stopped at the limit continues as `sim-build-27-r2` in the same
    export. A compile error is fixed in the repository and committed, and the export takes the changed files only.
  - Check: `sim-build-27` (row 25): `python3 <export>/scripts/xcodebuild_package.py --package
    Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action build-for-testing`.
  - Requirements: FR-R03G1607-012. Depends on: T-031. — Verified 2026-12-26: export of 5612ade3f with cloned ANGLE frameworks; sim-build-27 exit 0, TEST BUILD SUCCEEDED; the push follows with the next passing scan
- [X] T-R03G1607-033 (lead) Run the guide and progress suites with the still switch.
  - Work: create `<export>/docs/apps/color-vaults/stills-guide/ios27` and export its absolute path as
    `TEST_RUNNER_VC_WRITE_STILLS` in this run's shell only.
  - Expected: guide 11 and progress 7 tests; marks within 2/255; 41, 39, 44 and 42 vectors, at most 44; contrast at
    least 1.2; the six progress digests equal the host's; six stills written; 0 leaks.
  - Check: `guide-sim-27` (row 26): `python3 <export>/scripts/xcodebuild_package.py --package
    Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing
    ColorVaultsExperienceTests/ColorVaultsGuideTests ColorVaultsCoreTests/ColorVaultsProgressTests --result-name
    r03g1607-guide-27`.
  - Requirements: FR-R03G1607-004, FR-R03G1607-008 … FR-R03G1607-012, SC-R03G1607-005 … SC-R03G1607-008. Depends on:
    T-032. — Verified 2026-12-26: guide-sim-27-r2 exit 0: guide 11 and progress 7 tests, 0 failures, six progress digests as on the host, six stills byte-equal to the run before; guide-sim-27 (exit 65) stays in the ledger, its three causes were in the test file (T-011, T-027)
- [X] T-R03G1607-034 (lead) Run the earlier suites with the write switch unset.
  - Work: first read the simulator proof of the levelled pool (T-R03G1705-042 of R03-G17-05). If it is still open, a
    failure here is compared with an export of `<base>` before this gate is blamed (P3).
  - Expected: 35 tests: look parity 6, highlight parity 5, input 11, lit stills 13; the five lit digests and the nine
    input digests are the pinned ones. A run that nears 540 s is split by suite into new names. The tick says that the
    flat suite `ColorVaultsStillTests` is not run again, because this gate edits neither the flat drawing nor the scene
    compiler (P14).
  - Check: `earlier-sim-27` (row 27): `python3 <export>/scripts/xcodebuild_package.py --package
    Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing
    ColorVaultsExperienceTests/ColorVaultsLookParityTests ColorVaultsExperienceTests/ColorVaultsHighlightParityTests
    ColorVaultsExperienceTests/ColorVaultsInputTests ColorVaultsExperienceTests/ColorVaultsLitStillTests --result-name
    r03g1607-earlier-27`.
  - Requirements: FR-R03G1607-008 … FR-R03G1607-010, SC-R03G1607-008. Depends on: T-033. — Verified 2026-12-26: earlier-sim-27 exit 0, 35 tests (6, 5, 11, 13), 0 failures, pinned digests equal; the levelled pool drew without a difference; the flat suite ColorVaultsStillTests is not run again, because this gate edits neither the flat drawing nor the scene compiler (P14)

## Phase 10: Stills (lead)

- [X] T-R03G1607-035 (lead) Copy the six PNGs into `docs/apps/color-vaults/stills-guide/ios27/` and write `SHA256SUMS`
  there with `shasum -a 256`.
  - Expected: 6 stills, difference 0, the line `SHA256SUMS: ok`; the sums equal the `PROBE still` lines of row 26; the
    three earlier still folders are unchanged.
  - Check: `stills-copy-equal` (row 28): `python3 scripts/compare_stills.py --a
    docs/apps/color-vaults/stills-guide/ios27 --b <export>/docs/apps/color-vaults/stills-guide/ios27 --ids
    cv-001-past-clues cv-042-leak-clues cv-081-start-clues cv-001-celebration-reduced cv-081-portrait cv-081-close-clues
    --limit 0`.
  - Check: `earlier-stills` (row 29): `git diff --exit-code --stat <base> -- docs/apps/color-vaults/stills
    docs/apps/color-vaults/stills-lit docs/apps/color-vaults/stills-input`.
  - Requirements: FR-R03G1607-012, SC-R03G1607-008. Depends on: T-034. — Verified 2026-12-26: stills-copy-equal exit 0, SHA256SUMS ok (6 stills); earlier-stills exit 0
- [X] T-R03G1607-036 (lead) Look at the six stills in `docs/apps/color-vaults/stills-guide/ios27/`, in colour and in
  greyscale, record one sentence for each in quickstart.md, and commit them.
  - Expected (quickstart step 6): cv-001 past: room 1 square with stripes, beacon square and solid; cv-042: room 3 lit,
    its star crosshatched; cv-081 start: marks on every lit floor of depth 1; cv-081 close: the depth-3 marks readable;
    celebration: the marks visible in the brighter glow; portrait: the whole vault inside the frame.
  - If `cv-081-close-clues` cannot be read, the gate does not close and R1's alternative (a floor cell of 1.0 r for
    rooms of radius below 1) goes through the model, the contracts and T-030 … T-035 again. No picture is called device
    evidence. No run-check.
  - Requirements: FR-R03G1607-008, FR-R03G1607-012, SC-R03G1607-005, SC-R03G1607-008. Depends on: T-035. — Verified 2026-12-26: all six looked at in colour and greyscale, one sentence each in quickstart.md; the depth-3 marks of cv-081-close-clues can be read, though small

**Checkpoint:** the marks are drawn, measured, seen and stored on iOS 27.2.

## Phase 11: Evidence (lead)

- [X] T-R03G1607-037 (lead) Prove that no shared file was changed and that no private copy came in.
  - Work: beside the rows, read `git show --stat` of every commit of this gate: no path under `Packages/VisualCore`,
    `Packages/VisualCoreRendering`, `docs/api`, `Vendor/angle` or `External/projectm-ios`, and no `project.yml`, scheme,
    registration or entitlement. Read the new files against research D9: no own progress, list, hint route, limiter,
    comfort, framing or hue-mark body (P13).
  - Expected: row 19 prints N, a delta of 0; row 20 prints nothing. After a foreign lift both are read as plan
    §Run-checks says, with the later base named in the tick.
  - Check: `api` (row 19): `python3 scripts/check_public_api.py`.
  - Check: `shared-unchanged` (row 20): `git diff --exit-code --stat <base> -- Packages/VisualCore
    Packages/VisualCoreRendering docs/api`.
  - Requirements: FR-R03G1607-011, SC-R03G1607-008. Depends on: T-036. — Verified 2026-12-26: api and shared-unchanged exit 0; no commit of this gate touches a shared package
- [X] T-R03G1607-038 (lead) Measure CI group f alone, with the filter that `.github/workflows/ci.yml` holds then.
  - Expected: at most 459 s, a warning in the tick above 432 s (94 s before; 110 to 180 s predicted); core 185 tests in
    13 suites and scene 125 in 10 (161 and 109 at `<base>`). Above 459 s the group is split; no test is shortened.
  - Check: `ci-mirror-f` (row 30): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    ColorVaults`.
  - Requirements: SC-R03G1607-008. Depends on: T-031. — Verified 2026-12-26: ci-mirror-f exit 0 in 119 s with the build, limit 459 s; core 185 tests in 13 suites, scene 125 in 10

## Phase 12: Polish (lead)

- [X] T-R03G1607-039 (lead) Documents: `README.md` (the R03-G16 row and the date) and `docs/automatedtesting.md`
  (suites, counts, times, lessons, "Last updated").
  - Work: `README.md` is staged as a blob built from HEAD's text plus this gate's hunk (`git show HEAD:README.md`, `git
    hash-object -w`, `git update-index --cacheinfo`); the same edit goes into the working tree.
  - Expected: only facts with a run-check; `git diff --cached` shows this gate's hunks only. Commit and push.
  - Check: `docs` (row 31): `python3 scripts/validate_docs.py`.
  - Requirements: SC-R03G1607-008. Depends on: T-037, T-038. — Verified 2026-12-26: docs exit 0; README row (staged as a blob, this gate's sentence only) and two entries in docs/automatedtesting.md committed; the push follows with the next passing scan
- [X] T-R03G1607-040 (lead) The script tests of `scripts/test_scripts.py`, alone and one after the other, with no build,
  tick or ledger write beside them, in this or another gate; then the steering check.
  - Expected: OK three times, each with `--timeout 900`; `autocreator` exits 0.
  - Check: `script-tests-a` (row 32): `python3 scripts/test_scripts.py -k '__main__.[A-L]*'`.
  - Check: `script-tests-b` (row 33): `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'`.
  - Check: `script-tests-c` (row 34): `python3 scripts/test_scripts.py -k 'tool_tests_*'`.
  - Check: `autocreator` (row 35): `python3 scripts/validate_autocreator.py`.
  - Requirements: SC-R03G1607-008. Depends on: T-039. — Verified 2026-12-26: script-tests-a, -b and -c exit 0, 557, 508 and 356 tests; autocreator exit 0; the ledger tree unchanged by each
- [X] T-R03G1607-041 (lead) Read the runs of `.github/workflows/ci.yml` in the background; do not wait for them.
  - Expected: the state is quoted as printed. While the pushed commit has no finished run the tick says "CI read
    deferred" (owner's ruling of 2026-12-26) and claims no green run. A real failure is fixed; a runner-capacity cancel
    is rerun with `gh run rerun --failed`.
  - Check: `ci-read` (row 36): `gh run list --workflow ci.yml --branch main --limit 3`.
  - Requirements: SC-R03G1607-008. Depends on: T-040. — Verified 2026-12-26: CI read deferred (owner's ruling of 2026-12-26). Run 52036946061 was pending; runs 52025726166 and 52023867461 were cancelled, no green run is claimed. The commits of this gate are not pushed yet

## Phase 13: Reconcile, converge, close (lead)

- [X] T-R03G1607-042 (lead) Reconcile `specs/r03-g16-07-onboarding-progression-and-accessib/` with the code and write
  the hand-over into this file.
  - Work: deviations become dated amendments below; "proposed" is dropped where a thing exists.
  - Hand-over to **R03-G16-08**: storing the progress. To **R03-G16-10**: the page and its reading order, the panel
    after a check (the check sentence alone, spoken once), the hint ladder's reset, the selected part's label and
    value as text, the legend of the fills, the package manifest. To **X-R03-G16**: the iOS 26.5 pass of rows 26 and
    27, the six `ios26` stills at most 2/255 apart, the registration. To **device testing**: the list at the top of
    this file.
  - Expected: each line names its gate; `docs-r2` (the argv of row 31) exits 0.
  - Requirements: FR-R03G1607-009, FR-R03G1607-012, SC-R03G1607-008. Depends on: T-039. — Verified 2026-12-26: amendments A1 to A5 and the hand-over to R03-G16-08, R03-G16-10, X-R03-G16 and device testing are written; docs-r2 exit 0
- [X] T-R03G1607-043 (lead) Run `/speckit-converge`, then `/speckit-implement` for what it appended to this file, each
  through its skill, until converge appends nothing.
  - Expected: a last round with nothing appended. An edit in Core or Scene repeats the rows of its window as `-rN`; an
    edit in a file the simulator compiles refreshes the export and repeats rows 26 to 28.
  - Requirements: all. Depends on: T-041, T-042. — Verified 2026-12-26: converge round 1 appended nothing (12 requirements, 5 stories, edge cases, P1 to P17); no implement round was needed
- [X] T-R03G1607-044 (lead) Close: no digest is 64 zeros, every row has an exit-0 record or its written ruling,
  `catalog` runs last (after any `planning_index.py build`); then `seal`, `record --result pass`, the `README.md` row
  as a blob, push, and `migration_ledger.py next`.
  - Expected: the ledger shows R03-G16-07 pass and names the next gate.
  - Check: `catalog` (row 37): `python3 scripts/build_catalog.py --check`.
  - Requirements: all. Depends on: T-043. — Verified 2026-12-26: catalog exit=0 (catalog last); 38 passing, 1 failed attempts; record R03-G16-07 pass; README row "R03-G16-07 pass (2026-12-26)" staged as a blob; no physical destination in the gate's argvs; the last pin ran after the last test edit.

## Dependencies

- T-003 → every draft. T-R03G1606-045 → T-001 → T-002 → T-004. So the drafts may run while R03-G16-06 closes, and every
  install waits for its record.
- Agent chains, parallel to each other after T-003:
  - A: T-005 → T-007 → T-013 → T-015 → T-017 → T-024;
  - B: T-006 → T-008 → T-009 → T-012 → T-014;
  - C: T-010 → T-020 → T-021 → T-026;
  - D: T-011 → T-016 → T-022 → T-023 → T-025 → T-027.
- The lead's drafts: T-017 → T-018; T-015 → T-019.
- T-004, T-014 and T-015 → T-028 → T-029. T-018, T-019, T-024, T-025 and T-029 → T-030. T-026, T-027 and T-030 → T-031 →
  T-032 → T-033 → T-034 → T-035 → T-036 → T-037.
- T-038 follows T-031 and runs while nothing else uses the machine. T-037 and T-038 → T-039 → T-040 → T-041; T-039 →
  T-042; T-041 and T-042 → T-043 → T-044.
- Stories: US1 reads the progress type of Phase 2 for its cards. US2 has no story before it. US3 needs none; US4 adds
  the room hints to US3's file; US5 adds the comfort mapping to US4's file and draws US4's marks in its stills.

## Parallel example

After T-003 one message starts four agents: A with T-005, B with T-006, C with T-010, D with T-011; each goes on along
its chain. The lead meanwhile drafts T-018 and T-019 as soon as A hands over the names, and closes R03-G16-06. Every
`swift test`, mirror, simulator run and script-test run is alone.

## Implementation strategy

- **MVP:** Phases 1 and 2, US1 and US2: a new player learns the turn and moves on through the levels.
- **Increments:** US3 (words and hints), US4 (marks and spoken hints), US5 (calm visuals, first view, stills). The Core
  window can be committed before the marks are drafted. The gate closes only with all five stories.

## Coverage

| Requirement | Tasks |
|---|---|
| FR-R03G1607-001 tutorial contract | T-004, T-006, T-007, T-029 |
| FR-R03G1607-002 idea cards | T-006, T-007, T-029 |
| FR-R03G1607-003 opening rule | T-005, T-008, T-009, T-028, T-029 |
| FR-R03G1607-004 level list, locked reasons | T-005, T-009 … T-011, T-028, T-029, T-031, T-033 |
| FR-R03G1607-005 seven sentences | T-012, T-013, T-029 |
| FR-R03G1607-006 three hint levels | T-012, T-013, T-029 |
| FR-R03G1607-007 special hints, cost | T-012, T-013, T-029 |
| FR-R03G1607-008 marks; off is byte-identical | T-001, T-016 … T-018, T-020 … T-022, T-030, T-031, T-033, T-034, T-036 |
| FR-R03G1607-009 accessibility, room hints, 44 points | T-010, T-011, T-014 … T-016, T-019, T-025, T-030, T-033, T-034, T-042 |
| FR-R03G1607-010 comfort, celebration, cues | T-004, T-023, T-024, T-026, T-027, T-030, T-031, T-033, T-034 |
| FR-R03G1607-011 progress encoding, no clock, settings | T-004, T-005, T-008, T-009, T-023, T-028, T-029, T-033, T-037 |
| FR-R03G1607-012 first view, stills | T-001, T-025, T-027, T-030, T-032, T-033, T-035, T-036, T-042 |

| Success criterion | Tasks |
|---|---|
| SC-R03G1607-001 transcript, 10 lessons | T-006, T-029 |
| SC-R03G1607-002 open set on every prefix | T-008, T-009, T-028, T-029 |
| SC-R03G1607-003 7 of 7 sentences | T-012, T-014, T-029 |
| SC-R03G1607-004 hints on 100 levels | T-012, T-029 |
| SC-R03G1607-005 mark parity, contrast, equal marks | T-016, T-018, T-020, T-022, T-027, T-030, T-033, T-036 |
| SC-R03G1607-006 limiter, preview, Reduce Motion | T-023, T-026, T-027, T-030, T-033 |
| SC-R03G1607-007 digests, 6 refusals, nine earlier suites | T-008, T-009, T-028, T-029, T-033 |
| SC-R03G1607-008 200 first views, sizes, stills, earlier pins | T-001, T-002, T-011, T-025, T-027, T-030, T-033 … T-042 |

| Acceptance scenario | Task and test |
|---|---|
| US1 AC1 first instruction | T-006 `transcriptShowsEachInstructionOnce`, `contractHasFourStepsAndTexts` |
| US1 AC2 an accepted turn | T-006 `transcriptShowsEachInstructionOnce` |
| US1 AC3 cv-002, then `free`, finished | T-006 `transcriptShowsEachInstructionOnce` |
| US1 AC4 card once | T-006 `cardsShowTheCatalogNoteOnce` |
| US1 AC5 tutorial off | T-006 `instructionsOnlyOnLevelsOneAndTwo`; T-023 `cuesMapAndFollowComfort` |
| US2 AC1 only level 1 open | T-009 `openingRuleHoldsOverEveryPrefix` |
| US2 AC2 next level | T-009 `openingRuleHoldsOverEveryPrefix` |
| US2 AC3 band opener | T-009 `openingRuleHoldsOverEveryPrefix` |
| US2 AC4 locked reasons, announced | T-009 `lockedLevelsGiveTheirReason`; T-011 `testLevelListAndPanel` |
| US2 AC5 solved level again | T-009 `listShowsBandsStatesAndLastLevel` |
| US2 AC6 last level; resumed step | T-009 `listShowsBandsStatesAndLastLevel`; T-011 `testLevelListAndPanel`; T-006 `restoreLandsOnEveryStep` |
| US3 AC1 astray and lit | T-012 `sevenKindsHaveTheirSentence` |
| US3 AC2 astray and dark | T-012 `sevenKindsHaveTheirSentence` |
| US3 AC3 leak | T-012 `sevenKindsHaveTheirSentence` |
| US3 AC4 clash clause | T-012 `clashClauseFollowsAnotherKind` |
| US3 AC5 solved, out of moves, impossible | T-012 `sevenKindsHaveTheirSentence`, `outOfMovesComesFirst` |
| US3 AC6 three hint levels | T-012 `hintLevelsNameTheWitness` |
| US3 AC7 already solving; not enough moves | T-012 `specialHints` |
| US4 AC1 equal marks | T-016 `equalMarksExactlyWhenTheTargetHolds`, `fourteenMarksAreDistinct`; T-022 `testMarksMatchTheTwin` |
| US4 AC2 dark floor, two star marks | T-016 `darkFloorsCarryNoMark`, `fourteenMarksAreDistinct`; T-022 `testMarksMatchTheTwin` |
| US4 AC3 preview | T-022 `testMarksMatchTheTwin` (P10) |
| US4 AC4 clues off | T-016 `coverageZeroIsBitEqual`; T-022 `testCluesOffFramesAreUnchanged`; T-034 |
| US4 AC5 element order, Reset view | T-025 `fixtureElementsAreLargeAndOrdered`; T-016 `controlsCarryRoomHints`; T-034 (`testCameraDragOffersResetView` of R03-G16-06) |
| US4 AC6 room hints | T-014 `roomHintsOfEveryCase`; T-016 `controlsCarryRoomHints` |
| US4 AC7 no sweep needed | T-025 `fixtureElementsAreLargeAndOrdered`; T-034 (`testElementActionsDriveThePureController` of R03-G16-06) |
| US5 AC1 reduced celebration, reduced graph | T-023 `reducedCelebrationIsNeverClipped`; T-034 (`testReduceFlashingHalvesTheGlowAndLimits` of R03-G16-05) |
| US5 AC2 outlined counter | T-023 `cuesMapAndFollowComfort` |
| US5 AC3 no shake or wobble | T-023 `cuesMapAndFollowComfort` |
| US5 AC4 beat 0, camera cut | T-023 `cuesMapAndFollowComfort`; T-027 `testReduceMotionFramesAreEqual` |
| US5 AC5 22 points; Reset view | T-025 `twoHundredFirstViewsKeepTheMargin`, `resetViewReturns` |

| Edge case (spec order) | Task and test |
|---|---|
| Refused or cancelled turn in the tutorial | T-006 `refusalsAndControlsCompleteNothing` |
| Undo, redo, restart, check in the tutorial | T-006 `refusalsAndControlsCompleteNothing` |
| cv-002 solved the long way | T-006 `transcriptShowsEachInstructionOnce`; T-012 `outOfMovesComesFirst`, `specialHints` |
| cv-001 the long way | T-012 `outOfMovesComesFirst` |
| A tie of six turns | T-012 `hintLevelsNameTheWitness` |
| A hint on a pinned gate | T-012 `levelTwoHintsSolveEveryLevel` |
| Hint on an ended play | T-012 `specialHints` |
| Hint past the solver's budget | T-012 `specialHints` |
| A failed check, then a turn | T-012 `outOfMovesComesFirst` |
| The solved glow before the check | T-023 `solvedPreviewIsLimited` |
| A deep room | T-025 `fixtureElementsAreLargeAndOrdered` |
| The unlit fallback draws the frame | T-022 `testFallbackShowsTheNotice`; T-023 `noticeOnlyUnderTheFallback` |
| GPU objects released or context lost | T-022 `testCluesReturnAfterRelease` |
| Damaged progress | T-009 `malformedFixturesAreRefused` |
| Unreadable curriculum | T-006 `cardsShowTheCatalogNoteOnce` (P12) |
| All levels solved | T-009 `listShowsBandsStatesAndLastLevel` |

| Impossible state (spec) | Test |
|---|---|
| A level open against the rule; an unaided mark on an unsolved level | T-009 `openingRuleHoldsOverEveryPrefix`, `malformedFixturesAreRefused` |
| An instruction elsewhere; a step beyond 4 | T-006 `instructionsOnlyOnLevelsOneAndTwo`, `restoreLandsOnEveryStep` |
| A hint that changes the play or names a pinned gate | T-012 `hintsChangeNothing`, `levelTwoHintsSolveEveryLevel` |
| Equal marks while the target fails, or different while it holds | T-016 `equalMarksExactlyWhenTheTargetHolds` |
| A mark on a dark floor, or against its colour | T-016 `darkFloorsCarryNoMark`; T-022 `testMarksMatchTheTwin` |
| A second copy of shared logic | T-031 row 17; T-037 (read, P13) |

| Counterexample (spec) | Test |
|---|---|
| 1 Two hues that look alike | T-012 `sevenKindsHaveTheirSentence`; T-014 `roomHintsOfEveryCase`; T-027 `testGuideStills` |
| 2 A leak told by a tint | T-012 `sevenKindsHaveTheirSentence`; T-027 `testGuideStills`; T-036 |
| 3 A clash that is never named | T-012 `clashClauseFollowsAnotherKind` |

| Named test of plan §Tests by name | Task |
|---|---|
| `rulesCarryVaultValues`, `cardIDsAreTheIdeaLevels`, `openingRuleHoldsOverEveryPrefix`, `canonicalBytesAndDigests`, `malformedFixturesAreRefused`, `listShowsBandsStatesAndLastLevel`, `lockedLevelsGiveTheirReason` | T-009 |
| `contractHasFourStepsAndTexts`, `transcriptShowsEachInstructionOnce`, `refusalsAndControlsCompleteNothing`, `restoreLandsOnEveryStep`, `instructionsOnlyOnLevelsOneAndTwo`, `cardsShowTheCatalogNoteOnce`, `tenLessonsSolveOnlyAtTheirLastTurn` | T-006 |
| `sevenKindsHaveTheirSentence`, `clashClauseFollowsAnotherKind`, `outerVaultIsNamed`, `outOfMovesComesFirst`, `hintLevelsNameTheWitness`, `levelTwoHintsSolveEveryLevel`, `levelThreeNamesTheFinalHue`, `specialHints`, `hintsChangeNothing` | T-012 |
| `roomHintsOfEveryCase` | T-014 |
| `fourteenMarksAreDistinct`, `constantsHold`, `equalMarksExactlyWhenTheTargetHolds`, `darkFloorsCarryNoMark`, `coverageZeroIsBitEqual`, `coverageDarkensAfterTheCap`, `centreOfARoomIsTheMiddleOfAMark`, `controlsCarryRoomHints` | T-016 |
| `cuesMapAndFollowComfort`, `noticeOnlyUnderTheFallback`, `reducedCelebrationIsNeverClipped`, `solvedPreviewIsLimited` | T-023 |
| `twoHundredFirstViewsKeepTheMargin`, `squareViewIsTheAuthoredCamera`, `resetViewReturns`, `fixtureElementsAreLargeAndOrdered` | T-025 |
| `testLevelListAndPanel`, `testLargestTextWraps` | T-011 |
| `testMarksMatchTheTwin`, `testMarksWithHighlightMatchTheTwin`, `testCluesOffFramesAreUnchanged`, `testCluesReturnAfterRelease`, `testClueUniformCounts`, `testFallbackShowsTheNotice` | T-022 |
| `testReduceMotionFramesAreEqual`, `testCelebrationFactorOneIsUnchanged`, `testGuideStills` | T-027 |

| Run-check row | Task | | Run-check row | Task |
|---|---|---|---|---|
| 1 `baseline` | T-001 | | 20 `shared-unchanged` | T-037 |
| 2 `api-before` | T-002 | | 21 `documented-core` | T-029 |
| 3 `cv-api-before` | T-002 | | 22 `documented-scene` | T-030 |
| 4 `host-build` | T-004 | | 23 `documented-experience` | T-031 |
| 5 `progress-host-1` | T-028 | | 24 `type-check-scan` | T-031 |
| 6 `progress-host-2` | T-028 | | 25 `sim-build-27` | T-032 |
| 7 `progress-host-3` | T-029 | | 26 `guide-sim-27` | T-033 |
| 8 `tutorial-host` | T-029 | | 27 `earlier-sim-27` | T-034 |
| 9 `feedback-host` | T-029 | | 28 `stills-copy-equal` | T-035 |
| 10 `clues-host` | T-030 | | 29 `earlier-stills` | T-035 |
| 11 `firstview-host` | T-030 | | 30 `ci-mirror-f` | T-038 |
| 12 `earlier-progress` | T-029 | | 31 `docs` | T-039 |
| 13 `host-scene-all` | T-030 | | 32 `script-tests-a` | T-040 |
| 14 `cv-look-pin-line` | T-030 | | 33 `script-tests-b` | T-040 |
| 15 `cv-scene-pins` | T-030 | | 34 `script-tests-c` | T-040 |
| 16 `cv-interaction-pin` | T-030 | | 35 `autocreator` | T-040 |
| 17 `cv-no-vc-copy` | T-031 | | 36 `ci-read` | T-041 |
| 18 `cv-api` | T-031 | | 37 `catalog` | T-044 |
| 19 `api` | T-037 | | | |

Conditional checks: `baseline-r2` (T-001), `progress-host-4` … (T-029), `sim-build-27-r2` (T-032), `docs-r2` (T-042), a
split of row 27 by suite (T-034) and `-rN` reruns.

## Points for the lead (tasks step, 2026-12-26)

Ruled by the lead on 2026-12-26: every recommendation P1 … P17 is accepted; P5, P8 and P9 also stand in research and
spec.

Found while drafting, against the documents and the source at `e9f8f08e5`. Each has a recommendation, which the tasks
above already follow.

1. **P1 — When may this gate start?** The spec asks for R03-G16-06 to be recorded "before this gate is recorded"; the
   plan's `<base>` is the commit that records it, and rows 1, 14 to 16, 20 and 29 compare with it. The plan also reads
   as if the pool change came on top of that commit; it is already below it (`ed4933388`). *Recommendation:* drafts now,
   installs after the record; reword the plan's `<base>` to "the commit that records R03-G16-06".
2. **P2 — Eight plan agents, four allowed.** The plan's E also writes both `ColorVaultsClues.swift` and its test.
   *Recommendation:* the ownership table above; correct the plan's owner column at the analyze step.
3. **P3 — The simulator proof of the levelled pool is open** (T-R03G1705-042 of R03-G17-05). Row 27 asserts the five
   lit digests over that change, so a difference there may come from the other gate. *Recommendation:* read that proof
   before T-034; if it is still open, a failure of row 27 is first compared with an export of `<base>`.
4. **P4 — Rows 5 and 6 must pass while the digests are unpinned.** The plan expects "digests printed", but the pattern
   the fixture follows (Polar Waveglass) fails on 64 zeros, and its first run did. *Recommendation:* the pin rule above:
   64 zeros prints and passes, and T-044 checks that none is left.
5. **P5 — The clash-only test level of research D2 clashes with chamber 0**, so by ruling R4 it gives the outer-vault
   sentence, not "Chambers a and b are both lit …". *Recommendation:* a second level with shifts 0, 1, 1: rooms 1 and 2
   both show hue 4, the target holds, and siblings share a wall. Add it to research D2 and data-model.
6. **P6 — `resources: [.copy("Fixtures")]` needs the folder**, but row 4 builds the manifest before the fixture exists.
   *Recommendation:* the resource line enters in T-028 with the file.
7. **P7 — The planning model lies in no repository folder.** Quickstart step 1 and research D0 name `<model folder>` and
   `model/`, and no row runs it. *Recommendation:* keep it in `.autonomy/private/lead-scripts/g1607`, run it in T-002
   without a run-check, and say so in the quickstart.
8. **P8 — No document gives the stills' size, setting or camera, and the earlier 256 px would fail.** At 256 px the
   model's figures scale to about 5 pixels for a depth-1 mark at the first view and 3 for a depth-3 mark in the close
   view; the plan needs 12. *Recommendation:* 1,024 × 1,024 px for the five square stills (about 20 and 13 pixels), 390
   × 844 px for the portrait. Close: cv-081 at its start, yaw 0.6, pitch 1.2, distance 1.2 r. Celebration: cv-001 at
   its target, factor 1.25, Reduce Flashing, marks on. Portrait: cv-081 at its start, marks off, as its name says. Row
   28 then takes longer than the predicted 1 s.
9. **P9 — The contrast limit does not say which pixels and which frame.** SC-005 says "luminance ratio of floor to mark"
   in the close still, and the plan's 1.54 is "before the glow pass". *Recommendation:* the same pixel with marks off
   and on, only where the twin's coverage is 1, on the stored frame after the glow, because that is what a player sees.
10. **P10 — No named test covers US4 AC3** (marks and colours of one previewed setting in one frame).
    *Recommendation:* one more assertion in `testMarksMatchTheTwin`; the count of 11 stays.
11. **P11 — No named test covers "No setting changes the play or the progress"** (FR-011). *Recommendation:* a settings
    sweep inside `cuesMapAndFollowComfort`; the count of 12 stays.
12. **P12 — "Unreadable curriculum" cannot be produced in a test**, because `cardNotes` reads the bundled file once.
    *Recommendation:* `cardsShowTheCatalogNoteOnce` asks the shared `ideaCard(levelID:notes:enabled:)` with an empty
    table; the `catch` branch is read, and the tick says so.
13. **P13 — Row 17 finds copied GLSL only.** The spec also forbids a second progress, list, hint route, limiter, comfort
    or framing body. *Recommendation:* the lead reads the new files against research D9 in T-037; no new row.
14. **P14 — The flat still suite is not run again** (`ColorVaultsStillTests`); row 29 only shows that its files did not
    change. *Recommendation:* accept it: this gate edits neither the flat drawing nor the scene compiler, and row 13
    asserts the five scene digests. The tick of T-034 says so.
15. **P15 — `hint` takes a level beside the play, which holds its own.** The contract does not say what happens when
    they differ. *Recommendation:* state in the contract that the caller passes the play's level, as every caller
    does, and let a different one give `.none`.
16. **P16 — No row builds the new scene code in Release**; only CI does. *Recommendation:* no row, because no test
    support enters a library target; a Release failure in CI is fixed before the next gate.
17. **P17 — The plan gives no test counts for rows 13, 27 and 30**, although an exit code alone does not prove them.
    *Recommendation:* add them to the plan at the analyze step: 108 scene and 161 core tests in the last recorded runs,
    so 124 and 185 with this gate's 16 and 24; 33 in row 27. They change if R03-G16-06's converge adds a test.
    (It added three: 125 and 185, and 35 in row 27.)

## Amendments (reconcile, 2026-12-26)

1. **A1 — Three guide tests were corrected after the first simulator run.** `guide-sim-27` (exit 65) failed in
   `testLevelListAndPanel`, `testLargestTextWraps` and `testGuideStills`; each cause was in the test (T-011, T-027). The
   contrast is judged on the floor's top face, because the thin side wall also takes part in the draw but was sampled
   where no mark lies. The limit of 1.2 is unchanged. `guide-sim-27-r2` passed 11 of 11.
2. **A2 — The record of `guide-sim-27-r2` was committed one commit before the corrected test file.** Both runs used the
   file that is now in the repository (compared byte for byte with the export).
3. **A3 — Test counts.** Core 185 tests in 13 suites, scene 125 in 10, guide 11, earlier simulator suites 35. The CI
   group took 119 s with the build.
4. **A4 — The depth-3 marks are readable in the close still, but only just** at 1,024 pixels (quickstart step 6). R1
   stands: at the first view they are not readable, and zoom, orbit and the readings in words carry those rooms.
5. **A5 — The type-check scan was cold only where it had to be:** 55 objects for this game's files were new in
   `type-check-scan`, so it needed no repeat.

## Hand-over

- **R03-G16-08:** storing the progress.
- **R03-G16-10:** the page and its reading order; the panel after a check (the check sentence alone, spoken once); the
  hint ladder's reset after a turn, undo, redo or restart; the selected part's label and value as text; the legend of
  the fills; the package manifest.
- **X-R03-G16:** the iOS 26.5 pass of rows 26 and 27, six `ios26` stills at most 2/255 apart, the registration.
- **Device testing:** the list at the top of this file.
