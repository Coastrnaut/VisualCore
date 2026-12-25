# Feature Specification: R03-G17-02 — Photon Orchard: deterministic solver, proof and replay

**Feature Branch**: `r03-g17-02-deterministic-solver-proof-and-repl` (spec directory only; work on `main`)

**Created**: 2026-12-25

**Status**: Draft

**Ledger gate**: R03-G17-02 (migration ledger, game feature of experience R03-G17) · FR-R03G1702-###,
SC-R03G1702-###, T-R03G1702-###

**Input**: the archived R03-G17-02 `/speckit-specify` prompt (round3.md line 18298) with the canonical overrides of the
invocation. Feature contract: "Make solver produce machine-checkable win witness and rejection cases; replay hash equal
across process launches." Math foundation: a discrete hue index h in Z₁₂ and the edge transfer h_next = (h + δ) mod 12,
with a secondary glyph code. Solver basis: "constraint propagation + backtracking with uniqueness proof".

Canonical overrides:

- **Packaging (ADR-0009).** This feature extends `PhotonOrchardCore` in `Packages/ExperiencesRound03` (R03-G17-01, pass
  2026-12-24) and adds no app target, bundle identifier, scheme or store listing. Entitlement is the shared premium
  purchase (UA-F08). Levels and their curriculum are R03-G17-03's work. This feature works on any valid level,
  including the ten fixed levels of R03-G17-01's tests.
- **Device-only items:** none (pure logic). **Owner-only items:** none. No device work before ImplementationLock-100.
- **Faster gates.** Started on 2026-12-25 while R03-G16-02's agents draft its solver and replay; nothing here depends
  on them.
- **Shared features used (all committed):**
  - R03-G03-02 (`ProductSearch`, `ProductRefutation`, `RefutationChecker`, `FingerprintChain` in
    VisualCoreSimulation): the search, its certificate and the chain under the replay digest.
  - R03-G07-02 (`CheapestSolution`, `PuzzleContrast`): the keeper of the cheapest solution and the contrast search.
  - R03-G11-02 (`CheapestDialSearch.run(sizes:start:wraps:budget:keepLimit:violated:)`): the lifted search-and-keep
    step over rings and lines (`RingTurns.costRows` and `RingTurns.steps` with `wraps`).
  - R03-G06-02 (`PuzzleReplay`): the replay digest of a play over actions and the state a `PuzzleRules` reaches by a
    move list.
  - R03-F07 (`LevelWitness`, `LevelPipeline`): the witness is shaped so that R03-G17-03 can store it.
  - R02-F23 (`PuzzleValidator`): an independent check of small levels through `PhotonOrchardPuzzle`.
  - R03-G17-01: the level (`PhotonOrchardLevel`, `PhotonSetting`, `turnablePrisms`, `startSetting`, `settingCount`,
    `maxTurnable` 4, `maxBudget` 60), the field (`PhotonOrchardField.variables`, `domainSize` 6, `setting(_:values:)`,
    `constraintCount` 3, `firstViolation(_:prefix:)`, `violates(_:prefix:constraint:)`, `judge`, `physicalJudge`,
    `turns`, `turned`, `prismID(_:control:)`, `control(_:id:)`), the play (`PhotonOrchardPlay`,
    `PhotonOrchardAction`, `Outcome`, `fingerprint`) and the puzzle contract (`PhotonOrchardPuzzle`, `Move` = the
    shared `DialTurn`).
- **Reuse (owner ruling of 2026-12-03).** Every piece above is used unchanged. The judgement the search needs exists in
  the field (R03-G17-01): `firstViolation` judges only the beams a prefix decides (a beam whose path meets no
  turnable prism that the prefix leaves unfixed), so it is sound on prefixes and exact on a full value vector
  (constraint 0 a lost beam, 1 a beam reaching a fruit with the wrong hue, 2 a dark fruit once every beam is
  decided). This is the source's "constraint propagation + backtracking": a prefix whose decided beams already fail is
  a dead end and its subtree is never visited. Every prism direction is a ring of 6 (+x, +y, +z, −x, −y, −z, wrapping
  −z ↔ +x), so the step count is `RingTurns` arithmetic with `wraps` true for every entry, and the whole
  search-and-keep body is the lifted `CheapestDialSearch.run`. No second judge, no private keeper, no private
  contrast loop and no new shared step is written.
- **Model:** R03-G16-02 (Color Vaults' solver over rings of 12 with a prefix-sound judgement, in progress the same day)
  and R03-G15-02 (Interference Orchard's solver, pass 2026-12-25) supply the result shape: a witness of fewest moves, a
  refutation certificate as the uniqueness proof, a contrast and a replay digest.

## Product meaning

For any level, the solver answers whether the turnable prisms can be pointed so that every fruit is lit by beams of
its own hue only, no beam is lost (out of the orchard, into a leaf, into an emitter or round a loop) and no fruit stays
dark. If they can, it returns:

- the setting a player reaches with the fewest prism turns, and the turns themselves;
- how many settings solve the level, and whether the solving setting is unique.

It also returns two things a checker can verify without trusting the solver. The first is a proof of the solution
count, including that no other setting solves. The second is one tempting wrong turn from the solution that the field
rejects, with its reason. Replaying any list of actions gives a hash that is the same in every process and on every
platform.

## Clarifications

### Session 2026-12-25 (specify; decisions recorded autonomously)

- Q: What are the search entries and their values? → A: One entry per turnable prism, in
  `PhotonOrchardField.variables(level)` order (the turnable prisms ascending, R03-G17-01), each 6 values (domain index
  = direction 0 … 5, a ring). A level has 1 … 4 turnable prisms, so 1 … 4 entries and at most 6⁴ = 1,296 settings. A
  full entry vector is the field's value vector itself, and `setting(level, values:)` turns it into a setting with the
  pinned prisms at their level directions. (Proposal.)
- Q: What are the constraints, and how does a branch end? → A: The field's own numbering (R03-G17-01): constraint 0 a
  lost beam, 1 a wrong hue at a fruit, 2 a dark fruit (`constraintCount` 3). `violated(prefix)` is
  `firstViolation(level, prefix:)` on every prefix, the root included: only decided beams are judged, so a dead end
  never cuts a solution, and on a full prefix it is nil exactly when the setting solves. A beam that meets pinned
  prisms only is decided at the root, so a level can be refuted with one node. The judgement is the physical one
  (`certifiedImpossible` plays no part), so the search proves or disproves the flag.
- Q: Which cost does the witness minimise? → A: The **move count**: per turnable prism, the distance on the 6-step
  direction ring (0 … 3). Every turn changes one direction by one step and turns of different prisms commute, so the
  count is the fewest moves of the level. Ties go to the fewest changed entries, then to the first entry vector in
  odometer order, exactly as `CheapestSolution` keeps them inside `CheapestDialSearch.run`. The tests check the count
  against `PuzzleValidator` and a breadth-first count on small levels.
- Q: In which order are the witness turns listed? → A: Entry by entry in search order (`RingTurns.steps`): prism by
  prism ascending, each by `RingTurns.plan` (+1 on a tie at distance 3), as `DialTurn(control: k, direction: ±1)` with
  k the prism index. The puzzle accepts every one. On `r03-g17-fx-small` this is R03-G17-01's pinned `fxWitness`
  (p0 −1 twice, p1 +1 twice, p2 −1).
- Q: What is the proof? → A: The shared `ProductRefutation` of the search over the entry domains (6 per turnable
  prism). The checker's judgements come from the field's public rules only: "does this prefix violate constraint c" is
  `violates(level, prefix:, constraint: c)`; "is this full vector solved" is `setting(level, values:)` existing and
  `firstViolation` nil. The certificate is kept up to 2,048 entries (2¹¹ ≥ 1,296, the most leaves any legal level can
  have, so every legal level keeps its proof). Past that the result keeps its verdict and counts, and
  `certificate: nil` says the proof was not kept.
- Q: Which wrong turn is the rejection case? → A: `PuzzleContrast.first(PhotonOrchardPuzzle(level:), from: target,
  reason:)` with the reason the physical judgement of the turned setting: the first move of the puzzle's fixed order
  (each turnable prism in order: +1, −1) whose setting does not solve, with that judgement (`unripe(dark:, bruised:,
  lost:)`). The result says there is no contrast (nil) when every move from the target still solves.
- Q: Which existing levels show an impossibility proof? → A: R03-G17-01's `r03-g17-cx-twin` (6 settings, flagged
  `certifiedImpossible`: two beams of different hues always meet one fruit) and the four flagged geometry fixtures
  `r03-g17-tall`, `-slab`, `-duo` and `-cube`, whose beams over pinned prisms already fail at the root. The solver
  must return `unsolvable` with a certificate the checker accepts with count 0, which proves each flag honest.
- Q: Which start settings does the solver accept? → A: Exactly the boards of the level: one direction 0 … 5 per prism
  and every pinned prism at its level direction. A new public `PhotonOrchardPuzzle.isBoard(_:)` (proposal) states the
  rule; the play's settings and every setting the puzzle reaches from the start are boards. Verification always
  starts from the level's start setting; a solve from another start serves queries only, such as hints.
- Q: What are the public names and errors? → A: Mirroring R03-G16-02 (proposal):
  - `PhotonOrchardSolver.solve(_:start:budget:) throws(OrchardSolverError) -> OrchardSolverResult`, with
    `defaultBudget` 4,000,000, `maxBudget` 100,000,000 and `certificateLimit` 2,048;
  - `OrchardSolverError.budget(Int)` and `.start(String)`, reason code `r3-g17.solver`, budget checked first;
  - `OrchardSolverResult`: `solved(OrchardWitness)`, `trivial(OrchardWitness)`, `unsolvable(work:certificate:)`,
    `undecided(work:)`;
  - `OrchardWitness` (`target`, `moves`, `changedEntries`, `solutionCount`, `work`, `contrast`, `certificate`,
    `contradictsFlag`, plus the computed `moveCount` and `isUnique`) and `OrchardContrast(move:reason:)`, with
    `contrast` nil when there is none;
  - `PhotonOrchardReplay`: `digest(_:actions:)`, `actions(for:in:)`, `verify(_:witness:)`, `verifyCertificate(_:_:)`
    and `pipelineParts(_:)`.
- Q: How are witness turns played, given the move budget and the impossibility flag? → A:
  `PhotonOrchardReplay.actions(for:)` turns move i (0-based) into `.turn(prism: prismID(level, control:
  move.control), direction: move.direction, tick: i + 1)` (prism ids `p<k>`), then `.commit(tick: n + 1)`. The play
  ends `solved` exactly when n ≤ the level budget and the level is not `certifiedImpossible`; past the budget the play
  refuses turn n + 1 with `budgetExhausted`, and a `certifiedImpossible` level ends its commit `impossible`. `verify`
  returns false in both cases, while the puzzle check of the moves (`PuzzleReplay.replayed` reaching the target,
  `physicalJudge` solved) still runs. `contradictsFlag` is true exactly for a solved or trivial result on a
  `certifiedImpossible` level.
- Q: Which categories of the prompt do not apply? → A: Camera and gesture timing, geometry, normals, shading,
  persistence, the level catalog, renderer fallback paths and D3 resource caps belong to R03-G17-03 … 08 and the device
  campaign; this feature is pure CPU logic with no stored state. Its only resource bounds are the work budget and the
  certificate limit, both fixed above. The secondary glyph code is a presentation of the hue and plays no part in the
  search.

### Session 2026-12-25 (clarify; resolved autonomously from the committed code)

The answers below were read from the committed sources: `CheapestDialSearch.run(sizes:start:wraps:budget:keepLimit:
violated:) throws(ProductSearchError) -> CheapestDialOutcome?`; `ProductSearch.run` (the budget checked, the work
counted and `violated` called on every node, the root included); `RefutationChecker.verify(_:violates:solves:)`;
`PuzzleContrast.first(_:from:reason:)`; `PuzzleReplay.digest(from:actions:apply:fingerprint:)` and
`replayed(_:moves:from:)`; the model `InterferenceOrchardSolver` / `InterferenceOrchardReplay` (R03-G15-02); and in
`PhotonOrchardCore`: `PhotonOrchardLevel.turnablePrisms`, `startSetting`, `settingCount`, the `startSolved` load rule;
`PhotonOrchardField.variables` (= `turnablePrisms`), `domainSize` (6, public), `setting(_:values:) -> PhotonSetting?`
(nil unless one value 0 … 5 per variable), `firstViolation(_:prefix:) -> Int?` and `violates(_:prefix:constraint:)
-> Bool` (pinned prisms known from the start; a prefix value outside 0 … 5 leaves its prism unknown; only beams whose
walk meets known prisms only are judged; a dark fruit only once every beam is decided), `physicalJudge`, `turns`,
`turned` (nil for a control outside the prisms, a pinned prism, a direction other than ±1 or a setting without one
direction per prism; a stored direction is read through `RingTurns.wrapped` modulo 6), `prismID(_:control:)` (`p<k>`,
pinned included), `control(_:id:)`; `PhotonOrchardPuzzle` (`moves(in:)`, `apply(_:to:)`, `isSolved(_:)` = `judge`
solved, so never on a `certifiedImpossible` level; no board rule yet); `PhotonOrchardAction.turn(prism:direction:
tick:)`, `.undo`, `.redo`, `.restart`, `.commit`; `PhotonOrchardPlay(level:)`, `apply(_:) -> Result<Outcome,
ActionRejected>` (validation order levelEnded, staleTick, unknownPrism, badDirection, pinnedPrism, budgetExhausted,
then nothingToUndo / nothingToRedo; `Outcome.failedCommit(PhotonJudgement)`) and `fingerprint`.

- Q: Does any shared piece change? → A: No. `CheapestDialSearch.run` takes a size and a `wraps` entry per dial, so one
  call with sizes 6 and `wraps` all true computes the ring cost rows (0 … 3) and steps. Rejected: a private
  composition (the reuse rule), a propagation step of its own (the field's decided-beam rule already prunes), and
  lifting a "ring adapter" into VisualCore (the adapters differ in their level, setting and judgement types; each is a
  few lines over the shared step).
- Q: How does the search call the field, and how is a start turned into entry indices? → A: `violated(prefix)` is
  `PhotonOrchardField.firstViolation(level, prefix: prefix)` on every prefix, the root included; the prefix values are
  the directions themselves (domain index = direction), so no conversion is made. The start indices are
  `start.directions[k]` for each turnable prism k in `variables(level)` order, read directly from a board, so no lookup
  can fail. A nil from `run` (impossible for a board) is answered `undecided(work: 0)`.
- Q: What does the certificate checker judge? → A: `violates(prefix, c)` is `PhotonOrchardField.violates(level,
  prefix:, constraint: c)` on every prefix (the same prefix-sound judgement the search used, so a dead end above the
  leaves is accepted exactly when its decided beams fail); `solves(entries)` holds exactly when the count equals the
  number of turnable prisms, every entry lies in 0 … 5, `setting(level, values:)` exists and `firstViolation` of the
  full vector is nil. A certificate whose domain sizes are not 6 once per turnable prism is refused before any check.
  Rejected: a second, solver-private judgement.
- Q: What is a board, and in which order is a start refused? → A: `PhotonOrchardPuzzle.isBoard(_ setting:) -> Bool`
  (proposal): exactly one direction per prism (the count equals the prism count), every direction 0 … 5, and every
  pinned prism at its level direction. The budget is checked first (`.budget(n)`), then `isBoard` (`.start("board")`).
  Before a witness is built the kept setting is judged again by `firstViolation` and by `physicalJudge`; a
  disagreement is answered `undecided`, never a wrong witness. `PuzzleValidator` is used only on levels that are not
  `certifiedImpossible` (its solved test is the puzzle's `isSolved`, which honours the flag). Rejected: accepting a
  stored direction outside 0 … 5 that `turned` would read modulo 6 (a start must be a setting the play can hold).
- Q: How is the replay digest formed, which actions are pinned, and which level shows "no contrast"? → A:
  `PuzzleReplay.digest(from: PhotonOrchardPlay(level:), actions:, apply:, fingerprint:)` with `apply` calling
  `PhotonOrchardPlay.apply` and ignoring its result, and `fingerprint` the play's `fingerprint`; SHA-256 lowercase hex
  (64 characters). The pinned list is the 21 actions of §Model predictions on `r03-g17-fx-small`, which reach every
  refusal reason of the play (eight), a failed commit, an accepted undo, the solving commit and `levelEnded`. The
  digest is printed on the first run, pinned, and must agree on the second run and both simulators; action 6 with −1
  changes it. `pipelineParts(_:)` returns the witness moves, the move count and the work (the R03-F07 `LevelWitness`
  parts). The no-contrast level is `r03-g17-cx-still` of §Counterexamples, solved from its solving start (prism 0 at
  +x; +y and −z also solve).
- Not applicable here (owner delegation): camera and gesture timing, geometry, normals, shading, persistence, the
  level catalog, renderer fallback paths and D3 resource caps (R03-G17-03 … 08 and the device campaign).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every solvable level has a minimal, checkable witness (Priority: P1)

The engineer asks the solver for a level's witness. Within a work budget, the solver searches the prism directions and
returns the target setting, the turn list from the start of minimal length, and the number of solving settings. A
checker replays the turns through the play, commits, and confirms `solved` without using the solver.

**Why this priority**: the curriculum (R03-G17-03) and the hints (R03-G17-07) need a proven solution for every level.

**Independent Test**: on every R03-G17-01 fixed level and on at least 20 small seeded levels, every witness within the
level budget replays to `solved` (not `certifiedImpossible`), and its move count and solution count equal an
independent brute force over all settings judged with the public judgement only. Its move count equals
`PuzzleValidator`'s shortest solution.

**Acceptance Scenarios**:

1. **Given** the fixture `r03-g17-fx-small` (216 settings, budget 10, prism 3 pinned, start directions 3, 0, 0, 3),
   **When** the solver runs, **Then** the target is directions 1, 2, 5 for prisms 0, 1, 2 (R03-G17-01's
   `fxSolution` 1, 2, 5, 3), the turns are R03-G17-01's pinned `fxWitness` (5 turns), the solution count is 1 and the
   turns, played and committed, end in `solved`.
2. **Given** `r03-g17-cx-stop` (6 settings, 1 solves), **When** the solver runs, **Then** it returns `solved` with
   3 turns (p0 +1 three times, from direction 1 to 4; distance 3 is a tie and +1 wins).
3. **Given** a level with no solving setting, **Then** the solver returns `unsolvable` with the work spent and a
   certificate, never a wrong witness.

### User Story 2 - The search is bounded, prunes soundly and fails closed (Priority: P1)

The search never runs unbounded. Its work budget is counted in visited search nodes. A prefix whose decided beams
already fail ends its branch; every full setting that is visited is judged exactly. A search that would exceed the
budget returns `undecided` with the work spent; it is never reported as solvable or unsolvable on partial evidence.

**Why this priority**: an unbounded or unsound search could ship an unsolvable level, hide a solution or hang the
compiler.

**Independent Test**: a level that needs more work than a small budget returns `undecided`, and with an ample budget it
returns its result; the reported work equals the counted nodes (§Model predictions). On every small level the search
and a plain enumeration of every setting give identical witness, counts and verdict.

### User Story 3 - Uniqueness and impossibility are proven, not asserted (Priority: P1)

Every decided level within the certificate limit gets a refutation certificate in its result. The shared checker
re-verifies it from the level alone and confirms the solution count: 1 for a unique level, 0 for an unsolvable one such
as `r03-g17-cx-twin`.

**Why this priority**: a claimed unique or impossible level that is not is a defect a player can meet.

**Independent Test**: every certificate of the small levels is accepted and its count equals the brute force; three
tampered certificates are refused (a dead end that is a solution, a gap, and a listed solution that does not solve).

### User Story 4 - Each level carries a rejection case (Priority: P1)

For a solvable level the solver returns one contrasting turn from the witness target. The field judges it as not
solving and the solver gives the reason a commit would report (the fruits left dark, the fruits bruised by a wrong hue
and the beams lost), so that tests and hints can show "this nearly ripens the orchard, but…".

**Why this priority**: the feature contract asks for rejection cases next to every witness.

**Independent Test**: for each solvable fixture with witness turns + 1 ≤ budget that is not `certifiedImpossible`,
play the witness, then the contrast, then commit: the outcome is exactly the failed commit with the reported reason. On
every other fixture the reason equals the physical judgement of the contrast setting.

### User Story 5 - Replays hash identically across launches and platforms (Priority: P2)

Any action list replayed on a level gives a replay digest: the shared fingerprint chain over the play state before the
first action and after each action, through `PuzzleReplay`. The digest is the same in every process launch and on
every platform, and a changed action changes it.

**Why this priority**: replays back the curriculum's witness files and the regression suites; P2 because the kernel's
fingerprints are already pinned.

**Independent Test**: the digest of a fixed 21-action list on `r03-g17-fx-small` equals a pinned constant on the host
and both simulators, and one changed action gives a different digest.

### Edge Cases

- **The start already solves:** R03-G17-01 refuses such a level at load (`r3-g17.startSolved`), so `trivial` arises
  only when the solver is given another start (a hint query from a solving board). The result then has 0 turns and a
  contrast when one exists.
- **Ties:** clarification 3 decides them: move count, then changed entries, then odometer order
  (`r03-g17-cx-still`, where directions 1 and 5 both cost 2 turns from 3 and direction 1 is kept).
- **A direction half way round** (distance 3): `RingTurns.plan` turns +1, so the witness is fixed (`r03-g17-cx-stop`).
- **Wrap-around of the direction:** the cheapest way from −x (3) to +x (0) is three turns either way, and from 0 to 5
  is −1 once, never +1 five times (`r03-g17-line`: p0 −1 once, from +y to +x).
- **A dead end at the root:** a level whose beams over pinned prisms fail before any prism is fixed ends after one
  node, with a one-entry certificate (`r03-g17-tall`, `-slab`, `-duo`, `-cube`).
- **Pruning never cuts a solution:** an undecided beam is not judged, whatever the start shows (counterexample 1).
- **No turnable prism:** R03-G17-01 refuses such a level at load (1 … 4 prisms turnable), so the search always has
  1 … 4 entries.
- **A flagged but solvable level:** the loader does not check `certifiedImpossible`; the solver searches anyway and
  returns the witness with `contradictsFlag` true (counterexample 2).
- **A witness longer than the level budget:** the solver reports the true minimum; the play refuses the turn after the
  budget with `budgetExhausted`, so the witness checker returns false and R03-G17-03 must give such a level a larger
  budget or refuse it. No R03-G17-01 fixed level is such a level, so the tests name one: `r03-g17-cx-tight`
  (proposal), the data of `r03-g17-cx-stop` with budget 2, whose 3-turn witness the play refuses at turn 3.
- **Work budget limits:** a budget of 0 or below, or above 100,000,000, is refused. The default is 4,000,000 nodes,
  which covers every legal level: with 4 turnable prisms the search visits at most 1 + 6 + 36 + 216 + 1,296 = 1,555
  nodes.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G1702-001**: The solver MUST search the entries of clarification 1 depth first in entry order with values in
  ascending order (odometer order), through the shared `CheapestDialSearch.run` (and so `ProductSearch`), with `wraps`
  true for every entry.
- **FR-R03G1702-002**: The search MUST be exact and sound: it ends a branch only where `firstViolation` of the prefix
  reports a decided failure, judges every full entry vector it reaches, and counts every solving setting.
- **FR-R03G1702-003**: The witness MUST minimise the move count of clarification 3 from the start (ring distance per
  prism), with ties broken by fewest changed entries and then the first entry vector in odometer order.
- **FR-R03G1702-004**: The witness MUST list its turns as puzzle moves in the order of clarification 4, and every turn
  MUST be accepted by `PhotonOrchardPuzzle.apply`.
- **FR-R03G1702-005**: The solver MUST be bounded by a work budget counted in visited search nodes (the root and every
  prefix extended), and MUST return `undecided(work:)` when the budget runs out before the search ends.
- **FR-R03G1702-006**: Results MUST be `solved(witness)`, `trivial(witness)`, `unsolvable(work:, certificate:)` or
  `undecided(work:)`; the witness carries the target, moves, changed entries, solution count, work, contrast,
  certificate and `contradictsFlag` (clarification 9).
- **FR-R03G1702-007**: The puzzle MUST expose the board rule of clarification 8 (`PhotonOrchardPuzzle.isBoard`), and
  the solver MUST refuse a start that is not a board before any work.
- **FR-R03G1702-008**: For a solved or trivial witness the solver MUST report the contrast of clarification 6 through
  the shared `PuzzleContrast`, or no contrast (nil) when none exists.
- **FR-R03G1702-009**: A witness checker MUST re-verify a witness from the level's start setting using only the public
  rules: the puzzle accepts every turn, the target is reached and `physicalJudge` is `solved`; and the play over the
  witness actions plus a commit ends `solved` exactly when the turns fit the level budget and the level is not
  `certifiedImpossible`.
- **FR-R03G1702-010**: A replay digest MUST hash the play's state fingerprint before the first action and after each
  action through the shared `PuzzleReplay` and `FingerprintChain`, refused actions included (their state is
  unchanged).
- **FR-R03G1702-011**: Every input MUST be validated before any work: a work budget outside 1 … 100,000,000 or a start
  that is not a board is refused with a typed `ReasonCodedError` (reason code `r3-g17.solver`).
- **FR-R03G1702-012**: The witness MUST convert to the R03-F07 shape (solution moves, shortest, explored), and
  `PuzzleValidator.certify` MUST agree with it on small levels (valid, shortest equal to the move count).

### Input schema (proposal)

| Field | Type | Rule |
|---|---|---|
| `level` | `PhotonOrchardLevel` | any valid level (R03-G17-01) |
| `start` | `PhotonSetting` | a board of the level (clarification 8); default the level's start |
| `budget` | integer | work budget in nodes, 1 … 100,000,000; default 4,000,000 |
| `actions` (replay) | `[PhotonOrchardAction]` | any list; refused actions are recorded as unchanged states |
| `witness` (checker) | solver witness | checked against the level's start only |
| `certificate` (checker) | `ProductRefutation` | checked against the level alone; domain size 6 per turnable prism |

### Key Entities

- **Witness**: the target setting, the turns, the changed entries, the solution count, the work, the contrast, the
  certificate and the flag contradiction.
- **Contrast**: one puzzle move from the target and the judgement it earns.
- **Certificate**: the shared refutation over the prism domains (6 per turnable prism).
- **Replay digest**: the fingerprint chain over a play.

## Success Criteria *(mandatory)*

- **SC-R03G1702-001**: For every R03-G17-01 fixed level and at least 20 small seeded levels (each at most 1,296
  settings), the verdict, move count and solution count equal an independent brute force, and every witness within its
  level budget passes the checker. The predictions of the independent model for the fixed levels are listed in §Model
  predictions.
- **SC-R03G1702-002**: The search equals a plain enumeration of every setting on 100% of the small levels.
- **SC-R03G1702-003**: The budget is honoured: a fixed level returns `undecided` at a budget below its need and its
  result at the default, with the reported work equal to the counted nodes; budgets 0 and 100,000,001 are refused.
- **SC-R03G1702-004**: Every certificate of the small levels is accepted and proves the brute-force count; 3 tampered
  certificates are refused.
- **SC-R03G1702-005**: Every reported contrast's reason equals the physical judgement of the contrast setting; on every
  eligible fixture the play commit after the contrast reports exactly that reason; `r03-g17-cx-still` solved from its
  solving start (prism 0 at +x) has no contrast (nil).
- **SC-R03G1702-006**: The replay digest of a fixed 21-action list matches a pinned value on 3 of 3 platforms (host,
  iOS 27.2 and 26.5 simulators), and one changed action changes it.
- **SC-R03G1702-007**: `PuzzleValidator.certify` agrees with the solver (valid, shortest equal to the move count) on
  every small solvable level with a unique solution, and the move count equals a breadth-first move count.
- **SC-R03G1702-008**: The three counterexamples below are reported exactly as written, every R03-G17-01 pin is
  unchanged, and the API baseline gains no VisualCore line (no shared code changes).

## Model predictions

An independent Python model of the committed R03-G17-01 rules and of the shared search was built in the scratchpad on
2026-12-25 (its own lattice walk, prism shifts, beam ends, decided-beam rule and judgement text). It reproduces
R03-G17-01's start judgements of the ten fixed levels and the fixture's `fxSolution` and `fxWitness`, and its solution
counts agree with a plain enumeration of every setting. Its node count follows `ProductSearch`: the budget is checked,
the work counted and the prefix judged on every pass, the root included; a dead end or a full setting does not
descend. Predictions for the fixed levels (default start and budget; "p0 −1" is a turn of prism 0; dead ends by
constraint 0 lost beam, 1 wrong hue, 2 dark fruit; judgements as `unripe:dark:bruised:lost`):

| Level | Verdict | Moves / budget | Solutions | Work | Certificate entries (dead ends) | Target | Turns | Contrast |
|---|---|---|---|---|---|---|---|---|
| `r03-g17-fx-small` | solved | 5 / 10 | 1 | 19 | 16 (0: 13, 1: 2) | 1, 2, 5 | p0 −1 ×2, p1 +1 ×2, p2 −1 | p0 +1, `unripe:0::0` |
| `r03-g17-cx-twin` | unsolvable | — / 6 | 0 | 7 | 6 (0: 5, 1: 1) | — | — | — |
| `r03-g17-cx-stop` | solved | 3 / 6 | 1 | 7 | 6 (0: 5) | 4 | p0 +1 ×3 | p0 +1, `unripe:1::1` |
| `r03-g17-cx-loop` | solved | 2 / 6 | 1 | 7 | 6 (0: 5) | 0 | p0 +1 ×2 | p0 +1, `unripe:::0` |
| `r03-g17-line` | solved | 1 / 5 | 1 | 7 | 6 (0: 5) | 0 | p0 −1 | p0 +1, `unripe:0::0` |
| `r03-g17-tall` | unsolvable | — / 8 | 0 | 1 | 1 (1: 1) | — | — | — |
| `r03-g17-slab` | unsolvable | — / 12 | 0 | 1 | 1 (0: 1) | — | — | — |
| `r03-g17-duo` | unsolvable | — / 20 | 0 | 1 | 1 (0: 1) | — | — | — |
| `r03-g17-cube` | unsolvable | — / 60 | 0 | 1 | 1 (0: 1) | — | — | — |
| `r03-g17-line-long` | solved | 1 / 60 | 1 | 7 | 6 (0: 5) | 0 | p0 −1 | p0 +1, `unripe:0::0` |

(— means no witness; targets list the turnable prisms' directions in prism order.) Every unsolvable fixed level
carries `certifiedImpossible`, so each flag is proven honest. The pruning is what the source calls constraint
propagation: `r03-g17-fx-small` is decided in 19 nodes against the 259 of a plain enumeration, and `r03-g17-cube`
(4 turnable prisms, 1,296 settings) in 1 node against 1,555.

A seeded set of 20 small levels (`r03-g17-sf-01` … `-20`, seed 1702; three of every four built round a hidden
solving setting, budget = moves + 0 … 6) gives 5 unsolvable, 6 with several solutions and 9 unique levels in the
model; the table goes to research.md at plan time and the tests compare every row with their own brute force.

The proposed 21-action replay list on `r03-g17-fx-small` (budget 10, prism 3 pinned, start directions 3, 0, 0, 3),
with each action's expected result from the model:
1. undo t0 → nothingToUndo; 2. redo t0 → nothingToRedo; 3. turn p3 +1 t1 → pinnedPrism; 4. turn p4 +1 t1 →
unknownPrism; 5. turn p0 +2 t1 → badDirection; 6. turn p0 +1 t1 → accepted (1 move, prism 0 at 4); 7. turn p1 +1 t1 →
staleTick; 8. commit t2 → failedCommit `unripe:1:0:0`; 9 … 14. turn p0 −1 three times, p1 +1 twice, p2 −1 at
t3 … t8 → accepted (7 moves, the solving setting `fxSolution`); 15 … 17. turn p1 +1, p1 −1, p1 +1 at t9 … t11 →
accepted (10 moves, prism 1 at 3); 18. turn p1 −1 t12 → budgetExhausted; 19. undo t13 → accepted (9 moves, back at
the solving setting); 20. commit t14 → solved; 21. turn p0 +1 t15 → levelEnded. Every refusal reason of the play
(eight) appears once. The digest is printed on the first run, pinned, and must agree on the second run and both
simulators; one changed action (action 6 with −1) changes it. Accepted redo and restart are pinned by R03-G17-01's
play tests.

## Replay, invalid actions, UI and limits

- **Replay strategy:** the solver is a pure function of level, start and budget. The replay digest is pinned on the
  host and both simulators, so it is equal across process launches.
- **Invalid action:** an invalid request is refused with a typed error and nothing is computed. Invalid play actions
  keep R03-G17-01's typed rejections and cues (`unknownPrism`, `badDirection`, `pinnedPrism`, `budgetExhausted`,
  `staleTick`, `levelEnded`, `nothingToUndo`, `nothingToRedo`); the replay digest records the unchanged state after
  each one.
- **Impossible states:** a start that is not a board (a direction outside 0 … 5, a wrong count, a pinned prism moved)
  is refused before any work; a kept setting that the field and the physical judgement disagree on is answered
  `undecided`, never a wrong witness.
- **UI behaviour:** none in this feature. Hints (R03-G17-07) will use the witness and the contrast.
- **Code-only art acceptance:** this feature draws nothing. GL screenshots captured from the renderer start with the
  scene and look features (R03-G17-04 and R03-G17-05).
- **Limits:** default work budget 4,000,000 nodes; certificates up to 2,048 entries; every test class runs in under
  30 seconds locally (measured, not asserted on CI).

## Counterexamples (real cases the solver must catch)

All three were checked by the independent model's enumeration of every setting on 2026-12-25; the tests repeat it.

1. **Pruning judges decided beams only.** `r03-g17-cx-loop` (R03-G17-01's counterexample; 6 settings): at the start
   beam 0 runs round a loop through prism 0 and is lost (`unripe:::0`). A solver that judged the root with the start
   direction of the unfixed prism would end the search after one node and report `unsolvable`. The solver must return
   `solved` in 2 turns (p0 +1 twice, to +x; 1 solution, work 7, 6 certificate entries) with contrast p0 +1,
   `unripe:::0`.
2. **A dishonest impossibility flag.** `r03-g17-cx-flag` (proposal; 6 settings): the data of `r03-g17-cx-stop` with
   `certifiedImpossible` true. The play's commit says `impossible` at every setting, but the physical search must
   return `solved` in 3 turns (p0 +1 three times, to direction 4; 1 solution, work 7) with `contradictsFlag` true, so
   that R03-G17-03 refuses the level. A solver that trusted the flag, or judged with `judge` instead of the physical
   judgement, would report `unsolvable`. Its honest twin `r03-g17-cx-twin` returns `unsolvable` with a 6-entry
   certificate (5 lost, 1 wrong hue) that the checker accepts with count 0.
3. **The contrast skips a move that still solves.** `r03-g17-cx-spare` (proposal; 36 settings): a 4 × 3 × 1 orchard,
   emitter at (2, 1, 0) facing +y with hue 8, prism 0 at (0, 0, 0) (shift 2, start +z, turnable, off every beam),
   prism 1 at (2, 2, 0) (shift 11, start −z, turnable), prism 2 at (1, 0, 0) (shift 0, +z, pinned), fruit at
   (1, 2, 0) with target hue 7, leaf at (3, 1, 0), budget 8. The start reads `unripe:0::0` (the beam leaves through
   −z); prism 1 at −x solves whatever prism 0 shows (6 solutions). The solver returns `solved` in 2 turns (p1 −1
   twice, to −x; work 43, 36 certificate entries). At the target p0 +1 and p0 −1 still solve, so the contrast is
   p1 +1 with `unripe:0::0` (the beam turned −y runs back into its emitter). A contrast that took the first listed
   move would report a turn that is no rejection case. The no-contrast level is `r03-g17-cx-still` (proposal;
   6 settings): emitter at (0, 1, 1) facing +x with hue 0, prism 0 at (1, 1, 1) turnable (start −x), four pinned
   prisms routing +y and −z back round to the fruit at (2, 1, 1) with target hue 0; directions +x, +y and −z solve
   (3 solutions). From the start the solver returns `solved` in 2 turns (p0 −1 twice, to +y; direction −z also costs
   2 and comes later in odometer order); from the solving start +x it returns `trivial` with 0 turns and no contrast.

## Rejection as a duplicate

The feature is rejected in any of these cases:

- `PhotonOrchardCore` already has a solver;
- it would add a second search, certificate, cheapest-solution keeper, contrast loop, fingerprint chain, replay loop or
  ring arithmetic beside the shared pieces, or a private copy of `CheapestDialSearch.run`;
- it would add a second judgement, beam trace, hue shift or decided-beam rule beside the field's `firstViolation`,
  `violates` and `physicalJudge`.

None of these holds (checked 2026-12-25: `PhotonOrchardCore` holds the level, field, play and puzzle only).

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass; the simulator tests pass with the replay digest on both runtimes.
- The API baseline is unchanged in VisualCore; every R03-G17-01 pin is unchanged.
- The reference regression passes in two chunks, and the gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/PhotonOrchard/Core/PhotonOrchardSolver.swift`: the search, the witness, the turn order,
  the contrast, the results and the errors.
- `Packages/ExperiencesRound03/PhotonOrchard/Core/PhotonOrchardReplay.swift`: the replay digest, the witness actions,
  the witness and certificate checkers, and the R03-F07 parts.
- Edit: `PhotonOrchardPuzzle.swift` gets `isBoard(_:)` (FR-R03G1702-007).
- Tests: `PhotonOrchardSolverTests.swift` and `PhotonOrchardReplayTests.swift` in `PhotonOrchard/CoreTests/`.

## Assumptions

- Every board is reachable from every other board by legal turns (every direction wraps), so the move count of
  clarification 3 is the true fewest-moves distance; the tests check it against `PuzzleValidator` and a breadth-first
  count on small levels.
- Curriculum caps, such as move bands per world and budget slack, are R03-G17-03's rules, not solver limits.
- The certificate of a four-prism level lists at most 1,296 entries; its memory is bounded by arithmetic in the plan
  and the size is measured once on the host, not asserted on CI.
- **Traceability:** builds on R03-G17-01 (the level, field, play and puzzle contract; pass 2026-12-24), on R03-G03-02
  (the shared search, certificate and chain; pass 2026-12-04), on R03-G06-02 (the shared replay loop; pass
  2026-12-05), on R03-G07-02 (the shared keeper and contrast search; pass 2026-12-06), on R03-G11-02 (the lifted
  search-and-keep step; pass 2026-12-25) and on R03-G15-02 (the latest passed solver of the same shape of result; pass
  2026-12-25).
- **Source provenance:** round3.md (the Photon Orchard design: route colored beams to ripen fruit in a 3D glass
  orchard, hue index h in Z₁₂ with the edge transfer h_next = (h + δ) mod 12 and a secondary glyph code, the solver
  basis "constraint propagation + backtracking with uniqueness proof", a machine-checkable win witness, rejection cases
  and a replay hash equal across launches).
