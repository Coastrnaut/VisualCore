# Tasks: R03-G01-02 — Harmonic Helix: deterministic solver, proof and replay

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/solver.md](contracts/solver.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G01-02 --name <check> -- <command>`.
- **Commits:** commit after each task, with no trailers. Push at least once per gate, or every 30 minutes.
- **Order:** write the tests before the code they prove.
- **Ownership (no overlaps):**
  - The lead owns `HarmonicHelixField.swift` (the internal `spiralHolds`), CI, the documents, every run and every
    commit.
  - Agent A drafts `HarmonicHelixSolver.swift` and `HarmonicHelixSolverTests.swift`.
  - Agent B drafts `HarmonicHelixReplay.swift` and `HarmonicHelixReplayTests.swift`, against the contract's solver
    types.
- **Fixtures:** fixed levels written in code. Generated small levels use a fixed seed (`SplitMix64`, seed
  `0x52303347303102`), never wall-clock time.
- **Paths:** `Core` is `Packages/ExperiencesRound03/HarmonicHelix/Core`; `Tests` is
  `Packages/ExperiencesRound03/HarmonicHelix/CoreTests`.

## Phase 1: Setup

- [X] T-R03G0102-001 Baseline: VisualCore and ExperiencesRound03 are unchanged since R03-G01-01's `host-core`, — Verified 2026-12-03: no package commit since 9e640eb20 (R03-G01-01 host-core, core-27/26 exit 0); VisualCore untouched; research D1–D4 re-read
  `core-27`/`core-26` and `host-full` runs (exit 0). Confirm with `git log` that no package commit followed them; no
  baseline rerun on an unchanged commit (owner, 2026-11-14). Re-read research D1–D4.

## Phase 2: Foundational

- [X] T-R03G0102-002 (lead) Add the internal `static func spiralHolds(_ level:, spiral:, steps:) -> Bool` to — Verified 2026-12-03: internal spiralHolds sharing the per-spiral tick code with judge; R03-G01-02.host-core exit=0 (existing tests unchanged)
  `Core/HarmonicHelixField.swift`. It is true when that spiral passes its rings in order and touches no volume at
  every spin tick 0 … hold − 1, using the same per-spiral code path as `judge`, so that `judge(...).isSolved` equals
  the AND of `spiralHolds` over all spirals. Expected: the 32 existing tests still pass (`--name host-core`), and
  agent A's test asserts the AND equality on every fixture setting.

## Phase 3: User Stories 1, 2 and 3 — minimal witness, bounded search, contrast (P1) 🎯

- [X] T-R03G0102-003 [P] [US1] [US2] [US3] Write tests first in `Tests/HarmonicHelixSolverTests.swift` (agent A, — Verified 2026-12-03: HarmonicHelixSolverTests: 8 fixtures + 24 seeded levels equal the brute force (target, moves, solving count), judge == AND spiralHolds, exact budget cuts, unsolvable, trivial, contrast rule and reason, 6 refusals, certify on 6 levels; R03-G01-02.host-core-r4 exit=0 (52 tests)
  Swift Testing):
  - **Brute force (SC-001, 002).** For every R03-G01-01 fixture level that is small enough (product of steps ≤
    65,536), and at least 20 small levels from the fixed seed (1–3 spirals, 1–4 dials of 4–16 steps), an in-test
    brute force over all level settings using only `judge`. It gives the minimal circular move count, the
    lexicographic tie-break target and the solving count. The solver's `target`, `moves` and `solvingSettings` equal
    it in 100% of cases; `moves == turns.count`; turns are in dial order, shorter way round, + on an exact half.
  - **AND equality.** `judge(level, s).isSolved == all spirals spiralHolds(level, i, s)` on every brute-forced
    setting.
  - **Results (SC-003).** One over-budget level gives `undecided(work:)` with work equal to the judgements counted
    before the cut; the same level with an ample budget gives `solved`; one unsolvable level gives `unsolvable`; a
    start that already solves gives `trivial`.
  - **Contrast (SC-004).** Every contrast is the first candidate in dial order (+1, then −1) whose full judgement
    does not solve; its `reason` equals the block the play reports on commit. Every solved witness has a contrast
    (minimality argument, spec SC-004); the internal contrast search on a level where every setting solves gives
    nil, which `solve` reports as `noContrast` (that level itself is `trivial`).
  - **Refusals (SC-007).** At least 4 with reason code `r3-g01.solver`: budget 0, budget −1, budget
    100,000,001, start of the wrong length, start value equal to steps.
  - **Certify (SC-006).** For at least 5 small levels, `PuzzleValidator.certify` on the witness gives `valid` with
    shortest equal to `moves`.
- [X] T-R03G0102-004 [US1] [US2] [US3] Write `Core/HarmonicHelixSolver.swift` (agent A) following the contract: — Verified 2026-12-03: HarmonicHelixSolver.swift per contract (work = judged spiral settings; re-check and contrast not counted); host-core-r4 exit=0
  "The budget must be 1 … `maxBudget`"; per-spiral search in spiral, dial and lexicographic order; "a product of
  steps greater than the remaining budget gives `undecided`"; `solvingSettings` "saturates at 1 << 62"; `///` on
  every public declaration. Evidence: `--name host-core-r2 -- swift test --package-path Packages/ExperiencesRound03
  --filter HarmonicHelixCoreTests`.

## Phase 4: User Story 4 — replay digest and checker (P2)

- [X] T-R03G0102-005 [P] [US4] Write tests first in `Tests/HarmonicHelixReplayTests.swift` (agent B): — Verified 2026-12-03: HarmonicHelixReplayTests: 20-action script (7 refused, 2 undos), digest pinned after host-core-r2/r3 agreed (72b1466e…), recomputation equal, one changed action changes it, verify cases; host-core-r4 exit=0
  - **Pinned digest (SC-005).** A fixed 20-action list on a fixture level, including at least 3 rejected actions
    and an undo, gives a pinned digest (placeholder "RECORD" until two host runs agree). An in-test recomputation
    with `StableHash` over the listed fingerprints equals it. Changing one action changes the digest.
  - **Verify (FR-008).** Each solver witness of the fixture levels verifies true. A witness with one turn removed
    verifies false. A witness whose `moves` exceeds the level's move budget verifies false.
  - **Actions.** `actions(for:)` gives the turns at ticks 0, 1, 2, … followed by one commit.
- [X] T-R03G0102-006 [US4] Write `Core/HarmonicHelixReplay.swift` (agent B): lines of 64 hex characters plus LF, — Verified 2026-12-03: HarmonicHelixReplay.swift (digest, verify, actions); host-core-r4 exit=0
  initial fingerprint first, rejected actions included. Evidence: `--name host-core-r3`.

## Phase 5: User Story 5 — shared pipeline (P2)

- [X] T-R03G0102-007 [US5] Confirm the witness maps to the R03-F07 shape (solution moves and shortest length) in the — Verified 2026-12-03: certifyAgreesWithTheWitness maps the witness to PuzzleLevel (solution turns, shortest == moves) on 6 levels; host-core-r4 exit=0
  certify test of T-R03G0102-003 (FR-010). Covered by `host-core-r3`.

## Phase 6: Platforms, CI, regression and close

- [X] T-R03G0102-008 Pin the replay digest after two agreeing host runs. Then run `--name core-27` and — Verified 2026-12-03: digest pinned after host-core-r2/r3 agreed; R03-G01-02.core-27 and core-26 exit=0 (52 tests each, pinned digest asserted)
  `--name core-26` with `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
  ExperiencesRound03 --destination sim-27.2|sim-26.5 --action test --only-testing HarmonicHelixCoreTests` (SC-005,
  008).
- [X] T-R03G0102-009 Run the CI job's command locally: `--name ci-local -- swift test --package-path — Verified 2026-12-03: R03-G01-02.ci-local exit=0
  Packages/ExperiencesRound03`. The `round03-host-tests` job already covers the new tests.
- [X] T-R03G0102-010 VisualCore is unchanged: its API baseline does not change and `host-full` is not rerun. — Verified 2026-12-03: VisualCore unchanged (no public API change); R03-G01-02.reference-1 and reference-2 exit=0
  Run the reference regression in two chunks: `--name reference-1` and `--name reference-2`.
- [X] T-R03G0102-011 Docs: update `docs/automatedtesting.md` (solver and replay tests) and the README R03-G01 row. — Verified 2026-12-03: docs/automatedtesting.md (solver brute force, replay digests), README R03-G01 row; rendered; R03-G01-02.docs exit=0
  Run `render_autocreator.py`, then `--name docs`.
- [X] T-R03G0102-012 Run the script tests on their own: `--name script-tests`. — Verified 2026-12-03: R03-G01-02.script-tests exit=0 (run alone)
- [X] T-R03G0102-013 Run `/speckit-converge` and `/speckit-implement` until nothing is appended. Then seal and record. — Verified 2026-12-03: /speckit-converge clean (0 findings, nothing appended); sealed and recorded

No `[device]` or `[owner]` task applies: the solver is pure logic.

## Dependencies and parallel work

001 → 002 → {003 → 004 (A); 005 → 006 (B, against the contract)} → 007 → 008 → 009 … 013.
The MVP is User Stories 1–3.

Coverage:

| Requirements | Tasks |
|---|---|
| FR-R03G0102-001, 002 | 002, 003, 004 |
| FR-R03G0102-003, 004, 005, 006, 007, 011 | 003, 004 |
| FR-R03G0102-008, 009 | 005, 006, 008 |
| FR-R03G0102-010 | 003, 007 |
| FR-R03G0102-012 | 002, 009, 010 |
| SC-R03G0102-001 … 004, 006, 007 | 003 |
| SC-R03G0102-005 | 005, 008 |
| SC-R03G0102-008 | 008, 009, 010 |
