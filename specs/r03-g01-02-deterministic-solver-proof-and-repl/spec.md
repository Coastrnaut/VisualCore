# Feature Specification: R03-G01-02 — Harmonic Helix: deterministic solver, proof and replay

**Feature Branch**: `r03-g01-02-deterministic-solver-proof-and-repl` (spec directory only; work on `main`)

**Created**: 2026-12-03

**Status**: Draft

**Ledger gate**: R03-G01-02 (migration ledger, game feature of experience R03-G01) · FR-R03G0102-###,
SC-R03G0102-###, T-R03G0102-###

**Input**: the archived R03-G01-02 `/speckit-specify` prompt (round3.md 5.1.7) with the canonical overrides of the
invocation. Feature contract: "Make solver produce machine-checkable win witness and rejection cases; replay hash
equal across process launches." Solver basis: "bounded integer-frequency enumeration + adaptive swept-segment
collision".

Canonical overrides:

- **Packaging (ADR-0009).** This feature extends `HarmonicHelixCore` in `Packages/ExperiencesRound03` (R03-G01-01)
  and adds no app target. Levels and their curriculum are R03-G01-03's work; this feature works on any valid level,
  including the fixtures of R03-G01-01.
- **Device-only items:** none (pure logic). **Owner-only items:** none.
- **Shared features used:**
  - R03-F07 (`LevelWitness`, `AlterationProof`, `LevelPipeline`): the solver's witness is shaped so R03-G01-03 can
    store it in a `LevelWitness`.
  - R02-F23 (`PuzzleValidator`): an independent check of small levels.
  - R03-F03 (`SegmentDistance`, through the kernel's judge).
- **Model:** Round 2's solver features (for example feature 542, Starlight Surveyors' generator and solver witness)
  supply the witness, refusal and replay shape.

## Clarifications

### Session 2026-12-03

These were answered autonomously under the owner's standing delegation. The facts were checked read-only in
R03-G01-01's code:

- `HarmonicHelixField.judge` evaluates spin ticks 0 … hold − 1 and stops at the first failing tick.
- A tick is satisfied when every spiral passes its rings in order and has no volume contact. Each spiral's samples use
  only that spiral's harmonics, and the dials that target it.
- `HarmonicHelixPlay` gives the block reason of a non-solving commit (`ringMissed`, `outOfOrder`, `volume`,
  `heldOnly`).

The answers:

- **Q: Why is per-spiral search exact, and what counts as one unit of work?**
  - **A:** A tick is satisfied exactly when every spiral is, and each spiral depends only on its own dials. So a level
    setting holds for all hold ticks exactly when each spiral's part holds for all hold ticks. The set of solving
    settings is therefore the Cartesian product of the per-spiral solving sets.
  - The kernel gains an internal per-spiral check, `spiralHolds(level:spiral:steps:)`, which works at ticks
    0 … hold − 1 and stops at the first failure. One call is one unit of work.
  - The chosen witness is still re-checked with the full `judge`.
  - **Rejected:** enumerating the full product of all dials, which costs exponentially in the number of spirals
    without changing the answer.
- **Q: How are the per-spiral results combined into one minimal witness?**
  - **A:** Every dial belongs to exactly one spiral, so the move count is the sum over spirals of each spiral's own
    circular distance. The minimum is the sum of the per-spiral minima.
  - The lexicographic tie-break over the full step vector equals choosing, for each spiral, the lexicographic minimum
    over its own dials in their dial order. This holds for a Cartesian product.
  - A spiral with no dials is checked once: unsolved means `unsolvable`, solved contributes nothing.
  - The solving-settings count is the product of the per-spiral counts, capped at 2⁶² to avoid overflow.
- **Q: How is the contrasting turn chosen, and which reason does it report?**
  - **A:** The candidates are taken in dial order, +1 before −1, from the witness target. The first one whose full
    `judge` is not solved is the contrast.
  - Its reason is the block reason that a commit would give, computed from that judgement with
    `HarmonicHelixPlay`'s block rule. It does not depend on the move budget, so it never turns into
    `failed(.noMovesLeft)`.
  - If no candidate breaks the setting, the result is `noContrast`.
- **Q: What exactly does the replay digest cover?**
  - **A:** The lines are the initial state fingerprint, then the state fingerprint after each action of the list,
    including rejected ones (unchanged state). Each line is the 64-character hex followed by an LF.
  - The digest is the SHA-256 hex of the concatenated lines. The fingerprint covers level, steps, moves and status
    (R03-G01-01 research N2), so the digest is independent of action ticks only where states coincide.
  - **Rejected:** hashing only accepted actions (a replay that diverges in a rejected action would go unnoticed).
- **Q: How does the work budget cut a search?**
  - **A:** Spirals are searched in index order. Before enumerating a spiral, if the product of its dials' step
    counts exceeds the remaining budget, the result is `undecided(work: spent)` at once, with no partial enumeration
    of that spiral.
  - A spiral whose solving set is empty gives `unsolvable(work: spent)` at once.
  - Within a spiral, settings are enumerated in lexicographic order of its dials' steps.
  - **Rejected:** a time budget, which is not deterministic.

## Product meaning

For any level, the solver answers whether the level can be won. If it can, the solver returns the cheapest way:
the dial settings to reach and the list of dial turns to reach them. It returns a proof that a checker can re-verify
without trusting the solver, and one tempting wrong move that the level rejects. Replaying any list of actions gives
a hash that is the same in every process and on every device.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every solvable level has a minimal, checkable witness (Priority: P1)

The engineer asks the solver for a level's witness. The solver searches the dial settings within a stated budget and
returns three things:

- the target steps;
- the turn list from the level's start, of minimal length in moves;
- the count of solving settings it found.

A checker replays the turn list through the rules and confirms that the level is solved, without using the solver's
internals.

**Independent Test**:

- On the R03-G01-01 fixture levels and on small generated levels, every witness replays to `solved`.
- Its move count equals an independent brute force over all settings (for small levels).
- The number of solving settings matches the brute force.

**Acceptance Scenarios**:

1. **Given** a solvable level, **When** the solver runs, **Then** the witness's turns, applied with
   `HarmonicHelixPlay`, end in `solved`, and no setting closer to the start solves it.
2. **Given** a level with no solving setting, **Then** the solver returns `unsolvable`, together with the number of
   settings examined, never a wrong witness.

### User Story 2 - The search is bounded and fails closed (Priority: P1)

The search never runs unbounded. It is limited by a stated work budget, counted in judged settings. Rather than
judging the whole product of dial ranges, it judges each spiral separately, because a spiral's rings and volumes
depend only on that spiral's dials. A level whose search would exceed the budget returns `undecided` with the work
spent. It is never reported as solvable or unsolvable on partial evidence.

**Independent Test**:

- A level designed to need more judged settings than a small budget returns `undecided`.
- The same level with a large enough budget returns its witness.
- The reported work equals the counted judgements.

### User Story 3 - Each level carries a rejection case (Priority: P1)

For a solvable level, the solver also returns one contrasting invalid action: a single ±1 turn from the witness
setting that the rules judge as not solved. It is reported with the block reason the commit would give, so tests and
tutorials can show "this nearly works, but…".

**Independent Test**:

- For each solvable fixture, applying the witness and then the contrasting turn and committing gives exactly the
  reported block reason.
- A level where every ±1 neighbour of the witness still solves reports no contrasting turn, with a stated reason
  (`noContrast`).

### User Story 4 - Replays hash identically across launches and platforms (Priority: P2)

Any action list replayed on a level gives a replay digest: the hash of the state fingerprints after each action.
The digest is the same in every process launch and on every platform. A changed action changes the digest.

**Independent Test**:

- The digest of a fixed 20-action list on a fixed level equals a pinned constant on the host and both simulators.
- One changed action gives a different digest.
- Two separate process runs give the same value (the pinned constant).

### User Story 5 - Solver results feed the shared pipeline (Priority: P2)

The witness converts to the shared R03-F07 witness shape: identity, solution, shortest length and states explored.
`PuzzleValidator.certify` agrees with the solver on small levels. R03-G01-03 can then certify and store all 100 levels
without new proof code.

**Independent Test**:

- On small levels, `PuzzleValidator.certify` with the solver's turn list as the solution reports `valid` and a
  shortest length equal to the witness length.

### Edge Cases

- **Start setting already solves:** the witness is empty (0 moves) and is reported as `trivial`. Level authoring in
  R03-G01-03 rejects trivial levels.
- **Ties between settings:** settings at the same move distance are ordered by their step vector in lexicographic
  order (dial 0 first, lower step first). The witness is the first such setting, so results are deterministic.
- **Turn direction:** a dial's minimal turn uses the shorter way round. A tie (exactly half the steps) turns `+`.
- **Repeated dials on one harmonic:** the dials' phases add. The search treats them as separate dials, as the rules
  do.
- **Witness longer than the move budget:** the solver ignores the level's move budget. It reports the true minimal
  `moves`, and `verify` returns false when `moves` exceeds the budget (the play rejects the extra turns). R03-G01-03's
  curriculum requires `moves ≤ budget` for every shipped level.
- **Budget limits:** a budget of 0 or below is refused. The default budget is 1,000,000 judged spiral settings.
- **Budget overflow:** the product of a spiral's dial ranges can exceed the budget. Its enumeration stops, and the
  result is `undecided` for that level.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0102-001**: The solver MUST decompose the level per spiral (clarification 1). It enumerates each spiral's
  own dial settings
  (the dials that target that spiral) and keeps those where that spiral passes its rings in order, touches no volume,
  and holds for all hold ticks.
- **FR-R03G0102-002**: A level setting MUST be solved exactly when every spiral's part is in that spiral's solving
  set. The solver MUST check this against the full judge for the chosen witness.
- **FR-R03G0102-003**: The witness MUST minimise the total move count from the start setting, which is the sum over
  dials of the circular distance. Ties are broken by the lexicographic step vector.
- **FR-R03G0102-004**: The witness MUST list turns in dial order. Each dial's turns go its shorter way round as single
  ±1 turns, so `HarmonicHelixPlay` and the puzzle contract accept them.
- **FR-R03G0102-005**: The solver MUST be bounded by a work budget counted in judged spiral settings. Exceeding the
  budget MUST give `undecided(work:)`, never a verdict.
- **FR-R03G0102-006**: Results MUST be `solved(witness)`, `trivial`, `unsolvable(work:)` or `undecided(work:)`, each
  deterministic.
- **FR-R03G0102-007**: For a solved witness, the solver MUST report the count of solving level settings and, if one
  exists, one contrasting ±1 turn together with the block reason it gives. The first candidate in dial order, + before
  −, is chosen.
- **FR-R03G0102-008**: A checker MUST re-verify a witness using only the public rules: play the turns, commit, and
  expect `solved`.
- **FR-R03G0102-009**: A replay digest MUST hash, in order, the state fingerprints after each accepted or rejected
  action of a list. It MUST be platform-independent and pinned in tests.
- **FR-R03G0102-010**: The witness MUST convert to the R03-F07 shape (solution moves and shortest length).
  `PuzzleValidator.certify` MUST agree on small levels.
- **FR-R03G0102-011**: Every input MUST be validated. A budget ≤ 0, or a start setting of the wrong length, is refused
  with a typed error (`r3-g01.solver`).
- **FR-R03G0102-012**: The R03-G01-01 rules MUST keep their behaviour. The new code goes into new files of
  `HarmonicHelixCore`, with tests in `HarmonicHelixCoreTests`.

### Input schema (proposal)

- **Solve request:** `level`, `start` (the steps; by default the level's dial starts), and `budget` (1 … 100,000,000;
  default 1,000,000).
- **Witness:**
  - `target` (steps);
  - `turns` (a list of (dial, ±1));
  - `moves` (the count);
  - `solvingSettings` (the count, saturating at 2⁶²);
  - `work` (judged spiral settings);
  - `contrast` (an optional (dial, delta, block reason));
  - `noContrast` (true when no ±1 neighbour of the target fails).
- **Replay digest:** the hex SHA-256 over the concatenated state fingerprints, one per action. Each fingerprint is the
  64-character hex string followed by an LF.

Impossible states, each refused or never produced:

- a witness whose turns do not solve;
- a `moves` value different from the number of turns;
- a contrasting turn that still solves;
- a verdict produced past the budget.

### Key Entities

- **Solve request:** level, start, budget.
- **Solver result:** `solved`, `trivial`, `unsolvable` or `undecided`.
- **Witness:** target, turns, moves, solving settings, work, contrast.
- **Replay digest:** a hex string.

## Success Criteria *(mandatory)*

- **SC-R03G0102-001**: For every R03-G01-01 fixture level with at most 65,536 level settings, and at least 20
  small fixed levels, every witness replays to `solved`. Its move count equals a brute force over all settings, in
  100% of cases.
- **SC-R03G0102-002**: The solving-setting counts equal the brute force in 100% of the small levels.
- **SC-R03G0102-003**: The budget is honoured:
  - 1 over-budget level gives `undecided`, with work equal to the counted judgements;
  - the same level with an ample budget gives its witness;
  - 1 unsolvable level gives `unsolvable`.
- **SC-R03G0102-004**: Contrast turns:
  - every reported contrasting turn gives exactly its block reason on commit, in 100% of cases;
  - a solved witness always has a contrast: the ±1 turn of a changed dial back toward the start is one move closer,
    so by minimality it does not solve. The no-contrast path (`noContrast`) is therefore proven on 1 level where
    every setting solves, through the internal contrast search (implementation finding, 2026-12-03).
- **SC-R03G0102-005**: The replay digest of a fixed 20-action list matches a pinned value on 3 of 3 platforms. 1
  changed action changes it.
- **SC-R03G0102-006**: `PuzzleValidator.certify` agrees with the solver (valid, with shortest equal to moves) on at
  least 5 small levels.
- **SC-R03G0102-007**: At least 4 invalid inputs are refused with `r3-g01.solver`.
- **SC-R03G0102-008**: The host and simulator tests pass. The CI job runs them. The reference regression passes 7 of 7.

## Replay, invalid actions, UI and limits

- **Replay strategy:** the solver is a pure function of the level, the start and the budget. The replay digest is
  pinned across the host and both simulators.
- **Invalid action:** an invalid request is refused with a typed error, and nothing is computed.
- **UI behaviour:** none in this feature. Hints in R03-G01-07 use the witness and the contrast.
- **Limits:**
  - the work budget defaults to 1,000,000 judged spiral settings;
  - each judgement costs the kernel's per-spiral work;
  - test levels are kept small, so each test class runs in under 30 seconds. This is measured, not asserted on CI.

## Counterexamples (real cases the solver must catch)

1. **A non-minimal witness.** A greedy solver turns dial 0 until spiral 0 solves, then dial 1, and so on. It can
   miss a setting closer to the start. Exhaustive per-spiral enumeration with a minimal sum gives the true minimum,
   and the brute-force comparison catches a non-minimal witness.
2. **A shortcut through a volume.** The shortest path to the target setting passes through settings that touch a
   volume. That is fine: only the committed setting is judged. The witness is still minimal, and replaying it does not
   fail mid-way, because turns never fail on geometry.
3. **A budget cut mistaken for proof.** A solver that stops at its budget and reports "unsolvable" would ship a level
   that has a solution, or reject a good one. `undecided` is distinct and never a verdict.

## Rejection as a duplicate

The feature is rejected if `HarmonicHelixCore` already has a solver. It does not; R03-G01-01 only certifies small
levels through `PuzzleValidator`. This feature never adds a second judge or a second puzzle contract.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass, and so do the simulator tests with the replay digest on both runtimes.
- The reference regression in two chunks passes.
- The gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/HarmonicHelix/Core/HarmonicHelixSolver.swift`: the solver, the witness, the contrast
  and the errors.
- `Packages/ExperiencesRound03/HarmonicHelix/Core/HarmonicHelixReplay.swift`: the replay digest and the witness
  checker.
- Tests `HarmonicHelixSolverTests.swift` and `HarmonicHelixReplayTests.swift` in `HarmonicHelix/CoreTests/`.

## Assumptions

- A spiral's judgement depends only on the dials targeting it (R03-G01-01: samples use only that spiral's harmonics),
  so per-spiral enumeration is exact.
- Per-world solver depth caps (14 … 50 moves) and gesture-travel caps are curriculum rules of R03-G01-03. They are not
  solver limits.
- **Source provenance:** round3.md lines 1103–2167 (design: the solver basis and the witness and negative-test
  requirements), R03-G01-01's spec and code.
