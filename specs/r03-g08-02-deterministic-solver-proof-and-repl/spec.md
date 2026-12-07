# Feature Specification: R03-G08-02 — Phase Prism: deterministic solver, proof and replay

**Feature Branch**: `r03-g08-02-deterministic-solver-proof-and-repl` (spec directory only; work on `main`)

**Created**: 2026-12-06

**Status**: Draft

**Ledger gate**: R03-G08-02 (migration ledger, game feature of experience R03-G08) · FR-R03G0802-###,
SC-R03G0802-###, T-R03G0802-###

**Input**: the archived R03-G08-02 `/speckit-specify` prompt (round3.md line 8713) with the canonical overrides of the
invocation. Feature contract: "Make solver produce machine-checkable win witness and rejection cases; replay hash
equal across process launches." Solver basis: "bounded integer-frequency enumeration + adaptive swept-segment
collision".

Canonical overrides:

- **Packaging (ADR-0009).** This feature extends `PhasePrismCore` in `Packages/ExperiencesRound03` (R03-G08-01,
  pass 2026-12-06) and adds no app target. Levels and their curriculum are R03-G08-03's work. This feature works on
  any valid level, including the fixtures and counterexample levels of R03-G08-01.
- **Device-only items:** none (pure logic). **Owner-only items:** none. No device work before ImplementationLock-100.
- **Shared features used (all committed):**
  - R03-G03-02 (`ProductSearch`, `ProductRefutation`, `RefutationChecker`, `FingerprintChain` in
    VisualCoreSimulation): the search, its certificate and the chain under the replay digest.
  - R03-G07-02 (`CheapestSolution`, `PuzzleContrast` in VisualCoreSimulation): the keeper of the cheapest solution
    and the contrast search, lifted there for exactly this use.
  - R03-G06-02 (`PuzzleReplay` in VisualCoreSimulation): the replay digest of a play over actions and the state a
    `PuzzleRules` reaches by a move list.
  - R03-F07 (`LevelWitness`, `LevelPipeline`): the witness is shaped so that R03-G08-03 can store it.
  - R02-F23 (`PuzzleValidator`): an independent check of small levels through `PhasePrismPuzzle`.
  - R03-G04-02 and R03-G08-01 (`RingTurns.distance`, `plan`, `stepped` in VisualCoreMath): the fewest dial steps
    and their direction on a ring of 4 phases or of a packet's allowed harmonics.
  - R03-G08-01: the level, the crystal (`variables`, `domain`, `setting(_:values:)`, `firstViolation(_:prefix:)`,
    `violates(_:prefix:constraint:)`, `judge`, `physicalJudge`, `stepped`, `dialSteps`), the play (`PhasePrismPlay`,
    `PhasePrismAction`, `PrismOutcome`) and the puzzle contract (`PhasePrismPuzzle`, `PrismMove`).
- **Reuse (owner ruling of 2026-12-03).** Every piece above is used unchanged. The sound and exact prefix judgement
  the search needs already exists in the crystal (R03-G08-01 built it for the counterexample proof), and so does the
  dial distance (`dialSteps`, R03-G08-01 convergence). No second judge, no private tracker and no private contrast loop
  is written. The plan audits the earlier solvers for any further game-free piece this solver would copy.
- **Model:** R03-G07-02 (Bessel Fountain's solver) supplies the result shape: a witness of fewest moves, a refutation
  certificate as the uniqueness proof, a contrast and a replay digest. In the source's words the solver is a "bounded
  integer-frequency enumeration": the variables are the adjustable packets' whole harmonics and the adjustable
  chambers' quarter-turn phases, enumerated within a work budget. The "adaptive swept-segment collision" of the source
  is, in this exact integer game, the light-cone test of every packet: a branch ends as soon as some packet whose cone
  is fully decided misses a bead or lights a trap, which holds for every completion.

## Product meaning

For any level, the solver answers whether the dials can be set so that every packet reaches each of its beads at full
intensity and lights no trap. If they can, it returns:

- the setting a player reaches with the fewest dial turns, and the turns themselves;
- how many settings solve the level, and whether the solving setting is unique.

It also returns two things a checker can verify without trusting the solver. The first is a proof of the solution
count, including that no other setting solves. The second is one tempting wrong turn from the solution that the
crystal rejects, with its reason. Replaying any list of actions gives a hash that is the same in every process and on
every platform.

## Clarifications

### Session 2026-12-06 (specify; decisions recorded autonomously)

- Q: What are the search variables and their values? → A: `PhasePrismCrystal.variables(level)`: the harmonics of the
  adjustable packets in packet order, then the adjustable chambers by layer, then lane. A variable's values are
  `PhasePrismCrystal.domain(level, variable)`: [0, 1, 2, 3] for a chamber, the sorted allowed list for a packet. A
  value is an index into that list, and `setting(level, values:)` turns a full value vector into a setting. Fixed
  chambers and one-harmonic packets are not variables. The number of settings is at most 1,000,000 by R03-G08-01's
  level rule (`settingCount`, code `settings`).
- Q: What are the constraints, and how does a branch end? → A: The crystal's own numbering (R03-G08-01): constraint p
  is packet p. At every prefix, the root included, the search asks `PhasePrismCrystal.firstViolation(level, prefix:)`,
  which judges each packet whose harmonic and every adjustable chamber in its light cone are decided, and reports the
  lowest-numbered packet that fails. That is sound (R03-G08-01 proved it on every partial assignment of its small
  levels) and exact on full settings, so a dead end never contains a solving setting. The judgement is the physical one
  (the `certifiedImpossible` flag plays no part), so the search proves or disproves the flag.
- Q: Which cost does the witness minimise? → A: The **turn count** `PhasePrismCrystal.dialSteps(level, from: start,
  to: target)`: the sum over the adjustable chambers of `RingTurns.distance` on the ring of 4, plus the sum over the
  adjustable packets of `RingTurns.distance` between the allowed-list indices. Every dial turn costs one move. Ties go
  to the fewest changed variables, then to the lexicographically smallest value vector, exactly as `CheapestSolution`
  keeps them when solutions are recorded in odometer order.
  - Every dial turn is always legal (a phase wraps on 4, a harmonic cycles through its list, no other limit exists),
    and turns of different dials commute, so the turn count is the fewest moves of the level. The tests check this
    against `PuzzleValidator` and against a breadth-first count on small levels.
- Q: In which order are the witness turns listed? → A: Variable by variable in `variables` order, each variable's turns
  from `RingTurns.plan` between the start and target indices (+1 on a tie, so a half-way phase turns forward). The
  puzzle accepts every turn, because every turn is legal.
- Q: What is the proof? → A: The shared `ProductRefutation` of the search. The checker's judgements come from the
  crystal's public rules only: "does this prefix violate constraint c" is `violates(level, prefix:, constraint:)`;
  "is this full setting solved" is `firstViolation(level, prefix: values) == nil`. The certificate is kept up to
  65,536 entries. Past that the result keeps its verdict and counts, and `certificate: nil` says the proof was not
  kept.
- Q: Which wrong turn is the rejection case? → A: `PuzzleContrast.first(PhasePrismPuzzle(level:), from: target,
  reason:)` with the reason the physical judgement of the result (nil when `solved`): the first move of the puzzle's
  fixed move order whose setting does not solve, with that judgement (`beadDim` or `trapLit`, exact intensity). The
  result says `noContrast` when every single turn from the target still solves.
- Q: Which existing level shows an impossibility proof? → A: counterexample 1 of R03-G08-01
  (`r03-g08-cx-one-harmonic`): none of its 4 settings solves, and a level keeping that crystal must carry
  `certifiedImpossible`. The solver must return `unsolvable` with a certificate the checker accepts, which proves the
  flag honest.
- Q: Which start settings does the solver accept? → A: Exactly the boards of the level: one phase per chamber and one
  harmonic per packet, every fixed chamber at its level phase, every adjustable phase in 0 … 3, every harmonic in its
  allowed list and every one-harmonic packet at its harmonic. A new public `PhasePrismPuzzle.isBoard(_:)` states this
  rule (proposal). Verification always starts from the level's start setting; a solve from another start serves
  queries only, such as hints.

### Session 2026-12-06 (clarify; resolved autonomously from the committed code)

The answers below were read from the committed sources: `ProductSearch.run(domainSizes:budget:keepLimit:violated:
onSolution:) throws(ProductSearchError) -> ProductSearchOutcome` (`work`, `finished`, a saturating `solutionCount`,
`refutation`; `violated` is called once per visited node, the root included; `onSolution` sees each full setting in
odometer order), `RefutationChecker.verify(_:violates:solves:) throws(RefutationError) -> Int`,
`CheapestSolution(start:costs:)` with `record(_:) -> Bool`, `best`, `bestCost` and `bestChanged`,
`PuzzleContrast.first(_:from:reason:)`, `PuzzleReplay.digest(from:actions:apply:fingerprint:)` and
`replayed(_:moves:from:)`, `RingTurns.distance`, `plan` and `stepped`; the model `BesselFountainSolver` and
`BesselFountainReplay`; and in `PhasePrismCore`: `PhasePrismCrystal.variables`, `domain` ([0, 1, 2, 3] for a chamber,
the allowed list for a packet), `setting(_:values:) -> PrismSetting?`, `firstViolation(_:prefix:) -> Int?`,
`violates(_:prefix:constraint:) -> Bool`, `physicalJudge`, `dialSteps(_:from:to:) -> Int?`, `PhasePrismPuzzle`
(`moves(in:)`, `apply(_:to:)`, `isSolved(_:)`), `PhasePrismAction.phase(chamber:direction:tick:)`,
`.harmonic(packet:direction:tick:)`, `.commit(tick:)`, `PhasePrismPlay.apply(_:) -> Result<PrismPlayState,
PrismRejection>` and `PrismOutcome` (`open`, `failedCommit(PrismJudgement)`, `solved`, `impossible`).

- Q: How does the search call the crystal, and what does the certificate checker judge? → A: The search's
  `violated(prefix)` is `PhasePrismCrystal.firstViolation(level, prefix: prefix)` directly: its prefix is already a
  list of domain indices in `variables` order, so no adapter is needed. The domain sizes are `domain(level, v).count`
  per variable. The checker's `violates(prefix, c)` is `violates(level, prefix:, constraint: c)`, and `solves(values)`
  holds exactly when `values.count` equals the variable count and `firstViolation(level, prefix: values)` is nil.
  Unassigned variables read the start value only for packets not yet judged, so the search does not depend on the
  start; only the costs do.
  - Rejected: a second, solver-private judgement.
- Q: How are the costs given to the shared keeper, and how is the solution count reported? → A: `CheapestSolution(
  start: startIndices, costs:)` with `costs[p][v] = RingTurns.distance(from: startIndex[p], to: v, count:
  domainSize[p])`, so Σ costs equals `dialSteps` (the tests check this). `onSolution` records every solution; because
  the search reports them in odometer order, the keeper keeps the lexicographically least among ties. The solution
  count is the outcome's `solutionCount`.
- Q: What are the public names and errors? → A: Mirroring R03-G07-02 (proposal):
  - `PhasePrismSolver.solve(_:start:budget:) throws(PrismSolverError) -> PrismSolverResult`, with `defaultBudget`
    4,000,000, `maxBudget` 100,000,000 and `certificateLimit` 65,536;
  - `PrismSolverError.budget(Int)` and `.start(String)`, reason code `r3-g08.solver`, budget checked first;
  - `PrismSolverResult`: `solved(PrismWitness)`, `trivial(PrismWitness)`, `unsolvable(work:certificate:)`,
    `undecided(work:)`;
  - `PrismWitness` (`target`, `moves`, `changedVariables`, `solutionCount`, `work`, `contrast`, `certificate`,
    `contradictsFlag`, plus the computed `moveCount` and `isUnique`) and `PrismContrast(move: PrismMove, reason:
    PrismJudgement)`;
  - `PhasePrismReplay`: `digest(_:actions:)`, `actions(for:)`, `verify(_:witness:)`, `verifyCertificate(_:_:)` and
    `pipelineParts(_:)`.
- Q: How are witness turns played, given the move budget and the impossibility flag? → A:
  `PhasePrismReplay.actions(for:)` turns move i (0-based) into `.phase(chamber:direction:tick: i + 1)` or
  `.harmonic(packet:direction:tick: i + 1)`, then `.commit(tick: n + 1)`. The play ends `solved` exactly when n ≤ the
  level budget and the level is not `certifiedImpossible`; past the budget the play refuses turn n + 1 with
  `budgetExhausted`, and a `certifiedImpossible` level ends its commit `impossible`. `verify` returns false in both
  cases, while the puzzle check of the moves (`PuzzleReplay.replayed` reaching the target, `physicalJudge` solved)
  still runs. `contradictsFlag` is true exactly for a solved or trivial result on a `certifiedImpossible` level.
- Q: Which categories of the prompt do not apply? → A: Camera and gesture timing, geometry, normals, shading,
  persistence, the level catalog, renderer fallback paths and D3 resource caps belong to R03-G08-03 … 07 and the
  device campaign; this feature is pure CPU logic with no stored state. Its only resource bound is the work budget and
  the certificate limit, both fixed above. The input model is the level, start, budget and action list of the input
  schema.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every solvable level has a minimal, checkable witness (Priority: P1)

The engineer asks the solver for a level's witness. Within a work budget, the solver searches the dials and returns
the target setting, the turn list from the start of minimal length, and the number of solving settings. A checker
replays the turns through the play, commits, and confirms `solved` without using the solver.

**Why this priority**: the curriculum (R03-G08-03) and the hints (R03-G08-07) need a proven solution for every level.

**Independent Test**: on every R03-G08-01 fixture and counterexample level and on at least 20 small fixed levels,
every witness replays to `solved` (within the level budget, not `certifiedImpossible`), and its turn count and
solution count equal an independent brute force over all settings judged with the public judgement only. Its turn
count equals `PuzzleValidator`'s shortest solution.

**Acceptance Scenarios**:

1. **Given** the certified fixture `r03-g08-fx-small` (start phases 3, 2, 3; B at harmonic 2), **When** the solver
   runs, **Then** the target is phases (0, 1, 3) with B at harmonic 1, the turns are harmonic(B, −1), phase(c0, +1),
   phase(c1, −1) (3 turns; c0 wraps from 3 to 0), the solution count is 1 and the turns, played and committed, end in
   `solved`.
2. **Given** a level with no solving setting, **Then** the solver returns `unsolvable` with the work spent and a
   certificate, never a wrong witness.

### User Story 2 - The search prunes by light cones, backtracks and fails closed (Priority: P1)

The search never runs unbounded. Its work budget is counted in visited search nodes. At every prefix the crystal's cone
judgement is asked, and a branch that every completion fails is abandoned. A search that would exceed the budget
returns `undecided` with the work spent; it is never reported as solvable or unsolvable on partial evidence.

**Why this priority**: an unbounded or unsound search could ship an unsolvable level or hang the compiler.

**Independent Test**: a level that needs more work than a small budget returns `undecided`, and with an ample budget
it returns its result; the reported work equals the counted nodes. On every small level the pruning search and a plain
enumeration give identical witness, counts and verdict.

### User Story 3 - Uniqueness and impossibility are proven, not asserted (Priority: P1)

Every decided level within the certificate limit gets a refutation certificate in its result. The shared checker
re-verifies it from the level alone and confirms the solution count: 1 for a unique level, 0 for an unsolvable one
such as `r03-g08-cx-one-harmonic`.

**Why this priority**: a claimed unique or impossible level that is not is a defect a player can meet.

**Independent Test**: every certificate of the small levels is accepted and its count equals the brute force; three
tampered certificates are refused (a dead end whose packet some completion delivers, a gap, and a listed solution
that does not solve).

### User Story 4 - Each level carries a rejection case (Priority: P1)

For a solvable level the solver returns one contrasting turn from the witness target. The crystal judges it as not
solving and the solver gives the reason a commit would report (a dim bead or a lit trap, with its exact intensity),
so that tests and hints can show "this nearly routes, but…".

**Why this priority**: the feature contract asks for rejection cases next to every witness.

**Independent Test**: for each solvable fixture with witness turns + 1 < budget that is not `certifiedImpossible`,
play the witness, then the contrast, then commit: the outcome is exactly `failedCommit(reason)` with the reported
reason. On every other fixture the reason equals the physical judgement of the contrast setting.

### User Story 5 - Replays hash identically across launches and platforms (Priority: P2)

Any action list replayed on a level gives a replay digest: the shared fingerprint chain over the play state before the
first action and after each action, through `PuzzleReplay`. The digest is the same in every process launch and on
every platform, and a changed action changes it.

**Why this priority**: replays back the curriculum's witness files and the regression suites; P2 because the
kernel's fingerprints are already pinned.

**Independent Test**: the digest of a fixed 20-action list on `r03-g08-fx-small` equals a pinned constant on the host
and both simulators, and one changed action gives a different digest.

### Edge Cases

- **The start already solves:** R03-G08-01 does not refuse such a level at load, and a solve from another start can
  meet one too. The result is then `trivial`, with 0 turns. Refusing trivial levels is a curriculum rule
  (R03-G08-03).
- **Ties:** clarification 3 decides them: turn count, then changed variables, then lexicographic values.
- **A phase at half the ring** (distance 2) or a harmonic list of even length at half its length: `RingTurns.plan`
  turns +1, so the witness is fixed.
- **A packet whose cone holds no adjustable chamber and whose harmonic is fixed** is judged at the root. If it fails,
  the level is `unsolvable` with a single dead end covering the whole space.
- **`certifiedImpossible` levels** are searched on the physical judgement like any level. `unsolvable` with a
  certificate proves the flag honest; a witness on such a level proves the flag false, and the result carries it, so
  that R03-G08-03 refuses the level.
- **A witness longer than the level budget:** the solver reports the true minimum; the play refuses the turn after the
  budget with `budgetExhausted`, so the witness checker returns false.
- **Work budget limits:** a budget of 0 or below, or above 100,000,000, is refused. The default is 4,000,000 nodes,
  which covers every legal level without pruning: with at most 1,000,000 settings and every domain at least 2 values,
  a full enumeration visits fewer than 1 + 2 · 1,000,000 nodes.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0802-001**: The solver MUST search the variables of clarification 1 depth first in `variables` order with
  values in domain order (odometer order), through the shared `ProductSearch`.
- **FR-R03G0802-002**: The search MUST be exact: it asks `firstViolation(level, prefix:)` at every prefix, the root
  included, abandons exactly the branches that call reports, and counts every solving full setting.
- **FR-R03G0802-003**: The witness MUST minimise the turn count of clarification 3 from the start, with ties broken by
  fewest changed variables and then the lexicographically smallest value vector, kept by the shared
  `CheapestSolution`.
- **FR-R03G0802-004**: The witness MUST list its turns as `PrismMove`s in the order of clarification 4, and every turn
  MUST be accepted by `PhasePrismPuzzle.apply`.
- **FR-R03G0802-005**: The solver MUST be bounded by a work budget counted in visited search nodes (the root and every
  prefix extended), and MUST return `undecided(work:)` when the budget runs out before the search ends.
- **FR-R03G0802-006**: Results MUST be `solved(witness)`, `trivial(witness)`, `unsolvable(work:, certificate:)` or
  `undecided(work:)`; the witness (`PrismWitness`) carries the target, moves, changed variables, solution count, work,
  contrast, certificate and `contradictsFlag` (clarification session 2).
- **FR-R03G0802-007**: The puzzle MUST expose the board rule of clarification 8 (`PhasePrismPuzzle.isBoard`), and the
  solver MUST refuse a start that is not a board before any work.
- **FR-R03G0802-008**: For a solved or trivial witness the solver MUST report the contrast of clarification 6 through
  the shared `PuzzleContrast`, or `noContrast` when none exists.
- **FR-R03G0802-009**: A witness checker MUST re-verify a witness from the level's start setting using only the public
  rules: the puzzle accepts every turn, the target is reached and `physicalJudge` is `solved`; and the play over the
  witness actions plus a commit ends `solved` exactly when the turns fit the level budget and the level is not
  `certifiedImpossible`.
- **FR-R03G0802-010**: A replay digest MUST hash the play's state fingerprint before the first action and after each
  action through the shared `PuzzleReplay` and `FingerprintChain`, refused actions included (their state is
  unchanged).
- **FR-R03G0802-011**: Every input MUST be validated before any work: a work budget outside 1 … 100,000,000 or a start
  that is not a board is refused with a typed `ReasonCodedError` (reason code `r3-g08.solver`).
- **FR-R03G0802-012**: The witness MUST convert to the R03-F07 shape (solution moves, shortest, explored), and
  `PuzzleValidator.certify` MUST agree with it on small levels (valid, shortest equal to the turn count).

### Input schema (proposal)

| Field | Type | Rule |
|---|---|---|
| `level` | `PhasePrismLevel` | any valid level (R03-G08-01) |
| `start` | `PrismSetting` | a board of the level (clarification 8); default the level's start |
| `budget` | integer | work budget in nodes, 1 … 100,000,000; default 4,000,000 |
| `actions` (replay) | `[PhasePrismAction]` | any list; refused actions are recorded as unchanged states |
| `witness` (checker) | solver witness | checked against the level's start only |
| `certificate` (checker) | `ProductRefutation` | checked against the level alone |

### Key Entities

- **Witness**: the target setting, the turns, the changed variables, the solution count, the work, the contrast, the
  certificate and the flag contradiction.
- **Contrast**: one puzzle move from the target and the judgement it earns.
- **Certificate**: the shared refutation over the variables' domains.
- **Replay digest**: the fingerprint chain over a play.

## Success Criteria *(mandatory)*

- **SC-R03G0802-001**: For every R03-G08-01 fixture and counterexample level and at least 20 small fixed levels (each
  at most 4,096 settings), the verdict, turn count and solution count equal an independent brute force, and every
  witness passes the checker.
- **SC-R03G0802-002**: The pruning search equals a plain enumeration on 100% of the small levels.
- **SC-R03G0802-003**: The budget is honoured: a fixed level returns `undecided` at a budget below its need and its
  result at the default, with the reported work equal to the counted nodes; budgets 0 and 100,000,001 are refused.
- **SC-R03G0802-004**: Every certificate of the small levels is accepted and proves the brute-force count; 3 tampered
  certificates are refused.
- **SC-R03G0802-005**: Every reported contrast's reason equals the physical judgement of the contrast setting; on every
  eligible fixture the play commit after the contrast reports exactly that reason; one level (an adjustable chamber
  outside every packet's cone) reports `noContrast`.
- **SC-R03G0802-006**: The replay digest of a fixed 20-action list matches a pinned value on 3 of 3 platforms (host,
  iOS 27.2 and 26.5 simulators), and one changed action changes it.
- **SC-R03G0802-007**: `PuzzleValidator.certify` agrees with the solver (valid, shortest equal to the turn count) on
  every small solvable level with a unique solution path, and the turn count equals a breadth-first move count.
- **SC-R03G0802-008**: The three counterexamples below are reported exactly as written, and every R03-G08-01 pin is
  unchanged.

## Replay, invalid actions, UI and limits

- **Replay strategy:** the solver is a pure function of level, start and budget. The replay digest is pinned on the
  host and both simulators, so it is equal across process launches.
- **Invalid action:** an invalid request is refused with a typed error and nothing is computed. Invalid play actions
  keep R03-G08-01's typed rejections and cues; the replay digest records the unchanged state after each one.
- **UI behaviour:** none in this feature. Hints (R03-G08-07) will use the witness and the contrast.
- **Code-only art acceptance:** this feature draws nothing. GL screenshots captured from the renderer start with the
  scene and look features (R03-G08-04 and R03-G08-05).
- **Limits:** default work budget 4,000,000 nodes; certificates up to 65,536 entries; test levels stay small, so that
  each test class runs in under 30 seconds locally (measured, not asserted on CI).

## Counterexamples (real cases the solver must catch)

All three are R03-G08-01 fixtures whose settings were enumerated there; the tests repeat that enumeration.

1. **Two packets of one harmonic cannot part.** On `r03-g08-cx-one-harmonic` (one chamber, both packets at harmonic
   1) every one of the 4 settings is refuted: the solver returns `unsolvable` with a certificate that the checker
   accepts with count 0, proving its `certifiedImpossible` flag honest. On its variant with B's harmonic adjustable over
   1 … 4 the solver returns a unique witness at phase 3 with B at harmonic 3, 3 turns away (harmonic(B, +1) twice,
   then phase(c0, −1)).
2. **A recombined packet still lit the trap.** On `r03-g08-cx-recombine` the start (phases 1, 1) delivers the packet
   whole to its bead but lights the trap at 1/2 on the way. A solver that checked beads only would return the start as
   `trivial`. The solver must return the unique witness phases (2, 0), 2 turns away (phase(c0, +1), phase(c1, −1)).
3. **A half-lit bead is not a delivery.** From the fixture's setting after phase(c0, +1) (phases 0, 2, 3; B at
   harmonic 2), where packet A reaches its bead at exactly 1/2, a solve from that start must not report `trivial`; it
   returns the same target as acceptance scenario 1, 2 turns away (harmonic(B, −1), phase(c1, −1)).

## Rejection as a duplicate

The feature is rejected in any of these cases:

- `PhasePrismCore` already has a solver;
- it would add a second search, certificate, cheapest-solution keeper, contrast loop, fingerprint chain, replay loop
  or ring arithmetic beside the shared pieces;
- it would add a second prefix judgement or dial distance beside the crystal's `firstViolation`, `violates` and
  `dialSteps`.

None of these holds (checked 2026-12-06: `PhasePrismCore` holds the level, crystal, play and puzzle only).

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass; the simulator tests pass with the replay digest on both runtimes.
- The API baseline is updated if a shared piece changes, and every R03-G08-01 pin is unchanged.
- The reference regression passes in two chunks, and the gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/PhasePrism/Core/PhasePrismSolver.swift`: the search, the witness, the turn order, the
  contrast, the results and the errors.
- `Packages/ExperiencesRound03/PhasePrism/Core/PhasePrismReplay.swift`: the replay digest, the witness actions, the
  witness and certificate checkers, and the R03-F07 parts.
- Edit: `PhasePrismPuzzle.swift` gets `isBoard(_:)` (FR-R03G0802-007).
- Tests: `PhasePrismSolverTests.swift` and `PhasePrismReplayTests.swift` in `PhasePrism/CoreTests/`.

## Assumptions

- Every board is reachable from every other board by single legal turns, so the turn count of clarification 3 is the
  true fewest-moves distance; the tests check it against `PuzzleValidator` and a breadth-first count on small levels.
- Curriculum caps, such as settings per band, solver work per world and certificate size, are R03-G08-03's rules,
  not solver limits.
- **Traceability:** builds on R03-G08-01 (the rules, crystal, play and puzzle contract; pass 2026-12-06), on
  R03-G03-02 (the shared search, certificate and chain; pass 2026-12-03), on R03-G06-02 (the shared replay loop; pass
  2026-12-05) and on R03-G07-02 (the shared keeper and contrast search and the result shape; pass 2026-12-06).
- **Source provenance:** round3.md (the Phase Prism design: coherent light packets routed through wave-splitting
  chambers, interference beads on crystal facets, the solver basis "bounded integer-frequency enumeration + adaptive
  swept-segment collision", a machine-checkable win witness, rejection cases and a replay hash equal across launches).
