# Tasks: R03-G21-01 — Phase Garden: domain rules and normalized action contract

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/phase-garden-core.md](contracts/phase-garden-core.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G21-01 --name <check> -- <command>`, with
  relative paths only and a new name for each run.
- **Commits:** commit after each task with explicit paths and no trailers; push after `prepush_scan.py` passes.
- **Order:** write the tests before the code they prove. Nothing is installed in the working tree while an evidence
  chain runs; agents draft in the scratchpad.
- **Ownership (one writer per file, plan §Parallel work and ownership):**
  - Agent A: the Level and Run files, `PhaseGardenTestFixtures.swift` and `PhaseGardenLevelTests.swift`.
  - Agent B: the Play and Puzzle files and `PhaseGardenPlayTests.swift`.
  - Agent C: `PhaseGardenRunTests.swift`.
  - Agent D: `PhaseGardenPuzzleTests.swift` and `PhaseGardenCounterexampleTests.swift`.
  - The lead: Package.swift, ci.yml, the README, the documents, installation, every run, every pin, every tick and
    every commit. Agents B, C and D code against the contract and agent A's fixture signatures.
- **Fixtures:** the ten fixed levels of data-model.md §Fixed levels written in Swift in `PhaseGardenTestFixtures.swift`;
  no random source (the catalogue's seed is first used by the level compiler of R03-G21-03; pseudo-random sets come
  from a linear congruential sequence written in the test, seed 1). Pins stay "RECORD" until two host runs agree; each
  pin is first predicted by the Python model of research S7, and the pin check records an Issue while a pin is
  "RECORD", so a placeholder can never pass. Fixture functions throw the typed `PhaseGardenError` and tests call them
  with `try`; `checkPin(_ label:, _ actual:, _ pinned:)` names the pin it checks. Every fixture bound below was checked
  against data-model.md and the model's runs before it was written (each of the ten levels passes the model's
  validation: 2 … 4 flowers, cycles 3 … 12, phases below the cycle, stamina 0 … 6, links sorted and distinct with no
  self link and nudge 1 … 3, loop 2 … 8, gusts 0 … n, a free slot, hold 0 … 6, horizon 1 … 120, budget 1 … 40, start
  not synced).
- **Lessons of R03-G10-01 … R03-G20-01 carried up front:**
  - `ProductSearch.run` asks `violated` at the root and counts a full prefix with no violation as a solution, so the
    constraint form must report a failing full assignment as constraint 0 or 1 and be nil only when it syncs.
  - Slots come only from `RingTurns.wrapped(_:count:)`; no local modulo in the kernel (the tests' independent
    evaluation writes its own on purpose, with a literal fixed-point bloom closure).
  - `applied` refuses exactly what play refuses on the loop (unknown slot, value outside 0 … n, locked slot,
    unchanged value), so the puzzle's moves and play agree.
  - `PuzzleValidator` saturates its path and solved-state counts at 2, and its explored count is the states within
    maxLength: tests count shortest sequences and syncing loops themselves and read explored from the first run.
  - `ProductSearch` work counts are read from the first host run, never predicted (R03-G20-01's replica differed).
  - Long `describe` and `#expect` expressions are split into small typed constants (type-check timeouts).
  - Colour-word checks compare whole words ("anchored" contains "red").
  - Malformed loops never trap: the run's functions are tested on short, long and out-of-range loops.
  - Narrow-level tests assert what the level fixes, not a count they assume.
  - The fixture file's signatures in the contract are binding for agents B, C and D.
  - Simulator package tests need Developer Tools access on this Mac; while the owner step of 2026-12-22
    (docs/release/owner-devtools-blocked-2026-12-22.md) is open they are held: check `DevToolsSecurity -status` first
    and never start a run that can only time out.
  - A planned claim copied from the model may be wrong: the tests compute counts by brute force and compare, and any
    difference is traced and noted, never pinned blindly.
  - The first host run may fail only on "RECORD" pins; the printed values are compared with the Python predictions
    before any pin is written.
- **No device or owner tasks** in this feature ([device] and [owner] items: none).

## Phase 1: Setup

- [X] T-R03G2101-001 Baseline: confirm with `git log` that `Packages/VisualCore` is unchanged since the last VisualCore
  host-full run (`R03-G19-01.baseline-host`, exit 0) and that this feature changes nothing there; no baseline rerun
  and no reference regression (plan §Summary). — Verified 2026-12-23: git log shows Packages/VisualCore last changed before R03-G19-01.baseline-host (exit 0, 04:39Z); this feature changes nothing there
- [X] T-R03G2101-002 (lead) Edit `Packages/ExperiencesRound03/Package.swift`: add the library product
  `PhaseGardenCore`, the target `PhaseGardenCore` (path `PhaseGarden/Core`, depending on VisualCoreMath and
  VisualCoreSimulation) and the test target `PhaseGardenCoreTests` (path `PhaseGarden/CoreTests`), with an
  "R03-G21-01" comment. Proven by `host-core`. — Verified 2026-12-23: PhaseGardenCore and PhaseGardenCoreTests build and run; host-core-r2 exit 0 on 2026-12-23 (.autonomy/migration/checks/R03-G21-01.host-core-r2.json): 67 tests in 5 suites

## Phase 2: Foundational — fixtures (blocks every story)

- [X] T-R03G2101-003 [P] Write `Packages/ExperiencesRound03/PhaseGarden/CoreTests/PhaseGardenTestFixtures.swift`
  (agent A): the ten fixed levels of data-model.md §Fixed levels exactly (`enum PhaseGardenFixtures`, each
  `static func <name>() throws(PhaseGardenError) -> PhaseGardenLevel`; `r03-g21-cx-wilt` and `r03-g21-cx-late` with
  `certifiedImpossible: true`; `r03-g21-locked` with slots 1 and 3 locked); the linear congruential sequence (seed 1);
  an independent plain evaluation (phases advanced with `t % loop`, blooms by a literal fixed-point closure: repeat
  until no change, any unbloomed target of a bloomed source receives that link's nudge once; resets, lone counts, the
  sync, hold and wilt rules; not `RingTurns` or the kernel) of ticks and the judgement; an enumeration of every loop
  written in the test; and `checkPin(_:_:_:)` that records an Issue while a pin is "RECORD". — Verified 2026-12-23: host-core-r2 exit 0 (.autonomy/migration/checks/R03-G21-01.host-core-r2.json): 67 tests in 5 suites; 21 pins equal to the Python predictions (host-core printed them; host-core-r2 confirmed them pinned)

## Phase 3: User Story 1 — an exact, versioned garden (P1) 🎯

- [X] T-R03G2101-004 [P] [US1] Write tests first in
  `Packages/ExperiencesRound03/PhaseGarden/CoreTests/PhaseGardenLevelTests.swift` (agent A):
  - the 10 fixed levels round-trip byte for byte (`CanonicalJSON`) and decode only canonical bytes (`encoding`
    otherwise); their fingerprints equal pinned constants ("RECORD" until two host runs agree; predicted in research
    S7);
  - at least one refusal per `r3-g21.*` code of data-model.md (14 codes plus `encoding`): version 2 (`version`); an id
    that is not a slug or longer than 32 (`id`); 1 and 5 flowers (`flowers`); cycle 2 and 13 (`periods`); a phase
    equal to its cycle, −1, a list of the wrong length (`phases`); stamina 7, −1, wrong length (`stamina`); a self
    link, a nudge 0 and 4, unequal list lengths, unsorted links, a repeated pair, a flower index n, 13 links
    (`links`); loop 1 and 9 (`loop`); a gust n + 1, −1, a loop of the wrong length (`gusts`); locked unsorted, out of
    range, every slot locked (`locked`); hold 7 (`hold`); horizon 0 and 121 (`horizon`); budget 0 and 41 (`budget`);
    the fixture with `020202` as its start loop (`startSolved`);
  - the validation order of data-model.md (a level with two faults reports the earlier);
  - `flowerCount`, `linkCount`, `freeSlots` ([0 … 5] for the fixture, [0, 2, 4] for `r03-g21-locked`) and
    `startGusts`. — Verified 2026-12-23: host-core-r2 exit 0 (.autonomy/migration/checks/R03-G21-01.host-core-r2.json): 67 tests in 5 suites; 21 pins equal to the Python predictions (host-core printed them; host-core-r2 confirmed them pinned)
- [X] T-R03G2101-005 [US1] Write `Packages/ExperiencesRound03/PhaseGarden/Core/PhaseGardenLevel.swift` (agent A)
  following the contract and the data model ("periods 2 … 4 entries, each 3 … 12; phases one per flower, each
  0 … period − 1; stamina one per flower, each 0 … 6; 0 … 12 links, equal lengths, from ≠ to, nudge 1 … 3, sorted by
  (from, to, nudge), no (from, to) pair twice; loop 2 … 8; gusts exactly loop values, each 0 … n; locked sorted,
  distinct, every slot 0 ..< loop, at most loop − 1 entries; hold 0 … 6; horizon 1 … 120; budget 1 … 40; the start
  loop not synced"), validating in that order, encoding with `CanonicalJSON`, the id with
  `CurriculumText.isSlug(id, maxLength: 32)`, `PhaseGardenError` conforming to `ReasonCodedError` (exposing
  `reasonCode`), the fingerprint as `StableHash.sha256Hex(Array(canonicalData()))`. Evidence: `--name host-core --
  swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenCoreTests`. — Verified 2026-12-23: host-core-r2 exit 0 (.autonomy/migration/checks/R03-G21-01.host-core-r2.json): 67 tests in 5 suites; 21 pins equal to the Python predictions (host-core printed them; host-core-r2 confirmed them pinned)

## Phase 4: User Story 3 — exact win predicate (P1)

- [X] T-R03G2101-006 [P] [US3] Write tests first in
  `Packages/ExperiencesRound03/PhaseGarden/CoreTests/PhaseGardenRunTests.swift` (agent C):
  - **Ids:** `slotID` / `slot(id:)` round-trip every slot of 3 levels; `s0` … `s5` accepted on the fixture; `s6`,
    `s01`, `s-1`, `s+1`, `S1`, `s`, `x` refused; `flowerID` / `value(flowerID:)` give `calm` for 0 and `f0` … `f2`
    for 1 … 3 on the fixture; `f3`, `f01`, `F0`, `Calm`, `y` refused.
  - **Runs:** on every loop of the fixture, the three counterexamples, `r03-g21-tight` and `r03-g21-locked`, and on 200
    loops of `r03-g21-wide` from the linear congruential sequence (seed 1), every tick's phases, bloom set, lone counts
    and the judgement equal the independent evaluation (the bloom list compared as a set; its order checked on fixed
    ticks); the fixture's start run has phases (0,0,1), (1,1,2), (3,2,3), (4,3,4), (6,4,5), (7,5,6) at ticks 0 … 5,
    flower 0 blooms alone at tick 6 (lone counts 1,0,0) and flower 2 at tick 8 (1,0,1); the readout has horizon + 1
    ticks whatever the judgement.
  - **Judgements:** at least 8 fixed loops, each equal to the independent evaluation: `synced(8)` (the fixture's
    `020202`, phases (7,10,8) at tick 7 and (0,0,0) at tick 8 with bloom list [0, 1, 2]); `wilted(8, 2)` (the
    fixture's start); a cascade bloom (`r03-g21-cx-cascade`'s `22`: bloom list [0, 1] at tick 3, `synced(3)`);
    `wilted(1, 1)` (`r03-g21-cx-wilt`'s `00`); a late sync (`r03-g21-cx-late`'s `00`, `unsynced`; `r03-g21-tight`'s
    `112`, a sync at tick 8 with hold 4 and horizon 9); no sync by the horizon (`r03-g21-tight`'s `000`, `unsynced`);
    a wilt in the hold (`r03-g21-tight`'s `222`, a sync at tick 5, `wilted(8, 1)`); `synced(4)` (`r03-g21-tight`'s
    `100`); `impossible` on a certified level while `physicalJudge` runs; `canonicalText` `synced:8`, `wilted:8:2`,
    `unsynced`, `impossible`.
  - **Constraint form:** `domainSizes` is six 4s for the fixture, two 3s for each counterexample, three 4s for
    `r03-g21-locked` and eight 5s for `r03-g21-wide`; for every full assignment of the fixture, the counterexamples,
    `r03-g21-tight` and `r03-g21-locked` `firstViolation` is nil exactly when the loop syncs, and equals a brute-force
    check written in the test on every prefix; no prefix of a solution is refuted; `violates(_:prefix:constraint:)` is
    true for every violated constraint; `gusts(values:)` refuses out-of-domain values.
  - **Moves:** `moves` at the fixture's start is the 18 edits (s0 values 1, 2, 3; s1 values 0, 2, 3; … s5 values 0,
    2, 3) in that order; on `r03-g21-locked` it omits slots 1 and 3 (9 edits); `applied` is nil for slot 6, slot −1,
    value 4, a locked slot and the current value.
  - **Malformed loops:** `ticks`, `readout`, `judge`, `readoutHash` and `describe` do not trap on loops of length 0, 1
    or 9 or with values −1 or 9; a missing slot or out-of-range value reads as calm.
  - **Hashes:** `readoutHash` of the fixture's start and `020202` and `judgementDigest` of every fixed level but
    `r03-g21-wide` are pinned by the "RECORD" rule; `judgementDigest` of `r03-g21-wide` (390,625 loops) is nil.
  - **Texts:** `describe(flower:)` and `describe(tick:)` name cycles, phases, stamina, links, blooms and lone counts
    with numbers, never a colour word alone (whole-word comparison); "" for an index outside. — Verified 2026-12-23: host-core-r2 exit 0 (.autonomy/migration/checks/R03-G21-01.host-core-r2.json): 67 tests in 5 suites; 21 pins equal to the Python predictions (host-core printed them; host-core-r2 confirmed them pinned)
- [X] T-R03G2101-007 [US3] Write `Packages/ExperiencesRound03/PhaseGarden/Core/PhaseGardenRun.swift` (agent A) using
  `RingTurns.wrapped`, `ReachableDigest` and `StableHash`, with the constraint form of the contract. Evidence:
  `--name host-core-r2`. — Verified 2026-12-23: host-core-r2 exit 0 (.autonomy/migration/checks/R03-G21-01.host-core-r2.json): 67 tests in 5 suites; 21 pins equal to the Python predictions (host-core printed them; host-core-r2 confirmed them pinned)

## Phase 5: User Stories 2 and 4 — normalized actions, failure, undo and restart (P1, P2)

- [X] T-R03G2101-008 [P] [US2] [US4] Write tests first in
  `Packages/ExperiencesRound03/PhaseGarden/CoreTests/PhaseGardenPlayTests.swift` (agent B):
  - **Fixed script** of at least 40 actions on the fixture and `r03-g21-locked`: exact loops and rejections; every
    rejection leaves the fingerprint unchanged and carries its reason and the cue of spec §Replay, invalid actions, in
    the spec's check order. Rejections covered: `unknownSlot` (`s6`, `s01`, `x`), `unknownFlower` (`f3`, `y`),
    `lockedSlot` (`s1` on `r03-g21-locked`), `unchanged`, `budgetExhausted`, `levelEnded` (set, undo and commit after
    `solved` and after `impossible`), `staleTick`, `nothingToUndo`, `nothingToRedo`. The SHA-256 of the script's
    fingerprints, each followed by LF, is pinned ("RECORD" rule; FR-R03G2101-011 replay).
  - **Acceptance scenarios** US2 and US4 exactly as written (`s1` to `f1` gives one edit and `wilted(8, 2)`; setting
    it back to `f0` costs a second edit; the refusals of US2 scenario 2; budget 6 spent refuses edits while undo
    works).
  - **Commit outcomes:** solved after the 3-edit witness (`s1`, `s3` and `s5` to `f1`); a failed commit that leaves
    play open with loop, edits and history unchanged; a commit with the budget spent; a repeated commit with the same
    judgement; `impossible` on a `certifiedImpossible` level; an edit costs 1, the other actions none.
  - **Undo, redo and restart:** at least 10 cases restore exact fingerprints, including an undone restart, a restart
    at the start, and redo cleared by a new action and by a restart; the same accepted actions on different ticks give
    the same fingerprints. — Verified 2026-12-23: host-core-r2 exit 0 (.autonomy/migration/checks/R03-G21-01.host-core-r2.json): 67 tests in 5 suites; 21 pins equal to the Python predictions (host-core printed them; host-core-r2 confirmed them pinned)
- [X] T-R03G2101-009 [US2] [US4] Write `Packages/ExperiencesRound03/PhaseGarden/Core/PhaseGardenPlay.swift` (agent B)
  following the contract's action rules and the check order of spec §Replay, invalid actions; undo and redo through
  `SnapshotHistory`; the fingerprint through `CanonicalJSON.fingerprint`, excluding the last tick. Evidence:
  `--name host-core-r3`. — Verified 2026-12-23: host-core-r2 exit 0 (.autonomy/migration/checks/R03-G21-01.host-core-r2.json): 67 tests in 5 suites; 21 pins equal to the Python predictions (host-core printed them; host-core-r2 confirmed them pinned)

## Phase 6: User Story 5 — puzzle contract (P2)

- [X] T-R03G2101-010 [P] [US5] Write tests first in
  `Packages/ExperiencesRound03/PhaseGarden/CoreTests/PhaseGardenPuzzleTests.swift` (agent D):
  - moves in fixed order: `PhaseGardenRun.moves(level, gusts)`;
  - `apply` returns nil exactly where play refuses the edit;
  - `isSolved` equals "`physicalJudge` is synced" on every loop of the fixture;
  - `PuzzleValidator.certify` of a `PuzzleLevel` with uniqueness `.goal`, `FairnessBudget(maxLength: 3)` and the
    witness (`s1`, `s3`, `s5` to value 2) gives `valid`, shortest 3 and one solved state on `r03-g21-fx-small`
    (SC-R03G2101-006); with uniqueness `.none` and maxLength 6 it is `valid` too; explored is read from the first run
    and compared with the model's 694 loops within 3 edits and 4,096 within 6 (research S5; a difference is traced,
    not pinned blindly); the reported path count is 2 (saturated) and the test counts the 6 shortest sequences
    itself. — Verified 2026-12-23: host-core-r2 exit 0 (.autonomy/migration/checks/R03-G21-01.host-core-r2.json): 67 tests in 5 suites; 21 pins equal to the Python predictions (host-core printed them; host-core-r2 confirmed them pinned)
- [X] T-R03G2101-011 [US5] Write `Packages/ExperiencesRound03/PhaseGarden/Core/PhaseGardenPuzzle.swift` (agent B)
  with rulesID `r03-g21-phase-garden`, State `GustLoop` and Move `GustEdit`. Evidence: `--name host-core-r4`. — Verified 2026-12-23: host-core-r2 exit 0 (.autonomy/migration/checks/R03-G21-01.host-core-r2.json): 67 tests in 5 suites; 21 pins equal to the Python predictions (host-core printed them; host-core-r2 confirmed them pinned)
- [X] T-R03G2101-012 [P] [US3] [US5] Write
  `Packages/ExperiencesRound03/PhaseGarden/CoreTests/PhaseGardenCounterexampleTests.swift` (agent D):
  - `r03-g21-fx-small`: the start is `wilted(8, 2)` with 18 moves; 4,096 reachable loops, the farthest 6 edits away,
    19 / 154 / 694 / 1,909 within 1 / 2 / 3 / 4 edits; exactly 68 sync, all at tick 7 or 8 (46 and 22), and 4,028
    wilt; the nearest `020202` at 3 edits by 6 shortest sequences, then 16, 33 and 18 loops at 4, 5 and 6 edits; a
    `ProductSearch` with the constraint form finds the 68 solutions (its work counts are read from the first run); a
    rule without the cascade, written in the test, syncs 42;
  - counterexample 1 (`r03-g21-cx-cascade`): 9 loops, exactly one syncs (`22`, `synced(3)`, 2 edits by 2 sequences);
    the start is `wilted(3, 0)`; a rule without the cascade syncs none; a rule that carries excess growth syncs 2;
  - counterexample 2 (`r03-g21-cx-wilt`): all 9 loops `wilted(1, 1)`; an exhaustive `ProductSearch` finishes with 0
    solutions and `RefutationChecker` accepts the refutation (SC-R03G2101-007); commit with `certifiedImpossible`
    reports `impossible`; with stamina [2, 1], written in the test, `00` syncs at 3 and `12` at 2;
  - counterexample 3 (`r03-g21-cx-late`): 9 loops, none syncs (3 `unsynced` by a late sync: `00`, `12`, `21`; 6
    wilted); the start is `unsynced`; with hold 0 those 3 sync (`00` at 6, `12` and `21` at 4). — Verified 2026-12-23: host-core-r2 exit 0 (.autonomy/migration/checks/R03-G21-01.host-core-r2.json): 67 tests in 5 suites; 21 pins equal to the Python predictions (host-core printed them; host-core-r2 confirmed them pinned)

## Phase 7: Platforms, CI and close

- [X] T-R03G2101-013 Record the pinned fingerprints, readout hashes, judgement digests and replay chain after two
  agreeing host runs, each equal to the Python prediction. Then, once `DevToolsSecurity -status` reports Developer
  mode enabled, run the simulator checks, iOS 27.2 first, then iOS 26.5: `--name core-27` and `--name core-26`:
  `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package
  --destination sim-27.2|sim-26.5 --action test --only-testing PhaseGardenCoreTests`. — Verified 2026-12-24: pins agree in two host runs (host-core-r2, host-core-r3 exit 0, no RECORD left); simulator checks core-26, core-27 exit 0 after the owner enabled Developer Tools
- [X] T-R03G2101-014 (lead) Add `PhaseGarden` to round-three group c (the filter in ci.yml ending in
  `|PendulumTimeglass|TimeLockLabyrinth`) of the "ExperiencesRound03 host tests" matrix (research S8) and run the
  covering command locally: `--name ci-mirror -- swift test --package-path Packages/ExperiencesRound03 --filter`
  with that filter plus `|PhaseGarden` (split by suite if it would pass 540 s). — Verified 2026-12-23: ci.yml group c ends |TimeLockLabyrinth|PhaseGarden; ci-mirror exit 0 (.autonomy/migration/checks/R03-G21-01.ci-mirror.json), 14 test runs, all PhaseGarden suites passed
- [X] T-R03G2101-015 (lead) Documented-API check: `--name documented-api -- python3 scripts/check_documented_api.py
  --sources Packages/ExperiencesRound03/PhaseGarden`; and `--name api -- python3 scripts/check_public_api.py`
  (unchanged baseline). — Verified 2026-12-23: documented-api exit 0 and api exit 0 (.autonomy/migration/checks/R03-G21-01.documented-api.json, R03-G21-01.api.json); baseline unchanged
- [X] T-R03G2101-016 Docs: update `docs/automatedtesting.md` (the new target and its command) and the README (the
  R03-G21 row, the package row). Then `--name docs -- python3 scripts/validate_docs.py`. — Verified 2026-12-23: README R03-G21 row and docs/automatedtesting.md entry; docs-r2 exit 0 (.autonomy/migration/checks/R03-G21-01.docs-r2.json)
- [X] T-R03G2101-017 Run the script tests on their own in three parts (`--name script-tests-a`, `-b`, `-c` --
  `python3 scripts/test_scripts.py -k '__main__.[A-L]*'`, `'__main__.[M-Z]*'`, `'tool_tests_*'`). — Verified 2026-12-23: script-tests-a, -b and -c exit 0 (.autonomy/migration/checks/R03-G21-01.script-tests-{a,b,c}.json)
- [X] T-R03G2101-018 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then
  `build_catalog.py --check` last (`--name catalog`), seal and record the gate (or block it on the owner step while
  T-013's simulator checks wait). — Verified 2026-12-24: converge audit traced every FR/SC and acceptance scenario to source and to tests that passed in core-27 and core-26 (67 tests each); nothing appended; catalog-held exit 0 last

## Dependencies and parallel work

- T-001 and T-002 first; T-003 (fixtures) blocks every test file.
- Agents A–D draft in parallel, one writer per file: A (T-003, T-004, T-005, T-007), B (T-008, T-009, T-011),
  C (T-006), D (T-010, T-012). Tests come before the code they prove; the lead installs all drafts together and runs
  `host-core`.
- T-013 … T-017 follow the first green host run; T-018 closes.
- MVP: User Story 1 (T-003 … T-005), then US3, US2/US4 and US5.

## Analyze amendments (2026-12-23)

- I1: a tick has at most 12 pushes, not 4 · 12: each link fires at most once per tick because its source blooms at
  most once. Corrected in plan §Fail-closed paths and data-model §Run (spec §Limits already said 12).
- I2: the phase bound within a tick is 11 + 2 + 3 · 3 = 22 (at most 3 incoming links per flower), not 50. Corrected
  in plan §Fail-closed paths and checklist CHK027.
- Signatures checked against committed code: `RingTurns.wrapped(_:count:)`, `CurriculumText.isSlug(_:maxLength:)`,
  `FairnessBudget(minLength: 1, maxLength:, maxBranching: 64 …)` (fixture branching 18, `wide` 32),
  `PuzzleValidator.certify(_:rules:)`, `ProductSearch.run(domainSizes:budget:keepLimit:…)`,
  `RefutationChecker.verify`, `ReachableDigest` (nil only above `limit`), `SnapshotHistory`,
  `CanonicalJSON.fingerprint`, `ReasonCodedError`.
- A3 (HIGH, found by the stale-name check): `GardenJudgement` and `GardenReadout` are already public types of
  `SpectrumGardenCore`. The contract's types are renamed `BloomJudgement`, `BloomReadout`, `BloomTick` and `GustEdit`
  (and the test fixtures `PhaseGardenFixtures`) in every artifact, so no two round-three cores share a public name.
- Stale assumptions to verify before execution: the owner's Developer Tools step still open (`DevToolsSecurity
  -status` reported "disabled" on 2026-12-23); the ci.yml group c filter still ending `|TimeLockLabyrinth`;
  `PhaseGarden`, `GustLoop`, `GustEdit`, `BloomJudgement`, `BloomReadout` and `BloomTick` still unused names
  (checked by grep on 2026-12-23: none is used).

## Phase 8: Convergence

- [X] T-R03G2101-019 Correct the `PhaseGardenRun.moves` doc bound in
  `Packages/ExperiencesRound03/PhaseGarden/Core/PhaseGardenRun.swift` to "at most 8 · 4 = 32" (a level may leave all
  8 slots free; `r03-g21-wide` has 32 start moves, as `PhaseGardenPuzzle.moves` already says) and assert in
  `PhaseGardenRunTests.swift` that `wide`'s start has exactly 32 moves; evidence `--name host-core-r3` per
  FR-R03G2101-010 (contradicts) — Verified 2026-12-23: doc bound 32; wide start asserts 32 moves; host-core-r3 exit 0 (.autonomy/migration/checks/R03-G21-01.host-core-r3.json), 67 tests in 5 suites
