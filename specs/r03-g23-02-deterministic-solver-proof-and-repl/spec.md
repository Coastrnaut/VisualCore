# Feature Specification: R03-G23-02 — Aurora Geode: deterministic solver, proof and replay

**Feature Branch**: `r03-g23-02-deterministic-solver-proof-and-repl` (spec directory only; work on `main`)

**Created**: 2026-12-26

**Status**: Draft

**Ledger gate**: R03-G23-02 (migration ledger, game feature of experience R03-G23; depends on R03-G23-01) ·
FR-R03G2302-###, SC-R03G2302-###, T-R03G2302-###

**Input**: the archived R03-G23-02 `/speckit-specify` prompt (round3.md line 24688, heading 24684) with the canonical
overrides of the invocation. Feature contract: "Make solver produce machine-checkable win witness and rejection cases;
replay hash equal across process launches." Math foundation: "vertex planes n·x<=d; polytope clipping with
epsilon-scaled robust predicates". Solver basis: "exact discrete state BFS + convex clipping check on candidate
action". Product intent: "Tune internal light sources to project a matching aurora outside crystal."

Canonical overrides:

- **Packaging (ADR-0009).** Aurora Geode is experience R03-G23 (`r03-g23.aurora-geode`, premium) inside the one
  VisualCore app. This feature extends `AuroraGeodeCore` in `Packages/ExperiencesRound03` (R03-G23-01, pass; sealed and
  recorded by `0eb0a7d39`; the last commit under `AuroraGeode/` is `b6cd31861`) and adds no app target, bundle
  identifier, XcodeGen scheme or store listing. Entitlement is the shared premium purchase (UA-F08) through the shared
  purchase controller; nothing here unlocks or gates a level. Levels and their curriculum are R03-G23-03's work; this
  feature works on any valid level, including the ten fixed levels of R03-G23-01's tests
  (`AuroraGeodeTestFixtures.swift:56 … 128`).
- **Superseded parts of the source prompt.** The source's price, "no IAP", per-round device campaign and prior-round
  device prerequisites are superseded (ImplementationLock-100 replaces them). **Device-only items:** none (pure
  logic). **Owner-only items:** none. No install, launch or test on a physical device before ImplementationLock-100;
  any later device observation of this solver is tagged for after it.
- **Faster gates.** Started on 2026-12-26 after R03-G22-02's record; nothing here depends on an open task of another
  gate. Aurora Geode is in CI group c (`.github/workflows/ci.yml:311`, filter `:312`, its join comment `:304`). Unlike
  R03-G22-02, this feature **plans a group move** (§Lessons, CI group c), because group c's last local mirror already
  took 455.12 s (`R03-G22-02.ci-mirror-c`), above the 432 s warning line and 3.9 s below the 459 s move line.
- **Shared features used (all committed, read on 2026-12-26):**
  - R03-G03-02 (`ProductSearch`, `ProductRefutation`, `RefutationChecker`, `FingerprintChain` in
    VisualCoreSimulation; `ProductRefutation.swift:21`, `:80`, `:104`, `:166`, `:195`, `:211`;
    `FingerprintChain.swift:8`): the enumeration, its certificate and its checker, and the chain under the replay
    digest. `ProductSearch` accepts up to 64 variables (`maxVariables`, `:82`); an Aurora Geode level has at most 8
    (two per free source, at most 4 free sources).
  - R03-G12-02 (`PuzzleShortestPath.search`, `PuzzleShortestPath.swift:63`; `ShortestPathOutcome` `:27`;
    `ShortestPathError` `:11`): the shared breadth-first shortest move list over any `PuzzleRules`, lifted by Neon
    Mosaic Route and used by it and by Wavefront Weaver (`NeonMosaicRouteSolver.swift:219`,
    `WavefrontWeaverSolver.swift:209`).
  - R03-G07-02 (`PuzzleContrast.first`, `PuzzleContrast.swift:22`): the contrast search.
  - R03-G06-02 (`PuzzleReplay.digest` `PuzzleReplay.swift:24`, `replayed` `:49`): the replay digest of a play and the
    state a `PuzzleRules` reaches by a move list.
  - R03-F07 (`LevelWitness.swift:58`) and R02-F23 (`PuzzleValidator.certify`, `PuzzleValidator.swift:26`): the
    witness is shaped so R03-G23-03 can store it, and small unique levels are checked independently through
    `AuroraGeodePuzzle`.
  - R03-G18-02 (`WavefrontWeaverSolver.swift`, `WavefrontWeaverReplay.swift`; pass 2026-12-25) and R03-G12-02
    (`NeonMosaicRouteSolver.swift`): the two-step solver (enumeration with a certificate, then the shortest move list,
    with a `stranded` result, `WavefrontWeaverSolver.swift:143`), the replay, the checkers and the probe this feature
    mirrors. R03-G22-02 (Moire Observatory, recorded 2026-12-26) gives the RECORD, probe and run-check shapes.
  - R03-G23-01: the level (`AuroraGeodeLevel` `AuroraGeodeLevel.swift:165`, `AuroraGeodeSource` `:88`,
    `AuroraGeodeSetting` `:113`, `AuroraGeodeEdit` `:144`, `maxBudget` 40 `:179`, `certifiedImpossible` `:212`,
    `freeSources` `:334`, `startSetting` `:342`), the crystal (`AuroraGeodeCrystal`: `isInterior` `:153`, `judge`
    `:193`, `physicalJudge` `:202`, `moves` `:213`, `applied` `:236`, `constraintCount` 3 `:258`, `domainSizes` `:266`,
    `setting(_:values:)` `:282`, `firstViolation(_:prefix:)` `:296`, `violates(_:prefix:constraint:)` `:306`,
    `sourceID` `:313`, `source(_:id:)` `:321`, `readoutHash` `:335`, `judgementDigest` `:345`; all in
    `AuroraGeodeCrystal.swift`), the play (`AuroraGeodeAction`, `ActionRejected`, `AuroraGeodePlay`, `Outcome`,
    `fingerprint`, `apply`; `AuroraGeodePlay.swift:31`, `:56`, `:125`, `:127`, `:203`, `:219`) and the puzzle contract
    (`AuroraGeodePuzzle`, `State` = `AuroraGeodeSetting`, `Move` = `AuroraGeodeEdit`, `rulesID`
    "r03-g23-aurora-geode", `isSolved` = `physicalJudge` solved; `AuroraGeodePuzzle.swift:18`, `:26`, `:42`, `:50`,
    `:57`).
- **Reuse (owner ruling of 2026-12-03, CLAUDE.md rule 13).** Every piece above is used unchanged; **no VisualCore
  change is proposed** (clarify Q2). The two steps this game needs are both shared: the committed constraint form
  (`firstViolation`) is sound on prefixes and exact on full vectors (R03-G23-01 contract; `AuroraGeodeCrystal.swift:33
  … 41`, `:556 … 597`), so `ProductSearch.run` counts every solving setting with a certificate; and
  `PuzzleShortestPath.search` over the public `AuroraGeodePuzzle` gives the fewest edits from the start, because
  `AuroraGeodePuzzle.moves` and `apply` are exactly the play's edits (`AuroraGeodePuzzle.swift:1 … 13`).
- **The archived basis, mapped onto the committed kernel (and where they disagree).** The committed kernel is not the
  archived math, and this feature records the actual API rather than the prompt's words:
  - **No polytope clipping and no epsilon exists.** The archived "vertex planes n·x<=d; polytope clipping with
    epsilon-scaled robust predicates" (round3.md line 24540) became, in R03-G23-01, a 2D lattice crystal of 4 … 8
    integer half-planes a·x + b·y ≤ d (the four sides and up to four bevels; `AuroraGeodeCrystal.swift:425 … 446`),
    judged exactly with the shared `HalfSpace` (integer slack, ties at a corner kept); there is no epsilon and no
    floating point anywhere in the truth.
  - **"Exact discrete state BFS"** is exactly the shared `PuzzleShortestPath.search` over the settings: a state is a
    setting (one point and one aim per source), a move a turn or a one-point compass step of a free source.
  - **"Convex clipping check on candidate action"** is the committed step rule: a step is a candidate only when its
    target point is strictly inside every present facet (`HalfSpace.isStrictlyInside`, `stepTarget`,
    `AuroraGeodeCrystal.swift:523 … 537`, the test at `:532`) and no other source holds it. Adding a second clipping
    or intersection test would be a second move rule beside `moves` and `applied` (§Rejection as a duplicate).
  - **No tick-held predicate.** The archived win predicate "held for 5 fixed ticks" (round3.md line 24542) has no
    counterpart: the committed judgement is a pure function of the setting (`judge`, `:193`), so a solved setting
    stays solved and the replay needs no snapshot.
- **Why the moves are a graph, not independent dials.** Unlike Moire Observatory (one edit sets one dial to any
  value), an Aurora Geode edit either turns a free source (its point stays) or steps it one compass point (its aim
  stays), and a step is refused onto a point another source holds (`moves`, `:213 … 228`; `stepTarget`, `:533 …
  535`). The fewest edits therefore depend on the order of the steps and on the other sources in the way, and a
  setting may be unreachable altogether (counterexamples 1 and 2). The fewest edits are a breadth-first move count;
  the committed unit-cost `CheapestDialSearch.run` that R03-G22-02 used would count changed values instead
  (counterexample 2).

## Lessons applied up front

Taken from R03-G22-02 (Moire Observatory), R03-G18-02 (Wavefront Weaver) and R03-G23-01's own record:

- **Predict from the committed code, not from a plan.** The model (§Model predictions) transcribes the committed
  `violations` (`AuroraGeodeCrystal.swift:556 … 597`: constraint 0 among decided sources, constraint 2 for a decided
  source's stray band, constraint 1 only on a full prefix), the facets, the first exits, the moves, `applied`, the
  readout text, the judgement digest and the play. Before predicting anything it reproduces all **27** pinned values
  of `AuroraGeodeCoreTests`, read from the committed test files: the ten level fingerprints
  (`AuroraGeodeLevelTests.swift:32 … 43`), both readout hashes (`AuroraGeodeCrystalTests.swift:43`, `:47`), the nine
  judgement digests (`:51 … 70`), the 90-action play-script chain (`AuroraGeodePlayTests.swift:46 … 47`; 50
  refusals, all 11 reasons), the validator's explored count 2,764 (`AuroraGeodePuzzleTests.swift:50`) and the four
  `ProductSearch` pins (`AuroraGeodeCounterexampleTests.swift:51 … 54`, for example "work 793 dead 0:64,1:568,2:78
  entries 712" on fx-small).
- **A reason that cannot fire is recorded with its argument and asserted.** §Impossible states holds the table: each
  row names the reason, why it cannot fire on valid input and the test that will assert it.
- **The RECORD helper is non-failing.** R03-G23-01's `checkPin` records an Issue for a "RECORD" pin
  (`AuroraGeodeTestFixtures.swift:36 … 44`, `Issue.record` at `:40`), so it cannot serve a first run that must exit 0.
  The new replay tests get their own helper that, while the pin reads "RECORD", prints `PROBE replay-digest <hex>`
  and passes; the value is written in only after two agreeing exit-0 host runs, then compared on every run. The pin
  is checked by `pin-set`: `git grep --no-index -L 'pinnedReplayDigest: String = "RECORD"' --
  <AuroraGeodeReplayTests.swift>`, which lists the file and exits 0 exactly when no RECORD is left. Not `grep -L`:
  the run-check resolves `/usr/bin/grep` (BSD grep 2.6.0), whose exit status is inverted for this use (R03-G21-02).
- **The probe prints every promised field.** The `probe` run prints `PROBE replay-digest <hex>`,
  `PROBE replay-digest-action7-a3 <hex>`, `PROBE replay-digest-empty <hex>`, `PROBE fx-small-ms <n>`,
  `PROBE worst-ms <n>`, `PROBE worst-work <n>`, `PROBE wide-ms <n>` and `PROBE wide-work <n>` (FR-R03G2302-010): six
  from a separate non-failing probe suite, `worst-ms` and `worst-work` from the worst suite (amendment P1; analyze
  amendment N3); the record checks each line is present.
- **Run-check argv are argument lists only.** No `bash -c`, no `python3 -c`, no pipes (§Exit gates). Absence checks
  use `git grep --no-index -L`.
- **No VisualCore change, so no lift window.** The VisualCore modules this solver uses stay byte-identical
  (`vc-unchanged`) and the API baseline gains no line (`api`; "public declarations: 6513" since R03-G17-04's
  `MeshOutline.hueGlyph` lift `c5bd6e3c7`, analyze A2; the specify step read 6512). Rule 13 asks no
  reference regression for a feature without a VisualCore change; the two chunks `reference-1` and `reference-2` still
  run as the round-three solver-gate standard. The new files go into `AuroraGeode/Core` and `AuroraGeode/CoreTests`
  (existing target paths; `Package.swift` unchanged), and no R03-G23-01 file is edited (`isBoard` lives in an
  extension in the new solver file; `g2301-unchanged`).
- **The contract is compiled before the agents draft.** The plan compiled the two Core files of
  `contracts/solver.md` in a scratch package against the committed `AuroraGeodeCore` (research §1), and T-002, the
  first implement step after the baselines, compiles them again with the test-side fixture API before any agent
  drafts (R03-G22-02 found two signature slips only at implement; analyze A13).
- **Documented declarations, exact counts.** `check_public_api.py`'s own scan of
  `Packages/ExperiencesRound03/AuroraGeode` reports 110 public declarations and 0 undocumented today (read on
  2026-12-26 with the script's `scan`, writing nothing). The proposed public surface (clarify Q9) has 32
  declarations; `public var reasonCode: String` and `public static let maxBudget: Int` already exist as baseline lines
  and collapse, so 30 distinct lines are added and `documented-decls` expects **140** and 0 undocumented (the model's
  `api.py`, which re-implements the script's normalization). Every internal declaration carries `///` with its cost
  too.
- **No wall-clock assertion.** Times are printed as probes and measured locally; CI runners are slower.
- **Tests are short; the worst level has its own test.** Every search of the tests but one is small: the largest
  small-level work is 3,413 (`r03-g23-cx-detour`). The extreme level `r03-g23-worst` (425,745 enumeration nodes) runs
  once, alone, in its own suite. Its default-budget search was timed at plan in a scratch host debug build (amendment P1
  of 2026-12-26): 114.8 s, far above the 25 s line of clarify Q3, so the fallback applies: the test runs at budget
  10,000 only (`undecided(work: 10000)`; 4.7 s in the same scratch build under load, about 1.7 s scaled to the last
  mirror's load; 100,000 was measured at 29.6 s and rejected) and the 425,745 row is bounded by arithmetic from the
  model. `r03-g23-wide` runs only at a test budget of 10,000 (`undecided`); its full enumeration (397,550,497 nodes) is
  bounded by arithmetic, never run. No long or soak run exists, and every test class runs in under 30 s locally
  (measured as a probe, not asserted).
- **CI group c.** `AuroraGeode` is in the `round03-host-tests` group c filter (`ci.yml:312`, job limit 45 minutes,
  `:286`). The local mirror of group c last took **455.12 s** of its 540 s limit (`R03-G22-02.ci-mirror-c`, 13 games),
  above the 432 s (80 %) warning line and 3.9 s below the 459 s (85 %) move line; in its log the Aurora Geode bundle
  took 14.00 s (70 tests, 5 suites), Snowflake Foundry 10.92 s and Geode Locksmith 1.89 s. The other groups: group a
  last took **244.41 s** (`R03-G09-10.ci-local-a`, 2026-12-22, the same four-game filter `:292`; amendment P4; the
  spec first cited 211.56 s of `R03-G08-03.ci-mirror-a`, 2026-12-11) and group d **396.27 s**
  (`R03-G16-04.ci-mirror-d`, 2026-12-26, filter `:324`). This feature adds a solver suite whose worst test alone may
  take seconds, so it **plans the group move now** (FR-R03G2302-014): the three round-three games of group c whose -02 …
  -03 gates are still ahead, `AuroraGeode`, `SnowflakeFoundry` and `GeodeLocksmith` (about 26.8 s of bundles in the last
  mirror), move from group c to group a, the group with room (clarify Q1; a new group e rejected). Order:
  `ci-mirror-a-before` (group a's committed filter, re-measured, as its last measurement is 4 days old and taken
  under another check name), then one `ci.yml` edit in one commit with a dated comment naming the seconds (two filter
  lines, `:292` and `:312`, which `git` shows as two hunks; amendment P5; one writer of `ci.yml`), then `ci-mirror-c`
  and `ci-mirror-a`, both within 540 s, a warning above 432 s. The move and both mirrors wait for R03-G17-04's own
  `PhotonOrchard` move and mirrors (its T-024 … T-025; its A7 holds since its scene install, `c1b2ce99d`), so the
  estimates are research S14's after that move: group c about 340 … 390 s, group a about 330 … 350 s (analyze A1).

## Product meaning

For any level, the solver answers whether the free light sources can be turned and walked so that every facet shows
exactly its target aurora: every target band received, no band received where the target lacks it. If they can, it
returns:

- the setting a player reaches with the fewest edits (turns and steps), and the edits themselves;
- how many settings light the target aurora, and whether that setting is unique.

It also returns two things a checker can verify without trusting the solver. The first is a proof of the solution
count, including that no other setting lights the target. The second is one tempting wrong edit from the solution that
the crystal rejects, with its reason: a target band goes dark or a band strays. A level whose solving settings all lie
where the sources cannot walk is reported as **stranded**, not as solved or impossible. Replaying any list of actions
gives a hash that is the same in every process and on every platform.

## Clarifications

### Session 2026-12-26 (specify; decisions recorded autonomously)

- Q1: What are the search variables and their values? → A: `AuroraGeodeCrystal.domainSizes(level)` (`:266`): per
  free source in ascending order, its aim (8 values) then its point index (n values, n the interior count, 7 … 81;
  points row-major by y, then x). A level has 1 … 4 free sources, so 2 … 8 variables. A full vector becomes a setting
  through `AuroraGeodeCrystal.setting(level, values:)` (`:282`), locked sources at their stored values; two sources
  may share a point there, which constraint 0 refutes.
- Q2: What are the constraints, and how does a branch end? → A: The crystal's own numbering (R03-G23-01 contract): 0
  two decided sources share a point, 1 a target band is dark, 2 a band strays (`constraintCount` 3). The committed
  form, called on every node including the root, decides the locked sources at the root and a free source once both
  its values are in the prefix; a proper prefix violates constraint 0 (two decided sources share a point) or 2 (a
  decided source sends a band to a facet whose target lacks it), never 1 (`:571 … 587`); a full prefix is 0 for a
  collision, else 1 or 2 exactly for `dark` or `stray`, nil exactly when `physicalJudge` is `solved` (`:588 … 595`).
  So a dead end never cuts a solution (a stray band stays stray whatever the other sources do), and the judgement is
  the physical one (`certifiedImpossible` plays no part), so the search proves or disproves the flag.
- Q3: Which cost does the witness minimise, and how is it found? → A: The **edit count**: the number of play edits
  (turns and steps) from the start. It is found by `PuzzleShortestPath.search(AuroraGeodePuzzle(level:), from: start,
  budget: rest, isGoal: puzzle.isSolved)`, whose moves are the lexicographically first shortest list (by index in each
  setting's `moves` list) and whose target is the first solving setting discovered. `AuroraGeodePuzzle.isSolved` is
  `physicalJudge == solved` (`AuroraGeodePuzzle.swift:57 … 60`), not the play's commit, so a flagged level is still
  searched. Neither the changed-value count nor a sum of compass distances is the edit count (counterexample 2).
- Q4: In which order do the two steps run, and how is the budget shared? → A: As Wavefront Weaver
  (`WavefrontWeaverSolver.swift:28 … 48`): the enumeration (`ProductSearch.run` over the constraint form) gets the
  whole budget; if it finishes with at least one solution, the breadth-first step gets the rest (`budget −
  searchWork`); a rest of 0 gives `undecided(work: searchWork)` without calling it. Work is the enumeration's nodes
  (the root and every single assignment) plus the settings the breadth-first step discovered (the start included).
- Q5: What is the proof? → A: The shared `ProductRefutation` over the variable domains. The checker's judgements come
  from the crystal's public rules only: "does this prefix violate constraint c" is `violates(level, prefix:,
  constraint: c)` (`:306`); "is this full vector a solution" is `setting(level, values:)` existing and
  `firstViolation` nil (no collision and `physicalJudge` solved). The domain sizes must equal `domainSizes(level)`,
  checked before any entry. The certificate is kept up to 65,536 entries (`certificateLimit`); above that it is nil
  (`r03-g23-worst`).
- Q6: Which wrong edit is the rejection case? → A: `PuzzleContrast.first(AuroraGeodePuzzle(level:), from: target,
  reason:)` with the reason the physical judgement of the edited setting when it is not `solved`: the first move of the
  puzzle's fixed order (free sources ascending, turns to aims 0 … 7 with the current aim skipped, then steps 0 … 7)
  whose setting is not solved, with that judgement (`dark:<facet>.<band>` or `stray:<facet>.<band>`). A neighbouring
  setting may solve too (another source can cover the turned source's bands), so the first listed move is not always
  the contrast; on all 21 solved model levels it is (a turn of the first free source), and it is nil only when every
  move from the target still solves (none of the model levels). Its judgements are not counted as work.
- Q7: What are the results? → A: An unfinished enumeration gives `undecided(work:)`; no solving setting gives
  `unsolvable(work:certificate:)`; then the breadth-first step: `found` with no moves → `trivial(witness)` (the start
  solves; only from a start other than the level's, which never solves), `found` → `solved(witness)`, `exhausted` →
  `stranded(solutionCount:reachable:work:certificate:)` (`reachable` the settings discovered, the start included),
  `unfinished` → `undecided(work: searchWork + explored)`. The target is judged again by `physicalJudge`; should it not
  solve, the solver answers `undecided` with the work spent rather than a witness it cannot back (impossible-state row
  3).
- Q8: Which start settings does the solver accept? → A: Exactly the boards of the level, by a new public
  `AuroraGeodePuzzle.isBoard(_:)` (proposal; in an extension in the new solver file, so R03-G23-01's files are not
  edited): exactly one source per level source, every aim 0 … 7, every point interior (`isInterior`, `:153`) and the
  points pairwise distinct, and every locked source at its stored point and aim. `AuroraGeodeSetting` itself is
  unchecked (`AuroraGeodeLevel.swift:118`) and the crystal tolerates malformed settings without trapping
  (`AuroraGeodeCrystal.swift:23 … 27`), so the solver checks the board first. The budget is checked first
  (`.budget(n)`), then the board (`.start("board")`), both before any work. Verification always starts from the
  level's start setting; a solve from another start serves queries only, such as hints.
- Q9: What are the public names and errors? → A: Mirroring R03-G18-02 with R03-G23-01's `AuroraGeode` prefix (the full
  prefix, since Geode Locksmith, R03-G25, shares the word "Geode"; every name grepped across `Packages/` on 2026-12-26
  with no match):
  - `AuroraGeodeSolver.solve(_:start:budget:) throws(AuroraGeodeSolverError) -> AuroraGeodeSolverResult`, with
    `defaultBudget` 1,000,000, `maxBudget` 100,000,000 and `certificateLimit` 65,536;
  - `AuroraGeodeSolverError.budget(Int)` and `.start(String)`, reason code `r3-g23.solver`, budget checked first;
  - `AuroraGeodeSolverResult`: `solved(AuroraGeodeWitness)`, `trivial(AuroraGeodeWitness)`,
    `stranded(solutionCount:reachable:work:certificate:)`, `unsolvable(work:certificate:)`, `undecided(work:)`;
  - `AuroraGeodeWitness` (`target`, `moves`, `solutionCount`, `searchWork`, `states`, `contrast`, `certificate`,
    `contradictsFlag`, plus the computed `moveCount`, `isUnique` and `work`) and `AuroraGeodeContrast(move:reason:)`
    (reason an `AuroraGeodeJudgement`), with `contrast` nil when there is none;
  - `AuroraGeodeReplay`: `digest(_:actions:)`, `actions(for:in:)`, `verify(_:witness:)`, `verifyCertificate(_:_:)`
    and `pipelineParts(_:)`;
  - `AuroraGeodePuzzle.isBoard(_:)`.
- Q10: How are witness edits played, given the edit budget and the impossibility flag? → A:
  `AuroraGeodeReplay.actions(for:in:)` turns edit i (0-based) into `.turn(source: id, aim: d, tick: i + 1)` or
  `.step(source: id, direction: d, tick: i + 1)` with `id` from `AuroraGeodeCrystal.sourceID` (`s<k>`, `:313`), then
  `.commit(tick: n + 1)`. The play ends `solved` exactly when n ≤ the level budget and the level is not
  `certifiedImpossible`; past the budget the play refuses edit n + 1 with `budgetExhausted`
  (`AuroraGeodePlay.swift:336 … 341`), and a `certifiedImpossible` level ends its commit `impossible` (`:325 … 332`).
  `verify` returns false in both cases, while the puzzle check (`PuzzleReplay.replayed` reaching the target,
  `physicalJudge` solved) still runs. `contradictsFlag` is the level's `certifiedImpossible` on a solved or trivial
  result.
- Q11: How is the replay digest formed, which actions are pinned, and what does the probe print? → A:
  `PuzzleReplay.digest(from: AuroraGeodePlay(level:), actions:, apply:, fingerprint:)`, each action applied with its
  result ignored and the play's `fingerprint` (`AuroraGeodePlay.swift:203 … 213`: `CanonicalJSON.fingerprint` of the
  level fingerprint, the setting line, the edits and the outcome text; never the tick or the undo and redo lists)
  hashed before the first action and after each one. The pinned list is the 24 actions of §Model predictions on
  `r03-g23-locked`, which show all 11 refusal reasons (the level locks s0, so `lockedSource` is shown on it). The
  non-failing probe prints the fields of §Lessons; the pins follow the RECORD rule.
- Q12: Which budgets do the tests use for the large levels? → A: The default budget 1,000,000 is asserted cheaply: its
  value, the two-free-source bound 840,465 computed from public constants (§Budget versus levels), and fx-small solved
  without a budget equal to fx-small solved with 1,000,000 (work 2,366). `r03-g23-worst` (data-only; 425,745 nodes,
  `unsolvable`, certificate nil) runs once in its own test at the default budget (fallback: clarify Q3).
  `r03-g23-wide` (4 free sources, 73 interior points; by arithmetic 8^4 · 73 · 72 · 71 · 70 =
  106,997,022,720 boards) runs at budget 10,000 only
  (`undecided(work: 10000)`); its enumeration of 397,550,497 nodes exceeds even `maxBudget`, so no accepted budget
  decides it (arithmetic, §Budget versus levels).
- Q13: Is anything packed or memoized beyond the shared steps? → A: No memo: each enumeration node costs one call of
  the committed `firstViolation`, and a judgement memo (`BlockJudgementMemo`) would be a second judgement path beside
  the committed constraint form. The breadth-first states are `AuroraGeodeSetting` values of the public puzzle, not a
  packed adapter (clarify Q2): a valid level with at most two free sources has at most 414,720 boards, and
  the default budget caps any search at 1,000,000 discovered settings.
- Q14: Which categories of the prompt do not apply? → A: Camera and gesture timing, geometry, shading, persistence,
  the level catalog, renderer fallback paths and D3 resource caps belong to R03-G23-03 … 10 and the device campaign;
  this feature is pure CPU logic with no stored state. Its only resource bounds are the work budget and the
  certificate limit. The archived numeric risks ("zero-area faces, z-order transparencies, unmanifold mesh", round3.md
  line 24545) do not reach the truth: the crystal is a set of integer half-planes whose sides have positive length
  (load rule `cuts`), there is no mesh and no floating point.

### Session 2026-12-26 (clarify)

- Q: Where do the three games leaving group c go? → A: To group a, in this gate's commit that adds the solver
  suites, one `ci.yml` hunk with a dated comment (FR-R03G2302-014). Group a measured 211.56 s; the three games took
  about 26.8 s of group c's 455.12 s; R03-G17-04 also moves Photon Orchard to group a, and whichever of the two gates
  edits `ci.yml` second re-reads the committed filters and runs `ci-mirror-a` with both moves in place (one writer of
  `ci.yml` at a time). Group a above 432 s records a warning; past 459 s its heaviest game moves to group d if
  `ci-mirror-d` stays under 432 s, else to a new group e (R03-G17-04's rule). Rejected: a new group e now (one more
  runner per CI run while group a has room, against the runner-capacity cancellations of 2026-12-22); Aurora Geode
  alone (group c would stay near 441 s, above the warning line).
- Q: Is the breadth-first state the public setting or a packed code? → A: The public `AuroraGeodePuzzle` directly
  (no adapter, no third game-local packing type, rule 13). The breadth-first step runs only after the enumeration
  found a solution, so its largest set is a solvable level's reachable boards, at most 414,720 at two free sources
  (model `run_all.txt`, the two-free-source bound), about 83 MB at about 0.2 KB per setting; the worst level is
  decided unsolvable by the enumeration and never reaches the breadth-first step. Rejected: a packed `UInt64` adapter
  as Wavefront Weaver's (a copy of a packing idea for about 70 MB saved in a test that runs seconds).
- Q: How does the worst level run in the tests? → A: Once, alone, in `AuroraGeodeSolverWorstTests` at the default
  budget (`unsolvable`, work 425,745, certificate nil), its time printed. Fallback, fixed now: if the plan's host
  debug measurement shows that test above 25 s, it runs at budget 100,000 only (`undecided(work: 100000)`) and the
  425,745 row is bounded by arithmetic from the model, recorded as a dated amendment. Rejected: a smaller extreme
  level (it would no longer attain the two-free-source bound the default budget is chosen against).

### Amendments 2026-12-26 (plan)

Factual amendments found by the plan step (plan.md, research.md §Measurements); the clarification records above are
not rewritten.

- P1 (clarify Q3 fallback applies): in a scratch host debug build of the committed `AuroraGeodeCore` and the plan's
  solver draft, the default-budget search of `r03-g23-worst` took 114.8 s (`unsolvable`, work 425,745, certificate nil;
  70.5 s of user CPU) and 155.9 s in a second, more loaded run, far above 25 s. The worst-level test therefore runs at
  budget 10,000 only (`undecided(work: 10000)`; 4,726 ms alone in the same loaded build, about 1.7 s scaled to the last
  group-c mirror's load), and its 425,745 row and nil certificate (419,904 entries) are bounded by arithmetic from the
  model. The worst suite prints `worst-work 10000`. Plan decision of 2026-12-26: fallback budget 10,000 instead of
  100,000; reason: 29.6 s at 100,000 under load (35.3 s beside other suites), at the 30 s class line, and CI runners are
  about 3x slower.
- P2 (tampered witness): the reordered list that fails the puzzle replay is s0 turn 3, s0 step 5, s0 step 7, s1 step
  4; the order with s1's step first reaches the target and verifies (scratch trial).
- P3 (count): the 24 small levels have 17 solved results, not 21 (fixed 6, data-only 2, seeded 9); the contrast is
  the first listed move on all 17 (model). Clarify Q6's "21" reads 17.
- P4 (group a): the latest group-a mirror is `R03-G09-10.ci-local-a`, 244.41 s on 2026-12-22, same filter; the clarify
  answer's 211.56 s (`R03-G08-03.ci-mirror-a`) reads 244.41 s.
- P5 (one edit, two hunks): the group a and group c filters are 20 lines apart (`ci.yml:292`, `:312`), so the move is
  one edit in one commit that `git` shows as two hunks; `ci-move` reads the commit with `git log -1 --stat`.

### Amendments 2026-12-26 (analyze)

Readings fixed by the analyze step (tasks.md §Analyze amendments); the clarification records above are not rewritten.

- N1 (clarify answer 1): "in this gate's commit that adds the solver suites" reads "in its own commit right after the
  solver commit" (research S14, T-R03G2302-026), so `ci-move` shows `ci.yml` alone.
- N2 (clarify Q12): `r03-g23-worst` "runs once in its own test at the default budget" reads "at budget 10,000"
  (amendment P1); its default-budget row is arithmetic.
- N3 (FR-R03G2302-010, §Lessons): the eight lines come from the `probe` run: six from the non-failing probe suite,
  `worst-ms` and `worst-work` from the worst suite, whose one search is asserted (`undecided(work: 10000)`).

### Amendments 2026-12-26 (converge)

- C1 (FR-R03G2302-006, §Impossible states row 11): the row named "a `stranded` result whose reachable count reaches
  the rest of the budget" as impossible, but cx-boxed at budget 89 is `stranded` with reachable 8 equal to the rest 8
  (`AuroraGeodeSolverTests.swift:967 … 974`, reconcile amendment R6). The impossible state is a `stranded` result
  from a budget stop; reachable ≤ the rest holds and is what the test asserts.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every solvable level has a shortest, checkable witness (Priority: P1)

The engineer asks the solver for a level's witness. Within a work budget, the solver counts the solving settings, then
walks the settings breadth-first from the start and returns the nearest solving setting, the edit list of minimal
length that reaches it, and the solution count. A checker replays the edits through the play, commits, and confirms
`solved` without using the solver.

**Why this priority**: the curriculum (R03-G23-03) and the hints (R03-G23-07) need a proven solution for every level.

**Independent Test**: on the 24 small test levels (every R03-G23-01 fixed level but `r03-g23-wide`, the three
data-only counterexamples and the 12 seeded levels), every witness within the level budget replays to `solved`, its
edit count equals an independent breadth-first distance and its solution count a plain enumeration of every setting
judged with the public judgement.

**Acceptance Scenarios**:

1. **Given** `r03-g23-fx-small` (5,760 settings, budget 6, start `3.3/2,3.1/5` `dark:4.1`), **When** the solver runs,
   **Then** the result is `solved` with target `3.1/3,2.1/5`, the edits s0 turn 3, s0 step 5, s1 step 4, s0 step 7,
   2 solutions, work 793 + 1,573 = 2,366, and the edits, played and committed, end in `solved`.
2. **Given** `r03-g23-locked` (s0 locked; 144 settings), **When** the solver runs, **Then** it returns `solved` with
   2 edits (s1 turn 2, s1 step 3; target `5.1/5,3.4/2`), 1 solution, work 161 + 36 = 197, the locked source untouched.
3. **Given** a level with no solving setting (`r03-g23-cx-opposite`, `r03-g23-cx-spill`, `r03-g23-cx-collide`),
   **Then** the solver returns `unsolvable` with the work spent (89, 89, 1,937) and a certificate, never a wrong
   witness.

### User Story 2 - The search is bounded, sound and fails closed (Priority: P1)

The search never runs unbounded. Its work budget is counted in enumeration nodes plus discovered settings. A prefix
whose decided sources already collide or send a stray band ends its branch; every full setting that is visited is
judged exactly. A search that would exceed the budget returns `undecided` with the work spent; it is never reported as
solvable, stranded or unsolvable on partial evidence.

**Why this priority**: an unbounded or unsound search could ship an unsolvable level, hide a solution or hang the tests.

**Independent Test**: budget cases on the fixed levels; refusals of invalid input; the two-free-source bound.

**Acceptance Scenarios**:

1. **Given** `r03-g23-fx-small`, **When** it is solved with budgets 1, 792, 793, 2,365 and 2,366, **Then** the results
   are `undecided(work: 1)`, `undecided(work: 792)` (the enumeration unfinished), `undecided(work: 793)` (the
   enumeration finished, no budget left for the walk), `undecided(work: 2365)` (the walk unfinished) and `solved`
   with work 2,366.
2. **Given** `r03-g23-cx-collide` with budgets 1,936 and 1,937, **Then** `undecided(work: 1936)` and `unsolvable`
   (work 1,937); `r03-g23-tight` is `undecided` at 83 and `solved` at 84; `r03-g23-cx-boxed` is `undecided` at 88 and
   `stranded` at 89.
3. **Given** budget 0, budget 100,000,001 or a start that is not a board, **When** the solver is called, **Then** it
   throws `AuroraGeodeSolverError` with reason code `r3-g23.solver` before any work (budget checked first).
4. **Given** any valid level with at most two free sources, **Then** its work is at most 840,465 (§Budget versus
   levels), below the default budget 1,000,000; `r03-g23-worst` attains the enumeration half of that bound exactly
   (425,745 nodes, `unsolvable`; by arithmetic and the model in the tests, which run it at budget 10,000 only,
   `undecided(work: 10000)`, amendment P1).
5. **Given** `r03-g23-wide` and budget 10,000, **Then** `undecided(work: 10000)`; no accepted budget decides it (its
   enumeration needs 397,550,497 nodes, above `maxBudget`), which R03-G23-03 must respect when it sizes levels.

### User Story 3 - Uniqueness, impossibility and strandedness are proven, not asserted (Priority: P1)

Every finished enumeration carries a refutation certificate in its result (when it holds at most 65,536 entries). The
shared checker re-verifies it from the level alone and confirms the solution count: 1 for a unique level, 0 for an
unsolvable one, the count for a stranded one; and the breadth-first walk's exhausted reachable set shows that none of
those solutions is reachable.

**Why this priority**: a claimed unique or impossible level that is not is a defect a player can meet; a stranded level
reported as impossible discards a placement that exists.

**Independent Test**: the checker accepts every certificate of the test levels and refuses tampered ones.

**Acceptance Scenarios**:

1. **Given** `r03-g23-cx-opposite`, `r03-g23-cx-spill` and `r03-g23-cx-collide` (all `certifiedImpossible`), **When**
   they are solved, **Then** each is `unsolvable` and its certificate (80, 80 and 1,739 entries) proves count 0, so
   all three flags are honest.
2. **Given** `r03-g23-fx-small`, **When** its certificate (712 entries) is checked, **Then** it proves 2;
   `r03-g23-cx-boxed`'s (72 entries) proves 2 while the walk reaches only 8 settings, none solving.
3. **Given** fx-small's certificate with entry 5 removed, the full-vector dead end at entry 30 relabelled a solution,
   solution entry 160 relabelled a dead end of constraint 1, the proper-prefix dead end 0 (`0 0`, constraint 2)
   relabelled constraint 1, that dead end relabelled a solution, or domain sizes `[8, 10, 8, 9]`, **Then** the checker
   refuses it (`gap(entry: 5)`, `notSolved(entry: 30)`, `notViolated(entry: 160)`, `notViolated(entry: 0)`,
   `size("setting")`, `size` before any entry).

### User Story 4 - Each level carries a rejection case (Priority: P1)

For a solved or trivial witness the solver returns one contrasting edit from the witness target. The crystal judges it
as not lighting the target aurora and the solver gives the reason a commit would report, so that tests and hints can
show "this nearly lights the aurora, but…".

**Why this priority**: the feature contract asks for rejection cases next to every witness.

**Independent Test**: for each solved fixture with witness edits + 1 ≤ budget that is not `certifiedImpossible`, play
the witness, then the contrast, then commit: the outcome is exactly the failed commit with the reported reason. On
every other fixture the reason equals the physical judgement of the contrast setting.

**Acceptance Scenarios**:

1. **Given** fx-small's witness, **When** the contrast is read, **Then** it is s0 turn 0 with `dark:2.0`, and the
   play's commit after witness and contrast is `failedCommit:dark:2.0`.
2. **Given** `r03-g23-plain`, **Then** the contrast is s0 turn 1 with `dark:0.2`; `r03-g23-cx-detour`'s is s0 turn 0
   with `stray:0.0` (a stray band, not a dark one).
3. **Given** `r03-g23-fx-small` solved from the start `3.1/3,2.1/5` (a solving setting), **Then** the result is
   `trivial` with 0 edits and work 793 + 1 = 794, and the contrast is s0 turn 0 with `dark:2.0`.

### User Story 5 - Replays hash identically across launches and platforms (Priority: P2)

Any action list replayed on a level gives a replay digest: the shared fingerprint chain over the play state before the
first action and after each action, through `PuzzleReplay`. The digest is the same in every process launch and on every
platform, and a changed action changes it.

**Why this priority**: replays back the curriculum's witness files and the regression suites; P2 because the kernel's
fingerprints are already pinned.

**Independent Test**: a pinned digest of a fixed 24-action list on `r03-g23-locked`.

**Acceptance Scenarios**:

1. **Given** the 24-action list of §Model predictions, **When** it is replayed, **Then** each action's acceptance or
   refusal, setting, edits and outcome equal the list and the digest equals the pinned value on host, iOS 27.2 and iOS
   26.5; action 7 with aim 3 instead of 2 changes it; the empty list gives the start fingerprint's chain.
2. **Given** the `r03-g23-locked` witness, **When** `actions(for:in:)` is replayed, **Then** its 3 actions (2 edits on
   ticks 1 … 2, commit on tick 3) are all accepted, the play ends `solved`, and the digest equals the chain of its 4
   collected fingerprints (asserted); the model's value `0dfb5c23…` is printed beside it, not pinned (the 24-action
   digest stays the feature's only new pin).

### Edge Cases

- **The start already solves:** R03-G23-01 refuses such a level at load (`r3-g23.startSolved`,
  `AuroraGeodeLevel.swift:254 … 256`), so `trivial` arises only when the solver is given another start (a hint query
  from a solving setting): 0 edits, the enumeration's work plus 1 discovered setting, and a contrast when one exists.
- **Stranded:** solving settings exist but the walk exhausts the reachable settings without one
  (`r03-g23-cx-boxed`, counterexample 1): `stranded(solutionCount: 2, reachable: 8, work: 89)` with its certificate.
- **Blocked paths:** a source cannot step through another; the fewest edits may exceed both the changed-value count
  and the sum of compass distances (`r03-g23-cx-detour`, counterexample 2).
- **Ties:** the breadth-first walk keeps the first solving setting discovered and the lexicographically first shortest
  edit list (fx-small: two solving settings 4 edits away, `3.1/3,2.1/5` kept).
- **Pruning never cuts a solution:** a free source counts as decided only when both its values are in the prefix, and
  constraint 1 is judged on full vectors only (all 4,392 proper prefixes of the small levels are sound, §Model).
- **A locked source:** it is decided at the root with its stored values, never edited, and a start that changes it is
  not a board; a start that changes only free sources is (`r03-g23-locked` from `5.1/5,2.2/0` is accepted: `solved`,
  3 edits, work 250).
- **A flagged but solvable level:** the loader does not check `certifiedImpossible` (`AuroraGeodeLevel.swift:18`);
  the solver searches anyway and returns the witness with `contradictsFlag` true (counterexample 3).
- **A witness longer than the level budget:** the solver reports the true minimum; the play refuses the edit after the
  budget with `budgetExhausted`, so the witness checker returns false and R03-G23-03 must give such a level a larger
  budget or refuse it (`r03-g23-cx-detour`, budget 3, witness 4). `r03-g23-tight` (budget 1) is the opposite boundary:
  its 1-edit witness fits and its contrast is not playable after it.
- **A large level:** `r03-g23-wide` is never decided (`undecided` at every accepted budget); `r03-g23-worst` is the
  largest level with two free sources and is decided at the default budget (model; the tests run it at 10,000 only,
  amendment P1).
- **Work budget limits:** a budget of 0 or below, or above 100,000,000, is refused.
- **A tampered witness:** `verify` checks in order (board, physical judgement, `moveCount == moves.count`, the puzzle
  replay, the action count, the play) and is false at the first failing step: fx-small's witness with its last edit
  (s0 step 7) dropped stops at `2.2/3,2.1/5`, not the target; a target one edit off (`3.1/0,2.1/5`, the contrast
  setting) fails the physical judgement (`dark:2.0`); a move not listed at its setting (the reordered list s0 turn 3,
  s0 step 5, s0 step 7, s1 step 4: s0's step 7 targets `3.1`, which s1 still holds) fails the puzzle replay
  (`tamperedWitnessesDoNotVerify`). Moving s1's step 4 first is no tampering: that order reaches the target and
  verifies (amendment P2).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G2302-001**: The solver MUST count the solving settings with the shared `ProductSearch.run` over
  `domainSizes` (odometer order: variables in order, values ascending) with the crystal's `firstViolation` as the
  dead-end judge on every node, the root included, keeping the refutation as the certificate (at most 65,536 entries,
  else nil). It MUST NOT write its own enumeration.
- **FR-R03G2302-002**: The search MUST be exact and sound: it ends a branch only where `firstViolation` of the prefix
  reports a failure, judges every full vector it reaches with the committed rule, and counts every solving setting
  once. It MUST call no second judgement, clipping, exit or collision test beside the crystal's public rules, and keep
  no judgement memo (clarify Q2, Q13).
- **FR-R03G2302-003**: When at least one setting solves, the solver MUST find the fewest edits from the start with the
  shared `PuzzleShortestPath.search` over `AuroraGeodePuzzle` with the goal `AuroraGeodePuzzle.isSolved` and the rest
  of the budget; the witness target is the first solving setting discovered and its moves the lexicographically first
  shortest list. It MUST NOT write its own breadth-first loop, and MUST NOT price edits as changed values or compass
  distances (counterexample 2).
- **FR-R03G2302-004**: Every witness edit MUST be listed by `AuroraGeodePuzzle.moves(in:)` at its setting and accepted
  by `AuroraGeodePuzzle.apply`, ending at the target; a locked source is never edited.
- **FR-R03G2302-005**: The solver MUST be bounded by one work budget counted in enumeration nodes plus discovered
  settings, and MUST return `undecided(work:)` with the work spent when the budget runs out first (the enumeration
  gets the whole budget, the walk the rest). The default budget MUST decide every valid level with at most two free
  sources: it is at least their bound of 840,465 (default 1,000,000, clarify Q12).
- **FR-R03G2302-006**: Results MUST be `solved(witness)`, `trivial(witness)`, `stranded(solutionCount:reachable:work:
  certificate:)`, `unsolvable(work:certificate:)` or `undecided(work:)`; the witness carries the target, moves,
  solution count, enumeration work, discovered settings, contrast, certificate and `contradictsFlag`, and the target
  is judged again by `physicalJudge` before it is returned.
- **FR-R03G2302-007**: The puzzle MUST expose the board rule of clarify Q8 (`AuroraGeodePuzzle.isBoard`): one source
  per level source, aims 0 … 7, points interior and pairwise distinct, every locked source as stored; the solver MUST
  refuse a start that is not a board before any work, after the budget check.
- **FR-R03G2302-008**: For a solved or trivial witness the solver MUST report the contrast through the shared
  `PuzzleContrast` (the first move whose setting is not solved, with its physical judgement), or nil when every move
  still solves.
- **FR-R03G2302-009**: A witness checker MUST re-verify a witness from the level's start setting using only the public
  rules: the target is a board, `physicalJudge` is `solved`, the move count equals the moves, the puzzle lists and
  accepts every edit and reaches the target (`PuzzleReplay.replayed`), and the play over the witness actions plus a
  commit ends `solved` at the target exactly when the edits fit the level budget and the level is not
  `certifiedImpossible`. A certificate checker MUST re-verify a certificate from the level alone (domain sizes first,
  then the shared `RefutationChecker` with `violates` and `setting(values:)` plus `firstViolation` nil) and return the
  proven count.
- **FR-R03G2302-010**: A replay digest MUST hash the play's fingerprint before the first action and after each action
  through the shared `PuzzleReplay` and `FingerprintChain`, refused actions included (their state is unchanged), so a
  list of n actions chains n + 1 fingerprints; the probe run MUST print `PROBE replay-digest <hex>`,
  `PROBE replay-digest-action7-a3 <hex>`, `PROBE replay-digest-empty <hex>`, `PROBE fx-small-ms <n>`,
  `PROBE worst-ms <n>`, `PROBE worst-work <n>`, `PROBE wide-ms <n>` and `PROBE wide-work <n>` (in the `probe` run: six
  from the non-failing probe suite, `worst-ms` and `worst-work` from the worst suite, which asserts its one search;
  amendment P1, analyze amendment N3).
- **FR-R03G2302-011**: Every input MUST be validated before any work: a work budget outside 1 … 100,000,000 or a start
  that is not a board is refused with a typed `ReasonCodedError` (reason code `r3-g23.solver`); no input traps.
- **FR-R03G2302-012**: The witness MUST convert to the R03-F07 shape (solution moves, shortest, explored = work), and
  `PuzzleValidator.certify` MUST agree with it on the small unique levels of SC-R03G2302-007 (valid, shortest equal to
  the edit count, one solved state).
- **FR-R03G2302-013**: The feature MUST leave R03-G23-01's four source and six test files and the VisualCore modules it
  uses (VisualCoreMath, VisualCoreParameters, VisualCoreSimulation and their tests) byte-identical, and MUST keep all
  27 pinned values of `AuroraGeodeCoreTests` unchanged.
- **FR-R03G2302-014**: The feature MUST move `AuroraGeode`, `SnowflakeFoundry` and `GeodeLocksmith` from the
  `round03-host-tests` group c filter to group a (clarify Q1) in one `ci.yml` edit (one commit; two filter lines,
  shown by `git` as two hunks) with a dated comment
  naming the measured seconds, after `ci-mirror-a-before`, and MUST then show both changed groups within 540 s locally
  (`ci-mirror-c`, `ci-mirror-a`), a warning noted above 432 s.

### Input schema (proposal)

| Field | Type | Rule |
|---|---|---|
| `level` | `AuroraGeodeLevel` | any valid level (R03-G23-01): crystal 4 … 10 × 4 … 10 with four cuts, 1 … 4 sources (1 … 4 free), targets on present facets, budget 1 … 40 |
| `start` | `AuroraGeodeSetting?` | a board of the level (FR-R03G2302-007); nil means the level's start setting |
| `budget` | integer | work budget in enumeration nodes plus discovered settings, 1 … 100,000,000; default 1,000,000 (proposal) |
| `actions` (replay) | `[AuroraGeodeAction]` | any list; refused actions are recorded as unchanged states |
| `witness` (checker) | `AuroraGeodeWitness` | checked against the level's start setting only |
| `certificate` (checker) | `ProductRefutation` | checked against the level alone; domain sizes equal `domainSizes(level)` (8 and n per free source) |

### Nonfunctional guardrails

- Integers only; no random source, no wall clock, no floating point; the solver is a pure function of level, start and
  budget, and the same inputs give the same result and the same certificate on every platform. `PuzzleShortestPath`'s
  table is keyed by Swift hash values, which vary per process, but its answers and discovery order do not
  (`PuzzleShortestPath.swift:114 … 118`).
- Every public and internal declaration carries `///` documentation with its cost; `documented-decls` for the Aurora
  Geode module goes from 110 to 140 public declarations with 0 undocumented lines (§Lessons). The VisualCore API
  baseline is unchanged.
- Memory: one prefix of at most 8 entries, at most 65,536 certificate entries (an entry holds at most 8 `Int`), and per
  discovered setting one `AuroraGeodeSetting` (an array of at most 4 sources), a parent record and a table slot; by
  arithmetic at most about 0.2 KB per setting, so at most about 200 MB at the default budget and about 83 MB for the
  414,720 boards of the largest two-free-source level (414,720 × 0.2 KB = 82.9 MB; clarify answer 2, plan §Memory
  budget). Measured on the host only; device memory waits for the device campaign after ImplementationLock-100.
- Privacy, money and provenance: no network, no stored data, no analytics, advertising or tracking code and no SDK;
  the entitlement stays the shared premium purchase (UA-F08) and no level is unlocked or gated here; original code
  over textbook depth-first enumeration with refutation and breadth-first search, no third-party source or asset.
- Every test class runs in under 30 seconds locally (measured as a probe, not asserted); no soak, endurance or long
  replay run; the wide level's enumeration is bounded by arithmetic, not run.

### Key Entities

- **Witness**: the target setting, the edits, the solution count, the enumeration work, the discovered settings, the
  contrast, the certificate and the flag contradiction.
- **Contrast**: one puzzle edit from the target and the judgement it earns (`dark` or `stray`).
- **Certificate**: the shared refutation over the variable domains (8 and n per free source); its checker judges dead
  ends by `violates` and solutions by `setting(values:)` plus `firstViolation`.
- **Stranded result**: the solution count, the reachable settings, the work and the certificate of a level whose
  solving settings the start cannot reach.
- **Replay digest**: the fingerprint chain over a play.

## Success Criteria *(mandatory)*

Each criterion is a measurable outcome; **Evidence** names the oracle or runtime that proves it.

- **SC-R03G2302-001**: On 24 of 24 small test levels (every R03-G23-01 fixed level but `r03-g23-wide`, the three
  data-only counterexamples and the 12 seeded levels, each at most 5,760 settings) the verdict, edit count, solution
  count, enumeration work, discovered settings and certificate size equal the predicted values, and the edit count
  equals an independent breadth-first distance from the start; the 12 seeded levels split 3 with no solving setting, 3
  with exactly one and 6 with more; `worst` and `wide` match their predicted rows. **Evidence:** the independent model
  (§Model predictions and its prediction digest); a breadth-first count and a plain enumeration in the tests
  (`host-core`).
- **SC-R03G2302-002**: On 24 of 24 of those levels the solution count equals the number of solving settings of a plain
  enumeration; on 23 of 24 every setting is reachable from the start (all but `r03-g23-cx-boxed`, 8 of 48, which is
  `stranded`), so each of the 17 solved levels reaches its solving settings and the 6 unsolvable levels' count 0 is a
  count of the whole board set, not of a reach. **Evidence:** the plain enumeration and the breadth-first reach in the
  tests and in the model.
- **SC-R03G2302-003**: The work budget is honoured at 13 of 13 boundaries (fx-small 1, 792, 793, 2,365 and 2,366;
  cx-collide 1,936 and 1,937; tight 83 and 84; cx-boxed 88 and 89; cx-detour 3,412 and 3,413) with the reported work
  equal to the counted nodes plus settings; 11 of 11 invalid requests are refused before any work, the budget first
  (budgets 0 and 100,000,001; budget 0 with a non-board start, refused for its budget; 8 non-board starts: fx-small with
  1 source, with 3 sources, aim 8, aim −1, s0 on the N facet `3.4`, s0 on the W facet `0.2`, s0 on s1's point `3.1`,
  and `r03-g23-locked` with its locked s0 turned to 4); `5.1/5,2.2/0` on `r03-g23-locked` is accepted; a solve without
  a budget equals one with 1,000,000 on fx-small (work 2,366); `r03-g23-worst` is `undecided` with work 10,000 at
  budget 10,000 (the clarify fallback applies, amendment P1), and its `unsolvable` row with work 425,745 at the
  default budget is bounded by arithmetic from the model; `r03-g23-wide` is `undecided(work: 10000)` at
  10,000. **Evidence:** the solver tests (`host-core`); the `no-private-search` run-check; the model.
- **SC-R03G2302-004**: 100% of the certificates of the 24 small levels are accepted and prove the predicted count; 6 of
  6 corrupted certificates are refused with the stated reason (User Story 3, scenario 3; the tests add a seventh case,
  the empty certificate refused `incomplete`, analyze A17). `r03-g23-worst`'s
  certificate at the default budget is nil: its finished enumeration would keep 419,904 entries (every full vector a
  dead end), above 65,536, asserted by arithmetic (amendment P1; the model and the plan-time scratch trial agree).
  **Evidence:** the shared certificate checker judging with the crystal's public rules only; the model's checker.
- **SC-R03G2302-005**: 100% of the reported contrasts carry the reason the physical crystal gives their settings; on 8
  of 8 eligible levels (fx-small, solo, locked, plain, bevels, sf-03, sf-06, sf-09) a commit after the witness and the
  contrast reports exactly that reason. **Evidence:** the play in the tests; the model.
- **SC-R03G2302-006**: The replay digest of the fixed 24-action list is identical on 3 of 3 runtimes and equals the
  pinned value, written in only after two agreeing exit-0 host runs (RECORD rule); 1 changed action changes it; the
  probe prints all 8 promised fields; all 11 refusal reasons appear in the list with their cues. **Evidence:** the host
  (`host-core`, `probe`), the iOS 27.2 simulator (`core-27`) and the iOS 26.5 simulator (`core-26`).
- **SC-R03G2302-007**: On 7 of 7 small unique levels whose witness fits the budget and that are not flagged
  (`r03-g23-solo`, `r03-g23-locked`, `r03-g23-bevels`, `r03-g23-tight`, `r03-g23-sf-07`, `r03-g23-sf-10`,
  `r03-g23-sf-11`) an independent exhaustive check agrees with the solver: valid, shortest equal to the edit count,
  one solved state. **Evidence:** `PuzzleValidator.certify` (uniqueness `.goal`, `maxLength` the level budget).
- **SC-R03G2302-008**: 3 of 3 counterexamples are reported exactly as written; 27 of 27 R03-G23-01 pinned values (ten
  level fingerprints, two readout hashes, nine judgement digests, the play-script chain, the validator's explored
  count and the four search pins) are unchanged; R03-G23-01's 10 source and test files are byte-identical and
  VisualCore is unchanged. **Evidence:** the counterexample tests, the 27 values that the `checkPin` call sites of
  `AuroraGeodeCoreTests` evaluate (`host-core`), `g2301-unchanged`, `vc-unchanged` and `api`.
- **SC-R03G2302-009**: The documented-declarations count of the module goes from 110 to exactly 140 with 0
  undocumented, and `check_documented_api.py` passes on the module. **Evidence:** `documented-decls-before`,
  `documented-decls`, `documented-api`; the model's `api.py`.
- **SC-R03G2302-010**: After the group move, the local group c and group a mirrors each finish within 540 s, group c's
  filter no longer names the three moved games and group a's names all three (with or without R03-G17-04's
  `PhotonOrchard`, whose move is counted in the filter read at run time). **Evidence:** `ci-mirror-a-before`,
  `ci-mirror-c`, `ci-mirror-a`, `ci-read`.

## Model predictions

An independent Python model was built on 2026-12-26 for this specify step (`run_all.py` with `rules.py`, `levels.py`,
`data.py`, `pins.py`, `search.py`, `solver.py`, `gen.py`, `report.py`, `sound.py`, `cx.py`, `replay.py` and `api.py`;
runnable as `VC_REPO=<repo> python3 run_all.py` from any directory in a few seconds; kept with the lead's private
scripts, never committed). It never imports repository code: its rules were written from the committed
`AuroraGeodeLevel.swift`, `AuroraGeodeCrystal.swift`, `AuroraGeodePlay.swift` and `AuroraGeodePuzzle.swift`; only
`pins.py` and `api.py` read committed files (the pinned literals and the declaration lines). Before use it reproduces
**all 27 pinned values** of `AuroraGeodeCoreTests`: the ten level fingerprints (`88677afc…` for fx-small), both readout
hashes (`8c06f581…`, `c2156876…`), the nine judgement digests, the 90-action play-script chain `affc51d7…` (50
refusals, 11 reasons), the explored count 2,764 and the four search pins. Its constraint form agrees with the physical
judgement on all 38,232 full vectors of the 24 small levels (0 exactly for a collision, else 1 for dark, 2 for stray,
nil for solved) and is sound on all 4,392 of their proper prefixes. The solver model transcribes `ProductSearch.run`
(the budget checked, the work counted and the prefix judged on every node, the root included), `PuzzleShortestPath.
search` (the start tested first, discovery order, `unfinished` when one more setting would pass the budget), the
contrast order and `RefutationChecker.verify` (size pass, tiling, judgements); its counts agree with a plain
enumeration and its edit counts with a plain breadth-first walk on all 24 small levels, and its certificates prove
their counts. Edits are written `s<k> turn <aim>` and `s<k> step <direction>` (compass 0 E, 1 NE, 2 N, 3 NW, 4 W, 5 SW,
6 S, 7 SE); settings as lines `x.y/aim,…`; dead ends by constraint (0 collision, 1 dark, 2 stray). Prediction digest
of the whole model output: `f5a7c8a392427d77adc138f840c524682da192a3830e19d9d9de6680b7a1a29d` (two agreeing runs).

| Level | Verdict | Edits / budget | Solutions | Work (search + states) | Certificate (dead ends) | Target | Witness | Contrast |
|---|---|---|---|---|---|---|---|---|
| `r03-g23-fx-small` | solved | 4 / 6 | 2 | 793 + 1,573 = 2,366 | 712 (0: 64, 1: 568, 2: 78) | `3.1/3,2.1/5` | s0 turn 3, s0 step 5, s1 step 4, s0 step 7 | s0 turn 0, `dark:2.0` |
| `r03-g23-cx-opposite` | unsolvable | — / 3 | 0 | 89 | 80 (1: 80) | — | — | — |
| `r03-g23-cx-spill` | unsolvable | — / 3 | 0 | 89 | 80 (1: 77, 2: 3) | — | — | — |
| `r03-g23-cx-collide` | unsolvable | — / 6 | 0 | 1,937 | 1,739 (0: 168, 1: 1,512, 2: 59) | — | — | — |
| `r03-g23-solo` | solved | 3 / 5 | 1 | 161 + 59 = 220 | 152 (1: 148, 2: 3) | `3.2/1` | s0 turn 1, s0 step 6, s0 step 7 | s0 turn 0, `dark:0.0` |
| `r03-g23-locked` | solved | 2 / 3 | 1 | 161 + 36 = 197 | 152 (0: 8, 1: 142, 2: 1) | `5.1/5,3.4/2` | s1 turn 2, s1 step 3 | s1 turn 0, `dark:2.0` |
| `r03-g23-plain` | solved | 4 / 6 | 2 | 241 + 1,172 = 1,413 | 214 (0: 16, 1: 106, 2: 90) | `3.2/0,2.1/2` | s0 turn 0, s0 step 7, s1 turn 2, s1 step 7 | s0 turn 1, `dark:0.2` |
| `r03-g23-bevels` | solved | 2 / 4 | 1 | 193 + 25 = 218 | 184 (1: 183) | `4.2/4` | s0 turn 4, s0 step 3 | s0 turn 0, `dark:3.0` |
| `r03-g23-tight` | solved | 1 / 1 | 1 | 81 + 3 = 84 | 72 (1: 68, 2: 3) | `1.2/1` | s0 turn 1 | s0 turn 0, `dark:0.0` |
| `r03-g23-cx-boxed` (data-only) | stranded | — / 3 | 2 | 81 + 8 = 89 | 72 (0: 24, 1: 39, 2: 7) | reachable 8 | — | — |
| `r03-g23-cx-detour` (data-only) | solved | 4 / 3 | 6 | 1,921 + 1,492 = 3,413 | 1,741 (0: 312, 1: 1,290, 2: 133) | `3.3/1,2.2/5,3.2/2` | s0 step 0, s0 step 1, s0 step 2, s2 step 2 | s0 turn 0, `stray:0.0` |
| `r03-g23-cx-flag` (data-only) | solved | 2 / 3 | 1 | 161 + 36 = 197 | 152 (0: 8, 1: 142, 2: 1) | `5.1/5,3.4/2` | s1 turn 2, s1 step 3 | s1 turn 0, `dark:2.0` |
| `r03-g23-worst` (data-only) | unsolvable | — / 40 | 0 | 425,745 | nil (above 65,536 entries) | — | — | — |
| `r03-g23-wide` | undecided at every accepted budget | — / 40 | 195,768 (model, direct count) | 10,000 at budget 10,000; 397,550,497 to finish | — | — | — | — |

Every witness within its budget replays through the play to `solved`; `r03-g23-cx-detour`'s fourth edit is refused
(`budgetExhausted`) and `r03-g23-cx-flag`'s commit ends `impossible`. On every fixture with witness + 1 ≤ budget that
is not flagged the play's commit after the contrast reports the contrast's reason. All three flagged R03-G23-01
fixtures are proven honest (count 0). Every small level but `r03-g23-cx-boxed` has all its settings reachable from its
start (cx-boxed: 8 of 48). On all 17 solved model levels the contrast is the first listed move (a turn of the first free
source to aim 0, or to aim 1 when it already holds 0; amendment P3: 17, not 21). Validator explored counts within the
level budget (model): solo 152, locked 123, bevels 135, tight 13, sf-07 66, sf-10 51, sf-11 67. Data-only
fingerprints (model): cx-boxed `4d617598e72e60ce1fa782bf628c23284e0e3588f575c9827497037109cdf853`, cx-detour
`f82980bbb180276c75e962a8d40614b34a20670db251cef88d93a57de4b3dbb9`, cx-flag
`6ee0d60d377010c850bd24a8cd0cd39124a49cb72e84ecf60df942de32b8d88f` (flag true), worst
`3f91b0995bcec19be557adb6730486305133064715f1ae52ca677db96ca5b6e7`. `r03-g23-worst`: crystal 10 × 10, no cuts (81
interior points), sources `1.1/0` and `2.1/0`, none locked, targets E 7, N 7, W 7, S 7, budget 40; start `dark:0.0`;
414,720 boards; the model's enumeration finds no solving setting (`unsolvable`, work 425,745), and at budget 425,744 it
is `undecided` by the shared budget rule.

**Budget versus levels (arithmetic, checked by the model).** The enumeration visits the root, then for every live
prefix of q decided free sources 8 aim nodes and 8n point nodes, so it visits 1 + Σ L_q · (8 + 8n) nodes (q = 0 … F − 1,
L_q the live prefixes of q decided free sources). This reproduces the pinned works (fx-small 1 + 88 + 8 · 88 = 793,
cx-collide 1 + 88 + 21 · 88 = 1,937). With n ≤ 81 interior points and F ≤ 2 free sources the enumeration is at most
1 + 656 + 648 · 656 = 425,745 nodes and the walk at most 648 · 640 = 414,720 boards, so the work of a valid level with
at most two free sources is at most **840,465** (one free source: at most 1,305). The proposed default 1,000,000 is the
smallest round figure above it; `r03-g23-worst` attains the enumeration half exactly. Three or four free sources are not
bounded by the default: `r03-g23-wide` has 89 stray-free placements on 59 of its 73 points, live prefixes 1, 89, 7,764,
663,684 and so 397,550,497 enumeration nodes, above `maxBudget`; R03-G23-03 must size or refuse such levels by the
solver's `undecided`.

**Tampered certificates (fx-small, 712 entries; entry 0 is the proper-prefix dead end `0 0` (s0 aimed E at point
1.1 sends a stray band); entry 30 is the first full-vector dead end, a collision; the first solution is entry 160):**
entry 5 removed → `gap(entry: 5)`; entry 30 relabelled a solution → `notSolved(entry: 30)`; solution 160 relabelled a
dead end of constraint 1 → `notViolated(entry: 160)`; entry 0 relabelled constraint 1 → `notViolated(entry: 0)` (a
proper prefix never violates constraint 1); entry 0 relabelled a solution → `size("setting")` (the size pass runs
before the judgements); domain sizes `[8, 10, 8, 9]` → `size`, before any entry.

**Seeded small levels** `r03-g23-sf-01` … `-12` (seed 2302, R03-G23-01's test LCG `AuroraGeodeLCG`; crystal 4 … 6 ×
4 … 6, cuts 0 … min(W, H) − 2 each, 1 … 3 sources with drawn points and aims, each locked with chance 1/3 (never all),
targets the aurora of a drawn hidden setting of the free sources with one target bit flipped with chance 1/3; drawn in
order and kept while valid under R03-G23-01, at most 6,400 settings and their kind under the quota 3 unsolvable, 3
unique, 6 several; an unsolvable draw counts only when its root is live; 49 draws; budget = witness edits + 0 … 2, or
1 … 6 for an unsolvable level, which is flagged `certifiedImpossible`). Data: crystal W × H, cuts NE, NW, SW, SE,
start setting, locked sources, the 8 target masks by compass index, budget. The tests hold the literals.

| Level | Data | Result |
|---|---|---|
| `r03-g23-sf-01` | 4x5 cuts 2,0,2,0 start 2.1/1,2.4/4 lock - T 6,1,1,0,6,5,2,0 b4 flagged | unsolvable; work 969; 870 entries (0: 80, 1: 719, 2: 71); proves 0 |
| `r03-g23-sf-02` | 4x4 cuts 2,1,1,1 start 2.2/5,3.1/6 lock 0 T 0,3,6,4,1,2,5,0 b2 flagged | unsolvable; work 73; 64 entries (0: 8, 1: 56); proves 0 |
| `r03-g23-sf-03` | 5x6 cuts 0,3,0,3 start 4.5/0 lock - T 0,0,1,6,0,0,0,0 b3 | solved 2 (s0 turn 3, s0 step 6); 3 sol; work 121 + 20; 112 entries; target `4.4/3`; contrast s0 turn 0 `dark:2.0` |
| `r03-g23-sf-04` | 6x5 cuts 2,0,3,0 start 5.3/3 lock - T 4,0,0,0,0,1,2,0 b1 | solved 1 (s0 turn 6); 4 sol; work 137 + 7; 128 entries; target `5.3/6`; contrast s0 turn 0 `dark:0.2` |
| `r03-g23-sf-05` | 6x5 cuts 0,3,1,0 start 3.1/6 lock - T 6,0,0,0,0,1,2,0 b3 flagged | unsolvable; work 145; 136 entries (1: 136); proves 0 |
| `r03-g23-sf-06` | 5x4 cuts 0,1,0,0 start 3.2/0,2.3/1 lock 0 T 7,0,4,0,0,0,7,0 b4 | solved 3 (s1 turn 6, s1 step 5, s1 step 7); 3 sol; work 105 + 74; 96 entries; target `3.2/0,2.1/6`; contrast s1 turn 0 `dark:6.1` |
| `r03-g23-sf-07` | 5x4 cuts 2,1,2,0 start 1.2/4 lock - T 0,1,1,2,0,4,0,0 b3 | solved 3 (s0 turn 3, s0 step 0, s0 step 7); 1 sol; work 89 + 55; 80 entries; target `3.1/3`; contrast s0 turn 0 `dark:1.0` |
| `r03-g23-sf-08` | 5x4 cuts 1,0,0,1 start 4.3/1 lock - T 4,0,0,0,0,0,3,4 b3 | solved 3 (s0 turn 7, s0 step 5, s0 step 5); 2 sol; work 105 + 70; 96 entries; target `2.1/7`; contrast s0 turn 0 `dark:0.2` |
| `r03-g23-sf-09` | 4x4 cuts 1,0,2,1 start 2.3/2,3.3/6,2.1/7 lock 0 T 1,1,7,0,4,3,6,4 b5 | solved 4 (s1 turn 5, s1 step 5, s1 step 7, s2 turn 2); 2 sol; work 793 + 1,080; 694 entries; target `2.3/2,3.1/5,2.1/2`; contrast s1 turn 0 `dark:5.0` |
| `r03-g23-sf-10` | 5x4 cuts 0,0,0,0 start 4.2/3 lock - T 7,0,0,0,0,0,1,0 b2 | solved 2 (s0 turn 0, s0 step 6); 1 sol; work 105 + 18; 96 entries; target `4.1/0`; contrast s0 turn 1 `dark:0.2` |
| `r03-g23-sf-11` | 5x4 cuts 0,1,1,0 start 2.2/2,1.2/0 lock 0 T 1,0,3,4,0,0,0,0 b3 | solved 3 (s1 turn 2, s1 step 7, s1 step 0); 1 sol; work 105 + 49; 96 entries; target `2.2/2,3.1/2`; contrast s1 turn 0 `dark:0.0` |
| `r03-g23-sf-12` | 6x6 cuts 2,2,0,3 start 3.4/4 lock - T 0,0,0,0,3,0,4,0 b2 | solved 2 (s0 turn 5, s0 step 5); 4 sol; work 169 + 54; 160 entries; target `2.3/5`; contrast s0 turn 0 `dark:4.0` |

**Replay list on `r03-g23-locked`** (6 × 5, cut NW 2, s0 locked at `5.1/5`, budget 3, start `5.1/5,4.3/5`; the model's
digest `daf06bf548e0a05f75d1390edb2b4f2c828ec817bf1fbb5585e1747d4c77edaa` is pinned only after two agreeing host runs;
action 7 with aim 3 gives `07363ab5ce972efeea3adacbd59eabe8ccb40d831dda02e5dc4f9798bc383d21`; the empty list gives the
start fingerprint's chain `8eafab8eb3d41e729f503fe146d68796039341ed1a8aa4a28d0e1ebf28639e99`; the witness's own 3
actions give `0dfb5c23b4f199b93f788f62fbf720e66ca583464dd20a9d24e76fcddfbbf839`):

| # | Action | Expected |
|---|---|---|
| 1 | undo t0 | nothingToUndo |
| 2 | redo t0 | nothingToRedo |
| 3 | turn s2 0 t1 | unknownSource (cue shakeSource) |
| 4 | turn s1 8 t1 | valueOutOfRange (cue shakeSource) |
| 5 | turn s0 0 t1 | lockedSource (cue lockSource) |
| 6 | turn s1 5 t1 | unchanged |
| 7 | turn s1 2 t1 | accepted, 1 edit (`5.1/5,4.3/2`, `stray:0.0`) |
| 8 | step s1 3 t1 | staleTick |
| 9 | commit t2 | failedCommit `stray:0.0`, 1 edit |
| 10 | step s1 3 t3 | accepted, 2 edits: the witness target (`5.1/5,3.4/2`, solved), not committed |
| 11 | step s1 2 t4 | outsideCrystal (cue bumpFacet; 3.5 lies on the N facet) |
| 12 | turn s1 0 t4 | accepted, 3 edits: the contrast setting `5.1/5,3.4/0` (`dark:2.0`) |
| 13 | commit t5 | failedCommit `dark:2.0` (the contrast's reason) |
| 14 | turn s1 2 t6 | budgetExhausted (cue flashBudget) |
| 15 | undo t7 | 2 edits, the target |
| 16 | redo t8 | 3 edits, the contrast setting |
| 17 | restart t9 | 0 edits, the start |
| 18 | step s1 6 t10 | accepted, 1 edit (`5.1/5,4.2/5`) |
| 19 | step s1 7 t11 | occupied (cue bumpFacet; 5.1 is the locked s0's point) |
| 20 | undo t12 | 0 edits, the start |
| 21 | undo t13 | 3 edits, the contrast setting (the restart undone) |
| 22 | undo t14 | 2 edits, the target |
| 23 | commit t15 | solved |
| 24 | turn s1 0 t16 | levelEnded |

## Replay, invalid actions, UI and limits

- **Replay strategy:** the solver is a pure function of level, start and budget. The replay digest is the shared chain
  of the play's fingerprints (the setting line, the edits, the outcome and the level fingerprint; not the tick), pinned
  on the host and both simulators under the RECORD rule, so it is equal across process launches. Tests are short:
  every replay is at most 24 actions, and no search runs longer than its budget allows; any wider claim (every valid
  level with at most two free sources decided within 1,000,000) is bounded by arithmetic, not by a long run.
- **Invalid input:** an invalid request is refused with a typed error and nothing is computed:
  `AuroraGeodeSolverError.budget` (budget outside 1 … 100,000,000; checked first) and `.start("board")` (a start that
  is not a board), reason code `r3-g23.solver`. The certificate checker refuses with the shared `RefutationError`
  (`.size` for domain sizes that differ from the level's, before any entry; then `gap`, `overlap`, `incomplete`,
  `notViolated`, `notSolved`). Invalid play actions keep R03-G23-01's eleven typed rejections and cues (`levelEnded`,
  `staleTick`, `unknownSource`, `valueOutOfRange`, `lockedSource`, `unchanged`, `outsideCrystal`, `occupied`,
  `budgetExhausted`, `nothingToUndo`, `nothingToRedo`; `AuroraGeodePlay.swift:56 … 120`); the replay digest records the
  unchanged state after each one.
- **Impossible states:** a start that is not a board is refused before any work. The following cannot occur on valid
  input; each row gives its argument and the test that will assert it (names proposed):

| # | Cannot occur | Argument | Asserting test |
|---|---|---|---|
| 1 | a refusal of the shared enumeration other than its budget (`domain`, `variables`, `keepLimit`) | domain sizes are 8 and n ≥ 7, at most 8 ≤ 64 variables, keep limit 65,536 ≥ 0 | `sharedStepsNeverRefuseBeyondTheBudget` (every test level: nothing but `.budget` reaches the error mapping) |
| 2 | a refusal of the shared breadth-first step (`ShortestPathError.budget`) | it is called only with a rest ≥ 1 (clarify Q4) | the same test: the walk is never called with a rest below 1 (fx-small at budget 793 is `undecided(work: 793)` without a walk) |
| 3 | a found target that `physicalJudge` does not solve | the walk's goal is `AuroraGeodePuzzle.isSolved`, which is `physicalJudge == solved`; if it failed, the answer is `undecided`, never a wrong witness | `everyTargetIsSolvedPhysically` (all 17 solved model levels; amendment P3) |
| 4 | `trivial` from a level's own start | the loader refuses a solving start (`startSolved`, `AuroraGeodeLevel.swift:254 … 256`) | `levelStartsAreNeverTrivial` (every test level) |
| 5 | a contrast reason `solved` or `impossible` | `PuzzleContrast` takes only non-nil reasons and the reason is `physicalJudge`, which never says `impossible` | `contrastCommitGivesTheContrastReason` over every contrast |
| 6 | a witness edit of a locked source, or one the puzzle does not list | locked sources have no moves (`moves`, `:217`); the walk applies only listed moves | `witnessesNeverEditALockedSourceAndReplay` |
| 7 | `sourceID` nil in `actions(for:in:)` | every move names a free source 0 … n − 1 | `everyWitnessListsItsActionsAndVerifies` (n + 1 actions per witness) |
| 8 | the no-violation branch of `violations` for a prefix longer than the variables or with a value outside its domain (`:565 … 566`) | `ProductSearch` builds only prefixes of at most 8 entries inside their domains | `certificateEntriesStayInsideTheDomains` (every entry of every kept certificate) |
| 9 | constraint 1 on a proper prefix | the committed form sets flag 1 only on a full prefix (`:588 … 595`) | the same test: every proper-prefix dead end carries constraint 0 or 2 |
| 10 | `undecided` at the default budget for a valid level with at most two free sources | work ≤ 840,465 < 1,000,000 (§Budget versus levels) | `defaultBudgetDecidesTwoFreeSources` (the bound from public constants; `r03-g23-worst` attains its enumeration half by arithmetic, amendment P1) |
| 11 | a `stranded` result from a budget stop | `exhausted` is returned only after the queue empties within the budget, so reachable ≤ the rest (equal when exactly the rest's settings fill the queue: cx-boxed at 89, reachable 8 = rest 8); a walk stopped by the budget is `unfinished` → `undecided` | `strandedIsNeverABudgetStop` (cx-boxed at 88 `undecided`, at 89 `stranded`; converge amendment C1) |

- **UI behaviour:** none in this feature; nothing the solver returns is shown to a player here. The contrast reason
  is the machine text `AuroraGeodeJudgement.canonicalText` (`dark:<facet>.<band>`, `stray:<facet>.<band>`); its
  player-readable wording, localization and VoiceOver label belong to the hints of R03-G23-07, which map it, never
  this gate. Hints (R03-G23-07) will use the witness and the contrast; the tutorial's
  "solver witness at quarter speed" (round3.md storyboard, the 00:35–00:55 beat) will replay `actions(for:in:)`. No
  shader, touch or accessibility surface exists here: geometry belongs to R03-G23-04, the GLSL signature to
  R03-G23-05, touch to R03-G23-06, VoiceOver, Dynamic Type and Reduce Motion to R03-G23-07, the shader regression to
  R03-G23-09, and the system accessibility audits to the device campaign.
- **Code-only art acceptance (proposal for later gates):** this feature adds no renderer or UI change and draws
  nothing. Actual screenshots captured from the GL renderer on the existing OpenGL ES → ANGLE → Metal path, never
  mockups, start with the game's visual gates, the scene compiler and the GLSL look (R03-G23-04 and R03-G23-05), as
  code-only procedural art (the archived "refraction-style caustics across faceted shells; Beveled polyhedra,
  faceted signed-distance fields, instanced lattices and faux dispersion", round3.md line 24556). When those gates
  run, the proposed captures are: the fx-small start and its solver target (dark versus lit aurora), the cx-boxed
  level (the boxed source visible), and the witness replayed at quarter speed; the solver only supplies their
  settings and edit lists.
- **Limits:** default work budget 1,000,000 (proposal), maximum 100,000,000; certificates up to 65,536 entries; at most
  8 variables per enumeration; at most 840,465 work units for any valid level with at most two free sources; levels
  with three or four free sources are decided only when their enumeration and walk fit the budget (`r03-g23-wide`
  never does); every test class runs in under 30 seconds locally (measured, not asserted).

## Counterexamples (real cases the solver must catch)

All three were found and checked by the independent model on 2026-12-26 (enumeration of every setting and a plain
breadth-first walk); the tests repeat them.

1. **Stranded, not impossible and not solved.** `r03-g23-cx-boxed` (data-only; crystal 4 × 4 without cuts, 9 interior
   points; free s0 at `1.1/0`; locked s1 `2.1/0`, s2 `1.2/0`, s3 `2.2/0`, which hold all three interior neighbours of
   1.1; targets E 7, N 7, S 1; budget 3; start `dark:2.0`; valid under R03-G23-01, fingerprint `4d617598…`). Two
   settings solve, both with s0 aimed N (2) on the far side of the locked sources: `2.3/2,…` and `3.3/2,…`. The start
   allows only s0's 7 turns, so the walk reaches 8 settings (none solving) and stops. A breadth-first walk alone
   would report `unsolvable` and discard placements that exist; the enumeration alone would promise a solution. The
   result must be `stranded(solutionCount: 2, reachable: 8, work: 89)` (81 enumeration nodes + 8 settings) with a
   72-entry certificate that the checker accepts with count 2.
2. **An edit count is a number of moves around the other sources, not a count of changed values nor a sum of
   distances.** `r03-g23-cx-detour` (data-only; seed 1, draw 1559 of the seeded generator; crystal 5 × 4, cut NE 2,
   11 interior points; free s0 `1.1/1`, locked s1 `2.2/5`, free s2 `3.1/2`; targets NE 7, N 6, W 3, S 6; budget 3;
   start `dark:1.2`; 5,760 settings, 6 solving; fingerprint `f82980bb…`). The nearest solving setting is
   `3.3/1,2.2/5,3.2/2`: s0 must reach 3.3, whose diagonal path runs through the locked s1 at 2.2, so it walks E, NE, N
   and s2 steps N: 4 edits (s0 step 0, s0 step 1, s0 step 2, s2 step 2; work 1,921 + 1,492 = 3,413; contrast s0 turn
   0, `stray:0.0`). A changed-value cost (R03-G22-02's unit-cost `CheapestDialSearch.run`) prices that setting at 2
   and a compass-distance sum at 3; no setting within 3 edits solves (667 settings within 3 edits, none solving). With
   the level budget of 3 either cost would accept the level as playable, but the play refuses the witness's fourth
   edit (`budgetExhausted`), so `verify` is false and R03-G23-03 must give it budget 4 (with budget 4 `verify` is true).
3. **A dishonest impossibility flag.** `r03-g23-cx-flag` (data-only; 144 settings): the data of `r03-g23-locked` with
   `certifiedImpossible` true (model fingerprint `6ee0d60d…`). The play's commit after the witness says `impossible`,
   but the physical search must return `solved` in 2 edits (s1 turn 2, s1 step 3; 1 solution, work 197, 152
   certificate entries proving 1) with `contradictsFlag` true and `verify` false, so that R03-G23-03 refuses the level.
   A search that judged full vectors with `judge` instead of `physicalJudge` finds 0 solutions and would report
   `unsolvable`. Its honest twins `r03-g23-cx-opposite`, `r03-g23-cx-spill` and `r03-g23-cx-collide` return
   `unsolvable` with 80-, 80- and 1,739-entry certificates that the checker accepts with count 0.

## Rejection as a duplicate

The feature is rejected in any of these cases:

- `AuroraGeodeCore` already has a solver;
- it would add a second enumeration, certificate, breadth-first loop, contrast loop, fingerprint chain or replay loop
  beside the shared pieces, or a private copy of `ProductSearch.run` or `PuzzleShortestPath.search`;
- it would add a second judgement, exit rule, clipping or intersection test, move rule or decided-source rule beside the
  crystal's `firstViolation`, `violates`, `physicalJudge`, `moves` and `applied`, or a judgement memo beside the
  committed constraint form;
- it would copy Wavefront Weaver's or Neon Mosaic Route's solver or replay bodies instead of composing the shared steps
  (all three games call the same two shared steps; only the typed glue differs, clarify Q2 of R03-G18-02).

None of these holds (checked 2026-12-26: `AuroraGeodeCore` holds the level, crystal, play and puzzle only; no type
named `AuroraGeodeSolver`, `AuroraGeodeSolverError`, `AuroraGeodeSolverResult`, `AuroraGeodeWitness`,
`AuroraGeodeContrast` or `AuroraGeodeReplay` exists under `Packages/`, and no `isBoard` exists in the module).

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- Run-checks of the gate (argument lists only, each through `python3 scripts/migration_ledger.py run-check --gate
  R03-G23-02 --name <name> -- <argv>`; plan.md gives the final argv and the commit the `baseline-head` and
  `vc-unchanged` rows start from; the table names every one of them):

| Check | Command (argv) | Expected |
|---|---|---|
| `baseline` | `git diff --exit-code --stat b6cd31861 -- Packages/ExperiencesRound03/AuroraGeode` | before any edit: the module unchanged since its last commit |
| `baseline-head` | `git diff --exit-code --stat <clarify commit> HEAD -- Packages/ExperiencesRound03/AuroraGeode Packages/VisualCore/Sources/VisualCoreSimulation` | inputs unchanged since the clarify commit (named at plan) |
| `documented-decls-before` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/AuroraGeode --baseline .build/r03g2302-ag-api.txt --update` (before any edit) | `public declarations: 110; undocumented: 0` |
| `build` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` | exit 0 |
| `host-core`, `host-core-r2`, `host-core-r3` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeCoreTests` | runs 1 and 2 print the RECORD digest and exit 0; the pin only if both agree; run 3 passes with it |
| `probe` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'AuroraGeodeSolverProbeTests|AuroraGeodeSolverWorstTests'` | the eight `PROBE` lines of FR-R03G2302-010 (`worst-ms` and `worst-work` from the worst suite, so the extreme search runs once per pass; `worst-work 10000` under the fallback, amendment P1) |
| `pin-set` | `git grep --no-index -L 'pinnedReplayDigest: String = "RECORD"' -- Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodeReplayTests.swift` | exit 0 and the file listed (no RECORD left) |
| `g2301-unchanged` | `git diff --exit-code --stat b6cd31861 --` the four R03-G23-01 sources (`AuroraGeodeLevel.swift`, `AuroraGeodeCrystal.swift`, `AuroraGeodePlay.swift`, `AuroraGeodePuzzle.swift`) and six test files (`AuroraGeodeCounterexampleTests.swift`, `AuroraGeodeCrystalTests.swift`, `AuroraGeodeLevelTests.swift`, `AuroraGeodePlayTests.swift`, `AuroraGeodePuzzleTests.swift`, `AuroraGeodeTestFixtures.swift`), each as one path | byte-identical |
| `no-private-search` | `git grep --no-index -L -e 'head += 1' -e 'prefix.append(0)' -- Packages/ExperiencesRound03/AuroraGeode/Core/AuroraGeodeSolver.swift Packages/ExperiencesRound03/AuroraGeode/Core/AuroraGeodeReplay.swift` | exit 0 and both files listed (no own breadth-first or odometer loop; FR-R03G2302-001, 003) |
| `no-judgement-memo` | `git grep --no-index -L BlockJudgementMemo -- Packages/ExperiencesRound03/AuroraGeode/Core/AuroraGeodeSolver.swift` | exit 0, file listed (clarify Q13) |
| `documented-decls` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/AuroraGeode --baseline .build/r03g2302-ag-api.txt --update` | `public declarations: 140; undocumented: 0` |
| `documented-api` | `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/AuroraGeode` | exit 0 |
| `api` | `python3 scripts/check_public_api.py` | PASS; this gate adds or removes no baseline line ("public declarations: 6513" since R03-G17-04's lift `c5bd6e3c7`; 6512 at specify; analyze A2) |
| `vc-unchanged` | `git diff --exit-code --stat <specify commit> --` the VisualCoreMath, VisualCoreParameters and VisualCoreSimulation sources and their three test targets | byte-identical |
| `type-check-scan` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no warning in a new file |
| `core-27`, `core-26` | `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing AuroraGeodeCoreTests --result-name r03-g23-02-core-27` (and `sim-26.5`, `r03-g23-02-core-26`) | pass, with the pinned replay digest; run as a parallel pair |
| `reference-1` | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` | exit 0; the round-three solver-gate standard (§Lessons), alone |
| `reference-2` | `python3 scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` | exit 0; alone |
| `ci-mirror-a-before` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter` with group a's committed filter as one argument, read from `ci.yml` at run time (`:292`; 4 names, 5 if R03-G17-04 moved `PhotonOrchard` first), before the move | within 540 s; its seconds go into the move's dated comment |
| `ci-move` | `git log -1 --stat --format=%h -- .github/workflows/ci.yml` (run right after the commit that moves the games; amendment P5) | that commit, `ci.yml` only: the three names leave group c's filter (`:312`) and join group a's (`:292`), with a dated comment (two hunks) |
| `ci-mirror-c` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter` with group c's committed filter as one argument, read from `ci.yml` at run time (10 names after the move; 9 if R03-G17-04 moved `PhotonOrchard` first) | within 540 s; a warning above 432 s |
| `ci-mirror-a` | the same with group a's committed filter after the move, read at run time (7 names; 8 with `PhotonOrchard`) | within 540 s; a warning above 432 s |
| `docs` | `python3 scripts/validate_docs.py` | exit 0 |
| `script-tests-a`, `script-tests-b`, `script-tests-c` | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` (and `'__main__.[M-Z]*'`, `'tool_tests_*'`), each through run-check with its option `--timeout 900` before `--` (default 600 s; analyze A11) | exit 0 |
| `ci-read` | `gh run list --workflow ci.yml --branch main --limit 3` | after the pushes; never `gh run watch` on a queued run; a failure is fixed before the next gate |
| `catalog` | `python3 scripts/build_catalog.py --check` | last |

- Every R03-G23-01 pin is unchanged and its files are byte-identical; the new suites pass on the host and both
  simulators.
- The gate is sealed and recorded, README.md and `docs/automatedtesting.md` updated with the record (the group move
  included).

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/AuroraGeode/Core/AuroraGeodeSolver.swift`: the enumeration over the shared
  `ProductSearch.run`, the walk over the shared `PuzzleShortestPath.search`, the witness, the contrast, the results, the
  errors, and `AuroraGeodePuzzle.isBoard(_:)` in an additive extension (FR-R03G2302-007), so R03-G23-01's files stay
  unedited.
- `Packages/ExperiencesRound03/AuroraGeode/Core/AuroraGeodeReplay.swift`: the replay digest, the witness actions, the
  witness and certificate checkers, and the R03-F07 parts.
- `Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodeSolverTests.swift`: the level table, budget
  boundaries, refusals, certificates and tampering, contrasts, counterexamples, validator agreement, the two-free-source
  bound and the cannot-fire table (the data-only levels and the 12 seeded levels as literals).
- `Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodeSolverWorstTests.swift`: the extreme level
  `r03-g23-worst` alone in its own suite (one search at the fallback budget 10,000, its printed duration, and the
  arithmetic of the default-budget row; clarify Q3 fallback, amendment P1), so it runs in parallel with the other
  suites of the bundle.
- `Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodeReplayTests.swift`: the 24-action list, its pinned
  digest with the non-failing RECORD helper, the variant, empty and witness digests, witness actions and verification.
- `Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodeSolverProbeTests.swift`: the non-failing probe suite
  `AuroraGeodeSolverProbeTests` (FR-R03G2302-010; the `worst-*` lines come from the worst suite).
- `.github/workflows/ci.yml`: the group move of FR-R03G2302-014 (one edit in one commit: two filter lines, which
  `git` shows as two hunks, and a dated comment; amendment P5; one writer of `ci.yml`, coordinated with R03-G17-04).
- No edit to any `Package.swift` (the targets exist), to any VisualCore file or to any R03-G23-01 file.
- `README.md` and `docs/automatedtesting.md`: the new files and tests and the CI groups, updated with the gate record.

## Assumptions

- Every decision of §Clarifications is an autonomous assumption under the owner's standing delegation (the safest
  well-supported option, recorded); the three open points went to clarify (Session 2026-12-26 (clarify)).
- Curriculum caps, such as the solver depth per world (the source caps it at 14 … 50 moves, round3.md lines
  24561 … 24570, above the level budget's 40), the budget slack and the size of levels with three or four free
  sources, are R03-G23-03's rules, not solver limits.
- The model values above are predictions; the tests that pin them are written in this feature and are the only
  evidence. While a pin reads "RECORD", a non-failing helper prints its value (`PROBE replay-digest <hex>`) and the test
  passes; the value is written in after two agreeing exit-0 host runs, then compared on every run, and a sealed gate
  never holds "RECORD" (`pin-set`).
- **Traceability to R03-G23-01** (pass; sealed and recorded by `0eb0a7d39`, module last changed in `b6cd31861`):

| R03-G23-01 item | Used here as |
|---|---|
| contract §Constraint form (`AuroraGeodeCrystal.swift:33 … 41`, `firstViolation` `:296`, `violates` `:306`, `violations` `:556 … 597`) | the enumeration's dead-end judge and the certificate checker's dead-end test |
| `domainSizes` `:266`, `setting(_:values:)` `:282` | the variables and the full-vector setting |
| `physicalJudge` `:202`, `judge` `:193` | the target re-judgement and contrast reason; `judge` only through the play's commit |
| `moves` `:213`, `applied` `:236`, `stepTarget` `:523` (the strict-inside test, the archived "convex clipping check"), `AuroraGeodePuzzle` (`AuroraGeodePuzzle.swift:18`, `isSolved` `:57`) | the walk, the contrast order, the puzzle replay of a witness, `PuzzleValidator` agreement |
| `sourceID` `:313`, `AuroraGeodeAction` (`AuroraGeodePlay.swift:31`) | the witness actions |
| `AuroraGeodePlay.apply` `:219`, `fingerprint` `:203` | the witness play and the replay digest |
| `ActionRejected` (`AuroraGeodePlay.swift:56 … 120`) | the eleven refusal reasons of the replay list |
| `certifiedImpossible` (not checked at load, `AuroraGeodeLevel.swift:18`) | proven or contradicted by the search (`contradictsFlag`) |
| the ten fixed levels and 27 pins (`AuroraGeodeTestFixtures.swift`, the five pinned test files) | the model's reproduction and SC-R03G2302-008 |
| FR-R03G2301-010 (the puzzle contract for R03-G23-02 … 03, `AuroraGeodePuzzle.swift:1 … 13`) | fulfilled: the solver certifies levels through it |

  It builds also on R03-G03-02 (the shared enumeration, certificate and chain), R03-G06-02 (the shared replay loop),
  R03-G07-02 (the shared contrast search), R03-G12-02 (the shared breadth-first step and the stranded result),
  R03-F07 and R02-F23 (witness shape and validator), all pass. Its shape follows the prior two completions of this
  phase: R03-G22-02 (Moire Observatory) and R03-G21-02 (Phase Garden); its two-step solve follows R03-G18-02
  (Wavefront Weaver).
- **Source provenance:** `docs/archive/planning/rounds/round3.md` lines 24533–25597 (the Aurora Geode design from line
  24533, "Tune internal light sources to project a matching aurora outside crystal"; the state model at line 24540;
  the win predicate at 24542; the solver basis "exact discrete state BFS + convex clipping check on candidate action"
  at 24544; the numeric risks at 24545; the visual signature at 24556; the R03-G23-02 prompt at line 24688) and line
  1090 (the cross-round notes); `docs/catalog/experience-catalog.json` (R03-G23); Auto-Creator.md §9.1, the R03-G23
  card (line 1921).

## Open points for clarify

None: the three open points of the specify draft were resolved by clarify (Session 2026-12-26 (clarify)).
