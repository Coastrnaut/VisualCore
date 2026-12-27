# Tasks: R03-G18-06 — Wavefront Weaver: Touch and spatial interaction

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/shared.md](contracts/shared.md), [contracts/interaction.md](contracts/interaction.md),
[quickstart.md](quickstart.md), [checklists/interaction.md](checklists/interaction.md) (40 of 40; its corrections
F1 … F24 are in the documents and bind here)

**Date**: 2026-12-27

**Corrected at tasks, 2026-12-27**: the eleven contradictions found while drafting (K1 … K11) are settled in the plan,
the research, both contracts, the quickstart and the spec; each place carries this date.

**Format**: `- [ ] T-R03G1806-NNN [P?] [USn?] (owner) title`, then Files, Work, Expected, Check, Requirements and
Depends on. `[P]` runs beside the other owners' open tasks, because it writes other files; `[USn]` names the user story
of spec.md; the owner is the lead or one agent A … J. `T-0NN` is short for `T-R03G1806-0NN`; FR-0NN and SC-0NN are short
for FR-R03G1806-0NN and SC-R03G1806-0NN.

**No device and no owner tasks.** Touch latency, feel, VoiceOver and hardware keyboards on D1 → D2 → D3 belong to the
device campaign after ImplementationLock-100 (`guard-device`; D3 is never updated from iPadOS 26.5). No argv here names
a physical destination, and no simulator figure is a device figure.

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G18-06 --name <name> [--timeout <s>] --
  <argv>`. "Row n" is a row of plan.md §Run-checks; each task writes its argv out.
  - Argument lists only: no shell wrapper, pipe, redirection or inline script. Relative paths only. A new name for
    every run.
  - An argv that starts with `timeout 540` needs no option. Every other check takes `--timeout 540` before the `--`,
    except the three script-test runs (`--timeout 900`).
  - The `|` in a quoted `--filter` value is alternation inside one argument.
  - A rerun takes the next free `-rN`, for row 27 also in `--result-name`. Pin reruns take `interaction-host-4` and up.
    A failed record stays.
  - The write switch `TEST_RUNNER_VC_WRITE_STILLS` lives in the shell environment of row 27 alone, never in an argv.
- **Exit 0 is not enough** for rows 5, 6, 9, 19 … 23, 27, 35 and 44: a filter or an `--only-testing` name that matches
  nothing also exits 0. The tick quotes every line `Test run with <n> tests` and `Executed <n> tests`. A smaller number
  than the one named here fails the row; a test added later changes the number here first. Rows 7 and 34 exit 0 with
  warnings too: their tick quotes the number of "took … to type-check" lines that name a file of this gate, which must
  be 0.
- **Ticks:** a box is ticked only after `exit=0` was read in the run-check record. The one row that must fail
  (`spires-undo-red`, row 43) is ticked after its failure was read; it stays on record as a failed attempt. The tick
  names the date, the checks and every count as the log prints it. An agent's report is never evidence. No tick,
  run-check or ledger write happens while script tests run.
- **No assertion on wall-clock time.** Times are read from the logs and compared by the lead.
- **`<base>`** is HEAD at T-001, at or after `40a437737`, written out as a hash. One value serves the gate.
  Only row 1 looks at VisualCore, so a later VisualCore commit of R03-G17-06 disturbs no other row.
- **`<export>` and `<clone>`** are written as relative paths; the real path stands only in the attested argv. `<clone>`
  is an APFS clone of the working tree (`cp -c -R`), because a `git archive` export leaves the submodule empty. The
  export is this gate's own folder (`vc-export-g1806`), outside the Documents folder. Another gate's folder is never
  removed. Every simulator run of this gate starts from `<export>` on iOS 27.2. The only exception is the reference
  regression, whose steps name their own destinations.
- **Paths:** `V/` is `Packages/VisualCore/`, `W/` is `Packages/ExperiencesRound03/WavefrontWeaver/`, `S/` is
  `Packages/ExperiencesRound03/ColorAlchemySpires/`. Argvs are written in full.
- **Order:** tests are drafted before or together with the code they prove, against the contract. A Swift target
  compiles only as a whole, so the drafts of US1 … US5 are installed together (T-047, T-048, T-050); each story's tests
  are named in its phase and are read there.

### Ownership (one writer per file)

| Owner | Files | Tasks |
|---|---|---|
| Lead | `Packages/ExperiencesRound03/Package.swift`; `docs/api/visualcore-public-api.txt`; `Packages/VisualCore/README.md`; `docs/apps/color-alchemy-spires/package-manifest.json`; `docs/apps/wavefront-weaver/stills-input/ios27/`; `README.md`; `docs/automatedtesting.md`; this spec directory; the pin literal | T-001, T-002, T-008 … T-011, T-013 … T-015, T-047 … T-060 |
| Agent A | `V/Sources/VisualCoreParameters/DrawnStatePacer.swift`, `V/Tests/VisualCoreParametersTests/DrawnStatePacerTests.swift` | T-003, T-004 |
| Agent B | `V/Sources/VisualCoreScenes/CarrySession.swift`, `V/Tests/VisualCoreScenesTests/CarrySessionTests.swift`, `S/Scene/ColorAlchemySpiresInteraction.swift`, `S/Scene/ColorAlchemySpiresInputMap.swift`, `S/SceneTests/ColorAlchemySpiresInteractionTests.swift` | T-005 … T-007, T-012 |
| Agent C | `W/Scene/WavefrontWeaverPicking.swift` | T-020, T-022, T-026 |
| Agent D | `W/Scene/WavefrontWeaverInteraction.swift` | T-018, T-024, T-028, T-032, T-044 |
| Agent E | `W/Scene/WavefrontWeaverInputMap.swift` | T-016, T-031, T-039, T-043 |
| Agent F | `W/Scene/WeaveShading.swift`, `W/Experience/WavefrontWeaverShaders.swift`, `W/Experience/WavefrontWeaverLitDrawing.swift`, `W/Experience/WavefrontWeaverGeometryDrawing.swift`, `W/Experience/WavefrontWeaverFrameDriver.swift` | T-034, T-036, T-037, T-045 |
| Agent G | `W/SceneTests/WavefrontWeaverInteractionTests.swift`, `W/SceneTests/Fixtures/interaction-transcripts.json` | T-017, T-023, T-027, T-030, T-038, T-042 |
| Agent H | `W/SceneTests/WavefrontWeaverHighlightTwinTests.swift`, `W/ExperienceTests/WavefrontWeaverHighlightParityTests.swift` | T-033, T-035 |
| Agent I | `W/Experience/WavefrontWeaverInputView.swift`, `W/ExperienceTests/WavefrontWeaverInputTests.swift` | T-040, T-041, T-046 |
| Agent J | `W/SceneTests/WavefrontWeaverReachTests.swift` | T-019, T-021, T-025, T-029 |

- Agents draft outside the repository, hand each file over separately, and never build, run tests, tick, commit or
  push. After the install the file is the lead's.
- **Other gates write some of these files too:** `Package.swift`, `README.md`, `docs/automatedtesting.md`, the API
  baseline and `Packages/VisualCore/README.md` are read again before each edit, and only this gate's hunks are staged.
  `README.md` is staged only as a blob of HEAD's text plus this gate's hunk, never with `git add` or `git commit -a`.
- **Rules for every file:** Swift 6 strict concurrency; `///` docs with range, cost and determinism; plain `catch`
  around typed throws; loops instead of nested literals in tests; no clock, random source, absolute path, e-mail- or
  UUID-shaped literal; GL and UIKit code in `#if os(iOS)`; game GLSL redefines no `vc_` function.

### Windows

- **The VisualCore window comes first.** T-008 … T-011 are the only tasks that change `Packages/VisualCore`. Nothing of
  Wavefront Weaver is installed or committed before the lift commit of T-010, because R03-G17-06 and R03-G19-06 wait
  for `DrawnStatePacer`.
- **One VisualCore commit is open at a time.** R03-G17-06 makes its own. **This gate's window opens after the reference
  rows of R03-G17-06 are green** (`reference-1`, `reference-2-x` and `visualcore-tests`, T-R03G1706-011), and it closes
  when T-011 is recorded. The window of R03-G19-06 opens after that. Both may draft against L1, and use it in their game
  code, from the lift commit on.
- **The other windows:** the Spires repair (T-013), the pure pieces (T-014, T-047), the controller (T-048, T-049) and
  the iOS layer (T-050). Each is closed by its commit.
- Before each install `pgrep -fl 'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing and
  `git status --short Packages docs/api` shows no foreign file. Nothing is edited while a run compiles the working tree.
- **Commits:** explicit paths, no trailers. Each push follows a `python3 scripts/prepush_scan.py` whose result was read.

### RECORD rule

- `pinnedInteractionDigest` starts as "RECORD". While it does, the test prints `PROBE ww-interaction-digest <hex>` and
  passes. Two exit-0 runs on one tree must print the same value. Then the lead writes it, and a third run asserts it.
- No commit holds the literal "RECORD".
- Existing pins are never edited: the Spires digest `3fdf6019…341ffc`, the look digest `c5a4dbef…74c4` and the five
  scene digests. If one moves, the change is wrong, not the pin.
- The interaction digest covers actions, not meshes, so it holds in every build type.

### Fixtures (deterministic; no seed is needed because nothing is random)

The levels are those of the stored curriculum at their start. The values were read again from the stored JSON at tasks
time. They are the expected side of `levelFactsMatchTheFixture`, not evidence.

| Level | Size | Sources: cell, phase, controls | Budget | Rocks | Used for |
|---|---|---|---|---|---|
| ww-001 | 3 × 3 × 1 | s0 (0,0,0) 11, turns | 5 | none | dial, ring, camera, refusals, stills |
| ww-021 | 4 × 3 × 1 | s0 (3,2,0) 11, moves | 7 | (0,2,0) | ball, opposite, interrupted, `blockedCell` |
| ww-026 | 4 × 4 × 1 | s0 (3,3,0) 9, moves and turns | 6 | (1,3,0) | ball and ring |
| ww-058 | 4 × 4 × 1 | s0 (1,1,0) 10, moves | 7 | none | the scrub; forbidden (3,3,0), (0,0,0) |
| ww-061 | 4 × 3 × 2 | s0 (3,1,1) 8, moves | 8 | (1,1,1), (1,0,1) | layers, stills |
| ww-062 | 4 × 4 × 2 | s0 (3,0,1) 8, fixed; s1 (3,3,1) 10, moves | 8 | none | blocked drag |
| ww-081 | 4 × 4 × 2 | s0 (3,3,1) 3, turns; s1 (3,1,0) 8, moves; s2 (3,1,1) 10, turns | 9 | (2,1,0), (0,0,0), (2,3,1) | stack, camera, stills |

- **`r03-g18-cx-parity`** is rebuilt in agent G's file from `W/CoreTests/WavefrontWeaverTestFixtures.swift` (3 × 1 × 1,
  wavelength 2, s0 at (0,0,0) with phase 0, targets (1,0,0) and (2,0,0), budget 10, `certifiedImpossible`), because a
  test target cannot import another.
- **Transcripts:** `Fixtures/interaction-transcripts.json`, schema 1, sorted keys, synthetic timestamps, viewport
  390 × 844 unless a transcript names another. 41 transcripts: 16 touch, 2 ring, 1 opposite, 3 interrupted, 6 camera,
  12 refusal, 1 blocked. A step names a part ("ball 0", "ring 0", "mark 1"), never a coordinate.
- **End-to-end scenario:** each transcript runs events → controller → `WavefrontWeaverPlay.apply` → fingerprint and
  `WavefrontWeaverReplay.digest`, on the host and on the iOS 27.2 simulator.

### Lessons carried (applied up front)

- The write switch must be an absolute path in the shell. A suite that writes other stills stays out of row 27; the one
  exception is Spires' input suite, whose `cas-…` names collide with none of the nine, and row 28 names its files.
- Frames are drawn at display scale: a simulator test reads the pixel size, it does not assume it (R03-G16-06 I28).
- `CarryGesture` keeps its own hover. A controller that only forgets its preview still sends the step at release (F1).
- The slow-expression scan reports only what it compiles again: this gate's build folders under `.build-typecheck` are
  removed first, and the new object files are counted (R03-G23-05 T-047).
- Contract and data model take the implemented names in the same commit as the code.

## Phase 1: Setup

- [X] T-R03G1806-001 (lead) Baselines, before any edit.
  - Files: none.
  - Expected: row 1 prints nothing; row 2 prints "undocumented: 0" and 6,614 declarations (with the 11 lines of
    R03-G17-06); row 3 prints 406 declarations, 0 undocumented.
  - Check: `baseline` (row 1): `git diff --exit-code --stat <base> --
    Packages/ExperiencesRound03/WavefrontWeaver Packages/ExperiencesRound03/ColorAlchemySpires
    Packages/VisualCore/Sources Packages/VisualCoreRendering/Sources docs/apps/wavefront-weaver
    docs/apps/color-alchemy-spires docs/api`.
  - Check: `api-before` (row 2): `python3 scripts/check_public_api.py`.
  - Check: `documented-decls-before` (row 3): `python3 scripts/check_public_api.py --packages
    Packages/ExperiencesRound03/WavefrontWeaver --baseline .build/r03g1806-ww-api-before.txt --update`.
  - Requirements: exit gates of spec.md.
  - Depends on: nothing. — Verified 2026-12-27: `<base>` = 83694c331. `baseline` printed nothing, `api-before` 6,614 declarations and 0 undocumented, `documented-decls-before` 406 and 0; all exit 0.
- [X] T-R03G1806-002 (lead) Freeze the names that cross two agents and write the ten briefs.
  - Files: none in the repository.
  - Work: the frozen list is contracts/shared.md and contracts/interaction.md. Each brief names its files, its contract
    section, the research decisions, the fixtures table and the tests of its tasks. A change goes into the contract
    first.
  - Expected: agents A and B start at once. C … J may draft at the same time; their installs wait for T-010.
  - Check: none.
  - Requirements: FR-001 … FR-012.
  - Depends on: nothing. — Verified 2026-12-27: one common brief and one message per writer (B; C and J; D and E; F; G; H; I; the lead takes A). No file stands in two of them.

## Phase 2: Foundational (blocks every story)

### The VisualCore lifts, their adoption and their own commit

- [X] T-R03G1806-003 [P] (agent A) Tests of `DrawnStatePacer`, written first.
  - Files: `Packages/VisualCore/Tests/VisualCoreParametersTests/DrawnStatePacerTests.swift` (new).
  - Work: 14 tests, all by frame numbers: `firstStateIsDrawnAtOnce` (default spacing 10), `spacingBelowOneActsAsOne`,
    `changeWaitsForTheTenthFrame` (A → B waits at frame 9, draws at 10), `newestWantedStateWins` (A → B → C draws C,
    once), `returnToTheDrawnStateChangesNothing`, `newStateOnEveryFrame`, `twoStateScrub`, `undoAndRedoBurst`,
    `replayAsksIsReady`, `repeatedFrameIsNoTime`, `lowerFrameCountsAfresh`, `extremeFramesDoNotTrap`,
    `recordCountsFromTheStepsLastFrame` (a 16-frame step, then a cut waits 10 frames), `equalScriptsGiveEqualPacers`.
  - Expected: over 600 frames "gaps at least 10, at most 6 changes in every window of 60, the last wanted state at most
    10 frames after the last request" (contracts/shared.md). Proven in T-008.
  - Check: none here.
  - Requirements: FR-010; SC-006 (host part).
  - Depends on: T-R03G1806-002. — Verified 2026-12-27: 14 tests, `pacer-host` exit 0.
- [X] T-R03G1806-004 (agent A) `DrawnStatePacer`.
  - Files: `Packages/VisualCore/Sources/VisualCoreParameters/DrawnStatePacer.swift` (new).
  - Work: the whole type exactly as contracts/shared.md §L1: `init(spacing:)`, `isReady(at:)`, `state(at:wanted:)`,
    `record(_:at:)`; readable `spacing`, `drawn`, `countedFrom`. "spacing ≥ 1; […] two changes at least `spacing` frames
    apart; first state at once" (data-model.md). No import, no game word.
  - Expected: T-003 passes in T-008.
  - Check: none here.
  - Requirements: FR-010; SC-006.
  - Depends on: T-R03G1806-003. — Verified 2026-12-27: the type of the contract; `pacer-host` exit 0.
- [X] T-R03G1806-005 [P] (agent B) Tests of `CarrySession`, written first.
  - Files: `Packages/VisualCore/Tests/VisualCoreScenesTests/CarrySessionTests.swift` (new).
  - Work: 14 tests with a small integer source and target: `carryOverTwoTargetsDropsOnce`,
    `releaseWithoutATargetSendsNothing`, `secondFingerEndsTheCarry`, `cancelledPointerEndsTheCarry`, `cancelThenSettle`,
    `unusableEventMakesTheRestInert`, `forgetDuringACarry` (no drop at release, the orbit stays, the next touch is
    normal), `forgetDuringAPress` (no selection at release), `forgetDuringACameraDrag` (it goes on),
    `forgetBetweenTouches`, `dropTargetIsNeverAskedForABlocker`, `nonFiniteEventsGiveAnEmptyOutput`,
    `reframeOnlyBetweenTouches`, `carryEqualsTheEvents` (a value rebuilt from the events).
  - Expected: every case of contracts/shared.md §L2 "Tests" has its test. Proven in T-008.
  - Check: none here.
  - Requirements: FR-001, FR-008; SC-001.
  - Depends on: T-R03G1806-002. — Verified 2026-12-27: 14 tests, `session-host` exit 0; each of six deliberate faults failed at least one of them in the author's scratch build.
- [X] T-R03G1806-006 (agent B) `CarrySession`.
  - Files: `Packages/VisualCore/Sources/VisualCoreScenes/CarrySession.swift` (new).
  - Work: the declarations and the order of contracts/shared.md §L2. "`carry` ≠ nil only while carrying; per-touch
    values reset at `settle()` with no pointer down" (data-model.md). `forget()` clears `carry` and `source` and, with a
    pointer down, sets `suppressed` and calls `gesture.makeInert()`.
  - Expected: T-005 passes in T-008.
  - Check: none here.
  - Requirements: FR-001.
  - Depends on: T-R03G1806-005. — Verified 2026-12-27: `session-host` exit 0; read by the lead against the contract.
- [X] T-R03G1806-007 (agent B) Color Alchemy Spires adopts `CarrySession` without a change of behaviour.
  - Files: `Packages/ExperiencesRound03/ColorAlchemySpires/Scene/ColorAlchemySpiresInteraction.swift`,
    `Packages/ExperiencesRound03/ColorAlchemySpires/Scene/ColorAlchemySpiresInputMap.swift` (only
    `session.gesture.resetView()`).
  - Work: the replacement table of research D2. `carryValue` becomes a computed value; `SpireCarry`, `picks`, every
    public declaration and every text stay. An undo during a carry still lets the release drop, as today; that is
    T-012's subject.
  - Expected: no test file is edited; T-009 passes.
  - Check: none here.
  - Requirements: FR-001; §Lift candidates of spec.md.
  - Depends on: T-R03G1806-006. — Verified 2026-12-27: proven in T-009; two sources, no recorded test edited.
- [X] T-R03G1806-008 (lead) Open the VisualCore window, install L1 and L2 with their tests. **The window opens after
  the reference rows of R03-G17-06 are green.**
  - Files: the four files of T-003 … T-006.
  - Work: read the exit-0 records `reference-1`, `reference-2-x` and `visualcore-tests` of R03-G17-06 first, and see
    that its VisualCore commit is in HEAD.
  - Expected: 14 tests of L1 and 14 of L2 pass; the scan compiles the new files and names none of them.
  - Check: `pacer-host` (row 5): `timeout 540 swift test --package-path Packages/VisualCore --filter
    DrawnStatePacerTests`.
  - Check: `session-host` (row 6): `timeout 540 swift test --package-path Packages/VisualCore --filter
    CarrySessionTests`.
  - Check: `type-check-scan-vc` (row 7): `timeout 540 swift build --package-path Packages/VisualCore --build-tests
    --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100`.
  - Requirements: FR-001, FR-010; SC-006.
  - Depends on: T-R03G1806-001, T-R03G1806-004, T-R03G1806-006, **T-R03G1706-011 (reference rows of R03-G17-06 green)**;
    no open VisualCore window of R03-G19-06. — Verified 2026-12-27: the three reference records of R03-G17-06 were green first. `pacer-host` 14, `session-host` 14, `type-check-scan-vc` exit 0 and names neither new file.
- [X] T-R03G1806-009 (lead) Install the Spires adoption and prove it behaviour-preserving.
  - Files: the two files of T-007; `docs/apps/color-alchemy-spires/package-manifest.json` (by the tool).
  - Expected: every Spires host suite passes with no test edited (329 test declarations at tasks time, 24 of them in
    `ColorAlchemySpiresInteractionTests`); the digest `3fdf601906bcd034f621172ebd7c26224def89a75b82092504911c30be341ffc`
    is asserted; the two edited sources are the only hashes that change. If a pin moves, the lift is corrected.
  - Check: `host-build` (row 8): `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests`.
  - Check: `adopt-host` (row 9): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    ColorAlchemySpires`.
  - Check: `adopt-pin-line` (row 10): `python3 scripts/compare_line_range.py <base>
    Packages/ExperiencesRound03/ColorAlchemySpires/SceneTests/ColorAlchemySpiresInteractionTests.swift 96 96`.
  - Check: `adopt-no-copy` (row 11): `git grep --no-index -L -F -e "var downSource" -e "var suppressed" -e "var
    pointers" -- Packages/ExperiencesRound03/ColorAlchemySpires/Scene/ColorAlchemySpiresInteraction.swift`.
  - Check: `spires-manifest-write` (row 12): `python3 scripts/check_package_manifest.py --experience
    r03-g05.color-alchemy-spires --write`.
  - Check: `spires-manifest` (row 13): `python3 scripts/check_package_manifest.py --experience
    r03-g05.color-alchemy-spires`.
  - Requirements: FR-001; exit gate "unchanged digests of any game that adopts a lift".
  - Depends on: T-R03G1806-007, T-R03G1806-008. — Verified 2026-12-27: `host-build` exit 0; `adopt-host` exit 0, 195 host tests in 17 suites (the other declarations are iOS tests); line 96 unchanged; `adopt-no-copy` lists the file; the manifest changed in the two edited sources only.
- [X] T-R03G1806-010 (lead) API baseline, README paragraph and the lift commit. **R03-G17-06 and R03-G19-06 can use L1
  from this commit on.**
  - Files: `docs/api/visualcore-public-api.txt` (by the tool), `Packages/VisualCore/README.md` (one paragraph on
    `DrawnStatePacer` beside `TickBlend`, one on `CarrySession` beside `CarryGesture`).
  - Work: read `git diff -- docs/api` before the commit. L3 is one line in
    `Packages/VisualCore/Sources/VisualCoreScenes/SteppedControls.swift` with one line in its text test. One commit
    holds the lifts with their tests, the adoption, the
    manifest, the baseline, the README and the ticks. Scan, then push.
  - Expected: only added lines, 8 of L1, 10 of L2 and 1 of L3, so 6,633 after 6,614. The baseline is a set: the 9 other
    public
    declarations of `CarrySession` have the text of existing ones. No
    line is lost; 0 undocumented.
  - Check: `api-update` (row 14): `python3 scripts/check_public_api.py --update`.
  - Check: `api` (row 17): `python3 scripts/check_public_api.py`.
  - Check: `documented-api-scenes` (row 18): `python3 scripts/check_documented_api.py --sources
    Packages/VisualCore/Sources/VisualCoreScenes`.
  - Check: `documented-api-parameters` (row 18): `python3 scripts/check_documented_api.py --sources
    Packages/VisualCore/Sources/VisualCoreParameters`.
  - Requirements: FR-001, FR-010; CLAUDE.md rule 13.
  - Depends on: T-R03G1806-009. — Verified 2026-12-27: `api-update` 6,633 lines, 19 added and none lost; `api` exit 0; both `documented-api` rows exit 0; two README paragraphs.
- [X] T-R03G1806-011 (lead) The reference regression in two chunks and the VisualCore tests, each run alone. Then the
  VisualCore window closes.
  - Files: none. `<clone>` is refreshed from the working tree after the lift commit.
  - Expected: 3 of 3 and 4 of 4 steps; every test of the two bundles passes (at least 934 + 14 and 100 + 14 test
    declarations). A later VisualCore change in this gate repeats rows 14 … 19 as `-r2`.
  - Check: `reference-1` (row 15): `python3 scripts/release_check.py --only reference-engine-xcframework
    reference-build-projectm-ios-sim reference-clean`.
  - Check: `reference-2-x` (row 16): `python3 <clone>/scripts/release_check.py --only
    reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27
    projectm-reference-ios26`.
  - Check: `visualcore-tests` (row 19): `timeout 540 swift test --package-path Packages/VisualCore --filter
    "VisualCoreScenesTests|VisualCoreParametersTests"`.
  - Requirements: constitution II-a; exit gates of spec.md.
  - Depends on: T-R03G1806-010. — Verified 2026-12-27: `reference-1` 3 of 3, `reference-2-x` 4 of 4 at the first run, `visualcore-tests` 948 and 114 tests; all exit 0. The VisualCore window is closed.

### The Spires repair, in its own commit

- [X] T-R03G1806-012 (agent B) A command during a carry stops the drop in Spires: the test, then the repair.
  - Files: `Packages/ExperiencesRound03/ColorAlchemySpires/SceneTests/ColorAlchemySpiresInteractionTests.swift` (one
    test, below line 96), `Packages/ExperiencesRound03/ColorAlchemySpires/Scene/ColorAlchemySpiresInputMap.swift`.
  - Work: `commandDuringACarrySendsNoDrop`: a carry with a hover, then undo, then the release gives the undo as the only
    action. The repair adds `session.forget()` as the first line of `command(_:state:tick:)` and of
    `accessibility(_:control:state:tick:)`, with one sentence in their `///` docs. Two separate hand-overs: the test
    alone, then the repair.
  - Expected: nothing else changes; line 96 is untouched.
  - Check: none here.
  - Requirements: contracts/shared.md §Repair commit; F1.
  - Depends on: T-R03G1806-007. — Verified 2026-12-27: one test over three paths (undo key, "Undo" action, activation), and `session.forget()` as the first line of both functions; proven in T-013.
- [X] T-R03G1806-013 (lead) See the test fail, install the repair, commit it alone.
  - Files: the two files of T-012; `docs/apps/color-alchemy-spires/package-manifest.json` (by the tool).
  - Work:
    1. Install the test alone and run `spires-undo-red`. It must exit non-zero with exactly this one failure, a drop
       after the undo, and stays on record as a failed attempt. If it passes, the fault does not exist and the lead
       decides before step 2.
    2. Install the repair and run the other four checks. If the pinned digest moves, the repair stops and is reported.
    3. Commit the two files, the manifest and the ticks, separate from the lift commit. Scan, push.
  - Expected: 330 test declarations, 25 of them in the interaction suite; digest `3fdf6019…341ffc` unchanged.
  - Check: `spires-undo-red` (row 43, must fail, before the repair): `timeout 540 swift test --package-path
    Packages/ExperiencesRound03 --filter commandDuringACarrySendsNoDrop`.
  - Check: `adopt-host-r2` (row 9 again): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    ColorAlchemySpires`.
  - Check: `adopt-pin-line-r2` (row 10 again): `python3 scripts/compare_line_range.py <base>
    Packages/ExperiencesRound03/ColorAlchemySpires/SceneTests/ColorAlchemySpiresInteractionTests.swift 96 96`.
  - Check: `spires-manifest-write-r2` (row 12 again): `python3 scripts/check_package_manifest.py --experience
    r03-g05.color-alchemy-spires --write`.
  - Check: `spires-manifest-r2` (row 13 again): `python3 scripts/check_package_manifest.py --experience
    r03-g05.color-alchemy-spires`.
  - Requirements: contracts/shared.md §Repair commit.
  - Depends on: T-R03G1806-010, T-R03G1806-012. — Verified 2026-12-27: `spires-undo-red` exit 1 with exactly this failure, a drop after the undo; after the repair `adopt-host-r2` exit 0, 195 host tests, digest unchanged; `adopt-pin-line-r2`, both manifest rows exit 0.

### Manifest, model and the frame of the pure layer

- [X] T-R03G1806-014 (lead) Package manifest and the starter fixture.
  - Files: `Packages/ExperiencesRound03/Package.swift`;
    `Packages/ExperiencesRound03/WavefrontWeaver/SceneTests/Fixtures/interaction-transcripts.json` (schema 1, no
    transcripts; agent G owns it afterwards).
  - Work: `WavefrontWeaverExperience` and `WavefrontWeaverExperienceTests` gain `VisualCoreUI` (package
    `VisualCoreRendering`, `condition: .when(platforms: [.iOS])`); `WavefrontWeaverSceneTests` gains
    `resources: [.copy("Fixtures")]`.
  - Expected: the package builds with its tests; the diff changes these three targets only.
  - Check: `host-build-r2` (row 8 again): `timeout 540 swift build --package-path Packages/ExperiencesRound03
    --build-tests`.
  - Requirements: plan §Targets.
  - Depends on: T-R03G1806-010 (nothing of the game before the lift commit), T-R03G1806-013. — Verified 2026-12-27: `host-build-r2` exit 0; `VisualCoreUI` in the drawing target and its tests, `Fixtures` in the scene tests, no other target.
- [X] T-R03G1806-015 (lead) Repeat the planning model.
  - Files: none.
  - Work: one row per view and one for the visible points, one after the other and alone on the machine, because the
    model uses every core. Each is to stay well below its 540 s.
  - Expected: rows 4a … 4c print the figures of research D5 (10,968 of 10,968 straight and turned drags per view) and no
    pair without an exact point; row 4d prints the fewest exact points of research D6 (186, 532 and 133). They are
    predictions, never evidence of the Swift code.
  - Check: `model-phone` (row 4a): `python3 -I -B .autonomy/private/lead-scripts/g1806/g1806_plan_model.py
    Packages/ExperiencesRound03/WavefrontWeaver/Core/Resources/WavefrontWeaverCurriculum.json 390 844`.
  - Check: `model-tablet` (row 4b): `python3 -I -B .autonomy/private/lead-scripts/g1806/g1806_plan_model.py
    Packages/ExperiencesRound03/WavefrontWeaver/Core/Resources/WavefrontWeaverCurriculum.json 1024 768`.
  - Check: `model-landscape` (row 4c): `python3 -I -B .autonomy/private/lead-scripts/g1806/g1806_plan_model.py
    Packages/ExperiencesRound03/WavefrontWeaver/Core/Resources/WavefrontWeaverCurriculum.json 844 390`.
  - Check: `model-visible` (row 4d): `python3 -I -B .autonomy/private/lead-scripts/g1806/g1806_plan_visible.py
    Packages/ExperiencesRound03/WavefrontWeaver/Core/Resources/WavefrontWeaverCurriculum.json`.
  - Requirements: FR-002, FR-003.
  - Depends on: T-R03G1806-010. — Verified 2026-12-27: `model-phone`, `model-tablet`, `model-landscape` and `model-visible` exit 0.
- [X] T-R03G1806-016 [P] (agent E) Settings and their error.
  - Files: `Packages/ExperiencesRound03/WavefrontWeaver/Scene/WavefrontWeaverInputMap.swift` (new).
  - Work: `WeaveInputGame` (tag, reason code `r3-g18.input`), `WeaveInputError` as an alias of the shared
    `TwistInputError<WeaveInputGame>`, `WeaveInputSettings` round the shared `TwistInputSettings<WeaveInputGame>`,
    `WeaveKeyCommand`. Ranges and defaults, verbatim from data-model.md: — Verified 2026-12-27: installed at T-048; `interaction-host-1` … `-4` exit 0, 47 tests each.

    | Field | Range | Default |
    |---|---|---|
    | `moveFraction` | 0.25 … 1.0 | 0.5 |
    | `stepTravel` | 8 … 64 points (`SceneInputRanges.stepTravel`) | 24 |
    | `touchRadius` | 22 … 44 points (`SceneInputRanges.touchRadius`) | 22 |
    | `highlightGain` | 0.0 … 1.0 (`SceneInputRanges.highlightGain`) | 0.5 |
    | `increasedContrast` | flag | false |

    "Checked by `SceneInputRanges.firstRefusal` in this order." "`drawnGain` is 1.0 with increased contrast, else
    `highlightGain`." Reason code `r3-g18.input`.
  - Expected: `inputSettingsRefuseOutOfRange` and `increasedContrastDrawsAtFullGain` pass at T-048.
  - Check: none here.
  - Requirements: §Input schema of spec.md; FR-007.
  - Depends on: T-R03G1806-002.
- [X] T-R03G1806-017 [P] (agent G) The frame of the interaction tests.
  - Files: `Packages/ExperiencesRound03/WavefrontWeaver/SceneTests/WavefrontWeaverInteractionTests.swift` (new),
    `Packages/ExperiencesRound03/WavefrontWeaver/SceneTests/Fixtures/interaction-transcripts.json`.
  - Work: the decoder, the resolver of named parts (a projected triangle centre that `SceneTestGeometry.triangleEntry`
    names as the part), the rig (level, drawn snapshot, controller, play, tick), and `r03-g18-cx-parity` rebuilt. Tests:
    - `fixtureIsWellFormed`: schema 1, 41 unique names, the seven kinds with 16, 2, 1, 3, 6, 12 and 1, rising times;
    - `levelFactsMatchTheFixture`: the fixtures table above;
    - `inputSettingsRefuseOutOfRange`: each number below, above and non-finite gives `.setting` with its name and
      `r3-g18.input`; `setSettings` with valid values acts from the next event; `increasedContrastDrawsAtFullGain`.
  - Expected: expected values are computed by the Core alone or written by hand, never by the controller.
  - Check: none here.
  - Requirements: FR-001, FR-012; §Input schema.
  - Depends on: T-R03G1806-002. — Verified 2026-12-27: installed at T-048; `interaction-host-1` … `-4` exit 0, 47 tests each.
- [X] T-R03G1806-018 [P] (agent D) Types and touch frame of the controller.
  - Files: `Packages/ExperiencesRound03/WavefrontWeaver/Scene/WavefrontWeaverInteraction.swift` (new).
  - Work: the public types of contracts/interaction.md §Controller; `init`, `setSettings`, `orbit`, `camera`, `reframe`,
    `time`, `cancel`; in `handle` the order `beginsTouch` → keep the drawn snapshot, the play and the viewport → pick
    once through `ScenePickCache` → `session.handle` → events in order → `settle()`. A play whose `state`, `moves` or
    `outcome` differ from the touch-down's, or another viewport, calls `session.forget()` before the event runs.
  - Expected: "at most one action per output"; "`pending != nil` only with a held `.ball` or `.dial`"; "the camera does
    not move while a source is carried" (data-model.md §Invariants). Proven at T-048.
  - Check: none here.
  - Requirements: FR-001, FR-002, FR-006.
  - Depends on: T-R03G1806-002. — Verified 2026-12-27: installed at T-048; `interaction-host-1` … `-4` exit 0, 47 tests each.
- [X] T-R03G1806-019 [P] (agent J) Tests of pickables and controls, written first.
  - Files: `Packages/ExperiencesRound03/WavefrontWeaver/SceneTests/WavefrontWeaverReachTests.swift` (new).
  - Work:
    - `pickablesCoverEverySourceAndMark`: over the 100 starts the ids are exactly those of the level (100 + k, 200 + k,
      400 + i, 500 + i, 900 with rocks, 901 with nodes), at most 16, no shell and no bed;
    - `failedCodesGiveAWholeSource`: a source with forged codes has only 300 + k, and answers as its ball when it has
      two controls;
    - `controlTable`: 91 ball only, 53 dial only, 7 either, 18 fixed over the 169 sources; nil for an unknown index;
    - `beadReadsAsTheMarkOfItsCell`: a bead in a marked cell names the mark, in another cell it blocks.
  - Expected: they pass at T-047.
  - Check: none here.
  - Requirements: FR-002.
  - Depends on: T-R03G1806-002. — Verified 2026-12-27: installed at T-047; `reach-host` exit 0, 15 tests.
- [X] T-R03G1806-020 (agent C) Pickables, `pick` and `control`.
  - Files: `Packages/ExperiencesRound03/WavefrontWeaver/Scene/WavefrontWeaverPicking.swift` (new).
  - Work: `WeaveMark`, `WeaveControl`, `WeavePick`, the seven ids, `pickables`, `elementPickables`, `pick`, `control`,
    `cell(of:level:)` by contracts/interaction.md §Picking and research D6. `pick` asks `ScenePicker.touchHit` with ids
    100 … 399 eligible, then `ScenePicker.nearestProjectedMesh` over 400 … 599. "Rocks and nodes never win a near miss."
  - Expected: T-019 passes at T-047; at most 26 pickables by the rules.
  - Check: none here.
  - Requirements: FR-002.
  - Depends on: T-R03G1806-019. — Verified 2026-12-27: installed at T-047; `reach-host` exit 0, 15 tests.

## Phase 3: US1 — Slide a source one cell (P1) — MVP

**Goal:** a drag from a ball previews and sends one move along one lattice axis.

**Independent test:** scripted drags on ww-021, ww-026 and ww-081 give exactly the expected moves and fingerprints.

- [X] T-R03G1806-021 [P] [US1] (agent J) Tests of the direction chooser (counterexample 3).
  - Files: `Packages/ExperiencesRound03/WavefrontWeaver/SceneTests/WavefrontWeaverReachTests.swift`.
  - Work: over every movable source of the 515 states of the stored solutions, at 390 × 844, 1024 × 768 and 844 × 390:
    `straightDragsReadRight` (1, 1.5, 2 and 3 steps), `turnedDragsReadRight` (5° and 8°),
    `dragsUnderTheThresholdGiveNothing` (one point short), each against an angle rule written a second time with
    `atan2`; `shortStepsAndTies`: a direction drawn under 8 points is no candidate, a tie goes to the lower axis, a
    missed threshold never takes the second-best.
  - Expected: 10,968, 10,968 and 2,742 per view *(prediction of the model)*, printed as `PROBE` lines; they pass at
    T-047.
  - Check: none here.
  - Requirements: FR-003.
  - Depends on: T-R03G1806-019. — Verified 2026-12-27: installed at T-047; `reach-host` exit 0, 15 tests.
- [X] T-R03G1806-022 [US1] (agent C) `WeaveDrawnStep` and `WeaveStepChooser`.
  - Files: `Packages/ExperiencesRound03/WavefrontWeaver/Scene/WavefrontWeaverPicking.swift`.
  - Work: `candidates` ("At most 6 per drag, each at least 8 points long", at most 7 projections) and `axis`: the
    smallest angle, then the larger of `moveFraction` times the drawn step and 10 points.
  - Expected: T-021 passes at T-047.
  - Check: none here.
  - Requirements: FR-003.
  - Depends on: T-R03G1806-020, T-R03G1806-021. — Verified 2026-12-27: installed at T-047; `reach-host` exit 0, 15 tests.
- [X] T-R03G1806-023 [P] [US1] (agent G) Move transcripts and the ends of a carry.
  - Files: `Packages/ExperiencesRound03/WavefrontWeaver/SceneTests/WavefrontWeaverInteractionTests.swift`,
    `Packages/ExperiencesRound03/WavefrontWeaver/SceneTests/Fixtures/interaction-transcripts.json`.
  - Work: the ball rows of the table below, then one `opposite` (ww-021, −x after an orbit by π) and three `interrupted`
    transcripts (ww-021, −x: second finger; system cancel; undo with one accepted move as `setup`). Tests:
    - `touchTranscripts` (all 16, with US2's rows), `oppositeViewTranscript`, `interruptedTranscripts`;
    - `previewIsOneAppliedStep`: `previewState` equals `WavefrontWeaverField.applied` from the play's state, never from
      a preview; it is nil for a refused step, on a spent budget and after release; a preview that solves changes no
      outcome;
    - `layerDragNeedsLayers`: −z on ww-061 steps to (3,1,0); in the 60 one-layer levels no candidate is ±z;
    - `commandDuringAPressSilencesTheTouch`, `changedPlayEndsTheCarry`, `changedViewSizeEndsTheCarry`,
      `resetViewDuringACarryEndsIt`: the release sends, selects and announces nothing;
    - `touchUsesTheDrawnSnapshot`: with an older drawn snapshot the pick, the steps and the ring follow it, the preview
      and the texts follow the play;
    - `nonFiniteEventsChangeNothing`; `anotherLevelMakesTheTouchInert` (selection cleared, no action). — Verified 2026-12-27: installed at T-048; `interaction-host-1` … `-4` exit 0, 47 tests each.

    | Level, control | One step | Long drag, one action | Returned | Different step |
    |---|---|---|---|---|
    | ww-001, dial of s0 | −1: phase 11 → 10 | −1 | nothing | +1: phase 11 → 0 |
    | ww-021, ball of s0 | −x: (3,2,0) → (2,2,0) | −x | nothing | −y: → (3,1,0) |
    | ww-026, ball of s0 | −y: (3,3,0) → (3,2,0) | −y | nothing | turn +1 from its ring: phase 9 → 10 |
    | ww-081, ball of s1 | −y: (3,1,0) → (3,0,0) | −y | nothing | +y: → (3,2,0) |

  - Expected: each transcript stores actions, steps, final fingerprint, cues and texts; they pass at T-048.
  - Check: none here.
  - Requirements: FR-001, FR-002, FR-003, FR-012; SC-001.
  - Depends on: T-R03G1806-017.
- [X] T-R03G1806-024 [US1] (agent D) The move drag.
  - Files: `Packages/ExperiencesRound03/WavefrontWeaver/Scene/WavefrontWeaverInteraction.swift`.
  - Work: the first `dropTarget` call measures the candidates on the touch-down snapshot; `pending`, `previewState`,
    `action(source:step:level:tick:)`; `.drop` gives exactly one action, legal or not; `.cancelCarry` gives none.
  - Expected: T-023 passes at T-048.
  - Check: none here.
  - Requirements: FR-001, FR-003, FR-012.
  - Depends on: T-R03G1806-018, T-R03G1806-022. — Verified 2026-12-27: installed at T-048; `interaction-host-1` … `-4` exit 0, 47 tests each.

## Phase 4: US2 — Turn a phase dial (P1)

**Goal:** a drag from a dial previews and sends one turn of ±1.

**Independent test:** scripted sweeps on ww-001 and ww-026 give exactly the expected turns and fingerprints.

- [X] T-R03G1806-025 [P] [US2] (agent J) Tests of the ring twist.
  - Files: `Packages/ExperiencesRound03/WavefrontWeaver/SceneTests/WavefrontWeaverReachTests.swift`.
  - Work: `twistNeedsRoomOnTheScreen`: nil for all 169 sources at 390 × 844; for ww-001 at 1024 × 768 not nil outside 22
    points of the centre and nil inside. `clockwiseFromAboveIsPlusOne`, also with the camera turned by π.
    `moveThroughTheCentreAddsNothing`.
  - Expected: they pass at T-047.
  - Check: none here.
  - Requirements: FR-004.
  - Depends on: T-R03G1806-021. — Verified 2026-12-27: installed at T-047; `reach-host` exit 0, 15 tests.
- [X] T-R03G1806-026 [US2] (agent C) `twist`.
  - Files: `Packages/ExperiencesRound03/WavefrontWeaver/Scene/WavefrontWeaverPicking.swift`.
  - Work: `RingTwist` with the source's centre, axis (0, −1, 0), radius 0.30 and `minimumExtent: touchRadius`, then
    `usable(at:touchRadius:)`, at the state of the touch-down snapshot (research D4).
  - Expected: T-025 passes at T-047.
  - Check: none here.
  - Requirements: FR-004.
  - Depends on: T-R03G1806-022, T-R03G1806-025. — Verified 2026-12-27: installed at T-047; `reach-host` exit 0, 15 tests.
- [X] T-R03G1806-027 [P] [US2] (agent G) Dial transcripts and fixed sources.
  - Files: `Packages/ExperiencesRound03/WavefrontWeaver/SceneTests/WavefrontWeaverInteractionTests.swift`,
    `Packages/ExperiencesRound03/WavefrontWeaver/SceneTests/Fixtures/interaction-transcripts.json`.
  - Work: the dial rows of T-023's table; two `ring` transcripts (ww-001 at 1024 × 768, ±1 along the ring); the
    `blocked` transcript (ww-062, s0). Tests:
    - `ringTranscripts`; `turnWrapsBetweenElevenAndZero`: preview and play both show 0 after 11 + 1;
    - `ballAndRingOfTheTwoControlSources`: on the 7 levels ww-026, 027, 028, 031, 032, 035 and 038;
    - `oneFreeControlAnswersEveryDrag`: a ball with a locked hand moves also from its hand;
    - `ringOrScreenIsDecidedOnce`; `returnedSweepSendsNothing`;
    - `fixedSourceGivesItsCueOnce`: `lockSource` and "Source 0 is anchored and its dial is locked", no action, no orbit.
  - Expected: they pass at T-048.
  - Check: none here.
  - Requirements: FR-004, FR-006, FR-012; SC-001, SC-005 (blocked drag).
  - Depends on: T-R03G1806-023. — Verified 2026-12-27: installed at T-048; `interaction-host-1` … `-4` exit 0, 47 tests each.
- [X] T-R03G1806-028 [US2] (agent D) The dial drag and the fixed source.
  - Files: `Packages/ExperiencesRound03/WavefrontWeaver/Scene/WavefrontWeaverInteraction.swift`.
  - Work: the travel is the sum of `twist.travel(at:delta:)`, or `finger.x − down.x`; `SteppedDrag.steps(…, limit: 1)`.
    A fixed source is `.source(.fixed(k))` with a nil target; `.hover(nil)` right after its `.select` gives cue and
    text.
  - Expected: T-027 passes at T-048.
  - Check: none here.
  - Requirements: FR-004, FR-006.
  - Depends on: T-R03G1806-024, T-R03G1806-026. — Verified 2026-12-27: installed at T-048; `interaction-host-1` … `-4` exit 0, 47 tests each.

## Phase 5: US3 — Read the lattice by touch and look round it (P1)

**Goal:** a tap selects and reads, a drag elsewhere moves the camera, and the selection is lit.

**Independent test:** 64 fixture points on each of 3 levels pick what an independent ray test names, and camera
transcripts leave the play fingerprint unchanged.

- [X] T-R03G1806-029 [P] [US3] (agent J) Picking against the ray test, and the proof that every source can be touched.
  - Files: `Packages/ExperiencesRound03/WavefrontWeaver/SceneTests/WavefrontWeaverReachTests.swift`.
  - Work:
    - `sixtyFourPointsPerLevel` (SC-002): ww-001, ww-061 and ww-081 at 390 × 844, radius 22; the expected side is a
      brute force over every triangle with the same near-miss rule. No shell or bed is named;
    - `everySourceIsTouchable`: in the 515 states, at the lowest detail, each source and each control of the 7
      two-control sources is returned by `pick` at some projected triangle centre (`PickableSampling`); full detail on
      the three fixture levels for the other two views. `everyMarkIsReadable` in the 100 starts;
    - `touchReachesItsControl`: one touch-down at each found point gives the real controller that control. This one test
      needs the controller and is handed over apart, for T-048.
  - Expected: 64 of 64 three times and 1,016 of 1,016 pairs *(prediction)*, as `PROBE` lines. If the suite takes over 12
    s, every third level stays and the test's text says so.
  - Check: none here.
  - Requirements: FR-002; SC-002.
  - Depends on: T-R03G1806-025. — Verified 2026-12-27: installed at T-047; `reach-host` exit 0, 15 tests.
- [X] T-R03G1806-030 [P] [US3] (agent G) Taps, readings and the camera.
  - Files: `Packages/ExperiencesRound03/WavefrontWeaver/SceneTests/WavefrontWeaverInteractionTests.swift`,
    `Packages/ExperiencesRound03/WavefrontWeaver/SceneTests/Fixtures/interaction-transcripts.json`.
  - Work: six `camera` transcripts (ww-001 and ww-081: orbit past both pitch limits, pinch past both distance limits,
    double tap on empty space after an orbit). Tests:
    - `cameraTranscripts` (SC-004): yaw 0.6 ± π, pitch −1.2 … 1.2, the framed distance limits at every event; the double
      tap and Reset view return the authored view exactly; no fingerprint changes; π/600 rad per point;
    - `dragFromRockShellMarkOrNothingOrbits`; `readingSendsNothing`: no point of a mark, rock or nothing gives an
      action;
    - `tapsSelectAndRead`: a source behind a shell, a target ring, a forbidden frame, both stacked sources of ww-081;
    - `readingsAgreeWithTheField`: every source, target and forbidden cell of the 100 starts, against
      `WavefrontWeaverField`; parts joined by ", ", numbers from 0, arrivals in source order, no colour named;
    - `emptyTapClears`; `longPressDoesNothing`; `tapHasLimits` (0.3 s, 10 points);
    - `highlightFollowsTheSelection`: `.all` at rest, `.ball` or `.dial` while a two-control source is carried, `.all`
      otherwise; `drawnStateHoldsPreviewAndHighlight`.
  - Expected: they pass at T-048.
  - Check: none here.
  - Requirements: FR-002, FR-005, FR-006, FR-007; SC-002, SC-003 (readings), SC-004.
  - Depends on: T-R03G1806-027. — Verified 2026-12-27: installed at T-048; `interaction-host-1` … `-4` exit 0, 47 tests each.
- [X] T-R03G1806-031 [P] [US3] (agent E) Labels and readings.
  - Files: `Packages/ExperiencesRound03/WavefrontWeaver/Scene/WavefrontWeaverInputMap.swift`.
  - Work: `label`, `value`, `boardText` by contracts/interaction.md §Texts, from `WavefrontWeaverField` alone.
  - Expected: `readingsAgreeWithTheField` passes at T-048.
  - Check: none here.
  - Requirements: FR-005.
  - Depends on: T-R03G1806-016. — Verified 2026-12-27: installed at T-048; `interaction-host-1` … `-4` exit 0, 47 tests each.
- [X] T-R03G1806-032 [US3] (agent D) Selection, highlight, drawn state and camera events.
  - Files: `Packages/ExperiencesRound03/WavefrontWeaver/Scene/WavefrontWeaverInteraction.swift`.
  - Work: `.select` followed by `.hover` selects silently, otherwise it reads; `.clearSelection`; `highlight`;
    `drawnState`; `cameraChanged`. A mark is `.selectable`, a rock or unmarked bead `.blocker`. With `suppressed` the
    touch selects, clears, sends and announces nothing.
  - Expected: T-030 passes at T-048.
  - Check: none here.
  - Requirements: FR-005, FR-006, FR-007.
  - Depends on: T-R03G1806-028, T-R03G1806-031. — Verified 2026-12-27: installed at T-048; `interaction-host-1` … `-4` exit 0, 47 tests each.
- [X] T-R03G1806-033 [P] [US3] (agent H) Tests of the highlight twin, written first.
  - Files: `Packages/ExperiencesRound03/WavefrontWeaver/SceneTests/WavefrontWeaverHighlightTwinTests.swift` (new).
  - Work: 7 tests over every `WeavePartClass` and the four looks, with fixed directions that face the viewer:
    `zeroGainIsBitEqual` (0, negative and non-finite), `meanRisesPerRole` (at least 0.05 at 0.5; the mean at 1.0 not
    below it), `hueStaysWithinFifteenDegrees` (roles of saturation at least 0.10), `greyRolesStayGrey` (at most 0.10),
    `cappedClassesStayUnderTheRaisedCap`, `rolePerClass` (research D7), `lookDigestIsUnchanged`.
  - Expected: each mean rise as a `PROBE` line; at least 0.12, and about 0.10 for `ringBlaze` *(prediction)*. They pass
    at T-047.
  - Check: none here.
  - Requirements: FR-007; SC-007 (host part).
  - Depends on: T-R03G1806-002. — Verified 2026-12-27: installed at T-047; `twin-host` exit 0, 7 tests, and `look-pins` 93 tests with every recorded digest unchanged.
- [X] T-R03G1806-034 [US3] (agent F) The highlight term of the CPU twin.
  - Files: `Packages/ExperiencesRound03/WavefrontWeaver/Scene/WeaveShading.swift`.
  - Work: `highlightRole(_:look:source:)` and `colour(…, highlight: Double = 0)` by contracts/interaction.md §Highlight.
    `WeaveShading.constants` does not change.
  - Expected: T-033 passes at T-047.
  - Check: none here.
  - Requirements: FR-007; SC-007.
  - Depends on: T-R03G1806-033. — Verified 2026-12-27: installed at T-047; `twin-host` exit 0, 7 tests, and `look-pins` 93 tests with every recorded digest unchanged.
- [X] T-R03G1806-035 [P] [US3] (agent H) Highlight parity on the simulator, written before the shaders.
  - Files: `Packages/ExperiencesRound03/WavefrontWeaver/ExperienceTests/WavefrontWeaverHighlightParityTests.swift`
    (new).
  - Work: 7 tests: `testHighlightMatchesTheTwin` (each lit role within 2/255, at 0.5 and 1.0),
    `testZeroStrengthAndUncoveredCodesEqualTheBaseProgram`, `testNothingOutsideThePartChanges` (before the glow),
    `testVariantUniformVectors` (15 and 28 predicted, at most 32; `PROBE uniform-vectors <class> <count>`),
    `testBaseSourcesHoldNoHighlight` (classes 0 … 5), `testUnknownAndUncodedSelectionsDrawNothing`,
    `testFallbackDrawsNoHighlight`.
  - Expected: they pass at T-051.
  - Check: none here.
  - Requirements: FR-007; SC-007.
  - Depends on: T-R03G1806-033. — Verified 2026-12-27: passed at T-051: 7 parity tests on iOS 27.2, no pixel changed outside the part, 28 and 15 active uniform vectors as predicted.
- [X] T-R03G1806-036 [US3] (agent F) The two highlight variants.
  - Files: `Packages/ExperiencesRound03/WavefrontWeaver/Experience/WavefrontWeaverShaders.swift`.
  - Work: classes 6 (marks) and 7 (source) with `WW_HIGHLIGHT`, a second `main` and one more function block;
    `highlightVariant(of:)`; the order 5, 0, 2, 7, 3, 1, 6, 4. The texts of classes 0 … 5 stay byte for byte. The
    strength is `vc_highlightCoveredRange(…)` with the vertex code, or `ww_cell(v_world)` for a mark.
  - Expected: T-035 passes at T-051; no shared GLSL function is redefined (row 31).
  - Check: none here.
  - Requirements: FR-007; SC-007; §Portability of spec.md.
  - Depends on: T-R03G1806-034. — Verified 2026-12-27: passed at T-051: 7 parity tests on iOS 27.2, no pixel changed outside the part, 28 and 15 active uniform vectors as predicted.
- [X] T-R03G1806-037 [US3] (agent F) `setHighlight` and one camera for both drawings.
  - Files: `Packages/ExperiencesRound03/WavefrontWeaver/Experience/WavefrontWeaverLitDrawing.swift`,
    `Packages/ExperiencesRound03/WavefrontWeaver/Experience/WavefrontWeaverGeometryDrawing.swift`.
  - Work:
    - the part of the selection changes its class, nothing else does; codes by data-model.md §WeaveDrawnState: source 0
      … 2, ball 0 … 0, dial 1 … 2, mark its `cellIndex`. The frame uses `WavefrontWeaverShaders.drawOrder` instead of
      `WeaveProgram.drawOrder`; `drawOrderForTesting` still comes first. No GL call in a setter;
    - `WavefrontWeaverGeometryDrawing.camera`, nil draws the authored view. The lit drawing gives it in
      `unlitDrawing()` and in its `camera` setter, and the comment on that setter is corrected.
  - Expected: T-035 and T-041 pass at T-051.
  - Check: none here.
  - Requirements: FR-006, FR-007; SC-007.
  - Depends on: T-R03G1806-036. — Verified 2026-12-27: passed at T-051: 7 parity tests on iOS 27.2, no pixel changed outside the part, 28 and 15 active uniform vectors as predicted.

## Phase 6: US4 — Play without touching the lattice (P1)

**Goal:** every action by key and by accessibility action.

**Independent test:** the stored solution of every one of the 100 levels is played by keyboard commands alone and ends
solved.

- [X] T-R03G1806-038 [P] [US4] (agent G) Keys, elements and equal cost.
  - Files: `Packages/ExperiencesRound03/WavefrontWeaver/SceneTests/WavefrontWeaverInteractionTests.swift`.
  - Work:
    - `keysPlayEveryStoredSolution`: 100 solved plays, 415 steps, 100 checks, printed;
    - `eightIntentsThreeWays`: the one-step and different-step intents of T-023's table give identical action lists,
      steps and fingerprints by touch, key and accessibility;
    - `keyTable`: every row of FR-008 and no other; the shared history rows send one action at the caller's tick;
    - `cyclesStartAndWrap`: Tab and C, their Shift forms, fixed sources included, targets before forbidden cells; each
      reads what it selects; Escape is silent;
    - `keysAnswerInOrder`: nothing or a mark selected, one layer, ended play, anchored source or locked dial, else the
      action; the first four send nothing;
    - `keysIgnoreTheCamera`: → sends +x after an orbit by π;
    - `elementsOfEveryStart`: exactly the sources and marks, label, value = reading, kind, move names of the lattice's
      directions, four history actions; frames at least 44 × 44 at 390 × 844; at most 11 elements;
    - `elementActionsSelectFirst`: activate, adjustment and named move; Reset view through the container action.
  - Expected: they pass at T-048.
  - Check: none here.
  - Requirements: FR-008, FR-009, FR-012; SC-003.
  - Depends on: T-R03G1806-030. — Verified 2026-12-27: installed at T-048; `interaction-host-1` … `-4` exit 0, 47 tests each.
- [X] T-R03G1806-039 [US4] (agent E) Key table, commands and elements.
  - Files: `Packages/ExperiencesRound03/WavefrontWeaver/Scene/WavefrontWeaverInputMap.swift`.
  - Work: `history`, `bindings`, `command(input:modifiers:)`, `moveName`, `directions`, `controls`, and the extension
    with `command(_:play:tick:)` and `accessibility(_:control:play:tick:)`. Both call `session.forget()` first. Cycling
    through `SceneSelectionCycle`.
  - Expected: T-038 and `commandDuringAPressSilencesTheTouch` pass at T-048.
  - Check: none here.
  - Requirements: FR-008, FR-009.
  - Depends on: T-R03G1806-018, T-R03G1806-031. — Verified 2026-12-27: installed at T-048; `interaction-host-1` … `-4` exit 0, 47 tests each.
- [X] T-R03G1806-040 [US4] (agent I) The input view.
  - Files: `Packages/ExperiencesRound03/WavefrontWeaver/Experience/WavefrontWeaverInputView.swift` (new).
  - Work: `WavefrontWeaverInputView` on `SceneInteractionView`, with the conformances to `SceneInteractionDriving`,
    `TwistSelectionState` and `TwistSelectionOutput`, by contracts/interaction.md §Input view. Element frames from
    `elementPickables`. No rule, no clock, no GL.
  - Expected: T-041 passes at T-051.
  - Check: none here.
  - Requirements: FR-001, FR-008, FR-009.
  - Depends on: T-R03G1806-032, T-R03G1806-039. — Verified 2026-12-27: passed at T-051: 13 input tests on iOS 27.2; every change of the drawn state at least 10 frames after the last.
- [X] T-R03G1806-041 [P] [US4] (agent I) Simulator tests of the view, the camera and the stills.
  - Files: `Packages/ExperiencesRound03/WavefrontWeaver/ExperienceTests/WavefrontWeaverInputTests.swift` (new).
  - Work:
    - `testTouchesReachTheController`, `testKeysReachTheController`, `testElementsAndTheirActions`;
    - `testObjectOutsideTheViewHasNoElement`: a zoomed and turned view drops it, the key still reaches it, Reset view
      brings it back;
    - `testPictureAndPickingShareTheCamera`: a pixel of a lit source after an orbit is picked as that source;
    - `testFallbackDrawsWithTheControllersCamera`: started before and after an orbit; with none set it equals the
      R03-G18-04 picture;
    - `testUnselectedLitFramesAreUnchanged`: the five digests of
      `docs/apps/wavefront-weaver/stills-lit/ios27/SHA256SUMS`, as literals, never written;
    - `testSelectionPendingAndMarkStills` (SC-008): `ww-001`, `ww-061`, `ww-081`, each `-selection` (s0, s0, s1),
      `-pending` (turn −1, +y, −y of that source) and `-mark` (target 0); written only when the switch names a folder.
  - Expected: they pass at T-051.
  - Check: none here.
  - Requirements: FR-002, FR-006, FR-007, FR-008, FR-009; SC-003, SC-007, SC-008.
  - Depends on: T-R03G1806-002. — Verified 2026-12-27: passed at T-051: 13 input tests on iOS 27.2; every change of the drawn state at least 10 frames after the last.

## Phase 7: US5 — Clear answers and a calm picture (P2)

**Goal:** every refusal answers, and the drawn state changes at most every 10 frames.

**Independent test:** one transcript per refusal reason leaves the fingerprint unchanged, and the fastest scripted input
keeps at least 10 frames between two drawn state changes.

- [X] T-R03G1806-042 [P] [US5] (agent G) Refusals, accepted texts and the replay test.
  - Files: `Packages/ExperiencesRound03/WavefrontWeaver/SceneTests/WavefrontWeaverInteractionTests.swift`,
    `Packages/ExperiencesRound03/WavefrontWeaver/SceneTests/Fixtures/interaction-transcripts.json`.
  - Work: `refusalTranscripts`, 12 cases, with T-027's blocked drag 13 of 13 (SC-005): — Verified 2026-12-27: installed at T-048; `interaction-host-1` … `-4` exit 0, 47 tests each.

    | # | Case | Set-up | Cue | Text |
    |---|---|---|---|---|
    | 1 | `levelEnded`, solved | ww-001: turn −1, check, then a turn | none | the shared ended text |
    | 2 | `levelEnded`, impossible | `r03-g18-cx-parity`: a check, then a move | none | "No arrangement draws this contour" |
    | 3 | `staleTick` | ww-001: forged tick | none | nothing |
    | 4 | `unknownSource` | ww-001: forged "s9" | `shakeSource` | "That move is not possible" |
    | 5 | `badDirection` | ww-001: forged direction | `shakeSource` | "That move is not possible" |
    | 6 | `anchoredSource` | ww-001: forged move of s0 | `lockSource` | "Source 0 is anchored" |
    | 7 | `lockedPhase` | ww-021: forged turn of s0 | `lockSource` | "The dial of source 0 is locked" |
    | 8 | `blockedCell`, rock | ww-021: s0 brought to (1,2,0), drag −x | `bumpCell` | "That cell is taken" |
    | 9 | `blockedCell`, edge | ww-021: drag +x from the start | `bumpCell` | "The lattice ends there" |
    | 10 | `budgetExhausted` | ww-001: a sixth turn | `flashBudget` | the shared no-moves text |
    | 11 | `nothingToUndo` | ww-001 at its start | none | the shared text |
    | 12 | `nothingToRedo` | ww-001 at its start | none | the shared text |

    Also: `endedPlayExplainsOnce` (free and fixed sources, no lock cue); `acceptedTexts` (reading and board; the
    selection's reading after undo, redo and restart); `commitTexts` (solved, first dark target, first burning cell,
    impossible); `transcriptsReplayAndDigestIsPinned` (every transcript twice with equal outputs, the digest over all 41
    in file order, the RECORD rule); `interactionIsDeterministic` (two controllers, equal outputs).
  - Expected: they pass at T-048.
  - Check: none here.
  - Requirements: FR-012; SC-001, SC-005.
  - Depends on: T-R03G1806-038.
- [X] T-R03G1806-043 [P] [US5] (agent E) The texts of refusals and checks.
  - Files: `Packages/ExperiencesRound03/WavefrontWeaver/Scene/WavefrontWeaverInputMap.swift`.
  - Work: `fixedText`, `refusalText`, `commitText`, `endedText`; `SceneAnnouncements` wherever a shared text fits;
    `endedText(.solved)` is `SceneAnnouncements.finished` (L3).
  - Expected: T-042 passes at T-048.
  - Check: none here.
  - Requirements: FR-012.
  - Depends on: T-R03G1806-039. — Verified 2026-12-27: installed at T-048; `interaction-host-1` … `-4` exit 0, 47 tests each.
- [X] T-R03G1806-044 [US5] (agent D) `accepted`, `rejected` and the ended play.
  - Files: `Packages/ExperiencesRound03/WavefrontWeaver/Scene/WavefrontWeaverInteraction.swift`.
  - Work: the cue first, also when it is `.none`, then the text; `.explain` gives `endedText`; no retry, no change of
    the play.
  - Expected: T-042 passes at T-048.
  - Check: none here.
  - Requirements: FR-011 (cues as names), FR-012.
  - Depends on: T-R03G1806-032, T-R03G1806-043. — Verified 2026-12-27: installed at T-048; `interaction-host-1` … `-4` exit 0, 47 tests each.
- [X] T-R03G1806-045 [P] [US5] (agent F) The frame driver.
  - Files: `Packages/ExperiencesRound03/WavefrontWeaver/Experience/WavefrontWeaverFrameDriver.swift` (new).
  - Work: `WeaveFrameInput` and `WavefrontWeaverFrameDriver` by contracts/interaction.md §Frame driver, on
    `DrawnStatePacer<WeaveDrawnState>`. Camera, beat, gain and both Reduce settings pass on every frame; state and
    highlight only in their turn. `replace(_:at:)` keeps the pacer. A refused update is counted and not repeated.
  - Expected: T-046 passes at T-051.
  - Check: none here.
  - Requirements: FR-010, FR-011; SC-006.
  - Depends on: T-R03G1806-010 (**`DrawnStatePacer` in HEAD**), T-R03G1806-037. — Verified 2026-12-27: passed at T-051: 13 input tests on iOS 27.2; every change of the drawn state at least 10 frames after the last.
- [X] T-R03G1806-046 [P] [US5] (agent I) Simulator tests of the pacing.
  - Files: `Packages/ExperiencesRound03/WavefrontWeaver/ExperienceTests/WavefrontWeaverInputTests.swift`.
  - Work:
    - `testDrawnChangesAreTenFramesApart`: scrub, undo and redo burst, replay and hint sequence, both Reduce settings on
      and off; at most 6 of 60 frames change; the last wanted state is drawn;
    - `testSettingsReachTheNextFrame`: camera, beat, gain, Reduce Motion and Reduce Flashing, also while a state waits;
    - `testNewLevelWaitsForItsPicture`: `replace` false for 9 frames; until true the view keeps the old level;
      a state wanted on the frame after `replace` waits its 10 frames;
    - `testRefusedStateKeepsThePicture`: the attempt counts and is not repeated;
    - `testRenderedScrubStaysCalm`: ww-058, start and step +x, 240 frames at 128 × 128; at most 3 flashes in any 60
      frames by `FlashCounter`, both Reduce settings on and off.
  - Expected: with T-041 the class holds 13 tests; they pass at T-051.
  - Check: none here.
  - Requirements: FR-010, FR-011; SC-006.
  - Depends on: T-R03G1806-041. — Verified 2026-12-27: passed at T-051: 13 input tests on iOS 27.2; every change of the drawn state at least 10 frames after the last.

## Phase 8: Install, measure and pin (lead)

- [X] T-R03G1806-047 (lead) Install the pure pieces and settle the two early risks (P2, P4) before the controller.
  - Files: those of T-020 with T-022 and T-026, T-034, T-033, and agent J's file without `touchReachesItsControl`.
  - Expected: 14 reach tests, 64 of 64 points three times, every source touchable in the 515 states; 7 twin tests; the
    scene pins untouched. A source that cannot be touched is a finding, not a smaller test. Commit.
  - Check: `reach-host` (row 21): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    WavefrontWeaverReachTests`.
  - Check: `twin-host` (row 22): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    WavefrontWeaverHighlightTwinTests`.
  - Check: `ww-pins` (row 24): `python3 scripts/compare_line_range.py <base>
    Packages/ExperiencesRound03/WavefrontWeaver/SceneTests/WavefrontWeaverSceneTests.swift 251 257`.
  - Requirements: FR-002, FR-003, FR-004, FR-007; SC-002, SC-007.
  - Depends on: T-R03G1806-014, T-R03G1806-026, T-R03G1806-029, T-R03G1806-034. — Verified 2026-12-27: `reach-host` 15 tests, `twin-host` 7 tests, `ww-pins` exit 0. `touchReachesItsControl` (T-048) ran in the same installation, because the controller was ready.
- [X] T-R03G1806-048 (lead) Install the controller, the input map and their tests.
  - Files: those of agents D, E and G, and `touchReachesItsControl`.
  - Expected: every test named in T-017, T-023, T-027, T-030, T-038 and T-042 passes, 47 in one suite; 15 reach tests;
    the log prints 41 transcripts, 415 steps, 100 checks and one digest. A failure on the interrupted transcripts (P9)
    is mended in the controller, never in the fixture.
  - Check: `interaction-host-1` (row 20): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    WavefrontWeaverInteractionTests`.
  - Check: `reach-host-r2` (row 21 again): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    WavefrontWeaverReachTests`.
  - Requirements: FR-001 … FR-009, FR-012; SC-001 … SC-005.
  - Depends on: T-R03G1806-042, T-R03G1806-044, T-R03G1806-047. — Verified 2026-12-27: `interaction-host-1` exit 0, 47 tests; `touchReachesItsControl` passed with `reach-host` (15 tests) on the same sources, so no `-r2` was needed.
- [X] T-R03G1806-049 (lead) Pin the digest, prove that look and scene did not move, commit the scene.
  - Files: the pin literal in `WavefrontWeaverInteractionTests.swift`; contracts and data model when a name changed.
  - Work: `interaction-host-2` on the tree of `interaction-host-1`; equal digests are written; `interaction-host-3`
    asserts it. The filter of row 23 matches the whole target `WavefrontWeaverSceneTests`, so that run repeats every
    scene suite.
  - Expected: three runs, one digest; the look digest and the five scene digests unchanged; at least 71 + 47 + 15 + 7 =
    140 tests; the new suites take at most 30 s together as the logs print it. Commit, scan, push.
  - Check: `interaction-host-2` and `interaction-host-3` (row 20): `timeout 540 swift test --package-path
    Packages/ExperiencesRound03 --filter WavefrontWeaverInteractionTests`.
  - Check: `look-pins` (row 23): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    "WavefrontWeaverLookTests|WavefrontWeaverSceneTests|WavefrontWeaverPinSetTests"`.
  - Check: `host-release-build` (row 25): `timeout 540 swift build -c release --package-path
    Packages/ExperiencesRound03 --target WavefrontWeaverScene`.
  - Requirements: FR-012; SC-001, SC-003, SC-004, SC-005, SC-007.
  - Depends on: T-R03G1806-048. — Verified 2026-12-27: `interaction-host-1`, `-2` and `-3` print the same digest `a0dab6dc…be58b9`, also the value of the Python model; `-4` asserts it, 47 tests. `look-pins` 93 tests, `host-release-build` exit 0.
- [X] T-R03G1806-050 (lead) Install the iOS layer and commit it; the push follows T-051's build.
  - Files: those of T-035, T-036, T-037, T-040, T-041, T-045 and T-046.
  - Work: read agent F's shader diff and confirm that no source line of classes 0 … 5 changed.
  - Expected: no slow expression in a file of this gate; no shared GLSL function redefined.
  - Check: `type-check-scan` (row 34): `timeout 540 swift build --package-path Packages/ExperiencesRound03
    --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc
    -warn-long-expression-type-checking=100`.
  - Check: `ww-no-vc-copy` (row 31): `git grep --no-index -L -E -e "(vec3|float|vec2|vec4|int) vc_[A-Za-z]+\(" --
    Packages/ExperiencesRound03/WavefrontWeaver/Experience/WavefrontWeaverShaders.swift`.
  - Requirements: FR-006 … FR-011.
  - Depends on: T-R03G1806-035, T-R03G1806-037, T-R03G1806-040, T-R03G1806-045, T-R03G1806-046, T-R03G1806-049. — Verified 2026-12-27: installed and committed (1c899e0c8); `type-check-scan` exit 0 with 137 new objects and no slow line of this gate, `ww-no-vc-copy` exit 0.
- [X] T-R03G1806-051 (lead) The one iOS 27.2 pass, from the export.
  - Files: none in the repository.
  - Work: export the committed HEAD with `git archive`; clone the ANGLE frameworks into it with `cp -c -R`; run rows 26
    and 44 without the switch; create the export's `stills-input/ios27` and set the switch to its absolute path; run row
    27; clear the switch. The Spires suite writes its `cas-…` stills into the same folder of the export; they are not
    copied. The tick names the exported commit.
  - Expected: 47 host-shared tests with the host's digest, 13 input and 7 parity tests and 3 Spires tests, 0 failures;
    row 44 runs 9 parity and 13 safety tests of R03-G18-05, 0 failures; parity at most 2/255; vectors at most 32; at
    most 3 flashes in 60 frames; five lit digests unchanged; nine stills written. The compile errors of a first build
    are mended in the working tree, committed and exported again (`-r2`).
  - Check: `sim-build-27-x` (row 26): `python3 <export>/scripts/xcodebuild_package.py --package
    Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action
    build-for-testing`.
  - Check: `sim-27-lit-x` (row 44, before row 27, switch unset): `python3 <export>/scripts/xcodebuild_package.py
    --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test
    --only-testing WavefrontWeaverExperienceTests/WavefrontWeaverLookParityTests
    WavefrontWeaverExperienceTests/WavefrontWeaverLitSafetyTests --result-name r03g1806-sim-27-lit-x`.
  - Check: `sim-27-x` (row 27): `python3 <export>/scripts/xcodebuild_package.py --package
    Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test
    --only-testing WavefrontWeaverSceneTests/WavefrontWeaverInteractionTests
    WavefrontWeaverExperienceTests/WavefrontWeaverInputTests
    WavefrontWeaverExperienceTests/WavefrontWeaverHighlightParityTests
    ColorAlchemySpiresExperienceTests/ColorAlchemySpiresInputTests --result-name r03g1806-sim-27-x`.
  - Requirements: FR-001, FR-006 … FR-012; SC-001, SC-003, SC-006, SC-007, SC-008.
  - Depends on: T-R03G1806-050. — Verified 2026-12-27: `sim-build-27-x` and `-r2`, `sim-27-lit-x` (9 and 13 tests) and `sim-27-x` exit 0 from the exports of 1c899e0c8 and f6f8c9bbd: 47 controller tests with the host digest, 13 input, 7 parity and 3 Spires tests; at most 3 flashes in 60 frames.
- [X] T-R03G1806-052 (lead) Copy the nine stills, look at each, commit them.
  - Files: `docs/apps/wavefront-weaver/stills-input/ios27/` (nine PNGs, `SHA256SUMS` by `shasum -a 256`).
  - Expected: nine stills at 0/255, sums ok, the earlier stills untouched. In each picture the selected source or mark
    is clearly brighter, and each pending picture shows the step that SC-008 names. iOS 26.5 is left to X-R03-G18.
  - Check: `stills-copied` (row 28): `python3 scripts/compare_stills.py --a
    <export>/docs/apps/wavefront-weaver/stills-input/ios27 --b docs/apps/wavefront-weaver/stills-input/ios27 --ids
    ww-001-selection ww-001-pending ww-001-mark ww-061-selection ww-061-pending ww-061-mark ww-081-selection
    ww-081-pending ww-081-mark --limit 0`.
  - Check: `stills-sums` (row 29): `python3 scripts/compare_stills.py --a docs/apps/wavefront-weaver/stills-input/ios27
    --b docs/apps/wavefront-weaver/stills-input/ios27 --limit 0`.
  - Check: `old-stills-unchanged` (row 30): `git diff --exit-code --stat <base> --
    docs/apps/wavefront-weaver/stills docs/apps/wavefront-weaver/stills-lit`.
  - Requirements: SC-008.
  - Depends on: T-R03G1806-051. — Verified 2026-12-27: `stills-copied`, `stills-sums` and `old-stills-unchanged` exit 0, 9 stills; looked at in one sheet: the chosen source or mark is brighter, the pending pictures show the step and its new wave front.

## Phase 9: Polish and close (lead)

- [X] T-R03G1806-053 (lead) Documented declarations and the contract's names.
  - Files: `contracts/interaction.md`, `data-model.md` of the spec directory when a name differs.
  - Expected: 0 undocumented three times; the count against the 406 of T-001 is recorded; every new public name stands
    in the contract.
  - Check: `documented-decls` (row 32): `python3 scripts/check_public_api.py --packages
    Packages/ExperiencesRound03/WavefrontWeaver --baseline .build/r03g1806-ww-api.txt --update`.
  - Check: `documented-api-ww-scene` (row 33): `python3 scripts/check_documented_api.py --sources
    Packages/ExperiencesRound03/WavefrontWeaver/Scene`.
  - Check: `documented-api-ww-experience` (row 33): `python3 scripts/check_documented_api.py --sources
    Packages/ExperiencesRound03/WavefrontWeaver/Experience`.
  - Requirements: CLAUDE.md rule 13.
  - Depends on: T-R03G1806-051. — Verified 2026-12-27: `documented-decls` 537 declarations after 406, 0 undocumented, none lost; both documented-api rows exit 0; the contract gained the four names every input view and settings tag has.
- [X] T-R03G1806-054 (lead) The mirror of CI group c, alone, after the last source change.
  - Files: none; `.github/workflows/ci.yml` only when the limit is passed.
  - Expected: exit 0; the last mirror took 342.2 s, about 372 s are expected. Past 432 s it is repeated once alone; past
    459 s Wavefront Weaver moves to the next free group letter and both groups are measured. Tests are not cut to fit.
  - Check: `ci-mirror-c` (row 35): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    "PhasePrism|StandingWaveGarden|SinewaveSculptor|NeonMosaicRoute|WavefrontWeaver"`.
  - Requirements: exit gates of spec.md; P8.
  - Depends on: T-R03G1806-051. — Verified 2026-12-27: ci-mirror-c exit 0 in 349.9 s, 1,206 tests
- [X] T-R03G1806-055 (lead) README and testing document.
  - Files: `README.md` (the R03-G18 row and the date, staged as a blob), `docs/automatedtesting.md` (suites, counts,
    export route, pin rule, "Last updated").
  - Expected: only facts with a run-check; `git diff --cached` shows this gate's hunks only.
  - Check: `docs` (row 36): `python3 scripts/validate_docs.py`.
  - Requirements: CLAUDE.md rules 16 and 17.
  - Depends on: T-R03G1806-052, T-R03G1806-053, T-R03G1806-054. — Verified 2026-12-27: docs exit 0; the README row and the testing entry of this gate stand, each figure with its run-check
- [ ] T-R03G1806-056 (lead) The script tests, then the steering check.
  - Files: none.
  - Work: rows 37 … 39 alone and one after the other. No build, run-check, tick or ledger write of any gate runs beside
    them.
  - Expected: exit 0 three times with their test counts; the steering check passes.
  - Check: `script-tests-a` (row 37): `python3 scripts/test_scripts.py -k "__main__.[A-L]*"`.
  - Check: `script-tests-b` (row 38): `python3 scripts/test_scripts.py -k "__main__.[M-Z]*"`.
  - Check: `script-tests-c` (row 39): `python3 scripts/test_scripts.py -k "tool_tests_*"`.
  - Check: `autocreator` (row 40): `python3 scripts/validate_autocreator.py`.
  - Requirements: exit gates of spec.md.
  - Depends on: T-R03G1806-055.
- [ ] T-R03G1806-057 (lead) Read CI; do not wait for it.
  - Files: none.
  - Expected: the state as printed. While the pushed commit has no finished run the tick says "CI read deferred"
    (owner's ruling of 2026-12-26) and claims no green run. A real failure is fixed before the next gate.
  - Check: `ci-read` (row 41): `gh run list --workflow ci.yml --branch main --limit 3`.
  - Requirements: exit gates of spec.md.
  - Depends on: T-R03G1806-056.
- [ ] T-R03G1806-058 (lead) Reconcile the documents with the code and write the hand-over into this file.
  - Files: the spec directory.
  - Work: "proposal" goes where a thing exists, predictions get their measured values, deviations become dated
    amendments. The hand-over names, gate by gate, the rows of plan §Risks handed to later gates: R03-G17-06 and
    R03-G19-06 (L1's API), R03-G18-07 (`isReady(at:)`), R03-G18-08 (`qualityTiers`), R03-G18-10 (step buttons, cues,
    frame numbers at 60 per second, landscape, `replace(_:at:)`, restart and undo after the end), X-R03-G18 (iOS 26.5:
    the same three classes, the nine stills within 2/255) and the device campaign.
  - Expected: `git show --stat` of the gate's commits names no `project.yml`, registration, scheme, entitlement,
    `Vendor/angle` or `External/projectm-ios` path.
  - Check: `docs-r2` (row 36 again): `python3 scripts/validate_docs.py`.
  - Requirements: FR-001 … FR-012.
  - Depends on: T-R03G1806-057.
- [ ] T-R03G1806-059 (lead) Converge until nothing is appended.
  - Files: `tasks.md` of the spec directory and what the appended tasks name.
  - Work: `/speckit-converge`, then `/speckit-implement` for what it appended, each through its skill, in rounds. A
    change in `W/Scene` or `W/SceneTests` repeats the pin run (`interaction-host-4` …); one in a file of row 27
    refreshes the export and repeats rows 26 and 27; one in VisualCore opens a new VisualCore window and repeats rows 14
    … 19.
  - Expected: a last round with nothing appended.
  - Check: the rows that the appended tasks name.
  - Requirements: FR-001 … FR-012; SC-001 … SC-008.
  - Depends on: T-R03G1806-058.
- [ ] T-R03G1806-060 (lead) The close.
  - Files: `README.md` (as a blob); the ledger, through its script only.
  - Work: every row has an exit-0 record, except row 43, whose failure is on record; no pin is "RECORD"; the last pin
    run is later than the last test edit. `planning_index.py build` first if a spec directory is new, then row 42 last;
    `seal`, `record --result pass`, the README row "R03-G18-06 pass" with its date, the pre-push scan, push, and
    `migration_ledger.py next`.
  - Expected: the ledger shows R03-G18-06 pass and names the next gate.
  - Check: `catalog` (row 42): `python3 scripts/build_catalog.py --check`.
  - Requirements: FR-001 … FR-012; SC-001 … SC-008.
  - Depends on: T-R03G1806-011, T-R03G1806-013, T-R03G1806-015, T-R03G1806-059.

## Dependencies and order

- **The way to L1, as short as possible:** T-001, T-002 → A: T-003 → T-004 and B: T-005 → T-006 → T-007 →
  **T-R03G1706-011 green** → T-008 → T-009 → **T-010 (lift commit; R03-G17-06 and R03-G19-06 may use L1)** → T-011 (the
  VisualCore window closes).
- **Spires repair:** T-012 → T-013, after T-010, in its own commit. It changes no VisualCore file, so it may stand
  before or after T-011, but never in the lift commit.
- **Game installs:** T-010, T-013 → T-014 → T-047 → T-048 → T-049 → T-050 → T-051 → T-052.
- **Agent chains** (drafts; free from T-002 on, each in its own files):
  - C: T-020 → T-022 → T-026. J: T-019 → T-021 → T-025 → T-029. C's task follows J's test of the same subject.
  - D: T-018 → T-024 → T-028 → T-032 → T-044. E: T-016 → T-031 → T-039 → T-043.
  - G: T-017 → T-023 → T-027 → T-030 → T-038 → T-042.
  - H: T-033 → T-035. F: T-034 → T-036 → T-037 → T-045.
  - I: T-041 → T-046 can be drafted at once; T-040 follows D's T-032 and E's T-039.
- **Close:** T-052, T-053, T-054 → T-055 → T-056 → T-057 → T-058 → T-059 → T-060. T-015 needs an idle machine and blocks
  only the close.
- **Other gates:** T-008 waits for T-R03G1706-011, the green reference rows of R03-G17-06; everything before T-008 is
  free, and so are all drafts. No piece of another gate is used. R03-G17-06 in turn waits for L1 only in its [PACER]
  tasks, so the two gates do not block each other.
- **Stories:** US1 has no story before it. US2 needs US1's drag. US3 needs both for the lit piece. US4 needs US3's
  readings. US5 needs US4's commands and L1.

## Parallel groups

1. At once after T-002: A (T-003), B (T-005), J (T-019), G (T-017), D (T-018), E (T-016), H (T-033), I (T-041). Eight
   agents.
2. As soon as their tests stand: C (T-020), F (T-034). Ten agents, the most allowed; A and B end at T-004 and T-012.
3. US1 and US2: C and D write sources while J and G write tests. US3: F and H beside D, E, G and J.
4. Alone, always: every `swift build` and `swift test`, the model, both reference chunks, the mirror, every simulator
   run and every script-test run.

## Implementation strategy

- **First increment, shippable alone:** the lift commit (T-010) with the Spires adoption; then the Spires repair
  (T-013).
- **MVP:** US1: a drag previews and applies one move, proven by the ball transcripts of T-023.
- **Increments:** US2 (dial), US3 (readings, camera, highlight), US4 (keys and VoiceOver), US5 (refusals and pacing),
  then the simulator pass and the stills. The gate closes only with all five stories.
- **Early proofs:** the pacer (T-008), Spires' digest (T-009), reach and chooser (T-047) come before anything that rests
  on them.

## Traceability

| Requirement | Tasks |
|---|---|
| FR-R03G1806-001 pure controller, one flow, one orbit | T-005 … T-007, T-017, T-018, T-023, T-024, T-040, T-048 |
| FR-R03G1806-002 one pick on the drawn snapshot, two-pass fallback | T-018 … T-020, T-023, T-029, T-030, T-047 |
| FR-R03G1806-003 one move along one axis | T-021 … T-024, T-047, T-048 |
| FR-R03G1806-004 one turn, ring or screen x | T-025 … T-028, T-047, T-048 |
| FR-R03G1806-005 tap selects and reads | T-030, T-031, T-032, T-048 |
| FR-R03G1806-006 orbit, pinch, reset, one camera, fixed source | T-018, T-027, T-028, T-030, T-032, T-037, T-041, T-051 |
| FR-R03G1806-007 selection and highlight | T-016, T-030, T-032 … T-037, T-041, T-047, T-051 |
| FR-R03G1806-008 keyboard table | T-005, T-038, T-039, T-040, T-041, T-048 |
| FR-R03G1806-009 elements and their actions | T-038 … T-041, T-048, T-051 |
| FR-R03G1806-010 10 frames between drawn changes | T-003, T-004, T-008, T-045, T-046, T-051 |
| FR-R03G1806-011 beat, Reduce settings, cue names | T-044, T-045, T-046, T-051 |
| FR-R03G1806-012 refusals, equal cost, replay | T-017, T-023, T-024, T-027, T-038, T-042 … T-044, T-049, T-051 |

| Success criterion | Tasks |
|---|---|
| SC-R03G1806-001 16 touch and 6 more transcripts | T-023, T-027, T-042, T-048, T-049, T-051 |
| SC-R03G1806-002 64 points on 3 levels | T-029, T-030, T-047 |
| SC-R03G1806-003 100 solutions by keys, 8 intents, elements | T-030, T-038, T-041, T-048, T-051 |
| SC-R03G1806-004 6 camera transcripts | T-030, T-048 |
| SC-R03G1806-005 13 refusals | T-027, T-042, T-048 |
| SC-R03G1806-006 pacing and flashes | T-003, T-004, T-008, T-045, T-046, T-051 |
| SC-R03G1806-007 highlight | T-033 … T-037, T-041, T-047, T-049, T-051 |
| SC-R03G1806-008 nine stills | T-041, T-051, T-052 |

| Scenario | Test | Task |
|---|---|---|
| US1-1, 2, 3 | `touchTranscripts` (ww-021) | T-023 |
| US1-4 | `layerDragNeedsLayers` | T-023 |
| US2-1 | `touchTranscripts` (ww-001) | T-023, T-027 |
| US2-2 | `turnWrapsBetweenElevenAndZero` | T-027 |
| US2-3 | `ballAndRingOfTheTwoControlSources` | T-027 |
| US2-4 | `fixedSourceGivesItsCueOnce` | T-027 |
| US3-1, 2 | `tapsSelectAndRead`, `readingSendsNothing` | T-030 |
| US3-3 | `dragFromRockShellMarkOrNothingOrbits` | T-030 |
| US3-4 | `cameraTranscripts` | T-030 |
| US4-1 | `keysIgnoreTheCamera`, `eightIntentsThreeWays` | T-038 |
| US4-2 | `elementActionsSelectFirst`, `elementsOfEveryStart` | T-038 |
| US4-3 | `keyTable` | T-038 |
| US4-4 | `keysAnswerInOrder` | T-038 |
| US5-1, 2 | `refusalTranscripts` (8, 10) | T-042 |
| US5-3 | `twoStateScrub`; `testDrawnChangesAreTenFramesApart` | T-003, T-046 |
| US5-4 | `endedPlayExplainsOnce` | T-042 |

| Edge case or counterexample | Test | Task |
|---|---|---|
| A command during a carry | `interruptedTranscripts`, `commandDuringAPressSilencesTheTouch`, `resetViewDuringACarryEndsIt` | T-023 |
| Second finger; cancelled touch | `interruptedTranscripts` | T-023 |
| A drag off the lattice | `refusalTranscripts` (9) | T-042 |
| A drag for something the source cannot do | `oneFreeControlAnswersEveryDrag` | T-027 |
| Stacked sources; source inside shells; mark under a source | `sixtyFourPointsPerLevel`, `everySourceIsTouchable`, `tapsSelectAndRead` | T-029, T-030 |
| Camera turned round | `oppositeViewTranscript`, `keysIgnoreTheCamera` | T-023, T-038 |
| View along an axis | `shortStepsAndTies` | T-021 |
| Preview of a preview; preview that solves | `previewIsOneAppliedStep` | T-023 |
| Level or play changed under a gesture | `changedPlayEndsTheCarry`, `anotherLevelMakesTheTouchInert` | T-023 |
| Next level | `testNewLevelWaitsForItsPicture` | T-046 |
| View resize | `changedViewSizeEndsTheCarry` | T-023 |
| Lit drawing fell back | `testFallbackDrawsWithTheControllersCamera`, `testFallbackDrawsNoHighlight` | T-041, T-035 |
| Part codes failed | `failedCodesGiveAWholeSource`, `testUnknownAndUncodedSelectionsDrawNothing` | T-019, T-035 |
| Stale tick | `refusalTranscripts` (3) | T-042 |
| Counterexample 1 (shell in front) | `sixtyFourPointsPerLevel` | T-029 |
| Counterexample 2 (one action per cell) | `touchTranscripts` (long drags) | T-023 |
| Counterexample 3 (nearest neighbour) | `straightDragsReadRight`, `turnedDragsReadRight` | T-021 |
| ww-058 scrub | `testRenderedScrubStaysCalm` | T-046 |

| Run-check rows of the plan | Task | | Run-check rows of the plan | Task |
|---|---|---|---|---|
| 1, 2, 3 | T-001 | | 21 | T-047, again T-048 |
| 4a, 4b, 4c, 4d | T-015 | | 22, 24 | T-047 |
| 5, 6, 7 | T-008 | | 26, 44, 27 | T-051 |
| 8 | T-009, again T-014 | | 28, 29, 30 | T-052 |
| 9, 10, 12, 13 | T-009, again T-013 | | 31, 34 | T-050 |
| 11 (T-009); 43 | T-013 | | 32, 33 | T-053 |
| 14, 17, 18 | T-010 | | 35 | T-054 |
| 15, 16, 19 | T-011 | | 36 | T-055, again T-058 |
| 20 | T-048, T-049 | | 37, 38, 39, 40 | T-056 |
| 23, 25 | T-049 | | 41; 42 | T-057; T-060 |

## Measured results (2026-12-27)

| Criterion | Measured | Record |
|---|---|---|
| SC-001, 003 … 005 | 47 controller tests over 41 transcripts; digest `a0dab6dc…be58b9` on the host, in the Python model and on iOS 27.2 | `interaction-host-1` … `-4`, `sim-27-x` |
| SC-002 | 64 points on each of three levels; every source can be touched | `reach-host` (15 tests) |
| SC-006 | drawn states at least 10 frames apart; at most 3 flashes in any 60 frames; swing 0.1456 | `sim-27-x` |
| SC-007 | parity at most 1/255; no pixel changed outside the part; 28 and 15 active uniform vectors, as predicted | `twin-host`, `sim-27-x` |
| SC-008 | nine stills; the older lit stills unchanged | `stills-copied`, `stills-sums`, `old-stills-unchanged` |

Deviation from the plan: the contract gained the four names that every input view and settings tag has.

Of 69 deliberate faults planned for the controller 42 were not run, and two survive, because a second guard in the
controller catches the same case. Neither changes a result that a player can reach.

## Hand-over

- **R03-G17-06, R03-G19-06**: the API of `DrawnStatePacer`; both use it since 2026-12-27.
- **R03-G18-07**: hints and replays ask `WavefrontWeaverFrameDriver.isReady(at:)` before each step.
- **R03-G18-08**: `qualityTiers` equals the four looks (clarify Q5).
- **R03-G18-10**: 44-point step buttons; cue drawing; the frame index at 60 per second, also on a 120 Hz display; the
  landscape phone, where a step can be 15.4 points; `replace(_:at:)` for a new level and only then its snapshot and play
  for the input view; after the end a new play for "restart" and an answer for "undo", which the rules refuse (O3).
- **Flat fallback, for R03-G18-10** (found at the checklist of R03-G20-06, 2026-12-27): the caller asks the pacer
  as under Reduce Motion as soon as the drawing reports a `fallbackReason`. The flat drawing cannot blend, so a step
  would jump at a frame that the pacer does not count.
- **X-R03-G18**: the same three classes on iOS 26.5 and the nine stills within 2/255.
- **Device campaign**: touch latency, the feel of the 10-frame wait, VoiceOver, hardware keys.
