# Feature Specification: R03-G25-02 — Geode Locksmith: deterministic solver, proof and replay

**Feature Branch**: `r03-g25-02-deterministic-solver-proof-and-repl` (spec directory only; work on `main`)

**Created**: 2026-12-26

**Status**: Draft

**Ledger gate**: R03-G25-02 (migration ledger, game feature of experience R03-G25; depends on R03-G25-01) ·
FR-R03G2502-###, SC-R03G2502-###, T-R03G2502-###

**Input**: the archived R03-G25-02 `/speckit-specify` prompt (round3.md line 26818) with the canonical overrides of
the invocation. Feature contract: "Make solver produce machine-checkable win witness and rejection cases; replay hash
equal across process launches." Math foundation: "vertex planes n·x<=d; polytope clipping with epsilon-scaled robust
predicates". Solver basis: "exact discrete state BFS + convex clipping check on candidate action". Product intent:
"Cut and rotate nested geode rings to align hidden crystalline keys."

Canonical overrides:

- **Packaging (ADR-0009).** Geode Locksmith is experience R03-G25 (`r03-g25.geode-locksmith`, premium) inside the one
  VisualCore app. This feature extends `GeodeLocksmithCore` in `Packages/ExperiencesRound03` (R03-G25-01, pass; sealed
  and recorded by `1f7d07319`; the last commit under `GeodeLocksmith/` is `a59f998c5`, its implement commit) and adds
  no app target, bundle identifier, XcodeGen scheme or store listing. Entitlement is the shared premium purchase
  (UA-F08) through the shared purchase controller; nothing here unlocks or gates a level. Levels and their curriculum
  are R03-G25-03's work; this feature works on any valid level, including the ten fixed levels of R03-G25-01's tests
  (`GeodeLocksmithTestFixtures.swift:85 … 155`).
- **Superseded parts of the source prompt.** The source's price, "no IAP", per-round device campaign and prior-round
  device prerequisites are superseded (ImplementationLock-100 replaces them). **Device-only items:** none (pure
  logic). **Owner-only items:** none. No install, launch or test on a physical device before ImplementationLock-100;
  any later device observation of this solver is tagged for after it.
- **Shared features used (all committed, read on 2026-12-26):**
  - R03-G10-02 and R03-G11-02: the rings-and-lines search `CheapestDialSearch.run(sizes:start:wraps:budget:keepLimit:
    violated:)` (`CheapestDialSearch.swift:68`; `CheapestDialOutcome` `:14`) over `RingTurns.costRows(from:sizes:
    wraps:)` and `RingTurns.steps(from:to:sizes:wraps:)` (`RingTurns.swift:173`, `:209`), with R03-G07-02's
    `CheapestSolution` (`CheapestSolution.swift:12`, `record` `:62`: least cost, then fewest changed, the first of a
    tie kept). Standing Wave Garden is the committed consumer that mixes rings and lines
    (`StandingWaveGardenSolver.swift:27 … 31`, the `wraps` list `:183 … 196`).
  - R03-G03-02 (`ProductSearch.run` `ProductRefutation.swift:104`, `ProductRefutation` `:21`, `RefutationEntry` `:10`,
    `RefutationChecker.verify` `:211`, `RefutationError` `:166`; `FingerprintChain.swift:8`). `ProductSearch` accepts
    up to 64 variables (`maxVariables`, `:82`); a Geode Locksmith level has 2 … 5 (the cut's normal, its offset and
    one per free ring).
  - R03-G07-02 (`PuzzleContrast.first`, `PuzzleContrast.swift:22`), R03-G06-02 (`PuzzleReplay.digest` `:24`,
    `replayed` `:49`), R03-G12-02 (`PuzzleShortestPath.search`, `PuzzleShortestPath.swift:63`; used by the tests as an
    independent oracle only, decision Q14), R03-F07 (`LevelWitness.swift:58`) and R02-F23 (`PuzzleValidator.certify`,
    `PuzzleValidator.swift:26`).
  - R03-G24-02 (Snowflake Foundry, specified, clarified and planned 2026-12-26) and R03-G23-02 (Aurora Geode, recorded
    2026-12-26): the section layout, the RECORD, probe, run-check and CI shapes (§Lessons) and the result set.
  - R03-G25-01: the level (`GeodeLocksmithLevel` `GeodeLocksmithLevel.swift:166`, `GeodeLocksmithState` `:94`, `line`
    `:111`, `GeodeLocksmithEdit` `:122`, `GeodeLocksmithJudgement` `:134`, `maxBudget` 40 `:180`, `certifiedImpossible`
    `:211`, `freeRings` `:356`, `startState` `:363`), the geode (`GeodeLocksmithGeode`: `onCutSide` `:98`, `judge`
    `:137`, `physicalJudge` `:147`, `moves` `:157`, `applied` `:176`, `constraintCount` 2 `:196`, `domainSizes`
    `:203`, `state(_:values:)` `:214`, `firstViolation(_:prefix:)` `:231`, `violates(_:prefix:constraint:)` `:241`,
    `ringID` `:247`, `ring(id:rings:)` `:256`, `readoutHash` `:274`, `judgementDigest` `:283`; all in
    `GeodeLocksmithGeode.swift`), the play (`GeodeLocksmithAction` `GeodeLocksmithPlay.swift:31`, `ActionRejected`
    `:57`, `GeodeLocksmithPlay` `:121`, `fingerprint` `:200`, `apply` `:216`) and the puzzle contract
    (`GeodeLocksmithPuzzle` `GeodeLocksmithPuzzle.swift:18`, `rulesID` "r03-g25-geode-locksmith" `:26`, `moves`
    `:42`, `apply` `:49`, `isSolved` = `physicalJudge` solved `:55`).
- **Reuse (owner ruling of 2026-12-03, CLAUDE.md rule 13).** Every piece above is used unchanged; **no VisualCore
  change is proposed**. A Geode Locksmith state is a product of independent coordinates: the cut's normal and every
  free ring are rings of 6 (a ±1 edit wraps, `applied` `:183 … 187`), the offset is a line −R … R (a ±1 edit stops at
  the ends, `moves` `:166 … 167`), and edits on different coordinates commute. That is exactly the shape the committed
  rings-and-lines `CheapestDialSearch.run` was lifted for, so it carries the whole search; nothing is lifted, because
  nothing new is written that a second game would copy (§Rejection as a duplicate).
- **Which shared search fits, and why.** Three committed searches could carry the solver; the state space decides:
  - the **rings-and-lines `CheapestDialSearch.run`** (chosen): one call gives the exhaustive count, the certificate
    and the solution nearest the start, priced by ring distance on the normal and the rings and line distance on the
    offset, which is the breadth-first edit distance (next bullet), with the ±1 moves to it;
  - the **unit-cost overload** (Snowflake Foundry's and Moire Observatory's) prices every changed entry 1. Here an
    edit moves one step, so a ring three steps away costs 3 edits, not 1: on 3 of the 26 model levels the unit-cost
    keeper keeps a target that needs more edits than the nearest one (`r03-g25-sd-08`: 5 against 3 on a budget of 3,
    counterexample 2), and its moves (one per changed entry, delta up to ±5) are not legal edits;
  - **`PuzzleShortestPath.search` alone** finds the nearest solution but proves neither the count nor unsolvability
    (it would have to exhaust up to 9,072 states with no certificate). It stays a test oracle.
- **The archived basis, mapped onto the committed kernel (and where they disagree).** The committed kernel is not the
  archived math; this feature records the actual API rather than the prompt's words:
  - **No polytope clipping and no epsilon exists.** The archived "vertex planes n·x<=d; polytope clipping with
    epsilon-scaled robust predicates" (round3.md line 26670) became, in R03-G25-01, one integer half-plane cut
    n·(q, r) ≤ d over the cells of 2 or 3 hexagonal rings (`GeodeLocksmithGeode.swift:10 … 15`), decided by the shared
    `HalfSpace.isStrictlyInside` (`inside` `:354`, `HalfSpace+Ray.swift:35`); there is no epsilon and no floating
    point anywhere in the truth.
  - **"Exact discrete state BFS"** over the rules: a state is R ring turns, a normal and an offset; a move is one ±1
    edit (`moves` `:157 … 169`). The state graph is the product of 6-cycles (the normal and each free ring) and a path
    of 2R + 1 offsets, so the breadth-first distance from a start to a state is the sum of the per-coordinate
    distances: ring distance min(d, 6 − d) on a cycle, |Δ| on the path. The shared cost rows price exactly that; the
    model checks the equality with a plain breadth-first walk on all 18 solvable model levels (§Model predictions).
  - **"Convex clipping check on candidate action"** is the committed cut test and edit rule: a candidate edit exists
    only when `moves` lists it (a free ring, a ±1 step, an offset staying in −R … R; `applied` `:176 … 192`), and a
    placed crystal is in the key exactly when it lies strictly inside the cut's half-plane (`onCutSide` `:98`). Adding
    a second clipping test would be a second move or cut rule beside `moves`, `applied` and `onCutSide`.
  - **No tick-held predicate.** The archived win predicate "held for 6 fixed ticks" (round3.md line 26672) has no
    counterpart: the committed judgement is a pure function of the state (`physicalJudge`, `:147`), so a solved state
    stays solved and the replay needs no snapshot.
- **Why no `stranded` result.** Unlike Aurora Geode (whose steps can be blocked by other sources), every state over
  the free coordinates is reachable from every start (the product graph is connected; at most 3 + 2R + 3 · free
  rings edits, 18 for R = 3), so "solutions exist but none is reachable" cannot occur (impossible-state row 2); the
  result set is Snowflake Foundry's four cases.

## Lessons up front

Taken from R03-G24-02 (Snowflake Foundry; spec with amendments A1 … A3, plan and contract), R03-G23-02 (Aurora Geode;
spec, research §Tuning and its installed code) and R03-G25-01's own record:

- **Contract compile first.** The plan compiles the two Core files of `contracts/solver.md` in a scratch package
  against the committed `GeodeLocksmithCore`, and the first implement step after the baselines compiles them again
  with the test-side fixture API before any agent drafts (R03-G23-02 T-002: the install then built with no fix;
  R03-G24-02's plan compiled its contract the same way).
- **Probe lines are owned per suite.** Each `PROBE` line has exactly one owning suite, named in FR-R03G2502-010, so a
  `probe` run prints every promised line once and the record checks each is present. The replay tests get their own
  non-failing RECORD helper: R03-G25-01's `checkPin` records an Issue on "RECORD" (`GeodeLocksmithTestFixtures.swift:30
  … 38`, the Issue at `:34`), so it cannot serve a first run that must exit 0. While the pin reads "RECORD" the helper
  prints `RECORD replay-digest <hex>` and passes (R03-G24-02 amendment A2); the value is written in only after two
  agreeing exit-0 host runs.
- **Reasons that cannot fire are listed.** §Impossible states holds the table: each row names the reason, the argument
  why it cannot fire on valid input and the test that asserts it (R03-G23-02 asserted all 11 of its rows in one host
  run, research §Tuning).
- **Run-check argument lists only.** No `bash -c`, no `python3 -c`, no pipes (§Exit gates); absence checks use
  `git grep --no-index -L`, never `/usr/bin/grep -L`, whose exit status is inverted for this use (R03-G21-02).
- **CI group a holds GeodeLocksmith; plan the time.** R03-G23-02 moved `AuroraGeode`, `SnowflakeFoundry` and
  `GeodeLocksmith` from group c to group a (`.github/workflows/ci.yml:291 … 296`, filter `:296`, job limit 45 minutes
  `:286`). Group a's local mirror on R03-G23-02's final tree took **379.7 s** (8 names), 52.3 s under the 432 s
  (80 % of 540 s) warning line and 79.3 s under the 459 s move line. Group a also receives R03-G24-02's Snowflake
  Foundry solver suites (planned, about 50 small tests). This feature adds 50 small solver tests in 3 suites
  (30 + 16 + 4) to `GeodeLocksmithCoreTests` (R03-G25-01 has 70 in 5). Every search here is at most 10,885 nodes and
  the largest of the tests 3,145 (`r03-g25-worst`; §Budget versus levels). The bundles run one after another, so the
  Geode Locksmith bundle is estimated to grow from 1.8 s by about 5 … 10 s (the plan-time copy ran 77 tests in 7.2 s
  with the sweep) and R03-G24-02's by 5 … 15 s: group a about 390 … 405 s, under 432 s; **no group move is planned**
  (clarify Q17; plan §CI group timing, research S12). The gate measures `ci-mirror-a` once on its final tree:
  within 540 s required, a warning above 432 s, and above 459 s the R03-G17-04 rule applies (the heaviest game of
  group a moves on).
- **Predict from the committed code, not from a plan.** The model (§Model predictions) transcribes the committed cut,
  placement, `violations`, judgement, readout text, judgement digest, moves, `applied` and the play, and before
  predicting anything reproduces **all 29 pinned values** of `GeodeLocksmithCoreTests` (10 level fingerprints
  `GeodeLocksmithLevelTests.swift:38 … 47`, 3 readout hashes and 10 judgement digests
  `GeodeLocksmithGeodeTests.swift:45 … 67`, 4 search pins `GeodeLocksmithCounterexampleTests.swift:50 … 53`, the
  85-action play chain `GeodeLocksmithPlayTests.swift:46 … 47`, the explored count 260
  `GeodeLocksmithPuzzleTests.swift:41`). The four search pins were "not predicted by the model" at R03-G25-01
  (`GeodeLocksmithCounterexampleTests.swift:26 … 28`); this model predicts them exactly.
- **No VisualCore change, so no lift window.** VisualCoreMath, VisualCoreParameters and VisualCoreSimulation stay
  byte-identical (`vc-unchanged`) and this gate adds no API baseline line (`api`: "public declarations: 6516", read
  on 2026-12-26 at `561d3e0fe`; a later foreign commit that moves the count, such as R03-G18-04's planned
  `LatticeLayout` lift in VisualCoreScenes, is named in the tick). The two reference chunks run only if this gate
  changes a VisualCore file; another gate's VisualCore change carries its own reference regression (rule 13; faster
  gates, 2026-11-14; R03-G24-02 amendment A1).
- **Documented declarations, exact counts.** `check_public_api.py`'s own scan of `Packages/ExperiencesRound03/
  GeodeLocksmith` reports **102** public declarations and 0 undocumented today (read with the script's `scan`,
  writing nothing). The proposed surface (decision Q9) has 31 public declaration lines; `public var reasonCode:
  String` and `public static let maxBudget: Int` already exist and collapse, so 29 distinct lines are added and
  `documented-decls` expects **131** with 0 undocumented (the model's `api.py`).
- **No wall-clock assertion; tests are short.** Times are printed as probes; CI runners are slower. No long, soak or
  endurance run exists.

## Product meaning

For any level, the solver answers whether the free rings can be turned and the cut turned and slid so that the
crystals the cut lays open are exactly the hidden key: every key cell holds a crystal, and no other crystal lies on
the cut's side. If they can, it returns:

- the state a player reaches with the fewest edits (one edit turns a ring or the cut by one step, or slides the cut
  one row), and the edits themselves;
- how many states open the lock, and whether that state is unique.

It also returns two things a checker can verify without trusting the solver: a proof of the solution count (including
that no other state opens the lock), and one tempting wrong edit from the solution with the reason the geode gives (a
key cell missing or a crystal in excess). A level no state solves is reported **unsolvable** with a proof. Replaying
any list of actions gives a hash that is the same in every process and on every platform.

## Clarifications

### Session 2026-12-26 (specify; decisions recorded autonomously)

- Q1: What are the search variables and the constraints? → A: `GeodeLocksmithGeode.domainSizes(level)` (`:203`): the
  cut's normal (domain 6), its offset index (domain 2R + 1, offset = index − R) and one variable per free ring inside
  out (domain 6); 2 … 5 variables. A full vector becomes a state through `GeodeLocksmithGeode.state(level, values:)`
  (`:214`), locked rings at their stored turns. The constraints are the geode's own (`constraintCount` 2): 0 a target
  cell surely missing, 1 a crystal surely in the key outside the target, decided once the cut is fixed (prefixes of
  length 0 and 1 violate nothing; `violations` `:403 … 446`). It is sound on prefixes and exact on full vectors (nil
  exactly when `physicalJudge` is `solved`, `:226 … 229`), so the search proves or disproves `certifiedImpossible`
  (`GeodeLocksmithLevel.swift:19 … 20`: not checked at load).
- Q2: How is the search run? → A: Through the committed `CheapestDialSearch.run(sizes: domainSizes, start: the start
  state read as a vector (normal, offset + R, free turns), wraps: [true, false, true …], budget:, keepLimit: 65,536,
  violated: firstViolation)`, which runs the shared `ProductSearch.run` (odometer order, every node judged, the root
  included) and keeps the cheapest solution. No visited set, no judgement memo: each node costs one committed
  `firstViolation`, so the judgements equal the work.
- Q3: Which cost does the witness minimise? → A: The edit count: ring distance on the normal and every free ring plus
  line distance on the offset, which is the breadth-first distance over `GeodeLocksmithPuzzle` (Overrides, "Exact
  discrete state BFS"); ties keep the fewer changed entries, then the first vector in odometer order
  (`CheapestSolution.record`). The edits are the outcome's `steps` in variable order: the normal's turns, then the
  offset's shifts, then each free ring inside out, a ring by its shorter way (+1 on a tie at three steps). Each step i
  becomes `.turnCut(step:)` (variable 0), `.shiftCut(step:)` (variable 1) or `.turnRing(ring: freeRings[i − 2],
  step:)`; every edit commutes with the others and stays legal, so `GeodeLocksmithPuzzle.apply` accepts each in turn.
- Q4: How is the budget counted? → A: Work is the shared search's visited nodes (the root and every single
  assignment). When the search would visit node budget + 1 the result is `undecided(work:)` with the counted nodes.
  The whole search runs even when the start solves, so the count, the work and the certificate are those of the whole
  state space. Default budget **20,000** (clarify Q15): the full tree over three free rings has 1 + 6 + 42 + 252 +
  1,512 + 9,072 = 10,885 nodes, so every valid level is decided.
- Q5: What is the proof? → A: The shared `ProductRefutation` over the variable domains, kept whole: it holds at most
  9,072 entries (one per full vector), far below the 65,536-entry `certificateLimit`, so it is never nil
  (impossible-state row 3). The checker judges dead ends by `violates(level, prefix:, constraint:)` (`:241`) and
  solutions by `state(level, values:)` existing and `firstViolation` nil, after checking the domain sizes.
- Q6: Which wrong edit is the rejection case? → A: `PuzzleContrast.first(GeodeLocksmithPuzzle(level:), from: target,
  reason:)` with the reason `physicalJudge` of the edited state when it is not `solved` (`missing:<q>.<r>` or
  `excess:<q>.<r>`); not counted as work. On all 18 solvable model levels it is the first listed move (the first
  free ring turned +1).
- Q7: What are the results? → A: `undecided(work:)` for an unfinished search; `unsolvable(work:certificate:)` when no
  state solves; `trivial(witness)` when the kept vector costs 0 (the start solves; only from a start other than the
  level's, which never solves); `solved(witness)` otherwise. The target is judged again by `physicalJudge`; should it
  not solve, the solver answers `undecided` with the work spent rather than a witness it cannot back.
- Q8: Which starts are accepted? → A: Exactly the boards of the level, by a new public
  `GeodeLocksmithPuzzle.isBoard(_:)` in an extension in the new solver file (R03-G25-01's files stay unedited): R
  turns, each 0 … 5, every locked ring at its stored turn, a normal 0 … 5 and an offset −R … R. `GeodeLocksmithState`
  itself is unchecked (`GeodeLocksmithLevel.swift:88 … 93`) and the geode reads malformed states without trapping
  (`GeodeLocksmithGeode.swift:21 … 25`; the well-formedness test `isWellFormed` `:395` is internal and ignores
  locks), so the solver checks the board first. Budget first (`.budget(n)`), then the board (`.start("board")`), both
  before any work. Verification always starts from the level's start state.
- Q9: What are the public names and errors? → A: Mirroring R03-G24-02 with R03-G25-01's prefix (every name grepped
  across `Packages/` on 2026-12-26 with no match):
  - `GeodeLocksmithSolver.solve(_:start:budget:) throws(GeodeLocksmithSolverError) -> GeodeLocksmithSolverResult`,
    with `defaultBudget` 20,000, `maxBudget` 100,000,000 and `certificateLimit` 65,536;
  - `GeodeLocksmithSolverError.budget(Int)` and `.start(String)`, reason code `r3-g25.solver`, budget first;
  - `GeodeLocksmithSolverResult`: `solved(GeodeLocksmithWitness)`, `trivial(GeodeLocksmithWitness)`,
    `unsolvable(work:certificate:)`, `undecided(work:)`;
  - `GeodeLocksmithWitness` (`target`, `moves`, `changedEntries`, `solutionCount`, `work`, `contrast`, `certificate`,
    `contradictsFlag`, plus the computed `moveCount` and `isUnique`) and `GeodeLocksmithContrast(move:reason:)`
    (reason a `GeodeLocksmithJudgement`), `contrast` nil when none. `moveCount` counts edits and `changedEntries`
    the variables that differ (fx-small: 4 edits over 3 entries);
  - `GeodeLocksmithReplay`: `digest(_:actions:)`, `actions(for:in:)`, `verify(_:witness:)`,
    `verifyCertificate(_:_:)`, `pipelineParts(_:)`;
  - `GeodeLocksmithPuzzle.isBoard(_:)`.
- Q10: How are witness edits played? → A: `actions(for:in:)` turns edit i (0-based) into `.turnCut(step:, tick: i +
  1)`, `.shiftCut(step:, tick: i + 1)` or `.turnRing(ring: "g<k>", step:, tick: i + 1)` with the id of
  `GeodeLocksmithGeode.ringID` (`:247`), then `.commit(tick: n + 1)`. The play ends `solved` exactly when n ≤ the
  level budget and the level is not `certifiedImpossible`; past the budget it refuses edit budget + 1
  (`budgetExhausted`, `GeodeLocksmithPlay.swift:311`), and a flagged level's commit ends `impossible` (`:294 … 300`).
  `verify` is false in both cases while the puzzle replay still reaches the target.
- Q11: How is the replay digest formed, which list is pinned, what does the probe print? → A: `PuzzleReplay.digest(
  from: GeodeLocksmithPlay(level:), actions:, apply:, fingerprint:)`, each action applied with its result ignored,
  the play's `fingerprint` (`GeodeLocksmithPlay.swift:195 … 210`: level fingerprint, state line, edits, outcome text;
  never the tick or the undo and redo lists) hashed before the first action and after each one. The pinned list is
  the 27 actions of §Model predictions on `r03-g25-locked`, which show all 9 refusal reasons.
- Q12: Which categories of the prompt do not apply? → A: Camera and gesture timing, geometry, shading, persistence,
  the level catalog, renderer fallback paths and D3 resource caps belong to R03-G25-03 … 10 and the device campaign.
  The archived numeric risks ("zero-area faces, z-order transparencies, unmanifold mesh", round3.md line 26675) do
  not reach the truth: the geode is a set of integer cells cut by one integer half-plane, with no mesh and no
  floating point.
- Q13: Is anything lifted into VisualCore? → A: No. The only game-specific steps are the vector of a board, the edit of
  a step and the board rule; none is a second game's copy of a shared step (rule 13; §Rejection as a duplicate).
- Q14: Which search carries the archived "exact discrete state BFS"? → A: the shared rings-and-lines
  `CheapestDialSearch.run` carries the solver (one call gives the count, the certificate and the nearest state);
  `PuzzleShortestPath.search` over `GeodeLocksmithPuzzle` is a test oracle only, asserting that the breadth-first
  edit distance equals the solver's on every solvable fixed and seeded level and, as an observation on these levels
  only, that the target does too (18 of 18 in the model; the tie rules differ in general, FR-R03G2502-003).
  Rejected: R03-G23-02's two-step form (`ProductSearch`, then `PuzzleShortestPath` with up to 9,072 discovered states
  added to the work), which only adds work since the cost rows already are the breadth-first distance; and the
  unit-cost overload (Overrides, "Which shared search fits").

### Session 2026-12-26 (clarify; the lead under the owner's standing delegation)

Each open point was settled with its recommended option; no model value changed (prediction digest `b0d6decd…`).

- Q15: What is the default work budget? → A: 20,000 nodes, about 1.8 times the 10,885-node bound of a three-ring
  level with every ring free (the ratio of R03-G24-02's 2,000 over 1,093); every valid level is decided at the
  default (worst found 3,145). **Rejected:** 11,000 (a 1 % margin over the bound); 40,000 (uniform with R03-G22-02,
  but no level needs it and a budget test at the default would cost twice the nodes).
- Q16: In which order does a witness list its edits? → A: the shared `RingTurns.steps` order unchanged (the cut's
  turns, then its shifts, then the free rings inside out); edits on different parts commute, so every order is legal
  and the play replays it as listed. **Rejected:** rings first, then the cut (a second step expansion in the game for
  a display preference; the hint presentation may reorder for display in a later gate without changing the witness).
- Q17: Which CI host group runs the solver suites? → A: `GeodeLocksmith` stays in round03-host-tests group a with no
  `ci.yml` edit; one `ci-mirror-a` on the final tree, after R03-G24-02's suites if they land first, with the 432 s
  warning and the 459 s move rule. **Rejected:** an extra `ci-mirror-a-before` run (the 379.7 s mirror of R03-G23-02
  already measures the group before both features).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every solvable level has a minimal, checkable witness (Priority: P1)

The curriculum compiler (R03-G25-03) gives the solver a level and receives the state nearest the start in edits, the
edits that reach it and the solution count.

**Why this priority**: without a witness no level can be certified playable.

**Independent Test**: solve each solvable test level and replay the witness through the puzzle and the play.

**Acceptance Scenarios**:

1. **Given** `r03-g25-fx-small` (start `51/1/1`, `missing:2.-1`, budget 6), **When** it is solved at the default
   budget, **Then** the result is `solved` with target `43/2/1`, edits cut+, g1−, g2+, g2+ (4 edits over 3 changed
   entries), 1 solution, work 145, a 120-entry certificate, and `verify` is true.
2. **Given** `r03-g25-tight` (start `13/0/1`, budget 1), **When** solved, **Then** the target is `12/0/1` by one edit
   (g2−) although `12/0/0` solves too (2 solutions, the nearer kept), work 169.
3. **Given** `r03-g25-locked` (g2 locked) **When** solved from the start `10/4/0` (a board), **Then** the result is
   `trivial` with 0 edits and work 49.

### User Story 2 - The search is bounded, sound and fails closed (Priority: P1)

**Why this priority**: an unbounded or unsound search would certify wrong levels or hang the compiler.

**Independent Test**: budgets at W − 1 and W on every test level; invalid requests refused before any work.

**Acceptance Scenarios**:

1. **Given** fx-small, **When** solved at budget 144, **Then** `undecided(work: 144)`; at 145 `solved`.
2. **Given** a budget of 0 or 100,000,001, or a start with 1 or 3 turns, a turn 6 or −1, a normal 6, an offset 3, or
   a locked ring turned, **When** solved, **Then** it is refused with `r3-g25.solver` before any node (budget
   checked first).
3. **Given** every test level, **When** the search ends a branch, **Then** no state under that branch solves (the
   constraint form agrees with the physical judgement on all 79,806 full vectors and is sound on all 15,968 proper
   prefixes of the 26 model levels).

### User Story 3 - Uniqueness and impossibility are proven, not asserted (Priority: P1)

**Independent Test**: the certificate checker re-verifies every certificate from the level's public rules only.

**Acceptance Scenarios**:

1. **Given** `r03-g25-cx-cleave` (flagged), **When** solved, **Then** `unsolvable(work: 97)` with an 80-entry
   certificate that the checker accepts with count 0.
2. **Given** `r03-g25-cx-flag` (the data of `r03-g25-locked`, flagged), **When** solved, **Then** `solved` in 3 edits
   with `contradictsFlag` true and `verify` false (counterexample 3 note).
3. **Given** fx-small's certificate tampered in 7 ways (§Model predictions), **When** checked, **Then** each is
   refused with the predicted `RefutationError`.

### User Story 4 - Each level carries a rejection case (Priority: P1)

**Independent Test**: the contrast of every witness, committed after the witness, gives its reason.

**Acceptance Scenarios**:

1. **Given** fx-small's target `43/2/1`, **When** the contrast is asked, **Then** it is g1+ with `missing:-1.1`.
2. **Given** `r03-g25-locked`, **Then** the contrast is g1+ with `excess:1.0`, and a commit after the witness and the
   contrast reports `failedCommit:excess:1.0`.

### User Story 5 - Replays hash identically across launches and platforms (Priority: P2)

**Independent Test**: the 27-action list's digest on the host and both simulators equals the pinned value.

**Acceptance Scenarios**:

1. **Given** the list on `r03-g25-locked`, **When** digested in two processes, **Then** both give the pinned value
   (model `ac62c557…`).
2. **Given** action 15 changed to g1−, **Then** the digest changes (model `39a9eed1…`).
3. **Given** the empty list, **Then** the digest is the chain of the start fingerprint alone (model `157f6a5d…`).

### Edge Cases

- A start that already solves (from another board than the level's start): `trivial`, the whole search still runs.
- Ties: `tight` and every "several" level keep the nearest state, then the fewer changed entries, then the first in
  odometer order.
- A ring three steps away: `r03-g25-sd-05` turns g1 three times +1 (the shared plan's tie rule), 5 edits in all.
- Only the cut free: `r03-g25-cx-pinned` (both rings locked; 2 variables, 30 states) is decided in 37 nodes.
- The offset at the rim: `r03-g25-wide` starts at offset 3 (= R) and its witness slides it twice −1.
- A flagged level that solves physically (`r03-g25-cx-flag`), and an honest flagged level that would solve if a locked
  ring could turn (`r03-g25-cx-pinned`, counterexample 3).
- A witness longer than the level budget (`r03-g25-cx-short`, counterexample 2).
- The largest search of the tests (`r03-g25-worst`, R = 3, no lock): work 3,145, decided at the default budget.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G2502-001**: The solver MUST search the variables of `domainSizes` in odometer order through the committed
  rings-and-lines `CheapestDialSearch.run(sizes:start:wraps:budget:keepLimit:violated:)` (wraps true for the normal
  and the free rings, false for the offset) with the geode's `firstViolation` as the dead-end judge on every node,
  the root included. It MUST NOT compose `ProductSearch` and `CheapestSolution` by hand, use the unit-cost overload,
  or write its own enumeration, cost rows or breadth-first loop.
- **FR-R03G2502-002**: The search MUST be exact and sound: it ends a branch only where `firstViolation` reports a
  violation and counts every solving state once. It MUST call no second judgement, placement, cut or clipping test
  beside the geode's public rules and keep no visited set or judgement memo. Its work MUST be at most 10,885 nodes.
- **FR-R03G2502-003**: The witness MUST minimise the edit count from the start (ring distance on the normal and the
  free rings, line distance on the offset), ties broken by fewer changed entries, then by the first vector in
  odometer order; the edit count MUST equal the breadth-first distance over `GeodeLocksmithPuzzle` (test oracle
  `PuzzleShortestPath.search`). The targets need not agree in general: the walk keeps the first goal it meets in the
  moves' order (free rings +1 then −1, then the normal, then the offset), the solver the fewest changed entries, then
  the first vector in odometer order. Were g2 turned twice and g1 and g2 each turned once the two nearest solutions,
  the solver would keep the first (1 changed entry) and the walk, expanding g1+ first, would meet the second. Equal
  targets are asserted on the 18 solvable test levels only, as an observation (solver test 5).
- **FR-R03G2502-004**: The witness MUST list its edits in the shared steps' order (normal, offset, free rings inside
  out), each a ±1 `GeodeLocksmithEdit` accepted by `GeodeLocksmithPuzzle.apply` in turn, ending at the target; a
  locked ring is never turned and the offset never leaves −R … R.
- **FR-R03G2502-005**: The solver MUST be bounded by a work budget counted in visited search nodes and MUST return
  `undecided(work:)` with the nodes counted when the budget runs out first. The default budget MUST decide every valid
  level (at least 10,885; default 20,000, clarify Q15).
- **FR-R03G2502-006**: Results MUST be `solved(witness)`, `trivial(witness)`, `unsolvable(work:certificate:)` or
  `undecided(work:)`; the witness carries the target, edits, changed entries, solution count, work, contrast,
  certificate and `contradictsFlag`, and the target is judged again by `physicalJudge` before it is returned.
- **FR-R03G2502-007**: The puzzle MUST expose `GeodeLocksmithPuzzle.isBoard(_:)` (R turns 0 … 5, locked rings as
  stored, a normal 0 … 5, an offset −R … R); the solver MUST refuse a start that is not a board before any work, after
  the budget check.
- **FR-R03G2502-008**: For a solved or trivial witness the solver MUST report the contrast through the shared
  `PuzzleContrast` (the first listed move whose state is not solved, with its physical judgement), or nil.
- **FR-R03G2502-009**: A witness checker MUST re-verify a witness from the level's start state with the public rules
  only (board, `physicalJudge` solved, `moveCount` equal to the shared ring-and-line distance from the start,
  `PuzzleReplay.replayed` reaching the target, a fresh play of the actions ending `solved` at the target). A
  certificate checker MUST re-verify a certificate from the level alone (domain sizes first, then the shared
  `RefutationChecker` with `violates`, `state(values:)` and `firstViolation`) and return the proven count.
- **FR-R03G2502-010**: A replay digest MUST hash the play's fingerprint before the first action and after each action
  through the shared `PuzzleReplay` and `FingerprintChain`, refused actions included, so n actions chain n + 1
  fingerprints. The non-failing probe suite MUST print `PROBE replay-digest <hex>`, `PROBE replay-digest-action15-v2
  <hex>`, `PROBE replay-digest-empty <hex>`, `PROBE fx-small-ms <n>`, `PROBE deep-ms <n>`, `PROBE deep-work <n>`,
  `PROBE worst-ms <n>` and `PROBE worst-work <n>`, each owned by that one suite and printed once per run.
- **FR-R03G2502-011**: Every input MUST be validated before any work: a budget outside 1 … 100,000,000 or a start that
  is not a board is refused with a typed `ReasonCodedError` (reason code `r3-g25.solver`); no input traps.
- **FR-R03G2502-012**: The witness MUST convert to the R03-F07 shape (solution edits, shortest, explored = work), and
  `PuzzleValidator.certify` MUST agree with it on the unique levels of SC-R03G2502-007.
- **FR-R03G2502-013**: The feature MUST leave R03-G25-01's four source and six test files and the VisualCore modules
  it uses byte-identical and keep all 29 pinned values of `GeodeLocksmithCoreTests` unchanged.
- **FR-R03G2502-014**: The feature MUST keep `GeodeLocksmith` in round-three host group a and show the group a local
  mirror within 540 s on its final tree (`ci-mirror-a`), recording a warning above 432 s and applying R03-G17-04's
  move rule above 459 s (clarify Q17).

### Input schema (proposal)

| Field | Type | Rule |
|---|---|---|
| `level` | `GeodeLocksmithLevel` | any valid level (R03-G25-01): R = 2 or 3 rings, 1 … 36 crystals, R turns 0 … 5, a normal 0 … 5, an offset −R … R, 0 … R locked rings, 1 … 36 target cells, budget 1 … 40 |
| `start` | `GeodeLocksmithState?` | a board of the level (FR-R03G2502-007); nil means the level's start state |
| `budget` | integer | work budget in search nodes, 1 … 100,000,000; default 20,000 (clarify Q15) |
| `actions` (replay) | `[GeodeLocksmithAction]` | any list; refused actions are recorded as unchanged states |
| `witness` (checker) | `GeodeLocksmithWitness` | checked against the level's start state only |
| `certificate` (checker) | `ProductRefutation` | checked against the level alone; domain sizes equal `domainSizes(level)` (6, 2R + 1, then 6 per free ring) |

### Nonfunctional guardrails

- Integers only; no random source, no wall clock, no floating point; the solver is a pure function of level, start and
  budget, giving the same result and certificate on every platform. The probe suite's printed times
  (`ContinuousClock`, tests only, never asserted) are the one clock of the feature.
- Every public and internal declaration carries `///` documentation with its cost; `documented-decls` goes from 102 to
  131 with 0 undocumented. The VisualCore API baseline is unchanged.
- Memory: one prefix of at most 5 entries and a certificate of at most 9,072 entries of at most 5 `Int` each (under
  1 MB by arithmetic); no visited set. Bounded by arithmetic, not measured (plan §Memory budget; amendment A4);
  device memory waits for the device campaign.
- Hash seed: Swift's per-process hash seed changes only `PuzzleShortestPath`'s slot order, never which states are
  found or their discovery order (`PuzzleShortestPath.swift:117 … 118`), and `PuzzleValidator` keeps its states in
  discovery order with a dictionary for lookup only (`PuzzleValidator.swift:73`), so the breadth-first discovered and
  validator explored counts are the same in every process (amendment A3).
- Time: at most 10,885 nodes, each one `firstViolation` of at most 36 target cells against at most 36 placed crystals
  and one half-plane. Every test class runs in under 30 s locally: each suite's duration is read from the host logs
  (printed by Swift Testing, never asserted), and the probe prints `fx-small-ms`, `deep-ms` and `worst-ms`. The
  heaviest new test is the full-vector and prefix sweep (solver tests 22 and 23, about 6 s alone at plan). A class
  above 30 s in two logs is split by whole tests into its own suite and rerun as the next free `host-core-rN` (plan
  §Conditional run-checks, research §Measurements).
- Privacy, money and provenance: no network, no stored data, no analytics, advertising or tracking code and no SDK;
  entitlement stays the shared premium purchase; original code over textbook depth-first enumeration with refutation,
  no third-party source or asset.

### Key Entities

- **Witness**: target state, edits, changed entries, solution count, work, contrast, certificate, flag contradiction.
- **Contrast**: one puzzle edit from the target and the judgement it earns (`missing` or `excess`).
- **Certificate**: the shared refutation over the domains 6, 2R + 1 and 6 per free ring.
- **Replay digest**: the fingerprint chain over a play.

## Success Criteria *(mandatory)*

Each criterion is a measurable outcome; **Evidence** names the oracle or runtime that proves it.

- **SC-R03G2502-001**: On 26 of 26 model levels (the ten R03-G25-01 fixed levels, four data-only levels and twelve
  seeded levels) the verdict, edit count, changed entries, solution count, work, certificate size and dead ends per
  constraint equal the predicted values; the edit count equals an independent breadth-first distance and the target
  the breadth-first target on 18 of 18 solvable levels. **Evidence:** the independent model; a plain enumeration and
  a `PuzzleShortestPath` walk in the tests (`host-core`).
- **SC-R03G2502-002**: On 26 of 26 levels the solution count equals a plain enumeration over every state of the free
  coordinates, and every state is reachable from the start (6 · (2R + 1) · 6^free states, 30 … 9,072).
  **Evidence:** the tests; the model.
- **SC-R03G2502-003**: The work budget is honoured at 52 boundaries (W − 1 undecided and W decided on 26 levels); 10 of
  10 invalid requests are refused before any work, the budget first (amendment A1); 3 boundary requests are accepted (a
  locked-level start with g1 turned, budget 1, budget 100,000,000); a solve without a budget equals one with 20,000 on
  fx-small (work 145). **Evidence:** the solver tests (`host-core`); `no-private-search`.
- **SC-R03G2502-004**: 100 % of the certificates of the 26 levels are accepted and prove the predicted count (8 prove
  0); 7 of 7 tampered certificates and 1 wrong domain-size list are refused with the predicted reason.
  **Evidence:** the shared checker judging with the geode's public rules only; the model's checker.
- **SC-R03G2502-005**: 18 of 18 contrasts carry the physical judgement of their state; on 11 of 11 eligible levels
  (witness + 1 within the budget, not flagged) a commit after the witness and the contrast reports exactly that
  reason. **Evidence:** the play in the tests; the model.
- **SC-R03G2502-006**: The 27-action replay digest is identical on 3 of 3 runtimes and equals the pinned value (RECORD
  rule); 1 changed action changes it; the probe prints all 8 promised lines; all 9 refusal reasons appear in the list
  with their cues. **Evidence:** `host-core`, `probe`, `core-27` (iOS 27.2 simulator), `core-26` (iOS 26.5
  simulator).
- **SC-R03G2502-007**: On 9 of 9 unique unflagged levels whose witness fits the budget (fx-small, solo, locked, plain,
  deep, wide, sd-01, sd-03, sd-12) `PuzzleValidator.certify` (uniqueness `.goal`, `maxLength` the level budget)
  agrees: valid, shortest equal to the edit count, one solved state. **Evidence:** the validator in the tests.
- **SC-R03G2502-008**: 3 of 3 counterexamples are reported exactly as written; 29 of 29 R03-G25-01 pins unchanged;
  R03-G25-01's 10 files byte-identical; VisualCore unchanged. **Evidence:** `host-core`, `g2501-unchanged`,
  `vc-unchanged`, `api`.
- **SC-R03G2502-009**: The module's documented-declarations count goes from 102 to exactly 131 with 0 undocumented.
  **Evidence:** `documented-decls-before`, `documented-decls`, `documented-api`; the model's `api.py`.
- **SC-R03G2502-010**: The group a local mirror finishes within 540 s with `GeodeLocksmith` in its filter.
  **Evidence:** `ci-mirror-a`, `ci-read`.

## Model predictions

An independent Python model was built on 2026-12-26 for this specify step (`run_all.py` with `rules.py`, `levels.py`,
`pins.py`, `search.py`, `solver.py`, `gen.py` and `api.py`, standard library only; run from the repository root as
`python3 .autonomy/private/lead-scripts/g2502/run_all.py` in about 10 seconds, writing `out.txt` beside it; kept
with the lead's private scripts, never committed). It never imports repository code: its rules were written from the
committed `GeodeLocksmithLevel.swift`, `GeodeLocksmithGeode.swift`, `GeodeLocksmithPlay.swift` and
`GeodeLocksmithPuzzle.swift`; only `pins.py` and `api.py` read committed files (the pinned literals and the
declaration lines). Before use it reproduces **all 29 pinned values** (fx-small fingerprint `ed55e530…`, readout
hashes `dce7103b…`, `c28f5afb…` and `b8d0269b…`, the ten judgement digests, the four search pins such as "work 145
dead 0:111,1:8 entries 120", the 85-action chain `39623a7b…` with 48 refusals over 9 reasons, the explored count 260).
The solver model transcribes `ProductSearch.run`, `CheapestSolution.record`, `RingTurns.costRows` and `steps` with
`wraps`, the rings-and-lines `CheapestDialSearch.run`, `PuzzleShortestPath.search`, `PuzzleContrast.first`,
`PuzzleReplay`, `PuzzleValidator.certify` and `RefutationChecker.verify`. States are written as lines (turns inside
out, then `/normal/offset`); edits as `g<k>+` / `g<k>−` (ring k turned ±1), `cut+` / `cut−` (the normal turned ±1)
and `shift+` / `shift−` (the offset slid ±1). Prediction digest of the whole model output:
`b0d6decd3e61d1a9d802a8cf98908a24b905df0e15119df0fb929714c430ec6e` (two agreeing runs).

| Level | Verdict | Edits / budget | Changed | Solutions | Work | Certificate (dead ends 0, 1) | Target | Witness | Contrast |
|---|---|---|---|---|---|---|---|---|---|
| `r03-g25-fx-small` | solved | 4 / 6 | 3 | 1 | 145 | 120 (111, 8) | `43/2/1` | cut+ g1− g2+ g2+ | g1+ `missing:-1.1` |
| `r03-g25-cx-mass` | unsolvable | — / 4 | — | 0 | 121 | 100 (100, 0) | — | — | — |
| `r03-g25-cx-shape` | unsolvable | — / 4 | — | 0 | 121 | 100 (44, 56) | — | — | — |
| `r03-g25-cx-cleave` | unsolvable | — / 6 | — | 0 | 97 | 80 (20, 60) | — | — | — |
| `r03-g25-solo` | solved | 3 / 5 | 2 | 1 | 55 | 45 (31, 13) | `20/3/0` | cut− cut− shift+ | g2+ `missing:2.0` |
| `r03-g25-locked` | solved | 3 / 5 | 2 | 1 | 49 | 40 (28, 11) | `10/4/0` | cut+ cut+ g1+ | g1+ `excess:1.0` |
| `r03-g25-plain` | solved | 5 / 8 | 3 | 1 | 97 | 80 (62, 17) | `24/1/0` | cut− cut− shift+ g1+ g1+ | g1+ `excess:0.-1` |
| `r03-g25-deep` | solved | 5 / 8 | 3 | 1 | 211 | 177 (151, 25) | `335/3/1` | cut− cut− shift+ g2+ g2+ | g1+ `missing:0.1` |
| `r03-g25-wide` | solved | 6 / 12 | 4 | 1 | 175 | 147 (137, 9) | `440/3/1` | cut− cut− shift− shift− g1+ g3− | g1+ `missing:1.-1` |
| `r03-g25-tight` | solved | 1 / 1 | 1 | 2 | 169 | 140 (129, 9) | `12/0/1` | g2− | g1+ `missing:0.-1` |
| `r03-g25-cx-pinned` (data-only) | unsolvable | — / 5 | — | 0 | 37 | 30 (30, 0) | — | — | — |
| `r03-g25-cx-short` (data-only) | solved, `verify` false | 4 / 3 | 3 | 1 | 145 | 120 (111, 8) | `43/2/1` | as fx-small | as fx-small |
| `r03-g25-cx-flag` (data-only) | solved, `contradictsFlag` | 3 / 5 | 2 | 1 | 49 | 40 (28, 11) | `10/4/0` | cut+ cut+ g1+ | g1+ `excess:1.0` |
| `r03-g25-worst` (data-only) | unsolvable | — / 40 | — | 0 | 3,145 | 2,622 (30, 2,592) | — | — | — |

A certificate's entries are its dead ends plus its solutions. Every one is accepted by the checker with the stated
count. Data-only levels (fingerprints by the model): `r03-g25-cx-pinned` = the data of `r03-g25-locked` with both
rings locked, `certifiedImpossible` (`74f004640b102d1f1d22d20e40226a3832e83afd0362a46d31ce6dbf6cb4704a`);
`r03-g25-cx-short` = the data of fx-small with budget 3
(`b249cc15ccd19516d81d5f743810a9a00806b1b7e47a86eb24140b7f5811c218`); `r03-g25-cx-flag` = the data of
`r03-g25-locked` with `certifiedImpossible` (`4beb07fb6b6136a0d9495a209cbb05413291aaa4370d24f74f4ac54ba89d50c7`);
`r03-g25-worst` = R 3, crystals every ring-1 and ring-2 cell plus the twelve ring-3 cells `1.-3 3.-3 3.-2 3.-1 -3.0
3.0 -3.1 2.1 -3.2 1.2 -3.3 -2.3`, start `000/0/-3` (`missing:0.-2`), no lock, target the 18 cells of rings 1 and 2,
budget 40, `certifiedImpossible` (`539d8d2e566e7618e407ba30237fc3214ae473326ed3eabf094bf471b0642385`). The
breadth-first walk (test oracle) discovers, up to the target: fx-small 191, solo 52, locked 31, plain 305, deep 1,218,
wide 1,294, tight 5, cx-short 191, cx-flag 31, sd-01 164, sd-02 245, sd-03 7,994, sd-04 474, sd-05 282, sd-06 20,
sd-07 5,635, sd-08 36, sd-12 4,419 states.

**Budget versus levels (arithmetic, checked by the model).** The search visits the root and, for every live prefix of
k decided variables, its children (6, 2R + 1 or 6), so work = 1 + Σ children of live prefixes. Prefixes of length 0
and 1 never violate (`:410 … 411`), so every search visits at least 1 + 6 + 6 · (2R + 1) nodes (37 for R = 2, 49 for
R = 3). With no prefix refuted the work is 1 + 6 + 30 + 180 + 1,080 = **1,297** for R = 2 with two free rings and 1 +
6 + 42 + 252 + 1,512 + 9,072 = **10,885** for R = 3 with three, and the certificate at most 1,080 or 9,072 entries.
The default budget 20,000 therefore decides every valid level. The largest work found is 3,145 (`r03-g25-worst`, a
hill climb of 300 single-cell changes from seed 25021; work = 1 + 6 + 42 + 12 · (6 + 36 + 216): only the offsets 2
and 3 keep the 18-cell target on the cut's side, and rings 1 and 2 are full, so no ring prefix is refuted before ring
3); a random scan of 381 valid draws (seed 25022) found at most 1,345; the largest fixed-level work is 211
(`r03-g25-deep`).

**Seeded small levels** `r03-g25-sd-01` … `-12` (seed 2502, R03-G25-01's test LCG `GeodeLocksmithLCG`,
`GeodeLocksmithTestFixtures.swift:224`; 17 draws; generation rule in the model's `gen.py`: R = 2 + next(2), each ring
cell a crystal with chance 1/3 (at least one per ring), a uniform hidden state, target its key with one ring cell
toggled with chance 1/3, each ring locked with chance 1/4 at its hidden turn, a uniform start; quota 3 unsolvable
(flagged, work ≥ 2), 3 unique, 6 several; budget the witness edits + next(3), or 1 + next(6) when unsolvable). The tests
hold the literals. Data: rings, crystals (row-major), start, locked rings, budget, target.

| Level | Data | Result |
|---|---|---|
| `r03-g25-sd-01` | R2 crystals 0.-2 1.-2 -1.-1 2.0 0.1 1.1 -1.2 start 53/4/2 lock - b4 target 1.-1 2.-1 2.0 1.1 -2.2 | solved 4 (shift− shift− g1− g2−), target 42/4/0; 1 sol; work 145; 120 entries (111, 8); contrast g1+ `missing:1.-1` |
| `r03-g25-sd-02` | R2 crystals 2.-2 -1.-1 0.-1 2.-1 -2.0 -1.0 1.0 2.0 0.1 1.1 -1.2 0.2 start 22/3/2 lock - b5 target 0.-2 1.-2 2.-2 0.-1 2.-1 1.0 0.1 0.2 | solved 5 (shift− shift− g1+ g2+ g2+), target 34/3/0; 2 sol; work 97; 80 entries (64, 14); contrast g1+ `missing:1.0` |
| `r03-g25-sd-03` | R3 crystals 1.-2 -2.-1 -1.-1 0.-1 1.-1 -2.0 -1.0 2.0 3.0 -3.1 1.1 -2.2 1.2 -3.3 -2.3 -1.3 start 140/0/0 lock - b10 target 1.-3 2.-3 3.-3 -1.-2 0.-2 1.-2 0.-1 1.-1 2.-1 3.-1 -3.0 -2.0 -1.0 2.1 | solved 10 (cut+ cut+ shift+ g1− g2+ g2+ g2+ g3+ g3+ g3+), target 013/2/1; 1 sol; work 151; 127 entries (119, 7); contrast g1+ `missing:-1.0` |
| `r03-g25-sd-04` | R3 crystals 1.-3 0.-2 1.-1 3.-1 -2.0 -2.3 0.3 start 550/4/-3 lock g3 b7 target -2.0 -1.1 -2.2 -2.3 0.3 | solved 6 (cut+ shift+ shift+ shift+ g1− g1−), target 350/5/0; 2 sol; work 73; 62 entries (48, 12); contrast g1+ `missing:-1.1` |
| `r03-g25-sd-05` | R2 crystals 1.0 1.1 0.2 start 25/0/0 lock - b6 target 1.-1 1.1 0.2 | solved 5 (shift+ g1+ g1+ g1+ g2+), target 50/0/1; 12 sol; work 181; 150 entries (138, 0); contrast g1+ `missing:1.-1` |
| `r03-g25-sd-06` | R3 crystals 0.-3 1.-3 2.-3 -2.-1 2.-1 -3.0 -1.1 0.1 -3.3 -1.3 0.3 start 153/2/3 lock - b3 target 0.-3 1.-3 3.-3 2.-1 3.0 -1.1 0.1 2.1 -2.3 -1.3 0.3 | solved 2 (g1− g2+), target 003/2/3; 7 sol; work 175; 147 entries (140, 0); contrast g1+ `missing:0.1` |
| `r03-g25-sd-07` | R3 crystals 2.-3 0.-1 2.-1 -1.0 1.0 2.0 0.1 -1.2 1.2 -3.3 -1.3 start 053/1/-3 lock - b12 target 0.-1 1.-1 -1.1 0.1 -1.2 1.2 -3.3 -1.3 | solved 10 (cut− shift+ ×4 g1+ g2+ g3+ ×3), target 100/0/1; 2 sol; work 277; 232 entries (184, 46); contrast g1+ `missing:0.-1` |
| `r03-g25-sd-08` | R2 crystals 2.-2 -1.-1 2.-1 1.0 -2.1 -1.1 1.1 start 03/3/0 lock g1 b3 target 1.-2 -1.-1 | solved 3 (cut− shift− g2+), target 04/2/-1; 3 sol; work 49; 40 entries (24, 13); contrast g2+ `missing:-1.-1` |
| `r03-g25-sd-09` | R2 crystals 0.-2 1.-2 0.-1 1.-1 2.-1 -1.0 1.1 -2.2 start 52/4/0 lock - b2 flagged target 1.-1 -1.0 1.1 -2.2 | unsolvable; work 91; 75 entries (66, 9) |
| `r03-g25-sd-10` | R2 crystals 2.-1 -2.0 1.0 2.0 -2.1 -1.1 1.1 start 01/5/-1 lock - b1 flagged target -1.1 | unsolvable; work 193; 160 entries (84, 76) |
| `r03-g25-sd-11` | R2 crystals 0.-2 2.-2 -1.-1 2.-1 -1.1 0.2 start 30/0/0 lock - b3 flagged target 1.0 | unsolvable; work 253; 210 entries (102, 108) |
| `r03-g25-sd-12` | R3 crystals 0.-3 -1.-2 0.-2 -1.-1 0.-1 2.-1 3.0 -3.1 -2.1 -1.1 1.2 -2.3 start 520/2/3 lock - b11 target 2.-1 3.-1 -1.1 1.1 0.2 1.2 -3.3 -2.3 | solved 9 (cut+ cut+ shift− shift− shift− g1+ g2+ g3− g3−), target 034/4/0; 1 sol; work 127; 107 entries (85, 21); contrast g1+ `missing:-1.1` |

In every seeded row the certificate entries are followed by the dead ends per constraint (0, 1), as in the main table.

**Start states and their physical judgements** (solver test 2 asserts both): fx-small and cx-short `51/1/1`
`missing:2.-1`; cx-mass `51/1/1` `missing:1.0`; cx-shape `00/0/0` `missing:2.-2`; cx-cleave `01/0/0` `missing:2.-2`;
solo `20/5/-1` `missing:2.0`; locked, cx-pinned and cx-flag `00/2/0` `missing:1.-1`; plain `04/3/-1`
`missing:0.-2`; deep `315/5/0` `missing:2.-1`; wide `341/5/3` `missing:0.-3`; tight `13/0/1` `missing:0.-2`; worst
`000/0/-3` `missing:0.-2`; the seeded starts as in their rows, judged sd-01 `missing:1.-1`, sd-02 `missing:0.-2`,
sd-03 `missing:1.-3`, sd-04 `missing:-2.0`, sd-05 `missing:1.-1`, sd-06 `missing:2.-1`, sd-07 `missing:0.-1`, sd-08
`missing:1.-2`, sd-09 `missing:1.-1`, sd-10 `excess:1.1`, sd-11 `missing:1.0`, sd-12 `missing:3.-1`.

**Unit cost against ring-and-line cost.** Counting changed entries instead of edits keeps another target on 3 of the
18 solvable levels: `sd-02` `04/3/0` (6 edits, budget 5) instead of `34/3/0` (5); `sd-04` `350/0/0` (7) instead of
`350/5/0` (6); `sd-08` `01/1/-1` (5 edits, budget 3) instead of `04/2/-1` (3). Each pair changes 3 entries.

**Refusals (fx-small unless named).** Refused before any work: budget 0 and 100,000,001 (`budget`); budget 0 with a
1-turn start (`budget`, checked first); starts with 1 turn, 3 turns, turn 6, turn −1, normal 6, offset 3
(`start("board")`); `r03-g25-locked` from `01/2/0` (g2 turned) (`start("board")`). Accepted: the locked level from
`10/2/0` (solved in 2 edits, cut+ cut+, work 49), budget 1 (`undecided(work: 1)`), budget 100,000,000 (solved, work
145).

**Tampered certificates (fx-small, 120 entries; entry 0 the dead end `0,0` of constraint 0, entry 5 the dead end
`0,4,1`, entry 8 the full-vector dead end `0,4,4,0` of constraint 0, entry 50 the solution `2,3,4,3`).** Entry 5
removed → `gap(entry: 5)`; solution 50 relabelled a dead end of constraint 0 → `notViolated(entry: 50)`; entry 0
relabelled a solution → `size("setting")`; entry 0 relabelled constraint 1 → `notViolated(entry: 0)`; the last entry
dropped → `incomplete`; no entry → `incomplete`; entry 8 relabelled a solution → `notSolved(entry: 8)`; domain sizes
`[6, 5, 6]` → `size`, before any entry.

**Validator (asserted, amendment A2; reproduced exactly by the plan-time scratch compile):** `.goal` with `maxLength`
the level budget gives `valid`, shortest equal to the edit count, 1 solved state and 2 (saturated) shortest paths on all
nine levels of SC-R03G2502-007, explored fx-small 671, solo 133, locked 143, plain 980, deep 5,785, wide 8,094, sd-01
201, sd-03 8,161, sd-12 7,315.

**Replay list on `r03-g25-locked`** (g2 locked; budget 5; start `00/2/0`, `missing:1.-1`). Model digest
`ac62c5579444af09016657f9b2a7a796ed54639f57704f8e334a3ac3e6090a3e`, pinned only after two agreeing host runs; action
15 turned g1− (ending at `40/4/0`, open) gives `39a9eed1f3617b564aeb5298003aa537352fc694346340aeb2a894cea9d5415f`; the
empty list `157f6a5d79d137604ee8d4d7fddae40c6c00733a4dada663550c6489ca2909d6`; the witness's own 4 actions
`26fc2c3c405945d0eda1b164bb696e20d531e3de4d23c8a93303995cbd3c5043`.

| # | Action | Expected |
|---|---|---|
| 1 | undo t0 | nothingToUndo (cue none) |
| 2 | redo t0 | nothingToRedo (cue none) |
| 3 | turn g3 +1 t1 | unknownRing (cue shakeRing) |
| 4 | turn g1 +2 t1 | stepOutOfRange (cue shakeRing) |
| 5 | turn g2 +1 t1 | lockedRing (cue lockRing) |
| 6 | shift +1 t1 | accepted, 1 edit, `00/2/1` (`missing:1.-1`) |
| 7 | shift +1 t2 | accepted, 2 edits, `00/2/2` (offset at R) |
| 8 | shift +1 t3 | cutOutOfRange (cue bumpCut) |
| 9 | commit t2 | staleTick (cue none) |
| 10 | commit t4 | failedCommit `missing:1.-1`, 2 edits |
| 11 | undo t5 | 1 edit, `00/2/1` |
| 12 | undo t6 | 0 edits, the start |
| 13 | cut +1 t7 | accepted, 1 edit, `00/3/0` |
| 14 | cut +1 t8 | accepted, 2 edits, `00/4/0` |
| 15 | turn g1 +1 t9 | accepted, 3 edits: the witness target `10/4/0` (solved), not committed |
| 16 | turn g1 +1 t10 | accepted, 4 edits: the contrast state `20/4/0` (`excess:1.0`) |
| 17 | commit t11 | failedCommit `excess:1.0` (the contrast's reason) |
| 18 | cut −1 t12 | accepted, 5 edits, `20/3/0` (`missing:-2.2`) |
| 19 | shift −1 t13 | budgetExhausted (cue flashBudget) |
| 20 | undo t14 | 4 edits, the contrast state |
| 21 | undo t15 | 3 edits, the target |
| 22 | redo t16 | 4 edits, the contrast state |
| 23 | restart t17 | 0 edits, the start |
| 24 | undo t18 | 4 edits, the contrast state (the restart undone) |
| 25 | undo t19 | 3 edits, the target |
| 26 | commit t20 | solved |
| 27 | turn g1 −1 t21 | levelEnded (cue none) |

## Replay, invalid actions, UI and limits

- **Replay strategy:** the solver is a pure function of level, start and budget. The replay digest is the shared chain
  of the play's fingerprints (level fingerprint, state line, edits, outcome; not the tick), pinned on the host and
  both simulators under the RECORD rule, so it is equal across process launches. Every replay is at most 27 actions.
- **Invalid input:** refused with a typed error and nothing computed: `GeodeLocksmithSolverError.budget` (outside
  1 … 100,000,000; first) and `.start("board")`, reason code `r3-g25.solver`. The certificate checker refuses with the
  shared `RefutationError` (`.size` for domain sizes that differ from the level's, before any entry; then `gap`,
  `overlap`, `incomplete`, `notViolated`, `notSolved`). Invalid play actions keep R03-G25-01's nine typed rejections
  and cues (`levelEnded`, `staleTick`, `unknownRing`, `stepOutOfRange`, `lockedRing`, `cutOutOfRange`,
  `budgetExhausted`, `nothingToUndo`, `nothingToRedo`; `GeodeLocksmithPlay.swift:59 … 104`); the replay digest
  records the unchanged state after each one.
- **Impossible states:** a start that is not a board is refused before any work. The following cannot occur on valid
  input; each row gives its argument and the test that asserts it (names proposed):

| # | Cannot occur | Argument | Asserting test |
|---|---|---|---|
| 1 | a refusal of the shared search other than its budget (`domain`, `variables`, `keepLimit`), or a nil `CheapestDialSearch` outcome | sizes are 6, 2R + 1 and 6, at most 5 ≤ 64 variables, keep limit 65,536 ≥ 0, `wraps` has one entry per size, and the start vector read from a board lies inside every domain (`CheapestDialSearch.swift:70`, `RingTurns.swift:173 … 177`) | `sharedSearchNeverRefusesBeyondTheBudget` (every test level) |
| 2 | solutions that exist but cannot be reached (a `stranded` case) | the state graph is a product of 6-cycles and a path of 2R + 1 offsets, connected, every state within 3 + 2R + 3 · free edits | `everyStateIsReachable` (a `PuzzleShortestPath` walk finds 6 · (2R + 1) · 6^free states on every level) |
| 3 | a nil certificate | at most 9,072 entries < 65,536 (`certificateLimit`) | `certificatesAreAlwaysKept` (every level; the bound from public constants) |
| 4 | `undecided` at the default budget | work ≤ 10,885 < 20,000 | `defaultBudgetDecidesEveryLevel` (the bound from public constants; worst 3,145) |
| 5 | `trivial` from a level's own start | the loader refuses a solving start (`startSolved`, `GeodeLocksmithLevel.swift:243 … 247`) | `levelStartsAreNeverTrivial` |
| 6 | a kept target that `physicalJudge` does not solve | `firstViolation` is exact on full vectors (`GeodeLocksmithGeode.swift:32 … 34`, `:226 … 229`); if it failed the answer is `undecided`, never a wrong witness | `everyTargetIsSolvedPhysically` (18 solvable levels) |
| 7 | a contrast reason `solved` or `impossible` | `PuzzleContrast` takes only non-nil reasons and `physicalJudge` never says `impossible` (`:142 … 150`) | `contrastCommitGivesTheContrastReason` |
| 8 | a witness edit of a locked ring, a step other than ±1, or an offset past −R or R | locked rings are not variables; the shared steps are ±1 and a line moves monotonically from start to target, both inside −R … R (`RingTurns.swift:197 … 201`) | `witnessesAreLegalEditsAndReplay` |
| 9 | `ringID` nil in `actions(for:in:)` | every ring edit names a free ring 0 … R − 1 (`:247 … 250`) | `everyWitnessListsItsActionsAndVerifies` (n + 1 actions) |
| 10 | the no-violation branch of `violations` for a prefix longer than the variables or a value outside its domain (`:406 … 409`) | the shared search builds only prefixes of at most 5 entries inside their domains | `certificateEntriesStayInsideTheDomains` |
| 11 | a witness longer than the breadth-first distance | the cost rows are the per-coordinate distances of the product graph, whose sum is the breadth-first distance | `witnessEditsEqualTheBreadthFirstDistance` (18 solvable levels) |

- **UI behaviour:** none in this feature; nothing the solver returns is shown to a player here. The contrast reason is
  the machine text `GeodeLocksmithJudgement.canonicalText` (`missing:<q>.<r>`, `excess:<q>.<r>`); its readable
  wording, localization and VoiceOver label belong to the hints of R03-G25-07. The tutorial's "solver witness at
  quarter speed" (round3.md line 26679) will replay `actions(for:in:)`. No shader, touch or accessibility surface
  exists here; system accessibility audits wait for the device campaign.
- **Code-only art acceptance (proposal for later gates):** this feature draws nothing. Actual screenshots captured
  from the GL renderer on the existing OpenGL ES → ANGLE → Metal path, never mockups, start with the game's visual
  gates (R03-G25-04 and R03-G25-05) as code-only procedural art (the archived "iridescent concentric shells and
  sparkling interior facets; Beveled polyhedra, faceted signed-distance fields, instanced lattices and faux
  dispersion", round3.md line 26686). Proposed captures then: the fx-small start and its solver target, the
  cx-pinned level with its locked rings, and the witness replayed at quarter speed; the solver supplies the states
  and edit lists only.
- **Limits:** default budget 20,000 (clarify Q15), maximum 100,000,000; at most 10,885 nodes and 9,072
  certificate entries per level; at most 5 variables; every test class under 30 s locally (measured, not asserted).

## Counterexamples (real cases the solver must catch)

All three were found and checked by the independent model on 2026-12-26 (plain enumeration of every state and a plain
breadth-first walk); the tests repeat them.

1. **Unsolvable, with a certificate a checker can trust.** `r03-g25-cx-cleave` (R03-G25-01 fixture; ring 1 `0.-1 -1.0
   1.0 0.1`, ring 2 `2.-2 -2.2`, start `01/0/0`, target `2.-2 -2.2`, flagged): every one of the 120 states whose key
   holds both target cells also lays open a ring-1 crystal (`excess`), so no state opens the lock. The solver must
   return `unsolvable(work: 97)` with an 80-entry certificate (20 dead ends of constraint 0, 60 of constraint 1) that
   the checker accepts with count 0, while a plain walk must visit all 1,080 states to say the same. A tampered copy
   of a certificate (fx-small's, entry 5 removed) is refused `gap(entry: 5)`.
2. **A budget boundary: the witness fits the search budget but not the level's edit budget.** `r03-g25-cx-short`
   (data-only; fx-small's data with budget 3; fingerprint `b249cc15…`). The solver must return `solved` with
   fx-small's 4-edit witness (work 145; at search budget 144 `undecided(work: 144)`, at 145 `solved`); its play
   accepts cut+, g1− and g2+, refuses the second g2+ with `budgetExhausted` and commits `failedCommit:missing:2.-1`
   at `42/2/1`, so `verify` is false and R03-G25-03 must give the level budget 4 (with budget 4 `verify` is true). A
   check that compared only the edit count with the search budget would ship an unwinnable level. The cost model
   matters at the same boundary: on `r03-g25-sd-08` (budget 3) a search that priced changed entries instead of edits
   would keep `01/1/-1`, 5 edits away, and certify a 3-edit level as unwinnable; the ring-and-line cost keeps
   `04/2/-1`, 3 edits away (cut−, shift−, g2+).
3. **An impossible state: a solving state that turns a locked ring.** `r03-g25-cx-pinned` (data-only;
   `r03-g25-locked`'s data with g1 locked too, flagged; fingerprint `74f00464…`). The state `10/4/0` opens the lock
   physically (`physicalJudge` solved), and a lock-blind search finds it as the only solution (work 91, 3 edits from
   the start, listed in the shared steps' order: cut+, cut+, g1+). With the lock only the cut is free: the solver
   must return `unsolvable(work: 37)` with a 30-entry certificate proving 0 over the 30 reachable states, refuse
   `10/4/0` as a start
   (`start("board")`), and the play refuses g1+ with `lockedRing`. The flag is honest here; its opposite is
   `r03-g25-cx-flag` (locked's data flagged), which the solver must report `solved` in 3 edits with `contradictsFlag`
   true and `verify` false (its play commits `impossible`); a search that judged full vectors with `judge` instead of
   `physicalJudge` would find 0 solutions there.

## Rejection as a duplicate

The feature is rejected in any of these cases:

- `GeodeLocksmithCore` already has a solver;
- it would add a second enumeration, certificate, cheapest-solution keeper, cost rows, step expansion, breadth-first
  loop, contrast loop, fingerprint chain or replay loop beside the shared pieces, or a private copy of
  `ProductSearch.run` or `CheapestDialSearch.run`;
- it would add a second judgement, placement, cut or clipping test, move rule or judgement memo beside the geode's
  `firstViolation`, `violates`, `physicalJudge`, `onCutSide`, `moves` and `applied`;
- it would copy Snowflake Foundry's, Standing Wave Garden's or Aurora Geode's solver or replay bodies instead of
  composing the shared steps.

None of these holds (checked 2026-12-26: `GeodeLocksmithCore` holds the level, geode, play and puzzle only; no type
named `GeodeLocksmithSolver`, `GeodeLocksmithSolverError`, `GeodeLocksmithSolverResult`, `GeodeLocksmithWitness`,
`GeodeLocksmithContrast` or `GeodeLocksmithReplay` exists under `Packages/`, and no `isBoard` exists in the module).

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- Run-checks (argument lists only, each through `python3 scripts/migration_ledger.py run-check --gate R03-G25-02
  --name <name> -- <argv>`; plan.md gives the final argv and the commits `baseline-head` and `vc-unchanged` start
  from):

| Check | Command (argv) | Expected |
|---|---|---|
| `baseline` | `git diff --exit-code --stat a59f998c5 -- Packages/ExperiencesRound03/GeodeLocksmith` | before any edit: the module unchanged since its last commit |
| `baseline-head` | `git diff --exit-code --stat <clarify commit> HEAD -- Packages/ExperiencesRound03/GeodeLocksmith Packages/VisualCore/Sources/VisualCoreSimulation Packages/VisualCore/Sources/VisualCoreMath` | inputs unchanged since clarify |
| `documented-decls-before` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/GeodeLocksmith --baseline .build/r03g2502-gl-api.txt --update` | `public declarations: 102; undocumented: 0` |
| `build` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` | exit 0 |
| `host-core`, `host-core-r2`, `host-core-r3` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter GeodeLocksmithCoreTests` | runs 1 and 2 print the RECORD digest and exit 0; pin only if both agree; run 3 passes with it |
| `probe` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter GeodeLocksmithSolverProbeTests` | the eight `PROBE` lines of FR-R03G2502-010, each once |
| `pin-set` | `git grep --no-index -L 'pinnedReplayDigest: String = "RECORD"' -- Packages/ExperiencesRound03/GeodeLocksmith/CoreTests/GeodeLocksmithReplayTests.swift` | exit 0 and the file listed |
| `g2501-unchanged` | `git diff --exit-code --stat a59f998c5 --` the four R03-G25-01 sources and six test files, each as one path | byte-identical |
| `no-private-search` | `git grep --no-index -L -e 'head += 1' -e 'prefix.append(0)' -e 'ProductSearch.run' -e 'CheapestSolution(' -- Packages/ExperiencesRound03/GeodeLocksmith/Core/GeodeLocksmithSolver.swift Packages/ExperiencesRound03/GeodeLocksmith/Core/GeodeLocksmithReplay.swift` | exit 0 and both files listed |
| `no-judgement-memo` | `git grep --no-index -L BlockJudgementMemo -- Packages/ExperiencesRound03/GeodeLocksmith/Core/GeodeLocksmithSolver.swift` | exit 0, file listed |
| `documented-decls` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/GeodeLocksmith --baseline .build/r03g2502-gl-api.txt --update` | `public declarations: 131; undocumented: 0` |
| `documented-api` | `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/GeodeLocksmith` | exit 0 |
| `api` | `python3 scripts/check_public_api.py` | PASS; this gate adds or removes no baseline line: "public declarations: 6516" at `561d3e0fe`, or that count moved only by a later foreign commit named in the tick |
| `vc-unchanged` | `git diff --exit-code --stat <specify commit> --` the VisualCoreMath, VisualCoreParameters and VisualCoreSimulation sources and their three test targets | byte-identical |
| `type-check-scan` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no warning in a new file |
| `core-27`, `core-26` | `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing GeodeLocksmithCoreTests --result-name r03-g25-02-core-27` (and `sim-26.5`, `r03-g25-02-core-26`) | pass with the pinned digest; a parallel pair |
| `reference-1` | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` | conditional: only if this gate changes a VisualCore file; exit 0; alone |
| `reference-2` | `python3 scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` | conditional; exit 0; alone |
| `ci-mirror-a` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter` with group a's committed filter as one argument, read from `ci.yml` at run time (`:296`, 8 names) | within 540 s; a warning above 432 s |
| `docs` | `python3 scripts/validate_docs.py` | exit 0 |
| `script-tests-a`, `-b`, `-c` | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` (and `'__main__.[M-Z]*'`, `'tool_tests_*'`), each with run-check `--timeout 900` | exit 0 |
| `ci-read` | `gh run list --workflow ci.yml --branch main --limit 3` | after the pushes; a failure fixed before the next gate |
| `catalog` | `python3 scripts/build_catalog.py --check` | last |

- Every R03-G25-01 pin is unchanged and its files are byte-identical; the new suites pass on the host and both
  simulators. The gate is sealed and recorded; README.md and `docs/automatedtesting.md` are updated with the record.
- The result bundles of `core-27` and `core-26` stay out of git (CLAUDE.md rule 11); a simulator result is never
  device evidence (rule 9), and any device sample of this solver waits for ImplementationLock-100.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/GeodeLocksmith/Core/GeodeLocksmithSolver.swift`: the search over the shared
  rings-and-lines `CheapestDialSearch.run`, the witness, contrast, results and errors, and
  `GeodeLocksmithPuzzle.isBoard` in an additive extension, so R03-G25-01's files stay unedited.
- `Packages/ExperiencesRound03/GeodeLocksmith/Core/GeodeLocksmithReplay.swift`: the replay digest, witness actions,
  witness and certificate checkers, and the R03-F07 parts.
- `Packages/ExperiencesRound03/GeodeLocksmith/CoreTests/GeodeLocksmithSolverTests.swift`: the level table, budget
  boundaries, refusals, certificates and tampering, contrasts, counterexamples, the unit-cost comparison, validator
  agreement, the bound and the cannot-fire table (the data-only and seeded levels as literals).
- `Packages/ExperiencesRound03/GeodeLocksmith/CoreTests/GeodeLocksmithReplayTests.swift`: the 27-action list, its
  pinned digest with the non-failing RECORD helper, the variant, empty and witness digests, witness actions and
  verification.
- `Packages/ExperiencesRound03/GeodeLocksmith/CoreTests/GeodeLocksmithSolverProbeTests.swift`: the non-failing probe
  suite, sole owner of the eight `PROBE` lines (no separate worst suite: the worst search is 3,145 nodes).
- No edit to `Package.swift` (the targets exist), to `ci.yml` (clarify Q17), to any VisualCore file or to any
  R03-G25-01 file. `README.md` and `docs/automatedtesting.md` updated with the gate record.

## Assumptions

- Every decision of §Clarifications is an autonomous assumption under the owner's standing delegation (the safest
  well-supported option, recorded); the three open points of the specify draft were settled by clarify Q15 … Q17
  (§Open points for clarify).
- Curriculum caps (the source's solver depth 14 … 50 moves per world, round3.md lines 26690 … 26699, against a level
  budget of at most 40) are R03-G25-03's rules, not solver limits; no witness exceeds 3 + 2R + 3 · free edits (18).
- The model values are predictions; the tests that pin them are the only evidence. While a pin reads "RECORD", a
  non-failing helper prints its value and the test passes; a sealed gate never holds "RECORD" (`pin-set`).
- R03-G24-02 runs in parallel on Snowflake Foundry and touches neither `GeodeLocksmith/` nor VisualCore; its suites
  join the same CI group a. Both gates build the whole round-three package, so their install-to-solver-commit windows
  never overlap, and the group a mirror that runs after whichever gate's solver suites land last measures both
  (analyze A8; plan §Install and ordering, §CI group timing).
- **Traceability to R03-G25-01** (pass; sealed and recorded by `1f7d07319`; module last changed in `a59f998c5`):

| R03-G25-01 item | Used here as |
|---|---|
| contract §Constraint form (`GeodeLocksmithGeode.swift:27 … 34`, `firstViolation` `:231`, `violates` `:241`, `violations` `:403 … 446`) | the search's dead-end judge and the certificate checker's dead-end test |
| `domainSizes` `:203`, `state(_:values:)` `:214`, `freeRings` (`GeodeLocksmithLevel.swift:356`) | the variables, the full-vector state, the start vector |
| `physicalJudge` `:147`, `judge` `:137` | the target re-judgement and contrast reason; `judge` only through the play's commit |
| `moves` `:157`, `applied` `:176`, `GeodeLocksmithPuzzle` (`GeodeLocksmithPuzzle.swift:18`, `isSolved` `:55`) | the witness replay, the contrast order, the breadth-first oracle, `PuzzleValidator` agreement |
| `onCutSide` `:98` over the shared `HalfSpace.isStrictlyInside` | the archived "convex clipping check", used only through the geode's rules |
| `ringID` `:247`, `GeodeLocksmithAction` (`GeodeLocksmithPlay.swift:31`) | the witness actions |
| `GeodeLocksmithPlay.apply` `:216`, `fingerprint` `:200`, `ActionRejected` `:57` | the witness play, the replay digest and its 9 refusal reasons |
| `certifiedImpossible` (not checked at load, `GeodeLocksmithLevel.swift:19 … 20`) | proven or contradicted by the search (`contradictsFlag`) |
| the ten fixed levels and 29 pins (`GeodeLocksmithTestFixtures.swift`, the five pinned test files) | the model's reproduction and SC-R03G2502-008 |
| FR-R03G2501-010 (the puzzle contract for R03-G25-02 … 03, `GeodeLocksmithPuzzle.swift:1 … 12`) | fulfilled: the solver certifies levels through it |

  It builds also on R03-G03-02, R03-G06-02, R03-G07-02, R03-G10-02, R03-G11-02, R03-G12-02, R03-F07 and R02-F23 (all
  pass). Its shape follows the prior two completions of this phase: R03-G24-02 (Snowflake Foundry, specified and
  planned) and R03-G23-02 (Aurora Geode, recorded), whose solver form it follows through the shared steps; the
  rings-and-lines search follows R03-G10-02 (Standing Wave Garden).
- **Source provenance:** `docs/archive/planning/rounds/round3.md` lines 26663–27727 (the Geode Locksmith design from
  line 26663, "Cut and rotate nested geode rings to align hidden crystalline keys"; the state model at line 26670; the
  win predicate at 26672; the solver basis "exact discrete state BFS + convex clipping check on candidate action" at
  26674; the numeric risks at 26675; the storyboard beat at 26679; the visual signature at 26686; the world caps at
  26690–26699; the R03-G25-02 prompt at line 26818) and line 1092 (the cross-round notes);
  `docs/catalog/experience-catalog.json` (R03-G25); Auto-Creator.md §9.1, the R03-G25 card (line 1947).

### Amendments 2026-12-26 (plan)

- **A1.** SC-R03G2502-003: 10 of 10 invalid requests (budget 0, budget 100,000,001, budget 0 with a 1-turn start, the
  six malformed fx-small starts and locked from `01/2/0`), not 9 of 9; User Story 2 scenario 2 leaves out the
  combined budget-first case.
- **A2.** §Model predictions: the validator's explored counts are asserted like every other model value.
- **A3.** §Nonfunctional guardrails: the breadth-first and validator counts do not depend on Swift's hash seed.
- **A4.** §Nonfunctional guardrails: memory is bounded by arithmetic, not measured on the host.

## Open points for clarify

None. The three points of the specify draft were settled by clarify Q15 … Q17 (§Clarifications).
