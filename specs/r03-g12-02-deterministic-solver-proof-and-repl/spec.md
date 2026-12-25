# Feature Specification: R03-G12-02 — Neon Mosaic Route: deterministic solver, proof and replay

**Feature Branch**: `r03-g12-02-deterministic-solver-proof-and-repl` (spec directory only; work on `main`)

**Created**: 2026-12-25

**Status**: Draft

**Ledger gate**: R03-G12-02 (migration ledger, game feature of experience R03-G12) · FR-R03G1202-###,
SC-R03G1202-###, T-R03G1202-###

**Input**: the archived R03-G12-02 `/speckit-specify` prompt (round3.md line 12973) with the canonical overrides of the
invocation. Feature contract: "Make solver produce machine-checkable win witness and rejection cases; replay hash
equal across process launches." Solver basis: "constraint propagation + backtracking with uniqueness proof".

Canonical overrides:

- **Packaging (ADR-0009).** This feature extends `NeonMosaicRouteCore` in `Packages/ExperiencesRound03` (R03-G12-01,
  pass 2026-12-24) and adds no app target. Levels and their curriculum are R03-G12-03's work. This feature works on
  any valid level, including the fixed levels of R03-G12-01's tests.
- **Device-only items:** none (pure logic). **Owner-only items:** none. No device work before ImplementationLock-100.
- **Faster gates.** Started on 2026-12-25 while R03-G10-05 and R03-G11-03 wait for a hosted CI run; nothing here
  depends on either.
- **Shared features used (all committed):**
  - R03-G03-02 (`ProductSearch`, `ProductRefutation`, `RefutationChecker`, `FingerprintChain` in
    VisualCoreSimulation): the backtracking search, its certificate and the chain under the replay digest.
  - R03-G07-02 (`PuzzleContrast` in VisualCoreSimulation): the contrast search.
  - R03-G06-02 (`PuzzleReplay` in VisualCoreSimulation): the replay digest of a play over actions and the state a
    `PuzzleRules` reaches by a move list.
  - R03-F07 (`LevelWitness`, `LevelPipeline`): the witness is shaped so that R03-G12-03 can store it.
  - R02-F23 (`PuzzleValidator`, `PuzzleRules`, `FairnessBudget`): an independent check of small levels through
    `NeonMosaicRoutePuzzle`.
  - R03-G12-01: the level (`NeonMosaicRouteLevel`: `movableSquares`, `startArrangement`, `arrangementCount`,
    `certifiedImpossible`), the wave (`NeonMosaicRouteWave`: `variables`, `domain`, `arrangement(_:values:)`,
    `constraintCount`, `firstViolation(_:prefix:)`, `violates(_:prefix:constraint:)`, `judge`, `physicalJudge`,
    `swaps`, `swapped`, `squareID`, `square(_:id:)`), the play (`NeonMosaicRoutePlay`, `NeonMosaicRouteAction`,
    `Outcome`, `fingerprint`) and the puzzle contract (`NeonMosaicRoutePuzzle` with `CellPair` moves), with the shared
    `CellGrid`, `HueStep` and `TileArrangements` under them.
- **Reuse (owner ruling of 2026-12-03).** Every piece above is used unchanged. The sound prefix judgement the
  backtracking needs already exists in the wave (R03-G12-01: the multiset bound and the wave refuted while decided on
  a partial prefix, exact on a full one), and so do the swap rule and the judgement. No second judge, no private
  certificate and no private contrast loop is written. The one missing game-free piece, a breadth-first shortest move
  list over a `PuzzleRules`, is lifted into VisualCoreSimulation (decision 4) because a second game already holds a
  private copy.
- **Model:** R03-G11-02 (Sinewave Sculptor's solver, pass 2026-12-25) and R03-G10-02 supply the result
  shape: a witness of fewest moves, a refutation certificate as the uniqueness proof, a contrast and a replay digest.
  The source's "constraint propagation + backtracking" is the shared `ProductSearch` over the wave's prefix form:
  each decided prefix propagates the multiset bound and the wave as far as it is decided, and a refuted prefix is
  abandoned. Unlike the dial games, the moves here are adjacent swaps, which do not decompose by variable, so the
  fewest moves are found by a breadth-first search over arrangements, not by per-variable cost rows.

## Product meaning

For any level, the solver answers whether the movable glass tiles can be arranged so that the colour wave, starting
at the source tile and stepping by δ around the twelve hues, lights every open square exactly once without a fork,
and whether such an arrangement can be reached from the start by adjacent swaps. If it can, it returns:

- the solving arrangement nearest to the start and the swap list of fewest swaps that reaches it;
- how many arrangements solve the level, and whether the solving arrangement is unique.

It also returns two things a checker can verify without trusting the solver. The first is a proof of the solution
count, including that no other arrangement solves. The second is one tempting wrong swap from the solution, with the
judgement the wave gives it. Replaying any list of actions gives a hash that is the same in every process and on
every platform.

## Clarifications

### Session 2026-12-25 (specify; decisions recorded autonomously)

- Q: What are the search variables, values and constraints? → A: R03-G12-01's prefix form, unchanged:
  `NeonMosaicRouteWave.variables(level)` (the movable squares in row-major order), one shared domain
  `domain(level)` (the distinct movable start hues, ascending; a value is an index into it), and
  `arrangement(level, values:)` to turn a full value vector into an arrangement. Constraint 0 is the multiset bound
  (no hue used more often than the movable tiles hold it), constraint 1 the wave refuted while decided
  (`constraintCount` 2). At every prefix, the root included, the search asks `firstViolation(level, prefix:)`; on a
  full prefix it is nil exactly when the arrangement solves, `certifiedImpossible` ignored, so the search proves or
  disproves the flag. Pinned squares are not variables.
- Q: What does the solution count count? → A: Distinct arrangements, not tile permutations: two arrangements that
  differ only by exchanging equal-hue tiles are one arrangement (R03-G12-01), and the search enumerates hue vectors,
  so each solving arrangement is counted once. The count covers every arrangement of the level, reachable or not.
- Q: What is the cost, and how is the witness chosen? → A: Every allowed swap costs one move. The witness is the
  shortest swap list from the start to any arrangement that solves physically (`physicalJudge` is `solved`), found by
  a breadth-first search over arrangements: the swaps of a state are tried in `NeonMosaicRoutePuzzle.moves(in:)`
  order (`CellGrid.pairs` order), a state keeps the parent that discovered it first, and the search stops at the
  first solving state it discovers. This is the lexicographically first shortest swap list (by swap index in each
  state's move list) among all shortest lists to all solving arrangements; its target is the witness target.
  - The goal is the physical judgement, not `NeonMosaicRoutePuzzle.isSolved`, which is never true on a
    `certifiedImpossible` level; so the search can find a solution that would contradict the flag.
  - Rejected: per-variable cost rows (`CheapestSolution`, `CheapestDialSearch`): a swap moves two tiles, so the
    distance between arrangements is not a sum over squares; the number of misplaced tiles is neither a bound nor a
    guide (counterexample 2). Rejected: an explicit `RouteSearch` graph: it needs every state and edge built first.
- Q: Which shared piece is missing? → A: A game-free breadth-first shortest move list over any `PuzzleRules`
  (proposal, name and shape fixed at clarify and plan): from a start, with a goal predicate, a node budget counted in
  discovered states, moves tried in the rules' order and first-discovery parents; it reports the move list, the
  states discovered, or that the reachable set was exhausted without a goal, or that the budget ran out.
  `PuzzleValidator.certify` runs a breadth-first search but returns only counts, not a move list; Amethyst Escape
  (R02) holds a private breadth-first search with parent pointers over encoded states. By the owner's reuse rule the
  second copy is not written: the step goes into VisualCoreSimulation with `///` docs, API baseline lines and tests.
  Amethyst Escape keeps its sealed solver; its adoption is recorded for its next convergence gate, not done here.
- Q: What are the results? → A: In this order: the backtracking search runs first over all arrangements. No solving
  arrangement gives `unsolvable(work:certificate:)`. Otherwise the breadth-first search runs; its first goal test is
  the start, and a solving start gives `trivial` with 0 swaps. Otherwise a goal gives `solved`; an exhausted
  reachable set gives `stranded` (solutions exist but none is reachable by swaps, as on `nm-snake`), with the solution
  count, the reachable count, the work and the certificate. A budget that runs out in either search gives
  `undecided(work:)`, never a verdict on partial evidence.
- Q: How is work counted and bounded? → A: Work is the search nodes of `ProductSearch` (the root and every visited
  prefix) plus the states the breadth-first search discovered (the start included); one budget bounds the sum. The
  default is 4,000,000, the maximum 100,000,000; a budget outside 1 … 100,000,000 is refused. The largest legal
  reachable set is 1,000,000 arrangements (R03-G12-01's level rule).
- Q: What is the proof? → A: The shared `ProductRefutation` of the backtracking search, checked by
  `RefutationChecker` with judgements from the wave's public rules only: "does this prefix violate constraint c" is
  `violates(level, prefix:, constraint:)`; "is this full vector solved" is `arrangement(level, values:)` existing and
  `firstViolation(level, prefix: values) == nil`. It is kept up to 65,536 entries; past that the result keeps its
  verdict and counts and `certificate: nil` says the proof was not kept. A `stranded` verdict is backed by the
  certificate (solutions exist) and by the exhausted reachable count (none reachable); the checker recounts the
  reachable set on small levels.
- Q: Which wrong swap is the rejection case? → A: `PuzzleContrast.first(NeonMosaicRoutePuzzle(level:), from: target,
  reason:)` with the reason the physical judgement of the swapped arrangement (nil when `solved`): the first swap of
  the target's move list that the puzzle applies and whose arrangement does not solve, with that judgement (`forked`
  with the square and candidates, or `stalled` with the square and the lit count). There is no contrast when every
  allowed swap from the target still solves, or when the target allows no swap.
- Q: Which existing levels prove impossibility? → A: `r03-g12-cx-parity` (counterexample 1 of R03-G12-01, flagged
  `certifiedImpossible`): none of its 5,040 arrangements solves, so the solver returns `unsolvable` with a certificate
  the checker accepts, proving the flag honest. `nm-cross`, `nm-big` and `nm-tall` also have no solving arrangement
  although they carry no flag; the solver reports them `unsolvable`, and whether such a level may ship is R03-G12-03's
  rule.
- Q: Which starts does the solver accept? → A: Exactly the boards of the level: one hue per open square, every pinned
  square at its level hue, and the movable squares holding a permutation of the level's movable hues. A new public
  `NeonMosaicRoutePuzzle.isBoard(_:)` (proposal) states the rule through the wave's own `variables`, `domain` and
  `arrangement(_:values:)`, adding no second check. Verification always starts from the level's start; a solve from
  another start serves queries only, such as hints.
- Q: When does a witness contradict the flag? → A: `contradictsFlag` is true exactly for a `solved` or `trivial`
  result on a `certifiedImpossible` level: a reachable arrangement solves, which R03-G12-01 defines the flag to deny.
  A `stranded` or `unsolvable` result on a flagged level confirms the flag.
- Q: How are witness swaps played? → A: `NeonMosaicRouteReplay.actions(for:level:)` (proposal) turns swap i (0-based)
  into `.swap(first: squareID(first), second: squareID(second), tick: i + 1)`, then `.commit(tick: n + 1)`. The play
  ends `solved` exactly when n ≤ the level budget and the level is not `certifiedImpossible`; past the budget the play
  refuses swap n + 1 with `budgetExhausted`, and a flagged level ends its commit `impossible`. The checker returns false
  in both cases, while the puzzle check of the swaps (`PuzzleReplay.replayed` reaching the target, `physicalJudge`
  solved) still runs.
- Q: Which categories of the prompt do not apply? → A: Camera and gesture timing, geometry, shading, persistence, the
  level catalog, renderer fallback paths and D3 resource caps belong to R03-G12-03 … 08 and the device campaign; this
  feature is pure CPU logic with no stored state. Its resource bounds are the work budget, the certificate limit and
  the breadth-first search's memory (fixed at plan, measured on the host).

### Session 2026-12-25 (clarify; resolved autonomously from the committed code)

The answers below were read from the committed sources: `ProductSearch.run(domainSizes:budget:keepLimit:violated:
onSolution:) throws(ProductSearchError) -> ProductSearchOutcome` (`work`, `finished`, `solutionCount`, `refutation`;
`maxVariables` 64), `RefutationChecker.verify(_:violates:solves:) throws(RefutationError) -> Int`,
`PuzzleContrast.first(_:from:reason:) -> (move:, reason:)?`, `PuzzleReplay.digest(from:actions:apply:fingerprint:)`
and `replayed(_:moves:from:)`, `PuzzleValidator.certify(_:rules:) -> PuzzleCertificate` (counts only, no move list),
`PuzzleRules` (`State: Hashable & Codable & Sendable`, `moves(in:)`, `apply(_:to:)`, `isSolved(_:)`) and
`LevelWitness` (VisualCoreSimulation); and in `NeonMosaicRouteCore`: `NeonMosaicRouteWave.variables`, `domain`,
`arrangement(_:values:) -> MosaicArrangement?`, `constraintCount`, `firstViolation(_:prefix:) -> Int?`,
`violates(_:prefix:constraint:) -> Bool`, `physicalJudge(_:_:) -> MosaicJudgement` (`solved`, `forked(at:squares:)`,
`stalled(at:covered:)`; `judge` adds `impossible` for a flagged level), `squareID(_:square:)`,
`NeonMosaicRoutePuzzle` (`moves(in:)`, `apply(_:to:)`, `isSolved(_:)` through `judge`), `NeonMosaicRoutePlay(level:)`,
`apply(_:) -> Result<Outcome, ActionRejected>` and `fingerprint`, and `NeonMosaicRouteAction.swap(first:second:tick:)`,
`.undo`, `.redo`, `.restart`, `.commit`.

- Q: What exactly is the lifted breadth-first step? → A: `PuzzleShortestPath.search(_ rules: R, from start:
  R.State, budget: Int, isGoal: (R.State) -> Bool) throws(ShortestPathError) -> ShortestPathOutcome<R>` in
  VisualCoreSimulation (names are proposals for the plan). The start is discovered and tested first; then states are
  expanded in discovery order, each state's moves in `rules.moves(in:)` order, `apply` results that are nil or already
  discovered are skipped, and every newly discovered state is tested at once (goal test on discovery). The outcome is
  `found(moves:target:explored:)`, `exhausted(explored:)` (no goal in the reachable set) or `unfinished(explored:)`
  (discovering one more state would exceed `budget`); `explored` counts discovered states, the start included. A
  budget below 1 throws `.budget(n)` (reason code `vc.shortest.budget`). It holds no game rule and no judgement of its
  own; `PuzzleValidator` and Amethyst Escape are unchanged.
  - Rejected: extending `PuzzleValidator.certify` (sealed shape, counts by design, and its goal is `isSolved`, which
    a flagged level never meets); a goal test on dequeue (same witness, more work: 163 instead of 93 states on the
    fixture).
- Q: How much memory may the breadth-first search use, and how are states kept? → A: The solver runs the lifted step
  over an internal adapter puzzle whose state is a packed code of the arrangement (4 bits per open square, at most
  36 squares, so three 64-bit words), with the same moves and `apply` as `NeonMosaicRoutePuzzle` delegated to the
  wave's `swaps` and `swapped`; witness moves are the same `CellPair`s. Bound: the step keeps one dictionary entry
  and one parent record per discovered state, so the largest legal search (1,000,000 states) stays below 128 MB; the
  plan measures a full search of `nm-tall`'s 900,900 reachable states once on the host and records the figure
  (measured, not asserted on CI).
  - Rejected: `[Int]` arrangements as keys (about 300 bytes each, several hundred MB at the limit); a dense rank over
    the multiset (a second lift into VisualCoreMath for no gain at these sizes).
- Q: How does the solver call the shared search and checker? → A: `ProductSearch.run(domainSizes: Array(repeating:
  domain(level).count, count: variables(level).count), budget: budget, keepLimit: 65_536, violated: { prefix in
  firstViolation(level, prefix: prefix) }, onSolution: { _ in })`; the solution count is the outcome's
  `solutionCount`. The checker passes `violates(level, prefix:, constraint:)` and `solves = arrangement(level, values:)
  != nil && firstViolation(level, prefix: values) == nil`; a certificate whose domain sizes differ from the level's is
  refused before any check. Movable squares are at most 35 (a 6 × 6 board less the pinned source), inside
  `maxVariables` 64.
- Q: How is the budget split between the two searches, and how is a trivial start found? → A: The backtracking search
  gets the whole budget; the breadth-first step gets what is left (`budget − search work`). An unfinished first
  search gives `undecided(work:)` with its work; an unfinished second gives `undecided` with the sum. The second
  search always runs when solutions exist, and its first goal test is on the start, so a solving start gives
  `trivial` with 0 swaps and 1 state (this is the "start's physical judgement" of the result order). Work in every
  result is search nodes plus states.
- Q: What are the public names and errors? → A: Mirroring R03-G11-02 (proposal): `NeonMosaicRouteSolver.solve(_:start:
  budget:) throws(MosaicSolverError) -> MosaicSolverResult` with `defaultBudget` 4,000,000, `maxBudget` 100,000,000
  and `certificateLimit` 65,536; `MosaicSolverError.budget(Int)` and `.start(String)`, reason code `r3-g12.solver`,
  budget checked first; `MosaicSolverResult`: `solved(MosaicWitness)`, `trivial(MosaicWitness)`,
  `stranded(solutionCount:reachable:work:certificate:)`, `unsolvable(work:certificate:)`, `undecided(work:)`;
  `MosaicWitness` (`target`, `swaps`, `solutionCount`, `searchWork`, `states`, `contrast`, `certificate`,
  `contradictsFlag`, with computed `swapCount`, `work` and `isUnique` = solution count 1) and
  `MosaicContrast(swap: CellPair, judgement: MosaicJudgement)`; `NeonMosaicRouteReplay`: `digest(_:actions:)`,
  `actions(for:level:)`, `verify(_:witness:)`, `verifyCertificate(_:_:) -> Int?` and `pipelineParts(_:)`.
  `NeonMosaicRoutePuzzle.isBoard(_:)` holds exactly when the arrangement has one hue per open square, every pinned
  square at its level hue, and the movable hues in `variables` order map into `domain` and give back the same
  arrangement through `arrangement(level, values:)`.
- Q: How is the replay digest formed, and which 20 actions are pinned? → A: `PuzzleReplay.digest(from:
  NeonMosaicRoutePlay(level:), actions:, apply: { play, action in _ = play.apply(action) }, fingerprint: { $0
  .fingerprint })`, SHA-256 lowercase hex. The pinned list on `r03-g12-fx-small` (budget 8, all nine hues distinct,
  so `sameHue` is covered by the play's own tests): 1 swap r0c0–r0c1 (pinned), 2 swap r0c2–r2c2 (not adjacent),
  3 swap r9c9–r0c2 (unknown square), 4 swap r2c0–r2c1 (accepted), 5 swap r2c1–r2c2 at tick 4 (stale tick), 6 undo,
  7 redo, 8 commit (failed), 9 restart, 10 swap r1c0–r2c0 (accepted), 11 undo, 12 … 15 the four witness swaps,
  16 undo, 17 redo, 18 commit (solved), 19 swap r2c0–r2c1 (level ended), 20 undo (level ended); ticks rise by one
  per action except action 5. The digest is printed on the first run, pinned, and must agree on the second run and both
  simulators.
- Not applicable here (owner delegation): camera and gesture timing, geometry, normals, shading, persistence, the
  level catalog, renderer fallback paths and D3 resource caps (R03-G12-03 … 08 and the device campaign).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every solvable level has a minimal, checkable witness (Priority: P1)

The engineer asks the solver for a level's witness. Within a work budget, the solver proves how many arrangements
solve, then searches the swaps from the start and returns the nearest solving arrangement, the swap list of fewest
swaps that reaches it, and the solution count. A checker replays the swaps through the play, commits, and confirms
`solved` without using the solver.

**Why this priority**: the curriculum (R03-G12-03) and the hints (R03-G12-07) need a proven solution for every level.

**Independent Test**: on every R03-G12-01 fixed level and on at least 20 small fixed levels, every witness replays to
`solved` (within the level budget, not `certifiedImpossible`), and its swap count, solution count and verdict equal
an independent brute force over all arrangements and all swap sequences, judged with the public rules only. Its swap
count equals `PuzzleValidator`'s shortest solution where the validator reaches one.

**Acceptance Scenarios**:

1. **Given** the certified fixture `r03-g12-fx-small` (3 × 3, δ 5, 720 arrangements, start 0 5 3 / 1 8 4 / 10 6 11),
   **When** the solver runs, **Then** the target is 0 5 10 / 1 8 3 / 6 11 4, the swaps are r2c0–r2c1, r2c1–r2c2,
   r1c2–r2c2, r0c2–r1c2 (4 swaps, the only shortest list), the solution count is 1, and the swaps, played and
   committed, end in `solved`.
2. **Given** `nm-triad` (560 arrangements, 2 of them solving), **When** the solver runs, **Then** it returns
   `solved` with 3 swaps (r1c0–r1c1, r1c1–r1c2, r1c0–r1c1: the same pair twice) to 0 4 8 / 8 4 0 / 0 4 8, solution
   count 2, not unique; the other solution is 6 swaps away.
3. **Given** `nm-snake` (one of its 10,080 arrangements solves, but only 16 are reachable), **When** the solver runs,
   **Then** it returns `stranded` with solution count 1 and reachable count 16, never a witness.

### User Story 2 - The search prunes by propagation, backtracks and fails closed (Priority: P1)

The search never runs unbounded. Its work budget counts visited search nodes and discovered arrangements. At every
prefix the wave's prefix judgement is asked, and a branch that every completion fails is abandoned. A search that
would exceed the budget returns `undecided` with the work spent; it is never reported as solvable, stranded or
unsolvable on partial evidence.

**Why this priority**: an unbounded or unsound search could ship an unsolvable level or hang the compiler.

**Independent Test**: a level that needs more work than a small budget returns `undecided`, and with the default
budget it returns its result; the reported work equals the counted nodes plus states (313 + 93 on
`r03-g12-fx-small`, §Model predictions). On every small level the pruning search and a plain enumeration of full
arrangements give identical counts, verdict and witness.

### User Story 3 - Uniqueness and impossibility are proven, not asserted (Priority: P1)

Every decided level within the certificate limit gets a refutation certificate in its result. The shared checker
re-verifies it from the level alone and confirms the solution count: 1 for a unique level, 0 for an unsolvable one
such as `r03-g12-cx-parity`, whose `certifiedImpossible` flag it proves honest.

**Why this priority**: a claimed unique or impossible level that is not is a defect a player can meet.

**Independent Test**: every certificate of the small levels is accepted and its count equals the brute force; three
tampered certificates are refused (a dead end that some completion solves, a gap, and a listed solution that does not
solve).

### User Story 4 - Each level carries a rejection case (Priority: P1)

For a solvable level the solver returns one contrasting swap from the witness target. The wave judges it as not
solving and the solver gives the judgement a commit would report (forked with its candidates, or stalled with the lit
count), so that tests and hints can show "this nearly carries the wave, but…".

**Why this priority**: the feature contract asks for rejection cases next to every witness.

**Independent Test**: for each solvable fixture with witness swaps + 1 ≤ budget that is not `certifiedImpossible`,
play the witness, then the contrast, then commit: the outcome is exactly the failed commit with the reported
judgement. On every other fixture the judgement equals the physical judgement of the contrast arrangement. On
`r03-g12-fx-small` the contrast is r0c2–r1c2 with `stalled(at: 1, covered: 2)`.

### User Story 5 - Replays hash identically across launches and platforms (Priority: P2)

Any action list replayed on a level gives a replay digest: the shared fingerprint chain over the play state before
the first action and after each action, through `PuzzleReplay`. The digest is the same in every process launch and
on every platform, and a changed action changes it.

**Why this priority**: replays back the curriculum's witness files and the regression suites; P2 because the kernel's
fingerprints are already pinned.

**Independent Test**: the digest of a fixed 20-action list on `r03-g12-fx-small` equals a pinned constant on the host
and both simulators, and one changed action gives a different digest.

### Edge Cases

- **The start already solves:** R03-G12-01 does not refuse such a level at load. The result is then `trivial`, with
  0 swaps and a contrast when one exists. Refusing trivial levels is a curriculum rule (R03-G12-03).
- **Several shortest swap lists:** decision 3 fixes the witness (the first in move order). Two independent swaps
  commute, so a two-swap witness has two orders (counterexample 1); `nm-ring` has 6 shortest lists of 4 swaps.
- **Equal hues:** swaps of equal hues are refused by the puzzle (`sameHue` in the play), so the breadth-first search
  never spends a move on one; arrangements are hue vectors, so equal tiles never double a count.
- **Solutions that no swap reaches:** pins and walls can cut the movable squares into separate regions, so an
  arrangement can solve and still be unreachable (`nm-snake`); the result is `stranded`, never `solved`.
- **An exhausted reachable set is not an impossibility proof:** on `r03-g12-cx-route-forks` (counterexample 3) the
  swaps reach only 3 of 12 arrangements; the certificate covers all 12.
- **`certifiedImpossible` levels** are searched on the physical judgement like any level. `unsolvable` or `stranded`
  confirms the flag; a witness proves the flag false, and the result carries `contradictsFlag`.
- **A level that fails at the root:** when the pinned squares alone already refute the wave, the result is
  `unsolvable` after 1 node with a one-entry certificate (`r03-g12-cx-pinned-dead`, §Counterexamples).
- **A level with no allowed swap at the start:** the reachable set is the start alone; the result is `trivial`,
  `stranded` or `unsolvable`.
- **A witness longer than the level budget:** the solver reports the true minimum; the play refuses the swap after
  the budget with `budgetExhausted`, so the witness checker returns false.
- **Work budget limits:** a budget of 0 or below, or above 100,000,000, is refused. The largest work of any fixed
  level in the model is 21,896 nodes (`nm-cross`); a level that needs more than the budget returns `undecided`.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G1202-001**: The solver MUST search the variables of decision 1 depth first in `variables` order with
  values in domain order (odometer order), through the shared `ProductSearch`, asking `firstViolation(level,
  prefix:)` at every prefix, the root included, and abandoning exactly the branches that call reports.
- **FR-R03G1202-002**: The search MUST count every solving arrangement once (decision 2) and MUST NOT depend on the
  start: only the breadth-first search reads it.
- **FR-R03G1202-003**: The witness MUST be the shortest swap list of decision 3 from the start to an arrangement that
  solves physically, found by the lifted breadth-first step; it is the first such list in move order.
- **FR-R03G1202-004**: Every witness swap MUST be accepted by `NeonMosaicRoutePuzzle.apply`, and the swaps MUST reach
  the target.
- **FR-R03G1202-005**: The solver MUST be bounded by one work budget counted as search nodes plus discovered states
  (decision 6), and MUST return `undecided(work:)` when the budget runs out before either search ends.
- **FR-R03G1202-006**: Results MUST be `solved(witness)`, `trivial(witness)`, `stranded(solutionCount:, reachable:,
  work:, certificate:)`, `unsolvable(work:, certificate:)` or `undecided(work:)`, in the order of decision 5; the
  witness carries the target, swaps, solution count, work, contrast, certificate and `contradictsFlag`.
- **FR-R03G1202-007**: The puzzle MUST expose the board rule of decision 10 (`NeonMosaicRoutePuzzle.isBoard`), and the
  solver MUST refuse a start that is not a board before any work.
- **FR-R03G1202-008**: For a solved or trivial witness the solver MUST report the contrast of decision 8 through the
  shared `PuzzleContrast`, or no contrast (nil) when none exists.
- **FR-R03G1202-009**: A witness checker MUST re-verify a witness from the level's start using only the public rules:
  the puzzle accepts every swap, the target is reached and `physicalJudge` is `solved`; and the play over the witness
  actions plus a commit ends `solved` exactly when the swaps fit the level budget and the level is not
  `certifiedImpossible`.
- **FR-R03G1202-010**: A replay digest MUST hash the play's state fingerprint before the first action and after each
  action through the shared `PuzzleReplay` and `FingerprintChain`, refused actions included (their state is
  unchanged).
- **FR-R03G1202-011**: Every input MUST be validated before any work: a work budget outside 1 … 100,000,000 or a start
  that is not a board is refused with a typed `ReasonCodedError` (reason code `r3-g12.solver`).
- **FR-R03G1202-012**: The witness MUST convert to the R03-F07 shape (solution moves, shortest, explored), and
  `PuzzleValidator.certify` MUST agree with it on small unflagged levels (valid, shortest equal to the swap count).
- **FR-R03G1202-013**: The breadth-first step MUST be the lifted, game-free VisualCoreSimulation step of decision 4
  (`PuzzleShortestPath`, clarify session; proposal), with a goal predicate, a budget in discovered states, goal test
  on discovery and first-discovery parents, and the solver MUST keep its states as packed codes within the clarify
  session's memory bound.

### Input schema (proposal)

| Field | Type | Rule |
|---|---|---|
| `level` | `NeonMosaicRouteLevel` | any valid level (R03-G12-01) |
| `start` | `MosaicArrangement` | a board of the level (decision 10); default the level's start |
| `budget` | integer | work budget (nodes plus states), 1 … 100,000,000; default 4,000,000 |
| `actions` (replay) | `[NeonMosaicRouteAction]` | any list; refused actions are recorded as unchanged states |
| `witness` (checker) | solver witness | checked against the level's start only |
| `certificate` (checker) | `ProductRefutation` | checked against the level alone |

### Key Entities

- **Witness**: the target arrangement, the swaps, the solution count, the work, the contrast, the certificate and the
  flag contradiction.
- **Contrast**: one swap from the target and the judgement it earns.
- **Certificate**: the shared refutation over the variables' domain.
- **Stranded result**: the solution count, the reachable count, the work and the certificate of a level whose
  solutions no swap reaches.
- **Replay digest**: the fingerprint chain over a play.

## Success Criteria *(mandatory)*

- **SC-R03G1202-001**: For every R03-G12-01 fixed level and at least 20 small fixed levels (each at most 4,096
  arrangements), the verdict, swap count, solution count and reachable count equal an independent brute force, and
  every witness passes the checker. The model's predictions for the fixed levels are listed in §Model predictions.
- **SC-R03G1202-002**: The pruning search equals a plain enumeration of full arrangements on 100% of the small levels.
- **SC-R03G1202-003**: The budget is honoured: a fixed level returns `undecided` at a budget below its need and its
  result at the default, with the reported work equal to the counted nodes plus states; budgets 0 and 100,000,001 are
  refused.
- **SC-R03G1202-004**: Every certificate of the small levels is accepted and proves the brute-force count; 3 tampered
  certificates are refused.
- **SC-R03G1202-005**: Every reported contrast's judgement equals the physical judgement of the contrast arrangement;
  on every eligible fixture the play commit after the contrast reports exactly that judgement; a small level whose
  target allows no swap (one movable tile left unpinned) reports no contrast (nil).
- **SC-R03G1202-006**: The replay digest of a fixed 20-action list matches a pinned value on 3 of 3 platforms (host,
  iOS 27.2 and 26.5 simulators), and one changed action changes it.
- **SC-R03G1202-007**: On every small level the witness is the first in move order among all shortest swap lists
  (enumerated by brute force), and `PuzzleValidator.certify` agrees with its length on every small unflagged level it
  reaches within its budget.
- **SC-R03G1202-008**: The three counterexamples below are reported exactly as written, and every R03-G12-01 pin is
  unchanged.
- **SC-R03G1202-009**: The lifted breadth-first step gives, on random small puzzles and graphs, exactly what a
  hand-written breadth-first search gives (move list, states discovered, exhausted or unfinished).

## Model predictions

An independent Python model of the committed R03-G12-01 kernel and of the shared searches was built in the scratchpad
on 2026-12-25. It reproduces every value R03-G12-01's tests state (66 of 66 checks: arrangement and reachable counts,
start judgements, routes, the fixture's 4-swap witness, the product-search work 313 and 2,010 with their dead-end
tallies, prefix soundness counts and the validator's shortest 4). Its node count follows `ProductSearch` (the root and
every visited prefix, dead ends and solutions included). Its predictions for the fixed levels (default start and
budget; states = arrangements the breadth-first search discovers up to the first solving one, the start included):

| Level | Verdict | Swaps | Solutions | Search work | Certificate entries | States |
|---|---|---|---|---|---|---|
| `r03-g12-fx-small` | solved | 4 | 1 | 313 | 261 | 93 |
| `r03-g12-cx-parity` | unsolvable | — | 0 | 2,010 | 1,723 | — |
| `r03-g12-cx-fork` | unsolvable | — | 0 | 29 | 15 | — |
| `r03-g12-cx-revisit` | unsolvable | — | 0 | 25 | 17 | — |
| `nm-ring` | solved | 4 | 1 | 79 | 66 | 26 |
| `nm-triad` | solved | 3 | 2 | 742 | 495 | 56 |
| `nm-snake` | stranded | — | 1 | 4,255 | 3,546 | 16 (all reachable) |
| `nm-cross` | unsolvable | — | 0 | 21,896 | 17,517 | — |
| `nm-big` | unsolvable | — | 0 | 136 | 109 | — |
| `nm-tall` | unsolvable | — | 0 | 14,629 | 10,972 | — |

(— means no witness or no breadth-first search.) The witnesses: `nm-ring` r0c2–r0c3, r0c3–r1c3, r2c0–r2c1,
r2c1–r2c2; `nm-triad` as in User Story 1. The fixture's contrast is r0c2–r1c2 giving 0 5 3 / 1 8 10 / 6 11 4,
`stalled(at: 1, covered: 2)`.

**Findings about the kernel.** `nm-cross`, `nm-big` and `nm-tall` have no solving arrangement and no flag; `nm-snake`
has a solution that no swap reaches. Both are legal under R03-G12-01; R03-G12-03 decides what may ship. The
`keepLimit` of 10,000 in R03-G12-01's kernel tests would drop the certificates of `nm-cross` and `nm-tall`; this
feature keeps 65,536.

## Replay, invalid actions, UI and limits

- **Replay strategy:** the solver is a pure function of level, start and budget. The replay digest is pinned on the
  host and both simulators, so it is equal across process launches.
- **Invalid action:** an invalid request is refused with a typed error and nothing is computed. Invalid play actions
  keep R03-G12-01's typed rejections and cues (`notAdjacent`, `pinnedTile`, `sameHue`, `budgetExhausted`, …); the
  replay digest records the unchanged state after each one.
- **UI behaviour:** none in this feature. Hints (R03-G12-07) will use the witness and the contrast.
- **Code-only art acceptance:** this feature draws nothing. GL screenshots captured from the renderer start with the
  scene and look features (R03-G12-04 and R03-G12-05).
- **Limits:** default work budget 4,000,000; certificates up to 65,536 entries; the breadth-first search holds at
  most the reachable set (1,000,000 arrangements at most), its memory bound fixed at plan; test levels stay small, so
  that each test class runs in under 30 seconds locally (measured, not asserted on CI).

## Counterexamples (real cases the solver must catch)

All three were checked by the independent model on 2026-12-25 (every arrangement and every swap sequence up to the
level's reachable set); the tests repeat it.

1. **Two shortest orders and four tile permutations of one arrangement.** `r03-g12-cx-two-orders` (proposal): 2 × 3,
   δ 4, source r1c2, pinned r1c1 and r1c2, budget 4, start 6 6 10 / 10 2 2. Its 4 movable tiles have 24 permutations
   but only 6 distinct arrangements, and exactly one solves: 10 10 6 / 6 2 2 (route r1c2, r0c2, r0c1, r1c1, r1c0,
   r0c0). Four tile permutations give it; the solution count is 1. The fewest swaps are 2, in two commuting orders;
   the witness is r0c0–r1c0 then r0c1–r0c2. `PuzzleValidator` sees 2 shortest paths, so a level that promised a
   unique solution path would fail although the solving arrangement is unique. Search work 19, certificate 10 entries,
   5 states.
2. **The nearest-looking solution is not the nearest by swaps.** `r03-g12-cx-hamming` (proposal): 2 × 3, δ 2, source
   r1c2, pinned r0c0 and r1c2, budget 8, start 8 6 10 / 4 0 2; 24 arrangements, 2 solve. 8 6 4 / 10 0 2 differs from
   the start in only 2 tiles, but they are not adjacent, so it is 5 swaps away; 8 10 0 / 6 4 2 differs in 4 tiles and
   is 3 swaps away. The witness is r0c1–r1c1, r0c1–r0c2, r1c0–r1c1 (3 swaps). A solver that chose by misplaced tiles
   would return a 5-swap witness. Search work 165, certificate 124 entries, 13 states.
3. **The hue sequence fits a route, yet nothing solves.** `r03-g12-cx-route-forks` (proposal): 3 × 2, δ 3, source
   r0c0, pinned r0c0 and r1c1, budget 8, start 6 3 / 9 6 / 9 0, `certifiedImpossible`. The hues 6, 9, 0, 3, 6, 9 are
   exactly one wave's sequence, and the route r0c0, r1c0, r2c0, r2c1, r1c1, r0c1 fits them (6 9 / 9 6 / 0 3), but that
   arrangement forks at the source with candidates r0c1 and r1c0. None of the 12 arrangements solves (7 stall with 2
   lit, 2 with 1, 1 with 3, and 2 fork). The swaps reach only 3 of the 12, so an exhausted swap search would not prove
   the flag; the solver returns `unsolvable` with search work 22 and a 15-entry certificate the checker accepts with
   count 0, which proves the flag.

A fourth case backs the root-refutation edge case: `r03-g12-cx-pinned-dead` (proposal): 3 × 2, δ 4, source r2c0,
pinned r1c0, r2c0 and r2c1, hues 9 5 / 1 5 / 1 9. The pinned neighbours already stall the wave, so the empty prefix
is refuted: `unsolvable` after 1 node with a one-entry certificate.

## Rejection as a duplicate

The feature is rejected in any of these cases:

- `NeonMosaicRouteCore` already has a solver;
- it would add a second search, certificate, contrast loop, fingerprint chain or replay loop beside the shared pieces;
- the lifted breadth-first step would duplicate an existing shared function (none exists on 2026-12-25:
  `PuzzleValidator.certify` returns counts only, `RouteSearch` needs an explicit graph, and Amethyst Escape's search
  is private to its target);
- it would add a second prefix judgement, swap rule or board check beside the wave's `firstViolation`, `violates`,
  `swaps` and `swapped`.

None of these holds (checked 2026-12-25: `NeonMosaicRouteCore` holds the level, wave, play and puzzle only).

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass; the simulator tests pass with the replay digest on both runtimes.
- The API baseline carries the lifted breadth-first step's lines; every R03-G12-01 pin is unchanged.
- The reference regression passes in two chunks, and the gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/NeonMosaicRoute/Core/NeonMosaicRouteSolver.swift`: the backtracking search, the
  breadth-first witness, the contrast, the results and the errors.
- `Packages/ExperiencesRound03/NeonMosaicRoute/Core/NeonMosaicRouteReplay.swift`: the replay digest, the witness
  actions, the witness and certificate checkers, and the R03-F07 parts.
- Edit: `NeonMosaicRoutePuzzle.swift` gets `isBoard(_:)` (FR-R03G1202-007).
- New shared step: a breadth-first shortest move list in `Packages/VisualCore/Sources/VisualCoreSimulation/` (file
  name fixed at plan) with tests in `Packages/VisualCore/Tests/VisualCoreSimulationTests/` and lines in
  `docs/api/visualcore-public-api.txt`.
- Tests: `NeonMosaicRouteSolverTests.swift` and `NeonMosaicRouteReplayTests.swift` in `NeonMosaicRoute/CoreTests/`.

## Assumptions

- The level rule of R03-G12-01 (at most 1,000,000 arrangements) bounds the breadth-first search; a full search of
  the largest legal level fits the default budget, and its memory is measured at plan.
- Curriculum rules, such as refusing trivial, stranded or unflagged unsolvable levels, are R03-G12-03's, not solver
  limits.
- **Traceability:** builds on R03-G12-01 (the rules, wave, play and puzzle contract; pass 2026-12-24), on R03-G03-02
  (the shared search, certificate and chain; pass 2026-12-03), on R03-G06-02 (the shared replay loop; pass
  2026-12-05), on R03-G07-02 (the shared contrast search; pass 2026-12-06), on R03-G09-02 and R03-G10-02 (the result
  shape; pass 2026-12-11 and 2026-12-24) and on R02-F23 (the validator and puzzle contract).
- **Source provenance:** round3.md (the Neon Mosaic Route design: move translucent tiles so a colour wave traverses
  every square once, the hue index h in Z_12 with h_next = (h + δ) mod 12, the solver basis "constraint propagation +
  backtracking with uniqueness proof", a machine-checkable win witness, rejection cases and a replay hash equal across
  launches).
