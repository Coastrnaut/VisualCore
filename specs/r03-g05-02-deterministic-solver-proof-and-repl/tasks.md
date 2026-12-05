# Tasks: R03-G05-02 — Color Alchemy Spires: deterministic solver, proof and replay

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/color-alchemy-spires-solver.md](contracts/color-alchemy-spires-solver.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G05-02 --name <check> -- <command>`, with
  relative paths only and a new name for every run.
- **Commits:** commit after each task, with explicit paths and no trailers. Push in batches after
  `python3 scripts/prepush_scan.py` passes.
- **Order:** write the tests before the code they prove.
- **Ownership** (plan §Parallel work and ownership; one writer per file, drafts in scratchpad copies, no builds, no
  commits):
  - Agent A: `BoundedStacks.swift` and `BoundedStacksTests.swift`.
  - Agent B: the additive `ColorAlchemySpiresField.swift` edit and `ColorAlchemySpiresSolver.swift`.
  - Agent C: `ColorAlchemySpiresReplay.swift` and `ColorAlchemySpiresReplayTests.swift`.
  - Agent D: `ColorAlchemySpiresConstraintTests.swift` and `ColorAlchemySpiresSolverTests.swift`.
  - The lead owns the API baseline, the READMEs and the documents, plus installation, every run, every pin, every
    tick and every commit.
- **Fixtures:** the R03-G05-01 fixtures (`ColorAlchemySpiresLevelTests.fixtures()`, read-only) and small levels
  written in Swift in the new test files.
  - There is no random source: every "seed" is a fixed literal level.
  - Values are pinned by the RECORD rule: the test prints the value and records an issue until the lead pins it after
    two agreeing host runs.
  - No placeholder levels, and no generation runs.

## Phase 1: Setup

- [X] T-R03G0502-001 Baseline: record from `git log` that `Packages/VisualCore` and `Packages/ExperiencesRound03`
  last changed at R03-G05-01 (its T-002 … T-014 and T-015 … T-019 commits). R03-G05-01's `baseline-host`, `ci-local`
  and core runs passed on those sources, so nothing is rerun on an unchanged commit. — Verified 2026-12-04: git log shows Packages last changed at 3ad4b5d60 (R03-G05-01 T-002…T-014); R03-G05-01 baseline-host, ci-local and core runs stand, nothing rerun

## Phase 2: Foundational — the shared bounded-stack piece and the constraint evaluators (blocks every story)

- [X] T-R03G0502-002 [P] Write the tests first (agent A) in
  `Packages/VisualCore/Tests/VisualCoreMathTests/BoundedStacksTests.swift`:
  - for alphabets 1 … 6 and heights 0 … 3, `count` equals the length of a brute-force listing of every stack, in the
    order "shorter first, then lexicographic from the bottom", and `stack(at:)` returns that listing entry by entry;
  - `rank(of:)` round-trips every listed stack; out of range (a negative rank, rank = count, a symbol ≥ alphabet, a
    negative symbol, a stack taller than the height) gives nil; `count(alphabet: 2, maxHeight: 62)` is nil;
  - exact cases: `count(6, 3)` = 259, `stack(at: 7, alphabet: 6, maxHeight: 3)` = [0, 0], `rank(of: [5, 5, 5])` = 258;
  - `edit(from:to:)` and `distance` equal a breadth-first push/pop search for every pair of stacks of alphabet 3 and
    height 2; `edit([0, 1, 2], [0, 2])` = (2, [2]). — Verified 2026-12-04: host-math exit 0 (BoundedStacksTests 5 passed; 282 tests in 32 suites)
- [X] T-R03G0502-003 Write `Packages/VisualCore/Sources/VisualCoreMath/BoundedStacks.swift` (agent A) per the contract,
  with `///` docs, preconditions alphabet ≥ 1 and maxHeight ≥ 0, "nil when it would exceed 2⁶²", and O(maxHeight)
  cost. Evidence: `--name host-math -- swift test --package-path Packages/VisualCore --filter VisualCoreMathTests`. — Verified 2026-12-04: host-math exit 0, attestation R03-G05-02.host-math
- [X] T-R03G0502-004 (lead) Update the API baseline (`python3 scripts/check_public_api.py --update`, then `--name
  api`), add a "Bounded stacks" paragraph and a table row to `Packages/VisualCore/README.md`, and record that the
  baseline changed only by `BoundedStacks` (SC-R03G0502-008). — Verified 2026-12-04: api exit 0 (5,398 declarations, undocumented 0; +6 lines, BoundedStacks only); VisualCore README Bounded stacks paragraph and table row
- [X] T-R03G0502-005 [P] Write the tests first (agent D) in
  `Packages/ExperiencesRound03/ColorAlchemySpires/CoreTests/ColorAlchemySpiresConstraintTests.swift`:
  - on every stacking (every plinth any rank of `BoundedStacks`, rocks and fixed spires as stored) of every fixture
    with at most 4,096 stackings and of at least 6 small levels, `ColorAlchemySpiresPuzzle.isSolved` holds exactly
    when every `trayHolds`, `beamHolds` and `pairHolds` holds;
  - the small levels cover a tray kind with one disc needed by two plinths (counterexample 1), a fixed spire beside a
    plinth, a rock in a beam's line, a disc above every beam height, and a beam whose line holds no plinth;
  - a failing judge's reason names a constraint that does not hold: `wrongHue(beam: b)` means `beamHolds(b)` is false,
    and `conflict(c)` means `pairHolds` of c's pair index is false;
  - out-of-range indices: `trayHolds` and `pairHolds` are true, `beamHolds` is false. — Verified 2026-12-04: host-core-r3 exit 0 (ColorAlchemySpiresConstraintTests 9 passed: 12 levels, every stacking, decomposition = isBoard + judge)
- [X] T-R03G0502-006 Write `trayHolds`, `beamHolds` and `pairHolds` in
  `Packages/ExperiencesRound03/ColorAlchemySpires/Core/ColorAlchemySpiresField.swift` (agent B), additively, through
  `trayLeft`, `trace` and the private `disc` (research D4); the judge is not edited. Evidence: `--name host-core --
  swift test --package-path Packages/ExperiencesRound03 --filter ColorAlchemySpiresCoreTests`. The R03-G05-01
  fingerprint, trace-hash, judgement-digest and chain pins pass unchanged. — Verified 2026-12-04: host-core exit 1 only on the RECORD digest pin, host-core-r2 and r3 exit 0 (93 tests in 7 suites; R03-G05-01 pins unchanged; field diff additive only)

## Phase 3: User Stories 1 and 2 — minimal witness, early deciding and budget (P1) 🎯

- [X] T-R03G0502-007 [P] [US1] [US2] Write the tests first (agent D) in
  `Packages/ExperiencesRound03/ColorAlchemySpires/CoreTests/ColorAlchemySpiresSolverTests.swift`:
  - on every fixture with at most 4,096 stackings and at least 20 small fixed levels, the result kind, target, move
    count, changed plinths and solving count equal a brute force over all stackings judged with
    `ColorAlchemySpiresPuzzle.isSolved` only. The brute force costs Σ `BoundedStacks.distance` from the start, with
    ties broken by changed plinths and then by the rank vector;
  - every witness's moves are accepted one by one by `ColorAlchemySpiresPuzzle.apply` from the start and end at the
    target; at least one level needs a disc that another plinth holds at the start (lifts first, clarification 4);
  - early deciding equals plain enumeration (`checkAtFullDepth: true`) on every small level, including a level whose
    only solution builds a pair's second plinth last (counterexample 2) and a beam decided at depth 0;
  - `decisionDepths` equals hand-worked values on 3 levels;
  - budget cases: an over-budget level gives `undecided(work: budget)` and with an ample budget its result;
    cas-10-impossible gives `unsolvable` with a certificate; a solve from a solving start gives `trivial` with 0 moves;
  - at least 4 refusals carry `r3-g05.solver`: budget 0, budget 100,000,001, a start of the wrong cell count, and a
    start that overdraws a kind or changes a fixed spire;
  - the R03-G05-01 tests pass unchanged. — Verified 2026-12-04: host-core-r3 exit 0 (ColorAlchemySpiresSolverTests 17 passed: 26 small levels and 2 fixtures equal brute force; early = plain; cas-10 unsolvable)
- [X] T-R03G0502-008 [US1] [US2] Write
  `Packages/ExperiencesRound03/ColorAlchemySpires/Core/ColorAlchemySpiresSolver.swift` (agent B) per the contract and
  research D1 … D3, D5, D6 and D9 over `ProductSearch` and `BoundedStacks`:
  - plinths in row-major order, each with domain `BoundedStacks.count(kinds, heights)`;
  - constraints: tray kinds, then beams, then `grid.pairs`; the tray at every depth ≥ 1, the others at their depth;
  - "certificate ≤ 65,536 entries"; "counts saturate at 2⁶²";
  - the witness moves lifts first, then places; the contrast per clarification 6.
  Evidence: `--name host-core-r2`. — Verified 2026-12-04: host-core-r2 and r3 exit 0, attestation R03-G05-02.host-core-r3

## Phase 4: User Stories 3 and 4 — proof and rejection case (P1)

- [X] T-R03G0502-009 [P] [US3] [US4] Write the tests first (agent C) in
  `Packages/ExperiencesRound03/ColorAlchemySpires/CoreTests/ColorAlchemySpiresReplayTests.swift`:
  - every certificate of the small levels (and of cas-10-impossible) is accepted by `verifyCertificate`, which returns
    the brute-force count;
  - a unique level (count 1) and a multi-solution level are proven;
  - tampered certificates are refused: a dead end whose constraint holds (`notViolated`), a dead end on a beam before
    its depth (`notViolated`), a gap, an overlap, and a listed solution that does not solve (`notSolved`);
  - every contrast is accepted by `apply`, does not solve, and its reason equals the judge's reason for its board.
    Where the witness moves + 1 < budget and the level is not `certifiedImpossible`, the witness actions, the contrast
    as one action and a commit give exactly `blocked(reason)`;
  - one level reports `noContrast`;
  - `verify` is true for every witness, and false for a dropped move, a target off by one disc, a witness needing more
    moves than the budget, and a witness on a `certifiedImpossible` level. — Verified 2026-12-04: host-core-r3 exit 0 (ColorAlchemySpiresReplayTests 25 passed: certificates prove brute-force counts, tampered refused, contrasts exact, noContrast from a solving start)
- [X] T-R03G0502-010 [US3] [US4] Write
  `Packages/ExperiencesRound03/ColorAlchemySpires/Core/ColorAlchemySpiresReplay.swift` (agent C) per the contract and
  research D7 and D8, with its own plinth, constraint and depth computation. Evidence: `--name host-core-r3`. — Verified 2026-12-04: host-core-r3 exit 0, attestation R03-G05-02.host-core-r3

## Phase 5: User Story 5 — replay digest and pipeline (P2)

- [X] T-R03G0502-011 [US5] Add the replay-digest and pipeline tests to `ColorAlchemySpiresReplayTests.swift` (agent
  C):
  - the digest of a fixed 20-action list on cas-08-mixed is pinned by the RECORD rule. The list mixes places, lifts,
    a rejected action, undo, redo, restart and commit;
  - one changed action changes the digest;
  - the digest equals `FingerprintChain.digest` of the fingerprints collected by hand;
  - `PuzzleValidator.certify`, given the start and the witness moves, reports `valid` with shortest equal to the move
    count on at least 5 small levels;
  - `pipelineParts` gives (moves, move count, work).
  The lead pins the digest after two agreeing host runs. Evidence: `--name host-core-r4`. — Verified 2026-12-04: digest pinned c428d11d… after the interim run and host-core agreed; host-core-r2/r3 exit 0 (certify agrees on ≥ 5 levels)

## Phase 6: Platforms, CI, regression and close

- [X] T-R03G0502-012 Simulators, in parallel pairs (SC-R03G0502-006):
  - `--name core-27` and `core-26`, with `--only-testing ColorAlchemySpiresCoreTests`;
  - `--name math-27` and `math-26`, with `--package Packages/VisualCore --scheme VisualCore-Package --only-testing
    VisualCoreMathTests`.
  Each runs through `python3 scripts/xcodebuild_package.py … --destination sim-27.2|sim-26.5 --action test`. — Verified 2026-12-04: core-27 and core-26 exit 0 (93 tests in 7 suites each, replay digest pinned on both runtimes); math-27 and math-26 exit 0 (282 tests in 32 suites)
- [X] T-R03G0502-013 (lead) Confirm the CI coverage (the unfiltered `round03-host-tests` job and the VisualCore job)
  and run the commands locally: `--name ci-local -- swift test --package-path Packages/ExperiencesRound03` and
  `--name baseline-host -- swift test --package-path Packages/VisualCore`. — Verified 2026-12-04: ci.yml runs swift test --package-path Packages/ExperiencesRound03 unfiltered and the whole VisualCore package; ci-local exit 0 (1,160 tests, ColorAlchemySpires 93); baseline-host exit 0
- [X] T-R03G0502-014 (lead) Run `--name documented-api -- python3 scripts/check_documented_api.py --sources
  Packages/ExperiencesRound03/ColorAlchemySpires`. — Verified 2026-12-04: documented-api exit 0, attestation R03-G05-02.documented-api
- [X] T-R03G0502-015 Run the reference regression in two chunks: `--name reference-1` and `--name reference-2`. — Verified 2026-12-04: reference-1 exit 0, reference-2 exit 0
- [X] T-R03G0502-016 Docs: add the bounded-stack piece and the solver commands to `docs/automatedtesting.md` and
  update the R03-G05 row of `README.md`, then run `--name docs -- python3 scripts/validate_docs.py`. — Verified 2026-12-04: docs/automatedtesting.md (bounded stacks, monotone tray, lifts first, noContrast lesson) and README R03-G05 row; docs exit 0
- [X] T-R03G0502-017 Run the script tests on their own: `--name script-tests`. — Verified 2026-12-04: script-tests exit 0, run on their own (ledger tree unchanged)
- [X] T-R03G0502-018 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then
  `build_catalog.py --check` last (`--name catalog`), seal and record. — Verified 2026-12-04: converge round 1 appended nothing (implement-log); R03-G05-02.catalog exit 0 (build_catalog.py --check last); seal and record follow

No `[device]` or `[owner]` task applies, because this feature is pure logic. No device assertion exists before
ImplementationLock-100.

## Dependencies and parallel work

001 → {002 → 003 → 004 (A, lead); 005 → 006 (D, B)} → {007 → 008 (D, B); 009 → 010 → 011 (C)} → 012 … 018.

Agents A, B, C and D draft in parallel against the contract, because C and D depend only on the contract's
signatures. The lead installs in order: A, B, C, D. No agent builds or commits, and no two agents share a file. The
MVP is the bounded-stack piece and the evaluators, with User Stories 1 and 2.

Coverage:

| Requirements | Tasks |
|---|---|
| FR-R03G0502-001, 002, 005 | 005, 006, 007, 008 |
| FR-R03G0502-003, 004, 006 | 007, 008 |
| FR-R03G0502-007 | 005, 006 |
| FR-R03G0502-008, 009 | 009, 010 |
| FR-R03G0502-010 | 011 |
| FR-R03G0502-011 | 002, 003, 004 |
| FR-R03G0502-012 | 007, 011, 013 |
| SC-R03G0502-001 … 008 | 004, 005, 007, 009, 011, 012, 013, 015 |
