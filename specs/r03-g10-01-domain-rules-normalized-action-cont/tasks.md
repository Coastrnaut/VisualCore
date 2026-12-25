# Tasks: R03-G10-01 — Standing Wave Garden: domain rules and normalized action contract

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/standing-wave-garden-core.md](contracts/standing-wave-garden-core.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G10-01 --name <check> -- <command>`, with
  relative paths only and a new name for each run.
- **Commits:** commit after each task with explicit paths and no trailers; push after `prepush_scan.py` passes.
- **Order:** write the tests before the code they prove. Nothing is installed in the working tree while an evidence
  chain runs; agents draft in a scratchpad copy.
- **Ownership (one writer per file, plan §Parallel work and ownership):**
  - Agent A: `IntervalModes.swift` and `IntervalModesTests.swift`.
  - Agent B: the Level and Field files and their tests, against the contract.
  - Agent C: the Play and Puzzle files and their tests, against the contract.
  - Agent D: `StandingWaveGardenCounterexampleTests.swift` (fixture, counterexamples, prefix search, digests).
  - The lead: Package.swift, ci.yml, the API baseline, the READMEs, the documents, installation, every run, every
    pin, every tick and every commit.
- **Fixtures:** fixed levels written in Swift; no random source (the catalogue's golden seed is first used by the
  level compiler of R03-G10-03; the one pseudo-random set below is a linear congruential sequence written in the test,
  seed 1). Pins stay "RECORD" until two host runs agree, and each pin is first predicted by the Python model of
  research G5.
- **Lessons of R03-G09-01 carried up front:**
  - `ProductSearch.run` counts a full prefix with no violation as a solution, so a full setting must report the
    judgement's first failure as its constraint (seed s → s, thorn t → seeds + t) and nil only when it solves.
  - Mode wraps use `RingTurns.stepped` and distances `RingTurns.distance` through `dialSteps`; the only local modulo
    is the table index inside `IntervalModes.sample`.
  - `stepped` refuses every out-of-list value (a wall or mode not in its allowed list) as `dialSteps` does (R03-G09-01
    convergence T-023).
  - The contract is kept to the shipped names; the documented-API check runs on the game directory.
  - The full CI-group filter may pass 540 s; split the `ci-mirror` run by suite if it does.

## Phase 1: Setup

- [X] T-R03G1001-001 Baseline: record the last VisualCore host-full run (`R03-G09-10.vc-host-all`, exit 0, finished
  20:17 UTC on 2026-12-22) against the last change of `Packages/VisualCore` with `git log` (ec20d559e, README only); no
  baseline rerun on an unchanged source tree. — Verified 2026-12-22: Packages/VisualCore last changed at ec20d559e (README only) after R03-G09-10.vc-host-all exit 0 (20:17 UTC) ran on its unchanged sources; no baseline rerun
- [X] T-R03G1001-002 (lead) Edit `Packages/ExperiencesRound03/Package.swift`: add the library product
  `StandingWaveGardenCore`, the target `StandingWaveGardenCore` (path `StandingWaveGarden/Core`, depending on
  VisualCoreMath and VisualCoreSimulation) and the test target `StandingWaveGardenCoreTests` (path
  `StandingWaveGarden/CoreTests`), with an "R03-G10-01" comment. Proven by `host-core`. — Verified 2026-12-22: R03-G10-01.host-core-r2 exit 0 (65 StandingWaveGardenCoreTests in 5 suites passed) builds the new targets

## Phase 2: Foundational — the shared interval modes (blocks every story)

- [X] T-R03G1001-003 [P] Write tests first in
  `Packages/VisualCore/Tests/VisualCoreMathTests/IntervalModesTests.swift` (agent A, Swift Testing):
  - `sineTable(halfTurnSteps: 24, scale: 16)` equals the spec's 48 values (decision 2); for every h in 2, 4, 12, 24,
    36 and scales 1, 16 and 1,000, entry k equals entry (k − h/2) mod 2h of `CyclicProfile.cosineTable(steps: 2h,
    scale:)`, S[k + h] = −S[k] and S[h − k] = S[k]; nil for odd h, h 0 and 32,770, scale 0 and 2²⁰ + 1;
  - `phaseIndex(mode:position:length:halfTurnSteps: 24)` equals `Double` round-half-away of 24 · m · x / L for every
    m 0 … 6, L 1 … 96 and x 0 … L (exact rational ties computed in integers in the test); nil for length 0, a negative
    mode, a position below 0 or above the length, and halfTurnSteps 0;
  - `sample` gives 0 at x = 0 and x = L for every m and L, equals table[phaseIndex mod 48] on 500 triples from the
    test's linear congruential sequence (seed 1), and is nil for an empty or odd-sized table. — Verified 2026-12-22: IntervalModesTests (8 tests: pinned 48 values, shifted-cosine equality and symmetries for 5 h x 3 scales, phaseIndex vs integer-tie reference over m 0-6, L 1-96, x 0-L, nil and overflow cases, nodes, 500 LCG samples) in R03-G10-01.host-math exit 0
- [X] T-R03G1001-004 Write `Packages/VisualCore/Sources/VisualCoreMath/IntervalModes.swift` (agent A) following the
  contract (`sineTable(halfTurnSteps:scale:)`, `phaseIndex(mode:position:length:halfTurnSteps:)`,
  `sample(_:mode:position:length:)`), every declaration with `///` docs giving range, cost and determinism; the table
  from `CyclicProfile.cosineTable`, the rounding from `GridPoint.roundedQuotient`; no floating point; no import beyond
  the module. Check first that the name `IntervalModes` is unused in VisualCore. Evidence: `--name host-math -- swift
  test --package-path Packages/VisualCore --filter IntervalModesTests`. — Verified 2026-12-22: R03-G10-01.host-math exit 0 (8 tests in 1 suite); integers only, no import, name unused before
- [X] T-R03G1001-005 (lead) Update the API baseline (`python3 scripts/check_public_api.py --update`, then `--name api
  -- python3 scripts/check_public_api.py`; the diff names only `IntervalModes` declarations) and add its row and a
  paragraph to `Packages/VisualCore/README.md`. — Verified 2026-12-22: baseline +4 lines, IntervalModes and its three functions only; R03-G10-01.api exit 0; VisualCore README row and Interval modes paragraph added

## Phase 3: User Story 1 — an exact, versioned garden (P1) 🎯

- [X] T-R03G1001-006 [P] [US1] Write tests first in
  `Packages/ExperiencesRound03/StandingWaveGarden/CoreTests/StandingWaveGardenLevelTests.swift` (agent B):
  - 10 fixed levels (1 … 4 walls, fixed and adjustable walls and modes, 1 … 12 seeds, 0 … 12 thorns, negative and
    zero-straddling windows, among them `r03-g10-fx-small` and the three counterexamples) round-trip byte for byte
    (`CanonicalJSON`) and decode only canonical bytes (`encoding` otherwise);
  - their fingerprints equal pinned constants ("RECORD" until two host runs agree);
  - at least 16 refusals, one or more per `r3-g10.*` code of data-model.md: version 2; an id that is not a slug or
    longer than 32; width 7 and 97; 0 and 5 walls; a wall's allowed list unsorted, repeated, missing the start, with
    an entry below 2 or above width − 2, or within 1 cell of the previous wall's last allowed position (`wall`); beds
    ≠ walls + 1 (`bedCount`); mode 0 and 7 and a bad allowed list (`mode`); amplitude 0 and 5; 0 and 13 seeds;
    positions 0, width, equal or decreasing (`seedOrder`); a window with lo > hi, lo −65 or hi 65; 13 thorns; a
    thorn on seed 12 of 12, an inverted band or a repeated thorn (`thorn`); budget 0 and 61; `certifiedImpossible`
    without an adjustable dial; more than 1,000,000 settings;
  - the validation order of plan §Fail-closed paths (a level with two faults reports the earlier). — Verified 2026-12-22: StandingWaveGardenLevelTests (11 tests; 10 fixtures pinned after host-core and host-core-r2 agreed with agent B's Python predictions by id, 47 refusals over all 16 codes plus encoding, validation order) in R03-G10-01.host-core-r2 exit 0 (65 StandingWaveGardenCoreTests in 5 suites passed)
- [X] T-R03G1001-007 [US1] Write `Packages/ExperiencesRound03/StandingWaveGarden/Core/StandingWaveGardenLevel.swift`
  (agent B) following the contract and the data model ("width 8 … 96; walls 1 … 4, allowed sorted, distinct,
  containing the start, within 2 … width − 2, ≥ previous wall's last allowed + 2; beds walls + 1, modes 1 … 6,
  amplitude 1 … 4; seeds 1 … 12, positions 1 … width − 1 strictly increasing, −64 ≤ lo ≤ hi ≤ 64; thorns 0 … 12, seed
  index valid, no two equal; budget 1 … 60; settings ≤ 1,000,000"), validating in the order of plan §Fail-closed
  paths, encoding with `CanonicalJSON`, the id with `CurriculumText.isSlug`, `StandingWaveGardenError` conforming to
  `ReasonCodedError` (exposing `reasonCode`), the fingerprint as `StableHash.sha256Hex(Array(canonicalData()))`.
  Evidence: `--name host-core -- swift test --package-path Packages/ExperiencesRound03 --filter
  StandingWaveGardenCoreTests`. — Verified 2026-12-22: R03-G10-01.host-core-r2 exit 0 (65 StandingWaveGardenCoreTests in 5 suites passed)

## Phase 4: User Story 3 — exact win predicate (P1)

- [X] T-R03G1001-008 [P] [US3] Write tests first in
  `Packages/ExperiencesRound03/StandingWaveGarden/CoreTests/StandingWaveGardenFieldTests.swift` (agent B):
  - **Table and heights:** `StandingWaveGardenField.table` equals the spec's 48 values; every seed height equals an
    independent evaluation (`Double` sines rounded to the table, a plain loop finding each seed's bed) on every
    setting of 3 fixed levels; every height of every fixture setting lies in −40 … 64; the fixture's solution garden
    equals the spec's 23 listed values.
  - **Readout:** beds' boundaries and lengths; a seed on a wall reads `.wall(i)` with height 0; a seed that a wall
    step passes changes bed; sweeps equal min(0, h) … max(0, h).
  - **Judgements:** at least 8 fixed gardens, each equal to the independent evaluation: solved; a seed below and above
    its socket; heights exactly on lo and on hi (inside); a seed on a wall (height 0) and on a node; a negative window
    met by a trough; a thorn brushed at one end; a band containing 0; the failure order of decision 9; `impossible`
    on a certified level.
  - **Prefix form:** on every partial assignment of 3 small levels, `firstViolation(_:prefix:)` reports a constraint
    only when brute force over every completion finds none that clears it (soundness); on every full setting it
    returns the constraint of the judgement's first failure and nil exactly on solving settings;
    `violates(_:prefix:constraint:)` is true for every reported constraint; `variables` lists the adjustable dials in
    garden order (`bed0.mode`, `wall0.position`, `bed1.mode`, …).
  - **Dial distance:** `dialSteps(_:from:to:)` equals the breadth-first move count of the puzzle from the start to
    every board reachable on the fixture, and is nil for a setting of another shape or a value outside a list.
  - **Hashes:** `readoutHash` of a fixed garden and `judgementDigest` of `r03-g10-fx-small` (675 boards) are pinned by
    the "RECORD" rule; the digest is nil above 4,096 boards. — Verified 2026-12-22: StandingWaveGardenFieldTests (16 tests: table, heights vs an independent Double evaluation, the 23-value garden, 18 named gardens, prefix soundness by brute force on 3 levels, dialSteps vs BFS, readout hash 424f9dbd and 675-board digest ded0acab pinned as predicted) in R03-G10-01.host-core-r2 exit 0 (65 StandingWaveGardenCoreTests in 5 suites passed)
- [X] T-R03G1001-009 [US3] Write `Packages/ExperiencesRound03/StandingWaveGarden/Core/StandingWaveGardenField.swift`
  (agent B) using `IntervalModes`, `CyclicProfile.meets`, `RingTurns` (`stepped`, `distance`), `ReachableDigest` and
  `StableHash`. Evidence: `--name host-core-r2`. — Verified 2026-12-22: R03-G10-01.host-core-r2 exit 0 (65 StandingWaveGardenCoreTests in 5 suites passed)

## Phase 5: User Stories 2 and 4 — normalized actions, failure, undo and restart (P1, P2)

- [X] T-R03G1001-010 [P] [US2] [US4] Write tests first in
  `Packages/ExperiencesRound03/StandingWaveGarden/CoreTests/StandingWaveGardenPlayTests.swift` (agent C):
  - **Fixed script** of at least 40 actions: exact states and rejections; every rejection leaves the fingerprint
    unchanged and carries its reason and the cue of spec §Invalid action, in the spec's check order. Rejections
    covered: `unknownControl` (`wall2.position` on a two-wall level, `bed0.colour`, `wall-1.position`,
    `wall01.position`), `badDirection` (0 and 2), `fixedDial` (a one-entry wall or mode list), `wallStop` (both ends),
    `budgetExhausted`, `levelEnded` (step, undo and commit after `solved` and after `impossible`), `staleTick`,
    `nothingToUndo`, `nothingToRedo`. The SHA-256 of the script's fingerprints, each followed by LF, is pinned
    ("RECORD" rule; FR-R03G1001-011 replay).
  - **Acceptance scenarios** US2 AS1–AS4 and US4 AS1–AS2 exactly as written.
  - **Commit outcomes:** solved; a failed commit that leaves play open with setting, moves and history unchanged; a
    commit with the budget spent; a repeated commit with the same judgement; `impossible` on a `certifiedImpossible`
    level; a step that puts a wall on a seed or makes a rise brush a thorn is accepted; a dial step costs 1 move, the
    others none; modes wrap over their allowed lists and walls stop.
  - **Undo, redo and restart:** at least 10 cases restore exact fingerprints, including undo of a wrapping mode step,
    an undone restart, a restart at the start, and redo cleared by a new step and by a restart; the same accepted
    actions on different ticks give the same fingerprints. — Verified 2026-12-22: StandingWaveGardenPlayTests (19 tests; 73-action script with 44 rejections over all 9 reasons, chain e26b1db3 pinned as predicted; 16 undo, redo and restart cases; tick-independent fingerprints) in R03-G10-01.host-core-r2 exit 0 (65 StandingWaveGardenCoreTests in 5 suites passed)
- [X] T-R03G1001-011 [US2] [US4] Write
  `Packages/ExperiencesRound03/StandingWaveGarden/Core/StandingWaveGardenPlay.swift` (agent C) following the
  contract's action rules and the check order of spec §Invalid action; undo and redo through `SnapshotHistory`; the
  state fingerprint through `CanonicalJSON.fingerprint`, excluding the last tick. Evidence: `--name host-core-r3`. — Verified 2026-12-22: R03-G10-01.host-core-r2 exit 0 (65 StandingWaveGardenCoreTests in 5 suites passed)

## Phase 6: User Story 5 — puzzle contract (P2)

- [X] T-R03G1001-012 [P] [US5] Write tests first in
  `Packages/ExperiencesRound03/StandingWaveGarden/CoreTests/StandingWaveGardenPuzzleTests.swift` (agent C):
  - moves in fixed order: the adjustable dials in garden order; +1 before −1;
  - `apply` returns nil exactly where play refuses the step (fixed dial, wall stop);
  - `isSolved` equals the judgement on every reachable state of the fixture;
  - `PuzzleValidator.certify` of a `PuzzleLevel` with uniqueness `.goal` gives `valid`, shortest 4 and one solved
    setting on `r03-g10-fx-small` (SC-R03G1001-006). — Verified 2026-12-22: StandingWaveGardenPuzzleTests (7 tests; certify .goal valid, shortest 4, one solved state of 675) in R03-G10-01.host-core-r2 exit 0 (65 StandingWaveGardenCoreTests in 5 suites passed)
- [X] T-R03G1001-013 [US5] Write `Packages/ExperiencesRound03/StandingWaveGarden/Core/StandingWaveGardenPuzzle.swift`
  (agent C) with rulesID `r03-g10-standing-wave-garden` and State `GardenSetting`. Evidence: `--name host-core-r4`. — Verified 2026-12-22: R03-G10-01.host-core-r2 exit 0 (65 StandingWaveGardenCoreTests in 5 suites passed)
- [X] T-R03G1001-014 [P] [US3] [US5] Write
  `Packages/ExperiencesRound03/StandingWaveGarden/CoreTests/StandingWaveGardenCounterexampleTests.swift` (agent D):
  - `r03-g10-fx-small`: the start heights are 18, 30, 32, 44 and the start fails with
    `seedOutsideSocket(seed: 0, height: 18)`; exactly one of 675 settings solves (walls 9 and 17, modes 3, 1, 2) with
    heights 42, 22, 30, 52; fewest moves 4 by breadth-first search, witness wall 0 +1, wall 1 +1, bed 0 mode −1, bed 2
    mode +1; heights over all settings within −40 … 64;
  - counterexample 1: all 10 settings refuted; an exhaustive `ProductSearch` with the prefix judgement finishes with
    0 solutions and `RefutationChecker` accepts the refutation (SC-R03G1001-007); commit with `certifiedImpossible`
    reports `impossible`; with bed 0's modes 1, 2 the unique solution of 20 settings is wall 8, modes 2 and 1, 3 moves
    away;
  - counterexample 2: the fixture at walls 9 and 18, modes 3, 1, 2 reports `seedOutsideSocket(seed: 3, height: 0)`,
    with seed 3 read as `.wall(1)`;
  - counterexample 3: the fixture with one thorn on seed 1, band 8 … 12, at its solution reports
    `thornSnagged(thorn: 0, low: 0, high: 22)`, and all 675 settings are refuted. — Verified 2026-12-22: StandingWaveGardenCounterexampleTests (12 tests: fx-small unique of 675 and BFS 4; CX1 refuted by ProductSearch and RefutationChecker, tuned unique of 20 at 3 moves; CX2 seedOutsideSocket(3, 0) on wall 1; CX3 thornSnagged 0...22; numbers re-derived by agent D's own Python) in R03-G10-01.host-core-r2 exit 0 (65 StandingWaveGardenCoreTests in 5 suites passed)

## Phase 7: Platforms, CI, regression and close

- [X] T-R03G1001-015 Record the pinned fingerprints, readout hash, judgement digest and replay chain after two
  agreeing host runs, each equal to the Python prediction. Then run the simulator checks, iOS 27.2 first, then iOS
  26.5:
  - `--name core-27` and `--name core-26`: `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
    --scheme ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing
    StandingWaveGardenCoreTests`;
  - `--name math-27` and `--name math-26`: `--package Packages/VisualCore --scheme VisualCore-Package --only-testing
    VisualCoreMathTests/IntervalModesTests`. — Verified 2026-12-24: pinned values from host-core and host-core-r2 (two agreeing host runs, equal to the Python prediction); after the owner enabled Developer Tools, core-27-2, math-27-3, core-26-2 and math-26-2 all exit 0 (the 2026-12-22 attempts core-27, math-27, math-27-2, core-26, math-26 stay as failed evidence)
- [X] T-R03G1001-016 (lead) Add `StandingWaveGarden` to the round-three group `PhasePrism|PolarWaveglass` of the
  "ExperiencesRound03 host tests" matrix in `.github/workflows/ci.yml` (research G6) and run the covering command
  locally: `--name ci-mirror -- swift test --package-path Packages/ExperiencesRound03 --filter
  'PhasePrism|PolarWaveglass|StandingWaveGarden'` (split by suite if it would pass 540 s). — Verified 2026-12-22: ci.yml group c filter 'PhasePrism|PolarWaveglass|StandingWaveGarden'; check ci-mirror exit 0 in 236 s (every suite of the three games passed, no failure)
- [X] T-R03G1001-017 (lead) Documented-API check: `--name documented-api -- python3 scripts/check_documented_api.py
  --sources Packages/ExperiencesRound03/StandingWaveGarden`. The shared helper's own `///` docs are proven by `api`. — Verified 2026-12-22: check documented-api exit 0 (every VisualCore API the consumer uses is documented)
- [X] T-R03G1001-018 Run the VisualCore host tests once on the changed sources (`--name baseline-host -- swift test
  --package-path Packages/VisualCore`) and the reference regression in two chunks (`--name reference-1`, `--name
  reference-2`). — Verified 2026-12-24: baseline-host exit 0, reference-1 exit 0; reference-2 failed once on the pinned submodule's 3 s wall-clock prewarm test on a cold iOS 26 simulator (ANGLERendererTests.testPrewarmWaitsForTheDelayAndANewerRequestWins), the rerun reference-2b exit 0 with all four steps passing
- [X] T-R03G1001-019 Docs: update `docs/automatedtesting.md` (the new target, the shared helper and their commands)
  and the README (the R03-G10 row, the package rows). Then `--name docs -- python3 scripts/validate_docs.py`. — Verified 2026-12-22: README R03-G10 row and ExperiencesRound03 package row, docs/automatedtesting.md lesson and Last updated line; check docs exit 0
- [X] T-R03G1001-020 Run the script tests on their own: `--name script-tests -- python3 scripts/test_scripts.py`
  (split into the a/b/c parts if one run would pass 540 s). — Verified 2026-12-22: script tests alone in three parts, checks script-tests-a, -b and -c all exit 0
- [X] T-R03G1001-021 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then
  `build_catalog.py --check` last (`--name catalog`), seal and record the gate. — Verified 2026-12-24: speckit-converge found no gaps (nothing appended, so no implement round); catalog-2 exit 0 last; sealed and recorded

No `[device]` or `[owner]` task applies: this kernel is pure logic.

## Dependencies and parallel work

001 → 002 → 003 → 004 (A) → 005 → {006 → 007 → 008 → 009 (B); 010 → 011, 012 → 013 (C); 014 (D)} → 015 → 016 … 021.

- Agents B, C and D code against A's contract while A runs, so all four draft in parallel.
- The lead installs A's files first and runs `host-math` before B's, C's and D's files.
- No agent builds or commits, and no two agents own the same file.
- The MVP is the shared helper and User Stories 1 and 3.

Coverage:

| Requirements | Tasks |
|---|---|
| FR-R03G1001-001, 002, 003 | 006, 007 |
| FR-R03G1001-004 | 003, 004, 005, 008, 009 |
| FR-R03G1001-005 | 007, 008, 009, 010 (CurriculumText, RingTurns) |
| FR-R03G1001-006 | 008, 009 |
| FR-R03G1001-007 | 008, 009, 014 |
| FR-R03G1001-008, 009 | 010, 011 |
| FR-R03G1001-010 | 012, 013, 014 |
| FR-R03G1001-011 | 008, 010, 015 |
| FR-R03G1001-012 | 002, 005, 016, 017 |
| SC-R03G1001-001 … 008 | 006, 008, 010, 012, 014, 015 |

## Analyze amendments (2026-12-22)

Cross-checked against the committed signatures of `CyclicProfile.cosineTable(steps:scale:)` and `meets(_:_:)`,
`GridPoint.roundedQuotient(_:_:)` (divisor > 0, half away from zero), `RingTurns` (`distance`, `wrapped`, `stepped`),
`ReachableDigest.sha256(from:limit:line:successors:)`, `CanonicalJSON.fingerprint`, `PuzzleValidator.certify`,
`ProductSearch.run(domainSizes:budget:keepLimit:…)`, `RefutationChecker.verify` and Polar Waveglass's shipped Core
shapes (one `ActionRejected` per core module, as all eight earlier round-three cores).

- F1 (medium): the plan named the dial type `GardenVariable`; it is `GardenDial` everywhere now (contract, tasks).
- F2 (medium): the plan listed a `height(level, setting, seed:)` function absent from the contract; heights come from
  `readout` only, and the plan says so.
- F3 (low): `IntervalModes.phaseIndex` returns nil when h · m · x overflows `Int` (overflow-reporting multiplication)
  instead of an arbitrary 2^53 bound; T-003's nil cases stand.
- F4 (low, no change): the spec bounds the phase numerator by 13,824 (width 96), the plan by 13,536 (x ≤ 94); both
  are upper bounds far below overflow.
- One unique mechanic: wall positions are the dials, so bed lengths change under fixed seeds that can change bed; no
  shader signature applies to this kernel (R03-G10-04 … 07 decide GLES 3.0 shaders, mesh memory and thread
  affinity). One app; iOS 26.5 and 27.2 simulators by runtime; no device identity involved.
- Stale assumptions to verify before implementing: the ci.yml group text `PhasePrism|PolarWaveglass` (lead at
  T-016), that `IntervalModes` is unused (agent A; unused on 2026-12-22), and the fixture numbers of spec §Certified
  fixture (agent D re-derives them independently).
- Rerun (2026-12-22, after the fixes): no blocker; all 12 requirements and 8 criteria mapped; checklists 16/16 and
  29/29.
