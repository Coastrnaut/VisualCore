# Tasks: R03-G16-02 — Color Vaults: deterministic solver, proof and replay

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/color-vaults-solver.md](contracts/color-vaults-solver.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G16-02 --name <check> -- <command>`, with
  relative paths only and a new name for every run.
- **Commits:** commit after each task, with explicit paths and no trailers. Push in batches after
  `python3 scripts/prepush_scan.py` passes.
- **Order:** write the tests before the code they prove.
- **Ownership** (plan §Parallel work and ownership; one writer per file, drafts in scratchpad copies, no builds, no
  commits):
  - Lead: the additive `ColorVaultsPuzzle.swift` edit (`isBoard`, written first), the README and the documents, plus
    installation, every run, every pin, every tick and every commit. No shared (VisualCore) file changes, so the API
    baseline is untouched.
  - Agent A: `ColorVaultsSolver.swift` and `ColorVaultsSolverTests.swift`, which also holds the small-level fixtures
    (`VaultSolverFixtures`: the model levels and the 20 seeded levels) and the brute-force cost the replay tests use.
  - Agent B: `ColorVaultsReplay.swift` and `ColorVaultsReplayTests.swift` (no second brute force or fixture copy; it
    uses agent A's `VaultSolverFixtures` and R03-G16-01's `VaultFixtures`).
- **Fixtures:** the R03-G16-01 fixtures (`VaultFixtures` in `ColorVaultsTestFixtures.swift`: `fxSmall()`, `cxClash()`,
  `cxShade()`, `cxNest()`, `duo()`, `dozen()`, `quad()`, `deep()`, `twin()`, `fan()`, `fixtures()`, `fxSolution`,
  `fxWitness`, `turns(_:_:)` and the independent plain evaluation `plainJudge`, `allSettings`, `plainReachable`;
  internal and read-only), the spec's model levels (`r03-g16-cx-flag`, `r03-g16-cx-still`) and the 20 seeded levels
  `r03-g16-sf-01 … 20` (research S7, transcribed into Swift by agent A), each at most 20,736 settings (`quad`), the
  seeded ones at most 1,728.
  - There is no random source in the tests: every "seed" is a fixed literal level (the model drew the `sf-*` levels
    with seed 1602 once; the tests hold the literals).
  - Expected values come from the independent model (spec §Model predictions, research S7,
    `.autonomy/private/lead-scripts/g1602/`); values the model does not give (the replay digest) are pinned by the
    RECORD rule: printed, then pinned by the lead after two agreeing host runs.
  - No placeholder levels, and no generation runs.

## Phase 1: Setup

- [X] T-R03G1602-001 Baseline (lead): record from `git log` that `Packages/ExperiencesRound03/ColorVaults` last
  changed at 20ecf83fc (R03-G16-01) and `Packages/VisualCore` at 16ecc21af (R03-G14-03 lifts, whose `baseline-host`
  ran on that tree). This feature changes no VisualCore file, so `baseline-host` is not rerun on an unchanged tree
  unless the tree moves. — Verified 2026-12-25: git log shows Packages/ExperiencesRound03/ColorVaults last changed at 20ecf83fc (R03-G16-01) and Packages/VisualCore at 16ecc21af (R03-G14-03 lifts, baseline-host ran on that tree); no VisualCore change in this feature

## Phase 2: Foundational — the board rule (blocks every story)

- [X] T-R03G1602-002 Add `isBoard(_:)` to `Packages/ExperiencesRound03/ColorVaults/Core/ColorVaultsPuzzle.swift`
  (lead), additively in an extension, per clarify Q4 and research S3: true exactly when `state.shifts.count` equals
  `level.parents.count`, every shift lies in 0 … 11, `state.shifts[0]` is 0 and every pinned gate holds its level
  shift. The puzzle body, the field and every R03-G16-01 pin stay unchanged (FR-R03G1602-007). — Verified 2026-12-25: isBoard tests in ColorVaultsSolverTests pass, 110 of 110 (host-core-r3, exit=0)

## Phase 3: User Stories 1 and 2 — minimal witness, pruning and budget (P1) 🎯

- [X] T-R03G1602-003 [P] [US1] [US2] Write the tests first (agent A) in
  `Packages/ExperiencesRound03/ColorVaults/CoreTests/ColorVaultsSolverTests.swift`, with one internal
  `VaultSolverFixtures` (the `sf-*` and model levels; a brute force `brute(_:start:)` over every setting of the
  turnable gates via `VaultFixtures.allSettings`, judged with `physicalJudge == .solved` only and costed by Σ ring
  distance; a breadth-first move count over `ColorVaultsPuzzle`) that the replay tests reuse:
  - `isBoard` accepts every start and every setting of the brute force, and refuses a moved pinned gate, a shift of −1
    or 12, a nonzero outer-vault shift and a wrong shift count;
  - on every R03-G16-01 fixture, the 20 `sf-*` levels and the model levels, the result kind, target, move count,
    changed entries and solution count equal the brute force, ties broken by changed entries and then odometer order
    (FR-001 … 003, SC-001, SC-002); the move count equals the breadth-first count; the §Model predictions table
    (result, turns, solutions, work, certificate entries, dead-end split) holds for all 10 fixed levels; research S7's
    table holds for the 20 `sf-*` levels;
  - every witness's turns are accepted one by one by `ColorVaultsPuzzle.apply` from the start and end at the target,
    gate by gate in chamber order with ring plans (+1 on the tie at 6) (FR-004);
  - acceptance scenarios: `r03-g16-fx-small` gives exactly `VaultFixtures.fxWitness` and target `fxSolution`, 1
    solution, work 37, 34 entries; `r03-g16-twin` gives g2 −1 ×2, g3 −1, 9 solutions, not unique;
  - counterexamples (SC-008): `cx-nest` gives g2 −1 ×5 (pruning never judges an undecided chamber); `-cx-flag` gives
    g1 −1 ×5 with `contradictsFlag` true; `-cx-still` gives g1 +1 ×2 (shift 0, 6 solutions) with contrast g1 −1;
    `cx-clash` gives `unsolvable`, work 13, 12 entries (11 astray, 1 clash); `deep` gives 9 turns over its budget of 8;
  - budget cases (SC-003): fx-small gives `undecided(work: budget)` at budgets 1, 2 and 36, and its result at 37 and at
    the default; `cx-still` from shift 2 gives `trivial` with 0 turns and no contrast;
  - at least 4 refusals carry `r3-g16.solver` (FR-011): budget 0, budget 100,000,001, a start with a wrong shift count
    and a start with a moved pinned gate (budget checked first when both are wrong);
  - `contradictsFlag` is false for every solved witness of a level not flagged `certifiedImpossible`. — Verified 2026-12-25: 23 solver tests pass with the model's values, no re-pin (host-core exit=1 only on the unpinned digest; host-core-r3 exit=0, 110 tests)
- [X] T-R03G1602-004 [US1] [US2] Write `Packages/ExperiencesRound03/ColorVaults/Core/ColorVaultsSolver.swift` (agent
  A) per the contract and research S1, S2, S4, S6 over `CheapestDialSearch` and `PuzzleContrast`:
  - one entry per gate of `ColorVaultsField.variables(level)`: size 12, `wraps` true; start index = the gate's shift
    on the start board;
  - `violated(prefix)` = `ColorVaultsField.firstViolation(level, prefix: prefix)` on every prefix, the root included;
  - the certificate kept up to 32,768 entries, else nil; default budget 4,000,000, maximum 100,000,000;
  - steps → `DialTurn(control: gates[index], direction: delta)`; the target re-judged by the full `firstViolation`
    and `physicalJudge`; a disagreement or a nil from the shared step reports `undecided`; a non-budget refusal of the
    search maps to `.undecided(work: 0)`;
  - `VaultWitness` and `VaultContrast` with public memberwise initializers (contract). Evidence: `--name host-core --
    swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsCoreTests`; the R03-G16-01 pins hold in
    the same run. — Verified 2026-12-25: installed from agent A's draft, compiles and passes (host-core-r3, exit=0)

## Phase 4: User Stories 3 and 4 — proof and rejection case (P1)

- [X] T-R03G1602-005 [P] [US3] [US4] Write the tests first (agent B) in
  `Packages/ExperiencesRound03/ColorVaults/CoreTests/ColorVaultsReplayTests.swift`, using `VaultSolverFixtures` and
  `VaultFixtures` (no own brute force or turn builder):
  - every certificate of the small levels (and of `cx-clash`) is accepted by `verifyCertificate`, which returns the
    brute-force count; a unique level and a level with several solutions (`twin`, 9) are proven (SC-004);
  - tampered certificates are refused (at least 3): a dead end whose prefix does not violate its constraint, a gap
    (one entry dropped), a listed solution that is not solved, and wrong domain sizes (11 or 13, or one size too many);
  - every contrast is listed by `moves(in:)`, accepted by `apply`, is not solved, and its reason equals
    `physicalJudge` of its setting; where witness turns + 1 ≤ budget and the level is not `certifiedImpossible`, the
    witness actions, the contrast as one action and a commit give exactly a failed commit with that reason (SC-005);
    on fx-small the contrast is g2 +1 with `unmatched:2::`; on `cx-still` g1 −1 with `unmatched::1:`; on `quad` g1 +1
    with `unmatched:2::`;
  - `verify` is true for every witness within budget, and false for a dropped turn, a target off by one shift step, a
    witness needing more turns than the budget (`deep`) and a `certifiedImpossible` level (`cx-flag`) (FR-009). — Verified 2026-12-25: 19 replay tests pass, three tampered certificate kinds refused (host-core-r3, exit=0)
- [X] T-R03G1602-006 [US3] [US4] Write `Packages/ExperiencesRound03/ColorVaults/Core/ColorVaultsReplay.swift` (agent
  B) per the contract and research S5: `actions(for:in:)` (ticks 1 … n, commit n + 1; `turn(gate: gateID(level,
  control:), …)`), `verify` (board, puzzle replay, ring distance sum and play replay), and `verifyCertificate` through
  `RefutationChecker.verify` with `ColorVaultsField.violates` per named constraint on the prefix and the full
  `firstViolation`, never the solver. Evidence: `--name host-core-r2`. — Verified 2026-12-25: installed from agent B's draft, compiles and passes (host-core-r3, exit=0)

## Phase 5: User Story 5 — replay digest and pipeline (P2)

- [X] T-R03G1602-007 [US5] Add the replay-digest and pipeline tests to `ColorVaultsReplayTests.swift` (agent B), and
  `digest` and `pipelineParts` to `ColorVaultsReplay.swift`:
  - the digest of the plan's 21-action list on `r03-g16-fx-small` is pinned by the RECORD rule, and each action's
    accept or refusal kind equals the plan's table (FR-010);
  - one changed action (action 6 with −1) changes the digest;
  - the digest equals `FingerprintChain.digest(_:)` of the fingerprints collected by hand;
  - `PuzzleValidator.certify`, given the start and the witness turns, reports `valid` with shortest equal to the move
    count on every small unique level, at least 5 (SC-007);
  - `pipelineParts` gives (turns, move count, work) (FR-012). Evidence: `--name host-core-r3`. — Verified 2026-12-25: digest 2f71f3ff…c889 printed alike by host-core and host-core-r2, pinned, host-core-r3 exit=0

## Phase 6: Platforms, CI, regression and close

- [X] T-R03G1602-008 Simulators, as a parallel pair (SC-006): `--name core-27` and `core-26`, each `python3
  scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package
  --destination sim-27.2|sim-26.5 --action test --only-testing ColorVaultsCoreTests`; the digest pin holds on both. — Verified 2026-12-25: core-27 and core-26 exit=0, 110 tests each, the pinned digest reproduced
- [X] T-R03G1602-009 (lead) Run `--name documented-api -- python3 scripts/check_documented_api.py --sources
  Packages/ExperiencesRound03/ColorVaults`, confirm the CI round-three group filter names `ColorVaults` (group c),
  run the CI mirror of that group (`--name ci-mirror-c`, under 540 s), and `--name api -- python3
  scripts/check_public_api.py` (no baseline change). — Verified 2026-12-25: documented-api exit=0, CI filter group c names ColorVaults, ci-mirror-c exit=0 (ColorVaults 110 tests), api exit=0 (no baseline change)
- [X] T-R03G1602-010 Run the reference regression in two chunks (`reference-1`, `reference-2`) and the script tests on
  their own in three parts (`script-tests-a/b/c`). — Verified 2026-12-25: reference-1 and reference-2 exit=0; script-tests-a, -b and -c exit=0
- [X] T-R03G1602-011 Docs: the Color Vaults solver's lessons and commands in `docs/automatedtesting.md`, research
  §Tuning and the R03-G16 row of `README.md`; then `--name docs -- python3 scripts/validate_docs.py`. — Verified 2026-12-25: testing doc lesson, research §Tuning and the README R03-G16 row written; docs exit=0
- [X] T-R03G1602-012 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then
  `build_catalog.py --check` last (`--name catalog`), seal and record. — Verified 2026-12-25: /speckit-converge round 1 found no gap (nothing appended); catalog exit=0

No `[device]` or `[owner]` task applies, because this feature is pure logic. No device assertion exists before
ImplementationLock-100; device evidence for R03-G16 is scheduled in the D1 → D3 campaign after the round lock.

## Analyze amendments

- 2026-12-25 analyze round 1 (lead, owner delegation): every named signature was checked against the committed source
  (`ColorVaultsCore` dependencies, CI group c's filter, `VaultSetting.shifts`, `ColorVaultsLevel.parents`, the field's
  search functions, `ColorVaultsPlay.apply` as `mutating` returning `Result<Outcome, ActionRejected>`,
  `ReasonCodedError`, the `r3-g16.` reason-code prefix, `PuzzleValidator.certify(_:rules:)`); no contradiction.
  U1 — the model's predicted work counts and certificate sizes are stale assumptions to check at the first host run
  (T-004); a difference is investigated in the model and the code before any value is pinned. U2 — the play outcomes
  of actions 18 … 20 of the replay list (budget refusal, then an accepted undo and a solving commit) are checked at the
  first host run (T-007). U3 — CI group c's filter and time are re-read before `ci-mirror-c` (T-009; 382 s after
  R03-G15-03 moved Interference Orchard to group d). No blocker remains.

## Dependencies and parallel work

001 → 002 (lead) → {003 → 004 (A); 005 → 006 → 007 (B)} → 008 … 012.

Agents A and B draft in parallel against the contract, because each depends only on the contract's signatures and
the board rule. The lead installs in order: the board rule, A, B. No agent builds or commits, and no two agents share
a file. The MVP is the board rule with User Stories 1 and 2.

Coverage:

| Requirements | Tasks |
|---|---|
| FR-R03G1602-001, 002, 003, 004, 005, 006 | 003, 004 |
| FR-R03G1602-007 | 002, 003 |
| FR-R03G1602-008 | 004, 005 |
| FR-R03G1602-009 | 005, 006 |
| FR-R03G1602-010, 012 | 007 |
| FR-R03G1602-011 | 003, 004 |
| SC-R03G1602-001 … 003, 008 | 003, 004, 009 |
| SC-R03G1602-004, 005 | 005, 006 |
| SC-R03G1602-006, 007 | 007, 008 |
