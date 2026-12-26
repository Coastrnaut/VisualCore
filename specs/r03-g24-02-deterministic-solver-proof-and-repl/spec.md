# Feature Specification: R03-G24-02 — Snowflake Foundry: deterministic solver, proof and replay

**Feature Branch**: `r03-g24-02-deterministic-solver-proof-and-repl` (spec directory only; work on `main`)

**Created**: 2026-12-26

**Status**: Draft

**Ledger gate**: R03-G24-02 (migration ledger, game feature of experience R03-G24; depends on R03-G24-01) ·
FR-R03G2402-###, SC-R03G2402-###, T-R03G2402-###

**Input**: the archived R03-G24-02 `/speckit-specify` prompt (round3.md line 25753) with the canonical overrides of
the invocation. Feature contract: "Make solver produce machine-checkable win witness and rejection cases; replay hash
equal across process launches." Math foundation: "vertex planes n·x<=d; polytope clipping with epsilon-scaled robust
predicates". Solver basis: "exact discrete state BFS + convex clipping check on candidate action". Product intent:
"Configure six symmetric branching rules to make a target ice form."

Canonical overrides:

- **Packaging (ADR-0009).** Snowflake Foundry is experience R03-G24 (`r03-g24.snowflake-foundry`, premium) inside the
  one VisualCore app. This feature extends `SnowflakeFoundryCore` in `Packages/ExperiencesRound03` (R03-G24-01, pass;
  sealed and recorded by `e50cf3c2b`; the last commit under `SnowflakeFoundry/` is `42c42e4b7`, R03-G25-01's
  `HexCell` lift, pins unchanged) and adds no app target, bundle identifier, XcodeGen scheme or store listing.
  Entitlement is the shared premium purchase (UA-F08) through the shared purchase controller; nothing here unlocks or
  gates a level. Levels and their curriculum are R03-G24-03's work; this feature works on any valid level, including
  the ten fixed levels of R03-G24-01's tests (`SnowflakeFoundryTestFixtures.swift:86 … 163`).
- **Superseded parts of the source prompt.** The source's price, "no IAP", per-round device campaign and prior-round
  device prerequisites are superseded (ImplementationLock-100 replaces them). **Device-only items:** none (pure
  logic). **Owner-only items:** none. No install, launch or test on a physical device before ImplementationLock-100;
  any later device observation of this solver is tagged for after it.
- **Shared features used (all committed, read on 2026-12-26):**
  - R03-G11-02 and R03-G21-02 (`CheapestDialSearch.run(sizes:start:budget:keepLimit:violated:)`, the unit-cost
    overload, `CheapestDialSearch.swift:106 … 132`; `CheapestDialOutcome` `:14`) with R03-G07-02's `CheapestSolution`
    (`CheapestSolution.swift:12`, `record` `:62`: least cost, then fewest changed, the first of a tie kept).
  - R03-G03-02 (`ProductSearch.run` `ProductRefutation.swift:104`, `ProductRefutation` `:21`, `RefutationChecker.verify`
    `:211`, `RefutationError` `:166`; `FingerprintChain.swift:8`). `ProductSearch` accepts up to 64 variables
    (`maxVariables`, `:82`); a Snowflake Foundry level has 1 … 6 (one per free dial).
  - R03-G07-02 (`PuzzleContrast.first`, `PuzzleContrast.swift:22`), R03-G06-02 (`PuzzleReplay.digest` `:24`,
    `replayed` `:49`), R03-G12-02 (`PuzzleShortestPath.search`, `PuzzleShortestPath.swift:63`; used by the tests as an
    independent oracle only, clarify Q14), R03-F07 (`LevelWitness.swift:58`) and R02-F23
    (`PuzzleValidator.certify`, `PuzzleValidator.swift:26`).
  - R03-G22-02 (Moire Observatory, recorded 2026-12-26): the dial solver this feature mirrors — the unit-cost
    `CheapestDialSearch` with the game's `firstViolation` passed straight through (`MoireObservatorySolver.swift:7`,
    `:196`), the board rule (`:190`, `:293`), the witness, the contrast and the replay checkers. R03-G23-02 (Aurora
    Geode, recorded 2026-12-26) gives the RECORD, probe, run-check and CI shapes (§Lessons).
  - R03-G24-01: the level (`SnowflakeFoundryLevel` `SnowflakeFoundryLevel.swift:164`, `SnowflakeFoundryRule` `:94`,
    `line` `:105`, `SnowflakeFoundryEdit` `:116`, `SnowflakeFoundryJudgement` `:132`, `maxBudget` 40 `:180`,
    `certifiedImpossible` `:211`, `freeDials` `:342`, `startRule` `:349`), the mould (`SnowflakeFoundryMould`: `judge`
    `:155`, `physicalJudge` `:165`, `moves` `:174`, `applied` `:190`, `constraintCount` 2 `:202`, `domainSizes`
    `:208`, `rule(_:values:)` `:218`, `firstViolation(_:prefix:)` `:233`, `violates(_:prefix:constraint:)` `:243`,
    `dialID` `:250`, `dial(id:)` `:257`, `readoutHash` `:267`, `judgementDigest` `:276`; all in
    `SnowflakeFoundryMould.swift`), the play (`SnowflakeFoundryAction` `SnowflakeFoundryPlay.swift:30`,
    `ActionRejected` `:52`, `SnowflakeFoundryPlay` `:113`, `fingerprint` `:191`, `apply` `:207`) and the puzzle
    contract (`SnowflakeFoundryPuzzle` `SnowflakeFoundryPuzzle.swift:17`, `rulesID` "r03-g24-snowflake-foundry"
    `:25`, `moves` `:40`, `apply` `:47`, `isSolved` = `physicalJudge` solved `:53`).
- **Reuse (owner ruling of 2026-12-03, CLAUDE.md rule 13).** Every piece above is used unchanged; **no VisualCore
  change is proposed**. A Snowflake Foundry state is six independent dials and one edit sets one free dial to any
  other value (`moves`, `SnowflakeFoundryMould.swift:174 … 183`; `applied`, `:190 … 198`), exactly Moire Observatory's
  shape, so the committed unit-cost `CheapestDialSearch.run` carries the whole search; nothing is lifted, because
  nothing new is written that a second game would copy (§Rejection as a duplicate).
- **The archived basis, mapped onto the committed kernel (and where they disagree).** The committed kernel is not
  the archived math; this feature records the actual API rather than the prompt's words:
  - **No polytope clipping and no epsilon exists.** The archived "vertex planes n·x<=d; polytope clipping with
    epsilon-scaled robust predicates" (round3.md line 25605) became, in R03-G24-01, an axial hexagonal mould of six
    integer half-planes n·(q, r) ≤ d (`SnowflakeFoundryMould.swift:9 … 13`, planes `:340 … 349`), membership by the
    shared `HalfSpace.isStrictlyInside` (`:534`); there is no epsilon and no floating point anywhere in the truth.
  - **"Exact discrete state BFS"** over the rules: a state is a rule (six dials 0 … 2), a move one free dial set to
    another value. Because one edit can set a dial to any value and edits on different dials commute, the
    breadth-first distance from a start to a rule is exactly the number of free dials whose values differ (each
    changed dial needs one edit and one suffices). The unit-cost search prices exactly that; the model checks the
    equality with a plain breadth-first walk on all 19 solvable model levels (§Model predictions).
  - **"Convex clipping check on candidate action"** is the committed edit rule: a candidate edit exists only for a
    free dial and a value in 0 … 2 other than the current one (`applied`, `:192 … 194`); the cells the growth may
    touch are exactly those inside the six planes (`SnowflakeFoundryLattice`, `:517 … 552`). Adding a second clipping
    test would be a second move rule beside `moves` and `applied`.
  - **No tick-held predicate.** The archived win predicate "held for 7 fixed ticks" (round3.md line 25607) has no
    counterpart: the committed judgement is a pure function of the rule after the level's T ticks (`judge`, `:155`),
    so a solved rule stays solved and the replay needs no snapshot.
- **Why no `stranded` result.** Unlike Aurora Geode (whose steps can be blocked by other sources), every rule over the
  free dials is reachable from every start in at most `freeDials.count` edits, so "solutions exist but none is
  reachable" cannot occur (impossible-state row 2); the result set is Moire Observatory's four cases.

## Lessons up front

Taken from R03-G23-02 (Aurora Geode; spec, plan, research §Tuning and its installed code), R03-G22-02 and R03-G24-01's
own record:

- **Contract compile first.** The plan compiles the two Core files of `contracts/solver.md` in a scratch package
  against the committed `SnowflakeFoundryCore`, and the first implement step after the baselines compiles them again
  with the test-side fixture API before any agent drafts (R03-G23-02 T-002: the install then built with no fix;
  R03-G22-02 found two signature slips only at implement).
- **Probe lines are owned per suite.** Each `PROBE` line has exactly one owning suite, named in FR-R03G2402-010, so a
  `probe` run prints every promised line once and the record checks each is present (R03-G23-02 analyze amendment N3
  split the worst-level lines from the probe suite after the fact). The replay tests get their own non-failing RECORD
  helper: R03-G24-01's `checkPin` records an Issue on "RECORD" (`SnowflakeFoundryTestFixtures.swift:30 … 38`, the Issue
  at `:34`), so it cannot serve a first run that must exit 0. While the pin reads "RECORD" the helper prints `RECORD
  replay-digest <hex>` (amendment A2) and passes; the value is written in only after two agreeing exit-0 host runs.
- **Reasons that cannot fire are listed.** §Impossible states holds the table: each row names the reason, the argument
  why it cannot fire on valid input and the test that asserts it (R03-G23-02 asserted all 11 of its rows in one host
  run, research §Tuning).
- **Run-check argument lists only.** No `bash -c`, no `python3 -c`, no pipes (§Exit gates); absence checks use
  `git grep --no-index -L`, never `/usr/bin/grep -L`, whose exit status is inverted for this use (R03-G21-02).
- **CI group a now holds SnowflakeFoundry; plan the time.** R03-G23-02 moved `AuroraGeode`, `SnowflakeFoundry` and
  `GeodeLocksmith` from group c to group a (`.github/workflows/ci.yml:292 … 296`, filter `:296`, job limit 45 minutes
  `:286`). Group a's local mirror on R03-G23-02's final tree took **379.7 s** (8 names with `PhotonOrchard`;
  R03-G23-02 research §Tuning), 52.3 s under the 432 s (80 % of 540 s) warning line and 79.3 s under the 459 s move
  line. This feature adds about 50 small solver tests to `SnowflakeFoundryCoreTests` (R03-G24-01's 71 tests took
  10.92 s as a bundle in R03-G22-02's group c mirror log). Every search here is at most 1,093 nodes (§Budget versus
  levels); the bundle's suites run in parallel, so the three new suites add about the time of the slowest (the
  solver suite's full-vector and prefix sweeps, about 5 … 15 s; research S12), group a about 385 … 395 s (plan §CI
  group timing); **no group move is planned** (clarify Q15). The gate
  measures `ci-mirror-a` once on its final tree: within 540 s required, a warning above 432 s, and above 459 s the
  R03-G17-04 rule applies (the heaviest game of group a moves on).
- **Predict from the committed code, not from a plan.** The model (§Model predictions) transcribes the committed
  growth, three-valued growth, `violations`, judgement, readout text, judgement digest, moves, `applied` and the play,
  and before predicting anything reproduces **all 28 pinned values** of `SnowflakeFoundryCoreTests` (10 level
  fingerprints `SnowflakeFoundryLevelTests.swift:35 … 46`, 2 readout hashes and 10 judgement digests
  `SnowflakeFoundryMouldTests.swift:45 … 74`, 4 search pins `SnowflakeFoundryCounterexampleTests.swift:49 … 52`, the
  84-action play chain `SnowflakeFoundryPlayTests.swift:44 … 45`, the explored count 473
  `SnowflakeFoundryPuzzleTests.swift:40`).
- **No VisualCore change, so no lift window.** VisualCoreMath, VisualCoreParameters and VisualCoreSimulation stay
  byte-identical (`vc-unchanged`) and the API baseline gains no line from this gate (`api`: "public declarations:
  6516" since R03-G16-05's lift `d03dc8474` added 3 lines in VisualCoreRendering and VisualCoreShaderSource on
  2026-12-26, outside `vc-unchanged`'s scope; 6513 at the clarify commit). The two reference chunks run only if a
  VisualCore file changes (rule 13; faster gates, 2026-11-14; amendment A1).
- **Documented declarations, exact counts.** `check_public_api.py`'s own scan of `Packages/ExperiencesRound03/
  SnowflakeFoundry` reports **107** public declarations and 0 undocumented today (read with the script's `scan`,
  writing nothing). The proposed surface (clarify Q9) has 31 public declaration lines; `public var reasonCode: String`
  and `public static let maxBudget: Int` already exist and collapse, so 29 distinct lines are added and
  `documented-decls` expects **136** with 0 undocumented (the model's `api.py`).
- **No wall-clock assertion; tests are short.** Times are printed as probes; CI runners are slower. The largest search
  of the tests is 898 nodes (`r03-g24-worst`); no long, soak or endurance run exists.

## Product meaning

For any level, the solver answers whether the free dials can be set so that the ice grown from the seeds over the
level's ticks is exactly the target form: every target cell ice, no ice outside it. If they can, it returns:

- the rule a player reaches with the fewest dial edits, and the edits themselves;
- how many rules grow the target form, and whether that rule is unique.

It also returns two things a checker can verify without trusting the solver: a proof of the solution count (including
that no other rule grows the target), and one tempting wrong edit from the solution with the reason the mould gives
(a target cell missing or an ice cell in excess). A level no rule solves is reported **unsolvable** with a proof.
Replaying any list of actions gives a hash that is the same in every process and on every platform.

## Clarifications

### Session 2026-12-26 (specify; decisions recorded autonomously)

- Q1: What are the search variables and the constraints? → A: `SnowflakeFoundryMould.domainSizes(level)` (`:208`):
  one variable per free dial in ascending order, domain 3 (0 inert, 1 freeze, 2 thaw); 1 … 6 variables. A full vector
  becomes a rule through `SnowflakeFoundryMould.rule(level, values:)` (`:218`), locked dials at their stored values.
  The constraints are the mould's own (`constraintCount` 2): 0 a target cell surely empty after T ticks, 1 a cell
  outside the target surely ice, decided by the committed three-valued growth (`:27 … 36`, `violations` `:469 …
  487`). It is sound on prefixes and exact on full vectors (nil exactly when `physicalJudge` is `solved`), so the
  search proves or disproves `certifiedImpossible` (`SnowflakeFoundryLevel.swift:19`: not checked at load).
- Q2: How is the search run? → A: Through the committed unit-cost `CheapestDialSearch.run(sizes: domainSizes, start:
  the start rule read at the free dials, budget:, keepLimit: 65,536, violated: firstViolation)`, which runs the shared
  `ProductSearch.run` (odometer order, every node judged, the root included) and keeps the cheapest solution. No
  visited set, no judgement memo: each node costs one committed `firstViolation`, so the judgements equal the work.
- Q3: Which cost does the witness minimise? → A: The edit count: the number of free dials whose value differs from the
  start, which is the breadth-first distance over `SnowflakeFoundryPuzzle` (Overrides, "Exact discrete state BFS").
  Ties keep the first vector in odometer order (`CheapestSolution.record`). The edits are listed in dial order, one
  `SnowflakeFoundryEdit(dial: freeDials[i], value: best[i])` per changed variable; edits on different dials commute,
  so `SnowflakeFoundryPuzzle.apply` accepts each in turn.
- Q4: How is the budget counted? → A: Work is the shared search's visited nodes (the root and every single
  assignment). When the search would visit node budget + 1 the result is `undecided(work:)` with the counted nodes.
  The whole search runs even when the start solves, so the count, the work and the certificate are those of the whole
  rule space. Default budget **2,000** (clarify Q13): the full ternary tree over six free dials has 1 + 3 + … + 729
  = 1,093 nodes, so every valid level is decided.
- Q5: What is the proof? → A: The shared `ProductRefutation` over the variable domains, kept whole: it holds at most
  729 entries (one per full vector), far below the 65,536-entry `certificateLimit`, so it is never nil
  (impossible-state row 3). The checker judges dead ends by `violates(level, prefix:, constraint:)` (`:243`) and
  solutions by `rule(level, values:)` existing and `firstViolation` nil, after checking the domain sizes.
- Q6: Which wrong edit is the rejection case? → A: `PuzzleContrast.first(SnowflakeFoundryPuzzle(level:), from:
  target, reason:)` with the reason `physicalJudge` of the edited rule when it is not `solved`
  (`missing:<q>.<r>` or `excess:<q>.<r>`); not counted as work. On all 19 solvable model levels it is the first listed
  move (the first free dial set to its lowest other value).
- Q7: What are the results? → A: `undecided(work:)` for an unfinished search; `unsolvable(work:certificate:)` when no
  rule solves; `trivial(witness)` when the kept vector costs 0 (the start solves; only from a start other than the
  level's, which never solves); `solved(witness)` otherwise. The target is judged again by `physicalJudge`; should it
  not solve, the solver answers `undecided` with the work spent rather than a witness it cannot back.
- Q8: Which starts are accepted? → A: Exactly the boards of the level, by a new public
  `SnowflakeFoundryPuzzle.isBoard(_:)` in an extension in the new solver file (R03-G24-01's files stay unedited):
  exactly six dials, each 0 … 2, every locked dial at its stored value. `SnowflakeFoundryRule` itself is unchecked
  (`SnowflakeFoundryLevel.swift:91 … 93`) and the mould reads malformed dials as inert without trapping
  (`SnowflakeFoundryMould.swift:23 … 25`), so the solver checks the board first. Budget first (`.budget(n)`), then the
  board (`.start("board")`), both before any work. Verification always starts from the level's start rule.
- Q9: What are the public names and errors? → A: Mirroring R03-G22-02 with R03-G24-01's prefix (every name grepped
  across `Packages/` on 2026-12-26 with no match):
  - `SnowflakeFoundrySolver.solve(_:start:budget:) throws(SnowflakeFoundrySolverError) ->
    SnowflakeFoundrySolverResult`, with `defaultBudget` 2,000, `maxBudget` 100,000,000 and `certificateLimit` 65,536;
  - `SnowflakeFoundrySolverError.budget(Int)` and `.start(String)`, reason code `r3-g24.solver`, budget first;
  - `SnowflakeFoundrySolverResult`: `solved(SnowflakeFoundryWitness)`, `trivial(SnowflakeFoundryWitness)`,
    `unsolvable(work:certificate:)`, `undecided(work:)`;
  - `SnowflakeFoundryWitness` (`target`, `moves`, `changedEntries`, `solutionCount`, `work`, `contrast`,
    `certificate`, `contradictsFlag`, plus the computed `moveCount` and `isUnique`) and
    `SnowflakeFoundryContrast(move:reason:)` (reason a `SnowflakeFoundryJudgement`), `contrast` nil when none;
  - `SnowflakeFoundryReplay`: `digest(_:actions:)`, `actions(for:in:)`, `verify(_:witness:)`,
    `verifyCertificate(_:_:)`, `pipelineParts(_:)`;
  - `SnowflakeFoundryPuzzle.isBoard(_:)`.
- Q10: How are witness edits played? → A: `actions(for:in:)` turns edit i (0-based) into `.set(dial: "k<n>", value:,
  tick: i + 1)` with the id of `SnowflakeFoundryMould.dialID` (`:250`), then `.commit(tick: n + 1)`. The play ends
  `solved` exactly when n ≤ the level budget and the level is not `certifiedImpossible`; past the budget it refuses
  edit budget + 1 (`budgetExhausted`, `SnowflakeFoundryPlay.swift:276`), and a flagged level's commit ends
  `impossible` (`:264 … 271`). `verify` is false in both cases while the puzzle replay still reaches the target.
- Q11: How is the replay digest formed, which list is pinned, what does the probe print? → A: `PuzzleReplay.digest(
  from: SnowflakeFoundryPlay(level:), actions:, apply:, fingerprint:)`, each action applied with its result ignored,
  the play's `fingerprint` (`SnowflakeFoundryPlay.swift:186 … 201`: level fingerprint, rule line, edits, outcome
  text; never the tick or the undo and redo lists) hashed before the first action and after each one. The pinned list
  is the 22 actions of §Model predictions on `r03-g24-locked`, which show all 9 refusal reasons.
- Q12: Which categories of the prompt do not apply? → A: Camera and gesture timing, geometry, shading, persistence,
  the level catalog, renderer fallback paths and D3 resource caps belong to R03-G24-03 … 10 and the device campaign.
  The archived numeric risks ("zero-area faces, z-order transparencies, unmanifold mesh", round3.md line 25610) do not
  reach the truth: the mould is a set of integer cells, there is no mesh and no floating point.

### Session 2026-12-26 (clarify; the lead under the owner's standing delegation)

- Q13: What default work budget does the solver use when the caller gives none? → A: 2,000 search nodes, the
  smallest round thousand above the bound of 1,093 nodes that a search over six free dials can visit (worst level
  found 898). Rejected: exactly 1,093 (a later change of the dial count would break it with no visible margin) and
  40,000 (uniformity with R03-G22-02 buys nothing here and hides how small the space is). Testable by
  `defaultBudgetDecidesEveryLevel` and the 51 budget boundaries of §Model predictions.
- Q14: Which search carries the archived "exact discrete state BFS"? → A: the shared unit-cost
  `CheapestDialSearch.run` carries the solver (one call gives the count, the certificate and the nearest rule);
  `PuzzleShortestPath.search` over `SnowflakeFoundryPuzzle` is a test oracle only, asserting that the breadth-first
  edit distance and target equal the solver's on every solvable fixed and seeded level (19 of 19 in the model).
  Rejected: R03-G23-02's two-step form (`ProductSearch`, then `PuzzleShortestPath` with up to 729 discovered rules
  added to the work), which only adds work, since an edit sets one free dial and edits on different dials commute.
- Q15: Where does the Snowflake Foundry suite run in CI, and how is its time checked? → A: it stays in
  round03-host-tests group a with no `ci.yml` edit; the gate runs `ci-mirror-a` once on its final tree, with the
  warning above 432 s and R03-G17-04's move rule above 459 s (group a at 379.7 s before this feature). Rejected: a
  `ci-mirror-a-before` run as well, since the seconds this feature adds are measured directly by the suite's own
  duration in `host-core`, and a second mirror costs about 6 minutes for no decision.

### Amendments 2026-12-26 (plan)

- A1: `reference-1` and `reference-2` are conditional: they run only if a VisualCore file changes, which no task
  plans (CLAUDE.md rule 13; the owner's faster-gates ruling of 2026-11-14).
- A2: the replay tests' RECORD helper prints `RECORD replay-digest <hex>`; the probe suite stays the one owner of
  `PROBE replay-digest` (FR-R03G2402-010), so a run of the whole target prints each `PROBE` line once.
- A3: `no-private-search` also tests `-e 'CheapestSolution('` (FR-R03G2402-001's keeper ban).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every solvable level has a minimal, checkable witness (Priority: P1)

The curriculum compiler (R03-G24-03) gives the solver a level and receives the rule nearest the start in edits, the
edits that reach it and the solution count.

**Why this priority**: without a witness no level can be certified playable.

**Independent Test**: solve each solvable test level and replay the witness through the puzzle and the play.

**Acceptance Scenarios**:

1. **Given** `r03-g24-fx-small` (start `100220`, `missing:1.-2`, budget 6), **When** it is solved at the default
   budget, **Then** the result is `solved` with target `112021`, edits k2→1, k3→2, k4→0, k6→1 (4 edits), 1 solution,
   work 25, a 17-entry certificate, and `verify` is true.
2. **Given** `r03-g24-tight` (start `110222`, budget 1), **When** solved, **Then** the target is `110220` by one edit
   (k6→0) although `111220` solves too (2 solutions, the nearer kept), work 37.
3. **Given** `r03-g24-locked` (k1, k2 locked) **When** solved from the start `100102` (a board), **Then** the result is
   `trivial` with 0 edits and work 13.

### User Story 2 - The search is bounded, sound and fails closed (Priority: P1)

**Why this priority**: an unbounded or unsound search would certify wrong levels or hang the compiler.

**Independent Test**: budgets at W − 1 and W on every test level; invalid requests refused before any work.

**Acceptance Scenarios**:

1. **Given** fx-small, **When** solved at budget 24, **Then** `undecided(work: 24)`; at 25 `solved`.
2. **Given** a budget of 0 or 100,000,001, or a start with 5 dials, 7 dials, a value 3 or −1, or a locked dial changed,
   **When** solved, **Then** it is refused with `r3-g24.solver` before any node (budget checked first).
3. **Given** every test level, **When** the search ends a branch, **Then** no rule under that branch solves (the
   constraint form agrees with the physical judgement on all 10,620 full vectors and is sound on all 5,297 proper
   prefixes of the 26 model levels).

### User Story 3 - Uniqueness and impossibility are proven, not asserted (Priority: P1)

**Independent Test**: the certificate checker re-verifies every certificate from the level's public rules only.

**Acceptance Scenarios**:

1. **Given** `r03-g24-cx-twins` (flagged), **When** solved, **Then** `unsolvable(work: 25)` with a 17-entry certificate
   that the checker accepts with count 0.
2. **Given** `r03-g24-cx-flag` (the data of `r03-g24-locked`, flagged), **When** solved, **Then** `solved` in 2 edits
   with `contradictsFlag` true and `verify` false (counterexample 3 note).
3. **Given** fx-small's certificate tampered in 7 ways (§Model predictions), **When** checked, **Then** each is
   refused with the predicted `RefutationError`.

### User Story 4 - Each level carries a rejection case (Priority: P1)

**Independent Test**: the contrast of every witness, committed after the witness, gives its reason.

**Acceptance Scenarios**:

1. **Given** fx-small's target `112021`, **When** the contrast is asked, **Then** it is k1→0 with `missing:1.-3`.
2. **Given** `r03-g24-locked`, **Then** the contrast is k3→1 with `excess:0.3`, and a commit after the witness and the
   contrast reports `failedCommit:excess:0.3`.

### User Story 5 - Replays hash identically across launches and platforms (Priority: P2)

**Independent Test**: the 22-action list's digest on the host and both simulators equals the pinned value.

**Acceptance Scenarios**:

1. **Given** the list on `r03-g24-locked`, **When** digested in two processes, **Then** both give the pinned value
   (model `b014f566…`).
2. **Given** action 7 changed to k3→2, **Then** the digest changes (model `00b2a043…`).
3. **Given** the empty list, **Then** the digest is the chain of the start fingerprint alone (model `3b2e75fd…`).

### Edge Cases

- A start that already solves (from another board than the level's start): `trivial`, the whole search still runs.
- Ties: `tight` and every "several" level keep the nearest rule, the first in odometer order among equals.
- The root refuted: `r03-g24-cx-reach` is `unsolvable(work: 1)` with a one-entry certificate (constraint 0).
- The fewest variables among the test levels: `r03-g24-sf-12` (k2, k3, k4, k6 locked; 2 variables, 9 rules) solves
  in 2 edits. No level of the 26 has a single variable (five dials locked); that case (3 rules, whole tree 4 nodes)
  is covered by the node-bound arithmetic of FR-R03G2402-002 only.
- A flagged level that solves physically (`r03-g24-cx-flag`), and an honest flagged level that would solve if a locked
  dial could move (`r03-g24-cx-pinned`, counterexample 3).
- A witness longer than the level budget (`r03-g24-cx-short`, counterexample 2).
- The largest mould (`r03-g24-wide`, 127 cells, 8 ticks): work 79, decided at the default budget.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G2402-001**: The solver MUST search the variables of `domainSizes` in odometer order through the committed
  unit-cost `CheapestDialSearch.run(sizes:start:budget:keepLimit:violated:)` with the mould's `firstViolation` as the
  dead-end judge on every node, the root included. It MUST NOT compose `ProductSearch` and `CheapestSolution` by hand
  or write its own enumeration or breadth-first loop.
- **FR-R03G2402-002**: The search MUST be exact and sound: it ends a branch only where `firstViolation` reports a
  violation and counts every solving rule once. It MUST call no second judgement, growth or clipping test beside the
  mould's public rules and keep no visited set or judgement memo. Its work MUST be at most 1,093 nodes.
- **FR-R03G2402-003**: The witness MUST minimise the edit count from the start (the free dials whose value differs),
  ties broken by the first vector in odometer order; the edit count MUST equal the breadth-first distance over
  `SnowflakeFoundryPuzzle` (test oracle `PuzzleShortestPath.search`). The targets need not be equal in general: the
  oracle keeps the first goal it discovers (lexicographically first move list), the solver the first vector in
  odometer order, and under a tie these can differ (three free dials from 000 with solutions 110 and 011: the
  oracle finds 110 first, the solver keeps 011). Equal targets on the 19 solvable test levels are a model
  observation that solver test 5 asserts for those levels only.
- **FR-R03G2402-004**: The witness MUST list its edits in dial order, one `SnowflakeFoundryEdit` per changed free dial,
  each accepted by `SnowflakeFoundryPuzzle.apply` in turn, ending at the target; a locked dial is never edited.
- **FR-R03G2402-005**: The solver MUST be bounded by a work budget counted in visited search nodes and MUST return
  `undecided(work:)` with the nodes counted when the budget runs out first. The default budget MUST decide every valid
  level (at least 1,093; default 2,000, clarify Q13).
- **FR-R03G2402-006**: Results MUST be `solved(witness)`, `trivial(witness)`, `unsolvable(work:certificate:)` or
  `undecided(work:)`; the witness carries the target, edits, changed entries, solution count, work, contrast,
  certificate and `contradictsFlag`, and the target is judged again by `physicalJudge` before it is returned.
- **FR-R03G2402-007**: The puzzle MUST expose `SnowflakeFoundryPuzzle.isBoard(_:)` (six dials 0 … 2, locked dials as
  stored); the solver MUST refuse a start that is not a board before any work, after the budget check.
- **FR-R03G2402-008**: For a solved or trivial witness the solver MUST report the contrast through the shared
  `PuzzleContrast` (the first listed move whose rule is not solved, with its physical judgement), or nil.
- **FR-R03G2402-009**: A witness checker MUST re-verify a witness from the level's start rule with the public rules
  only (board, `physicalJudge` solved, edit count equal to the edits, `PuzzleReplay.replayed` reaching the target, a
  fresh play of the actions ending `solved` at the target). A certificate checker MUST re-verify a certificate from the
  level alone (domain sizes first, then the shared `RefutationChecker` with `violates`, `rule(values:)` and
  `firstViolation`) and return the proven count.
- **FR-R03G2402-010**: A replay digest MUST hash the play's fingerprint before the first action and after each action
  through the shared `PuzzleReplay` and `FingerprintChain`, refused actions included, so n actions chain n + 1
  fingerprints. The non-failing probe suite MUST print `PROBE replay-digest <hex>`, `PROBE replay-digest-action7-v2
  <hex>`, `PROBE replay-digest-empty <hex>`, `PROBE fx-small-ms <n>`, `PROBE wide-ms <n>`, `PROBE wide-work <n>`,
  `PROBE worst-ms <n>` and `PROBE worst-work <n>`, each owned by that one suite and printed once per run.
- **FR-R03G2402-011**: Every input MUST be validated before any work: a budget outside 1 … 100,000,000 or a start that
  is not a board is refused with a typed `ReasonCodedError` (reason code `r3-g24.solver`); no input traps.
- **FR-R03G2402-012**: The witness MUST convert to the R03-F07 shape (solution edits, shortest, explored = work), and
  `PuzzleValidator.certify` MUST agree with it on the small unique levels of SC-R03G2402-007.
- **FR-R03G2402-013**: The feature MUST leave R03-G24-01's four source and six test files and the VisualCore modules
  it uses byte-identical and keep all 28 pinned values of `SnowflakeFoundryCoreTests` unchanged.
- **FR-R03G2402-014**: The feature MUST keep `SnowflakeFoundry` in round-three host group a and show the group a local
  mirror within 540 s on its final tree (`ci-mirror-a`), recording a warning above 432 s and applying R03-G17-04's
  move rule above 459 s (clarify Q15).

### Input schema (proposal)

| Field | Type | Rule |
|---|---|---|
| `level` | `SnowflakeFoundryLevel` | any valid level (R03-G24-01): mould bounds 1 … 6 (7 … 127 cells), 1 … 3 seeds, 1 … 8 ticks, 6 dials 0 … 2, 0 … 5 locked, 1 … 127 target cells, budget 1 … 40 |
| `start` | `SnowflakeFoundryRule?` | a board of the level (FR-R03G2402-007); nil means the level's start rule |
| `budget` | integer | work budget in search nodes, 1 … 100,000,000; default 2,000 (clarify Q13) |
| `actions` (replay) | `[SnowflakeFoundryAction]` | any list; refused actions are recorded as unchanged states |
| `witness` (checker) | `SnowflakeFoundryWitness` | checked against the level's start rule only |
| `certificate` (checker) | `ProductRefutation` | checked against the level alone; domain sizes equal `domainSizes(level)` (3 per free dial) |

### Nonfunctional guardrails

- Integers only; no random source, no wall clock, no floating point; the solver is a pure function of level, start and
  budget, giving the same result and certificate on every platform.
- Every public and internal declaration carries `///` documentation with its cost; `documented-decls` goes from 107 to
  136 with 0 undocumented. The VisualCore API baseline is unchanged.
- Memory: one prefix of at most 6 entries and a certificate of at most 729 entries of at most 6 `Int` each (well under
  100 KB by arithmetic); no visited set. Bounded by arithmetic only (plan §Memory budget); no memory is measured at
  this gate, and device memory waits for the device campaign after ImplementationLock-100.
- The test oracles do not depend on Swift's per-process hash seed: `PuzzleShortestPath`'s visited table changes only
  its slot order, never which states are found or their discovery order (`PuzzleShortestPath.swift:117 … 118`), and
  `PuzzleValidator` keeps its states in discovery order with a dictionary for lookup only
  (`PuzzleValidator.swift:73`), so the discovered and explored counts asserted by the tests are exact.
- Time: at most 1,093 nodes, each one three-valued growth of at most 8 ticks × 127 cells × 6 neighbours; every test
  class runs in under 30 s locally (measured as a probe, not asserted).
- Privacy, money and provenance: no network, no stored data, no analytics, advertising or tracking code and no SDK;
  entitlement stays the shared premium purchase; original code over textbook depth-first enumeration with refutation,
  no third-party source or asset.

### Key Entities

- **Witness**: target rule, edits, changed entries, solution count, work, contrast, certificate, flag contradiction.
- **Contrast**: one puzzle edit from the target and the judgement it earns (`missing` or `excess`).
- **Certificate**: the shared refutation over 3-value domains, one per free dial.
- **Replay digest**: the fingerprint chain over a play.

## Success Criteria *(mandatory)*

Each criterion is a measurable outcome; **Evidence** names the oracle or runtime that proves it.

- **SC-R03G2402-001**: On 26 of 26 model levels (the ten R03-G24-01 fixed levels, four data-only levels and twelve
  seeded levels) the verdict, edit count, solution count, work, certificate size and dead ends per constraint equal
  the predicted values; the edit count equals an independent breadth-first distance and the target the breadth-first
  target on 19 of 19 solvable levels. **Evidence:** the independent model; a plain enumeration and a
  `PuzzleShortestPath` walk in the tests (`host-core`).
- **SC-R03G2402-002**: On 26 of 26 levels the solution count equals a plain enumeration over every rule of the free
  dials, and every rule is reachable from the start (3^free rules, 9 … 729). **Evidence:** the tests; the model.
- **SC-R03G2402-003**: The work budget is honoured at 51 boundaries (W − 1 undecided and W decided on 25 levels; W = 1
  on cx-reach); 9 of 9 invalid requests are refused before any work, the budget first; 3 boundary requests are
  accepted (a locked-level start with k3 changed, budget 1, budget 100,000,000); a solve without a budget equals one
  with 2,000 on fx-small (work 25). **Evidence:** the solver tests (`host-core`); `no-private-search`.
- **SC-R03G2402-004**: 100 % of the certificates of the 26 levels are accepted and prove the predicted count (7 prove
  0); 7 of 7 tampered certificates and 1 wrong domain-size list are refused with the predicted reason. **Evidence:** the
  shared checker judging with the mould's public rules only; the model's checker.
- **SC-R03G2402-005**: 19 of 19 contrasts carry the physical judgement of their rule; on 12 of 12 eligible levels
  (witness + 1 within the budget, not flagged) a commit after the witness and the contrast reports exactly that reason.
  **Evidence:** the play in the tests; the model.
- **SC-R03G2402-006**: The 22-action replay digest is identical on 3 of 3 runtimes and equals the pinned value (RECORD
  rule); 1 changed action changes it; the probe prints all 8 promised lines; all 9 refusal reasons appear in the list
  with their cues. **Evidence:** `host-core`, `probe`, `core-27` (iOS 27.2 simulator), `core-26` (iOS 26.5 simulator).
- **SC-R03G2402-007**: On 8 of 8 small unique unflagged levels whose witness fits the budget (fx-small, solo, locked,
  thaw, wide, sf-10, sf-11, sf-12) `PuzzleValidator.certify` (uniqueness `.goal`, `maxLength` the level budget)
  agrees: valid, shortest equal to the edit count, one solved state. **Evidence:** the validator in the tests.
- **SC-R03G2402-008**: 3 of 3 counterexamples are reported exactly as written; 28 of 28 R03-G24-01 pins unchanged;
  R03-G24-01's 10 files byte-identical; VisualCore unchanged. **Evidence:** `host-core`, `g2401-unchanged`,
  `vc-unchanged`, `api`.
- **SC-R03G2402-009**: The module's documented-declarations count goes from 107 to exactly 136 with 0 undocumented.
  **Evidence:** `documented-decls-before`, `documented-decls`, `documented-api`; the model's `api.py`.
- **SC-R03G2402-010**: The group a local mirror finishes within 540 s with `SnowflakeFoundry` in its filter.
  **Evidence:** `ci-mirror-a`, `ci-read`.

## Model predictions

An independent Python model was built on 2026-12-26 for this specify step (`run_all.py` with `rules.py`,
`levels.py`, `pins.py`, `search.py`, `solver.py`, `gen.py` and `api.py`, standard library only; run from the
repository root as `python3 .autonomy/private/lead-scripts/g2402/run_all.py` in about 10 seconds; kept with the
lead's private scripts, never committed). It never imports repository code: its rules were written from the committed
`SnowflakeFoundryLevel.swift`, `SnowflakeFoundryMould.swift`, `SnowflakeFoundryPlay.swift` and
`SnowflakeFoundryPuzzle.swift`; only `pins.py` and `api.py` read committed files (the pinned literals and the
declaration lines). Before use it reproduces **all 28 pinned values** (fx-small fingerprint `29b5a709…`, readout
hashes `40487f8c…` and `847bce93…`, the ten judgement digests, the four search pins such as "work 25 dead 0:10,1:6
entries 17", the 84-action chain `ac667814…` with 46 refusals over 9 reasons, the explored count 473). The solver
model transcribes `ProductSearch.run`, `CheapestSolution.record`, the unit-cost `CheapestDialSearch.run`,
`PuzzleShortestPath.search`, `PuzzleContrast.first`, `PuzzleReplay` and `RefutationChecker.verify`. Edits are written
`k<n>→<v>` (dial n − 1 set to v), rules as six-digit lines k1 … k6. Prediction digest of the whole model output:
`a24fe8e13a8a984eae22b98d2f3d397533c260fbf5faf7a4ef02e2bf8af85964` (two agreeing runs).

| Level | Verdict | Edits / budget | Solutions | Work | Certificate (dead ends 0, 1) | Target | Witness | Contrast |
|---|---|---|---|---|---|---|---|---|
| `r03-g24-fx-small` | solved | 4 / 6 | 1 | 25 | 17 (10, 6) | `112021` | k2→1 k3→2 k4→0 k6→1 | k1→0 `missing:1.-3` |
| `r03-g24-cx-symmetry` | unsolvable | — / 4 | 0 | 10 | 7 (2, 5) | — | — | — |
| `r03-g24-cx-reach` | unsolvable | — / 4 | 0 | 1 | 1 (1, 0) | — | — | — |
| `r03-g24-cx-twins` | unsolvable | — / 6 | 0 | 25 | 17 (8, 9) | — | — | — |
| `r03-g24-solo` | solved | 3 / 5 | 1 | 25 | 17 (9, 7) | `100122` | k1→1 k2→0 k3→0 | k1→0 `missing:1.-3` |
| `r03-g24-locked` | solved | 2 / 3 | 1 | 13 | 9 (3, 5) | `100102` | k3→0 k4→1 | k3→1 `excess:0.3` |
| `r03-g24-plain` | solved | 3 / 6 | 2 | 91 | 61 (30, 29) | `100121` | k1→1 k2→0 k3→0 | k1→0 `missing:0.-3` |
| `r03-g24-thaw` | solved | 3 / 5 | 1 | 49 | 33 (21, 11) | `102122` | k1→1 k2→0 k3→2 | k1→0 `missing:-1.-2` |
| `r03-g24-wide` | solved | 5 / 40 | 1 | 79 | 53 (47, 5) | `112021` | k1→1 k2→1 k3→2 k5→2 k6→1 | k1→0 `missing:0.-6` |
| `r03-g24-tight` | solved | 1 / 1 | 2 | 37 | 25 (8, 15) | `110220` | k6→0 | k1→0 `missing:0.-2` |
| `r03-g24-cx-pinned` (data-only) | unsolvable | — / 1 | 0 | 19 | 13 (8, 5) | — | — | — |
| `r03-g24-cx-short` (data-only) | solved, `verify` false | 4 / 3 | 1 | 25 | 17 (10, 6) | `112021` | as fx-small | as fx-small |
| `r03-g24-cx-flag` (data-only) | solved, `contradictsFlag` | 2 / 3 | 1 | 13 | 9 (3, 5) | `100102` | k3→0 k4→1 | k3→1 `excess:0.3` |
| `r03-g24-worst` (data-only) | solved | 1 / 40 | 486 | 898 | 599 (0, 113) | `011111` | k1→0 | k1→1 `excess:0.-1` |

A certificate's entries are its dead ends plus its solutions. Every one is accepted by the checker with the stated
count. Data-only levels (fingerprints by the model): `r03-g24-cx-pinned` = the data of `r03-g24-tight` with k6 locked,
`certifiedImpossible` (`95faa7f6da886ae09f4c971c757fcde8ed9ccea118140fd41668040bbdb6a289`); `r03-g24-cx-short` = the
data of fx-small with budget 3 (`1fad8986f727e49b3c73c6221137ea8c4c235f78167d5e8d8825189954fd3749`);
`r03-g24-cx-flag` = the data of `r03-g24-locked` with `certifiedImpossible`
(`02cbfc863cbd40bdfcc60c63bd4a93b55c150a69f3037a17f74636f1a8f2e5b3`); `r03-g24-worst` = mould 1,1,1,1,1,1 (7 cells),
seed `1.0`, 7 ticks, start `111111` (`excess:0.-1`), no lock, target `1.0`, budget 40
(`2457ce1a0164c7f6027dcdf562694e2ee98499deb589b2b1cb06aaecdbcdbe6f`). The breadth-first walk (test oracle) discovers,
up to the target: fx-small 408, solo 114, locked 11, plain 114, thaw 115, wide 496, tight 12, cx-short 408, cx-flag 11,
worst 2 rules.

**Budget versus levels (arithmetic, checked by the model).** The search visits the root and, for every live prefix of
k decided free dials (k = 0 … F − 1), its 3 children, so work = 1 + 3 · Σ L_k with L_k the live prefixes of length k.
With F ≤ 6 the work is at most 1 + 3 + 9 + 27 + 81 + 243 + 729 = **1,093**, and the certificate at most 3^6 = 729
entries. The default budget 2,000 therefore decides every valid level. The largest work found is 898 (`r03-g24-worst`;
a scan of 272 single-seed levels over uniform moulds 1 … 4 with the seed as target; a seeded scan of 1,614 valid draws
found at most 820); the largest fixed-level work is 91 (`r03-g24-plain`), the largest mould's 79 (`r03-g24-wide`).

**Seeded small levels** `r03-g24-sf-01` … `-12` (seed 2402, R03-G24-01's test LCG `SnowflakeFoundryLCG`,
`SnowflakeFoundryTestFixtures.swift:205`; 600 draws; generation rule in the model's `gen.py`: bounds 1 … 3, 1 … 2
seeds, 1 … 5 ticks, each dial locked with chance 1/4, target the final ice of a drawn hidden rule with one cell toggled
with chance 1/3; quota 3 unsolvable (flagged, root live), 3 unique, 6 several; budget the witness edits + 0 … 2, or
1 … 6 when unsolvable). The tests hold the literals. Data: mould, seeds, ticks, start, locked dials, budget, target.

| Level | Data | Result |
|---|---|---|
| `r03-g24-sf-01` | mould 1,1,3,3,1,2 seeds 0.1 T3 start 110111 lock 2,5 b1 target 0.1 | solved 1 (k1→0); 54 sol; work 85; 57 entries |
| `r03-g24-sf-02` | mould 2,1,2,1,2,1 seeds 0.1 T3 start 011121 lock 2,5 b4 flagged target -1.-1 0.1 | unsolvable; work 4; 3 entries (2, 1) |
| `r03-g24-sf-03` | mould 1,2,1,2,3,1 seeds 1.-1 1.0 T3 start 021112 lock 0,4 b1 target 0.-1 1.-1 -1.0 0.0 1.0 -1.1 0.1 1.1 | solved 1 (k2→1); 18 sol; work 34; 23 entries |
| `r03-g24-sf-04` | mould 1,2,3,1,1,1 seeds 0.0 -1.1 T2 start 000102 lock 3,4 b3 target 0.0 -1.1 0.1 1.1 -1.2 0.2 -1.3 | solved 3 (k1→1 k2→1 k3→2); 6 sol; work 19; 13 entries |
| `r03-g24-sf-05` | mould 1,3,2,2,2,3 seeds 1.1 T2 start 120112 lock 0,2 b2 target 1.-1 0.0 1.0 -1.1 0.1 1.1 -1.2 0.2 1.2 | solved 1 (k2→1); 27 sol; work 43; 29 entries |
| `r03-g24-sf-06` | mould 3,3,1,2,1,1 seeds -2.1 1.1 T4 start 101012 lock 0,1 b2 target 0.-1 1.-1 3.-1 -1.0 -2.1 0.1 1.1 2.1 | solved 1 (k3→2); 18 sol; work 43; 29 entries |
| `r03-g24-sf-07` | mould 3,2,1,3,3,1 seeds 2.-1 -2.0 T1 start 121020 lock - b6 flagged target -2.-1 1.-1 2.-1 3.-1 -3.0 -2.0 -1.0 1.0 2.0 -3.1 -2.1 | unsolvable; work 4; 3 entries (2, 1) |
| `r03-g24-sf-08` | mould 2,1,3,3,3,3 seeds 2.-2 T4 start 110022 lock 0,5 b2 target -1.-2 0.-2 1.-2 2.-2 -1.-1 1.-1 -1.0 0.0 -1.1 -2.2 | solved 1 (k2→2); 5 sol; work 19; 13 entries |
| `r03-g24-sf-09` | mould 1,1,1,3,3,2 seeds 0.-2 -3.1 T3 start 010202 lock 2,4 b3 flagged target 0.-2 -2.-1 -3.1 | unsolvable; work 7; 5 entries (2, 3) |
| `r03-g24-sf-10` | mould 3,3,1,1,1,2 seeds 3.-2 T5 start 111010 lock - b3 target 1.-2 3.-2 1.-1 2.-1 -1.0 0.0 1.0 2.0 3.0 -1.1 0.1 1.1 2.1 | solved 2 (k4→2 k6→1); 1 sol; work 58; 39 entries |
| `r03-g24-sf-11` | mould 3,3,1,1,1,3 seeds 1.-2 3.-2 T5 start 200120 lock 2,5 b2 target 2.-3 3.-3 1.-2 2.-2 3.-2 0.-1 1.-1 2.-1 3.-1 0.0 1.0 2.0 | solved 2 (k1→0 k2→1); 1 sol; work 37; 25 entries |
| `r03-g24-sf-12` | mould 3,1,3,3,1,3 seeds 2.-3 1.-2 T5 start 020120 lock 1,2,3,5 b4 target 2.-3 3.-3 1.-2 2.-2 3.-2 1.-1 2.-1 0.0 1.0 -1.1 -3.2 -1.2 -3.3 | solved 2 (k1→1 k5→1); 1 sol; work 7; 5 entries |

**Refusals (fx-small unless named).** Refused before any work: budget 0 and 100,000,001 (`budget`); budget 0 with a
5-dial start (`budget`, checked first); starts with 5 dials, 7 dials, value 3, value −1 (`start("board")`);
`r03-g24-locked` starts `001202` (k1 changed) and `111202` (k2 changed) (`start("board")`). Accepted: the locked level
from `100202` (solved in 1 edit, k4→1), budget 1 (`undecided(work: 1)`), budget 100,000,000 (solved, work 25).

**Tampered certificates (fx-small, 17 entries; entry 0 the dead end `0` of constraint 0, entry 8 the full-vector dead
end `112020` of constraint 0, entry 9 the solution `112021`).** Entry 5 removed → `gap(entry: 5)`; solution 9
relabelled a dead end of constraint 0 → `notViolated(entry: 9)`; entry 0 relabelled a solution → `size("setting")`;
entry 0 relabelled constraint 1 → `notViolated(entry: 0)`; the last entry dropped → `incomplete`; no entry →
`incomplete`; entry 8 relabelled a solution → `notSolved(entry: 8)`; domain sizes `[3, 3, 3, 3, 3]` → `size`, before
any entry.

**Validator explored counts (asserted directly by replay test 15, plan §Deterministic fixture format; a first-run
difference is traced, never re-pinned to the Swift output; R03-G24-01 compared its 473 the same way):** rules within
the level budget, solved rules not expanded: fx-small 729, solo 665, locked 65, thaw 665, wide 729, sf-10 233,
sf-11 33, sf-12 9.

**Replay list on `r03-g24-locked`** (k1, k2 locked; budget 3; start `101202`, `missing:0.1`). Model digest
`b014f566e4dfbe6b9a68155316b2d72e718daf9516c33d4f8d09ebbdb306f106`, pinned only after two agreeing host runs; action
7 set to k3→2 gives `00b2a043a038366c901896ef233e826253d1da989d4d222de112cee777ca130b`; the empty list
`3b2e75fd4bfa05cee21323ff0d9cba603c508606b83adfacee6f8fe3e436991c`; the witness's own 3 actions
`425de14c24d861541505d4f0f1b7ebb4243f424dd53e6d92cd8177da76595807`.

| # | Action | Expected |
|---|---|---|
| 1 | undo t0 | nothingToUndo (cue none) |
| 2 | redo t0 | nothingToRedo (cue none) |
| 3 | set k7 0 t1 | unknownDial (cue shakeDial) |
| 4 | set k3 3 t1 | valueOutOfRange (cue shakeDial) |
| 5 | set k1 0 t1 | lockedDial (cue lockDial) |
| 6 | set k3 1 t1 | unchanged (cue none) |
| 7 | set k3 0 t1 | accepted, 1 edit, `100202` (`missing:2.-1`) |
| 8 | set k4 1 t1 | staleTick (cue none) |
| 9 | commit t2 | failedCommit `missing:2.-1`, 1 edit |
| 10 | set k4 1 t3 | accepted, 2 edits: the witness target `100102` (solved), not committed |
| 11 | set k3 1 t4 | accepted, 3 edits: the contrast rule `101102` (`excess:0.3`) |
| 12 | commit t5 | failedCommit `excess:0.3` (the contrast's reason) |
| 13 | set k5 1 t6 | budgetExhausted (cue flashBudget) |
| 14 | undo t7 | 2 edits, the target |
| 15 | redo t8 | 3 edits, the contrast rule |
| 16 | restart t9 | 0 edits, the start |
| 17 | set k6 0 t10 | accepted, 1 edit, `101200` (`missing:0.1`) |
| 18 | undo t11 | 0 edits, the start |
| 19 | undo t12 | 3 edits, the contrast rule (the restart undone) |
| 20 | undo t13 | 2 edits, the target |
| 21 | commit t14 | solved |
| 22 | set k3 1 t15 | levelEnded (cue none) |

## Replay, invalid actions, UI and limits

- **Replay strategy:** the solver is a pure function of level, start and budget. The replay digest is the shared chain
  of the play's fingerprints (level fingerprint, rule line, edits, outcome; not the tick), pinned on the host and both
  simulators under the RECORD rule, so it is equal across process launches. Every replay is at most 22 actions.
- **Invalid input:** refused with a typed error and nothing computed: `SnowflakeFoundrySolverError.budget` (outside
  1 … 100,000,000; first) and `.start("board")`, reason code `r3-g24.solver`. The certificate checker refuses with the
  shared `RefutationError` (`.size` for domain sizes that differ from the level's, before any entry; then `gap`,
  `overlap`, `incomplete`, `notViolated`, `notSolved`). Invalid play actions keep R03-G24-01's nine typed rejections
  and cues (`levelEnded`, `staleTick`, `unknownDial`, `valueOutOfRange`, `lockedDial`, `unchanged`,
  `budgetExhausted`, `nothingToUndo`, `nothingToRedo`; `SnowflakeFoundryPlay.swift:54 … 107`); the replay digest
  records the unchanged state after each one.
- **Impossible states:** a start that is not a board is refused before any work. The following cannot occur on valid
  input; each row gives its argument and the test that asserts it (names proposed):

| # | Cannot occur | Argument | Asserting test |
|---|---|---|---|
| 1 | a refusal of the shared search other than its budget (`domain`, `variables`, `keepLimit`), or a nil `CheapestDialSearch` outcome | sizes are 3, at most 6 ≤ 64 variables, keep limit 65,536 ≥ 0, the start vector read from a board has one value 0 … 2 per variable (`CheapestDialSearch.swift:108`, `:114`) | `sharedSearchNeverRefusesBeyondTheBudget` (every test level) |
| 2 | solutions that exist but cannot be reached (a `stranded` case) | any free dial takes any value in one edit, so every rule over the free dials is within `freeDials.count` edits | `everyRuleIsReachable` (a `PuzzleShortestPath` walk finds 3^free rules on every level) |
| 3 | a nil certificate | at most 729 entries < 65,536 (`certificateLimit`) | `certificatesAreAlwaysKept` (every level; the bound from public constants) |
| 4 | `undecided` at the default budget | work ≤ 1,093 < 2,000 | `defaultBudgetDecidesEveryLevel` (the bound from public constants; worst 898) |
| 5 | `trivial` from a level's own start | the loader refuses a solving start (`startSolved`, `SnowflakeFoundryLevel.swift:242 … 245`) | `levelStartsAreNeverTrivial` |
| 6 | a kept target that `physicalJudge` does not solve | `firstViolation` is exact on full vectors (`SnowflakeFoundryMould.swift:34 … 35`); if it failed the answer is `undecided`, never a wrong witness | `everyTargetIsSolvedPhysically` (19 solvable levels) |
| 7 | a contrast reason `solved` or `impossible` | `PuzzleContrast` takes only non-nil reasons and `physicalJudge` never says `impossible` (`:161 … 168`) | `contrastCommitGivesTheContrastReason` |
| 8 | a witness edit of a locked dial, or two edits of one dial | locked dials are not variables; one edit per changed variable | `witnessesEditFreeDialsOnceAndReplay` |
| 9 | `dialID` nil in `actions(for:in:)` | every edit names a dial 0 … 5 (`:250 … 253`) | `everyWitnessListsItsActionsAndVerifies` (n + 1 actions) |
| 10 | the no-violation branch of `violations` for a prefix longer than the free dials or a value outside 0 … 2 (`:472 … 473`) | the shared search builds only prefixes of at most F entries inside their domains | `certificateEntriesStayInsideTheDomains` |

- **UI behaviour:** none in this feature; nothing the solver returns is shown to a player here. The contrast reason is
  the machine text `SnowflakeFoundryJudgement.canonicalText` (`missing:<q>.<r>`, `excess:<q>.<r>`); its readable
  wording, localization and VoiceOver label belong to the hints of R03-G24-07. The tutorial's "solver witness at
  quarter speed" (round3.md line 25614) will replay `actions(for:in:)`. No shader, touch or accessibility surface
  exists here; system accessibility audits wait for the device campaign.
- **Code-only art acceptance (proposal for later gates):** this feature draws nothing. Actual screenshots captured
  from the GL renderer on the existing OpenGL ES → ANGLE → Metal path, never mockups, start with the game's visual
  gates (R03-G24-04 and R03-G24-05) as code-only procedural art (the archived "animated fractal dendrites grow into
  fragile crystalline spires; Beveled polyhedra, faceted signed-distance fields, instanced lattices and faux
  dispersion", round3.md line 25621). Proposed captures then: the fx-small start and its solver target, the
  cx-pinned level with its locked dial, and the witness replayed at quarter speed; the solver supplies the rules and
  edit lists only.
- **Limits:** default budget 2,000 (clarify Q13), maximum 100,000,000; at most 1,093 nodes and 729 certificate entries
  per level; at most 6 variables; every test class under 30 s locally (measured, not asserted).

## Counterexamples (real cases the solver must catch)

All three were found and checked by the independent model on 2026-12-26 (plain enumeration of every rule and a plain
breadth-first walk); the tests repeat them.

1. **Unsolvable, with a certificate a checker can trust.** `r03-g24-cx-twins` (R03-G24-01 fixture; mould 2,3,3,2,3,3,
   seeds `0.0` and `1.1`, 4 ticks, target `-1.0 0.0 1.1`, flagged): the cells `-1.0` and `0.-1` are ice together or
   not at all, so no rule grows the target. The solver must return `unsolvable(work: 25)` with a 17-entry certificate
   (8 dead ends of constraint 0, 9 of constraint 1) that the checker accepts with count 0, while a plain walk must
   visit all 729 rules to say the same. A tampered copy (entry 5 removed) is refused `gap(entry: 5)`.
2. **A budget boundary: the witness fits the search budget but not the level's edit budget.** `r03-g24-cx-short`
   (data-only; fx-small's data with budget 3; fingerprint `1fad8986…`). The solver must return `solved` with fx-small's
   4-edit witness (work 25; at search budget 24 `undecided(work: 24)`, at 25 `solved`); its play accepts 3 edits,
   refuses k6→1 with `budgetExhausted` and commits `failedCommit:missing:0.2`, so `verify` is false and R03-G24-03
   must give the level budget 4 (with budget 4 `verify` is true). A check that compared only the edit count with the
   search budget would ship an unwinnable level.
3. **An impossible state: a solving rule that changes a locked dial.** `r03-g24-cx-pinned` (data-only;
   `r03-g24-tight`'s data with k6 locked at 2, flagged; fingerprint `95faa7f6…`). The rules `110220` and `111220` grow
   the target physically (`physicalJudge` solved), and a lock-blind search over six dials finds them (work 37, the
   first one edit from the start: k6→0). With the lock k6 is not a variable: the solver must return
   `unsolvable(work: 19)` with a 13-entry certificate proving 0 over the 243 reachable rules, refuse `110220` as a
   start (`start("board")`), and the play refuses k6→0 with `lockedDial`. The flag is honest here; its opposite is
   `r03-g24-cx-flag` (locked's data flagged), which the solver must report `solved` in 2 edits with
   `contradictsFlag` true and `verify` false; a search that judged full vectors with `judge` instead of
   `physicalJudge` would find 0 solutions there.

## Rejection as a duplicate

The feature is rejected in any of these cases:

- `SnowflakeFoundryCore` already has a solver;
- it would add a second enumeration, certificate, cheapest-solution keeper, breadth-first loop, contrast loop,
  fingerprint chain or replay loop beside the shared pieces, or a private copy of `ProductSearch.run` or
  `CheapestDialSearch.run`;
- it would add a second judgement, growth, clipping test, move rule or judgement memo beside the mould's
  `firstViolation`, `violates`, `physicalJudge`, `moves` and `applied`;
- it would copy Moire Observatory's or Aurora Geode's solver or replay bodies instead of composing the shared steps.

None of these holds (checked 2026-12-26: `SnowflakeFoundryCore` holds the level, mould, play and puzzle only; no type
named `SnowflakeFoundrySolver`, `SnowflakeFoundrySolverError`, `SnowflakeFoundrySolverResult`,
`SnowflakeFoundryWitness`, `SnowflakeFoundryContrast` or `SnowflakeFoundryReplay` exists under `Packages/`, and no
`isBoard` exists in the module).

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- Run-checks (argument lists only, each through `python3 scripts/migration_ledger.py run-check --gate R03-G24-02
  --name <name> -- <argv>`; plan.md gives the final argv and the commits `baseline-head` and `vc-unchanged` start
  from):

| Check | Command (argv) | Expected |
|---|---|---|
| `baseline` | `git diff --exit-code --stat 42c42e4b7 -- Packages/ExperiencesRound03/SnowflakeFoundry` | before any edit: the module unchanged since its last commit |
| `baseline-head` | `git diff --exit-code --stat <clarify commit> HEAD -- Packages/ExperiencesRound03/SnowflakeFoundry Packages/VisualCore/Sources/VisualCoreSimulation` | inputs unchanged since clarify |
| `documented-decls-before` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/SnowflakeFoundry --baseline .build/r03g2402-sf-api.txt --update` | `public declarations: 107; undocumented: 0` |
| `build` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` | exit 0 |
| `host-core`, `host-core-r2`, `host-core-r3` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter SnowflakeFoundryCoreTests` | runs 1 and 2 print the RECORD digest and exit 0; pin only if both agree; run 3 passes with it |
| `probe` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter SnowflakeFoundrySolverProbeTests` | the eight `PROBE` lines of FR-R03G2402-010, each once |
| `pin-set` | `git grep --no-index -L 'pinnedReplayDigest: String = "RECORD"' -- Packages/ExperiencesRound03/SnowflakeFoundry/CoreTests/SnowflakeFoundryReplayTests.swift` | exit 0 and the file listed |
| `g2401-unchanged` | `git diff --exit-code --stat 42c42e4b7 --` the four R03-G24-01 sources and six test files, each as one path | byte-identical |
| `no-private-search` | `git grep --no-index -L -e 'head += 1' -e 'prefix.append(0)' -e 'ProductSearch.run' -e 'CheapestSolution(' -- Packages/ExperiencesRound03/SnowflakeFoundry/Core/SnowflakeFoundrySolver.swift Packages/ExperiencesRound03/SnowflakeFoundry/Core/SnowflakeFoundryReplay.swift` | exit 0 and both files listed |
| `no-judgement-memo` | `git grep --no-index -L BlockJudgementMemo -- Packages/ExperiencesRound03/SnowflakeFoundry/Core/SnowflakeFoundrySolver.swift` | exit 0, file listed |
| `documented-decls` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/SnowflakeFoundry --baseline .build/r03g2402-sf-api.txt --update` | `public declarations: 136; undocumented: 0` |
| `documented-api` | `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/SnowflakeFoundry` | exit 0 |
| `api` | `python3 scripts/check_public_api.py` | PASS; "public declarations: 6516" (6513 + R03-G16-05's 3 lines of `d03dc8474`), no baseline line added or removed by this gate; a later foreign commit that moves the count is named in the tick |
| `vc-unchanged` | `git diff --exit-code --stat <specify commit> --` the VisualCoreMath, VisualCoreParameters and VisualCoreSimulation sources and their three test targets | byte-identical |
| `type-check-scan` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no warning in a new file |
| `core-27`, `core-26` | `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing SnowflakeFoundryCoreTests --result-name r03-g24-02-core-27` (and `sim-26.5`, `r03-g24-02-core-26`) | pass with the pinned digest; a parallel pair |
| `reference-1` | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` | conditional (A1): only if a VisualCore file changes; exit 0; alone |
| `reference-2` | `python3 scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` | conditional (A1); exit 0; alone |
| `ci-mirror-a` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter` with group a's committed filter as one argument, read from `ci.yml` at run time (`:296`, 8 names) | within 540 s; a warning above 432 s |
| `docs` | `python3 scripts/validate_docs.py` | exit 0 |
| `script-tests-a`, `-b`, `-c` | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` (and `'__main__.[M-Z]*'`, `'tool_tests_*'`), each with run-check `--timeout 900` | exit 0 |
| `ci-read` | `gh run list --workflow ci.yml --branch main --limit 3` | after the pushes; a failure fixed before the next gate |
| `catalog` | `python3 scripts/build_catalog.py --check` | last |

- Every R03-G24-01 pin is unchanged and its files are byte-identical; the new suites pass on the host and both
  simulators. The gate is sealed and recorded; README.md and `docs/automatedtesting.md` are updated with the record.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/SnowflakeFoundry/Core/SnowflakeFoundrySolver.swift`: the search over the shared
  unit-cost `CheapestDialSearch.run`, the witness, contrast, results and errors, and `SnowflakeFoundryPuzzle.isBoard`
  in an additive extension, so R03-G24-01's files stay unedited.
- `Packages/ExperiencesRound03/SnowflakeFoundry/Core/SnowflakeFoundryReplay.swift`: the replay digest, witness actions,
  witness and certificate checkers, and the R03-F07 parts.
- `Packages/ExperiencesRound03/SnowflakeFoundry/CoreTests/SnowflakeFoundrySolverTests.swift`: the level table, budget
  boundaries, refusals, certificates and tampering, contrasts, counterexamples, validator agreement, the bound and the
  cannot-fire table (the data-only and seeded levels as literals).
- `Packages/ExperiencesRound03/SnowflakeFoundry/CoreTests/SnowflakeFoundryReplayTests.swift`: the 22-action list, its
  pinned digest with the non-failing RECORD helper, the variant, empty and witness digests, witness actions and
  verification.
- `Packages/ExperiencesRound03/SnowflakeFoundry/CoreTests/SnowflakeFoundrySolverProbeTests.swift`: the non-failing
  probe suite, sole owner of the eight `PROBE` lines (no separate worst suite: the worst search is 898 nodes).
- No edit to `Package.swift` (the targets exist), to `ci.yml` (clarify Q15), to any VisualCore file or to any
  R03-G24-01 file. `README.md` and `docs/automatedtesting.md` updated with the gate record.

## Assumptions

- Every decision of §Clarifications is an autonomous assumption under the owner's standing delegation (the safest
  well-supported option, recorded); three open points went to clarify (resolved, Q13 … Q15).
- Curriculum caps (the source's solver depth 14 … 50 moves per world, round3.md lines 25625 … 25634, against six dials
  and a level budget of at most 40) are R03-G24-03's rules, not solver limits; with six dials no witness exceeds 6
  edits.
- The model values are predictions; the tests that pin them are the only evidence. While a pin reads "RECORD", a
  non-failing helper prints its value and the test passes; a sealed gate never holds "RECORD" (`pin-set`).
- **Traceability to R03-G24-01** (pass; sealed and recorded by `e50cf3c2b`; module last changed in `42c42e4b7`):

| R03-G24-01 item | Used here as |
|---|---|
| contract §Constraint form (`SnowflakeFoundryMould.swift:27 … 36`, `firstViolation` `:233`, `violates` `:243`, `violations` `:469 … 487`) | the search's dead-end judge and the certificate checker's dead-end test |
| `domainSizes` `:208`, `rule(_:values:)` `:218`, `freeDials` (`SnowflakeFoundryLevel.swift:342`) | the variables, the full-vector rule, the start vector |
| `physicalJudge` `:165`, `judge` `:155` | the target re-judgement and contrast reason; `judge` only through the play's commit |
| `moves` `:174`, `applied` `:190`, `SnowflakeFoundryPuzzle` (`SnowflakeFoundryPuzzle.swift:17`, `isSolved` `:53`) | the witness replay, the contrast order, the breadth-first oracle, `PuzzleValidator` agreement |
| `dialID` `:250`, `SnowflakeFoundryAction` (`SnowflakeFoundryPlay.swift:30`) | the witness actions |
| `SnowflakeFoundryPlay.apply` `:207`, `fingerprint` `:191`, `ActionRejected` `:52` | the witness play, the replay digest and its 9 refusal reasons |
| `certifiedImpossible` (not checked at load, `SnowflakeFoundryLevel.swift:19`) | proven or contradicted by the search (`contradictsFlag`) |
| the ten fixed levels and 28 pins (`SnowflakeFoundryTestFixtures.swift`, the five pinned test files) | the model's reproduction and SC-R03G2402-008 |
| FR-R03G2401-010 (the puzzle contract for R03-G24-02 … 03, `SnowflakeFoundryPuzzle.swift:1 … 11`) | fulfilled: the solver certifies levels through it |

  It builds also on R03-G03-02, R03-G06-02, R03-G07-02, R03-G11-02, R03-G12-02, R03-G21-02, R03-F07 and R02-F23 (all
  pass). Its shape follows the prior two completions of this phase: R03-G23-02 (Aurora Geode) and R03-G22-02 (Moire
  Observatory), whose dial-solver form it copies through the shared steps.
- **Source provenance:** `docs/archive/planning/rounds/round3.md` lines 25598–26662 (the Snowflake Foundry design from
  line 25598, "Configure six symmetric branching rules to make a target ice form"; the state model at line 25605; the
  win predicate at 25607; the solver basis "exact discrete state BFS + convex clipping check on candidate action" at
  25609; the numeric risks at 25610; the storyboard beat at 25614; the visual signature at 25621; the R03-G24-02
  prompt at line 25753) and line 1091 (the cross-round notes); `docs/catalog/experience-catalog.json` (R03-G24);
  Auto-Creator.md §9.1, the R03-G24 card (line 1934).

## Open points for clarify

None. The three points of the specify draft were resolved in the clarify session (Q13 default budget 2,000,
Q14 `CheapestDialSearch` with `PuzzleShortestPath` as test oracle, Q15 group a with one `ci-mirror-a`).

