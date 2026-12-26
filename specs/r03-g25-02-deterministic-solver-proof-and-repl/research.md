# Research: R03-G25-02 — Geode Locksmith solver, proof and replay

## 0. Read-only audit (2026-12-26, at HEAD `561d3e0fe`; the clarify commit `4012a4f6b`)

- `GeodeLocksmithCore` (R03-G25-01, pass; sealed and recorded by `1f7d07319`; implement and last commit under
  `GeodeLocksmith/` `a59f998c5`) holds `GeodeLocksmithLevel.swift` (454 lines), `GeodeLocksmithGeode.swift` (470),
  `GeodeLocksmithPlay.swift` (330) and `GeodeLocksmithPuzzle.swift` (58); `CoreTests` holds
  `GeodeLocksmithTestFixtures.swift` (337), `GeodeLocksmithCounterexampleTests.swift` (695),
  `GeodeLocksmithGeodeTests.swift` (1,004), `GeodeLocksmithLevelTests.swift` (685), `GeodeLocksmithPlayTests.swift`
  (997) and `GeodeLocksmithPuzzleTests.swift` (497): 70 `@Test` functions in 5 suites (Counterexample 12, Geode 17,
  Level 16, Play 19, Puzzle 6) and 29 pinned values. No solver, replay or board rule. `git diff --stat a59f998c5 --
  Packages/ExperiencesRound03/GeodeLocksmith` and `git diff --stat 4012a4f6b HEAD --` over the module,
  `Packages/VisualCore/Sources/VisualCoreSimulation`, `Packages/VisualCore/Sources/VisualCoreMath` and `.github` are
  empty (the one commit since clarify, `561d3e0fe`, is R03-G16-05's Color Vaults experience).
- `GeodeLocksmithPuzzle` (`GeodeLocksmithPuzzle.swift:18`): `State` = `GeodeLocksmithState` (`:20`), `Move` =
  `GeodeLocksmithEdit` (`:23`), `rulesID` `r03-g25-geode-locksmith` (`:26`), `level` (`:29`), `start` (the level's
  `startState`, `:37`), `moves(in:)` (`:42`, = `GeodeLocksmithGeode.moves`: free rings inside out +1 then −1, the
  normal +1 then −1, the offset +1 then −1 where it stays in −R … R; at most 10), `apply(_:to:)` (`:49`, =
  `applied`), `isSolved(_:)` (`:55`, `physicalJudge` is `solved`).
- `GeodeLocksmithGeode` (`GeodeLocksmithGeode.swift:71`): `onCutSide` `:98`, `judge` `:137` (`impossible` on a
  flagged level), `physicalJudge` `:147` (never `impossible`), `moves` `:157`, `applied` `:176`, `constraintCount`
  `:196` (2), `domainSizes` `:203` ([6, 2R + 1, then 6 per free ring]), `state(_:values:)` `:214` (nil unless one value
  per variable inside its domain; offset = index − R; locked rings keep their stored turns), `firstViolation(_:prefix:)`
  `:231`, `violates(_:prefix:constraint:)` `:241` (false outside 0 ..< 2), `ringID` `:247` (`g1` … `gR`),
  `ring(id:rings:)` `:256`, `readoutHash` `:274`, `judgementDigest` `:283`; the internal `inside` `:354`,
  `isWellFormed` `:395` and `violations` `:403 … 446` (a prefix too long or holding a value outside its domain violates
  nothing, `:406 … 409`; prefixes of length 0 and 1 violate nothing, `:410 … 411`; 0 a target cell surely missing,
  1 a crystal surely in the key outside the target). Header: the cut `:10 … 15`, malformed states read without
  trapping `:21 … 25`, the constraint form exact on full vectors `:27 … 34`.
- `GeodeLocksmithLevel.swift`: `GeodeLocksmithError` `:38` (`reasonCode` "r3-g25." + code, `:85`),
  `GeodeLocksmithState` `:94` (unchecked, doc `:88 … 93`; `line` `:111`), `GeodeLocksmithEdit` `:122` (`turnRing(ring:
  step:)`, `turnCut(step:)`, `shiftCut(step:)`), `GeodeLocksmithJudgement` `:134` (`canonicalText` `:146`),
  `GeodeLocksmithLevel` `:166` with `minRings` 2 `:170`, `maxRings` 3 `:172`, `turnCount` 6 `:174`, `normalCount` 6
  `:176`, `maxCells` 36 `:178`, `maxBudget` 40 `:180`, `digestLimit` 9,072 `:182`; the initializer `:218 … 220`
  refuses a level whose start solves (`startSolved`, `:243 … 247`) and does not check `certifiedImpossible` (`:19 …
  20`); `fingerprint` `:307`, `freeRings` `:356`, `startState` `:363`.
- `GeodeLocksmithPlay` (`GeodeLocksmithPlay.swift:121`): `Outcome` `:123` (`canonicalText` `:147`), `state`, `edits`,
  `outcome`, `fingerprint` `:200` (level fingerprint, state line, edits and outcome text; never the tick or the undo
  and redo lists), `apply(_:) -> Result<Outcome, ActionRejected>` `:216`; the commit judges with `judge`, so a flagged
  level ends `impossible` (`committedOutcome`, `:294 … 301`); an edit past the budget is refused `budgetExhausted`
  (`:311`). `GeodeLocksmithAction` `:31`: `turnRing(ring:step:tick:)`, `turnCut(step:tick:)`, `shiftCut(step:tick:)`,
  `undo`, `redo`, `restart`, `commit`. Nine refusal reasons with cues (`ActionRejected`, `:57 … 116`; reasons `:59 …
  78`, cues `shakeRing`, `lockRing`, `bumpCut`, `flashBudget`, `none` `:81 … 104`).
- `GeodeLocksmithTestFixtures.swift`: `checkPin` `:30` (records an Issue on "RECORD", `:34`),
  `GeodeLocksmithFixtures` `:40` (`columns` `:46`, `cells` `:57`, `level(_:rings:crystals:start:locked:target:budget:
  certified:)` `:70`, the ten levels `:85 … 155`, `all` `:158`, `variant` `:165`, `allStates` `:179`, `state` `:211`),
  `GeodeLocksmithLCG` `:224` (`init(seed:)` `:229`, `next(below:)` `:234`), `GeodeLocksmithPlain` `:244` (`placed`
  `:283`, `key` `:309`, `judgeText` `:324`).
- VisualCore (unchanged; the last change under VisualCoreMath, VisualCoreParameters and VisualCoreSimulation is
  `73db5de29`, R03-G21-02's lift; the last change under `Packages/VisualCore` is `d03dc8474`, R03-G16-05's lift, in
  VisualCoreRendering and VisualCoreShaderSource): `CheapestDialSearch.swift`: `CheapestDialOutcome` `:14`
  (`Sendable`, not `Equatable`), the rings-and-lines overload `:68` (body `:70 … 81`: nil for malformed dials through
  `RingTurns.costRows(from:sizes:wraps:)`, then `ProductSearch.run` with every solution recorded into
  `CheapestSolution`, then `RingTurns.steps(from:to:sizes:wraps:)`), the unit-cost overload `:106`.
  `RingTurns.swift` (VisualCoreMath): `costRows(from:sizes:wraps:)` `:173` (nil unless equal lengths, sizes ≥ 1 and
  starts inside), `steps(from:to:sizes:wraps:)` `:209` (doc `:197 … 208`: a ring tie at half a turn turns +1; a line
  moves monotonically). `ProductSearch` `ProductRefutation.swift:80` (`maxVariables` 64 `:82`, `run` `:104`),
  `ProductSearchError` `:44`, `ProductSearchOutcome` `:67`, `RefutationEntry` `:10`, `ProductRefutation` `:21`,
  `RefutationError` `:166`, `RefutationChecker` `:195` (`verify` `:211`), `CheapestSolution`
  (`CheapestSolution.swift:12`, `record` `:62`), `PuzzleContrast.first` (`PuzzleContrast.swift:22`),
  `PuzzleReplay.digest` (`PuzzleReplay.swift:24`)
  and `replayed` (`:49`), `PuzzleShortestPath.search` (`PuzzleShortestPath.swift:63`; `ShortestPathOutcome` `:27`;
  hash-seed independence `:117 … 118`), `FingerprintChain` (`FingerprintChain.swift:8`), `PuzzleValidator.certify`
  (`PuzzleValidator.swift:26`), `FairnessBudget` (`PuzzleRules.swift:53`), `PuzzleLevel` (`PuzzleLevel.swift:35`),
  `ReasonCodedError` (`ReasonCodedError.swift:8`).
- `python3 scripts/check_public_api.py` prints "public declarations: 6516; undocumented: 0" and PASS (2026-12-26).
  `check_public_api.py --packages Packages/ExperiencesRound03/GeodeLocksmith` without `--update` and with a baseline
  path that does not exist (so nothing is written) prints "public declarations: 102; undocumented: 0".
  `check_documented_api.py --sources Packages/ExperiencesRound03/GeodeLocksmith` passes with 21 VisualCore names.
- `.github/workflows/ci.yml`: `round03-host-tests`, `timeout-minutes: 45` `:286`; group a `:295`, its filter `:296`
  (8 names: `BesselFountain`, `GradientLocksmith`, `ColorAlchemySpires`, `HarmonicArchipelago`, `PhotonOrchard`,
  `AuroraGeode`, `SnowflakeFoundry`, `GeodeLocksmith`), the join comments `:291 … 294`. Last `ci.yml` commit
  `bfb3a760a` (R03-G23-02's move). Latest group a mirror: `R03-G23-02.ci-mirror-a`, 379.666 s, exit 0; its Geode
  Locksmith bundle "70 tests in 5 suites passed after 1.813 seconds", its Snowflake Foundry bundle 10.3 s (71 tests).
- Name freedom (whole-word `git grep -lw` under `Packages/`, no match, 2026-12-26): `GeodeLocksmithSolver`,
  `GeodeLocksmithSolverError`, `GeodeLocksmithSolverResult`, `GeodeLocksmithWitness`, `GeodeLocksmithContrast`,
  `GeodeLocksmithReplay`, `GeodeLocksmithSolverFixtures`, `GeodeLocksmithModelRow`, `GeodeLocksmithReplayScript`,
  `GeodeLocksmithSolverTests`, `GeodeLocksmithReplayTests`, `GeodeLocksmithSolverProbeTests`; `isBoard` and
  `pinnedReplayDigest` have no match in `GeodeLocksmith/`.
- Working tree at plan time: `README.md` modified by another gate; R03-G16-05's Color Vaults files and check records
  uncommitted; nothing under `Packages/ExperiencesRound03/GeodeLocksmith`, `Packages/VisualCore` or `.github`
  modified.

## 1. Compile trial at plan (2026-12-26; scratch, not evidence)

As at R03-G24-02, this plan compiled the two new Core files. A scratch copy outside the repository held
`Packages/VisualCore` (without `.build`) and `Packages/ExperiencesRound03/GeodeLocksmith`; the copy's round-three
manifest was replaced by a trimmed one with only `GeodeLocksmithCore` and `GeodeLocksmithCoreTests` and VisualCore by
path (the full manifest needs `VisualCoreRendering` and its binary targets). Added in the copy: drafts of
`GeodeLocksmithSolver.swift` and `GeodeLocksmithReplay.swift` with every public and internal declaration of
contracts/solver.md and full bodies (§Behaviour), and three trial suites (never installed, 7 tests) that build the 26
model levels, solve them, and check the rows, boundaries, refusals, replay digests, tampered certificates and
witnesses, contrast commits, the breadth-first oracle, `PuzzleValidator` agreement and the full sweeps. Load average
13 … 16 throughout (other runs of this machine). Results:

- `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests`: "Build complete!" (9.77 s), no
  error and no warning in a Geode Locksmith file; no signature of the contract changed.
- `check_public_api.py --root <copy> --packages Packages/ExperiencesRound03/GeodeLocksmith` (no `--update`): "public
  declarations: 131; undocumented: 0" (102 committed + 29, as the model's `api.py` predicts).
- `check_documented_api.py --sources <copy>/…/GeodeLocksmith`: PASS, 28 VisualCore names used (the committed 21 plus
  `CheapestDialOutcome`, `CheapestDialSearch`, `ProductRefutation`, `PuzzleContrast`, `PuzzleReplay`,
  `PuzzleShortestPath`, `RefutationError`), all documented.
- The type-check scan form (`--scratch-path` a fresh path, `-Xswiftc -Xfrontend -Xswiftc
  -warn-long-expression-type-checking=100`): "Build complete!"; one warning, in `VisualCoreMath/Matrix.swift:125`
  (648 ms), not in a Geode Locksmith file.
- The committed 70 tests passed with the new files compiled in (`--filter GeodeLocksmithCoreTests`: 77 tests in 7
  suites with the trial suites, 7.16 s; 75 in 6 without the sweep suite, 3.55 s).
- Every model value reproduced: the 26 rows (verdict, edits in order, changed entries, solutions, work, certificate
  size and dead ends per constraint, target, contrast, proven count, `verify`, flag) and the 16 fingerprints (data-only
  `74f00464…`, `b249cc15…`, `4beb07fb…`, `539d8d2e…`; seeded sd-01 `76778d49…` … sd-12 `0ba990a9…`); the 52 budget
  boundaries; the 10 refusals (each reason code `r3-g25.solver`) and the 3 accepted requests (locked from `10/2/0`
  solved by cut+ cut+, work 49; budget 1 `undecided(work: 1)`; budget 100,000,000 work 145); locked from `10/4/0`
  `trivial`, work 49, contrast g1+, `verify` false; the 8 tampered certificates with the model's reasons; the replay
  digests `ac62c557…`, `39a9eed1…`, `157f6a5d…` and the witness digest `26fc2c3c…` (4 actions); the 27-action list's 9
  refusals over 9 reasons, ending `solved`; the breadth-first oracle on 18 of 18 (same length, same target, discovered
  counts as spec §Model predictions); the 11 contrast commits (fx-small, solo, locked, plain, deep, wide, sd-04, sd-05,
  sd-06, sd-07, sd-12); `PuzzleValidator.certify` on the 9 levels (valid; explored 671, 133, 143, 980, 5,785, 8,094,
  201, 8,161, 7,315; shortest 4, 3, 3, 5, 5, 6, 4, 10, 9; one solved state, 2 shortest paths, branching 8, 6, 6, 8,
  10, 10, 8, 10, 10); the full-vector sweep (79,806 vectors, 0 disagreements, 41 solving states) and the prefix sweep
  (15,968 proper prefixes, 0 unsound); the reach walk (79,806 states); fx-small's tampered witnesses (the last edit
  dropped: false, `PuzzleReplay.replayed` reaches `42/2/1`; the target `53/2/1`: false, `missing:-1.1`; the first edit
  swapped to cut−: false, distance 4 equal, the replay reaching `43/0/1`); the lock-blind copy of `r03-g25-locked`
  (no lock) solved at `10/4/0` by cut+ cut+ g1+, work 91, 1 solution; the unit-cost overload on sd-02, sd-04 and
  sd-08 keeping `04/3/0`, `350/0/0` and `01/1/-1` (distances 6, 7, 5; 3 changed entries each); cx-flag searched with
  `judge` on full vectors: 0 solutions.

T-R03G2502-002 at implement repeats the compile with the agents' test-side fixture API (contracts/solver.md §Tests) and
a compile-only file calling every committed fixture form of the frozen list once, before any agent drafts.

- Repeated at implement (T-R03G2502-002, 2026-12-26; scratch, not evidence): the trimmed copy with the two Core
  sources (full §Behaviour bodies), C's fixture API (the frozen `GeodeLocksmithModelRow` line format and the 26
  `table` lines from data-model.md), D's `GeodeLocksmithReplayScript`, `ReplayLevels`, `pinnedReplayDigest`,
  `modelReplayDigest`, the probe's `milliseconds(_:)` and `work(_:)`, the 50 test names as empty `@Test` functions and
  a compile-only file calling every committed fixture form once: `timeout 540 swift build --build-tests` "Build
  complete!" (9.49 s), no warning or error; `check_public_api.py --root <copy>` "public declarations: 131;
  undocumented: 0"; no signature of the contract changed. The frozen name list for the briefs is the compiled one.
- Installed (T-R03G2502-019, 2026-12-26; evidence: the run-check logs): the five agent files, drafted against the T-002
  compiled contract, went in unchanged in their names and first lines; `build` exit 0 ("Build complete! (24.24 sec)", no
  warning, no compile fix); `documented-decls` "public declarations: 131; undocumented: 0" as the trial;
  `documented-api` PASS with 30 VisualCore names (the trial's 28 plus `FingerprintChain` and `ShortestPathOutcome`, both
  named by the installed tests); `type-check-scan` exit 0 with no warning at all (the trial's `Matrix.swift:125` warning
  did not appear); the trial suites were never installed, and `host-core` ran the 120 tests of the eight suites.

## Measurements (scratch, debug, host; load average 13 … 16; not evidence)

| Run | Result | Wall |
|---|---|---|
| fx-small, default budget | `solved`, work 145 | 5 ms |
| deep, default budget | `solved`, work 211 | 10 ms |
| worst, default budget | `unsolvable`, work 3,145, 2,622 entries | 949 ms |
| the 26 model rows, default budget | as the model; work 6,428 together | suite 3.5 s (with three other trial tests) |
| the 52 budget boundaries | as the model | not timed |
| full-vector sweep (79,806 states: `firstViolation`, `physicalJudge`, `GeodeLocksmithPlain.judgeText` each) and prefix sweep (15,968) | 0 disagreements | 5,953 ms |
| breadth-first reach of the 26 | 79,806 states | 2,686 ms |
| `PuzzleValidator.certify` on the 9 levels | all valid | 7 ms (locked) … 1,143 ms (wide) |
| the committed 70 tests plus 7 trial tests, one target run | 77 passed | 7.16 s |

- **Per node.** The worst level (30 crystals, an 18-cell target) cost about 0.3 ms per node in this run; no search of
  a valid level exceeds 10,885 nodes, so no search exceeds about 3 … 4 s even at that rate; there is no worst suite
  and no fallback.
- **The heaviest new test** is the full-vector sweep (solver test 22) with the prefix sweep (test 23), together about
  6 s alone under this load and about 10 … 15 s beside the other suites; under the 30 s line. If a host-core log shows
  a class above 30 s twice, the sweep splits into its own suite (conditional `host-core-rN`).

## Model (commands)

All in `.autonomy/private/lead-scripts/g2502` (git-ignored):

- `python3 .autonomy/private/lead-scripts/g2502/run_all.py` from the repository root — pins, seeded levels,
  constraint form, solver table, oracle, unit cost, contrasts, budget boundaries, refusals, worst case, validator
  explored counts, tampered certificates, replay, counterexamples, api; prediction digest
  `b0d6decd3e61d1a9d802a8cf98908a24b905df0e15119df0fb929714c430ec6e` (run twice for this plan on 2026-12-26: equal;
  about 10 s; 223 output lines). It writes `out.txt` beside itself.
- `rules.py` (the committed cut, placement, violations, judgement, readout text, judgement digest, moves, `applied`
  and play, transcribed), `levels.py` (the ten fixed and four data-only levels), `pins.py` (reproduces the 29
  R03-G25-01 pins before any prediction is used: "pins 29 reproduced 29"), `search.py` (transcriptions of the shared
  steps), `solver.py` (the proposed solver), `gen.py` (the 12 seeded levels, seed 2502, 17 draws), `api.py` (102 →
  131).

The model was not extended for this plan; no printed value changed.

## Decisions

Each decision is recorded as installed in the solver commit `3451c631e` (reconciled 2026-12-26, T-R03G2502-030);
`Solver` is `Core/GeodeLocksmithSolver.swift`, `Replay` `Core/GeodeLocksmithReplay.swift`.

- **S1 No lift (Q13; ADR-style record).** Context: the committed rings-and-lines overload
  (`CheapestDialSearch.swift:68`) is exactly the search-and-keep step this game needs; Standing Wave Garden uses it
  unchanged. Decision: no VisualCore change; the about 30 lines that read a board as a vector, map a step to an edit and
  turn a `CheapestDialOutcome` into the four results stay typed per game. Consequences: no API baseline line, no lift
  test, no lift window, no SwiftPM cache-key change on CI, no reference regression. Alternatives: a generic verdict
  helper in VisualCoreSimulation (rejected: a VisualCore change for a mapping of types). As installed: the mapping is
  `searched` (`Solver:138 … 191`); `vc-unchanged` exit 0 with an empty stat and `api` "public declarations: 6516".
- **S2 Search shape (spec Q1, Q2).** Decision: the variables of `domainSizes` (normal 6, offset 2R + 1, free rings 6),
  the vector [normal, offset + R, free turns inside out] read from the origin, `wraps` [true, false, true …],
  `violated` = `GeodeLocksmithGeode.firstViolation(level, prefix:)` passed straight through, no memo, no visited set.
  Work = nodes ≤ 1 + 6 + 6 · (2R + 1) + … ≤ 10,885. As installed: `sizes = GeodeLocksmithGeode.domainSizes(level)`
  (`Solver:145`), `startValues` (`:196`), `wraps` (`:206`), the closure `{ GeodeLocksmithGeode.firstViolation(level,
  prefix: prefix) }` (`:151`); `no-judgement-memo` exit 0.
- **S3 Board rule (spec Q8).** Decision: `GeodeLocksmithPuzzle.isBoard(_:)` in a `public` extension inside the new
  solver file: exactly R turns, each 0 … 5, every locked ring at its stored turn, a normal 0 … 5 and an offset −R … R.
  Cost O(R + locked). The budget is checked before it. Alternative: normalising the state (silently fixes a locked
  ring); rejected. The geode's internal `isWellFormed` (`:395`) is not used: it ignores locks. As installed:
  `GeodeLocksmithPuzzle.isBoard(_:)` at `Solver:271 … 282` in the extension `:264`; the budget guard `:141`, then the
  board guard `:143`.
- **S4 Edits from steps (spec Q3, clarify Q16).** Decision: step (i, ±1) becomes `.turnCut(step:)` (i = 0),
  `.shiftCut(step:)` (i = 1) or `.turnRing(ring: freeRings[i − 2], step:)`; any other index or a delta other than ±1
  gives `undecided(work:)` (cannot fire). The list keeps the shared `RingTurns.steps` order; edits on different
  coordinates commute, so it is legal as listed and its length equals the breadth-first distance. fx-small: cut+, g1−,
  g2+, g2+. As installed: `move(_:index:step:)` (`Solver:214`) inside the step loop (`:178 … 185`); fx-small's four
  edits asserted by `fxSmallIsSolvedInFourEdits`.
- **S5 Work, budget and results (spec Q4, Q7, clarify Q15).** Decision: `defaultBudget` 20,000, `maxBudget` 100,000,000,
  `certificateLimit` 65,536; results `solved`, `trivial` (bestCost 0), `unsolvable(work:certificate:)`,
  `undecided(work:)`; the target re-judged with `physicalJudge` before return; the contrast and re-judgement are not
  work. No `stranded` result. As installed: the constants at `Solver:114`, `:117`, `:119`; the re-judgement at `:171 …
  175`; `GeodeLocksmithSolverResult` (`:95`) has exactly the four cases.
- **S6 Contrast (spec Q6).** Decision: `PuzzleContrast.first(GeodeLocksmithPuzzle(level:), from: target)` with the
  physical judgement when not `solved`; at most 10 judgements; on all 18 solvable model levels the first listed move. As
  installed: `contrast` at `Solver:251 … 260`; `everyContrastEqualsItsRow` passed with 18 contrasts.
- **S7 Certificate checker (spec Q5).** Decision: domain sizes equal to `domainSizes(level)` first (`.size` before any
  entry), then `RefutationChecker.verify` with `violates(level, prefix:, constraint:)` for dead ends and, for solutions,
  `state(level, values:)` non-nil with `firstViolation` nil (exact on full vectors). Never the solver or `judge`. As
  installed: `verifyCertificate` at `Replay:89 … 104`, the size refusal at `:92 … 94`.
- **S8 Witness checker distance (FR-R03G2502-009).** Decision: `verify` compares `moveCount` with the internal
  `GeodeLocksmithSolver.editDistance(level, from: level.startState, to: target)`: the shared
  `RingTurns.costRows(from:sizes:wraps:)` of the start vector summed at the target vector, nil when either state is not
  a board. Context: here an edit moves one step, so `moveCount` differs from `changedEntries` (fx-small: 4 edits over 3
  entries), unlike R03-G24-02 where both are one per changed dial. Alternative: a breadth-first walk in the checker
  (rejected: a search in a checker; the oracle stays in the tests). As installed: `editDistance(_:from:to:)` at
  `Solver:228 … 246`, called by `verify` (`Replay:67`); `witnessEditsEqualTheBreadthFirstDistance` asserts it equals the
  witness's edit count on the 18 solvable levels.
- **S9 Replay, RECORD and probe (spec Q11, FR-R03G2502-010).** Decision: `PuzzleReplay.digest` over a fresh
  `GeodeLocksmithPlay(level:)`; the 27-action list on `r03-g25-locked`; the pin `static let pinnedReplayDigest: String =
  "RECORD"` read by a non-failing helper that prints `RECORD replay-digest <hex>` and `RECORD replay-digest-model <hex>`
  on every run, before and after the pin, passes while the pin reads "RECORD" and compares once two agreeing exit-0 host
  runs have pinned the value (analyze A5); never `checkPin`, which records an Issue
  (`GeodeLocksmithTestFixtures.swift:34`). The non-failing suite `GeodeLocksmithSolverProbeTests` alone prints the eight
  `PROBE` lines on every run, each once. As installed: `digest` at `Replay:22 … 25`; the pin holds
  `ac62c5579444af09016657f9b2a7a796ed54639f57704f8e334a3ac3e6090a3e` (`GeodeLocksmithReplayTests.swift:235`), written
  after `host-core` and `host-core-r2` agreed; the helper `replayDigestIsPinned` (`:872`) prints both `RECORD` lines on
  every run, compares whenever the pin holds a digest and otherwise asserts the placeholder word (`isPlaceholderWord`,
  `:345`); every target log holds each of the eight `PROBE` lines once.
- **S10 Observation without a public counter.** Decision: an internal `searched(_:start:budget:)` returns the result,
  the search sizes and the raw `CheapestDialOutcome?`; `solve` forwards to it. `CheapestDialOutcome` is `Sendable` only,
  not `Equatable` (tuple `steps`), so tests compare it field by field. As installed: `searched` at `Solver:138`; the
  solver suite reads it through its helper `searched(_:)` (`GeodeLocksmithSolverTests.swift:423`).
- **S11 Witness actions (spec Q10).** Decision: edit i (0-based) → `.turnCut(step:tick: i + 1)`, `.shiftCut(step:tick:
  i + 1)` or `.turnRing(ring: ringID, step:, tick: i + 1)`, then `.commit(tick: n + 1)`; a nil id gives `[]`. The play
  then decides `budgetExhausted` (cx-short) and `impossible` (cx-flag). As installed: `actions(for:in:)` at `Replay:31 …
  41` through `action` (`:116`).
- **S12 Group a (one rule for `ci.yml`; clarify Q17).** Decision: no `ci.yml` edit unless `ci-mirror-a` exceeds 459 s
  (85 % of 540 s); then group a's heaviest game moves to group d if `ci-mirror-d` stays under 432 s, else to a new group
  e (R03-G17-04's rule), with its own hunk and a dated comment naming the seconds. Above 432 s only a warning is
  recorded. The mirror's argv: group a's committed filter, read from `ci.yml` at run time and copied as one argument (8
  names at `:296`). Estimate: 379.7 s + the rise of the Geode Locksmith bundle (1.8 s → about 7 … 10 s) + the rise of
  the Snowflake Foundry bundle (R03-G24-02's estimate, 5 … 15 s) ≈ 390 … 405 s with both games' suites (385 … 390 s with
  this gate's alone); margins at least 27 s to 432 s and 54 s to 459 s; expected outcome: no edit. The mirror that runs
  after whichever gate's solver suites land last measures both; this gate's tick names whether R03-G24-02's suites were
  in its tree (analyze A8). Rejected (clarify Q17): a `ci-mirror-a-before` run. As run so far: no `ci.yml` edit;
  R03-G24-02's `ci-mirror-a` (344.1 s, exit 0) ran after this gate's solver commit, so it measured both games' new
  suites (the Geode Locksmith bundle 120 tests in 8 suites in 8.1 s), below the estimate; this gate's own `ci-mirror-a`
  runs after converge (T-033).
- **S13 Scoped VisualCore guard.** Decision: `vc-unchanged` compares only VisualCoreMath, VisualCoreParameters,
  VisualCoreSimulation and their three test targets with the specify commit `f5bdd1908` (FR-R03G2502-013), as at
  R03-G24-02, so another gate's VisualCoreScenes or rendering change does not fail it. This gate's commits stage no
  VisualCore path. As run: `vc-unchanged` exit 0, empty stat.
- **S14 Reference chunks conditional (spec §Lessons).** Decision: `reference-1` and `reference-2` do not run unless this
  gate changes a VisualCore file (rule 13; the owner's faster-gates ruling of 2026-11-14; R03-G24-02 amendment A1);
  another gate's VisualCore change (such as R03-G18-04's planned `LatticeLayout` lift in VisualCoreScenes) carries its
  own reference regression. If this gate does change one, both run, each alone, with run-check `--timeout 900`, and the
  tick names the file. As run: no VisualCore file changed, so neither chunk ran.
- **S15 Absence-check patterns.** Decision: `no-private-search` lists `head += 1`, `prefix.append(0)`,
  `ProductSearch.run` and `CheapestSolution(` (one check, both Core files), `no-judgement-memo` lists
  `BlockJudgementMemo` (solver file). The patterns are basic regular expressions of `git grep`; `(` and `+` are literal
  there and `.` matches any character, which only widens the ban. As run: `no-private-search` exit 0 listing both Core
  files; `no-judgement-memo` exit 0 listing the solver file.
- **S16 README through a staged blob.** Context: `README.md` carries another gate's uncommitted edit at plan time.
  Decision: the lead builds its README lines on `HEAD:README.md`, writes the blob with `git hash-object -w` and stages
  it with `git update-index --cacheinfo`, so a commit carries only this gate's lines; the working tree keeps the other
  gate's edit (memory "tick_task commits the whole tree"). `docs/automatedtesting.md` is edited directly when clean. As
  run: the README row went in with `0623c97de`, whose README hunk still carried another gate's draft lines (the R03-G10
  row and the feature-count lines); `3cfdd31b1` restored them, so only this gate's row change stayed.

## Tuning

Written at implement: which model values held on the first run; the pinned digest against the model's `ac62c557…`;
the action-15 (`39a9eed1…`), empty-list (`157f6a5d…`) and witness (`26fc2c3c…`) digests; each new suite's printed
duration in every log; `PROBE fx-small-ms`, `deep-ms`, `deep-work` (model 211), `worst-ms`, `worst-work` (model
3,145); the 30 s line; `documented-decls` against 131; `api` against 6516 (or a foreign commit's move, named);
`ci-mirror-a` against 379.7 s and S12's estimate (analyze A9); the eleven cannot-fire rows with the test that
asserted each; the CI run ids (`ci-read`).

### Measurements at implement (2026-12-26; evidence: the run-check logs named)

- Every model value held on the first run: `host-core` passed all 120 tests in 8 suites (70 of R03-G25-01 with its
  29 pins, 30 solver, 16 replay, 4 probe); the 26 `table` rows, the fingerprints, certificates and the 27 replay-script
  rows needed no change.
- Pin: `host-core` and `host-core-r2` printed `RECORD replay-digest` and `PROBE replay-digest`
  `ac62c5579444af09016657f9b2a7a796ed54639f57704f8e334a3ac3e6090a3e`, the model's; pinned at
  `GeodeLocksmithReplayTests.swift:235`; `host-core-r3` passed with the pin.
- Printed digests: action-15 `39a9eed1…`, empty list `157f6a5d…` (both the model's); the witness digest `26fc2c3c…` is
  printed by the replay suite (`replay witness-digest`, equal to the model in all five target logs) beside its asserted
  chain of 5 fingerprints, never asserted itself.
- Probe: `deep-work 211` and `worst-work 3145` (the model's); `fx-small-ms` 3 / 3 / 4, `deep-ms` 5 / 20 / 9,
  `worst-ms` 1,404 / 1,183 / 651 in `host-core`, `-r2`, `-r3` (debug, shared machine; not asserted).
- Suite durations ("passed after", seconds, `host-core` / `-r2` / `-r3`): `GeodeLocksmithSolverTests` 19.9 / 14.0 /
  7.5; `GeodeLocksmithReplayTests` 8.5 / 7.1 / 4.6; `GeodeLocksmithSolverProbeTests` 4.2 / 4.2 / 2.7; no class near
  the 30 s line.
- `documented-decls` 131, undocumented 0 (as T-002); `type-check-scan` no warning in a new file.
- `probe` alone: exit 0, 4 tests in 1 suite in 0.18 s; the eight lines once each, `replay-digest` equal to the pin,
  `deep-work 211`, `worst-work 3145`, `fx-small-ms 2`, `deep-ms 4`, `worst-ms 183`.
- The eleven reasons that cannot fire (plan §Reasons that cannot fire), each with the test that asserts its argument,
  each "passed" once in `host-core-r3`: 1 `sharedSearchNeverRefusesBeyondTheBudget`, 2 `everyStateIsReachable`,
  3 `certificatesAreAlwaysKept`, 4 `defaultBudgetDecidesEveryLevel`, 5 `levelStartsAreNeverTrivial`,
  6 `everyTargetIsSolvedPhysically`, 7 `contrastCommitGivesTheContrastReason`, 8 `witnessesAreLegalEditsAndReplay`,
  9 `everyWitnessListsItsActionsAndVerifies`, 10 `certificateEntriesStayInsideTheDomains`,
  11 `witnessEditsEqualTheBreadthFirstDistance`.
- `api` "public declarations: 6516" (no line from this gate; R03-G18-04's lift `64eb91fc1`, +3 in VisualCoreScenes,
  landed after this run, so a later reading of 6519 is foreign); `vc-unchanged` empty stat.
- Simulators: `core-27` and `core-26` each "Test run with 120 tests in 8 suites passed" (Swift Testing, 7.2 s and 7.5 s;
  solver 7.2 / 7.5 s, replay 4.3 / 5.0 s, probe 2.3 / 2.4 s) as a parallel pair on `61139930d`'s tree, the pin and the
  eight `PROBE` lines in both (`deep-work 211`, `worst-work 3145`; `fx-small-ms` 5 / 4, `deep-ms` 10 / 12, `worst-ms`
  748 / 740); memory by arithmetic as plan §Memory budget (no allocation above the default budget's 20,000 nodes);
  `ci-mirror-a` against S12 at T-033.
- Run-check wall times (the run-check's elapsed seconds): `build` 26.5, `type-check-scan` 23.0, `host-core` 40.6,
  `host-core-r2` 26.7, `host-core-r3` 18.8, `probe` 9.2, `core-27` 22.0, `core-26` 21.7, `script-tests-a` 45.0, `-b`
  22.7, `-c` 340.6; `docs` "PASS: 620 feature dossiers checked, 0 problems".
- `documented-api` PASS with 30 VisualCore names, all documented (the plan copy's 28 plus `FingerprintChain` and
  `ShortestPathOutcome`).
