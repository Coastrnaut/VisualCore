# Feature Specification: R03-G16-02 — Color Vaults: deterministic solver, proof and replay

**Feature Branch**: `r03-g16-02-deterministic-solver-proof-and-repl` (spec directory only; work on `main`)

**Created**: 2026-12-25

**Status**: Draft

**Ledger gate**: R03-G16-02 (migration ledger, game feature of experience R03-G16) · FR-R03G1602-###,
SC-R03G1602-###, T-R03G1602-###

**Input**: the archived R03-G16-02 `/speckit-specify` prompt (round3.md line 17233) with the canonical overrides of the
invocation. Feature contract: "Make solver produce machine-checkable win witness and rejection cases; replay hash equal
across process launches." Math foundation: a discrete hue index h in Z₁₂ and the edge transfer h_next = (h + δ) mod 12,
with a secondary glyph code. Solver basis: "constraint propagation + backtracking with uniqueness proof".

Canonical overrides:

- **Packaging (ADR-0009).** This feature extends `ColorVaultsCore` in `Packages/ExperiencesRound03` (R03-G16-01, pass
  2026-12-23) and adds no app target, bundle identifier, scheme or store listing. Entitlement is the shared premium
  purchase (UA-F08). Levels and their curriculum are R03-G16-03's work. This feature works on any valid level,
  including the ten fixed levels of R03-G16-01's tests.
- **Device-only items:** none (pure logic). **Owner-only items:** none. No device work before ImplementationLock-100.
- **Faster gates.** Started on 2026-12-25 while R03-G15-03's script tests and hosted CI run; nothing here depends on
  them.
- **Shared features used (all committed):**
  - R03-G03-02 (`ProductSearch`, `ProductRefutation`, `RefutationChecker`, `FingerprintChain` in
    VisualCoreSimulation): the search, its certificate and the chain under the replay digest.
  - R03-G07-02 (`CheapestSolution`, `PuzzleContrast`): the keeper of the cheapest solution and the contrast search.
  - R03-G11-02 (`CheapestDialSearch.run(sizes:start:wraps:budget:keepLimit:violated:)`): the lifted search-and-keep
    step over rings and lines (`RingTurns.costRows` and `RingTurns.steps` with `wraps`), already used unchanged by
    Spectrum Garden's solver (R03-G13-02) for rings of 12 with a judgement that is sound on prefixes.
  - R03-G06-02 (`PuzzleReplay`): the replay digest of a play over actions and the state a `PuzzleRules` reaches by a
    move list.
  - R03-F07 (`LevelWitness`, `LevelPipeline`): the witness is shaped so that R03-G16-03 can store it.
  - R02-F23 (`PuzzleValidator`): an independent check of small levels through `ColorVaultsPuzzle`.
  - R03-G16-01: the level (`ColorVaultsLevel`, `VaultSetting`, `turnableGates`, `startSetting`, `maxTurnable` 4), the
    field (`ColorVaultsField.variables`, `domainSize` 12, the ring of shifts, `setting(_:values:)`, `constraintCount`
    3, `firstViolation(_:prefix:)`, `violates(_:prefix:constraint:)`, `judge`, `physicalJudge`, `turns`, `turned`,
    `gateID(_:control:)`), the play (`ColorVaultsPlay`, `ColorVaultsAction`, `Outcome`,
    `fingerprint`) and the puzzle contract (`ColorVaultsPuzzle`, `Move` = the shared `DialTurn`).
- **Reuse (owner ruling of 2026-12-03).** Every piece above is used unchanged. The judgement the search needs exists in
  the field (R03-G16-01): `firstViolation` judges only the chambers a prefix decides (a chamber whose every turnable
  gate on its path from the outer vault is fixed), so it is sound on prefixes and exact on a full value vector (0 an
  astray hue target, 1 a leaking dark target, 2 a clash between two lit chambers of one hue behind one wall). This is
  the source's "constraint propagation + backtracking": a prefix whose decided chambers already fail is a dead end and
  its subtree is never visited. Every gate is a ring of 12 shifts, so the step count is `RingTurns` arithmetic with
  `wraps` true for every entry and the whole search-and-keep body is the lifted `CheapestDialSearch.run`. No second
  judge, no private keeper, no private contrast loop and no new shared step is written.
- **Model:** R03-G13-02 (Spectrum Garden's solver over rings of 12 with a prefix-sound judgement, pass 2026-12-25) and
  R03-G15-02 (Interference Orchard's solver, pass 2026-12-25) supply the result shape: a witness of fewest moves, a
  refutation certificate as the uniqueness proof, a contrast and a replay digest.

## Product meaning

For any level, the solver answers whether the shifts of the turnable gates can be set so that every hue target shows
its hue while lit, every dark target is dark and no wall joins two lit chambers of one hue. If they can, it returns:

- the setting a player reaches with the fewest gate turns, and the turns themselves;
- how many settings solve the level, and whether the solving setting is unique.

It also returns two things a checker can verify without trusting the solver. The first is a proof of the solution
count, including that no other setting solves. The second is one tempting wrong turn from the solution that the field
rejects, with its reason. Replaying any list of actions gives a hash that is the same in every process and on every
platform.

## Clarifications

### Session 2026-12-25 (specify; decisions recorded autonomously)

- Q: What are the search entries and their values? → A: One entry per turnable gate, in
  `ColorVaultsField.variables(level)` order (the turnable gates ascending, R03-G16-01), each 12 values (domain index =
  shift 0 … 11, a ring). A level has 1 … 4 turnable gates, so 1 … 4 entries and at most 12⁴ = 20,736 settings. A full
  entry vector is the field's value vector itself, and `setting(level, values:)` turns it into a setting with the pinned
  gates at their level values. (Proposal.)
- Q: What are the constraints, and how does a branch end? → A: The field's own numbering (R03-G16-01): constraint 0 an
  astray hue target, 1 a leaking dark target, 2 a clash (`constraintCount` 3). `violated(prefix)` is
  `firstViolation(level, prefix:)` on every prefix, the root included: only decided chambers are judged, so a dead end
  never cuts a solution, and on a full prefix it is nil exactly when the setting solves. A chamber behind pinned gates
  only is decided at the root, so a level can be refuted with one node. The judgement is the physical one
  (`certifiedImpossible` plays no part), so the search proves or disproves the flag.
- Q: Which cost does the witness minimise? → A: The **move count**: per turnable gate, the distance on the 12-step ring
  (0 … 6). Every turn changes one shift by one step and turns of different gates commute, so the count is the fewest
  moves of the level. Ties go to the fewest changed entries, then to the first entry vector in odometer order, exactly
  as `CheapestSolution` keeps them inside `CheapestDialSearch.run`. The tests check the count against
  `PuzzleValidator` and a breadth-first count on small levels.
- Q: In which order are the witness turns listed? → A: Entry by entry in search order (`RingTurns.steps`): gate by gate
  ascending, each by `RingTurns.plan` (+1 on a tie at distance 6), as `DialTurn(control: k, direction: ±1)` with k the
  gate's chamber index. The puzzle accepts every one. On `r03-g16-fx-small` this is R03-G16-01's pinned `fxWitness`
  (gate 2 −1 twice, then gate 3 −1 three times).
- Q: What is the proof? → A: The shared `ProductRefutation` of the search over the entry domains (12 per turnable gate).
  The checker's judgements come from the field's public rules only: "does this prefix violate constraint c" is
  `violates(level, prefix:, constraint: c)`; "is this full vector solved" is `setting(level, values:)` existing and
  `firstViolation` nil. The certificate is kept up to 32,768 entries (2¹⁵ ≥ 20,736, the most leaves any legal level can
  have, so every legal level keeps its proof). Past that the result keeps its verdict and counts, and
  `certificate: nil` says the proof was not kept.
- Q: Which wrong turn is the rejection case? → A: `PuzzleContrast.first(ColorVaultsPuzzle(level:), from: target,
  reason:)` with the reason the physical judgement of the turned setting: the first move of the puzzle's fixed order
  (each turnable gate in order: +1, −1) whose setting does not solve, with that judgement
  (`unmatched(astray:, leaks:, clashes:)`). The result says there is no contrast (nil) when every move from the target
  still solves.
- Q: Which existing level shows an impossibility proof? → A: counterexample 1 of R03-G16-01 (`r03-g16-cx-clash`): none
  of its 12 settings solves (11 leave chamber 3 astray, 1 makes it clash with the outer vault) and it carries
  `certifiedImpossible`. The solver must return `unsolvable` with a certificate the checker accepts with count 0, which
  proves the flag honest.
- Q: Which start settings does the solver accept? → A: Exactly the boards of the level: one shift 0 … 11 per chamber,
  shift 0 for the outer vault, every pinned gate at its level shift. A new public `ColorVaultsPuzzle.isBoard(_:)`
  (proposal) states the rule; the play's settings and every setting the puzzle reaches from the start are boards.
  Verification always starts from the level's start setting; a solve from another start serves queries only, such as
  hints.
- Q: What are the public names and errors? → A: Mirroring R03-G15-02 (proposal):
  - `ColorVaultsSolver.solve(_:start:budget:) throws(VaultSolverError) -> VaultSolverResult`, with `defaultBudget`
    4,000,000, `maxBudget` 100,000,000 and `certificateLimit` 32,768;
  - `VaultSolverError.budget(Int)` and `.start(String)`, reason code `r3-g16.solver`, budget checked first;
  - `VaultSolverResult`: `solved(VaultWitness)`, `trivial(VaultWitness)`, `unsolvable(work:certificate:)`,
    `undecided(work:)`;
  - `VaultWitness` (`target`, `moves`, `changedEntries`, `solutionCount`, `work`, `contrast`, `certificate`,
    `contradictsFlag`, plus the computed `moveCount` and `isUnique`) and `VaultContrast(move:reason:)`, with
    `contrast` nil when there is none;
  - `ColorVaultsReplay`: `digest(_:actions:)`, `actions(for:in:)`, `verify(_:witness:)`, `verifyCertificate(_:_:)`
    and `pipelineParts(_:)`.
- Q: How are witness turns played, given the move budget and the impossibility flag? → A:
  `ColorVaultsReplay.actions(for:)` turns move i (0-based) into `.turn(gate: gateID(level, control: move.control),
  direction: move.direction, tick: i + 1)` (gate ids `g<k>`), then `.commit(tick: n + 1)`. The play ends `solved`
  exactly when n ≤ the level budget and the level is not `certifiedImpossible`; past the budget the play refuses turn
  n + 1 with `budgetExhausted`, and a `certifiedImpossible` level ends its commit `impossible`. `verify` returns false
  in both cases, while the puzzle check of the moves (`PuzzleReplay.replayed` reaching the target, `physicalJudge`
  solved) still runs. `contradictsFlag` is true exactly for a solved or trivial result on a `certifiedImpossible` level.
- Q: Which categories of the prompt do not apply? → A: Camera and gesture timing, geometry, normals, shading,
  persistence, the level catalog, renderer fallback paths and D3 resource caps belong to R03-G16-03 … 08 and the device
  campaign; this feature is pure CPU logic with no stored state. Its only resource bounds are the work budget and the
  certificate limit, both fixed above. The secondary glyph code (`HueGlyph`) is a presentation of the hue and plays no
  part in the search.

### Session 2026-12-25 (clarify; resolved autonomously from the committed code)

The answers below were read from the committed sources: `CheapestDialSearch.run(sizes:start:wraps:budget:keepLimit:
violated:) throws(ProductSearchError) -> CheapestDialOutcome?` (`search`, `best`, `bestCost`, `bestChanged`, `steps`);
`ProductSearch.run` (the budget checked, the work counted and `violated` called on every node, the root included; a dead
end or a full setting does not descend); `RefutationChecker.verify(_:violates:solves:)`; `PuzzleContrast.first(_:from:
reason:)` (moves `apply` refuses are skipped; the reason closure decides what fails); `PuzzleReplay.digest(from:
actions:apply:fingerprint:)` and `replayed(_:moves:from:)`; the model `SpectrumGardenSolver` (R03-G13-02) and
`InterferenceOrchardSolver` / `InterferenceOrchardReplay` (R03-G15-02); and in `ColorVaultsCore`:
`ColorVaultsLevel.maxTurnable` (4), `turnableGates`, `startSetting` and the internal `hueSteps` (12);
`ColorVaultsField.variables`, `domainSize` (12, public), `setting(_:values:) -> VaultSetting?` (nil unless one value
0 … 11 per variable), `firstViolation(_:prefix:) -> Int?` and `violates(_:prefix:constraint:) -> Bool` (only decided
chambers judged; a prefix value outside 0 … 11 leaves its variable undecided), `physicalJudge`, `turns`, `turned` (nil
for chamber 0, a pinned gate or a setting without one shift per chamber), `gateID(_:control:) -> String?`;
`ColorVaultsPuzzle` (`moves(in:)`, `apply(_:to:)`, `isSolved(_:)` = `judge` solved, so never on a `certifiedImpossible`
level; no board rule yet); `ColorVaultsAction.turn(gate:direction:tick:)`, `.undo`, `.redo`, `.restart`, `.commit`;
`ColorVaultsPlay(level:)`, `apply(_:)` (validation order levelEnded, staleTick, unknownGate, badDirection, pinnedGate,
budgetExhausted, then nothingToUndo / nothingToRedo; `Outcome.failedCommit(VaultJudgement)`) and `fingerprint`.

- Q: Does any shared piece change? → A: No. `CheapestDialSearch.run` takes a `wraps` entry per dial, and Spectrum
  Garden's solver already calls it with rings of 12 and a judgement that is sound on prefixes, so one call with `wraps`
  all true computes the ring cost rows and steps. Rejected: a private composition (the reuse rule), a propagation step
  of its own (the field's decided-chamber rule already prunes), and lifting a "ring-only adapter" into VisualCore (the
  adapters differ in their level, setting and judgement types; each is a few lines over the shared step).
- Q: How does the search call the field, and how is a start turned into entry indices? → A: `violated(prefix)` is
  `ColorVaultsField.firstViolation(level, prefix: prefix)` on every prefix, the root included; the prefix values are the
  shifts themselves (domain index = shift), so no conversion is made. The start indices are `start.shifts[k]` for each
  turnable gate k in `variables(level)` order, read directly from a board, so no lookup can fail. A nil from `run`
  (impossible for a board) is answered `undecided(work: 0)`.
- Q: What does the certificate checker judge? → A: `violates(prefix, c)` is `ColorVaultsField.violates(level, prefix:,
  constraint: c)` on every prefix (the same prefix-sound judgement the search used, so a dead end above the leaves is
  accepted exactly when its decided chambers fail); `solves(entries)` holds exactly when the count equals the number of
  turnable gates, every entry lies in 0 … 11, `setting(level, values:)` exists and `firstViolation` of the full vector
  is nil. A certificate whose domain sizes are not 12 once per turnable gate is refused before any check. Rejected: a
  second, solver-private judgement.
- Q: What is a board, and in which order is a start refused? → A: `ColorVaultsPuzzle.isBoard(_ setting:) -> Bool`
  (proposal): exactly one shift per chamber (the count equals the chamber count), every shift 0 … 11, shift 0 for the
  outer vault, and every pinned gate at its level shift. The budget is checked first (`.budget(n)`), then `isBoard`
  (`.start("board")`). Before a witness is built the kept setting is judged again by `firstViolation` and by
  `physicalJudge`; a disagreement is answered `undecided`, never a wrong witness. `PuzzleValidator` is used only on
  levels that are not `certifiedImpossible` (its solved test is the puzzle's `isSolved`, which honours the flag).
  Rejected: accepting a short setting that the field's internal `normalized` would fill from the level (a start must be
  a setting the play can hold).
- Q: How is the replay digest formed, which actions are pinned, and which level shows "no contrast"? → A:
  `PuzzleReplay.digest(from: ColorVaultsPlay(level:), actions:, apply:, fingerprint:)` with `apply` calling
  `ColorVaultsPlay.apply` and ignoring its result, and `fingerprint` the play's `fingerprint`; SHA-256 lowercase hex (64
  characters). The pinned list is the 21 actions of §Model predictions on `r03-g16-fx-small`, which reach every refusal
  reason of the play (eight), a failed commit, an accepted undo, the solving commit and `levelEnded`. The digest is
  printed on the first run, pinned, and must agree on the second run and both simulators; action 6 with −1 changes it.
  `pipelineParts(_:)` returns the witness moves, the move count and the work (the R03-F07 `LevelWitness` parts). The
  no-contrast level is `r03-g16-cx-still` of §Counterexamples, solved from its solving start shift 2 (shifts 1 and 3
  also absorb chamber 1's light).
- Not applicable here (owner delegation): camera and gesture timing, geometry, normals, shading, persistence, the
  level catalog, renderer fallback paths and D3 resource caps (R03-G16-03 … 08 and the device campaign).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every solvable level has a minimal, checkable witness (Priority: P1)

The engineer asks the solver for a level's witness. Within a work budget, the solver searches the gate shifts and
returns the target setting, the turn list from the start of minimal length, and the number of solving settings. A
checker replays the turns through the play, commits, and confirms `solved` without using the solver.

**Why this priority**: the curriculum (R03-G16-03) and the hints (R03-G16-07) need a proven solution for every level.

**Independent Test**: on every R03-G16-01 fixed level and on at least 20 small fixed levels, every witness within the
level budget replays to `solved` (not `certifiedImpossible`), and its move count and solution count equal an
independent brute force over all settings judged with the public judgement only. Its move count equals
`PuzzleValidator`'s shortest solution.

**Acceptance Scenarios**:

1. **Given** the certified fixture `r03-g16-fx-small` (1,728 settings, budget 10), **When** the solver runs, **Then**
   the target is gates 2, 3, 4 = 3, 8, 8 (R03-G16-01's `fxSolution`), the turns are R03-G16-01's pinned `fxWitness`
   (5 turns), the solution count is 1 and the turns, played and committed, end in `solved`.
2. **Given** `r03-g16-twin` (9 of its 144 settings solve), **When** the solver runs, **Then** it returns `solved` with
   3 turns (g2 −1 twice, g3 −1, to gates 2, 3 = 5, 1), solution count 9, not unique; the tie with gates 2, 3 = 5, 3
   (also 3 turns, 2 changed entries) goes to the first in odometer order.
3. **Given** a level with no solving setting, **Then** the solver returns `unsolvable` with the work spent and a
   certificate, never a wrong witness.

### User Story 2 - The search is bounded, prunes soundly and fails closed (Priority: P1)

The search never runs unbounded. Its work budget is counted in visited search nodes. A prefix whose decided chambers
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
as `r03-g16-cx-clash`.

**Why this priority**: a claimed unique or impossible level that is not is a defect a player can meet.

**Independent Test**: every certificate of the small levels is accepted and its count equals the brute force; three
tampered certificates are refused (a dead end that is a solution, a gap, and a listed solution that does not solve).

### User Story 4 - Each level carries a rejection case (Priority: P1)

For a solvable level the solver returns one contrasting turn from the witness target. The field judges it as not
solving and the solver gives the reason a commit would report (the chambers that go astray, leak or clash), so that
tests and hints can show "this nearly opens the vault, but…".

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

**Independent Test**: the digest of a fixed 21-action list on `r03-g16-fx-small` equals a pinned constant on the host
and both simulators, and one changed action gives a different digest.

### Edge Cases

- **The start already solves:** R03-G16-01 refuses such a level at load (`r3-g16.startSolved`), so `trivial` arises only
  when the solver is given another start (a hint query from a solving board). The result then has 0 turns and a
  contrast when one exists.
- **Ties:** clarification 3 decides them: move count, then changed entries, then odometer order (`r03-g16-twin`).
- **A shift half way round** (distance 6): `RingTurns.plan` turns +1, so the witness is fixed.
- **Wrap-around of the shift:** the cheapest way from shift 7 to shift 2 is −1 five times, never +1 seven times
  (`r03-g16-duo`).
- **A dead end at the root:** a level whose decided chambers fail before any gate is fixed (behind pinned gates only)
  ends after one node, with a one-entry certificate.
- **Pruning never cuts a solution:** an undecided chamber is not judged, whatever the start shows (counterexample 1).
- **No turnable gate:** R03-G16-01 refuses such a level at load (`r3-g16.pinned`: 1 … 4 gates turnable), so the search
  always has 1 … 4 entries.
- **A flagged but solvable level:** the loader does not check `certifiedImpossible`; the solver searches anyway and
  returns the witness with `contradictsFlag` true (counterexample 2).
- **A witness longer than the level budget:** the solver reports the true minimum; the play refuses the turn after the
  budget with `budgetExhausted`, so the witness checker returns false. R03-G16-01's own fixed level `r03-g16-deep`
  (budget 8) needs 9 turns (g1 +1 three times, g3 +1 six times, 1 solution): the puzzle check of the moves passes, the
  play refuses the ninth turn and `verify` is false, so R03-G16-03 must give such a level a larger budget or refuse it.
- **Work budget limits:** a budget of 0 or below, or above 100,000,000, is refused. The default is 4,000,000 nodes,
  which covers every legal level: with 4 turnable gates the search visits at most 1 + 12 + 144 + 1,728 + 20,736 =
  22,621 nodes.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G1602-001**: The solver MUST search the entries of clarification 1 depth first in entry order with values in
  ascending order (odometer order), through the shared `CheapestDialSearch.run` (and so `ProductSearch`), with `wraps`
  true for every entry.
- **FR-R03G1602-002**: The search MUST be exact and sound: it ends a branch only where `firstViolation` of the prefix
  reports a decided failure, judges every full entry vector it reaches, and counts every solving setting.
- **FR-R03G1602-003**: The witness MUST minimise the move count of clarification 3 from the start (ring distance per
  gate), with ties broken by fewest changed entries and then the first entry vector in odometer order.
- **FR-R03G1602-004**: The witness MUST list its turns as puzzle moves in the order of clarification 4, and every turn
  MUST be accepted by `ColorVaultsPuzzle.apply`.
- **FR-R03G1602-005**: The solver MUST be bounded by a work budget counted in visited search nodes (the root and every
  prefix extended), and MUST return `undecided(work:)` when the budget runs out before the search ends.
- **FR-R03G1602-006**: Results MUST be `solved(witness)`, `trivial(witness)`, `unsolvable(work:, certificate:)` or
  `undecided(work:)`; the witness carries the target, moves, changed entries, solution count, work, contrast,
  certificate and `contradictsFlag` (clarification 9).
- **FR-R03G1602-007**: The puzzle MUST expose the board rule of clarification 8 (`ColorVaultsPuzzle.isBoard`), and the
  solver MUST refuse a start that is not a board before any work.
- **FR-R03G1602-008**: For a solved or trivial witness the solver MUST report the contrast of clarification 6 through
  the shared `PuzzleContrast`, or no contrast (nil) when none exists.
- **FR-R03G1602-009**: A witness checker MUST re-verify a witness from the level's start setting using only the public
  rules: the puzzle accepts every turn, the target is reached and `physicalJudge` is `solved`; and the play over the
  witness actions plus a commit ends `solved` exactly when the turns fit the level budget and the level is not
  `certifiedImpossible`.
- **FR-R03G1602-010**: A replay digest MUST hash the play's state fingerprint before the first action and after each
  action through the shared `PuzzleReplay` and `FingerprintChain`, refused actions included (their state is
  unchanged).
- **FR-R03G1602-011**: Every input MUST be validated before any work: a work budget outside 1 … 100,000,000 or a start
  that is not a board is refused with a typed `ReasonCodedError` (reason code `r3-g16.solver`).
- **FR-R03G1602-012**: The witness MUST convert to the R03-F07 shape (solution moves, shortest, explored), and
  `PuzzleValidator.certify` MUST agree with it on small levels (valid, shortest equal to the move count).

### Input schema (proposal)

| Field | Type | Rule |
|---|---|---|
| `level` | `ColorVaultsLevel` | any valid level (R03-G16-01) |
| `start` | `VaultSetting` | a board of the level (clarification 8); default the level's start |
| `budget` | integer | work budget in nodes, 1 … 100,000,000; default 4,000,000 |
| `actions` (replay) | `[ColorVaultsAction]` | any list; refused actions are recorded as unchanged states |
| `witness` (checker) | solver witness | checked against the level's start only |
| `certificate` (checker) | `ProductRefutation` | checked against the level alone; domain size 12 per turnable gate |

### Key Entities

- **Witness**: the target setting, the turns, the changed entries, the solution count, the work, the contrast, the
  certificate and the flag contradiction.
- **Contrast**: one puzzle move from the target and the judgement it earns.
- **Certificate**: the shared refutation over the gate domains (12 per turnable gate).
- **Replay digest**: the fingerprint chain over a play.

## Success Criteria *(mandatory)*

- **SC-R03G1602-001**: For every R03-G16-01 fixed level and at least 20 small fixed levels (each at most 1,728
  settings), the verdict, move count and solution count equal an independent brute force, and every witness within its
  level budget passes the checker. The predictions of the independent model for the fixed levels are listed in §Model
  predictions.
- **SC-R03G1602-002**: The search equals a plain enumeration of every setting on 100% of the small levels.
- **SC-R03G1602-003**: The budget is honoured: a fixed level returns `undecided` at a budget below its need and its
  result at the default, with the reported work equal to the counted nodes; budgets 0 and 100,000,001 are refused.
- **SC-R03G1602-004**: Every certificate of the small levels is accepted and proves the brute-force count; 3 tampered
  certificates are refused.
- **SC-R03G1602-005**: Every reported contrast's reason equals the physical judgement of the contrast setting; on every
  eligible fixture the play commit after the contrast reports exactly that reason; `r03-g16-cx-still` solved from its
  solving start shift 2 has no contrast (nil).
- **SC-R03G1602-006**: The replay digest of a fixed 21-action list matches a pinned value on 3 of 3 platforms (host,
  iOS 27.2 and 26.5 simulators), and one changed action changes it.
- **SC-R03G1602-007**: `PuzzleValidator.certify` agrees with the solver (valid, shortest equal to the move count) on
  every small solvable level with a unique solution, and the move count equals a breadth-first move count.
- **SC-R03G1602-008**: The three counterexamples below are reported exactly as written, every R03-G16-01 pin is
  unchanged, and the API baseline gains no VisualCore line (no shared code changes).

## Model predictions

An independent Python model of the committed R03-G16-01 rules and of the shared search was built in the scratchpad on
2026-12-25 (its own wrap, arc test, walls, decided-chamber rule and judgement text). It reproduces R03-G16-01's pinned
solution counts of the ten fixed levels (1, 0, 1, 1, 1, 1, 3, 1, 9, 1), their start judgements and the fixture's
`fxSolution` and `fxWitness`, with no disagreement. Its node count follows `ProductSearch`: the budget is checked, the
work counted and the prefix judged on every pass, the root included; a dead end or a full setting does not descend.
Predictions for the fixed levels (default start and budget; "g2 −1" is a turn of gate 2; dead ends by constraint
0 astray, 1 leak, 2 clash):

| Level | Verdict | Moves / budget | Solutions | Work | Certificate entries (dead ends) | Target | Turns | Contrast |
|---|---|---|---|---|---|---|---|---|
| `r03-g16-fx-small` | solved | 5 / 10 | 1 | 37 | 34 (0: 33) | 3, 8, 8 | g2 −1 ×2, g3 −1 ×3 | g2 +1, `unmatched:2::` |
| `r03-g16-cx-clash` | unsolvable | — / 6 | 0 | 13 | 12 (0: 11, 2: 1) | — | — | — |
| `r03-g16-cx-shade` | solved | 5 / 6 | 1 | 13 | 12 (0: 11) | 2 | g1 −1 ×5 | g1 +1, `unmatched:3::` |
| `r03-g16-cx-nest` | solved | 5 / 6 | 1 | 13 | 12 (0: 11) | 1 | g2 −1 ×5 | g2 +1, `unmatched:2,3::` |
| `r03-g16-duo` | solved | 5 / 6 | 1 | 13 | 12 (0: 11) | 2 | g1 −1 ×5 | g1 +1, `unmatched:1::` |
| `r03-g16-dozen` | solved | 7 / 12 | 1 | 25 | 23 (0: 22) | 9, 2 | g1 +1 ×2, g7 −1 ×5 | g1 +1, `unmatched:1::` |
| `r03-g16-quad` | solved | 9 / 20 | 3 | 193 | 177 (0: 169, 2: 5) | 2, 4, 5, 11 | g1 +1, g2 +1 ×4, g5 +1 ×4 | g1 +1, `unmatched:2::` |
| `r03-g16-deep` | solved | 9 / 8 | 1 | 25 | 23 (0: 22) | 2, 2 | g1 +1 ×3, g3 +1 ×6 | g1 +1, `unmatched:2,3::` |
| `r03-g16-twin` | solved | 3 / 8 | 9 | 25 | 23 (0: 11, 2: 3) | 5, 1 | g2 −1 ×2, g3 −1 | g2 +1, `unmatched:2::` |
| `r03-g16-fan` | solved | 1 / 8 | 1 | 25 | 23 (0: 22) | 2, 7 | g3 +1 | g1 +1, `unmatched:1::` |

(— means no witness; targets list the turnable gates' shifts in gate order.) Every witness but `r03-g16-deep`'s fits
its level budget (see Edge Cases). The pruning is what the source calls constraint propagation: `r03-g16-quad`, the
largest fixed level (4 turnable gates, 20,736 settings), is decided in 193 nodes where a plain enumeration visits
22,621, and `r03-g16-fx-small` in 37 nodes against 1,885.

The proposed 21-action replay list on `r03-g16-fx-small` (budget 10, gates 1, 5, 6 pinned, start shifts 0, 9, 5, 11,
8, 11, 1), with each action's expected result from the model:
1. undo t0 → nothingToUndo; 2. redo t0 → nothingToRedo; 3. turn g1 +1 t1 → pinnedGate; 4. turn g7 +1 t1 →
unknownGate; 5. turn g2 +2 t1 → badDirection; 6. turn g2 +1 t1 → accepted (1 move, gate 2 at 6); 7. turn g3 +1 t1 →
staleTick; 8. commit t2 → failedCommit `unmatched:2,3,4,6:5:`; 9 … 14. turn g2 −1 three times, g3 −1 three times at
t3 … t8 → accepted (7 moves, the solving setting `fxSolution`); 15 … 17. turn g4 +1, g4 −1, g4 +1 at t9 … t11 →
accepted (10 moves, gate 4 at 9); 18. turn g4 −1 t12 → budgetExhausted; 19. undo t13 → accepted (9 moves, back at the
solving setting); 20. commit t14 → solved; 21. turn g2 +1 t15 → levelEnded. Every refusal reason of the play (eight)
appears once. The digest is printed on the first run, pinned, and must agree on the second run and both simulators; one
changed action (action 6 with −1) changes it. Accepted redo and restart are pinned by R03-G16-01's play tests.

## Replay, invalid actions, UI and limits

- **Replay strategy:** the solver is a pure function of level, start and budget. The replay digest is pinned on the
  host and both simulators, so it is equal across process launches.
- **Invalid action:** an invalid request is refused with a typed error and nothing is computed. Invalid play actions
  keep R03-G16-01's typed rejections and cues (`unknownGate`, `badDirection`, `pinnedGate`, `budgetExhausted`,
  `staleTick`, `levelEnded`, `nothingToUndo`, `nothingToRedo`); the replay digest records the unchanged state after
  each one.
- **UI behaviour:** none in this feature. Hints (R03-G16-07) will use the witness and the contrast.
- **Code-only art acceptance:** this feature draws nothing. GL screenshots captured from the renderer start with the
  scene and look features (R03-G16-04 and R03-G16-05).
- **Limits:** default work budget 4,000,000 nodes; certificates up to 32,768 entries; every test class runs in under
  30 seconds locally (measured, not asserted on CI).

## Counterexamples (real cases the solver must catch)

All three were checked by the independent model's enumeration of every setting on 2026-12-25; the tests repeat it.

1. **Pruning judges decided chambers only.** `r03-g16-cx-nest` (R03-G16-01's counterexample 3; 12 settings): at the
   start chambers 2 and 3 are dark (`unmatched:2,3::`), and both lie behind the turnable gate 2. A solver that judged
   the root with the start shift of an unfixed gate would end the search after one node and report `unsolvable`. The
   solver must return `solved` in 5 turns (g2 −1 five times, to shift 1; 1 solution, work 13, 12 certificate entries)
   with contrast g2 +1, `unmatched:2,3::`.
2. **A dishonest impossibility flag.** `r03-g16-cx-flag` (proposal; 12 settings): the data of `r03-g16-cx-shade`
   (parents −1, 0, 0, 1, 2; source hue 0; shifts 0, 7, 4, 9, 10; filters (0, 0), (8, 0), (2, 4), (2, 4), (3, 2);
   gates 2, 3, 4 pinned; targets chamber 3 hue 11, chamber 4 dark; budget 6) with `certifiedImpossible` true. The
   play's commit says `impossible` at every setting, but the physical search must return `solved` in 5 turns (g1 −1
   five times, to shift 2; 1 solution, work 13) with `contradictsFlag` true, so that R03-G16-03 refuses the level. A
   solver that trusted the flag, or judged with `judge` instead of the physical judgement, would report `unsolvable`.
   Its honest twin `r03-g16-cx-clash` returns `unsolvable` with a 12-entry certificate (11 astray, 1 clash) that the
   checker accepts with count 0.
3. **The contrast skips a move that still solves.** `r03-g16-cx-still` (proposal; 12 settings): 2 chambers, source
   hue 0, gate 1 turnable at shift 10 behind a filter (0, 6) (hues 0 … 5 absorbed), chamber 1 a dark target, budget 8.
   The start reads `unmatched::1:` (chamber 1 lit at hue 10); shifts 0 … 5 solve (6 solutions). The solver returns
   `solved` in 2 turns (g1 +1 twice, to shift 0; work 13). At the target g1 +1 still solves (hue 1, absorbed), so the
   contrast is g1 −1 with `unmatched::1:` (hue 11 leaks). A contrast that took the first listed move would report a
   turn that is no rejection case. From the solving start shift 2 the solver returns `trivial` with 0 turns and no
   contrast (shifts 1 and 3 both solve).

## Rejection as a duplicate

The feature is rejected in any of these cases:

- `ColorVaultsCore` already has a solver;
- it would add a second search, certificate, cheapest-solution keeper, contrast loop, fingerprint chain, replay loop or
  ring arithmetic beside the shared pieces, or a private copy of `CheapestDialSearch.run`;
- it would add a second judgement, hue walk, filter test or decided-chamber rule beside the field's `firstViolation`,
  `violates` and `physicalJudge`.

None of these holds (checked 2026-12-25: `ColorVaultsCore` holds the level, field, play and puzzle only).

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass; the simulator tests pass with the replay digest on both runtimes.
- The API baseline is unchanged in VisualCore; every R03-G16-01 pin is unchanged.
- The reference regression passes in two chunks, and the gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/ColorVaults/Core/ColorVaultsSolver.swift`: the search, the witness, the turn order, the
  contrast, the results and the errors.
- `Packages/ExperiencesRound03/ColorVaults/Core/ColorVaultsReplay.swift`: the replay digest, the witness actions, the
  witness and certificate checkers, and the R03-F07 parts.
- Edit: `ColorVaultsPuzzle.swift` gets `isBoard(_:)` (FR-R03G1602-007).
- Tests: `ColorVaultsSolverTests.swift` and `ColorVaultsReplayTests.swift` in `ColorVaults/CoreTests/`.

## Assumptions

- Every board is reachable from every other board by legal turns (every shift wraps), so the move count of
  clarification 3 is the true fewest-moves distance; the tests check it against `PuzzleValidator` and a breadth-first
  count on small levels.
- Curriculum caps, such as move bands per world, the budget slack that `r03-g16-deep` lacks and the visible uniqueness
  of a vault, are R03-G16-03's rules, not solver limits.
- The certificate of a four-gate level lists at most 20,736 entries; its memory is bounded by arithmetic in the plan
  and the size is measured once on the host, not asserted on CI.
- **Traceability:** builds on R03-G16-01 (the level, field, play and puzzle contract; pass 2026-12-23), on R03-G03-02
  (the shared search, certificate and chain; pass 2026-12-04), on R03-G06-02 (the shared replay loop; pass
  2026-12-05), on R03-G07-02 (the shared keeper and contrast search; pass 2026-12-06), on R03-G11-02 (the lifted
  search-and-keep step; pass 2026-12-25), on R03-G13-02 (the model solver over rings with a prefix-sound judgement;
  pass 2026-12-25) and on R03-G15-02 (the latest solver of the same shape of result; pass 2026-12-25).
- **Source provenance:** round3.md (the Color Vaults design: route light through nested chambers with subtractive
  filter gates, hue index h in Z₁₂ with the edge transfer h_next = (h + δ) mod 12 and a secondary glyph code, the
  solver basis "constraint propagation + backtracking with uniqueness proof", a machine-checkable win witness,
  rejection cases and a replay hash equal across launches).
