# Tasks: R03-G10-02 — Standing Wave Garden: deterministic solver, proof and replay

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/standing-wave-garden-solver.md](contracts/standing-wave-garden-solver.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G10-02 --name <check> -- <command>`, with
  relative paths only and a new name for every run.
- **Commits:** commit after each task, with explicit paths and no trailers. Push in batches after
  `python3 scripts/prepush_scan.py` passes; the API baseline goes with the source.
- **Order:** write the tests before the code they prove.
- **Ownership** (plan §Parallel work and ownership; one writer per file, drafts in scratchpad copies, no builds, no
  commits):
  - Agent D: the additive `RingTurns.swift` edit and the new `RingTurnsLinesTests.swift`.
  - Agent A: the additive `StandingWaveGardenPuzzle.swift` edit and `StandingWaveGardenSolver.swift`.
  - Agent B: `StandingWaveGardenReplay.swift` and `StandingWaveGardenReplayTests.swift`.
  - Agent C: `StandingWaveGardenSolverTests.swift`, which also holds the one shared brute force and move builders the
    replay tests use (no second copy in `StandingWaveGardenReplayTests.swift`).
  - The lead owns the API baseline, the READMEs and the documents, plus installation, every run, every pin, every tick
    and every commit.
- **Fixtures:** the R03-G10-01 fixtures (`GardenFixtures` in `StandingWaveGardenLevelTests.swift`: `fxSmall()`,
  `cxOneMode()`, `cxOneModeTuned()`, `cxThorn()`, `still()`, `trough()`, `narrow()`, `three()`, `rest()`, `four()`,
  the builders `wall`, `bed`, `seed`, `thorn`, `base(...)`, the list `ids` and the settings `fxSolution`,
  `tunedSolution`; internal and read-only)
  and small levels written in Swift in the new test files, at most 4,096 settings each (`four()`, 118,098 settings,
  only in verdict and budget tests).
  - There is no random source: every "seed" is a fixed literal level.
  - Values are pinned by the RECORD rule: the test prints the value and records an issue until the lead pins it after
    two agreeing host runs.
  - No placeholder levels, and no generation runs.

## Phase 1: Setup

- [X] T-R03G1002-001 Baseline (lead): record from `git log` that `Packages/VisualCore` last changed at 32933348e
  (X-R03-G09 follow-through, no VisualCore source change since R03-G10-01's attestations) and
  `Packages/ExperiencesRound03/StandingWaveGarden` at a9b62cbe1 (R03-G10-01, recorded ec280a55f), and which R03-G10-01
  attestations ran on those trees (`baseline-host`, `math-27-3`/`math-26-2`, `host-core-r2`, `core-27-2`/`core-26-2`,
  `ci-mirror`, `reference-1`, `reference-2b`). This feature edits `RingTurns`, so the full VisualCore host baseline is
  rerun after T-003 (`baseline-host`, T-013); no other rerun on an unchanged tree. — Verified 2026-12-24: git log shows Packages/VisualCore last changed at 32933348e and StandingWaveGarden at a9b62cbe1 (recorded ec280a55f); R03-G10-01 attestations baseline-host, math-27-3/26-2, host-core-r2, core-27-2/26-2, ci-mirror, reference-1, reference-2b ran on those trees

## Phase 2: Foundational — the `wraps:` overloads and the board rule (block every story)

- [X] T-R03G1002-002 [P] Write the tests first (agent D) in the new
  `Packages/VisualCore/Tests/VisualCoreMathTests/RingTurnsLinesTests.swift` (SC-R03G1002-009): with every `wraps`
  true, `RingTurns.costRows(from:sizes:wraps:)` and `steps(from:to:sizes:wraps:)` equal `costRows(from:sizes:)` and
  `steps(from:to:sizes:)` on every start and target of sizes 1 … 6 in lists of 1 entry; with `wraps` false they equal a
  hand-written line loop (entry i = |i − start|; steps all +1 or all −1, |target − start| of them, never outside
  0 ..< size); on lists of 2 and 3 entries over sizes 1 … 4 with every mix of wraps they agree entry by entry with the
  per-entry forms; nil for unequal lengths (any of the lists), a size of 0 or −1, and an index of −1 or equal to its
  size. The existing `RingTurnsTests.swift` is not touched. — Verified 2026-12-24: RingTurnsLinesTests (4 tests: ring equality, line loop with applied steps, every wraps mix of 2 and 3 entries, nil cases); existing RingTurnsTests unchanged; host-ring exit 0 (20 tests in 3 suites)
- [X] T-R03G1002-003 Add the two overloads to `Packages/VisualCore/Sources/VisualCoreMath/RingTurns.swift` (agent D)
  per the contract and research W1, additively in an extension with `///` docs (range, cost, determinism), never
  trapping; every existing function stays byte-identical. Lead: `python3 scripts/check_public_api.py --update`, then
  the VisualCore README's `RingTurns` mention extended. Evidence: `--name host-ring -- swift test --package-path
  Packages/VisualCore --filter RingTurns`; `--name api -- python3 scripts/check_public_api.py`. — Verified 2026-12-24: wraps: overloads of costRows and steps added in an extension of RingTurns.swift (lines 1-156 unchanged, never trap); baseline +2 lines; VisualCore README extended; host-ring exit 0; api exit 0
- [X] T-R03G1002-004 Add `isBoard(_:)` to
  `Packages/ExperiencesRound03/StandingWaveGarden/Core/StandingWaveGardenPuzzle.swift` (agent A), additively in an
  extension, per research W10 and clarification 8: true exactly when `StandingWaveGardenField.dialSteps(level, from:
  level.startSetting, to: state)` is not nil. The puzzle body, the field and every R03-G10-01 pin stay unchanged
  (FR-R03G1002-007). — Verified 2026-12-24: isBoard added (extension of StandingWaveGardenPuzzle.swift); boardRuleAcceptsStartsAndEverySettingAndRefusesTheRest and boardRuleHandProbes passed; host-core-2 exit 0 (117 tests in 7 suites); host-core run 1 differed only by the empty digest pin

## Phase 3: User Stories 1 and 2 — minimal witness, pruning and budget (P1) 🎯

- [X] T-R03G1002-005 [P] [US1] [US2] Write the tests first (agent C) in
  `Packages/ExperiencesRound03/StandingWaveGarden/CoreTests/StandingWaveGardenSolverTests.swift`, with one internal
  `GardenSolverFixtures` (brute force `brute(_:start:)` over every domain index vector through `setting(_:values:)`,
  judged with `physicalJudge == .solved` only and costed by `dialSteps`; move builders for a mode and a wall step)
  that the replay tests reuse:
  - `isBoard` accepts every start and every setting of the brute force, and refuses a moved fixed dial, a wall position
    or mode outside its list, and a wrong count of walls or modes;
  - on every R03-G10-01 fixture with at most 4,096 settings and at least 20 small fixed levels, the result kind,
    target, move count, changed variables and solution count equal the brute force, ties broken by changed variables
    and then the vector (FR-001 … 003, SC-001); the table of SC-R03G1002-001 holds for all 10 fixed levels;
  - Σ of the solver's costs equals `dialSteps(level, from: start, to: target)` for every witness;
  - every witness's moves are accepted one by one by `StandingWaveGardenPuzzle.apply` from the start and end at the
    target, in the order of clarification 4 (variables order; a mode by ring plan, +1 on a tie; a wall along its line)
    (FR-004);
  - acceptance scenario 1: `r03-g10-fx-small` gives bed0.mode −1, wall0.position +1, wall1.position +1, bed2.mode +1,
    count 1; scenario 2: `swg-rest` gives wall 10, modes 2, 2, 2 moves, count 2;
  - counterexamples (SC-008): `r03-g10-cx-one-mode` and `r03-g10-cx-thorn` give `unsolvable` with a certificate;
    `r03-g10-cx-one-mode-tuned` is unique with bed0.mode +1, wall0.position +1 twice; fx-small from walls 6 and 18
    (both list ends, budget 12) gives walls 9, 17 and modes 3, 1, 2 in 6 moves (bed0.mode −1, wall0.position +1 three
    times, wall1.position −1, bed2.mode +1);
  - pruning equals plain enumeration (`checkAtFullDepth: true`) on every small level (SC-002);
  - budget cases (SC-003): an over-budget level gives `undecided(work: budget)` for budgets 1 … 16, and with an ample
    budget its result; `swg-still` gives `trivial` with 0 moves; a level failing at the root (built with
    `GardenFixtures.base(...)`: a fixed-mode bed between fixed walls whose seed lies outside its socket) gives
    `unsolvable` after 1 node;
  - at least 4 refusals carry `r3-g10.solver` (FR-011): budget 0, budget 100,000,001, a start with the wrong count of
    walls and a start that is not a board (budget checked first when both are wrong);
  - `contradictsFlag` is true for a solved witness of a level flagged `certifiedImpossible` and false otherwise. — Verified 2026-12-24: StandingWaveGardenSolverTests (GardenSolverFixtures, brute force, 29 tests incl. the 3 counterexamples, root failure, budget) passed; host-core-2 exit 0 (117 tests in 7 suites); host-core run 1 differed only by the empty digest pin
- [X] T-R03G1002-006 [US1] [US2] Write
  `Packages/ExperiencesRound03/StandingWaveGarden/Core/StandingWaveGardenSolver.swift` (agent A) per the contract and
  research W2 … W5, W11 … W13 over `ProductSearch`, `CheapestSolution`, `PuzzleContrast` and the `wraps:` overloads:
  - the variables of `StandingWaveGardenField.variables(level)`, each with domain size `domain(level, v).count` and
    `wraps` true for a mode;
  - `violated(prefix)` = `firstViolation(level, prefix:)` at every depth (nil below full depth with
    `checkAtFullDepth`);
  - the certificate kept up to 65,536 entries, else nil; default budget 4,000,000, maximum 100,000,000;
  - the target re-judged by the full `firstViolation` and `physicalJudge`; a disagreement reports `undecided`; a
    non-budget refusal of the shared search maps to `.undecided(work: 0)`;
  - the contrast per W8; `GardenWitness` and `GardenContrast` with public memberwise initializers (contract).
    Evidence: `--name host-core -- swift test --package-path Packages/ExperiencesRound03 --filter
    StandingWaveGardenCoreTests`; the R03-G10-01 pins hold in the same run. — Verified 2026-12-24: StandingWaveGardenSolver.swift compiles and meets every solver test; host-core-2 exit 0 (117 tests in 7 suites); host-core run 1 differed only by the empty digest pin

## Phase 4: User Stories 3 and 4 — proof and rejection case (P1)

- [X] T-R03G1002-007 [P] [US3] [US4] Write the tests first (agent B) in
  `Packages/ExperiencesRound03/StandingWaveGarden/CoreTests/StandingWaveGardenReplayTests.swift`, using
  `GardenSolverFixtures` (no own brute force or move builder):
  - every certificate of the small levels (and of `r03-g10-cx-one-mode` and `r03-g10-cx-thorn`) is accepted by
    `verifyCertificate`, which returns the brute-force count; a unique level and `swg-rest` (count 2) are proven
    (SC-004);
  - tampered certificates are refused (at least 3): a dead end that some completion solves, a gap, a listed solution
    that is not solved, and wrong domain sizes;
  - every contrast is listed by `moves(in:)`, accepted by `apply`, is not solved, and its reason equals `physicalJudge`
    of its setting; where witness moves + 1 ≤ budget and the level is not `certifiedImpossible`, the witness actions,
    the contrast as one action and a commit give exactly a failed commit with that reason (SC-005); on fx-small the
    contrast is bed0.mode +1 with `seedOutsideSocket(seed: 0, height: 18)`; `swg-still` reports none;
  - no contrast is a wall step past an end (a level whose target has a wall at an end of its list);
  - `verify` is true for every witness within budget, and false for a dropped move, a target off by one wall position,
    a witness needing more moves than the budget, and a `certifiedImpossible` level (FR-009). — Verified 2026-12-24: StandingWaveGardenReplayTests certificate, contrast and witness tests passed; host-core-2 exit 0 (117 tests in 7 suites); host-core run 1 differed only by the empty digest pin
- [X] T-R03G1002-008 [US3] [US4] Write
  `Packages/ExperiencesRound03/StandingWaveGarden/Core/StandingWaveGardenReplay.swift` (agent B) per the contract and
  research W6, W7: `actions(for:)` (ticks 1 … n, commit n + 1; `step(control: move.dial.controlID, ...)`), `verify`
  (board, puzzle replay, `dialSteps` and play replay), and `verifyCertificate` through `RefutationChecker.verify` with
  `StandingWaveGardenField.violates` per named constraint and the full `firstViolation`, never the solver. Evidence:
  `--name host-core-r2`. — Verified 2026-12-24: StandingWaveGardenReplay.swift (digest, actions, verify, verifyCertificate, pipelineParts) passes its tests; host-core-2 exit 0 (117 tests in 7 suites); host-core run 1 differed only by the empty digest pin

## Phase 5: User Story 5 — replay digest and pipeline (P2)

- [X] T-R03G1002-009 [US5] Add the replay-digest and pipeline tests to `StandingWaveGardenReplayTests.swift` (agent B),
  and `digest` and `pipelineParts` to `StandingWaveGardenReplay.swift`:
  - the digest of a fixed 20-action list on `r03-g10-fx-small` is pinned by the RECORD rule. The list mixes accepted
    steps, a refused step (a wall stop or an unknown control), a stale tick, undo, redo, restart and commits (FR-010);
  - one changed action changes the digest;
  - the digest equals `FingerprintChain.digest(_:)` of the fingerprints collected by hand;
  - `PuzzleValidator.certify`, given the start and the witness moves, reports `valid` with shortest equal to the move
    count on every small unique level, at least 5 (SC-007);
  - `pipelineParts` gives (moves, moveCount, work) (FR-012). Evidence: `--name host-core-r3`. — Verified 2026-12-24: digest pinned a3d40554…047a after run 1; host-core-2 agrees (two agreeing runs); pipeline tests passed

## Phase 6: Platforms, CI, regression and close

- [X] T-R03G1002-010 Simulators, as a parallel pair (SC-006): `--name core-27` and `core-26`, each `python3
  scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package
  --destination sim-27.2|sim-26.5 --action test --only-testing StandingWaveGardenCoreTests`; the digest pin holds on
  both. Then `math-27` and `math-26` for `Packages/VisualCore` (`VisualCore-Package`) with `--only-testing
  VisualCoreMathTests/RingTurnsTests --only-testing VisualCoreMathTests/RingTurnsLinesTests`. — Verified 2026-12-24: core-27 and core-26 exit 0 (117 tests in 7 suites each, digest pin holds); math-27 and math-26 exit 0 (16 tests in 2 suites, RingTurnsLinesTests included)
- [X] T-R03G1002-011 (lead) Run `--name documented-api -- python3 scripts/check_documented_api.py --sources
  Packages/ExperiencesRound03/StandingWaveGarden`, confirm CI group c's filter already names `StandingWaveGarden`, and
  run the Standing Wave Garden part locally (`--name ci-mirror -- swift test --package-path Packages/ExperiencesRound03
  --filter StandingWaveGarden`). — Verified 2026-12-24: documented-api exit 0; CI group c filter names StandingWaveGarden; local ci-mirror = host-core-2 exit 0 (same swift test --filter StandingWaveGarden command)
- [X] T-R03G1002-012 Run the reference regression in two chunks: `--name reference-1` and `--name reference-2`. — Verified 2026-12-24: reference-1 and reference-2 exit 0
- [X] T-R03G1002-013 Run the script tests on their own in three parts (`script-tests-a/b/c`) and the VisualCore host
  baseline (`--name baseline-host -- swift test --package-path Packages/VisualCore`), never while a host chunk of
  another check runs. — Verified 2026-12-24: script-tests-a, -b, -c exit 0 (each run alone); baseline-host exit 0 (swift test --package-path Packages/VisualCore)
- [X] T-R03G1002-014 Docs: add the Standing Wave Garden solver and `wraps:` overload lessons and commands to
  `docs/automatedtesting.md`, the overloads to `Packages/VisualCore/README.md`, and update the R03-G10 row of
  `README.md`; then `--name docs -- python3 scripts/validate_docs.py`. — Verified 2026-12-24: docs/automatedtesting.md entry, Packages/VisualCore/README.md overloads, README R03-G10 row; docs exit 0
- [X] T-R03G1002-015 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then
  `build_catalog.py --check` last (`--name catalog`), seal and record. — Verified 2026-12-24: converge found no gaps (nothing appended); catalog exit 0 last

No `[device]` or `[owner]` task applies, because this feature is pure logic. No device assertion exists before
ImplementationLock-100; device evidence for R03-G10 is scheduled in the D1 → D3 campaign after the round lock.

## Analyze amendments

- 2026-12-24 analyze round 1 (lead, owner delegation): A1 — T-009 covers every small unique level (SC-007);
  A2 — T-005 names the root-failure level's builder; A3 — the fixture list names `base(...)` and `ids`. A4 needed no
  change.

## Dependencies and parallel work

001 → {002 → 003 (D)} and 004 (A) → {005 → 006 (C, A); 007 → 008 → 009 (B)} → 010 … 015.

Agents A, B, C and D draft in parallel against the contract, because each depends only on the contract's signatures.
The lead installs in order: D, A, C, B. No agent builds or commits, and no two agents share a file. The MVP is the
overloads and board rule with User Stories 1 and 2.

Coverage:

| Requirements | Tasks |
|---|---|
| FR-R03G1002-001, 002, 003, 004, 005, 006 | 003, 005, 006 |
| FR-R03G1002-007 | 004, 005 |
| FR-R03G1002-008 | 006, 007 |
| FR-R03G1002-009 | 007, 008 |
| FR-R03G1002-010, 012 | 009 |
| FR-R03G1002-011 | 005, 006 |
| SC-R03G1002-001 … 003, 008 | 005, 006 |
| SC-R03G1002-004, 005 | 007, 008 |
| SC-R03G1002-006, 007 | 009, 010 |
| SC-R03G1002-009 | 002, 003, 010 |
