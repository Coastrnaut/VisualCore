# Tasks: R03-G15-02 — Interference Orchard: deterministic solver, proof and replay

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/interference-orchard-solver.md](contracts/interference-orchard-solver.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G15-02 --name <check> -- <command>`, with
  relative paths only and a new name for every run.
- **Commits:** commit after each task, with explicit paths and no trailers. Push in batches after
  `python3 scripts/prepush_scan.py` passes.
- **Order:** write the tests before the code they prove.
- **Ownership** (plan §Parallel work and ownership; one writer per file, drafts in scratchpad copies, no builds, no
  commits):
  - Lead: the additive `InterferenceOrchardPuzzle.swift` edit (`isBoard`, written first), the README and the
    documents, plus installation, every run, every pin, every tick and every commit. No shared (VisualCore) file
    changes, so the API baseline is untouched.
  - Agent A: `InterferenceOrchardSolver.swift` and `InterferenceOrchardSolverTests.swift`, which also holds the one
    shared brute force, breadth-first count, turn builders and the small-level fixtures the replay tests use.
  - Agent B: `InterferenceOrchardReplay.swift` and `InterferenceOrchardReplayTests.swift` (no second brute force or
    fixture copy; it uses agent A's `OrchardSolverFixtures`).
- **Fixtures:** the R03-G15-01 fixtures (`OrchardFixtures` in `InterferenceOrchardTestFixtures.swift`: `fxSmall()`,
  `cxScorch()`, `cxDelay()`, `cxOff()`, `strip()`, `duo()`, `quad()`, `tall()`, `even()`, `grove()`, `fixtures()`,
  `fxSolution`, `fxWitness`, `dials(_:_:)`; internal and read-only), the spec's model levels (`r03-g15-cx-flag`,
  `-cx-stop`, `-cx-tight`, `-cx-keep`, `-cx-cheap`, `-cx-still`) and the 20 seeded levels `r03-g15-sf-01 … 20`
  (research S7, transcribed into Swift by agent A), each at most 2,304 settings; `grove()` (110,592 settings) is
  solved once per suite and not brute-forced.
  - There is no random source in the tests: every "seed" is a fixed literal level (the model drew the `sf-*` levels
    with seed 1502 once; the tests hold the literals).
  - Expected values come from the independent model (spec §Model predictions, research S7,
    `.autonomy/private/lead-scripts/g1502/`); values the model does not give (the replay digest) are pinned by the
    RECORD rule: printed, then pinned by the lead after two agreeing host runs.
  - No placeholder levels, and no generation runs.

## Phase 1: Setup

- [X] T-R03G1502-001 Baseline (lead): record from `git log` that `Packages/ExperiencesRound03/InterferenceOrchard`
  last changed at 8a3f64fed (R03-G15-01) and `Packages/VisualCore` at 16ecc21af (R03-G14-03 lifts, whose
  `baseline-host` ran on that tree). This feature changes no VisualCore file, so `baseline-host` is not rerun on an
  unchanged tree unless the tree moves. — Verified 2026-12-25: git log shows Packages/ExperiencesRound03/InterferenceOrchard last changed at 8a3f64fed (R03-G15-01) and Packages/VisualCore at 16ecc21af (R03-G14-03 lifts, baseline-host ran on that tree); no VisualCore change in this feature

## Phase 2: Foundational — the board rule (blocks every story)

- [X] T-R03G1502-002 Add `isBoard(_:)` to
  `Packages/ExperiencesRound03/InterferenceOrchard/Core/InterferenceOrchardPuzzle.swift` (lead), additively in an
  extension, per clarify Q4 and research S3: true exactly when `state.powers.count` and `state.phases.count` both
  equal `level.emitterCells.count`, every power lies in 0 … 3, every phase in 0 … 11 and every pinned emitter holds
  its level power and phase. The puzzle body, the field and every R03-G15-01 pin stay unchanged (FR-R03G1502-007). — Verified 2026-12-25: isBoard added in an extension of InterferenceOrchardPuzzle.swift; its tests (agent A) pass in host-core-r3 (exit 0, 115 tests in 7 suites); R03-G15-01 pins unchanged

## Phase 3: User Stories 1 and 2 — minimal witness, enumeration and budget (P1) 🎯

- [X] T-R03G1502-003 [P] [US1] [US2] Write the tests first (agent A) in
  `Packages/ExperiencesRound03/InterferenceOrchard/CoreTests/InterferenceOrchardSolverTests.swift`, with one internal
  `OrchardSolverFixtures` (the `sf-*` and model levels; brute force `brute(_:start:)` over every setting of the
  turnable emitters through `setting(_:values:)`, judged with `physicalJudge == .solved` only and costed by Σ |Δa| +
  ring Δphase; a breadth-first move count over `InterferenceOrchardPuzzle`; turn builders) that the replay tests
  reuse:
  - `isBoard` accepts every start and every setting of the brute force, and refuses a moved pinned emitter, a power
    of −1 or 4, a phase of −1 or 12 and a wrong power or phase count;
  - on every R03-G15-01 fixture except `grove`, the 20 `sf-*` levels and the model levels, the result kind, target,
    move count, changed entries and solution count equal the brute force, ties broken by changed entries and then
    odometer order (FR-001 … 003, SC-001, SC-002); the move count equals the breadth-first count; the §Model
    predictions table (result, turns, solutions, work, certificate entries) holds for all 10 fixed levels (`grove`:
    solved, p0 +1 ×2, a1 −1 ×3, a3 −1 ×3, 980 solutions, work 122,357, 110,592 entries); research S7's table holds for
    the 20 `sf-*` levels;
  - every witness's turns are accepted one by one by `InterferenceOrchardPuzzle.apply` from the start and end at the
    target, emitter by emitter with power turns before phase turns and ring plans for phases (+1 on the tie at 6)
    (FR-004);
  - acceptance scenarios: `r03-g15-fx-small` gives exactly `OrchardFixtures.fxWitness` and target `fxSolution`, 1
    solution, work 2,549, 2,304 entries; `r03-g15-cx-off` gives a0 −1 ×3, 12 solutions, not unique;
  - counterexamples (SC-008): `cx-off` as above (power never wraps); `-cx-flag` gives p0 −1 ×5 with `contradictsFlag`
    true; `-cx-stop` gives p0 +1 ×3 (power 3 phase 7; 5 solutions); `cx-scorch` gives `unsolvable`, work 53, 48
    entries; `-cx-keep` keeps power 2 phase 1 (1 changed entry) and `-cx-cheap` keeps 4 turns with 2 changed entries;
    `-cx-tight` gives 5 turns over its budget of 4;
  - budget cases (SC-003): fx-small gives `undecided(work: budget)` at budgets 1, 2, 100 and 2,548, and its result at
    2,549 and at the default; `cx-still` from power 2 phase 11 gives `trivial` with 0 turns and no contrast;
  - at least 4 refusals carry `r3-g15.solver` (FR-011): budget 0, budget 100,000,001, a start with a wrong phase count
    and a start with a moved pinned emitter (budget checked first when both are wrong);
  - `contradictsFlag` is false for every solved witness of a level not flagged `certifiedImpossible`. — Verified 2026-12-25: InterferenceOrchardSolverTests (24 tests, OrchardSolverFixtures with 35 brute-forced levels) written first by agent A; every model value matched on the first run (host-core: only the RECORD pin open); host-core-r3 exit 0
- [X] T-R03G1502-004 [US1] [US2] Write
  `Packages/ExperiencesRound03/InterferenceOrchard/Core/InterferenceOrchardSolver.swift` (agent A) per the contract and
  research S1, S2, S4, S6 over `CheapestDialSearch` and `PuzzleContrast`:
  - two entries per emitter of `InterferenceOrchardField.variables(level)`: sizes 4 (`wraps` false) and 12 (`wraps`
    true); start indices `power` and `phase` of the start board;
  - `violated(prefix)` = nil below the entry count, else `firstViolation(level, prefix:)` of `12 · e₂ᵢ + e₂ᵢ₊₁`;
  - the certificate kept up to 131,072 entries, else nil; default budget 4,000,000, maximum 100,000,000;
  - steps → `DialTurn(control: 2 · emitters[index / 2] + index % 2, direction: delta)`; the target re-judged by the
    full `firstViolation` and `physicalJudge`; a disagreement or a nil from the shared step reports `undecided`; a
    non-budget refusal of the search maps to `.undecided(work: 0)`;
  - `OrchardWitness` and `OrchardContrast` with public memberwise initializers (contract). Evidence: `--name host-core
    -- swift test --package-path Packages/ExperiencesRound03 --filter InterferenceOrchardCoreTests`; the R03-G15-01
    pins hold in the same run. — Verified 2026-12-25: InterferenceOrchardSolver over CheapestDialSearch (sizes 4/12, wraps false/true); fx-small work 2549, 2304 entries; grove 980 solutions, work 122357, 110592 entries (U1 confirmed); host-core-r3 exit 0

## Phase 4: User Stories 3 and 4 — proof and rejection case (P1)

- [X] T-R03G1502-005 [P] [US3] [US4] Write the tests first (agent B) in
  `Packages/ExperiencesRound03/InterferenceOrchard/CoreTests/InterferenceOrchardReplayTests.swift`, using
  `OrchardSolverFixtures` (no own brute force or turn builder):
  - every certificate of the small levels (and of `cx-scorch`) is accepted by `verifyCertificate`, which returns the
    brute-force count; a unique level and a level with several solutions (`cx-off`, 12) are proven (SC-004);
  - tampered certificates are refused (at least 3): a dead end that is a solving setting, a gap (one entry dropped), a
    listed solution that is not solved, and wrong domain sizes (12, 4 or 48);
  - every contrast is listed by `moves(in:)`, accepted by `apply`, is not solved, and its reason equals
    `physicalJudge` of its setting; where witness turns + 1 ≤ budget and the level is not `certifiedImpossible`, the
    witness actions, the contrast as one action and a commit give exactly a failed commit with that reason (SC-005);
    on fx-small the contrast is a0 +1 with `unripe::1:`; on `cx-stop` p0 +1 with `unripe:0::`; on `cx-off` a0 +1 with
    `unripe:1::2`;
  - `verify` is true for every witness within budget, and false for a dropped turn, a target off by one phase step, a
    witness needing more turns than the budget (`cx-tight`) and a `certifiedImpossible` level (`cx-flag`) (FR-009). — Verified 2026-12-25: InterferenceOrchardReplayTests written first by agent B using OrchardSolverFixtures; certificates, tampering, contrasts and verify cases pass in host-core-r3 (exit 0)
- [X] T-R03G1502-006 [US3] [US4] Write
  `Packages/ExperiencesRound03/InterferenceOrchard/Core/InterferenceOrchardReplay.swift` (agent B) per the contract
  and research S5: `actions(for:in:)` (ticks 1 … n, commit n + 1; `turn(dial: dialID(level, control:), …)`), `verify`
  (board, puzzle replay, line plus ring distance sum and play replay), and `verifyCertificate` through
  `RefutationChecker.verify` with `InterferenceOrchardField.violates` per named constraint on the converted full
  vector and the full `firstViolation`, never the solver. Evidence: `--name host-core-r2`. — Verified 2026-12-25: InterferenceOrchardReplay (actions, verify, verifyCertificate through RefutationChecker with the field's violates) passes in host-core-r2 (only the RECORD pin open) and host-core-r3 (exit 0)

## Phase 5: User Story 5 — replay digest and pipeline (P2)

- [X] T-R03G1502-007 [US5] Add the replay-digest and pipeline tests to `InterferenceOrchardReplayTests.swift` (agent
  B), and `digest` and `pipelineParts` to `InterferenceOrchardReplay.swift`:
  - the digest of the plan's 20-action list on `r03-g15-fx-small` is pinned by the RECORD rule, and each action's
    accept or refusal kind equals the plan's table (FR-010);
  - one changed action (action 7 with +1) changes the digest;
  - the digest equals `FingerprintChain.digest(_:)` of the fingerprints collected by hand;
  - `PuzzleValidator.certify`, given the start and the witness turns, reports `valid` with shortest equal to the move
    count on every small unique level, at least 5 (SC-007);
  - `pipelineParts` gives (turns, move count, work) (FR-012). Evidence: `--name host-core-r3`. — Verified 2026-12-25: digest 61bae5a5...6583 printed identically by host-core and host-core-r2, pinned; host-core-r3 exit 0 (115 tests in 7 suites, 2.9 s)

## Phase 6: Platforms, CI, regression and close

- [X] T-R03G1502-008 Simulators, as a parallel pair (SC-006): `--name core-27` and `core-26`, each `python3
  scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package
  --destination sim-27.2|sim-26.5 --action test --only-testing InterferenceOrchardCoreTests`; the digest pin holds on
  both. — Verified 2026-12-25: core-27 (sim-27.2) and core-26 (sim-26.5) exit 0 in parallel, 115 tests in 7 suites each, pinned digest reproduced
- [X] T-R03G1502-009 (lead) Run `--name documented-api -- python3 scripts/check_documented_api.py --sources
  Packages/ExperiencesRound03/InterferenceOrchard`, confirm the CI round-three group filter names
  `InterferenceOrchard` (group c), run the CI mirror of that group (`--name ci-mirror-c`), and `--name api -- python3
  scripts/check_public_api.py` (no baseline change). — Verified 2026-12-25: documented-api exit 0; api exit 0 (6486 declarations, no baseline change); CI group c filter names InterferenceOrchard; ci-mirror-c exit 0 in 383 s (under 540 s, analyze U2: no split needed)
- [X] T-R03G1502-010 Run the reference regression in two chunks (`reference-1`, `reference-2`) and the script tests on
  their own in three parts (`script-tests-a/b/c`). — Verified 2026-12-25: reference-1 and reference-2 exit 0; script-tests-a-r2, -b-r2, -c-r2 exit 0 (the first a/b/c attempt used a wrong command, exit 5, no tests ran)
- [X] T-R03G1502-011 Docs: the Interference Orchard solver's lessons and commands in `docs/automatedtesting.md`,
  research §Tuning and the R03-G15 row of `README.md`; then `--name docs -- python3 scripts/validate_docs.py`. — Verified 2026-12-25: docs/automatedtesting.md entry and Last updated line, research Tuning (timings, U1 confirmed, pinned digest), README R03-G15 row; docs check exit 0, validate_autocreator PASS
- [X] T-R03G1502-012 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then
  `build_catalog.py --check` last (`--name catalog`), seal and record. — Verified 2026-12-25: converge round 1 appended nothing (converged); catalog exit 0 last; sealed and recorded

No `[device]` or `[owner]` task applies, because this feature is pure logic. No device assertion exists before
ImplementationLock-100; device evidence for R03-G15 is scheduled in the D1 → D3 campaign after the round lock.

## Analyze amendments

- 2026-12-25 analyze round 1 (lead, owner delegation): U1 — the model's predicted work counts (53 / 2,549 / 122,357)
  and the certificate memory estimate are stale assumptions to check at the first host run (T-004); a difference is
  investigated in the model and the code before any value is pinned. U2 — CI group c's filter line is re-read before
  `ci-mirror-c` (T-009) and its time compared with the 540 s limit (it took 391 s after R03-G14-03's split); the group
  is split again if needed. L1 — research S9 reworded (which levels count an off emitter's 12 phases). No blocker
  remains.

## Dependencies and parallel work

001 → 002 (lead) → {003 → 004 (A); 005 → 006 → 007 (B)} → 008 … 012.

Agents A and B draft in parallel against the contract, because each depends only on the contract's signatures and
the board rule. The lead installs in order: the board rule, A, B. No agent builds or commits, and no two agents share
a file. The MVP is the board rule with User Stories 1 and 2.

Coverage:

| Requirements | Tasks |
|---|---|
| FR-R03G1502-001, 002, 003, 004, 005, 006 | 003, 004 |
| FR-R03G1502-007 | 002, 003 |
| FR-R03G1502-008 | 004, 005 |
| FR-R03G1502-009 | 005, 006 |
| FR-R03G1502-010, 012 | 007 |
| FR-R03G1502-011 | 003, 004 |
| SC-R03G1502-001 … 003, 008 | 003, 004, 009 |
| SC-R03G1502-004, 005 | 005, 006 |
| SC-R03G1502-006, 007 | 007, 008 |
