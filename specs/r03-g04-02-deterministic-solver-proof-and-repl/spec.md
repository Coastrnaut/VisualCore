# Feature Specification: R03-G04-02 — Harmonic Archipelago: deterministic solver, proof and replay

**Feature Branch**: `r03-g04-02-deterministic-solver-proof-and-repl` (spec directory only; work on `main`)

**Created**: 2026-12-04

**Status**: Draft

**Ledger gate**: R03-G04-02 (migration ledger, game feature of experience R03-G04) · FR-R03G0402-###,
SC-R03G0402-###, T-R03G0402-###

**Input**: the archived R03-G04-02 `/speckit-specify` prompt (round3.md line 4453) with the canonical overrides of the
invocation. Feature contract: "Make solver produce machine-checkable win witness and rejection cases; replay hash
equal across process launches." Solver basis: "bounded integer-frequency enumeration + adaptive swept-segment
collision".

Canonical overrides:

- **Packaging (ADR-0009).** This feature extends `HarmonicArchipelagoCore` in `Packages/ExperiencesRound03`
  (R03-G04-01, pass 2026-12-04) and adds no app target. Levels and their curriculum are R03-G04-03's work. This
  feature works on any valid level, including the ten fixtures of R03-G04-01.
- **Device-only items:** none (pure logic). **Owner-only items:** none. No device work before ImplementationLock-100.
- **Shared features used:**
  - R03-G03-02 (`ProductSearch`, `ProductRefutation`, `RefutationChecker`, `FingerprintChain` in
    VisualCoreSimulation): the search, its certificate and the replay digest.
  - R03-F07 (`LevelWitness`, `LevelPipeline`): the witness is shaped so that R03-G04-03 can store it.
  - R02-F23 (`PuzzleValidator`): an independent check of small levels through `HarmonicArchipelagoPuzzle`.
  - R03-G04-01: the judge, `PolylineCourse`, the play and the puzzle contract.
- **Reuse (owner ruling of 2026-12-03).** Harmonic Helix, Ripple Clockwork and Prism Symphony each compute the same
  ring arithmetic in their solvers. That arithmetic is the circular distance min(d, n − d) for d = (target − start)
  mod n, and the single ±1 turns the shorter way round, with + on an exact half. This feature proposes it as one
  shared, game-free VisualCoreMath piece. All three games adopt it with every pin unchanged, and Harmonic Archipelago
  uses it. Nothing else is copied: the search and certificate are the shared R03-G03-02 pieces, unchanged.
- **Model:** R03-G03-02 (Prism Symphony's solver: constraint checks at the earliest decision, a refutation certificate
  as the uniqueness proof, a contrast and a replay digest) supplies the result shape. Each Harmonic Archipelago
  constraint depends on a known set of islands:
  - a bridge's stones and volumes on its two islands;
  - a crossing pair's clearance on the islands of its two bridges.
  So each constraint can be decided as soon as the last of its islands' controls is set.

## Product meaning

For any level, the solver answers whether the islands can be tuned so that every bridge holds for all 7 membrane
ticks. If they can, it returns:

- the setting a player reaches with the fewest single tunes, and the tunes themselves;
- the fewest moves any solution needs;
- how many settings solve the level, and whether the solution is unique.

It also returns two things a checker can verify without trusting the solver. The first is a proof of the solution
count, including that no other setting solves the level. The second is one tempting wrong tune that the level
rejects, with its reason. Replaying any list of actions gives a hash that is the same in every process and on every
platform.

## Clarifications

### Session 2026-12-04 (specify; decisions recorded autonomously)

- Q: What are the search variables? → A: The **controls**, in island order. For each adjustable island its mode
  control comes first (when it has more than one mode; domain the mode-list length, value the mode index), then its
  phase control (when it has more than one step; domain the step count, value the phase step). Fixed controls are not
  variables. This is exactly the order of `HarmonicArchipelagoPuzzle.moves(in:)`.
- Q: What are the constraints, and when are they decided? → A: They are numbered in two groups.
  - **Bridge constraints** come first, one per bridge in level order. A bridge constraint holds when, at every tick
    0 … 6, the bridge enters all its stones in order and touches no volume.
  - **Clearance constraints** come next, when the clearance is above 0: one per bridge pair i < j, in pair order. A
    clearance constraint holds when, at every tick, the two bridges keep the clearance, with the shared-island
    exemption of R03-G04-01.
  - Each constraint's **decision depth** is 1 + the number of the last variable among its islands' controls, or 0
    when those islands are fixed (second-pass clarification 1). After each assignment, every constraint decided at
    that depth is checked in number order. The first violated one ends the branch as a dead end that names it.
  - This is exact: the level is solved exactly when every constraint holds (FR-R03G0402-002), so a dead end never
    contains a solving setting.
- Q: Which cost does the witness minimise? → A: The **tune distance**: the sum over the variables of the circular
  distance from the start on that control's ring (tunes wrap). It is the move count of the single ±1 tunes, the gesture
  the player makes and the length `PuzzleValidator` computes.
  - Ties go to the fewest changed controls, then to the lexicographically smallest variable vector.
  - Separately, the result reports **fewest moves**: the minimum, over all solving settings, of the number of changed
    controls. A set costs 1 move, so a level can be won within its budget exactly when fewest moves ≤ budget.
- Q: What is the proof? → A: The shared `ProductRefutation` of the search. The game's judgements for the checker come
  from its public rules only:
  - "does this prefix violate constraint c" evaluates that constraint with the prefix's controls, and the rest at the
    start;
  - "is this setting solved" is the judge.
  The certificate is kept up to 65,536 entries. Past that the result keeps its verdict and counts, and `certificate:
  nil` says that the proof was not kept.
- Q: Which wrong tune is the rejection case? → A: The first puzzle move from the witness target, in
  `moves(in:)` order, whose judgement does not solve, together with the reason a commit gives (`missedStone`,
  `touchedVolume` or `crossing`). The result is `noContrast` when every single move still solves.

### Session 2026-12-04 (clarify, second pass; resolved autonomously from the committed code)

The answers below were read from the committed sources: `ProductSearch.run(domainSizes:budget:keepLimit:violated:
onSolution:) throws(ProductSearchError) -> ProductSearchOutcome` and `RefutationChecker.verify(_:violates:solves:)
throws(RefutationError) -> Int` in `VisualCoreSimulation/ProductRefutation.swift`; `FingerprintChain` (`append`,
`digest`, `static digest(_:)`); `PrismSymphonySolver` and `PrismSymphonyReplay`; the ring helpers
`HarmonicHelixSolver.turnsBetween`/`circularDistance`, `RippleClockworkSolver.movesBetween` (its dial part) and
`PrismSymphonySolver.turnDistance`/`turnsBetween`; and `HarmonicArchipelagoField.judge`, `samples`, `judgeTick`,
`firstCrossing` and `exemption`, `HarmonicArchipelagoPlay` and `HarmonicArchipelagoPuzzle`.

- Q: At which search node is a constraint checked, and how is a prefix judged? → A: `ProductSearch` calls
  `violated(prefix)` once per visited node, the root being the empty prefix. A constraint's **decision depth** is 1 +
  the largest variable number among its islands' controls, or 0 when those controls are all fixed. At a node of
  prefix length L, the constraints of depth L are evaluated in number order, and the first that fails is returned.
  - The prefix is turned into settings by putting the assigned values on their controls and the start values on the
    rest. Fixed controls stay 0.
  - A bridge depends on its `from` and `to` islands, the only oscillators `samples` reads. Its fixed modes depend on
    no control.
  - A clearance pair depends on the islands of both bridges. The exemption is level structure only.
  - Rejected: checking every constraint at every node, which is exact but wasteful. Also rejected: a lookahead
    bound, which is not exact.
- Q: How can the witness's tunes be checked, given that the play refuses a tune once the move budget is spent? → A:
  The **tunes** are checked only through the puzzle contract (`HarmonicArchipelagoPuzzle.apply`), which has no
  budget. They must reach the target in exactly the tune distance.
  - The **play** check uses the **sets**: one `setMode` or `setPhase` per changed control, in variable order, on ticks
    1, 2, …, then a commit. It requires `solved` exactly when the target's changed controls are within the budget and
    the level is not `certifiedImpossible` (implement amendment I3).
  - FR-R03G0402-004 and FR-R03G0402-009 are worded this way.
  - Rejected: sending the tunes through the play, which fails on any witness longer than the budget.
- Q: What is the contrast's reason, and how is it checked when the budget is short? → A: The contrast is
  `ArchipelagoContrast(move: HarmonicArchipelagoPuzzle.Move, reason: ArchipelagoReason)`. The reason is
  `HarmonicArchipelagoField.judge(level, settings: next).reason` for the first move of `moves(in: target)` whose
  `apply` result does not solve. `blocked(reason)` carries the judge's reason directly, so this is the reason a commit
  gives while moves remain.
  - The play-level test (sets, the contrast tune, then a commit, giving `blocked(reason)`) runs on the fixtures where
    the target's changed controls + 1 < budget, so that a move remains, and the level is not `certifiedImpossible`.
  - Everywhere else the reason is checked against the judge.
  - Rejected: a separate block type. Prism needed one; here the play reuses `ArchipelagoReason`.
- Q: What shape does the shared ring-turn piece have, and what adopts it? → A: The piece is `public enum RingTurns` in
  VisualCoreMath, with two members:
  - `static func distance(from:to:count:) -> Int`, giving min(d, n − d) for d = (to − from) mod n with a
    non-negative remainder;
  - `static func plan(from:to:count:) -> (delta: Int, count: Int)`, which is +1 when d ≤ n − d and −1 otherwise,
    with count min(d, n − d) and (+1, 0) for d = 0.
  - Each precondition is count ≥ 1.
  - Helix's `turnsBetween` and `circularDistance`, Ripple's dial loop in `movesBetween` and `cost`, and Prism's
    `turnDistance` and `turnsBetween` forward to it. Their signatures, outputs and pins stay unchanged. Ripple's ratio
    part is linear, not a ring, and stays as it is.
  - Rejected: a generic over move types, which adds API without a second use.
- Q: From which start does the witness checker verify, and what are the public names? → A: Verification starts from
  the **level's start settings**, like `PrismSymphonyReplay.verify`. A solve with another `start` serves queries only.
  - The names mirror R03-G03-02:
    - `HarmonicArchipelagoSolver.solve(_:start:budget:) throws(ArchipelagoSolverError) -> ArchipelagoSolverResult`,
      with `defaultBudget` 1,000,000, `maxBudget` 100,000,000 and `certificateLimit` 65,536;
    - `ArchipelagoSolverError.budget(Int)` and `.start(String)` ("count", or "island <i>"), with reason code
      `r3-g04.solver`;
    - `ArchipelagoWitness` (`target`, `tunes`, `fewestMoves`, `solvingSettings`, `work`, `contrast`, `certificate`,
      plus the computed `tuneCount` and `isUnique`).
  - `HarmonicArchipelagoReplay` offers `digest(_:actions:)`, `tuneActions(for:)`, `setActions(_:witness:)`,
    `verify(_:witness:)`, `verifyCertificate(_:certificate:)` and `pipelineParts(_:)`.
  - The field's evaluators are `HarmonicArchipelagoField.bridgeHolds(_:bridge:settings:) -> Bool` and
    `clearanceHolds(_:first:second:settings:) -> Bool`. Each evaluates all 7 ticks through the same per-tick code as
    the judge.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every solvable level has a minimal, checkable witness (Priority: P1)

The engineer asks the solver for a level's witness. Within a work budget, the solver searches the islands' controls
and returns:

- the target setting;
- the tune list from the start, single ±1 tunes the shorter way round, of minimal length;
- the fewest moves;
- the number of solving settings.

A checker replays the tunes through the rules, commits, and confirms `solved` without using the solver.

**Independent Test**:

- On the R03-G04-01 fixtures with at most 4,096 settings, and on at least 20 small fixed levels, every witness replays
  to `solved`.
- Its tune count, fewest moves and solving count equal an independent brute force over all settings, judged with the
  public judge only.

**Acceptance Scenarios**:

1. **Given** a solvable level, **When** the solver runs, **Then**:
   - the witness tunes, applied through the puzzle contract, reach the target;
   - the target's sets, played through `HarmonicArchipelagoPlay` and committed, end in `solved` when the fewest moves
     are within the budget;
   - no solving setting has a smaller tune distance.
2. **Given** a level with no solving setting, **Then** the solver returns `unsolvable` with the work spent and a
   certificate, never a wrong witness.

### User Story 2 - The search decides constraints early, backtracks and fails closed (Priority: P1)

The search never runs unbounded. Its work budget is counted in visited search nodes. Each constraint is checked at its
decision depth, and a branch that violates it is abandoned. A level whose search would exceed the budget returns
`undecided` with the work spent; it is never reported as solvable or unsolvable on partial evidence.

**Independent Test**:

- A level that needs more work than a small budget returns `undecided`, and with an ample budget it returns its result.
  The reported work equals the counted nodes.
- On every small level, the early-deciding search and a plain enumeration (every setting judged) give identical
  results: witness, counts and verdict.

### User Story 3 - Uniqueness and impossibility are proven, not asserted (Priority: P1)

Every decided level within the certificate limit gets a refutation certificate in its result. The shared checker
re-verifies it from the level alone and confirms the solution count. For a unique level that count is 1. For an
unsolvable level, such as one whose stone no setting reaches, it is 0. The `certifiedImpossible` fixture ha-10 is the
solvable span with the flag set, so the solver finds its witness and exposes the defect (implement amendment I4).

**Independent Test**:

- Every certificate of the small levels is accepted, and its count equals the brute force.
- Three tampered certificates are refused: a dead end whose constraint is not violated, a gap, and a listed solution
  that is not solved.

### User Story 4 - Each level carries a rejection case (Priority: P1)

For a solvable level, the solver returns one contrasting single tune from the witness target. The rules judge it as
not solved, and the solver gives the reason a commit would report, so that tests and hints can show "this nearly
works, but…".

**Independent Test**:

- For each solvable fixture with target changes + 1 < budget that is not `certifiedImpossible`, play the witness's sets,
  then the contrast as one tune, then commit. The result is exactly `blocked(reason)` with the reported reason. On
  every other fixture the reason equals the judge's reason for the contrast setting.
- A level where every single tune from the witness still solves reports `noContrast`.

### User Story 5 - Replays hash identically across launches and platforms (Priority: P2)

Any action list replayed on a level gives a replay digest: the shared fingerprint chain over the state before the
first action and after each action. The digest is the same in every process launch and on every platform, and a
changed action changes it.

The shared ring-turn arithmetic is adopted by Harmonic Helix, Ripple Clockwork and Prism Symphony with every pin
unchanged.

**Independent Test**:

- The digest of a fixed 20-action list on a fixed level equals a pinned constant on the host and both simulators, and
  one changed action gives a different digest.
- The solver, replay and curriculum pins of the three adopting games still pass.

### Edge Cases

- **The start setting already solves:** the result is `trivial`, with 0 tunes and 0 moves. Level authoring in
  R03-G04-03 rejects trivial levels.
- **Ties:** clarification 3 decides them: tune distance, then changed controls, then lexicographic variables.
- **Tune direction:** each control turns the shorter way round its ring; a tie (exactly half the ring) turns +1. A ring
  of 2 therefore always turns +1.
- **Fixed islands** have no variables. A constraint that depends only on fixed islands is decided at depth 0. So a
  level whose fixed part already fails is `unsolvable`, with a single dead end covering the whole space.
- **A bridge whose islands are both fixed, between adjustable ones**, is still checked at depth 0, before any variable
  is set.
- **Clearance 0** gives no clearance constraints.
- **A drift that breaks a bridge only at a later tick:** every constraint covers all 7 ticks, so the drift fixture
  (failing first at tick 4) is solved or refuted exactly as the judge says.
- **`certifiedImpossible` levels** are judged like any level. A result of `unsolvable` with a certificate proves the
  flag honest; a witness on such a level is a level defect, and the test reports it.
- **A witness that needs more moves than the budget:** the solver reports the true minima, and the checker returns
  false when fewest moves exceed the level's budget.
- **Work budget limits:** a budget of 0 or below, or above 100,000,000, is refused. The default is 1,000,000 nodes.
- **Huge levels:** 8 islands of 8 modes and 16 steps give 2⁵⁶ settings. Counts saturate at 2⁶², and the search ends at
  its budget.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0402-001**: The solver MUST search the controls depth first, in the order of clarification 1. Each
  constraint MUST be checked at its decision depth (clarification 2) by the shared `ProductSearch`, with ascending
  values.
- **FR-R03G0402-002**: The constraint checks MUST be exact.
  - A setting is solved by the judge exactly when every bridge constraint and every clearance constraint holds. This
    MUST be proven on every setting of the small levels.
  - A dead end never contains a solving setting.
  - Every setting the judge solves is reported.
- **FR-R03G0402-003**: The witness MUST minimise the tune distance from the start, with the tie-break of clarification
  3, and the result MUST report the fewest moves.
- **FR-R03G0402-004**: The witness MUST list single ±1 tunes in variable order, each the shorter way round, as
  `HarmonicArchipelagoPuzzle.Move`s that the puzzle contract accepts. `tuneActions(for:)` turns them into
  `tuneMode`/`tunePhase` actions on ticks 1, 2, …, which the play accepts while the budget lasts (second-pass
  clarification 2).
- **FR-R03G0402-005**: The solver MUST be bounded by a work budget counted in visited search nodes: the root and every
  single control assignment. Exceeding it MUST give `undecided(work:)`, never a verdict.
- **FR-R03G0402-006**: Results MUST be `solved(witness)`, `trivial(witness)`, `unsolvable(work:, certificate:)` or
  `undecided(work:)`, each deterministic. Solved and trivial carry the solving count, the uniqueness flag and the
  certificate, or nil past 65,536 entries.
- **FR-R03G0402-007**: The game MUST expose constraint evaluators built from the R03-G04-01 field: does bridge b hold,
  and does pair (i, j) keep the clearance, each over all 7 ticks for given settings. The judge's behaviour and every
  R03-G04-01 pin MUST stay unchanged.
- **FR-R03G0402-008**: For a solved or trivial witness, the solver MUST report the contrast of clarification 5, or
  `noContrast`.
- **FR-R03G0402-009**: A witness checker MUST re-verify a witness from the level's start settings, using only the
  public rules:
  - the tunes, applied by the puzzle contract, reach the target with a count equal to the tune distance;
  - the sets of the changed controls, played and committed, give `solved`, one move each and within the budget.
  A certificate checker MUST verify a certificate through `RefutationChecker` with the game's public judgements.
- **FR-R03G0402-010**: A replay digest MUST hash the state fingerprint before the first action and after each action,
  accepted or rejected, through the shared `FingerprintChain`.
- **FR-R03G0402-011**: A shared, game-free ring-turn piece MUST be provided in VisualCoreMath, with `///` docs, an API
  baseline update and its own tests. It gives the circular distance and the shorter-way ±1 turn plan, with + on an
  exact half. Harmonic Helix, Ripple Clockwork and Prism Symphony MUST adopt it with every pin unchanged.
- **FR-R03G0402-012**: Every input MUST be validated before any work. A work budget outside 1 … 100,000,000, or start
  settings of the wrong count or out of range, MUST be refused with a typed error (`r3-g04.solver`).
  - The witness MUST convert to the R03-F07 shape, and `PuzzleValidator.certify` MUST agree with it on small levels.
  - New game code goes into new files of `HarmonicArchipelagoCore`, with tests in `HarmonicArchipelagoCoreTests`.

### Input schema (proposal)

- **Solve request:**
  - `level`;
  - `start`: settings, by default the level's start settings;
  - `budget`: 1 … 100,000,000, by default 1,000,000.
- **Witness:**
  - `target`: the settings;
  - `tunes`: ±1 puzzle moves, plus `tuneCount`;
  - `fewestMoves`;
  - `solvingSettings`: a count, saturating at 2⁶²;
  - `isUnique` and `work`;
  - `contrast`: a move with its reason, or `noContrast`;
  - `certificate`, or nil.
- **Constraint numbering:** bridges 0 … B − 1, then the clearance pairs (i < j) in pair order when the clearance is
  above 0.
- **Replay digest:** the hex SHA-256 over the fingerprint lines, each 64 hex characters followed by LF.

Impossible states, each refused or never produced:

- a witness whose tunes do not solve, or whose tune count differs from the distance from the start to the target;
- a contrast that still solves;
- a verdict produced past the budget;
- a dead end that contains a solving setting, or a certificate that does not tile the setting space;
- a uniqueness claim with a solving count other than 1;
- a constraint decomposition that disagrees with the judge on any setting.

### Key Entities

- **Solve request:** level, start and budget.
- **Solver result:** `solved`, `trivial`, `unsolvable` or `undecided`.
- **Witness:**
  - target and tunes, with the tune count;
  - fewest moves, solving count and uniqueness;
  - work, contrast and certificate.
- **Constraint:** a bridge or a clearance pair, with its islands and its decision depth.
- **Replay digest:** a hex string.
- **Ring turns (shared):** a circular distance and a turn plan, giving a direction and a count.

## Success Criteria *(mandatory)*

- **SC-R03G0402-001**: For every R03-G04-01 fixture with at most 4,096 settings, and for at least 20 small fixed
  levels, every witness replays to `solved`. Its tune count, fewest moves and solving count equal a brute force in
  100% of cases.
- **SC-R03G0402-002**: The early-deciding search equals a plain enumeration on 100% of the small levels. The constraint
  decomposition equals the judge on every setting of those levels.
- **SC-R03G0402-003**: The budget is honoured:
  - 1 over-budget level gives `undecided`, with work equal to the counted nodes;
  - the same level with an ample budget gives its result;
  - 1 unsolvable level gives `unsolvable`.
- **SC-R03G0402-004**: Every certificate of the small levels is accepted and proves the brute-force count. 3 tampered
  certificates are refused. At least 1 unique and 1 multi-solution level are proven as such.
- **SC-R03G0402-005**: Every reported contrast's reason equals the judge's reason for the contrast setting. On every
  fixture with target changes + 1 < budget that is not `certifiedImpossible`, a commit gives exactly `blocked(reason)`.
  `noContrast` is proven on 1 level.
- **SC-R03G0402-006**: The replay digest of a fixed 20-action list matches a pinned value on 3 of 3 platforms (host and
  the iOS 27.2 and 26.5 simulators), and 1 changed action changes it.
- **SC-R03G0402-007**: `PuzzleValidator.certify` agrees with the solver (valid, with shortest equal to the tune count)
  on at least 5 small levels. At least 4 invalid inputs are refused with `r3-g04.solver`.
- **SC-R03G0402-008**:
  - The host and simulator tests pass, and the CI job runs them.
  - The VisualCore API baseline changes only by the shared ring-turn piece.
  - The Helix, Ripple and Prism pins are unchanged.
  - The reference regression passes 7 of 7.

## Replay, invalid actions, UI and limits

- **Replay strategy:** the solver is a pure function of level, start and budget. The replay digest is pinned on the
  host and both simulators, so it is equal across launches.
- **Invalid action:** an invalid request is refused with a typed error, and nothing is computed.
- **UI behaviour:** none in this feature. Hints (R03-G04-07) will use the witness and the contrast.
- **Code-only art acceptance:** this feature draws nothing. GL screenshots start with the renderer feature R03-G04-04.
- **Limits:**
  - the default work budget is 1,000,000 nodes;
  - certificates hold up to 65,536 entries;
  - test levels stay small, so that each test class runs in under 30 seconds locally (measured, not asserted on CI).

## Counterexamples (real cases the solver must catch)

1. **A tick-0 shortcut.** A solver that checks bridges only at tick 0 accepts the drift fixture of R03-G04-01, which
   holds at tick 0 and breaks at tick 4. Every constraint covers all 7 ticks, and the brute-force comparison with the
   judge catches the shortcut.
2. **A premature clearance check.** Checking a clearance pair when only one bridge's islands are set would use the
   start value of a later island and drop a solving setting. A level whose only solution sets that island last
   catches it, through the early-deciding-versus-plain comparison. So does a wrong shared-island exemption, which the
   decomposition-equals-judge test catches.
3. **A budget cut or a lost branch mistaken for proof.** A solver that stops at its budget, or skips a branch, and
   then reports "unique" or "unsolvable" would certify a bad level. `undecided` is a distinct result, and the
   certificate checker refuses a gap in the tiling.

## Rejection as a duplicate

The feature is rejected in any of these cases:

- `HarmonicArchipelagoCore` already has a solver;
- the feature would add a second search, certificate or fingerprint chain beside the shared R03-G03-02 pieces;
- VisualCoreMath already has a ring-turn piece.

None of these holds (checked 2026-12-04). The three existing copies of the ring arithmetic are internal to the Helix,
Ripple and Prism solvers. This feature adds no second judge and no second puzzle contract.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass. The simulator tests pass with the replay digest on both runtimes.
- The API baseline is updated, and the Helix, Ripple and Prism pins are unchanged.
- The reference regression passes in two chunks, and the gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/VisualCore/Sources/VisualCoreMath/RingTurns.swift`, with tests in
  `Packages/VisualCore/Tests/VisualCoreMathTests/RingTurnsTests.swift`.
- `Packages/ExperiencesRound03/HarmonicArchipelago/Core/HarmonicArchipelagoSolver.swift`: the variables, the
  constraints and their depths, the search, the witness, the contrast and the errors.
- `Packages/ExperiencesRound03/HarmonicArchipelago/Core/HarmonicArchipelagoReplay.swift`: the replay digest, the
  witness and certificate checkers, and the R03-F07 parts.
- Edits:
  - `HarmonicArchipelagoField.swift` gets the public constraint evaluators of FR-R03G0402-007;
  - the Helix, Ripple and Prism solvers adopt the ring turns.
- Tests: `HarmonicArchipelagoSolverTests.swift` and `HarmonicArchipelagoReplayTests.swift` in
  `HarmonicArchipelago/CoreTests/`.

## Assumptions

- A bridge's samples depend only on its two islands' settings, so a bridge constraint depends on those islands and a
  clearance constraint on at most four. This holds by R03-G04-01's field rule.
- Curriculum caps, such as settings per band and certificate size, are R03-G04-03's rules, not solver limits.
- **Traceability:** builds on R03-G04-01 (the rules, judge, play and puzzle contract; pass 2026-12-04) and on
  R03-G03-02 (the shared search, certificate and chain; pass 2026-12-03), and follows their result shape.
- **Source provenance:** round3.md (the Harmonic Archipelago design: the solver basis "bounded integer-frequency
  enumeration + adaptive swept-segment collision", and the witness and negative-test requirements). The integer
  frequencies are the mode lists; the swept segments are R03-G04-01's `PolylineCourse` verdicts, where an uncertain
  verdict counts against the player.
