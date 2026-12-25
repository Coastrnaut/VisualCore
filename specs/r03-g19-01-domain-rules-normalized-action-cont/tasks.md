# Tasks: R03-G19-01 — Pendulum Timeglass: domain rules and normalized action contract

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/pendulum-timeglass-core.md](contracts/pendulum-timeglass-core.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G19-01 --name <check> -- <command>`, with
  relative paths only and a new name for each run.
- **Commits:** commit after each task with explicit paths and no trailers; push after `prepush_scan.py` passes.
- **Order:** write the tests before the code they prove. Nothing is installed in the working tree while an evidence
  chain runs; agents draft in a scratchpad copy.
- **Ownership (one writer per file, plan §Parallel work and ownership):**
  - Agent A: `ShuttleStep.swift`, `BodyContact.swift`, `ShuttleStepTests.swift` and `BodyContactTests.swift`.
  - Agent B: the Level and Run files, `PendulumTimeglassTestFixtures.swift` and the level and run tests.
  - Agent C: the Play and Puzzle files and their tests, against the contract.
  - Agent D: `PendulumTimeglassCounterexampleTests.swift` (fixture, counterexamples, search, digests).
  - The lead: Package.swift, ci.yml, the API baseline, the READMEs, the documents, installation, every run, every
    pin, every tick and every commit.
- **Fixtures:** the ten fixed levels of data-model.md §Fixed levels written in Swift in
  `PendulumTimeglassTestFixtures.swift`; no random source (the catalogue's seed is first used by the level compiler of
  R03-G19-03; pseudo-random sets come from a linear congruential sequence written in the test, seed 1). Pins stay
  "RECORD" until two host runs agree, each pin is first predicted by the Python model of research S7, and the pin
  check records an Issue while a pin is "RECORD", so a placeholder can never pass. Fixture functions throw the typed
  `PendulumTimeglassError` and tests call them with `try`; `checkPin(_ label:, _ actual:, _ pinned:)` names the pin it
  checks. Every fixture bound below was checked against data-model.md by the model before it was written (each of
  the ten levels passes the model's validation: width 2 … 24, 1 … 4 pendulums, amplitude 1 … 4, tracks inside the
  line, inward directions at ends, distinct marks on their own tracks, loop 2 … 8, horizon 1 … 120, window inside the
  horizon, budget 1 … 40, no start contact, start not synced).
- **Lessons of R03-G10-01 … R03-G18-01 carried up front:**
  - `ProductSearch.run` asks `violated` at the root and counts a full prefix with no violation as a solution, so the
    constraint form must report a failing full assignment as constraint 0 or 1 and be nil only when it synchronizes.
  - Steps come only from `ShuttleStep.stepped()`, contacts only from `BodyContact.first(previous:current:)`, slots only
    from `RingTurns.wrapped(_:count:)`; no local triangle wave, pair scan or modulo in the kernel (the tests'
    independent evaluation writes its own on purpose).
  - `applied` refuses exactly what play refuses on the schedule (unknown pendulum, bad slot, locked pendulum), so the
    puzzle's moves and play agree (R03-G09-01 convergence T-023).
  - `PuzzleValidator` saturates its path and solved-state counts at 2 (R03-G13-01), and its explored count is the
    states within maxLength (R03-G14-01 U1): tests count shortest sequences and synced schedules themselves and read
    explored from the first run.
  - Long `describe` and `#expect` expressions are split into small typed constants (R03-G13-01 and R03-G18-01:
    type-check timeouts).
  - Colour-word checks compare whole words (R03-G18-01: "anchored" contains "red").
  - Malformed schedules never trap (R03-G17-01 convergence T-024): the run's functions are tested on short, long and
    out-of-range schedules.
  - Narrow-level tests assert what the level fixes, not a count they assume (R03-G10-01 host-core).
  - The fixture file's signatures in the contract are binding for agents C and D (R03-G14-01).
  - Simulator package tests need Developer Tools access on this Mac; while the owner step of 2026-12-22
    (docs/release/owner-devtools-blocked-2026-12-22.md) is open they are held: check `DevToolsSecurity -status` first
    and never start a run that can only time out.
  - A planned count copied from the model may be off by one (R03-G11-01): the tests compute counts by brute force and
    compare, and any difference is traced and noted, never pinned blindly.
  - The first host run may fail only on "RECORD" pins; the printed values are compared with the Python predictions
    before any pin is written (R03-G17-01 and R03-G18-01: every prediction matched the first run).
- **No device or owner tasks** in this feature ([device] and [owner] items: none).

## Phase 1: Setup

- [X] T-R03G1901-001 Baseline: record the last VisualCore host-full run (`R03-G18-01.baseline-host`, exit 0) against
  the last change of `Packages/VisualCore` with `git log` (the R03-G18-01 lift, 6c5ad1dfe); no baseline rerun on an
  unchanged source tree. — Verified 2026-12-23: last VisualCore host-full run R03-G18-01.baseline-host exit 0 (finished 2026-12-23T03:47Z) is later than the last Packages/VisualCore change 6c5ad1dfe; no rerun on the unchanged tree
- [X] T-R03G1901-002 (lead) Edit `Packages/ExperiencesRound03/Package.swift`: add the library product
  `PendulumTimeglassCore`, the target `PendulumTimeglassCore` (path `PendulumTimeglass/Core`, depending on
  VisualCoreMath and VisualCoreSimulation) and the test target `PendulumTimeglassCoreTests` (path
  `PendulumTimeglass/CoreTests`), with an "R03-G19-01" comment. Proven by `host-core`. — Verified 2026-12-23: R03-G19-01.host-core-r3 exit 0, 65 tests in 5 suites; 17 pins equal the Python predictions after two agreeing runs (host-core, host-core-r2)

## Phase 2: Foundational — the shared shuttle and contact (blocks every story)

- [X] T-R03G1901-003 [P] Write tests first in `Packages/VisualCore/Tests/VisualCoreMathTests/ShuttleStepTests.swift`
  and `BodyContactTests.swift` (agent A, Swift Testing):
  - `ShuttleStep.init?` accepts every (A, o, d) with A in 1 … 6, |o| ≤ A, d ±1, inward at the ends, and refuses
    A ≤ 0, |o| > A, d ∉ {−1, +1}, (A, +A, +1) and (A, −A, −1); for every accepted start, 8A steps equal a triangle
    wave computed in the test (period 4A, never leaving −A … +A, reversing exactly at ±A); (Int.max, Int.max, −1)
    steps without overflow;
  - `BodyContact.first`: no contact for distinct positions; a shared position (first, second, false); a swap
    (true) only with `previous` of the same count; pair order (0, 1) before (0, 2) before (1, 2); at one pair the
    shared test before the swap; `previous` of another count ignored; an empty or one-body list gives nil; 1,000
    position pairs from the linear congruential sequence (seed 1) agree with a plain scan written in the test. — Verified 2026-12-23: R03-G19-01.host-math exit 0, 14 tests in ShuttleStepTests and BodyContactTests
- [X] T-R03G1901-004 Write `Packages/VisualCore/Sources/VisualCoreMath/ShuttleStep.swift` and `BodyContact.swift`
  (agent A) following the contract, with `///` docs giving range, cost and determinism; integers only; no import
  beyond the module. Check first that the names are unused in VisualCore. Evidence: `--name host-math -- swift test
  --package-path Packages/VisualCore --filter 'ShuttleStepTests|BodyContactTests'`. — Verified 2026-12-23: R03-G19-01.host-math exit 0; names unused before (grep)
- [X] T-R03G1901-005 (lead) Update the API baseline (`python3 scripts/check_public_api.py --update`, then `--name api
  -- python3 scripts/check_public_api.py`; the diff names only `ShuttleStep` and `BodyContact`) and add their rows and
  a sentence to `Packages/VisualCore/README.md`. — Verified 2026-12-23: R03-G19-01.api exit 0, baseline diff only ShuttleStep and BodyContact lines; VisualCore README row and section

## Phase 3: User Story 1 — an exact, versioned timeglass (P1) 🎯

- [X] T-R03G1901-006 [P] [US1] Write
  `Packages/ExperiencesRound03/PendulumTimeglass/CoreTests/PendulumTimeglassTestFixtures.swift` (agent B): the ten
  fixed levels of data-model.md §Fixed levels exactly (`enum TimeglassFixtures`, each
  `static func <name>() throws(PendulumTimeglassError) -> PendulumTimeglassLevel`; `r03-g19-cx-swap` and
  `r03-g19-cx-repeat` with `certifiedImpossible: true`; `r03-g19-locked` with start holds [[1], [], []] and locked
  [1]); the linear congruential sequence (seed 1); an independent plain evaluation (offsets stepped with literal
  end reversal, slot by `t % loop`, pairwise position and swap comparison; not `ShuttleStep`, `BodyContact`,
  `RingTurns` or the kernel) of positions, contacts and the judgement; an enumeration of every schedule written in the
  test; and `checkPin(_:_:_:)` that records an Issue while a pin is "RECORD". — Verified 2026-12-23: R03-G19-01.host-core-r3 exit 0, 65 tests in 5 suites; 17 pins equal the Python predictions after two agreeing runs (host-core, host-core-r2)
- [X] T-R03G1901-007 [P] [US1] Write tests first in
  `Packages/ExperiencesRound03/PendulumTimeglass/CoreTests/PendulumTimeglassLevelTests.swift` (agent B):
  - the 10 fixed levels round-trip byte for byte (`CanonicalJSON`) and decode only canonical bytes (`encoding`
    otherwise); their fingerprints equal pinned constants ("RECORD" until two host runs agree);
  - at least 17 refusals, one or more per `r3-g19.*` code of data-model.md: version 2 (`version`); an id that is not a
    slug or longer than 32 (`id`); width 1 and 25 (`width`); no pendulum, five pendulums, lists of unequal length
    (`pendulums`); amplitude 0 and 5 (`amplitudes`); a track leaving the line on either side (`tracks`); offset A + 1
    (`offsets`); direction 0, and +1 at offset +A (`directions`); two marks on one position, a mark off its own track
    (`marks`); loop 1 and 9 (`loop`); a hold list count other than the loop, an unsorted list, pendulum 3 in a
    three-pendulum level (`holds`); locked unsorted, out of range, every pendulum locked (`locked`); horizon 0 and 121
    (`horizon`); a window with one entry, first after last, last after the horizon (`window`); budget 0 and 41
    (`budget`); two bobs on one position at tick 0 (`startContact`); the fixture with its solution as start holds
    (`startSolved`);
  - the validation order of data-model.md (a level with two faults reports the earlier);
  - `pendulumCount`, `freePendulums` ([0, 1, 2] for the fixture, [0, 2] for `r03-g19-locked`), `startSchedule` and
    `startShuttle` (nil outside the pendulums). — Verified 2026-12-23: R03-G19-01.host-core-r3 exit 0, 65 tests in 5 suites; 17 pins equal the Python predictions after two agreeing runs (host-core, host-core-r2)
- [X] T-R03G1901-008 [US1] Write `Packages/ExperiencesRound03/PendulumTimeglass/Core/PendulumTimeglassLevel.swift`
  (agent B) following the contract and the data model ("width 2 … 24; 1 … 4 pendulums, the five lists of equal
  length; amplitude 1 … 4; pivot − A ≥ 0 and pivot + A ≤ width − 1; offset −A … +A; direction ±1, inward at an end;
  marks distinct, |mark − pivot| ≤ A; loop 2 … 8; startHolds exactly loop lists, sorted, distinct, indices
  0 ..< n; locked sorted, distinct, at most n − 1; horizon 1 … 120; window two entries, 0 ≤ first ≤ last ≤ horizon;
  budget 1 … 40; no start contact; the start not synced"), validating in that order, encoding with `CanonicalJSON`,
  the id with `CurriculumText.isSlug(id, maxLength: 32)`, `PendulumTimeglassError` conforming to `ReasonCodedError`
  (exposing `reasonCode`), the fingerprint as `StableHash.sha256Hex(Array(canonicalData()))`. Evidence: `--name
  host-core -- swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassCoreTests`. — Verified 2026-12-23: R03-G19-01.host-core-r3 exit 0, 65 tests in 5 suites; 17 pins equal the Python predictions after two agreeing runs (host-core, host-core-r2)

## Phase 4: User Story 3 — exact win predicate (P1)

- [X] T-R03G1901-009 [P] [US3] Write tests first in
  `Packages/ExperiencesRound03/PendulumTimeglass/CoreTests/PendulumTimeglassRunTests.swift` (agent B):
  - **Pendulum ids:** `pendulumID` / `pendulum(id:)` round-trip every pendulum of 3 levels; `p0` … `p2` accepted on
    the fixture; `p3`, `p01`, `p-1`, `p+1`, `P1`, `p`, `s1` refused.
  - **Runs:** on every schedule of the fixture and the three counterexamples, and on 200 schedules of `r03-g19-wide`
    from the linear congruential sequence (seed 1), `positions`, every tick's held flags and contact, and the judgement
    equal the independent evaluation; the fixture's start run equals the model's (tick 6: 5, 5, 10; implement
    amendment: 5, 4, 8 is the solution's tick 6).
  - **Judgements:** at least 8 fixed schedules, each equal to the independent evaluation: `synced(11)` (the fixture's
    solution, positions 8, 4, 10 at tick 11, with the swap of bobs 0 and 1 between ticks 13 and 14 after it); a
    shared-position contact (the fixture's start, `contact(6, 0, 1)`); a swap contact (counterexample 1's start,
    `contact(3, 0, 1)`, positions 1, 2 then 2, 1); `unsynced` (counterexample 2's start); `impossible` on a certified
    level while `physicalJudge` runs; a full freeze (every pendulum held in every slot repeats the start positions);
    `canonicalText` `synced:11`, `contact:6:0,1`, `unsynced`, `impossible`.
  - **Constraint form:** `domainSizes` is twelve 2s for the fixture, four, two and four 2s for the counterexamples;
    for every full assignment of the fixture and the counterexamples `firstViolation` is nil exactly when the schedule
    is synced, and equals a brute-force check of the decided pendulums written in the test on every prefix; no prefix
    of a solution is refuted; `violates(_:prefix:constraint:)` is true for every violated constraint;
    `schedule(values:)` refuses out-of-domain values.
  - **Moves:** `moves` at the fixture's start is the 12 toggles (p0 s0 … s3, p1 s0 … s3, p2 s0 … s3) in that order;
    on `r03-g19-locked` it omits pendulum 1; `applied` is nil for pendulum 3, slot 4 and slot −1 and for a locked
    pendulum, and toggles a hold on and off (sorted lists).
  - **Malformed schedules:** `positions`, `readout`, `judge`, `readoutHash` and `describe` do not trap on a schedule
    with no slots, with nine slots, or with pendulum −1 or 7 in a slot; a short schedule reads its missing slots as
    empty.
  - **Hashes:** `readoutHash` of the fixture's start and solution and `judgementDigest` of the fixture (4,096
    schedules), `r03-g19-cx-swap` and `r03-g19-cx-after` (16 each) are pinned by the "RECORD" rule;
    `judgementDigest` of `r03-g19-quad` (2¹⁶ schedules) and `r03-g19-wide` (2²⁴) is nil.
  - **Texts:** `describe(pendulum:)` and `describe(tick:)` name positions, marks, holds and contacts with numbers,
    never a colour word alone (whole-word comparison); "" for an index outside. — Verified 2026-12-23: R03-G19-01.host-core-r3 exit 0, 65 tests in 5 suites; 17 pins equal the Python predictions after two agreeing runs (host-core, host-core-r2)
- [X] T-R03G1901-010 [US3] Write `Packages/ExperiencesRound03/PendulumTimeglass/Core/PendulumTimeglassRun.swift`
  (agent B) using `ShuttleStep`, `BodyContact`, `RingTurns.wrapped`, `ReachableDigest` and `StableHash`. Evidence:
  `--name host-core-r2`. — Verified 2026-12-23: R03-G19-01.host-core-r3 exit 0, 65 tests in 5 suites; 17 pins equal the Python predictions after two agreeing runs (host-core, host-core-r2)

## Phase 5: User Stories 2 and 4 — normalized actions, failure, undo and restart (P1, P2)

- [X] T-R03G1901-011 [P] [US2] [US4] Write tests first in
  `Packages/ExperiencesRound03/PendulumTimeglass/CoreTests/PendulumTimeglassPlayTests.swift` (agent C):
  - **Fixed script** of at least 40 actions on the fixture and `r03-g19-locked`: exact schedules and rejections;
    every rejection leaves the fingerprint unchanged and carries its reason and the cue of spec §Replay, invalid
    actions, in the spec's check order. Rejections covered: `unknownPendulum` (`p3`, `p01`, `x`), `badSlot` (4 and
    −1), `lockedPendulum` (`p1` on `r03-g19-locked`), `budgetExhausted`, `levelEnded` (toggle, undo and commit after
    `solved` and after `impossible`), `staleTick`, `nothingToUndo`, `nothingToRedo`. The SHA-256 of the script's
    fingerprints, each followed by LF, is pinned ("RECORD" rule; FR-R03G1901-011 replay).
  - **Acceptance scenarios** US2 and US4 exactly as written (`p2` in slot 2 gives one edit and `contact:6:0,1`;
    toggling it again removes the hold with a second edit; the refusals of US2 scenario 2; budget 6 spent refuses
    toggles while undo works).
  - **Commit outcomes:** solved after the 3-edit witness (`p2` slot 2, `p1` slot 3, `p2` slot 3); a failed commit that
    leaves play open with schedule, edits and history unchanged; a commit with the budget spent; a repeated commit with
    the same judgement; `impossible` on a `certifiedImpossible` level; a toggle costs 1 edit, the other actions none.
  - **Undo, redo and restart:** at least 10 cases restore exact fingerprints, including an undone restart, a restart
    at the start, and redo cleared by a new action and by a restart; the same accepted actions on different ticks give
    the same fingerprints. — Verified 2026-12-23: R03-G19-01.host-core-r3 exit 0, 65 tests in 5 suites; 17 pins equal the Python predictions after two agreeing runs (host-core, host-core-r2)
- [X] T-R03G1901-012 [US2] [US4] Write
  `Packages/ExperiencesRound03/PendulumTimeglass/Core/PendulumTimeglassPlay.swift` (agent C) following the contract's
  action rules and the check order of spec §Replay, invalid actions; undo and redo through `SnapshotHistory`; the
  fingerprint through `CanonicalJSON.fingerprint`, excluding the last tick. Evidence: `--name host-core-r3`. — Verified 2026-12-23: R03-G19-01.host-core-r3 exit 0, 65 tests in 5 suites; 17 pins equal the Python predictions after two agreeing runs (host-core, host-core-r2)

## Phase 6: User Story 5 — puzzle contract (P2)

- [X] T-R03G1901-013 [P] [US5] Write tests first in
  `Packages/ExperiencesRound03/PendulumTimeglass/CoreTests/PendulumTimeglassPuzzleTests.swift` (agent C):
  - moves in fixed order: `PendulumTimeglassRun.moves(level, schedule)`;
  - `apply` returns nil exactly where play refuses the toggle;
  - `isSolved` equals "`physicalJudge` is synced" on every schedule of the fixture;
  - `PuzzleValidator.certify` of a `PuzzleLevel` with uniqueness `.goal`, `FairnessBudget(maxLength: 6)` and the
    witness (p2 slot 2, p1 slot 3, p2 slot 3) gives `valid`, shortest 3 and one solved state on `r03-g19-fx-small`
    (SC-R03G1901-006); explored is read from the first run and compared with the model's 2,510 schedules within 6
    edits (research S5; a difference is traced, not pinned blindly); the reported path count is 2 (saturated) and the
    test counts the 6 shortest sequences itself. — Verified 2026-12-23: R03-G19-01.host-core-r3 exit 0, 65 tests in 5 suites; 17 pins equal the Python predictions after two agreeing runs (host-core, host-core-r2)
- [X] T-R03G1901-014 [US5] Write `Packages/ExperiencesRound03/PendulumTimeglass/Core/PendulumTimeglassPuzzle.swift`
  (agent C) with rulesID `r03-g19-pendulum-timeglass`, State `TimeglassSchedule` and Move `TimeglassToggle`.
  Evidence: `--name host-core-r4`. — Verified 2026-12-23: R03-G19-01.host-core-r3 exit 0, 65 tests in 5 suites; 17 pins equal the Python predictions after two agreeing runs (host-core, host-core-r2)
- [X] T-R03G1901-015 [P] [US3] [US5] Write
  `Packages/ExperiencesRound03/PendulumTimeglass/CoreTests/PendulumTimeglassCounterexampleTests.swift` (agent D):
  - `r03-g19-fx-small`: the start is `contact(6, 0, 1)` with 12 moves; 4,096 reachable schedules; exactly one synced
    (`-|-|2|1,2`, `synced(11)`); 3,775 contacts and 320 unsynced; fewest edits 3 with exactly 6 shortest sequences;
    the farthest schedule 12 edits away; 2,510 within 6 edits; a `ProductSearch` with the constraint form finds the
    one solution (its work counts are read from the first run); a judgement that counts contacts over the whole
    horizon, written in the test, synchronizes none;
  - counterexample 1 (`r03-g19-cx-swap`): 16 schedules, none synced (13 contacts, 3 unsynced); the start reports
    `contact(3, 0, 1)` as a swap; an exhaustive `ProductSearch` finishes with 0 solutions and `RefutationChecker`
    accepts the refutation (SC-R03G1901-007); commit with `certifiedImpossible` reports `impossible`; a judgement
    without swaps, written in the test, synchronizes 2 (holds {0, 1} in slot 1 only: `synced(5)`; in slot 0 only:
    `synced(6)`);
  - counterexample 2 (`r03-g19-cx-repeat`): 4 schedules, none synced; the start reports `unsynced` with the bob at 0
    at tick 5; a first-pass-only hold rule, written in the test, synchronizes 2;
  - counterexample 3 (`r03-g19-cx-after`): the start reports `unsynced`; exactly one of 16 schedules synced (`p1` in
    slot 0 and `p0` in slot 1, `synced(3)`, 2 edits away by 2 sequences; 8 contacts, 7 unsynced); its run has a
    contact after tick 3; the whole-horizon judgement synchronizes none. — Verified 2026-12-23: R03-G19-01.host-core-r3 exit 0, 65 tests in 5 suites; 17 pins equal the Python predictions after two agreeing runs (host-core, host-core-r2)

## Phase 7: Platforms, CI, regression and close

- [X] T-R03G1901-016 Record the pinned fingerprints, readout hashes, judgement digests and replay chain after two
  agreeing host runs, each equal to the Python prediction. Then, once `DevToolsSecurity -status` reports Developer
  mode enabled, run the simulator checks, iOS 27.2 first, then iOS 26.5:
  - `--name core-27` and `--name core-26`: `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
    --scheme ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing
    PendulumTimeglassCoreTests`;
  - `--name math-27` and `--name math-26`: `--package Packages/VisualCore --scheme VisualCore-Package --only-testing
    VisualCoreMathTests/ShuttleStepTests --only-testing VisualCoreMathTests/BodyContactTests`. — Verified 2026-12-24: pins agree in two host runs (host-core-r3 exit 0, no RECORD left); simulator checks core-26, core-27, math-26, math-27 exit 0 after the owner enabled Developer Tools
- [X] T-R03G1901-017 (lead) Add `PendulumTimeglass` to round-three group c (the filter in ci.yml ending in
  `|PhotonOrchard|WavefrontWeaver`) of the "ExperiencesRound03 host tests" matrix (research S8) and run the covering
  command locally: `--name ci-mirror -- swift test --package-path Packages/ExperiencesRound03 --filter` with that
  filter plus `|PendulumTimeglass` (split by suite if it would pass 540 s). — Verified 2026-12-23: R03-G19-01.ci-mirror exit 0, group c filter plus PendulumTimeglass, every suite green
- [X] T-R03G1901-018 (lead) Documented-API check: `--name documented-api -- python3 scripts/check_documented_api.py
  --sources Packages/ExperiencesRound03/PendulumTimeglass`. The shared types' own `///` docs are proven by `api`. — Verified 2026-12-23: R03-G19-01.documented-api exit 0
- [X] T-R03G1901-019 Run the VisualCore host tests once on the changed sources (`--name baseline-host -- swift test
  --package-path Packages/VisualCore`) and the reference regression in two chunks (`--name reference-1`, `--name
  reference-2`; reference-2 is a simulator run and waits on the owner step like T-016). — Verified 2026-12-24: baseline-host, reference-1, reference-2 exit 0 (reference-2 after the owner enabled Developer Tools)
- [X] T-R03G1901-020 Docs: update `docs/automatedtesting.md` (the new target, the shared types and their commands)
  and the README (the R03-G19 row, the package rows). Then `--name docs -- python3 scripts/validate_docs.py`. — Verified 2026-12-23: README R03-G19 row and package row, docs/automatedtesting.md entry; R03-G19-01.docs exit 0
- [X] T-R03G1901-021 Run the script tests on their own in three parts (`--name script-tests-a`, `-b`, `-c` --
  `python3 scripts/test_scripts.py -k '__main__.[A-L]*'`, `'__main__.[M-Z]*'`, `'tool_tests_*'`). — Verified 2026-12-23: R03-G19-01.script-tests-a, -b, -c exit 0
- [X] T-R03G1901-022 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then
  `build_catalog.py --check` last (`--name catalog`), seal and record the gate (or block it on the owner step while
  T-016 and reference-2 wait). — Verified 2026-12-24: converge audit traced every FR/SC and acceptance scenario to source and to tests that passed in core-27 and core-26 (65 tests each; math ShuttleStep/BodyContact passed); nothing appended; catalog-held exit 0 last

## Analyze amendments (2026-12-23)

- I1: SC-R03G1901-002 raised from 15 to 17 invalid cases (one per code of data-model.md), matching T-007.
- I2: FR-R03G1901-003 names both start-run refusals (`startContact`, `startSolved`).
- I3: `TimeglassSchedule.isHeld` takes `loop:` (the level's loop), so a schedule with missing slots reads them as
  empty exactly as the run does (contract §Malformed schedules).
- Signatures checked against committed code: `RingTurns.wrapped(_:count:)`, `PuzzleRules`, `FairnessBudget(minLength:
  maxLength:maxBranching: 64 …)` (fixture branching 12, `wide` 24), `ReachableDigest` (nil only above `limit`),
  `SnapshotHistory`, `CanonicalJSON.fingerprint`, `CurriculumText.isSlug(_:maxLength:)`, `ReasonCodedError`.
- Stale assumptions to verify before execution: the owner's Developer Tools step still open
  (`DevToolsSecurity -status`); the ci.yml group c filter still ending `|WavefrontWeaver`; `ShuttleStep` and
  `BodyContact` still unused names.

## Dependencies and parallel work

- Phase 1 → Phase 2 (agent A's lifts) → Phases 3 … 6; T-016 … T-022 after every source task.
- In parallel: agent A's four files; agent B's fixtures, level and run files; agent C's play and puzzle files;
  agent D's counterexample file. B, C and D code against the contract and A's signatures, so all four draft at once
  in the scratchpad copy; the lead installs A first, then B, C and D, and runs host-math, then host-core.
- Story order: US1 (level) → US3 (run) → US2/US4 (play) → US5 (puzzle); each story's tests are written before its
  source file.

## Implementation strategy

MVP is US1 plus the shared lifts (a level that loads, round-trips and refuses bad data). Each later phase adds one
file pair with its tests; pins are recorded only after two agreeing host runs; the gate is blocked, not failed, while
the simulator checks wait on the owner's Developer Tools step.
