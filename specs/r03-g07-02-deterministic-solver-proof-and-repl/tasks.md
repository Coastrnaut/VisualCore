# Tasks: R03-G07-02 — Bessel Fountain: deterministic solver, proof and replay

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/bessel-fountain-solver.md](contracts/bessel-fountain-solver.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G07-02 --name <check> -- <command>`, with
  relative paths only and a new name for every run.
- **Commits:** commit after each task, with explicit paths and no trailers. Push in batches after
  `python3 scripts/prepush_scan.py` passes.
- **Order:** write the tests before the code they prove.
- **Ownership** (plan §Parallel work and ownership; one writer per file, drafts in scratchpad copies, no builds, no
  commits):
  - Agent A: `CheapestSolution.swift`, `PuzzleContrast.swift` and their test files.
  - Agent B: the additive `BesselFountainPuzzle.swift` edit and `BesselFountainSolver.swift`.
  - Agent C: `BesselFountainReplay.swift` and `BesselFountainReplayTests.swift`.
  - Agent D: `BesselFountainSolverTests.swift`.
  - The lead owns the API baseline, the package manifest, the READMEs and the documents, plus installation, every
    run, every pin, every tick and every commit.
- **Fixtures:** the R03-G07-01 fixtures (`BesselFountainLevelTests.fixtures()` with its `reachableCounts` and
  `risingCounts`, and `FountainCounterexampleFixture.small()`, `first()`, `second()`, `third()`; all internal and
  read-only), the new `r03-g07-cx-pump-forgotten` (research D14) and small levels written in Swift in the new test
  files, at most 4,096 settings each.
  - There is no random source: every "seed" is a fixed literal level.
  - Values are pinned by the RECORD rule: the test prints the value and records an issue until the lead pins it after
    two agreeing host runs.
  - No placeholder levels, and no generation runs.

## Phase 1: Setup

- [X] T-R03G0702-001 Baseline (lead): record from `git log` that `Packages/VisualCore` and the
  `Packages/ExperiencesRound03/BesselFountain` tree last changed at R03-G07-01 (1a87563ce and later, record 8fe8b9993),
  and that R03-G07-01's `baseline-host`, `ci-local` halves and reference chunks passed on that tree. No new run on an
  unchanged commit (faster gates). — Verified 2026-12-06: Verified 2026-12-06: git log shows Packages/VisualCore and BesselFountain last changed at 1a87563ce (R03-G07-01 T-022/023, recorded 8fe8b9993); R03-G07-01 baseline-host, ci-local halves and reference chunks passed on that tree; no rerun on an unchanged commit

## Phase 2: Foundational — the shared pieces and the board rule (blocks every story)

- [X] T-R03G0702-002 [P] Write the tests first (agent A) in
  `Packages/VisualCore/Tests/VisualCoreSimulationTests/CheapestSolutionTests.swift`:
  - nothing kept before the first record (`best` nil, `bestCost`, `bestChanged`, `fewestChanged` Int.max, `recorded`
    0);
  - a cheaper vector replaces the kept one; an equal cost with fewer changed positions replaces it; an equal pair keeps
    the first (odometer order gives the lexicographically least);
  - `fewestChanged` is the minimum over every accepted record, also when the cheapest vector changes more positions;
  - `record` returns false and changes nothing for a wrong length, a value of −1 and a value equal to the row length;
  - the costs `[[0, 1, 1], [0, 1, 2, 1]]` with start `[0, 0]` over all 12 vectors in odometer order keep `[0, 0]`
    (cost 0) and count 12. — Verified 2026-12-06: Verified 2026-12-06: CheapestSolutionTests 9 tests (fresh keeper, cheaper/fewer-changed replace, equal pair keeps first, fewestChanged below bestChanged, malformed and costs-count refusals, 12-vector odometer sweeps); first run host-sim exit 1 (mutating record inside #expect), fixed by binding the result; host-sim-r1 exit 0
- [X] T-R03G0702-003 [P] Write the tests first (agent A) in
  `Packages/VisualCore/Tests/VisualCoreSimulationTests/PuzzleContrastTests.swift` over toy `PuzzleRules` (a counter
  with moves +1, −1, +2, a refused +2 at the top, solved at a fixed value):
  - the first accepted move whose result the reason closure judges failing is returned with that reason;
  - a refused move is skipped even when listed first;
  - nil when every accepted move still solves, and nil for no moves. — Verified 2026-12-06: Verified 2026-12-06: PuzzleContrastTests 6 tests (first accepted failing move with reason, earliest wins, refused listed-first skipped, nil when every accepted move solves, all refused, no moves); host-sim-r1 exit 0
- [X] T-R03G0702-004 Write `Packages/VisualCore/Sources/VisualCoreSimulation/CheapestSolution.swift` and
  `PuzzleContrast.swift` (agent A) per the contract, with `///` docs giving range, cost and determinism. Evidence:
  `--name host-sim -- swift test --package-path Packages/VisualCore --filter
  'CheapestSolutionTests|PuzzleContrastTests'`. — Verified 2026-12-06: Verified 2026-12-06: CheapestSolution.swift and PuzzleContrast.swift per contract with /// docs; host-sim-r1 exit 0 (15 tests)
- [X] T-R03G0702-005 (lead) Update the API baseline (`python3 scripts/check_public_api.py --update`, then `--name api
  -- python3 scripts/check_public_api.py`), add "Cheapest solution" and "Puzzle contrast" paragraphs and table rows to
  `Packages/VisualCore/README.md`, and record that the baseline diff holds only the two pieces (SC-R03G0702-008). — Verified 2026-12-06: Verified 2026-12-06: baseline 6212 lines, diff +12 (CheapestSolution struct and members, PuzzleContrast enum and first) only; VisualCore README row and paragraph; api exit 0
- [X] T-R03G0702-006 Add `isBoard(_:)` to `Packages/ExperiencesRound03/BesselFountain/Core/BesselFountainPuzzle.swift`
  (agent B), additively in an extension, per research D13: one term per slot; fixed slots at their term; amplitude
  slots at their mode; full slots' modes in their allowed list; every |level| ≤ L; Σ |level| ≤ pump. The judgement
  and every R03-G07-01 pin stay unchanged (FR-R03G0702-007). — Verified 2026-12-06: Verified 2026-12-06: isBoard added in an extension (puzzle body unchanged, pump counted over every slot as stepped does); boardRuleAcceptsSettingsWithinThePumpOnly and boardRuleHandProbes pass; host-core-r2 exit 0 (104 tests, R03-G07-01 suites and pins unchanged)

## Phase 3: User Stories 1 and 2 — minimal witness, pruning and budget (P1) 🎯

- [X] T-R03G0702-007 [P] [US1] [US2] Write the tests first (agent D) in
  `Packages/ExperiencesRound03/BesselFountain/CoreTests/BesselFountainSolverTests.swift`:
  - `isBoard` accepts every start and every setting reachable in the brute force, and refuses a moved fixed slot, an
    amplitude slot at another mode, a full slot's mode outside its list, a level of L + 1, an overrun pump and a wrong
    count;
  - on every R03-G07-01 fixture and counterexample level with at most 4,096 settings and at least 20 small fixed
    levels, the result kind, target, step count, changed slots and raising count equal a brute force over every domain
    index vector (through `assigned`, judged with `judge(...).rises` and Σ |level| ≤ pump only), costed by
    `stepCount` with ties broken by changed slots and then the vector; the raising counts equal
    `BesselFountainLevelTests.risingCounts` where both apply;
  - every witness's steps are accepted one by one by `BesselFountainPuzzle.apply` from the start and end at the target;
  - acceptance scenario 1: `r03-g07-fx-small` gives the target (3, +1), (2, −1) and the steps mode(0, −1), level(0,
    +1), level(1, −1) (counterexample 1, the wrap);
  - counterexample 2: `r03-g07-cx-pump-forgotten` and `r03-g07-cx-pump` give `unsolvable` with a certificate;
  - counterexample 3: `r03-g07-cx-greedy` keeps its raising setting; pruning equals plain enumeration
    (`checkAtFullDepth: true`) on every small level;
  - a level with a sign change (+2 → −1) and a level whose fixed part alone fails a crown (one root dead end);
  - `constraintCount` and `stepCount` equal hand-worked values on 3 levels;
  - budget cases: an over-budget level gives `undecided(work: budget)`, and with an ample budget its result; a solve
    from a rising start gives `trivial` with 0 steps;
  - at least 4 refusals carry `r3-g07.solver`: budget 0, budget 100,000,001, a start of the wrong count and a start
    that is not a board (budget checked first when both are wrong). — Verified 2026-12-06: Verified 2026-12-06: BesselFountainSolverTests 21 tests (board rule, brute force on 10 fixtures + 4 counterexamples + cx-pump-forgotten + 24 small levels, every board as start, named outcomes incl. fx-small wrap and sign change, pruning = plain, root dead end, hand-worked counts, budget 1..16 on cx-pump, trivial starts, 11 refusals); passed on first run host-core, host-core-r2 exit 0
- [X] T-R03G0702-008 [US1] [US2] Write `Packages/ExperiencesRound03/BesselFountain/Core/BesselFountainSolver.swift`
  (agent B) per the contract and research D1 … D8 over `ProductSearch`, `ProductRefutation`, `CheapestSolution`,
  `PuzzleContrast` and `RingTurns`:
  - the adjustable slots in slot order, each with domain `domain(level, slot:)`, values ascending;
  - `violated(prefix)` = `firstViolation(level, assigned: assigned(level, prefix:))?.constraint` at every depth;
  - the cost table per research D4; the certificate kept up to 65,536 entries, else nil; counts never saturate
    (≤ 1,000,000);
  - the witness steps in the pump-safe order of research D5; the contrast per D8. Evidence: `--name host-core --
    swift test --package-path Packages/ExperiencesRound03 --filter BesselFountainCoreTests`; the R03-G07-01 pins hold
    in the same run. — Verified 2026-12-06: Verified 2026-12-06: BesselFountainSolver.swift over ProductSearch, CheapestSolution, PuzzleContrast and RingTurns per contract (pump-safe two-phase steps); host-core-r2 exit 0 (104 tests in 7 suites)

## Phase 4: User Stories 3 and 4 — proof and rejection case (P1)

- [X] T-R03G0702-009 [P] [US3] [US4] Write the tests first (agent C) in
  `Packages/ExperiencesRound03/BesselFountain/CoreTests/BesselFountainReplayTests.swift`:
  - every certificate of the small levels (and of `r03-g07-cx-pump` and `r03-g07-cx-pump-forgotten`) is accepted by
    `verifyCertificate`, which returns the brute-force count; a unique level (count 1) and a multi-solution level
    (the `rim()` fixture's 107 or `twelve()`'s 3) are proven;
  - tampered certificates are refused: a dead end whose constraint some completion meets, a gap, an overlap, a listed
    solution that does not rise, a listed solution beyond the pump, and wrong domain sizes;
  - every contrast is listed by `moves(in:)`, accepted by `apply`, does not rise, and its reason equals the
    judgement's reason for its setting. Where witness steps + 1 < budget and the level is not `certifiedImpossible`,
    the witness actions, the contrast as one action and a commit give exactly `blocked(reason)`;
  - one level reports `noContrast`;
  - `verify` is true for every witness within budget, and false for a dropped step, a target off by one level, a
    witness needing more steps than the budget, and a `certifiedImpossible` level. — Verified 2026-12-06: Verified 2026-12-06: BesselFountainReplayTests 26 tests (certificates = brute force, hand certificates of cx-pump and cx-pump-forgotten, tampered refusals incl. over-pump solution and sizes, contrasts exact and blocked(reason), noContrast on r03-g07-r-wide, verify true/false cases); host-core-r2 exit 0
- [X] T-R03G0702-010 [US3] [US4] Write `Packages/ExperiencesRound03/BesselFountain/Core/BesselFountainReplay.swift`
  (agent C) per the contract and research D6, D7: `actions(for:)` (ticks 1 … n, commit n + 1), `verify`, and
  `verifyCertificate` through `BesselFountainBasin.violates` and the full `firstViolation`, never the solver. Evidence:
  `--name host-core-r2`. — Verified 2026-12-06: Verified 2026-12-06: BesselFountainReplay.swift (actions, verify, verifyCertificate through Basin.violates and full firstViolation, never the solver); host-core-r2 exit 0

## Phase 5: User Story 5 — replay digest and pipeline (P2)

- [X] T-R03G0702-011 [US5] Add the replay-digest and pipeline tests to `BesselFountainReplayTests.swift` (agent C),
  and `digest` and `pipelineParts` to `BesselFountainReplay.swift`:
  - the digest of a fixed 20-action list on `r03-g07-fx-small` is pinned by the RECORD rule. The list mixes steps, a
    rejected action, undo, redo, restart and commit;
  - one changed action changes the digest;
  - the digest equals `FingerprintChain.digest` of the fingerprints collected by hand;
  - `PuzzleValidator.certify`, given the start and the witness steps, reports `valid` with shortest equal to the step
    count on at least 5 small levels;
  - `pipelineParts` gives (steps, step count, work). Evidence: `--name host-core-r3`. — Verified 2026-12-06: Verified 2026-12-06: digest over PuzzleReplay pinned cb7a784f…4d8e09 after two agreeing host runs (host-core-replay, host-core RECORD); changed action changes it; equals hand chain and SHA-256 of LF lines; certify valid with shortest = step count on >= 5 levels; pipelineParts; host-core-r2 exit 0

## Phase 6: Platforms, CI, regression and close

- [X] T-R03G0702-012 Simulators, in parallel pairs (SC-R03G0702-006):
  - `--name core-27` and `core-26`, with `--only-testing BesselFountainCoreTests`;
  - `--name sim-27` and `sim-26`, with `--package Packages/VisualCore --scheme VisualCore-Package --only-testing
    VisualCoreSimulationTests/CheapestSolutionTests --only-testing VisualCoreSimulationTests/PuzzleContrastTests`.
    Each runs through `python3 scripts/xcodebuild_package.py … --destination sim-27.2|sim-26.5 --action test`. — Verified 2026-12-06: Verified 2026-12-06: core-27 and core-26 exit 0 (104 tests in 7 suites each, replay digest pinned on both runtimes); sim-27 and sim-26 exit 0 (CheapestSolutionTests and PuzzleContrastTests, 15 tests)
- [X] T-R03G0702-013 (lead) Confirm that Bessel Fountain has no package manifest yet (analysis A1), confirm the CI
  coverage (the unfiltered `round03-host-tests` job and the VisualCore job) and run the commands locally:
  `--name ci-local-a` and `ci-local-b` (the two halves) and `--name baseline-host -- swift test --package-path
  Packages/VisualCore`. — Verified 2026-12-06: Verified 2026-12-06: no docs/apps/bessel-fountain manifest yet (analysis A1); ci.yml runs Packages/VisualCore (line 97) and Packages/ExperiencesRound03 unfiltered (line 307); ci-local-a exit 0 (195 tests incl. 7 Bessel suites), ci-local-b exit 0, baseline-host exit 0 (12 test runs, 3,009 tests)
- [X] T-R03G0702-014 (lead) Run `--name documented-api -- python3 scripts/check_documented_api.py --sources
  Packages/ExperiencesRound03/BesselFountain`. — Verified 2026-12-06: Verified 2026-12-06: documented-api exit 0 (every VisualCore API Bessel Fountain uses is documented, CheapestSolution and PuzzleContrast included)
- [X] T-R03G0702-015 Run the reference regression in two chunks: `--name reference-1` and `--name reference-2`. — Verified 2026-12-06: Verified 2026-12-06: reference-1 exit 0 (3/3 steps), reference-2 exit 0 (4/4 steps)
- [X] T-R03G0702-016 Docs: add the shared keeper and contrast and the solver commands to `docs/automatedtesting.md`
  and update the R03-G07 row of `README.md`, then run `--name docs -- python3 scripts/validate_docs.py`. — Verified 2026-12-06: Verified 2026-12-06: docs/automatedtesting.md (shared keeper and contrast, no mutating calls inside #expect, pump-safe witness order, Last updated) and README R03-G07 row; docs exit 0
- [X] T-R03G0702-017 Run the script tests on their own: `--name script-tests`. — Verified 2026-12-06: Verified 2026-12-06: script-tests-r1 exit 0 (python3 scripts/test_scripts.py, run alone; an earlier script-tests run used unittest discovery and is superseded)
- [X] T-R03G0702-018 Run `/speckit-converge` and `/speckit-implement` until nothing is appended (earlier solvers adopt
  the shared pieces there only per research D12); then `build_catalog.py --check` last (`--name catalog`), seal and
  record. — Verified 2026-12-06: 2026-12-06: converge round 1 appended T-019/T-020 (done), round 2 appended nothing; catalog exit 0

No `[device]` or `[owner]` task applies, because this feature is pure logic. No device assertion exists before
ImplementationLock-100; device evidence for R03-G07 is scheduled in the D1 → D3 campaign after the round lock.

## Dependencies and parallel work

001 → {002, 003 → 004 → 005 (A, lead); 006 (B)} → {007 → 008 (D, B); 009 → 010 → 011 (C)} → 012 … 018.

Agents A, B, C and D draft in parallel against the contract, because B, C and D depend only on the contract's
signatures. The lead installs in order: A, B, D, C. No agent builds or commits, and no two agents share a file. The
MVP is the shared pieces and the board rule, with User Stories 1 and 2.

Coverage:

| Requirements | Tasks |
|---|---|
| FR-R03G0702-001, 002, 005 | 007, 008 |
| FR-R03G0702-003, 004, 006 | 007, 008 |
| FR-R03G0702-007 | 006, 007 |
| FR-R03G0702-008, 009 | 009, 010 |
| FR-R03G0702-010 | 011 |
| FR-R03G0702-011 | 007, 008 |
| FR-R03G0702-012 | 002 … 005, 011, 013, 018 |
| SC-R03G0702-001 … 008 | 005, 007, 009, 011, 012, 013, 015 |

## Phase 7: Convergence

- [X] T-R03G0702-019 Adopt the shared pieces in the earlier solvers per FR-R03G0702-012 and research D12 (partial):
  replace the private `Tracker` of `GradientLocksmithSolver`, `HarmonicArchipelagoSolver` and
  `ColorAlchemySpiresSolver` with `CheapestSolution` (a tabulated cost row per variable; Harmonic Archipelago's
  `fewestMoves` from `fewestChanged`), and the private contrast loop of `GradientLocksmithSolver`,
  `RippleClockworkSolver`, `PrismSymphonySolver` and `HarmonicArchipelagoSolver` with `PuzzleContrast.first`, each
  only with its committed suite unchanged and passing (host, then the ci-local halves), and rewrite every touched
  game's package manifest (`check_package_manifest.py --experience <id> --write`) in the same commit. Prism
  Symphony's tracker and Color Alchemy Spires' and Harmonic Helix's contrast loops keep their own rule (research §0). — Verified 2026-12-06: 2026-12-06: host-adopt exit 0 (five Core suites, test files unchanged), ci-local-a-r2 and ci-local-b-r2 exit 0, five manifests rewritten and PASS
- [X] T-R03G0702-020 Merge the duplicated test fixture and brute force of `BesselFountainSolverTests.swift` and
  `BesselFountainReplayTests.swift` per the owner reuse ruling and plan §Project Structure (unrequested): one
  `r03-g07-cx-pump-forgotten` builder (`FountainSolverFixtures.pumpForgotten()`) and one brute force, used by both
  suites, with every assertion and count unchanged; evidence a host run of `BesselFountainCoreTests`. — Verified 2026-12-06: 2026-12-06: ci-local-a-r2 exit 0, BesselFountainCoreTests 104 tests in 7 suites unchanged
