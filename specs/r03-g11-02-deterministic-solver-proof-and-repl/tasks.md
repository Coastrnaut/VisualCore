# Tasks: R03-G11-02 — Sinewave Sculptor: deterministic solver, proof and replay

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/sinewave-sculptor-solver.md](contracts/sinewave-sculptor-solver.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G11-02 --name <check> -- <command>`, with
  relative paths only and a new name for every run.
- **Commits:** commit after each task, with explicit paths and no trailers. Push in batches after
  `python3 scripts/prepush_scan.py` passes; the API baseline goes with the source.
- **Order:** write the tests before the code they prove.
- **Ownership** (plan §Parallel work and ownership; one writer per file, drafts in scratchpad copies, no builds, no
  commits):
  - Agent A: the new `CheapestDialSearch.swift` and `CheapestDialSearchTests.swift`.
  - Agent E (after A is installed): the `StandingWaveGardenSolver.swift` adoption; no garden test file is touched.
  - Agent B: the additive `SinewaveSculptorPuzzle.swift` edit and `SinewaveSculptorSolver.swift`.
  - Agent C: `SinewaveSculptorReplay.swift` and `SinewaveSculptorReplayTests.swift`.
  - Agent D: `SinewaveSculptorSolverTests.swift`, which also holds the one shared brute force, move builders and the
    small-level fixtures the replay tests use (no second copy in `SinewaveSculptorReplayTests.swift`).
  - The lead owns the API baseline, the `ss-six` comment, the READMEs and the documents, plus installation, every run,
    every pin, every tick and every commit.
- **Fixtures:** the R03-G11-01 fixtures (`SculptorFixtures` in `SinewaveSculptorLevelTests.swift`: `fxSmall()`,
  `cxOrder()`, `cxOrderOwn()`, `cxExtraWindows()`, `still()`, `quad()`, `five()`, `six()`, `negative()`, `zero()`,
  `fixtures()`, and the builders `harmonic`, `box`, `phases(every:)`; internal and read-only), the three counterexample
  levels and the fourth (`r03-g11-cx-nowrap`, `-cx-edge-cut`, `-cx-blocked`, spec §Counterexamples) and the model's 19
  small levels `sf-01 … sf-19` (2 … 216 settings; scratchpad `g1102/model/solver_fixtures.json`, transcribed into
  Swift by agent D), each at most 4,096 settings (`six()`, 15,552 settings, only in the verdict test).
  - There is no random source: every "seed" is a fixed literal level; the shared step's shape sweep uses a fixed
    integer generator with a literal seed.
  - Expected values come from the independent model (spec §Model predictions, `g1102/model/report.md`); values the
    model does not give (the replay digest) are pinned by the RECORD rule: printed, then pinned by the lead after two
    agreeing host runs.
  - No placeholder levels, and no generation runs.

## Phase 1: Setup

- [X] T-R03G1102-001 Baseline (lead): record from `git log` that `Packages/VisualCore` last changed at 15ac1eb93
  (R03-G10-03 lifts), `Packages/ExperiencesRound03/SinewaveSculptor` at 9958e6980 (R03-G11-01) and
  `Packages/ExperiencesRound03/StandingWaveGarden` at 03831b80b (R03-G10-03), and which attestations ran on those trees
  (R03-G10-03's `baseline-host`, `core-27`/`core-26`, `ci-mirror-c`; R03-G11-01's host and simulator runs). This
  feature adds a VisualCoreSimulation file and edits the garden solver, so `baseline-host` and the garden suite are
  rerun (T-013, T-004); no other rerun on an unchanged tree. — Verified 2026-12-25: git log shows Packages/VisualCore last changed at 15ac1eb93, SinewaveSculptor at 9958e6980, StandingWaveGarden at 03831b80b; R03-G10-03 baseline-host, core-27/26, ci-mirror-c and R03-G11-01 host and simulator runs ran on those trees

## Phase 2: Foundational — the shared step, its adoption and the board rule (block every story)

- [X] T-R03G1102-002 [P] Write the tests first (agent A) in the new
  `Packages/VisualCore/Tests/VisualCoreSimulationTests/CheapestDialSearchTests.swift` (SC-R03G1102-009): on fixed
  shapes (sizes 1 … 5 in lists of 1 … 4 entries, every wraps mix, every start) and on 200 shapes from a fixed linear
  congruential generator (literal seed) with `violated` rules built from the prefix (a forbidden pair, a forbidden
  sum, an always-nil and an always-0 rule), `CheapestDialSearch.run` gives exactly what the hand composition gives
  (`RingTurns.costRows` → `CheapestSolution(start:costs:)` → `ProductSearch.run(…, onSolution: record)` →
  `RingTurns.steps(from:to:sizes:wraps:)`): the outcome's work, finished, solution count and refutation, the best
  vector, cost, changed count and steps; with budgets 1 … 8 the unfinished outcomes agree too; nil (and no `violated`
  call) for unequal lengths, a size of 0 and a start index of −1 or equal to its size; `ProductSearchError` rethrown
  for budget 0 and a negative keep limit; `steps` nil exactly when `best` is nil. — Verified 2026-12-25: CheapestDialSearchTests (8 tests: worked example, 27,930 + 6,784 fixed shapes, 200 LCG shapes, budgets 1-8, nil cases, rethrown errors, nil steps) passed; host-search exit 0
- [X] T-R03G1102-003 Write `Packages/VisualCore/Sources/VisualCoreSimulation/CheapestDialSearch.swift` (agent A) per the
  contract and research S1: `CheapestDialOutcome` (`search`, `best`, `bestCost`, `bestChanged`, `steps`) and
  `CheapestDialSearch.run(sizes:start:wraps:budget:keepLimit:violated:)`, non-escaping closure, `///` docs (range,
  cost, determinism), no rule of its own. Lead: `python3 scripts/check_public_api.py --update`, the VisualCore README's
  VisualCoreSimulation list extended. Evidence: `--name host-search -- swift test --package-path Packages/VisualCore
  --filter CheapestDialSearch`; `--name api -- python3 scripts/check_public_api.py`. — Verified 2026-12-25: CheapestDialSearch.swift installed; host-search exit 0; baseline +8 lines; api exit 0; VisualCore README extended
- [X] T-R03G1102-004 Adopt the step in
  `Packages/ExperiencesRound03/StandingWaveGarden/Core/StandingWaveGardenSolver.swift` (agent E, after T-003 is
  installed): the body from the cost rows to the step list becomes one `CheapestDialSearch.run` call (nil →
  `.start("board")`, unfinished → `.undecided(work:)`, no best → `.unsolvable(work:certificate:)`, steps → moves);
  public declarations unchanged; no garden test touched. Evidence: `--name garden-unchanged -- swift test --package-path
  Packages/ExperiencesRound03 --filter StandingWaveGardenCoreTests`: 162 tests pass, the curriculum digest `1f954616…`
  loads and the PROBE lines equal R03-G10-03's `core-27` log. — Verified 2026-12-25: StandingWaveGardenSolver adopts CheapestDialSearch.run (20+/21-); garden-unchanged exit 0 (162 tests in 10 suites, digest 1f954616 loaded); the host run prints the 35 PROBE lines and all 30 non-timing lines equal R03-G10-03 host-core-r2 (only the 5 compile-seconds lines differ)
- [X] T-R03G1102-005 Add `isBoard(_:)` to
  `Packages/ExperiencesRound03/SinewaveSculptor/Core/SinewaveSculptorPuzzle.swift` (agent B), additively in an
  extension, per research S10 and clarification 8: true exactly when `SinewaveSculptorLoop.dialSteps(level, from:
  level.startSetting, to: state)` is not nil. The puzzle body, the loop and every R03-G11-01 pin stay unchanged
  (FR-R03G1102-007). — Verified 2026-12-25: isBoard appended to SinewaveSculptorPuzzle.swift; the board-rule tests of SinewaveSculptorSolverTests passed; host-core-r4 exit 0 (116 tests in 7 suites); R03-G11-01 pins hold

## Phase 3: User Stories 1 and 2 — minimal witness, pruning and budget (P1) 🎯

- [X] T-R03G1102-006 [P] [US1] [US2] Write the tests first (agent D) in
  `Packages/ExperiencesRound03/SinewaveSculptor/CoreTests/SinewaveSculptorSolverTests.swift`, with one internal
  `SculptorSolverFixtures` (the `sf-*`, counterexample and blocked levels; brute force `brute(_:start:)` over every
  domain index vector through `setting(_:values:)`, judged with `physicalJudge == .solved` only and costed by
  `dialSteps`; move builders for an amplitude and a phase step) that the replay tests reuse:
  - `isBoard` accepts every start and every setting of the brute force, and refuses a moved fixed dial, an amplitude
    or phase outside its list, and a wrong count of harmonics;
  - on every R03-G11-01 fixture with at most 4,096 settings and the 19 `sf-*` levels plus the counterexamples, the
    result kind, target, move count, changed variables and solution count equal the brute force, ties broken by changed
    variables and then the vector (FR-001 … 003, SC-001); the §Model predictions table (result, steps, solutions, work,
    certificate entries) holds for all 10 fixed levels, `six()` included;
  - Σ of the solver's costs equals `dialSteps(level, from: start, to: target)` for every witness;
  - every witness's moves are accepted one by one by `SinewaveSculptorPuzzle.apply` from the start and end at the
    target, in the order of clarification 4 (variables order; a phase by ring plan, +1 on a tie; an amplitude along its
    line) (FR-004);
  - acceptance scenario: `r03-g11-fx-small` gives harmonic1.amplitude +1, harmonic2.amplitude +1, harmonic2.phase −1
    twice, count 1, work 358;
  - counterexamples (SC-008): `r03-g11-cx-order` gives `unsolvable` after 1 node with a 1-entry certificate;
    `r03-g11-cx-order-own` gives `trivial` with solution count 17; `r03-g11-cx-nowrap` gives harmonic1.amplitude +1
    twice (work 6); `r03-g11-cx-edge-cut` gives the unique amplitude 2 in 2 steps (work 14) and the amplitude-1 setting
    is judged `voidTouched(void: 0, edge: 0)`; `r03-g11-cx-blocked` gives `unsolvable`, work 14, 9 certificate entries;
  - pruning equals plain enumeration (`checkAtFullDepth: true`) on every small level (SC-002);
  - budget cases (SC-003): fx-small gives `undecided(work: budget)` for budgets 1 … 357 sampled at 1, 2, 100, 357, and
    its result at 358 and at the default; `ss-still` gives `trivial` with 0 moves; a level with no adjustable dial
    gives `trivial` or `unsolvable` after 1 node;
  - at least 4 refusals carry `r3-g11.solver` (FR-011): budget 0, budget 100,000,001, a start with the wrong count of
    harmonics and a start that is not a board (budget checked first when both are wrong);
  - `contradictsFlag` is true for a solved witness of a level flagged `certifiedImpossible` and false otherwise. — Verified 2026-12-25: SinewaveSculptorSolverTests (27 tests: SculptorSolverFixtures with 19 sf levels and 4 counterexample levels, brute force, model table for all 10 fixed levels, counterexamples, pruning = plain, budgets, refusals) passed; host-core-r4 exit 0
- [X] T-R03G1102-007 [US1] [US2] Write
  `Packages/ExperiencesRound03/SinewaveSculptor/Core/SinewaveSculptorSolver.swift` (agent B) per the contract and
  research S1, S3 … S5, S11 … S13 over `CheapestDialSearch` and `PuzzleContrast`:
  - the variables of `SinewaveSculptorLoop.variables(level)`, each with domain size `domain(level, v).count` and
    `wraps` true for a phase;
  - `violated(prefix)` = `firstViolation(level, prefix:)` at every depth (nil below full depth with
    `checkAtFullDepth`);
  - the certificate kept up to 65,536 entries, else nil; default budget 4,000,000, maximum 100,000,000;
  - the target re-judged by the full `firstViolation` and `physicalJudge`; a disagreement reports `undecided`; a
    non-budget refusal of the search maps to `.undecided(work: 0)`;
  - the contrast per S8; `SculptorWitness` and `SculptorContrast` with public memberwise initializers (contract).
    Evidence: `--name host-core -- swift test --package-path Packages/ExperiencesRound03 --filter
    SinewaveSculptorCoreTests`; the R03-G11-01 pins hold in the same run. — Verified 2026-12-25: SinewaveSculptorSolver.swift over CheapestDialSearch meets every solver test with the model's predicted work and certificate sizes; host-core exit 0 (compile), host-core-r4 exit 0

## Phase 4: User Stories 3 and 4 — proof and rejection case (P1)

- [X] T-R03G1102-008 [P] [US3] [US4] Write the tests first (agent C) in
  `Packages/ExperiencesRound03/SinewaveSculptor/CoreTests/SinewaveSculptorReplayTests.swift`, using
  `SculptorSolverFixtures` (no own brute force or move builder):
  - every certificate of the small levels (and of `r03-g11-cx-order`, `-cx-extra-windows` and `-cx-blocked`) is
    accepted by `verifyCertificate`, which returns the brute-force count; a unique level and a level with several
    solutions (`ss-negative`, count 4) are proven (SC-004);
  - tampered certificates are refused (at least 3): a dead end that some completion solves, a gap, a listed solution
    that is not solved, and wrong domain sizes;
  - every contrast is listed by `moves(in:)`, accepted by `apply`, is not solved, and its reason equals `physicalJudge`
    of its setting; where witness moves + 1 ≤ budget and the level is not `certifiedImpossible`, the witness actions,
    the contrast as one action and a commit give exactly a failed commit with that reason (SC-005); on fx-small the
    contrast is harmonic1.amplitude +1 with `missedWindow(window: 0)`; on `ss-five` it is harmonic0.amplitude −1;
    a level without variables reports none;
  - no contrast is an amplitude step past an end;
  - `verify` is true for every witness within budget, and false for a dropped move, a target off by one phase step, a
    witness needing more moves than the budget, and a `certifiedImpossible` level (FR-009). — Verified 2026-12-25: SinewaveSculptorReplayTests certificate (incl. 3+ tampered), contrast (fx-small amp1 +1 missedWindow 0, ss-five amp0 -1) and verify tests passed; host-core-r4 exit 0
- [X] T-R03G1102-009 [US3] [US4] Write
  `Packages/ExperiencesRound03/SinewaveSculptor/Core/SinewaveSculptorReplay.swift` (agent C) per the contract and
  research S6, S7: `actions(for:)` (ticks 1 … n, commit n + 1; `step(control: move.dial.controlID, ...)`), `verify`
  (board, puzzle replay, `dialSteps` and play replay), and `verifyCertificate` through `RefutationChecker.verify` with
  `SinewaveSculptorLoop.violates` per named constraint and the full `firstViolation`, never the solver. Evidence:
  `--name host-core-r2`. — Verified 2026-12-25: SinewaveSculptorReplay.swift (actions, verify, verifyCertificate) passes its tests; host-core-r4 exit 0

## Phase 5: User Story 5 — replay digest and pipeline (P2)

- [X] T-R03G1102-010 [US5] Add the replay-digest and pipeline tests to `SinewaveSculptorReplayTests.swift` (agent C),
  and `digest` and `pipelineParts` to `SinewaveSculptorReplay.swift`:
  - the digest of the plan's 20-action list on `r03-g11-fx-small` is pinned by the RECORD rule, and each action's
    accept or refusal kind equals the plan's table (FR-010);
  - one changed action changes the digest;
  - the digest equals `FingerprintChain.digest(_:)` of the fingerprints collected by hand;
  - `PuzzleValidator.certify`, given the start and the witness moves, reports `valid` with shortest equal to the move
    count on every small unique level, at least 5 (SC-007);
  - `pipelineParts` gives (moves, moveCount, work) (FR-012). Evidence: `--name host-core-r3`. — Verified 2026-12-25: 20-action list behaves as the plan table; digest 26d25e6e...8403 printed identically by host-core-r2 and host-core-r3, pinned, host-core-r4 exit 0; certify and pipeline tests passed

## Phase 6: Platforms, CI, regression and close

- [X] T-R03G1102-011 Lead: correct the stale `ss-six` doc comment in
  `Packages/ExperiencesRound03/SinewaveSculptor/CoreTests/SinewaveSculptorLevelTests.swift` ("none solves" → one
  setting solves, per the solver), with no assertion changed; the R03-G11-01 pins hold in the next host run. — Verified 2026-12-25: ss-six doc comment now says exactly one setting solves; no assertion changed; host-core-r4 exit 0 with every R03-G11-01 pin
- [X] T-R03G1102-012 Simulators, as a parallel pair (SC-006): `--name core-27` and `core-26`, each `python3
  scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package
  --destination sim-27.2|sim-26.5 --action test --only-testing SinewaveSculptorCoreTests --only-testing
  StandingWaveGardenCoreTests`; the digest pin holds on both. Then `sim-27` and `sim-26` for `Packages/VisualCore`
  (`VisualCore-Package`) with `--only-testing VisualCoreSimulationTests`. — Verified 2026-12-25: core-27 and core-26 exit 0 (SinewaveSculptorCoreTests 116 tests in 7 suites with the digest pin, StandingWaveGardenCoreTests 162 tests in 10 suites, each runtime); sim-27 and sim-26 exit 0 (VisualCoreSimulationTests 660 tests in 71 suites, CheapestDialSearchTests included)
- [X] T-R03G1102-013 (lead) Run `--name documented-api -- python3 scripts/check_documented_api.py --sources
  Packages/ExperiencesRound03/SinewaveSculptor` (and for `Packages/VisualCore/Sources/VisualCoreSimulation`), confirm CI
  group c's filter already names `SinewaveSculptor` and `StandingWaveGarden`, run the CI mirror of group c
  (`--name ci-mirror-c`) and the VisualCore host baseline (`--name baseline-host -- swift test --package-path
  Packages/VisualCore`), never while another host chunk runs. — Verified 2026-12-25: documented-api-sculptor, -garden and -sim exit 0; CI group c filter names SinewaveSculptor and StandingWaveGarden; ci-mirror-c exit 0 (20 test runs incl. 116 and 162); baseline-host exit 0 (swift test --package-path Packages/VisualCore)
- [X] T-R03G1102-014 Run the reference regression in two chunks (`reference-1`, `reference-2`) and the script tests on
  their own in three parts (`script-tests-a/b/c`). — Verified 2026-12-25: reference-1 and reference-2 exit 0; script-tests-a, -b, -c exit 0 (each run alone)
- [X] T-R03G1102-015 Docs: the Sinewave Sculptor solver and the lifted step's lessons and commands in
  `docs/automatedtesting.md`, the step in `Packages/VisualCore/README.md`, and the R03-G11 row of `README.md`; then
  `--name docs -- python3 scripts/validate_docs.py`. — Verified 2026-12-25: docs/automatedtesting.md R03-G11-02 entry and Last updated line, Packages/VisualCore/README.md CheapestDialSearch, README R03-G11 row; docs exit 0
- [X] T-R03G1102-016 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then
  `build_catalog.py --check` last (`--name catalog`), seal and record. — Verified 2026-12-25: converge round 1 found no gaps (nothing appended); catalog exit 0 last

No `[device]` or `[owner]` task applies, because this feature is pure logic. No device assertion exists before
ImplementationLock-100; device evidence for R03-G11 is scheduled in the D1 → D3 campaign after the round lock.

## Analyze amendments

- 2026-12-25 analyze round 1 (lead, owner delegation): U1 — the contract states that the adoption computes the steps
  before the re-judgement, with the same result; U2 — T-004's probe comparison is a stale assumption to check before
  execution: if the host run prints no PROBE lines, the comparison uses the `core-27` simulator log instead. C1 and I1
  needed no change. No blocker remains.
- 2026-12-25 implement round 1 (lead): T-002's four-entry sweep is narrowed to the constant size lists 1 … 4 and two
  mixed lists ([5, 1, 3, 2], [2, 5, 4, 1]) with every wraps mix and start (6,784 cases): the full sweep is about
  810,000 cases, far over the short-test rule; lists of 1 … 3 entries stay complete (27,930 cases).

## Dependencies and parallel work

001 → {002 → 003 (A) → 004 (E)} and 005 (B) → {006 → 007 (D, B); 008 → 009 → 010 (C)} → 011 … 016.

Agents A, B, C and D draft in parallel against the contract, because each depends only on the contract's signatures;
agent E starts after A's step is installed and builds. The lead installs in order: A, E, B, D, C. No agent builds or
commits, and no two agents share a file. The MVP is the shared step, its adoption and the board rule with User
Stories 1 and 2.

Coverage:

| Requirements | Tasks |
|---|---|
| FR-R03G1102-001, 002, 003, 004, 005, 006 | 006, 007 |
| FR-R03G1102-007 | 005, 006 |
| FR-R03G1102-008 | 007, 008 |
| FR-R03G1102-009 | 008, 009 |
| FR-R03G1102-010, 012 | 010 |
| FR-R03G1102-011 | 006, 007 |
| FR-R03G1102-013 | 002, 003, 004 |
| SC-R03G1102-001 … 003, 008 | 006, 007, 011 |
| SC-R03G1102-004, 005 | 008, 009 |
| SC-R03G1102-006, 007 | 010, 012 |
| SC-R03G1102-009 | 002, 003, 004, 012 |
