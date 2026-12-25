# Tasks: R03-G11-01 — Sinewave Sculptor: domain rules and normalized action contract

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/sinewave-sculptor-core.md](contracts/sinewave-sculptor-core.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G11-01 --name <check> -- <command>`, with
  relative paths only and a new name for each run.
- **Commits:** commit after each task with explicit paths and no trailers; push after `prepush_scan.py` passes.
- **Order:** write the tests before the code they prove. Nothing is installed in the working tree while an evidence
  chain runs; agents draft in a scratchpad copy.
- **Ownership (one writer per file, plan §Parallel work and ownership):**
  - Agent A: `GridBox2.swift`, `CyclicOrder.swift`, `GridBox2Tests.swift` and `CyclicOrderTests.swift`.
  - Agent B: the Level and Loop files and their tests, against the contract.
  - Agent C: the Play and Puzzle files and their tests, against the contract.
  - Agent D: `SinewaveSculptorCounterexampleTests.swift` (fixture, counterexamples, prefix search, digests).
  - The lead: Package.swift, ci.yml, the API baseline, the READMEs, the documents, installation, every run, every
    pin, every tick and every commit.
- **Fixtures:** fixed levels written in Swift; no random source (the catalogue's golden seed `1c24ecd155b9` is first
  used by the level compiler of R03-G11-03; the one pseudo-random set below is a linear congruential sequence written
  in the test, seed 1). Pins stay "RECORD" until two host runs agree, and each pin is first predicted by the Python
  model of research S6.
- **Lessons of R03-G09-01 and R03-G10-01 carried up front:**
  - `ProductSearch.run` counts a full prefix with no violation as a solution, so a full setting must report the
    judgement's first failure as its constraint (windows → 0, void v → 1 + v) and nil only when it solves.
  - Phase wraps use `RingTurns.stepped` and distances `RingTurns.distance` through `dialSteps`; the table index is
    reduced with `RingTurns.wrapped(_:count: 24)`; no other local modulo.
  - `stepped` refuses every out-of-list value as `dialSteps` does (R03-G09-01 convergence T-023).
  - Narrow-level tests assert what the level fixes, not a setting count they assume (R03-G10-01 host-core, 27 settings
    where a test had assumed 1).
  - The contract is kept to the shipped names; the documented-API check runs on the game directory.
  - Simulator package tests need Developer Tools access on this Mac; while the owner step of 2026-12-22
    (docs/release/owner-devtools-blocked-2026-12-22.md) is open they are held: check `DevToolsSecurity -status` first
    and never start a run that can only time out.
  - The full CI-group filter may pass 540 s; split the `ci-mirror` run by suite if it does.

## Phase 1: Setup

- [X] T-R03G1101-001 Baseline: record the last VisualCore host-full run (`R03-G10-01.baseline-host`, exit 0, finished
  21:29 UTC on 2026-12-22) against the last change of `Packages/VisualCore` with `git log` (482634f8f, before that
  run); no baseline rerun on an unchanged source tree. — Verified 2026-12-22: Packages/VisualCore last changed at 482634f8f (20:38 UTC) before R03-G10-01.baseline-host exit 0 (21:29 UTC) ran on its unchanged sources; no baseline rerun
- [X] T-R03G1101-002 (lead) Edit `Packages/ExperiencesRound03/Package.swift`: add the library product
  `SinewaveSculptorCore`, the target `SinewaveSculptorCore` (path `SinewaveSculptor/Core`, depending on VisualCoreMath
  and VisualCoreSimulation) and the test target `SinewaveSculptorCoreTests` (path `SinewaveSculptor/CoreTests`), with
  an "R03-G11-01" comment. Proven by `host-core`. — Verified 2026-12-24: Package.swift holds the SinewaveSculptorCore library product, target and test target (R03-G11-01 comment); host-core and host-core-2 exit 0

## Phase 2: Foundational — the shared box and cyclic order (blocks every story)

- [X] T-R03G1101-003 [P] Write tests first in `Packages/VisualCore/Tests/VisualCoreMathTests/GridBox2Tests.swift`
  (agent A, Swift Testing):
  - `init?` refuses lo > hi on either axis and any value beyond ±2^30; `Codable` round-trips and refuses a bad box;
  - `contains` and `overlaps` are inclusive on every side, against brute force over a 9 × 9 grid;
  - `meetsSegment` equals a brute-force reference (exact rational parameter of the segment clipped to the box,
    computed in the test with integer fractions) for every segment between two points of the grid −4 … 4 against
    6 fixed boxes (a point box, a line box, boxes touching the grid's edge); corner and edge touches meet; a
    degenerate segment equals `contains`; nil when an end is beyond ±2^30; 500 longer segments from the test's linear
    congruential sequence (seed 1) within ±512 against the same reference. — Verified 2026-12-22: GridBox2Tests (10 tests: init refusals, Codable, contains/overlaps vs enumeration, meetsSegment vs exact Liang-Barsky reference over 6,561 segments x 6 boxes and 500 LCG segments) in R03-G11-01.host-math exit 0 (15 tests in 2 suites passed)
- [X] T-R03G1101-004 [P] Write tests first in `Packages/VisualCore/Tests/VisualCoreMathTests/CyclicOrderTests.swift`
  (agent A): for every count 1 … 8, every target count 0 … 4 and every predicate table from the linear congruential
  sequence (seed 1, 300 tables), `match` equals brute force over every start and every increasing choice of distinct
  samples (first start in sample order, its samples, the best count); targets 0 gives start 0 and best 0; targets >
  count never succeeds; a reversed target list on a loop of 24 samples matches only when the samples run that way. — Verified 2026-12-22: CyclicOrderTests (5 tests: brute force over count 1-8, targets 0-4, 300 LCG tables; edge cases; reversed list on 24 samples) in R03-G11-01.host-math exit 0
- [X] T-R03G1101-005 Write `Packages/VisualCore/Sources/VisualCoreMath/GridBox2.swift` and `CyclicOrder.swift`
  (agent A) following the contract, every declaration with `///` docs giving range, cost and determinism; integers
  only; no import beyond the module. Check first that the names `GridBox2`, `CyclicOrder` and `CyclicOrderMatch` are
  unused in VisualCore. Evidence: `--name host-math -- swift test --package-path Packages/VisualCore --filter
  'GridBox2Tests|CyclicOrderTests'`. — Verified 2026-12-22: R03-G11-01.host-math exit 0 (15 tests in 2 suites); integers only, no import, names unused before
- [X] T-R03G1101-006 (lead) Update the API baseline (`python3 scripts/check_public_api.py --update`, then `--name api
  -- python3 scripts/check_public_api.py`; the diff names only `GridBox2`, `CyclicOrder` and `CyclicOrderMatch`
  declarations) and add their rows and a paragraph to `Packages/VisualCore/README.md`. — Verified 2026-12-22: baseline +17 lines, GridBox2, CyclicOrder and CyclicOrderMatch only; R03-G11-01.api exit 0; VisualCore README row and paragraph added

## Phase 3: User Story 1 — an exact, versioned loop (P1) 🎯

- [X] T-R03G1101-007 [P] [US1] Write tests first in
  `Packages/ExperiencesRound03/SinewaveSculptor/CoreTests/SinewaveSculptorLevelTests.swift` (agent B):
  - 10 fixed levels (1 … 6 harmonics, fixed and adjustable dials, negative frequencies, 1 … 8 windows, 0 … 8 voids,
    among them `r03-g11-fx-small` and the three counterexamples) round-trip byte for byte (`CanonicalJSON`) and decode
    only canonical bytes (`encoding` otherwise);
  - their fingerprints equal pinned constants ("RECORD" until two host runs agree);
  - at least 14 refusals, one or more per `r3-g11.*` code of data-model.md: version 2; an id that is not a slug or
    longer than 32; 0 and 7 harmonics; frequency 0, 7, −7 and a repeated frequency (`frequency`); an amplitude list
    unsorted, repeated, missing the start, with 9 or −1, or without a value above 0 (`amplitude`); a phase list with
    24 or −1 or missing the start (`phase`); reach 17 (`reach`); 0 and 9 windows; a window with lo > hi or a value
    513 (`window`); 9 voids and a bad void (`void`); budget 0 and 61; `certifiedImpossible` without an adjustable
    dial; more than 1,000,000 settings;
  - the validation order of plan §Fail-closed paths (a level with two faults reports the earlier);
  - `startSetting`, `settingCount` (576 for the fixture) and `reach` (6 + 3 + 2 = 11 for the fixture). — Verified 2026-12-22: SinewaveSculptorLevelTests 10 tests (10 fixed levels, refusals per r3-g11 code in validation order, settingCount 576, reach 11); R03-G11-01.host-core (exit 0, 65 tests, 64 passed, the unpinned chain recorded as intended; every printed pin equal to the Python prediction) and R03-G11-01.host-core-2 (exit 0, 65 tests in 5 suites passed, all pins set)
- [X] T-R03G1101-008 [US1] Write `Packages/ExperiencesRound03/SinewaveSculptor/Core/SinewaveSculptorLevel.swift`
  (agent B) following the contract and the data model ("harmonics 1 … 6; frequency −6 … 6, not 0, distinct; allowed
  amplitudes sorted, distinct, ⊆ 0 … 8, containing the start and one value above 0; allowed phases sorted, distinct,
  ⊆ 0 … 23, containing the start; reach ≤ 16; windows 1 … 8 and voids 0 … 8, −512 ≤ lo ≤ hi ≤ 512 on both axes;
  budget 1 … 60; settings ≤ 1,000,000"), validating in the order of plan §Fail-closed paths, encoding with
  `CanonicalJSON`, the id with `CurriculumText.isSlug`, `SinewaveSculptorError` conforming to `ReasonCodedError`
  (exposing `reasonCode`), the fingerprint as `StableHash.sha256Hex(Array(canonicalData()))`. Evidence: `--name
  host-core -- swift test --package-path Packages/ExperiencesRound03 --filter SinewaveSculptorCoreTests`. — Verified 2026-12-22: SinewaveSculptorLevel.swift installed from agent B; R03-G11-01.host-core (exit 0, 65 tests, 64 passed, the unpinned chain recorded as intended; every printed pin equal to the Python prediction) and R03-G11-01.host-core-2 (exit 0, 65 tests in 5 suites passed, all pins set)

## Phase 4: User Story 3 — exact win predicate (P1)

- [X] T-R03G1101-009 [P] [US3] Write tests first in
  `Packages/ExperiencesRound03/SinewaveSculptor/CoreTests/SinewaveSculptorLoopTests.swift` (agent B):
  - **Table and samples:** `SinewaveSculptorLoop.table` equals the spec's 24 values; every sample equals an
    independent evaluation (`Double` cosines rounded half even to the table, plain loops) on every setting of 3 fixed
    levels; every coordinate of every fixture setting lies in −352 … 352; the fixture's start samples form the circle
    of radius 192 and its solution's samples 1, 14 and 22 are (222, 1), (−180, −108) and (156, −52).
  - **Readout:** harmonics with `isSilent`; `windowSamples` [1, 14, 22] and `windowsMet` 3 at the fixture's solution;
    empty `windowSamples` with the right `windowsMet` on a miss; `contacts` list every (void, edge) in the documented
    order, each equal to a plain segment-test loop written in the test (not `GridBox2`).
  - **Judgements:** at least 8 fixed loops, each equal to the independent evaluation: solved; a sample one unit outside
    a window; a sample exactly on a window's edge (inside); windows met only from a start other than 0; windows met in
    reverse order (missed); a corner touch of a void; an edge through a void between two clear samples; a zero-length
    edge in a void; two voids touched (void-first order of research S5); `impossible` on a certified level.
  - **Prefix form:** on every partial assignment of 3 small levels (the fixture, counterexample 1 and one with a
    harmonic whose amplitude is decided before its phase), `firstViolation(_:prefix:)` reports a constraint only when
    brute force over every completion finds none that solves (soundness); on every full setting it returns the
    constraint of the judgement's first failure and nil exactly on solving settings; `violates(_:prefix:constraint:)`
    is true for every reported constraint; `variables` lists the adjustable dials in harmonic order, amplitude before
    phase; the fixture refutes 636 of its 709 prefixes (prediction of the plan).
  - **Dial distance:** `dialSteps(_:from:to:)` equals the breadth-first move count of the puzzle from the start to
    every setting of the fixture (all 576 reachable, the farthest 12 moves away), and is nil for a setting of another
    shape or a value outside a list.
  - **Hashes:** `readoutHash` of a fixed loop and `judgementDigest` of `r03-g11-fx-small` (576 settings) are pinned by
    the "RECORD" rule; the digest is nil above 4,096 settings. — Verified 2026-12-22: SinewaveSculptorLoopTests 16 tests; the fixture refutes 637 of 709 prefixes, not 636 (Implement notes); R03-G11-01.host-core (exit 0, 65 tests, 64 passed, the unpinned chain recorded as intended; every printed pin equal to the Python prediction) and R03-G11-01.host-core-2 (exit 0, 65 tests in 5 suites passed, all pins set)
- [X] T-R03G1101-010 [US3] Write `Packages/ExperiencesRound03/SinewaveSculptor/Core/SinewaveSculptorLoop.swift`
  (agent B) using `CyclicProfile.cosineTable`, `CyclicOrder`, `GridBox2`, `RingTurns` (`stepped`, `distance`,
  `wrapped`), `ReachableDigest` and `StableHash`. Evidence: `--name host-core-r2`. — Verified 2026-12-22: SinewaveSculptorLoop.swift installed from agent B; R03-G11-01.host-core (exit 0, 65 tests, 64 passed, the unpinned chain recorded as intended; every printed pin equal to the Python prediction) and R03-G11-01.host-core-2 (exit 0, 65 tests in 5 suites passed, all pins set)

## Phase 5: User Stories 2 and 4 — normalized actions, failure, undo and restart (P1, P2)

- [X] T-R03G1101-011 [P] [US2] [US4] Write tests first in
  `Packages/ExperiencesRound03/SinewaveSculptor/CoreTests/SinewaveSculptorPlayTests.swift` (agent C):
  - **Fixed script** of at least 40 actions: exact states and rejections; every rejection leaves the fingerprint
    unchanged and carries its reason and the cue of spec §Replay, invalid actions, in the spec's check order.
    Rejections covered: `unknownControl` (`harmonic3.phase` on a three-harmonic level, `harmonic0.colour`,
    `harmonic-1.phase`, `harmonic01.phase`), `badDirection` (0 and 2), `fixedDial` (a one-entry amplitude or phase
    list), `amplitudeStop` (both ends), `budgetExhausted`, `levelEnded` (step, undo and commit after `solved` and after
    `impossible`), `staleTick`, `nothingToUndo`, `nothingToRedo`. The SHA-256 of the script's fingerprints, each
    followed by LF, is pinned ("RECORD" rule; FR-R03G1101-011 replay).
  - **Acceptance scenarios** US2 AS1–AS4 and US4 AS1–AS2 exactly as written.
  - **Commit outcomes:** solved; a failed commit that leaves play open with setting, moves and history unchanged; a
    commit with the budget spent; a repeated commit with the same judgement; `impossible` on a `certifiedImpossible`
    level; a step that makes an edge touch a void or loses a window is accepted; turning a silent harmonic's phase is
    accepted and costs 1 move; a dial step costs 1 move, the others none; phases wrap over their allowed lists and
    amplitudes stop.
  - **Undo, redo and restart:** at least 10 cases restore exact fingerprints, including undo of a wrapping phase step,
    an undone restart, a restart at the start, and redo cleared by a new step and by a restart; the same accepted
    actions on different ticks give the same fingerprints. — Verified 2026-12-22: SinewaveSculptorPlayTests 20 tests, script of 75 actions (45 rejections, all 9 reasons), chain b31a71bc… pinned; R03-G11-01.host-core (exit 0, 65 tests, 64 passed, the unpinned chain recorded as intended; every printed pin equal to the Python prediction) and R03-G11-01.host-core-2 (exit 0, 65 tests in 5 suites passed, all pins set)
- [X] T-R03G1101-012 [US2] [US4] Write `Packages/ExperiencesRound03/SinewaveSculptor/Core/SinewaveSculptorPlay.swift`
  (agent C) following the contract's action rules and the check order of spec §Replay, invalid actions; undo and redo
  through `SnapshotHistory`; the state fingerprint through `CanonicalJSON.fingerprint`, excluding the last tick.
  Evidence: `--name host-core-r3`. — Verified 2026-12-22: SinewaveSculptorPlay.swift installed from agent C; R03-G11-01.host-core (exit 0, 65 tests, 64 passed, the unpinned chain recorded as intended; every printed pin equal to the Python prediction) and R03-G11-01.host-core-2 (exit 0, 65 tests in 5 suites passed, all pins set)

## Phase 6: User Story 5 — puzzle contract (P2)

- [X] T-R03G1101-013 [P] [US5] Write tests first in
  `Packages/ExperiencesRound03/SinewaveSculptor/CoreTests/SinewaveSculptorPuzzleTests.swift` (agent C):
  - moves in fixed order: the adjustable dials in harmonic order, amplitude before phase; +1 before −1;
  - `apply` returns nil exactly where play refuses the step (fixed dial, amplitude stop);
  - `isSolved` equals the judgement on every reachable state of the fixture;
  - `PuzzleValidator.certify` of a `PuzzleLevel` with uniqueness `.goal` gives `valid`, shortest 4 and one solved
    setting on `r03-g11-fx-small` (SC-R03G1101-006). — Verified 2026-12-22: SinewaveSculptorPuzzleTests 7 tests; certify .goal valid, shortest 4, one solved, explored 576; R03-G11-01.host-core (exit 0, 65 tests, 64 passed, the unpinned chain recorded as intended; every printed pin equal to the Python prediction) and R03-G11-01.host-core-2 (exit 0, 65 tests in 5 suites passed, all pins set)
- [X] T-R03G1101-014 [US5] Write `Packages/ExperiencesRound03/SinewaveSculptor/Core/SinewaveSculptorPuzzle.swift`
  (agent C) with rulesID `r03-g11-sinewave-sculptor` and State `LoopSetting`. Evidence: `--name host-core-r4`. — Verified 2026-12-22: SinewaveSculptorPuzzle.swift installed from agent C; R03-G11-01.host-core (exit 0, 65 tests, 64 passed, the unpinned chain recorded as intended; every printed pin equal to the Python prediction) and R03-G11-01.host-core-2 (exit 0, 65 tests in 5 suites passed, all pins set)
- [X] T-R03G1101-015 [P] [US3] [US5] Write
  `Packages/ExperiencesRound03/SinewaveSculptor/CoreTests/SinewaveSculptorCounterexampleTests.swift` (agent D):
  - `r03-g11-fx-small`: the start fails with `missedWindow(window: 0)`; exactly one of 576 settings solves
    (amplitudes 6, 1, 1; phases 0, 0, 16); 574 settings miss a window and 1 touches the void; fewest moves 4 by
    breadth-first search with 12 shortest orderings, witness harmonic 1 amplitude +1, harmonic 2 amplitude +1,
    harmonic 2 phase −1 twice; coordinates over all settings within −352 … 352;
  - counterexample 1: all 24 settings refuted; an exhaustive `ProductSearch` with the prefix judgement finishes with
    0 solutions and `RefutationChecker` accepts the refutation (SC-R03G1101-007); commit with `certifiedImpossible`
    reports `impossible`; with the windows listed in the loop's own order, 17 of the 24 settings solve;
  - counterexample 2: the fixture at amplitudes 6, 1, 1 and phases 0, 6, 20 meets all three windows, no sample lies in
    the void, and the judgement is `voidTouched(void: 0, edge: 13)` with edge 13 from (−201, −12) to (−168, −96);
  - counterexample 3: the fixture at its solution with the two extra windows reports `missedWindow(window: 4)`; sample
    0 at (208, −28) is the only sample in either extra window. — Verified 2026-12-22: SinewaveSculptorCounterexampleTests 12 tests; every number re-derived independently by agent D equals the spec; R03-G11-01.host-core (exit 0, 65 tests, 64 passed, the unpinned chain recorded as intended; every printed pin equal to the Python prediction) and R03-G11-01.host-core-2 (exit 0, 65 tests in 5 suites passed, all pins set)

## Phase 7: Platforms, CI, regression and close

- [X] T-R03G1101-016 Record the pinned fingerprints, readout hash, judgement digest and replay chain after two
  agreeing host runs, each equal to the Python prediction. Then, once `DevToolsSecurity -status` reports Developer
  mode enabled, run the simulator checks, iOS 27.2 first, then iOS 26.5:
  - `--name core-27` and `--name core-26`: `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
    --scheme ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing
    SinewaveSculptorCoreTests`;
  - `--name math-27` and `--name math-26`: `--package Packages/VisualCore --scheme VisualCore-Package --only-testing
    VisualCoreMathTests/GridBox2Tests --only-testing VisualCoreMathTests/CyclicOrderTests`. — Verified 2026-12-24: pins agree in host-core and host-core-2 (exit 0, no RECORD left); core-27, core-26, math-27, math-26 exit 0 (GridBox2Tests and CyclicOrderTests both ran)
- [X] T-R03G1101-017 (lead) Add `SinewaveSculptor` to round-three group c (`PhasePrism|PolarWaveglass|
  StandingWaveGarden`) of the "ExperiencesRound03 host tests" matrix in `.github/workflows/ci.yml` (research S7) and
  run the covering command locally: `--name ci-mirror -- swift test --package-path Packages/ExperiencesRound03
  --filter 'PhasePrism|PolarWaveglass|StandingWaveGarden|SinewaveSculptor'` (split by suite if it would pass 540 s). — Verified 2026-12-22: ci.yml group c filter 'PhasePrism|PolarWaveglass|StandingWaveGarden|SinewaveSculptor'; R03-G11-01.ci-mirror exit 0 (210 tests in 17 suites passed in 28 s)
- [X] T-R03G1101-018 (lead) Documented-API check: `--name documented-api -- python3 scripts/check_documented_api.py
  --sources Packages/ExperiencesRound03/SinewaveSculptor`. The shared pieces' own `///` docs are proven by `api`. — Verified 2026-12-22: R03-G11-01.documented-api exit 0 (every VisualCore API the consumer uses is documented)
- [X] T-R03G1101-019 Run the VisualCore host tests once on the changed sources (`--name baseline-host -- swift test
  --package-path Packages/VisualCore`) and the reference regression in two chunks (`--name reference-1`, `--name
  reference-2`; reference-2 is a simulator run and waits on the owner step like T-016). — Verified 2026-12-24: baseline-host exit 0; reference-1 exit 0; reference-2 exit 0 (4 steps)
- [X] T-R03G1101-020 Docs: update `docs/automatedtesting.md` (the new target, the shared pieces and their commands)
  and the README (the R03-G11 row, the package rows). Then `--name docs -- python3 scripts/validate_docs.py`. — Verified 2026-12-22: docs/automatedtesting.md entry and Last updated line, README R03-G11 row and package row; R03-G11-01.docs exit 0
- [X] T-R03G1101-021 Run the script tests on their own: `--name script-tests -- python3 scripts/test_scripts.py`
  (split into the a/b/c parts if one run would pass 540 s). — Verified 2026-12-22: three disjoint parts run alone, R03-G11-01.script-tests-a, -b and -c each exit 0
- [X] T-R03G1101-022 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then
  `build_catalog.py --check` last (`--name catalog`), seal and record the gate. — Verified 2026-12-24: converge found no gaps (nothing appended); catalog exit 0 last

No `[device]` or `[owner]` task applies: this kernel is pure logic. The simulator runs of T-016 and T-019 wait on the
owner step already recorded for R03-G10-01; they are not owner tasks of this feature.

## Dependencies and parallel work

001 → 002 → {003, 004} → 005 (A) → 006 → {007 → 008 → 009 → 010 (B); 011 → 012, 013 → 014 (C); 015 (D)} → 016 …
022.

- Agents B, C and D code against A's contract while A runs, so all four draft in parallel.
- The lead installs A's files first and runs `host-math` before B's, C's and D's files.
- No agent builds or commits, and no two agents own the same file.
- The MVP is the shared pieces and User Stories 1 and 3.

Coverage:

| Requirements | Tasks |
|---|---|
| FR-R03G1101-001, 002, 003 | 007, 008 |
| FR-R03G1101-004 | 003, 004, 005, 006, 009, 010 |
| FR-R03G1101-005 | 008, 009, 010, 011 (CurriculumText, RingTurns) |
| FR-R03G1101-006 | 003, 005, 009, 010 |
| FR-R03G1101-007 | 004, 009, 010, 015 |
| FR-R03G1101-008, 009 | 011, 012 |
| FR-R03G1101-010 | 013, 014, 015 |
| FR-R03G1101-011 | 009, 011, 016 |
| FR-R03G1101-012 | 002, 006, 017, 018 |
| SC-R03G1101-001 … 008 | 007, 009, 011, 013, 015, 016 |

## Analyze amendments (2026-12-22)

Cross-checked against the committed signatures of `CyclicProfile.cosineTable(steps:scale:)` (steps 1 … 65,536, scale
1 … 2^20, nil outside), `RingTurns` (`distance`, `wrapped`, `stepped`), `ReachableDigest.sha256(from:limit:line:
successors:)`, `CanonicalJSON.fingerprint(_:)`, `SnapshotHistory<Snapshot>`, `PuzzleValidator.certify(_:rules:)`,
`ProductSearch.run(domainSizes:budget:keepLimit:violated:onSolution:)`, `RefutationChecker.verify(_:violates:solves:)`
and `scripts/xcodebuild_package.py` (`--only-testing` takes several ids).

- F1 (medium): the contract's `Box.gridBox` was a non-optional `GridBox2`, but `GridBox2.init?` is failable; it is now
  `GridBox2?`, nil only for a box the level refuses, so no force unwrap is needed (contract).
- F2 (low, no change): the spec bounds a cross product by 4 · 1,024², the plan by 2 · 1,024²; both are upper bounds
  far below overflow.
- F3 (low, no change): each round-three core declares its own `ActionRejected`; the type lives in its own module, as
  in all ten earlier cores.
- One unique mechanic: harmonics are added, tuned and turned to bend a closed loop through windows in its own cyclic
  order while its straight edges avoid voids exactly; no shader signature applies to this kernel (R03-G11-04 … 07
  decide GLES 3.0 shaders, mesh memory and thread affinity). One app; iOS 26.5 and 27.2 simulators by runtime; no
  device identity involved.
- Stale assumptions to verify before implementing: the ci.yml group c text `PhasePrism|PolarWaveglass|
  StandingWaveGarden` (lead at T-017), that `GridBox2`, `CyclicOrder` and `CyclicOrderMatch` are unused (agent A;
  unused on 2026-12-22), the fixture numbers of spec §Certified fixture (agent D re-derives them independently), and
  `DevToolsSecurity -status` before any simulator run (T-016, T-019).
- Rerun (2026-12-22, after the fix): no blocker; all 12 requirements and 8 criteria mapped (100%); 22 tasks;
  checklists 16/16 and 29/29; no ambiguity or duplication left.

## Implement notes (2026-12-22)

- The plan's prediction of 636 refuted fixture prefixes missed the one setting that touches the void: the prefix
  judgement refutes 637 of 709 (575 full settings that do not solve, 574 missing a window and 1 touching the void,
  plus 62 partial prefixes). Agents B and D derived 637 independently; `SinewaveSculptorLoopTests` asserts it and
  the soundness check over every completion holds.
- Every pin printed by the first host run equalled agent B's Python prediction; the pins were set and the second run
  (`host-core-2`) passed with them. A pin left at "RECORD" now fails instead of being skipped.
