# Research: R03-G23-02 — Aurora Geode solver, proof and replay

## 0. Read-only audit (2026-12-26, at HEAD `2f56ad1ab`, the last clarify commit)

- `AuroraGeodeCore` (R03-G23-01, pass; sealed and recorded by `0eb0a7d39`; the last commit under `AuroraGeode/` is
  `b6cd31861`, 2026-12-23) holds `AuroraGeodeLevel.swift` (432 lines), `AuroraGeodeCrystal.swift` (640),
  `AuroraGeodePlay.swift` (355) and `AuroraGeodePuzzle.swift` (61); `CoreTests` holds `AuroraGeodeTestFixtures.swift`
  (487), `AuroraGeodeCounterexampleTests.swift` (647), `AuroraGeodeCrystalTests.swift` (1,057),
  `AuroraGeodeLevelTests.swift` (583), `AuroraGeodePlayTests.swift` (962) and `AuroraGeodePuzzleTests.swift` (550): 70
  `@Test` functions in 5 suites (Counterexample 12, Crystal 18, Level 14, Play 19, Puzzle 7) and 10 `checkPin` call
  sites evaluating 27 pins (Level 1 call in a loop of 10, `AuroraGeodeLevelTests.swift:230`; Crystal 3, `:933`, `:934`
  and `:958` in a loop of 9; Play 1, `:437`; Puzzle 1, `:485`; Counterexample 4, `:491`, `:525`, `:585`, `:637`). No
  solver, replay or board rule. `git diff --stat b6cd31861 -- Packages/ExperiencesRound03/AuroraGeode` and `git diff
  --stat 2f56ad1ab HEAD -- Packages/ExperiencesRound03/AuroraGeode Packages/VisualCore/Sources/VisualCoreSimulation`
  are empty (2026-12-26).
- `AuroraGeodePuzzle` (`AuroraGeodePuzzle.swift:18`): `State` = `AuroraGeodeSetting` (`:20`), `Move` =
  `AuroraGeodeEdit` (`:23`), `rulesID` `r03-g23-aurora-geode` (`:26`), `level` (`:29`), `start` (`:37`), `moves(in:)`
  (`:42`, = `AuroraGeodeCrystal.moves`: free sources ascending, turns to aims 0 … 7 with the current aim skipped, then
  steps 0 … 7 onto a free interior point; at most 60), `apply(_:to:)` (`:50`, = `applied`), `isSolved(_:)` (`:57`,
  `physicalJudge` is `solved`).
- `AuroraGeodeCrystal` (`AuroraGeodeCrystal.swift:110`): `constraints` 3 (`:112`, internal), `compass` `:117`,
  `facets` `:129`, `interior` `:137` (row-major, at most 81 points; one scan is (W + 1)(H + 1) ≤ 121 points against
  the present facets), `isInterior` `:153`, `readout` `:171`, `judge` `:193`, `physicalJudge` `:202`, `moves` `:213`,
  `applied` `:236`, `constraintCount` `:258`, `domainSizes` `:266` (per free source 8 then the interior count),
  `setting(_:values:)` `:282` (nil unless one value per variable inside its domain; locked sources as stored; a shared
  point allowed), `firstViolation(_:prefix:)` `:296`, `violates(_:prefix:constraint:)` `:306` (false outside 0 ..< 3),
  `sourceID` `:313` (`s<k>`), `source(_:id:)` `:321`, `readoutHash` `:335`, `judgementDigest` `:345`; the internal
  `stepTarget` `:523` (strict-inside test `:532`, occupied test `:533 … 535`), `filled` `:542` and `violations`
  `:556 … 597` (one `interior` scan per call `:558`; a too-long or out-of-domain prefix violates nothing `:565 …
  566`; constraint 0 over the decided sources `:571 … 577`; constraint 2 for a decided source's stray band `:579 …
  587`; constraint 1 only on a full prefix `:588 … 595`).
- `AuroraGeodeLevel.swift`: `AuroraGeodeError` `:36` (`reasonCode` "r3-g23." + code, `:80`), `AuroraGeodeSource`
  `:88` (`text` "x.y/aim" `:104`), `AuroraGeodeSetting` `:113` (unchecked, `:117 … 120`; `line` `:124`),
  `AuroraGeodeEditKind` `:134` (`turn`, `step`), `AuroraGeodeEdit` `:144` (`source`, `kind`, `direction`),
  `AuroraGeodeLevel` `:165` with `minSide` 4 `:169`, `maxSide` 10 `:171`, `maxSources` 4 `:173`, `compassCount` 8
  `:175`, `bandCount` 3 `:177`, `maxBudget` 40 `:179`, `digestLimit` 8,192 `:181`; the initializer `:219 … 221`
  (labels `version`, `id`, `width`, `height`, `cuts`, `sourceX`, `sourceY`, `aims`, `locked` (default `[]`),
  `targets`, `budget`, `certifiedImpossible` (default false)) refuses a level whose start solves (`startSolved`, `:254
  … 256`) and does not check `certifiedImpossible`; `fingerprint` `:301`, `sourceCount` `:328`, `freeSources` `:334`,
  `startSetting` `:342`.
- `AuroraGeodePlay` (`AuroraGeodePlay.swift:125`): `AuroraGeodeAction` `:31` (`turn(source:aim:tick:)`,
  `step(source:direction:tick:)`, `undo`, `redo`, `restart`, `commit`), `ActionRejected` `:56` (11 reasons `:58 …
  81`, 5 cues `:84 … 108`), `Outcome` `:127` (`canonicalText` `:150`), `setting` `:170`, `edits` `:172`, `outcome`
  `:176`, `init(level:)` `:184`, `fingerprint` `:203 … 213` (level fingerprint, setting line, edits, outcome text;
  never the tick or the history), `apply(_:)` `:219`, `committedOutcome` `:325 … 332` (judges with `judge`, so a
  `certifiedImpossible` level ends `impossible`), `spend` `:336 … 341` (`budgetExhausted` when every edit is spent).
- Test fixtures (`AuroraGeodeTestFixtures.swift`, read-only): `checkPin` `:36` (records an Issue on "RECORD", `:40`),
  `enum AuroraGeodeFixtures` `:46` with `fxSmall()` `:56` … `tight()` `:125`, `all()` `:131`, `variant(_:targets:
  start:)` `:138`, `allSettings(_:collisions:)` `:158` (one or two free sources; [] otherwise), `setting(_:)` `:196`;
  `struct AuroraGeodeLCG` `:212` (`init(seed:)` `:217`, `next(_:)` `:222`); `enum AuroraGeodeReference` `:230`
  (`judgeText(_:_:)` `:339`, physical; `successors` `:417`; `reachable` `:447`, from the stored start;
  `shortestCount(_:to:)` `:465`).
- VisualCoreSimulation (unchanged; its last commit is `73db5de29`, 2026-12-25): `ProductRefutation.swift` (289 lines):
  `RefutationEntry` `:10`, `ProductRefutation` `:21`, `ProductSearchError` `:44`, `ProductSearchOutcome` `:67`,
  `ProductSearch` `:80` (`maxVariables` 64 `:82`, `run(domainSizes:budget:keepLimit:violated:onSolution:)` `:104`:
  refusals domain, variables, budget, keep limit before any node; `violated` once per visited node, the root
  included; an unfinished search returns `refutation` nil), `RefutationError` `:166`, `RefutationChecker` `:195`
  (`verify(_:violates:solves:)` `:211`); `PuzzleShortestPath.swift` (156): `ShortestPathError` `:11`,
  `ShortestPathOutcome` `:27` (`found(moves:target:explored:)`, `exhausted(explored:)`, `unfinished(explored:)`),
  `search(_:from:budget:isGoal:)` `:63` (the start tested first; `unfinished(budget)` when one more state would pass
  the budget; per-process hash seeds change slot order only, `:114 … 118`); `PuzzleContrast.first` `:22`;
  `PuzzleReplay.digest` `:24`, `replayed` `:49`; `FingerprintChain` `:8`; `PuzzleValidator.certify` `:26`;
  `PuzzleLevel.init` (`PuzzleLevel.swift:35`); `FairnessBudget.init` (`PuzzleRules.swift:53`); `LevelWitness` `:58`.
- `docs/api/visualcore-public-api.txt`: 6,513 lines; `python3 scripts/check_public_api.py` prints "public
  declarations: 6512; undocumented: 0" and PASS (2026-12-26). The rule for `api`: this gate adds no line; the count
  reads 6513 once R03-G17-04's `MeshOutline.hueGlyph` lift lands, which the tick names.
- Public declarations of the module (`check_public_api.py --packages`, run on a copy of the module outside the
  repository): "public declarations: 110; undocumented: 0".
- `.github/workflows/ci.yml` (last commit `d8af791d7`, R03-G16-04): `round03-host-tests` `:279`, `timeout-minutes:
  45` `:286`, group a `:291` with filter `:292` ('BesselFountain|GradientLocksmith|ColorAlchemySpires|
  HarmonicArchipelago'), the join comments `:293 … 306` (Aurora Geode's `:304`), group b `:309 … 310`, group c `:311`
  with filter `:312` (13 games), group d `:323 … 324`.
- Mirrors (check records, read only): `R03-G22-02.ci-mirror-c` 455.12 s (2026-12-26; in its log the Aurora Geode
  bundle took 13.998 s, Snowflake Foundry 10.920 s, Geode Locksmith 1.892 s: 26.8 s); group a's latest is
  `R03-G09-10.ci-local-a` 244.41 s (2026-12-22, the same four-game filter) — the spec's 211.56 s is the older
  `R03-G08-03.ci-mirror-a` (2026-12-11; amendment P4).
- R03-G17-04 (in progress): tasks committed; T-002 open; its `ci.yml` move of `PhotonOrchard` to group a is
  T-R03G1704-024 (comment directly above line 291, filters re-read at its install), mirrors at T-025; its A7 keeps
  every other gate's group-c mirror out of its install window (T-021 … T-025). Its lift is in VisualCoreScenes, outside
  `vc-unchanged`'s scope.
- Name freedom (whole-word `git grep` under `Packages/`, no match, 2026-12-26): `AuroraGeodeSolver`,
  `AuroraGeodeSolverError`, `AuroraGeodeSolverResult`, `AuroraGeodeWitness`, `AuroraGeodeContrast`,
  `AuroraGeodeReplay`, `AuroraGeodeSolverFixtures`, `AuroraGeodeModelRow`, `AuroraGeodeReplayScript`,
  `AuroraGeodeSolverTests`, `AuroraGeodeSolverWorstTests`, `AuroraGeodeReplayTests`, `AuroraGeodeSolverProbeTests`;
  `isBoard`, `pinnedReplayDigest` and `BlockJudgementMemo` have no match under `AuroraGeode/`; `head += 1` occurs only
  in R03-G23-01's test files, never in `Core`.
- Working tree at plan time: `README.md` modified by another gate, this gate's `plan.md` untracked; nothing under
  `Packages/` or `.github/` modified.
- Re-read at analyze (2026-12-26, HEAD `b6bd87fef`; the bullets above stay as audited): the module and
  VisualCoreSimulation are unchanged since `2f56ad1ab`, and the six `vc-unchanged` paths since `25951945f`; the
  module's scan reads 110 declarations, 0 undocumented. `docs/api/visualcore-public-api.txt` has 6,514 lines and
  `check_public_api.py`'s scan 6513 declarations: R03-G17-04's lift `c5bd6e3c7` added `MeshOutline.hueGlyph`
  (VisualCoreScenes, outside `vc-unchanged`; analyze A2). R03-G17-04's scene commit `c1b2ce99d` (its T-009 … T-022)
  added the test target `PhotonOrchardSceneTests` to `Packages/ExperiencesRound03/Package.swift` (15 lines), so the
  Aurora Geode entries are now `:95` (product) and `:129 … 137` (targets; analyze A14), and its scene suites now run
  in group c's `PhotonOrchard` filter; its T-023 … T-040 are open, its `ci.yml` move (T-024) and mirrors (T-025) not
  started, and its A7 is in force since its T-021 (analyze A1, A6). `ci.yml` is unchanged since `d8af791d7`.

## 1. Compile trial at plan (2026-12-26; scratch, not evidence)

Unlike R03-G22-02 (compiled only at tasks), this plan compiled the two new Core files. A scratch package held copies
of `Packages/VisualCore` (without `.build`) and of the module's four sources and six test files, as targets named
`AuroraGeodeCore` and `AuroraGeodeCoreTests` with VisualCore by path; no `External` link was needed for this trimmed
form (VisualCore has no binary target). Results:

- `swift build --build-tests`: complete in 26.0 s; drafts of `AuroraGeodeSolver.swift` and `AuroraGeodeReplay.swift`
  with every public and internal declaration of contracts/solver.md compiled with no signature change.
- `check_public_api.py --packages` (a copy of the script, on copies of `Core`): 110 before, "public declarations: 140;
  undocumented: 0" after (30 new lines, as the model's `api.py` predicts).
- The 70 committed tests passed with the new files compiled in (38.879 s under a load average near 40).
- Values reproduced from the model by trial tests: the 12 non-seeded small levels' rows (verdict, edits, solutions,
  work, certificate size and dead ends by constraint, target, contrast, proven count; verify true on the 6 fitting
  unflagged solved levels, false on cx-detour and cx-flag); the 13 budget boundaries; the 11 refusals; locked from
  `5.1/5,2.2/0` (3 edits, work 250); the trivial fx-small start (work 794); the 6 tampered certificates and an empty
  one (`incomplete`); the data-only fingerprints `4d617598…`, `f82980bb…`, `6ee0d60d…`, `3f91b099…`; the 24-action
  replay list with all 11 reasons and cues; the digests `daf06bf5…`, `07363ab5…`, `8eafab8e…`, `0dfb5c23…`; fx-small's
  contrast commit `failedCommit:dark:2.0`; wide `undecided(work: 10000)`; worst `unsolvable`, work 425,745, certificate
  nil. The trial levels were built from the model's data; the 12 seeded levels were not built in Swift.
- Tampered witnesses (spec §Edge cases, amendment P2): dropping the last edit reaches `2.2/3,2.1/5` (verify false);
  target `3.1/0,2.1/5` judges `dark:2.0` (false); the order s0 turn 3, s0 step 5, s0 step 7, s1 step 4 is refused by
  the puzzle replay (s0's step 7 targets `3.1`, still s1's point; false); the orders s1 step 4 first and s0 turn 3,
  s1 step 4, s0 step 5, s0 step 7 reach the target and verify true.

T-002 at tasks repeats the compile with the agents' test-side fixture API (contracts/solver.md §Tests) before any agent
drafts; this plan-time trial covers the two Core files only.

T-002 at implement (2026-12-26; scratch, not evidence; the tests are). Copy's form: the R03-G22-02 form, a scratch
copy outside the repository of `Packages/ExperiencesRound03`, `Packages/VisualCore` and `Packages/VisualCoreRendering`
at HEAD `67f2a5559` (no foreign uncommitted file under `Packages`), each without `.build`, with a link `External` beside
`Packages` to the repository's `External`. Added in the copy: `AuroraGeodeSolver.swift` and `AuroraGeodeReplay.swift`
with every public, internal and private declaration of contracts/solver.md (bodies as its §Behaviour), and the test
files `AuroraGeodeSolverTests.swift` (C's fixture API: `AuroraGeodeModelRow`, `AuroraGeodeSolverFixtures`, the 23 test
names, the internal call forms of `searched`, `contrast` and `action(_:in:tick:)`), `AuroraGeodeSolverWorstTests.swift`
(the two test names; the `ContinuousClock` call through `AuroraGeodeSolverProbeTests.milliseconds(_:)`),
`AuroraGeodeReplayTests.swift` (`AuroraGeodeReplayScript`, `pinnedReplayDigest` = "RECORD", the 12 test names, every
public replay form), `AuroraGeodeSolverProbeTests.swift` (`milliseconds(_ duration: Duration) -> Int64`, the 3 test
names) and a compile-only file calling every committed fixture form of the frozen list once (never installed).

- `timeout 540 swift build --build-tests` in the copy's `Packages/ExperiencesRound03`: the first pass (cold, the whole
  round-three package, load average near 170 from other projects) reached the 540 s limit after compiling
  `AuroraGeodeCore` and `AuroraGeodeCoreTests` without a contract error; the incremental continuation stopped on one
  stub error in test code (a bare `.dark` for `AuroraGeodeJudgement.dark(facet:band:)` in the scratch stub,
  not a contract line); after that fix "Build complete!" in 31.88 s, 0 errors, no warning in an Aurora Geode file.
- `check_public_api.py --packages <copy>/Packages/ExperiencesRound03/AuroraGeode --baseline <copy>/x.txt --update`
  (a copy of the script beside the copy, run from the copy root): "public declarations: 140; undocumented: 0" (110 on
  the committed module, 30 new lines).
- No signature change of contracts/solver.md; the frozen list handed to the agents (T-003) is the compiled one. One
  presentational difference recorded: the compiled replay suite reads `@Suite struct AuroraGeodeReplayTests {` (the
  contract's first line omits the attribute, as for the other three suites).

Installed (T-018, 2026-12-26; the solver commit `0135a624e`): the agents' six files built with no compile fix (`build`
exit 0, 8.5 s), every cross-agent reference matched its declaration, and the installed files carry every first line of
contracts/solver.md unchanged (`documented-decls` 140, undocumented 0). The four test files carry `@Suite` on each suite
(the contract now shows it) and import `Foundation` besides `Testing`.

## Measurements (scratch, debug, host; the worst level and test costs)

Machine: 18 cores, heavily loaded by another repository's test processes throughout (one-minute load average 23 …
49). The committed bundle ran 2.78 times slower than in `R03-G22-02.ci-mirror-c`'s log (38.879 s against 13.998 s).

| Run | Load | Result | Wall | User CPU |
|---|---|---|---|---|
| worst, default budget, alone | 23.4 | `unsolvable`, work 425,745, certificate nil | 114,834 ms | 70.48 s (process) |
| worst, default budget, beside other trial suites | 42.4 | same | 155,894 ms | — |
| worst, budget 100,000, alone (rejected) | 24.9 | `undecided(work: 100000)` | 29,630 ms | — |
| worst, budget 10,000, alone | 24.9 | `undecided(work: 10000)` | 4,726 ms | — |
| worst, budget 100,000, beside (rejected) | 42.4 | `undecided(work: 100000)` | 35,272 ms | — |
| wide, budget 10,000, beside | 42.4 | `undecided(work: 10000)` | 7,924 ms | — |
| fx-small, default budget | 42.4 | `solved`, work 2,366 | 209 ms | — |
| cx-detour, default budget | 42.4 | `solved`, work 3,413 | 1,135 ms | — |
| plain count, 12 levels (22,792 boards) | 38.7 | 17 solving | 920 ms | — |
| plain reach, 12 levels | 38.7 | 22,752 reached | 1,946 ms | — |
| full vectors, 12 levels (26,672) | 38.7 | `firstViolation` and `physicalJudge` each | 12,966 ms | — |

- **Per node.** 70.48 s / 425,745 ≈ 0.17 ms of CPU per enumeration node in a debug build, mostly the committed
  `violations`' `interior` scan (`AuroraGeodeCrystal.swift:558`, `:137 … 147`: up to 121 lattice points against 4 … 8
  facets per call). Neither R03-G23-01's files nor a memo may change it here (FR-R03G2302-002, -013; clarify Q13).
- **Unloaded estimates.** The default search: about 70 s of CPU, about 41 s scaled to the R03-G22-02 mirror's load
  (114.8 s / 2.78). The 10,000 search (the fallback test): about 1.7 s scaled (4,726 ms / 2.78). The rejected 100,000
  search: about 11 s scaled (29.6 s / 2.78).
- **Full-vector sweep.** 38,232 vectors (24 levels) ≈ 12,966 ms × 38,232 / 26,672 ≈ 18.6 s at a load near 39, about
  7 s at normal load; it runs in one test of the solver suite, in parallel with the others.

## Model (commands)

All in `.autonomy/private/lead-scripts/g2302` (git-ignored); copy the folder and run from the copy:

- `VC_REPO=<repo> python3 run_all.py` — pins, report, sound, cx, replay and api in order; prediction digest
  `f5a7c8a392427d77adc138f840c524682da192a3830e19d9d9de6680b7a1a29d` (re-run from a copy for this plan on
  2026-12-26: equal; 169 lines, about 5 s). `run_all.txt` holds a reference output.
- `python3 pins.py` — "pins equal 27 of 27" and the ten fixed levels valid.
- `python3 report.py` — the 25-row table (24 small levels and worst), the seeded data, the fingerprints, the
  boundaries, the refusals, wide's arithmetic, the two-free-source bound, the tampered certificates and the validator
  counts.
- `python3 sound.py` — 38,232 full vectors agree, 4,392 proper prefixes sound.
- `python3 cx.py` — the three counterexamples; `python3 replay.py` — the 24-action list and the four digests;
  `python3 api.py` — 110 → 140.

The model was not extended for this plan. One query was run against its modules (not added): 17 of the 24 small
levels are solved and on all 17 the contrast is the first listed move; the 8 contrast-commit levels are fx-small,
solo, locked, plain, bevels, sf-03, sf-06 and sf-09 (amendment P3).

## Decisions

- **S1 No lift (spec clarify Q2; ADR-style record).** Context: both steps are committed and shared
  (`ProductSearch.run`, `PuzzleShortestPath.search`); Wavefront Weaver composes the same pair
  (`WavefrontWeaverSolver.swift:136 … 200`). Decision: no VisualCore change; the about 40 lines of typed glue stay in
  `AuroraGeodeCore`. Consequences: no API line, no lift test, no lift window, no SwiftPM cache-key change on CI.
  Alternatives: a generic two-step verdict helper in VisualCoreSimulation (rejected at specify: a VisualCore change
  for a mapping of types).
- **S2 Enumeration (clarify Q1, Q2, Q13).** `ProductSearch.run(domainSizes: domainSizes(level), budget:, keepLimit:
  65,536, violated: { firstViolation(level, prefix: $0) }, onSolution: { _ in })`. No memo and no start values (the
  enumeration reads no start). Work = nodes = 1 + Σ L_q · (8 + 8n) (spec §Budget versus levels).
- **S3 Walk over the public puzzle (clarify answer 2 of the clarify session).** `PuzzleShortestPath.search(puzzle, from:
  origin, budget: rest, isGoal: { puzzle.isSolved($0) })` with `puzzle = AuroraGeodePuzzle(level:)`; no packed
  adapter. Memory per discovered setting about 0.2 KB (an array of at most 4 sources plus the shared table's slots),
  so at most about 83 MB for the 414,720 boards of the largest two-free-source level; in the tests at most 1,573
  settings (fx-small).
- **S4 Board rule (clarify Q8).** `AuroraGeodePuzzle.isBoard(_:)` in a `public` extension inside the solver file:
  exactly `sourceCount` sources; every aim 0 ..< `compassCount`; every point `AuroraGeodeCrystal.isInterior`; points
  pairwise distinct; every locked index equal to its stored source (an index outside the stored list is skipped, never
  a trap). Cost O(n² + n · facets). The budget is checked before it.
- **S5 Work, budget, results (clarify Q4, Q7).** `defaultBudget` 1,000,000, `maxBudget` 100,000,000,
  `certificateLimit` 65,536. Order: shared refusal `.budget` → `.budget(budget)`, any other → `undecided(work: 0)`;
  unfinished → `undecided(work:)`; no solution → `unsolvable`; rest 0 → `undecided(work: searchWork)` without a walk; a
  refusal of the walk (rest below 1, excluded) → `undecided(work: searchWork)`; `found` with no moves → `trivial`,
  else `solved` (target re-judged by `physicalJudge`, else `undecided(work: searchWork + explored)`); `exhausted` →
  `stranded`; `unfinished` → `undecided(work: searchWork + explored)`.
- **S6 Contrast (clarify Q6).** `PuzzleContrast.first(AuroraGeodePuzzle(level:), from: target)` with the physical
  judgement when not `solved`; at most 60 judgements; not counted as work.
- **S7 Certificate checker (clarify Q5).** Domain sizes equal to `domainSizes(level)` first (`.size` before any entry),
  then `RefutationChecker.verify` with `violates(level, prefix:, constraint:)` (a prefix longer than the variables is
  refused by the closure) and, for solutions, `setting(level, values:)` non-nil and `firstViolation` nil. Never the
  solver or `judge`.
- **S8 Witness checker and actions (clarify Q10, FR-R03G2302-009).** As Wavefront Weaver's `verify`
  (`WavefrontWeaverReplay.swift:92 … 108`), in order: board, physical judgement, `moveCount == moves.count` (a
  structural guard: `moveCount` is computed from `moves`, so it never fails; kept for the shape of R03-G18-02), the
  puzzle replay from the level's start, the action count, the play. `actions(for:in:)`: edit i →
  `.turn(source: id, aim: d, tick: i + 1)` or `.step(source: id, direction: d, tick: i + 1)`, then `.commit(tick: n +
  1)`; a nil id gives `[]`.
- **S9 Replay, RECORD and probe (clarify Q11, §Lessons).** `PuzzleReplay.digest` over a fresh
  `AuroraGeodePlay(level:)`; the 24-action list on `r03-g23-locked`; `static let pinnedReplayDigest: String =
  "RECORD"` read by the non-failing helper `replayDigestIsPinned`, which prints `PROBE replay-digest <hex>` and
  passes until two agreeing exit-0 host runs (lines matching `^PROBE replay-digest [0-9a-f]{64}$`), then compares;
  never `checkPin` (it records an Issue, `AuroraGeodeTestFixtures.swift:40`). The non-failing suite
  `AuroraGeodeSolverProbeTests` prints six lines; the worst suite prints `worst-ms` and `worst-work`. Both suites
  convert durations through one helper, `AuroraGeodeSolverProbeTests.milliseconds(_ duration: Duration) -> Int64`
  (whole milliseconds, truncated; R03-G22-02's executed form; analyze A3), in the contract and the frozen list.
- **S10 Observation without a public counter.** An internal `searched(_:start:budget:)` returns the result, the sizes,
  the enumeration outcome, the walk outcome and the walk's budget (nil where a step did not run); `solve` forwards to
  it. Tests read it through `@testable import` for impossible-state rows 1, 2 and 11.
- **S11 Fixtures (spec §Model predictions).** The data-only levels (`r03-g23-cx-boxed`, `r03-g23-cx-detour` with a
  budget parameter, `r03-g23-cx-flag`, `r03-g23-worst`) and the 12 seeded levels as Swift literals in
  `AuroraGeodeSolverFixtures`; the expected rows a loop-parsed table (CI type-check lesson); plain counts through
  `AuroraGeodeFixtures.allSettings` and `AuroraGeodeReference.judgeText` (physical), plain reach through
  `AuroraGeodeReference.reachable`; never a second enumeration in the new Core files.
- **S12 The worst level and the clarify fallback (clarify answer 3 of the clarify session; amendment P1).** Measured
  (§Measurements): 114.8 s for the default-budget search alone in a host debug build, 155.9 s beside other suites, about
  70 s of CPU and about 41 s scaled to the last mirror's load, every figure above the 25 s line. **Decision: the
  fallback applies.** `AuroraGeodeSolverWorstTests` runs one search at budget 10,000 (`undecided(work: 10000)`; 4,726 ms
  alone in the loaded scratch build, about 1.7 s scaled) and bounds the 425,745 row by arithmetic: nodes 1 + 8 + 8 · 81
  + 8 · 81 · (8 + 8 · 81) = 425,745 (every prefix live: no band strays, so the root, 8 aims, 648 placements of s0, 5,184
  aims and 419,904 placements of s1), 419,904 certificate entries above 65,536 (so nil; 1 + 8 + 648 + 5,184 + 419,904 =
  425,745), 414,720 boards, bound 840,465 below the default budget. Recorded as a dated spec amendment (P1). Budget
  100,000 (the clarify answer's figure) was measured at 29.6 s alone and 35.3 s beside and rejected by the lead on
  2026-12-26: it sits at the 30 s class line and CI runners are about 3x slower, so it would cost group a's mirror 30 …
  90 s; 10,000 keeps the same `undecided` shape (work = budget).
- **S13 Wide at 10,000.** `r03-g23-wide` is searched at budget 10,000 (`undecided(work: 10000)`; 7.9 s beside other
  suites under load) in `wideLevelIsUndecidedAtTenThousand` and the probe only; `sharedStepsNeverRefuseBeyondTheBudget`
  reads it through `searched` at budget 1,000 (`undecided(work: 1000)` by the shared budget rule, `search` non-nil and
  unfinished, `ProductRefutation.swift:132`) and `levelStartsAreNeverTrivial` judges its start without a search
  (analyze A10). Its 397,550,497 nodes = 1 + 592 · (1 + 89 + 7,764 + 663,684) are arithmetic from the model's
  live-prefix counts, asserted as literals.
- **S14 The group move (clarify answer 1 of the clarify session; FR-R03G2302-014; amendments P4, P5).** One edit of
  `ci.yml` in its own commit, right after the solver commit (so `ci-move` shows `ci.yml` alone):
  `AuroraGeode|SnowflakeFoundry|GeodeLocksmith` removed from group c's filter (`:312`) and appended to group a's
  (`:292`), with a dated comment directly above `:291` (below R03-G17-04's comment if it landed first). `git` shows two
  hunks (the filters are 20 lines apart). Order: `ci-mirror-a-before` (group a's committed filter, alone, before the
  edit), the solver commit, the `ci.yml` commit, `ci-move`, then `ci-mirror-c` and `ci-mirror-a` from the committed
  filters, each alone. Estimates: group c 455.12 − 26.8 ≈ 428 s (about 360 … 380 s if R03-G17-04 moved `PhotonOrchard`
  first); group a 244.41 + 26.8 + the Aurora Geode bundle's rise (its slowest suite the solver suite's full-vector
  sweep, about 7 … 19 s, against 14.0 s; the worst suite about 1.7 … 4.7 s) ≈ 271 … 276 s, plus Photon Orchard's suites
  if it moved first (R03-G17-04 estimates group a 300 … 320 s with it), so about 330 … 350 s. Rules: above 432 s a
  warning is recorded; past 459 s group a's heaviest game moves to group d if `ci-mirror-d` stays under 432 s, else to a
  new group e (R03-G17-04's rule, its T-025). Coordination: one writer of `ci.yml` at a time; whichever gate edits
  second re-reads the committed filters and runs `ci-mirror-a` with both moves; no group-c mirror of this gate inside
  R03-G17-04's install window (its A7). Update at analyze (A1): R03-G17-04's scene commit `c1b2ce99d` put its scene
  suites into group c's `PhotonOrchard` filter and its A7 is in force since its T-021, so this gate's move and mirrors
  follow R03-G17-04's T-024 … T-025, and the estimates are the ones after its move: group c about 340 … 390 s (its
  estimate 367 … 415 s less 26.8 s; 9 names), group a about 330 … 350 s (8 names). The move's dated comment names
  `ci-mirror-a-before`'s seconds and R03-G17-04's `ci-mirror-a` seconds (the last group-a measurement before this
  move).
- **S15 Scoped VisualCore guard.** `vc-unchanged` compares VisualCoreMath, VisualCoreParameters, VisualCoreSimulation
  and their three test targets with the specify commit `25951945f` (FR-R03G2302-013); R03-G17-04's VisualCoreScenes
  lift does not fail it.
- **S16 Reference chunks.** `reference-1` and `reference-2` run, each alone, as every round-three solver gate did; rule
  13 asks none without a VisualCore change (spec §Lessons).
- **S17 Test cost.** The solver suite's heavy tests are the full-vector sweep (about 7 … 19 s) and the 24 solves
  (14,655 work units in all by the model's rows, a few seconds); the plain count and reach cost about 1.5 … 3 s for
  all 24 levels. Tests of a suite run in parallel, so the solver suite ends near its slowest test, the full-vector
  sweep, which is the slowest of the bundle; the worst suite (S12) runs one 10,000-node search, about 1.7 … 4.7 s.

## Tuning

Written at implement and completed at T-R03G2302-032 (2026-12-26): which model values held on the first run; the
pinned digest against the model's `daf06bf5…`; the variant (`07363ab5…`), empty (`8eafab8e…`) and witness
(`0dfb5c23…`) digests; each new suite's printed duration; `PROBE fx-small-ms`, `wide-ms`, `wide-work` (10,000),
`worst-ms`, `worst-work` (10,000 under the fallback); the worst suite's printed duration; `documented-decls` against
140; `api`; the 30 s line; the certificate and walk memory by arithmetic; `ci-mirror-a-before`, `ci-mirror-c` and
`ci-mirror-a` against S14's estimates; the eleven cannot-fire rows; the CI run ids (`ci-read` records them at T-028).

Implement round 1 (2026-12-26):

- Agents B, C and D drafted against the frozen list of T-002; the install built with no fix (`build` exit 0).
- Every model value held on the first run (`host-core`): the 24 rows, the 13 budget boundaries, the 11 refusals, the
  16 fingerprints, the three counterexamples (cx-boxed 72 entries and 8 reachable settings, cx-detour 667 settings
  within 3 edits, cx-flag certified count 0) and every replay digest. No value was traced or re-pinned.
- Pin: `host-core` and `host-core-r2` printed the same `PROBE replay-digest daf06bf5…`, equal to the model's
  (`daf06bf548e0a05f75d1390edb2b4f2c828ec817bf1fbb5585e1747d4c77edaa`); pinned; `host-core-r3` 110 tests in 9 suites
  (18.5 s) compared it, and so did `probe`, `core-27`, `core-26` and `ci-mirror-a`. Variant `07363ab5…`, empty
  `8eafab8e…` and witness `0dfb5c23…` equal the model's: the replay suite prints each beside the model value with
  "agrees" in all five 110-test logs (`host-core` ×3, `core-27`, `core-26`); none is pinned.
- Suite times in `host-core-r3` (suites run in parallel, so these are end times): `AuroraGeodeSolverTests` 15.8 s,
  `AuroraGeodeReplayTests` 8.2 s, `AuroraGeodeSolverWorstTests` and `AuroraGeodeSolverProbeTests` 7.6 s; in
  `host-core` 15.9, 8.2, 7.9 and 7.9 s, in `host-core-r2` 15.8, 8.3, 7.9 and 11.0 s; on `sim-27.2` 17.6, 9.5, 9.2 and
  9.2 s, on `sim-26.5` 17.7, 9.9, 9.9 and 12.9 s; in `ci-mirror-a` 14.2, 8.6, 9.7 and 8.0 s. The slowest class of the
  target stays R03-G23-01's `AuroraGeodeCrystalTests` (18.4 … 18.8 s on the host).
- The 30 s line: no class passed 30 s in any log, so the full-vector sweep was not split and no `host-core-rN` beyond
  the planned three ran.
- `probe` (the two suites alone, 5 tests in 2 suites, 2.8 s): fx-small-ms 159, wide-ms 2,771 and wide-work 10,000,
  worst-ms 1,516 and worst-work 10,000 (the fallback budget). In the parallel 110-test runs: fx-small-ms 441, 505, 442,
  wide-ms 7,819, 7,281, 7,628 and worst-ms 3,694, 3,639, 3,621 (`host-core`, `-r2`, `-r3`); 498 / 535, 9,183 / 9,019
  and 4,502 / 4,853 on `sim-27.2` / `sim-26.5`; 544, 7,984 and 3,582 in `ci-mirror-a`. Plan estimated the worst
  search at about 1.7 s unloaded and 4.7 s loaded (S12); the printed range is 1.5 … 4.9 s.
- `documented-decls` 140, undocumented 0 (as T-002 predicted); `documented-api` exit 0; `type-check-scan` exit 0 with
  no long-expression warning in an Aurora Geode file; `api` "public declarations: 6513", PASS, no line from this gate
  (6513 since R03-G17-04's `c5bd6e3c7`); `vc-unchanged` and `g2301-unchanged` empty.
- Memory by arithmetic (plan §Memory budget): the largest kept certificate in the tests is cx-detour's 1,741 entries
  of at most 4 values (about 0.26 MB at 150 bytes an entry); the largest walk is fx-small's 1,573 discovered settings
  (about 0.3 MB at 0.2 KB a setting); the worst and wide searches at 10,000 and wide's at 1,000 stop unfinished, keep
  no certificate and never walk. The plain count and reach of the tests hold at most 5,760 settings of one level.
- Wording (agent C): at budget 89 cx-boxed is stranded with reachable equal to the rest (89 − 81 = 8); the shared
  walk returns `exhausted(8)` when exactly the budget's states fill the queue, so the invariant is reachable ≤ rest,
  which the test asserts (88 undecided, 89 stranded, default budget reachable 8 below the rest).
- Reasons that cannot fire (plan rows 1 … 11), each asserted by a test that passed once in `host-core-r3`: rows 1
  and 2 `sharedStepsNeverRefuseBeyondTheBudget` (24 small levels and wide; fx-small at 793), row 3
  `everyTargetIsSolvedPhysically` (17 solved small levels), row 4 `levelStartsAreNeverTrivial`, row 5
  `contrastCommitGivesTheContrastReason`, row 6 `witnessesNeverEditALockedSourceAndReplay`, row 7
  `everyWitnessListsItsActionsAndVerifies` (n + 1 actions), rows 8 and 9 `certificateEntriesStayInsideTheDomains`,
  row 10 `defaultBudgetDecidesTwoFreeSources` (worst by arithmetic, 425,745), row 11 `strandedIsNeverABudgetStop`
  (cx-boxed at 88 and 89).
- Ordering note: the solver commit 0135a624e was pushed before the move commit (§Commits wanted them together). CI
  then runs the new suites in group c, which already held Aurora Geode; the local suite time (18.5 s) keeps group
  c's mirror (343.8 s at `R03-G17-04.ci-mirror-c`) under 432 s until the move.
- Group move (commit bfb3a760a, `ci.yml` alone; `-U0` shows three hunks, the comment and group a's filter being split
  by the unchanged `- group: a` line): on the final tree `ci-mirror-c` (9 names, line 316) took 350.2 s and
  `ci-mirror-a` (8 names with `PhotonOrchard`, line 296) 379.7 s, both under 432 s; the new suites in group a's log:
  `AuroraGeodeSolverTests` 14.2 s, `AuroraGeodeSolverWorstTests` 9.7 s, `AuroraGeodeReplayTests` 8.6 s,
  `AuroraGeodeSolverProbeTests` 8.0 s. A contract-compile agent of R03-G16-05 built in a scratch copy during part of
  `ci-mirror-c` (load average 3 to 11), so that figure may be slightly high.
- Against S14's estimates (after analyze A1): `ci-mirror-a-before` 276.3 s with 5 names (`PhotonOrchard` already in
  group a; S14's 4-name estimate base was 244.41 s); `ci-mirror-c` 350.2 s inside the estimate 340 … 390 s;
  `ci-mirror-a` 379.7 s, 29.7 s above the estimate 330 … 350 s and under the 432 s warning line. In `ci-mirror-a` the
  three moved bundles took 19.6 s (Aurora Geode, 110 tests), 10.3 s (Snowflake Foundry, 71) and 1.8 s (Geode
  Locksmith, 70), 31.7 s together, against S14's 26.8 s; the ten bundles present in both group-a runs took 335.7 s
  against 267.8 s in `ci-mirror-a-before` (sums of their "Test run … passed after" lines; Photon Orchard's 31-test
  bundle 82.7 s against 52.7 s).
- CI runs (`gh run list --workflow ci --limit 6`, read 2026-12-26 at 09:35 UTC): `51924954985` for the solver commit
  `0135a624e`: queued; its job `round03-host-tests (a, …)` (the 5-name filter before the move) completed `success`
  (09:10:43 … 09:34:59 UTC), `checks` `success`, group d, `app-build` and `simulator-build` in progress, group b,
  group c, `host-tests` and the round-two groups queued. `51926387501` for `5a18785ff` (the first push that carried
  the move commit `bfb3a760a`; no run lists `bfb3a760a` as its head): cancelled after 3 min 17 s; `51926748111` for
  `03a637630`: cancelled after 19 min 36 s; `gh run view --json jobs` lists no job for either. `51928864961` for
  `8a1fcf358` (R03-G17-04 reconcile and this gate's script tests): pending. No completed run of a commit after the
  move exists yet; T-028 (`ci-read`) records the first one and its group a and group c job minutes.
- Converge round 1 (T-R03G2302-038, 2026-12-26): `certificatesProveTheirCounts` now also asserts the dead ends per
  constraint (0, 1, 2) of the 15 certificates whose model row lists them, with dead ends + solutions = entries in each
  row; `tamperedWitnessesDoNotVerify` adds a fourth copy, target `3.1/3,3.1/5` (both sources on 3.1, `isBoard`
  false), which `verify` refuses at step 1. Every value held on the first run. Counts unchanged (23 / 2 / 12 / 3, 110
  tests in 9 suites); `host-core-r5` 20.0 s with the pin `daf06bf5…` printed again, `type-check-scan-r2` no
  long-expression warning in an Aurora Geode file, `build-r3` and `documented-api-r3` exit 0.
