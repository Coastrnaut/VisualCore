# Tasks: R03-G15-01 — Interference Orchard: domain rules and normalized action contract

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/interference-orchard-core.md](contracts/interference-orchard-core.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G15-01 --name <check> -- <command>`, with
  relative paths only and a new name for each run.
- **Commits:** commit after each task with explicit paths and no trailers; push after `prepush_scan.py` passes.
- **Order:** write the tests before the code they prove. Nothing is installed in the working tree while an evidence
  chain runs; agents draft in a scratchpad copy.
- **Ownership (one writer per file, plan §Parallel work and ownership):**
  - Agent A: `CyclicProfile+WeightedSum.swift`, `GridPoint+Distance.swift`, `CyclicProfileWeightedSumTests.swift` and
    `GridPointDistanceTests.swift`.
  - Agent B: the Level and Field files, `InterferenceOrchardTestFixtures.swift` and the level and field tests.
  - Agent C: the Play and Puzzle files and their tests, against the contract.
  - Agent D: `InterferenceOrchardCounterexampleTests.swift` (fixture, counterexamples, search, digests).
  - The lead: Package.swift, ci.yml, the API baseline, the READMEs, the documents, installation, every run, every
    pin, every tick and every commit.
- **Fixtures:** fixed levels written in Swift in `InterferenceOrchardTestFixtures.swift`; no random source (the
  catalogue's seeds are first used by the level compiler of R03-G15-03; the pseudo-random sets below come from a
  linear congruential sequence written in the test, seed 1). Pins stay "RECORD" until two host runs agree, each pin is
  first predicted by the Python model of research S6, and the pin check records an Issue while a pin is "RECORD", so a
  placeholder can never pass. Fixture functions throw the typed `InterferenceOrchardError` and tests call them with
  `try`; `checkPin(_ label:, _ actual:, _ pinned:)` names the pin it checks.
- **Lessons of R03-G10-01 … R03-G14-01 carried up front:**
  - `ProductSearch.run` counts a full prefix with no violation as a solution, so a full setting must report the
    judgement's failure as constraint 0, 1 or 2 and nil only when it solves.
  - Intensities come only from `CyclicProfile.weightedSum` over `CyclicProfile.cosineTable(steps: 24, scale: 16)` with
    distances from `GridPoint.manhattanDistance`, phase steps from `RingTurns.stepped`; no local table, modulo 24 or
    distance loop in the kernel (the tests' independent evaluation writes its own on purpose).
  - `turned` refuses exactly what play refuses on the setting (unknown or pinned emitter, a direction other than ±1, a
    power stop), so the puzzle's moves and play agree (R03-G09-01 convergence T-023).
  - `PuzzleValidator` saturates its path and solved-state counts at 2 (R03-G13-01), and its explored count is the
    settings within maxLength (R03-G14-01 U1): tests count shortest sequences and solving settings themselves and read
    explored from the first run.
  - Long `describe` expressions are split into small statements (R03-G13-01: a type-check timeout).
  - Narrow-level tests assert what the level fixes, not a count they assume (R03-G10-01 host-core).
  - Agents may assume different fixture APIs (R03-G14-01): the fixture file's signatures in the contract below are
    binding for agents C and D.
  - The contract is kept to the shipped names; the documented-API check runs on the game directory.
  - Simulator package tests need Developer Tools access on this Mac; while the owner step of 2026-12-22
    (docs/release/owner-devtools-blocked-2026-12-22.md) is open they are held: check `DevToolsSecurity -status` first
    and never start a run that can only time out.
  - A planned count copied from the model may be off by one (R03-G11-01): the tests compute counts by brute force and
    compare, and any difference is traced and noted, never pinned blindly.
  - The first host run may fail only on "RECORD" pins; the printed values are compared with the Python predictions
    before any pin is written.
- **No device or owner tasks** in this feature ([device] and [owner] items: none).

## Phase 1: Setup

- [X] T-R03G1501-001 Baseline: record the last VisualCore host-full run (`R03-G14-01.baseline-host`, exit 0, started
  00:12:20 UTC on 2026-12-23) against the last change of `Packages/VisualCore` with `git log` (58c6c2c0a, 00:12:16 UTC,
  before that run); no baseline rerun on an unchanged source tree. — Verified 2026-12-23: Packages/VisualCore last changed at 58c6c2c0a (00:12:16 UTC) before R03-G14-01.baseline-host exit 0 (started 00:12:20 UTC) ran on its unchanged sources; no baseline rerun
- [X] T-R03G1501-002 (lead) Edit `Packages/ExperiencesRound03/Package.swift`: add the library product
  `InterferenceOrchardCore`, the target `InterferenceOrchardCore` (path `InterferenceOrchard/Core`, depending on
  VisualCoreMath and VisualCoreSimulation) and the test target `InterferenceOrchardCoreTests` (path
  `InterferenceOrchard/CoreTests`), with an "R03-G15-01" comment. Proven by `host-core`. — Verified 2026-12-23: InterferenceOrchardCore and InterferenceOrchardCoreTests build and run in R03-G15-01.host-core-pinned exit 0

## Phase 2: Foundational — the shared weighted sum and Manhattan distance (blocks every story)

- [X] T-R03G1501-003 [P] Write tests first in
  `Packages/VisualCore/Tests/VisualCoreMathTests/CyclicProfileWeightedSumTests.swift` (agent A, Swift Testing):
  `CyclicProfile.weightedSum(table:weights:indices:)` equals a plain loop written in the test (its own
  `((i % n) + n) % n`, not `RingTurns`) for the 24-step scale-16 table at the fixture's start (spot 0: weights 1, 3, 2,
  indices 2 · 5 + 6, 2 · 7 + 8, 2 · 3 + 16 = 16, 22, 22 give 62), for negative indices and indices beyond n, and for 200
  term lists of 0 … 4 terms from the linear congruential sequence (seed 1) over tables of 1 … 48 entries; no terms give
  0; an empty table, lists of unequal length and an `Int.max` weight times 2 (overflow) give nil; the result equals
  `CyclicProfile.harmonicSum`'s sample x when the indices are fᵢ · x + oᵢ (the two shared functions agree). — Verified 2026-12-23: R03-G15-01.host-math exit 0 (CyclicProfileWeightedSumTests and GridPointDistanceTests)
- [X] T-R03G1501-004 [P] Write tests first in
  `Packages/VisualCore/Tests/VisualCoreMathTests/GridPointDistanceTests.swift` (agent A): `manhattanDistance(to:)`
  equals |Δx| + |Δy| + |Δz| computed in the test for fixed points (the fixture's 12 emitter-spot pairs: 5, 7, 3; 3, 5,
  3; 6, 2, 6; 2, 4, 4) and 300 pairs from the linear congruential sequence (seed 1) in −10⁶ … 10⁶; it is symmetric,
  0 exactly for equal points and obeys the triangle inequality on those pairs; points `Int.min` and `Int.max` apart on
  one axis give nil. — Verified 2026-12-23: R03-G15-01.host-math exit 0 (CyclicProfileWeightedSumTests and GridPointDistanceTests)
- [X] T-R03G1501-005 Write `Packages/VisualCore/Sources/VisualCoreMath/CyclicProfile+WeightedSum.swift` and
  `GridPoint+Distance.swift` (agent A) following the contract, every declaration with `///` docs giving range, cost
  and determinism; integers only; overflow through `multipliedReportingOverflow`, `addingReportingOverflow` and
  `subtractingReportingOverflow`; indices through `RingTurns.wrapped`; no import beyond the module. Check first that
  the names `weightedSum` and `manhattanDistance` are unused in VisualCore. Evidence: `--name host-math -- swift test
  --package-path Packages/VisualCore --filter 'CyclicProfileWeightedSumTests|GridPointDistanceTests'`. — Verified 2026-12-23: R03-G15-01.host-math exit 0 (CyclicProfileWeightedSumTests and GridPointDistanceTests)
- [X] T-R03G1501-006 (lead) Update the API baseline (`python3 scripts/check_public_api.py --update`, then `--name api
  -- python3 scripts/check_public_api.py`; the diff names only `weightedSum` and `manhattanDistance`) and add their
  rows and a paragraph to `Packages/VisualCore/README.md`. — Verified 2026-12-23: baseline +2 lines (weightedSum, manhattanDistance) only; R03-G15-01.api exit 0; VisualCore README row and paragraph added

## Phase 3: User Story 1 — an exact, versioned orchard (P1) 🎯

- [X] T-R03G1501-007 [P] [US1] Write
  `Packages/ExperiencesRound03/InterferenceOrchard/CoreTests/InterferenceOrchardTestFixtures.swift` (agent B): 10
  fixed levels (`enum OrchardFixtures`, each `static func <name>() throws(InterferenceOrchardError) ->
  InterferenceOrchardLevel`; 1 … 4 emitters; 1 … 3 turnable; 1 … 12 spots; grids from 1 × 1 to 8 × 8; among them
  `r03-g15-fx-small` and the three counterexamples exactly as spec §Certified fixture and §Counterexamples write
  them), the linear congruential sequence (seed 1), an independent plain-loop distance, intensity and judgement (their
  own cosine literal list, absolute values and modulo, not `CyclicProfile`, `GridPoint` or `RingTurns`), every setting
  of a level, and `checkPin(_:_:_:)` that records an Issue while a pin is "RECORD". — Verified 2026-12-23: R03-G15-01.host-core-pinned exit 0 (70 tests in 5 suites, every pin set; the pins equal agent B's Python predictions and the first run R03-G15-01.host-core, explored 1,152 as the model)
- [X] T-R03G1501-008 [P] [US1] Write tests first in
  `Packages/ExperiencesRound03/InterferenceOrchard/CoreTests/InterferenceOrchardLevelTests.swift` (agent B):
  - the 10 fixed levels round-trip byte for byte (`CanonicalJSON`) and decode only canonical bytes (`encoding`
    otherwise); their fingerprints equal pinned constants ("RECORD" until two host runs agree);
  - at least 12 refusals, one or more per `r3-g15.*` code of data-model.md: version 2 (`version`); an id that is not a
    slug or longer than 32 (`id`); width 0 or 9, height 0 or 9 (`grid`); no emitter, five emitters, unequal lists, a
    cell outside the grid or not a pair, two emitters on one cell (`emitters`); power −1 and 4 (`power`); phase −1 and
    12 (`phase`); pinned unsorted, repeated, outside, every emitter pinned, four turnable emitters (`pinned`); no spot,
    13 spots, unequal lists, a cell outside, no growth spot, two spots on one cell, a spot on an emitter (`spots`); wave
    number 0 and 7 (`waveNumber`); threshold 0, T above S, S 193 (`thresholds`); budget 0 and 61 (`budget`); a start
    that already solves (`startSolved`);
  - the validation order of data-model.md (a level with two faults reports the earlier);
  - `turnableEmitters` ([0, 1] for the fixture), `startSetting`, `settingCount` (2,304 for the fixture, 48 for each
    counterexample), `emitterPoint` and `spotPoint` (z 0). — Verified 2026-12-23: R03-G15-01.host-core-pinned exit 0 (70 tests in 5 suites, every pin set; the pins equal agent B's Python predictions and the first run R03-G15-01.host-core, explored 1,152 as the model)
- [X] T-R03G1501-009 [US1] Write
  `Packages/ExperiencesRound03/InterferenceOrchard/Core/InterferenceOrchardLevel.swift` (agent B) following the
  contract and the data model ("width, height each 1 … 8; 1 … 4 emitters, equal lengths, cells distinct pairs inside the
  grid; power 0 … 3; phase 0 … 11; pinned sorted, distinct emitter indices, 1 … 3 emitters not pinned; 1 … 12 spots,
  equal lengths, cells pairs inside the grid, at least one growth spot, spot cells distinct from each other and from
  every emitter; waveNumber 1 … 6; 1 ≤ lightThreshold ≤ scorchCap ≤ 192; budget 1 … 60; the start does not solve"),
  validating in that order, encoding with `CanonicalJSON`, the id with `CurriculumText.isSlug(id, maxLength: 32)`,
  `InterferenceOrchardError` conforming to `ReasonCodedError` (exposing `reasonCode`), the fingerprint as
  `StableHash.sha256Hex(Array(canonicalData()))`. Evidence: `--name host-core -- swift test --package-path
  Packages/ExperiencesRound03 --filter InterferenceOrchardCoreTests`. — Verified 2026-12-23: R03-G15-01.host-core-pinned exit 0 (70 tests in 5 suites, every pin set; the pins equal agent B's Python predictions and the first run R03-G15-01.host-core, explored 1,152 as the model)

## Phase 4: User Story 3 — exact win predicate (P1)

- [X] T-R03G1501-010 [P] [US3] Write tests first in
  `Packages/ExperiencesRound03/InterferenceOrchard/CoreTests/InterferenceOrchardFieldTests.swift` (agent B):
  - **Dial ids:** `dialID` / `control(id:)` round-trip every dial of 3 levels; `a0`, `p3` accepted on a four-emitter
    level; `a00`, `a-1`, `a+1`, `A0`, `a`, `f0`, `p4` on a four-emitter level refused.
  - **Distances, intensities and readouts:** `table` equals the spec's table; the fixture's distances (5, 7, 3; 3, 5,
    3; 6, 2, 6; 2, 4, 4) and start intensities (62, 12, −32, −6); on every setting of 3 small levels and on 200
    settings of the fixture from the linear congruential sequence (seed 1) the intensities and every contribution equal
    the independent evaluation; the readout lists every emitter (cell, power, phase, pinned) and every spot (cell,
    growth, distances, contributions, intensity, state).
  - **Judgements:** at least 8 fixed orchards, each equal to the independent evaluation: solved (the fixture at
    emitter 0 power 2 phase 3, emitter 1 power 2 phase 6: intensities 40, 24, 0, 20, both bounds exact); the fixture's
    start `unripe(scorched: [0], unlit: [1], woken: [])`; a woken dormant spot at exactly T; a growth spot at S + 1
    scorched and not also unlit; an intensity below −S dark; an off emitter whose 12 phases give equal intensities
    (counterexample 3); `impossible` on a certified level while `physicalJudge` reports the field's judgement;
    `canonicalText` `unripe:0:1:`.
  - **Constraint form:** on every full setting of the fixture and the three counterexamples `firstViolation` returns
    nil exactly on solving settings and otherwise the smallest violated constraint (0 scorched, 1 unlit, 2 woken);
    every shorter prefix returns nil; `violates(_:prefix:constraint:)` is true for every violated constraint;
    `variables` are the turnable emitters and `domainSize` 48; `setting(values:)` maps 12 · power + phase and refuses
    48 and −1.
  - **Turns:** `turns` lists, per turnable emitter, power +1, −1, phase +1, −1, leaving out a power turn past 0 or 3
    (the fixture's start: 7 turns, emitter 1 at power 3 has no power +1); `turned` is nil for a pinned emitter, an
    outside control and a stop, and wraps phase 11 → 0 and 0 → 11.
  - **Hashes:** `readoutHash` of a fixed orchard and `judgementDigest` of `r03-g15-fx-small` (2,304 settings) are
    pinned by the "RECORD" rule; the digest is nil above 4,096 settings (a three-turnable level).
  - **Bounds:** the largest orchard the bounds allow (8 × 8, 4 emitters at power 3, 12 spots, wave number 6) never
    reaches the overflow fallback (every intensity equals the independent evaluation). — Verified 2026-12-23: R03-G15-01.host-core-pinned exit 0 (70 tests in 5 suites, every pin set; the pins equal agent B's Python predictions and the first run R03-G15-01.host-core, explored 1,152 as the model)
- [X] T-R03G1501-011 [US3] Write
  `Packages/ExperiencesRound03/InterferenceOrchard/Core/InterferenceOrchardField.swift` (agent B) using
  `CyclicProfile.cosineTable`, `CyclicProfile.weightedSum`, `GridPoint.manhattanDistance`, `RingTurns.stepped`,
  `DialTurn`, `ReachableDigest` and `StableHash`. Evidence: `--name host-core-r2`. — Verified 2026-12-23: R03-G15-01.host-core-pinned exit 0 (70 tests in 5 suites, every pin set; the pins equal agent B's Python predictions and the first run R03-G15-01.host-core, explored 1,152 as the model)

## Phase 5: User Stories 2 and 4 — normalized actions, failure, undo and restart (P1, P2)

- [X] T-R03G1501-012 [P] [US2] [US4] Write tests first in
  `Packages/ExperiencesRound03/InterferenceOrchard/CoreTests/InterferenceOrchardPlayTests.swift` (agent C):
  - **Fixed script** of at least 40 actions on the fixture and a second level: exact states and rejections; every
    rejection leaves the fingerprint unchanged and carries its reason and the cue of spec §Replay, invalid actions, in
    the spec's check order. Rejections covered: `unknownDial` (`a3` on a three-emitter level, `p01`, `x`),
    `badDirection` (0, 2, −2), `pinnedEmitter` (`a2` and `p2` on the fixture), `powerStop` (emitter 1 at power 3
    turned +1, an emitter at power 0 turned −1), `budgetExhausted`, `levelEnded` (turn, undo and commit after `solved`
    and after `impossible`), `staleTick`, `nothingToUndo`, `nothingToRedo`. The SHA-256 of the script's fingerprints,
    each followed by LF, is pinned ("RECORD" rule; FR-R03G1501-011 replay).
  - **Acceptance scenarios** US2 and US4 exactly as written (phase 11 + 1 is 0 and one move; pinned, unknown, stop and
    bad direction refused; budget 8 spent refuses turns while undo works).
  - **Commit outcomes:** solved after the 4-step witness (`a0` +1, `a1` −1, `p1` +1 twice); a failed commit that
    leaves play open with setting, moves and history unchanged; a commit with the budget spent; a repeated commit with
    the same judgement; `impossible` on a `certifiedImpossible` level; a turn that scorches a spot is accepted (judged
    at commit only); an off emitter's phase turn is accepted, costs a move and changes no intensity; a turn costs 1
    move, the other actions none.
  - **Undo, redo and restart:** at least 10 cases restore exact fingerprints, including an undone restart, a restart
    at the start, and redo cleared by a new turn and by a restart; the same accepted actions on different ticks give
    the same fingerprints. — Verified 2026-12-23: R03-G15-01.host-core-pinned exit 0 (70 tests in 5 suites, every pin set; the pins equal agent B's Python predictions and the first run R03-G15-01.host-core, explored 1,152 as the model)
- [X] T-R03G1501-013 [US2] [US4] Write
  `Packages/ExperiencesRound03/InterferenceOrchard/Core/InterferenceOrchardPlay.swift` (agent C) following the
  contract's action rules and the check order of spec §Replay, invalid actions; undo and redo through
  `SnapshotHistory`; the state fingerprint through `CanonicalJSON.fingerprint`, excluding the last tick. Evidence:
  `--name host-core-r3`. — Verified 2026-12-23: R03-G15-01.host-core-pinned exit 0 (70 tests in 5 suites, every pin set; the pins equal agent B's Python predictions and the first run R03-G15-01.host-core, explored 1,152 as the model)

## Phase 6: User Story 5 — puzzle contract (P2)

- [X] T-R03G1501-014 [P] [US5] Write tests first in
  `Packages/ExperiencesRound03/InterferenceOrchard/CoreTests/InterferenceOrchardPuzzleTests.swift` (agent C):
  - moves in fixed order: `turns(level, state)`;
  - `apply` returns nil exactly where play refuses the turn;
  - `isSolved` equals the judgement on every reachable state of the fixture;
  - `PuzzleValidator.certify` of a `PuzzleLevel` with uniqueness `.goal`, `FairnessBudget(maxLength: 8)` and the
    witness (control 0 +1, control 2 −1, control 3 +1 twice) gives `valid`, shortest 4 and one solved setting on
    `r03-g15-fx-small` (SC-R03G1501-006); explored is read from the first run and compared with the model's 1,152
    settings within 8 steps (research S4; a difference is traced, not pinned blindly); the reported path count is 2
    (saturated) and the test counts the 12 shortest sequences itself. — Verified 2026-12-23: R03-G15-01.host-core-pinned exit 0 (70 tests in 5 suites, every pin set; the pins equal agent B's Python predictions and the first run R03-G15-01.host-core, explored 1,152 as the model)
- [X] T-R03G1501-015 [US5] Write
  `Packages/ExperiencesRound03/InterferenceOrchard/Core/InterferenceOrchardPuzzle.swift` (agent C) with rulesID
  `r03-g15-interference-orchard`, State `OrchardSetting` and Move `DialTurn`. Evidence: `--name host-core-r4`. — Verified 2026-12-23: R03-G15-01.host-core-pinned exit 0 (70 tests in 5 suites, every pin set; the pins equal agent B's Python predictions and the first run R03-G15-01.host-core, explored 1,152 as the model)
- [X] T-R03G1501-016 [P] [US3] [US5] Write
  `Packages/ExperiencesRound03/InterferenceOrchard/CoreTests/InterferenceOrchardCounterexampleTests.swift` (agent D):
  - `r03-g15-fx-small`: the start is `unripe(scorched: [0], unlit: [1], woken: [])`; all 2,304 settings reachable;
    exactly one solves (emitter 0 power 2 phase 3, emitter 1 power 2 phase 6); outcome counts solved 1, scorched only
    466, unlit only 318, woken only 178, scorched and unlit 519, scorched and woken 370, unlit and woken 322, all three
    130 (by which of the three lists are non-empty); fewest steps 4 by breadth-first search with
    exactly 12 shortest sequences; the farthest setting 17 steps away; 1,152 settings within 8 steps; a `ProductSearch`
    with the constraint form does 2,353 units of work (1,485 dead ends on constraint 0, 640 on 1, 178 on 2) and finds
    the one solution [27, 30]; a judgement ignoring scorching, written in the test, solves 70 settings and one ignoring
    the travel delay solves none;
  - counterexample 1 (`r03-g15-cx-scorch`): 48 settings, none solves (45 unlit, 3 scorched); an exhaustive
    `ProductSearch` finishes after 49 units with 0 solutions (3 dead ends on constraint 0, 45 on 1) and
    `RefutationChecker` accepts the refutation (SC-R03G1501-007); commit with `certifiedImpossible` reports
    `impossible`; a judgement ignoring scorching, written in the test, solves values 45, 46 and 47, the nearest (47)
    1 step away;
  - counterexample 2 (`r03-g15-cx-delay`): exactly one of 48 settings solves (power 3 phase 9, 5 steps away by one
    sequence, intensities 18 and 24); the search finds one solution [45] (4 dead ends on constraint 0, 43 on 1); a
    judgement without travel delay, written in the test, solves none;
  - counterexample 3 (`r03-g15-cx-off`): the start scorches all three spots (40, 64, 42); exactly the 12 settings at
    power 0 solve (intensities 16, 16, 0), the nearest (value 8) 3 steps away; the search finds twelve solutions
    [0] … [11] (19 dead ends on constraint 0, 17 on 1) and the level is not unique. — Verified 2026-12-23: R03-G15-01.host-core-pinned exit 0 (70 tests in 5 suites, every pin set; the pins equal agent B's Python predictions and the first run R03-G15-01.host-core, explored 1,152 as the model)

## Phase 7: Platforms, CI, regression and close

- [X] T-R03G1501-017 Record the pinned fingerprints, readout hash, judgement digest and replay chain after two
  agreeing host runs, each equal to the Python prediction. Then, once `DevToolsSecurity -status` reports Developer
  mode enabled, run the simulator checks, iOS 27.2 first, then iOS 26.5:
  - `--name core-27` and `--name core-26`: `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
    --scheme ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing
    InterferenceOrchardCoreTests`;
  - `--name math-27` and `--name math-26`: `--package Packages/VisualCore --scheme VisualCore-Package --only-testing
    VisualCoreMathTests/CyclicProfileWeightedSumTests --only-testing VisualCoreMathTests/GridPointDistanceTests`. — Verified 2026-12-24: pins agree in two host runs (host-core-pinned, host-core-r2 exit 0, no RECORD left); simulator checks core-26, core-27, math-26, math-27 exit 0 after the owner enabled Developer Tools
- [X] T-R03G1501-018 (lead) Add `InterferenceOrchard` to round-three group c
  (`PhasePrism|PolarWaveglass|StandingWaveGarden|SinewaveSculptor|NeonMosaicRoute|SpectrumGarden|SurfaceSonata`,
  ci.yml line 303) of the "ExperiencesRound03 host tests" matrix (research S7) and run the covering command locally:
  `--name ci-mirror -- swift test --package-path Packages/ExperiencesRound03 --filter` with that filter plus
  `|InterferenceOrchard` (split by suite if it would pass 540 s). — Verified 2026-12-23: ci.yml group c gains |InterferenceOrchard; R03-G15-01.ci-mirror exit 0 (the group-c filter locally, 237 s)
- [X] T-R03G1501-019 (lead) Documented-API check: `--name documented-api -- python3 scripts/check_documented_api.py
  --sources Packages/ExperiencesRound03/InterferenceOrchard`. The shared pieces' own `///` docs are proven by `api`. — Verified 2026-12-23: R03-G15-01.documented-api exit 0
- [X] T-R03G1501-020 Run the VisualCore host tests once on the changed sources (`--name baseline-host -- swift test
  --package-path Packages/VisualCore`) and the reference regression in two chunks (`--name reference-1`, `--name
  reference-2`; reference-2 is a simulator run and waits on the owner step like T-017). — Verified 2026-12-24: baseline-host, reference-1, reference-2 exit 0 (reference-2 after the owner enabled Developer Tools)
- [X] T-R03G1501-021 Docs: update `docs/automatedtesting.md` (the new target, the shared pieces and their commands)
  and the README (the R03-G15 row, the package rows). Then `--name docs -- python3 scripts/validate_docs.py`. — Verified 2026-12-23: README row R03-G15 and package row, docs/automatedtesting.md entry and date; R03-G15-01.docs exit 0
- [X] T-R03G1501-022 Run the script tests on their own in three parts (`--name script-tests-a`, `-b`, `-c` --
  `python3 scripts/test_scripts.py -k '__main__.[A-L]*'`, `'__main__.[M-Z]*'`, `'tool_tests_*'`). — Verified 2026-12-23: R03-G15-01.script-tests-a (557), -b (508), -c (325) exit 0
- [X] T-R03G1501-023 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then
  `build_catalog.py --check` last (`--name catalog`), seal and record the gate. — Verified 2026-12-24: converge audit traced every FR/SC and acceptance scenario to source and to tests that passed in core-27 and core-26 (70 tests each; math 9); nothing appended; catalog-held exit 0 last

## Analyze amendments (2026-12-22)

- I1 (MEDIUM): two emitters on one cell were caught only by the later `spots` check. Emitter cells are now distinct
  under `emitters`; spot cells distinct from each other and from every emitter under `spots` (data-model, plan,
  T-008, T-009).
- U1 (LOW): the contract states that a readout cell is `GridPoint(x:y:z: 0)` of the stored pair.
- Checked against committed source: `DialTurn.init?(control:direction:)`, `ProductSearch.run(domainSizes:budget:
  keepLimit:…)`, `RefutationChecker.verify`, `FairnessBudget(minLength:maxLength:maxBranching:…)` (maxNodes
  1,000,000), `CanonicalJSON.data` / `fingerprint`, `GridPoint(x:y:z:)`; the names `weightedSum` and
  `manhattanDistance` are unused.
- Stale assumptions to verify before implement: `CanonicalJSON` bytes for nested integer arrays match the model's
  prediction; `PuzzleValidator`'s explored count at maxLength 8; ci.yml group c filter at line 303;
  `DevToolsSecurity -status` (simulator runs held while disabled).

## Dependencies and parallel work

- T-001 first. T-003 and T-004 (agent A) run in parallel; T-005 then T-006.
- T-007, T-008, T-010 (agent B), T-012, T-014 (agent C) and T-016 (agent D) are written in parallel against the
  contract; T-009 and T-011 before T-013 and T-015 are proven (play and puzzle use the level and the field).
- T-002 before the first `host-core`; T-017 after every core task; T-018 … T-022 after T-017's host pins; T-023 last.
- Story order: US1 → US3 → US2/US4 → US5; each story's tests are independently runnable with the `--filter` of its
  test class.
- Requirement mapping: FR-001…004 → T-003…T-009; FR-005…007 → T-010, T-011; FR-008, 009 → T-012, T-013; FR-010 →
  T-014, T-015; FR-011 → T-010, T-012, T-016, T-017; FR-012 → T-009…T-015, T-019; SC-001, 002 → T-008; SC-003, 005 →
  T-012; SC-004 → T-010; SC-006 → T-014; SC-007 → T-016; SC-008 → T-010, T-016, T-017.

## Implementation strategy

MVP: Phase 2 and US1 (a loading, encoded orchard on the shared pieces); then US3 (the exact field and judgement),
which the solver of R03-G15-02 needs; then play and the puzzle contract. Every phase ends with a host run-check.

## Phase 8: Convergence

- [X] T-R03G1501-024 Add a refusal case to `layoutRefusals()` in
  `Packages/ExperiencesRound03/InterferenceOrchard/CoreTests/InterferenceOrchardLevelTests.swift`: a 1 × 1 level
  (emitter and spot both on [0, 0]) is refused with `spots`, since a 1 × 1 grid can never hold an emitter and a spot
  on distinct cells; the 1 × 2 strip stays the smallest valid grid. Run with `--name host-core-r2` per FR-R03G1501-001
  and T-R03G1501-007 (partial) — Verified 2026-12-23: the 1 × 1 grid is refused with spots in everyReasonCodeIsRefused; R03-G15-01.host-core-r2 exit 0 (70 tests in 5 suites)
