# Feature Specification: R03-G20-02 — Time-Lock Labyrinth: deterministic solver, proof and replay

**Feature Branch**: `r03-g20-02-deterministic-solver-proof-and-repl` (spec directory only; work on `main`)

**Created**: 2026-12-25

**Status**: Draft

**Ledger gate**: R03-G20-02 (migration ledger, game feature of experience R03-G20) · FR-R03G2002-###,
SC-R03G2002-###, T-R03G2002-###

**Input**: the archived R03-G20-02 `/speckit-specify` prompt (round3.md line 21494) with the canonical overrides of the
invocation. Feature contract: "Make solver produce machine-checkable win witness and rejection cases; replay hash equal
across process launches." Math foundation: state[k+1] = F(state[k], actions[k]), a snapshot every 120 ticks and a hash
of the canonical state. Solver basis: "bounded time-expanded search with cycle memoization".

Canonical overrides:

- **Packaging (ADR-0009).** This feature extends `TimeLockLabyrinthCore` in `Packages/ExperiencesRound03` (R03-G20-01,
  pass 2026-12-25, revision `da0f9ca9`) and adds no app target, bundle identifier, scheme or store listing.
  Entitlement is the shared premium purchase (UA-F08). Levels and their curriculum are R03-G20-03's work. This feature
  works on any valid level, including the ten fixed levels of R03-G20-01's tests.
- **Device-only items:** none (pure logic). **Owner-only items:** none. No device work before ImplementationLock-100.
- **Faster gates.** Started on 2026-12-25 right after R03-G19-02's record (pass 2026-12-25), beside the curriculum steps
  of R03-G18-03 and R03-G19-03; nothing here depends on them but the order of the Pendulum Timeglass install, which
  follows R03-G19-03's commits under `PendulumTimeglass/` (§Lessons, Install window).
- **Shared features used (all committed, read on 2026-12-25):**
  - R03-G03-02 (`ProductSearch`, `ProductRefutation`, `RefutationChecker`, `FingerprintChain` in
    VisualCoreSimulation): the search, its certificate and the chain under the replay digest. `ProductSearch`
    accepts up to 64 variables (`maxVariables`); a level here has at most 6 · 8 = 48 entries.
  - R03-G07-02 (`CheapestSolution`, `PuzzleContrast`): the keeper of the cheapest solution and the contrast search.
  - R03-G11-02 (`CheapestDialSearch.run(sizes:start:wraps:budget:keepLimit:violated:)`): the lifted search-and-keep
    step over rings and lines (`RingTurns.costRows` and `RingTurns.steps` with `wraps`).
  - R03-G06-02 (`PuzzleReplay`): the replay digest of a play over actions and the state a `PuzzleRules` reaches by a
    move list.
  - R03-F07 (`LevelWitness`, `LevelPipeline`): the witness is shaped so that R03-G20-03 can store it.
  - R02-F23 (`PuzzleValidator`): an independent check of small levels through `TimeLockLabyrinthPuzzle`.
  - R03-G19-02 (`PendulumTimeglassSolver`, pass 2026-12-25): the solver shape this feature follows, its internal
    whole-loop judgement memo `TimeglassJudgementMemo` and its binary-slot search glue, both of which this feature
    lifts and migrates Pendulum Timeglass onto (clarify C1 … C3).
  - R03-G20-01: the level (`TimeLockLabyrinthLevel`, `LabyrinthPatterns`, `LabyrinthToggle`, `startPatterns`,
    `freeGates`, `maxBudget` 40), the run (`TimeLockLabyrinthRun.domainSizes`, `patterns(_:values:)`,
    `constraintCount` 2, `firstViolation(_:prefix:)`, `violates(_:prefix:constraint:)`, `judge`, `physicalJudge`,
    `moves`, `applied`, `gateID(_:gate:)`, `gate(_:id:)`), the play (`TimeLockLabyrinthPlay`,
    `TimeLockLabyrinthAction`, `ActionRejected`, `Outcome`, `fingerprint`) and the puzzle contract
    (`TimeLockLabyrinthPuzzle`, `Move` = `LabyrinthToggle`).
- **Reuse (owner ruling of 2026-12-03, CLAUDE.md rule 13).** Every piece above is used unchanged, with two lifts. The
  judgement the search needs exists in the run (R03-G20-01): `firstViolation` judges only the gates a prefix decides
  (the locked ones, and every free gate whose whole loop of slot values is in the prefix), so it is sound on prefixes
  and exact on a full value vector (constraint 0 the traveler cannot reach the exit and finish the hold by the horizon,
  1 a contact on the part of the run already fixed). Two pieces Pendulum Timeglass wrote for the same shape of search
  are what a second game would now copy, so both move to VisualCoreSimulation, game-free, and both games use them
  (clarify C1 … C3): the whole-loop judgement memo as `BlockJudgementMemo` and the binary-slot glue around
  `CheapestDialSearch.run` (entries, start check, search, steps as block toggles) as `BinaryBlockSearch` (proposals).
  No second judge, no private keeper, no private contrast loop, no breadth-first loop and no other new shared step
  is written.
- **The archived basis, made concrete.** "Time-expanded": every candidate pattern set is judged by one run of the
  timeline, ticks 0 … horizon (at most 120, one snapshot window of the source's state model). "Cycle memoization":
  a gate's state at tick t depends only on t mod loop (`RingTurns.wrapped`), so the search does not branch per tick;
  it branches per slot of the loop, one decision per residue class covering every tick of the horizon, and a gate is
  judged once its whole cycle is decided. The judgement of a prefix therefore changes only at whole loops, and the
  solver keeps one judgement per whole-gate depth 0 … F − 1 (at most six) instead of re-running the timeline at every
  node (clarify Q12). "Bounded": one work budget counted in visited search nodes.
- **Why not a breadth-first walk, and why no `stranded` result.** A toggle flips one slot of one free gate, toggles
  commute, and every pattern set is reachable from every other (R03-G20-01: all 4,096 of the fixture are reachable).
  The fewest toggles to a pattern set is therefore the number of slot values in which it differs from the start,
  exactly the cost `CheapestDialSearch` keeps over entries of size 2. A breadth-first walk (`PuzzleShortestPath`, as in
  R03-G18-02) would store up to 2⁴⁸ states for the same answer, and no escaping pattern set is ever unreachable, so a
  solver result "solutions exist but none is reachable" cannot arise (clarify Q7). The run's `stranded` judgement is
  a different thing: it is a reason (constraint 0, a contrast reason, a failed commit), never a solver result.

## Lessons applied up front

Taken from the prior solver gates (R03-G17-02 … R03-G19-02) and from R03-G20-01's own record:

- **Predict from the committed code, not from a plan.** R03-G20-01's replica of the constraint form predicted 7,111
  search nodes on fx-small; the committed `violations` judges the whole run when the traveler never reaches an
  undecided gate, and the host pinned 6,151 nodes and dead ends `0:19,1:3053`. Every number below comes from a model
  that transcribes the committed `violations` and reproduces those pins (§Model predictions).
- **A reason that cannot fire is recorded with its argument and asserted.** Each such case below (no `stranded`
  result, the target re-judgement, a refusal of the shared search, a `nil` from the shared step, a contrast reason of
  `escaped` or `impossible`, `lockedGate` in the fx-small replay) names why it cannot fire and the test that asserts it.
- **Documented declarations.** Every declaration, internal ones included, carries `///` with its cost (the
  `documented-decls` and `documented-api` checks cover public declarations; internal ones are read at reconcile).
- **Pins and probes.** A pin starts as "RECORD" and is written in only after two agreeing exit-0 host runs; a
  separate non-failing probe test prints every promised field (`PROBE replay-digest <hex>` and the other line of
  FR-R03G2002-010).
- **No wall-clock assertion.** Times are printed as probes and measured locally; CI runners are slower and no test
  compares a duration.
- **CI group c.** `TimeLockLabyrinth` and `PendulumTimeglass` are in the `round03-host-tests` group c filter of
  `.github/workflows/ci.yml` (job limit 45 minutes). The local mirror of group c last took 348.3 s of its 540 s limit
  (`R03-G19-03.ci-mirror-c`, 2026-12-25), measured after R03-G19-03's commit `4d8d3413e` added the Pendulum
  Timeglass Compiler, Curriculum and Probe suites (8.1, 28.0 and 44.7 s in that mirror). The mirror runs the test
  bundles one after another and the suites of one bundle in parallel, so the two new Time-Lock Labyrinth suites add
  about the time of the slower one (about 20 … 35 s): about 368 … 383 s, re-measured at implement (`ci-mirror-c`:
  383.97 s, no warning and no move).
  Above 432 s (80 %) the record notes a warning for the next group-c gate; past 459 s (85 %, the line R03-G19-03
  used) the heaviest stored-curriculum game of group c moves to group d rather than a test being shortened.
- **API baseline with the source.** The two lifts and their baseline lines are committed together (clarify C3). The
  baseline is a sorted set in which duplicate lines collapse, so its growth is counted in distinct lines: exactly
  17, none of which exists today (6,493 → 6,510; plan research S12).
- **Install window.** Every build of `Packages/ExperiencesRound03` compiles VisualCoreSimulation, so the lift sources,
  their tests and their baseline lines are installed together, and only while no other chain compiles that package
  (`pgrep -fl 'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing); the Pendulum Timeglass edit is
  installed after R03-G19-03's commits under `PendulumTimeglass/` (the curriculum commit `4d8d3413e`, then
  `780f1dd91`, which changed only `PendulumTimeglassCurriculumTests.swift`, and `d6da94db4`, which changed only test
  files; none touched `PendulumTimeglassSolver.swift`), under the same rule; the install base was `d6da94db4`.

## Product meaning

For any level, the solver answers whether gate slots can be set in the loop so that the light traveler reaches the
exit and holds it for the level's hold before any sentinel touches it. If they can, it returns:

- the pattern set a player reaches with the fewest toggles, and the toggles themselves;
- how many pattern sets let the traveler escape, and whether the escaping pattern set is unique.

It also returns two things a checker can verify without trusting the solver. The first is a proof of the escape
count, including that no other pattern set escapes. The second is one tempting wrong toggle from the solution that the
run rejects, with its reason: the traveler is caught (a tick and a sentinel) or stranded. Replaying any list of actions
gives a hash that is the same in every process and on every platform.

## Clarifications

### Session 2026-12-25 (specify; decisions recorded autonomously)

- Q1: What are the search entries and their values? → A: `TimeLockLabyrinthRun.domainSizes(level)`: per free gate in
  index order, per slot 0 ..< loop, one entry of 2 values (1 when the gate is open in that slot). A level has 1 … 6 free
  gates and a loop of 2 … 8, so 2 … 48 entries. A full entry vector is the run's value vector itself, and
  `patterns(level, values:)` turns it into patterns with the locked gates at their stored patterns. The start entries
  are read from a board: entry (k, s) is the start's value of free gate k in slot s.
- Q2: What are the constraints, and how does a branch end? → A: The run's own numbering (R03-G20-01): constraint 0 the
  traveler cannot reach the exit and finish the hold by the horizon, 1 a contact on the fixed part of the run
  (`constraintCount` 2). `violated(prefix)` is `firstViolation(level, prefix:)` on every prefix, the root included. The
  run follows the traveler, undecided gates read closed, to the first tick t* at which it stands at route index i with
  an undecided gate on i + 1; a contact at a tick ≤ t* violates 1, else t* + (last − i) + hold > horizon violates 0;
  without such a tick (the traveler never reaches an undecided gate) the whole run is the same in every completion and
  its judgement holds (caught 1, stranded 0). So a dead end never cuts a solution, and on a full prefix the result is
  nil exactly when `physicalJudge` is `escaped`. The judgement is the physical one (`certifiedImpossible` plays no
  part), so the search proves or disproves the flag.
- Q3: Which cost does the witness minimise? → A: The **toggle count**: the number of entries that differ from the
  start. The search is the lifted `CheapestDialSearch.run` with sizes 2 and `wraps` false for every entry (a slot is a
  two-position switch, a line, not a ring); its cost rows give 0 for the start value and 1 for the other, so the cost
  equals the changed count. Ties go to the first entry vector in odometer order, exactly as `CheapestSolution` keeps
  them. The tests check the count against an independent breadth-first count and, on small unique levels,
  `PuzzleValidator`.
- Q4: In which order are the witness toggles listed? → A: Entry by entry in search order (`RingTurns.steps` with
  `wraps` false): free gate ascending, each slot ascending. A step of delta +1 opens a slot and −1 closes one; both
  become `LabyrinthToggle(gate: k, slot: s)`. The puzzle accepts every one. On `r03-g20-fx-small` this is g0 slot 3,
  g1 slot 0, g2 slot 2, the same three toggles as R03-G20-01's play witness, in the same order.
- Q5: What is the proof? → A: The shared `ProductRefutation` of the search over the entry domains (2 per entry). The
  checker's judgements come from the run's public rules only: "does this prefix violate constraint c" is
  `violates(level, prefix:, constraint: c)`; "is this full vector solved" is `patterns(level, values:)` existing and
  `physicalJudge` `escaped`. The certificate is kept up to 65,536 entries; past that the result keeps its verdict and
  counts, and `certificate: nil` says the proof was not kept.
- Q6: Which wrong toggle is the rejection case? → A: `PuzzleContrast.first(TimeLockLabyrinthPuzzle(level:), from:
  target, reason:)` with the reason the physical judgement of the toggled patterns when it is not `escaped`: the
  first toggle of the puzzle's fixed order (free gates ascending, slots ascending) whose patterns do not escape, with
  that judgement (`caught:<t>:<j>` or `stranded`). Opening or closing a slot the traveler never reads leaves the escape
  intact, so the first listed toggle is not always the contrast (counterexample 3); the result has no contrast (nil)
  when every toggle from the target still escapes.
- Q7: What are the results, the work and the budget? → A: Work is the search's nodes (the root and every single
  assignment). `undecided(work:)` when the search does not finish; `unsolvable(work:certificate:)` when it finishes
  with no solution; otherwise the kept patterns are judged again by `physicalJudge` and the result is
  `trivial(witness)` with 0 toggles or `solved(witness)`. The budget is 1 … 100,000,000 nodes, default 4,000,000. With
  48 entries a level can need up to 2⁴⁹ − 1 nodes, so the budget, not the level size, bounds the work. There is no
  `stranded` result: every board is reachable from every other by single toggles (argument above), asserted by the
  tests through the breadth-first reach of every small fixed level (2^entries boards each).
- Q8: Which start patterns does the solver accept? → A: Exactly the boards of the level, by a new public
  `TimeLockLabyrinthPuzzle.isBoard(_:)` (proposal): one list per gate, each exactly `loop` values of 0 or 1, and every
  locked gate's list equal to its stored pattern. The play's patterns and every pattern set the puzzle reaches from the
  start are boards. The budget is checked first (`.budget(n)`), then the board (`.start("board")`), both before any
  work. Verification always starts from the level's start patterns; a solve from another start serves queries only,
  such as hints.
- Q9: What are the public names and errors? → A: Mirroring R03-G19-02 (proposal; every name grepped across
  `Packages/` on 2026-12-25 with no match):
  - `TimeLockLabyrinthSolver.solve(_:start:budget:) throws(LabyrinthSolverError) -> LabyrinthSolverResult`, with
    `defaultBudget` 4,000,000, `maxBudget` 100,000,000 and `certificateLimit` 65,536;
  - `LabyrinthSolverError.budget(Int)` and `.start(String)`, reason code `r3-g20.solver`, budget checked first;
  - `LabyrinthSolverResult`: `solved(LabyrinthWitness)`, `trivial(LabyrinthWitness)`,
    `unsolvable(work:certificate:)`, `undecided(work:)`;
  - `LabyrinthWitness` (`target`, `moves`, `changedEntries`, `solutionCount`, `work`, `contrast`, `certificate`,
    `contradictsFlag`, plus the computed `moveCount` and `isUnique`) and `LabyrinthContrast(move:reason:)`, with
    `contrast` nil when there is none;
  - `TimeLockLabyrinthReplay`: `digest(_:actions:)`, `actions(for:in:)`, `verify(_:witness:)`,
    `verifyCertificate(_:_:)` and `pipelineParts(_:)`;
  - the lifts `BlockJudgementMemo`, `BinaryBlockSearch`, `BinaryBlockOutcome` and `BlockToggle` in
    VisualCoreSimulation (clarify Q13, C1, C2).
- Q10: How are witness toggles played, given the edit budget and the impossibility flag? → A:
  `TimeLockLabyrinthReplay.actions(for:in:)` turns toggle i (0-based) into `.toggle(gate: gateID(level, gate: k),
  slot: s, tick: i + 1)`, then `.commit(tick: n + 1)`. The play ends `solved` exactly when n ≤ the level budget and
  the level is not `certifiedImpossible`; past the budget the play refuses toggle n + 1 with `budgetExhausted`, and a
  `certifiedImpossible` level ends its commit `impossible`. `verify` returns false in both cases, while the puzzle check
  (`PuzzleReplay.replayed` reaching the target, `physicalJudge` escaped) still runs. `contradictsFlag` is true exactly
  for a solved or trivial result on a `certifiedImpossible` level.
- Q11: How is the replay digest formed, which actions are pinned, and what does the probe print? → A:
  `PuzzleReplay.digest(from: TimeLockLabyrinthPlay(level:), actions:, apply:, fingerprint:)`, each action applied with
  its result ignored and the play's `fingerprint` hashed before the first action and after each one (SHA-256
  lowercase hex). The pinned list is the 21 actions of §Model predictions on `r03-g20-fx-small` (7 of the 8 refusal
  reasons; fx-small locks no gate). `lockedGate` is shown by a separate check on `r03-g20-locked`: toggle g1 slot 0 at
  tick 0 is refused with cue `lockGate` and the fingerprint is unchanged. A non-failing probe test prints `PROBE
  replay-digest <hex>` and `PROBE replay-digest-action5-slot2 <hex>` on every run; the pins follow the RECORD rule.
- Q12: What exactly is memoized, and why is that sound? → A: Two facts of the committed rules.
  - The run is periodic in time apart from the traveler: a gate's state at tick t is its slot t mod loop
    (`RingTurns.wrapped`), and a sentinel's offset under `ShuttleStep.stepped()` walks 2A steps to one end and 2A back,
    period 4A. So every body but the traveler repeats with P = lcm(loop, 4A₀, …), and the traveler's next step depends
    only on its route index and t mod loop. On the fixed levels P is 8 (fx-small, cx-swap, trio, wide), 4 (cx-hold,
    pair, tight), 12 (solo, locked) and 24 (cx-after); over the loader's ranges at most lcm(7, 16, 12) = 336.
  - Hence the search variables are the loop slots (one decision per residue class t mod loop, covering every tick
    of the horizon), and `firstViolation` decides a free gate only once its whole loop is in the prefix, so the
    judgement of a prefix of length m equals that of its first c · loop entries (c = m / loop, rounded down). The memo
    keeps one judgement per whole-gate depth c = 0 … F − 1; a full vector (c = F) is judged once and not kept.
  - **Rejected:** a per-tick time-expanded memo keyed by (route index, t mod P): P can exceed the horizon (cx-after:
    P 24, horizon 10), so a run of at most 120 ticks rarely revisits a key, and a revisit means the traveler has waited
    a whole loop before a gate closed in every slot (which the run already judges `stranded`) or stands on the exit;
    it would also be a second run beside `firstViolation` (a duplicate under §Rejection as a duplicate).
- Q13: Does any shared VisualCore piece change, and what is lifted? → A: Two lifts (proposals; scope, closure form
  and migration settled by clarify C1 … C3), nothing else changes.
  - `BlockJudgementMemo` (game-free): `init(blockSize:blocks:)`, `mutating func judge(_ prefix: [Int], using judge:
    ([Int]) -> Int?) -> Int?`, `runs` and `keptCount`; one (key, judgement) pair per whole-block depth
    0 … blocks − 1, the judge called on a miss or a full vector and passed per call, never stored (clarify C2).
  - `BinaryBlockSearch.run(blockSize:blocks:start:budget:keepLimit:violated:) throws(ProductSearchError) ->
    BinaryBlockOutcome?` (game-free): blocks · blockSize entries of size 2, `wraps` all false, the shared
    `CheapestDialSearch.run` over the caller's `violated`, and the kept vector's steps as `BlockToggle(block:slot:
    opens:)`; `BinaryBlockOutcome` carries the `CheapestDialOutcome` unchanged (`dial`) and `toggles` (clarify C1).
  - Pendulum Timeglass moves onto both in this gate: `TimeglassJudgementMemo` keeps its name, initializer, `judge`,
    `runs` and `keptCount` as a thin wrapper over the shared memo, and `searched` calls `BinaryBlockSearch.run`; its
    tests and every R03-G19-02 pin (timeline runs fx-small 721, locked 41, quad 7,841) stay unchanged (clarify C3).
  - `CheapestDialSearch.run`, `ProductSearch`, `RefutationChecker`, `PuzzleContrast`, `PuzzleReplay`,
    `FingerprintChain`, `PuzzleValidator` and `LevelWitness` are used unchanged.
  - **Rejected:** a third copy of the memo or the glue inside the solver (rule 13); a "judge by blocks" parameter on
    `ProductSearch` or `CheapestDialSearch` (it would change two widely used signatures for a step that composes);
    lifting the whole toggle solver (clarify C1: board, start read, decoding, judgement, contrast and result types
    are game types).
- Q14: Which categories of the prompt do not apply? → A: Camera and gesture timing, geometry, shading, persistence,
  the level catalog, renderer fallback paths and D3 resource caps belong to R03-G20-03 … 10 and the device campaign;
  this feature is pure CPU logic with no stored state. Its only resource bounds are the work budget and the certificate
  limit. The 120-tick snapshot of the source needs no snapshot here: a run is recomputed from the level and the
  patterns in at most 120 ticks (R03-G20-01).

### Session 2026-12-25

Clarify; five decisions recorded autonomously under the owner's standing delegation, numbered C1 … C5 in the order
below. Read first (read-only, at commit `dfdebfba9`): `PendulumTimeglassSolver.searched(_:start:budget:)` and the
internal `TimeglassJudgementMemo` (`PendulumTimeglass/Core/PendulumTimeglassSolver.swift`), its memo test
`memoJudgesLikeTheRunAndKeepsAtMostOnePerDepth` (builds `TimeglassJudgementMemo(level:)`, calls `judge(_:)`, reads
`runs` and `keptCount`) and the run-count pins `[721, 41, 7_841]`; `CheapestDialSearch.run(sizes:start:wraps:budget:
keepLimit:violated:) throws(ProductSearchError) -> CheapestDialOutcome?` and `ProductSearch.run`'s refusal order
(domain, variables, budget, keep limit); `TimeLockLabyrinthRun.domainSizes`, `patterns(_:values:)` and
`firstViolation`; `LabyrinthToggle(gate:slot:)`; `docs/api/visualcore-public-api.txt` (one line per public
declaration of the VisualCore packages; the experience packages are outside it); the R03-G11-02 lift's run-checks
(`host-search`, `sim-27`, `sim-26`, `documented-api-sim`, `garden-unchanged`). The model values were recomputed with
the g2002 model on 2026-12-25 (§Model predictions, `lift.py`).

- Q: How much of Pendulum Timeglass's solver is lifted: the whole-loop memo only, or also the binary-toggle solve
  glue that this solver would repeat? → A: Both the memo (`BlockJudgementMemo`) and the glue, lifted as
  `BinaryBlockSearch.run(blockSize:blocks:start:budget:keepLimit:violated:) throws(ProductSearchError) ->
  BinaryBlockOutcome?` with `BinaryBlockOutcome` (`dial`: the `CheapestDialOutcome` unchanged; `toggles:
  [BlockToggle]?`) and `BlockToggle` (`block`, `slot`, `opens`); nothing beyond the lines the two games share
  verbatim. Compared line by line with `PendulumTimeglassSolver.searched`, the identical part is: the entries
  (blocks · blockSize of size 2, `wraps` all false), the length guard, the start values being 0 or 1, the call of
  `CheapestDialSearch.run` with the caller's `violated`, the nil (malformed) branch and the mapping of each step
  (index e, delta ±1) to block e / blockSize, slot e % blockSize, with its ±1 guard. It is game-free and tested in
  VisualCoreSimulationTests with a synthetic judge (whole blocks only: 0 when a decided block is all 0, 1 when two
  neighbouring decided blocks are equal); 3 blocks of 3 from `000|111|010`: 701 nodes, 252 solutions, 351
  certificate entries (dead ends 0: 50, 1: 49), best `001|111|010`, one toggle block 0 slot 2 opening; from
  `100|010|001` no toggle (cost 0); budget 700 unfinished at work 700; 0 blocks from `[]`: work 1, one solution; a
  start of 8 entries or with a value 2 gives nil before the judge is called; 13 blocks of 5 throw `variables(65)`,
  budget 0 throws `budget(0)` (the shared refusal order). What stays in each game: the board rule, reading the start
  values from a board (PT: a pendulum listed in a slot's holds; here: gate k's value in slot s), the block → gate or
  pendulum id (`freeGates[block]`), the decoding of the best vector, the physical re-judgement, the contrast, the
  result and witness types, and the mapping of the shared refusals onto the game's error (budget → `.budget`, any
  other → `undecided(work: 0)`); rejected: the memo only (about 30 lines of glue would be the second copy of the same
  steps, which rule 13 and the owner's ruling of 2026-12-03 forbid); the whole toggle solver as a generic (the
  board, start read, decoding, judgement, contrast and result types differ, so it would need a protocol of six game
  requirements and generic witness types that nothing else needs); the memo folded into the glue (the glue then
  could not serve a judge whose prefixes are not decided by whole blocks, and Pendulum Timeglass's memo test would
  lose the type it observes).
- Q: Does `BlockJudgementMemo` take the judge closure on every call, or store it? → A: Per call: `mutating func
  judge(_ prefix: [Int], using judge: ([Int]) -> Int?) -> Int?`, a non-escaping closure like `CheapestDialSearch`'s
  `violated`. The memo is then a plain value of integers (`blockSize`, `blocks`, kept keys and judgements, `runs`),
  `Sendable` and `Equatable` without a closure inside; it is deterministic for a deterministic judge; the caller
  must pass the same judge on every call of one memo (documented precondition; the tests use one closure per
  memo). Pendulum Timeglass's wrapper stores its level as now and forwards `judge(_ prefix:)` as
  `memo.judge(prefix, using: { PendulumTimeglassRun.firstViolation(level, prefix: $0) })`, so its call sites and its
  test keep their form; this solver writes `memo.judge(prefix, using: { TimeLockLabyrinthRun.firstViolation(level,
  prefix: $0) })` inside its `violated`; rejected: a stored closure (it must be `@escaping @Sendable` for the struct
  to stay `Sendable`, captures the level, makes the memo non-`Equatable` and duplicates what the wrapper already
  stores); a generic judge protocol (a second type per game for one call).
- Q: Does migrating Pendulum Timeglass onto both lifts belong in this gate? → A: Yes, as rule 13 asks: no reason
  makes it risky. `TimeglassJudgementMemo` becomes a thin internal wrapper over `BlockJudgementMemo` (same name,
  `init(level:)`, `judge(_:)`, `runs`, `keptCount`) and `searched` calls `BinaryBlockSearch.run` with
  `{ memo.judge($0) }`; Pendulum Timeglass's public API, its tests (byte-identical) and every R03-G19-02 pin stay as
  they are: the g2002 model, running the lifts on the committed R03-G19-01 constraint form, gives timeline runs
  fx-small 721, locked 41, quad 7,841 and work 1,351, 71, 14,701 with the g1902 search's solution counts and
  certificates. Consequences recorded for plan and tasks: the edit keeps lines 1 … 178 of
  `PendulumTimeglassSolver.swift` at their line numbers (R03-G19-03's tasks cite the budget and board guards at
  :176 and :178; header text is rewritten in place with the same line count) and is made only while no R03-G19-03
  chain compiles the tree; `docs/api/visualcore-public-api.txt` gains exactly the declaration lines of
  `BlockJudgementMemo`, `BinaryBlockSearch`, `BinaryBlockOutcome` and `BlockToggle` (and their members) in the same
  commit as the source; two new test files run in VisualCoreSimulationTests; the run-checks add `host-vc` (`swift
  test --package-path Packages/VisualCore --filter` the two test classes), `vc-27` and `vc-26`
  (`scripts/xcodebuild_package.py` on `VisualCore-Package`, `--only-testing VisualCoreSimulationTests`, iOS 27.2 and
  26.5), `documented-api-sim` and `timeglass-unchanged` (`swift test --package-path Packages/ExperiencesRound03
  --filter PendulumTimeglass`), beside the already planned `reference-1` and `reference-2`; rejected: a later gate
  for the migration (two copies of memo and glue would coexist, which rule 13 forbids, and that gate would rerun the
  same checks); copying now and converging later (the same duplicate in between).
- Q: Are the proposed budget-edge level `r03-g20-fx-b2` and a default-budget probe of `r03-g20-wide` kept? → A:
  `r03-g20-fx-b2` stays, as a data-only test literal (fx-small's data with budget 2, never a curriculum level): it
  costs one more 6,151-node search, as fx-small, and is the only fixture where the true minimum (3 toggles) exceeds
  the budget, so `verify` is false and the play refuses the third toggle with `budgetExhausted`. There is no
  default-budget run of `r03-g20-wide` in any test or probe: its 4,000,000 nodes and 2,007,830 timeline runs stay a
  model-only figure. The tests search `r03-g20-wide` at 100,000 nodes (50,183 timeline runs, `undecided(work:
  100,000)`), and the probe prints that search's time (`PROBE wide-100k-ms <n>`); the default-budget cost is bounded
  by arithmetic in the record (40 times that time) instead of being measured. The default parameter itself is
  asserted cheaply: `defaultBudget` is 4,000,000, and fx-small solved without a budget equals fx-small solved with
  budget 4,000,000 (work 6,151); rejected: the default-budget wide run as a test or probe (40 times the 100,000-node
  work, against the short-tests rule, and it proves nothing that the boundaries 6,150 / 6,151 and wide at 100,000 do
  not); a cheaper new budget-edge level (new data and values where fx-b2 reuses fx-small's already pinned search);
  dropping fx-b2 (the "witness longer than the budget" edge would have no fixture).
- Q: How are success criteria that name oracles and runtimes stated? → A: As measurable outcomes (a count or a
  share of named levels, a digest identical across a number of runtimes, a number of refusals), each followed by
  **Evidence:** naming the oracle or runtime that proves it (the independent model and its prediction digest, the
  plain enumeration, the breadth-first count, `PuzzleValidator`, the shared certificate checker, the host and the iOS
  27.2 and 26.5 simulators, the run-checks of §Exit gates). The criteria themselves name no type or runtime; the lifts
  get their own criterion (SC-R03G2002-009); rejected: oracle names inside the outcome (the criterion would read as
  an implementation step and break the checklist's technology-agnostic item); dropping the oracles (the evidence
  each criterion needs would no longer be named).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every solvable level has a minimal, checkable witness (Priority: P1)

The engineer asks the solver for a level's witness. Within a work budget, the solver searches the gate slots and
returns the target patterns, the toggle list of minimal length from the start, and the number of escaping pattern
sets. A checker replays the toggles through the play, commits, and confirms `solved` without using the solver.

**Why this priority**: the curriculum (R03-G20-03) and the hints (R03-G20-07) need a proven solution for every level.

**Independent Test**: on every R03-G20-01 fixed level but `r03-g20-wide` and on the 20 seeded levels, every witness
within the level budget replays to `solved`, and its toggle count and solution count equal an independent enumeration
of every pattern set judged with the public judgement only and an independent breadth-first count.

**Acceptance Scenarios**:

1. **Given** `r03-g20-fx-small` (4,096 pattern sets, budget 6, start `stranded`), **When** the solver runs, **Then**
   the result is `solved` with target `0001|1000|0010` (`escaped:15`), the toggles g0 slot 3, g1 slot 0, g2 slot 2,
   4 solutions, work 6,151, and the toggles, played and committed, end in `solved`.
2. **Given** `r03-g20-locked` (g1 locked at `011`; 4 solutions), **When** the solver runs, **Then** it returns
   `solved` with 2 toggles (g0 slot 2, g2 slot 1; target `001|011|010`, `escaped:9`), the locked gate untouched.
3. **Given** a level with no escaping pattern set (`r03-g20-cx-swap`, `r03-g20-cx-hold`), **Then** the solver returns
   `unsolvable` with the work spent and a certificate, never a wrong witness.

### User Story 2 - The search is bounded, prunes soundly and fails closed (Priority: P1)

The search never runs unbounded. Its work budget is counted in visited search nodes. A prefix whose decided gates
already fail ends its branch; every full pattern set that is visited is judged exactly. A search that would exceed the
budget returns `undecided` with the work spent; it is never reported as solvable or unsolvable on partial evidence.

**Why this priority**: an unbounded or unsound search could ship an unsolvable level, hide a solution or hang the
compiler.

**Independent Test**: budget cases on the fixed levels; refusals of invalid input.

**Acceptance Scenarios**:

1. **Given** `r03-g20-fx-small` and budget 6,150, **When** it is solved, **Then** the result is
   `undecided(work: 6,150)`; with budget 6,151 it is `solved` with work 6,151; with budget 1 `undecided(work: 1)`.
2. **Given** `r03-g20-trio` and budget 90, **Then** `undecided(work: 90)`; with 91 `solved` (2 toggles, 16
   solutions). `r03-g20-cx-hold` is `undecided` at 6 and `unsolvable` at 7; `r03-g20-cx-swap` is `unsolvable` at
   budget 1 (its root is a dead end).
3. **Given** `r03-g20-wide` (48 entries, 2⁴⁸ pattern sets) and budget 100,000, **Then** `undecided(work: 100,000)`.
4. **Given** budget 0, budget 100,000,001 or a start that is not a board, **When** the solver is called, **Then** it
   throws `LabyrinthSolverError` with reason code `r3-g20.solver` before any work (budget checked first).

### User Story 3 - Uniqueness and impossibility are proven, not asserted (Priority: P1)

Every decided level within the certificate limit gets a refutation certificate in its result. The shared checker
re-verifies it from the level alone and confirms the solution count: 1 for a unique level, 0 for an unsolvable one.

**Why this priority**: a claimed unique or impossible level that is not is a defect a player can meet.

**Independent Test**: the checker accepts every certificate of the small levels and refuses tampered ones.

**Acceptance Scenarios**:

1. **Given** `r03-g20-cx-swap` and `r03-g20-cx-hold` (both `certifiedImpossible`), **When** they are solved,
   **Then** each is `unsolvable` and its certificate (1 and 4 entries) proves count 0, so both flags are honest.
2. **Given** `r03-g20-trio` (16 escaping pattern sets), **When** its certificate (46 entries) is checked, **Then** it
   proves 16; fx-small's (3,076 entries) proves 4.
3. **Given** fx-small's certificate with entry 5 removed, the full-vector dead end at entry 3 relabelled a solution,
   solution entry 41 relabelled a dead end of constraint 1, or dead end 0 relabelled constraint 1, **Then** the checker
   refuses it (`gap(entry: 5)`, `notSolved(entry: 3)`, `notViolated(entry: 41)`, `notViolated(entry: 0)`).

### User Story 4 - Each level carries a rejection case (Priority: P1)

For a solvable level the solver returns one contrasting toggle from the witness target. The run judges it as not
escaping and the solver gives the reason a commit would report, so that tests and hints can show "this nearly lets the
light through, but…".

**Why this priority**: the feature contract asks for rejection cases next to every witness.

**Independent Test**: for each solvable fixture with witness toggles + 1 ≤ budget that is not `certifiedImpossible`,
play the witness, then the contrast, then commit: the outcome is exactly the failed commit with the reported reason.
On every other fixture the reason equals the physical judgement of the contrast patterns.

**Acceptance Scenarios**:

1. **Given** fx-small's witness, **When** the contrast is read, **Then** it is g0 slot 0 with `caught:6:0`, and the
   play's commit after witness and contrast is `failedCommit:caught:6:0`.
2. **Given** `r03-g20-solo` (counterexample 3), **Then** the contrast skips g0 slot 0 (target `001` becomes `101`,
   still `escaped:5`) and is g0 slot 1 with `caught:3:0`; `r03-g20-pair`'s contrast is g0 slot 1 with `stranded`.
3. **Given** `r03-g20-sf-12` solved from the start `111`, **Then** the result is `trivial` with no contrast (nil):
   every toggle still escapes.

### User Story 5 - Replays hash identically across launches and platforms (Priority: P2)

Any action list replayed on a level gives a replay digest: the shared fingerprint chain over the play state before the
first action and after each action, through `PuzzleReplay`. The digest is the same in every process launch and on
every platform, and a changed action changes it.

**Why this priority**: replays back the curriculum's witness files and the regression suites; P2 because the kernel's
fingerprints are already pinned.

**Independent Test**: a pinned digest of a fixed 21-action list on `r03-g20-fx-small`.

**Acceptance Scenarios**:

1. **Given** the 21-action list of §Model predictions, **When** it is replayed, **Then** each action's acceptance or
   refusal, patterns, edits and outcome equal the list and the digest equals the pinned value on host, iOS 27.2 and
   iOS 26.5; action 5 with slot 2 instead of 3 changes it.

### Edge Cases

- **The start already escapes:** R03-G20-01 refuses such a level at load (`r3-g20.startSolved`), so `trivial` arises
  only when the solver is given another start (a hint query from an escaping board). The result then has 0 toggles and
  a contrast when one exists (`r03-g20-solo` from `101`: contrast g0 slot 1, `caught:3:0`; `r03-g20-sf-12` from `111`:
  none).
- **Ties:** every entry costs 0 or 1, so the toggle count is the changed count and ties go to the first vector in
  odometer order (`r03-g20-pair`: 5 solutions, the kept one g0 slot 1, g1 slot 0, 2 toggles).
- **Pruning never cuts a solution:** a gate whose loop is only partly in the prefix is not judged, whatever the start
  run shows (counterexample 1).
- **A traveler held before a decided closed gate:** when every slot of a decided gate is closed, the traveler never
  reaches the undecided gates behind it, so the whole run (stranded or caught) is judged at that prefix (fx-small entry
  1 of the certificate: g0 `0001`, g1 `0000`, constraint 0).
- **A locked gate:** it is decided at the root with its stored pattern, never toggled, and a start that changes it is
  not a board.
- **A flagged but solvable level:** the loader does not check `certifiedImpossible`; the solver searches anyway and
  returns the witness with `contradictsFlag` true (counterexample 2).
- **A witness longer than the level budget:** the solver reports the true minimum; the play refuses the toggle after
  the budget with `budgetExhausted`, so the witness checker returns false and R03-G20-03 must give such a level a larger
  budget or refuse it. `r03-g20-fx-b2` (a data-only test literal, never a curriculum level: fx-small's data with
  budget 2; clarify C4) is such a level: its witness has 3 toggles and the play refuses the third. `r03-g20-tight`
  (budget 1) is the opposite boundary: its 1-toggle witness fits and its contrast is not playable after it.
- **A huge level:** `r03-g20-wide` (6 free gates, loop 8, horizon 120; 48 entries) is `undecided` at the test budget
  of 100,000 nodes (50,183 timeline runs), the only budget at which a test or probe searches it; at the default budget
  it is `undecided` too, a model-only figure (§Model predictions, clarify C4).
- **Work budget limits:** a budget of 0 or below, or above 100,000,000, is refused.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G2002-001**: The solver MUST search the entries of `domainSizes` depth first in entry order with values in
  ascending order (odometer order), through the shared `BinaryBlockSearch.run` (and so `CheapestDialSearch.run` and
  `ProductSearch`) with the loop as block size and the free gates as blocks, so sizes 2 and `wraps` false for every
  entry (clarify C1).
- **FR-R03G2002-002**: The search MUST be exact and sound: it ends a branch only where `firstViolation` of the prefix
  reports a decided failure, judges every full entry vector it reaches, and counts every escaping pattern set. It MAY
  reuse a judgement only within one whole-gate depth through the shared `BlockJudgementMemo`, keeping at most one per
  depth 0 … F − 1, with the run's `firstViolation` passed on every call (clarify Q12, C2).
- **FR-R03G2002-003**: The witness MUST minimise the toggle count from the start (the number of slot values that
  differ), with ties broken by the first entry vector in odometer order.
- **FR-R03G2002-004**: The witness MUST list its toggles as puzzle moves in entry order (free gate ascending, slot
  ascending), each shared block toggle (block b, slot s) becoming `LabyrinthToggle(gate: freeGates[b], slot: s)`, and
  every toggle MUST be accepted by `TimeLockLabyrinthPuzzle.apply`, ending at the target.
- **FR-R03G2002-005**: The solver MUST be bounded by a work budget counted in visited search nodes (the root and every
  single assignment), and MUST return `undecided(work:)` with the work spent when the budget runs out first.
- **FR-R03G2002-006**: Results MUST be `solved(witness)`, `trivial(witness)`, `unsolvable(work:certificate:)` or
  `undecided(work:)`; the witness carries the target, toggles, changed entries, solution count, work, contrast,
  certificate and `contradictsFlag`, and the target is judged again by `physicalJudge` before it is returned.
- **FR-R03G2002-007**: The puzzle MUST expose the board rule of clarify Q8 (`TimeLockLabyrinthPuzzle.isBoard`): one
  list per gate, each exactly `loop` values of 0 or 1, every locked gate's list its stored pattern; the solver MUST
  refuse a start that is not a board before any work, after the budget check.
- **FR-R03G2002-008**: For a solved or trivial witness the solver MUST report the contrast through the shared
  `PuzzleContrast` (the first toggle whose patterns do not escape, with its physical judgement), or nil when every
  toggle still escapes.
- **FR-R03G2002-009**: A witness checker MUST re-verify a witness from the level's start patterns using only the
  public rules: the puzzle accepts every toggle, the target is reached and `physicalJudge` is `escaped`; and the play
  over the witness actions plus a commit ends `solved` exactly when the toggles fit the level budget and the level is
  not `certifiedImpossible`.
- **FR-R03G2002-010**: A replay digest MUST hash the play's fingerprint before the first action and after each action
  through the shared `PuzzleReplay` and `FingerprintChain`, refused actions included (their state is unchanged), so a
  list of n actions chains n + 1 fingerprints; a non-failing probe MUST print `PROBE replay-digest <hex>`,
  `PROBE replay-digest-action5-slot2 <hex>` and `PROBE wide-100k-ms <n>` (clarify Q11, C4).
- **FR-R03G2002-011**: Every input MUST be validated before any work: a work budget outside 1 … 100,000,000 or a start
  that is not a board is refused with a typed `ReasonCodedError` (reason code `r3-g20.solver`).
- **FR-R03G2002-012**: The witness MUST convert to the R03-F07 shape (solution moves, shortest, explored), and
  `PuzzleValidator.certify` MUST agree with it on the small unique levels of SC-R03G2002-007 (valid, shortest equal to
  the toggle count, one solved state).
- **FR-R03G2002-013**: VisualCoreSimulation MUST provide the two game-free lifts of clarify C1 and C2: the
  `BlockJudgementMemo` (one kept judgement per whole-block depth, the judge passed per call, equal to the judge on
  every prefix whose judgement depends only on its whole blocks) and `BinaryBlockSearch.run` (nil before any work
  for malformed blocks or start, the shared search's refusals unchanged, the kept vector's toggles by block and
  slot). Neither MAY trap on any integer input: out-of-range sizes degrade as §Input schema states. Pendulum
  Timeglass MUST use both, with its results, work, certificates, timeline runs and tests unchanged (clarify C3).

### Input schema (proposal)

| Field | Type | Rule |
|---|---|---|
| `level` | `TimeLockLabyrinthLevel` | any valid level (R03-G20-01) |
| `start` | `LabyrinthPatterns` | a board of the level (FR-R03G2002-007); default the level's start patterns |
| `budget` | integer | work budget in nodes, 1 … 100,000,000; default 4,000,000 |
| `actions` (replay) | `[TimeLockLabyrinthAction]` | any list; refused actions are recorded as unchanged states |
| `witness` (checker) | `LabyrinthWitness` | checked against the level's start patterns only |
| `certificate` (checker) | `ProductRefutation` | checked against the level alone; domain size 2 per entry of `domainSizes` |
| `blockSize`, `blocks` (memo, block search) | integers | the loop and the free-gate count; any value is accepted and degrades, never traps: memo — `blockSize` < 1 keeps nothing and judges every call, `blocks` < 0 counts as 0, depths ≥ min(blocks, 64) are not kept; block search — `blockSize` < 1, `blocks` < 0 or an overflowing blocks · blockSize gives nil before any work |
| `start` (block search) | `[Int]` | blocks · blockSize values, each 0 or 1; otherwise nil before any work, the judge never called |
| `judge` (memo) | `([Int]) -> Int?` | passed on every call, the same for one memo; never stored (clarify C2) |

### Nonfunctional guardrails

- Integers only; no random source, no wall clock, no floating point; the solver is a pure function of level, start and
  budget, and the same inputs give the same result and the same certificate on every platform.
- Every public and internal declaration carries `///` documentation with its cost; the VisualCore API baseline gains
  only the declaration lines of `BlockJudgementMemo`, `BinaryBlockSearch`, `BinaryBlockOutcome` and `BlockToggle`:
  17 distinct lines added and none removed (§Lessons, API baseline).
- Memory: one prefix of at most 48 entries, at most six kept judgements with keys of at most 40 entries, the kept
  solution and at most 65,536 certificate entries; no state set is stored. By arithmetic (a dead end of at most 48
  `Int`, about 450 bytes with overhead) the certificate stays under about 30 MB in the worst case; the largest
  certificate of the tests is fx-small's 3,076 entries. Measured on the host only; device memory waits for the device
  campaign after ImplementationLock-100.
- Privacy, money and provenance: no network, no stored data, no analytics, advertising or tracking code and no SDK;
  the entitlement stays the shared premium purchase (UA-F08) and no level is unlocked or gated here; original code
  over textbook depth-first enumeration with refutation, no third-party source or asset.
- Every test class runs in under 30 seconds locally (measured as a probe, not asserted); `r03-g20-wide` is searched in
  the tests and the probe only with a budget of 100,000; no test or probe runs a default-budget search of it (clarify
  C4).

### Key Entities

- **Witness**: the target patterns, the toggles, the changed entries, the solution count, the work, the contrast, the
  certificate and the flag contradiction.
- **Contrast**: one puzzle toggle from the target and the judgement it earns (`caught` or `stranded`).
- **Certificate**: the shared refutation over the slot domains (2 per free gate per slot); its checker judges dead
  ends by `violates` and solutions by `physicalJudge`.
- **Judgement memo**: the shared `BlockJudgementMemo`, at most one kept judgement per whole-gate depth 0 … F − 1.
- **Binary block search**: the shared step that searches blocks of two-position slots from a start and returns the
  kept vector's toggles by block and slot; used by this solver and by Pendulum Timeglass's. Its outcome carries the
  shared search's outcome unchanged and is therefore not `Equatable` (`CheapestDialOutcome` is not: its steps are
  tuples); tests compare its fields.
- **Replay digest**: the fingerprint chain over a play.

## Success Criteria *(mandatory)*

Each criterion is a measurable outcome; **Evidence** names the oracle or runtime that proves it (clarify C5).

- **SC-R03G2002-001**: On 31 of 31 decidable test levels (every R03-G20-01 fixed level but `r03-g20-wide`, the two
  data-only levels and the 20 seeded levels, each at most 4,096 pattern sets) the verdict, toggle count, solution
  count, work and certificate size equal the predicted values, and the toggle count equals the fewest toggles of an
  exhaustive reach from the start. **Evidence:** the independent model (§Model predictions and its prediction
  digest); a breadth-first count in the tests (`host-core`).
- **SC-R03G2002-002**: On 31 of 31 of those levels the solution count equals the number of escaping pattern sets.
  **Evidence:** a plain enumeration of every pattern set with the physical judgement, in the tests and in the model.
- **SC-R03G2002-003**: The work budget is honoured at 11 of 11 boundaries (fx-small 1, 6,150 and 6,151; trio 90 and
  91; locked 42 and 43; cx-hold 6 and 7; cx-swap 1; wide 100,000) with the reported work equal to the counted nodes;
  7 of 7 invalid requests are refused before any work, the budget first (budgets 0 and 100,000,001; 5 non-board
  starts: fx-small with 2 gate lists, with a 3-slot list, with a value 2, with a value −1, `r03-g20-locked` with g1
  `111`); `000|011|000` on `r03-g20-locked` is accepted as a board; a solve without a budget equals one with
  4,000,000 on fx-small (work 6,151). **Evidence:** the solver tests (`host-core`); the model.
- **SC-R03G2002-004**: 100% of the certificates of those levels are accepted and prove the predicted count; 6 of 6
  corrupted certificates are refused with the stated reason (the 4 tampered certificates of User Story 3; a solution
  entry that is not a full vector, `.size`; domain sizes that differ from the level's, `.size`). **Evidence:** the
  shared certificate checker judging with the run's public rules only; the model's checker.
- **SC-R03G2002-005**: 100% of the reported contrasts carry the reason the physical run gives their patterns; on 6 of
  6 eligible fixtures (fx-small, cx-after, solo, pair, locked, trio) a commit after the witness and the contrast
  reports exactly that reason; `r03-g20-sf-12` from `111` has no contrast. **Evidence:** the play in the tests; the
  model.
- **SC-R03G2002-006**: The replay digest of the fixed 21-action list is identical on 3 of 3 runtimes and equals the
  pinned value, written in only after two agreeing exit-0 host runs (RECORD rule); 1 changed action changes it; the
  probe prints both digests; the locked-gate refusal on `r03-g20-locked` (toggle g1 slot 0 at tick 0, `lockedGate`,
  cue `lockGate`) leaves the fingerprint unchanged. **Evidence:** the host (`host-core`), the iOS 27.2 simulator
  (`core-27`) and the iOS 26.5 simulator (`core-26`).
- **SC-R03G2002-007**: On 5 of 5 small unique levels whose witness fits the budget and that are not flagged
  (`r03-g20-cx-after`, `r03-g20-sf-17`, `r03-g20-sf-18`, `r03-g20-sf-19`, `r03-g20-sf-20`) an independent exhaustive
  check agrees with the solver: valid, shortest equal to the toggle count, one solved state. **Evidence:**
  `PuzzleValidator.certify` (uniqueness `.goal`, `maxLength` the level budget).
- **SC-R03G2002-008**: 3 of 3 counterexamples are reported exactly as written, and 20 of 20 R03-G20-01 pins (ten
  level fingerprints, two readout hashes, three judgement digests, the play-script chain, the fx-small search work and
  dead ends and the two validator explored counts) are unchanged. **Evidence:** the counterexample tests and the 20 pins
  that 11 `checkPin` call sites of `TimeLockLabyrinthCoreTests` evaluate (ten in one loop; `host-core`).
- **SC-R03G2002-009**: The two shared steps reproduce 100% of the predicted synthetic values of clarify C1 (from
  `000|111|010`: 701 nodes, 401 judge runs against 701 without the memo, 252 solutions, 351 certificate entries, 1
  toggle; budget 700 unfinished; 0 blocks; 2 malformed starts nil; 2 refusals) and keep at most one judgement per
  block depth at every node; with the memo this solver's result, work and certificate equal those of the plain
  judgement at every node on fx-small, locked and trio, with timeline runs 3,281, 25 and 49; Pendulum Timeglass,
  migrated, keeps 100% of its pins (timeline runs 721, 41 and 7,841; every R03-G19-02 pin) with its tests unchanged;
  the API baseline gains only the lifted declarations (17 distinct lines). **Evidence:** `host-vc`, `vc-27`, `vc-26`,
  `timeglass-unchanged`, `timeglass-diff`, `timeglass-lines`, `api` and `documented-api-sim`; the model's `lift.py`.

## Model predictions

An independent Python model was built on 2026-12-25 in `.autonomy/private/lead-scripts/g2002` on top of the committed
R03-G20-01 model (`g2001`). Before use it was checked against the Swift tests: it reproduces all 20 pins of
`TimeLockLabyrinthCoreTests` (the ten level fingerprints read from the test file, both readout hashes, the three
judgement digests, the 80-action play-script chain `844b818c…`, the fx-small search's work 6,151 and dead ends
`0:19,1:3053`, and the validator's explored counts 299 and 2,510). Its constraint form transcribes the committed
`violations` (not the g2001 replica, which gave 7,111) and agrees with a plain enumeration on every full vector and is
sound on every prefix of the nine small fixed levels. The solver model transcribes `ProductSearch.run` (the budget
checked, the work counted and the prefix judged on every node, the root included), `CheapestSolution`'s keep rule,
the whole-gate memo, the contrast order and `RefutationChecker.verify` (size pass, tiling, judgements); its counts
agree with a plain enumeration and with a breadth-first walk on all 31 small levels, and its certificates prove their
counts. Toggles are written `g<k> s<slot>`; dead ends by constraint (0 late or stranded, 1 contact); patterns as
lines. The lifts of clarify C1 … C3 are modelled game-free in `blocklift.py` and checked by `lift.py` (below).
Prediction digest of the whole model output (`python3 run_all.py`):
`4a3e66fd81eb47e2adf693348639ebe11789e6698d659413752af14afad378a9`.

| Level | Verdict | Toggles / budget | Solutions | Work | Timeline runs | Certificate entries (dead ends) | Target (judgement) | Witness toggles | Contrast |
|---|---|---|---|---|---|---|---|---|---|
| `r03-g20-fx-small` | solved | 3 / 6 | 4 | 6,151 | 3,281 | 3,076 (0: 19, 1: 3,053) | `0001\|1000\|0010` (`escaped:15`) | g0 s3, g1 s0, g2 s2 | g0 s0, `caught:6:0` |
| `r03-g20-cx-swap` | unsolvable | — / 4 | 0 | 1 | 1 | 1 (1: 1, the root) | — | — | — |
| `r03-g20-cx-hold` | unsolvable | — / 4 | 0 | 7 | 5 | 4 (0: 1, 1: 3) | — | — | — |
| `r03-g20-cx-after` | solved | 1 / 4 | 1 | 15 | 9 | 8 (0: 1, 1: 6) | `001` (`escaped:7`) | g0 s2 | g0 s0, `caught:6:0` |
| `r03-g20-solo` | solved | 1 / 3 | 3 | 15 | 9 | 8 (0: 1, 1: 4) | `001` (`escaped:5`) | g0 s2 | g0 s1, `caught:3:0` |
| `r03-g20-pair` | solved | 2 / 4 | 5 | 25 | 17 | 13 (0: 4, 1: 4) | `01\|10` (`escaped:9`) | g0 s1, g1 s0 | g0 s1, `stranded` |
| `r03-g20-locked` | solved | 2 / 5 | 4 | 43 | 25 | 22 (0: 3, 1: 15) | `001\|011\|010` (`escaped:9`) | g0 s2, g2 s1 | g0 s1, `caught:3:0` |
| `r03-g20-trio` | solved | 2 / 6 | 16 | 91 | 49 | 46 (0: 1, 1: 29) | `0010\|0010` (`escaped:10`) | g0 s2, g1 s2 | g0 s0, `caught:2:0` |
| `r03-g20-wide` | undecided | — / 40 | — | 4,000,000 | 2,007,830 | nil (not finished) | — | — | — |
| `r03-g20-tight` | solved | 1 / 1 | 2 | 7 | 5 | 4 (0: 1, 1: 1) | `10` (`escaped:3`) | g0 s0 | g0 s0, `stranded` |
| `r03-g20-cx-flag` (data-only) | solved | 1 / 4 | 1 | 15 | 9 | 8 (0: 1, 1: 6) | `001` (`escaped:7`) | g0 s2 | g0 s0, `caught:6:0` |
| `r03-g20-fx-b2` (data-only) | solved | 3 / 2 | 4 | 6,151 | 3,281 | 3,076 (0: 19, 1: 3,053) | as fx-small | as fx-small | as fx-small |

**The lifts (`lift.py`).** `BlockJudgementMemo` and `BinaryBlockSearch`, written from their contract with their own
odometer walk, keeper and line steps, give on the synthetic judge of clarify C1 (3 blocks of 3) from `000|111|010`:
work 701, 401 judge runs (701 without the memo), at most 3 kept judgements at every node, 252 solutions, 351
certificate entries (dead ends 0: 50, 1: 49), best `001|111|010` with the one toggle block 0 slot 2 opening; from
`100|010|001` the same counts and no toggle; budget 700 unfinished at work 700 (400 judge runs); 0 blocks from `[]`
work 1, 1 judge run, 1 solution; nil for a start of 8 entries or with a value 2; `variables(65)` for 13 blocks of 5
and `budget(0)` for budget 0. Composed with this game's board values and `firstViolation`, they equal the solver
model on all 31 decidable levels (work, timeline runs, solutions, certificate, toggles); on Pendulum Timeglass's
committed constraint form (the g1902 model) they give work 1,351, 71 and 14,701 and timeline runs 721, 41 and 7,841
on fx-small, locked and quad, with the g1902 search's solution counts and certificates: the pins stay.

Every witness within its budget replays through the play to `solved`; `r03-g20-fx-b2`'s third toggle is refused
(`budgetExhausted`) and `r03-g20-cx-flag`'s commit ends `impossible`. On every fixture with witness + 1 ≤ budget that
is not flagged (fx-small, cx-after, solo, pair, locked, trio) the play's commit after the contrast reports the
contrast's reason. Both flagged fixtures are proven honest (count 0). The pruning is the source's cycle memoization at
work: fx-small is decided in 6,151 nodes against the 8,191 of a plain enumeration (2¹³ − 1). With one kept judgement
per whole-gate depth, the timeline runs once per node whose length is a multiple of the loop: fx-small 3,281 times,
locked 25, trio 49; `r03-g20-wide` at the test budget of 100,000 nodes runs it 50,183 times, and at the default
budget (model only, never a test or probe, clarify C4) it is `undecided(work: 4,000,000)` after 2,007,830 runs,
having met 1,990,818 escaping pattern sets. Budget boundaries pinned
by the tests: fx-small 6,150 / 6,151, trio 90 / 91, locked 42 / 43, cx-hold 6 / 7 (`unsolvable` at 7 with its 4-entry
certificate), cx-swap `unsolvable` at 1.

**Tampered certificates (fx-small, 3,076 entries; entry 0 is the dead end g0 `0000` by constraint 0; entry 1 the dead
end g0 `0001`, g1 `0000` by constraint 0; entry 3 the full-vector dead end g0 `0001`, g1 `0010`, g2 `0000` by
constraint 1; the solutions are entries 41, 42, 49 and 50):** entry 5 removed → `gap(entry: 5)`; entry 3 relabelled a
solution → `notSolved(entry: 3)`; solution 41 relabelled a dead end of constraint 1 → `notViolated(entry: 41)`; entry 0
relabelled constraint 1 → `notViolated(entry: 0)`; entry 1 (a prefix of 8 entries) relabelled a solution → `.size`
(the size pass runs before the judgements).

**Seeded small levels** `r03-g20-sf-01` … `-20` (seed 2002; grids 3 … 6 by 2 … 5, a self-avoiding route of 3 … 10
cells, 1 … 3 gates, loop 2 … 4, at most 12 entries, at most one locked gate with a random stored pattern, 1 … 2
sentinels, hold 0 … 3, horizon at most route + 12; start patterns of the free gates all closed; drawn in order and
kept while their kind is under the quota 4 unsolvable, 4 unique, 12 several; budget = witness toggles + 0 … 2, or
1 … 6 for an unsolvable level; every level valid under R03-G20-01). Data: grid, route cells, gate route indices, loop,
the locked gate and its stored pattern, sentinels as (pivot cell, axis, A, offset, direction), hold, horizon H, budget
b. The tests hold the literals.

| Level | Data | Result |
|---|---|---|
| `r03-g20-sf-01` | 6x5 route 3,9,10,11,17,16,22,23,29,28 gates 1,5,6 L4 g0 locked 0111 s (1,0,1,+1,-1) (27,0,2,+1,-1) hold 3 H19 b3 | solved 2 (g1 s1, g2 s2); 64 sol; work 481; 241 entries; escaped:10; contrast g1 s1 `stranded`; runs 257 |
| `r03-g20-sf-02` | 5x2 route 1,0,5,6,7,2,3,4,9,8 gates 4 L2 s (7,0,2,+1,-1) hold 1 H16 b6 | unsolvable; work 1; 1 entry; proves 0 |
| `r03-g20-sf-03` | 4x4 route 3,7,6,5,4,8,9 gates 1,3 L4 g1 locked 0101 s (10,0,1,+1,-1) (5,0,1,-1,+1) hold 0 H14 b4 | unsolvable; work 31; 16 entries; proves 0 |
| `r03-g20-sf-04` | 4x4 route 0,1,5,4 gates 2 L4 s (5,0,1,+1,-1) hold 0 H10 b2 | solved 1 (g0 s3); 2 sol; work 31; 16 entries; escaped:5; contrast g0 s1 `caught:3:0`; runs 17 |
| `r03-g20-sf-05` | 5x3 route 12,13,8,7 gates 1,2 L2 s (5,1,1,+1,-1) (2,0,1,-1,+1) hold 3 H12 b2 | solved 2 (g0 s1, g1 s1); 9 sol; work 25; 13 entries; escaped:5; contrast g0 s1 `stranded`; runs 17 |
| `r03-g20-sf-06` | 5x5 route 17,22,21,16,11,10 gates 2,3 L4 g1 locked 1111 s (10,1,2,+1,-1) hold 3 H12 b4 | unsolvable; work 31; 16 entries; proves 0 |
| `r03-g20-sf-07` | 4x5 route 1,2,3,7 gates 1,2,3 L4 s (8,1,1,-1,+1) hold 1 H5 b5 | solved 3 (g0 s1, g1 s2, g2 s3); 1280 sol; work 4231; 2116 entries; escaped:4; contrast g0 s1 `stranded`; runs 2257 |
| `r03-g20-sf-08` | 5x2 route 2,1,0,5 gates 1,2,3 L3 s (7,0,2,-1,+1) (2,0,1,+1,-1) hold 3 H8 b5 | solved 3 (g0 s0, g1 s1, g2 s2); 64 sol; work 295; 148 entries; escaped:3; contrast g0 s0 `caught:1:1`; runs 169 |
| `r03-g20-sf-09` | 4x3 route 11,7,6,10,9,8 gates 3,4,5 L2 g0 locked 01 s (5,1,1,+1,-1) hold 1 H8 b4 | solved 2 (g1 s1, g2 s0); 8 sol; work 25; 13 entries; escaped:7; contrast g1 s1 `stranded`; runs 17 |
| `r03-g20-sf-10` | 6x5 route 14,8,2,1,0,6 gates 2 L4 s (9,0,2,+1,-1) hold 3 H17 b3 | solved 1 (g0 s1); 8 sol; work 31; 16 entries; escaped:5; contrast g0 s1 `caught:2:0`; runs 17 |
| `r03-g20-sf-11` | 6x3 route 9,15,16,10,11,17 gates 1 L4 s (15,0,2,+2,-1) (8,0,1,-1,+1) hold 3 H14 b2 | unsolvable; work 31; 16 entries; proves 0 |
| `r03-g20-sf-12` | 5x4 route 17,18,19,14,13,12,7,8 gates 6 L3 s (10,1,1,-1,+1) hold 3 H20 b2 | solved 1 (g0 s2); 7 sol; work 15; 8 entries; escaped:7; contrast g0 s2 `stranded`; runs 9 |
| `r03-g20-sf-13` | 6x4 route 22,23,17,11 gates 1,2 L3 s (21,0,1,+0,-1) hold 3 H15 b2 | solved 2 (g0 s2, g1 s2); 49 sol; work 113; 57 entries; escaped:7; contrast g0 s2 `caught:3:0`; runs 65 |
| `r03-g20-sf-14` | 5x4 route 11,6,5,10,15 gates 1,2,3 L2 s (7,0,2,-1,+1) hold 0 H11 b3 | solved 3 (g0 s1, g1 s1, g2 s1); 27 sol; work 79; 40 entries; escaped:7; contrast g0 s1 `stranded`; runs 53 |
| `r03-g20-sf-15` | 3x2 route 1,0,3,4,5,2 gates 2,4 L4 s (1,0,1,+1,-1) hold 1 H15 b4 | solved 2 (g0 s1, g1 s3); 96 sol; work 271; 136 entries; escaped:5; contrast g0 s1 `caught:2:0`; runs 145 |
| `r03-g20-sf-16` | 5x5 route 5,0,1,6 gates 2 L3 s (12,0,1,-1,+1) hold 2 H11 b3 | solved 1 (g0 s2); 7 sol; work 15; 8 entries; escaped:4; contrast g0 s2 `stranded`; runs 9 |
| `r03-g20-sf-17` | 6x5 route 20,26,25,24,18 gates 2 L2 s (16,1,2,+0,-1) (12,1,1,+1,-1) hold 1 H9 b2 | solved 1 (g0 s0); 1 sol; work 7; 4 entries; escaped:5; contrast g0 s0 `stranded`; runs 5 |
| `r03-g20-sf-18` | 5x3 route 14,9,4,3,2,7,6,5,10,11 gates 2 L2 s (7,0,2,+1,-1) hold 2 H20 b3 | solved 1 (g0 s0); 1 sol; work 7; 4 entries; escaped:10; contrast g0 s0 `caught:7:0`; runs 5 |
| `r03-g20-sf-19` | 5x3 route 4,3,2,7,6,5 gates 3 L4 s (7,0,1,-1,+1) hold 3 H14 b1 | solved 1 (g0 s1); 1 sol; work 31; 16 entries; escaped:8; contrast g0 s0 `caught:5:0`; runs 17 |
| `r03-g20-sf-20` | 3x3 route 0,1,2 gates 1,2 L2 g1 locked 11 s (4,1,1,+0,-1) hold 3 H8 b2 | solved 1 (g0 s1); 1 sol; work 7; 4 entries; escaped:3; contrast g0 s0 `caught:1:0`; runs 5 |

`r03-g20-sf-04` shows a contrast past the first listed toggle (g0 s0 still escapes); `r03-g20-sf-12` from `111` is
trivial with no contrast.

**Replay list on fx-small** (budget 6, start `0000|0000|0000`; the model's digest
`892356c3cfcb8897762c83db004baa726c68bc3fdadb3344e01d8d4b1bcd4c4b` is pinned only after two agreeing host runs; action
5 with slot 2 gives `8e59ec3cd8ed5782fcf4e70e4fc5d519d15a08f81ae65cfd1354add17e4e358f`; the empty list gives the start
fingerprint's chain `b86cad6eeed394847d7495370c05366a8a02114f1823a9dd16d132ef1448d622`):

| # | Action | Expected |
|---|---|---|
| 1 | undo t0 | nothingToUndo |
| 2 | redo t0 | nothingToRedo |
| 3 | toggle g3 slot 0 t1 | unknownGate |
| 4 | toggle g0 slot 4 t1 | badSlot |
| 5 | toggle g0 slot 3 t1 | accepted, 1 edit (`0001\|0000\|0000`) |
| 6 | toggle g1 slot 0 t1 | staleTick |
| 7 | commit t2 | failedCommit `stranded`, 1 edit |
| 8 | toggle g1 slot 0 t3 | accepted, 2 edits (`0001\|1000\|0000`) |
| 9 | toggle g2 slot 2 t4 | accepted, 3 edits: the witness target (`escaped:15`), not committed |
| 10 – 12 | toggle g0 slot 0 at t5, t6, t7 | accepted, 4, 5, 6 edits (`1001\|1000\|0010` after 10 and 12) |
| 13 | toggle g0 slot 0 t8 | budgetExhausted |
| 14 | undo t9 | 5 edits, the target |
| 15 | redo t10 | 6 edits, the contrast patterns `1001\|1000\|0010` |
| 16 | commit t11 | failedCommit `caught:6:0` (the contrast's reason) |
| 17 | undo t12 | 5 edits, the target |
| 18 | restart t13 | 0 edits, the start |
| 19 | undo t14 | 5 edits, the target |
| 20 | commit t15 | solved |
| 21 | toggle g0 slot 0 t16 | levelEnded |

fx-small locks no gate, so `lockedGate` is shown on `r03-g20-locked` (toggle g1 slot 0 t0 is refused with cue
`lockGate`, the fingerprint unchanged).

## Replay, invalid actions, UI and limits

- **Replay strategy:** the solver is a pure function of level, start and budget. The replay digest is the shared chain
  of the play's fingerprints (the patterns line, the edits, the outcome and the level fingerprint; not the tick),
  pinned on the host and both simulators, so it is equal across process launches. The archived "snapshot every 120
  ticks" is met by the run itself: a horizon is at most 120 ticks and is recomputed from the level and the patterns.
- **Invalid action:** an invalid request is refused with a typed error and nothing is computed. Invalid play actions
  keep R03-G20-01's eight typed rejections and cues (`unknownGate`, `badSlot`, `lockedGate`, `budgetExhausted`,
  `staleTick`, `levelEnded`, `nothingToUndo`, `nothingToRedo`); the replay digest records the unchanged state after
  each one.
- **Impossible states:** a start that is not a board (a wrong gate count, a slot list not `loop` long, a value other
  than 0 and 1, a locked gate's pattern changed) is refused before any work. The following cannot occur, each with its
  argument and the test that asserts it:
  - a "stranded" solver result (solutions exist, none reachable): every board reaches every other by single toggles;
    asserted by the breadth-first reach of 2^entries boards on every small fixed level;
  - a kept target that `physicalJudge` does not let escape: `firstViolation` on a full vector is nil exactly when
    `physicalJudge` is `escaped` (R03-G20-01); asserted by the full-vector agreement test, and if it ever failed the
    answer is `undecided`, never a wrong witness;
  - a `nil` from `CheapestDialSearch.run` or a refusal of `ProductSearch` other than its budget: a board gives sizes 2,
    start values 0 or 1 and equal lengths, at most 48 ≤ 64 variables and keep limit 65,536 ≥ 0; asserted on
    `r03-g20-wide` (48 entries); either case would give `undecided(work: 0)`;
  - a contrast reason `escaped` or `impossible`: the contrast takes only non-escaping judgements and `physicalJudge`
    never says `impossible`; asserted over every contrast of the tests;
  - a witness toggle of a locked gate: locked gates are not entries; asserted over every witness.
- **UI behaviour:** none in this feature. Hints (R03-G20-07) will use the witness and the contrast. No shader, touch
  or accessibility surface exists here: GLSL3 portability belongs to R03-G20-05 and the shader regression to
  R03-G20-09, touch to R03-G20-06, VoiceOver, Dynamic Type and Reduce Motion to R03-G20-07, and the system
  accessibility audits to the device campaign.
- **Code-only art acceptance:** this feature adds no renderer or UI change and draws nothing. Actual screenshots
  captured from the GL renderer, never mockups, start with the game's visual gates, the scene compiler and the GLSL
  look (R03-G20-04 and R03-G20-05), as code-only procedural art; the solver only supplies their witnesses.
- **Limits:** default work budget 4,000,000 nodes, maximum 100,000,000; certificates up to 65,536 entries; at most 48
  entries per search; every test class runs in under 30 seconds locally (measured, not asserted).

## Counterexamples (real cases the solver must catch)

All three were checked by the independent model's enumeration of every pattern set on 2026-12-25 on the committed
levels; the tests repeat them.

1. **Pruning waits for the gate the traveler stands before.** `r03-g20-fx-small` (R03-G20-01's certified fixture;
   4,096 pattern sets): its start run is `stranded`, and at the root the traveler stands before the undecided gate g0 at
   tick 0 with 0 + 8 + 2 ≤ 17, so the root is no dead end. A solver that judged every prefix by the run with undecided
   gates read closed (the start run at the root) would end after one node and report `unsolvable`; it does so on every
   solvable fixed level. A solver that judged a gate as soon as one of its slots was set, reading the rest closed,
   would find 0 solutions in 273 nodes. The solver must return `solved` in 3 toggles (g0 s3, g1 s0, g2 s2; 4
   solutions, work 6,151, 3,076 certificate entries) with contrast g0 s0, `caught:6:0`.
2. **A dishonest impossibility flag.** `r03-g20-cx-flag` (data-only; 8 pattern sets): the data of `r03-g20-cx-after`
   with `certifiedImpossible` true (fingerprint
   `e39f33b38aca008e107a93ed0cb9415f87b3792c369c2d7c7310dcd00107fe99`; the model's
   `c73ff2714a0ee337b90ed981e13d048086b2f5ba5b889260e243e165d0b73a51` is the hash of the same data with the flag
   false, because the g2001 encoding writes the flag only for cx-swap and cx-hold; research §Tuning). The play's
   commit after the witness says
   `impossible`, but the physical search must return `solved` in 1 toggle (g0 s2, `escaped:7`; 1 solution, work 15,
   8 certificate entries) with `contradictsFlag` true and `verify` false, so that R03-G20-03 refuses the level. A
   solver that trusted the flag, or judged with `judge` instead of the physical judgement, would report `unsolvable`.
   Its honest twins `r03-g20-cx-swap` (the root is a dead end of constraint 1: the swap at tick 3 comes before the
   traveler stands before the gate) and `r03-g20-cx-hold` return `unsolvable` with 1- and 4-entry certificates that the
   checker accepts with count 0.
3. **The contrast skips a toggle that still escapes.** `r03-g20-solo` (a committed fixed level; 8 pattern sets, 3
   escaping): the solver returns `solved` in 1 toggle (g0 s2, target `001`, `escaped:5`; 3 solutions, work 15, 8
   certificate entries). At the target, g0 s0 gives `101`, which still escapes (`escaped:5`: slot 0 of g0 is never
   read, as the traveler first stands before g0 at tick 1, waits, and passes at tick 2), so the contrast is g0 s1
   with `caught:3:0`. A contrast that took the first listed toggle would report a toggle that is no rejection case.
   `r03-g20-pair` (g0 s0 skipped, contrast g0 s1 `stranded`) and `r03-g20-locked` (g0 s0 skipped, contrast g0 s1
   `caught:3:0`) show the same; `r03-g20-sf-12` from `111` has no contrast at all.

## Rejection as a duplicate

The feature is rejected in any of these cases:

- `TimeLockLabyrinthCore` already has a solver;
- it would add a second search, certificate, cheapest-solution keeper, contrast loop, fingerprint chain, replay loop,
  breadth-first loop or slot-bit arithmetic beside the shared pieces, or a private copy of `CheapestDialSearch.run`;
- it would add a second judgement, run, contact test or decided-gate rule beside the run's `firstViolation`,
  `violates`, `physicalJudge`, `moves` and `applied`;
- it would add a third whole-block memo or a second copy of the binary-slot search glue instead of lifting the ones
  Pendulum Timeglass holds.

None of these holds (checked 2026-12-25: `TimeLockLabyrinthCore` holds the level, run, play and puzzle only, and no
type named `TimeLockLabyrinthSolver`, `LabyrinthSolverError`, `LabyrinthSolverResult`, `LabyrinthWitness`,
`LabyrinthContrast`, `TimeLockLabyrinthReplay`, `LabyrinthJudgementMemo`, `BlockJudgementMemo`, `BinaryBlockSearch`,
`BinaryBlockOutcome` or `BlockToggle` exists under
`Packages/`; `TimeglassJudgementMemo` is internal to `PendulumTimeglassCore`).

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- Run-checks of the gate (names as recorded for R03-G19-02): `host-core` (the Core host tests, reruns `host-core-r2` …),
  `core-27` and `core-26` (the simulator package tests of the Core on iOS 27.2 and 26.5, with the replay digest),
  `api` (the API baseline: only the lines of the four lifted declarations added), `documented-api`,
  `documented-api-sim` (the VisualCoreSimulation sources), `host-vc` (the two new VisualCoreSimulation test classes on
  the host), `vc-27` and `vc-26` (`VisualCoreSimulationTests` on iOS 27.2 and 26.5), `timeglass-unchanged` (the
  Pendulum Timeglass host tests after the migration), `timeglass-diff` (`git diff --exit-code` of
  `PendulumTimeglass/CoreTests` against the last commit under `PendulumTimeglass/` before the migration, `d6da94db4`
  at install, `780f1dd91` at analyze: the test files byte-identical), `timeglass-lines` (run as `timeglass-lines-r2`
  through `scripts/compare_line_range.py`: lines 174 … 178 of `PendulumTimeglassSolver.swift`,
  the guards at :176 and :178, byte-identical to that commit), `documented-decls`, `docs`,
  `baseline`, `script-tests-a`, `script-tests-b`, `script-tests-c`, `ci-mirror-c` (the local mirror of CI group c of
  `round03-host-tests`, which holds `TimeLockLabyrinth` and `PendulumTimeglass`, re-measured at implement within
  540 s, §Lessons; a warning above 432 s; past 459 s the heaviest stored-curriculum game of group c moves to group d
  rather than a test being shortened), `reference-1` and
  `reference-2` (the seven-step ProjectM reference regression in two chunks, since VisualCoreSimulation changes) and
  `catalog` last. plan.md §Compile and test plan gives every check's argv, with the build, probe, scan and CI-read
  checks beside these.
- Every R03-G20-01 and R03-G19-02 pin is unchanged and Pendulum Timeglass's tests are byte-identical; the
  VisualCoreSimulation tests of `BlockJudgementMemo` and `BinaryBlockSearch` pass on the host and both simulators.
- The gate is sealed and recorded, README.md and `docs/automatedtesting.md` updated with the record.

## Proposed files (built)

All built and installed (reconciled at T-032); the lead also added
`scripts/compare_line_range.py` with `scripts/tests/test_compare_line_range.py` for `timeglass-lines` (T-018).

- `Packages/VisualCore/Sources/VisualCoreSimulation/BlockJudgementMemo.swift`: the lifted whole-block judgement memo.
- `Packages/VisualCore/Tests/VisualCoreSimulationTests/BlockJudgementMemoTests.swift`: its tests (kept and missed
  keys, full vectors never kept, run counts on a closure that counts calls, empty `blocks`).
- `Packages/VisualCore/Sources/VisualCoreSimulation/BinaryBlockSearch.swift`: the lifted binary-slot search glue
  (`BinaryBlockSearch`, `BinaryBlockOutcome`, `BlockToggle`; clarify C1).
- `Packages/VisualCore/Tests/VisualCoreSimulationTests/BinaryBlockSearchTests.swift`: its tests on the synthetic
  judge of clarify C1 (the values of §Model predictions, the malformed starts, the refusal order).
- `Packages/ExperiencesRound03/TimeLockLabyrinth/Core/TimeLockLabyrinthSolver.swift`: the search, the witness, the
  contrast, the results and the errors.
- `Packages/ExperiencesRound03/TimeLockLabyrinth/Core/TimeLockLabyrinthReplay.swift`: the replay digest, the witness
  actions, the witness and certificate checkers, and the R03-F07 parts.
- Edit: `TimeLockLabyrinthPuzzle.swift` gets `isBoard(_:)` in an additive extension (FR-R03G2002-007); its tests
  are in `TimeLockLabyrinthSolverTests.swift`, so R03-G20-01's test files stay unedited.
- Edit: `Packages/ExperiencesRound03/PendulumTimeglass/Core/PendulumTimeglassSolver.swift`: `TimeglassJudgementMemo`
  becomes a thin wrapper over `BlockJudgementMemo` (same name, initializer and members) and `searched` calls
  `BinaryBlockSearch.run`; lines 1 … 178 keep their line numbers (174 … 178 byte-identical), its tests are
  unchanged (clarify C3; `timeglass-diff`, `timeglass-lines`).
- Tests: `TimeLockLabyrinthSolverTests.swift` and `TimeLockLabyrinthReplayTests.swift` in
  `TimeLockLabyrinth/CoreTests/` (the two data-only levels of clarify C4 and the 20 seeded levels as literals), and
  the non-failing probe suite `LabyrinthSolverProbeTests` in `TimeLockLabyrinthSolverProbeTests.swift`
  (FR-R03G2002-010).
- `docs/api/visualcore-public-api.txt`: the lines of the four lifted declarations, in the same commit as the source.
- `README.md` and `docs/automatedtesting.md`: the new files and tests, updated with the gate record.

## Assumptions

- The search keeps one judgement per whole-gate depth (at most six; F ≤ 6, depth F is never kept) inside its
  `violated` closure through the shared memo; this changes the cost, never the work count or the result.
- Curriculum caps, such as the toggle bands per world (the source caps solver depth per world at 14 … 50 moves) and the
  budget slack, are R03-G20-03's rules, not solver limits.
- The model values above are predictions; the tests that pin them are written in this feature and are the only
  evidence. While a pin reads "RECORD", a non-failing helper prints its value (`PROBE replay-digest <hex>`) and the
  test passes; the value is written in after two agreeing exit-0 host runs, then compared on every run, and a sealed
  gate never holds "RECORD" (`pin-set`).
- **Traceability:** builds on R03-G20-01 (the level, run, play and puzzle contract; pass 2026-12-25), on R03-G03-02
  (the shared search, certificate and chain; pass 2026-12-04), on R03-G06-02 (the shared replay loop; pass
  2026-12-05), on R03-G07-02 (the shared keeper and contrast search; pass 2026-12-06), on R03-G11-02 (the lifted
  search-and-keep step; pass 2026-12-25) and on R03-G19-02 (Pendulum Timeglass's solver, whose memo and glue are
  lifted here; pass 2026-12-25). Its shape follows the prior two completions of this phase, R03-G18-02 (Wavefront
  Weaver, whose breadth-first step is not needed here) and R03-G19-02 (Pendulum Timeglass, the same lifted step over
  two-valued entries and the same whole-loop prefix judgement).
- **Source provenance:** `docs/archive/planning/rounds/round3.md` lines 21338–22402 (the Time-Lock Labyrinth design
  from line 21338: "Synchronize repeating gates with a moving light traveler", state[k + 1] = F(state[k], actions[k])
  with a snapshot every 120 ticks, the solver basis "bounded time-expanded search with cycle memoization", a
  machine-checkable win witness, rejection cases and a replay hash equal across launches; the R03-G20-02 prompt at line
  21494) and line 1087 (the shared-pipeline note); `docs/catalog/experience-catalog.json` (R03-G20); Auto-Creator.md
  §9.1, the R03-G20 card.

## Open points for clarify

None remain. The four points listed by specify were settled in the clarify session of 2026-12-25: the lift scope
(C1), the memo's judge closure (C2), the default-budget run of `r03-g20-wide` (C4, model only); the exact non-board
starts are those of SC-R03G2002-003 and the seeded literals those of §Model predictions, which the tests freeze.
