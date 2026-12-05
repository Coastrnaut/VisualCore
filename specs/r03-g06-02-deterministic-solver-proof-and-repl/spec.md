# Feature Specification: R03-G06-02 — Gradient Locksmith: deterministic solver, proof and replay

**Feature Branch**: `r03-g06-02-deterministic-solver-proof-and-repl` (spec directory only; work on `main`)

**Created**: 2026-12-05

**Status**: Draft

**Ledger gate**: R03-G06-02 (migration ledger, game feature of experience R03-G06) · FR-R03G0602-###,
SC-R03G0602-###, T-R03G0602-###

**Input**: the archived R03-G06-02 `/speckit-specify` prompt (round3.md line 6583) with the canonical overrides of the
invocation. Feature contract: "Make solver produce machine-checkable win witness and rejection cases; replay hash
equal across process launches." Solver basis: "constraint propagation + backtracking with uniqueness proof".

Canonical overrides:

- **Packaging (ADR-0009).** This feature extends `GradientLocksmithCore` in `Packages/ExperiencesRound03`
  (R03-G06-01, pass 2026-12-05) and adds no app target. Levels and their curriculum are R03-G06-03's work. This
  feature works on any valid level, including the ten fixtures and three counterexample levels of R03-G06-01.
- **Device-only items:** none (pure logic). **Owner-only items:** none. No device work before ImplementationLock-100.
- **Shared features used:**
  - R03-G03-02 (`ProductSearch`, `ProductRefutation`, `RefutationChecker`, `FingerprintChain` in
    VisualCoreSimulation): the search, its certificate and the replay digest.
  - R03-F07 (`LevelWitness`, `LevelPipeline`): the witness is shaped so that R03-G06-03 can store it.
  - R02-F23 (`PuzzleValidator`): an independent check of small levels through `GradientLocksmithPuzzle`.
  - R03-G04-02 (`RingTurns` in VisualCoreMath): the fewest turns between two offsets of a ring, and their direction.
  - R03-G06-01: the lock (`shown`, `turned`, `judge`, `firstViolation(throughWheel:)`, `prefixOffsets`), the drive
    tree, `LockMove`, the play and the puzzle contract.
- **Reuse (owner ruling of 2026-12-03).** Every shared piece the earlier round-three solvers use is reused unchanged:
  the product search, the refutation certificate and its checker, the fingerprint chain and the ring arithmetic. The
  prefix judgement the search needs already exists in the lock (R03-G06-01 built it for the counterexample proof), so
  no second judge is written. Two loops have been copied by every earlier round-three solver (Color Alchemy Spires,
  Harmonic Archipelago, Harmonic Helix, Prism Symphony, Ripple Clockwork), and each is game-free:
  - the replay digest: the fingerprint of a play before the first action and after each action, through the shared
    fingerprint chain;
  - the witness replay through the puzzle contract: apply each move, refuse at the first move the rules refuse, and
    return the state reached.
  This feature proposes them as one shared, game-free VisualCoreSimulation piece with its own tests. Gradient
  Locksmith uses it; the five earlier games keep their copies (changing them belongs to a gate that touches each game).
- **Model:** R03-G05-02 (Color Alchemy Spires' solver) supplies the result shape: constraints decided at their
  earliest depth, a refutation certificate as the uniqueness proof, a contrast and a replay digest. In a lock each
  constraint depends on a known set of wheels:
  - a pin, or an unpinned seam place, on seam s depends on wheels s and s + 1;
  - a geared wheel depends only on its root free wheel, which is nearer the core (R03-G06-01 refuses any other
    driver), so wheels 0 … s + 1 are all known once every free wheel up to s + 1 is set.
  So each constraint can be decided as soon as the last free wheel up to its outer wheel is set. That is the
  "constraint propagation" of the source; the depth-first search with backtracking is the shared product search.

## Product meaning

For any level, the solver answers whether the free wheels can be turned so that every pin holds its colour step and
no unpinned seam place shows one hue on both sides. If they can, it returns:

- the setting a player reaches with the fewest turns, and the turns themselves (each wheel the shorter way round);
- how many settings open the lock, and whether the opening setting is unique.

It also returns two things a checker can verify without trusting the solver. The first is a proof of the solution
count, including that no other setting opens the lock. The second is one tempting wrong turn that the lock rejects,
with its reason. Replaying any list of actions gives a hash that is the same in every process and on every platform.

## Clarifications

### Session 2026-12-05 (specify; decisions recorded autonomously)

- Q: What are the search variables? → A: The **free wheels**, in wheel order (`GradientLocksmithLevel.freeWheels`).
  Fixed wheels and geared wheels are not variables: a fixed wheel stays at its start, and a geared wheel moves with
  its root free wheel. A free wheel's value is its final offset 0 … S − 1, so the space has S^F settings (at most
  12⁵ = 248,832 for five free wheels of twelve sectors). The prefix of the first L values is turned into offsets by
  `GradientLocksmithLock.prefixOffsets`.
  - Rejected: one variable per wheel, geared wheels included. Most of that product is unreachable (a geared wheel
    cannot move alone), so the certificate would have to refute it.
- Q: What are the constraints, and when are they decided? → A: The lock's own numbering (R03-G06-01): pin i is
  constraint i, and seam place (s, p) is constraint pins.count + s · S + p.
  - A pinned seam place is judged by its pin only; its exclusion constraint always holds.
  - The **decision depth** of a constraint on seam s is the number of free wheels with an index at most s + 1 (0
    when there are none).
  - At prefix length L the search asks `firstViolation(throughWheel: k)`, where k is the index of the next free wheel
    minus 1 (W − 1 when all are set). Every constraint of depth ≤ L is judged there, in number order; the first
    violated one ends the branch as a dead end that names it.
  - This is exact: a setting opens the lock exactly when every constraint holds (FR-R03G0602-002), so a dead end
    never contains an opening setting.
- Q: Which cost does the witness minimise? → A: The **turn count**: the sum over the free wheels of the fewest turns
  between the start offset and the target offset on a ring of S (`RingTurns.distance`). That is what the player
  spends, since every turn costs 1 move however many wheels it drags.
  - Ties go to the fewest changed free wheels, then to the lexicographically smallest value vector.
  - The turn count is also the fewest moves of the level: turns of different free wheels commute, and each free
    wheel needs its own turns.
- Q: In which order are the witness turns listed, and why is that always legal? → A: Free wheel by free wheel in
  wheel order, each wheel all its turns in one direction (`RingTurns.plan`: +1 on a tie of S/2). A free wheel's turn
  is always accepted by the puzzle, and the play accepts it while the move budget lasts.
- Q: What is the proof? → A: The shared `ProductRefutation` of the search. The game's judgements for the checker come
  from its public rules only:
  - "does this prefix violate constraint c" turns the prefix into offsets and answers yes only when c can be judged
    at that prefix (its decision depth ≤ L) and the lock's judgement of c fails;
  - "is this setting solved" is `GradientLocksmithPuzzle.isSolved`.
  The certificate is kept up to 65,536 entries. Past that the result keeps its verdict and counts, and `certificate:
  nil` says that the proof was not kept.
- Q: Which wrong turn is the rejection case? → A: The first puzzle move from the witness target, in
  `GradientLocksmithPuzzle.moves` order (each free wheel +1, then −1), whose setting the lock does not open, together
  with the judgement's reason (`pinUnmet(seam:spoke:)` or `conflict(seam:spoke:)`). The result is `noContrast` when
  every single turn from the target still opens.
- Q: Which existing level shows an impossibility proof? → A: gl-10-twelve of R03-G06-01. None of its 144 settings
  opens the lock, and it carries `certifiedImpossible`. The solver must return `unsolvable` with a certificate that
  the checker accepts, which proves the flag honest. r03-g06-cx-handedness is a second.
- Q: Which start offsets does the solver accept? → A: Exactly the boards of the level: one offset per wheel, each in
  0 … S − 1, every fixed wheel at its start, and every geared wheel where its root free wheel's displacement puts it.
  A new public `GradientLocksmithPuzzle.isBoard(_:)` states this rule. Verification always starts from the level's
  start offsets; a solve with another start serves queries only.

### Session 2026-12-05 (clarify, second pass; resolved autonomously from the committed code)

The answers below were read from the committed sources: `ProductSearch.run(domainSizes:budget:keepLimit:violated:
onSolution:) throws(ProductSearchError) -> ProductSearchOutcome` (`work`, `finished`, `solutionCount`, `refutation`),
`RefutationEntry` (`deadEnd(prefix:constraint:)`, `solution(_:)`) and `RefutationChecker.verify(_:violates:solves:)
throws(RefutationError) -> Int` in `VisualCoreSimulation/ProductRefutation.swift`; `FingerprintChain` (`init()`,
`append(_:)`, `digest`, `static digest(_:)`); `RingTurns.distance(from:to:count:)` and `plan(from:to:count:) -> (delta:
Int, count: Int)`; `PuzzleValidator.certify(_:rules:)`; `ColorAlchemySpiresSolver` and `ColorAlchemySpiresReplay`;
and in `GradientLocksmithCore`: `GradientLocksmithLock.judge(_:offsets:) -> LockJudgement` (`pins` with `holds`,
`conflicts`, `reason`), `firstViolation(_:offsets:throughWheel:) -> LockViolation?` (`reason`, `constraint`),
`prefixOffsets(_:free:) -> (offsets: LockOffsets, throughWheel: Int)`, `GradientLocksmithPuzzle` (`moves(in:)`,
`apply(_:to:)`, `isSolved(_:)`), `GradientLocksmithAction.turn(wheel:direction:control:tick:)` with
`controlID(wheel:)` ("wheel.<w>") and `.commit(control: "commit", tick:)`, and `GradientLocksmithPlay.committedStatus`.

- Q: How does the search ask for a dead end, and how does the certificate checker judge one named constraint? → A:
  The search's `violated(prefix)` is `firstViolation(level, offsets: o, throughWheel: k)?.constraint` with
  `(o, k) = prefixOffsets(level, free: prefix)`. It judges exactly the constraints of decision depth ≤ L (a seam s is
  judged when s + 1 ≤ k), pins before seam places, so it returns the lowest-numbered violated one.
  - The checker's `violates(prefix, c)` holds only when c's decision depth ≤ L and the judgement of the prefix
    offsets fails c: for c < P, pin c does not hold; for c ≥ P, the seam place (c − P) / S, (c − P) mod S is listed
    in `conflicts`. A pinned seam place's number never fails, so a dead end naming it is refused.
  - `solves(setting)` turns the full setting into offsets and asks `GradientLocksmithPuzzle.isSolved`.
  - Rejected: a second per-constraint evaluator beside the judgement (the judgement already lists every pin's state
    and every conflict, R03-G06-01's FR-R03G0601-006).
- Q: Which start offsets are accepted, and with which errors? → A: `public func isBoard(_ state: LockOffsets) -> Bool`
  on `GradientLocksmithPuzzle`: one offset per wheel, each in 0 … S − 1, and `state` equal to
  `prefixOffsets(level, free: v).offsets` where v lists `state`'s offsets of the free wheels (so fixed wheels sit at
  their start and each geared wheel where its root puts it). `LockSolverError.budget(Int)` for a budget outside 1 …
  100,000,000 and `.start("board")` otherwise, both with the reason code `r3-g06.solver`, checked before any work
  (budget first).
- Q: What are the public names of the solver, the witness and the replay? → A: Mirroring R03-G05-02:
  - `GradientLocksmithSolver.solve(_:start:budget:) throws(LockSolverError) -> LockSolverResult`, with `defaultBudget`
    1,000,000, `maxBudget` 100,000,000 and `certificateLimit` 65,536, plus `constraintCount(_:)` (P + (W − 1) · S)
    and `decisionDepths(_:)`;
  - `LockSolverResult`: `solved(LockWitness)`, `trivial(LockWitness)`, `unsolvable(work:certificate:)`,
    `undecided(work:)`;
  - `LockWitness` (`target`, `turns`, `changedWheels`, `openingSettings`, `work`, `contrast`, `certificate`, plus the
    computed `turnCount` and `isUnique`) and `LockContrast(move: LockMove, reason: LockReason)`;
  - `GradientLocksmithReplay`: `digest(_:actions:)`, `actions(for:)`, `verify(_:witness:)`,
    `verifyCertificate(_:certificate:)` and `pipelineParts(_:)`.
- Q: How are the witness turns played, given the move budget and the impossibility flag? → A:
  `GradientLocksmithReplay.actions(for:)` turns witness turn i (0-based) into `.turn(wheel:direction:control:
  "wheel.<w>", tick: i + 1)`, then `.commit(control: "commit", tick: n + 1)`.
  - The play ends in `solved` exactly when n ≤ the level's budget and the level is not `certifiedImpossible`.
  - Past the budget the play refuses turn n + 1… with `budgetExhausted`; a `certifiedImpossible` level fails its
    commit with `.impossible`. `verify` returns false in both cases, and the puzzle-contract check of the turns still
    runs.
  - The contrast's play test (witness, contrast, commit gives `blocked(reason)`) runs where n + 1 < budget and the
    level is not `certifiedImpossible`; elsewhere the reason is compared with the judgement.
- Q: What shape does the shared replay piece have? → A: `public enum PuzzleReplay` in VisualCoreSimulation:
  - `static func digest<Play, Action>(from start: Play, actions: [Action], apply: (inout Play, Action) -> Void,
    fingerprint: (Play) -> String) -> String`: the `FingerprintChain` digest of the fingerprint of `start` and of the
    play after each action;
  - `static func replayed<Rules: PuzzleRules>(_ rules: Rules, moves: [Rules.Move], from start: Rules.State) ->
    Rules.State?`: each move must be listed by `moves(in:)` and accepted by `apply(_:to:)` (the rule
    `PuzzleValidator.certify` uses); nil at the first that is not.
  - Rejected: a play protocol. The plays differ in action and result types, and closures keep the piece game-free
    with no conformance in any game.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every solvable level has a minimal, checkable witness (Priority: P1)

The engineer asks the solver for a level's witness. Within a work budget, the solver searches the free wheels'
offsets and returns:

- the target setting;
- the turn list from the start, of minimal length;
- the number of opening settings.

A checker replays the turns through the rules, commits, and confirms `solved` without using the solver.

**Independent Test**:

- On every R03-G06-01 fixture and counterexample level with at most 4,096 settings, and on at least 20 small fixed
  levels, every witness replays to `solved` (within budget, not `certifiedImpossible`).
- Its turn count and opening count equal an independent brute force over all settings, judged with the public judge
  only, and its turn count equals `PuzzleValidator`'s shortest solution.

**Acceptance Scenarios**:

1. **Given** a solvable level, **When** the solver runs, **Then**:
   - the witness turns, applied through the puzzle contract, reach the target, each one accepted;
   - played through `GradientLocksmithPlay` and committed, they end in `solved` when the turn count is within the
     level's budget and the level is not `certifiedImpossible`;
   - no opening setting is fewer turns away.
2. **Given** a level with no opening setting, **Then** the solver returns `unsolvable` with the work spent and a
   certificate, never a wrong witness.

### User Story 2 - The search propagates constraints early, backtracks and fails closed (Priority: P1)

The search never runs unbounded. Its work budget is counted in visited search nodes. Each constraint is checked at its
decision depth, and a branch that violates one is abandoned. A level whose search would exceed the budget returns
`undecided` with the work spent; it is never reported as solvable or unsolvable on partial evidence.

**Independent Test**:

- A level that needs more work than a small budget returns `undecided`, and with an ample budget it returns its result.
  The reported work equals the counted nodes.
- On every small level, the early-deciding search and a plain enumeration (every setting judged) give identical
  results: witness, counts and verdict.

### User Story 3 - Uniqueness and impossibility are proven, not asserted (Priority: P1)

Every decided level within the certificate limit gets a refutation certificate in its result. The shared checker
re-verifies it from the level alone and confirms the solution count. For a unique level that count is 1. For an
unsolvable level, such as gl-10-twelve, it is 0.

**Independent Test**:

- Every certificate of the small levels is accepted, and its count equals the brute force.
- Three tampered certificates are refused: a dead end whose constraint is not violated, a gap, and a listed solution
  that does not open the lock.

### User Story 4 - Each level carries a rejection case (Priority: P1)

For a solvable level, the solver returns one contrasting single turn from the witness target. The rules judge it as
closed, and the solver gives the reason a commit would report, so that tests and hints can show "this nearly opens,
but…".

**Independent Test**:

- For each solvable fixture with witness turns + 1 < budget that is not `certifiedImpossible`, play the witness, then
  the contrast, then commit. The result is exactly `blocked(reason)` with the reported reason. On every other fixture
  the reason equals the judgement's reason for the contrast setting.
- A level where every single turn from the witness target still opens reports `noContrast`.

### User Story 5 - Replays hash identically across launches and platforms (Priority: P2)

Any action list replayed on a level gives a replay digest: the shared fingerprint chain over the play state before the
first action and after each action. The digest is the same in every process launch and on every platform, and a
changed action changes it.

**Independent Test**:

- The digest of a fixed 20-action list on a fixed level equals a pinned constant on the host and both simulators, and
  one changed action gives a different digest.
- The shared replay piece has its own tests: a digest over a toy play equals the chain built by hand, and a move
  replay stops at the first refused move.

### Edge Cases

- **The start already opens:** a valid level never does (R03-G06-01 refuses it), but a solve from another start can.
  The result is then `trivial`, with 0 turns.
- **Ties:** clarification 3 decides them: turn count, then changed free wheels, then lexicographic values.
- **A turn of half the ring** (S even, distance S/2): `RingTurns.plan` turns +1, so the witness is fixed.
- **Geared followers:** a geared wheel moves with every turn of its root, so its offset is never searched; a pin on a
  geared wheel's seam is decided when its root free wheel is set.
- **Fixed wheels** (wheel 0, and any other fixed wheel) have no variables. A constraint between two fixed wheels is
  decided at depth 0, so a level whose fixed part already fails is `unsolvable` with a single dead end covering the
  whole space (R03-G06-01 refuses such a level, but a hand-built test can show the solver's behaviour).
- **`certifiedImpossible` levels** are judged like any level. A result of `unsolvable` with a certificate proves the
  flag honest; a witness on such a level is a level defect, and the test reports it.
- **A witness that needs more turns than the budget:** the solver reports the true minimum, and the play refuses the
  turn after the budget with `budgetExhausted`, so the witness checker returns false.
- **Work budget limits:** a budget of 0 or below, or above 100,000,000, is refused. The default is 1,000,000 nodes,
  which covers every legal lock (at most 1 + 12 + … + 12⁵ = 271,453 nodes).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0602-001**: The solver MUST search the free wheels depth first, in the order of clarification 1, through
  the shared `ProductSearch` with ascending values. Each constraint MUST be checked at its decision depth through the
  lock's prefix judgement (clarification 2).
- **FR-R03G0602-002**: The constraint checks MUST be exact.
  - A setting opens the lock exactly when every pin and seam-place constraint holds. This MUST be proven on every
    setting of the small levels.
  - A dead end never contains an opening setting.
  - Every opening setting is reported.
- **FR-R03G0602-003**: The witness MUST minimise the turn count from the start, with the tie-break of clarification 3.
- **FR-R03G0602-004**: The witness MUST list its turns as `LockMove`s in the order of clarification 4, and every turn
  MUST be accepted by `GradientLocksmithPuzzle.apply`. A helper MUST turn them into play actions on ticks 1, 2, …,
  which the play accepts while the budget lasts.
- **FR-R03G0602-005**: The solver MUST be bounded by a work budget counted in visited search nodes: the root and every
  single free-wheel assignment. Exceeding it MUST give `undecided(work:)`, never a verdict.
- **FR-R03G0602-006**: Results MUST be `solved(witness)`, `trivial(witness)`, `unsolvable(work:, certificate:)` or
  `undecided(work:)`, each deterministic. Solved and trivial carry the opening count, the uniqueness flag and the
  certificate, or nil past 65,536 entries.
- **FR-R03G0602-007**: The game MUST expose the board rule of clarification 8 (`GradientLocksmithPuzzle.isBoard`,
  second-pass clarification 2) and the constraint count and decision depths of a level. Dead ends and the
  certificate's per-constraint judgements MUST come from the existing `firstViolation` and `judge` (second-pass
  clarification 1). The judgement's behaviour and every R03-G06-01 pin MUST stay unchanged.
- **FR-R03G0602-008**: For a solved or trivial witness, the solver MUST report the contrast of clarification 6, or
  `noContrast`.
- **FR-R03G0602-009**: A witness checker MUST re-verify a witness from the level's start offsets, using only the
  public rules:
  - the turns, applied by the puzzle contract, are all accepted and reach the target, with a count equal to the ring
    distance from the start;
  - played on ticks 1 … n and committed on tick n + 1, they give `solved` exactly when n is within the budget and the
    level is not `certifiedImpossible` (second-pass clarification 4).
  A certificate checker MUST verify a certificate through `RefutationChecker` with the game's public judgements
  (second-pass clarification 1).
- **FR-R03G0602-010**: A replay digest MUST hash the state fingerprint before the first action and after each action,
  accepted or rejected, through the shared `FingerprintChain`.
- **FR-R03G0602-011**: A shared, game-free replay piece MUST be provided in VisualCoreSimulation, with `///` docs, an
  API baseline update and its own tests. It gives the replay digest of any value-type play over a list of actions
  (fingerprint before and after each action, through `FingerprintChain`), and the state a `PuzzleRules` reaches by a
  list of moves (nil at the first refused move), in the shape of second-pass clarification 5. The game's replay MUST
  use it.
- **FR-R03G0602-012**: Every input MUST be validated before any work. A work budget outside 1 … 100,000,000, or start
  offsets that are not a board of the level (clarification 8), MUST be refused with a typed error (`r3-g06.solver`;
  budget checked first; second-pass clarification 2).
  - The witness MUST convert to the R03-F07 shape, and `PuzzleValidator.certify` MUST agree with it on small levels.
  - New game code goes into new files of `GradientLocksmithCore`, with tests in `GradientLocksmithCoreTests`.

### Input schema (proposal)

- **Solve request:**
  - `level`;
  - `start`: offsets, by default the level's start offsets;
  - `budget`: 1 … 100,000,000, by default 1,000,000.
- **Witness:**
  - `target`: the offsets;
  - `turns`: the `LockMove`s, plus `turnCount`;
  - `changedWheels`;
  - `openingSettings`: a count, at most S^F ≤ 12⁵ = 248,832, so it never saturates;
  - `isUnique` and `work`;
  - `contrast`: a turn with its reason, or `noContrast`;
  - `certificate`, or nil.
- **Constraint numbering:** pins 0 … P − 1, then seam places P + s · S + p (seam-major, then spoke), as R03-G06-01.
- **Replay digest:** the hex SHA-256 over the fingerprint lines, each 64 hex characters followed by LF.

Impossible states, each refused or never produced:

- a witness turn the puzzle refuses, or a witness whose count differs from the ring distance from the start to the
  target;
- a contrast that still opens, or one the puzzle refuses;
- a verdict produced past the budget;
- a dead end that contains an opening setting, or a certificate that does not tile the setting space;
- a uniqueness claim with an opening count other than 1;
- a constraint decomposition that disagrees with the judgement on any setting.

### Key Entities

- **Solve request:** level, start and budget.
- **Solver result:** `solved`, `trivial`, `unsolvable` or `undecided`.
- **Witness:**
  - target and turns, with the turn count and changed wheels;
  - opening count and uniqueness;
  - work, contrast and certificate.
- **Constraint:** a pin or a seam place, with its seam and its decision depth.
- **Replay digest:** a hex string.
- **Replay piece (shared):** a play digest over actions and a move replay through puzzle rules.

## Success Criteria *(mandatory)*

- **SC-R03G0602-001**: For every R03-G06-01 fixture and counterexample level with at most 4,096 settings, and for at
  least 20 small fixed levels, every witness replays to `solved` where the budget and flag allow. Its turn count and
  opening count equal a brute force in 100% of cases.
- **SC-R03G0602-002**: The early-deciding search equals a plain enumeration on 100% of the small levels. The
  constraint decomposition equals the judgement on every setting of those levels.
- **SC-R03G0602-003**: The budget is honoured:
  - 1 over-budget level gives `undecided`, with work equal to the counted nodes;
  - the same level with an ample budget gives its result;
  - gl-10-twelve gives `unsolvable`.
- **SC-R03G0602-004**: Every certificate of the small levels is accepted and proves the brute-force count. 3 tampered
  certificates are refused. At least 1 unique and 1 multi-solution level are proven as such.
- **SC-R03G0602-005**: Every reported contrast's reason equals the judgement's reason for the contrast setting. On
  every fixture with witness turns + 1 < budget that is not `certifiedImpossible`, a commit gives exactly
  `blocked(reason)`. `noContrast` is proven on 1 level.
- **SC-R03G0602-006**: The replay digest of a fixed 20-action list matches a pinned value on 3 of 3 platforms (host and
  the iOS 27.2 and 26.5 simulators), and 1 changed action changes it.
- **SC-R03G0602-007**: `PuzzleValidator.certify` agrees with the solver (valid, with shortest equal to the turn count)
  on at least 5 small levels. At least 4 invalid inputs are refused with `r3-g06.solver`.
- **SC-R03G0602-008**:
  - The host and simulator tests pass, and the CI job runs them.
  - The VisualCore API baseline changes only by the shared replay piece.
  - Every R03-G06-01 pin is unchanged.
  - The reference regression passes 7 of 7.

## Replay, invalid actions, UI and limits

- **Replay strategy:** the solver is a pure function of level, start and budget. The replay digest is pinned on the
  host and both simulators, so it is equal across launches.
- **Invalid action:** an invalid request is refused with a typed error, and nothing is computed. Invalid play actions
  keep R03-G06-01's typed rejections and cues; the replay digest records the unchanged state after each one.
- **UI behaviour:** none in this feature. Hints (R03-G06-07) will use the witness and the contrast.
- **Code-only art acceptance:** this feature draws nothing. GL screenshots start with the renderer feature R03-G06-04.
- **Limits:**
  - the default work budget is 1,000,000 nodes;
  - certificates hold up to 65,536 entries;
  - test levels stay small, so that each test class runs in under 30 seconds locally (measured, not asserted on CI).

## Counterexamples (real cases the solver must catch)

1. **Geared followers searched as free.** A solver that gives a geared wheel its own variable, or leaves it at its
   start when its driver turns, reports settings the player cannot reach, or misses the one they can. gl-04-gear-
   against and gl-05-chain catch it, through the brute force over reachable settings and the puzzle replay of the
   witness.
2. **The long way round.** A solver that counts turns forward only (S − d instead of d) reports a witness longer than
   the shortest solution. A level whose only opening setting is one turn backward catches it, through the comparison
   with `PuzzleValidator`'s shortest solution.
3. **A premature seam check, a budget cut or a lost branch mistaken for proof.** Checking a seam whose outer wheel is a
   follower of an unset free wheel reads it at its start and drops an opening setting. Stopping at the budget, or
   skipping a branch, and then reporting "unique" or "unsolvable" would certify a bad level. The early-deciding
   versus plain comparison catches the first; `undecided` is a distinct result, and the certificate checker refuses a
   gap in the tiling.

## Rejection as a duplicate

The feature is rejected in any of these cases:

- `GradientLocksmithCore` already has a solver;
- the feature would add a second search, certificate, fingerprint chain or ring arithmetic beside the shared pieces;
- VisualCoreSimulation already has a game-free play-replay digest or puzzle move replay.

None of these holds (checked 2026-12-05: `FingerprintChain` offers `append`, `digest` and `static digest(_:)` only,
and the five earlier solvers each hold a private replay loop). This feature adds no second judge and no second puzzle
contract.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass. The simulator tests pass with the replay digest on both runtimes.
- The API baseline is updated, and every R03-G06-01 pin is unchanged.
- The reference regression passes in two chunks, and the gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/VisualCore/Sources/VisualCoreSimulation/PuzzleReplay.swift`, with tests in
  `Packages/VisualCore/Tests/VisualCoreSimulationTests/PuzzleReplayTests.swift`.
- `Packages/ExperiencesRound03/GradientLocksmith/Core/GradientLocksmithSolver.swift`: the variables, the constraint
  depths, the search, the witness, the contrast and the errors.
- `Packages/ExperiencesRound03/GradientLocksmith/Core/GradientLocksmithReplay.swift`: the replay digest, the witness
  and certificate checkers, and the R03-F07 parts.
- Edits: `GradientLocksmithPuzzle.swift` gets `isBoard(_:)` (FR-R03G0602-007).
- Tests: `GradientLocksmithSolverTests.swift` and `GradientLocksmithReplayTests.swift` in
  `GradientLocksmith/CoreTests/`.

## Assumptions

- A pin or seam place depends only on the two wheels of its seam, and a geared wheel only on its root free wheel,
  which is nearer the core. Both hold by R03-G06-01's rules. There is no global constraint.
- Curriculum caps, such as settings per band, solver depth per world and certificate size, are R03-G06-03's rules,
  not solver limits.
- **Traceability:** builds on R03-G06-01 (the rules, lock, play and puzzle contract; pass 2026-12-05) and on
  R03-G03-02 (the shared search, certificate and chain; pass 2026-12-03), and follows R03-G05-02's result shape (pass
  2026-12-04).
- **Source provenance:** round3.md (the Gradient Locksmith design: the hue index in Z₁₂ and the edge transfer
  h_next = (h + δ) mod 12, the solver basis "constraint propagation + backtracking with uniqueness proof", the
  machine-readable witness with its digest and the contrasting invalid action for negative tests).
