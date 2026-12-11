# Tasks: R03-G08-02 — Phase Prism: deterministic solver, proof and replay

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/phase-prism-solver.md](contracts/phase-prism-solver.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G08-02 --name <check> -- <command>`, with
  relative paths only and a new name for every run.
- **Commits:** commit after each task, with explicit paths and no trailers. Push in batches after
  `python3 scripts/prepush_scan.py` passes.
- **Order:** write the tests before the code they prove.
- **Ownership** (plan §Parallel work and ownership; one writer per file, drafts in scratchpad copies, no builds, no
  commits):
  - Agent A: the additive `PhasePrismPuzzle.swift` edit and `PhasePrismSolver.swift`.
  - Agent B: `PhasePrismReplay.swift` and `PhasePrismReplayTests.swift`.
  - Agent C: `PhasePrismSolverTests.swift`.
  - The lead owns the READMEs and the documents, plus installation, every run, every pin, every tick and every
    commit. No shared VisualCore file changes, so the API baseline must stay unchanged.
- **Fixtures:** the R03-G08-01 fixtures (`PhasePrismLevelTests.fxSmall()`, `PhasePrismCrystalTests.big()`, its
  `vectors`, `sizes` and `plain*` levels, and `PrismCounterexampleFixture.small(phases:harmonic:)`,
  `oneHarmonic(certifiedImpossible:allowedB:)`, `recombine()` with `allSettings`, `fewestMoves`, `reached`,
  `commitAtStart`, `physicallySolves`; all internal and read-only) and small levels written in Swift in the new test
  files, at most 4,096 settings each.
  - There is no random source: every "seed" is a fixed literal level.
  - Values are pinned by the RECORD rule: the test prints the value and records an issue until the lead pins it after
    two agreeing host runs.
  - No placeholder levels, and no generation runs.

## Phase 1: Setup

- [X] T-R03G0802-001 Baseline (lead): record from `git log` that `Packages/VisualCore` and the
  `Packages/ExperiencesRound03/PhasePrism` tree last changed at e69cde36b (R03-G08-01 T-022/T-023, recorded
  f44f3943e), and which R03-G08-01 attestations (`converge-math-host`, `converge-core-27/26`, `ci-mirror`,
  `reference-1/2`) ran on that tree. No new run on an unchanged commit (faster gates). The R03-G08-01 `baseline-host`
  started at 00:34:56 UTC, before e69cde36b (00:41:08 UTC) changed `RingTurns`, so the full VisualCore host baseline is
  rerun here (`baseline-host`, T-013; analysis A1). — Verified 2026-12-06: Verified 2026-12-06: git log shows Packages/VisualCore and PhasePrism last changed at e69cde36b (recorded f44f3943e); converge-math-host, converge-core-27/26, ci-mirror and reference-1/2 attestations ran on that tree; baseline-host started 00:34:56 UTC before the 00:41:08 UTC commit, so T-013 reruns it

## Phase 2: Foundational — the board rule (blocks every story)

- [X] T-R03G0802-002 Add `isBoard(_:)` to `Packages/ExperiencesRound03/PhasePrism/Core/PhasePrismPuzzle.swift`
  (agent A), additively in an extension, per research P10 and clarification 8: |phases| = chamber count,
  |harmonics| = packet count, fixed chambers at their phase, adjustable phases in 0 … 3, every harmonic in its packet's
  allowed list. The puzzle body, the judgement and every R03-G08-01 pin stay unchanged (FR-R03G0802-007). — Verified 2026-12-10: isBoard added in an extension (puzzle body byte-identical); boardRuleAcceptsStartsAndEverySettingAndRefusesTheRest and boardRuleHandProbes pass; host-core exit 0 (100 tests in 7 suites, R03-G08-01 suites and pins unchanged)

## Phase 3: User Stories 1 and 2 — minimal witness, pruning and budget (P1) 🎯

- [X] T-R03G0802-003 [P] [US1] [US2] Write the tests first (agent C) in
  `Packages/ExperiencesRound03/PhasePrism/CoreTests/PhasePrismSolverTests.swift`:
  - `isBoard` accepts every start and every setting of the brute force, and refuses a moved fixed chamber, a phase of
    4 or −1, a harmonic outside its list, a wrong chamber count and a wrong packet count;
  - on every R03-G08-01 fixture and counterexample level with at most 4,096 settings and at least 20 small fixed
    levels, the result kind, target, move count, changed variables and solution count equal a brute force over every
    domain index vector (through `setting(_:values:)`, judged with `physicalJudge == .solved` only), costed by
    `dialSteps` with ties broken by changed variables and then the vector (FR-001 … 003, SC-001);
  - Σ of the solver's costs equals `PhasePrismCrystal.dialSteps(level, from: start, to: target)` for every witness;
  - every witness's moves are accepted one by one by `PhasePrismPuzzle.apply` from the start and end at the target,
    in the order of clarification 4 (variables order, each `RingTurns.plan`, +1 on a tie) (FR-004);
  - acceptance scenario 1: `r03-g08-fx-small` gives harmonic(B, −1), phase(c0, +1), phase(c1, −1);
  - counterexamples (SC-008): `r03-g08-cx-one-harmonic` gives `unsolvable` (count 0) with a certificate; its `-b`
    variant (B allowed 1 … 4) is unique with harmonic(B, +1) ×2 then phase(c0, −1); `r03-g08-cx-recombine` is unique
    at (2, 0) with phase(c0, +1), phase(c1, −1) and is not `trivial`; the half-bead start (0, 2, 3; B = 2) gives
    harmonic(B, −1), phase(c1, −1);
  - pruning equals plain enumeration (`checkAtFullDepth: true`) on every small level (SC-002);
  - budget cases (SC-003): an over-budget level gives `undecided(work: budget)` for budgets 1 … 16, and with an ample
    budget its result; a physically solved start gives `trivial` with 0 moves;
  - at least 4 refusals carry `r3-g08.solver` (FR-011): budget 0, budget 100,000,001, a start of the wrong shape and a
    start that is not a board (budget checked first when both are wrong);
  - `contradictsFlag` is true for a solved witness of a level flagged `certifiedImpossible` and false otherwise. — Verified 2026-12-10: PhasePrismSolverTests 21 tests (brute force on 7 fixtures, 4 counterexample variants and 24 small levels pp-s01…s24, every board as start, acceptance h(1,-1) c(0,+1) c(1,-1), cx-one-harmonic unsolvable work 5, -b/cx-tuned 3 turns, cx-recombine not trivial, half-bead, pruning = plain, budgets 1…20, trivial starts, 15 refusals r3-g08.solver, contradictsFlag); passed on first run, host-core exit 0
- [X] T-R03G0802-004 [US1] [US2] Write `Packages/ExperiencesRound03/PhasePrism/Core/PhasePrismSolver.swift` (agent A)
  per the contract and research P1 … P5, P11, P12 over `ProductSearch`, `CheapestSolution`, `PuzzleContrast` and
  `RingTurns`:
  - the variables of `PhasePrismCrystal.variables(level)`, each with domain size `domain(level, v).count`;
  - `violated(prefix)` = `firstViolation(level, prefix:)` at every depth;
  - the cost table `RingTurns.distance(from: startIndex, to: v, count: size)`; the certificate kept up to 65,536
    entries, else nil; counts never saturate (≤ 1,000,000); default budget 4,000,000, maximum 100,000,000;
  - the target re-judged by the full `firstViolation` and `physicalJudge`; a disagreement reports `undecided`;
  - the contrast per P8. Evidence: `--name host-core -- swift test --package-path Packages/ExperiencesRound03 --filter
    PhasePrismCoreTests`; the R03-G08-01 pins hold in the same run. — Verified 2026-12-10: PhasePrismSolver.swift over ProductSearch, CheapestSolution, PuzzleContrast and RingTurns per contract (defaults 4,000,000 / 100,000,000 / 65,536; target re-judged); host-core exit 0

## Phase 4: User Stories 3 and 4 — proof and rejection case (P1)

- [X] T-R03G0802-005 [P] [US3] [US4] Write the tests first (agent B) in
  `Packages/ExperiencesRound03/PhasePrism/CoreTests/PhasePrismReplayTests.swift`:
  - every certificate of the small levels (and of `r03-g08-cx-one-harmonic`) is accepted by `verifyCertificate`,
    which returns the brute-force count; a unique level (count 1) and a multi-solution level are proven (SC-004);
  - tampered certificates are refused (at least 3): a dead end whose packet some completion delivers, a gap, an
    overlap, a listed solution that is not solved, and wrong domain sizes;
  - every contrast is listed by `moves(in:)`, accepted by `apply`, is not solved, and its reason equals
    `physicalJudge` of its setting; where witness moves + 1 < budget and the level is not `certifiedImpossible`, the
    witness actions, the contrast as one action and a commit give exactly a failed commit with that reason (SC-005);
  - one level reports `noContrast`;
  - `verify` is true for every witness within budget, and false for a dropped move, a target off by one phase, a
    witness needing more moves than the budget, and a `certifiedImpossible` level (FR-009). — Verified 2026-12-10: PhasePrismReplayTests certificate, tamper, contrast, noContrast and verify tests (certificates = brute force on 10 levels, hand certificate of cx-one-harmonic, 6 tamper kinds, failed commit with the contrast reason, pp-still noContrast, budget and flag refusals); host-core exit 0
- [X] T-R03G0802-006 [US3] [US4] Write `Packages/ExperiencesRound03/PhasePrism/Core/PhasePrismReplay.swift` (agent B)
  per the contract and research P6, P7: `actions(for:)` (ticks 1 … n, commit n + 1), `verify` (puzzle replay and play
  replay), and `verifyCertificate` through `RefutationChecker.verify` with `PhasePrismCrystal.violates` per named
  packet and the full `firstViolation`, never the solver. Evidence: `--name host-core-r2`. — Verified 2026-12-10: PhasePrismReplay.swift (actions, verify through puzzle and play replay, verifyCertificate through RefutationChecker with violates per packet and full firstViolation, never the solver); host-core exit 0

## Phase 5: User Story 5 — replay digest and pipeline (P2)

- [X] T-R03G0802-007 [US5] Add the replay-digest and pipeline tests to `PhasePrismReplayTests.swift` (agent B), and
  `digest` and `pipelineParts` to `PhasePrismReplay.swift`:
  - the digest of a fixed 20-action list on `r03-g08-fx-small` is pinned by the RECORD rule. The list mixes turns, a
    rejected action, undo, redo, restart and commit (FR-010);
  - one changed action changes the digest;
  - the digest equals `FingerprintChain.digest` of the fingerprints collected by hand;
  - `PuzzleValidator.certify`, given the start and the witness moves, reports `valid` with shortest equal to the move
    count on at least 5 small levels (SC-007);
  - `pipelineParts` gives (moves, moveCount, work) (FR-012). Evidence: `--name host-core-r3`. — Verified 2026-12-10: digest of the 20-action fx-small script pinned 618f5a6c…1c9a4e21 after two agreeing host launches; one changed action changes it; equals the hand FingerprintChain and SHA-256 of LF lines; certify valid with shortest = moveCount on >= 5 levels; pipelineParts; host-core exit 0 with the pin

## Phase 6: Platforms, CI, regression and close

- [X] T-R03G0802-008 Simulators, as a parallel pair (SC-006): `--name core-27` and `core-26`, each `python3
  scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package
  --destination sim-27.2|sim-26.5 --action test --only-testing PhasePrismCoreTests`; the digest pin holds on both. — Verified 2026-12-10: core-27 and core-26 exit 0 (100 tests in 7 suites each; the replay digest pin holds on both runtimes)
- [X] T-R03G0802-009 (lead) Confirm the API baseline is unchanged (`--name api -- python3
  scripts/check_public_api.py`), that Phase Prism has no package manifest yet, and that CI half b's filter already
  names `PhasePrism`; run that half locally (`--name ci-mirror`). — Verified 2026-12-10: api exit 0 (baseline unchanged, no shared declaration added); no docs/apps/phase-prism manifest yet; ci.yml half b already filters PhasePrism; ci-mirror exit 0
- [X] T-R03G0802-010 (lead) Run `--name documented-api -- python3 scripts/check_documented_api.py --sources
  Packages/ExperiencesRound03/PhasePrism`. — Verified 2026-12-10: documented-api exit 0
- [X] T-R03G0802-011 Run the reference regression in two chunks: `--name reference-1` and `--name reference-2`. — Verified 2026-12-10: reference-1 exit 0 (3 steps), reference-2 exit 0 (4 steps)
- [X] T-R03G0802-012 Docs: add the Phase Prism solver lessons and commands to `docs/automatedtesting.md` and update the
  R03-G08 row of `README.md`, then run `--name docs -- python3 scripts/validate_docs.py`. — Verified 2026-12-10: docs/automatedtesting.md lesson (exact optics solver over shared pieces, model-chosen small levels, digest pinned after two launches) and Last updated; README R03-G08 row, round-three count 72 and state date; docs and docs-r2 exit 0
- [X] T-R03G0802-013 Run the script tests on their own (`--name script-tests -- python3 scripts/test_scripts.py`) and
  the VisualCore host baseline (`--name baseline-host -- swift test --package-path Packages/VisualCore`, analysis
  A1), never while a host chunk of another check runs. — Verified 2026-12-10: script-tests exit 0 (run alone); baseline-host exit 0 (full VisualCore host suite after e69cde36b, analysis A1)
- [X] T-R03G0802-014 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then
  `build_catalog.py --check` last (`--name catalog`), seal and record. — Verified 2026-12-10: converge round 1 appended T-015, round 2 T-016 (both done), round 3 appended nothing (converge-core-27/26 exit 0); catalog exit 0 last

No `[device]` or `[owner]` task applies, because this feature is pure logic. No device assertion exists before
ImplementationLock-100; device evidence for R03-G08 is scheduled in the D1 → D3 campaign after the round lock.

## Dependencies and parallel work

001 → 002 (A) → {003 → 004 (C, A); 005 → 006 → 007 (B)} → 008 … 014.

Agents A, B and C draft in parallel against the contract, because B and C depend only on the contract's signatures.
The lead installs in order: A, C, B. No agent builds or commits, and no two agents share a file. The MVP is the board
rule with User Stories 1 and 2.

Coverage:

| Requirements | Tasks |
|---|---|
| FR-R03G0802-001, 002, 003, 004, 005, 006 | 003, 004 |
| FR-R03G0802-007 | 002, 003 |
| FR-R03G0802-008 | 004, 005 |
| FR-R03G0802-009 | 005, 006 |
| FR-R03G0802-010, 012 | 007 |
| FR-R03G0802-011 | 003, 004 |
| SC-R03G0802-001 … 003, 008 | 003, 004 |
| SC-R03G0802-004, 005 | 005, 006 |
| SC-R03G0802-006, 007 | 007, 008 |

## Phase 7: Convergence

- [X] T-R03G0802-015 Merge the duplicated test helpers of `PhasePrismSolverTests.swift` and
  `PhasePrismReplayTests.swift` per the owner reuse ruling of 2026-12-03 and plan §Project Structure (unrequested):
  one brute force (`PrismSolverFixtures`/`PhasePrismSolverTests.brute(_:start:)`), one pair of move builders (`c`,
  `h`), and the domain sizes and index vectors of `PhasePrismCrystalTests.sizes`/`vectors`, used by both suites, with
  every assertion, count and the digest pin unchanged; evidence a host run of `PhasePrismCoreTests` (100 tests in 7
  suites). — Verified 2026-12-10: PhasePrismReplayTests now uses the solver suite's single brute force (ST.brute, physicalJudge only), its c/h move builders and PhasePrismCrystalTests.sizes/vectors; its own copies removed; every assertion and the digest pin unchanged; host-converge-1 exit 0 (100 tests in 7 suites)

## Phase 8: Convergence

- [X] T-R03G0802-016 Record the public memberwise initializers of `PrismWitness` and `PrismContrast` (shipped in
  `PhasePrismSolver.swift`, used by `PhasePrismReplayTests` for tampered witnesses, as Bessel Fountain's witness
  types have them) in `contracts/phase-prism-solver.md` with a dated convergence amendment, per plan §Public API
  (unrequested); evidence `documented-api` and `docs` checks. — Verified 2026-12-10: contract lists both public initializers with a dated convergence amendment (also the two narrowing checks of verify and verifyCertificate); documented-api-r2 and docs exit 0
