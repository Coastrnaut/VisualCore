# Feature Specification: R03-G18-02 — Wavefront Weaver: deterministic solver, proof and replay

**Feature Branch**: `r03-g18-02-deterministic-solver-proof-and-repl` (spec directory only; work on `main`)

**Created**: 2026-12-25

**Status**: Draft

**Ledger gate**: R03-G18-02 (migration ledger, game feature of experience R03-G18) · FR-R03G1802-###,
SC-R03G1802-###, T-R03G1802-###

**Input**: the archived R03-G18-02 `/speckit-specify` prompt (round3.md line 19363) with the canonical overrides of the
invocation. Feature contract: "Make solver produce machine-checkable win witness and rejection cases; replay hash equal
across process launches." Math foundation: u(t) = Σ Aᵢ sin(ωᵢ t + φᵢ) with quantized frequency ratios and phases.
Solver basis: "bounded integer-frequency enumeration + adaptive swept-segment collision".

Canonical overrides:

- **Packaging (ADR-0009).** This feature extends `WavefrontWeaverCore` in `Packages/ExperiencesRound03` (R03-G18-01,
  pass 2026-12-24) and adds no app target, bundle identifier, scheme or store listing. Entitlement is the shared
  premium purchase (UA-F08). Levels and their curriculum are R03-G18-03's work. This feature works on any valid level,
  including the ten fixed levels of R03-G18-01's tests.
- **Device-only items:** none (pure logic). **Owner-only items:** none. No device work before ImplementationLock-100.
- **Faster gates.** Started on 2026-12-25 while R03-G17-02's CI mirror runs; nothing here depends on it.
- **Shared features used (all committed):**
  - R03-G03-02 (`ProductSearch`, `ProductRefutation`, `RefutationChecker`, `FingerprintChain` in
    VisualCoreSimulation): the enumeration of placements, its certificate and the chain under the replay digest.
  - R03-G12-02 (`PuzzleShortestPath.search(_:from:budget:isGoal:)`): the breadth-first shortest move list over any
    `PuzzleRules`, with `found`, `exhausted` and `unfinished` outcomes.
  - R03-G07-02 (`PuzzleContrast`): the contrast search.
  - R03-G06-02 (`PuzzleReplay`): the replay digest of a play over actions and the state a `PuzzleRules` reaches by a
    move list.
  - R03-F07 (`LevelWitness`, `LevelPipeline`): the witness is shaped so that R03-G18-03 can store it.
  - R02-F23 (`PuzzleValidator`): an independent check of small levels through `WavefrontWeaverPuzzle`.
  - R03-G18-01: the level (`WavefrontWeaverLevel`, `WeaveState`, `startState`, `cells`, `movableSources`,
    `tunableSources`, `maxBudget` 60), the field (`WavefrontWeaverField.domainSizes`, `state(_:values:)`,
    `constraintCount` 3, `firstViolation(_:prefix:)`, `violates(_:prefix:constraint:)`, `judge`, `physicalJudge`,
    `moves`, `applied`, `sourceID(_:source:)`, `source(_:id:)`), the play (`WavefrontWeaverPlay`,
    `WavefrontWeaverAction`, `ActionRejected`, `fingerprint`) and the puzzle contract (`WavefrontWeaverPuzzle`, `Move`
    = `WeaveMove`).
- **Reuse (owner ruling of 2026-12-03).** Every piece above is used unchanged. The judgement the enumeration needs
  exists in the field (R03-G18-01): `firstViolation` judges only the sources a prefix decides, so it is sound on
  prefixes and exact on a full value vector (constraint 0 a decided source on a rock or on another decided source's
  cell, 1 a target some decided source reaches out of phase, 2 a forbidden cell every source reaches in phase). This is
  the source's "bounded integer-frequency enumeration": phases and the wave number are integers on a ring of 12, and a
  prefix whose decided sources already miss a target is a dead end. The source's "swept-segment collision" is the
  lattice step rule: a source moves one cell along an axis only into a free cell (no rock, no other source, inside the
  lattice), exactly `WavefrontWeaverField.moves`. No second judge, no private breadth-first loop, no private contrast
  loop and no new shared step is written.
- **Why not the ring search of R03-G15 … G17.** In those games every control is a dial, so the fewest moves to a
  setting are a sum of ring distances and `CheapestDialSearch.run` finds the cheapest setting. Here a source walks
  across a lattice around rocks and other sources, so the fewest moves depend on the order of the walks; the cost is a
  breadth-first move count. The result shape follows Neon Mosaic Route (R03-G12-02, pass 2026-12-25), whose swaps have
  the same property: a placement count with a certificate, then the shortest move list, with a `stranded` result when
  solutions exist but none is reachable.

## Product meaning

For any level, the solver answers whether the sources can be walked and their phases turned so that every target cell
is a bright node and no forbidden cell is. If they can, it returns:

- the woven state a player reaches with the fewest moves and turns, and the moves themselves;
- how many placements (cells and phases of the free sources) weave the level, and whether that placement is unique.

It also returns two things a checker can verify without trusting the solver. The first is a proof of the placement
count, including that no other placement weaves. The second is one tempting wrong move from the solution that the
field rejects, with its reason. A level whose weaving placements all lie where the sources cannot walk is reported as
stranded, not as solved or impossible. Replaying any list of actions gives a hash that is the same in every process and
on every platform.

## Clarifications

### Session 2026-12-25 (specify; decisions recorded autonomously)

1. **Two steps over one budget.** The enumeration runs `ProductSearch.run` over `WavefrontWeaverField.domainSizes`
   (per source in order: its cell index if movable, domain the cell count, x fastest; then its phase if tunable,
   domain 12) with `firstViolation` at every prefix, the root included; it counts every weaving placement and keeps
   the refutation as the certificate (at most 65,536 entries, else nil). If at least one placement weaves, the
   breadth-first step runs `PuzzleShortestPath.search` over `WavefrontWeaverPuzzle` from the start with the goal
   `physicalJudge == woven` (not `isSolved`, which a flagged level never meets).
2. **Work.** Work is the enumeration's nodes (the root and every single assignment) plus the states the breadth-first
   step discovered (the start included). One budget bounds the sum: the enumeration gets the whole budget, the
   breadth-first step the rest; a rest of 0 gives `undecided(work:)` without calling it.
3. **Result order.** An unfinished enumeration gives `undecided(work:)`; no weaving placement gives
   `unsolvable(work:certificate:)`; then the breadth-first step: `found` with no moves → `trivial`, `found` →
   `solved`, `exhausted` → `stranded(solutionCount:reachable:work:certificate:)` (`reachable`: the states the
   breadth-first step discovered, the start included), `unfinished` → `undecided`.
4. **The witness.** The target is the first woven state the breadth-first step discovers; the moves are the
   lexicographically first shortest move list (by index in each state's move list). The witness carries the target,
   moves, solution count, enumeration work, discovered states, contrast, certificate and `contradictsFlag` (the level's
   `certifiedImpossible` on a solved or trivial result).
5. **The contrast** is `PuzzleContrast.first(WavefrontWeaverPuzzle(level:), from: target)` with `physicalJudge`'s
   failing judgement. Every allowed move from a woven state un-weaves some target: a step changes a source's distance
   to every target by exactly 1, so its arrival there shifts by 12 / λ (1 … 6, never 0 mod 12), and a turn shifts it by
   1. The contrast is therefore always the first listed move, and it is nil only when the target allows no move at all.
6. **Re-check.** The target is judged again by `physicalJudge`; should it not weave, the solver answers `undecided`
   rather than a witness it cannot back.

### Session 2026-12-25 (clarify; resolved autonomously from the committed code)

Facts read first (read-only): `PuzzleShortestPath.search` is generic over any `PuzzleRules` with a `Hashable` state;
`WeaveState` holds two arrays (`positions: [GridPoint]`, `phases: [Int]`); `WavefrontWeaverPuzzle` has `moves(in:)`,
`apply(_:to:)` and `isSolved(_:)` and no board rule; `WavefrontWeaverPlay(level:)`, `apply(_:) -> Result<Outcome,
ActionRejected>` and `fingerprint` exist; `ActionRejected.Reason` has ten cases; `RefutationChecker.verify(_:violates:
solves:)` is how the R03-G15 … G17 replays check certificates.

- Q: Does any shared VisualCore piece change for this solver? → A: No. `ProductSearch`, `PuzzleShortestPath`,
  `PuzzleContrast`, `PuzzleReplay`, `RefutationChecker` and `FingerprintChain` are used unchanged; the API baseline
  gains no VisualCore line. (Rejected: a game-specific breadth-first loop; a lifted "enumerate then walk" step, which
  only one other game, Neon Mosaic Route, would share and which already composes the same two calls.)
- Q: How is a breadth-first state held, and how much memory may the step use? → A: As one packed `UInt64` per state in
  an internal `PackedWeavePuzzle` (per source in order, its cell index in 6 bits and its phase in 4 bits; at most 40
  bits), whose `moves` and `apply` decode, delegate to `WavefrontWeaverField.moves` and `applied` and encode, so its
  moves are the same `WeaveMove`s in the same order as `WavefrontWeaverPuzzle.moves(in:)`. Memory is one state and one
  parent record per discovered state (about 40 bytes); at the default budget of 4,000,000 that bounds the step near
  160 MB, measured once on the host. (Rejected: `WeaveState` keys, two heap arrays per state, several times larger.)
- Q: What does the certificate checker judge? → A: Through `RefutationChecker.verify`: the domain sizes must equal
  `WavefrontWeaverField.domainSizes(level)` (else refused as a size error before any entry); a dead end must satisfy
  `WavefrontWeaverField.violates(level, prefix:, constraint:)` for its named constraint; a solution must be a full
  vector inside the domains whose `state(_:values:)` exists and whose `firstViolation` is nil. It never calls the
  solver and returns the proven count.
- Q: What exactly is a board, and in which order is a start refused? → A: `WavefrontWeaverPuzzle.isBoard(_:)` is true
  exactly when the state has one position and one phase per source, every position is inside the lattice, on no rock
  and distinct from the others, every phase is 0 … 11, every anchored source stands on its start cell and every locked
  source holds its start phase. The solver checks the budget (1 … 100,000,000, `.budget`) first and then the board
  (`.start("board")`), both before any work.
- Q: How is the replay digest formed, which actions are pinned, and where is the anchored-source refusal shown? → A:
  `PuzzleReplay.digest` over a fresh `WavefrontWeaverPlay(level:)`, each action applied with its result ignored and
  the play's `fingerprint` hashed before the first action and after each one. The pinned list is the 23 actions of
  §Model predictions on `r03-g18-fx-small` (9 of the 10 refusal reasons); `anchoredSource` is shown by a separate
  check on `r03-g18-line` (move s0 +x at tick 0 is refused, the fingerprint unchanged), not in the pinned digest.
  Witness actions: move i → `.move(source: sourceID, axis: axis.rawValue, tick: i)` or `.turn(source: sourceID,
  direction: ±1, tick: i)` for i = 1 … n, then `.commit(tick: n + 1)`.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every solvable level has a shortest, checkable witness (Priority: P1)

A level designer (R03-G18-03) or the hint system (R03-G18-07) asks the solver about a level and gets the fewest moves
and turns that weave it, plus the solution count.

**Why this priority**: every later Wavefront Weaver feature (curriculum, hints, tutorial) depends on it.

**Independent Test**: on every small level, compare with an independent breadth-first search and enumeration.

**Acceptance Scenarios**:

1. **Given** `r03-g18-fx-small`, **When** it is solved from its start, **Then** the result is `solved` with 4 moves
   (s1 +y, s1 +y, s1 +1, s1 +1), target sources at (0, 0, 1) and (2, 2, 0) with phases 4 and 0 (R03-G18-01's
   `fxSolution`), 1 solution, enumeration work 253 and 227 discovered states.
2. **Given** `r03-g18-line`, **When** it is solved, **Then** the result is `solved` with 4 turns s0 +1 (the anchored
   source's phase 0 → 4; turning −1 eight times is longer).
3. **Given** any witness, **When** its moves are applied one by one by `WavefrontWeaverPuzzle.apply` from the start,
   **Then** each is accepted and the last state is the target.

### User Story 2 - The search is bounded and fails closed (Priority: P1)

The solver never runs unbounded and never answers wrongly when it runs out of work.

**Why this priority**: the curriculum compiler runs it on thousands of drafts.

**Independent Test**: budget cases on the fixed levels; refusals of invalid input.

**Acceptance Scenarios**:

1. **Given** `r03-g18-fx-small` and budget 479, **When** it is solved, **Then** the result is `undecided(work: 479)`;
   with budget 480 it is `solved` with work 480; with budget 253 `undecided(work: 253)`; with budget 100
   `undecided(work: 100)`.
2. **Given** budget 0, budget 100,000,001 or a start that is not a board, **When** the solver is called, **Then** it
   throws `WeaveSolverError` with reason code `r3-g18.solver` before any work (budget checked first).

### User Story 3 - Uniqueness and impossibility are proven, not asserted (Priority: P1)

Every count comes with a certificate that an independent checker accepts.

**Why this priority**: R03-G18-03 must not ship a level whose uniqueness or impossibility was only claimed.

**Independent Test**: the checker accepts every certificate of the small levels and refuses tampered ones.

**Acceptance Scenarios**:

1. **Given** `r03-g18-tall`, `r03-g18-slab`, `r03-g18-cube` and `r03-g18-cx-parity`, **When** they are solved,
   **Then** each is `unsolvable` and its certificate proves count 0.
2. **Given** `r03-g18-duo` (14 weaving placements), **When** its certificate is checked, **Then** it proves 14.

### User Story 4 - Each level carries a rejection case (Priority: P1)

The witness names one wrong move from the solution and why the field rejects it.

**Why this priority**: hints and the tutorial show the player what goes wrong.

**Independent Test**: the contrast's reason equals the physical judgement after it, and the play's commit agrees.

**Acceptance Scenarios**:

1. **Given** `r03-g18-fx-small`'s witness, **When** the contrast is read, **Then** it is s0 +x with `unwoven:0,1,2:`.
2. **Given** a solved witness within budget, **When** the play replays the moves, the contrast and a commit, **Then**
   the commit fails with exactly the contrast's reason.

### User Story 5 - Replays hash identically across launches and platforms (Priority: P2)

A recorded play gives the same digest in every process on the host and both simulators.

**Why this priority**: regression evidence and saved replays rely on it.

**Independent Test**: a pinned digest of a fixed 23-action list on fx-small.

**Acceptance Scenarios**:

1. **Given** the 23-action list of §Model predictions, **When** it is replayed, **Then** each action's acceptance or
   refusal, state and steps equal the list and the digest equals the pinned value on host, iOS 27.2 and iOS 26.5.

### Edge Cases

- **Stranded.** Weaving placements exist but none is reachable: `stranded` with the solution count, the reachable
  count and the certificate (`r03-g18-cx-strand`).
- **A dishonest flag.** A solvable level flagged `certifiedImpossible`: `solved` with `contradictsFlag` true
  (`r03-g18-cx-flag`).
- **A witness over the level budget.** The solver still reports it; the checker's play replay fails it
  (`r03-g18-cx-tight`).
- **A start that is not a board:** wrong list lengths, a cell outside the lattice, on a rock or shared with another
  source, a phase outside 0 … 11, an anchored source moved or a locked phase turned: refused before work.
- **A trivial start:** a board start that already weaves gives `trivial` with 0 moves (1 discovered state).
- **A huge level:** up to 4 sources on 64 cells give 768⁴ placements; the budget, not the level size, bounds the
  work, and an unfinished search answers `undecided`.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G1802-001**: The enumeration MUST visit the variables of `domainSizes` depth first in order with values in
  ascending order (odometer order), through the shared `ProductSearch.run`, asking `firstViolation` at every prefix.
- **FR-R03G1802-002**: The enumeration MUST be exact and sound: it ends a branch only where `firstViolation` reports a
  decided failure and counts every weaving placement once.
- **FR-R03G1802-003**: The witness MUST be the shortest move list from the start to a woven state, found by the shared
  `PuzzleShortestPath.search` over `WavefrontWeaverPuzzle` with the goal `physicalJudge == woven`, the
  lexicographically first among equals.
- **FR-R03G1802-004**: Every witness move MUST be accepted by `WavefrontWeaverPuzzle.apply` in order, ending at the
  target.
- **FR-R03G1802-005**: Work MUST be the enumeration's nodes plus the discovered states, bounded by one budget
  (clarification 2), and an exhausted budget MUST give `undecided(work:)` with the work spent.
- **FR-R03G1802-006**: Results MUST be `solved(witness)`, `trivial(witness)`, `stranded(solutionCount:reachable:work:
  certificate:)`, `unsolvable(work:certificate:)` or `undecided(work:)` in the order of clarification 3.
- **FR-R03G1802-007**: The puzzle MUST expose a board rule (`WavefrontWeaverPuzzle.isBoard`): one cell and one phase
  per source, every cell inside the lattice, on no rock and distinct, every phase 0 … 11, anchored sources at their
  start cells and locked sources at their start phases; the solver MUST refuse any other start before work, after
  the budget check (clarify Q4).
- **FR-R03G1802-008**: A solved or trivial witness MUST carry the contrast of clarification 5, or nil when the target
  allows no move.
- **FR-R03G1802-009**: A witness checker MUST re-verify a witness using only the public rules: the start is the level's
  start, the puzzle accepts every move, the target is reached and weaves physically; and the play over the witness
  actions plus a commit ends `solved` exactly when the moves fit the level budget and the level is not flagged.
- **FR-R03G1802-010**: A replay digest MUST hash the play's fingerprint before the first action and after each action
  through the shared `PuzzleReplay` and `FingerprintChain`, refused actions included.
- **FR-R03G1802-011**: Every input MUST be validated before any work: a budget outside 1 … 100,000,000 or a start that
  is not a board is refused with a typed `ReasonCodedError` (reason code `r3-g18.solver`).
- **FR-R03G1802-012**: The witness MUST convert to the R03-F07 shape (solution moves, shortest, explored), and
  `PuzzleValidator.certify` MUST agree with it on small levels (valid, shortest equal to the move count).

### Input schema (proposal)

| Field | Type | Rule |
|---|---|---|
| `level` | `WavefrontWeaverLevel` | any valid level (R03-G18-01) |
| `start` | `WeaveState` | a board of the level (FR-R03G1802-007); default the level's start |
| `budget` | integer | work budget, 1 … 100,000,000; default 4,000,000 |
| `actions` (replay) | `[WavefrontWeaverAction]` | any list; refused actions are recorded as unchanged states |
| `witness` (checker) | solver witness | checked against the level's start only |
| `certificate` (checker) | `ProductRefutation` | checked against the level alone; domain sizes of `domainSizes` |

### Key Entities

- **Witness**: the target state, the moves, the solution count, the enumeration work, the discovered states, the
  contrast, the certificate and the flag contradiction.
- **Contrast**: one puzzle move from the target and the judgement it earns.
- **Certificate**: the shared refutation over the placement domains (cell count per movable source, 12 per tunable
  source).
- **Replay digest**: the fingerprint chain over a play.

## Success Criteria *(mandatory)*

- **SC-R03G1802-001**: For every R03-G18-01 fixed level, the three counterexamples and 20 small seeded levels, the
  verdict, move count, solution count, enumeration work, discovered states and certificate size equal the independent
  model (§Model predictions), and the move count equals an independent breadth-first search.
- **SC-R03G1802-002**: The enumeration's solution count equals a plain enumeration of every placement on 100% of the
  small levels. A small level has at most 65,536 placements (the product of `domainSizes`): every fixed level but
  `r03-g18-cube` (589,824), the three counterexamples and the 20 seeded levels (at most 1,728 each).
- **SC-R03G1802-003**: The budget is honoured at the boundaries of User Story 2, with the reported work equal to the
  counted nodes and states; budgets 0 and 100,000,001 are refused.
- **SC-R03G1802-004**: Every certificate of the small levels is accepted and proves the model's count; 3 tampered
  certificates are refused.
- **SC-R03G1802-005**: On every solved level the contrast is the first listed move from the target, its reason equals
  the physical judgement there, and on every witness within budget the play commit after it reports that reason.
- **SC-R03G1802-006**: The replay digest of the fixed 23-action list matches a pinned value on 3 of 3 platforms (host,
  iOS 27.2 and 26.5 simulators), and one changed action changes it.
- **SC-R03G1802-007**: `PuzzleValidator.certify` agrees with the solver (valid, shortest equal to the move count) on
  every small solvable level with a unique placement that is not flagged.
- **SC-R03G1802-008**: The three counterexamples are reported exactly as written, every R03-G18-01 pin is unchanged,
  and the API baseline gains no VisualCore line.

## Model predictions

Computed on 2026-12-25 by an independent Python model of the R03-G18-01 rules and the two steps (a recursive
enumeration with the field's prefix rule and a breadth-first search in the puzzle's move order). Moves are written
`s<k> <axis>` (+x x, +y y, +z z, −x X, −y Y, −z Z) or `s<k> ±1`. Work = enumeration nodes + discovered states.

| Level | Result | Moves | Solutions | Enum. work | States | Cert. entries | Contrast |
|---|---|---|---|---|---|---|---|
| fx-small | solved | s1 y, s1 y, s1 +1, s1 +1 | 1 | 253 | 227 | 233 | s0 x `unwoven:0,1,2:` |
| cx-parity | unsolvable | — | 0 | 40 | — | 36 | — |
| cx-coherence | solved | s1 −1 | 1 | 25 | 5 | 23 | s0 +1 `unwoven:0:` |
| cx-wrap | solved | s0 −1 | 1 | 13 | 3 | 12 | s0 +1 `unwoven:0:` |
| line | solved | s0 +1 ×4 | 1 | 13 | 8 | 12 | s0 +1 `unwoven:0:` |
| tall | unsolvable | — | 0 | 5 | — | 4 | — |
| slab | unsolvable | — | 0 | 157 | — | 144 | — |
| duo | solved | s0 y, s0 +1 ×3, s1 X, s1 Z, s1 +1 | 14 | 1,405 | 3,512 | 1,291 | s0 x `unwoven:0,1:` |
| cube | unsolvable | — | 0 | 13 | — | 12 | — |
| line-long | solved | as line | 1 | 13 | 8 | 12 | as line |

`duo`'s target has sources at (0, 1, 0) and (1, 2, 0) with phases 8 and 8. The 20 seeded levels `r03-g18-sf-01 … 20`
(seed 1802, three of every four drawn from a hidden woven state) give 8 unsolvable, 5 unique and 7 with several
placements; their table is in research.md.

**Replay list on fx-small** (budget 10; s0 locked):

| # | Action | Expected |
|---|---|---|
| 1 | undo t0 | nothingToUndo |
| 2 | redo t0 | nothingToRedo |
| 3 | move s2 +x t1 | unknownSource |
| 4 | move s1 axis 6 t1 | badDirection |
| 5 | turn s0 +1 t1 | lockedPhase |
| 6 | move s0 +y t1 | blockedCell (rock at (0, 1, 1)) |
| 7 | move s1 +y t1 | accepted, 1 step |
| 8 | move s1 +y t1 | staleTick |
| 9 | commit t2 | failedCommit `unwoven:0,1,2:` |
| 10 – 12 | move s1 +y t3, turn s1 +1 t4, t5 | 4 steps, woven (`fxSolution`), not committed |
| 13 – 18 | turn s1 +1, −1 three times, t6 … t11 | 10 steps, phase 0 |
| 19 | turn s1 +1 t12 | budgetExhausted |
| 20 | undo t13 | 9 steps, phase 1 |
| 21 | redo t14 | 10 steps, phase 0 |
| 22 | commit t15 | solved |
| 23 | move s1 +x t16 | levelEnded |

fx-small has no anchored source, so `anchoredSource` is shown on `r03-g18-line` (move s0 +x t0 is refused).

## Replay, invalid actions, UI and limits

- **Replay strategy:** the solver is a pure function of level, start and budget. The replay digest is pinned on the
  host and both simulators, so it is equal across process launches.
- **Invalid action:** an invalid request is refused with a typed error and nothing is computed. Invalid play actions
  keep R03-G18-01's ten typed rejections and cues; the replay digest records the unchanged state after each one.
- **Impossible states:** a start that is not a board is refused before any work; a target that does not weave
  physically is answered `undecided`, never a wrong witness.
- **UI behaviour:** none in this feature. Hints (R03-G18-07) will use the witness and the contrast.
- **Code-only art acceptance:** this feature draws nothing. GL screenshots captured from the renderer start with the
  scene and look features (R03-G18-04 and R03-G18-05).
- **Limits:** default budget 4,000,000; certificates up to 65,536 entries; every test class runs in under 30 seconds
  locally (measured, not asserted on CI).

## Counterexamples (real cases the solver must catch)

All three were checked by the independent model on 2026-12-25; the tests repeat it.

1. **Stranded, not impossible.** `r03-g18-cx-strand` (proposal): a 3 × 1 × 1 lattice, wavelength 12, one source at
   (0, 0, 0) with phase 0 locked, a rock at (1, 0, 0), a target at (2, 0, 0), budget 10. The only weaving placement is
   the source on the target cell (distance 0, arrival 0), behind the rock. A solver that reported `unsolvable` would
   discard a placement that exists; one that reported `solved` would promise an unreachable state. The result must be
   `stranded(solutionCount: 1, reachable: 1, work: 5)` with a 3-entry certificate.
2. **A dishonest impossibility flag.** `r03-g18-cx-flag` (proposal): `r03-g18-cx-wrap`'s data with
   `certifiedImpossible` true. The play's commit says `impossible`, but the physical search must return `solved` in
   1 turn (s0 −1) with `contradictsFlag` true, so that R03-G18-03 refuses the level. A solver that trusted the flag
   would report `unsolvable`.
3. **A witness longer than the budget.** `r03-g18-cx-tight` (proposal): `r03-g18-line`'s data with budget 3. The
   solver returns its 4-turn witness, but the checker must refuse it: the play spends its 3 steps and refuses the
   fourth turn (`budgetExhausted`). A checker that replayed the puzzle alone would accept it.

## Rejection as a duplicate

The feature is rejected in any of these cases:

- `WavefrontWeaverCore` already has a solver;
- it would add a second enumeration, certificate, breadth-first loop, contrast loop, fingerprint chain or replay loop
  beside the shared pieces;
- it would add a second judgement, arrival rule or move rule beside the field's `firstViolation`, `violates`,
  `physicalJudge`, `moves` and `applied`.

None of these holds (checked 2026-12-25: `WavefrontWeaverCore` holds the level, field, play and puzzle only).

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass; the simulator tests pass with the replay digest on both runtimes.
- The API baseline is unchanged in VisualCore; every R03-G18-01 pin is unchanged.
- The reference regression passes in two chunks, and the gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/WavefrontWeaver/Core/WavefrontWeaverSolver.swift`: the enumeration, the breadth-first
  step, the witness, the contrast, the results and the errors.
- `Packages/ExperiencesRound03/WavefrontWeaver/Core/WavefrontWeaverReplay.swift`: the replay digest, the witness
  actions, the witness and certificate checkers, and the R03-F07 parts.
- Edit: `WavefrontWeaverPuzzle.swift` gets `isBoard(_:)` (FR-R03G1802-007).
- Tests: `WavefrontWeaverSolverTests.swift` and `WavefrontWeaverReplayTests.swift` in `WavefrontWeaver/CoreTests/`.

## Assumptions

- The breadth-first step's memory is one packed state and one parent record per discovered state (clarify Q2); the
  default budget of 4,000,000 bounds it near 160 MB (the plan gives the arithmetic). The largest fixture needs 3,512
  states.
- Curriculum caps, such as move bands per world and budget slack, are R03-G18-03's rules, not solver limits.
- **Traceability:** builds on R03-G18-01 (the level, field, play and puzzle contract; pass 2026-12-24), on R03-G03-02
  (the shared enumeration, certificate and chain; pass 2026-12-04), on R03-G06-02 (the shared replay loop; pass
  2026-12-05), on R03-G07-02 (the shared contrast search; pass 2026-12-06) and on R03-G12-02 (the lifted breadth-first
  step and the stranded result; pass 2026-12-25).
- **Source provenance:** round3.md (the Wavefront Weaver design: place wave sources so peak interference draws a
  target contour, u(t) = Σ Aᵢ sin(ωᵢ t + φᵢ) with quantized frequency ratios and phases, the solver basis "bounded
  integer-frequency enumeration + adaptive swept-segment collision", a machine-checkable win witness, rejection cases
  and a replay hash equal across launches).
