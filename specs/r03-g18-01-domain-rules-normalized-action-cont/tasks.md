# Tasks: R03-G18-01 — Wavefront Weaver: domain rules and normalized action contract

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/wavefront-weaver-core.md](contracts/wavefront-weaver-core.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G18-01 --name <check> -- <command>`, with
  relative paths only and a new name for each run.
- **Commits:** commit after each task with explicit paths and no trailers; push after `prepush_scan.py` passes.
- **Order:** write the tests before the code they prove. Nothing is installed in the working tree while an evidence
  chain runs; agents draft in a scratchpad copy.
- **Ownership (one writer per file, plan §Parallel work and ownership):**
  - Agent A: `CyclicProfile+Travel.swift` and `CyclicProfileTravelTests.swift`.
  - Agent B: the Level and Field files, `WavefrontWeaverTestFixtures.swift` and the level and field tests.
  - Agent C: the Play and Puzzle files and their tests, against the contract.
  - Agent D: `WavefrontWeaverCounterexampleTests.swift` (fixture, counterexamples, search, digests).
  - The lead: Package.swift, ci.yml, the API baseline, the READMEs, the documents, installation, every run, every
    pin, every tick and every commit.
- **Fixtures:** fixed levels written in Swift in `WavefrontWeaverTestFixtures.swift`; no random source (the
  catalogue's seed is first used by the level compiler of R03-G18-03; the pseudo-random sets below come from a linear
  congruential sequence written in the test, seed 1). Pins stay "RECORD" until two host runs agree, each pin is first
  predicted by the Python model of research S7, and the pin check records an Issue while a pin is "RECORD", so a
  placeholder can never pass. Fixture functions throw the typed `WavefrontWeaverError` and tests call them with `try`;
  `checkPin(_ label:, _ actual:, _ pinned:)` names the pin it checks. Every fixture bound below was checked against
  data-model.md by the model before it was written (each of the ten levels passes the model's validity check: sides
  1 … 4, 2 … 64 cells, 1 … 4 sources, 0 … 16 rocks, 1 … 8 targets, 0 … 8 forbidden cells, distinct lists, nothing on
  a rock, no target forbidden, some source free, start not woven).
- **Lessons of R03-G10-01 … R03-G17-01 carried up front:**
  - `ProductSearch.run` asks `violated` at the root and counts a full prefix with no violation as a solution, so the
    constraint form must report a failing full assignment as constraint 0, 1 or 2 and be nil only when it weaves.
  - Distances come only from `GridPoint.manhattanDistance`, steps only from `GridPoint.stepped(along:)` and
    `isInside(size:)`, axes only from `LatticeAxis`, arrival indices only from `CyclicProfile.travelIndex` with
    `RingTurns.wrapped`, intensities only from `CyclicProfile.weightedSum` over `cosineTable(steps: 12, scale: 8)`;
    no local modulo 12, cosine table or distance in the kernel (the tests' independent evaluation writes its own on
    purpose).
  - `applied` refuses exactly what play refuses on the state (unknown source, bad axis or direction, anchored source,
    locked phase, blocked cell), so the puzzle's moves and play agree (R03-G09-01 convergence T-023).
  - `PuzzleValidator` saturates its path and solved-state counts at 2 (R03-G13-01), and its explored count is the
    states within maxLength (R03-G14-01 U1): tests count shortest sequences and woven states themselves and read
    explored from the first run.
  - Long `describe` expressions are split into small statements (R03-G13-01: a type-check timeout).
  - Malformed states never trap (R03-G17-01 convergence T-024): the field's functions are tested on short, long and
    out-of-range states.
  - Narrow-level tests assert what the level fixes, not a count they assume (R03-G10-01 host-core).
  - The fixture file's signatures in the contract are binding for agents C and D (R03-G14-01).
  - The contract is kept to the shipped names; the documented-API check runs on the game directory.
  - Simulator package tests need Developer Tools access on this Mac; while the owner step of 2026-12-22
    (docs/release/owner-devtools-blocked-2026-12-22.md) is open they are held: check `DevToolsSecurity -status` first
    and never start a run that can only time out.
  - A planned count copied from the model may be off by one (R03-G11-01): the tests compute counts by brute force and
    compare, and any difference is traced and noted, never pinned blindly.
  - The first host run may fail only on "RECORD" pins; the printed values are compared with the Python predictions
    before any pin is written (R03-G17-01: all 15 predictions matched the first run).
- **No device or owner tasks** in this feature ([device] and [owner] items: none).

## Phase 1: Setup

- [X] T-R03G1801-001 Baseline: record the last VisualCore host-full run (`R03-G17-01.baseline-host`, exit 0) against
  the last change of `Packages/VisualCore` with `git log` (the R03-G17-01 lifts); no baseline rerun on an unchanged
  source tree. — Verified 2026-12-23: R03-G17-01.baseline-host exit 0 at 02:56 after the last Packages/VisualCore change a9febd5df; no rerun
- [X] T-R03G1801-002 (lead) Edit `Packages/ExperiencesRound03/Package.swift`: add the library product
  `WavefrontWeaverCore`, the target `WavefrontWeaverCore` (path `WavefrontWeaver/Core`, depending on VisualCoreMath
  and VisualCoreSimulation) and the test target `WavefrontWeaverCoreTests` (path `WavefrontWeaver/CoreTests`), with an
  "R03-G18-01" comment. Proven by `host-core`. — Verified 2026-12-24: Package.swift declares the WavefrontWeaverCore product (:76-77) and the Core and CoreTests targets (:170-179); host-core-r3 and core-27-r2/core-26-r2 built and ran them

## Phase 2: Foundational — the shared travel index (blocks every story)

- [X] T-R03G1801-003 [P] Write tests first in
  `Packages/VisualCore/Tests/VisualCoreMathTests/CyclicProfileTravelTests.swift` (agent A, Swift Testing):
  `travelIndex(waveNumber:distance:offset:)` equals k · d + o computed in the test for every k in −13 … 13, d in
  −2 … 20 and o in −13 … 13; it is nil for (Int.max, 2, 0), (2, Int.max, 0), (Int.min, 2, 0), (1, Int.max, 1) and
  (1, Int.min, −1) and equals Int.max for (1, Int.max, 0) and Int.min for (1, Int.min, 0); 1,000 triples from the
  linear congruential sequence (seed 1) in −10⁶ … 10⁶ agree with the plain product and sum; the result wrapped by
  `RingTurns.wrapped(_, count: 12)` read in `cosineTable(steps: 12, scale: 8)` equals the literal table
  [8, 7, 4, 0, −4, −7, −8, −7, −4, 0, 4, 7] at that index. — Verified 2026-12-23: host-math exit 0, 4 tests (16,767-triple sweep, overflow cases, 1,000 LCG triples, cosine table)
- [X] T-R03G1801-004 Write `Packages/VisualCore/Sources/VisualCoreMath/CyclicProfile+Travel.swift` (agent A)
  following the contract, with `///` docs giving range, cost and determinism; integers only, through
  `multipliedReportingOverflow` and `addingReportingOverflow`; no import beyond the module. Check first that the
  name `travelIndex` is unused in VisualCore. Evidence: `--name host-math -- swift test --package-path
  Packages/VisualCore --filter CyclicProfileTravelTests`. — Verified 2026-12-23: host-math exit 0; travelIndex unused before
- [X] T-R03G1801-005 (lead) Update the API baseline (`python3 scripts/check_public_api.py --update`, then `--name api
  -- python3 scripts/check_public_api.py`; the diff names only `CyclicProfile.travelIndex`) and add its row and a
  sentence to `Packages/VisualCore/README.md`. — Verified 2026-12-23: api exit 0 (6,408 declarations, 0 undocumented; diff only travelIndex); README row and paragraph

## Phase 3: User Story 1 — an exact, versioned lattice (P1) 🎯

- [X] T-R03G1801-006 [P] [US1] Write
  `Packages/ExperiencesRound03/WavefrontWeaver/CoreTests/WavefrontWeaverTestFixtures.swift` (agent B): 10 fixed levels
  (`enum WeaverFixtures`, each `static func <name>() throws(WavefrontWeaverError) -> WavefrontWeaverLevel`). Cells as
  [x, y, z]:
  - `r03-g18-fx-small` and the three counterexamples exactly as spec §Certified fixture and §Counterexamples write
    them (`r03-g18-cx-parity` with `certifiedImpossible: true`);
  - `r03-g18-line`: size [3,1,1], λ 3; source [0,0,0] phase 0, anchored, tunable; target [2,0,0]; budget 5 (start
    `unwoven:0:`, 12 reachable states, one woven: phase 4, 4 steps away by one sequence);
  - `r03-g18-tall`: size [1,1,4], λ 4; sources [0,0,0] phase 0 and [0,0,3] phase 3; locked [0]; targets [0,0,1],
    [0,0,2] (neighbours); budget 8; `certifiedImpossible: true` (72 reachable states; no legal placement weaves);
  - `r03-g18-slab`: size [4,3,1], λ 6; sources [0,0,0] phase 0 and [3,2,0] phase 0; anchored [1]; targets [1,1,0],
    [2,1,0]; forbidden [0,2,0]; rocks [3,0,0], [1,0,0]; budget 12; `certifiedImpossible: true` (1,296 reachable
    states; none weaves);
  - `r03-g18-duo`: size [3,3,2], λ 3; sources [0,0,0] phase 5 and [2,2,1] phase 7; targets [1,1,0], [2,0,1];
    forbidden [1,2,1]; rocks [1,0,0], [0,2,1]; budget 20 (more than 4,096 reachable states: digest nil; 14 legal
    woven placements);
  - `r03-g18-cube` (every maximum at once: 64 cells, 4 sources, 16 rocks, 8 targets, 8 forbidden cells, budget 60):
    size [4,4,4], λ 12; sources [0,0,0] 0, [3,3,3] 3, [0,3,0] 6, [3,0,3] 9; anchored [0, 2]; locked [1, 3]; targets
    [1,1,1] [2,2,2] [1,2,1] [2,1,2] [1,1,2] [2,2,1] [1,2,2] [2,1,1]; forbidden [0,0,3] [3,3,0] [0,3,3] [3,0,0] [1,0,0]
    [0,1,0] [0,0,1] [2,3,3]; rocks [1,3,0] [2,0,0] [0,2,0] [3,1,0] [0,0,2] [3,3,1] [1,3,3] [3,2,3] [0,1,3] [2,0,3]
    [3,0,1] [1,0,3] [0,3,2] [2,3,0] [3,1,3] [0,2,2]; `certifiedImpossible: true` (no legal placement weaves; more than
    4,096 reachable states);
  - a tenth: `r03-g18-line` with budget 60 and id `r03-g18-line-long` (the budget's maximum).
  Also the linear congruential sequence (seed 1); an independent plain evaluation (|Δx| + |Δy| + |Δz|, its own
  literal cosine values, `((k · d + φ) % 12 + 12) % 12`; not `manhattanDistance`, `travelIndex`, `weightedSum` or the
  kernel) of distances, arrivals, intensities, nodes and the judgement; a breadth-first search over states written in
  the test (its own six offset triples and free-cell test); and `checkPin(_:_:_:)` that records an Issue while a pin is
  "RECORD". — Verified 2026-12-23: host-core-d exit 0 (67 tests, 5 suites; 16 pins equal to the Python predictions, host-core-b and -c agreeing)
- [X] T-R03G1801-007 [P] [US1] Write tests first in
  `Packages/ExperiencesRound03/WavefrontWeaver/CoreTests/WavefrontWeaverLevelTests.swift` (agent B):
  - the 10 fixed levels round-trip byte for byte (`CanonicalJSON`) and decode only canonical bytes (`encoding`
    otherwise); their fingerprints equal pinned constants ("RECORD" until two host runs agree);
  - at least 14 refusals, one or more per `r3-g18.*` code of data-model.md: version 2 (`version`); an id that is not a
    slug or longer than 32 (`id`); a side 0 or 5 ([4,4,5]), two sides only, 1 cell ([1,1,1]) (`size`); wavelength 5
    and 1 (`wavelength`); no source, five sources, lists of unequal length, phase 12 (`sources`); anchored unsorted,
    repeated, out of range (`anchored`); locked out of range, and every source both anchored and locked (`locked`);
    seventeen rocks (`rocks`); no target, nine targets (`targets`); nine forbidden cells (`forbidden`); a cell with
    two coordinates, a coordinate outside the lattice, two sources on one cell, a source on a rock, a target on a rock,
    a cell both target and forbidden (`cells`); budget 0 and 61 (`budget`); `r03-g18-line` with phase 4 (`startSolved`);
  - the validation order of data-model.md (a level with two faults reports the earlier);
  - `latticeSize`, `waveNumber` (4 for λ 3), `cells` (18 for the fixture, x fastest: index 9 is (0,0,1)),
    `cellIndex` (inverse of `cells`, nil outside), `movableSources` ([0, 1] for the fixture), `tunableSources` ([1]),
    `startState` and `isRock` for every cell of the fixture. — Verified 2026-12-23: host-core-d exit 0 (67 tests, 5 suites; 16 pins equal to the Python predictions, host-core-b and -c agreeing)
- [X] T-R03G1801-008 [US1] Write `Packages/ExperiencesRound03/WavefrontWeaver/Core/WavefrontWeaverLevel.swift`
  (agent B) following the contract and the data model ("size 3 entries, each 1 … 4, product 2 … 64; wavelength one of
  2, 3, 4, 6, 12; sources 1 … 4 entries each, one length, phases 0 … 11; anchored sorted, distinct source indices;
  locked sorted, distinct source indices, some source in at most one of anchored and locked; rocks 0 … 16; targets
  1 … 8; forbidden 0 … 8; every cell 3 entries, inside, distinct within each list, no source, target or forbidden
  cell on a rock, no cell both a target and forbidden; budget 1 … 60; the start does not weave"), validating in that
  order, encoding with `CanonicalJSON`, the id with `CurriculumText.isSlug(id, maxLength: 32)`,
  `WavefrontWeaverError` conforming to `ReasonCodedError` (exposing `reasonCode`), the fingerprint as
  `StableHash.sha256Hex(Array(canonicalData()))`. Evidence: `--name host-core -- swift test --package-path
  Packages/ExperiencesRound03 --filter WavefrontWeaverCoreTests`. — Verified 2026-12-23: host-core-d exit 0 (67 tests, 5 suites; 16 pins equal to the Python predictions, host-core-b and -c agreeing)

## Phase 4: User Story 3 — exact win predicate (P1)

- [X] T-R03G1801-009 [P] [US3] Write tests first in
  `Packages/ExperiencesRound03/WavefrontWeaver/CoreTests/WavefrontWeaverFieldTests.swift` (agent B):
  - **Source ids:** `sourceID` / `source(id:)` round-trip every source of 3 levels; `s0`, `s1` accepted on the
    fixture; `s2`, `s01`, `s-1`, `s+1`, `S1`, `s`, `p1` refused.
  - **Cells:** `cosineTable` equals the literal table; on every reachable state of the fixture and the three
    counterexamples, and on 200 states of the cube from the linear congruential sequence (seed 1), every cell's
    distances, arrivals, intensity and node flag equal the independent evaluation; intensity = 8 · sources exactly on
    nodes.
  - **Judgements:** at least 8 fixed states, each equal to the independent evaluation: woven (the fixture's solution,
    whose forbidden cell (2,1,1) gets arrival 4 from source 0); the fixture's start `unwoven(missing: [0, 1, 2],
    burning: [])` with no node in the lattice; a node under a source (the fixture's solution: target 0 under source 1);
    a high intensity that is not a node (counterexample 2's start: 15 of 16); a burning forbidden cell (a fixture
    state found by the test's own search); neighbours never both nodes (counterexample 1, every state); `impossible`
    on a certified level while `physicalJudge` reports the field's judgement; `canonicalText` `unwoven:0,1,2:` and
    `woven`.
  - **Constraint form:** `domainSizes` is [18, 18, 12] for the fixture, [3, 12], [12, 12] and [12] for the
    counterexamples; for every full assignment of the fixture and the counterexamples `firstViolation` is nil exactly
    when the placement is legal and woven, and equals a brute-force check of the decided sources written in the test
    on every prefix; no prefix of a solution is refuted; `violates(_:prefix:constraint:)` is true for every violated
    constraint; `state(values:)` refuses out-of-domain values.
  - **Moves:** `moves` at the fixture's start is exactly [s0 +x, s0 −z, s1 +y, s1 +z, s1 −x, s1 turn +1, s1 turn −1]
    (7); `applied` is nil for a blocked move (s0 +y into the rock, s1 −y out of the lattice, a move onto the other
    source), for s0's locked phase and for source 2, and wraps phase 0 → 11 and 11 → 0.
  - **Malformed states:** `cell`, `readout`, `judge`, `readoutHash` and the `describe` functions do not trap on a
    state with no cells, with five sources, with phase −1 or 25, or with a cell at (Int.max, 0, 0); a short state takes
    the start's values (its readout equals the start's).
  - **Hashes:** `readoutHash` of the fixture's start and solution and `judgementDigest` of `r03-g18-fx-small` (3,264
    states) and `r03-g18-cx-coherence` (144) are pinned by the "RECORD" rule; `judgementDigest` of `duo` and `cube` is
    nil.
  - **Texts:** `describe(target:)`, `describe(forbidden:)` and `describe(source:)` name cells, twelfths and states,
    never a colour word alone; "" for an index outside. — Verified 2026-12-23: host-core-d exit 0 (67 tests, 5 suites; 16 pins equal to the Python predictions, host-core-b and -c agreeing)
- [X] T-R03G1801-010 [US3] Write `Packages/ExperiencesRound03/WavefrontWeaver/Core/WavefrontWeaverField.swift`
  (agent B) using `GridPoint.manhattanDistance`, `stepped(along:)`, `isInside(size:)`, `LatticeAxis`,
  `CyclicProfile.travelIndex`, `cosineTable`, `weightedSum`, `RingTurns.wrapped`, `DialTurn`, `ReachableDigest` and
  `StableHash`. Evidence: `--name host-core-r2`. — Verified 2026-12-23: host-core-d exit 0 (67 tests, 5 suites; 16 pins equal to the Python predictions, host-core-b and -c agreeing)

## Phase 5: User Stories 2 and 4 — normalized actions, failure, undo and restart (P1, P2)

- [X] T-R03G1801-011 [P] [US2] [US4] Write tests first in
  `Packages/ExperiencesRound03/WavefrontWeaver/CoreTests/WavefrontWeaverPlayTests.swift` (agent C):
  - **Fixed script** of at least 40 actions on the fixture and a second level: exact states and rejections; every
    rejection leaves the fingerprint unchanged and carries its reason and the cue of spec §Replay, invalid actions, in
    the spec's check order. Rejections covered: `unknownSource` (`s2`, `s01`, `x`), `badDirection` (axis 6 and −1,
    turn 0 and 2), `anchoredSource` (a move of an anchored source on `r03-g18-line`), `lockedPhase` (a turn of `s0` on
    the fixture), `blockedCell` (rock, other source, lattice edge), `budgetExhausted`, `levelEnded` (move, undo and
    commit after `solved` and after `impossible`), `staleTick`, `nothingToUndo`, `nothingToRedo`. The SHA-256 of the
    script's fingerprints, each followed by LF, is pinned ("RECORD" rule; FR-R03G1801-011 replay).
  - **Acceptance scenarios** US2 and US4 exactly as written (source 1 moved +y stands at (2,1,0) with one step spent,
    −y back with a second; the five refusals of US2 scenario 2; budget 10 spent refuses moves and turns while undo
    works).
  - **Commit outcomes:** solved after the 4-step witness (`s1` +y twice, `s1` turn +1 twice); a failed commit that
    leaves play open with state, moves and history unchanged; a commit with the budget spent; a repeated commit with
    the same judgement; `impossible` on a `certifiedImpossible` level; a move that burns a forbidden cell is accepted
    (judged at commit only); a move or turn costs 1 step, the other actions none.
  - **Undo, redo and restart:** at least 10 cases restore exact fingerprints, including an undone restart, a restart
    at the start, and redo cleared by a new action and by a restart; the same accepted actions on different ticks give
    the same fingerprints. — Verified 2026-12-23: host-core-d exit 0 (67 tests, 5 suites; 16 pins equal to the Python predictions, host-core-b and -c agreeing)
- [X] T-R03G1801-012 [US2] [US4] Write `Packages/ExperiencesRound03/WavefrontWeaver/Core/WavefrontWeaverPlay.swift`
  (agent C) following the contract's action rules and the check order of spec §Replay, invalid actions; undo and redo
  through `SnapshotHistory`; the state fingerprint through `CanonicalJSON.fingerprint`, excluding the last tick.
  Evidence: `--name host-core-r3`. — Verified 2026-12-23: host-core-d exit 0 (67 tests, 5 suites; 16 pins equal to the Python predictions, host-core-b and -c agreeing)

## Phase 6: User Story 5 — puzzle contract (P2)

- [X] T-R03G1801-013 [P] [US5] Write tests first in
  `Packages/ExperiencesRound03/WavefrontWeaver/CoreTests/WavefrontWeaverPuzzleTests.swift` (agent C):
  - moves in fixed order: `WavefrontWeaverField.moves(level, state)`;
  - `apply` returns nil exactly where play refuses the move or turn;
  - `isSolved` equals `physicalJudge == .woven` on every reachable state of the fixture;
  - `PuzzleValidator.certify` of a `PuzzleLevel` with uniqueness `.goal`, `FairnessBudget(maxLength: 10)` and the
    witness (s1 +y, s1 +y, s1 turn +1, s1 turn +1) gives `valid`, shortest 4 and one solved state on
    `r03-g18-fx-small` (SC-R03G1801-006); explored is read from the first run and compared with the model's 2,680
    states within 10 steps (research S5; a difference is traced, not pinned blindly); the reported path count is 2
    (saturated) and the test counts the 6 shortest sequences itself. — Verified 2026-12-23: host-core-d exit 0 (67 tests, 5 suites; 16 pins equal to the Python predictions, host-core-b and -c agreeing)
- [X] T-R03G1801-014 [US5] Write `Packages/ExperiencesRound03/WavefrontWeaver/Core/WavefrontWeaverPuzzle.swift`
  (agent C) with rulesID `r03-g18-wavefront-weaver`, State `WeaveState` and Move `WeaveMove`. Evidence: `--name
  host-core-r4`. — Verified 2026-12-23: host-core-d exit 0 (67 tests, 5 suites; 16 pins equal to the Python predictions, host-core-b and -c agreeing)
- [X] T-R03G1801-015 [P] [US3] [US5] Write
  `Packages/ExperiencesRound03/WavefrontWeaver/CoreTests/WavefrontWeaverCounterexampleTests.swift` (agent D):
  - `r03-g18-fx-small`: the start is `unwoven(missing: [0, 1, 2], burning: [])` with 7 moves; 3,264 reachable states;
    exactly one woven (source 0 at (0,0,1) phase 4, source 1 at (2,2,0) phase 0); outcome counts by (number missing,
    any burning): woven 1, (1, none) 39, (2, none) 215, (2, burning) 24, (3, none) 2,929, (3, burning) 56; fewest
    steps 4 with exactly 6 shortest sequences; the farthest state 16 steps away; 2,680 within 10 steps; a
    `ProductSearch` with the constraint form does 253 units of work (25 dead ends on constraint 0, 207 on 1) and finds
    the one solution [9, 8, 0]; a threshold judgement written in the test (bright at intensity ≥ 15) weaves 3 states;
  - counterexample 1 (`r03-g18-cx-parity`): 36 reachable states, none woven; the start reports
    `unwoven(missing: [0], burning: [])` with nodes at (0,0,0) and (2,0,0); an exhaustive `ProductSearch` finishes
    after 40 units with 0 solutions (36 dead ends on constraint 1) and `RefutationChecker` accepts the refutation
    (SC-R03G1801-007); commit with `certifiedImpossible` reports `impossible`; an "equal arrivals" judgement written in
    the test weaves all 36;
  - counterexample 2 (`r03-g18-cx-coherence`): the start reports `unwoven(missing: [0], burning: [])` with target
    intensity 15; exactly one of 144 states woven (both phases 11, one step away); the search does 25 units and finds
    [11, 11] (22 dead ends on constraint 1); the threshold judgement calls the start woven;
  - counterexample 3 (`r03-g18-cx-wrap`): the start reports `unwoven(missing: [0], burning: [])`; exactly one of 12
    states woven (phase 11, one step away by turn −1); the search does 13 units and finds [11] (11 dead ends on
    constraint 1); a dial that stops at its ends, written in the test, needs 11 steps, beyond the budget of 5. — Verified 2026-12-23: host-core-d exit 0 (67 tests, 5 suites; 16 pins equal to the Python predictions, host-core-b and -c agreeing)

## Phase 7: Platforms, CI, regression and close

- [X] T-R03G1801-016 Record the pinned fingerprints, readout hashes, judgement digests and replay chain after two
  agreeing host runs, each equal to the Python prediction. Then, once `DevToolsSecurity -status` reports Developer
  mode enabled, run the simulator checks, iOS 27.2 first, then iOS 26.5:
  - `--name core-27` and `--name core-26`: `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
    --scheme ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing
    WavefrontWeaverCoreTests`;
  - `--name math-27` and `--name math-26`: `--package Packages/VisualCore --scheme VisualCore-Package --only-testing
    VisualCoreMathTests/CyclicProfileTravelTests`. — Verified 2026-12-24: pins agree in two host runs (host-core-d exit 0, no RECORD left); simulator checks core-26, core-27, math-26, math-27 exit 0 after the owner enabled Developer Tools
- [X] T-R03G1801-017 (lead) Add `WavefrontWeaver` to round-three group c (the filter in ci.yml ending in
  `|ColorVaults|PhotonOrchard`) of the "ExperiencesRound03 host tests" matrix (research S8) and run the covering
  command locally: `--name ci-mirror -- swift test --package-path Packages/ExperiencesRound03 --filter` with that
  filter plus `|WavefrontWeaver` (split by suite if it would pass 540 s). — Verified 2026-12-23: ci-mirror exit 0 in 238 s (group c filter plus |WavefrontWeaver)
- [X] T-R03G1801-018 (lead) Documented-API check: `--name documented-api -- python3 scripts/check_documented_api.py
  --sources Packages/ExperiencesRound03/WavefrontWeaver`. The shared function's own `///` docs are proven by `api`. — Verified 2026-12-23: documented-api exit 0
- [X] T-R03G1801-019 Run the VisualCore host tests once on the changed sources (`--name baseline-host -- swift test
  --package-path Packages/VisualCore`) and the reference regression in two chunks (`--name reference-1`, `--name
  reference-2`; reference-2 is a simulator run and waits on the owner step like T-016). — Verified 2026-12-24: baseline-host, reference-1, reference-2 exit 0 (reference-2 after the owner enabled Developer Tools)
- [X] T-R03G1801-020 Docs: update `docs/automatedtesting.md` (the new target, the shared function and their commands)
  and the README (the R03-G18 row, the package rows). Then `--name docs -- python3 scripts/validate_docs.py`. — Verified 2026-12-23: docs exit 0; README R03-G18 row and package row, docs/automatedtesting.md entry
- [X] T-R03G1801-021 Run the script tests on their own in three parts (`--name script-tests-a`, `-b`, `-c` --
  `python3 scripts/test_scripts.py -k '__main__.[A-L]*'`, `'__main__.[M-Z]*'`, `'tool_tests_*'`). — Verified 2026-12-23: script-tests-a/b/c exit 0 (557 + 508 + 325 = 1,390 tests)
- [X] T-R03G1801-022 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then
  `build_catalog.py --check` last (`--name catalog`), seal and record the gate (or block it on the owner step while
  T-016 and reference-2 wait). — Verified 2026-12-24: converge round 1 appended T-023/T-024 (locked-repeated test, T-002 bookkeeping), both done with host-core-r3, core-27-r2 and core-26-r2 exit 0 (67 tests each); round 2 appended nothing; catalog-held exit 0 last

## Analyze amendments (2026-12-23)

- I1: the generic public names `CellReadout` and `MarkState` became `WeaveCellReadout` and `WeaveMarkState` (contract,
  plan, data model), as R03-G17-01's analyze prefixed generic names; `ActionRejected` stays per module as in five cores.
- I2: `WeaveState.cells` became `WeaveState.positions`, so `cells` means only the level's lattice cells.
- I3: FR-R03G1801-010 now says "free axis moves in `LatticeAxis` order", matching the contract's `moves`.
- Stale assumptions to verify before execution: `travelIndex` is unused in VisualCore (T-004); the round-three group c
  filter still ends in `|ColorVaults|PhotonOrchard` (T-017); Developer Tools still disabled (T-016); the shader
  signature (expanding shells converging into nodes) is specified at R03-G18-04/05, not here.

## Dependencies and parallel work

- Phase 1 → Phase 2 (agent A's lift) → Phases 3 … 6; T-016 … T-022 after every source task.
- In parallel: agent A's two files; agent B's fixtures, level and field files; agent C's play and puzzle files;
  agent D's counterexample file. B, C and D code against the contract and A's signature, so all four draft at once in
  the scratchpad copy; the lead installs A first, then B, C and D, and runs host-math, then host-core.
- Story order: US1 (level) → US3 (field) → US2/US4 (play) → US5 (puzzle); each story's tests are written before its
  source file.

## Implementation strategy

MVP is US1 plus the shared lift (a level that loads, round-trips and refuses bad data). Each later phase adds one file
pair with its tests; pins are recorded only after two agreeing host runs; the gate is blocked, not failed, while the
simulator checks wait on the owner's Developer Tools step.

## Phase 8: Convergence

- [X] T-R03G1801-023 Add a "locked repeated" case (`locked: [0, 0]`, refused with `.locked`) to the shape refusals in
  `Packages/ExperiencesRound03/WavefrontWeaver/CoreTests/WavefrontWeaverLevelTests.swift`, then run the host tests and
  the core tests on iOS 27.2 and 26.5, per US1 AS2 and SC-R03G1801-002 (partial) — Verified 2026-12-24: 'locked repeated' case added to the shape refusals; host-core-r3, core-27-r2 (sim-27.2) and core-26-r2 (sim-26.5) exit 0, 67 tests in 5 suites each
- [X] T-R03G1801-024 Tick T-R03G1801-002 on the evidence of `Packages/ExperiencesRound03/Package.swift` (product
  `WavefrontWeaverCore` at :76-77, targets at :170-179) and the green host and simulator builds, per tasks: T-002
  (partial) — Verified 2026-12-24: T-002 ticked on the Package.swift evidence
