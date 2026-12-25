# Feature Specification: R03-G15-02 — Interference Orchard: deterministic solver, proof and replay

**Feature Branch**: `r03-g15-02-deterministic-solver-proof-and-repl` (spec directory only; work on `main`)

**Created**: 2026-12-25

**Status**: Draft

**Ledger gate**: R03-G15-02 (migration ledger, game feature of experience R03-G15) · FR-R03G1502-###,
SC-R03G1502-###, T-R03G1502-###

**Input**: the archived R03-G15-02 `/speckit-specify` prompt (round3.md line 16168) with the canonical overrides of the
invocation. Feature contract: "Make solver produce machine-checkable win witness and rejection cases; replay hash equal
across process launches." Math foundation: a sum of oscillators with quantized frequency ratios and phases. Solver
basis: "bounded integer-frequency enumeration + adaptive swept-segment collision".

Canonical overrides:

- **Packaging (ADR-0009).** This feature extends `InterferenceOrchardCore` in `Packages/ExperiencesRound03`
  (R03-G15-01, pass 2026-12-25) and adds no app target, bundle identifier, scheme or store listing. Entitlement is the
  shared premium purchase (UA-F08). Levels and their curriculum are R03-G15-03's work. This feature works on any valid
  level, including the ten fixed levels of R03-G15-01's tests.
- **Device-only items:** none (pure logic). **Owner-only items:** none. No device work before ImplementationLock-100.
- **Faster gates.** Started on 2026-12-25 while R03-G10-05, R03-G11-03, R03-G12-03, R03-G13-03 and R03-G14-03 wait
  for a hosted CI run; nothing here depends on them.
- **Shared features used (all committed):**
  - R03-G03-02 (`ProductSearch`, `ProductRefutation`, `RefutationChecker`, `FingerprintChain` in
    VisualCoreSimulation): the search, its certificate and the chain under the replay digest.
  - R03-G07-02 (`CheapestSolution`, `PuzzleContrast`): the keeper of the cheapest solution and the contrast search.
  - R03-G11-02 (`CheapestDialSearch.run(sizes:start:wraps:budget:keepLimit:violated:)`): the lifted search-and-keep
    step over rings and lines (`RingTurns.costRows` and `RingTurns.steps` with `wraps`), already used unchanged by
    Surface Sonata's solver (R03-G14-02) for a line of 4 and a ring of 12 per dial pair.
  - R03-G06-02 (`PuzzleReplay`): the replay digest of a play over actions and the state a `PuzzleRules` reaches by a
    move list.
  - R03-F07 (`LevelWitness`, `LevelPipeline`): the witness is shaped so that R03-G15-03 can store it.
  - R02-F23 (`PuzzleValidator`): an independent check of small levels through `InterferenceOrchardPuzzle`.
  - R03-G15-01: the level (`InterferenceOrchardLevel`, `OrchardSetting`, `turnableEmitters`, `startSetting`,
    `settingCount`, `maxTurnable` 3, `powerRange` 0 … 3, `phaseSteps` 12), the field
    (`InterferenceOrchardField.variables`, `domainSize` 48, `setting(_:values:)`, `constraintCount` 3,
    `firstViolation(_:prefix:)`, `violates(_:prefix:constraint:)`, `judge`, `physicalJudge`, `turns`, `turned`,
    `dialID(_:control:)`), the play (`InterferenceOrchardPlay`, `InterferenceOrchardAction`, `Outcome`, `fingerprint`)
    and the puzzle contract (`InterferenceOrchardPuzzle`, `Move` = the shared `DialTurn`).
- **Reuse (owner ruling of 2026-12-03).** Every piece above is used unchanged. The judgement the search needs exists in
  the field (R03-G15-01): `firstViolation` judges a full value vector exactly (0 a scorched spot, 1 an unlit growth
  spot, 2 a woken dormant spot) and leaves every shorter prefix undecided. Each turnable emitter has two dials: a power
  dial that stops at 0 and 3 (a line of 4) and a phase dial that wraps (a ring of 12), so the step count is
  `RingTurns` arithmetic with `wraps` false for the power entry and true for the phase entry, and the whole
  search-and-keep body is the lifted `CheapestDialSearch.run`. No second judge, no private keeper, no private contrast
  loop and no new shared step is written. This is the second solver over that shape (after Surface Sonata), which
  confirms the lift: Interference Orchard adds only its adapter.
- **Model:** R03-G14-02 (Surface Sonata's solver, pass 2026-12-25) supplies the result shape: a witness of fewest
  moves, a refutation certificate as the uniqueness proof, a contrast and a replay digest. In the source's words the
  basis is "bounded integer-frequency enumeration": the integer powers 0 … 3 and phases 0 … 11 of every turnable
  emitter are enumerated within a work budget. The source's "adaptive swept-segment collision" is, in this game, the
  field's committed scorch rule (a spot whose summed waves exceed the scorch cap, R03-G15-01); the solver adds no test
  of its own.

## Product meaning

For any level, the solver answers whether the power and phase dials of the turnable emitters can be set so that every
growth spot lights, no dormant spot wakes and no spot scorches. If they can, it returns:

- the setting a player reaches with the fewest dial turns, and the turns themselves;
- how many settings solve the level, and whether the solving setting is unique.

It also returns two things a checker can verify without trusting the solver. The first is a proof of the solution
count, including that no other setting solves. The second is one tempting wrong turn from the solution that the field
rejects, with its reason. Replaying any list of actions gives a hash that is the same in every process and on every
platform.

## Clarifications

### Session 2026-12-25 (specify; decisions recorded autonomously)

- Q: What are the search entries and their values? → A: Two entries per turnable emitter, in
  `InterferenceOrchardField.variables(level)` order (the turnable emitters ascending, R03-G15-01): first the power
  dial, 4 values (domain index = power 0 … 3), then the phase dial, 12 values (domain index = phase). A level has
  1 … 3 turnable emitters (`InterferenceOrchardLevel.maxTurnable`), so 2 … 6 entries and at most 48³ = 110,592
  settings. A full entry vector becomes the field's value vector `12 · power + phase` per emitter (0 … 47,
  `domainSize`), and `setting(level, values:)` turns that into a setting with the pinned emitters at their level
  values. (Proposal; rejected: one entry of 48 values per emitter, the field's own form, because a combined dial is
  neither a ring nor a line, so `CheapestDialSearch` could not count its turns.)
- Q: What are the constraints, and how does a branch end? → A: The field's own numbering (R03-G15-01): constraint 0 a
  scorched spot, 1 an unlit growth spot, 2 a woken dormant spot (`constraintCount` 3). Every intensity depends on every
  emitter, so no constraint can be judged before every entry is decided: `violated` is nil on every shorter prefix,
  and on a full prefix it is `firstViolation(level, prefix: values)` of the converted vector, nil exactly when the
  setting solves. The search is therefore a bounded enumeration of every setting (the source's "bounded
  integer-frequency enumeration"); every non-solving setting is one dead end of the certificate. The judgement is the
  physical one (`certifiedImpossible` plays no part), so the search proves or disproves the flag.
- Q: Which cost does the witness minimise? → A: The **move count**: per turnable emitter, the power distance |a − a₀|
  (a line: 0 … 3) plus the phase distance on the 12-step ring (0 … 6). Every turn changes one dial by one step, turns
  of different dials commute, and a shortest line path never passes a stop, so the count is the fewest moves of the
  level. Ties go to the fewest changed entries, then to the first entry vector in odometer order, exactly as
  `CheapestSolution` keeps them inside `CheapestDialSearch.run`. The tests check the count against `PuzzleValidator`
  and a breadth-first count on small levels.
- Q: In which order are the witness turns listed? → A: Entry by entry in search order (`RingTurns.steps` with the
  `wraps` list): emitter by emitter, its power turns before its phase turns; a power moves straight toward its target,
  a phase by `RingTurns.plan` (+1 on a tie at distance 6). The power steps of emitter k become
  `DialTurn(control: 2k, direction: ±1)` and its phase steps `DialTurn(control: 2k + 1, direction: ±1)`, k the
  emitter's own index (pinned emitters counted). The puzzle accepts every one. On `r03-g15-fx-small` this is
  R03-G15-01's pinned `fxWitness` (control 0 +1, control 2 −1, control 3 +1 twice).
- Q: What is the proof? → A: The shared `ProductRefutation` of the search over the entry domains (4, 12 per turnable
  emitter). The checker's judgements come from the field's public rules only: "does this prefix violate constraint c"
  is false for a prefix shorter than the entry count and otherwise `violates(level, prefix: converted, constraint: c)`;
  "is this full vector solved" is the converted `setting(level, values:)` existing and `firstViolation` nil. The
  certificate is kept up to 131,072 entries (2¹⁷ ≥ 110,592, so every legal level keeps its proof). Past that the result
  keeps its verdict and counts, and `certificate: nil` says the proof was not kept.
- Q: What does the solution count count when an emitter is off? → A: Settings, not orchards. At power 0 an emitter
  contributes nothing, so its 12 phases give the same intensities; each is still a distinct setting the play can hold
  and a distinct certificate entry. `r03-g15-cx-off` therefore has 12 solutions (power 0, every phase) and is not
  unique. Uniqueness of what the player sees is a curriculum rule for R03-G15-03, not a solver rule. (Rejected:
  folding the phases of an off emitter, which would make the count disagree with the certificate and the brute force.)
- Q: Which wrong turn is the rejection case? → A: `PuzzleContrast.first(InterferenceOrchardPuzzle(level:), from:
  target, reason:)` with the reason the physical judgement of the turned setting: the first move of the puzzle's fixed
  order (each turnable emitter in order: power +1, power −1, phase +1, phase −1, a power turn past 0 or 3 left out)
  whose setting does not solve, with that judgement (`unripe(scorched:, unlit:, woken:)`). The result says there is no
  contrast (nil) when every move from the target still solves.
- Q: Which existing levels show an impossibility proof? → A: counterexample 1 of R03-G15-01 (`r03-g15-cx-scorch`):
  none of its 48 settings solves (3 scorch, 45 leave a growth spot unlit) and it carries `certifiedImpossible`. The
  solver must return `unsolvable` with a certificate the checker accepts with count 0, which proves the flag honest.
- Q: Which start settings does the solver accept? → A: Exactly the boards of the level: one power 0 … 3 and one phase
  0 … 11 per emitter, every pinned emitter at its level values. A new public `InterferenceOrchardPuzzle.isBoard(_:)`
  (proposal) states the rule; the play's settings and every setting the puzzle reaches from the start are boards.
  Verification always starts from the level's start setting; a solve from another start serves queries only, such as
  hints.
- Q: What are the public names and errors? → A: Mirroring R03-G14-02 (proposal):
  - `InterferenceOrchardSolver.solve(_:start:budget:) throws(OrchardSolverError) -> OrchardSolverResult`, with
    `defaultBudget` 4,000,000, `maxBudget` 100,000,000 and `certificateLimit` 131,072;
  - `OrchardSolverError.budget(Int)` and `.start(String)`, reason code `r3-g15.solver`, budget checked first;
  - `OrchardSolverResult`: `solved(OrchardWitness)`, `trivial(OrchardWitness)`, `unsolvable(work:certificate:)`,
    `undecided(work:)`;
  - `OrchardWitness` (`target`, `moves`, `changedEntries`, `solutionCount`, `work`, `contrast`, `certificate`,
    `contradictsFlag`, plus the computed `moveCount` and `isUnique`) and `OrchardContrast(move:reason:)`, with
    `contrast` nil when there is none;
  - `InterferenceOrchardReplay`: `digest(_:actions:)`, `actions(for:in:)`, `verify(_:witness:)`,
    `verifyCertificate(_:_:)` and `pipelineParts(_:)`.
- Q: How are witness turns played, given the move budget and the impossibility flag? → A:
  `InterferenceOrchardReplay.actions(for:)` turns move i (0-based) into `.turn(dial: dialID(level, control:
  move.control), direction: move.direction, tick: i + 1)` (dial ids `a<k>` and `p<k>`), then `.commit(tick: n + 1)`.
  The play ends `solved` exactly when n ≤ the level budget and the level is not `certifiedImpossible`; past the budget
  the play refuses turn n + 1 with `budgetExhausted`, and a `certifiedImpossible` level ends its commit `impossible`.
  `verify` returns false in both cases, while the puzzle check of the moves (`PuzzleReplay.replayed` reaching the
  target, `physicalJudge` solved) still runs. `contradictsFlag` is true exactly for a solved or trivial result on a
  `certifiedImpossible` level.
- Q: Which categories of the prompt do not apply? → A: Camera and gesture timing, geometry, normals, shading,
  persistence, the level catalog, renderer fallback paths and D3 resource caps belong to R03-G15-03 … 08 and the device
  campaign; this feature is pure CPU logic with no stored state. Its only resource bounds are the work budget and the
  certificate limit, both fixed above.

### Session 2026-12-25 (clarify; resolved autonomously from the committed code)

The answers below were read from the committed sources: `CheapestDialSearch.run(sizes:start:wraps:budget:keepLimit:
violated:) throws(ProductSearchError) -> CheapestDialOutcome?` (`search`, `best`, `bestCost`, `bestChanged`, `steps`);
`RefutationChecker.verify(_:violates:solves:) throws(RefutationError) -> Int`; `PuzzleContrast.first(_:from:reason:)`;
`PuzzleReplay.digest(from:actions:apply:fingerprint:)` and `replayed(_:moves:from:)`; the model `SurfaceSonataSolver`
and `SurfaceSonataReplay` (R03-G14-02: `digest(_:actions:)`, `actions(for:in:)`, `verify(_:witness:)`,
`verifyCertificate(_:_:)`, `pipelineParts(_:)`, and `SurfaceSonataPuzzle.isBoard(_:)`); and in
`InterferenceOrchardCore`: `InterferenceOrchardField.variables`, `domainSize` (48), `setting(_:values:) ->
OrchardSetting?` (power `values[i] / 12`, phase `values[i] % 12`), `firstViolation(_:prefix:) -> Int?`,
`violates(_:prefix:constraint:) -> Bool`, `physicalJudge`, `turns`, `turned`, `dialID(_:control:) -> String?`, the
internal `normalized` (a setting shorter than the emitter list is filled from the level) and `stepsPower` (a power
step outside 0 … 3 is nil), `InterferenceOrchardPuzzle` (`moves(in:)`, `apply(_:to:)`, `isSolved(_:)`; no board rule
yet), `InterferenceOrchardAction.turn(dial:direction:tick:)`, `.undo`, `.redo`, `.restart`, `.commit`,
`InterferenceOrchardPlay(level:)`, `apply(_:)` (validation order levelEnded, staleTick, unknownDial, badDirection,
pinnedEmitter, powerStop, budgetExhausted, then nothingToUndo / nothingToRedo; `Outcome.failedCommit(OrchardJudgement)`)
and `fingerprint`.

- Q: Does any shared piece change? → A: No. `CheapestDialSearch.run` already takes a `wraps` entry per dial, and
  Surface Sonata's solver calls it with the same sizes (4, 12 per turnable dial pair), so one call with `wraps` false,
  true computes the line and ring cost rows and steps. Rejected: a private composition (the reuse rule), lifting the
  Surface Sonata adapter into VisualCore now (the two adapters differ in the level, setting and judgement types and in
  the line offset, power 0 … 3 against frequency 1 … 4; the lift is reconsidered only if a third game repeats the
  shape), and a combined 48-value dial.
- Q: How does the search call the field, and how is a start turned into entry indices? → A: `violated(prefix)` is nil
  while `prefix.count` is below the entry count; on a full prefix it builds `values[i] = 12 · prefix[2i] +
  prefix[2i + 1]` and returns `InterferenceOrchardField.firstViolation(level, prefix: values)`. The start indices of
  turnable emitter k are `start.powers[k]` (no offset: the power range starts at 0) and `start.phases[k]`, read
  directly from a board, so no lookup can fail. A nil from `run` (impossible for a board) is answered `undecided(work:
  0)`.
- Q: What does the certificate checker judge? → A: `violates(prefix, c)` is false for a prefix shorter than the entry
  count and otherwise `InterferenceOrchardField.violates(level, prefix: values, constraint: c)` of the converted vector;
  `solves(entries)` holds exactly when the count equals the entry count, every entry lies in its domain, the converted
  `setting(level, values:)` exists and `firstViolation` of it is nil. A certificate whose domain sizes differ from
  4, 12 repeated once per turnable emitter is refused before any check. Rejected: a second, solver-private judgement.
- Q: What is a board, and in which order is a start refused? → A: `InterferenceOrchardPuzzle.isBoard(_ setting:) ->
  Bool` (proposal): exactly one power and one phase per emitter (both counts equal the emitter count), every power
  0 … 3, every phase 0 … 11, and every pinned emitter at its level power and phase. The budget is checked first
  (`.budget(n)`), then `isBoard` (`.start("board")`). Before a witness is built the kept setting is judged again by
  `firstViolation` and by `physicalJudge`; a disagreement is answered `undecided`, never a wrong witness. Rejected:
  accepting a short setting that the field's `normalized` would fill from the level, or a phase it would read on the
  ring (a start must be a setting the play can hold).
- Q: How is the replay digest formed, which actions are pinned, and which level shows "no contrast"? → A:
  `PuzzleReplay.digest(from: InterferenceOrchardPlay(level:), actions:, apply:, fingerprint:)` with `apply` calling
  `InterferenceOrchardPlay.apply` and ignoring its result, and `fingerprint` the play's `fingerprint`; SHA-256
  lowercase hex (64 characters). The pinned list is the 20 actions of §Model predictions on `r03-g15-fx-small`, which
  reach every refusal reason of the play (nine), a failed commit, the solving commit and `levelEnded`. The digest is
  printed on the first run, pinned, and must agree on the second run and both simulators; action 7 with +1 changes it.
  `pipelineParts(_:)` returns the witness moves, the move count and the work (the R03-F07 `LevelWitness` parts). The
  no-contrast level is `r03-g15-cx-still` of §Counterexamples, solved from its solving start power 2 phase 11 (single
  emitter, so no pinned emitter is needed to light the growth spot; power 0 never lights it, since every intensity is
  then 0 and the light threshold is at least 1).
- Not applicable here (owner delegation): camera and gesture timing, geometry, normals, shading, persistence, the
  level catalog, renderer fallback paths and D3 resource caps (R03-G15-03 … 08 and the device campaign).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every solvable level has a minimal, checkable witness (Priority: P1)

The engineer asks the solver for a level's witness. Within a work budget, the solver enumerates the dial settings and
returns the target setting, the turn list from the start of minimal length, and the number of solving settings. A
checker replays the turns through the play, commits, and confirms `solved` without using the solver.

**Why this priority**: the curriculum (R03-G15-03) and the hints (R03-G15-07) need a proven solution for every level.

**Independent Test**: on every R03-G15-01 fixed level and on at least 20 small fixed levels, every witness replays to
`solved` (within the level budget, not `certifiedImpossible`), and its move count and solution count equal an
independent brute force over all settings judged with the public judgement only. Its move count equals
`PuzzleValidator`'s shortest solution.

**Acceptance Scenarios**:

1. **Given** the certified fixture `r03-g15-fx-small` (2,304 settings, budget 8), **When** the solver runs, **Then**
   the target is powers 2, 2, 2 and phases 3, 6, 8 (R03-G15-01's `fxSolution`), the turns are R03-G15-01's pinned
   `fxWitness` (4 turns), the solution count is 1 and the turns, played and committed, end in `solved`.
2. **Given** `r03-g15-cx-off` (12 of its 48 settings solve, all with emitter 0 off), **When** the solver runs,
   **Then** it returns `solved` with 3 turns (a0 −1 three times, to power 0 phase 8), solution count 12, not unique.
3. **Given** a level with no solving setting, **Then** the solver returns `unsolvable` with the work spent and a
   certificate, never a wrong witness.

### User Story 2 - The enumeration is bounded and fails closed (Priority: P1)

The search never runs unbounded. Its work budget is counted in visited search nodes. Every setting is judged once on
its full dial vector. A search that would exceed the budget returns `undecided` with the work spent; it is never
reported as solvable or unsolvable on partial evidence.

**Why this priority**: an unbounded or unsound search could ship an unsolvable level or hang the compiler.

**Independent Test**: a level that needs more work than a small budget returns `undecided`, and with an ample budget
it returns its result; the reported work equals the counted nodes (2,549 on every level with two turnable emitters,
53 with one). On every small level the search and a plain enumeration give identical witness, counts and verdict.

### User Story 3 - Uniqueness and impossibility are proven, not asserted (Priority: P1)

Every decided level within the certificate limit gets a refutation certificate in its result. The shared checker
re-verifies it from the level alone and confirms the solution count: 1 for a unique level, 0 for an unsolvable one
such as `r03-g15-cx-scorch`.

**Why this priority**: a claimed unique or impossible level that is not is a defect a player can meet.

**Independent Test**: every certificate of the small levels is accepted and its count equals the brute force; three
tampered certificates are refused (a dead end that is a solution, a gap, and a listed solution that does not solve).

### User Story 4 - Each level carries a rejection case (Priority: P1)

For a solvable level the solver returns one contrasting turn from the witness target. The field judges it as not
solving and the solver gives the reason a commit would report (the spots that scorch, stay unlit or wake), so that
tests and hints can show "this nearly ripens the orchard, but…".

**Why this priority**: the feature contract asks for rejection cases next to every witness.

**Independent Test**: for each solvable fixture with witness turns + 1 ≤ budget that is not `certifiedImpossible`,
play the witness, then the contrast, then commit: the outcome is exactly the failed commit with the reported reason.
On every other fixture the reason equals the physical judgement of the contrast setting.

### User Story 5 - Replays hash identically across launches and platforms (Priority: P2)

Any action list replayed on a level gives a replay digest: the shared fingerprint chain over the play state before the
first action and after each action, through `PuzzleReplay`. The digest is the same in every process launch and on
every platform, and a changed action changes it.

**Why this priority**: replays back the curriculum's witness files and the regression suites; P2 because the kernel's
fingerprints are already pinned.

**Independent Test**: the digest of a fixed 20-action list on `r03-g15-fx-small` equals a pinned constant on the host
and both simulators, and one changed action gives a different digest.

### Edge Cases

- **The start already solves:** R03-G15-01 refuses such a level at load (`r3-g15.startSolved`), so `trivial` arises
  only when the solver is given another start (a hint query from a solving board). The result then has 0 turns and a
  contrast when one exists (from `r03-g15-fx-small`'s solution: a0 +1, `unripe::1:`).
- **Ties:** clarification 3 decides them: move count, then changed entries, then odometer order.
- **A phase half way round** (distance 6): `RingTurns.plan` turns +1, so the witness is fixed.
- **Wrap-around of the phase:** the cheapest way from phase 2 to phase 9 is −1 five times through 0, never +1 seven
  times (`r03-g15-cx-delay`).
- **The power stops:** the cheapest way from power 3 to power 0 is −1 three times; a power never wraps from 3 to 0,
  and a solver that treated it as a ring would claim one illegal turn (counterexample 1).
- **An off emitter:** at power 0 every phase of that emitter gives the same orchard; each phase is still counted as a
  solving setting (clarification 6), and its phase turns stay legal moves of the puzzle.
- **No turnable emitter:** R03-G15-01 refuses such a level at load (`r3-g15.pinned`: 1 … 3 emitters not pinned), so
  the search always has 2 … 6 entries.
- **A flagged but solvable level:** the loader does not check `certifiedImpossible`; the solver searches anyway and
  returns the witness with `contradictsFlag` true.
- **`certifiedImpossible` levels** are searched on the physical judgement like any level. `unsolvable` with a
  certificate proves the flag honest; a witness on such a level proves the flag false, and the result carries it, so
  that R03-G15-03 refuses the level.
- **A witness longer than the level budget:** the solver reports the true minimum; the play refuses the turn after the
  budget with `budgetExhausted`, so the witness checker returns false. Model level `r03-g15-cx-tight` (proposal): the
  data of `r03-g15-cx-delay` with budget 4; the solver returns `solved` in 5 turns (p0 −1 five times, 1 solution),
  the puzzle check of the moves passes, the play refuses the fifth turn with `budgetExhausted` and `verify` is false.
- **Work budget limits:** a budget of 0 or below, or above 100,000,000, is refused. The default is 4,000,000 nodes,
  which covers every legal level: with 3 turnable emitters the enumeration visits 1 + 4 + 48 + 192 + 2,304 + 9,216 +
  110,592 = 122,357 nodes.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G1502-001**: The solver MUST search the entries of clarification 1 depth first in entry order with values in
  ascending order (odometer order), through the shared `CheapestDialSearch.run` (and so `ProductSearch`), with `wraps`
  false for each power entry and true for each phase entry.
- **FR-R03G1502-002**: The search MUST be exact: it judges every full entry vector with `firstViolation` of the
  converted value vector, decides no shorter prefix, and counts every solving setting (clarification 6 for off
  emitters).
- **FR-R03G1502-003**: The witness MUST minimise the move count of clarification 3 from the start (line distance per
  power, ring distance per phase), with ties broken by fewest changed entries and then the first entry vector in
  odometer order.
- **FR-R03G1502-004**: The witness MUST list its turns as puzzle moves in the order of clarification 4, and every turn
  MUST be accepted by `InterferenceOrchardPuzzle.apply`.
- **FR-R03G1502-005**: The solver MUST be bounded by a work budget counted in visited search nodes (the root and every
  prefix extended), and MUST return `undecided(work:)` when the budget runs out before the search ends.
- **FR-R03G1502-006**: Results MUST be `solved(witness)`, `trivial(witness)`, `unsolvable(work:, certificate:)` or
  `undecided(work:)`; the witness carries the target, moves, changed entries, solution count, work, contrast,
  certificate and `contradictsFlag` (clarification 10).
- **FR-R03G1502-007**: The puzzle MUST expose the board rule of clarification 9 (`InterferenceOrchardPuzzle.isBoard`),
  and the solver MUST refuse a start that is not a board before any work.
- **FR-R03G1502-008**: For a solved or trivial witness the solver MUST report the contrast of clarification 7 through
  the shared `PuzzleContrast`, or no contrast (nil) when none exists.
- **FR-R03G1502-009**: A witness checker MUST re-verify a witness from the level's start setting using only the public
  rules: the puzzle accepts every turn, the target is reached and `physicalJudge` is `solved`; and the play over the
  witness actions plus a commit ends `solved` exactly when the turns fit the level budget and the level is not
  `certifiedImpossible`.
- **FR-R03G1502-010**: A replay digest MUST hash the play's state fingerprint before the first action and after each
  action through the shared `PuzzleReplay` and `FingerprintChain`, refused actions included (their state is
  unchanged).
- **FR-R03G1502-011**: Every input MUST be validated before any work: a work budget outside 1 … 100,000,000 or a start
  that is not a board is refused with a typed `ReasonCodedError` (reason code `r3-g15.solver`).
- **FR-R03G1502-012**: The witness MUST convert to the R03-F07 shape (solution moves, shortest, explored), and
  `PuzzleValidator.certify` MUST agree with it on small levels (valid, shortest equal to the move count).

### Input schema (proposal)

| Field | Type | Rule |
|---|---|---|
| `level` | `InterferenceOrchardLevel` | any valid level (R03-G15-01) |
| `start` | `OrchardSetting` | a board of the level (clarification 9); default the level's start |
| `budget` | integer | work budget in nodes, 1 … 100,000,000; default 4,000,000 |
| `actions` (replay) | `[InterferenceOrchardAction]` | any list; refused actions are recorded as unchanged states |
| `witness` (checker) | solver witness | checked against the level's start only |
| `certificate` (checker) | `ProductRefutation` | checked against the level alone; domain sizes 4, 12 per turnable emitter |

### Key Entities

- **Witness**: the target setting, the turns, the changed entries, the solution count, the work, the contrast, the
  certificate and the flag contradiction.
- **Contrast**: one puzzle move from the target and the judgement it earns.
- **Certificate**: the shared refutation over the dial domains (power 4, phase 12 per turnable emitter).
- **Replay digest**: the fingerprint chain over a play.

## Success Criteria *(mandatory)*

- **SC-R03G1502-001**: For every R03-G15-01 fixed level and at least 20 small fixed levels (each at most 2,304
  settings), the verdict, move count and solution count equal an independent brute force, and every witness passes the
  checker. The predictions of the independent model for the fixed levels are listed in §Model predictions.
- **SC-R03G1502-002**: The search equals a plain enumeration on 100% of the small levels.
- **SC-R03G1502-003**: The budget is honoured: a fixed level returns `undecided` at a budget below its need and its
  result at the default, with the reported work equal to the counted nodes; budgets 0 and 100,000,001 are refused.
- **SC-R03G1502-004**: Every certificate of the small levels is accepted and proves the brute-force count; 3 tampered
  certificates are refused.
- **SC-R03G1502-005**: Every reported contrast's reason equals the physical judgement of the contrast setting; on every
  eligible fixture the play commit after the contrast reports exactly that reason; `r03-g15-cx-still` solved from its
  solving start power 2 phase 11 has no contrast (nil).
- **SC-R03G1502-006**: The replay digest of a fixed 20-action list matches a pinned value on 3 of 3 platforms (host,
  iOS 27.2 and 26.5 simulators), and one changed action changes it.
- **SC-R03G1502-007**: `PuzzleValidator.certify` agrees with the solver (valid, shortest equal to the move count) on
  every small solvable level with a unique solution, and the move count equals a breadth-first move count.
- **SC-R03G1502-008**: The three counterexamples below are reported exactly as written, every R03-G15-01 pin is
  unchanged, and the API baseline gains no VisualCore line (no shared code changes).

## Model predictions

An independent Python model of the committed R03-G15-01 kernel and of the shared search was built in the scratchpad
on 2026-12-25 (its own cosine list and judgement text). It reproduces the values that R03-G15-01's tests pin for the
ten fixed levels (start intensities, start judgements with the physical reading of `r03-g15-cx-scorch`, start turn
counts, solution counts 1 / 0 / 1 / 12 / 2 / 4 / 3 / 1 / 1 and grove's 980, the fixture's `fxSolution` and
`fxWitness`), with no disagreement. Its node count follows `ProductSearch`: the budget is checked, the work counted and
the prefix judged on every pass, the root included; a dead end or a full setting does not descend. No prefix is
refuted before it is full, so the work is fixed by the number of turnable emitters (53, 2,549 or 122,357) and the
certificate lists every setting (48, 2,304 or 110,592 entries). A brute force over every setting and a breadth-first
count over the turns confirm every verdict, move count and solution count below (breadth-first on the nine levels with
at most two turnable emitters). Predictions for the fixed levels (default start and budget; "a0 −1" is a power turn of
emitter 0, "p1 +1" a phase turn of emitter 1):

| Level | Verdict | Moves / budget | Solutions | Work | Certificate entries | Target (powers; phases) | Turns | Contrast |
|---|---|---|---|---|---|---|---|---|
| `r03-g15-fx-small` | solved | 4 / 8 | 1 | 2,549 | 2,304 | 2, 2, 2; 3, 6, 8 | a0 +1, a1 −1, p1 +1 ×2 | a0 +1, `unripe::1:` |
| `r03-g15-cx-scorch` | unsolvable | — / 6 | 0 | 53 | 48 | — | — | — |
| `r03-g15-cx-delay` | solved | 5 / 6 | 1 | 53 | 48 | 3, 3; 9, 5 | p0 −1 ×5 | a0 −1, `unripe::0:` |
| `r03-g15-cx-off` | solved | 3 / 6 | 12 | 53 | 48 | 0, 2; 8, 0 | a0 −1 ×3 | a0 +1, `unripe:1::2` |
| `r03-g15-strip` | solved | 1 / 4 | 2 | 53 | 48 | 2; 0 | p0 −1 | a0 +1, `unripe:0::` |
| `r03-g15-duo` | solved | 4 / 12 | 4 | 2,549 | 2,304 | 1, 2; 0, 2 | p0 +1, a1 +1, p1 +1 ×2 | a0 +1, `unripe:0,1,2::` |
| `r03-g15-quad` | solved | 8 / 20 | 3 | 2,549 | 2,304 | 2, 3, 2, 3; 8, 5, 11, 2 | a0 −1, p0 +1 ×3, p2 +1 ×4 | a0 +1, `unripe:0,5::3,4` |
| `r03-g15-tall` | solved | 6 / 10 | 1 | 53 | 48 | 1, 2, 1; 0, 9, 5 | a1 +1, p1 −1 ×5 | a1 +1, `unripe:0,3::1` |
| `r03-g15-even` | solved | 5 / 16 | 1 | 53 | 48 | 1, 1; 3, 7 | a1 −1 ×2, p1 −1 ×3 | a1 +1, `unripe:5::1` |
| `r03-g15-grove` | solved | 8 / 60 | 980 | 122,357 | 110,592 | 3, 0, 3, 0; 5, 1, 3, 8 | p0 +1 ×2, a1 −1 ×3, a3 −1 ×3 | p0 +1, `unripe:0,1,2,3,4::` |

(— means no witness.) Every witness fits its level budget; `r03-g15-fx-small`'s target and turns are R03-G15-01's
pinned `fxSolution` and `fxWitness`. The dead ends of `r03-g15-cx-scorch` split by constraint as {0: 3, 1: 45}, so its
`certifiedImpossible` flag is honest. `r03-g15-grove` is the largest certificate any legal level can have (3 turnable
emitters): 110,592 entries, within the 131,072 limit (65,536 would drop it); the budget of 4,000,000 is 32.7 times its
work. Its witness switches two emitters off (powers 0), a solution a player can find by ear. Two further model levels
pin the keeper's order: `r03-g15-cx-keep` (2 × 2, one emitter on (1, 1) power 2 phase 10, nothing pinned, growth spot
(1, 0), dormant spot (0, 0), wave number 3, light threshold 6, scorch cap 18, budget 8; 3 solutions) keeps power 2
phase 1 (3 turns p0 +1, 1 changed entry) over the earlier power 1 phase 0 (3 turns, 2 changed), and `r03-g15-cx-cheap`
(4 × 4, one emitter on (1, 3) power 3 phase 5, growth spot (2, 2), dormant spot (1, 0), wave number 4, light threshold
23, scorch cap 35, budget 8; 3 solutions) keeps 4 turns changing 2 entries (a0 −1, p0 +1 ×3, to power 2 phase 8) over
5 turns changing 1 (power 3 phase 10).

The proposed 20-action replay list on `r03-g15-fx-small` (budget 8, emitter 2 pinned, start powers 1, 3, 2 phases
3, 4, 8), with each action's expected result from the model:
1. undo t0 → nothingToUndo; 2. redo t0 → nothingToRedo; 3. turn a1 +1 t1 → powerStop; 4. turn a2 +1 t1 →
pinnedEmitter; 5. turn p3 +1 t1 → unknownDial; 6. turn p0 +2 t1 → badDirection; 7. turn p0 −1 t1 → accepted (1 move);
8. turn a0 +1 t1 → staleTick; 9. commit t2 → failedCommit `unripe:0:1:`; 10 … 16. turn p0 +1, a0 +1, a1 −1, p1 +1,
p1 +1, p1 +1, p1 −1 at t3 … t9 → accepted (8 moves, the solving setting `fxSolution`); 17. turn `a01` +1 t10 →
unknownDial (leading zero); 18. turn p0 +1 t10 → budgetExhausted; 19. commit t11 → solved; 20. undo t12 → levelEnded.
The digest is printed on the first run, pinned, and must agree on the second run and both simulators; one changed
action (action 7 with +1) changes it. Accepted undo, redo and restart are pinned by R03-G15-01's play tests.

## Replay, invalid actions, UI and limits

- **Replay strategy:** the solver is a pure function of level, start and budget. The replay digest is pinned on the
  host and both simulators, so it is equal across process launches.
- **Invalid action:** an invalid request is refused with a typed error and nothing is computed. Invalid play actions
  keep R03-G15-01's typed rejections and cues (`unknownDial`, `badDirection`, `pinnedEmitter`, `powerStop`,
  `budgetExhausted`, `staleTick`, `levelEnded`, `nothingToUndo`, `nothingToRedo`); the replay digest records the
  unchanged state after each one.
- **UI behaviour:** none in this feature. Hints (R03-G15-07) will use the witness and the contrast.
- **Code-only art acceptance:** this feature draws nothing. GL screenshots captured from the renderer start with the
  scene and look features (R03-G15-04 and R03-G15-05).
- **Limits:** default work budget 4,000,000 nodes; certificates up to 131,072 entries; test levels stay small (the
  three-emitter grove is solved once), so that each test class runs in under 30 seconds locally (measured, not
  asserted on CI).

## Counterexamples (real cases the solver must catch)

All three were checked by the independent model's enumeration of every setting on 2026-12-25; the tests repeat it.

1. **The power dial stops (a line, not a ring).** `r03-g15-cx-off` (R03-G15-01's counterexample 3; 48 settings): the
   start (power 3 phase 8) scorches all three spots; only emitter 0 off solves. The solver must return `solved` in 3
   turns (a0 −1 three times, to power 0 phase 8; 12 solutions, work 53, 48 certificate entries) with contrast a0 +1,
   `unripe:1::2`. A solver that let the power wrap would claim 1 turn (a0 +1, 3 → 0), which the puzzle refuses
   (`powerStop`); with budget 2 it would also call the level within budget.
2. **A dishonest impossibility flag.** `r03-g15-cx-flag` (proposal; 48 settings): the data of `r03-g15-cx-delay`
   (emitters (3, 1) power 3 phase 2 and (3, 2) power 3 phase 5, emitter 1 pinned, growth spots (0, 2) and (0, 3), wave
   number 2, light threshold 16, scorch cap 28, budget 6) with `certifiedImpossible` true. The play's commit says
   `impossible` at every setting, but the physical search must return `solved` in 5 turns (p0 −1 five times, to power
   3 phase 9; 1 solution, work 53) with `contradictsFlag` true, so that R03-G15-03 refuses the level. A solver that
   trusted the flag, or judged with `judge` instead of the physical judgement, would report `unsolvable`. Its honest
   twin `r03-g15-cx-scorch` returns `unsolvable` with a 48-entry certificate that the checker accepts with count 0.
3. **The contrast skips a stop and a move that still solves.** `r03-g15-cx-stop` (proposal; 48 settings): 2 × 3, one
   emitter on (1, 1) power 3 phase 4, nothing pinned, one growth spot on (0, 2), wave number 4, light threshold 27,
   scorch cap 43, budget 8. The start reads `unripe::0:`. The solver returns `solved` in 3 turns (p0 +1 three times,
   to power 3 phase 7, intensity 42; 5 solutions). At the target the puzzle offers a0 −1, p0 +1, p0 −1 (a0 +1 is left
   out at power 3); a0 −1 still solves (power 2 phase 7), so the contrast is p0 +1 with `unripe:0::` (the spot
   scorches). A contrast that took the first listed move, or offered a0 +1, would report a turn that is no rejection
   case or that the play refuses.

The no-contrast level of SC-R03G1502-005 is `r03-g15-cx-still` (proposal; 1 × 2, one emitter on (0, 0) power 0 phase
11, nothing pinned, one growth spot on (0, 1), wave number 2, light threshold 16, scorch cap 48, budget 8; 11 of 48
settings solve; the start reads `unripe::0:`): from its start the solver returns `solved` in 1 turn (a0 +1, to power 1
phase 11; work 53) with contrast a0 −1, `unripe::0:`; from the solving start power 2 phase 11 it returns `trivial` with
0 turns and no contrast (all four turns, a0 ±1 and p0 ±1, still solve).

## Rejection as a duplicate

The feature is rejected in any of these cases:

- `InterferenceOrchardCore` already has a solver;
- it would add a second search, certificate, cheapest-solution keeper, contrast loop, fingerprint chain, replay loop
  or ring and line arithmetic beside the shared pieces, or a private copy of `CheapestDialSearch.run`;
- it would add a second judgement, intensity sum or scorch test beside the field's `firstViolation`, `violates` and
  `physicalJudge`.

None of these holds (checked 2026-12-25: `InterferenceOrchardCore` holds the level, field, play and puzzle only).

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass; the simulator tests pass with the replay digest on both runtimes.
- The API baseline is unchanged; every R03-G15-01 pin is unchanged.
- The reference regression passes in two chunks, and the gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/InterferenceOrchard/Core/InterferenceOrchardSolver.swift`: the search, the witness,
  the turn order, the contrast, the results and the errors.
- `Packages/ExperiencesRound03/InterferenceOrchard/Core/InterferenceOrchardReplay.swift`: the replay digest, the
  witness actions, the witness and certificate checkers, and the R03-F07 parts.
- Edit: `InterferenceOrchardPuzzle.swift` gets `isBoard(_:)` (FR-R03G1502-007).
- Tests: `InterferenceOrchardSolverTests.swift` and `InterferenceOrchardReplayTests.swift` in
  `InterferenceOrchard/CoreTests/`.

## Assumptions

- Every board is reachable from every other board by legal turns (a phase wraps, a power moves within 0 … 3), so the
  move count of clarification 3 is the true fewest-moves distance; the tests check it against `PuzzleValidator` and a
  breadth-first count on small levels.
- Curriculum caps, such as move bands per world, distinct dials per world and the visible uniqueness of an orchard
  with an emitter off, are R03-G15-03's rules, not solver limits.
- The certificate of a three-emitter level lists every one of its 110,592 settings; its memory is bounded by
  arithmetic in the plan and the size is measured once on the host, not asserted on CI.
- **Traceability:** builds on R03-G15-01 (the level, field, play and puzzle contract; pass 2026-12-25), on R03-G03-02
  (the shared search, certificate and chain; pass 2026-12-04), on R03-G06-02 (the shared replay loop; pass
  2026-12-05), on R03-G07-02 (the shared keeper and contrast search; pass 2026-12-06), on R03-G11-02 (the lifted
  search-and-keep step; pass 2026-12-25) and on R03-G14-02 (the model solver over the same line-and-ring shape; pass
  2026-12-25).
- **Source provenance:** round3.md (the Interference Orchard design: coordinate emitter phases so growth spots light
  up on distant trees, quantized frequency ratios and phases, the solver basis "bounded integer-frequency enumeration +
  adaptive swept-segment collision", a machine-checkable win witness, rejection cases and a replay hash equal across
  launches).
