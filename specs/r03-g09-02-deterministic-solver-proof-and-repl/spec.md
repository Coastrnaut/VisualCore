# Feature Specification: R03-G09-02 — Polar Waveglass: deterministic solver, proof and replay

**Feature Branch**: `r03-g09-02-deterministic-solver-proof-and-repl` (spec directory only; work on `main`)

**Created**: 2026-12-11

**Status**: Draft

**Ledger gate**: R03-G09-02 (migration ledger, game feature of experience R03-G09) · FR-R03G0902-###,
SC-R03G0902-###, T-R03G0902-###

**Input**: the archived R03-G09-02 `/speckit-specify` prompt (round3.md line 9778) with the canonical overrides of the
invocation. Feature contract: "Make solver produce machine-checkable win witness and rejection cases; replay hash
equal across process launches." Solver basis: "bounded integer-frequency enumeration + adaptive swept-segment
collision".

Canonical overrides:

- **Packaging (ADR-0009).** This feature extends `PolarWaveglassCore` in `Packages/ExperiencesRound03` (R03-G09-01,
  pass 2026-12-11) and adds no app target. Levels and their curriculum are R03-G09-03's work. This feature works on
  any valid level, including the fixtures and counterexample levels of R03-G09-01.
- **Device-only items:** none (pure logic). **Owner-only items:** none. No device work before ImplementationLock-100.
- **Shared features used (all committed):**
  - R03-G03-02 (`ProductSearch`, `ProductRefutation`, `RefutationChecker`, `FingerprintChain` in
    VisualCoreSimulation): the search, its certificate and the chain under the replay digest.
  - R03-G07-02 (`CheapestSolution`, `PuzzleContrast` in VisualCoreSimulation): the keeper of the cheapest solution
    and the contrast search.
  - R03-G06-02 (`PuzzleReplay` in VisualCoreSimulation): the replay digest of a play over actions and the state a
    `PuzzleRules` reaches by a move list.
  - R03-F07 (`LevelWitness`, `LevelPipeline`): the witness is shaped so that R03-G09-03 can store it.
  - R02-F23 (`PuzzleValidator`): an independent check of small levels through `PolarWaveglassPuzzle`.
  - R03-G04-02 (`RingTurns.distance`, `plan`, `stepped` in VisualCoreMath): the fewest dial steps and their direction
    on the twist ring of 24 or on a lens's sorted allowed petal or amplitude list.
  - R03-G09-01: the level, the rim (`variables`, `domain`, `setting(_:values:)`, `constraintCount`,
    `firstViolation(_:prefix:)`, `violates(_:prefix:constraint:)`, `judge`, `physicalJudge`, `stepped`, `dialSteps`),
    the play (`PolarWaveglassPlay`, `PolarWaveglassAction`, `Outcome`) and the puzzle contract
    (`PolarWaveglassPuzzle`, `Move`), and the shared `CyclicProfile` under the rim.
- **Reuse (owner ruling of 2026-12-03).** Every piece above is used unchanged. The sound and exact prefix judgement the
  search needs already exists in the rim (R03-G09-01 built it, analyze amendment A1), and so does the dial distance
  (`dialSteps`). No second judge, no private keeper and no private contrast loop is written. The plan audits the
  earlier solvers (R03-G07-02, R03-G08-02) for any further game-free piece this solver would copy.
- **Model:** R03-G08-02 (Phase Prism's solver, pass 2026-12-11) supplies the result shape: a witness of fewest moves,
  a refutation certificate as the uniqueness proof, a contrast and a replay digest. In the source's words the solver is
  a "bounded integer-frequency enumeration": the variables are the adjustable lenses' whole petal counts, amplitudes
  and twists, enumerated within a work budget. The "adaptive swept-segment collision" of the source is R03-G09-01's
  exact swept-interval shard test, judged on full settings, and its window-interval test on partial ones.

## Product meaning

For any level, the solver answers whether the lens dials can be set so that the rim's crests are exactly the gates,
each crest inside its window, and no rim segment sweeps through a shard. If they can, it returns:

- the setting a player reaches with the fewest dial steps, and the steps themselves;
- how many settings solve the level, and whether the solving setting is unique.

It also returns two things a checker can verify without trusting the solver. The first is a proof of the solution
count, including that no other setting solves. The second is one tempting wrong step from the solution that the rim
rejects, with its reason. Replaying any list of actions gives a hash that is the same in every process and on every
platform.

## Clarifications

### Session 2026-12-11 (specify; decisions recorded autonomously)

- Q: What are the search variables and their values? → A: `PolarWaveglassRim.variables(level)`: the adjustable dials
  lens by lens, petals, amplitude and twist within a lens (the control order of R03-G09-01). A variable's values are
  `PolarWaveglassRim.domain(level, variable)`: the sorted allowed list for petals or amplitude, 0 … 23 for a twist. A
  value is an index into that list, and `setting(level, values:)` turns a full value vector into a setting. Fixed
  dials are not variables. The number of settings is at most 1,000,000 by R03-G09-01's level rule (code `settings`).
- Q: What are the constraints, and how does a branch end? → A: The rim's own numbering (R03-G09-01): constraint g is
  gate g, constraint `gates` is the stray-crest rule, constraint `gates + 1 + s` is shard s (`constraintCount`). At
  every prefix, the root included, the search asks `PolarWaveglassRim.firstViolation(level, prefix:)`. On a partial
  prefix it reports only a gate whose radius interval over every completion misses its window, which holds for every
  completion; on a full prefix it is exact and nil exactly when the setting solves. So a dead end never contains a
  solving setting. The judgement is the physical one (`certifiedImpossible` plays no part), so the search proves or
  disproves the flag.
- Q: Which cost does the witness minimise? → A: The **step count** `PolarWaveglassRim.dialSteps(level, from: start,
  to: target)`: the sum over the adjustable dials of `RingTurns.distance` (petals and amplitude between their indices
  in the allowed list, twist on the ring of 24). Every dial step costs one move. Ties go to the fewest changed
  variables, then to the lexicographically smallest value vector, exactly as `CheapestSolution` keeps them when
  solutions are recorded in odometer order.
  - Every dial step is always legal (each dial wraps on its ring, no other limit exists), and steps of different dials
    commute, so the step count is the fewest moves of the level. The tests check this against `PuzzleValidator` and a
    breadth-first count on small levels.
- Q: In which order are the witness steps listed? → A: Variable by variable in `variables` order, each variable's steps
  from `RingTurns.plan` between the start and target indices (+1 on a tie, so a twist half-way round turns forward).
  The puzzle accepts every step, because every step is legal.
- Q: What is the proof? → A: The shared `ProductRefutation` of the search. The checker's judgements come from the rim's
  public rules only: "does this prefix violate constraint c" is `violates(level, prefix:, constraint:)`; "is this full
  setting solved" is `firstViolation(level, prefix: values) == nil`. The certificate is kept up to 65,536 entries.
  Past that the result keeps its verdict and counts, and `certificate: nil` says the proof was not kept.
- Q: Which wrong step is the rejection case? → A: `PuzzleContrast.first(PolarWaveglassPuzzle(level:), from: target,
  reason:)` with the reason the physical judgement of the result (nil when `solved`): the first move of the puzzle's
  fixed move order whose setting does not solve, with that judgement (`gateMissed`, `crestOutsideWindow` with the exact
  radius, `strayCrest` or `shardCrossed` with the swept interval). The result says `noContrast` when every single step
  from the target still solves.
- Q: Which existing level shows an impossibility proof? → A: counterexample 1 of R03-G09-01
  (`r03-g09-cx-single-lens`): none of its 48 settings solves, and it carries `certifiedImpossible`. The solver must
  return `unsolvable` with a certificate the checker accepts, which proves the flag honest.
- Q: Which start settings does the solver accept? → A: Exactly the boards of the level: one petal count, amplitude and
  twist per lens, each petal count and amplitude in its allowed list, each twist in 0 … 23 and every fixed twist at its
  level value. This is exactly where `dialSteps(level, from: level.startSetting, to: start)` is defined, so a new
  public `PolarWaveglassPuzzle.isBoard(_:)` (proposal) states the rule through it and adds no second check.
  Verification always starts from the level's start setting; a solve from another start serves queries only, such as
  hints.
- Q: What are the public names and errors? → A: Mirroring R03-G08-02 (proposal):
  - `PolarWaveglassSolver.solve(_:start:budget:) throws(PolarSolverError) -> PolarSolverResult`, with
    `defaultBudget` 4,000,000, `maxBudget` 100,000,000 and `certificateLimit` 65,536;
  - `PolarSolverError.budget(Int)` and `.start(String)`, reason code `r3-g09.solver`, budget checked first;
  - `PolarSolverResult`: `solved(PolarWitness)`, `trivial(PolarWitness)`, `unsolvable(work:certificate:)`,
    `undecided(work:)`;
  - `PolarWitness` (`target`, `moves`, `changedVariables`, `solutionCount`, `work`, `contrast`, `certificate`,
    `contradictsFlag`, plus the computed `moveCount` and `isUnique`) and `PolarContrast(move:reason:)`;
  - `PolarWaveglassReplay`: `digest(_:actions:)`, `actions(for:)`, `verify(_:witness:)`, `verifyCertificate(_:_:)`
    and `pipelineParts(_:)`;
  - `PolarWitness.contrast` is optional: nil is "noContrast" (clarify session).
- Q: How are witness steps played, given the move budget and the impossibility flag? → A:
  `PolarWaveglassReplay.actions(for:)` turns move i (0-based) into `.step(control: move.variable.controlID,
  direction:, tick: i + 1)`, then `.commit(tick: n + 1)`. The play ends `solved` exactly when n ≤ the level budget
  and the level is not `certifiedImpossible`; past the budget the play refuses step n + 1 with `budgetExhausted`, and a
  `certifiedImpossible` level ends its commit `impossible`. `verify` returns false in both cases, while the puzzle
  check of the moves (`PuzzleReplay.replayed` reaching the target, `physicalJudge` solved) still runs.
  `contradictsFlag` is true exactly for a solved or trivial result on a `certifiedImpossible` level.
- Q: Which categories of the prompt do not apply? → A: Camera and gesture timing, geometry, normals, shading,
  persistence, the level catalog, renderer fallback paths and D3 resource caps belong to R03-G09-03 … 07 and the
  device campaign; this feature is pure CPU logic with no stored state. Its only resource bound is the work budget and
  the certificate limit, both fixed above.

### Session 2026-12-11 (clarify; resolved autonomously from the committed code)

The answers below were read from the committed sources: `ProductSearch.run(domainSizes:budget:keepLimit:violated:
onSolution:) throws(ProductSearchError) -> ProductSearchOutcome` (`work`, `finished`, a saturating `solutionCount`,
`refutation`), `RefutationChecker.verify(_:violates:solves:) throws(RefutationError) -> Int`,
`CheapestSolution(start:costs:)` with `record(_:) -> Bool`, `best`, `bestCost` and `bestChanged`,
`PuzzleContrast.first(_:from:reason:)`, `PuzzleReplay.digest(from:actions:apply:fingerprint:)` and
`replayed(_:moves:from:)`, `RingTurns.distance`, `plan`, `wrapped` and `stepped`; the model `PhasePrismSolver` and
`PhasePrismReplay` (R03-G08-02); and in `PolarWaveglassCore`: `PolarWaveglassRim.variables`, `domain`,
`setting(_:values:) -> PolarSetting?`, `constraintCount`, `firstViolation(_:prefix:) -> Int?`,
`violates(_:prefix:constraint:) -> Bool`, `physicalJudge`, `dialSteps(_:from:to:) -> Int?`, `PolarWaveglassPuzzle`
(`moves(in:)`, `apply(_:to:)`, `isSolved(_:)`, `Move(variable:direction:)`), `PolarWaveglassAction.step(control:
direction:tick:)`, `.commit(tick:)`, `PolarWaveglassPlay.apply(_:) -> Result<Outcome, ActionRejected>` and its
`fingerprint`.

- Q: The cost rows (`RingTurns.distance` from each start index to every domain index) and the expansion of a value
  change into ±1 steps (`RingTurns.plan` per variable) are written out by hand in `PhasePrismSolver`,
  `HarmonicArchipelagoSolver` and `GradientLocksmithSolver`; does this solver copy them a fourth time? → A: No. Both
  loops are game-free, so by the owner's reuse rule they are lifted into `RingTurns` in VisualCoreMath (proposal:
  `RingTurns.costRows(from:sizes:) -> [[Int]]` and `RingTurns.steps(from:to:sizes:) -> [(index: Int, delta: Int)]`),
  with `///` docs, API baseline lines and tests that equal the hand-written loops on every input of small rings. Both
  return nil, never trap, when the lists differ in length, a size is below 1 or an index lies outside its ring. This
  solver uses them; the three earlier solvers stay as they are (completed work stays completed).
  - Rejected: a fourth private copy (the reuse rule); rewriting the earlier solvers (no failing test asks for it).
- Q: How does the search call the rim, and what does the certificate checker judge? → A: The search's
  `violated(prefix)` is `PolarWaveglassRim.firstViolation(level, prefix: prefix)` directly: its prefix is already a
  list of domain indices in `variables` order. On a partial prefix it reads no start value (it bounds each gate's
  radius over every completion), so the search does not depend on the start; only the costs do. The domain sizes are
  `domain(level, v).count` per variable. The checker's `violates(prefix, c)` is `violates(level, prefix:, constraint:
  c)` for a prefix no longer than the variable count, and `solves(values)` holds exactly when `values.count` equals
  the variable count, `setting(level, values:)` exists and `firstViolation(level, prefix: values)` is nil; a
  certificate whose domain sizes differ from the level's is refused before any check.
  - Rejected: a second, solver-private judgement.
- Q: How is the start given and refused, and how is a start value turned into an index? → A: `start: PolarSetting? =
  nil` (nil means the level's start). The budget is checked first (`.budget(n)`), then `isBoard` (`.start("board")`),
  then each variable's start value is looked up in its domain; for a board every lookup succeeds. A test-only internal
  entry judges only full settings (the plain enumeration of SC-R03G0902-002).
- Q: How does the result say there is no contrast? → A: `contrast: PolarContrast?` is nil exactly when every move of
  the puzzle's move list from the target still solves ("noContrast" in this spec means nil). Before a witness is
  built, the kept setting is judged again by `firstViolation` and `physicalJudge`; a disagreement would be reported
  `undecided`, never as a wrong witness.
- Q: How is the replay digest formed, and what are the pipeline parts? → A: `PuzzleReplay.digest(from:
  PolarWaveglassPlay(level:), actions:, apply:, fingerprint:)` with `apply` calling `PolarWaveglassPlay.apply` and
  ignoring its result, and `fingerprint` the play's `fingerprint`; the digest is SHA-256 lowercase hex (64
  characters). `pipelineParts(_:)` returns the witness moves, the move count and the work, the R03-F07
  `LevelWitness` parts. The pinned 20-action list on `r03-g09-fx-small` mixes accepted steps, a refused fixed-dial
  step, a stale tick, undo, redo, restart and commits.
- Not applicable here (owner delegation): camera and gesture timing, geometry, normals, shading, persistence, the
  level catalog, renderer fallback paths and D3 resource caps (R03-G09-03 … 08 and the device campaign).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every solvable level has a minimal, checkable witness (Priority: P1)

The engineer asks the solver for a level's witness. Within a work budget, the solver searches the dials and returns
the target setting, the step list from the start of minimal length, and the number of solving settings. A checker
replays the steps through the play, commits, and confirms `solved` without using the solver.

**Why this priority**: the curriculum (R03-G09-03) and the hints (R03-G09-07) need a proven solution for every level.

**Independent Test**: on every R03-G09-01 fixture and counterexample level and on at least 20 small fixed levels,
every witness replays to `solved` (within the level budget, not `certifiedImpossible`), and its step count and
solution count equal an independent brute force over all settings judged with the public judgement only. Its step
count equals `PuzzleValidator`'s shortest solution.

**Acceptance Scenarios**:

1. **Given** the certified fixture `r03-g09-fx-small` (lens 0 at petals 4, amplitude 2, twist 10), **When** the
   solver runs, **Then** the target is lens 0 at petals 3, amplitude 1, twist 9, the steps are lens0.petals −1,
   lens0.amplitude −1, lens0.twist −1 (3 steps), the solution count is 1 and the steps, played and committed, end in
   `solved`.
2. **Given** a level with no solving setting, **Then** the solver returns `unsolvable` with the work spent and a
   certificate, never a wrong witness.

### User Story 2 - The search prunes by windows, backtracks and fails closed (Priority: P1)

The search never runs unbounded. Its work budget is counted in visited search nodes. At every prefix the rim's prefix
judgement is asked, and a branch that every completion fails is abandoned. A search that would exceed the budget
returns `undecided` with the work spent; it is never reported as solvable or unsolvable on partial evidence.

**Why this priority**: an unbounded or unsound search could ship an unsolvable level or hang the compiler.

**Independent Test**: a level that needs more work than a small budget returns `undecided`, and with an ample budget
it returns its result; the reported work equals the counted nodes. On every small level the pruning search and a plain
enumeration give identical witness, counts and verdict.

### User Story 3 - Uniqueness and impossibility are proven, not asserted (Priority: P1)

Every decided level within the certificate limit gets a refutation certificate in its result. The shared checker
re-verifies it from the level alone and confirms the solution count: 1 for a unique level, 0 for an unsolvable one
such as `r03-g09-cx-single-lens` or `r03-g09-cx-swept-shard`.

**Why this priority**: a claimed unique or impossible level that is not is a defect a player can meet.

**Independent Test**: every certificate of the small levels is accepted and its count equals the brute force; three
tampered certificates are refused (a dead end that some completion solves, a gap, and a listed solution that does not
solve).

### User Story 4 - Each level carries a rejection case (Priority: P1)

For a solvable level the solver returns one contrasting step from the witness target. The rim judges it as not
solving and the solver gives the reason a commit would report (a missed gate, a crest outside its window with its
radius, a stray crest, or a crossed shard with its swept interval), so that tests and hints can show "this nearly
blooms, but…".

**Why this priority**: the feature contract asks for rejection cases next to every witness.

**Independent Test**: for each solvable fixture with witness steps + 1 ≤ budget that is not `certifiedImpossible`,
play the witness, then the contrast, then commit: the outcome is exactly `failedCommit(reason)` with the reported
reason. On every other fixture the reason equals the physical judgement of the contrast setting.

### User Story 5 - Replays hash identically across launches and platforms (Priority: P2)

Any action list replayed on a level gives a replay digest: the shared fingerprint chain over the play state before the
first action and after each action, through `PuzzleReplay`. The digest is the same in every process launch and on
every platform, and a changed action changes it.

**Why this priority**: replays back the curriculum's witness files and the regression suites; P2 because the kernel's
fingerprints are already pinned.

**Independent Test**: the digest of a fixed 20-action list on `r03-g09-fx-small` equals a pinned constant on the host
and both simulators, and one changed action gives a different digest.

### Edge Cases

- **The start already solves:** R03-G09-01 does not refuse such a level at load, and a solve from another start can
  meet one too. The result is then `trivial`, with 0 steps. Refusing trivial levels is a curriculum rule (R03-G09-03).
- **Ties:** clarification 3 decides them: step count, then changed variables, then lexicographic values.
- **A twist at half the ring** (distance 12) or an allowed list of even length at half its length: `RingTurns.plan`
  turns +1, so the witness is fixed.
- **Two adjustable lenses that can swap equal values** give two solving settings for one rim: the solution count is
  per setting (R03-G09-01 clarification 5), so the result is solved but not unique.
- **A gate whose window no completion can reach** is reported at the first prefix that decides it, the root included;
  if no dial can reach it, the level is `unsolvable` with a single dead end covering the whole space.
- **`certifiedImpossible` levels** are searched on the physical judgement like any level. `unsolvable` with a
  certificate proves the flag honest; a witness on such a level proves the flag false, and the result carries it, so
  that R03-G09-03 refuses the level.
- **A level with no adjustable dial** has one setting and no variables: the result is `trivial` or `unsolvable` after
  one node.
- **A witness longer than the level budget:** the solver reports the true minimum; the play refuses the step after the
  budget with `budgetExhausted`, so the witness checker returns false.
- **Work budget limits:** a budget of 0 or below, or above 100,000,000, is refused. The default is 4,000,000 nodes,
  which covers every legal level without pruning: with at most 1,000,000 settings and every domain at least 2 values,
  a full enumeration visits fewer than 1 + 2 · 1,000,000 nodes.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0902-001**: The solver MUST search the variables of clarification 1 depth first in `variables` order with
  values in domain order (odometer order), through the shared `ProductSearch`.
- **FR-R03G0902-002**: The search MUST be exact: it asks `firstViolation(level, prefix:)` at every prefix, the root
  included, abandons exactly the branches that call reports, and counts every solving full setting.
- **FR-R03G0902-003**: The witness MUST minimise the step count of clarification 3 from the start, with ties broken by
  fewest changed variables and then the lexicographically smallest value vector, kept by the shared
  `CheapestSolution`.
- **FR-R03G0902-004**: The witness MUST list its steps as puzzle moves in the order of clarification 4, and every step
  MUST be accepted by `PolarWaveglassPuzzle.apply`.
- **FR-R03G0902-005**: The solver MUST be bounded by a work budget counted in visited search nodes (the root and every
  prefix extended), and MUST return `undecided(work:)` when the budget runs out before the search ends.
- **FR-R03G0902-006**: Results MUST be `solved(witness)`, `trivial(witness)`, `unsolvable(work:, certificate:)` or
  `undecided(work:)`; the witness carries the target, moves, changed variables, solution count, work, contrast,
  certificate and `contradictsFlag` (clarification 9).
- **FR-R03G0902-007**: The puzzle MUST expose the board rule of clarification 8 (`PolarWaveglassPuzzle.isBoard`), and
  the solver MUST refuse a start that is not a board before any work.
- **FR-R03G0902-008**: For a solved or trivial witness the solver MUST report the contrast of clarification 6 through
  the shared `PuzzleContrast`, or no contrast (nil) when none exists.
- **FR-R03G0902-009**: A witness checker MUST re-verify a witness from the level's start setting using only the public
  rules: the puzzle accepts every step, the target is reached and `physicalJudge` is `solved`; and the play over the
  witness actions plus a commit ends `solved` exactly when the steps fit the level budget and the level is not
  `certifiedImpossible`.
- **FR-R03G0902-010**: A replay digest MUST hash the play's state fingerprint before the first action and after each
  action through the shared `PuzzleReplay` and `FingerprintChain`, refused actions included (their state is
  unchanged).
- **FR-R03G0902-011**: Every input MUST be validated before any work: a work budget outside 1 … 100,000,000 or a start
  that is not a board is refused with a typed `ReasonCodedError` (reason code `r3-g09.solver`).
- **FR-R03G0902-012**: The witness MUST convert to the R03-F07 shape (solution moves, shortest, explored), and
  `PuzzleValidator.certify` MUST agree with it on small levels (valid, shortest equal to the step count).

### Input schema (proposal)

| Field | Type | Rule |
|---|---|---|
| `level` | `PolarWaveglassLevel` | any valid level (R03-G09-01) |
| `start` | `PolarSetting` | a board of the level (clarification 8); default the level's start |
| `budget` | integer | work budget in nodes, 1 … 100,000,000; default 4,000,000 |
| `actions` (replay) | `[PolarWaveglassAction]` | any list; refused actions are recorded as unchanged states |
| `witness` (checker) | solver witness | checked against the level's start only |
| `certificate` (checker) | `ProductRefutation` | checked against the level alone |

### Key Entities

- **Witness**: the target setting, the steps, the changed variables, the solution count, the work, the contrast, the
  certificate and the flag contradiction.
- **Contrast**: one puzzle move from the target and the judgement it earns.
- **Certificate**: the shared refutation over the variables' domains.
- **Replay digest**: the fingerprint chain over a play.

## Success Criteria *(mandatory)*

- **SC-R03G0902-001**: For every R03-G09-01 fixture and counterexample level and at least 20 small fixed levels (each
  at most 4,096 settings), the verdict, step count and solution count equal an independent brute force, and every
  witness passes the checker.
- **SC-R03G0902-002**: The pruning search equals a plain enumeration on 100% of the small levels.
- **SC-R03G0902-003**: The budget is honoured: a fixed level returns `undecided` at a budget below its need and its
  result at the default, with the reported work equal to the counted nodes; budgets 0 and 100,000,001 are refused.
- **SC-R03G0902-004**: Every certificate of the small levels is accepted and proves the brute-force count; 3 tampered
  certificates are refused.
- **SC-R03G0902-005**: Every reported contrast's reason equals the physical judgement of the contrast setting; on every
  eligible fixture the play commit after the contrast reports exactly that reason; one level (a single one-petal lens
  with only its amplitude adjustable and a window wide enough for every amplitude) reports `noContrast`.
- **SC-R03G0902-006**: The replay digest of a fixed 20-action list matches a pinned value on 3 of 3 platforms (host,
  iOS 27.2 and 26.5 simulators), and one changed action changes it.
- **SC-R03G0902-007**: `PuzzleValidator.certify` agrees with the solver (valid, shortest equal to the step count) on
  every small solvable level with a unique solution, and the step count equals a breadth-first move count.
- **SC-R03G0902-008**: The three counterexamples below are reported exactly as written, and every R03-G09-01 pin is
  unchanged.
- **SC-R03G0902-009**: The two lifted ring helpers equal the hand-written loops on every start and target of rings
  1 … 6 and 24 in lists of 1 entry, and on lists of 2 and 3 entries over those sizes with a ring of 24 sampled at
  fixed positions (0, 1, 11, 12, 13, 23 or fewer; the full 3-entry product is about 191 million cases), and return nil
  on each of the 3 bad shapes; every existing `RingTurns` test still passes. (Implement amendment 2026-12-11: the
  exhaustive 3-entry wording was unbounded; bounded by arithmetic per the short-test rule.)

## Replay, invalid actions, UI and limits

- **Replay strategy:** the solver is a pure function of level, start and budget. The replay digest is pinned on the
  host and both simulators, so it is equal across process launches.
- **Invalid action:** an invalid request is refused with a typed error and nothing is computed. Invalid play actions
  keep R03-G09-01's typed rejections and cues; the replay digest records the unchanged state after each one.
- **UI behaviour:** none in this feature. Hints (R03-G09-07) will use the witness and the contrast.
- **Code-only art acceptance:** this feature draws nothing. GL screenshots captured from the renderer start with the
  scene and look features (R03-G09-04 and R03-G09-05).
- **Limits:** default work budget 4,000,000 nodes; certificates up to 65,536 entries; test levels stay small, so that
  each test class runs in under 30 seconds locally (measured, not asserted on CI).

## Counterexamples (real cases the solver must catch)

All three are R03-G09-01 fixtures whose settings were enumerated there; the tests repeat that enumeration.

1. **A single lens cannot bloom unevenly.** On `r03-g09-cx-single-lens` (one 2-petal lens, gates 150° apart) every one
   of the 48 settings is refuted: the solver returns `unsolvable` with a certificate that the checker accepts with
   count 0, proving its `certifiedImpossible` flag honest. On `r03-g09-cx-two-modes` (a second lens of 1 petal,
   amplitude 1, twist adjustable from 0) the solver returns a unique witness with the first lens at its start and the
   new lens at twist 3, 3 steps away (lens1.twist +1 three times).
2. **A petal at the gate is not a petal in the window.** From the board of `r03-g09-cx-long-petal` (lens 0 at petals
   3, amplitude 2, twist 9), whose crests lie exactly at the three gate spokes but with radius 112 outside the window
   94 … 98, a solver that checked crest positions only would return the start as `trivial`. The solver must return
   the fixture's target (petals 3, amplitude 1, twist 9), 1 step away (lens0.amplitude −1).
3. **A rim that passes a shard between two spokes still crossed it.** On `r03-g09-cx-swept-shard` (the fixture with a
   second shard, sector 1, band 88 … 92), a solver that tested only the spoke radii would return the fixture's
   solution, where spokes 1 and 2 have radii 86 and 94. The solver must return `unsolvable`: all 216 settings are
   refuted, and the certificate is accepted with count 0.

## Rejection as a duplicate

The feature is rejected in any of these cases:

- `PolarWaveglassCore` already has a solver;
- it would add a second search, certificate, cheapest-solution keeper, contrast loop, fingerprint chain, replay loop
  or ring arithmetic beside the shared pieces;
- it would add a second prefix judgement, board check or dial distance beside the rim's `firstViolation`, `violates`
  and `dialSteps`;
- the lifted `RingTurns` helpers would duplicate an existing shared function (none exists on 2026-12-11: `RingTurns`
  holds `distance`, `plan`, `wrapped` and `stepped`, and `CheapestSolution` takes its costs ready-made).

None of these holds (checked 2026-12-11: `PolarWaveglassCore` holds the level, rim, play and puzzle only).

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass; the simulator tests pass with the replay digest on both runtimes.
- The API baseline is updated if a shared piece changes, and every R03-G09-01 pin is unchanged.
- The reference regression passes in two chunks, and the gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/PolarWaveglass/Core/PolarWaveglassSolver.swift`: the search, the witness, the step
  order, the contrast, the results and the errors.
- `Packages/ExperiencesRound03/PolarWaveglass/Core/PolarWaveglassReplay.swift`: the replay digest, the witness
  actions, the witness and certificate checkers, and the R03-F07 parts.
- Edit: `PolarWaveglassPuzzle.swift` gets `isBoard(_:)` (FR-R03G0902-007).
- Edit: `Packages/VisualCore/Sources/VisualCoreMath/RingTurns.swift` gets the two lifted helpers of the clarify
  session, with tests in `Packages/VisualCore/Tests/VisualCoreMathTests/` and lines in
  `docs/api/visualcore-public-api.txt`.
- Tests: `PolarWaveglassSolverTests.swift` and `PolarWaveglassReplayTests.swift` in `PolarWaveglass/CoreTests/`.

## Assumptions

- Every board is reachable from every other board by single legal steps, so the step count of clarification 3 is the
  true fewest-moves distance; the tests check it against `PuzzleValidator` and a breadth-first count on small levels.
- Curriculum caps, such as settings per band, solver work per world and certificate size, are R03-G09-03's rules, not
  solver limits.
- **Traceability:** builds on R03-G09-01 (the rules, rim, play and puzzle contract; pass 2026-12-11), on R03-G03-02
  (the shared search, certificate and chain; pass 2026-12-03), on R03-G06-02 (the shared replay loop; pass
  2026-12-05), on R03-G07-02 (the shared keeper and contrast search; pass 2026-12-06) and on R03-G08-02 (the result
  shape; pass 2026-12-11).
- **Source provenance:** round3.md (the Polar Waveglass design: radial and angular wave modes that turn a disk into an
  iris, the solver basis "bounded integer-frequency enumeration + adaptive swept-segment collision", a
  machine-checkable win witness, rejection cases and a replay hash equal across launches).
