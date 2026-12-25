# Feature Specification: R03-G11-02 — Sinewave Sculptor: deterministic solver, proof and replay

**Feature Branch**: `r03-g11-02-deterministic-solver-proof-and-repl` (spec directory only; work on `main`)

**Created**: 2026-12-25

**Status**: Draft

**Ledger gate**: R03-G11-02 (migration ledger, game feature of experience R03-G11) · FR-R03G1102-###,
SC-R03G1102-###, T-R03G1102-###

**Input**: the archived R03-G11-02 `/speckit-specify` prompt (round3.md line 11908) with the canonical overrides of the
invocation. Feature contract: "Make solver produce machine-checkable win witness and rejection cases; replay hash
equal across process launches." Solver basis: "bounded integer-frequency enumeration + adaptive swept-segment
collision".

Canonical overrides:

- **Packaging (ADR-0009).** This feature extends `SinewaveSculptorCore` in `Packages/ExperiencesRound03` (R03-G11-01,
  pass 2026-12-24) and adds no app target. Levels and their curriculum are R03-G11-03's work. This feature works on
  any valid level, including the fixed levels of R03-G11-01's tests.
- **Device-only items:** none (pure logic). **Owner-only items:** none. No device work before ImplementationLock-100.
- **Faster gates.** Started on 2026-12-25 while R03-G10-03's record waits for a hosted CI runner; nothing here
  depends on R03-G10-03.
- **Shared features used (all committed):**
  - R03-G03-02 (`ProductSearch`, `ProductRefutation`, `RefutationChecker`, `FingerprintChain` in
    VisualCoreSimulation): the search, its certificate and the chain under the replay digest.
  - R03-G07-02 (`CheapestSolution`, `PuzzleContrast` in VisualCoreSimulation): the keeper of the cheapest solution
    and the contrast search.
  - R03-G06-02 (`PuzzleReplay` in VisualCoreSimulation): the replay digest of a play over actions and the state a
    `PuzzleRules` reaches by a move list.
  - R03-F07 (`LevelWitness`, `LevelPipeline`): the witness is shaped so that R03-G11-03 can store it.
  - R02-F23 (`PuzzleValidator`): an independent check of small levels through `SinewaveSculptorPuzzle`.
  - R03-G09-02 and R03-G10-02 (`RingTurns.distance`, `plan`, and the mixed forms `costRows(from:sizes:wraps:)` and
    `steps(from:to:sizes:wraps:)` in VisualCoreMath, lifted at R03-G10-02): the fewest steps and their direction on
    a phase dial, which wraps over its sorted allowed phases, and on an amplitude dial, which stops at its ends.
  - R03-G11-01: the level, the loop (`variables`, `domain`, `setting(_:values:)`, `constraintCount`,
    `firstViolation(_:prefix:)`, `violates(_:prefix:constraint:)`, `judge`, `physicalJudge`, `stepped`, `dialSteps`),
    the play (`SinewaveSculptorPlay`, `SinewaveSculptorAction`, `Outcome`, `fingerprint`) and the puzzle contract
    (`SinewaveSculptorPuzzle`, `Move`), with the shared `CyclicProfile`, `CyclicOrder` and `GridBox2` under the loop.
- **Reuse (owner ruling of 2026-12-03).** Every piece above is used unchanged. The sound and exact prefix judgement the
  search needs already exists in the loop (R03-G11-01: reach boxes on a partial prefix, the exact judgement on a full
  one), and so does the dial distance (`dialSteps`). The ring-and-line cost rows and steps already exist since
  R03-G10-02. No second judge, no private keeper and no private contrast loop is written. The search-and-keep step
  that seven solvers repeat is lifted once into VisualCoreSimulation (clarify session) and adopted by Standing Wave
  Garden here.
- **Model:** R03-G10-02 (Standing Wave Garden's solver, pass 2026-12-24) and R03-G09-02 supply the result shape: a
  witness of fewest moves, a refutation certificate as the uniqueness proof, a contrast and a replay digest. In the
  source's words the solver is a "bounded integer-frequency enumeration": the variables are the adjustable harmonics'
  amplitude and phase indices, enumerated within a work budget. The "adaptive swept-segment collision" of the source is
  R03-G11-01's exact edge test: a void is touched when the closed segment between two neighbouring samples meets it,
  not only when a sample lies in it.

## Product meaning

For any level, the solver answers whether the harmonics' amplitudes and phases can be set so that the luminous loop
passes through every window in order and no edge of the loop touches a void. If they can, it returns:

- the setting a player reaches with the fewest dial steps, and the steps themselves;
- how many settings solve the level, and whether the solving setting is unique.

It also returns two things a checker can verify without trusting the solver. The first is a proof of the solution
count, including that no other setting solves. The second is one tempting wrong step from the solution that the loop
rejects, with its reason. Replaying any list of actions gives a hash that is the same in every process and on every
platform.

## Clarifications

### Session 2026-12-25 (specify; decisions recorded autonomously)

- Q: What are the search variables and their values? → A: `SinewaveSculptorLoop.variables(level)`: the adjustable
  dials in harmonic order (`harmonic0.amplitude`, `harmonic0.phase`, `harmonic1.amplitude`, …; R03-G11-01
  clarification 3). A variable's values are `SinewaveSculptorLoop.domain(level, dial)`: the harmonic's sorted allowed
  amplitudes or phases. A value is an index into that list, and `setting(level, values:)` turns a full value vector
  into a setting. Fixed dials are not variables. The number of settings is at most 1,000,000 by R03-G11-01's level
  rule.
- Q: What are the constraints, and how does a branch end? → A: The loop's own numbering (R03-G11-01): constraint 0 is
  the windows in order, constraint 1 + v is void v (`constraintCount`). At every prefix, the root included, the search
  asks `SinewaveSculptorLoop.firstViolation(level, prefix:)`. On a partial prefix it judges only the windows, over
  reach boxes that hold every completion's samples, so a refutation holds for every completion. On a full prefix it is
  exact and nil exactly when the setting solves. So a dead end never contains a solving setting. The judgement is the
  physical one (`certifiedImpossible` plays no part), so the search proves or disproves the flag.
- Q: Which cost does the witness minimise? → A: The **step count** `SinewaveSculptorLoop.dialSteps(level, from: start,
  to: target)`: for each harmonic, the difference of the amplitude indices (no wrap) plus `RingTurns.distance` between
  the phase indices on its ring of allowed phases. Every dial step costs one move. Ties go to the fewest changed
  variables, then to the lexicographically smallest value vector, exactly as `CheapestSolution` keeps them when
  solutions are recorded in odometer order.
  - Every step toward a target is legal: a phase wraps on its ring, and an amplitude step toward a target inside the
    allowed list never passes an end. Steps of different dials commute (R03-G11-01 decision 5), so the step count is
    the fewest moves of the level. The tests check this against `PuzzleValidator` and a breadth-first count on small
    levels.
- Q: In which order are the witness steps listed? → A: Variable by variable in `variables` order, through the shared
  `RingTurns.steps(from:to:sizes:wraps:)` with `wraps` true for a phase and false for an amplitude: a phase's steps by
  `RingTurns.plan` (+1 on a tie, so half-way round turns forward); an amplitude's steps all +1 when the target index
  is larger, all −1 when smaller. The puzzle accepts every step.
- Q: What is the proof? → A: The shared `ProductRefutation` of the search. The checker's judgements come from the
  loop's public rules only: "does this prefix violate constraint c" is `violates(level, prefix:, constraint:)`; "is
  this full setting solved" is `firstViolation(level, prefix: values) == nil`. The certificate is kept up to 65,536
  entries. Past that the result keeps its verdict and counts, and `certificate: nil` says the proof was not kept.
- Q: Which wrong step is the rejection case? → A: `PuzzleContrast.first(SinewaveSculptorPuzzle(level:), from: target,
  reason:)` with the reason the physical judgement of the stepped setting (nil when `solved`): the first move of the
  puzzle's fixed move order (each variable +1 then −1) that the puzzle applies and whose setting does not solve, with
  that judgement (`missedWindow` with the window, or `voidTouched` with the void and the edge). An amplitude step past
  an end is not applied and so is skipped. The result says there is no contrast when every applied step from the
  target still solves.
- Q: Which existing level shows an impossibility proof? → A: counterexample 1 of R03-G11-01 (`r03-g11-cx-order`): none
  of its 24 settings solves, the empty prefix is already refuted, and it carries `certifiedImpossible`. The solver must
  return `unsolvable` with a certificate the checker accepts, which proves the flag honest.
  `r03-g11-cx-extra-windows` (576 settings, none solves) is the second.
- Q: Which start settings does the solver accept? → A: Exactly the boards of the level: one amplitude and one phase per
  harmonic, each in its allowed list (so every fixed dial at its level value). This is exactly where
  `dialSteps(level, from: level.startSetting, to: start)` is defined, so a new public
  `SinewaveSculptorPuzzle.isBoard(_:)` (proposal) states the rule through it and adds no second check. Verification
  always starts from the level's start setting; a solve from another start serves queries only, such as hints.
- Q: What are the public names and errors? → A: Mirroring R03-G10-02 (proposal):
  - `SinewaveSculptorSolver.solve(_:start:budget:) throws(SculptorSolverError) -> SculptorSolverResult`, with
    `defaultBudget` 4,000,000, `maxBudget` 100,000,000 and `certificateLimit` 65,536;
  - `SculptorSolverError.budget(Int)` and `.start(String)`, reason code `r3-g11.solver`, budget checked first;
  - `SculptorSolverResult`: `solved(SculptorWitness)`, `trivial(SculptorWitness)`, `unsolvable(work:certificate:)`,
    `undecided(work:)`;
  - `SculptorWitness` (`target`, `moves`, `changedVariables`, `solutionCount`, `work`, `contrast`, `certificate`,
    `contradictsFlag`, plus the computed `moveCount` and `isUnique`) and `SculptorContrast(move:reason:)`, with
    `contrast` nil when there is none;
  - `SinewaveSculptorReplay`: `digest(_:actions:)`, `actions(for:)`, `verify(_:witness:)`,
    `verifyCertificate(_:_:)` and `pipelineParts(_:)`.
- Q: How are witness steps played, given the move budget and the impossibility flag? → A:
  `SinewaveSculptorReplay.actions(for:)` turns move i (0-based) into `.step(control: move.dial.controlID, direction:,
  tick: i + 1)`, then `.commit(tick: n + 1)`. The play ends `solved` exactly when n ≤ the level budget and the level is
  not `certifiedImpossible`; past the budget the play refuses step n + 1 with `budgetExhausted`, and a
  `certifiedImpossible` level ends its commit `impossible`. `verify` returns false in both cases, while the puzzle
  check of the moves (`PuzzleReplay.replayed` reaching the target, `physicalJudge` solved) still runs.
  `contradictsFlag` is true exactly for a solved or trivial result on a `certifiedImpossible` level.
- Q: Which categories of the prompt do not apply? → A: Camera and gesture timing, geometry, normals, shading,
  persistence, the level catalog, renderer fallback paths and D3 resource caps belong to R03-G11-03 … 08 and the
  device campaign; this feature is pure CPU logic with no stored state. Its only resource bounds are the work budget
  and the certificate limit, both fixed above.

### Session 2026-12-25 (clarify; resolved autonomously from the committed code)

The answers below were read from the committed sources: `RingTurns.costRows(from:sizes:wraps:) -> [[Int]]?` and
`steps(from:to:sizes:wraps:) -> [(index: Int, delta: Int)]?` (VisualCoreMath); `ProductSearch.run(domainSizes:budget:
keepLimit:violated:onSolution:) throws(ProductSearchError) -> ProductSearchOutcome`, `RefutationChecker.verify`,
`CheapestSolution(start:costs:)` with `record`, `best`, `bestCost`, `bestChanged`, `PuzzleContrast.first(_:from:
reason:)`, `PuzzleReplay.digest(from:actions:apply:fingerprint:)` and `replayed(_:moves:from:)`
(VisualCoreSimulation); the model `StandingWaveGardenSolver` and `StandingWaveGardenReplay` (R03-G10-02); and in
`SinewaveSculptorCore`: `SinewaveSculptorLoop.variables`, `domain`, `setting(_:values:) -> LoopSetting?`,
`constraintCount`, `firstViolation(_:prefix:) -> Int?`, `violates(_:prefix:constraint:) -> Bool`, `physicalJudge`,
`stepped`, `dialSteps(_:from:to:) -> Int?`, `SinewaveSculptorPuzzle` (`moves(in:)`, `apply(_:to:)`, `isSolved(_:)`,
`Move(dial:direction:)`), `LoopDial.controlID` and `init?(controlID:)`, `SinewaveSculptorAction.step(control:
direction:tick:)`, `.commit(tick:)`, `SinewaveSculptorPlay(level:)`, `apply(_:) -> Result<Outcome, ActionRejected>` and
`fingerprint`.

- Q: Must a shared piece change, given that the search-and-keep step is repeated? → A: Yes, one game-free step is
  lifted (proposal). Seven committed solvers (Color Alchemy Spires, Gradient Locksmith, Harmonic Archipelago, Bessel
  Fountain, Phase Prism, Polar Waveglass, Standing Wave Garden) each repeat the same body: start indices and domain
  sizes, cost rows, a `CheapestSolution`, `ProductSearch.run` recording every solution into it, the unfinished,
  unsolvable and best branches, then the step list of the best vector. Sinewave Sculptor would be the eighth copy, so
  by the owner's reuse rule (2026-12-03) the game-free part moves into VisualCoreSimulation as
  `CheapestDialSearch.run(sizes:start:wraps:budget:keepLimit:violated:) throws(ProductSearchError) ->
  CheapestDialOutcome` (`search: ProductSearchOutcome`, `best: [Int]?`, `bestCost`, `bestChanged`, `steps: [(index:
  Int, delta: Int)]` of the best vector; names are proposals for the plan). It composes `RingTurns.costRows` and
  `steps` (with `wraps:`), `CheapestSolution` and `ProductSearch.run` and adds no rule of its own. Sinewave Sculptor
  uses it; Standing Wave Garden adopts it in this feature, with every garden test, pin and probe unchanged as the
  proof. The other six solvers adopt it at the convergence gate X-R03-G11 (recorded, not done here), so their sealed
  evidence is untouched. `///` docs, API baseline lines and tests come with it.
  - Rejected: an eighth copy (the reuse rule); a generic solver over `PuzzleRules` (the contrast, witness and result
    types differ per game, and the judgement on prefixes is the game's own); adopting all seven now (a seven-game
    regression in one solver feature; the X gate is where lifts are adopted across games).
- Q: How does the search call the loop, and what does the certificate checker judge? → A: The search's
  `violated(prefix)` is `SinewaveSculptorLoop.firstViolation(level, prefix: prefix)` directly: its prefix is already a
  list of domain indices in `variables` order, and on a partial prefix it reads no start value (it judges reach boxes
  of the decided dials and the largest amplitudes of the undecided ones), so the search does not depend on the start;
  only the costs do. The domain sizes are `domain(level, v).count` per variable. The checker's `violates(prefix, c)`
  is `violates(level, prefix:, constraint: c)` for a prefix no longer than the variable count, and `solves(values)`
  holds exactly when `values.count` equals the variable count, `setting(level, values:)` exists and
  `firstViolation(level, prefix: values)` is nil; a certificate whose domain sizes differ from the level's is refused
  before any check.
  - Rejected: a second, solver-private judgement.
- Q: How is the start given and refused, and how is a start value turned into an index? → A: `start: LoopSetting? =
  nil` (nil means the level's start). The budget is checked first (`.budget(n)`), then `isBoard` (`.start("board")`),
  then each variable's start value (its harmonic's amplitude or phase) is looked up in its domain; for a board every
  lookup succeeds. A test-only internal entry judges only full settings (the plain enumeration of SC-R03G1102-002).
- Q: How does the result say there is no contrast, and how is an amplitude stop skipped? → A: `contrast:
  SculptorContrast?` is nil exactly when every move of the puzzle's move list that `apply` accepts from the target
  still solves. `PuzzleContrast.first` already skips a move whose `apply` is nil, so an amplitude step past an end is
  never a contrast and no extra rule is written (`ss-five`: +1 at the top of 6, 7, 8 is skipped, −1 is the contrast).
  Before a witness is built, the kept setting is judged again by `firstViolation` and `physicalJudge`; a disagreement
  would be reported `undecided`, never as a wrong witness.
- Q: How is the replay digest formed, and which 20 actions are pinned? → A: `PuzzleReplay.digest(from:
  SinewaveSculptorPlay(level:), actions:, apply:, fingerprint:)` with `apply` calling `SinewaveSculptorPlay.apply` and
  ignoring its result, and `fingerprint` the play's `fingerprint`; the digest is SHA-256 lowercase hex (64
  characters). `pipelineParts(_:)` returns the witness moves, the move count and the work, the R03-F07 `LevelWitness`
  parts. The pinned list on `r03-g11-fx-small` (budget 6) mixes accepted steps, a refused amplitude stop
  (harmonic1.amplitude −1 at amplitude 0), a refused fixed dial (harmonic0.amplitude), an unknown control, a stale
  tick, undo, redo, restart, a failing commit and the witness ending in a solved commit followed by one refused action
  (`levelEnded`); the plan lists the 20 actions, and the digest is printed on the first run, pinned, and must agree on
  the second run and both simulators.
- Not applicable here (owner delegation): camera and gesture timing, geometry, normals, shading, persistence, the
  level catalog, renderer fallback paths and D3 resource caps (R03-G11-03 … 08 and the device campaign).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every solvable level has a minimal, checkable witness (Priority: P1)

The engineer asks the solver for a level's witness. Within a work budget, the solver searches the amplitudes and
phases and returns the target setting, the step list from the start of minimal length, and the number of solving
settings. A checker replays the steps through the play, commits, and confirms `solved` without using the solver.

**Why this priority**: the curriculum (R03-G11-03) and the hints (R03-G11-07) need a proven solution for every level.

**Independent Test**: on every R03-G11-01 fixed level and on at least 20 small fixed levels, every witness replays to
`solved` (within the level budget, not `certifiedImpossible`), and its step count and solution count equal an
independent brute force over all settings judged with the public judgement only. Its step count equals
`PuzzleValidator`'s shortest solution.

**Acceptance Scenarios**:

1. **Given** the certified fixture `r03-g11-fx-small` (576 settings, start amplitudes 6, 0, 0 and phases 0, 0, 0),
   **When** the solver runs, **Then** the target is amplitudes 6, 1, 1 with phases 0, 0, 16, the steps are
   harmonic1.amplitude +1, harmonic2.amplitude +1, harmonic2.phase −1, harmonic2.phase −1 (4 steps), the solution count
   is 1 and the steps, played and committed, end in `solved`.
2. **Given** `r03-g11-cx-order-own` (17 of its 24 settings solve, its start among them), **When** the solver runs,
   **Then** it returns `trivial` with 0 steps, solution count 17, not unique, and the contrast harmonic1.amplitude +1
   with `missedWindow(window: 1)`.
3. **Given** a level with no solving setting, **Then** the solver returns `unsolvable` with the work spent and a
   certificate, never a wrong witness.

### User Story 2 - The search prunes by windows, backtracks and fails closed (Priority: P1)

The search never runs unbounded. Its work budget is counted in visited search nodes. At every prefix the loop's prefix
judgement is asked, and a branch that every completion fails is abandoned. A search that would exceed the budget
returns `undecided` with the work spent; it is never reported as solvable or unsolvable on partial evidence.

**Why this priority**: an unbounded or unsound search could ship an unsolvable level or hang the compiler.

**Independent Test**: a level that needs more work than a small budget returns `undecided`, and with an ample budget
it returns its result; the reported work equals the counted nodes (358 on `r03-g11-fx-small`, R03-G11-01's pinned
product-search count). On every small level the pruning search and a plain enumeration give identical witness, counts
and verdict.

### User Story 3 - Uniqueness and impossibility are proven, not asserted (Priority: P1)

Every decided level within the certificate limit gets a refutation certificate in its result. The shared checker
re-verifies it from the level alone and confirms the solution count: 1 for a unique level, 0 for an unsolvable one
such as `r03-g11-cx-order` or `r03-g11-cx-extra-windows`.

**Why this priority**: a claimed unique or impossible level that is not is a defect a player can meet.

**Independent Test**: every certificate of the small levels is accepted and its count equals the brute force; three
tampered certificates are refused (a dead end that some completion solves, a gap, and a listed solution that does not
solve).

### User Story 4 - Each level carries a rejection case (Priority: P1)

For a solvable level the solver returns one contrasting step from the witness target. The loop judges it as not
solving and the solver gives the reason a commit would report (a missed window, or a void touched by an edge, with
the void and the edge), so that tests and hints can show "this nearly takes the shape, but…".

**Why this priority**: the feature contract asks for rejection cases next to every witness.

**Independent Test**: for each solvable fixture with witness steps + 1 ≤ budget that is not `certifiedImpossible`,
play the witness, then the contrast, then commit: the outcome is exactly the failed commit with the reported reason.
On every other fixture the reason equals the physical judgement of the contrast setting. On `r03-g11-fx-small` the
contrast is harmonic1.amplitude +1 with `missedWindow(window: 0)`; on `ss-five` it is harmonic0.amplitude −1, since
+1 is refused at the top of its amplitudes 6, 7, 8.

### User Story 5 - Replays hash identically across launches and platforms (Priority: P2)

Any action list replayed on a level gives a replay digest: the shared fingerprint chain over the play state before the
first action and after each action, through `PuzzleReplay`. The digest is the same in every process launch and on
every platform, and a changed action changes it.

**Why this priority**: replays back the curriculum's witness files and the regression suites; P2 because the kernel's
fingerprints are already pinned.

**Independent Test**: the digest of a fixed 20-action list on `r03-g11-fx-small` equals a pinned constant on the host
and both simulators, and one changed action gives a different digest.

### Edge Cases

- **The start already solves:** R03-G11-01 does not refuse such a level at load. The result is then `trivial`, with 0
  steps and a contrast when one exists (a level with no variable has no move and so no contrast). Refusing trivial
  levels is a curriculum rule (R03-G11-03).
- **Ties:** clarification 3 decides them: step count, then changed variables, then lexicographic values.
- **A phase at half its ring** (an even list, distance half its length): `RingTurns.plan` turns +1, so the witness is
  fixed. A two-phase dial always turns +1.
- **An amplitude at an end of its list:** its step past the end is refused by the puzzle (`amplitudeStop` in the play).
  The witness never contains such a step, and the contrast search skips it.
- **A silent harmonic** (amplitude 0): its phase dial still moves and still costs a step (R03-G11-01 clarification 1),
  but changes no sample; a cheapest witness never turns it, since turning it adds steps without changing the loop.
- **Voids on a partial prefix:** the prefix judgement refutes only the windows; void contacts are judged on full
  settings, where they are exact, so the search stays sound.
- **An edge that cuts a void between two clear samples** is a contact (R03-G11-01 decision 6); a setting with such an
  edge is never a witness.
- **`certifiedImpossible` levels** are searched on the physical judgement like any level. `unsolvable` with a
  certificate proves the flag honest; a witness on such a level proves the flag false, and the result carries it, so
  that R03-G11-03 refuses the level.
- **A level that fails at the root:** when the reach boxes of the start-independent prefix already refute the windows
  (as on `r03-g11-cx-order`), the result is `unsolvable` after 1 node, with a one-entry certificate.
- **A level with no adjustable dial** has one setting and no variables: the result is `trivial` or `unsolvable` after
  one node.
- **A witness longer than the level budget:** the solver reports the true minimum; the play refuses the step after the
  budget with `budgetExhausted`, so the witness checker returns false.
- **Work budget limits:** a budget of 0 or below, or above 100,000,000, is refused. The default is 4,000,000 nodes,
  which covers every legal level without pruning: with at most 1,000,000 settings and every domain at least 2 values,
  a full enumeration visits fewer than 1 + 2 · 1,000,000 nodes.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G1102-001**: The solver MUST search the variables of clarification 1 depth first in `variables` order with
  values in domain order (odometer order), through the shared `ProductSearch`.
- **FR-R03G1102-002**: The search MUST be exact: it asks `firstViolation(level, prefix:)` at every prefix, the root
  included, abandons exactly the branches that call reports, and counts every solving full setting.
- **FR-R03G1102-003**: The witness MUST minimise the step count of clarification 3 from the start (amplitude distance
  on its line, phase distance on its ring), with ties broken by fewest changed variables and then the
  lexicographically smallest value vector, kept by the shared `CheapestSolution`.
- **FR-R03G1102-004**: The witness MUST list its steps as puzzle moves in the order of clarification 4, and every step
  MUST be accepted by `SinewaveSculptorPuzzle.apply`; no amplitude step passes an end of its list.
- **FR-R03G1102-005**: The solver MUST be bounded by a work budget counted in visited search nodes (the root and every
  prefix extended), and MUST return `undecided(work:)` when the budget runs out before the search ends.
- **FR-R03G1102-006**: Results MUST be `solved(witness)`, `trivial(witness)`, `unsolvable(work:, certificate:)` or
  `undecided(work:)`; the witness carries the target, moves, changed variables, solution count, work, contrast,
  certificate and `contradictsFlag` (clarification 9).
- **FR-R03G1102-007**: The puzzle MUST expose the board rule of clarification 8 (`SinewaveSculptorPuzzle.isBoard`), and
  the solver MUST refuse a start that is not a board before any work.
- **FR-R03G1102-008**: For a solved or trivial witness the solver MUST report the contrast of clarification 6 through
  the shared `PuzzleContrast`, or no contrast (nil) when none exists.
- **FR-R03G1102-009**: A witness checker MUST re-verify a witness from the level's start setting using only the public
  rules: the puzzle accepts every step, the target is reached and `physicalJudge` is `solved`; and the play over the
  witness actions plus a commit ends `solved` exactly when the steps fit the level budget and the level is not
  `certifiedImpossible`.
- **FR-R03G1102-010**: A replay digest MUST hash the play's state fingerprint before the first action and after each
  action through the shared `PuzzleReplay` and `FingerprintChain`, refused actions included (their state is
  unchanged).
- **FR-R03G1102-011**: Every input MUST be validated before any work: a work budget outside 1 … 100,000,000 or a start
  that is not a board is refused with a typed `ReasonCodedError` (reason code `r3-g11.solver`).
- **FR-R03G1102-012**: The witness MUST convert to the R03-F07 shape (solution moves, shortest, explored), and
  `PuzzleValidator.certify` MUST agree with it on small levels (valid, shortest equal to the step count).
- **FR-R03G1102-013**: The search-and-keep step MUST be the lifted, game-free VisualCoreSimulation step of the clarify
  session (proposal), used by Sinewave Sculptor and adopted by Standing Wave Garden with its results unchanged.

### Input schema (proposal)

| Field | Type | Rule |
|---|---|---|
| `level` | `SinewaveSculptorLevel` | any valid level (R03-G11-01) |
| `start` | `LoopSetting` | a board of the level (clarification 8); default the level's start |
| `budget` | integer | work budget in nodes, 1 … 100,000,000; default 4,000,000 |
| `actions` (replay) | `[SinewaveSculptorAction]` | any list; refused actions are recorded as unchanged states |
| `witness` (checker) | solver witness | checked against the level's start only |
| `certificate` (checker) | `ProductRefutation` | checked against the level alone |

### Key Entities

- **Witness**: the target setting, the steps, the changed variables, the solution count, the work, the contrast, the
  certificate and the flag contradiction.
- **Contrast**: one puzzle move from the target and the judgement it earns.
- **Certificate**: the shared refutation over the variables' domains.
- **Replay digest**: the fingerprint chain over a play.

## Success Criteria *(mandatory)*

- **SC-R03G1102-001**: For every R03-G11-01 fixed level and at least 20 small fixed levels (each at most 4,096
  settings), the verdict, step count and solution count equal an independent brute force, and every witness passes
  the checker. The predictions of the independent model for the fixed levels are listed in §Model predictions.
- **SC-R03G1102-002**: The pruning search equals a plain enumeration on 100% of the small levels.
- **SC-R03G1102-003**: The budget is honoured: a fixed level returns `undecided` at a budget below its need and its
  result at the default, with the reported work equal to the counted nodes; budgets 0 and 100,000,001 are refused.
- **SC-R03G1102-004**: Every certificate of the small levels is accepted and proves the brute-force count; 3 tampered
  certificates are refused.
- **SC-R03G1102-005**: Every reported contrast's reason equals the physical judgement of the contrast setting; on every
  eligible fixture the play commit after the contrast reports exactly that reason; a level without variables reports
  no contrast.
- **SC-R03G1102-006**: The replay digest of a fixed 20-action list matches a pinned value on 3 of 3 platforms (host,
  iOS 27.2 and 26.5 simulators), and one changed action changes it.
- **SC-R03G1102-007**: `PuzzleValidator.certify` agrees with the solver (valid, shortest equal to the step count) on
  every small solvable level with a unique solution, and the step count equals a breadth-first move count.
- **SC-R03G1102-008**: The three counterexamples below are reported exactly as written, and every R03-G11-01 pin is
  unchanged.
- **SC-R03G1102-009**: The lifted search step gives, on every small fixture of this feature and on random domain
  shapes, exactly what the hand-written composition of `CheapestSolution`, `ProductSearch.run` and `RingTurns.steps`
  gives (outcome, best vector, cost, changed count, steps); after Standing Wave Garden adopts it, every garden test,
  pin and probe line is unchanged.

## Model predictions

An independent Python model of the committed R03-G11-01 loop and of the shared search was built in the scratchpad on
2026-12-25. It reproduces every value R03-G11-01's tests pin (81 checks: fingerprints, samples, judgement tallies,
prefix counts, the breadth-first 576/12/4, the readout hash, the judgement digest and the product-search work 358 and
1). Its node count follows `ProductSearch`: the budget is checked, the work counted and the prefix judged on every
pass, the root included; a dead end or a full setting does not descend. Its predictions for the fixed levels of
R03-G11-01's tests (default start and budget):

| Level | Verdict | Steps | Solutions | Work | Certificate entries |
|---|---|---|---|---|---|
| `r03-g11-fx-small` | solved | 4 | 1 | 358 | 287 |
| `r03-g11-cx-order` | unsolvable | — | 0 | 1 | 1 |
| `r03-g11-cx-order-own` | trivial | 0 | 17 | 28 | 24 |
| `r03-g11-cx-extra-windows` | unsolvable | — | 0 | 292 | 234 |
| `ss-still` | trivial | 0 | 1 | 1 | 1 |
| `ss-quad` | solved | 13 | 3 | 56 | 43 |
| `ss-five` | solved | 4 | 1 | 315 | 195 |
| `ss-six` | solved | 8 | 1 | 608 | 419 |
| `ss-negative` | solved | 2 | 4 | 37 | 24 |
| `ss-zero` | unsolvable | — | 0 | 9 | 5 |

(— means no witness.) The model also proposes 19 small fixtures (2 … 216 settings) covering unique, several, none and
trivial outcomes, both tie rules, two wrap traps, two edge-only void contacts, a root refutation and a level without
voids; every certificate verifies and every witness replays legally with a move count equal to `dialSteps`.

**A stale test comment.** The comment on `ss-six` in `SinewaveSculptorLevelTests.swift` says that none of its 15,552
settings solves; the model finds exactly one (amplitudes 6, 1, 2, 1, 1, 2 and phases 0, 12, 8, 0, 6, 4), confirmed by
a second, exact rational segment test. No assertion depends on it; this feature corrects the comment (proposal) and
its solver test pins the true count.

## Replay, invalid actions, UI and limits

- **Replay strategy:** the solver is a pure function of level, start and budget. The replay digest is pinned on the
  host and both simulators, so it is equal across process launches.
- **Invalid action:** an invalid request is refused with a typed error and nothing is computed. Invalid play actions
  keep R03-G11-01's typed rejections and cues (`amplitudeStop`, `fixedDial`, `budgetExhausted`, …); the replay digest
  records the unchanged state after each one.
- **UI behaviour:** none in this feature. Hints (R03-G11-07) will use the witness and the contrast.
- **Code-only art acceptance:** this feature draws nothing. GL screenshots captured from the renderer start with the
  scene and look features (R03-G11-04 and R03-G11-05).
- **Limits:** default work budget 4,000,000 nodes; certificates up to 65,536 entries; test levels stay small, so that
  each test class runs in under 30 seconds locally (measured, not asserted on CI).

## Counterexamples (real cases the solver must catch)

All three were checked by the independent model's enumeration of every setting on 2026-12-25; the tests repeat it.

1. **Windows listed against the loop's turning direction (impossibility certificate).** On `r03-g11-cx-order` every
   one of the 24 settings is refuted, 17 of them although the loop visits all three windows; the empty prefix is
   already refuted. The solver returns `unsolvable` after 1 node with a certificate that the checker accepts with
   count 0, proving its `certifiedImpossible` flag honest. On `r03-g11-cx-order-own` (the same windows in the loop's
   own order) the solver returns `trivial` (the start already solves) with solution count 17.
2. **Amplitudes do not wrap.** `r03-g11-cx-nowrap` (proposal; 5 settings): a fixed harmonic (frequency 1, amplitude
   6, phase 0) and a harmonic of frequency −1 with amplitudes 0 … 4 starting at 0, one window x 250 … 330, y −4 … 4.
   Amplitudes 2 and 4 solve. The true witness is amplitude 2, 2 steps (harmonic1.amplitude +1 twice), work 6. A
   solver that treated amplitudes as rings would claim amplitude 4 in 1 step (harmonic1.amplitude −1 from 0), which
   the puzzle refuses; amplitude 4 truly costs 4.
3. **An edge that cuts a void between two clear samples.** `r03-g11-cx-edge-cut` (proposal; 10 settings): the same two
   harmonics with phases 0, 12 on the second, window x 224 … 256, y −4 … 4, void x 219 … 222, y 18 … 22. At amplitude
   1, phase 0, sample 0 at (224, 0) meets the window and every sample lies outside the void, but edge 0 from (224, 0)
   to (217, 40) passes through (220.5, 20), inside the void. A solver that judged only the samples would accept that
   setting at 1 step. The solver must return the unique solution amplitude 2, phase 0 (harmonic1.amplitude +1 twice,
   2 steps, work 14); the rejected setting's judgement is `voidTouched(void: 0, edge: 0)`.

A fourth case backs User Story 3: `r03-g11-cx-blocked` (proposal; 10 settings, `certifiedImpossible`), the edge-cut
level with a second void x 251 … 253, y 14 … 18: only amplitudes 1 and 2 meet the window, and each is cut on edge 0
by a different void, so the solver returns `unsolvable` with work 14 and a 9-entry certificate the checker accepts.

## Rejection as a duplicate

The feature is rejected in any of these cases:

- `SinewaveSculptorCore` already has a solver;
- it would add a second search, certificate, cheapest-solution keeper, contrast loop, fingerprint chain, replay loop
  or ring or line arithmetic beside the shared pieces;
- the lifted search step would duplicate an existing shared function (none exists on 2026-12-25: VisualCoreSimulation
  holds `ProductSearch`, `CheapestSolution` and `PuzzleContrast` separately, and every solver composes them by hand);
- it would add a second prefix judgement, board check or dial distance beside the loop's `firstViolation`, `violates`
  and `dialSteps`.

None of these holds (checked 2026-12-25: `SinewaveSculptorCore` holds the level, loop, play and puzzle only).

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass; the simulator tests pass with the replay digest on both runtimes.
- The API baseline carries the lifted `CheapestDialSearch` lines; Standing Wave Garden's suite, digest and probe lines
  are unchanged after its adoption; every R03-G11-01 pin is unchanged.
- The reference regression passes in two chunks, and the gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/SinewaveSculptor/Core/SinewaveSculptorSolver.swift`: the search, the witness, the step
  order, the contrast, the results and the errors.
- `Packages/ExperiencesRound03/SinewaveSculptor/Core/SinewaveSculptorReplay.swift`: the replay digest, the witness
  actions, the witness and certificate checkers, and the R03-F07 parts.
- Edit: `SinewaveSculptorPuzzle.swift` gets `isBoard(_:)` (FR-R03G1102-007).
- New shared step: `Packages/VisualCore/Sources/VisualCoreSimulation/CheapestDialSearch.swift` with tests in
  `Packages/VisualCore/Tests/VisualCoreSimulationTests/` and lines in `docs/api/visualcore-public-api.txt`; edit
  `StandingWaveGardenSolver.swift` to use it.
- Edit: the stale `ss-six` comment in `SinewaveSculptorLevelTests.swift` (§Model predictions).
- Tests: `SinewaveSculptorSolverTests.swift` and `SinewaveSculptorReplayTests.swift` in `SinewaveSculptor/CoreTests/`.

## Assumptions

- Every board is reachable from every other board by single legal steps, so the step count of clarification 3 is the
  true fewest-moves distance; the tests check it against `PuzzleValidator` and a breadth-first count on small levels.
- Curriculum caps, such as the source's solver depth per world (14 … 50 moves) and distinct controls per world, are
  R03-G11-03's rules, not solver limits.
- **Traceability:** builds on R03-G11-01 (the rules, loop, play and puzzle contract; pass 2026-12-24), on R03-G03-02
  (the shared search, certificate and chain; pass 2026-12-03), on R03-G06-02 (the shared replay loop; pass
  2026-12-05), on R03-G07-02 (the shared keeper and contrast search; pass 2026-12-06), on R03-G09-02 (the result
  shape; pass 2026-12-11) and on R03-G10-02 (the mixed ring-and-line cost rows and steps; pass 2026-12-24).
- **Source provenance:** round3.md (the Sinewave Sculptor design: add harmonics to shape a luminous loop into a
  specified silhouette, the solver basis "bounded integer-frequency enumeration + adaptive swept-segment collision", a
  machine-checkable win witness, rejection cases and a replay hash equal across launches).
