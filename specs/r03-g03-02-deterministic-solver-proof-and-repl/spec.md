# Feature Specification: R03-G03-02 — Prism Symphony: deterministic solver, proof and replay

**Feature Branch**: `r03-g03-02-deterministic-solver-proof-and-repl` (spec directory only; work on `main`)

**Created**: 2026-12-03

**Status**: Draft

**Ledger gate**: R03-G03-02 (migration ledger, game feature of experience R03-G03) · FR-R03G0302-###,
SC-R03G0302-###, T-R03G0302-###

**Input**: the archived R03-G03-02 `/speckit-specify` prompt (round3.md line 3388) with the canonical overrides of the
invocation. Feature contract: "Make solver produce machine-checkable win witness and rejection cases; replay hash
equal across process launches." Solver basis: "constraint propagation + backtracking with uniqueness proof".

Canonical overrides:

- **Packaging (ADR-0009).** This feature extends `PrismSymphonyCore` in `Packages/ExperiencesRound03` (R03-G03-01,
  pass 2026-12-03) and adds no app target. Levels and their curriculum are R03-G03-03's work; this feature works on
  any valid level, including the ten fixtures of R03-G03-01.
- **Device-only items:** none (pure logic). **Owner-only items:** none. No device work before ImplementationLock-100.
- **Shared features used:**
  - R03-F07 (`LevelWitness`, `LevelPipeline`): the witness is shaped so R03-G03-03 can store it.
  - R02-F23 (`PuzzleValidator`): an independent check of small levels through `PrismSymphonyPuzzle`.
  - R02-F14 (`ReplayHash`), R03-G03-01 (`HueStep`, `ChordKind`, the judge, the play and the puzzle contract).
- **Reuse (owner ruling of 2026-12-03).** Two pieces a second game would copy are proposed as shared, game-free
  VisualCoreSimulation pieces instead of Prism Symphony code:
  - a **fingerprint chain** (the replay digest over state fingerprint lines that Harmonic Helix and Ripple Clockwork
    each compute today), which both adopt with their pinned digests unchanged;
  - a **product-space refutation certificate** (a depth-first search over a product of finite domains, with dead ends
    recorded as a prefix and a named violated constraint, and an independent checker that the dead ends and
    solutions tile the whole space). Any game whose controls are independent finite choices can use it.
- **Model:** R03-G02-02 (Ripple Clockwork's solver: witness, contrast, work budget, replay digest) supplies the result
  shape. Unlike Ripple Clockwork, every Prism Symphony constraint (junction or neighbour pair) depends on a known set of
  prisms, so it can be decided as soon as its last prism is set; the search checks it there (constraint propagation by
  earliest decision) and backtracks.

## Product meaning

For any level, the solver answers whether the three voices can be brought into every chord without a neighbour
clash. If they can, it returns the setting a player reaches with the fewest prism turns and the turns themselves, the
fewest direct sets any solution needs, how many settings solve the level and whether the solution is unique. It
returns a proof a checker can re-verify without trusting the solver, including a proof that no other setting solves
the level, and one tempting wrong turn the level rejects. Replaying any list of actions gives a hash that is the same
in every process and on every platform.

## Clarifications

### Session 2026-12-03 (specify; decisions recorded autonomously)

- Q: Which cost does the witness minimise, given that a turn and a direct set each cost 1 move? → A: The witness
  target minimises the **turn distance** (the sum over adjustable prisms of the circular distance on its allowed list
  from the start index), because that is the gesture the player makes and the length `PuzzleValidator` computes. Ties
  go to the fewest changed prisms, then the lexicographically smallest index vector. Separately the result reports
  **fewest sets**: the minimum, over all solving settings, of the number of prisms whose index differs from the start;
  a level can be won within its budget exactly when fewest sets ≤ budget.
  - Rejected: minimising sets only (the turn path would not match the puzzle contract's shortest length).
- Q: What is "constraint propagation" here? → A: Prisms are assigned in level order. Each junction and each neighbour
  pair (listed or implied) depends on the prisms on its voices' paths up to its positions; its **decision depth** is
  the position in the order of its last adjustable prism (0 when it depends on fixed prisms only). After each
  assignment, every constraint decided at that depth is checked, and a violated one ends the branch as a dead end
  naming that constraint. This is exact: a dead end never contains a solving setting.
- Q: What is the uniqueness proof? → A: The **refutation certificate**: the dead ends (each a prefix of indices and the
  constraint it violates) and the solving settings, in search order. A checker that knows only the level confirms
  (1) every dead-end prefix violates its named constraint using its assigned prisms alone, (2) every listed solution
  is solved, and (3) the dead ends and solutions, in order, tile the whole setting space in odometer order without gap
  or overlap. Then the solution count is proven, and "unique" means exactly one.
- Q: How big may a certificate be? → A: The certificate is kept only up to 65,536 entries (dead ends plus solutions);
  past that the result still carries the verdict and counts, and `certificate: nil` says the proof was not kept. The
  curriculum levels of R03-G03-03 must stay under the limit.
- Q: Which wrong turn is the rejection case? → A: The first single puzzle move (adjustable prisms in level order, −1
  before +1) from the witness target that does not solve, with the block reason a commit gives (`unsoundedChord(j)` or
  `conflict(pair)`); `noContrast` when every single move still solves.

### Session 2026-12-03 (`/speckit-clarify`; signatures read: `PuzzleValidator.certify(_:rules:)`, `LevelWitness`,
`ReplayHash`, `HarmonicHelixReplay.digest` and `RippleClockworkReplay.digest`)

- Q: What exactly counts as one unit of work against the budget? → A: One **visited node**: the root (no prism set)
  counts 1, and every assignment of one index to one adjustable prism counts 1, whether it ends in a dead end, goes
  deeper or completes a setting. The search stops with `undecided(work: budget)` when it would visit node budget + 1.
- Q: In which order are a prism's indices tried, and how are constraints numbered? → A: Indices ascend from 0, so the
  search visits settings in odometer order (the last adjustable prism fastest) and the certificate tiles in that
  order. Constraints are numbered junctions first (level order), then listed neighbour pairs, then implied pairs
  (R03-G03-01 order); at one depth they are checked in that order and the first violated one names the dead end.
- Q: What exactly does the shared certificate store and check, being game-free? → A: It stores the domain sizes, and
  entries in search order: `deadEnd(prefix: [Int], constraint: Int)` (the prefix assigns the first prefix-count
  variables) or `solution([Int])`. Its checker confirms the tiling (each entry starts where the previous block ended;
  a dead end covers the product of the remaining domain sizes, a solution covers 1; the blocks end at the space's
  end) and calls a caller-supplied judgement for each entry: "does this prefix violate constraint c?" and "is this
  setting solved?". The game supplies those from its public rules only. The checker refuses a malformed certificate
  with a typed reason (size, gap, overlap, incomplete, notViolated, notSolved).
- Q: Must the fingerprint chain reproduce today's Helix and Ripple digests byte for byte? → A: Yes. Both compute the
  SHA-256 hex of the UTF-8 text of the initial fingerprint and each later fingerprint, each followed by LF; the shared
  chain computes exactly that from a list of fingerprint strings, so adoption leaves every pinned digest unchanged
  (their pin tests prove it). `ReplayHash` (UInt64 checksums per step) is left as it is.
- Q: How does the R03-F07 conversion and `PuzzleValidator` agreement work given its shortest length counts ±1 moves?
  → A: The witness turns are puzzle moves (`PrismMove`, ±1 on an adjustable prism), so `PuzzleValidator.certify` with
  the turns as the stated solution reports `valid` with shortest equal to the turn count (clarification 1's metric).
  The R03-F07 shape takes the turns as `solution`, the turn count as `shortest` and the work as `explored`; R03-G03-03
  builds the stored `LevelWitness` from it.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every solvable level has a minimal, checkable witness (Priority: P1)

The engineer asks the solver for a level's witness. The solver searches the adjustable prisms' indices within a work
budget and returns the target setting, the turn list from the start (single ±1 turns in the shorter direction) of
minimal length, the fewest sets and the count of solving settings. A checker replays the turns through the rules,
commits and confirms `solved` without using the solver.

**Independent Test**:

- On the R03-G03-01 fixtures with at most 4,096 settings and at least 20 small fixed levels, every witness replays to
  `solved`.
- Its turn count, fewest sets and solving count equal an independent brute force over all settings judged with the
  public judge only.

**Acceptance Scenarios**:

1. **Given** a solvable level, **When** the solver runs, **Then** the witness turns, applied through the puzzle
   contract, reach the target; the target's sets, played through `PrismSymphonyPlay` and committed, end in `solved`;
   and no solving setting has a smaller turn distance.
2. **Given** a level with no solving setting, **Then** the solver returns `unsolvable` with the work spent and a
   certificate, never a wrong witness.

### User Story 2 - The search propagates, backtracks and fails closed (Priority: P1)

The search never runs unbounded. It is limited by a work budget counted in visited search nodes. A constraint is
checked at its decision depth, and a branch that violates it is abandoned. A level whose search would exceed the
budget returns `undecided` with the work spent; it is never reported as solvable or unsolvable on partial evidence.

**Independent Test**:

- A level that needs more work than a small budget returns `undecided`; with an ample budget it returns its result;
  the reported work equals the counted nodes.
- The propagating search and a plain enumeration give identical results (witness, counts) on every small level.

### User Story 3 - Uniqueness and impossibility are proven, not asserted (Priority: P1)

For every decided level within the certificate limit, the result carries a refutation certificate. An independent
checker re-verifies it from the level alone and confirms the solution count; for a unique level that count is 1, and
for an unsolvable level (such as a `certifiedImpossible` fixture) it is 0.

**Independent Test**:

- Every certificate of the small levels is accepted by the checker, and its count equals the brute force.
- Four tampered certificates are refused: a dead end whose constraint is not violated, a missing dead end (a gap), a
  repeated dead end (an overlap) and a listed solution that is not solved.

### User Story 4 - Each level carries a rejection case (Priority: P1)

For a solvable level, the solver returns one contrasting single turn from the witness target that the rules judge as
not solved, with the block reason a commit would give, so tests and hints can show "this nearly works, but…".

**Independent Test**:

- For each solvable fixture, playing the witness, then the contrast as one action, then committing gives exactly the
  reported block reason.
- A level where every single turn from the witness still solves reports `noContrast`.

### User Story 5 - Replays hash identically across launches and platforms (Priority: P2)

Any action list replayed on a level gives a replay digest: the fingerprint chain of the state before the first action
and after each action. The digest is the same in every process launch and on every platform; a changed action changes
it. The chain is shared, and Harmonic Helix and Ripple Clockwork adopt it with their pinned digests unchanged.

**Independent Test**:

- The digest of a fixed 20-action list on a fixed level equals a pinned constant on the host and both simulators; one
  changed action gives a different digest.
- The existing replay-digest pins of Harmonic Helix and Ripple Clockwork still pass after adoption.

### Edge Cases

- **Start setting already solves:** the result is `trivial` (0 turns, 0 sets). Level authoring in R03-G03-03 rejects
  trivial levels.
- **Ties:** see clarification 1 (turn distance, then changed prisms, then lexicographic indices).
- **Turn direction:** a prism's minimal turn uses the shorter way round its list; a tie (exactly half the list) turns
  `+1`.
- **Fixed prisms** are not search variables; a constraint that depends only on fixed prisms is decided at depth 0, so
  a level whose fixed part already fails is `unsolvable` with a single dead end covering the whole space.
- **Shared prisms** appear once in the search; every voice through them uses the same index.
- **`certifiedImpossible` levels:** judged like any level; `unsolvable` with a certificate proves the flag honest, and
  a witness on such a level is a level defect the test reports.
- **Witness with more sets than the budget:** the solver reports the true minima; the checker reports `false` when
  fewest sets exceed the level's budget.
- **Work budget limits:** a budget of 0 or below, or above 100,000,000, is refused. The default is 1,000,000 nodes.
- **Huge levels:** the setting count may exceed 2⁶²; counts saturate at 2⁶² and the search ends at its budget.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0302-001**: The solver MUST search the adjustable prisms' indices depth first in level order, checking each
  constraint at its decision depth (clarification 2) with the R03-G03-01 hue rules, and judging each complete
  surviving setting with the R03-G03-01 judge.
- **FR-R03G0302-002**: Constraint checking MUST be exact: a dead end never contains a solving setting, and every
  setting the judge solves is reported.
- **FR-R03G0302-003**: The witness MUST minimise the turn distance from the start, with the tie-break of
  clarification 1, and the result MUST report fewest sets.
- **FR-R03G0302-004**: The witness MUST list single ±1 turns in prism order, each in its shorter direction, carrying
  ticks 0, 1, 2, …, so `PrismSymphonyPlay` and the puzzle contract accept them.
- **FR-R03G0302-005**: The solver MUST be bounded by a work budget counted in visited search nodes (the root and
  every single prism assignment; clarification 6). Exceeding it MUST give `undecided(work:)`, never a verdict.
- **FR-R03G0302-006**: Results MUST be `solved(witness)`, `trivial(witness)`, `unsolvable(work:, certificate:)` or
  `undecided(work:)`, each deterministic; solved and trivial carry the solving count, the uniqueness flag and the
  certificate (or nil past 65,536 entries).
- **FR-R03G0302-007**: A shared, game-free product-space refutation certificate and checker MUST be provided in
  VisualCoreSimulation (clarifications 3 and 8: game-free entries, caller-supplied judgements, typed refusals
  `vc.refutation.size|gap|overlap|incomplete|notViolated|notSolved`; invalid search inputs refused with
  `vc.search.*`), with `///` docs, API baseline and tests, and Prism Symphony MUST use it with ascending indices and
  the constraint numbering of clarification 7.
- **FR-R03G0302-008**: For a solved or trivial witness, the solver MUST report the contrast of clarification 5 or
  `noContrast`.
- **FR-R03G0302-009**: A witness checker MUST re-verify a witness using only the public rules: the turns, applied by
  the puzzle contract, reach the target with a count equal to the turn distance; the sets of the changed prisms,
  played and committed (one move each, within the budget), give `solved`.
- **FR-R03G0302-010**: A replay digest MUST hash the state fingerprint before the first action and after each
  accepted or rejected action through a shared fingerprint chain in VisualCoreSimulation (clarification 9: the
  SHA-256 hex of the fingerprint lines, each with LF), which Harmonic Helix and Ripple Clockwork adopt with their
  pinned digests unchanged.
- **FR-R03G0302-011**: Every input MUST be validated: a work budget outside 1 … 100,000,000, or start settings of the
  wrong count or out of range, is refused with a typed error (`r3-g03.solver`) before any work.
- **FR-R03G0302-012**: The witness MUST convert to the R03-F07 shape, `PuzzleValidator.certify` MUST agree on small
  levels, and the R03-G03-01 rules MUST keep their behaviour and pinned values. New game code goes into new files of
  `PrismSymphonyCore` with tests in `PrismSymphonyCoreTests`.

### Input schema (proposal)

- **Solve request:** `level`, `start` (settings; default the level's start settings), `budget` (1 … 100,000,000;
  default 1,000,000).
- **Witness:** `target` (settings); `turns` (±1 prism moves); `turnCount`; `fewestSets`; `solvingSettings` (count,
  saturating at 2⁶²); `isUnique`; `work`; `contrast` (a move with its block) or `noContrast`; `certificate` or nil.
- **Certificate (shared):** `domainSizes` (one per variable), `entries` in search order, each either
  `deadEnd(prefix, constraint)` or `solution(values)`.
- **Replay digest:** the hex SHA-256 over the fingerprint lines, each 64 hex characters and LF.

Impossible states, each refused or never produced:

- a witness whose turns do not solve, or a turn count different from the distance from the start to the target;
- a contrast that still solves;
- a verdict produced past the budget;
- a dead end that contains a solving setting, or a certificate that does not tile the setting space;
- a uniqueness claim with a solving count other than 1.

### Key Entities

- **Solve request:** level, start, budget.
- **Solver result:** `solved`, `trivial`, `unsolvable` or `undecided`.
- **Witness:** target, turns, turn count, fewest sets, solving count, uniqueness, work, contrast, certificate.
- **Refutation certificate:** domain sizes and entries (dead end or solution).
- **Replay digest:** a hex string.

## Success Criteria *(mandatory)*

- **SC-R03G0302-001**: For every R03-G03-01 fixture with at most 4,096 settings and at least 20 small fixed levels,
  every witness replays to `solved` and its turn count, fewest sets and solving count equal a brute force, in 100% of
  cases.
- **SC-R03G0302-002**: The propagating search equals a plain enumeration on 100% of the small levels.
- **SC-R03G0302-003**: The budget is honoured: 1 over-budget level gives `undecided` with work equal to the counted
  nodes; the same level with an ample budget gives its result; 1 unsolvable level gives `unsolvable`.
- **SC-R03G0302-004**: Every certificate of the small levels is accepted and proves the brute-force count; 4 tampered
  certificates are refused; at least 1 unique and 1 multi-solution level are proven as such.
- **SC-R03G0302-005**: Every reported contrast gives exactly its block reason on commit; `noContrast` is proven on 1
  level.
- **SC-R03G0302-006**: The replay digest of a fixed 20-action list matches a pinned value on 3 of 3 platforms (host,
  iOS 27.2 and 26.5 simulators); 1 changed action changes it; the Helix and Ripple replay pins are unchanged.
- **SC-R03G0302-007**: `PuzzleValidator.certify` agrees with the solver (valid, shortest equal to the turn count) on
  at least 5 small levels; at least 4 invalid inputs are refused with `r3-g03.solver`.
- **SC-R03G0302-008**: The host and simulator tests pass, the CI job runs them, the VisualCore API baseline changes
  only by the two shared pieces, and the reference regression passes 7 of 7.

## Replay, invalid actions, UI and limits

- **Replay strategy:** the solver is a pure function of level, start and budget; the replay digest is pinned on the
  host and both simulators, so it is equal across launches.
- **Invalid action:** an invalid request is refused with a typed error and nothing is computed.
- **UI behaviour:** none in this feature; hints (R03-G03-07) use the witness and the contrast.
- **Code-only art acceptance:** this feature draws nothing; GL screenshots start with the renderer feature R03-G03-04.
- **Limits:** default work budget 1,000,000 nodes; certificates up to 65,536 entries; test levels stay small so each
  test class runs in under 30 seconds locally (measured, not asserted on CI).

## Counterexamples (real cases the solver must catch)

1. **A greedy witness.** Setting prism 0 until junction 0 sounds, then prism 1, misses a cheaper setting, because a
   shared prism moves two voices at once. The exhaustive search and the brute-force comparison catch it.
2. **A premature check.** Checking a junction before its last prism is set (for example forgetting that a shared
   prism later on voice C changes C's hue at that junction) would drop a solving setting. The
   propagating-versus-plain comparison on small levels, including a level whose only solution depends on a shared
   prism set last, catches it.
3. **A budget cut or a lost branch mistaken for proof.** A solver that stops at its budget, or skips a branch, and
   reports "unique" or "unsolvable" would certify a bad level. `undecided` is distinct, and the certificate checker
   refuses a gap in the tiling.

## Rejection as a duplicate

The feature is rejected if `PrismSymphonyCore` already has a solver, or if VisualCoreSimulation already has a
product-space refutation certificate or a fingerprint-line chain. It has neither (checked 2026-12-03: `ReplayHash`
chains `UInt64` checksums per step, `CertificateChecker` checks route certificates). This feature adds no second judge
and no second puzzle contract.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass, and so do the simulator tests with the replay digest on both runtimes.
- The API baseline is updated, the Helix and Ripple pins are unchanged, and the reference regression in two chunks
  passes; the gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/VisualCore/Sources/VisualCoreSimulation/ProductRefutation.swift` and
  `Packages/VisualCore/Sources/VisualCoreSimulation/FingerprintChain.swift`, with tests in
  `Packages/VisualCore/Tests/VisualCoreSimulationTests/`.
- `Packages/ExperiencesRound03/PrismSymphony/Core/PrismSymphonySolver.swift`: the search, the decision depths, the
  witness, the contrast and the errors.
- `Packages/ExperiencesRound03/PrismSymphony/Core/PrismSymphonyReplay.swift`: the replay digest and the checkers.
- Tests `PrismSymphonySolverTests.swift` and `PrismSymphonyReplayTests.swift` in `PrismSymphony/CoreTests/`.
- Edits: `HarmonicHelixReplay.swift` and `RippleClockworkReplay.swift` adopt the fingerprint chain.

## Assumptions

- A constraint's hues depend only on the prisms on its voices' paths up to its positions, so its decision depth is
  known from the level alone.
- Curriculum caps (settings per band, certificate size) are R03-G03-03's rules, not solver limits.
- **Traceability:** builds on R03-G03-01 (rules, judge, play, puzzle contract; pass 2026-12-03) and follows the
  R03-G02-02 result shape.
- **Source provenance:** round3.md (the Prism Symphony design: the solver basis "constraint propagation +
  backtracking with uniqueness proof" and the witness and negative-test requirements), R03-G03-01's spec and code.
