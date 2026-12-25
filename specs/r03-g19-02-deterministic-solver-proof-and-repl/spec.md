# Feature Specification: R03-G19-02 — Pendulum Timeglass: deterministic solver, proof and replay

**Feature Branch**: `r03-g19-02-deterministic-solver-proof-and-repl` (spec directory only; work on `main`)

**Created**: 2026-12-25

**Status**: Draft

**Ledger gate**: R03-G19-02 (migration ledger, game feature of experience R03-G19) · FR-R03G1902-###,
SC-R03G1902-###, T-R03G1902-###

**Input**: the archived R03-G19-02 `/speckit-specify` prompt (round3.md line 20428) with the canonical overrides of the
invocation. Feature contract: "Make solver produce machine-checkable win witness and rejection cases; replay hash equal
across process launches." Math foundation: state[k+1] = F(state[k], actions[k]), a snapshot every 120 ticks and a hash
of the canonical state. Solver basis: "bounded time-expanded search with cycle memoization".

Canonical overrides:

- **Packaging (ADR-0009).** This feature extends `PendulumTimeglassCore` in `Packages/ExperiencesRound03` (R03-G19-01,
  pass 2026-12-25) and adds no app target, bundle identifier, scheme or store listing. Entitlement is the shared
  premium purchase (UA-F08). Levels and their curriculum are R03-G19-03's work. This feature works on any valid level,
  including the ten fixed levels of R03-G19-01's tests.
- **Device-only items:** none (pure logic). **Owner-only items:** none. No device work before ImplementationLock-100.
- **Faster gates.** Started on 2026-12-25 right after R03-G18-02's record, beside the curriculum steps of R03-G16-03
  and R03-G17-03; nothing here depends on them.
- **Shared features used (all committed):**
  - R03-G03-02 (`ProductSearch`, `ProductRefutation`, `RefutationChecker`, `FingerprintChain` in
    VisualCoreSimulation): the search, its certificate and the chain under the replay digest.
  - R03-G07-02 (`CheapestSolution`, `PuzzleContrast`): the keeper of the cheapest solution and the contrast search.
  - R03-G11-02 (`CheapestDialSearch.run(sizes:start:wraps:budget:keepLimit:violated:)`): the lifted search-and-keep
    step over rings and lines (`RingTurns.costRows` and `RingTurns.steps` with `wraps`).
  - R03-G06-02 (`PuzzleReplay`): the replay digest of a play over actions and the state a `PuzzleRules` reaches by a
    move list.
  - R03-F07 (`LevelWitness`, `LevelPipeline`): the witness is shaped so that R03-G19-03 can store it.
  - R02-F23 (`PuzzleValidator`): an independent check of small levels through `PendulumTimeglassPuzzle`.
  - R03-G19-01: the level (`PendulumTimeglassLevel`, `TimeglassSchedule`, `TimeglassToggle`, `startSchedule`,
    `freePendulums`, `maxBudget` 40), the run (`PendulumTimeglassRun.domainSizes`, `schedule(_:values:)`,
    `constraintCount` 2, `firstViolation(_:prefix:)`, `violates(_:prefix:constraint:)`, `judge`, `physicalJudge`,
    `moves`, `applied`, `pendulumID(_:pendulum:)`, `pendulum(_:id:)`), the play (`PendulumTimeglassPlay`,
    `PendulumTimeglassAction`, `ActionRejected`, `Outcome`, `fingerprint`) and the puzzle contract
    (`PendulumTimeglassPuzzle`, `Move` = `TimeglassToggle`).
- **Reuse (owner ruling of 2026-12-03).** Every piece above is used unchanged. The judgement the search needs exists in
  the run (R03-G19-01): `firstViolation` judges only the pendulums a prefix decides (the locked ones, and every free
  pendulum whose whole loop of hold bits is in the prefix), so it is sound on prefixes and exact on a full value vector
  (constraint 0 a decided pendulum never on its mark in the window, 1 a contact among the decided pendulums before
  they align, or no alignment). No second judge, no private keeper, no private contrast loop, no breadth-first loop and
  no new shared step is written.
- **The archived basis, made concrete.** "Time-expanded": every candidate schedule is judged by one run of the
  timeline, ticks 0 … horizon (at most 120, one snapshot window of the source's state model). "Cycle memoization":
  the search does not branch per tick; it branches per slot of the loop (the cycle every hold repeats with, tick mod
  loop), so a schedule is one loop of hold bits, and a pendulum is judged once its whole cycle is decided. The
  judgement of a prefix therefore changes only at whole loops, and the solver keeps one judgement per whole-loop depth
  0 … F − 1 (at most four) instead of re-running the timeline at every node (clarify Q2; the work count does not
  change).
  "Bounded": one work budget counted in visited search nodes.
- **Why not a breadth-first walk.** A toggle flips one hold bit, toggles commute, and every schedule is reachable from
  every other (R03-G19-01: all 4,096 schedules of the fixture are reachable). The fewest toggles from the start to a
  schedule is therefore the number of hold bits in which they differ, which is exactly the cost `CheapestDialSearch`
  keeps over entries of size 2. A breadth-first walk (`PuzzleShortestPath`, as in R03-G12-02 and R03-G18-02) would
  store up to 2³² states for the same answer, and no schedule is ever stranded, so the result needs no `stranded`
  case. The result shape follows Photon Orchard (R03-G17-02, pass 2026-12-25).

## Product meaning

For any level, the solver answers whether holds can be set in the loop so that every pendulum's shadow stands on its
mark at one tick of the target window before any two bobs touch. If they can, it returns:

- the schedule a player reaches with the fewest toggles, and the toggles themselves;
- how many schedules synchronize the level, and whether the synchronizing schedule is unique.

It also returns two things a checker can verify without trusting the solver. The first is a proof of the schedule
count, including that no other schedule synchronizes. The second is one tempting wrong toggle from the solution that
the run rejects, with its reason. Replaying any list of actions gives a hash that is the same in every process and on
every platform.

## Clarifications

### Session 2026-12-25 (specify; decisions recorded autonomously)

- Q: What are the search entries and their values? → A: `PendulumTimeglassRun.domainSizes(level)`: per free
  pendulum in index order, per slot 0 ..< loop, one entry of 2 values (1 when the pendulum is held in that slot). A
  level has 1 … 4 free pendulums and a loop of 2 … 8, so 2 … 32 entries. A full entry vector is the run's value
  vector itself, and `schedule(level, values:)` turns it into a schedule with the locked pendulums at their start
  holds. The start entries are read from a board: entry (k, s) is 1 exactly when free pendulum k is held in slot s.
- Q: What are the constraints, and how does a branch end? → A: The run's own numbering (R03-G19-01): constraint 0 a
  decided pendulum never on its mark in the window, 1 a contact among the decided pendulums before they align in the
  window, or no alignment (`constraintCount` 2). `violated(prefix)` is `firstViolation(level, prefix:)` on every
  prefix, the root included: only decided pendulums are judged, so a dead end never cuts a solution, and on a full
  prefix it is nil exactly when `physicalJudge` is `synced`. At the root only the locked pendulums are decided. The
  judgement is the physical one (`certifiedImpossible` plays no part), so the search proves or disproves the flag.
- Q: Which cost does the witness minimise? → A: The **toggle count**: the number of entries that differ from the
  start. The search is the lifted `CheapestDialSearch.run` with sizes 2 and `wraps` false for every entry (a hold is
  a two-position switch, a line, not a ring); its cost rows give 0 for the start value and 1 for the other, so the
  cost equals the changed count. Ties go to the first entry vector in odometer order, exactly as `CheapestSolution`
  keeps them. The tests check the count against `PuzzleValidator` and an independent breadth-first count.
- Q: In which order are the witness toggles listed? → A: Entry by entry in search order (`RingTurns.steps` with
  `wraps` false): free pendulum ascending, each slot ascending. A step of delta +1 adds a hold and −1 removes one;
  both become `TimeglassToggle(pendulum: k, slot: s)`. The puzzle accepts every one. On `r03-g19-fx-small` this is
  p1 slot 3, p2 slot 2, p2 slot 3 (R03-G19-01's `fxSolution`; its tests' witness lists the same three toggles in
  another order).
- Q: What is the proof? → A: The shared `ProductRefutation` of the search over the entry domains (2 per entry). The
  checker's judgements come from the run's public rules only: "does this prefix violate constraint c" is
  `violates(level, prefix:, constraint: c)`; "is this full vector solved" is `schedule(level, values:)` existing and
  `physicalJudge` `synced` (clarify Q3). The certificate is kept up to 65,536 entries; past that the result keeps its
  verdict and counts, and `certificate: nil` says the proof was not kept (`r03-g19-wide` needs 4,464,541 entries).
- Q: Which wrong toggle is the rejection case? → A: `PuzzleContrast.first(PendulumTimeglassPuzzle(level:), from:
  target, reason:)` with the reason the physical judgement of the toggled schedule when it is not `synced`: the first
  toggle of the puzzle's fixed order (free pendulums ascending, slots ascending) whose schedule does not synchronize,
  with that judgement (`contact:<t>:<i>,<j>` or `unsynced`). A toggle can leave the alignment intact (for example
  when the bob stays on its mark), so the first listed toggle is not always the contrast; the result has no contrast
  (nil) when every toggle from the target still synchronizes (counterexample 3).
- Q: What are the results, the work and the budget? → A: Work is the search's nodes (the root and every single
  assignment). `undecided(work:)` when the search does not finish; `unsolvable(work:certificate:)` when it finishes
  with no solution; otherwise the kept schedule is judged again by `physicalJudge` (a disagreement is answered
  `undecided`, never a wrong witness) and the result is `trivial(witness)` with 0 toggles or `solved(witness)`. The
  budget is 1 … 100,000,000 nodes, default 4,000,000. With 32 entries a level can need up to 2³³ − 1 nodes, so the
  budget, not the level size, bounds the work.
- Q: Which start schedules does the solver accept? → A: Exactly the boards of the level, by a new public
  `PendulumTimeglassPuzzle.isBoard(_:)` (proposal): `loop` slots, each sorted and distinct, every index a pendulum
  0 … n − 1, and every locked pendulum held in exactly the slots where the level's start holds it. The play's
  schedules and every schedule the puzzle reaches from the start are boards. The budget is checked first
  (`.budget(n)`), then the board (`.start("board")`), both before any work. Verification always starts from the
  level's start schedule; a solve from another start serves queries only, such as hints.
- Q: What are the public names and errors? → A: Mirroring R03-G17-02 (proposal; every name grepped across
  `Packages/` on 2026-12-25 with no match):
  - `PendulumTimeglassSolver.solve(_:start:budget:) throws(TimeglassSolverError) -> TimeglassSolverResult`, with
    `defaultBudget` 4,000,000, `maxBudget` 100,000,000 and `certificateLimit` 65,536;
  - `TimeglassSolverError.budget(Int)` and `.start(String)`, reason code `r3-g19.solver`, budget checked first;
  - `TimeglassSolverResult`: `solved(TimeglassWitness)`, `trivial(TimeglassWitness)`, `unsolvable(work:certificate:)`,
    `undecided(work:)`;
  - `TimeglassWitness` (`target`, `moves`, `changedEntries`, `solutionCount`, `work`, `contrast`, `certificate`,
    `contradictsFlag`, plus the computed `moveCount` and `isUnique`) and `TimeglassContrast(move:reason:)`, with
    `contrast` nil when there is none;
  - `PendulumTimeglassReplay`: `digest(_:actions:)`, `actions(for:in:)`, `verify(_:witness:)`,
    `verifyCertificate(_:_:)` and `pipelineParts(_:)`.
- Q: How are witness toggles played, given the edit budget and the impossibility flag? → A:
  `PendulumTimeglassReplay.actions(for:in:)` turns toggle i (0-based) into `.toggle(pendulum: pendulumID(level,
  pendulum: k), slot: s, tick: i + 1)`, then `.commit(tick: n + 1)`. The play ends `solved` exactly when n ≤ the
  level budget and the level is not `certifiedImpossible`; past the budget the play refuses toggle n + 1 with
  `budgetExhausted`, and a `certifiedImpossible` level ends its commit `impossible`. `verify` returns false in both
  cases, while the puzzle check (`PuzzleReplay.replayed` reaching the target, `physicalJudge` synced) still runs.
  `contradictsFlag` is true exactly for a solved or trivial result on a `certifiedImpossible` level.
- Q: How is the replay digest formed, and which actions are pinned? → A: `PuzzleReplay.digest(from:
  PendulumTimeglassPlay(level:), actions:, apply:, fingerprint:)`, each action applied with its result ignored and the
  play's `fingerprint` hashed before the first action and after each one (SHA-256 lowercase hex). The pinned list is
  the 21 actions of §Model predictions on `r03-g19-fx-small` (7 of the 8 refusal reasons; fx-small locks no
  pendulum). `lockedPendulum` is shown by a separate check on `r03-g19-locked`: toggle p1 slot 0 at tick 0 is refused
  and the fingerprint is unchanged. Pins follow R03-G19-01's convention: "RECORD" prints the computed value and records
  an issue until two host runs agree.
- Q: Which categories of the prompt do not apply? → A: Camera and gesture timing, geometry, shading, persistence, the
  level catalog, renderer fallback paths and D3 resource caps belong to R03-G19-03 … 08 and the device campaign; this
  feature is pure CPU logic with no stored state. Its only resource bounds are the work budget and the certificate
  limit, both fixed above. The 120-tick snapshot of the source needs no snapshot here: a run is recomputed from the
  level and the schedule in at most 120 ticks (R03-G19-01).

### Session 2026-12-25 (clarify; decisions recorded autonomously)

Read first (read-only, at commit `79afe08b8`): `CheapestDialSearch.run(sizes:start:wraps:budget:keepLimit:violated:)
throws(ProductSearchError) -> CheapestDialOutcome?` (fields `search`, `best`, `bestCost`, `bestChanged`, `steps`), which
builds `RingTurns.costRows(from:sizes:wraps:)`, keeps solutions with `CheapestSolution(start:costs:)` and `record(_:)`,
runs `ProductSearch.run(domainSizes:budget:keepLimit:violated:onSolution:)` (`violated` called once per visited node,
the root included) and returns `RingTurns.steps(from:to:sizes:wraps:)`; `RefutationChecker.verify(_:violates:solves:)
throws(RefutationError) -> Int` (passes: sizes, tiling, judgements); `PuzzleContrast.first(_:from:reason:)`;
`PuzzleReplay.digest(from:actions:apply:fingerprint:)` and `replayed(_:moves:from:)`; `FingerprintChain` (each
fingerprint's UTF-8 bytes then LF, SHA-256 lowercase hex); `PuzzleValidator.certify(_:rules:) -> PuzzleCertificate`
(`verdict`, `explored`, `shortest`, `solvedStates`); `LevelWitness` (`solution`, `shortest`, `explored`) and
`LevelPipeline`. In `PendulumTimeglassCore`: `PendulumTimeglassRun.domainSizes(_:)` (2 per free pendulum per slot),
`schedule(_:values:)`, `constraintCount(_:)` (2), `firstViolation(_:prefix:)`, `violates(_:prefix:constraint:)` (false
outside 0 ..< 2), `judge(_:_:)`, `physicalJudge(_:_:)`, `moves(_:_:)`, `applied(_:_:_:)`, `pendulumID(_:pendulum:)` and
`pendulum(_:id:)`; the level limits `maxPendulums` 4, `minLoop` 2, `maxLoop` 8, `maxHorizon` 120, `maxBudget` 40 and the
loader rule that fewer pendulums are locked than exist (so 1 … 4 free pendulums and at most 32 entries);
`PendulumTimeglassPlay(level:)`, `apply(_:) -> Result<Outcome, ActionRejected>` and `fingerprint` (level fingerprint,
schedule line, edits, outcome; no tick); `ActionRejected.Reason` with eight cases; `PendulumTimeglassPuzzle` with
`start`, `moves(in:)`, `apply(_:to:)`, `isSolved(_:)` and no board rule. The model values below were recomputed on the
copied model scripts on 2026-12-25.

- Q: Does any shared VisualCore piece change for this solver? → A: No.
  - Every piece named in the overrides exists with the signature listed above and is used unchanged; the API baseline
    gains no VisualCore line. The only edit outside the two new files is the game-local `isBoard(_:)` (Q4).
  - The whole-loop memo (Q2) lives inside the solver's `violated` closure, which `CheapestDialSearch.run` already takes
    as a non-escaping parameter; no shared signature needs a new argument.
  - **Rejected:** a "judge by blocks" parameter on `ProductSearch` or `CheapestDialSearch` (one user so far; it is
    lifted when a second game needs it, owner rule 2026-12-03); a private copy of the search-and-keep step.
- Q: How do whole-loop pruning and the judgement memo work, and what do they cost? → A: The run decides a free
  pendulum only when all `loop` of its entries are in the prefix, so the judgement of a prefix of length m equals that
  of its first c · loop entries, c = m / loop (rounded down).
  - The memo keeps one judgement per whole-loop depth c = 0 … F − 1 (F free pendulums): the key is the first c · loop
    entries, the value `firstViolation` of that key. A node of depth c reuses the kept value when its key matches and
    otherwise computes and replaces it; a full vector (c = F) is judged once and not kept, as no node descends from it.
  - Bound from the code limits: F ≤ 4 and loop ≤ 8, so at most 4 kept judgements with keys of at most 3 · 8 = 24
    entries; no state set. The timeline runs once per visited node whose length is a multiple of the loop.
  - Model counts (nodes / timeline runs): fx-small 1,351 / 721, locked 71 / 41, quad 14,701 / 7,841, wide (model
    only, not a test) 8,929,081 / 4,482,049. Work, results and certificates are those of the plain closure; only the
    run count falls. The plan decides how a test observes the run count (fx-small 721, quad 7,841).
  - **Rejected:** calling `firstViolation` at every node (1,351 runs on fx-small for the same answer); a table of
    trajectories per (pendulum, loop-hold pattern), up to 4 · 2⁸ = 1,024 of 121 positions each, which would need a
    second contact and alignment test beside `firstViolation` (a duplicate under §Rejection as a duplicate); an
    unbounded dictionary of every whole-loop prefix (4,482,049 keys on wide).
- Q: What does the certificate checker judge? → A: `PendulumTimeglassReplay.verifyCertificate(_:_:)
  throws(RefutationError) -> Int` through `RefutationChecker.verify`, from the level alone; it never calls the solver.
  - The domain sizes must equal `PendulumTimeglassRun.domainSizes(level)`, else `.size` before any entry.
  - A dead end must satisfy `violates(level, prefix:, constraint:)` for its named constraint (prefix at most the entry
    count long). A solution must be a full vector of 0s and 1s whose `schedule(level, values:)` exists and whose
    `physicalJudge` is `synced` (the run itself, not the constraint form the search used; `certifiedImpossible`
    ignored). The model shows both forms agree on every full vector of fx-small, locked, cx-swap and cx-after.
  - Tampered fx-small certificates (676 entries; entry 0 dead end p0 0000, p1 0000 by constraint 1; entry 1 the full
    vector p0 0000, p1 0001, p2 0000 by constraint 1; entry 4 the solution): entry 5 removed → `gap(entry: 5)`; entry 1
    relabelled a solution → `notSolved(entry: 1)`; entry 4 relabelled a dead end of constraint 1 →
    `notViolated(entry: 4)`. Both flagged fixtures prove count 0.
  - **Rejected:** `firstViolation` nil as the solution test (the same judgement the search used to accept the leaf,
    so it would not cross-check the constraint form); trusting `certifiedImpossible` or `judge`.
- Q: What exactly is a board, and in which order is a start refused? → A: `PendulumTimeglassPuzzle.isBoard(_:)`
  (proposal) is true exactly when all hold:
  - exactly `loop` hold lists;
  - each list strictly ascending (sorted, no repeat), the loader's rule for start holds;
  - every index a pendulum 0 … n − 1;
  - every locked pendulum listed in slot s exactly when the level's start holds list it there.
  - Free pendulums' holds are unconstrained, so a level has 2^(F · loop) boards, every one reachable by toggles. Cost
    O(loop · pendulums). The solver checks the budget (1 … 100,000,000, `.budget(n)`) first and the board
    (`.start("board")`) second, both before any node. Tests refuse five starts: fx-small with 3 slots, with slot 3
    `[2, 1]`, with slot 3 `[1, 1]`, with slot 0 `[4]`, and `r03-g19-locked` with slot 0 empty (its locked p1 moved);
    `1|0|2` on `r03-g19-locked` is a board. Budget 0 with a non-board start throws `.budget(0)`.
  - **Rejected:** normalising any schedule into a board (it would silently drop slots or move a locked hold); the
    board check before the budget (R03-G17-02 and R03-G18-02 check the budget first).
- Q: How is the replay digest formed, which actions are pinned, and where is `lockedPendulum` shown? → A:
  `PuzzleReplay.digest(from: PendulumTimeglassPlay(level:), actions:, apply:, fingerprint:)` with `apply` calling
  `play.apply(action)` and ignoring its result, and `fingerprint` the play's `fingerprint`.
  - The chain holds actions + 1 fingerprints (the start's, then one after each action, refused ones included), each
    followed by LF; the digest is their SHA-256 in lowercase hex. Ticks are not in the fingerprint.
  - The pinned list is the 21 actions of §Model predictions on `r03-g19-fx-small`: 7 of the 8 refusal reasons
    (`nothingToUndo`, `nothingToRedo`, `unknownPendulum`, `badSlot`, `staleTick`, `budgetExhausted`, `levelEnded`).
    The model digest is `325b0a4e…`; action 5 with slot 2 gives `30b24eed…`.
  - `lockedPendulum` is shown by a separate check on `r03-g19-locked` (toggle p1 slot 0 at tick 0 is refused with cue
    `lockPendulum`, the fingerprint unchanged), outside the pinned digest.
  - RECORD rule (R03-G19-01's `checkPin`): a pin still reading "RECORD" prints the computed value and records an
    issue, so it cannot pass; the lead writes the value in after two host runs agree, and both simulators must match.
  - **Rejected:** one digest across two levels (`PuzzleReplay.digest` starts from one play); ticks in the digest (the
    play's fingerprint excludes them by design); pinning the model's value before a host run.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every solvable level has a minimal, checkable witness (Priority: P1)

The engineer asks the solver for a level's witness. Within a work budget, the solver searches the hold bits and returns
the target schedule, the toggle list from the start of minimal length, and the number of synchronizing schedules. A
checker replays the toggles through the play, commits, and confirms `solved` without using the solver.

**Why this priority**: the curriculum (R03-G19-03) and the hints (R03-G19-07) need a proven solution for every level.

**Independent Test**: on every R03-G19-01 fixed level but `r03-g19-wide` and on 20 small seeded levels, every witness
within the level budget replays to `solved`, and its toggle count and solution count equal an independent enumeration
of every schedule judged with the public judgement only. Its toggle count equals an independent breadth-first count
and, on the four small unique levels of SC-R03G1902-007, `PuzzleValidator`'s shortest solution.

**Acceptance Scenarios**:

1. **Given** `r03-g19-fx-small` (4,096 schedules, budget 6, start `contact:6:0,1`), **When** the solver runs, **Then**
   the result is `solved` with target `-|-|2|1,2` (R03-G19-01's `fxSolution`, `synced:11`), the toggles p1 slot 3,
   p2 slot 2, p2 slot 3, 1 solution, work 1,351, and the toggles, played and committed, end in `solved`.
2. **Given** `r03-g19-locked` (p1 locked, held in slot 0; 13 solutions), **When** the solver runs, **Then** it
   returns `solved` with 2 toggles (p0 slot 0, p2 slot 2; target `0,1|-|2`, `synced:10`), the locked hold untouched.
3. **Given** a level with no synchronizing schedule (`r03-g19-cx-swap`), **Then** the solver returns `unsolvable` with
   the work spent and a certificate, never a wrong witness.

### User Story 2 - The search is bounded, prunes soundly and fails closed (Priority: P1)

The search never runs unbounded. Its work budget is counted in visited search nodes. A prefix whose decided pendulums
already fail ends its branch; every full schedule that is visited is judged exactly. A search that would exceed the
budget returns `undecided` with the work spent; it is never reported as solvable or unsolvable on partial evidence.

**Why this priority**: an unbounded or unsound search could ship an unsolvable level, hide a solution or hang the
compiler.

**Independent Test**: budget cases on the fixed levels; refusals of invalid input.

**Acceptance Scenarios**:

1. **Given** `r03-g19-fx-small` and budget 1,350, **When** it is solved, **Then** the result is
   `undecided(work: 1,350)`; with budget 1,351 it is `solved` with work 1,351; with budget 1 `undecided(work: 1)`.
2. **Given** `r03-g19-quad` and budget 14,700, **Then** `undecided(work: 14,700)`; with 14,701 `solved` (1 toggle,
   1,237 solutions).
3. **Given** `r03-g19-wide` (2²⁴ schedules) and budget 100,000, **Then** `undecided(work: 100,000)`.
4. **Given** budget 0, budget 100,000,001 or a start that is not a board, **When** the solver is called, **Then** it
   throws `TimeglassSolverError` with reason code `r3-g19.solver` before any work (budget checked first).

### User Story 3 - Uniqueness and impossibility are proven, not asserted (Priority: P1)

Every decided level within the certificate limit gets a refutation certificate in its result. The shared checker
re-verifies it from the level alone and confirms the solution count: 1 for a unique level, 0 for an unsolvable one.

**Why this priority**: a claimed unique or impossible level that is not is a defect a player can meet.

**Independent Test**: the checker accepts every certificate of the small levels and refuses tampered ones.

**Acceptance Scenarios**:

1. **Given** `r03-g19-cx-swap` and `r03-g19-cx-repeat` (both `certifiedImpossible`), **When** they are solved,
   **Then** each is `unsolvable` and its certificate (10 and 4 entries) proves count 0, so both flags are honest.
2. **Given** `r03-g19-quad` (1,237 synchronizing schedules), **When** its certificate (7,351 entries) is checked,
   **Then** it proves 1,237.
3. **Given** fx-small's certificate with entry 5 removed, dead end 1 relabelled a solution, or solution entry 4
   relabelled a dead end of constraint 1, **Then** the checker refuses it (`gap`, `notSolved`, `notViolated`).

### User Story 4 - Each level carries a rejection case (Priority: P1)

For a solvable level the solver returns one contrasting toggle from the witness target. The run judges it as not
synchronizing and the solver gives the reason a commit would report, so that tests and hints can show "this nearly
aligns the shadows, but…".

**Why this priority**: the feature contract asks for rejection cases next to every witness.

**Independent Test**: for each solvable fixture with witness toggles + 1 ≤ budget that is not `certifiedImpossible`,
play the witness, then the contrast, then commit: the outcome is exactly the failed commit with the reported reason.
On every other fixture the reason equals the physical judgement of the contrast schedule.

**Acceptance Scenarios**:

1. **Given** fx-small's witness, **When** the contrast is read, **Then** it is p0 slot 0 with `contact:8:0,1`, and
   the play's commit after witness and contrast is `failedCommit:contact:8:0,1`.
2. **Given** `r03-g19-cx-still` (counterexample 3), **Then** the contrast skips p0 slot 0 (which still synchronizes)
   and is p0 slot 1 with `unsynced`; solved from the start `0|0` the result is `trivial` with no contrast.

### User Story 5 - Replays hash identically across launches and platforms (Priority: P2)

Any action list replayed on a level gives a replay digest: the shared fingerprint chain over the play state before the
first action and after each action, through `PuzzleReplay`. The digest is the same in every process launch and on
every platform, and a changed action changes it.

**Why this priority**: replays back the curriculum's witness files and the regression suites; P2 because the kernel's
fingerprints are already pinned.

**Independent Test**: a pinned digest of a fixed 21-action list on `r03-g19-fx-small`.

**Acceptance Scenarios**:

1. **Given** the 21-action list of §Model predictions, **When** it is replayed, **Then** each action's acceptance or
   refusal, schedule, edits and outcome equal the list and the digest equals the pinned value on host, iOS 27.2 and
   iOS 26.5; action 5 with slot 2 instead of 3 changes it.

### Edge Cases

- **The start already synchronizes:** R03-G19-01 refuses such a level at load (`r3-g19.startSolved`), so `trivial`
  arises only when the solver is given another start (a hint query from a synchronizing board). The result then has
  0 toggles and a contrast when one exists (fx-small from `-|-|2|1,2`: contrast p0 slot 0, `contact:8:0,1`).
- **Ties:** every entry costs 0 or 1, so the toggle count is the changed count and ties go to the first vector in
  odometer order (`r03-g19-pair`: 5 solutions, the kept one p1 slot 1, 1 toggle).
- **Pruning never cuts a solution:** a pendulum whose loop is only partly in the prefix is not judged, whatever the
  start run shows (counterexample 1).
- **A locked pendulum:** it is decided at the root with its start holds, never toggled, and a start that changes its
  holds is not a board.
- **A flagged but solvable level:** the loader does not check `certifiedImpossible`; the solver searches anyway and
  returns the witness with `contradictsFlag` true (counterexample 2).
- **A witness longer than the level budget:** the solver reports the true minimum; the play refuses the toggle after
  the budget with `budgetExhausted`, so the witness checker returns false and R03-G19-03 must give such a level a
  larger budget or refuse it. `r03-g19-tight` (budget 1) is such a level: its witness has 2 toggles (p0 slot 0, p1
  slot 0) and the play refuses the second.
- **A huge level:** `r03-g19-wide` (3 free pendulums, loop 8, horizon 120; 24 entries) is `undecided` at the default
  budget; the model decides it at 8,929,081 nodes with 650,349 solutions and a certificate past the limit (nil).
- **Work budget limits:** a budget of 0 or below, or above 100,000,000, is refused.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G1902-001**: The solver MUST search the entries of `domainSizes` depth first in entry order with values in
  ascending order (odometer order), through the shared `CheapestDialSearch.run` (and so `ProductSearch`), with sizes
  2 and `wraps` false for every entry.
- **FR-R03G1902-002**: The search MUST be exact and sound: it ends a branch only where `firstViolation` of the prefix
  reports a decided failure, judges every full entry vector it reaches, and counts every synchronizing schedule. It
  MAY reuse a judgement only within one whole-loop depth, keeping at most one per depth 0 … F − 1 (clarify Q2).
- **FR-R03G1902-003**: The witness MUST minimise the toggle count from the start (the number of hold bits that
  differ), with ties broken by the first entry vector in odometer order.
- **FR-R03G1902-004**: The witness MUST list its toggles as puzzle moves in entry order (free pendulum ascending, slot
  ascending), and every toggle MUST be accepted by `PendulumTimeglassPuzzle.apply`, ending at the target.
- **FR-R03G1902-005**: The solver MUST be bounded by a work budget counted in visited search nodes (the root and every
  single assignment), and MUST return `undecided(work:)` with the work spent when the budget runs out first.
- **FR-R03G1902-006**: Results MUST be `solved(witness)`, `trivial(witness)`, `unsolvable(work:certificate:)` or
  `undecided(work:)`; the witness carries the target, toggles, changed entries, solution count, work, contrast,
  certificate and `contradictsFlag`, and the target is judged again by `physicalJudge` before it is returned.
- **FR-R03G1902-007**: The puzzle MUST expose the board rule of clarify Q4 (`PendulumTimeglassPuzzle.isBoard`):
  exactly `loop` hold lists, each strictly ascending, every index a pendulum, and every locked pendulum held exactly in
  its start slots; the solver MUST refuse a start that is not a board before any work, after the budget check.
- **FR-R03G1902-008**: For a solved or trivial witness the solver MUST report the contrast through the shared
  `PuzzleContrast` (the first toggle whose schedule does not synchronize, with its physical judgement), or nil when
  every toggle still synchronizes.
- **FR-R03G1902-009**: A witness checker MUST re-verify a witness from the level's start schedule using only the
  public rules: the puzzle accepts every toggle, the target is reached and `physicalJudge` is `synced`; and the play
  over the witness actions plus a commit ends `solved` exactly when the toggles fit the level budget and the level is
  not `certifiedImpossible`.
- **FR-R03G1902-010**: A replay digest MUST hash the play's fingerprint before the first action and after each action
  through the shared `PuzzleReplay` and `FingerprintChain`, refused actions included (their state is unchanged), so
  a list of n actions chains n + 1 fingerprints (clarify Q5).
- **FR-R03G1902-011**: Every input MUST be validated before any work: a work budget outside 1 … 100,000,000 or a start
  that is not a board is refused with a typed `ReasonCodedError` (reason code `r3-g19.solver`).
- **FR-R03G1902-012**: The witness MUST convert to the R03-F07 shape (solution moves, shortest, explored), and
  `PuzzleValidator.certify` MUST agree with it on the small unique levels of SC-R03G1902-007 (valid, shortest equal to
  the toggle count).

### Input schema (proposal)

| Field | Type | Rule |
|---|---|---|
| `level` | `PendulumTimeglassLevel` | any valid level (R03-G19-01) |
| `start` | `TimeglassSchedule` | a board of the level (FR-R03G1902-007); default the level's start schedule |
| `budget` | integer | work budget in nodes, 1 … 100,000,000; default 4,000,000 |
| `actions` (replay) | `[PendulumTimeglassAction]` | any list; refused actions are recorded as unchanged states |
| `witness` (checker) | `TimeglassWitness` | checked against the level's start schedule only |
| `certificate` (checker) | `ProductRefutation` | checked against the level alone; domain size 2 per entry of `domainSizes` |

### Nonfunctional guardrails

- Integers only; no random source, no wall clock, no floating point; the solver is a pure function of level, start and
  budget, and the same inputs give the same result and the same certificate on every platform.
- Every public declaration carries `///` documentation with its cost; the VisualCore API baseline gains no line.
- Memory: one prefix of at most 32 entries, at most four kept judgements with keys of at most 24 entries (clarify Q2),
  the kept solution and at most 65,536 certificate entries; no state set is stored. By arithmetic (a dead end of at
  most 32 `Int`, about 300 bytes with overhead) the certificate stays under about 20 MB in the worst case; the largest
  certificate of the tests is quad's 7,351 entries. Measured on the host only; device memory waits for the device
  campaign after ImplementationLock-100.
- Privacy, money and provenance: no network, no stored data, no analytics, advertising or tracking code and no SDK;
  the entitlement stays the shared premium purchase (UA-F08) and no level is unlocked or gated here; original code
  over textbook depth-first enumeration with refutation, no third-party source or asset.
- Every test class runs in under 30 seconds locally (measured, not asserted on CI); `r03-g19-wide` is searched in the
  tests only with a budget of 100,000.

### Key Entities

- **Witness**: the target schedule, the toggles, the changed entries, the solution count, the work, the contrast, the
  certificate and the flag contradiction.
- **Contrast**: one puzzle toggle from the target and the judgement it earns.
- **Certificate**: the shared refutation over the hold-bit domains (2 per free pendulum per slot); its checker
  judges dead ends by `violates` and solutions by `physicalJudge` (clarify Q3).
- **Judgement memo**: at most one kept judgement per whole-loop depth 0 … F − 1, inside the search's closure.
- **Replay digest**: the fingerprint chain over a play.

## Success Criteria *(mandatory)*

- **SC-R03G1902-001**: For every R03-G19-01 fixed level but `r03-g19-wide`, the two proposed counterexample levels
  and 20 small seeded levels (each at most 4,096 schedules except `r03-g19-quad`, 65,536), the verdict, toggle count,
  solution count, work and certificate size equal the independent model (§Model predictions), and the toggle count
  equals an independent breadth-first count.
- **SC-R03G1902-002**: The search's solution count equals a plain enumeration of every schedule on 100% of those
  levels.
- **SC-R03G1902-003**: The budget is honoured at the boundaries of User Story 2, with the reported work equal to the
  counted nodes; budgets 0 and 100,000,001 and the 5 non-board starts of clarify Q4 are refused (budget first).
- **SC-R03G1902-004**: Every certificate of those levels is accepted and proves the model's count; 3 tampered
  certificates are refused with `gap(entry: 5)`, `notSolved(entry: 1)` and `notViolated(entry: 4)`, and a certificate
  whose domain sizes differ from the level's is refused with `.size`.
- **SC-R03G1902-005**: Every reported contrast's reason equals the physical judgement of the contrast schedule; on
  every eligible fixture the play commit after the contrast reports exactly that reason; `r03-g19-cx-still` solved
  from `0|0` has no contrast (nil).
- **SC-R03G1902-006**: The replay digest of the fixed 21-action list matches a pinned value on 3 of 3 platforms (host,
  iOS 27.2 and 26.5 simulators), written in only after two host runs agree (RECORD rule, clarify Q5), and one changed
  action changes it. The separate check on `r03-g19-locked` refuses toggle p1 slot 0 at tick 0 with `lockedPendulum`
  (cue `lockPendulum`) and leaves the fingerprint unchanged.
- **SC-R03G1902-007**: `PuzzleValidator.certify` (uniqueness `.goal`, `maxLength` the level budget) agrees with the
  solver (valid, shortest equal to the toggle count, one solved state) on every small unique level whose witness fits
  its budget and that is not flagged: `r03-g19-fx-small`, `r03-g19-cx-after`, `r03-g19-sf-01` and `r03-g19-sf-07`.
- **SC-R03G1902-008**: The three counterexamples are reported exactly as written, every R03-G19-01 pin (ten level
  fingerprints, two readout hashes, three judgement digests and the play-script chain: 16 hash pins plus the explored
  count, 17 `checkPin` calls) is unchanged, and the API baseline gains no VisualCore line.
- **SC-R03G1902-009**: With the whole-loop judgement memo (clarify Q2) the result, work and certificate equal those
  of the plain closure (`firstViolation` at every node) on fx-small, locked and quad, and the timeline runs are
  exactly fx-small 721 and quad 7,841.

## Model predictions

An independent Python model was built in the scratchpad on 2026-12-25 on top of the committed R03-G19-01 model
(`.autonomy/private/lead-scripts/g1901`). Before use it was checked against the Swift tests: it reproduces all 16
hash pins of `PendulumTimeglassCoreTests` (the ten level fingerprints, both readout hashes, the three judgement
digests and the 79-action play-script chain `4a37b57b…`; with the explored count, 17 `checkPin` calls). The solver
model transcribes `ProductSearch.run` (the budget checked, the work counted and the prefix judged on every node,
the root included), `CheapestSolution`'s keep rule, the contrast order and `RefutationChecker.verify`; its counts
agree with a plain enumeration of every schedule and with a breadth-first walk on all 31 small levels, and its
certificates prove their counts. Toggles are written `p<k> s<slot>`; dead ends by constraint (0 never on the mark, 1
contact or no alignment); targets per pendulum.

| Level | Verdict | Toggles / budget | Solutions | Work | Certificate entries (dead ends) | Target holds (judgement) | Witness toggles | Contrast |
|---|---|---|---|---|---|---|---|---|
| `r03-g19-fx-small` | solved | 3 / 6 | 1 | 1,351 | 676 (0: 87, 1: 588) | p1 s3; p2 s2, s3 (`synced:11`) | p1 s3, p2 s2, p2 s3 | p0 s0, `contact:8:0,1` |
| `r03-g19-cx-swap` | unsolvable | — / 4 | 0 | 19 | 10 (0: 4, 1: 6) | — | — | — |
| `r03-g19-cx-repeat` | unsolvable | — / 4 | 0 | 7 | 4 (0: 4) | — | — | — |
| `r03-g19-cx-after` | solved | 2 / 4 | 1 | 25 | 13 (0: 4, 1: 8) | p0 s1; p1 s0 (`synced:3`) | p0 s1, p1 s0 | p0 s0, `contact:2:0,1` |
| `r03-g19-solo` | solved | 2 / 3 | 2 | 15 | 8 (0: 6) | p0 s0, s2 (`synced:4`) | p0 s0, p0 s2 | p0 s0, `unsynced` |
| `r03-g19-pair` | solved | 1 / 4 | 5 | 25 | 13 (0: 4, 1: 4) | p1 s1 (`synced:3`) | p1 s1 | p0 s0, `contact:8:0,1` |
| `r03-g19-locked` | solved | 2 / 5 | 13 | 71 | 36 (0: 5, 1: 18) | p0 s0; p1 s0 locked; p2 s2 (`synced:10`) | p0 s0, p2 s2 | p0 s0, `unsynced` |
| `r03-g19-quad` | solved | 1 / 8 | 1,237 | 14,701 | 7,351 (0: 1,293, 1: 4,821) | p2 s0 (`synced:18`) | p2 s0 | p0 s0, `contact:22:2,3` |
| `r03-g19-wide` | undecided | — / 40 | — | 4,000,000 | nil (not finished) | — | — | — |
| `r03-g19-tight` | solved | 2 / 1 | 1 | 13 | 7 (0: 6) | p0 s0; p1 s0 (`synced:3`) | p0 s0, p1 s0 | p0 s0, `unsynced` |

Every witness within its budget replays through the play to `solved`; `r03-g19-tight`'s second toggle is refused
(`budgetExhausted`). On every fixture with witness + 1 ≤ budget the play's commit after the contrast reports the
contrast's reason. Both flagged fixtures are proven honest (count 0). The pruning is the source's cycle memoization at
work: fx-small is decided in 1,351 nodes against the 8,191 of a plain enumeration (2¹³ − 1), quad in 14,701 against
131,071. With one kept judgement per whole-loop depth (clarify Q2), the timeline runs once per node whose length
is a multiple of the loop: fx-small 721 times, locked 41, quad 7,841.

`r03-g19-wide`, decided by the model once (not a test): 8,929,081 nodes (undecided at 8,929,080), 650,349 solutions,
4,464,541 certificate entries (so `certificate: nil`), witness 5 toggles (p1 s0, s5, s6, s7 and p2 s0; target
`1,2|-|-|-|-|1|1|1`, `synced:81`), contrast p0 s0 `unsynced`. Budget boundaries pinned by the tests: fx-small
1,350 / 1,351, quad 14,700 / 14,701, cx-swap 18 / 19 (`unsolvable` at 19 with its 10-entry certificate).

**Tampered certificates (fx-small, 676 entries; entry 0 is the dead end p0 0000, p1 0000 by constraint 1; entry 4 is
the solution):** entry 5 removed → `gap(entry: 5)`; dead end 1 (a full vector) relabelled a solution →
`notSolved(entry: 1)`; solution 4 relabelled a dead end of constraint 1 → `notViolated(entry: 4)`.

**Seeded small levels** `r03-g19-sf-01` … `-20` (seed 1902; three of every four take their marks from the run of a
hidden schedule at a window tick; 1 … 3 pendulums, loop 2 … 4, at most 12 entries; budget = witness toggles + 0 … 3,
or 1 … 6 for an unsolvable level; every level valid under R03-G19-01). Pendulums are (pivot, amplitude, offset,
direction, mark); the start holds are empty unless named. Totals: 4 unsolvable, 2 unique (sf-01, sf-07), 14 with
several solutions; the tests hold the literals.

| Level | Data | Result |
|---|---|---|
| sf-01 | w12 L2 H7 window 6–7 (6,3,−2,−1,4) b3 | solved 2 (p0 s0, p0 s1); 1 sol; work 7; 4 entries; p0 s0 `unsynced` |
| sf-02 | w11 L4 H4 window 1–3 (5,2,−2,+1,5) (9,1,0,+1,8) b1 | solved 1 (p0 s2); 12 sol; work 271; 136 entries; p0 s0 `unsynced` |
| sf-03 | w12 L2 H19 window 4–8 (3,3,−2,−1,1) b3 | solved 1 (p0 s1); 3 sol; work 7; 4 entries; p0 s1 `unsynced` |
| sf-04 | w12 L3 H8 window 6–8 (6,2,−1,+1,6) (7,2,−1,+1,9) (7,1,1,−1,7) b1 | unsolvable; work 57; 29 entries |
| sf-05 | w9 L2 H16 window 9–14 (4,1,−1,+1,4) (2,2,−2,+1,0) (6,1,0,+1,7) b5 | solved 2 (p1 s0, p1 s1); 4 sol; work 43; 22 entries; p0 s0 `unsynced` |
| sf-06 | w6 L3 H5 window 2–2 (1,1,1,−1,0) (3,2,0,−1,2), p0 locked, start empty b2 | solved 1 (p1 s1); 4 sol; work 15; 8 entries; p1 s0 `contact:4:0,1` |
| sf-07 | w10 L3 H9 window 7–9 (1,1,0,+1,1) (4,2,−2,+1,2), p1 locked, start p1 in every slot b4 | solved 3 (p0 s0, s1, s2); 1 sol; work 15; 8 entries; p0 s0 `contact:1:0,1` |
| sf-08 | w11 L4 H13 window 4–4 (3,3,1,+1,6) b5 | solved 2 (p0 s2, p0 s3); 6 sol; work 31; 16 entries; p0 s0 `unsynced` |
| sf-09 | w6 L3 H4 window 2–3 (4,1,−1,+1,5) (2,2,−2,+1,3) (2,2,−1,+1,4) b4 | solved 1 (p0 s2); 3 sol; work 113; 57 entries; p0 s0 `contact:3:0,2` |
| sf-10 | w9 L2 H22 window 20–21 (4,1,1,−1,3) (3,3,−3,+1,2) b2 | unsolvable; work 19; 10 entries |
| sf-11 | w9 L3 H12 window 6–6 (5,3,0,−1,5) (5,3,3,−1,4) b6 | unsolvable; work 43; 22 entries |
| sf-12 | w11 L3 H10 window 7–9 (5,2,−1,+1,5) (7,2,−1,+1,6) b1 | solved 1 (p1 s2); 5 sol; work 71; 36 entries; p0 s2 `unsynced` |
| sf-13 | w6 L4 H17 window 7–16 (3,2,−2,+1,1) (4,1,1,−1,5) (2,1,0,+1,2) b9 | solved 8 (p0 and p2 in every slot); 24 sol; work 871; 436 entries; p0 s0 `contact:1:0,2` |
| sf-14 | w10 L2 H17 window 1–2 (3,3,−3,+1,0) (5,2,1,−1,6), p1 locked, start p1 in both slots b4 | solved 1 (p0 s0); 2 sol; work 7; 4 entries; p0 s0 `contact:6:0,1` |
| sf-15 | w8 L4 H11 window 5–8 (4,3,−3,+1,2) (6,1,1,−1,5) b6 | solved 3 (p0 s0, s1, s3); 18 sol; work 121; 61 entries; p0 s0 `contact:9:0,1` |
| sf-16 | w8 L4 H10 window 9–10 (4,3,−3,+1,6) b1 | solved 1 (p0 s3); 9 sol; work 31; 16 entries; p0 s3 `unsynced` |
| sf-17 | w10 L4 H11 window 11–11 (7,2,0,−1,7) (2,2,−1,−1,3) (4,3,1,−1,5) b11 | solved 10 (p0 and p2 in every slot, p1 s2, s3); 3 sol; work 511; 256 entries; p0 s0 `contact:5:0,2` |
| sf-18 | w9 L4 H17 window 6–16 (4,3,0,+1,3) (4,2,1,+1,4) (5,3,−2,+1,6) b6 | unsolvable; work 361; 181 entries |
| sf-19 | w5 L4 H5 window 1–2 (1,1,1,−1,2) (2,2,2,−1,3) (2,2,−2,+1,1) b2 | solved 1 (p0 s0); 704 sol; work 2,671; 1,336 entries; p0 s0 `contact:1:0,2` |
| sf-20 | w11 L2 H11 window 8–11 (1,1,−1,+1,2) (5,1,−1,+1,4) b2 | solved 2 (p1 s0, p1 s1); 2 sol; work 19; 10 entries; p0 s0 `unsynced` |

sf-03, sf-12 and sf-16 show contrasts past the first listed toggle (sf-16 skips three toggles that still
synchronize).

**Replay list on fx-small** (budget 6, start `-|-|-|-`; the model's digest
`325b0a4eaa27f334105ddf5c79f319c5863fc86955eb0f51849468dcae2c86c3` is pinned only after two host runs agree; action 5
with slot 2 gives `30b24eed6403ce364f1d81c9cba021ed5066b578adeacc356133beebb0f2b3ad`):

| # | Action | Expected |
|---|---|---|
| 1 | undo t0 | nothingToUndo |
| 2 | redo t0 | nothingToRedo |
| 3 | toggle p3 slot 0 t1 | unknownPendulum |
| 4 | toggle p0 slot 4 t1 | badSlot |
| 5 | toggle p1 slot 3 t1 | accepted, 1 edit (p1 held in slot 3) |
| 6 | toggle p2 slot 2 t1 | staleTick |
| 7 | commit t2 | failedCommit `contact:14:0,1`, 1 edit |
| 8 | toggle p2 slot 2 t3 | accepted, 2 edits |
| 9 | toggle p2 slot 3 t4 | accepted, 3 edits: the witness target (`synced:11`), not committed |
| 10 – 12 | toggle p0 slot 0 at t5, t6, t7 | accepted, 4, 5, 6 edits (p0 held in slot 0 after 10 and 12) |
| 13 | toggle p0 slot 0 t8 | budgetExhausted |
| 14 | undo t9 | 5 edits, the target |
| 15 | redo t10 | 6 edits, the contrast schedule (p0 held in slot 0) |
| 16 | commit t11 | failedCommit `contact:8:0,1` (the contrast's reason) |
| 17 | undo t12 | 5 edits, the target |
| 18 | restart t13 | 0 edits, the start |
| 19 | undo t14 | 5 edits, the target |
| 20 | commit t15 | solved |
| 21 | toggle p0 slot 0 t16 | levelEnded |

fx-small locks no pendulum, so `lockedPendulum` is shown on `r03-g19-locked` (toggle p1 slot 0 t0 is refused with
cue `lockPendulum`, the fingerprint unchanged).

## Replay, invalid actions, UI and limits

- **Replay strategy:** the solver is a pure function of level, start and budget. The replay digest is the shared chain
  of the play's fingerprints (the schedule line, the edits, the outcome and the level fingerprint; not the tick), pinned
  on the host and both simulators, so it is equal across process launches. The archived "snapshot every 120 ticks" is
  met by the run itself: a horizon is at most 120 ticks and is recomputed from the level and the schedule.
- **Invalid action:** an invalid request is refused with a typed error and nothing is computed. Invalid play actions
  keep R03-G19-01's eight typed rejections and cues (`unknownPendulum`, `badSlot`, `lockedPendulum`,
  `budgetExhausted`, `staleTick`, `levelEnded`, `nothingToUndo`, `nothingToRedo`); the replay digest records the
  unchanged state after each one.
- **Impossible states:** a start that is not a board (a wrong slot count, an unsorted or repeated slot, an index of no
  pendulum, a locked pendulum's hold changed) is refused before any work; a kept schedule that the constraint form and
  the physical judgement disagree on is answered `undecided`, never a wrong witness.
- **UI behaviour:** none in this feature. Hints (R03-G19-07) will use the witness and the contrast. No shader, touch
  or accessibility surface exists here: GLSL3 portability belongs to R03-G19-05 and the shader regression to
  R03-G19-09, touch to R03-G19-06, VoiceOver, Dynamic Type and Reduce Motion to R03-G19-07, and the system
  accessibility audits to the device campaign.
- **Code-only art acceptance:** this feature draws nothing. Actual screenshots captured from the GL renderer, never
  mockups, start with the scene and look features (R03-G19-04 and R03-G19-05), as code-only procedural art.
- **Limits:** default work budget 4,000,000 nodes, maximum 100,000,000; certificates up to 65,536 entries; at most 32
  entries per search; every test class runs in under 30 seconds locally (measured, not asserted on CI).

## Counterexamples (real cases the solver must catch)

All three were checked by the independent model's enumeration of every schedule on 2026-12-25; the tests repeat it.

1. **Pruning waits for a whole loop.** `r03-g19-fx-small` (R03-G19-01's certified fixture; 4,096 schedules): its start
   run is `contact:6:0,1`. A solver that judged the root by the start run would end after one node and report
   `unsolvable`. A solver that judged a pendulum before its whole loop is decided, reading its open slots as unheld,
   would end the branch p0 0000, p1 slot 0 = 0 (p1 unheld meets p0 at tick 6) and so cut `-|-|2|1,2`, the only
   solution: it finds 0 solutions. The solver must return `solved` in 3 toggles (p1 s3, p2 s2, p2 s3; 1 solution,
   work 1,351, 676 certificate entries) with contrast p0 s0, `contact:8:0,1`.
2. **A dishonest impossibility flag.** `r03-g19-cx-flag` (proposal; 16 schedules): the data of `r03-g19-cx-after` with
   `certifiedImpossible` true (model fingerprint
   `7193158d7af7c1c474829fa262da14f87b571d163bcf52ae50b2946126b6e204`). The play's commit after the witness says
   `impossible`, but the physical search must return `solved` in 2 toggles (p0 s1, p1 s0, `synced:3`; 1 solution,
   work 25, 13 certificate entries) with `contradictsFlag` true and `verify` false, so that R03-G19-03 refuses the
   level. A solver that trusted the flag, or judged with `judge` instead of the physical judgement, would report
   `unsolvable`. Its honest twins `r03-g19-cx-swap` and `r03-g19-cx-repeat` return `unsolvable` with 10- and 4-entry
   certificates that the checker accepts with count 0.
3. **The contrast skips a toggle that still synchronizes.** `r03-g19-cx-still` (proposal; 4 schedules; model
   fingerprint `c7c62cb29408f8ddf9be2085068c36925687be918505d62cb1b89553aeea9c05`): width 9, loop 2, horizon 9, window
   [3, 7], budget 4; one pendulum at pivot 4, amplitude 3, offset −2 (at 2), direction −1, mark 2; empty start holds.
   The start is `unsynced` (the bob is at 2 only at ticks 0 and 2). Three schedules synchronize: `-|0` (`synced:3`),
   `0|-` (`synced:4`) and `0|0` (`synced:3`, the bob held on its mark). The solver returns `solved` in 1 toggle (p0
   s1; 3 solutions, work 7, 4 certificate entries). At the target, p0 s0 gives `0|0`, which still synchronizes, so
   the contrast is p0 s1 with `unsynced`. A contrast that took the first listed toggle would report a toggle that is
   no rejection case. From the start `0|0` the solver returns `trivial` with 0 toggles and no contrast (nil): both
   toggles still synchronize.

## Rejection as a duplicate

The feature is rejected in any of these cases:

- `PendulumTimeglassCore` already has a solver;
- it would add a second search, certificate, cheapest-solution keeper, contrast loop, fingerprint chain, replay loop,
  breadth-first loop or hold-bit arithmetic beside the shared pieces, or a private copy of `CheapestDialSearch.run`;
- it would add a second judgement, run, contact test or decided-pendulum rule beside the run's `firstViolation`,
  `violates`, `physicalJudge`, `moves` and `applied`.

None of these holds (checked 2026-12-25: `PendulumTimeglassCore` holds the level, run, play and puzzle only, and no
type named `PendulumTimeglassSolver`, `TimeglassSolverError`, `TimeglassSolverResult`, `TimeglassWitness`,
`TimeglassContrast` or `PendulumTimeglassReplay` exists under `Packages/`).

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass; the simulator package tests of the Core pass with the replay digest on both runtimes (iOS 27.2
  and 26.5), each with run-check evidence.
- The API baseline is unchanged in VisualCore; the documented-API check passes; every R03-G19-01 pin is unchanged.
- The local mirror of CI group c of `round03-host-tests` (which holds `PendulumTimeglass`) passes within its 540 s
  limit; past 80 % (432 s) the heaviest stored-curriculum game of group c moves to group d rather than a test being
  shortened (plan §CI group timing).
- The reference regression passes in two chunks, and the gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/PendulumTimeglass/Core/PendulumTimeglassSolver.swift`: the search, the witness, the
  contrast, the results and the errors.
- `Packages/ExperiencesRound03/PendulumTimeglass/Core/PendulumTimeglassReplay.swift`: the replay digest, the witness
  actions, the witness and certificate checkers, and the R03-F07 parts.
- Edit: `PendulumTimeglassPuzzle.swift` gets `isBoard(_:)` (FR-R03G1902-007).
- Tests: `PendulumTimeglassSolverTests.swift` and `PendulumTimeglassReplayTests.swift` in
  `PendulumTimeglass/CoreTests/` (the two proposed counterexample levels and the 20 seeded levels as literals).
- `README.md` and `docs/automatedtesting.md`: the new files and tests, updated with the gate record.

## Assumptions

- The search keeps one judgement per whole-loop depth (at most four, clarify Q2) inside its `violated` closure;
  this changes the cost, never the work count or the result (the plan measures the time on the host).
- Curriculum caps, such as the toggle bands per world and the budget slack, are R03-G19-03's rules, not solver limits.
- The model values above are predictions; the tests that pin them are written in this feature and are the only
  evidence. A value pinned "RECORD" prints and records an issue until two host runs agree.
- **Traceability:** builds on R03-G19-01 (the level, run, play and puzzle contract; pass 2026-12-25), on R03-G03-02
  (the shared search, certificate and chain; pass 2026-12-04), on R03-G06-02 (the shared replay loop; pass
  2026-12-05), on R03-G07-02 (the shared keeper and contrast search; pass 2026-12-06) and on R03-G11-02 (the lifted
  search-and-keep step; pass 2026-12-25). Its shape follows the prior two completions of this phase, R03-G17-02
  (Photon Orchard, the same lifted step over rings) and R03-G18-02 (Wavefront Weaver, whose breadth-first step is not
  needed here).
- **Source provenance:** `docs/archive/planning/rounds/round3.md` lines 20273–21337 (the Pendulum Timeglass design
  from line 20273: "Shift timelines to synchronize three moving pendulum shadows", state[k + 1] = F(state[k],
  actions[k]) with a snapshot every 120 ticks, the solver basis "bounded time-expanded search with cycle
  memoization", a machine-checkable win witness, rejection cases and a replay hash equal across launches; the
  R03-G19-02 prompt at line 20428); `docs/catalog/experience-catalog.json` (R03-G19); Auto-Creator.md section 9.1,
  the R03-G19 card.
