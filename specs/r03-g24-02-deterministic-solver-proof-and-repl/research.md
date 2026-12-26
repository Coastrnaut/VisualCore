# Research: R03-G24-02 — Snowflake Foundry solver, proof and replay

## 0. Read-only audit (2026-12-26, at HEAD `49f12f9ea`, the clarify commit)

- `SnowflakeFoundryCore` (R03-G24-01, pass; sealed and recorded by `e50cf3c2b`; implement `163458cbc`; the last commit
  under `SnowflakeFoundry/` is `42c42e4b7`, R03-G25-01's `HexCell` lift, pins unchanged) holds
  `SnowflakeFoundryLevel.swift` (451 lines), `SnowflakeFoundryMould.swift` (569), `SnowflakeFoundryPlay.swift` (294) and
  `SnowflakeFoundryPuzzle.swift` (56); `CoreTests` holds `SnowflakeFoundryTestFixtures.swift` (326),
  `SnowflakeFoundryLevelTests.swift` (610), `SnowflakeFoundryMouldTests.swift` (916), `SnowflakeFoundryPlayTests.swift`
  (949), `SnowflakeFoundryPuzzleTests.swift` (453) and `SnowflakeFoundryCounterexampleTests.swift` (627): 71 `@Test`
  functions in 5 suites (Counterexample 13, Level 15, Mould 18, Play 19, Puzzle 6) and 28 pinned values. No solver,
  replay or board rule. `git diff --stat 42c42e4b7 -- Packages/ExperiencesRound03/SnowflakeFoundry` and `git diff
  --stat 49f12f9ea HEAD --` over the module and
  `Packages/VisualCore/Sources/VisualCoreSimulation` are empty.
- `SnowflakeFoundryPuzzle` (`SnowflakeFoundryPuzzle.swift:17`): `State` = `SnowflakeFoundryRule` (`:19`), `Move` =
  `SnowflakeFoundryEdit` (`:22`), `rulesID` `r03-g24-snowflake-foundry` (`:25`), `level` (`:28`), `start` (the level's
  `startRule`, `:36`), `moves(in:)` (`:40`, = `SnowflakeFoundryMould.moves`: free dials ascending, values 0 … 2 with
  the current value skipped; at most 12), `apply(_:to:)` (`:47`, = `applied`), `isSolved(_:)` (`:53`, `physicalJudge`
  is `solved`).
- `SnowflakeFoundryMould` (`SnowflakeFoundryMould.swift:78`): `judge` `:155` (`impossible` on a flagged level),
  `physicalJudge` `:165` (never `impossible`), `moves` `:174`, `applied` `:190`, `constraintCount` `:202` (2),
  `domainSizes` `:208` (3 per free dial), `rule(_:values:)` `:218` (nil unless one value 0 … 2 per free dial; locked
  dials keep their stored values), `firstViolation(_:prefix:)` `:233`, `violates(_:prefix:constraint:)` `:243` (false
  outside 0 ..< 2), `dialID` `:250` (`k1` … `k6`), `dial(id:)` `:257`, `readoutHash` `:267`, `judgementDigest` `:276`;
  the internal `violations` `:469 … 487` (a prefix too long or holding a value outside 0 … 2 violates nothing, `:472 …
  473`; one three-valued growth over locked, decided and unknown dials; 0 a target cell surely empty, 1 a cell outside
  the target surely ice). Header: malformed dials read as inert (`:23 … 25`); the constraint form is exact on full
  vectors (`:34 … 35`).
- `SnowflakeFoundryLevel.swift`: `SnowflakeFoundryError` `:37` (`reasonCode` "r3-g24." + code, `:81`),
  `SnowflakeFoundryCell` = `HexCell` `:87`, `SnowflakeFoundryRule` `:94` (unchecked, doc `:91 … 93`; `line` `:105`),
  `SnowflakeFoundryEdit` `:116` (`dial`, `value`), `SnowflakeFoundryJudgement` `:132` (`Hashable`; `canonicalText`
  `:144`), `SnowflakeFoundryLevel` `:164` with `dialCount` 6 `:168`, `dialValues` 3 `:170`, `maxBudget` 40 `:180`,
  `digestLimit` 729 `:182`; the initializer `:218 … 220` (labels `version`, `id`, `mould`, `seedQ`, `seedR`, `ticks`,
  `dials`, `locked` (default []), `targetQ`, `targetR`, `budget`, `certifiedImpossible` (default false)) refuses a
  level whose start solves (`startSolved`, `:242 … 245`) and does not check `certifiedImpossible` (`:19`);
  `fingerprint` `:302`, `freeDials` `:342`, `startRule` `:349`.
- `SnowflakeFoundryPlay` (`SnowflakeFoundryPlay.swift:113`): `Outcome` `:115` (`open`, `failedCommit(judgement)`,
  `solved`, `impossible`; `canonicalText` `:139`), `rule`, `edits`, `outcome`, `fingerprint` `:191` (level
  fingerprint, rule line, edits and outcome text; never the tick or the undo and redo lists), `apply(_:) ->
  Result<Outcome, ActionRejected>` `:207`; the commit judges with `judge`, so a flagged level ends `impossible`
  (`committedOutcome`, `:264 … 271`); an edit past the budget is refused `budgetExhausted` (`:276`).
  `SnowflakeFoundryAction` `:30`: `set(dial:value:tick:)`, `undo`, `redo`, `restart`, `commit`. Nine refusal reasons
  with cues (`ActionRejected`, `:52 … 107`; reasons `:56 … 72`, cues `shakeDial`, `lockDial`, `flashBudget`, `none`
  `:78 … 84`).
- `SnowflakeFoundryTestFixtures.swift`: `checkPin` `:30` (records an Issue on "RECORD", `:34`),
  `SnowflakeFoundryFixtures` `:40` (levels `:86 … 162`, `variant` `:169`, `allRules` `:179`, `cells(_:)` `:60`),
  `SnowflakeFoundryLCG` `:205` (`init(seed:)` `:210`, `next(below:)` `:215`), `SnowflakeFoundryPlain` `:224`
  (`judgeText` `:311`).
- VisualCoreSimulation (unchanged; the last change under VisualCoreMath, VisualCoreParameters and VisualCoreSimulation
  is `73db5de29`, R03-G21-02's lift; the last change under `Packages/VisualCore` is `c5bd6e3c7`, R03-G17-04's
  VisualCoreScenes lift, before the specify commit `2dfe3d8ca`): `CheapestDialSearch.swift` (133 lines):
  `CheapestDialOutcome` `:14` (`Sendable`, not `Equatable`), the ring-and-line overload `:68`, the unit-cost overload
  `:106` (doc from `:84`; guards `:108 … 114` return nil for unequal lengths, a size below 1 or a start outside its
  domain; rows 0/1; one step per changed entry with delta `best − start`). `ProductSearch` `ProductRefutation.swift:80`
  (`maxVariables` 64 `:82`, `run` `:104`), `ProductSearchError` `:44`, `ProductSearchOutcome` `:67`,
  `RefutationEntry` `:10`, `ProductRefutation` `:21`, `RefutationError` `:166`, `RefutationChecker` `:195` (`verify`
  `:211`), `PuzzleContrast.first` (`PuzzleContrast.swift:22`), `PuzzleReplay.digest` (`PuzzleReplay.swift:24`) and
  `replayed` (`:49`), `PuzzleShortestPath.search` (`PuzzleShortestPath.swift:63`; `ShortestPathOutcome` `:27`),
  `FingerprintChain` (`FingerprintChain.swift:8`), `PuzzleValidator.certify` (`PuzzleValidator.swift:26`),
  `FairnessBudget` (`PuzzleRules.swift:53`), `PuzzleLevel` (`PuzzleLevel.swift:35`).
- `python3 scripts/check_public_api.py` prints "public declarations: 6513; undocumented: 0" and PASS (2026-12-26).
  `check_public_api.py --packages Packages/ExperiencesRound03/SnowflakeFoundry` without `--update` and with a baseline
  path that does not exist (so nothing is written) prints "public declarations: 107; undocumented: 0".
- `.github/workflows/ci.yml`: `round03-host-tests`, `timeout-minutes: 45` `:286`; group a `:295`, its filter `:296`
  (8 names: `BesselFountain`, `GradientLocksmith`, `ColorAlchemySpires`, `HarmonicArchipelago`, `PhotonOrchard`,
  `AuroraGeode`, `SnowflakeFoundry`, `GeodeLocksmith`), the join comments `:292 … 294`. Last `ci.yml` commit
  `bfb3a760a` (R03-G23-02's move). Latest group a mirror: `R03-G23-02.ci-mirror-a`, 379.7 s, exit 0; its Snowflake
  Foundry bundle 10.3 s (71 tests).
- Name freedom (whole-word `git grep -lw` under `Packages/`, no match, 2026-12-26): `SnowflakeFoundrySolver`,
  `SnowflakeFoundrySolverError`, `SnowflakeFoundrySolverResult`, `SnowflakeFoundryWitness`,
  `SnowflakeFoundryContrast`, `SnowflakeFoundryReplay`, `SnowflakeFoundrySolverFixtures`, `SnowflakeFoundryModelRow`,
  `SnowflakeFoundryReplayScript`, `SnowflakeFoundrySolverTests`, `SnowflakeFoundryReplayTests`,
  `SnowflakeFoundrySolverProbeTests`; `isBoard` and `pinnedReplayDigest` have no match in `SnowflakeFoundry/`.
- Working tree at plan time: `README.md` modified by another gate (3 lines); nothing under `Packages/` or `.github/`
  modified.

## 1. Compile trial at plan (2026-12-26; scratch, not evidence)

As at R03-G23-02, this plan compiled the two new Core files. A scratch copy outside the repository held
`Packages/VisualCore` and `Packages/ExperiencesRound03` (each without `.build`); the copy's round-three manifest was
replaced by a trimmed one with only `SnowflakeFoundryCore` and `SnowflakeFoundryCoreTests` and VisualCore by path (the
full manifest needs `VisualCoreRendering` and its binary targets; VisualCore has none). Added in the copy: drafts of
`SnowflakeFoundrySolver.swift` and `SnowflakeFoundryReplay.swift` with every public and internal declaration of
contracts/solver.md and full bodies (§Behaviour), and two trial suites (never installed) that build the 26 model
levels, solve them, and check the rows, boundaries, refusals, replay digests, tampered certificates and witnesses,
contrast commits and `PuzzleValidator` agreement. Load average 15 … 21 throughout (other projects' test runs). Results:

- `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests`: "Build complete!" (10.79 s), no
  error and no warning in a Snowflake Foundry file; no signature of the contract changed.
- `check_public_api.py --root <copy> --packages Packages/ExperiencesRound03/SnowflakeFoundry` (no `--update`):
  "public declarations: 136; undocumented: 0" (107 committed + 29, as the model's `api.py` predicts).
- `check_documented_api.py --sources <copy>/…/SnowflakeFoundry`: PASS, 28 VisualCore names used, 28 documented.
- The type-check scan form (`--scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc
  -warn-long-expression-type-checking=100`): "Build complete!"; one warning, in `VisualCoreMath/Matrix.swift:125`
  (670 ms), not in a Snowflake Foundry file.
- The committed 71 tests passed with the new files compiled in (`--filter SnowflakeFoundryCoreTests`: 77 tests in 6
  suites with the trial suite, 17.7 s; R03-G24-01's slowest suite `SnowflakeFoundryPuzzleTests` finished last).
- Every model value reproduced: the 26 rows (verdict, edits, solutions, work, certificate size and dead ends per
  constraint, target, contrast, proven count, breadth-first length, target and discovered count, `verify`, flag) and
  the 26 fingerprints (data-only `95faa7f6…`, `1fad8986…`, `02cbfc86…`, `2457ce1a…`; seeded sf-01 `f411169b…` …
  sf-12 `c9dbdda8…`); the 51 budget boundaries; the 9 refusals (each reason code `r3-g24.solver`) and the 3 accepted
  requests (locked from `100202` 1 edit, budget 1 `undecided(work: 1)`, budget 100,000,000 work 25); locked from
  `100102` `trivial`, work 13; the 7 tampered certificates and the domain-size refusal with the model's reasons; the
  replay digests `b014f566…`, `00b2a043…`, `3b2e75fd…` and the witness digest `425de14c…` (3 actions); the 12 contrast
  commits; `PuzzleValidator.certify` on the 8 unique levels (valid; shortest 4, 3, 2, 3, 5, 2, 2, 2; explored 729,
  665, 65, 665, 729, 233, 33, 9; one solved state each); the full-vector sweep (10,620 vectors, 0 disagreements, 628
  solving rules); the reach (10,620 rules); cx-short's play (ok, ok, ok, `budgetExhausted`, ok;
  `failedCommit:missing:0.2`); fx-small's dropped-edit witness reaching `112020` and the off-by-one target `012021`
  judging `missing:1.-3`, both `verify` false.

T-R03G2402-002 at implement repeats the compile with the agents' test-side fixture API (contracts/solver.md §Tests) and
a compile-only file calling every committed fixture form of the frozen list once, before any agent drafts.

- Repeated at implement (T-R03G2402-002, 2026-12-26; scratch, not evidence): the trimmed copy with the two Core
  sources, C's fixture API (the frozen `SnowflakeFoundryModelRow` line format), D's `SnowflakeFoundryReplayScript`,
  `pinnedReplayDigest`, `modelReplayDigest`, the probe's `milliseconds(_:)` and `work(_:)`, the 48 test names as empty
  `@Test` functions and a compile-only file calling every committed fixture form once: `timeout 540 swift build
  --build-tests` "Build complete!" (8.62 s), no warning or error; `check_public_api.py --root <copy>` "public
  declarations: 136; undocumented: 0"; no signature of the contract changed. The frozen name list for the briefs is
  the compiled one.

## Measurements (scratch, debug, host; load average 15 … 21; not evidence)

| Run | Result | Wall |
|---|---|---|
| fx-small, default budget | `solved`, work 25 | 14 ms |
| wide, default budget | `solved`, work 79 | 198 ms |
| worst, default budget | `solved`, work 898, 599 entries | 80 ms |
| the 26 model rows, default budget | as the model | 1,351 ms |
| the 51 budget boundaries | as the model | not timed |
| full-vector sweep, 10,620 rules (`firstViolation`, `physicalJudge`, `SnowflakeFoundryPlain.judgeText` each) | 0 disagreements | 5,236 ms |
| breadth-first reach of the 26 | 10,620 rules | 98 ms |
| `PuzzleValidator.certify` on fx-small (of the 8 unique levels, all valid) | valid, explored 729 | 106 ms |
| the committed 71 tests plus the trial suite, one target run | 77 passed | 17.7 s |

- **Per node.** Wide (127 cells, 8 ticks) costs about 2.5 ms per node in this debug build under load; the worst level
  (7 cells, 7 ticks) about 0.09 ms. No search of a valid level exceeds 1,093 nodes, so no search exceeds about 3 s even
  on the largest mould; there is no worst suite and no fallback (contrast R03-G23-02).
- **The heaviest new test** is the full-vector sweep (test 21) with the prefix sweep (test 22), together about 5 … 8 s
  alone under this load and about 10 … 15 s beside the other suites; under the 30 s line. If a host-core log shows a
  class above 30 s twice, the sweep splits into its own suite (conditional `host-core-rN`).

## Model (commands)

All in `.autonomy/private/lead-scripts/g2402` (git-ignored); copy the folder and run from the copy:

- `VC_REPO=<repo> python3 run_all.py` — pins, levels, constraint form, solver table, contrasts, budget boundaries,
  refusals, worst case, validator explored counts, tampered certificates, replay, counterexamples, api; prediction
  digest `a24fe8e13a8a984eae22b98d2f3d397533c260fbf5faf7a4ef02e2bf8af85964` (re-run from a copy for this plan on
  2026-12-26: equal; about 10.5 s). `run_all.txt` holds the reference output (223 lines).
- `rules.py` (the committed growth, three-valued growth, violations, judgement, readout text, judgement digest, moves,
  `applied` and play, transcribed), `levels.py` (the ten fixed and four data-only levels), `pins.py` (reproduces the
  28 R03-G24-01 pins before any prediction is used: "pins 28 reproduced 28"), `search.py` (transcriptions of the shared
  steps), `solver.py` (the proposed solver), `gen.py` (the 12 seeded levels, seed 2402, 600 draws), `api.py`
  (107 → 136).

The model was not extended for this plan; no printed value changed.

## Decisions

Each decision is recorded as installed in the solver commit `485d89b14` (reconciled 2026-12-26, T-R03G2402-031);
`Solver` is `Core/SnowflakeFoundrySolver.swift`, `Replay` `Core/SnowflakeFoundryReplay.swift`.

- **S1 No lift (clarify Q14; ADR-style record).** Context: the committed unit-cost overload
  (`CheapestDialSearch.swift:106`) is exactly the search-and-keep step this game needs; R03-G22-02 uses it unchanged.
  Decision: no VisualCore change; the about 20 lines that turn a `CheapestDialOutcome` into the four results stay
  typed per game. Consequences: no API baseline line, no lift test, no lift window, no SwiftPM cache-key change on CI,
  no reference regression. Alternatives: a generic verdict helper in VisualCoreSimulation (rejected: a VisualCore
  change for a mapping of types, one game per copy of the mapping). As installed: the mapping is `searched`
  (`Solver:141 … 191`); `vc-unchanged` exit 0 with an empty stat and `api` "public declarations: 6516".
- **S2 Search shape (spec Q1, Q2).** Decision: one variable per free dial (`domainSizes`, 3 values), the start vector
  read from the origin rule at the free dials ascending, `violated` = `SnowflakeFoundryMould.firstViolation(level,
  prefix:)` passed straight through, no memo, no visited set. Work = three-valued growths = nodes ≤ 1 + 3 + … + 3^F ≤
  1,093. As installed: `sizes = SnowflakeFoundryMould.domainSizes(level)` (`Solver:148`), `startValues` (`:196`), the
  closure `{ SnowflakeFoundryMould.firstViolation(level, prefix: prefix) }` (`:152 … 154`); `no-judgement-memo` exit 0.
- **S3 Board rule (spec Q8).** Decision: `SnowflakeFoundryPuzzle.isBoard(_:)` in a `public` extension inside the new
  solver file: exactly 6 dials, each 0 … 2, every locked dial equal to its stored value. Cost O(6 + locked). The budget
  is checked before it. Alternative: normalising the rule (silently fixes a locked dial); rejected. As installed:
  `SnowflakeFoundryPuzzle.isBoard(_:)` at `Solver:236 … 245` in the extension `:230`; the budget guard `:144`, then
  the board guard `:146`.
- **S4 Edits from steps (spec Q3).** Decision: step (i, d) becomes `SnowflakeFoundryEdit(dial: freeDials[i], value:
  start[i] + d)`; a step index outside 0 ..< F gives `undecided(work:)` (cannot fire). Edits on different dials
  commute, so ascending dial order is one valid order and the edit count equals the breadth-first distance.
  fx-small: k2→1, k3→2, k4→0, k6→1. As installed: `move(_:index:value:)` (`Solver:208`) inside the step loop
  (`:179 … 185`).
- **S5 Work, budget and results (spec Q4, Q7, clarify Q13).** Decision: `defaultBudget` 2,000, `maxBudget`
  100,000,000, `certificateLimit` 65,536; results `solved`, `trivial` (bestCost 0), `unsolvable(work:certificate:)`,
  `undecided(work:)`; the target re-judged with `physicalJudge` before return; the contrast and re-judgement are not
  work. No `stranded` result. As installed: the constants at `Solver:114`, `:116`, `:118`; the re-judgement at
  `:172 … 176`; `SnowflakeFoundrySolverResult` (`:95`) has exactly the four cases.
- **S6 Contrast (spec Q6).** Decision: `PuzzleContrast.first(SnowflakeFoundryPuzzle(level:), from: target)` with the
  physical judgement when not `solved`; at most 12 judgements; on all 19 solvable model levels the first listed move.
  As installed: `contrast` at `Solver:217 … 226`; `everyContrastEqualsItsRow` passed with 19 contrasts.
- **S7 Certificate checker (spec Q5).** Decision: domain sizes equal to `domainSizes(level)` first (`.size` before any
  entry), then `RefutationChecker.verify` with `violates(level, prefix:, constraint:)` for dead ends and, for
  solutions, `rule(level, values:)` non-nil with `physicalJudge` `solved`. Never the solver, `judge` or
  `firstViolation`. As installed: `verifyCertificate` at `Replay:96 … 110`, the size refusal at `:99 … 101`.
- **S8 Replay, RECORD and probe (spec Q11, FR-R03G2402-010; amendment A2).** Decision: `PuzzleReplay.digest` over a
  fresh `SnowflakeFoundryPlay(level:)`; the 22-action list on `r03-g24-locked`; the pin `static let pinnedReplayDigest:
  String = "RECORD"` read by a non-failing helper that prints `RECORD replay-digest <hex>` on every run, passes while
  the pin is "RECORD" and compares once two agreeing exit-0 host runs wrote the value in (analyze A3); never `checkPin`,
  which records an Issue (`SnowflakeFoundryTestFixtures.swift:34`). The non-failing suite
  `SnowflakeFoundrySolverProbeTests` alone prints the eight `PROBE` lines on every run, each once. Context: R03-G22-02
  and R03-G23-02 had the replay helper print `PROBE replay-digest` beside the probe's own line, so a target run printed
  it twice; FR-R03G2402-010 forbids that. As installed: `digest` at `Replay:27 … 31`; the pin holds
  `b014f566e4dfbe6b9a68155316b2d72e718daf9516c33d4f8d09ebbdb306f106` (`SnowflakeFoundryReplayTests.swift:187`), written
  after `host-core` and `host-core-r2` agreed; the helper `replayDigestIsPinned` (`:786`) prints both `RECORD` lines on
  every run, compares whenever the pin holds a digest and otherwise asserts the placeholder word (`isPlaceholderWord`,
  `:299`); every target log holds each of the eight `PROBE` lines once.
- **S9 Observation without a public counter.** Decision: an internal `searched(_:start:budget:)` returns the result,
  the search sizes and the raw `CheapestDialOutcome?`; `solve` forwards to it. `CheapestDialOutcome` is `Sendable`
  only, not `Equatable` (tuple `steps`), so tests compare it field by field. As installed: `searched` at `Solver:141`;
  the solver suite reads it through its helper `searched(_:)` (`SnowflakeFoundrySolverTests.swift:411`).
- **S10 Witness actions (spec Q10).** Decision: edit i (0-based) → `.set(dial: dialID, value: v, tick: i + 1)`, then
  `.commit(tick: n + 1)`; a nil id gives `[]`. The play then decides `budgetExhausted` (cx-short) and `impossible`
  (cx-flag). As installed: `actions(for:in:)` at `Replay:39 … 49` through `action` (`:122`).
- **S11 Seeded table and data-only levels.** Decision: the 12 `r03-g24-sf-*` levels (seed 2402, 600 draws) and the
  four data-only levels as Swift literals in `SnowflakeFoundrySolverFixtures`; expected rows in a loop-built table (CI
  type-check lesson); plain counts through R03-G24-01's `SnowflakeFoundryPlain` (its own ring, inequalities, `Set`
  growth and judgement; the physical judgement, flag ignored) and the breadth-first distance through the shared
  `PuzzleShortestPath` (clarify Q14), never a second enumeration in the new Core files. As installed:
  `SnowflakeFoundrySolverFixtures` at `SnowflakeFoundrySolverTests.swift:93` (`sf` `:144`, `table` `:247` from the
  private `tableText` `:250 … 284`, `plainCount` `:206`, `breadthFirst` `:215`).
- **S12 Group a (one rule for `ci.yml`; clarify Q15).** Decision: no `ci.yml` edit unless `ci-mirror-a` exceeds 459 s
  (85 % of 540 s); then group a's heaviest game moves to group d if `ci-mirror-d` stays under 432 s, else to a new
  group e (R03-G17-04's rule), with its own hunk and a dated comment naming the seconds. Above 432 s only a warning is
  recorded. The mirror's argv: group a's committed filter, read from `ci.yml` at run time and copied as one argument
  (8 names at `:296`). Estimate: 379.7 s + the rise of the Snowflake Foundry bundle (its new slowest suite about 5 …
  15 s against R03-G24-01's slowest) ≈ 385 … 395 s; expected outcome: no edit. Rejected (clarify Q15): a
  `ci-mirror-a-before` run. As installed: no `ci.yml` edit; `ci-mirror-a` ran after converge (T-029) on the final
  tree (R03-G25-02's Geode Locksmith solver suites included): exit 0 in 344.1 s, below the estimate and below
  R03-G23-02's 379.7 s (the shared machine was less loaded); the Snowflake Foundry bundle passed after 12.2 s; no
  warning (432 s) and no move (459 s).
- **S13 Scoped VisualCore guard.** Decision: `vc-unchanged` compares only VisualCoreMath, VisualCoreParameters,
  VisualCoreSimulation and their three test targets with the specify commit `2dfe3d8ca` (FR-R03G2402-013), as at
  R03-G22-02 and R03-G23-02, so another gate's VisualCoreScenes or rendering change does not fail it. This gate's
  commits stage no VisualCore path. As run: `vc-unchanged` exit 0, empty stat.
- **S14 Reference chunks conditional (amendment A1).** Decision: `reference-1` and `reference-2` do not run unless a
  VisualCore file changes. Context: rule 13 asks the seven-step reference regression for a VisualCore change; the
  owner's faster-gates ruling (2026-11-14) keeps the reference regression for X gates; R03-G22-02 and R03-G23-02 ran
  both chunks as a round standard without a VisualCore change (about two runs of 10 … 20 minutes each, alone).
  Consequences: two fewer planned run-checks; if any VisualCore file does change, both run, each alone, with run-check
  `--timeout 900`, and the tick names the file. Alternative: keep them as the round standard; rejected by the lead's
  instruction for this gate. As run: no VisualCore file changed, so neither chunk ran.
- **S15 Absence-check patterns (amendment A3).** Decision: `no-private-search` lists `head += 1`, `prefix.append(0)`,
  `ProductSearch.run` and `CheapestSolution(` (one check, both Core files), `no-judgement-memo` lists
  `BlockJudgementMemo` (solver file). The patterns are basic regular expressions of `git grep`; `(` and `+` are
  literal there and `.` matches any character, which only widens the ban. As run: `no-private-search` exit 0 listing
  both Core files; `no-judgement-memo` exit 0 listing the solver file.

## Tuning

Written at implement: which model values held on the first run; the pinned digest against the model's `b014f566…`;
the action-7 (`00b2a043…`), empty-list (`3b2e75fd…`) and witness (`425de14c…`) digests; each new suite's printed
duration in every log; `PROBE fx-small-ms`, `wide-ms`, `wide-work` (model 79), `worst-ms`, `worst-work` (model 898);
the 30 s line; `documented-decls` against 136; `api` against 6516 (6513 + R03-G16-05's 3 lines of `d03dc8474`);
`ci-mirror-a` against 379.7 s and S12's estimate;
the ten cannot-fire rows with the test that asserted each; the CI run ids (`ci-read`).

Measured at implement (2026-12-26, host debug, the parallel suites of one `swift test` run; not device evidence):

- Every model value held on the first run (`host-core`): 26 of 26 rows, boundaries, refusals, tampered certificates,
  contrast commits and validator counts; no test was tuned. The RECORD runs `host-core` and `host-core-r2` printed
  `RECORD replay-digest` and `PROBE replay-digest` `b014f566e4dfbe6b9a68155316b2d72e718daf9516c33d4f8d09ebbdb306f106`,
  all four equal and equal to the model's `b014f566…`; the pin was written and `host-core-r3` passed with it
  ("Test run with 119 tests in 8 suites", 71 + 28 + 16 + 4). Action-7 `00b2a043…` and empty-list `3b2e75fd…` as the
  model; the witness digest `425de14c…` is printed by the replay suite (`replay witness-digest`, equal to the model in
  all five target logs) beside its asserted chain of 4 fingerprints, never asserted itself.
- New suites, "passed after" in `host-core` / `-r2` / `-r3` (wall time of a parallel run): solver 10.4 / 10.8 /
  10.6 s, replay 6.5 / 7.4 / 5.5 s, probe 6.8 / 6.2 / 5.5 s; every class far below the 30 s line.
- Probe: `PROBE wide-work 79` and `PROBE worst-work 898` (both as the model) in every log; `fx-small-ms` 22 / 30 /
  17, `wide-ms` 484 / 612 / 530, `worst-ms` 218 / 247 / 223.
- `documented-decls`: "public declarations: 136; undocumented: 0", as T-002; `type-check-scan`: no warning.
- Reasons that cannot fire (plan §Reasons that cannot fire), each with its test found passed once in `host-core-r3`:
  1 `sharedSearchNeverRefusesBeyondTheBudget`, 2 `everyRuleIsReachable`, 3 `certificatesAreAlwaysKept`, 4
  `defaultBudgetDecidesEveryLevel`, 5 `levelStartsAreNeverTrivial`, 6 `everyTargetIsSolvedPhysically` with
  `fullVectorJudgementAgreesWithThePhysicalJudge`, 7 `contrastCommitGivesTheContrastReason`, 8
  `witnessesEditFreeDialsOnceAndReplay`, 9 `everyWitnessListsItsActionsAndVerifies`, 10
  `certificateEntriesStayInsideTheDomains`; the arguments as the plan's table states them.
- `probe` (alone): exit 0, "4 tests in 1 suite"; the eight lines once each, `PROBE replay-digest` equal to the pin,
  `wide-work 79`, `worst-work 898`; `fx-small-ms` 8, `wide-ms` 144, `worst-ms` 72 (a run alone, faster than inside the
  parallel target run).
