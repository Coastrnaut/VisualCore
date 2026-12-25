# Feature Specification: R03-G10-02 — Standing Wave Garden: deterministic solver, proof and replay

**Feature Branch**: `r03-g10-02-deterministic-solver-proof-and-repl` (spec directory only; work on `main`)

**Created**: 2026-12-24

**Status**: Draft

**Ledger gate**: R03-G10-02 (migration ledger, game feature of experience R03-G10) · FR-R03G1002-###,
SC-R03G1002-###, T-R03G1002-###

**Input**: the archived R03-G10-02 `/speckit-specify` prompt with the canonical overrides of the invocation. Feature
contract: "Make solver produce machine-checkable win witness and rejection cases; replay hash equal across process
launches." Solver basis: "bounded integer-frequency enumeration + adaptive swept-segment collision".

Canonical overrides:

- **Packaging (ADR-0009).** This feature extends `StandingWaveGardenCore` in `Packages/ExperiencesRound03` (R03-G10-01,
  pass 2026-12-24) and adds no app target. Levels and their curriculum are R03-G10-03's work. This feature works on
  any valid level, including the ten fixed levels of R03-G10-01.
- **Device-only items:** none (pure logic). **Owner-only items:** none. No device work before ImplementationLock-100.
- **Shared features used (all committed):**
  - R03-G03-02 (`ProductSearch`, `ProductRefutation`, `RefutationChecker`, `FingerprintChain` in
    VisualCoreSimulation): the search, its certificate and the chain under the replay digest.
  - R03-G07-02 (`CheapestSolution`, `PuzzleContrast` in VisualCoreSimulation): the keeper of the cheapest solution
    and the contrast search.
  - R03-G06-02 (`PuzzleReplay` in VisualCoreSimulation): the replay digest of a play over actions and the state a
    `PuzzleRules` reaches by a move list.
  - R03-F07 (`LevelWitness`, `LevelPipeline`): the witness is shaped so that R03-G10-03 can store it.
  - R02-F23 (`PuzzleValidator`): an independent check of small levels through `StandingWaveGardenPuzzle`.
  - R03-G04-02 and R03-G09-02 (`RingTurns.distance`, `plan`, `costRows`, `steps` in VisualCoreMath): the fewest steps
    and their direction on a mode dial, which wraps over its bed's sorted allowed modes.
  - R03-G10-01: the level, the field (`variables`, `domain`, `setting(_:values:)`, `constraintCount`,
    `firstViolation(_:prefix:)`, `violates(_:prefix:constraint:)`, `judge`, `physicalJudge`, `stepped`, `dialSteps`),
    the play (`StandingWaveGardenPlay`, `StandingWaveGardenAction`, `Outcome`, `fingerprint`) and the puzzle contract
    (`StandingWaveGardenPuzzle`, `Move`), with the shared `IntervalModes` and `CyclicProfile.meets` under the field.
- **Reuse (owner ruling of 2026-12-03).** Every piece above is used unchanged. The sound and exact prefix judgement the
  search needs already exists in the field (R03-G10-01), and so does the dial distance (`dialSteps`). No second judge,
  no private keeper and no private contrast loop is written. Unlike Polar Waveglass, a wall dial does not wrap: it
  moves along its sorted allowed positions and stops at both ends (R03-G10-01 decision 5). The cost rows and the step
  expansion therefore mix a ring (modes) and a line (walls). `RingTurns.costRows` and `steps` cover only rings; the
  game-free line form is lifted into VisualCoreMath beside them as `wraps:` overloads (clarify session).
- **Model:** R03-G09-02 (Polar Waveglass's solver, pass 2026-12-11) supplies the result shape: a witness of fewest
  moves, a refutation certificate as the uniqueness proof, a contrast and a replay digest. In the source's words the
  solver is a "bounded integer-frequency enumeration": the variables are the adjustable beds' whole modes (the
  frequencies) and the adjustable walls' whole positions (the boundary lengths), enumerated within a work budget. The
  "adaptive swept-segment collision" of the source is R03-G10-01's exact swept-interval thorn test (a seed's rise from
  rest sweeps min(0, h) … max(0, h)), judged on full settings and on every prefix that fixes the seed's place and mode.

## Product meaning

For any level, the solver answers whether the walls and modes can be set so that every seed sits in its socket and
no seed's rise brushes a thorn. If they can, it returns:

- the setting a player reaches with the fewest dial steps, and the steps themselves;
- how many settings solve the level, and whether the solving setting is unique.

It also returns two things a checker can verify without trusting the solver. The first is a proof of the solution
count, including that no other setting solves. The second is one tempting wrong step from the solution that the field
rejects, with its reason. Replaying any list of actions gives a hash that is the same in every process and on every
platform.

## Clarifications

### Session 2026-12-24 (specify; decisions recorded autonomously)

- Q: What are the search variables and their values? → A: `StandingWaveGardenField.variables(level)`: the adjustable
  dials in garden order (`bed0.mode`, `wall0.position`, `bed1.mode`, …; R03-G10-01 clarification 3). A variable's
  values are `StandingWaveGardenField.domain(level, dial)`: the bed's sorted allowed modes or the wall's sorted
  allowed positions. A value is an index into that list, and `setting(level, values:)` turns a full value vector into
  a setting. Fixed dials are not variables. The number of settings is at most 1,000,000 by R03-G10-01's level rule.
- Q: What are the constraints, and how does a branch end? → A: The field's own numbering (R03-G10-01): constraint s is
  seed s's socket, constraint `seeds + t` is thorn t (`constraintCount`). At every prefix, the root included, the
  search asks `StandingWaveGardenField.firstViolation(level, prefix:)`. On a partial prefix it judges only a seed whose
  place is fixed and, in a bed, whose bed's mode is decided, so its height is exact; such a judgement holds for every
  completion. On a full prefix it is exact and nil exactly when the setting solves. So a dead end never contains a
  solving setting. The judgement is the physical one (`certifiedImpossible` plays no part), so the search proves or
  disproves the flag.
- Q: Which cost does the witness minimise? → A: The **step count** `StandingWaveGardenField.dialSteps(level, from:
  start, to: target)`: for each bed, `RingTurns.distance` between the mode indices on its ring of allowed modes; for
  each wall, the difference of the position indices (no wrap). Every dial step costs one move. Ties go to the fewest
  changed variables, then to the lexicographically smallest value vector, exactly as `CheapestSolution` keeps them
  when solutions are recorded in odometer order.
  - Every step toward a target is legal: a mode wraps on its ring, a wall step toward a target inside the allowed list
    never passes an end, and walls never meet (R03-G10-01 decision 5). Steps of different dials commute, so the step
    count is the fewest moves of the level. The tests check this against `PuzzleValidator` and a breadth-first count on
    small levels.
- Q: In which order are the witness steps listed? → A: Variable by variable in `variables` order: a mode's steps from
  `RingTurns.plan` between the start and target indices (+1 on a tie, so half-way round turns forward); a wall's
  steps all +1 when the target index is larger, all −1 when smaller. The puzzle accepts every step.
- Q: What is the proof? → A: The shared `ProductRefutation` of the search. The checker's judgements come from the
  field's public rules only: "does this prefix violate constraint c" is `violates(level, prefix:, constraint:)`; "is
  this full setting solved" is `firstViolation(level, prefix: values) == nil`. The certificate is kept up to 65,536
  entries. Past that the result keeps its verdict and counts, and `certificate: nil` says the proof was not kept.
- Q: Which wrong step is the rejection case? → A: `PuzzleContrast.first(StandingWaveGardenPuzzle(level:), from:
  target, reason:)` with the reason the physical judgement of the result (nil when `solved`): the first move of the
  puzzle's fixed move order (each variable +1 then −1) that the puzzle applies and whose setting does not solve, with
  that judgement (`seedOutsideSocket` with the seed and its exact height, or `thornSnagged` with the swept interval). A
  wall step past an end is not applied and so is skipped. The result says there is no contrast when every applied step
  from the target still solves.
- Q: Which existing level shows an impossibility proof? → A: counterexample 1 of R03-G10-01 (`r03-g10-cx-one-mode`):
  none of its 10 settings solves, and it carries `certifiedImpossible`. The solver must return `unsolvable` with a
  certificate the checker accepts, which proves the flag honest. `r03-g10-cx-thorn` (675 settings, none solves) is the
  second.
- Q: Which start settings does the solver accept? → A: Exactly the boards of the level: one position per wall and one
  mode per bed, each in its allowed list (so every fixed dial at its level value). This is exactly where
  `dialSteps(level, from: level.startSetting, to: start)` is defined, so a new public
  `StandingWaveGardenPuzzle.isBoard(_:)` (proposal) states the rule through it and adds no second check. Verification
  always starts from the level's start setting; a solve from another start serves queries only, such as hints.
- Q: What are the public names and errors? → A: Mirroring R03-G09-02 (proposal):
  - `StandingWaveGardenSolver.solve(_:start:budget:) throws(GardenSolverError) -> GardenSolverResult`, with
    `defaultBudget` 4,000,000, `maxBudget` 100,000,000 and `certificateLimit` 65,536;
  - `GardenSolverError.budget(Int)` and `.start(String)`, reason code `r3-g10.solver`, budget checked first;
  - `GardenSolverResult`: `solved(GardenWitness)`, `trivial(GardenWitness)`, `unsolvable(work:certificate:)`,
    `undecided(work:)`;
  - `GardenWitness` (`target`, `moves`, `changedVariables`, `solutionCount`, `work`, `contrast`, `certificate`,
    `contradictsFlag`, plus the computed `moveCount` and `isUnique`) and `GardenContrast(move:reason:)`, with
    `contrast` nil when there is none;
  - `StandingWaveGardenReplay`: `digest(_:actions:)`, `actions(for:)`, `verify(_:witness:)`,
    `verifyCertificate(_:_:)` and `pipelineParts(_:)`.
- Q: How are witness steps played, given the move budget and the impossibility flag? → A:
  `StandingWaveGardenReplay.actions(for:)` turns move i (0-based) into `.step(control: move.dial.controlID,
  direction:, tick: i + 1)`, then `.commit(tick: n + 1)`. The play ends `solved` exactly when n ≤ the level budget and
  the level is not `certifiedImpossible`; past the budget the play refuses step n + 1 with `budgetExhausted`, and a
  `certifiedImpossible` level ends its commit `impossible`. `verify` returns false in both cases, while the puzzle
  check of the moves (`PuzzleReplay.replayed` reaching the target, `physicalJudge` solved) still runs.
  `contradictsFlag` is true exactly for a solved or trivial result on a `certifiedImpossible` level.
- Q: Which categories of the prompt do not apply? → A: Camera and gesture timing, geometry, normals, shading,
  persistence, the level catalog, renderer fallback paths and D3 resource caps belong to R03-G10-03 … 08 and the
  device campaign; this feature is pure CPU logic with no stored state. Its only resource bounds are the work budget
  and the certificate limit, both fixed above.

### Session 2026-12-24 (clarify; resolved autonomously from the committed code)

The answers below were read from the committed sources: `RingTurns.distance`, `plan`, `costRows(from:sizes:) ->
[[Int]]?` and `steps(from:to:sizes:) -> [(index: Int, delta: Int)]?` (VisualCoreMath); `ProductSearch.run`,
`RefutationChecker.verify`, `CheapestSolution(start:costs:)`, `PuzzleContrast.first(_:from:reason:)`,
`PuzzleReplay.digest(from:actions:apply:fingerprint:)` and `replayed(_:moves:from:)` (VisualCoreSimulation); the model
`PolarWaveglassSolver` and `PolarWaveglassReplay` (R03-G09-02); and in `StandingWaveGardenCore`:
`StandingWaveGardenField.variables`, `domain`, `setting(_:values:) -> GardenSetting?`, `constraintCount`,
`firstViolation(_:prefix:) -> Int?`, `violates(_:prefix:constraint:) -> Bool`, `physicalJudge`, `dialSteps(_:from:to:)
-> Int?`, `StandingWaveGardenPuzzle` (`moves(in:)`, `apply(_:to:)`, `isSolved(_:)`, `Move(dial:direction:)`),
`GardenDial.controlID` and `init?(controlID:)`, `StandingWaveGardenAction.step(control:direction:tick:)`,
`.commit(tick:)`, `StandingWaveGardenPlay(level:)`, `apply(_:) -> Result<Outcome, ActionRejected>` and `fingerprint`.

- Q: How are the mixed ring and line costs and steps shared, given that `RingTurns.costRows` and `steps` wrap every
  dial? → A: The non-wrapping form is game-free (any dial that stops at its ends: a wall here, offsets and sliders in
  later games), so by the owner's reuse rule it is lifted into VisualCoreMath as overloads beside the ring forms
  (proposal): `RingTurns.costRows(from:sizes:wraps:) -> [[Int]]?` and `RingTurns.steps(from:to:sizes:wraps:) ->
  [(index: Int, delta: Int)]?`. Entry v with `wraps[v]` true behaves exactly as the ring form; with `wraps[v]` false
  the cost is |i − start[v]| and the steps are all +1 or all −1, never past an end. Both return nil, never trap, when
  the lists differ in length, a size is below 1 or an index lies outside its range. With every `wraps` true they
  equal the existing forms on every input of the tests. `///` docs, API baseline lines and tests come with them. This
  solver passes `wraps[v]` true for a mode and false for a wall.
  - Rejected: a solver-private line loop (the reuse rule); a separate `LineSteps` type (the solver would merge two row
    lists by hand, a private loop again); changing the existing ring forms (completed work stays completed).
- Q: How does the search call the field, and what does the certificate checker judge? → A: The search's
  `violated(prefix)` is `StandingWaveGardenField.firstViolation(level, prefix: prefix)` directly: its prefix is
  already a list of domain indices in `variables` order, and it reads no start value on a partial prefix, so the search
  does not depend on the start; only the costs do. The domain sizes are `domain(level, v).count` per variable. The
  checker's `violates(prefix, c)` is `violates(level, prefix:, constraint: c)` for a prefix no longer than the variable
  count, and `solves(values)` holds exactly when `values.count` equals the variable count, `setting(level, values:)`
  exists and `firstViolation(level, prefix: values)` is nil; a certificate whose domain sizes differ from the level's
  is refused before any check.
  - Rejected: a second, solver-private judgement.
- Q: How is the start given and refused, and how is a start value turned into an index? → A: `start: GardenSetting? =
  nil` (nil means the level's start). The budget is checked first (`.budget(n)`), then `isBoard` (`.start("board")`),
  then each variable's start value is looked up in its domain; for a board every lookup succeeds. A test-only internal
  entry judges only full settings (the plain enumeration of SC-R03G1002-002).
- Q: How does the result say there is no contrast, and how is a wall stop skipped? → A: `contrast: GardenContrast?` is
  nil exactly when every move of the puzzle's move list that `apply` accepts from the target still solves.
  `PuzzleContrast.first` already skips a move whose `apply` is nil, so a wall step past an end is never a contrast and
  no extra rule is written. Before a witness is built, the kept setting is judged again by `firstViolation` and
  `physicalJudge`; a disagreement would be reported `undecided`, never as a wrong witness.
- Q: How is the replay digest formed, and what are the pipeline parts? → A: `PuzzleReplay.digest(from:
  StandingWaveGardenPlay(level:), actions:, apply:, fingerprint:)` with `apply` calling `StandingWaveGardenPlay.apply`
  and ignoring its result, and `fingerprint` the play's `fingerprint`; the digest is SHA-256 lowercase hex (64
  characters). `pipelineParts(_:)` returns the witness moves, the move count and the work, the R03-F07 `LevelWitness`
  parts. The pinned 20-action list on `r03-g10-fx-small` mixes accepted steps, a refused fixed-dial or wall-stop step,
  a stale tick, undo, redo, restart and commits.
- Not applicable here (owner delegation): camera and gesture timing, geometry, normals, shading, persistence, the
  level catalog, renderer fallback paths and D3 resource caps (R03-G10-03 … 08 and the device campaign).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every solvable level has a minimal, checkable witness (Priority: P1)

The engineer asks the solver for a level's witness. Within a work budget, the solver searches the walls and modes and
returns the target setting, the step list from the start of minimal length, and the number of solving settings. A
checker replays the steps through the play, commits, and confirms `solved` without using the solver.

**Why this priority**: the curriculum (R03-G10-03) and the hints (R03-G10-07) need a proven solution for every level.

**Independent Test**: on every R03-G10-01 fixed level and on at least 20 small fixed levels, every witness replays to
`solved` (within the level budget, not `certifiedImpossible`), and its step count and solution count equal an
independent brute force over all settings judged with the public judgement only. Its step count equals
`PuzzleValidator`'s shortest solution.

**Acceptance Scenarios**:

1. **Given** the certified fixture `r03-g10-fx-small` (walls 8 and 16, modes 1, 1, 1), **When** the solver runs,
   **Then** the target is walls 9 and 17 with modes 3, 1, 2, the steps are bed0.mode −1, wall0.position +1,
   wall1.position +1, bed2.mode +1 (4 steps), the solution count is 1 and the steps, played and committed, end in
   `solved`.
2. **Given** `swg-rest` (two solving settings), **When** the solver runs, **Then** it returns the setting wall 10 with
   modes 2, 2 (2 steps), solution count 2, not unique: the other solution (modes 4, 2) is also 2 steps away and loses
   on the value vector.
3. **Given** a level with no solving setting, **Then** the solver returns `unsolvable` with the work spent and a
   certificate, never a wrong witness.

### User Story 2 - The search prunes by sockets, backtracks and fails closed (Priority: P1)

The search never runs unbounded. Its work budget is counted in visited search nodes. At every prefix the field's
prefix judgement is asked, and a branch that every completion fails is abandoned. A search that would exceed the
budget returns `undecided` with the work spent; it is never reported as solvable or unsolvable on partial evidence.

**Why this priority**: an unbounded or unsound search could ship an unsolvable level or hang the compiler.

**Independent Test**: a level that needs more work than a small budget returns `undecided`, and with an ample budget
it returns its result; the reported work equals the counted nodes. On every small level the pruning search and a plain
enumeration give identical witness, counts and verdict.

### User Story 3 - Uniqueness and impossibility are proven, not asserted (Priority: P1)

Every decided level within the certificate limit gets a refutation certificate in its result. The shared checker
re-verifies it from the level alone and confirms the solution count: 1 for a unique level, 0 for an unsolvable one
such as `r03-g10-cx-one-mode` or `r03-g10-cx-thorn`.

**Why this priority**: a claimed unique or impossible level that is not is a defect a player can meet.

**Independent Test**: every certificate of the small levels is accepted and its count equals the brute force; three
tampered certificates are refused (a dead end that some completion solves, a gap, and a listed solution that does not
solve).

### User Story 4 - Each level carries a rejection case (Priority: P1)

For a solvable level the solver returns one contrasting step from the witness target. The field judges it as not
solving and the solver gives the reason a commit would report (a seed outside its socket with its exact height, or a
brushed thorn with the swept interval), so that tests and hints can show "this nearly blooms, but…".

**Why this priority**: the feature contract asks for rejection cases next to every witness.

**Independent Test**: for each solvable fixture with witness steps + 1 ≤ budget that is not `certifiedImpossible`,
play the witness, then the contrast, then commit: the outcome is exactly the failed commit with the reported reason.
On every other fixture the reason equals the physical judgement of the contrast setting. On `r03-g10-fx-small` the
contrast is bed0.mode +1 (mode 3 wraps to 1) with `seedOutsideSocket(seed: 0, height: 18)`.

### User Story 5 - Replays hash identically across launches and platforms (Priority: P2)

Any action list replayed on a level gives a replay digest: the shared fingerprint chain over the play state before the
first action and after each action, through `PuzzleReplay`. The digest is the same in every process launch and on
every platform, and a changed action changes it.

**Why this priority**: replays back the curriculum's witness files and the regression suites; P2 because the kernel's
fingerprints are already pinned.

**Independent Test**: the digest of a fixed 20-action list on `r03-g10-fx-small` equals a pinned constant on the host
and both simulators, and one changed action gives a different digest.

### Edge Cases

- **The start already solves:** R03-G10-01 does not refuse such a level at load (`swg-still` has one setting, which
  solves). The result is then `trivial`, with 0 steps and no contrast (no move exists). Refusing trivial levels is a
  curriculum rule (R03-G10-03).
- **Ties:** clarification 3 decides them: step count, then changed variables, then lexicographic values (`swg-rest`).
- **A mode at half its ring** (an even list, distance half its length): `RingTurns.plan` turns +1, so the witness is
  fixed. A two-mode bed always turns +1.
- **A wall at an end of its list:** its step past the end is refused by the puzzle (`wallStop` in the play). The
  witness never contains such a step, and the contrast search skips it.
- **A seed that changes bed** when a wall passes it: the field judges it only once the walls around it are decided,
  so the search stays sound.
- **A seed on a wall** rests at height 0 whatever the modes (R03-G10-01 decision 4); its socket decides at the prefix
  that fixes the wall.
- **`certifiedImpossible` levels** are searched on the physical judgement like any level. `unsolvable` with a
  certificate proves the flag honest; a witness on such a level proves the flag false, and the result carries it, so
  that R03-G10-03 refuses the level.
- **A level that fails at the root:** a seed resting on a fixed wall (height 0) whose socket excludes 0, or a seed in
  a bed with a fixed mode and fixed walls outside its socket, is judged before any variable is chosen; the result is
  `unsolvable` after 1 node, with a one-entry certificate.
- **A level with no adjustable dial** has one setting and no variables: the result is `trivial` or `unsolvable` after
  one node.
- **A witness longer than the level budget:** the solver reports the true minimum; the play refuses the step after the
  budget with `budgetExhausted`, so the witness checker returns false.
- **Work budget limits:** a budget of 0 or below, or above 100,000,000, is refused. The default is 4,000,000 nodes,
  which covers every legal level without pruning: with at most 1,000,000 settings and every domain at least 2 values,
  a full enumeration visits fewer than 1 + 2 · 1,000,000 nodes.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G1002-001**: The solver MUST search the variables of clarification 1 depth first in `variables` order with
  values in domain order (odometer order), through the shared `ProductSearch`.
- **FR-R03G1002-002**: The search MUST be exact: it asks `firstViolation(level, prefix:)` at every prefix, the root
  included, abandons exactly the branches that call reports, and counts every solving full setting.
- **FR-R03G1002-003**: The witness MUST minimise the step count of clarification 3 from the start (mode distance on
  its ring, wall distance on its line), with ties broken by fewest changed variables and then the lexicographically
  smallest value vector, kept by the shared `CheapestSolution`.
- **FR-R03G1002-004**: The witness MUST list its steps as puzzle moves in the order of clarification 4, and every step
  MUST be accepted by `StandingWaveGardenPuzzle.apply`; no wall step passes an end of its list.
- **FR-R03G1002-005**: The solver MUST be bounded by a work budget counted in visited search nodes (the root and every
  prefix extended), and MUST return `undecided(work:)` when the budget runs out before the search ends.
- **FR-R03G1002-006**: Results MUST be `solved(witness)`, `trivial(witness)`, `unsolvable(work:, certificate:)` or
  `undecided(work:)`; the witness carries the target, moves, changed variables, solution count, work, contrast,
  certificate and `contradictsFlag` (clarification 9).
- **FR-R03G1002-007**: The puzzle MUST expose the board rule of clarification 8 (`StandingWaveGardenPuzzle.isBoard`),
  and the solver MUST refuse a start that is not a board before any work.
- **FR-R03G1002-008**: For a solved or trivial witness the solver MUST report the contrast of clarification 6 through
  the shared `PuzzleContrast`, or no contrast (nil) when none exists.
- **FR-R03G1002-009**: A witness checker MUST re-verify a witness from the level's start setting using only the public
  rules: the puzzle accepts every step, the target is reached and `physicalJudge` is `solved`; and the play over the
  witness actions plus a commit ends `solved` exactly when the steps fit the level budget and the level is not
  `certifiedImpossible`.
- **FR-R03G1002-010**: A replay digest MUST hash the play's state fingerprint before the first action and after each
  action through the shared `PuzzleReplay` and `FingerprintChain`, refused actions included (their state is
  unchanged).
- **FR-R03G1002-011**: Every input MUST be validated before any work: a work budget outside 1 … 100,000,000 or a start
  that is not a board is refused with a typed `ReasonCodedError` (reason code `r3-g10.solver`).
- **FR-R03G1002-012**: The witness MUST convert to the R03-F07 shape (solution moves, shortest, explored), and
  `PuzzleValidator.certify` MUST agree with it on small levels (valid, shortest equal to the step count).

### Input schema (proposal)

| Field | Type | Rule |
|---|---|---|
| `level` | `StandingWaveGardenLevel` | any valid level (R03-G10-01) |
| `start` | `GardenSetting` | a board of the level (clarification 8); default the level's start |
| `budget` | integer | work budget in nodes, 1 … 100,000,000; default 4,000,000 |
| `actions` (replay) | `[StandingWaveGardenAction]` | any list; refused actions are recorded as unchanged states |
| `witness` (checker) | solver witness | checked against the level's start only |
| `certificate` (checker) | `ProductRefutation` | checked against the level alone |

### Key Entities

- **Witness**: the target setting, the steps, the changed variables, the solution count, the work, the contrast, the
  certificate and the flag contradiction.
- **Contrast**: one puzzle move from the target and the judgement it earns.
- **Certificate**: the shared refutation over the variables' domains.
- **Replay digest**: the fingerprint chain over a play.

## Success Criteria *(mandatory)*

- **SC-R03G1002-001**: For every one of the 10 R03-G10-01 fixed levels and at least 20 small fixed levels (each at most
  4,096 settings), the verdict, step count and solution count equal an independent brute force, and every witness
  passes the checker. The predictions of the independent model (2026-12-24) for the fixed levels are:

  | Level | Settings | Verdict | Steps | Solutions |
  |---|---|---|---|---|
  | `r03-g10-fx-small` | 675 | solved | 4 | 1 |
  | `r03-g10-cx-one-mode` | 10 | unsolvable | — | 0 |
  | `r03-g10-cx-one-mode-tuned` | 20 | solved | 3 | 1 |
  | `r03-g10-cx-thorn` | 675 | unsolvable | — | 0 |
  | `swg-still` | 1 | trivial | 0 | 1 |
  | `swg-trough` | 15 | solved | 1 | 1 |
  | `swg-narrow` | 24 | solved | 3 | 1 |
  | `swg-three` | 200 | solved | 5 | 1 |
  | `swg-rest` | 40 | solved | 2 | 2 |
  | `swg-four` | 118,098 | unsolvable | — | 0 |

- **SC-R03G1002-002**: The pruning search equals a plain enumeration on 100% of the small levels.
- **SC-R03G1002-003**: The budget is honoured: a fixed level returns `undecided` at a budget below its need and its
  result at the default, with the reported work equal to the counted nodes; budgets 0 and 100,000,001 are refused.
- **SC-R03G1002-004**: Every certificate of the small levels is accepted and proves the brute-force count; 3 tampered
  certificates are refused.
- **SC-R03G1002-005**: Every reported contrast's reason equals the physical judgement of the contrast setting; on every
  eligible fixture the play commit after the contrast reports exactly that reason; `swg-still` reports no contrast.
- **SC-R03G1002-006**: The replay digest of a fixed 20-action list matches a pinned value on 3 of 3 platforms (host,
  iOS 27.2 and 26.5 simulators), and one changed action changes it.
- **SC-R03G1002-007**: `PuzzleValidator.certify` agrees with the solver (valid, shortest equal to the step count) on
  every small solvable level with a unique solution, and the step count equals a breadth-first move count.
- **SC-R03G1002-008**: The three counterexamples below are reported exactly as written, and every R03-G10-01 pin is
  unchanged.
- **SC-R03G1002-009**: The `wraps:` overloads equal the ring forms with every `wraps` true, and with `wraps` false
  equal a hand-written line loop, on every start and target of sizes 1 … 6 in lists of 1 entry and on lists of 2 and
  3 entries over sizes 1 … 4 with every mix of wraps; they return nil on each of the 3 bad shapes, and every existing
  `RingTurns` test still passes.

## Replay, invalid actions, UI and limits

- **Replay strategy:** the solver is a pure function of level, start and budget. The replay digest is pinned on the
  host and both simulators, so it is equal across process launches.
- **Invalid action:** an invalid request is refused with a typed error and nothing is computed. Invalid play actions
  keep R03-G10-01's typed rejections and cues (`wallStop`, `fixedDial`, `budgetExhausted`, …); the replay digest
  records the unchanged state after each one.
- **UI behaviour:** none in this feature. Hints (R03-G10-07) will use the witness and the contrast.
- **Code-only art acceptance:** this feature draws nothing. GL screenshots captured from the renderer start with the
  scene and look features (R03-G10-04 and R03-G10-05).
- **Limits:** default work budget 4,000,000 nodes; certificates up to 65,536 entries; test levels stay small, so that
  each test class runs in under 30 seconds locally (measured, not asserted on CI).

## Counterexamples (real cases the solver must catch)

All three were checked by an independent enumeration of every setting on 2026-12-24; the tests repeat that check.

1. **One ringing mode cannot crest at both ends (impossibility certificate).** On `r03-g10-cx-one-mode` every one of
   the 10 settings is refuted: the solver returns `unsolvable` with a certificate that the checker accepts with count
   0, proving its `certifiedImpossible` flag honest. On `r03-g10-cx-one-mode-tuned` (bed 0's modes 1, 2) the solver
   returns a unique witness, wall 8 with modes 2 and 1, 3 steps away (bed0.mode +1, wall0.position +1 twice).
2. **Walls do not wrap.** A level equal to `r03-g10-fx-small` but starting at both ends of the wall lists (walls 6 and
   18, modes 1, 1, 1; budget 12) has the same unique solution, walls 9 and 17 with modes 3, 1, 2. The true step count
   is 6 (bed0.mode −1, wall0.position +1 three times, wall1.position −1, bed2.mode +1). A solver that treated walls as
   rings like modes would claim 5, reaching wall 0's index 3 from index 0 by two −1 steps past the wall stop, which the
   puzzle refuses.
3. **A seed that rises through a thorn brushed it.** On `r03-g10-cx-thorn`, a solver that judged only the final
   heights would return the fixture's solution (walls 9 and 17, modes 3, 1, 2), where seed 1 ends at 22, clear of the
   band 8 … 12. The solver must return `unsolvable`: all 675 settings are refuted (seed 1's socket 20 … 24 can only be
   reached through the band), and the certificate is accepted with count 0.

## Rejection as a duplicate

The feature is rejected in any of these cases:

- `StandingWaveGardenCore` already has a solver;
- it would add a second search, certificate, cheapest-solution keeper, contrast loop, fingerprint chain, replay loop
  or ring arithmetic beside the shared pieces;
- it would add a second prefix judgement, board check or dial distance beside the field's `firstViolation`,
  `violates` and `dialSteps`;
- the lifted `wraps:` overloads would duplicate an existing shared function (none exists on 2026-12-24: `RingTurns`
  holds `distance`, `plan`, `wrapped`, `stepped`, `costRows`, `steps` and `holds`, all for rings).

None of these holds (checked 2026-12-24: `StandingWaveGardenCore` holds the level, field, play and puzzle only).

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass; the simulator tests pass with the replay digest on both runtimes.
- The API baseline is updated if a shared piece changes, and every R03-G10-01 pin is unchanged.
- The reference regression passes in two chunks, and the gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/StandingWaveGarden/Core/StandingWaveGardenSolver.swift`: the search, the witness, the
  step order, the contrast, the results and the errors.
- `Packages/ExperiencesRound03/StandingWaveGarden/Core/StandingWaveGardenReplay.swift`: the replay digest, the witness
  actions, the witness and certificate checkers, and the R03-F07 parts.
- Edit: `StandingWaveGardenPuzzle.swift` gets `isBoard(_:)` (FR-R03G1002-007).
- Edit: `Packages/VisualCore/Sources/VisualCoreMath/RingTurns.swift` (or a `RingTurns+Lines.swift` beside it) gets
  the `wraps:` overloads of the clarify session, with tests in `Packages/VisualCore/Tests/VisualCoreMathTests/` and
  lines in `docs/api/visualcore-public-api.txt`.
- Tests: `StandingWaveGardenSolverTests.swift` and `StandingWaveGardenReplayTests.swift` in
  `StandingWaveGarden/CoreTests/`.

## Assumptions

- Every board is reachable from every other board by single legal steps, so the step count of clarification 3 is the
  true fewest-moves distance; the tests check it against `PuzzleValidator` and a breadth-first count on small levels.
- Curriculum caps, such as settings per band, solver work per world and certificate size, are R03-G10-03's rules, not
  solver limits.
- **Traceability:** builds on R03-G10-01 (the rules, field, play and puzzle contract; pass 2026-12-24), on R03-G03-02
  (the shared search, certificate and chain; pass 2026-12-03), on R03-G06-02 (the shared replay loop; pass
  2026-12-05), on R03-G07-02 (the shared keeper and contrast search; pass 2026-12-06) and on R03-G09-02 (the result
  shape and the ring cost helpers; pass 2026-12-11).
- **Source provenance:** round3.md (the Standing Wave Garden design: change boundary lengths so growing peaks lift
  tiny seeds into sockets, the solver basis "bounded integer-frequency enumeration + adaptive swept-segment
  collision", a machine-checkable win witness, rejection cases and a replay hash equal across launches).
