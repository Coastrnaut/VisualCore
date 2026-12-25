# Tasks: R03-G14-02 — Surface Sonata: deterministic solver, proof and replay

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/surface-sonata-solver.md](contracts/surface-sonata-solver.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G14-02 --name <check> -- <command>`, with
  relative paths only and a new name for every run.
- **Commits:** commit after each task, with explicit paths and no trailers. Push in batches after
  `python3 scripts/prepush_scan.py` passes.
- **Order:** write the tests before the code they prove.
- **Ownership** (plan §Parallel work and ownership; one writer per file, drafts in scratchpad copies, no builds, no
  commits):
  - Agent A: the additive `SurfaceSonataPuzzle.swift` edit and `SurfaceSonataSolver.swift`.
  - Agent B: `SurfaceSonataReplay.swift` and `SurfaceSonataReplayTests.swift`.
  - Agent C: `SurfaceSonataSolverTests.swift`, which also holds the one shared brute force, breadth-first count, turn
    builders and the small-level fixtures the replay tests use (no second copy in `SurfaceSonataReplayTests.swift`).
  - The lead owns the README and the documents, plus installation, every run, every pin, every tick and every commit.
    No shared (VisualCore) file changes, so the API baseline is untouched.
- **Fixtures:** the R03-G14-01 fixtures (`SonataFixtures` in `SurfaceSonataTestFixtures.swift`: `fxSmall()`,
  `cxTeeter()`, `cxClash()`, `cxSteep()`, `solo()`, `wrap()`, `duo()`, `beads4()`, `wide()`, `trio()`, `fixtures()`,
  `fxSolution`, `fxWitness`, `dials(_:_:)`; internal and read-only), the spec's counterexample levels
  (`r03-g14-cx-line`, `-cx-flag`, `-cx-stop`), the keeper levels (`-cx-keep`, `-cx-cheap`), `r03-g14-cx-still`
  (clarify Q5) and the 20 seeded levels `r03-g14-sf-01 … 20` (research S7, transcribed into Swift by agent C), each at
  most 2,304 settings; `trio()` (110,592 settings) is solved once per suite and not brute-forced.
  - There is no random source in the tests: every "seed" is a fixed literal level (the model drew the `sf-*` levels
    with seed 1402 once; the tests hold the literals).
  - Expected values come from the independent model (spec §Model predictions, research S7,
    `.autonomy/private/lead-scripts/g1402/predictions.md`); values the model does not give (the replay digest) are
    pinned by the RECORD rule: printed, then pinned by the lead after two agreeing host runs.
  - No placeholder levels, and no generation runs.

## Phase 1: Setup

- [X] T-R03G1402-001 Baseline (lead): record from `git log` that `Packages/ExperiencesRound03/SurfaceSonata` last
  changed at bfdd83e2a (R03-G14-01) and `Packages/VisualCore` at b05242f8a (R03-G13-03 lifts), and which attestations
  ran on those trees (R03-G14-01's host and simulator runs; R03-G13-03's `baseline-host`). This feature changes no
  VisualCore file, so `baseline-host` is not rerun on an unchanged tree unless the tree moves. — Verified 2026-12-25: git log shows Packages/ExperiencesRound03/SurfaceSonata last changed at bfdd83e2a (R03-G14-01) and Packages/VisualCore at b05242f8a (R03-G13-03 lifts, whose baseline-host ran on that tree); no VisualCore change in this feature

## Phase 2: Foundational — the board rule (blocks every story)

- [X] T-R03G1402-002 Add `isBoard(_:)` to `Packages/ExperiencesRound03/SurfaceSonata/Core/SurfaceSonataPuzzle.swift`
  (agent A), additively in an extension, per clarify Q4 and research S3: true exactly when `state.frequencies.count`
  and `state.phases.count` both equal `level.amplitudes.count`, every frequency lies in 1 … 4, every phase in 0 … 11
  and every pinned patch holds its level frequency and phase. The puzzle body, the membrane and every R03-G14-01 pin
  stay unchanged (FR-R03G1402-007). — Verified 2026-12-25: isBoard appended to SurfaceSonataPuzzle.swift in an extension; SurfaceSonataSolverTests' board-rule test passed; host-core-r3 exit 0 (109 tests in 7 suites) with every R03-G14-01 pin

## Phase 3: User Stories 1 and 2 — minimal witness, enumeration and budget (P1) 🎯

- [X] T-R03G1402-003 [P] [US1] [US2] Write the tests first (agent C) in
  `Packages/ExperiencesRound03/SurfaceSonata/CoreTests/SurfaceSonataSolverTests.swift`, with one internal
  `SonataSolverFixtures` (the `sf-*`, counterexample, keeper and `cx-still` levels; brute force `brute(_:start:)` over
  every setting of the turnable patches through `setting(_:values:)`, judged with `physicalJudge == .solved` only and
  costed by Σ |Δf| + ring Δphase; a breadth-first move count over `SurfaceSonataPuzzle`; turn builders) that the replay
  tests reuse:
  - `isBoard` accepts every start and every setting of the brute force, and refuses a moved pinned patch, a frequency
    of 0 or 5, a phase of −1 or 12 and a wrong frequency or phase count;
  - on every R03-G14-01 fixture except `trio`, the 20 `sf-*` levels, the counterexamples and the keeper levels, the
    result kind, target, move count, changed entries and solution count equal the brute force, ties broken by changed
    entries and then odometer order (FR-001 … 003, SC-001, SC-002); the move count equals the breadth-first count;
    the §Model predictions table (result, turns, solutions, work, certificate entries) holds for all 10 fixed levels
    (`trio`: solved, f3 −1, p3 +1, 2,585 solutions, work 122,357, 110,592 entries); research S7's table holds for the
    20 `sf-*` levels;
  - every witness's turns are accepted one by one by `SurfaceSonataPuzzle.apply` from the start and end at the target,
    patch by patch with frequency turns before phase turns and ring plans for phases (+1 on the tie at 6) (FR-004);
  - acceptance scenario: `r03-g14-fx-small` gives exactly `SonataFixtures.fxWitness`, 1 solution, work 2,549, 2,304
    entries; `r03-g14-solo` gives p0 −1 ×5, 2 solutions;
  - counterexamples (SC-008): `r03-g14-cx-line` gives f0 −1 ×3 (frequency 1 phase 5; 2 solutions, work 53, 48
    entries); `-cx-flag` gives p0 −1 ×4 with `contradictsFlag` true; `-cx-stop` gives p0 −1 ×2 (8 solutions);
    `cx-teeter`/`cx-clash` give `unsolvable`, work 53, 48 entries; `-cx-keep` keeps frequency 2 phase 10 (1 changed
    entry) and `-cx-cheap` keeps 3 turns with 2 changed entries;
  - budget cases (SC-003): fx-small gives `undecided(work: budget)` at budgets 1, 2, 100 and 2,548, and its result at
    2,549 and at the default; `cx-still` from frequency 3 phase 4 gives `trivial` with 0 turns and no contrast;
  - at least 4 refusals carry `r3-g14.solver` (FR-011): budget 0, budget 100,000,001, a start with a wrong phase count
    and a start with a moved pinned patch (budget checked first when both are wrong);
  - `contradictsFlag` is false for every solved witness of a level not flagged `certifiedImpossible`. — Verified 2026-12-25: SurfaceSonataSolverTests (24 tests: SonataSolverFixtures with the 20 sf levels, counterexample and keeper levels, brute force, breadth-first counts, model table for all 10 fixed levels, budgets, refusals) passed; host-core-r3 exit 0
- [X] T-R03G1402-004 [US1] [US2] Write `Packages/ExperiencesRound03/SurfaceSonata/Core/SurfaceSonataSolver.swift`
  (agent A) per the contract and research S1, S2, S4, S6 over `CheapestDialSearch` and `PuzzleContrast`:
  - two entries per patch of `SurfaceSonataMembrane.variables(level)`: sizes 4 (`wraps` false) and 12 (`wraps` true);
    start indices `frequency − 1` and `phase` of the start board;
  - `violated(prefix)` = nil below the entry count, else `firstViolation(level, prefix:)` of `12 · e₂ᵢ + e₂ᵢ₊₁`;
  - the certificate kept up to 131,072 entries, else nil; default budget 4,000,000, maximum 100,000,000;
  - steps → `DialTurn(control: 2 · patches[index / 2] + index % 2, direction: delta)`; the target re-judged by the full
    `firstViolation` and `physicalJudge`; a disagreement or a nil from the shared step reports `undecided`; a
    non-budget refusal of the search maps to `.undecided(work: 0)`;
  - `SonataWitness` and `SonataContrast` with public memberwise initializers (contract). Evidence: `--name host-core --
    swift test --package-path Packages/ExperiencesRound03 --filter SurfaceSonataCoreTests`; the R03-G14-01 pins hold
    in the same run. — Verified 2026-12-25: SurfaceSonataSolver.swift over CheapestDialSearch gives the model's predicted work and certificate sizes on every level (U1 holds: 53/2,549/122,357); host-core-r3 exit 0

## Phase 4: User Stories 3 and 4 — proof and rejection case (P1)

- [X] T-R03G1402-005 [P] [US3] [US4] Write the tests first (agent B) in
  `Packages/ExperiencesRound03/SurfaceSonata/CoreTests/SurfaceSonataReplayTests.swift`, using `SonataSolverFixtures`
  (no own brute force or turn builder):
  - every certificate of the small levels (and of `cx-teeter`, `cx-clash`) is accepted by `verifyCertificate`, which
    returns the brute-force count; a unique level and a level with several solutions (`solo`, 2) are proven (SC-004);
  - tampered certificates are refused (at least 3): a dead end that is a solving setting, a gap (one entry dropped), a
    listed solution that is not solved, and wrong domain sizes (12, 4 or 48);
  - every contrast is listed by `moves(in:)`, accepted by `apply`, is not solved, and its reason equals `physicalJudge`
    of its setting; where witness turns + 1 ≤ budget and the level is not `certifiedImpossible`, the witness actions,
    the contrast as one action and a commit give exactly a failed commit with that reason (SC-005); on fx-small the
    contrast is f0 −1 with `unsettled::0,1:1,2`; on `cx-stop` p0 +1 with `unsettled::0:`; on `cx-line` f0 +1;
  - `verify` is true for every witness within budget, and false for a dropped turn, a target off by one phase step, a
    witness needing more turns than the budget (`sf-11`, `sf-20`) and a `certifiedImpossible` level (`cx-flag`)
    (FR-009). — Verified 2026-12-25: SurfaceSonataReplayTests certificate (incl. tampered), contrast (fx-small f0 -1 unsettled::0,1:1,2; cx-stop; cx-line) and verify tests passed; host-core-r3 exit 0
- [X] T-R03G1402-006 [US3] [US4] Write `Packages/ExperiencesRound03/SurfaceSonata/Core/SurfaceSonataReplay.swift`
  (agent B) per the contract and research S5: `actions(for:in:)` (ticks 1 … n, commit n + 1; `turn(dial:
  dialID(level, control:), …)`), `verify` (board, puzzle replay, line plus ring distance sum and play replay), and
  `verifyCertificate` through `RefutationChecker.verify` with `SurfaceSonataMembrane.violates` per named constraint on
  the converted full vector and the full `firstViolation`, never the solver. Evidence: `--name host-core-r2`. — Verified 2026-12-25: SurfaceSonataReplay.swift (actions, verify, verifyCertificate) passes its tests; host-core-r3 exit 0

## Phase 5: User Story 5 — replay digest and pipeline (P2)

- [X] T-R03G1402-007 [US5] Add the replay-digest and pipeline tests to `SurfaceSonataReplayTests.swift` (agent B), and
  `digest` and `pipelineParts` to `SurfaceSonataReplay.swift`:
  - the digest of the plan's 20-action list on `r03-g14-fx-small` is pinned by the RECORD rule, and each action's
    accept or refusal kind equals the plan's table (FR-010);
  - one changed action (action 7 with +1) changes the digest;
  - the digest equals `FingerprintChain.digest(_:)` of the fingerprints collected by hand;
  - `PuzzleValidator.certify`, given the start and the witness turns, reports `valid` with shortest equal to the move
    count on every small unique level, at least 5 (SC-007);
  - `pipelineParts` gives (turns, move count, work) (FR-012). Evidence: `--name host-core-r3`. — Verified 2026-12-25: 20-action list behaves as the plan table; digest 88d1dc0e...aaf6 printed identically by host-core and host-core-r2, pinned, host-core-r3 exit 0; certify and pipeline tests passed

## Phase 6: Platforms, CI, regression and close

- [X] T-R03G1402-008 Simulators, as a parallel pair (SC-006): `--name core-27` and `core-26`, each `python3
  scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package
  --destination sim-27.2|sim-26.5 --action test --only-testing SurfaceSonataCoreTests`; the digest pin holds on both. — Verified 2026-12-25: core-27 and core-26 exit 0 (SurfaceSonataCoreTests 109 tests in 7 suites each, the digest pin holds on both runtimes)
- [X] T-R03G1402-009 (lead) Run `--name documented-api -- python3 scripts/check_documented_api.py --sources
  Packages/ExperiencesRound03/SurfaceSonata`, confirm CI group c's filter names `SurfaceSonata`, run the CI mirror of
  group c (`--name ci-mirror-c`), and `--name api -- python3 scripts/check_public_api.py` (no baseline change). — Verified 2026-12-25: documented-api exit 0; api exit 0 (no baseline change); CI group c filter names SurfaceSonata; ci-mirror-c exit 0 (SurfaceSonataCoreTests 109 tests among the group's runs)
- [X] T-R03G1402-010 Run the reference regression in two chunks (`reference-1`, `reference-2`) and the script tests on
  their own in three parts (`script-tests-a/b/c`). — Verified 2026-12-25: reference-1 and reference-2 exit 0; script-tests-a, -b, -c exit 0 (each run alone)
- [X] T-R03G1402-011 Docs: the Surface Sonata solver's lessons and commands in `docs/automatedtesting.md`, research
  §Tuning and the R03-G14 row of `README.md`; then `--name docs -- python3 scripts/validate_docs.py`. — Verified 2026-12-25: docs/automatedtesting.md R03-G14-02 entry and Last updated line, research Tuning, README R03-G14 row; docs exit 0
- [X] T-R03G1402-012 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then
  `build_catalog.py --check` last (`--name catalog`), seal and record. — Verified 2026-12-25: converge round 1 found no gaps (nothing appended); catalog exit 0 last

No `[device]` or `[owner]` task applies, because this feature is pure logic. No device assertion exists before
ImplementationLock-100; device evidence for R03-G14 is scheduled in the D1 → D3 campaign after the round lock.

## Analyze amendments

- 2026-12-25 analyze round 1 (lead, owner delegation): I1 — spec.md now names `actions(for:in:)` as the contract
  does (the level is needed for the dial ids); U1 — the model's predicted work counts and the certificate memory
  estimate are stale assumptions to check at the first host run (T-004): a difference is investigated in the model and
  the code before any value is pinned; U2 — CI group c's filter line is re-read before `ci-mirror-c` (T-009). No
  blocker remains.

## Dependencies and parallel work

001 → 002 (A) → {003 → 004 (C, A); 005 → 006 → 007 (B)} → 008 … 012.

Agents A, B and C draft in parallel against the contract, because each depends only on the contract's signatures.
The lead installs in order: A, C, B. No agent builds or commits, and no two agents share a file. The MVP is the board
rule with User Stories 1 and 2.

Coverage:

| Requirements | Tasks |
|---|---|
| FR-R03G1402-001, 002, 003, 004, 005, 006 | 003, 004 |
| FR-R03G1402-007 | 002, 003 |
| FR-R03G1402-008 | 004, 005 |
| FR-R03G1402-009 | 005, 006 |
| FR-R03G1402-010, 012 | 007 |
| FR-R03G1402-011 | 003, 004 |
| SC-R03G1402-001 … 003, 008 | 003, 004, 009 |
| SC-R03G1402-004, 005 | 005, 006 |
| SC-R03G1402-006, 007 | 007, 008 |
