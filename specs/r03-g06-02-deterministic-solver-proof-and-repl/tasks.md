# Tasks: R03-G06-02 — Gradient Locksmith: deterministic solver, proof and replay

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/gradient-locksmith-solver.md](contracts/gradient-locksmith-solver.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G06-02 --name <check> -- <command>`, with
  relative paths only and a new name for every run.
- **Commits:** commit after each task, with explicit paths and no trailers. Push in batches after
  `python3 scripts/prepush_scan.py` passes.
- **Order:** write the tests before the code they prove.
- **Ownership** (plan §Parallel work and ownership; one writer per file, drafts in scratchpad copies, no builds, no
  commits):
  - Agent A: `PuzzleReplay.swift` and `PuzzleReplayTests.swift`.
  - Agent B: the additive `GradientLocksmithPuzzle.swift` edit and `GradientLocksmithSolver.swift`.
  - Agent C: `GradientLocksmithReplay.swift` and `GradientLocksmithReplayTests.swift`.
  - Agent D: `GradientLocksmithSolverTests.swift`.
  - The lead owns the API baseline, the READMEs and the documents, plus installation, every run, every pin, every
    tick and every commit.
- **Fixtures:** the R03-G06-01 fixtures (`GradientLocksmithLevelTests.fixtures()` and the counterexample levels of
  `CounterexampleFixture` in `GradientLocksmithCounterexampleTests.swift`, read-only after T-001) and small levels
  written in Swift in the new test files.
  - There is no random source: every "seed" is a fixed literal level.
  - Values are pinned by the RECORD rule: the test prints the value and records an issue until the lead pins it after
    two agreeing host runs.
  - No placeholder levels, and no generation runs.

## Phase 1: Setup

- [X] T-R03G0602-001 Baseline: record from `git log` that `Packages/VisualCore` and the
  `Packages/ExperiencesRound03/GradientLocksmith` tree last changed at R03-G06-01 (its record commit e9bdf7e93), and
  that R03-G06-01's `baseline-host`, `ci-local` and reference chunks passed on that tree. No new run on an unchanged
  commit (faster gates). (lead, analysis A1) Widen `fileprivate enum CounterexampleFixture` in
  `GradientLocksmithCounterexampleTests.swift` to internal, keeping the members typed by `PlainLock` `fileprivate`;
  evidence `--name host-core-fixtures` (GradientLocksmithCoreTests unchanged in count and result). — Verified
  2026-12-05: Verified 2026-12-05: git log shows Packages/VisualCore and GradientLocksmith last changed at R03-G06-01
  (record e9bdf7e93); CounterexampleFixture widened to internal (PlainLock-typed members fileprivate);
  host-core-fixtures exit 0 (59 tests in 5 suites, unchanged)

## Phase 2: Foundational — the shared replay piece and the board rule (blocks every story)

- [X] T-R03G0602-002 [P] Write the tests first (agent A) in
  `Packages/VisualCore/Tests/VisualCoreSimulationTests/PuzzleReplayTests.swift`:
  - over a toy counter play (a value type with `apply` adding or refusing), `PuzzleReplay.digest` equals
    `FingerprintChain.digest` of the fingerprints collected by hand: start, then one after every action, so
    actions.count + 1 lines; an empty action list hashes the start alone;
  - one changed action changes the digest; a refused action still appends the unchanged state's fingerprint;
  - over toy `PuzzleRules`, `replayed` returns the start for no moves, the expected state for a listed sequence, and nil
    at the first move that `moves(in:)` does not list or `apply` refuses (both cases separately). — Verified 2026-12-05:
    Verified 2026-12-05: PuzzleReplayTests 8 tests (toy counter play digest = hand chain, empty, changed, refused;
    replayed start/listed/unlisted/refused); host-sim exit 0
- [X] T-R03G0602-003 Write `Packages/VisualCore/Sources/VisualCoreSimulation/PuzzleReplay.swift` (agent A) per the
  contract, with `///` docs giving range, cost and determinism. Evidence: `--name host-sim -- swift test --package-path
  Packages/VisualCore --filter PuzzleReplayTests`. — Verified 2026-12-05: Verified 2026-12-05: PuzzleReplay.swift per
  contract (digest, replayed), /// docs; host-sim exit 0 (8 tests)
- [X] T-R03G0602-004 (lead) Update the API baseline (`python3 scripts/check_public_api.py --update`, then `--name api --
  python3 scripts/check_public_api.py`), add a "Puzzle replay" paragraph and a table row to
  `Packages/VisualCore/README.md`, and record that the baseline diff holds only `PuzzleReplay` (SC-R03G0602-008). —
  Verified 2026-12-05: Verified 2026-12-05: baseline 5843 lines, diff +3 (PuzzleReplay enum, digest, replayed) only;
  VisualCore README row and paragraph; api exit 0
- [X] T-R03G0602-005 Add `isBoard(_:)` to
  `Packages/ExperiencesRound03/GradientLocksmith/Core/GradientLocksmithPuzzle.swift` (agent B), additively, per the
  contract: true exactly when the offsets count equals the wheel count, every offset is in 0 … S − 1, and the offsets
  equal `GradientLocksmithLock.prefixOffsets(level, free:)` of their free-wheel values. The judgement and every
  R03-G06-01 pin stay unchanged (FR-R03G0602-007). — Verified 2026-12-05: Verified 2026-12-05: isBoard added in an
  extension (puzzle body unchanged); boardRuleAcceptsReachableSettingsOnly and gearedFollowerOutOfStepIsNotABoard pass;
  host-core-r1 exit 0 (81 tests, R03-G06-01 pins unchanged)

## Phase 3: User Stories 1 and 2 — minimal witness, early deciding and budget (P1) 🎯

- [X] T-R03G0602-006 [P] [US1] [US2] Write the tests first (agent D) in
  `Packages/ExperiencesRound03/GradientLocksmith/CoreTests/GradientLocksmithSolverTests.swift`:
  - decomposition: on every reachable setting of every fixture with at most 4,096 settings and of at least 6 small
    levels, `GradientLocksmithPuzzle.isSolved` holds exactly when `judge` reports every pin held and no conflict;
  - `isBoard` accepts every reachable setting and refuses a moved fixed wheel, a geared wheel out of step, an offset
    of S, a negative offset and a wrong count;
  - on every fixture with at most 4,096 settings and at least 20 small fixed levels, the result kind, target, turn
    count, changed wheels and opening count equal a brute force over all free-wheel values (settings through
    `prefixOffsets`, judged with `isSolved` only), costed by Σ `RingTurns.distance` with ties broken by changed
    wheels and then the value vector;
  - every witness's turns are accepted one by one by `GradientLocksmithPuzzle.apply` from the start and end at the
    target; counterexample 1 (gl-04-gear-against, gl-05-chain: geared followers), counterexample 2 (a level whose
    only opening setting is one turn backward) and counterexample 3 (gl-08-long-chain: outer wheels following wheel 1)
    are covered;
  - early deciding equals plain enumeration (`checkAtFullDepth: true`) on every small level;
  - `constraintCount` and `decisionDepths` equal hand-worked values on 3 levels;
  - budget cases: an over-budget level gives `undecided(work: budget)`, and with an ample budget its result;
    gl-10-twelve and r03-g06-cx-handedness give `unsolvable` with a certificate; a solve from an opening start gives
    `trivial` with 0 turns;
  - at least 4 refusals carry `r3-g06.solver`: budget 0, budget 100,000,001, a start of the wrong count, and a start
    that is not a board (budget checked first when both are wrong). — Verified 2026-12-05: Verified 2026-12-05:
    GradientLocksmithSolverTests 22 tests (decomposition, board rule, brute force on 13 fixtures + 23 small levels,
    every board as start, counterexamples 1-3, early = plain, hand-worked depths, budget, unsolvable certificates,
    trivial, 10 refusals); host-core first run failed on one slow #expect literal (split), host-core-r1 exit 0
- [X] T-R03G0602-007 [US1] [US2] Write
  `Packages/ExperiencesRound03/GradientLocksmith/Core/GradientLocksmithSolver.swift` (agent B) per the contract and
  research D1 … D11 over `ProductSearch`, `ProductRefutation` and `RingTurns`:
  - the free wheels in index order, each with domain S, values ascending;
  - constraints numbered pins then seam places; each checked at its decision depth through `firstViolation` of
    `prefixOffsets`;
  - "certificate ≤ 65,536 entries", else nil; counts never saturate (S^F ≤ 248,832);
  - the witness turns free wheel by free wheel with `RingTurns.plan`'s delta; the contrast per clarification 6.
    Evidence: `--name host-core -- swift test --package-path Packages/ExperiencesRound03 --filter
    GradientLocksmithCoreTests`; the R03-G06-01 pins hold in the same run. — Verified 2026-12-05: Verified 2026-12-05:
    GradientLocksmithSolver.swift over ProductSearch and RingTurns per contract (+ memberwise inits of LockContrast and
    LockWitness); host-core-r1 exit 0 (81 tests in 6 suites)

## Phase 4: User Stories 3 and 4 — proof and rejection case (P1)

- [X] T-R03G0602-008 [P] [US3] [US4] Write the tests first (agent C) in
  `Packages/ExperiencesRound03/GradientLocksmith/CoreTests/GradientLocksmithReplayTests.swift`:
  - every certificate of the small levels (and of gl-10-twelve) is accepted by `verifyCertificate`, which returns the
    brute-force count; a unique level (count 1) and a multi-solution level are proven;
  - tampered certificates are refused: a dead end whose constraint holds, a dead end on a seam before its depth, a
    gap, an overlap, and a listed solution that does not open;
  - every contrast is listed by `moves(in:)`, accepted by `apply`, does not open, and its reason equals the judgement's
    reason for its setting. Where witness turns + 1 < budget and the level is not `certifiedImpossible`, the witness
    actions, the contrast as one action and a commit give exactly `blocked(reason)`;
  - one level reports `noContrast`;
  - `verify` is true for every witness within budget, and false for a dropped turn, a target off by one sector, a
    witness needing more turns than the budget, and a `certifiedImpossible` level. — Verified 2026-12-05: Verified
    2026-12-05: GradientLocksmithReplayTests (26 tests): certificates = brute force on 14 levels, gl-10-twelve and
    cx-handedness count 0, hand-worked certificates and depths, tampered (constraint holds, before depth, gap, overlap,
    not solved, sizes) refused, contrasts exact and blocked(reason), noContrast on gl-r-quiet, verify true/false cases;
    host-core-r3 exit 0
- [X] T-R03G0602-009 [US3] [US4] Write
  `Packages/ExperiencesRound03/GradientLocksmith/Core/GradientLocksmithReplay.swift` (agent C) per the contract and
  research D6: `actions(for:)` (ticks 1 … n, commit n + 1), `verify`, and `verifyCertificate` with its own depth
  computation, judging through `judge`, never `firstViolation`. Evidence: `--name host-core-r2`. — Verified 2026-12-05:
  Verified 2026-12-05: GradientLocksmithReplay.swift (actions, verify, verifyCertificate with own depths through judge,
  never the solver or firstViolation); host-core-r3 exit 0 (107 tests in 7 suites)

## Phase 5: User Story 5 — replay digest and pipeline (P2)

- [X] T-R03G0602-010 [US5] Add the replay-digest and pipeline tests to `GradientLocksmithReplayTests.swift` (agent
  C), and `digest` and `pipelineParts` to `GradientLocksmithReplay.swift`:
  - the digest of a fixed 20-action list on a fixture is pinned by the RECORD rule. The list mixes turns, a rejected
    action, undo, redo, restart and commit;
  - one changed action changes the digest;
  - the digest equals `FingerprintChain.digest` of the fingerprints collected by hand;
  - `PuzzleValidator.certify`, given the start and the witness turns, reports `valid` with shortest equal to the turn
    count on at least 5 small levels;
  - `pipelineParts` gives (turns, turn count, work). Evidence: `--name host-core-r3`. — Verified 2026-12-05: Verified
    2026-12-05: digest over PuzzleReplay pinned 2d9ce46f…1bb5a after two agreeing host runs (host-core-r2 RECORD,
    rerun); changed action changes it; equals hand chain; certify valid with shortest = turn count on >= 5 levels;
    pipelineParts; host-core-r3 exit 0

## Phase 6: Platforms, CI, regression and close

- [X] T-R03G0602-011 Simulators, in parallel pairs (SC-R03G0602-006):
  - `--name core-27` and `core-26`, with `--only-testing GradientLocksmithCoreTests`;
  - `--name sim-27` and `sim-26`, with `--package Packages/VisualCore --scheme VisualCore-Package --only-testing
    VisualCoreSimulationTests/PuzzleReplayTests`. Each runs through `python3 scripts/xcodebuild_package.py …
    --destination sim-27.2|sim-26.5 --action test`. — Verified 2026-12-05: Verified 2026-12-05: core-27 and core-26 exit
    0 (107 tests in 7 suites each, replay digest pinned on both runtimes); sim-27 and sim-26 exit 0 (PuzzleReplayTests 8
    tests)
- [X] T-R03G0602-012 (lead) Confirm the CI coverage (the unfiltered `round03-host-tests` job and the VisualCore job) and
  run the commands locally: `--name ci-local -- swift test --package-path Packages/ExperiencesRound03` and `--name
  baseline-host -- swift test --package-path Packages/VisualCore`. — Verified 2026-12-05: Verified 2026-12-05: ci.yml
  runs swift test --package-path Packages/ExperiencesRound03 unfiltered (line 307) and the whole VisualCore package
  (line 97); ci-local exit 0 (1,503 tests, 7 GradientLocksmith suites passed); baseline-host exit 0
- [X] T-R03G0602-013 (lead) Run `--name documented-api -- python3 scripts/check_documented_api.py --sources
  Packages/ExperiencesRound03/GradientLocksmith`. — Verified 2026-12-05: Verified 2026-12-05: documented-api exit 0
  (every VisualCore API the consumer uses is documented)
- [X] T-R03G0602-014 Run the reference regression in two chunks: `--name reference-1` and `--name reference-2`. —
  Verified 2026-12-05: Verified 2026-12-05: reference-1 exit 0, reference-2 exit 0
- [X] T-R03G0602-015 Docs: add the shared replay piece and the solver commands to `docs/automatedtesting.md` and update
  the R03-G06 row of `README.md`, then run `--name docs -- python3 scripts/validate_docs.py`. — Verified 2026-12-05:
  Verified 2026-12-05: docs/automatedtesting.md (shared replay loop, geared wheels outside the search, fixtures widened
  not copied, slow literal) and README R03-G06 row; docs exit 0 (532 dossiers)
- [X] T-R03G0602-016 Run the script tests on their own: `--name script-tests`. — Verified 2026-12-05: Verified
  2026-12-05: script-tests exit 0, run on their own (ledger tree unchanged)
- [X] T-R03G0602-017 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then `build_catalog.py
  --check` last (`--name catalog`), seal and record. — Verified 2026-12-05: Verified 2026-12-05: converge round 1
  appended nothing (implement-log); R03-G06-02.catalog exit 0 (build_catalog.py --check last); seal and record follow

No `[device]` or `[owner]` task applies, because this feature is pure logic. No device assertion exists before
ImplementationLock-100; device evidence for R03-G06 is scheduled in the D1 → D3 campaign after the round lock.

## Dependencies and parallel work

001 → {002 → 003 → 004 (A, lead); 005 (B)} → {006 → 007 (D, B); 008 → 009 → 010 (C)} → 011 … 017.

Agents A, B, C and D draft in parallel against the contract, because C and D depend only on the contract's
signatures. The lead installs in order: A, B, D, C. No agent builds or commits, and no two agents share a file. The
MVP is the shared replay piece and the board rule, with User Stories 1 and 2.

Coverage:

| Requirements | Tasks |
|---|---|
| FR-R03G0602-001, 002, 005 | 006, 007 |
| FR-R03G0602-003, 004, 006 | 006, 007 |
| FR-R03G0602-007 | 005, 006 |
| FR-R03G0602-008, 009 | 008, 009 |
| FR-R03G0602-010 | 010 |
| FR-R03G0602-011 | 002, 003, 004 |
| FR-R03G0602-012 | 006, 010, 012 |
| SC-R03G0602-001 … 008 | 004, 006, 008, 010, 011, 012, 014 |
