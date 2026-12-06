# Feature Specification: R03-G07-02 — Bessel Fountain: deterministic solver, proof and replay

**Feature Branch**: `r03-g07-02-deterministic-solver-proof-and-repl` (spec directory only; work on `main`)

**Created**: 2026-12-06

**Status**: Draft

**Ledger gate**: R03-G07-02 (migration ledger, game feature of experience R03-G07) · FR-R03G0702-###,
SC-R03G0702-###, T-R03G0702-###

**Input**: the archived R03-G07-02 `/speckit-specify` prompt (round3.md line 7648) with the canonical overrides of the
invocation. Feature contract: "Make solver produce machine-checkable win witness and rejection cases; replay hash
equal across process launches." Solver basis: "bounded integer-frequency enumeration + adaptive swept-segment
collision".

Canonical overrides:

- **Packaging (ADR-0009).** This feature extends `BesselFountainCore` in `Packages/ExperiencesRound03` (R03-G07-01,
  pass 2026-12-06) and adds no app target. Levels and their curriculum are R03-G07-03's work. This feature works on
  any valid level, including the ten fixtures and three counterexample levels of R03-G07-01.
- **Device-only items:** none (pure logic). **Owner-only items:** none. No device work before ImplementationLock-100.
- **Shared features used:**
  - R03-G03-02 (`ProductSearch`, `ProductRefutation`, `RefutationChecker`, `FingerprintChain` in
    VisualCoreSimulation): the search, its certificate and the chain under the replay digest.
  - R03-G06-02 (`PuzzleReplay` in VisualCoreSimulation): the replay digest of a play over actions and the state a
    `PuzzleRules` reaches by a move list.
  - R03-F07 (`LevelWitness`, `LevelPipeline`): the witness is shaped so that R03-G07-03 can store it.
  - R02-F23 (`PuzzleValidator`): an independent check of small levels through `BesselFountainPuzzle`.
  - R03-G04-02 (`RingTurns` in VisualCoreMath): the fewest mode-dial steps over a full slot's allowed list, with
    their direction.
  - R03-G07-01: the level, the basin (`judge`, `domain(slot:)`, `assigned(prefix:)`, `bounds`, `firstViolation`,
    `violates`), the play (`BesselFountainPlay`, `stepped`, `committedStatus`) and the puzzle contract
    (`BesselFountainPuzzle`, `FountainMove`).
- **Reuse (owner ruling of 2026-12-03).** Every shared piece the earlier round-three solvers use is reused unchanged:
  the product search, the refutation certificate and its checker, the fingerprint chain, `PuzzleReplay` and the ring
  arithmetic. The sound prefix judgement the search needs already exists in the basin (R03-G07-01 built and tested it
  for the counterexample proof), so no second judge is written. The plan audits the earlier solvers for any further
  game-free piece this solver would copy (for example the choice of the cheapest solution with its tie-break) and
  lifts what a second game would repeat.
- **Model:** R03-G06-02 (Gradient Locksmith's solver) supplies the result shape: a witness of fewest moves, a
  refutation certificate as the uniqueness proof, a contrast and a replay digest. In the source's words the solver is
  a "bounded integer-frequency enumeration": the variables are the adjustable slots' terms, each a whole mode number
  and a whole level, enumerated within the work budget. The "adaptive swept-segment collision" of the source is, in
  this exact integer game, the lid and crown test on every ring, done over a branch's height intervals: a branch ends
  as soon as the interval of some ring proves a crown missed, a lid struck or the pump overrun for every completion.

## Product meaning

For any level, the solver answers whether the adjustable slots can be set so that every crown is met, no lid is
touched and the pump is not overrun. If they can, it returns:

- the setting a player reaches with the fewest dial steps, and the steps themselves, in an order the pump always
  allows;
- how many settings raise the fountain, and whether the raising setting is unique.

It also returns two things a checker can verify without trusting the solver. The first is a proof of the solution
count, including that no other setting raises the fountain. The second is one tempting wrong step from the solution
that the basin rejects, with its reason. Replaying any list of actions gives a hash that is the same in every process
and on every platform.

## Clarifications

### Session 2026-12-06 (specify; decisions recorded autonomously)

- Q: What are the search variables and their values? → A: The **adjustable slots** in slot order
  (`BesselFountainLevel.adjustableSlots`). A slot's values are `BesselFountainBasin.domain(level, slot:)`: for a full
  slot every allowed mode with every level −L … L (mode-major), for an amplitude slot its mode with every level. Fixed
  slots are not variables. The product of the domain sizes is at most 1,000,000 by R03-G07-01's level rule; a prefix
  of values is turned into terms by `assigned(level, prefix:)`.
  - Rejected: separate mode and level variables. They would double the depth without pruning anything sooner.
- Q: What are the constraints, and how does a branch end? → A: The basin's own numbering (R03-G07-01): crown i is
  constraint i, lid l is crowns + l, and the pump is crowns + lids. At every prefix the search asks
  `BesselFountainBasin.firstViolation(level, assigned:)`, which judges every constraint over the height intervals of
  the unassigned slots and reports the lowest-numbered constraint that every completion violates. That is sound
  (R03-G07-01 proved it on every partial assignment of five levels) and exact on full settings, so a dead end never
  contains a raising setting.
- Q: Which cost does the witness minimise? → A: The **step count**: the sum over the adjustable slots of the fewest
  mode-dial steps between the start mode and the target mode over the slot's allowed list (`RingTurns.distance` on the
  list index, with wrap) plus |target level − start level|. Every dial step costs one move.
  - Ties go to the fewest changed slots, then to the lexicographically smallest value vector.
  - The step count is the fewest moves of the level: the steps of different dials commute, each dial needs its own
    steps, and the order of clarification 4 never meets the pump.
- Q: In which order are the witness steps listed, and why is that always legal? → A: First, for each adjustable slot
  in slot order, its mode steps (`RingTurns.plan` on the list index: +1 on a tie) and then its level steps that bring
  |level| down (towards 0, never past the target); second, for each slot in slot order, its level steps that raise
  |level|. The pump counts Σ |level| over every slot. It never refuses a mode step or a lowering step, and during the
  raising phase the total never exceeds the target's total, which is within the pump; ±L is never crossed because
  every level stays between the start and the target. So `BesselFountainPuzzle.apply` accepts every step.
- Q: What is the proof? → A: The shared `ProductRefutation` of the search. The game's judgements for the checker come
  from its public rules only:
  - "does this prefix violate constraint c" is `BesselFountainBasin.violates(level, assigned:, constraint:)`;
  - "is this setting solved" is: the judgement rises and its pump use is within the pump (exactly
    `firstViolation(level, assigned:)` of the full setting being nil).
  The certificate is kept up to 65,536 entries. Past that the result keeps its verdict and counts, and `certificate:
  nil` says that the proof was not kept.
- Q: Which wrong step is the rejection case? → A: The first puzzle move from the witness target, in
  `BesselFountainPuzzle.moves` order, that the puzzle accepts and whose setting does not rise, together with the
  judgement's reason (`crownUnmet(ring:)` or `lidContact(lid:ring:)`). Moves the puzzle refuses (±L, pump) are
  skipped. The result is `noContrast` when every accepted single step from the target still rises.
- Q: Which existing level shows an impossibility proof? → A: counterexample 2 of R03-G07-01 (`r03-g07-cx-pump`). None
  of its 13 settings within the pump raises the fountain, and it carries `certifiedImpossible`. The solver must return
  `unsolvable` with a certificate that the checker accepts, which proves the flag honest.
- Q: Which start settings does the solver accept? → A: Exactly the boards of the level: one term per slot, every fixed
  slot at its term, every amplitude slot at its mode, every full slot's mode in its allowed list, every level within
  ±L and Σ |level| within the pump. A new public `BesselFountainPuzzle.isBoard(_:)` states this rule. Verification
  always starts from the level's start setting; a solve with another start serves queries only.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every solvable level has a minimal, checkable witness (Priority: P1)

The engineer asks the solver for a level's witness. Within a work budget, the solver searches the adjustable slots'
terms and returns:

- the target setting;
- the step list from the start, of minimal length;
- the number of raising settings.

A checker replays the steps through the rules, commits, and confirms `solved` without using the solver.

**Independent Test**:

- On every R03-G07-01 fixture and counterexample level, and on at least 20 small fixed levels, every witness replays
  to `solved` (within budget, not `certifiedImpossible`).
- Its step count and raising count equal an independent brute force over all settings, judged with the public judge
  only, and its step count equals `PuzzleValidator`'s shortest solution.

**Acceptance Scenarios**:

1. **Given** `r03-g07-fx-small`, **When** the solver runs, **Then** the witness target is slot 0 mode 3 level +1 and
   slot 1 level −1, its steps are mode(0, −1), level(0, +1), level(1, −1) (3 steps; the mode dial wraps from 1 back to
   3), the raising count is 1 and the steps, played and committed, end in `solved`.
2. **Given** a level with no raising setting, **Then** the solver returns `unsolvable` with the work spent and a
   certificate, never a wrong witness.

### User Story 2 - The search prunes by height intervals, backtracks and fails closed (Priority: P1)

The search never runs unbounded. Its work budget is counted in visited search nodes. At every prefix the basin's
interval judgement is asked, and a branch that every completion fails is abandoned. A level whose search would exceed
the budget returns `undecided` with the work spent; it is never reported as solvable or unsolvable on partial
evidence.

**Independent Test**:

- A level that needs more work than a small budget returns `undecided`, and with an ample budget it returns its result.
  The reported work equals the counted nodes.
- On every small level, the pruning search and a plain enumeration (every full setting judged) give identical
  results: witness, counts and verdict.

### User Story 3 - Uniqueness and impossibility are proven, not asserted (Priority: P1)

Every decided level within the certificate limit gets a refutation certificate in its result. The shared checker
re-verifies it from the level alone and confirms the solution count. For a unique level that count is 1. For an
unsolvable level, such as `r03-g07-cx-pump`, it is 0.

**Independent Test**:

- Every certificate of the small levels is accepted, and its count equals the brute force.
- Three tampered certificates are refused: a dead end whose constraint some completion meets, a gap, and a listed
  solution that does not rise.

### User Story 4 - Each level carries a rejection case (Priority: P1)

For a solvable level, the solver returns one contrasting single step from the witness target. The rules judge it as
not rising, and the solver gives the reason a commit would report, so that tests and hints can show "this nearly
rises, but…".

**Independent Test**:

- For each solvable fixture with witness steps + 1 < budget that is not `certifiedImpossible`, play the witness, then
  the contrast, then commit. The result is exactly `blocked(reason)` with the reported reason. On every other fixture
  the reason equals the judgement's reason for the contrast setting.
- A level where every accepted single step from the witness target still rises reports `noContrast`.

### User Story 5 - Replays hash identically across launches and platforms (Priority: P2)

Any action list replayed on a level gives a replay digest: the shared fingerprint chain over the play state before the
first action and after each action, through `PuzzleReplay`. The digest is the same in every process launch and on
every platform, and a changed action changes it.

**Independent Test**:

- The digest of a fixed 20-action list on a fixed level equals a pinned constant on the host and both simulators, and
  one changed action gives a different digest.

### Edge Cases

- **The start already rises:** a valid level never does (R03-G07-01 refuses it), but a solve from another start can.
  The result is then `trivial`, with 0 steps.
- **Ties:** clarification 3 decides them: step count, then changed slots, then lexicographic values.
- **A mode dial of an even list at half its length:** `RingTurns.plan` steps +1, so the witness is fixed.
- **A sign change of a level** (for example +2 to −1) passes through 0: two lowering steps, then one raising step.
- **Fixed slots** have no variables but count in every height and in the pump. A level whose fixed part alone
  already fails a constraint for every completion is `unsolvable` with a single dead end covering the whole space
  (R03-G07-01 refuses no such level by itself, so a hand-built test shows the solver's behaviour).
- **`certifiedImpossible` levels** are judged like any level. A result of `unsolvable` with a certificate proves the
  flag honest; a witness on such a level is a level defect, and the test reports it.
- **A witness that needs more steps than the budget:** the solver reports the true minimum, and the play refuses the
  step after the budget with `budgetExhausted`, so the witness checker returns false.
- **Work budget limits:** a budget of 0 or below, or above 100,000,000, is refused. The default is 2,000,000 nodes,
  which covers every legal level without pruning (at most 1,000,000 settings, every domain at least 3 values, so at
  most 1.5 times that many nodes).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0702-001**: The solver MUST search the adjustable slots depth first, in the order of clarification 1,
  through the shared `ProductSearch` with ascending values. Every prefix MUST be judged through the basin's interval
  judgement (clarification 2).
- **FR-R03G0702-002**: The search MUST be exact.
  - A setting is a solution exactly when it rises and is within the pump. This MUST be proven on every setting of the
    small levels.
  - A dead end never contains a solution.
  - Every solution is reported.
- **FR-R03G0702-003**: The witness MUST minimise the step count from the start, with the tie-break of
  clarification 3.
- **FR-R03G0702-004**: The witness MUST list its steps as `FountainMove`s in the order of clarification 4, and every
  step MUST be accepted by `BesselFountainPuzzle.apply`. A helper MUST turn them into play actions on ticks 1, 2, …,
  which the play accepts while the budget lasts.
- **FR-R03G0702-005**: The solver MUST be bounded by a work budget counted in visited search nodes: the root and every
  single slot assignment. Exceeding it MUST give `undecided(work:)`, never a verdict.
- **FR-R03G0702-006**: Results MUST be `solved(witness)`, `trivial(witness)`, `unsolvable(work:, certificate:)` or
  `undecided(work:)`, each deterministic. Solved and trivial carry the raising count, the uniqueness flag and the
  certificate, or nil past 65,536 entries.
- **FR-R03G0702-007**: The game MUST expose the board rule of clarification 8 (`BesselFountainPuzzle.isBoard`) and the
  constraint count of a level. Dead ends and the certificate's per-constraint judgements MUST come from the existing
  `firstViolation` and `violates` (clarifications 2 and 5). The basin's behaviour and every R03-G07-01 pin MUST stay
  unchanged.
- **FR-R03G0702-008**: For a solved or trivial witness, the solver MUST report the contrast of clarification 6, or
  `noContrast`.
- **FR-R03G0702-009**: A witness checker MUST re-verify a witness from the level's start setting, using only the
  public rules:
  - the steps, applied by the puzzle contract, are all accepted and reach the target, with a count equal to the step
    count of clarification 3;
  - played on ticks 1 … n and committed on tick n + 1, they give `solved` exactly when n is within the budget and the
    level is not `certifiedImpossible`.
  A certificate checker MUST verify a certificate through `RefutationChecker` with the game's public judgements
  (clarification 5).
- **FR-R03G0702-010**: A replay digest MUST hash the state fingerprint before the first action and after each action,
  accepted or rejected, through the shared `PuzzleReplay.digest`.
- **FR-R03G0702-011**: Every input MUST be validated before any work. A work budget outside 1 … 100,000,000, or a
  start that is not a board of the level (clarification 8), MUST be refused with a typed error (`r3-g07.solver`;
  budget checked first).
- **FR-R03G0702-012**: The witness MUST convert to the R03-F07 shape, and `PuzzleValidator.certify` MUST agree with it
  on small levels. New game code goes into new files of `BesselFountainCore`, with tests in `BesselFountainCoreTests`;
  any game-free piece found by the reuse audit goes into VisualCore with `///` docs, an API baseline update and its own
  tests.

### Input schema (proposal)

- **Solve request:**
  - `level`;
  - `start`: a setting, by default the level's start setting;
  - `budget`: 1 … 100,000,000, by default 2,000,000.
- **Witness:**
  - `target`: the setting;
  - `steps`: the `FountainMove`s, plus `stepCount`;
  - `changedSlots`;
  - `raisingSettings`: a count, at most 1,000,000, so it never saturates;
  - `isUnique` and `work`;
  - `contrast`: a move with its reason, or `noContrast`;
  - `certificate`, or nil.
- **Constraint numbering:** crowns 0 … C − 1, lids C … C + K − 1, the pump C + K, as R03-G07-01.
- **Replay digest:** the hex SHA-256 over the fingerprint lines, each 64 hex characters followed by LF.

Impossible states, each refused or never produced:

- a witness step the puzzle refuses, or a witness whose count differs from the step count from the start to the
  target;
- a contrast that still rises, or one the puzzle refuses;
- a verdict produced past the budget;
- a dead end that contains a solution, or a certificate that does not tile the setting space;
- a uniqueness claim with a raising count other than 1;
- a solution beyond the pump.

### Key Entities

- **Solve request:** level, start and budget.
- **Solver result:** `solved`, `trivial`, `unsolvable` or `undecided`.
- **Witness:**
  - target and steps, with the step count and changed slots;
  - raising count and uniqueness;
  - work, contrast and certificate.
- **Constraint:** a crown, a lid or the pump.
- **Replay digest:** a hex string.

## Success Criteria *(mandatory)*

- **SC-R03G0702-001**: For every R03-G07-01 fixture and counterexample level, and for at least 20 small fixed levels,
  every witness replays to `solved` where the budget and flag allow. Its step count and raising count equal a brute
  force in 100% of cases.
- **SC-R03G0702-002**: The pruning search equals a plain enumeration on 100% of the small levels.
- **SC-R03G0702-003**: The budget is honoured:
  - 1 over-budget level gives `undecided`, with work equal to the counted nodes;
  - the same level with an ample budget gives its result;
  - `r03-g07-cx-pump` and `r03-g07-cx-pump-forgotten` give `unsolvable`.
- **SC-R03G0702-004**: Every certificate of the small levels is accepted and proves the brute-force count. 3 tampered
  certificates are refused. At least 1 unique and 1 multi-solution level are proven as such.
- **SC-R03G0702-005**: Every reported contrast's reason equals the judgement's reason for the contrast setting. On
  every fixture with witness steps + 1 < budget that is not `certifiedImpossible`, a commit gives exactly
  `blocked(reason)`. `noContrast` is proven on 1 level.
- **SC-R03G0702-006**: The replay digest of a fixed 20-action list matches a pinned value on 3 of 3 platforms (host and
  the iOS 27.2 and 26.5 simulators), and 1 changed action changes it.
- **SC-R03G0702-007**: `PuzzleValidator.certify` agrees with the solver (valid, with shortest equal to the step count)
  on at least 5 small levels. At least 4 invalid inputs are refused with `r3-g07.solver`.
- **SC-R03G0702-008**:
  - The host and simulator tests pass, and the CI job runs them.
  - The VisualCore API baseline changes only by a lifted shared piece, if the audit finds one.
  - Every R03-G07-01 pin is unchanged.
  - The reference regression passes 7 of 7.

## Replay, invalid actions, UI and limits

- **Replay strategy:** the solver is a pure function of level, start and budget. The replay digest is pinned on the
  host and both simulators, so it is equal across launches.
- **Invalid action:** an invalid request is refused with a typed error, and nothing is computed. Invalid play actions
  keep R03-G07-01's typed rejections and cues; the replay digest records the unchanged state after each one.
- **UI behaviour:** none in this feature. Hints (R03-G07-07) will use the witness and the contrast.
- **Code-only art acceptance:** this feature draws nothing. GL screenshots start with the scene and look features
  (R03-G07-04 and R03-G07-05).
- **Limits:**
  - the default work budget is 2,000,000 nodes;
  - certificates hold up to 65,536 entries;
  - test levels stay small, so that each test class runs in under 30 seconds locally (measured, not asserted on CI).

## Counterexamples (real cases the solver must catch)

1. **The mode dial without wrap.** A solver that counts mode steps forward only, or without wrapping over the allowed
   list, reports 4 steps for `r03-g07-fx-small` (mode 1 → 2 → 3) where 3 suffice (mode 1 back to 3 in one step). The
   comparison with `PuzzleValidator`'s shortest solution catches it.
2. **The pump forgotten.** A solver that judges crowns and lids only accepts settings whose Σ |level| overruns the
   pump, which no play reaches. None of R03-G07-01's levels has such a setting, so this feature adds the small level
   `r03-g07-cx-pump-forgotten` (R 8, L 2, pump 2; two amplitude slots of modes 1 and 2 starting at level 0; crowns
   (0, 2,944 … 3,200) and (1, 2,844 … 2,972); no lid). Its only raising setting is mode 1 at +2 with mode 2 at +1
   (heights 3,072 and 2,908 at rings 0 and 1), which draws 3 from a pump of 2, so the level is unsolvable (checked
   2026-12-06 by a plain enumeration of all 25 settings). A pump-blind solver reports a 3-step witness. The brute force
   over settings within the pump and the certificate checker's `solves` (which includes the pump) catch it.
3. **A greedy or careless bound, a budget cut or a lost branch mistaken for proof.** A prefix bound that treats the
   unassigned slots as 0 instead of their height interval prunes the only raising setting of
   `r03-g07-cx-greedy`: with slot 0 at mode 3 level +2 and slot 1 taken as 0, ring 0 reads 2,048, below the crown's
   2,944, so the branch that needs slot 1 at +1 is cut. Stopping at the budget, or skipping a branch, and then reporting "unique" or "unsolvable"
   would certify a bad level. The pruning versus plain comparison catches the first; `undecided` is a distinct
   result, and the certificate checker refuses a gap in the tiling.

## Rejection as a duplicate

The feature is rejected in any of these cases:

- `BesselFountainCore` already has a solver;
- the feature would add a second search, certificate, fingerprint chain, replay loop or ring arithmetic beside the
  shared pieces;
- it would add a second prefix judgement beside the basin's `firstViolation` and `violates`.

None of these holds (checked 2026-12-06: `BesselFountainCore` holds the level, basin, play and puzzle only). This
feature adds no second judge and no second puzzle contract.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass. The simulator tests pass with the replay digest on both runtimes.
- The API baseline is updated if a shared piece is lifted, and every R03-G07-01 pin is unchanged.
- The reference regression passes in two chunks, and the gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/BesselFountain/Core/BesselFountainSolver.swift`: the variables, the search, the
  witness, the step order, the contrast and the errors.
- `Packages/ExperiencesRound03/BesselFountain/Core/BesselFountainReplay.swift`: the replay digest, the witness and
  certificate checkers, and the R03-F07 parts.
- Edits: `BesselFountainPuzzle.swift` gets `isBoard(_:)` (FR-R03G0702-007).
- Tests: `BesselFountainSolverTests.swift` and `BesselFountainReplayTests.swift` in `BesselFountain/CoreTests/`.
- A shared VisualCore file and its tests only if the reuse audit of the plan finds a game-free piece.

## Assumptions

- Every setting within the pump is reachable from the start by the order of clarification 4, so the step count of
  clarification 3 is the true fewest-moves distance. The plan states the argument and the tests check it against
  `PuzzleValidator` on small levels.
- Curriculum caps, such as settings per band, solver depth per world and certificate size, are R03-G07-03's rules,
  not solver limits.
- **Traceability:** builds on R03-G07-01 (the rules, basin, play and puzzle contract; pass 2026-12-06), on R03-G03-02
  (the shared search, certificate and chain; pass 2026-12-03) and on R03-G06-02 (the shared replay loop and the result
  shape; pass 2026-12-05).
- **Source provenance:** round3.md (the Bessel Fountain design: radial wave modes raising a fountain into a target
  sculpture, the solver basis "bounded integer-frequency enumeration + adaptive swept-segment collision", the
  machine-readable witness with its digest and the contrasting invalid action for negative tests).
