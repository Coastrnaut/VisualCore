# Tasks: R03-G04-02 — Harmonic Archipelago: deterministic solver, proof and replay

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/harmonic-archipelago-solver.md](contracts/harmonic-archipelago-solver.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G04-02 --name <check> -- <command>`, with
  relative paths only.
- **Commits:** commit after each task, with explicit paths and no trailers. Pushes stay held while the
  BLOCKED_OWNER_ACTION of `docs/release/owner-push-blocked-2026-12-03.md` is open, so every commit stays local until
  then.
- **Order:** write the tests before the code they prove.
- **Ownership** (plan §Project structure; one writer per file, drafts in scratchpad copies, no builds, no commits):
  - Agent A: `RingTurns.swift`, `RingTurnsTests.swift` and the three adopter solver edits.
  - Agent B: the `HarmonicArchipelagoField.swift` edit and `HarmonicArchipelagoConstraintTests.swift`.
  - Agent C: `HarmonicArchipelagoSolver.swift` and `HarmonicArchipelagoSolverTests.swift`.
  - Agent D: `HarmonicArchipelagoReplay.swift` and `HarmonicArchipelagoReplayTests.swift`.
  - The lead owns the API baseline, the package manifests, the READMEs and the documents, plus installation, every
    run, every pin, every tick and every commit.
- **Fixtures:** the R03-G04-01 fixtures (`ArchipelagoFixtures` in `HarmonicArchipelagoFixtures.swift`, read-only)
  and small levels written in Swift in the new test files.
  - There is no random source: every "seed" is a fixed literal level.
  - Values are pinned by the RECORD rule: the test prints the value and records an issue until the lead pins it after
    two agreeing host runs.
  - No placeholder levels, and no generation runs.

## Phase 1: Setup

- [X] T-R03G0402-001 Baseline: record from `git log` that `Packages/VisualCore` and `Packages/ExperiencesRound03`
  last changed at R03-G04-01 (e9f858816). R03-G04-01's `baseline-host`, `host-core-r5` and `ci-local` passed on those
  sources, so nothing is rerun on an unchanged commit. — Verified 2026-12-04: git log e9f858816..HEAD shows no change
  under Packages; R03-G04-01 baseline-host, host-core-r5 and ci-local stand

## Phase 2: Foundational — the shared ring piece and the constraint evaluators (blocks every story)

- [X] T-R03G0402-002 [P] Write the tests first (agent A) in
  `Packages/VisualCore/Tests/VisualCoreMathTests/RingTurnsTests.swift`:
  - for every n = 1 … 16 and every from, to in −2n … 2n, `RingTurns.distance` equals the length of the shortest walk
    found by brute force;
  - `plan` gives that count, with delta +1 when d ≤ n − d and −1 otherwise;
  - exact cases: n = 4, from 0, to 2 gives (+1, 2); n = 2 gives +1 always; d = 0 gives (+1, 0); n = 1 always gives 0;
  - applying the plan's turns wraps to `to` (mod n). — Verified 2026-12-04: host-math exit 0 (RingTurnsTests 6 passed; 262 tests in 29 suites)
- [X] T-R03G0402-003 Write `Packages/VisualCore/Sources/VisualCoreMath/RingTurns.swift` (agent A) per the contract,
  with `///` docs, precondition count ≥ 1 and O(1) cost. Evidence: `--name host-math -- swift test --package-path
  Packages/VisualCore --filter VisualCoreMathTests`. — Verified 2026-12-04: host-math exit 0, attestation R03-G04-02.host-math
- [X] T-R03G0402-004 Adopt `RingTurns` (agent A), keeping every signature:
  - `Packages/ExperiencesRound03/HarmonicHelix/Core/HarmonicHelixSolver.swift`: `turnsBetween` and
    `circularDistance`;
  - `Packages/ExperiencesRound03/RippleClockwork/Core/RippleClockworkSolver.swift`: the dial loops of `cost` and
    `movesBetween`, leaving the ratio loops unchanged;
  - `Packages/ExperiencesRound03/PrismSymphony/Core/PrismSymphonySolver.swift`: `turnDistance` and `turnsBetween`.
  The lead writes the three package manifests (`python3 scripts/check_package_manifest.py --experience <id>
  --write` for `r03-g01.harmonic-helix`, `r03-g02.ripple-clockwork` and `r03-g03.prism-symphony`). Evidence:
  `--name host-adopt -- swift test --package-path Packages/ExperiencesRound03 --filter
  "HarmonicHelixCoreTests|RippleClockworkCoreTests|PrismSymphonyCoreTests"`, with every pin unchanged. — Verified 2026-12-04: host-adopt exit 0 (Helix 156, Prism 171, Ripple 122 tests; pins unchanged); three package manifests written
- [X] T-R03G0402-005 (lead) Update the API baseline (`python3 scripts/check_public_api.py --update`, then `--name
  api`), add a `RingTurns` paragraph to `Packages/VisualCore/README.md`, and record that the baseline changed only by
  `RingTurns` (SC-R03G0402-008). — Verified 2026-12-04: api exit 0 (5,099 declarations, undocumented 0; +3 lines, RingTurns only); VisualCore README paragraph
- [X] T-R03G0402-006 [P] Write the tests first (agent B) in
  `Packages/ExperiencesRound03/HarmonicArchipelago/CoreTests/HarmonicArchipelagoConstraintTests.swift`:
  - on every setting of every fixture with at most 4,096 settings and of at least 6 small levels,
    `judge(...).isSolved` holds exactly when every `bridgeHolds` holds and every `clearanceHolds` holds;
  - the small levels cover a shared island, clearance 0, a fixed-mode bridge and a drift that breaks at tick 4;
  - a failing judge's reason names a constraint that does not hold: `missedStone` or `touchedVolume` on bridge b
    means `bridgeHolds(b)` is false, and `crossing(i, j)` means `clearanceHolds(i, j)` is false;
  - at clearance 0 every `clearanceHolds` is true;
  - the ha-07-drift fixture at its start fails at tick 4, and its bridge evaluator is false. — Verified 2026-12-04: host-core exit 0 (6 constraint tests: 116 settings, decomposition = judge)
- [X] T-R03G0402-007 Write `bridgeHolds` and `clearanceHolds` in
  `Packages/ExperiencesRound03/HarmonicArchipelago/Core/HarmonicArchipelagoField.swift` (agent B). The private
  per-tick code is shared with the judge (research D3), and the judge's output does not change. Evidence: `--name
  host-core -- swift test --package-path Packages/ExperiencesRound03 --filter HarmonicArchipelagoCoreTests`. The
  R03-G04-01 judgement-digest, trace and fingerprint pins pass unchanged. — Verified 2026-12-04: host-core exit 0 (52 tests in 5 suites; R03-G04-01 digest, trace and fingerprint pins unchanged)

## Phase 3: User Stories 1 and 2 — minimal witness, early deciding and budget (P1) 🎯

- [X] T-R03G0402-008 [P] [US1] [US2] Write the tests first (agent C) in
  `Packages/ExperiencesRound03/HarmonicArchipelago/CoreTests/HarmonicArchipelagoSolverTests.swift`:
  - on every fixture with at most 4,096 settings and at least 20 small fixed levels, the result kind, target, tune
    count, fewest moves and solving count equal a brute force over all settings judged with
    `HarmonicArchipelagoField.judge` only. The brute force uses the tune distance Σ ring distance, with ties broken
    by changed controls and then by the values;
  - early deciding equals plain enumeration (`checkAtFullDepth: true`) on every small level. This includes a level
    whose only solution sets the deciding island last (counterexample 2), and a bridge whose islands are fixed
    between adjustable ones (decided at depth 0);
  - `decisionDepths` equals hand-worked values on 3 levels;
  - budget cases: an over-budget level gives `undecided(work: budget)`, and the same level with an ample budget gives
    its result. ha-10-impossible (the span with the flag) is judged like any level and gives `solved` (amendment I4), a
    small level no setting solves gives `unsolvable` with a certificate, and a solving start gives `trivial` with 0
    tunes;
  - at least 4 refusals carry `r3-g04.solver`: budget 0, budget 100,000,001, a start of the wrong count, and a fixed
    control that is not 0 or a value out of range;
  - the R03-G04-01 tests pass unchanged. — Verified 2026-12-04: host-core-r4 exit 0 (22 small levels and 8 fixtures equal brute force; early = plain)
- [X] T-R03G0402-009 [US1] [US2] Write
  `Packages/ExperiencesRound03/HarmonicArchipelago/Core/HarmonicArchipelagoSolver.swift` (agent C) per the contract
  and research D1, D2 and D4 over `ProductSearch`:
  - controls in `moves(in:)` order;
  - "certificate ≤ 65,536 entries";
  - "counts saturate at 2⁶²";
  - the contrast per second-pass clarification 3.
  Evidence: `--name host-core-r2`. — Verified 2026-12-04: host-core-r4 exit 0 (89 tests in 7 suites); host-core-r2/r3 failed only on the I5 bound and the RECORD pin

## Phase 4: User Stories 3 and 4 — proof and rejection case (P1)

- [X] T-R03G0402-010 [P] [US3] [US4] Write the tests first (agent D) in
  `Packages/ExperiencesRound03/HarmonicArchipelago/CoreTests/HarmonicArchipelagoReplayTests.swift`:
  - every certificate of the small levels is accepted by `verifyCertificate`, which returns the brute-force count;
  - a unique level (count 1) and a multi-solution level are proven;
  - tampered certificates are refused: a dead end whose constraint holds (`notViolated`), a gap, an overlap, and a
    listed solution that does not solve (`notSolved`);
  - every contrast's reason equals the judge's reason for its setting. Where the target's changes + 1 < budget and
    the level is not `certifiedImpossible`, the set actions, the contrast tune and a commit give exactly `blocked(reason)`;
  - one level reports `noContrast`;
  - `verify` is true for every witness, and false for a wrong tune count, a target off by one and a target needing
    more moves than the budget. — Verified 2026-12-04: host-core-r4 exit 0 (certificates proven, tampered refused, contrasts exact, noContrast level)
- [X] T-R03G0402-011 [US3] [US4] Write
  `Packages/ExperiencesRound03/HarmonicArchipelago/Core/HarmonicArchipelagoReplay.swift` (agent D) per the contract
  and research D5 and D6, with its own dependency computation. Evidence: `--name host-core-r3`. — Verified 2026-12-04: host-core-r4 exit 0, attestation R03-G04-02.host-core-r4

## Phase 5: User Story 5 — replay digest and pipeline (P2)

- [X] T-R03G0402-012 [US5] Add the replay-digest and pipeline tests to `HarmonicArchipelagoReplayTests.swift` (agent
  D):
  - the digest of a fixed 20-action list on ha-08-wide is pinned by the RECORD rule. The list mixes tunes, sets, a
    rejected action, undo, redo and commit;
  - one changed action changes the digest;
  - the digest equals `FingerprintChain.digest` of the fingerprints collected by hand;
  - `PuzzleValidator.certify`, given the start and the witness tunes, reports `valid` with shortest equal to the tune
    count on at least 5 small levels;
  - `pipelineParts` gives (tunes, tune count, work).
  The lead pins the digest after two agreeing host runs. Evidence: `--name host-core-r4`. — Verified 2026-12-04: digest pinned d657eef4… after host-core-r2 and r3 agreed; host-core-r4 exit 0 (certify agrees)

## Phase 6: Platforms, CI, regression and close

- [X] T-R03G0402-013 Simulators, in parallel pairs (SC-R03G0402-006):
  - `--name core-27` and `core-26`, with `--only-testing HarmonicArchipelagoCoreTests`;
  - `--name adopt-27` and `adopt-26`, with the three adopters' core test targets;
  - `--name math-27` and `math-26`, with `--package Packages/VisualCore --scheme VisualCore-Package --only-testing
    VisualCoreMathTests`.
  Each runs through `python3 scripts/xcodebuild_package.py … --destination sim-27.2|sim-26.5 --action test`. — Verified 2026-12-04: core-27/core-26 exit 0 (89 tests in 7 suites), adopt-27/adopt-26 exit 0, math-27/math-26 exit 0 (262 tests)
- [X] T-R03G0402-014 (lead) Run the CI commands locally: `--name ci-local -- swift test --package-path
  Packages/ExperiencesRound03` and `--name baseline-host -- swift test --package-path Packages/VisualCore`. — Verified 2026-12-04: ci-local exit 0 (Helix 156, Prism 171, Ripple 122, Archipelago 89, others); baseline-host exit 0
- [X] T-R03G0402-015 (lead) Run `--name documented-api -- python3 scripts/check_documented_api.py --sources
  Packages/ExperiencesRound03/HarmonicArchipelago`, and `--name manifest-helix`, `manifest-ripple` and
  `manifest-prism` (`python3 scripts/check_package_manifest.py --experience <id>`, check mode) for the three adopters. — Verified 2026-12-04: documented-api exit 0; manifest-helix, manifest-ripple, manifest-prism exit 0
- [X] T-R03G0402-016 Run the reference regression in two chunks: `--name reference-1` and `--name reference-2`. — Verified 2026-12-04: reference-1 exit 0, reference-2 exit 0
- [X] T-R03G0402-017 Docs: add the ring piece and the solver commands to `docs/automatedtesting.md` and the R03-G04
  row to `README.md`, then run `--name docs -- python3 scripts/validate_docs.py`. — Verified 2026-12-04: testing doc entry and README R03-G04 row; docs exit 0
- [X] T-R03G0402-018 Run the script tests on their own: `--name script-tests`. — Verified 2026-12-04: script-tests exit 0 (ledger tree unchanged)
- [X] T-R03G0402-019 Run `/speckit-converge` and `/speckit-implement` until nothing is appended, then seal and
  record. — Verified 2026-12-04: converge round 1 clean, nothing appended

No `[device]` or `[owner]` task applies, because this feature is pure logic. No device assertion exists before
ImplementationLock-100.

## Dependencies and parallel work

001 → {002 → 003 → 004 → 005 (A, lead); 006 → 007 (B)} → {008 → 009 (C); 010 → 011 → 012 (D)} → 013 … 019.

Agents A, B, C and D draft in parallel against the contract, because C and D depend only on the contract's
signatures. The lead installs in order: A, B, C, D. No agent builds or commits, and no two agents share a file. The
MVP is the ring piece and the evaluators, with User Stories 1 and 2.

Coverage:

| Requirements | Tasks |
|---|---|
| FR-R03G0402-001, 002, 005 | 006, 007, 008, 009 |
| FR-R03G0402-003, 004, 006 | 008, 009 |
| FR-R03G0402-007 | 006, 007 |
| FR-R03G0402-008, 009 | 010, 011 |
| FR-R03G0402-010 | 012 |
| FR-R03G0402-011 | 002, 003, 004, 005 |
| FR-R03G0402-012 | 008, 012, 014 |
| SC-R03G0402-001 … 008 | 004, 006, 008, 010, 012, 013, 014, 016 |
