# Feature Specification: R03-G02-02 — Ripple Clockwork: deterministic solver, proof and replay

**Feature Branch**: `r03-g02-02-deterministic-solver-proof-and-repl` (spec directory only; work on `main`)

**Created**: 2026-12-03

**Status**: Draft

**Ledger gate**: R03-G02-02 (migration ledger, game feature of experience R03-G02) · FR-R03G0202-###,
SC-R03G0202-###, T-R03G0202-###

**Input**: the archived R03-G02-02 `/speckit-specify` prompt (round3.md line 2323) with the canonical overrides of the
invocation. Feature contract: "Make solver produce machine-checkable win witness and rejection cases; replay hash
equal across process launches." Solver basis: "bounded integer-frequency enumeration + adaptive swept-segment
collision".

Canonical overrides:

- **Packaging (ADR-0009).** This feature extends `RippleClockworkCore` in `Packages/ExperiencesRound03` (R03-G02-01,
  pass 2026-12-03) and adds no app target. Levels and their curriculum are R03-G02-03's work; this feature works on
  any valid level, including the fixtures of R03-G02-01.
- **Device-only items:** none (pure logic). **Owner-only items:** none. No device work before ImplementationLock-100.
- **Shared features used:**
  - R03-F07 (`LevelWitness`, `AlterationProof`, `LevelPipeline`): the witness is shaped so R03-G02-03 can store it.
  - R02-F23 (`PuzzleValidator`): an independent check of small levels through `RippleClockworkPuzzle`.
  - R03-F03 (`HarmonicKernel`, `SegmentDistance`, through the R03-G02-01 judge).
- **Model:** R03-G01-02 (Harmonic Helix's solver: witness, contrast, work budget, replay digest) supplies the result
  shape. Unlike Harmonic Helix, Ripple Clockwork has one path summed over every gear, so the level does not split into
  independent parts; the search runs over the whole control product with a sound pruning rule instead.

## Clarifications

### Session 2026-12-03

These were answered autonomously under the owner's standing delegation. The facts were checked read-only in
R03-G02-01's code:

- `RippleClockworkField.kernelPosition` sums each coordinate over all gears with `HarmonicKernel` in fixed point and
  rounds the total half away from zero.
- `judge` records every node's hold count, then looks for volume contact at a sub-tick depth chosen from the effective
  gears.
- `RippleClockworkPlay` blocks a non-solving commit with the first missed node, else the first contact. It rejects a
  tick below the last accepted tick (`staleTick`), and its state fingerprint excludes `lastTick`.

The answers:

- **Q: What exactly is the pruning bound, and why is it sound?**
  - **A:** After the controls of gears 0 … g − 1 are assigned, the partial position at tick t is `Field.position` of
    the assigned gears alone. Each unassigned gear moves the particle by at most `radius + |lift|` (the norm of
    (A cos θ, A sin θ, V sin θ) is at most √(A² + V²) ≤ A + |V|). Kernel and rounding error add at most 1 per gear
    and 2 overall.
  - So with the reach R = Σ over unassigned gears of (radius + |lift| + 1) + 2, a partial assignment is dropped when
    some node has some tick t of its hold window with |P_partial(t) − centre|² > (radius + R)². This is an exact
    `Int64` comparison.
  - Only nodes prune; volumes are judged on complete settings by the full `judge`. Soundness is tested by comparing
    the pruned and unpruned searches on every small level.
  - **Rejected:** a frequency-domain bound per node, which is tighter but harder to prove; volume-based pruning,
    which would need a swept bound over unassigned gears.
- **Q: What is one unit of work, and how does the budget cut the search?**
  - **A:** One unit is one visited search node: a gear whose controls were just assigned, whether partial or
    complete. A gear without controls is one node with one child.
  - The search is depth-first over gears in level order. Within a gear, its dial steps go 0 … steps − 1, then its
    selector indices 0 … count − 1.
  - When the count would exceed the budget, the result is `undecided(work: budget)` at once, with no verdict and no
    partial witness. A complete search with no solving setting gives `unsolvable(work:)`.
  - **Rejected:** a time budget, which is not deterministic.
- **Q: In which order and at which ticks does the witness list its actions?**
  - **A:** Dials go first in dial order, then selectors in selector order. Each control gives |distance| single
    actions in its shorter direction (`turn` ±1 for dials, `shift` ±1 for selectors; a dial tie at half the steps
    turns +1). The actions carry ticks 0, 1, 2, … and the commit carries the next tick.
  - The checker plays exactly this list through `RippleClockworkPlay`, commits, and expects `solved` with `moves`
    equal to the action count. On a `trivial` result it commits at tick 0.
- **Q: How is the contrasting action chosen, and which reason does it report?**
  - **A:** The candidates are the puzzle moves from the target in `RippleClockworkPuzzle` order: dials then selectors,
    −1 before +1. A selector move past an end is skipped. The first candidate whose full `judge` is not solved is the
    contrast.
  - Its reason is the block that `RippleClockworkPlay` gives a commit, computed from that judgement. It does not
    depend on the move budget.
  - A witness with moves > 0 always has a contrast: the move that steps one control back toward the start is one move
    cheaper, so by minimality it does not solve. `noContrast` is therefore proven on a level where every setting
    solves.
- **Q: What exactly does the replay digest cover?**
  - **A:** The lines are the state fingerprint before the first action, then the fingerprint after each action of the
    list, including rejected ones (unchanged state). Each line is the 64-character hex followed by an LF.
  - The digest is the SHA-256 hex of the concatenated lines. Because the fingerprint excludes `lastTick`, two lists
    that differ only in ticks of accepted actions give the same digest, while a stale-tick rejection is still visible
    as an unchanged state.
  - **Rejected:** hashing only accepted actions, since a divergence in a rejected action would go unnoticed.

## Product meaning

For any level, the solver answers whether the level can be won. If it can, the solver returns the cheapest way: the
dial steps and ratio choices to reach, and the list of single actions that reach them from the start. It returns a
proof a checker can re-verify without trusting the solver, and one tempting wrong action that the level rejects.
Replaying any list of actions gives a hash that is the same in every process and on every platform.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every solvable level has a minimal, checkable witness (Priority: P1)

The engineer asks the solver for a level's witness. The solver searches the level's control settings (every dial step
and every ratio choice) within a stated work budget and returns:

- the target settings;
- the action list from the start (single dial turns of ±1 and ratio shifts of ±1), of minimal length in moves;
- the count of solving settings.

A checker replays the action list through the rules, commits, and confirms `solved` without using the solver.

**Independent Test**:

- On the R03-G02-01 fixture levels that are small enough and on at least 20 small fixed levels, every witness replays
  to `solved`.
- Its move count and the solving-setting count equal an independent brute force over all settings judged with the
  public judge only.

**Acceptance Scenarios**:

1. **Given** a solvable level, **When** the solver runs, **Then** the witness's actions, applied through
   `RippleClockworkPlay` and committed, end in `solved`, and no setting closer to the start solves it.
2. **Given** a level with no solving setting, **Then** the solver returns `unsolvable` with the work spent, never a
   wrong witness.

### User Story 2 - The search is bounded, pruned soundly and fails closed (Priority: P1)

The search never runs unbounded. It is limited by a work budget counted in visited search nodes. It assigns the
controls one gear at a time and drops a partial assignment only when a proven bound shows that no completion can hit
some node: the remaining gears can move the particle by at most their combined reach, so a partial position farther
than that reach from a node at any of its hold ticks cannot be completed. A level whose search would exceed the budget
returns `undecided` with the work spent. It is never reported as solvable or unsolvable on partial evidence.

**Independent Test**:

- A level designed to need more work than a small budget returns `undecided`; the same level with an ample budget
  returns its witness; the reported work equals the counted nodes.
- The pruned search and an unpruned enumeration give identical results (witness, counts) on every small level.

### User Story 3 - Each level carries a rejection case (Priority: P1)

For a solvable level, the solver also returns one contrasting single move (a puzzle move of one control by ±1) from
the witness settings that the rules judge as not solved, with the block reason a commit would give (`missedNode` or
`touchedVolume`), so tests and hints can show "this nearly works, but…".

**Independent Test**:

- For each solvable fixture, playing the witness, then the contrasting move as one action, then committing gives
  exactly the reported block reason.
- A level where every single move from the witness still solves reports `noContrast`.

### User Story 4 - Replays hash identically across launches and platforms (Priority: P2)

Any action list replayed on a level gives a replay digest: the hash of the state fingerprints before the first and
after each action. The digest is the same in every process launch and on every platform. A changed action changes it.

**Independent Test**:

- The digest of a fixed 20-action list on a fixed level equals a pinned constant on the host and both simulators.
- One changed action gives a different digest.

### User Story 5 - Solver results feed the shared pipeline (Priority: P2)

The witness converts to the shared R03-F07 witness shape (identity, solution, shortest length, states explored).
`PuzzleValidator.certify` with the witness actions agrees with the solver on small levels, so R03-G02-03 can certify
and store the curriculum without new proof code.

**Independent Test**:

- On at least 5 small levels, `PuzzleValidator.certify` reports `valid` with a shortest length equal to the witness
  move count.

### Edge Cases

- **Start setting already solves:** the result is `trivial` (0 moves). Level authoring in R03-G02-03 rejects trivial
  levels.
- **Ties between settings:** settings at the same move distance are ordered by their control vector (dial steps in
  dial order, then ratio indices in selector order) lexicographically; the first is the witness.
- **Turn direction:** a dial's minimal turn uses the shorter way round; a tie (exactly half the steps) turns `+`.
  Ratio shifts are linear (no wrap): distance |target index − start index|.
- **A gear with both a dial and a selector:** both are separate controls, as in the rules.
- **A level with no dial and no selector:** refused by R03-G02-01 (`r3-g02.controls`); never reaches the solver.
- **`certifiedImpossible` levels:** the solver judges them like any level; an `unsolvable` result is the proof that
  the flag is honest, and a witness on such a level is a level defect the test reports.
- **Witness longer than the level's move budget:** the solver ignores the move budget and reports the true minimum;
  the checker reports `false` when the moves exceed the budget. The curriculum requires `moves ≤ budget`.
- **Work budget limits:** a budget of 0 or below, or above 100,000,000, is refused. The default is 1,000,000 nodes.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0202-001**: The solver MUST enumerate the control settings of a level (each dial's steps, each selector's
  allowed ratios) as a depth-first search over gears in gear order, and judge each complete setting that survives
  pruning with the R03-G02-01 judge.
- **FR-R03G0202-002**: Pruning MUST be sound: a partial assignment is dropped only when the reach bound of
  clarification 1 (|P_partial(t) − centre|² > (radius + R)², with R = Σ unassigned (radius + |lift| + 1) + 2) proves
  that no completion hits some node at some tick of its hold window. A setting the full judge solves is never dropped.
- **FR-R03G0202-003**: The witness MUST minimise the total move count from the start (circular distance per dial plus
  linear distance per selector). Ties are broken by the lexicographic control vector.
- **FR-R03G0202-004**: The witness MUST list actions in control order (dials, then selectors); each control's actions
  are single ±1 turns or shifts in its shorter direction, carrying ticks 0, 1, 2, … (clarification 3), so
  `RippleClockworkPlay` and the puzzle contract accept them.
- **FR-R03G0202-005**: The solver MUST be bounded by a work budget counted in visited search nodes (partial and
  complete; clarification 2). Exceeding it MUST give `undecided(work:)`, never a verdict.
- **FR-R03G0202-006**: Results MUST be `solved(witness)`, `trivial(witness)`, `unsolvable(work:)` or
  `undecided(work:)`, each deterministic.
- **FR-R03G0202-007**: For a solved or trivial witness, the solver MUST report the count of solving settings and, if
  one exists, one contrasting single action from the target (first in puzzle move order: dials then selectors, −1
  before +1) that is not solved, with its block reason; otherwise `noContrast`.
- **FR-R03G0202-008**: A checker MUST re-verify a witness using only the public rules: play the actions, commit, expect
  `solved` and a move count equal to the witness's.
- **FR-R03G0202-009**: A replay digest MUST hash, in order, the state fingerprint before the first action and after
  each accepted or rejected action. It MUST be platform-independent and pinned in tests.
- **FR-R03G0202-010**: The witness MUST convert to the R03-F07 shape; `PuzzleValidator.certify` MUST agree on small
  levels.
- **FR-R03G0202-011**: Every input MUST be validated: a work budget outside 1 … 100,000,000, or start settings of the
  wrong shape or out of range, is refused with a typed error (`r3-g02.solver`) before any work.
- **FR-R03G0202-012**: The R03-G02-01 rules MUST keep their behaviour and pinned values. The new code goes into new
  files of `RippleClockworkCore`, with tests in `RippleClockworkCoreTests`.

### Input schema (proposal)

- **Solve request:** `level`, `start` (settings; default the level's start settings), `budget` (1 … 100,000,000;
  default 1,000,000).
- **Witness:** `target` (settings); `moves` (a list of ±1 control moves, replayed as `turn` or `shift` actions);
  `moveCount`; `solvingSettings` (count, saturating at 2⁶²); `work`; `contrast` (an optional move with its block
  reason) or `noContrast`.
- **Replay digest:** the hex SHA-256 over the concatenated fingerprint lines, each a 64-character hex string and LF.

Impossible states, each refused or never produced:

- a witness whose actions do not solve;
- a `moveCount` different from the cost from the start to the target;
- a contrasting action that still solves;
- a verdict produced past the budget;
- a pruned setting that the full judge solves.

### Key Entities

- **Solve request:** level, start, budget.
- **Solver result:** `solved`, `trivial`, `unsolvable` or `undecided`.
- **Witness:** target, moves, move count, solving settings, work, contrast.
- **Replay digest:** a hex string.

## Success Criteria *(mandatory)*

- **SC-R03G0202-001**: For every R03-G02-01 fixture level with at most 4,096 settings and at least 20 small fixed
  levels, every witness replays to `solved` and its move count equals a brute force over all settings, in 100% of
  cases. (Corrected at implement, 2026-12-03: one public `judge` takes about 10 ms in a debug build, so a brute force
  over 16,384 settings would take about 160 s; the test classes stay under 30 s.)
- **SC-R03G0202-002**: Solving-setting counts equal the brute force, and the pruned search equals an unpruned search,
  on 100% of the small levels.
- **SC-R03G0202-003**: The budget is honoured: 1 over-budget level gives `undecided` with work equal to the counted
  nodes; the same level with an ample budget gives its witness; 1 unsolvable level gives `unsolvable`.
- **SC-R03G0202-004**: Every reported contrasting action gives exactly its block reason on commit; `noContrast` is
  proven on 1 level where every setting solves.
- **SC-R03G0202-005**: The replay digest of a fixed 20-action list matches a pinned value on 3 of 3 platforms (host,
  iOS 27.2 and 26.5 simulators); 1 changed action changes it.
- **SC-R03G0202-006**: `PuzzleValidator.certify` agrees with the solver (valid, shortest equal to moves) on at least 5
  small levels.
- **SC-R03G0202-007**: At least 4 invalid inputs are refused with `r3-g02.solver`.
- **SC-R03G0202-008**: The host and simulator tests pass, the CI job runs them, and the reference regression passes
  7 of 7.

## Replay, invalid actions, UI and limits

- **Replay strategy:** the solver is a pure function of level, start and budget; the replay digest is pinned on the
  host and both simulators.
- **Invalid action:** an invalid request is refused with a typed error and nothing is computed.
- **UI behaviour:** none in this feature; hints (R03-G02-07) use the witness and the contrast.
- **Code-only art acceptance:** this feature draws nothing; GL screenshots start with the renderer feature R03-G02-04.
- **Limits:** the default work budget is 1,000,000 nodes; test levels stay small so each test class runs in under
  30 seconds locally (measured, not asserted on CI).

## Counterexamples (real cases the solver must catch)

1. **A greedy, non-minimal witness.** Fixing gear 0 until node 0 is hit, then gear 1, can miss a setting closer to the
   start, because every gear moves every node's hit. The exhaustive search with a minimal sum and the brute-force
   comparison catch it.
2. **An unsound prune.** A bound that forgets the rounding of the summed path, or uses a gear's radius but not its
   lift, can drop a solving setting near the edge of a node. The pruned-versus-unpruned comparison on small levels,
   including a level whose only solution grazes a node's radius exactly, catches it.
3. **A budget cut mistaken for proof.** A solver that stops at its budget and reports "unsolvable" would mark a good
   level impossible. `undecided` is distinct and never a verdict.

## Rejection as a duplicate

The feature is rejected if `RippleClockworkCore` already has a solver. It does not; R03-G02-01 only certifies small
levels through `PuzzleValidator`. This feature adds no second judge and no second puzzle contract.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass, and so do the simulator tests with the replay digest on both runtimes.
- The reference regression in two chunks passes; the gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/RippleClockwork/Core/RippleClockworkSolver.swift`: the search, the bound, the
  witness, the contrast and the errors.
- `Packages/ExperiencesRound03/RippleClockwork/Core/RippleClockworkReplay.swift`: the replay digest and the witness
  checker.
- Tests `RippleClockworkSolverTests.swift` and `RippleClockworkReplayTests.swift` in `RippleClockwork/CoreTests/`.

## Assumptions

- A gear's contribution to the path depends only on its own dial (phase) and selector (ratio), so a gear-by-gear
  search can bound the unassigned gears by their reach.
- Curriculum caps (move depth per band, gesture travel) are R03-G02-03's rules, not solver limits.
- **Traceability:** builds on R03-G02-01 (rules, judge, play, puzzle contract; pass 2026-12-03) and follows the
  R03-G01-02 result shape.
- **Source provenance:** round3.md (the Ripple Clockwork design: the solver basis and the witness and negative-test
  requirements), R03-G02-01's spec and code.
