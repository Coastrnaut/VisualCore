# Tasks: R03-G02-02 — Ripple Clockwork: deterministic solver, proof and replay

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/ripple-clockwork-solver.md](contracts/ripple-clockwork-solver.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G02-02 --name <check> -- <command>`.
- **Commits:** commit after each task with explicit paths and no trailers. Push at least once per gate, or every 30
  minutes.
- **Order:** write the tests before the code they prove.
- **Ownership (no overlap):**
  - Agent A drafts `RippleClockworkSolver.swift` and `RippleClockworkSolverTests.swift` in a scratchpad copy.
  - Agent B drafts `RippleClockworkReplay.swift` and `RippleClockworkReplayTests.swift` in a scratchpad copy,
    against the contract (agent A's types are taken from the contract).
  - The lead owns the documents, installation, every run, every pin, every tick and every commit.
- **Fixtures:** small levels written in Swift in the tests (deterministic; no random source, so no seed is needed; a
  generated family uses a fixed integer formula of its index). No placeholder levels, no asset generation.

## Phase 1: Setup

- [X] T-R03G0202-001 Baseline: VisualCore and the R03-G02-01 files are unchanged since R03-G02-01's record (`git diff
  --stat` since the record commit over `Packages/VisualCore/Sources`, `docs/api` and
  `Packages/ExperiencesRound03/RippleClockwork/Core` is empty); record it as `--name baseline`. No baseline rerun on an
  unchanged commit. `Package.swift` needs no change (new files join the existing targets). — Verified 2026-12-03: baseline exit 0: no change since the R03-G02-01 record (90d51fdd9) in Packages/VisualCore/Sources, docs/api or RippleClockwork/Core; Package.swift unchanged

## Phase 2: User Stories 1 and 2 — minimal witness, bounded and soundly pruned search (P1) 🎯

- [X] T-R03G0202-002 [P] [US1] [US2] Write tests first in
  `Packages/ExperiencesRound03/RippleClockwork/CoreTests/RippleClockworkSolverTests.swift` (agent A, Swift Testing):
  - **Brute force (in the test):** enumerate every setting of a level (dial steps × ratio indices) and judge it with
    the public `RippleClockworkField.judge`; cost = Σ dial min(d, steps − d) + Σ selector |Δ|; best = minimal cost,
    then the lexicographic control vector; count the solving settings.
  - **At least 20 small levels** (1 … 3 gears, dials of 4 … 16 steps, selectors of 2 … 4 ratios, 1 … 3 nodes, 0 … 2
    volumes; at most 4,096 settings each) plus the R03-G02-01 fixtures with at most 4,096 settings (SC-001 as
    corrected): the solver's target, move count and solving count equal the brute force; the moves applied with `RippleClockworkPuzzle.apply`
    from the start reach the target (SC-R03G0202-001, 002).
  - **Pruned equals unpruned:** the product API has no switch to turn pruning off, so the brute force is the unpruned
    reference; the test compares it with the solver on every small level, including one level whose only solution sits
    exactly on a node's radius (squared distance equal to radius²) and one with a lift-dominated gear (counterexample
    2).
  - **Results:** a level whose start solves gives `trivial` with 0 moves; an unsolvable level (a node out of every
    reach) gives `unsolvable(work:)`; a level needing more nodes than a budget of 10 gives `undecided(work: 10)` and
    gives its witness with the default budget (SC-R03G0202-003); the work of a complete search equals a node count
    computed in the test for a level without pruning (a node far inside every reach).
  - **Moves:** a dial at distance exactly steps / 2 turns +1; moves are listed dials then selectors.
  - **Refusals:** budget 0, budget 100,000,001, a start with a missing dial step, a dial step equal to steps, a ratio
    index past its list → `ClockSolverError` with `reasonCode` `r3-g02.solver` (at least 4; SC-R03G0202-007).
  - **Contrast:** for each solved fixture, the contrast is the first puzzle move from the target (−1 before +1,
    dials then selectors, nil applies skipped) whose judgement does not solve, and its reason equals
    `RippleClockworkPlay`'s block; a solved witness with moves > 0 always has one; a level where every setting solves
    reports `noContrast` (SC-R03G0202-004).
  - **Certified impossible:** a small level marked `certifiedImpossible` gives `unsolvable` (the flag is honest), and
    the same geometry with one node moved into reach gives a witness (spec §Edge Cases).
  - **Fixture budgets:** every solvable small level has a move budget at least its minimal move count, so the checker
    of T-004 can play the whole witness.
  - **Determinism:** two solves of the same request are equal. — Verified 2026-12-03: host-core exit 0 (2026-12-03): RippleClockworkSolverTests 17 tests incl. 24 small levels and 8 fixtures equal to the public-judge brute force, exact-radius and lift-dominated levels, trivial/unsolvable/undecided, 8 refusals r3-g02.solver, contrast, certified impossible
- [X] T-R03G0202-003 [US1] [US2] Write `Packages/ExperiencesRound03/RippleClockwork/Core/RippleClockworkSolver.swift`
  (agent A) following the contract: validation ("budget 1 … 100,000,000"; "one step per dial in 0 … steps − 1 and one
  index per selector within its list"), the depth-first search over gears with the reach bound
  "|P − centre|² > (radius + R)², R = Σ unassigned (radius + |lift| + 1) + 2", one node per gear assignment, the
  budget cut `undecided(work: budget)`, the choice rule, the moves, the contrast and `cost`. `solvingSettings`
  "saturates at 1 << 62". Evidence: `--name host-core -- swift test --package-path Packages/ExperiencesRound03
  --filter RippleClockworkCoreTests`. — Verified 2026-12-03: host-core exit 0: RippleClockworkSolver.swift (reach-bound depth-first search, budget cut, witness, contrast, cost) passes its tests

## Phase 3: User Stories 3, 4 and 5 — checker, replay digest and shared pipeline (P1, P2)

- [X] T-R03G0202-004 [P] [US3] [US4] [US5] Write tests first in
  `Packages/ExperiencesRound03/RippleClockwork/CoreTests/RippleClockworkReplayTests.swift` (agent B):
  - **Checker:** for every solvable fixture, `verify` is true; a witness with one move removed, one with a wrong
    target, and one whose move count exceeds the level's budget give false; `actions(for:in:)` gives the moves at ticks
    0, 1, 2, … and a commit at the next tick (FR-R03G0202-008).
  - **Contrast end to end:** playing the witness actions, then the contrast as one action, then commit gives
    `blocked` with exactly the reported reason (SC-R03G0202-004).
  - **Replay digest:** a fixed 20-action list on a fixed level (accepted turns, a shift, a rejected turn by 0, a
    stale tick, undo, redo, restart, commit) has a digest equal to a pinned constant ("RECORD" until two host runs
    agree); the digest equals a recomputation in the test from the play's fingerprints (initial plus one per action,
    each 64 hex characters and LF); one changed action changes it; ticks of accepted actions alone do not
    (SC-R03G0202-005).
  - **Shared pipeline:** on at least 5 small levels, `PuzzleValidator.certify` with the start settings and the
    witness moves reports `valid` with a shortest length equal to the move count (SC-R03G0202-006). — Verified 2026-12-03: host-core-r2 exit 0: RippleClockworkReplayTests 12 tests (checker, contrast end to end, 20-action digest pinned after two agreeing host runs, recomputation, tick independence, certify on 6 levels)
- [X] T-R03G0202-005 [US3] [US4] [US5] Write
  `Packages/ExperiencesRound03/RippleClockwork/Core/RippleClockworkReplay.swift` (agent B) following the contract
  (`digest`, `actions(for:in:)`, `verify`). Evidence: `--name host-core-r2`. — Verified 2026-12-03: host-core-r2 exit 0: RippleClockworkReplay.swift (digest, actions, verify with target check per the amended contract)

## Phase 4: Platforms, CI, regression and close

- [X] T-R03G0202-006 Pin the replay digest after two agreeing host runs (R03-G02-01 pins must still pass), then run
  `--name core-27` and `--name core-26` with `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
  --scheme ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing
  RippleClockworkCoreTests` (SC-R03G0202-005, 008). — Verified 2026-12-03: replay digest pinned after two agreeing host runs; core-27 and core-26 exit 0 (74 tests each; pinned digest and R03-G02-01 pins equal on iOS 27.2 and 26.5)
- [X] T-R03G0202-007 (lead) Confirm the `round03-host-tests` CI job runs the whole package (no filter) and run its
  command locally: `--name ci-local`. — Verified 2026-12-03: round03-host-tests runs the whole package (no filter), unchanged; ci-local exit 0 (RippleClockwork 74 tests and all Harmonic Helix suites pass)
- [X] T-R03G0202-008 VisualCore is unchanged, so the API baseline is unchanged: `--name visualcore-unchanged` with
  `git diff --exit-code --stat` since the gate's first commit over `Packages/VisualCore/Sources`,
  `Packages/VisualCore/Package.swift` and `docs/api`. — Verified 2026-12-03: visualcore-unchanged exit 0: git diff since 1bdee4721~1 empty for Packages/VisualCore/Sources, Package.swift and docs/api; no API baseline change
- [X] T-R03G0202-009 Run the reference regression in two chunks: `--name reference-1` and `--name reference-2`. — Verified 2026-12-03: reference-1 and reference-2 exit 0 (seven-step ProjectM reference regression in two chunks, 2026-12-03)
- [X] T-R03G0202-010 Docs: `docs/automatedtesting.md` (solver brute force and replay digest of Ripple Clockwork) and
  the README R03-G02 row. Then `--name docs -- python3 scripts/validate_docs.py`. — Verified 2026-12-03: docs exit 0: docs/automatedtesting.md (debug-build brute-force cost lesson) and README R03-G02 row (R03-G02-02) updated; validate_docs.py passes
- [X] T-R03G0202-011 Run the script tests on their own: `--name script-tests`. — Verified 2026-12-03: script-tests exit 0 (run alone, 2026-12-03)
- [X] T-R03G0202-012 Run `/speckit-converge` and `/speckit-implement` until nothing is appended. Then seal and record. — Verified 2026-12-03: speckit-converge run 1 (2026-12-03): converged, nothing appended (0 findings across FR-001…012, SC-001…008, plan, contract and constitution)

No `[device]` or `[owner]` task applies: the solver is pure logic.

## Dependencies and parallel work

001 → {002 → 003 (A); 004 → 005 (B, against the contract)} → 006 → 007 … 012. Agents A and B run in parallel on
disjoint files; neither builds or commits. The MVP is User Stories 1 and 2 (T-002, T-003).

Coverage:

| Requirements | Tasks |
|---|---|
| FR-R03G0202-001 … 007 | 002, 003 |
| FR-R03G0202-008, 009, 010 | 004, 005 |
| FR-R03G0202-011 | 002, 003 |
| FR-R03G0202-012 | 001, 006, 008 |
| SC-R03G0202-001 … 004, 007 | 002, 003, 004 |
| SC-R03G0202-005, 006 | 004, 005, 006 |
| SC-R03G0202-008 | 006, 007, 009 |
