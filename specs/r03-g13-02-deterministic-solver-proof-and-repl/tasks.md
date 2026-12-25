# Tasks: R03-G13-02 — Spectrum Garden: deterministic solver, proof and replay

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/spectrum-garden-solver.md](contracts/spectrum-garden-solver.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G13-02 --name <check> -- <command>`, with
  relative paths only and a new name for every run.
- **Commits:** commit after each task, with explicit paths and no trailers. Push in batches after
  `python3 scripts/prepush_scan.py` passes.
- **Order:** write the tests before the code they prove.
- **Ownership** (plan §Parallel work and ownership; one writer per file, drafts in scratchpad copies, no builds, no
  commits):
  - Agent A: the additive `SpectrumGardenPuzzle.swift` edit and `SpectrumGardenSolver.swift`.
  - Agent B: `SpectrumGardenReplay.swift` and `SpectrumGardenReplayTests.swift`.
  - Agent C: `SpectrumGardenSolverTests.swift`, which also holds the one shared brute force, turn builders and the
    small-level fixtures the replay tests use (no second copy in `SpectrumGardenReplayTests.swift`).
  - The lead owns the README and the documents, plus installation, every run, every pin, every tick and every commit.
    No shared (VisualCore) file changes, so the API baseline is untouched.
- **Fixtures:** the R03-G13-01 fixtures (`GardenFixtures` in `SpectrumGardenTestFixtures.swift`: `fxSmall()`,
  `cxTwins()`, `cxShadow()`, `cxWrap()`, `pair()`, `belt()`, `quad()`, `star()`, `tall()`, `wide()`, `fixtures()`,
  `dials(_:_:)`, `plainJudge`; internal and read-only), the spec's three counterexample levels
  (`r03-g13-cx-turn-down`, `-cx-together`, `-cx-root`), `r03-g13-cx-still` (clarify Q5) and the model's 20 small
  levels `sf-*` (`.autonomy/private/lead-scripts/g1302/predictions.md`, transcribed into Swift by agent C), each at most
  1,728 settings; `tall()` and `wide()` (248,832 settings) are brute-forced once per suite.
  - There is no random source: every "seed" is a fixed literal level.
  - Expected values come from the independent model (spec §Model predictions, `predictions.md`); values the model does
    not give (the replay digest) are pinned by the RECORD rule: printed, then pinned by the lead after two agreeing
    host runs.
  - No placeholder levels, and no generation runs.

## Phase 1: Setup

- [X] T-R03G1302-001 Baseline (lead): record from `git log` that `Packages/ExperiencesRound03/SpectrumGarden` last
  changed at 95ffe5c5e (R03-G13-01) and `Packages/VisualCore` at b517b676e (R03-G12-03 lifts), and which attestations
  ran on those trees (R03-G13-01's host and simulator runs; R03-G12-03's `baseline-host`). This feature changes no
  VisualCore file, so `baseline-host` is not rerun on an unchanged tree unless the tree moves. — Verified 2026-12-25: git log shows Packages/ExperiencesRound03/SpectrumGarden last changed at 95ffe5c5e (R03-G13-01) and Packages/VisualCore at b517b676e (R03-G12-03, whose baseline-host ran on that tree); no VisualCore change in this feature

## Phase 2: Foundational — the board rule (blocks every story)

- [X] T-R03G1302-002 Add `isBoard(_:)` to `Packages/ExperiencesRound03/SpectrumGarden/Core/SpectrumGardenPuzzle.swift`
  (agent A), additively in an extension, per clarify Q4 and research S3: true exactly when `state.hues.count ==
  level.lamps.count`, every hue lies in 0 … 11 and every pinned lamp holds its level hue. The puzzle body, the light
  and every R03-G13-01 pin stay unchanged (FR-R03G1302-007). — Verified 2026-12-25: isBoard appended to SpectrumGardenPuzzle.swift; SpectrumGardenSolverTests' board-rule test passed; host-core-r3 exit 0 (103 tests in 7 suites) with every R03-G13-01 pin

## Phase 3: User Stories 1 and 2 — minimal witness, pruning and budget (P1) 🎯

- [X] T-R03G1302-003 [P] [US1] [US2] Write the tests first (agent C) in
  `Packages/ExperiencesRound03/SpectrumGarden/CoreTests/SpectrumGardenSolverTests.swift`, with one internal
  `GardenSolverFixtures` (the `sf-*`, counterexample and `cx-still` levels; brute force `brute(_:start:)` over every
  hue vector of the variables through `setting(_:values:)`, judged with `physicalJudge == .solved` only and costed by
  Σ ring distance; turn builders) that the replay tests reuse:
  - `isBoard` accepts every start and every setting of the brute force, and refuses a moved pinned lamp, a hue of −1
    or 12 and a wrong hue count;
  - on every R03-G13-01 fixture, the 20 `sf-*` levels and the counterexamples, the result kind, target, turn count,
    changed variables and solution count equal the brute force, ties broken by changed variables and then odometer
    order (FR-001 … 003, SC-001); the §Model predictions table (result, turns, solutions, work, certificate entries)
    holds for all 10 fixed levels;
  - every witness's turns are accepted one by one by `SpectrumGardenPuzzle.apply` from the start and end at the
    target, in variables order with ring plans (+1 on the tie at 6) (FR-004);
  - acceptance scenario: `r03-g13-fx-small` gives r0c0 +1 ×3, r0c2 −1 ×2, 1 solution, work 169, 155 entries;
  - counterexamples (SC-008): `r03-g13-cx-turn-down` gives r0c0 −1 ×3 (work 13, 12 entries); `-cx-together` gives
    hues 1, 1 (r0c0 +1, r0c2 +1; 10 solutions, work 145, 133 entries); `-cx-root` gives `unsolvable` after 1 node with
    the one-entry certificate `deadEnd([], 0)`; `cx-twins`/`cx-shadow` give `unsolvable`, work 157, 144 entries;
  - pruning equals plain enumeration (`checkAtFullDepth: true`) on every small level (SC-002);
  - budget cases (SC-003): fx-small gives `undecided(work: budget)` at budgets 1, 2, 100 and 168, and its result at 169
    and at the default; `cx-still` from the start hues 0, 0 gives `trivial` with 0 turns and no contrast;
  - at least 4 refusals carry `r3-g13.solver` (FR-011): budget 0, budget 100,000,001, a start with a wrong hue count
    and a start with a moved pinned lamp (budget checked first when both are wrong);
  - `contradictsFlag` is true for a solved witness of a level flagged `certifiedImpossible` and false otherwise. — Verified 2026-12-25: SpectrumGardenSolverTests (24 tests: GardenSolverFixtures with 20 sf levels and the counterexample levels, brute force incl. tall/wide, model table for all 10 fixed levels, counterexamples, cx-still, pruning = plain, budgets, refusals) passed; host-core-r3 exit 0
- [X] T-R03G1302-004 [US1] [US2] Write `Packages/ExperiencesRound03/SpectrumGarden/Core/SpectrumGardenSolver.swift`
  (agent A) per the contract and research S1, S2, S4, S6 over `CheapestDialSearch` and `PuzzleContrast`:
  - the variables of `SpectrumGardenLight.variables(level)`, each with size 12 and `wraps` true; start indices are the
    start hues;
  - `violated(prefix)` = `firstViolation(level, prefix:)` at every depth (nil below full depth with
    `checkAtFullDepth`);
  - the certificate kept up to 65,536 entries, else nil; default budget 4,000,000, maximum 100,000,000;
  - steps → `DialTurn(control: variables[index], direction: delta)`; the target re-judged by the full
    `firstViolation` and `physicalJudge`; a disagreement or a nil from the shared step reports `undecided`; a
    non-budget refusal of the search maps to `.undecided(work: 0)`;
  - `GardenWitness` and `GardenContrast` with public memberwise initializers (contract). Evidence: `--name host-core --
    swift test --package-path Packages/ExperiencesRound03 --filter SpectrumGardenCoreTests`; the R03-G13-01 pins hold
    in the same run. — Verified 2026-12-25: SpectrumGardenSolver.swift over CheapestDialSearch gives the model's predicted work and certificate sizes on every level (U1 holds); host-core-r3 exit 0

## Phase 4: User Stories 3 and 4 — proof and rejection case (P1)

- [X] T-R03G1302-005 [P] [US3] [US4] Write the tests first (agent B) in
  `Packages/ExperiencesRound03/SpectrumGarden/CoreTests/SpectrumGardenReplayTests.swift`, using `GardenSolverFixtures`
  (no own brute force or turn builder):
  - every certificate of the small levels (and of `cx-twins`, `cx-shadow`, `cx-root`) is accepted by
    `verifyCertificate`, which returns the brute-force count; a unique level and a level with several solutions
    (`cx-wrap`, 12) are proven (SC-004);
  - tampered certificates are refused (at least 3): a dead end that some completion solves, a gap, a listed solution
    that is not solved, and wrong domain sizes;
  - every contrast is listed by `moves(in:)`, accepted by `apply`, is not solved, and its reason equals `physicalJudge`
    of its setting; where witness turns + 1 ≤ budget and the level is not `certifiedImpossible`, the witness actions,
    the contrast as one action and a commit give exactly a failed commit with that reason (SC-005); on fx-small the
    contrast is r0c0 +1 with `mismatched:1:`; on `cx-together` r0c0 +1 with `mismatched:1:3`;
  - `verify` is true for every witness within budget, and false for a dropped turn, a target off by one hue, a witness
    needing more turns than the budget, and a `certifiedImpossible` level (FR-009). — Verified 2026-12-25: SpectrumGardenReplayTests certificate (incl. tampered), contrast (fx-small r0c0 +1 mismatched:1:, cx-together mismatched:1:3) and verify tests passed after the over-budget contrast expectation was corrected (the play refuses the turn past the budget); host-core-r3 exit 0
- [X] T-R03G1302-006 [US3] [US4] Write `Packages/ExperiencesRound03/SpectrumGarden/Core/SpectrumGardenReplay.swift`
  (agent B) per the contract and research S5: `actions(for:in:)` (ticks 1 … n, commit n + 1; `turn(lamp:
  bedID(level, bed: control), …)`), `verify` (board, puzzle replay, ring distance sum and play replay), and
  `verifyCertificate` through `RefutationChecker.verify` with `SpectrumGardenLight.violates` per named constraint and
  the full `firstViolation`, never the solver. Evidence: `--name host-core-r2`. — Verified 2026-12-25: SpectrumGardenReplay.swift (actions, verify, verifyCertificate) passes its tests; host-core-r3 exit 0

## Phase 5: User Story 5 — replay digest and pipeline (P2)

- [X] T-R03G1302-007 [US5] Add the replay-digest and pipeline tests to `SpectrumGardenReplayTests.swift` (agent B), and
  `digest` and `pipelineParts` to `SpectrumGardenReplay.swift`:
  - the digest of the plan's 20-action list on `r03-g13-fx-small` is pinned by the RECORD rule, and each action's
    accept or refusal kind equals the plan's table (FR-010);
  - one changed action (action 17 with −1) changes the digest;
  - the digest equals `FingerprintChain.digest(_:)` of the fingerprints collected by hand;
  - `PuzzleValidator.certify`, given the start and the witness turns, reports `valid` with shortest equal to the turn
    count on every small unique level, at least 5 (SC-007);
  - `pipelineParts` gives (turns, turn count, work) (FR-012). Evidence: `--name host-core-r3`. — Verified 2026-12-25: 20-action list behaves as the plan table; digest a02e91de...8ccf printed identically by host-core and host-core-r2, pinned, host-core-r3 exit 0; certify and pipeline tests passed

## Phase 6: Platforms, CI, regression and close

- [X] T-R03G1302-008 Simulators, as a parallel pair (SC-006): `--name core-27` and `core-26`, each `python3
  scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package
  --destination sim-27.2|sim-26.5 --action test --only-testing SpectrumGardenCoreTests`; the digest pin holds on both. — Verified 2026-12-25: core-27 and core-26 exit 0 (SpectrumGardenCoreTests 103 tests in 7 suites each, the digest pin holds on both runtimes)
- [X] T-R03G1302-009 (lead) Run `--name documented-api -- python3 scripts/check_documented_api.py --sources
  Packages/ExperiencesRound03/SpectrumGarden`, confirm CI group c's filter names `SpectrumGarden`, run the CI mirror of
  group c (`--name ci-mirror-c`), and `--name api -- python3 scripts/check_public_api.py` (no baseline change). — Verified 2026-12-25: documented-api exit 0; api exit 0 (no baseline change); CI group c filter names SpectrumGarden; ci-mirror-c exit 0 (SpectrumGardenCoreTests 103 tests among the group's runs)
- [X] T-R03G1302-010 Run the reference regression in two chunks (`reference-1`, `reference-2`) and the script tests on
  their own in three parts (`script-tests-a/b/c`). — Verified 2026-12-25: reference-1 and reference-2 exit 0; script-tests-a, -b, -c exit 0 (each run alone)
- [X] T-R03G1302-011 Docs: the Spectrum Garden solver's lessons and commands in `docs/automatedtesting.md` and the
  R03-G13 row of `README.md`; then `--name docs -- python3 scripts/validate_docs.py`. — Verified 2026-12-25: docs/automatedtesting.md R03-G13-02 entry and Last updated line, README R03-G13 row; docs exit 0
- [X] T-R03G1302-012 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then
  `build_catalog.py --check` last (`--name catalog`), seal and record. — Verified 2026-12-25: converge round 1 found no gaps (nothing appended); catalog exit 0 last

No `[device]` or `[owner]` task applies, because this feature is pure logic. No device assertion exists before
ImplementationLock-100; device evidence for R03-G13 is scheduled in the D1 → D3 campaign after the round lock.

## Analyze amendments

- 2026-12-25 analyze round 1 (lead, owner delegation): I1 — research §0 now says `constraintCount` is public, as
  committed; I2 — the contract's `Error, ReasonCodedError` list kept, matching `SpectrumGardenError`; U1 — the model's
  predicted work counts are a stale assumption to check at the first host run (T-004): a difference is investigated in
  the model and the code before any value is pinned; U2 — CI group c's filter line is re-read before `ci-mirror-c`
  (T-009). No blocker remains.

## Dependencies and parallel work

001 → 002 (A) → {003 → 004 (C, A); 005 → 006 → 007 (B)} → 008 … 012.

Agents A, B and C draft in parallel against the contract, because each depends only on the contract's signatures.
The lead installs in order: A, C, B. No agent builds or commits, and no two agents share a file. The MVP is the board
rule with User Stories 1 and 2.

Coverage:

| Requirements | Tasks |
|---|---|
| FR-R03G1302-001, 002, 003, 004, 005, 006 | 003, 004 |
| FR-R03G1302-007 | 002, 003 |
| FR-R03G1302-008 | 004, 005 |
| FR-R03G1302-009 | 005, 006 |
| FR-R03G1302-010, 012 | 007 |
| FR-R03G1302-011 | 003, 004 |
| SC-R03G1302-001 … 003, 008 | 003, 004, 009 |
| SC-R03G1302-004, 005 | 005, 006 |
| SC-R03G1302-006, 007 | 007, 008 |
