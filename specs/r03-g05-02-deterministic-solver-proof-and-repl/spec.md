# Feature Specification: R03-G05-02 — Color Alchemy Spires: deterministic solver, proof and replay

**Feature Branch**: `r03-g05-02-deterministic-solver-proof-and-repl` (spec directory only; work on `main`)

**Created**: 2026-12-04

**Status**: Draft

**Ledger gate**: R03-G05-02 (migration ledger, game feature of experience R03-G05) · FR-R03G0502-###,
SC-R03G0502-###, T-R03G0502-###

**Input**: the archived R03-G05-02 `/speckit-specify` prompt (round3.md line 5518) with the canonical overrides of the
invocation. Feature contract: "Make solver produce machine-checkable win witness and rejection cases; replay hash
equal across process launches." Solver basis: "constraint propagation + backtracking with uniqueness proof".

Canonical overrides:

- **Packaging (ADR-0009).** This feature extends `ColorAlchemySpiresCore` in `Packages/ExperiencesRound03`
  (R03-G05-01, pass 2026-12-04) and adds no app target. Levels and their curriculum are R03-G05-03's work. This
  feature works on any valid level, including the ten fixtures of R03-G05-01.
- **Device-only items:** none (pure logic). **Owner-only items:** none. No device work before ImplementationLock-100.
- **Shared features used:**
  - R03-G03-02 (`ProductSearch`, `ProductRefutation`, `RefutationChecker`, `FingerprintChain` in
    VisualCoreSimulation): the search, its certificate and the replay digest.
  - R03-F07 (`LevelWitness`, `LevelPipeline`): the witness is shaped so that R03-G05-03 can store it.
  - R02-F23 (`PuzzleValidator`): an independent check of small levels through `ColorAlchemySpiresPuzzle`.
  - R03-G05-01: the field (trace, conflicts, judge, tray), `SpireMove`, the play and the puzzle contract.
- **Reuse (owner ruling of 2026-12-03).** Every shared piece the earlier round-three solvers use is reused unchanged:
  the product search, the refutation certificate and its checker, and the fingerprint chain. `RingTurns` does not
  apply: a spire is a stack of discs, not a ring, so there is no shorter way round (decision recorded here). The one
  helper a second game would copy is the arithmetic of bounded stacks:
  - ranking every stack of 0 … H symbols over an alphabet of k, shortest first and then lexicographically from the
    bottom;
  - the fewest pushes and pops that turn one stack into another, which lift down to the common bottom part and then
    place.
  This feature proposes it as one shared, game-free VisualCoreMath piece with its own tests.
- **Model:** R03-G04-02 (Harmonic Archipelago's solver) supplies the result shape: constraints decided at their
  earliest depth, a refutation certificate as the uniqueness proof, a contrast and a replay digest. Each Color Alchemy
  Spires constraint depends on a known set of plinths:
  - a beam's arrival depends on the plinths of its line;
  - a neighbour pair's exclusion depends on its two cells;
  - a tray kind's stock depends on every plinth, but it can only get worse as plinths are built.
  So each constraint can be decided as soon as its last plinth is set, and the tray as soon as it is overdrawn. That is
  the "constraint propagation" of the source; the depth-first search with backtracking is the shared product search.

## Product meaning

For any level, the solver answers whether the plinths can be stacked so that every beam arrives with its target hue,
no two orthogonal neighbours hold the same disc kind at the same height, and the tray is never overdrawn. If they can,
it returns:

- the stacking a player reaches with the fewest moves, and the moves themselves (lifts, then places);
- how many stackings solve the level, and whether the solution is unique.

It also returns two things a checker can verify without trusting the solver. The first is a proof of the solution
count, including that no other stacking solves the level. The second is one tempting wrong move that the level
rejects, with its reason. Replaying any list of actions gives a hash that is the same in every process and on every
platform.

## Clarifications

### Session 2026-12-04 (specify; decisions recorded autonomously)

- Q: What are the search variables? → A: The **plinths**, in row-major cell order (the order of
  `ColorAlchemySpiresField.moves`). Rocks and fixed spires are not variables. A plinth's value is its whole final
  stack, an index into the ranked list of every stack of 0 … `heights` discs over the tray's kinds: the empty stack
  first, then the stacks of one disc, then of two, each group in lexicographic order from the bottom disc. A plinth
  therefore has 1 + k + … + k^H values (at most 259 for 6 kinds and 3 heights).
  - Rejected: one variable per (plinth, height). A gap below a disc is not a stack, so most of that product would be
    unreachable and the certificate would have to refute it.
- Q: What are the constraints, and when are they decided? → A: They are numbered in three groups.
  - **Tray constraints** come first, one per kind in kind order. A tray constraint holds when the discs of that kind
    on the plinths number at most the kind's count. It is checked at every depth from 1 on: the discs of the assigned
    plinths alone already overdraw it, and no completion can give discs back.
  - **Beam constraints** come next, one per beam in beam order. A beam constraint holds when the beam arrives with its
    target. Its **decision depth** is 1 + the number of the last plinth on its line, or 0 when its line holds no
    plinth.
  - **Pair constraints** come last, one per neighbour pair of the shared cell grid's pair order. A pair constraint
    holds when the two cells hold different kinds at every height they share (rocks never conflict). Its decision
    depth is 1 + the number of its later plinth, or 0 when neither cell is a plinth.
  - After each assignment, the tray constraints and then every constraint decided at that depth are checked in number
    order. The first violated one ends the branch as a dead end that names it.
  - This is exact: a board is solved exactly when every constraint holds (FR-R03G0502-002), so a dead end never
    contains a solving stacking.
- Q: Which cost does the witness minimise? → A: The **move count**: the sum over the plinths of the fewest lifts and
  places that turn the start stack into the target stack, which is lifting down to their common bottom part and then
  placing the rest. That is what the player spends, since every place and lift costs 1 move.
  - Ties go to the fewest changed plinths, then to the lexicographically smallest value vector.
  - The move count is also the fewest moves of the level: no plan reaches a stacking in fewer moves, because each
    plinth needs its own lifts and places.
- Q: In which order are the witness moves listed, and why is that always legal? → A: First every lift, plinth by
  plinth in variable order, each plinth from its top down; then every place, plinth by plinth, each plinth from the
  bottom up.
  - Lifts are always accepted. After them every plinth holds only its common bottom part, which is part of its target,
    so no place can overdraw a kind that the target does not overdraw, and no stack outgrows its height.
  - Rejected: plinth by plinth with lifts and places mixed. A place on an early plinth can need a disc that a later
    plinth still holds, so the tray would refuse it.
- Q: What is the proof? → A: The shared `ProductRefutation` of the search. The game's judgements for the checker come
  from its public rules only:
  - "does this prefix violate constraint c" builds the board from the assigned plinths, with every unassigned plinth
    empty and fixed spires as stored. It answers yes only when c can be judged at that prefix (a tray constraint
    always; a beam or pair constraint only from its decision depth on) and c fails on that board;
  - "is this stacking solved" checks the tray and then the judge.
  The certificate is kept up to 65,536 entries. Past that the result keeps its verdict and counts, and `certificate:
  nil` says that the proof was not kept.
- Q: Which wrong move is the rejection case? → A: The first puzzle move from the witness target, in
  `ColorAlchemySpiresField.moves` order, that the puzzle accepts and whose board the judge does not solve, together with
  the judge's reason (`wrongHue(beam:)` or `conflict`). The result is `noContrast` when every accepted single move
  still solves.
- Q: Which existing level shows an impossibility proof? → A: cas-10-impossible of R03-G05-01. Its only disc kind turns
  a hue by 6, and its beam needs a turn of 1, so no stacking reaches the target. The solver must return `unsolvable`
  with a certificate that the checker accepts, which proves the level's `certifiedImpossible` flag honest.

### Session 2026-12-04 (clarify, second pass; resolved autonomously from the committed code)

The answers below were read from the committed sources: `ProductSearch.run(domainSizes:budget:keepLimit:violated:
onSolution:) throws(ProductSearchError) -> ProductSearchOutcome` and `RefutationChecker.verify(_:violates:solves:)
throws(RefutationError) -> Int` in `VisualCoreSimulation/ProductRefutation.swift`; `FingerprintChain` (`append`,
`digest`, `static digest(_:)`); `HarmonicArchipelagoSolver` and `HarmonicArchipelagoReplay` (`digest(_:actions:)`,
`verify(_:witness:)`, `verifyCertificate(_:certificate:)`, `pipelineParts(_:)`); `ColorAlchemySpiresField`
(`trayLeft`, `moves`, `apply`, `trace`, `conflicts`, `judge`); `ColorAlchemySpiresPuzzle` (`moves(in:)`, `apply`,
`isSolved`, `isBoard`); `ColorAlchemySpiresPlay` and `ColorAlchemySpiresState.fingerprint`; and the level's
`startStacks`, `isBuildable(_:)`, `grid` and `certifiedImpossible`.

- Q: At which search node is each constraint checked, and how is a prefix judged? → A: `ProductSearch` calls
  `violated(prefix)` once per visited node, the root being the empty prefix of length 0.
  - At length 0 the constraints of depth 0 are checked in number order. At length L ≥ 1 the tray constraints are
    checked first, then the beam and pair constraints of depth L, each group in number order.
  - The prefix board puts each assigned plinth's ranked stack on its cell, leaves every unassigned plinth empty, keeps
    rocks empty and fixed spires as stored. A beam or pair of depth ≤ L reads only assigned or non-plinth cells, so
    the empty plinths never matter to it; the tray counts only the assigned plinths, so a violation can only grow.
  - "Is this stacking solved" is `ColorAlchemySpiresPuzzle.isSolved`: `isBoard` (which includes the tray) and then the
    judge. So the certificate's solutions are judged by the existing puzzle contract, not by a new predicate.
  - Rejected: evaluating unassigned plinths at their start stacks (the start's discs would count against the tray and
    make a dead end unsound).
- Q: Which start stacks does the solver accept, and with which errors? → A: Exactly the boards of the level:
  `ColorAlchemySpiresPuzzle.isBoard(start)` must hold, else `SpireSolverError.start("board")`. A budget outside
  1 … 100,000,000 gives `.budget(value)`. Both have the reason code `r3-g05.solver`, and both are checked before any
  work (budget first). Verification always starts from the level's start stacks, like `HarmonicArchipelagoReplay`; a
  solve with another start serves queries only.
- Q: How is the witness checked through the play, given the move budget and the impossibility flag? → A:
  `ColorAlchemySpiresReplay.actions(for:)` turns the witness moves into `place`/`lift` actions on ticks 1 … n, and
  `verify` appends a `commit` on tick n + 1.
  - The play must end in `solved` exactly when n ≤ the level's budget and the level is not `certifiedImpossible`.
  - When n exceeds the budget, the play refuses move n + 1… with `budgetExhausted`; a `certifiedImpossible` level
    fails its commit with `.impossible`. `verify` returns false in both cases, and the puzzle-contract check of the
    moves still runs.
  - The contrast's play test (witness, contrast, commit gives `blocked(reason)`) runs where n + 1 < budget and the
    level is not `certifiedImpossible`; elsewhere the reason is compared with the judge.
- Q: What shape does the shared bounded-stack piece have? → A: `public enum BoundedStacks` in VisualCoreMath, with
  symbols 0 … alphabet − 1 and stacks listed bottom first:
  - `static func count(alphabet:maxHeight:) -> Int?`: 1 + k + … + k^H, nil when it would exceed 2⁶²;
  - `static func stack(at:alphabet:maxHeight:) -> [Int]?` and `static func rank(of:alphabet:maxHeight:) -> Int?`:
    the order of clarification 1 (shorter first, then lexicographic from the bottom), nil outside the ranges;
  - `static func edit(from:to:) -> (pops: Int, pushes: [Int])` and `static func distance(from:to:) -> Int`: pop down
    to the longest common bottom part, then push the rest of the target.
  - Preconditions: alphabet ≥ 1, maxHeight ≥ 0. No game type appears in it.
  - Rejected: a generic mixed-radix counter (the length-then-lexicographic order and the push/pop edit are what a
    second stack game would copy, nothing more).
- Q: What are the public names of the solver, replay and evaluators? → A: Mirroring R03-G04-02:
  - `ColorAlchemySpiresSolver.solve(_:start:budget:) throws(SpireSolverError) -> SpireSolverResult`, with
    `defaultBudget` 1,000,000, `maxBudget` 100,000,000 and `certificateLimit` 65,536, plus `constraintCount(_:)` and
    `decisionDepths(_:)`;
  - `SpireSolverResult`: `solved(SpireWitness)`, `trivial(SpireWitness)`, `unsolvable(work:certificate:)`,
    `undecided(work:)`;
  - `SpireWitness` (`target`, `moves`, `changedPlinths`, `solvingStackings`, `work`, `contrast`, `certificate`, plus the
    computed `moveCount` and `isUnique`) and `SpireContrast(move: SpireMove, reason: SpireBlock)`;
  - `ColorAlchemySpiresReplay`: `digest(_:actions:)`, `actions(for:)`, `verify(_:witness:)`,
    `verifyCertificate(_:certificate:)` and `pipelineParts(_:)`;
  - the field's evaluators `trayHolds(_:kind:stacks:)`, `beamHolds(_:beam:stacks:)` and `pairHolds(_:pair:stacks:)`,
    the pair an index into `grid.pairs` and checked at every height, each through the same code as the judge.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every solvable level has a minimal, checkable witness (Priority: P1)

The engineer asks the solver for a level's witness. Within a work budget, the solver searches the plinths' stacks and
returns:

- the target stacking;
- the move list from the start (lifts, then places) of minimal length;
- the number of solving stackings.

A checker replays the moves through the rules, commits, and confirms `solved` without using the solver.

**Independent Test**:

- On the R03-G05-01 fixtures with at most 4,096 stackings, and on at least 20 small fixed levels, every witness replays
  to `solved`.
- Its move count and solving count equal an independent brute force over all stackings, judged with the public tray
  and judge only.

**Acceptance Scenarios**:

1. **Given** a solvable level, **When** the solver runs, **Then**:
   - the witness moves, applied through the puzzle contract, reach the target, each one accepted;
   - played through `ColorAlchemySpiresPlay` and committed, they end in `solved` when the move count is within the
     level's budget and the level is not `certifiedImpossible`;
   - no solving stacking is fewer moves away.
2. **Given** a level with no solving stacking, **Then** the solver returns `unsolvable` with the work spent and a
   certificate, never a wrong witness.

### User Story 2 - The search propagates constraints early, backtracks and fails closed (Priority: P1)

The search never runs unbounded. Its work budget is counted in visited search nodes. Each constraint is checked at its
decision depth, the tray at every depth, and a branch that violates one is abandoned. A level whose search would exceed
the budget returns `undecided` with the work spent; it is never reported as solvable or unsolvable on partial
evidence.

**Independent Test**:

- A level that needs more work than a small budget returns `undecided`, and with an ample budget it returns its result.
  The reported work equals the counted nodes.
- On every small level, the early-deciding search and a plain enumeration (every stacking judged) give identical
  results: witness, counts and verdict.

### User Story 3 - Uniqueness and impossibility are proven, not asserted (Priority: P1)

Every decided level within the certificate limit gets a refutation certificate in its result. The shared checker
re-verifies it from the level alone and confirms the solution count. For a unique level that count is 1. For an
unsolvable level, such as cas-10-impossible, it is 0.

**Independent Test**:

- Every certificate of the small levels is accepted, and its count equals the brute force.
- Three tampered certificates are refused: a dead end whose constraint is not violated, a gap, and a listed solution
  that is not solved.

### User Story 4 - Each level carries a rejection case (Priority: P1)

For a solvable level, the solver returns one contrasting single move from the witness target. The rules judge it as
not solved, and the solver gives the reason a commit would report, so that tests and hints can show "this nearly
works, but…".

**Independent Test**:

- For each solvable fixture with witness moves + 1 < budget that is not `certifiedImpossible`, play the witness, then
  the contrast, then commit. The result is exactly `blocked(reason)` with the reported reason. On every other fixture
  the reason equals the judge's reason for the contrast board.
- A level where every accepted single move from the witness still solves reports `noContrast`.

### User Story 5 - Replays hash identically across launches and platforms (Priority: P2)

Any action list replayed on a level gives a replay digest: the shared fingerprint chain over the play state before the
first action and after each action. The digest is the same in every process launch and on every platform, and a
changed action changes it.

**Independent Test**:

- The digest of a fixed 20-action list on a fixed level equals a pinned constant on the host and both simulators, and
  one changed action gives a different digest.
- The shared bounded-stack piece has its own tests: counts, ranks, round trips and edit plans.

### Edge Cases

- **The start already solves:** a valid level never does (R03-G05-01 refuses it), but a solve from another start can.
  The result is then `trivial`, with 0 moves.
- **Ties:** clarification 3 decides them: move count, then changed plinths, then lexicographic values.
- **A target that needs a disc another plinth holds at the start:** the lifts-first order frees it first (clarification
  4), so the witness is legal.
- **Fixed spires and rocks** have no variables. A beam whose line holds no plinth, and a pair of two non-plinths, is
  decided at depth 0. So a level whose fixed part already fails is `unsolvable`, with a single dead end covering the
  whole space.
- **A tray that holds fewer discs than the plinths' starting stacks** cannot occur: R03-G05-01 counts the starting
  discs inside the kind's count.
- **Heights above the beams:** a disc at a height no beam crosses still counts for the tray and for the exclusion, so it
  is searched like any other.
- **`certifiedImpossible` levels** are judged like any level. A result of `unsolvable` with a certificate proves the
  flag honest; a witness on such a level is a level defect, and the test reports it.
- **A witness that needs more moves than the budget:** the solver reports the true minimum, and the play refuses the
  move after the budget with `budgetExhausted`, so the witness checker returns false (second-pass clarification 3).
- **Work budget limits:** a budget of 0 or below, or above 100,000,000, is refused. The default is 1,000,000 nodes.
- **Huge levels:** 36 plinths of 259 stacks give about 10⁸⁷ stackings. Counts saturate at 2⁶², and the search ends at
  its budget.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0502-001**: The solver MUST search the plinths depth first, in the order of clarification 1, through the
  shared `ProductSearch` with ascending values. Each beam and pair constraint MUST be checked at its decision depth and
  each tray constraint at every depth (clarification 2).
- **FR-R03G0502-002**: The constraint checks MUST be exact.
  - A stacking is solved (tray within every count and the judge solving) exactly when every tray, beam and pair
    constraint holds. This MUST be proven on every stacking of the small levels.
  - A dead end never contains a solving stacking.
  - Every stacking that solves is reported.
- **FR-R03G0502-003**: The witness MUST minimise the move count from the start, with the tie-break of clarification 3.
- **FR-R03G0502-004**: The witness MUST list its moves as `SpireMove`s in the order of clarification 4, and every move
  MUST be accepted by `ColorAlchemySpiresField.apply`. A helper MUST turn them into play actions on ticks 1, 2, …,
  which the play accepts while the budget lasts.
- **FR-R03G0502-005**: The solver MUST be bounded by a work budget counted in visited search nodes: the root and every
  single plinth assignment. Exceeding it MUST give `undecided(work:)`, never a verdict.
- **FR-R03G0502-006**: Results MUST be `solved(witness)`, `trivial(witness)`, `unsolvable(work:, certificate:)` or
  `undecided(work:)`, each deterministic. Solved and trivial carry the solving count, the uniqueness flag and the
  certificate, or nil past 65,536 entries.
- **FR-R03G0502-007**: The game MUST expose constraint evaluators built from the R03-G05-01 field: is kind k within its
  count, does beam b arrive with its target, and does pair p keep the exclusion, each for given stacks. The judge's
  behaviour and every R03-G05-01 pin MUST stay unchanged.
- **FR-R03G0502-008**: For a solved or trivial witness, the solver MUST report the contrast of clarification 6, or
  `noContrast`.
- **FR-R03G0502-009**: A witness checker MUST re-verify a witness from the level's start stacks, using only the public
  rules:
  - the moves, applied by the puzzle contract, are all accepted and reach the target, with a count equal to the move
    distance from the start;
  - played on ticks 1 … n and committed on tick n + 1, they give `solved` exactly when n is within the budget and the
    level is not `certifiedImpossible` (second-pass clarification 3).
  A certificate checker MUST verify a certificate through `RefutationChecker` with the game's public judgements.
- **FR-R03G0502-010**: A replay digest MUST hash the state fingerprint before the first action and after each action,
  accepted or rejected, through the shared `FingerprintChain`.
- **FR-R03G0502-011**: A shared, game-free bounded-stack piece MUST be provided in VisualCoreMath, with `///` docs, an
  API baseline update and its own tests. It gives the number of stacks of 0 … H symbols over an alphabet of k, the
  stack at a rank and the rank of a stack (clarification 1's order), and the fewest pops and the pushes that turn one
  stack into another. The solver MUST use it for its values and its move plan.
- **FR-R03G0502-012**: Every input MUST be validated before any work. A work budget outside 1 … 100,000,000, or start
  stacks that are not a board of the level (`ColorAlchemySpiresPuzzle.isBoard`: the wrong count, a changed rock or
  fixed spire, a kind out of range, a stack above the height or an overdrawn kind), MUST be refused with a typed error
  (`r3-g05.solver`; second-pass clarification 2).
  - The witness MUST convert to the R03-F07 shape, and `PuzzleValidator.certify` MUST agree with it on small levels.
  - New game code goes into new files of `ColorAlchemySpiresCore`, with tests in `ColorAlchemySpiresCoreTests`.

### Input schema (proposal)

- **Solve request:**
  - `level`;
  - `start`: stacks, by default the level's start stacks;
  - `budget`: 1 … 100,000,000, by default 1,000,000.
- **Witness:**
  - `target`: the stacks;
  - `moves`: the `SpireMove`s, plus `moveCount`;
  - `changedPlinths`;
  - `solvingStackings`: a count, saturating at 2⁶²;
  - `isUnique` and `work`;
  - `contrast`: a move with its reason, or `noContrast`;
  - `certificate`, or nil.
- **Constraint numbering:** tray kinds 0 … K − 1, then beams K … K + B − 1, then the grid's neighbour pairs in pair
  order.
- **Replay digest:** the hex SHA-256 over the fingerprint lines, each 64 hex characters followed by LF.

Impossible states, each refused or never produced:

- a witness move the puzzle refuses, or a witness whose count differs from the move distance from the start to the
  target;
- a contrast that still solves, or one the puzzle refuses;
- a verdict produced past the budget;
- a dead end that contains a solving stacking, or a certificate that does not tile the stacking space;
- a uniqueness claim with a solving count other than 1;
- a constraint decomposition that disagrees with the tray and the judge on any stacking.

### Key Entities

- **Solve request:** level, start and budget.
- **Solver result:** `solved`, `trivial`, `unsolvable` or `undecided`.
- **Witness:**
  - target and moves, with the move count and changed plinths;
  - solving count and uniqueness;
  - work, contrast and certificate.
- **Constraint:** a tray kind, a beam or a neighbour pair, with its plinths and its decision depth.
- **Replay digest:** a hex string.
- **Bounded stacks (shared):** a count, a rank and its stack, and an edit plan of pops and pushes.

## Success Criteria *(mandatory)*

- **SC-R03G0502-001**: For every R03-G05-01 fixture with at most 4,096 stackings, and for at least 20 small fixed
  levels, every witness replays to `solved`. Its move count and solving count equal a brute force in 100% of cases.
- **SC-R03G0502-002**: The early-deciding search equals a plain enumeration on 100% of the small levels. The
  constraint decomposition equals the tray and the judge on every stacking of those levels.
- **SC-R03G0502-003**: The budget is honoured:
  - 1 over-budget level gives `undecided`, with work equal to the counted nodes;
  - the same level with an ample budget gives its result;
  - cas-10-impossible gives `unsolvable`.
- **SC-R03G0502-004**: Every certificate of the small levels is accepted and proves the brute-force count. 3 tampered
  certificates are refused. At least 1 unique and 1 multi-solution level are proven as such.
- **SC-R03G0502-005**: Every reported contrast's reason equals the judge's reason for the contrast board. On every
  fixture with witness moves + 1 < budget that is not `certifiedImpossible`, a commit gives exactly `blocked(reason)`.
  `noContrast` is proven on 1 level.
- **SC-R03G0502-006**: The replay digest of a fixed 20-action list matches a pinned value on 3 of 3 platforms (host and
  the iOS 27.2 and 26.5 simulators), and 1 changed action changes it.
- **SC-R03G0502-007**: `PuzzleValidator.certify` agrees with the solver (valid, with shortest equal to the move count)
  on at least 5 small levels. At least 4 invalid inputs are refused with `r3-g05.solver`.
- **SC-R03G0502-008**:
  - The host and simulator tests pass, and the CI job runs them.
  - The VisualCore API baseline changes only by the shared bounded-stack piece.
  - Every R03-G05-01 pin is unchanged.
  - The reference regression passes 7 of 7.

## Replay, invalid actions, UI and limits

- **Replay strategy:** the solver is a pure function of level, start and budget. The replay digest is pinned on the
  host and both simulators, so it is equal across launches.
- **Invalid action:** an invalid request is refused with a typed error, and nothing is computed.
- **UI behaviour:** none in this feature. Hints (R03-G05-07) will use the witness and the contrast.
- **Code-only art acceptance:** this feature draws nothing. GL screenshots start with the renderer feature R03-G05-04.
- **Limits:**
  - the default work budget is 1,000,000 nodes;
  - certificates hold up to 65,536 entries;
  - test levels stay small, so that each test class runs in under 30 seconds locally (measured, not asserted on CI).

## Counterexamples (real cases the solver must catch)

1. **A tray checked plinth by plinth.** A solver that checks each plinth's discs against the tray on their own, and
   never the sum, accepts a stacking that uses the last disc of a kind twice. A small level with one disc of a kind
   needed by two beams catches it, through the decomposition-equals-judge comparison and the puzzle replay of the
   witness.
2. **A premature exclusion check.** Checking a neighbour pair when only its first plinth is set would read the second
   plinth as empty and keep a branch that later conflicts, or, read at its start stack, drop a solving stacking. A
   level whose only solution builds the second plinth last catches it, through the early-deciding-versus-plain
   comparison.
3. **A budget cut or a lost branch mistaken for proof.** A solver that stops at its budget, or skips a branch, and then
   reports "unique" or "unsolvable" would certify a bad level. `undecided` is a distinct result, and the certificate
   checker refuses a gap in the tiling.

## Rejection as a duplicate

The feature is rejected in any of these cases:

- `ColorAlchemySpiresCore` already has a solver;
- the feature would add a second search, certificate or fingerprint chain beside the shared R03-G03-02 pieces;
- VisualCoreMath already has a bounded-stack ranking or edit piece.

None of these holds (checked 2026-12-04: VisualCoreMath has no ranking or stack-edit helper). This feature adds no
second judge and no second puzzle contract.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass. The simulator tests pass with the replay digest on both runtimes.
- The API baseline is updated, and every R03-G05-01 pin is unchanged.
- The reference regression passes in two chunks, and the gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/VisualCore/Sources/VisualCoreMath/BoundedStacks.swift`, with tests in
  `Packages/VisualCore/Tests/VisualCoreMathTests/BoundedStacksTests.swift`.
- `Packages/ExperiencesRound03/ColorAlchemySpires/Core/ColorAlchemySpiresSolver.swift`: the variables, the
  constraints and their depths, the search, the witness, the contrast and the errors.
- `Packages/ExperiencesRound03/ColorAlchemySpires/Core/ColorAlchemySpiresReplay.swift`: the replay digest, the
  witness and certificate checkers, and the R03-F07 parts.
- Edits: `ColorAlchemySpiresField.swift` gets the public constraint evaluators of FR-R03G0502-007.
- Tests: `ColorAlchemySpiresSolverTests.swift` and `ColorAlchemySpiresReplayTests.swift` in
  `ColorAlchemySpires/CoreTests/`.

## Assumptions

- A beam's arrival depends only on the cells of its line, and a pair's exclusion only on its two cells. This holds by
  R03-G05-01's field rule. The tray is the one global constraint, and it is monotone in the discs placed.
- Curriculum caps, such as stackings per band, solver depth per world and certificate size, are R03-G05-03's rules, not
  solver limits.
- **Traceability:** builds on R03-G05-01 (the rules, field, play and puzzle contract; pass 2026-12-04) and on
  R03-G03-02 (the shared search, certificate and chain; pass 2026-12-03), and follows R03-G04-02's result shape (pass
  2026-12-04).
- **Source provenance:** round3.md (the Color Alchemy Spires design: the solver basis "constraint propagation +
  backtracking with uniqueness proof", the machine-readable witness with its digest, the bounded path for every shipped
  level and the contrasting invalid action for negative tests).
