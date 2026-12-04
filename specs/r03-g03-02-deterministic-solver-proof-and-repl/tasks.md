# Tasks: R03-G03-02 — Prism Symphony: deterministic solver, proof and replay

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/prism-symphony-solver.md](contracts/prism-symphony-solver.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G03-02 --name <check> -- <command>`.
- **Commits:** commit after each task with explicit paths and no trailers. Pushes stay held while the
  BLOCKED_OWNER_ACTION of `docs/release/owner-push-blocked-2026-12-03.md` is open; every commit is local until then.
- **Order:** write the tests before the code they prove.
- **Ownership:**
  - Agent A drafts `ProductRefutation.swift`, `FingerprintChain.swift` and their tests in a scratchpad copy.
  - Agent B drafts `PrismSymphonySolver.swift` and its tests against the contract.
  - Agent C drafts `PrismSymphonyReplay.swift` and its tests against the contract.
  - The lead owns the Helix and Ripple adoption edits, the API baseline, the READMEs, the documents, installation,
    every run, every pin, every tick and every commit.
- **Fixtures:** small levels written in Swift; no random source; pinned values with the "RECORD" rule (the test
  prints the value and records an issue until the lead pins it after two agreeing host runs).

## Phase 1: Setup

- [X] T-R03G0302-001 Baseline: record that `Packages/VisualCore` and `PrismSymphonyCore` are unchanged since
  R03-G03-01's record (`git log`), whose `baseline-host`, `host-core-r2` and `ci-local` passed on them; no rerun on an
  unchanged commit. — Verified 2026-12-03: git log 0d2219e7b..HEAD shows no change to Packages/VisualCore or PrismSymphony; R03-G03-01 baseline-host, host-core-r2, ci-local stand

## Phase 2: Foundational — the shared search, certificate and chain (blocks every story)

- [X] T-R03G0302-002 [P] Write tests first (agent A) in
  `Packages/VisualCore/Tests/VisualCoreSimulationTests/ProductRefutationTests.swift`:
  - `ProductSearch.run` over sizes [2, 3, 2] with no constraint visits 1 + 2 + 6 + 12 = 21 nodes, reports the 12
    settings in odometer order and a refutation of 12 solutions;
  - a constraint violated by prefix [1] gives one dead end covering 6 settings; a root violation gives a single dead
    end with an empty prefix; the budget stops the search unfinished with `work == budget` and no refutation; counts
    saturate at 2⁶² (checked through the saturating helper, not by enumeration); a keep limit of 3 drops the
    refutation but keeps the count;
  - refusals `vc.search.domain` (a size 0), `variables` (65), `budget` (0), `keepLimit` (−1);
  - `RefutationChecker.verify` accepts every refutation produced above and returns its solution count, and refuses six
    tampered ones with `vc.refutation.size` (wrong domain count), `gap` (a dead end removed), `overlap` (a dead end
    repeated), `incomplete` (the last entry removed), `notViolated` (the judgement says no) and `notSolved`. — Verified 2026-12-03: host-sim exit 0 (12 ProductRefutationTests passed, 481 tests)
- [X] T-R03G0302-003 [P] Write tests first (agent A) in
  `Packages/VisualCore/Tests/VisualCoreSimulationTests/FingerprintChainTests.swift`: the empty chain's digest is the
  SHA-256 of the empty text; the digest of three fingerprints equals `StableHash.sha256Hex` of "a\nb\nc\n" built by
  hand; `count` counts appends; the static digest equals the incremental one. — Verified 2026-12-03: host-sim exit 0 (5 FingerprintChainTests passed)
- [X] T-R03G0302-004 Write `Packages/VisualCore/Sources/VisualCoreSimulation/ProductRefutation.swift` and
  `Packages/VisualCore/Sources/VisualCoreSimulation/FingerprintChain.swift` (agent A) per the contract and research
  D4 ("sizes ≥ 1, ≤ 64 variables"; "counts saturate at 2⁶²"; no product of domain sizes formed). Evidence: `--name
  host-sim -- swift test --package-path Packages/VisualCore --filter VisualCoreSimulationTests`. — Verified 2026-12-03: host-sim exit 0, attestation R03-G03-02.host-sim
- [X] T-R03G0302-005 (lead) Update the API baseline (`check_public_api.py --update`, then `--name api`) and add rows
  for `ProductSearch`, `ProductRefutation`, `RefutationChecker` and `FingerprintChain` to
  `Packages/VisualCore/README.md`. — Verified 2026-12-03: api exit 0 (4859 declarations, undocumented 0); VisualCore README row and section
- [X] T-R03G0302-006 (lead) Adopt the chain in
  `Packages/ExperiencesRound03/HarmonicHelix/Core/HarmonicHelixReplay.swift` and `Packages/ExperiencesRound03/RippleClockwork/Core/RippleClockworkReplay.swift` (`digest` builds a
  `FingerprintChain`), then `--name host-adopt -- swift test --package-path Packages/ExperiencesRound03 --filter
  "HarmonicHelixCoreTests|RippleClockworkCoreTests"` with every pinned replay digest unchanged; write both package
  manifests with `check_package_manifest.py --write` if their hashed files changed. — Verified 2026-12-03: host-adopt exit 0 (Helix 156, Ripple 122 tests; pinned replay digests unchanged); both package manifests written

## Phase 3: User Stories 1 and 2 — minimal witness, propagation and budget (P1) 🎯

- [X] T-R03G0302-007 [P] [US1] [US2] Write tests first (agent B) in
  `Packages/ExperiencesRound03/PrismSymphony/CoreTests/PrismSymphonySolverTests.swift`:
  - every R03-G03-01 fixture with at most 4,096 settings and at least 20 small fixed levels: result kind, target, turn
    count, fewest sets and solving count equal a brute force over all settings judged with
    `PrismSymphonyField.judge` only (turn distance Σ min(d, n − d), ties by changed prisms then indices);
  - the propagating search equals plain enumeration (the same levels with every decision depth forced to the full
    depth) on every small level, including a level whose only solution depends on a shared prism set last;
  - `decisionDepths` on 3 levels equals hand-worked values; budget cases: an over-budget level gives `undecided(work:
    budget)`, the same level with an ample budget its result, a `certifiedImpossible` fixture `unsolvable`, a start
    that solves `trivial`;
  - at least 4 refusals with `r3-g03.solver` (budget 0, 100,000,001, a start of the wrong count, an index out of
    range);
  - the R03-G03-01 pins still pass (unchanged tests). — Verified 2026-12-03: host-core exit 0 (57 tests in 5 suites; 32 small levels equal brute force; propagating = plain)
- [X] T-R03G0302-008 [US1] [US2] Write `Packages/ExperiencesRound03/PrismSymphony/Core/PrismSymphonySolver.swift`
  (agent B) per the contract and research D2, D3 over `ProductSearch`. Evidence: `--name host-core`. — Verified 2026-12-03: host-core exit 0, attestation R03-G03-02.host-core

## Phase 4: User Stories 3 and 4 — proof and rejection case (P1)

- [X] T-R03G0302-009 [P] [US3] [US4] Write tests first (agent C) in
  `Packages/ExperiencesRound03/PrismSymphony/CoreTests/PrismSymphonyReplayTests.swift`:
  - every certificate of the small levels is accepted by `verifyCertificate`, which returns the brute-force count; a
    unique level and a multi-solution level are proven; tampered certificates are refused (a dead end whose constraint
    holds, a gap, an overlap, a listed solution that does not solve);
  - every contrast, played after the witness sets and committed, gives exactly its block; one level reports
    `noContrast` (every single turn from the target still solves);
  - `verify` is true for every witness and false for a witness with a wrong turn count, a target off by one and a
    target needing more sets than the budget. — Verified 2026-12-03: host-core-r2: 22 of 23 replay tests passed, the one issue the RECORD pin print by rule; host-core-r3 exit 0 (80 tests)
- [X] T-R03G0302-010 [US3] [US4] Write `Packages/ExperiencesRound03/PrismSymphony/Core/PrismSymphonyReplay.swift`
  (agent C) per the contract and research D5, D9 (its own dependency computation). Evidence: `--name host-core-r2`. — Verified 2026-12-03: host-core-r3 exit 0 after the pin (host-core-r2 recorded only the RECORD issue)

## Phase 5: User Story 5 — replay digest and pipeline (P2)

- [X] T-R03G0302-011 [US5] In `PrismSymphonyReplayTests.swift` (agent C): the digest of a fixed 20-action list on a
  fixed level is pinned ("RECORD" rule); one changed action changes it; the digest equals
  `FingerprintChain.digest` of the fingerprints collected by hand; `PuzzleValidator.certify` with the start and the
  witness turns reports `valid` with shortest equal to the turn count on at least 5 small levels; `pipelineParts`
  gives (turns, turn count, work). Evidence: `--name host-core-r3`. — Verified 2026-12-03: digest pinned d510a65c… after two agreeing host runs; host-core-r3 exit 0 (80 tests in 6 suites)

## Phase 6: Platforms, CI, regression and close

- [X] T-R03G0302-012 Pin the replay digest after two agreeing host runs, then `--name core-27`/`core-26`
  (`--only-testing PrismSymphonyCoreTests`) and `--name sim-27`/`sim-26` (`--package Packages/VisualCore --scheme
  VisualCore-Package --only-testing VisualCoreSimulationTests`) (SC-R03G0302-006). — Verified 2026-12-03: digest pinned; core-27/core-26 exit 0 (80 tests in 6 suites), sim-27/sim-26 exit 0 (481 tests in 48 suites)
- [X] T-R03G0302-013 (lead) Run the CI commands locally: `--name ci-local -- swift test --package-path
  Packages/ExperiencesRound03` and `--name baseline-host -- swift test --package-path Packages/VisualCore`. — Verified 2026-12-03: ci-local exit 0 (Helix 156, Prism 80, Ripple 122, others 92); baseline-host exit 0
- [X] T-R03G0302-014 (lead) `--name documented-api -- python3 scripts/check_documented_api.py --sources
  Packages/ExperiencesRound03/PrismSymphony`. — Verified 2026-12-03: documented-api exit 0 (every VisualCore API the consumer uses is documented)
- [X] T-R03G0302-015 Reference regression in two chunks: `--name reference-1`, `--name reference-2`. — Verified 2026-12-03: reference-1 exit 0, reference-2 exit 0
- [X] T-R03G0302-016 Docs: `docs/automatedtesting.md` (the shared search, certificate and chain, their commands) and
  the README rows at record; then `--name docs -- python3 scripts/validate_docs.py`. — Verified 2026-12-03: testing doc entry and README R03-G03 row; docs exit 0 (502 dossiers, 0 problems)
- [X] T-R03G0302-017 Script tests on their own: `--name script-tests`. — Verified 2026-12-03: script-tests exit 0 (ledger tree unchanged)
- [X] T-R03G0302-018 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then seal and record. — Verified 2026-12-03: converge round 1 appended T-019 (done, host-core-r4); round 2 converged with nothing appended; core-27-r2 exit 0 (81 tests)

No `[device]` or `[owner]` task applies: this feature is pure logic.

## Dependencies and parallel work

001 → {002, 003} → 004 → {005, 006} → {007 → 008 (B); 009 → 010 → 011 (C)} → 012 → 013 … 018.
Agents A, B and C draft in parallel against the contract; the lead installs A's files first, then B's, then C's. No
agent builds or commits. MVP: the shared pieces with User Stories 1 and 2.

Coverage:

| Requirements | Tasks |
|---|---|
| FR-R03G0302-001, 002, 005 | 007, 008 |
| FR-R03G0302-003, 004, 006 | 007, 008 |
| FR-R03G0302-007 | 002, 004, 005, 009, 010 |
| FR-R03G0302-008, 009 | 009, 010 |
| FR-R03G0302-010 | 003, 004, 006, 011 |
| FR-R03G0302-011 | 007, 008 |
| FR-R03G0302-012 | 007, 011, 013 |
| SC-R03G0302-001 … 008 | 002, 006, 007, 009, 011, 012, 013, 015 |

## Phase 7: Convergence

- [X] T-R03G0302-019 In `PrismSymphony/CoreTests/PrismSymphonyReplayTests.swift`, prove the solver's 22 small levels
  (`PrismSymphonySolverTests.smallLevels()`) the same way as the replay set: every witness passes `verify` and its
  `turnActions` replay to `solved`, every certificate is accepted by `verifyCertificate` with the brute-force count,
  and every contrast gives exactly its block on commit after the set actions; evidence `--name host-core-r4` per
  SC-R03G0302-001, 004, 005 (partial) — Verified 2026-12-03: host-core-r4 exit 0 (81 tests; 22 certificates proven, witnesses verified and replayed, contrasts blocked)
