# Tasks: R03-G09-02 — Polar Waveglass: deterministic solver, proof and replay

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/polar-waveglass-solver.md](contracts/polar-waveglass-solver.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G09-02 --name <check> -- <command>`, with
  relative paths only and a new name for every run.
- **Commits:** commit after each task, with explicit paths and no trailers. Push in batches after
  `python3 scripts/prepush_scan.py` passes, never while a CI run is in progress; the API baseline goes with the source.
- **Order:** write the tests before the code they prove.
- **Ownership** (plan §Parallel work and ownership; one writer per file, drafts in scratchpad copies, no builds, no
  commits):
  - Agent D: the additive `RingTurns.swift` edit and the added tests in `RingTurnsTests.swift`.
  - Agent A: the additive `PolarWaveglassPuzzle.swift` edit and `PolarWaveglassSolver.swift`.
  - Agent B: `PolarWaveglassReplay.swift` and `PolarWaveglassReplayTests.swift`.
  - Agent C: `PolarWaveglassSolverTests.swift`, which also holds the one shared brute force and move builders the
    replay tests use (R03-G08-02 convergence lesson: no second copy in `PolarWaveglassReplayTests.swift`).
  - The lead owns the API baseline, the READMEs and the documents, plus installation, every run, every pin, every tick
    and every commit.
- **Fixtures:** the R03-G09-01 fixtures (`PolarWaveglassLevelTests` `fxSmall()`, `cxSingleLens()`, `cxTwoModes()`,
  `cxLongPetal()`, `cxSweptShard()`, `still()`, `ring()`, `quad()`, `trio()`, `big()`, `base(...)`;
  `PolarWaveglassCounterexampleFixture.small(petals:amplitude:twist:...)`, `oneLens(certifiedImpossible:secondLens:)`,
  `allSettings`, `fewestMoves`, `played`; all internal and read-only) and small levels written in Swift in the new test
  files, at most 4,096 settings each.
  - There is no random source: every "seed" is a fixed literal level.
  - Values are pinned by the RECORD rule: the test prints the value and records an issue until the lead pins it after
    two agreeing host runs.
  - No placeholder levels, and no generation runs.

## Phase 1: Setup

- [X] T-R03G0902-001 Baseline (lead): record from `git log` that `Packages/VisualCore` last changed at 67f4103c8
  (R03-G09-01 T-001 … T-005) and `Packages/ExperiencesRound03/PolarWaveglass` at ae7612ee5 (R03-G09-01 T-022/T-023,
  recorded ebfa27909), and which R03-G09-01 attestations ran on those trees (`baseline-host`, `math-27/26`,
  `host-converge-1`, `core-27/26`, `ci-mirror-b1/b2`, `reference-1/2`). This feature edits `RingTurns`, so the full
  VisualCore host baseline is rerun after T-003 (`baseline-host`, T-013); no other rerun on an unchanged tree. — Verified 2026-12-11: git log shows Packages/VisualCore last changed at 67f4103c8 and PolarWaveglass at ae7612ee5 (recorded ebfa27909); R03-G09-01 attestations baseline-host, math-27/26, host-converge-1, core-27/26, ci-mirror-b1/b2, reference-1/2 ran on those trees; baseline-host rerun after T-003

## Phase 2: Foundational — the lifted ring helpers and the board rule (block every story)

- [X] T-R03G0902-002 [P] Write the tests first (agent D), added to
  `Packages/VisualCore/Tests/VisualCoreMathTests/RingTurnsTests.swift` with the existing tests unchanged
  (SC-R03G0902-009): for every start and target of rings of size 1 … 6 and 24, in lists of 1 … 3 entries,
  `RingTurns.costRows(from:sizes:)` equals the hand-written row loop (entry i = `distance(from: start[v], to: i,
  count: sizes[v])`) and `RingTurns.steps(from:to:sizes:)` equals index by index `plan(...)`'s delta repeated its count
  (an empty list when start equals target; +1 on an exact half); both return nil for unequal lengths, a size of 0 or −1,
  and an index of −1 or equal to its size. — Verified 2026-12-11: four RingTurnsTests added (21,753 cost-row and 43,796 step cases against hand loops, tie/order, nil on bad shapes); existing tests unchanged; host-ring exit 0 (12 tests in 1 suite)
- [X] T-R03G0902-003 Add `costRows(from:sizes:) -> [[Int]]?` and `steps(from:to:sizes:) -> [(index: Int, delta:
  Int)]?` to `Packages/VisualCore/Sources/VisualCoreMath/RingTurns.swift` (agent D) per the contract and research W1,
  additively in an extension with `///` docs (range, cost, determinism), never trapping; the four existing functions
  stay byte-identical. Lead: `python3 scripts/check_public_api.py --update`, then the VisualCore README's `RingTurns`
  mention extended. Evidence: `--name host-ring -- swift test --package-path Packages/VisualCore --filter
  RingTurnsTests`; `--name api -- python3 scripts/check_public_api.py`. — Verified 2026-12-11: costRows and steps added in an extension of RingTurns.swift (existing code unchanged, never trap); baseline +2 lines; VisualCore README extended; host-ring exit 0; api exit 0
- [X] T-R03G0902-004 Add `isBoard(_:)` to `Packages/ExperiencesRound03/PolarWaveglass/Core/PolarWaveglassPuzzle.swift`
  (agent A), additively in an extension, per research W10 and clarification 8: true exactly when
  `PolarWaveglassRim.dialSteps(level, from: level.startSetting, to: state)` is not nil. The puzzle body, the rim and
  every R03-G09-01 pin stay unchanged (FR-R03G0902-007). — Verified 2026-12-11: isBoard added in an extension of PolarWaveglassPuzzle.swift (body unchanged) = dialSteps from startSetting non-nil; isBoard sweep and probe tests pass; host-core-r2 exit 0 with every R03-G09-01 pin

## Phase 3: User Stories 1 and 2 — minimal witness, pruning and budget (P1) 🎯

- [X] T-R03G0902-005 [P] [US1] [US2] Write the tests first (agent C) in
  `Packages/ExperiencesRound03/PolarWaveglass/CoreTests/PolarWaveglassSolverTests.swift`, with one internal
  `PolarSolverFixtures` (brute force `brute(_:start:)` over every domain index vector through `setting(_:values:)`,
  judged with `physicalJudge == .solved` only and costed by `dialSteps`; move builder `m(lens, dial, direction)`) that
  the replay tests reuse:
  - `isBoard` accepts every start and every setting of the brute force, and refuses a moved fixed twist, a twist of 24
    or −1, a petal count or amplitude outside its list, and a wrong lens count in each of the three lists;
  - on every R03-G09-01 fixture and counterexample level with at most 4,096 settings and at least 20 small fixed levels,
    the result kind, target, move count, changed variables and solution count equal the brute force, ties broken by
    changed variables and then the vector (FR-001 … 003, SC-001);
  - Σ of the solver's costs equals `dialSteps(level, from: start, to: target)` for every witness;
  - every witness's moves are accepted one by one by `PolarWaveglassPuzzle.apply` from the start and end at the target,
    in the order of clarification 4 (variables order, +1 on a tie, a twist half-way round turning +1) (FR-004);
  - acceptance scenario 1: `r03-g09-fx-small` gives lens0.petals −1, lens0.amplitude −1, lens0.twist −1, count 1;
  - counterexamples (SC-008): `r03-g09-cx-single-lens` gives `unsolvable` with a certificate; `r03-g09-cx-two-modes`
    is unique with lens1.twist +1 three times; from the `r03-g09-cx-long-petal` board the result is not `trivial` but
    the fixture's target, 1 move (lens0.amplitude −1); `r03-g09-cx-swept-shard` gives `unsolvable`;
  - pruning equals plain enumeration (`checkAtFullDepth: true`) on every small level (SC-002);
  - budget cases (SC-003): an over-budget level gives `undecided(work: budget)` for budgets 1 … 16, and with an ample
    budget its result; a physically solved start gives `trivial` with 0 moves; a level with no adjustable dial gives
    `trivial` or `unsolvable` after one node;
  - at least 4 refusals carry `r3-g09.solver` (FR-011): budget 0, budget 100,000,001, a start of the wrong shape and a
    start that is not a board (budget checked first when both are wrong);
  - `contradictsFlag` is true for a solved witness of a level flagged `certifiedImpossible` and false otherwise. — Verified 2026-12-11: PolarWaveglassSolverTests with the shared PolarSolverFixtures (one brute force, m/v builders, 22 small levels at most 384 settings), brute-force equality, acceptance 1, four counterexamples, pruning, budgets, 13 refusals, contradictsFlag; host-core-r2 exit 0 (106 tests in 7 suites)
- [X] T-R03G0902-006 [US1] [US2] Write `Packages/ExperiencesRound03/PolarWaveglass/Core/PolarWaveglassSolver.swift`
  (agent A) per the contract and research W2 … W5, W11, W12 over `ProductSearch`, `CheapestSolution`,
  `PuzzleContrast` and the lifted `RingTurns.costRows` and `steps`:
  - the variables of `PolarWaveglassRim.variables(level)`, each with domain size `domain(level, v).count`;
  - `violated(prefix)` = `firstViolation(level, prefix:)` at every depth (nil below full depth with
    `checkAtFullDepth`);
  - the certificate kept up to 65,536 entries, else nil; default budget 4,000,000, maximum 100,000,000;
  - the target re-judged by the full `firstViolation` and `physicalJudge`; a disagreement reports `undecided`;
  - the contrast per W8; `PolarWitness` and `PolarContrast` with public memberwise initializers (contract). Evidence:
    `--name host-core -- swift test --package-path Packages/ExperiencesRound03 --filter PolarWaveglassCoreTests`; the
    R03-G09-01 pins hold in the same run. — Verified 2026-12-11: PolarWaveglassSolver over ProductSearch, CheapestSolution, PuzzleContrast and RingTurns.costRows/steps (4,000,000 / 100,000,000 / 65,536; target re-judged; public memberwise initializers); host-core exit 1 only on the unpinned RECORD digest, host-core-r2 exit 0

## Phase 4: User Stories 3 and 4 — proof and rejection case (P1)

- [X] T-R03G0902-007 [P] [US3] [US4] Write the tests first (agent B) in
  `Packages/ExperiencesRound03/PolarWaveglass/CoreTests/PolarWaveglassReplayTests.swift`, using
  `PolarSolverFixtures` (no own brute force or move builder):
  - every certificate of the small levels (and of `r03-g09-cx-single-lens` and `r03-g09-cx-swept-shard`) is accepted
    by `verifyCertificate`, which returns the brute-force count; a unique level (count 1) and a multi-solution level
    (two equal lenses swapped) are proven (SC-004);
  - tampered certificates are refused (at least 3): a dead end that some completion solves, a gap, an overlap, a listed
    solution that is not solved, and wrong domain sizes;
  - every contrast is listed by `moves(in:)`, accepted by `apply`, is not solved, and its reason equals `physicalJudge`
    of its setting; where witness moves + 1 ≤ budget and the level is not `certifiedImpossible`, the witness actions,
    the contrast as one action and a commit give exactly a failed commit with that reason (SC-005);
  - one level reports no contrast (a single one-petal lens with only its amplitude adjustable and a window wide enough
    for every amplitude);
  - `verify` is true for every witness within budget, and false for a dropped move, a target off by one twist, a
    witness needing more moves than the budget, and a `certifiedImpossible` level (FR-009). — Verified 2026-12-11: PolarWaveglassReplayTests reuse PolarSolverFixtures (no own brute force); certificates equal brute-force counts on 11 levels, 6 tamper refusals, contrast and failed-commit checks, no-contrast level, verify true/false cases; host-core-r2 exit 0
- [X] T-R03G0902-008 [US3] [US4] Write `Packages/ExperiencesRound03/PolarWaveglass/Core/PolarWaveglassReplay.swift`
  (agent B) per the contract and research W6, W7: `actions(for:)` (ticks 1 … n, commit n + 1; `step(control:
  move.variable.controlID, ...)`), `verify` (shape, puzzle replay, `dialSteps` and play replay), and
  `verifyCertificate` through `RefutationChecker.verify` with `PolarWaveglassRim.violates` per named constraint and the
  full `firstViolation`, never the solver. Evidence: `--name host-core-r2`. — Verified 2026-12-11: PolarWaveglassReplay actions, verify (shape, puzzle and play replay, dialSteps) and verifyCertificate through RefutationChecker with violates/firstViolation, never the solver; host-core-r2 exit 0

## Phase 5: User Story 5 — replay digest and pipeline (P2)

- [X] T-R03G0902-009 [US5] Add the replay-digest and pipeline tests to `PolarWaveglassReplayTests.swift` (agent B), and
  `digest` and `pipelineParts` to `PolarWaveglassReplay.swift`:
  - the digest of a fixed 20-action list on `r03-g09-fx-small` is pinned by the RECORD rule. The list mixes accepted
    steps, a refused fixed-dial step, a stale tick, undo, redo, restart and commits (FR-010);
  - one changed action changes the digest;
  - the digest equals `FingerprintChain.digest(_:)` of the fingerprints collected by hand;
  - `PuzzleValidator.certify`, given the start and the witness moves, reports `valid` with shortest equal to the move
    count on at least 5 small levels (SC-007);
  - `pipelineParts` gives (moves, moveCount, work) (FR-012). Evidence: `--name host-core-r3`. — Verified 2026-12-11: digest of the 20-action fx-small script pinned 50a7445d...53283f64 after two agreeing host launches (host-core, host-record-2); changed action changes it; equals FingerprintChain.digest; certify valid on 6 levels; pipelineParts; host-core-r2 exit 0

## Phase 6: Platforms, CI, regression and close

- [X] T-R03G0902-010 Simulators, as a parallel pair (SC-006): `--name core-27` and `core-26`, each `python3
  scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package
  --destination sim-27.2|sim-26.5 --action test --only-testing PolarWaveglassCoreTests`; the digest pin holds on both.
  Then `math-27` and `math-26` for `Packages/VisualCore` with `--only-testing VisualCoreMathTests/RingTurnsTests`. — Verified 2026-12-11: core-27 and core-26 exit 0 (106 tests in 7 suites each; the replay digest pin holds on both runtimes); math-27 and math-26 exit 0 (RingTurnsTests 12 tests)
- [X] T-R03G0902-011 (lead) Run `--name documented-api -- python3 scripts/check_documented_api.py --sources
  Packages/ExperiencesRound03/PolarWaveglass` (the consumer of the lifted helpers), confirm CI half b's filter
  already names `PolarWaveglass`, and run that half locally in two parts (`ci-mirror-b1` 'HarmonicHelix|PrismSymphony',
  `ci-mirror-b2` 'RippleClockwork|PhasePrism|PolarWaveglass'). — Verified 2026-12-11: documented-api exit 0; ci.yml half b already filters PolarWaveglass; ci-mirror-b1 exit 0 and ci-mirror-b2 exit 0
- [X] T-R03G0902-012 Run the reference regression in two chunks: `--name reference-1` and `--name reference-2`. — Verified 2026-12-11: reference-1 exit 0 (3 steps), reference-2 exit 0 (4 steps)
- [X] T-R03G0902-013 Run the script tests on their own (`--name script-tests -- python3 scripts/test_scripts.py`) and
  the VisualCore host baseline (`--name baseline-host -- swift test --package-path Packages/VisualCore`), never while
  a host chunk of another check runs. — Verified 2026-12-11: script-tests exit 0 (run alone); baseline-host exit 0 (full VisualCore host suite after the RingTurns edit)
- [X] T-R03G0902-014 Docs: add the Polar Waveglass solver and lifted ring helper lessons and commands to
  `docs/automatedtesting.md`, the helpers to `Packages/VisualCore/README.md`, and update the R03-G09 row of
  `README.md`; then `--name docs -- python3 scripts/validate_docs.py`. — Verified 2026-12-11: docs/automatedtesting.md lesson (rim solver, lifted helpers with a bounded exhaustive test, one brute force for two suites), VisualCore README helpers, README R03-G09 row; docs exit 0
- [X] T-R03G0902-015 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then
  `build_catalog.py --check` last (`--name catalog`), seal and record. — Verified 2026-12-11: converge round 1 appended T-016 (done), round 2 appended nothing (converged; no source change since host-core-r2, core-27/26, math-27/26); catalog exit 0 last

No `[device]` or `[owner]` task applies, because this feature is pure logic. No device assertion exists before
ImplementationLock-100; device evidence for R03-G09 is scheduled in the D1 → D3 campaign after the round lock.

## Analyze amendments

- 2026-12-11 analyze round 1 (lead, owner delegation): A1 — `check_documented_api.py` takes one `--sources`
  directory, so T-011 names only the Polar Waveglass sources, which consume the lifted helpers; A2 — T-009 names
  `FingerprintChain.digest(_:)`. Round 2 found no further finding.

## Dependencies and parallel work

001 → {002 → 003 (D)} and 004 (A) → {005 → 006 (C, A); 007 → 008 → 009 (B)} → 010 … 015.

Agents A, B, C and D draft in parallel against the contract, because each depends only on the contract's signatures.
The lead installs in order: D, A, C, B. No agent builds or commits, and no two agents share a file. The MVP is the ring
helpers and board rule with User Stories 1 and 2.

Coverage:

| Requirements | Tasks |
|---|---|
| FR-R03G0902-001, 002, 003, 004, 005, 006 | 003, 005, 006 |
| FR-R03G0902-007 | 004, 005 |
| FR-R03G0902-008 | 006, 007 |
| FR-R03G0902-009 | 007, 008 |
| FR-R03G0902-010, 012 | 009 |
| FR-R03G0902-011 | 005, 006 |
| SC-R03G0902-001 … 003, 008 | 005, 006 |
| SC-R03G0902-004, 005 | 007, 008 |
| SC-R03G0902-006, 007 | 009, 010 |
| SC-R03G0902-009 | 002, 003, 010 |

## Phase 7: Convergence

- [X] T-R03G0902-016 Record in `contracts/polar-waveglass-solver.md`, with a dated convergence amendment, that
  `solve` maps a shared-search refusal other than its budget refusal to `.undecided(work: 0)` instead of trapping
  (shipped in `PolarWaveglassSolver.swift`), per plan §fail-closed paths (partial); evidence `documented-api-r2` and
  `docs-r2` checks. — Verified 2026-12-11: contract carries a dated convergence amendment (undecided(work: 0) for a non-budget search refusal; verifyCertificate's size and length guards); documented-api-r2 and docs-r2 exit 0
