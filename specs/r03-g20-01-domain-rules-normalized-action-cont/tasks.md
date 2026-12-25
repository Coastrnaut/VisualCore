# Tasks: R03-G20-01 — Time-Lock Labyrinth: domain rules and normalized action contract

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/time-lock-labyrinth-core.md](contracts/time-lock-labyrinth-core.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G20-01 --name <check> -- <command>`, with
  relative paths only and a new name for each run.
- **Commits:** commit after each task with explicit paths and no trailers; push after `prepush_scan.py` passes.
- **Order:** write the tests before the code they prove. Nothing is installed in the working tree while an evidence
  chain runs; agents draft in the scratchpad.
- **Ownership (one writer per file, plan §Parallel work and ownership):**
  - Agent A: the Level and Run files, `TimeLockLabyrinthTestFixtures.swift` and `TimeLockLabyrinthLevelTests.swift`.
  - Agent B: the Play and Puzzle files and `TimeLockLabyrinthPlayTests.swift`.
  - Agent C: `TimeLockLabyrinthRunTests.swift`.
  - Agent D: `TimeLockLabyrinthPuzzleTests.swift` and `TimeLockLabyrinthCounterexampleTests.swift`.
  - The lead: Package.swift, ci.yml, the README, the documents, installation, every run, every pin, every tick and
    every commit. Agents B, C and D code against the contract and agent A's fixture signatures.
- **Fixtures:** the ten fixed levels of data-model.md §Fixed levels written in Swift in
  `TimeLockLabyrinthTestFixtures.swift`; no random source (the catalogue's seed is first used by the level compiler of
  R03-G20-03; pseudo-random sets come from a linear congruential sequence written in the test, seed 1). Pins stay
  "RECORD" until two host runs agree; each pin is first predicted by the Python model of research S7, and the pin
  check records an Issue while a pin is "RECORD", so a placeholder can never pass. Fixture functions throw the typed
  `TimeLockLabyrinthError` and tests call them with `try`; `checkPin(_ label:, _ actual:, _ pinned:)` names the pin it
  checks. Every fixture bound below was checked against data-model.md and the model's runs before it was written
  (each of the ten levels passes the model's validation: grid sides 2 … 12, route 2 … 32 neighbouring distinct cells,
  1 … 6 gates off the entry with patterns of `loop` slots, loop 2 … 8, some gate unlocked, 1 … 3 sentinels with
  corridors inside the grid and disjoint, inward directions at ends, hold 0 … 6, horizon 1 … 120, budget 1 … 40, no
  start contact, start not escaped).
- **Lessons of R03-G10-01 … R03-G19-01 carried up front:**
  - `ProductSearch.run` asks `violated` at the root and counts a full prefix with no violation as a solution, so the
    constraint form must report a failing full assignment as constraint 0 or 1 and be nil only when it escapes.
  - Sentinel steps come only from `ShuttleStep.stepped()`, contacts only from `BodyContact.first(previous:current:)`
    (traveler as body 0), slots only from `RingTurns.wrapped(_:count:)`, grid arithmetic only from `CellGrid`; no
    local triangle wave, pair scan or modulo in the kernel (the tests' independent evaluation writes its own on
    purpose).
  - `applied` refuses exactly what play refuses on the patterns (unknown gate, bad slot, locked gate), so the
    puzzle's moves and play agree.
  - `PuzzleValidator` saturates its path and solved-state counts at 2, and its explored count is the states within
    maxLength: tests count shortest sequences and escaping patterns themselves and read explored from the first run.
  - Long `describe` and `#expect` expressions are split into small typed constants (type-check timeouts).
  - Colour-word checks compare whole words ("anchored" contains "red").
  - Malformed patterns never trap: the run's functions are tested on short, long and out-of-range patterns.
  - Narrow-level tests assert what the level fixes, not a count they assume.
  - The fixture file's signatures in the contract are binding for agents B, C and D.
  - Simulator package tests need Developer Tools access on this Mac; while the owner step of 2026-12-22
    (docs/release/owner-devtools-blocked-2026-12-22.md) is open they are held: check `DevToolsSecurity -status` first
    and never start a run that can only time out.
  - A planned claim copied from the model may be wrong (R03-G19-01 T-009: tick 6 of the start run): the tests compute
    counts by brute force and compare, and any difference is traced and noted, never pinned blindly.
  - The first host run may fail only on "RECORD" pins; the printed values are compared with the Python predictions
    before any pin is written.
- **No device or owner tasks** in this feature ([device] and [owner] items: none).

## Phase 1: Setup

- [X] T-R03G2001-001 Baseline: confirm with `git log` that `Packages/VisualCore` is unchanged since the last VisualCore
  host-full run (`R03-G19-01.baseline-host`, exit 0) and that this feature changes nothing there; no baseline rerun
  and no reference regression (plan §Summary). — Verified 2026-12-23: last Packages/VisualCore change 12e3f4652 (04:24Z) precedes R03-G19-01.baseline-host exit 0 (finished 04:39Z); this feature's diff touches only Packages/ExperiencesRound03, the specs, ci.yml and docs
- [X] T-R03G2001-002 (lead) Edit `Packages/ExperiencesRound03/Package.swift`: add the library product
  `TimeLockLabyrinthCore`, the target `TimeLockLabyrinthCore` (path `TimeLockLabyrinth/Core`, depending on
  VisualCoreMath and VisualCoreSimulation) and the test target `TimeLockLabyrinthCoreTests` (path
  `TimeLockLabyrinth/CoreTests`), with an "R03-G20-01" comment. Proven by `host-core`. — Verified 2026-12-23: host-core-r2 exit 0, 65 tests in 5 suites, 2026-12-23

## Phase 2: Foundational — fixtures (blocks every story)

- [X] T-R03G2001-003 [P] Write
  `Packages/ExperiencesRound03/TimeLockLabyrinth/CoreTests/TimeLockLabyrinthTestFixtures.swift` (agent A): the ten
  fixed levels of data-model.md §Fixed levels exactly (`enum LabyrinthFixtures`, each
  `static func <name>() throws(TimeLockLabyrinthError) -> TimeLockLabyrinthLevel`; `r03-g20-cx-swap` and
  `r03-g20-cx-hold` with `certifiedImpossible: true`; `r03-g20-locked` with gate 1 locked at (0, 1, 1)); the linear
  congruential sequence (seed 1); an independent plain evaluation (route index advanced unless the next index holds
  a gate whose `t % loop` slot is 0, sentinel offsets stepped with literal end reversal, cells by `row * columns +
  column`, traveler-to-sentinel shared-cell and swap comparison; not `ShuttleStep`, `BodyContact`, `CellGrid`,
  `RingTurns` or the kernel) of cells, contacts and the judgement; an enumeration of every pattern set written in the
  test; and `checkPin(_:_:_:)` that records an Issue while a pin is "RECORD". — Verified 2026-12-23: host-core-r2 exit 0, 65 tests in 5 suites, 2026-12-23

## Phase 3: User Story 1 — an exact, versioned labyrinth (P1) 🎯

- [X] T-R03G2001-004 [P] [US1] Write tests first in
  `Packages/ExperiencesRound03/TimeLockLabyrinth/CoreTests/TimeLockLabyrinthLevelTests.swift` (agent A):
  - the 10 fixed levels round-trip byte for byte (`CanonicalJSON`) and decode only canonical bytes (`encoding`
    otherwise); their fingerprints equal pinned constants ("RECORD" until two host runs agree; predicted in research
    S7);
  - at least one refusal per `r3-g20.*` code of data-model.md (23 codes): version 2 (`version`); an id that is not a
    slug or longer than 32 (`id`); 1 and 13 columns (`columns`); 1 and 13 rows (`rows`); a route of 1 cell, of 33
    cells, a cell outside the grid (`route`); two route cells not neighbours, a diagonal step (`routeStep`); a cell
    twice (`routeRepeat`); loop 1 and 9 (`loop`); no gate, seven gates, a gate on index 0, past the exit, unsorted
    (`gates`); a pattern of the wrong length, a value 2 (`patterns`); locked unsorted, out of range, every gate locked
    (`locked`); no sentinel, four, lists of unequal length (`sentinels`); axis 2 (`axes`); amplitude 0 and 5
    (`amplitudes`); a corridor leaving the grid on either side (`corridors`); offset A + 1 (`offsets`); direction 0,
    and +1 at offset +A (`directions`); two corridors sharing a cell (`overlap`); hold 7 (`hold`); horizon 0 and 121
    (`horizon`); budget 0 and 41 (`budget`); a sentinel on the entry at tick 0 (`startContact`); the fixture with its
    nearest solution as start patterns (`startSolved`);
  - the validation order of data-model.md (a level with two faults reports the earlier);
  - `gateCount`, `sentinelCount`, `freeGates` ([0, 1, 2] for the fixture, [0, 2] for `r03-g20-locked`),
    `startPatterns`, `grid`, `corridor` ([3, 9, 15, 21, 27] for the fixture's sentinel 0, [] outside),
    `sentinelCell` and `startShuttle` (nil outside the sentinels). — Verified 2026-12-23: host-core-r2 exit 0, 65 tests in 5 suites, 2026-12-23
- [X] T-R03G2001-005 [US1] Write `Packages/ExperiencesRound03/TimeLockLabyrinth/Core/TimeLockLabyrinthLevel.swift`
  (agent A) following the contract and the data model ("columns 2 … 12; rows 2 … 12; route 2 … 32 cells, each in the
  grid, each a neighbour of the one before, no cell twice; loop 2 … 8; 1 … 6 gate indices, sorted, distinct, each
  1 … route.count − 1; one pattern per gate of exactly loop values 0 or 1; locked sorted, distinct, at most gate
  count − 1; 1 … 3 sentinels, five lists of equal length; axis 0 or 1; amplitude 1 … 4; pivot and corridor in the
  grid; offset −A … +A; direction ±1, inward at an end; corridors disjoint; hold 0 … 6; horizon 1 … 120; budget
  1 … 40; no start contact; the start not escaped"), validating in that order, encoding with `CanonicalJSON`, the id
  with `CurriculumText.isSlug(id, maxLength: 32)`, `TimeLockLabyrinthError` conforming to `ReasonCodedError`
  (exposing `reasonCode`), the fingerprint as `StableHash.sha256Hex(Array(canonicalData()))`. Evidence: `--name
  host-core -- swift test --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthCoreTests`. — Verified 2026-12-23: host-core-r2 exit 0, 65 tests in 5 suites, 2026-12-23

## Phase 4: User Story 3 — exact win predicate (P1)

- [X] T-R03G2001-006 [P] [US3] Write tests first in
  `Packages/ExperiencesRound03/TimeLockLabyrinth/CoreTests/TimeLockLabyrinthRunTests.swift` (agent C):
  - **Gate ids:** `gateID` / `gate(id:)` round-trip every gate of 3 levels; `g0` … `g2` accepted on the fixture;
    `g3`, `g01`, `g-1`, `g+1`, `G1`, `g`, `p1` refused.
  - **Runs:** on every pattern set of the fixture and the three counterexamples, and on 200 pattern sets of
    `r03-g20-wide` from the linear congruential sequence (seed 1), `steps`, every tick's cells, wait flag and contact,
    and the judgement equal the independent evaluation; the fixture's start run keeps the traveler on cell 6 while
    sentinel cells go 9, 17 → 15, 23 → 21, 29 over ticks 0 … 2.
  - **Judgements:** at least 8 fixed pattern sets, each equal to the independent evaluation: `escaped(15)` (the
    fixture's nearest solution `0001|1000|0010`, waits at the entry to tick 3, at gate 1 from tick 5 to 8 and at gate
    2 from tick 9 to 10); a shared-cell contact during the hold (every slot open: arrival at tick 8, `caught(10, 1)`);
    a swap contact (counterexample 1's start, `caught(3, 0)`, traveler 2 → 3 and sentinel 3 → 2); a contact after the
    hold that does not count (counterexample 3's `001`, `escaped(7)`, the sentinel on the exit at tick 10);
    `stranded` (the fixture's start); a contact before the arrival (counterexample 2's `10`, `caught(4, 0)`);
    `impossible` on a certified level while `physicalJudge` runs; `canonicalText` `escaped:15`, `caught:10:1`,
    `stranded`, `impossible`.
  - **Constraint form:** `domainSizes` is twelve 2s for the fixture, two, two and three 2s for the counterexamples,
    six for `r03-g20-locked`; for every full assignment of the fixture, the counterexamples and `r03-g20-locked`
    `firstViolation` is nil exactly when the pattern set escapes, and equals a brute-force check written in the test
    on every prefix; no prefix of a solution is refuted; `violates(_:prefix:constraint:)` is true for every violated
    constraint; `patterns(values:)` refuses out-of-domain values.
  - **Moves:** `moves` at the fixture's start is the 12 toggles (g0 s0 … s3, g1 s0 … s3, g2 s0 … s3) in that order;
    on `r03-g20-locked` it omits gate 1 (6 toggles); `applied` is nil for gate 3, slot 4 and slot −1 and for a locked
    gate, and toggles a slot open and closed.
  - **Malformed patterns:** `steps`, `readout`, `judge`, `readoutHash` and `describe` do not trap on patterns with no
    gates, with seven gates, with slots of length 0 or 9, or with a value 2; a missing gate or slot reads as closed.
  - **Hashes:** `readoutHash` of the fixture's start and nearest solution and `judgementDigest` of the fixture (4,096
    pattern sets), `r03-g20-cx-swap` (4) and `r03-g20-cx-after` (8) are pinned by the "RECORD" rule;
    `judgementDigest` of `r03-g20-wide` (2⁴⁸) is nil.
  - **Texts:** `describe(gate:)` and `describe(tick:)` name route indices, cells, open slots, waits and contacts with
    numbers, never a colour word alone (whole-word comparison); "" for an index outside. — Verified 2026-12-23: host-core-r2 exit 0, 65 tests in 5 suites, 2026-12-23
- [X] T-R03G2001-007 [US3] Write `Packages/ExperiencesRound03/TimeLockLabyrinth/Core/TimeLockLabyrinthRun.swift`
  (agent A) using `ShuttleStep`, `BodyContact`, `CellGrid`, `RingTurns.wrapped`, `ReachableDigest` and `StableHash`,
  with the constraint form of the contract. Evidence: `--name host-core-r2`. — Verified 2026-12-23: host-core-r2 exit 0, 65 tests in 5 suites, 2026-12-23

## Phase 5: User Stories 2 and 4 — normalized actions, failure, undo and restart (P1, P2)

- [X] T-R03G2001-008 [P] [US2] [US4] Write tests first in
  `Packages/ExperiencesRound03/TimeLockLabyrinth/CoreTests/TimeLockLabyrinthPlayTests.swift` (agent B):
  - **Fixed script** of at least 40 actions on the fixture and `r03-g20-locked`: exact patterns and rejections;
    every rejection leaves the fingerprint unchanged and carries its reason and the cue of spec §Replay, invalid
    actions, in the spec's check order. Rejections covered: `unknownGate` (`g3`, `g01`, `x`), `badSlot` (4 and −1),
    `lockedGate` (`g1` on `r03-g20-locked`), `budgetExhausted`, `levelEnded` (toggle, undo and commit after `solved`
    and after `impossible`), `staleTick`, `nothingToUndo`, `nothingToRedo`. The SHA-256 of the script's
    fingerprints, each followed by LF, is pinned ("RECORD" rule; FR-R03G2001-011 replay).
  - **Acceptance scenarios** US2 and US4 exactly as written (`g0` in slot 3 gives one edit and `stranded`; toggling it
    again closes the slot with a second edit; the refusals of US2 scenario 2; budget 6 spent refuses toggles while
    undo works).
  - **Commit outcomes:** solved after the 3-edit witness (`g0` slot 3, `g1` slot 0, `g2` slot 2); a failed commit
    that leaves play open with patterns, edits and history unchanged; a commit with the budget spent; a repeated
    commit with the same judgement; `impossible` on a `certifiedImpossible` level; a toggle costs 1 edit, the other
    actions none.
  - **Undo, redo and restart:** at least 10 cases restore exact fingerprints, including an undone restart, a restart
    at the start, and redo cleared by a new action and by a restart; the same accepted actions on different ticks give
    the same fingerprints. — Verified 2026-12-23: host-core-r2 exit 0, 65 tests in 5 suites, 2026-12-23
- [X] T-R03G2001-009 [US2] [US4] Write
  `Packages/ExperiencesRound03/TimeLockLabyrinth/Core/TimeLockLabyrinthPlay.swift` (agent B) following the contract's
  action rules and the check order of spec §Replay, invalid actions; undo and redo through `SnapshotHistory`; the
  fingerprint through `CanonicalJSON.fingerprint`, excluding the last tick. Evidence: `--name host-core-r3`. — Verified 2026-12-23: host-core-r2 exit 0, 65 tests in 5 suites, 2026-12-23

## Phase 6: User Story 5 — puzzle contract (P2)

- [X] T-R03G2001-010 [P] [US5] Write tests first in
  `Packages/ExperiencesRound03/TimeLockLabyrinth/CoreTests/TimeLockLabyrinthPuzzleTests.swift` (agent D):
  - moves in fixed order: `TimeLockLabyrinthRun.moves(level, patterns)`;
  - `apply` returns nil exactly where play refuses the toggle;
  - `isSolved` equals "`physicalJudge` is escaped" on every pattern set of the fixture;
  - `PuzzleValidator.certify` of a `PuzzleLevel` with uniqueness `.goal`, `FairnessBudget(maxLength: 3)` and the
    witness (g0 slot 3, g1 slot 0, g2 slot 2) gives `valid`, shortest 3 and one solved state on `r03-g20-fx-small`
    (SC-R03G2001-006); with uniqueness `.none` and maxLength 6 it is `valid` too; explored is read from the first run
    and compared with the model's 299 pattern sets within 3 edits and 2,510 within 6 (research S5; a difference is
    traced, not pinned blindly); the reported path count is 2 (saturated) and the test counts the 6 shortest
    sequences itself. — Verified 2026-12-23: host-core-r2 exit 0, 65 tests in 5 suites, 2026-12-23
- [X] T-R03G2001-011 [US5] Write `Packages/ExperiencesRound03/TimeLockLabyrinth/Core/TimeLockLabyrinthPuzzle.swift`
  (agent B) with rulesID `r03-g20-time-lock-labyrinth`, State `LabyrinthPatterns` and Move `LabyrinthToggle`.
  Evidence: `--name host-core-r4`. — Verified 2026-12-23: host-core-r2 exit 0, 65 tests in 5 suites, 2026-12-23
- [X] T-R03G2001-012 [P] [US3] [US5] Write
  `Packages/ExperiencesRound03/TimeLockLabyrinth/CoreTests/TimeLockLabyrinthCounterexampleTests.swift` (agent D):
  - `r03-g20-fx-small`: the start is `stranded` with 12 moves; 4,096 reachable pattern sets; exactly 4 escape, all
    `escaped(15)` (`0001|1000|0010` at 3 edits by 6 shortest sequences, then 4, 4 and 5 edits: gate 2's slots 0 and 3
    free); 3,593 caught and 499 stranded; the farthest pattern set 12 edits away; 2,510 within 6 edits; a
    `ProductSearch` with the constraint form finds the 4 solutions (its work counts are read from the first run); a
    rule with hold 0, written in the test, escapes 1,383; a first-pass-only gate rule escapes none;
  - counterexample 1 (`r03-g20-cx-swap`): 4 pattern sets, all `caught(3, 0)` by a swap; an exhaustive `ProductSearch`
    finishes with 0 solutions and `RefutationChecker` accepts the refutation (SC-R03G2001-007); commit with
    `certifiedImpossible` reports `impossible`; a judgement without swaps, written in the test, escapes 2 (`01` and
    `11`, both `escaped(5)`);
  - counterexample 2 (`r03-g20-cx-hold`): 4 pattern sets, none escapes (3 caught, 1 stranded); the start reports
    `stranded`; the same rule with hold 0 escapes 1 (`01`, `escaped(5)`);
  - counterexample 3 (`r03-g20-cx-after`): the start reports `stranded`; exactly one of 8 pattern sets escapes (`001`,
    `escaped(7)`, 1 edit away by 1 sequence; 6 caught, 1 stranded); its run has the sentinel on the exit at tick 10,
    after the hold; a whole-horizon judgement, written in the test, escapes none. — Verified 2026-12-23: host-core-r2 exit 0, 65 tests in 5 suites, 2026-12-23

## Phase 7: Platforms, CI and close

- [X] T-R03G2001-013 Record the pinned fingerprints, readout hashes, judgement digests and replay chain after two
  agreeing host runs, each equal to the Python prediction. Then, once `DevToolsSecurity -status` reports Developer
  mode enabled, run the simulator checks, iOS 27.2 first, then iOS 26.5: `--name core-27` and `--name core-26`:
  `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package
  --destination sim-27.2|sim-26.5 --action test --only-testing TimeLockLabyrinthCoreTests`. — Verified 2026-12-24: pins agree in two host runs (host-core-r2 exit 0, no RECORD left); simulator checks core-26, core-27 exit 0 after the owner enabled Developer Tools
- [X] T-R03G2001-014 (lead) Add `TimeLockLabyrinth` to round-three group c (the filter in ci.yml ending in
  `|WavefrontWeaver|PendulumTimeglass`) of the "ExperiencesRound03 host tests" matrix (research S8) and run the
  covering command locally: `--name ci-mirror -- swift test --package-path Packages/ExperiencesRound03 --filter`
  with that filter plus `|TimeLockLabyrinth` (split by suite if it would pass 540 s). — Verified 2026-12-23: R03-G20-01.ci-mirror exit 0, round-three group c with TimeLockLabyrinth, 15 test runs all passed
- [X] T-R03G2001-015 (lead) Documented-API check: `--name documented-api -- python3 scripts/check_documented_api.py
  --sources Packages/ExperiencesRound03/TimeLockLabyrinth`; and `--name api -- python3 scripts/check_public_api.py`
  (unchanged baseline). — Verified 2026-12-23: R03-G20-01.documented-api exit 0; R03-G20-01.api exit 0 (6,416 public declarations, 0 undocumented, baseline unchanged)
- [X] T-R03G2001-016 Docs: update `docs/automatedtesting.md` (the new target and its command) and the README (the
  R03-G20 row, the package row). Then `--name docs -- python3 scripts/validate_docs.py`. — Verified 2026-12-23: README row R03-G20 and package row, docs/automatedtesting.md section; R03-G20-01.docs exit 0 (581 dossiers, 0 problems)
- [X] T-R03G2001-017 Run the script tests on their own in three parts (`--name script-tests-a`, `-b`, `-c` --
  `python3 scripts/test_scripts.py -k '__main__.[A-L]*'`, `'__main__.[M-Z]*'`, `'tool_tests_*'`). — Verified 2026-12-23: R03-G20-01.script-tests-a/b/c exit 0 (557, 508 and 325 tests OK)
- [X] T-R03G2001-018 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then
  `build_catalog.py --check` last (`--name catalog`), seal and record the gate (or block it on the owner step while
  T-013's simulator checks wait). — Verified 2026-12-24: converge round 1 appended T-019 (host rerun after a VisualCore change), host-core-r3 exit 0 (65 tests); round 2 appended nothing; core-27/core-26 65 tests each; catalog-held exit 0 last

## Analyze amendments (2026-12-23)

- I1: the run bound is 6 · 121 = 726 pair tests, not 3 · 121: `BodyContact.first` scans every pair of the four
  bodies (sentinel pairs never touch, their corridors being disjoint). Corrected in spec §Limits, plan §Technical
  Context, data-model §Run and checklist CHK029.
- Signatures checked against committed code: `CellGrid.init?(rows:columns:)`, `RingTurns.wrapped(_:count:)`,
  `ShuttleStep.init?(amplitude:offset:direction:)`, `BodyContact.first(previous:current:)`, `PuzzleRules`,
  `FairnessBudget(minLength: 1, maxLength:, maxBranching: 64 …)` (fixture branching 12, `wide` 48),
  `PuzzleValidator.certify(_:rules:)`, `ProductSearch.run(domainSizes:budget:keepLimit:…)`,
  `RefutationChecker.verify`, `ReachableDigest` (nil only above `limit`), `SnapshotHistory`,
  `CanonicalJSON.fingerprint`, `CurriculumText.isSlug(_:maxLength:)`, `ReasonCodedError`.
- Stale assumptions to verify before execution: the owner's Developer Tools step still open (`DevToolsSecurity
  -status` reported "disabled" on 2026-12-23); the ci.yml group c filter still ending `|PendulumTimeglass`;
  `TimeLockLabyrinth`, `LabyrinthPatterns`, `LabyrinthToggle` and `LabyrinthJudgement` still unused names.

## Implement round 1 notes (2026-12-23)

- All 15 predicted pins (research S7) equal the first host run; explored 299 (maxLength 3) and 2,510 (maxLength 6)
  equal the model; the play chain equals agent B's model (844b818c…).
- The fixture `ProductSearch` work (6,151 units; dead ends 19 on constraint 0 and 3,053 on constraint 1) is read from
  the run as T-012 says. It differs from a replica built on the plan-time `cons.py` bound (7,111; 499 on constraint
  0) because the kernel also refutes a prefix whose run is already stranded before the next undecided gate (the rule
  "no decision tick: the full run decides", binding point 4 of the lead's brief); both forms are prefix-sound, and
  the kernel's form equals the brute-force check of `TimeLockLabyrinthRunTests` on all 8,191 fixture prefixes.

## Dependencies and parallel work

- Phase 1 → Phase 2 (agent A's fixtures) → Phases 3 … 6; T-013 … T-018 after every source task.
- In parallel: agent A's fixtures, level tests, Level and Run files; agent B's play tests, Play and Puzzle files;
  agent C's run tests; agent D's puzzle and counterexample tests. B, C and D code against the contract and A's fixture
  signatures, so all four draft at once in the scratchpad; the lead installs everything together and runs host-core.
- Story order: US1 (level) → US3 (run) → US2/US4 (play) → US5 (puzzle); each story's tests are written before its
  source file.

## Implementation strategy

MVP is US1 (a level that loads, round-trips and refuses bad data). Each later phase adds one file pair with its tests;
pins are recorded only after two agreeing host runs; the gate is blocked, not failed, while the simulator checks wait
on the owner's Developer Tools step.

## Phase 8: Convergence

- [X] T-R03G2001-019 Rerun `swift test --package-path Packages/ExperiencesRound03 --filter
  TimeLockLabyrinthCoreTests` on the current tree (after VisualCore commit 2a6aeb017 added RingTurns wraps:
  overloads) and require 65 passing tests with unchanged pins, per SC-R03G2001-008 (partial) — Verified 2026-12-24: host-core-r3 exit 0, 65 tests in 5 suites passed on the current tree with every pin unchanged
