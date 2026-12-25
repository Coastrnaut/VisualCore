# Feature Specification: R03-G13-02 — Spectrum Garden: deterministic solver, proof and replay

**Feature Branch**: `r03-g13-02-deterministic-solver-proof-and-repl` (spec directory only; work on `main`)

**Created**: 2026-12-25

**Status**: Draft

**Ledger gate**: R03-G13-02 (migration ledger, game feature of experience R03-G13) · FR-R03G1302-###,
SC-R03G1302-###, T-R03G1302-###

**Input**: the archived R03-G13-02 `/speckit-specify` prompt (round3.md line 14038) with the canonical overrides of the
invocation. Feature contract: "Make solver produce machine-checkable win witness and rejection cases; replay hash
equal across process launches." Solver basis: "constraint propagation + backtracking with uniqueness proof".

Canonical overrides:

- **Packaging (ADR-0009).** This feature extends `SpectrumGardenCore` in `Packages/ExperiencesRound03` (R03-G13-01,
  pass 2026-12-25) and adds no app target, bundle identifier, scheme or store listing. Entitlement is the shared
  premium purchase (UA-F08). Levels and their curriculum are R03-G13-03's work. This feature works on any valid level,
  including the ten fixed levels of R03-G13-01's tests.
- **Device-only items:** none (pure logic). **Owner-only items:** none. No device work before ImplementationLock-100.
- **Faster gates.** Started on 2026-12-25 while R03-G10-05, R03-G11-03 and R03-G12-03 wait for a hosted CI runner;
  nothing here depends on them.
- **Shared features used (all committed):**
  - R03-G03-02 (`ProductSearch`, `ProductRefutation`, `RefutationChecker`, `FingerprintChain` in
    VisualCoreSimulation): the search, its certificate and the chain under the replay digest.
  - R03-G07-02 (`CheapestSolution`, `PuzzleContrast`): the keeper of the cheapest solution and the contrast search.
  - R03-G11-02 (`CheapestDialSearch.run(sizes:start:wraps:budget:keepLimit:violated:)`): the lifted search-and-keep
    step that composes `RingTurns.costRows`, `CheapestSolution`, `ProductSearch.run` and `RingTurns.steps`.
  - R03-G06-02 (`PuzzleReplay`): the replay digest of a play over actions and the state a `PuzzleRules` reaches by a
    move list.
  - R03-F07 (`LevelWitness`, `LevelPipeline`): the witness is shaped so that R03-G13-03 can store it.
  - R02-F23 (`PuzzleValidator`): an independent check of small levels through `SpectrumGardenPuzzle`.
  - R03-G13-01: the level (`SpectrumGardenLevel`, `GardenSetting`, `turnableLamps`, `startSetting`), the light
    (`SpectrumGardenLight.variables`, `domainSize`, `setting(_:values:)`, `constraintCount`,
    `firstViolation(_:prefix:)`, `violates(_:prefix:constraint:)`, `physicalJudge`, `judge`, `turns`, `turned`,
    `bedID`), the play (`SpectrumGardenPlay`, `SpectrumGardenAction`, `Outcome`, `fingerprint`) and the puzzle
    contract (`SpectrumGardenPuzzle`, `Move` = the shared `DialTurn`).
- **Reuse (owner ruling of 2026-12-03).** Every piece above is used unchanged. The sound and exact prefix judgement the
  search needs already exists in the light (R03-G13-01, FR-R03G1301-007): a flower is judged only when all its lamps
  are decided, and on a full prefix the judgement is exact. Every dial is a ring of the 12 hues, so the step count is
  `RingTurns` arithmetic with every `wraps` entry true, and the whole search-and-keep body is the lifted
  `CheapestDialSearch.run`. No second judge, no private keeper, no private contrast loop and no new shared step is
  written; this feature is the first solver that adopts the lifted step from its start.
- **Model:** R03-G11-02 (Sinewave Sculptor's solver, pass 2026-12-25) and R03-G12-02 supply the result shape: a
  witness of fewest moves, a refutation certificate as the uniqueness proof, a contrast and a replay digest. In the
  source's words the solver is "constraint propagation + backtracking with uniqueness proof": the variables are the
  turnable lamps' hues, the propagation is the prefix judgement of every flower whose lamps are all decided, the
  backtracking is `ProductSearch`'s depth-first odometer, and the uniqueness proof is the finished search's
  certificate with solution count 1.

## Product meaning

For any level, the solver answers whether the turnable lamps' hues can be set so that exactly the marked flowers
bloom. If they can, it returns:

- the setting a player reaches with the fewest dial turns, and the turns themselves;
- how many settings solve the level, and whether the solving setting is unique.

It also returns two things a checker can verify without trusting the solver. The first is a proof of the solution
count, including that no other setting solves. The second is one tempting wrong turn from the solution that the light
rejects, with its reason. Replaying any list of actions gives a hash that is the same in every process and on every
platform.

## Clarifications

### Session 2026-12-25 (specify; decisions recorded autonomously)

- Q: What are the search variables and their values? → A: `SpectrumGardenLight.variables(level)`: the turnable
  (unpinned) lamps in row-major order (R03-G13-01). Every variable's values are the 12 hues 0 … 11
  (`SpectrumGardenLight.domainSize`); the domain index is the hue itself, and `setting(level, values:)` turns a full
  value vector into a setting with the pinned lamps at their level hues. A level has at most 5 turnable lamps
  (`SpectrumGardenLevel.maxTurnable`), so at most 12⁵ = 248,832 settings.
- Q: What are the constraints, and how does a branch end? → A: The light's own numbering (R03-G13-01): constraint 0 is
  a decided marked flower that stays closed, constraint 1 a decided unmarked flower that blooms (`constraintCount` 2).
  At every prefix, the root included, the search asks `SpectrumGardenLight.firstViolation(level, prefix:)`. A flower is
  judged only when all its lamps are decided (pinned or set by the prefix), so a refutation holds for every completion.
  On a full prefix every flower is judged, so the call is nil exactly when the setting solves. A dead end never
  contains a solving setting. The judgement is the physical one (`certifiedImpossible` plays no part), so the search
  proves or disproves the flag.
- Q: Which cost does the witness minimise? → A: The **turn count**: the sum over the variables of
  `RingTurns.distance` between the start hue and the target hue on the 12-step ring (0 … 6 per lamp). Every turn costs
  one move, and turns of different lamps commute (each changes one lamp's hue by one step), so the turn count is the
  fewest moves of the level. Ties go to the fewest changed variables, then to the first value vector in odometer
  order, exactly as `CheapestSolution` keeps them inside `CheapestDialSearch.run`. The tests check the count against
  `PuzzleValidator` and a breadth-first count on small levels.
- Q: In which order are the witness turns listed? → A: Variable by variable in `variables` order, the steps that
  `CheapestDialSearch.run` returns (`RingTurns.steps` with `wraps` true): each lamp's turns all +1 or all −1 by
  `RingTurns.plan`, +1 on a tie at distance 6, so half-way round turns forward. Each step becomes the move
  `DialTurn(control: lamp, direction: ±1)`; the puzzle accepts every one.
- Q: What is the proof? → A: The shared `ProductRefutation` of the search. The checker's judgements come from the
  light's public rules only: "does this prefix violate constraint c" is `violates(level, prefix:, constraint:)`; "is
  this full setting solved" is `setting(level, values:)` existing and `firstViolation(level, prefix: values) == nil`.
  The certificate is kept up to 65,536 entries. Past that the result keeps its verdict and counts, and
  `certificate: nil` says the proof was not kept.
- Q: Which wrong turn is the rejection case? → A: `PuzzleContrast.first(SpectrumGardenPuzzle(level:), from: target,
  reason:)` with the reason the physical judgement of the turned setting (nil when `solved`): the first move of the
  puzzle's fixed move order (each turnable lamp row-major, +1 then −1) whose setting does not solve, with that
  judgement (`mismatched(closed:, stray:)`). Every turn of a turnable lamp is applied (a dial never stops), so the
  first move is the contrast unless it still solves. The result says there is no contrast when every move from the
  target still solves (possible only when every turn changes only unmarked flowers that stay closed; clarify session).
- Q: Which existing levels show an impossibility proof? → A: counterexamples 1 and 2 of R03-G13-01
  (`r03-g13-cx-twins`, `r03-g13-cx-shadow`): none of their 144 settings solves and both carry `certifiedImpossible`.
  The solver must return `unsolvable` with a certificate the checker accepts with count 0, which proves each flag
  honest.
- Q: Which start settings does the solver accept? → A: Exactly the boards of the level: one hue 0 … 11 per lamp, every
  pinned lamp at its level hue. A new public `SpectrumGardenPuzzle.isBoard(_:)` (proposal) states the rule; the
  play's settings and every setting the puzzle reaches from the start are boards. Verification always starts from the
  level's start setting; a solve from another start serves queries only, such as hints.
- Q: What are the public names and errors? → A: Mirroring R03-G11-02 (proposal):
  - `SpectrumGardenSolver.solve(_:start:budget:) throws(GardenSolverError) -> GardenSolverResult`, with
    `defaultBudget` 4,000,000, `maxBudget` 100,000,000 and `certificateLimit` 65,536;
  - `GardenSolverError.budget(Int)` and `.start(String)`, reason code `r3-g13.solver`, budget checked first;
  - `GardenSolverResult`: `solved(GardenWitness)`, `trivial(GardenWitness)`, `unsolvable(work:certificate:)`,
    `undecided(work:)`;
  - `GardenWitness` (`target`, `moves`, `changedVariables`, `solutionCount`, `work`, `contrast`, `certificate`,
    `contradictsFlag`, plus the computed `moveCount` and `isUnique`) and `GardenContrast(move:reason:)`, with
    `contrast` nil when there is none;
  - `SpectrumGardenReplay`: `digest(_:actions:)`, `actions(for:)`, `verify(_:witness:)`,
    `verifyCertificate(_:_:)` and `pipelineParts(_:)`.
- Q: How are witness turns played, given the move budget and the impossibility flag? → A:
  `SpectrumGardenReplay.actions(for:)` turns move i (0-based) into `.turn(lamp: bedID(level, bed: move.control),
  direction: move.direction, tick: i + 1)`, then `.commit(tick: n + 1)`. The play ends `solved` exactly when n ≤ the
  level budget and the level is not `certifiedImpossible`; past the budget the play refuses turn n + 1 with
  `budgetExhausted`, and a `certifiedImpossible` level ends its commit `impossible`. `verify` returns false in both
  cases, while the puzzle check of the moves (`PuzzleReplay.replayed` reaching the target, `physicalJudge` solved)
  still runs. `contradictsFlag` is true exactly for a solved or trivial result on a `certifiedImpossible` level.
- Q: Which categories of the prompt do not apply? → A: Camera and gesture timing, geometry, normals, shading,
  persistence, the level catalog, renderer fallback paths and D3 resource caps belong to R03-G13-03 … 08 and the
  device campaign; this feature is pure CPU logic with no stored state. Its only resource bounds are the work budget
  and the certificate limit, both fixed above.

### Session 2026-12-25 (clarify; resolved autonomously from the committed code)

The answers below were read from the committed sources: `CheapestDialSearch.run(sizes:start:wraps:budget:keepLimit:
violated:) throws(ProductSearchError) -> CheapestDialOutcome?` with `CheapestDialOutcome` (`search:
ProductSearchOutcome`, `best: [Int]?`, `bestCost`, `bestChanged`, `steps: [(index: Int, delta: Int)]?`);
`RefutationChecker.verify(_:violates:solves:) throws(RefutationError) -> Int`; `PuzzleContrast.first(_:from:reason:)
-> (move:, reason:)?`, which skips a move whose `apply` is nil; `PuzzleReplay.digest(from:actions:apply:fingerprint:)
-> String` and `replayed(_:moves:from:) -> State?` (VisualCoreSimulation); the model `SinewaveSculptorSolver` and
`SinewaveSculptorReplay` (R03-G11-02); and in `SpectrumGardenCore`: `SpectrumGardenLight.variables`, `domainSize`,
`setting(_:values:) -> GardenSetting?`, `firstViolation(_:prefix:) -> Int?`, `violates(_:prefix:constraint:) -> Bool`,
`physicalJudge`, `turns`, `turned`, `bedID(_:bed:) -> String?`, `SpectrumGardenPuzzle` (`moves(in:)`, `apply(_:to:)`,
`isSolved(_:)`, `Move` = `DialTurn`), `SpectrumGardenAction.turn(lamp:direction:tick:)`, `.undo`, `.redo`,
`.restart`, `.commit`, `SpectrumGardenPlay(level:)`, `apply(_:) -> Result<Outcome, ActionRejected>` (validation order
levelEnded, staleTick, unknownLamp, badDirection, pinnedLamp, budgetExhausted, then nothingToUndo / nothingToRedo) and
`fingerprint`.

- Q: Does any shared piece change? → A: No. `CheapestDialSearch.run` already is the whole search-and-keep body; with
  every size 12 and every `wraps` entry true it computes the ring cost rows and steps. Rejected: a private
  composition (the reuse rule; R03-G11-02 lifted it so that no ninth copy is written) and a new board or turn helper in
  VisualCore (the board rule depends on the level's pins).
- Q: How does the search call the light, and how is a start hue turned into an index? → A: `violated(prefix)` is
  `SpectrumGardenLight.firstViolation(level, prefix: prefix)` directly: its prefix is a list of hues in `variables`
  order and reads no start value, so only the costs depend on the start. The start index of variable i is the hue of
  that lamp in the start setting (the domain index is the hue), so no lookup can fail on a board. Sizes are
  `domainSize` (12) per variable. A nil from `run` (impossible for a board) is answered `undecided(work: 0)`.
- Q: What does the certificate checker judge? → A: `violates(prefix, c)` is `SpectrumGardenLight.violates(level,
  prefix:, constraint: c)` for a prefix no longer than the variable count; `solves(values)` holds exactly when
  `values.count` equals the variable count, `setting(level, values:)` exists and `firstViolation(level, prefix:
  values)` is nil. A certificate whose domain sizes differ from the level's (count or any size other than 12) is
  refused before any check. Rejected: a second, solver-private judgement.
- Q: What is a board, and in which order is a start refused? → A: `SpectrumGardenPuzzle.isBoard(_ setting:) -> Bool`
  (proposal): exactly one hue per lamp (`hues.count == lamps.count`), every hue 0 … 11, and every pinned lamp at its
  level hue. The budget is checked first (`.budget(n)`), then `isBoard` (`.start("board")`). Before a witness is built
  the kept setting is judged again by `firstViolation` on the full vector and by `physicalJudge`; a disagreement is
  answered `undecided`, never a wrong witness. Rejected: refusing out-of-range hues by reducing them mod 12 (the light
  reads them so, but a start must be a setting the play can hold).
- Q: What if every turn from the target still solves? → A: `contrast` is nil. Every turn of a turnable lamp is
  applied (a dial wraps), so `PuzzleContrast.first` returns the first move whose turned setting does not solve; nil
  is possible only when every turnable lamp lights only unmarked flowers that stay closed after either turn. The model
  level `r03-g13-cx-still` (proposal; 2 × 3, lamps r0c0 hue 6 and r0c2 hue 0 pinned, flowers r0c1, r1c0, r1c2 with
  blooms 7, 6, 0, only r1c2 marked, four panes of transfer 0, budget 6) pins it: from its start the solver returns
  `solved` in 1 turn (r0c0 −1, hue 5; 10 solutions, work 13, 12 entries) with contrast r0c0 +1, `mismatched::3`; from
  the solving start hues 0, 0 it returns `trivial` with 0 turns and no contrast (hues 11 and 1 also solve).
- Q: How is the replay digest formed, and which 20 actions are pinned? → A: `PuzzleReplay.digest(from:
  SpectrumGardenPlay(level:), actions:, apply:, fingerprint:)` with `apply` calling `SpectrumGardenPlay.apply` and
  ignoring its result, and `fingerprint` the play's `fingerprint`; SHA-256 lowercase hex (64 characters). The pinned
  list on `r03-g13-fx-small` (budget 9; turnable r0c0, r0c2, r2c0; pinned r1c1, r2c2), with each action's expected
  kind:
  1. undo t1 → nothingToUndo; 2. turn r0c0 +1 t2 → accepted; 3. turn r1c1 +1 t3 → pinnedLamp; 4. turn r0c1 +1 t4 →
  unknownLamp (a flower); 5. turn r0c2 +2 t5 → badDirection; 6. turn r0c2 −1 t2 → staleTick; 7. commit t6 →
  failedCommit (open play); 8. undo t7 → accepted (start); 9. redo t8 → accepted; 10. redo t9 → nothingToRedo;
  11. restart t10 → accepted; 12–16. the witness r0c0 +1 ×3, r0c2 −1 ×2 at t11 … t15 → accepted; 17. turn r2c0 +1
  t16 → accepted; 18. undo t17 → accepted (back to the witness target); 19. commit t18 → solved; 20. turn r0c0 +1
  t19 → levelEnded.
  The digest is printed on the first run, pinned, and must agree on the second run and both simulators; one changed
  action (action 17 with −1) changes it. `pipelineParts(_:)` returns the witness moves, the move count and the work
  (the R03-F07 `LevelWitness` parts).
- Not applicable here (owner delegation): camera and gesture timing, geometry, normals, shading, persistence, the
  level catalog, renderer fallback paths and D3 resource caps (R03-G13-03 … 08 and the device campaign).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every solvable level has a minimal, checkable witness (Priority: P1)

The engineer asks the solver for a level's witness. Within a work budget, the solver searches the lamp hues and
returns the target setting, the turn list from the start of minimal length, and the number of solving settings. A
checker replays the turns through the play, commits, and confirms `solved` without using the solver.

**Why this priority**: the curriculum (R03-G13-03) and the hints (R03-G13-07) need a proven solution for every level.

**Independent Test**: on every R03-G13-01 fixed level and on at least 20 small fixed levels, every witness replays to
`solved` (within the level budget, not `certifiedImpossible`), and its turn count and solution count equal an
independent brute force over all settings judged with the public judgement only. Its turn count equals
`PuzzleValidator`'s shortest solution.

**Acceptance Scenarios**:

1. **Given** the certified fixture `r03-g13-fx-small` (1,728 settings, start hues 10, 2, 1, 7, 5, budget 9), **When**
   the solver runs, **Then** the target is hues 1, 0, 1, 7, 5, the turns are r0c0 +1 three times then r0c2 −1 twice
   (5 turns; R03-G13-01's pinned `fxWitness`), the solution count is 1 and the turns, played and committed, end in
   `solved`.
2. **Given** `r03-g13-cx-wrap` (12 of its 144 settings solve), **When** the solver runs, **Then** it returns `solved`
   with 1 turn (r1c1 +1, hue 8 → 9), solution count 12, not unique.
3. **Given** a level with no solving setting, **Then** the solver returns `unsolvable` with the work spent and a
   certificate, never a wrong witness.

### User Story 2 - The search propagates, backtracks and fails closed (Priority: P1)

The search never runs unbounded. Its work budget is counted in visited search nodes. At every prefix the light's
prefix judgement is asked, and a branch that every completion fails is abandoned. A search that would exceed the
budget returns `undecided` with the work spent; it is never reported as solvable or unsolvable on partial evidence.

**Why this priority**: an unbounded or unsound search could ship an unsolvable level or hang the compiler.

**Independent Test**: a level that needs more work than a small budget returns `undecided`, and with an ample budget
it returns its result; the reported work equals the counted nodes (169 on `r03-g13-fx-small`, R03-G13-01's pinned
product-search count). On every small level the pruning search and a plain enumeration give identical witness, counts
and verdict.

### User Story 3 - Uniqueness and impossibility are proven, not asserted (Priority: P1)

Every decided level within the certificate limit gets a refutation certificate in its result. The shared checker
re-verifies it from the level alone and confirms the solution count: 1 for a unique level, 0 for an unsolvable one
such as `r03-g13-cx-twins` or `r03-g13-cx-shadow`.

**Why this priority**: a claimed unique or impossible level that is not is a defect a player can meet.

**Independent Test**: every certificate of the small levels is accepted and its count equals the brute force; three
tampered certificates are refused (a dead end that some completion solves, a gap, and a listed solution that does not
solve).

### User Story 4 - Each level carries a rejection case (Priority: P1)

For a solvable level the solver returns one contrasting turn from the witness target. The light judges it as not
solving and the solver gives the reason a commit would report (the marked flowers that close and the unmarked ones
that bloom), so that tests and hints can show "this nearly makes the pattern, but…".

**Why this priority**: the feature contract asks for rejection cases next to every witness.

**Independent Test**: for each solvable fixture with witness turns + 1 ≤ budget that is not `certifiedImpossible`,
play the witness, then the contrast, then commit: the outcome is exactly the failed commit with the reported reason.
On every other fixture the reason equals the physical judgement of the contrast setting.

### User Story 5 - Replays hash identically across launches and platforms (Priority: P2)

Any action list replayed on a level gives a replay digest: the shared fingerprint chain over the play state before the
first action and after each action, through `PuzzleReplay`. The digest is the same in every process launch and on
every platform, and a changed action changes it.

**Why this priority**: replays back the curriculum's witness files and the regression suites; P2 because the kernel's
fingerprints are already pinned.

**Independent Test**: the digest of a fixed 20-action list on `r03-g13-fx-small` equals a pinned constant on the host
and both simulators, and one changed action gives a different digest.

### Edge Cases

- **The start already solves:** R03-G13-01 refuses such a level at load (`r3-g13.startSolved`), so `trivial` arises
  only when the solver is given another start (a hint query from a solving board). The result then has 0 turns and a
  contrast when one exists.
- **Ties:** clarification 3 decides them: turn count, then changed variables, then odometer order.
- **A lamp half way round** (distance 6): `RingTurns.plan` turns +1, so the witness is fixed.
- **Wrap-around:** a lamp's cheapest way from hue 1 to hue 11 is −1 twice through 0, never +1 ten times; a solver
  without the ring would overcount.
- **A flower whose lamps are all pinned:** it is judged at the root; a wrong pinned flower refutes the empty prefix,
  so the result is `unsolvable` after 1 node with a one-entry certificate.
- **No turnable lamp:** R03-G13-01 refuses such a level at load (`r3-g13.arrangements`, "turnable lamps 0"), so the
  solver always has 1 … 5 variables.
- **A flagged but solvable level:** the loader does not check `certifiedImpossible`; the solver searches anyway and
  returns the witness with `contradictsFlag` true.
- **`certifiedImpossible` levels** are searched on the physical judgement like any level. `unsolvable` with a
  certificate proves the flag honest; a witness on such a level proves the flag false, and the result carries it, so
  that R03-G13-03 refuses the level.
- **A witness longer than the level budget:** the solver reports the true minimum; the play refuses the turn after the
  budget with `budgetExhausted`, so the witness checker returns false.
- **Work budget limits:** a budget of 0 or below, or above 100,000,000, is refused. The default is 4,000,000 nodes,
  which covers every legal level without pruning: with at most 5 variables of 12 values a full enumeration visits at
  most 1 + 12 + 12² + … + 12⁵ = 271,453 nodes.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G1302-001**: The solver MUST search the variables of clarification 1 depth first in `variables` order with
  hues in ascending order (odometer order), through the shared `CheapestDialSearch.run` (and so `ProductSearch`).
- **FR-R03G1302-002**: The search MUST be exact: it asks `firstViolation(level, prefix:)` at every prefix, the root
  included, abandons exactly the branches that call reports, and counts every solving full setting.
- **FR-R03G1302-003**: The witness MUST minimise the turn count of clarification 3 from the start (ring distance per
  lamp), with ties broken by fewest changed variables and then the first value vector in odometer order.
- **FR-R03G1302-004**: The witness MUST list its turns as puzzle moves in the order of clarification 4, and every turn
  MUST be accepted by `SpectrumGardenPuzzle.apply`.
- **FR-R03G1302-005**: The solver MUST be bounded by a work budget counted in visited search nodes (the root and every
  prefix extended), and MUST return `undecided(work:)` when the budget runs out before the search ends.
- **FR-R03G1302-006**: Results MUST be `solved(witness)`, `trivial(witness)`, `unsolvable(work:, certificate:)` or
  `undecided(work:)`; the witness carries the target, moves, changed variables, solution count, work, contrast,
  certificate and `contradictsFlag` (clarification 10).
- **FR-R03G1302-007**: The puzzle MUST expose the board rule of clarification 8 (`SpectrumGardenPuzzle.isBoard`), and
  the solver MUST refuse a start that is not a board before any work.
- **FR-R03G1302-008**: For a solved or trivial witness the solver MUST report the contrast of clarification 6 through
  the shared `PuzzleContrast`, or no contrast (nil) when none exists.
- **FR-R03G1302-009**: A witness checker MUST re-verify a witness from the level's start setting using only the public
  rules: the puzzle accepts every turn, the target is reached and `physicalJudge` is `solved`; and the play over the
  witness actions plus a commit ends `solved` exactly when the turns fit the level budget and the level is not
  `certifiedImpossible`.
- **FR-R03G1302-010**: A replay digest MUST hash the play's state fingerprint before the first action and after each
  action through the shared `PuzzleReplay` and `FingerprintChain`, refused actions included (their state is
  unchanged).
- **FR-R03G1302-011**: Every input MUST be validated before any work: a work budget outside 1 … 100,000,000 or a start
  that is not a board is refused with a typed `ReasonCodedError` (reason code `r3-g13.solver`).
- **FR-R03G1302-012**: The witness MUST convert to the R03-F07 shape (solution moves, shortest, explored), and
  `PuzzleValidator.certify` MUST agree with it on small levels (valid, shortest equal to the turn count).

### Input schema (proposal)

| Field | Type | Rule |
|---|---|---|
| `level` | `SpectrumGardenLevel` | any valid level (R03-G13-01) |
| `start` | `GardenSetting` | a board of the level (clarification 8); default the level's start |
| `budget` | integer | work budget in nodes, 1 … 100,000,000; default 4,000,000 |
| `actions` (replay) | `[SpectrumGardenAction]` | any list; refused actions are recorded as unchanged states |
| `witness` (checker) | solver witness | checked against the level's start only |
| `certificate` (checker) | `ProductRefutation` | checked against the level alone |

### Key Entities

- **Witness**: the target setting, the turns, the changed variables, the solution count, the work, the contrast, the
  certificate and the flag contradiction.
- **Contrast**: one puzzle move from the target and the judgement it earns.
- **Certificate**: the shared refutation over the variables' 12-hue domains.
- **Replay digest**: the fingerprint chain over a play.

## Success Criteria *(mandatory)*

- **SC-R03G1302-001**: For every R03-G13-01 fixed level and at least 20 small fixed levels (each at most 1,728
  settings), the verdict, turn count and solution count equal an independent brute force, and every witness passes
  the checker. The predictions of the independent model for the fixed levels are listed in §Model predictions.
- **SC-R03G1302-002**: The pruning search equals a plain enumeration on 100% of the small levels.
- **SC-R03G1302-003**: The budget is honoured: a fixed level returns `undecided` at a budget below its need and its
  result at the default, with the reported work equal to the counted nodes; budgets 0 and 100,000,001 are refused.
- **SC-R03G1302-004**: Every certificate of the small levels is accepted and proves the brute-force count; 3 tampered
  certificates are refused.
- **SC-R03G1302-005**: Every reported contrast's reason equals the physical judgement of the contrast setting; on every
  eligible fixture the play commit after the contrast reports exactly that reason; `r03-g13-cx-still` solved from
  its solving start 0, 0 has no contrast (nil).
- **SC-R03G1302-006**: The replay digest of a fixed 20-action list matches a pinned value on 3 of 3 platforms (host,
  iOS 27.2 and 26.5 simulators), and one changed action changes it.
- **SC-R03G1302-007**: `PuzzleValidator.certify` agrees with the solver (valid, shortest equal to the turn count) on
  every small solvable level with a unique solution, and the turn count equals a breadth-first move count.
- **SC-R03G1302-008**: The three counterexamples below are reported exactly as written, every R03-G13-01 pin is
  unchanged, and the API baseline gains no VisualCore line (no shared code changes).

## Model predictions

An independent Python model of the committed R03-G13-01 kernel and of the shared search was built in the scratchpad
on 2026-12-25. It reproduces 192 values that R03-G13-01's tests pin (the ten fingerprints and canonical texts,
turnable lists, setting, solution, pane and soil counts, start judgements, the fixture's mixes and wrong-flower split,
its readout hash and judgement digest, the breadth-first facts 1,728 / 18 / 5 / 10, the product-search work 169 / 157
/ 157 / 157 with its dead ends, the prefix-form counts and 58 load refusals). Its node count follows `ProductSearch`:
the budget is checked, the work counted and the prefix judged on every pass, the root included; a dead end or a full
setting does not descend. A brute force over every setting and a breadth-first count over the turns confirm every
verdict, turn count and solution count below. Predictions for the fixed levels (default start and budget; "bN" is the
lamp on bed N):

| Level | Verdict | Turns / budget | Solutions | Work | Certificate entries | Target hues | Turns | Contrast |
|---|---|---|---|---|---|---|---|---|
| `r03-g13-fx-small` | solved | 5 / 9 | 1 | 169 | 155 | 1, 0, 1, 7, 5 | b0 +1 ×3, b2 −1 ×2 | b0 +1, `mismatched:1:` |
| `r03-g13-cx-twins` | unsolvable | — / 6 | 0 | 157 | 144 | — | — | — |
| `r03-g13-cx-shadow` | unsolvable | — / 6 | 0 | 157 | 144 | — | — | — |
| `r03-g13-cx-wrap` | solved | 1 / 6 | 12 | 157 | 144 | 7, 9 | b3 +1 | b0 +1, `mismatched:1:` |
| `r03-g13-pair` | solved | 6 / 6 | 1 | 13 | 12 | 1, 7 | b0 +1 ×6 (tie at 6) | b0 +1, `mismatched:1:` |
| `r03-g13-belt` | solved | 11 / 12 | 1 | 25 | 23 | 10, 6, 11, 8, 5, 8 | b2 +1 ×6, b8 +1 ×5 | b2 +1, `mismatched:3:` |
| `r03-g13-quad` | solved | 11 / 24 | 11 | 289 | 265 | 9, 1, 2, 7, 7 | b0 +1 ×6, b2 −1 ×2, b9 +1 ×3 | b0 +1, `mismatched:1:` |
| `r03-g13-star` | solved | 10 / 30 | 1 | 37 | 34 | 3, 8, 8, 5, 4 | b6 −1, b8 +1 ×5, b18 +1 ×4 | b6 +1, `mismatched:7,11:` |
| `r03-g13-tall` | solved | 11 / 40 | 12 | 313 | 287 | 2, 1, 5, 7, 3, 3, 11 | b0 −1, b2 +1, b11 +1 ×4, b17 +1 ×5 | b0 +1, `mismatched:1:` |
| `r03-g13-wide` | solved | 10 / 60 | 11 | 61 | 56 | 7, 3, 11, 6, 8, 8, 5, 1 | b0 −1 ×2, b8 +1, b21 −1 ×5, b27 +1 ×2 | b0 +1, `mismatched:1:` |

(— means no witness.) Every witness fits its level budget (`r03-g13-pair` exactly). The two `certifiedImpossible`
fixtures are proven unsolvable, so their flags are honest. The work equals R03-G13-01's pinned product-search count on
the four levels it pins, because the keeper only records solutions. The model also proposes 20 small fixtures (12 …
1,728 settings) covering unique, several, none and trivial outcomes, both tie rules, wrap traps up and down, a tie at
distance 6 through 0, a witness longer than its budget, a dishonest flag (solvable but flagged), two root refutations
(one per constraint) and three-lamp levels; every certificate verifies and every witness replays legally with a turn
count equal to the brute-force minimum.

## Replay, invalid actions, UI and limits

- **Replay strategy:** the solver is a pure function of level, start and budget. The replay digest is pinned on the
  host and both simulators, so it is equal across process launches.
- **Invalid action:** an invalid request is refused with a typed error and nothing is computed. Invalid play actions
  keep R03-G13-01's typed rejections and cues (`pinnedLamp`, `unknownLamp`, `badDirection`, `budgetExhausted`,
  `staleTick`, `levelEnded`, …); the replay digest records the unchanged state after each one.
- **UI behaviour:** none in this feature. Hints (R03-G13-07) will use the witness and the contrast.
- **Code-only art acceptance:** this feature draws nothing. GL screenshots captured from the renderer start with the
  scene and look features (R03-G13-04 and R03-G13-05).
- **Limits:** default work budget 4,000,000 nodes; certificates up to 65,536 entries; test levels stay small, so that
  each test class runs in under 30 seconds locally (measured, not asserted on CI).

## Counterexamples (real cases the solver must catch)

All three were checked by the independent model's enumeration of every setting on 2026-12-25; the tests repeat it.

1. **Turning down through 0 (the ring).** `r03-g13-cx-turn-down` (proposal; 12 settings): 2 × 2, lamps r0c0 (hue 1)
   and r1c1 (hue 5, pinned), one marked flower r0c1 with bloom 3, panes 0 and 0, budget 6. Only hue 10 on r0c0 solves
   (10 + 5 = 15 = 3). The witness is r0c0 −1 three times (1 → 0 → 11 → 10), 3 turns, unique, work 13, 12 certificate
   entries; the contrast is r0c0 +1 with `mismatched:1:`. A solver without the ring would count 9 turns (+1 nine
   times).
2. **Two lamps must change together.** `r03-g13-cx-together` (proposal; 144 settings): 2 × 3, lamps r0c0 and r0c2
   (hues 0, 0, both turnable), flowers r0c1 (marked), r1c0 and r1c2, every bloom 2, every pane 0, budget 6. Turning one
   lamp by 2 opens the marked flower but also a stray one (hues 0, 2 read `mismatched::5`, hues 2, 0 read
   `mismatched::3`). The solver must return hues 1, 1 (r0c0 +1, r0c2 +1; 2 turns, 2 changed lamps; 10 solutions, work
   145, 133 certificate entries) with contrast r0c0 +1, `mismatched:1:3`. A keeper that ignored stray flowers would
   keep hues 0, 2.
3. **A flower decided by a pinned lamp alone (root refutation).** `r03-g13-cx-root` (proposal; 12 settings,
   `certifiedImpossible`): 2 × 3, lamps r0c0 (hue 4, pinned) and r0c2 (hue 0), marked flowers r1c0 (bloom 7) and
   r1c2 (bloom 0), panes 0 and 0, budget 6. Flower r1c0 is lit only by the pinned lamp (mix 4, bloom 7), so the empty
   prefix is refuted: `unsolvable` after 1 node with the one-entry certificate `deadEnd([], 0)`, which the checker
   accepts with count 0 and so proves the flag honest. A solver that judged only full settings would spend 13 nodes
   and keep 12 entries.

R03-G13-01's own counterexamples back User Story 3: `r03-g13-cx-twins` and `r03-g13-cx-shadow` (144 settings each,
`certifiedImpossible`) return `unsolvable` with work 157 and 144-entry certificates the checker accepts.

## Rejection as a duplicate

The feature is rejected in any of these cases:

- `SpectrumGardenCore` already has a solver;
- it would add a second search, certificate, cheapest-solution keeper, contrast loop, fingerprint chain, replay loop
  or ring arithmetic beside the shared pieces, or a private copy of `CheapestDialSearch.run`;
- it would add a second prefix judgement or mix beside the light's `firstViolation`, `violates` and `physicalJudge`.

None of these holds (checked 2026-12-25: `SpectrumGardenCore` holds the level, light, play and puzzle only).

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass; the simulator tests pass with the replay digest on both runtimes.
- The API baseline is unchanged; every R03-G13-01 pin is unchanged.
- The reference regression passes in two chunks, and the gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/SpectrumGarden/Core/SpectrumGardenSolver.swift`: the search, the witness, the turn
  order, the contrast, the results and the errors.
- `Packages/ExperiencesRound03/SpectrumGarden/Core/SpectrumGardenReplay.swift`: the replay digest, the witness
  actions, the witness and certificate checkers, and the R03-F07 parts.
- Edit: `SpectrumGardenPuzzle.swift` gets `isBoard(_:)` (FR-R03G1302-007).
- Tests: `SpectrumGardenSolverTests.swift` and `SpectrumGardenReplayTests.swift` in `SpectrumGarden/CoreTests/`.

## Assumptions

- Every board is reachable from every other board by single legal turns (every dial is a ring), so the turn count of
  clarification 3 is the true fewest-moves distance; the tests check it against `PuzzleValidator` and a breadth-first
  count on small levels.
- Curriculum caps, such as the source's solver depth per world (14 … 50 moves) and distinct controls per world, are
  R03-G13-03's rules, not solver limits.
- **Traceability:** builds on R03-G13-01 (the rules, light, play and puzzle contract; pass 2026-12-25), on R03-G03-02
  (the shared search, certificate and chain; pass 2026-12-04), on R03-G06-02 (the shared replay loop; pass
  2026-12-05), on R03-G07-02 (the shared keeper and contrast search; pass 2026-12-06) and on R03-G11-02 (the lifted
  search-and-keep step; pass 2026-12-25).
- **Source provenance:** round3.md (the Spectrum Garden design: balance light wavelengths to make responsive flowers
  bloom in a pattern, the solver basis "constraint propagation + backtracking with uniqueness proof", a
  machine-checkable win witness, rejection cases and a replay hash equal across launches).
